class AwayDatesController < ApplicationController
  def edit
    render({ :template => "away_dates/edit" })
  end

  def update
    current_user.away_from = params.fetch("away_from_param", "").presence
    current_user.away_until = params.fetch("away_until_param", "").presence

    if current_user.valid?
      current_user.save
      handed_off = current_user.hand_off_chores_while_away

      if handed_off.any?
        message = "Away dates saved. Handed off while you're away: #{handed_off.map(&:name).to_sentence}."
      else
        message = "Away dates saved. Nothing of yours is due while you're away."
      end

      redirect_to("/", { :notice => message })
    else
      render({ :template => "away_dates/edit", :status => :unprocessable_entity })
    end
  end

  # "I'm back": clear the away dates.
  def destroy
    current_user.away_from = nil
    current_user.away_until = nil
    current_user.save

    redirect_to("/", { :notice => "Welcome back! You're in the rotation again." })
  end
end
