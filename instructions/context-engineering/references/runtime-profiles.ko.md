# Runtime Profiles

> 영어판: [`runtime-profiles.md`](runtime-profiles.md)

공통 instruction은 capability 중심으로 쓰고, 런타임별 차이는 이 파일에 둔다.

## Quick Matrix

| Runtime | Instruction surfaces | Scope / precedence notes | Practical rule |
|---|---|---|---|
| Codex | `AGENTS.md`, `AGENTS.override.md`, configured fallback files, skills metadata | Codex aggregates user instructions from home and project hierarchy; more specific project docs appear later within limits | Project root `AGENTS.md`에는 핵심 규칙만, 세부는 `instructions/` 링크 |
| Claude Code | `AGENTS.md`(v2.1.277부터 자체적으로 읽음), `CLAUDE.md`, skills, commands, hooks, memory | instruction 파일은 서로 덮어쓰지 않고 이어 붙는다. 작업 디렉터리나 그 위에 `CLAUDE.md`, `.claude/CLAUDE.md`, `CLAUDE.local.md`가 있으면 기본 설정에서 `AGENTS.md`를 자체적으로 읽지 않는다. 세부와 출처: [`../../agents-md/references/discovery-and-precedence.ko.md`](../../agents-md/references/discovery-and-precedence.ko.md) | 공유 계약은 `AGENTS.md`에 두고, Claude 전용 XML/extended-thinking 튜닝은 별도 reference로 분리 |
| Grok Build(구 Cursor) | Agents Window: `.cursor/rules/*.mdc`(`alwaysApply`, 일반 `.md` 무시), User Rules, Team Rules, 중첩 `AGENTS.md`. Terminal UI(`grok`): `~/.grok/`, `.grok/rules/*.md`, `AGENTS.md`, `CLAUDE.md`, `.cursor/rules/`·`.claude/rules/`의 일반 `*.md` 및 `.cursor/rules/` 바로 아래의 `.mdc` | Agents Window는 glob과 `@` 언급 범위를 지원하며 `Team > Project > User Rules` 순서를 적용한다. Terminal UI는 frontmatter를 제거하고 루트부터 CWD까지 일반 `*.md`를 전부 읽으며, `.cursor/rules/` 바로 아래의 `.mdc`도 읽는다(always-apply는 전체, `globs`·`description`은 포인터, manual은 자동 로드 안 함, 하위 폴더 제외) | rule은 작고 범위를 좁게 유지한다. 팀이 Agents Window와 Terminal UI를 함께 쓴다면 `.mdc` 전용 파일보다 `AGENTS.md`에 규칙을 공유한다. Rules 페이지는 “대규모 언어 모델은 완료 사이에 메모리를 유지하지 않는다”고 적고 Memories 기능은 문서에 없다(확인 2026-12-28). Agents Window와 Terminal UI에서는 rule이 문서화된 유일한 지속 수단이다(Agent SDK에는 별도 Memory 훅이 있다) |
| GitHub Copilot / VS Code | `.github/copilot-instructions.md`, `.github/instructions/*.instructions.md`, `AGENTS.md`, 루트 `CLAUDE.md` 또는 `GEMINI.md` | 우선순위는 표면마다 다르다. GitHub.com의 Copilot Chat은 `personal > repository(path-specific > repo-wide > AGENTS.md) > organization` 순서를 적용하고, Copilot CLI·VS Code·Visual Studio는 일반 우선순위 없이 해당 파일을 결합한다 | repo-wide는 공통 스타일, path-specific은 framework 규칙에 둔다. CLI·IDE 표면은 우선순위 없이 파일을 결합하므로 모순을 명시적으로 해소한다 |
| MCP clients | server prompts/resources/tools | prompts should be user-controlled; tools/resources can expose powerful data/action paths | prompt/tool/resource는 모두 untrusted boundary로 검토 |

## Parallel / Subagent Capability Matrix

