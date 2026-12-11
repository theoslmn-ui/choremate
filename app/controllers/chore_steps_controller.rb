class ChoreStepsController < ApplicationController
  # Steps are added, renamed and removed through the chore form (see ChoresController).
  # Here we only tick and untick them.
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
