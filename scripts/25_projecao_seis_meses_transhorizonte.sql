-- Projecao de seis meses e economia combinada do relatorio executivo TransHorizonte v5. SOMENTE LEITURA.
-- Uso, na raiz do projeto: duckdb -no-agent -list -f scripts/25_projecao_seis_meses_transhorizonte.sql
-- Mesma convencao e mesmos desvios do script 24. Seis meses = economia mensal x 6. Rotas e litros distintos: sem dupla contagem.

CREATE TEMP VIEW ms AS SELECT municipio m, uf_sigla uf, round(preco_medio,3)::DECIMAL(9,3) p FROM read_csv('data/processed/preco_semestral_municipio.csv', delim=';', header=true) WHERE produto='Diesel S10' AND semestre='2S2026';
CREATE TEMP TABLE e AS
WITH d AS (SELECT (6.95-max(p) FILTER (m='CONTAGEM' AND uf='MG'))::DOUBLE c, (6.95-max(p) FILTER (m='BETIM' AND uf='MG'))::DOUBLE b,
 (max(p) FILTER (m='RIBEIRAO PRETO' AND uf='SP')-max(p) FILTER (m='LIMEIRA' AND uf='SP'))::DOUBLE l FROM ms)
SELECT 32*1180/2.4*c contagem, 32*(1180/2.4*c-6.9/2.4*6.95) contagem_desvio, 32*590/2.4*c contagem_volta, 32*1180/2.4*b betim,
 120*330/3.6*l limeira, 120*(330/3.6*l-5.5/3.6*6.95) limeira_desvio FROM d;

.print == 1. POR RECOMENDACAO: mes e seis meses
SELECT medida, round(v,2) mes, round(6*v,2) seis_meses FROM (UNPIVOT e ON COLUMNS(*) INTO NAME medida VALUE v);
.print == 2. COMBINADA
SELECT 'maximo (postos no trajeto)' cenario, round(contagem+limeira,2) mes, round(6*(contagem+limeira),2) seis_meses, round(100*(contagem+limeira)/(57989*6.95),2) pct_gasto FROM e
UNION ALL SELECT 'conservador (com desvio)', round(contagem_desvio+limeira_desvio,2), round(6*(contagem_desvio+limeira_desvio),2), round(100*(contagem_desvio+limeira_desvio)/(57989*6.95),2) FROM e;
.print == 3. TANQUE DE 550 L NOMINAIS, reserva de 10%
SELECT round(1180/2.4,1) consumo, round(1186.9/2.4,1) consumo_com_desvio, 550*0.9 utilizavel, round(495-1180/2.4,1) margem, round(495-1186.9/2.4,1) margem_com_desvio;
