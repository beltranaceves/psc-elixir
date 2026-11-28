defmodule PscWeb.Router do
  use PscWeb, :router

  import Backpex.Router
  import PscWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {PscWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_scope_for_user
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", PscWeb do
    pipe_through :browser

    get "/", PageController, :home
  end

  # Other scopes may use custom stacks.
  scope "/", PscWeb do
    pipe_through :api

    # Model Context Protocol: JSON-RPC over HTTP for external agents. It
    # authenticates with a bearer token instead of the session cookie, so it
    # stays out of the browser pipeline. Disabled (404) unless PSC_MCP_TOKEN and
    # PSC_MCP_USER are set.
    forward "/mcp", MCP.Plug
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:psc, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: PscWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  ## Authentication routes

  scope "/", PscWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :require_authenticated_user,
      on_mount: [{PscWeb.UserAuth, :require_authenticated}] do
      live "/canvas", UnstrCanvasLive.Index, :index
      live "/canvas/:id", UnstrCanvasLive.Editor, :edit
      live "/canvas/:id/beside", UnstrCanvasLive.Split, :pick
      live "/canvas/:id/beside/:other_id", UnstrCanvasLive.Split, :show
      live "/templates", CanvasLayoutLive.Index, :index
      live "/templates/new", CanvasLayoutLive.Editor, :new
      live "/templates/:id", CanvasLayoutLive.Editor, :edit
      live "/catalog", CatalogLive.Index, :index
      live "/users/settings", UserLive.Settings, :edit
      live "/users/settings/confirm-email/:token", UserLive.Settings, :confirm_email
    end

    # An image board's backdrop, fetched by the server for the PNG/SVG export.
    get "/canvas/:id/backdrop", CanvasBackdropController, :show

    # The canvas as a Markdown download, with the sections the dialog picked.
    get "/canvas/:id/export.md", CanvasExportController, :markdown

    # Old canvas URLs, kept alive for bookmarks from earlier releases.
    get "/canvases", RedirectController, :canvases
    get "/canvases/:id", RedirectController, :canvas

    post "/users/update-password", UserSessionController, :update_password
  end

  # The administration surface. Backpex owns the resource pages; the dashboard
  # is a plain LiveView. Both are guarded twice: the plugs reject a dead render
  # before the socket connects, and the on_mount hooks re-check the role on the
  # live connection.
  scope "/admin", PscWeb.Admin do
    pipe_through [:browser, :require_authenticated_user, :require_admin]

    # Backpex's preference endpoint (theme, sidebar, hidden columns) needs the
    # browser pipeline and the same guards as the pages that write to it.
    backpex_routes()

    live_session :admin,
      on_mount: [
        {PscWeb.UserAuth, :require_authenticated},
        {PscWeb.UserAuth, :require_admin},
        {Backpex.InitAssigns, :default}
      ] do
      live "/", DashboardLive, :index

      live "/api-keys", ApiKeyLive, :index

      live_resources("/users", UserLive, only: [:index, :show, :edit])
      live_resources("/templates", TemplateLive, only: [:index, :show, :edit])
      live_resources("/canvases", CanvasLive, only: [:index, :show])
      live_resources("/notes", NoteLive, only: [:index, :show])
    end
  end

  scope "/", PscWeb do
    pipe_through [:browser]

    live_session :current_user,
      on_mount: [{PscWeb.UserAuth, :mount_current_scope}] do
      live "/users/register", UserLive.Registration, :new
      live "/users/log-in", UserLive.Login, :new
      live "/users/log-in/:token", UserLive.Confirmation, :new
    end

    post "/users/log-in", UserSessionController, :create
    delete "/users/log-out", UserSessionController, :delete
  end
end
