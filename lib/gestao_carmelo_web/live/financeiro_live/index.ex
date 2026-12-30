defmodule GestaoCarmeloWeb.FinanceiroLive.Index do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Finance
  alias GestaoCarmelo.Finance.Transaction

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope

    {:ok,
     socket
     |> assign(:page_title, "Financeiro")
     |> assign(:filter_type, :all)
     |> assign(:form, build_form())
     |> load_data(scope)}
  end

  @impl true
  def handle_event("filter", %{"type" => type}, socket) do
    filter_type =
      case type do
        "income" -> :income
        "expense" -> :expense
        _ -> :all
      end

    {:noreply,
     socket
     |> assign(:filter_type, filter_type)
     |> load_data(socket.assigns.current_scope)}
  end

  @impl true
  def handle_event("validate", %{"transaction" => params}, socket) do
    form =
      %Transaction{}
      |> Finance.change_transaction(normalize_amount(params))
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, :form, form)}
  end

  @impl true
  def handle_event("save", %{"transaction" => params}, socket) do
    scope = socket.assigns.current_scope

    case Finance.create_transaction(scope, normalize_amount(params)) do
      {:ok, _transaction} ->
        {:noreply,
         socket
         |> assign(:form, build_form())
         |> load_data(scope)
         |> put_flash(:info, "Lançamento registrado com sucesso.")}

      {:error, :unauthorized} ->
        {:noreply,
         put_flash(socket, :error, "Você não tem permissão para registrar lançamentos.")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    case Finance.delete_transaction(scope, id) do
      {:ok, _transaction} ->
        {:noreply,
         socket
         |> load_data(scope)
         |> put_flash(:info, "Lançamento removido.")}

      {:error, :not_found} ->
        {:noreply, put_flash(socket, :error, "Lançamento não encontrado.")}

      {:error, :unauthorized} ->
        {:noreply, put_flash(socket, :error, "Você não tem permissão para remover este item.")}
    end
  end

  defp load_data(socket, scope) do
    opts =
      case socket.assigns.filter_type do
        :all -> []
        type -> [type: type]
      end

    socket
    |> assign(:summary, Finance.summarize(scope))
    |> assign(:transactions, Finance.list_transactions(scope, opts))
  end

  defp build_form do
    %Transaction{occurred_on: Date.utc_today(), status: :paid, type: :income}
    |> Finance.change_transaction()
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

  defp type_label(:income), do: "Entrada"
  defp type_label(:expense), do: "Saída"

  defp status_label(:paid), do: "Pago"
  defp status_label(:pending), do: "Pendente"
  defp status_label(:cancelled), do: "Cancelado"

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.saas_shell
      flash={@flash}
      current_scope={@current_scope}
      active_tab={:financeiro}
      page_title={@page_title}
    >
      <div class="space-y-6">
        <div>
          <h1 class="text-2xl font-bold text-carmelo-dark">Financeiro</h1>
          <p class="mt-1 text-sm text-[#2C221E]/70">
            Controle de entradas, saídas e saldo da fraternidade.
          </p>
        </div>

        <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm">
            <span class="text-xs font-semibold uppercase tracking-wider text-[#2C221E]/60">
              Entradas (pagas)
            </span>
            <p class="mt-2 text-2xl font-bold text-emerald-700">
              {format_brl(@summary.income_cents)}
            </p>
          </div>
          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm">
            <span class="text-xs font-semibold uppercase tracking-wider text-[#2C221E]/60">
              Saídas (pagas)
            </span>
            <p class="mt-2 text-2xl font-bold text-red-700">
              {format_brl(@summary.expense_cents)}
            </p>
          </div>
          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm">
            <span class="text-xs font-semibold uppercase tracking-wider text-[#2C221E]/60">
              Saldo
            </span>
            <p class="mt-2 text-2xl font-bold text-carmelo-dark">
              {format_brl(@summary.balance_cents)}
            </p>
          </div>
        </div>

        <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-6 shadow-sm">
          <h2 class="text-base font-semibold text-carmelo-dark mb-4">Novo lançamento</h2>
          <.form
            for={@form}
            id="transaction_form"
            phx-change="validate"
            phx-submit="save"
            class="grid grid-cols-1 gap-4 md:grid-cols-3"
          >
            <div>
              <label for="transaction_type" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Tipo
              </label>
              <select
                id="transaction_type"
                name={@form[:type].name}
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              >
                <option value="income" selected={to_string(@form[:type].value) == "income"}>
                  Entrada
                </option>
                <option value="expense" selected={to_string(@form[:type].value) == "expense"}>
                  Saída
                </option>
              </select>
            </div>

            <div>
              <label
                for="transaction_category"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Categoria
              </label>
              <input
                type="text"
                id="transaction_category"
                name={@form[:category].name}
                value={@form[:category].value}
                placeholder="Ex.: Mensalidade, Eventos"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label
                for="transaction_amount_cents"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Valor (R$)
              </label>
              <input
                type="text"
                id="transaction_amount_cents"
                name={@form[:amount_cents].name}
                value={@form[:amount_cents].value}
                placeholder="Ex.: 50,00"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div class="md:col-span-2">
              <label
                for="transaction_description"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Descrição
              </label>
              <input
                type="text"
                id="transaction_description"
                name={@form[:description].name}
                value={@form[:description].value}
                placeholder="Ex.: Contribuição referente a dezembro"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label
                for="transaction_occurred_on"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Data
              </label>
              <input
                type="date"
                id="transaction_occurred_on"
                name={@form[:occurred_on].name}
                value={@form[:occurred_on].value}
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label for="transaction_status" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Status
              </label>
              <select
                id="transaction_status"
                name={@form[:status].name}
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              >
                <option value="paid" selected={to_string(@form[:status].value) == "paid"}>
                  Pago
                </option>
                <option value="pending" selected={to_string(@form[:status].value) == "pending"}>
                  Pendente
                </option>
                <option value="cancelled" selected={to_string(@form[:status].value) == "cancelled"}>
                  Cancelado
                </option>
              </select>
            </div>

            <div class="md:col-span-2 flex items-end justify-end">
              <button
                type="submit"
                phx-disable-with="Salvando..."
                class="inline-flex items-center justify-center rounded-lg bg-carmelo-dark px-5 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-carmelo-medium transition cursor-pointer"
              >
                Registrar lançamento
              </button>
            </div>
          </.form>
        </div>

        <div class="overflow-hidden rounded-2xl border border-carmelo-medium/15 bg-white shadow-sm">
          <div class="flex flex-wrap items-center justify-between gap-3 border-b border-carmelo-medium/10 px-5 py-4">
            <h2 class="text-base font-semibold text-carmelo-dark">Lançamentos</h2>
            <div class="flex gap-2">
              <button
                type="button"
                phx-click="filter"
                phx-value-type="all"
                class={[
                  "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                  @filter_type == :all && "bg-carmelo-dark text-white",
                  @filter_type != :all &&
                    "bg-carmelo-light text-carmelo-dark hover:bg-carmelo-medium/15"
                ]}
              >
                Todos
              </button>
              <button
                type="button"
                phx-click="filter"
                phx-value-type="income"
                class={[
                  "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                  @filter_type == :income && "bg-emerald-700 text-white",
                  @filter_type != :income &&
                    "bg-carmelo-light text-carmelo-dark hover:bg-carmelo-medium/15"
                ]}
              >
                Entradas
              </button>
              <button
                type="button"
                phx-click="filter"
                phx-value-type="expense"
                class={[
                  "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                  @filter_type == :expense && "bg-red-700 text-white",
                  @filter_type != :expense &&
                    "bg-carmelo-light text-carmelo-dark hover:bg-carmelo-medium/15"
                ]}
              >
                Saídas
              </button>
            </div>
          </div>

          <div class="overflow-x-auto">
            <table class="min-w-full divide-y divide-carmelo-medium/10 text-left text-sm">
              <thead class="bg-carmelo-light/70 text-xs font-semibold uppercase tracking-wider text-carmelo-dark">
                <tr>
                  <th class="px-5 py-3.5">Data</th>
                  <th class="px-5 py-3.5">Descrição</th>
                  <th class="px-5 py-3.5">Categoria</th>
                  <th class="px-5 py-3.5">Tipo</th>
                  <th class="px-5 py-3.5">Status</th>
                  <th class="px-5 py-3.5 text-right">Valor</th>
                  <th class="px-5 py-3.5 text-right">Ações</th>
                </tr>
              </thead>
              <tbody class="divide-y divide-carmelo-medium/10">
                <tr :if={@transactions == []}>
                  <td colspan="7" class="px-5 py-8 text-center text-[#2C221E]/60">
                    Nenhum lançamento encontrado.
                  </td>
                </tr>
                <tr
                  :for={t <- @transactions}
                  id={"transaction-#{t.id}"}
                  class="hover:bg-carmelo-light/40 transition"
                >
                  <td class="px-5 py-3.5 whitespace-nowrap">
                    {Calendar.strftime(t.occurred_on, "%d/%m/%Y")}
                  </td>
                  <td class="px-5 py-3.5 font-medium text-[#2C221E]">{t.description}</td>
                  <td class="px-5 py-3.5 text-[#2C221E]/80">{t.category}</td>
                  <td class="px-5 py-3.5">{type_label(t.type)}</td>
                  <td class="px-5 py-3.5">{status_label(t.status)}</td>
                  <td class={[
                    "px-5 py-3.5 text-right font-semibold whitespace-nowrap",
                    t.type == :income && "text-emerald-700",
                    t.type == :expense && "text-red-700"
                  ]}>
                    {if t.type == :expense, do: "- ", else: ""}{format_brl(t.amount_cents)}
                  </td>
                  <td class="px-5 py-3.5 text-right whitespace-nowrap">
                    <button
                      type="button"
                      phx-click="delete"
                      phx-value-id={t.id}
                      data-confirm="Deseja remover este lançamento?"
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
