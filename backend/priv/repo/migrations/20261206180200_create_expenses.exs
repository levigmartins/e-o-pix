defmodule Backend.Repo.Migrations.CreateExpenses do
  use Ecto.Migration

  def change do
    create table(:expenses) do
      add :group_id, references(:groups, on_delete: :delete_all), null: false
      add :descricao, :string, null: false
      add :categoria, :string
      add :valor_centavos, :bigint, null: false
      add :pago_por_id, references(:users, on_delete: :restrict), null: false
      add :tipo_divisao, :string, null: false, default: "igual"

      timestamps(type: :utc_datetime)
    end

    create index(:expenses, [:group_id])
    create index(:expenses, [:pago_por_id])
    create constraint(:expenses, :valor_positivo, check: "valor_centavos > 0")

    create constraint(:expenses, :tipo_divisao_valido,
             check: "tipo_divisao IN ('igual', 'personalizada')"
           )
  end
end
