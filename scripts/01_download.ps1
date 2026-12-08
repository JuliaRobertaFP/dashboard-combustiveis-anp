# Baixa os arquivos aprovados no inventario (docs/inventario_fontes_ANP.md)
# Originais ficam intactos em data/raw/. Manifesto em docs/manifesto_downloads.csv
param([switch]$OnlyMissing)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$raw  = Join-Path $root 'data\raw'
$shpc = 'https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/arquivos/shpc'
$pdc  = 'https://www.gov.br/anp/pt-br/assuntos/precos-e-defesa-da-concorrencia/arquivos-precos/pdc'
$items = New-Object System.Collections.ArrayList
function Add-Item($fonte,$sub,$url,$periodo,$descr,$saveAs=$null){
  $name = if($saveAs){$saveAs}else{[IO.Path]::GetFileName(([Uri]$url).AbsolutePath)}
  [void]$items.Add([pscustomobject]@{fonte=$fonte;sub=$sub;url=$url;periodo=$periodo;descr=$descr;nome_original=[IO.Path]::GetFileName(([Uri]$url).AbsolutePath);arquivo=$name})
}
# ---- LPC documentacao
Add-Item LPC 'lpc\docs' "$shpc/metadados-serie-historica-precos-combustiveis-1.pdf" '-' 'Metadados da serie historica (atualizado 06/03/2026)'
# ---- LPC semestrais (somente out/2021-dez/2022)
Add-Item LPC 'lpc\semestral' "$shpc/dsas/ca/ca-2021-02.csv" '2S2021 (usar out-dez/2021)' 'Combustiveis automotivos - 2o semestre 2021'
Add-Item LPC 'lpc\semestral' "$shpc/dsas/ca/precos-semestrais-ca.zip" '1S2022' 'Combustiveis automotivos - 1o semestre 2022'
Add-Item LPC 'lpc\semestral' "$shpc/dsas/ca/ca-2022-02.zip" '2S2022' 'Combustiveis automotivos - 2o semestre 2022'
# ---- LPC mensais jan/2023-dez/2025 (padrao regular)
foreach($y in 2023,2024,2025){ foreach($m in 1..12){ $mm='{0:D2}' -f $m
  Add-Item LPC "lpc\mensal\$y" "$shpc/dsan/$y/precos-gasolina-etanol-$mm.csv" "$y-$mm" 'Etanol hidratado + Gasolina C (mensal)'
  Add-Item LPC "lpc\mensal\$y" "$shpc/dsan/$y/precos-diesel-gnv-$mm.csv"      "$y-$mm" 'Oleo diesel S500/S10 + GNV (mensal)'
}}
# ---- LPC mensais 2026 (nomes irregulares, links exatos da pagina)
$m2026 = @(
 @('01','01-dados-abertos-precos-gasolina-etanol.csv','01-dados-abertos-precos-diesel-gnv.csv'),
 @('02','02-cados-abertos-preco-gasolina-etanol.csv','02-dados-abertos-precos-diesel-gnv.csv'),
 @('03','03-dados-abertos-precos-gasolina-etanol.csv','03-dados-abertos-precos-diesel-gnv.csv'),
 @('04','04-dados-abertos-precos-gasolina-etanol','04-dados-abertos-precos-diesel-gnv'),
 @('05','05-dados-abertos-precos-gasolina-etanol.csv','05-dados-abertos-precos-diesel-gnv.csv'),
 @('06','06-dados-abertos-precos-2026-06-gasolina-etanol.csv','06-dados-abertos-precos-2026-06-diesel-gnv.csv'),
 @('07','07-dados-abertos-precos-gasolina-etanol.csv','07-dados-abertos-precos-diesel-gnv.csv'),
 @('08','08-dados-abertos-precos-2026-08-gasolina-etanol.csv','08-dados-abertos-precos-2026-08-diesel-gnv.csv'),
 @('09','09-dados-abertos-precos-2026-09-gasolina-etanol.csv','09-dados-abertos-precos-2026-09-diesel-gnv.csv'),
 @('10','10-gasolina-etanol.csv','10-diesel-gnv.csv'))
