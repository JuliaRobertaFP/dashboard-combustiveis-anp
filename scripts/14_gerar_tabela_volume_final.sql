-- Tabela FINAL de volume destinado aos postos revendedores (especificacao v2, decisoes D01-D11).
-- Fonte unica: data/raw/simp/segmento/vendas-combustiveis-segmento-m3.csv, SEGMENTO = POSTO REVENDEDOR,
-- produtos GASOLINA C e ETANOL HIDRATADO. Recorte 2021-10 a 2026-10. Nenhuma imputacao.
-- Executar da raiz: duckdb -no-agent -c ".read scripts/14_gerar_tabela_volume_final.sql"
.mode box
.maxrows 80

-- ---------- referencias ----------
CREATE OR REPLACE TEMP TABLE uf AS
SELECT sigla, id::INT AS uf_codigo_ibge, upper(nome) AS nome_up, nome AS uf_nome, regiao.nome AS regiao
FROM read_json('data/raw/ibge/localidades_estados_ibge.json');
CREATE OR REPLACE TEMP TABLE malha AS
SELECT CAST(codarea AS INT) AS codarea  -- o DuckDB le o GeoJSON ja expandido por feature
FROM read_json('data/raw/ibge/malha_uf_br_ibge.geojson', maximum_object_size=200000000);

CREATE OR REPLACE TEMP TABLE semestres AS
SELECT * FROM (VALUES
 ('2S2021',1,DATE '2021-10-01',DATE '2021-12-01',3,'Parcial (3 meses)',NULL),
 ('1S2022',2,DATE '2022-01-01',DATE '2022-06-01',6,'Completo','2S2021'),
 ('2S2022',3,DATE '2022-07-01',DATE '2022-12-01',6,'Completo','1S2022'),
 ('1S2023',4,DATE '2023-01-01',DATE '2023-06-01',6,'Completo','2S2022'),
 ('2S2023',5,DATE '2023-07-01',DATE '2023-12-01',6,'Completo','1S2023'),
 ('1S2024',6,DATE '2024-01-01',DATE '2024-06-01',6,'Completo','2S2023'),
 ('2S2024',7,DATE '2024-07-01',DATE '2024-12-01',6,'Completo','1S2024'),
 ('1S2025',8,DATE '2025-01-01',DATE '2025-06-01',6,'Completo','2S2024'),
 ('2S2025',9,DATE '2025-07-01',DATE '2025-12-01',6,'Completo','1S2025'),
 ('1S2026',10,DATE '2026-01-01',DATE '2026-06-01',6,'Completo','2S2025'),
 ('2S2026',11,DATE '2026-07-01',DATE '2026-10-01',4,'Parcial (4 meses)','1S2026')
) t(semestre, semestre_ordem, mes_inicio, mes_fim, meses_previstos, situacao, semestre_anterior);

-- ---------- fonte bruta ----------
CREATE OR REPLACE TEMP TABLE bruto AS
SELECT "ANO" AS ano_txt, "MÊS" AS mes_txt,"UNIDADE DA FEDERAÇÃO" AS uf_txt,
       "SEGMENTO" AS segmento, "PRODUTO" AS produto_original, "VENDAS" AS vendas_txt
FROM read_csv('data/raw/simp/segmento/vendas-combustiveis-segmento-m3.csv', delim=';', header=true, all_varchar=true);

-- ---------- tabela mensal x UF ----------
CREATE OR REPLACE TEMP TABLE mensal AS
SELECT make_date(CAST(b.ano_txt AS INT), list_position(['JAN','FEV','MAR','ABR','MAI','JUN','JUL','AGO','SET','OUT','NOV','DEZ'], b.mes_txt), 1) AS mes_ref,
       u.uf_codigo_ibge, u.sigla AS uf_sigla, u.uf_nome, u.regiao,
       CASE b.produto_original WHEN 'GASOLINA C' THEN 'Gasolina C' WHEN 'ETANOL HIDRATADO' THEN 'Etanol hidratado' END AS produto,
       b.produto_original, b.segmento, b.vendas_txt AS volume_m3_texto_original,
       CAST(replace(b.vendas_txt, ',', '.') AS DECIMAL(18,3)) AS volume_m3
FROM bruto b LEFT JOIN uf u ON u.nome_up = b.uf_txt
WHERE b.segmento = 'POSTO REVENDEDOR' AND b.produto_original IN ('GASOLINA C', 'ETANOL HIDRATADO');

