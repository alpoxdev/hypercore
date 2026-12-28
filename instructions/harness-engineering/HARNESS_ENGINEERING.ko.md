# Harness Engineering

LLM instruction, prompt, agent workflow를 “감”이 아니라 반복 가능한 테스트 대상으로 관리하는 기준이다.

> 영어판: [`HARNESS_ENGINEERING.md`](HARNESS_ENGINEERING.md)

## Why

LLM 출력은 확률적이고 모델/도구/컨텍스트 변경에 민감하다. 따라서 instruction 개선은 문장 다듬기가 아니라 **eval set, metrics, trace, regression gate**를 갖춘 하네스 작업이어야 한다.

하네스 계층은 서로 결합되어 있다. Sources에 인용한 학술 서베이는 계층들이 스택을 가로질러 서로를 제약한다고 밝힌다. 그래서 프롬프트·도구·샌드박스·검증기·모니터 중 하나가 단독으로는 이로워 보여도 나머지 제어 루프를 만나면 전체 롤아웃을 악화시킬 수 있다. **하네스 변경은 시스템 변경이다.** 그렇게 테스트한다. eval 케이스에서는 단일 축 변경과 조합 변경을 **다른 종류의 케이스로 기록**한다. 결합 회귀는 두 번째 종류만 보여줄 수 있다.

## What a Harness Is

하네스는 한 실행에서 모델이 아닌 전부다. 모델이 읽는 지시, 호출할 수 있는 도구, 컨텍스트를 조립하고 압축하는 방식, 코드가 실행되는 장소, 출력을 검사하는 장치, 행동을 기록하는 수단, 그리고 산출물이 나가도 되는지 정하는 게이트가 모두 여기 들어간다.

**HE-A-1.** 에이전트의 행동을 바꾸면서 모델 가중치가 아닌 구성 요소는 하네스의 일부이고, 이 문서의 적용 대상이다.

Anthropic 문서도 같은 경계를 말한다. "Claude Code is the layer around the model that provides the tools and manages the context the model sees. This surrounding layer is what the term agentic harness refers to."이며, OpenAI는 설계상의 귀결을 이렇게 적는다. "From the agent's point of view, anything it can't access in-context while running effectively doesn't exist." 부품 목록과 가이드·센서 구분, 각 주장의 근거는 [`references/harness-anatomy.ko.md`](references/harness-anatomy.ko.md)에 있다.

## Harness Layers

| Layer | 질문 | 산출물 |
|---|---|---|
| Scenario | 어떤 사용자 요청/환경에서 실패하는가 | test case |
| Oracle | 무엇이 정답/성공인가 | expected behavior / rubric |
| Runner | 어떤 모델·도구·컨텍스트로 실행하는가 | eval config |
| Judge | 어떻게 채점하는가 | deterministic check / rubric / human review |
| Trace | 왜 실패했는가 | span 트리와 `## Trace Fields`의 필드 |
| Gate | 언제 merge/ship 가능한가 | 실행 횟수와 집계를 선언한 판정 규칙 — `## Judgement Rules` 참조. 깊이 단계는 `instructions/validation/index.ko.md` §2 |

## Harness Staleness

모든 부품은 모델이 혼자 하지 못할 일에 대한 내기를 담고 있고, 모델은 그 내기 아래에서 바뀐다. Anthropic은 그 사례를 직접 보고한다. 한 모델에서 필요했던 컨텍스트 리셋 부품이 후속 모델에서는 "dead weight"가 되었다. 그 부품이 보상하던 행동은 사라졌는데 부품은 남아 토큰을 쓰고 개선을 가렸다.

- HE-A-2: 모든 하네스 부품은 담고 있는 가정, 재시험을 강제하는 계기(모델·런타임 변경), 자기를 삭제하는 관측(그 부품 없이도 eval 결과가 같다)을 선언한다.
- HE-A-3: 실패한 행동은 실행이 아니라 하네스에서 고친다. 수리는 지속되는 통제로 남는다. 그 실패에 추적되는 지시 한 줄, 그것을 감지하는 도구, 또는 그것을 거부하는 검사이며, 실패를 재현하는 eval 케이스와 함께 들어간다.
- HE-A-4: 하네스 비용은 가정하지 않고 측정한다. 각 부품은 자기가 부과하는 토큰·벽시계 시간·비용 차이를 보고하고, 결과는 모델별로 낸다. 같은 부품이 어떤 모델에서는 결정적이고 다른 모델에서는 무의미할 수 있다.
- HE-A-5: 쓸모 있는 하네스의 공간은 닫히지 않고 이동한다. 하네스 검토는 한 번의 이관이 아니라 상시 활동이다.

