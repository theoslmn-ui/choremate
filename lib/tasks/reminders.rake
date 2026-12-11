desc "Email whoever's turn it is about chores that are coming up or overdue"
task({ send_reminders: :environment }) do
  sent = Chore.send_reminders

  sent.each do |a_line|
    puts a_line
  end

  puts "Sent #{sent.length} reminder #{sent.length == 1 ? "email" : "emails"}."
end
