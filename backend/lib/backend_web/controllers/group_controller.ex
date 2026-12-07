defmodule BackendWeb.GroupController do
  use BackendWeb, :controller
  import BackendWeb.Plugs.Grupo, only: [carregar_grupo: 2]

  alias Backend.Groups
  alias Backend.Expenses
  alias BackendWeb.GroupJSON

  plug :carregar_grupo when action in [:encerrar]

  def index(conn, _params) do
    user = conn.assigns.current_user

    grupos =
      user
      |> Groups.list_user_groups()
      |> Enum.map(fn grupo ->
        grupo
        |> GroupJSON.group()
        |> Map.put(:saldo_centavos, Expenses.saldo_do_usuario(grupo.id, user.id))
      end)

    json(conn, %{grupos: grupos})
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
        BackendWeb.Endpoint.broadcast("grupo:#{grupo.id}", "membros_atualizados", %{
          grupo: GroupJSON.group(grupo)
        })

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

  def encerrar(conn, _params) do
    case Groups.encerrar_grupo(conn.assigns.grupo, conn.assigns.current_user) do
      {:ok, grupo} ->
        BackendWeb.Endpoint.broadcast("grupo:#{grupo.id}", "membros_atualizados", %{
          grupo: GroupJSON.group(grupo)
        })

        json(conn, %{grupo: GroupJSON.group(grupo)})

      {:error, :sem_permissao} ->
        conn
        |> put_status(:forbidden)
        |> json(%{error: "Só quem criou o grupo pode encerrá-lo"})

      {:error, :pendencias} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "Ainda há dívidas pendentes neste grupo"})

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

  def historico(conn, _params) do
    historico = Groups.historico(conn.assigns.current_user)
    json(conn, GroupJSON.historico(historico))
  end

  defp not_found(conn) do
    conn
    |> put_status(:not_found)
    |> json(%{error: "Grupo não encontrado"})
  end
end
