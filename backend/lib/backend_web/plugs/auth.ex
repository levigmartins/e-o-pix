defmodule BackendWeb.Plugs.Auth do
  import Plug.Conn
  import Phoenix.Controller
  alias Backend.Accounts

  def init(opts), do: opts

  def call(conn, _opts) do
    user_id = get_session(conn, :user_id)
    user = user_id && Accounts.get_user(user_id)
    assign(conn, :current_user, user)
  end

  def require_authenticated_user(conn, _opts) do
    if conn.assigns[:current_user] do
      conn
    else
      conn
      |> put_status(:unauthorized)
      |> json(%{error: "Nao autorizado"})
      |> halt()
    end
  end
end
