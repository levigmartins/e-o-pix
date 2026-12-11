defmodule BackendWeb.PageControllerTest do
  use BackendWeb.ConnCase, async: true

  test "GET / redireciona para o login", %{conn: conn} do
    assert conn |> get(~p"/") |> redirected_to() == "/login.html"
  end
end
