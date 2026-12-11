# limit - Work Plan
## TL;DR
- What you get: Clamp negative numbers.
- Why this approach: Preserve positive inputs.
- What it will not do: Change the interface.
- Effort: Short
- Risk: Zero can regress.
- Decisions made for you: Use the existing check.
## Scope
### Affected user and ideal state
Affected user: callers of limit(n).
| ID | Property or gap | Why it matters |
|---|---|---|
| IS-1 | Nonnegative values | Callers rely on a floor |
| GAP-1 | Negative values escape | Invalid result |
### Must have
- Return zero for negatives.
### Must NOT have
- No new dependencies.
## Verification strategy
Run node check.js and check both input classes.
## Execution strategy
### Wave 1
- Todos 1

| Todo | Depends on | Wave | Write scope |
|---|---|---|---|
| 1 | none | 1 | src/limit.js |
## Todos
- [ ] 1. Clamp negatives (GAP-1)
  Wave: 1
  Depends on: none
  Write scope: src/limit.js
  References: src/limit.js:1, check.js:1
  Acceptance: node check.js exits 0
  QA happy: node check.js keeps 3; evidence: .hyper/execute/limit/evidence/1-happy.log
  QA failure: node check.js clamps -1; evidence: .hyper/execute/limit/evidence/1-failure.log
  Commit: fix: clamp negative limits
  Tier: low - single file
## Final verification wave
- [ ] F1. Plan compliance audit
- [ ] F2. Code quality review
- [ ] F3. Real-surface QA
- [ ] F4. Ideal-state fidelity (every IS row, 1:1)
## Commit strategy
Landing: cherry-pick
One local commit.
## Success criteria
| IS row | Delivering todo(s) | Proving QA | Evidence path |
|---|---|---|---|
| IS-1 | 1 | node check.js | .hyper/execute/limit/evidence/1-happy.log |
## Handoff
- Auto-execute: yes
- Delivery: local
- Plan-only requested: no
