defmodule BackendWeb.PaymentController do
  use BackendWeb, :controller
  import BackendWeb.Plugs.Grupo, only: [carregar_grupo: 2]

  alias Backend.Payments
  alias BackendWeb.{ExpenseJSON, GroupJSON, PaymentJSON}

  plug :carregar_grupo

  def index(conn, _params) do
    json(conn, %{pagamentos: PaymentJSON.lista(conn.assigns.grupo)})
  end

  def create(conn, params) do
    grupo = conn.assigns.grupo

    case Payments.registrar_pagamento(grupo, conn.assigns.current_user, params) do
      {:ok, pagamento} ->
        notificar(grupo)

        conn
        |> put_status(:created)
        |> json(%{pagamento: PaymentJSON.pagamento(pagamento, grupo)})

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: GroupJSON.errors(changeset)})

      {:error, motivo} ->
        responder_erro(conn, motivo)
    end
  end

  def delete(conn, %{"id" => id}) do
    grupo = conn.assigns.grupo

    case Integer.parse(id) do
      {id, ""} ->
        case Payments.desfazer_pagamento(grupo, conn.assigns.current_user, id) do
          {:ok, _pagamento} ->
            notificar(grupo)
            json(conn, %{ok: true})

          {:error, motivo} ->
            responder_erro(conn, motivo)
        end

      _ ->
        responder_erro(conn, :not_found)
    end
  end

  # Os saldos mudam junto com os pagamentos, então reaproveitamos o evento
  # que a tela já escuta. O payload leva despesas, saldos e pagamentos.
  defp notificar(grupo) do
    BackendWeb.Endpoint.broadcast(
      "grupo:#{grupo.id}",
      "despesas_atualizadas",
      ExpenseJSON.estado(grupo)
    )
  end

  defp responder_erro(conn, motivo) do
    conn
    |> put_status(status_do_erro(motivo))
    |> json(%{error: mensagem_do_erro(motivo)})
  end

  defp status_do_erro(:sem_permissao), do: :forbidden
  defp status_do_erro(:not_found), do: :not_found
  defp status_do_erro(_motivo), do: :unprocessable_entity

  defp mensagem_do_erro(:encerrado), do: "Este grupo já foi encerrado"
  defp mensagem_do_erro(:mesma_pessoa), do: "Pagador e recebedor devem ser diferentes"
  defp mensagem_do_erro(:nao_membro), do: "Pagador e recebedor precisam ser membros do grupo"

  defp mensagem_do_erro(:sem_permissao),
    do: "Só quem recebe pode confirmar ou desfazer o pagamento"

  defp mensagem_do_erro(:valor_maior_que_divida), do: "O valor é maior que a dívida pendente"
  defp mensagem_do_erro(:not_found), do: "Pagamento não encontrado"
  defp mensagem_do_erro(_motivo), do: "Não foi possível concluir a operação"
end
