# Fechamento da etapa de preparação dos dados (ETL)

**Data:** 03/12/2026
**Situação:** tabelas de volume e de preço aprovadas (D16 e D20). Fechamento **aprovado pelo usuário** em 03/12/2026 (D22). Regra de exibição dos alertas de cobertura: D21.
**Referências:** especificação v2.3 (`docs/especificacao_dashboard.md`) e decisões D01–D22 (`docs/decisoes_metodologicas.md`).

Período de todas as tabelas: **out/2021 a out/2026** (61 meses; 11 semestres, sendo 2S2021 e 2S2026 parciais). Todas as tabelas estão em `data/processed/`, em CSV com separador `;`, ponto decimal e UTF-8, exceto a base de registros, que está em Parquet.

## 1. Tabelas finais

### Volume destinado aos postos revendedores
Fonte: ANP, vendas de combustíveis por segmento, segmento Posto Revendedor. Produtos: Gasolina C e Etanol hidratado.

| Arquivo | Granularidade | Registros | Uso no dashboard |
|---|---|---:|---|
| `volume_revenda_mensal_uf.csv` | mês × UF × produto | 3.294 | base interna e consultas do assistente |
| `volume_revenda_semestral_uf.csv` | semestre × UF × produto | 594 | gráfico de volume com filtro por UF |
| `volume_revenda_semestral_brasil.csv` | semestre × produto | 22 | gráfico de volume, Brasil |

### Preço de revenda
Fonte: LPC. Produtos: Gasolina comum, Gasolina aditivada, Etanol hidratado, Diesel S500 e Diesel S10, sempre separados, em R$/litro.

| Arquivo | Granularidade | Registros | Uso no dashboard |
|---|---|---:|---|
| `lpc_registros.parquet` | registro de coleta, com origem e marcações | 4.381.180 (4.381.166 no cálculo) | auditoria e recálculos |
| `preco_mensal_municipio.csv` | mês × município × produto | 121.265 | variação entre períodos escolhidos pelo usuário (municípios comuns) |
| `preco_mensal_uf.csv` | mês × UF × produto | 8.226 | KPIs e mapa com período filtrado |
| `preco_mensal_brasil.csv` | mês × produto | 305 | KPIs com período filtrado |
| `preco_semestral_municipio.csv` | semestre × município × produto | 23.342 | apoio ao assistente |
| `preco_semestral_uf.csv` | semestre × UF × produto, com variação por municípios comuns e aviso de comparabilidade | 1.484 | mapa, gráfico de preços por UF |
| `preco_semestral_brasil.csv` | semestre × produto, com variação por municípios comuns | 55 | gráfico de preços, KPIs |
| `cobertura_mensal_uf.csv` | mês × UF × produto (todas as combinações) | 8.235 | tooltips e avisos de cobertura |
| `cobertura_mensal_brasil.csv` | mês × produto | 305 | avisos de cobertura |

## 2. Logs e validações (`data/processed/qualidade/`)

| Arquivo | Conteúdo | Linhas |
|---|---|---:|
| `validacoes_volume.csv` | verificações V01–V30 do volume | 30 (29 OK, 1 informativa) |
| `validacoes_preco.csv` | verificações P01–P36 do preço | 36 (30 OK, 6 informativas) |
| `negativos_fontes.csv` | saldos negativos das fontes de volume baixadas (nenhum na tabela final) | 292 |
| `lpc_log_tratamento.csv` | contagem por etapa e regra (T1–T7) | 13 |
| `lpc_linhas_vazias.csv` | linhas vazias do LPC (jan/2023, diesel e GNV) | 1 (1.477 linhas) |
| `lpc_duplicadas_exatas.csv` | grupos de cópias idênticas (14 excedentes fora do cálculo) | 28 |
| `lpc_conflitos_mesmo_posto_dia.csv` | mesmo posto e dia com dois preços (mantidos) | 8 |
| `lpc_precos_atipicos.csv` | preço atípico (mantido) | 1 |
| `integridade_originais.csv` | hash SHA-256 de cada original comparado com o manifesto | 110 |

Nenhuma verificação falhou. As informativas registram fatos que não são erros:
- não há negativos na tabela de volume;
- 9 combinações estão sem coleta;
- há meses e combinações com cobertura reduzida;
- há 1 preço atípico;
- 168 variações por UF têm baixa comparabilidade.

## 3. Arquivos de origem, integridade e reprodução

### 3.1 Inventário final (reconciliado em 03/12/2026)

O manifesto (`docs/manifesto_downloads.csv`) tem **110 itens**: 109 arquivos baixados com sucesso e 1 falha registrada.

