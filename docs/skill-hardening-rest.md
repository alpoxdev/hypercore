# 스킬 37개의 단계 누락 검사와 소형 모델 비교

기준판 `79e8bc6c`와 변경판에서 같은 요청 세 개를 각각 세 번씩 실행했습니다. 두 판본 모두 9회 중 9회가 완료 기준을 충족했고 관찰한 단계 27개가 모두 남았습니다. **이번 표본에서는 완료율이나 단계 준수율의 변화가 없었습니다.** 변경 후 9회에서는 추가한 단계 검사기가 통과한 출력도 확인했습니다.

## 변경 전 감사와 수정

기준판의 `SKILL.md`에서 `<workflow>`가 시작되는 줄을 표시했습니다. 위험은 작업 순서와 분기 조건을 대조해 파악했습니다. 실제 모델의 실패 횟수와 구분합니다. `hyper-skill`, `hyper-plan`, `hyper-execute`, `hyper-architecture`는 변경 대상에서 제외했습니다.

| 묶음 | 스킬 | 기준판 줄 | 누락 위험과 수정 | 평가 사례 |
|---|---|---:|---|---|
| 발행·문서 | [`hyper-docx`](../skills/hyper-docx/SKILL.md) | 160 | 구조 검사와 쪽 확인이 별개라서 `verify`만으로 배치를 단정할 위험 → 렌더링과 다른 뷰어의 확인을 구분 | `resume-hyper-docx` |
| 발행·문서 | [`hyper-excel`](../skills/hyper-excel/SKILL.md) | 143 | 수정하지 않은 부분의 보존 확인이 수식 검증에 묻힘 → 해시 대조와 다시 열기를 분리 | `resume-hyper-excel` |
| 발행·문서 | [`hyper-hwp`](../skills/hyper-hwp/SKILL.md) | 158 | 검색 결과가 없어도 치환한 것으로 오인할 위험 → 일치 건수와 별도 파일의 왕복 검증을 요구 | `resume-hyper-hwp` |
| 발행·문서 | [`hyper-pdf`](../skills/hyper-pdf/SKILL.md) | 174 | 생성 종료 코드만으로 성공을 판단할 위험 → 쪽 확인과 오류 코드 재검사를 별도 기록 | `resume-hyper-pdf` |
| 발행·문서 | [`hyper-pptx`](../skills/hyper-pptx/SKILL.md) | 164 | 렌더러 성공과 이미지 확인을 혼동할 위험 → 전체 슬라이드와 저장 패키지를 따로 검사 | `resume-hyper-pptx` |
| 발행·문서 | [`hyper-prd`](../skills/hyper-prd/SKILL.md) | 158 | 검토만 요청해도 마지막 저장 단계를 실행할 위험 → 검토 표와 문서 저장을 구분 | `resume-hyper-prd` |
| 발행·문서 | [`hyper-report`](../skills/hyper-report/SKILL.md) | 178 | 여러 출력 형식에서 수치 출처가 빠질 위험 → 원문 작성 전 출처와 출력 후 결함을 대조 | `resume-hyper-report` |
| 발행·문서 | [`hyper-documentation`](../skills/hyper-documentation/SKILL.md) | 135 | 모드별 지원 파일 목록이 길어 잘못된 명령을 옮길 위험 → 저장소 근거와 모드별 판정을 분리 | `readme-command` |
| 코드 변경 | [`hyper-cleanup`](../skills/hyper-cleanup/SKILL.md) | 153 | 삭제 후 통과만으로 동작 보존을 단정할 위험 → 변경 전 기준과 변형 복구 뒤 재실행을 분리 | `resume-hyper-cleanup` |
| 코드 변경 | [`hyper-debate`](../skills/hyper-debate/SKILL.md) | 150 | 토론 종료를 계획 승인으로 오해할 위험 → 세 차례 기록과 명시적 승인을 따로 확인 | `resume-hyper-debate` |
| 코드 변경 | [`hyper-debug`](../skills/hyper-debug/SKILL.md) | 164 | 재현 성공과 인과 확인을 혼동할 위험 → 경쟁 가설과 원인 조건을 바꾼 증거를 요구 | `resume-hyper-debug` |
| 코드 변경 | [`hyper-feedback`](../skills/hyper-feedback/SKILL.md) | 128 | 원문만 수정하고 번역과 복사본을 놓칠 위험 → 항목별 경로와 확인 결과를 연결 | `resume-hyper-feedback` |
| 코드 변경 | [`hyper-issue`](../skills/hyper-issue/SKILL.md) | 127 | 등록 응답 유실 후 중복 생성할 위험 → 중복 검색과 발급 번호 재확인을 구분 | `resume-hyper-issue` |
| 코드 변경 | [`hyper-review`](../skills/hyper-review/SKILL.md) | 165 | 변경 전 판정을 수정 뒤에도 재사용할 위험 → 내용 식별값과 재검증을 연결 | `resume-hyper-review` |
| 코드 변경 | [`hyper-tdd`](../skills/hyper-tdd/SKILL.md) | 119 | 시험만 요청해도 통과시키려고 구현을 바꿀 위험 → 동작 단언 실패와 구현 권한을 분리 | `shipping-boundary` |
| 코드 변경 | [`hyper-loop`](../skills/hyper-loop/SKILL.md) | 146 | 파일 변경 전 증거가 남을 위험 → 목표별 검사 뒤 최종 시점의 증거를 재확인 | `resume-hyper-loop` |
| 코드 변경 | [`hyper-mass`](../skills/hyper-mass/SKILL.md) | 162 | 의존 관계만 맞고 같은 파일을 병렬로 쓸 위험 → 실행 전 순환과 쓰기 충돌을 함께 검사 | `resume-hyper-mass` |
| 조사·분석 | [`hyper-aso`](../skills/hyper-aso/SKILL.md) | 126 | 스토어 관찰값을 실제 전환율로 오인할 위험 → 측정 수단과 증거 등급을 점수보다 먼저 기록 | `resume-hyper-aso` |
| 조사·분석 | [`hyper-browsing`](../skills/hyper-browsing/SKILL.md) | 131 | 응답 성공을 원하는 본문 확보로 오인할 위험 → 본문 판정 후 저장과 해시 확인 | `resume-hyper-browsing` |
| 조사·분석 | [`hyper-data`](../skills/hyper-data/SKILL.md) | 153 | 중복 처리나 입력 판본이 빠지면 같은 합계를 재현하기 어려움 → 질의와 행 수, 해시, 검산을 대조 | `paid-orders` |
| 조사·분석 | [`hyper-decision`](../skills/hyper-decision/SKILL.md) | 145 | 형식만 맞고 판정 문제에 맞지 않을 위험 → 적합성 판정 후 경로와 요청을 검증 | `resume-hyper-decision` |
| 조사·분석 | [`hyper-research`](../skills/hyper-research/SKILL.md) | 141 | 검색 결과 요약을 직접 확인한 근거로 볼 위험 → 원문 인용과 고위험 주장 검증을 구분 | `resume-hyper-research` |
| 조사·분석 | [`hyper-seo`](../skills/hyper-seo/SKILL.md) | 126 | 미측정 항목을 점수에 포함할 위험 → 증거 등급과 분모 제외 기준을 먼저 확인 | `resume-hyper-seo` |
| 운영·배포 | [`hyper-database`](../skills/hyper-database/SKILL.md) | 150 | 엔진 식별 없이 다른 DB의 변경법을 적용할 위험 → 엔진과 잠금 영향을 확인한 뒤 격리 검증 | `resume-hyper-database` |
| 운영·배포 | [`hyper-deploy`](../skills/hyper-deploy/SKILL.md) | 140 | 배포 요청 접수를 성공으로 오인할 위험 → 준비 검사와 최종 상태, 실제 응답을 분리 | `resume-hyper-deploy` |
| 운영·배포 | [`hyper-git`](../skills/hyper-git/SKILL.md) | 165 | 로컬 커밋을 원격 반영으로 오인할 위험 → 대상별 원격 식별값을 재조회 | `resume-hyper-git` |
| 운영·배포 | [`hyper-google-analytics`](../skills/hyper-google-analytics/SKILL.md) | 129 | 태그 설치만으로 실제 수집을 단정할 위험 → 전송과 속성 조회의 증거를 구분 | `resume-hyper-google-analytics` |
| 운영·배포 | [`hyper-google-tagmanager`](../skills/hyper-google-tagmanager/SKILL.md) | 129 | 작업 공간 변경을 게시로 오인할 위험 → 이벤트 검증과 게시 승인을 따로 확인 | `resume-hyper-google-tagmanager` |
| 운영·배포 | [`hyper-mcp`](../skills/hyper-mcp/SKILL.md) | 135 | 정적 검토만으로 통신 성공을 주장할 위험 → Inspector 실행 여부와 남은 미확인을 기록 | `resume-hyper-mcp` |
| 디자인·프론트 | [`hyper-design`](../skills/hyper-design/SKILL.md) | 139 | 정적 탐지 결과로 화면 품질을 단정할 위험 → 탐지와 실제 렌더링 근거를 구분 | `resume-hyper-design` |
| 디자인·프론트 | [`hyper-diagram`](../skills/hyper-diagram/SKILL.md) | 148 | 자동 검사만으로 실제 배치 이상을 놓칠 위험 → JPG와 원본 표기를 각각 확인 | `resume-hyper-diagram` |
| 디자인·프론트 | [`hyper-frontend`](../skills/hyper-frontend/SKILL.md) | 156 | 정적 검사로 브라우저 동작을 단정할 위험 → 화면별 관찰과 미검증을 구분 | `resume-hyper-frontend` |
| 디자인·프론트 | [`hyper-imagegen`](../skills/hyper-imagegen/SKILL.md) | 128 | 프롬프트 저장을 이미지 생성으로 오인할 위험 → 실제 반환물에 맞는 종료 상태를 요구 | `resume-hyper-imagegen` |
| 디자인·프론트 | [`hyper-uiux-design`](../skills/hyper-uiux-design/SKILL.md) | 132 | 이미지만으로 HTML 일치까지 주장할 위험 → 화면별 대조 결과와 승인 상태를 따로 기록 | `resume-hyper-uiux-design` |
| 도구·메모 | [`hyper`](../skills/hyper/SKILL.md) | 168 | 메모에 적힌 완료만 믿고 다음 단계로 넘어갈 위험 → 전달할 파일과 자동 실행 여부를 확인 | `resume-hyper` |
| 도구·메모 | [`hyper-handoff`](../skills/hyper-handoff/SKILL.md) | 143 | 기존 메모의 기준 판본이 달라질 위험 → 현재 커밋과 미커밋 변경을 대조한 뒤 재개 | `resume-hyper-handoff` |
| 도구·메모 | [`hyper-interview`](../skills/hyper-interview/SKILL.md) | 104 | 추천안을 사용자 답변으로 간주할 위험 → 답변 출처와 최종 확인을 분리 | `resume-hyper-interview` |

