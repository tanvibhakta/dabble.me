# frozen_string_literal: true

require "rails_helper"

RSpec.describe PromptGenerator do
  let(:openai_responses_url) { "https://api.openai.com/v1/responses" }

  def stub_openai(text, status: 200)
    stub_request(:post, openai_responses_url).to_return(
      status: status,
      headers: { "Content-Type" => "application/json" },
      body: {
        id: "resp_test", object: "response", status: "completed", model: "gpt-6.3-astra",
        output: [{ type: "message", id: "msg_test", status: "completed", role: "assistant",
                   content: [{ type: "output_text", text: text, annotations: [] }] }],
        usage: { input_tokens: 100, output_tokens: 20, total_tokens: 120 }
      }.to_json
    )
  end

  def sent_body
    body = nil
    expect(WebMock).to(have_requested(:post, openai_responses_url).with { |req| body = JSON.parse(req.body) })
    body
  end

  around do |example|
    previous = RubyLLM.config.openai_api_key
    RubyLLM.config.openai_api_key = "test-key"
    example.run
  ensure
    RubyLLM.config.openai_api_key = previous
  end

  let(:today) { Date.new(2026, 12, 22) }

  it "saves the model's prompt as a Generated inspiration, cleaned of quotes and labels" do
    stub_openai(%(Prompt: "What did you notice on your walk today?"\n\nExtra line))

    inspiration = described_class.new(today: today).call

    expect(inspiration).to be_persisted
    expect(inspiration.category).to eq("Generated")
    expect(inspiration.body).to eq("What did you notice on your walk today?")
  end

  it "sends the date, example prompts and recent prompts, and no journal text" do
    user = FactoryBot.create(:user, plan: "PRO Monthly PayHere")
    user.entries.create!(date: today, body: "<p>A secret entry</p>")
    Inspiration.create!(category: "Generated", body: "Who made you laugh this week?")
    stub_openai("What are you looking forward to tomorrow?")

    described_class.new(today: today).call

    sent = sent_body.to_json
    expect(sent).to include("Tuesday, 22 December 2026", "Who made you laugh this week?", described_class.model)
    expect(sent).not_to include("A secret entry")
  end

  it "labels each example prompt with its kind" do
    examples = described_class.new(today: today).examples

    expect(examples).to all(match(/\A\(\S+\) \S/)) if described_class::CONTENT_DIR.join("examples.yml").exist?
  end

  it "returns nil when the model answers with nothing" do
    stub_openai("  \n ")

    expect(described_class.new(today: today).call).to be_nil
    expect(Inspiration.where(category: "Generated")).to be_empty
  end

  it "refuses to run without an OpenAI key" do
    RubyLLM.config.openai_api_key = nil

    expect { described_class.new(today: today).call }.to raise_error(PromptGenerator::NotConfigured)
  end
end
