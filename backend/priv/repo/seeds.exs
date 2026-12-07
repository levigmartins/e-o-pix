# Dados de exemplo para a apresentação. Rode com:
#
#     mix run priv/repo/seeds.exs
#
# (o `mix ecto.setup` já executa este arquivo). Todas as contas usam a
# senha "senha123".

alias Backend.{Accounts, Expenses, Groups, Payments, Repo}
alias Backend.Accounts.User

if Repo.get_by(User, email: "ana@exemplo.com") do
  IO.puts("Seeds já aplicados, nada a fazer.")
else
  criar_usuario = fn nome, email, telefone ->
    {:ok, user} =
      Accounts.register_user(%{
        "nome" => nome,
        "email" => email,
        "password" => "senha123",
        "telefone" => telefone,
        "chave_pix" => email
      })

    user
  end

  criar_despesa = fn grupo, descricao, categoria, valor_centavos, pagador, participantes ->
    {:ok, despesa} =
      Expenses.create_expense(grupo, %{
        "descricao" => descricao,
        "categoria" => categoria,
        "data" => Date.to_iso8601(Date.utc_today()),
        "valor_centavos" => valor_centavos,
        "pago_por_id" => pagador.id,
        "tipo_divisao" => "igual",
        "participantes" => Enum.map(participantes, fn user -> %{"user_id" => user.id} end)
      })

    despesa
  end

  ana = criar_usuario.("Ana Souza", "ana@exemplo.com", "(31) 99999-0001")
  bruno = criar_usuario.("Bruno Lima", "bruno@exemplo.com", "(31) 99999-0002")
  carla = criar_usuario.("Carla Dias", "carla@exemplo.com", "(31) 99999-0003")

  # Grupo ativo, com dívidas em aberto.
  {:ok, republica} =
    Groups.create_group(ana, %{"nome" => "República", "descricao" => "Contas da casa"})

  {:ok, _} = Groups.join_by_code(bruno, republica.codigo_convite)
  {:ok, republica} = Groups.join_by_code(carla, republica.codigo_convite)

  criar_despesa.(republica, "Mercado do mês", "Alimentação", 45_000, ana, [ana, bruno, carla])
  criar_despesa.(republica, "Internet", "Outros", 12_000, bruno, [ana, bruno, carla])
  criar_despesa.(republica, "Pizza de sábado", "Alimentação", 9_000, carla, [ana, carla])

  # Grupo já quitado e encerrado, para aparecer no histórico.
  {:ok, churrasco} =
    Groups.create_group(ana, %{"nome" => "Churrasco de novembro", "descricao" => "Sítio"})

  {:ok, churrasco} = Groups.join_by_code(bruno, churrasco.codigo_convite)

  criar_despesa.(churrasco, "Carne e carvão", "Alimentação", 20_000, ana, [ana, bruno])

  {:ok, _} =
    Payments.registrar_pagamento(churrasco, ana, %{
      "de_id" => bruno.id,
      "para_id" => ana.id,
      "valor_centavos" => 10_000
    })

  {:ok, _} = Groups.encerrar_grupo(churrasco, ana)

  IO.puts("Seeds aplicados: ana@exemplo.com, bruno@exemplo.com e carla@exemplo.com (senha123).")
end
