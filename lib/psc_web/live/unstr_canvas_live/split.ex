defmodule PscWeb.UnstrCanvasLive.Split do
  @moduledoc """
  Two canvases side by side.

  Each pane frames the ordinary canvas editor (`/canvas/:id?embed=1`), so both
  canvases keep everything they have alone: their own tabs, live updates,
  presence, versions, notes and agent. Nothing links the two canvases; the
  page only puts them next to each other.

  `/canvas/:id/beside` shows the canvas with a picker for the second one, and
  `/canvas/:id/beside/:other_id` shows both. Choosing another canvas patches
  the URL, so the left frame is not reloaded. Below the `lg` breakpoint there
  is room for one editor, and a switch picks which pane is shown.
  """
  use PscWeb, :live_view

  alias Psc.Canvas

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case fetch_canvas(id, socket) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Canvas not found")
         |> redirect(to: ~p"/canvas")}

      left ->
        {:ok,
         socket
         |> assign(:left, left)
         |> assign(:right, nil)
         |> assign(:focus, "left")
         |> assign(:choices, nil)}
    end
  end

  @impl true
  def handle_params(%{"other_id" => other_id}, _url, socket) do
    case fetch_canvas(other_id, socket) do
      nil ->
        {:noreply,
         socket
         |> put_flash(:error, "Canvas not found")
         |> push_patch(to: ~p"/canvas/#{socket.assigns.left.id}/beside", replace: true)}

      right ->
        {:noreply,
         socket
         |> assign(:right, right)
         |> assign(:focus, "left")
         |> assign(:page_title, "#{socket.assigns.left.name} · #{right.name}")}
    end
  end

  def handle_params(_params, _url, socket) do
    {:noreply,
     socket
     |> assign(:right, nil)
     |> assign(:focus, "right")
     |> assign(:choices, choices(socket))
     |> assign(:page_title, "#{socket.assigns.left.name} · side by side")}
  end

  @impl true
  def handle_event("focus_pane", %{"pane" => pane}, socket) when pane in ["left", "right"] do
    {:noreply, assign(socket, :focus, pane)}
  end

  defp fetch_canvas(id, socket) do
    with {:ok, _uuid} <- Ecto.UUID.cast(id),
         %{} = canvas <- Canvas.get_unstr_canvas_with_author(id),
         true <- Canvas.can_access_unstr_canvas?(canvas, socket.assigns.current_scope.user.email) do
      canvas
    else
      _ -> nil
    end
  end

  # The canvases the user can open: their own, then the ones shared with them.
  defp choices(socket) do
    user = socket.assigns.current_scope.user

    (Canvas.list_user_unstr_canvases(user.id) ++ Canvas.list_shared_unstr_canvases(user.email))
    |> Enum.uniq_by(& &1.id)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      header_title="Side by side"
      header_section="Canvases"
      fill_height
      main_class="px-2 py-2 sm:px-4"
      container_class="flex min-h-0 w-full max-w-none flex-1 flex-col gap-2"
    >
      <:header_actions>
        <.link
          :if={@right}
          id="split-swap"
          navigate={~p"/canvas/#{@right.id}/beside/#{@left.id}"}
          class="inline-flex h-8 items-center gap-1.5 rounded-lg border border-base-content/10 px-3 text-sm text-base-content/70 transition-colors hover:bg-base-content/5 hover:text-base-content"
          title="Swap the two canvases"
        >
          <.icon name="hero-arrows-right-left" class="size-4" />
          <span class="hidden sm:inline">Swap</span>
        </.link>
      </:header_actions>

      <div
        id="split-pane-switch"
        role="tablist"
        aria-label="Shown canvas"
        class="flex shrink-0 gap-1 rounded-lg border border-base-content/10 p-1 lg:hidden"
      >
        <button
          :for={
            {pane, label} <- [
              {"left", @left.name},
              {"right", (@right && @right.name) || "Pick a canvas"}
            ]
          }
          type="button"
          role="tab"
          id={"split-switch-#{pane}"}
          aria-selected={to_string(@focus == pane)}
          phx-click="focus_pane"
          phx-value-pane={pane}
          class={[
            "min-w-0 flex-1 truncate rounded-md px-3 py-1.5 text-sm transition-colors",
            @focus == pane && "bg-base-content/10 font-medium text-base-content",
            @focus != pane && "text-base-content/60 hover:bg-base-content/5"
          ]}
        >
          {label}
        </button>
      </div>

      <div id="split-view" class="grid min-h-0 flex-1 gap-2 lg:grid-cols-2">
        <section
          id="split-left"
          class={["min-h-0 flex-col gap-1", (@focus == "left" && "flex") || "hidden lg:flex"]}
        >
          <.pane_bar
            canvas={@left}
            close_to={if @right, do: ~p"/canvas/#{@right.id}", else: ~p"/canvas/#{@left.id}"}
          />
          <.pane_frame id="split-frame-left" canvas={@left} />
        </section>

        <section
          id="split-right"
          class={["min-h-0 flex-col gap-1", (@focus == "right" && "flex") || "hidden lg:flex"]}
        >
          <%= if @right do %>
            <.pane_bar canvas={@right} close_to={~p"/canvas/#{@left.id}"}>
              <.link
                id="split-change"
                patch={~p"/canvas/#{@left.id}/beside"}
                class="rounded-md px-2 py-1 text-xs text-base-content/60 transition-colors hover:bg-base-content/5 hover:text-base-content"
              >
                Change
              </.link>
            </.pane_bar>
            <.pane_frame id="split-frame-right" canvas={@right} />
          <% else %>
            <.picker left={@left} choices={@choices} />
          <% end %>
        </section>
      </div>
    </Layouts.app>
    """
  end

  attr :canvas, :map, required: true
  attr :close_to, :string, required: true
  slot :inner_block

  defp pane_bar(assigns) do
    ~H"""
    <div class="flex shrink-0 items-center gap-1 px-1">
      <span class="min-w-0 flex-1 truncate text-sm font-medium text-base-content" title={@canvas.name}>
        {@canvas.name}
      </span>
      {render_slot(@inner_block)}
      <.link
        navigate={~p"/canvas/#{@canvas.id}"}
        class="inline-flex size-7 items-center justify-center rounded-md text-base-content/60 transition-colors hover:bg-base-content/5 hover:text-base-content"
        title="Open this canvas on its own"
        aria-label={"Open #{@canvas.name} on its own"}
      >
        <.icon name="hero-arrow-top-right-on-square" class="size-4" />
      </.link>
      <.link
        navigate={@close_to}
        class="inline-flex size-7 items-center justify-center rounded-md text-base-content/60 transition-colors hover:bg-base-content/5 hover:text-base-content"
        title="Close this pane"
        aria-label={"Close #{@canvas.name}"}
      >
        <.icon name="hero-x-mark" class="size-4" />
      </.link>
    </div>
    """
  end

  attr :id, :string, required: true
  attr :canvas, :map, required: true

  # The frame's id carries the canvas, so choosing another canvas replaces the
  # element instead of patching its `src` into the running editor.
  defp pane_frame(assigns) do
    ~H"""
    <iframe
      id={"#{@id}-#{@canvas.id}"}
      src={~p"/canvas/#{@canvas.id}?#{[embed: 1]}"}
      title={@canvas.name}
      class="min-h-0 w-full flex-1 rounded-xl border border-base-content/10 bg-base-100"
    ></iframe>
    """
  end

  attr :left, :map, required: true
  attr :choices, :list, required: true

  defp picker(assigns) do
    ~H"""
    <div
      id="split-picker"
      class="flex min-h-0 flex-1 flex-col gap-3 rounded-xl border border-dashed border-base-content/20 p-4"
    >
      <div class="shrink-0">
        <h2 class="text-base font-semibold text-base-content">Open a canvas beside this one</h2>
        <p class="text-sm text-base-content/60">
          Both stay live: edits, versions and notes belong to each canvas as usual.
        </p>
      </div>
      <ul class="min-h-0 flex-1 space-y-1 overflow-y-auto">
        <li :for={canvas <- @choices}>
          <.link
            id={"split-pick-#{canvas.id}"}
            patch={~p"/canvas/#{@left.id}/beside/#{canvas.id}"}
            class="flex items-center gap-3 rounded-lg border border-base-content/10 px-3 py-2 transition-colors hover:border-base-content/20 hover:bg-base-content/5"
          >
            <span class="min-w-0 flex-1">
              <span class="block truncate text-sm font-medium text-base-content">
                {canvas.name}
              </span>
              <span class="block truncate text-xs text-base-content/55">
                {if canvas.id == @left.id,
                  do: "This canvas again, in a second view",
                  else: canvas.author && canvas.author.email}
              </span>
            </span>
            <.icon name="hero-chevron-right" class="size-4 shrink-0 text-base-content/40" />
          </.link>
        </li>
      </ul>
    </div>
    """
  end
end
