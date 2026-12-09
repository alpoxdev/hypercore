# Autoresearch Command Family

> 영어판: [`command-family.md`](command-family.md)

이 문서는 command 형태의 upstream example을 runtime-neutral archetype으로 해석한다. 모든 runtime이 같은 command name, syntax, hook, artifact set을 제공한다고 약속하지 않는다.

## Shared contract

모든 archetype은 Goal, Scope, Verify/Evidence, Guard, Budget, Stop, Authorization을 선언한다. Mutating loop는 다음을 따른다.

```text
Preflight -> Baseline -> Hypothesis -> Checkpoint -> Verify -> Guard
-> Decide -> Restore if needed -> Record -> Stop/Handoff
```

Bare-command upstream surface는 강제 classic config-driven execution, goal-directed orchestration, guided setup 사이를 route한다. Trustworthy predicate가 있는 archetype만 자동으로 loop하며 subjective 또는 terminal task는 single-pass 또는 human-gated일 수 있다. 고정한 surface의 loop하는 모든 command에는 기본 iteration 수가 있어 무제한 실행은 기본값이 아니라 `Iterations: unlimited` 명시적 opt-in이다.

## Bare command와 orchestration, mode 판별

Bare command는 dispatcher이며 routing은 암묵적으로 처리되지 않고 banner로 출력된다.

| Input | Mode |
|---|---|
| `Metric:` 또는 `Verify:` 선언 | classic loop, 변경 없음 |
| 평문 자연어 목표 | orchestrator |
| 아무 인자 없음 | 대화형 setup |
| `--classic` | classic 강제 |
| `--auto` | orchestrator 강제 |

Orchestration은 같은 subcommand 위에 얹는 meta-loop다. 목표를 archetype으로 분류하고 success predicate(구체적 command와 기대 결과)를 도출해 한 번 확인하고, predicate가 값을 돌려주는지 dry-run으로 증명하고, cycle budget을 출력한 뒤 `pending_verify`가 미설정 또는 `false`인 상태에서 predicate가 성립하거나 plateau에 이르거나 상한(기본 50 cycle)에 닿을 때까지 subcommand 사이를 route한다. `v2.3.01`에서는 `pending_verify`가 `true`인 동안 predicate가 충족돼도 `CONVERGED`를 보고하거나 ship gate로 진입하지 않는다. `next-hop`은 독립 검증으로 계속 route하고 `verdict`는 `BLOCKED`(`ship=no`, exit 1)를 반환한다. 5회 연속 정체에 닿으면 `PLATEAU`를 보고하기 전에 cycle 상한을 늘리지 않고 최대 2회의 fork-and-flush 라운드(`FORK`, `--no-fork` 제외)를 실행한다. Ship은 여전히 명시적 승인을 요구하며 orchestrator 스스로 코드를 수정하지 않는다.

설계에 주는 결론은 두 가지다. 도출된 predicate는 사람이 확인하기 전까지 제안된 계약이고, 이 확인 단계가 나중의 감사 가능성을 만든다. 값으로 dry-run할 수 없는 predicate는 predicate가 아니다.

## Plan

분해와 measurable selection이 필요한 broad goal에 사용한다.

- Locked rubric 또는 metric으로 bounded plan candidate를 비교한다.
- Decision rationale와 rejected alternative를 남긴다.
- Plan은 implementation이나 side effect를 승인하지 않는다.

## Debug

원인을 모를 때 사용한다.

- Hypothesis -> minimal probe -> evidence -> keep/discard hypothesis.
- Crash/timeout/parser/infra outcome을 구분해 보존한다.
- Code fix는 root-cause evidence 뒤의 새 iteration이지 failed probe를 제자리에서 다시 쓰는 작업이 아니다.

## Fix

Failure를 재현할 수 있을 때 사용한다.

- 먼저 failing behavior를 고정한다.
- Falsifiable change 하나를 만든다.
- Regression proof와 mandatory guard가 통과해야 keep한다.

## Reason

산출물이 code가 아니라 decision일 때 사용한다.

