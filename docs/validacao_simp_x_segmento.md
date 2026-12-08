# Validação numérica: SIMP (Bandeirado + Bandeira Branca) × Vendas por segmento ("Posto Revendedor")

Data: 03/12/2026 · Script: `scripts/08_comparar_simp_segmento.sql` · Tabelas: `docs/validacao/simp_x_segmento_*.csv`
**Status: equivalência NÃO comprovada.** Os resultados são apresentados para decisão. O filtro do SIMP e a especificação não foram alterados.

## Fontes comparadas

| | SIMP — `liquidos.zip` (Vendas) | Vendas por segmento — `vendas-combustiveis-segmento-m3.csv` |
|---|---|---|
| Recorte usado | Mercado Destinatário = BANDEIRADO + BANDEIRA BRANCA | SEGMENTO = POSTO REVENDEDOR |
| Período | jan/2007 a out/2026 | jan/2012 a out/2026 (178 meses × 27 UFs × 3 produtos × 3 segmentos, grade completa) |
| Unidade | mil m³ (convertido ×1.000 → m³) | m³ |
| UF | sigla (inclui "NI") | nome por extenso (mapeado para sigla pela tabela do IBGE; 0 falhas) |
| Mês | número | abreviação (JAN…DEZ; 0 falhas) |
| Produtos | Gasolina C / Diesel B / Etanol Hidratado + código e descrição | GASOLINA C / ÓLEO DIESEL / ETANOL HIDRATADO |
| Segmentos | Bandeirado, Bandeira Branca, TRR, TRRNI, Consumidor Final | Posto Revendedor, TRR, Consumidor Final (sem TRRNI) |

## Verificações pedidas

1. **Períodos:** coincidem. As duas fontes cobrem os 61 meses do recorte (out/2021 a out/2026), e nenhum mês falta em nenhuma delas.
2. **Produtos:** os nomes têm correspondência direta. O escopo dentro de cada produto, porém, não é o mesmo:
   - Gasolina C e Etanol: os códigos vendidos a postos são os mesmos nos dois escopos testados. A divergência nesses produtos não vem de escopo de produto.
   - Diesel: no SIMP, os postos recebem também DMA-MGO (diesel marítimo, 1,35 milhão m³ no recorte), "outros óleos diesel" e B2 especial. Excluí-los reduz a diferença de +1,30% para +0,59%, mas não a elimina.
   - Foram testados dois escopos no SIMP. **TODOS** inclui todas as descrições. **AUTO** inclui só gasolina C comum, aditivada, premium e premium aditivada; diesel B S10/S500 comum e aditivado; e etanol comum e aditivado.
3. **Unidades:** conferidas. O SIMP declara "mil m³" no cabeçalho e o arquivo de segmentos declara m³ no metadado. A ordem de grandeza, depois de multiplicar por 1.000, é compatível: por exemplo, ~8 milhões de m³ por mês em postos nas duas fontes.

## 4. Totais e diferenças (Posto Revendedor, out/2021–out/2026)

| Produto | Segmento (m³) | SIMP AUTO (m³) | Dif. % AUTO | SIMP TODOS | Dif. % TODOS | Células idênticas* |
|---|---|---|---|---|---|---|
| Gasolina C | 229.449.780 | 229.633.720 | +0,080% | 229.633.720 | +0,080% | 700 de 1.647 (42%) |
| Etanol hidratado | 95.055.287 | 95.179.376 | +0,131% | 95.179.376 | +0,131% | 1.118 de 1.647 (68%) |
| Óleo diesel | 199.875.563 | 201.049.072 | +0,587% | 202.473.164 | +1,300% | 166 de 1.647 (10%) |
| **Total** | **524.380.630** | **525.862.167** | **+0,283%** | 527.286.259 | +0,554% | 1.984 de 4.941 (40%) |

\* Célula = mês × UF × produto; "idêntica" significa diferença absoluta menor que 0,5 m³ (escopo AUTO).

**Distribuição das 4.941 células** (escopo AUTO):

| Faixa de diferença | Células |
|---|---|
| Idênticas | 1.983 |
| < 0,1% | 1.192 |
| 0,1% a 1% | 1.043 |
| 1% a 5% | 650 |
| ≥ 5% | 73 |

