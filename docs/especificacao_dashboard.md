# Especificação do Dashboard — Mercado Brasileiro de Combustíveis (ANP)

**Versão 2.3 — definitiva** · 03/12/2026
Substitui as versões 2.2, 2.1, 2 e 1. A versão 1 é o PDF original (PDF "Especificação do Dashboard — Mercado Brasileiro de Combustíveis (ANP)", 03/12/2026). O PDF original não foi alterado.
As mudanças em relação à v1 estão marcadas com **[v2]**, **[v2.1]**, **[v2.2]** ou **[v2.3]** e listadas no fim, no Controle de alterações. A justificativa de cada uma está em `docs/decisoes_metodologicas.md`.

---

## Objetivo e escopo

O produto é um dashboard que explica, para quem não é técnico, os preços no varejo e o volume de combustíveis vendido aos postos no Brasil, de outubro de 2021 a outubro de 2026.

O produto tem só duas funcionalidades. Não criar páginas ou módulos adicionais sem necessidade.

1. **Dashboard analítico:** uma tela principal com KPIs, mapa e gráficos interativos.
2. **Assistente virtual com IA:** integrado ao dashboard, responde perguntas e explica os indicadores usando apenas dados e métricas validados.

**Dentro do escopo:**
- Preços de revenda dos combustíveis.
- Preços de distribuição, apenas quando houver dados compatíveis e validados.
- Volume destinado aos postos revendedores e sua evolução.
- Diferenças de comportamento entre categorias de combustíveis.
- Comparações geográficas entre estados.

**Fora do escopo:** produção, importação e refino de petróleo.

**[v2] Produtos e usos.** O dashboard trata só de combustíveis **automotivos rodoviários**.
- **Não entram** em nenhum indicador: combustíveis de aviação, diesel e óleos marítimos, uso ferroviário, geração de energia elétrica, diesel S1800 não rodoviário e demais usos industriais ou não rodoviários.
- **GNV fica fora do dashboard nesta versão**, tanto em preço quanto em volume.
- A classificação de cada produto, fonte por fonte, está em `docs/classificacao_produtos_uso.csv`.

| Indicador | Produtos |
|---|---|
| Preço de revenda (LPC) | Gasolina comum, Gasolina aditivada, Etanol hidratado, Diesel S500, Diesel S10, cada um com média própria |
| Volume destinado aos postos | Gasolina C e Etanol hidratado |
| Volume de diesel | **Fora do indicador principal** (ver Fontes) |

## Recorte temporal e semestres

Todo o dashboard usa um único período: **01/10/2021 a 31/10/2026**. Os gráficos temporais usam semestres; os dados de origem ficam guardados mês a mês.

O período vale para KPIs, mapa, gráficos, comparações, filtros e assistente de IA. Não usar 2016–2025 em nenhuma visualização principal e não completar lacunas com dados anteriores. O usuário pode reduzir o período, mas nunca ultrapassar essa janela.

**Por que esse recorte:** o LPC mudou de metodologia em setembro de 2020. Começar em outubro de 2021 evita misturar metodologias e deixa de fora a fase inicial do novo levantamento. Isso não garante amostra constante: a cobertura de postos e municípios continua sendo monitorada.

| Semestre | Meses | Situação | Variação semestral |
|---|---|---|---|
| 2S2021 | out–dez/2021 | Parcial (3 meses) | Não comparável |
| 1S2022 | jan–jun/2022 | Completo | Não comparável (anterior é parcial) |
| 2S2022 | jul–dez/2022 | Completo | Calculada |
| 1S2023 | jan–jun/2023 | Completo | Calculada |
| 2S2023 | jul–dez/2023 | Completo | Calculada |
| 1S2024 | jan–jun/2024 | Completo | Calculada |
| 2S2024 | jul–dez/2024 | Completo | Calculada |
| 1S2025 | jan–jun/2025 | Completo | Calculada |
| 2S2025 | jul–dez/2025 | Completo | Calculada |
| 1S2026 | jan–jun/2026 | Completo | Calculada |
| 2S2026 | jul–out/2026 | Parcial (4 meses) | Não comparável |

