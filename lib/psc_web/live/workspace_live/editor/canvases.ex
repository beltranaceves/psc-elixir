defmodule PscWeb.WorkspaceLive.Editor.Canvases do
  @moduledoc """
  The canvases of a workspace (`Psc.Canvas.Canvases`): the bar above the board, and
  switching, adding, renaming, moving and removing canvases.

  Which canvas is shown is this editor's own choice (`@canvas`); the board
  features read the active canvas's board as `@cells` and their operations are
  tagged with it by `Editor.Operations.process_operation/2`. Managing the
  canvases travels as operations, so every open editor converges.
  """
  use PscWeb, :html
  import Phoenix.LiveView

  import PscWeb.WorkspaceLive.Editor.Operations,
    only: [process_operation: 2, assign_doc: 2, push_cells_resync: 1]

  alias Psc.Canvas
  alias Psc.Canvas.Canvases

  @modes ~w(table bento image)

  @doc "Registers the event hook."
  def attach(socket) do
    socket
    |> assign(:renaming_canvas, nil)
    |> attach_hook(__MODULE__, :handle_event, &handle_event/3)
  end

  def handle_event("select_canvas", %{"id" => id}, socket) do
    {:halt, select(socket, id)}
  end

  def handle_event("add_canvas", %{"mode" => mode}, socket) when mode in @modes do
    doc = socket.assigns.doc

    if length(Canvases.ids(doc)) >= Canvases.max_canvases() do
      {:halt,
       put_flash(socket, :error, "A workspace holds up to #{Canvases.max_canvases()} canvases")}
    else
      id = Canvases.new_id()

      operation = %{
        "type" => "add_canvas",
        "id" => id,
        "name" => Canvases.default_name(length(Canvases.ids(doc)) + 1),
        "board" => Canvas.empty_canvas_board(String.to_existing_atom(mode))
      }

      {:halt, socket |> process_operation(operation) |> select(id)}
    end
  end

  def handle_event("start_rename_canvas", %{"id" => id}, socket) do
    {:halt, assign(socket, :renaming_canvas, id)}
  end

  def handle_event("cancel_rename_canvas", _params, socket) do
    {:halt, assign(socket, :renaming_canvas, nil)}
  end

  def handle_event("rename_canvas", %{"canvas" => id, "name" => name}, socket) do
    {:halt,
     socket
     |> process_operation(%{"type" => "rename_canvas", "id" => id, "name" => name})
     |> assign(:renaming_canvas, nil)}
  end

  def handle_event("move_canvas", %{"id" => id, "step" => step}, socket)
      when step in ["-1", "1"] do
    operation = %{"type" => "move_canvas", "id" => id, "step" => String.to_integer(step)}
    {:halt, process_operation(socket, operation)}
  end

  def handle_event("remove_canvas", %{"id" => id}, socket) do
    shown = socket.assigns.canvas
    socket = process_operation(socket, %{"type" => "remove_canvas", "id" => id})

    # Removing the canvas on screen falls back to the first one (`assign_doc/2`),
    # whose fields the client hooks have not seen yet.
    if socket.assigns.canvas != shown,
      do: {:halt, push_cells_resync(socket)},
      else: {:halt, socket}
  end

  def handle_event(_event, _params, socket), do: {:cont, socket}

  # Switching re-renders the board from the other canvas's cells. The fields are
  # owned by the client hooks and two canvases can share a cell key, so every
  # field is pushed again, as a version load does.
  defp select(socket, id) do
    if Canvases.exists?(socket.assigns.doc, id) and id != socket.assigns.canvas do
      socket
      |> assign(:canvas, id)
      |> assign(:renaming_canvas, nil)
      |> assign_doc(socket.assigns.doc)
      |> push_cells_resync()
    else
      socket
    end
  end
end
