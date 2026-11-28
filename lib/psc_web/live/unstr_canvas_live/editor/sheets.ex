defmodule PscWeb.UnstrCanvasLive.Editor.Sheets do
  @moduledoc """
  The sheets of a canvas (`Psc.Canvas.Sheets`): the bar above the board, and
  switching, adding, renaming, moving and removing sheets.

  Which sheet is shown is this editor's own choice (`@sheet`); the board
  features read the active sheet's board as `@cells` and their operations are
  tagged with it by `Editor.Operations.process_operation/2`. Managing the
  sheets travels as operations, so every open editor converges.
  """
  use PscWeb, :html
  import Phoenix.LiveView

  import PscWeb.UnstrCanvasLive.Editor.Operations,
    only: [process_operation: 2, assign_doc: 2, push_cells_resync: 1]

  alias Psc.Canvas
  alias Psc.Canvas.Sheets

  @modes ~w(table bento image)

  @doc "Registers the event hook."
  def attach(socket) do
    socket
    |> assign(:renaming_sheet, nil)
    |> attach_hook(__MODULE__, :handle_event, &handle_event/3)
  end

  def handle_event("select_sheet", %{"id" => id}, socket) do
    {:halt, select(socket, id)}
  end

  def handle_event("add_sheet", %{"mode" => mode}, socket) when mode in @modes do
    doc = socket.assigns.doc

    if length(Sheets.ids(doc)) >= Sheets.max_sheets() do
      {:halt, put_flash(socket, :error, "A canvas holds up to #{Sheets.max_sheets()} sheets")}
    else
      id = Sheets.new_id()

      operation = %{
        "type" => "add_sheet",
        "id" => id,
        "name" => Sheets.default_name(length(Sheets.ids(doc)) + 1),
        "board" => Canvas.empty_sheet_board(String.to_existing_atom(mode))
      }

      {:halt, socket |> process_operation(operation) |> select(id)}
    end
  end

  def handle_event("start_rename_sheet", %{"id" => id}, socket) do
    {:halt, assign(socket, :renaming_sheet, id)}
  end

  def handle_event("cancel_rename_sheet", _params, socket) do
    {:halt, assign(socket, :renaming_sheet, nil)}
  end

  def handle_event("rename_sheet", %{"sheet_id" => id, "name" => name}, socket) do
    {:halt,
     socket
     |> process_operation(%{"type" => "rename_sheet", "id" => id, "name" => name})
     |> assign(:renaming_sheet, nil)}
  end

  def handle_event("move_sheet", %{"id" => id, "step" => step}, socket)
      when step in ["-1", "1"] do
    operation = %{"type" => "move_sheet", "id" => id, "step" => String.to_integer(step)}
    {:halt, process_operation(socket, operation)}
  end

  def handle_event("remove_sheet", %{"id" => id}, socket) do
    shown = socket.assigns.sheet
    socket = process_operation(socket, %{"type" => "remove_sheet", "id" => id})

    # Removing the sheet on screen falls back to the first one (`assign_doc/2`),
    # whose fields the client hooks have not seen yet.
    if socket.assigns.sheet != shown,
      do: {:halt, push_cells_resync(socket)},
      else: {:halt, socket}
  end

  def handle_event(_event, _params, socket), do: {:cont, socket}

  # Switching re-renders the board from the other sheet's cells. The fields are
  # owned by the client hooks and two sheets can share a cell key, so every
  # field is pushed again, as a version load does.
  defp select(socket, id) do
    if Sheets.exists?(socket.assigns.doc, id) and id != socket.assigns.sheet do
      socket
      |> assign(:sheet, id)
      |> assign(:renaming_sheet, nil)
      |> assign_doc(socket.assigns.doc)
      |> push_cells_resync()
    else
      socket
    end
  end
end
