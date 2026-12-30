defmodule GestaoCarmeloWeb.ContributionLive.Index do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Accounts
  alias GestaoCarmelo.Contributions
  alias GestaoCarmelo.Contributions.Contribution

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope
    members = Accounts.list_users_for_scope(scope)

    {:ok,
     socket
     |> assign(:page_title, "Contribuições")
     |> assign(:filter_status, :all)
     |> assign(:members, members)
     |> assign(:member_options, Enum.map(members, &{&1.full_name || &1.email, &1.id}))
     |> assign(:form, build_form())
     |> load_data(scope)}
  end

  @impl true
  def handle_event("filter", %{"status" => status}, socket) do
    filter_status =
      case status do
        "pending" -> :pending
        "paid" -> :paid
        "waived" -> :waived
        _ -> :all
      end

    {:noreply,
     socket
     |> assign(:filter_status, filter_status)
     |> load_data(socket.assigns.current_scope)}
  end

  @impl true
  def handle_event("validate", %{"contribution" => params}, socket) do
    form =
      %Contribution{}
      |> Contributions.change_contribution(normalize_amount(params))
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, :form, form)}
  end

  @impl true
  def handle_event("save", %{"contribution" => params}, socket) do
    scope = socket.assigns.current_scope

    case Contributions.create_contribution(scope, normalize_amount(params)) do
      {:ok, _contribution} ->
        {:noreply,
         socket
         |> assign(:form, build_form())
         |> load_data(scope)
         |> put_flash(:info, "Contribuição cadastrada com sucesso.")}

      {:error, :invalid_user} ->
        {:noreply, put_flash(socket, :error, "Selecione um membro válido da fraternidade.")}

      {:error, :unauthorized} ->
        {:noreply, put_flash(socket, :error, "Você não tem permissão para esta ação.")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def handle_event("mark_paid", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    case Contributions.mark_as_paid(scope, id) do
      {:ok, _contribution} ->
        {:noreply,
         socket
         |> load_data(scope)
         |> put_flash(:info, "Contribuição marcada como paga e lançada no Financeiro.")}

      {:error, :already_settled} ->
        {:noreply, put_flash(socket, :error, "Esta contribuição já foi quitada ou dispensada.")}

      {:error, :not_found} ->
        {:noreply, put_flash(socket, :error, "Contribuição não encontrada.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Não foi possível confirmar o pagamento.")}
    end
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    case Contributions.delete_contribution(scope, id) do
      {:ok, _} ->
        {:noreply,
         socket
         |> load_data(scope)
         |> put_flash(:info, "Contribuição removida.")}

      {:error, :not_found} ->
        {:noreply, put_flash(socket, :error, "Contribuição não encontrada.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Você não tem permissão para remover este item.")}
    end
  end

  defp load_data(socket, scope) do
    opts =
      case socket.assigns.filter_status do
        :all -> []
        status -> [status: status]
      end

    socket
    |> assign(:summary, Contributions.summarize(scope))
    |> assign(:contributions, Contributions.list_contributions(scope, opts))
  end

  defp build_form do
    today = Date.utc_today()

    %Contribution{
      reference_month: Date.beginning_of_month(today),
      due_date: today,
      status: :pending
    }
    |> Contributions.change_contribution()
    |> to_form()
  end

  defp normalize_amount(%{"amount_cents" => raw} = params) when is_binary(raw) do
    cleaned =
      raw
      |> String.trim()
      |> String.replace(".", "")
      |> String.replace(",", ".")

    cents =
      case Float.parse(cleaned) do
        {value, ""} -> round(value * 100)
        _ -> raw
      end

    Map.put(params, "amount_cents", cents)
  end

  defp normalize_amount(params), do: params

  defp format_brl(cents) when is_integer(cents) do
    sign = if cents < 0, do: "-", else: ""
    abs_cents = abs(cents)
    reais = div(abs_cents, 100)
    centavos = abs_cents |> rem(100) |> Integer.to_string() |> String.pad_leading(2, "0")
    "#{sign}R$ #{reais},#{centavos}"
  end

  defp format_brl(_), do: "R$ 0,00"

  defp status_label(:pending), do: "Pendente"
  defp status_label(:paid), do: "Pago"
  defp status_label(:waived), do: "Dispensado"

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.saas_shell
      flash={@flash}
      current_scope={@current_scope}
      active_tab={:contribuicoes}
      page_title={@page_title}
    >
      <div class="space-y-6">
        <div>
          <h1 class="text-2xl font-bold text-carmelo-dark">Contribuições</h1>
          <p class="mt-1 text-sm text-[#2C221E]/70">
            Acompanhe as mensalidades dos membros. Ao confirmar pagamento, a entrada é registrada automaticamente no Financeiro.
          </p>
        </div>

        <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm">
            <span class="text-xs font-semibold uppercase tracking-wider text-[#2C221E]/60">
              Em aberto
            </span>
            <p class="mt-2 text-2xl font-bold text-amber-700">
              {format_brl(@summary.pending_cents)}
            </p>
          </div>
          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm">
            <span class="text-xs font-semibold uppercase tracking-wider text-[#2C221E]/60">
              Recebido
            </span>
            <p class="mt-2 text-2xl font-bold text-emerald-700">
              {format_brl(@summary.paid_cents)}
            </p>
          </div>
          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm">
            <span class="text-xs font-semibold uppercase tracking-wider text-[#2C221E]/60">
              Dispensado
            </span>
            <p class="mt-2 text-2xl font-bold text-[#2C221E]/70">
              {format_brl(@summary.waived_cents)}
            </p>
          </div>
        </div>

        <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-6 shadow-sm">
          <h2 class="text-base font-semibold text-carmelo-dark mb-4">Nova contribuição</h2>
          <.form
            for={@form}
            id="contribution_form"
            phx-change="validate"
            phx-submit="save"
            class="grid grid-cols-1 gap-4 md:grid-cols-3"
          >
            <div>
              <label
                for="contribution_user_id"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Membro
              </label>
              <select
                id="contribution_user_id"
                name={@form[:user_id].name}
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              >
                <option value="">Selecione o membro</option>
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
                for="contribution_reference_month"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Mês de referência
              </label>
              <input
                type="date"
                id="contribution_reference_month"
                name={@form[:reference_month].name}
                value={@form[:reference_month].value}
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label
                for="contribution_due_date"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Vencimento
              </label>
              <input
                type="date"
                id="contribution_due_date"
                name={@form[:due_date].name}
                value={@form[:due_date].value}
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label
                for="contribution_amount_cents"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Valor (R$)
              </label>
              <input
                type="text"
                id="contribution_amount_cents"
                name={@form[:amount_cents].name}
                value={@form[:amount_cents].value}
                placeholder="Ex.: 50,00"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label
                for="contribution_status"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Status inicial
              </label>
              <select
                id="contribution_status"
                name={@form[:status].name}
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              >
                <option value="pending" selected={to_string(@form[:status].value) == "pending"}>
                  Pendente
                </option>
                <option value="waived" selected={to_string(@form[:status].value) == "waived"}>
                  Dispensado
                </option>
              </select>
            </div>

            <div>
              <label for="contribution_notes" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Observação
              </label>
              <input
                type="text"
                id="contribution_notes"
                name={@form[:notes].name}
                value={@form[:notes].value}
                placeholder="Opcional"
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div class="md:col-span-3 flex justify-end">
              <button
                type="submit"
                phx-disable-with="Salvando..."
                class="inline-flex items-center justify-center rounded-lg bg-carmelo-dark px-5 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-carmelo-medium transition cursor-pointer"
              >
                Cadastrar contribuição
              </button>
            </div>
          </.form>
        </div>

        <div class="overflow-hidden rounded-2xl border border-carmelo-medium/15 bg-white shadow-sm">
          <div class="flex flex-wrap items-center justify-between gap-3 border-b border-carmelo-medium/10 px-5 py-4">
            <h2 class="text-base font-semibold text-carmelo-dark">Lançamentos de contribuição</h2>
            <div class="flex gap-2">
              <button
                type="button"
                phx-click="filter"
                phx-value-status="all"
                class={[
                  "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                  @filter_status == :all && "bg-carmelo-dark text-white",
                  @filter_status != :all &&
                    "bg-carmelo-light text-carmelo-dark hover:bg-carmelo-medium/15"
                ]}
              >
                Todos
              </button>
              <button
                type="button"
                phx-click="filter"
                phx-value-status="pending"
                class={[
                  "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                  @filter_status == :pending && "bg-amber-700 text-white",
                  @filter_status != :pending &&
                    "bg-carmelo-light text-carmelo-dark hover:bg-carmelo-medium/15"
                ]}
              >
                Pendentes
              </button>
              <button
                type="button"
                phx-click="filter"
                phx-value-status="paid"
                class={[
                  "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                  @filter_status == :paid && "bg-emerald-700 text-white",
                  @filter_status != :paid &&
                    "bg-carmelo-light text-carmelo-dark hover:bg-carmelo-medium/15"
                ]}
              >
                Pagos
              </button>
            </div>
          </div>

          <div class="overflow-x-auto">
            <table class="min-w-full divide-y divide-carmelo-medium/10 text-left text-sm">
              <thead class="bg-carmelo-light/70 text-xs font-semibold uppercase tracking-wider text-carmelo-dark">
                <tr>
                  <th class="px-5 py-3.5">Membro</th>
                  <th class="px-5 py-3.5">Referência</th>
                  <th class="px-5 py-3.5">Vencimento</th>
                  <th class="px-5 py-3.5">Status</th>
                  <th class="px-5 py-3.5 text-right">Valor</th>
                  <th class="px-5 py-3.5 text-right">Ações</th>
                </tr>
              </thead>
              <tbody class="divide-y divide-carmelo-medium/10">
                <tr :if={@contributions == []}>
                  <td colspan="6" class="px-5 py-8 text-center text-[#2C221E]/60">
                    Nenhuma contribuição encontrada.
                  </td>
                </tr>
                <tr
                  :for={c <- @contributions}
                  id={"contribution-#{c.id}"}
                  class="hover:bg-carmelo-light/40 transition"
                >
                  <td class="px-5 py-3.5 font-medium text-[#2C221E]">
                    {c.user.full_name || c.user.email}
                  </td>
                  <td class="px-5 py-3.5 whitespace-nowrap">
                    {Calendar.strftime(c.reference_month, "%m/%Y")}
                  </td>
                  <td class="px-5 py-3.5 whitespace-nowrap">
                    {Calendar.strftime(c.due_date, "%d/%m/%Y")}
                  </td>
                  <td class="px-5 py-3.5">{status_label(c.status)}</td>
                  <td class="px-5 py-3.5 text-right font-semibold whitespace-nowrap">
                    {format_brl(c.amount_cents)}
                  </td>
                  <td class="px-5 py-3.5 text-right space-x-3 whitespace-nowrap">
                    <button
                      :if={c.status == :pending}
                      type="button"
                      phx-click="mark_paid"
                      phx-value-id={c.id}
                      class="text-xs font-semibold text-emerald-700 hover:text-emerald-900 hover:underline cursor-pointer"
                    >
                      Confirmar pago
                    </button>
                    <button
                      type="button"
                      phx-click="delete"
                      phx-value-id={c.id}
                      data-confirm="Deseja remover esta contribuição?"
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
    </Layouts.saas_shell>
    """
  end
end
