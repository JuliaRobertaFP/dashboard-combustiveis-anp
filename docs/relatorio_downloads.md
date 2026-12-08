# Relatório de downloads — fontes ANP e IBGE

Data do download: 03/12/2026 · Recorte analítico: out/2021 a out/2026
Manifesto completo (URL, nome original, caminho local, data, bytes, SHA-256, período declarado e verificado): `docs/manifesto_downloads.csv`
Validações detalhadas: `docs/validacao/`

## 1. Resumo

| Fonte | Obtidos | Falhas | Tamanho | Período verificado |
|---|---|---|---|---|
| LPC | 96 (95 de dados + 1 metadado) | 0 | 635,6 MB | 01/07/2021 a 30/10/2026 (recorte usa 01/10/2021 em diante) |
| SIMP | 1 (liquidos.zip) | 1 (metadados) | 21,0 MB | Vendas jan/2007 a out/2026 |
| F3 | 6 (5 planilhas + nota técnica) | 0 | 59,4 MB | Mensal set/2020 a out/2026; semanal 23/08/2020 a 31/10/2026 |
| IBGE | 2 (malha + códigos das UFs) | 0 | 0,2 MB | Malha vigente na API |

Nenhum arquivo original foi alterado. Os `.zip` foram extraídos como cópia em `data/extracted/`, e os `.xlsx` do F3 foram convertidos como cópia para CSV. A conferência por SHA-256 confirma que os originais ficaram iguais.

## 2. Estrutura criada

```
data/raw/        originais, intactos (lpc/, simp/, f3/, ibge/)
data/extracted/  cópias extraídas (.zip) e convertidas (.xlsx → .csv), só para leitura
data/processed/  dados tratados (vazia; tratamento ainda não iniciado)
docs/            inventário, manifesto, este relatório e validacao/
scripts/         01_download … 07_completar_manifesto (reproduzíveis)
```

## 3. LPC — preços de revenda

**Arquivos:**
- 3 semestrais: `ca-2021-02.csv`, `precos-semestrais-ca.zip` (contém `precos-semestrais-ca-2022-01.csv`) e `ca-2022-02.zip`.
- 92 mensais de jan/2023 a out/2026, dois por mês (Gasolina+Etanol e Diesel+GNV).
- 1 PDF de metadados.

Não foram baixados GLP P13 nem os semestrais de 2023 em diante.

**Validações:**
- **Sem mistura de mensal e semestral:** cada mês do recorte vem de um único arquivo. Os semestrais cobrem até dez/2022 e os mensais começam em jan/2023, sem nenhum mês sobreposto. Cada arquivo mensal contém apenas datas do próprio mês.
- **Datas:**
  - `precos-semestrais-ca.zip` traz de fato jan–jun/2022 (03/01 a 30/06/2022).
  - `ca-2021-02.csv` vai de 01/07 a 31/12/2021; entram no recorte 242.653 linhas (out–dez).
- **Colunas:** os 95 arquivos têm cabeçalho idêntico, com 16 colunas na ordem do metadado oficial.
- **Codificação:**
  - 94 arquivos estão em UTF-8 com BOM.
  - `ca-2021-02.csv` não é UTF-8 (provável Latin-1/Windows-1252); será lido com essa codificação.
  - O separador é `;` e a vírgula é o separador decimal.
- **Produtos:** os 6 produtos (Gasolina, Gasolina Aditivada, Etanol, Diesel, Diesel S10, GNV) aparecem nos 61 meses do recorte. A Gasolina Aditivada está presente em todos os meses.
- **Unidades:** R$/litro para todos os produtos, exceto GNV, que vem em R$/m³ e precisará de tratamento separado.
- **Integridade:**
  - Nenhuma data inválida e nenhum preço não numérico, zero ou negativo nos registros preenchidos.
  - Faixa de preços entre R$ 2,39 e R$ 9,99.
  - `Valor de Compra` vem vazio em todo o recorte, como o metadado prevê (série encerrada em ago/2020).
- **Problemas encontrados:**
  - O arquivo `mensal/2023/precos-diesel-gnv-01.csv` tem 1.477 linhas totalmente vazias (`;;;…`), a descartar no tratamento.
  - Há 16 linhas duplicadas exatas, a remover no tratamento.
  - Os nomes irregulares de 2026 foram baixados sem problema. Os de abr/2026, sem extensão, são CSV válidos.
- **Volume:** 4.473.009 registros no recorte.
- **UFs por mês:** Gasolina, Gasolina Aditivada e Diesel S10 aparecem nas 27 UFs; Etanol e Diesel em 26 a 27; GNV em apenas 17 a 20.

