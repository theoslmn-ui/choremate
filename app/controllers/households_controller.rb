class HouseholdsController < ApplicationController
  # My household: its invite code and roommates.
  def show
    @the_household = current_user.household

    if @the_household.nil?
      redirect_to("/")
      return
    end

    @list_of_roommates = @the_household.users.order({ :id => :asc })

    render({ :template => "household_templates/show" })
  end

  # Start a new household and join it.
  def create
    if current_user.household.present?
      redirect_to("/household", { :alert => "You're already in a household. Leave it first." })
      return
    end

    the_household = Household.new
    the_household.name = params.fetch("name_param", "").strip

    if the_household.valid?
      the_household.save
      current_user.household_id = the_household.id
      current_user.save
      redirect_to("/household", { :notice => "#{the_household.name} is set up! Share the invite code with your roommates." })
    else
      redirect_to("/", { :alert => the_household.errors.full_messages.to_sentence })
    end
  end

  # Join a household with its invite code.
  def join
    if current_user.household.present?
      redirect_to("/household", { :alert => "You're already in a household. Leave it first." })
      return
    end

    code = params.fetch("invite_code_param", "").strip.upcase
    the_household = Household.where({ :invite_code => code }).at(0)

    if the_household.nil?
      redirect_to("/", { :alert => "No household has the code #{code}. Check it with your roommate." })
      return
    end

    current_user.household_id = the_household.id
    current_user.save

    redirect_to("/", { :notice => "Welcome to #{the_household.name}!" })
  end

  # Take a roommate out of my household (for when someone moves out).
  def remove_roommate
    the_household = current_user.household
    the_roommate = User.where({ :id => params.fetch("path_id"), :household_id => current_user.household_id }).at(0)

    if the_household.nil? || the_roommate.nil?
      redirect_to("/household", { :alert => "That person isn't in your household." })
      return
    end

    if the_roommate.id == current_user.id
      redirect_to("/household", { :alert => "To take yourself out, use Leave household." })
      return
    end

    the_household.remove_member(the_roommate)

    redirect_to("/household", { :notice => "#{the_roommate.name} was removed. Their chores passed to the rest of you." })
  end

  # Leave my household.
  def leave
    the_household = current_user.household

    if the_household.present?
      the_household.remove_member(current_user)
    end

    redirect_to("/", { :notice => "You left #{the_household&.name || "the household"}." })
  end
end
