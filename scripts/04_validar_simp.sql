-- Validacao do SIMP (liquidos.zip). Somente leitura das copias extraidas.
-- Executar da raiz: duckdb -no-agent -c ".read scripts/04_validar_simp.sql"
.maxrows 300
CREATE OR REPLACE TEMP TABLE vendas AS
SELECT 'Vendas_Historico_2007_a_2017' AS arq, * FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Historico_2007_a_2017.csv', delim=';', header=true, all_varchar=true, encoding='latin-1')
UNION ALL BY NAME
SELECT 'Vendas_Historico_2018_a_2023' AS arq, * FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Historico_2018_a_2023.csv', delim=';', header=true, all_varchar=true, encoding='utf-8')
UNION ALL BY NAME
SELECT 'Vendas_Atual' AS arq, * FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Atual.csv', delim=';', header=true, all_varchar=true, encoding='latin-1');

CREATE OR REPLACE TEMP TABLE v AS
SELECT *, try_cast("Ano" AS INT)*100 + try_cast("Mês" AS INT) AS ym,
       try_cast(replace("Quantidade de Produto (mil m³)", ',', '.') AS DOUBLE) AS qtd
FROM vendas;

-- Perfil por arquivo
COPY (SELECT arq, count(*) linhas, min(ym) inicio, max(ym) fim,
       count(DISTINCT ym) meses, count(*) FILTER (WHERE qtd IS NULL) qtd_nao_numerica,
       count(*) FILTER (WHERE qtd < 0) qtd_negativa, count(DISTINCT "UF Destino") ufs_destino
FROM v GROUP BY arq ORDER BY inicio) TO 'docs/validacao/simp_perfil_por_arquivo.csv' (HEADER, DELIMITER ';');
SELECT * FROM read_csv('docs/validacao/simp_perfil_por_arquivo.csv', delim=';', header=true);

-- Sobreposicao de meses entre arquivos
SELECT ym AS anomes, string_agg(DISTINCT arq, ' | ') arquivos FROM v GROUP BY 1 HAVING count(DISTINCT arq) > 1 ORDER BY 1;

-- Mercados destinatarios (recorte out/2021-out/2026)
COPY (SELECT "Mercado Destinatário" AS mercado, count(*) linhas, round(sum(qtd),1) mil_m3,
       min(ym) inicio, max(ym) fim
FROM v WHERE ym BETWEEN 202110 AND 202610 GROUP BY 1 ORDER BY mil_m3 DESC)
TO 'docs/validacao/simp_mercados_destinatarios.csv' (HEADER, DELIMITER ';');
SELECT * FROM read_csv('docs/validacao/simp_mercados_destinatarios.csv', delim=';', header=true);

-- Produtos (recorte)
COPY (SELECT "Código do Produto" cod, "Nome do Produto" nome, "Descrição do Produto" descricao, count(*) linhas,
       round(sum(qtd),1) mil_m3, min(ym) inicio, max(ym) fim
FROM v WHERE ym BETWEEN 202110 AND 202610 GROUP BY ALL ORDER BY mil_m3 DESC)
TO 'docs/validacao/simp_produtos.csv' (HEADER, DELIMITER ';');
SELECT * FROM read_csv('docs/validacao/simp_produtos.csv', delim=';', header=true);

-- Meses do recorte ausentes
SELECT strftime(m, '%Y-%m') AS mes_ausente FROM range(DATE '2021-10-01', DATE '2026-11-01', INTERVAL 1 MONTH) r(m)
WHERE (year(m)*100+month(m)) NOT IN (SELECT DISTINCT ym FROM v);
