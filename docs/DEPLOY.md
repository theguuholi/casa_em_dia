# Deploy no Gigalixir

Destino autorizado: app **alchemistdrops**, substituindo o código anterior e
preservando os domínios cadastrados. O release Elixir se chama **casa_em_dia**.
Será usado um **novo banco PostgreSQL**; não reutilize a DATABASE_URL antiga.

## Preparação antes de ativar

1. No console Gigalixir, em `alchemistdrops` → configuração, cadastre:
   - `DATABASE_URL`: conexão do novo banco, com senha escapada como URL.
   - `SECRET_KEY_BASE`: gere com `mix phx.gen.secret` e cole no console.
   - `PHX_HOST`: domínio principal já cadastrado, sem `https://` ou caminho.
     Preserve o valor atual se ele for o domínio desejado.
   - `POOL_SIZE`: número de conexões permitido pelo novo provedor (padrão 10).
   - Produção usa `ssl: true`, com validação de certificado pelo Postgrex.
     Para o banco free do Gigalixir, configure `POOL_SIZE=2`.
   - Remova qualquer override antigo de `MIX_ENV` que não seja `prod`.

   O Procfile ativa `PHX_SERVER` ao iniciar o servidor. Não é necessário SSH
   para migrations. Não coloque credenciais em arquivos versionados ou no PR.
   Configure o banco enquanto o app antigo estiver parado, como está atualmente.
   O usuário PostgreSQL precisa criar tabelas, índices e a extensão `citext`.

2. Cadastre os secrets do repositório GitHub (os comandos pedem os valores):

   ```sh
   gh secret set GIGALIXIR_EMAIL --repo theguuholi/casa_em_dia
   gh secret set GIGALIXIR_API_KEY --repo theguuholi/casa_em_dia
   ```

   Use o e-mail da conta e uma API key do Gigalixir. A chave não é a senha do
   banco. Não reutilize uma chave SSH; a action v1 não precisa dela.

3. O app foi encontrado com **zero réplicas**. No console, configure uma réplica
   quando estiver pronto para colocar o Casa em Dia no ar. Faça isso depois de
   preparar banco e secrets. Ajuste o tamanho conforme o plano contratado.
   Se houver um release antigo, escalar antes de substituí-lo pode iniciá-lo;
   nesse caso mantenha zero réplicas até o novo build ser enviado e então escale
   durante a espera de rollout do primeiro deploy (10 minutos).

4. Como o app tinha outro código, limpe o cache no primeiro deploy:

   ```sh
   gh variable set GIGALIXIR_CLEAN_BUILD --body true --repo theguuholi/casa_em_dia
   ```

   Após o primeiro deploy bem-sucedido, altere essa variável para `false` para
   reutilizar o cache e acelerar os próximos builds.

5. Só depois de confirmar o banco novo e as configurações, habilite o deploy:

   ```sh
   gh variable set GIGALIXIR_DEPLOY_ENABLED --body true --repo theguuholi/casa_em_dia
   ```

## Depois do merge

Cada push em `master` passa por Quality (Credo/Sobelow/assets), Dialyzer e testes
com cobertura mínima de **100%**. Só então o job Deploy envia exatamente o commit
validado para `alchemistdrops`. PRs nunca fazem deploy. A chave de ativação ausente
ou diferente de `true` mantém o job desativado, evitando uso acidental do banco antigo.

Para executar depois de configurar os secrets, ou repetir um deploy:

```sh
gh workflow run pull-request.yml --ref master -f deploy=true --repo theguuholi/casa_em_dia
```

Esse comando também roda todos os checks. Acompanhe o job no GitHub Actions e os
logs no console Gigalixir. Confira a página inicial, login/cadastro e HTTPS nos
domínios existentes. A action aguarda o rollout por até 600 segundos; zero réplicas
não constitui validação de uma aplicação disponível.

## Build e migrations

O buildpack Elixir usa `.tool-versions` e executa `mix assets.deploy` depois de
compilar. O buildpack de releases gera o release, incluindo `rel/overlays/Procfile`.
Não há instalação npm adicional: os wrappers Mix de Tailwind e esbuild baixam os
binários usados pelo projeto.