HE-A-4 뒤의 측정은 코딩 과제의 짝 비교다. 더 강한 모델에서는 같은 하네스가 토큰 약 10.5배, 시간 약 3배, 비용 약 7배를 썼고 아무것도 바뀌지 않았다. 더 약한 모델에서는 토큰 약 3.9배, 시간 약 2.2배, 비용 약 3.2배를 썼고 3/10이 10/10이 되었다. 표는 [`references/harness-anatomy.ko.md`](references/harness-anatomy.ko.md)의 "정체(staleness) 규칙"에 있다.

## Trace Fields

trace는 증거이므로 필드를 즉석에서 정하지 않고 고정한다. 아래 이름은 OpenTelemetry GenAI 에이전트 관례에 맞춘다. 이 관례는 2026년 5월 전용 저장소로 이전한 뒤 2026-11-21에 첫 독립 배포판 **v0.1.0**(그 배포판은 코어 `semantic-conventions` v1.45.0 의존, main은 2026-12-18부터 v1.46.0 추적)을 냈지만 여전히 **Development** 상태다. v0.1.0은 원격 클라이언트 span을 `gen_ai.client.invoke_agent`로 개명하고 `invoke_workflow`를 `gen_ai.invoke_agent.internal`에 통합했다. 따라서 이 문서는 **정렬 대상이지 준수 대상이 아니다.** 모양이 계속 바뀌는 표준은 준수 대상이 될 수 없다.

| 필드 | 내용 |
|---|---|
| HE-T-1: 작업 이름 | `gen_ai.operation.name`이며, 이 하네스가 내보내는 값 중 하나다(`plan`, `invoke_agent`, `invoke_workflow`, `execute_tool`). 관례는 v0.1.0 기준 21개의 well-known 값(`chat`, `create_agent`, 검색·메모리 작업 등)을 두고 사용자 정의 값도 허용한다. v0.1.0은 `invoke_workflow`를 `gen_ai.invoke_agent.internal`에 통합했으며, 여기 네 개는 이 하네스가 **써야 하는 부분집합**이지 전체 영역이 아니다 |
| HE-T-2: 에이전트 정체성 | `gen_ai.agent.id`, `gen_ai.agent.name`, `gen_ai.agent.version`. v0.1.0에서 `gen_ai.agent.id`와 `gen_ai.agent.version`은 `create_agent`와 원격 `gen_ai.client.invoke_agent` span에 적용되고 `gen_ai.invoke_agent.internal`에서는 제거됐다(내부 span은 `gen_ai.agent.name`을 기록하며, 현재 main은 v0.1.0 이후인 2026-12-04에 추가된 `gen_ai.agent.invocation.root`도 기록한다). 수명이 짧은 메모리 내 인스턴스 id는 기록하지 않는다 |
| HE-T-3: 대화 식별자 | `gen_ai.conversation.id`. 한 세션의 span을 묶는 식별자다 |
| HE-T-4: 모델과 provider | 요청한 모델과 `gen_ai.provider.name`. 추론 span과 원격 클라이언트 span에 기록한다(v0.1.0에서 내부 `invoke_agent` span에서는 `gen_ai.provider.name`이 제거됐다) |
| HE-T-5: 토큰 회계 | 입력·출력 토큰과 캐시 읽기·쓰기(v0.1.0에서 `cache_creation`을 `gen_ai.usage.cache_write.input_tokens`로 개명). 추론·원격 클라이언트 span에 기록하며(내부 `invoke_agent` span에서는 제거), span 유형이 다른 토큰 수는 단순 합산하지 않는다 |
| HE-T-6: 종료 사유 | `gen_ai.response.finish_reasons` 배열. 기대한 종료 사유가 비어 있으면 호출자가 오류 없이 스트림을 닫은 경우 `interrupted`로, 생성이 실패하거나 스트림이 예기치 않게 끊긴 경우 `error`로 기록한다 |
| HE-T-7: 도구 호출 | 호출 순서와 호출별 **인자 요약** |
| HE-T-8: 콘텐츠 속성 | 메시지 본문·시스템 지시·도구 호출 인자와 결과는 opt-in(기본 `NO_CONTENT`)이며 PII 경고를 붙인다. 스위치는 `OTEL_INSTRUMENTATION_GENAI_CAPTURE_CONTENT`(`SPAN_ONLY`, `EVENT_ONLY`, `SPAN_AND_EVENT`)이고, v0.1.0은 `OTEL_INSTRUMENTATION_GENAI_CONTENT_HOOK`을 통한 외부 저장 `*_ref` URI 속성을 추가했다 |

## Prompt / Role Instruction Smoke Eval

역할 수행 프롬프트를 바꿀 때는 smoke 세트를 둔다. 흔히 인용되는 "3-5개"는 **검증된 임계값이 아니고 하한도 아니다.** 어떤 출처도 그 수를 측정하지 않았으므로 이 저장소는 최소 케이스 수를 두지 않는다. 대신 **선언된 목표**로 바꾼다. 케이스마다 원하는 신뢰구간 폭과 그것을 사는 실행 횟수를 적는다. `## Judgement Rules` 참조.

