# frozen_string_literal: true

RSpec.describe "The front page", type: :request do
  it "says what to try, and every address it names exists" do
    get "/"

    expect(response).to have_http_status(:ok)
    requests = response.parsed_body.fetch("try")
    expect(requests.size).to eq(3)
    requests.each do |request|
      verb, path = request.split
      expect { Rails.application.routes.recognize_path(path, method: verb) }.not_to raise_error
    end
  end
end
