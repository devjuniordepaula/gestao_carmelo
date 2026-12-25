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
end
