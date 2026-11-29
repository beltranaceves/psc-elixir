defmodule PscWeb.WorkspaceLive.Editor.Operations do
  @moduledoc """
  The canvas editor's write path, shared by every feature: an operation is
  applied to the in-memory cells, recorded in the event log and scheduled for
  the idle save. Features call `process_operation/2` instead of touching the
  cells themselves.
  """
  use PscWeb, :html
  import Phoenix.LiveView

  alias Psc.Canvas
  alias Psc.Canvas.Canvases
  alias Psc.Canvas.Structure
  alias Psc.Canvas.WorkspaceCRDT
  alias PscWeb.WorkspaceLive.Editor.{Analysis, History}
  require Logger

  @idle_save_interval 1500

  # What the status pill reports: how many writes this session made, how many
  # of them failed, when the last one landed and how long it took.
  @initial_save_stats %{
    writes: 0,
    failures: 0,
    last_saved_at: nil,
    last_write_ms: nil
  }

  @doc "How long the editor waits after an edit before saving."
  def idle_save_interval, do: @idle_save_interval

  @doc "The save statistics a canvas or note starts with."
  def initial_save_stats, do: @initial_save_stats

  @doc """
  Puts the whole workspace map (`@doc`, every canvas) and derives the active
  canvas's board as `@cells`, which is what every board feature reads. A canvas
  that no longer exists falls back to the first one.
  """
  def assign_doc(socket, doc) do
    canvas = existing(doc, socket.assigns[:canvas])

    # The other editor pane's canvas (`Editor.Panes`) falls back the same way.
    socket =
      if socket.assigns[:beside_canvas],
        do: assign(socket, :beside_canvas, existing(doc, socket.assigns.beside_canvas)),
        else: socket

    socket
    |> assign(:doc, doc)
    |> assign(:canvas, canvas)
    |> assign(:canvases, Canvases.list(doc))
    |> assign(:cells, Canvases.view(doc, canvas, shared_keys()))
  end

  defp existing(doc, canvas) do
    if canvas && Canvases.exists?(doc, canvas), do: canvas, else: Canvases.main_id()
  end

  @doc "The workspace-wide keys every canvas's view carries."
  def shared_keys, do: WorkspaceCRDT.workspace_shared_keys()

  @doc """
  Tags a board operation with the active canvas. The first canvas's operations
  stay untagged, exactly as before canvases existed.
  """
  def scope_to_canvas(socket, operation) do
    canvas = socket.assigns[:canvas] || Canvases.main_id()

    if canvas == Canvases.main_id() or Map.has_key?(operation, "canvas") or
         WorkspaceCRDT.workspace_operation?(operation),
       do: operation,
       else: Map.put(operation, "canvas", canvas)
  end

  def process_operation(socket, operation) do
    operation = scope_to_canvas(socket, operation)
    cells = WorkspaceCRDT.apply_operation(operation, socket.assigns.doc)

    # A blur can send the value that was already there (the cell hook does this
    # for every field), and structure edits are idempotent. Recording those
    # would create an event row and flip the pill to Unsaved for no change.
    if cells == socket.assigns.doc do
      socket
    else
      socket = socket |> record_operation(operation) |> History.maybe_start_draft(operation)

      Logger.debug(fn ->
        "[WorkspaceLive] applied operation: canvas_id=#{socket.assigns.canvas_id} user_id=#{socket.assigns.user_id} op=#{inspect(operation)} resulting_cells_sample=#{inspect(Map.take(cells, ["cells", "layout", "columns", "rows"]))}"
      end)

      c_name = Map.get(cells, "$name", socket.assigns.c_name)
      c_desc = Map.get(cells, "$description", socket.assigns.c_desc)

      socket =
        if socket.assigns.idle_timer_ref do
          Process.cancel_timer(socket.assigns.idle_timer_ref)
          assign(socket, idle_timer_ref: nil)
        else
          socket
        end

      idle_timer_ref = Process.send_after(self(), :idle_save, @idle_save_interval)

      socket
      |> assign_doc(cells)
      |> assign(:c_name, c_name)
      |> assign(:c_desc, c_desc)
      |> assign(:idle_timer_ref, idle_timer_ref)
      |> assign(:save_state, :unsaved)
      |> Analysis.track_insight_change(operation)
    end
  end

  defp record_operation(socket, operation) do
    case Canvas.apply_workspace_operation(
           socket.assigns.canvas_id,
           socket.assigns.user_id,
           socket.assigns.client_id,
           operation
         ) do
      {:ok, _seq} ->
        socket

      {:error, _changeset} ->
        Logger.error(
          "[WorkspaceLive] operation was not recorded: canvas_id=#{socket.assigns.canvas_id} op=#{inspect(operation["type"])}"
        )

        put_flash(
          socket,
          :error,
          "Could not record the change. It will be saved with the next snapshot."
        )
    end
  end

  # The cell fields are owned by the client hooks (`phx-update="ignore"`), so a
  # re-render does not change them; only what is pushed does. A restore
  # replaces every value at once, so each field is pushed, with `-1` marking a
  # resync rather than somebody's edit (see `Editor.Notes` for the note).
  #
  # Every canvas on screen is pushed (two with the editor in both panes), each
  # tagged with its id so a hook only takes its own board's values.
  def push_cells_resync(socket) do
    for canvas <- PscWeb.WorkspaceLive.Editor.Panes.shown(socket.assigns),
        cells = Canvases.view(socket.assigns.doc, canvas, shared_keys()),
        key <- Structure.cell_keys(cells),
        cell = Structure.cell(cells, key),
        field <- Structure.field_names(cell),
        reduce: socket do
      socket ->
        push_event(socket, "cell_updated", %{
          canvas: canvas,
          cell_key: key,
          field: field,
          new_value: cell[field] || "",
          from_user_id: -1
        })
    end
  end
end
