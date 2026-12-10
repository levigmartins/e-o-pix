defmodule BackendWeb.AuthControllerTest do
  use BackendWeb.ConnCase, async: true

  import Backend.Fixtures

  @cadastro %{
    nome: "Ana",
    email: "ana.auth@exemplo.com",
    password: "segredo123",
    chave_pix: "ana.auth@exemplo.com"
  }

  test "cadastro abre a sessão do usuário", %{conn: conn} do
    conn = post(conn, ~p"/api/auth/register", @cadastro)
    assert %{"user" => %{"email" => "ana.auth@exemplo.com"}} = json_response(conn, 201)

    assert %{"user" => %{"nome" => "Ana", "membro_desde" => _}} =
             conn |> recycle() |> get(~p"/api/me") |> json_response(200)
  end

  test "cadastro inválido devolve os erros", %{conn: conn} do
    assert %{"errors" => %{"email" => _, "password" => _}} =
             conn
             |> post(~p"/api/auth/register", %{@cadastro | email: "x", password: "1"})
             |> json_response(422)
  end

  test "login, consulta e logout", %{conn: conn} do
    user = user_fixture(%{"email" => "login.auth@exemplo.com"})

    conn =
      post(conn, ~p"/api/auth/login", %{email: "login.auth@exemplo.com", password: "segredo123"})

    assert %{"user" => %{"id" => id}} = json_response(conn, 200)
    assert id == user.id

    conn = conn |> recycle() |> post(~p"/api/auth/logout")
    assert %{"ok" => true} = json_response(conn, 200)

    assert conn |> recycle() |> get(~p"/api/me") |> json_response(401)
  end

  test "login com senha errada", %{conn: conn} do
    user_fixture(%{"email" => "errada.auth@exemplo.com"})

    assert %{"error" => "Credenciais inválidas"} =
             conn
             |> post(~p"/api/auth/login", %{email: "errada.auth@exemplo.com", password: "x"})
             |> json_response(401)
  end

  test "login sem os campos obrigatórios", %{conn: conn} do
    assert_error_sent 400, fn -> post(conn, ~p"/api/auth/login", %{}) end
  end

  test "editar perfil com dados inválidos", %{conn: conn} do
    user = user_fixture()

    assert %{"errors" => %{"email" => _}} =
             conn
             |> Plug.Test.init_test_session(user_id: user.id)
             |> put(~p"/api/me", %{email: "invalido"})
             |> json_response(422)
  end

  test "sessão de usuário que não existe mais não autentica", %{conn: conn} do
    assert conn
           |> Plug.Test.init_test_session(user_id: -1)
           |> get(~p"/api/me")
           |> json_response(401)
  end
end