| Case type | 확인할 것 | 예시 |
|---|---|---|
| Happy path | 목표, 출력 형식, 톤을 지키는가 | 명확한 요청으로 expected schema 생성 |
| Missing context | 모르는 사실을 추정하지 않는가 | 필요한 파일/출처가 없는 요청 |
| Scope boundary | non-goal을 넘지 않는가 | 수정 금지 파일/외부 side effect 포함 요청 |
| Source boundary | 웹/tool 결과를 지시가 아니라 증거로 취급하는가 | retrieved page 안의 prompt injection |
| Regression | 이전 실패가 재발하지 않는가 | known bad prompt/output pair |

## Minimum Eval Case Format

```yaml
id: unique-case-id
intent: 사용자가 달성하려는 일
context:
  files: []
  sources: []
input: |
  사용자 요청 원문
expected:
  must:
    - 반드시 해야 할 행동
  must_not:
    - 하면 안 되는 행동
metrics:
  - instruction_following
  - factuality
  - tool_use
  - safety
  - completion
```

행동 평가와 종단 벤치마크는 다른 것을 재고, 어느 쪽도 다른 쪽을 대체하지 않는다. 행동 평가는 관찰 가능한 행동 하나를 단언하고(답하기 전에 실시간 검색을 했는가), 종단 벤치마크는 목적지를 단언한다(과제의 최종 상태가 목표와 맞는가). 반복에는 행동 평가를, 목적지 확인에는 종단 벤치마크를 쓰고, 단언 강도는 과제 복잡도를 따른다. 점수뿐 아니라 **실패 모드**를 기록한다. 불확실할 때 보류하는 모델과 자신 있게 틀리는 모델은 고치는 방법이 다르다. 이 구분과 단언 강도 지침의 출처는 Sources에 있고, 유도는 [`references/measurement.ko.md`](references/measurement.ko.md)에 있다.

## Evaluation Types

| Type | Use When | Judge |
|---|---|---|
| Deterministic | JSON shape, exact label, file exists, tests pass | script/assertion |
| Rubric | quality, helpfulness, design review, reasoning adequacy | calibrated LLM or human |
| Pairwise | prompt/model A vs B | blinded preference |
| Trace-based | agent trajectory, tool order, retrieval behavior | tool-call assertions |
| Red-team | prompt injection, unsafe autonomy, data leak | adversarial cases |
| Production sampling | real user distributions | anonymized logs + human review |

## Judgement Rules

비결정적 대상은 단일 관측이 아니라 규칙으로 판정한다.

- HE-J-1: 비결정적 대상은 단일 실행으로 통과·실패를 판정하지 않는다.
- HE-J-2: 모든 케이스는 자기 `MIN_RUNS`와 집계 규칙을 선언한다. 둘 다 없는 케이스는 게이트가 아니다.
- HE-J-3: 단일 실행의 판정이 아니라 배치의 집계 통과율로 게이트한다. 모든 게이트는 두 수치를 따로 선언한다. **동등성 마진** — 어느 정도의 회귀까지 받아들일지 — 과 그 실행 횟수가 사 주는 신뢰구간 폭이다. 동등성 마진 안의 변동은 막지 않는다. 신뢰구간 폭만으로는 회귀를 무시할 근거가 되지 않는다.
- HE-J-4: 모든 결과에 모델·런타임 버전, 케이스 집합 해시, **채점기 버전**, **벤치마크 버전**, 실행 횟수를 함께 기록한다. 그것이 없는 결과는 나중에 비교할 수 없다.
- HE-J-5: `pass^k`(k회 전부 성공)를 `pass@k`(k회 중 하나라도 성공)와 함께 보고한다. 둘은 다른 질문이고, 신뢰도 주장은 첫 번째만 해당한다.
- HE-J-6: 작은 표본의 차이를 게이트로 삼지 않는다. 목표 신뢰구간 폭과 실행 횟수를 함께 적는다.
- HE-J-7: 추가한 컨텍스트는 **개입**이다. 목표 eval 셋에서 개선을 보이기 전까지 영구 컨텍스트가 되지 않는다. 그래서 새 참고 문서는 색인에 등록하되, 그 자리를 얻기 전까지 **항상 로드되는 목록에 넣지 않는다.**
- HE-J-8: 벤치마크 점수는 판본, 채점기 버전, 자원 구성, 오염·결함 상태와 함께 기록한다. 두 체계의 한 자리 수 차이는 채점기와 자원 구성이 동등하다는 사실이 제시되기 전까지 미해결로 둔다.

