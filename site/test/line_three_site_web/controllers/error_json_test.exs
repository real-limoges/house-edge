defmodule LineThreeSiteWeb.ErrorJSONTest do
  use LineThreeSiteWeb.ConnCase, async: true

  test "renders 404" do
    assert LineThreeSiteWeb.ErrorJSON.render("404.json", %{}) == %{errors: %{detail: "Not Found"}}
  end

  test "renders 500" do
    assert LineThreeSiteWeb.ErrorJSON.render("500.json", %{}) ==
             %{errors: %{detail: "Internal Server Error"}}
  end
end
