-- Consolidacao do LPC e tabelas de preco (especificacao v2.1; decisoes D04, D06, D08, D13).
-- Le os originais (nao altera nada em data/raw). Nenhum registro e apagado da base consolidada:
-- cada linha recebe flags e um campo "incluido_no_calculo" com o motivo quando nao entra.
-- Executar da raiz: duckdb -no-agent -c ".read scripts/17_consolidar_lpc_precos.sql"
.mode box
.maxrows 80
SET preserve_insertion_order = true;

-- =============== referencias ===============
CREATE OR REPLACE TEMP TABLE uf AS
SELECT sigla, id::INT AS uf_codigo_ibge, nome AS uf_nome FROM read_json('data/raw/ibge/localidades_estados_ibge.json');
CREATE OR REPLACE TEMP TABLE semestres AS
SELECT * FROM (VALUES
 ('2S2021',1,DATE '2021-10-01',DATE '2021-12-31',3,'Parcial (3 meses)',NULL),
 ('1S2022',2,DATE '2022-01-01',DATE '2022-06-30',6,'Completo','2S2021'),
 ('2S2022',3,DATE '2022-07-01',DATE '2022-12-31',6,'Completo','1S2022'),
 ('1S2023',4,DATE '2023-01-01',DATE '2023-06-30',6,'Completo','2S2022'),
 ('2S2023',5,DATE '2023-07-01',DATE '2023-12-31',6,'Completo','1S2023'),
 ('1S2024',6,DATE '2024-01-01',DATE '2024-06-30',6,'Completo','2S2023'),
 ('2S2024',7,DATE '2024-07-01',DATE '2024-12-31',6,'Completo','1S2024'),
 ('1S2025',8,DATE '2025-01-01',DATE '2025-06-30',6,'Completo','2S2024'),
 ('2S2025',9,DATE '2025-07-01',DATE '2025-12-31',6,'Completo','1S2025'),
 ('1S2026',10,DATE '2026-01-01',DATE '2026-06-30',6,'Completo','2S2025'),
 ('2S2026',11,DATE '2026-07-01',DATE '2026-10-31',4,'Parcial (4 meses)','1S2026')
) t(semestre, semestre_ordem, dt_inicio, dt_fim, meses_previstos, situacao_semestre, semestre_anterior);
CREATE OR REPLACE TEMP TABLE produtos AS
SELECT * FROM (VALUES
 ('GASOLINA','Gasolina comum',1,'R$ / litro'),
 ('GASOLINA ADITIVADA','Gasolina aditivada',2,'R$ / litro'),
 ('ETANOL','Etanol hidratado',3,'R$ / litro'),
 ('DIESEL','Diesel S500',4,'R$ / litro'),
 ('DIESEL S10','Diesel S10',5,'R$ / litro')
) t(produto_original, produto, produto_ordem, unidade_esperada);
CREATE OR REPLACE TEMP TABLE meses AS
SELECT d::DATE AS mes_ref FROM range(DATE '2021-10-01', DATE '2026-11-01', INTERVAL 1 MONTH) t(d);

-- =============== leitura dos originais (com arquivo e linha de origem) ===============
CREATE OR REPLACE TEMP TABLE bruto AS
SELECT *, row_number() OVER (PARTITION BY filename) + 1 AS linha_arquivo FROM (
SELECT * FROM read_csv('data/raw/lpc/semestral/ca-2021-02.csv', delim=';', header=true, all_varchar=true,
       encoding='latin-1', filename=true, quote='"',
       names=['regiao','uf','municipio','revenda','cnpj','rua','numero','complemento','bairro','cep',
              'produto','data_coleta','valor_venda','valor_compra','unidade','bandeira'])
UNION ALL BY NAME
SELECT * FROM read_csv(['data/extracted/lpc/semestral/precos-semestrais-ca/precos-semestrais-ca-2022-01.csv',
                        'data/extracted/lpc/semestral/ca-2022-02/ca-2022-02.csv',
                        'data/raw/lpc/mensal/*/*'], delim=';', header=true, all_varchar=true,
       encoding='utf-8', filename=true, quote='"',
       names=['regiao','uf','municipio','revenda','cnpj','rua','numero','complemento','bairro','cep',
              'produto','data_coleta','valor_venda','valor_compra','unidade','bandeira']));

