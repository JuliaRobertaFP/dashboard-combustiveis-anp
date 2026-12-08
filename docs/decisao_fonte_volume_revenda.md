# Decisão: fonte do volume comercializado no segmento de revenda

Data: 03/12/2026 · Status: **decisão de fonte tomada; especificação do dashboard ainda não alterada; tabela final em prévia.**

## Decisão (do projeto)

- **Fonte principal do volume:** ANP, "Vendas de combustíveis por segmento", arquivo `vendas-combustiveis-segmento-m3.csv`, com o filtro `SEGMENTO = POSTO REVENDEDOR`.
- **Justificativa:** essa fonte identifica diretamente o segmento de destino. Já a equivalência entre BANDEIRADO + BANDEIRA BRANCA do SIMP e "Posto Revendedor" não foi comprovada por UF, mês e produto (ver `docs/validacao_simp_x_segmento.md`).
- **Papel do SIMP (`liquidos.zip`):** fonte complementar. Seus volumes nunca são somados nem misturados com os do arquivo de segmento.

## Divergência metodológica entre as fontes (registro obrigatório)

Recorte out/2021–out/2026, Posto Revendedor, diesel no escopo automotivo:

| Medida | Resultado |
|---|---|
| Diferença nacional do SIMP em relação ao segmento | +0,28% |
| Faixa mensal nacional | −0,14% a +0,70% |
| Células mês × UF × produto idênticas | 40% |
| UFs com maior divergência | AM −6,1%, MT +1,9%, PA −1,1%, SP +0,9% |

Causa provável: classificação diferente de parte das vendas entre os segmentos posto, consumidor final e TRR. Nenhum documento disponível descreve as regras de classificação de cada publicação.

## Validação do diesel (regra 4)

O arquivo de segmento tem um único produto, "ÓLEO DIESEL", sem nenhuma subdivisão (S10, S500, marítimo, geração, ferroviário etc.).

**Teste célula a célula** contra o SIMP decomposto por código (`scripts/09_diesel_segmento.sql`): considerei as 1.153 células mês × UF em que o SIMP registra diesel não rodoviário (DMA-MGO marítimo, "outros óleos diesel", B2 especial) vendido a postos. Nelas, o segmento:
- coincide exatamente com o total **incluindo** o não rodoviário em 196 células;
- coincide com o diesel **só rodoviário** em apenas 44.

Exemplos:
- AP: 61 de 61 meses coincidem com o total incluindo marítimo.
- AC: 53 meses. RO: 35 meses. RR: 19 meses.
- AM: o segmento soma 1,31 milhão m³; o rodoviário do SIMP soma 0,98 milhão e, com o marítimo, 1,33 milhão.

**Conclusão:** há forte indício de que o "ÓLEO DIESEL / POSTO REVENDEDOR" inclui diesel marítimo vendido a postos. O arquivo não oferece meios de separá-lo.

Pelas regras 4 e 5, **o diesel do arquivo de segmento não entra no indicador principal**, e nenhuma separação será estimada ou inventada.

## Prévia da tabela final (não definitiva)

**Mensal por UF:** `docs/previa/previa_volume_revenda_mensal_uf.csv`, com 4.941 linhas (61 meses × 27 UFs × 3 produtos), sem lacunas, zeros ou negativos.

| Coluna | Conteúdo |
|---|---|
| ano_mes | AAAA-MM (granularidade interna mensal) |
| semestre | 2S2021 … 2S2026 |
| uf_codigo_ibge, uf_sigla, uf_nome | Código oficial do IBGE + sigla + nome (UF de destino da venda) |
| produto | Gasolina C · Etanol hidratado · Óleo diesel (inclui não rodoviário) |
| produto_original | Nome exatamente como na fonte |
| segmento | POSTO REVENDEDOR |
| volume_m3 | Valor da fonte |
| volume_milhoes_litros | volume_m3 / 1.000 |
| uso | "indicador principal" (gasolina, etanol) ou "fora do indicador principal" (diesel) |
| fonte | Arquivo e publicação da ANP |

**Semestral Brasil:** `docs/previa/previa_volume_revenda_semestral_brasil.csv`. Os semestres parciais (2S2021 com 3 meses e 2S2026 com 4 meses) ficam identificados. A variação só é calculada entre semestres completos, por isso 1S2022 fica sem variação.

## Limitações identificadas

