-- Investigacao de UF "NI" e de quantidades negativas (somente leitura; nao altera nem integra bases).
-- Executar da raiz: duckdb -no-agent -c ".read scripts/13_investigar_ni_negativos.sql"
.mode box
.maxrows 80
CREATE OR REPLACE TEMP TABLE ibge AS SELECT sigla, upper(nome) nome_up FROM read_json('data/raw/ibge/localidades_estados_ibge.json');

-- ===== 1. Arquivo de segmento (fonte do indicador principal) =====
CREATE OR REPLACE TEMP TABLE seg AS
SELECT CAST("ANO" AS INT)*100 + list_position(['JAN','FEV','MAR','ABR','MAI','JUN','JUL','AGO','SET','OUT','NOV','DEZ'], "MÊS") ym,
       "UNIDADE DA FEDERAÇÃO" uf, "SEGMENTO" segmento, "PRODUTO" produto, "VENDAS" vendas_txt,
       try_cast(replace("VENDAS", ',', '.') AS DOUBLE) m3
FROM read_csv('data/raw/simp/segmento/vendas-combustiveis-segmento-m3.csv', delim=';', header=true, all_varchar=true);
SELECT '=== segmento: UFs fora da lista IBGE ===' x;
SELECT DISTINCT uf FROM seg WHERE upper(uf) NOT IN (SELECT nome_up FROM ibge);
SELECT '=== segmento: perfil de valores ===' x;
SELECT count(DISTINCT uf) ufs, min(ym) inicio, max(ym) fim, count(*) linhas,
       count(*) FILTER (WHERE m3 < 0) negativos, count(*) FILTER (WHERE m3 = 0) zeros, count(*) FILTER (WHERE m3 IS NULL) nao_numericos
FROM seg;
SELECT '=== segmento: valores <= 0 ou nao numericos (todas as linhas) ===' x;
SELECT * FROM seg WHERE m3 <= 0 OR m3 IS NULL ORDER BY ym;

-- ===== 2. SIMP liquidos (fonte complementar) =====
CREATE OR REPLACE TEMP TABLE simp AS
SELECT CAST("Ano" AS INT)*100 + CAST("Mês" AS INT) ym, "Agente Regulado" agente, "Código do Produto" cod, "Nome do Produto" nome,
       "UF Origem" uf_origem, "UF Destino" uf_destino, "Mercado Destinatário" mercado,
       try_cast(replace("Quantidade de Produto (mil m³)", ',', '.') AS DOUBLE)*1000 m3, 'Historico_2018_a_2023' arq
FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Historico_2018_a_2023.csv', delim=';', header=true, all_varchar=true, encoding='utf-8')
WHERE CAST("Ano" AS INT)*100 + CAST("Mês" AS INT) >= 202110
UNION ALL
SELECT CAST("Ano" AS INT)*100 + CAST("Mês" AS INT), "Agente Regulado", "Código do Produto", "Nome do Produto",
       "UF Origem", "UF Destino", "Mercado Destinatário",
       try_cast(replace("Quantidade de Produto (mil m³)", ',', '.') AS DOUBLE)*1000, 'Atual'
FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Atual.csv', delim=';', header=true, all_varchar=true, encoding='latin-1');

SELECT '=== SIMP recorte: onde aparece NI ===' x;
SELECT count(*) FILTER (WHERE uf_origem = 'NI') ni_origem, count(*) FILTER (WHERE uf_destino = 'NI') ni_destino,
       count(*) FILTER (WHERE uf_origem = 'NI' AND uf_destino = 'NI') ni_ambas, count(*) linhas_recorte FROM simp;
SELECT '=== SIMP recorte: outros codigos de UF fora do IBGE ===' x;
SELECT 'origem' col, uf_origem uf, count(*) n FROM simp WHERE uf_origem NOT IN (SELECT sigla FROM ibge) GROUP BY ALL
UNION ALL SELECT 'destino', uf_destino, count(*) FROM simp WHERE uf_destino NOT IN (SELECT sigla FROM ibge) GROUP BY ALL;
SELECT '=== SIMP recorte: NI no destino por mercado e produto ===' x;
SELECT mercado, nome, count(*) linhas, round(sum(m3)) m3, min(ym) primeiro, max(ym) ultimo, count(DISTINCT agente) agentes
FROM simp WHERE uf_destino = 'NI' GROUP BY ALL ORDER BY m3 DESC;
SELECT '=== SIMP recorte: peso do NI no destino, mercados de posto, gasolina C e etanol hidratado ===' x;
SELECT CASE WHEN cod LIKE '3201%' THEN 'Gasolina C' ELSE 'Etanol hidratado' END produto,
       round(sum(m3) FILTER (WHERE uf_destino='NI')) m3_ni, round(sum(m3)) m3_total,
       round(100*sum(m3) FILTER (WHERE uf_destino='NI')/sum(m3), 4) pct_ni