CREATE OR REPLACE TEMP TABLE b2 AS
SELECT regexp_replace(replace(filename,'\','/'), '^data/(raw|extracted)/lpc/', '') AS arquivo_origem, linha_arquivo,
       regiao, uf, municipio, revenda, cnpj, rua, numero, complemento, bairro, cep, produto, data_coleta, valor_venda, valor_compra, unidade, bandeira,
       coalesce(regiao,'')||coalesce(uf,'')||coalesce(municipio,'')||coalesce(cnpj,'')||coalesce(produto,'')||coalesce(data_coleta,'')||coalesce(valor_venda,'') = '' AS linha_vazia,
       try_strptime(data_coleta, '%d/%m/%Y')::DATE AS data_coleta_dt,
       try_cast(replace(valor_venda, ',', '.') AS DOUBLE) AS preco
FROM bruto;

-- T1: linhas totalmente vazias (sem nenhum campo) -> nao sao registros; so vao para o log
COPY (SELECT arquivo_origem, count(*) AS linhas_vazias, min(linha_arquivo) AS primeira_linha, max(linha_arquivo) AS ultima_linha,
             'Linhas com os 16 campos vazios (apenas separadores ";") no fim do arquivo; sem nenhum dado. Nao carregadas como registro. Original intacto.' AS tratamento
      FROM b2 WHERE linha_vazia GROUP BY 1)
TO 'data/processed/qualidade/lpc_linhas_vazias.csv' (HEADER, DELIMITER ';');

CREATE OR REPLACE TEMP TABLE reg AS
SELECT b.*, regexp_replace(b.cnpj, '[^0-9]', '', 'g') AS cnpj_normalizado, upper(trim(b.uf)) AS uf_sigla, upper(trim(b.municipio)) AS municipio_norm
FROM b2 b WHERE NOT linha_vazia;

-- contagem por etapa (antes de qualquer filtro)
CREATE OR REPLACE TEMP TABLE etapas (ordem INT, etapa VARCHAR, regra VARCHAR, registros BIGINT);
INSERT INTO etapas SELECT 1, 'Linhas lidas dos arquivos (sem cabecalho)', 'todas', count(*) FROM b2;
INSERT INTO etapas SELECT 2, 'Linhas totalmente vazias', 'T1: nao sao registros; log em lpc_linhas_vazias.csv', count(*) FROM b2 WHERE linha_vazia;
INSERT INTO etapas SELECT 3, 'Registros com dados', '-', count(*) FROM reg;
INSERT INTO etapas SELECT 4, 'Fora do periodo (antes de 01/10/2021 ou depois de 31/10/2026)', 'T2: fora do recorte; nao carregados', count(*) FROM reg WHERE data_coleta_dt < DATE '2021-10-01' OR data_coleta_dt > DATE '2026-10-31';
INSERT INTO etapas SELECT 5, 'GNV no periodo', 'T3: produto fora desta versao (D06); nao carregado', count(*) FROM reg WHERE data_coleta_dt BETWEEN DATE '2021-10-01' AND DATE '2026-10-31' AND produto = 'GNV';
INSERT INTO etapas SELECT 6, 'Outros produtos nao aprovados', 'T3', count(*) FROM reg WHERE data_coleta_dt BETWEEN DATE '2021-10-01' AND DATE '2026-10-31' AND produto NOT IN (SELECT produto_original FROM produtos) AND produto <> 'GNV';
INSERT INTO etapas SELECT 7, 'Data de coleta invalida', 'T2', count(*) FROM reg WHERE data_coleta_dt IS NULL;

-- =============== base consolidada (5 produtos, recorte) com flags ===============
CREATE OR REPLACE TEMP TABLE base AS
SELECT r.arquivo_origem, r.linha_arquivo,
       r.data_coleta_dt AS data_coleta, strftime(r.data_coleta_dt, '%Y-%m') AS ano_mes, s.semestre, s.semestre_ordem,
       r.regiao, r.uf_sigla, u.uf_codigo_ibge, u.uf_nome, r.municipio_norm AS municipio,
       r.cnpj_normalizado, r.revenda, r.bandeira,
       p.produto, r.produto AS produto_original, p.produto_ordem, r.unidade,
       r.valor_venda AS valor_venda_original, r.preco,
       count(*) OVER dup AS n_copias_identicas, row_number() OVER (PARTITION BY r.regiao,r.uf,r.municipio,r.revenda,r.cnpj,r.rua,r.numero,r.complemento,r.bairro,r.cep,r.produto,r.data_coleta,r.valor_venda,r.valor_compra,r.unidade,r.bandeira ORDER BY r.arquivo_origem, r.linha_arquivo) AS ordem_copia,
       count(DISTINCT r.valor_venda) OVER (PARTITION BY r.cnpj_normalizado, r.produto, r.data_coleta_dt) AS n_precos_mesmo_posto_dia
FROM reg r
JOIN produtos p ON p.produto_original = r.produto
JOIN semestres s ON r.data_coleta_dt BETWEEN s.dt_inicio AND s.dt_fim
LEFT JOIN uf u ON u.sigla = r.uf_sigla
WINDOW dup AS (PARTITION BY r.regiao,r.uf,r.municipio,r.revenda,r.cnpj,r.rua,r.numero,r.complemento,r.bairro,r.cep,r.produto,r.data_coleta,r.valor_venda,r.valor_compra,r.unidade,r.bandeira);

CREATE OR REPLACE TEMP TABLE base2 AS
SELECT *,
       median(preco) OVER (PARTITION BY produto, ano_mes, uf_sigla) AS mediana_uf_mes,
       n_copias_identicas > 1 AND ordem_copia > 1 AS duplicada_exata_excedente,
       n_precos_mesmo_posto_dia > 1 AS conflito_preco_mesmo_posto_dia,
       (preco IS NULL OR preco <= 0) AS preco_invalido,
       (unidade <> 'R$ / litro') AS unidade_divergente,
       uf_codigo_ibge IS NULL AS uf_invalida
FROM base;

CREATE OR REPLACE TEMP TABLE lpc AS
SELECT *,
       (preco < 0.5*mediana_uf_mes OR preco > 2*mediana_uf_mes) AS alerta_preco_atipico,
       CASE WHEN preco_invalido THEN 'nao: preco nulo, nao numerico ou <= 0'
            WHEN unidade_divergente THEN 'nao: unidade diferente de R$/litro'
            WHEN uf_invalida THEN 'nao: UF sem codigo IBGE'
            WHEN duplicada_exata_excedente THEN 'nao: copia identica de outro registro (16 campos iguais); a primeira ocorrencia e mantida'
            ELSE 'sim' END AS incluido_no_calculo
FROM base2;

COPY (SELECT * EXCLUDE (n_precos_mesmo_posto_dia, mediana_uf_mes) FROM lpc ORDER BY data_coleta, uf_sigla, municipio, produto_ordem)
TO 'data/processed/lpc_registros.parquet' (FORMAT parquet, COMPRESSION zstd);

INSERT INTO etapas SELECT 8, 'Base consolidada (5 produtos, recorte)', 'todas mantidas em lpc_registros.parquet', count(*) FROM lpc;
INSERT INTO etapas SELECT 9, 'Copias identicas excedentes', 'T4: fora do calculo, mantidas na base com flag; log lpc_duplicadas_exatas.csv', count(*) FROM lpc WHERE duplicada_exata_excedente;
INSERT INTO etapas SELECT 10, 'Preco invalido / unidade divergente / UF invalida', 'T5', count(*) FROM lpc WHERE preco_invalido OR unidade_divergente OR uf_invalida;
INSERT INTO etapas SELECT 11, 'Conflito de preco no mesmo posto, produto e dia', 'T6: mantidos no calculo; so alerta (log)', count(*) FROM lpc WHERE conflito_preco_mesmo_posto_dia;
INSERT INTO etapas SELECT 12, 'Preco atipico (<0,5x ou >2x a mediana UF-mes-produto)', 'T7: mantidos no calculo; so alerta (log)', count(*) FROM lpc WHERE alerta_preco_atipico;
INSERT INTO etapas SELECT 13, 'Registros validos usados no calculo', 'incluido_no_calculo = sim', count(*) FROM lpc WHERE incluido_no_calculo = 'sim';
COPY (SELECT * FROM etapas ORDER BY ordem) TO 'data/processed/qualidade/lpc_log_tratamento.csv' (HEADER, DELIMITER ';');

COPY (SELECT arquivo_origem, linha_arquivo, ordem_copia, n_copias_identicas, data_coleta, uf_sigla, municipio, cnpj_normalizado, revenda, produto, valor_venda_original, incluido_no_calculo
      FROM lpc WHERE n_copias_identicas > 1 ORDER BY arquivo_origem, cnpj_normalizado, produto, data_coleta, ordem_copia)
TO 'data/processed/qualidade/lpc_duplicadas_exatas.csv' (HEADER, DELIMITER ';');
COPY (SELECT arquivo_origem, linha_arquivo, data_coleta, uf_sigla, municipio, cnpj_normalizado, revenda, produto, valor_venda_original, incluido_no_calculo
      FROM lpc WHERE conflito_preco_mesmo_posto_dia ORDER BY cnpj_normalizado, produto, data_coleta, linha_arquivo)
TO 'data/processed/qualidade/lpc_conflitos_mesmo_posto_dia.csv' (HEADER, DELIMITER ';');
COPY (SELECT arquivo_origem, linha_arquivo, data_coleta, uf_sigla, municipio, cnpj_normalizado, revenda, produto, valor_venda_original, round(mediana_uf_mes, 3) AS mediana_uf_mes_produto, incluido_no_calculo
      FROM lpc WHERE alerta_preco_atipico ORDER BY produto, data_coleta)
TO 'data/processed/qualidade/lpc_precos_atipicos.csv' (HEADER, DELIMITER ';');

-- =============== agregacoes (somente incluido_no_calculo = sim) ===============
CREATE OR REPLACE TEMP TABLE v AS SELECT * FROM lpc WHERE incluido_no_calculo = 'sim';

-- mensal por municipio (base para filtros e para municipios comuns)
COPY (SELECT ano_mes, semestre, uf_codigo_ibge, uf_sigla, municipio, produto, produto_original,
             round(avg(preco), 4) AS preco_medio, count(*) AS registros, count(DISTINCT cnpj_normalizado) AS postos,
             round(min(preco), 3) AS preco_min, round(max(preco), 3) AS preco_max
      FROM v GROUP BY ALL ORDER BY ano_mes, uf_codigo_ibge, municipio, produto)
TO 'data/processed/preco_mensal_municipio.csv' (HEADER, DELIMITER ';');

-- mensal por UF e Brasil
COPY (SELECT ano_mes, semestre, uf_codigo_ibge, uf_sigla, uf_nome, produto, produto_original, 'R$/litro' AS unidade,
             round(avg(preco), 4) AS preco_medio, count(*) AS registros, count(DISTINCT cnpj_normalizado) AS postos, count(DISTINCT municipio) AS municipios,
             round(min(preco), 3) AS preco_min, round(max(preco), 3) AS preco_max, round(stddev_samp(preco), 4) AS desvio_padrao
      FROM v GROUP BY ALL ORDER BY ano_mes, uf_codigo_ibge, produto)
TO 'data/processed/preco_mensal_uf.csv' (HEADER, DELIMITER ';');
COPY (SELECT ano_mes, semestre, produto, produto_original, 'R$/litro' AS unidade,
             round(avg(preco), 4) AS preco_medio, count(*) AS registros, count(DISTINCT cnpj_normalizado) AS postos,
             count(DISTINCT uf_sigla || '|' || municipio) AS municipios, count(DISTINCT uf_sigla) AS ufs,
             round(min(preco), 3) AS preco_min, round(max(preco), 3) AS preco_max, round(stddev_samp(preco), 4) AS desvio_padrao
      FROM v GROUP BY ALL ORDER BY ano_mes, produto)
TO 'data/processed/preco_mensal_brasil.csv' (HEADER, DELIMITER ';');

-- semestral: media simples dos registros do semestre + variacao com municipios comuns
CREATE OR REPLACE TEMP TABLE mun_sem AS
SELECT semestre, uf_sigla, municipio, produto, sum(preco) AS soma, count(*) AS n FROM v GROUP BY ALL;

-- municipios comuns: presentes (com ao menos 1 registro valido do produto) no semestre e no anterior
CREATE OR REPLACE TEMP TABLE comuns AS
SELECT s.semestre, a.uf_sigla, a.municipio, a.produto, a.soma AS soma_atual, a.n AS n_atual, p.soma AS soma_ant, p.n AS n_ant
FROM semestres s
JOIN mun_sem a ON a.semestre = s.semestre
JOIN mun_sem p ON p.semestre = s.semestre_anterior AND p.uf_sigla = a.uf_sigla AND p.municipio = a.municipio AND p.produto = a.produto;

CREATE OR REPLACE TEMP TABLE sem_uf AS
SELECT semestre, semestre_ordem, uf_codigo_ibge, uf_sigla, uf_nome, produto, produto_original,
       avg(preco) AS preco_medio, count(*) AS registros, count(DISTINCT cnpj_normalizado) AS postos, count(DISTINCT municipio) AS municipios,
       count(DISTINCT ano_mes) AS meses_com_dado, min(preco) AS preco_min, max(preco) AS preco_max
FROM v GROUP BY ALL;
CREATE OR REPLACE TEMP TABLE com_uf AS
SELECT semestre, uf_sigla, produto, count(*) AS municipios_comuns,
       sum(soma_atual)/sum(n_atual) AS preco_atual_comuns, sum(soma_ant)/sum(n_ant) AS preco_anterior_comuns
FROM comuns GROUP BY ALL;

COPY (
SELECT a.semestre, a.semestre_ordem, s.situacao_semestre, s.meses_previstos, a.meses_com_dado,
       a.uf_codigo_ibge, a.uf_sigla, a.uf_nome, a.produto, a.produto_original, 'R$/litro' AS unidade,
       round(a.preco_medio, 4) AS preco_medio, a.registros, a.postos, a.municipios,
       round(a.preco_min, 3) AS preco_min, round(a.preco_max, 3) AS preco_max,
       CASE WHEN ok THEN c.municipios_comuns END AS municipios_comuns,
       CASE WHEN ok THEN round(c.preco_atual_comuns, 4) END AS preco_medio_atual_municipios_comuns,
       CASE WHEN ok THEN round(c.preco_anterior_comuns, 4) END AS preco_medio_anterior_municipios_comuns,
       CASE WHEN ok THEN round(100*(c.preco_atual_comuns/c.preco_anterior_comuns - 1), 4) END AS variacao_pct_municipios_comuns,
       CASE WHEN s.meses_previstos < 6 OR ps.meses_previstos < 6 THEN 'Variação não comparável'
            WHEN c.municipios_comuns IS NULL THEN 'Variação não calculável: nenhum município comum'
            ELSE 'Calculada' END AS situacao_variacao,
       CASE WHEN ok AND c.municipios_comuns < 3 THEN 'Baixa comparabilidade: variação baseada em menos de 3 municípios comuns' END AS aviso_comparabilidade
FROM (SELECT *, NULL AS x FROM sem_uf) a
JOIN semestres s USING (semestre)
LEFT JOIN semestres ps ON ps.semestre = s.semestre_anterior
LEFT JOIN com_uf c ON c.semestre = a.semestre AND c.uf_sigla = a.uf_sigla AND c.produto = a.produto,
LATERAL (SELECT s.meses_previstos = 6 AND ps.meses_previstos = 6 AND c.municipios_comuns IS NOT NULL AS ok)
ORDER BY a.semestre_ordem, a.uf_codigo_ibge, a.produto)
TO 'data/processed/preco_semestral_uf.csv' (HEADER, DELIMITER ';');

CREATE OR REPLACE TEMP TABLE sem_br AS
SELECT semestre, semestre_ordem, produto, produto_original,
       avg(preco) AS preco_medio, count(*) AS registros, count(DISTINCT cnpj_normalizado) AS postos,
       count(DISTINCT uf_sigla || '|' || municipio) AS municipios, count(DISTINCT uf_sigla) AS ufs, count(DISTINCT ano_mes) AS meses_com_dado,
       min(preco) AS preco_min, max(preco) AS preco_max
FROM v GROUP BY ALL;
CREATE OR REPLACE TEMP TABLE com_br AS
SELECT semestre, produto, count(*) AS municipios_comuns,
       sum(soma_atual)/sum(n_atual) AS preco_atual_comuns, sum(soma_ant)/sum(n_ant) AS preco_anterior_comuns
FROM comuns GROUP BY ALL;
COPY (
SELECT a.semestre, a.semestre_ordem, s.situacao_semestre, s.meses_previstos, a.meses_com_dado,
       a.produto, a.produto_original, 'R$/litro' AS unidade,
       round(a.preco_medio, 4) AS preco_medio, a.registros, a.postos, a.municipios, a.ufs,
       round(a.preco_min, 3) AS preco_min, round(a.preco_max, 3) AS preco_max,
       CASE WHEN ok THEN c.municipios_comuns END AS municipios_comuns,
       CASE WHEN ok THEN round(c.preco_atual_comuns, 4) END AS preco_medio_atual_municipios_comuns,
       CASE WHEN ok THEN round(c.preco_anterior_comuns, 4) END AS preco_medio_anterior_municipios_comuns,
       CASE WHEN ok THEN round(100*(c.preco_atual_comuns/c.preco_anterior_comuns - 1), 4) END AS variacao_pct_municipios_comuns,
       CASE WHEN s.meses_previstos < 6 OR ps.meses_previstos < 6 THEN 'Variação não comparável'
            WHEN c.municipios_comuns IS NULL THEN 'Variação não calculável: nenhum município comum'
            ELSE 'Calculada' END AS situacao_variacao,
       CASE WHEN ok AND c.municipios_comuns < 3 THEN 'Baixa comparabilidade: variação baseada em menos de 3 municípios comuns' END AS aviso_comparabilidade
FROM sem_br a
JOIN semestres s USING (semestre)
LEFT JOIN semestres ps ON ps.semestre = s.semestre_anterior
LEFT JOIN com_br c ON c.semestre = a.semestre AND c.produto = a.produto,
LATERAL (SELECT s.meses_previstos = 6 AND ps.meses_previstos = 6 AND c.municipios_comuns IS NOT NULL AS ok)
ORDER BY a.produto, a.semestre_ordem)
TO 'data/processed/preco_semestral_brasil.csv' (HEADER, DELIMITER ';');

-- semestral por municipio (apoio a filtros e ao assistente)
COPY (SELECT semestre, uf_codigo_ibge, uf_sigla, municipio, produto, round(avg(preco), 4) AS preco_medio, count(*) AS registros,
             count(DISTINCT cnpj_normalizado) AS postos, count(DISTINCT ano_mes) AS meses_com_dado
      FROM v GROUP BY ALL ORDER BY semestre, uf_codigo_ibge, municipio, produto)
TO 'data/processed/preco_semestral_municipio.csv' (HEADER, DELIMITER ';');

-- =============== cobertura mensal (grade completa mes x UF x produto) ===============
CREATE OR REPLACE TEMP TABLE cob_uf AS
SELECT strftime(m.mes_ref, '%Y-%m') AS ano_mes, u.uf_codigo_ibge, u.sigla AS uf_sigla, u.uf_nome, p.produto,
       coalesce(x.registros, 0) AS registros, coalesce(x.postos, 0) AS postos, coalesce(x.municipios, 0) AS municipios
FROM meses m CROSS JOIN uf u CROSS JOIN produtos p
LEFT JOIN (SELECT ano_mes, uf_sigla, produto, count(*) registros, count(DISTINCT cnpj_normalizado) postos, count(DISTINCT municipio) municipios
           FROM v GROUP BY ALL) x
  ON x.ano_mes = strftime(m.mes_ref, '%Y-%m') AND x.uf_sigla = u.sigla AND x.produto = p.produto;
-- referencia (D17): mediana mensal calculada separadamente por UF x produto (Brasil: por produto), sobre os meses do recorte com coleta;
-- o alerta so sinaliza: nao exclui registros nem altera medias; alerta abaixo de 90% (parametro documentado; calibrado contra os periodos da auditoria)
COPY (
SELECT c.*, r.mediana_postos_recorte, r.mediana_municipios_recorte,
       round(c.postos / nullif(r.mediana_postos_recorte, 0), 3) AS razao_postos_mediana,
       round(c.municipios / nullif(r.mediana_municipios_recorte, 0), 3) AS razao_municipios_mediana,
       CASE WHEN c.registros = 0 THEN 'Sem coleta no mês'
            WHEN c.postos < 0.9*r.mediana_postos_recorte OR c.municipios < 0.9*r.mediana_municipios_recorte THEN 'Cobertura reduzida'
            ELSE 'Normal' END AS alerta_cobertura
FROM cob_uf c JOIN (SELECT uf_sigla, produto, median(postos) AS mediana_postos_recorte, median(municipios) AS mediana_municipios_recorte FROM cob_uf WHERE registros > 0 GROUP BY ALL) r USING (uf_sigla, produto)
ORDER BY ano_mes, uf_codigo_ibge, produto)
TO 'data/processed/cobertura_mensal_uf.csv' (HEADER, DELIMITER ';');

CREATE OR REPLACE TEMP TABLE cob_br AS
SELECT strftime(m.mes_ref, '%Y-%m') AS ano_mes, p.produto,
       coalesce(x.registros, 0) AS registros, coalesce(x.postos, 0) AS postos, coalesce(x.municipios, 0) AS municipios, coalesce(x.ufs, 0) AS ufs
FROM meses m CROSS JOIN produtos p
LEFT JOIN (SELECT ano_mes, produto, count(*) registros, count(DISTINCT cnpj_normalizado) postos, count(DISTINCT uf_sigla||'|'||municipio) municipios, count(DISTINCT uf_sigla) ufs
           FROM v GROUP BY ALL) x ON x.ano_mes = strftime(m.mes_ref, '%Y-%m') AND x.produto = p.produto;
COPY (
SELECT c.*, r.mediana_postos_recorte, r.mediana_municipios_recorte,
       round(c.postos / nullif(r.mediana_postos_recorte, 0), 3) AS razao_postos_mediana,
       round(c.municipios / nullif(r.mediana_municipios_recorte, 0), 3) AS razao_municipios_mediana,
       CASE WHEN c.registros = 0 THEN 'Sem coleta no mês'
            WHEN c.postos < 0.9*r.mediana_postos_recorte OR c.municipios < 0.9*r.mediana_municipios_recorte THEN 'Cobertura reduzida'
            ELSE 'Normal' END AS alerta_cobertura
FROM cob_br c JOIN (SELECT produto, median(postos) AS mediana_postos_recorte, median(municipios) AS mediana_municipios_recorte FROM cob_br WHERE registros > 0 GROUP BY ALL) r USING (produto)
ORDER BY produto, ano_mes)
TO 'data/processed/cobertura_mensal_brasil.csv' (HEADER, DELIMITER ';');

SELECT * FROM read_csv('data/processed/qualidade/lpc_log_tratamento.csv', delim=';', header=true);
