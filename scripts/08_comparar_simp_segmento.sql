-- Validacao numerica: SIMP (liquidos.zip, Mercado Destinatario) x Vendas por segmento (vendas-combustiveis-segmento-m3.csv)
-- Executar da raiz: duckdb -no-agent -c ".read scripts/08_comparar_simp_segmento.sql"
-- Unidades: SIMP em mil m3 (x1000 -> m3); segmento em m3. UF: sigla (SIMP) x nome (segmento) via IBGE.
-- Escopos de produto testados no SIMP:
--   TODOS : todas as descricoes de "Gasolina C", "Diesel B", "Etanol Hidratado"
--   AUTO  : so automotivos (gasolina C comum/aditivada/premium/premium aditivada; diesel B S10/S500 comum/aditivado; etanol comum/aditivado)
.maxrows 120
CREATE OR REPLACE TEMP TABLE uf AS
SELECT sigla, upper(nome) AS nome FROM read_json('data/raw/ibge/localidades_estados_ibge.json');

CREATE OR REPLACE TEMP TABLE simp AS
SELECT * FROM (
  SELECT "Ano","Mês","Código do Produto","Nome do Produto","UF Destino","Mercado Destinatário","Quantidade de Produto (mil m³)" FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Historico_2007_a_2017.csv', delim=';', header=true, all_varchar=true, encoding='latin-1')
  UNION ALL
  SELECT "Ano","Mês","Código do Produto","Nome do Produto","UF Destino","Mercado Destinatário","Quantidade de Produto (mil m³)" FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Historico_2018_a_2023.csv', delim=';', header=true, all_varchar=true, encoding='utf-8')
  UNION ALL
  SELECT "Ano","Mês","Código do Produto","Nome do Produto","UF Destino","Mercado Destinatário","Quantidade de Produto (mil m³)" FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Atual.csv', delim=';', header=true, all_varchar=true, encoding='latin-1'));

CREATE OR REPLACE TEMP TABLE simp2 AS
SELECT CAST("Ano" AS INT)*100 + CAST("Mês" AS INT) AS ym,
       "UF Destino" AS sigla,
       CASE "Nome do Produto" WHEN 'Gasolina C' THEN 'GASOLINA C' WHEN 'Diesel B' THEN 'ÓLEO DIESEL' WHEN 'Etanol Hidratado' THEN 'ETANOL HIDRATADO' END AS produto,
       CASE WHEN "Mercado Destinatário" LIKE 'POSTO DE COMBUST%' THEN 'POSTO REVENDEDOR'
            WHEN "Mercado Destinatário" = 'TRR' THEN 'TRR' WHEN "Mercado Destinatário" = 'TRRNI' THEN 'TRRNI'
            WHEN "Mercado Destinatário" = 'CONSUMIDOR FINAL' THEN 'CONSUMIDOR FINAL' ELSE "Mercado Destinatário" END AS segmento,
       "Código do Produto" IN ('320102001','320102002','320102003','320102005','820101034','820101033','820101012','820101013','810101001','810101002') AS auto,
       try_cast(replace("Quantidade de Produto (mil m³)", ',', '.') AS DOUBLE) * 1000 AS m3
FROM simp WHERE "Nome do Produto" IN ('Gasolina C','Diesel B','Etanol Hidratado');

CREATE OR REPLACE TEMP TABLE seg AS
SELECT CAST("ANO" AS INT)*100 + list_position(['JAN','FEV','MAR','ABR','MAI','JUN','JUL','AGO','SET','OUT','NOV','DEZ'], "MÊS") AS ym,
       u.sigla, "PRODUTO" AS produto, "SEGMENTO" AS segmento,
       CAST(replace("VENDAS", ',', '.') AS DOUBLE) AS m3
FROM read_csv('data/raw/simp/segmento/vendas-combustiveis-segmento-m3.csv', delim=';', header=true, all_varchar=true) s
LEFT JOIN uf u ON u.nome = s."UNIDADE DA FEDERAÇÃO";

-- 0. Checagens de mapeamento
SELECT 'UF do segmento sem sigla' AS checagem, count(*) AS n FROM seg WHERE sigla IS NULL
UNION ALL SELECT 'mes do segmento nao mapeado', count(*) FROM seg WHERE ym % 100 = 0
UNION ALL SELECT 'SIMP qtd nao numerica (3 produtos)', count(*) FROM simp2 WHERE m3 IS NULL;
SELECT 'periodo segmento' AS base, min(ym), max(ym), count(DISTINCT ym) FROM seg
UNION ALL SELECT 'periodo SIMP (3 produtos)', min(ym), max(ym), count(DISTINCT ym) FROM simp2;

-- 1. Celula mes x UF x produto x segmento, escopos TODOS e AUTO
CREATE OR REPLACE TEMP TABLE cmp AS
WITH a AS (SELECT ym, sigla, produto, segmento, sum(m3) AS simp_todos, sum(m3) FILTER (WHERE auto) AS simp_auto
           FROM simp2 GROUP BY ALL)
SELECT coalesce(s.ym,a.ym) ym, coalesce(s.sigla,a.sigla) sigla, coalesce(s.produto,a.produto) produto, coalesce(s.segmento,a.segmento) segmento,
       s.m3 AS seg_m3, a.simp_todos, coalesce(a.simp_auto,0) AS simp_auto
FROM seg s FULL OUTER JOIN a ON s.ym=a.ym AND s.sigla=a.sigla AND s.produto=a.produto AND s.segmento=a.segmento;

-- 2. Resumo por escopo e segmento no recorte out/2021-out/2026 e em todo o periodo comum 2012-01..2026-10
CREATE OR REPLACE MACRO resumo(ini, fim) AS TABLE
SELECT segmento,
  count(*) FILTER (WHERE seg_m3 IS NOT NULL) AS celulas_seg,
  count(*) FILTER (WHERE seg_m3 IS NULL) AS celulas_so_simp,
  round(sum(seg_m3)) AS seg_total_m3,
  round(sum(simp_todos)) AS simp_todos_m3, round(100*(sum(simp_todos)-sum(seg_m3))/sum(seg_m3),4) AS dif_pct_todos,
  round(sum(simp_auto)) AS simp_auto_m3,  round(100*(sum(simp_auto)-sum(seg_m3))/sum(seg_m3),4) AS dif_pct_auto,
  count(*) FILTER (WHERE abs(coalesce(simp_todos,0)-coalesce(seg_m3,0)) < 0.5) AS celulas_iguais_todos,
  count(*) FILTER (WHERE abs(simp_auto-coalesce(seg_m3,0)) < 0.5) AS celulas_iguais_auto
FROM cmp WHERE ym BETWEEN ini AND fim GROUP BY segmento ORDER BY segmento;
SELECT 'RECORTE 2021-10..2026-10' AS periodo; SELECT * FROM resumo(202110, 202610);
SELECT 'PERIODO COMUM 2012-01..2026-10' AS periodo; SELECT * FROM resumo(201201, 202610);

-- 3. Saidas para documentacao (Posto Revendedor, recorte, escopo AUTO e TODOS)
COPY (SELECT sigla, round(sum(seg_m3)) seg_m3, round(sum(simp_auto)) simp_auto_m3, round(sum(simp_auto)-sum(seg_m3)) dif_auto_m3,
        round(100*(sum(simp_auto)/sum(seg_m3)-1),3) dif_auto_pct, round(100*(sum(simp_todos)/sum(seg_m3)-1),3) dif_todos_pct,
        count(*) FILTER (WHERE abs(simp_auto-seg_m3)<0.5) celulas_iguais, count(*) celulas
      FROM cmp WHERE segmento='POSTO REVENDEDOR' AND ym BETWEEN 202110 AND 202610 GROUP BY 1 ORDER BY abs(dif_auto_pct) DESC)
TO 'docs/validacao/simp_x_segmento_posto_por_uf.csv' (HEADER, DELIMITER ';');
COPY (SELECT ym, produto, round(sum(seg_m3)) seg_m3, round(sum(simp_auto)) simp_auto_m3, round(sum(simp_auto)-sum(seg_m3)) dif_auto_m3,
        round(100*(sum(simp_auto)/sum(seg_m3)-1),3) dif_auto_pct, round(sum(simp_todos)) simp_todos_m3, round(100*(sum(simp_todos)/sum(seg_m3)-1),3) dif_todos_pct,
        count(*) FILTER (WHERE abs(simp_auto-seg_m3)<0.5) ufs_iguais
      FROM cmp WHERE segmento='POSTO REVENDEDOR' AND ym BETWEEN 202110 AND 202610 GROUP BY ALL ORDER BY ym, produto)
TO 'docs/validacao/simp_x_segmento_posto_por_mes_produto.csv' (HEADER, DELIMITER ';');
COPY (SELECT ym, sigla, produto, round(seg_m3,1) seg_m3, round(simp_auto,1) simp_auto_m3, round(simp_todos,1) simp_todos_m3,
        round(simp_auto-seg_m3,1) dif_auto_m3, round(100*(simp_auto-seg_m3)/nullif(seg_m3,0),3) dif_auto_pct
      FROM cmp WHERE segmento='POSTO REVENDEDOR' AND ym BETWEEN 202110 AND 202610 ORDER BY ym, sigla, produto)
TO 'docs/validacao/simp_x_segmento_posto_celulas.csv' (HEADER, DELIMITER ';');
