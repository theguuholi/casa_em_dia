# Terreno do projeto

Cada projeto pode ter uma ficha de terreno. O endereço, a cidade e o estado vêm do
projeto; a ficha reúne dados físicos, estimativas e seis verificações documentais.
O acesso usa `Accounts.Scope` e autoriza o projeto antes de qualquer leitura ou
escrita. As rotas ficam na sessão autenticada existente.

## Uso

1. Abra **Meus projetos**, escolha um projeto e clique em **Terreno**.
2. Clique em **Cadastrar terreno**. A área é obrigatória; dados desconhecidos podem
   permanecer em branco ou em “A confirmar”.
3. Informe preços, referência de mercado, declividade e estimativas de custos.
4. Responda ao checklist e registre observações ou referências dos documentos.
5. Confira a análise e clique em **Salvar terreno**. Alterar um campo atualiza a
   prévia, mas não grava. **Editar terreno** permite continuar depois.

Água e esgoto são informados separadamente. A presença de rede não transforma
automaticamente o custo adicional em zero. O custo zero precisa ser informado.
As verificações começam pendentes e aceitam sim, não e não se aplica. Cada alteração
de resposta ou observação registra o usuário responsável e o horário UTC.
Não há upload de arquivos neste fluxo; a gestão de documentos é uma feature separada.

## Cálculos v1

Todos os cálculos usam `Decimal`. Entradas aceitam até quatro casas decimais;
resultados monetários usam duas, com arredondamento half-up. Valores calculados
não são aceitos do cliente nem armazenados como se fossem entradas.

| Resultado | Regra |
| --- | --- |
| Desconto sobre referência | `(referência − preço anunciado) / referência × 100`, uma casa decimal |
| Contenção estimada | `base estimada da obra × percentual / 100` |
| Implantação estimada | `preço anunciado + contenção + infraestrutura adicional` |
| Diferença para referência | `referência − implantação estimada` |
| Respostas negativas | Quantidade de “Não” nas seis verificações |
| Pendências | Quantidade de “Pendente” nas seis verificações |

Referência zero não permite calcular desconto. Se faltar um componente, o resultado
que depende dele fica **Aguardando informação**, inclusive quando o percentual de
contenção é zero e a base da obra ainda não foi informada. Taxas de fechamento e
outros custos não cadastrados não integram a implantação exibida.

O percentual informado pelo usuário prevalece. Na sua ausência, a v1 oferece estas
**hipóteses ilustrativas**, identificadas na interface:

| Declividade | Percentual de referência sobre a base da obra |
| --- | --- |
| Abaixo de 5% | 0% |
| De 5% a menos de 15% | 5% |
| De 15% a menos de 30% | 15% |
| 30% ou mais, ou desconhecida | Sem estimativa automática |

Essas faixas não constituem regra legal nem dimensionamento técnico. Orientação
solar é registrada para avaliação conforme a implantação; não determina sozinha
um alerta favorável ou desfavorável. O resumo documental mostra pendências e
respostas negativas, sem emitir “Terreno seguro” ou aprovação oficial.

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
  base da obra 500000 e infraestrutura 0. A análise deve mostrar desconto 6,3%,
  contenção R$ 0,00, implantação R$ 300.000,00 e diferença R$ 20.000,00.
- Apague o custo de infraestrutura: a implantação deve aguardar informação.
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
