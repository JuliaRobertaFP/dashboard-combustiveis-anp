-- Validacoes finais da tabela de volume (le as saidas de data/processed e a fonte bruta de forma independente).
-- Executar da raiz: duckdb -no-agent -c ".read scripts/15_validar_tabela_volume_final.sql"
.mode box
.maxrows 80
CREATE OR REPLACE TEMP TABLE m AS SELECT * FROM read_csv('data/processed/volume_revenda_mensal_uf.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE su AS SELECT * FROM read_csv('data/processed/volume_revenda_semestral_uf.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE sb AS SELECT * FROM read_csv('data/processed/volume_revenda_semestral_brasil.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE neg AS SELECT * FROM read_csv('data/processed/qualidade/negativos_fontes.csv', delim=';', header=true, all_varchar=true);
CREATE OR REPLACE TEMP TABLE prev AS SELECT * FROM read_csv('docs/previa/previa_volume_revenda_mensal_uf.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE ibge AS SELECT id::INT cod, sigla FROM read_json('data/raw/ibge/localidades_estados_ibge.json');
CREATE OR REPLACE TEMP TABLE malha AS SELECT CAST(codarea AS INT) cod FROM read_json('data/raw/ibge/malha_uf_br_ibge.geojson', maximum_object_size=200000000);
-- releitura independente da fonte (DOUBLE, sem passar pelo script 14)
CREATE OR REPLACE TEMP TABLE raw AS
SELECT printf('%04d-%02d', CAST("ANO" AS INT), list_position(['JAN','FEV','MAR','ABR','MAI','JUN','JUL','AGO','SET','OUT','NOV','DEZ'], "MÊS")) ano_mes,
       "UNIDADE DA FEDERAÇÃO" uf_txt, "PRODUTO" produto_original, CAST(replace("VENDAS", ',', '.') AS DOUBLE) m3
FROM read_csv('data/raw/simp/segmento/vendas-combustiveis-segmento-m3.csv', delim=';', header=true, all_varchar=true)
WHERE "SEGMENTO" = 'POSTO REVENDEDOR' AND "PRODUTO" IN ('GASOLINA C', 'ETANOL HIDRATADO');

CREATE OR REPLACE TEMP TABLE v (id VARCHAR, verificacao VARCHAR, esperado VARCHAR, obtido VARCHAR);

INSERT INTO v SELECT 'V01', 'Periodo (primeiro mes, ultimo mes, meses distintos)', '2021-10 | 2026-10 | 61',
  min(ano_mes) || ' | ' || max(ano_mes) || ' | ' || count(DISTINCT ano_mes) FROM m;
INSERT INTO v SELECT 'V02', 'Meses sem lacuna na sequencia', '0',
  (61 - count(DISTINCT ano_mes))::VARCHAR FROM m WHERE ano_mes IN (SELECT strftime(d, '%Y-%m') FROM range(DATE '2021-10-01', DATE '2026-11-01', INTERVAL 1 MONTH) t(d));
INSERT INTO v SELECT 'V03', 'Registros mensais (61 meses x 27 UFs x 2 produtos)', '3294', count(*)::VARCHAR FROM m;
INSERT INTO v SELECT 'V04', 'Chaves duplicadas (ano_mes, UF, produto)', '0', (count(*) - count(DISTINCT (ano_mes, uf_sigla, produto)))::VARCHAR FROM m;
INSERT INTO v SELECT 'V05', 'UFs distintas', '27', count(DISTINCT uf_sigla)::VARCHAR FROM m;
INSERT INTO v SELECT 'V06', 'Codigos de UF fora da lista IBGE (localidades)', '0', count(*)::VARCHAR FROM (SELECT DISTINCT uf_codigo_ibge, uf_sigla FROM m) x WHERE (uf_codigo_ibge, uf_sigla) NOT IN (SELECT (cod, sigla) FROM ibge);
INSERT INTO v SELECT 'V07', 'Codigos de UF sem poligono na malha IBGE', '0', count(*)::VARCHAR FROM (SELECT DISTINCT uf_codigo_ibge FROM m) x WHERE uf_codigo_ibge NOT IN (SELECT cod FROM malha);
INSERT INTO v SELECT 'V08', 'Linhas com UF NI ou nula', '0', count(*)::VARCHAR FROM m WHERE uf_sigla IS NULL OR uf_sigla = 'NI' OR uf_codigo_ibge IS NULL;
INSERT INTO v SELECT 'V09', 'Produtos', 'Etanol hidratado, Gasolina C', string_agg(DISTINCT produto, ', ' ORDER BY produto) FROM m;
INSERT INTO v SELECT 'V10', 'Linhas de diesel, GNV ou outros produtos', '0', count(*)::VARCHAR FROM m WHERE produto_original NOT IN ('GASOLINA C', 'ETANOL HIDRATADO');
INSERT INTO v SELECT 'V11', 'Segmentos', 'POSTO REVENDEDOR', string_agg(DISTINCT segmento, ', ') FROM m;
INSERT INTO v SELECT 'V12', 'Volumes nulos', '0', count(*) FILTER (WHERE volume_m3 IS NULL)::VARCHAR FROM m;
INSERT INTO v SELECT 'V13', 'Volumes iguais a zero', '0 (nenhum zero criado)', count(*) FILTER (WHERE volume_m3 = 0)::VARCHAR FROM m;
INSERT INTO v SELECT 'V14', 'Volumes negativos (mantidos como publicados)', 'informativo', count(*) FILTER (WHERE volume_m3 < 0)::VARCHAR FROM m;
INSERT INTO v SELECT 'V15', 'Negativos sem anotacao ou anotacao sem negativo', '0', count(*)::VARCHAR FROM m WHERE (volume_m3 < 0) <> (anotacao_qualidade IS NOT NULL);
INSERT INTO v SELECT 'V16', 'Celulas da fonte ausentes na tabela final', '0', count(*)::VARCHAR FROM raw r
  WHERE r.ano_mes BETWEEN '2021-10' AND '2026-10' AND NOT EXISTS (SELECT 1 FROM m WHERE m.ano_mes = r.ano_mes AND upper(m.uf_nome) = r.uf_txt AND m.produto_original = r.produto_original);
INSERT INTO v SELECT 'V17', 'Celulas com valor diferente da fonte (|dif| > 0,0005 m3)', '0', count(*)::VARCHAR FROM raw r JOIN m ON m.ano_mes = r.ano_mes AND upper(m.uf_nome) = r.uf_txt AND m.produto_original = r.produto_original WHERE abs(m.volume_m3 - r.m3) > 0.0005;
INSERT INTO v SELECT 'V18', 'Total do recorte: tabela final - fonte (m3)', '0', CASE WHEN abs(sum(m.volume_m3) - (SELECT sum(m3) FROM raw WHERE ano_mes BETWEEN '2021-10' AND '2026-10')) < 0.001 THEN '0'
  ELSE round(sum(m.volume_m3) - (SELECT sum(m3) FROM raw WHERE ano_mes BETWEEN '2021-10' AND '2026-10'), 3)::VARCHAR END FROM m;
INSERT INTO v SELECT 'V19', 'Conversao milhoes de litros = m3 / 1000 (linhas fora)', '0', count(*)::VARCHAR FROM m WHERE abs(volume_milhoes_litros - volume_m3/1000) > 0.000001;
INSERT INTO v SELECT 'V20', 'Semestral UF = soma mensal (combinacoes divergentes)', '0', count(*)::VARCHAR FROM su
  JOIN (SELECT semestre, uf_sigla, produto, sum(volume_m3) s, count(*) n FROM m GROUP BY ALL) x USING (semestre, uf_sigla, produto)
  WHERE abs(su.volume_m3 - x.s) > 0.0005 OR su.meses_com_dado <> x.n;
INSERT INTO v SELECT 'V21', 'Semestral Brasil = soma das UFs (combinacoes divergentes)', '0', count(*)::VARCHAR FROM sb
  JOIN (SELECT semestre, produto, sum(volume_m3) s FROM su GROUP BY ALL) x USING (semestre, produto) WHERE abs(sb.volume_m3 - x.s) > 0.0005;
INSERT INTO v SELECT 'V22', 'Registros semestrais (UF | Brasil)', '594 | 22', (SELECT count(*) FROM su)::VARCHAR || ' | ' || (SELECT count(*) FROM sb)::VARCHAR;
INSERT INTO v SELECT 'V23', 'Meses por semestre (2S2021, 2S2026, demais)', '3 | 4 | 6',
  max(meses_com_dado) FILTER (WHERE semestre='2S2021') || ' | ' || max(meses_com_dado) FILTER (WHERE semestre='2S2026') || ' | ' ||
  string_agg(DISTINCT meses_com_dado::VARCHAR, ',') FILTER (WHERE semestre NOT IN ('2S2021','2S2026')) FROM sb;
INSERT INTO v SELECT 'V24', 'Semestres com variacao nao comparavel (Brasil)', '1S2022, 2S2021, 2S2026',
  string_agg(DISTINCT semestre, ', ' ORDER BY semestre) FROM sb WHERE situacao_variacao = 'Variação não comparável';
INSERT INTO v SELECT 'V25', 'Variacao preenchida em semestre nao comparavel (UF e Brasil)', '0',
  ((SELECT count(*) FROM su WHERE semestre IN ('2S2021','1S2022','2S2026') AND variacao_pct_semestre_anterior IS NOT NULL)
 + (SELECT count(*) FROM sb WHERE semestre IN ('2S2021','1S2022','2S2026') AND variacao_pct_semestre_anterior IS NOT NULL))::VARCHAR;
INSERT INTO v SELECT 'V26', 'Variacao recalculada diverge (Brasil, > 0,0001 p.p.)', '0', count(*)::VARCHAR FROM sb a
  JOIN sb p ON p.produto = a.produto AND p.semestre_ordem = a.semestre_ordem - 1
  WHERE a.variacao_pct_semestre_anterior IS NOT NULL AND abs(a.variacao_pct_semestre_anterior - round(100*(a.volume_m3/p.volume_m3 - 1), 4)) > 0.0001;
INSERT INTO v SELECT 'V27', 'Diferenca em relacao a previa aprovada (celulas)', '0', count(*)::VARCHAR FROM m JOIN prev p ON p.ano_mes = m.ano_mes AND p.uf_sigla = m.uf_sigla AND p.produto = m.produto
  WHERE abs(p.volume_m3 - m.volume_m3) > 0.0005;
INSERT INTO v SELECT 'V28', 'Log de negativos por fonte (segmento | SIMP recorte | diesel por tipo)', '8 | 283 | 1',
  count(*) FILTER (WHERE fonte LIKE 'Vendas por segmento%') || ' | ' || count(*) FILTER (WHERE fonte LIKE 'SIMP%') || ' | ' || count(*) FILTER (WHERE fonte LIKE 'Diesel%') FROM neg;
INSERT INTO v SELECT 'V29', 'Negativos do log que afetam a tabela final', '0', count(*) FILTER (WHERE afeta_tabela_final = 'sim')::VARCHAR FROM neg;

COPY (SELECT id, verificacao, esperado, obtido,
             CASE WHEN esperado = 'informativo' THEN 'INFO' WHEN regexp_replace(esperado, ' \(.*\)$', '') = obtido THEN 'OK' ELSE 'FALHA' END AS status
      FROM v ORDER BY id)
TO 'data/processed/qualidade/validacoes_volume.csv' (HEADER, DELIMITER ';');
SELECT * FROM read_csv('data/processed/qualidade/validacoes_volume.csv', delim=';', header=true, all_varchar=true);

-- resumo para apresentacao
SELECT produto, round(sum(volume_m3)) m3_recorte, round(sum(volume_milhoes_litros), 1) milhoes_litros_recorte FROM m GROUP BY 1 ORDER BY 1;
SELECT uf_sigla, round(sum(volume_milhoes_litros), 1) milhoes_litros FROM m GROUP BY 1 ORDER BY 2 DESC LIMIT 5;
SELECT semestre, produto, situacao_semestre, round(volume_milhoes_litros, 1) mi_litros, variacao_pct_semestre_anterior var_pct, situacao_variacao FROM sb ORDER BY produto, semestre_ordem;
