defmodule Backend.ExpensesTest do
  use Backend.DataCase, async: true

  import Backend.Fixtures
  alias Backend.Expenses

  setup do
    ana = user_fixture()
    bia = user_fixture()
    caio = user_fixture()
    grupo = ana |> group_fixture() |> join_fixture(bia) |> join_fixture(caio)
    %{ana: ana, bia: bia, caio: caio, grupo: grupo}
  end

  test "divisão igual distribui os centavos entre os participantes", c do
    {:ok, despesa} =
      Expenses.create_expense(c.grupo, %{
        "descricao" => "Pizza",
        "valor_centavos" => 1000,
        "pago_por_id" => c.ana.id,
        "participantes" => [
          %{"user_id" => c.ana.id},
          %{"user_id" => c.bia.id},
          %{"user_id" => c.caio.id}
        ]
      })

    assert despesa.tipo_divisao == "igual"
    assert despesa.participantes |> Enum.map(& &1.cota_centavos) |> Enum.sort() == [333, 333, 334]
  end

  test "divisão personalizada exige que a soma bata com o valor", c do
    attrs = %{
      "descricao" => "Mercado",
      "valor_centavos" => 1000,
      "pago_por_id" => c.ana.id,
      "tipo_divisao" => "personalizada",
      "participantes" => [
        %{"user_id" => c.ana.id, "cota_centavos" => 700},
        %{"user_id" => c.bia.id, "cota_centavos" => 200}
      ]
    }

    assert {:error, cs} = Expenses.create_expense(c.grupo, attrs)

    assert %{participantes: ["A soma dos valores por pessoa deve ser igual ao valor do item"]} =
             errors_on(cs)

    attrs = put_in(attrs, ["participantes", Access.at(1), "cota_centavos"], 300)
    assert {:ok, despesa} = Expenses.create_expense(c.grupo, attrs)
    assert despesa.participantes |> Enum.map(& &1.cota_centavos) |> Enum.sort() == [300, 700]
  end

  test "recusa participantes e pagador que não são membros", c do
    estranho = user_fixture()

    assert {:error, cs} =
             Expenses.create_expense(c.grupo, %{
               "descricao" => "Pizza",
               "valor_centavos" => 1000,
               "pago_por_id" => estranho.id,
               "participantes" => [%{"user_id" => c.ana.id}]
             })

    assert %{pago_por_id: [_]} = errors_on(cs)

    assert {:error, cs} =
             Expenses.create_expense(c.grupo, %{
               "descricao" => "Pizza",
               "valor_centavos" => 1000,
               "pago_por_id" => c.ana.id,
               "participantes" => [%{"user_id" => estranho.id}]
             })

    assert %{participantes: [_]} = errors_on(cs)
  end

  test "recusa item sem participantes, participante repetido ou valor inválido", c do
    base = %{"descricao" => "Pizza", "valor_centavos" => 1000, "pago_por_id" => c.ana.id}

    assert {:error, cs} = Expenses.create_expense(c.grupo, Map.put(base, "participantes", []))
    assert %{participantes: [_]} = errors_on(cs)

    repetido = [%{"user_id" => c.ana.id}, %{"user_id" => c.ana.id}]

    assert {:error, cs} =
             Expenses.create_expense(c.grupo, Map.put(base, "participantes", repetido))

    assert %{participantes: ["Participante repetido"]} = errors_on(cs)

    invalido =
      Map.merge(base, %{"valor_centavos" => 0, "participantes" => [%{"user_id" => c.ana.id}]})

    assert {:error, cs} = Expenses.create_expense(c.grupo, invalido)
    assert %{valor_centavos: [_]} = errors_on(cs)
  end

  test "saldos consideram quem pagou, quem consumiu e pagamentos registrados", c do
    expense_fixture(c.grupo, c.ana, [c.ana, c.bia, c.caio], 9000)
    expense_fixture(c.grupo, c.bia, [c.bia, c.caio], 2000)

    resumo = Expenses.resumo(c.grupo)
    saldos = Map.new(resumo.membros, &{&1.id, &1.saldo_centavos})

    assert saldos == %{c.ana.id => 6000, c.bia.id => -2000, c.caio.id => -4000}
    assert resumo.total_centavos == 11_000
    assert length(resumo.transferencias) == 2

    Repo.insert!(%Backend.Groups.Payment{
      group_id: c.grupo.id,
      de_id: c.caio.id,
      para_id: c.ana.id,
      valor_centavos: 4000
    })

    assert Expenses.saldo_do_usuario(c.grupo.id, c.caio.id) == 0

    assert Expenses.resumo(c.grupo).transferencias == [
             %{de_id: c.bia.id, para_id: c.ana.id, valor_centavos: 2000}
           ]
  end

  test "grupo encerrado não aceita itens", c do
    grupo = c.grupo |> Backend.Groups.Group.status_changeset("encerrado") |> Repo.update!()
    assert {:error, :encerrado} = Expenses.create_expense(grupo, %{})
  end

  test "recusa participantes em formato inválido", c do
    base = %{"descricao" => "Pizza", "valor_centavos" => 1000, "pago_por_id" => c.ana.id}

    for participantes <- [[c.ana.id], [%{"user_id" => "abc"}], "todos"] do
      assert {:error, cs} =
               Expenses.create_expense(c.grupo, Map.put(base, "participantes", participantes))

      assert %{participantes: [_]} = errors_on(cs)
    end
  end

  test "divisão personalizada recusa valor negativo ou ausente", c do
    attrs = %{
      "descricao" => "Mercado",
      "valor_centavos" => 1000,
      "pago_por_id" => c.ana.id,
      "tipo_divisao" => "personalizada",
      "participantes" => [
        %{"user_id" => c.ana.id, "cota_centavos" => 1100},
        %{"user_id" => c.bia.id, "cota_centavos" => -100}
      ]
    }

    assert {:error, cs} = Expenses.create_expense(c.grupo, attrs)
    assert %{participantes: ["Informe um valor válido para cada participante"]} = errors_on(cs)

    sem_cota = put_in(attrs, ["participantes"], [%{"user_id" => c.ana.id}])
    assert {:error, _} = Expenses.create_expense(c.grupo, sem_cota)
  end

  test "aceita chaves em átomo e guarda a data informada", c do
    assert {:ok, despesa} =
             Expenses.create_expense(c.grupo, %{
               descricao: "  Gelo  ",
               valor_centavos: 500,
               pago_por_id: c.ana.id,
               data: ~D[2026-01-15],
               participantes: [%{user_id: c.ana.id}]
             })

    assert despesa.descricao == "Gelo"
    assert despesa.data == ~D[2026-01-15]
    assert [%{user_id: id, cota_centavos: 500}] = despesa.participantes
    assert id == c.ana.id
  end

  test "delete_expense/2 remove o item e recusa item inexistente ou de outro grupo", c do
    despesa = expense_fixture(c.grupo, c.ana, [c.ana, c.bia])
    outro_grupo = group_fixture(c.ana)

    assert {:error, :not_found} = Expenses.delete_expense(outro_grupo, despesa.id)
    assert {:ok, _} = Expenses.delete_expense(c.grupo, despesa.id)
    assert {:error, :not_found} = Expenses.delete_expense(c.grupo, despesa.id)
    assert Expenses.list_group_expenses(c.grupo.id) == []
  end

  test "delete_expense/2 não altera grupo encerrado", c do
    grupo = c.grupo |> Backend.Groups.Group.status_changeset("encerrado") |> Repo.update!()
    assert {:error, :encerrado} = Expenses.delete_expense(grupo, 1)
  end

  test "grupo sem itens tem total zero e quem não é membro tem saldo zero", c do
    resumo = Expenses.resumo(c.grupo)
    assert resumo.total_centavos == 0
    assert resumo.transferencias == []
    assert Enum.all?(resumo.membros, &(&1.saldo_centavos == 0))
    assert Expenses.saldo_do_usuario(c.grupo.id, user_fixture().id) == 0
    assert Expenses.valores_do_grupo(c.grupo.id) == []
  end

  test "Participant.changeset/2 valida a cota" do
    alias Backend.Expenses.Participant

    assert %{user_id: [_], cota_centavos: [_]} =
             errors_on(Participant.changeset(%Participant{}, %{}))

    assert %{cota_centavos: [_]} =
             errors_on(Participant.changeset(%Participant{}, %{user_id: 1, cota_centavos: -1}))

    assert Participant.changeset(%Participant{}, %{user_id: 1, cota_centavos: 0}).valid?
  end
end
