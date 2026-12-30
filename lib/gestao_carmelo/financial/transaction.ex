defmodule GestaoCarmelo.Finance.Transaction do
  use Ecto.Schema
  import Ecto.Changeset

  alias GestaoCarmelo.Accounts.User
  alias GestaoCarmelo.Tenants.Tenant

  schema "financial_transactions" do
    belongs_to :tenant, Tenant
    belongs_to :created_by, User

    field :type, Ecto.Enum, values: [:income, :expense]
    field :category, :string
    field :description, :string
    field :amount_cents, :integer
    field :occurred_on, :date
    field :status, Ecto.Enum, values: [:pending, :paid, :cancelled], default: :paid

    timestamps(type: :utc_datetime)
  end

  @doc """
  Changeset para criação/edição de lançamentos financeiros.
  `tenant_id` e `created_by_id` são atribuídos pelo contexto a partir do `Scope`.
  """
  def changeset(transaction, attrs) do
    transaction
    |> cast(attrs, [:type, :category, :description, :amount_cents, :occurred_on, :status])
    |> validate_required([:type, :category, :description, :amount_cents, :occurred_on, :status])
    |> validate_length(:category, min: 2, max: 60)
    |> validate_length(:description, min: 3, max: 160)
    |> validate_number(:amount_cents, greater_than: 0, message: "deve ser maior que zero")
  end
end
