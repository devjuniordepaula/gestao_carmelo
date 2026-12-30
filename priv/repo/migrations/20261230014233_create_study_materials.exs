defmodule GestaoCarmelo.Repo.Migrations.CreateStudyMaterials do
  use Ecto.Migration

  def change do
    create table(:study_materials) do
      add :tenant_id, references(:tenants, on_delete: :delete_all), null: false
      add :created_by_id, references(:users, on_delete: :nilify_all)
      add :title, :string, null: false
      add :category, :string, null: false, default: "Formação"
      add :summary, :text
      add :resource_url, :string
      add :published_on, :date, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:study_materials, [:tenant_id])
    create index(:study_materials, [:tenant_id, :category])
    create index(:study_materials, [:tenant_id, :published_on])
  end
end
