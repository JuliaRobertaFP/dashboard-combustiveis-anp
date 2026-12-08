# Anexo técnico: mercado brasileiro de combustíveis (out/2021 a out/2026)

Este anexo sustenta o [panorama do mercado](panorama_mercado_combustiveis.md). Reúne as tabelas completas, os critérios estatísticos, as limitações e a reprodutibilidade.

**Base:** tabelas aprovadas do projeto ANP, com as decisões metodológicas D01–D27, descritas em [decisoes_metodologicas.md](decisoes_metodologicas.md).
**Dados até:** outubro de 2026.

> **Convenções.**
> - **Fato:** resultado lido diretamente das tabelas.
> - **Interpretação:** leitura do analista sobre os fatos.
> - **Hipótese:** explicação possível que os dados do projeto não permitem testar.
> - Semestres: "1S2024" é o primeiro semestre de 2024. Os semestres **2S2021 (out–dez, 3 meses)** e **2S2026 (jul–out, 4 meses)** são parciais e aparecem sempre identificados.
> - Preços em R$/litro. Volumes em milhões de litros.

---

## 1. Dados e metodologia

### 1.1 Fontes

| Fonte | Conteúdo usado | Tabelas do projeto |
|---|---|---|
| ANP: Levantamento de Preços de Combustíveis (LPC), série histórica semestral | Preços de revenda de 5 combustíveis | `preco_semestral_brasil`, `preco_semestral_uf`, `preco_mensal_brasil`, `cobertura_mensal_brasil`, `cobertura_mensal_uf` |
| ANP: Vendas de combustíveis por segmento (dados abertos), segmento "Posto revendedor" | Volume de gasolina C e etanol hidratado | `volume_revenda_semestral_brasil`, `volume_revenda_semestral_uf` |
| IBGE: códigos e regiões das UFs, malha das UFs | Identificação das UFs e agrupamento regional; mapa do dashboard | colunas `uf_codigo_ibge` e `regiao` |

- As seis tabelas semestrais e de cobertura, mais a malha do IBGE, formam as 7 tabelas publicadas no dashboard.
- A tabela `preco_mensal_brasil` faz parte das tabelas de preço aprovadas (D20) e foi usada só para localizar picos, vales e meses de inflexão.
- Nenhuma tabela foi alterada.
- O dicionário de dados está em [`data/processed/README.md`](../data/processed/README.md).

### 1.2 Indicadores e dimensões disponíveis

| Dimensão | Disponível | Não disponível |
|---|---|---|
| Tempo | Mês (out/2021–out/2026) e semestre, com situação completo/parcial | — |
| Território | Brasil e 27 UFs; regiões IBGE (via tabela de volume) | Município no dashboard (a tabela municipal existe, mas fica fora do escopo) |
| Preço | Preço médio, mínimo e máximo, registros, postos e municípios pesquisados, variação por municípios comuns | Preço de distribuição, impostos, margens |
| Combustíveis (preço) | Gasolina comum e aditivada, etanol hidratado, diesel S10 e S500 | GNV (D06), gasolina premium |
| Volume | Gasolina C e etanol hidratado vendidos a postos, em m³ e milhões de litros | Diesel (D15), volume por município, volume de gasolina comum isolada |
| Cobertura | Alerta mensal de cobertura reduzida por UF e Brasil (D17) | — |

### 1.3 Regras aplicadas

- **Preço médio:** média simples de todos os registros válidos da pesquisa. Num período com vários semestres, equivale à média ponderada pelos registros (regra R1).
- **Média regional:** foi calculada do mesmo modo, ponderando o preço de cada UF pelos seus registros. Conferência: aplicada às 27 UFs, essa ponderação reproduz exatamente o preço da tabela Brasil em todos os semestres e combustíveis.
- **Variação semestral oficial:** só entre semestres completos e consecutivos, e sobre os municípios presentes nos dois (D23). As variações de 2S2021, 1S2022 e 2S2026 são "não comparáveis".
- **Comparações de prazo mais longo** (por exemplo, 1S2022 contra 1S2026): diferença entre preços médios. Não são variações oficiais e podem refletir mudanças na amostra de municípios.
- **Razão etanol/gasolina:** preço médio do etanol hidratado dividido pelo da gasolina comum, no mesmo recorte e período. É um indicador derivado deste relatório.
- **Volume em semestre parcial:** comparado sempre pela média mensal (total ÷ meses com dado), nunca pelo total.
- **Projeções:** a mesma regra do assistente do dashboard. Regressão linear sobre os semestres completos, publicada só com pelo menos 6 semestres e R² ≥ 0,6, com intervalo de 95%.
- **Preço × volume:** nenhum indicador combinado, razão ou correlação (D12).

