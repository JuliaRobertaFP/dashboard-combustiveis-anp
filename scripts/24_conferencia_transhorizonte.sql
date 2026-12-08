-- Conferencia final dos valores do relatorio executivo TransHorizonte v4. SOMENTE LEITURA.
-- Uso, na raiz do projeto: duckdb -no-agent -list -f scripts/24_conferencia_transhorizonte.sql
-- Convencao: precos como exibidos no relatorio (Guarulhos com 2 casas; demais municipios com 3), litros por viagem sem arredondar,
-- volume da frota de 57.989 L/mes, desvio valorado a R$ 6,95/L. Desvio = acrescimo total com retorno a rota, ate o centro da cidade
-- (OSRM/OpenStreetMap, remedido em 08/12/2026): Contagem 6,9 km; Limeira 5,5 km.

CREATE TEMP VIEW ms AS SELECT municipio m, uf_sigla uf, round(preco_medio,3)::DECIMAL(9,3) p FROM read_csv('data/processed/preco_semestral_municipio.csv', delim=';', header=true) WHERE produto='Diesel S10' AND semestre='2S2026';
CREATE TEMP VIEW mm AS SELECT municipio m, uf_sigla uf, ano_mes, preco_medio p FROM read_csv('data/processed/preco_mensal_municipio.csv', delim=';', header=true) WHERE produto='Diesel S10';

.print == 1. CUSTO (litros arredondados por rota, como no relatorio)
SELECT rota, l, round(l*6.95,2) custo_mes, round(100*l/57989.0,1) pct FROM (VALUES (1,5647),(2,22000),(3,14609),(4,15733)) t(rota,l) ORDER BY 1;
SELECT round(57989*6.95,2) mes, round(57989*6.95*12,2) ano, round(57989*0.10,2) cada_10c;
.print == 2. GUARULHOS: precos com 2 casas e, para comparar, com 3 casas
WITH g AS (SELECT max(p) FILTER (ano_mes='2026-02') f, max(p) FILTER (ano_mes='2026-03') r, max(p) FILTER (ano_mes='2026-10') o FROM mm WHERE m='GUARULHOS' AND uf='SP')
SELECT c casas, round(f,c) fev, round(r,c) mar, round(round(r,c)-round(f,c),c) dif, round((round(r,c)-round(f,c))*57989,2) impacto, round(o,c) outubro, round((round(o,c)-6.95)*57989,2) impacto_out FROM g, (VALUES (2),(3)) x(c);

.print == 3. CONTAGEM E BETIM: volume cheio, so a volta, e Contagem fora do trajeto
WITH b AS (SELECT m, 6.95-p d, 1180/2.4::DOUBLE l FROM ms WHERE uf='MG' AND m IN ('CONTAGEM','BETIM')),
x AS (SELECT m, caso, d, l*f litros, (l*f*d)::DOUBLE bruta, k/2.4*6.95 desvio FROM b, (VALUES ('cheio no trajeto',1.0::DOUBLE,0.0::DOUBLE),('so a volta',0.5,0.0),('cheio, centro',1.0,6.9)) c(caso,f,k) WHERE m='CONTAGEM' OR k=0)
SELECT m, caso, d dif, round(litros,1) litros, round(bruta+1e-9,2) bruta, round(desvio,2) desvio, round(bruta-desvio+1e-9,2) liquida, round((bruta-desvio)*32,2) mes, round((bruta-desvio)*384,2) ano FROM x ORDER BY 1 DESC,2;
SELECT round(p,3) contagem_outubro, round(6.95-round(p,3),3) dif, round((6.95-round(p,3))*32*1180/2.4,2) mes FROM mm WHERE m='CONTAGEM' AND uf='MG' AND ano_mes='2026-10';
.print == 4. TANQUE (litros)
WITH t AS (SELECT 1180/2.4::DOUBLE c, 1186.9/2.4::DOUBLE cd)
SELECT round(c,1) consumo, round(c*0.1,1) reserva_10pct_consumo, round(c*1.1,1) total_criterio_consumo, round(c/0.9,1) total_criterio_tanque, round(541*0.9,1) disponivel_em_541, round(c-541*0.9,1) falta_em_541, round(cd/0.9,1) total_com_desvio_criterio_tanque FROM t;

.print == 5. LIMEIRA x RIBEIRAO PRETO
WITH d AS (SELECT max(p) FILTER (m='RIBEIRAO PRETO')-max(p) FILTER (m='LIMEIRA') d FROM ms WHERE uf='SP'),
x AS (SELECT d, k, 330/3.6::DOUBLE l, (330/3.6::DOUBLE*d)::DOUBLE bruta, k/3.6*6.95 desvio FROM d, (VALUES (0.0::DOUBLE),(5.5)) c(k))
SELECT k km, d dif, round(l,1) litros, round(bruta,2) bruta, round(desvio,2) desvio, round(bruta-desvio,2) liquida, round((bruta-desvio)*120,2) mes, round((bruta-desvio)*1440,2) ano, round(desvio/l,3) dif_minima FROM x ORDER BY k;
SELECT round(467280/(15733*6.95),2) pct_rota4, round(467280/(57989*6.95),2) pct_total;
