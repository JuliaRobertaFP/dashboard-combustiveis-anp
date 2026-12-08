-- Valores esperados para validar a V2 do dashboard, calculados direto das tabelas aprovadas.
-- Somente leitura: as tabelas são lidas com read_csv e nada é gravado.
-- Uso (na raiz do projeto): duckdb -c ".read scripts/20_validar_dashboard_v2.sql"

CREATE TEMP TABLE cen AS SELECT * FROM (VALUES
  ('S1', 'Gasolina comum', '', 1, 11),
  ('S2', 'Etanol hidratado', '', 1, 11),
  ('S3', 'Gasolina comum', 'BA', 1, 11),
  ('S3b', 'Gasolina comum', 'SP', 1, 11),
  ('S4', 'Diesel S500', '', 5, 8),
  ('S5', 'Gasolina aditivada', 'RJ', 11, 11),
  ('S6', 'Diesel S10', '', 2, 2),
  ('S7', 'Etanol hidratado', 'SP', 3, 10)
) t(id, produto, uf, a, b);

CREATE TEMP VIEW p AS
  SELECT '' AS uf_sigla, semestre, semestre_ordem, situacao_semestre, produto, preco_medio, registros, postos, municipios,
         municipios_comuns, variacao_pct_municipios_comuns, situacao_variacao
  FROM read_csv('data/processed/preco_semestral_brasil.csv', delim = ';', header = true)
  UNION ALL
  SELECT uf_sigla, semestre, semestre_ordem, situacao_semestre, produto, preco_medio, registros, postos, municipios,
         municipios_comuns, variacao_pct_municipios_comuns, situacao_variacao
  FROM read_csv('data/processed/preco_semestral_uf.csv', delim = ';', header = true);

CREATE TEMP VIEW cuf AS
  SELECT uf_sigla, produto, alerta_cobertura,
         (CAST(substr(ano_mes, 1, 4) AS INT) - 2021) * 2 + CASE WHEN CAST(substr(ano_mes, 6, 2) AS INT) <= 6 THEN 1 ELSE 2 END - 1 AS o
  FROM read_csv('data/processed/cobertura_mensal_uf.csv', delim = ';', header = true, types = {'ano_mes': 'VARCHAR'});

CREATE TEMP VIEW cbr AS
  SELECT produto, alerta_cobertura,
         (CAST(substr(ano_mes, 1, 4) AS INT) - 2021) * 2 + CASE WHEN CAST(substr(ano_mes, 6, 2) AS INT) <= 6 THEN 1 ELSE 2 END - 1 AS o
  FROM read_csv('data/processed/cobertura_mensal_brasil.csv', delim = ';', header = true, types = {'ano_mes': 'VARCHAR'});

-- KPIs (R1, R2/D23, R3)
WITH sel AS (
  SELECT c.id, p.* FROM cen c JOIN p ON p.produto = c.produto AND p.uf_sigla = c.uf AND p.semestre_ordem BETWEEN c.a AND c.b
), agg AS (
  SELECT id, round(sum(preco_medio * registros) / sum(registros), 4) AS preco_medio, sum(registros) AS registros FROM sel GROUP BY id
), atual AS (
  SELECT id, max(semestre_ordem) AS o FROM sel WHERE situacao_semestre = 'Completo' GROUP BY id
), ultimo AS (
  SELECT id, max(semestre_ordem) AS o FROM sel GROUP BY id
)
SELECT c.id, c.produto, CASE WHEN c.uf = '' THEN 'Brasil' ELSE c.uf END AS local, c.a, c.b,
       agg.preco_medio, agg.registros,
       CASE WHEN ant.semestre IS NOT NULL AND sa.situacao_variacao = 'Calculada' AND sa.variacao_pct_municipios_comuns IS NOT NULL
            THEN sa.semestre || ' x ' || ant.semestre ELSE 'nao comparavel' END AS comparacao,
       CASE WHEN ant.semestre IS NOT NULL AND sa.situacao_variacao = 'Calculada' THEN round(sa.variacao_pct_municipios_comuns, 1) END AS variacao_1casa,
       CASE WHEN ant.semestre IS NOT NULL AND sa.situacao_variacao = 'Calculada' THEN sa.municipios_comuns END AS municipios_comuns,
       su.semestre AS semestre_amostra, su.postos, su.municipios
FROM cen c
LEFT JOIN agg ON agg.id = c.id
LEFT JOIN atual ON atual.id = c.id
LEFT JOIN sel sa ON sa.id = c.id AND sa.semestre_ordem = atual.o
LEFT JOIN sel ant ON ant.id = c.id AND ant.semestre_ordem = atual.o - 1 AND ant.situacao_semestre = 'Completo'
LEFT JOIN ultimo ON ultimo.id = c.id
LEFT JOIN sel su ON su.id = c.id AND su.semestre_ordem = ultimo.o
ORDER BY c.id;