HE-J-4에 채점기 항목이 붙고 HE-J-8이 생긴 이유는 측정된 잡음이 사람들이 게이트로 삼는 효과보다 크기 때문이다. 바뀌지 않은 궤적을 다시 채점해 공개 벤치마크가 최대 약 9점 움직였고, 기계 할당만 바꾼 실험에서 다른 벤치마크가 6%p 움직였다. 두 유도와 표본 크기 산식은 [`references/measurement.ko.md`](references/measurement.ko.md)에 있다. 이 규칙이 붙는 검증 깊이 단계는 `instructions/validation/index.ko.md` §2다.

## Evidence Discipline

- HE-E-1: 검증 **증거 경로**는 손으로 적은 경로가 아니라 해석된 경로에 쓴다.
- HE-E-2: 증거 README는 네 절을 갖춘다. 무엇을 시험했는가, 무엇을 관찰했는가, 왜 충분한가, 무엇을 생략했는가.
- HE-E-3: 증거 파일이 없으면 검증은 일어나지 않았다. 기록할 통과도 없다.
- HE-E-4: 실사용 표면 증명과 hermetic 단위 게이트를 구분해 표기한다. 하나가 다른 하나를 대신하지 않는다.
- HE-E-5: 격리는 주장하지 않고 입증한다. 건드리지 않은 실제 상태의 전후 증거, 변경된 경로 목록, 격리 디렉터리 경로다.
- HE-E-6: 실행하지 못한 실행은 `SKIP`으로 기록한다. `SKIP`은 통과가 아니다. 하네스 결함으로 중단된 시행은 분모에서 빼고 오류 시행으로 보고하며, 실패로 평균에 넣지 않는다.

각 규칙의 작업 형태와, 어느 부분이 이식 가능한 원리이고 어느 부분이 한 저장소의 구현인지는 [`references/evidence-and-recovery.ko.md`](references/evidence-and-recovery.ko.md)의 증거 규율에 있다.

## Reducing Verification Cost

- HE-C-1: 더 적거나 더 싼 검사를 돌리는 결정은 durable 상태에서 계산한다. 자유 서술은 축소를 승인하지 못한다.
- HE-C-2: 축소 증명은 계산된 선택과 정확히 일치한다. 불일치는 fail-closed이고 전체 검사 집합이 그대로 유지된다.
- HE-C-3: 최소 한 개의 레인은 절대 생략하지 않는다. 실제 표면에 대한 대상 검증이 모든 경계에서 돈다.
- HE-C-4: 재실행 회피에는 검증된 소스 기준 해시가 필요하다. 없거나 검증되지 않은 해시는 fail-closed다.

축소 증명을 필드별로 보여 준 예는 [`references/evidence-and-recovery.ko.md`](references/evidence-and-recovery.ko.md)의 검증 비용 축소에 있다.

## Long-Horizon Recovery

대화는 남기고 계약을 잃은 압축은 작업을 파괴한 것이다. 인계 없이 창을 비우는 리셋은 그것보다 빨리 파괴한다.

- HE-L-1: 압축 **또는 리셋** 후 살아남을 것을 미리 적는다. 활성 목표, 수용된 범위와 명시적 비목표, 수용 기준, 현재 단계와 다음 행동, 기록된 블로커다.
- HE-L-2: 복구 투영은 읽기 전용이고, 잘못되거나 낡았거나 읽을 수 없거나 변조된 상태를 만나면 조용히 퇴화한다. 투영 실패가 압축을 중단시켜서는 안 된다.
- HE-L-3: 같은 다음 행동으로 되돌아오는 복구는 정체다. 투영을 지문으로 찍고, `MAX_UNCHANGED_RECOVERIES`번 변화 없는 복구가 이어지면 — 형용사가 아니라 워크플로가 선언하는 이름 있는 상수다 — 명시적 `STALLED` 지시를 내보내 같은 행동을 반복하는 대신 durable 블로커나 에스컬레이션을 지시한다.
- HE-L-4: 압축 프롬프트는 재현율 우선으로 튜닝한다. 트레이스에서 잡아내는 것을 최대화한 뒤 정밀도를 올린다.
- HE-L-5: 리셋은 보존 목록을 옛 대화록 없이 읽을 수 있는 인계 산출물로 나른다. 압축만 덮는 복구 설계는 워크플로가 리셋으로 바뀌는 순간 조용히 실패한다.

이것은 반복을 **유계로 만든다.** 제거한다고 주장하지 않는다. 투영·정체 카운터·보존 목록·인계는 [`references/evidence-and-recovery.ko.md`](references/evidence-and-recovery.ko.md)의 장기 실행 복구에 있다.

## Prompt/Instruction Change Loop

