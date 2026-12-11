desc "Email whoever's turn it is about chores that are coming up or overdue"
task({ send_reminders: :environment }) do
  sent = 0

  Chore.where({ :schedule_type => "scheduled" }).includes(:current_assignee).find_each do |a_chore|
    # Nobody to remind, or they're away (the rotation will have passed it on).
    if a_chore.current_assignee.nil? || a_chore.current_assignee.away_now?
      next
    end

    if a_chore.overdue_reminder_needed?
      ChoreMailer.overdue(a_chore).deliver_now
      a_chore.overdue_reminded_at = Time.current
      a_chore.save
      sent = sent + 1
      puts "Overdue reminder: #{a_chore.name} -> #{a_chore.current_assignee.name}"
    elsif a_chore.due_soon_reminder_needed?
      ChoreMailer.due_soon(a_chore).deliver_now
      a_chore.due_soon_reminded_at = Time.current
      a_chore.save
      sent = sent + 1
      puts "Due-soon reminder: #{a_chore.name} -> #{a_chore.current_assignee.name}"
    end
  end

  puts "Sent #{sent} reminder #{sent == 1 ? "email" : "emails"}."
end
