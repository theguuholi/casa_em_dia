# Harness de desenvolvimento

Adaptado de `theguuholi/alchemistdrops`. As sete skills e regras de segurança
vêm do Elixir Agent Toolkit; a licença está em
[agent-toolkit/LICENSE.txt](agent-toolkit/LICENSE.txt).

## Contexto

`AGENTS.md` é a entrada única das instruções do Codex.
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

Um workflow (`pull-request.yml`) executa três jobs paralelos:

- Quality: `mix ci.quality` (compilação, dependências, formato, Credo, Sobelow e assets).
- Dialyzer: `mix ci.analysis`, com cache de PLT.
- Tests and Coverage (100%): `mix ci.coverage`, com PostgreSQL e artifact HTML.

`mix precommit` compõe esses mesmos três aliases. Altere comandos em mix.exs,
não em várias cópias de YAML. Os testes rodam uma única vez com cobertura;
a suíte atual não precisa de partições adicionais.

A action `setup-elixir` lê Elixir e OTP diretamente de `.tool-versions`, em
modo estrito, e centraliza instalação e caches. As chaves incluem sistema,
arquitetura, toolchain, mix.exs, lockfile e revisão. Um novo commit restaura
o build/PLT compatível mais recente e salva o resultado atualizado; em cache
exato, não recompila dependências. Hex/Rebar são instalados apenas por setup-beam. Dependências são conferidas em todo job com
`--check-locked`; o CI não pode atualizar o lockfile silenciosamente.
Os jobs não dependem de uma etapa inicial de setup nem de segredos privados.
Há timeout por job e cancelamento de execuções antigas do mesmo PR.

## Componentes reutilizáveis

Os módulos em `lib/casa_em_dia_web/components/` têm responsabilidades distintas:

| Módulo | Responsabilidade |
| --- | --- |
| CoreComponents | Botões, cabeçalhos, ícones, voltar e comandos genéricos de visibilidade |
| FormComponents | Estrutura de formulário e slots de ações |
| InputComponents | Inputs, selects, textarea, checkbox, labels e erros traduzidos |
| FeedbackComponents | Flash e mensagens de conexão |
| ModalComponents | Modal, cancelamento, foco e bloqueio de rolagem |
| DataComponents | Tabelas, streams e listas descritivas |

`CasaEmDiaWeb` importa esses módulos para HTML e LiveViews. As telas continuam
usando `<.input>`, `<.simple_form>`, `<.modal>` e os demais nomes existentes.
Os módulos compartilhados usam Phoenix.Component diretamente e importam apenas
os helpers necessários, evitando ciclos com CasaEmDiaWeb. Componentes exclusivos
de uma funcionalidade devem ficar próximos dela até existir uso compartilhado.
