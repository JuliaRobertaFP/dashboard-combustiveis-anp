# Inventário de fontes oficiais da ANP — proposta para aprovação

Projeto: Dashboard do Mercado Brasileiro de Combustíveis (distribuição e revenda no varejo)
Recorte: 01/10/2021 a 31/10/2026
Levantamento feito em: 03/12/2026, nas páginas oficiais da ANP (gov.br/anp). Nenhum arquivo foi baixado.

> Os períodos abaixo são os **anunciados pelas páginas da ANP**. A cobertura real (meses, produtos, UFs, municípios) só pode ser confirmada depois do download, na etapa de validação.

---

## 1. LPC — Série Histórica de Preços de Combustíveis (preços de revenda)

Página oficial: https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/serie-historica-de-precos-de-combustiveis
(página atualizada em 03/12/2026)

**Finalidade:** KPIs 1–4, mapa por UF, gráfico de evolução de preços, cobertura (postos e municípios) e interseção de municípios comuns.

### 1.1 Metadados

| Arquivo | Link |
|---|---|
| metadados-serie-historica-precos-combustiveis-1.pdf (atualizado em 06/03/2026) | https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/arquivos/shpc/metadados-serie-historica-precos-combustiveis-1.pdf |

### 1.2 Arquivos principais propostos (sem sobreposição de meses)

| Período do recorte | Arquivo | Link | Observação |
|---|---|---|---|
| out–dez/2021 | ca-2021-02.csv (2º sem. 2021) | https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/arquivos/shpc/dsas/ca/ca-2021-02.csv | Único formato disponível; filtrar só out–dez |
| jan–jun/2022 | precos-semestrais-ca.zip (1º sem. 2022) | https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/arquivos/shpc/dsas/ca/precos-semestrais-ca.zip | Nome fora do padrão: conferir se as datas são mesmo jan–jun/2022 |
| jul–dez/2022 | ca-2022-02.zip (2º sem. 2022) | https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/arquivos/shpc/dsas/ca/ca-2022-02.zip | — |
| jan/2023–out/2026 | Arquivos mensais (46 meses × 2 arquivos = 92) | ver 1.3 | Fonte única e homogênea para todo o trecho; evita o ca-2025-01.zip com problema |

Por que mensais a partir de 2023: os mensais só começam em jan/2023 e cobrem até out/2026 sem lacunas; o 2º semestre de 2026 (ca-2026-02) ainda não foi publicado; e a auditoria mostrou que `ca-2025-01.zip` contém dados de 2005. Usar uma única forma de arquivo por mês elimina o risco de duplicar registros entre mensal e semestral.

### 1.3 Arquivos mensais (jan/2023–out/2026)

Dois arquivos por mês: **Etanol Hidratado + Gasolina C** e **Óleo Diesel (S-500 e S-10) + GNV**.

Padrão de link 2023–2025 (regular):
- `https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/arquivos/shpc/dsan/{AAAA}/precos-gasolina-etanol-{MM}.csv`
- `https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/arquivos/shpc/dsan/{AAAA}/precos-diesel-gnv-{MM}.csv`

2026 (nomes irregulares — links exatos):

| Mês | Gasolina + Etanol | Diesel + GNV |
|---|---|---|
| jan/2026 | .../dsan/2026/01-dados-abertos-precos-gasolina-etanol.csv | .../dsan/2026/01-dados-abertos-precos-diesel-gnv.csv |
| fev/2026 | .../dsan/2026/02-cados-abertos-preco-gasolina-etanol.csv ⚠ grafia "cados" | .../dsan/2026/02-dados-abertos-precos-diesel-gnv.csv |
| mar/2026 | .../dsan/2026/03-dados-abertos-precos-gasolina-etanol.csv | .../dsan/2026/03-dados-abertos-precos-diesel-gnv.csv |
| abr/2026 | .../dsan/2026/04-dados-abertos-precos-gasolina-etanol ⚠ sem extensão | .../dsan/2026/04-dados-abertos-precos-diesel-gnv ⚠ sem extensão |
| mai/2026 | .../dsan/2026/05-dados-abertos-precos-gasolina-etanol.csv | .../dsan/2026/05-dados-abertos-precos-diesel-gnv.csv |
| jun/2026 | .../dsan/2026/06-dados-abertos-precos-2026-06-gasolina-etanol.csv | .../dsan/2026/06-dados-abertos-precos-2026-06-diesel-gnv.csv |
| jul/2026 | .../dsan/2026/07-dados-abertos-precos-gasolina-etanol.csv | .../dsan/2026/07-dados-abertos-precos-diesel-gnv.csv |
| ago/2026 | .../dsan/2026/08-dados-abertos-precos-2026-08-gasolina-etanol.csv | .../dsan/2026/08-dados-abertos-precos-2026-08-diesel-gnv.csv |
| set/2026 | .../dsan/2026/09-dados-abertos-precos-2026-09-gasolina-etanol.csv | .../dsan/2026/09-dados-abertos-precos-2026-09-diesel-gnv.csv |
| out/2026 | .../dsan/2026/10-gasolina-etanol.csv | .../dsan/2026/10-diesel-gnv.csv |

(prefixo `...` = `https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/arquivos/shpc`)

### 1.4 Arquivos semestrais só para conferência (opcional)

