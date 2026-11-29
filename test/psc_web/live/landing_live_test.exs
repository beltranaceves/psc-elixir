defmodule PscWeb.LandingLiveTest do
  use PscWeb.ConnCase

  import Phoenix.LiveViewTest

  test "anonymous visitors see the landing page", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/")

    assert html =~ "Get started"
    assert has_element?(view, ~s|#landing-get-started[href="/users/register"]|)
    assert has_element?(view, ~s|#landing-github[href^="https://github.com/"]|)
    assert has_element?(view, ~s|#landing-partner[href="https://www.cs.aau.dk/"]|)

    for id <- ~w(landing-hero landing-tour landing-top) do
      assert has_element?(view, "##{id}")
    end
  end

  test "signed-in users are redirected to their workspaces", %{conn: conn} do
    user = Psc.AccountsFixtures.user_fixture()
    conn = conn |> log_in_user(user) |> get(~p"/")

    assert redirected_to(conn) == ~p"/canvas"
  end

  test "the tour renders its steps and the window's states", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    for step <- ~w(collab agent canvases insights notes) do
      assert has_element?(view, ~s|#landing-step-#{step}[data-tour-step="#{step}"]|)
    end

    # Only the first step's layers are shown before the hook takes over.
    assert has_element?(view, "#landing-tour[phx-update=ignore][data-step=collab]")
    assert has_element?(view, "#landing-tour-psc-mission")
    refute has_element?(view, "#landing-tour-agent[data-shown]")

    # The insights step draws the Analysis tab, with the AI finding held back
    # until the demo runs its review.
    assert has_element?(view, "#landing-tour-analysis")

    for id <- ~w(duplicate empty stale relevance) do
      assert has_element?(view, "#landing-insight-#{id}[data-insight]:not([data-ai])")
    end

    assert has_element?(view, "#landing-insight-ai-pricing[data-ai].hidden")
  end

  test "the notes step renders the Deep Dive before and after the teammate's edit", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#landing-tour-notes [data-note-before] h2", "Customer Segments")
    refute has_element?(view, "#landing-tour-notes [data-note-before] li", "Friday dinner shift")
    assert has_element?(view, "#landing-tour-notes [data-note-after] li", "Friday dinner shift")

    # Ana's edit, made while Mika types.
    assert has_element?(view, "#landing-tour-notes [data-note-before] li", "Medium")
    assert has_element?(view, "#landing-tour-notes [data-note-after] li", "High")
  end
end
