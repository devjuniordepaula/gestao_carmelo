defmodule GestaoCarmeloWeb.StoreLive.Catalog do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Store

  @impl true
  def mount(%{"slug" => slug}, _session, socket) do
    case Store.list_public_catalog_by_slug(slug) do
      {:ok, tenant, products} ->
        {:ok,
         socket
         |> assign(:page_title, "Lojinha · #{tenant.display_name}")
         |> assign(:tenant, tenant)
         |> assign(:products, products)
         |> assign(:unavailable, false)}

      {:error, _reason} ->
        {:ok,
         socket
         |> assign(:page_title, "Lojinha indisponível")
         |> assign(:tenant, nil)
         |> assign(:products, [])
         |> assign(:unavailable, true)}
    end
  end

  defp format_brl(cents) when is_integer(cents) do
    reais = div(cents, 100)
    centavos = cents |> rem(100) |> Integer.to_string() |> String.pad_leading(2, "0")
    "R$ #{reais},#{centavos}"
  end

  defp format_brl(_), do: "R$ 0,00"

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-carmelo-light text-[#2C221E]">
      <header class="bg-carmelo-dark text-white shadow-sm">
        <div class="mx-auto flex max-w-6xl items-center justify-between px-4 py-5 sm:px-6 lg:px-8">
          <div>
            <p class="text-xs font-semibold uppercase tracking-wider text-carmelo-gold">
              Lojinha
            </p>
            <h1 class="text-xl font-bold">
              {if @tenant, do: @tenant.display_name, else: "Gestão Carmelo"}
            </h1>
          </div>
          <.link
            navigate={~p"/users/log-in"}
            class="rounded-lg border border-white/20 px-3.5 py-2 text-xs font-semibold text-white hover:bg-white/10 transition"
          >
            Área restrita
          </.link>
        </div>
      </header>

      <main class="mx-auto max-w-6xl px-4 py-8 sm:px-6 lg:px-8">
        <div
          :if={@unavailable}
          class="rounded-2xl border border-carmelo-medium/15 bg-white p-10 text-center shadow-sm"
        >
          <p class="text-base font-semibold text-carmelo-dark">Lojinha indisponível</p>
          <p class="mt-1 text-sm text-[#2C221E]/60">
            Esta fraternidade não possui a lojinha ativa no momento.
          </p>
        </div>

        <div
          :if={!@unavailable && @products == []}
          class="rounded-2xl border border-carmelo-medium/15 bg-white p-10 text-center shadow-sm"
        >
          <p class="text-sm text-[#2C221E]/60">
            Nenhum produto disponível no catálogo ainda.
          </p>
        </div>

        <div
          :if={!@unavailable && @products != []}
          class="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3"
        >
          <article
            :for={p <- @products}
            class="overflow-hidden rounded-2xl border border-carmelo-medium/15 bg-white shadow-sm flex flex-col"
          >
            <div class="h-44 w-full bg-carmelo-light flex items-center justify-center overflow-hidden">
              <%= if p.image_url do %>
                <img src={p.image_url} alt={p.name} class="h-full w-full object-cover" />
              <% else %>
                <.icon name="hero-shopping-bag" class="size-10 text-carmelo-medium/40" />
              <% end %>
            </div>

            <div class="flex flex-1 flex-col justify-between p-5 gap-4">
              <div class="space-y-1.5">
                <span class="inline-flex items-center rounded-full bg-carmelo-light px-2.5 py-0.5 text-xs font-medium text-carmelo-dark">
                  {p.category}
                </span>
                <h2 class="text-base font-bold text-carmelo-dark pt-1">{p.name}</h2>
                <p :if={p.description} class="text-sm text-[#2C221E]/75">{p.description}</p>
              </div>

              <div class="flex items-center justify-between border-t border-carmelo-medium/10 pt-3">
                <span class="text-lg font-bold text-carmelo-dark">{format_brl(p.price_cents)}</span>
                <span class={[
                  "text-xs font-medium",
                  if(p.stock_quantity > 0, do: "text-emerald-700", else: "text-red-700")
                ]}>
                  {if p.stock_quantity > 0, do: "#{p.stock_quantity} em estoque", else: "Esgotado"}
                </span>
              </div>
            </div>
          </article>
        </div>
      </main>
    </div>
    """
  end
end
