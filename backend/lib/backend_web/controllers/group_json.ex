defmodule BackendWeb.GroupJSON do
  alias Backend.Groups.Group

  def group(%Group{} = g) do
    %{
      id: g.id,
      nome: g.nome,
      descricao: g.descricao,
      codigo_convite: g.codigo_convite,
      status: g.status,
      encerrado_em: g.encerrado_em,
      criado_por_id: g.criado_por_id,
      membros: Enum.map(g.membros, &%{id: &1.id, nome: &1.nome})
    }
  end

  def historico(historico) do
    %{
      resumo: %{
        grupos_participados: historico.grupos_participados,
        despesas_registradas: historico.despesas_registradas,
        total_dividido_centavos: historico.total_dividido_centavos
      },
      encerrados:
        Enum.map(historico.encerrados, fn item ->
          %{
            id: item.grupo.id,
            nome: item.grupo.nome,
            encerrado_em: item.grupo.encerrado_em,
            qtd_membros: length(item.grupo.membros),
            total_centavos: item.total_centavos
          }
        end)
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
