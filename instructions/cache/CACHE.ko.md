# 프롬프트와 스킬 캐싱

> 영어판: [`CACHE.md`](CACHE.md)

**목적**: 런타임이 프롬프트, 스킬, instruction 파일을 매 턴 다시 전송할 때, 변하지 않는 부분을 앞에 두고 매 턴 바뀌는 부분을 뒤에 두도록 구성한다. 그러면 프로바이더의 프롬프트 캐시가 반복 작업을 다시 처리하지 않고 재사용할 수 있다.

이 문서는 **캐시 친화적으로 작성하는 방법**을 다룬다. 리서치 산출물을 보관하는 이야기가 아니다. 로컬 리서치 캐시는 [`../README.ko.md`](../README.ko.md)에서 다룬다.

## 1. 동작 원리

대부분의 프로바이더 프롬프트 캐싱은 요청의 **접두부(prefix)** 를 재사용한다. 도구 정의, 시스템 내용, 메시지 이력이 그 대상이다. 캐시 적중은 캐시 지점까지 렌더링된 접두부가 프로바이더가 이전에 캐시한 내용과 일치해야 성립한다. 여기서 두 가지 결론이 나오고, 아래 모든 규칙이 여기서 파생한다.

- **재사용은 위치의 문제다.** 요청 앞부분이 바뀌면 그 뒤 전체의 재사용을 잃을 수 있다. 시스템 프롬프트를 고치는 비용이 마지막 메시지를 고치는 비용보다 크다.
- **순서도 내용의 일부다.** 같은 항목이라도 순서가 다르면 다르게 렌더링될 수 있으므로, 재정렬은 아무 일도 아닌 게 아니라 미스가 될 수 있는 변경이다.

이 모델에는 두 가지 한계가 있다.

- **명시적 캐시 객체는 프로바이더별 예외다.** Google의 현행 Gemini 4 모델과 Interactions API는 암시적 접두부 캐싱만 지원하므로 아래 안정 접두부 계약이 그대로 적용된다. 캐시 객체를 만들어 id로 참조하는 명시적 캐싱은 Gemini 3와 Gemini 2.5의 레거시 `generateContent` 베타(`v1beta`)에만 한정되며, 이 방식에만 접두부 규칙이 느슨하게 적용된다.
- **문제가 되는 것은 재사용 구간뿐이다.** 어떤 변경이 그 앞부분까지 반드시 무효화하는 것은 아니다.

경계를 어디까지 고를 수 있는지는 프로바이더마다 다르다. Anthropic은 요청당 캐시 지점을 4개까지 허용하며 자동 또는 명시로 배치한다. OpenAI는 GPT-5.6 이후 요청에서 개발자가 표시한 지점에만 캐시를 쓰도록 제한할 수 있다. Google은 암시적 캐싱(Gemini 4와 Interactions API의 유일한 방식)에서 자동 접두부 일치를 쓰며, 명시적 캐시 객체는 Gemini 3와 2.5의 레거시 `generateContent`에만 남긴다. 경계를 고를 수 없으면 프로바이더가 경계를 정하므로, 안정적인 것을 앞에 두는 규칙이 설계 전체를 떠받쳐야 한다.

최소 캐시 길이, TTL, 가격은 프로바이더와 모델마다 다르다. 최신 수치는 이 계약보다 빨리 바뀌므로 여기 두지 않고 [`references/provider-cache-facts.ko.md`](references/provider-cache-facts.ko.md)에 둔다.

## 2. 프롬프트 작성 규칙

