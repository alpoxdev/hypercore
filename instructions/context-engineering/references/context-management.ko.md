# Context Management

> 영어판: [`context-management.md`](context-management.md)

오래 도는 에이전트가 쓸 만한 컨텍스트를 유지하는 방법을 다룬다. 무엇을 창밖으로 옮기고, 무엇을 비우고, 무엇을 요약하고, 무엇을 작업자별로 나눌지 정한다. 기제와 벤더별 파라미터는 이 파일이 맡고, 계약은 [`../CONTEXT_ENGINEERING.ko.md`](../CONTEXT_ENGINEERING.ko.md), 예산이 왜 중요한지는 [`core-principles.ko.md`](core-principles.ko.md)가 맡는다.

## 1. 증상에서 시작

| 증상 | 수단 | 먼저 확인할 것 |
|---|---|---|
| 도구 호출 하나가 창을 범람시킨다(로그 덤프, 파일 전체) | 결과를 지우고 참조만 남긴다 | 경로나 URL이 남아 다시 읽을 수 있는가 |
| 세션이 몇 시간씩 이어지며 품질이 흐트러진다 | 압축 | 계획이 창 밖에 있고, 요약 뒤에 다시 읽히는가 |
| 모델이 앞서 나온 틀린 가정을 되풀이한다 | 해당 턴을 고쳐 쓰거나 뺀다 | 정정이 기록되었는가, 한 번 말하고 끝났는가 |
| 출력은 늘어나는데 정확도는 떨어진다 | 압축과 선택 | 검색 범위가 좁은가, 만약을 대비해 전부 올렸는가 |
| 독립적인 조사가 여러 갈래다 | 격리 | 작업자들이 결정을 공유하는가, 질문만 공유하는가 |
| 압축이 반복되는데 곧바로 다시 찬다 | 선택 | 원인이 대형 파일이나 도구 출력 하나인가 |

컨텍스트 창을 키우는 것으로는 이 증상이 해결되지 않는다. 작업 난이도를 고정해도 입력 길이가 늘면 성능이 떨어진다(Chroma, 모델 18종, 2025-07-14). 이 하락은 과제가 어려워져서 생긴 것이 아니다.

## 2. 요약보다 먼저 상태를 옮긴다

요약은 세부를 잃고 파일은 잃지 않는다. 살아남아야 하는 부분을 먼저 오래 남는 자리에 쓴 다음, 남은 것을 요약한다.

- 계획, 미해결 질문, 검증 상태는 에이전트가 다시 읽는 파일에 두고 대화에 두지 않는다.
- 모든 압축은 복원 가능하게 만든다. 웹 페이지 내용은 URL이, 문서 내용은 경로가 남아 있을 때만 버린다(Manus, 2025-07-18).
- 목표를 컨텍스트 끝자락에서 다시 읽게 한다. Manus는 `todo.md`를 계속 고쳐 써서 전체 계획을 창 중간이 아니라 최근 주의 구간에 둔다.
- 압축 뒤에는 다음 행동 전에 계획 파일을 다시 읽는다. Anthropic은 지나치게 공격적인 압축이 “나중에야 중요성이 드러나는 미묘하지만 결정적인 맥락”을 잃을 수 있다고 적는다.

## 3. 선택은 좁게

- Anthropic은 “기능을 지나치게 많이 덮거나 어느 도구를 써야 할지 모호한 지점을 만드는 비대한 도구 집합”을 가장 흔한 실패 유형으로 꼽는다. 판단 기준도 제시한다. 사람 엔지니어가 상황별로 어느 도구를 써야 하는지 확정하지 못하면 모델도 마찬가지다.
- 쓸 수 없는 도구는 요청에서 지우기보다 마스킹한다. 도구 정의는 직렬화된 컨텍스트 앞부분에 놓이므로 실행 중에 지우면 캐시 접두부가 무효가 된다(Manus, “지우지 말고 가린다”).
- 참조 자료는 세션 시작이 아니라 그 자료가 필요한 단계에서 읽는다. 루트의 지도와 필요할 때의 읽기가 항상 켜 둔 큰 묶음보다 낫다.

## 4. 압축은 세 단계

