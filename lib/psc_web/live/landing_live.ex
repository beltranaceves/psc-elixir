defmodule PscWeb.LandingLive do
  @moduledoc """
  The public landing page at `/`.

  Anonymous visitors get a product tour; signed-in users are sent straight to
  their workspaces, as `/` always did. Everything shows the same fictional
  workspace, ShiftSmart, with the canvases of the built-in template (see
  `PscWeb.LandingLive.Demo`). Nothing here reads or writes real workspaces.

  The page is a scroll-driven tour (`#landing-tour`). On wide screens the hero
  lies over a big, dimmed app window at the top; the first scroll fades the
  hero out and docks the window into the left column, and text steps appear on
  the right. On phones the hero sits above the window.
  As a step crosses the middle of the viewport, the `.LandingTour` hook shows
  that step's state in the window: teammates editing live, the agent pane, the
  three kinds of canvas and an insights scan. The tour is client-side
  (`phx-update="ignore"`); elements list the steps they belong to in `data-on`,
  and the hook marks them `data-shown`. The notes preview runs on the server.
  """
  use PscWeb, :live_view

  alias PscWeb.LandingLive.Demo

  @github_url "https://github.com/beltranaceves/psc-elixir"

  @providers ["Anthropic", "OpenAI", "Google", "OpenRouter", "Self-hosted"]

  @impl true
  def mount(_params, _session, socket) do
    if socket.assigns.current_scope && socket.assigns.current_scope.user do
      {:ok, redirect(socket, to: ~p"/canvas")}
    else
      {:ok,
       socket
       |> assign(
         page_title: "Structured canvases for teams and agents",
         github_url: @github_url,
         providers: @providers
       )}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      container_class="mx-auto w-full max-w-[96rem]"
      main_class="px-4 sm:px-6 lg:px-8"
    >
      <%!-- Scroll-driven tour --%>
      <section
        id="landing-tour"
        phx-hook=".LandingTour"
        phx-update="ignore"
        data-step="collab"
        class="relative lg:grid lg:grid-cols-[minmax(0,5fr)_minmax(0,2fr)] lg:gap-12"
      >
        <%!-- Hero. On wide screens it lies over the big, dimmed window at the
        top of the page and fades out as the window docks. --%>
        <div
          id="landing-hero"
          data-hero
          class="relative z-30 pt-16 pb-10 text-center sm:pt-24 lg:pointer-events-none lg:absolute lg:inset-x-0 lg:top-0 lg:flex lg:h-[calc(100dvh-3.5rem)] lg:flex-col lg:items-center lg:justify-center lg:p-0"
        >
          <%!-- A soft fade behind the copy keeps it readable over the canvas. --%>
          <div class="pointer-events-none absolute inset-0 -z-10 hidden bg-[radial-gradient(ellipse_42%_36%_at_center,color-mix(in_oklab,var(--color-base-100)_94%,transparent)_55%,transparent_100%)] lg:block">
          </div>
          <div class="lg:pointer-events-auto">
            <a
              id="landing-partner"
              href="https://www.cs.aau.dk/"
              target="_blank"
              rel="noopener"
              class="inline-flex items-center gap-2 rounded-full border border-base-content/15 bg-base-100 px-3 py-1 text-xs text-base-content/70 transition-colors hover:border-base-content/30 hover:text-base-content"
            >
              <.aau_mark class="size-4" /> In collaboration with Aalborg University
            </a>
            <h1 class="mx-auto mt-6 max-w-3xl text-4xl font-semibold tracking-tight text-balance sm:text-5xl">
              Structured canvases your team and your agents fill in together
            </h1>
            <p class="mx-auto mt-5 max-w-xl text-base text-base-content/70 text-pretty sm:text-lg">
              Design a template once, turn it into live workspaces, edit them in real time,
              and bring your own model to reason over them.
            </p>
            <div class="mt-8 flex flex-wrap items-center justify-center gap-3">
              <.link
                id="landing-get-started"
                navigate={~p"/users/register"}
                class="inline-flex items-center gap-2 rounded-lg bg-primary px-5 py-2.5 text-sm font-medium text-primary-content transition-opacity hover:opacity-90"
              >
                Get started <.icon name="hero-arrow-right" class="size-4" />
              </.link>
              <a
                id="landing-github"
                href={@github_url}
                class="inline-flex items-center gap-2 rounded-lg border border-base-content/15 px-5 py-2.5 text-sm font-medium transition-colors hover:bg-base-content/5"
              >
                <.github_mark class="size-4" /> View on GitHub
              </a>
            </div>
          </div>
        </div>

        <%!-- The sticky app window --%>
        <%!-- Hidden until the hook has sized and placed the window, then faded
        in: the server render can't know the viewport, so showing it earlier
        would make it jump into place after the page connects. --%>
        <div
          data-window
          class="sticky top-0 z-20 -mx-4 bg-base-100 px-4 pt-4 pb-3 opacity-0 transition-opacity duration-700 ease-out after:pointer-events-none after:absolute after:inset-x-0 after:top-full after:h-6 after:bg-linear-to-b after:from-base-100 after:to-transparent data-ready:opacity-100 sm:-mx-6 sm:px-6 lg:top-6 lg:mx-0 lg:self-start lg:bg-transparent lg:px-0 lg:pt-0 lg:after:hidden"
        >
          <div
            data-frame
            class="relative aspect-[760/470] w-full origin-top-left overflow-hidden rounded-2xl border border-base-content/10 shadow-md lg:shadow-2xl"
          >
            <div
              id="landing-tour-stage"
              data-stage
              class="absolute top-0 left-0 flex h-[470px] w-[760px] origin-top-left flex-col bg-base-200 text-base-content"
            >
              <%!-- Window chrome: workspace, canvas bar, presence --%>
              <div class="flex h-12 shrink-0 items-center gap-3 border-b border-base-content/10 px-4">
                <span class="flex gap-1">
                  <span class="size-2.5 rounded-full bg-base-content/15"></span>
                  <span class="size-2.5 rounded-full bg-base-content/15"></span>
                  <span class="size-2.5 rounded-full bg-base-content/15"></span>
                </span>
                <span class="text-sm font-semibold">{Demo.workspace_name()}</span>
                <%!-- The canvas bar while editing; the workspace's view strip,
                with Analysis or Notes open, during those steps. --%>
                <div
                  data-on="collab agent table bento image"
                  data-shown
                  class="hidden gap-1 rounded-lg bg-base-content/5 p-0.5 text-xs data-shown:flex"
                >
                  <.tour_tab on="collab agent table" label={Demo.psc_name()} />
                  <.tour_tab on="bento" label={Demo.bmc_name()} />
                  <.tour_tab on="image" label="Market map" />
                </div>
                <div
                  data-on="insights notes"
                  class="hidden items-center gap-0.5 rounded-lg border border-base-content/25 bg-base-content/5 px-1 py-0.5 text-xs data-shown:flex"
                >
                  <span
                    :for={{tab, icon, on} <- view_tabs()}
                    data-on={on}
                    title={tab}
                    class="group/tab flex items-center gap-1 rounded-md px-2 py-1 font-medium text-base-content/50 data-shown:bg-base-100 data-shown:text-base-content data-shown:shadow-sm"
                  >
                    <.icon name={icon} class="size-3.5" />
                    <span :if={on} class="hidden group-data-shown/tab:inline">{tab}</span>
                  </span>
                </div>
                <div class="ml-auto flex items-center gap-2 text-[11px] text-base-content/50">
                  <.presence />
                  <span data-version>v12</span>
                </div>
              </div>

              <div class="relative min-h-0 flex-1">
                <%!-- Problem–Solution Canvas: collaboration, agent, table --%>
                <.tour_layer on="collab agent table" class="p-3">
                  <div data-cursor-root class="relative">
                    <.psc_table id="landing-tour-psc" dense row_labels>
                      <:cell :let={cell}>
                        <span
                          :if={cell.key == "inner_environment"}
                          data-own
                          contenteditable="true"
                          aria-label="Inner Environment"
                          class="block min-h-8 rounded text-[11px] leading-snug outline-none ring-primary/40 focus:ring-1 empty:before:text-base-content/40 empty:before:content-['Click_and_type…']"
                        ></span>
                        <.psc_fields
                          :if={cell.key != "inner_environment"}
                          fields={cell.fields}
                          anchor={cell.key}
                          dense
                        />
                      </:cell>
                    </.psc_table>
                    <%!-- Teammates' cursors; the hook moves them from cell to cell. --%>
                    <div
                      data-on="collab"
                      data-shown
                      class="pointer-events-none opacity-0 transition-opacity duration-300 data-shown:opacity-100"
                    >
                      <.cursor actor="ana" name="Ana" class="bg-success text-success-content" />
                      <.cursor actor="leo" name="Leo" class="bg-info text-info-content" />
                      <.cursor actor="mika" name="Mika" class="bg-warning text-warning-content" />
                    </div>
                  </div>
                </.tour_layer>

                <%!-- Business Model Canvas: bento --%>
                <.tour_layer on="bento" class="flex flex-col p-3">
                  <.bmc_board id="landing-tour-bmc">
                    <:card :let={card}>
                      <p class="line-clamp-6 text-[11px] leading-snug">{card.text}</p>
                    </:card>
                  </.bmc_board>
                </.tour_layer>

                <%!-- The Analysis tab: overview tiles, then the insights scan --%>
                <.tour_layer on="insights" class="overflow-hidden bg-base-100 px-5 py-3.5">
                  <.analysis_panel providers={@providers} />
                </.tour_layer>

                <%!-- The Notes tab: the list, and the open note's Markdown editor --%>
                <.tour_layer on="notes" class="bg-base-100 px-5 py-4">
                  <.notes_panel />
                </.tour_layer>

                <%!-- Image canvas: a market map pinned on a picture --%>
                <.tour_layer on="image" class="flex items-center justify-center p-3">
                  <div class="relative aspect-[16/10] h-full max-w-full overflow-hidden rounded-xl">
                    <img
                      src={~p"/images/image-board-blueprint.svg"}
                      alt=""
                      class="absolute inset-0 size-full object-cover opacity-80"
                    />
                    <div
                      :for={label <- Demo.image_labels()}
                      class="absolute rounded-lg border border-base-content/10 bg-base-100 px-2.5 py-2 text-xs leading-snug shadow-sm"
                      style={label.style}
                    >
                      <p class="font-semibold">{label.label}</p>
                      <p class="text-base-content/70">{label.text}</p>
                    </div>
                  </div>
                </.tour_layer>

                <%!-- Agent pane, sliding over the canvas --%>
                <aside
                  id="landing-tour-agent"
                  data-on="agent"
                  class="absolute inset-y-0 right-0 flex w-[310px] translate-x-full flex-col border-l border-base-content/10 bg-base-100 opacity-0 shadow-2xl transition duration-500 ease-out data-shown:translate-x-0 data-shown:opacity-100"
                >
                  <div class="flex items-center gap-2 border-b border-base-content/10 px-3 py-2.5 text-xs">
                    <.icon name="hero-sparkles" class="size-4 text-primary" />
                    <span class="font-semibold">Agent</span>
                    <span class="rounded bg-base-content/5 px-1.5 py-0.5 text-base-content/60">
                      Reviewer
                    </span>
                    <span class="ml-auto text-base-content/50">
                      via <span data-provider-label>{hd(@providers)}</span>
                    </span>
                  </div>
                  <div class="flex min-h-0 flex-1 flex-col overflow-hidden p-3 text-xs">
                    <div data-agent-log class="flex flex-col gap-2"></div>
                  </div>
                  <%!-- The composer: the hook types the question here and sends it. --%>
                  <div class="border-t border-base-content/10 p-3">
                    <div
                      data-agent-input
                      class="flex items-end gap-2 rounded-lg border border-base-content/10 py-1.5 pr-1.5 pl-3 text-xs transition-colors data-focused:border-primary/50"
                    >
                      <p class="min-w-0 flex-1 py-0.5 leading-snug break-words">
                        <span data-agent-draft></span><span
                          data-agent-caret
                          class="ml-px hidden h-3 w-0.5 translate-y-0.5 animate-pulse bg-primary"
                        ></span><span data-agent-placeholder class="text-base-content/40">Ask about this workspace…</span>
                      </p>
                      <span
                        data-agent-send
                        class="flex size-6 shrink-0 items-center justify-center rounded-md text-base-content/30 transition duration-150"
                      >
                        <.icon name="hero-paper-airplane" class="size-3.5" />
                      </span>
                    </div>
                  </div>
                </aside>
              </div>
            </div>
          </div>

          <%!-- Progress through the stages --%>
          <ol data-progress class="mt-3 hidden justify-center gap-5 text-xs lg:flex">
            <.tour_progress on="collab" label="Collaborate" />
            <.tour_progress on="agent" label="Ask the agent" />
            <.tour_progress on="table bento image" label="Pick a canvas" />
            <.tour_progress on="insights" label="Find the gaps" />
            <.tour_progress on="notes" label="Keep notes" />
          </ol>
        </div>

        <%!-- The text steps --%>
        <%!-- On wide screens the first step waits until the window has docked:
        with 80vh steps and the window pinned 24px down, a 60vh − 24px lead puts its centre (its snap point) in
        the middle of the screen exactly when docking completes. --%>
        <div data-steps class="pb-[30vh] lg:pt-[calc(60vh-24px)] lg:pb-[10vh]">
          <.tour_step
            step="collab"
            eyebrow="Real-time collaboration"
            title="Edit together, see who's where"
          >
            Every change reaches everyone instantly. Presence shows who is in which cell, and
            each field is last-write-wins, so there is nothing to merge.
            <:point>Live cursors and presence</:point>
            <:point>Versions you can name, load or fork</:point>
            <:point>Try it: click Inner Environment and type</:point>
          </.tour_step>

          <.tour_step
            step="agent"
            eyebrow="Agentic, bring your own key"
            title="An agent that reads your canvases"
          >
            Chat with an agent scoped to the workspace. It reads every canvas, the notes and
            the reference files through tools — with your key, your model and your provider.
            <:extra>
              <div class="mt-5 flex flex-wrap gap-1.5">
                <button
                  :for={{provider, i} <- Enum.with_index(@providers)}
                  type="button"
                  data-provider={provider}
                  data-selected={i == 0}
                  class="rounded-full border border-base-content/15 px-3 py-1 text-xs transition-colors hover:bg-base-content/5 data-selected:border-primary/40 data-selected:bg-primary/10 data-selected:text-primary"
                >
                  {provider}
                </button>
              </div>
            </:extra>
            <:point>Templates ship a prompt, roles and reference files</:point>
            <:point>An MCP endpoint opens the same tools to external agents</:point>
          </.tour_step>

          <.tour_step
            step="canvases"
            eyebrow="Three kinds of canvas"
            title="Table, bento or image"
          >
            A strict matrix like the Problem–Solution Canvas, free-form cards like the Business
            Model Canvas, or labels pinned to a picture — all in one workspace.
            <:extra>
              <div class="mt-5 flex flex-wrap gap-1.5">
                <button
                  :for={{view, label} <- [{"bento", "Bento"}, {"image", "Image"}, {"table", "Table"}]}
                  type="button"
                  id={"landing-view-#{view}"}
                  data-view={view}
                  data-on={view}
                  class="rounded-full border border-base-content/15 px-3 py-1 text-xs transition-colors hover:bg-base-content/5 data-shown:border-primary/40 data-shown:bg-primary/10 data-shown:text-primary"
                >
                  {label}
                </button>
              </div>
            </:extra>
          </.tour_step>

          <.tour_step
            step="insights"
            eyebrow="Built-in insights"
            title="Find the gaps before the meeting"
          >
            Deterministic checks spot empty, stale and duplicated cells in milliseconds. Add an
            optional AI review to judge whether each answer is still relevant.
          </.tour_step>

          <.tour_step
            step="notes"
            eyebrow="Notes"
            title="Keep the evidence next to the canvas"
          >
            Every workspace carries shared Markdown notes, from interview logs to a Deep Dive
            that tracks the evidence behind each block. They save and sync like the canvas.
            <:point>Edited together, with live presence</:point>
            <:point>Readable by the agent and the AI review</:point>
            <:point>A list of notes, or a single scratchpad per workspace</:point>
          </.tour_step>
        </div>
      </section>

      <%!-- Back to the hero, from anywhere below it. The hook shows it once
      the hero has scrolled away. --%>
      <button
        type="button"
        id="landing-top"
        phx-update="ignore"
        aria-label="Back to top"
        title="Back to top"
        class="pointer-events-none fixed right-6 bottom-6 z-40 inline-flex size-11 translate-y-2 items-center justify-center rounded-full border border-base-content/15 bg-base-100 text-base-content/70 opacity-0 shadow-lg transition duration-300 hover:text-base-content data-visible:pointer-events-auto data-visible:translate-y-0 data-visible:opacity-100"
      >
        <.icon name="hero-arrow-up" class="size-5" />
      </button>
    </Layouts.app>

    <script :type={Phoenix.LiveView.ColocatedHook} name=".LandingTour">
      // The window is drawn at a fixed design size and scaled to fit.
      const W = 760
      const H = 470
      // How far from the top the window pins on wide screens (lg:top-6).
      const PIN = 24
      // The margin around the big window behind the hero.
      const GAP = 24

      // Three teammates edit the PSC in a loop. Every step undoes itself (an
      // added line is erased again, a revised phrase is put back), so the canvas
      // never drifts. They work only on the collaboration step, on screen, in a
      // visible tab; leaving the step makes them finish their edit at once.
      const ACTORS = [
        {id: "ana", color: "success", steps: [
          {cell: "potential", add: "Plus 2k restaurant groups"},
          {cell: "horizon", field: 2, keep: "Shared shift marketplace ", alt: "with staffing agencies"},
          {cell: "manifestations", add: "Overtime spikes every Friday"}
        ]},
        {id: "leo", color: "info", steps: [
          {cell: "merit_cluster", field: 1, keep: "Managers distrust ", alt: "automated schedules"},
          {cell: "mission", add: "…and every crew fair hours"},
          {cell: "leverage", field: 2, keep: "Demand forecasting ", alt: "with weather signals"}
        ]},
        {id: "mika", color: "warning", steps: [
          {cell: "solution_cluster", field: 1, keep: "Pilot: −12% labor cost in ", alt: "6 weeks, 12 sites"},
          {cell: "capabilities", add: "Explain every forecast"},
          {cell: "evolvability_cluster", field: 0, keep: "Runs on ", alt: "any POS, or a spreadsheet"},
          {cell: "outer_environment", field: 2, keep: "Payroll ", alt: "and HR platforms"}
        ]}
      ]

      const QUESTION = "Does our business model back up the Problem–Solution Canvas?"
      const TOOLS = [
        "⚙ get_canvas · Problem–Solution Canvas",
        "⚙ get_canvas · Business Model Canvas"
      ]
      const ANSWER =
        "Mostly. Value Propositions promises 12% lower labor cost, and Merit backs it with " +
        "the 8-week pilot. Two gaps: Key Partners depends on Toast and Square, but Outer " +
        "Environment lists POS APIs without that risk. And Revenue Streams prices per " +
        "location while Potential counts restaurants — check the 40k figure against groups."

      // Literal class names, so Tailwind sees them.
      const RING = {success: "ring-success/60", info: "ring-info/60", warning: "ring-warning/60"}
      const CARET = {success: "bg-success", info: "bg-info", warning: "bg-warning"}
      const SEND_ON = ["bg-primary", "text-primary-content"]
      // The lines Mika and Ana change, marked when the note's preview comes back.
      const NOTE_MARK = ["rounded", "bg-warning/15", "transition-colors", "duration-1000"]
      // The canvas views of the canvases step, in scroll order.
      const VIEWS = ["bento", "image", "table"]

      export default {
        mounted() {
          this.frame = this.el.querySelector("[data-frame]")
          this.stage = this.el.querySelector("[data-stage]")
          this.cursorRoot = this.el.querySelector("[data-cursor-root]")
          this.reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches
          this.scale = 1
          this.version = 12
          this.at = {}
          this.stopped = false

          this.onScreen = false
          this.waiters = []
          this.pending = new Set()
          this.stepTimers = []

          // On wide screens the window starts large and centred under the hero.
          // Once it pins (PIN px from the top), the next half-screen of scroll
          // docks it into the left column, shrinking it and sliding it down to
          // the vertical centre of the viewport. Elsewhere it fits its column.
          this.fit = () => {
            const column = this.frame.parentElement
            const pad = getComputedStyle(column)
            const columnW = column.clientWidth - parseFloat(pad.paddingLeft) - parseFloat(pad.paddingRight)
            const viewH = window.innerHeight
            const wide = window.matchMedia("(min-width: 1024px)").matches
            const below = wide ? this.progress.offsetHeight + 12 : 0
            // Below lg the window spans the column's width, as on a phone; the
            // height cap only bites on very short screens (a phone held
            // sideways), so some page always shows under it.
            const docked = Math.min(columnW / W, (wide ? viewH - 80 - below : viewH - 160) / H, 1.6)
            let scale = docked
            let x = (columnW - W * docked) / 2
            let y = 0
            let progress = 1

            if (wide) {
              const tourW = this.el.clientWidth
              // Before docking the window is centred in the screen below the
              // header (the tour's offset from the top of the page), with GAP
              // above and below, so it sits right behind the hero copy.
              const header = this.el.getBoundingClientRect().top + window.scrollY
              const intro = Math.min(tourW / W, (viewH - header - 2 * GAP) / H, 1.8)
              const introY = (viewH - header - H * intro) / 2
              const top = this.el.getBoundingClientRect().top
              const p = Math.min(Math.max((PIN - top) / (viewH * 0.5), 0), 1)
              progress = p * p * (3 - 2 * p)
              scale = intro + (docked - intro) * progress
              const introX = (tourW - W * intro) / 2
              x = introX + ((columnW - W * docked) / 2 - introX) * progress
              const dockedY = (viewH - H * docked - below) / 2 - PIN
              y = introY + (dockedY - introY) * progress
            }

            this.scale = scale
            this.frame.style.width = `${Math.round(W * scale)}px`
            this.frame.style.height = `${Math.round(H * scale)}px`
            this.frame.style.transform = `translate(${Math.round(x)}px, ${Math.round(y)}px)`
            this.progress.style.transform = `translate(${Math.round(x + (W * scale - columnW) / 2)}px, ${Math.round(y)}px)`
            this.stage.style.transform = `scale(${scale})`
            // Below lg the window sticks to the top as a band; the steps size
            // and centre themselves in what is left of the screen under it.
            this.band = wide ? 0 : this.el.querySelector("[data-window]").offsetHeight
            this.el.style.setProperty("--tour-band", `${this.band}px`)
            this.progress.style.opacity = progress
            this.stepsColumn.style.opacity = progress
            // The window is a dimmed backdrop under the hero until it docks.
            this.frame.style.opacity = wide ? 0.6 + 0.4 * progress : 1
            this.hero.style.opacity = wide ? Math.max(0, 1 - progress * 1.8) : 1
            this.hero.style.visibility = wide && progress > 0.6 ? "hidden" : ""
          }
          this.progress = this.el.querySelector("[data-progress]")
          this.stepsColumn = this.el.querySelector("[data-steps]")
          this.hero = this.el.querySelector("[data-hero]")
          this.onScroll = () => {
            if (this.frameRequested) return
            this.frameRequested = true
            requestAnimationFrame(() => { this.frameRequested = false; this.fit() })
          }
          this.onResize = () => {
            this.fit()
            this.observeSteps()
            Object.entries(this.at).forEach(([id, cell]) => this.place(id, cell))
          }
          this.fit()
          // Reveal on the next frame, so the fitted size paints first and only
          // the opacity animates.
          requestAnimationFrame(() => this.el.querySelector("[data-window]").toggleAttribute("data-ready", true))
          window.addEventListener("scroll", this.onScroll, {passive: true})
          window.addEventListener("resize", this.onResize)

          // Stepped scrolling on wide screens: each wheel/trackpad gesture or
          // paging key moves exactly one stop (see `snapPoints`), animated here.
          // Native scrolling stays for touch, narrow screens, ctrl+wheel zoom,
          // typing, and reduced motion.
          this.wheelTotal = 0
          this.onWheel = (e) => this.wheel(e)
          this.onKey = (e) => this.key(e)
          window.addEventListener("wheel", this.onWheel, {passive: false})
          window.addEventListener("keydown", this.onKey)
          this.toTop = document.getElementById("landing-top")
          this.onTop = () => this.stepping()
            ? this.glideTo(0)
            : window.scrollTo({top: 0, behavior: this.reduced ? "auto" : "smooth"})
          this.toTop?.addEventListener("click", this.onTop)
          this.onTopScroll = () =>
            this.toTop?.toggleAttribute("data-visible", window.scrollY > window.innerHeight * 0.5)
          window.addEventListener("scroll", this.onTopScroll, {passive: true})
          this.onTopScroll()

          this.steps = [...this.el.querySelectorAll("[data-tour-step]")]
          this.observeSteps()

          this.screenObserver = new IntersectionObserver(([entry]) => {
            this.onScreen = entry.isIntersecting
            this.refresh()
          })
          this.screenObserver.observe(this.el)
          this.refresh = this.refresh.bind(this)
          document.addEventListener("visibilitychange", this.refresh)

          this.el.querySelectorAll("[data-view]").forEach((button) =>
            button.addEventListener("click", () => this.pickView(button.dataset.view)))
          this.el.querySelectorAll("[data-provider]").forEach((button) =>
            button.addEventListener("click", () => this.pickProvider(button)))

          this.activate("collab")

          if (this.reduced) {
            ACTORS.forEach((a) => this.place(a.id, this.cell(a.steps[0].cell)))
          } else {
            ACTORS.forEach((actor, i) => this.loop(actor, i * 1400))
          }
        },
        destroyed() {
          this.stopped = true
          clearTimeout(this.quietTimer)
          cancelAnimationFrame(this.glide)
          window.removeEventListener("wheel", this.onWheel)
          window.removeEventListener("keydown", this.onKey)
          this.toTop?.removeEventListener("click", this.onTop)
          window.removeEventListener("scroll", this.onTopScroll)
          this.clearStep()
          this.pending.forEach((p) => clearTimeout(p.timer))
          this.stepObserver?.disconnect()
          this.screenObserver.disconnect()
          window.removeEventListener("scroll", this.onScroll)
          window.removeEventListener("resize", this.onResize)
          document.removeEventListener("visibilitychange", this.refresh)
        },

        // Snapping ----------------------------------------------------------------

        // Scroll positions to rest on: the top of the page (hero over the big
        // window), the centre of each step (the first one is where the window
        // finishes docking), the notes and the end of the page.
        // A step is active while it crosses the middle of the visible part of
        // the screen: all of it on wide screens, the part under the band below.
        observeSteps() {
          const viewH = window.innerHeight
          const band = this.band || 0
          if (this.stepObserver && this.observed === `${band}:${viewH}`) return
          this.observed = `${band}:${viewH}`
          this.stepObserver?.disconnect()
          const middle = Math.round(band + (viewH - band) / 2)
          this.stepObserver = new IntersectionObserver((entries) => {
            entries.forEach((e) => e.isIntersecting && this.activate(e.target.dataset.tourStep))
          }, {rootMargin: `-${middle}px 0px -${viewH - middle - 1}px 0px`})
          this.steps.forEach((s) => this.stepObserver.observe(s))
        },
        snapPoints() {
          const points = [0, ...this.steps.map((el) => this.centre(el))]
          document.querySelectorAll("[data-snap]").forEach((el) => points.push(this.centre(el)))
          // The page's end is a stop only when it is well past the last one;
          // otherwise the last step would slide off-centre for a few pixels.
          const end = document.documentElement.scrollHeight - window.innerHeight
          if (end - Math.max(...points) > window.innerHeight / 2) points.push(end)
          return [...new Set(points.map((p) => this.clampScroll(p)))].sort((a, b) => a - b)
        },
        // The scroll position that puts an element's centre mid-screen.
        centre(el) {
          const r = el.getBoundingClientRect()
          return this.clampScroll(window.scrollY + r.top + r.height / 2 - window.innerHeight / 2)
        },
        clampScroll(y) {
          const max = document.documentElement.scrollHeight - window.innerHeight
          return Math.round(Math.min(Math.max(y, 0), max))
        },
        stepping() {
          return !this.reduced && window.matchMedia("(min-width: 1024px)").matches
        },
        wheel(e) {
          if (!this.stepping() || e.ctrlKey || Math.abs(e.deltaX) > Math.abs(e.deltaY)) return
          e.preventDefault()

          // A gesture is a burst of wheel events (trackpads keep sending them
          // through their momentum); it ends after a short quiet spell. Only
          // its first push of the threshold moves a stop.
          clearTimeout(this.quietTimer)
          this.quietTimer = setTimeout(() => {
            this.gesture = false
            this.wheelTotal = 0
          }, 180)
          if (this.gesture) return

          this.wheelTotal += e.deltaMode === 1 ? e.deltaY * 16 : e.deltaY
          if (Math.abs(this.wheelTotal) < 20) return
          this.gesture = true
          this.go(Math.sign(this.wheelTotal))
          this.wheelTotal = 0
        },
        key(e) {
          if (!this.stepping() || e.defaultPrevented || e.altKey || e.ctrlKey || e.metaKey) return
          const target = e.target
          if (target.closest?.("input, textarea, select, button, [contenteditable]")) return
          const down = ["ArrowDown", "PageDown"].includes(e.key) || (e.key === " " && !e.shiftKey)
          const up = ["ArrowUp", "PageUp"].includes(e.key) || (e.key === " " && e.shiftKey)
          if (!down && !up) return
          e.preventDefault()
          this.go(down ? 1 : -1)
        },
        // Move one stop from where the page is, or from where it is heading if
        // a glide is under way (so quick wheel notches queue up stops).
        go(direction) {
          this.direction = direction
          const from = this.glideTarget ?? window.scrollY

          // On the canvases stop, scrolling steps through the views in place
          // (bento, image, table) before the page moves on.
          const canvases = this.steps.find((s) => s.dataset.tourStep === "canvases")
          if (canvases && Math.abs(from - this.centre(canvases)) <= 2) {
            if (this.glideTarget != null) return
            const next = VIEWS.indexOf(this.view) + direction
            if (next >= 0 && next < VIEWS.length) {
              if (performance.now() < this.viewLock) return
              this.viewLock = performance.now() + 650
              this.show(VIEWS[next])
              return
            }
          }

          const points = this.snapPoints()
          const target = direction > 0
            ? points.find((p) => p > from + 2)
            : points.filter((p) => p < from - 2).pop()
          if (target !== undefined) this.glideTo(target)
        },
        glideTo(target) {
          cancelAnimationFrame(this.glide)
          const start = window.scrollY
          const distance = target - start
          const duration = Math.min(Math.max(Math.abs(distance) * 0.8, 650), 1100)
          const t0 = performance.now()
          this.glideTarget = target
          const frame = (now) => {
            const t = Math.min((now - t0) / duration, 1)
            const eased = t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2
            window.scrollTo(0, start + distance * eased)
            if (t < 1) {
              this.glide = requestAnimationFrame(frame)
            } else {
              this.glideTarget = null
            }
          }
          this.glide = requestAnimationFrame(frame)
        },

        // Steps -----------------------------------------------------------------

        activate(step) {
          if (step === this.step) return
          this.step = step
          this.el.dataset.step = step
          this.steps.forEach((s) => s.toggleAttribute("data-active", s.dataset.tourStep === step))

          this.clearStep()
          if (step === "canvases" && this.stepping()) {
            // Scrolling walks the views (see `go`): arrive on the first one
            // going down, on the last one coming back up.
            this.show(this.direction < 0 ? VIEWS[VIEWS.length - 1] : VIEWS[0])
          } else if (step === "canvases") {
            // Native scrolling: play bento, then the image board, then the table.
            this.show(VIEWS[0])
            if (!this.reduced) {
              this.later(() => this.show(VIEWS[1]), 2600)
              this.later(() => this.show(VIEWS[2]), 5400)
            }
          } else {
            this.show(step)
          }
          if (step === "agent") this.runAgent()
          if (step === "insights") this.runInsights()
          if (step === "notes") this.runNotes()
          this.refresh()
        },
        // What the window shows: a step's own state, or one of the canvas views
        // (table, bento, image) during the canvases step. Elements list the views
        // they belong to in `data-on`.
        show(view) {
          this.view = view
          this.el.querySelectorAll("[data-on]").forEach((el) =>
            el.toggleAttribute("data-shown", el.dataset.on.split(" ").includes(view)))
        },
        pickView(view) {
          if (this.step !== "canvases") return
          this.clearStep()
          this.show(view)
        },
        later(fn, ms) {
          this.stepTimers.push(setTimeout(fn, this.reduced ? 0 : ms))
        },
        clearStep() {
          this.stepTimers.forEach((t) => { clearTimeout(t); clearInterval(t) })
          this.stepTimers = []
          this.el.querySelector("[data-agent-log]").replaceChildren()
          this.resetComposer()
          this.resetAnalysis()
          this.resetNotes()
        },

        // The agent step: the question is typed into the composer and sent,
        // then the tool calls appear and the answer streams in.
        runAgent() {
          const q = (sel) => this.el.querySelector(sel)
          const draft = q("[data-agent-draft]")
          const send = q("[data-agent-send]")

          if (this.reduced) {
            this.postQuestion(false)
            this.playReply()
            return
          }

          this.later(() => {
            q("[data-agent-placeholder]").classList.add("hidden")
            q("[data-agent-caret]").classList.replace("hidden", "inline-block")
            q("[data-agent-input]").toggleAttribute("data-focused", true)
            const start = performance.now()
            const t = setInterval(() => {
              const n = Math.min(QUESTION.length, Math.floor((performance.now() - start) / 32))
              draft.textContent = QUESTION.slice(0, n)
              if (n > 0) send.classList.add(...SEND_ON)
              if (n >= QUESTION.length) {
                clearInterval(t)
                this.later(() => {
                  send.classList.add("scale-90")
                  this.later(() => {
                    this.resetComposer()
                    this.postQuestion(true)
                    this.playReply()
                  }, 160)
                }, 400)
              }
            }, 30)
            this.stepTimers.push(t)
          }, 450)
        },
        resetComposer() {
          const q = (sel) => this.el.querySelector(sel)
          q("[data-agent-draft]").textContent = ""
          q("[data-agent-caret]").classList.replace("inline-block", "hidden")
          q("[data-agent-placeholder]").classList.remove("hidden")
          q("[data-agent-input]").removeAttribute("data-focused")
          q("[data-agent-send]").classList.remove("scale-90", ...SEND_ON)
        },
        postQuestion(animate) {
          const bubble = document.createElement("div")
          bubble.className =
            "max-w-[90%] self-end rounded-xl bg-base-content/5 px-3 py-2 transition duration-300 ease-out"
          bubble.textContent = QUESTION
          if (animate) bubble.classList.add("translate-y-2", "opacity-0")
          this.el.querySelector("[data-agent-log]").appendChild(bubble)
          if (animate) {
            bubble.offsetWidth
            bubble.classList.remove("translate-y-2", "opacity-0")
          }
        },
        playReply() {
          const log = this.el.querySelector("[data-agent-log]")
          TOOLS.forEach((text, i) => this.later(() => {
            const tool = document.createElement("div")
            tool.className = "font-mono text-[11px] text-base-content/50"
            tool.textContent = text
            log.appendChild(tool)
          }, 550 + i * 450))

          this.later(() => {
            const reply = document.createElement("div")
            reply.className = "rounded-xl bg-primary/10 px-3 py-2 leading-relaxed text-base-content"
            log.appendChild(reply)
            if (this.reduced) { reply.textContent = ANSWER; return }
            const start = performance.now()
            const t = setInterval(() => {
              const n = Math.floor((performance.now() - start) / 8)
              reply.textContent = ANSWER.slice(0, n)
              if (n >= ANSWER.length) clearInterval(t)
            }, 30)
            this.stepTimers.push(t)
          }, 550 + TOOLS.length * 450 + 300)
        },

        // The insights step, as the Analysis tab plays it: the heuristic
        // findings arrive, the first one opens, then the AI review runs and
        // adds its finding at the top.
        resetAnalysis() {
          const q = (sel) => this.el.querySelector(sel)
          this.el.querySelectorAll("[data-insight]").forEach((row) => {
            row.classList.add("opacity-0")
            row.querySelector("details").open = false
          })
          this.el.querySelectorAll('#landing-tour-analysis [data-ai]').forEach((el) =>
            el.classList.replace(el.matches("li") ? "block" : "inline-flex", "hidden"))
          q("[data-insights-filters]").classList.add("opacity-0")
          q("[data-insights-count]").textContent = "4"
          q("[data-insights-summary]").textContent = "Scanning…"
          q("[data-ai-progress]").classList.replace("flex", "hidden")
          q("[data-ai-run]").classList.remove("ring-4", "opacity-60")
          q("[data-ai-run-label]").textContent = "Run AI review"
        },
        runInsights() {
          const q = (sel) => this.el.querySelector(sel)
          const rows = [...this.el.querySelectorAll('[data-insight]:not([data-ai])')]
          const ai = this.el.querySelectorAll('#landing-tour-analysis [data-ai]')
          const provider = q("[data-provider-label]").textContent
          const summary = q("[data-insights-summary]")
          const run = q("[data-ai-run]")
          const progress = q("[data-ai-progress]")

          rows.forEach((row, i) => this.later(() => row.classList.remove("opacity-0"), 400 + i * 220))
          const scanned = 400 + rows.length * 220
          this.later(() => {
            summary.textContent = "4 findings · AI review not run"
            q("[data-insights-filters]").classList.remove("opacity-0")
          }, scanned)
          this.later(() => { rows[0].querySelector("details").open = true }, scanned + 700)

          // The review: the button is pressed, the model is asked, its finding lands.
          this.later(() => {
            rows[0].querySelector("details").open = false
            run.classList.add("ring-4", "opacity-60")
            progress.classList.replace("hidden", "flex")
            summary.textContent = "4 findings · AI review not run · adding AI findings…"
          }, scanned + 3000)
          this.later(() => {
            run.classList.remove("ring-4", "opacity-60")
            q("[data-ai-run-label]").textContent = "Run AI review again"
            progress.classList.replace("flex", "hidden")
            this.el.querySelectorAll("[data-ai-provider]").forEach((el) => { el.textContent = provider })
            ai.forEach((el) => el.classList.replace("hidden", el.matches("li") ? "block" : "inline-flex"))
            q("[data-insights-count]").textContent = "5"
            summary.textContent = `5 findings · AI review just now · ${provider}`
          }, scanned + 5000)
          this.later(() => {
            const row = q('[data-insight][data-ai]')
            row.classList.remove("opacity-0")
            row.querySelector("details").open = true
          }, scanned + 5050)
        },

        // The notes step: Mika opens the Deep Dive's editor, types a line at
        // the end and leaves; the preview comes back with the new line marked.
        resetNotes() {
          const q = (sel) => this.el.querySelector(sel)
          q("[data-note-typed]").textContent = ""
          q("[data-note-word]").textContent = q("[data-note-word]").dataset.old ?? q("[data-note-word]").textContent
          q("[data-note-ana]").classList.replace("inline-block", "hidden")
          q("[data-note-presence]").textContent = "Mika is editing"
          q("[data-note-frame]").classList.remove("ring-2")
          q("[data-note-source]").classList.add("hidden")
          q("[data-note-before]").classList.remove("hidden")
          q("[data-note-after]").classList.add("hidden")
          this.changedLines().forEach((li) => li.classList.remove(...NOTE_MARK))
        },
        // The lines the two edits touched, in the re-rendered preview.
        changedLines() {
          const lines = [...this.el.querySelectorAll("[data-note-after] li")]
          const word = this.el.querySelector("[data-note-new-word]").textContent
          return [lines.find((li) => li.textContent.includes(word)), lines.pop()].filter(Boolean)
        },
        // Types `text` into `el` at `ms` per character, keeping the source
        // scrolled to the end; returns how long it takes.
        typeInto(el, text, ms) {
          if (this.reduced) { el.textContent = text; return 0 }
          const start = performance.now()
          const t = setInterval(() => {
            const n = Math.floor((performance.now() - start) / ms)
            el.textContent = text.slice(0, n)
            if (n >= text.length) clearInterval(t)
          }, 30)
          this.stepTimers.push(t)
          return ms * text.length
        },
        eraseFrom(el, ms) {
          const text = el.textContent
          if (this.reduced) { el.textContent = ""; return 0 }
          const start = performance.now()
          const t = setInterval(() => {
            const n = Math.floor((performance.now() - start) / ms)
            el.textContent = text.slice(0, Math.max(text.length - n, 0))
            if (n >= text.length) clearInterval(t)
          }, 30)
          this.stepTimers.push(t)
          return ms * text.length
        },
        // The notes step: Mika opens the Deep Dive and types a line at the
        // end; Ana joins and rewrites the Confidence line at the same time.
        // When both leave, the preview comes back with both lines marked.
        runNotes() {
          const q = (sel) => this.el.querySelector(sel)
          const word = q("[data-note-word]")
          word.dataset.old ??= word.textContent
          const addition = q("[data-note-addition]").textContent
          const replacement = q("[data-note-new-word]").textContent
          const mika = 45 * addition.length
          const ana = 80 * word.dataset.old.length + 300 + 110 * replacement.length

          this.later(() => {
            q("[data-note-frame]").classList.add("ring-2")
            q("[data-note-before]").classList.add("hidden")
            q("[data-note-source]").classList.remove("hidden")
          }, 1000)
          this.later(() => this.typeInto(q("[data-note-typed]"), addition, 45), 1600)
          this.later(() => {
            q("[data-note-ana]").classList.replace("hidden", "inline-block")
            q("[data-note-presence]").textContent = "2 others are editing"
          }, 2000)
          this.later(() => this.eraseFrom(word, 80), 2400)
          this.later(() => this.typeInto(word, replacement, 110),
            2400 + 80 * word.dataset.old.length + 300)
          this.later(() => {
            q("[data-note-frame]").classList.remove("ring-2")
            q("[data-note-source]").classList.add("hidden")
            q("[data-note-after]").classList.remove("hidden")
            const lines = this.changedLines()
            lines.forEach((li) => li.classList.add(...NOTE_MARK))
            this.later(() => lines.forEach((li) => li.classList.remove("bg-warning/15")), 1800)
          }, Math.max(1600 + mika, 2400 + ana) + 900)
        },

        pickProvider(button) {
          this.el.querySelectorAll("[data-provider]").forEach((b) =>
            b.toggleAttribute("data-selected", b === button))
          this.el.querySelector("[data-provider-label]").textContent = button.dataset.provider
        },

        // Collaboration loop -------------------------------------------------------

        live() {
          return this.step === "collab" && this.onScreen && !document.hidden && !this.stopped
        },
        refresh() {
          if (this.live()) {
            this.waiters.splice(0).forEach((resume) => resume())
          } else {
            // Let anyone mid-edit finish at once.
            this.pending.forEach((p) => { clearTimeout(p.timer); p.resolve() })
            this.pending.clear()
          }
        },
        gate() {
          return this.live() ? Promise.resolve() : new Promise((r) => this.waiters.push(r))
        },
        sleep(ms) {
          if (!this.live()) return Promise.resolve()
          return new Promise((resolve) => {
            const p = {resolve}
            p.timer = setTimeout(() => { this.pending.delete(p); resolve() }, ms)
            this.pending.add(p)
          })
        },

        async loop(actor, delay) {
          await this.gate()
          await this.sleep(delay)
          for (let i = 0; !this.stopped; i++) {
            await this.gate()
            await this.perform(actor, actor.steps[i % actor.steps.length])
            await this.sleep(900 + Math.random() * 1600)
          }
        },

        async perform(actor, step) {
          const cell = this.cell(step.cell)
          if (!cell) return
          this.place(actor.id, cell)
          cell.classList.add("ring-2", RING[actor.color])
          await this.sleep(600)

          if (step.add) {
            const line = document.createElement("div")
            line.className = "text-base-content/80"
            const text = document.createElement("span")
            line.append(text, this.caret(actor))
            cell.querySelector("[data-fields]").append(line)
            await this.type(text, step.add)
            this.saved()
            await this.sleep(2600)
            await this.erase(text, 0)
            line.remove()
          } else {
            const span = cell.querySelector(`[data-field="${step.cell}-${step.field}"]`)
            const original = (span.dataset.original ??= span.textContent)
            const caret = this.caret(actor)
            span.after(caret)
            await this.erase(span, step.keep.length)
            await this.type(span, step.alt)
            this.saved()
            await this.sleep(2600)
            await this.erase(span, step.keep.length)
            await this.type(span, original.slice(step.keep.length))
            caret.remove()
          }
          this.saved()
          cell.classList.remove("ring-2", RING[actor.color])
        },

        async type(el, text) {
          if (!this.live()) { el.textContent += text; return }
          for (const ch of text) {
            el.textContent += ch
            await this.sleep(45 + Math.random() * 70)
          }
        },
        async erase(el, keep) {
          while (el.textContent.length > keep) {
            if (!this.live()) { el.textContent = el.textContent.slice(0, keep); return }
            el.textContent = el.textContent.slice(0, -1)
            await this.sleep(25)
          }
        },

        cell(key) {
          return this.el.querySelector(`#landing-tour-psc-${key}`)
        },
        caret(actor) {
          const caret = document.createElement("span")
          caret.className = `ml-px inline-block h-3 w-0.5 translate-y-0.5 animate-pulse ${CARET[actor.color]}`
          return caret
        },
        // Cursor positions are in the stage's own (unscaled) pixels.
        place(id, cell) {
          const badge = this.el.querySelector(`[data-cursor="${id}"]`)
          if (!badge || !cell) return
          this.at[id] = cell
          const root = this.cursorRoot.getBoundingClientRect()
          const box = cell.getBoundingClientRect()
          // The first placement is instant; only moves between cells glide.
          const first = !("placed" in badge.dataset)
          if (first) badge.style.transition = "none"
          badge.style.left = `${(box.right - root.left) / this.scale - badge.offsetWidth - 6}px`
          badge.style.top = `${(box.top - root.top) / this.scale - 8}px`
          badge.style.opacity = "1"
          if (first) {
            badge.offsetWidth
            badge.style.transition = ""
            badge.dataset.placed = ""
          }
        },
        saved() {
          this.el.querySelector("[data-version]").textContent = `v${++this.version}`
        }
      }
    </script>
    """
  end

  # Tour building blocks ------------------------------------------------------

  attr :on, :string, required: true, doc: "the tour steps this layer shows on"
  attr :class, :string, default: nil
  slot :inner_block, required: true

  defp tour_layer(assigns) do
    ~H"""
    <div
      data-on={@on}
      data-shown={shown_on_load?(@on)}
      class={[
        "absolute inset-0 scale-[0.98] opacity-0 transition duration-500 data-shown:scale-100 data-shown:opacity-100 [&:not([data-shown])]:pointer-events-none",
        @class
      ]}
    >
      {render_slot(@inner_block)}
    </div>
    """
  end

  attr :on, :string, required: true
  attr :label, :string, required: true

  defp tour_tab(assigns) do
    ~H"""
    <span
      data-on={@on}
      data-shown={shown_on_load?(@on)}
      class="rounded-md px-2.5 py-1 text-base-content/60 transition-colors data-shown:bg-base-100 data-shown:font-medium data-shown:text-base-content data-shown:shadow-sm"
    >
      {@label}
    </span>
    """
  end

  attr :on, :string, required: true
  attr :label, :string, required: true

  defp tour_progress(assigns) do
    ~H"""
    <li
      data-on={@on}
      data-shown={shown_on_load?(@on)}
      class="flex items-center gap-1.5 text-base-content/40 transition-colors data-shown:font-medium data-shown:text-primary"
    >
      <span class="size-1.5 rounded-full bg-current"></span>
      {@label}
    </li>
    """
  end

  attr :step, :string, required: true
  attr :eyebrow, :string, required: true
  attr :title, :string, required: true
  slot :inner_block, required: true
  slot :extra
  slot :point

  defp tour_step(assigns) do
    ~H"""
    <article
      id={"landing-step-#{@step}"}
      data-tour-step={@step}
      class="flex min-h-[calc(100svh-var(--tour-band,45svh))] flex-col justify-center py-10 opacity-40 transition-opacity duration-500 data-active:opacity-100 sm:mx-auto sm:max-w-2xl lg:mx-0 lg:min-h-[80vh] lg:max-w-none"
    >
      <p class="text-sm font-medium text-primary">{@eyebrow}</p>
      <h2 class="mt-2 text-2xl font-semibold tracking-tight text-balance sm:text-3xl">{@title}</h2>
      <p class="mt-4 text-base-content/70 text-pretty">{render_slot(@inner_block)}</p>
      {render_slot(@extra)}
      <ul :if={@point != []} class="mt-5 space-y-2 text-sm">
        <li :for={point <- @point} class="flex items-start gap-2 text-base-content/80">
          <.icon name="hero-check" class="mt-0.5 size-4 shrink-0 text-primary" />
          {render_slot(point)}
        </li>
      </ul>
    </article>
    """
  end

  # The first step is shown before the hook runs (and without JavaScript).
  defp shown_on_load?(on), do: "collab" in String.split(on)

  # The workspace's view strip, in the editor's order, with the tour step that
  # opens each tab (the others never open).
  defp view_tabs do
    [
      {"Analysis", "hero-chart-bar", "insights"},
      {"Notes", "hero-document-text", "notes"},
      {"Editor", "hero-pencil-square", nil},
      {"Agent", "hero-sparkles", nil},
      {"History", "hero-clock", nil},
      {"Info", "hero-information-circle", nil}
    ]
  end

  # The Notes tab as `PscWeb.WorkspaceLive.NotesPanel` draws it, on static
  # data: the list, then the open note in the Markdown editor, which shows its
  # preview until someone clicks into it. The tour has Mika open the editor,
  # type a line at the end and leave, and the preview re-renders with it. Both
  # previews are rendered here, so the client never parses Markdown. While
  # Mika types, Ana joins and changes the Confidence line.
  defp notes_panel(assigns) do
    before = Demo.note()
    {old_word, new_word} = Demo.note_change()
    [head, tail] = String.split(before, old_word, parts: 2)
    edited = head <> new_word <> tail <> Demo.note_addition() <> "\n"

    assigns =
      assign(assigns,
        notes: Demo.notes(),
        head: head,
        old_word: old_word,
        new_word: new_word,
        tail: tail,
        addition: Demo.note_addition(),
        before_html: PscWeb.Markdown.render(before),
        after_html: PscWeb.Markdown.render(edited)
      )

    ~H"""
    <div id="landing-tour-notes" class="flex h-full gap-4">
      <div class="flex w-52 shrink-0 flex-col">
        <div class="mb-2.5 flex items-center justify-between gap-2">
          <h3 class="text-xs font-medium uppercase tracking-wide text-base-content/50">Notes</h3>
          <span class="inline-flex items-center gap-1 rounded-md bg-primary px-2 py-1 text-[11px] font-medium text-primary-content shadow-sm">
            <.icon name="hero-plus" class="size-3" /> New note
          </span>
        </div>
        <ul class="space-y-1.5">
          <li
            :for={{note, i} <- Enum.with_index(@notes)}
            class={[
              "rounded-lg border px-2.5 py-2",
              i == 0 && "border-primary/40 bg-primary/10",
              i != 0 && "border-base-content/10 bg-base-200"
            ]}
          >
            <span class="block truncate text-xs font-medium">{note.title}</span>
            <span class="mt-0.5 block truncate text-[10px] text-base-content/50">
              {note.snippet}
            </span>
          </li>
        </ul>
      </div>

      <div class="flex min-w-0 flex-1 flex-col">
        <div class="mb-2.5 flex items-center gap-3">
          <p class="min-w-0 flex-1 truncate text-base font-semibold">{hd(@notes).title}</p>
          <span class="inline-flex items-center gap-1.5 rounded-full border border-base-content/10 bg-base-content/5 px-2 py-0.5 text-[11px] text-base-content/70">
            <span class="relative flex size-1.5 shrink-0">
              <span class="absolute inline-flex size-full rounded-full bg-success/50"></span>
              <span class="relative inline-flex size-1.5 rounded-full bg-success"></span>
            </span>
            <span data-note-presence>Mika is editing</span>
          </span>
        </div>

        <div
          data-note-frame
          class="relative min-h-0 flex-1 overflow-hidden rounded-xl border border-base-content/20 bg-base-200 ring-primary/35 transition-shadow"
        >
          <%!-- The source, as the textarea shows it while someone edits --%>
          <pre
            data-note-source
            class="absolute inset-0 m-0 hidden overflow-hidden bg-base-100 px-4 py-3 font-mono text-[11px] leading-5 whitespace-pre-wrap"
          >{@head}<span data-note-word>{@old_word}</span><.note_caret name="Ana" ana /><span data-note-new-word hidden>{@new_word}</span>{@tail}<span data-note-typed></span><.note_caret name="Mika" /></pre>
          <%!-- The rendered previews, before and after the edit --%>
          <div data-note-before class="absolute inset-0 bg-base-100 px-4 py-3">
            <article class="landing-note prose prose-sm dark:prose-invert max-w-none text-xs">
              {Phoenix.HTML.raw(@before_html)}
            </article>
          </div>
          <div data-note-after class="absolute inset-0 hidden bg-base-100 px-4 py-3">
            <article class="landing-note prose prose-sm dark:prose-invert max-w-none text-xs">
              {Phoenix.HTML.raw(@after_html)}
            </article>
          </div>
        </div>
        <span data-note-addition hidden>{@addition}</span>
      </div>
    </div>
    """
  end

  # A teammate's caret in the note's source, with their name under it. Ana's
  # appears only when she joins (`data-note-ana`).
  attr :name, :string, required: true
  attr :ana, :boolean, default: false

  defp note_caret(assigns) do
    ~H"""
    <span
      data-note-ana={@ana}
      class={[
        "relative h-3.5 w-0.5 translate-y-0.5 whitespace-normal",
        @ana && "hidden bg-success",
        !@ana && "inline-block bg-warning"
      ]}
    ><span class={[
      "absolute top-full left-0 z-10 mt-0.5 rounded px-1 font-sans text-[9px] leading-tight font-medium",
      @ana && "bg-success text-success-content",
      !@ana && "bg-warning text-warning-content"
    ]}>{@name}</span></span>
    """
  end

  # The Analysis tab as `PscWeb.WorkspaceLive.AnalysisPanel` draws it, on
  # static data. The tour reveals the heuristic findings one by one, opens the
  # first, then "runs" the AI review, which adds the AI finding (`data-ai`).
  # Rows are <details>, so visitors can open them too.
  attr :providers, :list, required: true

  defp analysis_panel(assigns) do
    assigns =
      assign(assigns,
        tiles: Demo.overview(),
        insights: Demo.insights(),
        filters: [
          {"Contradictions", true},
          {"Duplicates", false},
          {"Empty", false},
          {"Stale", false},
          {"Relevance", false}
        ]
      )

    ~H"""
    <div id="landing-tour-analysis" class="space-y-3.5">
      <section>
        <div class="mb-2 flex items-start justify-between gap-2">
          <div>
            <h3 class="text-xs font-medium uppercase tracking-wide text-base-content/50">Overview</h3>
            <p class="mt-0.5 text-[11px] text-base-content/50">
              Edit counts since Sep 2, 2026 · 89% of fields filled · 1 empty cell
            </p>
          </div>
          <span class={analysis_quiet_button()}>
            <.icon name="hero-arrow-path" class="size-3" /> Refresh
          </span>
        </div>
        <div class="grid grid-cols-4 gap-2">
          <div
            :for={tile <- @tiles}
            class="min-w-0 rounded-xl border border-base-content/10 bg-base-200 px-2.5 py-2"
          >
            <p class="flex items-center gap-1 text-[10px] font-medium text-base-content/50">
              <.icon name={tile.icon} class="size-3 shrink-0" />
              <span class="truncate">{tile.label}</span>
            </p>
            <p class="mt-0.5 truncate text-xs font-semibold">{tile.value}</p>
            <p class={[
              "truncate text-[10px]",
              tile.tone == :positive && "text-success",
              tile.tone == :neutral && "text-base-content/45"
            ]}>
              {tile.detail}
            </p>
          </div>
        </div>
      </section>

      <section>
        <div class="mb-2 flex items-start justify-between gap-2">
          <div>
            <h3 class="text-xs font-medium uppercase tracking-wide text-base-content/50">Insights</h3>
            <p data-insights-summary class="mt-0.5 text-[11px] text-base-content/50">Scanning…</p>
          </div>
          <div class="flex items-center gap-1.5">
            <span class={analysis_quiet_button()}>
              <.icon name="hero-document-text" class="size-3" /> Include notes
            </span>
            <span
              data-ai-run
              class="inline-flex items-center gap-1 rounded-md bg-primary px-2.5 py-1 text-[11px] font-medium text-primary-content shadow-sm ring-primary/30 transition"
            >
              <.icon name="hero-sparkles" class="size-3.5" />
              <span data-ai-run-label>Run AI review</span>
            </span>
          </div>
        </div>

        <div
          data-ai-progress
          class="mb-2 hidden items-center gap-2 rounded-xl border border-base-content/10 bg-base-200 px-3 py-1.5 text-[11px] text-base-content/60"
        >
          <span class="size-3 animate-spin rounded-full border-2 border-current border-t-transparent"></span>
          <span>Asking the model for a second opinion…</span>
        </div>

        <div
          data-insights-filters
          class="mb-2 flex flex-wrap gap-1 opacity-0 transition-opacity duration-300"
        >
          <span class="inline-flex items-center gap-1 rounded-full border border-primary/30 bg-primary/15 px-2 py-0.5 text-[11px] font-medium text-primary">
            All <span data-insights-count class="text-[9px] opacity-60">4</span>
          </span>
          <span
            :for={{label, ai?} <- @filters}
            data-ai={ai?}
            class={[
              "items-center gap-1 rounded-full border border-base-content/10 bg-base-100 px-2 py-0.5 text-[11px] font-medium text-base-content/55",
              if(ai?, do: "hidden", else: "inline-flex")
            ]}
          >
            {label} <span class="text-[9px] opacity-60">1</span>
          </span>
        </div>

        <ul class="divide-y divide-base-content/10 overflow-hidden rounded-xl border border-base-content/10 bg-base-100">
          <li
            :for={finding <- @insights}
            id={"landing-insight-#{finding.id}"}
            data-insight={finding.id}
            data-ai={finding.source == :ai}
            class={[
              "opacity-0 transition-opacity duration-300",
              finding.source == :ai && "hidden"
            ]}
          >
            <details class="group">
              <summary class="flex cursor-pointer list-none items-center gap-2 px-2.5 py-1.5 transition hover:bg-base-200/60 [&::-webkit-details-marker]:hidden">
                <.icon
                  name="hero-chevron-right"
                  class="size-3 shrink-0 text-base-content/40 transition group-open:rotate-90"
                />
                <span class={[
                  "shrink-0 rounded-full px-1.5 py-px text-[9px] font-semibold uppercase tracking-wide",
                  finding.severity == "warning" && "bg-warning/10 text-warning",
                  finding.severity == "info" && "bg-primary/10 text-primary"
                ]}>
                  {finding.severity}
                </span>
                <span class="min-w-0 flex-1 truncate text-xs font-medium">{finding.title}</span>
                <span class={[
                  "shrink-0 text-[9px] uppercase tracking-wide",
                  finding.source == :ai && "text-primary",
                  finding.source != :ai && "text-base-content/40"
                ]}>
                  {if finding.source == :ai, do: "AI", else: "Heuristic"}
                </span>
              </summary>
              <div class="space-y-1.5 px-2.5 pb-2 pl-7">
                <p class="text-[11px] leading-relaxed text-base-content/65">{finding.detail}</p>
                <div class="flex flex-wrap items-center justify-between gap-2">
                  <div class="flex flex-wrap gap-1">
                    <span
                      :for={cell <- finding.cells}
                      class="inline-flex items-center gap-1 rounded-full border border-base-content/10 bg-base-100 px-1.5 py-px text-[10px] font-medium text-base-content/70"
                    >
                      <.icon name="hero-arrow-top-right-on-square" class="size-2.5" />
                      {cell}
                    </span>
                  </div>
                  <div class="flex items-center gap-2 text-[10px]">
                    <span
                      :if={finding.source == :ai}
                      class="uppercase tracking-wide text-base-content/40"
                    >
                      AI · <span data-ai-provider>{hd(@providers)}</span>
                    </span>
                    <span class="font-medium text-base-content/45">Dismiss</span>
                  </div>
                </div>
              </div>
            </details>
          </li>
        </ul>
      </section>
    </div>
    """
  end

  defp analysis_quiet_button do
    "inline-flex items-center gap-1 rounded-md border border-base-content/10 bg-base-100 px-2 py-1 text-[11px] font-medium text-base-content/60"
  end

  # Shared components ---------------------------------------------------------

  defp presence(assigns) do
    ~H"""
    <div class="flex -space-x-1.5">
      <.avatar initials="AN" class="bg-success text-success-content" />
      <.avatar initials="LE" class="bg-info text-info-content" />
      <.avatar initials="MI" class="bg-warning text-warning-content" />
    </div>
    """
  end

  # The Problem–Solution Canvas: 4 columns × 3 rows. The `cell` slot renders a
  # cell's body; the frame and label are shared.
  attr :id, :string, required: true
  attr :dense, :boolean, default: false
  attr :row_labels, :boolean, default: false
  slot :cell, required: true

  defp psc_table(assigns) do
    assigns =
      assign(assigns,
        columns: Demo.psc_columns(),
        rows: Enum.zip(Demo.psc_rows(), Enum.chunk_every(Demo.psc_cells(), 4))
      )

    ~H"""
    <div
      id={@id}
      class={[
        "grid gap-1.5",
        @row_labels && "grid-cols-[auto_repeat(4,minmax(0,1fr))]",
        !@row_labels && "grid-cols-4"
      ]}
    >
      <div :if={@row_labels}></div>
      <p
        :for={column <- @columns}
        class="px-1 text-[10px] font-medium uppercase tracking-wide text-base-content/40"
      >
        {column}
      </p>
      <%= for {row, cells} <- @rows do %>
        <p
          :if={@row_labels}
          class="flex items-center justify-center text-[10px] font-medium uppercase tracking-wide text-base-content/40 [writing-mode:vertical-rl] rotate-180"
        >
          {row}
        </p>
        <div
          :for={cell <- cells}
          id={"#{@id}-#{cell.key}"}
          class={[
            "relative min-w-0 rounded-lg border border-base-content/10 bg-base-100",
            @dense && "p-1.5",
            !@dense && "p-2.5"
          ]}
        >
          <p class={[
            "font-semibold text-base-content/80",
            @dense && "mb-0.5 truncate text-[11px]",
            !@dense && "mb-1.5 text-xs"
          ]}>
            {cell.label}
          </p>
          {render_slot(@cell, cell)}
        </div>
      <% end %>
    </div>
    """
  end

  attr :fields, :list, required: true
  attr :dense, :boolean, default: false

  attr :anchor, :string,
    default: nil,
    doc: "the cell key; marks the fields so the collaboration loop can edit them"

  defp psc_fields(assigns) do
    ~H"""
    <div
      data-fields={@anchor}
      class={["space-y-1", @dense && "text-[11px] leading-snug", !@dense && "text-xs"]}
    >
      <div :for={{{title, value}, i} <- Enum.with_index(@fields)}>
        <span :if={title} class="font-medium text-base-content/50">{title}:</span>
        <span data-field={@anchor && "#{@anchor}-#{i}"} class="text-base-content/80">{value}</span>
      </div>
    </div>
    """
  end

  # The Business Model Canvas: nine cards placed on a 16 × 5.5 board, as in the
  # built-in template, stretched to fill its parent (a flex column).
  attr :id, :string, required: true
  slot :card, required: true

  defp bmc_board(assigns) do
    assigns = assign(assigns, cards: Demo.bmc_cards())

    ~H"""
    <div id={@id} class="relative min-h-0 w-full flex-1">
      <div :for={card <- @cards} class="absolute p-0.5" style={card.style}>
        <div
          id={"#{@id}-#{card.key}"}
          class="size-full overflow-hidden rounded-lg border border-base-content/10 bg-base-100 p-1.5"
        >
          <p class="mb-0.5 truncate text-[11px] font-semibold text-base-content/80">
            {card.label}
          </p>
          {render_slot(@card, card)}
        </div>
      </div>
    </div>
    """
  end

  attr :actor, :string, required: true
  attr :name, :string, required: true
  attr :class, :string, required: true

  defp cursor(assigns) do
    ~H"""
    <span
      data-cursor={@actor}
      aria-hidden="true"
      class={[
        "absolute top-0 left-0 z-10 rounded px-1.5 py-0.5 text-[10px] font-medium opacity-0 shadow-sm transition-[left,top,opacity] duration-500 ease-out",
        @class
      ]}
    >
      {@name}
    </span>
    """
  end

  attr :initials, :string, required: true
  attr :class, :string, required: true

  defp avatar(assigns) do
    ~H"""
    <span class={[
      "flex size-6 items-center justify-center rounded-full text-[10px] font-semibold ring-2 ring-base-200",
      @class
    ]}>
      {@initials}
    </span>
    """
  end

  attr :class, :string, default: nil

  # Aalborg University's mark, in its navy on light themes and the text colour
  # on dark ones (where the navy would disappear).
  defp aau_mark(assigns) do
    ~H"""
    <svg
      viewBox="0 0 60 60"
      aria-hidden="true"
      class={["fill-[#211a52] dark:fill-current", @class]}
      style="fill-rule:evenodd;clip-rule:evenodd"
    >
      <path d="M56.913 45.79c-1.532-.698-3.072-.989-5.688-2.844-6.654-4.72-9.649-10.186-5.388-21.751 2.459-6.671 3.464-11.579 3.319-18.053-.082-.064-.406-.277-.483-.341-1.326 8.045-3.543 12.011-8.535 20.115-11.296 18.345-.675 29.574 4.344 33.626 4.646-2.232 9.509-6.103 12.431-10.752" />
      <path d="M34.789 22.288C42.666 12.334 45.893 8.169 46.59 1.485c-.089-.049-.331-.177-.419-.226-2.133 8.075-6.548 11.606-19.729 20.723-13.703 9.479-13.218 23.758-9.483 34.178a30.8 30.8 0 0 0 14.119 3.409q1.626-.001 3.211-.167c-9.425-15.077-8.689-25.507.5-37.114" />
      <path d="M29.421 14.73c8.937-4.424 12.9-8.843 14.652-14.545A8 8 0 0 0 43.654 0c-5.062 8.673-11.345 9.312-25.643 11.701C9.8 13.075 5.331 16.66.724 21.715.299 23.528-.003 26.428 0 28.356c.01 7.442 2.552 14.473 7.13 19.925.256-23.296 11.126-28.021 22.291-33.551" />
    </svg>
    """
  end

  attr :class, :string, default: nil

  defp github_mark(assigns) do
    ~H"""
    <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true" class={@class}>
      <path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.013 8.013 0 0016 8c0-4.42-3.58-8-8-8z" />
    </svg>
    """
  end
end
