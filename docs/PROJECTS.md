# Cadastro de projetos

Cada usuário pode criar, consultar, editar e excluir seus projetos em `/projects`.
O proprietário vem de `current_scope.user`, nunca do formulário.
`Accounts.Scope.for_user/1` é construído pelo plug `fetch_current_scope_for_user`
e pelo hook `mount_current_scope`, a partir do token autenticado. Os contextos
recebem `%Accounts.Scope{}` como primeiro argumento e filtram `owner_id`.
Sessões anônimas têm scope nil. O usuário continua sendo o dono do projeto;
Scope é contexto de acesso em memória, não uma tabela.

O padrão segue [a documentação de scopes do Phoenix](https://phoenix.hexdocs.pm/scopes.html).
O projeto mantém Phoenix 1.7: a configuração `:scopes` descreve o contrato para
os geradores 1.8, mas os geradores atuais ainda precisam de revisão manual. Consultas e alterações
são limitadas ao proprietário, inclusive quando um ID é enviado manualmente.

## Dados

Projetos usam UUID e guardam nome, endereço livre, cidade (código IBGE), aprovação
de financiamento, prazo em meses, moradores atuais, moradores em 10–15 anos e
padrão pretendido. Prazo e quantidades são inteiros positivos. O padrão usa
`Ecto.Enum` (`low`, `normal`, `high`) com armazenamento `string` no PostgreSQL.

Estados e cidades têm o código oficial IBGE como chave primária inteira. O estado
é derivado da cidade no projeto: `state_id` é virtual no formulário. Ao trocar o
estado, a cidade é limpa; o servidor também valida que a cidade pertence ao estado.
O select de cidade lista todas as cidades do estado escolhido, sem campo de busca adicional.

```mermaid
erDiagram
  USERS ||--o{ PROJECTS : possui
  STATES ||--o{ CITIES : contem
  CITIES ||--o{ PROJECTS : localiza
```

O endereço permanece livre. A combinação cidade + endereço com espaços normalizados
e sem distinção de maiúsculas gera um aviso de possíveis duplicados do próprio
usuário. O aviso não bloqueia outra obra no mesmo endereço e não revela projetos
de outros usuários. Não há índice único global de endereço.

## Catálogo IBGE

O snapshot oficial está em `priv/geography/ibge.json`, com origem e checksum no
README do diretório. A importação atualiza registros pelo código IBGE e pode ser
repetida. Não remove localidades ausentes nem depende da rede durante cadastro ou
deploy. Atualizações do snapshot devem passar por revisão, preservando referências.

Para preparar um banco local existente:

```sh
mix ecto.migrate
mix run priv/repo/seeds.exs
```

`mix setup` já inclui esses passos. Em produção, `CasaEmDia.Release.migrate/0`
aplica as migrations e importa o catálogo antes do servidor iniciar. Não exige
um comando manual depois do merge. O catálogo ocupa 5.598 linhas (27 UFs e 5.571
municípios), além das tabelas do produto.

## Escopo

Este cadastro não calcula CUB, orçamento ou financiamento e não inclui documentos,
etapas de obra ou compartilhamento. O padrão de construção é apenas uma referência
para funcionalidades futuras. Excluir um usuário exclui seus projetos; cidades e
estados referenciados não podem ser excluídos.

Os testes cobrem isolamento por usuário, dados inválidos, restrições no banco,
seleção dependente de estado/cidade, CRUD LiveView e importação idempotente.
