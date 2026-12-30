defmodule GestaoCarmeloWeb.EstudosLive.Index do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Accounts.Scope
  alias GestaoCarmelo.Studies
  alias GestaoCarmelo.Studies.Material

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope
    can_manage = Scope.super_admin?(scope) || Scope.diretoria?(scope)

    {:ok,
     socket
     |> assign(:page_title, "Estudos")
     |> assign(:can_manage, can_manage)
     |> assign(:filter_category, "all")
     |> assign(:form, build_form())
     |> load_data(scope)}
  end

  @impl true
  def handle_event("filter", %{"category" => category}, socket) do
    {:noreply,
     socket
     |> assign(:filter_category, category)
     |> load_data(socket.assigns.current_scope)}
  end

  @impl true
  def handle_event("validate", %{"material" => params}, socket) do
    form =
      %Material{}
      |> Studies.change_material(params)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, :form, form)}
  end

  @impl true
  def handle_event("save", %{"material" => params}, socket) do
    scope = socket.assigns.current_scope

    case Studies.create_material(scope, params) do
      {:ok, _material} ->
        {:noreply,
         socket
         |> assign(:form, build_form())
         |> load_data(scope)
         |> put_flash(:info, "Material de estudo publicado com sucesso.")}

      {:error, :unauthorized} ->
        {:noreply, put_flash(socket, :error, "Você não tem permissão para publicar materiais.")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    case Studies.delete_material(scope, id) do
      {:ok, _} ->
        {:noreply,
         socket
         |> load_data(scope)
         |> put_flash(:info, "Material removido.")}

      {:error, :not_found} ->
        {:noreply, put_flash(socket, :error, "Material não encontrado.")}

      {:error, :unauthorized} ->
        {:noreply,
         put_flash(socket, :error, "Você não tem permissão para remover este material.")}
    end
  end

  defp load_data(socket, scope) do
    categories = Studies.list_categories(scope)
    materials = Studies.list_materials(scope, category: socket.assigns.filter_category)

    socket
    |> assign(:categories, categories)
    |> assign(:materials, materials)
  end

  defp build_form do
    %Material{published_on: Date.utc_today(), category: "Formação"}
    |> Studies.change_material()
    |> to_form()
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.saas_shell
      flash={@flash}
      current_scope={@current_scope}
      active_tab={:estudos}
      page_title={@page_title}
    >
      <div class="space-y-6">
        <div>
          <h1 class="text-2xl font-bold text-carmelo-dark">Estudos e Formação</h1>
          <p class="mt-1 text-sm text-[#2C221E]/70">
            Documentos, leituras, encontros e referências da fraternidade.
          </p>
        </div>

        <div
          :if={@can_manage}
          class="rounded-2xl border border-carmelo-medium/15 bg-white p-6 shadow-sm"
        >
          <h2 class="text-base font-semibold text-carmelo-dark mb-4">Publicar novo material</h2>
          <.form
            for={@form}
            id="study_material_form"
            phx-change="validate"
            phx-submit="save"
            class="grid grid-cols-1 gap-4 md:grid-cols-3"
          >
            <div class="md:col-span-2">
              <label for="material_title" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Título
              </label>
              <input
                type="text"
                id="material_title"
                name={@form[:title].name}
                value={@form[:title].value}
                placeholder="Ex.: Introdução ao Castelo Interior"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label for="material_category" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Categoria
              </label>
              <input
                type="text"
                id="material_category"
                name={@form[:category].name}
                value={@form[:category].value}
                placeholder="Ex.: Formação, Espiritualidade, Regra"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div class="md:col-span-2">
              <label
                for="material_resource_url"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Link do material (opcional)
              </label>
              <input
                type="url"
                id="material_resource_url"
                name={@form[:resource_url].name}
                value={@form[:resource_url].value}
                placeholder="https://..."
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div>
              <label
                for="material_published_on"
                class="mb-1 block text-sm font-medium text-carmelo-dark"
              >
                Data
              </label>
              <input
                type="date"
                id="material_published_on"
                name={@form[:published_on].name}
                value={@form[:published_on].value}
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
            </div>

            <div class="md:col-span-3">
              <label for="material_summary" class="mb-1 block text-sm font-medium text-carmelo-dark">
                Resumo / Orientação de leitura (opcional)
              </label>
              <textarea
                id="material_summary"
                name={@form[:summary].name}
                rows="2"
                placeholder="Breve descrição do conteúdo ou orientação para o encontro..."
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2 text-sm text-[#2C221E] placeholder:text-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              >{@form[:summary].value}</textarea>
            </div>

            <div class="md:col-span-3 flex justify-end">
              <button
                type="submit"
                phx-disable-with="Publicando..."
                class="inline-flex items-center justify-center rounded-lg bg-carmelo-dark px-5 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-carmelo-medium transition cursor-pointer"
              >
                Publicar material
              </button>
            </div>
          </.form>
        </div>

        <div class="flex flex-wrap items-center gap-2">
          <button
            type="button"
            phx-click="filter"
            phx-value-category="all"
            class={[
              "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
              @filter_category == "all" && "bg-carmelo-dark text-white",
              @filter_category != "all" &&
                "bg-white border border-carmelo-medium/20 text-carmelo-dark hover:bg-carmelo-light"
            ]}
          >
            Todos
          </button>
          <button
            :for={cat <- @categories}
            type="button"
            phx-click="filter"
            phx-value-category={cat}
            class={[
              "rounded-lg px-3 py-1.5 text-xs font-semibold transition cursor-pointer",
              @filter_category == cat && "bg-carmelo-dark text-white",
              @filter_category != cat &&
                "bg-white border border-carmelo-medium/20 text-carmelo-dark hover:bg-carmelo-light"
            ]}
          >
            {cat}
          </button>
        </div>

        <div
          :if={@materials == []}
          class="rounded-2xl border border-carmelo-medium/15 bg-white p-10 text-center shadow-sm"
        >
          <p class="text-sm text-[#2C221E]/60">
            Nenhum material de estudo disponível ainda.
          </p>
        </div>

        <div :if={@materials != []} class="grid grid-cols-1 gap-4 md:grid-cols-2">
          <article
            :for={m <- @materials}
            id={"study-material-#{m.id}"}
            class="rounded-2xl border border-carmelo-medium/15 bg-white p-5 shadow-sm flex flex-col justify-between gap-4"
          >
            <div class="space-y-2">
              <div class="flex items-center justify-between gap-2">
                <span class="inline-flex items-center rounded-full bg-carmelo-light px-2.5 py-0.5 text-xs font-medium text-carmelo-dark">
                  {m.category}
                </span>
                <span class="text-xs text-[#2C221E]/50">
                  {Calendar.strftime(m.published_on, "%d/%m/%Y")}
                </span>
              </div>
              <h3 class="text-base font-bold text-carmelo-dark">{m.title}</h3>
              <p :if={m.summary} class="text-sm text-[#2C221E]/80 whitespace-pre-line">
                {m.summary}
              </p>
            </div>

            <div class="flex items-center justify-between gap-3 border-t border-carmelo-medium/10 pt-3">
              <%= if m.resource_url do %>
                <a
                  href={m.resource_url}
                  target="_blank"
                  rel="noopener noreferrer"
                  class="inline-flex items-center gap-1.5 text-xs font-semibold text-carmelo-dark hover:text-carmelo-medium hover:underline"
                >
                  <.icon name="hero-arrow-top-right-on-square" class="size-4" /> Abrir material
                </a>
              <% else %>
                <span class="text-xs text-[#2C221E]/40">Sem link externo</span>
              <% end %>

              <button
                :if={@can_manage}
                type="button"
                phx-click="delete"
                phx-value-id={m.id}
                data-confirm="Deseja remover este material?"
                class="text-xs font-semibold text-red-700 hover:text-red-900 hover:underline cursor-pointer"
              >
                Remover
              </button>
            </div>
          </article>
        </div>
      </div>
    </Layouts.saas_shell>
    """
  end
end
