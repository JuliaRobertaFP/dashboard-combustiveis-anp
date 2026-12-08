# Proposta de alteração da especificação — volume, produtos e qualidade de dados

**Situação:** APROVADA em 03/12/2026, com ajuste no texto da anotação de saldo negativo. Foi incorporada em `docs/especificacao_dashboard.md` (v2).
**Data:** 03/12/2026
**Base:** decisões do usuário de 03/12/2026 e validações em `docs/validacao_simp_x_segmento.md`, `docs/decisao_fonte_volume_revenda.md` e `docs/classificacao_produtos_uso.csv`.

Período e granularidade não mudam: outubro/2021 a outubro/2026, com visualização por semestre. 2S2021 (3 meses) e 2S2026 (4 meses) são parciais. A variação do 1S2022 não é calculada, porque o semestre anterior é parcial.

---

## 1. Mudanças propostas

| # | Item da especificação | Hoje | Proposta |
|---|---|---|---|
| 1 | Fonte do volume principal | SIMP (vendas de distribuidoras) | **ANP — Vendas de combustíveis por segmento** (`vendas-combustiveis-segmento-m3.csv`), filtro `SEGMENTO = POSTO REVENDEDOR` |
| 2 | Produtos do gráfico de volume | Combustíveis automotivos em geral | **Gasolina C** e **Etanol hidratado**, cada um em série própria |
| 3 | Diesel — volume | Implícito no volume | **Fora do indicador principal.** Motivo: o "ÓLEO DIESEL" do arquivo de segmento não separa o diesel marítimo nem outros não rodoviários. Também não há fonte oficial que isole o diesel rodoviário destinado a postos com recorte de segmento validado |
| 4 | Diesel — preço | — | **Permanece** nos indicadores do LPC, com **DIESEL (S500)** e **DIESEL S10** sempre separados |
| 5 | SIMP | Fonte de volume | **Somente complementar.** Seus volumes nunca são somados, misturados nem comparados ponto a ponto com o arquivo de segmento. Qualquer visual com SIMP leva a nota de comparabilidade (seção 3) |
| 6 | GNV | Não especificado | **Fora do dashboard nesta versão** (nem preço nem volume) |
| 7 | Produtos de preço (LPC) | — | GASOLINA, GASOLINA ADITIVADA, ETANOL, DIESEL (S500) e DIESEL S10, todos em R$/litro, **cada um com média própria**. Nenhuma média mistura produtos |
| 8 | Usos excluídos | — | Aviação, marítimo, ferroviário, geração de energia, S1800 não rodoviário e demais usos industriais ou não rodoviários **não entram** em nenhum indicador automotivo (ver `classificacao_produtos_uso.csv`) |
| 9 | UF "NI" | — | Nunca atribuída a uma UF. Regra na seção 4 |
| 10 | Quantidades negativas | — | Mantidas como publicadas, nunca zeradas ou removidas em silêncio. Regra na seção 5 |
| 11 | Unidade do volume | — | Armazenado em m³ (granularidade mensal × UF); exibido em **milhões de litros** (m³ ÷ 1.000), agregado por semestre |
| 12 | Rótulo do gráfico | — | "Volume vendido a postos revendedores — Gasolina C e Etanol hidratado. Fonte: ANP, vendas de combustíveis por segmento." |

Inalterados: KPIs de preço do LPC (média simples; variação só sobre municípios presentes nos dois períodos; UF de maior e de menor preço), mapa das 27 UFs, F3 apenas complementar e se validado, spread ≠ margem de lucro, assistente de IA.

## 2. Prévia da tabela de volume (indicador principal)

Arquivos: `docs/previa/previa_volume_revenda_mensal_uf.csv` (granularidade interna) e `docs/previa/previa_volume_revenda_semestral_brasil.csv` (como o gráfico usaria). Script: `scripts/10_previa_volume.sql`.

Tabela mensal: 3.294 linhas = 61 meses × 27 UFs × 2 produtos. Não tem zeros, negativos, UF sem código IBGE nem UF "NI".

Colunas: `ano_mes`, `semestre`, `uf_codigo_ibge`, `uf_sigla`, `uf_nome`, `produto`, `produto_original`, `segmento`, `volume_m3`, `volume_milhoes_litros`, `uso`, `fonte`.

Brasil, por semestre, em milhões de litros (variação só entre semestres completos consecutivos):

| Semestre | Situação | Gasolina C | Var. % | Etanol hidratado | Var. % |
|---|---|---:|---:|---:|---:|
| 2S2021 | Parcial (3 meses) | 11.028,7 | — | 3.518,0 | — |
| 1S2022 | Completo | 19.646,3 | — (anterior parcial) | 7.524,8 | — (anterior parcial) |
| 2S2022 | Completo | 23.168,5 | +17,93 | 7.571,5 | +0,62 |
| 1S2023 | Completo | 23.021,6 | −0,63 | 6.818,8 | −9,94 |
| 2S2023 | Completo | 22.770,3 | −1,09 | 9.071,5 | +33,04 |
| 1S2024 | Completo | 21.288,8 | −6,51 | 10.528,9 | +16,07 |
| 2S2024 | Completo | 22.887,3 | +7,51 | 10.843,4 | +2,99 |
| 1S2025 | Completo | 22.171,1 | −3,13 | 10.427,5 | −3,84 |
| 2S2025 | Completo | 24.247,9 | +9,37 | 10.458,7 | +0,30 |
| 1S2026 | Completo | 23.414,6 | −3,44 | 10.236,4 | −2,13 |
| 2S2026 | Parcial (4 meses) | 15.804,7 | — | 8.055,7 | — |

