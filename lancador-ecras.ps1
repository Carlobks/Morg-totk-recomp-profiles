<#
  Ecrãs do lançador "Jogar Zelda" (TotK Recomp). Só desenham: não leem nem mexem em ficheiros.
  Os textos vêm de $script:Textos (textos.<língua>.psd1, carregado por Import-Textos antes do primeiro ecrã).
  Carregado por lancador.ps1 (dot-source). Veio de prototipo/visual_prototipo.ps1 (apagado no M5; está no histórico do git).
  $env:LANCADOR_ASCII = '1'  troca as molduras arredondadas por ASCII simples.
#>

# ---------------------------------------------------------------- paleta
# Papéis -> cor do console (16 cores). Nada de texto importante em DarkGray/DarkBlue (contraste baixo).
$script:Cor = @{
    Titulo   = 'DarkYellow'  # dourado: título, números, ▲
    Ceu      = 'Cyan'        # azul-céu: subtítulo, tempo de jogo
    Moldura  = 'DarkCyan'    # linhas e caixas
    Destaque = 'White'       # nomes, pergunta principal
    Apoio    = 'Gray'        # datas, explicações, cabeçalhos
    Decor    = 'DarkGray'    # só decoração (rocha, pontos)
    Aviso    = 'Yellow'
    Erro     = 'Red'
    Sucesso  = 'Green'
    TeclaFg  = 'Black'
    TeclaBg  = 'DarkYellow'
}

if ($env:LANCADOR_ASCII) {
    $script:SimbolosDoDesenho = @{ TL = '+'; TR = '+'; BL = '+'; BR = '+'; H = '-'; V = '|'; Marca = '<'; Tri = '^'; Cursor = '>'; Setas = '^v' }
} else {
    $script:SimbolosDoDesenho = @{ TL = [char]0x256D; TR = [char]0x256E; BL = [char]0x2570; BR = [char]0x256F; H = [char]0x2500; V = [char]0x2502; Marca = [char]0x25C4; Tri = [char]0x25B2
        Cursor = [char]0x25BA; Setas = "$([char]0x2191)$([char]0x2193)" }
}

$script:LarguraDoDesenho = 66            # largura útil do desenho (<= 70)
$script:Margem = 2
$script:BannerModo = 'auto' # auto | completa | compacta (auto: grande só com >= 34 linhas)

# ---------------------------------------------------------------- base
function Initialize-Ecra {
    param([switch]$SemLimpar)
    try {
        $raw = $Host.UI.RawUI
        $raw.WindowTitle = $script:Textos.TituloDaJanela
        $raw.BackgroundColor = 'Black'
        $raw.ForegroundColor = 'Gray'
        $w = $raw.WindowSize.Width
        if ($w -gt ($script:LarguraDoDesenho + 4)) { $script:Margem = [math]::Floor(($w - $script:LarguraDoDesenho) / 2) } else { $script:Margem = 2 }
    } catch { $script:Margem = 2 }
    if (-not $SemLimpar) { try { Clear-Host } catch { } }   # sem janela (saída redirecionada) não há o que limpar
}

function Get-AlturaJanela {
    try { return $Host.UI.RawUI.WindowSize.Height } catch { return 30 }
}

# Escreve uma linha feita de segmentos: @( @('texto','Cor'), @('texto','Cor','CorFundo') ... )
function Write-Segmentos {
    param([object[]]$Segmentos, [switch]$SemQuebra)
    Write-Host (' ' * $script:Margem) -NoNewline
    foreach ($s in $Segmentos) {
        if ($s.Count -ge 3) { Write-Host $s[0] -ForegroundColor $s[1] -BackgroundColor $s[2] -NoNewline }
        else { Write-Host $s[0] -ForegroundColor $s[1] -NoNewline }
    }
    if (-not $SemQuebra) { Write-Host '' }
}

function Write-Linha {
    param([string]$Texto = '', [string]$Cor = 'Gray', [switch]$Centro)
    if ($Centro) { $Texto = (' ' * [math]::Max(0, [math]::Floor(($script:LarguraDoDesenho - $Texto.Length) / 2))) + $Texto }
    Write-Segmentos @(, @($Texto, $Cor))
}

