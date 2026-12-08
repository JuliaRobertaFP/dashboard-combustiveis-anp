-- Validacao do F3 (copias CSV em data/extracted/f3). Executar da raiz:
--   duckdb -no-agent -c ".read scripts/06_validar_f3.sql"
-- Datas: numero serial do Excel -> DATE '1899-12-30' + n. "-" = sem dado publicado (nao e zero).
.maxrows 200
CREATE OR REPLACE MACRO xd(s) AS (DATE '1899-12-30' + CAST(try_cast(s AS DOUBLE) AS INTEGER));
CREATE OR REPLACE TEMP TABLE f3m AS
SELECT 'mensal_brasil' AS base, xd(column0) AS ini, xd(column0) AS fim, column1 AS produto, 'BRASIL' AS estado, NULL AS municipio, column3 AS preco
  FROM read_csv('data/extracted/f3/combustiveis-liquidos-brasil/BRASIL.csv', delim=';', header=false, skip=8, all_varchar=true, null_padding=true, quote='"')
UNION ALL
SELECT 'mensal_estados', xd(column0), xd(column0), column1, column3, NULL, column5
  FROM read_csv('data/extracted/f3/combustiveis-liquidos-estados/ESTADOS.csv', delim=';', header=false, skip=7, all_varchar=true, null_padding=true, quote='"')
UNION ALL
SELECT 'mensal_municipios', xd(column0), xd(column0), column1, column3, column4, column6
  FROM read_csv('data/extracted/f3/combustiveis-liquidos-municipios/MUNICIPIOS.csv', delim=';', header=false, skip=7, all_varchar=true, null_padding=true, quote='"')
UNION ALL
SELECT 'semanal_mun_2020_2023', xd(column0), xd(column1), column5, column3, column4, column7
  FROM read_csv('data/extracted/f3/combustiveis-liquidos-municipios-ago2020_a_dez2023/MUNICIPIOS.csv', delim=';', header=false, skip=8, all_varchar=true, null_padding=true, quote='"')
UNION ALL
SELECT 'semanal_mun_desde2024', xd(column0), xd(column1), column5, column3, column4, column7
  FROM read_csv('data/extracted/f3/combustiveis-liquidos-municipios_desde2024/MUNICIPIOS.csv', delim=';', header=false, skip=8, all_varchar=true, null_padding=true, quote='"');

-- linhas que nao sao dados (rodapes/notas): data nao numerica
SELECT base, count(*) AS linhas_nao_dados FROM f3m WHERE ini IS NULL GROUP BY base;

COPY (
SELECT base, count(*) AS linhas, min(ini) AS inicio, max(fim) AS fim,
       count(*) FILTER (WHERE try_cast(preco AS DOUBLE) IS NOT NULL) AS com_preco,
       count(*) FILTER (WHERE trim(preco) = '-') AS sem_dado_traco,
       count(DISTINCT estado) AS n_estados, count(DISTINCT estado || '|' || coalesce(municipio,'')) AS n_localidades,
       string_agg(DISTINCT produto, ' | ' ORDER BY produto) AS produtos,
       round(min(try_cast(preco AS DOUBLE)),3) AS pmin, round(max(try_cast(preco AS DOUBLE)),3) AS pmax
FROM f3m WHERE ini IS NOT NULL GROUP BY base ORDER BY base
) TO 'docs/validacao/f3_perfil.csv' (HEADER, DELIMITER ';');
SELECT base, linhas, inicio, fim, com_preco, sem_dado_traco, n_estados, n_localidades, pmin, pmax FROM read_csv('docs/validacao/f3_perfil.csv', delim=';', header=true);
SELECT DISTINCT produto FROM f3m WHERE ini IS NOT NULL ORDER BY 1;

-- Sobreposicao entre os dois arquivos semanais
SELECT min(ini), max(fim), count(*) FROM f3m WHERE base='semanal_mun_2020_2023' AND fim >= DATE '2024-01-01';
-- Cobertura por mes no recorte (UF, gasolina comum)
SELECT strftime(ini,'%Y') AS ano, count(DISTINCT strftime(ini,'%Y-%m')) AS meses,
       count(*) FILTER (WHERE try_cast(preco AS DOUBLE) IS NOT NULL) AS ufs_mes_com_preco
FROM f3m WHERE base='mensal_estados' AND produto ILIKE 'GASOLINA C COMUM' AND ini BETWEEN DATE '2021-10-01' AND DATE '2026-10-31' GROUP BY 1 ORDER BY 1;
-- Rodape/notas das planilhas (texto apos os dados)
SELECT base, any_value(produto) FROM f3m WHERE ini IS NULL GROUP BY base;