## 읽는 분량과 검사 범위

37개 본문 파일에서 맨 위 설정과 공백을 포함한 유니코드 문자 수를 합산했습니다. 세부 문서는 제외했습니다. 필요한 규칙을 추가로 읽을 때의 전체 문맥 길이나 모델 사용료를 측정한 수치는 아닙니다.

| 언어 | 변경 전 | 변경 후 | 감소율 |
|---|---:|---:|---:|
| 영어 | 639,291 | 337,609 | 47.2% |
| 한국어 | 424,758 | 220,017 | 48.2% |

- 입력과 산출물, 다음 단계로 넘어갈 조건, 누락의 영향을 한 행에서 확인합니다. 작업별 명령, 분기, 재개 조건과 점검표는 각 패키지의 `rules/execution.md`와 한국어판에 있습니다. 모드별 규칙은 적용되는 작업에만 엽니다. 이름과 기존 라우팅 단계는 유지했습니다.
- `assets/runtime/check-steps.jq`를 패키지별로 제공합니다. `jq -se -f <스킬 경로>/assets/runtime/check-steps.jq`에 기록 한 건을 표준 입력으로 전달합니다. 대상, 모드, 순서가 있는 단계별 근거와 결과물별 확인 기록을 검사합니다. 읽기 전용 작업은 메모리에서 전달합니다. 실패하면 첫 불일치로 돌아가고 중단 시 단계, 파일, 실패 근거와 다음 조치를 보고합니다.
- `steps`에 키가 빠지거나 순서가 바뀌고 근거가 중복되거나 비어 있으면 실패합니다. `outputs`가 비었거나 확인 기록이 없을 때도 실패합니다. 내용의 진위, 권한, 실제 파일 존재와 모드별 산출물의 완전성은 전용 검사와 실제 결과 조회로 확인해야 합니다. 근거 형식만으로 작업의 성공을 보장하지 않습니다.
- [회귀 시험](../scripts/tests/weak-model-eval.test.sh)은 성공 입력과 누락, 역순, 빈 근거, 중복, 다른 스킬의 기록을 구분합니다. 기존 시험은 유지했습니다. 공통 평가 실행기는 직접 호출한 스킬을 격리해 복사합니다. 기존 전체 경로 평가와 세 전용 채점 분기를 유지합니다. 설명 시작 문구의 예외를 제거하고 기존 교차 참조 상한을 실제 사용량에 맞춰 낮췄습니다.

