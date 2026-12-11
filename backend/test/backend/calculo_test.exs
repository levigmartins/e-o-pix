defmodule Backend.CalculoTest do
  use ExUnit.Case, async: true

  alias Backend.Calculo

  defp aplicar(saldos, transferencias) do
    Enum.reduce(transferencias, Map.new(saldos), fn {de, para, valor}, acc ->
      acc |> Map.update!(de, &(&1 + valor)) |> Map.update!(para, &(&1 - valor))
    end)
  end

  describe "dividir_igual/2" do
    test "divide sem sobra" do
      assert Calculo.dividir_igual(900, [3, 1, 2]) == [{1, 300}, {2, 300}, {3, 300}]
    end

    test "distribui os centavos que sobram e a soma bate com o valor" do
      assert Calculo.dividir_igual(1000, [1, 2, 3]) == [{1, 334}, {2, 333}, {3, 333}]
      cotas = Calculo.dividir_igual(10_001, [5, 6, 7, 8, 9, 10, 11])
      assert cotas |> Enum.map(&elem(&1, 1)) |> Enum.sum() == 10_001
    end
  end

  describe "transferencias/1" do
    test "sem saldos pendentes não há transferências" do
      assert Calculo.transferencias([]) == []
      assert Calculo.transferencias([{1, 0}, {2, 0}]) == []
    end

    test "um devedor e um credor" do
      assert Calculo.transferencias([{1, -500}, {2, 500}]) == [{1, 2, 500}]
    end

    test "encontra o mínimo onde o método guloso simples erra" do
      saldos = [{1, 700}, {2, 500}, {3, -500}, {4, -400}, {5, -300}]
      transferencias = Calculo.transferencias(saldos)

      assert length(transferencias) == 3
      assert aplicar(saldos, transferencias) |> Map.values() |> Enum.all?(&(&1 == 0))
    end

    test "quita todos os saldos em casos aleatórios com no máximo n - 1 transferências" do
      for _ <- 1..200 do
        n = Enum.random(2..9)
        valores = for _ <- 1..(n - 1), do: Enum.random(-10_000..10_000)
        saldos = Enum.with_index([-Enum.sum(valores) | valores], fn v, i -> {i + 1, v} end)

        transferencias = Calculo.transferencias(saldos)

        assert aplicar(saldos, transferencias) |> Map.values() |> Enum.all?(&(&1 == 0))
        assert Enum.all?(transferencias, fn {_, _, v} -> v > 0 end)

        assert length(transferencias) <= Enum.count(saldos, fn {_, s} -> s != 0 end) - 1 or
                 transferencias == []
      end
    end

    test "grupos grandes também são quitados" do
      valores = for _ <- 1..29, do: Enum.random(-10_000..10_000)
      saldos = Enum.with_index([-Enum.sum(valores) | valores], fn v, i -> {i + 1, v} end)
      transferencias = Calculo.transferencias(saldos)
      assert aplicar(saldos, transferencias) |> Map.values() |> Enum.all?(&(&1 == 0))
    end
  end

  test "transferencias/1 não inventa pagamentos quando os saldos não fecham" do
    assert Calculo.transferencias([{1, -500}]) == []
    assert Calculo.transferencias([{1, 500}]) == []
  end
end
