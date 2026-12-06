defmodule BackendWeb.GroupJSON do
  alias Backend.Groups.Group

  def group(%Group{} = g) do
    %{
      id: g.id,
      nome: g.nome,
      descricao: g.descricao,
      codigo_convite: g.codigo_convite,
      status: g.status,
      criado_por_id: g.criado_por_id,
      membros: Enum.map(g.membros, &%{id: &1.id, nome: &1.nome})
    }
  end

  def errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end
end