foreach($r in $m2026){
  # arquivos sem extensao (abr/2026) sao salvos com o nome original; a extensao real e verificada na validacao
  Add-Item LPC 'lpc\mensal\2026' "$shpc/dsan/2026/$($r[1])" "2026-$($r[0])" 'Etanol hidratado + Gasolina C (mensal)'
  Add-Item LPC 'lpc\mensal\2026' "$shpc/dsan/2026/$($r[2])" "2026-$($r[0])" 'Oleo diesel S500/S10 + GNV (mensal)'
}
# ---- SIMP
Add-Item SIMP 'simp' 'https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/arquivos/mdpg/liquidos.zip' 'a confirmar' 'Movimentacao - combustiveis liquidos (dados abertos)'
Add-Item SIMP 'simp\docs' 'https://www.gov.br/anp/pt-br/centrais-de-conteudo/dados-abertos/resolveuid/05e4c87555a840e8bb67823f96c775ed' '-' 'Metadados combustiveis liquidos' 'metadados-liquidos.zip'
# ---- F3
Add-Item F3 'f3\docs'    "$pdc/nt.pdf" '-' 'Nota tecnica - metodologia de agregacao'
Add-Item F3 'f3\mensal'  "$pdc/mensal/combustiveis-liquidos-estados.xlsx" 'a confirmar' 'Precos de distribuicao mensais por UF'
Add-Item F3 'f3\mensal'  "$pdc/mensal/combustiveis-liquidos-brasil.xlsx" 'a confirmar' 'Precos de distribuicao mensais - Brasil'
Add-Item F3 'f3\mensal'  "$pdc/mensal/combustiveis-liquidos-municipios.xlsx" 'a confirmar' 'Precos de distribuicao mensais - 459 municipios LPMCC'
Add-Item F3 'f3\semanal' "$pdc/semanal/combustiveis-liquidos-municipios-ago2020_a_dez2023.xlsx" 'ago/2020-dez/2023' 'Precos de distribuicao semanais - municipios'
Add-Item F3 'f3\semanal' "$pdc/semanal/combustiveis-liquidos-municipios_desde2024.xlsx" '2024-' 'Precos de distribuicao semanais - municipios'
# ---- IBGE
Add-Item IBGE 'ibge' 'https://servicodados.ibge.gov.br/api/v3/malhas/paises/BR?formato=application/vnd.geo%2Bjson&qualidade=intermediaria&intrarregiao=UF' 'malha vigente' 'Malha das UFs (GeoJSON, API de malhas IBGE v3)' 'malha_uf_br_ibge.geojson'
Add-Item IBGE 'ibge' 'https://servicodados.ibge.gov.br/api/v1/localidades/estados' '-' 'Codigos oficiais, siglas e nomes das UFs (API localidades IBGE)' 'localidades_estados_ibge.json'

$manifest = Join-Path $root 'docs\manifesto_downloads.csv'
$rows = @()
if($OnlyMissing -and (Test-Path $manifest)){ $rows = @(Import-Csv $manifest -Encoding UTF8 | Where-Object { $_.status -eq 'OK' }) }
$ok = @{}; foreach($r in $rows){ $ok[$r.url]=$true }
foreach($it in $items){
  if($ok[$it.url]){ continue }
  $dir = Join-Path $raw $it.sub; New-Item -ItemType Directory -Force $dir | Out-Null
  $dest = Join-Path $dir $it.arquivo
  $hdr  = Join-Path $env:TEMP 'anp_hdr.txt'
  $code = & curl.exe -sS -L --retry 3 --retry-delay 5 --connect-timeout 30 --max-time 1800 -R -A 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)' -D $hdr -o $dest -w '%{http_code}|%{content_type}' $it.url
  $parts = "$code".Split('|')
  $status = if($parts[0] -eq '200' -and (Test-Path $dest) -and (Get-Item $dest).Length -gt 0){'OK'}else{'FALHA'}
  $size = if(Test-Path $dest){(Get-Item $dest).Length}else{0}
  $sha  = if($status -eq 'OK'){(Get-FileHash $dest -Algorithm SHA256).Hash}else{''}
  $lm = ''
  $lmHit = Select-String -Path $hdr -Pattern '^last-modified:\s*(.+)$' -ErrorAction SilentlyContinue | Select-Object -Last 1
  if($lmHit){ $lm = $lmHit.Matches[0].Groups[1].Value.Trim() }
  if($status -ne 'OK' -and (Test-Path $dest)){ Move-Item $dest "$dest.falha_http$($parts[0])" -Force }
  $rows += [pscustomobject]@{fonte=$it.fonte;arquivo_local=($dest.Substring($root.Length+1));nome_original=$it.nome_original;url=$it.url;periodo_declarado=$it.periodo;descricao=$it.descr;
    data_download=(Get-Date -Format 'yyyy-MM-dd HH:mm:ss');http=$parts[0];content_type=$parts[1];last_modified=$lm;bytes=$size;sha256=$sha;status=$status}
  Write-Host ("{0,-6} {1,-4} {2,12:N0}  {3}" -f $status,$parts[0],$size,$it.arquivo)
}
$rows | Export-Csv $manifest -NoTypeInformation -Encoding UTF8
"Total: $($rows.Count)  OK: $(@($rows|?{$_.status -eq 'OK'}).Count)  FALHA: $(@($rows|?{$_.status -ne 'OK'}).Count)"
