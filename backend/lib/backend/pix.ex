defmodule Backend.Pix do
  import Bitwise

  @cidade_padrao "BRASIL"

  def copia_e_cola(chave, nome, opts \\ []) do
    conta =
      campo("00", "br.gov.bcb.pix") <>
        campo("01", normalizar_chave(chave))

    corpo =
      campo("00", "01") <>
        campo("26", conta) <>
        campo("52", "0000") <>
        campo("53", "986") <>
        valor(Keyword.get(opts, :valor_centavos)) <>
        campo("58", "BR") <>
        campo("59", texto_limpo(nome, 25)) <>
        campo("60", texto_limpo(Keyword.get(opts, :cidade, @cidade_padrao), 15)) <>
        campo("62", campo("05", "***")) <>
        "6304"

    corpo <> crc16(corpo)
  end

  def qr_code_svg(payload) do
    payload
    |> EQRCode.encode()
    |> EQRCode.svg(width: 180)
  end

  def normalizar_chave(chave) do
    chave = String.trim(chave)
    digitos = String.replace(chave, ~r/\D/, "")

    cond do
      String.contains?(chave, "@") ->
        String.downcase(chave)

      Regex.match?(~r/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i, chave) ->
        String.downcase(chave)

      String.length(digitos) == 11 and cpf_valido?(digitos) ->
        digitos

      String.length(digitos) == 14 and not String.starts_with?(chave, "+") ->
        digitos

      String.starts_with?(chave, "+") ->
        "+" <> digitos

      String.length(digitos) in 10..11 ->
        "+55" <> digitos

      String.length(digitos) in 12..13 and String.starts_with?(digitos, "55") ->
        "+" <> digitos

      true ->
        chave
    end
  end

  defp valor(nil), do: ""

  defp valor(centavos) when is_integer(centavos) and centavos > 0 do
    reais = div(centavos, 100)
    resto = centavos |> rem(100) |> Integer.to_string() |> String.pad_leading(2, "0")
    campo("54", "#{reais}.#{resto}")
  end

  defp campo(id, conteudo) do
    tamanho = conteudo |> byte_size() |> Integer.to_string() |> String.pad_leading(2, "0")
    id <> tamanho <> conteudo
  end

  defp texto_limpo(texto, limite) do
    texto
    |> String.normalize(:nfd)
    |> String.replace(~r/[^A-Za-z0-9 ]/u, "")
    |> String.trim()
    |> String.slice(0, limite)
  end

  defp cpf_valido?(cpf) do
    numeros = cpf |> String.graphemes() |> Enum.map(&String.to_integer/1)

    if Enum.uniq(numeros) |> length() == 1 do
      false
    else
      digito(Enum.take(numeros, 9), 10) == Enum.at(numeros, 9) and
        digito(Enum.take(numeros, 10), 11) == Enum.at(numeros, 10)
    end
  end

  defp digito(numeros, peso_inicial) do
    soma =
      numeros
      |> Enum.with_index()
      |> Enum.reduce(0, fn {n, i}, acc -> acc + n * (peso_inicial - i) end)

    case rem(soma * 10, 11) do
      10 -> 0
      d -> d
    end
  end

  defp crc16(texto) do
    texto
    |> :binary.bin_to_list()
    |> Enum.reduce(0xFFFF, fn byte, crc ->
      Enum.reduce(1..8, bxor(crc, byte <<< 8), fn _, acc ->
        if (acc &&& 0x8000) != 0 do
          bxor(acc <<< 1, 0x1021) &&& 0xFFFF
        else
          acc <<< 1 &&& 0xFFFF
        end
      end)
    end)
    |> Integer.to_string(16)
    |> String.pad_leading(4, "0")
  end
end
