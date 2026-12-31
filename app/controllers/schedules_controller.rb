# Who does what and when, seen three ways: /schedule?view=week, list or calendar.
class SchedulesController < ApplicationController
  def index
    @the_household = current_user.household

    if @the_household.nil?
      redirect_to("/", { :alert => "Join or create a household first." })
      return
    end

    @view = params.fetch("view", "week")

    if @view == "list"
      prepare_list
    elsif @view == "calendar"
      prepare_calendar
    else
      @view = "week"
      @days = (Date.current..(Date.current + 6)).to_a
      @chores_by_day = @the_household.chores_by_day(@days.last)
    end

    render({ :template => "schedule_templates/index" })
  end

  private

  # Every chore, grouped by how often it repeats.
  def prepare_list
    all_chores = @the_household.chores.includes(:current_assignee).order({ :next_due_on => :asc, :name => :asc })

    scheduled_chores = all_chores.select(&:scheduled?)
    every_day, every_few_days = scheduled_chores.select { |a_chore| a_chore.period == "day" }.partition { |a_chore| a_chore.repeat_every == 1 }

    @groups = [["Daily", every_day], ["Every few days", every_few_days]]

    [["Weekly", "week"], ["Monthly", "month"], ["Yearly", "year"]].each do |heading, period|
      @groups.push([heading, scheduled_chores.select { |a_chore| a_chore.period == period }])
    end

    @groups.push(["When needed", all_chores.to_a - scheduled_chores])
    @groups = @groups.reject { |_heading, chores| chores.empty? }
  end

  # One month, and the chores of the day that's picked in it (/schedule?view=calendar&day=2027-01-15).
  def prepare_calendar
    # Up to a year back and a year ahead.
    @first_day = Date.current.prev_year.beginning_of_month
    @last_day = Date.current.next_year.end_of_month
    @day = picked_day.clamp(@first_day, @last_day)

    # Whole weeks, Sunday to Saturday, so the month fits a grid.
    @days = (@day.beginning_of_month.beginning_of_week(:sunday)..@day.end_of_month.end_of_week(:sunday)).to_a

    @chores_by_day = @the_household.chores_by_day(@days.last)

    @completions_by_day = @the_household.completions
      .where({ :completed_at => @days.first.beginning_of_day..@days.last.end_of_day })
      .includes(:chore, :user).order({ :completed_at => :asc })
      .group_by { |a_completion| a_completion.completed_at.to_date }
  end

  def picked_day
    return Date.iso8601(params.fetch("day", ""))
  rescue Date::Error
    return Date.current
  end
end
