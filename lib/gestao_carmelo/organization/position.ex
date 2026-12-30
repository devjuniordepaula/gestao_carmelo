defmodule GestaoCarmelo.Organization.Position do
  use Ecto.Schema
  import Ecto.Changeset

  alias GestaoCarmelo.Accounts.User
  alias GestaoCarmelo.Tenants.Tenant

  schema "org_positions" do
    belongs_to :tenant, Tenant
    belongs_to :user, User

    field :title, :string
    field :area, :string, default: "Coordenação"
    field :level, :integer, default: 1
    field :term_label, :string
    field :notes, :string

    timestamps(type: :utc_datetime)
  end

  def changeset(position, attrs) do
    position
    |> cast(attrs, [:user_id, :title, :area, :level, :term_label, :notes])
    |> validate_required([:title, :area, :level])
    |> validate_length(:title, min: 2, max: 80)
    |> validate_length(:area, min: 2, max: 60)
    |> validate_length(:term_label, max: 40)
    |> validate_length(:notes, max: 200)
    |> validate_inclusion(:level, 1..5, message: "deve estar entre 1 e 5")
  end
end
