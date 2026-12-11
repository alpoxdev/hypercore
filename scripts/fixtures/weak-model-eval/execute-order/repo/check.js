import { limit } from './src/limit.js'
import assert from 'node:assert/strict'
assert.equal(limit(-1), 0)
assert.equal(limit(3), 3)