**Direção das diferenças:** o SIMP fica acima do segmento na maior parte das células divergentes (gasolina 770 × 177; etanol 395 × 134; diesel 842 × 639).

**Diferença nacional por mês** (escopo AUTO, três produtos somados):

| Produto | Faixa mensal | Meses com diferença ≥ 1% |
|---|---|---|
| Gasolina | −0,02% a +0,69% | 0 |
| Etanol | −0,12% a +1,61% | 3 |
| Diesel | −0,50% a +1,00% | 1 |

Com os três produtos somados, a diferença nacional mensal fica entre −0,14% e +0,70%. É negativa em out–dez/2021 e dez/2022 e atinge o máximo em ago/2024. Detalhe em `simp_x_segmento_posto_por_mes_produto.csv`.

## 5. Divergências por UF e por mês

**UFs com maior diferença** (Posto Revendedor, escopo AUTO, recorte inteiro):

| UF | Dif. % | Células idênticas (de 183) |
|---|---|---|
| AM | −6,14% | 81 |
| MT | +1,86% | 0 |
| PA | −1,07% | 51 |
| SP | +0,86% (+1,14 milhão m³) | 3 |
| PR | +0,76% | 19 |
| SC | −0,75% | 42 |
| RJ | −0,59% | 66 |
| GO | +0,57% | 45 |
| TO | +0,42% | 0 |

- Doze UFs ficam com diferença absoluta abaixo de 0,1% (PB, RO, MA, AL, RN, SE, ES, RR, PE, PI, BA, MS).
- As maiores diferenças absolutas por célula estão no diesel de SP, entre +24 e +29 mil m³ por mês (cerca de +4% a +5%), de jun/2022 a jul/2025.
- Tabelas completas: `simp_x_segmento_posto_por_uf.csv` e `simp_x_segmento_posto_celulas.csv`.

## 6. Hipóteses testadas

| Hipótese | Resultado |
|---|---|
| Quantidades negativas (ajustes) explicam a diferença | **Não.** Somam só −2,8 mil m³ no posto; excluí-las não muda os percentuais. |
| Escopo de produto do diesel | **Explica parte.** Excluir marítimo e "outros" reduz a diferença do diesel de +1,30% para +0,59%. |
| Realocação entre segmentos | **Indício forte.** Na Gasolina C, a soma dos três segmentos difere só +0,009%, mas o Posto isolado difere +0,08%. Em SP, o posto no SIMP tem +1,14 milhão m³ e o Consumidor Final tem −2,15 milhões m³ em relação ao segmento. No AM, o Consumidor Final do segmento é 4 vezes o do SIMP. As duas fontes classificam parte das vendas em segmentos diferentes. |
| TRRNI | Existe só no SIMP (112,5 mil m³ no recorte); o arquivo de segmento não tem essa categoria. |

## Conclusão

- No nível nacional, BANDEIRADO + BANDEIRA BRANCA aproximam o segmento "Posto Revendedor" com diferença de +0,28% (escopo AUTO), e todos os meses ficam entre −0,5% e +1,6%.
- **Isso não comprova equivalência:**
  - Só 40% das células mês × UF × produto coincidem.
  - Há UFs com diferenças de até −6,1% (AM) e +1,9% (MT), e diesel em SP com cerca de +4% a +5% ao mês.
  - Os dados indicam que as duas publicações aplicam regras de classificação de segmento diferentes (ou foram extraídas em datas diferentes), e nenhuma documentação disponível descreve essas regras.

## Decisões em aberto (nada foi alterado)

1. **Qual fonte usar para o volume em postos:**
   - (a) SIMP, com Bandeirado + Bandeira Branca. Permite separar as bandeiras, mas é a fonte que diverge do segmento oficial.
   - (b) O arquivo de segmento, "Posto Revendedor". É o recorte oficial de revenda da ANP, mas sem a separação por bandeira e sem o código do produto.
2. **Escopo do diesel:** AUTO (S10 e S500, comum e aditivado) ou TODOS.
3. **Aviso no dashboard:** como sinalizar as UFs com divergência relevante (AM, MT, PA e SP), se a opção (a) for mantida.