function Get-Espacos { param([int]$Comprimento) ' ' * [math]::Max(0, [math]::Floor(($script:LarguraDoDesenho - $Comprimento) / 2)) }

function Write-Regua { param([string]$Cor = $script:Cor.Moldura) Write-Linha ([string]$script:SimbolosDoDesenho.H * $script:LarguraDoDesenho) $Cor }

# Parte um texto comprido em linhas de até $Largura carateres, nos espaços.
function Split-TextoEmLinhas {
    param([string]$Texto, [int]$Largura = 60)
    $linhas = @(); $atual = ''
    foreach ($palavra in ($Texto -split '\s+')) {
        if ($atual -and ($atual.Length + 1 + $palavra.Length) -gt $Largura) { $linhas += $atual; $atual = $palavra }
        elseif ($atual) { $atual += ' ' + $palavra }
        else { $atual = $palavra }
    }
    if ($atual) { $linhas += $atual }
    return $linhas
}

# Arte: cada caráter ganha a cor pelo tipo (ilha, rocha, nuvem, vento, estrela).
function Get-CorDaArte {
    param([char]$c)
    switch ([int]$c) {
        0x2663 { 'Green' }        # ♣ árvore
        0x2584 { 'DarkGreen' }    # ▄ relva
        0x2588 { 'DarkGray' }     # █ rocha
        0x2580 { 'DarkGray' }     # ▀ rocha
        0x2591 { 'Gray' }         # ░ nuvem
        0x2592 { 'White' }        # ▒ nuvem
        0x25B2 { 'DarkYellow' }   # ▲ santuário
        0x00B7 { 'DarkCyan' }     # · poeira do céu
        0x2A   { 'DarkYellow' }   # * estrela
        0x7E   { 'Cyan' }         # ~ vento
        default { 'Gray' }
    }
}

function Write-Arte {
    param([string[]]$Linhas)
    foreach ($linha in $Linhas) {
        $segs = New-Object System.Collections.ArrayList
        $atual = ''; $corAtual = $null
        foreach ($c in $linha.ToCharArray()) {
            $cor = if ($c -eq ' ') { $corAtual } else { Get-CorDaArte $c }
            if ($null -eq $cor) { $cor = 'Gray' }
            if ($cor -ne $corAtual -and $atual.Length -gt 0) { [void]$segs.Add(@($atual, $corAtual)); $atual = '' }
            $atual += $c; $corAtual = $cor
        }
        if ($atual.Length -gt 0) { [void]$segs.Add(@($atual, $corAtual)) }
        Write-Segmentos $segs.ToArray()
    }
}

# Devolve os segmentos de uma tecla desenhada ( Enter ) seguida do rótulo.
function New-SegmentosDeTecla {
    param([string]$Tecla, [string]$Rotulo)
    @(@(" $Tecla ", $script:Cor.TeclaFg, $script:Cor.TeclaBg), @(" $Rotulo", $script:Cor.Apoio))
}

# Uma linha de teclas: @( @('Enter','confirmar'), @('S','sair') ).
function Write-LinhaDeTeclas {
    param([object[]]$Teclas)
    $segs = @()
    foreach ($t in $Teclas) {
        if ($segs.Count) { $segs += , @('    ', 'Gray') }
        $segs += New-SegmentosDeTecla $t[0] $t[1]
    }
    Write-Segmentos $segs
}

function Write-Pedido {
    param([string]$Texto = ' ')
    Write-Segmentos @(@($Texto, $script:Cor.Apoio), @('› ', $script:Cor.Titulo)) -SemQuebra
}

