defmodule Backend.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset

  schema "users" do
    field :nome, :string
    field :email, :string
    field :password, :string, virtual: true
    field :password_hash, :string
    field :telefone, :string
    field :chave_pix, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(user, attrs) do
    user
    |> cast(attrs, [:nome, :email, :password_hash, :telefone, :chave_pix])
    |> validate_required([:nome, :email, :password_hash, :chave_pix])
    |> unique_constraint(:email)
  end

  def registration_changeset(user, attrs) do
    user
    |> cast(attrs, [:nome, :email, :password, :telefone, :chave_pix])
    |> update_change(:email, &normalizar_email/1)
    |> validate_required([:nome, :email, :password, :chave_pix])
    |> validate_format(:email, ~r/^[^\s]+@[^\s]+\.[^\s]+$/, message: "Email inválido")
    |> validate_length(:password, min: 6, message: "A senha deve ter pelo menos 6 caracteres")
    |> validate_format(:telefone, ~r/^[\d\s\(\)\-\+]{10,20}$/, message: "telefone inválido")
    |> validate_length(:chave_pix, min: 5, max: 140, message: "chave Pix inválida")
    |> unique_constraint(:email, message: "Email já cadastrado")
    |> put_password_hash()
  end

  # Edição do perfil: não mexe em senha nem em password_hash.
  def perfil_changeset(user, attrs) do
    user
    |> cast(attrs, [:nome, :email, :telefone, :chave_pix])
    |> update_change(:email, &normalizar_email/1)
    |> validate_required([:nome, :email, :chave_pix], message: "Campo obrigatório")
    |> validate_format(:email, ~r/^[^\s]+@[^\s]+\.[^\s]+$/, message: "Email inválido")
    |> validate_format(:telefone, ~r/^[\d\s\(\)\-\+]{10,20}$/, message: "telefone inválido")
    |> validate_length(:chave_pix, min: 5, max: 140, message: "chave Pix inválida")
    |> unique_constraint(:email, message: "Email já cadastrado")
  end

  def normalizar_email(email), do: email |> String.trim() |> String.downcase()

  defp put_password_hash(
         %Ecto.Changeset{valid?: true, changes: %{password: password}} = changeset
       ) do
    salt = :crypto.strong_rand_bytes(16) |> Base.encode64()
    hash = :crypto.pbkdf2_hmac(:sha256, password, salt, 100_000, 32) |> Base.encode64()
    put_change(changeset, :password_hash, "#{salt}$:#{hash}")
  end

  defp put_password_hash(changeset), do: changeset
end
