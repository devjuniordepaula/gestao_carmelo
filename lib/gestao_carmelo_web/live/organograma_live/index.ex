defmodule GestaoCarmeloWeb.OrganogramaLive.Index do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Accounts
  alias GestaoCarmelo.Accounts.Scope
  alias GestaoCarmelo.Organization
  alias GestaoCarmelo.Organization.Position

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope
    can_manage = Scope.super_admin?(scope) || Scope.diretoria?(scope)

    member_options =
      if can_manage do
        scope
        |> Accounts.list_users_for_scope()
        |> Enum.map(&{&1.full_name || &1.email, &1.id})
      else
        []
      end

    {:ok,
     socket
     |> assign(:page_title, "Organograma")
     |> assign(:can_manage, can_manage)
     |> assign(:member_options, member_options)
     |> assign(:form, build_form())
     |> load_positions(scope)}
  end

  @impl true
  def handle_event("validate", %{"position" => params}, socket) do
    form =
      %Position{}
      |> Organization.change_position(params)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, :form, form)}
  end

  @impl true
  def handle_event("save", %{"position" => params}, socket) do
    scope = socket.assigns.current_scope

    case Organization.create_position(scope, params) do
      {:ok, _position} ->
        {:noreply,
         socket
         |> assign(:form, build_form())
         |> load_positions(scope)
         |> put_flash(:info, "Cargo adicionado ao organograma.")}

      {:error, :invalid_user} ->
        {:noreply, put_flash(socket, :error, "Selecione um membro válido da fraternidade.")}

      {:error, :unauthorized} ->
        {:noreply,
         put_flash(socket, :error, "Você não tem permissão para alterar o organograma.")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    case Organization.delete_position(scope, id) do
      {:ok, _} ->
        {:noreply,
         socket
         |> load_positions(scope)
         |> put_flash(:info, "Cargo removido do organograma.")}

      {:error, :not_found} ->
        {:noreply, put_flash(socket, :error, "Cargo não encontrado.")}

      {:error, :unauthorized} ->
        {:noreply, put_flash(socket, :error, "Você não tem permissão para remover este cargo.")}
    end
  end

  defp load_positions(socket, scope) do
    positions = Organization.list_positions(scope)

    grouped =
      positions
      |> Enum.group_by(& &1.level)
      |> Enum.sort_by(fn {level, _} -> level end)

    socket
    |> assign(:positions, positions)
    |> assign(:grouped_positions, grouped)
  end

  defp build_form do
    %Position{level: 1, area: "Coordenação"}
    |> Organization.change_position()
    |> to_form()
  end

  defp level_label(1), do: "Nível 1 · Coordenação Geral"
  defp level_label(2), do: "Nível 2 · Diretoria / Conselho"
  defp level_label(3), do: "Nível 3 · Ministérios e Áreas"
  defp level_label(4), do: "Nível 4 · Equipes de Apoio"
  defp level_label(_), do: "Nível 5 · Outros Encargos"

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.saas_shell
      flash={@flash}
      current_scope={@current_scope}
      active_tab={:organograma}
      page_title={@page_title}
    >
      <div class="space-y-6">
        <div>
          <h1 class="text-2xl font-bold text-carmelo-dark">Organograma</h1>
          <p class="mt-1 text-sm text-[#2C221E]/70">
            Estrutura de serviço, coordenação e encargos da fraternidade.
          </p>
        </div>

        <div
          :if={@can_manage}
          class="rounded-2xl border border-carmelo-medium/15 bg-white p-6 shadow-sm"
        >
          <h2 class="text-base font-semibold text-carmelo-dark mb-4">Adicionar cargo / encargo</h2>
          <.form
            for={@form}
            id="position_form"
            phx-change="validate"
            phx-submit="save"
            class="grid grid-cols-1 gap-4 md:grid-cols-3"
          >
            <div>
              <label for="position_title" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Cargo / Função
              </label>
              <input
                type="text"
                id="position_title"
                name={@form[:title].name}
                value={@form[:title].value}
                placeholder="Ex.: Prior(a), Formador(a), Tesoureiro(a)"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label for="position_area" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Área / Setor
              </label>
              <input
                type="text"
                id="position_area"
                name={@form[:area].name}
                value={@form[:area].value}
                placeholder="Ex.: Coordenação, Formação, Financeiro"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label for="position_level" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Nível hierárquico
              </label>
              <select
                id="position_level"
                name={@form[:level].name}
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              >
                <option value="1" selected={to_string(@form[:level].value) == "1"}>
                  1 - Coordenação Geral
                </option>
                <option value="2" selected={to_string(@form[:level].value) == "2"}>
                  2 - Diretoria / Conselho
                </option>
                <option value="3" selected={to_string(@form[:level].value) == "3"}>
                  3 - Ministérios e Áreas
                </option>
                <option value="4" selected={to_string(@form[:level].value) == "4"}>
                  4 - Equipes de Apoio
                </option>
                <option value="5" selected={to_string(@form[:level].value) == "5"}>
                  5 - Outros Encargos
                </option>
              </select>
            </div>

            <div>
              <label for="position_user_id" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Responsável (opcional)
              </label>
              <select
                id="position_user_id"
                name={@form[:user_id].name}
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              >
                <option value="">Em aberto / A definir</option>
                <option
                  :for={{label, id} <- @member_options}
                  value={id}
                  selected={to_string(@form[:user_id].value) == to_string(id)}
                >
                  {label}
                </option>
              </select>
            </div>

            <div>
              <label
                for="position_term_label"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Mandato / Período
              </label>
              <input
                type="text"
                id="position_term_label"
                name={@form[:term_label].name}
                value={@form[:term_label].value}
                placeholder="Ex.: 2026 - 2028"
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div class="flex items-end justify-end">
              <button
                type="submit"
                phx-disable-with="Salvando..."
                class="inline-flex w-full md:w-auto items-center justify-center rounded-lg bg-carmelo-dark px-5 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-carmelo-medium transition cursor-pointer"
              >
                Adicionar ao organograma
              </button>
            </div>
          </.form>
        </div>

        <div
          :if={@grouped_positions == []}
          class="rounded-2xl border border-carmelo-medium/15 bg-white p-10 text-center shadow-sm"
        >
          <p class="text-sm text-[#2C221E]/60">
            Nenhum cargo cadastrado no organograma ainda.
          </p>
        </div>

        <div :for={{level, items} <- @grouped_positions} class="space-y-3">
          <h2 class="text-xs font-semibold uppercase tracking-wider text-carmelo-dark/70">
            {level_label(level)}
          </h2>
          <div class="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
            <div
              :for={pos <- items}
              id={"position-#{pos.id}"}
              class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm flex flex-col justify-between gap-4"
            >
              <div class="space-y-1.5">
                <div class="flex items-start justify-between gap-2">
                  <span class="inline-flex items-center rounded-full bg-carmelo-light px-2.5 py-0.5 text-xs font-medium text-carmelo-dark">
                    {pos.area}
                  </span>
                  <span :if={pos.term_label} class="text-[11px] font-medium text-[#2C221E]/50">
                    {pos.term_label}
                  </span>
                </div>
                <h3 class="text-base font-bold text-carmelo-dark pt-1">{pos.title}</h3>
                <p class="text-sm text-[#2C221E]/80">
                  {if pos.user, do: pos.user.full_name || pos.user.email, else: "Em aberto"}
                </p>
              </div>

              <div :if={@can_manage} class="flex justify-end border-t border-carmelo-medium/10 pt-3">
                <button
                  type="button"
                  phx-click="delete"
                  phx-value-id={pos.id}
                  data-confirm="Deseja remover este cargo do organograma?"
                  class="text-xs font-semibold text-red-700 hover:text-red-900 hover:underline cursor-pointer"
                >
                  Remover
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>
    </Layouts.saas_shell>
    """
  end
end
