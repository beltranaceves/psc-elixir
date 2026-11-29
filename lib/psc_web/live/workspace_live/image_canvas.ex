defmodule PscWeb.WorkspaceLive.ImageCanvas do
  @moduledoc """
  The image view of a canvas: floating cells over a backdrop picture.

  A cell is the same cell the table and the bento render - a label, fields and
  Markdown editors - pinned at a percentage of the picture. An image cell can
  also be a bare `text` input: a one-line label placed directly on the picture,
  without a card frame.

  Geometry lives in the event log like any other edit. A drag or resize sends
  one operation when the gesture ends; the arrow keys on the move grip send one
  `nudge_card` per press. `Psc.Canvas.Structure` clamps every rectangle, so all
  open clients converge on the same board.
  """

  use Phoenix.Component

  import PscWeb.WorkspaceLive.BoardIds, only: [bid: 2]

  import PscWeb.CoreComponents, only: [icon: 1]
  import PscWeb.WorkspaceLive.CellColors, only: [colors_button: 1, colors_panel: 1]

  alias Psc.Canvas.Structure
  alias PscWeb.Components.Hint
  alias PscWeb.Components.ImageBoard, as: ImageFrame
  alias PscWeb.Components.UI.Button, as: UIButton
  alias PscWeb.WorkspaceLive.Cell

  attr :cells, :map, required: true
  attr :c_name, :string, required: true
  attr :edit_structure?, :boolean, required: true
  attr :structure_accent_picker, :any, default: nil
  attr :colors_picker, :string, default: nil
  # The text label whose tooltip panel is open in structure mode.
  attr :hint_editor, :string, default: nil
  attr :presence, :map, required: true
  attr :can_share?, :boolean, required: true
  attr :focus_cell, :string, default: nil
  attr :user_id, :integer, required: true
  # Read-only: no toolbar, ids, hooks or forms (the History tab preview).
  attr :read_only?, :boolean, default: false
  # Cell key to the colours of the highlighted fulcrums that include it.
  attr :highlights, :map, default: %{}

  attr :canvases, :list, default: [], doc: "the workspace's canvases, for the tabs in the toolbar"
  attr :canvas, :string, default: nil, doc: "the canvas this board shows"
  attr :ids, :string, default: "", doc: "prefix for every DOM id (a second editor pane)"
  attr :board_pane, :string, default: nil, doc: "the editor pane, sent with each form"

  def board(assigns) do
    assigns = assign(assigns, :cards, Structure.cards(assigns.cells))

    ~H"""
    <div
      id={bid(@ids, !@read_only? && "canvas-image")}
      class="flex min-h-0 w-full flex-1 flex-col overflow-hidden rounded-xl border border-base-content/20 bg-base-200"
    >
      <div
        :if={!@read_only?}
        class="flex shrink-0 flex-wrap items-center gap-2 border-b border-base-content/10 px-3 py-2"
      >
        <%!-- The workspace's canvases, at the start of the toolbar. Absent
        with a single canvas. --%>
        <PscWeb.Components.CanvasBar.canvas_bar
          :if={@canvases != []}
          canvases={@canvases}
          canvas={@canvas}
          editable={false}
          id_prefix={@ids}
          class="flex min-w-0 flex-wrap items-center gap-1"
        />
        <div class="ml-auto flex items-center gap-2">
          <button
            type="button"
            id={@ids <> "edit-layout-toggle"}
            phx-click="toggle_structure"
            aria-pressed={to_string(@edit_structure?)}
            class={[
              "inline-flex items-center gap-1.5 rounded-lg border px-2.5 py-1 text-xs font-medium transition-colors",
              @edit_structure? && "border-primary/50 bg-primary/10 text-base-content",
              not @edit_structure? &&
                "border-base-content/10 text-base-content/70 hover:bg-base-content/5 hover:text-base-content"
            ]}
          >
            <.icon name="hero-pencil-square" class="size-4" /> Edit layout
          </button>

          <span
            id={@ids <> "image-size"}
            class="inline-flex h-8 items-center gap-1.5 rounded-md border border-base-content/10 px-2.5 text-xs tabular-nums text-base-content/50"
            title="Cells placed on the picture"
          >
            <.icon name="hero-photo" class="size-4" /> {@cards |> length() |> cell_count()}
          </span>

          <UIButton.button
            :if={@edit_structure?}
            type="button"
            id={@ids <> "add-image-cell"}
            variant="outline"
            size="sm"
            phx-click="add_card"
          >
            <.icon name="hero-plus" class="size-4" /> Add cell
          </UIButton.button>

          <UIButton.button
            :if={@edit_structure?}
            type="button"
            id={@ids <> "add-image-text"}
            variant="outline"
            size="sm"
            phx-click="add_text"
          >
            <.icon name="hero-language" class="size-4" /> Add text
          </UIButton.button>
        </div>
      </div>

      <div
        :if={@edit_structure?}
        class="shrink-0 border-b border-base-content/10 bg-base-200/60 px-3 py-2"
      >
        <ImageFrame.backdrop_controls
          cells={@cells}
          id_prefix={@ids <> "image-backdrop"}
          board_pane={@board_pane}
        />
      </div>

      <div class="canvas-image-scroll min-h-0 flex-1 overflow-auto p-3 lg:flex-none lg:overflow-visible">
        <ImageFrame.board
          cells={@cells}
          board_id={bid(@ids, !@read_only? && "image-board")}
          ids={@ids}
        >
          <:cell :let={card}>
            <div class="relative h-full">
              <%= if card.kind == "text" do %>
                <Cell.text
                  ids={@ids}
                  board_pane={@board_pane}
                  cell_key={card.key}
                  highlight={@highlights[card.key]}
                  cell_data={Map.get(@cells, card.key, %{})}
                  edit_structure?={@edit_structure?}
                  class="h-full"
                  read_only?={@read_only?}
                />
                <%!-- A text label is one input from edge to edge, so its ⓘ sits
                on the corner instead of beside a title. --%>
                <Hint.hint
                  id={bid(@ids, Cell.hint_id(@read_only?, card.key))}
                  item={Map.get(@cells, card.key, %{})}
                  label={card.label}
                  class="absolute -left-2 -top-2 z-20 rounded-full bg-base-100 shadow-sm"
                />
              <% else %>
                <Cell.card
                  ids={@ids}
                  board_pane={@board_pane}
                  cell_key={card.key}
                  highlight={@highlights[card.key]}
                  joins={Structure.joined_sides(@cells, @highlights, card.key)}
                  cell_data={Map.get(@cells, card.key, %{})}
                  edit_structure?={@edit_structure?}
                  user_id={@user_id}
                  focus_cell={@focus_cell}
                  accent_top={card.accent}
                  class="h-full rounded-lg shadow-lg"
                  body_class={@edit_structure? && "pt-10 sm:pt-8"}
                  outline={card.accent}
                  colors_control?={false}
                  nav={Structure.neighbours(@cells, card.key)}
                  colors_picker={@colors_picker}
                  read_only?={@read_only?}
                />
              <% end %>

              <div
                :if={@edit_structure?}
                class="absolute right-0.5 top-0.5 z-30 flex items-center gap-0.5 rounded-md bg-base-100/95 p-0.5 shadow-sm"
              >
                <span
                  id={bid(@ids, "image-size-" <> card.key)}
                  class="px-1 text-[0.65rem] tabular-nums text-base-content/50"
                  aria-label={"Cell placement: #{Structure.image_size_label(card.w, card.h)}"}
                >
                  {Structure.image_size_label(card.w, card.h)}
                </span>

                <button
                  type="button"
                  data-image-drag
                  id={bid(@ids, "image-move-" <> card.key)}
                  phx-keydown="nudge_card"
                  phx-value-cell_key={card.key}
                  class="inline-flex size-7 cursor-move touch-none items-center justify-center rounded text-base-content/60 hover:bg-base-content/10 focus:outline-none focus-visible:ring-2 focus-visible:ring-primary"
                  title="Drag to move, or use the arrow keys (Shift to resize)"
                  aria-label={"Move #{card.label}. Use the arrow keys, with shift to resize."}
                >
                  <.icon name="hero-arrows-pointing-out" class="size-3.5" />
                </button>

                <button
                  type="button"
                  id={bid(@ids, "image-kind-" <> card.key)}
                  phx-click="set_cell_kind"
                  phx-value-cell_key={card.key}
                  phx-value-kind={if card.kind == "text", do: "card", else: "text"}
                  class="rounded px-1 text-[0.65rem] font-medium text-base-content/60 hover:bg-base-content/10 hover:text-base-content"
                  title={
                    if card.kind == "text",
                      do: "Turn this text into a card with fields",
                      else: "Turn this card into a plain text label"
                  }
                >
                  {if card.kind == "text", do: "Card", else: "Text"}
                </button>

                <button
                  :if={card.kind == "text"}
                  type="button"
                  data-color-picker
                  id={bid(@ids, "image-hint-" <> card.key)}
                  phx-click="toggle_hint_editor"
                  phx-value-cell_key={card.key}
                  aria-pressed={to_string(@hint_editor == card.key)}
                  class={[
                    "inline-flex size-6 items-center justify-center rounded hover:bg-base-content/10",
                    if(Structure.hint(Map.get(@cells, card.key, %{})),
                      do: "text-primary",
                      else: "text-base-content/60"
                    )
                  ]}
                  title="Tooltip text"
                  aria-label={"Tooltip for #{card.label}"}
                >
                  <.icon name="hero-information-circle" class="size-3.5" />
                </button>

                <.colors_button
                  ids={@ids}
                  board_pane={@board_pane}
                  cell_key={card.key}
                  background={Map.get(@cells, card.key, %{})["background"]}
                  outline={card.accent}
                  open?={@colors_picker == card.key}
                />

                <button
                  type="button"
                  id={bid(@ids, "remove-image-cell-" <> card.key)}
                  phx-click="request_remove_card"
                  phx-value-cell_key={card.key}
                  class="inline-flex size-6 items-center justify-center rounded border border-error/40 text-error transition-colors hover:bg-error/10"
                  title="Remove cell"
                  aria-label={"Remove #{card.label}"}
                >
                  <.icon name="hero-x-mark" class="size-3" />
                </button>
              </div>

              <div
                :if={@edit_structure? and card.kind == "text" and @hint_editor == card.key}
                id={bid(@ids, "image-hint-panel-" <> card.key)}
                data-color-picker
                class="absolute left-0 top-full z-40 mt-1 w-64 max-w-[80vw] rounded-md border border-base-content/10 bg-base-100 p-2 shadow-lg"
              >
                <Hint.hint_input
                  board_pane={@board_pane}
                  id={bid(@ids, "cell-" <> card.key <> "-hint-form")}
                  event="update_cell_hint"
                  params={%{"cell_key" => card.key}}
                  value={Map.get(@cells, card.key, %{})["hint"]}
                />
              </div>

              <div
                :if={@colors_picker == card.key}
                id={bid(@ids, "cell-colors-panel-" <> card.key)}
                data-color-picker
                class="absolute right-0 top-8 z-40 rounded-md border border-base-content/10 bg-base-100 p-2 shadow-lg"
              >
                <.colors_panel
                  ids={@ids}
                  board_pane={@board_pane}
                  cell_key={card.key}
                  background={Map.get(@cells, card.key, %{})["background"]}
                  outline={card.accent}
                />
              </div>

              <button
                :if={@edit_structure?}
                type="button"
                data-image-resize
                id={bid(@ids, "image-resize-" <> card.key)}
                class="absolute -bottom-1 -right-1 z-30 size-5 cursor-nwse-resize touch-none rounded-sm border border-primary/50 bg-base-100"
                title="Resize"
                aria-label={"Resize #{card.label}"}
              ></button>
            </div>
          </:cell>
        </ImageFrame.board>
      </div>
    </div>
    """
  end

  defp cell_count(1), do: "1 cell"
  defp cell_count(count), do: "#{count} cells"
end
