# Provider Cache Facts

> Korean version: [`provider-cache-facts.ko.md`](provider-cache-facts.ko.md)

**Purpose**: hold the numbers that the caching contract depends on (minimum cacheable length, lifetime, write and read pricing, cacheable block types) so the contract itself stays stable when a vendor changes them.

**Policy**: re-verify every row each quarter and update its date instead of editing [`../CACHE.md`](../CACHE.md). The quarterly cadence is this project's review policy, not a vendor statement about how often their terms change.

---

## 1. Anthropic

Sources: <https://platform.claude.com/docs/en/build-with-claude/prompt-caching>, <https://platform.claude.com/docs/en/build-with-claude/mid-conversation-system-messages>, <https://platform.claude.com/docs/en/release-notes/overview>, and <https://code.claude.com/docs/en/prompt-caching> (checked 2026-12-10)

| Fact | Value |
|---|---|
| Enabling | A single top-level `cache_control` field ("automatic caching"), or `cache_control` on individual content blocks ("explicit cache breakpoints"). `ephemeral` is the only cache type. On **Managed Agents**, prompt caching is always on with a 5-minute default TTL |
| Automatic caching | The breakpoint is applied to the last cacheable block and moves forward as the conversation grows. It uses one of the 4 breakpoint slots; if 4 explicit breakpoints already exist the request returns a 400. If the last block is ineligible, the system walks backward to the nearest eligible block. Anthropic's doc states automatic caching is available on every platform except `Amazon Bedrock (bedrock-runtime)` (returns 400; use explicit breakpoints), whereas AWS Bedrock's own guide lists top-level `cache_control` support on specific Claude models (Haiku 4.5 through Haiku/Sonnet/Opus 5.6; check the model card) |
| Breakpoint limit | 4 cache breakpoints per request. Breakpoints themselves add no cost |
| TTL | 5 minutes by default, 1 hour with `"ttl": "1h"`. The lifetime is measured from the start of the request that wrote the entry, so generation time counts against it. A 5-minute entry is refreshed at no additional cost each time it is used |
| Write cost | 1.25× the base input price for a 5-minute entry; 2× for a 1-hour entry. When TTLs are mixed in one request, a longer-TTL entry must appear before any shorter-TTL entry |
| Read cost | 0.1× the base input price; 0.025× on Claude Fable 5.2, Claude Mythos 5.2 (launched 2026-11-09), Claude Fable 5.1, and Claude Mythos 5.1; 0.05× on Claude Opus 5.6, Claude Opus 5.5, Claude Sonnet 5.6, and Claude Sonnet 5.5 |
| Minimum cacheable length | 512 tokens for Claude Fable 5.2, Mythos 5.2, Fable 5.1, Mythos 5.1, Opus 5.6, Opus 5.5, Opus 5, Sonnet 5.6, Sonnet 5.5, Fable 5, Mythos 5, Haiku 5.5. 1,024 for Opus 4.8, Opus 4.1, Sonnet 5, Sonnet 4.6. 2,048 for Mythos Preview, Opus 4.7 (4,096 on Bedrock). 4,096 for Opus 4.6, Opus 4.5 (deprecated 2026-11-23, retires 2027-01-22), Haiku 4.5. A shorter prompt is processed without caching and returns no error |
| Lookback | Each breakpoint checks at most 20 positions backward for an entry an earlier request wrote, counting the breakpoint as the first. A run of consecutive `tool_use` blocks, or of consecutive `tool_result` blocks, counts as one position |
| Isolation | Between organizations; additionally between workspaces on the Claude API, Claude Platform on AWS, and Microsoft Foundry. Bedrock and Claude Models on Google Cloud (Google managed) isolate at the organization level only |
| Concurrent requests | An entry becomes readable only after the first response starts |

**Cacheable**: tool definitions in `tools`, content blocks in `system`, text blocks in `messages.content` for both roles, images and documents in user turns, and tool use and tool results in both roles.

**Not directly cacheable**: thinking blocks (they can still be cached alongside other content in earlier assistant turns, and then count as input tokens when read), sub-content blocks such as citations (cache the top-level block instead), and empty text blocks.