# Caixa com moldura. Cada linha é uma lista de segmentos; o resto é preenchido com espaços.
function Write-Caixa {
    param([object[]]$Linhas, [string]$CorMoldura = $script:Cor.Moldura, [string]$Etiqueta = '', [string]$CorEtiqueta = $script:Cor.Aviso)
    $dentro = $script:LarguraDoDesenho - 2
    if ($Etiqueta) {
        $resto = $dentro - $Etiqueta.Length - 3
        Write-Segmentos @(@("$($script:SimbolosDoDesenho.TL)$($script:SimbolosDoDesenho.H) ", $CorMoldura), @($Etiqueta, $CorEtiqueta), @(" $([string]$script:SimbolosDoDesenho.H * $resto)$($script:SimbolosDoDesenho.TR)", $CorMoldura))
    } else {
        Write-Linha "$($script:SimbolosDoDesenho.TL)$([string]$script:SimbolosDoDesenho.H * $dentro)$($script:SimbolosDoDesenho.TR)" $CorMoldura
    }
    foreach ($segs in $Linhas) {
        $len = 0; foreach ($s in $segs) { $len += $s[0].Length }
        $fim = (' ' * [math]::Max(0, $dentro - $len)) + $script:SimbolosDoDesenho.V
        $linha = @(, @([string]$script:SimbolosDoDesenho.V, $CorMoldura)) + @($segs) + @(, @($fim, $CorMoldura))
        Write-Segmentos $linha
    }
    Write-Linha "$($script:SimbolosDoDesenho.BL)$([string]$script:SimbolosDoDesenho.H * $dentro)$($script:SimbolosDoDesenho.BR)" $CorMoldura
}

# ---------------------------------------------------------------- formatação
function Format-Tempo {
    param([int]$Minutos)
    if ($Minutos -le 0) { return $script:Textos.TempoNenhum }
    $h = [math]::Floor($Minutos / 60); $m = $Minutos % 60
    if ($h -eq 0) { return ($script:Textos.TempoMinutos -f $m) }
    if ($m -eq 0) { return ($script:Textos.TempoHoras -f $h) }
    return ($script:Textos.TempoHorasMinutos -f $h, $m)
}

function Format-Data {
    param($Data)
    if ($null -eq $Data) { return $script:Textos.DataNunca }
    $hoje = (Get-Date).Date
    $dias = ($hoje - $Data.Date).Days
    if ($dias -eq 0) { return ($script:Textos.DataHoje -f $Data.ToString('HH:mm')) }
    if ($dias -eq 1) { return ($script:Textos.DataOntem -f $Data.ToString('HH:mm')) }
    $txt = $script:Textos.DataDiaMes -f $Data.Day, $script:Textos.Meses[$Data.Month - 1]
    if ($Data.Year -ne $hoje.Year) { $txt += " $($Data.Year)" }
    return $txt
}

function Format-Nome {
    param([string]$Texto, [int]$Max)
    if ($Texto.Length -le $Max) { return $Texto.PadRight($Max) }
    # Corta ao meio: «Ana Bea… Silva». No fim, «… Silva» e «… Sousa» ficavam iguais (os nomes vão até 20 letras).
    $fim = [math]::Floor(($Max - 1) / 2)
    return $Texto.Substring(0, $Max - 1 - $fim) + [char]0x2026 + $Texto.Substring($Texto.Length - $fim)
}

# ---------------------------------------------------------------- título
function Get-ArteGrande {
    @(
        ' ·          *                   ·                *           ·',
        '           ♣   ♣                        ░▒▒░             ♣',
        '       ▄▄▄▄▄▄▄▄▄▄▄▄                  ░▒▒▒▒▒▒░        ▄▄▄▄▄▄▄',
        '       ▀██████████▀       ~ ~          ░▒▒░           ▀█████▀',
        '         ▀██████▀                 ♣  ▲                  ▀█▀',
        '           ▀██▀                ▄▄▄▄▄▄▄▄▄▄                ▀',
        '    ~ ~     ▀                  ▀████████▀        ~ ~ ~',
        '                                 ▀████▀',
        '                                   ▀▀'
    )
}

function Get-ArteCompacta {
    @(
        '  ♣ ♣                    ·        *         ░▒▒░          ♣',
        ' ▄▄▄▄▄▄     ~ ~                                       ▄▄▄▄▄',
        ' ▀████▀                                    ~ ~         ▀█▀',
        '   ▀▀'
    )
}

