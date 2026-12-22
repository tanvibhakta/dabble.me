# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Generate a prompt on the Write page", type: :request do
  let(:user) { FactoryBot.create(:user, plan: "PRO Monthly PayHere") }

  it "asks for a sign-in" do
    post generate_prompt_path, as: :json
    expect(response).to have_http_status(:unauthorized)
  end

  it "says it isn't set up when there is no OpenAI key" do
    allow(PromptGenerator).to receive(:configured?).and_return(false)
    sign_in user

    post generate_prompt_path, as: :json

    expect(response).to have_http_status(:service_unavailable)
    expect(response.parsed_body["error"]).to include("OPENAI_API_KEY")
  end

  it "returns the new prompt and its inspiration id" do
    allow(PromptGenerator).to receive(:configured?).and_return(true)
    inspiration = Inspiration.create!(category: "Generated", body: "What surprised you today?")
    allow_any_instance_of(PromptGenerator).to receive(:call).and_return(inspiration)
    sign_in user

    post generate_prompt_path, as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("id" => inspiration.id, "prompt" => "What surprised you today?")
  end

  it "shows the button on the Write page once an OpenAI key is set" do
    allow(PromptGenerator).to receive(:configured?).and_return(true)
    sign_in user

    get new_entry_path

    expect(response.body).to include("Generate a prompt", generate_prompt_path)
  end

  it "hides the button without an OpenAI key" do
    allow(PromptGenerator).to receive(:configured?).and_return(false)
    sign_in user

    get new_entry_path

    expect(response.body).not_to include("Generate a prompt")
  end
end

RSpec.describe "Write page as home", type: :request do
  around do |example|
    ENV["WRITE_AS_HOME"] = "1"
    example.run
  ensure
    ENV.delete("WRITE_AS_HOME")
  end

  it "sends a signed-in writer to the Write page and others to sign in" do
    get root_path
    expect(response).to redirect_to(new_user_session_path)

    sign_in FactoryBot.create(:user, plan: "PRO Monthly PayHere")
    get root_path
    expect(response).to redirect_to(new_entry_path)
  end
end
