defmodule Psc.Canvas.CanvasesTest do
  use Psc.DataCase, async: true

  alias Psc.Canvas
  alias Psc.Canvas.Canvases
  alias Psc.Canvas.WorkspaceCRDT, as: CRDT

  @bento %{
    "layout_mode" => "bento",
    "bento_columns" => 12,
    "card1" => %{
      "label" => "Card 1",
      "content" => "",
      "placement" => %{"x" => 0, "y" => 0, "w" => 6, "h" => 2}
    }
  }

  defp table do
    Canvas.psc_cells() |> Map.put("$name", "Plan")
  end

  describe "a workspace with one canvas" do
    test "lists the first canvas and has no $canvases key" do
      doc = table()
      assert [%{"id" => "main", "name" => "Canvas 1"}] = Canvases.list(doc)
      refute Canvases.multiple?(doc)
      assert Canvases.view(doc, "main") == doc
    end
  end

  describe "adding, renaming, moving and removing" do
    test "keeps the first board at the top level" do
      doc = Canvases.add(table(), "s1", "Research", @bento)

      assert Canvases.ids(doc) == ["main", "s1"]
      assert Canvases.name(doc, "s1") == "Research"
      assert Map.delete(doc, "$canvases") == table()
      assert Canvases.view(doc, "s1") == @bento
    end

    test "an existing id, a bad id and the limit are no-ops" do
      doc = Canvases.add(table(), "s1", "A", @bento)
      assert Canvases.add(doc, "s1", "B", %{}) == doc
      assert Canvases.add(doc, "Bad Id!", "B", %{}) == doc

      full =
        Enum.reduce(2..Canvases.max_canvases(), table(), fn n, acc ->
          Canvases.add(acc, "s#{n}", "", @bento)
        end)

      assert length(Canvases.ids(full)) == Canvases.max_canvases()
      assert Canvases.add(full, "extra", "", @bento) == full
    end

    test "blank names fall back to a numbered name" do
      doc = Canvases.add(table(), "s1", "  ", @bento)
      assert Canvases.name(doc, "s1") == "Canvas 2"
      assert Canvases.rename(doc, "s1", "   ") == doc
      assert doc |> Canvases.rename("s1", "Ideas") |> Canvases.name("s1") == "Ideas"
    end

    test "moving swaps neighbours and stops at the ends" do
      doc = table() |> Canvases.add("a", "A", @bento) |> Canvases.add("b", "B", @bento)

      assert doc |> Canvases.move("b", -1) |> Canvases.ids() == ["main", "b", "a"]
      assert doc |> Canvases.move("main", 1) |> Canvases.ids() == ["a", "main", "b"]
      assert Canvases.move(doc, "b", 1) == doc
    end

    test "the first canvas cannot be removed; removing the last extra drops $canvases" do
      doc = Canvases.add(table(), "s1", "A", @bento)

      assert Canvases.remove(doc, "main") == doc
      assert Canvases.remove(doc, "s1") == table()
    end
  end

  describe "views and shared keys" do
    test "a canvas's view carries the workspace title in and writes it back" do
      shared = CRDT.workspace_shared_keys()
      doc = Canvases.add(table(), "s1", "A", @bento)

      view = Canvases.view(doc, "s1", shared)
      assert view["$name"] == "Plan"

      doc = Canvases.put_view(doc, "s1", Map.put(view, "$name", "Renamed"), shared)
      assert doc["$name"] == "Renamed"
      refute Map.has_key?(Canvases.view(doc, "s1"), "$name")
    end

    test "map_boards rebuilds every board and keeps names and order" do
      doc = table() |> Canvases.add("s1", "A", @bento) |> Canvases.move("s1", -1)
      mapped = Canvases.map_boards(doc, &Map.put(&1, "seen", true))

      assert Canvases.ids(mapped) == ["s1", "main"]
      assert mapped["seen"]
      assert Canvases.view(mapped, "s1")["seen"]
    end
  end

  describe "operations" do
    test "a tagged operation edits only its canvas" do
      doc = CRDT.apply_operation(add_canvas_op("s1"), table())

      op = %{
        "type" => "update_cell",
        "canvas" => "s1",
        "cell_key" => "card1",
        "field" => "content",
        "value" => "Hello"
      }

      doc = CRDT.apply_operation(op, doc)
      assert Canvases.view(doc, "s1")["card1"]["content"] == "Hello"
      refute Map.has_key?(doc, "card1")
    end

    test "an untagged operation still edits the first board" do
      doc = CRDT.apply_operation(add_canvas_op("s1"), table())

      op = %{
        "type" => "update_cell",
        "cell_key" => "problem",
        "field" => "content",
        "value" => "X"
      }

      doc = CRDT.apply_operation(op, doc)
      assert doc["problem"]["content"] == "X"
      assert Canvases.exists?(doc, "s1")
    end

    test "a board operation for a missing canvas does nothing" do
      op = %{
        "type" => "update_cell",
        "canvas" => "gone",
        "cell_key" => "a",
        "field" => "f",
        "value" => "v"
      }

      assert CRDT.apply_operation(op, table()) == table()
    end

    test "a workspace operation tagged with a canvas applies to the workspace" do
      doc = CRDT.apply_operation(add_canvas_op("s1"), table())

      doc =
        CRDT.apply_operation(%{"type" => "update_name", "canvas" => "s1", "value" => "New"}, doc)

      assert doc["$name"] == "New"
      refute Map.has_key?(Canvases.view(doc, "s1"), "$name")
    end

    test "rename, move and remove are operations too" do
      doc =
        table()
        |> then(&CRDT.apply_operation(add_canvas_op("s1"), &1))
        |> then(
          &CRDT.apply_operation(%{"type" => "rename_canvas", "id" => "s1", "name" => "B"}, &1)
        )
        |> then(&CRDT.apply_operation(%{"type" => "move_canvas", "id" => "s1", "step" => -1}, &1))

      assert Canvases.list(doc) == [
               %{"id" => "s1", "name" => "B"},
               %{"id" => "main", "name" => "Canvas 1"}
             ]

      assert CRDT.apply_operation(%{"type" => "remove_canvas", "id" => "s1"}, doc) == table()
    end
  end

  describe "persistence" do
    test "a workspace saves and validates every canvas" do
      user = Psc.AccountsFixtures.user_fixture()
      {:ok, canvas} = Canvas.create_workspace(user.id, %{"name" => "Plan", "cells" => table()})

      doc = Canvases.add(table(), "s1", "Board", @bento)
      assert {:ok, _} = Canvas.save_workspace_content_to_db(canvas.id, doc)
      assert Canvases.ids(Canvas.get_workspace_content(canvas.id)) == ["main", "s1"]

      broken =
        Canvases.add(table(), "s2", "Broken", %{"layout_mode" => "bento", "bento_columns" => 99})

      changeset = Psc.Canvas.Workspace.changeset(canvas, %{"cells" => broken})
      refute changeset.valid?
      assert {"Broken: " <> _, _} = changeset.errors[:cells]
    end
  end

  # Maps and events written before sheets were renamed to canvases (ADR-045).
  describe "data from before the rename" do
    defp legacy_doc do
      Map.put(table(), "$sheets", %{
        "order" => ["main", "s1"],
        "names" => %{"main" => "Sheet 1", "s1" => "Research"},
        "data" => %{"s1" => @bento}
      })
    end

    test "a $sheets map is read as canvases" do
      doc = legacy_doc()

      assert [%{"id" => "main", "name" => "Sheet 1"}, %{"id" => "s1", "name" => "Research"}] =
               Canvases.list(doc)

      assert Canvases.view(doc, "s1") == @bento
      assert Canvases.view(doc, "main") == table()
      assert :ok = Canvases.validate(doc, &Psc.Canvas.Structure.validate/1)
    end

    test "the next write stores $canvases and drops $sheets" do
      doc = Canvases.rename(legacy_doc(), "s1", "Notes")

      refute Map.has_key?(doc, "$sheets")
      assert doc["$canvases"]["names"]["s1"] == "Notes"
      assert Canvases.view(doc, "s1") == @bento

      doc = Canvases.put_view(legacy_doc(), "main", table())
      refute Map.has_key?(doc, "$sheets")
      assert Canvases.ids(doc) == ["main", "s1"]
    end

    test "old events replay under the new names" do
      doc =
        [
          %{"type" => "add_sheet", "id" => "s1", "name" => "A", "board" => @bento},
          %{
            "type" => "update_cell",
            "sheet" => "s1",
            "cell_key" => "card1",
            "field" => "content",
            "value" => "hi"
          },
          %{"type" => "rename_sheet", "id" => "s1", "name" => "B"},
          %{"type" => "move_sheet", "id" => "s1", "step" => -1}
        ]
        |> Enum.reduce(table(), &CRDT.apply_operation/2)

      assert Canvases.ids(doc) == ["s1", "main"]
      assert Canvases.name(doc, "s1") == "B"
      assert get_in(Canvases.view(doc, "s1"), ["card1", "content"]) == "hi"
      assert Map.delete(doc, "$canvases") == table()

      doc = CRDT.apply_operation(%{"type" => "remove_sheet", "id" => "s1"}, doc)
      assert doc == table()
    end

    test "an old tag scopes edit statistics and the touch map like the new one" do
      op = %{"sheet" => "s1", "type" => "update_cell"}
      assert Canvases.operation_canvas(op) == "s1"
      assert Canvases.operation_canvas(%{"canvas" => "s1"}) == "s1"
      assert Canvases.operation_canvas(%{"type" => "update_cell"}) == nil
    end
  end

  defp add_canvas_op(id),
    do: %{"type" => "add_canvas", "id" => id, "name" => "A", "board" => @bento}
end
