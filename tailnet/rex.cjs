// Private subset of the LocalAPI consumed by Rex's tailnet listener.
// All identity information comes from btail's current authenticated map.
'use strict'
const fs = require('node:fs')
const os = require('node:os')
const http = require('node:http')
const { spawn } = require('node:child_process')
const { isIPv4 } = require('node:net')

function lookup(text, allow, local, addr) {
    const rows = text.trimEnd().split('\n').map(line => {
        const [kind, ip, name, stable, id, owner, login, expires] = line.split('\t')
        return {kind, ip, name, stable, id: Number(id), owner: Number(owner), login, expires}
    })
    function find(ip, kind) {
        const matches = rows.filter(row => row.ip === ip)
        if (matches.length !== 1) throw Error('missing or ambiguous address')
        const p = matches[0]
        if (p.kind !== kind || !p.login || !p.stable || !p.name ||
            !Number.isSafeInteger(p.owner) || p.owner <= 0 ||
            !Number.isSafeInteger(p.id) || p.id <= 0 ||
            BigInt(p.expires) <= BigInt(Date.now()) * 1000000n) throw Error('invalid identity')
        return p
    }
    const me = find(local, 'local')
    if (me.stable !== allow.self || me.owner !== allow.owner) throw Error('unexpected local node')
    const profile = {ID: me.owner, LoginName: me.login, DisplayName: me.login}
    if (addr === null) {
        return {TUN: true, BackendState: 'Running', TailscaleIPs: [local],
            Self: {ID: me.stable, UserID: me.owner, DNSName: me.name+'.', Online: true, TailscaleIPs: [local]},
            User: {[me.owner]: profile}}
    }
    const [ip] = addr.split(':')
    if (!isIPv4(ip) || !/^[0-9.]+(:[0-9]{1,5})?$/.test(addr)) throw Error('bad source')
    const peer = find(ip, 'peer')
    if (peer.owner !== me.owner || peer.login !== me.login ||
        !allow.devices.includes(peer.stable)) throw Error('device denied')
    return {Node: {ID: peer.id, StableID: peer.stable, Name: peer.name+'.', User: peer.owner,
        Addresses: [ip+'/32']}, UserProfile: profile}
}

function serve(run, state) {
    const read = () => fs.readFileSync(run+'/owners', 'utf8')
    const allow = JSON.parse(fs.readFileSync(state+'/rex-access.json', 'utf8'))
    const local = read().split('\t')[1]
    if (!isIPv4(local) || !Array.isArray(allow.devices)) throw Error('invalid configuration')
    const query = addr => {
        if (!os.networkInterfaces().blood0?.some(a => a.address === local)) throw Error('tunnel offline')
        return lookup(read(), allow, local, addr)
    }
    query(null)
    require('./dial.cjs').listen(run)
    const socket = run+'/api.sock'
    http.createServer((req, res) => {
        try {
            const url = new URL(req.url, 'http://localhost')
            if (req.method !== 'GET' || !['/localapi/v0/status','/localapi/v0/whois'].includes(url.pathname))
                throw Error('unsupported')
            const answer = query(url.pathname.endsWith('/status') ? null : url.searchParams.get('addr') || '')
            res.writeHead(200, {'Content-Type': 'application/json'}).end(JSON.stringify(answer))
        } catch {
            res.writeHead(403).end()
        }
    }).listen(socket, () => {
        const server = spawn(os.homedir()+'/.local/bin/rex', ['server','run',
            '--listen','unix://'+run+'/server.sock','--extra-listen','tailnet://'+local+':7297',
            '--tailscaled-socket',socket,'--state-dir',state+'/rex','--no-fs'], {stdio: 'inherit'})
        server.on('exit', () => process.exit(1))
    })
}

module.exports = {lookup}
if (require.main === module) serve(process.argv[2], process.argv[3])
