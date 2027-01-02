module ApplicationHelper
  # A colored circle with the avatar someone picked, or their first letter, e.g. avatar(user) or avatar(user, "lg").
  # Each roommate keeps the same color everywhere, picked from their id.
  def avatar(user, size = "")
    if user.nil?
      return content_tag(:span, "?", { :class => "cm-avatar cm-color-0 #{"cm-avatar-#{size}" if size.present?}" })
    end

    classes = ["cm-avatar", "cm-color-#{user.id % 6}"]

    if size.present?
      classes.push("cm-avatar-#{size}")
    end

    if user.avatar.present?
      classes.push("cm-avatar-emoji")
    end

    if user.away_now?
      classes.push("cm-avatar-away")
    end

    title = user.name
    if user.away_now?
      title = "#{user.name} (away)"
    end

    return content_tag(:span, user.avatar.presence || user.name.first.upcase, { :class => classes.join(" "), :title => title })
  end

  # How someone signs in, to follow "You sign in with": "Google", "a password", or both.
  def sign_in_methods(user)
    if user.google_uid.present? && user.password_set
      return "Google or a password"
    elsif user.google_uid.present?
      return "Google"
    else
      return "a password"
    end
  end

  # Words in a chore's name, and the picture each one gets.
  def chore_pictures
    return {
      /recycl/ => "♻️",
      /trash|garbage|rubbish|\bbins?\b/ => "🗑️",
      /restock|\bbuy\b|grocer|shopping/ => "🛒",
      /dish|fridge|kitchen|stove|oven|counter|microwave|cook/ => "🍽️",
      /bath|toilet|shower|\bsink\b/ => "🛁",
      /laundry|towel|sheets/ => "🧺",
      /plant|garden|lawn/ => "🪴",
      /window|mirror/ => "🪟",
      /\b(pet|dog|cat|litter)/ => "🐾",
      /vacuum|sweep|mop|floor|dust/ => "🧹",
      /living|couch|sofa/ => "🛋️",
      /\bbed/ => "🛏️"
    }
  end

  # A little picture for a chore, guessed from the words in its name. The first match wins.
  def chore_emoji(chore)
    _words, picture = chore_pictures.find { |words, _picture| chore.name.downcase.match?(words) }

    return picture || "✨"
  end

  # "Today", "Tomorrow", or the day of the week.
  def day_name(date)
    if date == Date.current
      return "Today"
    elsif date == Date.current + 1
      return "Tomorrow"
    else
      return date.strftime("%A")
    end
  end

  # When a chore is due, e.g. "Due tomorrow", or how often if it has no date.
  def due_in_words(chore)
    if !chore.scheduled? || chore.next_due_on.blank?
      return chore.frequency_in_words
    end

    days = (chore.next_due_on - Date.current).to_i

    if days < 0
      return "#{pluralize(-days, "day")} late"
    elsif days == 0
      return "Due today"
    elsif days == 1
      return "Due tomorrow"
    else
      return "Due #{chore.next_due_on.strftime("%a, %b %-d")}"
    end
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