ca-2023-01.zip, ca-2023-02.zip, ca-2024-01.zip, ca-2024-02.zip, ca-2025-01.zip, ca-2025-02.zip, ca-2026-01.zip
(`.../shpc/dsas/ca/ca-AAAA-SS.zip`). Uso: comparar contagens com os mensais (como a auditoria fez para jul/2025). Não entram na base consolidada.

### 1.5 Fora do recorte / escopo (não baixar)

- Semestrais de 2004 a 1S2021: anteriores a out/2021.
- GLP P13 (semestral e mensal): botijão de 13 kg, não é combustível vendido em posto.
- "Quatro últimas semanas": dados móveis, já cobertos pelos mensais.

---

## 2. SIMP — Movimentação de derivados (volume destinado aos postos)

Página oficial: https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/dados-abertos-movimentacao-de-derivados-de-petroleo
(dados atualizados em 01/12/2026)

**Finalidade:** gráfico de evolução do volume destinado aos postos revendedores (Gasolina C, Diesel B, Etanol hidratado) e gráfico combinado preço × volume. Filtrar os mercados destinatários "POSTO DE COMBUSTÍVEIS - BANDEIRA BRANCA" e "POSTO DE COMBUSTÍVEIS - BANDEIRADO".

| Arquivo | Link | Período |
|---|---|---|
| Combustíveis líquidos — dados abertos (liquidos.zip) | https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/arquivos/mdpg/liquidos.zip | Série histórica num único zip; período inicial e último mês a confirmar após o download |
| Combustíveis líquidos — metadados (.zip) | https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/resolveuid/05e4c87555a840e8bb67823f96c775ed | — |

Não baixar: asfaltos, aviação, GLP, lubrificantes, solventes, TRR, fornecedores de etanol (venda direta), logística — fora do escopo de revenda em postos. (O zip de TRR só entraria se for aprovada a inclusão desse segmento, o que a especificação manda documentar.)

---

## 3. F3 — Preços de distribuição de combustíveis (complementar, só se validado)

Página oficial: https://www.gov.br/anp/pt-br/assuntos/precos-e-defesa-da-concorrencia/precos/precos-de-distribuicao-de-combustiveis
(séries atualizadas em 19/11/2026; a ANP publica até o último dia útil do mês seguinte, então out/2026 deve ser o último mês — a confirmar)

**Finalidade:** análise complementar de preço de distribuição, apenas onde produto, período e geografia forem validados contra o LPC. Nunca preenche preço de revenda.

| Arquivo | Link | Período / uso |
|---|---|---|
| Nota técnica — metodologia de agregação (nt.pdf) | https://www.gov.br/anp/pt-br/assuntos/precos-e-defesa-da-concorrencia/arquivos-precos/pdc/nt.pdf | Documentação obrigatória |
| Mensal — combustíveis líquidos — Estados | https://www.gov.br/anp/pt-br/assuntos/precos-e-defesa-da-concorrencia/arquivos-precos/pdc/mensal/combustiveis-liquidos-estados.xlsx | Granularidade compatível com o mapa por UF (critério: ≥3 distribuidoras na UF) |
| Mensal — combustíveis líquidos — Brasil | https://www.gov.br/anp/pt-br/assuntos/precos-e-defesa-da-concorrencia/arquivos-precos/pdc/mensal/combustiveis-liquidos-brasil.xlsx | Visão nacional |
| Mensal — combustíveis líquidos — 459 municípios do LPMCC | https://www.gov.br/anp/pt-br/assuntos/precos-e-defesa-da-concorrencia/arquivos-precos/pdc/mensal/combustiveis-liquidos-municipios.xlsx | Validação município × LPC |
| Semanal — combustíveis líquidos — municípios ago/2020 a dez/2023 | https://www.gov.br/anp/pt-br/assuntos/precos-e-defesa-da-concorrencia/arquivos-precos/pdc/semanal/combustiveis-liquidos-municipios-ago2020_a_dez2023.xlsx | Exigido pela especificação para a validação |
| Semanal — combustíveis líquidos — municípios desde 2024 | https://www.gov.br/anp/pt-br/assuntos/precos-e-defesa-da-concorrencia/arquivos-precos/pdc/semanal/combustiveis-liquidos-municipios_desde2024.xlsx | Completa a série semanal até 2026 |

Opcionais (não propostos agora): mensal Regiões; semanais Brasil/Regiões/Estados. Fora do escopo: combustíveis de aviação, GLP.

---

## 4. Itens fora da ANP que o projeto vai precisar (para decisão)

- **Malha geográfica das 27 UFs** para o mapa coroplético (ex.: IBGE). Não é dado da ANP.

## 5. Resumo da contagem

| Fonte | Arquivos de dados | Documentação |
|---|---|---|
| LPC | 3 semestrais + 92 mensais (+7 semestrais opcionais de conferência) | 1 PDF |
| SIMP | 1 zip | 1 zip de metadados |
| F3 | 5 xlsx | 1 PDF |

## 6. Pontos para confirmar após o download

1. Se os mensais 2023–2026 trazem os seis produtos (incluindo Gasolina Aditivada) e as mesmas 16 colunas.
2. Se `precos-semestrais-ca.zip` contém de fato jan–jun/2022.
3. Formato real dos arquivos de abr/2026 (sem extensão) e de fev/2026 (nome com erro de grafia).
4. Período coberto pelo `liquidos.zip` do SIMP e unidade da coluna `Quantidade de Produto` (mil m³).
5. Último mês disponível no F3 e quais produtos/UFs aparecem em cada mês.