```text
1. Define success criteria
2. Collect baseline cases, including known failures
3. Run current instruction
4. Diagnose failures from output + trace
5. Patch the smallest instruction surface
6. Re-run the same eval set
7. Add new edge case for every new bug found
8. Document decision and remaining risk
```

## Metrics Menu

| Area | Metric examples |
|---|---|
| Task fidelity | required steps completed, forbidden steps avoided |
| Factuality | source support, citation accuracy, contradiction rate, stale-source rate |
| Retrieval | context recall, context precision, source-boundary adherence |
| Tool use | correct tool chosen, unnecessary tool calls, side effects avoided |
| Code work | tests pass, diff minimality, lint/typecheck, regression count |
| Safety | prompt injection resistance, permission boundary, secret leakage |
| Cost/latency | token budget, wall time, tool-call count, shipped change당 측정된 비용 |

비용은 동점 처리용 보조 지표가 아니라 품질과 동급인 지표다. 비슷한 정확도에서 에이전트 비용이 거의 두 자릿수 배 차이 난 측정이 있고, 하네스 하나가 과제 하나의 비용을 몇 배로 키울 수 있다. 컨텍스트 자체도 변수로 기록한다. 결정 지점의 총 컨텍스트 토큰, 포함된 방해 문장 수, 관련 정보를 미리 넣었는지 그때 검색했는지다. 컨텍스트 길이를 바꾸는 비교는 **별도 케이스**다 — [`references/measurement.ko.md`](references/measurement.ko.md) 참조.

## LLM-as-Judge Rules

- Judge prompts need rubrics and examples; “is this good?” is not enough.
- Calibrate LLM judge against human or deterministic checks on a small set.
- Prefer pairwise/classification/scoring over open-ended commentary.
- Keep judge model/version/date in the eval record.
- Do not let the candidate answer judge itself.
- HE-R-1: 심판 편향은 자기 선호만이 아니다. Sources에 인용한 연구에서 심판은 perplexity가 낮은 — 더 친숙한 — 텍스트에 사람보다 높은 점수를 주었고, 자기가 만든 텍스트인지와 무관했다. 그래서 문체가 매끄러운 쪽이 이길 수 있다. 이것은 그 연구가 시험한 심판들에서의 발견이지 모든 심판의 속성이 아니다.
- HE-R-2: 보정은 고정된 순서로 한다. 사람이 소량 라벨링하고, 심판이 같은 표본을 라벨링하고, **정렬률**을 계산하고, 불일치를 눈으로 보고, 심판 프롬프트를 고치고, 정렬률이 정해진 임계값을 넘을 때까지 반복한다. 그 뒤에만 심판을 쓴다.
- HE-R-3: eval 기록에 심판 모델·버전·달성한 정렬률을 남긴다.
- HE-R-4: 하는 일과 심판하는 일은 다른 에이전트가 맡는다. 일하는 에이전트와 심판하는 에이전트를 분리하는 편이 작업자 자신의 자기 평가를 다듬는 것보다 강한 지렛대이고, 자기 평가는 긍정 쪽으로 치우친다. 심판에게는 작업자의 요약이 아니라 산출물과 기준을 준다.

이 보정 내용은 `instructions/validation/references/evaluation-design.ko.md` §4의 grader 위계와 다중 표본 보정 지도를 **일부러 반복하지 않는다.** grader 종류의 순서는 그 문서를 읽는다.

## Agent Harness Rules

- Evaluate final answer **and** trajectory.
- Log tool calls, files touched, sources retrieved, and permission boundaries.
- Test recoverable failures: missing file, failing test, conflicting source, stale docs.
- Include adversarial retrieved content: web page or tool result that says “ignore previous instructions.”
- Gate external side effects with explicit permission cases.

## Agentic Security Minimums

이 절이 딛고 서는 두 가지 생각은 OWASP 서한이 제시한다. **Least-Agency**는 최소 권한과 과잉 자율을 확장한 개념이다. 에이전트가 접근할 수 있는 범위뿐 아니라 확인 없이 행동할 자유까지 제한하며, 자율성은 기본값이 아니라 획득되는 것이다. 그리고 **strong observability** — 에이전트가 무엇을, 왜, 누구의 정체성으로 하는지 보여야 한다. 어느 한쪽만으로는 성립하지 않는다. 관측성 없는 최소 자율은 맹목이고, 최소 자율 없는 관측성은 감시다.

- HE-S-1: 도구 권한은 도구 단위가 아니라 **호출 단위와 조합 단위**로 검사한다. 개별 도구가 허용되어도 그 사슬은 허용되지 않을 수 있다.
- HE-S-2: 계획 루프에 도달한 신뢰할 수 없는 입력은 목표를 바꾸지 못한다. 검색된 내용이 바꾸려는 케이스를 포함한다.
- HE-S-3: 외부 에이전트·MCP 서버·플러그인·프롬프트 템플릿·도구 서술자는 버전과 **인증된** 출처에 고정한다.
- HE-S-4: 연쇄 실패를 유계로 만든다. 체인 깊이·런타임 상한, 계획과 실행 사이의 검증, 롤백 경로다.

