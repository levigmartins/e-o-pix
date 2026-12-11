defmodule BackendWeb.PixController do
  use BackendWeb, :controller
  import BackendWeb.Plugs.Grupo, only: [carregar_grupo: 2]

  alias Backend.Pix

  plug :carregar_grupo

  def show(conn, params) do
    with {para_id, ""} <- Integer.parse(params["para_id"] || ""),
         {valor, ""} when valor > 0 <- Integer.parse(params["valor_centavos"] || ""),
         %{} = recebedor <- Enum.find(conn.assigns.grupo.membros, &(&1.id == para_id)) do
      payload = Pix.copia_e_cola(recebedor.chave_pix, recebedor.nome, valor_centavos: valor)
      json(conn, %{copia_e_cola: payload, svg: Pix.qr_code_svg(payload)})
    else
      _ ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "Dados do Pix inválidos"})
    end
  end
end
