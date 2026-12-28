# 런타임 프리미티브

> 영어판: [`runtime-primitives.md`](runtime-primitives.md)

각 런타임이 실제로 제공하는 기능, 그 기능의 상태 표기, 문서화된 한도다. 루프에 호출 문법을 적기 전에 이 문서를 읽고, 다른 런타임이 같은 방식으로 동작한다고 가정하기 전에 다시 읽는다.

아래 상태와 한도는 2026-12-10에 읽었다. 벤더 기능은 이 표보다 빠르게 움직인다. 출처 열이 있는 이유는 오래된 행을 논쟁 대상이 아니라 확인 대상으로 만들기 위해서다.

## 기능 대응표

| 기능 | Claude Code | Codex | LangChain |
|---|---|---|---|
| 조건이 성립할 때까지 반복 | `/goal`. 세션 범위, 모델 평가 | `/goal`·`/persistent`(지원 모델에서는 둘 다 Persistent mode를 켜고, 아니면 `/goal`이 Goal mode를 시작). 목적이 완료 기준을 겸한다. 별도 평가자 모델과 턴 카운터는 없음(아래 참조) | `create_agent`와 미들웨어 |
| 간격으로 반복 | `/loop`(로컬), 클라우드 예약 작업 | 시간 일정이 있는 예약 작업(Scheduled tasks, 구 Automations) | 배포 cron |
| 외부 이벤트로 시작 | 예약 작업의 API·GitHub 트리거 | 예약 작업(Scheduled tasks, 구 Automations)의 Gmail·Slack·GitHub 이벤트 | 배포 웹훅, 채널 |
| 독립 검사 | 프롬프트 유형 정지 훅, `/goal` 평가자 | 문서화된 평가자 기능 없음 | `RubricMiddleware`, `after_agent` 훅, 결정적 채점자 |
| 병렬 격리 | Git 워크트리, 서브에이전트, 동적 워크플로 | 스레드별 워크트리(실무자 서술) | 프로세스 수준. 직접 설계한다 |
| 상태 유지 | 저장소 안 파일(직접 설계) | `AGENTS.md`와 파일(직접 설계) | 파일 또는 저장소(직접 설계) |
| 강제 상한 | 조건의 턴 수, 에이전트 수, 작업 수 | 공급자 측 사용 한도 | 직접 작성한 코드 |
| 관측 | `/usage`, `/workflows`, 대화 기록의 판정 | 실행 이력과 결과 인박스 | 플랫폼 트레이스 |
| 사람 없는 실행의 권한 모델 | 권한 모드, 샌드박스, 훅 | 샌드박스 정책, 승인 정책, Auto-review(`approvals_reviewer = "auto_review"`) | 배포 방식에 따름 |

이 표에서 모든 런타임이 "직접 설계"인 행은 상태 유지 하나다. 상태는 설치하는 기능이 아니라 직접 붙이는 부품이라서, 루트 계약이 이것을 벤더 기능이 아니라 필수 구성 요소로 다룬다. 상한은 일부만 벤더가 준다. 강제 상한 행은 각 런타임에서 바깥 한도가 어디서 오는지 적은 것이다. Claude Code와 Codex는 자체 한도를 주고, LangChain은 직접 작성한 코드에 맡긴다. 루프 자체의 상한(이터레이션, 토큰, 벽시계 시간, 중지 경로)은 그 위에 직접 붙이는 부분이다.

## Claude Code

