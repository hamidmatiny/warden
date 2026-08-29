# Metal on purpose: ActionController::Base mixes in ActionView::Rendering,
# whose #process always does LookupContext.new(paths, details, prefixes)
# before the action. On the first concurrent requests after boot (development
# lazy-loads ActionView), that class can still have the default 0-arg
# initialize — ArgumentError (given 3, expected 0) at view_paths.rb:90.
# Serving a static file does not need a view context.
class DashboardsController < ActionController::Metal
  def show
    index = Rails.public_path.join("spa/index.html")
    unless index.file?
      self.status = 503
      self.content_type = "text/plain; charset=utf-8"
      self.response_body = "Vue SPA is not built into public/spa/."
      return
    end

    self.status = 200
    self.content_type = "text/html; charset=utf-8"
    self.response_body = index.read
  end
end