1. **Diesel:** não é possível isolar o diesel rodoviário no arquivo de segmento (ver acima).
2. **Sem subprodutos:** a Gasolina C não é separada em comum, aditivada e premium; o Etanol não é separado em comum e aditivado. A fonte só tem os totais.
3. **Sem bandeira:** não separa postos bandeirados de bandeira branca.
4. **Usos excluídos:**
   - Combustíveis de aviação não fazem parte do arquivo (só gasolina C, etanol e diesel).
   - Na gasolina C e no etanol, o arquivo não permite verificar destinos finais, como uso náutico de gasolina comprada em posto.
   - No SIMP, todos os códigos de gasolina C e etanol vendidos a postos são automotivos, o que é consistente.
5. **Natureza do dado:** é volume vendido pelas distribuidoras aos postos, por UF de destino. Não é consumo, nem venda do posto ao consumidor.
6. **Revisões:** o arquivo é atualizado mensalmente e pode trazer revisões. A versão usada está fixada pelo SHA-256 no manifesto.
7. **Divergência com o SIMP:** os números do SIMP (complementar) não vão bater com os do gráfico principal, especialmente em AM, MT, PA e SP.

## Opções para o diesel (decisão pendente)

| Opção | Prós | Contras |
|---|---|---|
| A. Deixar o diesel fora do gráfico de volume | Respeita as regras 4 e 5 sem ressalvas | A especificação prevê "Diesel B" no gráfico de volume |
| B. Diesel do SIMP como visualização complementar, só com os códigos rodoviários (S10/S500, comum e aditivado), rotulado como "SIMP – Bandeirado + Bandeira Branca" e nunca somado ao gráfico principal | Isola o rodoviário pelo código do produto | Usa o recorte de mercado cuja equivalência não foi comprovada (diferença de +0,59% no diesel nacional; até ~5% por mês em SP) |
| C. Consultar o arquivo oficial "Vendas de óleo diesel por tipo (m³) 2013–2026" (mesma página da ANP; **não baixado**) | Pode separar tipos de diesel | Não se sabe se traz recorte por segmento; exige nova autorização de download |

## Opção C: "Vendas de óleo diesel por tipo" (investigada em 03/12/2026)

Arquivos em `data/raw/diesel_tipo/`: `vendas-oleo-diesel-tipo-m3-2013-2025.csv` (1,4 MB) e o PDF de metadados (registrados no manifesto). Script: `scripts/11_validar_diesel_tipo.sql`. **Nada foi integrado** ao SIMP nem à tabela principal.

| Verificação | Resultado |
|---|---|
| Detalhamento por tipo | **Parcial.** Cinco tipos: S-10, S-500, S-1800, Marítimo e Outros. **Não separa comum de aditivado.** |
| Separação por segmento (Posto Revendedor) | **Não existe.** As colunas são só ANO, MÊS, GRANDE REGIÃO, UF, PRODUTO e VENDAS. O metadado descreve vendas das distribuidoras por tipo, sem destino. |
| Excluir marítimo e não rodoviário | **Sim, mas só no total de todos os segmentos** (Marítimo, S-1800 e Outros são linhas próprias). Não dá para excluí-los apenas das vendas a postos. |
| Mensal por UF, out/2021–out/2026 | **Sim.** Jan/2013 a out/2026, 27 UFs, os 5 tipos nos 61 meses do recorte. (O nome do arquivo diz "2013-2025", mas o conteúdo vai até out/2026.) |
| Metodologia e unidade | Vendas das distribuidoras, Res. ANP nº 729/2018, atualização mensal, em **m³**. Notas: o S-1800 não tem uso rodoviário desde 2014; o diesel aquaviário é exceção à mistura de biodiesel. |
| Qualidade | 22.410 linhas, nenhum valor não numérico, 1 valor negativo. |

**Recorte out/2021–out/2026, todos os segmentos:**

| Tipo | m³ |
|---|---|
| S-10 | 227,1 milhões |
| S-500 | 105,6 milhões |
| Marítimo | 6,85 milhões |
| S-1800 | 0,51 milhão |
| Outros | 0,08 milhão |

**Relação com o arquivo de segmento:** o total dos 5 tipos é **idêntico**, nas 1.647 células mês × UF, ao total de "ÓLEO DIESEL" somado nos três segmentos (Posto, TRR e Consumidor Final). Os dois arquivos são partições da mesma base:
- um abre o diesel por tipo, sem segmento;
- o outro abre por segmento, sem tipo.

Nenhum dos dois traz a combinação tipo × segmento. Obter "S-10 + S-500 vendidos a postos" exigiria presumir uma distribuição entre segmentos, o que as regras do projeto proíbem.

