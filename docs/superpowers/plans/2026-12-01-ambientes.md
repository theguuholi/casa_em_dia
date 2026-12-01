# Ambientes Implementation Plan

**Goal:** implementar a seção Ambientes do projeto, após Terreno, na branch area.
**Architecture:** programa por projeto, ambientes embutidos em JSONB com changesets;
LiveView autenticada com edição direta e autosave de alterações válidas.
**Tech Stack:** Phoenix 1.7, LiveView, Ecto, PostgreSQL, Tailwind 3 existentes.
**Spec:** decisões aprovadas na conversa de 2026-12-01, resumidas abaixo.

## Escopo aprovado

- Programas novos começam com os 15 ambientes e áreas aprovados: 140 m² úteis
  e 161 m² estimados. Áreas zero ficam vazias; valores existentes nunca são sobrescritos.
- Sugestões opcionais e nomes livres para adicionar mais ambientes. Suíte principal
  mantém os 30 m² originais, sem inventar uma divisão entre seus espaços.
- Necessidade/desejo; frequência inteira opcional de 0 a 7 dias; área decimal não negativa.
- Zero e vazio não somam metragem e não geram alerta de área.
- Tipologias: térrea integrada 1,15; térrea tradicional 1,30; sobrado 1,45.
- Alerta informativo para desejo com frequência informada menor que 2.
- Custo por ambiente fora do escopo. Não importar dados pessoais da planilha.
- Rota do projeto protegida pelo pipeline e live_session existentes.

## Execução e verificações

- [x] Testar e implementar Room, Program e contexto Programs: JSONB, escopo,
  validação, cálculo decimal, exclusão e proteção contra escrita desatualizada.
  Arquivos: lib/casa_em_dia/programs.ex, programs/{room,program}.ex,
  priv/repo/migrations/*_create_project_programs.exs e testes correspondentes.
- [x] Testar e implementar ProjectRoomLive.Index e template externo, rota
  /projects/:project_id/rooms e link após #project-land. Reutilizar input/button/form.
  Dados inválidos permanecem editáveis, sem sobrescrever o último dado salvo.
- [x] Verificar navegação real, inclusão, edição, exclusão, tipologia, refresh,
  campos inválidos e acesso anônimo/estrangeiro em LiveViewTest.
- [x] Conferir desktop/celular, foco e erros; executar mix precommit.

## Pontos de revisão

- Aba antiga não deve sobrescrever alterações novas (optimistic locking).
- Adicionar/remover uma linha não pode descartar entradas inválidas de outra.
- Nunca mostrar “Salvo” quando a gravação falhar.
- Valores de área com vírgula ou ponto; cálculos com Decimal sem floats.
- O preenchimento inicial só se aplica a programas ainda não salvos; excluir todos
  os ambientes não deve restaurar os padrões ao abrir a página novamente.

## Resultado

- `mix precommit`: 295 testes, zero falhas, 100% de cobertura; Dialyzer sem erros.
- Navegador: navegação pelo botão após Terreno, autosave com vírgula decimal,
  inclusão, exclusão, desfazer e persistência após reload; 390 px sem overflow.
- Revisão independente: nenhum achado acionável.
- Migration aditiva aplicada em desenvolvimento e testes.
- Build local de Jason recompilado para recuperar o encoder Decimal ausente no
  cache de desenvolvimento; nenhuma alteração de dependência necessária.