O comando de startup executa `CasaEmDia.Release.migrate()` antes do servidor.
Migrations já aplicadas são ignoradas, Ecto controla a concorrência e uma falha
impede o servidor de iniciar (`&&`). Após as migrations, importa o catálogo IBGE
versionado de forma idempotente, sem acesso à API externa. Não executa seeds
genéricos nem rollback automático. O catálogo adiciona 5.598 registros; considere
esse volume ao dimensionar o limite de linhas do banco.
Migrations longas exigem planejamento separado por causa do timeout de startup.

HTTPS termina no proxy do Gigalixir; Phoenix usa `x-forwarded-proto` para evitar
loops de redirecionamento. O banco novo não recebe tabelas ou usuários do app antigo.

## Operação

Para suspender próximos deploys automáticos:

```sh
gh variable set GIGALIXIR_DEPLOY_ENABLED --body false --repo theguuholi/casa_em_dia
```

Isso não interrompe um deploy já iniciado. Para voltar código, reverta o commit em
`master` e passe pelo CI. Mudanças de banco precisam ser compatíveis com a versão
anterior; voltar código não desfaz migrations. Configure backups no novo provedor.

Em produção, o mailer usa Brevo com `BREVO_API_KEY` e `MAIL_FROM` obrigatórios.
`MAIL_FROM` deve ser um remetente ativo e autorizado na conta Brevo. O transporte
HTTP reutiliza Finch. Desenvolvimento mantém o adapter Local e testes usam Test.
Nunca habilite o adapter Local em produção: o armazenamento local está desativado.
Se a entrega falhar depois da criação da conta, o cadastro orienta a entrar com
senha e reenviar a confirmação, sem derrubar o LiveView nem pedir novo cadastro.
Verificar remetente na API não garante entrega na caixa de entrada; a validação
final de envio deve ser feita pelo responsável após o deploy.

Referências: [releases](https://docs.gigalixir.com/modify-app/releases),
[migrations no startup](https://docs.gigalixir.com/database),
[action oficial](https://github.com/gigalixir/gigalixir-action).

## Banco recriado e migrations pelo terminal

Ao excluir e recriar um banco, o Gigalixir só preenche `DATABASE_URL` se ela ainda
não existir. Copie a URL do banco novo para a configuração do app; confira o nome
do banco, não apenas o host. Uma URL antiga continua inválida mesmo com SSL.
Para releases anteriores à configuração SSL, acrescente `?ssl=true` à URL
(ou `&ssl=true` se já houver parâmetros). Nunca publique essa URL em logs ou Git.

O comando `gigalixir ps:migrate` depende de SSH e de uma réplica funcionando.
Se a migration de startup falhar, corrija a conexão e reinicie o app: o Procfile
já executa as migrations pendentes automaticamente, tanto após deploy pela
pipeline quanto após um restart. Não execute `ecto.drop` para corrigir conexão.

Para o banco **local de desenvolvimento**:

```sh
mix ecto.create
mix ecto.migrate
```

Para executar do seu computador contra o banco **de produção**, com a nova
`DATABASE_URL` fornecida de forma segura no ambiente e `SECRET_KEY_BASE`
configurada no ambiente (runtime de produção exige ambas):

```sh
MIX_ENV=prod mix ecto.migrate
```

Confirme o destino antes desse comando e mantenha o app parado se o banco free
já estiver usando as duas conexões. O comando local de produção usa o mesmo SSL
da release. Desenvolvimento e testes continuam usando o PostgreSQL local sem
exigir TLS. Não use `gigalixir run mix ecto.migrate` como substituto neste projeto:
a imagem de produção usa release, não o ambiente Mix de desenvolvimento.

Referência: [configuração e limites do banco free](https://docs.gigalixir.com/database/free-tier).

## Origem do LiveView

O domínio temporário é `alchemistdrops.gigalixirapp.com`. Configure:

```sh
gigalixir config:set -a alchemistdrops PHX_HOST=alchemistdrops.gigalixirapp.com
```

`PHX_HOST` contém apenas o domínio, sem protocolo nem `/users/log_in`. Phoenix
usa esse host para URLs e para validar a origem dos sockets. Não desative
`check_origin`. Se adicionar domínios simultâneos no futuro, configure uma lista
explícita de origens HTTPS autorizadas. Após alterar o host, recarregue a página.
