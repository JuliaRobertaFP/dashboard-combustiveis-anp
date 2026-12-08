# Dashboard V2 — artifact comum com assistente de IA integrado

**Situação (04/12/2026):** publicado e validado nos dados, nos cálculos, nos filtros e no contexto entregue à IA. Ainda falta o teste da IA ao vivo, que depende do usuário: login no Claude e permissão de uso.
**Decisão:** D27, revisão formal da D26 em `docs/decisoes_metodologicas.md`.

## Identificação

| | V1 (preservada) | V2 (nova) |
|---|---|---|
| Artifact | "Mercado Brasileiro de Combustíveis (ANP)" | "Mercado Brasileiro de Combustíveis (ANP) — V2 com assistente de IA" |
| Link | https://claude.ai/artifact/M3Vruf31N4mjRMTTD2q4MT | https://claude.ai/artifact/WTsowxNnCzrYB7G72UA3o6 |
| Slug | `a2500bf0-c701-485d-b8eb-84b7b89d939e` | `ee99abed-4804-40bf-ad13-6f3631808771` |
| Tipo | Data (dashboard) | Artifact comum, com o recurso `sample` declarado |
| Versão no Claude | `1796388525-9410`, sem alteração | `1796402976-4b86` (V2.15, escala de preço invertida; versões anteriores no histórico) |
| Arquivos locais | `dashboard/index.html`, sem alteração | `dashboard_v2/` |
| Acesso | Privado | Público, por link (desde 04/12/2026) |

## Como a V2 é montada

- **Script:** `scripts/19_montar_dashboard_v2.ps1` só lê a cópia da V1 e gera `dashboard_v2/index.html`.
- **Reaproveitado da V1, sem alteração:**
  - estilos e marcação;
  - leitor dos CSVs;
  - cálculos `kpi`, `ufs`, `extremos` e `criticos`;
  - desenho dos KPIs, do mapa, do ranking e dos dois gráficos;
  - ligação dos filtros.
- **Trocas de conteúdo (até a V2.13):**
  - o parágrafo "Analisar com IA" do cabeçalho passa a falar do assistente integrado (texto em `src/guia.html`);
  - entra um selo "Versão 2";
  - entra uma linha no rodapé (`src/rodape.html`).
- **Desde a V2.14:** a marcação vem de `src/painel.html`, uma grade de dashboard com os mesmos ids e pontos de desenho da V1. Os estilos da V2 sobrepõem os da V1, e `guia.html` e `rodape.html` deixaram de ser usados. Detalhes na seção V2.14.
- **`dash_v2.js` (camada de compatibilidade):**
  - oferece as funções que o tipo Data dava à V1 (`dash.loader`, `calc`, `data`, `onData`, `draw`, `params`, `setParams`, `resetParams`);
  - busca os 7 arquivos só por GET;
  - calcula o SHA-256 dos bytes recebidos;
  - congela as linhas com `Object.freeze`, de modo que nenhum cálculo consegue alterá-las;
  - expõe `ANP_V2.calcularCom(filtros)`, que roda os mesmos cálculos com outros filtros sem mudar a tela.
- **`assistente.js` (caixa de conversa):** usa `sample` e envia a cada pergunta:
  - as regras de análise, iguais às de "Sobre os dados";
  - os filtros ativos;
  - os KPIs, os extremos e o ranking das 27 UFs, tirados dos mesmos cálculos da tela;
  - os meses com cobertura nacional reduzida;
  - as séries semestrais de preço (5 combustíveis) e de volume do recorte;
  - o texto do bloco em foco, quando a pergunta parte do botão "Perguntar à IA".
- **Ferramentas que a IA pode chamar** (só leitura, com validação de combustível, UF e semestre):
  - `consultar_recorte`: outro combustível, UF ou período, pelos mesmos cálculos;
  - `cobertura_mensal`: meses de cobertura não normal no Brasil ou numa UF.
- **Arquivos publicados:** `index.html`, `dash_v2.js`, `assistente.js`, `layout_v2.js` (desde a V2.14) e `data/` com as 7 tabelas, publicadas direto dos arquivos aprovados.

## Validação (04/12/2026)

### Integridade dos dados
- **Tabelas aprovadas:** os SHA-256 das 7 tabelas são iguais antes e depois do trabalho, e as datas de modificação não mudaram.
- **Cópia da V1:** o SHA-256 de `dashboard/index.html` também não mudou.
- **Bytes lidos pela V2:** os 7 hashes calculados na página, sobre os bytes recebidos, são iguais aos dos arquivos aprovados.
- **Sem escrita:**
  - o código só faz GET;
  - a V2 não declara o recurso de banco de dados;
  - uma tentativa de alterar uma linha carregada não teve efeito, porque os dados estão congelados.
- **V1 no Claude:** continua na mesma versão, `1796388525-9410`.

### KPIs, extremos, ranking e cobertura: V2 × cálculo direto nas tabelas
- **Método:**
  - valores esperados calculados com DuckDB, só leitura, em `scripts/20_validar_dashboard_v2.sql`;
  - V2 testada mudando os filtros pela própria tela (eventos de mudança nos seletores).
- **Resultado:** os 8 cenários batem em todos os campos:
  - preço médio com 4 casas e registros;
  - semestres comparados, variação e municípios comuns;
  - semestre, postos e municípios da amostra;
  - UFs de maior e de menor preço;
  - posição das 27 UFs, com os empates;
  - número de UFs com contorno de cobertura;
  - meses com cobertura nacional reduzida.

