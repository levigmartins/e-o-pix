defmodule Backend.PaymentsTest do
  use Backend.DataCase, async: true

  import Backend.Fixtures
  alias Backend.{Expenses, Groups, Payments}

  # Ana criou o grupo e pagou R$ 100,00 divididos com Bruno:
  # Bruno deve R$ 50,00 para Ana.
  setup do
    ana = user_fixture(%{"nome" => "Ana"})
    bruno = user_fixture(%{"nome" => "Bruno"})
    grupo = ana |> group_fixture() |> join_fixture(bruno)
    expense_fixture(grupo, ana, [ana, bruno], 10_000)

    %{ana: ana, bruno: bruno, grupo: grupo}
  end

  defp attrs(de, para, valor) do
    %{"de_id" => de.id, "para_id" => para.id, "valor_centavos" => valor}
  end

  test "registrar_pagamento/3 zera o saldo e a transferência some do resumo", ctx do
    %{ana: ana, bruno: bruno, grupo: grupo} = ctx

    assert [%{de_id: de, para_id: para, valor_centavos: 5000}] =
             Expenses.resumo(grupo).transferencias

    assert de == bruno.id
    assert para == ana.id

    assert {:ok, pagamento} = Payments.registrar_pagamento(grupo, ana, attrs(bruno, ana, 5000))
    assert pagamento.group_id == grupo.id

    assert Expenses.resumo(grupo).transferencias == []
    assert Expenses.saldo_do_usuario(grupo.id, ana.id) == 0
    assert Expenses.saldo_do_usuario(grupo.id, bruno.id) == 0
    assert [%{id: id}] = Payments.list_group_payments(grupo.id)
    assert id == pagamento.id
  end

  test "registrar_pagamento/3 aceita pagamento parcial", ctx do
    %{ana: ana, bruno: bruno, grupo: grupo} = ctx

    assert {:ok, _} = Payments.registrar_pagamento(grupo, ana, attrs(bruno, ana, 2000))
    assert [%{valor_centavos: 3000}] = Expenses.resumo(grupo).transferencias
  end

  test "só quem recebe pode confirmar o pagamento", ctx do
    %{ana: ana, bruno: bruno, grupo: grupo} = ctx

    assert {:error, :sem_permissao} =
             Payments.registrar_pagamento(grupo, bruno, attrs(bruno, ana, 5000))

    assert Payments.list_group_payments(grupo.id) == []
  end

  test "registrar_pagamento/3 recusa valor inválido ou maior que a dívida", ctx do
    %{ana: ana, bruno: bruno, grupo: grupo} = ctx

    assert {:error, %Ecto.Changeset{} = cs} =
             Payments.registrar_pagamento(grupo, ana, attrs(bruno, ana, 0))

    assert %{valor_centavos: [_]} = errors_on(cs)

    assert {:error, %Ecto.Changeset{} = cs} = Payments.registrar_pagamento(grupo, ana, %{})
    assert %{de_id: [_], para_id: [_], valor_centavos: [_]} = errors_on(cs)

    assert {:error, :valor_maior_que_divida} =
             Payments.registrar_pagamento(grupo, ana, attrs(bruno, ana, 5001))

    # Ana não deve nada para Bruno.
    assert {:error, :valor_maior_que_divida} =
             Payments.registrar_pagamento(grupo, bruno, attrs(ana, bruno, 100))
  end

  test "registrar_pagamento/3 recusa quem não é membro e pagamento para si mesmo", ctx do
    %{ana: ana, grupo: grupo} = ctx
    estranho = user_fixture()

    assert {:error, :nao_membro} =
             Payments.registrar_pagamento(grupo, ana, attrs(estranho, ana, 5000))

    assert {:error, :mesma_pessoa} =
             Payments.registrar_pagamento(grupo, ana, attrs(ana, ana, 5000))
  end

  test "registrar_pagamento/3 ignora group_id enviado pelo cliente", ctx do
    %{ana: ana, bruno: bruno, grupo: grupo} = ctx
    outro_grupo = group_fixture(ana)

    params = Map.put(attrs(bruno, ana, 5000), "group_id", outro_grupo.id)

    assert {:ok, pagamento} = Payments.registrar_pagamento(grupo, ana, params)
    assert pagamento.group_id == grupo.id
  end

  test "desfazer_pagamento/3 devolve a dívida", ctx do
    %{ana: ana, bruno: bruno, grupo: grupo} = ctx
    {:ok, pagamento} = Payments.registrar_pagamento(grupo, ana, attrs(bruno, ana, 5000))

    assert {:error, :sem_permissao} = Payments.desfazer_pagamento(grupo, bruno, pagamento.id)
    assert {:ok, _} = Payments.desfazer_pagamento(grupo, ana, pagamento.id)

    assert [%{valor_centavos: 5000}] = Expenses.resumo(grupo).transferencias
    assert {:error, :not_found} = Payments.desfazer_pagamento(grupo, ana, pagamento.id)
  end

  test "desfazer_pagamento/3 não alcança pagamento de outro grupo", ctx do
    %{ana: ana, bruno: bruno, grupo: grupo} = ctx
    {:ok, pagamento} = Payments.registrar_pagamento(grupo, ana, attrs(bruno, ana, 5000))
    outro_grupo = group_fixture(ana)

    assert {:error, :not_found} = Payments.desfazer_pagamento(outro_grupo, ana, pagamento.id)
  end

  test "grupo encerrado não aceita registrar nem desfazer pagamento", ctx do
    %{ana: ana, bruno: bruno, grupo: grupo} = ctx
    {:ok, pagamento} = Payments.registrar_pagamento(grupo, ana, attrs(bruno, ana, 5000))
    {:ok, encerrado} = Groups.encerrar_grupo(grupo, ana)

    assert {:error, :encerrado} =
             Payments.registrar_pagamento(encerrado, ana, attrs(bruno, ana, 100))

    assert {:error, :encerrado} = Payments.desfazer_pagamento(encerrado, ana, pagamento.id)
  end
end
