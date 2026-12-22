# RubyLLM talks to Anthropic for entry reflections (Entry::AiAssistant), which
# sets its own model (REFLECTION_MODEL), timeout and retries per request, and to
# OpenAI for generated Write-page prompts (PromptGenerator, PROMPT_MODEL).
RubyLLM.configure do |config|
  config.anthropic_api_key = ENV["ANTHROPIC_API_KEY"]
  config.openai_api_key = ENV["OPENAI_API_KEY"]
end
