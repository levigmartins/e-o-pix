defmodule Backend.Repo.Migrations.CreateExpenseParticipants do
  use Ecto.Migration

  def change do
    create table(:expense_participants) do
      add :expense_id, references(:expenses, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :restrict), null: false
      add :cota_centavos, :bigint, null: false
    end

    create unique_index(:expense_participants, [:expense_id, :user_id])
    create index(:expense_participants, [:user_id])
    create constraint(:expense_participants, :cota_nao_negativa, check: "cota_centavos >= 0")
  end
end