| 프리미티브 | 하는 일 | 상태·한도 |
|---|---|---|
| `/goal <조건>` | 턴이 끝날 때마다 조건과 대화 기록을 작은 고속 모델에 보내고, 아직 아님·충족·불가능 판정과 이유를 받는다 | 세션당 목표 하나. 조건 4,000자까지. 평가자는 도구가 없음. 도구 사용 없는 턴이 여러 번 이어지면 진전 없음으로 정지 |
| `/loop <간격> <프롬프트>` | 현재 세션 안에서 프롬프트를 간격마다 다시 실행한다 | 번들 스킬. 최소 간격 1분. 세션이 실행 중이고 유휴일 때만 발동. 세션당 작업 50개. 반복 작업은 30일 뒤 만료(v2.1.330 이전에는 7일). `--resume`·`--continue`와 백그라운드 전환 시 유지. 선택적 `.claude/loop.md` 기본 프롬프트(25,000바이트 상한). 놓친 실행을 따라잡지 않음 |
| 클라우드 예약 작업(`/schedule`, 구 루틴) | 프롬프트, 저장소, 커넥터를 묶은 설정을 Anthropic 관리 클라우드 또는 조직 셀프 호스팅 환경에서 실행한다 | Claude Code에서는 Enterprise 포함 **연구 프리뷰**("동작, 한도, API 표면이 바뀔 수 있다". Enterprise 통합 Chat/Cowork 예약 작업은 정식 출시). Pro·Max·Ultra·Team·Enterprise 제공. 트리거는 일정·API·GitHub. 계정당 시간당 예약 실행 100회, 작업당 run-now·API·1회성 합계 시간당 30회, 계정당 시간당 API 발동 100회, 초과 허용 없음 |
| 동적 워크플로 | Claude가 작성한 JavaScript 스크립트가 서브에이전트를 오케스트레이션하고, 루프와 분기와 중간 결과를 스크립트가 보유한다 | 페이지에 프리뷰 표기 없음. 유료 플랜과 API, 클라우드 공급자에서 사용 가능. 실행당 에이전트 1,000개, 기본 동시 16개(CPU 수가 적으면 그보다 적게, `CLAUDE_CODE_WORKFLOW_MAX_CONCURRENT_AGENTS`로 1∼256 설정, v2.1.269 이상), parallel·pipeline 호출당 항목 4,096개. `Large workflow` 권고 경고(에이전트 25개 초과 또는 150만 토큰 초과)와 `workflowSizeGuideline`. 재개 시 완료된 에이전트는 캐시에서 재생 |
| 권한 모드 | 분류기 기반 `auto`를 포함한 여섯 가지 모드(v2.1.283 이상 대화형 터미널·VS Code 세션의 기본 시작 모드) | `auto`는 "권한 프롬프트를 줄이지만 안전을 보장하지는 않는다". `claude -p`와 Agent SDK는 여전히 `default`/Manual 모드로 시작 |
| 정지 훅(프롬프트 유형) | 턴이 끝날 때 도는 모델 평가 검사. `/goal`은 그 위의 세션 범위 래퍼다 | 기본 타임아웃 30초. 별도 지정이 없으면 백그라운드 모델에서 실행 |
| 워크트리 | 세션마다 별도 작업 디렉터리와 브랜치. 저장소 이력은 공유한다 | 파일 편집을 격리한다. `.git` 디렉터리나 외부 부수 효과는 격리하지 않는다 |

표보다 중요한 구현 메모가 셋이다. 첫째, `/loop`는 열린 세션이 필요하다. "작업은 Claude Code가 실행 중이고 유휴일 때만 발동"하므로 워크스테이션 프리미티브이지 운영 스케줄러가 아니다. 둘째, 클라우드 예약 작업은 연구 프리뷰이므로 베타 헤더와 `/fire` 엔드포인트를 포함한 API 표면은 안정된 계약이 아니다. 셋째, `/goal`은 정책으로 훅이 비활성화되면 사용할 수 없다고 문서화돼 있다. 평가자가 훅 시스템의 일부이기 때문이다. 평가자에 의존하는 루프는 훅 권한 모델을 함께 물려받는다.

## Codex

