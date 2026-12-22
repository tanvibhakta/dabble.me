# frozen_string_literal: true

# Writes one fresh journaling prompt with an OpenAI model when the writer clicks
# "Generate a prompt" on the Write page. It sends no journal text: only the
# instructions, a sample of example prompts, today's date and the last prompts
# it wrote, so it doesn't repeat itself.
#
# The instructions and examples live in config/prompt_generator/ so they can be
# rewritten without a code change. Each prompt is saved as an Inspiration in the
# "Generated" category, so the entry written under it links back to it.
class PromptGenerator
  CATEGORY = "Generated"
  DEFAULT_MODEL = "gpt-6.3-astra"
  CONTENT_DIR = Rails.root.join("config/prompt_generator")
  EXAMPLE_SAMPLE = 12
  RECENT_LIMIT = 10
  MAX_PROMPT_CHARS = 300
  # The request is synchronous, so give up quickly and let the writer try again.
  REQUEST_TIMEOUT = 30

  FALLBACK_INSTRUCTIONS = <<~TEXT
    You write one daily prompt for a private journal. The writer answers it in a few lines about their own day.
    Return only the prompt: one or two plain sentences, at most 30 words, no quotes, no preamble.
    Make it concrete and easy to start on a tired evening. Ask about something they noticed, felt, did or want.
    Don't repeat or closely reword any of the recent prompts you are given.
  TEXT

  class NotConfigured < StandardError; end

  # The OpenAI model, e.g. gpt-6.3-astra. Set PROMPT_MODEL to change it without a code change.
  def self.model
    ENV["PROMPT_MODEL"].presence || DEFAULT_MODEL
  end

  def self.configured?
    RubyLLM.config.openai_api_key.present?
  end

  def initialize(today: Date.current, random: Random.new)
    @today = today
    @random = random
  end

  # The saved Inspiration, or nil when the model returns nothing usable.
  def call
    raise NotConfigured unless self.class.configured?

    text = clean(request_prompt)
    return if text.blank?

    Inspiration.create!(category: CATEGORY, body: text)
  end

  def instructions
    file = CONTENT_DIR.join("instructions.md")
    file.exist? ? file.read : FALLBACK_INSTRUCTIONS
  end

  # Example prompts as "(kind) prompt" lines; instructions.md expects each labelled with its kind.
  def examples
    file = CONTENT_DIR.join("examples.yml")
    return [] unless file.exist?

    Array(YAML.safe_load_file(file)).filter_map do |item|
      next item.to_s.presence unless item.is_a?(Hash)
      next if item["prompt"].blank?

      item["kind"].present? ? "(#{item['kind']}) #{item['prompt']}" : item["prompt"]
    end
  end

  def recent_prompts
    Inspiration.where(category: CATEGORY).order(created_at: :desc).limit(RECENT_LIMIT).pluck(:body)
  end

  def request_message
    parts = ["Today is #{@today.strftime('%A, %-d %B %Y')}."]
    sample = examples.sample(EXAMPLE_SAMPLE, random: @random)
    parts << "Example prompts, for style only. Don't copy them:\n#{bullets(sample)}" if sample.any?
    recent = recent_prompts
    parts << "Prompts you wrote recently. Don't repeat them:\n#{bullets(recent)}" if recent.any?
    parts << "Write today's prompt."
    parts.join("\n\n")
  end

  private

  def request_prompt
    llm = RubyLLM.context do |config|
      config.request_timeout = REQUEST_TIMEOUT
      config.max_retries = 0
    end
    # assume_model_exists: a model newer than RubyLLM's built-in list still works.
    llm.chat(model: self.class.model, provider: :openai, assume_model_exists: true)
       .with_instructions(instructions)
       .ask(request_message)
       .content
  end

  def bullets(prompts)
    prompts.map { |prompt| "- #{prompt}" }.join("\n")
  end

  # First non-empty line, without wrapping quotes or a "Prompt:" label.
  def clean(text)
    line = text.to_s.lines.map(&:strip).find(&:present?).to_s
    line = line.sub(/\A(?:prompt|today's prompt)\s*:\s*/i, "")
    line = line.gsub(/\A["“”']+|["“”']+\z/, "").strip
    line.truncate(MAX_PROMPT_CHARS, separator: " ")
  end
end