---

## 2. Evolução dos preços dos combustíveis

### 2.1 Visão geral (Brasil, R$/litro)

| Combustível | 1S2022 | 2S2022 | 1S2023 | 1S2024 | 1S2025 | 1S2026 | 2S2026 (parcial, 4 meses) | 1S2026 vs 1S2022 |
|---|---|---|---|---|---|---|---|---|
| Gasolina comum | 7,02 | 5,35 | 5,34 | 5,78 | 6,29 | 6,56 | 6,57 | −6,6% |
| Gasolina aditivada | 7,17 | 5,52 | 5,52 | 5,97 | 6,48 | 6,76 | 6,77 | −5,7% |
| Etanol hidratado | 5,32 | 4,21 | 4,10 | 3,90 | 4,48 | 4,71 | 4,32 | −11,4% |
| Diesel S10 | 6,50 | 7,09 | 5,82 | 6,00 | 6,29 | 6,89 | 7,11 | +6,0% |
| Diesel S500 | 6,40 | 6,97 | 5,72 | 5,94 | 6,24 | 6,76 | 6,79 | +5,6% |

*Fonte: ANP/LPC, `preco_semestral_brasil`. A última coluna é a diferença entre preços médios, não a variação oficial.*

### 2.2 Maiores altas e quedas semestrais (variação oficial, municípios comuns)

| | Combustível | Semestre | Variação |
|---|---|---|---|
| Maior queda | Gasolina comum | 2S2022 | −23,88% |
| | Gasolina aditivada | 2S2022 | −23,07% |
| | Etanol hidratado | 2S2022 | −20,85% |
| | Diesel S10 / S500 | 1S2023 | −17,88% / −17,89% |
| Maior alta | Diesel S10 | 1S2026 | +12,72% |
| | Diesel S500 | 1S2026 | +11,62% |
| | Diesel S10 | 2S2022 | +9,06% |
| | Etanol hidratado | 2S2024 | +9,05% |

### 2.3 Achados

![Evolução semestral dos preços: gasolina comum, etanol hidratado e diesel S10](img/evolucao_precos.png)
*Brasil, 2S2021–2S2026, em R$/litro. Linhas: gasolina comum (azul), etanol hidratado (verde) e diesel S10 (amarelo). As linhas tracejadas e os pontos vazados ligam os semestres parciais. As faixas cinza marcam semestres com meses de cobertura nacional reduzida. A gasolina aditivada e o diesel S500 foram ocultados porque acompanham de perto a gasolina comum e o S10.*

**Fato: três fases distintas.**
1. **Pico (out/2021–jun/2022).** A gasolina comum subiu até R$ 7,29 em maio de 2022.
2. **Queda brusca (jul/2022–jan/2023).** Chegou a R$ 4,86 em outubro de 2022, um recuo de 33% em cinco meses. O mês do vale tem cobertura reduzida (4.173 postos pesquisados, cerca de metade do usual), mas a queda já aparece nos meses de cobertura normal: R$ 5,04 em setembro de 2022.
3. **Recuperação gradual (2023–2026).** Desde o primeiro semestre de 2023, as variações oficiais da gasolina comum foram positivas em 5 de 6 semestres. A única exceção foi o 2S2025, com −1,41%.

**Fato: o diesel seguiu outro calendário.**
- O pico do diesel S10 veio dois meses depois do pico da gasolina: R$ 7,60 em julho de 2022.
- No segundo semestre de 2022, a gasolina caiu 23,9% e o S10 subiu 9,1%. Na média semestral, o S10 chegou a custar 32,5% mais que a gasolina comum, contra 7,5% menos no 1S2022.
- O ajuste do diesel só veio no 1S2023 (−17,9%).
- Em 2026, o S10 teve a maior alta entre semestres comparáveis (+12,7%). O salto concentrou-se em março, de R$ 6,15 para R$ 7,08, ou +15% em um mês. No mesmo mês a gasolina subiu 4,6%.

