class DashboardsController < ApplicationController
  def show
    index = Rails.public_path.join("spa/index.html")
    unless index.file?
      render plain: "Vue SPA is not built into public/spa/.", status: :service_unavailable
      return
    end

    render html: index.read.html_safe, layout: false
  end
end