**Observation**: `usage.cache_read_input_tokens` (reads), `usage.cache_creation_input_tokens` (writes, equal to the sum of the nested `cache_creation` breakdown), and `usage.input_tokens`, which counts only tokens **after** the last breakpoint. The nested `cache_creation.ephemeral_5m_input_tokens` and `ephemeral_1h_input_tokens` split writes by TTL. **Cache diagnostics** is GA: an opt-in `diagnostics` object compares consecutive requests to locate prefix divergence.

**Append-only updates that keep the prefix**: `max_tokens: 0` writes the cache and returns without output to pre-warm a prefix (rejects `stream: true`, `thinking.type: "enabled"`, `output_config.format`, forced `tool_choice` `tool`/`any`, and Message Batches); the thinking configuration, `output_config.effort`, and `speed: "fast"` vs standard must match the real requests because they render into or split the cache. On supported models (Claude Fable 5.2, Mythos 5.2, Fable 5.1, Mythos 5.1, Fable 5, Mythos 5, Opus 5.6, Opus 5.5, Opus 4.8, Opus 5, Sonnet 5.6, Sonnet 5.5, and Haiku 5.5 — excluding Claude Sonnet 5), a `{"role": "system"}` message appended to `messages` adds instructions (and supports **per-message effort** changes) without invalidating the cached prefix, and the `mid-conversation-system-clear-at-2026-08-21` beta adds turn-scoped `clear_at` system messages. For mid-conversation tool changes, `inline-tools-2026-09-15` (Claude API, Claude Platform on AWS, Anthropic-managed GCP, Microsoft Foundry) supports full tool definitions in `tool_addition`, while `mid-conversation-tool-changes-2026-07-01` (also works on Bedrock and Google-managed GCP) references declared tools only.

**Rate limits**: the page states that cache hits are not deducted against the rate limit, while also noting that the reported token breakdown drives rate-limit accounting. Treat rate-limit effects as provider-side behavior to measure, not as a planning constant.

---

## 2. OpenAI

Sources: <https://developers.openai.com/api/docs/guides/prompt-caching> and <https://developers.openai.com/api/docs/changelog> (checked 2026-12-10)

| Fact | Value |
|---|---|
| Enabling | Enabled by default for supported models. GPT-5.6 and later support both implicit and explicit caching; earlier models support implicit caching only |
| Placement control (GPT-5.6 and later) | `prompt_cache_options.mode: "explicit"` restricts caching to developer-marked breakpoints made with `prompt_cache_breakpoint` on a content block. Explicit-only mode lets content after the last breakpoint be billed at the uncached input rate with no write charge. Implicit mode places a breakpoint at the end of the latest eligible message. Up to 4 cache writes per request |
| Minimum cacheable prompt length | 1,024 visible input tokens for GPT-5.6 and later. For earlier models it varies with request settings such as tools, images, output schemas, reasoning effort, and verbosity. Tokens in the provider's hidden system content do not count |
| Write cost | 1.25× the uncached input rate for the default 30-minute lifetime; 2.5× for the 12-hour lifetime in the Responses API. Earlier models add no separate write charge |
| Read cost | 0.1× the uncached input rate; 0.05× on five models — GPT-6.3 Astra (launched 2026-12-11), GPT-6.2 Astra, GPT-6.2 Sol (launched 2026-11-17), GPT-6.1 Sol, and GPT-6.1 Terra. The same page states cached input is discounted up to 95% |
| Lifetime | `prompt_cache_options.ttl` is `"30m"` (default) or `"12h"`. A 30-minute read refreshes coverage to at least 30 minutes after the read; it does not restart a 12-hour clock. Earlier models use `prompt_cache_retention`: `in_memory` (typically 5–10 minutes of inactivity, up to 1 hour) or `24h` (typically around 30 minutes, retained up to 24 hours). Organizations without Zero Data Retention default to `24h`; organizations with it default to `in_memory` for models that support both, while `GPT-5.5` and `GPT-5.5 Pro` support `24h` only |
| Routing | Cached states live on individual machines; traffic above 15 requests per minute can cause overflow routing. GPT-5.6 and later route automatically. Before that, a stable `prompt_cache_key` routes related requests to the same cache, with about 15 requests per minute per key for busy groups. A key influences routing and does not guarantee a hit |
| Observation | `usage.input_tokens_details.cached_tokens` and `.cache_write_tokens`; on GPT-5.6 and later, `.cache_write_tokens_details.ttl_30m_tokens` and `.ttl_12h_tokens` split writes by lifetime. Earlier models round cached tokens down to a multiple of 128 |
| Prewarm | `prompt_cache_options.prewarm: true` prepares the cache without generating output; the written tokens bill at the write rate for the chosen lifetime |
| Top-level `instructions` (GPT-6.2+) | On GPT-6.2 and later in the Responses API, top-level `instructions` is appended *after* `input` (beyond eligible breakpoints) and billed at the **uncached** input rate even on a cache hit. Put reusable instructions in the initial `developer` message in `input`; use top-level `instructions` only for per-turn guidance. `additional_tools` items cannot carry `prompt_cache_breakpoint` |

