defmodule GestaoCarmelo.Repo.Migrations.CreateMembersAndAttendances do
  use Ecto.Migration

  def change do
    create table(:members) do
      add :tenant_id, references(:tenants, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :nilify_all)
      add :full_name, :string, null: false
      add :birth_date, :date
      add :phone, :string
      add :address, :string
      add :parish, :string
      add :joined_at, :date
      add :formation_group, :string, null: false, default: "Aspirantes"
      add :active, :boolean, null: false, default: true

      timestamps(type: :utc_datetime)
    end

    create index(:members, [:tenant_id])
    create index(:members, [:tenant_id, :formation_group])
    create index(:members, [:tenant_id, :active])

    create table(:member_attendances) do
      add :tenant_id, references(:tenants, on_delete: :delete_all), null: false
      add :member_id, references(:members, on_delete: :delete_all), null: false
      add :recorded_by_id, references(:users, on_delete: :nilify_all)
      add :meeting_date, :date, null: false
      add :status, :string, null: false, default: "present"
      add :notes, :string

      timestamps(type: :utc_datetime)
    end

    create index(:member_attendances, [:tenant_id])
    create index(:member_attendances, [:tenant_id, :meeting_date])
    create unique_index(:member_attendances, [:tenant_id, :member_id, :meeting_date])
  end
end
