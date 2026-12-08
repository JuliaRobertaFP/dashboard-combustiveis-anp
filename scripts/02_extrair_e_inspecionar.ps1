# Extrai copias dos .zip em data/extracted (originais em data/raw ficam intactos)
# e inspeciona cada arquivo: tipo real (assinatura), codificacao, separador, cabecalho.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$raw = Join-Path $root 'data\raw'; $ext = Join-Path $root 'data\extracted'
Add-Type -AssemblyName System.IO.Compression.FileSystem
foreach($z in Get-ChildItem $raw -Recurse -File -Filter *.zip){
  $rel = $z.DirectoryName.Substring($raw.Length).TrimStart('\')
  $dest = Join-Path $ext (Join-Path $rel $z.BaseName)
  if(Test-Path $dest){ Remove-Item $dest -Recurse -Force -Confirm:$false }
  New-Item -ItemType Directory -Force $dest | Out-Null
  [IO.Compression.ZipFile]::ExtractToDirectory($z.FullName, $dest)
}
function Get-Sig($p){ $fs=[IO.File]::OpenRead($p); $b=New-Object byte[] 8; [void]$fs.Read($b,0,8); $fs.Close()
  if($b[0]-eq 0x50 -and $b[1]-eq 0x4B){'ZIP/XLSX'} elseif($b[0]-eq 0x25 -and $b[1]-eq 0x50){'PDF'} elseif($b[0]-eq 0xEF -and $b[1]-eq 0xBB -and $b[2]-eq 0xBF){'TEXTO UTF-8 BOM'} elseif($b[0]-eq 0x3C){'HTML/XML?'} else {'TEXTO'} }
function Test-Utf8($p){ # le ate 64 MB e testa decodificacao UTF-8 estrita
  $fs=[IO.File]::OpenRead($p); $n=[Math]::Min($fs.Length, 64MB); $b=New-Object byte[] $n; [void]$fs.Read($b,0,$n); $fs.Close()
  $enc = New-Object Text.UTF8Encoding($false,$true)
  try { [void]$enc.GetString($b,0,[Math]::Max(0,$n-4)); 'UTF-8' } catch { 'nao-UTF-8 (provavel Latin-1/Windows-1252)' } }
$out = foreach($f in (Get-ChildItem $raw,$ext -Recurse -File | Where-Object { $_.Extension -notin '.zip' })){
  $sig = Get-Sig $f.FullName
  $enc=''; $hdr=''; $sep=''; $ncol=''
  if($sig -like 'TEXTO*'){
    $enc = Test-Utf8 $f.FullName
    $e = if($enc -eq 'UTF-8'){[Text.Encoding]::UTF8}else{[Text.Encoding]::GetEncoding(1252)}
    $sr = New-Object IO.StreamReader($f.FullName,$e); $hdr=$sr.ReadLine(); $sr.Close()
    $sep = if($hdr -match ';'){';'}elseif($hdr -match "`t"){'TAB'}else{','}
    $ncol = ($hdr -split $(if($sep -eq 'TAB'){"`t"}else{[regex]::Escape($sep)})).Count
  }
  [pscustomobject]@{arquivo=$f.FullName.Substring($root.Length+1);bytes=$f.Length;tipo_real=$sig;codificacao=$enc;separador=$sep;n_colunas=$ncol;cabecalho=$hdr}
}
$out | Export-Csv (Join-Path $root 'docs\validacao\inspecao_arquivos.csv') -NoTypeInformation -Encoding UTF8
$out | Format-Table arquivo,bytes,tipo_real,codificacao,separador,n_colunas -AutoSize | Out-String -Width 250
