defmodule Backend.Repo.Migrations.NormalizarEmails do
  use Ecto.Migration

  def up do
    execute "UPDATE users SET email = lower(trim(email))"
  end

  def down, do: :ok
end