| 규칙 | 실천 |
|---|---|
| 안정적인 것을 먼저 | 역할, 규칙, 도구 스키마, 참고 자료를 앞에 둔다. 현재 사용자 턴, 검색된 문서, 방금 읽은 파일은 뒤에 둔다 |
| 관련 호출을 가까이 모은다 | 캐시된 접두부는 TTL로 만료된다. 접두부를 공유하는 요청을 하루에 흩어 보내지 말고 묶어서 보낸다 |
| 접두부에 변동값을 넣지 않는다 | timestamp, "현재 날짜", 요청 ID, 세션 ID, 항목 개수, 환경 경로를 시스템이나 역할 텍스트에 두지 않는다 |
| 결정적 순서 | 순서에 의미가 없는 곳에서는 순서를 결정적으로 유지하고, map·set 순회 순서에 의존하지 않는다. 작업에 의미가 있는 순서는 보존한다 |
| 도구 표면 고정 | 도구를 추가·제거·재정렬하거나 설명을 바꾸면 세션 전체의 접두부가 무효가 된다. 한 실행 안에서는 도구 목록을 고정 계약으로 취급한다 |
| 세션 중 재작성 금지 | context 맨 앞에 갱신된 상태를 다시 심지 않는다. 갱신은 뒤쪽 메시지로 덧붙인다 |
| 정본 블록 하나 | 거의 같은 시스템 블록 두 개는 서로 다른 접두부 두 개다. 규칙마다 집을 하나만 두고 참조한다 |
| 안정된 구간 끝에서 끊는다 | 요청마다 동일한 마지막 블록 뒤에 캐시 경계를 둔다. 쓰기 요금이 붙는 프로바이더에서는 그 경계 뒤 내용이 캐시에 쓰이지 않고 일반 입력 요율로 처리된다 |

쓸 만한 검사: 같은 세션의 1턴과 5턴 요청을 diff했을 때, 차이가 끝부분에만 있어야 한다.

## 3. 스킬 작성 규칙

런타임이 스킬의 `SKILL.md`와 시스템 수준 스킬 목록을 매 세션에 로드하면, 그 텍스트가 재사용 접두부의 일부가 된다. 아래 규칙은 해당 런타임이 실제로 다시 전송하는 부분에 적용한다.

| 규칙 | 실천 |
|---|---|
| 로드되는 머리를 안정적으로 | 런타임이 스킬 이름과 트리거 설명을 매 세션에 나르면 그 텍스트가 접두부의 일부다. 세션마다가 아니라 의도적으로, 묶어서 고친다 |
| 변동값을 머리에서 빼낸다 | "마지막 확인일", 버전 고정, 개수, 장비 경로는 파일 아래나 `references/` 파일에 둔다 |
| 리소스 순서 고정 | 번들 파일을 안정된 순서로 나열하고 안정된 이름으로 참조한다 |
| 길이가 아니라 안정성으로 나눈다 | 안정된 계약 문장은 `SKILL.md`에, 빨리 변하는 세부는 `references/`에 둔다. 그래야 세부를 갱신할 때 접두부가 흔들리지 않는다 |
| 트리거를 흔들지 않는다 | 스킬 이름을 바꾸거나 설명 문구를 고치면 그 스킬을 로드하는 모든 세션의 캐시 접두부가 무효가 된다 |

## 4. 캐시를 무효화하는 것

- 시스템 프롬프트, 스킬 텍스트, 또는 앞선 메시지의 수정.
- 도구 목록이나 도구 스키마 변경. 스키마를 바꾸는 MCP 서버 재연결도 포함된다.
- 내용이 같은데 순서만 바꾸는 것.
- 요청 사이의 TTL 만료.
- 다른 캐시 범위나 라우팅 키. 접두부를 공유한다고 캐시가 자동으로 공유되지는 않는다.
- 프롬프트에 렌더링되는 요청 설정의 변경. Anthropic은 thinking 설정, `output_config.effort`, `speed: "fast"` 대 표준 모드, OpenAI는 `model`, `tools`, `parallel_tool_calls`, `text.format`, `reasoning.effort`, `text.verbosity`와 GPT-6.2 이후의 최상위 `instructions`(`input` *뒤*에 붙어 항상 비캐시로 과금되므로 재사용 지시는 `input`의 첫 `developer` 메시지에 둔다), Google Gemini 4는 `thinking_level`(맨 앞에 직렬화되어 바꾸면 접두부 100%가 무효화된다), 비지연 `tools`(`system_instruction` *앞*에 직렬화된다), 구조화 출력 JSON 모드 전환, 그리고 `previous_interaction_id` 후속 요청에서 `tools`·`system_instruction`·`generation_config` 누락이 여기에 든다.
- 앞선 내용을 대체하는 compaction이나 절단. OpenAI는 compaction이 처음 바뀐 토큰부터 재사용을 막는다고 적는다.

