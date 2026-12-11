class ChoreStepsController < ApplicationController
  def index
    matching_chore_steps = ChoreStep.all

    @list_of_chore_steps = matching_chore_steps.order({ :created_at => :desc })

    render({ :template => "chore_step_templates/index" })
  end

  def show
    the_id = params.fetch("path_id")

    matching_chore_steps = ChoreStep.where({ :id => the_id })

    @the_chore_step = matching_chore_steps.at(0)

    render({ :template => "chore_step_templates/show" })
  end

  def create
    the_chore_step = ChoreStep.new
    the_chore_step.chore_id = params.fetch("chore_id_param")
    the_chore_step.position = params.fetch("position_param")
    the_chore_step.title = params.fetch("title_param")
    the_chore_step.checked = params.fetch("checked_param", false)

    if the_chore_step.valid?
      the_chore_step.save
      redirect_to("/chore_steps", { :notice => "Chore step created successfully." })
    else
      redirect_to("/chore_steps", { :alert => the_chore_step.errors.full_messages.to_sentence })
    end
  end

  def update
    the_id = params.fetch("path_id")
    the_chore_step = ChoreStep.where({ :id => the_id }).at(0)

    the_chore_step.chore_id = params.fetch("chore_id_param")
    the_chore_step.position = params.fetch("position_param")
    the_chore_step.title = params.fetch("title_param")
    the_chore_step.checked = params.fetch("checked_param", false)

    if the_chore_step.valid?
      the_chore_step.save
      redirect_to("/chore_steps/#{the_chore_step.id}", { :notice => "Chore step updated successfully." } )
    else
      redirect_to("/chore_steps/#{the_chore_step.id}", { :alert => the_chore_step.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_id = params.fetch("path_id")
    the_chore_step = ChoreStep.where({ :id => the_id }).at(0)

    the_chore_step.destroy

    redirect_to("/chore_steps", { :notice => "Chore step deleted successfully." } )
  end

  def toggle
    the_id = params.fetch("path_id")

    # Only steps of chores in my household.
    the_chore_step = ChoreStep.joins(:chore).where({ :id => the_id, :chores => { :household_id => current_user.household_id } }).at(0)

    if the_chore_step.nil?
      redirect_to("/", { :alert => "That step isn't in your household." })
      return
    end

    the_chore_step.checked = !the_chore_step.checked
    the_chore_step.save

    redirect_to("/chores/#{the_chore_step.chore_id}")
  end
end
