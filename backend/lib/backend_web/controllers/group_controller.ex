defmodule BackendWeb.GroupController do
  use BackendWeb, :controller

  alias Backend.Groups
  alias BackendWeb.GroupJSON

  def index(conn, _params) do
    grupos = Groups.list_user_groups(conn.assigns.current_user)
    json(conn, %{grupos: Enum.map(grupos, &GroupJSON.group/1)})
  end

  def show(conn, %{"id" => id}) do
    with {id, ""} <- Integer.parse(id),
         %{} = grupo <- Groups.get_user_group(conn.assigns.current_user, id) do
      json(conn, %{grupo: GroupJSON.group(grupo)})
    else
      _ -> not_found(conn)
    end
  end

  def create(conn, params) do
    case Groups.create_group(conn.assigns.current_user, params) do
      {:ok, grupo} ->
        conn
        |> put_status(:created)
        |> json(%{grupo: GroupJSON.group(grupo)})

      {:error, changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: GroupJSON.errors(changeset)})
    end
  end

  def join(conn, params) do
    case Groups.join_by_code(conn.assigns.current_user, params["codigo"]) do
      {:ok, grupo} ->
        json(conn, %{grupo: GroupJSON.group(grupo)})

      {:error, :not_found} ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Código de convite inválido"})

      {:error, :encerrado} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "Este grupo já foi encerrado"})

      {:error, changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: GroupJSON.errors(changeset)})
    end
  end

  defp not_found(conn) do
    conn
    |> put_status(:not_found)
    |> json(%{error: "Grupo não encontrado"})
  end
end
