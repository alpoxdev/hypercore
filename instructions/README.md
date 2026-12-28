# Instructions Base

This folder is the LLM working-instruction layer for this project. Its purpose is to make agents such as Codex, Claude Code, Grok Build (formerly Cursor), and GitHub Copilot share the same project intent and verification standards so they work consistently.

> Korean version: [`README.ko.md`](README.ko.md). Documents in this base are paired: `X.md` is English and `X.ko.md` is Korean. Keep both sides in sync. This does not apply to `skills/`, which uses canonical Markdown only.

## Areas

| Area | File | Purpose |
|---|---|---|
| Context Engineering | [`context-engineering/CONTEXT_ENGINEERING.md`](context-engineering/CONTEXT_ENGINEERING.md) | Design prompt, context, and tool instructions in a runtime-neutral way |
| Prompt Authoring | [`context-engineering/references/prompt-authoring.md`](context-engineering/references/prompt-authoring.md) | Practical template for writing a role prompt as an execution contract |
| Prompt & Skill Caching | [`cache/CACHE.md`](cache/CACHE.md) | Keep the reusable prefix of a prompt or skill stable so provider prompt caching can serve it |
| AGENTS.md / CLAUDE.md | [`agents-md/AGENTS_MD.md`](agents-md/AGENTS_MD.md) | Author repository agent instruction files as a small, evidenced, portable contract |
| Skill Authoring | [`skill/SKILL_AUTHORING.md`](skill/SKILL_AUTHORING.md) | Design a reusable skill folder as a triggerable, structured, verifiable execution package |
| Skill Prompt/Loop/Eval | [`skill/references/prompt-loop-eval.md`](skill/references/prompt-loop-eval.md) | Design a skill as a small iterable, verifiable program rather than a single prompt |
| Autoresearch | [`autoresearch/AUTORESEARCH.md`](autoresearch/AUTORESEARCH.md) | Design an autonomous iteration harness with goal, scope, metric, verification, guard, log, and rollback |
| Harness Engineering | [`harness-engineering/HARNESS_ENGINEERING.md`](harness-engineering/HARNESS_ENGINEERING.md) | Manage prompts, agents, and tool use as a testable harness |
| Loop Engineering | [`loop-engineering/LOOP_ENGINEERING.md`](loop-engineering/LOOP_ENGINEERING.md) | Design autonomous agent loops — trigger, work source, state, maker/checker split, verifiable stop condition, budget — one level above the harness |
| Graph Engineering | [`graph-engineering/GRAPH_ENGINEERING.md`](graph-engineering/GRAPH_ENGINEERING.md) | Design multi-step and multi-agent work as a graph of nodes, edges, and state — and know when not to |
| MCP | [`mcp/MCP.md`](mcp/MCP.md) | Build, connect, and govern Model Context Protocol servers and clients against the current revision (`2026-07-28`): when to build one, protocol rules, tool design, security, host integration, and verification |
| Harness Anatomy | [`harness-engineering/references/harness-anatomy.md`](harness-engineering/references/harness-anatomy.md) | The parts a harness is made of and when a harness component has gone stale |
| Context Management | [`context-engineering/references/context-management.md`](context-engineering/references/context-management.md) | Write, select, compress, and isolate context over a long run; per-runtime compaction and memory surfaces |
| Context Core Principles | [`context-engineering/references/core-principles.md`](context-engineering/references/core-principles.md) | The altitude, specificity, and priority rules an instruction should carry before it is written |
| Context Techniques | [`context-engineering/references/techniques.md`](context-engineering/references/techniques.md) | Decomposition and the other recurring techniques that turn complex work into executable steps |
| Runtime Profiles | [`context-engineering/references/runtime-profiles.md`](context-engineering/references/runtime-profiles.md) | Per-runtime instruction surfaces, precedence, and capability differences kept out of shared text |
| Parallel Workflows | [`context-engineering/references/parallel-workflows.md`](context-engineering/references/parallel-workflows.md) | Independence, ownership, isolation, integration, and verification rules for parallel work and subagents |
| Harness Measurement | [`harness-engineering/references/measurement.md`](harness-engineering/references/measurement.md) | Derivation for the repetition, aggregation, and context-variable rules: `pass^k`, sample size, behavioral vs end-to-end evals |
| Harness Evaluation Patterns | [`harness-engineering/references/evaluation-patterns.md`](harness-engineering/references/evaluation-patterns.md) | Deterministic assertions and the other eval patterns for checking agent output |
| Harness Evidence & Recovery | [`harness-engineering/references/evidence-and-recovery.md`](harness-engineering/references/evidence-and-recovery.md) | Working shape of the evidence, verification-cost-reduction, and long-horizon recovery rules |
| Skill Common Rules | [`harness-engineering/references/skill-common-rules.md`](harness-engineering/references/skill-common-rules.md) | Shared Korean output default, worktree hygiene, test discipline, conditional trailers, and disk state/resume rules across skills |
| Weak-Model Workflow Eval | [`harness-engineering/references/weak-model-eval.md`](harness-engineering/references/weak-model-eval.md) | Scenarios, runtime commands, and the scorer that count step, state, and checklist omissions when a weak model follows `hyper` |
| Harness Agent Security | [`harness-engineering/references/agent-security.md`](harness-engineering/references/agent-security.md) | The OWASP agentic threat enumeration behind the minimum security assertions |
| Graph Framework Mapping | [`graph-engineering/references/framework-mapping.md`](graph-engineering/references/framework-mapping.md) | Translate graph primitives across five runtimes using only what their documentation states |
| Graph as Context | [`graph-engineering/references/graph-as-context.md`](graph-engineering/references/graph-as-context.md) | Build a content graph read as context, separate from the graph that decides what runs next |
| Graph Patterns | [`graph-engineering/references/graph-patterns.md`](graph-engineering/references/graph-patterns.md) | Recurring graph topologies, what each demands of state and edges, and how each is evaluated |
| When Not to Use Graphs | [`graph-engineering/references/when-not-to-use-graphs.md`](graph-engineering/references/when-not-to-use-graphs.md) | Screening questions, cost model, and cheaper alternative to settle before building a graph |
| Sourcing | [`sourcing/reliable-search.md`](sourcing/reliable-search.md) | Standards for research, search, and source verification |
| Validation | [`validation/index.md`](validation/index.md) | Standards to satisfy before claiming a task is complete |