CREATE OR REPLACE TEMP TABLE final_mensal AS
SELECT strftime(m.mes_ref, '%Y-%m') AS ano_mes, year(m.mes_ref) AS ano, month(m.mes_ref) AS mes,
       s.semestre, s.semestre_ordem, s.situacao AS situacao_semestre,
       m.uf_codigo_ibge, m.uf_sigla, m.uf_nome, m.regiao,
       m.produto, m.produto_original, m.segmento,
       m.volume_m3, round(m.volume_m3 / 1000, 6) AS volume_milhoes_litros,
       CASE WHEN m.volume_m3 < 0 THEN 'Saldo líquido negativo registrado na fonte — causa não confirmada.' END AS anotacao_qualidade,
       'ANP - Vendas de combustíveis por segmento' AS fonte,
       'vendas-combustiveis-segmento-m3.csv' AS arquivo_fonte
FROM mensal m JOIN semestres s ON m.mes_ref BETWEEN s.mes_inicio AND s.mes_fim;

COPY (SELECT * FROM final_mensal ORDER BY ano_mes, uf_codigo_ibge, produto)
TO 'data/processed/volume_revenda_mensal_uf.csv' (HEADER, DELIMITER ';');

-- ---------- agregacoes semestrais (UF e Brasil) ----------
CREATE OR REPLACE TEMP TABLE sem_uf AS
SELECT semestre, semestre_ordem, uf_codigo_ibge, uf_sigla, uf_nome, regiao, produto,
       count(*) AS meses_com_dado, sum(volume_m3) AS volume_m3
FROM final_mensal GROUP BY ALL;
CREATE OR REPLACE TEMP TABLE sem_br AS
SELECT semestre, semestre_ordem, produto, count(DISTINCT ano_mes) AS meses_com_dado, count(DISTINCT uf_sigla) AS ufs, sum(volume_m3) AS volume_m3
FROM final_mensal GROUP BY ALL;

-- variacao: so semestre completo contra o completo imediatamente anterior
COPY (
SELECT a.semestre, a.semestre_ordem, s.mes_inicio, s.mes_fim, s.meses_previstos, a.meses_com_dado, s.situacao AS situacao_semestre,
       a.uf_codigo_ibge, a.uf_sigla, a.uf_nome, a.regiao, a.produto,
       a.volume_m3, round(a.volume_m3/1000, 6) AS volume_milhoes_litros,
       CASE WHEN s.meses_previstos = 6 AND a.meses_com_dado = 6 AND p.meses_com_dado = 6 AND ps.meses_previstos = 6
            THEN round(100*(a.volume_m3/p.volume_m3 - 1), 4) END AS variacao_pct_semestre_anterior,
       CASE WHEN s.meses_previstos = 6 AND a.meses_com_dado = 6 AND p.meses_com_dado = 6 AND ps.meses_previstos = 6
            THEN 'Calculada' ELSE 'Variação não comparável' END AS situacao_variacao
FROM sem_uf a JOIN semestres s USING (semestre)
LEFT JOIN semestres ps ON ps.semestre = s.semestre_anterior
LEFT JOIN sem_uf p ON p.semestre = s.semestre_anterior AND p.uf_sigla = a.uf_sigla AND p.produto = a.produto
ORDER BY a.semestre_ordem, a.uf_codigo_ibge, a.produto)
TO 'data/processed/volume_revenda_semestral_uf.csv' (HEADER, DELIMITER ';');

COPY (
SELECT a.semestre, a.semestre_ordem, s.mes_inicio, s.mes_fim, s.meses_previstos, a.meses_com_dado, a.ufs, s.situacao AS situacao_semestre,
       a.produto, a.volume_m3, round(a.volume_m3/1000, 6) AS volume_milhoes_litros,
       CASE WHEN s.meses_previstos = 6 AND a.meses_com_dado = 6 AND p.meses_com_dado = 6 AND ps.meses_previstos = 6
            THEN round(100*(a.volume_m3/p.volume_m3 - 1), 4) END AS variacao_pct_semestre_anterior,
       CASE WHEN s.meses_previstos = 6 AND a.meses_com_dado = 6 AND p.meses_com_dado = 6 AND ps.meses_previstos = 6
            THEN 'Calculada' ELSE 'Variação não comparável' END AS situacao_variacao
FROM sem_br a JOIN semestres s USING (semestre)
LEFT JOIN semestres ps ON ps.semestre = s.semestre_anterior
LEFT JOIN sem_br p ON p.semestre = s.semestre_anterior AND p.produto = a.produto
ORDER BY a.produto, a.semestre_ordem)
TO 'data/processed/volume_revenda_semestral_brasil.csv' (HEADER, DELIMITER ';');

