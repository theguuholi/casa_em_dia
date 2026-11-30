# Catálogo IBGE

Snapshot obtido em 2026-11-30 da API oficial do IBGE:

- https://servicodados.ibge.gov.br/api/v1/localidades/estados
- https://servicodados.ibge.gov.br/api/v1/localidades/municipios

27 unidades federativas e 5.571 municípios. Códigos IBGE são preservados como IDs.
O vínculo com a UF usa a região imediata/intermediária, disponível também para
municípios recentes sem microrregião. `search_name` remove acentos e usa minúsculas
para busca local. Demais metadados geográficos da resposta foram omitidos.

A importação atualiza nomes e vínculos pelo ID, sem apagar localidades ou projetos.
Atualizações do snapshot devem ser revisadas em PR, conferindo contagens, IDs
únicos, vínculos e mudanças de nomes. A aplicação não acessa a API em runtime.

SHA-256 do arquivo ibge.json: `ca0fb39743529cd8a8c37666f04cf2777b4910aae569461a211b54ec5794cf27`