Os semestres parciais ficam sempre identificados como parciais e nunca são apresentados como semestres completos. Também não existe comparação alternativa, como jul–out/2026 contra jul–out/2025.

## KPIs principais

Quatro KPIs ficam na primeira linha da tela, todos baseados no LPC/ANP e atualizados conforme os filtros.

| KPI | O que mostra | Regras |
|---|---|---|
| 1. Preço médio no varejo | Preço médio de revenda por litro | R$ com duas casas decimais; média simples da amostra pesquisada; **[v2] sempre de um único produto, nunca uma média entre produtos** |
| 2. Variação do preço no varejo | Aumento ou redução em % em relação ao período anterior equivalente | Mesmo combustível e mesma abrangência geográfica; apenas municípios presentes nos dois períodos |
| 3. Estado com maior preço | UF com o maior preço médio de revenda | Calculado dinamicamente conforme os filtros |
| 4. Estado com menor preço | UF com o menor preço médio de revenda | Calculado dinamicamente conforme os filtros |

- A quantidade de postos pesquisados e de municípios cobertos aparece como informação complementar de cobertura, sem ocupar um KPI de destaque.
- O volume comercializado não é KPI principal; ele aparece no gráfico histórico.
- A granularidade semestral dos gráficos não altera os KPIs.
- **[v2, aprovado na v2.1]** Os KPIs exigem um combustível selecionado. Não existe opção "todos os combustíveis" para preço.

## Mapa de preços por UF

Um mapa coroplético das 27 UFs mostra o preço médio de revenda do LPC, perto dos KPIs na tela principal.

- **Cores:** escala proporcional aos valores reais da ANP, para comparar visualmente os estados mais caros e mais baratos.
- **Filtros:** combustível e período, dentro de out/2021–out/2026.
- **Tooltip:** nome do estado, preço médio de revenda, postos pesquisados, municípios cobertos e variação percentual em relação ao período anterior, quando comparável.
- **Variação:** calculada só com os municípios presentes nos dois períodos dentro da UF.
- **Avisos:** sinalizar cobertura insuficiente ou baixa comparabilidade quando a análise do novo recorte confirmar. Nenhum estado sai do mapa.
- **[v2.2]** Variação de UF baseada em menos de 3 municípios comuns: exibir o valor com o aviso "Baixa comparabilidade: variação baseada em menos de 3 municípios comuns" (D18).
- **[v2]** Identificação das UFs pelo código oficial IBGE (malha de UFs do IBGE).

**Cuidados metodológicos:**
- Usar apenas registros válidos do LPC.
- A média representa os estabelecimentos pesquisados, não todos os postos do estado, e é simples, sem ponderação por volume.
- Ausência de dados não é preço zero.
- Dados de distribuição nunca preenchem preços de revenda.

## Gráficos históricos

**[v2.1]** Duas visualizações mostram a evolução por semestre, separadas: preços no varejo e volume destinado aos postos. A v1 previa uma terceira, a relação entre os dois, retirada nesta versão (ver abaixo).

### Evolução dos preços no varejo
- Gráfico de linhas, uma linha por categoria de combustível, com subcategorias separadas: Diesel S10 e Diesel S500, **[v2]** além de Gasolina comum e Gasolina aditivada.
- Eixo X: semestres. Eixo Y: preço médio de revenda em R$/litro.
- Interações: mostrar ou ocultar categorias; filtrar por combustível, UF e período.
- Tooltip: semestre, categoria, preço médio, variação em relação ao semestre anterior, postos pesquisados e municípios cobertos.
- A linha respeita a disponibilidade real de cada categoria, sem preencher nem interpolar lacunas.

