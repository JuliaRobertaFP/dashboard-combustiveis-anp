# Registro de decisões metodológicas

Projeto: Dashboard — Mercado Brasileiro de Combustíveis (ANP), distribuição e revenda, out/2021–out/2026.
Cada decisão traz data, quem decidiu, o que foi decidido, a evidência e onde se aplica. Decisões só mudam com um novo registro que substitua a anterior.

| ID | Data | Decisão | Aprovada por |
|---|---|---|---|
| D01 | 03/12/2026 | Fonte do volume principal: ANP — Vendas de combustíveis por segmento, segmento Posto Revendedor | Usuário |
| D02 | 03/12/2026 | Volume principal restrito a Gasolina C e Etanol hidratado | Usuário |
| D03 | 03/12/2026 | Volume de diesel fora do indicador principal | Usuário |
| D04 | 03/12/2026 | Diesel S500 e S10 permanecem no preço (LPC), sempre separados | Usuário |
| D05 | 03/12/2026 | SIMP só complementar; volumes nunca misturados com o arquivo de segmento; nota de comparabilidade obrigatória | Usuário |
| D06 | 03/12/2026 | GNV fora do dashboard nesta versão | Usuário |
| D07 | 03/12/2026 | Aviação, marítimo, ferroviário, geração de energia e outros usos não rodoviários excluídos dos indicadores automotivos | Usuário |
| D08 | 03/12/2026 | Não misturar produtos diferentes no cálculo de preço médio | Usuário |
| D09 | 03/12/2026 | UF "NI" nunca atribuída a um estado | Usuário |
| D10 | 03/12/2026 | Saldos negativos mantidos, registrados em log, anotados como "Saldo líquido negativo registrado na fonte — causa não confirmada." | Usuário (com ajuste do texto) |
| D11 | 03/12/2026 | Volume armazenado em m³ por mês × UF; exibido em milhões de litros por semestre | Usuário |

---

### D01 — Fonte do volume principal
- **Decisão:** usar `vendas-combustiveis-segmento-m3.csv` (ANP, dados abertos), filtro `SEGMENTO = POSTO REVENDEDOR`.
- **Evidência:**
  - Comparado ao SIMP (Bandeirado + Bandeira Branca), a diferença total é de +0,28% nos produtos automotivos, mas só 40% das células são idênticas.
  - Há divergências por UF: AM −6,14%, MT +1,86%, SP +0,86%. No diesel de SP, cerca de +4% a +5% ao mês.
  - A equivalência entre os dois recortes **não** está comprovada. O arquivo de segmento é a classificação oficial publicada pela ANP.
- **Documentos:** `docs/validacao_simp_x_segmento.md`, `docs/decisao_fonte_volume_revenda.md`.

### D02 e D03 — Produtos do volume; diesel fora
- **Decisão:** Gasolina C e Etanol hidratado no gráfico principal de volume. O volume de diesel fica fora.
- **Evidência:**
  - O "ÓLEO DIESEL" do arquivo de segmento coincide, em várias UFs, com o total que **inclui** o diesel marítimo vendido a postos. No AP, coincide em 61 de 61 meses.
  - O arquivo "diesel por tipo" separa S10, S500, marítimo, S1800 e outros, mas não tem segmento. As duas bases particionam o mesmo total (1.647 de 1.647 células iguais), então não podem ser cruzadas.
  - Só o SIMP cruza código de produto com mercado, mas o recorte de postos do SIMP não é equivalente ao segmento oficial (D01).
  - No SIMP, todos os códigos de gasolina C e etanol hidratado vendidos a postos são de uso automotivo.
- **Limitação registrada:** não existe, nas fontes oficiais disponíveis, volume de diesel rodoviário vendido a postos com recorte de segmento validado.
- **Documentos:** `docs/decisao_fonte_volume_revenda.md` (seção "Mapa de fontes"), `docs/classificacao_produtos_uso.csv`.

### D04 — Diesel no preço
- **Decisão:** os produtos DIESEL (S500) e DIESEL S10 do LPC continuam nos KPIs, no mapa e no gráfico de preços, sempre em séries separadas.
- **Evidência:** o LPC pesquisa preços em postos revendedores, só de produtos automotivos. Não há diesel marítimo nem de aviação na base (zero ocorrências).

### D05 — SIMP complementar
- **Decisão:**
  - O SIMP não alimenta o volume principal.
  - Seus volumes nunca são somados, misturados nem comparados ponto a ponto com o arquivo de segmento.
  - Todo visual complementar com SIMP exibe a nota de comparabilidade definida na especificação v2, e cada visual desses depende de aprovação própria.
  - Diesel no SIMP: apenas os códigos 820101034, 820101033, 820101012 e 820101013.