| Cenário | Filtros | Preço médio | Variação | Maior / menor UF | Contorno / meses críticos |
|---|---|---|---|---|---|
| S1 | Gasolina comum · Brasil · 2S2021–2S2026 | R$ 6,12 | +5,9% (1S2026 × 2S2025, 412) | AC 7,04 / AP 5,76 | 3 / 13 |
| S2 | Etanol · Brasil · completo | R$ 4,43 | +6,2% (410) | AP 5,43 / SP 4,03 | 2 / 13 |
| S3 | Gasolina comum · BA · completo | R$ 6,42 | +11,3% (27) · BA 5º | AC / AP | 3 / 13 |
| S3b | Gasolina comum · SP · completo | R$ 5,94 | +6,0% (99) · SP 26º | AC / AP | 3 / 13 |
| S4 | Diesel S500 · Brasil · 2S2023–1S2025 | R$ 5,98 | +3,7% (1S2025 × 2S2024, 342) | AC 7,35 / SE 5,68 | 3 / 7 |
| S5 | Gasolina aditivada · RJ · 2S2026 | R$ 6,85 | Variação não comparável · RJ 16º | RR 7,62 / RS 6,51 | 11 / 0 |
| S6 | Diesel S10 · Brasil · 1S2022 | R$ 6,50 | Variação não comparável | AC 7,24 / ES 6,23 | 1 / 0 |
| S7 | Etanol · SP · 2S2022–1S2026 | R$ 3,86 | +4,9% (99) · SP 26º | AP 5,33 / MT 3,82 | 2 / 13 |

**Comparação com a V1:** o S1 é o cenário conferido na V1 em 03/12/2026, e os valores são iguais (R$ 6,12, +5,9%, AC/AP, empates MT/RJ 13º, PI/SC 18º e MG/RS 23º, 13 meses). O código de cálculo da V2 é o mesmo texto da V1, copiado pelo script de montagem.

### Filtros e interações
- **Combustível, período (De/Até) e UF:** cada seletor atualiza todos os blocos:
  - KPIs, linha da amostra e faixa nacional;
  - mapa, ranking e os dois gráficos;
  - legendas e o contexto do assistente.
- **Avisos condicionais:**
  - o aviso de diesel no volume aparece só com Diesel S10 ou S500;
  - a faixa nacional some quando o período não tem meses críticos (S5 e S6).
- **Clique no mapa:** seleciona a UF (Bahia: chip "Bahia" e "BA está em 5º de 27"). O segundo clique volta para o Brasil.
- **Clique no ranking:** seleciona a UF (São Paulo: R$ 5,94).
- **Botões:** "Voltar para Brasil" e "Restaurar filtros" funcionam. "Restaurar filtros" também volta a marcar os 5 combustíveis no gráfico de preços.
- **Variação não comparável:**
  - período só com um semestre parcial (S5): "A seleção não tem dois semestres completos e consecutivos.";
  - período só com um semestre completo (S6): "O semestre anterior não está na seleção ou não é completo.".

### Dados entregues à IA para as 4 perguntas do roteiro (`docs/roteiro_video_assistente.md`)
Os dados batem com os resultados esperados do roteiro:

| Pergunta | O que o assistente recebe |
|---|---|
| 1. Variação | 1S2026 × 2S2025, +5,8752%, 412 municípios comuns, R$ 6,5633 × R$ 6,1991; preço do período R$ 6,1228 com 1.154.891 registros; 2S2021 e 2S2026 marcados como parciais |
| 2. Etanol | Série 2S2021–2S2026, de 5,35 a 4,32, com as variações −20,8 / −2,6 / −4,4 / −0,3 / +9,0 / +5,3 / −0,9 / +6,2 e as não comparáveis; os 13 meses de cobertura reduzida |
| 3. SP × BA | BA 5º (R$ 6,42; +11,30%; 27 municípios comuns) e SP 26º (R$ 5,94; +6,03%; 99); AC 1º e AP 27º, com aviso de baixa comparabilidade |
| 4. Volume de etanol | 1S2025 10.427,5; 2S2025 10.458,7; 1S2026 10.236,4 (−2,13%); 2S2026 8.055,7, parcial e não comparável |

- **Ferramentas:**
  - `consultar_recorte` (Etanol · BA) devolve os mesmos cálculos sem mudar os filtros da tela;
  - `cobertura_mensal` (Diesel S500 · Brasil) lista os 16 meses com cobertura reduzida;
  - um combustível inválido ("GNV") é recusado com mensagem.
- **Tamanhos:** o contexto do recorte padrão tem 27,7 mil caracteres e a maior resposta de ferramenta 27,7 mil. Os limites são 256 KB por pergunta e 32 KB por ferramenta.
- **Sem conta Claude (teste local):** a caixa fica desabilitada e informa que é preciso abrir o painel no Claude conectado a uma conta. Os filtros, o mapa e os gráficos continuam funcionando.

### Teste ao vivo da IA (pendente, feito pelo usuário)
- **Como fazer:** abrir o link da V2 no Claude, permitir o uso da IA na primeira pergunta e fazer as 4 perguntas do roteiro, com os mesmos filtros.
- **Conferência:** as respostas são comparadas com os resultados esperados do roteiro.
- **Situação:** ainda não feito.
  - O navegador do Claude Code não está conectado a uma conta.
  - A permissão de uso da conta é sempre de quem pergunta.

## Diferenças entre as versões

| Aspecto | V1 (Data) | V2 (artifact comum) |
|---|---|---|
| Dados, cálculos, gráficos, filtros, avisos | Referência | Iguais (mesmo código, mesmas 7 tabelas) |
| Assistente de IA | Painel nativo do Claude ao lado. Recebe o bloco clicado e os nomes dos filtros alterados. | Caixa de conversa dentro do dashboard, com os filtros ativos e os dados do recorte, além do botão "Perguntar à IA" em cada bloco |
| Custo da IA | Conta Claude de quem pergunta | Conta Claude de quem pergunta |
| Painel "Fontes" (origem de cada número) | Sim | Não |
| Verificação automática da página (marcas × dados) | Sim | Não. Substituída pela validação documentada acima. |
| Regras da IA | Orientação em "Sobre os dados" | Mesmas regras enviadas em toda pergunta. As ferramentas validam os parâmetros, e nenhuma função cruza preço com volume. |
| Fontes do texto | Fontes do Claude, vindas do tipo Data | Fontes do sistema (Georgia nos números grandes) |
| Montagem | Documentos no banco do artifact | Arquivos publicados (`index.html`, 2 scripts e 7 tabelas) |

