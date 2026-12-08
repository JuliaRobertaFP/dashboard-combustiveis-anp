# Acrescenta ao manifesto o periodo verificado (a partir das validacoes) e a pasta de copias extraidas.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$man = Import-Csv (Join-Path $root 'docs\manifesto_downloads.csv') -Encoding UTF8
$lpc = Import-Csv (Join-Path $root 'docs\validacao\lpc_perfil_por_arquivo.csv') -Delimiter ';' -Encoding UTF8
$per = @{}
foreach($r in $lpc){ $per[$r.arq] = "$($r.data_min) a $($r.data_max) ($($r.linhas) linhas)" }
$f3 = @{ 'combustiveis-liquidos-brasil.xlsx'='2020-09 a 2026-10 (mensal)'; 'combustiveis-liquidos-estados.xlsx'='2020-09 a 2026-10 (mensal)';
         'combustiveis-liquidos-municipios.xlsx'='2020-09 a 2026-10 (mensal)'; 'combustiveis-liquidos-municipios-ago2020_a_dez2023.xlsx'='2020-08-23 a 2023-12-30 (semanal)';
         'combustiveis-liquidos-municipios_desde2024.xlsx'='2023-12-31 a 2026-10-31 (semanal)' }
$out = foreach($m in $man){
  $p = ''; $copia = ''
  $rel = $m.arquivo_local -replace '\\','/'
  if($m.fonte -eq 'LPC' -and $rel -like 'data/raw/lpc/mensal/*'){ $p = $per[$rel.Substring('data/raw/lpc/'.Length)] }
  elseif($rel -like '*ca-2021-02.csv'){ $p = $per['semestral/ca-2021-02.csv'] + '; usar apenas 2021-10 a 2021-12' }
  elseif($rel -like '*precos-semestrais-ca.zip'){ $p = $per['semestral/precos-semestrais-ca/precos-semestrais-ca-2022-01.csv']; $copia='data/extracted/lpc/semestral/precos-semestrais-ca/' }
  elseif($rel -like '*ca-2022-02.zip'){ $p = $per['semestral/ca-2022-02/ca-2022-02.csv']; $copia='data/extracted/lpc/semestral/ca-2022-02/' }
  elseif($rel -like '*liquidos.zip'){ $p = 'Vendas: 2007-01 a 2026-10 (3 CSVs sem sobreposicao); Entregas: ver relatorio'; $copia='data/extracted/simp/liquidos/' }
  elseif($m.fonte -eq 'F3' -and $f3.ContainsKey($m.nome_original)){ $p = $f3[$m.nome_original]; $copia = 'data/extracted/f3/' + [IO.Path]::GetFileNameWithoutExtension($m.nome_original) + '/' }
  elseif($m.fonte -eq 'IBGE'){ $p = 'malha vigente na API (27 UFs)' }
  elseif($m.status -ne 'OK'){ $p = 'nao obtido' }
  else { $p = '-' }
  $m | Select-Object *, @{n='periodo_verificado';e={$p}}, @{n='copia_extraida';e={$copia}}
}
$out | Export-Csv (Join-Path $root 'docs\manifesto_downloads.csv') -NoTypeInformation -Encoding UTF8
$out | Group-Object fonte, status | % { "$($_.Name): $($_.Count) arquivos, $([math]::Round((($_.Group | Measure-Object bytes -Sum).Sum)/1MB,1)) MB" }
@($out | ? { $_.periodo_verificado -eq '' -or $_.periodo_verificado -eq $null }).Count
