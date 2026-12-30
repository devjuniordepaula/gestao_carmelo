defmodule GestaoCarmeloWeb.Router do
  use GestaoCarmeloWeb, :router

  import GestaoCarmeloWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {GestaoCarmeloWeb.Layouts, :root}
    plug :protect_from_forgery

    plug :put_secure_browser_headers, %{
      "content-security-policy" =>
        "default-src 'self'; img-src 'self' data: https://i.postimg.cc; style-src 'self' 'unsafe-inline'; script-src 'self' 'unsafe-inline'; connect-src 'self' ws: wss:"
    }

    plug :fetch_current_scope_for_user
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :login_rate_limit do
    plug GestaoCarmeloWeb.Plugs.LoginRateLimiter,
      limit: Application.compile_env(:gestao_carmelo, :login_rate_limit, 10),
      window_ms: 60_000
  end

  scope "/", GestaoCarmeloWeb do
    pipe_through :browser

    get "/", PageController, :home
    live "/:slug/loja", StoreLive.Catalog, :index
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:gestao_carmelo, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: GestaoCarmeloWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  ## Authentication routes

  scope "/", GestaoCarmeloWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :require_authenticated_user,
      on_mount: [
        {GestaoCarmeloWeb.UserAuth, :require_authenticated},
        {GestaoCarmeloWeb.UserAuth, :require_active_user}
      ] do
      live "/users/settings", UserLive.Settings, :edit
      live "/users/settings/confirm-email/:token", UserLive.Settings, :confirm_email
    end

    post "/users/update-password", UserSessionController, :update_password
  end

  scope "/", GestaoCarmeloWeb do
    pipe_through [:browser]

    live_session :current_user,
      on_mount: [{GestaoCarmeloWeb.UserAuth, :mount_current_scope}] do
      live "/users/register", UserLive.Registration, :new
      live "/users/log-in", UserLive.Login, :new
      live "/users/log-in/:token", UserLive.Confirmation, :new
      live "/convite/:token", UserLive.Invite, :accept
    end

    delete "/users/log-out", UserSessionController, :delete
  end

  scope "/", GestaoCarmeloWeb do
    pipe_through [:browser, :login_rate_limit]

    post "/users/log-in", UserSessionController, :create
  end

  ## Rotas do SaaS (RBAC + Multi-Tenant)

  # 1. Super Admin (gestão global de clientes e superiores da Ordem/Província)
  scope "/admin", GestaoCarmeloWeb.Admin do
    pipe_through [:browser, :require_authenticated_user]

    live_session :super_admin,
      on_mount: [
        {GestaoCarmeloWeb.UserAuth, :require_authenticated},
        {GestaoCarmeloWeb.UserAuth, :require_active_user},
        {GestaoCarmeloWeb.UserAuth, :require_super_admin}
      ] do
      live "/clientes", TenantLive.Index, :index

      # live "/superiores", SuperiorLive.Index, :index
    end
  end

  # 2. Diretoria (gestão da própria fraternidade)
  scope "/", GestaoCarmeloWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :diretoria,
      on_mount: [
        {GestaoCarmeloWeb.UserAuth, :require_authenticated},
        {GestaoCarmeloWeb.UserAuth, :require_active_user},
        {GestaoCarmeloWeb.UserAuth, :require_diretoria}
      ] do
      live "/usuarios", UserLive.Index, :index
      live "/dashboard", DashboardLive.Index, :index
      live "/financeiro", FinanceiroLive.Index, :index
      live "/contribuicoes", ContributionLive.Index, :index
      live "/auditoria", AuditLive.Index, :index
      live "/configuracoes", TenantSettingsLive.Edit, :edit
      live "/membros", MembrosLive.Index, :index
    end
  end

  # 3. Membros e Diretoria (somente leitura para :membro; gestão interna para :diretoria/:super_admin)
  scope "/", GestaoCarmeloWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :membro,
      on_mount: [
        {GestaoCarmeloWeb.UserAuth, :require_authenticated},
        {GestaoCarmeloWeb.UserAuth, :require_active_user}
      ] do
      live "/estudos", EstudosLive.Index, :index
      live "/organograma", OrganogramaLive.Index, :index
    end
  end

  # 4. Lojinha - Gestão (protegida por Diretoria + feature flag :store)
  scope "/loja", GestaoCarmeloWeb.Store do
    pipe_through [:browser, :require_authenticated_user]

    live_session :lojinha_admin,
      on_mount: [
        {GestaoCarmeloWeb.UserAuth, :require_authenticated},
        {GestaoCarmeloWeb.UserAuth, :require_active_user},
        {GestaoCarmeloWeb.UserAuth, :require_diretoria},
        {GestaoCarmeloWeb.UserAuth, {:require_module, :store}}
      ] do
      live "/gestao", AdminLive.Index, :index
    end
  end
end