**Interpretação.** Gasolina e diesel não respondem aos mesmos choques no mesmo tempo.

**Hipótese (não testável com esta base).** A queda isolada da gasolina no segundo semestre de 2022 é compatível com mudanças tributárias sobre gasolina e etanol naquele período. A base não contém impostos, então isso não pode ser confirmado aqui.

**Fato: a gasolina aditivada acompanha a comum com um prêmio pequeno e estável.** A diferença foi de 2,1% no 1S2022 e de 3,0% no 1S2026. Na prática, a dinâmica é a mesma, e o restante do relatório usa a gasolina comum como referência.

**Fato: o etanol tem ciclo próprio.**
- O etanol caiu até o 1S2024 (R$ 3,90, −26,6% contra o 1S2022), quando a gasolina já subia havia dois semestres.
- Depois subiu 20,6% até o 1S2026.
- No 2S2026 parcial voltou a cair: R$ 4,32 nos meses de julho a outubro, 8,3% abaixo da média do 1S2026. A gasolina ficou estável.

---

## 3. Competitividade do etanol frente à gasolina

### 3.1 A regra dos 70%

A regra prática diz que o etanol compensa quando custa até 70% do preço da gasolina. Ela vem da diferença de rendimento energético entre os dois combustíveis em veículos flex.
- **Não é uma conclusão da ANP**, nem um resultado deste projeto.
- O ponto de equilíbrio real varia com o veículo e o uso.
- Aqui, 70% serve só como referência de mercado para ler a razão de preços.

### 3.2 Evolução nacional

| Semestre | Razão etanol/gasolina comum | Situação |
|---|---|---|
| 2S2021 (parcial) | 81,1% | |
| 1S2022 | 75,7% | |
| 2S2022 | 78,7% | |
| 1S2023 | 76,8% | |
| 2S2023 | **68,7%** | até 70% |
| 1S2024 | **67,6%** | até 70% |
| 2S2024 | **69,7%** | até 70% |
| 1S2025 | 71,2% | |
| 2S2025 | 71,6% | |
| 1S2026 | 71,8% | |
| 2S2026 (parcial) | **65,7%** | até 70% |

*Razão entre os preços médios de `preco_semestral_brasil`.*

**Fatos (série mensal):**
- A razão ficou em até 70% por **17 meses consecutivos**, de agosto de 2023 a dezembro de 2024.
- Voltou a ficar abaixo de 70% em **maio de 2026** e assim permaneceu até outubro de 2026.
- O pior momento para o etanol foi novembro de 2021 (82,1%). O melhor foi agosto de 2026 (64,6%).
- Entre fevereiro de 2026 (75,5%) e agosto de 2026 (64,6%), a razão caiu 10,9 pontos percentuais em seis meses. É o movimento mais rápido a favor do etanol em todo o período.

**Interpretação.** A competitividade do etanol não acompanha o nível de preço da gasolina.
- Em 2023–2024 o etanol ficou competitivo **enquanto a gasolina subia**, porque o próprio etanol caía.
- Em 2026 o ganho veio da queda do etanol, com a gasolina praticamente parada.
- O preço da gasolina sozinho não indica o momento do etanol; é preciso olhar a razão.

**Hipótese.** As duas maiores quedas da razão em seis meses ocorreram entre fevereiro e agosto de 2023 (−9,7 pontos) e entre fevereiro e agosto de 2026 (−10,9 pontos), no mesmo período do ano. Isso é compatível com um componente sazonal ligado à safra de cana, mas a base não tem dados de safra para confirmar.

### 3.3 Diferenças entre UFs

| Semestre | UFs com razão até 70% | Menor razão | Maior razão |
|---|---|---|---|
| 1S2022 | 2 | GO 68,9% | AP 102,0% |
| 2S2022 | 1 | MT 67,1% | AP 114,0% |
| 1S2024 | 9 | MT 57,6% | AP 89,0% |
| 1S2026 | 4 | MT 66,0% | AP 91,6% |
| 2S2026 (parcial) | **10** | MT 57,0% | AP 89,3% |