이 가운데 일부에는 이제 덧붙이기 방식의 대안이 있고, 그쪽을 택한다. Anthropic은 최상위 필드를 고치지 않는 대화 중간 `system` 메시지(메시지별 effort 변경 포함)와 `inline-tools-2026-09-15` 베타를 제공하고, OpenAI는 추론 노력도용 `configuration_update`, GPT-6 이후 포맷 갱신, `additional_tools`·`defer_loading: true`, GPT-6.2 이후 턴별 최상위 `instructions`를 지원한다. Google Gemini 4(2026년 12월 프리뷰, Interactions API `v1beta`)도 `system_input` 단계로 대화 중간 지시나 `added_tools`·`removed_tools`를 덧붙이고, `defer_loading: true`와 `tool_search`로 검색된 도구 스키마를 인라인 추가해 접두부를 보존한다.

## 5. 하네스 수준 재사용

하네스는 하나의 프롬프트를 여러 요청으로 늘린다. 워커, 서브에이전트, 재시도, 재개된 세션이 그렇다. 재사용은 같은 접두부 계약을 따른다.

| 규칙 | 실천 |
|---|---|
| 모든 워커에 같은 머리를 준다 | 시스템 프롬프트와 도구 세트를 공유하는 병렬 워커는 접두부 재사용 대상이 된다. 끝의 작업 텍스트만 바꾸고, 적중 여부는 가정하지 말고 측정한다 |
| 워커별 preamble 금지 | 맨 앞에 워커 이름, 워커 ID, 시작 시각을 넣으면 공유 접두부 하나가 N개의 차가운 접두부로 갈라진다. 그런 식별자는 작업 텍스트에 둔다 |
| 공유 작업은 같은 모델로 | 캐시는 모델과 라우팅 범위에 속한다. 프로바이더가 문서화하지 않는 한 모델 간 재사용은 없다고 가정한다 |
| 재작성이 항상 전면 초기화는 아니다 | compaction, 요약, 이력 재작성은 앞부분 바이트를 바꾸므로 재작성된 구간 이후의 재사용을 잃을 수 있다. 그 앞의 바뀌지 않은 접두부는 여전히 적중할 수 있다 |
| 재개는 재사용이 아니다 | 재개·분기·이어가기 세션은 캐시 지점 앞의 내용이 바뀌지 않았을 때만 접두부를 유지한다 |

## 6. 가정하지 말고 측정한다

- 적중 여부를 추론하지 말고 응답 usage의 캐시 토큰 수를 읽는다. 필드 이름은 프로바이더마다 다르며 참조 파일에 정리해 두었다.
- 쓰기 요금이 붙는 현재 모델에서는 캐시 **쓰기**가 일반 입력 토큰보다 비싸다. Anthropic은 5분 항목에 1.25배, 1시간 항목에 2배를 받고, OpenAI는 GPT-5.6 이후에서 기본 수명 30분인 30분 항목에 1.25배, 12시간 항목에 2.5배를 받는다. 이전 모델은 별도 쓰기 요금이 없고, `in_memory`와 `24h`를 모두 지원하는 모델은 Zero Data Retention을 쓰지 않으면 `24h` 보존이, 쓰면 `in_memory`가 기본이다(`GPT-5.5`와 `GPT-5.5 Pro`는 `24h`만 지원한다). Google의 암시적 캐싱(Gemini 2.5 이후 기본이며 Gemini 4와 Interactions API의 유일한 방식)은 쓰기 배수와 보관 요금이 모두 없고(Gemini 4에서 95% 할인, Gemini 3와 2.5에서 최대 90% 할인), TTL 보관 요금은 Gemini 3와 2.5의 레거시 명시적 캐싱(`generateContent`)에만 붙는다. Anthropic과 OpenAI에서는 접두부를 한 번 쓰고 한 번 읽는 비용이 캐시 없이 한 번 처리하는 비용보다 크며, 재사용은 두 번째 읽기부터 이득이 된다.
- 최소 캐시 길이가 존재하고 모델마다 다르다. Anthropic은 512∼4,096 토큰, 현재 OpenAI 모델은 보이는 토큰 1,024개, Google 모델은 2,048 또는 4,096개다. 짧은 프롬프트는 아예 캐시되지 않을 수 있다.
- 세션 재개나 이어가기가 적중을 보장하지 않는다. 세션 연속성과 캐시 재사용은 다른 기제다.
- 레이트 리밋 영향은 측정 대상 동작으로 다룬다. 프로바이더마다 캐시 토큰과 한도의 관계를 다르게 문서화하며, 게이트웨이가 계산을 바꿀 수 있다.

