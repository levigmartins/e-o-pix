defmodule Backend.Repo.Migrations.CreatePayments do
  use Ecto.Migration

  def change do
    create table(:payments) do
      add :group_id, references(:groups, on_delete: :delete_all), null: false
      add :de_id, references(:users, on_delete: :restrict), null: false
      add :para_id, references(:users, on_delete: :restrict), null: false
      add :valor_centavos, :bigint, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:payments, [:group_id])
    create constraint(:payments, :valor_positivo, check: "valor_centavos > 0")
    create constraint(:payments, :pagador_diferente_recebedor, check: "de_id <> para_id")
  end
end