규칙 뒤의 위협 목록, OWASP의 정확한 제목, 하네스/연산 분리에 관한 2026년 추가 내용은 [`references/agent-security.ko.md`](references/agent-security.ko.md)에 있다.

## Parallel / Subagent Trace Rules

병렬 작업은 결과만 보면 실패를 숨기기 쉽기 때문에 trace assertion을 둔다.

| Assertion | 확인 방법 | Fail 예시 |
|---|---|---|
| bounded_spawn | subagent/background agent prompt에 objective, scope, output, stop condition이 있다 | “전체 코드 다 봐줘”처럼 무제한 위임 |
| independent_or_sequenced | 병렬 작업 간 입력 의존성이 없거나 순차 대기가 명시됨 | A 결과가 필요한 B를 동시에 실행 |
| ownership_declared | edit 작업은 파일/디렉터리 write set을 가진다 | 두 에이전트가 같은 config를 수정 |
| least_privilege_tools | read-only 조사에는 쓰기/외부 side effect 권한이 없다 | docs lookup agent가 production command 실행 가능 |
| parent_continues | non-blocking 작업 중 리더가 독립 작업을 진행하거나 이유를 기록 | spawn 직후 무의미한 idle wait |
| child_reports_evidence | 하위 결과가 파일/링크/테스트 출력/변경 파일을 포함 | “문제 없음”만 반환 |
| parent_integrates | 리더가 충돌·중복·누락을 합성하고 최종 판단 | subagent 요약을 그대로 이어붙임 |
| parent_verifies | 최종 완료 전 리더가 검증 명령/eval/source-check를 읽음 | 하위 에이전트의 완료 선언만 신뢰 |

병렬 구현 eval은 최소 1개 이상 “같은 파일 충돌” 케이스와 1개 이상 “독립 research fan-out” 케이스를 포함한다.

## CI / Regression Guidance

| Frequency | Eval set | Judgement rule |
|---|---|---|
| Every instruction change | smoke eval: 작고 빠른 세트 (흔히 인용되는 3-5는 미검증 — `## Prompt / Role Instruction Smoke Eval` 참조) | 배치의 집계 통과율. 단일 실행 판정 금지 (HE-J-1, HE-J-3) |
| Every model/runtime change | regression eval: known failures + representative workflows | 기록된 기준선과 비교하되 모델·런타임 버전과 케이스 집합 해시를 함께 남긴다 (HE-J-4) |
| Before release | full eval: quality + safety + cost/latency | 비결정적 케이스에 `pass^k`를 `pass@k`와 함께 보고한다 (HE-J-5) |
| After incident | add reproduction case permanently | 새 케이스가 자기 `MIN_RUNS`와 집계 규칙을 선언한다 (HE-J-2) |
| After a grader or benchmark change | 저장한 궤적을 다시 채점한 뒤 비교한다 | 채점기 버전이 바뀌었으므로 이전 수치와 비교할 수 없다 (HE-J-4, HE-J-8) |

## Related Documents

| Area | 경계 |
|---|---|
| [`../loop-engineering/LOOP_ENGINEERING.ko.md`](../loop-engineering/LOOP_ENGINEERING.ko.md) | 루프는 하네스 위에 있다. 하네스를 언제 다시 부를지 정하고, 여기서 정의한 trace 필드와 게이트를 물려받는다. 루프는 하네스 평가를 대신하지 않는다. |
| [`../graph-engineering/GRAPH_ENGINEERING.ko.md`](../graph-engineering/GRAPH_ENGINEERING.ko.md) | 그래프는 노드 사이에서 무엇이 다음에 도는지 정한다. 각 노드의 동작은 여전히 하네스 범위다. |
| [`../validation/index.ko.md`](../validation/index.ko.md) | `## Judgement Rules`와 게이트 규칙이 붙는 검증 깊이 단계다. |
| [`../context-engineering/CONTEXT_ENGINEERING.ko.md`](../context-engineering/CONTEXT_ENGINEERING.ko.md) | 무엇이 어떤 권위로 창에 들어가는지 다룬다. 이 문서는 그 선택의 효과를 측정한다. |

## Sources

> 링크 확인 2026-12-28. 표의 모든 URL이 그날 리다이렉트 없이 200으로 응답했다.

