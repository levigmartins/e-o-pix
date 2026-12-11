defmodule BackendWeb.AuthController do
  use BackendWeb, :controller
  alias Backend.Accounts

  def register(conn, params) do
    case Accounts.register_user(params) do
      {:ok, user} ->
        conn
        |> put_session(:user_id, user.id)
        |> configure_session(renew: true)
        |> put_status(:created)
        |> json(%{user: user_json(user)})

      {:error, changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_errors(changeset)})
    end
  end

  def login(conn, %{"email" => email, "password" => password}) do
    case Accounts.authenticate_user(email, password) do
      {:ok, user} ->
        conn
        |> put_session(:user_id, user.id)
        |> configure_session(renew: true)
        |> json(%{user: user_json(user)})

      {:error, :unauthorized} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "Credenciais inválidas"})
    end
  end

  def login(conn, _params) do
    conn
    |> put_status(:bad_request)
    |> json(%{error: "Informe e-mail e senha"})
  end

  def logout(conn, _params) do
    conn
    |> configure_session(drop: true)
    |> json(%{ok: true})
  end

  def me(conn, _parms) do
    json(conn, %{user: user_json(conn.assigns.current_user)})
  end

  def update(conn, params) do
    case Accounts.update_user(conn.assigns.current_user, params) do
      {:ok, user} ->
        json(conn, %{user: user_json(user)})

      {:error, changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_errors(changeset)})
    end
  end

  defp user_json(user) do
    %{
      id: user.id,
      nome: user.nome,
      email: user.email,
      telefone: user.telefone,
      chave_pix: user.chave_pix,
      membro_desde: user.inserted_at
    }
  end

  defp format_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end
end
