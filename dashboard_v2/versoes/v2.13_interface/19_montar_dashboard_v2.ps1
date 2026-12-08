# Monta dashboard_v2/index.html a partir da copia da V1 (dashboard/index.html), que so e lida.
# Os estilos, a marcacao e os scripts de calculo e desenho da V1 entram sem alteracao; a V2
# acrescenta o cabecalho HTML, a camada dash_v2.js, o painel do assistente e assistente.js.
# Uso: powershell -File scripts\19_montar_dashboard_v2.ps1
$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding $false
function Ler-Texto($p) { [System.IO.File]::ReadAllText((Join-Path $raiz $p), $utf8) }

$v1 = Ler-Texto 'dashboard\index.html'
$cabeca = Ler-Texto 'dashboard_v2\src\cabeca.html'
$guia = Ler-Texto 'dashboard_v2\src\guia.html'
$rodape = Ler-Texto 'dashboard_v2\src\rodape.html'
$assistente = Ler-Texto 'dashboard_v2\src\assistente.html'

$iCss = $v1.IndexOf('<style>'); $fCss = $v1.IndexOf('</style>')
$iScript = $v1.IndexOf('<script>')
if ($iCss -lt 0 -or $fCss -lt 0 -or $iScript -lt 0) { throw 'Estrutura da V1 nao reconhecida.' }
$css = $v1.Substring($iCss + 7, $fCss - $iCss - 7).Trim()
$marcacao = $v1.Substring($fCss + 8, $iScript - $fCss - 8).Trim()
$scripts = $v1.Substring($iScript).Trim()

$re = New-Object System.Text.RegularExpressions.Regex('<p class="ia-guia" id="analisar-com-ia">.*?</p>', [System.Text.RegularExpressions.RegexOptions]::Singleline)
if ($re.Matches($marcacao).Count -ne 1) { throw 'Paragrafo ia-guia da V1 nao encontrado.' }
$marcacao = $re.Replace($marcacao, $guia.Trim())
if (([regex]::Matches($marcacao, '</footer>')).Count -ne 1) { throw 'Rodape da V1 nao encontrado.' }
$marcacao = $marcacao.Replace('</footer>', $rodape.TrimEnd() + "`n</footer>")

if (-not $cabeca.Contains('/*V1_CSS*/')) { throw 'Marcador de CSS ausente.' }
$saida = $cabeca.Replace('/*V1_CSS*/', $css) +
  "<div class=`"v2`">`n<main class=`"v2-main`">`n" + $marcacao + "`n</main>`n" + $assistente.Trim() + "`n</div>`n" +
  $scripts + "`n<script src=`"assistente.js`"></script>`n</body>`n</html>`n"

[System.IO.File]::WriteAllText((Join-Path $raiz 'dashboard_v2\index.html'), $saida, $utf8)
"dashboard_v2/index.html: $($saida.Length) caracteres"