## Limitações da V2

- **Conta Claude obrigatória:** a IA exige login numa conta Claude, e as perguntas usam o limite dessa conta. Sem conta, o dashboard funciona, mas a caixa fica desabilitada. Não há alternativa gratuita de IA para quem não tem conta.
- **Permissão:** na primeira pergunta, o Claude pede permissão ao visitante. Se ele recusar, a IA fica indisponível naquela visualização.
- **As regras orientam, mas não travam:** a redação das respostas é do Claude, que pode errar ou variar a forma. Os números vêm do contexto, mas a conferência das respostas continua necessária.
- **Tempo de resposta:** quando a IA consulta uma ferramenta, a resposta pode levar de 30 a 90 segundos.
- **Fontes e verificação automática:** a V2 não tem o painel Fontes nem a verificação automática do tipo Data. A rastreabilidade fica na documentação e nos scripts 19 e 20.
- **Fora do Claude:** uma cópia baixada ou hospedada fora do Claude mostra o painel, mas a IA não funciona.
- **Compartilhamento:** quem compartilha é o usuário, pelo menu do artifact. O link público ainda não foi testado com visitantes de fora da organização.

## V2.1 — assistente como analista de BI (04/12/2026)

**Motivo:** no teste do usuário, as respostas se concentravam em ressalvas metodológicas e traziam poucos achados analíticos.
**Versão publicada:** `1796396312-d255`.
**Versão anterior preservada:** no histórico do artifact (`1796395362-f4d3`) e em `dashboard_v2/versoes/`.
**Sem mudança:** ETL, as 7 tabelas, os cálculos e gráficos da página, e D01–D27.

### Instruções
- **Ordem da resposta:**
  1. resposta direta;
  2. 2 a 4 achados quantificados;
  3. o que significam para o mercado;
  4. hipóteses marcadas com "Hipótese:";
  5. no máximo 1 ou 2 ressalvas curtas, sem repetir as já feitas na conversa.
- **Análises alternativas obrigatórias quando a comparação direta não serve:**
  - semestre parcial: média dos meses disponíveis no preço, média mensal no volume;
  - cobertura reduzida: UFs com cobertura normal;
  - preço e volume: análise de cada série separadamente;
  - municípios: análise por UF e por região.
- **Regras mantidas:** só números do painel; sem completar valores ausentes; sem relação nem correlação entre preço e volume; causas externas só como hipótese; NI e saldos negativos como antes.
- **Previsões:** só a projeção calculada pelas funções. Sem base estatística, o assistente diz isso e oferece a tendência descritiva.

### Funções de análise (só leitura, sobre as tabelas aprovadas)

| Função | O que entrega |
|---|---|
| `analisar_serie` | Série de preço ou de volume, com:<br>- diferença sobre o semestre anterior e variação oficial;<br>- maior e menor valor, maiores alta e queda, variação acumulada, tendência recente;<br>- leitura do semestre parcial: média dos meses disponíveis no preço, média mensal no volume;<br>- regressão linear sobre os semestres completos, com projeção e intervalo de 95% só quando há pelo menos 6 semestres e R² ≥ 0,6. |
| `comparar_combustiveis` | Relação etanol/gasolina (%), diferenças aditivada − comum, S10 − S500 e S10 − gasolina, com os semestres extremos, os semestres com etanol até 70% da gasolina e a variação acumulada de cada combustível |
| `comparar_ufs` | Dispersão entre as UFs (amplitude, desvio padrão, convergência entre o primeiro e o último semestre completo), preço por região, maiores altas e quedas, detalhe por UF |
| `cobertura_ufs` | Num semestre, as UFs com cobertura normal e as afetadas, com o preço médio de cada grupo |
| `consultar_recorte`, `cobertura_mensal` | Iguais aos da V2.0 |

- **Contexto enviado em toda pergunta:** já inclui `analise_preco`, `analise_volume`, `comparacao_combustiveis` e `panorama_ufs` do recorte ativo. Isso reduz as chamadas de ferramenta e o tempo de resposta.
- **Tamanhos:** o contexto tem 41 mil caracteres, dentro do limite de 256 KB. As ferramentas devolvem de 2 a 6 mil caracteres, dentro do limite de 32 KB.

### Conferência (DuckDB, `scripts/20_validar_dashboard_v2.sql`, só leitura)
- **Relação etanol/gasolina (Brasil):**
  - mínimo de 67,6% em 1S2024 e máximo de 78,7% em 2S2022;
  - etanol até 70% da gasolina em 2S2023, 1S2024, 2S2024 e 2S2026.
- **Média mensal do volume de etanol:**
  - 1.706,1 milhões de litros/mês em 1S2026 e 2.013,9 em 2S2026 (4 meses), +18,0%;
  - regressão sobre os 9 semestres completos: inclinação de 79,2 por semestre, R² 0,69;
  - projeção para 2S2026 de 1.941,8 milhões de litros/mês (intervalo de 1.483,6 a 2.399,9), compatível com o observado parcial.
- **Preço da gasolina comum (Brasil):** R² 0,06, então não há projeção. O assistente oferece a tendência descritiva.
- **Preço por região (gasolina comum):** Norte R$ 6,46; Nordeste 6,26; Centro-Oeste 6,15; Sul 6,12; Sudeste 6,01.
- **Integridade:** a tela não muda quando as funções rodam, e os dados continuam congelados.

### Limites que continuam
- **Municípios:** a análise por município não é possível com as 7 tabelas. A tabela aprovada `preco_semestral_municipio` existe no projeto, mas não faz parte do painel; incluí-la exige decisão do usuário.
- **Preço mensal:** não está nas 7 tabelas (`preco_mensal_uf` fica fora do painel). Num semestre parcial, a análise de preço usa a média dos meses disponíveis, sem o detalhe mês a mês.
- **Teste ao vivo:** o comportamento das respostas no Claude precisa ser testado pelo usuário.

