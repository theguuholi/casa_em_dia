# Terreno do projeto

Cada projeto pode ter uma ficha de terreno. O endereço, a cidade e o estado vêm do
projeto; a ficha reúne dados físicos, estimativas e seis verificações documentais.
O acesso usa `Accounts.Scope` e autoriza o projeto antes de qualquer leitura ou
escrita. As rotas ficam na sessão autenticada existente.

## Uso

1. Abra **Meus projetos**, escolha um projeto e clique em **Terreno**.
2. Clique em **Cadastrar terreno**. A área é obrigatória; dados desconhecidos podem
   permanecer em branco ou em “A confirmar”.
3. Navegue por **Terreno → Valores → Documentos → Revisão**. O dashboard no topo
   acompanha os dados; a composição dos custos fica em uma seção expansível.
4. Responda ao checklist; abra as observações somente quando precisar registrar
   referências. Na revisão, confira os valores e clique em **Salvar terreno**.
5. A prévia indica **Sem alertas identificados** quando as regras forem atendidas.
   Após salvar, a consulta mostra **Terreno seguro**, conforme a classificação do
   modelo. Informações desconhecidas ou riscos continuam visíveis no diagnóstico.

As etapas usam `?etapa=terreno|valores|documentos|revisao` e `handle_params`.
A LiveView mantém um único changeset e compartilha o formulário com LiveComponents.
Os botões de etapa submetem os dados antes do patch, incluindo dinheiro ainda em
foco. As seções inativas continuam montadas e ocultas para preservar o formulário
completo. Voltar/avançar no histórico dentro da edição mantém o rascunho.
Somente **Salvar terreno** grava todas as etapas atomicamente; recarregar a página
ou sair da edição descarta alterações ainda não salvas. Erros de gravação levam à
primeira etapa com campos inválidos, preservando os valores digitados.

Água e esgoto são informados separadamente. Quando as duas redes estão disponíveis,
a solução adicional entra como zero no cálculo. Se uma rede estiver indisponível, entra a estimativa informada. Se a
disponibilidade for desconhecida e nenhuma rede estiver marcada como indisponível,
o custo permanece pendente. Um valor informado é preservado ao alternar as redes,
mas só entra no total quando alguma rede estiver indisponível.
As verificações começam pendentes e aceitam sim, não e não se aplica. Cada alteração
de resposta ou observação registra o usuário responsável e o horário UTC.
Não há upload de arquivos neste fluxo; a gestão de documentos é uma feature separada.

## Cálculos v1

Valores monetários usam `Money` em BRL, com `Money.Ecto.Amount.Type` nos schemas
e `bigint` em centavos no PostgreSQL. Área e percentuais usam `Decimal`, com até
quatro casas decimais. Dinheiro aceita duas casas; cálculos percentuais monetários
usam arredondamento half-up. Valores calculados
não são aceitos do cliente nem armazenados como se fossem entradas.

| Resultado | Regra |
| --- | --- |
| Desconto sobre referência | `(referência − preço anunciado) / referência × 100`, uma casa decimal |
| Contenção estimada | `base estimada da obra × percentual / 100` |
| Implantação estimada | `preço anunciado + contenção + solução de água/esgoto quando faltar rede` |
| Diferença para referência | `referência − implantação estimada` |
| Respostas negativas | Quantidade de “Não” nas seis verificações |
| Pendências | Quantidade de “Pendente” nas seis verificações |

Referência zero não permite calcular desconto. Se faltar um componente, o resultado
que depende dele fica **Aguardando informação**, exceto quando o percentual de
contenção é zero: nesse caso a contenção calculada é zero mesmo sem base informada.
Taxas de fechamento e outros custos não cadastrados não integram a implantação exibida.

O percentual informado pelo usuário prevalece. Na sua ausência, a v1 oferece estas
**hipóteses ilustrativas**, identificadas na interface:

| Declividade | Percentual de referência sobre a base da obra |
| --- | --- |
| Abaixo de 5% | 0% |
| De 5% a menos de 15% | 5% |
| De 15% a menos de 30% | 15% |
| 30% ou mais, ou desconhecida | Sem estimativa automática |

Essas faixas não constituem regra legal nem dimensionamento técnico. O alerta de
declividade é Baixo abaixo de 5%, Médio de 5% a menos de 15%, Alto de 15% a menos
de 30% e Fora do limite do modelo a partir de 30%.

A orientação solar segue a heurística do modelo: Oeste = risco alto, Norte =
favorável, demais orientações conhecidas = neutro. Orientação desconhecida fica
pendente. Esses alertas dependem da implantação e do clima local.