| 단계 | 기제 | 비용 | 쓰는 때 |
|---|---|---|---|
| 1 | 오래된 도구 결과를 지우고 호출 기록은 남긴다 | 가장 싸고, 무엇을 실행했는지 보존된다 | 다시 가져올 수 있는 장황한 도구 출력 |
| 2 | 대화를 요약해 새 창을 연다 | 모델 호출 1회 추가, 세부 손실 | 창 한계에 근접했을 때 |
| 3 | 서면 브리핑과 함께 새 세션으로 인계한다 | 적히지 않은 것은 모두 잃는다 | 단계 경계, 또는 요약 자체가 창을 채웠을 때 |

규칙:

1. **재현율 먼저, 정밀도 나중.** Anthropic의 지침은 관련된 것을 모두 잡도록 압축 프롬프트를 쓰고, 그다음 불필요한 것을 덜어내며 정밀도를 올리는 순서다.
2. **살아남을 것을 이름으로 적는다.** 결정, 미해결 버그, 파일 경로, 다음 행동이다. 중복된 도구 출력과 확인 응답은 버린다.
3. **실패를 정리하지 않는다.** Manus는 “오류 복구가 진짜 에이전트 동작을 보여 주는 가장 분명한 지표 가운데 하나”라는 이유로 잘못된 시도를 남긴다. 실패를 지우면 그 접근을 버렸다는 증거도 함께 사라진다.
4. **캐시를 예산에 넣는다.** 압축은 이력을 더 짧은 새 접두부로 바꾸므로 대화 계층의 캐시는 설계상 무효가 된다. 단계마다 압축하지 말고 압축 사이에 작업을 모아서 처리하며, 유휴 세션을 이어받을 때 압축 비용이 가장 크다는 점을 예상한다.
5. **반복을 멈춘다.** 입력 하나가 요약 직후 창을 다시 채운다면 압축을 또 하지 말고 그 입력을 고친다.

교훈이 되는 잘못은 남기고, 길고 복원 가능한 부분은 요약한다. 사실의 유일한 사본은 절대 요약하지 않는다.

## 5. 공유보다 격리

격리는 측정된 효과가 가장 크고 문헌의 의견 차이도 가장 큰 수단이다.

- 기제는 세 가지다. 자체 컨텍스트 창을 가진 서브에이전트가 요약만 돌려주는 방식, 샌드박스가 코드를 실행하고 값만 돌려주는 방식, 병렬 작업마다 별도 컨텍스트 브랜치를 두는 방식이다.
- Anthropic은 에이전트가 채팅의 약 4배, 멀티 에이전트가 약 15배의 토큰을 쓴다고 보고한다. BrowseComp에서 토큰 사용량만으로 성능 분산의 80%가 설명됐고, 리드 에이전트와 서브에이전트 조합이 내부 리서치 평가에서 단일 에이전트를 90.2% 앞섰다(2025-06-13). 모두 벤더 자체 평가이므로 얻을 수 있는 이득의 상한으로 보고, 기본 기대값으로 삼지 않는다.
- Cognition은 병렬 쓰기 에이전트에 대해 반대 입장을 취한다. 두 번째 원칙이 “행동은 암묵적 결정을 동반하고, 상충하는 결정은 나쁜 결과를 낳는다”이다. 서로의 행동을 보지 못하는 서브에이전트는 일관되지 않은 작업을 만들므로, 전용 압축 모델을 둔 단일 스레드 에이전트를 권한다(2025-06-12).
- 이견은 벤더가 아니라 작업 모양으로 갈린다. 결과가 글로 합쳐지는 **조사**(폭넓은 탐색, 서로 다른 검토 관점, 장황한 분류)는 격리한다. 일관성이 필요한 **결정**은 격리하지 않고, 두 작업자가 양립하지 않는 반쪽을 만들 수 있는 코드 작성도 격리하지 않는다.
- 인계에는 목표, 지금까지 확인한 제약, 출력 스키마, 중단 조건이 들어간다. 작업 문구만 복사하는 것은 컨텍스트가 아니다. 부모의 도구 호출이 암묵적 결정을 담고 있기 때문이다.

## 6. 메모리는 저장소이지 권위가 아니다

