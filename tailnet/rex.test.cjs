const test = require('node:test')
const assert = require('node:assert/strict')
const {lookup} = require('./rex.cjs')
const {destination} = require('./dial.cjs')
const allow = {self:'here', owner:42, devices:['air']}
const ip = '100.64.0.1'
const address = '100.64.0.2:3210'
const local = 'local\t100.64.0.1\there.lab.ts.net\there\t1\t42\towner\t18446744073709551615\n'
const peer = 'peer\t100.64.0.2\tair.lab.ts.net\tair\t2\t42\towner\t18446744073709551615\n'
test('Rex requires the current unexpired owner, IP and allowlisted stable ID', () => {
    assert.equal(lookup(local+peer,allow,ip,null).Self.ID, 'here')
    assert.equal(lookup(local+peer,allow,ip,address).Node.StableID, 'air')
    for (const map of ['',local,peer,local+peer+peer,local+peer.replace('air\t','other\t'),
        local+peer.replace('42','43'),local+peer.replace('18446744073709551615','1'),
        local.replace('42','43')+peer,local.replace('here\t','other\t')+peer]) {
        assert.throws(() => lookup(map,allow,ip,address))
    }
    assert.throws(() => lookup(local+peer,allow,ip,'100.64.0.3:3210'))
})
test('dial socket limits outbound connections to mapped peer Rex ports', () => {
    const status = 'local\t100.64.0.1\there.lab.ts.net\nonline\t100.64.0.2\tair.lab.ts.net\n'
    assert.equal(destination('100.64.0.2:443',status).localAddress,ip)
    for (const addr of ['100.64.0.1:443','100.64.0.3:7297','100.64.0.2:22','localhost:443','127.0.0.1:443'])
        assert.throws(() => destination(addr,status))
})
