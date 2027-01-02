# See each email in the browser at /rails/mailers (development only).
# They use the sample data, so run `rake sample_data` first.
class ChoreMailerPreview < ActionMailer::Preview
  def flagged
    ChoreMailer.flagged(Chore.where.not({ :flagged_at => nil }).first || Chore.first)
  end

  def needs_doing
    ChoreMailer.needs_doing(Chore.where.not({ :needed_at => nil }).first || Chore.first)
  end

  def due_soon
    ChoreMailer.due_soon(Chore.where({ :schedule_type => "scheduled" }).where({ :next_due_on => Date.current.. }).order(:next_due_on).first)
  end

  def overdue
    ChoreMailer.overdue(Chore.where({ :schedule_type => "scheduled" }).where({ :next_due_on => ...Date.current }).first)
  end
end
