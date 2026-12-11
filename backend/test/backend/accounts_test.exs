defmodule Backend.AccountsTest do
  use Backend.DataCase, async: true

  import Backend.Fixtures
  alias Backend.Accounts
  alias Backend.Accounts.User

  @valido %{
    "nome" => "Ana",
    "email" => "ana@exemplo.com",
    "password" => "segredo123",
    "telefone" => "(31) 99999-0000",
    "chave_pix" => "ana@exemplo.com"
  }

  describe "register_user/1" do
    test "cria o usuário guardando só o hash da senha" do
      assert {:ok, user} = Accounts.register_user(@valido)
      assert user.password_hash =~ "$:"
      refute user.password_hash =~ "segredo123"
      assert Accounts.get_user(user.id).email == "ana@exemplo.com"
    end

    test "telefone é opcional" do
      assert {:ok, user} = Accounts.register_user(Map.delete(@valido, "telefone"))
      assert user.telefone == nil
    end

    test "recusa dados inválidos sem gerar hash" do
      assert {:error, cs} =
               Accounts.register_user(%{
                 "nome" => "Ana",
                 "email" => "sem-arroba",
                 "password" => "123",
                 "telefone" => "abc",
                 "chave_pix" => "x"
               })

      assert %{email: [_], password: [_], telefone: [_], chave_pix: [_]} = errors_on(cs)
      refute Ecto.Changeset.get_change(cs, :password_hash)
    end

    test "guarda o e-mail em minúsculas e sem espaços" do
      assert {:ok, user} = Accounts.register_user(%{@valido | "email" => "  Ana@Exemplo.COM "})
      assert user.email == "ana@exemplo.com"
    end

    test "recusa e-mail repetido mesmo com maiúsculas diferentes" do
      user_fixture(%{"email" => "repetido@exemplo.com"})
      assert {:error, cs} = Accounts.register_user(%{@valido | "email" => "Repetido@Exemplo.com"})
      assert %{email: ["Email já cadastrado"]} = errors_on(cs)
    end

    test "recusa e-mail repetido" do
      user_fixture(%{"email" => "repetido@exemplo.com"})
      assert {:error, cs} = Accounts.register_user(%{@valido | "email" => "repetido@exemplo.com"})
      assert %{email: ["Email já cadastrado"]} = errors_on(cs)
    end
  end

  describe "authenticate_user/2" do
    setup do
      %{user: user_fixture(%{"email" => "login@exemplo.com"})}
    end

    test "aceita a senha correta", %{user: user} do
      assert {:ok, %User{id: id}} = Accounts.authenticate_user("login@exemplo.com", "segredo123")
      assert id == user.id
    end

    test "recusa senha errada e e-mail desconhecido" do
      assert {:error, :unauthorized} = Accounts.authenticate_user("login@exemplo.com", "errada")
      assert {:error, :unauthorized} = Accounts.authenticate_user("ninguem@exemplo.com", "x")
    end

    test "aceita o e-mail com maiúsculas e espaços", %{user: user} do
      assert {:ok, %User{id: id}} = Accounts.authenticate_user(" LOGIN@exemplo.com", "segredo123")
      assert id == user.id
    end

    test "recusa parâmetros que não são texto" do
      assert {:error, :unauthorized} = Accounts.authenticate_user(nil, "segredo123")
      assert {:error, :unauthorized} = Accounts.authenticate_user(%{"x" => 1}, ["a"])
    end

    test "recusa hash em formato inválido", %{user: user} do
      user |> Ecto.Changeset.change(password_hash: "invalido") |> Repo.update!()

      assert {:error, :unauthorized} =
               Accounts.authenticate_user("login@exemplo.com", "segredo123")
    end
  end

  describe "update_user/2" do
    test "altera os dados do perfil sem mexer na senha" do
      user = user_fixture()

      assert {:ok, atualizado} =
               Accounts.update_user(user, %{"nome" => "Novo Nome", "password_hash" => "x"})

      assert atualizado.nome == "Novo Nome"
      assert atualizado.password_hash == user.password_hash
    end

    test "normaliza o e-mail novo" do
      assert {:ok, atualizado} =
               Accounts.update_user(user_fixture(), %{"email" => " Novo@Email.com"})

      assert atualizado.email == "novo@email.com"
    end

    test "valida os campos" do
      assert {:error, cs} = Accounts.update_user(user_fixture(), %{"chave_pix" => ""})
      assert %{chave_pix: ["Campo obrigatório"]} = errors_on(cs)
    end

    test "recusa e-mail de outro usuário" do
      outro = user_fixture()
      assert {:error, cs} = Accounts.update_user(user_fixture(), %{"email" => outro.email})
      assert %{email: ["Email já cadastrado"]} = errors_on(cs)
    end
  end

  test "User.changeset/2 valida campos obrigatórios e e-mail único" do
    existente = user_fixture()

    assert %{nome: [_], email: [_], password_hash: [_], chave_pix: [_]} =
             errors_on(User.changeset(%User{}, %{}))

    assert {:error, cs} =
             %User{}
             |> User.changeset(%{
               "nome" => "X",
               "email" => existente.email,
               "password_hash" => "h",
               "chave_pix" => "chave"
             })
             |> Repo.insert()

    assert %{email: [_]} = errors_on(cs)
  end
end
