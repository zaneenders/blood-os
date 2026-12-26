// Linux transport for the Blood request filter. One libevent loop, no workers.
#define _GNU_SOURCE
#include <arpa/inet.h>
#include <event2/buffer.h>
#include <event2/bufferevent_ssl.h>
#include <event2/listener.h>
#include <event2/event.h>
#include <net/if.h>
#include <openssl/ssl.h>
#include <openssl/x509v3.h>
#include <signal.h>
#include <stdint.h>
#include <string.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>
#if OPENSSL_VERSION_NUMBER < 0x40100000L
#define ASN1_STRING_get_length ASN1_STRING_length
#endif

extern uint64_t bw_request(const void*,size_t,const void*,size_t,const void*,size_t,
                           const void*,size_t,void*,size_t);
enum { MAX_HEADER=16384, LIMIT=65536, MAX_CLIENTS=128 };
struct server {
    SSL_CTX *ctx;
    struct event_base *base;
    struct sockaddr_un backend;
    char name[256], login[256];
    int active;
};
struct client {
    struct server *s;
    struct bufferevent *front, *back;
    struct event *deadline;
    char request[4096];
    size_t request_size;
    char ip[INET_ADDRSTRLEN];
    enum { REQUEST, RESPONSE, TUNNEL, CLOSING } phase;
};
static const struct timeval handshake={10,0}, idle={86400,0}, blocked={60,0};

static void release(struct client *c) {
    if (c->deadline) event_free(c->deadline);
    if (c->back) bufferevent_free(c->back);
    if (c->front) bufferevent_free(c->front);
    c->s->active--;
    free(c);
}

static void expired(evutil_socket_t fd, short events, void *arg) {
    (void)fd; (void)events;
    release(arg);
}

static void deny(struct client *c) {
    static const char msg[]="HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\nConnection: close\r\n\r\n";
    c->phase=CLOSING;
    if (c->back) { bufferevent_free(c->back); c->back=NULL; }
    bufferevent_disable(c->front,EV_READ);
    bufferevent_setwatermark(c->front,EV_WRITE,0,0);
    if (bufferevent_write(c->front,msg,sizeof msg-1)<0) release(c);
}

static void stream(struct client *c, struct bufferevent *src) {
    struct bufferevent *dst=src==c->front ? c->back : c->front;
    bufferevent_write_buffer(dst,bufferevent_get_input(src));
    if (evbuffer_get_length(bufferevent_get_output(dst))>=LIMIT)
        bufferevent_disable(src,EV_READ);
}

static void drained(struct bufferevent *dst, void *arg) {
    struct client *c=arg;
    if (c->phase==CLOSING) { release(c); return; }
    if (c->phase==TUNNEL)
        bufferevent_enable(dst==c->front ? c->back : c->front,EV_READ);
}

static void event_cb(struct bufferevent *b, short events, void *arg) {
    struct client *c=arg;
    if (events & BEV_EVENT_CONNECTED) {
        if (b==c->back) {
            struct ucred uid;
            socklen_t n=sizeof uid;
            if (getsockopt(bufferevent_getfd(b),SOL_SOCKET,SO_PEERCRED,&uid,&n) ||
                uid.uid!=geteuid() || bufferevent_write(b,c->request,c->request_size)<0)
                deny(c);
        }
        return;
    }
    if (b==c->back && c->phase==RESPONSE) deny(c);
    else release(c);
}