function Test-TituloCompacto {
    param([switch]$Compacto)
    if ($script:BannerModo -eq 'compacta') { return $true }
    if ($script:BannerModo -eq 'completa') { return [bool]$Compacto }
    return ($Compacto -or (Get-AlturaJanela) -lt 34)
}

function Show-Titulo {
    param([switch]$Compacto)
    Write-Host ''
    if (Test-TituloCompacto -Compacto:$Compacto) { Write-Arte (Get-ArteCompacta) } else { Write-Arte (Get-ArteGrande) }
    Write-Regua
    $t1 = "$($script:SimbolosDoDesenho.Tri)  Z E L D A  ·  Tears of the Kingdom  $($script:SimbolosDoDesenho.Tri)"
    Write-Segmentos @(
        @((Get-Espacos $t1.Length), 'Gray'),
        @("$($script:SimbolosDoDesenho.Tri)  Z E L D A", $script:Cor.Titulo),
        @('  ·  ', $script:Cor.Decor),
        @('Tears of the Kingdom', $script:Cor.Ceu),
        @("  $($script:SimbolosDoDesenho.Tri)", $script:Cor.Titulo))
    Write-Linha $script:Textos.Subtitulo $script:Cor.Apoio -Centro
    Write-Regua
    Write-Host ''
}

# ---------------------------------------------------------------- menu
# Linha de um jogador na caixa. O destacado (setas) leva ► e o nome em fundo dourado.
function Get-LinhaDoJogador {
    param([string]$Tecla, $Jogador, [bool]$EUltimo, [bool]$Destacado, [string]$CorNome = $script:Cor.Destaque)
    $marca = if ($EUltimo) { "$($script:SimbolosDoDesenho.Marca) $($script:Textos.MenuMarcaUltimo)" } else { '' }
    $cursor = if ($Destacado) { "$($script:SimbolosDoDesenho.Cursor) " } else { '  ' }
    $nome = if ($Destacado) { @((Format-Nome $Jogador.Rotulo 14), $script:Cor.TeclaFg, $script:Cor.TeclaBg) } else { @((Format-Nome $Jogador.Rotulo 14), $CorNome) }
    , @(
        @(($cursor + $Tecla + '  '), $script:Cor.Titulo),
        $nome,
        @(' ', 'Gray'),
        @($marca.PadRight(12), $script:Cor.Titulo),
        @((Format-Tempo $Jogador.Minutos).PadLeft(13), $script:Cor.Ceu),
        @(('   ' + (Format-Data $Jogador.Ultimo)), $script:Cor.Apoio)
    )
}

# $Indice: a linha destacada (0 = 1.º jogador; o órfão vem a seguir aos jogadores).
function Get-LinhasDoMenu {
    param([object[]]$Jogadores, [string]$Ultimo, $Orfao, [int]$Indice = -1)
    $linhas = @()
    $cabecalho = '     ' + $script:Textos.MenuColunaJogador.PadRight(27) + $script:Textos.MenuColunaTempo.PadLeft(13) + '   ' + $script:Textos.MenuColunaUltimo
    $linhas += , @(, @($cabecalho, $script:Cor.Apoio))
    $i = 0
    foreach ($j in $Jogadores) {
        $linhas += , (Get-LinhaDoJogador "$($i + 1)" $j ($j.Pasta -eq $Ultimo) ($i -eq $Indice))   # pela pasta: os nomes podem repetir-se
        $i++
    }
    if ($Orfao) { $linhas += , (Get-LinhaDoJogador $script:Textos.TeclaOrfao $Orfao $false ($i -eq $Indice) $script:Cor.Aviso) }
    return , $linhas
}

# Linha do ecrã onde a caixa começa (para as setas a redesenharem no sítio); -1 se não se souber.
function Get-LinhaDoCursor {
    try { if (-not [Console]::IsOutputRedirected) { return [Console]::CursorTop } } catch { }   # sem consola: -1, as setas redesenham o ecrã todo
    return -1
}

