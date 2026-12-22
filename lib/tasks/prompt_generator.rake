# frozen_string_literal: true

namespace :prompt_generator do
  desc "Add config/prompt_generator/examples.yml to the Write page's random prompts (Inspiration, category Question)"
  task load_examples: :environment do
    examples = YAML.safe_load_file(PromptGenerator::CONTENT_DIR.join("examples.yml"))
    added = examples.count do |item|
      Inspiration.find_or_create_by!(category: "Question", body: item["prompt"]).previously_new_record?
    end
    puts "Added #{added} of #{examples.size} example prompts."
  end
end
