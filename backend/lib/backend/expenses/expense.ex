defmodule Backend.Expenses.Expense do
  use Ecto.Schema
  import Ecto.Changeset

  alias Backend.Calculo
  alias Backend.Expenses.Participant

  @tipos ~w(igual personalizada)

  schema "expenses" do
    field :descricao, :string
    field :categoria, :string
    field :valor_centavos, :integer
    field :tipo_divisao, :string, default: "igual"
    field :data, :date

    belongs_to :group, Backend.Groups.Group
    belongs_to :pago_por, Backend.Accounts.User
    has_many :participantes, Participant

    timestamps(type: :utc_datetime)
  end

  def changeset(expense, attrs, membros_ids) do
    expense
    |> cast(attrs, [:descricao, :categoria, :valor_centavos, :pago_por_id, :tipo_divisao, :data])
    |> update_change(:descricao, &String.trim/1)
    |> validate_required([:descricao, :valor_centavos, :pago_por_id, :tipo_divisao],
      message: "Campo obrigatório"
    )
    |> validate_length(:descricao,
      max: 120,
      message: "A descrição deve ter no máximo 120 caracteres"
    )
    |> validate_length(:categoria, max: 40)
    |> validate_number(:valor_centavos, greater_than: 0, message: "O valor deve ser positivo")
    |> validate_inclusion(:tipo_divisao, @tipos, message: "Tipo de divisão inválido")
    |> validate_inclusion(:pago_por_id, membros_ids,
      message: "Quem pagou precisa ser membro do grupo"
    )
    |> check_constraint(:valor_centavos, name: :valor_positivo)
    |> put_participantes(attrs, membros_ids)
  end

  defp put_participantes(%{valid?: false} = changeset, _attrs, _membros_ids), do: changeset

  defp put_participantes(changeset, attrs, membros_ids) do
    entradas = Map.get(attrs, "participantes", Map.get(attrs, :participantes))

    with {:ok, entradas} <- normalizar_entradas(entradas),
         :ok <- validar_membros(entradas, membros_ids),
         {:ok, cotas} <- calcular_cotas(changeset, entradas) do
      participantes =
        Enum.map(cotas, fn {user_id, cota} ->
          %Participant{user_id: user_id, cota_centavos: cota}
        end)

      put_assoc(changeset, :participantes, participantes)
    else
      {:error, mensagem} -> add_error(changeset, :participantes, mensagem)
    end
  end

  defp normalizar_entradas(entradas) when is_list(entradas) and entradas != [] do
    resultado =
      Enum.reduce_while(entradas, [], fn entrada, acc ->
        case normalizar_entrada(entrada) do
          {:ok, item} -> {:cont, [item | acc]}
          :error -> {:halt, :error}
        end
      end)

    cond do
      resultado == :error ->
        {:error, "Participantes inválidos"}

      length(Enum.uniq_by(resultado, &elem(&1, 0))) != length(resultado) ->
        {:error, "Participante repetido"}

      true ->
        {:ok, Enum.reverse(resultado)}
    end
  end

  defp normalizar_entradas(_), do: {:error, "Selecione pelo menos um participante"}

  defp normalizar_entrada(entrada) when is_map(entrada) do
    user_id = Map.get(entrada, "user_id", Map.get(entrada, :user_id))
    cota = Map.get(entrada, "cota_centavos", Map.get(entrada, :cota_centavos))

    with {:ok, user_id} <- Ecto.Type.cast(:integer, user_id),
         {:ok, cota} <- Ecto.Type.cast(:integer, cota) do
      {:ok, {user_id, cota}}
    end
  end

  defp normalizar_entrada(_), do: :error

  defp validar_membros(entradas, membros_ids) do
    if Enum.all?(entradas, fn {id, _} -> id in membros_ids end) do
      :ok
    else
      {:error, "Todos os participantes precisam ser membros do grupo"}
    end
  end

  defp calcular_cotas(changeset, entradas) do
    valor = get_field(changeset, :valor_centavos)

    case get_field(changeset, :tipo_divisao) do
      "igual" ->
        {:ok, Calculo.dividir_igual(valor, Enum.map(entradas, &elem(&1, 0)))}

      "personalizada" ->
        cond do
          Enum.any?(entradas, fn {_, cota} -> not is_integer(cota) or cota < 0 end) ->
            {:error, "Informe um valor válido para cada participante"}

          entradas |> Enum.map(&elem(&1, 1)) |> Enum.sum() != valor ->
            {:error, "A soma dos valores por pessoa deve ser igual ao valor do item"}

          true ->
            {:ok, entradas}
        end
    end
  end
end