# Desenha o menu e devolve a linha onde a caixa começa.
function Show-Menu {
    param([object[]]$Jogadores, [string]$Ultimo, $Orfao, [int]$Indice = 0)
    Write-Linha " $($script:Textos.MenuPergunta)" $script:Cor.Destaque
    Write-Host ''
    $topo = Get-LinhaDoCursor
    Write-Caixa (Get-LinhasDoMenu $Jogadores $Ultimo $Orfao $Indice)
    Write-Host ''
    Write-LinhaDeTeclas @(@($script:SimbolosDoDesenho.Setas, $script:Textos.MenuEscolher), @('Enter', $script:Textos.RotuloJogar),
        @($script:Textos.TeclaNovo, $script:Textos.MenuNovo), @($script:Textos.TeclaSair, $script:Textos.RotuloSair))
    if ($Orfao) { Write-LinhaDeTeclas @(, @($script:Textos.TeclaOrfao, $script:Textos.MenuOrfao)) }
    Write-Host ''
    Write-Pedido " $($script:Textos.MenuPedido) "
    return $topo
}

# Seta para cima/baixo: redesenha só a caixa, no mesmo sítio, e devolve o cursor ao pedido.
function Update-CaixaDoMenu {
    param([int]$Topo, [object[]]$Jogadores, [string]$Ultimo, $Orfao, [int]$Indice)
    $volta = $null
    $visivel = $null
    try { $visivel = [Console]::CursorVisible; [Console]::CursorVisible = $false } catch { $visivel = $null }   # falha com a saída redirecionada
    try {
        try { if ($Topo -ge 0) { $volta = @([Console]::CursorLeft, [Console]::CursorTop); [Console]::SetCursorPosition(0, $Topo) } } catch { $volta = $null }
        Write-Caixa (Get-LinhasDoMenu $Jogadores $Ultimo $Orfao $Indice)
        if ($volta) { try { [Console]::SetCursorPosition($volta[0], $volta[1]) } catch { } }   # janela encolhida: o cursor fica onde está
    } finally {
        if ($null -ne $visivel) { try { [Console]::CursorVisible = $visivel } catch { } }   # consola fechada a meio: nada a repor
    }
}

function Show-Vazio {
    Write-Linha " $($script:Textos.VazioTitulo)" $script:Cor.Destaque
    Write-Host ''
    Write-Arte @(
        '                           ·      ♣      ·',
        '                              ▄▄▄▄▄▄▄▄',
        '                              ▀██████▀',
        '                                ▀██▀'
    )
    Write-Linha $script:Textos.VazioIlha $script:Cor.Ceu -Centro
    Write-Host ''
    Write-Linha " $($script:Textos.VazioExplica1)" $script:Cor.Apoio
    Write-Linha " $($script:Textos.VazioExplica2)" $script:Cor.Apoio
    Write-Host ''
    Write-LinhaDeTeclas @(@($script:Textos.TeclaNovo, $script:Textos.VazioCriar), @($script:Textos.TeclaSair, $script:Textos.RotuloSair))
    Write-Host ''
    Write-Pedido " $($script:Textos.VazioPedido -f $script:Textos.TeclaNovo) "
}

# ---------------------------------------------------------------- pedir um nome
function Show-PedirNome {
    param([string]$Titulo, [string]$Pergunta, [string[]]$Dicas, [string]$Erro = '', [string]$Rotulo = $script:Textos.PedirRotuloNome, [string]$SemTexto = $script:Textos.PedirSemTexto)
    Write-Segmentos @(@(" $($script:SimbolosDoDesenho.Tri) ", $script:Cor.Titulo), @($Titulo, $script:Cor.Destaque))
    Write-Host ''
    Write-Linha " $Pergunta" $script:Cor.Destaque
    foreach ($d in $Dicas) { Write-Linha " $d" $script:Cor.Apoio }
    Write-Host ''
    if ($Erro) {
        Write-Segmentos @(@(' ! ', 'Black', $script:Cor.Aviso), @(" $Erro", $script:Cor.Aviso))
        Write-Host ''
    }
    Write-Segmentos ((New-SegmentosDeTecla 'Enter' $script:Textos.RotuloConfirmar) + @(, @("    $SemTexto", $script:Cor.Apoio)))
    Write-Host ''
    Write-Segmentos @(@(" $Rotulo ", $script:Cor.Destaque), @('› ', $script:Cor.Titulo)) -SemQuebra
}