## 7. 캐싱이 설계를 결정하면 안 되는 곳

- 접두부를 안정적으로 유지하려고 검증, 안전 경계, 권한 게이트, 출처 인용을 약화하지 않는다.
- 다른 사용자나 테넌트가 공유할 수 있는 접두부에 credential, token, 개인 내용을 넣지 않는다.
- 안정성과 정확성이 충돌하면 정확성이 이긴다. 미스를 숨기지 말고 기록한다.

## 8. 검증

- [ ] 같은 세션의 두 턴 사이 요청 diff가 끝부분에서만 다르다.
- [ ] 시스템이나 역할 텍스트에 timestamp, 날짜, 개수, ID, 환경 경로가 없다.
- [ ] 한 세션 안에서 도구 정의가 바뀌지 않는다.
- [ ] 스킬이 트리거 문구와 로드되는 머리를 안정적으로 유지하고, 변동값은 아래나 참조 파일로 밀어낸다.
- [ ] 캐시 재사용을 가정하지 않고 usage 필드에서 측정했다.
- [ ] 쓰기 요금이 붙는 캐시를 쓴다면 그 비용을 계산에 넣었다. 접두부를 두 번 이상 읽을 계획이 있거나, 한 번만 읽어도 쓰는 이유가 기록되어 있다.
- [ ] 의도적으로 캐시에 불리한 선택(매 요청 새 nonce, 요청별 정렬)을 했다면 그 이유가 문서화되어 있다.

## 출처

| 출처 | URL | 확인일 |
|---|---|---|
| Anthropic, 프롬프트 캐싱 | <https://platform.claude.com/docs/en/build-with-claude/prompt-caching> | 확인 2026-12-10 |
| Claude Code, 프롬프트 캐싱 | <https://code.claude.com/docs/en/prompt-caching> | 확인 2026-12-10 |
| OpenAI, 프롬프트 캐싱 | <https://developers.openai.com/api/docs/guides/prompt-caching> | 확인 2026-12-10 |
| Google, Interactions API 암시적 캐싱 | <https://aistudio.google.com/docs/caching.md> | 확인 2026-12-10 |
| Google, generateContent API 컨텍스트 캐싱 | <https://aistudio.google.com/docs/caching.md?generate-content=true> | 확인 2026-12-10 |
| Google, GenerateContent API 참조 | <https://aistudio.google.com/api-reference/generate-content.md> | 확인 2026-12-10 |
| Google, 대화 중간 시스템 지시 | <https://aistudio.google.com/docs/mid-conversation-instructions.md> | 확인 2026-12-10 |

## 함께 읽을 문서

- [`references/provider-cache-facts.ko.md`](references/provider-cache-facts.ko.md)
- [`../context-engineering/CONTEXT_ENGINEERING.ko.md`](../context-engineering/CONTEXT_ENGINEERING.ko.md)
- [`../context-engineering/references/prompt-authoring.ko.md`](../context-engineering/references/prompt-authoring.ko.md)
- [`../skill/SKILL_AUTHORING.ko.md`](../skill/SKILL_AUTHORING.ko.md)
- [`../skill/references/resource-placement.ko.md`](../skill/references/resource-placement.ko.md)
