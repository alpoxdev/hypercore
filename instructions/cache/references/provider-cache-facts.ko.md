# 프로바이더 캐시 사실

> 영어판: [`provider-cache-facts.md`](provider-cache-facts.md)

**목적**: 캐싱 계약이 의존하는 수치, 즉 최소 캐시 길이, 수명, 쓰기·읽기 가격, 캐시 가능한 블록 종류를 보관해, 벤더가 수치를 바꿔도 계약 자체는 안정적으로 유지한다.

**정책**: 아래 각 행을 분기마다 재확인하고 [`../CACHE.ko.md`](../CACHE.ko.md)를 고치는 대신 날짜를 갱신한다. 이 분기 주기는 이 프로젝트의 검토 정책이며, 벤더 조건이 그 주기로 바뀐다는 주장이 아니다.

---

## 1. Anthropic

출처: <https://platform.claude.com/docs/en/build-with-claude/prompt-caching>, <https://platform.claude.com/docs/en/build-with-claude/mid-conversation-system-messages>, <https://platform.claude.com/docs/en/release-notes/overview>, <https://code.claude.com/docs/en/prompt-caching> (확인 2026-12-10)

| 항목 | 값 |
|---|---|
| 활성화 | 최상위 `cache_control` 필드 하나를 쓰는 "automatic caching", 또는 개별 콘텐츠 블록에 `cache_control`을 두는 "explicit cache breakpoints". 캐시 타입은 `ephemeral` 하나뿐이다. **Managed Agents**에서는 기본 5분 TTL로 프롬프트 캐싱이 항상 켜져 있다 |
| automatic caching | 캐시 지점을 마지막 캐시 가능 블록에 적용하고 대화가 자라면서 앞으로 옮긴다. 캐시 지점 4개 중 하나를 쓴다. 이미 명시적 지점이 4개면 요청이 400을 반환한다. 마지막 블록이 대상이 아니면 뒤에서 가장 가까운 적격 블록까지 물러난다. Anthropic 문서는 `Amazon Bedrock (bedrock-runtime)`을 제외한 모든 플랫폼에서 automatic caching을 지원한다고 적는 반면(거기서는 400을 반환하므로 명시적 지점을 쓴다), AWS Bedrock 자체 가이드는 일부 Claude 모델(Haiku 4.5부터 Haiku/Sonnet/Opus 5.6까지, 모델 카드 확인 필요)의 최상위 `cache_control` 지원을 나열한다 |
| 캐시 지점 한도 | 요청당 4개. 캐시 지점 자체에는 비용이 붙지 않는다 |
| TTL | 기본 5분, `"ttl": "1h"`로 1시간. 수명은 항목을 쓴 요청의 시작 시점부터 재므로 생성 시간도 수명에 포함된다. 5분 항목은 사용할 때마다 추가 비용 없이 갱신된다 |
| 쓰기 비용 | 5분 항목은 기본 입력 가격의 1.25배, 1시간 항목은 2배. 한 요청에 TTL을 섞으면 수명이 긴 항목이 짧은 항목보다 앞에 와야 한다 |
| 읽기 비용 | 기본 입력 가격의 0.1배. Claude Fable 5.2, Claude Mythos 5.2(2026-11-09 출시), Claude Fable 5.1, Claude Mythos 5.1은 0.025배, Claude Opus 5.6, Claude Opus 5.5, Claude Sonnet 5.6, Claude Sonnet 5.5는 0.05배다 |
| 최소 캐시 길이 | Claude Fable 5.2, Mythos 5.2, Fable 5.1, Mythos 5.1, Opus 5.6, Opus 5.5, Opus 5, Sonnet 5.6, Sonnet 5.5, Fable 5, Mythos 5, Haiku 5.5는 512 토큰. Opus 4.8, Opus 4.1, Sonnet 5, Sonnet 4.6은 1,024. Mythos Preview, Opus 4.7(Bedrock에서는 4,096)은 2,048. Opus 4.6, Opus 4.5(2026-11-23 지원 중단, 2027-01-22 은퇴 예정), Haiku 4.5는 4,096. 더 짧은 프롬프트는 오류 없이 캐시하지 않고 처리된다 |
| 되짚기(lookback) | 캐시 지점마다 최대 20개 위치를 뒤로 확인해 앞선 요청이 쓴 항목을 찾는다. 캐시 지점이 첫 위치다. 연속한 `tool_use` 블록 묶음과 연속한 `tool_result` 블록 묶음은 각각 한 위치로 센다 |
| 격리 | 조직 간에 격리된다. Claude API, Claude Platform on AWS, Microsoft Foundry에서는 조직 안의 워크스페이스 간에도 격리된다. Bedrock과 Claude Models on Google Cloud(Google 관리)는 조직 단위로만 격리한다 |
| 동시 요청 | 첫 응답이 시작된 뒤에야 항목을 읽을 수 있다 |