*Razão calculada por UF a partir de `preco_semestral_uf`; as 27 UFs têm preço de ambos os combustíveis em todos os semestres.*

**Fatos:**
- **Núcleo competitivo.** Mato Grosso ficou em até 70% em 9 dos 9 semestres completos (média de 64,7%). São Paulo, Mato Grosso do Sul e Paraná ficaram em 6. Goiás, em 4.
- **Expansão em 2026.** No 2S2026 parcial, além do núcleo (MT, SP, MS, GO e PR), aparecem MG, DF, BA, AM e AC. É a primeira vez que a Bahia entra no grupo.
- **Amapá.** Do 2S2021 ao 1S2023, o etanol custou mais que a gasolina em quatro semestres seguidos, chegando a 114,0% no 2S2022. O Amapá teve a maior razão do país em todos os semestres.

![Etanol hidratado por UF, 1S2026–2S2026](img/mapa_ranking_etanol_2026.png)
*Etanol hidratado, 1S2026–2S2026 (o 2S2026 é parcial): de R$ 4,09 em São Paulo a R$ 5,86 no Amapá. O contorno pontilhado marca UFs com cobertura reduzida em mais da metade dos meses do período.*

**Interpretação.** A competitividade do etanol é sobretudo um fenômeno do Centro-Sul produtor.
- Quando a média nacional cai abaixo de 70%, o efeito chega a outras UFs. Em 2026 esse efeito alcançou mais UFs fora desse núcleo do que em 2024.
- Para o Norte e boa parte do Nordeste, o etanol raramente é competitivo pela regra dos 70%.

---

## 4. Diferenças regionais

### 4.1 Regiões (gasolina comum, R$/litro, média ponderada pelos registros)

| Semestre | Norte | Nordeste | Centro-Oeste | Sul | Sudeste | Norte vs Sudeste |
|---|---|---|---|---|---|---|
| 1S2022 | 7,17 | **7,23** | 7,08 | 6,86 | 6,97 | +3,0% |
| 1S2024 | **6,15** | 5,88 | 5,80 | 5,84 | 5,65 | +8,7% |
| 2S2025 | **6,66** | 6,21 | 6,28 | 6,29 | 6,07 | +9,7% |
| 1S2026 | **7,01** | 6,76 | 6,54 | 6,55 | 6,43 | +9,1% |

**Fatos:**
- A região mais cara mudou: Centro-Oeste no 2S2021, Nordeste no 1S2022 e no 2S2022, e Norte em todos os semestres desde o 1S2023.
- O Sudeste foi a região mais barata em 10 dos 11 semestres. A exceção foi o 1S2022, quando a mais barata foi o Sul.
- O prêmio do Norte sobre o Sudeste aumentou: foi de 1,8% (2S2021), 3,0% (1S2022) e 5,0% (2S2022) para valores entre 7,3% e 10,9% desde 2023 (10,2% no 2S2026 parcial).

<img src="img/mapa_gasolina_2026.png" alt="Gasolina comum por UF, 1S2026–2S2026" width="360">

*Gasolina comum, 1S2026–2S2026 (o 2S2026 é parcial): de R$ 6,33 em Minas Gerais a R$ 7,49 em Roraima. Os tons mais escuros se concentram no Norte. O contorno pontilhado marca UFs com cobertura reduzida em mais da metade dos meses do período.*

### 4.2 UFs

**Fatos:**
- **Mais caras.** O Acre esteve entre as 3 UFs mais caras em 10 dos 11 semestres e foi a mais cara de todas do 2S2023 ao 2S2025. O Amazonas esteve entre as 3 em 8 semestres. No 2S2026 parcial, a mais cara é Roraima (R$ 7,57).
- **Mais baratas.** São Paulo esteve entre as 3 mais baratas em 9 semestres, o Amapá em 8 e o Piauí em 6.
- **Comparação 1S2022 × 1S2026:** 22 UFs ficaram mais baratas. As 5 restantes são todas do Norte:

