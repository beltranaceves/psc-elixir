defmodule PscWeb.TemplateCanvasesDesignerTest do
  use PscWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias Psc.Canvas
  alias Psc.Canvas.Canvases
  alias Psc.Canvas.Structure

  setup :register_and_log_in_user

  defp save(view, name) do
    view
    |> form("#template-form", %{"name" => name, "description" => ""})
    |> render_submit()

    assert_redirect(view, ~p"/templates")
  end

  defp find(user, name), do: Canvas.list_templates(user) |> Enum.find(&(&1.name == name))

  test "a template gains a bento canvas beside its table and saves both", %{
    conn: conn,
    user: user
  } do
    {:ok, view, _html} = live(conn, ~p"/templates/new")

    assert has_element?(view, "#canvas-bar-add", "Add canvas")
    view |> element("button[phx-click='add_column']") |> render_click()
    view |> element("button[phx-click='add_row']") |> render_click()

    view |> element("#canvas-bar-add-bento") |> render_click()
    assert has_element?(view, "#designer-bento")
    assert has_element?(view, "#bento-card-card1")
    assert has_element?(view, "[id^=canvas-bar-tab-s][aria-selected=true]", "Canvas 2")

    view |> element("#designer-add-card") |> render_click()
    assert has_element?(view, "#bento-card-card2")

    # Back on the first canvas the table is untouched.
    view |> element("#canvas-bar-tab-main") |> render_click()
    refute has_element?(view, "#designer-bento")
    assert render(view) =~ "1 columns × 1 rows"

    save(view, "Canvases #{user.id}")

    template = find(user, "Canvases #{user.id}")
    assert [_main, id] = Canvases.ids(template.layout_map)
    assert Structure.mode(template.layout_map) == :table
    board = Canvases.view(template.layout_map, id)
    assert Structure.mode(board) == :bento
    assert Enum.map(Structure.cards(board), & &1.key) == ["card1", "card2"]
    # The notes stay on the template, not on the canvas.
    refute Map.has_key?(board, "notes")
    assert Map.has_key?(template.layout_map, "notes_mode")
  end

  test "notes edited from another canvas stay the template's", %{conn: conn, user: user} do
    {:ok, view, _html} = live(conn, ~p"/templates/new")
    view |> element("button[phx-click='add_column']") |> render_click()
    view |> element("button[phx-click='add_row']") |> render_click()

    view |> element("#canvas-bar-add-image") |> render_click()
    view |> element("button[phx-click='add_note']") |> render_click()

    save(view, "Notes #{user.id}")

    template = find(user, "Notes #{user.id}")
    assert [_note] = template.layout_map["notes"]
    [_main, id] = Canvases.ids(template.layout_map)
    refute Map.has_key?(Canvases.view(template.layout_map, id), "notes")
  end

  test "canvases can be renamed, moved and removed", %{conn: conn, user: user} do
    {:ok, view, _html} = live(conn, ~p"/templates/new?mode=bento")
    view |> element("#canvas-bar-add-table") |> render_click()

    # An empty table cannot be saved; the error names the canvas.
    view
    |> form("#template-form", %{"name" => "Moved #{user.id}", "description" => ""})
    |> render_submit()

    assert render(view) =~ "Canvas 2:"

    view |> element("button[phx-click='add_column']") |> render_click()
    view |> element("button[phx-click='add_row']") |> render_click()

    view |> element("#canvas-bar-rename") |> render_click()
    view |> form("#canvas-bar-rename-form", %{"name" => "Matrix"}) |> render_submit()
    view |> element("#canvas-bar-move-left") |> render_click()

    assert [{_id, "Matrix"}, {"main", "Canvas 1"}] = canvases_on(view)

    view |> element("#canvas-bar-tab-main") |> render_click()
    view |> element("#canvas-bar-add-bento") |> render_click()
    assert length(canvases_on(view)) == 3
    view |> element("#canvas-bar-remove") |> render_click()
    assert length(canvases_on(view)) == 2

    save(view, "Moved #{user.id}")
    template = find(user, "Moved #{user.id}")
    assert [first, "main"] = Canvases.ids(template.layout_map)
    assert Canvases.name(template.layout_map, first) == "Matrix"
  end

  test "a workspace made from the template gets every canvas", %{user: user} do
    bento = Canvas.bento_layout_map() |> Map.drop(["notes_mode"])

    {:ok, template} =
      Canvas.create_template(user.id, %{
        "name" => "Two boards",
        "layout_map" =>
          Canvas.psc_layout_map()
          |> Canvases.add("s1", "Board", bento)
      })

    {:ok, canvas} = Canvas.instantiate_template(template, user.id)
    doc = Canvas.get_workspace_content(canvas.id)

    assert Canvases.list(doc) == [
             %{"id" => "main", "name" => "Canvas 1"},
             %{"id" => "s1", "name" => "Board"}
           ]

    board = Canvases.view(doc, "s1")
    assert Structure.mode(board) == :bento
    # A canvas cell holds values, not the template's field definitions.
    assert board["big_picture"]["content"] == ""
    refute Map.has_key?(board["big_picture"], "defaults")
  end

  # The canvas tabs in page order, as {id, name}.
  defp canvases_on(view) do
    Regex.scan(~r/id="canvas-bar-tab-([^"]+)"[^>]*>\s*([^<]*?)\s*</, render(view),
      capture: :all_but_first
    )
    |> Enum.map(fn [id, name] -> {id, name} end)
  end
end
