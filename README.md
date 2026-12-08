# Mercado brasileiro de combustíveis — dashboard de BI com dados da ANP

![Dashboard V2 com o assistente de IA aberto: gasolina comum, Brasil, 2S2025–2S2026](docs/img/capa_dashboard_v2_assistente.png)

Painel interativo de **preços ao consumidor** e **volume vendido a postos revendedores** no Brasil, de outubro de 2021 a outubro de 2026, por unidade da federação. O projeto cobre todo o caminho: download das fontes públicas, ETL com validação, tabelas aprovadas, decisões metodológicas registradas e o dashboard, com um assistente de IA que responde sobre os dados exibidos.

**Demonstração em vídeo (50 segundos, ative o som para ouvir a narração):**



https://github.com/user-attachments/assets/61fbc2a6-29bc-496c-a642-38f6893bb6f5



- **Dashboard V2:** [abrir no Claude](https://claude.ai/artifact/WTsowxNnCzrYB7G72UA3o6)
- **Relatório executivo, estudo de caso TransHorizonte:** [`docs/relatorio_executivo_transhorizonte_v7.md`](docs/relatorio_executivo_transhorizonte_v7.md), com a estratégia de abastecimento de uma transportadora fictícia: onde comprar diesel em cada rota, economia potencial, condições e riscos
- **Relatório analítico do mercado, 2021 a 2026:** [`docs/panorama_mercado_combustiveis.pdf`](docs/panorama_mercado_combustiveis.pdf), complemento ao relatório executivo com os principais movimentos de preço e volume ([versão para leitura no GitHub](docs/panorama_mercado_combustiveis.md) e [anexo técnico](docs/anexo_tecnico_mercado.md))
- **Relatório executivo para gestão de frota:** [`docs/relatorio_executivo_frota.md`](docs/relatorio_executivo_frota.md), versão curta, centrada no diesel, sobre o cenário geral de preços

## Principais resultados

Todos os valores são da ANP, de outubro de 2021 a outubro de 2026.

- **Dois regimes de preço.**
  - A gasolina comum caiu de R$ 7,29 (maio de 2022) para R$ 4,86 (outubro de 2022).
  - Desde o primeiro semestre de 2023 subiu 23,0%, e no primeiro semestre de 2026 estava ainda 6,6% abaixo do mesmo semestre de 2022.
- **O diesel tem calendário próprio.**
  - No segundo semestre de 2022 subiu 9,1% enquanto a gasolina caía 23,9%.
  - No primeiro semestre de 2026 teve a maior alta entre semestres comparáveis, de 12,7%.
- **O etanol é competitivo por ciclos.**
  - A razão etanol/gasolina ficou em até 70% de agosto de 2023 a dezembro de 2024 e de novo desde maio de 2026, com mínimo de 64,6% em agosto de 2026.
  - A regra dos 70% é uma referência de mercado, não uma conclusão da ANP.
- **O Norte ficou mais caro.** O prêmio da região sobre o Sudeste na gasolina comum passou de 3,0% para cerca de 9–10%. As únicas UFs com preço maior em 2026 do que em 2022 são do Norte.
- **O etanol ganhou um degrau no volume.** A participação em litros vendidos a postos subiu de 22,9% para cerca de 30–33% e se manteve.
- **Projeção.** Só o volume de etanol tem base estatística para projeção pela regra do projeto. As séries de preço recebem apenas cenários direcionais.

## O que o dashboard mostra

- **Filtros:** combustível (gasolina comum e aditivada, etanol hidratado, diesel S10 e S500), período por semestre e UF.
- **KPIs:** preço médio, variação semestral calculada sobre os mesmos municípios nos dois semestres, e as UFs de maior e de menor preço.
- **Mapa de calor por UF:** cor proporcional ao preço (claro = mais barato, escuro = mais caro) e zoom na UF selecionada.
- **Ranking das 27 UFs.**
- **Evolução dos preços por semestre e volume vendido a postos:** em gráficos separados, de propósito. O painel não relaciona preço e volume (D12).
- **Avisos visíveis:** cobertura reduzida da pesquisa, semestres parciais, baixa comparabilidade e valores ausentes. Nenhum valor é estimado ou completado com zero.
- **Assistente de IA (V2):** responde perguntas sobre os dados com consultas próprias às mesmas tabelas. Cada resposta traz um resumo histórico curto e um insight. As previsões aparecem rotuladas como "projeção estatística" ou "estimativa direcional".

## Fontes

| Fonte | Uso |
|---|---|
| ANP — Levantamento de Preços de Combustíveis (LPC), séries semestrais | Preços de revenda |
| ANP — Vendas de combustíveis por segmento (dados abertos) | Volume destinado a postos revendedores (gasolina C e etanol hidratado) |
| IBGE — malha das unidades da federação e lista de estados | Mapa |

São dados públicos, citados com a fonte. A lista completa, com datas e SHA-256 de cada arquivo, está em [`docs/manifesto_downloads.csv`](docs/manifesto_downloads.csv) e [`docs/inventario_fontes_ANP.md`](docs/inventario_fontes_ANP.md).

## Estrutura

```
scripts/          ETL e validações (01–20) e cálculos do estudo de caso (23–26)
data/processed/   tabelas tratadas e aprovadas (CSV ; UTF-8), com dicionário em data/processed/README.md
data/raw/ibge/    malha e lista de UFs do IBGE (os demais dados brutos não vão para o repositório)
dashboard_v2/     V2: página gerada, camada de dados, assistente, layout e fontes em src/
docs/             relatórios executivos, especificação, decisões metodológicas D01–D27, validações e histórico das versões
```

## Como reproduzir

Requisitos: Windows PowerShell 5.1 e [DuckDB CLI](https://duckdb.org/).

1. **Baixar as fontes:** `scripts/01_download.ps1`, depois `02_extrair_e_inspecionar.ps1`, `05_f3_xlsx_para_csv.ps1` e `07_completar_manifesto.ps1`. Os SHA-256 podem ser conferidos contra o manifesto.
2. **Gerar e validar o volume:** `14_gerar_tabela_volume_final.sql` e `15_validar_tabela_volume_final.sql`.
3. **Gerar e validar os preços:** `17_consolidar_lpc_precos.sql` e `18_validar_tabelas_preco.sql`.
4. **Montar a V2:** `powershell -File scripts\19_montar_dashboard_v2.ps1`. A página já montada está em `dashboard_v2/index.html`. O script 19 a remonta a partir da página-base da primeira versão, que não faz parte deste repositório.
5. **Conferir os valores esperados do painel:** `duckdb -c ".read scripts/20_validar_dashboard_v2.sql"`.

Os demais scripts (03, 04, 06, 08–13 e 16) são as investigações e validações que embasaram as decisões. Os scripts 23 a 26 refazem os cálculos do estudo de caso TransHorizonte.

A base detalhada por posto, `data/processed/lpc_registros.parquet` (43 MB), não está no repositório por causa do tamanho. Ela é gerada pelo script 17. O dashboard não a utiliza, mas o script 26 precisa dela.

## Metodologia e limitações

- Todas as decisões estão em [`docs/decisoes_metodologicas.md`](docs/decisoes_metodologicas.md) (D01–D27). A especificação está em [`docs/especificacao_dashboard.md`](docs/especificacao_dashboard.md).
- **Preço médio:** média simples dos registros válidos da pesquisa da ANP. O LPC é uma amostra de postos, não um censo.
- **Variação semestral:** calculada só entre semestres completos e consecutivos, e sobre os municípios presentes nos dois semestres.
- **Semestres parciais:** o segundo semestre de 2021 e o de 2026 estão sinalizados como parciais.
- **Sem estimativa:** meses com cobertura reduzida são sinalizados e nunca preenchidos.
- **Volume:** fonte oficial por segmento, sem imputação. Saldos negativos são mantidos e anotados (D10).
- **Assistente de IA:** só funciona dentro do Claude (claude.ai), usando a conta de quem pergunta, sem custo para o autor do projeto.

Histórico das versões do dashboard: [`docs/dashboard_v2.md`](docs/dashboard_v2.md).

## Licença

Código e textos sob a licença [MIT](LICENSE). Os dados são públicos, da ANP e do IBGE, e devem ser citados com a fonte.