| Fonte | Itens | Arquivos | Etapa em que foram baixados |
|---|---:|---|---|
| LPC | 96 | 95 arquivos de dados e 1 PDF de metadados (detalhe abaixo) | Download inicial (inventário aprovado) |
| SIMP | 3 | `liquidos.zip` | Download inicial |
| | | `metadados-vendas-combustiveis-por-segmento.pdf` | Autorização do usuário (PDF de metadados) |
| | | `vendas-combustiveis-segmento-m3.csv` | Autorização do usuário (comparação numérica) |
| F3 | 6 | NT (PDF), 3 planilhas mensais e 2 semanais | Download inicial |
| IBGE | 2 | Malha das UFs (GeoJSON) e lista de estados (JSON) | Download inicial |
| Diesel por tipo | 2 | CSV e PDF de metadados | Opção C, autorizada pelo usuário |
| **Total baixado** | **109** | | |
| SIMP (falha) | 1 | `metadados-liquidos.zip` | Download inicial: **erro HTTP 404** |

Detalhe dos 96 itens do LPC: 1 PDF de metadados; `ca-2021-02.csv`; os zips `precos-semestrais-ca.zip` e `ca-2022-02.zip`; e 92 arquivos mensais (24 em 2023, 24 em 2024, 24 em 2025 e 20 em 2026).

**Reconciliação 96 × 109.** Os "96 arquivos" citados na validação do preço (P32) eram **só os do LPC**. Os 109 são **todos os originais**, de todas as fontes. Nenhum arquivo foi acrescentado depois da validação do preço; a diferença de 13 são os arquivos das outras fontes, baixados nas etapas listadas acima.

**Falha 404:**
- O PDF de metadados do SIMP `liquidos.zip` (link ANP `.../resolveuid/05e4c87555a840e8bb67823f96c775ed`) respondeu HTTP 404 em 03/12/2026 às 12:49.
- O corpo da resposta (`{"error_type": "NotFound"}`, 26 bytes) foi guardado como `data/raw/simp/docs/metadados-liquidos.zip.falha_http404`, para registro. Esse arquivo não é dado e não tem hash no manifesto.
- Os outros links `resolveuid` da mesma página também estavam quebrados.

`data/raw/` tem 110 arquivos: os 109 originais e o registro da falha. O manifesto e a pasta conferem um a um.

**Integridade:** os 109 originais têm SHA-256 idêntico ao do manifesto, conferido em 03/12/2026 (`qualidade/integridade_originais.csv`).

### 3.2 Origem de cada tabela final

| Tabela | Arquivos de origem |
|---|---|
| `volume_revenda_*` | `data/raw/simp/segmento/vendas-combustiveis-segmento-m3.csv`; `data/raw/ibge/localidades_estados_ibge.json` |
| `lpc_registros`, `preco_*`, `cobertura_*` | `data/raw/lpc/semestral/ca-2021-02.csv`; cópias extraídas de `precos-semestrais-ca.zip` e `ca-2022-02.zip` (em `data/extracted/lpc/semestral/`); `data/raw/lpc/mensal/2023–2026/*` (92 arquivos); `data/raw/ibge/localidades_estados_ibge.json` |
| Validações de UF/mapa | `data/raw/ibge/malha_uf_br_ibge.geojson` |
| `negativos_fontes` | arquivo de segmento; cópias extraídas de `liquidos.zip` (`data/extracted/simp/liquidos/`); CSV de diesel por tipo |

### 3.3 Reprodução

Os originais em `data/raw/` nunca são alterados. Os zips são extraídos para `data/extracted/` e os dados tratados vão para `data/processed/`. Da raiz do projeto:
1. `powershell -File scripts/02_extrair_e_inspecionar.ps1`: extrai os zips para `data/extracted/` (necessário para o LPC de 2022 e para o SIMP).
2. `duckdb -no-agent -c ".read scripts/14_gerar_tabela_volume_final.sql"` e depois `15_validar_tabela_volume_final.sql`.
3. `duckdb -no-agent -c ".read scripts/17_consolidar_lpc_precos.sql"` e depois `18_validar_tabelas_preco.sql`.
4. Conferir os hashes dos originais contra o manifesto (procedimento registrado em `qualidade/integridade_originais.csv`).

Ferramenta: DuckDB CLI v2.0.1.

## 3A. Regras finais aplicadas

