# Proposta de layout e filtros do dashboard

**Situação:** PROPOSTA, aguardando revisão. Nada foi implementado.
**Base:**
- especificação v2.3;
- decisões D01–D22;
- tabelas aprovadas em `data/processed/`.

## 1. Estrutura geral

A especificação prevê **uma tela principal e um assistente integrado**, sem páginas extras. Proposta:
- **Tela principal**, com rolagem vertical, na ordem da especificação: cabeçalho → filtros → KPIs → mapa → gráficos históricos.
- **Assistente de IA:** painel lateral recolhível à direita, aberto por um botão no cabeçalho. Não é uma página separada.
- **"Sobre os dados":** painel de leitura aberto pelo cabeçalho, com definição, fonte, período, unidade e fórmula de cada indicador, como exige a especificação. Não é uma página.

Identidade visual: tema escuro, fundo azul-marinho e tipografia legível, sem elementos decorativos.

## 2. Ordem da tela (desktop)

| Bloco | Conteúdo | Tabelas |
|---|---|---|
| Cabeçalho | Título; subtítulo "Out/2021–Out/2026 · Fonte: ANP"; botões "Sobre os dados" e "Assistente" | — |
| Filtros (barra fixa ao rolar) | Combustível · Período · UF | — |
| Faixa de alerta nacional | Aparece só quando o período filtrado inclui um mês nacional crítico (D21) | `cobertura_mensal_brasil` |
| KPIs (4 cartões) | Preço médio · Variação · UF de maior preço · UF de menor preço; abaixo, uma linha discreta com "X postos · Y municípios pesquisados" | `preco_semestral_*`, `preco_semestral_municipio` |
| Mapa + ranking | Mapa coroplético das 27 UFs (cerca de 60% da largura) e, ao lado, barras horizontais com as 27 UFs ordenadas pelo preço | `preco_*_uf`, `cobertura_mensal_uf`, malha IBGE |
| Evolução dos preços | Linhas por semestre, uma por produto (5), com mostrar/ocultar | `preco_semestral_brasil` / `_uf` |
| Evolução do volume | Barras por semestre, Gasolina C e Etanol hidratado; semestres parciais hachurados | `volume_revenda_semestral_brasil` / `_uf` |
| Rodapé | Fontes, data de referência dos dados, nota "média simples da amostra pesquisada" | — |

Em telas estreitas, os blocos se empilham, a barra de filtros vira um botão "Filtros" que abre um painel, e o ranking passa para baixo do mapa.

## 3. Filtros

| Filtro | Tipo | Opções | Padrão |
|---|---|---|---|
| Combustível | Seleção única, **obrigatória** (D13) | Gasolina comum · Gasolina aditivada · Etanol hidratado · Diesel S10 · Diesel S500 | Gasolina comum |
| Período | Intervalo de semestres (início e fim) | 2S2021 … 2S2026; semestres parciais marcados "(parcial)" | 2S2021–2S2026 (período completo) |
| UF | Seleção única | Brasil + 27 UFs; também é possível escolher clicando no mapa | Brasil |

O período é escolhido em semestres, que é a granularidade dos gráficos. Os dados mensais continuam guardados e o assistente pode usá-los.

### Efeito de cada filtro

| Elemento | Combustível | Período | UF |
|---|---|---|---|
| KPI 1 (preço médio) | filtra | filtra | filtra |
| KPI 2 (variação) | filtra | define o semestre comparado (ver 4.1) | filtra |
| KPIs 3 e 4 (UF maior e menor) | filtra | filtra | **não filtra**: sempre comparam as 27 UFs; a UF selecionada aparece destacada com sua posição |
| Mapa e ranking | filtra | filtra | não filtra; destaca a UF |
| Preços (linhas) | destaca a linha do produto; as outras ficam visíveis mais apagadas e podem ser ocultadas | filtra | filtra |
| Volume (barras) | Gasolina comum ou aditivada → destaca Gasolina C, com a nota "inclui comum, aditivada e premium"; Etanol → destaca Etanol; **Diesel → mensagem de indisponibilidade** (D15) | filtra | filtra |

