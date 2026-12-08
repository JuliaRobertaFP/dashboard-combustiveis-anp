# Monta dashboard_v2/index.html a partir da copia da V1 (dashboard/index.html), que so e lida.
# V2.14 (interface de dashboard): a marcacao vem de dashboard_v2/src/painel.html, reorganizada em
# grade, com os mesmos ids e os mesmos pontos de desenho (data-draw) da V1. Os estilos da V1 entram
# primeiro e a V2 os sobrepoe. Os scripts da V1 entram sem alteracao, exceto 3 trechos do desenho
# (altura do mapa, linha do ranking e altura dos graficos), que passam a usar o espaco do card.
# Leitores, calculos e filtros da V1 continuam identicos (conferido abaixo).
# Uso: powershell -File scripts\19_montar_dashboard_v2.ps1
$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding $false
function Ler-Texto($p) { [System.IO.File]::ReadAllText((Join-Path $raiz $p), $utf8) }

$v1 = Ler-Texto 'dashboard\index.html'
$cabeca = Ler-Texto 'dashboard_v2\src\cabeca.html'
$painel = Ler-Texto 'dashboard_v2\src\painel.html'
$assistente = Ler-Texto 'dashboard_v2\src\assistente.html'

$iCss = $v1.IndexOf('<style>'); $fCss = $v1.IndexOf('</style>')
$iScript = $v1.IndexOf('<script>')
if ($iCss -lt 0 -or $fCss -lt 0 -or $iScript -lt 0) { throw 'Estrutura da V1 nao reconhecida.' }
$css = $v1.Substring($iCss + 7, $fCss - $iCss - 7).Trim()
$marcacaoV1 = $v1.Substring($fCss + 8, $iScript - $fCss - 8)
$scripts = $v1.Substring($iScript).Trim()

# 1. A nova marcacao precisa ter todos os ids e pontos de desenho da V1.
function Conjunto($texto, $padrao) {
  $s = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($m in [regex]::Matches($texto, $padrao)) { [void]$s.Add($m.Groups[1].Value) }
  return ,$s
}
foreach ($padrao in @('data-draw="([^"]+)"', '\sid="([^"]+)"', 'class="anp-toggle" value="([^"]+)"')) {
  $a = Conjunto $marcacaoV1 $padrao
  $b = Conjunto $painel $padrao
  # Removidos de proposito na V2.14 (sem uso em scripts): texto-guia do cabecalho e o
  # agrupador antigo do mapa e ranking, substituido pela grade #analise.
  $faltam = @($a | Where-Object { -not $b.Contains($_) -and $_ -notin @('analisar-com-ia', 'mapa-ranking') })
  if ($faltam.Count) { throw "Marcacao da V2 sem: $($faltam -join ', ')" }
}
foreach ($m in [regex]::Matches($marcacaoV1, '<[^>]*data-draw="[^"]+"[^>]*>')) {
  $tag = [regex]::Replace($m.Value, '\s(class|hidden)(="[^"]*")?', '')
  $draw = [regex]::Match($m.Value, 'data-draw="([^"]+)"').Groups[1].Value
  $outra = [regex]::Match($painel, '<[^>]*data-draw="' + [regex]::Escape($draw) + '"[^>]*>').Value
  if ([regex]::Replace($outra, '\s(class|hidden)(="[^"]*")?', '') -ne $tag) { throw "Atributos de dados diferentes em data-draw=$draw" }
}

# 2. Ajustes de tamanho no desenho (so no script de desenho do mapa, ranking e graficos).
$iDesenho = $scripts.IndexOf("dash.draw('mapa'")
if ($iDesenho -lt 0) { throw 'Script de desenho nao encontrado.' }
$antes = $scripts.Substring(0, $iDesenho)
$desenho = $scripts.Substring($iDesenho)
$trocas = @(
  @('H = Math.round(Math.max(280, Math.min(560, W * 0.92)));', 'H = ANP_LAYOUT.altura(el, Math.round(Math.max(280, Math.min(560, W * 0.92))), 28);', 1),
  @('const W = Math.max(240, el.clientWidth), rowH = 19,', 'const W = Math.max(240, el.clientWidth), rowH = ANP_LAYOUT.linha(el, ufs.length, 19),', 1),
  @(', H = 320, m = {', ', H = ANP_LAYOUT.altura(el, 320), m = {', 2)
)
foreach ($t in $trocas) {
  $n = ([regex]::Matches($desenho, [regex]::Escape($t[0]))).Count
  if ($n -ne $t[2]) { throw "Trecho de desenho encontrado $n vez(es), esperado $($t[2]): $($t[0])" }
  $desenho = $desenho.Replace($t[0], $t[1])
}
$scriptsV2 = $antes + $desenho
if (-not $scriptsV2.StartsWith($antes)) { throw 'Leitores, calculos ou filtros alterados.' }

if (-not $cabeca.Contains('/*V1_CSS*/')) { throw 'Marcador de CSS ausente.' }
$saida = $cabeca.Replace('/*V1_CSS*/', $css) +
  "<div class=`"v2`">`n<main class=`"v2-main`">`n" + $painel.Trim() + "`n</main>`n" + $assistente.Trim() + "`n</div>`n" +
  $scriptsV2 + "`n<script src=`"assistente.js`"></script>`n<script src=`"layout_v2.js`"></script>`n</body>`n</html>`n"

[System.IO.File]::WriteAllText((Join-Path $raiz 'dashboard_v2\index.html'), $saida, $utf8)
"dashboard_v2/index.html: $($saida.Length) caracteres; leitores e calculos da V1: $($antes.Length) caracteres identicos"
