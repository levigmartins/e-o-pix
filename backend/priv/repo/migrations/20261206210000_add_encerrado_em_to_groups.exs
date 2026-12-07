defmodule Backend.Repo.Migrations.AddEncerradoEmToGroups do
  use Ecto.Migration

  def change do
    alter table(:groups) do
      add :encerrado_em, :utc_datetime
    end
  end
end
