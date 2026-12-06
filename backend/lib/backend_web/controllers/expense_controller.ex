defmodule BackendWeb.ExpenseController do
  use BackendWeb, :controller

  alias Backend.{Expenses, Groups}
  alias BackendWeb.{ExpenseJSON, GroupJSON}

  plug :carregar_grupo

  def index(conn, _params) do
    json(conn, ExpenseJSON.estado(conn.assigns.grupo))
  end

  def saldos(conn, _params) do
    json(conn, %{saldos: ExpenseJSON.saldos(conn.assigns.grupo)})
  end

  def create(conn, params) do
    grupo = conn.assigns.grupo

    case Expenses.create_expense(grupo, params) do
      {:ok, despesa} ->
        notificar(grupo)

        conn
        |> put_status(:created)
        |> json(%{despesa: ExpenseJSON.despesa(despesa)})

      {:error, :encerrado} ->
        grupo_encerrado(conn)

      {:error, changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: GroupJSON.errors(changeset)})
    end
  end

  def delete(conn, %{"id" => id}) do
    grupo = conn.assigns.grupo

    with {id, ""} <- Integer.parse(id),
         {:ok, _} <- Expenses.delete_expense(grupo, id) do
      notificar(grupo)
      json(conn, %{ok: true})
    else
      {:error, :encerrado} ->
        grupo_encerrado(conn)

      _ ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Despesa não encontrada"})
    end
  end

  defp notificar(grupo) do
    BackendWeb.Endpoint.broadcast(
      "grupo:#{grupo.id}",
      "despesas_atualizadas",
      ExpenseJSON.estado(grupo)
    )
  end

  defp grupo_encerrado(conn) do
    conn
    |> put_status(:unprocessable_entity)
    |> json(%{error: "Este grupo já foi encerrado"})
  end

  defp carregar_grupo(conn, _opts) do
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
