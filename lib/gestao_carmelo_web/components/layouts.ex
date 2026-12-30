defmodule GestaoCarmeloWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use GestaoCarmeloWeb, :html

  alias GestaoCarmelo.Accounts.Scope

  embed_templates "layouts/*"

  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://phoenix.hexdocs.pm/scopes.html)"

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <header class="navbar px-4 sm:px-6 lg:px-8">
      <div class="flex-1">
        <a href="/" class="flex-1 flex w-fit items-center gap-2">
          <img src={~p"/images/logo.svg"} width="36" />
          <span class="text-sm font-semibold">v{Application.spec(:phoenix, :vsn)}</span>
        </a>
      </div>
      <div class="flex-none">
        <ul class="flex px-1 space-x-4 items-center">
          <li>
            <a href="https://phoenixframework.org/" class="btn btn-ghost">Website</a>
          </li>
          <li>
            <a href="https://github.com/phoenixframework/phoenix" class="btn btn-ghost">GitHub</a>
          </li>
          <li>
            <.theme_toggle />
          </li>
          <li>
            <a href="https://phoenix.hexdocs.pm/overview.html" class="btn btn-primary">
              Get Started <span aria-hidden="true">&rarr;</span>
            </a>
          </li>
        </ul>
      </div>
    </header>

    <main class="px-4 py-20 sm:px-6 lg:px-8">
      <div class="mx-auto max-w-2xl space-y-4">
        {render_slot(@inner_block)}
      </div>
    </main>

    <.flash_group flash={@flash} />
    """
  end

  @doc """
  Shell principal responsivo do SaaS (sidebar desktop + bottom nav mobile).
  Utiliza largura total (w-full) e respeita permissões RBAC e feature flags.
  """
  attr :current_scope, :map, default: nil
  attr :flash, :map, required: true
  attr :active_tab, :atom, default: :home
  attr :page_title, :string, default: nil
  slot :inner_block, required: true

  def saas_shell(assigns) do
    tenant = assigns.current_scope && assigns.current_scope.tenant
    user = assigns.current_scope && assigns.current_scope.user

    assigns =
      assigns
      |> assign(:tenant, tenant)
      |> assign(:user, user)
      |> assign(:tenant_name, (tenant && tenant.display_name) || "Gestão Carmelo")
      |> assign(:is_super_admin, Scope.super_admin?(assigns.current_scope))
      |> assign(:is_diretoria, Scope.diretoria?(assigns.current_scope))
      |> assign(:store_enabled, Scope.module_enabled?(assigns.current_scope, :store))

    ~H"""
    <div class="flex min-h-screen w-full bg-carmelo-light text-[#2C221E]">
      <!-- Sidebar Desktop -->
      <aside class="hidden md:flex md:w-64 md:flex-col md:fixed md:inset-y-0 bg-carmelo-dark text-carmelo-light shadow-xl">
        <div class="flex h-16 items-center gap-3 border-b border-white/10 px-5">
          <%= if @tenant && @tenant.logo_url do %>
            <img
              src={@tenant.logo_url}
              alt={@tenant_name}
              class="h-9 w-9 rounded-full object-cover border border-carmelo-gold"
            />
          <% else %>
            <div class="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-carmelo-gold/20 border border-carmelo-gold text-xs font-bold text-carmelo-gold">
              {String.slice(@tenant_name, 0, 2) |> String.upcase()}
            </div>
          <% end %>
          <div class="min-w-0">
            <p class="truncate text-sm font-semibold text-white">{@tenant_name}</p>
            <p class="truncate text-[11px] text-carmelo-gold/90">Gestão Carmelo</p>
          </div>
        </div>

        <nav class="flex-1 space-y-1 overflow-y-auto px-3 py-4 text-sm">
          <.nav_item
            :if={@is_super_admin}
            href={~p"/admin/clientes"}
            label="Clientes (Admin)"
            icon="hero-building-office-2"
            active={@active_tab == :admin_tenants}
          />
          <.nav_item
            :if={@is_diretoria || @is_super_admin}
            href={~p"/membros"}
            label="Membros e Presença"
            icon="hero-identification"
            active={@active_tab == :membros}
          />

          <.nav_item
            :if={@is_diretoria}
            href={~p"/dashboard"}
            label="Painel"
            icon="hero-home"
            active={@active_tab == :dashboard}
          />
          <.nav_item
            :if={@is_diretoria}
            href={~p"/financeiro"}
            label="Financeiro"
            icon="hero-banknotes"
            active={@active_tab == :financeiro}
          />
          <.nav_item
            :if={@is_diretoria}
            href={~p"/contribuicoes"}
            label="Contribuições"
            icon="hero-currency-dollar"
            active={@active_tab == :contribuicoes}
          />
          <.nav_item
            :if={@is_diretoria}
            href={~p"/auditoria"}
            label="Auditoria"
            icon="hero-clipboard-document-list"
            active={@active_tab == :auditoria}
          />
          <.nav_item
            href={~p"/organograma"}
            label="Organograma"
            icon="hero-users"
            active={@active_tab == :organograma}
          />
          <.nav_item
            href={~p"/estudos"}
            label="Estudos"
            icon="hero-book-open"
            active={@active_tab == :estudos}
          />
          <.nav_item
            :if={@is_diretoria && @store_enabled}
            href={~p"/loja/gestao"}
            label="Lojinha"
            icon="hero-shopping-bag"
            active={@active_tab == :loja}
          />

          <.nav_item
            :if={@is_diretoria}
            href={~p"/usuarios"}
            label="Usuários"
            icon="hero-user-group"
            active={@active_tab == :usuarios}
          />
          <.nav_item
            :if={@is_diretoria}
            href={~p"/configuracoes"}
            label="Configurações"
            icon="hero-cog-6-tooth"
            active={@active_tab == :configuracoes}
          />
        </nav>

        <div class="border-t border-white/10 p-4">
          <div class="flex items-center justify-between gap-2">
            <div class="min-w-0">
              <p class="truncate text-xs font-medium text-white">
                {(@user && (@user.full_name || @user.email)) || "Visitante"}
              </p>
              <p class="truncate text-[11px] uppercase tracking-wider text-carmelo-gold/80">
                {@user && @user.role}
              </p>
            </div>
            <.link
              :if={@user}
              href={~p"/users/log-out"}
              method="delete"
              class="rounded-lg p-1.5 text-carmelo-light/80 hover:bg-white/10 hover:text-white transition"
              title="Sair"
            >
              <.icon name="hero-arrow-right-on-rectangle" class="size-5" />
            </.link>
          </div>
        </div>
      </aside>

      <!-- Área Principal (w-full) -->
      <div class="flex flex-1 flex-col w-full md:pl-64">
        <header class="sticky top-0 z-30 flex h-16 w-full items-center justify-between border-b border-carmelo-medium/15 bg-white/95 px-4 md:px-8 backdrop-blur">
          <h1 class="text-lg font-semibold text-carmelo-dark truncate">
            {@page_title || @tenant_name}
          </h1>
          <div class="flex items-center gap-3">
            <.link
              :if={@user}
              navigate={~p"/users/settings"}
              class="rounded-lg border border-carmelo-medium/20 px-3 py-1.5 text-xs font-medium text-carmelo-dark hover:bg-carmelo-light transition"
            >
              Minha Conta
            </.link>
          </div>
        </header>

        <main class="flex-1 w-full px-4 py-6 pb-24 md:px-8 md:pb-8">
          <.flash_group flash={@flash} />
          {render_slot(@inner_block)}
        </main>
      </div>

      <!-- Bottom Nav Mobile -->
      <nav class="fixed bottom-0 inset-x-0 z-40 flex h-16 items-center justify-around border-t border-carmelo-medium/20 bg-carmelo-dark text-carmelo-light md:hidden">
        <.mobile_nav_item
          :if={@is_diretoria}
          href={~p"/dashboard"}
          label="Painel"
          icon="hero-home"
          active={@active_tab == :dashboard}
        />
        <.mobile_nav_item
          :if={@is_diretoria}
          href={~p"/financeiro"}
          label="Caixa"
          icon="hero-banknotes"
          active={@active_tab == :financeiro}
        />
        <.mobile_nav_item
          :if={@is_diretoria}
          href={~p"/contribuicoes"}
          label="Mensal."
          icon="hero-currency-dollar"
          active={@active_tab == :contribuicoes}
        />
        <.mobile_nav_item
          :if={@is_diretoria}
          href={~p"/usuarios"}
          label="Usuários"
          icon="hero-user-group"
          active={@active_tab == :usuarios}
        />
        <.mobile_nav_item
          href={~p"/users/settings"}
          label="Conta"
          icon="hero-user-circle"
          active={@active_tab == :conta}
        />
      </nav>
    </div>
    """
  end

  attr :href, :string, required: true
  attr :label, :string, required: true
  attr :icon, :string, required: true
  attr :active, :boolean, default: false

  defp nav_item(assigns) do
    ~H"""
    <.link
      navigate={@href}
      class={[
        "flex items-center gap-3 rounded-lg px-3 py-2.5 font-medium transition",
        @active && "bg-carmelo-medium text-white shadow-sm",
        !@active && "text-carmelo-light/80 hover:bg-white/10 hover:text-white"
      ]}
    >
      <.icon name={@icon} class="size-5 shrink-0" />
      <span class="truncate">{@label}</span>
    </.link>
    """
  end

  attr :href, :string, required: true
  attr :label, :string, required: true
  attr :icon, :string, required: true
  attr :active, :boolean, default: false

  defp mobile_nav_item(assigns) do
    ~H"""
    <.link
      navigate={@href}
      class={[
        "flex flex-col items-center justify-center gap-0.5 px-2 py-1 text-[10px] font-medium",
        @active && "text-carmelo-gold",
        !@active && "text-carmelo-light/75"
      ]}
    >
      <.icon name={@icon} class="size-5" />
      <span>{@label}</span>
    </.link>
    """
  end

  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={
          show(".phx-client-error #client-error")
          |> JS.remove_attribute("hidden", to: ".phx-client-error #client-error")
        }
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={
          show(".phx-server-error #server-error")
          |> JS.remove_attribute("hidden", to: ".phx-server-error #server-error")
        }
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  def theme_toggle(assigns) do
    ~H"""
    <div class="card relative flex flex-row items-center border-2 border-base-300 bg-base-300 rounded-full">
      <div class="absolute w-1/3 h-full rounded-full border-1 border-base-200 bg-base-100 brightness-200 left-0 [[data-theme=light]_&]:left-1/3 [[data-theme=dark]_&]:left-2/3 [[data-theme-source=system]_&]:!left-0 transition-[left]" />

      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="system"
      >
        <.icon name="hero-computer-desktop-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>

      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="light"
      >
        <.icon name="hero-sun-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>

      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="dark"
      >
        <.icon name="hero-moon-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>
    </div>
    """
  end
end
