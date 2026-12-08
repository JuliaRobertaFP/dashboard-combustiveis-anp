-- Oportunidades de abastecimento por rota, preco interno de R$ 6,95/L (relatorio executivo TransHorizonte v3).
-- SOMENTE LEITURA. Uso, na raiz do projeto: duckdb -no-agent -list -f scripts/23_oportunidades_rotas_transhorizonte.sql
-- desvio = km extras ate o CENTRO do municipio (OSRM/OpenStreetMap, 08/12/2026). no_trajeto = rodovia da rota cruza o municipio.

CREATE TEMP TABLE rota AS SELECT *, veic*km*freq km_mes, veic*freq viagens, km/cons l_viagem, veic*km*freq/cons l_mes
FROM (VALUES (1,7,220,22,6.0::DOUBLE),(2,10,660,12,3.6),(3,4,840,10,2.3),(4,4,1180,8,2.4)) t(rota,veic,km,freq,cons);
CREATE TEMP TABLE ref AS SELECT 6.95::DOUBLE p;
CREATE TEMP VIEW ms AS SELECT * FROM read_csv('data/processed/preco_semestral_municipio.csv', delim=';', header=true) WHERE produto='Diesel S10';
CREATE TEMP VIEW mm AS SELECT * FROM read_csv('data/processed/preco_mensal_municipio.csv', delim=';', header=true) WHERE produto='Diesel S10';

.print == 1. EXPOSICAO
SELECT rota, veic, km_mes, cons, round(l_viagem,1) l_viagem, round(l_mes,2) l_mes, round(l_mes*p,2) custo_mes, round(100*l_mes/sum(l_mes) OVER(),1) pct, round(l_viagem*p,2) custo_viagem FROM rota, ref ORDER BY rota;
SELECT round(sum(l_mes),2) litros, round(sum(l_mes)*max(p),2) mes, round(57989*max(p),2) mes_litros_informados, round(12*sum(l_mes)*max(p),2) ano, round(sum(l_mes)*(max(p)-6.2),2) a_mais_que_620, round(sum(l_mes)*0.10,2) cada_10c FROM rota, ref;
WITH g AS (SELECT max(preco_medio) FILTER (ano_mes='2026-02') fev, max(preco_medio) FILTER (ano_mes='2026-03') mar, max(preco_medio) FILTER (ano_mes='2026-10') outu FROM mm WHERE municipio='GUARULHOS'), l AS (SELECT sum(l_mes) l FROM rota)
SELECT round(fev,3) fev, round(mar,3) mar, round(mar-fev,3) salto, round((mar-fev)*l,2) salto_reais_mes, round(outu,3) outu, round((outu-p)*l,2) out_vs_695_mes FROM g,l,ref;
SELECT semestre, round(preco_medio,4) guarulhos FROM ms WHERE municipio='GUARULHOS' AND semestre IN ('2S2025','1S2026','2S2026') ORDER BY right(semestre,4)||left(semestre,1);

.print == 2. MUNICIPIOS x R$ 6,95 (2S2026), volume de uma viagem, com e sem desvio ao centro
CREATE TEMP TABLE loc AS SELECT * FROM (VALUES (1,'SP','CAMPINAS',0.0::DOUBLE),(1,'SP','HORTOLANDIA',40.2),(1,'SP','SUZANO',73.8),
 (2,'SP','LIMEIRA',5.5),(2,'SP','LEME',2.7),(2,'SP','RIBEIRAO PRETO',0.0),(3,'SP','ITAPECERICA DA SERRA',5.2),(3,'PR','COLOMBO',22.5),(3,'PR','ARAUCARIA',57.5),(3,'PR','CURITIBA',0.0),
 (4,'SP','ATIBAIA',NULL),(4,'MG','TRES CORACOES',NULL),(4,'MG','BETIM',2.8),(4,'MG','CONTAGEM',6.9),(4,'MG','BELO HORIZONTE',0.0)) t(rota,uf,mun,dk);
SELECT l.rota, mun, round(preco_medio,3) preco, round(p-preco_medio,4) ganho_l, postos, round(l_viagem*(p-preco_medio),2) bruta, dk, round(dk/cons*preco_medio,2) custo_desvio, round(l_viagem*(p-preco_medio)-dk/cons*preco_medio,2) liq_com_desvio, round(l_viagem*(p-preco_medio)*viagens,2) mes_sem_desvio FROM loc l JOIN rota USING(rota) JOIN ms ON uf_sigla=uf AND municipio=mun AND semestre='2S2026', ref ORDER BY 1,2;
.print == 2b. precos mensais jul-out/2026
SELECT mun, string_agg(printf('%.3f',preco_medio),' ' ORDER BY ano_mes) jul_ago_set_out FROM loc JOIN mm ON uf_sigla=uf AND municipio=mun WHERE ano_mes>='2026-07' GROUP BY 1 ORDER BY 1;