function Show-PastaDoJogo {
    param([string]$Erro, [switch]$PrimeiraVez)
    $titulo = if ($PrimeiraVez) { $script:Textos.PastaTituloPrimeira } else { $script:Textos.PastaTitulo }
    Show-PedirNome -Titulo $titulo -Pergunta $script:Textos.PastaPergunta -Erro $Erro -Rotulo $script:Textos.PastaRotulo `
        -SemTexto $script:Textos.PastaSemTexto -Dicas @($script:Textos.PastaDica1, $script:Textos.PastaDica2)
}

function Show-NovoJogador {
    param([string]$Erro = '')
    Show-PedirNome -Titulo $script:Textos.NovoTitulo -Pergunta $script:Textos.NovoPergunta -Erro $Erro -Dicas @($script:Textos.NovoDica)
}

function Show-NomeDoOrfao {
    param([string]$Erro = '')
    Show-PedirNome -Titulo $script:Textos.OrfaoNome -Pergunta $script:Textos.OrfaoPergunta -Erro $Erro `
        -Dicas @($script:Textos.OrfaoDica1, $script:Textos.OrfaoDica2)
}

# ---------------------------------------------------------------- avisos e mensagens
function Show-Aviso {
    $v = @(, @(' ', 'Gray'))
    Write-Caixa -CorMoldura $script:Cor.Aviso -Etiqueta $script:Textos.AvisoEtiqueta -CorEtiqueta $script:Cor.Aviso -Linhas @(
        $v,
        @(, @("   $($script:Textos.AvisoAberto)", $script:Cor.Destaque)),
        $v,
        @(, @("   $($script:Textos.AvisoLinha1)", $script:Cor.Apoio)),
        @(, @("   $($script:Textos.AvisoLinha2)", $script:Cor.Apoio)),
        @(, @("   $($script:Textos.AvisoLinha3)", $script:Cor.Apoio)),
        $v
    )
    Write-Host ''
    Write-LinhaDeTeclas @(@('Enter', $script:Textos.AvisoTentar), @($script:Textos.TeclaSair, $script:Textos.RotuloSair))
    Write-Host ''
    Write-Pedido
}

function Show-Confirmar {
    param([string]$Pergunta, [string]$TeclaSim = 'Enter', [string]$Rotulo = $script:Textos.RotuloSim)
    Write-Linha " $Pergunta" $script:Cor.Destaque
    Write-Host ''
    Write-LinhaDeTeclas @(@($TeclaSim, $Rotulo), @('Esc', $script:Textos.RotuloVoltar))
    Write-Host ''
    Write-Pedido
}

function Show-Mensagem {
    param([string]$Texto, [string]$Cor = $script:Cor.Sucesso, [string]$Rotulo = $script:Textos.RotuloContinuar)
    foreach ($l in (Split-TextoEmLinhas $Texto 62)) { Write-Linha " $l" $Cor }
    Write-Host ''
    Write-LinhaDeTeclas @(, @('Enter', $Rotulo))
    Write-Host ''
    Write-Pedido
}

function Show-Erro {
    param([string]$Mensagem, [string]$ArquivoDoErro = '')
    Write-Host ''
    Write-Segmentos @(@(' ! ', 'Black', $script:Cor.Erro), @(" $($script:Textos.ErroTitulo)", $script:Cor.Erro))
    Write-Host ''
    foreach ($l in (Split-TextoEmLinhas $Mensagem 62)) { Write-Linha " $l" $script:Cor.Destaque }
    Write-Host ''
    Write-Linha " $($script:Textos.ErroNadaApagado)" $script:Cor.Apoio
    if ($ArquivoDoErro) { Write-Linha (' ' + ($script:Textos.ErroDetalhes -f (Split-Path -Leaf $ArquivoDoErro))) $script:Cor.Apoio }
    Write-Host ''
    Write-LinhaDeTeclas @(, @('Enter', $script:Textos.RotuloFechar))
    Write-Host ''
    Write-Pedido
}

