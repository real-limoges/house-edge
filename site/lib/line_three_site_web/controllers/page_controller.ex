defmodule LineThreeSiteWeb.PageController do
  use LineThreeSiteWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
