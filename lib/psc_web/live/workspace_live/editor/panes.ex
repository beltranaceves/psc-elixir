defmodule PscWeb.WorkspaceLive.Editor.Panes do
  @moduledoc """
  Two canvases side by side: split view with the Editor tab in both panes.

  Every board feature reads and writes `@canvas` / `@cells`, the active canvas.
  With the editor in both panes, `@editor_pane` says which pane that is and
  `@beside_canvas` is what the other pane shows (`@beside_edit_structure?` its
  structure editing). An event from the other pane swaps the two first, so the
  features never need to know about panes.

  Events say where they come from with `board_pane`: the LiveSocket adds it to
  clicks, keys and focus changes inside a pane (`data-board-pane`), each board
  form carries it as `phx-value-board_pane`, and the board hooks send it with
  their pushes. A press in a pane (`focus_pane`) activates it as well.

  The left pane keeps the plain DOM ids (test hooks); the right pane's board
  renders with the `beside-` prefix (`PscWeb.WorkspaceLive.BoardIds`).
  """
  use PscWeb, :html
  import Phoenix.LiveView

  alias Psc.Canvas.Canvases
  alias PscWeb.WorkspaceLive.Editor.Operations

  @panes ["primary", "split"]
  @beside_prefix "beside-"

  @doc "Adds the pane assigns and registers the event hook. Attach it first."
  def attach(socket) do
    socket
    |> assign(:editor_pane, "primary")
    |> assign(:beside_canvas, nil)
    |> assign(:beside_edit_structure?, false)
    |> attach_hook(__MODULE__, :handle_event, &handle_event/3)
  end

  defp handle_event("focus_pane", %{"pane" => pane}, socket), do: {:cont, activate(socket, pane)}

  defp handle_event(_event, %{"board_pane" => pane}, socket),
    do: {:cont, activate(socket, pane)}

  defp handle_event(_event, _params, socket), do: {:cont, socket}

  @doc "Whether both panes show the editor."
  def both?(%{active_tab: "editor", split_tab: "editor"}), do: true
  def both?(_assigns), do: false

  @doc "The canvas `pane` shows."
  def canvas_of(assigns, pane) do
    if pane == assigns.editor_pane, do: assigns.canvas, else: assigns.beside_canvas
  end

  @doc "The canvases on screen, each once."
  def shown(assigns) do
    if both?(assigns),
      do: Enum.uniq([assigns.canvas, assigns.beside_canvas]),
      else: [assigns.canvas]
  end

  @doc """
  The editor panels to render: the left (or only) one with the plain ids, and
  with the editor in both panes a right one with prefixed ids. The active
  pane's board gets the open pickers; the other has none.
  """
  def boards(assigns) do
    if both?(assigns) do
      [board(assigns, "primary", ""), board(assigns, "split", @beside_prefix)]
    else
      [board(assigns, assigns.editor_pane, "")]
    end
  end

  defp board(assigns, pane, prefix) do
    active? = pane == assigns.editor_pane
    canvas = canvas_of(assigns, pane)

    %{
      pane: pane,
      ids: prefix,
      canvas: canvas,
      active?: active?,
      cells:
        if(active?,
          do: assigns.cells,
          else: Canvases.view(assigns.doc, canvas, Operations.shared_keys())
        ),
      edit_structure?:
        if(active?, do: assigns.edit_structure?, else: assigns.beside_edit_structure?)
    }
  end

  @doc """
  Keeps the panes consistent after the tabs changed. Opening the editor in the
  second pane shows the next canvas there; closing one keeps the canvas of the
  pane that stays. The left panel's board is pushed again when its canvas
  changed, because the fields belong to the client hooks.
  """
  def sync_layout(socket, was_both?) do
    before = left_canvas(socket.assigns)
    socket = do_sync(socket, was_both?, both?(socket.assigns))

    if left_canvas(socket.assigns) != before,
      do: Operations.push_cells_resync(socket),
      else: socket
  end

  defp do_sync(socket, false, true) do
    %{canvas: canvas, doc: doc} = socket.assigns

    socket
    |> assign(:editor_pane, "primary")
    |> assign(:beside_canvas, next_canvas(doc, canvas))
    |> assign(:beside_edit_structure?, false)
  end

  defp do_sync(socket, _was_both?, true), do: socket

  defp do_sync(socket, was_both?, false) do
    pane = editor_pane_of(socket.assigns)

    socket =
      if was_both? and pane != socket.assigns.editor_pane,
        do: swap(socket, pane),
        else: socket

    socket
    |> assign(:editor_pane, pane)
    |> assign(:beside_canvas, nil)
    |> assign(:beside_edit_structure?, false)
  end

  # The canvas the left (canonical) panel shows.
  defp left_canvas(assigns) do
    if both?(assigns), do: canvas_of(assigns, "primary"), else: assigns.canvas
  end

  defp editor_pane_of(%{split_tab: "editor", active_tab: active}) when active != "editor",
    do: "split"

  defp editor_pane_of(_assigns), do: "primary"

  defp next_canvas(doc, canvas) do
    ids = Canvases.ids(doc)

    case Enum.drop_while(ids, &(&1 != canvas)) do
      [_current, next | _rest] -> next
      _other -> Enum.find(ids, canvas, &(&1 != canvas))
    end
  end

  @doc "Makes `pane` the active one, so the next feature event acts on its canvas."
  def activate(socket, pane) when pane in @panes do
    if both?(socket.assigns) and pane != socket.assigns.editor_pane,
      do: swap(socket, pane),
      else: socket
  end

  def activate(socket, _pane), do: socket

  defp swap(socket, pane) do
    %{canvas: canvas, beside_canvas: beside, doc: doc} = socket.assigns
    beside = beside || canvas

    socket
    |> assign(:editor_pane, pane)
    |> assign(:canvas, beside)
    |> assign(:beside_canvas, canvas)
    |> assign(:edit_structure?, socket.assigns.beside_edit_structure?)
    |> assign(:beside_edit_structure?, socket.assigns.edit_structure?)
    |> assign(:structure_accent_picker, nil)
    |> assign(:structure_colors_picker, nil)
    |> assign(:hint_editor, nil)
    |> assign(:renaming_canvas, nil)
    |> Operations.assign_doc(doc)
  end
end
