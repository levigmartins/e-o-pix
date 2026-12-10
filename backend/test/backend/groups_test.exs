defmodule Backend.GroupsTest do
  use Backend.DataCase, async: true

  import Backend.Fixtures
  alias Backend.Groups

  test "create_group/2 gera código e adiciona o criador como membro" do
    user = user_fixture()
    assert {:ok, grupo} = Groups.create_group(user, %{"nome" => "  República  "})
    assert grupo.nome == "República"
    assert grupo.status == "ativo"
    assert grupo.codigo_convite =~ ~r/^[A-HJKMNP-Z2-9]{6}$/
    assert [%{id: id}] = grupo.membros
    assert id == user.id
  end

  test "create_group/2 exige nome" do
    assert {:error, cs} = Groups.create_group(user_fixture(), %{"nome" => " "})
    assert %{nome: [_]} = errors_on(cs)
  end

  test "join_by_code/2 aceita código sem diferenciar maiúsculas e é idempotente" do
    dono = user_fixture()
    outro = user_fixture()
    grupo = group_fixture(dono)

    codigo = " " <> String.downcase(grupo.codigo_convite)
    assert {:ok, g} = Groups.join_by_code(outro, codigo)
    assert length(g.membros) == 2
    assert {:ok, g} = Groups.join_by_code(outro, grupo.codigo_convite)
    assert length(g.membros) == 2
  end

  test "join_by_code/2 recusa código inexistente e grupo encerrado" do
    user = user_fixture()
    assert {:error, :not_found} = Groups.join_by_code(user, "XXXXXX")

    grupo = group_fixture(user_fixture())
    grupo |> Backend.Groups.Group.status_changeset("encerrado") |> Repo.update!()
    assert {:error, :encerrado} = Groups.join_by_code(user, grupo.codigo_convite)
  end

  describe "encerrar_grupo/2" do
    setup do
      ana = user_fixture(%{"nome" => "Ana"})
      bruno = user_fixture(%{"nome" => "Bruno"})
      grupo = ana |> group_fixture() |> join_fixture(bruno)

      %{ana: ana, bruno: bruno, grupo: grupo}
    end

    test "só quem criou o grupo pode encerrar", %{bruno: bruno, grupo: grupo} do
      assert {:error, :sem_permissao} = Groups.encerrar_grupo(grupo, bruno)
      assert Repo.get!(Backend.Groups.Group, grupo.id).status == "ativo"
    end

    test "não encerra com dívidas pendentes", %{ana: ana, bruno: bruno, grupo: grupo} do
      expense_fixture(grupo, ana, [ana, bruno], 10_000)
      assert {:error, :pendencias} = Groups.encerrar_grupo(grupo, ana)

      pagamento = %{"de_id" => bruno.id, "para_id" => ana.id, "valor_centavos" => 5000}
      assert {:ok, _} = Backend.Payments.registrar_pagamento(grupo, ana, pagamento)

      assert {:ok, encerrado} = Groups.encerrar_grupo(grupo, ana)
      assert encerrado.status == "encerrado"
      assert %DateTime{} = encerrado.encerrado_em
    end

    test "grupo encerrado bloqueia novos itens, novos membros e novo encerramento", ctx do
      %{ana: ana, grupo: grupo} = ctx
      despesa = expense_fixture(grupo, ana, [ana], 3000)

      assert {:ok, encerrado} = Groups.encerrar_grupo(grupo, ana)
      assert {:error, :encerrado} = Groups.encerrar_grupo(encerrado, ana)
      assert {:error, :encerrado} = Groups.join_by_code(user_fixture(), grupo.codigo_convite)
      assert {:error, :encerrado} = Backend.Expenses.create_expense(encerrado, %{})
      assert {:error, :encerrado} = Backend.Expenses.delete_expense(encerrado, despesa.id)
    end
  end

  test "historico/1 resume a participação e lista os grupos encerrados" do
    ana = user_fixture(%{"nome" => "Ana"})
    bruno = user_fixture(%{"nome" => "Bruno"})

    ativo = group_fixture(ana, %{"nome" => "República"})
    expense_fixture(ativo, ana, [ana], 2500)

    churrasco = ana |> group_fixture(%{"nome" => "Churrasco"}) |> join_fixture(bruno)
    expense_fixture(churrasco, ana, [ana], 4000)
    expense_fixture(churrasco, bruno, [bruno], 6000)
    {:ok, _} = Groups.encerrar_grupo(churrasco, ana)

    historico = Groups.historico(ana)

    assert historico.grupos_participados == 2
    assert historico.despesas_registradas == 3
    assert historico.total_dividido_centavos == 12_500

    assert [%{grupo: grupo, qtd_despesas: 2, total_centavos: 10_000}] = historico.encerrados
    assert grupo.id == churrasco.id
    assert length(grupo.membros) == 2
    assert %DateTime{} = grupo.encerrado_em

    assert %{grupos_participados: 1, despesas_registradas: 2, encerrados: [_]} =
             Groups.historico(bruno)
  end

  test "get_user_group/2 e list_user_groups/1 só mostram grupos do membro" do
    dono = user_fixture()
    estranho = user_fixture()
    grupo = group_fixture(dono)

    assert Groups.get_user_group(dono, grupo.id).id == grupo.id
    assert Groups.get_user_group(estranho, grupo.id) == nil
    assert [%{id: id}] = Groups.list_user_groups(dono)
    assert id == grupo.id
    assert Groups.list_user_groups(estranho) == []
  end

  test "join_by_code/2 recusa código ausente" do
    assert {:error, :not_found} = Groups.join_by_code(user_fixture(), nil)
  end

  test "Group.status_changeset/2 só grava a data ao encerrar e valida o status" do
    grupo = group_fixture(user_fixture())

    ativo = Backend.Groups.Group.status_changeset(grupo, "ativo")
    assert ativo.valid?
    refute Ecto.Changeset.get_change(ativo, :encerrado_em)

    encerrado = Backend.Groups.Group.status_changeset(grupo, "encerrado")
    assert %DateTime{} = Ecto.Changeset.get_change(encerrado, :encerrado_em)

    invalido = Backend.Groups.Group.status_changeset(grupo, "arquivado")
    assert %{status: [_]} = errors_on(invalido)
  end

  test "create_group/2 valida o tamanho do nome e da descrição" do
    assert {:error, cs} =
             Groups.create_group(user_fixture(), %{
               "nome" => String.duplicate("a", 81),
               "descricao" => String.duplicate("b", 501)
             })

    assert %{nome: [_], descricao: [_]} = errors_on(cs)
  end

  test "Payment.changeset/2 respeita as regras do banco" do
    alias Backend.Groups.Payment

    ana = user_fixture()
    grupo = group_fixture(ana)

    assert %{group_id: [_], de_id: [_], para_id: [_], valor_centavos: [_]} =
             errors_on(Payment.changeset(%Payment{}, %{}))

    assert {:error, cs} =
             %Payment{}
             |> Payment.changeset(%{
               group_id: grupo.id,
               de_id: ana.id,
               para_id: ana.id,
               valor_centavos: 100
             })
             |> Repo.insert()

    assert %{para_id: ["Pagador e recebedor devem ser diferentes"]} = errors_on(cs)
  end
end