| UF | Diferença 1S2022 → 1S2026 |
|---|---|
| Roraima | +8,8% |
| Amapá | +3,4% |
| Amazonas | +1,2% |
| Acre | +0,9% |
| Rondônia | +0,1% |
| Brasil | −6,6% |
| Maiores quedas: Piauí, Rio de Janeiro, Minas Gerais | −16,0%, −13,9%, −13,8% |

*Diferença entre preços médios, não variação oficial por municípios comuns.*

### 4.3 Dispersão entre UFs (gasolina comum)

| Semestre | Menor preço | Maior preço | Amplitude | Coeficiente de variação |
|---|---|---|---|---|
| 1S2022 | AP 6,22 | RJ 7,62 | R$ 1,39 | 4,3% |
| 2S2022 | AP 4,85 | AC 5,95 | R$ 1,10 | 4,1% |
| 1S2025 | PI 6,00 | AC 7,73 | R$ 1,73 | 6,0% |
| 2S2025 | PI 5,84 | AC 7,60 | **R$ 1,76** | 6,0% |
| 1S2026 | MG 6,34 | AC 7,48 | R$ 1,14 | 4,9% |

**Fatos:** a dispersão entre UFs aumentou entre o 2S2022 e o 2S2025: o coeficiente de variação foi de 4,1% para 6,0%. O único recuo nesse intervalo foi no 1S2024 (de 5,3% para 5,1%). No 1S2026 a dispersão caiu para 4,9%, com a amplitude recuando para R$ 1,14.

**Interpretação.**
- A queda de 2022 aproximou os preços entre os estados.
- A recuperação posterior foi desigual, mais forte no Norte, e reabriu as diferenças.
- Em 2026 houve uma reconvergência parcial, embora o Norte continue com prêmio de cerca de 9%.

### 4.4 Efeito da cobertura reduzida

- **No Brasil:** a pesquisa teve cobertura reduzida em 13 meses: out/2022–jan/2023, jul–dez/2024 e ago–out/2025. No 2S2024 apenas 358 municípios foram pesquisados, contra 461 no 1S2022.
- **Nas UFs dos extremos:** as UFs que mais aparecem nas pontas do ranking estão entre as de cobertura mais irregular. De 61 meses, o Amapá e o Mato Grosso tiveram cobertura não normal em 33, o Acre em 29 e Roraima em 25.

**Interpretação.**
- Preços de UFs com amostra irregular oscilam mais por composição da amostra. Os extremos dessas UFs devem ser lidos como indicativos.
- O aumento da dispersão em 2024–2025 coincide em parte com meses de cobertura reduzida, mas não depende só deles: o 1S2025, sem nenhum mês de cobertura reduzida no Brasil, tem coeficiente de variação de 6,0%.
- O alerta de cobertura só sinaliza; nenhum registro foi excluído (D17).

### 4.5 Ranking das 27 UFs