## 4. Pontos que precisam da sua decisão

### 4.1 KPI de variação com o período padrão (2S2021–2S2026)
O último semestre do período padrão é o 2S2026, que é parcial. Pela regra aprovada, a variação dele é "não comparável".
- **Proposta:**
  - o KPI 2 mostra a variação **do último semestre completo da seleção em relação ao semestre completo anterior**, com municípios comuns;
  - com o período padrão, isso é 1S2026 × 2S2025 (Gasolina comum Brasil: +5,9%);
  - o rótulo diz sempre quais semestres foram comparados;
  - não é uma comparação alternativa: os dois semestres são completos e consecutivos.
- **Alternativa:** o KPI mostra "Variação não comparável" sempre que a seleção termina num semestre parcial.

### 4.2 Destaque de cobertura no mapa (aplicação de D21)
Com o período completo, quase todas as UFs têm algum mês com cobertura reduzida, e marcar todas tiraria o sentido do sinal.
- **Proposta:**
  - **marcador discreto** (contorno pontilhado na UF) só quando **mais da metade dos meses do período** tiver "Cobertura reduzida" para aquela UF e produto;
  - o tooltip **sempre** informa "N de M meses com cobertura reduzida", em todas as UFs;
  - nada é escondido.
- **Destaque visível nacional:**
  - faixa de aviso acima dos KPIs;
  - sombreamento dos semestres afetados nos gráficos de preço (2S2022, 1S2023, 2S2024, 2S2025; e 1S2025 e 1S2026 só no Diesel S500).

### 4.3 Ranking de UFs ao lado do mapa
Barras horizontais com as 27 UFs ordenadas. Ajudam a ler valores próximos e ficam acessíveis sem depender de cor. A especificação inclui comparações geográficas entre estados, mas o ranking é opcional: pode ser retirado para deixar a tela mais enxuta.

## 5. Avisos e mensagens (textos fixos)

| Situação | Onde | Texto |
|---|---|---|
| Semestre parcial | eixo, barras e tooltip | "Parcial (3 meses)" / "Parcial (4 meses)"; a variação aparece como "Variação não comparável" |
| Baixa comparabilidade (D18) | tooltip do mapa e do gráfico de preços por UF | "Baixa comparabilidade: variação baseada em menos de 3 municípios comuns" |
| Sem coleta | tooltip e mapa (UF hachurada) | "Sem coleta no mês" ou "Sem coleta no período", nunca zero |
| Diesel no volume (D15) | área do gráfico de volume | "Volume de diesel não disponível no indicador principal (a fonte oficial não separa o diesel rodoviário vendido a postos)" |
| Média amostral | rodapé dos KPIs | "Média simples dos postos pesquisados pela ANP; não representa todos os postos" |
| Volume | nota do gráfico | "Volume vendido a postos revendedores — Gasolina C e Etanol hidratado. Fonte: ANP, vendas de combustíveis por segmento." |

## 6. Plataforma

**Recomendação:** página interativa publicada como artifact do Claude, a partir do tipo **Data** (dashboards).
- **Vantagens:**
  - mapa e gráficos interativos;
  - assistente integrado que responde com o Claude usando só as tabelas aprovadas;
  - link privado, que você decide se compartilha.
- **Dados:** a página carrega só as tabelas agregadas. As maiores são cerca de 1,3 MB (`preco_semestral_municipio`, necessária para a variação com municípios comuns) e 0,8 MB (`preco_mensal_uf`). A base `lpc_registros.parquet` fica fora da página.
- **Alternativa:** Power BI. O modelo pode ser montado a partir das mesmas tabelas, mas o assistente de IA não fica integrado da mesma forma.
