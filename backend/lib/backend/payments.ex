defmodule Backend.Payments do
  @moduledoc """
  Contexto dos pagamentos: registrar, desfazer e listar as dívidas
  marcadas como pagas dentro de um grupo.
  """
  import Ecto.Query

  alias Backend.Repo
  alias Backend.Accounts.User
  alias Backend.Expenses
  alias Backend.Groups
  alias Backend.Groups.{Group, Payment}

  def list_group_payments(group_id) do
    query =
      from p in Payment,
        where: p.group_id == ^group_id,
        order_by: [desc: p.id],
        select: p

    Repo.all(query)
  end

  def registrar_pagamento(%Group{status: "encerrado"}, _user, _attrs), do: {:error, :encerrado}

  def registrar_pagamento(%Group{} = grupo, %User{} = user, attrs) do
    changeset = Payment.registro_changeset(%Payment{group_id: grupo.id}, attrs)

    case changeset do
      %Ecto.Changeset{
        valid?: true,
        changes: %{de_id: de_id, para_id: para_id, valor_centavos: valor}
      } ->
        cond do
          de_id == para_id ->
            {:error, :mesma_pessoa}

          not Groups.member?(grupo.id, de_id) ->
            {:error, :nao_membro}

          not Groups.member?(grupo.id, para_id) ->
            {:error, :nao_membro}

          # Regra adotada (sugestão do PROXIMOS_PASSOS): só quem recebe confirma.
          para_id != user.id ->
            {:error, :sem_permissao}

          valor > divida_pendente(grupo.id, de_id, para_id) ->
            {:error, :valor_maior_que_divida}

          true ->
            Repo.insert(changeset)
        end

      _ ->
        {:error, changeset}
    end
  end

  def desfazer_pagamento(%Group{status: "encerrado"}, _user, _id), do: {:error, :encerrado}

  def desfazer_pagamento(%Group{} = grupo, %User{} = user, id) do
    pagamento = Repo.get_by(Payment, id: id, group_id: grupo.id)

    cond do
      pagamento == nil ->
        {:error, :not_found}

      pagamento.para_id != user.id ->
        {:error, :sem_permissao}

      true ->
        Repo.delete(pagamento)
    end
  end

  # Quanto `de_id` ainda pode pagar para `para_id`: o menor valor entre
  # o que um deve (saldo negativo) e o que o outro tem a receber (saldo positivo).
  defp divida_pendente(group_id, de_id, para_id) do
    deve = -Expenses.saldo_do_usuario(group_id, de_id)
    recebe = Expenses.saldo_do_usuario(group_id, para_id)

    if deve > 0 and recebe > 0 do
      min(deve, recebe)
    else
      0
    end
  end
end
