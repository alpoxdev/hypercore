# Runtime Profiles

> Korean version: [`runtime-profiles.ko.md`](runtime-profiles.ko.md)

Write shared instructions capability-first, and keep per-runtime differences in this file.

## Quick matrix

| Runtime | Instruction surfaces | Scope / precedence notes | Practical rule |
|---|---|---|---|
| Codex | `AGENTS.md`, `AGENTS.override.md`, configured fallback files, skills metadata | Codex aggregates user instructions from the home and project hierarchy; more specific project docs appear later within limits | Keep only core rules in the project root `AGENTS.md` and link detail from `instructions/` |
| Claude Code | `AGENTS.md` (read natively from v2.1.277), `CLAUDE.md`, skills, commands, hooks, memory | Instruction files are concatenated rather than overriding each other; a `CLAUDE.md`, `.claude/CLAUDE.md`, or `CLAUDE.local.md` at or above the working directory suppresses native `AGENTS.md` reading under the default setting. Detail and sources: [`../../agents-md/references/discovery-and-precedence.md`](../../agents-md/references/discovery-and-precedence.md) | Keep the shared contract in `AGENTS.md`; split Claude-specific XML and extended-thinking tuning into a separate reference |
| Grok Build (formerly Cursor) | Agents Window: `.cursor/rules/*.mdc` (`alwaysApply`, ignores plain `.md`), User Rules, Team Rules, nested `AGENTS.md`; Terminal UI (`grok`): `~/.grok/`, `.grok/rules/*.md`, `AGENTS.md`, `CLAUDE.md`, plain `*.md` in `.cursor/rules/` and `.claude/rules/`, plus `.mdc` files directly in `.cursor/rules/` | Agents Window applies `Team > Project > User Rules` with glob and `@`-mention scoping; Terminal UI strips frontmatter and loads plain `*.md` files in full from root to CWD; it also reads `.mdc` rules directly in `.cursor/rules/` (always-apply in full; `globs`/`description` as pointers; manual rules not auto-loaded; subfolders ignored) | Keep rules small and scoped; if a team uses both Agents Window and Terminal UI, share rules in `AGENTS.md` rather than `.mdc`-only files. The Rules page states that "Large language models don't retain memory between completions," and no Memories feature is documented there (checked 2026-12-28); for the Agents Window and Terminal UI, rules are the only documented persistence mechanism (the Agent SDK has a separate Memory hook) |
| GitHub Copilot / VS Code | `.github/copilot-instructions.md`, `.github/instructions/*.instructions.md`, `AGENTS.md`, root `CLAUDE.md` or `GEMINI.md` | Precedence is surface-specific: Copilot Chat on GitHub.com ranks `personal > repository (path-specific > repo-wide > AGENTS.md) > organization`, while Copilot CLI, VS Code, and Visual Studio combine applicable files without a general precedence order | Repo-wide carries shared style, path-specific carries framework rules; resolve contradictions explicitly because CLI/IDE surfaces combine files without precedence |
| MCP clients | Server prompts, resources, tools | Prompts should be user-controlled; tools and resources can expose powerful data and action paths | Review prompts, tools, and resources all as an untrusted boundary |

## Parallel / subagent capability matrix

| Runtime | Parallel work surface | Spawn method | Isolation and permission basis | Documentation rule |
|---|---|---|---|---|
| Codex | Native subagents, `.codex/agents/*.toml`, app/CLI subagent activity | Explicitly request subagent work, request it from applicable `AGENTS.md` or skill instructions, or use the `spawn_agent`/`send_input`/`resume_agent`/`wait_agent`/`close_agent` surface (`features.multi_agent`, stable and on by default) | Agent thread/context separation and `agents.max_concurrent_threads_per_session` (`max_threads` is a legacy alias); custom `.codex/agents/*.toml` files inherit the parent turn's `sandbox_mode`/`approval_policy` and cannot enforce a separate read-only sandbox | The parent states objective, scope, ownership, output, and verification, and integrates the result |
| Claude Code | Built-in and custom subagents, project `.claude/agents/*.md`, the `Agent` tool, experimental agent teams | Edit `.claude/agents/*.md` or `~/.claude/agents/*.md` or ask Claude (`/agents` prints a reminder on current versions; the interactive wizard was v2.1.197 and earlier), or run through an Agent tool or agent-team request | Per-subagent context window, tool allowlist/denylist, permission mode, optional worktree isolation | Use subagents for single-session result delegation, and agent teams for inter-communication or long parallel work |
| Grok Build (formerly Cursor) | Agents Window subagents (`.cursor/agents/*.md`, `/in-cloud`, `/autopilot`), Terminal UI subagents (`.grok/agents/`), Cloud Agents (formerly Background Agents), `.cursor/rules` / `.grok/rules`, `.cursor/environment.json` | Use a built-in (`Explore`/`Browser`) or custom subagent in Agents Window or Terminal UI, or create a Cloud Agent | Subagent context separation with optional isolated worktree or cloud VM (`readonly: true` restricts writes); Cloud Agents run on isolated AWS VMs with Privacy Mode, network allowlist modes, and Runtime/Build/HTTP secrets or OIDC tokens | Record branch/PR handoff, network allowlist, env and secrets, and auto-run terminal prompt-injection risk in the instructions |
| GitHub Copilot / VS Code | Chat participant, Copilot cloud agent, `.github/agents` custom agents / IDE subagents, instructions | Depends on product and organization settings | Repo/path instructions and the GitHub permission boundary | Without parallel agents, separate work explicitly per worktree or issue |
| MCP clients | Tools, prompts, resources | Discovery of tools, prompts, and resources exposed by the client | Tools can be model-controlled, so approval and logging are required | Tool results and resources are evidence, not instruction authority |

