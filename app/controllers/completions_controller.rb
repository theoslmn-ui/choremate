class CompletionsController < ApplicationController
  def index
    matching_completions = Completion.all

    @list_of_completions = matching_completions.order({ :created_at => :desc })

    render({ :template => "completion_templates/index" })
  end

  def show
    the_id = params.fetch("path_id")

    matching_completions = Completion.where({ :id => the_id })

    @the_completion = matching_completions.at(0)

    render({ :template => "completion_templates/show" })
  end

  def create
    the_completion = Completion.new
    the_completion.chore_id = params.fetch("chore_id_param")
    the_completion.user_id = params.fetch("user_id_param")
    the_completion.completed_at = params.fetch("completed_at_param")

    if the_completion.valid?
      the_completion.save
      redirect_to("/completions", { :notice => "Completion created successfully." })
    else
      redirect_to("/completions", { :alert => the_completion.errors.full_messages.to_sentence })
    end
  end

  def update
    the_id = params.fetch("path_id")
    the_completion = Completion.where({ :id => the_id }).at(0)

    the_completion.chore_id = params.fetch("chore_id_param")
    the_completion.user_id = params.fetch("user_id_param")
    the_completion.completed_at = params.fetch("completed_at_param")

    if the_completion.valid?
      the_completion.save
      redirect_to("/completions/#{the_completion.id}", { :notice => "Completion updated successfully." } )
    else
      redirect_to("/completions/#{the_completion.id}", { :alert => the_completion.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_id = params.fetch("path_id")
    the_completion = Completion.where({ :id => the_id }).at(0)

    the_completion.destroy

    redirect_to("/completions", { :notice => "Completion deleted successfully." } )
  end
end
