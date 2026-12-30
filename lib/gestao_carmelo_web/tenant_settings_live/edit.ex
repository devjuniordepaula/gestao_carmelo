defmodule GestaoCarmeloWeb.TenantSettingsLive.Edit do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Tenants

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope

    case scope.tenant do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Nenhuma fraternidade vinculada ao seu usuário.")
         |> push_navigate(to: ~p"/usuarios")}

      tenant ->
        form =
          tenant
          |> Tenants.change_tenant_settings()
          |> to_form()

        {:ok,
         socket
         |> assign(:page_title, "Configurações da Fraternidade")
         |> assign(:tenant, tenant)
         |> assign(:form, form)}
    end
  end

  @impl true
  def handle_event("validate", %{"tenant" => params}, socket) do
    form =
      socket.assigns.tenant
      |> Tenants.change_tenant_settings(params)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, :form, form)}
  end

  @impl true
  def handle_event("save", %{"tenant" => params}, socket) do
    scope = socket.assigns.current_scope
    tenant = socket.assigns.tenant

    case Tenants.update_tenant_settings(scope, tenant, params) do
      {:ok, updated_tenant} ->
        form =
          updated_tenant
          |> Tenants.change_tenant_settings()
          |> to_form()

        {:noreply,
         socket
         |> assign(:tenant, updated_tenant)
         |> assign(:form, form)
         |> put_flash(:info, "Configurações atualizadas com sucesso.")}

      {:error, :unauthorized} ->
        {:noreply,
         socket
         |> put_flash(:error, "Você não tem permissão para alterar esta fraternidade.")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.saas_shell
      flash={@flash}
      current_scope={@current_scope}
      active_tab={:configuracoes}
      page_title={@page_title}
    >
      <div class="space-y-6">
        <div>
          <h1 class="text-2xl font-bold text-carmelo-dark">Configurações da Fraternidade</h1>
          <p class="mt-1 text-sm text-[#2C221E]/70">
            Atualize os dados de exibição da sua comunidade.
          </p>
        </div>

        <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-6 shadow-sm space-y-6">
          <div class="grid grid-cols-1 gap-4 sm:grid-cols-2 text-sm border-b border-carmelo-medium/10 pb-4">
            <div>
              <span class="block text-xs font-semibold uppercase tracking-wider text-[#2C221E]/50">
                Slug (identificador)
              </span>
              <span class="mt-1 inline-block font-mono text-carmelo-dark">
                {@tenant.slug}
              </span>
            </div>
            <div>
              <span class="block text-xs font-semibold uppercase tracking-wider text-[#2C221E]/50">
                Módulo Lojinha
              </span>
              <span class="mt-1 inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium bg-carmelo-light text-carmelo-dark">
                {if Map.get(@tenant.enabled_modules, "store"), do: "Ativo", else: "Inativo"}
              </span>
            </div>
          </div>

          <.form
            for={@form}
            id="tenant_settings_form"
            phx-change="validate"
            phx-submit="save"
            class="grid grid-cols-1 gap-4 md:grid-cols-2"
          >
            <div>
              <label
                for="tenant_display_name"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Nome de exibição
              </label>
              <input
                type="text"
                id="tenant_display_name"
                name={@form[:display_name].name}
                value={@form[:display_name].value}
                placeholder="Ex.: Fraternidade Santa Teresa"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label for="tenant_logo_url" class="mb-1 block text-sm font-medium text-carmelo-dark">
                URL do brasão / logo
              </label>
              <input
                type="url"
                id="tenant_logo_url"
                name={@form[:logo_url].name}
                value={@form[:logo_url].value}
                placeholder="https://..."
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div class="md:col-span-2 flex justify-end pt-2">
              <button
                type="submit"
                phx-disable-with="Salvando..."
                class="inline-flex items-center justify-center rounded-lg bg-carmelo-dark px-5 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-carmelo-medium transition cursor-pointer"
              >
                Salvar alterações
              </button>
            </div>
          </.form>
        </div>
      </div>
    </Layouts.saas_shell>
    """
  end
end