-- Ranking das 27 UFs, extremos (D25) e contorno de cobertura (D24)
WITH pu AS (
  SELECT c.id, p.uf_sigla, sum(p.preco_medio * p.registros) / sum(p.registros) AS preco
  FROM cen c JOIN p ON p.produto = c.produto AND p.uf_sigla <> '' AND p.semestre_ordem BETWEEN c.a AND c.b
  GROUP BY c.id, p.uf_sigla
), rk AS (
  SELECT id, uf_sigla, round(preco, 2) AS p2, rank() OVER (PARTITION BY id ORDER BY round(preco, 2) DESC) AS pos FROM pu
), cob AS (
  SELECT c.id, cuf.uf_sigla, count(*) AS m, count(*) FILTER (WHERE alerta_cobertura = 'Cobertura reduzida') AS r
  FROM cen c JOIN cuf ON cuf.produto = c.produto AND cuf.o BETWEEN c.a AND c.b GROUP BY c.id, cuf.uf_sigla
), crit AS (
  SELECT c.id, count(*) AS meses_criticos_br FROM cen c JOIN cbr ON cbr.produto = c.produto AND cbr.o BETWEEN c.a AND c.b
  WHERE cbr.alerta_cobertura <> 'Normal' GROUP BY c.id
)
SELECT c.id,
       (SELECT string_agg(uf_sigla, ', ' ORDER BY uf_sigla) FROM rk WHERE rk.id = c.id AND p2 = (SELECT max(p2) FROM rk r2 WHERE r2.id = c.id)) AS maior,
       (SELECT max(p2) FROM rk WHERE rk.id = c.id) AS preco_maior,
       (SELECT string_agg(uf_sigla, ', ' ORDER BY uf_sigla) FROM rk WHERE rk.id = c.id AND p2 = (SELECT min(p2) FROM rk r2 WHERE r2.id = c.id)) AS menor,
       (SELECT min(p2) FROM rk WHERE rk.id = c.id) AS preco_menor,
       (SELECT count(*) FROM cob WHERE cob.id = c.id AND r > m / 2.0) AS ufs_contorno,
       coalesce((SELECT meses_criticos_br FROM crit WHERE crit.id = c.id), 0) AS meses_criticos_br,
       (SELECT string_agg(uf_sigla || ':' || pos, ' ' ORDER BY pos, uf_sigla) FROM rk WHERE rk.id = c.id) AS ranking
FROM cen c ORDER BY c.id;

-- Funções de análise do assistente (V2.1): conferência de indicadores derivados
-- Relação etanol / gasolina comum (Brasil) por semestre, em %
SELECT e.semestre, round(e.preco_medio / g.preco_medio * 100, 1) AS etanol_sobre_gasolina_pct
FROM p e JOIN p g ON g.uf_sigla = '' AND e.uf_sigla = '' AND g.semestre = e.semestre
WHERE e.produto = 'Etanol hidratado' AND g.produto = 'Gasolina comum' ORDER BY e.semestre_ordem;

-- Média mensal de volume do etanol (Brasil) e tendência linear sobre os semestres completos
CREATE TEMP VIEW vbr AS SELECT * FROM read_csv('data/processed/volume_revenda_semestral_brasil.csv', delim = ';', header = true);
SELECT semestre, situacao_semestre, round(volume_milhoes_litros / meses_com_dado, 1) AS media_mensal
FROM vbr WHERE produto = 'Etanol hidratado' ORDER BY semestre_ordem;
SELECT produto, round(regr_slope(volume_milhoes_litros / meses_com_dado, semestre_ordem), 1) AS inclinacao,
       round(regr_r2(volume_milhoes_litros / meses_com_dado, semestre_ordem), 2) AS r2, count(*) AS n
FROM vbr WHERE situacao_semestre = 'Completo' GROUP BY produto ORDER BY produto;
-- Tendência linear do preço (Brasil) sobre os semestres completos
SELECT produto, round(regr_slope(preco_medio, semestre_ordem), 4) AS inclinacao, round(regr_r2(preco_medio, semestre_ordem), 2) AS r2
FROM p WHERE uf_sigla = '' AND situacao_semestre = 'Completo' GROUP BY produto ORDER BY produto;

-- Preço por região (Gasolina comum, período completo), média ponderada por registros
WITH reg AS (SELECT DISTINCT uf_sigla, regiao FROM read_csv('data/processed/volume_revenda_semestral_uf.csv', delim = ';', header = true))
SELECT reg.regiao, round(sum(p.preco_medio * p.registros) / sum(p.registros), 4) AS preco_medio, count(DISTINCT p.uf_sigla) AS ufs
FROM p JOIN reg USING (uf_sigla) WHERE p.produto = 'Gasolina comum' GROUP BY reg.regiao ORDER BY preco_medio DESC;