## V2.2 — respostas executivas (04/12/2026)

**Motivo:** no teste do usuário, a resposta da V2.1 trouxe bons achados, mas ficou longa e pouco objetiva.
**Versão publicada:** `1796397379-64a1`.
**Versão anterior preservada:** no histórico do artifact (`1796396312-d255`) e em `dashboard_v2/versoes/assistente_v2.1.js`.

**Mudança:** só nas instruções de comunicação (blocos "COMO RESPONDER" e "FORMATO" de `assistente.js`). As regras de dados, os cálculos, as funções de consulta e as tabelas ficaram iguais; a comparação linha a linha com a V2.1 confirmou que o resto do arquivo não mudou.

**Novas regras de comunicação:**
- **Estrutura:**
  - conclusão direta em até 2 frases;
  - no máximo 3 ou 4 achados, do mais para o menos importante;
  - um parágrafo curto sobre o significado para o mercado.
- **Números:** só quando ajudam a interpretar. A resposta destaca extremos, pontos de virada e tendência, sem listar todos os períodos e percentuais.
- **Hipótese:** no máximo 1, e só quando for pertinente.
- **Ressalva:** 1 frase, só quando muda a leitura da resposta.
- **Foco:** sem análises paralelas não pedidas. No máximo, uma oferta de 1 frase no fim.
- **Repetição:** nenhuma informação repetida na mesma resposta.
- **Tamanho:** em geral de 80 a 160 palavras, salvo pedido de detalhe.

## V2.3 — padrão fixo de resposta (04/12/2026)

**Padrão definido pelo usuário:** conclusão + dois achados relevantes + ressalva somente quando necessária.

- **Conclusão:** até 2 frases. Já incorpora o significado do resultado e informa combustível, local e período.
- **Achados:** exatamente 2, os mais relevantes para a pergunta.
- **Ressalva:** 1 frase ("Ressalva:"), só quando muda a leitura daquela resposta.
- **Hipótese:** só quando o visitante pergunta por causas, no lugar da ressalva.
- **Sem acréscimos:** sem parágrafo separado de significado e sem oferta de análises paralelas.
- **Tamanho:** em geral de 50 a 110 palavras. O padrão só é ampliado quando o visitante pede detalhes.

**Sem mudança:** regras de dados, cálculos, funções de consulta e tabelas. A comparação linha a linha com a V2.2 confirmou.
**Versão anterior preservada:** `dashboard_v2/versoes/assistente_v2.2.js` e o histórico do artifact.

## V2.4 — modelo executivo e períodos por extenso (04/12/2026)

**Base:** resposta-modelo enviada pelo usuário sobre a evolução do preço do etanol.

- **Formato:** título, conclusão de 1 ou 2 frases, "Principais achados" (2 a 4 itens curtos com o número essencial) e "Insight:" de 1 ou 2 frases. Conclusão e Insight são os dois únicos parágrafos.
- **Objetividade:** a resposta prioriza a interpretação. R², nomes de métodos, variações intermediárias e explicações técnicas só aparecem se forem essenciais ou se o visitante pedir. Projeções são apresentadas como estimativa com faixa provável.
- **Ressalva:** só quando necessária, em poucas palavras, dentro de um achado ou do Insight.
- **Hipótese:** só quando o visitante pergunta por causas, dentro do Insight.
- **Períodos por extenso** ("primeiro semestre de 2022"), garantidos de duas formas:
  - a regra está nas instruções da IA;
  - a exibição converte qualquer abreviação restante ("1S2022", "2S2021–2S2026") no texto da resposta e no rodapé, inclusive intervalos ("entre o… e o…", "do… ao…").
- **Correção no modelo:** a recuperação até o primeiro semestre de 2026 é de 20,6% sobre o piso (4,7096 / 3,9049). O modelo enviado dizia 20,8%, valor que é a queda do segundo semestre de 2022.
- **Sem mudança:** cálculos, funções de consulta, regras de dados e tabelas. A comparação com a V2.3 confirmou. A conversão de períodos altera só o texto exibido.
- **Versão anterior preservada:** `dashboard_v2/versoes/assistente_v2.3.js` e o histórico do artifact.

## V2.5 — dois achados (04/12/2026)

**Teste do usuário com a V2.4:** pergunta sobre a evolução do preço do etanol.
- **Formato:** aprovado.
- **Números:** todos conferidos com as tabelas e corretos:
  - R$ 5,32 e R$ 3,90, com 36,2% de amplitude;
  - −20,8% no segundo semestre de 2022 e +9,0% no segundo semestre de 2024;
  - −0,9% e +6,2% nos dois últimos semestres;
  - −11,4% entre o primeiro semestre de 2022 e o primeiro de 2026;
  - R$ 4,32 no segundo semestre de 2026, −8,3% sobre o último semestre completo.

**Ajuste pedido:** "Principais achados" com exatamente 2 itens em todas as respostas. O modelo dentro das instruções também passou a ter 2 achados, e o tamanho típico ficou entre 50 e 100 palavras.

**Sem mudança:** cálculos, funções de consulta, regras de dados e tabelas. Só 4 linhas de instrução mudaram.
**Versão anterior preservada:** `dashboard_v2/versoes/assistente_v2.4.js` e o histórico do artifact.

## V2.6 — análise corrida e insight com previsão (04/12/2026)