### D06 — GNV
- **Decisão:** fora do dashboard nesta versão, em preço e em volume.
- **Motivo:** a unidade é R$/m³, não comparável com R$/litro, e o arquivo de segmento não tem volume de GNV.

### D07 e D08 — Usos não rodoviários; sem mistura de produtos
- **Decisão:** nenhum indicador automotivo inclui aviação, marítimo, ferroviário, geração de energia, S1800 não rodoviário ou outros usos industriais. O preço médio é sempre de um único produto.
- **Evidência:**
  - Nenhuma base baixada contém produtos de aviação (busca por AVIA, QAV, QUEROSENE, JET e GAV: zero ocorrências). A aviação fica em arquivos próprios da ANP, que não foram baixados.
  - A classificação produto a produto está em `docs/classificacao_produtos_uso.csv`.

### D09 — UF "NI"
- **Evidência:**
  - O arquivo de segmento não contém "NI": as 27 UFs batem com o IBGE.
  - No SIMP, no período do projeto, há 13.183 linhas com `UF Destino = NI`. São só do mercado Consumidor Final e nenhuma está nos mercados de posto.
  - A leitura provável é "UF de destino não informada". É uma inferência dos dados, sem definição oficial disponível: o PDF de metadados do SIMP está fora do ar (404).
- **Decisão:** "NI" nunca é atribuída nem redistribuída entre UFs. No SIMP fica fora do mapa e dos rankings, e em totais Brasil aparece numa linha própria.
- **Script:** `scripts/13_investigar_ni_negativos.sql`.

### D10 — Saldos negativos
- **Evidência:**
  - Arquivo de segmento: 8 negativos em todo o histórico, entre jul/2023 e jun/2025, só em TRR e Consumidor Final. Nenhum em Posto Revendedor, então a tabela final não tem negativos.
  - SIMP, no período do projeto: 283 negativos (−11.453 m³). Nenhum convive com uma linha positiva da mesma chave. Em 131 casos, a venda do mesmo agente e da mesma chave no mês anterior cobre o valor, um padrão compatível com devolução ou correção. **Causa não confirmada documentalmente.**
  - Diesel por tipo: 1 negativo (dez/2025, SE, diesel marítimo, −70 m³).
- **Decisão:**
  - Manter os valores originais (venda líquida).
  - Registrar todos no log `data/processed/qualidade/negativos_fontes.csv`.
  - Nunca transformar em zero nem excluir.
  - Quando um valor exibido ficar negativo, mostrar a anotação **"Saldo líquido negativo registrado na fonte — causa não confirmada."**
  - Não classificar automaticamente como inconsistência.
- **Ajuste do usuário:** a expressão "dado inconsistente na fonte", da proposta, foi substituída pela anotação acima.

### D11 — Unidade e granularidade
- **Decisão:** a tabela final guarda volume em m³ e em milhões de litros (m³ ÷ 1.000), mês a mês por UF. Os visuais agregam por semestre.
- **Variação semestral:** só entre semestres completos consecutivos. 2S2021 e 2S2026 são parciais; o 1S2022 não é comparável porque o anterior é parcial.

---

## Decisões de 03/12/2026 (aprovação da tabela final e especificação v2.1)

| ID | Decisão | Aprovada por |
|---|---|---|
| D12 | Sem gráfico combinado de preço e volume na primeira versão; os dois gráficos ficam separados | Usuário (rejeitou a proposta da v2) |
| D13 | KPIs de preço exigem um combustível selecionado | Usuário |
| D14 | Filtro por UF no gráfico de volume | Usuário |
| D15 | Com diesel selecionado, o gráfico de volume mostra mensagem de indisponibilidade em vez de um valor | Usuário |
| D16 | Tabela final de volume aprovada | Usuário |

### D12 — Sem gráfico combinado de preço e volume
- **Decisão:** preço e volume ficam em gráficos separados nesta versão: sem eixo duplo, sem índice comum e sem sobreposição. O assistente de IA descreve as duas séries separadamente e não calcula indicador combinado, razão nem correlação.
- **Motivo (usuário):** o volume de Gasolina C inclui gasolina comum, aditivada e premium, enquanto o preço do LPC usado como referência é o da gasolina comum. A combinação poderia levar a interpretações equivocadas.
- **Substitui:** o gráfico "Comparação entre preço e volume" da v1 e a correspondência Gasolina C ↔ GASOLINA proposta na v2.
- **Reabertura:** só com uma nova decisão registrada.

### D13 — Seleção obrigatória de combustível nos KPIs
- **Decisão:** não existe opção "todos os combustíveis" nos KPIs de preço.
- **Motivo:** evitar médias que misturem produtos (aplica D08).

### D14 — Filtro por UF no volume
- **Decisão:** o gráfico de volume tem filtro por UF.
- **Dados:** usa `volume_revenda_semestral_uf.csv`. Volume por UF é o volume vendido a postos daquela UF, não o volume por posto (regra de qualidade 7).