| 프리미티브 | 하는 일 | 문서화된 동작 |
|---|---|---|
| `/goal <목적>` | 활성 대화에 유지되는 목적을 붙인다. `/goal edit`, `/goal pause`, `/goal resume`, `/goal clear` | 목적은 비어 있으면 안 되고 4,000자까지. "목표 텍스트가 첫 프롬프트이자 완료 기준이 된다". 더 넓은 접근 권한을 주지 않는다 |
| 예약 작업(Scheduled tasks, 구 Automations, URL `/docs/automations`) | 예약 또는 이벤트 트리거 작업. 결과는 Scheduled 인박스에 쌓인다 | 이벤트 트리거는 웹과 모바일에서 쓸 수 있고 "데스크톱 앱, Codex CLI, IDE 확장에서는 쓸 수 없다". 한 작업이 여러 이벤트 트리거를 쓸 수 있지만 "이벤트 트리거와 시간 기반 일정을 결합할 수는 없다". 사용자 지정 주기는 RFC 5545 반복 규칙 |
| 샌드박스 정책 | `read-only`, `workspace-write`, `danger-full-access` | 명령 실행 중 파일 시스템과 네트워크 접근을 규율한다 |
| 승인 정책과 Auto-review | `on-request`, `never`, 또는 세분화 형태. 여기에 `approvals_reviewer = "auto_review"`(UI: **Approve for me**) 추가 | `untrusted`는 지원되지 않는 것으로 문서화돼 있고 클라이언트 시작을 막을 수 있다. Auto-review는 대상 승인 요청을 검토 에이전트로 보낸다(데스크톱 앱의 Codex 기본값, 적격 검토는 Codex 사용 한도에서 제외). 대부분 모델은 연속 3회 또는 최근 50회 중 10회 거부 시, 사이버보안 지정 모델은 첫 거부 시 턴을 중단한다 |

이식에서 중요한 차이는 이것이다. 지원 모델에서는 Codex의 `/persistent`와 `/goal`이 모두 Persistent mode를 켜고, Persistent mode를 쓸 수 없을 때만 Goal mode가 대체 경로로 남는다. 목적 텍스트는 여전히 첫 프롬프트이자 완료 기준이며, 문서에는 여전히 별도 평가자 모델, 판정 상태, 턴 카운터, 토큰 표시가 없다. 그래서 Claude Code의 `/goal` 의미론에 맞춰 쓴 루프는 일부만 옮겨진다. 목적은 그대로 옮겨지지만, 턴마다의 독립 평가와 정지 회계는 직접 붙여야 한다. 예를 들어 프롬프트에 완료 기준을 적은 자동화로 붙일 수 있다.

## LangChain

| 프리미티브 | 루프에서의 역할 | 문서화된 동작 |
|---|---|---|
| `create_agent` | 에이전트 루프 | 모델이 작업이 끝날 때까지 도구를 반복 호출한다 |
| `RubricMiddleware` 또는 `after_agent` 훅 | 검증 루프 | 채점자가 산출물을 기준표와 대조하고, 실패하면 피드백과 함께 되돌려보낸다. 채점자는 결정적일 수도 에이전트형일 수도 있다 |
| 배포 cron, 웹훅, 채널 | 이벤트 기반 루프 | 외부 이벤트나 일정이 실행을 시작한다 |
| LangSmith Engine | 언덕 오르기 루프 | 분석 에이전트가 운영 트레이스를 읽고 하네스 설정을 고쳐 쓴다 |

프레임워크 자신의 정리는 검증 계층이 "실행마다 지연과 비용을 늘린다"는 것이고, 켜기 전에 값을 매겨야 할 거래다(확인 2026-12-10).

## 설계에 반영할 문서화된 한도

