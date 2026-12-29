defmodule GestaoCarmelo.Tenants.Tenant do
  use Ecto.Schema
  import Ecto.Changeset

  schema "tenants" do
    field :slug, :string
    field :display_name, :string
    field :logo_url, :string
    field :enabled_modules, :map, default: %{"store" => false}
    field :active, :boolean, default: true

    timestamps(type: :utc_datetime)
  end

  def changeset(tenant, attrs) do
    tenant
    |> cast(attrs, [:slug, :display_name, :logo_url, :enabled_modules, :active])
    |> validate_required([:slug, :display_name])
    |> update_change(:slug, &String.downcase/1)
    |> validate_format(:slug, ~r/^[a-z0-9-]+$/,
      message: "use apenas letras minúsculas, números e hífen"
    )
    |> unique_constraint(:slug)
  end

  @doc """
  Changeset restrito para a Diretoria editar os dados da própria fraternidade.
  Impede alteração de `active`, `slug` e `enabled_modules` (reservados ao Super Admin).
  """
  def settings_changeset(tenant, attrs) do
    tenant
    |> cast(attrs, [:display_name, :logo_url])
    |> validate_required([:display_name])
    |> validate_length(:display_name, min: 3, max: 120)
    |> validate_change(:logo_url, fn :logo_url, url ->
      case URI.parse(url) do
        %URI{scheme: scheme, host: host} when scheme in ["http", "https"] and is_binary(host) ->
          []

        _ ->
          [logo_url: "informe uma URL válida iniciando com http:// ou https://"]
      end
    end)
  end
end