| Posição | UF | Gasolina 1S2022 | Gasolina 1S2026 | Diferença | Gasolina 2S2026 (parcial) | Etanol/gasolina 2S2026 (parcial) |
|---:|---|---:|---:|---:|---:|---:|
| 1 | Acre (AC) | 7,41 | 7,48 | +0,9% | 7,38 | 68,5% |
| 2 | Roraima (RR) | 6,84 | 7,44 | +8,8% | 7,57 | 71,3% |
| 3 | Amazonas (AM) | 7,22 | 7,31 | +1,2% | 7,39 | 68,4% |
| 4 | Rondônia (RO) | 7,21 | 7,21 | +0,1% | 7,36 | 71,9% |
| 5 | Bahia (BA) | 7,43 | 7,02 | −5,6% | 6,89 | 68,0% |
| 6 | Sergipe (SE) | 7,04 | 6,95 | −1,2% | 7,02 | 76,4% |
| 7 | Tocantins (TO) | 7,26 | 6,92 | −4,7% | 6,97 | 71,4% |
| 8 | Pernambuco (PE) | 7,01 | 6,84 | −2,3% | 6,87 | 73,3% |
| 9 | Rio Grande do Norte (RN) | 7,39 | 6,75 | −8,5% | 6,78 | 78,3% |
| 10 | Ceará (CE) | 7,23 | 6,73 | −6,9% | 6,96 | 74,7% |
| 11 | Pará (PA) | 7,27 | 6,71 | −7,7% | 6,78 | 72,5% |
| 12 | Alagoas (AL) | 7,09 | 6,68 | −5,8% | 6,85 | 74,1% |
| 13 | Paraná (PR) | 6,93 | 6,66 | −4,0% | 6,58 | 63,2% |
| 14 | Mato Grosso (MT) | 6,79 | 6,65 | −2,1% | 6,80 | 57,0% |
| 15 | Santa Catarina (SC) | 6,88 | 6,59 | −4,1% | 6,45 | 70,3% |
| 16 | Rio de Janeiro (RJ) | 7,62 | 6,55 | −13,9% | 6,68 | 72,1% |
| 17 | Goiás (GO) | 7,29 | 6,54 | −10,2% | 6,59 | 62,7% |
| 18 | Maranhão (MA) | 7,06 | 6,51 | −7,9% | 6,80 | 76,8% |
| 19 | Espírito Santo (ES) | 7,18 | 6,50 | −9,5% | 6,53 | 71,8% |
| 20 | Mato Grosso do Sul (MS) | 7,00 | 6,48 | −7,5% | 6,56 | 61,2% |
| 21 | Rio Grande do Sul (RS) | 6,77 | 6,45 | −4,8% | 6,29 | 74,3% |
| 22 | Amapá (AP) | 6,22 | 6,44 | +3,4% | 6,53 | 89,3% |
| 23 | Distrito Federal (DF) | 7,22 | 6,43 | −10,9% | 6,51 | 65,6% |
| 24 | São Paulo (SP) | 6,68 | 6,42 | −3,8% | 6,39 | 59,3% |
| 25 | Piauí (PI) | 7,61 | 6,40 | −16,0% | 6,80 | 71,6% |
| 26 | Paraíba (PB) | 6,90 | 6,34 | −8,1% | 6,50 | 73,2% |
| 27 | Minas Gerais (MG) | 7,35 | 6,34 | −13,8% | 6,31 | 65,2% |

*Gasolina comum em R$/litro, da UF mais cara para a mais barata no 1S2026. A diferença compara preços médios e não é a variação oficial por municípios comuns. Fonte: `preco_semestral_uf`.*

---

## 5. Evolução do volume comercializado

**Escopo.**
- Volume vendido a postos revendedores (fonte ANP por segmento).
- A **gasolina C** inclui gasolina comum, aditivada e premium, com etanol anidro misturado.
- O **etanol hidratado** é vendido puro.
- Os dois estão em litros, sem equivalência energética: 1 litro de etanol não substitui 1 litro de gasolina.
- Não há volume de diesel (D15).

### 5.1 Média mensal por semestre (milhões de litros por mês)

| Semestre | Gasolina C | Etanol hidratado | Participação do etanol (litros) |
|---|---|---|---|
| 2S2021 (parcial, 3 meses) | 3.676,2 | 1.172,7 | 24,2% |
| 1S2022 | 3.274,4 | 1.254,1 | 27,7% |
| 2S2022 | 3.861,4 | 1.261,9 | 24,6% |
| 1S2023 | 3.836,9 | 1.136,5 | 22,9% |
| 2S2023 | 3.795,0 | 1.511,9 | 28,5% |
| 1S2024 | 3.548,1 | 1.754,8 | 33,1% |
| 2S2024 | 3.814,6 | 1.807,2 | 32,1% |
| 1S2025 | 3.695,2 | 1.737,9 | 32,0% |
| 2S2025 | 4.041,3 | 1.743,1 | 30,1% |
| 1S2026 | 3.902,4 | 1.706,1 | 30,4% |
| 2S2026 (parcial, 4 meses) | 3.951,2 | 2.013,9 | 33,8% |

*Fonte: ANP, `volume_revenda_semestral_brasil`. Média mensal = total do semestre ÷ meses com dado.*

### 5.2 Achados

![Volume vendido a postos revendedores por semestre](img/evolucao_volume.png)
*Brasil, 2S2021–2S2026, total do semestre em bilhões de litros. As barras hachuradas são semestres parciais (3 e 4 meses), por isso são menores, e não devem ser comparadas às completas pelo total. A comparação correta usa a média mensal da tabela 5.1.*

