-- Custo estimado da frota pelo preco medio do S10 em SP nos ultimos 12 meses completos (relatorio TransHorizonte v6). SOMENTE LEITURA.
-- Uso, na raiz do projeto: duckdb -no-agent -list -f scripts/26_custo_medio_sp_transhorizonte.sql
-- Media do periodo = media de todos os registros validos (regra do projeto). O preco e arredondado a 2 casas antes do custo.

CREATE TEMP VIEW r AS SELECT ano_mes, data_coleta, municipio, cnpj_normalizado c, preco FROM 'data/processed/lpc_registros.parquet'
WHERE produto='Diesel S10' AND incluido_no_calculo='sim' AND uf_sigla='SP';
CREATE TEMP VIEW u AS SELECT * FROM r WHERE ano_mes BETWEEN '2025-11' AND '2026-10';

.print == 1. COBERTURA MENSAL EM SP
SELECT ano_mes, count(*) registros, count(DISTINCT municipio) municipios, count(DISTINCT c) postos, min(data_coleta) primeira, max(data_coleta) ultima, round(avg(preco),4) media FROM u GROUP BY 1 ORDER BY 1;
SELECT max(ano_mes) ultimo_mes_da_base FROM r;
.print == 2. MEDIA DE 12 MESES: por registros (usada) e media simples dos meses (conferencia)
SELECT count(*) registros, count(DISTINCT ano_mes) meses, round(avg(preco),4) media_registros, (SELECT round(avg(m),4) FROM (SELECT avg(preco) m FROM u GROUP BY ano_mes)) media_dos_meses FROM u;
.print == 3. CUSTO ESTIMADO
CREATE TEMP TABLE p AS SELECT round(avg(preco),2)::DECIMAL(9,2) p FROM u;
SELECT rota, l litros, p preco, l*p custo_mes, round(100*l/57989.0,1) pct FROM (VALUES (1,5647),(2,22000),(3,14609),(4,15733),(0,57989)) t(rota,l), p ORDER BY rota;
SELECT 57989*p mes, 57989*p*12 ano, round(57989*6.95,2) mes_a_695, round(57989*(6.95-p),2) diferenca_mes FROM p;
.print == 4. PESO DO POTENCIAL DE CONTAGEM (R$ 4.672,80/mes) ao preco interno de 6,95 e ao preco medio
SELECT round(467280/(15733*6.95),2) rota4_695, round(467280/(57989*6.95),2) total_695, round(467280/(15733*p),2) rota4_media, round(467280/(57989*p),2) total_media FROM p;