**캐시 가능**: `tools`의 도구 정의, `system`의 콘텐츠 블록, 양쪽 역할의 `messages.content` 텍스트 블록, 사용자 턴의 이미지와 문서, 양쪽 역할의 도구 사용과 도구 결과.

**직접 캐시 불가**: thinking 블록(이전 assistant 턴에 있으면 다른 내용과 함께 캐시될 수 있고, 그때는 캐시에서 읽을 때 입력 토큰으로 계산된다), citation 같은 하위 콘텐츠 블록(상위 블록을 캐시한다), 빈 텍스트 블록.

**관측**: `usage.cache_read_input_tokens`(읽기), `usage.cache_creation_input_tokens`(쓰기, 중첩된 `cache_creation` 내역의 합), `usage.input_tokens`(마지막 캐시 지점 **뒤**의 토큰만). 중첩된 `cache_creation.ephemeral_5m_input_tokens`와 `ephemeral_1h_input_tokens`가 쓰기를 TTL별로 나눈다. **Cache diagnostics**가 GA로 제공되며, 선택적 `diagnostics` 객체로 연속 요청을 비교해 접두부 분기 지점을 찾을 수 있다.

**접두부를 유지하는 덧붙이기**: `max_tokens: 0`은 출력 없이 캐시를 써 접두부를 미리 데우지만 `stream: true`, `thinking.type: "enabled"`, `output_config.format`, 강제 `tool_choice`(`tool`·`any`), Message Batches는 거부한다. thinking 설정, `output_config.effort`, `speed: "fast"` 대 표준 모드는 프롬프트에 렌더링되거나 캐시를 가르므로 실제 요청과 같아야 한다. 지원 모델(Claude Fable 5.2, Mythos 5.2, Fable 5.1, Mythos 5.1, Fable 5, Mythos 5, Opus 5.6, Opus 5.5, Opus 4.8, Opus 5, Sonnet 5.6, Sonnet 5.5, Haiku 5.5 — Claude Sonnet 5 제외)에서는 `messages`에 `{"role": "system"}` 메시지를 덧붙여 접두부를 깨뜨리지 않고 지시를 더하거나 **메시지별 effort**를 바꿀 수 있고, `mid-conversation-system-clear-at-2026-08-21` 베타는 턴 범위 `clear_at` 시스템 메시지를 제공한다. 대화 중간 도구 변경에는 `inline-tools-2026-09-15`(Claude API, Claude Platform on AWS, Anthropic 관리 GCP, Microsoft Foundry; `tool_addition`에 전체 도구 정의 지원)와 `mid-conversation-tool-changes-2026-07-01`(Bedrock과 Google 관리 GCP에서도 동작, 선언된 도구만 참조)가 나뉜다.

**레이트 리밋**: 페이지는 캐시 적중이 레이트 리밋에서 차감되지 않는다고 적으면서, 동시에 보고되는 토큰 내역이 레이트 리밋 계산을 좌우한다고 적는다. 레이트 리밋 영향은 계획 상수가 아니라 프로바이더 쪽 동작으로 보고 측정한다.

---

## 2. OpenAI

출처: <https://developers.openai.com/api/docs/guides/prompt-caching>, <https://developers.openai.com/api/docs/changelog> (확인 2026-12-10)

