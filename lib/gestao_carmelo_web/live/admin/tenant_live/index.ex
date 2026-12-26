defmodule GestaoCarmeloWeb.Admin.TenantLive.Index do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Tenants
  alias GestaoCarmelo.Tenants.Tenant

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Clientes (Fraternidades)")
     |> assign(:tenants, Tenants.list_tenants())
     |> assign(:show_form_modal, false)
     |> assign(:editing_tenant, nil)
     |> assign(:confirm_tenant, nil)
     |> assign(:form, to_form(Tenants.change_tenant(%Tenant{})))}
  end

  @impl true
  def handle_event("new", _params, socket) do
    changeset = Tenants.change_tenant(%Tenant{})

    {:noreply,
     socket
     |> assign(:editing_tenant, nil)
     |> assign(:form, to_form(changeset))
     |> assign(:show_form_modal, true)}
  end

  def handle_event("edit", %{"id" => id}, socket) do
    tenant = Tenants.get_tenant!(id)
    changeset = Tenants.change_tenant(tenant)

    {:noreply,
     socket
     |> assign(:editing_tenant, tenant)
     |> assign(:form, to_form(changeset))
     |> assign(:show_form_modal, true)}
  end

  def handle_event("close_modal", _params, socket) do
    {:noreply,
     socket
     |> assign(:show_form_modal, false)
     |> assign(:editing_tenant, nil)
     |> assign(:confirm_tenant, nil)}
  end

  def handle_event("validate", %{"tenant" => params}, socket) do
    tenant = socket.assigns.editing_tenant || %Tenant{}
    changeset = Tenants.change_tenant(tenant, normalize_params(tenant, params))

    {:noreply, assign(socket, :form, to_form(changeset, action: :validate))}
  end

  def handle_event("save", %{"tenant" => params}, socket) do
    case socket.assigns.editing_tenant do
      nil -> save_new(socket, params)
      tenant -> save_edit(socket, tenant, params)
    end
  end

  def handle_event("toggle_store", %{"id" => id}, socket) do
    tenant = Tenants.get_tenant!(id)

    case Tenants.toggle_module(tenant, :store) do
      {:ok, updated} ->
        status = if updated.enabled_modules["store"], do: "ativada", else: "desativada"

        {:noreply,
         socket
         |> assign(:tenants, Tenants.list_tenants())
         |> put_flash(:info, "Lojinha #{status} para #{updated.display_name}.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Não foi possível alterar o módulo da lojinha.")}
    end
  end

  def handle_event("ask_toggle_active", %{"id" => id}, socket) do
    {:noreply, assign(socket, :confirm_tenant, Tenants.get_tenant!(id))}
  end

  def handle_event("confirm_toggle_active", _params, socket) do
    tenant = socket.assigns.confirm_tenant

    case Tenants.toggle_active(tenant) do
      {:ok, updated} ->
        status = if updated.active, do: "reativado", else: "suspenso"

        {:noreply,
         socket
         |> assign(:confirm_tenant, nil)
         |> assign(:tenants, Tenants.list_tenants())
         |> put_flash(:info, "Cliente #{updated.display_name} #{status}.")}

      {:error, _} ->
        {:noreply,
         socket
         |> assign(:confirm_tenant, nil)
         |> put_flash(:error, "Não foi possível atualizar o status do cliente.")}
    end
  end

  defp save_new(socket, params) do
    params = normalize_params(%Tenant{}, params)

    case Tenants.create_tenant(params) do
      {:ok, _tenant} ->
        {:noreply,
         socket
         |> assign(:tenants, Tenants.list_tenants())
         |> assign(:show_form_modal, false)
         |> put_flash(:info, "Cliente cadastrado com sucesso!")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  defp save_edit(socket, tenant, params) do
    params = normalize_params(tenant, params)

    case Tenants.update_tenant(tenant, params) do
      {:ok, _tenant} ->
        {:noreply,
         socket
         |> assign(:tenants, Tenants.list_tenants())
         |> assign(:show_form_modal, false)
         |> assign(:editing_tenant, nil)
         |> put_flash(:info, "Cliente atualizado com sucesso!")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  defp normalize_params(tenant, params) do
    store_flag = Map.get(params, "store_enabled") == "true"
    modules = Map.put(tenant.enabled_modules || %{}, "store", store_flag)
    Map.put(params, "enabled_modules", modules)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.saas_shell
      current_scope={@current_scope}
      flash={@flash}
      active_tab={:admin_tenants}
      page_title={@page_title}
    >
      <div class="space-y-6">
        <div class="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h2 class="text-xl font-bold text-carmelo-dark">Fraternidades Cadastradas</h2>
            <p class="text-sm text-[#2C221E]/70">
              Gerencie clientes ativos, identidade básica e módulos habilitados.
            </p>
          </div>
          <button
            type="button"
            phx-click="new"
            class="inline-flex items-center justify-center gap-2 rounded-lg bg-carmelo-dark px-4 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-carmelo-medium transition"
          >
            <.icon name="hero-plus" class="size-4" /> Novo Cliente
          </button>
        </div>

        <div class="overflow-x-auto rounded-2xl border border-carmelo-medium/15 bg-white shadow-sm">
          <table class="min-w-full divide-y divide-carmelo-medium/10 text-sm">
            <thead class="bg-carmelo-light/80 text-left text-xs font-semibold uppercase tracking-wider text-carmelo-dark">
              <tr>
                <th class="px-6 py-3.5">Fraternidade</th>
                <th class="px-6 py-3.5">Slug</th>
                <th class="px-6 py-3.5">Lojinha</th>
                <th class="px-6 py-3.5">Status</th>
                <th class="px-6 py-3.5 text-right">Ações</th>
              </tr>
            </thead>
            <tbody class="divide-y divide-carmelo-medium/10">
              <tr :for={tenant <- @tenants} class="hover:bg-carmelo-light/40 transition">
                <td class="px-6 py-4 font-medium text-carmelo-dark">
                  {tenant.display_name}
                </td>
                <td class="px-6 py-4 font-mono text-xs text-[#2C221E]/70">
                  {tenant.slug}
                </td>
                <td class="px-6 py-4">
                  <button
                    type="button"
                    phx-click="toggle_store"
                    phx-value-id={tenant.id}
                    class={[
                      "rounded-full px-3 py-1 text-xs font-semibold transition",
                      tenant.enabled_modules["store"] &&
                        "bg-carmelo-gold/20 text-carmelo-dark hover:bg-carmelo-gold/30",
                      !tenant.enabled_modules["store"] &&
                        "bg-gray-100 text-gray-500 hover:bg-gray-200"
                    ]}
                  >
                    {if tenant.enabled_modules["store"], do: "Ativa", else: "Desligada"}
                  </button>
                </td>
                <td class="px-6 py-4">
                  <span class={[
                    "rounded-full px-2.5 py-1 text-xs font-semibold",
                    tenant.active && "bg-emerald-100 text-emerald-800",
                    !tenant.active && "bg-red-100 text-red-700"
                  ]}>
                    {if tenant.active, do: "Ativo", else: "Suspenso"}
                  </span>
                </td>
                <td class="px-6 py-4 text-right space-x-2 whitespace-nowrap">
                  <button
                    type="button"
                    phx-click="edit"
                    phx-value-id={tenant.id}
                    class="rounded-lg border border-carmelo-medium/25 px-3 py-1.5 text-xs font-medium text-carmelo-dark hover:bg-carmelo-light transition"
                  >
                    Editar
                  </button>
                  <button
                    type="button"
                    phx-click="ask_toggle_active"
                    phx-value-id={tenant.id}
                    class={[
                      "rounded-lg px-3 py-1.5 text-xs font-medium transition",
                      tenant.active && "border border-red-200 text-red-700 hover:bg-red-50",
                      !tenant.active &&
                        "border border-emerald-200 text-emerald-700 hover:bg-emerald-50"
                    ]}
                  >
                    {if tenant.active, do: "Suspender", else: "Reativar"}
                  </button>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>

      <.carmelo_modal
        id="tenant-form-modal"
        show={@show_form_modal}
        title={if @editing_tenant, do: "Editar Cliente", else: "Novo Cliente"}
        on_cancel={JS.push("close_modal")}
      >
        <.form for={@form} phx-change="validate" phx-submit="save" class="space-y-4">
          <.input
            field={@form[:display_name]}
            label="Nome de exibição"
            placeholder="Ex.: FENSC - Grupo São José"
          />
          <.input field={@form[:slug]} label="Slug (URL)" placeholder="Ex.: sao-jose" />
          <.input field={@form[:logo_url]} label="URL da logo (opcional)" placeholder="https://..." />

          <label class="flex items-center gap-2 text-sm text-[#2C221E] pt-1">
            <input type="hidden" name="tenant[store_enabled]" value="false" />
            <input
              type="checkbox"
              name="tenant[store_enabled]"
              value="true"
              checked={(@form[:enabled_modules].value || %{})["store"] == true}
              class="rounded border-carmelo-medium/40 text-carmelo-dark focus:ring-carmelo-medium"
            />
            <span>Habilitar módulo de Lojinha</span>
          </label>

          <div class="flex justify-end gap-3 pt-4">
            <button
              type="button"
              phx-click="close_modal"
              class="rounded-lg border border-carmelo-medium/30 px-4 py-2 text-sm font-medium text-carmelo-dark hover:bg-carmelo-light transition"
            >
              Cancelar
            </button>
            <button
              type="submit"
              class="rounded-lg bg-carmelo-dark px-4 py-2 text-sm font-semibold text-white hover:bg-carmelo-medium transition"
            >
              Salvar
            </button>
          </div>
        </.form>
      </.carmelo_modal>

      <.confirm_dialog
        :if={@confirm_tenant}
        id="confirm-tenant-status"
        show={true}
        title={if @confirm_tenant.active, do: "Suspender cliente?", else: "Reativar cliente?"}
        message={
          if @confirm_tenant.active,
            do:
              "Ao suspender #{@confirm_tenant.display_name}, os membros e a diretoria perderão acesso temporariamente.",
            else:
              "Ao reativar #{@confirm_tenant.display_name}, o acesso será restaurado imediatamente."
        }
        confirm_label={if @confirm_tenant.active, do: "Suspender", else: "Reativar"}
        danger={@confirm_tenant.active}
        on_confirm={JS.push("confirm_toggle_active")}
        on_cancel={JS.push("close_modal")}
      />
    </Layouts.saas_shell>
    """
  end
end