| 한도 | 값 | 런타임 |
|---|---|---|
| 조건 또는 목적 길이 | 4,000자 | Claude Code `/goal`, Codex `/goal` |
| 최소 간격 | 1분 | Claude Code `/loop` |
| 예약 작업 수명 | 반복 작업 30일(v2.1.330 이전에는 7일) | Claude Code `/loop` |
| 세션당 작업 수 | 50 | Claude Code `/loop` |
| 클라우드 예약 실행 | 계정당 시간당 100회, 작업당 시간당 30회 | Claude Code 예약 작업 |
| 워크플로 실행당 에이전트 | 1,000개 | Claude Code 워크플로 |
| 동시 워크플로 에이전트 | 기본 16개, 1∼256 설정 | Claude Code 워크플로 |
| `parallel()`·`pipeline()` 호출당 항목 | 4,096개 | Claude Code 워크플로 |
| 일시정지 전 자동 재시도 | 3회 | Claude Code `/goal` |
| 백그라운드 작업 체크인 간격 | 30분에서 1시간, 2시간으로 배증. 사용자 프롬프트 사이에 목표당 유휴 체크인 최대 3회(v2.1.246 이상) | Claude Code `/goal` |

이 숫자를 잡학이 아니라 설계 제약으로 읽는다. 시간당 200회를 예약하는 루프는 조용히 상한에 걸린다. 노트북을 닫아도 살아야 하는 `/loop` 작업은 살아남지 못한다. 5,000개 항목 팬아웃은 거부되며, 올바른 설계는 상한을 올리는 것이 아니라 작업을 나누는 것이다.

## 이식 규칙

1. **문법보다 기능을 먼저 본다.** 루프를 트리거 → 작업 공급원 → 검사 → 상한 → 에스컬레이션으로 쓰고, 그다음 각 부분을 런타임에 대응시킨다. 한 벤더의 문법으로만 존재하는 루프는 옮길 수 없다.
2. **같은 이름이 같은 동작이라고 가정하지 않는다.** 두 런타임이 `/goal`을 제공하지만 같은 이름 아래 정지 장치가 다르다. Claude Code는 턴마다 별도 평가자로 조건을 다시 검사하고, Codex는 목적 자체를 완료 기준으로 삼으며 별도 평가자를 문서화하지 않는다. 목적은 옮기되 정지 회계는 그대로 옮기지 않는다.
3. **상태 표기를 확인한다.** 연구 프리뷰 기능에는 안정된 API 계약이 없고, 그 위에 세운 루프는 그 불안정성을 물려받는다. 루프 정의 옆에 상태 표기를 적는다.
4. **의존한 한도를 기록한다.** 루프가 동시 에이전트 16개나 30분 체크인에 의존한다면, 그 숫자와 날짜를 루프 정의에 남긴다. 벤더 변경이 사고가 아니라 리뷰 항목으로 드러난다.
5. **로컬과 클라우드는 다른 루프다.** 로컬 간격 루프는 기기가 잠들면 멈추고, 클라우드 예약 작업은 계속 돌면서 계속 과금한다. 작업이 무엇에 의존하는지로 고르고, 어느 쪽인지 밝힌다.
6. **권한 모델을 이식하지 않는다.** 모드, 샌드박스 정책, 승인 정책은 일대일로 번역되지 않는다. 모드 이름이 아니라 샌드박스와 허용 목록에서 경계를 다시 도출한다.

## 관련 문서

- [`../LOOP_ENGINEERING.ko.md`](../LOOP_ENGINEERING.ko.md) — 이 프리미티브가 구현하는 계약
- [`loop-types.ko.md`](loop-types.ko.md) — 각 프리미티브가 어느 유형을 구현하는지
- [`stop-conditions-and-verification.ko.md`](stop-conditions-and-verification.ko.md) — 검사 동작의 세부
- [`cost-and-safety.ko.md`](cost-and-safety.ko.md) — 권한, 예산, 영향 범위

## Sources