| 항목 | 값 |
|---|---|
| 활성화 | 지원 모델에서 기본으로 켜져 있다. GPT-5.6 이후는 암시적·명시적 캐싱을 모두 지원하고, 이전 모델은 암시적 캐싱만 지원한다 |
| 배치 제어(GPT-5.6 이후) | `prompt_cache_options.mode: "explicit"`는 개발자가 표시한 지점에만 캐시를 쓴다. 지점은 콘텐츠 블록에 `prompt_cache_breakpoint`를 붙여 표시한다. explicit-only 모드에서는 마지막 지점 뒤 내용이 쓰기 요금 없이 비캐시 입력 요율로 과금된다. 암시적 모드는 마지막 적격 메시지 끝에 지점을 둔다. 요청당 캐시 쓰기는 최대 4개다 |
| 최소 캐시 길이 | GPT-5.6 이후는 보이는 입력 토큰 1,024개. 이전 모델은 도구, 이미지, 출력 스키마, 추론 노력도, 상세도 같은 요청 설정에 따라 달라진다. 프로바이더의 숨은 시스템 내용 토큰은 포함되지 않는다 |
| 쓰기 비용 | 기본 30분 수명에 비캐시 입력 요율의 1.25배, Responses API의 12시간 수명에 2.5배. 이전 모델은 별도 쓰기 요금이 없다 |
| 읽기 비용 | 비캐시 입력 요율의 0.1배, 다섯 모델(GPT-6.3 Astra(2026-12-11 출시), GPT-6.2 Astra, GPT-6.2 Sol(2026-11-17 출시), GPT-6.1 Sol, GPT-6.1 Terra)은 0.05배. 같은 페이지는 캐시 입력 할인 폭을 최대 95%로 적는다 |
| 수명 | `prompt_cache_options.ttl`은 `"30m"`(기본) 또는 `"12h"`다. 30분 읽기는 읽은 시점부터 최소 30분으로 적용 범위를 갱신하며 12시간 시계를 다시 시작하지는 않는다. 이전 모델은 `prompt_cache_retention`을 쓴다. `in_memory`는 보통 5∼10분 비활동 뒤 만료되고 최대 1시간까지 유지되며, `24h`는 보통 30분가량 유지되고 최대 24시간까지 남는다. 기본값은 Zero Data Retention을 쓰지 않는 조직이 `24h`, 쓰는 조직이 `in_memory`이며 둘 다 지원하는 모델에 적용된다. `GPT-5.5`와 `GPT-5.5 Pro`는 `24h`만 지원한다 |
| 라우팅 | 캐시 상태는 개별 장비에 있다. 분당 15건을 넘는 트래픽은 넘침 라우팅으로 갈 수 있다. GPT-5.6 이후는 자동 라우팅이다. 그 이전에는 안정된 `prompt_cache_key`가 관련 요청을 같은 캐시로 보내며, 붐비는 그룹은 키당 분당 15건가량을 목표로 한다. 키는 라우팅에 영향을 줄 뿐 적중을 보장하지 않는다 |
| 관측 | `usage.input_tokens_details.cached_tokens`와 `.cache_write_tokens`. GPT-5.6 이후는 `.cache_write_tokens_details.ttl_30m_tokens`와 `.ttl_12h_tokens`가 쓰기를 수명별로 나눈다. 이전 모델은 캐시 토큰을 128의 배수로 내림한다 |
| 미리 데우기 | `prompt_cache_options.prewarm: true`는 출력 없이 캐시를 준비한다. 쓴 토큰은 선택한 수명의 쓰기 요율로 과금된다 |
| 최상위 `instructions`(GPT-6.2 이후) | Responses API의 GPT-6.2 이후에서는 최상위 `instructions`가 `input` *뒤*(캐시 지점 바깥)에 붙어 캐시가 적중해도 **비캐시** 입력 요율로 과금된다. 재사용 지시는 `input`의 첫 `developer` 메시지에 두고, 최상위 `instructions`는 턴별 안내에만 쓴다. `additional_tools` 항목에는 `prompt_cache_breakpoint`를 달 수 없다 |

