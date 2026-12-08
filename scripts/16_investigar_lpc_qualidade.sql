-- Investigacao de qualidade do LPC no recorte (somente leitura; nada e gravado em data/processed).
-- Executar da raiz: duckdb -no-agent -c ".read scripts/16_investigar_lpc_qualidade.sql"
.mode box
.maxrows 100
SET preserve_insertion_order = true;
CREATE OR REPLACE TEMP TABLE lpc AS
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
CREATE OR REPLACE TEMP TABLE l2 AS
SELECT *, try_strptime(data_coleta, '%d/%m/%Y')::DATE AS dt,
       try_cast(replace(valor_venda, ',', '.') AS DOUBLE) AS pv,
       regexp_replace(replace(filename,'\','/'), '^data/(raw|extracted)/lpc/', '') AS arq,
       regexp_replace(cnpj, '[^0-9]', '', 'g') AS cnpj_num
FROM lpc;

SELECT '=== 1. linhas totalmente vazias por arquivo ===' x;
SELECT arq, count(*) n, min(linha_arquivo) primeira_linha, max(linha_arquivo) ultima_linha, max(linha_arquivo) = (SELECT max(linha_arquivo) FROM l2 b WHERE b.arq = a.arq) no_fim_do_arquivo
FROM l2 a WHERE coalesce(regiao,'')||coalesce(uf,'')||coalesce(municipio,'')||coalesce(cnpj,'')||coalesce(produto,'')||coalesce(data_coleta,'')||coalesce(valor_venda,'') = ''
GROUP BY arq;

CREATE OR REPLACE TEMP TABLE dados AS SELECT * FROM l2
WHERE coalesce(regiao,'')||coalesce(uf,'')||coalesce(municipio,'')||coalesce(cnpj,'')||coalesce(produto,'')||coalesce(data_coleta,'')||coalesce(valor_venda,'') <> '';

SELECT '=== 2. duplicadas exatas (16 colunas iguais): grupos ===' x;
CREATE OR REPLACE TEMP TABLE dup AS
SELECT *, count(*) OVER w AS n_copias, row_number() OVER w AS ordem
FROM dados WINDOW w AS (PARTITION BY regiao,uf,municipio,revenda,cnpj,rua,numero,complemento,bairro,cep,produto,data_coleta,valor_venda,valor_compra,unidade,bandeira);
SELECT count(*) FILTER (WHERE n_copias > 1) linhas_em_grupos, count(*) FILTER (WHERE ordem > 1) copias_excedentes,
       count(DISTINCT arq) FILTER (WHERE n_copias > 1) arquivos FROM dup;
SELECT arq, uf, municipio, cnpj, produto, data_coleta, valor_venda, n_copias, string_agg(linha_arquivo::VARCHAR, ',' ORDER BY linha_arquivo) linhas
FROM dup WHERE n_copias > 1 GROUP BY ALL ORDER BY arq, uf, municipio, produto;
SELECT '=== 2b. duplicadas: mesma chave em arquivos diferentes? ===' x;
SELECT count(*) FROM (SELECT regiao,uf,municipio,cnpj,produto,data_coleta,valor_venda, count(DISTINCT arq) na FROM dados GROUP BY ALL) WHERE na > 1;

SELECT '=== 3. mesmo posto + produto + data com precos diferentes (conflito) ===' x;
SELECT count(*) chaves_conflitantes, sum(n) linhas FROM (
  SELECT cnpj_num, produto, dt, count(*) n, count(DISTINCT valor_venda) nv FROM dados GROUP BY ALL) WHERE nv > 1;
SELECT cnpj_num, produto, dt, count(*) n, string_agg(DISTINCT valor_venda, ' | ') precos, string_agg(DISTINCT municipio, ' | ') mun
FROM dados GROUP BY cnpj_num, produto, dt HAVING count(DISTINCT valor_venda) > 1 LIMIT 15;
SELECT '=== 3b. mesmo posto + produto no mesmo mes, datas diferentes (coletas multiplas no mes) ===' x;
SELECT produto, count(*) FILTER (WHERE n > 1) postos_mes_com_mais_de_1_coleta, count(*) postos_mes, max(n) max_coletas
FROM (SELECT cnpj_num, produto, date_trunc('month', dt) m, count(*) n FROM dados GROUP BY ALL) GROUP BY 1 ORDER BY 1;

SELECT '=== 3c. registros completos dos conflitos (Taubate) ===' x;
SELECT arq, linha_arquivo, municipio, revenda, cnpj, rua, numero, bairro, produto, data_coleta, valor_venda, bandeira FROM dados WHERE cnpj_num='00008226000139' AND dt BETWEEN DATE '2024-06-01' AND DATE '2024-06-30' ORDER BY produto, dt, linha_arquivo;
SELECT '=== 3d. contexto das duplicadas exatas: todas as linhas do posto no mes ===' x;
SELECT arq, linha_arquivo, cnpj, revenda, rua, numero, produto, data_coleta, valor_venda, bandeira FROM dados WHERE cnpj_num IN ('03328588000103','03796423000158') AND dt BETWEEN DATE '2024-06-01' AND DATE '2024-06-30' AND produto='GASOLINA' ORDER BY cnpj_num, dt, linha_arquivo;
SELECT '=== 4. datas, precos, unidades, produtos no recorte ===' x;
SELECT count(*) linhas_dados, count(*) FILTER (WHERE dt IS NULL) datas_invalidas,
       count(*) FILTER (WHERE dt < DATE '2021-10-01' OR dt > DATE '2026-10-31') fora_recorte,
       count(*) FILTER (WHERE pv IS NULL) preco_nao_numerico, count(*) FILTER (WHERE pv <= 0) preco_le_zero,
       count(*) FILTER (WHERE cnpj_num = '' OR cnpj_num IS NULL) sem_cnpj, count(*) FILTER (WHERE length(cnpj_num) <> 14) cnpj_tamanho_errado,
       count(*) FILTER (WHERE coalesce(trim(municipio),'') = '') sem_municipio, count(*) FILTER (WHERE coalesce(trim(uf),'') = '') sem_uf
FROM dados;
SELECT '=== 4b. data da coleta x mes do arquivo (mensais) ===' x;
SELECT count(*) FILTER (WHERE arq LIKE 'mensal/%' AND try_cast(regexp_extract(arq, 'mensal/(\d{4})/', 1) AS INT) <> year(dt)) ano_diverge,
       count(*) FILTER (WHERE arq LIKE 'mensal/%' AND try_cast(coalesce(nullif(regexp_extract(arq, '-(\d{2})\.csv$', 1),''), regexp_extract(arq, 'mensal/\d{4}/(\d{2})-', 1)) AS INT) <> month(dt)) mes_diverge
FROM dados;
SELECT '=== 4c. produto x unidade ===' x;
SELECT produto, unidade, count(*) n, round(min(pv),3) pmin, round(quantile_cont(pv,0.001),3) p001, round(median(pv),3) mediana, round(quantile_cont(pv,0.999),3) p999, round(max(pv),3) pmax
FROM dados WHERE dt BETWEEN DATE '2021-10-01' AND DATE '2026-10-31' GROUP BY ALL ORDER BY 1;
SELECT '=== 4d. outliers: preco fora de [0.5x, 2x] da mediana do produto no mes e UF ===' x;
WITH b AS (SELECT *, median(pv) OVER (PARTITION BY produto, date_trunc('month', dt), uf) med FROM dados WHERE dt BETWEEN DATE '2021-10-01' AND DATE '2026-10-31' AND pv > 0)
SELECT produto, count(*) FILTER (WHERE pv < 0.5*med OR pv > 2*med) fora, count(*) FILTER (WHERE pv < 0.7*med OR pv > 1.5*med) fora_amplo, count(*) n FROM b GROUP BY 1 ORDER BY 1;
WITH b AS (SELECT *, median(pv) OVER (PARTITION BY produto, date_trunc('month', dt), uf) med FROM dados WHERE dt BETWEEN DATE '2021-10-01' AND DATE '2026-10-31' AND pv > 0)
SELECT arq, uf, municipio, produto, data_coleta, valor_venda, round(med,3) mediana_uf_mes FROM b WHERE pv < 0.5*med OR pv > 2*med ORDER BY produto LIMIT 30;

SELECT '=== 5. UF e municipio: consistencia de grafia ===' x;
SELECT string_agg(DISTINCT uf, ',' ORDER BY uf) ufs, count(DISTINCT uf) n FROM dados;
SELECT '-- municipios cuja grafia varia so por caixa/acento/espaco:' x;
SELECT uf, strip_accents(upper(trim(municipio))) chave, count(DISTINCT municipio) grafias, string_agg(DISTINCT municipio, ' | ') variantes
FROM dados GROUP BY 1, 2 HAVING count(DISTINCT municipio) > 1 ORDER BY 1 LIMIT 40;
SELECT '-- total de chaves com mais de uma grafia:' x;
SELECT count(*) FROM (SELECT uf, strip_accents(upper(trim(municipio))) k FROM dados GROUP BY ALL HAVING count(DISTINCT municipio) > 1);
SELECT '=== 6. nomes de produto por arquivo ===' x;
SELECT produto, count(DISTINCT arq) arquivos, count(*) n FROM dados GROUP BY 1 ORDER BY 1;