**Fatos sobre o etanol: degrau e platô.**
- A média mensal saltou 54,4% entre o 1S2023 (1.136,5) e o 1S2024 (1.754,8). As variações oficiais foram de +33,0% no 2S2023 e +16,1% no 1S2024.
- Depois disso o volume ficou estável por quatro semestres, entre 1.706 e 1.807 milhões de litros por mês, com variações entre −3,8% e +3,0%.
- O 2S2026 parcial tem a maior média mensal da série (2.013,9).

**Fatos sobre a gasolina C: crescimento moderado e oscilante.**
- O volume semestral cresceu 19,2% entre o 1S2022 e o 1S2026.
- As variações semestrais alternam sinal: +17,9%, −0,6%, −1,1%, −6,5%, +7,5%, −3,1%, +9,4% e −3,4%.
- Em 2022, 2024 e 2025 o segundo semestre superou o primeiro. Em 2023, não (3.795,0 contra 3.836,9 por mês).
- O 1S2022 é o semestre mais fraco da série (3.274,4 por mês).

**Fatos regionais (1S2022 → 1S2026, volume semestral).**
- O etanol cresceu mais no Norte (+96,8%) e no Sul (+84,1%), regiões onde partia de uma participação baixa: de 7,0% para 11,2% no Norte e de 9,5% para 14,2% no Sul.
- No Centro-Oeste e no Sudeste, onde o etanol já tinha cerca de 40% do volume em litros, o crescimento foi de cerca de 32%.
- A participação do etanol no Centro-Oeste chegou a 49,0% no 1S2024.

**Relação com preços.**
- O projeto não calcula correlação, razão ou indicador combinado entre preço e volume (D12). Um motivo é que o volume de gasolina C mistura três produtos, e o preço de referência é só o da gasolina comum.
- **Hipótese.** O degrau do volume de etanol (2S2023–1S2024) ocorre no mesmo período em que a razão de preços ficou abaixo de 70%. A coincidência de calendário é compatível com substituição entre combustíveis, mas não demonstra causalidade.
- Testar essa hipótese exigiria:
  - séries de preço e volume do mesmo produto;
  - controle de frota, renda e sazonalidade;
  - uma nova decisão metodológica que reabrisse a D12.

---

## 6. Perspectivas e estimativas

### 6.1 O que admite projeção estatística

Critério do projeto: regressão linear sobre os 9 semestres completos (1S2022–1S2026), publicada só com R² ≥ 0,6.

| Série (Brasil) | R² | Projeção 2S2026 | Faixa 95% | Observado no 2S2026 parcial |
|---|---|---|---|---|
| **Volume de etanol hidratado** (média mensal) | **0,69** | **1.941,8 mi L/mês** | 1.483,6 – 2.399,9 | 2.013,9 (4 meses) |
| Volume de gasolina C (média mensal) | 0,32 | não publicada | — | 3.951,2 (4 meses) |
| Preço gasolina comum | 0,06 | não publicada | — | R$ 6,57 |
| Preço gasolina aditivada | 0,08 | não publicada | — | R$ 6,77 |
| Preço etanol hidratado | 0,01 | não publicada | — | R$ 4,32 |
| Preço diesel S10 / S500 | 0,00 | não publicada | — | R$ 7,11 / R$ 6,79 |

**Projeção estatística.**
- Pela tendência dos semestres completos, a média mensal de etanol no 2S2026 seria de 1.941,8 milhões de litros.
- A tendência explica cerca de 70% das variações entre semestres, o que dá confiança moderada.
- O valor parcial (2.013,9, com 4 de 6 meses) está dentro da faixa e acima do ponto central.
- **Ressalva:** a reta é puxada pelo degrau de 2023–2024. Depois dele, a série ficou estável, então a projeção tende a superestimar o crescimento se o platô continuar.

### 6.2 Exercício de sensibilidade (exploratório)

Se o choque de 2022 for excluído (7 semestres, 1S2023–1S2026), as séries de preço passam a ter tendência clara. Essa janela foi escolhida depois de observar os dados, então o resultado é só **exploratório** e não substitui a regra do projeto.