**Ajustes pedidos:**
1. Sai a seção "Principais achados". A resposta passa a ter três partes: título, um parágrafo de análise em texto corrido e um parágrafo "Insight:". Nenhum número se repete entre as partes.
2. O Insight passa a olhar para frente e sempre tenta estimar o comportamento do indicador:
   - **Com base suficiente** (`projecao.disponivel`: pelo menos 6 semestres completos e R² ≥ 0,6): dá o valor estimado e a faixa de 95%, como estimativa estatística simples.
   - **Com base limitada ou tendência linear pouco confiável:** dá uma estimativa direcional ou de cenário ("se o ritmo recente se mantiver…") e diz explicitamente que é uma indicação preliminar, não uma previsão estatística. Ela se apoia na tendência recente, nas últimas variações, nos meses parciais, nos extremos e na amplitude. Os valores de cenário vêm do contexto ou de contas simples sobre ele, com a base informada.
   - **Sempre:** uma frase sobre o grau de confiança e o motivo. Nenhum valor inventado; hipóteses não são apresentadas como fatos; causas externas não servem de base. Volume é estimado pela média mensal.

**Tamanho típico:** 60 a 120 palavras, sem listas.

**Sem mudança:**
- Cálculos, funções de consulta (inclusive a regra de projeção), regras de dados a–i e tabelas.
- Os períodos continuam por extenso.

Só as linhas de instrução de comunicação mudaram (conferido com Compare-Object).

**Versão anterior preservada:** `dashboard_v2/versoes/assistente_v2.5.js` e o histórico do artifact.

## V2.7 — análise em até 3 linhas (04/12/2026)

**Ajuste pedido:** o Insight da V2.6 foi aprovado, mas o parágrafo de análise ficou longo.

**Nova regra para a análise:**
- No máximo 3 linhas: 1 ou 2 frases, cerca de 40 palavras.
- Resume a trajetória do indicador: o movimento principal, o ponto de menor ou maior valor e a situação mais recente.
- Usa só os números indispensáveis, em geral 2 ou 3.
- Não lista variações semestrais nem descreve cada movimento da série.

**Modelo:** a análise do modelo foi encurtada. O Insight do modelo continua igual.

**Tamanho típico:** 60 a 100 palavras.

**Sem mudança:**
- As regras do Insight e da previsão.
- Cálculos, funções de consulta, regras de dados e tabelas.

Só 3 linhas de instrução mudaram.

**Versão anterior preservada:** `dashboard_v2/versoes/assistente_v2.6.js` e o histórico do artifact.

## V2.8 — análise de uma frase, até 30 palavras (04/12/2026)

**Problema no teste da V2.7:** o parágrafo de análise ocupou 8 linhas no painel.

**Causa:**
- O modelo não vê a tela, então um limite em "linhas" não é algo que ele consiga medir.
- A calibragem também estava errada. O texto das mensagens ocupa cerca de 344 px de largura em fonte de 13,5 px, o que dá uns 50 caracteres por linha. Os "cerca de 40 palavras" da V2.7 já davam 5 a 6 linhas.

**Correção:**
- A análise passa a ser uma única frase de no máximo 30 palavras (cerca de 150 caracteres), apresentada como limite rígido.
- O modelo deve contar as palavras e cortar o que passar do limite, levando a interpretação para o Insight.
- A frase do modelo tem 154 caracteres e 31 palavras.

**Tamanho típico:** 50 a 90 palavras.

**Sem mudança:**
- As regras do Insight e da previsão.
- Cálculos, funções de consulta, regras de dados e tabelas.

Só 3 linhas de instrução mudaram.

**Versão anterior preservada:** `dashboard_v2/versoes/assistente_v2.7.js` e o histórico do artifact.

## V2.9 — resumo histórico e Insight sem repetição (04/12/2026)

**Estrutura pedida:**
1. Título.
2. Primeiro parágrafo com o resumo histórico, em até 3 linhas.
3. "Insight:" com o cenário atual e a perspectiva futura.
4. Filtros considerados.

**Primeiro parágrafo:**
- No máximo 3 frases curtas e 45 palavras.
- O limite segue o exemplo do usuário, que tem 44 palavras e 240 caracteres e substitui o limite de 30 palavras da V2.8.
- Só os valores mais relevantes, sem listar variações semestrais e sem métricas secundárias.

**Insight:**
- Responde ao que os dados indicam agora e ao que pode acontecer nos próximos períodos.
- Não repete números, extremos nem variações do primeiro parágrafo; pode se referir a eles com palavras.
- Com confiança baixa, dá uma estimativa direcional, de cenário ou uma faixa estimada.
- Termina com uma única frase de confiança; a mesma ressalva não aparece duas vezes.

**Filtros considerados:** a linha já é gerada pelo código no rodapé de cada resposta (`rodape` em `assistente.js`). As instruções mandam o modelo não escrevê-la, para não duplicar.

**Modelo nas instruções:** o exemplo do usuário, usado como referência de estrutura e não como texto fixo. Os números foram conferidos nas tabelas:
- R$ 5,32 no primeiro semestre de 2022;
- R$ 3,90 no primeiro semestre de 2024;
- R$ 4,71 no primeiro semestre de 2026;
- R$ 4,32 no segundo semestre de 2026.

**Sem mudança:**
- Cálculos, funções de consulta e tabelas.
- As regras de dados a–i, conferidas linha a linha com a V2.8.
- A regra de projeção.

**Versão anterior preservada:** `dashboard_v2/versoes/assistente_v2.8.js` e o histórico do artifact.

## V2.10 — volta do limite de 30 palavras (04/12/2026)

**Pedido do usuário:** voltar ao limite da V2.8 para o primeiro parágrafo.

**Primeiro parágrafo:**
- No máximo 30 palavras (cerca de 150 caracteres, ou 3 linhas no painel), de preferência numa única frase.
- É um limite rígido: o modelo deve contar as palavras e cortar o que passar.
- O exemplo nas instruções tem 30 palavras e 148 caracteres.

**Mantido da V2.9:**
- A estrutura (título, resumo histórico, Insight, linha de filtros acrescentada pelo painel).
- As regras do Insight: cenário atual, perspectiva futura, nenhum número repetido e uma única frase de confiança.