### Evolução do volume destinado aos postos revendedores
- **[v2] Fonte:** ANP — Vendas de combustíveis por segmento (`vendas-combustiveis-segmento-m3.csv`), segmento **Posto Revendedor**.
- **[v2] Categorias:** Gasolina C e Etanol hidratado, cada uma em série própria. **O Diesel B sai deste gráfico:** o "óleo diesel" do arquivo de segmento inclui diesel marítimo e outros não rodoviários, e nenhuma fonte oficial isola o diesel rodoviário vendido a postos com recorte de segmento validado.
- Eixo X: semestres. Eixo Y: volume em milhões de litros.
- Linhas ou barras por categoria, conforme a melhor leitura; filtro por combustível **[v2]** e por UF.
- Tooltip: volume do semestre e variação em relação ao semestre anterior.
- Barras dos semestres parciais destacadas (cor ou hachura diferente) e explicadas no tooltip, para que a soma de 3 ou 4 meses não pareça uma queda.
- Título: "Evolução do volume destinado aos postos revendedores" ou "Evolução do volume comercializado no segmento de revenda". Nunca falar em consumo individual.
- **[v2]** Nota de fonte no gráfico: "Volume vendido a postos revendedores — Gasolina C e Etanol hidratado. Fonte: ANP, vendas de combustíveis por segmento."

### [v2.1] Comparação entre preço e volume — fora desta versão
- **Não há gráfico combinado de preço e volume nesta versão.** Os gráficos de preço e de volume ficam separados.
- **Motivo:** o volume de Gasolina C inclui gasolina comum, aditivada e premium, enquanto o preço do LPC usado como referência é o da gasolina comum. Combinar as duas séries num mesmo gráfico poderia levar a interpretações equivocadas.
- Os dois gráficos podem ficar em sequência, com o mesmo período e os mesmos filtros, mas sem eixo duplo, sem índice comum e sem sobreposição.
- Qualquer comparação entre preço e volume continua sendo observação de mercado. Uma associação entre preço e volume não prova que o preço causou a mudança.
- Reintroduzir um gráfico combinado exige uma nova decisão registrada.

## Regras de cálculo

Preço é média simples dos registros válidos; volume é soma; toda variação de preço compara apenas municípios presentes nos dois períodos.

| Medida | Regra |
|---|---|
| Preço do período | Média simples dos registros válidos do LPC no período, sem ponderação por volume, **[v2] sempre de um único produto** |
| Volume do período | Soma das quantidades vendidas ao segmento Posto Revendedor no período (Gasolina C e Etanol hidratado, cada um separadamente) |
| **[v2]** Conversão de volume | O arquivo de segmento está em m³. Milhões de litros = m³ ÷ 1.000. (No SIMP, complementar, a quantidade está em mil m³; 1 mil m³ = 1 milhão de litros) |
| Variação semestral | Semestre completo contra o semestre completo imediatamente anterior |
| Semestres parciais | 2S2021, 1S2022 e 2S2026 exibem "Variação não comparável" |
| Meses sem registro | Ficam vazios; nunca zero, nunca interpolação |
| **[v2]** Saldos negativos | Mantidos como publicados (venda líquida); nunca zerados nem excluídos; registrados no log de qualidade |
| **[v2]** UF não informada | Nunca atribuída nem redistribuída a uma UF |

**Municípios comuns:** toda variação de preço usa só os municípios presentes nos dois períodos comparados. Isso evita que a entrada ou saída de municípios da pesquisa pareça mudança de preço. A regra vale para variação semestral, entre períodos selecionados, no mapa por UF e em comparações entre estados quando aplicável.
- Em análises estaduais, avaliar também quantos municípios comuns existem dentro de cada UF.
- Não reutilizar o painel fixo de 383 municípios da auditoria de 2016–2025; recalcular a interseção para out/2021–out/2026.

**Documentação obrigatória:** cada indicador terá definição, fonte, período, unidade de medida e fórmula registrados.

## Fontes, tratamento e cobertura

O dashboard usa fontes da ANP com papéis distintos, que nunca se substituem entre si. **[v2]** Volumes de fontes diferentes nunca são somados nem misturados.

| Fonte | Uso | Limitação principal |
|---|---|---|
| LPC (Levantamento de Preços) | Preços de revenda: KPIs, mapa e gráfico de preços | Amostra de postos pesquisados, com cobertura variável |
| **[v2]** Vendas de combustíveis por segmento (ANP) | **Volume principal** destinado aos postos (segmento Posto Revendedor): Gasolina C e Etanol hidratado | Registra vendas das distribuidoras, não o consumo individual; sem separação por tipo (comum, aditivada, premium); o "óleo diesel" mistura usos rodoviários e não rodoviários |
| **[v2]** SIMP (Movimentação de derivados) | **Somente complementar** | Equivalência entre os mercados Bandeirado + Bandeira Branca e o segmento oficial Posto Revendedor **não comprovada** |
| F3 (Preços de distribuição) | Análises complementares, apenas se validado | Média ponderada agregada; ainda não validado para o recorte |

