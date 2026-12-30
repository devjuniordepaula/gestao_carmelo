defmodule GestaoCarmelo.AccountsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `GestaoCarmelo.Accounts` context.
  """

  import Ecto.Query

  alias GestaoCarmelo.Accounts
  alias GestaoCarmelo.Accounts.Scope
  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.TenantsFixtures

  def unique_user_email, do: "user#{System.unique_integer()}@example.com"
  def valid_user_password, do: "SenhaForte@123"

  def valid_user_attributes(attrs \\ %{}) do
    Enum.into(attrs, %{
      email: unique_user_email()
    })
  end

  def unconfirmed_user_fixture(attrs \\ %{}) do
    attrs_map = Map.new(attrs)
    tenant_id = Map.get(attrs_map, :tenant_id) || Map.get(attrs_map, "tenant_id")

    {:ok, user} =
      attrs_map
      |> valid_user_attributes()
      |> Accounts.register_user()

    ensure_active_tenant(user, tenant_id)
  end

  def user_fixture(attrs \\ %{}) do
    attrs_map = Map.new(attrs)
    tenant_id = Map.get(attrs_map, :tenant_id) || Map.get(attrs_map, "tenant_id")

    user = unconfirmed_user_fixture(attrs_map)

    token =
      extract_user_token(fn url ->
        Accounts.deliver_login_instructions(user, url)
      end)

    {:ok, {user, _expired_tokens}} =
      Accounts.login_user_by_magic_link(token)

    ensure_active_tenant(user, tenant_id)
  end

  defp ensure_active_tenant(%{tenant_id: nil} = user, nil) do
    tenant = TenantsFixtures.tenant_fixture(%{active: true})

    user
    |> Ecto.Changeset.change(tenant_id: tenant.id)
    |> Repo.update!()
  end

  defp ensure_active_tenant(%{tenant_id: nil} = user, tenant_id) do
    user
    |> Ecto.Changeset.change(tenant_id: tenant_id)
    |> Repo.update!()
  end

  defp ensure_active_tenant(user, _tenant_id), do: user

  def user_scope_fixture do
    user = user_fixture()
    user_scope_fixture(user)
  end

  def user_scope_fixture(user) do
    Scope.for_user(user)
  end

  def set_password(user) do
    {:ok, {user, _expired_tokens}} =
      Accounts.update_user_password(user, %{password: valid_user_password()})

    user
  end

  def extract_user_token(fun) do
    {:ok, captured_email} = fun.(&"[TOKEN]#{&1}[TOKEN]")
    [_, token | _] = String.split(captured_email.text_body, "[TOKEN]")
    token
  end

  def override_token_authenticated_at(token, authenticated_at) when is_binary(token) do
    Repo.update_all(
      from(t in Accounts.UserToken,
        where: t.token == ^token
      ),
      set: [authenticated_at: authenticated_at]
    )
  end

  def generate_user_magic_link_token(user) do
    {encoded_token, user_token} = Accounts.UserToken.build_email_token(user, "login")
    Repo.insert!(user_token)
    {encoded_token, user_token.token}
  end

  def offset_user_token(token, amount_to_add, unit) do
    dt = DateTime.add(DateTime.utc_now(:second), amount_to_add, unit)

    Repo.update_all(
      from(ut in Accounts.UserToken, where: ut.token == ^token),
      set: [inserted_at: dt, authenticated_at: dt]
    )
  end
end
