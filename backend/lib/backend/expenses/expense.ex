defmodule Backend.Expenses.Expense do
  @moduledoc "Item registrado no grupo. Valores em centavos."
  use Ecto.Schema
  import Ecto.Changeset

  alias Backend.Expenses.Participant

  @tipos ~w(igual personalizada)

  schema "expenses" do
    field :descricao, :string
    field :categoria, :string
    field :valor_centavos, :integer
    field :tipo_divisao, :string, default: "igual"

    belongs_to :group, Backend.Groups.Group
    belongs_to :pago_por, Backend.Accounts.User
    has_many :participantes, Participant

    timestamps(type: :utc_datetime)
  end

  def changeset(expense, attrs) do
    expense
    |> cast(attrs, [:descricao, :categoria, :valor_centavos, :pago_por_id, :tipo_divisao])
    |> validate_required([:descricao, :valor_centavos, :pago_por_id, :tipo_divisao],
      message: "Campo obrigatório"
    )
    |> validate_length(:descricao, max: 120)
    |> validate_number(:valor_centavos, greater_than: 0, message: "O valor deve ser positivo")
    |> validate_inclusion(:tipo_divisao, @tipos)
    |> check_constraint(:valor_centavos, name: :valor_positivo)
  end
end
