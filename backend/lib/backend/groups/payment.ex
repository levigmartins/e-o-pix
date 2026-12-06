defmodule Backend.Groups.Payment do
  @moduledoc "Pagamento registrado ao marcar uma dívida como paga. Valores em centavos."
  use Ecto.Schema
  import Ecto.Changeset

  schema "payments" do
    field :valor_centavos, :integer

    belongs_to :group, Backend.Groups.Group
    belongs_to :de, Backend.Accounts.User
    belongs_to :para, Backend.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(payment, attrs) do
    payment
    |> cast(attrs, [:group_id, :de_id, :para_id, :valor_centavos])
    |> validate_required([:group_id, :de_id, :para_id, :valor_centavos])
    |> validate_number(:valor_centavos, greater_than: 0, message: "O valor deve ser positivo")
    |> check_constraint(:valor_centavos, name: :valor_positivo)
    |> check_constraint(:para_id,
      name: :pagador_diferente_recebedor,
      message: "Pagador e recebedor devem ser diferentes"
    )
  end
end
