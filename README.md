# E o meu pix?

- **Disciplina:** INF321 - Projeto e Desenvolvimento de Sistemas para a Web
- **Instituição:** Universidade Federal de Viçosa (UFV)
- **Docente:** Prof. Dr. Lucas Francisco da Matta Vegi
- **Equipe:** Gabriel Ferreira, Levi Martins e Lucas Mombach

---

## Arquitetura Front-End 

O projeto adota uma arquitetura híbrida dividida em dois pontos de entrada:

- **`login.html` (MPA):** Página isolada para login e cadastro. Mantém o fluxo de autenticação desacoplado do layout principal.
- **`app.html` (SPA):** Aplicação de página única para a área autenticada. Utiliza roteamento por hash (`#grupos`, `#grupo/:id`, `#fechamento/:id`, `#perfil`) e renderiza visões dinâmicas dentro de uma casca central.

### Motivações
- **Eliminação de código duplicado:** Centraliza a casca de três colunas (menu lateral, painel central e barra de saldos) em um único arquivo HTML.
- **Estado centralizado:** Mantém o objeto de estado (`appState`) na memória do navegador durante a navegação.
- **Persistência de conexão para a Fase 2:** Permite manter a conexão aberta via WebSockets na etapa de backend sem interrupções por recarregamento de página.

---

## Telas Implementadas

1. **Login e Cadastro (`login.html`):** Alternância acessível entre abas de acesso e registro. Utiliza validação nativa HTML5 e atributos de preenchimento automático.
2. **Meus Grupos (`app.html#grupos`):** Listagem de grupos ativos com saldo consolidado por cartão. Formulários semânticos para criar grupo e ingressar por código de convite.
3. **Detalhes do Grupo e Nova Despesa (`app.html#grupo/:id` e `#grupo/:id/nova-despesa`):** Feed de despesas com marcador visual para itens sem participação do usuário ("não envolvido"). Formulário com divisão por participante e painel lateral com saldos parciais calculados.
4. **Fechamento de Conta (`app.html#fechamento/:id`):** Tabela de saldos por membro, transferências de quitação calculadas, módulo Pix com QR Code e chave copiável, controle de status pago/pendente e estado visual vazio para grupos sem lançamentos.
5. **Perfil do Usuário (`app.html#perfil`):** Estatísticas de participação, formulário com dados cadastrais e histórico de grupos arquivados com extrato.

## Como testar

O front é servido pelo próprio Phoenix, então é preciso subir o backend.

**Requisitos:** Elixir 1.19 (compilado para a mesma versão do Erlang/OTP instalada) e PostgreSQL rodando localmente. Por padrão o projeto usa usuário `postgres`, senha `postgres` e host `localhost`; para outros valores, defina `PGUSER`, `PGPASSWORD` e `PGHOST`.

```bash
cd backend
mix deps.get
mix ecto.setup    # cria o banco, roda as migrations e os seeds
mix phx.server
```

Abra **http://localhost:4000/login.html** (não abra o arquivo direto do disco: o front precisa estar na mesma origem da API).

Os seeds criam três contas de exemplo, todas com a senha `senha123`: `ana@exemplo.com`, `bruno@exemplo.com` e `carla@exemplo.com`. Para testar dois usuários ao mesmo tempo, use uma janela normal e uma anônima.

```bash
mix test        # roda os testes unitários (ExUnit)
mix ecto.reset  # apaga e recria o banco de desenvolvimento
```

### Testes end-to-end (Playwright)

Ficam em `e2e/` e usam um banco separado (`backend_e2e`) e a porta 4100, então não mexem nos dados de desenvolvimento. O Playwright sobe o Phoenix sozinho.

```bash
cd e2e
npm install
npx playwright install chromium   # só na primeira vez
npm test                          # roda os testes
npm run report                    # abre o relatório HTML da última execução
```

### Regras do fechamento

- Só **quem recebe** marca uma dívida como paga (e pode desfazer).
- Só **quem criou** o grupo pode encerrá-lo, e apenas com todas as dívidas quitadas.
- Grupo encerrado fica somente para consulta, no histórico do perfil.