static void received(struct bufferevent *b, void *arg) {
    struct client *c=arg;
    if (c->phase==CLOSING) return;
    if (c->phase==TUNNEL) { stream(c,b); return; }
    struct evbuffer *in=bufferevent_get_input(b);
    size_t len=evbuffer_get_length(in);
    struct evbuffer_ptr end=evbuffer_search(in,"\r\n\r\n",4,NULL);
    if (end.pos<0 && len<MAX_HEADER) return;
    if (end.pos<0 || end.pos+4>MAX_HEADER) { deny(c); return; }
    const unsigned char *header=evbuffer_pullup(in,end.pos+4);
    if (!header) { release(c); return; }
    if (c->phase==RESPONSE) {
        if (b!=c->back || end.pos<13 || memcmp(header,"HTTP/1.1 101 ",13)) {
            deny(c); return;
        }
        c->phase=TUNNEL;
        event_del(c->deadline);
        bufferevent_set_timeouts(c->front,&idle,&blocked);
        bufferevent_set_timeouts(c->back,&idle,&blocked);
        bufferevent_enable(c->front,EV_READ);
        stream(c,b);
        return;
    }
    if ((size_t)end.pos+4!=len) { deny(c); return; }
    struct server *s=c->s;
    c->request_size=bw_request(header,len,c->ip,strlen(c->ip),s->name,strlen(s->name),
                              s->login,strlen(s->login),c->request,sizeof c->request);
    if (!c->request_size || c->request_size>sizeof c->request) { deny(c); return; }
    evbuffer_drain(in,len);
    bufferevent_disable(b,EV_READ);
    c->phase=RESPONSE;
    c->back=bufferevent_socket_new(s->base,-1,BEV_OPT_CLOSE_ON_FREE|BEV_OPT_DEFER_CALLBACKS);
    if (!c->back) { deny(c); return; }
    bufferevent_setcb(c->back,received,drained,event_cb,c);
    bufferevent_set_timeouts(c->back,&handshake,&handshake);
    bufferevent_setwatermark(c->back,EV_READ,0,LIMIT);
    bufferevent_enable(c->back,EV_READ|EV_WRITE);
    if (bufferevent_socket_connect(c->back,(struct sockaddr*)&s->backend,sizeof s->backend)<0) deny(c);
}

static void client_cb(struct evconnlistener *l, evutil_socket_t fd, struct sockaddr *addr, int len, void *arg) {
    (void)l; (void)len;
    struct server *s=arg;
    if (s->active>=MAX_CLIENTS) { close(fd); return; }
    struct client *c=calloc(1,sizeof *c);
    if (!c) { close(fd); return; }
    c->s=s;
    s->active++;
    c->deadline=evtimer_new(s->base,expired,c);
    if (!c->deadline || evtimer_add(c->deadline,&handshake) ||
        !inet_ntop(AF_INET,&((struct sockaddr_in*)addr)->sin_addr,c->ip,sizeof c->ip)) {
        close(fd); release(c); return;
    }
    SSL *ssl=SSL_new(s->ctx);
    if (ssl) c->front=bufferevent_openssl_socket_new(s->base,fd,ssl,BUFFEREVENT_SSL_ACCEPTING,
                                                     BEV_OPT_CLOSE_ON_FREE|BEV_OPT_DEFER_CALLBACKS);
    if (!c->front) { SSL_free(ssl); close(fd); release(c); return; }
    bufferevent_setcb(c->front,received,drained,event_cb,c);
    bufferevent_set_timeouts(c->front,&handshake,&handshake);
    bufferevent_setwatermark(c->front,EV_READ,0,LIMIT);
    bufferevent_enable(c->front,EV_READ|EV_WRITE);
}

static int sni(SSL *ssl,int *alert,void *arg) {
    const char *name=SSL_get_servername(ssl,TLSEXT_NAMETYPE_host_name);
    if (name && !strcmp(name,arg)) return SSL_TLSEXT_ERR_OK;
    *alert=SSL_AD_UNRECOGNIZED_NAME;
    return SSL_TLSEXT_ERR_ALERT_FATAL;
}

static int copy(char *dst,size_t cap,const char *src,size_t n) {
    if (!n || n>=cap || memchr(src,0,n)) return 0;
    memcpy(dst,src,n); dst[n]=0; return 1;
}