- Anthropic의 메모리 도구는 클라이언트 측 파일 기반 디렉터리이며, 모델이 정해진 명령 집합(`view`, `create`, `str_replace`, `insert`, `delete`, `rename`)으로 고치고 애플리케이션이 그 연산을 실행한다. 문서상 정식 제공 상태이며 베타가 아니다.
- 표면이 무엇이든 메모리 내용은 검색된 데이터다. 나이를 가진 근거로 컨텍스트에 들어오며 지시로 들어오지 않는다. 오래된 메모가 현재 요청을 덮어써서는 안 된다([`runtime-profiles.ko.md`](runtime-profiles.ko.md) 6번 규칙).
- 메모리를 쓴 시점을 남긴다. 나중에 읽는 쪽이 결정과 뒤집힌 추측을 구분할 수 있어야 한다.

### 6.1 불러온 메모리가 다음 행동을 바꿀 수 있을 때

저장소에서 권위로 넘어가는 경계는 세 규칙이 정한다.

1. **관련성 관문.** 불러온 메모리는 다음 경우에만 다음 행동을 바꿔도 좋다(**SHOULD**). (a) 지금 접근과 모순할 때, (b) 같은 접근의 실패를 기록했을 때, (c) 곧 다시 도출하려는 질문에 답할 때, (d) 지금 계획이 무시한 제약을 보완할 때. 주제 유사성만으로는 자격이 되지 않아야 한다(**MUST NOT**).
2. **지속 vs 일시.** 오래 남을 사실(결정, 제약, 배운 선호)은 저장한다. 일시 사실(줄 번호, 포트, 임시 경로, 오류 개수, 작업 원장)은 작업 컨텍스트에 둔다. 저장 자체가 목표가 아니므로 더 많이 남기는 것이 더 좋은 것이 아니다. 쌓은 양을 품질로 착각하지 않는다.
3. **모순 해결.** 불러온 메모리가 최신 근거와 모순하면 최신 관련 근거가 이긴다. 오래 남는 선호(태스크를 걸쳐 지켜지는 규칙)와 과제 한정 예외(이번 태스크에만 적용되는 이탈)는 서로 다르다. 어느 쪽인지 기록한다. 나중에 읽는 쪽이 예외를 선호로 착각하지 않도록 한다.

## 7. 런타임별 표면

아래 파라미터는 2026-12-10에 벤더 문서로 확인했다. 이름과 기본값은 바뀌므로 의존하기 전에 다시 확인한다.

| 런타임 | 압축 | 비우기 | 메모리·장기 상태 |
|---|---|---|---|
| Claude API | 서버 측 압축(두 방식 모두 베타). 요청 시점 지정(`compact-2026-09-04`, 최상위 `compaction` 파라미터) 또는 토큰 임계값 도달 시 실행(`compact-2026-01-12` 베타 헤더, `context_management`의 `compact_20260112` 편집, 기본 `trigger` 150,000 입력 토큰). 클라이언트 측 `compaction_control`은 TS·Ruby에서 사용 중단, Python v1.0에서 제거 | 컨텍스트 편집(베타 헤더 `context-management-2025-06-27`) `clear_tool_uses_20250919`. `trigger`(기본 100,000 입력 토큰), `keep`(기본 도구 사용 3건), `exclude_tools`, `clear_tool_inputs` | 메모리 도구, 파일 기반, `memory_20250818` |
| OpenAI Responses API | `context_management: [{type: "compaction", compact_threshold: N}]`로 서버 측 압축, 명시적 제어는 `/responses/compact`(출력을 정리하지 않는다), 즉시 압축용 명시적 입력 항목 `{"type": "compaction_trigger"}`. 압축 항목은 불투명하다 | 이력을 보내지 않는 방식으로 줄인다(GPT-6.2+에서는 접두부를 고치면 추론 항목이 버려진다). `previous_response_id`는 턴을 잇지만 이전 토큰이 모두 입력으로 과금된다 | Conversations API, `reasoning.context`로 추론 연속성 유지 |
| Google ADK | `EventsCompactionConfig`의 `token_threshold`, `event_retention_size`, `overlap_size`, `compaction_interval`. 둘 다 설정하면 토큰 기반이 우선한다 | 세션 이벤트는 영구 로그에 남고 프롬프트로 보이는 부분만 줄인다 | 세션과 분리된 메모리 계층, 이름으로 참조하는 아티팩트 |
| Claude Code | `/compact [지시]`, 네이티브 1M 모델은 약 400K 토큰 부근(실제 약 367K)에서 `auto` 압축이 기본(`/autocompact 1M`으로 해제, `/autocompact 500k`로 상한 지정). 압축 뒤(v2.1.345+) 최근 수정 파일 5개까지의 경로를 받아 다시 읽는다(`Referenced file` 라벨은 경로만 유지됨) | 오래된 도구 결과를 컨텍스트에서 지운다 | `CLAUDE.md`와 자동 메모리는 압축 뒤 디스크에서 다시 주입된다 |
| Claude Agent SDK | 자동 압축 시 `compact_boundary` 시스템 메시지를 낸다. 수동은 `/compact`를 프롬프트 문자열로 보낸다. `PreCompact`(Python·TypeScript SDK)와 `PostCompact`(TypeScript SDK 전용, Claude Code CLI 훅에서도 지원. 트랜스크립트 보관이 문서화된 용도) | Claude Code와 같다 | 세션은 대화를 보존하고 파일 시스템은 보존하지 않는다 |

