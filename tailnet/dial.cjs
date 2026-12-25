// Owner-only Unix socket for Blood Rex clients outside the namespace.
// Relay raw bytes. The client still authenticates TLS using the original name.
'use strict'
const fs = require('node:fs')
const net = require('node:net')

function destination(header, status) {
    const [host, port] = header.split(':')
    if (!net.isIPv4(host) || !/^[0-9.]+:(443|7297)$/.test(header)) throw Error('invalid destination')
    const rows = status.trimEnd().split('\n').map(line => line.split('\t'))
    const matches = rows.filter(row => row[1] === host && row[0] !== 'local')
    if (matches.length !== 1 || rows[0][0] !== 'local' || !net.isIPv4(rows[0][1]))
        throw Error('peer unavailable')
    return {host, port: Number(port), localAddress: rows[0][1]}
}

function listen(run) {
    net.createServer(client => {
        let prefix = Buffer.alloc(0)
        client.on('error', () => client.destroy())
        client.setTimeout(5000, () => client.destroy())
        client.on('data', function parse(chunk) {
            const end = chunk.indexOf(10)
            prefix = Buffer.concat([prefix, end < 0 ? chunk : chunk.subarray(0, end)])
            if (prefix.length > 24) return client.destroy()
            if (end < 0) return
            client.off('data', parse)
            client.pause()
            try {
                const options = destination(prefix.toString(), fs.readFileSync(run+'/status','utf8'))
                const remote = net.connect(options)
                client.on('close', () => remote.destroy())
                remote.on('error', () => client.destroy())
                remote.on('close', () => client.destroy())
                remote.once('connect', () => {
                    client.setTimeout(0)
                    remote.write(chunk.subarray(end+1))
                    client.pipe(remote).pipe(client)
                })
            } catch { client.destroy() }
        })
    }).listen(run+'/dial.sock')
}
module.exports = {listen, destination}
if (require.main === module) listen(process.argv[2])