### LPC — tratamentos
- Os arquivos de 2016 a 2025 têm as mesmas 16 colunas, na mesma ordem. Confirmar mês a mês os arquivos disponíveis no recorte.
- `ca-2025-01.zip` contém dados de 2005. Para jan–jun/2025, usar os arquivos mensais correspondentes.
- Evitar duplicidade entre arquivos mensais e semestrais. Em jul/2025, os dois têm contagens idênticas nos seis produtos: consolidar sem duplicar.
- Gasolina aditivada começou a ser coletada em out/2020; confirmar a disponibilidade mês a mês.
- Limpeza: remover duplicidades exatas, normalizar CNPJ sem máscaras e espaços, tratar datas, separadores e codificação, padronizar nomes de combustíveis e descartar preços inválidos conforme regras documentadas.
- **[v2]** Produtos usados: GASOLINA, GASOLINA ADITIVADA, ETANOL, DIESEL (= S500) e DIESEL S10, todos em R$/litro. O GNV (R$/m³) é excluído.
- **[v2.2] Regras de tratamento aprovadas (D20).** Nenhum registro é apagado da base consolidada; cada um traz arquivo e linha de origem e o motivo quando não entra no cálculo.

  | Regra | Tratamento |
  |---|---|
  | T1 | Linhas com os 16 campos vazios não são registros; ficam em log |
  | T2 | Coletas fora de 01/10/2021–31/10/2026 não são carregadas |
  | T3 | GNV não é carregado (D06) |
  | T4 | Cópia idêntica excedente (16 campos iguais): fica fora do cálculo, mantida na base com marcação e em log; a 1ª ocorrência entra |
  | T5 | Preço nulo ou ≤ 0, unidade diferente de R$/litro ou UF sem código IBGE: fora do cálculo |
  | T6 | Mesmo posto, produto e dia com preços diferentes: mantidos, com alerta |
  | T7 | Preço atípico (< 0,5× ou > 2× a mediana de UF, mês e produto): mantido no cálculo, apenas sinalizado; só sai com evidência documental de erro (D19) |

### [v2] Vendas por segmento — tratamentos
- Filtro: `SEGMENTO = POSTO REVENDEDOR`; produtos `GASOLINA C` e `ETANOL HIDRATADO`.
- UFs identificadas pelo nome e convertidas para sigla e código IBGE. Toda linha precisa encontrar a UF correspondente.
- Valores mantidos como publicados; nenhuma imputação.

### SIMP — tratamentos (fonte complementar)
- Separar os mercados destinatários `POSTO DE COMBUSTÍVEIS - BANDEIRA BRANCA` e `POSTO DE COMBUSTÍVEIS - BANDEIRADO`.
- Não misturar automaticamente com TRR ou consumidor final; documentar qualquer inclusão ou exclusão de segmento.
- **[v2]** Qualquer visual com SIMP exibe a nota: "Dados complementares do SIMP (vendas de distribuidoras aos mercados Posto Bandeirado + Bandeira Branca). Não são comparáveis nem somáveis ao volume principal (ANP, vendas por segmento — Posto Revendedor): a equivalência entre os recortes não foi comprovada."
- **[v2]** Se um visual complementar mostrar diesel, entram só os códigos rodoviários S10 e S500, comum e aditivado: 820101034, 820101033, 820101012 e 820101013. Cada visual complementar depende de aprovação própria.
- **[v2]** UF de destino "NI": nunca atribuída a uma UF. Fica fora do mapa e dos rankings. Em totais Brasil aparece numa linha própria, "UF de destino não informada".

### F3 — condições de uso
- É uma média ponderada agregada e não pode ser atribuída a uma distribuidora ou bandeira.
- O preço de distribuição do etanol não inclui ICMS-ST e não pode ser comparado diretamente ao preço da bomba.
- O spread entre distribuição e revenda não é margem de lucro do posto.
- Antes de comparar com o LPC, validar produto, período e geografia e ler os arquivos semanais por município de ago/2020 a dez/2023. Sem validação numa granularidade, o indicador não aparece nela.
- **[v2]** Só produtos rodoviários. Ficam de fora os produtos de geração de energia elétrica e o S1800 não rodoviário.

