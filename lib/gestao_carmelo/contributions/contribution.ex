defmodule GestaoCarmelo.Contributions.Contribution do
  use Ecto.Schema
  import Ecto.Changeset

  alias GestaoCarmelo.Accounts.User
  alias GestaoCarmelo.Finance.Transaction
  alias GestaoCarmelo.Tenants.Tenant

  schema "contributions" do
    belongs_to :tenant, Tenant
    belongs_to :user, User
    belongs_to :transaction, Transaction

    field :reference_month, :date
    field :amount_cents, :integer
    field :due_date, :date
    field :paid_at, :utc_datetime
    field :status, Ecto.Enum, values: [:pending, :paid, :waived], default: :pending
    field :notes, :string

    timestamps(type: :utc_datetime)
  end

  def changeset(contribution, attrs) do
    contribution
    |> cast(attrs, [:user_id, :reference_month, :amount_cents, :due_date, :status, :notes])
    |> validate_required([:user_id, :reference_month, :amount_cents, :due_date, :status])
    |> validate_number(:amount_cents, greater_than: 0, message: "deve ser maior que zero")
    |> validate_length(:notes, max: 200)
    |> update_change(:reference_month, &Date.beginning_of_month/1)
    |> unique_constraint([:tenant_id, :user_id, :reference_month],
      message: "já existe uma contribuição para este membro neste mês"
    )
  end
end
