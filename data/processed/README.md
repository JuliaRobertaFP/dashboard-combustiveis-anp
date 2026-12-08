# data/processed — dados tratados

Regras:
- Nada aqui substitui os originais em `data/raw/`, que estão intactos e têm SHA-256 registrado no manifesto.
- `data/extracted/` guarda só cópias extraídas de .zip e conversões CSV de .xlsx, para leitura.
- O F3 fica em subpasta própria (`processed/f3/`) e não entra nas bases principais até ser validado.
- Os arquivos são CSV com separador `;`, ponto decimal e codificação UTF-8.

## Volume destinado aos postos revendedores

Situação: **aprovado pelo usuário em 03/12/2026 (D16).**
- Especificação: `docs/especificacao_dashboard.md` (v2.2).
- Decisões: `docs/decisoes_metodologicas.md` (D01–D20).
- Gerado por `scripts/14_gerar_tabela_volume_final.sql` e validado por `scripts/15_validar_tabela_volume_final.sql`.

Fonte única: ANP — Vendas de combustíveis por segmento (`data/raw/simp/segmento/vendas-combustiveis-segmento-m3.csv`).
- Filtro: `SEGMENTO = POSTO REVENDEDOR`; produtos `GASOLINA C` e `ETANOL HIDRATADO`.
- Período: 2021-10 a 2026-10.
- Sem imputação e sem zeros criados. O SIMP não entra.

| Arquivo | Granularidade | Registros |
|---|---|---|
| `volume_revenda_mensal_uf.csv` | mês × UF × produto (base interna) | 3.294 |
| `volume_revenda_semestral_uf.csv` | semestre × UF × produto | 594 |
| `volume_revenda_semestral_brasil.csv` | semestre × produto | 22 |
| `qualidade/negativos_fontes.csv` | log de saldos negativos de todas as fontes de volume baixadas | 292 |
| `qualidade/validacoes_volume.csv` | resultado das verificações V01–V30 | 30 |

### Dicionário — `volume_revenda_mensal_uf.csv`
| Coluna | Descrição |
|---|---|
| ano_mes, ano, mes | Mês de referência (AAAA-MM) e suas partes |
| semestre, semestre_ordem | 2S2021 … 2S2026 (ordem 1–11) |
| situacao_semestre | Completo / Parcial (3 meses) / Parcial (4 meses) |
| uf_codigo_ibge, uf_sigla, uf_nome, regiao | UF pelo código oficial IBGE (igual ao `codarea` da malha) |
| produto | Gasolina C / Etanol hidratado |
| produto_original, segmento | Valores literais da fonte |
| volume_m3 | Volume publicado, em m³, sem alteração |
| volume_milhoes_litros | volume_m3 ÷ 1.000 |
| anotacao_qualidade | Preenchida só se volume_m3 < 0: "Saldo líquido negativo registrado na fonte — causa não confirmada." |
| fonte, arquivo_fonte | Procedência |

### Arquivos semestrais
Têm as colunas acima agregadas por soma e mais estas:
- `mes_inicio`, `mes_fim`, `meses_previstos`, `meses_com_dado`;
- `variacao_pct_semestre_anterior`: preenchida só entre semestres completos consecutivos;
- `situacao_variacao`: "Calculada" ou "Variação não comparável". Os não comparáveis são 2S2021, 1S2022 e 2S2026.

## Preços de revenda (LPC)

Situação: **aprovado pelo usuário em 03/12/2026 (D17–D20).**
- Detalhes, regras T1–T7, método e pendências: `docs/tratamento_lpc_precos.md`.
- Gerado por `scripts/17_consolidar_lpc_precos.sql` e validado por `scripts/18_validar_tabelas_preco.sql`.

Produtos: Gasolina comum, Gasolina aditivada, Etanol hidratado, Diesel S500 e Diesel S10, sempre em linhas separadas, em R$/litro. O GNV fica fora (D06).

| Arquivo | Granularidade | Registros |
|---|---|---|
| `lpc_registros.parquet` | registro de coleta, com origem (arquivo e linha) e flags; nada é apagado | 4.381.180 |
| `preco_mensal_municipio.csv` / `_uf.csv` / `_brasil.csv` | mês × (município / UF / Brasil) × produto | 121.265 / 8.226 / 305 |
| `preco_semestral_municipio.csv` / `_uf.csv` / `_brasil.csv` | semestre × (município / UF / Brasil) × produto; UF e Brasil têm variação por municípios comuns | 23.342 / 1.484 / 55 |
| `cobertura_mensal_uf.csv` / `_brasil.csv` | grade completa mês × (UF / Brasil) × produto, com alerta de cobertura | 8.235 / 305 |
| `qualidade/lpc_*.csv` | log de tratamento e logs por caso | — |
| `qualidade/validacoes_preco.csv` | verificações P01–P32 | 32 |

Colunas principais:
- `preco_medio`: média simples dos registros válidos;
- `registros`, `postos` (CNPJs distintos) e `municipios`;
- `preco_min`, `preco_max`;
- nas tabelas semestrais: `municipios_comuns`, `preco_medio_atual_municipios_comuns`, `preco_medio_anterior_municipios_comuns`, `variacao_pct_municipios_comuns` e `situacao_variacao` ("Calculada", "Variação não comparável" ou "Variação não calculável: nenhum município comum");
- nas tabelas de cobertura: `razao_postos_mediana`, `razao_municipios_mediana` e `alerta_cobertura` ("Normal", "Cobertura reduzida" ou "Sem coleta no mês").
