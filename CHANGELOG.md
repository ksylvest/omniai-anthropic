# Changelog

## 3.15.0

### Changed

- The generic `CLAUDE_SONNET` alias now points to `CLAUDE_SONNET_5_6` (was `CLAUDE_SONNET_5`). `DEFAULT_MODEL` follows `CLAUDE_SONNET`, so **the default model is now `claude-sonnet-5-6`** for every call without `model:`. `CLAUDE_OPUS` stays on `CLAUDE_OPUS_5_5`. Pin `CLAUDE_SONNET_5` to keep the previous model.

  Per Anthropic's [migration guide](https://platform.claude.com/docs/en/models/sonnet-5-6/migration-guide), coming from Sonnet 5:

  - The default effort is `medium` (was `high`). Pass `thinking: { effort: "high" }` to keep the previous level.
  - When thinking blocks are sent back, changing the system prompt, the tools or any earlier message returns a 400. Keep conversations append-only.
  - `thinking: true`, `thinking: { budget_tokens: }` and `thinking: { type: "disabled" }` return a 400.
  - It thinks even when `thinking` is omitted, so the default `max_tokens` (4,096) covers thinking and answer and can return no text. Pass `thinking: { effort: }` (applies the 32,768 floor) or a larger `max_tokens`.
  - Every computer tool version before `computer_toolset_20260801` returns a 400, including the `computer_20241022` that `OmniAI::Anthropic::Computer` sends.

## 3.14.0

### Added