Os semestres parciais aparecem destacados (por exemplo, com barra hachurada e rótulo "parcial"). Não são extrapolados nem comparados.

## 3. Nota obrigatória em qualquer visual complementar com SIMP

> "Dados complementares do SIMP (vendas de distribuidoras aos mercados Posto Bandeirado + Bandeira Branca). Não são comparáveis nem somáveis ao volume principal (ANP, vendas por segmento — Posto Revendedor): a equivalência entre os recortes não foi comprovada (diferença de +0,28% no total do período, com divergências de até −6,1% no AM e de cerca de +4% a +5% ao mês no diesel de SP)."

Se esse visual mostrar diesel, só os códigos rodoviários entram: S10 e S500, comum e aditivado (820101034, 820101033, 820101012, 820101013). A legenda informa que o diesel marítimo e outros vendidos a postos foram excluídos. **A inclusão desse visual depende de aprovação própria.** Não faz parte desta proposta.

## 4. UF "NI" — investigação e regra

Script: `scripts/13_investigar_ni_negativos.sql`.

| Verificação | Resultado |
|---|---|
| Arquivo de segmento (fonte principal) | **Não contém "NI".** As 27 UFs batem com o IBGE em todas as linhas (jan/2012–out/2026) |
| SIMP, recorte | 13.183 linhas com `UF Destino = NI`. Nenhuma com `UF Origem = NI` e nenhum outro código fora do IBGE |
| SIMP, mercado das linhas NI | **Somente CONSUMIDOR FINAL**: Diesel B 3,08 milhões m³; Óleo combustível 1,35 milhão m³; Gasolina C 46 mil m³; Etanol 34 mil m³ |
| SIMP, mercados de posto | **Zero** linhas NI em Bandeirado e Bandeira Branca |
| Evolução | Presente em todos os 61 meses: cerca de 35–50 mil m³/mês até set/2022, cerca de 100–125 mil m³/mês de out/2022 a mar/2024, depois caindo até cerca de 45–55 mil m³/mês em 2026 |

Leitura: "NI" é a **UF de destino não informada** em vendas a consumidor final. A sigla não está definida nos documentos baixados, porque o PDF de metadados do SIMP está indisponível (404). A explicação é uma inferência a partir dos dados, não uma definição oficial.

**Regra proposta:**
- Indicador principal: sem efeito, porque a fonte não contém NI.
- Visuais complementares com SIMP: NI fica fora do mapa e dos rankings por UF e nunca é redistribuído entre UFs. Se houver total Brasil do SIMP, NI entra no total e aparece numa linha própria, "UF de destino não informada". Nos produtos do escopo (gasolina e etanol, mercados de posto) o efeito é nulo.

## 5. Quantidades negativas — investigação e recomendação

| Fonte | Negativos | Onde | Afeta o indicador principal? |
|---|---|---|---|
| Segmento | 8 linhas no arquivo inteiro, todas entre jul/2023 e jun/2025 | Só TRR e Consumidor Final: AM, PR, MT, AL, AP, MS; de −1,78 a −510 m³ | **Não.** O Posto Revendedor não tem negativos |
| SIMP, recorte | 283 linhas, −11.453 m³ no total, 73 agentes, distribuídas em quase todos os meses | Todos os mercados. Nos postos (gasolina e etanol): 48 linhas, −868 m³ | Não (fonte complementar) |
| Diesel por tipo | 1 linha (dez/2025, SE, diesel marítimo, −70 m³) | — | Não (fora do escopo) |

Origem provável no SIMP (evidência nos dados):
- Nenhum dos 283 negativos convive com uma linha positiva da mesma chave (mês, agente, produto, UF de origem e de destino, mercado). Cada negativo é o **saldo líquido** declarado pelo agente naquela chave e naquele mês.
- Em 148 dos 283 casos o mesmo agente vendeu a mesma chave no mês anterior; em 131 deles essa venda cobre o valor negativo. O padrão é compatível com **devoluções ou correções de vendas de meses anteriores** lançadas no mês corrente.
- Não há documento oficial baixado que confirme essa explicação, porque os metadados do SIMP estão indisponíveis.

Ao agregar por mês × UF × produto nos mercados de posto (gasolina e etanol), **nenhuma célula fica negativa**: os negativos apenas reduzem levemente o total.

**Recomendação:**
1. Manter os valores como publicados, inclusive negativos. A soma algébrica representa a venda líquida, que é o que a ANP divulga. Não zerar, não excluir e não mover o valor para outro mês.
2. Registrar cada negativo num log de qualidade (`data/processed/qualidade/negativos.csv`, com fonte, chave e valor) e citar a regra no painel de metodologia.
3. Rodar uma verificação a cada atualização. Se alguma **célula exibida** (mês × UF × produto, ou semestre) ficar negativa, o valor original é mantido (não é plotado como zero nem excluído) e recebe a anotação **"Saldo líquido negativo registrado na fonte — causa não confirmada."** O caso é levado para decisão.
4. No arquivo de segmento, os 8 negativos de TRR e Consumidor Final ficam fora do escopo e são apenas registrados.

## 6. O que muda nos documentos após a aprovação

- Especificação: itens 1–12 da seção 1 e as regras das seções 3–5.
- `docs/decisao_fonte_volume_revenda.md`: registrar a aprovação.
- `data/processed/`: gerar a tabela definitiva a partir de `scripts/10_previa_volume.sql`, com o mesmo layout da prévia, e o log de negativos.
