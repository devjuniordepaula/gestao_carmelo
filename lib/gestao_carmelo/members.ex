defmodule GestaoCarmelo.Members do
  @moduledoc """
  Contexto de cadastro de membros e controle de presença (isolado por tenant).
  Acesso de leitura e escrita restrito à Diretoria e Super Admin.
  """

  import Ecto.Query, warn: false

  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Accounts.Scope
  alias GestaoCarmelo.Members.{Attendance, Member}

  def list_members(%Scope{} = scope, opts \\ []) do
    group = Keyword.get(opts, :formation_group)

    with {:ok, query} <- member_scoped_query(scope) do
      query
      |> maybe_filter_group(group)
      |> order_by([m], asc: m.full_name)
      |> Repo.all()
    else
      _ -> []
    end
  end

  def list_formation_groups(%Scope{} = scope) do
    with {:ok, query} <- member_scoped_query(scope) do
      query
      |> select([m], m.formation_group)
      |> distinct(true)
      |> order_by([m], asc: m.formation_group)
      |> Repo.all()
    else
      _ -> []
    end
  end

  def change_member(%Member{} = member, attrs \\ %{}) do
    Member.changeset(member, attrs)
  end

  def create_member(%Scope{} = scope, attrs) do
    if authorize?(scope) && scope.tenant do
      %Member{tenant_id: scope.tenant.id}
      |> Member.changeset(attrs)
      |> Repo.insert()
    else
      {:error, :unauthorized}
    end
  end

  def delete_member(%Scope{} = scope, id) do
    with {:ok, query} <- member_scoped_query(scope),
         %Member{} = member <- Repo.get(query, id) do
      Repo.delete(member)
    else
      nil -> {:error, :not_found}
      _ -> {:error, :unauthorized}
    end
  end

  def list_attendances_map(%Scope{} = scope, %Date{} = meeting_date) do
    if authorize?(scope) && scope.tenant do
      from(a in Attendance,
        where: a.tenant_id == ^scope.tenant.id and a.meeting_date == ^meeting_date
      )
      |> Repo.all()
      |> Map.new(&{&1.member_id, &1})
    else
      %{}
    end
  end

  def record_attendance(%Scope{} = scope, member_id, %Date{} = meeting_date, status, notes \\ nil) do
    with true <- authorize?(scope) && not is_nil(scope.tenant),
         {:ok, query} <- member_scoped_query(scope),
         %Member{} = member <- Repo.get(query, member_id) do
      existing =
        Repo.get_by(Attendance,
          tenant_id: scope.tenant.id,
          member_id: member.id,
          meeting_date: meeting_date
        )

      base =
        existing ||
          %Attendance{
            tenant_id: scope.tenant.id,
            member_id: member.id,
            recorded_by_id: scope.user && scope.user.id
          }

      base
      |> Attendance.changeset(%{meeting_date: meeting_date, status: status, notes: notes})
      |> Repo.insert_or_update()
    else
      nil -> {:error, :not_found}
      false -> {:error, :unauthorized}
      _ -> {:error, :unauthorized}
    end
  end

  defp member_scoped_query(%Scope{} = scope) do
    cond do
      Scope.super_admin?(scope) && is_nil(scope.tenant) ->
        {:ok, from(m in Member)}

      authorize?(scope) && scope.tenant ->
        {:ok, from(m in Member, where: m.tenant_id == ^scope.tenant.id)}

      true ->
        {:error, :unauthorized}
    end
  end

  defp authorize?(%Scope{} = scope) do
    Scope.super_admin?(scope) || Scope.diretoria?(scope)
  end

  defp maybe_filter_group(query, group) when group in [nil, "", "all"], do: query
  defp maybe_filter_group(query, group), do: where(query, [m], m.formation_group == ^group)
end
