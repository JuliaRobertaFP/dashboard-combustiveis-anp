-- Validacoes das tabelas de preco do LPC (recalcula de forma independente a partir da base consolidada).
-- Executar da raiz: duckdb -no-agent -c ".read scripts/18_validar_tabelas_preco.sql"
.mode box
.maxrows 120
CREATE OR REPLACE TEMP TABLE b AS SELECT * FROM 'data/processed/lpc_registros.parquet';
CREATE OR REPLACE TEMP TABLE ok AS SELECT * FROM b WHERE incluido_no_calculo = 'sim';
CREATE OR REPLACE TEMP TABLE mm AS SELECT * FROM read_csv('data/processed/preco_mensal_municipio.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE mu AS SELECT * FROM read_csv('data/processed/preco_mensal_uf.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE mb AS SELECT * FROM read_csv('data/processed/preco_mensal_brasil.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE su AS SELECT * FROM read_csv('data/processed/preco_semestral_uf.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE sb AS SELECT * FROM read_csv('data/processed/preco_semestral_brasil.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE sm AS SELECT * FROM read_csv('data/processed/preco_semestral_municipio.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE cu AS SELECT * FROM read_csv('data/processed/cobertura_mensal_uf.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE cb AS SELECT * FROM read_csv('data/processed/cobertura_mensal_brasil.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE logt AS SELECT * FROM read_csv('data/processed/qualidade/lpc_log_tratamento.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE perfil AS SELECT * FROM read_csv('docs/validacao/lpc_mes_produto.csv', delim=';', header=true);
CREATE OR REPLACE TEMP TABLE ibge AS SELECT id::INT cod, sigla FROM read_json('data/raw/ibge/localidades_estados_ibge.json');
CREATE OR REPLACE TEMP TABLE malha AS SELECT CAST(codarea AS INT) cod FROM read_json('data/raw/ibge/malha_uf_br_ibge.geojson', maximum_object_size=200000000);
CREATE OR REPLACE TEMP TABLE sem AS SELECT * FROM (VALUES ('2S2021',1,3),('1S2022',2,6),('2S2022',3,6),('1S2023',4,6),('2S2023',5,6),('1S2024',6,6),('2S2024',7,6),('1S2025',8,6),('2S2025',9,6),('1S2026',10,6),('2S2026',11,4)) t(semestre, ordem, meses);

CREATE OR REPLACE TEMP TABLE v (id VARCHAR, verificacao VARCHAR, esperado VARCHAR, obtido VARCHAR);
-- periodo e contagens
INSERT INTO v SELECT 'P01', 'Periodo da base (primeira data, ultima data, meses)', '2021-10 | 2026-10 | 61', strftime(min(data_coleta),'%Y-%m') || ' | ' || strftime(max(data_coleta),'%Y-%m') || ' | ' || count(DISTINCT ano_mes) FROM b;
INSERT INTO v SELECT 'P02', 'Conciliacao: lidas - vazias - fora do periodo - GNV - outros = base', '0',
  ((SELECT registros FROM logt WHERE ordem=1) - (SELECT registros FROM logt WHERE ordem=2) - (SELECT registros FROM logt WHERE ordem=4) - (SELECT registros FROM logt WHERE ordem=5) - (SELECT registros FROM logt WHERE ordem=6) - (SELECT count(*) FROM b))::VARCHAR;
INSERT INTO v SELECT 'P03', 'Base = incluidos + nao incluidos', '0', (count(*) - count(*) FILTER (WHERE incluido_no_calculo='sim') - count(*) FILTER (WHERE incluido_no_calculo<>'sim'))::VARCHAR FROM b;
INSERT INTO v SELECT 'P04', 'Registros por mes x produto iguais ao perfil inicial (script 03), antes de qualquer exclusao', '0',
  count(*)::VARCHAR FROM (SELECT ano_mes, produto_original, count(*) n FROM b GROUP BY ALL) x FULL JOIN (SELECT mes, produto, registros FROM perfil WHERE produto <> 'GNV') p ON p.mes = x.ano_mes AND p.produto = x.produto_original WHERE x.n IS DISTINCT FROM p.registros;
-- produtos, unidades, UFs
INSERT INTO v SELECT 'P05', 'Produtos na base', 'Diesel S10, Diesel S500, Etanol hidratado, Gasolina aditivada, Gasolina comum', string_agg(DISTINCT produto, ', ' ORDER BY produto) FROM b;
INSERT INTO v SELECT 'P06', 'Registros de GNV ou outros produtos na base', '0', count(*) FILTER (WHERE produto_original NOT IN ('GASOLINA','GASOLINA ADITIVADA','ETANOL','DIESEL','DIESEL S10'))::VARCHAR FROM b;
INSERT INTO v SELECT 'P07', 'Unidades dos registros usados', 'R$ / litro', string_agg(DISTINCT unidade, ', ') FROM ok;
INSERT INTO v SELECT 'P08', 'UFs (todas com codigo IBGE e poligono na malha)', '27 | 0 | 0', count(DISTINCT uf_sigla) || ' | ' || count(*) FILTER (WHERE (uf_codigo_ibge, uf_sigla) NOT IN (SELECT (cod, sigla) FROM ibge)) || ' | ' || count(*) FILTER (WHERE uf_codigo_ibge NOT IN (SELECT cod FROM malha)) FROM (SELECT DISTINCT uf_sigla, uf_codigo_ibge FROM ok);
INSERT INTO v SELECT 'P09', 'Cada produto com preco nos 61 meses (Brasil)', '5 produtos x 61', count(DISTINCT produto) || ' produtos x ' || min(n) FROM (SELECT produto, count(DISTINCT ano_mes) n FROM mb GROUP BY 1);
-- separacao de produtos (chaves unicas)
INSERT INTO v SELECT 'P10', 'Chaves duplicadas nas tabelas agregadas (mes-UF-produto, mes-produto, sem-UF-produto, sem-produto)', '0 | 0 | 0 | 0',
  (SELECT count(*) - count(DISTINCT (ano_mes, uf_sigla, produto)) FROM mu) || ' | ' || (SELECT count(*) - count(DISTINCT (ano_mes, produto)) FROM mb) || ' | ' ||
  (SELECT count(*) - count(DISTINCT (semestre, uf_sigla, produto)) FROM su) || ' | ' || (SELECT count(*) - count(DISTINCT (semestre, produto)) FROM sb);
-- recalculo independente das medias
INSERT INTO v SELECT 'P11', 'Media mensal Brasil recalculada da base diverge (> 0,0001)', '0', count(*)::VARCHAR FROM mb JOIN (SELECT ano_mes, produto, avg(preco) p, count(*) n FROM ok GROUP BY ALL) r USING (ano_mes, produto) WHERE abs(mb.preco_medio - r.p) > 0.0001 OR mb.registros <> r.n;
INSERT INTO v SELECT 'P12', 'Media mensal UF recalculada da base diverge (> 0,0001)', '0', count(*)::VARCHAR FROM mu JOIN (SELECT ano_mes, uf_sigla, produto, avg(preco) p, count(*) n, count(DISTINCT cnpj_normalizado) pos, count(DISTINCT municipio) mun FROM ok GROUP BY ALL) r USING (ano_mes, uf_sigla, produto) WHERE abs(mu.preco_medio - r.p) > 0.0001 OR mu.registros <> r.n OR mu.postos <> r.pos OR mu.municipios <> r.mun;
INSERT INTO v SELECT 'P13', 'Media semestral Brasil e UF recalculadas divergem (> 0,0001)', '0 | 0',
  (SELECT count(*) FROM sb JOIN (SELECT semestre, produto, avg(preco) p, count(*) n FROM ok GROUP BY ALL) r USING (semestre, produto) WHERE abs(sb.preco_medio - r.p) > 0.0001 OR sb.registros <> r.n) || ' | ' ||
  (SELECT count(*) FROM su JOIN (SELECT semestre, uf_sigla, produto, avg(preco) p, count(*) n FROM ok GROUP BY ALL) r USING (semestre, uf_sigla, produto) WHERE abs(su.preco_medio - r.p) > 0.0001 OR su.registros <> r.n);
INSERT INTO v SELECT 'P14', 'Soma de registros: municipio = UF = Brasil (mensal)', 'iguais',
  CASE WHEN (SELECT sum(registros) FROM mm) = (SELECT sum(registros) FROM mu) AND (SELECT sum(registros) FROM mu) = (SELECT sum(registros) FROM mb) AND (SELECT sum(registros) FROM mb) = (SELECT count(*) FROM ok) THEN 'iguais' ELSE 'diferentes' END;
INSERT INTO v SELECT 'P15', 'Precos medios nulos, zero ou negativos nas tabelas', '0', ((SELECT count(*) FROM mu WHERE preco_medio IS NULL OR preco_medio <= 0) + (SELECT count(*) FROM mb WHERE preco_medio IS NULL OR preco_medio <= 0) + (SELECT count(*) FROM su WHERE preco_medio IS NULL OR preco_medio <= 0) + (SELECT count(*) FROM sb WHERE preco_medio IS NULL OR preco_medio <= 0) + (SELECT count(*) FROM mm WHERE preco_medio IS NULL OR preco_medio <= 0))::VARCHAR;
-- semestres e variacao
INSERT INTO v SELECT 'P16', 'Semestres com variacao nao comparavel (Brasil)', '1S2022, 2S2021, 2S2026', string_agg(DISTINCT semestre, ', ' ORDER BY semestre) FROM sb WHERE situacao_variacao = 'Variação não comparável';
INSERT INTO v SELECT 'P17', 'Variacao preenchida em semestre nao comparavel (UF + Brasil)', '0', ((SELECT count(*) FROM su WHERE semestre IN ('2S2021','1S2022','2S2026') AND variacao_pct_municipios_comuns IS NOT NULL) + (SELECT count(*) FROM sb WHERE semestre IN ('2S2021','1S2022','2S2026') AND variacao_pct_municipios_comuns IS NOT NULL))::VARCHAR;
CREATE OR REPLACE TEMP TABLE ms AS SELECT semestre, uf_sigla, municipio, produto, sum(preco) s, count(*) n FROM ok GROUP BY ALL;
CREATE OR REPLACE TEMP TABLE var_br AS
SELECT a.semestre, a.produto, count(*) mc, 100*((sum(a.s)/sum(a.n)) / (sum(p.s)/sum(p.n)) - 1) var
FROM ms a JOIN sem sa ON sa.semestre = a.semestre JOIN sem sp ON sp.ordem = sa.ordem - 1
JOIN ms p ON p.semestre = sp.semestre AND p.uf_sigla = a.uf_sigla AND p.municipio = a.municipio AND p.produto = a.produto
WHERE sa.meses = 6 AND sp.meses = 6 GROUP BY ALL;
INSERT INTO v SELECT 'P18', 'Variacao Brasil (municipios comuns) recalculada diverge (> 0,0001 p.p.) ou n. de municipios comuns difere', '0', count(*)::VARCHAR
  FROM sb JOIN var_br r USING (semestre, produto) WHERE abs(sb.variacao_pct_municipios_comuns - r.var) > 0.0001 OR sb.municipios_comuns <> r.mc;
INSERT INTO v SELECT 'P19', 'Semestres completos com variacao calculada (Brasil): 8 por produto', '40', count(*)::VARCHAR FROM sb WHERE situacao_variacao = 'Calculada';
INSERT INTO v SELECT 'P20', 'Municipios comuns maiores que municipios do semestre', '0', ((SELECT count(*) FROM sb WHERE municipios_comuns > municipios) + (SELECT count(*) FROM su WHERE municipios_comuns > municipios))::VARCHAR;
INSERT INTO v SELECT 'P21', 'Combinacoes UF-produto-semestre completas sem municipio comum (informativo)', 'informativo', count(*)::VARCHAR FROM su WHERE situacao_variacao LIKE 'Variação não calculável%';
-- cobertura
INSERT INTO v SELECT 'P22', 'Grade de cobertura (UF: 61x27x5 | Brasil: 61x5)', '8235 | 305', (SELECT count(*) FROM cu) || ' | ' || (SELECT count(*) FROM cb);
INSERT INTO v SELECT 'P23', 'Registros na cobertura = registros usados no calculo', 'iguais', CASE WHEN (SELECT sum(registros) FROM cu) = (SELECT count(*) FROM ok) AND (SELECT sum(registros) FROM cb) = (SELECT count(*) FROM ok) THEN 'iguais' ELSE 'diferentes' END;
INSERT INTO v SELECT 'P24', 'Cobertura UF x tabela de preco (combinacoes com registros > 0 sem preco, ou vice-versa)', '0', count(*)::VARCHAR FROM cu FULL JOIN mu USING (ano_mes, uf_sigla, produto) WHERE (cu.registros > 0) <> (mu.preco_medio IS NOT NULL);
INSERT INTO v SELECT 'P25', 'Combinacoes mes-UF-produto sem coleta (informativo; sem preco, nunca zero)', 'informativo', count(*) FILTER (WHERE registros = 0)::VARCHAR FROM cu;
INSERT INTO v SELECT 'P26', 'Meses com alerta "Cobertura reduzida" (Brasil, qualquer produto)', 'informativo', string_agg(DISTINCT ano_mes, ', ' ORDER BY ano_mes) FROM cb WHERE alerta_cobertura = 'Cobertura reduzida';
INSERT INTO v SELECT 'P27', 'Combinacoes mes-UF-produto com "Cobertura reduzida" (informativo)', 'informativo', count(*) FILTER (WHERE alerta_cobertura = 'Cobertura reduzida')::VARCHAR FROM cu;
-- tratamento
INSERT INTO v SELECT 'P28', 'Copias identicas excedentes fora do calculo | todas com 1a ocorrencia mantida', '14 | 0',
  count(*) FILTER (WHERE incluido_no_calculo LIKE 'nao: copia%') || ' | ' ||
  count(*) FILTER (WHERE incluido_no_calculo LIKE 'nao: copia%' AND NOT EXISTS (SELECT 1 FROM b k WHERE k.cnpj_normalizado = b.cnpj_normalizado AND k.produto = b.produto AND k.data_coleta = b.data_coleta AND k.valor_venda_original = b.valor_venda_original AND k.ordem_copia = 1 AND k.incluido_no_calculo = 'sim')) FROM b;
INSERT INTO v SELECT 'P29', 'Conflitos de preco no mesmo posto-produto-dia (mantidos no calculo)', '8 | 8', count(*) FILTER (WHERE conflito_preco_mesmo_posto_dia) || ' | ' || count(*) FILTER (WHERE conflito_preco_mesmo_posto_dia AND incluido_no_calculo = 'sim') FROM b;
INSERT INTO v SELECT 'P30', 'Precos atipicos (mantidos no calculo)', 'informativo', count(*) FILTER (WHERE alerta_preco_atipico)::VARCHAR FROM b;
INSERT INTO v SELECT 'P31', 'Registros nao incluidos por outro motivo que nao copia identica', '0', count(*) FILTER (WHERE incluido_no_calculo <> 'sim' AND incluido_no_calculo NOT LIKE 'nao: copia%')::VARCHAR FROM b;
INSERT INTO v SELECT 'P33', 'Aviso de baixa comparabilidade presente exatamente quando variacao calculada com < 3 municipios comuns (UF | Brasil)', '0 | 0',
  (SELECT count(*) FROM su WHERE (situacao_variacao = 'Calculada' AND municipios_comuns < 3) <> (aviso_comparabilidade IS NOT NULL)) || ' | ' ||
  (SELECT count(*) FROM sb WHERE (situacao_variacao = 'Calculada' AND municipios_comuns < 3) <> (aviso_comparabilidade IS NOT NULL));
INSERT INTO v SELECT 'P34', 'Variacoes UF com aviso de baixa comparabilidade (mantidas, informativo)', 'informativo', count(*) FILTER (WHERE aviso_comparabilidade IS NOT NULL)::VARCHAR FROM su;
INSERT INTO v SELECT 'P35', 'Mediana de referencia unica por UF x produto (cobertura UF) e por produto (Brasil)', '0 | 0',
  (SELECT count(*) FROM (SELECT uf_sigla, produto FROM cu GROUP BY ALL HAVING count(DISTINCT (mediana_postos_recorte, mediana_municipios_recorte)) > 1)) || ' | ' ||
  (SELECT count(*) FROM (SELECT produto FROM cb GROUP BY ALL HAVING count(DISTINCT (mediana_postos_recorte, mediana_municipios_recorte)) > 1));
INSERT INTO v SELECT 'P36', 'Mediana de referencia recalculada (meses com coleta) diverge', '0',
  count(*)::VARCHAR FROM (SELECT DISTINCT uf_sigla, produto, mediana_municipios_recorte m FROM cu) x
  JOIN (SELECT uf_sigla, produto, median(municipios) m2 FROM cu WHERE registros > 0 GROUP BY ALL) y USING (uf_sigla, produto) WHERE x.m <> y.m2;

COPY (SELECT id, verificacao, esperado, obtido,
             CASE WHEN esperado = 'informativo' THEN 'INFO' WHEN esperado = obtido THEN 'OK' ELSE 'FALHA' END AS status
      FROM v ORDER BY id)
TO 'data/processed/qualidade/validacoes_preco.csv' (HEADER, DELIMITER ';');
SELECT * FROM read_csv('data/processed/qualidade/validacoes_preco.csv', delim=';', header=true, all_varchar=true);

-- resumos para a apresentacao
SELECT produto, semestre, situacao_semestre, preco_medio, registros, postos, municipios, municipios_comuns, variacao_pct_municipios_comuns var_pct, situacao_variacao FROM sb ORDER BY produto, semestre_ordem;
SELECT ano_mes, produto, postos, municipios, razao_municipios_mediana, alerta_cobertura FROM cb WHERE alerta_cobertura <> 'Normal' ORDER BY ano_mes, produto;
SELECT 'mun. Brasil (GASOLINA) por mes' x, string_agg(ano_mes || ':' || municipios, ' ' ORDER BY ano_mes) FROM cb WHERE produto = 'Gasolina comum';
SELECT uf_sigla, produto, count(*) FILTER (WHERE alerta_cobertura='Cobertura reduzida') reduzida, count(*) FILTER (WHERE alerta_cobertura='Sem coleta no mês') sem_coleta FROM cu GROUP BY ALL HAVING sem_coleta > 0 OR reduzida > 12 ORDER BY sem_coleta DESC, reduzida DESC LIMIT 25;
SELECT semestre, uf_sigla, produto, municipios, municipios_comuns FROM su WHERE situacao_variacao = 'Calculada' AND municipios_comuns <= 1 ORDER BY uf_sigla, produto, semestre LIMIT 30;
SELECT count(*) FILTER (WHERE municipios_comuns = 1) uf_sem_com_1_mun_comum, count(*) FILTER (WHERE situacao_variacao='Calculada') calculadas FROM su;