- `Chat::Model::CLAUDE_OPUS_5_6` (`"claude-opus-5-6"`) and `CLAUDE_SONNET_5_6` (`"claude-sonnet-5-6"`).

  Both reject any `temperature` with a 400 (verified live 2026-12-21), so it is now omitted for them (`TEMPERATURE_UNSUPPORTED_MODELS`). Opt-in only: `CLAUDE_OPUS`, `CLAUDE_SONNET`, `CLAUDE_HAIKU` and the default model are unchanged.

  Sonnet 5.6 completions were verified live, plain and with `thinking: { effort: "low" }`. Opus 5.6 completions were not: it requires 30-day data retention on the organization, and requests without it return a 400.

  Per the [Opus 5.6](https://platform.claude.com/docs/en/models/opus-5-6/migration-guide) and [Sonnet 5.6](https://platform.claude.com/docs/en/models/sonnet-5-6/migration-guide) migration guides, both always think: `thinking: true`, `thinking: { budget_tokens: }` and `{ type: "disabled" }` return a 400, and the default effort is `medium`.

  Because both think even when `thinking` is omitted, the default `max_tokens` (4,096) covers thinking and answer and can return no text. Pass `thinking: { effort: }` (applies the 32,768 floor) or a larger `max_tokens`.

## 3.13.0

### Added

- `Chat::Model::CLAUDE_FABLE_5_2` (`"claude-fable-5-2"`), `CLAUDE_FABLE_5_1` (`"claude-fable-5-1"`) and `CLAUDE_OPUS_4_8` (`"claude-opus-4-8"`).

  All three reject any `temperature` with a 400 (verified live 2026-11-12), so it is now omitted for them (`TEMPERATURE_UNSUPPORTED_MODELS`). Opt-in only: `CLAUDE_OPUS`, `CLAUDE_SONNET`, `CLAUDE_HAIKU` and the default model are unchanged.

  Fable 5.1/5.2 completions were not verified end to end: Fable requires 30-day data retention on the organization, and requests without it return a 400. Per Anthropic's [Fable 5.2 migration guide](https://platform.claude.com/docs/en/models/fable-5-2/migration-guide), Fable always thinks, `thinking: true`, `thinking: { budget_tokens: }` and `{ type: "disabled" }` return a 400, and `temperature`, `top_p` and `top_k` must be omitted.

  Because Fable thinks even when `thinking` is omitted, the default `max_tokens` (4,096) covers thinking and answer and can return no text. Pass `thinking: { effort: }` (applies the 32,768 floor) or a larger `max_tokens`.

## 3.12.0

### Added

- `cache: :system` marks only the system prompt (or the last tool, when there is no system prompt) and leaves the last message unmarked. For single-shot prompts with a shared system prompt and a unique message, this avoids writing each message to the cache at 1.25x with nothing reading it back. `cache: true` is unchanged.

## 3.11.0

### Added

- `OmniAI::Anthropic::Chat::Model::CLAUDE_HAIKU_5_5` (`"claude-haiku-5-5"`).

  Opt-in only: the generic `CLAUDE_HAIKU` alias stays on `CLAUDE_HAIKU_4_5`. Haiku 5.5 rejects `thinking: true` and `thinking: { budget_tokens: }` (adaptive thinking only, on by default) and any non-default `temperature`, which is now omitted (`TEMPERATURE_UNSUPPORTED_MODELS`). Effort runs `low` through `max` with a `medium` default; output is capped at 128,000 tokens.

## 3.10.0

### Added

- A tool that returns an `OmniAI::Chat::File` (e.g. a PNG of a page) now sends it to the model as an image / document block in the `tool_result` content instead of JSON-encoding the object. All other tool results are unchanged.

  ```ruby
  tool = OmniAI::Tool.new(->(page:) { OmniAI::Chat::File.new("page-#{page}.png", "image/png") }, name: "view_page", ...)
  ```

  Build the file from a path, not an open IO: history is re-serialized each round of the tool loop and an IO is read only once, so later rounds send an empty image.

## 3.9.0

### Added

- `OmniAI::Anthropic::Chat::Model::CLAUDE_SONNET_5_5` (`"claude-sonnet-5-5"`).

  Opt-in only: the generic `CLAUDE_SONNET` alias and `DEFAULT_MODEL` stay on `CLAUDE_SONNET_5`. Sonnet 5.5 rejects `thinking: true` and `thinking: { budget_tokens: }` (as Sonnet 5 already does) and any non-default `temperature`, which is now omitted (`TEMPERATURE_UNSUPPORTED_MODELS`). Effort levels are recalibrated from Sonnet 5; the default remains `high`.

## 3.8.1

### Fixed

- `temperature` is no longer sent to models that reject it (`TEMPERATURE_UNSUPPORTED_MODELS`: Opus 4.7, Opus 5, Opus 5.5, Sonnet 5). With `thinking:` omitted it was sent and every call returned a 400 ("`temperature` is deprecated for this model"). Other models pass it through unchanged.

## 3.8.0

### Added

- `OmniAI::Anthropic::Chat::Model::CLAUDE_OPUS_5_5` (`"claude-opus-5-5"`).

### Changed

- The generic `CLAUDE_OPUS` alias now points to `CLAUDE_OPUS_5_5` (was `CLAUDE_OPUS_5`). `DEFAULT_MODEL` is unchanged (`claude-sonnet-5`). Pin `CLAUDE_OPUS_5` to keep the previous model.

  Opus 5.5 defaults to `medium` effort (Opus 5: `high`); pass `thinking: { effort: "high" }` to keep the previous depth. It also rejects `thinking: true` and `thinking: { budget_tokens: }` (as Opus 5 already does) and `temperature`.

## 3.7.0

### Added

- Opt-in prompt caching via `cache: true` (5-minute TTL) or `cache: { ttl: "1h" }`. Marks the system prompt (or the last tool, when there is no system prompt) and the last block of the last message with `cache_control`. Off by default; with it off the payload is unchanged.

### Changed

- `OmniAI::Chat::Usage#input_tokens` now includes `cache_creation_input_tokens` and `cache_read_input_tokens`, so it reports the whole prompt as for other providers. Anthropic's own `input_tokens` excludes cached tokens. Without caching both are zero and the value is unchanged. The cache breakdown remains on `response.data["usage"]`.

  **If you price from `input_tokens`, you will bill cached tokens at the full input rate and measure zero improvement from caching.** Price cache reads and writes from `cache_read_input_tokens` and `cache_creation_input_tokens` (per TTL: `cache_creation.ephemeral_5m_input_tokens` / `ephemeral_1h_input_tokens`) and subtract them from `input_tokens`.

## 3.6.0

### Added

- `OmniAI::Chat::Usage#thinking_tokens` is now populated from `usage.output_tokens_details.thinking_tokens` via a new `:usage` deserializer registered on the Anthropic context. Reasoning spend was previously unreadable through this gem. Requires omniai >= 3.8.

  Anthropic already counts reasoning inside `output_tokens`, so this reports the breakdown without changing the output total. `thinking_tokens` is a subset, not an addition — adding it to `output_tokens` double counts.

### Fixed

- Streamed responses now carry `usage.output_tokens_details` through to the assembled payload, surfacing as `OmniAI::Chat::Usage#thinking_tokens`. The stream merged only `input_tokens` and `output_tokens` out of each `message_delta`, and Anthropic sends the reasoning breakdown only on the final one, so it was dropped on every streamed response — leaving streamed responses reporting no reasoning while non-streamed ones reported it. Requires omniai >= 3.8.

  Anthropic already counts reasoning inside `output_tokens`, so this adds the breakdown without changing the output total. Do not add `thinking_tokens` to `output_tokens` yourself — it is a subset, not an addition.

## 3.5.0

### Added

- `OmniAI::Anthropic::Chat::Model::CLAUDE_OPUS_5` (`"claude-opus-5"`).
- `OmniAI::Anthropic::Chat::Model::CLAUDE_FABLE_5` (`"claude-fable-5"`).

### Changed

- The generic `CLAUDE_OPUS` alias now points to `CLAUDE_OPUS_5` (was `CLAUDE_OPUS_4_7`). `DEFAULT_MODEL` follows `CLAUDE_SONNET`, not `CLAUDE_OPUS`, so the provider default is unchanged (`claude-sonnet-5`); this only affects callers passing `Model::CLAUDE_OPUS` explicitly. Pin `CLAUDE_OPUS_4_7` to keep the previous model.

## 3.4.1

### Fixed

- `thinking: { effort:, display: }` now forwards `display` onto the adaptive thinking object (`{ type: "adaptive", display: ... }`). Previously the adaptive branch returned a bare `{ type: "adaptive" }` and silently dropped `:display`, so callers could not opt into summarized thinking on models that default `display` to `"omitted"` (Sonnet 5, Opus 4.7+). `display` remains strictly opt-in: when omitted, no `display` key is sent and the model's own default applies.

  Known limitation: `:display` is only honored on the adaptive branch (reached by passing the `:effort` key). Passing `display` without `effort` falls through to enabled mode and is out of scope for this fix.

## 3.4.0

### Added

- `OmniAI::Anthropic::Chat::Model::CLAUDE_SONNET_5` (`"claude-sonnet-5"`).

### Changed

- The generic `CLAUDE_SONNET` alias now points to `CLAUDE_SONNET_5` (was `CLAUDE_SONNET_4_6`). Since `DEFAULT_MODEL` follows `CLAUDE_SONNET`, the provider default is now `claude-sonnet-5`. Pin `CLAUDE_SONNET_4_6` explicitly to keep the previous model.

## 3.3.0

### Added

- `OmniAI::Chat::Response#finish_reason` (and the per-choice `finish_reason`) are now populated from the Anthropic `stop_reason` as a normalized `OmniAI::Chat::FinishReason`: `end_turn`/`stop_sequence` → `:stop`, `max_tokens` → `:length`, `tool_use` → `:tool_call`, `refusal` → `:filter` (`pause_turn` and any unrecognized value → `:other`). The verbatim `stop_reason` is preserved as `finish_reason.value`. Works for both non-streaming and streaming responses. Requires omniai >= 3.7.

## 3.2.1

### Fixed

- Per-call `max_tokens:` kwarg now flows through to the Anthropic payload on the adaptive thinking path. Previously the kwarg was silently dropped because `payload` only consulted `thinking_max_tokens`, which returned nil for adaptive mode.
- Adaptive thinking calls with no explicit `max_tokens:` now enforce a safe floor (32_768 tokens) to prevent empty responses caused by extended thinking consuming the entire output budget.