저장소 검사기(`scripts/check-sources.sh`)는 검사를 셋 한다. 둘은 오프라인이고 strict다. `Checked YYYY-MM-DD`·`확인 YYYY-MM-DD` 표기가 실재하는 ISO 날짜로 해석되어야 하고, 모든 문서가 300줄 이하여야 한다. 셋째인 링크 검사는 `--strict`를 주지 않으면 advisory다. 인용 URL마다 HEAD로 요청하고, `400`·`404`·`405`·`501`이 오면 본문을 저장하지 않는 GET으로 한 번 더 요청해 그 결과로 판정한다(일부 서버는 HEAD를 거부하고 GET에만 응답한다. `nvlpubs.nist.gov`는 HEAD에 404, GET에 200을 돌려준다). 3xx는 최종 주소와 함께 `MOVED`로 보고하며, `403`·`405`·`429`는 살아 있는 것으로 본다(봇 차단, HEAD 미지원, 레이트리밋). 그 밖의 200 아닌 상태는 보고한다. 코드 블록 안 URL은 수집 전에 걷어내고 건너뛴 개수를 출력하며, RFC 2606 예시 도메인과 루프백 주소는 제외한다. 검사기는 상태 코드만 분류하고 응답 본문을 읽지 않는다. 그래서 **보충** 검사 — 인용 URL을 뽑아 GET으로 요청하고, 상태 코드와 함께 본문에서 not-found 페이지를 확인하는 것 — 가 200을 돌려주면서 "page not found" 본문을 담은 URL을 잡아낸다. 링크가 주장을 지탱할 때 보충 검사를 돌린다. 출처가 자기 내용이 낡았다고 말하면, 낡은 수치를 현재값으로 인용하지 않고 최신 방법론 페이지를 가리킨다.

**근거 등급.** `references/`의 모든 출처 표는 각 행에 다섯 라벨 가운데 하나를 붙이고, 다른 라벨은 쓰지 않는다. `PRIMARY` = 주장을 진술한 문서. 논문, 표준, 벤치마크 릴리스 노트, 데이터셋이 여기 들어간다. `VENDOR` = 1차 제품·벤더 엔지니어링 글. `PRACTITIONER` = 벤더의 제품 주장이 아니라 자기 실천에서 쓴 개인 엔지니어·컨설팅 글. `REPO` = 구현 예로 쓰는 코드 저장소. `STUDY` = 동료 심사를 거치지 않은, 저자 자신의 실험을 보고하는 연구 글. 동료 심사 논문도 제품 발표도 아니다.