# Modo -Teste: mostra o que correria, sem abrir o jogo.
function Show-Comando {
    param([string]$Exe, [string]$Argumentos, [string]$PastaDeTrabalho)
    Write-Host ''
    Write-Linha " $($script:Textos.ComandoModoTeste)" $script:Cor.Aviso
    Write-Linha (' ' + ($script:Textos.ComandoPrograma -f $Exe)) $script:Cor.Apoio
    Write-Linha (' ' + ($script:Textos.ComandoArgumentos -f $Argumentos)) $script:Cor.Destaque
    Write-Linha (' ' + ($script:Textos.ComandoPasta -f $PastaDeTrabalho)) $script:Cor.Apoio
    Write-Host ''
}

# ---------------------------------------------------------------- despedida
function Test-MovimentoReduzido {
    # Respeita "Efeitos de animação" desligado em Definições > Acessibilidade > Efeitos visuais.
    try {
        if (-not ('Lancador.Spi' -as [type])) {
            Add-Type -Namespace 'Lancador' -Name 'Spi' -MemberDefinition '[DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint b, ref bool c, uint d);' -ErrorAction Stop
        }
        $ligado = $true
        [void][Lancador.Spi]::SystemParametersInfo(0x1042, 0, [ref]$ligado, 0)   # SPI_GETCLIENTAREAANIMATION
        return (-not $ligado)
    } catch { return $false }
}

function Test-PodeAnimar {
    param([switch]$SemAnimacao)
    if ($SemAnimacao) { return $false }
    try { if ([Console]::IsOutputRedirected) { return $false } } catch { }   # sem consola para perguntar: tenta animar
    return (-not (Test-MovimentoReduzido))
}

# Frase escrita letra a letra (~0,5 s).
function Write-FraseAnimada {
    param([string]$Frase, [bool]$Animar)
    if (-not $Animar) { Write-Linha $Frase $script:Cor.Destaque -Centro; return }
    Write-Host (' ' * $script:Margem + (Get-Espacos $Frase.Length)) -NoNewline
    foreach ($c in $Frase.ToCharArray()) { Write-Host $c -ForegroundColor $script:Cor.Destaque -NoNewline; Start-Sleep -Milliseconds 30 }
    Write-Host ''
}

# Um planador (▲ dourado) atravessa o céu deixando um rasto (~0,6 s).
function Write-Planador {
    param([bool]$Animar)
    $largRasto = 40
    $pre = ' ' * $script:Margem + (Get-Espacos $largRasto)
    if (-not $Animar) {
        Write-Host $pre -NoNewline
        Write-Host (' ·' * ($largRasto / 2 - 1)) -ForegroundColor $script:Cor.Moldura -NoNewline
        Write-Host (' ' + $script:SimbolosDoDesenho.Tri) -ForegroundColor $script:Cor.Titulo
        return
    }
    for ($p = 0; $p -lt $largRasto; $p += 2) {
        Write-Host ("`r" + $pre) -NoNewline
        Write-Host (' ·' * [math]::Floor($p / 2)) -ForegroundColor $script:Cor.Moldura -NoNewline
        Write-Host $script:SimbolosDoDesenho.Tri -ForegroundColor $script:Cor.Titulo -NoNewline
        Start-Sleep -Milliseconds 30
    }
    Write-Host ''
}

function Show-Despedida {
    param([string]$Nome, [switch]$Estreia, [switch]$SemAnimacao)
    $animar = Test-PodeAnimar -SemAnimacao:$SemAnimacao
    $sub = if ($Estreia) { $script:Textos.DespedidaEstreia } else { $script:Textos.DespedidaContinua }
    Write-Host ''
    Write-Host ''
    Write-FraseAnimada ($script:Textos.DespedidaBomJogo -f $Nome) $animar
    Write-Linha $sub $script:Cor.Ceu -Centro
    Write-Host ''
    Write-Planador $animar
    Write-Host ''
    Write-Linha $script:Textos.DespedidaAbrir $script:Cor.Apoio -Centro
    Write-Host ''
}
