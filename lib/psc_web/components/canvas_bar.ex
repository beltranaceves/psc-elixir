defmodule PscWeb.Components.CanvasBar do
  @moduledoc "The canvas tabs shared by the canvas editor and the template designer."
  use PscWeb, :html

  alias Psc.Canvas.Canvases

  attr :canvases, :list, required: true
  attr :canvas, :string, required: true
  attr :renaming, :string, default: nil
  attr :max, :integer, default: Canvases.max_canvases()
  attr :editable, :boolean, default: true
  attr :id_prefix, :string, default: "", doc: "for a second bar on the page"
  attr :class, :any, default: "flex shrink-0 flex-wrap items-center gap-1 px-2 pb-1 sm:px-0"

  attr :remove_note, :string,
    default: "",
    doc: "a sentence added to the removal confirmation (e.g. how to undo it)"

  @doc """
  The canvas tabs above a board, in the workspace editor and the template
  designer. With one canvas only the button that adds a second is shown, so the
  page looks as it did before canvases existed. With `editable={false}` (the
  workspace editor, which manages its canvases in the Info tab) the bar only
  switches canvases and is absent with a single one.

  Events: `select_canvas`, `add_canvas` (`mode`), `start_rename_canvas`,
  `rename_canvas` (`canvas`, `name`), `cancel_rename_canvas`, `move_canvas`
  (`id`, `step`) and `remove_canvas`.
  """
  def canvas_bar(assigns) do
    assigns = assign(assigns, :count, length(assigns.canvases))

    ~H"""
    <div
      :if={@editable or @count > 1}
      id={@id_prefix <> "canvas-bar"}
      role="tablist"
      aria-label="Canvases"
      class={@class}
    >
      <%= for {s, index} <- Enum.with_index(@canvases) do %>
        <%= if @editable and @renaming == s["id"] do %>
          <.form
            for={%{}}
            id="canvas-bar-rename-form"
            phx-submit="rename_canvas"
            class="flex shrink-0 items-center gap-1"
          >
            <input type="hidden" name="canvas" value={s["id"]} />
            <input
              id="canvas-bar-rename-input"
              name="name"
              value={s["name"]}
              maxlength="60"
              phx-mounted={JS.focus()}
              phx-keydown="cancel_rename_canvas"
              phx-key="Escape"
              aria-label="Canvas name"
              class="h-8 w-40 rounded-lg border border-primary/50 bg-base-200 px-2 text-sm text-base-content focus:outline-none focus:ring-2 focus:ring-primary/35"
            />
            <button
              type="submit"
              class="inline-flex size-8 items-center justify-center rounded-lg text-base-content/70 hover:bg-base-content/5"
              aria-label="Save canvas name"
            >
              <.icon name="hero-check" class="size-4" />
            </button>
          </.form>
        <% else %>
          <div
            :if={@count > 1}
            class={[
              "flex shrink-0 items-center rounded-lg border text-sm transition-colors",
              s["id"] == @canvas && "border-primary/40 bg-primary/10 text-base-content",
              s["id"] != @canvas &&
                "border-base-content/10 text-base-content/65 hover:bg-base-content/5 hover:text-base-content"
            ]}
          >
            <button
              type="button"
              role="tab"
              id={@id_prefix <> "canvas-bar-tab-#{s["id"]}"}
              aria-selected={to_string(s["id"] == @canvas)}
              phx-click="select_canvas"
              phx-value-id={s["id"]}
              phx-dblclick={@editable && "start_rename_canvas"}
              class="max-w-[14rem] truncate px-3 py-1.5 font-medium"
              title={s["name"]}
            >
              {s["name"]}
            </button>
            <details :if={@editable and s["id"] == @canvas} class="relative" data-menu>
              <summary
                id={"canvas-bar-menu-#{s["id"]}"}
                class="flex size-7 cursor-pointer list-none items-center justify-center rounded-md text-base-content/60 hover:bg-base-content/5 hover:text-base-content"
                aria-label={"Canvas options for #{s["name"]}"}
              >
                <.icon name="hero-ellipsis-horizontal" class="size-4" />
              </summary>
              <div class="absolute left-0 top-full z-40 mt-1 w-44 rounded-lg border border-base-content/10 bg-base-100 p-1 shadow-lg">
                <.menu_item id="canvas-bar-rename" event="start_rename_canvas" id_value={s["id"]}>
                  <.icon name="hero-pencil" class="size-4" /> Rename
                </.menu_item>
                <.menu_item
                  :if={index > 0}
                  id="canvas-bar-move-left"
                  event="move_canvas"
                  id_value={s["id"]}
                  step="-1"
                >
                  <.icon name="hero-arrow-left" class="size-4" /> Move left
                </.menu_item>
                <.menu_item
                  :if={index < @count - 1}
                  id="canvas-bar-move-right"
                  event="move_canvas"
                  id_value={s["id"]}
                  step="1"
                >
                  <.icon name="hero-arrow-right" class="size-4" /> Move right
                </.menu_item>
                <.menu_item
                  :if={s["id"] != Canvases.main_id()}
                  id="canvas-bar-remove"
                  event="remove_canvas"
                  id_value={s["id"]}
                  confirm={
                    String.trim("Remove \"#{s["name"]}\" and everything on it? #{@remove_note}")
                  }
                  danger
                >
                  <.icon name="hero-trash" class="size-4" /> Remove
                </.menu_item>
              </div>
            </details>
          </div>
        <% end %>
      <% end %>

      <details :if={@editable and @count < @max} class="relative shrink-0" data-menu>
        <summary
          id="canvas-bar-add"
          class="flex h-8 cursor-pointer list-none items-center gap-1 rounded-lg px-2 text-sm text-base-content/60 transition-colors hover:bg-base-content/5 hover:text-base-content"
          title="Add a canvas to this workspace"
        >
          <.icon name="hero-plus" class="size-4" />
          <span>{if @count == 1, do: "Add canvas", else: "Canvas"}</span>
        </summary>
        <div class="absolute left-0 top-full z-40 mt-1 w-48 rounded-lg border border-base-content/10 bg-base-100 p-1 shadow-lg">
          <button
            :for={
              {mode, label, icon} <- [
                {"table", "Table", "hero-table-cells"},
                {"bento", "Bento board", "hero-squares-2x2"},
                {"image", "Image board", "hero-photo"}
              ]
            }
            type="button"
            id={"canvas-bar-add-#{mode}"}
            phx-click="add_canvas"
            phx-value-mode={mode}
            class="flex w-full items-center gap-2 rounded-md px-2 py-1.5 text-left text-sm text-base-content hover:bg-base-content/5"
          >
            <.icon name={icon} class="size-4 text-base-content/60" /> {label}
          </button>
        </div>
      </details>
    </div>
    """
  end

  attr :id, :string, required: true
  attr :event, :string, required: true
  attr :id_value, :string, required: true
  attr :step, :string, default: nil
  attr :confirm, :string, default: nil
  attr :danger, :boolean, default: false
  slot :inner_block, required: true

  defp menu_item(assigns) do
    ~H"""
    <button
      type="button"
      id={@id}
      phx-click={@event}
      phx-value-id={@id_value}
      phx-value-step={@step}
      data-confirm={@confirm}
      class={[
        "flex w-full items-center gap-2 rounded-md px-2 py-1.5 text-left text-sm hover:bg-base-content/5",
        @danger && "text-error",
        !@danger && "text-base-content"
      ]}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end
end