**Tamanho típico:** 50 a 90 palavras.

**Sem mudança:** cálculos, consultas, tabelas e regras de dados.

Só 3 linhas de instrução mudaram.

**Versão anterior preservada:** `dashboard_v2/versoes/assistente_v2.9.js` e o histórico do artifact.

## V2.11 — Insight de até 45 palavras (04/12/2026)

**Teste do usuário com a V2.10:** o limite de 30 palavras no primeiro parágrafo funcionou.

**Pedido:** aplicar o mesmo tipo de limite ao Insight, com no máximo 45 palavras.

**Insight:**
- No máximo 45 palavras (cerca de 250 caracteres), em 2 frases, sem contar o rótulo.
- É um limite rígido: o modelo conta as palavras e corta o que passar, mantendo a estimativa e a frase de confiança.
- O Insight do exemplo tem 40 palavras e continua igual.

**Tamanho total:** cerca de 80 palavras no máximo.

**Sem mudança:** cálculos, consultas, tabelas e regras de dados.

Só 2 linhas de instrução mudaram.

**Versão anterior preservada:** `dashboard_v2/versoes/assistente_v2.10.js` e o histórico do artifact.

## V2.12 — previsão responsável e respostas executivas (04/12/2026)

**Teste do usuário (perguntas 2 a 5):** houve evolução positiva. O usuário pediu cinco refinamentos.

1. **Dois tipos de previsão, sempre nomeados e nunca misturados.**
   - **"Projeção estatística":** só quando `projecao.disponivel` é verdadeiro. Traz o valor, a faixa de 95% e uma interpretação breve do R² em palavras simples, que já serve como frase de confiança.
   - **"Estimativa direcional":** usada nos demais casos. Traz uma direção ou um cenário condicional, sem intervalo de confiança e sem ser chamada de projeção.
   - Sem evidência, o assistente não afirma que algo "vai" persistir e usa linguagem condicional.
2. **Perguntas regionais.**
   - Priorizam a comparação observada.
   - Só projetam persistência ou mudança quando a mesma ordem ou a mesma direção da diferença se repete na maior parte dos semestres completos.
   - Sem esse histórico, a resposta diz em poucas palavras que não há base para projetar.
3. **Projeção com R².** A interpretação breve do R² entra na resposta (antes, só quando pedida), mas sem explicar o método nem listar limitações.
4. **Método e limitações** ficam fora da resposta principal, salvo quando necessários ou pedidos.
5. **Concisão.** A estrutura e os limites de 30 e 45 palavras ficam mantidos, e o Insight acrescenta interpretação em vez de resumir de novo.

**Sem mudança:**
- Cálculos, consultas, tabelas e a regra de projeção (6 ou mais semestres e R² ≥ 0,6).
- As regras de dados a–i e todo o código depois das instruções, conferidos linha a linha.

**Versão anterior preservada:** `dashboard_v2/versoes/assistente_v2.11.js` e o histórico do artifact.

## V2.13 — estrutura fixa, sem linha de filtros e contexto isolado (04/12/2026)

Último refinamento pedido pelo usuário, reunindo os ajustes dos testes.

### Instruções (REGRAS)
- **Estrutura fixa:** título, resumo histórico de até 30 palavras e Insight de até 45. Não há linha de filtros nem rodapé.
- **Resumo:** não antecipa o que vai para o Insight e não lista variações, semestres ou métricas.
- **Insight:**
  - É obrigatório, inclusive quando há projeção estatística. Nesse caso, compara o observado com o estimado e indica a confiança.
  - Acrescenta interpretação e não repete números.
- **Estimativa direcional:**
  - Traz só uma direção ou um cenário condicional, sem criar valores nem faixas. Pode usar como referência um valor já existente nos dados, como a média dos meses disponíveis.
  - Quando falta evidência, diz isso e mesmo assim interpreta o cenário atual.
- **Modelo:** o Insight do exemplo deixou de usar "próximo de R$ 4,30", que era um valor arredondado, e passou a dizer "perto dessa média". O exemplo tem 30 palavras no resumo e 45 no Insight.
- **Nova regra 11a, de consistência e isolamento:**
  - Identifica o recorte da pergunta atual (indicador, combustível, período e local).
  - Consulta as ferramentas quando esse recorte difere dos filtros.
  - Usa só números da pergunta atual e nunca reaproveita números de respostas anteriores.
  - Mantém o mesmo recorte no resumo e no Insight e não mistura indicadores, salvo em comparações pedidas.
- As ferramentas continuam funcionando com qualquer recorte, independentemente dos filtros visuais.

### Montagem da resposta (código de interface, sem tocar em dados ou cálculos)
- **Linha de filtros removida:** a função `rodape`, que escrevia "Filtros considerados", foi retirada. Os filtros ativos continuam no topo do painel do assistente, fora das respostas.
- **Conferência automática:** `conferirResposta` conta as palavras do resumo e do Insight e verifica se existe o Insight e se aparece alguma linha de filtros.
- **Ajuste automático:** se houver problema, `ajustarFormato` faz uma única chamada extra, sem ferramentas, pedindo a reescrita dentro do formato.
  - O ajuste só é aceito (`ajusteValido`) se não trouxer nenhum número novo e se cumprir os limites. Caso contrário, fica a resposta original.
  - A chamada extra usa o limite da conta de quem pergunta, não gera custo para o autor e só ocorre quando a resposta sai do formato.
- **Isolamento do histórico:**
  - A pergunta atual é marcada como "PERGUNTA ATUAL", com o aviso de que números anteriores não valem para ela.
  - As respostas guardadas no histórico recebem o prefixo "(Resposta anterior, válida só para o recorte daquela pergunta.)".
  - Os resultados das ferramentas não entram no histórico.

