-- Validacao do arquivo "Vendas de oleo diesel por tipo" (somente leitura; nao integra nenhuma base).
-- Executar da raiz: duckdb -no-agent -c ".read scripts/11_validar_diesel_tipo.sql"
.mode box
.maxrows 80
CREATE OR REPLACE TEMP TABLE dt AS
SELECT CAST("ANO" AS INT)*100 + list_position(['JAN','FEV','MAR','ABR','MAI','JUN','JUL','AGO','SET','OUT','NOV','DEZ'], "MÊS") AS ym,
       "MÊS" AS mes_txt, "GRANDE REGIÃO" AS regiao, "UNIDADE DA FEDERAÇÃO" AS uf, "PRODUTO" AS produto,
       try_cast(replace("VENDAS", ',', '.') AS DOUBLE) AS m3, "VENDAS" AS vendas_txt
FROM read_csv('data/raw/diesel_tipo/vendas-oleo-diesel-tipo-m3-2013-2025.csv', delim=';', header=true, all_varchar=true);
SELECT 'colunas' AS item, string_agg(column_name, ' | ') AS valor FROM (DESCRIBE SELECT * FROM read_csv('data/raw/diesel_tipo/vendas-oleo-diesel-tipo-m3-2013-2025.csv', delim=';', header=true, all_varchar=true));
SELECT count(*) linhas, min(ym) inicio, max(ym) fim, count(DISTINCT ym) meses, count(DISTINCT uf) ufs,
       count(*) FILTER (WHERE ym % 100 = 0) mes_nao_mapeado, count(*) FILTER (WHERE m3 IS NULL) vendas_nao_numericas, count(*) FILTER (WHERE m3 < 0) negativos
FROM dt;
SELECT produto, count(*) linhas, min(ym) inicio, max(ym) fim, round(sum(m3) FILTER (WHERE ym BETWEEN 202110 AND 202610)) m3_recorte FROM dt GROUP BY 1 ORDER BY 1;
-- meses do recorte presentes, por produto
SELECT produto, count(DISTINCT ym) meses_recorte, count(DISTINCT uf) ufs FROM dt WHERE ym BETWEEN 202110 AND 202610 GROUP BY 1;
-- Comparacao (so diagnostico) com o total de oleo diesel de TODOS os segmentos do arquivo de segmento, recorte
WITH seg AS (SELECT CAST("ANO" AS INT)*100 + list_position(['JAN','FEV','MAR','ABR','MAI','JUN','JUL','AGO','SET','OUT','NOV','DEZ'], "MÊS") ym,
                    "UNIDADE DA FEDERAÇÃO" uf, sum(CAST(replace("VENDAS",',','.') AS DOUBLE)) m3_todos_seg
             FROM read_csv('data/raw/simp/segmento/vendas-combustiveis-segmento-m3.csv', delim=';', header=true, all_varchar=true)
             WHERE "PRODUTO"='ÓLEO DIESEL' GROUP BY ALL),
     tipo AS (SELECT ym, uf, sum(m3) m3_todos_tipos FROM dt GROUP BY ALL)
SELECT round(sum(m3_todos_seg)) seg_total_3_segmentos, round(sum(m3_todos_tipos)) tipo_total_todos_tipos,
       round(100*(sum(m3_todos_tipos)/sum(m3_todos_seg)-1),3) dif_pct,
       count(*) FILTER (WHERE abs(m3_todos_seg-m3_todos_tipos)<0.5) celulas_iguais, count(*) celulas
FROM seg JOIN tipo USING (ym, uf) WHERE ym BETWEEN 202110 AND 202610;
