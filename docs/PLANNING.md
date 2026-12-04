# Persistência do cronograma — issue #39

Este PR entrega o domínio `CasaEmDia.Planning`. A prévia `/planning-preview`
continua demonstrativa: a ligação com as páginas e o dashboard pertence à #42.
Não há gravação de custos, contratos ou pagamentos neste domínio.

## Modelo

- `project_schedules`: um cronograma por projeto, `start_date` opcional como referência,
  margem percentual separada e `template_applied_at` para impedir reaplicação.
- `project_stages`: etapas com posição, nome, descrição, condição string/Ecto.Enum,
  início/fim previsto e real independentes e revisão otimista.
- Checklist tipado em JSONB na etapa: UUID estável, descrição e marcação.
- `stage_dependencies`: relação dirigida entre etapas do mesmo projeto;
  chaves estrangeiras compostas impedem endpoints de projetos diferentes.
  `finish_to_start` e `start_to_start` descrevem a coordenação; não bloqueiam
  o registro das datas reais ou o paralelismo.

Datas desconhecidas permanecem nulas. A data do cadastro, a data atual e a meta
`target_months` não são usadas como início da obra. Cada intervalo é validado
individualmente; datas de etapas diferentes podem se sobrepor.

O progresso do checklist é calculado pelos itens em `Stage.progress/1`: não há
coluna de status de conclusão. O círculo representa tarefas relatadas, não medição
física ou confirmação técnica. `condition` guarda somente `active`, `blocked` ou
`not_applicable`, independentemente dos checks. Assim, uma etapa bloqueada pode
ter todos os itens marcados sem perder a informação do bloqueio. Marcar ou
desmarcar não preenche nem apaga datas reais. Checklist vazio não significa conclusão.

`Schedule.period/1` deriva o intervalo previsto das etapas. Não existem cópias
dessas datas no cronograma. Se faltar o início de qualquer etapa, o início global
fica desconhecido; o mesmo vale para o fim. Alterar `start_date` não move etapas
já salvas: essa data é a referência para aplicar o modelo inicial.

## Operações

Todos os acessos recebem `Accounts.Scope` primeiro e verificam o projeto no
banco. IDs de outra conta ou de outra etapa/projeto retornam not found.

```elixir
Planning.get_schedule(scope, project.id) # nil antes de existir; sem preloads
Planning.get_schedule(scope, project.id, [:stages, :dependencies])
Planning.save_schedule(scope, project.id, %{start_date: ~D[2027-01-01], margin_percent: 15})
Planning.apply_template(scope, project.id) # sem início informado, datas vazias
Planning.apply_template(scope, project.id, ~D[2027-01-01])
Planning.list_stages(scope, project.id)
Schedule.period(Planning.list_stages(scope, project.id))
Stage.progress(stage)
Planning.get_stage!(scope, project.id, stage_id)
Planning.create_stage(scope, project.id, %{name: "Etapa personalizada"})
Planning.update_stage(scope, stage, %{actual_start: ~D[2027-03-02]})
Planning.set_check(scope, stage, item_id, true)
Planning.reorder_stages(scope, project.id, ordered_ids)
Planning.add_dependency(scope, project.id, predecessor_id, successor_id,
  %{kind: :start_to_start})
Planning.remove_dependency(scope, project.id, dependency_id)
Planning.delete_stage(scope, stage)
```

Use a etapa retornada pela última gravação: revisões antigas falham com erro em
`lock_version`. A lista da reordenação precisa conter exatamente os IDs atuais,
sem duplicações. Campos de propriedade e posição não são aceitos por edição comum.

A aplicação explícita do modelo cria sete etapas e seus checklists desmarcados,
com projetos por quatro meses e as sobreposições aprovadas na prévia. Se houver
uma data inicial informada no cronograma, ela é reutilizada. Aplicar novamente
não duplica, recria etapas removidas nem sobrescreve edições. Etapas personalizadas
preexistentes impedem a aplicação automática do modelo.

## Integridade e validação

Mutações são serializadas pelo lock do projeto. Isso protege inserção/ordenação,
aplicação simultânea do modelo e criação de dependências opostas. Edições de etapa
também usam lock otimista. O grafo rejeita dependência de si mesmo e ciclos indiretos.

A migration inicial e a migration de simplificação têm reversão e respeitam
prefixos do repositório. Os testes de release verificam criar, reexecutar,
reverter em schema isolado e reaplicar. A conversão preserva checks, bloqueios,
não aplicabilidade e a data inicial. Para registros do modelo anterior, que não
guardavam a data da aplicação, `template_applied_at` usa o antigo `updated_at`
como marcador de migração; não deve ser interpretado como histórico exato.
A antiga cópia de `planned_end` é descartada; o fim passa a vir das etapas.
No rollback essa coluna volta vazia, e os status são reconstruídos dos checks.

Testes de concorrência usam conexões independentes no banco de teste, com
limpeza dos fixtures.

## Cenário de ponta a ponta da persistência

`planning_workflow_test.exs` tem a tag `:e2e` e percorre APIs de domínio e
PostgreSQL, sem mocks: cria projeto, informa início, aplica o modelo duas vezes,
bloqueia etapa, conclui todos os itens, recarrega, reabre, rejeita edição obsoleta
e acesso de outra conta e recalcula o intervalo após alterar datas das etapas.
Ele faz parte do `mix precommit` e do CI do PR.

```sh
mix test --only e2e test/casa_em_dia/planning_workflow_test.exs
```

Este é um teste integrado da camada de persistência. Ainda não é um E2E de
navegador: as telas demonstrativas não usam este domínio; essa ligação está na #42.

Verificação: `mix precommit`. Testes focados:

```sh
mix test test/casa_em_dia/planning_test.exs test/casa_em_dia/planning \
  test/casa_em_dia/planning_concurrency_test.exs test/casa_em_dia/release_test.exs
```
