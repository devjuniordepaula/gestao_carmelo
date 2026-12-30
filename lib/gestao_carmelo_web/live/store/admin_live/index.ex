defmodule GestaoCarmeloWeb.Store.AdminLive.Index do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Store
  alias GestaoCarmelo.Store.Product

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope

    {:ok,
     socket
     |> assign(:page_title, "Lojinha · Gestão")
     |> assign(:form, build_form())
     |> assign(:products, Store.list_products(scope))}
  end

  @impl true
  def handle_event("validate", %{"product" => params}, socket) do
    form =
      %Product{}
      |> Store.change_product(normalize_price(params))
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, :form, form)}
  end

  @impl true
  def handle_event("save", %{"product" => params}, socket) do
    scope = socket.assigns.current_scope

    case Store.create_product(scope, normalize_price(params)) do
      {:ok, _product} ->
        {:noreply,
         socket
         |> assign(:form, build_form())
         |> assign(:products, Store.list_products(scope))
         |> put_flash(:info, "Produto cadastrado na lojinha.")}

      {:error, :unauthorized} ->
        {:noreply, put_flash(socket, :error, "Você não tem permissão para gerenciar a lojinha.")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def handle_event("toggle_active", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    case Store.toggle_product_active(scope, id) do
      {:ok, product} ->
        label = if product.active, do: "ativado", else: "pausado"

        {:noreply,
         socket
         |> assign(:products, Store.list_products(scope))
         |> put_flash(:info, "Produto #{label}.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Não foi possível atualizar o produto.")}
    end
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    case Store.delete_product(scope, id) do
      {:ok, _} ->
        {:noreply,
         socket
         |> assign(:products, Store.list_products(scope))
         |> put_flash(:info, "Produto removido.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Não foi possível remover o produto.")}
    end
  end

  defp build_form do
    %Product{category: "Geral", stock_quantity: 0, active: true}
    |> Store.change_product()
    |> to_form()
  end

  defp normalize_price(%{"price_cents" => raw} = params) when is_binary(raw) do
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

    Map.put(params, "price_cents", cents)
  end

  defp normalize_price(params), do: params

  defp format_brl(cents) when is_integer(cents) do
    reais = div(cents, 100)
    centavos = cents |> rem(100) |> Integer.to_string() |> String.pad_leading(2, "0")
    "R$ #{reais},#{centavos}"
  end

  defp format_brl(_), do: "R$ 0,00"

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.saas_shell
      flash={@flash}
      current_scope={@current_scope}
      active_tab={:loja}
      page_title={@page_title}
    >
      <div class="space-y-6">
        <div class="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h1 class="text-2xl font-bold text-carmelo-dark">Lojinha da Fraternidade</h1>
            <p class="mt-1 text-sm text-[#2C221E]/70">
              Gerencie os produtos, preços e estoque exibidos no catálogo público.
            </p>
          </div>
          <.link
            :if={@current_scope.tenant}
            navigate={~p"/#{@current_scope.tenant.slug}/loja"}
            target="_blank"
            class="inline-flex items-center justify-center gap-2 rounded-lg border border-carmelo-medium/25 bg-white px-4 py-2.5 text-sm font-semibold text-carmelo-dark hover:bg-carmelo-light transition"
          >
            <.icon name="hero-arrow-top-right-on-square" class="size-4" /> Ver catálogo público
          </.link>
        </div>

        <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-6 shadow-sm">
          <h2 class="text-base font-semibold text-carmelo-dark mb-4">Novo produto</h2>
          <.form
            for={@form}
            id="product_form"
            phx-change="validate"
            phx-submit="save"
            class="grid grid-cols-1 gap-4 md:grid-cols-3"
          >
            <div class="md:col-span-2">
              <label for="product_name" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Nome do produto
              </label>
              <input
                type="text"
                id="product_name"
                name={@form[:name].name}
                value={@form[:name].value}
                placeholder="Ex.: Escapulário de Nossa Senhora do Carmo"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label for="product_category" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Categoria
              </label>
              <input
                type="text"
                id="product_category"
                name={@form[:category].name}
                value={@form[:category].value}
                placeholder="Ex.: Artigos, Livros, Camisas"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label
                for="product_price_cents"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Preço (R$)
              </label>
              <input
                type="text"
                id="product_price_cents"
                name={@form[:price_cents].name}
                value={@form[:price_cents].value}
                placeholder="Ex.: 25,00"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label
                for="product_stock_quantity"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Estoque
              </label>
              <input
                type="number"
                min="0"
                id="product_stock_quantity"
                name={@form[:stock_quantity].name}
                value={@form[:stock_quantity].value}
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label for="product_image_url" class="mb-1 block text-sm font-medium text-carmelo-dark">
                URL da imagem (opcional)
              </label>
              <input
                type="url"
                id="product_image_url"
                name={@form[:image_url].name}
                value={@form[:image_url].value}
                placeholder="https://..."
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div class="md:col-span-2">
              <label
                for="product_description"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Descrição (opcional)
              </label>
              <input
                type="text"
                id="product_description"
                name={@form[:description].name}
                value={@form[:description].value}
                placeholder="Detalhes breves do produto"
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div class="flex items-end justify-end">
              <button
                type="submit"
                phx-disable-with="Salvando..."
                class="inline-flex w-full md:w-auto items-center justify-center rounded-lg bg-carmelo-dark px-5 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-carmelo-medium transition cursor-pointer"
              >
                Cadastrar produto
              </button>
            </div>
          </.form>
        </div>

        <div class="overflow-hidden rounded-2xl border border-carmelo-medium/15 bg-white shadow-sm">
          <div class="overflow-x-auto">
            <table class="min-w-full divide-y divide-carmelo-medium/10 text-left text-sm">
              <thead class="bg-carmelo-light/70 text-xs font-semibold uppercase tracking-wider text-carmelo-dark">
                <tr>
                  <th class="px-5 py-3.5">Produto</th>
                  <th class="px-5 py-3.5">Categoria</th>
                  <th class="px-5 py-3.5">Estoque</th>
                  <th class="px-5 py-3.5">Status</th>
                  <th class="px-5 py-3.5 text-right">Preço</th>
                  <th class="px-5 py-3.5 text-right">Ações</th>
                </tr>
              </thead>
              <tbody class="divide-y divide-carmelo-medium/10">
                <tr :if={@products == []}>
                  <td colspan="6" class="px-5 py-8 text-center text-[#2C221E]/60">
                    Nenhum produto cadastrado ainda.
                  </td>
                </tr>
                <tr
                  :for={p <- @products}
                  id={"product-#{p.id}"}
                  class="hover:bg-carmelo-light/40 transition"
                >
                  <td class="px-5 py-3.5">
                    <p class="font-medium text-[#2C221E]">{p.name}</p>
                    <p :if={p.description} class="text-xs text-[#2C221E]/60">{p.description}</p>
                  </td>
                  <td class="px-5 py-3.5">{p.category}</td>
                  <td class="px-5 py-3.5">{p.stock_quantity} un.</td>
                  <td class="px-5 py-3.5">
                    <span class={[
                      "inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium",
                      if(p.active,
                        do: "bg-emerald-50 text-emerald-700",
                        else: "bg-gray-100 text-gray-600"
                      )
                    ]}>
                      {if p.active, do: "Ativo", else: "Pausado"}
                    </span>
                  </td>
                  <td class="px-5 py-3.5 text-right font-semibold whitespace-nowrap">
                    {format_brl(p.price_cents)}
                  </td>
                  <td class="px-5 py-3.5 text-right space-x-3 whitespace-nowrap">
                    <button
                      type="button"
                      phx-click="toggle_active"
                      phx-value-id={p.id}
                      class="text-xs font-semibold text-carmelo-dark hover:underline cursor-pointer"
                    >
                      {if p.active, do: "Pausar", else: "Ativar"}
                    </button>
                    <button
                      type="button"
                      phx-click="delete"
                      phx-value-id={p.id}
                      data-confirm={"Remover #{p.name}?"}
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
