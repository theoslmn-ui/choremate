class HouseholdsController < ApplicationController
  # My household: its leader, invite code, roommates and join requests.
  def show
    @the_household = current_user.household

    if @the_household.nil?
      redirect_to("/")
      return
    end

    @list_of_roommates = @the_household.users.order({ :id => :asc })
    @list_of_join_requests = @the_household.join_requests.order({ :id => :asc })

    # Scores and streaks.
    @counts_last_30_days = @the_household.completions.where({ :completed_at => 30.days.ago.. }).group(:user_id).count
    @day_streak = @the_household.day_streak
    @on_time_streaks = @the_household.on_time_streaks

    # Optionally, only one roommate's history (/household?who=3).
    @selected_roommate = @list_of_roommates.where({ :id => params.fetch("who", "") }).at(0)

    # The last 10, or the last 30 when looking at one roommate.
    @list_of_completions = @the_household.completions.includes(:chore, :user).order({ :completed_at => :desc })

    if @selected_roommate.present?
      @list_of_completions = @list_of_completions.where({ :user_id => @selected_roommate.id }).limit(30)
    else
      @list_of_completions = @list_of_completions.limit(10)
    end

    render({ :template => "household_templates/show" })
  end

  # Start a new household. Whoever creates it is its leader.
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
      current_user.requested_household_id = nil
      current_user.save
      the_household.leader_id = current_user.id
      the_household.save
      redirect_to("/household", { :notice => "#{the_household.name} is set up, and you're its leader. Share the invite code with your roommates." })
    else
      redirect_to("/", { :alert => the_household.errors.full_messages.to_sentence })
    end
  end

  # Leader only: change the household's name and icon.
  def edit
    @the_household = leader_household
    if @the_household.nil?
      return
    end

    render({ :template => "household_templates/edit" })
  end

  def update
    @the_household = leader_household
    if @the_household.nil?
      return
    end

    @the_household.name = params.fetch("name_param", "").strip
    @the_household.icon = params.fetch("icon_param", "").presence

    if @the_household.valid?
      @the_household.save
      redirect_to("/household", { :notice => "Changes saved." })
    else
      render({ :template => "household_templates/edit", :status => :unprocessable_entity })
    end
  end

  # Ask to join a household with its invite code. Its leader has to accept.
  def request_to_join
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

    current_user.requested_household_id = the_household.id
    current_user.save

    redirect_to("/", { :notice => "Request sent! #{the_household.leader&.name || "The household's leader"} needs to accept you." })
  end

  # Take back my request to join.
  def cancel_request
    current_user.requested_household_id = nil
    current_user.save

    redirect_to("/", { :notice => "Request cancelled." })
  end

  # Leader only: let someone who asked to join into the household.
  def accept_request
    the_household = leader_household
    if the_household.nil?
      return
    end

    the_person = the_household.join_requests.where({ :id => params.fetch("path_id") }).at(0)

    if the_person.nil?
      redirect_to("/household", { :alert => "That request isn't there anymore." })
      return
    end

    if the_person.household.present?
      the_person.requested_household_id = nil
      the_person.save
      redirect_to("/household", { :alert => "#{the_person.name} has already joined another household." })
      return
    end

    the_person.household_id = the_household.id
    the_person.requested_household_id = nil
    the_person.save

    redirect_to("/household", { :notice => "#{the_person.name} joined #{the_household.name}!" })
  end

  # Leader only: say no to someone who asked to join.
  def decline_request
    the_household = leader_household
    if the_household.nil?
      return
    end

    the_person = the_household.join_requests.where({ :id => params.fetch("path_id") }).at(0)

    if the_person.present?
      the_person.requested_household_id = nil
      the_person.save
    end

    redirect_to("/household", { :notice => "Request declined." })
  end

  # Leader only: take a roommate out of the household (for when someone moves out).
  def remove_roommate
    the_household = leader_household
    if the_household.nil?
      return
    end

    the_roommate = the_household.users.where({ :id => params.fetch("path_id") }).at(0)

    if the_roommate.nil?
      redirect_to("/household", { :alert => "That person isn't in your household." })
      return
    end

    if the_roommate.id == current_user.id
      redirect_to("/household", { :alert => "To take yourself out, use Leave household." })
      return
    end

    if the_roommate.dummy?
      # Deleting a dummy passes their chores on too.
      the_roommate.destroy
    else
      the_household.remove_member(the_roommate)
    end

    redirect_to("/household", { :notice => "#{the_roommate.name} was removed. Their chores passed to the rest of you." })
  end

  # Leader only: generate a made-up roommate to try things out with.
  def create_dummy
    the_household = leader_household
    if the_household.nil?
      return
    end

    if the_household.users.where({ :dummy => true }).count >= User::MOST_DUMMIES
      redirect_to("/household", { :alert => "#{User::MOST_DUMMIES} dummy roommates is the most you can have." })
      return
    end

    the_dummy = User.create_dummy(the_household)

    redirect_to("/household", { :notice => "#{the_dummy.name} joined #{the_household.name} as a dummy roommate." })
  end

  # Leader only: hand the leader role to another roommate.
  def make_leader
    the_household = leader_household
    if the_household.nil?
      return
    end

    the_roommate = the_household.users.where({ :id => params.fetch("path_id") }).at(0)

    if the_roommate.nil?
      redirect_to("/household", { :alert => "That person isn't in your household." })
      return
    end

    if the_roommate.dummy?
      redirect_to("/household", { :alert => "A dummy roommate can't be the leader." })
      return
    end

    the_household.leader_id = the_roommate.id
    the_household.save

    redirect_to("/household", { :notice => "#{the_roommate.name} is now the leader of #{the_household.name}." })
  end

  # Leave my household. If I was the leader, the role passes to the next roommate.
  def leave
    the_household = current_user.household

    if the_household.present?
      the_household.remove_member(current_user)
    end

    redirect_to("/", { :notice => "You left #{the_household&.name || "the household"}." })
  end

  private

  # My household, if I'm its leader. Otherwise send me back with a message and return nil.
  def leader_household
    the_household = current_user.household

    if the_household.nil? || the_household.leader_id != current_user.id
      redirect_to("/household", { :alert => "Only the household's leader can do that." })
      return nil
    end

    return the_household
  end
end
