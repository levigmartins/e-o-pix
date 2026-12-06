defmodule BackendWeb.UserSocket do
  use Phoenix.Socket

  channel "grupo:*", BackendWeb.GroupChannel

  @max_age 24 * 60 * 60

  @impl true
  def connect(%{"token" => token}, socket, _connect_info) do
    case Phoenix.Token.verify(socket, "usuario socket", token, max_age: @max_age) do
      {:ok, user_id} -> {:ok, assign(socket, :user_id, user_id)}
      {:error, _} -> :error
    end
  end

  def connect(_params, _socket, _connect_info), do: :error

  @impl true
  def id(socket), do: "usuario_socket:#{socket.assigns.user_id}"
end
