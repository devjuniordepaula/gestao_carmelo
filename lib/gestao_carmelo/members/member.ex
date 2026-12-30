defmodule GestaoCarmelo.Members.Member do
  use Ecto.Schema
  import Ecto.Changeset

  alias GestaoCarmelo.Accounts.User
  alias GestaoCarmelo.Tenants.Tenant

  schema "members" do
    belongs_to :tenant, Tenant
    belongs_to :user, User

    field :full_name, :string
    field :birth_date, :date
    field :phone, :string
    field :address, :string
    field :parish, :string
    field :joined_at, :date
    field :formation_group, :string, default: "Aspirantes"
    field :active, :boolean, default: true

    timestamps(type: :utc_datetime)
  end

  def changeset(member, attrs) do
    member
    |> cast(attrs, [
      :full_name,
      :birth_date,
      :phone,
      :address,
      :parish,
      :joined_at,
      :formation_group,
      :active
    ])
    |> validate_required([:full_name, :formation_group])
    |> validate_length(:full_name, min: 3, max: 120)
    |> validate_length(:phone, max: 30)
    |> validate_length(:address, max: 200)
    |> validate_length(:parish, max: 120)
    |> validate_length(:formation_group, min: 2, max: 80)
  end
end
