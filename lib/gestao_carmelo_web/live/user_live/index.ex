defmodule GestaoCarmeloWeb.UserLive.Index do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Accounts
  alias GestaoCarmelo.Accounts.Scope
  alias GestaoCarmelo.Tenants

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope
    is_super_admin = Scope.super_admin?(scope)

    tenants = if is_super_admin, do: Tenants.list_tenants(), else: []
    users = Accounts.list_users_for_scope(scope)

    {:ok,
     socket
     |> assign(:page_title, "Usuários")
     |> assign(:is_super_admin, is_super_admin)
     |> assign(:tenants, tenants)
     |> assign(:users, users)
     |> assign(:show_invite_modal, false)
     |> assign(:invite_form, build_invite_form(scope))}
  end

  @impl true
  def handle_event("open_invite_modal", _params, socket) do
    {:noreply,
     socket
     |> assign(:show_invite_modal, true)
     |> assign(:invite_form, build_invite_form(socket.assigns.current_scope))}
  end

  def handle_event("close_invite_modal", _params, socket) do
    {:noreply, assign(socket, :show_invite_modal, false)}
  end

  def handle_event("invite_user", %{"user" => params}, socket) do
    scope = socket.assigns.current_scope
    invite_url_fun = fn token -> url(~p"/users/log-in/#{token}") end

    case Accounts.invite_user(scope, params, invite_url_fun) do
      {:ok, user} ->
        {:noreply,
         socket
         |> assign(:users, Accounts.list_users_for_scope(scope))
         |> assign(:show_invite_modal, false)
         |> assign(:invite_form, build_invite_form(scope))
         |> put_flash(:info, "Convite enviado para #{user.email}!")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :invite_form, to_form(changeset, as: "user"))}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "Não foi possível enviar o convite.")}
    end
  end

  defp build_invite_form(%Scope{} = scope) do
    defaults = %{
      "full_name" => "",
      "email" => "",
      "role" => "membro",
      "tenant_id" => if(scope.tenant, do: scope.tenant.id, else: "")
    }

    to_form(defaults, as: "user")
  end

  defp role_label(:super_admin), do: "Super Admin"
  defp role_label(:diretoria), do: "Diretoria"
  defp role_label(:membro), do: "Membro"
  defp role_label(_), do: "—"

  defp role_badge_class(:super_admin),
    do: "bg-carmelo-gold/20 text-carmelo-dark border-carmelo-gold"

  defp role_badge_class(:diretoria),
    do: "bg-carmelo-medium/15 text-carmelo-dark border-carmelo-medium/30"

  defp role_badge_class(_), do: "bg-gray-100 text-gray-700 border-gray-200"

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.saas_shell flash={@flash} current_scope={@current_scope} active_tab={:usuarios}>
      <div class="space-y-6">
        <!-- Cabeçalho -->
        <div class="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h1 class="text-2xl font-bold text-carmelo-dark">Usuários</h1>
            <p class="mt-1 text-sm text-[#2C221E]/70">
              <%= if @is_super_admin do %>
                Gerencie e convide usuários de todas as fraternidades.
              <% else %>
                Gerencie e convide membros da sua fraternidade.
              <% end %>
            </p>
          </div>

          <button
            type="button"
            phx-click="open_invite_modal"
            class="inline-flex items-center justify-center gap-2 rounded-lg bg-carmelo-dark px-4 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-carmelo-medium transition cursor-pointer"
          >
            <.icon name="hero-envelope" class="size-4" /> Convidar usuário
          </button>
        </div>

        <!-- Tabela -->
        <div class="overflow-hidden rounded-2xl border border-carmelo-medium/15 bg-white shadow-sm">
          <div class="overflow-x-auto">
            <table class="min-w-full divide-y divide-carmelo-medium/10 text-left text-sm">
              <thead class="bg-carmelo-light/70 text-xs font-semibold uppercase tracking-wider text-carmelo-dark">
                <tr>
                  <th class="px-5 py-3.5">Nome</th>
                  <th class="px-5 py-3.5">E-mail</th>
                  <th :if={@is_super_admin} class="px-5 py-3.5">Fraternidade</th>
                  <th class="px-5 py-3.5">Perfil</th>
                  <th class="px-5 py-3.5">Status</th>
                </tr>
              </thead>
              <tbody class="divide-y divide-carmelo-medium/10">
                <tr :if={@users == []}>
                  <td
                    colspan={if(@is_super_admin, do: 5, else: 4)}
                    class="px-5 py-8 text-center text-[#2C221E]/60"
                  >
                    Nenhum usuário encontrado.
                  </td>
                </tr>
                <tr :for={user <- @users} class="hover:bg-carmelo-light/40 transition">
                  <td class="px-5 py-3.5 font-medium text-[#2C221E]">
                    {user.full_name || "—"}
                  </td>
                  <td class="px-5 py-3.5 text-[#2C221E]/80">
                    {user.email}
                  </td>
                  <td :if={@is_super_admin} class="px-5 py-3.5 text-[#2C221E]/80">
                    <%= if user.tenant do %>
                      {user.tenant.display_name}
                    <% else %>
                      <span class="text-xs italic text-[#2C221E]/50">Global</span>
                    <% end %>
                  </td>
                  <td class="px-5 py-3.5">
                    <span class={[
                      "inline-flex items-center rounded-full border px-2.5 py-0.5 text-xs font-medium",
                      role_badge_class(user.role)
                    ]}>
                      {role_label(user.role)}
                    </span>
                  </td>
                  <td class="px-5 py-3.5">
                    <span class={[
                      "inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium",
                      if(user.active,
                        do: "bg-emerald-50 text-emerald-700",
                        else: "bg-red-50 text-red-700"
                      )
                    ]}>
                      {if user.active, do: "Ativo", else: "Inativo"}
                    </span>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>
      </div>

      <!-- Modal de Convite -->
      <div
        :if={@show_invite_modal}
        class="fixed inset-0 z-50 flex items-center justify-center bg-[#2C1A0E]/50 p-4 backdrop-blur-xs"
        phx-window-keydown="close_invite_modal"
        phx-key="escape"
      >
        <div
          class="w-full max-w-md rounded-2xl border border-carmelo-medium/20 bg-white p-6 shadow-xl"
          phx-click-away="close_invite_modal"
        >
          <div class="flex items-center justify-between pb-4 border-b border-carmelo-medium/10">
            <h2 class="text-lg font-bold text-carmelo-dark">Convidar novo usuário</h2>
            <button
              type="button"
              phx-click="close_invite_modal"
              class="rounded-lg p-1 text-[#2C221E]/60 hover:bg-carmelo-light hover:text-carmelo-dark cursor-pointer"
            >
              <.icon name="hero-x-mark" class="size-5" />
            </button>
          </div>

          <.form
            for={@invite_form}
            id="invite_user_form"
            phx-submit="invite_user"
            class="mt-4 space-y-4"
          >
            <div>
              <label for="invite_full_name" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Nome completo
              </label>
              <input
                type="text"
                id="invite_full_name"
                name={@invite_form[:full_name].name}
                value={@invite_form[:full_name].value}
                placeholder="Ex.: Maria de Lourdes"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label for="invite_email" class="mb-1 block text-sm font-medium text-carmelo-dark">
                E-mail
              </label>
              <input
                type="email"
                id="invite_email"
                name={@invite_form[:email].name}
                value={@invite_form[:email].value}
                placeholder="usuario@fraternidade.org"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label for="invite_role" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Perfil
              </label>
              <select
                id="invite_role"
                name={@invite_form[:role].name}
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              >
                <option value="membro">Membro</option>
                <option value="diretoria">Diretoria</option>
                <option :if={@is_super_admin} value="super_admin">Super Admin</option>
              </select>
            </div>

            <div :if={@is_super_admin}>
              <label for="invite_tenant_id" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Fraternidade
              </label>
              <select
                id="invite_tenant_id"
                name={@invite_form[:tenant_id].name}
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              >
                <option value="">— Global (apenas Super Admin) —</option>
                <option :for={tenant <- @tenants} value={tenant.id}>
                  {tenant.display_name}
                </option>
              </select>
            </div>

            <div class="flex items-center justify-end gap-3 pt-3">
              <button
                type="button"
                phx-click="close_invite_modal"
                class="rounded-lg border border-carmelo-medium/30 bg-white px-4 py-2 text-sm font-medium text-carmelo-dark hover:bg-carmelo-light cursor-pointer"
              >
                Cancelar
              </button>
              <button
                type="submit"
                class="rounded-lg bg-carmelo-dark px-4 py-2 text-sm font-semibold text-white hover:bg-carmelo-medium transition cursor-pointer"
              >
                Enviar convite
              </button>
            </div>
          </.form>
        </div>
      </div>
    </Layouts.saas_shell>
    """
  end
end
