require "rails_helper"
require "webmock/rspec"

describe "Reminders on phones" do
  let(:endpoint) { "https://web.push.apple.com/abc123" }
  let(:household) { Household.create!(name: "Maple") }
  let(:bob) { User.create!(name: "Bob", email: "bob@example.com", password: "choremate-demo", household: household) }
  let!(:chore) do
    Chore.create!(household: household, name: "Dishes", schedule_type: "scheduled", period: "week", repeat_every: 1,
                  next_due_on: Date.current - 1, current_assignee: bob)
  end
  let(:vapid) { WebPush.generate_key }

  before do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:fetch).and_call_original
    { "VAPID_PUBLIC_KEY" => vapid.public_key, "VAPID_PRIVATE_KEY" => vapid.private_key }.each do |name, value|
      allow(ENV).to receive(:[]).with(name).and_return(value)
      allow(ENV).to receive(:fetch).with(name).and_return(value)
    end
    ActionMailer::Base.deliveries.clear
  end

  def add_phone
    phone_key = OpenSSL::PKey::EC.generate("prime256v1").public_key.to_bn.to_s(2)
    PushSubscription.create!(user: bob, endpoint: endpoint,
                             p256dh_key: Base64.urlsafe_encode64(phone_key), auth_key: Base64.urlsafe_encode64(SecureRandom.bytes(16)))
  end

  def break_email
    allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_now).and_raise("refused")
  end

  it "sends both an email and a notification, once a day" do
    add_phone
    request = stub_request(:post, endpoint).to_return(status: 201)

    expect(Chore.send_reminders).to eq(["Overdue: Dishes -> Bob"])
    expect(Chore.send_reminders).to eq([])
    expect(request).to have_been_requested.once
    expect(ActionMailer::Base.deliveries.length).to eq(1)
  end

  it "still notifies the phone when the email is refused" do
    add_phone
    stub_request(:post, endpoint).to_return(status: 201)
    break_email

    expect(Chore.send_reminders).to eq(["Overdue: Dishes -> Bob"])
    expect(chore.reload.overdue_reminded_at).to be_present
  end

  it "tries again next time when neither got through" do
    add_phone
    stub_request(:post, endpoint).to_timeout
    break_email

    expect(Chore.send_reminders).to eq([])
    expect(chore.reload.overdue_reminded_at).to be_nil
    expect(PushSubscription.count).to eq(1)
  end

  it "forgets phones that are gone, and still emails" do
    add_phone
    stub_request(:post, endpoint).to_return(status: 410)

    expect(Chore.send_reminders).to eq(["Overdue: Dishes -> Bob"])
    expect(PushSubscription.count).to eq(0)
  end

  it "reminds about chores coming up" do
    chore.update!(next_due_on: Date.current + 1)
    expect(Chore.send_reminders).to eq(["Due soon: Dishes -> Bob"])
  end

  it "deletes someone's phones with their account" do
    add_phone
    bob.destroy
    expect(PushSubscription.count).to eq(0)
  end
end
