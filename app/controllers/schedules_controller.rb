# Who does what over the next seven days.
class SchedulesController < ApplicationController
  def index
    the_household = current_user.household

    if the_household.nil?
      redirect_to("/", { :alert => "Join or create a household first." })
      return
    end

    all_chores = the_household.chores.includes(:current_assignee).order({ :next_due_on => :asc, :name => :asc })
    dated_chores = all_chores.select { |a_chore| a_chore.scheduled? && a_chore.next_due_on.present? }

    @days = (Date.current..(Date.current + 6)).to_a

    # Which chores are due on each day. Late ones are listed under today.
    @chores_by_day = dated_chores.group_by { |a_chore| [a_chore.next_due_on, Date.current].max }

    @later_chores = dated_chores.select { |a_chore| a_chore.next_due_on > @days.last }
    @as_needed_chores = all_chores.to_a - dated_chores

    render({ :template => "schedule_templates/index" })
  end
end
