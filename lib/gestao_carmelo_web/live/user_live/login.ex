defmodule GestaoCarmeloWeb.UserLive.Login do
  use GestaoCarmeloWeb, :live_view

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.flash_group flash={@flash} />

    <div class="grid h-dvh w-full grid-cols-1 lg:grid-cols-2 overflow-hidden bg-carmelo-light text-[#2C221E]">
      <!-- Lado Esquerdo: 50% da tela -->
      <div class="relative hidden lg:flex flex-col justify-between overflow-hidden bg-gradient-to-br from-carmelo-dark via-carmelo-medium to-[#3E2712] p-12 text-carmelo-light">
        <img
          src="https://i.postimg.cc/KvkJC6gK/Nossa-Senhora-do-Carmo-e-o-Escapulario.png"
          alt=""
          onerror="this.style.display='none'"
          class="absolute inset-0 h-full w-full object-cover object-top opacity-75"
        />
        <div class="absolute inset-0 bg-gradient-to-t from-[#2C1A0E]/90 via-[#654321]/25 to-[#2C1A0E]/40" />

        <div class="relative z-10 flex items-center gap-3">
          <div class="flex h-10 w-10 items-center justify-center rounded-full border border-carmelo-gold bg-carmelo-gold/20 text-sm font-bold text-carmelo-gold">
            GC
          </div>
          <span class="text-lg font-semibold tracking-wide text-white">Gestão Carmelo</span>
        </div>

        <div class="relative z-10 max-w-md space-y-3">
          <h2 class="text-3xl font-bold leading-tight text-white">
            Organização, formação e cuidado com a fraternidade.
          </h2>
          <p class="text-sm leading-relaxed text-carmelo-light/85">
            Acompanhe o financeiro, o organograma, os planos de estudo e a comunicação da sua comunidade em um só lugar.
          </p>
        </div>

        <p class="relative z-10 text-xs text-carmelo-gold/80">
          © {Date.utc_today().year} Gestão Carmelo
        </p>
      </div>

      <!-- Lado Direito: 50% da tela -->
      <div class="flex h-full flex-col items-center justify-center overflow-y-auto px-6 py-12 sm:px-10">
        <div class="w-full max-w-md space-y-6">
          <!-- Marca visível apenas no mobile -->
          <div class="flex items-center justify-center gap-3 lg:hidden">
          </div>

          <div class="text-center lg:text-left">
            <h1 class="text-2xl font-bold text-carmelo-dark">Entrar</h1>
            <p class="mt-1 text-sm text-[#2C221E]/70">
              <%= if @current_scope do %>
                Confirme sua senha para continuar.
              <% else %>
                Acesse com seu e-mail e senha.
              <% end %>
            </p>
          </div>

          <div class="rounded-2xl border border-carmelo-medium/15 bg-white p-6 shadow-sm sm:p-8">
            <.form
              :let={f}
              for={@form}
              id="login_form_password"
              action={~p"/users/log-in"}
              phx-submit="submit_password"
              phx-trigger-action={@trigger_submit}
              class="space-y-4"
            >
              <div>
                <label
                  for="login_password_email"
                  class="mb-1.5 block text-sm font-medium text-carmelo-dark"
                >
                  E-mail
                </label>
                <input
                  type="email"
                  name={f[:email].name}
                  value={f[:email].value}
                  id="login_password_email"
                  autocomplete="username"
                  spellcheck="false"
                  placeholder="seu@email.com"
                  required
                  readonly={!!@current_scope}
                  phx-mounted={JS.focus()}
                  class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2.5 text-sm text-[#2C221E] placeholder-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
                />
              </div>

              <div>
                <label
                  for="login_password_input"
                  class="mb-1.5 block text-sm font-medium text-carmelo-dark"
                >
                  Senha
                </label>
                <input
                  type="password"
                  name={f[:password].name}
                  id="login_password_input"
                  autocomplete="current-password"
                  spellcheck="false"
                  placeholder="Digite sua senha"
                  required
                  class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2.5 text-sm text-[#2C221E] placeholder-[#2C221E]/40 outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
                />
              </div>

              <div class="space-y-2.5 pt-2">
                <button
                  type="submit"
                  name={@form[:remember_me].name}
                  value="true"
                  class="w-full rounded-lg bg-carmelo-dark px-4 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-carmelo-medium transition cursor-pointer"
                >
                  Entrar e manter conectado <span aria-hidden="true">→</span>
                </button>
                <button
                  type="submit"
                  class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-4 py-2.5 text-sm font-medium text-carmelo-dark hover:bg-carmelo-light transition cursor-pointer"
                >
                  Entrar apenas desta vez
                </button>
              </div>
            </.form>
          </div>
        </div>
      </div>
    </div>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    email =
      Phoenix.Flash.get(socket.assigns.flash, :email) ||
        get_in(socket.assigns, [:current_scope, Access.key(:user), Access.key(:email)])

    form = to_form(%{"email" => email}, as: "user")

    {:ok, assign(socket, form: form, trigger_submit: false)}
  end

  @impl true
  def handle_event("submit_password", _params, socket) do
    {:noreply, assign(socket, :trigger_submit, true)}
  end
end
