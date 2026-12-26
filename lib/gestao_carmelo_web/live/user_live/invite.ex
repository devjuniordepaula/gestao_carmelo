defmodule GestaoCarmeloWeb.UserLive.Invite do
  use GestaoCarmeloWeb, :live_view

  alias GestaoCarmelo.Accounts
  alias GestaoCarmelo.Accounts.User

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    case Accounts.get_user_by_invite_token(token) do
      nil ->
        {:ok,
         socket
         |> assign(:page_title, "Convite inválido")
         |> assign(:user, nil)
         |> assign(:form, nil)}

      user ->
        changeset = User.password_changeset(user, %{}, hash_password: false)

        {:ok,
         socket
         |> assign(:page_title, "Definir senha")
         |> assign(:user, user)
         |> assign(:form, to_form(changeset, as: "user"))}
    end
  end

  @impl true
  def handle_event("validate", %{"user" => params}, socket) do
    changeset =
      socket.assigns.user
      |> User.password_changeset(params, hash_password: false)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset, as: "user"))}
  end

  @impl true
  def handle_event("save", %{"user" => params}, socket) do
    case Accounts.accept_invite(socket.assigns.user, params) do
      {:ok, user} ->
        {:noreply,
         socket
         |> put_flash(:email, user.email)
         |> put_flash(:info, "Senha definida com sucesso! Faça login para acessar o sistema.")
         |> push_navigate(to: ~p"/users/log-in")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset, as: "user"))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.flash_group flash={@flash} />

    <div class="flex min-h-dvh w-full items-center justify-center bg-carmelo-light px-4 py-12 text-[#2C221E]">
      <div class="w-full max-w-md space-y-6">
        <div class="flex flex-col items-center gap-2 text-center">
          <div class="flex h-12 w-12 items-center justify-center rounded-full border border-carmelo-gold bg-carmelo-dark text-base font-bold text-carmelo-gold">
            GC
          </div>
          <h1 class="text-2xl font-bold text-carmelo-dark">Gestão Carmelo</h1>
        </div>

        <div
          :if={is_nil(@user)}
          class="rounded-2xl border border-red-200 bg-white p-6 text-center shadow-sm sm:p-8"
        >
          <h2 class="text-lg font-bold text-red-700">Convite inválido ou expirado</h2>
          <p class="mt-2 text-sm text-[#2C221E]/75">
            Este link já foi utilizado ou expirou. Solicite um novo convite à diretoria da sua fraternidade.
          </p>
          <.link
            navigate={~p"/users/log-in"}
            class="mt-6 inline-flex w-full items-center justify-center rounded-lg bg-carmelo-dark px-4 py-2.5 text-sm font-semibold text-white hover:bg-carmelo-medium transition"
          >
            Ir para o login
          </.link>
        </div>

        <div
          :if={@user}
          class="rounded-2xl border border-carmelo-medium/15 bg-white p-6 shadow-sm sm:p-8"
        >
          <div class="mb-5">
            <h2 class="text-xl font-bold text-carmelo-dark">Ative sua conta</h2>
            <p class="mt-1 text-sm text-[#2C221E]/70">
              Olá, <span class="font-medium text-carmelo-dark">{@user.full_name || @user.email}</span>!
              Defina sua senha de acesso (mínimo de 12 caracteres, com letra maiúscula, minúscula, número e caractere especial).
            </p>
          </div>

          <.form
            for={@form}
            id="accept_invite_form"
            phx-change="validate"
            phx-submit="save"
            class="space-y-4"
          >
            <div>
              <label for="invite_password" class="mb-1.5 block text-sm font-medium text-carmelo-dark">
                Nova senha
              </label>
              <input
                type="password"
                id="invite_password"
                name={@form[:password].name}
                value={@form[:password].value}
                autocomplete="new-password"
                placeholder="Mínimo 12 caracteres"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2.5 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
              <p
                :for={err <- @form[:password].errors}
                class="mt-1 text-xs text-red-600"
              >
                {translate_error(err)}
              </p>
            </div>

            <div>
              <label
                for="invite_password_confirmation"
                class="mb-1.5 block text-sm font-medium text-carmelo-dark"
              >
                Confirmar senha
              </label>
              <input
                type="password"
                id="invite_password_confirmation"
                name={@form[:password_confirmation].name}
                value={@form[:password_confirmation].value}
                autocomplete="new-password"
                placeholder="Repita a senha"
                required
                class="w-full rounded-lg border border-carmelo-medium/30 bg-white px-3.5 py-2.5 text-sm text-[#2C221E] outline-none focus:border-carmelo-dark focus:ring-2 focus:ring-carmelo-gold/40"
              />
              <p
                :for={err <- @form[:password_confirmation].errors}
                class="mt-1 text-xs text-red-600"
              >
                {translate_error(err)}
              </p>
            </div>

            <button
              type="submit"
              class="w-full rounded-lg bg-carmelo-dark px-4 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-carmelo-medium transition cursor-pointer"
            >
              Salvar senha e continuar
            </button>
          </.form>
        </div>
      </div>
    </div>
    """
  end
end
