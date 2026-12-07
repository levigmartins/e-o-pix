defmodule Backend.Fixtures do
  def user_fixture(attrs \\ %{}) do
    n = System.unique_integer([:positive])

    {:ok, user} =
      attrs
      |> Enum.into(%{
        "nome" => "Usuário #{n}",
        "email" => "usuario#{n}@exemplo.com",
        "password" => "segredo123",
        "telefone" => "(31) 99999-0000",
        "chave_pix" => "usuario#{n}@exemplo.com"
      })
      |> Backend.Accounts.register_user()

    user
  end

  def group_fixture(user, attrs \\ %{}) do
    {:ok, group} = Backend.Groups.create_group(user, Enum.into(attrs, %{"nome" => "Viagem"}))
    group
  end

  # Coloca `user` no grupo e devolve o grupo com a lista de membros atualizada.
  def join_fixture(group, user) do
    {:ok, group} = Backend.Groups.join_by_code(user, group.codigo_convite)
    group
  end

  # Despesa dividida igualmente entre `participantes`, paga por `pagador`.
  def expense_fixture(group, pagador, participantes, valor_centavos \\ 10_000) do
    {:ok, despesa} =
      Backend.Expenses.create_expense(group, %{
        "descricao" => "Pizza",
        "categoria" => "Alimentação",
        "data" => "2026-12-01",
        "valor_centavos" => valor_centavos,
        "pago_por_id" => pagador.id,
        "tipo_divisao" => "igual",
        "participantes" => Enum.map(participantes, fn user -> %{"user_id" => user.id} end)
      })

    despesa
  end
end