.print == 3. ROTA 4: CONTAGEM E BETIM, por parcela do volume, sem desvio e com desvio ao centro
SELECT mun, f parcela, round(l_viagem*f,1) litros, round(p-preco_medio,4) ganho_l, round(l_viagem*f*(p-preco_medio),2) viagem, round(l_viagem*f*(p-preco_medio)*viagens,2) mes, round(12*l_viagem*f*(p-preco_medio)*viagens,2) ano, round(dk/cons*preco_medio,2) desvio, round(l_viagem*f*(p-preco_medio)-dk/cons*preco_medio,2) viagem_cd, round((l_viagem*f*(p-preco_medio)-dk/cons*preco_medio)*viagens,2) mes_cd, round(12*(l_viagem*f*(p-preco_medio)-dk/cons*preco_medio)*viagens,2) ano_cd, round(l_viagem*f*(p-preco_medio)*cons/preco_medio,1) limite_km FROM loc JOIN rota USING(rota) JOIN ms ON uf_sigla=uf AND municipio=mun AND semestre='2S2026', ref, (VALUES (0.5::DOUBLE),(1.0)) x(f) WHERE mun IN ('CONTAGEM','BETIM') ORDER BY 1 DESC,2;
.print == 3b. piso: preco de outubro/2026 contra R$ 6,95 fixo
SELECT mun, round(preco_medio,4) outubro, round(p-preco_medio,4) ganho_l, round(l_viagem*(p-preco_medio),2) viagem, round(l_mes*(p-preco_medio),2) mes FROM loc JOIN rota USING(rota) JOIN mm ON uf_sigla=uf AND municipio=mun AND ano_mes='2026-10', ref WHERE mun IN ('CONTAGEM','BETIM');

.print == 4. ROTA 2 e 3: completar meia viagem no destino x alternativa
CREATE TEMP VIEW q AS SELECT municipio m, preco_medio v FROM ms WHERE semestre='2S2026' AND ((uf_sigla='SP' AND municipio IN ('LIMEIRA','LEME','RIBEIRAO PRETO')) OR (uf_sigla='PR' AND municipio='CURITIBA'));
WITH c AS (SELECT 2 rota,'Limeira em vez de Ribeirao Preto' caso,(SELECT v FROM q WHERE m='RIBEIRAO PRETO')-(SELECT v FROM q WHERE m='LIMEIRA') d, (SELECT v FROM q WHERE m='LIMEIRA') pa, 5.5 dk
 UNION ALL SELECT 2,'Leme em vez de Ribeirao Preto',(SELECT v FROM q WHERE m='RIBEIRAO PRETO')-(SELECT v FROM q WHERE m='LEME'),(SELECT v FROM q WHERE m='LEME'),2.7
 UNION ALL SELECT 2,'Origem 6,95 em vez de Ribeirao Preto',(SELECT v FROM q WHERE m='RIBEIRAO PRETO')-6.95,6.95,0
 UNION ALL SELECT 3,'Origem 6,95 em vez de Curitiba',(SELECT v FROM q WHERE m='CURITIBA')-6.95,6.95,0)
SELECT c.rota, caso, round(d,4) dif_l, round(l_viagem/2,1) litros, round(100*d,2) por_100l, round(l_viagem/2*d,2) viagem, round(l_viagem/2*d*viagens,2) mes, round(12*l_viagem/2*d*viagens,2) ano, round(dk/cons*pa,2) desvio_centro, round((l_viagem/2*d-dk/cons*pa)*viagens,2) mes_com_desvio, round(12*(l_viagem/2*d-dk/cons*pa)*viagens,2) ano_com_desvio, round(l_viagem/2*d*cons/pa,1) limite_km FROM c JOIN rota USING(rota);

.print == 5. PERSISTENCIA: pares de municipios, nov/2025-out/2026 e toda a serie
WITH pares(uf1,caro,uf2,barato) AS (VALUES ('SP','GUARULHOS','MG','CONTAGEM'),('SP','GUARULHOS','MG','BETIM'),('SP','RIBEIRAO PRETO','SP','LIMEIRA'),('SP','RIBEIRAO PRETO','SP','LEME'),('PR','CURITIBA','SP','GUARULHOS'),('SP','RIBEIRAO PRETO','SP','GUARULHOS')),
d AS (SELECT caro, barato, a.ano_mes, a.preco_medio-b.preco_medio d FROM pares JOIN mm a ON a.uf_sigla=uf1 AND a.municipio=caro JOIN mm b ON b.uf_sigla=uf2 AND b.municipio=barato AND b.ano_mes=a.ano_mes)
SELECT caro, barato, count(*) FILTER (ano_mes>='2025-11') n12, count(*) FILTER (ano_mes>='2025-11' AND d>0) favor12, round(min(d) FILTER (ano_mes>='2025-11'),3) pior12, round(avg(d) FILTER (ano_mes>='2025-11'),3) media12, count(*) n, count(*) FILTER (d>0) favor, round(max(d) FILTER (ano_mes='2026-10'),3) out26 FROM d GROUP BY ALL;
