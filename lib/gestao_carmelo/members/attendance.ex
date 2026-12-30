defmodule GestaoCarmelo.Members.Attendance do
  use Ecto.Schema
  import Ecto.Changeset

  alias GestaoCarmelo.Accounts.User
  alias GestaoCarmelo.Members.Member
  alias GestaoCarmelo.Tenants.Tenant

  @statuses [:present, :absent, :justified]

  schema "member_attendances" do
    belongs_to :tenant, Tenant
    belongs_to :member, Member
    belongs_to :recorded_by, User

    field :meeting_date, :date
    field :status, Ecto.Enum, values: @statuses, default: :present
    field :notes, :string

    timestamps(type: :utc_datetime)
  end

  def changeset(attendance, attrs) do
    attendance
    |> cast(attrs, [:meeting_date, :status, :notes])
    |> validate_required([:meeting_date, :status])
    |> validate_length(:notes, max: 200)
    |> unique_constraint([:tenant_id, :member_id, :meeting_date])
  end
end
