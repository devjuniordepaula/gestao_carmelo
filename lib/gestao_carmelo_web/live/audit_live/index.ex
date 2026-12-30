defmodule GestaoCarmeloWeb.AuditLive.Index do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Audit

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope

    {:ok,
     socket
     |> assign(:page_title, "Auditoria")
     |> assign(:filter_resource, "all")
     |> load_logs(scope)}
  end

  @impl true
  def handle_event("filter", %{"resource" => resource}, socket) do
    {:noreply,
     socket
     |> assign(:filter_resource, resource)
     |> load_logs(socket.assigns.current_scope)}
  end

  defp load_logs(socket, scope) do
    logs = Audit.list_logs(scope, resource: socket.assigns.filter_resource)
    assign(socket, :logs, logs)
  end

  defp format_metadata(metadata) when metadata == %{} or is_nil(metadata), do: "—"

  defp format_metadata(metadata) do
    metadata
    |> Enum.map(fn {k, v} -> "#{k}: #{v}" end)
    |> Enum.join(" · ")
  end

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
      active_tab={:auditoria}
      page_title={@page_title}
    >
      <div class="space-y-6">
        <div>
          <h1 class="text-2xl font-bold text-carmelo-dark">Auditoria</h1>
          <p class="mt-1 text-sm text-[#2C221E]/70">
            Histórico de alterações e ações administrativas registradas na fraternidade.
          </p>
        </div>

        <div class="overflow-hidden rounded-2xl border border-carmelo-medium/15 bg-white shadow-sm">
          <div class="flex flex-wrap items-center justify-between gap-3 border-b border-carmelo-medium/10 px-5 py-4">
            <h2 class="text-base font-semibold text-carmelo-dark">Eventos recentes</h2>
            <div class="flex flex-wrap gap-2">
              <button
                :for={
                  {label, value} <- [
                    {"Todos", "all"},
                    {"Financeiro", "financial_transaction"},
                    {"Contribuições", "contribution"},
                    {"Usuários", "user"},
                    {"Configurações", "tenant"}
                  ]
                }
                type="button"
                phx-click="filter"
                phx-value-resource={value}
                class={[
                  "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
                  @filter_resource == value && "bg-carmelo-dark text-white",
                  @filter_resource != value &&
                    "bg-carmelo-light text-carmelo-dark hover:bg-carmelo-medium/15"
                ]}
              >
                {label}
              </button>
            </div>
          </div>

          <div class="overflow-x-auto">
            <table class="min-w-full divide-y divide-carmelo-medium/10 text-left text-sm">
              <thead class="bg-carmelo-light/70 text-xs font-semibold uppercase tracking-wider text-carmelo-dark">
                <tr>
                  <th class="px-5 py-3.5">Data/Hora</th>
                  <th class="px-5 py-3.5">Responsável</th>
                  <th class="px-5 py-3.5">Módulo</th>
                  <th class="px-5 py-3.5">Ação</th>
                  <th class="px-5 py-3.5">Detalhes</th>
                </tr>
              </thead>
              <tbody class="divide-y divide-carmelo-medium/10">
                <tr :if={@logs == []}>
                  <td colspan="5" class="px-5 py-8 text-center text-[#2C221E]/60">
                    Nenhum evento de auditoria registrado ainda.
                  </td>
                </tr>
                <tr
                  :for={log <- @logs}
                  id={"audit-log-#{log.id}"}
                  class="hover:bg-carmelo-light/40 transition"
                >
                  <td class="px-5 py-3.5 whitespace-nowrap text-xs text-[#2C221E]/80">
                    {Calendar.strftime(log.inserted_at, "%d/%m/%Y %H:%M")}
                  </td>
                  <td class="px-5 py-3.5 font-medium text-[#2C221E]">
                    {if log.actor, do: log.actor.full_name || log.actor.email, else: "Sistema"}
                  </td>
                  <td class="px-5 py-3.5 whitespace-nowrap">
                    {resource_label(log.resource)}
                  </td>
                  <td class="px-5 py-3.5 font-semibold text-carmelo-dark">
                    {log.action}
                  </td>
                  <td class="px-5 py-3.5 text-xs text-[#2C221E]/70">
                    {format_metadata(log.metadata)}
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
