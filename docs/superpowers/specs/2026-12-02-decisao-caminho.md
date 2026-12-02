# Decisão de caminho

Mockup aprovado em 02/12/2026. Comparar Construir, Reformar, Comprar pronto e
Esperar, mantendo opções, observações e regras da aba 2. Componentes locais
separam entradas, recomendação/comparação e referências; LiveView com autosave.

Alterações aprovadas: preço do terreno vem de Terreno (asking_price), somente
leitura; metragem vem da área construída estimada de Ambientes, somente leitura.
Links levam às páginas responsáveis por esses valores. Prazo para morar e padrão
vêm do projeto. Propriedade de terreno e imóvel para reformar são respostas
explícitas: ficha de terreno não prova propriedade.

Orçamento e Cronograma ainda não existem. Usuário escolheu deixar Construir
pendente. Não estimar com dados pessoais do arquivo nem inventar prazo/custo.
Recomendação fica pendente enquanto a comparação estiver incompleta; os outros
caminhos calculam normalmente. Reforma não tem prazo na planilha.

Reforma: área × referência por padrão (1750/3100/7750 reais) × 1,30, somente
quando existe imóvel próprio para reformar. Compra: preço equivalente × 1,04.
Esperar: aluguel mensal × prazo para morar; nunca participa da recomendação e
não supõe rendimento de investimentos. Estado do imóvel, tolerância e tempo
não alteram as fórmulas. Valores monetários com Money e cálculos Decimal.

Não importar dados privados. Inicializar respostas/custos vazios; permitir
preenchimento progressivo. Autosave rejeita campos inválidos preservando texto,
resumo salvo e mensagens. Escopo por proprietário e proteção de revisão.

A branch caminho incorpora area como dependência. Nenhuma mudança no PR #34.
