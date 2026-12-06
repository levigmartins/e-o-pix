defmodule BackendWeb.SocketTokenController do
  use BackendWeb, :controller

  def show(conn, _params) do
    token = Phoenix.Token.sign(conn, "usuario socket", conn.assigns.current_user.id)
    json(conn, %{token: token})
  end
end