**Session reuse is not a cache guarantee.** Agents API calls use the same prompt-caching behavior as the Responses API; reusing context within a session can preserve a shared prefix, but maintaining a session does not guarantee a hit.

**Settings that rewrite the prefix and rate limits**: `model`, `tools`, `parallel_tool_calls`, `text.format`, `reasoning.effort`, `text.verbosity`, and `context_management` (compaction) can each change rendered content. Append-only alternatives on GPT-6 and later include `configuration_update` for `reasoning.effort`, appended format updates for `text.format`, and `tool_choice: "none"` / `allowed_tools` / `tool_search` (`defer_loading: true`) / developer-role `additional_tools` for tools. Cached input tokens still count toward TPM rate limits.

---

## 3. Google

Sources: [implicit caching, Interactions API](https://aistudio.google.com/docs/caching.md), [Context caching, generateContent API](https://aistudio.google.com/docs/caching.md?generate-content=true), [GenerateContent API reference](https://aistudio.google.com/api-reference/generate-content.md), [Mid-conversation system instructions](https://aistudio.google.com/docs/mid-conversation-instructions.md), and [Gemini API release notes](https://aistudio.google.com/docs/changelog.md) (all checked 2026-12-10).

| Fact | Value |
|---|---|
| Two mechanisms | **Implicit caching**: default on Gemini 2.5+ and the **only** option on all Gemini 4 models and the Interactions API — no setup calls, no write surcharge, no storage fee; 95% input discount on Gemini 4 (all tiers), 90% on Gemini 3.8 Flash / 3.6 Flash (all tiers), and 90% Standard/Priority or 80% Flex/Batch on Gemini 3.1 Pro Preview. **Explicit caching**: Beta (`v1beta`) on legacy `generateContent` API only, for Gemini 3 and Gemini 2.5 models, with guaranteed TTL retention and a prorated storage fee (implicit caching does not apply when an explicit cache is attached); **not supported on Gemini 4 models** |
| Which API and deprecations | The Interactions API ("Recommended") supports implicit caching only; legacy `generateContent` carries explicit `v1beta` caching for Gemini 3 and 2.5 only. Effective 2026-12-01, `gemini-4-argon` is deprecated (auto-routes to `gemini-4-carbon` on 2026-12-15), and `gemini-2.5-pro` and `gemini-2.5-flash` are deprecated (auto-routing to `gemini-3.8-flash` and `gemini-3.5-flash-lite`; `gemini-2.5-flash-lite` remains active) |
| Minimum input for implicit caching | 4,096 tokens for Gemini 4 Neon, Gemini 4 Carbon, Gemini 4 Helium (GA 2026-12-18), Gemini 4 Hydrogen, Gemini 3.8 Flash, Gemini 3.6 Flash, and Gemini 3.1 Pro Preview; Gemini Live 1 and Gemini Live Duplex 1 use automatic floors (session prefix / thinking tokens; 95%, Standard, implicit only). Argon (deprecated, routes to Carbon) and the 2,048-token Gemini 2.5 floor appear only in Limitations now |
| Gemini 4 multi-turn and prefix order | Every Gemini 4 request recomputes at least a trailing 2,050-token window at the standard input rate; the full previous turn caches only when the follow-up adds at least 2,050 tokens (output, thoughts, tool calls, tool results, and new user input). Fixed 4-part serialization order: (1) `thinking_level` + generic structured-output format instructions + built-in server tools → (2) `tools`/function declarations (**before** `system_instruction`) → (3) `system_instruction` → (4) history + injected JSON schema/grounding + latest user input. Preview (2026-12-03, Interactions API `v1beta`): `system_input` steps append mid-conversation instructions or `added_tools`/`removed_tools` on Gemini 4 (`carbon`, `neon`, `hydrogen`) without invalidating the prefix; `tool_search` with `defer_loading: true` sorts deferred tools alphabetically and appends retrieved schemas inline |
| TTL and durable storage | **Implicit**: per-project isolated, best-effort TTL up to 24 hours in RAM (Gemini 2.5+). Starting 2026-12-04, **Gemini 4 models** may store evicted prefixes in **encrypted durable storage (SSD) for up to 12 hours** from creation at **no extra storage fee** and the same 95% discount (works with `store=False` on the Interactions API; excluded for projects with an approved ZDR exception, which stay RAM-only). **Explicit (legacy Gemini 3/2.5 `generateContent`)**: defaults to 1 hour when unset; no documented min/max bound; only TTL/`expire_time` is mutable |
| Billing | **Implicit**: no write fee and no storage fee (95% off on Gemini 4, up to 90% off on Gemini 3 and 2.5; normal rates for uncached input and output). **Legacy explicit** (`generateContent` Gemini 3/2.5 only): reduced cached-input rate plus a prorated TTL storage fee |
| Upcoming change (2027-01-12) | Cache writes on all Gemini 4 models will cost 1.25× the service tier's base input rate, with a default 5-minute minimum TTL for the 95% read discount; a request can opt out of cache writes ahead of time with `cache_control` (Batch API excluded). Until then writes have no surcharge |
| Limits | Cached tokens count **1:1 toward TPM and context window**, and at the **discounted cached rate toward spend-based rate limits**. Minimum cacheable input varies by model and the maximum matches the model's maximum |
| Observation | `usage.total_cached_tokens` on the Interactions API; `usage_metadata.cached_content_token_count` (REST `usageMetadata.cachedContentTokenCount`) on `generateContent` |

The same pages document two hit-rate practices that shape authoring: place large or common content at the **beginning** of the prompt, and send requests that share a prefix **close together in time**.

> Reading note: as of 2026-12-10, the plain HTML paths (`aistudio.google.com/docs/caching`, `caching?generate-content=true`, `api-reference/generate-content`) serve JavaScript shells to plain HTTP `GET`, while the official `.md` endpoints linked above return HTTP 200 full Markdown.

---

## 4. Amazon Bedrock (a gateway in front of the same models)

Source: <https://docs.aws.amazon.com/bedrock/latest/userguide/prompt-caching.html> (checked 2026-12-10)

| Fact | Value |
|---|---|
| Modes | **Implicit** caching attempts reuse on its own and is best effort. **Explicit** caching marks prefix boundaries with model-specific cache controls |
| Minimum length | Minimums currently range from 512 to 4,096 tokens per cache checkpoint, depending on the model, and apply cumulatively to the entire prefix before each checkpoint. Cross-platform gotcha: **Claude Opus 4.7 has a 4,096-token minimum on Bedrock** (vs 2,048 on Anthropic's Claude API). Amazon Nova models cap prompt caching at **20K max tokens**. A checkpoint under the minimum does not fail the request; the prefix is simply not cached |
| Breakpoints | Up to 4 cache checkpoints or writes per request across Claude, OpenAI (GPT-5.6+/GPT-6+), Amazon Nova, and Amazon Ergo-1.0 |
| TTL | Model dependent: Claude supports 5 minutes or 1 hour; OpenAI GPT-5.6+/GPT-6+ supports **30 minutes only** (no 12-hour TTL on Bedrock); Amazon Nova supports 5 minutes only; **Amazon Ergo-1.0** supports 30 minutes (`system` and `tools`, 1,024-token min). TTL resets on each hit. Set `"ttl": "1h"` in `cachePoint` (Converse) or `cache_control` (InvokeModel for Claude); sending `ttl` to a 5-minute-only model can return a `ValidationException` |
| Billing | Cached reads bill at the model's cache-read rate, uncached input at the standard rate, and writes may bill above the standard input rate depending on the model |
| Observation | On Converse API: `cacheReadInputTokens`, `cacheWriteInputTokens`, and `cacheDetails` (TTL of written tokens), where `inputTokens` excludes cached and written tokens (total input is `inputTokens + cacheReadInputTokens + cacheWriteInputTokens`). On Responses API for OpenAI models (`bedrock-runtime`/`bedrock-mantle`): `usage.input_tokens_details.cached_tokens` and `cache_write_tokens`, where `input_tokens` **includes** cached and written tokens |
| Model coverage and rate limits | **Claude**: includes Fable 5.2 and Mythos 5.2 (explicit checkpoints; Bedrock documents automatic top-level `cache_control` for Haiku 4.5, Sonnet 4.6, Opus 4.7, Opus 4.8, Opus 5, Opus 5.5, Opus 5.6, Sonnet 5, Sonnet 5.5, Sonnet 5.6, and Haiku 5.5 — check the model card for others; roughly 20-content-block lookback). **OpenAI**: GPT-6.1 Sol, GPT-6 Astra/Sol/Luna, and GPT-5.6 Sol/Terra/Luna support implicit and explicit caching on Responses, Chat Completions, and InvokeModel (30m TTL, 1.25× write; Converse does not support explicit caching for OpenAI; GPT-5.5 and earlier add no write fee). **Amazon Nova**: implicit caching for text prompts (implicit reuse is not reported in cache usage fields and not billed as cache reads). **Amazon Ergo-1.0** (`amazon.ergo-1.0`): explicit, 1,024 min, 30m TTL, `system` and `tools`. Both Claude cache hits and OpenAI cached tokens on Bedrock do **not** count against the input-tokens-per-minute quota |

Bedrock's own page states the operating rule this repository's contract already relies on: keep static content at the beginning of the prompt and dynamic content at the end. It also states that a supported model does not guarantee a hit, so read the usage fields rather than inferring reuse.

---

## 5. Cross-provider summary

| Question | Anthropic | OpenAI | Google |
|---|---|---|---|
| Cache unit | Rendered prefix up to a breakpoint | Rendered prefix up to a breakpoint | Prefix for implicit caching; a referenced cache object for legacy explicit caching |
| Minimum length | 512–4,096 by model | 1,024 visible tokens on current models | 4,096 on Gemini 4 & 3; 2,048 on Gemini 2.5 |
| Write cost | 1.25× (5m), 2× (1h) | 1.25× (30m), 2.5× (12h) | None for implicit (Gemini 4 & Interactions); TTL storage fee for explicit only (Gemini 3/2.5 `generateContent`) |
| Read cost | 0.1×, with 0.025× (Fable/Mythos 5.1 & 5.2) and 0.05× (Opus/Sonnet 5.5 & 5.6) | 0.1×, with 0.05× on five models (GPT-6.3 Astra, GPT-6.2 Astra/Sol, GPT-6.1 Sol/Terra) | 0.05× (95% off) on Gemini 4; 0.1× (90%, or 80% Flex/Batch on 3.1 Pro Preview) on Gemini 3/2.5 |
| Default lifetime | 5 minutes, refreshed on use | 30 minutes on GPT-5.6 and later; earlier models that support both default to `24h` retention without Zero Data Retention and `in_memory` with it (`GPT-5.5` and `GPT-5.5 Pro`: `24h` only) | Implicit: best-effort up to 24h RAM (+ up to 12h encrypted SSD on Gemini 4); legacy explicit: 1h default |
| Breakpoint control | Up to 4, automatic or explicit | Up to 4 writes, implicit or explicit on GPT-5.6+ | Automatic prefix matching (implicit); explicit cache object on Gemini 3/2.5 `generateContent` only |
| Pre-warm | `max_tokens: 0` | `prewarm: true` | None for implicit (priming does not guarantee retention); create cache object for legacy explicit |

A cache write is not free on Anthropic or OpenAI: on current models, writing a prefix once and reading it once costs more than processing it once uncached (1.25× + 0.1× at the default TTL on both), so reuse pays off from the second read onward, which is why the contract asks for measurement instead of assumption. Google's implicit caching on Gemini 4 and the Interactions API has **no write multiplier and no storage fee**; TTL storage fees apply only to legacy explicit caches on Gemini 3 and 2.5 (`generateContent`).

---

## 6. How to use this file

- A number here justifies a rule in [`../CACHE.md`](../CACHE.md); it is not a claim about every runtime or gateway in front of a provider. A proxy can disable, shrink, or re-key a cache.
- When a vendor changes a threshold or price, update the row and its checked date. Do not restate the number in the contract.
- If you cannot re-verify a row, leave the old date in place rather than refreshing it. A stale date is honest; a refreshed date on unread material is not.

## Related documents

- [`../CACHE.md`](../CACHE.md)
- [`../../sourcing/reliable-search.md`](../../sourcing/reliable-search.md)
