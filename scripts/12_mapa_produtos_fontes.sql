-- Mapa de produtos por fonte, recorte out/2021-out/2026 (somente leitura; nao integra bases).
-- Executar da raiz: duckdb -no-agent -c ".read scripts/12_mapa_produtos_fontes.sql"
.mode box
.maxrows 120
CREATE OR REPLACE TEMP TABLE simp AS
SELECT "Ano","Mês","Código do Produto" cod,"Nome do Produto" nome,"Descrição do Produto" descr,"Mercado Destinatário" mercado,
       try_cast(replace("Quantidade de Produto (mil m³)",',','.') AS DOUBLE)*1000 m3
FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Historico_2018_a_2023.csv', delim=';', header=true, all_varchar=true, encoding='utf-8')
WHERE CAST("Ano" AS INT)*100+CAST("Mês" AS INT) >= 202110
UNION ALL
SELECT "Ano","Mês","Código do Produto","Nome do Produto","Descrição do Produto","Mercado Destinatário",
       try_cast(replace("Quantidade de Produto (mil m³)",',','.') AS DOUBLE)*1000
FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Atual.csv', delim=';', header=true, all_varchar=true, encoding='latin-1');

SELECT '=== SIMP: todos os produtos do liquidos.zip (recorte) x mercado ===';
COPY (SELECT nome, cod, descr,
        round(sum(m3) FILTER (WHERE mercado LIKE 'POSTO DE COMBUST%')) m3_postos,
        round(sum(m3) FILTER (WHERE mercado = 'TRR')) m3_trr,
        round(sum(m3) FILTER (WHERE mercado = 'TRRNI')) m3_trrni,
        round(sum(m3) FILTER (WHERE mercado = 'CONSUMIDOR FINAL')) m3_cons_final,
        round(sum(m3)) m3_total
      FROM simp GROUP BY ALL ORDER BY nome, m3_total DESC)
TO 'docs/validacao/mapa_produtos_simp_por_mercado.csv' (HEADER, DELIMITER ';');
SELECT * FROM read_csv('docs/validacao/mapa_produtos_simp_por_mercado.csv', delim=';', header=true);

SELECT '=== termos de aviacao em todas as fontes baixadas ===';
SELECT 'SIMP liquidos' fonte, count(*) n FROM simp WHERE upper(nome||' '||coalesce(descr,'')) SIMILAR TO '.*(AVIA|QAV|QUEROSENE|JET|GAV).*'
UNION ALL SELECT 'LPC', count(*) FROM read_csv('data/raw/lpc/mensal/*/*', delim=';', header=true, all_varchar=true) WHERE upper("Produto") SIMILAR TO '.*(AVIA|QAV|QUEROSENE|JET|GAV).*'
UNION ALL SELECT 'Segmento', count(*) FROM read_csv('data/raw/simp/segmento/vendas-combustiveis-segmento-m3.csv', delim=';', header=true, all_varchar=true) WHERE upper("PRODUTO") SIMILAR TO '.*(AVIA|QAV|QUEROSENE|JET|GAV).*'
UNION ALL SELECT 'Diesel por tipo', count(*) FROM read_csv('data/raw/diesel_tipo/vendas-oleo-diesel-tipo-m3-2013-2025.csv', delim=';', header=true, all_varchar=true) WHERE upper("PRODUTO") SIMILAR TO '.*(AVIA|QAV|QUEROSENE|JET|GAV).*';

SELECT '=== LPC: produtos e unidades (recorte, mensais) ===';
SELECT "Produto", "Unidade de Medida", count(*) n FROM read_csv('data/raw/lpc/mensal/*/*', delim=';', header=true, all_varchar=true) WHERE "Produto" IS NOT NULL GROUP BY ALL ORDER BY 1;