O veredito segue esta precedência:

1. Declividade a partir de 30%: terreno inviável pela regra da planilha, inclusive
   quando um percentual manual permite estimar o custo. Isso não afirma ilegalidade.
2. Sem matrícula individualizada: risco investigável.
3. Alguma resposta “Não” no checklist: risco investigável.
4. Implantação superior à referência de mercado: risco investigável.
5. Informações necessárias ou verificações pendentes: diagnóstico incompleto.
6. Sem os fatores anteriores: “Terreno seguro — classificação da planilha”.

A classificação não é certificação técnica ou jurídica. A interface informa que
esse diagnóstico se aplica à construção em terreno próprio. Diferentemente de uma
célula vazia tratada como zero, o app mantém resultados pendentes quando faltam
entradas necessárias. Em declividade a partir de 30%, o custo de contenção fica
sem estimativa automática, em vez de assumir zero por inviabilidade do modelo.
A base da obra é informada manualmente até a integração com o orçamento do projeto.

## Persistência

```mermaid
erDiagram
    users ||--o{ projects : possui
    projects ||--o| project_lands : tem
    project_lands ||--|{ land_checks : registra
    users o|--o{ land_checks : responde
```

- `project_lands`: FK de projeto com índice único, dados físicos, referência de
  mercado com fonte/data, estimativas, observações e versão da análise.
- `land_checks`: seis chaves fixas, resposta, observação, responsável e data;
  índice único por ficha e chave. A aplicação exige o conjunto completo.
- Enums são strings no PostgreSQL, controladas por `Ecto.Enum` nos schemas.
- Constraints garantem unicidade, referências e limites numéricos. Ficha e
  checklist são gravados atomicamente. A exclusão do projeto remove os registros.

## Validar o PR

```sh
mix ecto.migrate
mix phx.server
```

Não inicie outro servidor se a porta 4000 já estiver ocupada.

- Crie uma ficha com área 300, preço 300000, referência 320000, declividade 2,
  base da obra 500000, ambas as redes disponíveis e infraestrutura 0. A análise deve mostrar desconto 6,3%,
  contenção R$ 0,00, implantação R$ 300.000,00 e diferença R$ 20.000,00.
- Com as duas redes disponíveis, apague o custo de infraestrutura: o cálculo mantém
  zero para essa parcela. Marque uma rede indisponível: sem custo informado, a
  implantação deve aguardar informação.
- Informe declividade 15: o percentual de referência passa a 15%. Informe um
  percentual manual de 7: a análise deve identificar o percentual informado.
- Marque uma verificação “Não”, salve e confira resposta, observação, data e resumo.
- Edite, informe área zero e confirme o erro sem perder os valores digitados.
- Entre com outro usuário e tente acessar as três rotas do projeto: acesso negado.
- Confira as páginas em 390 px e no desktop, inclusive navegação pelo teclado.

```sh
mix precommit
```

O gate inclui qualidade, análise estática e cobertura mínima de 100%. Os testes
LiveView verificam DOM, interações e navegação; testes de domínio verificam banco,
constraints, escopo e cálculos. Deploy usa a rotina de migrations já configurada.

## Valores monetários

Os quatro campos de entrada — preço anunciado, referência de mercado, base da
obra e solução de água/esgoto — e os resultados monetários usam `Money`. O input
compartilhado `type="money"` é texto com teclado decimal e formatação brasileira
ao sair do campo; não tem setas de incremento. Aceita `320.000,12`, `320000,12`,
`320000.12` e valores inteiros em reais. Um ponto seguido por três dígitos é
separador de milhar (`1.234` = mil duzentos e trinta e quatro reais).

`CasaEmDia.Currency` valida todo o texto antes de convertê-lo: letras, agrupamento
inválido, moedas diferentes de BRL, floats e frações de centavo são rejeitados.
Na API do contexto, strings, inteiros e Decimal representam reais; `%Money{}` já
representa centavos, conforme a biblioteca. Exemplo: `Money.new(123, :BRL)` = R$ 1,23.

A migration adicional converte os valores existentes multiplicando por 100 e
preserva nulos. A reversão divide por 100 e restaura o tipo decimal. Se houver
frações de centavo em registros antigos, a migration aborta atomicamente com uma
mensagem; esses valores precisam ser resolvidos explicitamente antes do deploy.
Não há arredondamento silencioso dos dados existentes.

Referências: [Money](https://money.hexdocs.pm/readme.html) e
[API Money](https://money.hexdocs.pm/Money.html).
