# Diagnóstico do Terreno — aba 3

A feature reproduz as entradas, opções e fórmulas da aba **3. DIAGNOSTICO DO
TERRENO** de `planilha.xlsx`. A interface mantém dashboard no topo e edição em
Terreno, Valores, Documentos e Revisão. Não há campos adicionais de orçamento,
fonte/data, observações, evidências ou percentual manual.

## Entradas

| Célula | Campo | Opções |
| --- | --- | --- |
| B5 | Preço anunciado do terreno | Reais |
| B6 | Valor de mercado da região, equivalente | Reais |
| B8 | Área do lote | m² |
| B9 | Declividade estimada | % |
| B10 | Tem rede de água/esgoto? | Sim / Não |
| B11 | Tem matrícula individualizada? | Sim / Não |
| B12 | Tipologia | Condomínio / Loteamento / Bairro tradicional |
| B13 | Orientação solar predominante | Norte / Sul / Leste / Oeste |
| B14 | Custo estimado de solução de água/esgoto, se não houver rede | Reais |
| B16 | Loteamento aprovado pela prefeitura? | Sim / Não |
| B17 | Parâmetros urbanísticos (Guia Amarela) conferidos? | Sim / Não |
| B18 | Terreno fora de Área de Preservação Permanente (APP)? | Sim / Não |
| B19 | Vendedor sem pendências judiciais relevantes? | Sim / Não |
| B20 | Custo de fechamento (ITBI, escritura, registro) já conferido? | Sim / Não |
| B21 | Natureza do condomínio (taxa obrigatória) esclarecida? | Sim / Não |

As opções permitem célula em branco, como na planilha. `unknown` e `pending` são
apenas representações internas desse vazio, não opções adicionais exibidas.

## Fórmulas

| Célula | Regra |
| --- | --- |
| B7 | Se B6 = 0, vazio; senão `(B6 − B5) / B6`, exibido em % com uma casa |
| B23 | Contagem de “Não” em B16:B21 |
| B26 | ≥ 30: “ILEGAL — acima do limite legal (30%)”; ≥ 15: alto; ≥ 5: médio; demais: baixo |
| B27 | ≥ 30: “N/A — inviável”; ≥ 15: 15%; ≥ 5: 5%; demais: 0% |
| B28 | Se B27 é numérico, `B27 × '5. ORCAMENTO REAL'!B10`; senão zero |
| B29 | Oeste: risco alto; Norte: favorável; demais: neutro |
| B30 | `B5 + B28 + SE(B10 = "Não", B14, 0)` |
| B31 | `B6 − B30`, preservando o sinal negativo |
| B33 | Declividade ≥ 30 → inviável; sem matrícula → risco; algum Não → risco; B31 < 0 → risco; demais → seguro |

Células numéricas locais vazias participam da aritmética como zero. Respostas
vazias não contam como “Não”. Não foi acrescentada uma regra de completude ao
veredito. Os rótulos “ilegal” e “seguro” são reproduções do modelo da planilha,
não avaliações técnicas ou jurídicas feitas pelo aplicativo.

### Dependência externa ainda não integrada

A aba 5 B10 não existe no aplicativo. Não há campo manual substituto na ficha.
`Analysis.calculate/2` recebe essa base externa como argumento; a página ainda não
possui uma origem para fornecê-la. Para taxas não nulas, contenção, total e
diferença ficam sem resultado; o veredito também aguarda a base caso nenhum risco
prioritário tenha sido identificado. Com taxa zero ou “N/A”, a contenção é zero e
os demais cálculos são possíveis. Essa limitação não equivale a uma célula local
vazia e não é silenciosamente convertida em custo zero.

Valores monetários usam `Money` em BRL e `:integer` em centavos, definidos
diretamente na migration de criação. O limite por campo é R$ 21.474.836,47.
Não há migration intermediária de conversão. O schema faz cast
direto com `Money.Ecto.Amount.Type`, sem parser próprio. Inputs padrão usam ponto
decimal, como `300000.12`; inteiros na API Ecto representam centavos. Percentuais e áreas
usam Decimal. O cálculo usa `Money.add/2`, `Money.subtract/2` e `Money.multiply/2`,
com o arredondamento padrão da biblioteca (half-up). O HEEx renderiza Money
diretamente pelo protocolo HTML da biblioteca.

## Estado e persistência

`handle_params` seleciona `?step=1|2|3|4`. A LiveView
mantém um formulário compartilhado pelos LiveComponents; a navegação captura os
valores antes do patch. Salvar grava todas as etapas atomicamente. Recarregar ou
sair descarta o rascunho. Ao falhar, salvar mantém a etapa atual e exibe uma mensagem; os erros dos campos aparecem ao consultar cada etapa.

O contexto sempre autoriza o projeto com `Accounts.Scope`. Há uma ficha por projeto,
seis verificações e enums string controlados pelos schemas. Metadados de autoria
e horário são internos e não acrescentam perguntas à planilha.

A migration de alinhamento conserva colunas antigas para rollback, fora dos
schemas e formulários atuais. Copia somente tipologia/orientação compatíveis e
consolida as redes. As novas respostas documentais começam vazias: “verifiquei”
não confirma “está aprovado”, “fora de APP” ou “sem pendências”. Os registros
originais permanecem preservados nas colunas legadas.

## Testar

Execute `mix ecto.migrate` e reinicie o servidor. Abra um projeto → Terreno.

1. Confira as nove entradas e as seis perguntas da tabela acima.
2. Informe preço 300000, referência 320000, área 300, declividade 2, rede Sim,
   matrícula Sim, Condomínio, Leste e seis respostas Sim.
3. Confira desconto 6,3%, contenção zero, total R$ 300.000,00, diferença
   R$ 20.000,00 e “Terreno seguro”.
4. Informe rede Não e custo 10000: total R$ 310.000,00.
5. Informe preço 330000: confira diferença negativa e risco financeiro.
6. Confira limites 5%, 15% e 30%. Nas faixas 5–30%, a página sinaliza a dependência
   da aba 5. Com 30%, percentual N/A, contenção zero e veredito inviável.
7. Marque Não no checklist e depois na matrícula para verificar a prioridade.
8. Troque de etapa, salve e edite novamente; os valores devem permanecer.

`mix precommit` executa os testes de fórmulas por célula, fluxo LiveView, contexto,
schema e criação limpa das tabelas, e exige cobertura de 100%.
