# Persistência do cronograma — issue #39

Este PR entrega o domínio `CasaEmDia.Planning`. A prévia `/planning-preview`
continua demonstrativa: a ligação com as páginas e o dashboard pertence à #42.
Não há gravação de custos, contratos ou pagamentos neste domínio.

## Modelo

- `project_schedules`: um cronograma por projeto, datas técnicas opcionais,
  margem percentual separada e versão do modelo inicial aplicado.
- `project_stages`: etapas com posição, nome, descrição, status string/Ecto.Enum,
  início/fim previsto e real independentes e revisão otimista.
- Checklist tipado em JSONB na etapa: UUID estável, descrição e marcação.
- `stage_dependencies`: relação dirigida entre etapas do mesmo projeto;
  chaves estrangeiras compostas impedem endpoints de projetos diferentes.
  `finish_to_start` e `start_to_start` descrevem a coordenação; não bloqueiam
  o registro das datas reais ou o paralelismo.

Datas desconhecidas permanecem nulas. A data do cadastro, a data atual e a meta
`target_months` não são usadas como início da obra. Cada intervalo é validado
individualmente; datas de etapas diferentes podem se sobrepor.

O progresso do checklist é uma contagem de tarefas relatadas, não medição física,
verificação documental ou confirmação técnica. Os estados normais são derivados
do checklist quando ele existe. `blocked` e `not_applicable` são decisões
explícitas preservadas; retirar essa condição volta a derivar o status dos itens.
Marcar ou desmarcar não preenche nem apaga datas reais. Uma etapa sem itens não
é automaticamente concluída.

## Operações

Todos os acessos recebem `Accounts.Scope` primeiro e verificam o projeto no
banco. IDs de outra conta ou de outra etapa/projeto retornam not found.

```elixir
Planning.get_schedule(scope, project.id) # nil antes de existir; sem preloads
Planning.get_schedule(scope, project.id, [:stages, :dependencies])
Planning.save_schedule(scope, project.id, %{margin_percent: 15})
Planning.apply_template(scope, project.id) # sem início informado, datas vazias
Planning.apply_template(scope, project.id, ~D[2027-01-01])
Planning.list_stages(scope, project.id)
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

A migration usa `change`, ações reversas para o SQL específico e prefixos do
repositório. O teste de release verifica criar, reexecutar, reverter a nova
migration em schema isolado e reaplicar. Testes de concorrência usam conexões
independentes no banco de teste, com limpeza dos fixtures.

Verificação: `mix precommit`. Testes focados:

```sh
mix test test/casa_em_dia/planning_test.exs test/casa_em_dia/planning \
  test/casa_em_dia/planning_concurrency_test.exs test/casa_em_dia/release_test.exs
```