### Verificação antes de publicar (servidor local e IA simulada, sem uso de conta)
- **Modelo das instruções:** 30 e 45 palavras, sem problemas.
- **Resposta com resumo de 40 palavras:** foi detectada, ajustada para 28 palavras e exibida já ajustada.
- **Resposta dentro do formato:** não houve chamada extra (3 chamadas no total para 2 perguntas, das quais 1 de ajuste).
- **Ajuste com número novo:** foi rejeitado.
- **Resposta sem Insight:** foi detectada. **Resposta com linha de filtros:** foi detectada.
- **Rodapé:** nenhuma resposta exibe linha de filtros nem `.rod`.
- **Histórico da 2ª pergunta:** contém a pergunta anterior com os filtros e a resposta anterior com o prefixo de isolamento.
- **Ferramentas:** cada consulta devolve um só indicador. Preço do etanol sem projeção; volume do etanol com projeção de 1.941,8.

### Sem mudança
- O trecho de cálculos e ferramentas, entre as regras de dados e a interface, só teve diferença na linha de formato das instruções.
- As regras de dados a–i são idênticas.
- Tabelas, ETL, critérios estatísticos e metodologia ficaram como estavam.

### Limitação
O tamanho é conferido depois que a resposta chega. Durante a escrita, o texto longo pode aparecer por alguns segundos antes de ser trocado pela versão ajustada. O teste com a IA real depende do usuário, porque o navegador de verificação não tem conta Claude.

**Versão anterior preservada:** `dashboard_v2/versoes/assistente_v2.12.js` e o histórico do artifact.

## V2.14 — interface de dashboard de BI (04/12/2026)

**Pedido:** reformular a interface da V2 para uma tela compacta de BI, em grade, sem a sequência de seções empilhadas. O mapa deve ter zoom na UF e o assistente deve ficar sob demanda, num painel retrátil. Nada de dados, cálculos, filtros, metodologia ou funções do assistente pode mudar.

**Versão anterior guardada:**
- Cópia completa da V2.13 em `dashboard_v2/versoes/v2.13_interface/`: `index.html`, `dash_v2.js`, `assistente.js`, `src/` e o script 19.
- O artifact também guarda a versão `1796401140-0eb5` no histórico.

### Organização da tela
- **Cabeçalho:** título e fonte ANP à esquerda. À direita ficam o selo da V2, "Sobre os dados" (painel suspenso com toda a metodologia) e o botão "Assistente de IA".
  - O texto-guia longo do cabeçalho saiu.
  - Os avisos gerais e a nota sobre as versões, que estavam no rodapé, foram para "Sobre os dados".
  - Entrou em "Sobre os dados" um item "Mapa" que explica a visão estadual.
- **Filtros:** faixa horizontal compacta com Combustível, De, Até, UF, "Restaurar filtros", o chip da UF e a amostra (postos e municípios) à direita.
- **Aviso de cobertura nacional reduzida:** faixa fina logo abaixo dos filtros. O texto não mudou.
- **KPIs:** 4 cards compactos. A variação semestral ganha seta e cor conforme o sinal exibido (▲ alta, ▼ queda), sem mudar o valor.
- **Área analítica em grade:**
  - **3 colunas no desktop:** mapa, ranking, e os gráficos de preço e de volume empilhados.
  - **2 colunas em telas médias:** mapa e ranking lado a lado, gráficos abaixo.
  - **1 coluna no celular.**
  - As colunas se adaptam à largura útil, que diminui quando o assistente está aberto.
- **Notas de leitura:** as notas que ficavam abaixo dos gráficos foram para o botão "i" de cada card, com o texto integral. Os sinais nos próprios gráficos continuam: rótulos "parcial", faixas âmbar, tracejados, contornos pontilhados e as dicas ao passar o mouse.
- **Tamanho dos desenhos:** gráficos, mapa e ranking ocupam o espaço do card.
  - Em telas de 1600×900 ou maiores, tudo aparece sem rolagem.
  - Em 1280×720, a tela rola cerca de 100 px, porque há uma altura mínima para os gráficos continuarem legíveis.
  - No tablet e no celular, a página rola com os blocos reorganizados.

### Mapa
- Ao escolher uma UF, pelo filtro, pelo ranking ou clicando no mapa, o mapa aproxima o estado (animação de 0,65 s), esmaece os demais e mostra o nome, o preço e a posição. Esses valores vêm do mesmo cálculo `ufs` da tela.
- O botão "← Brasil" volta à visão nacional usando a mesma ação do "Voltar para Brasil". Clicar de novo na UF também volta.
- Cores, legenda, contornos de cobertura e hachuras são os da V1, e as bordas mantêm a espessura com o zoom.
- **Municípios: não implementado.**
  - As fontes usadas pelo painel não têm granularidade municipal: o mapa usa só a malha das UFs do IBGE, e as 6 tabelas carregadas são por Brasil e UF.
  - O projeto tem a tabela aprovada `preco_semestral_municipio.csv` (1,26 MB), mas ela não faz parte do painel e não há malha de municípios no projeto.
  - A visão municipal exigiria uma ampliação de dados, que depende de aprovação do usuário: incluir essa tabela e acrescentar uma malha municipal do IBGE.

### Assistente
- Virou painel lateral retrátil, fechado por padrão.
- **Como abrir:** pelo botão "Assistente de IA" do cabeçalho, pelos botões "✦ IA" de cada card (que também definem o bloco em foco) ou pelo botão flutuante em telas menores que 1100 px.
- **Como fechar:** pelo "×", por Esc ou pelo botão do cabeçalho.
- **Com o painel aberto:**
  - em telas de 1280 px ou mais, a área do dashboard encolhe e os gráficos se redesenham, sem ficar cobertos;
  - em telas menores, o painel fica por cima.
- `assistente.js` é idêntico ao da V2.13 (mesmo hash): instruções, consultas adicionais, ferramentas e a análise independente dos filtros visuais continuam iguais.