모델과 버전 제외 조건은 벤더 문서에 있다. 이 표를 믿지 말고 그쪽에서 확인한다. Anthropic의 압축 방식은 일부 구형 모델을 제외하고, Google Gemini 4 모델은 암묵적 캐싱만 지원한다(명시적 캐시 객체는 Gemini 2.5∼3.8만 지원하며, TTL 캐시 제어는 2027-01-12부터 Gemini 4 Hydrogen+에 도입된다).

## 8. 점검 목록

- [ ] 권위 있는 계획이 창 밖에 있는가
- [ ] 모든 압축을 경로·URL·id로 되돌릴 수 있는가
- [ ] 압축 프롬프트가 결정, 미해결 버그, 다음 행동을 지정하는가
- [ ] 압축 발동 지점을 추정하지 않고 측정했는가
- [ ] 병렬 작업자가 결정을 공유하는가, 질문만 공유하는가
- [ ] 검색된 메모리에 작성 시점이 붙어 있는가
- [ ] 요약 뒤에 버린 자료가 유일한 사본이 아니었음을 누군가 확인했는가

## Sources

> 출처 확인 2026-12-10.

| 주장 | 출처 | 발행·갱신 | 등급 |
|---|---|---|---|
| 컨텍스트 엔지니어링 정의, 최소 집합 원칙, 압축의 재현율 우선, 도구 결과 비우기, 노트 필기, 서브에이전트 압축 | <https://www.anthropic.com/research/effective-context-engineering-for-ai-agents> | 2025-09-29 발행, 2026-10-18 갱신 | 공식 |
| 컨텍스트 편집 파라미터, 베타 헤더 `context-management-2025-06-27`, 기본값(`clear_tool_uses_20250919`), `compaction_control` 폐기 | <https://platform.claude.com/docs/en/build-with-claude/context-editing> | 날짜 표기 없음, 2026-12-10 확인 | 공식 |
| 압축 개요, 요청 시점(`compact-2026-09-04`) 및 임계값(`compact-2026-01-12`, `compact_20260112`) 방식 | <https://platform.claude.com/docs/en/build-with-claude/compaction>, <https://platform.claude.com/docs/en/build-with-claude/compaction-threshold> | 날짜 표기 없음, 2026-12-28 확인 | 공식 |
| 메모리 도구 명령과 정식 제공 상태 | <https://platform.claude.com/docs/en/agents-and-tools/tool-use/memory-tool> | 날짜 표기 없음, 2026-12-10 확인 | 공식 |
| `context_management`·`compact_threshold` 기반 서버 측 압축, `/responses/compact`, 명시적 `{"type": "compaction_trigger"}` | <https://developers.openai.com/api/docs/guides/compaction> | 2026-12-09 최종 수정, 2026-12-10 확인 | 공식 |
| `previous_response_id` 과금 동작, Conversations API, `reasoning.context` | <https://developers.openai.com/api/docs/guides/conversation-state>, <https://developers.openai.com/api/docs/guides/reasoning> | 2026-12-09 최종 수정, 2026-12-10 확인 | 공식 |
| GPT-6.2부터 대화 이력(접두부) 수정 또는 `safety_identifier` 변경 시 추론 항목이 버려진다(최신 모델 페이지는 현재 GPT-6.3 Astra) | <https://developers.openai.com/api/docs/guides/reasoning>, <https://developers.openai.com/api/docs/guides/latest-model> | 날짜 표기 없음, 2026-12-28 확인 | 공식 |
| ADK `EventsCompactionConfig`, `token_threshold`, `overlap_size`, 전략 우선순위(세션 로그와 메모리·아티팩트는 별도 ADK 문서 범위) | <https://adk.dev/context/compaction/> | 2026-12-09 최종 수정, 2026-12-10 확인 | 공식 |
| Gemini 4 암묵적 캐싱 전용, 명시적 캐시 객체는 Gemini 2.5∼3.8 한정, TTL 캐시 제어는 2027-01-12부터 Gemini Hydrogen 이후 모델에 도입 | <https://docs.cloud.google.com/gemini/platform/models/capabilities/context-caching?hl=en> | 2026-12-25 갱신, 2026-12-28 확인 | 공식 |
| Claude Code `/compact`·`/autocompact`, 네이티브 1M 모델의 약 400K 기본 자동 압축(실제 약 367K), 5개 파일 경로 전달(`Referenced file`은 경로만), 압축 후 남는 것 | <https://code.claude.com/docs/en/context-window>, <https://code.claude.com/docs/en/model-config> | 2026-12-08·2026-12-09 수정, 2026-12-10 확인 | 공식 |
| 압축이 대화 캐시 접두부를 무효화한다 | <https://code.claude.com/docs/en/prompt-caching> | 2026-12-04 수정, 2026-12-10 확인 | 공식 |
| SDK `compact_boundary`, `PreCompact`(Python·TS)·`PostCompact`(TS SDK 및 CLI 훅), 서브에이전트 컨텍스트 격리 | <https://code.claude.com/docs/en/agent-sdk/agent-loop>, <https://code.claude.com/docs/en/agent-sdk/hooks>, <https://code.claude.com/docs/en/hooks>, <https://code.claude.com/docs/en/agent-sdk/subagents> | 2026-12-03부터 2026-12-09까지 수정, 2026-12-10 확인 | 공식 |
| KV 캐시 적중률, 지우지 말고 가리기, 파일 시스템을 컨텍스트로, `todo.md` 되새기기, 실패 보존 | <https://manus.im/blog/Context-Engineering-for-AI-Agents-Lessons-from-Building-Manus> | 2025-07-18 | 실무 |
| 난이도를 고정해도 입력 길이가 늘면 모델 18종의 성능이 떨어진다 | <https://www.trychroma.com/research/context-rot> | 2025-07-14 | 논문(벤더 기술 보고서) |
| 토큰 배수, 분산 80% 설명, 내부 평가 90.2% 향상, 공유 컨텍스트 한계 | <https://www.anthropic.com/research/multi-agent-research-system> | 2025-06-13 발행, 2026-12-22 갱신 | 공식(자체 평가) |
| 반대 입장. 병렬 서브에이전트는 상충하는 결정을 만든다 | <https://cognition.com/blog/dont-build-multi-agents> | 2025-06-12 발행, 2026-03-15 갱신 | 실무 |
| 메모리 관련성 관문, 지속 vs 일시 필터, 모순 해결 | dbc-hbin/omp-ulw @ 74df40f (2026-11-09), 재작성한 아이디어 출처. 원문을 복사하지 않았다 | 2026-11-09 | 아이디어 출처 |

Manus에서 인용한 비용 수치(캐시된 입력과 캐시되지 않은 입력의 단가)는 그 글의 2025년 가격이며 예시일 뿐이다. 현재 가격은 벤더 가격 페이지가 정본이고 이 문서의 몫이 아니다.

## 함께 읽을 문서

- [`../CONTEXT_ENGINEERING.ko.md`](../CONTEXT_ENGINEERING.ko.md): 계약과 네 가지 수단
- [`parallel-workflows.ko.md`](parallel-workflows.ko.md): 위임 소유권, 통합, 검증
- [`../../cache/CACHE.ko.md`](../../cache/CACHE.ko.md): 접두부 안정성과 캐시 경제