**Cobertura** (municípios com Gasolina pesquisada), comparada com a auditoria:

| Período | Municípios | Auditoria |
|---|---|---|
| out–dez/2021 | 377–380 | — |
| 2023 (estável) | ~459–461 | — |
| out–dez/2022 | 200, 260, 292 | Confirma "cobertura reduzida" |
| jul–dez/2024 | 351–356 | Confirma "~350" |
| ago–out/2025 | 292, 322, 332 | Confirma "293 a 332" (292 em ago/2025) |
| 2026 | 402–417 | Patamar abaixo de 2023 |

Detalhe mês × produto em `docs/validacao/lpc_mes_produto.csv`.

## 4. SIMP — volume destinado aos postos

**Arquivos:** `liquidos.zip` com 7 CSVs (Vendas: 2007–2017, 2018–2023 e Atual; Entregas: 3 arquivos; Importação de distribuidores).

**Falha:** o arquivo de metadados de combustíveis líquidos não foi obtido. O link da página oficial (`resolveuid/05e4c875…`) retorna HTTP 404, e os demais links de metadados da mesma página também estão quebrados. Não há documentação oficial das categorias de mercado destinatário no material baixado.

**Validações dos arquivos de Vendas:**
- **Cobertura:** jan/2007 a out/2026, em 3 arquivos sem nenhum mês sobreposto. Nenhum mês do recorte está faltando.
- **Codificação:** 2007–2017 e "Atual" estão em Latin-1; 2018–2023 está em UTF-8 com BOM. O separador é `;`.
- **Colunas:**
  - O arquivo de 2007–2017 tem 11 colunas e não tem "Descrição do Produto".
  - Os de 2018–2023 e "Atual" têm 12 colunas.
  - A unidade declarada no cabeçalho é `Quantidade de Produto (mil m³)`, o que confirma a regra 1 mil m³ = 1 milhão de litros.
- **Mercados destinatários no recorte** (presentes em todos os meses):

| Mercado | mil m³ |
|---|---|
| POSTO DE COMBUSTÍVEIS - BANDEIRADO | 321.792 |
| POSTO DE COMBUSTÍVEIS - BANDEIRA BRANCA | 205.494 |
| CONSUMIDOR FINAL | 95.519 |
| TRR | 53.417 |
| TRRNI | 113 |

- **Produtos:** os nomes coincidem com as categorias da especificação ("Gasolina C", "Diesel B", "Etanol Hidratado"). Porém, "Diesel B" inclui produtos não rodoviários e marítimos (DMA-MGO, S1800, geração de energia), e "Gasolina C" inclui Premium e fora de especificação. A lista completa está em `docs/validacao/simp_produtos.csv`.
- **Pontos de atenção:**
  - Há 415 linhas com quantidade negativa no período 2018–2026, prováveis ajustes ou devoluções; não foram investigadas.
  - A UF de destino "NI" aparece em 8.304 linhas do arquivo "Atual".

**Validação documental (atualizada em 03/12/2026, após aprovação):** baixei o PDF "Metadados – Vendas de combustíveis por segmento" (`data/raw/simp/docs/`, 144.708 bytes, registrado no manifesto). O que ele estabelece:
- As vendas, **pelas distribuidoras**, de etanol, gasolina C e óleo diesel são classificadas em **três segmentos**: "posto revendedor", "TRR (Transportador-Revendedor-Retalhista)" e "Consumidor Final".
- A fonte é a Resolução ANP nº 729/2018, a mesma base do SIMP.
- A partir de 2014, o diesel S-1800 deixou de ter uso rodoviário. Isso sustenta excluir o S1800 do volume destinado aos postos.

O que ele **não** estabelece:
- O PDF descreve outro conjunto de dados (vendas por segmento, CSV agregado por UF) e não o campo "Mercado Destinatário" do `liquidos.zip`.
- Não diz que o segmento "posto revendedor" corresponde a BANDEIRADO + BANDEIRA BRANCA.
- Não menciona TRRNI.

**Conclusão:** a validação é parcial. A taxonomia oficial confirma que o segmento de revenda é um só ("posto revendedor"), separado de TRR e Consumidor Final. A equivalência com as duas categorias de posto do SIMP é coerente, mas não está escrita em documento.

**Validação numérica realizada** (ver `docs/validacao_simp_x_segmento.md`): a equivalência NÃO foi comprovada. A diferença nacional é de +0,28%, mas só 40% das células mês × UF × produto coincidem, e há UFs com diferenças de −6,1% a +1,9%. O CSV de segmento foi baixado em `data/raw/simp/segmento/` e registrado no manifesto.

