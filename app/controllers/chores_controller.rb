class ChoresController < ApplicationController
  def index
    @the_household = current_user.household

    if @the_household.nil?
      render({ :template => "chore_templates/no_household" })
      return
    end

    # Only this household's chores: other households never show up.
    all_chores = @the_household.chores.includes(:current_assignee).order({ :next_due_on => :asc, :name => :asc })

    # Group them by urgency, most urgent first. A group with no chores is left out.
    sections = [
      ["flagged", "🚩 Flagged"],
      ["overdue", "Overdue"],
      ["today", "Due today"],
      ["soon", "Due soon"],
      ["later", "Coming up"],
      ["as_needed", "When needed"]
    ]

    @sections = []
    sections.each do |status, heading|
      chores_in_section = all_chores.select { |a_chore| a_chore.status == status }

      if chores_in_section.any?
        @sections.push({ :status => status, :heading => heading, :chores => chores_in_section })
      end
    end

    render({ :template => "chore_templates/index" })
  end

  def show
    the_id = params.fetch("path_id")

    # Look only among my household's chores, so nobody can open another household's
    # chore by typing its number into the address bar.
    @the_chore = my_household_chores.where({ :id => the_id }).at(0)

    if @the_chore.nil?
      redirect_to("/", { :alert => "That chore isn't in your household." })
      return
    end

    @list_of_steps = @the_chore.chore_steps.order({ :position => :asc })
    @recent_completions = @the_chore.completions.includes(:user).order({ :completed_at => :desc }).limit(5)

    render({ :template => "chore_templates/show" })
  end

  def create
    the_chore = Chore.new
    the_chore.household_id = params.fetch("household_id_param")
    the_chore.name = params.fetch("name_param")
    the_chore.description = params.fetch("description_param")
    the_chore.schedule_type = params.fetch("schedule_type_param")
    the_chore.times_per_period = params.fetch("times_per_period_param")
    the_chore.period = params.fetch("period_param")
    the_chore.next_due_on = params.fetch("next_due_on_param")
    the_chore.current_assignee_id = params.fetch("current_assignee_id_param")
    the_chore.flagged_at = params.fetch("flagged_at_param")
    the_chore.flagged_by_id = params.fetch("flagged_by_id_param")
    the_chore.due_soon_reminded_at = params.fetch("due_soon_reminded_at_param")
    the_chore.overdue_reminded_at = params.fetch("overdue_reminded_at_param")

    if the_chore.valid?
      the_chore.save
      redirect_to("/chores", { :notice => "Chore created successfully." })
    else
      redirect_to("/chores", { :alert => the_chore.errors.full_messages.to_sentence })
    end
  end

  def update
    the_id = params.fetch("path_id")
    the_chore = my_household_chores.where({ :id => the_id }).at(0)

    if the_chore.nil?
      redirect_to("/", { :alert => "That chore isn't in your household." })
      return
    end

    the_chore.household_id = params.fetch("household_id_param")
    the_chore.name = params.fetch("name_param")
    the_chore.description = params.fetch("description_param")
    the_chore.schedule_type = params.fetch("schedule_type_param")
    the_chore.times_per_period = params.fetch("times_per_period_param")
    the_chore.period = params.fetch("period_param")
    the_chore.next_due_on = params.fetch("next_due_on_param")
    the_chore.current_assignee_id = params.fetch("current_assignee_id_param")
    the_chore.flagged_at = params.fetch("flagged_at_param")
    the_chore.flagged_by_id = params.fetch("flagged_by_id_param")
    the_chore.due_soon_reminded_at = params.fetch("due_soon_reminded_at_param")
    the_chore.overdue_reminded_at = params.fetch("overdue_reminded_at_param")

    if the_chore.valid?
      the_chore.save
      redirect_to("/chores/#{the_chore.id}", { :notice => "Chore updated successfully." } )
    else
      redirect_to("/chores/#{the_chore.id}", { :alert => the_chore.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_id = params.fetch("path_id")
    the_chore = my_household_chores.where({ :id => the_id }).at(0)

    if the_chore.nil?
      redirect_to("/", { :alert => "That chore isn't in your household." })
      return
    end

    the_chore.destroy

    redirect_to("/", { :notice => "Chore deleted." } )
  end

  def complete
    the_id = params.fetch("path_id")
    the_chore = my_household_chores.where({ :id => the_id }).at(0)

    if the_chore.nil?
      redirect_to("/", { :alert => "That chore isn't in your household." })
      return
    end

    the_chore.mark_done(current_user)

    if the_chore.current_assignee_id == current_user.id
      next_up = "you again"
    elsif the_chore.current_assignee.present?
      next_up = the_chore.current_assignee.name
    else
      next_up = "nobody"
    end

    redirect_to("/", { :notice => "Nice! #{the_chore.name} is done. Next up: #{next_up}." })
  end

  private

  # The chores in the signed-in user's household (none if they have no household yet).
  def my_household_chores
    return Chore.where({ :household_id => current_user.household_id })
  end
end
