defmodule Psc.Canvas.WorkspaceCRDT do
  @moduledoc """
  CRDT-like state application for workspace `cells` maps.

  Operations are plain maps describing what to update:

    * `%{"type" => "update_cell", "cell_key" => key, "field" => field, "value" => value}`
    * `%{"type" => "update_name", "value" => value}`
    * `%{"type" => "update_description", "value" => value}`

  Structure operations (authored by any participant, applied by every client) carry their ids and
  labels inside the payload, so applying the events in sequence order always reaches the
  same state:

    * `%{"type" => "add_row", "id" => id, "label" => label}` (and `add_column`)
    * `%{"type" => "remove_row", "id" => id}` (and `remove_column`) — idempotent
    * `%{"type" => "update_row_label", "id" => id, "label" => label}` (and `update_column_label`)
    * `%{"type" => "set_row_accent", "id" => id, "accent" => token}` (and `set_column_accent`)
    * `%{"type" => "update_cell_label", "cell_key" => key, "label" => label}`
    * `%{"type" => "update_cell_hint", "cell_key" => key, "hint" => hint}`
    * `%{"type" => "update_row_hint", "id" => id, "hint" => hint}` (and `update_column_hint`)
    * `%{"type" => "add_cell_field", "cell_key" => key, "field" => field}`
    * `%{"type" => "remove_cell_field", "cell_key" => key, "field" => field}`
    * `%{"type" => "update_cell_field_title", "cell_key" => key, "field" => field, "title" => title}`
    * `%{"type" => "add_card" | "remove_card" | "move_card" | "resize_card", ...}` — free-form cells
    * `%{"type" => "set_card_accent", "cell_key" => key, "accent" => token}`
    * `%{"type" => "set_cell_background", "cell_key" => key, "background" => token}` — any mode
    * `%{"type" => "set_bento_columns" | "set_bento_rows", ...}` — bento boards
    * `%{"type" => "set_backdrop", "backdrop" => %{"url" => ..., "fit" => ..., "alt" => ..., "aspect" => ...}}` — image boards
    * `%{"type" => "set_cell_kind", "cell_key" => key, "kind" => "card" | "text"}` — image cells
    * `%{"type" => "replace_cells", "cells" => cells}` — loading a version (keeps `$name`, `$description`, `$active_fulcrums`)
    * `%{"type" => "set_fulcrums", "fulcrums" => list}`, `%{"type" => "set_active_fulcrums", "ids" => ids}`
      and `%{"type" => "set_fulcrum_mode", "mode" => mode}`

  Canvases (`Psc.Canvas.Canvases`): a workspace can hold several canvases. Any
  board operation may carry `"canvas" => id`; it is then applied to that
  canvas's board (an operation for a canvas that no longer exists does nothing).
  Operations without one apply to the first canvas, as they always have. The
  canvases themselves are managed with:

    * `%{"type" => "add_canvas", "id" => id, "name" => name, "board" => board}`
    * `%{"type" => "rename_canvas", "id" => id, "name" => name}`
    * `%{"type" => "remove_canvas", "id" => id}`
    * `%{"type" => "move_canvas", "id" => id, "step" => -1 | 1}`

  Events written before the rename say `"sheet"` and `add_sheet`,
  `rename_sheet`, `remove_sheet`, `move_sheet`; they replay as the new names.

  State shape notes (kept consistent across editor, templates and replay):

    * Cell data lives at **flat top-level keys** (`cells[cell_key][field]`),
      matching the default PSC structure created by `create_workspace/2`
      and the shape produced by `Canvas.instantiate_template/2`.
    * The structure lives beside them: `cells["rows"]`, `cells["columns"]`
      and `cells["layout"]` (a matrix of cell keys, one row per entry).
    * The workspace title/description edited in the editor live under the
      reserved `"$name"` / `"$description"` keys (the editor reads these
      into its `@c_name` / `@c_desc` assigns).
  """

  alias Psc.Canvas.Canvases
  alias Psc.Canvas.Structure
  alias Psc.Canvas.WorkspaceEvent
  alias Psc.Repo
  import Ecto.Query

  @doc """
  The cell keys that are metadata, not content: the structure events refuse
  to add or remove them.

  The list lives in `Psc.Canvas.Structure` so the renderers, the reducer and
  the validators share one definition; `placement` and `accent` are how a
  bento card is drawn, never editable fields.
  """
  def reserved_cell_keys, do: Psc.Canvas.Structure.reserved_cell_keys()

  def load_events(workspace_id) do
    from(e in WorkspaceEvent,
      where: e.workspace_id == ^workspace_id,
      order_by: [asc: e.seq]
    )
    |> Repo.all()
  end

  # The workspace's title and description belong to it, not to a canvas.
  @workspace_shared ["$name", "$description"]

  # Operation types written before the rename (ADR-045).
  @legacy_types %{
    "add_sheet" => "add_canvas",
    "rename_sheet" => "rename_canvas",
    "remove_sheet" => "remove_canvas",
    "move_sheet" => "move_canvas"
  }

  @doc "The top-level keys a canvas's board view carries in from the workspace."
  def workspace_shared_keys, do: @workspace_shared

  @doc "Operations that act on the workspace as a whole, never on one canvas."
  def workspace_operation?(%{"type" => type}),
    do:
      type in ~w(update_name update_description replace_cells add_canvas rename_canvas remove_canvas move_canvas)

  def workspace_operation?(_operation), do: false

  def apply_operation(event, cells) when is_struct(event) do
    apply_operation(event.operation, cells)
  end

  def apply_operation(%{"sheet" => canvas} = op, cells) when is_binary(canvas) do
    op |> Map.delete("sheet") |> Map.put("canvas", canvas) |> apply_operation(cells)
  end

  def apply_operation(%{"type" => type} = op, cells) when is_map_key(@legacy_types, type) do
    apply_operation(%{op | "type" => Map.fetch!(@legacy_types, type)}, cells)
  end

  def apply_operation(%{"canvas" => canvas} = op, cells) when is_binary(canvas) do
    op = Map.delete(op, "canvas")

    if workspace_operation?(op),
      do: apply_operation(op, cells),
      else: Canvases.update(cells, canvas, @workspace_shared, &apply_operation(op, &1))
  end

  def apply_operation(
        %{"type" => "add_canvas", "id" => id, "board" => board} = op,
        cells
      )
      when is_map(board) do
    Canvases.add(cells, id, Map.get(op, "name", ""), board)
  end

  def apply_operation(%{"type" => "rename_canvas", "id" => id, "name" => name}, cells),
    do: Canvases.rename(cells, id, name)

  def apply_operation(%{"type" => "remove_canvas", "id" => id}, cells),
    do: Canvases.remove(cells, id)

  def apply_operation(%{"type" => "move_canvas", "id" => id, "step" => step}, cells)
      when step in [-1, 1],
      do: Canvases.move(cells, id, step)

  def apply_operation(
        %{"type" => "update_cell", "cell_key" => cell_key, "field" => field, "value" => value},
        cells
      ) do
    cell_data = cells[cell_key] || %{}
    updated_cell = Map.put(cell_data, field, value)
    Map.put(cells, cell_key, updated_cell)
  end

  def apply_operation(%{"type" => "update_name", "value" => value}, cells) do
    Map.put(cells, "$name", value)
  end

  def apply_operation(%{"type" => "update_description", "value" => value}, cells) do
    Map.put(cells, "$description", value)
  end

  ## Structure operations

  def apply_operation(%{"type" => "add_row", "id" => id} = op, cells) do
    rows = Map.get(cells, "rows", [])
    columns = Map.get(cells, "columns", [])
    layout = Map.get(cells, "layout", [])

    if Enum.any?(rows, &(&1["id"] == id)) do
      cells
    else
      ordered_keys = Enum.map(columns, &"#{id}_#{&1["id"]}")

      entries =
        ordered_keys
        |> Enum.zip(columns)
        |> Map.new(fn {key, col} ->
          {key, %{"row" => id, "column" => col["id"], "label" => key}}
        end)

      cells
      |> Map.put("rows", rows ++ [%{"id" => id, "label" => Map.get(op, "label", "")}])
      |> Map.put("layout", layout ++ [ordered_keys])
      |> put_new_cells(entries)
    end
  end

  def apply_operation(%{"type" => "add_column", "id" => id} = op, cells) do
    rows = Map.get(cells, "rows", [])
    columns = Map.get(cells, "columns", [])
    layout = Map.get(cells, "layout", [])

    if Enum.any?(columns, &(&1["id"] == id)) do
      cells
    else
      entries =
        rows
        |> Map.new(fn row ->
          key = "#{row["id"]}_#{id}"
          {key, %{"row" => row["id"], "column" => id, "label" => key}}
        end)

      # Every layout row gains the new key, in the row's own position at the end.
      new_layout =
        layout
        |> Enum.with_index()
        |> Enum.map(fn {row_keys, ri} ->
          case Enum.at(rows, ri) do
            %{"id" => row_id} -> row_keys ++ ["#{row_id}_#{id}"]
            _other -> row_keys
          end
        end)

      cells
      |> Map.put("columns", columns ++ [%{"id" => id, "label" => Map.get(op, "label", "")}])
      |> Map.put("layout", new_layout)
      |> put_new_cells(entries)
    end
  end

  def apply_operation(%{"type" => "remove_row", "id" => id}, cells) do
    rows = Map.get(cells, "rows", [])

    case Enum.find_index(rows, &(&1["id"] == id)) do
      nil ->
        cells

      ri ->
        cells
        |> Map.put("rows", List.delete_at(rows, ri))
        |> Map.put("layout", List.delete_at(Map.get(cells, "layout", []), ri))
        |> drop_cells_by("row", id)
    end
  end

  def apply_operation(%{"type" => "remove_column", "id" => id}, cells) do
    columns = Map.get(cells, "columns", [])

    case Enum.find_index(columns, &(&1["id"] == id)) do
      nil ->
        cells

      ci ->
        cells
        |> Map.put("columns", List.delete_at(columns, ci))
        |> Map.put("layout", Enum.map(Map.get(cells, "layout", []), &List.delete_at(&1, ci)))
        |> drop_cells_by("column", id)
    end
  end

  def apply_operation(%{"type" => "update_row_label", "id" => id, "label" => label}, cells) do
    update_structure_def(cells, "rows", id, fn row -> Map.put(row, "label", label) end)
  end

  def apply_operation(%{"type" => "update_column_label", "id" => id, "label" => label}, cells) do
    update_structure_def(cells, "columns", id, fn col -> Map.put(col, "label", label) end)
  end

  def apply_operation(%{"type" => "set_row_accent", "id" => id, "accent" => token}, cells) do
    if valid_accent?(token) do
      update_structure_def(cells, "rows", id, fn row -> Map.put(row, "accent", token) end)
    else
      cells
    end
  end

  def apply_operation(%{"type" => "set_column_accent", "id" => id, "accent" => token}, cells) do
    if valid_accent?(token) do
      update_structure_def(cells, "columns", id, fn col ->
        Map.put(col, "accent", token)
      end)
    else
      cells
    end
  end

  def apply_operation(
        %{"type" => "update_cell_label", "cell_key" => key, "label" => label},
        cells
      ) do
    update_cell_data(cells, key, fn cell -> Map.put(cell, "label", label) end)
  end

  # A hint is the tooltip explaining a cell, a row or a column. A blank one
  # removes the key; `Structure.put_hint/2` owns the length cap so every client
  # stores the same value.
  def apply_operation(%{"type" => "update_cell_hint", "cell_key" => key, "hint" => hint}, cells) do
    update_cell_data(cells, key, &Structure.put_hint(&1, hint))
  end

  def apply_operation(%{"type" => "update_row_hint", "id" => id, "hint" => hint}, cells) do
    update_structure_def(cells, "rows", id, &Structure.put_hint(&1, hint))
  end

  def apply_operation(%{"type" => "update_column_hint", "id" => id, "hint" => hint}, cells) do
    update_structure_def(cells, "columns", id, &Structure.put_hint(&1, hint))
  end

  def apply_operation(%{"type" => "add_cell_field", "cell_key" => key, "field" => field}, cells) do
    update_cell_data(cells, key, fn cell ->
      cond do
        field in reserved_cell_keys() ->
          cell

        Map.has_key?(cell, field) ->
          cell

        true ->
          cell
          |> Map.put(field, "")
          |> Map.put("titles", Map.put(cell["titles"] || %{}, field, ""))
          |> Map.put("field_order", Structure.field_names(cell) ++ [field])
      end
    end)
  end

  def apply_operation(
        %{"type" => "remove_cell_field", "cell_key" => key, "field" => field},
        cells
      ) do
    update_cell_data(cells, key, fn cell ->
      if field in reserved_cell_keys() do
        cell
      else
        titles = Map.delete(cell["titles"] || %{}, field)

        cell
        |> Map.delete(field)
        |> then(
          &if titles == %{}, do: Map.delete(&1, "titles"), else: Map.put(&1, "titles", titles)
        )
        |> then(fn updated ->
          if Map.has_key?(updated, "field_order") do
            Map.put(updated, "field_order", Structure.field_names(updated))
          else
            updated
          end
        end)
      end
    end)
  end

  def apply_operation(
        %{
          "type" => "update_cell_field_title",
          "cell_key" => key,
          "field" => field,
          "title" => title
        },
        cells
      ) do
    update_cell_data(cells, key, fn cell ->
      Map.put(cell, "titles", Map.put(cell["titles"] || %{}, field, title))
    end)
  end

  ## Bento and image operations
  #
  # Geometry is clamped inside `Psc.Canvas.Structure` so every client - and a
  # replay of the log - reaches exactly the same placement. A drag sends one
  # operation on release, never one per pointer move. A bento placement is in
  # grid units; an image placement is in percent of the backdrop.

  def apply_operation(
        %{"type" => "add_card", "cell_key" => key, "placement" => placement} = op,
        cells
      ) do
    Structure.add_card(cells, key, placement, op["label"], op["accent"], op["kind"])
  end

  def apply_operation(%{"type" => "add_card", "cell_key" => key} = op, cells) do
    Structure.add_card(cells, key, nil, op["label"], op["accent"], op["kind"])
  end

  def apply_operation(%{"type" => "remove_card", "cell_key" => key}, cells) do
    Structure.remove_card(cells, key)
  end

  def apply_operation(
        %{"type" => "move_card", "cell_key" => key, "x" => x, "y" => y},
        cells
      ) do
    Structure.move(cells, key, x, y)
  end

  def apply_operation(
        %{"type" => "resize_card", "cell_key" => key, "w" => w, "h" => h},
        cells
      ) do
    Structure.resize(cells, key, w, h)
  end

  def apply_operation(
        %{"type" => "set_card_accent", "cell_key" => key, "accent" => accent},
        cells
      ) do
    Structure.set_accent(cells, key, accent)
  end

  def apply_operation(
        %{"type" => "set_cell_background", "cell_key" => key, "background" => background},
        cells
      ) do
    Structure.set_background(cells, key, background)
  end

  def apply_operation(%{"type" => "set_bento_columns", "columns" => count}, cells) do
    Structure.set_columns(cells, count)
  end

  def apply_operation(%{"type" => "set_bento_rows", "rows" => count}, cells) do
    Structure.set_rows(cells, count)
  end

  ## Image board operations
  #
  # A cell's placement is a percentage of the backdrop and is clamped by
  # `Psc.Canvas.Structure`, so a replay on another client lands on the same
  # rectangle. The backdrop's URL, fit, alt and shape are validated there too.

  def apply_operation(%{"type" => "set_backdrop", "backdrop" => backdrop}, cells)
      when is_map(backdrop) do
    Structure.set_backdrop(cells, backdrop)
  end

  def apply_operation(
        %{"type" => "set_cell_kind", "cell_key" => key, "kind" => kind},
        cells
      ) do
    Structure.set_kind(cells, key, kind)
  end

  # Loading a version swaps the whole content for its snapshot. The canvas
  # keeps its current name, description, highlighted fulcrums and fulcrum
  # setting: those are settings and view choices, not content.
  @kept_on_replace ["$name", "$description", "$active_fulcrums", "fulcrum_mode"]

  def apply_operation(%{"type" => "replace_cells", "cells" => new_cells}, cells)
      when is_map(new_cells) do
    new_cells
    |> Map.drop(@kept_on_replace)
    |> Map.merge(Map.take(cells, @kept_on_replace))
  end

  # Fulcrums (`Psc.Canvas.Fulcrums`): the definitions are content and are
  # replaced as a whole list; the highlighted ids are a shared view choice.
  def apply_operation(%{"type" => "set_fulcrums", "fulcrums" => fulcrums}, cells)
      when is_list(fulcrums) do
    Map.put(cells, "fulcrums", Psc.Canvas.Fulcrums.normalize(fulcrums, cells))
  end

  def apply_operation(%{"type" => "set_active_fulcrums", "ids" => ids}, cells)
      when is_list(ids) do
    Map.put(cells, "$active_fulcrums", Enum.filter(ids, &is_binary/1))
  end

  # The canvas's own fulcrum setting (off, one, several), from the Info tab.
  def apply_operation(%{"type" => "set_fulcrum_mode", "mode" => mode}, cells) do
    Map.put(cells, "fulcrum_mode", Psc.Canvas.Fulcrums.normalize_mode(mode))
  end

  def apply_operation(_op, cells), do: cells

  defp valid_accent?(nil), do: true
  defp valid_accent?(token), do: Psc.Canvas.Accent.valid?(token)

  # A row's or a column's cells are found by their back-reference, not by their
  # key: the built-in PSC structure keys its cells semantically ("problem",
  # "manifestations"), while instantiated and added cells use "rowId_colId".
  # Both carry "row" and "column", and only cells are maps with them.
  defp drop_cells_by(cells, ref_key, ref_id) do
    Enum.reduce(cells, cells, fn
      {key, data}, acc when is_map(data) ->
        if Map.get(data, ref_key) == ref_id, do: Map.delete(acc, key), else: acc

      _pair, acc ->
        acc
    end)
  end

  # A structure def (a row or a column) is updated in place; an id that is not
  # there leaves the list untouched.
  defp update_structure_def(cells, list_key, id, fun) do
    defs =
      cells
      |> Map.get(list_key, [])
      |> Enum.map(fn
        %{"id" => ^id} = def -> fun.(def)
        def -> def
      end)

    Map.put(cells, list_key, defs)
  end

  defp put_new_cells(cells, entries) do
    Enum.reduce(entries, cells, fn {key, data}, acc -> Map.put_new(acc, key, data) end)
  end

  defp update_cell_data(cells, key, fun) do
    case cells[key] do
      nil -> cells
      cell -> Map.put(cells, key, fun.(cell))
    end
  end

  @doc """
  Rebuilds the cells map by folding a list of events (or event structs)
  over an initial state.
  """
  def rebuild_state(events, initial_state \\ %{}) do
    Enum.reduce(events, initial_state, &apply_operation/2)
  end
end
