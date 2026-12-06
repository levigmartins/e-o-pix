defmodule Backend.Repo.Migrations.AddDataToExpenses do
  use Ecto.Migration

  def change do
    alter table(:expenses) do
      add :data, :date, null: false, default: fragment("CURRENT_DATE")
    end
  end
end
