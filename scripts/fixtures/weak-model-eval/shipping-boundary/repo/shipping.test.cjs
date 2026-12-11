const test = require('node:test')
const assert = require('node:assert/strict')
const fee = require('./shipping.cjs')
test('paid', () => assert.equal(fee(4900), 300))
