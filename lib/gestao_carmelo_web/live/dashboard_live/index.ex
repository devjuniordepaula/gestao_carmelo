defmodule GestaoCarmeloWeb.DashboardLive.Index do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.{Accounts, Audit, Contributions, Finance}

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope

    members_count =
      scope
      |> Accounts.list_users_for_scope()
      |> length()

    {:ok,
     socket
     |> assign(:page_title, "Painel")
     |> assign(:members_count, members_count)
     |> assign(:finance, Finance.summarize(scope))
     |> assign(:contributions, Contributions.summarize(scope))
     |> assign(:recent_logs, Audit.list_logs(scope, limit: 5))}
  end

  defp format_brl(cents) when is_integer(cents) do
    sign = if cents < 0, do: "-", else: ""
    abs_cents = abs(cents)
    reais = div(abs_cents, 100)
    centavos = abs_cents |> rem(100) |> Integer.to_string() |> String.pad_leading(2, "0")
    "#{sign}R$ #{reais},#{centavos}"
  end

  defp format_brl(_), do: "R$ 0,00"

  defp resource_label("tenant"), do: "Configurações"
  defp resource_label("user"), do: "Usuários"
  defp resource_label("financial_transaction"), do: "Financeiro"
  defp resource_label("contribution"), do: "Contribuições"
  defp resource_label(other), do: other

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.saas_shell
      flash={@flash}
      current_scope={@current_scope}
      active_tab={:dashboard}
      page_title={@page_title}
    >
      <div class="space-y-6">
        <div class="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h1 class="text-2xl font-bold text-carmelo-dark">Painel da Diretoria</h1>
            <p class="mt-1 text-sm text-[#2C221E]/70">
              {if @current_scope.tenant,
                do: @current_scope.tenant.display_name,
                else: "Visão geral da fraternidade"}
            </p>
          </div>
          <div class="flex flex-wrap gap-2">
            <.link
              navigate={~p"/financeiro"}
              class="inline-flex items-center gap-2 rounded-lg bg-carmelo-dark px-4 py-2 text-xs font-semibold text-white shadow-sm hover:bg-carmelo-medium transition"
            >
              Financeiro
            </.link>
            <.link
              navigate={~p"/contribuicoes"}
              class="inline-flex items-center gap-2 rounded-lg border border-carmelo-medium/25 bg-white px-4 py-2 text-xs font-semibold text-carmelo-dark hover:bg-carmelo-light transition"
            >
              Contribuições
            </.link>
            <.link
              navigate={~p"/usuarios"}
              class="inline-flex items-center gap-2 rounded-lg border border-carmelo-medium/25 bg-white px-4 py-2 text-xs font-semibold text-carmelo-dark hover:bg-carmelo-light transition"
            >
              Usuários
            </.link>
            <.link
              navigate={~p"/auditoria"}
              class="inline-flex items-center gap-2 rounded-lg border border-carmelo-medium/25 bg-white px-4 py-2 text-xs font-semibold text-carmelo-dark hover:bg-carmelo-light transition"
            >
              Auditoria
            </.link>
            <.link
              navigate={~p"/configuracoes"}
              class="inline-flex items-center gap-2 rounded-lg border border-carmelo-medium/25 bg-white px-4 py-2 text-xs font-semibold text-carmelo-dark hover:bg-carmelo-light transition"
            >
              Configurações
            </.link>
          </div>
        </div>

        <div class="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm">
            <span class="text-xs font-semibold uppercase tracking-wider text-[#2C221E]/60">
              Membros
            </span>
            <p class="mt-2 text-2xl font-bold text-carmelo-dark">{@members_count}</p>
          </div>

          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm">
            <span class="text-xs font-semibold uppercase tracking-wider text-[#2C221E]/60">
              Saldo em caixa
            </span>
            <p class="mt-2 text-2xl font-bold text-carmelo-dark">
              {format_brl(@finance.balance_cents)}
            </p>
          </div>

          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm">
            <span class="text-xs font-semibold uppercase tracking-wider text-[#2C221E]/60">
              Contribuições em aberto
            </span>
            <p class="mt-2 text-2xl font-bold text-amber-700">
              {format_brl(@contributions.pending_cents)}
            </p>
          </div>

          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm">
            <span class="text-xs font-semibold uppercase tracking-wider text-[#2C221E]/60">
              Contribuições recebidas
            </span>
            <p class="mt-2 text-2xl font-bold text-emerald-700">
              {format_brl(@contributions.paid_cents)}
            </p>
          </div>
        </div>

        <div class="grid grid-cols-1 gap-4 lg:grid-cols-2">
          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-6 shadow-sm space-y-4">
            <h2 class="text-base font-semibold text-carmelo-dark">Resumo financeiro (pago)</h2>
            <div class="space-y-2 text-sm">
              <div class="flex items-center justify-between">
                <span class="text-[#2C221E]/70">Entradas</span>
                <span class="font-semibold text-emerald-700">
                  {format_brl(@finance.income_cents)}
                </span>
              </div>
              <div class="flex items-center justify-between">
                <span class="text-[#2C221E]/70">Saídas</span>
                <span class="font-semibold text-red-700">
                  {format_brl(@finance.expense_cents)}
                </span>
              </div>
              <div class="flex items-center justify-between border-t border-carmelo-medium/10 pt-2">
                <span class="font-medium text-carmelo-dark">Saldo</span>
                <span class="font-bold text-carmelo-dark">
                  {format_brl(@finance.balance_cents)}
                </span>
              </div>
            </div>
          </div>

          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-6 shadow-sm space-y-4">
            <div class="flex items-center justify-between">
              <h2 class="text-base font-semibold text-carmelo-dark">Atividades recentes</h2>
              <.link
                navigate={~p"/auditoria"}
                class="text-xs font-semibold text-carmelo-dark hover:underline"
              >
                Ver tudo
              </.link>
            </div>
            <p :if={@recent_logs == []} class="text-sm text-[#2C221E]/60">
              Nenhum evento registrado ainda.
            </p>
            <ul :if={@recent_logs != []} class="divide-y divide-carmelo-medium/10 text-sm">
              <li :for={log <- @recent_logs} class="py-2.5 flex items-center justify-between gap-2">
                <div class="min-w-0">
                  <p class="font-medium text-carmelo-dark truncate">{log.action}</p>
                  <p class="text-xs text-[#2C221E]/60 truncate">
                    {resource_label(log.resource)} · {if log.actor,
                      do: log.actor.full_name || log.actor.email,
                      else: "Sistema"}
                  </p>
                </div>
                <span class="text-xs text-[#2C221E]/60 whitespace-nowrap">
                  {Calendar.strftime(log.inserted_at, "%d/%m %H:%M")}
                </span>
              </li>
            </ul>
          </div>
        </div>
      </div>
    </Layouts.saas_shell>
    """
  end
end