### Cobertura da pesquisa de preços
A auditoria encontrou menos postos e municípios pesquisados em três períodos do recorte. Esses números são referência de validação; a cobertura real de cada mês será calculada.

| Período | Referência da auditoria |
|---|---|
| out–dez/2022 | Cobertura reduzida |
| jul–dez/2024 | Cerca de 350 municípios em parte do período |
| ago–out/2025 | Entre 293 e 332 municípios |

- Mostrar postos e municípios pesquisados junto às médias e sinalizar os períodos de cobertura reduzida.
- **[v2.2] Regra do alerta (D17):**
  - "Cobertura reduzida" quando os postos **ou** os municípios do mês ficam abaixo de **90% da mediana de referência**.
  - A mediana é calculada separadamente por UF e produto (no Brasil, por produto), sobre os meses com coleta de out/2021–out/2026.
  - Mês sem coleta: "Sem coleta no mês", sem preço.
  - O alerta não exclui registros, não altera médias e não oculta períodos.
- **[v2.3] Exibição (D21):**
  - indicação **discreta** de cobertura reduzida no mapa e nos tooltips;
  - destaque mais visível só nos períodos nacionais críticos (meses com alerta em `cobertura_mensal_brasil.csv`).
- Mudança na composição da amostra não é mudança real de preço; dados válidos não são escondidos por terem cobertura menor.
- AM, MA e MS tiveram problemas de comparabilidade em 2016–2025. Reavaliar todas as UFs só com o novo recorte e manter avisos apenas onde a limitação se confirmar.

## Gráficos, filtros e qualidade dos dados

O tipo de gráfico segue a pergunta que ele responde, os filtros nunca criam comparações incorretas e nenhum número é inventado.

### Escolha dos gráficos
- **Pizza e rosca:** só com até 4 categorias. Com 5 ou mais, usar outro tipo, como barras.
- **Evolução no tempo:** linhas. Combinado de linhas e barras só quando ajudar a mostrar a relação entre indicadores. **[v2.1]** Não se aplica a preço × volume nesta versão (D12).
- **Duas unidades:** eixos claramente identificados ou índices normalizados.
- **Comparação entre categorias:** barras horizontais ou verticais, em ordem lógica.
- Evitar excesso de linhas, cores e legendas difíceis. Nada de visualização só por variedade estética.

### Filtros
- Prioridade: combustível, período, UF e categoria ou subcategoria.
- Os filtros atualizam todos os indicadores e gráficos compatíveis.
- Quando uma fonte não tiver dados para um filtro ou período, mostrar a indisponibilidade em vez de um valor.
- **[v2]** Diesel selecionado no filtro de combustível: o gráfico de volume mostra "Volume de diesel não disponível no indicador principal (a fonte oficial não separa o diesel rodoviário vendido a postos)", em vez de um valor.
- Todas as análises mostram o mesmo intervalo. Período diferente entre gráficos só com justificativa explícita e visível.

### Regras de qualidade
1. Não inventar valores, métricas ou resultados.
2. Não preencher períodos sem registro com zero.
3. Não misturar preços de distribuição e de revenda.
4. Não apresentar médias amostrais como valor de todos os estabelecimentos.
5. Não atribuir preço agregado de distribuição a uma distribuidora individual.
6. Não apresentar o spread entre distribuição e revenda como margem de lucro.
7. Não apresentar volume por distribuidora ou UF como volume vendido por posto.
8. Não comparar períodos sem validar a compatibilidade de fontes e categorias.
9. Exibir avisos quando a cobertura for insuficiente.
10. Documentar a fórmula de cada KPI e indicador.
11. **[v2]** Não misturar produtos diferentes no cálculo de preço médio.
12. **[v2]** Não incluir combustíveis de aviação, marítimos, ferroviários, de geração de energia ou de outros usos não rodoviários em indicadores automotivos.
13. **[v2]** Não somar nem misturar volumes de fontes diferentes (segmento × SIMP).
14. **[v2]** Saldos negativos publicados pela fonte: manter o valor original, registrar no log de qualidade (`data/processed/qualidade/`) e nunca transformar em zero nem excluir. Se um valor exibido ficar negativo, ele aparece com a anotação: **"Saldo líquido negativo registrado na fonte — causa não confirmada."** Não classificar automaticamente como inconsistência.
15. **[v2]** Volume com UF de destino não informada ("NI") nunca é atribuído a um estado.
16. **[v2.2]** Alertas de cobertura, de baixa comparabilidade e de preço atípico só sinalizam. Nunca excluem registros nem alteram médias automaticamente (D17–D19).