**Volume** (D01–D03, D05, D09–D11):
- Fonte: arquivo de vendas por segmento, Posto Revendedor; Gasolina C e Etanol hidratado.
- Valores como publicados: sem imputação, sem zeros criados e sem negativos na tabela.
- UFs pelo código IBGE; "NI" nunca é atribuída a um estado.
- Saldos negativos das fontes: mantidos e registrados em log, com a anotação "Saldo líquido negativo registrado na fonte — causa não confirmada.".
- Em m³ e em milhões de litros (m³ ÷ 1.000).
- Variação só entre semestres completos consecutivos.

**Preço** (D04, D06, D08, D13, D17–D20):
- Fonte: LPC; 5 produtos sempre separados, em R$/litro; GNV fora.
- Tratamentos T1–T7 (`docs/tratamento_lpc_precos.md`): nada é apagado da base; só as 14 cópias idênticas excedentes saem do cálculo.
- Média simples dos registros válidos. Postos = CNPJs distintos; municípios = pares UF + município.
- Variação semestral só com municípios comuns e só entre semestres completos consecutivos.
- Aviso de baixa comparabilidade quando há menos de 3 municípios comuns.
- Alerta de cobertura: abaixo de 90% da mediana mensal de cada UF e produto (no Brasil, de cada produto), sobre os meses com coleta. Só sinaliza.
- Preço atípico: só sinaliza.

## 4. Limitações e alertas que o dashboard deve exibir

| # | Tema | O que o dashboard deve fazer | Dados |
|---|---|---|---|
| 1 | Semestres parciais (2S2021: 3 meses; 2S2026: 4 meses) | Destacar como parciais; variação "não comparável" em 2S2021, 1S2022 e 2S2026 | `situacao_semestre`, `situacao_variacao` |
| 2 | Cobertura reduzida da pesquisa de preços | Mostrar postos e municípios junto das médias; sinalizar "Cobertura reduzida" sem ocultar o período. No Brasil: out–dez/2022, jul–dez/2024 e ago–out/2025 em todos os produtos; jan/2023 em todos menos o Diesel S500; jun–jul/2025, nov/2025 e jan/2026 só no Diesel S500 (queda estrutural da oferta). Por UF: 3.030 de 8.235 combinações | `cobertura_mensal_*` → `alerta_cobertura` |
| 3 | Combinações sem coleta (AP Diesel S500: 7 meses; AP Etanol: 1; SE Diesel S500: 1) | Mostrar "Sem coleta no mês"; nunca zero nem interpolação | `alerta_cobertura = Sem coleta no mês` |
| 4 | Baixa comparabilidade por UF (168 variações; o DF tem sempre 1 município, o AP de 1 a 2) | Exibir a variação com o aviso | `aviso_comparabilidade` |
| 5 | Amostra menor a partir de jul/2024 (351–417 municípios, contra cerca de 460 antes) | Explicar que o nível do preço reflete a amostra do período; a variação usa municípios comuns | `municipios`, `municipios_comuns` |
| 6 | Média simples da amostra | Dizer que o valor representa os postos pesquisados, não todos os postos | — |
| 7 | Diesel sem volume | Com diesel selecionado, o gráfico de volume mostra a mensagem de indisponibilidade (D15) | — |
| 8 | Preço e volume separados | Sem gráfico combinado; o assistente descreve as séries separadamente (D12) | — |
| 9 | Volume de Gasolina C | A legenda diz que inclui gasolina comum, aditivada e premium | — |
| 10 | Volume = vendas das distribuidoras aos postos | Nunca chamar de consumo individual nem de volume por posto | — |
| 11 | Variação entre períodos escolhidos pelo usuário | Calcular a partir de `preco_mensal_municipio`, só com municípios comuns, sem cruzar semestre parcial com completo como "comparável" | `preco_mensal_municipio` |
| 12 | Preço atípico (1 registro) e conflito de preço no mesmo posto e dia (8 registros) | Nada visível; estão nos logs, para auditoria | logs |
| 13 | Causas inferidas (linhas vazias, duplicadas, saldos negativos, UF "NI") | O assistente não atribui causa confirmada; para negativos usa "Saldo líquido negativo registrado na fonte — causa não confirmada." | — |

## 5. O que não foi preparado nesta etapa (fora de escopo ou pendente)

- **F3 (preço de distribuição):** baixado e perfilado, mas **não validado** contra o LPC. Pela especificação, não aparece até ser validado.
- **SIMP complementar:** nenhuma tabela de visual complementar foi gerada. Cada visual depende de aprovação própria (D05).
- **Volume de diesel, GNV e volume por tipo de gasolina ou etanol:** não calculáveis ou fora desta versão.