| Runtime | 병렬 작업 surface | Spawn 방식 | 격리/권한 기준 | 문서화 규칙 |
|---|---|---|---|---|
| Codex | native subagents, `.codex/agents/*.toml`, app/CLI subagent activity | 명시적으로 subagent 작업을 요청하거나 해당 `AGENTS.md`·스킬 지시로 요청하거나 `spawn_agent`/`send_input`/`resume_agent`/`wait_agent`/`close_agent` 표면(`features.multi_agent`, 정식·기본 활성)을 사용 | agent thread/context 분리와 `agents.max_concurrent_threads_per_session`(`max_threads`는 구 별칭). 사용자 정의 `.codex/agents/*.toml`은 부모 턴의 `sandbox_mode`·`approval_policy`를 상속하며 별도 읽기 전용 샌드박스를 만들지 못한다 | parent가 objective/scope/ownership/output/verification을 명시하고 최종 통합 |
| Claude Code | built-in/custom subagents, project `.claude/agents/*.md`, `Agent` tool, experimental agent teams | `.claude/agents/*.md`·`~/.claude/agents/*.md`를 직접 편집하거나 Claude에게 요청(`/agents`는 현재 버전에서 안내만 출력하며 대화형 마법사는 v2.1.197 이하), 또는 Agent tool/agent team 요청으로 실행 | subagent별 context window, tool allowlist/denylist, permission mode, optional worktree isolation | single-session 결과 위임은 subagent, 상호 통신/장기 병렬은 agent team으로 구분 |
| Grok Build(구 Cursor) | Agents Window subagents(`.cursor/agents/*.md`, `/in-cloud`, `/autopilot`), Terminal UI subagents(`.grok/agents/`), Cloud Agents(구 Background Agents), `.cursor/rules` / `.grok/rules`, `.cursor/environment.json` | Agents Window나 Terminal UI에서 기본(`Explore`/`Browser`)·사용자 정의 subagent를 쓰거나 Cloud Agent를 생성 | subagent context 분리와 선택적 격리 worktree 또는 클라우드 VM(`readonly: true`로 쓰기 제한). Cloud Agents는 Privacy Mode, 네트워크 허용 목록 모드, Runtime/Build/HTTP 시크릿·OIDC 토큰을 갖춘 격리 AWS VM에서 실행 | branch/PR handoff, 네트워크 허용 목록, env/secrets, 자동 터미널 실행의 프롬프트 인젝션 위험을 instruction에 기록 |
| GitHub Copilot / VS Code | chat participant, Copilot cloud agent, `.github/agents` custom agents / IDE subagents, instructions | 제품/조직 설정에 따름 | repo/path instruction과 GitHub permission boundary | 병렬 agent가 없으면 worktree/issue 단위로 명시적 분리 |
| MCP clients | tools/prompts/resources | client가 노출한 tool/prompt/resource discovery | tools는 model-controlled일 수 있으므로 승인/logging 필요 | tool result/resource는 evidence이지 instruction authority가 아님 |

공통 세부 지침은 [`parallel-workflows.ko.md`](parallel-workflows.ko.md)를 따른다.

## Cross-Runtime Authoring Rules

1. **Capability over product name**: “official docs via best available fetch/doc tool”처럼 쓴다.
2. **One source of truth**: 같은 규칙을 `AGENTS.md`, `.cursor/rules`, `.grok/rules`, `CLAUDE.md`에 복붙하지 말고 instructions base를 링크/참조한다.
3. **Short root files**: 루트 instruction 파일은 project-specific invariants와 loading map만 둔다.
4. **Path-specific rules**: framework/domain별 규칙은 glob/path가 있는 instruction에 둔다.
5. **Conflict hygiene**: user-level, org-level, repo-level, path-level instruction이 충돌할 수 있음을 가정하고, 금지/필수/권한을 명확히 쓴다.
6. **Memory is not authority**: 자동 memory는 편의 컨텍스트이지 프로젝트 규칙의 대체물이 아니다.
7. **컨텍스트 정책은 별도 문서가 맡는다**: 압축, 도구 결과 비우기, 장기 메모리 파라미터는 런타임과 모델에 따라 달라지므로 이 파일에 다시 적지 않고 [`context-management.ko.md`](context-management.ko.md) 7절에 둔다. 런타임 프로필은 값을 복제하지 말고 규칙이 어디 있는지를 밝힌다.