## Assistente de IA

O assistente ajuda a interpretar o dashboard usando apenas métricas já preparadas e validadas; ele não gera números novos sem validação.

**Exemplos de perguntas:**
- Qual combustível ficou mais caro nos últimos anos?
- Qual estado tem o maior preço médio de gasolina?
- O volume de gasolina destinado aos postos aumentou ou diminuiu?
- O etanol ganhou participação em relação à gasolina?
- Como o volume se comportou nos períodos de alta dos preços?
- Qual foi a maior variação de preço no período?

**Regras de resposta:**
- Usar o mesmo recorte (out/2021–out/2026) e os filtros ativos, quando aplicável.
- Usar as agregações semestrais para perguntas de evolução; consultar os dados mensais internamente só quando necessário e validado.
- Informar a fonte e o período em cada resposta e explicar os indicadores em linguagem simples.
- Diferenciar fato observado de hipótese, associação de causalidade e volume destinado aos postos de consumo efetivo.
- Explicar as limitações da amostra de preços; não misturar metodologias ou períodos.
- Não inventar valores. Quando os dados não permitirem responder, dizer isso.
- **[v2]** Perguntas sobre o volume de diesel: explicar que ele não está no indicador principal e por quê, sem estimar.
- **[v2]** Saldos negativos: usar a mesma anotação definida nas regras de qualidade, sem atribuir causa.
- **[v2.1]** Perguntas que relacionam preço e volume (por exemplo, "como o volume se comportou nos períodos de alta dos preços?"):
  - descrever cada série separadamente, com sua fonte;
  - avisar que o volume de Gasolina C inclui comum, aditivada e premium, e que o preço do LPC é o da gasolina comum;
  - não calcular indicador combinado, razão nem correlação;
  - não sugerir causalidade.
- Evitar consultas repetidas ou desnecessárias às fontes.

## Identidade visual e experiência

A identidade visual já aprovada se mantém: tema escuro, fundo azul-marinho e aparência profissional, moderna e organizada.

- **Ordem da primeira tela:** KPIs no topo, mapa logo abaixo, gráficos históricos em sequência lógica.
- KPIs com destaque, sem excesso de informação.
- Boa diferenciação entre categorias nos gráficos e tipografia legível.
- Tooltips informativos e filtros acessíveis e intuitivos.
- Layout responsivo.
- Evitar poluição visual, excesso de cartões, cores desnecessárias e elementos decorativos sem valor analítico.

## Próxima etapa: preparação dos dados

Nenhum gráfico definitivo será construído antes de a base de out/2021–out/2026 estar validada; números provisórios ou fictícios não entram.

**Etapas, em ordem:**

| # | Etapa | Situação |
|---|---|---|
| 1 | Confirmar os arquivos necessários para out/2021–out/2026 | Concluído (`docs/relatorio_downloads.md`) |
| 2 | Consolidar o LPC sem duplicidades e com os arquivos corretos | Concluído: aprovado em 03/12/2026 (D20; `docs/tratamento_lpc_precos.md`) |
| 3 | **[v2]** Consolidar o volume (segmento Posto Revendedor) | Concluído: tabela final aprovada em 03/12/2026 (`data/processed/volume_revenda_*.csv`) |
| 4 | Padronizar as categorias de combustíveis entre as fontes | Classificação feita (`classificacao_produtos_uso.csv`) |
| 5 | Validar as unidades de medida | Feito para volume e LPC |
| 6 | Medir a cobertura mensal por combustível e UF | Concluído (`cobertura_mensal_*.csv`; D17) |
| 7 | Calcular as comparações com municípios comuns | Concluído para a variação semestral (D18). Variação entre períodos escolhidos pelo usuário: calculada no dashboard a partir de `preco_mensal_municipio` com a mesma regra |
| 8 | Avaliar se o F3 permite análises complementares no mesmo período | Pendente |
| 9 | Preparar as agregações mensais e semestrais para KPIs, gráficos e assistente, sem descartar os dados mensais | Concluído (volume e preço). Fechamento em `docs/fechamento_etl.md` |

