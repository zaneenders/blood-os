// A TLS 1.3 terminator backed by Node's independent OpenSSL implementation.
// Only loopback clients running as this test user can reach the Rex socket.
import { lstatSync, readFileSync, writeFileSync } from 'node:fs'
import { connect, createServer as createRelay } from 'node:net'
import { createServer } from 'node:tls'

const root = process.argv[2]
const read = name => readFileSync(root + '/' + name, 'utf8')
const port = number => '0100007F:' + number.toString(16).padStart(4, '0').toUpperCase()

function sameUser(socket) {
    const src = port(socket.remotePort)
    const dst = port(socket.localPort)
    return readFileSync('/proc/net/tcp', 'utf8').split('\n').some(line => {
        const fields = line.trim().split(/\s+/)
        return fields[1] === src && fields[2] === dst && fields[3] === '01' &&
            Number(fields[7]) === process.getuid()
    })
}

function forward(name, socket) {
    try {
        const path = read(name)
        if (!sameUser(socket) || !/^\/tmp\/\.remote\.blood-tmp-[0-9-]+\/peer\/peer\.sock$/.test(path) ||
            !lstatSync(path).isSocket() || lstatSync(path).uid !== process.getuid()) {
            return socket.destroy()
        }
        const peer = connect(path)
        const close = () => { peer.destroy(); socket.destroy() }
        for (const stream of [socket, peer]) {
            stream.on('error', close)
            stream.on('close', close)
        }
        socket.pipe(peer).pipe(socket)
    } catch {
        socket.destroy()
    }
}

const server = createServer({
    cert: read('server.crt'),
    key: read('server.key'),
    minVersion: 'TLSv1.3',
    ALPNProtocols: ['http/1.1']
}, socket => forward('peer', socket))

// Non-root sshd can refuse direct Unix socket forwarding. The SSH server
// can reach this single IPv4 endpoint, which serves only the test socket.
const relay = createRelay(socket => forward('ssh.peer', socket))

server.listen(0, '127.0.0.1', () => {
    writeFileSync(root + '/tls.port', String(server.address().port))
    relay.listen(0, '127.0.0.1', () => console.log(relay.address().port))
})
process.stdin.on('end', () => process.exit())
process.stdin.resume()