**세션 재사용은 캐시 보장이 아니다.** Agents API 호출은 Responses API와 같은 프롬프트 캐싱 동작을 쓴다. 세션 안에서 context를 재사용하면 공유 접두부가 유지될 수 있지만, 세션을 유지한다고 적중이 보장되지는 않는다.

**접두부를 다시 쓰게 하는 설정과 레이트 리밋**: `model`, `tools`, `parallel_tool_calls`, `text.format`, `reasoning.effort`, `text.verbosity`, `context_management`(compaction)는 각각 렌더링되는 내용을 바꿀 수 있다. GPT-6 이후의 덧붙이기 대안으로는 `reasoning.effort`용 `configuration_update`, `text.format`용 포맷 갱신 추가, 도구용 `tool_choice: "none"`·`allowed_tools`·`tool_search`(`defer_loading: true`)·developer 역할 `additional_tools`가 있다. 캐시된 입력 토큰도 TPM 레이트 리밋에 계속 산입된다.

---

## 3. Google

출처: [암시적 캐싱, Interactions API](https://aistudio.google.com/docs/caching.md), [Context caching, generateContent API](https://aistudio.google.com/docs/caching.md?generate-content=true), [GenerateContent API 참조](https://aistudio.google.com/api-reference/generate-content.md), [대화 중간 시스템 지시](https://aistudio.google.com/docs/mid-conversation-instructions.md), [Gemini API 릴리스 노트](https://aistudio.google.com/docs/changelog.md) (모두 확인 2026-12-10).

| 항목 | 값 |
|---|---|
| 두 가지 기제 | **암시적 캐싱**: Gemini 2.5 이후 기본이며 모든 Gemini 4 모델과 Interactions API의 **유일한** 방식이다. 설정 호출·쓰기 할증·보관 요금이 모두 없고, 입력 할인은 Gemini 4에서 95%(전 티어), Gemini 3.8 Flash·3.6 Flash에서 90%(전 티어), Gemini 3.1 Pro Preview에서 Standard/Priority 90%·Flex/Batch 80%다. **명시적 캐싱**: 레거시 `generateContent` API의 베타(`v1beta`)로 Gemini 3와 Gemini 2.5 모델에만 제공되며, TTL 보존 보장과 일할 보관 요금이 붙고(명시적 캐시를 붙이면 암시적 캐싱은 적용되지 않는다) **Gemini 4 모델에서는 지원하지 않는다** |
| API 구분과 지원 중단 | Interactions API("Recommended")는 암시적 캐싱만 지원하며, 레거시 `generateContent`만 Gemini 3·2.5용 명시적 `v1beta` 캐싱을 제공한다. 2026-12-01부터 `gemini-4-argon`(2026-12-15 `gemini-4-carbon`으로 자동 라우팅), `gemini-2.5-pro`, `gemini-2.5-flash`(`gemini-3.8-flash`와 `gemini-3.5-flash-lite`로 자동 라우팅, `gemini-2.5-flash-lite`는 활성 유지)가 지원 중단되었다 |
| 암시적 캐싱 최소 입력 | Gemini 4 Neon, Gemini 4 Carbon, Gemini 4 Helium(2026-12-18 정식 출시), Gemini 4 Hydrogen, Gemini 3.8 Flash, Gemini 3.6 Flash, Gemini 3.1 Pro Preview는 4,096 토큰. Gemini Live 1과 Gemini Live Duplex 1은 자동 하한(세션 접두부 / 사고 토큰, 95%, Standard, 암시적 전용)을 쓴다. Argon(지원 중단, Carbon으로 라우팅)과 Gemini 2.5의 2,048 토큰 하한은 이제 제한 사항 절에만 있다 |
| Gemini 4 다중 턴과 접두부 순서 | 모든 Gemini 4 요청은 최소한 끝부분 2,050토큰 구간을 표준 입력 요율로 다시 계산하며, 후속 요청이 2,050토큰 이상(출력, 사고, 도구 호출, 도구 결과, 새 사용자 입력)을 더해야 직전 턴 전체가 캐시된다. 고정된 4단계 직렬화 순서: (1) `thinking_level` + 일반 구조화 출력 지시 + 내장 서버 도구 → (2) `tools`·함수 선언(`system_instruction` **앞**) → (3) `system_instruction` → (4) 대화 이력 + 주입된 JSON 스키마·그라운딩 + 최신 사용자 입력. 2026-12-03 프리뷰(Interactions API `v1beta`): `system_input` 단계로 Gemini 4(`carbon`, `neon`, `hydrogen`)에서 접두부를 깨지 않고 대화 중간 지시나 `added_tools`·`removed_tools`를 덧붙이며, `tool_search` + `defer_loading: true`는 지연 도구를 알파벳순으로 정렬하고 검색된 스키마를 인라인 추가한다 |
| TTL과 영구 보관 | **암시적**: 프로젝트별 격리, RAM 기준 최선 노력 최대 24시간(Gemini 2.5 이후). 2026-12-04부터 **Gemini 4 모델**은 밀려난 접두부를 생성 시점부터 **최대 12시간 동안 암호화된 영구 저장소(SSD)** 에 **추가 보관 요금 없이** 같은 95% 할인으로 유지할 수 있다(Interactions API의 `store=False`에서도 동작하며, 승인된 ZDR 예외 프로젝트는 제외되어 RAM 전용으로 남는다). **명시적(레거시 Gemini 3·2.5 `generateContent`)**: 미설정 시 기본 1시간, 문서화된 최소·최대 한도 없음, TTL·`expire_time`만 변경 가능 |
| 과금 | **암시적**: 쓰기 요금과 보관 요금 없음(Gemini 4에서 95% 할인, Gemini 3·2.5에서 최대 90% 할인, 비캐시 입력·출력은 정상 요금). **레거시 명시적**(`generateContent` Gemini 3·2.5 한정): 할인된 캐시 입력 요율 + 일할 TTL 보관 요금 |
| 예정된 변경(2027-01-12) | 모든 Gemini 4 모델의 캐시 쓰기가 서비스 티어 기본 입력 요율의 1.25배가 되고, 95% 읽기 할인의 기본 최소 TTL은 5분이 된다. 요청마다 `cache_control`로 캐시 쓰기를 미리 꺼 둘 수 있다(Batch API 제외). 그때까지 쓰기 할증은 없다 |
| 한도 | 캐시된 토큰은 **TPM과 컨텍스트 창에 1:1로 산입**되고, **지출 기반 레이트 리밋에는 할인된 캐시 요율로 산입**된다. 최소 캐시 입력은 모델마다 다르고 최대값은 해당 모델의 최대값과 같다 |
| 관측 | Interactions API는 `usage.total_cached_tokens`, `generateContent`는 `usage_metadata.cached_content_token_count`(REST `usageMetadata.cachedContentTokenCount`) |

같은 페이지가 작성 방식에 영향을 주는 적중률 실천 두 가지를 문서화한다. 크거나 공통인 내용을 프롬프트 **맨 앞**에 두고, 접두부를 공유하는 요청을 **시간상 가까이** 보낸다.

> 읽기 주의: 2026-12-10 기준으로 일반 HTML 경로(`aistudio.google.com/docs/caching`, `caching?generate-content=true`, `api-reference/generate-content`)는 일반 HTTP `GET`에 JavaScript 셸을 반환하지만, 위에 링크한 공식 `.md` 엔드포인트는 HTTP 200 전체 Markdown을 반환한다.

---

## 4. Amazon Bedrock(같은 모델 앞단의 게이트웨이)

출처: <https://docs.aws.amazon.com/bedrock/latest/userguide/prompt-caching.html> (확인 2026-12-10)

| 항목 | 값 |
|---|---|
| 방식 | **암시적** 캐싱은 스스로 재사용을 시도하며 최선 노력 방식이다. **명시적** 캐싱은 모델별 캐시 제어로 접두부 경계를 표시한다 |
| 최소 길이 | 캐시 체크포인트당 최소 토큰은 모델에 따라 현재 512∼4,096개이며, 각 체크포인트 앞의 접두부 전체에 누적 적용된다. 플랫폼 간 주의점: **Claude Opus 4.7의 최소 길이는 Bedrock에서 4,096토큰**이다(Anthropic Claude API의 2,048토큰과 다르다). Amazon Nova 모델은 프롬프트 캐싱 최대 크기가 **20K 토큰**으로 제한된다. 최소값에 못 미치는 체크포인트는 요청을 실패시키지 않고 그 접두부를 캐시하지 않는다 |
| 캐시 지점 | Claude, OpenAI(GPT-5.6+·GPT-6+), Amazon Nova, Amazon Ergo-1.0 전반에서 요청당 캐시 체크포인트나 쓰기를 최대 4개 둘 수 있다 |
| TTL | 모델별 차이: Claude는 5분 또는 1시간, OpenAI GPT-5.6+·GPT-6+는 **30분 전용**(Bedrock에서는 12시간 미지원), Amazon Nova는 5분 전용, **Amazon Ergo-1.0**은 30분(`system`과 `tools`, 최소 1,024토큰). TTL은 적중할 때마다 갱신된다. Converse의 `cachePoint`나 Claude InvokeModel의 `cache_control`에 `"ttl": "1h"`를 넣으며, 5분 전용 모델에 `ttl`을 보내면 `ValidationException`이 날 수 있다 |
| 과금 | 캐시에서 읽은 토큰은 모델의 캐시 읽기 요율, 캐시되지 않은 입력은 표준 요율로 과금되며, 쓰기는 모델에 따라 표준 입력 요율보다 비쌀 수 있다 |
| 관측 | Converse API는 `cacheReadInputTokens`, `cacheWriteInputTokens`, `cacheDetails`(쓴 토큰의 TTL)를 보고하며 `inputTokens`는 캐시 읽기·쓰기 토큰을 제외한다(전체 입력은 `inputTokens + cacheReadInputTokens + cacheWriteInputTokens`). Bedrock의 OpenAI 모델용 Responses API(`bedrock-runtime`·`bedrock-mantle`)는 `usage.input_tokens_details.cached_tokens`와 `cache_write_tokens`를 보고하며, 여기서는 `input_tokens`가 캐시 읽기·쓰기 토큰을 **포함**한다 |
| 모델 범위와 레이트 리밋 | **Claude**: Fable 5.2와 Mythos 5.2 포함(명시적 체크포인트; Bedrock은 Haiku 4.5, Sonnet 4.6, Opus 4.7, Opus 4.8, Opus 5, Opus 5.5, Opus 5.6, Sonnet 5, Sonnet 5.5, Sonnet 5.6, Haiku 5.5에 최상위 `cache_control` 자동 캐싱을 문서화하며 그 외는 모델 카드 확인 필요; 약 20개 콘텐츠 블록 되짚기). **OpenAI**: GPT-6.1 Sol, GPT-6 Astra·Sol·Luna, GPT-5.6 Sol·Terra·Luna가 Responses·Chat Completions·InvokeModel에서 암시적·명시적 캐싱 지원(30분 TTL, 쓰기 1.25배; Converse는 OpenAI 명시적 캐싱 미지원; GPT-5.5 이하는 별도 쓰기 요금 없음). **Amazon Nova**: 텍스트 프롬프트 암시적 캐싱 지원(암시적 재사용은 캐시 사용량 필드에 보고되지 않고 캐시 읽기로 과금되지도 않는다). **Amazon Ergo-1.0**(`amazon.ergo-1.0`): 명시적, 최소 1,024, 30분 TTL, `system`·`tools`. Bedrock에서 Claude 캐시 적중과 OpenAI 캐시 토큰은 모두 분당 입력 토큰 한도(TPM)에 산입되지 않는다 |

Bedrock 문서도 이 저장소의 계약이 이미 따르는 운용 규칙을 그대로 적는다. 정적인 내용은 프롬프트 앞에, 동적인 내용은 뒤에 둔다. 또한 지원 모델이라도 적중이 보장되지는 않는다고 적으므로, 재사용을 추론하지 말고 usage 필드를 읽는다.

---

## 5. 프로바이더 비교

| 질문 | Anthropic | OpenAI | Google |
|---|---|---|---|
| 캐시 단위 | 캐시 지점까지의 렌더링된 접두부 | 캐시 지점까지의 렌더링된 접두부 | 암시적 캐싱은 접두부, 레거시 명시적 캐싱은 참조하는 캐시 객체 |
| 최소 길이 | 모델별 512∼4,096 | 현재 모델은 보이는 토큰 1,024 | Gemini 4·3은 4,096, Gemini 2.5는 2,048 |
| 쓰기 비용 | 1.25배(5분), 2배(1시간) | 1.25배(30분), 2.5배(12시간) | 암시적(Gemini 4·Interactions)은 없음. 레거시 명시적(Gemini 3·2.5 `generateContent`)에만 TTL 보관 요금 |
| 읽기 비용 | 0.1배, 예외 0.025배(Fable·Mythos 5.1·5.2)·0.05배(Opus·Sonnet 5.5·5.6) | 0.1배, 다섯 모델(GPT-6.3 Astra, GPT-6.2 Astra·Sol, GPT-6.1 Sol·Terra)은 0.05배 | Gemini 4는 0.05배(95% 할인), Gemini 3·2.5는 0.1배(90%, 3.1 Pro Preview Flex/Batch는 80%) |
| 기본 수명 | 5분, 사용할 때마다 갱신 | GPT-5.6 이후는 30분. 둘 다 지원하는 이전 모델은 Zero Data Retention을 쓰지 않으면 `24h` 보존이, 쓰면 `in_memory`가 기본이다(`GPT-5.5`와 `GPT-5.5 Pro`는 `24h`만 지원) | 암시적: RAM 최선 노력 최대 24시간(+ Gemini 4 암호화 SSD 최대 12시간). 레거시 명시적: 기본 1시간 |
| 캐시 지점 제어 | 최대 4개, 자동 또는 명시 | 쓰기 최대 4개, GPT-5.6 이후는 암시 또는 명시 | 자동 접두부 일치(암시적). 명시적 캐시 객체는 Gemini 3·2.5 `generateContent` 한정 |
| 미리 데우기 | `max_tokens: 0` | `prewarm: true` | 암시적은 없음(선행 호출이 보존을 보장하지 않음). 레거시 명시적은 캐시 객체 사전 생성 |

Anthropic과 OpenAI에서 캐시 쓰기는 공짜가 아니다. 현재 모델에서는 접두부를 한 번 쓰고 한 번 읽는 비용이 캐시 없이 한 번 처리하는 비용보다 크고(두 곳 모두 기본 TTL에서 1.25배 + 0.1배), 그래서 재사용은 두 번째 읽기부터 이득이다. 계약이 가정 대신 측정을 요구하는 이유가 여기에 있다. Google의 Gemini 4와 Interactions API 암시적 캐싱은 **쓰기 배수와 보관 요금이 모두 없고**, TTL 보관 요금은 Gemini 3·2.5(`generateContent`)의 레거시 명시적 캐시에만 붙는다.

---

## 6. 이 파일을 쓰는 방법

- 여기 있는 수치는 [`../CACHE.ko.md`](../CACHE.ko.md)의 규칙을 뒷받침하는 근거다. 모든 런타임이나 프로바이더 앞단의 게이트웨이에 대한 주장이 아니다. 프록시는 캐시를 끄거나, 줄이거나, 키를 바꿀 수 있다.
- 벤더가 임계값이나 가격을 바꾸면 그 행과 확인일을 갱신한다. 계약에 수치를 다시 적지 않는다.
- 재확인하지 못한 행은 날짜를 갱신하지 않고 그대로 둔다. 오래된 날짜는 정직하지만, 읽지 않은 자료에 새 날짜를 붙이는 것은 정직하지 않다.

## 함께 읽을 문서

- [`../CACHE.ko.md`](../CACHE.ko.md)
- [`../../sourcing/reliable-search.ko.md`](../../sourcing/reliable-search.ko.md)