## Source management

External sources are cited **inline with the URL and the date it was checked** — in a `Sources` section where a document has one, and next to the claim otherwise. There is no repository-maintenance ledger and no exception: a claim kept away from its citation drifts out of sync with it, and a reader cannot tell whether it still holds. [`sourcing/reliable-search.md`](sourcing/reliable-search.md) carries the citation, grading, and freshness rules.

```bash
bash scripts/check-sources.sh             # date format + document length strict, links advisory
bash scripts/check-sources.sh --strict    # gate on moved links too (before a release)
bash scripts/check-sources.sh --offline   # structural checks only, no network
bash scripts/check-sources.sh --self-test # prove the checks actually catch failures
shellcheck scripts/*.sh scripts/lib/*.sh scripts/tests/*.sh        # static analysis of the checker itself (needs shellcheck)
```

The shellcheck line runs [ShellCheck](https://www.shellcheck.net/) over the bash tooling under `scripts/`. It is opt-in because ShellCheck is a system tool rather than a dependency of this repository; `scripts/verify.sh` runs it when it is installed and prints `SKIP` otherwise.

- Last full sweep: **2026-12-10**. Every area (all 11 areas, 58 English/Korean pairs) was re-verified against 334 distinct first-party and authoritative sources opened directly via HTTP GET and official Markdown/API endpoints; moved URLs (including Cursor's move to Grok Build and OpenCode's `/docs/instructions/`), completed `2026-11-30` OpenAI deprecations, Gemini 4/GPT-6.2/Claude 5.2/Bedrock caching changes, OTel GenAI `v0.1.0`, NIST SI RMF 2.0 draft, and updated CLI/MCP/skill facts were applied, and refuted or obsolete claims were removed. Per-claim checked dates live in each document; a row that could not be re-verified locally (such as host CLI flags in `weak-model-eval.md`) keeps its older date. Next full re-verification: **2027-03-10**.
- Previous sweeps: full sweep 2026-11-03 (added `loop-engineering/` and `graph-engineering/`); `mcp/` added 2026-11-07 against MCP `2026-07-28`; full sweep 2026-07-29; targeted re-verification 2026-09-19 and 2026-09-20.
- Targeted re-verification **2026-12-28**: all 348 cited URLs were re-fetched, three links that had moved or vanished were corrected, and facts that changed since 2026-12-10 were applied across the affected documents: Claude Opus 5.6/Sonnet 5.6 and GPT-6.3 Astra cache rates, GPT-6.3 guidance, Gemini Helium and the upcoming 2027-01-12 Gemini 4 cache-write pricing, Codex CLI 0.176.0 skill-list behavior and `/goal` Persistent mode, MCP `2026-07-28` clarifications (`resultType` extensions, `Mcp-Param` base64), updated SDK and Inspector versions, and ATLAS v2026.12. Lane notes and the deletion log live in `.hyper/research/` (not tracked).
- The link check reads inline citations only: it skips fenced code blocks and documentation example URLs on the RFC 2606 reserved domains (`example.com`, `example.net`, `example.org`, `*.example`) and loopback addresses (`localhost`, `127/8`, `[::1]`), and reports how many it skipped — including the URLs inside code blocks that it did not check, so nothing is dropped silently. Every other URL must resolve without a redirect.
- Keep the quarterly re-verification cadence as project policy: vendor documentation changes on its own schedule, and this cadence is our chosen review interval rather than a vendor guarantee. arXiv and standards documents decay differently, so a URL check is enough for those.
- `.hyper/` is covered by `.gitignore`, so untracked research reports under `.hyper/research/` are a **local re-verification cache** and do not exist in another clone. `.hyper/` also contains tracked files, so the directory itself is present in any clone. Shareable evidence is always the URL inside the document.

## Authoring principles

1. **Runtime neutral**: keep model- or vendor-specific rules in a provider profile.
2. **Explicit priority**: always separate scope, authority, required/forbidden, and verification.
3. **Harness first**: for a significant instruction change, ten eval cases beat three examples.
4. **Contract over role**: fix intent, scope, authority, context, output, and verification before persona.
5. **Source grounded**: prefer official documentation, standards, and papers for claims about recency, tool behavior, and security.
6. **Short root, deep reference**: keep top-level documents within 200-300 lines and push detail into `references/`.
7. **Bilingual parity**: `X.md` and `X.ko.md` must carry the same contract. If they disagree, that is a defect, not a translation nuance.

## Recommended loading order

```markdown
@instructions/README.md
@instructions/context-engineering/CONTEXT_ENGINEERING.md
@instructions/context-engineering/references/prompt-authoring.md
@instructions/cache/CACHE.md
@instructions/skill/SKILL_AUTHORING.md
@instructions/skill/references/prompt-loop-eval.md
@instructions/autoresearch/AUTORESEARCH.md
@instructions/harness-engineering/HARNESS_ENGINEERING.md
@instructions/loop-engineering/LOOP_ENGINEERING.md
@instructions/graph-engineering/GRAPH_ENGINEERING.md
@instructions/mcp/MCP.md
@instructions/sourcing/reliable-search.md
@instructions/validation/index.md
```

Load the `.ko.md` counterpart instead when the working language is Korean. Do not load both — they carry the same contract and loading both only doubles context.

When you author or revise a prompt, a system message, a tool description, or a skill's loaded text, read [`cache/CACHE.md`](cache/CACHE.md) so the reusable prefix stays stable; its per-provider thresholds are in [`cache/references/provider-cache-facts.md`](cache/references/provider-cache-facts.md).

When work is bound to a specific runtime, also read [`context-engineering/references/runtime-profiles.md`](context-engineering/references/runtime-profiles.md). When using parallel work, subagents, background agents, or agent teams, also read [`context-engineering/references/parallel-workflows.md`](context-engineering/references/parallel-workflows.md).

When creating, refactoring, or reviewing a repository's `AGENTS.md` or `CLAUDE.md`, read [`agents-md/AGENTS_MD.md`](agents-md/AGENTS_MD.md), then the documents under `agents-md/references/` as needed — `discovery-and-precedence.md` for runtime loading behavior, `content-contract.md` for what earns a line, `claude-md-adapter.md` for coordinating the two files, and `evidence-and-evaluation.md` for what is actually measured.

When creating a new skill or refactoring `skills/*`, read [`skill/SKILL_AUTHORING.md`](skill/SKILL_AUTHORING.md), and add [`skill/references/prompt-loop-eval.md`](skill/references/prompt-loop-eval.md) when prompt/loop/eval design is needed. Read the anatomy, trigger, progressive disclosure, resource placement, and validation documents under `skill/references/` as required.

When designing autoresearch-style iterative improvement, metric optimization, or an autonomous debug/fix/learn/reason loop, read [`autoresearch/AUTORESEARCH.md`](autoresearch/AUTORESEARCH.md), then read further under `autoresearch/references/` according to the metric, verify, guard, log, and rollback criteria you need.

When designing any autonomous agent loop — goal-based, scheduled, or event-driven work that repeats until a stop condition holds — read [`loop-engineering/LOOP_ENGINEERING.md`](loop-engineering/LOOP_ENGINEERING.md); autoresearch is one specialized, metric-driven loop inside that area. When work is decomposed into nodes and edges with shared state, checkpoints, or fan-out/fan-in across agents, read [`graph-engineering/GRAPH_ENGINEERING.md`](graph-engineering/GRAPH_ENGINEERING.md).

When building or reviewing an MCP server or client, wiring MCP servers into an agent host, or deciding whether a capability should be an MCP server at all, read [`mcp/MCP.md`](mcp/MCP.md), then the documents under `mcp/references/` as needed — `protocol-2026-07-28.md` for wire rules and migration, `server-design.md` for the tool surface, `security-and-authorization.md` for threats and OAuth, `host-integration.md` for context cost and approvals, and `build-test-ship.md` for SDKs, the inspector, and the registry.

For work where research, recency, and source traceability matter, read [`sourcing/reliable-search.md`](sourcing/reliable-search.md) first, then `sourcing/references/` when a source ledger, citation, or freshness handling is required. For work where completion claims, evals, and agent/tool verification matter, read [`validation/index.md`](validation/index.md) together with `validation/references/`.
