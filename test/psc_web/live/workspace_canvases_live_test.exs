defmodule PscWeb.WorkspaceCanvasesLiveTest do
  use PscWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias Psc.Canvas
  alias Psc.Canvas.Canvases

  setup :register_and_log_in_user

  setup %{user: user} do
    {:ok, canvas} =
      Canvas.create_workspace(user.id, %{"name" => "Plan", "cells" => Canvas.psc_cells()})

    %{canvas: canvas}
  end

  defp add_canvas(lv, mode) do
    lv |> element("#canvas-info-add-#{mode}") |> render_click()
  end

  defp saved_doc(lv, canvas) do
    send(lv.pid, :idle_save)
    _ = render(lv)
    Canvas.get_workspace_content(canvas.id)
  end

  test "the editor has no canvas bar with one canvas; Info manages them", %{
    conn: conn,
    canvas: canvas
  } do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")

    refute has_element?(lv, "#canvas-bar")
    refute has_element?(lv, "#canvas-bar-add")
    assert has_element?(lv, "#canvas-grid")
    assert has_element?(lv, "#canvas-info-canvas-main", "Table")
    assert has_element?(lv, "#canvas-info-add-bento")
    refute has_element?(lv, "#canvas-info-remove-main")
  end

  test "with several canvases the editor bar only switches", %{conn: conn, canvas: canvas} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
    add_canvas(lv, "bento")

    assert has_element?(lv, "#canvas-bar-tab-main")
    refute has_element?(lv, "#canvas-bar-add")
    refute has_element?(lv, "[id^=canvas-bar-menu-]")
  end

  test "adding a bento canvas switches to it and leaves the table alone", %{
    conn: conn,
    canvas: canvas
  } do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")

    add_canvas(lv, "bento")

    assert has_element?(lv, "#canvas-bar-tab-main", "Canvas 1")
    assert has_element?(lv, "[id^=canvas-bar-tab-s][aria-selected=true]", "Canvas 2")
    assert has_element?(lv, "#canvas-bento")
    assert has_element?(lv, "#bento-card-card1")
    refute has_element?(lv, "#canvas-grid")

    lv |> element("#canvas-bar-tab-main") |> render_click()
    assert has_element?(lv, "#canvas-grid")
    refute has_element?(lv, "#canvas-bento")
  end

  test "an edit on a canvas lands on that canvas only and is saved", %{conn: conn, canvas: canvas} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
    add_canvas(lv, "bento")

    render_change(lv, "update_cell", %{"cell_key" => "card1", "values" => %{"content" => "Hello"}})

    # The event log carries the canvas, so a replay reaches the same state.
    [add, edit] = Enum.map(Psc.Canvas.WorkspaceCRDT.load_events(canvas.id), & &1.operation)
    assert add["type"] == "add_canvas"
    assert edit["canvas"] == add["id"]

    assert Canvas.get_workspace_content(canvas.id)
           |> Canvases.view(add["id"])
           |> get_in(["card1", "content"]) == "Hello"

    doc = saved_doc(lv, canvas)
    assert Canvases.view(doc, add["id"])["card1"]["content"] == "Hello"
    refute Map.has_key?(doc, "card1")
    assert doc["problem"] == Canvas.psc_cells()["problem"]
  end

  test "renaming, moving and removing a canvas", %{conn: conn, canvas: canvas} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
    add_canvas(lv, "table")
    [_main, id] = Canvases.ids(saved_doc(lv, canvas))

    lv |> element("#canvas-info-rename-#{id}") |> render_click()
    refute has_element?(lv, "#canvas-bar-rename-form")
    lv |> form("#canvas-info-rename-form", %{"name" => "Research"}) |> render_submit()
    assert has_element?(lv, "#canvas-bar-tab-#{id}", "Research")
    assert has_element?(lv, "#canvas-info-canvas-#{id}", "Research")

    lv |> element("#canvas-info-move-up-#{id}") |> render_click()
    assert Canvases.ids(saved_doc(lv, canvas)) == [id, "main"]

    lv |> element("#canvas-info-remove-#{id}") |> render_click()
    assert Canvases.ids(saved_doc(lv, canvas)) == ["main"]
    refute has_element?(lv, "[id^=canvas-bar-tab-]")
    assert has_element?(lv, "#canvas-grid")
  end

  test "Info's Edit button opens that canvas in the editor with structure editing on", %{
    conn: conn,
    canvas: canvas
  } do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}?tab=info")
    add_canvas(lv, "bento")
    lv |> element("#canvas-bar-tab-main") |> render_click()
    [_main, id] = Canvases.ids(saved_doc(lv, canvas))

    lv |> element("#canvas-info-edit-#{id}") |> render_click()

    assert_patch(lv, ~p"/canvas/#{canvas.id}?tab=editor")
    assert has_element?(lv, "#canvas-bar-tab-#{id}[aria-selected=true]")
    assert has_element?(lv, "#canvas-bento")
    assert has_element?(lv, "#edit-layout-toggle[aria-pressed=true]")
  end

  describe "two canvases side by side" do
    test "the editor tab can fill both panes, each with its own canvas", %{
      conn: conn,
      canvas: canvas
    } do
      {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
      add_canvas(lv, "bento")
      render_click(lv, "select_canvas", %{"id" => "main"})
      [_main, id] = Canvases.ids(saved_doc(lv, canvas))

      render_hook(lv, "toggle_split", %{})
      render_hook(lv, "select_tab", %{"tab" => "editor", "pane" => "split"})
      assert_patch(lv, ~p"/canvas/#{canvas.id}?tab=editor&split=editor")

      # The left pane keeps the plain ids; the right one opens on the next canvas.
      assert has_element?(lv, "#canvas-panel-editor[data-pane='primary']:not(.hidden)")
      assert has_element?(lv, "#canvas-panel-editor-beside[data-pane='split']")
      assert has_element?(lv, "#canvas-bar-tab-main[aria-selected=true]")
      assert has_element?(lv, "#beside-canvas-bar-tab-#{id}[aria-selected=true]")
      assert has_element?(lv, "#canvas-grid")
      assert has_element?(lv, "#beside-canvas-bento")
      assert has_element?(lv, "#canvas-tab-editor[data-pane-badge='LR']")

      # Each pane switches on its own.
      render_click(lv, "select_canvas", %{"id" => "main", "board_pane" => "split"})
      assert has_element?(lv, "#beside-canvas-bar-tab-main[aria-selected=true]")
      assert has_element?(lv, "#beside-canvas-grid")
      render_click(lv, "select_canvas", %{"id" => id, "board_pane" => "primary"})
      assert has_element?(lv, "#canvas-bar-tab-#{id}[aria-selected=true]")
      assert has_element?(lv, "#canvas-bento")
    end

    test "an edit lands on the canvas of the pane it came from", %{conn: conn, canvas: canvas} do
      {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
      add_canvas(lv, "bento")
      render_click(lv, "select_canvas", %{"id" => "main"})
      [_main, id] = Canvases.ids(saved_doc(lv, canvas))
      {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}?tab=editor&split=editor")

      render_change(lv, "update_cell", %{
        "cell_key" => "card1",
        "values" => %{"content" => "Right"},
        "board_pane" => "split"
      })

      render_hook(lv, "update_cell", %{
        "cell_key" => "problem",
        "field" => "content",
        "value" => "Left",
        "board_pane" => "primary"
      })

      doc = saved_doc(lv, canvas)
      assert Canvases.view(doc, id)["card1"]["content"] == "Right"
      assert Canvases.view(doc, "main")["problem"]["content"] == "Left"
      refute Map.has_key?(doc, "card1")

      # Structure editing is per pane.
      render_click(lv, "toggle_structure", %{"board_pane" => "split"})
      assert has_element?(lv, "#beside-edit-layout-toggle[aria-pressed=true]")
      assert has_element?(lv, "#edit-structure-toggle[aria-pressed=false]")
    end

    test "closing one pane keeps the canvas of the pane that stays", %{
      conn: conn,
      canvas: canvas
    } do
      {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
      add_canvas(lv, "bento")
      render_click(lv, "select_canvas", %{"id" => "main"})
      {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}?tab=editor&split=editor")

      render_hook(lv, "select_tab", %{"tab" => "agent", "pane" => "primary"})
      assert_patch(lv, ~p"/canvas/#{canvas.id}?tab=agent&split=editor")

      refute has_element?(lv, "#canvas-panel-editor-beside")
      assert has_element?(lv, "#canvas-panel-editor[data-pane='split']")
      assert has_element?(lv, "#canvas-bento")
    end
  end

  test "another editor's canvases arrive live", %{conn: conn, canvas: canvas} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
    {:ok, other, _html} = live(conn, ~p"/canvas/#{canvas.id}")

    add_canvas(other, "bento")
    assert has_element?(lv, "[id^=canvas-bar-tab-s]", "Canvas 2")
    # Still on the first canvas: the other editor's switch is its own.
    assert has_element?(lv, "#canvas-bar-tab-main[aria-selected=true]")
    assert has_element?(lv, "#canvas-grid")
  end

  test "loading an older version brings its canvases back", %{conn: conn, canvas: canvas} do
    {:ok, lv, _html} = live(conn, ~p"/canvas/#{canvas.id}")
    [root] = Canvas.list_pivots(canvas.id)

    add_canvas(lv, "bento")
    _ = saved_doc(lv, canvas)
    assert has_element?(lv, "#canvas-bento")

    {:ok, operation} = Canvas.load_pivot(canvas.id, root)
    send(lv.pid, {:operation, -1, "elsewhere", operation, 0})

    refute has_element?(lv, "[id^=canvas-bar-tab-]")
    assert has_element?(lv, "#canvas-grid")
  end
end
