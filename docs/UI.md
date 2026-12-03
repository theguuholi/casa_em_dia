# Padrão de UX e UI — Casa em Dia

## Direção

Um caderno de obra digital: legível, organizado e familiar. A interface ajuda quem
vai construir a entender etapas e encontrar informações da casa. Prefira conteúdo
concreto a slogans. A landing comunica uma proposta em desenvolvimento; exemplos
são identificados como exemplos, sem inventar funcionalidades, aprovações ou dados.

## Tokens e composição

A fonte de verdade está em `assets/css/app.css`, nos tokens de `:root`. As cores do Tailwind referenciam essas variáveis nos componentes existentes.

| Token | Cor | Uso |
| --- | --- | --- |
| ink | #183342 | Texto principal e títulos |
| muted | #526773 | Descrições e ajuda |
| brand | #214D64 | Ação principal, links e foco |
| paper | #F3F6F7 | Fundo da página |
| line | #D6E0E4 | Separação de regiões |
| accent | #D9E9A5 | Destaques informativos, nunca erro |

Tipografia local: Avenir Next, Segoe UI, sans-serif. Não carregar fontes de terceiros.
Texto de leitura com entrelinha de 1.5 a 1.75 e largura de até 65 caracteres.
Títulos alinhados à esquerda; 36–60 px no hero, 24–40 px em seções, 16 px em formulários.
Espaçamento em múltiplos de 4 px; 24 px de margem lateral; blocos separados por 32–64 px.
Largura máxima de 1280 px na landing e 1152 px no app. Uma coluna no celular;
duas somente quando há espaço para manter a leitura. Cantos de 8 px em controles,
12 px em painéis. Sombra no caderno ilustrativo para representar suas folhas; cards de projetos usam
transição de 240 ms na borda e no fundo, sem deslocamento ou sombra no hover.
Ações têm transições de 180 ms e foco visível. Respeitar
`prefers-reduced-motion` e não tornar o card inteiro clicável.

## Componentes e responsabilidades

Use CoreComponents.button para ações; links de navegação podem usar `.ui-button`.
Use InputComponents para rótulos, campos e erros, FormComponents para os formulários,
FeedbackComponents para mensagens e os demais módulos por responsabilidade.
Estenda o componente responsável antes de copiar estilos ou criar outro componente.
Os layouts root e app mantêm navegação, título, conteúdo principal e flash.
Templates LiveView novos ficam em arquivos HEEx ao lado do módulo.

## Interação e conteúdo

- Uma ação principal por região. Rótulos descrevem o destino: “Criar conta”, “Entrar”.
- Links navegam; botões executam ações. Nunca simular interação em exemplos estáticos.
- Texto em português, direto, sem jargão. As demais telas geradas ainda precisam de
  localização progressiva; não misturar idiomas em novos fluxos.
- Informar requisitos de senha antes de enviar o formulário. Login aceita senhas
  existentes; a política vale ao criar ou alterar uma senha.
- Exibir erros junto ao campo e preservar o que foi digitado, exceto dados sensíveis.
- Estados vazios explicam o próximo passo; estados de envio alteram o texto e
  impedem repetição da ação. Nunca indicar sucesso antes de confirmar a operação.
- Distinguir orçamento, cotação, contrato e pagamento. Documento enviado não é
  documento verificado. O app não substitui a prefeitura ou o responsável técnico.

## Acessibilidade e revisão

Um `main` e um `h1` por página. Títulos em ordem, navegação com nome acessível,
link para pular conteúdo, rótulos explícitos, autocomplete apropriado e foco visível.
Controles com no mínimo 44 px de altura. Não usar cor como único indicador de estado.
Não bloquear colagem nem gerenciadores de senha. Não adicionar movimento automático.

Antes de entregar: verificar celular (390 px) e desktop, navegação por teclado,
contraste, ausência de overflow, mensagens de erro e envio, links reais e sessão
LiveView conectada. Testar comportamento por IDs estáveis. Rodar `mix precommit`;
a cobertura mínima permanece 100%, sem exclusões de arquivos.

## Formulários de autenticação

Cadastro e login usam um painel central de até 448 px, com título, orientação
curta e campos em uma coluna. Evitar textos promocionais, painéis laterais e
espaços excessivos nesses fluxos. A ajuda de senha fica junto ao campo.
Preservar o contrato dos formulários gerados: nomes dos campos, IDs, action,
method, eventos LiveView, CSRF, trigger de login e recuperação de senha.
Mudanças visuais não introduzem métodos novos de autenticação.

Configurações de conta usam uma coluna de até 576 px, com painéis separados
para e-mail e senha. Campos não ocupam a largura inteira do layout geral.

## Diagnóstico e formulário do terreno

O dashboard abre a página com resultado, implantação e diferença para o mercado.
Declividade, orientação e documentos ficam em uma faixa compacta; cálculos e
regras detalhadas são expansíveis. Identifique claramente prévia e dados salvos.
O resultado depende dos dados, nunca apenas do clique em salvar.

