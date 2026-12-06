defmodule BackendWeb.GroupChannel do
  use Phoenix.Channel

  alias Backend.Groups

  @impl true
  def join("grupo:" <> id, _params, socket) do
    with {id, ""} <- Integer.parse(id),
         true <- Groups.member?(id, socket.assigns.user_id) do
      {:ok, assign(socket, :group_id, id)}
    else
      _ -> {:error, %{reason: "nao autorizado"}}
    end
  end
end
