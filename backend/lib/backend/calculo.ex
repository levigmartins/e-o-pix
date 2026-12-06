defmodule Backend.Calculo do
  import Bitwise

  @limite_exato 15

  def dividir_igual(valor_centavos, user_ids) when valor_centavos > 0 and user_ids != [] do
    n = length(user_ids)
    base = div(valor_centavos, n)
    resto = rem(valor_centavos, n)

    user_ids
    |> Enum.sort()
    |> Enum.with_index()
    |> Enum.map(fn {id, i} -> {id, base + if(i < resto, do: 1, else: 0)} end)
  end

  def transferencias(saldos) do
    pendentes =
      saldos
      |> Enum.reject(fn {_id, saldo} -> saldo == 0 end)
      |> Enum.sort()

    grupos =
      if length(pendentes) <= @limite_exato do
        particionar(pendentes)
      else
        [pendentes]
      end

    Enum.flat_map(grupos, &quitar/1)
  end

  defp quitar(grupo) do
    devedores = for {id, saldo} <- grupo, saldo < 0, do: {id, -saldo}
    credores = for {id, saldo} <- grupo, saldo > 0, do: {id, saldo}
    casar(ordenar(devedores), ordenar(credores), [])
  end

  defp ordenar(lista), do: Enum.sort_by(lista, fn {id, valor} -> {-valor, id} end)

  defp casar([], _credores, acc), do: Enum.reverse(acc)
  defp casar(_devedores, [], acc), do: Enum.reverse(acc)

  defp casar([{d, dv} | ds], [{c, cv} | cs], acc) do
    valor = min(dv, cv)
    ds = if dv > valor, do: ordenar([{d, dv - valor} | ds]), else: ds
    cs = if cv > valor, do: ordenar([{c, cv - valor} | cs]), else: cs
    casar(ds, cs, [{d, c, valor} | acc])
  end

  defp particionar([]), do: []

  defp particionar(pendentes) do
    n = length(pendentes)
    itens = List.to_tuple(pendentes)
    total = 1 <<< n

    {somas, dp} =
      Enum.reduce(
        1..(total - 1)//1,
        {:array.new(total, default: 0), :array.new(total, default: 0)},
        fn mask, {somas, dp} ->
          bit = menor_bit(mask, 0)
          {_id, valor} = elem(itens, bit)
          soma = :array.get(bxor(mask, 1 <<< bit), somas) + valor

          melhor =
            mask
            |> bits(n)
            |> Enum.map(fn i -> :array.get(bxor(mask, 1 <<< i), dp) end)
            |> Enum.max()

          bonus = if soma == 0, do: 1, else: 0
          {:array.set(mask, soma, somas), :array.set(mask, melhor + bonus, dp)}
        end
      )

    reconstruir(total - 1, somas, dp, n, itens, [], [])
  end

  defp reconstruir(0, _somas, _dp, _n, _itens, [], grupos), do: grupos

  defp reconstruir(mask, somas, dp, n, itens, atual, grupos) do
    bonus = if :array.get(mask, somas) == 0, do: 1, else: 0
    alvo = :array.get(mask, dp) - bonus
    i = Enum.find(bits(mask, n), fn i -> :array.get(bxor(mask, 1 <<< i), dp) == alvo end)
    resto = bxor(mask, 1 <<< i)
    atual = [elem(itens, i) | atual]

    if :array.get(resto, somas) == 0 do
      reconstruir(resto, somas, dp, n, itens, [], [atual | grupos])
    else
      reconstruir(resto, somas, dp, n, itens, atual, grupos)
    end
  end

  defp bits(mask, n), do: for(i <- 0..(n - 1), (mask >>> i &&& 1) == 1, do: i)

  defp menor_bit(mask, i) when (mask >>> i &&& 1) == 1, do: i
  defp menor_bit(mask, i), do: menor_bit(mask, i + 1)
end
