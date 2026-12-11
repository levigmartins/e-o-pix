defmodule BackendWeb.GroupControllerTest do
  use BackendWeb.ConnCase, async: true

  import Backend.Fixtures

  defp logar(conn, user), do: Plug.Test.init_test_session(conn, user_id: user.id)

  test "rotas exigem login", %{conn: conn} do
    assert conn |> get(~p"/api/grupos") |> json_response(401)
  end

  test "criar, listar, ver e entrar por código", %{conn: conn} do
    dono = user_fixture()
    outro = user_fixture()

    resp =
      conn
      |> logar(dono)
      |> post(~p"/api/grupos", %{nome: "Churrasco", descricao: "Sábado"})
      |> json_response(201)

    %{"id" => id, "codigo_convite" => codigo} = resp["grupo"]

    assert %{"grupos" => [%{"id" => ^id}]} =
             build_conn() |> logar(dono) |> get(~p"/api/grupos") |> json_response(200)

    assert build_conn() |> logar(outro) |> get(~p"/api/grupos/#{id}") |> json_response(404)

    assert %{"grupo" => %{"membros" => membros}} =
             build_conn()
             |> logar(outro)
             |> post(~p"/api/grupos/entrar", %{codigo: codigo})
             |> json_response(200)

    assert length(membros) == 2
    assert build_conn() |> logar(outro) |> get(~p"/api/grupos/#{id}") |> json_response(200)
  end

  test "erros de validação e código inválido", %{conn: conn} do
    user = user_fixture()

    assert %{"errors" => %{"nome" => _}} =
             conn |> logar(user) |> post(~p"/api/grupos", %{nome: ""}) |> json_response(422)

    assert %{"error" => "Código de convite inválido"} =
             build_conn()
             |> logar(user)
             |> post(~p"/api/grupos/entrar", %{codigo: "NAOEXI"})
             |> json_response(404)

    assert build_conn() |> logar(user) |> get(~p"/api/grupos/abc") |> json_response(404)
  end

  test "encerrar grupo e consultar o histórico", %{conn: conn} do
    ana = user_fixture(%{"nome" => "Ana"})
    bruno = user_fixture(%{"nome" => "Bruno"})
    grupo = ana |> group_fixture(%{"nome" => "Churrasco"}) |> join_fixture(bruno)
    expense_fixture(grupo, ana, [ana, bruno], 10_000)
    id = grupo.id

    assert conn |> logar(bruno) |> post(~p"/api/grupos/#{id}/encerrar") |> json_response(403)

    assert %{"error" => "Ainda há dívidas pendentes neste grupo"} =
             build_conn()
             |> logar(ana)
             |> post(~p"/api/grupos/#{id}/encerrar")
             |> json_response(422)

    assert build_conn()
           |> logar(ana)
           |> post(~p"/api/grupos/#{id}/pagamentos", %{
             de_id: bruno.id,
             para_id: ana.id,
             valor_centavos: 5000
           })
           |> json_response(201)

    assert %{"grupo" => %{"status" => "encerrado", "encerrado_em" => encerrado_em}} =
             build_conn()
             |> logar(ana)
             |> post(~p"/api/grupos/#{id}/encerrar")
             |> json_response(200)

    assert is_binary(encerrado_em)

    assert build_conn()
           |> logar(ana)
           |> post(~p"/api/grupos/#{id}/encerrar")
           |> json_response(422)

    assert build_conn()
           |> logar(user_fixture())
           |> post(~p"/api/grupos/#{id}/encerrar")
           |> json_response(404)

    # O extrato continua disponível depois do encerramento.
    assert %{"despesas" => [_]} =
             build_conn()
             |> logar(bruno)
             |> get(~p"/api/grupos/#{id}/despesas")
             |> json_response(200)

    assert %{
             "resumo" => %{
               "grupos_participados" => 1,
               "despesas_registradas" => 1,
               "total_dividido_centavos" => 10_000
             },
             "encerrados" => [
               %{
                 "id" => ^id,
                 "nome" => "Churrasco",
                 "qtd_membros" => 2,
                 "total_centavos" => 10_000
               }
             ]
           } = build_conn() |> logar(bruno) |> get(~p"/api/historico") |> json_response(200)
  end

  test "editar o próprio perfil", %{conn: conn} do
    user = user_fixture()

    assert %{"user" => %{"nome" => "Novo Nome", "chave_pix" => "nova-chave", "membro_desde" => _}} =
             conn
             |> logar(user)
             |> put(~p"/api/me", %{
               nome: "Novo Nome",
               email: user.email,
               telefone: "(31) 98888-7777",
               chave_pix: "nova-chave",
               password_hash: "tentativa"
             })
             |> json_response(200)

    assert Backend.Accounts.get_user(user.id).password_hash == user.password_hash

    assert %{"errors" => %{"nome" => _}} =
             build_conn() |> logar(user) |> put(~p"/api/me", %{nome: ""}) |> json_response(422)
  end

  test "não entra por código em grupo encerrado", %{conn: conn} do
    grupo = group_fixture(user_fixture())
    grupo |> Backend.Groups.Group.status_changeset("encerrado") |> Backend.Repo.update!()

    assert %{"error" => "Este grupo já foi encerrado"} =
             conn
             |> logar(user_fixture())
             |> post(~p"/api/grupos/entrar", %{codigo: grupo.codigo_convite})
             |> json_response(422)
  end

  test "encerrar grupo já encerrado ou de quem não é membro", %{conn: conn} do
    ana = user_fixture()
    grupo = group_fixture(ana)
    grupo |> Backend.Groups.Group.status_changeset("encerrado") |> Backend.Repo.update!()

    assert %{"error" => "Este grupo já foi encerrado"} =
             conn
             |> logar(ana)
             |> post(~p"/api/grupos/#{grupo.id}/encerrar")
             |> json_response(422)

    assert build_conn()
           |> logar(user_fixture())
           |> post(~p"/api/grupos/#{grupo.id}/encerrar")
           |> json_response(404)
  end
end