Distribua a edição em Terreno, Valores, Documentos e Revisão, com etapa ativa na
URL. Compartilhe o formulário da LiveView entre os LiveComponents e reutilize o
dashboard na consulta. Use os componentes existentes para cabeçalho, campos,
lista, mensagens e botões. A ficha reúne dados do terreno, valores e verificações documentais. O custo base
da construção pertence ao orçamento da obra e não deve ser um ajuste manual nesta ficha.

A barra inferior mantém Voltar e a próxima ação acessíveis. Reserve espaço no fim
da página para não cobrir o último campo. No celular, campos e listas de detalhes
ficam em uma coluna; valores e rótulos devem quebrar sem se sobrepor. Preserve
foco visível, nomes acessíveis e transições respeitando movimento reduzido.

## Inputs de dinheiro

Use o input padrão, como no formulário de preço do FoodOrder:
`<.input field={@form[:amount]} label="Valor (R$)" inputmode="decimal" placeholder="0.00" />`.
O schema declara `Money.Ecto.Amount.Type`; `Ecto.Changeset.cast/4` trata os params.
Não criar parser, tipo especial de input ou conversão nos eventos LiveView.

A configuração global define somente `default_currency: :BRL`. Os inputs usam o
formato nativo da biblioteca, com ponto decimal (ex.: `320000.12`); valores
carregados podem aparecer como `R$320,000.12`. O cast aceita esse mesmo formato.
No HEEx, renderize o valor Money diretamente: `{@land.asking_price}`. A biblioteca
implementa `Phoenix.HTML.Safe` e usa sua formatação padrão. Para valores opcionais,
use `{@land.asking_price || "Aguardando informação"}`; não crie um formatador próprio.
Strings do formulário representam reais; inteiros no cast Ecto e `Money.new/2`
representam centavos. Parse, arredondamento e erros seguem o contrato da biblioteca.

## Organização dos LiveComponents

Cada LiveComponent possui uma pasta própria com módulo e template: por exemplo,
`project_land_live/terrain/terrain.ex` e `terrain.html.heex`. Testes ficam em
`test/.../project_land_live/terrain/terrain_test.exs` e exercitam o componente pela
LiveView hospedeira, com `live`, `form`, `element`, DOM e navegação.

Use `update/2` ou `handle_event/3` quando o componente tiver preparação de estado
ou eventos próprios. Componentes que apenas recebem assigns usam o comportamento
padrão do LiveView. O formulário compartilhado continua pertencendo à LiveView;
não duplicar changesets nem salvar cada etapa separadamente.

## Reúso de estilos nas páginas

Componha páginas com os componentes existentes e utilities do Tailwind antes de
acrescentar CSS. As cores `ink`, `muted`, `brand`, `paper`, `line` e `accent` do
Tailwind apontam para as variáveis de `:root`; não duplique a paleta.

- `.ui-panel` define apenas superfície: fundo branco, borda e cantos de 12 px.
  O elemento semântico, padding, espaçamento e grid pertencem ao function component.
- Use `.header`, `.text-link` e `.ui-button` existentes. Não sobrescreva títulos por ID.
- InputComponents define altura mínima dos inputs/selects e estados readonly/disabled.
  Use o atributo `[readonly]` para distinguir campos somente leitura de tipos editáveis
  que também correspondem à pseudoclasse CSS `:read-only`.
- Layouts são mobile-first, com utilities responsivas no HEEx. A ordem visual deve
  acompanhar a ordem do DOM. `.app-main` já define largura e margens da aplicação.
- CSS adicional deve representar um padrão reutilizável ou uma necessidade específica
  demonstrada. Não criar um bloco de CSS para cada nova página nem classes que só
  renomeiam uma utility. IDs continuam destinados à acessibilidade e aos testes.

### Primitivas compartilhadas

Todas as famílias de páginas (landing, autenticação, conta, projetos e planejamento)
compõem os mesmos padrões. Use apenas os que correspondem ao conteúdo:

| Classe | Responsabilidade |
| --- | --- |
| `ui-panel` / `ui-panel-body` | Superfície e espaçamento interno, separados para permitir grids e cabeçalhos de painel. |
| `ui-title` / `ui-heading` | Título de página e título de seção. O header existente usa ui-title. |
| `ui-help` / `ui-caption` | Texto auxiliar normal e compacto. |
| `ui-summary` | Controle expansível com área de toque e foco. |
| `ui-stat` | Valor destacado, com números tabulares e quebra de texto. |
| `ui-fields` | Grid responsivo de campos, uma coluna no celular. |
| `ui-action-link` / `text-link` | Ação de navegação e link textual. |
| `ui-button` / `ui-button-danger` | Ações normais e destrutivas, incluindo movimento reduzido. |

O `simple_form` mantém seu espaçamento padrão; `compact` retira apenas o
espaçamento dos wrappers para formulários compostos por etapas. Não sobrescreva
os wrappers com seletores descendentes ou `!important`. Cores de erro, sucesso e
alerta permanecem semânticas e acompanham mensagens, nunca substituem texto.
