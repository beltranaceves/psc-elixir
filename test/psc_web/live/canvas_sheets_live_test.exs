defmodule PscWeb.CanvasSheetsLiveTest do
  use PscWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias Psc.Canvas
  alias Psc.Canvas.Sheets

  setup :register_and_log_in_user

  setup %{user: user} do
    {:ok, canvas} =
      Canvas.create_unstr_canvas(user.id, %{"name" => "Plan", "cells" => Canvas.psc_cells()})

    %{canvas: canvas}
  end

  defp add_sheet(lv, mode) do
    lv |> element("#sheet-add-#{mode}") |> render_click()
  end

  defp saved_doc(lv, canvas) do
    send(lv.pid, :idle_save)
    _ = render(lv)
    Canvas.get_unstr_canvas_content(canvas.id)
  end

  test "a canvas with one sheet shows only the add button", %{conn: conn, canvas: canvas} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")

    assert has_element?(lv, "#sheet-add", "Add sheet")
    refute has_element?(lv, "[id^=sheet-tab-]")
    assert has_element?(lv, "#canvas-grid")
  end

  test "adding a bento sheet switches to it and leaves the table alone", %{
    conn: conn,
    canvas: canvas
  } do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")

    add_sheet(lv, "bento")

    assert has_element?(lv, "#sheet-tab-main", "Sheet 1")
    assert has_element?(lv, "[id^=sheet-tab-s][aria-selected=true]", "Sheet 2")
    assert has_element?(lv, "#canvas-bento")
    assert has_element?(lv, "#bento-card-card1")
    refute has_element?(lv, "#canvas-grid")

    lv |> element("#sheet-tab-main") |> render_click()
    assert has_element?(lv, "#canvas-grid")
    refute has_element?(lv, "#canvas-bento")
  end

  test "an edit on a sheet lands on that sheet only and is saved", %{conn: conn, canvas: canvas} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
    add_sheet(lv, "bento")

    render_change(lv, "update_cell", %{"cell_key" => "card1", "values" => %{"content" => "Hello"}})

    # The event log carries the sheet, so a replay reaches the same state.
    [add, edit] = Enum.map(Psc.Canvas.UnstrCanvasCRDT.load_events(canvas.id), & &1.operation)
    assert add["type"] == "add_sheet"
    assert edit["sheet"] == add["id"]

    assert Canvas.get_unstr_canvas_content(canvas.id)
           |> Sheets.view(add["id"])
           |> get_in(["card1", "content"]) == "Hello"

    doc = saved_doc(lv, canvas)
    assert Sheets.view(doc, add["id"])["card1"]["content"] == "Hello"
    refute Map.has_key?(doc, "card1")
    assert doc["problem"] == Canvas.psc_cells()["problem"]
  end

  test "renaming, moving and removing a sheet", %{conn: conn, canvas: canvas} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
    add_sheet(lv, "table")
    [_main, id] = Sheets.ids(saved_doc(lv, canvas))

    lv |> element("#sheet-rename") |> render_click()
    lv |> form("#sheet-rename-form", %{"name" => "Research"}) |> render_submit()
    assert has_element?(lv, "#sheet-tab-#{id}", "Research")

    lv |> element("#sheet-move-left") |> render_click()
    assert Sheets.ids(saved_doc(lv, canvas)) == [id, "main"]

    lv |> element("#sheet-remove") |> render_click()
    assert Sheets.ids(saved_doc(lv, canvas)) == ["main"]
    refute has_element?(lv, "[id^=sheet-tab-]")
    assert has_element?(lv, "#canvas-grid")
  end

  test "another editor's sheets arrive live", %{conn: conn, canvas: canvas} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
    {:ok, other, _html} = live(conn, ~p"/canvas/#{canvas.id}")

    add_sheet(other, "bento")
    assert has_element?(lv, "[id^=sheet-tab-s]", "Sheet 2")
    # Still on the first sheet: the other editor's switch is its own.
    assert has_element?(lv, "#sheet-tab-main[aria-selected=true]")
    assert has_element?(lv, "#canvas-grid")
  end

  test "loading an older version brings its sheets back", %{conn: conn, canvas: canvas} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
    [root] = Canvas.list_pivots(canvas.id)

    add_sheet(lv, "bento")
    _ = saved_doc(lv, canvas)
    assert has_element?(lv, "#canvas-bento")

    {:ok, operation} = Canvas.load_pivot(canvas.id, root)
    send(lv.pid, {:operation, -1, "elsewhere", operation, 0})

    refute has_element?(lv, "[id^=sheet-tab-]")
    assert has_element?(lv, "#canvas-grid")
  end
end
