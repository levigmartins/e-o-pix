defmodule Backend.Groups.Payment do
  use Ecto.Schema
  import Ecto.Changeset

  schema "payments" do
    field :valor_centavos, :integer

    belongs_to :group, Backend.Groups.Group
    belongs_to :de, Backend.Accounts.User
    belongs_to :para, Backend.Accounts.User

    timestamps(type: :utc_datetime)
  end

  # Changeset usado pela API. O cast/3 não aceita :group_id de propósito:
  # o grupo vem da rota, nunca do corpo da requisição.
  def registro_changeset(payment, attrs) do
    payment
    |> cast(attrs, [:de_id, :para_id, :valor_centavos])
    |> validate_required([:de_id, :para_id, :valor_centavos], message: "Campo obrigatório")
    |> validate_number(:valor_centavos, greater_than: 0, message: "O valor deve ser positivo")
    |> check_constraint(:valor_centavos, name: :valor_positivo)
    |> check_constraint(:para_id,
      name: :pagador_diferente_recebedor,
      message: "Pagador e recebedor devem ser diferentes"
    )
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
