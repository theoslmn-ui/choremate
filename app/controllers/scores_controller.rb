# Who did how many chores, and when.
class ScoresController < ApplicationController
  def index
    the_household = current_user.household

    if the_household.nil?
      redirect_to("/", { :alert => "Join or create a household first." })
      return
    end

    @list_of_roommates = the_household.users.order({ :id => :asc })

    household_completions = Completion.joins(:chore).where({ :chores => { :household_id => the_household.id } })

    # How many chores each roommate did in the last 30 days.
    @counts_last_30_days = household_completions.where({ :completed_at => 30.days.ago.. }).group(:user_id).count

    # Optionally, only one roommate's history (/scores?who=3).
    @selected_roommate = @list_of_roommates.where({ :id => params.fetch("who", "") }).at(0)

    # The last 10, or the last 30 when looking at one roommate.
    if @selected_roommate.present?
      household_completions = household_completions.where({ :user_id => @selected_roommate.id })
      how_many = 30
    else
      how_many = 10
    end

    @list_of_completions = household_completions.includes(:chore, :user).order({ :completed_at => :desc }).limit(how_many)

    render({ :template => "score_templates/index" })
  end
end
