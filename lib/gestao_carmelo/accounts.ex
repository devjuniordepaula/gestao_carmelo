defmodule GestaoCarmelo.Accounts do
  @moduledoc """
  The Accounts context.
  """

  import Ecto.Query, warn: false
  alias GestaoCarmelo.Repo

  alias GestaoCarmelo.Accounts.{User, UserToken, UserNotifier, Scope}
  alias GestaoCarmelo.Workers.InviteEmailWorker

  ## Database getters

  @doc """
  Gets a user by email.

  ## Examples

      iex> get_user_by_email("foo@example.com")
      %User{}

      iex> get_user_by_email("unknown@example.com")
      nil

  """
  def get_user_by_email(email) when is_binary(email) do
    Repo.get_by(User, email: email)
  end

  @doc """
  Gets a user by email and password.

  ## Examples

      iex> get_user_by_email_and_password("foo@example.com", "correct_password")
      %User{}

      iex> get_user_by_email_and_password("foo@example.com", "invalid_password")
      nil

  """
  def get_user_by_email_and_password(email, password)
      when is_binary(email) and is_binary(password) do
    user = Repo.get_by(User, email: email)
    if User.valid_password?(user, password), do: user
  end

  @doc """
  Gets a single user.

  Raises `Ecto.NoResultsError` if the User does not exist.

  ## Examples

      iex> get_user!(123)
      %User{}

      iex> get_user!(456)
      ** (Ecto.NoResultsError)

  """
  def get_user!(id), do: Repo.get!(User, id)

  ## User registration

  @doc """
  Registers a user.

  ## Examples

      iex> register_user(%{field: value})
      {:ok, %User{}}

      iex> register_user(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def register_user(attrs) do
    %User{}
    |> User.email_changeset(attrs)
    |> Repo.insert()
  end

  ## Settings

  @doc """
  Checks whether the user is in sudo mode.

  The user is in sudo mode when the last authentication was done no further
  than 20 minutes ago. The limit can be given as second argument in minutes.
  """
  def sudo_mode?(user, minutes \\ -20)

  def sudo_mode?(%User{authenticated_at: ts}, minutes) when is_struct(ts, DateTime) do
    DateTime.after?(ts, DateTime.utc_now() |> DateTime.add(minutes, :minute))
  end

  def sudo_mode?(_user, _minutes), do: false

  @doc """
  Returns an `%Ecto.Changeset{}` for changing the user email.

  See `GestaoCarmelo.Accounts.User.email_changeset/3` for a list of supported options.

  ## Examples

      iex> change_user_email(user)
      %Ecto.Changeset{data: %User{}}

  """
  def change_user_email(user, attrs \\ %{}, opts \\ []) do
    User.email_changeset(user, attrs, opts)
  end

  @doc """
  Updates the user email using the given token.

  If the token matches, the user email is updated and the token is deleted.
  """
  def update_user_email(user, token) do
    context = "change:#{user.email}"

    Repo.transact(fn ->
      with {:ok, query} <- UserToken.verify_change_email_token_query(token, context),
           %UserToken{sent_to: email} <- Repo.one(query),
           {:ok, user} <- Repo.update(User.email_changeset(user, %{email: email})),
           {_count, _result} <-
             Repo.delete_all(from(UserToken, where: [user_id: ^user.id, context: ^context])) do
        {:ok, user}
      else
        _ -> {:error, :transaction_aborted}
      end
    end)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for changing the user password.

  See `GestaoCarmelo.Accounts.User.password_changeset/3` for a list of supported options.

  ## Examples

      iex> change_user_password(user)
      %Ecto.Changeset{data: %User{}}

  """
  def change_user_password(user, attrs \\ %{}, opts \\ []) do
    User.password_changeset(user, attrs, opts)
  end

  @doc """
  Updates the user password.

  Returns a tuple with the updated user, as well as a list of expired tokens.

  ## Examples

      iex> update_user_password(user, %{password: ...})
      {:ok, {%User{}, [...]}}

      iex> update_user_password(user, %{password: "too short"})
      {:error, %Ecto.Changeset{}}

  """
  def update_user_password(user, attrs) do
    user
    |> User.password_changeset(attrs)
    |> update_user_and_delete_all_tokens()
  end

  ## Session

  @doc """
  Generates a session token.
  """
  def generate_user_session_token(user) do
    {token, user_token} = UserToken.build_session_token(user)
    Repo.insert!(user_token)
    token
  end

  @doc """
  Gets the user with the given signed token.

  If the token is valid `{user, token_inserted_at}` is returned, otherwise `nil` is returned.
  """
  def get_user_by_session_token(token) do
    {:ok, query} = UserToken.verify_session_token_query(token)
    Repo.one(query)
  end

  @doc """
  Gets the user with the given magic link token.
  """
  def get_user_by_magic_link_token(token) do
    with {:ok, query} <- UserToken.verify_magic_link_token_query(token),
         {user, _token} <- Repo.one(query) do
      user
    else
      _ -> nil
    end
  end

  @doc """
  Logs the user in by magic link.

  There are three cases to consider:

  1. The user has already confirmed their email. They are logged in
     and the magic link is expired.

  2. The user has not confirmed their email and no password is set.
     In this case, the user gets confirmed, logged in, and all tokens -
     including session ones - are expired. In theory, no other tokens
     exist but we delete all of them for best security practices.

  3. The user has not confirmed their email but a password is set.
     This cannot happen in the default implementation but may be the
     source of security pitfalls. See the "Mixing magic link and password registration" section of
     `mix help phx.gen.auth`.
  """
  def login_user_by_magic_link(token) do
    {:ok, query} = UserToken.verify_magic_link_token_query(token)

    case Repo.one(query) do
      # Prevent session fixation attacks by disallowing magic links for unconfirmed users with password
      {%User{confirmed_at: nil, hashed_password: hash}, _token} when not is_nil(hash) ->
        raise """
        magic link log in is not allowed for unconfirmed users with a password set!

        This cannot happen with the default implementation, which indicates that you
        might have adapted the code to a different use case. Please make sure to read the
        "Mixing magic link and password registration" section of `mix help phx.gen.auth`.
        """

      {%User{confirmed_at: nil} = user, _token} ->
        user
        |> User.confirm_changeset()
        |> update_user_and_delete_all_tokens()

      {user, token} ->
        Repo.delete!(token)
        {:ok, {user, []}}

      nil ->
        {:error, :not_found}
    end
  end

  @doc ~S"""
  Delivers the update email instructions to the given user.

  ## Examples

      iex> deliver_user_update_email_instructions(user, current_email, &url(~p"/users/settings/confirm-email/#{&1}"))
      {:ok, %{to: ..., body: ...}}

  """
  def deliver_user_update_email_instructions(%User{} = user, current_email, update_email_url_fun)
      when is_function(update_email_url_fun, 1) do
    {encoded_token, user_token} = UserToken.build_email_token(user, "change:#{current_email}")

    Repo.insert!(user_token)
    UserNotifier.deliver_update_email_instructions(user, update_email_url_fun.(encoded_token))
  end

  @doc """
  Delivers the magic link login instructions to the given user.
  """
  def deliver_login_instructions(%User{} = user, magic_link_url_fun)
      when is_function(magic_link_url_fun, 1) do
    {encoded_token, user_token} = UserToken.build_email_token(user, "login")
    Repo.insert!(user_token)
    UserNotifier.deliver_login_instructions(user, magic_link_url_fun.(encoded_token))
  end

  @doc """
  Deletes the signed token with the given context.
  """
  def delete_user_session_token(token) do
    Repo.delete_all(from(UserToken, where: [token: ^token, context: "session"]))
    :ok
  end

  ## Token helper

  defp update_user_and_delete_all_tokens(changeset) do
    Repo.transact(fn ->
      with {:ok, user} <- Repo.update(changeset) do
        tokens_to_expire = Repo.all_by(UserToken, user_id: user.id)

        Repo.delete_all(from(t in UserToken, where: t.id in ^Enum.map(tokens_to_expire, & &1.id)))

        {:ok, {user, tokens_to_expire}}
      end
    end)
  end

  ## Multi-tenant, Convites & Gestão de Usuários

  @doc """
  Busca um usuário por ID retornando nil se não existir.
  """
  def get_user_by_id(id), do: Repo.get(User, id)

  @doc """
  Lista usuários respeitando o escopo multi-tenant.
  Super Admin vê todos; Diretoria vê apenas os da própria fraternidade.
  """
  def list_users_for_scope(%Scope{} = scope) do
    cond do
      Scope.super_admin?(scope) ->
        User
        |> preload(:tenant)
        |> order_by([u], asc: u.full_name, asc: u.email)
        |> Repo.all()

      Scope.diretoria?(scope) && scope.tenant ->
        User
        |> where([u], u.tenant_id == ^scope.tenant.id)
        |> order_by([u], asc: u.full_name, asc: u.email)
        |> Repo.all()

      true ->
        []
    end
  end

  @doc """
  Convida um novo usuário e enfileira o e-mail de convite no Oban na mesma transação.
  `invite_url_fun` recebe o token gerado e devolve a URL completa.
  """
  def invite_user(%Scope{} = actor_scope, attrs, invite_url_fun)
      when is_function(invite_url_fun, 1) do
    attrs = enforce_tenant_scope(actor_scope, attrs)

    Ecto.Multi.new()
    |> Ecto.Multi.insert(:user, User.invite_changeset(%User{}, attrs))
    |> Ecto.Multi.run(:token, fn repo, %{user: user} ->
      {encoded_token, user_token} = UserToken.build_email_token(user, "login")
      repo.insert!(user_token)
      {:ok, encoded_token}
    end)
    |> Ecto.Multi.run(:invite_job, fn _repo, %{user: user, token: token} ->
      %{user_id: user.id, invite_url: invite_url_fun.(token)}
      |> InviteEmailWorker.new()
      |> Oban.insert()
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{user: user}} -> {:ok, user}
      {:error, :user, changeset, _} -> {:error, changeset}
      {:error, _step, reason, _} -> {:error, reason}
    end
  end

  @doc """
  Busca o usuário associado a um token de convite válido.
  Retorna `nil` se o token for inválido ou expirado.
  """
  def get_user_by_invite_token(token) when is_binary(token) do
    with {:ok, query} <- UserToken.verify_magic_link_token_query(token),
         {%User{} = user, _token} <- Repo.one(query) do
      user
    else
      _ -> nil
    end
  end

  def get_user_by_invite_token(_), do: nil

  @doc """
  Aceita o convite: define a senha, marca `must_change_password: false`,
  confirma o e-mail e invalida o token de convite (uso único) na mesma transação.
  """
  def accept_invite(%User{} = user, attrs) do
    Ecto.Multi.new()
    |> Ecto.Multi.update(:user, User.accept_invite_changeset(user, attrs))
    |> Ecto.Multi.delete_all(
      :tokens,
      from(t in UserToken, where: t.user_id == ^user.id and t.context == "login")
    )
    |> Repo.transaction()
    |> case do
      {:ok, %{user: updated_user}} -> {:ok, updated_user}
      {:error, :user, changeset, _} -> {:error, changeset}
    end
  end

  @doc """
  Cancela um convite pendente: invalida tokens, cancela o job pendente do Oban
  e exclui o registro ainda não ativado, respeitando o Scope multi-tenant.
  """
  def cancel_invite(%Scope{} = actor_scope, user_id) do
    with %User{} = user <- Repo.get(User, user_id),
         :ok <- authorize_manage_user(actor_scope, user),
         :ok <- ensure_pending_invite(user) do
      Ecto.Multi.new()
      |> Ecto.Multi.delete_all(
        :tokens,
        from(t in UserToken, where: t.user_id == ^user.id)
      )
      |> Ecto.Multi.delete_all(
        :user,
        from(u in User, where: u.id == ^user.id)
      )
      |> Ecto.Multi.run(:oban_cancel, fn _repo, _changes ->
        Oban.Job
        |> where([j], j.worker == "GestaoCarmelo.Workers.InviteEmailWorker")
        |> where([j], j.state in ["available", "scheduled", "retryable"])
        |> where([j], fragment("(?->>'user_id')::bigint = ?", j.args, ^user.id))
        |> Oban.cancel_all_jobs()
      end)
      |> Repo.transaction()
      |> case do
        {:ok, _} -> {:ok, user}
        {:error, _step, reason, _} -> {:error, reason}
      end
    else
      nil -> {:error, :not_found}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Ativa ou desativa um usuário já confirmado, respeitando o Scope multi-tenant.
  Ao desativar, remove todas as sessões ativas e retorna `{:ok, user, expired_tokens}`
  para que a camada Web desconecte eventuais sockets abertos.
  """
  def set_user_active(%Scope{} = actor_scope, user_id, active?) when is_boolean(active?) do
    with %User{} = user <- Repo.get(User, user_id),
         :ok <- authorize_manage_user(actor_scope, user),
         :ok <- ensure_not_self(actor_scope, user, active?) do
      Ecto.Multi.new()
      |> Ecto.Multi.update(:user, Ecto.Changeset.change(user, active: active?))
      |> Ecto.Multi.run(:expired_tokens, fn repo, %{user: updated_user} ->
        if active? do
          {:ok, []}
        else
          tokens = repo.all(from(t in UserToken, where: t.user_id == ^updated_user.id))
          repo.delete_all(from(t in UserToken, where: t.user_id == ^updated_user.id))
          {:ok, tokens}
        end
      end)
      |> Repo.transaction()
      |> case do
        {:ok, %{user: updated_user, expired_tokens: tokens}} -> {:ok, updated_user, tokens}
        {:error, _step, reason, _} -> {:error, reason}
      end
    else
      nil -> {:error, :not_found}
      {:error, reason} -> {:error, reason}
    end
  end

  defp authorize_manage_user(%Scope{} = scope, %User{} = user) do
    cond do
      Scope.super_admin?(scope) -> :ok
      Scope.diretoria?(scope) && scope.tenant && user.tenant_id == scope.tenant.id -> :ok
      true -> {:error, :unauthorized}
    end
  end

  defp ensure_pending_invite(%User{confirmed_at: nil, hashed_password: nil}), do: :ok
  defp ensure_pending_invite(%User{}), do: {:error, :already_accepted}

  defp ensure_not_self(%Scope{user: %User{id: actor_id}}, %User{id: target_id}, false)
       when actor_id == target_id,
       do: {:error, :cannot_deactivate_self}

  defp ensure_not_self(_scope, _user, _active?), do: :ok

  defp enforce_tenant_scope(%Scope{} = scope, attrs) do
    cond do
      Scope.super_admin?(scope) ->
        attrs

      scope.tenant ->
        attrs
        |> Map.put("tenant_id", scope.tenant.id)
        |> Map.put(:tenant_id, scope.tenant.id)
        |> Map.reject(fn {k, _v} ->
          k in ["role", :role] && to_string(attrs[k]) == "super_admin"
        end)

      true ->
        attrs
    end
  end
end
