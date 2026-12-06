defmodule Backend.GroupsTest do
  use Backend.DataCase, async: true

  import Backend.Fixtures
  alias Backend.Groups

  test "create_group/2 gera código e adiciona o criador como membro" do
    user = user_fixture()
    assert {:ok, grupo} = Groups.create_group(user, %{"nome" => "  República  "})
    assert grupo.nome == "República"
    assert grupo.status == "ativo"
    assert grupo.codigo_convite =~ ~r/^[A-HJKMNP-Z2-9]{6}$/
    assert [%{id: id}] = grupo.membros
    assert id == user.id
  end

  test "create_group/2 exige nome" do
    assert {:error, cs} = Groups.create_group(user_fixture(), %{"nome" => " "})
    assert %{nome: [_]} = errors_on(cs)
  end

  test "join_by_code/2 aceita código sem diferenciar maiúsculas e é idempotente" do
    dono = user_fixture()
    outro = user_fixture()
    grupo = group_fixture(dono)

    codigo = " " <> String.downcase(grupo.codigo_convite)
    assert {:ok, g} = Groups.join_by_code(outro, codigo)
    assert length(g.membros) == 2
    assert {:ok, g} = Groups.join_by_code(outro, grupo.codigo_convite)
    assert length(g.membros) == 2
  end

  test "join_by_code/2 recusa código inexistente e grupo encerrado" do
    user = user_fixture()
    assert {:error, :not_found} = Groups.join_by_code(user, "XXXXXX")

    grupo = group_fixture(user_fixture())
    grupo |> Backend.Groups.Group.status_changeset("encerrado") |> Repo.update!()
    assert {:error, :encerrado} = Groups.join_by_code(user, grupo.codigo_convite)
  end

  test "get_user_group/2 e list_user_groups/1 só mostram grupos do membro" do
    dono = user_fixture()
    estranho = user_fixture()
    grupo = group_fixture(dono)

    assert Groups.get_user_group(dono, grupo.id).id == grupo.id
    assert Groups.get_user_group(estranho, grupo.id) == nil
    assert [%{id: id}] = Groups.list_user_groups(dono)
    assert id == grupo.id
    assert Groups.list_user_groups(estranho) == []
  end
end
