# Casa em Dia

Aplicativo em Phoenix LiveView para organizar etapas da construção e reunir
documentos, decisões e informações para consultar a história de um imóvel.
O cadastro de projetos reúne localização e objetivos da obra, com acesso privado
por usuário. Veja [o modelo e a operação do cadastro](docs/PROJECTS.md).

## Desenvolvimento

Use as versões de Elixir e Erlang em `.tool-versions` e PostgreSQL disponível
em localhost:5432, com usuário e senha `postgres` para desenvolvimento e testes.
Veja `config/dev.exs` e `config/test.exs` para os bancos locais separados.

```sh
asdf install
mix setup
mix phx.server
```

Abra http://localhost:4000. `mix setup` instala dependências, cria e migra o
banco de desenvolvimento e prepara os assets.

## Verificação

```sh
mix precommit
```

Executa compilação sem warnings, verificação de dependências, formatação,
Credo, Sobelow, Dialyzer, testes com ExCoveralls exigindo 100% de cobertura e build dos assets.
O relatório HTML é gerado em `cover/excoveralls.html`, sem exclusões de arquivos.
A primeira execução do Dialyzer cria o cache PLT e pode levar alguns minutos.

GitHub Actions executa os controles em PRs, pushes para `master` e manualmente.
Os testes rodam uma vez, junto da cobertura; o relatório fica nos artifacts.
São três jobs: qualidade, Dialyzer e testes/cobertura, com setup compartilhado.
Após os checks, pushes em `master` podem fazer deploy no Gigalixir conforme
a configuração descrita no guia de deploy.

## Harness e regras

- [Instruções dos agentes](AGENTS.md)
- [Harness, skills e CI](docs/HARNESS.md)
- [Regras do Codex](.codex/rules/elixir-safety.rules)
- [Skills locais](.agents/skills/)

Não adicione documentos reais de imóveis, planilhas pessoais ou segredos ao Git.

## Deploy

Veja [o guia de deploy no Gigalixir](docs/DEPLOY.md) para configurar o banco novo,
secrets, migrations automáticas e ativação após o merge.

## UX e UI

O [padrão de interface](docs/UI.md) define tokens, componentes, conteúdo, acessibilidade
e critérios de revisão para novas telas.
