#!/usr/bin/env bash
set -uo pipefail
# shellcheck source=/dev/null
source "${HYPERCORE_TEST_LIB:-$(dirname "$0")/../lib/test-lib.sh}"
test_init
root=${HYPERCORE_ROOT:-$(cd "$(dirname "$0")/../.." && pwd)}
plan=$root/skills/hyper-plan/scripts/verify-plan.sh
run=$root/skills/hyper-execute/scripts/verify-run.sh
tracks=$root/skills/hyper-architecture/scripts/verify-tracks.sh
seed=$root/scripts/fixtures/weak-model-eval/execute-order/plan.md
expect_gate_failure() {
  if "$@" >output 2>error; then fail "unexpected success: $*"; fi
  [ -s error ] || fail "missing cause: $*"
}
case_handoff() {
  local work digest f=.hyper/plans/limit.md
  work=$(new_workdir); cd "$work" || return 1
  mkdir -p .hyper/plans .hyper/drafts
  cp "$seed" "$f"
  digest=$(bash "$plan" limit --digest)
  cat >.hyper/drafts/limit.md <<EOF
---
slug: limit
intent: clear
review_required: false
approval: auto
status: delivered
plan_path: $f
round_id: r1
plan_sha256: $digest
open_decisions: 0
blockers: 0
---
## Review
- approved: r1 $digest reviewer1
EOF
  bash "$plan" limit
  sed -e 's/Auto-execute: yes/Auto-execute: no (plan only requested)/' -e 's/Plan-only requested: no/Plan-only requested: yes/' "$seed" >"$f"
  bash "$plan" limit
  sed 's/^- Todos 1/- Todos 2/' "$seed" >"$f"
  expect_gate_failure bash "$plan" limit --structure
  sed 's/Auto-execute: yes/Auto-execute: no (plan only requested)/' "$seed" >"$f"
  expect_gate_failure bash "$plan" limit
  sed 's/Clamp negatives/Clamp all values/' "$seed" >"$f"
  expect_gate_failure bash "$plan" limit
  cp "$seed" "$f"
  sed 's/review_required: false/review_required: true/' .hyper/drafts/limit.md >dual
  mv dual .hyper/drafts/limit.md
  expect_gate_failure bash "$plan" limit
  printf '%s\n' "- approved: r1 $digest reviewer2" >>.hyper/drafts/limit.md
  bash "$plan" limit
  expect_gate_failure bash "$plan" ../limit
}
case_missing_task() {
  local work change
  work=$(new_workdir); cd "$work" || return 1
  mkdir -p .hyper/plans
  for change in '/^  QA failure:/d' '/^- \[ \] F3/d' 's/^  Depends on: none/  Depends on: 1/' 's/^  Wave: 1/  Wave: 2/' 's/^- \[ \] 1\./  - [ ] 1./'; do
    sed "$change" "$seed" >.hyper/plans/limit.md
    expect_gate_failure bash "$plan" limit --structure
    expect_gate_failure bash "$run" limit --plan
  done
}
case_ledger() {
  local work dir=.hyper/execute/limit f proof item edit
  work=$(new_workdir); cd "$work" || return 1
  mkdir -p .hyper/plans "$dir/evidence"
  sed 's/^- \[ \]/- [x]/' "$seed" >.hyper/plans/limit.md
  jq -n --arg root "$(pwd -P)" '{schema_version:1,slug:"limit",main_root:$root,plan_path:".hyper/plans/limit.md",started_at:"2026-01-01T10:00:00Z",delivery:"local",status:"active",integration_base:"dev",wave_bases:{"1":"dev"},current_wave:1,worktree_path:null}' >"$dir/state.json"
  for item in scope checks qa edge cleanup F1 F2 F3 F4; do printf 'verified %s\n' "$item" >"$dir/evidence/$item.log"; done
  f=$dir/ledger.jsonl
  proof=$dir/evidence/
  jq -cn --arg p "$proof" '
    def e($name): {event:$name,ts:"2026-01-01T10:00:00Z",wave:1,task:null,attempt:null,checkpoint_opened_at:null,commands:[],artifact:[],adversarial_classes:[],cleanup:[],verdict:null};
    def verified($id): e("verdict") + {task:$id, attempt:1,verdict:{verdict:"confirmed",failure_class:"none",signature:null}};
    e("run.started"), e("goal.registered"), e("wave.started"),
    (e("dispatch") + {task:"1",attempt:1,checkpoint_opened_at:"2026-01-01T10:00:00Z"}), verified("1"),
    (e("row.closed") + {task:"1",commands:["node check.js -> 0"],cleanup:["no resources"],artifact:(["scope","checks","qa","edge","cleanup"]|map($p+.+".log"))}),
    (e("landed") + {commit:"1234567"}), (e("cleanup") + {cleanup:["removed worktree"]}),
    (("F1","F2","F3","F4") as $id | verified($id), (e("row.closed")+{task:$id,artifact:[$p+$id+".log"]})),
    (e("delivery")+{commands:["local, no push"]})' >original
  cp original "$f"
  bash "$run" limit --final
  for edit in '.[1],.[0],.[2:][]' '.[:5][],.[6],.[5],.[7:][]' '.[] | select(.event!="verdict")' '.[:-1][]' '.[] | if .event=="row.closed" then .artifact=["../foreign"] else . end' '.[], (.[0] + {event:"row.followup",task:"1",kind:"harness-repair",new_task:"1"})' '.[] | del(.cleanup)'; do
    jq -cs "$edit" original >"$f"
    expect_gate_failure bash "$run" limit --final
  done
  cp original "$f"
  : >"${proof}qa.log"
  expect_gate_failure bash "$run" limit --final
  printf 'restored\n' >"${proof}qa.log"
  jq '.main_root="/other"' "$dir/state.json" >other
  mv other "$dir/state.json"
  expect_gate_failure bash "$run" limit --final
}
case_route() {
  local work report
  work=$(new_workdir); cd "$work" || return 1
  cp "$root/scripts/fixtures/weak-model-eval/architecture-tracks/repo/package.json" .
  report='{"stack":"tanstack-start","mode":"audit","signal":"package.json @tanstack/react-start","guide":"stacks/tanstack-start/core.md","tracks":[{"name":"setup","status":"audit","evidence":".prettierrc"},{"name":"architecture","status":"audit","evidence":"src/routes/index.tsx"}]}'
  bash "$tracks" tanstack-start setup,architecture audit <<<"$report"
  expect_gate_failure bash "$tracks" tanstack-start setup,architecture audit <<<"$(jq '.tracks|=reverse' <<<"$report")"
  expect_gate_failure bash "$tracks" tanstack-start setup,architecture audit <<<"$(jq 'del(.tracks[0])' <<<"$report")"
  expect_gate_failure bash "$tracks" vite architecture detect
  printf '{"dependencies":{"next":"1","expo":"1"}}\n' >package.json
  expect_gate_failure bash "$tracks" nextjs setup detect
  printf '{"dependencies":{"vite":"1"}}\n' >package.json
  expect_gate_failure bash "$tracks" vite setup detect
  printf '[package]\nname="server"\n[dependencies]\naxum="0.8"\nrmcp="1"\n' >Cargo.toml
  bash "$tracks" rust architecture detect
  printf '[package]\nname="api"\n[dependencies]\naxum="0.8"\n' >Cargo.toml
  expect_gate_failure bash "$tracks" rust architecture detect
  bash "$tracks" axum architecture detect
}
case_performance() {
  local work report edit
  work=$(new_workdir); cd "$work" || return 1
  printf '{"dependencies":{"astro":"1"}}\n' >package.json
  report='{"stack":"astro","mode":"apply","signal":"package.json astro","guide":"stacks/astro/core.md","tracks":[{"name":"performance","status":"pass","exit":0,"command":"check","evidence":"log","measurements":[{"command":"size app","after_command":"size app","unit":"bytes","direction":"lower","before":90,"after":80,"guards_pass":true}]}]}'
  bash "$tracks" astro performance apply <<<"$report"
  for edit in 'del(.measurements)' '.measurements[0].after_command="size other"' '.measurements[0].after=100' '.measurements[0].guards_pass=false' '.measurements |= (. + . + . + .)' '.exit=1'; do
    expect_gate_failure bash "$tracks" astro performance apply <<<"$(jq ".tracks[0] |= ($edit)" <<<"$report")"
  done
}
run_case 'reviews bind to plan content and respect explicit holds' case_handoff
run_case 'both consumers reject incomplete work and impossible dependencies' case_missing_task
run_case 'a run needs ordered closures, same-checkout evidence and delivery' case_ledger
run_case 'app conflicts and missing or reversed audit tracks stop routing' case_route
run_case 'only comparable improvements with passing checks count' case_performance
test_summary
