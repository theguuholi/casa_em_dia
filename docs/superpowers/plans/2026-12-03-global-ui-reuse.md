# Reúso global de estilos

Autorização: ampliar o refactor a todas as páginas, adaptando o design sem perder qualidade.
Execução: superpowers:executing-plans, com revisão independente final.

## Decisões
- Reutilizar classes de superfície, títulos, ajuda, detalhes, campos e ações; manter wrappers semânticos e IDs.
- Usar tokens da aplicação também nos componentes compartilhados; preservar cores semânticas de erro/sucesso.
- Conservar layouts root/app e suas responsabilidades, sem novos function components.
- Grids particulares ficam no HEEx; CSS deve descrever padrões e não nomes de páginas.
- FormComponents ganha um modo de espaçamento compacto para o wizard, eliminando overrides com !important. Mesmo contrato de eventos, slots, CSRF e campos.
- Manter navegação por etapas, diagnóstico, barra fixa com safe-area, redução de movimento e destaque do caderno da landing.

## Etapas
- [x] Migrar landing, autenticação, conta e projetos para padrões comuns.
- [x] Migrar terreno e retirar overrides de formulário; alinhar componentes já migrados.
- [x] Verificar testes, todas as famílias de páginas no navegador, teclado e responsividade; revisão independente.
- [x] Atualizar documentação e publicar no PR35.

Não alterar dados do usuário, regras de negócio, textos de produto ou fluxos de autenticação. QA usa conta temporária removida ao final.


## Evidências
- CSS final: 43 linhas, somente tokens/base, primitivas compartilhadas e shell. Eliminados seletores por página e !important do wizard.
- Mix precommit: 344 testes, zero falhas, cobertura 100%; Credo e Dialyzer aprovados.
- Navegador: sete rotas públicas (incluindo tokens QA de confirmação/reset) em 390/1280px e dez rotas autenticadas em 390/768/1280px, sem overflow horizontal.
- Quatro etapas do terreno percorridas pelos botões em celular/desktop; barra fixa permanece no viewport e último conteúdo pode ser rolado acima dela. Capturas de landing, login, projetos, conta e terreno inspecionadas.
- Revisão independente: corrigida documentação duplicada no novo atributo compact; nenhuma outra regressão funcional identificada.
- Dados QA locais removidos após verificação. Nenhum e-mail enviado, nenhum dado do usuário alterado.
