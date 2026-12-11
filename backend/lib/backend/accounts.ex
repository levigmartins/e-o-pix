defmodule Backend.Accounts do
  alias Backend.Repo
  alias Backend.Accounts.User

  def get_user(id), do: Repo.get(User, id)

  def register_user(attrs) do
    %User{}
    |> User.registration_changeset(attrs)
    |> Repo.insert()
  end

  def update_user(%User{} = user, attrs) do
    user
    |> User.perfil_changeset(attrs)
    |> Repo.update()
  end

  def authenticate_user(email, password) when is_binary(email) and is_binary(password) do
    user = Repo.get_by(User, email: User.normalizar_email(email))

    if user && verify_password(password, user.password_hash) do
      {:ok, user}
    else
      {:error, :unauthorized}
    end
  end

  def authenticate_user(_email, _password), do: {:error, :unauthorized}

  defp verify_password(password, stored_hash) do
    case String.split(stored_hash, "$:") do
      [salt, hash] ->
        candidate = :crypto.pbkdf2_hmac(:sha256, password, salt, 100_000, 32) |> Base.encode64()
        Plug.Crypto.secure_compare(candidate, hash)

      _ ->
        false
    end
  end
end
