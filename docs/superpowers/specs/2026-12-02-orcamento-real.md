# Orçamento real

Implementar aba 5 e integrar seu custo à Decisão de caminho, na branch caminho.
Usuário autorizou execução e delegou UX. Tela: total e capital no topo, composição
dos custos, ajustes com autosave e fontes readonly. Componentes locais.

Área construída exata vem de Ambientes; estado e padrão vêm do projeto. Capital
disponível é campo opcional do projeto, sem importar o capital pessoal da planilha.
CUB segue a tabela estática da planilha, identificado como referência, não cotação
atual: SP normal 2609.74, SC normal 3366.02, outros normal 2400; baixo1700 e alto3500.
Acabamento baixo1, normal1.2, alto1.75. Base=área*CUB*acabamento.
Honorários iniciais80 reais/m², fundação6%, taxas4%, editáveis. Subtotal=base+honorários+fundação+taxas.
Reserva: construção nova baixo10%, normal13.5%, alto15%; reforma até20anos17.5%, acima20anos22.5%.
Tipo e idade editáveis na seção Reserva técnica; não implementar fluxo de caixa.
Mesmas opções da aba9, incluindo Não se aplica (obra nova). Na fórmula fonte,
reforma com idade não aplicável usa17.5%; preservar regra.
Total=subtotal*(1+reserva), diferença=capital-total. Sem capital: exibir Não informado,
nunca capital0. Decimais exatos até a apresentação. Novos orçamentos calculam com
parâmetros iniciais explícitos; alterações válidas persistem, inválidas mantêm resumo.

Na Decisão: orçamento não contém preço do terreno. Construir soma Terreno somente
se resposta Já tem terreno? for Não; preço ausente soma0 conforme IF da planilha,
com aviso ao lado para não esconder valor ausente. Resposta desconhecida mantém
custo pendente até ser informada. Prazo continua pendente do Cronograma.
Recomendação mínima entre Construir/Reformar/Comprar, nunca Esperar. Recomendar
somente quando os custos aplicáveis e propriedade forem conhecidos; empate segue
ordem Construir, Reformar, Comprar. Nenhum cálculo depende de tolerância/tempo.

Usar Money nos inputs, Decimal nos cálculos, padrões do projeto; migration aditiva,
proprietário em todos os contextos, locking e erro de primeira gravação concorrente.
