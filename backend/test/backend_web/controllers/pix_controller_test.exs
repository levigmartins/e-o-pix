defmodule BackendWeb.PixControllerTest do
  use BackendWeb.ConnCase, async: true

  import Backend.Fixtures

  setup do
    ana = user_fixture(%{"nome" => "Ana", "chave_pix" => "ana.pix@exemplo.com"})
    bruno = user_fixture()
    grupo = ana |> group_fixture() |> join_fixture(bruno)
    %{ana: ana, bruno: bruno, grupo: grupo}
  end

  defp logar(user), do: Plug.Test.init_test_session(build_conn(), user_id: user.id)

  test "gera o Pix copia e cola e o QR Code com a chave de quem recebe", c do
    resposta =
      c.bruno
      |> logar()
      |> get(~p"/api/grupos/#{c.grupo.id}/pix?para_id=#{c.ana.id}&valor_centavos=5000")
      |> json_response(200)

    assert resposta["copia_e_cola"] =~ "0119ana.pix@exemplo.com"
    assert resposta["copia_e_cola"] =~ "540550.00"
    assert resposta["copia_e_cola"] =~ "5903Ana"
    assert resposta["svg"] =~ "<svg"
  end

  test "recusa recebedor que não é membro e valor inválido", c do
    conn = logar(c.bruno)
    outro = user_fixture()

    assert conn
           |> get(~p"/api/grupos/#{c.grupo.id}/pix?para_id=#{outro.id}&valor_centavos=5000")
           |> json_response(422)

    assert conn
           |> get(~p"/api/grupos/#{c.grupo.id}/pix?para_id=#{c.ana.id}&valor_centavos=0")
           |> json_response(422)

    assert conn |> get(~p"/api/grupos/#{c.grupo.id}/pix") |> json_response(422)
  end

  test "quem não é do grupo não acessa", c do
    assert user_fixture()
           |> logar()
           |> get(~p"/api/grupos/#{c.grupo.id}/pix?para_id=#{c.ana.id}&valor_centavos=5000")
           |> json_response(404)
  end
end
