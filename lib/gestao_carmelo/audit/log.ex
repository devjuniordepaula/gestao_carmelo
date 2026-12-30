defmodule GestaoCarmelo.Audit.Log do
  use Ecto.Schema
  import Ecto.Changeset

  alias GestaoCarmelo.Accounts.User
  alias GestaoCarmelo.Tenants.Tenant

  schema "audit_logs" do
    belongs_to :tenant, Tenant
    belongs_to :actor, User

    field :action, :string
    field :resource, :string
    field :resource_id, :string
    field :metadata, :map, default: %{}

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(log, attrs) do
    log
    |> cast(attrs, [:action, :resource, :resource_id, :metadata])
    |> validate_required([:action, :resource])
    |> validate_length(:action, min: 2, max: 80)
    |> validate_length(:resource, min: 2, max: 80)
  end
end
