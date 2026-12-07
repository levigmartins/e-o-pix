defmodule Backend.Expenses do
  import Ecto.Query

  alias Backend.Repo
  alias Backend.Calculo
  alias Backend.Groups.{Group, Membership, Payment}
  alias Backend.Expenses.{Expense, Participant}

  def list_group_expenses(group_id) do
    Expense
    |> where([e], e.group_id == ^group_id)
    |> order_by([e], desc: e.data, desc: e.id)
    |> preload([:pago_por, participantes: :user])
    |> Repo.all()
  end

  def create_expense(%Group{status: "encerrado"}, _attrs), do: {:error, :encerrado}

  def create_expense(%Group{} = group, attrs) do
    %Expense{group_id: group.id}
    |> Expense.changeset(attrs, membros_ids(group.id))
    |> Repo.insert()
    |> case do
      {:ok, expense} -> {:ok, Repo.preload(expense, [:pago_por, participantes: :user])}
      erro -> erro
    end
  end

  def delete_expense(%Group{status: "encerrado"}, _id), do: {:error, :encerrado}

  def delete_expense(%Group{} = group, id) do
    case Repo.get_by(Expense, id: id, group_id: group.id) do
      nil -> {:error, :not_found}
      expense -> Repo.delete(expense)
    end
  end

  def saldos(group_id) do
    pagos =
      from(e in Expense,
        where: e.group_id == ^group_id,
        group_by: e.pago_por_id,
        select: {e.pago_por_id, type(sum(e.valor_centavos), :integer)}
      )
      |> Repo.all()
      |> Map.new()

    consumidos =
      from(p in Participant,
        join: e in assoc(p, :expense),
        where: e.group_id == ^group_id,
        group_by: p.user_id,
        select: {p.user_id, type(sum(p.cota_centavos), :integer)}
      )
      |> Repo.all()
      |> Map.new()

    enviados =
      from(p in Payment,
        where: p.group_id == ^group_id,
        group_by: p.de_id,
        select: {p.de_id, type(sum(p.valor_centavos), :integer)}
      )
      |> Repo.all()
      |> Map.new()

    recebidos =
      from(p in Payment,
        where: p.group_id == ^group_id,
        group_by: p.para_id,
        select: {p.para_id, type(sum(p.valor_centavos), :integer)}
      )
      |> Repo.all()
      |> Map.new()

    ids =
      [
        membros_ids(group_id),
        Map.keys(pagos),
        Map.keys(consumidos),
        Map.keys(enviados),
        Map.keys(recebidos)
      ]
      |> Enum.concat()
      |> Enum.uniq()

    Map.new(ids, fn id ->
      pago = Map.get(pagos, id, 0)
      consumido = Map.get(consumidos, id, 0)
      saldo = pago - consumido + Map.get(enviados, id, 0) - Map.get(recebidos, id, 0)
      {id, %{pago_centavos: pago, consumido_centavos: consumido, saldo_centavos: saldo}}
    end)
  end

  def resumo(%Group{} = group) do
    saldos = saldos(group.id)
    nomes = Map.new(group.membros, &{&1.id, &1.nome})
    chaves = Map.new(group.membros, &{&1.id, &1.chave_pix})

    membros =
      saldos
      |> Enum.map(fn {id, valores} ->
        Map.merge(valores, %{id: id, nome: Map.get(nomes, id), chave_pix: Map.get(chaves, id)})
      end)
      |> Enum.sort_by(& &1.id)

    transferencias =
      saldos
      |> Enum.map(fn {id, %{saldo_centavos: saldo}} -> {id, saldo} end)
      |> Calculo.transferencias()
      |> Enum.map(fn {de, para, valor} -> %{de_id: de, para_id: para, valor_centavos: valor} end)

    total =
      Repo.one(
        from e in Expense,
          where: e.group_id == ^group.id,
          select: type(coalesce(sum(e.valor_centavos), 0), :integer)
      )

    %{membros: membros, transferencias: transferencias, total_centavos: total}
  end

  def valores_do_grupo(group_id) do
    query =
      from e in Expense,
        where: e.group_id == ^group_id,
        select: e.valor_centavos

    Repo.all(query)
  end

  def saldo_do_usuario(group_id, user_id) do
    case Map.get(saldos(group_id), user_id) do
      nil -> 0
      %{saldo_centavos: saldo} -> saldo
    end
  end

  defp membros_ids(group_id) do
    Repo.all(from m in Membership, where: m.group_id == ^group_id, select: m.user_id)
  end
end
