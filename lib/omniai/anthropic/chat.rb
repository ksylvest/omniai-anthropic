# frozen_string_literal: true

module OmniAI
  module Anthropic
    # An Anthropic chat implementation.
    #
    # Usage:
    #
    #   completion = OmniAI::Anthropic::Chat.process!(client: client) do |prompt|
    #     prompt.system('You are an expert in the field of AI.')
    #     prompt.user('What are the biggest risks of AI?')
    #   end
    #   completion.text # '...'
    class Chat < OmniAI::Chat
      module Model
        CLAUDE_INSTANT_1_0 = "claude-instant-1.2"
        CLAUDE_2_0 = "claude-2.0"
        CLAUDE_2_1 = "claude-2.1"

        CLAUDE_3_HAIKU_20240307 = "claude-3-haiku-20240307"
        CLAUDE_3_5_HAIKU_20241022 = "claude-3-5-haiku-20241022"
        CLAUDE_HAIKU_4_5_20251001 = "claude-haiku-4-5-20251001"
        CLAUDE_3_OPUS_20240229 = "claude-3-opus-20240229"
        CLAUDE_3_SONNET_20240229 = "claude-3-sonnet-20240229"
        CLAUDE_3_SONNET_20240307 = "claude-3-sonnet-20240307"
        CLAUDE_3_5_SONNET_20240620 = "claude-3-5-sonnet-20240620"
        CLAUDE_3_5_SONNET_20241022 = "claude-3-5-sonnet-20241022"
        CLAUDE_3_7_SONNET_20250219 = "claude-3-7-sonnet-20250219"

        CLAUDE_3_5_HAIKU_LATEST = "claude-3-5-haiku-latest"
        CLAUDE_3_OPUS_LATEST = "claude-3-opus-latest"
        CLAUDE_3_5_SONNET_LATEST = "claude-3-5-sonnet-latest"
        CLAUDE_3_7_SONNET_LATEST = "claude-3-7-sonnet-latest"

        CLAUDE_OPUS_4_20250514 = "claude-opus-4-20250514"
        CLAUDE_OPUS_4_1_20250805 = "claude-opus-4-1-20250805"
        CLAUDE_OPUS_4_5_20251101 = "claude-opus-4-5-20251101"
        CLAUDE_OPUS_4_6_20260217 = "claude-opus-4-6-20260217"
        CLAUDE_SONNET_4_20250514 = "claude-sonnet-4-20250514"
        CLAUDE_SONNET_4_5_20250929 = "claude-sonnet-4-5-20250929"
        CLAUDE_SONNET_4_6_20260217 = "claude-sonnet-4-6-20260217"

        CLAUDE_HAIKU_4_5 = "claude-haiku-4-5"
        CLAUDE_HAIKU_5_5 = "claude-haiku-5-5"
        CLAUDE_OPUS_4_0 = "claude-opus-4-0"
        CLAUDE_OPUS_4_1 = "claude-opus-4-1"
        CLAUDE_OPUS_4_5 = "claude-opus-4-5"
        CLAUDE_OPUS_4_6 = "claude-opus-4-6"
        CLAUDE_OPUS_4_7 = "claude-opus-4-7"
        CLAUDE_OPUS_4_8 = "claude-opus-4-8"
        CLAUDE_OPUS_5 = "claude-opus-5"
        CLAUDE_OPUS_5_5 = "claude-opus-5-5"
        CLAUDE_OPUS_5_6 = "claude-opus-5-6"
        CLAUDE_SONNET_4_0 = "claude-sonnet-4-0"
        CLAUDE_SONNET_4_5 = "claude-sonnet-4-5"
        CLAUDE_SONNET_4_6 = "claude-sonnet-4-6"
        CLAUDE_SONNET_5 = "claude-sonnet-5"
        CLAUDE_SONNET_5_5 = "claude-sonnet-5-5"
        CLAUDE_SONNET_5_6 = "claude-sonnet-5-6"
        CLAUDE_FABLE_5 = "claude-fable-5"
        CLAUDE_FABLE_5_1 = "claude-fable-5-1"
        CLAUDE_FABLE_5_2 = "claude-fable-5-2"

        CLAUDE_HAIKU = CLAUDE_HAIKU_4_5
        CLAUDE_OPUS = CLAUDE_OPUS_5_5
        CLAUDE_SONNET = CLAUDE_SONNET_5_6
      end

      DEFAULT_MODEL = Model::CLAUDE_SONNET

      # Models that reject `temperature` with a 400 ("`temperature` is deprecated for this model"), even with
      # thinking omitted. Every entry below was verified live against the API (Opus 5.6 and Sonnet 5.6 on 2026-12-21,
      # Opus 4.8 and Fable 5.1/5.2 on 2026-11-12, Haiku 5.5 on 2026-10-07, Sonnet 5.5 on 2026-09-28, the rest on
      # 2026-09-26).
      #
      # Models absent from this list pass `temperature` through unchanged. That is deliberate: an unlisted
      # model that rejects it surfaces a loud API error the caller can act on, whereas over-applying the guard
      # would silently discard a caller's temperature.
      TEMPERATURE_UNSUPPORTED_MODELS = [
        Model::CLAUDE_OPUS_4_7,
        Model::CLAUDE_OPUS_4_8,
        Model::CLAUDE_OPUS_5,
        Model::CLAUDE_OPUS_5_5,
        Model::CLAUDE_OPUS_5_6,
        Model::CLAUDE_SONNET_5,
        Model::CLAUDE_SONNET_5_5,
        Model::CLAUDE_SONNET_5_6,
        Model::CLAUDE_HAIKU_5_5,
        Model::CLAUDE_FABLE_5_1,
        Model::CLAUDE_FABLE_5_2,
      ].freeze

      # @return [Context]
      CONTEXT = Context.build do |context|
        context.serializers[:tool] = ToolSerializer.method(:serialize)

        context.serializers[:file] = FileSerializer.method(:serialize)
        context.serializers[:url] = URLSerializer.method(:serialize)

        context.serializers[:choice] = ChoiceSerializer.method(:serialize)
        context.deserializers[:choice] = ChoiceSerializer.method(:deserialize)

        context.serializers[:tool_call] = ToolCallSerializer.method(:serialize)
        context.deserializers[:tool_call] = ToolCallSerializer.method(:deserialize)

        context.serializers[:tool_call_result] = ToolCallResultSerializer.method(:serialize)
        context.deserializers[:tool_call_result] = ToolCallResultSerializer.method(:deserialize)

        context.serializers[:function] = FunctionSerializer.method(:serialize)
        context.deserializers[:function] = FunctionSerializer.method(:deserialize)

        context.serializers[:message] = MessageSerializer.method(:serialize)
        context.deserializers[:message] = MessageSerializer.method(:deserialize)

        context.deserializers[:content] = ContentSerializer.method(:deserialize)
        context.deserializers[:response] = ResponseSerializer.method(:deserialize)

        context.serializers[:thinking] = ThinkingSerializer.method(:serialize)
        context.deserializers[:thinking] = ThinkingSerializer.method(:deserialize)

        context.deserializers[:usage] = UsageSerializer.method(:deserialize)
      end

      # @return [Hash]
      #
      # NOTE: Anthropic requires temperature=1 (default) when thinking is enabled,
      # so temperature is omitted from the payload when thinking_config is present
      # or the model is in TEMPERATURE_UNSUPPORTED_MODELS.
      def payload
        OmniAI::Anthropic.config.chat_options
          .merge({
            model: @model,
            messages:,
            system:,
            stream: stream? || nil,
            temperature: thinking_config || TEMPERATURE_UNSUPPORTED_MODELS.include?(@model) ? nil : @temperature,
            tools: tools_payload,
            thinking: thinking_config,
          })
          .merge({ max_tokens:, output_config: }.compact)
          .compact
      end

      # Resolved max_tokens. Precedence: thinking floor (when budget set) > per-call kwarg.
      # Returns nil when neither is set, so the config default flows through unchanged.
      def max_tokens
        thinking_max_tokens || @options[:max_tokens]
      end

      # Translates unified thinking option to Anthropic's native format.
      # Example: `thinking: { budget_tokens: 10000 }` becomes `{ type: "enabled", budget_tokens: 10000 }`
      # Example: `thinking: { effort: nil }` becomes `{ type: "adaptive" }` (Claude decides)
      # Example: `thinking: { effort: "medium" }` becomes `{ type: "adaptive" }` + output_config
      # Example: `thinking: { effort: "medium", display: "summarized" }` forwards display onto the adaptive object.
      #
      # NOTE: `display` is strictly opt-in pass-through. When omitted, no `display` key is sent and the
      # model's own default applies (e.g. "omitted" on Sonnet 5 / Opus 4.7+, "summarized" on Sonnet 4.6).
      # @return [Hash, nil]
      def thinking_config
        return @thinking_config if defined?(@thinking_config)

        thinking = @options[:thinking]

        @thinking_config = case thinking
                           when true then { type: "enabled", budget_tokens: 10_000 }
                           when Hash
                             if thinking.key?(:effort)
                               { type: "adaptive" }.merge(thinking.slice(:display))
                             else
                               { type: "enabled" }.merge(thinking)
                             end
                           end
      end

      # Adaptive thinking can consume any portion of max_tokens before emitting output.
      # Without a floor, callers using adaptive with the legacy default (4096) silently
      # get empty responses. This constant guarantees enough headroom for thinking + output.
      ADAPTIVE_THINKING_MIN_TOKENS = 32_768

      # Returns max_tokens ensuring enough headroom when thinking is in play.
      # Enabled-mode path preserves the existing [base, budget+8000].max floor.
      # Adaptive-mode path applies ADAPTIVE_THINKING_MIN_TOKENS as a safety floor.
      # @return [Integer, nil]
      def thinking_max_tokens
        return unless thinking_config

        case thinking_config[:type]
        when "adaptive"
          [@options[:max_tokens] || ADAPTIVE_THINKING_MIN_TOKENS, ADAPTIVE_THINKING_MIN_TOKENS].max
        when "enabled"
          budget = thinking_config[:budget_tokens]
          return unless budget

          base = @options[:max_tokens] || OmniAI::Anthropic.config.chat_options[:max_tokens] || 0
          [base, budget + 8_000].max
        end
      end

      # When caching, the last block of the last message is marked so each tool-loop round reads the history the
      # previous round wrote. `cache: :system` skips this for single-shot prompts whose message is never reused.
      #
      # @return [Array<Hash>]
      def messages
        messages = @prompt.messages.reject(&:system?).map { |message| message.serialize(context:) }
        return messages unless cache_control && @options[:cache] != :system && messages.any?

        *history, last = messages
        history + [last.merge(content: with_cache_control(last[:content]))]
      end

      # When caching, a single marked text block. Tools render before system, so this breakpoint covers both.
      #
      # @return [String, Array<Hash>, nil]
      def system
        parts = @prompt.messages.filter(&:system?).filter(&:text?).map(&:text)
        parts << formatting if formatting?
        return if parts.empty?

        text = parts.join("\n\n")
        cache_control ? [{ type: "text", text:, cache_control: }] : text
      end

      # Translates the opt-in `cache` option to Anthropic's `cache_control`.
      # Example: `cache: true` becomes `{ type: "ephemeral" }` (5-minute TTL)
      # Example: `cache: :system` becomes `{ type: "ephemeral" }` on the system prompt (or last tool) only
      # Example: `cache: { ttl: "1h" }` becomes `{ type: "ephemeral", ttl: "1h" }`
      #
      # @return [Hash, nil]
      def cache_control
        case @options[:cache]
        when true, :system then { type: "ephemeral" }
        when Hash then { type: "ephemeral" }.merge(@options[:cache])
        end
      end

      # @return [String]
      def path
        "/#{Client::VERSION}/messages"
      end

    protected

      # @return [Context]
      def context
        CONTEXT
      end

      # @return [Array<Message>]
      def build_tool_call_messages(tool_call_list)
        content = tool_call_list.map do |tool_call|
          ToolCallResult.new(tool_call_id: tool_call.id, content: execute_tool_call(tool_call))
        end

        [Message.new(role: OmniAI::Chat::Role::USER, content:)]
      end

    private

      # @return [Boolean]
      def formatting?
        !@format.nil?
      end

      # @return [String, nil]
      def formatting
        case @format
        when OmniAI::Schema::Format then @format.prompt
        when :text then "You must respond with TEXT."
        when :json then "You must respond with JSON."
        end
      end

      # When caching without a system prompt, the last tool carries the breakpoint instead.
      #
      # @return [Array<Hash>, nil]
      def tools_payload
        return unless @tools&.any?

        tools = @tools.map { |tool| tool.serialize(context:) }
        cache_control && system.nil? ? with_cache_control(tools) : tools
      end

      # Relies on `MessageSerializer` normalizing every content part into a block Hash; a bare String would raise.
      #
      # @param blocks [Array<Hash>]
      # @return [Array<Hash>]
      def with_cache_control(blocks)
        return blocks if blocks.empty?

        *head, last = blocks
        head + [last.merge(cache_control:)]
      end

      # @return [Boolean]
      def adaptive_thinking?
        thinking_config&.dig(:type) == "adaptive"
      end

      # @return [Hash, nil]
      def output_config
        return unless adaptive_thinking?

        effort = @options.dig(:thinking, :effort)
        { effort: } if effort
      end
    end
  end
end
