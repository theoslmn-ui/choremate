require "rails_helper"

describe "Adding and editing chores", type: :request do
  include Devise::Test::IntegrationHelpers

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
      next if field["type"] == "radio" && !field["checked"]

      value = field.name == "select" ? field.at_css("option[selected]")&.[]("value") : field["value"] || field.text
      [field["name"], value]
    end
    post path, params: fields.to_h.merge(changes)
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

  it "keeps what was filled in when something's wrong" do
    get "/chores/new"
    submit "/insert_chore", "name_param" => " ", "repeats_param" => "month", "current_assignee_id_param" => bob.id.to_s
    expect(response).to have_http_status(:unprocessable_entity)
    expect(checked("repeats_param")).to eq(["month"])
    expect(checked("current_assignee_id_param")).to eq([bob.id.to_s])
  end

  it "saves the edit page without changing anything that wasn't touched" do
    chore = Chore.create!(household: household, name: "Dishes", description: "Hot water", schedule_type: "scheduled", period: "month",
                          repeat_every: 3, next_due_on: Date.current + 4, current_assignee: bob, remind_days_before: 7, overdue_remind_every_days: 2)
    get "/chores/#{chore.id}/edit"
    expect { submit "/modify_chore/#{chore.id}", {} }.not_to(change { chore.reload.attributes.except("updated_at") })
  end
end
