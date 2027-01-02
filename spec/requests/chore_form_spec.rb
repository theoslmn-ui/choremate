require "rails_helper"

describe "Adding and editing chores", type: :request do
  include Devise::Test::IntegrationHelpers
  include ActiveSupport::Testing::TimeHelpers

  after { travel_back }

  let(:household) { Household.create!(name: "Maple") }
  let(:alice) { User.create!(name: "Alice", email: "alice@example.com", password: "choremate-demo", household: household) }
  let!(:bob) { User.create!(name: "Bob", email: "bob@example.com", password: "choremate-demo", household: household) }

  before { sign_in alice }

  def page
    Nokogiri::HTML(response.body)
  end

  def checked(name)
    page.css("input[name=#{name}][checked]").map { |input| input["value"] }
  end

  # What a browser would send for the form on the page, with some fields changed.
  def submit(path, changes)
    fields = page.css("form.cm-chore-form input, form.cm-chore-form textarea, form.cm-chore-form select").filter_map do |field|
      next if ["radio", "checkbox"].include?(field["type"]) && !field["checked"]

      value = field.name == "select" ? field.at_css("option[selected]")&.[]("value") : field["value"] || field.text
      [field["name"], value]
    end
    # Names ending in [] can be sent more than once.
    days, others = fields.partition { |name, _value| name == "weekdays_param[]" }
    post path, params: { "weekdays_param" => days.map(&:last) }.merge(others.to_h).merge(changes)
  end

  it "starts as weekly, on my turn" do
    get "/chores/new"
    expect(checked("repeats_param")).to eq(["week"])
    expect(checked("current_assignee_id_param")).to eq([alice.id.to_s])
  end

  it "adds a repeating chore with everything filled in" do
    get "/chores/new"
    submit "/insert_chore", "name_param" => "Mop", "repeat_every_param" => "2", "steps_param" => "Sweep\nMop", "current_assignee_id_param" => bob.id.to_s
    chore = Chore.last
    expect(chore).to have_attributes(name: "Mop", period: "week", repeat_every: 2, next_due_on: Date.current, current_assignee: bob, remind_days_before: 1, overdue_remind_every_days: 1)
    expect(chore.chore_steps.order(:position).pluck(:title)).to eq(["Sweep", "Mop"])
  end

  it "ignores the hidden schedule fields for a when-needed chore" do
    get "/chores/new"
    submit "/insert_chore", "name_param" => "Restock", "repeats_param" => "as_needed"
    expect(Chore.last).to have_attributes(schedule_type: "as_needed", next_due_on: nil, period: nil)
  end

  it "puts a weekly chore on the days that are picked, from the first one on" do
    travel_to Time.zone.local(2027, 1, 6, 12) # a Wednesday
    get "/chores/new"
    expect(page.css("input[name='weekdays_param[]'][checked]").map { |box| box["value"] }).to eq(["3"])
    submit "/insert_chore", "name_param" => "Trash", "weekdays_param" => ["2", "5", "9", "x"]
    expect(Chore.last).to have_attributes(weekdays: [2, 5], next_due_on: Date.new(2027, 1, 8), frequency_in_words: "Every Tuesday and Friday")
  end

  it "forgets the days when a chore isn't weekly" do
    get "/chores/new"
    submit "/insert_chore", "name_param" => "Rent", "repeats_param" => "month", "weekdays_param" => ["2"]
    expect(Chore.last).to have_attributes(weekdays: [], next_due_on: Date.current)
  end

  it "moves the due date when the days are changed, unless the chore is late" do
    travel_to Time.zone.local(2027, 1, 6, 12)
    chore = Chore.create!(household: household, name: "Mop", schedule_type: "scheduled", period: "week", repeat_every: 2, next_due_on: Date.new(2027, 1, 15))

    get "/chores/#{chore.id}/edit"
    submit "/modify_chore/#{chore.id}", {}
    expect(chore.reload).to have_attributes(weekdays: [5], next_due_on: Date.new(2027, 1, 15))

    get "/chores/#{chore.id}/edit"
    submit "/modify_chore/#{chore.id}", "weekdays_param" => ["1"]
    expect(chore.reload.next_due_on).to eq(Date.new(2027, 1, 11))

    chore.update!(next_due_on: Date.new(2027, 1, 4))
    get "/chores/#{chore.id}/edit"
    submit "/modify_chore/#{chore.id}", "weekdays_param" => ["6"]
    expect(chore.reload.next_due_on).to eq(Date.new(2027, 1, 4))
  end

  it "offers a library where every icon and repeat is one we support" do
    get "/chores/new"
    Chore::LIBRARY.values.flatten(1).each do |name, icon, repeat, every|
      expect(Chore::ICONS).to have_key(icon)
      expect(Chore::REPEAT_CHOICES.map(&:last)).to include(repeat)
      expect(every).to be_positive
      expect(page.at_css("dialog [data-name='#{name}']")).to be_present
    end
    expect(Chore::LIBRARY.values.flatten(1).map(&:first)).to include(*Chore::SUGGESTIONS)
  end

  it "shows the icon someone picked, or guesses one from the name" do
    get "/chores/new"
    expect(checked("icon_param")).to eq([""])
    submit "/insert_chore", "name_param" => "Take out the trash", "icon_param" => "🚗"
    chore = Chore.last
    expect(chore.icon).to eq("🚗")
    get "/"
    expect(response.body).to include("🚗")

    get "/chores/#{chore.id}/edit"
    expect(checked("icon_param")).to eq(["🚗"])
    submit "/modify_chore/#{chore.id}", "icon_param" => ""
    expect(chore.reload.icon).to be_nil
    get "/"
    expect(response.body).to include("🗑️")
  end

  it "refuses an icon that isn't on the list" do
    get "/chores/new"
    submit "/insert_chore", "name_param" => "Mop", "icon_param" => "<b>hi</b>"
    expect(response).to have_http_status(:unprocessable_entity)
    expect(Chore.count).to eq(0)
  end

  it "keeps what was filled in when something's wrong" do
    get "/chores/new"
    submit "/insert_chore", "name_param" => " ", "repeats_param" => "month", "current_assignee_id_param" => bob.id.to_s
    expect(response).to have_http_status(:unprocessable_entity)
    expect(checked("repeats_param")).to eq(["month"])
    expect(checked("current_assignee_id_param")).to eq([bob.id.to_s])
  end

  it "saves the edit page without changing anything that wasn't touched" do
    chore = Chore.create!(household: household, name: "Dishes", description: "Hot water", schedule_type: "scheduled", period: "month",
                          repeat_every: 3, next_due_on: Date.current + 4, current_assignee: bob, remind_days_before: 7, overdue_remind_every_days: 2, icon: "🧽")
    get "/chores/#{chore.id}/edit"
    expect { submit "/modify_chore/#{chore.id}", {} }.not_to(change { chore.reload.attributes.except("updated_at") })
  end
end
