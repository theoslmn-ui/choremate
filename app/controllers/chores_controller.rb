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

    # The numbers at the top of the page.
    my_chores = all_chores.select { |a_chore| a_chore.current_assignee_id == current_user.id }
    now = ["flagged", "overdue", "today"]

    @my_turn_count = my_chores.length
    @my_chores_now_count = my_chores.count { |a_chore| now.include?(a_chore.status) }
    @needs_doing_count = all_chores.count { |a_chore| now.include?(a_chore.status) }
    @done_this_week_count = Completion.joins(:chore).where({ :chores => { :household_id => @the_household.id }, :completed_at => 7.days.ago.. }).count

    # How many chores are due on each day, for the week strip.
    @due_counts = @the_household.chores_by_day(Date.current.end_of_week(:sunday)).transform_values(&:length)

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

  def new
    if current_user.household.nil?
      redirect_to("/", { :alert => "Join or create a household first." })
      return
    end

    @the_chore = Chore.new

    render({ :template => "chore_templates/new" })
  end

  def create
    if current_user.household.nil?
      redirect_to("/", { :alert => "Join or create a household first." })
      return
    end

    @the_chore = Chore.new
    # New chores always go into my household.
    @the_chore.household_id = current_user.household_id
    copy_form_into(@the_chore)

    # The first due date is only asked for when the chore is created.
    if @the_chore.scheduled?
      @the_chore.next_due_on = params.fetch("next_due_on_param", "").presence
    end

    if @the_chore.valid?
      @the_chore.save
      save_steps(@the_chore, params.fetch("steps_param", ""))
      redirect_to("/chores/#{@the_chore.id}", { :notice => "#{@the_chore.name} added." })
    else
      render({ :template => "chore_templates/new", :status => :unprocessable_entity })
    end
  end

  def edit
    the_id = params.fetch("path_id")
    @the_chore = my_household_chores.where({ :id => the_id }).at(0)

    if @the_chore.nil?
      redirect_to("/", { :alert => "That chore isn't in your household." })
      return
    end

    render({ :template => "chore_templates/edit" })
  end

  def update
    the_id = params.fetch("path_id")
    @the_chore = my_household_chores.where({ :id => the_id }).at(0)

    if @the_chore.nil?
      redirect_to("/", { :alert => "That chore isn't in your household." })
      return
    end

    copy_form_into(@the_chore)

    # The next due date can't be edited. It's only set here when a chore that had no
    # schedule ("when needed") is changed to repeat, so it needs a first date.
    if @the_chore.scheduled? && @the_chore.next_due_on.blank?
      @the_chore.next_due_on = params.fetch("next_due_on_param", "").presence
    end

    if @the_chore.valid?
      @the_chore.save
      save_steps(@the_chore, params.fetch("steps_param", ""))
      redirect_to("/chores/#{@the_chore.id}", { :notice => "Changes saved." })
    else
      render({ :template => "chore_templates/edit", :status => :unprocessable_entity })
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

    # "Done by Alex": a dummy can't press the button, so a roommate does it for them.
    if params.fetch("for_dummy_param", "") == "yes" && the_chore.current_assignee&.dummy?
      the_chore.mark_done(the_chore.current_assignee)
    else
      the_chore.mark_done(current_user)
    end

    if the_chore.current_assignee_id == current_user.id
      next_up = "you again"
    elsif the_chore.current_assignee.present?
      next_up = the_chore.current_assignee.name
    else
      next_up = "nobody"
    end

    redirect_to("/", { :notice => "Nice! #{the_chore.name} is done. Next up: #{next_up}." })
  end

  def flag
    the_id = params.fetch("path_id")
    the_chore = my_household_chores.where({ :id => the_id }).at(0)

    if the_chore.nil?
      redirect_to("/", { :alert => "That chore isn't in your household." })
      return
    end

    if the_chore.flagged?
      the_chore.flagged_at = nil
      the_chore.flagged_by_id = nil
      the_chore.save
      redirect_to("/chores/#{the_chore.id}", { :notice => "Flag removed." })
    else
      the_chore.flagged_at = Time.current
      the_chore.flagged_by_id = current_user.id
      the_chore.save

      # Email and notify whoever's turn it is, unless they flagged it themselves
      # or it's a dummy's turn.
      if the_chore.current_assignee.present? && !the_chore.current_assignee.dummy? && the_chore.current_assignee_id != current_user.id
        ChoreMailer.flagged(the_chore).deliver_later
        PushNotificationJob.perform_later(the_chore.current_assignee, "🚩 #{the_chore.name}", "#{current_user.name} flagged this. It's your turn.", "/chores/#{the_chore.id}")
      end
      redirect_to("/chores/#{the_chore.id}", { :notice => "Flagged! #{the_chore.current_assignee&.name || "Your household"} will see it at the top of their list." })
    end
  end

  private

  # The chores in the signed-in user's household (none if they have no household yet).
  def my_household_chores
    return Chore.where({ :household_id => current_user.household_id })
  end

  # Copy the add/edit form's fields onto a chore (everything except the due date).
  def copy_form_into(the_chore)
    the_chore.name = params.fetch("name_param", "").strip
    the_chore.description = params.fetch("description_param", "").strip

    repeats = params.fetch("repeats_param", "week")

    if repeats == "as_needed"
      the_chore.schedule_type = "as_needed"
      the_chore.period = nil
      the_chore.repeat_every = nil
      the_chore.next_due_on = nil
    else
      the_chore.schedule_type = "scheduled"
      the_chore.period = repeats
      the_chore.repeat_every = params.fetch("repeat_every_param", "1").presence || 1
    end

    # Only roommates in my household can be picked.
    assignee_id = params.fetch("current_assignee_id_param", "")
    the_chore.current_assignee = current_user.household.users.where({ :id => assignee_id }).at(0)

    # "Don't remind" comes through as an empty value, which we store as blank.
    the_chore.remind_days_before = params.fetch("remind_days_before_param", "").presence
    the_chore.overdue_remind_every_days = params.fetch("overdue_remind_every_days_param", "").presence
  end

  # Make the chore's checklist match the steps box: one step per non-empty line.
  # Steps that are kept stay ticked or unticked as they were.
  def save_steps(the_chore, steps_text)
    titles = steps_text.lines.map(&:strip).reject(&:blank?)

    the_chore.chore_steps.each do |a_step|
      if !titles.include?(a_step.title)
        a_step.destroy
      end
    end

    titles.each_with_index do |title, index|
      a_step = the_chore.chore_steps.where({ :title => title }).at(0)

      if a_step.nil?
        a_step = ChoreStep.new
        a_step.chore_id = the_chore.id
        a_step.title = title
        a_step.checked = false
      end

      a_step.position = index + 1
      a_step.save
    end
  end
end
