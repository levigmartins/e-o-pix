defmodule Backend.Groups.Group do
  use Ecto.Schema
  import Ecto.Changeset

  alias Backend.Accounts.User
  alias Backend.Groups.Membership

  @status ~w(ativo encerrado)

  schema "groups" do
    field :nome, :string
    field :descricao, :string
    field :codigo_convite, :string
    field :status, :string, default: "ativo"
    field :encerrado_em, :utc_datetime

    belongs_to :criado_por, User
    has_many :memberships, Membership
    many_to_many :membros, User, join_through: Membership

    timestamps(type: :utc_datetime)
  end

  def create_changeset(group, attrs) do
    group
    |> cast(attrs, [:nome, :descricao])
    |> update_change(:nome, &String.trim/1)
    |> validate_required([:nome], message: "O nome do grupo é obrigatório")
    |> validate_length(:nome, max: 80, message: "O nome deve ter no máximo 80 caracteres")
    |> validate_length(:descricao,
      max: 500,
      message: "A descrição deve ter no máximo 500 caracteres"
    )
    |> unique_constraint(:codigo_convite)
  end

  def status_changeset(group, status) do
    group
    |> change(status: status)
    |> validate_inclusion(:status, @status)
    |> put_encerrado_em()
  end

  # Mesma ideia do put_pass_hash/1 visto em aula: só mexe no changeset
  # quando ele é válido e a mudança de status é para "encerrado".
  defp put_encerrado_em(changeset) do
    case changeset do
      %Ecto.Changeset{valid?: true, changes: %{status: "encerrado"}} ->
        agora = DateTime.truncate(DateTime.utc_now(), :second)
        put_change(changeset, :encerrado_em, agora)

      _ ->
        changeset
    end
  end
end
