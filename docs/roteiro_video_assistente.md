# Roteiro do vídeo: assistente de IA no dashboard

**Objetivo:** mostrar o assistente funcionando de verdade, sem simulação. As perguntas são feitas ao vivo no painel do Claude ao lado do dashboard, e as respostas não são editadas.
**Duração sugerida:** 2 a 3 minutos.
**Gravação:** Ferramenta de Captura do Windows (Win+Shift+R), gratuita. Exporte em MP4 com menos de 10 MB para caber direto no README do GitHub.

## Como os resultados esperados foram obtidos

- **Origem:** os valores abaixo foram calculados em 04/12/2026 direto das tabelas aprovadas em `data/processed/`, com consulta somente de leitura no DuckDB. Nenhuma tabela foi alterada.
- **Tabelas usadas:**
  - `preco_semestral_brasil.csv`
  - `preco_semestral_uf.csv`
  - `cobertura_mensal_brasil.csv`
  - `volume_revenda_semestral_brasil.csv`
- **Cálculo da página:** a coluna "Cálculo da página" indica qual cálculo do dashboard mostra cada número.
- **Uso:** servem para conferir as respostas depois da gravação (etapa 6).
- **Resposta incorreta:** se o assistente errar um número ou ignorar uma limitação, a resposta não entra nos exemplos e a pergunta é refeita.
- **Margem:** pequenas diferenças de arredondamento (ex.: 6,12 × 6,1228) não são erro.

## Preparação

1. Abrir o dashboard e clicar em "Restaurar filtros": Gasolina comum, Brasil, 2S2021–2S2026.
2. Abrir o painel do Claude ao lado, numa conversa nova.
3. Mostrar por 5 segundos a linha "Analisar com IA" e o painel "Sobre os dados".

---

## Pergunta 1 — KPI

**Ação:** clicar no cartão **Variação semestral**.
**Pergunta:** "O que significa essa variação de +5,9%? Quais semestres foram comparados?"

**Resultados esperados**

| Item | Valor | Fonte / cálculo |
|---|---|---|
| Semestres comparados | 1S2026 × 2S2025 | `kpi` (D23): o 2S2026 é parcial, então entra o último semestre completo |
| Variação | +5,88% (exibida +5,9%) | `preco_semestral_brasil.variacao_pct_municipios_comuns`, Gasolina comum, 1S2026 |
| Municípios comuns | 412 | `preco_semestral_brasil.municipios_comuns`, 1S2026 |
| Preço com municípios comuns | R$ 6,56 (1S2026) × R$ 6,20 (2S2025) | colunas `preco_medio_atual_…` e `preco_medio_anterior_…` |
| Preço médio do período | R$ 6,12 (1.154.891 registros) | `kpi.preco_medio`, média ponderada por `registros` (R1) |

**A resposta deve:**
- informar os semestres comparados;
- explicar a regra de municípios comuns;
- dizer que o 2S2026 é parcial e por isso não foi usado.

---

## Pergunta 2 — gráfico

**Ação:** trocar o combustível para **Etanol hidratado** e clicar no gráfico **Evolução dos preços por semestre**.
**Pergunta:** "Qual foi a tendência do preço do etanol no período? Há algum semestre que exige cuidado na leitura?"

**Resultados esperados** (preço médio do Brasil, R$/litro)

| Semestre | Preço | Variação (municípios comuns) | Observação |
|---|---|---|---|
| 2S2021 | 5,35 | não comparável | parcial (3 meses) |
| 1S2022 | 5,32 | não comparável | anterior parcial |
| 2S2022 | 4,21 | −20,8% | cobertura nacional reduzida (out–dez/2022) |
| 1S2023 | 4,10 | −2,6% | cobertura reduzida (jan/2023) |
| 2S2023 | 3,92 | −4,4% | |
| 1S2024 | 3,90 | −0,3% | menor preço do período |
| 2S2024 | 4,25 | +9,0% | cobertura reduzida (jul–dez/2024) |
| 1S2025 | 4,48 | +5,3% | |
| 2S2025 | 4,44 | −0,9% | cobertura reduzida (ago–out/2025) |
| 1S2026 | 4,71 | +6,2% | |
| 2S2026 | 4,32 | não comparável | parcial (4 meses) |

**Fontes:**
- preços e variações: `preco_semestral_brasil` (Etanol hidratado);
- meses com cobertura reduzida: `cobertura_mensal_brasil` (13 meses, os mesmos da faixa âmbar e do cálculo `criticos`).

**A resposta deve:**
- descrever a queda até 2023–1S2024 e a alta a partir de 2S2024;
- sinalizar os semestres parciais e os de cobertura reduzida;
- não tratar o valor de 2S2026 como queda confirmada.

---

## Pergunta 3 — comparação entre estados

**Ação:** voltar para **Gasolina comum**, período completo, e clicar no **Ranking das UFs**.
**Pergunta:** "Compare São Paulo e Bahia: posição no ranking e variação do último semestre completo."

**Resultados esperados**

| UF | Preço médio do período | Posição (27 UFs) | Variação 1S2026 × 2S2025 | Municípios comuns |
|---|---|---|---|---|
| BA | R$ 6,42 | 5º | +11,3% | 27 |
| SP | R$ 5,94 | 26º | +6,0% | 99 |

**Referências:**
- AC tem o maior preço, R$ 7,04 (1º);
- AP tem o menor, R$ 5,76 (27º).

**Fontes:**
- preço e posição: cálculo `ufs` sobre `preco_semestral_uf`, com média ponderada por `registros` e ranking de competição sobre o preço com 2 casas (D25);
- variação: `preco_semestral_uf.variacao_pct_municipios_comuns`, 1S2026.

**A resposta deve:**
- informar o período e o combustível;
- lembrar que é média da amostra pesquisada;
- não atribuir causas como fato (por exemplo, tributação ou logística só podem aparecer como hipótese).

---

## Pergunta 4 — limitações metodológicas

**Ação:** clicar no gráfico **Volume vendido a postos revendedores**, ainda com Etanol hidratado selecionado.
**Pergunta:** "O volume de etanol caiu no 2S2026? Isso tem relação com a queda do preço?"

**Resultados esperados**

| Semestre | Volume de etanol hidratado (milhões de litros) | Situação |
|---|---|---|
| 1S2025 | 10.427,5 | completo |
| 2S2025 | 10.458,7 | completo |
| 1S2026 | 10.236,4 | completo (−2,1% sobre 2S2025) |
| 2S2026 | 8.055,7 | parcial (4 meses), variação não comparável |

**Fonte:** `volume_revenda_semestral_brasil` (Etanol hidratado).

**A resposta deve:**
- explicar que o 2S2026 tem só 4 meses, então o volume menor não indica queda;
- não calcular nem afirmar relação ou correlação entre preço e volume (regra do projeto);
- mencionar que o preço de 2S2026 também é parcial;
- opcionalmente, citar que o volume é só o vendido a postos revendedores.

---

## Depois da gravação (etapa 6)

1. Transcrever as quatro respostas sem editar.
2. Conferir cada número com as tabelas acima.
3. Registrar em `docs/exemplos_perguntas_respostas.md` só as respostas corretas, indicando a data da gravação e os filtros usados.
