defmodule BackendWeb.PaymentJSON do
  alias Backend.Payments
  alias Backend.Groups.Payment

  def lista(grupo) do
    grupo.id
    |> Payments.list_group_payments()
    |> Enum.map(fn pagamento -> pagamento(pagamento, grupo) end)
  end

  def pagamento(%Payment{} = p, grupo) do
    %{
      id: p.id,
      de_id: p.de_id,
      de_nome: nome_do_membro(grupo, p.de_id),
      para_id: p.para_id,
      para_nome: nome_do_membro(grupo, p.para_id),
      valor_centavos: p.valor_centavos,
      pago_em: p.inserted_at
    }
  end

  defp nome_do_membro(grupo, user_id) do
    case Enum.find(grupo.membros, fn membro -> membro.id == user_id end) do
      nil -> nil
      membro -> membro.nome
    end
  end
end