- Alternative, assumption, counterexample, disconfirming evidence를 만든다.
- Ranking 전에 decision criteria를 고정한다.
- Unresolved uncertainty를 기록하고 winner를 만들어내지 않는다.

## Probe

Bounded feasibility 또는 data gathering에 사용한다.

- Probe를 reversible하고 isolated하게 유지한다.
- Observed capability와 production readiness를 구분한다.
- Retained finding을 project-owned test, doc, follow-up plan으로 승격한다.

## Learn

Repeated evidence에서 reusable pattern을 추출할 때 사용한다.

- Independent case 두 개 이상을 요구하고 아니면 provisional로 표시한다.
- Scope와 counterexample을 기록한다.
- Repository-specific incident 하나를 universal rule로 만들지 않는다.

## Predict

나중에 score할 수 있는 forecast에 사용한다.

- Horizon, outcome schema, scoring rule, resolution source를 미리 선언한다.
- Outcome을 알기 전에 prediction timestamp를 고정한다.
- Resolution evidence 뒤 forecast를 수정하지 않는다.

## Improve

Faithful evaluator가 있는 existing artifact에 사용한다.

- Baseline behavior를 보존하고 measured weakness 하나를 다룬다.
- Style/quality score를 inherently objective number가 아니라 profile-specific evidence로 취급한다.
- Repeated adaptation이 evaluator에 overfit할 수 있으면 untouched confirmation set을 쓴다.

## Scenario

Seed feature, flow, failure domain의 edge-case coverage를 체계적으로 찾을 때 사용한다.

```text
seed -> coverage dimensions -> generate -> classify new/extension/duplicate
-> log -> saturation check -> repeat
```

- Dimension과 iteration을 제한한다.
- Declared saturation 또는 budget에서 중단한다.
- Scenario discovery는 구현이 해당 scenario를 처리한다는 증거가 아니다. Retained scenario를 project-owned test나 acceptance check로 바꾼다.

## Iteration analytics

`results.tsv` 또는 동등한 recorded evidence를 분석할 때 사용한다.

- Trend, plateau, crash cluster, invalid run, promising hypothesis를 찾는다. 문서화된 analyzer 진입점은 결과 file을 받는다. 예를 들어 `/autoresearch:evals --file *-results.tsv`다.
- Finalized outcome을 다시 labeling하지 않는다.
- Local/upstream TSV analyzer를 behavioral eval 및 legacy OpenAI Evals platform과 구분한다.

## Behavioral evals

Artifact 또는 agent trace를 outcome, process, style, efficiency로 평가할 때 사용한다.

- Candidate 전에 case, check/rubric, judge identity, aggregation을 고정한다.
- Process가 claim의 일부면 trace/tool-call/handoff evidence를 보존한다.
- [`config-and-metrics.ko.md`](config-and-metrics.ko.md)의 metric/judge reliability contract를 적용한다.

## Regression

Changed state가 green baseline을 red로 바꾸는지 검증할 때 사용한다.

- Base와 candidate를 isolated owned state에서 평가한다.
- Malformed, truncated, missing, invalid evidence는 fail closed한다.
- Unavailable dimension을 명시한다.
- Evaluable baseline을 만든 dimension이 없으면 `STABLE`을 보고하지 않는다.

## Security

기본은 read-only review와 proof다. Finding은 fix, disclosure, exploit, transmission, production access를 승인하지 않는다.

- Trust boundary와 threat model을 고정한다.
- Verification과 remediation을 분리한다.
- Credential, sensitive data, disclosure, external action은 controlling authorization rule로 route한다.

## Ship

Ship은 readiness verification 뒤 separate finalization gate로 다룬다.

1. Project-defined check를 실행하고 artifact를 검사한다.
2. Blocker와 residual risk를 보고한다.
3. Exact action이 명시적으로 승인되지 않으면 deploy, publish, push, release, destructive rollback, credential use, production mutation 전에 중단한다.
4. 승인된 finalization action 뒤 target identity와 outcome을 검증한다.

Repository override: upstream `--auto` flag는 사용자 승인이 아니다.

## Runtime별 hook 범위

