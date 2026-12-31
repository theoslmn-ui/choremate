# Pages anyone can read without signing in.
class PagesController < ApplicationController
  skip_before_action(:authenticate_user!)

  def privacy
    render({ :template => "page_templates/privacy" })
  end
end
