# frozen_string_literal: true

RSpec.describe OmniAI::Anthropic::Chat do
  let(:client) { OmniAI::Anthropic::Client.new }

  describe "#completion" do
    subject(:completion) { described_class.process!(prompt, client:, model:) }

    let(:model) { OmniAI::Anthropic::Chat::Model::CLAUDE_HAIKU }

    context "with a string prompt" do
      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              {
                role: "user",
                content: [
                  {
                    type: "text",
                    text: "Tell me a joke!",
                  },
                ],
              },
            ],
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            stop_reason: "end_turn",
            content: [
              {
                type: "text",
                text: "Two elephants fall off a cliff. Boom! Boom!",
              },
            ],
            usage: {
              input_tokens: 32,
              output_tokens: 64,
            },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
      it { expect(completion.finish_reason.reason).to eq(:stop) }
    end

    context "with an array prompt" do
      let(:prompt) do
        OmniAI::Chat::Prompt.build do |prompt|
          prompt.system("You are a helpful assistant.")
          prompt.user("What is the capital of Canada?")
        end
      end

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            system: "You are a helpful assistant.",
            messages: [
              {
                role: "user",
                content: [
                  {
                    type: "text",
                    text: "What is the capital of Canada?",
                  },
                ],
              },
            ],
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [
              {
                type: "text",
                text: "The capital of Canada is Ottawa.",
              },
            ],
            usage: {
              input_tokens: 32,
              output_tokens: 64,
            },
          })
      end

      it { expect(completion.text).to eql("The capital of Canada is Ottawa.") }
    end

    context "with a temperature" do
      subject(:completion) { described_class.process!(prompt, client:, model:, temperature:) }

      let(:prompt) { "Pick a number between 1 and 5." }
      let(:temperature) { 2.0 }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              {
                role: "user",
                content: [
                  {
                    type: "text",
                    text: "Pick a number between 1 and 5.",
                  },
                ],
              },
            ],
            model:,
            temperature:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [
              {
                type: "text",
                text: "3",
              },
            ],
            usage: {
              input_tokens: 32,
              output_tokens: 64,
            },
          })
      end

      it { expect(completion.text).to eql("3") }
    end

    context "when formatting with a schema" do
      subject(:completion) { described_class.process!(prompt, client:, model:, format:) }

      let(:format) do
        OmniAI::Schema.format(name: "Contact", schema: OmniAI::Schema.object(
          properties: {
            name: OmniAI::Schema.string,
          },
          required: %i[name]
        ))
      end

      let(:prompt) do
        OmniAI::Chat::Prompt.build do |prompt|
          prompt.user("What is the name of the dummer for the Beatles?")
        end
      end

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            system: anything,
            messages: [
              {
                role: "user",
                content: [
                  {
                    type: "text",
                    text: "What is the name of the dummer for the Beatles?",
                  },
                ],
              },
            ],
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [
              {
                type: "text",
                text: '{ "name": "Ringo" }',
              },
            ],
            usage: {
              input_tokens: 32,
              output_tokens: 64,
            },
          })
      end

      it { expect(completion.text).to eql('{ "name": "Ringo" }') }
    end

    context "when streaming" do
      subject(:completion) { described_class.process!(prompt, client:, model:, stream:) }

      let(:prompt) { "Tell me a story." }
      let(:stream) { proc { |chunk| chunks << chunk } }
      let(:chunks) { [] }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              {
                role: "user",
                content: [
                  {
                    type: "text",
                    text: "Tell me a story.",
                  },
                ],
              },
            ],
            model:,
            stream: !stream.nil?,
          }))
          .to_return(body: <<~STREAM)
            event: message_start
            data: #{JSON.generate(type: 'message_start', message: { id: 'fake_id', model:, role: 'assistant', content: [] })}

            event: content_block_start
            data: #{JSON.generate(type: 'content_block_start', index: 0, content_block: { type: 'text', text: '' })}

            event: content_block_delta
            data: #{JSON.generate(type: 'content_block_delta', index: 0, delta: { type: 'text_delta', text: 'Hello' })}

            event: content_block_delta
            data: #{JSON.generate(type: 'content_block_delta', index: 0, delta: { type: 'text_delta', text: ' ' })}

            event: content_block_delta
            data: #{JSON.generate(type: 'content_block_delta', index: 0, delta: { type: 'text_delta', text: 'World' })}

            event: content_block_stop
            data: #{JSON.generate(type: 'content_block_stop', index: 0)}

            event: message_delta
            data: #{JSON.generate(type: 'message_delta', delta: { stop_reason: 'end_turn', stop_sequence: nil }, usage: { output_tokens: 15 })}

            event: message_stop
            data: #{JSON.generate(type: 'message_stop')}
          STREAM
      end

      it { expect(completion.text).to eql("Hello World") }
      it { expect(completion.finish_reason.reason).to eq(:stop) }
    end

    context "when using files / URLs" do
      let(:io) { Tempfile.new }

      let(:prompt) do
        OmniAI::Chat::Prompt.build do |prompt|
          prompt.user do |message|
            message.text("What are these photos of?")
            message.url("https://localhost/cat.jpg", "image/jpeg")
            message.url("https://localhost/dog.jpg", "image/jpeg")
            message.file(io, "image/jpeg")
          end
        end
      end

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              {
                role: "user",
                content: [
                  { type: "text", text: "What are these photos of?" },
                  { type: "image", source: { type: "url", url: "https://localhost/cat.jpg" } },
                  { type: "image", source: { type: "url", url: "https://localhost/dog.jpg" } },
                  { type: "image", source: { type: "base64", media_type: "image/jpeg", data: "" } },
                ],
              },
            ],
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [
              {
                type: "text",
                text: "They are a photo of a cat and a photo of a dog.",
              },
            ],
          })
      end

      it { expect(completion.text).to eql("They are a photo of a cat and a photo of a dog.") }
    end

    context "with thinking: true option" do
      subject(:completion) { described_class.process!(prompt, client:, model:, thinking: true) }

      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "Tell me a joke!" }] },
            ],
            model:,
            thinking: { type: "enabled", budget_tokens: 10_000 },
            max_tokens: 18_000,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
    end

    context "with thinking: { budget_tokens: 5_000 } option" do
      subject(:completion) { described_class.process!(prompt, client:, model:, thinking: { budget_tokens: 5_000 }) }

      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "Tell me a joke!" }] },
            ],
            model:,
            thinking: { type: "enabled", budget_tokens: 5_000 },
            max_tokens: 13_000,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
    end

    context "with thinking enabled and custom max_tokens" do
      subject(:completion) do
        described_class.process!(prompt, client:, model:, thinking: { budget_tokens: 5_000 }, max_tokens: 50_000)
      end

      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "Tell me a joke!" }] },
            ],
            model:,
            thinking: { type: "enabled", budget_tokens: 5_000 },
            max_tokens: 50_000,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
    end

    context 'with thinking: { effort: "medium" } option' do
      subject(:completion) { described_class.process!(prompt, client:, model:, thinking: { effort: "medium" }) }

      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "Tell me a joke!" }] },
            ],
            model:,
            thinking: { type: "adaptive" },
            max_tokens: 32_768,
            output_config: { effort: "medium" },
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
    end

    context 'with thinking: { effort: "medium", display: "summarized" } option' do
      subject(:completion) do
        described_class.process!(prompt, client:, model:, thinking: { effort: "medium", display: "summarized" })
      end

      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "Tell me a joke!" }] },
            ],
            model:,
            thinking: { type: "adaptive", display: "summarized" },
            max_tokens: 32_768,
            output_config: { effort: "medium" },
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
    end

    context 'with thinking: { effort: "low" } option' do
      subject(:completion) { described_class.process!(prompt, client:, model:, thinking: { effort: "low" }) }

      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "Tell me a joke!" }] },
            ],
            model:,
            thinking: { type: "adaptive" },
            max_tokens: 32_768,
            output_config: { effort: "low" },
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Why did the chicken cross the road?" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Why did the chicken cross the road?") }
    end

    context "with thinking: { effort: nil } option (adaptive, Claude decides)" do
      subject(:completion) { described_class.process!(prompt, client:, model:, thinking: { effort: nil }) }

      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "Tell me a joke!" }] },
            ],
            model:,
            thinking: { type: "adaptive" },
            max_tokens: 32_768,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
    end

    context "with adaptive thinking and per-call max_tokens kwarg above floor" do
      subject(:completion) do
        described_class.process!(prompt, client:, model:, thinking: { effort: "medium" }, max_tokens: 64_000)
      end

      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "Tell me a joke!" }] },
            ],
            model:,
            thinking: { type: "adaptive" },
            max_tokens: 64_000,
            output_config: { effort: "medium" },
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
    end

    context "with enabled thinking, kwarg below budget+8000 floor" do
      subject(:completion) do
        described_class.process!(prompt, client:, model:, thinking: { budget_tokens: 20_000 }, max_tokens: 16_384)
      end

      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "Tell me a joke!" }] },
            ],
            model:,
            thinking: { type: "enabled", budget_tokens: 20_000 },
            max_tokens: 28_000,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
    end

    context "with enabled thinking, kwarg above budget+8000 floor" do
      subject(:completion) do
        described_class.process!(prompt, client:, model:, thinking: { budget_tokens: 10_000 }, max_tokens: 50_000)
      end

      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "Tell me a joke!" }] },
            ],
            model:,
            thinking: { type: "enabled", budget_tokens: 10_000 },
            max_tokens: 50_000,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
    end

    context "with no max_tokens and no thinking — applies config default" do
      subject(:completion) { described_class.process!(prompt, client:, model:) }

      let(:prompt) { "Tell me a joke!" }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: hash_including(max_tokens: 4096))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
    end

    context "with cache: true and a system prompt" do
      subject(:completion) { described_class.process!(prompt, client:, model:, cache: true) }

      let(:prompt) do
        OmniAI::Chat::Prompt.new.tap do |prompt|
          prompt.system("You are a comedian.")
          prompt.user("Tell me a joke!")
        end
      end

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              {
                role: "user",
                content: [{ type: "text", text: "Tell me a joke!", cache_control: { type: "ephemeral" } }],
              },
            ],
            system: [{ type: "text", text: "You are a comedian.", cache_control: { type: "ephemeral" } }],
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it { expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!") }
    end

    context 'with cache: { ttl: "1h" }, tools and no system prompt' do
      subject(:completion) { described_class.process!(prompt, client:, model:, tools: [tool], cache: { ttl: "1h" }) }

      let(:prompt) { "Tell me a joke!" }
      let(:cache_control) { { type: "ephemeral", ttl: "1h" } }

      let(:tool) do
        OmniAI::Tool.new(
          ->(location:) { "Sunny in #{location}" },
          name: "weather",
          description: "Finds the current weather",
          parameters: OmniAI::Schema.object(properties: { location: OmniAI::Schema.string }, required: ["location"])
        )
      end

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "Tell me a joke!", cache_control: }] },
            ],
            tools: [
              {
                name: "weather",
                description: "Finds the current weather",
                input_schema: {
                  type: "object",
                  properties: { location: { type: "string" } },
                  required: ["location"],
                  additionalProperties: false,
                },
                cache_control:,
              },
            ],
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it "marks the last tool, since no system prompt follows it" do
        expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!")
      end
    end

    context "with cache: :system and a system prompt" do
      subject(:completion) { described_class.process!(prompt, client:, model:, cache: :system) }

      let(:prompt) do
        OmniAI::Chat::Prompt.new.tap do |prompt|
          prompt.system("You are a comedian.")
          prompt.user("Tell me a joke!")
        end
      end

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [{ role: "user", content: [{ type: "text", text: "Tell me a joke!" }] }],
            system: [{ type: "text", text: "You are a comedian.", cache_control: { type: "ephemeral" } }],
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it "marks the system prompt but not the last message" do
        expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!")
      end
    end

    context "with cache: :system, tools and no system prompt" do
      subject(:completion) { described_class.process!(prompt, client:, model:, tools: [tool], cache: :system) }

      let(:prompt) { "Tell me a joke!" }

      let(:tool) do
        OmniAI::Tool.new(
          ->(location:) { "Sunny in #{location}" },
          name: "weather",
          description: "Finds the current weather",
          parameters: OmniAI::Schema.object(properties: { location: OmniAI::Schema.string }, required: ["location"])
        )
      end

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [{ role: "user", content: [{ type: "text", text: "Tell me a joke!" }] }],
            tools: [
              {
                name: "weather",
                description: "Finds the current weather",
                input_schema: {
                  type: "object",
                  properties: { location: { type: "string" } },
                  required: ["location"],
                  additionalProperties: false,
                },
                cache_control: { type: "ephemeral" },
              },
            ],
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            content: [{ type: "text", text: "Two elephants fall off a cliff. Boom! Boom!" }],
            usage: { input_tokens: 32, output_tokens: 64 },
          })
      end

      it "marks the last tool but not the last message" do
        expect(completion.text).to eql("Two elephants fall off a cliff. Boom! Boom!")
      end
    end

    context "with cache: true across a tool-call round" do
      subject(:completion) { described_class.process!(prompt, client:, model:, tools: [tool], cache: true) }

      let(:cache_control) { { type: "ephemeral" } }
      let(:system) { [{ type: "text", text: "You are a forecaster.", cache_control: }] }

      let(:prompt) do
        OmniAI::Chat::Prompt.new.tap do |prompt|
          prompt.system("You are a forecaster.")
          prompt.user("What is the weather in London?")
        end
      end

      let(:tool) do
        OmniAI::Tool.new(
          ->(location:) { "Sunny in #{location}" },
          name: "weather",
          description: "Finds the current weather",
          parameters: OmniAI::Schema.object(properties: { location: OmniAI::Schema.string }, required: ["location"])
        )
      end

      let(:tools) do
        [
          {
            name: "weather",
            description: "Finds the current weather",
            input_schema: {
              type: "object",
              properties: { location: { type: "string" } },
              required: ["location"],
              additionalProperties: false,
            },
          },
        ]
      end

      let(:tool_use) { { type: "tool_use", id: "toolu_1", name: "weather", input: { location: "London" } } }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "What is the weather in London?", cache_control: }] },
            ],
            system:,
            tools:,
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            stop_reason: "tool_use",
            content: [tool_use],
            usage: { input_tokens: 32, output_tokens: 16 },
          })

        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "What is the weather in London?" }] },
              { role: "assistant", content: [tool_use] },
              {
                role: "user",
                content: [{ type: "tool_result", tool_use_id: "toolu_1", content: "Sunny in London", cache_control: }],
              },
            ],
            system:,
            tools:,
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            stop_reason: "end_turn",
            content: [{ type: "text", text: "It is sunny in London." }],
            usage: { input_tokens: 64, output_tokens: 8 },
          })
      end

      it "moves the message breakpoint to the newest tool result" do
        expect(completion.text).to eql("It is sunny in London.")
      end
    end

    context "with cache: :system across a tool-call round" do
      subject(:completion) { described_class.process!(prompt, client:, model:, tools: [tool], cache: :system) }

      let(:system) { [{ type: "text", text: "You are a forecaster.", cache_control: { type: "ephemeral" } }] }

      let(:prompt) do
        OmniAI::Chat::Prompt.new.tap do |prompt|
          prompt.system("You are a forecaster.")
          prompt.user("What is the weather in London?")
        end
      end

      let(:tool) do
        OmniAI::Tool.new(
          ->(location:) { "Sunny in #{location}" },
          name: "weather",
          description: "Finds the current weather",
          parameters: OmniAI::Schema.object(properties: { location: OmniAI::Schema.string }, required: ["location"])
        )
      end

      let(:tools) do
        [
          {
            name: "weather",
            description: "Finds the current weather",
            input_schema: {
              type: "object",
              properties: { location: { type: "string" } },
              required: ["location"],
              additionalProperties: false,
            },
          },
        ]
      end

      let(:tool_use) { { type: "tool_use", id: "toolu_1", name: "weather", input: { location: "London" } } }

      before do
        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [{ role: "user", content: [{ type: "text", text: "What is the weather in London?" }] }],
            system:,
            tools:,
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            stop_reason: "tool_use",
            content: [tool_use],
            usage: { input_tokens: 32, output_tokens: 16 },
          })

        stub_request(:post, "https://api.anthropic.com/v1/messages")
          .with(body: OmniAI::Anthropic.config.chat_options.merge({
            messages: [
              { role: "user", content: [{ type: "text", text: "What is the weather in London?" }] },
              { role: "assistant", content: [tool_use] },
              { role: "user", content: [{ type: "tool_result", tool_use_id: "toolu_1", content: "Sunny in London" }] },
            ],
            system:,
            tools:,
            model:,
          }))
          .to_return_json(body: {
            type: "message",
            role: "assistant",
            model:,
            stop_reason: "end_turn",
            content: [{ type: "text", text: "It is sunny in London." }],
            usage: { input_tokens: 64, output_tokens: 8 },
          })
      end

      it "leaves every round's messages unmarked" do
        expect(completion.text).to eql("It is sunny in London.")
      end
    end
  end

  describe "Model" do
    it { expect(described_class::Model::CLAUDE_SONNET).to eql("claude-sonnet-5-6") }
    it { expect(described_class::Model::CLAUDE_OPUS).to eql("claude-opus-5-5") }
    it { expect(described_class::DEFAULT_MODEL).to eql("claude-sonnet-5-6") }
  end

  describe "#payload" do
    subject(:payload) { described_class.new("Hi", client:, model:, temperature: 0.5, **options).payload }

    let(:client) { OmniAI::Anthropic::Client.new }
    let(:options) { {} }
    let(:rejecting_model) { OmniAI::Anthropic::Chat::Model::CLAUDE_OPUS_5_5 }
    let(:accepting_model) { OmniAI::Anthropic::Chat::Model::CLAUDE_HAIKU_4_5 }

    context "with a model that rejects temperature" do
      let(:model) { rejecting_model }

      it { expect(payload).not_to have_key(:temperature) }
    end

    context "with a model that rejects temperature and thinking" do
      let(:model) { rejecting_model }
      let(:options) { { thinking: { effort: "low" } } }

      it { expect(payload).not_to have_key(:temperature) }
    end

    context "with Claude Haiku 5.5" do
      let(:model) { OmniAI::Anthropic::Chat::Model::CLAUDE_HAIKU_5_5 }

      it { expect(payload).not_to have_key(:temperature) }
    end

    context "with Claude Opus 4.8" do
      let(:model) { OmniAI::Anthropic::Chat::Model::CLAUDE_OPUS_4_8 }

      it { expect(payload).not_to have_key(:temperature) }
    end

    context "with Claude Fable 5.1" do
      let(:model) { OmniAI::Anthropic::Chat::Model::CLAUDE_FABLE_5_1 }

      it { expect(payload).not_to have_key(:temperature) }
    end

    context "with Claude Fable 5.2" do
      let(:model) { OmniAI::Anthropic::Chat::Model::CLAUDE_FABLE_5_2 }

      it { expect(payload).not_to have_key(:temperature) }
    end

    context "with Claude Opus 5.6" do
      let(:model) { OmniAI::Anthropic::Chat::Model::CLAUDE_OPUS_5_6 }

      it { expect(payload).not_to have_key(:temperature) }
    end

    context "with Claude Sonnet 5.6" do
      let(:model) { OmniAI::Anthropic::Chat::Model::CLAUDE_SONNET_5_6 }

      it { expect(payload).not_to have_key(:temperature) }
    end

    context "with a model that accepts temperature" do
      let(:model) { accepting_model }

      it { expect(payload[:temperature]).to be(0.5) }
    end

    context "with a model that accepts temperature and thinking" do
      let(:model) { accepting_model }
      let(:options) { { thinking: true } }

      it { expect(payload).not_to have_key(:temperature) }
    end
  end
end
