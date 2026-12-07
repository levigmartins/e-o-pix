defmodule BackendWeb.ExpenseJSON do
  alias Backend.Expenses
  alias Backend.Expenses.Expense

  def estado(grupo) do
    %{
      despesas: grupo.id |> Expenses.list_group_expenses() |> Enum.map(&despesa/1),
      saldos: saldos(grupo),
      pagamentos: BackendWeb.PaymentJSON.lista(grupo)
    }
  end

  def saldos(grupo), do: Expenses.resumo(grupo)

  def despesa(%Expense{} = d) do
    %{
      id: d.id,
      descricao: d.descricao,
      categoria: d.categoria,
      data: d.data,
      valor_centavos: d.valor_centavos,
      tipo_divisao: d.tipo_divisao,
      pago_por: %{id: d.pago_por.id, nome: d.pago_por.nome},
      participantes:
        d.participantes
        |> Enum.sort_by(& &1.user_id)
        |> Enum.map(&%{id: &1.user.id, nome: &1.user.nome, cota_centavos: &1.cota_centavos})
    }
  end
end
