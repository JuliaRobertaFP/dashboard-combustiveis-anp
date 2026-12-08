-- Teste: o "ÓLEO DIESEL / POSTO REVENDEDOR" do arquivo de segmento inclui diesel maritimo / nao rodoviario?
-- Compara celula a celula (mes x UF) com o SIMP (Bandeirado+Bandeira Branca) decomposto por codigo de produto.
-- Executar da raiz: duckdb -no-agent -c ".read scripts/09_diesel_segmento.sql"
.read scripts/08_comparar_simp_segmento.sql
.mode box
SELECT '=== DIESEL ===';
CREATE OR REPLACE TEMP TABLE dsimp AS
SELECT CAST("Ano" AS INT)*100+CAST("Mês" AS INT) ym, "UF Destino" sigla,
  sum(q) FILTER (WHERE cod IN ('820101034','820101033','820101012','820101013')) rodov,
  sum(q) FILTER (WHERE cod = '420201001') maritimo_dma,
  sum(q) FILTER (WHERE cod NOT IN ('820101034','820101033','820101012','820101013','420201001')) outros_nao_rodov
FROM (SELECT *, "Código do Produto" cod, try_cast(replace("Quantidade de Produto (mil m³)",',','.') AS DOUBLE)*1000 q FROM simp
      WHERE "Nome do Produto"='Diesel B' AND "Mercado Destinatário" LIKE 'POSTO DE COMBUST%')
GROUP BY ALL;
CREATE OR REPLACE TEMP TABLE dcmp AS
SELECT c.ym, c.sigla, c.seg_m3, coalesce(d.rodov,0) rodov, coalesce(d.maritimo_dma,0) dma, coalesce(d.outros_nao_rodov,0) outros
FROM cmp c LEFT JOIN dsimp d USING (ym, sigla)
WHERE c.segmento='POSTO REVENDEDOR' AND c.produto='ÓLEO DIESEL' AND c.ym BETWEEN 202110 AND 202610;
-- Nas celulas em que o SIMP tem diesel maritimo/nao rodoviario para postos, o segmento bate com qual soma?
SELECT count(*) celulas_com_nao_rodov,
  count(*) FILTER (WHERE abs(seg_m3-rodov)<0.5) seg_igual_so_rodov,
  count(*) FILTER (WHERE abs(seg_m3-(rodov+dma+outros))<0.5) seg_igual_com_nao_rodov,
  count(*) FILTER (WHERE abs(seg_m3-rodov)<abs(seg_m3-(rodov+dma+outros))) mais_perto_so_rodov,
  count(*) FILTER (WHERE abs(seg_m3-rodov)>abs(seg_m3-(rodov+dma+outros))) mais_perto_com_nao_rodov
FROM dcmp WHERE dma+outros > 0.5;
SELECT sigla, count(*) meses, round(sum(dma)) dma_m3, round(sum(outros)) outros_m3, round(sum(seg_m3)) seg, round(sum(rodov)) rodov,
  count(*) FILTER (WHERE abs(seg_m3-rodov)<0.5) igual_rodov, count(*) FILTER (WHERE abs(seg_m3-(rodov+dma+outros))<0.5) igual_total
FROM dcmp WHERE dma+outros > 0.5 GROUP BY 1 ORDER BY dma_m3 DESC;
