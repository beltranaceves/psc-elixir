defmodule Psc.Canvas.SheetsTest do
  use Psc.DataCase, async: true

  alias Psc.Canvas
  alias Psc.Canvas.Sheets
  alias Psc.Canvas.UnstrCanvasCRDT, as: CRDT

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

  describe "a canvas with one sheet" do
    test "lists the first sheet and has no $sheets key" do
      doc = table()
      assert [%{"id" => "main", "name" => "Sheet 1"}] = Sheets.list(doc)
      refute Sheets.multiple?(doc)
      assert Sheets.view(doc, "main") == doc
    end
  end

  describe "adding, renaming, moving and removing" do
    test "keeps the first board at the top level" do
      doc = Sheets.add(table(), "s1", "Research", @bento)

      assert Sheets.ids(doc) == ["main", "s1"]
      assert Sheets.name(doc, "s1") == "Research"
      assert Map.delete(doc, "$sheets") == table()
      assert Sheets.view(doc, "s1") == @bento
    end

    test "an existing id, a bad id and the limit are no-ops" do
      doc = Sheets.add(table(), "s1", "A", @bento)
      assert Sheets.add(doc, "s1", "B", %{}) == doc
      assert Sheets.add(doc, "Bad Id!", "B", %{}) == doc

      full =
        Enum.reduce(2..Sheets.max_sheets(), table(), fn n, acc ->
          Sheets.add(acc, "s#{n}", "", @bento)
        end)

      assert length(Sheets.ids(full)) == Sheets.max_sheets()
      assert Sheets.add(full, "extra", "", @bento) == full
    end

    test "blank names fall back to a numbered name" do
      doc = Sheets.add(table(), "s1", "  ", @bento)
      assert Sheets.name(doc, "s1") == "Sheet 2"
      assert Sheets.rename(doc, "s1", "   ") == doc
      assert doc |> Sheets.rename("s1", "Ideas") |> Sheets.name("s1") == "Ideas"
    end

    test "moving swaps neighbours and stops at the ends" do
      doc = table() |> Sheets.add("a", "A", @bento) |> Sheets.add("b", "B", @bento)

      assert doc |> Sheets.move("b", -1) |> Sheets.ids() == ["main", "b", "a"]
      assert doc |> Sheets.move("main", 1) |> Sheets.ids() == ["a", "main", "b"]
      assert Sheets.move(doc, "b", 1) == doc
    end

    test "the first sheet cannot be removed; removing the last extra drops $sheets" do
      doc = Sheets.add(table(), "s1", "A", @bento)

      assert Sheets.remove(doc, "main") == doc
      assert Sheets.remove(doc, "s1") == table()
    end
  end

  describe "views and shared keys" do
    test "a sheet's view carries the canvas title in and writes it back" do
      shared = CRDT.canvas_shared_keys()
      doc = Sheets.add(table(), "s1", "A", @bento)

      view = Sheets.view(doc, "s1", shared)
      assert view["$name"] == "Plan"

      doc = Sheets.put_view(doc, "s1", Map.put(view, "$name", "Renamed"), shared)
      assert doc["$name"] == "Renamed"
      refute Map.has_key?(Sheets.view(doc, "s1"), "$name")
    end

    test "map_boards rebuilds every board and keeps names and order" do
      doc = table() |> Sheets.add("s1", "A", @bento) |> Sheets.move("s1", -1)
      mapped = Sheets.map_boards(doc, &Map.put(&1, "seen", true))

      assert Sheets.ids(mapped) == ["s1", "main"]
      assert mapped["seen"]
      assert Sheets.view(mapped, "s1")["seen"]
    end
  end

  describe "operations" do
    test "a tagged operation edits only its sheet" do
      doc = CRDT.apply_operation(add_sheet_op("s1"), table())

      op = %{
        "type" => "update_cell",
        "sheet" => "s1",
        "cell_key" => "card1",
        "field" => "content",
        "value" => "Hello"
      }

      doc = CRDT.apply_operation(op, doc)
      assert Sheets.view(doc, "s1")["card1"]["content"] == "Hello"
      refute Map.has_key?(doc, "card1")
    end

    test "an untagged operation still edits the first board" do
      doc = CRDT.apply_operation(add_sheet_op("s1"), table())

      op = %{
        "type" => "update_cell",
        "cell_key" => "problem",
        "field" => "content",
        "value" => "X"
      }

      doc = CRDT.apply_operation(op, doc)
      assert doc["problem"]["content"] == "X"
      assert Sheets.exists?(doc, "s1")
    end

    test "a board operation for a missing sheet does nothing" do
      op = %{
        "type" => "update_cell",
        "sheet" => "gone",
        "cell_key" => "a",
        "field" => "f",
        "value" => "v"
      }

      assert CRDT.apply_operation(op, table()) == table()
    end

    test "a canvas operation tagged with a sheet applies to the canvas" do
      doc = CRDT.apply_operation(add_sheet_op("s1"), table())

      doc =
        CRDT.apply_operation(%{"type" => "update_name", "sheet" => "s1", "value" => "New"}, doc)

      assert doc["$name"] == "New"
      refute Map.has_key?(Sheets.view(doc, "s1"), "$name")
    end

    test "rename, move and remove are operations too" do
      doc =
        table()
        |> then(&CRDT.apply_operation(add_sheet_op("s1"), &1))
        |> then(
          &CRDT.apply_operation(%{"type" => "rename_sheet", "id" => "s1", "name" => "B"}, &1)
        )
        |> then(&CRDT.apply_operation(%{"type" => "move_sheet", "id" => "s1", "step" => -1}, &1))

      assert Sheets.list(doc) == [
               %{"id" => "s1", "name" => "B"},
               %{"id" => "main", "name" => "Sheet 1"}
             ]

      assert CRDT.apply_operation(%{"type" => "remove_sheet", "id" => "s1"}, doc) == table()
    end
  end

  describe "persistence" do
    test "a canvas saves and validates every sheet" do
      user = Psc.AccountsFixtures.user_fixture()
      {:ok, canvas} = Canvas.create_unstr_canvas(user.id, %{"name" => "Plan", "cells" => table()})

      doc = Sheets.add(table(), "s1", "Board", @bento)
      assert {:ok, _} = Canvas.save_unstr_canvas_content_to_db(canvas.id, doc)
      assert Sheets.ids(Canvas.get_unstr_canvas_content(canvas.id)) == ["main", "s1"]

      broken =
        Sheets.add(table(), "s2", "Broken", %{"layout_mode" => "bento", "bento_columns" => 99})

      changeset = Psc.Canvas.UnstrCanvas.changeset(canvas, %{"cells" => broken})
      refute changeset.valid?
      assert {"Broken: " <> _, _} = changeset.errors[:cells]
    end
  end

  defp add_sheet_op(id),
    do: %{"type" => "add_sheet", "id" => id, "name" => "A", "board" => @bento}
end
