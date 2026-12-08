-- PREVIA (nao definitiva) da tabela de volume no segmento de revenda.
-- Fonte unica: vendas-combustiveis-segmento-m3.csv, SEGMENTO = 'POSTO REVENDEDOR'. SIMP nao entra.
-- Produtos: Gasolina C e Etanol hidratado (decisao de 03/12/2026). Sem diesel, sem GNV.
-- Executar da raiz: duckdb -no-agent -c ".read scripts/10_previa_volume.sql"
-- Saidas em docs/previa/ (nao em data/processed, pois a especificacao ainda nao foi alterada).
.mode box
.maxrows 60
CREATE OR REPLACE TEMP TABLE uf AS
SELECT sigla, id::INT AS uf_codigo_ibge, upper(nome) AS nome_up, nome AS uf_nome FROM read_json('data/raw/ibge/localidades_estados_ibge.json');

CREATE OR REPLACE TEMP TABLE vol_mensal AS
SELECT make_date(CAST(s."ANO" AS INT), list_position(['JAN','FEV','MAR','ABR','MAI','JUN','JUL','AGO','SET','OUT','NOV','DEZ'], s."MÊS"), 1) AS mes_ref,
       u.uf_codigo_ibge, u.sigla AS uf_sigla, u.uf_nome,
       CASE s."PRODUTO" WHEN 'GASOLINA C' THEN 'Gasolina C' WHEN 'ETANOL HIDRATADO' THEN 'Etanol hidratado' END AS produto,
       s."PRODUTO" AS produto_original,
       'POSTO REVENDEDOR' AS segmento,
       CAST(replace(s."VENDAS", ',', '.') AS DOUBLE) AS volume_m3,
       CAST(replace(s."VENDAS", ',', '.') AS DOUBLE) / 1000 AS volume_milhoes_litros,
       'indicador principal' AS uso,
       'ANP - Vendas de combustiveis por segmento (vendas-combustiveis-segmento-m3.csv)' AS fonte
FROM read_csv('data/raw/simp/segmento/vendas-combustiveis-segmento-m3.csv', delim=';', header=true, all_varchar=true) s
LEFT JOIN uf u ON u.nome_up = s."UNIDADE DA FEDERAÇÃO"
-- Versao aprovada em 03/12/2026: somente Gasolina C e Etanol hidratado. Oleo diesel fica fora (inclui nao rodoviario).
WHERE s."SEGMENTO" = 'POSTO REVENDEDOR' AND s."PRODUTO" IN ('GASOLINA C', 'ETANOL HIDRATADO');

-- Nenhuma UF pode ficar sem codigo IBGE (nao ha atribuicao artificial): a consulta abaixo deve voltar vazia.
SELECT 'UF sem correspondencia IBGE' AS alerta, * FROM vol_mensal WHERE uf_codigo_ibge IS NULL;

CREATE OR REPLACE TEMP TABLE vol_recorte AS
SELECT *, year(mes_ref) || CASE WHEN month(mes_ref) <= 6 THEN '-S1' ELSE '-S2' END AS semestre_chave,
       CASE WHEN month(mes_ref) <= 6 THEN '1S' ELSE '2S' END || year(mes_ref) AS semestre
FROM vol_mensal WHERE mes_ref BETWEEN DATE '2021-10-01' AND DATE '2026-10-01';

COPY (SELECT strftime(mes_ref,'%Y-%m') AS ano_mes, semestre, uf_codigo_ibge, uf_sigla, uf_nome, produto, produto_original, segmento,
             volume_m3, round(volume_milhoes_litros, 6) AS volume_milhoes_litros, uso, fonte
      FROM vol_recorte ORDER BY ano_mes, uf_codigo_ibge, produto)
TO 'docs/previa/previa_volume_revenda_mensal_uf.csv' (HEADER, DELIMITER ';');

-- Agregacao semestral nacional (como o grafico usaria)
CREATE OR REPLACE TEMP TABLE sem AS
SELECT semestre_chave, semestre, produto, uso, count(DISTINCT mes_ref) AS meses,
       round(sum(volume_milhoes_litros), 1) AS volume_milhoes_litros
FROM vol_recorte GROUP BY ALL;
COPY (SELECT s.semestre, s.produto, s.uso, s.meses,
        CASE WHEN s.meses < 6 THEN 'Parcial (' || s.meses || ' meses)' ELSE 'Completo' END AS situacao,
        s.volume_milhoes_litros,
        CASE WHEN s.meses = 6 AND p.meses = 6 THEN round(100*(s.volume_milhoes_litros/p.volume_milhoes_litros - 1), 2) END AS variacao_pct_semestre_anterior
      FROM sem s LEFT JOIN sem p ON p.produto = s.produto AND p.semestre_chave = (
        CASE WHEN right(s.semestre_chave,2)='S2' THEN left(s.semestre_chave,4) || '-S1' ELSE (CAST(left(s.semestre_chave,4) AS INT)-1) || '-S2' END)
      ORDER BY s.produto, s.semestre_chave)
TO 'docs/previa/previa_volume_revenda_semestral_brasil.csv' (HEADER, DELIMITER ';');

SELECT * FROM read_csv('docs/previa/previa_volume_revenda_semestral_brasil.csv', delim=';', header=true);
SELECT count(*) linhas, count(DISTINCT ano_mes) meses, count(DISTINCT uf_sigla) ufs, count(DISTINCT produto) produtos,
       count(*) FILTER (WHERE volume_m3 = 0) zeros, count(*) FILTER (WHERE volume_m3 < 0) negativos
FROM read_csv('docs/previa/previa_volume_revenda_mensal_uf.csv', delim=';', header=true);
SELECT * FROM read_csv('docs/previa/previa_volume_revenda_mensal_uf.csv', delim=';', header=true) WHERE ano_mes='2026-10' AND uf_sigla IN ('SP','AM') ;