### D15 — Diesel sem volume
- **Decisão:** com diesel selecionado, o gráfico de volume mostra: "Volume de diesel não disponível no indicador principal (a fonte oficial não separa o diesel rodoviário vendido a postos)". Nunca aparece zero nem um valor estimado.

### D16 — Tabela final de volume aprovada
- **Arquivos:** `data/processed/volume_revenda_mensal_uf.csv` (3.294 registros), `volume_revenda_semestral_uf.csv` (594) e `volume_revenda_semestral_brasil.csv` (22).
- **Qualidade:** log de negativos em `qualidade/negativos_fontes.csv`; validações V01–V30 em `qualidade/validacoes_volume.csv` (29 OK, 1 informativa).

---

## Decisões de 03/12/2026 (aprovação das tabelas de preço)

| ID | Decisão | Aprovada por |
|---|---|---|
| D17 | Alerta de cobertura reduzida quando postos ou municípios do mês ficam abaixo de 90% da mediana de referência | Usuário |
| D18 | Aviso explícito de baixa comparabilidade quando a variação se baseia em menos de 3 municípios comuns | Usuário |
| D19 | Preço atípico mantido no cálculo e apenas sinalizado | Usuário |
| D20 | Tratamento do LPC (T1–T7) e tabelas de preço aprovados | Usuário |

### D17 — Alerta de cobertura (90%)
- **Referência:**
  - Mediana mensal calculada **separadamente para cada UF e produto**, sobre o histórico mensal dessa mesma combinação em out/2021–out/2026.
  - No nível Brasil, a mediana é calculada por produto.
  - Entram só os meses com coleta. Um mês sem coleta recebe o alerta "Sem coleta no mês" e não reduz a referência.
- **Regra:** "Cobertura reduzida" quando os postos **ou** os municípios do mês ficam abaixo de 90% dessa mediana.
- **Efeito:** só sinaliza. Não exclui registros, não altera médias e não oculta períodos.
- **Calibração:** com 90%, o alerta nacional reproduz os três períodos da auditoria (out–dez/2022, jul–dez/2024 e ago–out/2025). Com 80%, jul–dez/2024 e out/2025 ficavam de fora.

### D18 — Baixa comparabilidade por UF
- **Regra:** quando a variação semestral é calculada com **menos de 3 municípios comuns**, a coluna `aviso_comparabilidade` recebe "Baixa comparabilidade: variação baseada em menos de 3 municípios comuns".
- **Efeito:** a variação continua disponível e deve ser exibida acompanhada do aviso.

### D19 — Preço atípico
- **Regra:** um registro abaixo de 0,5× ou acima de 2× a mediana de UF, mês e produto recebe `alerta_preco_atipico = true`, **permanece no cálculo** e é registrado em log.
- **Exclusão:** um registro só sai do cálculo com evidência documental de erro.
- **Caso atual:** Diesel S500 a R$ 3,14, São Paulo/SP, 26/09/2022, mantido.

### D20 — Tratamento do LPC e tabelas de preço
- **Regras aprovadas:**
  - T1: linhas totalmente vazias não são registros; ficam em log.
  - T2: coletas fora do período.
  - T3: GNV fora.
  - T4: cópias idênticas excedentes ficam fora do cálculo, mas mantidas na base com marcação e em log.
  - T5: preço inválido, unidade ou UF inválida.
  - T6: conflito de preço no mesmo posto e dia, apenas alerta.
  - T7: preço atípico, apenas alerta (D19).
- **Variação semestral:** só com municípios comuns e só entre semestres completos consecutivos.
- **Documentos:** `docs/tratamento_lpc_precos.md`, `data/processed/qualidade/validacoes_preco.csv`.

---

## Decisão de 03/12/2026 (aprovação do ETL e regra visual de cobertura)

| ID | Decisão | Aprovada por |
|---|---|---|
| D21 | Exibição dos alertas de cobertura: indicação discreta no mapa e nos tooltips; destaque mais visível só nos períodos nacionais críticos | Usuário |
| D22 | Preparação dos dados (ETL) aprovada; a construção visual segue a especificação | Usuário |

### D21 — Exibição dos alertas de cobertura
- **Registros:** os 3.030 alertas "Cobertura reduzida" (mês × UF × produto) ficam como estão.
- **No dashboard:**
  - indicação **discreta** no mapa (por exemplo, um marcador ou contorno na UF) e nos tooltips;
  - nada é escondido nem excluído e as médias não mudam.
- **Destaque mais visível:** só nos **períodos nacionais críticos**, isto é, os meses com alerta no nível Brasil (`cobertura_mensal_brasil.csv`):
  - out–dez/2022, jul–dez/2024 e ago–out/2025, em todos os produtos;
  - jan/2023, em 4 produtos;
  - jun–jul/2025, nov/2025 e jan/2026, só no Diesel S500.
