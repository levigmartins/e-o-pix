defmodule BackendWeb.PaymentControllerTest do
  use BackendWeb.ConnCase, async: true

  import Backend.Fixtures

  defp logar(conn, user), do: Plug.Test.init_test_session(conn, user_id: user.id)

  # Bruno deve R$ 50,00 para Ana.
  setup do
    ana = user_fixture(%{"nome" => "Ana", "chave_pix" => "ana@exemplo.com"})
    bruno = user_fixture(%{"nome" => "Bruno"})
    grupo = ana |> group_fixture() |> join_fixture(bruno)
    expense_fixture(grupo, ana, [ana, bruno], 10_000)

    %{ana: ana, bruno: bruno, grupo: grupo}
  end

  test "rotas exigem login e só atendem membros", %{conn: conn, grupo: grupo} do
    assert conn |> get(~p"/api/grupos/#{grupo.id}/pagamentos") |> json_response(401)

    assert build_conn()
           |> logar(user_fixture())
           |> get(~p"/api/grupos/#{grupo.id}/pagamentos")
           |> json_response(404)
  end

  test "registrar, listar e desfazer", %{conn: conn, ana: ana, bruno: bruno, grupo: grupo} do
    params = %{de_id: bruno.id, para_id: ana.id, valor_centavos: 5000}

    assert %{"error" => _} =
             conn
             |> logar(bruno)
             |> post(~p"/api/grupos/#{grupo.id}/pagamentos", params)
             |> json_response(403)

    assert %{"pagamento" => %{"id" => id, "de_nome" => "Bruno", "para_nome" => "Ana"}} =
             build_conn()
             |> logar(ana)
             |> post(~p"/api/grupos/#{grupo.id}/pagamentos", params)
             |> json_response(201)

    assert %{"pagamentos" => [%{"id" => ^id, "valor_centavos" => 5000, "pago_em" => _}]} =
             build_conn()
             |> logar(bruno)
             |> get(~p"/api/grupos/#{grupo.id}/pagamentos")
             |> json_response(200)

    # O estado do grupo já reflete o pagamento e mostra a chave Pix aos membros.
    assert %{"saldos" => saldos, "pagamentos" => [%{"id" => ^id}]} =
             build_conn()
             |> logar(bruno)
             |> get(~p"/api/grupos/#{grupo.id}/despesas")
             |> json_response(200)

    assert saldos["transferencias"] == []
    assert Enum.find(saldos["membros"], &(&1["id"] == ana.id))["chave_pix"] == "ana@exemplo.com"

    assert build_conn()
           |> logar(bruno)
           |> delete(~p"/api/grupos/#{grupo.id}/pagamentos/#{id}")
           |> json_response(403)

    assert %{"ok" => true} =
             build_conn()
             |> logar(ana)
             |> delete(~p"/api/grupos/#{grupo.id}/pagamentos/#{id}")
             |> json_response(200)

    assert build_conn()
           |> logar(ana)
           |> delete(~p"/api/grupos/#{grupo.id}/pagamentos/#{id}")
           |> json_response(404)

    assert build_conn()
           |> logar(ana)
           |> delete(~p"/api/grupos/#{grupo.id}/pagamentos/abc")
           |> json_response(404)
  end

  test "valor inválido devolve 422", %{conn: conn, ana: ana, bruno: bruno, grupo: grupo} do
    assert %{"errors" => %{"valor_centavos" => _}} =
             conn
             |> logar(ana)
             |> post(~p"/api/grupos/#{grupo.id}/pagamentos", %{
               de_id: bruno.id,
               para_id: ana.id,
               valor_centavos: -1
             })
             |> json_response(422)

    assert %{"error" => "O valor é maior que a dívida pendente"} =
             build_conn()
             |> logar(ana)
             |> post(~p"/api/grupos/#{grupo.id}/pagamentos", %{
               de_id: bruno.id,
               para_id: ana.id,
               valor_centavos: 9999
             })
             |> json_response(422)
  end

  test "mensagens para pagamento recusado", %{conn: conn, ana: ana, bruno: bruno, grupo: grupo} do
    estranho = user_fixture()
    url = ~p"/api/grupos/#{grupo.id}/pagamentos"

    assert %{"error" => "Pagador e recebedor devem ser diferentes"} =
             conn
             |> logar(ana)
             |> post(url, %{de_id: ana.id, para_id: ana.id, valor_centavos: 100})
             |> json_response(422)

    assert %{"error" => "Pagador e recebedor precisam ser membros do grupo"} =
             build_conn()
             |> logar(ana)
             |> post(url, %{de_id: estranho.id, para_id: ana.id, valor_centavos: 100})
             |> json_response(422)

    assert build_conn() |> logar(ana) |> delete("#{url}/abc") |> json_response(404)

    grupo |> Backend.Groups.Group.status_changeset("encerrado") |> Backend.Repo.update!()

    assert %{"error" => "Este grupo já foi encerrado"} =
             build_conn()
             |> logar(ana)
             |> post(url, %{de_id: bruno.id, para_id: ana.id, valor_centavos: 100})
             |> json_response(422)
  end

  test "PaymentJSON mostra nome vazio para quem não está mais no grupo" do
    pagamento = %Backend.Groups.Payment{id: 1, de_id: 10, para_id: 20, valor_centavos: 100}

    assert %{de_nome: nil, para_nome: nil} =
             BackendWeb.PaymentJSON.pagamento(pagamento, %{membros: []})
  end
end