| Série | R² | Tendência para 2S2026 | Faixa 95% | 2S2026 parcial |
|---|---|---|---|---|
| Gasolina comum | 0,93 | R$ 6,74 | 6,34 – 7,13 | R$ 6,57 (abaixo da tendência) |
| Etanol hidratado | 0,77 | R$ 4,75 | 4,21 – 5,28 | R$ 4,32 (perto do limite inferior) |
| Diesel S10 | 0,72 | R$ 6,72 | 6,01 – 7,42 | R$ 7,11 (acima da tendência) |

**Interpretação.** Os meses de julho a outubro de 2026 mostram:
- a gasolina abaixo da tendência de alta;
- o etanol bem abaixo da tendência;
- o diesel acima dela.

Isso confirma o descolamento descrito nas seções 2 e 3.

### 6.3 Cenários direcionais (sem valores)

- **Gasolina.** Se o padrão desde 2023 continuar, a direção é de alta gradual. Os quatro meses do 2S2026 mostram estabilidade, entre R$ 6,54 e R$ 6,62 por mês, sem indicar ainda uma nova direção.
- **Etanol.** Mantida a queda do 2S2026, o etanol segue competitivo em mais UFs. O histórico mostra que essa vantagem já se desfez em menos de um ano (2025).
- **Diesel.** A média do semestre parcial é a mais alta da série semestral. Não há base para dizer se ele se mantém, porque, em 2022, um nível semelhante foi seguido de queda de 18%.
- **Regional.** Nada indica, até aqui, redução do prêmio do Norte (10,2% no 2S2026 parcial).

Esses cenários são hipóteses de continuidade, não previsões.

---

## 7. Limitações da análise

1. **Amostra, não censo.** O LPC pesquisa uma amostra de postos e municípios: 417 municípios no 2S2026, de 5.570. Os preços médios representam os municípios pesquisados.
2. **Cobertura variável.** Há 13 meses de cobertura nacional reduzida, e várias UFs (AP, MT, AC, RR, entre outras) têm cobertura irregular. Nenhum valor foi estimado ou completado.
3. **Semestres parciais.** O 2S2021 tem 3 meses e o 2S2026 tem 4. Valores parciais foram comparados só pela média dos meses disponíveis, e a sazonalidade pode distorcer a comparação.
4. **Comparações de longo prazo.** As diferenças entre 1S2022 e 1S2026 não usam municípios comuns e podem refletir mudanças na amostra. As variações oficiais (D23) só existem entre semestres consecutivos.
5. **Escopo do volume.** Gasolina C inclui três tipos de gasolina com anidro misturado. Etanol e gasolina estão em litros, sem equivalência energética. Não há volume de diesel.
6. **Sem causas na base.** Impostos, preços internacionais, câmbio, safra e políticas de preço não fazem parte dos dados. Toda menção a causas é hipótese.
7. **Sem relação preço × volume.** Proibida pela D12 e não sustentada pelos dados disponíveis.
8. **Granularidade.** A análise é por Brasil, região e UF. Diferenças dentro de cada UF não foram analisadas.
9. **Projeções simples.** Regressão linear com 9 pontos, sem sazonalidade nem variáveis explicativas. Serve como referência, não como previsão oficial.

---

## 8. Reprodutibilidade

Todos os números foram calculados com DuckDB, só em leitura, sobre os arquivos de `data/processed/`:
- `preco_semestral_brasil.csv`
- `preco_semestral_uf.csv`
- `preco_mensal_brasil.csv`
- `cobertura_mensal_brasil.csv`
- `cobertura_mensal_uf.csv`
- `volume_revenda_semestral_brasil.csv`
- `volume_revenda_semestral_uf.csv`

A projeção do volume de etanol coincide com a calculada pelo assistente do dashboard V2.

**Fontes:**
- Agência Nacional do Petróleo, Gás Natural e Biocombustíveis (ANP): Levantamento de Preços de Combustíveis e Vendas de combustíveis por segmento.
- Instituto Brasileiro de Geografia e Estatística (IBGE): códigos, regiões e malha das unidades da federação.