-- ---------- log de qualidade: saldos negativos em todas as fontes de volume baixadas ----------
CREATE OR REPLACE TEMP TABLE simp_neg AS
SELECT 'SIMP liquidos (complementar)' AS fonte, 'Liquidos_Vendas_Historico_2018_a_2023.csv' AS arquivo,
       printf('%04d-%02d', CAST("Ano" AS INT), CAST("Mês" AS INT)) AS ano_mes, "UF Destino" AS uf, "Mercado Destinatário" AS segmento_ou_mercado,
       "Nome do Produto" AS produto, "Código do Produto" AS codigo_produto, "Agente Regulado" AS agente,
       "Quantidade de Produto (mil m³)" AS valor_original_texto, 'mil m3' AS unidade_original,
       try_cast(replace("Quantidade de Produto (mil m³)", ',', '.') AS DOUBLE)*1000 AS valor_m3
FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Historico_2018_a_2023.csv', delim=';', header=true, all_varchar=true, encoding='utf-8')
WHERE CAST("Ano" AS INT)*100 + CAST("Mês" AS INT) >= 202110
UNION ALL
SELECT 'SIMP liquidos (complementar)', 'Liquidos_Vendas_Atual.csv',
       printf('%04d-%02d', CAST("Ano" AS INT), CAST("Mês" AS INT)), "UF Destino", "Mercado Destinatário",
       "Nome do Produto", "Código do Produto", "Agente Regulado",
       "Quantidade de Produto (mil m³)", 'mil m3',
       try_cast(replace("Quantidade de Produto (mil m³)", ',', '.') AS DOUBLE)*1000
FROM read_csv('data/extracted/simp/liquidos/Liquidos_Vendas_Atual.csv', delim=';', header=true, all_varchar=true, encoding='latin-1');

COPY (
SELECT x.*,
       CASE WHEN fonte LIKE 'Vendas por segmento%' AND segmento_ou_mercado = 'POSTO REVENDEDOR' AND produto IN ('GASOLINA C','ETANOL HIDRATADO')
                 AND ano_mes BETWEEN '2021-10' AND '2026-10' THEN 'sim' ELSE 'não' END AS afeta_tabela_final,
       'mantido como publicado' AS tratamento,
       'Saldo líquido negativo registrado na fonte — causa não confirmada.' AS anotacao
FROM (
  SELECT 'Vendas por segmento (fonte principal)' AS fonte, 'vendas-combustiveis-segmento-m3.csv' AS arquivo,
         printf('%04d-%02d', CAST(ano_txt AS INT), list_position(['JAN','FEV','MAR','ABR','MAI','JUN','JUL','AGO','SET','OUT','NOV','DEZ'], mes_txt)) AS ano_mes,
         uf_txt AS uf, segmento AS segmento_ou_mercado, produto_original AS produto, NULL AS codigo_produto, NULL AS agente,
         vendas_txt AS valor_original_texto, 'm3' AS unidade_original, CAST(replace(vendas_txt, ',', '.') AS DOUBLE) AS valor_m3,
         'arquivo completo (2012-2026)' AS escopo_verificado
  FROM bruto WHERE CAST(replace(vendas_txt, ',', '.') AS DOUBLE) < 0
  UNION ALL
  SELECT *, 'recorte out/2021-out/2026' FROM simp_neg WHERE valor_m3 < 0
  UNION ALL
  SELECT 'Diesel por tipo (fora do escopo)', 'vendas-oleo-diesel-tipo-m3-2013-2025.csv',
         printf('%04d-%02d', CAST("ANO" AS INT), list_position(['JAN','FEV','MAR','ABR','MAI','JUN','JUL','AGO','SET','OUT','NOV','DEZ'], "MÊS")),
         "UNIDADE DA FEDERAÇÃO", NULL, "PRODUTO", NULL, NULL, "VENDAS", 'm3', CAST(replace("VENDAS", ',', '.') AS DOUBLE),
         'arquivo completo (2013-2026)'
  FROM read_csv('data/raw/diesel_tipo/vendas-oleo-diesel-tipo-m3-2013-2025.csv', delim=';', header=true, all_varchar=true)
  WHERE try_cast(replace("VENDAS", ',', '.') AS DOUBLE) < 0
) x
ORDER BY fonte, ano_mes)
TO 'data/processed/qualidade/negativos_fontes.csv' (HEADER, DELIMITER ';');