FROM simp WHERE mercado LIKE 'POSTO DE COMBUST%' AND (cod LIKE '320102%' OR cod LIKE '810101%') GROUP BY 1;
SELECT '=== SIMP recorte: NI no destino por mes (todos os produtos) ===' x;
SELECT ym, count(*) linhas, round(sum(m3)) m3 FROM simp WHERE uf_destino='NI' GROUP BY 1 ORDER BY 1;

SELECT '=== SIMP recorte: negativos - perfil ===' x;
SELECT count(*) negativos, round(sum(m3)) m3_negativo, count(DISTINCT agente) agentes, min(ym) primeiro, max(ym) ultimo FROM simp WHERE m3 < 0;
SELECT '=== SIMP recorte: negativos por mercado e produto ===' x;
SELECT mercado, nome, count(*) n, round(sum(m3),1) m3, round(min(m3),1) mais_negativo FROM simp WHERE m3 < 0 GROUP BY ALL ORDER BY n DESC;
SELECT '=== SIMP recorte: negativos por arquivo e mes ===' x;
SELECT arq, ym, count(*) n, round(sum(m3),1) m3 FROM simp WHERE m3 < 0 GROUP BY ALL ORDER BY ym;
SELECT '=== SIMP recorte: negativos x mesma chave positiva no mesmo mes (estorno parcial?) ===' x;
WITH neg AS (SELECT * FROM simp WHERE m3 < 0),
     chave AS (SELECT ym, agente, cod, uf_origem, uf_destino, mercado, sum(m3) liquido, count(*) linhas,
                      sum(m3) FILTER (WHERE m3 > 0) positivo
               FROM simp GROUP BY ALL)
SELECT count(*) negativos,
       count(*) FILTER (WHERE c.linhas > 1) com_linha_positiva_mesma_chave,
       count(*) FILTER (WHERE c.liquido < 0) chave_liquida_negativa
FROM neg n JOIN chave c USING (ym, agente, cod, uf_origem, uf_destino, mercado);
SELECT '=== SIMP recorte: negativos x mesmo agente/produto/UF/mercado no mes anterior (estorno de mes anterior?) ===' x;
WITH neg AS (SELECT * FROM simp WHERE m3 < 0),
     mes AS (SELECT ym, agente, cod, uf_origem, uf_destino, mercado, sum(m3) m3 FROM simp GROUP BY ALL)
SELECT count(*) negativos,
       count(*) FILTER (WHERE p.m3 IS NOT NULL) com_venda_mes_anterior,
       count(*) FILTER (WHERE p.m3 >= -n.m3) venda_anterior_cobre_estorno
FROM neg n LEFT JOIN mes p ON p.agente=n.agente AND p.cod=n.cod AND p.uf_origem=n.uf_origem AND p.uf_destino=n.uf_destino AND p.mercado=n.mercado
     AND p.ym = CASE WHEN n.ym % 100 = 1 THEN n.ym - 89 ELSE n.ym - 1 END;
SELECT '=== SIMP recorte: celulas UF destino x mes x produto (posto, gasolina/etanol) que ficam negativas apos agregacao ===' x;
SELECT count(*) celulas_negativas FROM (
  SELECT ym, uf_destino, CASE WHEN cod LIKE '3201%' THEN 'G' ELSE 'E' END p, sum(m3) m3
  FROM simp WHERE mercado LIKE 'POSTO DE COMBUST%' AND (cod LIKE '320102%' OR cod LIKE '810101%') GROUP BY ALL) WHERE m3 < 0;

-- ===== 3. Diesel por tipo (fora do indicador; registro apenas) =====
SELECT '=== diesel por tipo: negativos ===' x;
SELECT "ANO","MÊS","UNIDADE DA FEDERAÇÃO","PRODUTO","VENDAS" FROM read_csv('data/raw/diesel_tipo/vendas-oleo-diesel-tipo-m3-2013-2025.csv', delim=';', header=true, all_varchar=true)
WHERE try_cast(replace("VENDAS", ',', '.') AS DOUBLE) < 0;