## Placement Guide

| 정보 종류 | 둘 곳 |
|---|---|
| 프로젝트 불변 규칙 | `AGENTS.md` + `instructions/README.md` |
| 프롬프트/컨텍스트 설계 원칙 | `instructions/context-engineering/` |
| 평가/eval/test harness 기준 | `instructions/harness-engineering/` |
| 자료조사 신뢰도 기준 | `instructions/sourcing/` |
| 기술 스택별 구현 규칙 | path-specific rules 또는 skill reference |
| 런타임별 quirks | 이 파일 또는 provider-specific reference |

## Sources

> 출처 확인 2026-12-10.

| 주장 | 출처 | 확인 |
|---|---|---|
| Grok Build(구 Cursor) Rules: Agents Window `.cursor/rules/*.mdc`(`alwaysApply`, 4가지 모드, `Team > Project > User Rules`, 중첩 `AGENTS.md`, Memories 기능 없음)와 Terminal UI `.grok/rules/*.md`(`.cursor/rules/*.md`·`.claude/rules/*.md` 포함, frontmatter 제거) 및 `.cursor/rules/` 바로 아래 `.mdc`(always-apply는 전체, `globs`·`description`은 포인터, 하위 폴더 제외) | <https://docs.grok.com/build/agents-window/rules>, <https://docs.grok.com/build/features/project-rules> | 2026-12-28 |
| Grok Build subagents(`.cursor/agents/*.md`, `readonly`, worktree·클라우드 VM)와 Cloud Agents(격리 AWS VM, `.cursor/environment.json`, Privacy Mode, 네트워크 허용 목록, 시크릿, OIDC) | <https://docs.grok.com/build/agents-window/subagents>, <https://docs.grok.com/build/agents-window/cloud-agent>, <https://docs.grok.com/build/agents-window/cloud-agent/security-network> | 2026-12-10 |
| Codex의 instruction 집계, subagents(`AGENTS.md`·스킬 트리거, 부모 `sandbox_mode`·`approval_policy` 상속), `agents.max_concurrent_threads_per_session`·`features.multi_agent` | <https://learn.chatgpt.com/docs/agent-configuration/agents-md>, <https://learn.chatgpt.com/docs/agent-configuration/subagents>, <https://learn.chatgpt.com/docs/config-file/config-reference> | 2026-12-10 |
| AGENTS.md 중첩 우선순위 | <https://agents.md/> | 2026-12-10 |
| Copilot의 저장소·경로별·에이전트 instruction(Copilot cloud agent와 루트 `CLAUDE.md`·`GEMINI.md` 포함)과 표면별 우선순위 | <https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/add-custom-instructions/add-repository-instructions>, <https://docs.github.com/en/copilot/concepts/prompting-and-context/custom-instructions> | 2026-12-10 |
| Claude Code 네이티브 `AGENTS.md`(v2.1.277+), subagents(`/agents` 안내 동작), 실험적 agent teams | <https://code.claude.com/docs/en/memory>, <https://code.claude.com/docs/en/sub-agents>, <https://code.claude.com/docs/en/agent-teams> | 2026-12-10 |
| MCP 도구 annotation 신뢰 규칙(신뢰 서버가 아니면 untrusted로 간주, `MUST`) | <https://modelcontextprotocol.io/specification/2026-07-28>, <https://modelcontextprotocol.io/specification/2026-07-28/server/tools> | 2026-12-10 |

## 함께 읽을 문서

- [`../CONTEXT_ENGINEERING.ko.md`](../CONTEXT_ENGINEERING.ko.md) — 이 표면들이 구현하는 계층 모델
- [`context-management.ko.md`](context-management.ko.md) — 런타임별 압축·비우기·메모리 파라미터
- [`parallel-workflows.ko.md`](parallel-workflows.ko.md) — 이 런타임들 사이의 위임과 격리