Plano original da validação, mantido para referência: comparar, por mês, UF e produto, a soma BANDEIRADO + BANDEIRA BRANCA do `liquidos.zip` com o segmento "posto revendedor" do CSV `vendas-combustiveis-segmento-m3.csv` (mesma página, ainda não baixado). O filtro de volume continua indefinido até essa decisão.

## 5. F3 — preços de distribuição (base separada)

**Arquivos:** nota técnica (NT nº 43/2020/SDR/ANP) e 5 planilhas, guardados em `raw/f3/`, isolados das bases principais.

**Validações:**

| Planilha | Período | Recorte geográfico |
|---|---|---|
| Mensal Brasil | set/2020–out/2026 | Nacional |
| Mensal Estados | set/2020–out/2026 | 27 UFs |
| Mensal Municípios | set/2020–out/2026 | 459 municípios |
| Semanal Municípios (2020–2023) | 23/08/2020–30/12/2023 | 459 municípios |
| Semanal Municípios (desde 2024) | 31/12/2023–31/10/2026 | 459 municípios |

- As duas séries semanais não se sobrepõem.
- **Formato:**
  - As planilhas têm 6 a 8 linhas de cabeçalho institucional antes dos dados e notas de rodapé no final.
  - As datas vêm como número serial do Excel.
  - "-" significa preço não divulgado (não é zero).
- **Produtos:** 13, por exemplo Gasolina C comum, aditivada e premium; Etanol hidratado comum e aditivado; Diesel B S10/S500 comum e aditivado; e diesel para geração de energia.
- **Lacunas:** na planilha por UF, 8.624 de 22.437 linhas estão sem preço ("-"). Para Gasolina C comum, as 27 UFs têm preço em todos os 61 meses do recorte.
- **Metodologia (NT 43/2020):**
  - Média ponderada por volume e aparada (descarta até 25% das observações em cada extremo).
  - Exclui vendas entre agentes da mesma categoria.
  - Inclui tributos e frete.
- **Notas das planilhas:**
  - Os dados são preliminares e podem ser reprocessados.
  - O etanol não inclui ICMS-ST.
- **Divergência:** a planilha por UF diz que só publica com no mínimo 3 distribuidores, enquanto a NT de 2020 diz que diesel, gasolina e etanol seriam publicados por UF independentemente do número de distribuidores. Vale a regra da planilha; registrado para a validação.
- Não foi feito nenhum cálculo de spread ou de margem.

## 6. IBGE — malha das UFs

**Arquivos:**
- `malha_uf_br_ibge.geojson`: API de malhas v3, qualidade intermediária, 27 feições (20 Polygon e 7 MultiPolygon), com a propriedade `codarea` = código IBGE da UF.
- `localidades_estados_ibge.json`: 27 UFs com id, sigla e nome.

**Validações:**
- Os 27 códigos da malha são idênticos aos da API de localidades.
- As siglas (RO=11 … DF=53) batem com a coluna `Estado - Sigla` do LPC, sem valores fora do padrão.
- No SIMP a UF vem como sigla, exceto "NI" (não mapeável).
- O F3 usa o nome do estado por extenso, então vai precisar de uma tabela de correspondência nome → código.

## 7. Pendências e decisões para você

1. **Documentação do mercado destinatário (SIMP).** O metadado de líquidos continua fora do ar (404). O PDF de segmentos (a) foi baixado e confirma a taxonomia, mas não a equivalência com as categorias de posto (ver item 4). Para concluir, faltam fontes ainda não aprovadas:
   - (b) A planilha "Vendas de combustíveis por segmento (m³) 2012–2026", para a conferência numérica.
   - (c) Os manuais do i-SIMP (simp.anp.gov.br/manuais.asp), para a definição de cada campo.
2. **Escopo de produto no SIMP:** definir se "Diesel B" e "Gasolina C" entram com todas as descrições ou só as automotivas (S10/S500 comum e aditivado; Gasolina C comum e aditivada, com ou sem Premium).
3. **GNV no LPC:** está em R$/m³. Definir se entra no dashboard, já que a especificação não o menciona.
4. **TRR e Consumidor Final:** ficam fora do volume dos postos até haver decisão documentada.

## 8. Não realizado (fora desta etapa)

Tratamento e consolidação das bases, cálculo de municípios comuns, agregações e qualquer parte do dashboard.

## 9. Atualização (03/12/2026): fonte do volume

Decisão: o volume em postos vem do arquivo de segmento ('Posto Revendedor'); o SIMP fica como fonte complementar, sem somar as duas. O diesel do arquivo de segmento inclui não rodoviário e está fora do indicador principal até decisão. Detalhes em `docs/decisao_fonte_volume_revenda.md`.
