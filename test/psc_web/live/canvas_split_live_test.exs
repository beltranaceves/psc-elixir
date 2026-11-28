defmodule PscWeb.CanvasSplitLiveTest do
  use PscWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias Psc.AccountsFixtures
  alias Psc.Canvas

  setup :register_and_log_in_user

  setup %{user: user} do
    {:ok, left} =
      Canvas.create_unstr_canvas(user.id, %{"name" => "Plan", "cells" => Canvas.psc_cells()})

    {:ok, right} =
      Canvas.create_unstr_canvas(user.id, %{"name" => "Research", "cells" => Canvas.psc_cells()})

    %{left: left, right: right}
  end

  test "the editor links to the side-by-side view", %{conn: conn, left: left} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{left.id}")

    assert has_element?(lv, ~s|#split-view-button[href="/canvas/#{left.id}/beside"]|)
  end

  test "an embedded editor drops the site chrome and the split button", %{conn: conn, left: left} do
    {:ok, lv, html} = live(conn, ~p"/canvas/#{left.id}?embed=1")

    refute has_element?(lv, "#split-view-button")
    refute has_element?(lv, "#header-page-title")
    assert has_element?(lv, "#canvas-tabs")
    refute html =~ ~s|href="/templates"|
  end

  test "without a second canvas the right pane is a picker", %{
    conn: conn,
    left: left,
    right: right
  } do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{left.id}/beside")

    assert has_element?(lv, ~s|#split-frame-left-#{left.id}[src="/canvas/#{left.id}?embed=1"]|)
    assert has_element?(lv, "#split-pick-#{right.id}", "Research")
    assert has_element?(lv, "#split-pick-#{left.id}", "This canvas again")
    refute has_element?(lv, "#split-swap")
  end

  test "picking a canvas frames it beside the first", %{conn: conn, left: left, right: right} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{left.id}/beside")

    lv |> element("#split-pick-#{right.id}") |> render_click()

    assert_patch(lv, ~p"/canvas/#{left.id}/beside/#{right.id}")
    assert has_element?(lv, ~s|#split-frame-left-#{left.id}|)
    assert has_element?(lv, ~s|#split-frame-right-#{right.id}[src="/canvas/#{right.id}?embed=1"]|)
    assert has_element?(lv, ~s|#split-swap[href="/canvas/#{right.id}/beside/#{left.id}"]|)
    refute has_element?(lv, "#split-picker")
  end

  test "the pane switch picks the pane shown on narrow screens", %{
    conn: conn,
    left: left,
    right: right
  } do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{left.id}/beside/#{right.id}")

    assert has_element?(lv, "#split-switch-left[aria-selected=true]")
    lv |> element("#split-switch-right") |> render_click()
    assert has_element?(lv, "#split-switch-right[aria-selected=true]")
    assert has_element?(lv, "#split-left.hidden")
  end

  test "a canvas the user cannot open is not framed", %{conn: conn, left: left} do
    stranger = AccountsFixtures.user_fixture()

    {:ok, private} =
      Canvas.create_unstr_canvas(stranger.id, %{
        "name" => "Private",
        "cells" => Canvas.psc_cells()
      })

    assert {:error, {:live_redirect, %{to: to, flash: %{"error" => "Canvas not found"}}}} =
             live(conn, ~p"/canvas/#{left.id}/beside/#{private.id}")

    assert to == ~p"/canvas/#{left.id}/beside"
    {:ok, lv, _html} = live(conn, to)
    refute has_element?(lv, "#split-frame-right-#{private.id}")
    refute has_element?(lv, "#split-pick-#{private.id}")

    assert {:error, {:redirect, %{to: "/canvas"}}} =
             live(conn, ~p"/canvas/#{private.id}/beside")
  end
end
