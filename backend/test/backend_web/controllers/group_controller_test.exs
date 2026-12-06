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
end
