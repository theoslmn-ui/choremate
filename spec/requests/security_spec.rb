require "rails_helper"
require "rake"

describe "Keeping accounts safe", type: :request do
  let!(:alice) { User.create!(name: "Alice", email: "alice@example.com", password: "choremate-demo") }

  before { Rack::Attack.cache.store.clear }
  after { Rack::Attack.cache.store.clear }

  def try_to_sign_in(password, email: "alice@example.com", path: "/users/sign_in", **options)
    post path, params: { user: { email: email, password: password } }, **options
  end

  it "stops password guessing, even with the right password at the end" do
    9.times { try_to_sign_in("wrong") }
    try_to_sign_in("wrong", email: " ALICE@example.com ")
    expect(response).to have_http_status(:unprocessable_entity)

    try_to_sign_in("choremate-demo")
    expect(response).to have_http_status(:too_many_requests)
    expect(response.body).to include("Too many tries")
    expect(response.media_type).to eq("text/html")

    try_to_sign_in("choremate-demo", path: "/users//sign_in/")
    expect(response).to have_http_status(:too_many_requests)
    try_to_sign_in("choremate-demo", path: "/users/sign_in.json", as: :json)
    expect(response).to have_http_status(:too_many_requests)

    get "/household"
    expect(response).to redirect_to("/users/sign_in")
  end

  it "doesn't lock out other people, or someone already signed in" do
    try_to_sign_in("choremate-demo")
    alices_cookies = cookies.to_hash
    reset!
    11.times { try_to_sign_in("wrong") }
    expect(response).to have_http_status(:too_many_requests)

    User.create!(name: "Bob", email: "bob@example.com", password: "choremate-demo")
    try_to_sign_in("choremate-demo", email: "bob@example.com")
    expect(response).to redirect_to("/")

    reset!
    alices_cookies.each { |name, value| cookies[name] = value }
    get "/users/edit"
    expect(response).to have_http_status(:ok)
  end

  it "limits guesses from one place across many accounts" do
    30.times { |i| try_to_sign_in("wrong", email: "person#{i}@example.com") }
    expect(response).to have_http_status(:unprocessable_entity)
    try_to_sign_in("wrong", email: "another@example.com")
    expect(response).to have_http_status(:too_many_requests)
  end

  it "gives the same reset answer whether or not the email has an account, and limits resets" do
    answers = ["alice@example.com", "nobody@example.com"].map do |email|
      post "/users/password", params: { user: { email: email } }
      [response.status, response.location, flash[:notice]]
    end
    expect(answers.uniq.length).to eq(1)

    5.times { post "/users/password", params: { user: { email: "alice@example.com" } } }
    expect(response).to have_http_status(:too_many_requests)
  end

  it "asks for longer passwords, but old short ones still work" do
    post "/users", params: { user: { name: "Bob", email: "bob@example.com", password: "ninechars", password_confirmation: "ninechars" } }
    expect(User.exists?(email: "bob@example.com")).to be(false)

    alice.password = "appdev"
    alice.save!(validate: false)
    try_to_sign_in("appdev")
    expect(response).to redirect_to("/")
  end

  it "loads no scripts or styles from other sites" do
    get "/users/sign_in"
    outside = response.body.scan(/<(?:script|link)[^>]+(?:src|href)="(?:https?:)?\/\/[^"]+/)
    expect(outside).to be_empty

    files = response.body.scan(/(?:src|href)="(\/assets\/tailwind[^"]+)"/).flatten
    expect(files.length).to eq(2)
    files.each do |file|
      get file
      expect(response).to have_http_status(:ok)
    end
  end

  it "won't replace real data with sample data on the live site" do
    Rails.application.load_tasks if !Rake::Task.task_defined?("sample_data")
    allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new("production"))

    expect { Rake::Task["sample_data"].execute }.to raise_error(SystemExit).and output(/only runs in development/).to_stderr
    expect(User.exists?(alice.id)).to be(true)
  end
end