**Entregáveis ao fim da etapa:** arquivos usados, período disponível por fonte, registros antes e depois dos tratamentos, problemas e correções, métricas validadas, indicadores que não podem ser calculados e pendências de acesso ou arquivos.

**[v2] Indicadores que não podem ser calculados com as fontes atuais:**
- Volume de diesel rodoviário vendido a postos.
- Volume por tipo de gasolina ou de etanol (comum, aditivado, premium).
- Volume ferroviário.

**[v2] Pendência de acesso:** resolvida. Os arquivos da ANP estão em `data/raw/`. O PDF de metadados do SIMP `liquidos.zip` continua indisponível no site da ANP (erro 404).

---

## Controle de alterações

| Versão | Data | Alteração | Decisão |
|---|---|---|---|
| 1 | 03/12/2026 | Versão inicial (PDF) | — |
| 2 | 03/12/2026 | Volume principal: arquivo de vendas por segmento (Posto Revendedor), não mais SIMP | D01 |
| 2 | 03/12/2026 | Volume principal só com Gasolina C e Etanol hidratado; diesel fora do volume | D02, D03 |
| 2 | 03/12/2026 | Diesel S500 e S10 mantidos e separados no preço (LPC) | D04 |
| 2 | 03/12/2026 | SIMP só complementar, nunca misturado, com nota de comparabilidade obrigatória | D05 |
| 2 | 03/12/2026 | GNV fora desta versão | D06 |
| 2 | 03/12/2026 | Exclusão de usos não rodoviários; não misturar produtos no preço médio | D07, D08 |
| 2 | 03/12/2026 | Regra da UF "NI" | D09 |
| 2 | 03/12/2026 | Regra dos saldos negativos (anotação "Saldo líquido negativo registrado na fonte — causa não confirmada.") | D10 |
| 2 | 03/12/2026 | Unidade de volume: m³ armazenado, milhões de litros exibidos; granularidade mensal × UF | D11 |
| 2 | 03/12/2026 | Tabela final de volume aprovada (validações V01–V30) | D16 |
| 2.1 | 03/12/2026 | Gráfico combinado preço × volume retirado; preço e volume em gráficos separados. A v2 previa o combinado só para Gasolina e Etanol, e essa proposta foi **rejeitada** | D12 |
| 2.1 | 03/12/2026 | KPIs de preço exigem um combustível selecionado (sem "todos"). Estava proposto na v2 e foi aprovado | D13 |
| 2.1 | 03/12/2026 | Filtro por UF no gráfico de volume. Estava proposto na v2 e foi aprovado | D14 |
| 2.1 | 03/12/2026 | Diesel selecionado: o gráfico de volume mostra mensagem de indisponibilidade. Estava proposto na v2 e foi aprovado | D15 |
| 2.2 | 03/12/2026 | Alerta de cobertura reduzida: 90% da mediana por UF e produto, só sinalização | D17 |
| 2.2 | 03/12/2026 | Aviso de baixa comparabilidade (< 3 municípios comuns), variação mantida | D18 |
| 2.2 | 03/12/2026 | Preço atípico mantido no cálculo e apenas sinalizado | D19 |
| 2.2 | 03/12/2026 | Tratamento do LPC (T1–T7) e tabelas de preço aprovados; etapa de preparação dos dados concluída | D20 |
| 2.3 | 03/12/2026 | Exibição dos alertas de cobertura: discreta no mapa e nos tooltips; destaque só nos períodos nacionais críticos | D21 |
| 2.3 | 03/12/2026 | ETL aprovado; início da construção visual | D22 |
