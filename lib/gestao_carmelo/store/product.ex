defmodule GestaoCarmelo.Store.Product do
  use Ecto.Schema
  import Ecto.Changeset

  alias GestaoCarmelo.Tenants.Tenant

  schema "store_products" do
    belongs_to :tenant, Tenant

    field :name, :string
    field :description, :string
    field :category, :string, default: "Geral"
    field :price_cents, :integer
    field :stock_quantity, :integer, default: 0
    field :image_url, :string
    field :active, :boolean, default: true

    timestamps(type: :utc_datetime)
  end

  def changeset(product, attrs) do
    product
    |> cast(attrs, [
      :name,
      :description,
      :category,
      :price_cents,
      :stock_quantity,
      :image_url,
      :active
    ])
    |> validate_required([:name, :category, :price_cents, :stock_quantity])
    |> validate_length(:name, min: 2, max: 120)
    |> validate_length(:category, min: 2, max: 60)
    |> validate_length(:description, max: 400)
    |> validate_number(:price_cents, greater_than: 0)
    |> validate_number(:stock_quantity, greater_than_or_equal_to: 0)
    |> validate_safe_url(:image_url)
  end

  defp validate_safe_url(changeset, field) do
    validate_change(changeset, field, fn _, value ->
      uri = URI.parse(value)

      if uri.scheme in ["http", "https"] && is_binary(uri.host) && uri.host != "" do
        []
      else
        [{field, "deve começar com http:// ou https://"}]
      end
    end)
  end
end
