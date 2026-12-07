defmodule BackendWeb.Plugs.Grupo do
  @moduledoc """
  Plug de função compartilhado pelos controllers que trabalham dentro de um
  grupo. Lê `:grupo_id` da rota e coloca o grupo em `conn.assigns.grupo`.
  Quem não é membro recebe 404 e a requisição é interrompida com `halt/1`.
  """
  import Plug.Conn
  import Phoenix.Controller

  alias Backend.Groups

  def carregar_grupo(conn, _opts) do
    with {id, ""} <- Integer.parse(conn.params["grupo_id"] || ""),
         %{} = grupo <- Groups.get_user_group(conn.assigns.current_user, id) do
      assign(conn, :grupo, grupo)
    else
      _ ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Grupo não encontrado"})
        |> halt()
    end
  end
end
