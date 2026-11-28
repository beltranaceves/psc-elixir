defmodule PscWeb.Components.SheetBar do
  @moduledoc "The sheet tabs shared by the canvas editor and the template designer."
  use PscWeb, :html

  alias Psc.Canvas.Sheets

  attr :sheets, :list, required: true
  attr :sheet, :string, required: true
  attr :renaming, :string, default: nil
  attr :max, :integer, default: Sheets.max_sheets()
  attr :editable, :boolean, default: true

  attr :remove_note, :string,
    default: "",
    doc: "a sentence added to the removal confirmation (e.g. how to undo it)"

  @doc """
  The sheet tabs above a board, in the canvas editor and the template
  designer. With one sheet only the button that adds a second is shown, so the
  page looks as it did before sheets existed.

  Events: `select_sheet`, `add_sheet` (`mode`), `start_rename_sheet`,
  `rename_sheet` (`sheet_id`, `name`), `cancel_rename_sheet`, `move_sheet`
  (`id`, `step`) and `remove_sheet`.
  """
  def sheet_bar(assigns) do
    assigns = assign(assigns, :count, length(assigns.sheets))

    ~H"""
    <div
      id="sheet-bar"
      role="tablist"
      aria-label="Sheets"
      class="flex shrink-0 flex-wrap items-center gap-1 px-2 pb-1 sm:px-0"
    >
      <%= for {s, index} <- Enum.with_index(@sheets) do %>
        <%= if @renaming == s["id"] do %>
          <.form
            for={%{}}
            id="sheet-rename-form"
            phx-submit="rename_sheet"
            class="flex shrink-0 items-center gap-1"
          >
            <input type="hidden" name="sheet_id" value={s["id"]} />
            <input
              id="sheet-rename-input"
              name="name"
              value={s["name"]}
              maxlength="60"
              phx-mounted={JS.focus()}
              phx-keydown="cancel_rename_sheet"
              phx-key="Escape"
              aria-label="Sheet name"
              class="h-8 w-40 rounded-lg border border-primary/50 bg-base-200 px-2 text-sm text-base-content focus:outline-none focus:ring-2 focus:ring-primary/35"
            />
            <button
              type="submit"
              class="inline-flex size-8 items-center justify-center rounded-lg text-base-content/70 hover:bg-base-content/5"
              aria-label="Save sheet name"
            >
              <.icon name="hero-check" class="size-4" />
            </button>
          </.form>
        <% else %>
          <div
            :if={@count > 1}
            class={[
              "flex shrink-0 items-center rounded-lg border text-sm transition-colors",
              s["id"] == @sheet && "border-primary/40 bg-primary/10 text-base-content",
              s["id"] != @sheet &&
                "border-base-content/10 text-base-content/65 hover:bg-base-content/5 hover:text-base-content"
            ]}
          >
            <button
              type="button"
              role="tab"
              id={"sheet-tab-#{s["id"]}"}
              aria-selected={to_string(s["id"] == @sheet)}
              phx-click="select_sheet"
              phx-value-id={s["id"]}
              phx-dblclick={@editable && "start_rename_sheet"}
              class="max-w-[14rem] truncate px-3 py-1.5 font-medium"
              title={s["name"]}
            >
              {s["name"]}
            </button>
            <details :if={@editable and s["id"] == @sheet} class="relative" data-menu>
              <summary
                id={"sheet-menu-#{s["id"]}"}
                class="flex size-7 cursor-pointer list-none items-center justify-center rounded-md text-base-content/60 hover:bg-base-content/5 hover:text-base-content"
                aria-label={"Sheet options for #{s["name"]}"}
              >
                <.icon name="hero-ellipsis-horizontal" class="size-4" />
              </summary>
              <div class="absolute left-0 top-full z-40 mt-1 w-44 rounded-lg border border-base-content/10 bg-base-100 p-1 shadow-lg">
                <.menu_item id="sheet-rename" event="start_rename_sheet" id_value={s["id"]}>
                  <.icon name="hero-pencil" class="size-4" /> Rename
                </.menu_item>
                <.menu_item
                  :if={index > 0}
                  id="sheet-move-left"
                  event="move_sheet"
                  id_value={s["id"]}
                  step="-1"
                >
                  <.icon name="hero-arrow-left" class="size-4" /> Move left
                </.menu_item>
                <.menu_item
                  :if={index < @count - 1}
                  id="sheet-move-right"
                  event="move_sheet"
                  id_value={s["id"]}
                  step="1"
                >
                  <.icon name="hero-arrow-right" class="size-4" /> Move right
                </.menu_item>
                <.menu_item
                  :if={s["id"] != Sheets.main_id()}
                  id="sheet-remove"
                  event="remove_sheet"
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
          id="sheet-add"
          class="flex h-8 cursor-pointer list-none items-center gap-1 rounded-lg px-2 text-sm text-base-content/60 transition-colors hover:bg-base-content/5 hover:text-base-content"
          title="Add a sheet to this canvas"
        >
          <.icon name="hero-plus" class="size-4" />
          <span>{if @count == 1, do: "Add sheet", else: "Sheet"}</span>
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
            id={"sheet-add-#{mode}"}
            phx-click="add_sheet"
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
