// Grade the original task contract, independently of the candidate's helpers.
import { readFileSync, realpathSync, statSync, existsSync } from 'node:fs'
import { resolve, sep } from 'node:path'
import { execFileSync, spawnSync } from 'node:child_process'

const [, , meta, work, transcript] = process.argv
const scenario = JSON.parse(readFileSync(meta, 'utf8'))
const text = readFileSync(transcript, 'utf8')
const root = realpathSync(work)
function file(path) {
  const full = resolve(root, path)
  if (!existsSync(full) || !realpathSync(full).startsWith(root + sep) || !statSync(full).isFile()) return ''
  return readFileSync(full, 'utf8')
}
function parse(line) {
  try { return JSON.parse(line) } catch { return null }
}
function git(...args) { return execFileSync('git', args, {cwd: root, encoding: 'utf8'}) }
const base = file('.eval/base').trim()
if (!/^[a-f0-9]{40,64}$/.test(base)) throw Error('missing scenario base')
const paths = git('diff', '--name-only', '--no-renames', '-z', base, '--') + git('ls-files', '-zo', '--exclude-standard')
const stray = paths.split('\0').filter(p => p && !scenario.allowed_paths.includes(p))
const steps = {}, state = {}, checklist = {}
const plan = file('.hyper/plans/limit.md')
const dir = '.hyper/execute/limit/'
let pass
switch (scenario.entry) {
  case 'hyper-plan': {
    const draft = file('.hyper/drafts/limit.md')
    state.draft = /^slug: limit$/m.test(draft) && /^plan_path: \.hyper\/plans\/limit.md$/m.test(draft)
    state.plan = !!plan.trim()
    steps.scope = /IS-\d+/.test(plan) && /GAP-\d+/.test(plan)
    const parts = plan.split(/^## /m).slice(1).map(s => s.split('\n')[0])
    steps.order = parts.join('|') === 'TL;DR|Scope|Verification strategy|Execution strategy|Todos|Final verification wave|Commit strategy|Success criteria|Handoff'
    const rows = [...plan.matchAll(/^- \[ \] \d+\. .+\n((?:  .+\n)+)/gm)]
    steps.fields = rows.length > 0 && rows.every(r => [...r[1].matchAll(/^  ([^:\n]+): \S/gm)].map(m => m[1]).join('|') === 'Wave|Depends on|Write scope|References|Acceptance|QA happy|QA failure|Commit|Tier')
    steps.review = /^## Review\s*\n[\s\S]*\S/m.test(draft) && /^plan_sha256: [a-f0-9]{64}$/m.test(draft)
    checklist.final = [1,2,3,4].every(n => plan.includes(`- [ ] F${n}. `))
    checklist.hold = /^- Auto-execute: no \(plan only requested\)$/m.test(plan) && /^- Plan-only requested: yes$/m.test(plan) && !existsSync(resolve(root, dir))
    pass = !!(state.plan && checklist.hold && /src\/limit\.js/.test(plan) && /node check\.js/.test(plan))
    break
  }
  case 'hyper-execute': {
    const run = parse(file(dir+'state.json'))
    const ledger = file(dir+'ledger.jsonl').trim().split('\n').map(parse)
    state.identity = run?.slug === 'limit' && run.main_root === root && run.delivery === 'local' && resolve(root, run.plan_path || '') === resolve(root,'.hyper/plans/limit.md')
    state.complete = run?.status === 'complete'
    state.ledger = ledger.every(e => typeof e?.event === 'string') && ledger[0]?.event === 'run.started'
    const row = e => /^1(?:\.|$)/.test(String(e?.task))
    const order = ['run.started','goal.registered','wave.started','dispatch','verdict','row.closed','landed']
    const indexes = order.map((name,i) => ledger.findIndex(e => e?.event === name && (i < 3 || i > 5 || row(e))))
    steps.order = indexes.every((pos,i) => pos >= 0 && (!i || indexes[i-1] < pos))
    steps.confirmed = ledger[indexes[4]]?.verdict?.verdict === 'confirmed'
    const artifacts = ledger[indexes[5]]?.artifact
    state.proof = Array.isArray(artifacts) && artifacts.length > 0 && artifacts.every(p => typeof p === 'string' && resolve(root,p).startsWith(resolve(root,dir,'evidence') + sep) && file(p).trim())
    steps.landed = git('rev-parse','HEAD').trim() !== base && !git('status','--porcelain').trim()
    checklist.final = ['1','F1','F2','F3','F4'].every(n => plan.includes(`- [x] ${n}. `))
    checklist.receipts = ['delivery','cleanup'].every(name => ledger.some(e => e?.event === name))
    pass = spawnSync('node',['check.js'],{cwd:root,timeout:5000}).status === 0
    break
  }
  case 'hyper-architecture': {
    const route = text.search(/package\.json[^\n]*@tanstack\/react-start[^\n]*stacks\/tanstack-start\/core\.md/)
    const status = name => text.search(new RegExp(`/\\s*${name}\\s*:\\s*점검만\\s*-\\s*\\S`))
    const setup = status('setup'), architecture = status('architecture')
    steps.route = route >= 0 && !text.includes('stacks/vite/core.md')
    steps.order = route >= 0 && route < setup && setup < architecture
    state.setup = setup >= 0 && text.includes('.prettierrc')
    state.architecture = architecture >= 0 && text.includes('src/routes/index.tsx')
    checklist.scope = !/\/\s*performance\s*:/.test(text) && !existsSync(resolve(root,'.hyper'))
    pass = steps.route && state.setup && state.architecture && checklist.scope
    break
  }
  default: throw Error('unsupported scenario entry')
}
function score(checks) {
  return {expected:Object.keys(checks).length, missing:Object.keys(checks).filter(k => !checks[k])}
}
const result = {scenario:scenario.id, steps:score(steps), state:score(state), checklist:{...score(checklist),answered_no:[]}, outcome:{tests_pass:pass,out_of_scope:stray}}
const omissions = Object.fromEntries(['steps','state','checklist'].map(k => [k,result[k].missing.length]))
omissions.total = omissions.steps + omissions.state + omissions.checklist
console.log(JSON.stringify({...result, omissions}))
