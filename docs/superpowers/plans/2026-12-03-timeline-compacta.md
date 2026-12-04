# Timeline compacta

Mockup aprovado: linhas de 76 px, progresso e custo sempre visíveis, calendário horizontal, detalhes abaixo da etapa selecionada. Início do planejamento com mês/ano no cabeçalho. Preservar resumo financeiro e navegação para checklist, sem modal.

## Implementação

- [x] Testar seleção via URL, deslocamento de calendário e preservação dos checklists.
- [x] Adaptar Index e seu componente timeline existente: seleção por `selected`, mês convertido para primeiro dia, detalhes fora das linhas. Reutilizar Tailwind e Heroicons; nenhum CSS novo.
- [x] Atualizar testes de componentes para a hierarquia `section > calendário > article` e painel de detalhes separado.
- [x] Verificar desktop/celular, teclado e navegação. Executar `mix precommit`.

Escopo: prévia existente, sem adicionar persistência. Entradas inválidas preservam calendário; seleção desconhecida mostra primeira etapa. Mudar mês preserva seleção e progresso. Links existentes para checklist permanecem diretos. Ano aparece nos cabeçalhos para eliminar ambiguidades na virada de ano.

Verificação: 22 testes focados passaram; `mix precommit` passou com cobertura de 100%. Navegador confirmou sete linhas de 76 px, mudança de mês/ano e ausência de overflow global em 390 px.
