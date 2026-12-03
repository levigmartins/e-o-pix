defmodule Backend.Repo.Migrations.CreateUsers do
  use Ecto.Migration

  def change do
    create table(:users) do
      add :nome, :string
      add :email, :string
      add :password_hash, :string
      add :telefone, :string
      add :chave_pix, :string

      timestamps(type: :utc_datetime)
    end

    create unique_index(:users, [:email])
  end
end
