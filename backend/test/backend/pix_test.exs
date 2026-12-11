defmodule Backend.PixTest do
  use ExUnit.Case, async: true

  alias Backend.Pix

  test "gera o mesmo código do exemplo do manual do BR Code" do
    assert Pix.copia_e_cola("123e4567-e12b-12d1-a456-426655440000", "Fulano de Tal",
             cidade: "BRASILIA"
           ) ==
             "00020126580014br.gov.bcb.pix0136123e4567-e12b-12d1-a456-4266554400005204000053039865802BR5913Fulano de Tal6008BRASILIA62070503***63041D3D"
  end

  test "inclui o valor com duas casas decimais e termina com CRC válido" do
    payload = Pix.copia_e_cola("ana@exemplo.com", "Ana", valor_centavos: 4_505)

    assert payload =~ "540545.05"
    assert payload =~ "0115ana@exemplo.com"

    corpo = String.slice(payload, 0..-5//1)
    assert String.ends_with?(corpo, "6304")
    assert payload == Pix.copia_e_cola("ana@exemplo.com", "Ana", valor_centavos: 4_505)
  end

  test "remove acentos e limita o nome a 25 caracteres" do
    payload = Pix.copia_e_cola("ana@exemplo.com", "João Conceição de Araújo Magalhães")
    assert payload =~ "5925Joao Conceicao de Araujo "
  end

  describe "normalizar_chave/1" do
    test "e-mail e chave aleatória ficam em minúsculas" do
      assert Pix.normalizar_chave(" Ana@Exemplo.COM ") == "ana@exemplo.com"

      assert Pix.normalizar_chave("123E4567-E12B-12D1-A456-426655440000") ==
               "123e4567-e12b-12d1-a456-426655440000"
    end

    test "CPF válido fica só com os dígitos" do
      assert Pix.normalizar_chave("529.982.247-25") == "52998224725"
    end

    test "CNPJ fica só com os dígitos" do
      assert Pix.normalizar_chave("11.222.333/0001-81") == "11222333000181"
    end

    test "telefone ganha o +55" do
      assert Pix.normalizar_chave("(31) 99999-0000") == "+5531999990000"
      assert Pix.normalizar_chave("+55 31 99999-0000") == "+5531999990000"
      assert Pix.normalizar_chave("5531999990000") == "+5531999990000"
    end
  end

  test "qr_code_svg/1 devolve um SVG" do
    assert Pix.qr_code_svg("teste") =~ "<svg"
  end
end
