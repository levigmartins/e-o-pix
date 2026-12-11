defmodule BackendWeb.ExpenseControllerTest do
  use BackendWeb.ConnCase, async: true

  import Backend.Fixtures

  defp logar(user), do: Plug.Test.init_test_session(build_conn(), user_id: user.id)

  setup do
    ana = user_fixture()
    bia = user_fixture()
    grupo = ana |> group_fixture() |> join_fixture(bia)
    %{ana: ana, bia: bia, grupo: grupo}
  end

  test "criar, listar, ver saldos e excluir", %{ana: ana, bia: bia, grupo: grupo} do
    BackendWeb.Endpoint.subscribe("grupo:#{grupo.id}")

    resp =
      ana
      |> logar()
      |> post(~p"/api/grupos/#{grupo.id}/despesas", %{
        descricao: "Pizza",
        categoria: "Alimentação",
        data: "2026-12-05",
        valor_centavos: 9000,
        pago_por_id: ana.id,
        participantes: [%{user_id: ana.id}, %{user_id: bia.id}]
      })
      |> json_response(201)

    id = resp["despesa"]["id"]
    assert resp["despesa"]["data"] == "2026-12-05"

    assert_receive %Phoenix.Socket.Broadcast{
      event: "despesas_atualizadas",
      payload: %{despesas: [_]}
    }

    assert %{"despesas" => [%{"id" => ^id}], "saldos" => saldos} =
             bia |> logar() |> get(~p"/api/grupos/#{grupo.id}/despesas") |> json_response(200)

    assert saldos["transferencias"] == [
             %{"de_id" => bia.id, "para_id" => ana.id, "valor_centavos" => 4500}
           ]

    assert %{"grupos" => [%{"saldo_centavos" => -4500}]} =
             bia |> logar() |> get(~p"/api/grupos") |> json_response(200)

    assert bia
           |> logar()
           |> delete(~p"/api/grupos/#{grupo.id}/despesas/#{id}")
           |> json_response(200)

    assert_receive %Phoenix.Socket.Broadcast{
      event: "despesas_atualizadas",
      payload: %{despesas: []}
    }
  end

  test "erros de validação", %{ana: ana, grupo: grupo} do
    assert %{"errors" => %{"participantes" => _}} =
             ana
             |> logar()
             |> post(~p"/api/grupos/#{grupo.id}/despesas", %{
               descricao: "Pizza",
               valor_centavos: 100,
               pago_por_id: ana.id,
               participantes: []
             })
             |> json_response(422)
  end

  test "quem não é membro não acessa o grupo", %{grupo: grupo} do
    estranho = user_fixture()
    assert estranho |> logar() |> get(~p"/api/grupos/#{grupo.id}/despesas") |> json_response(404)
    assert estranho |> logar() |> get(~p"/api/grupos/#{grupo.id}/saldos") |> json_response(404)
  end

  test "token do socket exige login", %{ana: ana} do
    assert build_conn() |> get(~p"/api/socket-token") |> json_response(401)
    assert %{"token" => _} = ana |> logar() |> get(~p"/api/socket-token") |> json_response(200)
  end

  test "saldos do grupo", %{ana: ana, bia: bia, grupo: grupo} do
    expense_fixture(grupo, ana, [ana, bia], 1000)

    assert %{"saldos" => %{"total_centavos" => 1000, "transferencias" => [transferencia]}} =
             ana |> logar() |> get(~p"/api/grupos/#{grupo.id}/saldos") |> json_response(200)

    assert transferencia == %{"de_id" => bia.id, "para_id" => ana.id, "valor_centavos" => 500}
  end

  test "excluir item inexistente ou com id inválido", %{ana: ana, grupo: grupo} do
    assert %{"error" => "Despesa não encontrada"} =
             ana
             |> logar()
             |> delete(~p"/api/grupos/#{grupo.id}/despesas/999999")
             |> json_response(404)

    assert ana
           |> logar()
           |> delete(~p"/api/grupos/#{grupo.id}/despesas/abc")
           |> json_response(404)

    assert ana |> logar() |> get(~p"/api/grupos/abc/despesas") |> json_response(404)
  end

  test "grupo encerrado não aceita criar nem excluir itens", %{ana: ana, grupo: grupo} do
    despesa = expense_fixture(grupo, ana, [ana])
    grupo |> Backend.Groups.Group.status_changeset("encerrado") |> Backend.Repo.update!()

    assert %{"error" => "Este grupo já foi encerrado"} =
             ana
             |> logar()
             |> post(~p"/api/grupos/#{grupo.id}/despesas", %{
               descricao: "X",
               valor_centavos: 100,
               pago_por_id: ana.id,
               participantes: [%{user_id: ana.id}]
             })
             |> json_response(422)

    assert %{"error" => "Este grupo já foi encerrado"} =
             ana
             |> logar()
             |> delete(~p"/api/grupos/#{grupo.id}/despesas/#{despesa.id}")
             |> json_response(422)
  end
end
