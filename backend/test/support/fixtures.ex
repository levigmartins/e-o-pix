defmodule Backend.Fixtures do
  @moduledoc "Dados de apoio para os testes."

  def user_fixture(attrs \\ %{}) do
    n = System.unique_integer([:positive])

    {:ok, user} =
      attrs
      |> Enum.into(%{
        "nome" => "Usuário #{n}",
        "email" => "usuario#{n}@exemplo.com",
        "password" => "segredo123",
        "telefone" => "(31) 99999-0000",
        "chave_pix" => "usuario#{n}@exemplo.com"
      })
      |> Backend.Accounts.register_user()

    user
  end

  def group_fixture(user, attrs \\ %{}) do
    {:ok, group} = Backend.Groups.create_group(user, Enum.into(attrs, %{"nome" => "Viagem"}))
    group
  end
end