- **Mudanças:** alterar regras metodológicas ou dados aprovados exige apresentar a justificativa antes.

### D22 — Fechamento do ETL
- **Documento:** `docs/fechamento_etl.md`, com tabelas, logs, validações, inventário reconciliado (109 originais e 1 falha 404), regras finais, limitações e reprodução.

---

## Decisões de 03/12/2026 (layout, filtros e plataforma)

| ID | Decisão | Aprovada por |
|---|---|---|
| D23 | KPI de variação: último semestre completo da seleção × semestre completo anterior | Usuário |
| D24 | Marcador de cobertura no mapa quando mais da metade dos meses do período tem cobertura reduzida | Usuário |
| D25 | Ranking das 27 UFs ao lado do mapa | Usuário |
| D26 | Plataforma: artifact do tipo Data, consumindo só as tabelas finais aprovadas | Usuário |

### D23 — KPI de variação
- **Cálculo:** compara o **último semestre completo** dentro do período selecionado com o **semestre completo imediatamente anterior**, usando municípios comuns.
- **No período padrão:** 1S2026 × 2S2025.
- **Sem comparação possível:** se a seleção não tiver dois semestres completos e consecutivos comparáveis, o KPI mostra "Variação não comparável".
- **Rótulo:** mostra sempre os semestres usados.

### D24 — Cobertura no mapa
- **Marcador:** a UF é marcada quando **mais da metade** dos meses do período selecionado tem "Cobertura reduzida" para o combustível selecionado.
- **Tooltip:** sempre informa "N de M meses com cobertura reduzida".
- **Efeito:** o alerta não exclui nem altera dados.

### D25 — Ranking das UFs
- **Exibição:** barras horizontais com as 27 UFs, ao lado do mapa.
- **Filtros:** respeita combustível e período; a UF selecionada fica destacada.
- **Empates:** UFs com o mesmo preço exibido (R$ com 2 casas) recebem a mesma posição (ranking de competição "1, 2, 2, 4"). Nos KPIs de maior e menor preço, todas as UFs empatadas são listadas.

### D26 — Plataforma
- **Artifact:** do tipo Data, que lê **só as tabelas finais aprovadas**, sem refazer o ETL.
- **Fora do artifact:** scripts, tabelas, documentação e instruções de reprodução ficam no projeto.
- **Assistente:** usa os dados disponíveis na página, respeita as limitações metodológicas e informa os períodos considerados em cada resposta.
- **Mantido:**
  - preço e volume em gráficos separados;
  - sem correlação nem relação preço × volume;
  - avisos de cobertura, comparabilidade e períodos parciais.

---

## Decisão de 04/12/2026 (revisão formal da D26: segunda versão do dashboard)

| ID | Decisão | Aprovada por |
|---|---|---|
| D27 | Revisão da D26: criar uma V2 independente como artifact comum, com assistente de IA integrado pelo recurso nativo `sample`; a V1 (tipo Data) é preservada sem alteração | Usuário |

### D27 — Segunda versão (V2) com assistente integrado
- **Motivo:** o tipo Data não permite declarar o recurso `sample`, que é a única forma nativa, sem API paga, de a própria página enviar perguntas ao Claude. Uma caixa de conversa funcional dentro do dashboard só é possível num artifact comum.
- **V1 preservada:** o artifact Data (`a2500bf0-…`) continua publicado e sem alteração, com o painel Fontes, a verificação automática e o painel nativo do Claude ao lado. A cópia `dashboard/index.html` não é alterada. A D26 continua valendo para a V1.
- **V2:** artifact comum `ee99abed-4804-40bf-ad13-6f3631808771`, montado por `scripts/19_montar_dashboard_v2.ps1` a partir da cópia da V1. Os estilos, a marcação e os scripts de leitura, cálculo e desenho da V1 entram sem alteração. Uma camada própria (`dash_v2.js`) oferece as mesmas funções que o tipo Data oferecia.
- **Dados:** as mesmas 7 tabelas aprovadas, publicadas como arquivos da V2 com os mesmos bytes (SHA-256 iguais). Sem ETL, sem BigQuery, sem escrita.
- **Regras mantidas:** D01–D26 e as regras R1–R3 sem alteração, assim como os avisos de cobertura, de semestres parciais, de valores ausentes e de UF "NI".
- **Assistente:** usa a conta Claude de quem pergunta, sem custo para o autor. Exige login numa conta Claude. Responde com os filtros ativos, a partir dos mesmos dados e cálculos da página, e segue as regras de "Sobre os dados", incluindo a proibição de relacionar preço e volume.
- **Escolha da versão principal:** fica para o usuário, depois de comparar as duas.