### Arquivos e código
- **`src/painel.html` (novo):** a marcação em grade. O script 19 confere que ele tem:
  - todos os `data-draw` da V1, com os mesmos atributos de dados;
  - todos os ids da V1, exceto 2 removidos de propósito e sem uso em scripts (`analisar-com-ia`, que era o texto-guia, e `mapa-ranking`, que era o agrupador antigo);
  - os mesmos 5 controles do gráfico de preços.
- **`src/cabeca.html`:** os estilos da grade, dos cards, do painel retrátil e da responsividade.
- **`src/assistente.html`:** ganhou o botão de fechar.
- **`layout_v2.js` (novo):** só interface. Abre e fecha o painel, aplica o zoom do mapa, marca o sinal da variação e fecha as caixas "i" e "Sobre os dados".
- **`dash_v2.js`:**
  - `ANP_LAYOUT` dá a altura disponível na caixa de cada desenho e, no ranking, a altura de linha que faz caber as 27 UFs;
  - os desenhos são refeitos quando a caixa muda de largura ou de altura.
- **Script 19:**
  - leitores, cálculos e filtros da V1 entram byte a byte (18.630 caracteres conferidos);
  - no script de desenho, só 3 trechos de tamanho mudam (altura do mapa, linha do ranking e altura dos 2 gráficos), cada um conferido pelo número exato de ocorrências.

### Verificação (servidor local)
- **Filtros:** testados combustível, período, UF pelo filtro, clique no mapa (Distrito Federal), "← Brasil" e "Restaurar filtros". KPIs, mapa, ranking, gráficos e rótulos ficaram sincronizados.
  - Gasolina comum no Brasil: R$ 6,12 e +5,9%.
  - Bahia: R$ 6,42, 5º de 27 e +11,3%.
  - Etanol hidratado no Distrito Federal, do primeiro semestre de 2023 ao segundo de 2026: R$ 4,14 e +2,5%.
- **Mapa:** zoom e destaque confirmados no Rio Grande do Sul, no Pará, na Bahia e no Distrito Federal. A volta ao Brasil restaura a escala 1.
- **Resoluções:**
  - 1600×900: todas as 27 UFs e os 2 gráficos sem rolagem;
  - 1280×720: rolagem de cerca de 100 px;
  - tablet (768×1024) e celular (375×812): reorganizados, sem sobreposição e sem rolagem horizontal.
- **Assistente com IA simulada:**
  - o painel abre pelo "✦ IA" do gráfico de volume, com o bloco em foco;
  - a IA tem 6 ferramentas disponíveis;
  - a consulta de volume do etanol, feita com o filtro visual em gasolina comum, deu a projeção de 1.941,8 [1.483,6–2.399,9];
  - a tela não mudou (R$ 6,12, gasolina comum);
  - a resposta foi exibida sem linha de filtros.
- **Console:** nenhum erro.
- **Hashes:**
  - as 6 tabelas e a cópia da V1 (`48d1131377b4`) estão iguais;
  - `assistente.js` está igual ao da V2.13.

**Sem mudança:** ETL, tabelas aprovadas, dados, cálculos, consultas SQL, D01–D27, fontes, lógica dos filtros, funções do assistente e a V1.

## V2.15 — escala de cor do preço invertida (04/12/2026)

**Pedido:** preços mais baixos em tons claros, intermediários em tons médios e mais altos em tons escuros, no mapa de calor, nos gráficos de preço e nas legendas. A cor representa o valor, não a posição, e a escala acompanha o período e os filtros. As cores das séries de volume não mudam.

**Versão anterior guardada:** `dashboard_v2/versoes/layout_v2_v2.14.js`, `cabeca_v2.14.html` e `index_v2.14.html`. O artifact guarda a versão `1796402291-72f9` no histórico.

**O que mudou:**
- **`layout_v2.js`:** substitui `ANP.escala` antes do primeiro desenho.
  - O domínio é o mesmo da V1, recalculado a cada filtro: menor e maior preço médio das UFs no recorte.
  - Só a interpolação mudou: de `#1d3b66 → #7cc4ff` (barato escuro) para `#cfeaff → #1d4f94` (barato claro, caro escuro, em azul-marinho), interpolada em HCL.
  - A cor é linear no valor do preço. Duas UFs com preços próximos ficam com tons próximos, mesmo em posições diferentes do ranking.
- **`src/cabeca.html`:** o gradiente da legenda do mapa passou a usar as mesmas cores. O preço mínimo fica à esquerda (claro) e o máximo à direita (escuro).
- **Onde vale:** no mapa e nas barras do ranking, os dois elementos que usam `ANP.escala`.

**O que não mudou:**
- O gráfico de evolução de preços tem uma cor por combustível. Essa cor identifica a série, não o valor do preço, por isso continua igual.
- As cores do volume continuam iguais.
- Contornos de cobertura, hachuras, contorno branco da UF selecionada, ordenação, valores e rótulos não mudaram.

**Verificação (servidor local):**
- **Gasolina comum, Brasil:** AP (R$ 5,76) tem o tom mais claro, `#cfeaff`, e AC (R$ 7,04) o mais escuro, `#1d4f94`. A legenda vai de R$ 5,76 a R$ 7,04.
- **Etanol hidratado:** o domínio foi recalculado para R$ 4,03 (SP) a R$ 5,43 (AP). Com o Amapá selecionado, o zoom e o rótulo ("R$ 5,43 · 1º de 27") funcionam.
- **Console:** nenhum erro. O script 19 conferiu os 18.630 caracteres da V1.

## Reprodução

1. Gerar a V2: `powershell -File scripts\19_montar_dashboard_v2.ps1`. O script só lê `dashboard/index.html` e `dashboard_v2/src/`.
2. Calcular os valores esperados: `duckdb -c ".read scripts/20_validar_dashboard_v2.sql"`, executado na raiz do projeto, só leitura.
3. Publicar: `dashboard_v2/index.html`, `dashboard_v2/dash_v2.js`, `dashboard_v2/assistente.js` e as 7 tabelas em `data/`, com os nomes originais.
