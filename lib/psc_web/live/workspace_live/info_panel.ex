defmodule PscWeb.WorkspaceLive.InfoPanel do
  @moduledoc """
  The Info view of a canvas: the details that are not part of the editing
  surface (name, description), who the canvas is shared with, and the
  read-only facts about it.

  The name keeps its own form id here, because the editor toolbar renders the
  same value under `canvas-name-form`. Both forms send `update_name`, both are
  bound to the LiveView's `c_name`, and only one panel is visible at a time.
  """

  use Phoenix.Component

  import PscWeb.Components.Section, only: [section: 1]
  import PscWeb.CoreComponents, only: [icon: 1]

  alias Psc.Agent.Config, as: AgentConfig
  alias Psc.Canvas.Canvases
  alias Psc.Canvas.Fulcrums
  alias Psc.Canvas.Structure
  alias PscWeb.Components.AgentConfigEditor
  alias PscWeb.Components.UI.Button, as: UIButton

  attr :workspace, :map, required: true
  attr :cells, :map, required: true
  attr :doc, :map, required: true, doc: "the whole workspace map, every canvas"
  attr :canvases, :list, required: true
  attr :canvas, :string, required: true, doc: "the canvas shown in the editor"
  attr :renaming_canvas, :string, default: nil
  attr :c_name, :string, required: true
  attr :c_desc, :string, default: ""
  attr :can_share?, :boolean, required: true
  attr :agent_config, :map, required: true
  attr :agent_files, :list, required: true
  attr :agent_uploads, :map, required: true
  attr :agent_can_edit?, :boolean, default: true
  attr :agent_source_name, :string, default: nil
  attr :agent_drift?, :boolean, default: false
  attr :agent_dirty?, :boolean, default: false

  def panel(assigns) do
    ~H"""
    <div id="canvas-info" class="w-full">
      <div class="mx-auto w-full max-w-2xl space-y-3 pb-2 md:max-w-3xl lg:max-w-4xl 2xl:max-w-5xl">
        <.section id="canvas-info-details" title="Details" hint="Name and description">
          <div class="space-y-4">
            <.form for={%{}} id="canvas-info-name-form" phx-change="update_name">
              <label
                for="canvas-info-name"
                class="mb-1 block text-xs font-medium uppercase tracking-wide text-base-content/50"
              >
                Name
              </label>

              <input
                id="canvas-info-name"
                name="value"
                type="text"
                value={@c_name}
                phx-debounce="1000"
                placeholder="Untitled workspace"
                class="w-full rounded-lg border border-base-content/10 bg-base-200 px-3.5 py-2.5 text-sm text-base-content transition-colors placeholder-base-content/40 focus:border-primary/50 focus:ring-2 focus:ring-primary/35 focus:ring-inset focus:outline-none"
              />
            </.form>

            <.form for={%{}} id="canvas-description-form" phx-change="update_description">
              <label
                for="canvas-info-description"
                class="mb-1 block text-xs font-medium uppercase tracking-wide text-base-content/50"
              >
                Description
              </label>
              <textarea
                id="canvas-info-description"
                name="value"
                rows="4"
                phx-debounce="1000"
                placeholder="What is this workspace for?"
                class="w-full resize-y rounded-lg border border-base-content/10 bg-base-200 px-3.5 py-2.5 text-sm leading-6 text-base-content transition-colors placeholder-base-content/40 focus:border-primary/50 focus:ring-2 focus:ring-primary/35 focus:ring-inset focus:outline-none"
              ><%= @c_desc %></textarea>
            </.form>
          </div>
        </.section>

        <.section
          id="canvas-info-sharing"
          title="Sharing"
          hint={shared_hint(@workspace.shared_with || [])}
        >
          <div class="flex flex-col gap-3">
            <ul
              :if={@workspace.shared_with != []}
              id="canvas-info-shared-with"
              class="divide-y divide-base-content/10 rounded-lg border border-base-content/10 bg-base-100"
            >
              <li
                :for={email <- @workspace.shared_with}
                class="truncate px-3 py-2 text-sm text-base-content/80"
              >
                {email}
              </li>
            </ul>

            <p :if={@workspace.shared_with == []} class="text-sm text-base-content/60">
              Only you have access. Anyone you share with can edit this workspace with you in
              real time.
            </p>

            <div>
              <UIButton.button
                :if={@can_share?}
                type="button"
                id="info-share-button"
                variant="outline"
                size="sm"
                phx-click="open_share"
              >
                <.icon name="hero-users" class="size-4" /> Manage access
              </UIButton.button>

              <p :if={!@can_share?} class="text-xs text-base-content/50">
                Only the workspace owner can change access.
              </p>
            </div>
          </div>
        </.section>

        <%!-- The canvases are managed here; the editor's bar only switches
        between them. The events are `Editor.Canvases`'s. --%>
        <.section
          id="canvas-info-canvases"
          title="Canvases"
          hint={canvases_hint(length(@canvases))}
        >
          <ul class="divide-y divide-base-content/10">
            <li
              :for={{c, index} <- Enum.with_index(@canvases)}
              id={"canvas-info-canvas-" <> c["id"]}
              class="flex items-center gap-3 py-2"
            >
              <%= if @renaming_canvas == c["id"] do %>
                <.form
                  for={%{}}
                  id="canvas-info-rename-form"
                  phx-submit="rename_canvas"
                  class="flex min-w-0 flex-1 items-center gap-1"
                >
                  <input type="hidden" name="canvas" value={c["id"]} />
                  <input
                    id="canvas-info-rename-input"
                    name="name"
                    value={c["name"]}
                    maxlength="60"
                    phx-mounted={Phoenix.LiveView.JS.focus()}
                    phx-keydown="cancel_rename_canvas"
                    phx-key="Escape"
                    aria-label="Canvas name"
                    class="h-8 min-w-0 flex-1 rounded-lg border border-primary/50 bg-base-200 px-2 text-sm text-base-content focus:outline-none focus:ring-2 focus:ring-primary/35"
                  />
                  <.row_button icon="hero-check" label="Save canvas name" type="submit" />
                  <.row_button
                    icon="hero-x-mark"
                    label="Cancel renaming"
                    event="cancel_rename_canvas"
                  />
                </.form>
              <% else %>
                <div class="min-w-0 flex-1">
                  <p class="truncate text-sm font-medium text-base-content" title={c["name"]}>
                    {c["name"]}
                    <span
                      :if={c["id"] == @canvas and length(@canvases) > 1}
                      class="ml-1 text-xs font-normal text-base-content/45"
                    >
                      · in the editor
                    </span>
                  </p>
                  <p class="text-xs text-base-content/50">
                    {layout_label(Canvases.view(@doc, c["id"]))}
                  </p>
                </div>

                <div class="flex shrink-0 items-center">
                  <UIButton.button
                    type="button"
                    id={"canvas-info-edit-" <> c["id"]}
                    variant="outline"
                    size="sm"
                    phx-click="edit_canvas"
                    phx-value-id={c["id"]}
                    aria-label={"Edit " <> c["name"] <> " in the editor"}
                    class="mr-1 gap-1.5"
                  >
                    <.icon name="hero-pencil-square" class="size-4" /> Edit
                  </UIButton.button>
                  <.row_button
                    id={"canvas-info-rename-" <> c["id"]}
                    icon="hero-pencil"
                    label={"Rename " <> c["name"]}
                    event="start_rename_canvas"
                    value={c["id"]}
                  />
                  <.row_button
                    id={"canvas-info-move-up-" <> c["id"]}
                    placeholder={index == 0}
                    icon="hero-arrow-up"
                    label={"Move " <> c["name"] <> " up"}
                    event="move_canvas"
                    value={c["id"]}
                    step="-1"
                  />
                  <.row_button
                    id={"canvas-info-move-down-" <> c["id"]}
                    placeholder={index == length(@canvases) - 1}
                    icon="hero-arrow-down"
                    label={"Move " <> c["name"] <> " down"}
                    event="move_canvas"
                    value={c["id"]}
                    step="1"
                  />
                  <.row_button
                    id={"canvas-info-remove-" <> c["id"]}
                    placeholder={c["id"] == Canvases.main_id()}
                    icon="hero-trash"
                    label={"Remove " <> c["name"]}
                    event="remove_canvas"
                    value={c["id"]}
                    confirm={remove_confirm(c["name"])}
                    danger
                  />
                </div>
              <% end %>
            </li>
          </ul>

          <div
            :if={length(@canvases) < Canvases.max_canvases()}
            class="mt-3 flex flex-wrap items-center gap-2"
          >
            <span class="text-sm text-base-content/60">Add a canvas:</span>
            <UIButton.button
              :for={
                {mode, label, icon} <- [
                  {"table", "Table", "hero-table-cells"},
                  {"bento", "Bento board", "hero-squares-2x2"},
                  {"image", "Image board", "hero-photo"}
                ]
              }
              type="button"
              id={"canvas-info-add-" <> mode}
              variant="outline"
              size="sm"
              phx-click="add_canvas"
              phx-value-mode={mode}
              class="gap-1.5"
            >
              <.icon name={icon} class="size-4" /> {label}
            </UIButton.button>
          </div>
        </.section>

        <.section
          id="canvas-info-agent"
          title="Agent"
          hint={agent_hint(@agent_config, @agent_files)}
        >
          <AgentConfigEditor.editor
            config={@agent_config}
            files={@agent_files}
            uploads={@agent_uploads}
            id_prefix="canvas"
            can_edit?={@agent_can_edit?}
            show_save?
            show_reset?={not is_nil(@agent_source_name)}
            dirty?={@agent_dirty?}
            source_name={@agent_source_name}
            drift?={@agent_drift?}
          />
        </.section>

        <%!-- The canvas's own fulcrum setting. It starts as the template's and
        changing it here is a setting, not an edit: it starts no version and
        loading a version keeps it. --%>
        <.section
          id="canvas-info-fulcrums"
          title="Fulcrums"
          hint={fulcrums_hint(@cells)}
        >
          <p class="max-w-lg text-sm text-base-content/60">
            {Fulcrums.blurb(Fulcrums.mode(@cells))}
          </p>

          <div class="mt-3 flex flex-wrap items-center gap-2">
            <button
              :for={mode <- Fulcrums.modes()}
              type="button"
              id={"canvas-fulcrum-mode-" <> mode}
              phx-click="set_fulcrum_mode"
              phx-value-mode={mode}
              aria-pressed={to_string(Fulcrums.mode(@cells) == mode)}
              class={[
                "rounded-lg border px-3 py-1.5 text-sm font-medium transition-colors focus:outline-none focus-visible:ring-2 focus-visible:ring-primary",
                Fulcrums.mode(@cells) == mode && "border-primary/50 bg-primary/10 text-base-content",
                Fulcrums.mode(@cells) != mode &&
                  "border-base-content/15 bg-base-200 text-base-content/60 hover:border-base-content/30 hover:text-base-content"
              ]}
            >
              {Fulcrums.label(mode)}
            </button>

            <UIButton.button
              :if={Fulcrums.enabled?(@cells)}
              type="button"
              id="canvas-info-edit-fulcrums"
              variant="outline"
              size="sm"
              phx-click="edit_fulcrums"
              class="ml-auto gap-1.5"
            >
              <.icon name="hero-pencil-square" class="size-4" /> Edit fulcrums
            </UIButton.button>
          </div>
        </.section>

        <.section id="canvas-info-about" title="About" hint="Layout, notes and ownership">
          <dl class="grid grid-cols-[minmax(5rem,auto)_1fr] items-baseline gap-x-4 gap-y-2 text-sm">
            <dt class="text-base-content/50">Layout</dt>

            <dd class="text-base-content">{layout_label(@cells)}</dd>

            <dt class="text-base-content/50">Notes</dt>

            <dd class="text-base-content">{notes_label(@workspace.notes_mode)}</dd>

            <dt :if={@workspace.author} class="text-base-content/50">Owner</dt>

            <dd :if={@workspace.author} class="truncate text-base-content">
              {@workspace.author.email}
            </dd>

            <dt class="text-base-content/50">Created</dt>

            <dd class="text-base-content">{created_at_label(@workspace.inserted_at)}</dd>
          </dl>
        </.section>
      </div>
    </div>
    """
  end

  attr :id, :string, default: nil
  attr :icon, :string, required: true
  attr :label, :string, required: true
  attr :type, :string, default: "button"
  attr :event, :string, default: nil
  attr :value, :string, default: nil
  attr :step, :string, default: nil
  attr :confirm, :string, default: nil
  attr :danger, :boolean, default: false

  attr :placeholder, :boolean,
    default: false,
    doc: "keeps the button's slot empty, so the rows' buttons line up"

  defp row_button(%{placeholder: true} = assigns) do
    ~H"""
    <span class="inline-block size-8" aria-hidden="true"></span>
    """
  end

  defp row_button(assigns) do
    ~H"""
    <button
      type={@type}
      id={@id}
      phx-click={@event}
      phx-value-id={@value}
      phx-value-step={@step}
      data-confirm={@confirm}
      aria-label={@label}
      title={@label}
      class={[
        "inline-flex size-8 items-center justify-center rounded-lg hover:bg-base-content/5",
        @danger && "text-error/80 hover:text-error",
        !@danger && "text-base-content/60 hover:text-base-content"
      ]}
    >
      <.icon name={@icon} class="size-4" />
    </button>
    """
  end

  defp remove_confirm(name),
    do:
      "Remove \"#{name}\" and everything on it? You can still load an earlier version from History."

  defp canvases_hint(1), do: "1 canvas"
  defp canvases_hint(count), do: "#{count} canvases"

  defp fulcrums_hint(cells) do
    count = length(Fulcrums.list(cells))
    label = Fulcrums.label(Fulcrums.mode(cells))

    cond do
      not Fulcrums.enabled?(cells) -> "Off"
      count == 1 -> "1 fulcrum · #{label}"
      true -> "#{count} fulcrums · #{label}"
    end
  end

  defp agent_hint(config, files) do
    [
      role_hint(length(List.wrap(Map.get(config, "roles")))),
      "#{length(AgentConfig.enabled_tool_names(config))} tools",
      file_hint(length(files))
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join(" · ")
  end

  defp role_hint(0), do: nil
  defp role_hint(1), do: "1 role"
  defp role_hint(count), do: "#{count} roles"

  defp file_hint(0), do: nil
  defp file_hint(1), do: "1 file"
  defp file_hint(count), do: "#{count} files"

  defp shared_hint([]), do: "Only you"
  defp shared_hint([_email]), do: "1 person"
  defp shared_hint(emails), do: "#{length(emails)} people"

  defp layout_label(cells) do
    case Structure.mode(cells) do
      :bento -> "Bento board"
      :image -> "Image board"
      _ -> "Table"
    end
  end

  defp notes_label("single"), do: "Scratchpad (single note)"
  defp notes_label(_mode), do: "Multiple notes"

  defp created_at_label(nil), do: "—"
  defp created_at_label(%DateTime{} = at), do: Calendar.strftime(at, "%b %-d, %Y")
  defp created_at_label(%NaiveDateTime{} = at), do: Calendar.strftime(at, "%b %-d, %Y")
end