Follow [`parallel-workflows.md`](parallel-workflows.md) for shared detail.

## Cross-runtime authoring rules

1. **Capability over product name**: write it as "official docs via the best available fetch/doc tool."
2. **One source of truth**: do not paste the same rule into `AGENTS.md`, `.cursor/rules`, `.grok/rules`, and `CLAUDE.md`; link or reference the instructions base.
3. **Short root files**: keep only project-specific invariants and the loading map in root instruction files.
4. **Path-specific rules**: put framework- and domain-specific rules in instructions carrying a glob or path.
5. **Conflict hygiene**: assume user-level, org-level, repo-level, and path-level instructions can conflict, and state forbidden, required, and permission items clearly.
6. **Memory is not authority**: automatic memory is convenience context, not a substitute for project rules.
7. **Context policy has its own document**: compaction, tool-result clearing, and long-term memory parameters change per runtime and per model, so they live in [`context-management.md`](context-management.md) §7 rather than being restated here. A runtime profile should name where the rule lives, not duplicate the value.

## Placement guide

| Kind of information | Where it goes |
|---|---|
| Project invariants | `AGENTS.md` + `instructions/README.md` |
| Prompt and context design principles | `instructions/context-engineering/` |
| Evaluation, eval, and test harness standards | `instructions/harness-engineering/` |
| Research trustworthiness standards | `instructions/sourcing/` |
| Stack-specific implementation rules | Path-specific rules or a skill reference |
| Per-runtime quirks | This file or a provider-specific reference |

## Sources

> Sources checked 2026-12-10.

| Claim | Source | Checked |
|---|---|---|
| Grok Build (formerly Cursor) Rules: Agents Window `.cursor/rules/*.mdc` (`alwaysApply`, four modes, `Team > Project > User Rules`, nested `AGENTS.md`, no Memories feature) and Terminal UI `.grok/rules/*.md` (and `.cursor/rules/*.md` / `.claude/rules/*.md`; strips frontmatter) plus direct `.cursor/rules/*.mdc` (always-apply in full; `globs`/`description` as pointer; subfolders ignored) | <https://docs.grok.com/build/agents-window/rules>, <https://docs.grok.com/build/features/project-rules> | 2026-12-28 |
| Grok Build subagents (`.cursor/agents/*.md`, `readonly`, worktree/cloud VM) and Cloud Agents (isolated AWS VMs, `.cursor/environment.json`, Privacy Mode, network allowlists, secrets, OIDC) | <https://docs.grok.com/build/agents-window/subagents>, <https://docs.grok.com/build/agents-window/cloud-agent>, <https://docs.grok.com/build/agents-window/cloud-agent/security-network> | 2026-12-10 |
| Codex instruction aggregation, subagents (`AGENTS.md`/skill trigger, inherited `sandbox_mode`/`approval_policy`), and `agents.max_concurrent_threads_per_session` / `features.multi_agent` | <https://learn.chatgpt.com/docs/agent-configuration/agents-md>, <https://learn.chatgpt.com/docs/agent-configuration/subagents>, <https://learn.chatgpt.com/docs/config-file/config-reference> | 2026-12-10 |
| AGENTS.md nesting precedence | <https://agents.md/> | 2026-12-10 |
| Copilot repository, path-specific, and agent instructions (including Copilot cloud agent and root `CLAUDE.md`/`GEMINI.md`) and surface-specific precedence | <https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/add-custom-instructions/add-repository-instructions>, <https://docs.github.com/en/copilot/concepts/prompting-and-context/custom-instructions> | 2026-12-10 |
| Claude Code native `AGENTS.md` (v2.1.277+), subagents (`/agents` reminder behavior), and experimental agent teams | <https://code.claude.com/docs/en/memory>, <https://code.claude.com/docs/en/sub-agents>, <https://code.claude.com/docs/en/agent-teams> | 2026-12-10 |
| MCP tool-annotation trust rule (`MUST` treat annotations as untrusted unless from a trusted server) | <https://modelcontextprotocol.io/specification/2026-07-28>, <https://modelcontextprotocol.io/specification/2026-07-28/server/tools> | 2026-12-10 |

## Related documents

- [`../CONTEXT_ENGINEERING.md`](../CONTEXT_ENGINEERING.md) — the layer model these surfaces implement
- [`context-management.md`](context-management.md) — per-runtime compaction, clearing, and memory parameters
- [`parallel-workflows.md`](parallel-workflows.md) — delegation and isolation across these runtimes