**Conclusão e recomendação:** a fonte **não** permite identificar ao mesmo tempo o diesel rodoviário e o segmento Posto Revendedor. Recomenda-se **manter o diesel fora do indicador principal de volume**. Não foi feita nenhuma estimativa nem presumida nenhuma equivalência. Este arquivo pode servir, no máximo, como visualização complementar separada e rotulada: diesel rodoviário (S-10 + S-500) vendido pelas distribuidoras em **todos os segmentos**, sem relação com postos. Isso só com aprovação.

## Mapa de fontes: diesel rodoviário, marítimo, não rodoviário e aviação (03/12/2026)

Classificação completa por fonte e produto: `docs/classificacao_produtos_uso.csv`. Script: `scripts/12_mapa_produtos_fontes.sql`. Tabela do SIMP por mercado: `docs/validacao/mapa_produtos_simp_por_mercado.csv`.

| Base oficial | Diesel S10 e S500 separados | Diesel marítimo | Outros não rodoviários | Destino Posto Revendedor | Aviação |
|---|---|---|---|---|---|
| Vendas por segmento | Não (só "ÓLEO DIESEL") | Não separa (indício de inclusão) | Não separa | **Sim** | Não contém |
| Diesel por tipo | Sim (sem comum/aditivado) | Sim | Sim (S-1800, Outros) | **Não** | Não contém |
| SIMP `liquidos.zip` | Sim, por código, comum e aditivado | Sim (DMA-MGO, DMB-MDO, DMA B2) | Sim (geração de energia, S1800, outros, B2 especial, B15, B20/B30) | Bandeirado + Bandeira Branca (**equivalência com Posto Revendedor não comprovada**) | Não contém |
| LPC (preço no posto) | Sim: "DIESEL" (S500) e "DIESEL S10" | Não pesquisado | Não pesquisado | É pesquisa em postos | Não contém |
| F3 (preço de distribuição) | Sim, comum e aditivado | — | Sim (geração de energia, S1800) | Não (preço médio de todas as vendas) | Não baixado (planilhas próprias de aviação) |

**Aviação:** nenhuma das bases baixadas contém querosene ou gasolina de aviação (busca por AVIA/QAV/QUEROSENE/JET/GAV: zero ocorrências). A ANP publica aviação em arquivos separados (SIMP `aviacao.zip` e planilhas de aviação do F3), que **não** foram baixados e não entram no projeto. A exclusão é garantida pela própria construção das bases.

**Ferroviário:** nenhuma base tem uma categoria "ferroviário". O consumo ferroviário de diesel não é identificável em nenhuma fonte, nem em volume nem em preço. No arquivo de segmento ele estaria, por natureza, em Consumidor Final ou TRR e não em Posto, mas isso não pode ser verificado.

**Diesel rodoviário destinado a postos:**
- A única base que cruza tipo × destino é o SIMP. No recorte, os postos (Bandeirado + Bandeira Branca) receberam:
  - 201,0 milhões m³ de diesel rodoviário (S10/S500, comum e aditivado);
  - 1,35 milhão m³ de DMA-MGO (marítimo);
  - 65 mil m³ de "outros óleos diesel";
  - 8 mil m³ de B2 especial.
- Porém, o recorte de postos do SIMP é justamente o que **não** teve equivalência comprovada com o segmento oficial Posto Revendedor. No diesel, a diferença nacional é de +0,59%; em SP, de cerca de +4% a +5% ao mês.
- Portanto, **não existe fonte oficial que isole o diesel rodoviário destinado a postos com o recorte de segmento validado.**

**Preço (consistência):**
- O LPC só pesquisa produtos automotivos em postos.
- O preço médio é calculado **sempre por produto**: GASOLINA e GASOLINA ADITIVADA separadas; DIESEL (S500) e DIESEL S10 separados; GNV à parte, em R$/m³.
- Nenhuma média mistura produtos.
- Se o F3 vier a ser usado, entram só os códigos rodoviários e automotivos; os de geração de energia e S1800 ficam fora.

**Decisão aplicada (regra do projeto):** o diesel fica **fora do indicador principal de volume**. A limitação está registrada acima. O diesel continua no indicador de preço (LPC), porque ali é diesel rodoviário vendido no posto, com S10 e S500 separados.

## Aprovação (03/12/2026)
A proposta (`docs/proposta_alteracao_especificacao.md`) foi aprovada com um ajuste: a anotação de saldo negativo passou a ser "Saldo líquido negativo registrado na fonte — causa não confirmada.".
- Especificação v2: `docs/especificacao_dashboard.md`.
- Decisões formais: `docs/decisoes_metodologicas.md`.
- Tabela final: `data/processed/` (scripts 14 e 15), aguardando validação do usuário.
