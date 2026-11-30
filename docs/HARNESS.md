# Harness de desenvolvimento

Adaptado de `theguuholi/alchemistdrops`. As sete skills e regras de segurança
vêm do Elixir Agent Toolkit; a licença está em
[agent-toolkit/LICENSE.txt](agent-toolkit/LICENSE.txt).

## Contexto

`AGENTS.md` orienta agentes; `CLAUDE.md` referencia as mesmas instruções.
As skills em `.agents/skills/` foram adaptadas para Phoenix 1.7, current_user,
Finch, Tailwind 3, LazyHTML e o layout existente. Não pressupõem admin, Req ou Vitest.
As regras em `.codex/rules/` exigem revisão para operações destrutivas do Ecto,
limpeza de dependências e comandos compostos. Não substituem isolamento do banco.

## Verificação local

Após `mix setup`, execute `mix precommit`. O alias seleciona MIX_ENV=test.
PostgreSQL precisa estar acessível com as credenciais de config/test.exs.

```sh
mix format --check-formatted
MIX_ENV=test mix compile --warnings-as-errors
MIX_ENV=test mix credo --strict
MIX_ENV=test mix sobelow --config
MIX_ENV=test mix dialyzer
mix coveralls.html
mix assets.build
```

Credo segue o estilo da referência. Sobelow usa o router local e falha em achados
de alta severidade, sem copiar exceções de infraestrutura. Dialyzer guarda o PLT
em priv/plts/, ignorado pelo Git. ExCoveralls exige 100% das linhas relevantes, incluindo os helpers de teste,
sem excluir arquivos. O limite está em coveralls.json e valores são arredondados
para baixo. Arquivos sem linhas executáveis são apresentados como cobertos.
O relatório HTML fica em cover/excoveralls.html; o comando falha abaixo de 100%.

## Pipeline

- pull-request.yml: entrada, cache, instalação e compilação com warnings como erros.
- ci-quality.yml: dependências não usadas, formatação, Credo, Sobelow e assets.
- ci-analysis.yml: Dialyzer com cache de PLT.
- ci-test.yml: quatro partições e execução independente com cobertura.
- actions/setup-elixir/action.yml: toolchain, cache e instalação de dependências.

Cada job instala dependências mesmo em cache hit. PostgreSQL roda como serviço
isolado nos testes. Os workflows usam acesso de leitura e não dependem de tokens
privados ou segredos de deploy do outro projeto.
Mantenha as versões em .tool-versions e pull-request.yml sincronizadas.
Ao adicionar testes JavaScript, inclua seu comando no CI e no gate local.