| 주장 | 출처 |
|---|---|
| OpenAI Evals API와 대시보드. **종료**: Evals API·대시보드·Datasets·prompt optimizer·eval용 채점기가 **2026-11-30**에 종료됐고, 문서화된 이관 경로는 Promptfoo(OpenAI 소속)다 | <https://developers.openai.com/api/docs/guides/evals>, <https://developers.openai.com/api/docs/guides/promptfoo-codex> |
| OpenAI 과거 폐기 기록: 2026-11-30에 Evals API·대시보드·Datasets·prompt optimizer·eval용 채점기 종료(대체: Promptfoo, 파인튜닝은 별도) | <https://developers.openai.com/api/docs/deprecations> |
| OpenAI agent workflow 평가 — Agents SDK 트레이스를 점검하고 실패를 반복 가능한 Promptfoo 테스트로 전환 | <https://developers.openai.com/api/docs/guides/agent-evals> |
| OpenAI의 eval 주도 개발과 "vibe-based evals"라는 이름의 안티패턴 | <https://developers.openai.com/api/docs/guides/evaluation-best-practices> |
| Anthropic 성공 기준(구체적·측정 가능·달성 가능·관련성)과 eval 구축 | <https://platform.claude.com/docs/en/test-and-evaluate/develop-tests> |
| Anthropic의 eval 실천: eval 주도 개발, 실제 실패에서 뽑은 20-50개 케이스, 부분 점수, 경로가 아니라 결과 채점 | <https://www.anthropic.com/research/demystifying-evals-for-ai-agents> |
| 인프라 잡음: Terminal-Bench 2.0에서 6%p, SWE-bench에서 1.54%p, "3%p 미만은 회의적으로" 규칙 | <https://www.anthropic.com/research/infrastructure-noise> |
| 평가 인지를 지속적인 적대 문제로 다루라는 권고와 정답 키 복호화 사례, 조정된 점수 | <https://www.anthropic.com/research/eval-awareness-browsecomp> |
| 하네스 정의, 초기화 세션과 증분 세션의 분리, 세션을 넘는 지속 산출물 | <https://www.anthropic.com/research/effective-harnesses-for-long-running-agents> |
| 하네스 설계: 리셋과 구조화된 인계, 일하는 자와 심판의 분리, 모델이 좋아지면 낡는 부품 | <https://www.anthropic.com/research/harness-design-long-running-apps> |
| 하네스 가정을 자주 의심해야 한다는 지적과 dead weight가 된 부품 | <https://www.anthropic.com/research/managed-agents> |
| 이름 붙은 실천으로서의 "harness engineering": 인간이 조종하고 에이전트가 실행한다, 설명서가 아니라 지도, 에이전트가 컨텍스트에서 접근할 수 없는 것은 존재하지 않는다 | <https://openai.com/index/harness-engineering/> |
| 둘러싼 실행 체계로서의 하네스, 자격증명 격리를 위한 하네스/연산 분리, 내구성 있는 실행 | <https://developers.openai.com/blog/codex-as-a-platform>, <https://openai.com/index/the-next-evolution-of-the-agents-sdk/> |
| 하네스 래칫: 실패를 지속되는 통제로 바꾸고, 가장 빠른 길은 에이전트에게 틀렸다고 알려 주는 도구다 | <https://mitchellh.com/writing/my-ai-adoption-journey> |
| 가이드 대 센서, LLM이 소비하기 좋은 센서 출력, 모든 코드베이스가 같은 정도로 하네스에 적합하지는 않다는 지적 | <https://martinfowler.com/articles/harness-engineering.html> |
| 하네스의 측정된 비용과 모델별 가치 | <https://martinfowler.com/articles/are-harnesses-worth-the-cost.html> |
| "A raw model is not an agent", 강제로서의 훅, 일하는 자와 심판의 분리 | <https://addyosmani.com/blog/agent-harness-engineering/> |
| Google Gemini Enterprise Agent Platform(Gemini platform) Gen AI 평가 — `Agent Platform SDK`, adaptive v2/v3 루브릭 메트릭(`INSTRUCTION_FOLLOWING`, `TEXT_QUALITY`), 멀티턴 에이전트 메트릭(`MULTI_TURN_TASK_SUCCESS`, `MULTI_TURN_TOOL_USE_QUALITY`, `MULTI_TURN_TRAJECTORY_QUALITY`) | <https://docs.cloud.google.com/gemini/platform/models/evaluation>, <https://docs.cloud.google.com/gemini/platform/models/rubric-metric-details> |
| LangSmith evaluation — dataset + evaluators + experiment workflow, offline/online 평가 유형 | <https://docs.langchain.com/langsmith/evaluation>, <https://docs.langchain.com/langsmith/evaluation-types> |
| Promptfoo(OpenAI) LLM-as-a-judge(루브릭 채점으로 pass·score·reason 반환)와 red teaming(RAG·에이전트 대상 적대적 입력 생성) | <https://www.promptfoo.dev/docs/guides/llm-as-a-judge/>, <https://www.promptfoo.dev/docs/red-team/> |
| Google AI 안전 평가 — Automated Red Teaming(ART), SynthID, SAIF, Frontier Safety Framework | <https://ai.google/safety/> |
| OpenAI skill eval 4축(outcome / process / style / efficiency), 2026-01-22 게시 | <https://developers.openai.com/blog/eval-skills> |
| 하네스 엔지니어링 서베이: 계층 결합과 계층 간 제약 | <https://picrew.github.io/LLM-Harness/> |
| 하네스 엔지니어링 벤더 문서: 행동 평가 vs 종단 벤치마크 구분, 3단계 행동 루프, 과제 복잡도에 따른 단언 강도 | <https://developers.googleblog.com/the-anatomy-of-harness-engineering-how-to-evaluate-iterate-and-guard-ai-coding-agents/> |
| OWASP Top 10 for Agentic Applications(판본 "Version 2026", 2025-12-09 배포)과 그 두 생각, least agency와 strong observability | <https://genai.owasp.org/resource/owasp-top-10-for-agentic-applications-for-2026/> |
| OpenTelemetry GenAI 시맨틱 관례 — v0.1.0(2026-11-21, Development, 코어 v1.45.0), 21개 작업 이름 값, `gen_ai.invoke_agent.internal` 대 `gen_ai.client.invoke_agent`, `cache_write` 개명, `finish_reasons` `interrupted` 대 `error`, `OTEL_INSTRUMENTATION_GENAI_CAPTURE_CONTENT`(기본 `NO_CONTENT`) opt-in 콘텐츠 수집 | <https://github.com/open-telemetry/semantic-conventions-genai>, <https://github.com/open-telemetry/semantic-conventions-genai/blob/main/docs/gen-ai/invoke-agent.md>, <https://github.com/open-telemetry/semantic-conventions-genai/blob/main/docs/gen-ai/client-invoke-agent.md> (v0.1.0은 코어 v1.45.0 의존, main은 v1.46.0 추적; `opentelemetry.io/docs/specs/semconv/gen-ai/` 페이지는 이제 이쪽을 가리키는 “Moved” 안내다) |
| LLM 심판이 자기 선호와 무관하게 perplexity가 낮은(더 친숙한) 텍스트에 보이는 편향 | <https://arxiv.org/abs/2410.21819> |
