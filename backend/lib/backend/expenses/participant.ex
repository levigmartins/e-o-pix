defmodule Backend.Expenses.Participant do
  @moduledoc "Membro que consome um item, com sua cota em centavos."
  use Ecto.Schema
  import Ecto.Changeset

  schema "expense_participants" do
    field :cota_centavos, :integer

    belongs_to :expense, Backend.Expenses.Expense
    belongs_to :user, Backend.Accounts.User
  end

  def changeset(participant, attrs) do
    participant
    |> cast(attrs, [:user_id, :cota_centavos])
    |> validate_required([:user_id, :cota_centavos])
    |> validate_number(:cota_centavos, greater_than_or_equal_to: 0)
    |> unique_constraint([:expense_id, :user_id])
    |> check_constraint(:cota_centavos, name: :cota_nao_negativa)
  end
end
