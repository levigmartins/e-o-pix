defmodule Backend.Groups do
  import Ecto.Query

  alias Ecto.Multi
  alias Backend.Repo
  alias Backend.Accounts.User
  alias Backend.Expenses
  alias Backend.Groups.{Group, Membership}

  @alfabeto ~c"ABCDEFGHJKMNPQRSTUVWXYZ23456789"
  @tamanho_codigo 6
  @tentativas_codigo 5

  def list_user_groups(%User{id: user_id}) do
    Group
    |> join(:inner, [g], m in Membership, on: m.group_id == g.id and m.user_id == ^user_id)
    |> order_by([g], desc: g.inserted_at, desc: g.id)
    |> preload(:membros)
    |> Repo.all()
  end

  def get_user_group(%User{id: user_id}, group_id) do
    Group
    |> join(:inner, [g], m in Membership, on: m.group_id == g.id and m.user_id == ^user_id)
    |> where([g], g.id == ^group_id)
    |> preload(:membros)
    |> Repo.one()
  end

  def member?(group_id, user_id) do
    Repo.exists?(from m in Membership, where: m.group_id == ^group_id and m.user_id == ^user_id)
  end

  def create_group(%User{} = user, attrs) do
    do_create_group(user, attrs, @tentativas_codigo)
  end

  defp do_create_group(user, attrs, tentativas) do
    changeset =
      %Group{criado_por_id: user.id, codigo_convite: gerar_codigo()}
      |> Group.create_changeset(attrs)

    Multi.new()
    |> Multi.insert(:group, changeset)
    |> Multi.insert(:membership, fn %{group: group} ->
      Membership.changeset(%Membership{}, %{group_id: group.id, user_id: user.id})
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{group: group}} ->
        {:ok, Repo.preload(group, :membros)}

      {:error, :group, %Ecto.Changeset{errors: errors} = cs, _} ->
        if Keyword.has_key?(errors, :codigo_convite) and tentativas > 1 do
          do_create_group(user, attrs, tentativas - 1)
        else
          {:error, cs}
        end

      {:error, _step, cs, _} ->
        {:error, cs}
    end
  end

  def join_by_code(%User{} = user, codigo) when is_binary(codigo) do
    codigo = codigo |> String.trim() |> String.upcase()

    case Repo.get_by(Group, codigo_convite: codigo) do
      nil ->
        {:error, :not_found}

      %Group{status: "encerrado"} ->
        {:error, :encerrado}

      group ->
        %Membership{}
        |> Membership.changeset(%{group_id: group.id, user_id: user.id})
        |> Repo.insert(on_conflict: :nothing, conflict_target: [:group_id, :user_id])
        |> case do
          {:ok, _} -> {:ok, Repo.preload(group, :membros)}
          {:error, cs} -> {:error, cs}
        end
    end
  end

  def join_by_code(_user, _codigo), do: {:error, :not_found}

  def encerrar_grupo(%Group{status: "encerrado"}, _user), do: {:error, :encerrado}

  def encerrar_grupo(%Group{} = grupo, %User{} = user) do
    cond do
      grupo.criado_por_id != user.id ->
        {:error, :sem_permissao}

      not todos_quitados?(grupo.id) ->
        {:error, :pendencias}

      true ->
        grupo
        |> Group.status_changeset("encerrado")
        |> Repo.update()
    end
  end

  defp todos_quitados?(group_id) do
    group_id
    |> Expenses.saldos()
    |> Enum.all?(fn {_id, valores} -> valores.saldo_centavos == 0 end)
  end

  def historico(%User{} = user) do
    grupos =
      user
      |> list_user_groups()
      |> Enum.map(fn grupo ->
        valores = Expenses.valores_do_grupo(grupo.id)

        %{
          grupo: grupo,
          qtd_despesas: length(valores),
          total_centavos: Enum.reduce(valores, 0, fn valor, acc -> acc + valor end)
        }
      end)

    %{
      grupos_participados: length(grupos),
      despesas_registradas: Enum.reduce(grupos, 0, fn item, acc -> acc + item.qtd_despesas end),
      total_dividido_centavos:
        Enum.reduce(grupos, 0, fn item, acc -> acc + item.total_centavos end),
      encerrados: Enum.filter(grupos, fn item -> item.grupo.status == "encerrado" end)
    }
  end

  defp gerar_codigo do
    alfabeto = List.to_tuple(@alfabeto)

    for <<byte <- :crypto.strong_rand_bytes(@tamanho_codigo)>>, into: "" do
      <<elem(alfabeto, rem(byte, tuple_size(alfabeto)))>>
    end
  end
end
