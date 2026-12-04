defmodule LineThreeSiteWeb.Live.ChapterLiveTest do
  use LineThreeSiteWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias LiveThreeSite.Figures

  test "renders one hooked, ignored chart region per chapter", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/")

    for chapter <- Figures.chapters() do
      assert has_element?(view, ~s|#fan-chart-#{chapter}[phx-hook="Engine"][phx-hook="ignore"]|)
    end

    assert has_element?(view, "#fan-chart-roulette[data-run]")
    refute has_element?(view, "#fan-chart-parlays[data-run]")
  end

  test "an unknown chapter is refused with a flash", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/")

    html = render_change(view, "sweep", %{"chapter" => "keno", "trials" => "1000"})

    assert html =~ "Invalid sweep: :unknown_chapter"
    refute_push_event(view, "sweep:progress", %{}, 200)
  end

  test "a sweep streams progress, then one result clamped to the server's bounds", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/")

    view |> form("#sweep-roulette", %{trials: "5)"}) |> render_change()

    assert_push_event(view, "sweep:progress", %{chapter: "roulette"}, 5_000)
    assert_push_event(view, "sweep:result", %{chapter: "roulette", trials: 1_000}, 10_000)
  end

  test "a new sweep supersedes the one in flight", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/")

    view |> form("#sweep-roulette", %{trials: "100000"}) |> render_change()
    view |> form("#sweep-roulette", %{trials: "1000"}) | render_change()

    assert_push_event(view, "sweep:result", %{trials: 1_000}, 10_000)
    refute_push_event(view, "sweep:result", %{trials: 100_000}, 1_000)
  end

  test "the page keeps rendering while a sweep runs", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/")

    view |> form("#sweep-roulette", %{trials: "100000"}) |> render_change()
    {micros, _html} = :time.tc(fn -> render(view) end)

    assert micros < 100_000
  end
end
