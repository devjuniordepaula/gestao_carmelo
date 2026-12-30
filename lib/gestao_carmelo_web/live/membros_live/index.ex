defmodule GestaoCarmeloWeb.MembrosLive.Index do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Members
  alias GestaoCarmelo.Members.Member

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope

    {:ok,
     socket
     |> assign(:page_title, "Membros e Presença")
     |> assign(:active_subtab, :cadastro)
     |> assign(:filter_group, "all")
     |> assign(:meeting_date, Date.utc_today())
     |> assign(:form, build_form())
     |> load_data(scope)}
  end

  @impl true
  def handle_event("switch_tab", %{"tab" => tab}, socket) do
    subtab = if tab == "presenca", do: :presenca, else: :cadastro

    {:noreply,
     socket
     |> assign(:active_subtab, subtab)
     |> load_data(socket.assigns.current_scope)}
  end

  @impl true
  def handle_event("filter_group", %{"group" => group}, socket) do
    {:noreply,
     socket
     |> assign(:filter_group, group)
     |> load_data(socket.assigns.current_scope)}
  end

  @impl true
  def handle_event("change_meeting_date", %{"meeting_date" => date_str}, socket) do
    case Date.from_iso8601(date_str) do
      {:ok, date} ->
        {:noreply,
         socket
         |> assign(:meeting_date, date)
         |> load_data(socket.assigns.current_scope)}

      _ ->
        {:noreply, socket}
    end
  end

  @impl true
  def handle_event("validate", %{"member" => params}, socket) do
    form =
      %Member{}
      |> Members.change_member(params)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, :form, form)}
  end

  @impl true
  def handle_event("save", %{"member" => params}, socket) do
    scope = socket.assigns.current_scope

    case Members.create_member(scope, params) do
      {:ok, _member} ->
        {:noreply,
         socket
         |> assign(:form, build_form())
         |> load_data(scope)
         |> put_flash(:info, "Membro cadastrado com sucesso.")}

      {:error, :unauthorized} ->
        {:noreply, put_flash(socket, :error, "Você não tem permissão para cadastrar membros.")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    case Members.delete_member(scope, id) do
      {:ok, _} ->
        {:noreply,
         socket
         |> load_data(scope)
         |> put_flash(:info, "Membro removido do cadastro.")}

      {:error, :not_found} ->
        {:noreply, put_flash(socket, :error, "Membro não encontrado.")}

      {:error, :unauthorized} ->
        {:noreply, put_flash(socket, :error, "Você não tem permissão para remover este membro.")}
    end
  end

  @impl true
  def handle_event("mark_attendance", %{"member_id" => member_id, "status" => status}, socket) do
    scope = socket.assigns.current_scope
    meeting_date = socket.assigns.meeting_date

    case Members.record_attendance(scope, member_id, meeting_date, status) do
      {:ok, _} ->
        {:noreply, load_data(socket, scope)}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Não foi possível registrar a presença.")}
    end
  end

  defp load_data(socket, scope) do
    groups = Members.list_formation_groups(scope)
    members = Members.list_members(scope, formation_group: socket.assigns.filter_group)
    attendances_map = Members.list_attendances_map(scope, socket.assigns.meeting_date)

    socket
    |> assign(:groups, groups)
    |> assign(:members, members)
    |> assign(:attendances_map, attendances_map)
  end

  defp build_form do
    %Member{formation_group: "Aspirantes", joined_at: Date.utc_today()}
    |> Members.change_member()
    |> to_form()
  end

  defp format_date(nil), do: "—"
  defp format_date(date), do: Calendar.strftime(date, "%d/%m/%Y")

  defp attendance_status(attendances_map, member_id) do
    case Map.get(attendances_map, member_id) do
      nil -> nil
      att -> att.status
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.saas_shell
      flash={@flash}
      current_scope={@current_scope}
      active_tab={:membros}
      page_title={@page_title}
    >
      <div class="space-y-6">
        <div class="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h1 class="text-2xl font-bold text-carmelo-dark">Membros e Presença</h1>
            <p class="mt-1 text-sm text-[#2C221E]/70">
              Cadastro completo dos membros da fraternidade e controle de frequência nos encontros.
            </p>
          </div>

          <div class="inline-flex rounded-xl border border-carmelo-medium/20 bg-white p-1 shadow-sm">
            <button
              type="button"
              phx-click="switch_tab"
              phx-value-tab="cadastro"
              class={[
                "rounded-lg px-4 py-2 text-xs font-semibold transition cursor-pointer",
                @active_subtab == :cadastro && "bg-carmelo-dark text-white",
                @active_subtab != :cadastro && "text-carmelo-dark hover:bg-carmelo-light"
              ]}
            >
              Cadastro de Membros
            </button>
            <button
              type="button"
              phx-click="switch_tab"
              phx-value-tab="presenca"
              class={[
                "rounded-lg px-4 py-2 text-xs font-semibold transition cursor-pointer",
                @active_subtab == :presenca && "bg-carmelo-dark text-white",
                @active_subtab != :presenca && "text-carmelo-dark hover:bg-carmelo-light"
              ]}
            >
              Controle de Presença
            </button>
          </div>
        </div>

        <!-- ABA: CADASTRO -->
        <div :if={@active_subtab == :cadastro} class="space-y-6">
          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-6 shadow-sm">
            <h2 class="text-base font-semibold text-carmelo-dark mb-4">Novo membro</h2>
            <.form
              for={@form}
              id="member_form"
              phx-change="validate"
              phx-submit="save"
              class="grid grid-cols-1 gap-4 md:grid-cols-3"
            >
              <div class="md:col-span-2">
                <label for="member_full_name" class="mb-1 block text-sm font-medium text-carmelo-dark">
                  Nome completo
                </label>
                <input
                  type="text"
                  id="member_full_name"
                  name={@form[:full_name].name}
                  value={@form[:full_name].value}
                  placeholder="Ex.: Maria de Lourdes Silva"
                  required
                  class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
                />
              </div>

              <div>
                <label
                  for="member_birth_date"
                  class="mb-1 block text-sm font-medium text-carmelo-dark"
                >
                  Data de nascimento
                </label>
                <input
                  type="date"
                  id="member_birth_date"
                  name={@form[:birth_date].name}
                  value={@form[:birth_date].value}
                  class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
                />
              </div>

              <div>
                <label for="member_phone" class="mb-1 block text-sm font-medium text-carmelo-dark">
                  Telefone
                </label>
                <input
                  type="text"
                  id="member_phone"
                  name={@form[:phone].name}
                  value={@form[:phone].value}
                  placeholder="(85) 99999-9999"
                  class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
                />
              </div>

              <div class="md:col-span-2">
                <label for="member_address" class="mb-1 block text-sm font-medium text-carmelo-dark">
                  Endereço
                </label>
                <input
                  type="text"
                  id="member_address"
                  name={@form[:address].name}
                  value={@form[:address].value}
                  placeholder="Rua, número, bairro"
                  class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
                />
              </div>

              <div>
                <label for="member_parish" class="mb-1 block text-sm font-medium text-carmelo-dark">
                  Paróquia
                </label>
                <input
                  type="text"
                  id="member_parish"
                  name={@form[:parish].name}
                  value={@form[:parish].value}
                  placeholder="Ex.: Paróquia Nossa Senhora do Carmo"
                  class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
                />
              </div>

              <div>
                <label for="member_joined_at" class="mb-1 block text-sm font-medium text-carmelo-dark">
                  Data de ingresso
                </label>
                <input
                  type="date"
                  id="member_joined_at"
                  name={@form[:joined_at].name}
                  value={@form[:joined_at].value}
                  class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
                />
              </div>

              <div>
                <label
                  for="member_formation_group"
                  class="mb-1 block text-sm font-medium text-carmelo-dark"
                >
                  Grupo de formação
                </label>
                <input
                  type="text"
                  id="member_formation_group"
                  name={@form[:formation_group].name}
                  value={@form[:formation_group].value}
                  placeholder="Ex.: Aspirantes, Formação I, Profissão"
                  required
                  class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
                />
              </div>

              <div class="md:col-span-3 flex justify-end">
                <button
                  type="submit"
                  phx-disable-with="Salvando..."
                  class="inline-flex items-center justify-center rounded-lg bg-carmelo-dark px-5 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-carmelo-medium transition cursor-pointer"
                >
                  Cadastrar membro
                </button>
              </div>
            </.form>
          </div>

          <div class="overflow-hidden rounded-2xl border border-carmelo-medium/15 bg-white shadow-sm">
            <div class="flex flex-wrap items-center justify-between gap-3 border-b border-carmelo-medium/10 px-5 py-4">
              <h2 class="text-base font-semibold text-carmelo-dark">
                Membros cadastrados ({length(@members)})
              </h2>
              <div class="flex flex-wrap gap-2">
                <button
                  type="button"
                  phx-click="filter_group"
                  phx-value-group="all"
                  class={[
                    "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                    @filter_group == "all" && "bg-carmelo-dark text-white",
                    @filter_group != "all" &&
                      "bg-carmelo-light text-carmelo-dark hover:bg-carmelo-medium/15"
                  ]}
                >
                  Todos
                </button>
                <button
                  :for={group <- @groups}
                  type="button"
                  phx-click="filter_group"
                  phx-value-group={group}
                  class={[
                    "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                    @filter_group == group && "bg-carmelo-dark text-white",
                    @filter_group != group &&
                      "bg-carmelo-light text-carmelo-dark hover:bg-carmelo-medium/15"
                  ]}
                >
                  {group}
                </button>
              </div>
            </div>

            <div class="overflow-x-auto">
              <table class="min-w-full divide-y divide-carmelo-medium/10 text-left text-sm">
                <thead class="bg-carmelo-light/70 text-xs font-semibold uppercase tracking-wider text-carmelo-dark">
                  <tr>
                    <th class="px-5 py-3.5">Nome</th>
                    <th class="px-5 py-3.5">Nascimento</th>
                    <th class="px-5 py-3.5">Telefone</th>
                    <th class="px-5 py-3.5">Paróquia</th>
                    <th class="px-5 py-3.5">Ingresso</th>
                    <th class="px-5 py-3.5">Grupo</th>
                    <th class="px-5 py-3.5 text-right">Ações</th>
                  </tr>
                </thead>
                <tbody class="divide-y divide-carmelo-medium/10">
                  <tr :if={@members == []}>
                    <td colspan="7" class="px-5 py-8 text-center text-[#2C221E]/60">
                      Nenhum membro cadastrado ainda.
                    </td>
                  </tr>
                  <tr
                    :for={m <- @members}
                    id={"member-#{m.id}"}
                    class="hover:bg-carmelo-light/40 transition"
                  >
                    <td class="px-5 py-3.5">
                      <p class="font-medium text-[#2C221E]">{m.full_name}</p>
                      <p :if={m.address} class="text-xs text-[#2C221E]/60">{m.address}</p>
                    </td>
                    <td class="px-5 py-3.5 whitespace-nowrap">{format_date(m.birth_date)}</td>
                    <td class="px-5 py-3.5 whitespace-nowrap">{m.phone || "—"}</td>
                    <td class="px-5 py-3.5">{m.parish || "—"}</td>
                    <td class="px-5 py-3.5 whitespace-nowrap">{format_date(m.joined_at)}</td>
                    <td class="px-5 py-3.5 whitespace-nowrap">
                      <span class="inline-flex items-center rounded-full bg-carmelo-light px-2.5 py-0.5 text-xs font-medium text-carmelo-dark">
                        {m.formation_group}
                      </span>
                    </td>
                    <td class="px-5 py-3.5 text-right whitespace-nowrap">
                      <button
                        type="button"
                        phx-click="delete"
                        phx-value-id={m.id}
                        data-confirm={"Remover #{m.full_name} do cadastro?"}
                        class="text-xs font-semibold text-red-700 hover:text-red-900 hover:underline cursor-pointer"
                      >
                        Remover
                      </button>
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>
        </div>

        <!-- ABA: CONTROLE DE PRESENÇA -->
        <div :if={@active_subtab == :presenca} class="space-y-6">
          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm flex flex-wrap items-end justify-between gap-4">
            <form
              id="meeting_date_form"
              phx-change="change_meeting_date"
              class="flex flex-wrap items-end gap-4"
            >
              <div>
                <label for="meeting_date" class="mb-1 block text-sm font-medium text-carmelo-dark">
                  Data do encontro
                </label>
                <input
                  type="date"
                  id="meeting_date"
                  name="meeting_date"
                  value={Date.to_iso8601(@meeting_date)}
                  class="rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
                />
              </div>
            </form>

            <div class="flex flex-wrap gap-2">
              <button
                type="button"
                phx-click="filter_group"
                phx-value-group="all"
                class={[
                  "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                  @filter_group == "all" && "bg-carmelo-dark text-white",
                  @filter_group != "all" &&
                    "bg-carmelo-light text-carmelo-dark hover:bg-carmelo-medium/15"
                ]}
              >
                Todos
              </button>
              <button
                :for={group <- @groups}
                type="button"
                phx-click="filter_group"
                phx-value-group={group}
                class={[
                  "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                  @filter_group == group && "bg-carmelo-dark text-white",
                  @filter_group != group &&
                    "bg-carmelo-light text-carmelo-dark hover:bg-carmelo-medium/15"
                ]}
              >
                {group}
              </button>
            </div>
          </div>

          <div class="overflow-hidden rounded-2xl border border-carmelo-medium/15 bg-white shadow-sm">
            <div class="overflow-x-auto">
              <table class="min-w-full divide-y divide-carmelo-medium/10 text-left text-sm">
                <thead class="bg-carmelo-light/70 text-xs font-semibold uppercase tracking-wider text-carmelo-dark">
                  <tr>
                    <th class="px-5 py-3.5">Membro</th>
                    <th class="px-5 py-3.5">Grupo de formação</th>
                    <th class="px-5 py-3.5 text-right">Presença em {format_date(@meeting_date)}</th>
                  </tr>
                </thead>
                <tbody class="divide-y divide-carmelo-medium/10">
                  <tr :if={@members == []}>
                    <td colspan="3" class="px-5 py-8 text-center text-[#2C221E]/60">
                      Nenhum membro encontrado. Cadastre os membros na primeira aba.
                    </td>
                  </tr>
                  <tr
                    :for={m <- @members}
                    id={"attendance-row-#{m.id}"}
                    class="hover:bg-carmelo-light/40 transition"
                  >
                    <td class="px-5 py-3.5 font-medium text-[#2C221E]">{m.full_name}</td>
                    <td class="px-5 py-3.5">
                      <span class="inline-flex items-center rounded-full bg-carmelo-light px-2.5 py-0.5 text-xs font-medium text-carmelo-dark">
                        {m.formation_group}
                      </span>
                    </td>
                    <td class="px-5 py-3.5 text-right whitespace-nowrap">
                      <% current = attendance_status(@attendances_map, m.id) %>
                      <div class="inline-flex gap-1.5">
                        <button
                          type="button"
                          phx-click="mark_attendance"
                          phx-value-member_id={m.id}
                          phx-value-status="present"
                          class={[
                            "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                            current == :present && "bg-emerald-700 text-white",
                            current != :present &&
                              "bg-carmelo-light text-carmelo-dark hover:bg-emerald-100"
                          ]}
                        >
                          Presente
                        </button>
                        <button
                          type="button"
                          phx-click="mark_attendance"
                          phx-value-member_id={m.id}
                          phx-value-status="absent"
                          class={[
                            "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                            current == :absent && "bg-red-700 text-white",
                            current != :absent &&
                              "bg-carmelo-light text-carmelo-dark hover:bg-red-100"
                          ]}
                        >
                          Falta
                        </button>
                        <button
                          type="button"
                          phx-click="mark_attendance"
                          phx-value-member_id={m.id}
                          phx-value-status="justified"
                          class={[
                            "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                            current == :justified && "bg-amber-700 text-white",
                            current != :justified &&
                              "bg-carmelo-light text-carmelo-dark hover:bg-amber-100"
                          ]}
                        >
                          Justificada
                        </button>
                      </div>
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>
        </div>
      </div>
    </Layouts.saas_shell>
    """
  end
end
