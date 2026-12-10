defmodule BackendWeb.GroupChannelTest do
  use BackendWeb.ChannelCase, async: true

  import Backend.Fixtures

  defp conectar(user) do
    token = Phoenix.Token.sign(BackendWeb.Endpoint, "usuario socket", user.id)
    connect(BackendWeb.UserSocket, %{"token" => token})
  end

  test "membro entra no canal do grupo e recebe atualizações" do
    ana = user_fixture()
    grupo = group_fixture(ana)

    {:ok, socket} = conectar(ana)
    {:ok, _, _socket} = subscribe_and_join(socket, "grupo:#{grupo.id}", %{})

    bia = user_fixture()

    Plug.Test.init_test_session(Phoenix.ConnTest.build_conn(), user_id: bia.id)
    |> Phoenix.ConnTest.dispatch(BackendWeb.Endpoint, :post, "/api/grupos/entrar", %{
      codigo: grupo.codigo_convite
    })

    assert_push "membros_atualizados", %{grupo: %{membros: membros}}
    assert length(membros) == 2
  end

  test "quem não é membro não entra no canal" do
    grupo = group_fixture(user_fixture())
    {:ok, socket} = conectar(user_fixture())

    assert {:error, %{reason: "nao autorizado"}} =
             subscribe_and_join(socket, "grupo:#{grupo.id}", %{})
  end

  test "token inválido não conecta" do
    assert :error = connect(BackendWeb.UserSocket, %{"token" => "invalido"})
    assert :error = connect(BackendWeb.UserSocket, %{})
  end
end
