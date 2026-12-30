defmodule GestaoCarmelo.Studies.Material do
  use Ecto.Schema
  import Ecto.Changeset

  alias GestaoCarmelo.Accounts.User
  alias GestaoCarmelo.Tenants.Tenant

  schema "study_materials" do
    belongs_to :tenant, Tenant
    belongs_to :created_by, User

    field :title, :string
    field :category, :string, default: "Formação"
    field :summary, :string
    field :resource_url, :string
    field :published_on, :date

    timestamps(type: :utc_datetime)
  end

  def changeset(material, attrs) do
    material
    |> cast(attrs, [:title, :category, :summary, :resource_url, :published_on])
    |> validate_required([:title, :category, :published_on])
    |> validate_length(:title, min: 3, max: 120)
    |> validate_length(:category, min: 2, max: 60)
    |> validate_length(:summary, max: 500)
    |> validate_safe_url(:resource_url)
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