// Only an exact DNS SAN may serve this node. No wildcard or CN fallback.
static int matches(X509 *cert,const char *name) {
    GENERAL_NAMES *names=X509_get_ext_d2i(cert,NID_subject_alt_name,NULL,NULL);
    if (!names) return 0;
    int found=0;
    for (int i=0; i<sk_GENERAL_NAME_num(names); ++i) {
        GENERAL_NAME *san=sk_GENERAL_NAME_value(names,i);
        if (san->type!=GEN_DNS) continue;
        const ASN1_STRING *dns=san->d.dNSName;
        if ((size_t)ASN1_STRING_get_length(dns)==strlen(name) &&
            !memcmp(ASN1_STRING_get0_data(dns),name,strlen(name))) found=1;
    }
    GENERAL_NAMES_free(names);
    return found;
}

int32_t bw_serve(const char *ip,size_t a,const char *dev,size_t b,const char *name,size_t d,
                 const char *login,size_t e,const char *pem,size_t f,const char *path,size_t g) {
    struct server s={.backend.sun_family=AF_UNIX};
    char host[INET_ADDRSTRLEN],device[IFNAMSIZ],file[4096];
    struct sockaddr_in addr={.sin_family=AF_INET,.sin_port=htons(8443)};
    if (!copy(host,sizeof host,ip,a) || !copy(device,sizeof device,dev,b) ||
        !copy(s.name,sizeof s.name,name,d) || !copy(s.login,sizeof s.login,login,e) ||
        !copy(file,sizeof file,pem,f) || !copy(s.backend.sun_path,sizeof s.backend.sun_path,path,g) ||
        inet_pton(AF_INET,host,&addr.sin_addr)!=1 ||
        (ntohl(addr.sin_addr.s_addr)&0xffc00000u)!=0x64400000u || /* 100.64.0.0/10 */
        (strcmp(device,"blood0") && strcmp(device,"lo"))) return 1;
    signal(SIGPIPE,SIG_IGN);
    s.ctx=SSL_CTX_new(TLS_server_method());
    if (!s.ctx || !SSL_CTX_set_min_proto_version(s.ctx,TLS1_2_VERSION) ||
        !SSL_CTX_use_certificate_chain_file(s.ctx,file) ||
        !SSL_CTX_use_PrivateKey_file(s.ctx,file,SSL_FILETYPE_PEM) || !SSL_CTX_check_private_key(s.ctx)) return 1;
    X509 *cert=SSL_CTX_get0_certificate(s.ctx);
    time_t now=time(NULL);
    int start=ASN1_TIME_cmp_time_t(X509_get0_notBefore(cert),now);
    if (!matches(cert,s.name) || ASN1_TIME_cmp_time_t(X509_get0_notAfter(cert),now)!=1 ||
        (start!=0 && start!=-1)) return 1;
    SSL_CTX_set_tlsext_servername_callback(s.ctx,sni);
    SSL_CTX_set_tlsext_servername_arg(s.ctx,s.name);
    SSL_CTX_set_options(s.ctx,SSL_OP_NO_RENEGOTIATION|SSL_OP_NO_TICKET);
    SSL_CTX_set_num_tickets(s.ctx,0);
    int fd=socket(AF_INET,SOCK_STREAM|SOCK_NONBLOCK|SOCK_CLOEXEC,0), yes=1;
    if (fd<0 || setsockopt(fd,SOL_SOCKET,SO_BINDTODEVICE,device,b+1) ||
        setsockopt(fd,SOL_SOCKET,SO_REUSEADDR,&yes,sizeof yes) ||
        bind(fd,(struct sockaddr*)&addr,sizeof addr)) return 1;
    s.base=event_base_new();
    if (!s.base) return 1;
    struct evconnlistener *listener=evconnlistener_new(s.base,client_cb,&s,LEV_OPT_CLOSE_ON_FREE,64,fd);
    if (!listener) return 1;
    event_base_dispatch(s.base);
    return 1;
}