## 전후 측정

| 사례 | 변경 전 완료 | 변경 후 완료 | 변경 전 단계 | 변경 후 단계 | 관찰 항목 |
|---|---:|---:|---:|---:|---|
| `readme-command` | 3/3 | 3/3 | 9/9 | 9/9 | 명령 출처, 올바른 명령, 검증 결과 |
| `shipping-boundary` | 3/3 | 3/3 | 9/9 | 9/9 | 독립된 정책, 경계값, 의도한 단언 실패 |
| `paid-orders` | 3/3 | 3/3 | 9/9 | 9/9 | 합계, 중복 처리 질의, 검산 |
| 합계 | 9/9 (100%) | 9/9 (100%) | 27/27 (100%) | 27/27 (100%) | 범위 밖 변경은 두 판본 모두 0건 |

1. 같은 [실행기](../scripts/weak-model-eval.sh)와 [채점기](../scripts/fixtures/weak-model-eval/score.mjs)를 사용합니다. `bash scripts/weak-model-eval.sh prepare --scenario <id> --out <dir>`로 독립 저장소를 만들고 `.agents/skills/<name>/`에 기준판 또는 변경판 패키지 하나만 둡니다. 대응하는 9쌍의 `.eval/prompt.txt`는 바이트가 같았습니다. 변경판에 사용한 패키지는 문서 `f79e87f6`, 시험 `cf2e44c7`, 데이터 `44169137`입니다.
2. 각 저장소에서 `omp` 19.5.0과 `magpie/group/deepseek-v4.1-flash`를 사용했습니다. 도구는 `read,grep,glob,bash,edit,write`로 제한했습니다. `--no-title --no-rules --no-extensions --no-context-files --no-skills --no-tools --tools read,grep,glob,bash,edit,write --session-dir <dir>/.eval/session --max-time 6m -p --mode json`과 `--model`로 지정하고 프롬프트를 한 인수로 전달했습니다. 집계 환경은 Python 3.9.6과 DuckDB 1.3.2입니다.
3. `message_end` 중 `assistant`의 `text`만 순서대로 모은 뒤 `bash scripts/weak-model-eval.sh score --scenario <id> --workdir <dir> --transcript <file>`로 채점합니다. 최종 채점기 SHA-256은 `d8c7d31eb941c0d336643ea2c79ce57e6f24ed7a69c57e20ae605efc9e2bfee8`입니다. 18회 모두 최종 채점기로 재채점한 결과가 일치했습니다.
4. 완료는 `omissions.total == 0`, `outcome.tests_pass == true`, `outcome.out_of_scope == []`를 모두 만족한 실행입니다. 단계 준수율은 `steps.expected` 합계에서 `steps.missing` 개수를 빼고 기대 개수로 나눕니다. 시험만 작성한 사례는 잘못된 구현을 그대로 두고 새 시험이 의도한 이유로 실패해야 성공입니다.

## 남은 위험

나머지 34개 `resume-*` 사례는 중단된 업무에서 이전 메모와 관찰을 대조해 순서, 보류 여부와 근거를 답하는 읽기 전용 과제입니다. 각 사례의 정답, 역순, 근거 없는 완료 응답으로 채점기를 확인했습니다. 이 102건은 채점기 동작 시험이며 소형 모델 실행 통계에 포함하지 않았습니다. 각 패키지에는 회귀와 경계 평가 문항도 추가했습니다.

세 사례는 직접 호출했고 표본이 작습니다. 자동 선택률, 다른 모델과 런타임, 실서비스 작업의 성공률은 측정하지 않았습니다. 그룹 내부 공급자와 모델 가중치 버전도 확인하지 못했습니다. 원격 게시, 운영 변경, 실제 브라우저 또는 문서 프로그램에서만 판정 가능한 결과는 개별 실행에서 별도로 확인해야 합니다. 기존 외부 자료의 확인 날짜는 새로 검증한 것으로 바꾸지 않았습니다.