Hook guardrail은 이 surface에서 가장 이식성이 낮은 부분이므로 runtime별 문장을 그대로 읽어야 한다.

- Claude Code는 native hook을 제공하고, pi는 같은 guardrail을 extension event(`tool_call`, `before_agent_start`, `input`, `session_start`, `session_shutdown`)로 옮긴다.
- OpenCode, Codex, Muse는 hook parity 없이 skill, runtime, install surface만 제공한다.
- 문서화된 hook program은 tool call과 session event를 가로채는 Node script다. scout-block, privacy-block, dangerous-cmd-block, iteration-context, subagent-context, dev-rules-reminder, simplify-gate, session-init, stop-notify가 있다.
- Hook은 defense in depth로 설명되며 security sandbox도, host permission의 대체물도 아니라고 명시한다. 또한 fail open으로 동작한다. Hook이 crash하면 차단하지 않고 exit 0으로 진단만 남긴다.

여기서 이식 규칙이 나온다. 한 runtime에만 있는 hook이나 extension event, gate를 authorization 통제로 취급하지 않는다. 사고를 줄일 수는 있지만 [`safety-and-observability.ko.md`](safety-and-observability.ko.md)가 정의하는 권한 경계를 담당할 수는 없다.

## Handoff and chaining

모든 command가 handoff를 쓴다고 가정하지 않는다. Pinned upstream v2.3.01 surface에서는 chain command가 `handoff.json`을 쓰고 downstream command가 소비한다. Local runtime은 다른 artifact를 사용할 수 있다.

Handoff는 [`core-loop.ko.md`](core-loop.ko.md)와 [`safety-and-observability.ko.md`](safety-and-observability.ko.md)를 만족할 때만 automatically resumable하다. Immutable frontier, explicit candidate, evidence, ownership, cleanup, redaction, revalidation state가 없는 summary filename은 resume contract가 아니다.

## Sources

> 출처 확인 2026-12-10. Upstream behavior는 release v2.3.01, commit `e3504cd43ba326393b8f273adad8093e0d53d234` 기준이다. Runtime별 hook 문장은 같은 commit의 README에서 가져왔다. `guide/hooks.md`는 아직 guardrail이 Claude Code 전용이라고 적고 있기 때문이다.

- [v2.3.01 release](https://github.com/uditgoenka/autoresearch/releases/tag/v2.3.01)
- [Pinned README: runtime, hook 범위, 기본이 유한한 iteration](https://github.com/uditgoenka/autoresearch/blob/e3504cd43ba326393b8f273adad8093e0d53d234/README.md)
- [Pinned root skill and router](https://github.com/uditgoenka/autoresearch/blob/e3504cd43ba326393b8f273adad8093e0d53d234/.agents/skills/autoresearch/SKILL.md)
- [Pinned orchestrator script: `pending_verify` gate와 fork-and-flush](https://raw.githubusercontent.com/uditgoenka/autoresearch/e3504cd43ba326393b8f273adad8093e0d53d234/.agents/skills/autoresearch/scripts/orchestrate.sh)
- [Pinned scenario archetype](https://github.com/uditgoenka/autoresearch/blob/e3504cd43ba326393b8f273adad8093e0d53d234/.agents/skills/autoresearch/scenario.md)
- [Pinned regression archetype](https://github.com/uditgoenka/autoresearch/blob/e3504cd43ba326393b8f273adad8093e0d53d234/.agents/skills/autoresearch/regression.md)
- [Pinned chains and handoff behavior](https://github.com/uditgoenka/autoresearch/blob/e3504cd43ba326393b8f273adad8093e0d53d234/guide/chains-and-combinations.md)
- [Pinned orchestrator mode](https://github.com/uditgoenka/autoresearch/blob/e3504cd43ba326393b8f273adad8093e0d53d234/guide/autoresearch-orchestrator.md)
- [Pinned hooks reference: defense in depth, fail open, hook 목록](https://github.com/uditgoenka/autoresearch/blob/e3504cd43ba326393b8f273adad8093e0d53d234/guide/hooks.md)
- [OpenAI skill evaluation guidance](https://developers.openai.com/blog/eval-skills)
