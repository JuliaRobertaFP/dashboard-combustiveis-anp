-- Validacao dos arquivos LPC (somente leitura). Executar da raiz do projeto:
--   duckdb -no-agent -c ".read scripts/03_validar_lpc.sql"
-- Gera tabelas de perfil em docs/validacao/. Nao grava dados tratados.
SET preserve_insertion_order=false;
CREATE OR REPLACE TEMP TABLE lpc AS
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
              'produto','data_coleta','valor_venda','valor_compra','unidade','bandeira']);

CREATE OR REPLACE TEMP TABLE lpc2 AS
SELECT *, try_strptime(data_coleta, '%d/%m/%Y')::DATE AS dt,
       try_cast(replace(valor_venda, ',', '.') AS DOUBLE) AS pv,
       regexp_replace(replace(filename,'\','/'), '^data/(raw|extracted)/lpc/', '') AS arq
FROM lpc;

-- 1. Perfil por arquivo
COPY (
SELECT arq, any_value(filename) AS caminho, count(*) AS linhas,
       min(dt) AS data_min, max(dt) AS data_max,
       count(*) FILTER (WHERE dt IS NULL) AS datas_invalidas,
       count(*) FILTER (WHERE pv IS NULL) AS preco_nao_numerico,
       count(*) FILTER (WHERE pv <= 0) AS preco_zero_ou_negativo,
       count(*) FILTER (WHERE coalesce(trim(valor_compra),'') <> '') AS valor_compra_preenchido,
       count(DISTINCT uf) AS n_uf, count(DISTINCT uf || '|' || municipio) AS n_municipios,
       count(DISTINCT regexp_replace(cnpj, '[^0-9]', '', 'g')) AS n_cnpj,
       string_agg(DISTINCT produto, ' | ' ORDER BY produto) AS produtos,
       string_agg(DISTINCT unidade, ' | ') AS unidades
FROM lpc2 GROUP BY arq ORDER BY data_min
) TO 'docs/validacao/lpc_perfil_por_arquivo.csv' (HEADER, DELIMITER ';');

-- 2. Linhas por mes x produto (recorte out/2021-out/2026)
COPY (
SELECT strftime(dt, '%Y-%m') AS mes, produto, count(*) AS registros,
       count(DISTINCT regexp_replace(cnpj, '[^0-9]', '', 'g')) AS postos,
       count(DISTINCT uf || '|' || municipio) AS municipios, count(DISTINCT uf) AS ufs,
       round(min(pv),3) AS preco_min, round(max(pv),3) AS preco_max
FROM lpc2 WHERE dt BETWEEN DATE '2021-10-01' AND DATE '2026-10-31'
GROUP BY ALL ORDER BY mes, produto
) TO 'docs/validacao/lpc_mes_produto.csv' (HEADER, DELIMITER ';');

-- 3. Meses que aparecem em mais de um arquivo (risco de duplicidade)
COPY (
SELECT strftime(dt, '%Y-%m') AS mes, count(DISTINCT arq) AS n_arquivos_mesmo_produto_grupo,
       string_agg(DISTINCT arq, ' | ') AS arquivos, count(*) AS linhas
FROM lpc2 WHERE dt IS NOT NULL
GROUP BY ALL HAVING count(DISTINCT CASE WHEN arq LIKE '%gasolina%' OR arq LIKE 'ca-%' OR arq LIKE 'precos-semestrais%' THEN arq END) > 1
   OR count(DISTINCT CASE WHEN arq LIKE '%diesel%' OR arq LIKE 'ca-%' OR arq LIKE 'precos-semestrais%' THEN arq END) > 1
ORDER BY mes
) TO 'docs/validacao/lpc_meses_em_varios_arquivos.csv' (HEADER, DELIMITER ';');

-- Resumos no console
SELECT arq, linhas, data_min, data_max, datas_invalidas AS dt_inv, preco_nao_numerico AS p_nn,
       preco_zero_ou_negativo AS p_le0, valor_compra_preenchido AS vc, n_uf, n_municipios AS mun, produtos
FROM read_csv('docs/validacao/lpc_perfil_por_arquivo.csv', delim=';', header=true);
SELECT produto, count(DISTINCT mes) AS meses, min(mes) AS primeiro, max(mes) AS ultimo, sum(registros) AS registros
FROM read_csv('docs/validacao/lpc_mes_produto.csv', delim=';', header=true) GROUP BY produto ORDER BY produto;
SELECT count(*) AS linhas_total, count(*) FILTER (WHERE dt BETWEEN DATE '2021-10-01' AND DATE '2026-10-31') AS linhas_recorte,
       count(*) - count(DISTINCT (regiao,uf,municipio,revenda,cnpj,rua,numero,complemento,bairro,cep,produto,data_coleta,valor_venda,valor_compra,unidade,bandeira)) AS duplicadas_exatas
FROM lpc2;
SELECT * FROM read_csv('docs/validacao/lpc_meses_em_varios_arquivos.csv', delim=';', header=true);
