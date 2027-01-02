class ChoreMailer < ApplicationMailer
  # Sent right away when a roommate flags a chore as urgent.
  def flagged(chore)
    @chore = chore
    @person = chore.current_assignee

    mail({ :to => @person.email, :subject => "🚩 Urgent: #{chore.name}" })
  end

  # Sent right away when a roommate says a "when needed" chore needs doing.
  def needs_doing(chore)
    @chore = chore
    @person = chore.current_assignee

    mail({ :to => @person.email, :subject => "Needs doing: #{chore.name}" })
  end

  # Sent by the send_reminders task before a chore is due.
  def due_soon(chore)
    @chore = chore
    @person = chore.current_assignee

    if chore.next_due_on == Date.current
      when_due = "today"
    elsif chore.next_due_on == Date.current + 1
      when_due = "tomorrow"
    else
      when_due = "on #{chore.next_due_on.strftime("%A, %B %-d")}"
    end
    @when_due = when_due

    mail({ :to => @person.email, :subject => "Reminder: #{chore.name} is due #{when_due}" })
  end

  # Sent by the send_reminders task while a chore is overdue.
  def overdue(chore)
    @chore = chore
    @person = chore.current_assignee
    @days_late = (Date.current - chore.due_on).to_i

    mail({ :to => @person.email, :subject => "Overdue: #{chore.name} (#{@days_late} #{@days_late == 1 ? "day" : "days"} late)" })
  end
end
