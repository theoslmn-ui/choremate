module ApplicationHelper
  # A colored circle with the person's first letter, e.g. avatar(user) or avatar(user, "lg").
  # Each roommate keeps the same color everywhere, picked from their id.
  def avatar(user, size = "")
    if user.nil?
      return content_tag(:span, "?", { :class => "cm-avatar cm-color-0 #{"cm-avatar-#{size}" if size.present?}" })
    end

    classes = ["cm-avatar", "cm-color-#{user.id % 6}"]

    if size.present?
      classes.push("cm-avatar-#{size}")
    end

    if user.away_now?
      classes.push("cm-avatar-away")
    end

    title = user.name
    if user.away_now?
      title = "#{user.name} (away)"
    end

    return content_tag(:span, user.name.first.upcase, { :class => classes.join(" "), :title => title })
  end

  # The short words on a chore's status pill.
  def status_label(chore)
    labels = {
      "flagged" => "🚩 Flagged",
      "overdue" => "Overdue",
      "today" => "Due today",
      "soon" => "Due soon",
      "later" => "Coming up",
      "as_needed" => "When needed"
    }

    return labels.fetch(chore.status, chore.status)
  end
end