| 주장 | 출처 | 날짜 |
|---|---|---|
| `/goal` 동작, 한도, 판정, 평가자 모델, 프롬프트 사이 유휴 체크인, 훅 비활성 시 사용 불가 | <https://code.claude.com/docs/en/goal> | 2026-12-03 갱신, 확인 2026-12-10 |
| `/loop` 동작, 최소 간격, 실행 중 세션 요구, 작업 수 상한, 30일 만료(v2.1.330 이전에는 7일), 재개 유지, `.claude/loop.md` | <https://code.claude.com/docs/en/scheduled-tasks> | 2026-12-03 갱신, 확인 2026-12-10 |
| 클라우드 예약 작업: Claude Code 연구 프리뷰(Enterprise Chat/Cowork 정식 출시), 클라우드·조직 셀프 호스팅 실행, Ultra 플랜, 세 가지 트리거, 시간당 한도, 베타 API 표면 | <https://code.claude.com/docs/en/routines> | 2026-12-04 갱신, 확인 2026-12-10 |
| 동적 워크플로: 스크립트 오케스트레이션, 제공 범위 문구, 에이전트·항목 상한, `Large workflow` 경고, `workflowSizeGuideline` | <https://code.claude.com/docs/en/workflows> | 2026-12-03 갱신, 확인 2026-12-10 |
| 권한 모드, v2.1.283 이상 `auto` 기본 시작 모드, 분류기 한계 | <https://code.claude.com/docs/en/permission-modes> | 2026-12-08 갱신, 확인 2026-12-10 |
| 정지 훅의 프롬프트 유형, 백그라운드 모델, 타임아웃 | <https://code.claude.com/docs/en/hooks> | 2026-12-09 갱신, 확인 2026-12-10 |
| 워크트리 격리 범위 | <https://code.claude.com/docs/en/worktrees> | 2026-12-07 갱신, 확인 2026-12-10 |
| 사용량·비용 보고 | <https://code.claude.com/docs/en/costs> | 2026-12-01 갱신, 확인 2026-12-10 |
| Codex `/goal` 목적, 수정·일시정지·재개·해제, 4,000자 상한 | <https://learn.chatgpt.com/docs/developer-commands> | 확인 2026-12-10 |
| Persistent mode·Goal mode: 지원 모델에서는 `/persistent`와 `/goal`이 모두 Persistent mode를 켠다. 목적 텍스트가 첫 프롬프트이자 완료 기준이 되고, 목표를 시작해도 샌드박스와 승인 정책은 그대로다 | <https://learn.chatgpt.com/docs/long-running-work> | 확인 2026-12-28 |
| Codex 예약 작업(Scheduled tasks, 구 Automations): 트리거, 인박스, 클라이언트 제공 범위, 반복 규칙 | <https://learn.chatgpt.com/docs/automations> | 확인 2026-12-10 |
| 샌드박스·승인 정책. `untrusted` 미지원, `approvals_reviewer = "auto_review"` | <https://learn.chatgpt.com/docs/agent-approvals-security> | 확인 2026-12-10 |
| Codex Auto-review(`approvals_reviewer = "auto_review"`, UI **Approve for me**): 검토 에이전트, 데스크톱 앱의 Codex 기본값, 적격 검토는 사용 한도에서 제외, 대부분 모델은 연속 3회·50회 중 10회 거부 시 중단(사이버보안 지정 모델은 첫 거부 시) | <https://learn.chatgpt.com/docs/sandboxing/auto-review> | 확인 2026-12-28 |
| 크레딧 과금 | <https://learn.chatgpt.com/docs/pricing> | 확인 2026-12-10 |
| 겹친 루프 프리미티브: `create_agent`, 기준표 미들웨어, 배포 트리거, 언덕 오르기 엔진. 검증 비용 | <https://www.langchain.com/blog/the-art-of-loop-engineering> | 2026-06-16, 2026-10-28 개정, 확인 2026-12-10 |
| 두 제품에 걸친 다섯 프리미티브와 스레드별 워크트리(**실무자 서술**) | <https://addyosmani.com/blog/loop-engineering/> | 2026-06-07, 확인 2026-12-10 |
| 환경 피드백에 기반한 도구 사용으로서의 에이전트 루프와 반복 상한 | <https://www.anthropic.com/research/building-effective-agents> | 2024-12-19, 2026-10-09 개정, 확인 2026-12-10 |
