defmodule Backend.Repo.Migrations.CreateGroups do
  use Ecto.Migration

  def change do
    create table(:groups) do
      add :nome, :string, null: false
      add :descricao, :text
      add :codigo_convite, :string, null: false
      add :status, :string, null: false, default: "ativo"
      add :criado_por_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime)
    end

    create unique_index(:groups, [:codigo_convite])
    create index(:groups, [:criado_por_id])
    create constraint(:groups, :status_valido, check: "status IN ('ativo', 'encerrado')")
  end
end
