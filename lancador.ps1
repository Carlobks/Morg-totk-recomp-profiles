<#
  Lançador "Jogar Zelda" (TotK Recomp): pergunta quem joga e abre
  totk.exe --profile "<TOTK>\profile_<pasta>". Nada é renomeado durante o jogo.

  Uso normal: duplo clique em "Jogar Zelda.bat".
    -Teste              mostra o comando que correria, sem abrir o jogo nem gravar nada
    -SemAnimacao        desliga a animação da despedida
    -TotkDir <pasta>    outra instalação do jogo (testes); sem ele, vale pasta-do-jogo.txt ou pergunta
    -ArquivoPastaDoJogo outro pasta-do-jogo.txt (testes)
    -ArquivoJogadores   outro jogadores.json (testes)
    -PastaBackups       outra pasta para as cópias de segurança (testes)
    -ArquivoErro        outro ficheiro para o erro completo (testes; padrão: lancador-erro.log ao lado do .bat)
    -Idioma pt|en       a língua dos ecrãs e das teclas (padrão: pt; o "Play Zelda.bat" passa en)
    -ArquivoTextos      outra tabela de textos (testes; padrão: textos.<Idioma>.psd1 ao lado do .bat)
  Com a entrada redirecionada (testes), cada linha da entrada é uma tecla: '' = Enter, 'esc' = Esc,
  'cima'/'baixo' = setas; o fim da entrada conta como sair.
#>
param(
    [string]$TotkDir = '',
    [string]$ArquivoPastaDoJogo = '',
    [string]$ArquivoJogadores = '',
    [string]$PastaBackups = '',
    [string]$ArquivoErro = '',
    [string]$ArquivoTextos = '',
    [ValidateSet('pt', 'en')][string]$Idioma = 'pt',
    [switch]$Teste,
    [switch]$SemAnimacao
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest   # propriedade ou variável inexistente dá erro em vez de $null calado (vale para os ficheiros do dot-source)
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }   # sem consola (ex.: agendador) não há página a mudar
$OutputEncoding = [System.Text.Encoding]::UTF8
# Entrada redirecionada (testes) chega em UTF-8; [Console]::In usaria a página da consola (ex.: 850) e estragaria os acentos.
$script:EntradaRedirecionada = $null
if ([Console]::IsInputRedirected) {
    $script:EntradaRedirecionada = New-Object IO.StreamReader([Console]::OpenStandardInput(), (New-Object Text.UTF8Encoding $false))
}
if (-not $ArquivoJogadores) { $ArquivoJogadores = Join-Path $PSScriptRoot 'jogadores.json' }
if (-not $PastaBackups) { $PastaBackups = Join-Path $PSScriptRoot 'backups' }
if (-not $ArquivoErro) { $ArquivoErro = Join-Path $PSScriptRoot 'lancador-erro.log' }
if (-not $ArquivoTextos) { $ArquivoTextos = Join-Path $PSScriptRoot "textos.$Idioma.psd1" }
# Pasta do jogo (S2): -TotkDir > pasta-do-jogo.txt (gravada por Read-PastaDoJogo) > vazia: Invoke-MenuEJogo pergunta.
if (-not $ArquivoPastaDoJogo) { $ArquivoPastaDoJogo = Join-Path $PSScriptRoot 'pasta-do-jogo.txt' }
# Absoluto: um --profile relativo seria lido pelo jogo a partir da pasta dele (-WorkingDirectory), que é outra.
# Com caracteres inválidos fica como veio: o Test-Path do totk.exe recusa-o e o lançador pede a pasta.
function ConvertTo-CaminhoAbsoluto {
    param([string]$Caminho, [string]$Base)
    try { return [IO.Path]::GetFullPath([IO.Path]::Combine($Base, $Caminho)) } catch { return $Caminho }   # motivo: caminho inválido, ver acima
}
if (-not $TotkDir -and (Test-Path -LiteralPath $ArquivoPastaDoJogo)) {
    $pastaLida = ([IO.File]::ReadAllText($ArquivoPastaDoJogo)).Trim()
    # Um caminho relativo escrito à mão conta a partir da pasta do pasta-do-jogo.txt, não de onde a janela abriu.
    if ($pastaLida) { $TotkDir = ConvertTo-CaminhoAbsoluto $pastaLida (Split-Path -Parent $ArquivoPastaDoJogo) }
}
if ($TotkDir) { $TotkDir = ConvertTo-CaminhoAbsoluto $TotkDir $PWD.ProviderPath }
$TotkDir = $TotkDir.TrimEnd('\')

. (Join-Path $PSScriptRoot 'lancador-ecras.ps1')
. (Join-Path $PSScriptRoot 'lancador-perfis.ps1')
. (Join-Path $PSScriptRoot 'lancador-textos.ps1')
try { $script:Textos = Import-Textos $ArquivoTextos }
catch {
    # Sem textos não há ecrã de erro: a mensagem sai simples, e a janela espera pelo Enter para se poder ler.
    Write-Host $_.Exception.Message -ForegroundColor Red
    if (-not [Console]::IsInputRedirected) { [void](Read-Host) }
    exit 1
}

# ---------------------------------------------------------------- teclado
# Devolve 'Enter', 'Esc', 'Cima', 'Baixo' ou a tecla em maiúscula. Sem mais entrada (testes): 'Fim'.
function Read-Tecla {
    if ([Console]::IsInputRedirected) {
        $linha = $script:EntradaRedirecionada.ReadLine()
        if ($null -eq $linha) { return 'Fim' }
        $nomes = @{ '' = 'Enter'; 'esc' = 'Esc'; 'cima' = 'Cima'; 'baixo' = 'Baixo' }
        if ($nomes.ContainsKey($linha)) { return $nomes[$linha] }
        return $linha.Substring(0, 1).ToUpperInvariant()
    }
    $k = [Console]::ReadKey($true)
    $nomes = @{ 'Enter' = 'Enter'; 'Escape' = 'Esc'; 'UpArrow' = 'Cima'; 'DownArrow' = 'Baixo' }
    if ($nomes.ContainsKey([string]$k.Key)) { return $nomes[[string]$k.Key] }
    return ([string]$k.KeyChar).ToUpperInvariant()
}

# Espera por uma das teclas permitidas; as outras são ignoradas sem redesenhar nada.
function Read-TeclaPermitida {
    param([string[]]$Permitidas)
    while ($true) {
        $tecla = Read-Tecla
        if ($tecla -eq 'Fim' -or $Permitidas -contains $tecla) { return $tecla }
    }
}

function Read-Linha {
    if (-not [Console]::IsInputRedirected) { return [string](Read-Host) }
    $linha = $script:EntradaRedirecionada.ReadLine()
    if ($null -eq $linha) { return '' }
    return $linha
}

# Teclas carregadas antes de o ecrã aparecer (Enter, Enter enquanto o PowerShell arranca) não respondem a nada.
function Clear-TeclasPendentes {
    if ([Console]::IsInputRedirected) { return }
    while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }
}

# Com -TeclaSim diferente de Enter, o Enter volta atrás (como o Esc): um Enter a mais não confirma.
function Confirm-Escolha {
    param([string]$Pergunta, [string]$TeclaSim = 'Enter', [string]$Rotulo = $script:Textos.RotuloSim)
    Clear-TeclasPendentes
    Initialize-Ecra; Show-Titulo -Compacto; Show-Confirmar $Pergunta $TeclaSim $Rotulo
    return ((Read-TeclaPermitida @($TeclaSim, 'Enter', 'Esc')) -eq $TeclaSim)
}

# ---------------------------------------------------------------- passos
# Enquanto o jogo estiver aberto, avisa. Devolve $false se a pessoa escolher sair.
function Wait-JogoFechado {
    while (Test-JogoAberto -TotkDir $TotkDir) {
        Initialize-Ecra; Show-Titulo -Compacto; Show-Aviso
        if ((Read-TeclaPermitida @('Enter', $script:Textos.TeclaSair)) -ne 'Enter') { return $false }
    }
    return $true
}

function Find-JogadorPorPasta {
    param([string]$Pasta, [hashtable]$Registo)
    return (@(Get-Jogadores $TotkDir $Registo.nomes $Registo['ordem']) | Where-Object { $_.Pasta -eq $Pasta } | Select-Object -First 1)
}

# O Windows não distingue maiúsculas: profile_Joao (fora do menu) seria a pasta do «novo» joao, com os jogos de outra pessoa.
function Get-ErroDoNomeNovo {
    param([string]$Nome)
    $erro = Get-ErroDoNome $Nome
    if ($erro) { return $erro }
    $pasta = 'profile_' + (ConvertTo-NomeDePasta $Nome)
    $escondida = Get-ChildItem -LiteralPath $TotkDir -Directory -Filter $pasta -ErrorAction Stop | Where-Object { $_.Name -cne $pasta } | Select-Object -First 1
    if ($escondida) { return ($script:Textos.NovoPastaEscondida -f $escondida.Name) }
    return ''
}

# Pede o nome de um jogador novo. Devolve o jogador, ou 'voltar'.
function Read-JogadorNovo {
    param([hashtable]$Registo)
    $erro = ''
    while ($true) {
        Initialize-Ecra; Show-Titulo -Compacto; Show-NovoJogador -Erro $erro
        $nome = (Read-Linha).Trim()
        if (-not $nome) { return 'voltar' }
        $erro = Get-ErroDoNomeNovo $nome
        if ($erro) { continue }
        $pasta = ConvertTo-NomeDePasta $nome
        $existente = Find-JogadorPorPasta $pasta $Registo
        if (-not $existente) {
            if (Confirm-Escolha ($script:Textos.NovoCriar -f $nome)) { return [pscustomobject]@{ Nome = $nome; Rotulo = $nome; Pasta = $pasta; Caminho = "$TotkDir\profile_$pasta"; Estreia = $true } }
            return 'voltar'
        }
        if (Confirm-Escolha ($script:Textos.NovoJaExiste -f $existente.Nome) -TeclaSim $script:Textos.TeclaSim -Rotulo $script:Textos.RotuloJogar) { return $existente }
        $erro = $script:Textos.NovoOutroNome
    }
}

# Pede de quem é o perfil órfão e dá-lhe esse nome (com backup). Devolve 'voltar' ou $null (teste).
function Read-DonoDoOrfao {
    param([hashtable]$Registo)
    $erro = ''
    while ($true) {
        Initialize-Ecra; Show-Titulo -Compacto; Show-NomeDoOrfao -Erro $erro
        $nome = (Read-Linha).Trim()
        if (-not $nome) { return 'voltar' }
        $erro = Get-ErroDoNome $nome
        if (-not $erro -and (Find-JogadorPorPasta (ConvertTo-NomeDePasta $nome) $Registo)) {
            $erro = $script:Textos.OrfaoJaExiste
        }
        if ($erro) { continue }
        # Regra n.º 1: renomear não tem volta, por isso pede o "sim" como os outros caminhos.
        if (-not (Confirm-Escolha ($script:Textos.OrfaoConfirmar -f $nome))) { return 'voltar' }
        return (Complete-DonoDoOrfao $nome $Registo)
    }
}

function Complete-DonoDoOrfao {
    param([string]$Nome, [hashtable]$Registo)
    $pasta = ConvertTo-NomeDePasta $Nome
    if ($Teste) { Show-Comando 'Rename-Item' ($script:Textos.OrfaoRenomearTeste -f "profile -> profile_$pasta", $PastaBackups) $TotkDir; return $null }
    $backup = Rename-PerfilOrfao $TotkDir $pasta $PastaBackups
    $Registo.nomes[$pasta] = $Nome
    Save-RegistoDeJogadores $ArquivoJogadores $Registo
    Initialize-Ecra; Show-Titulo -Compacto
    Show-Mensagem ($script:Textos.OrfaoPronto -f $Nome, $backup)
    [void](Read-TeclaPermitida @('Enter'))
    return 'voltar'
}

# ---------------------------------------------------------------- menu
# Estado do menu: jogadores, órfão, linhas que as setas percorrem e a destacada (começa no último a jogar).
function Get-EstadoDoMenu {
    param([hashtable]$Registo)
    $jogadores = @(Get-Jogadores $TotkDir $Registo.nomes $Registo['ordem'])
    $orfao = Get-PerfilOrfao $TotkDir
    $itens = @($jogadores)
    if ($orfao) { $itens += $orfao }
    $ultimo = $jogadores | Where-Object { $_.Pasta -eq $Registo.ultimo } | Select-Object -First 1
    $indice = if ($ultimo) { [array]::IndexOf($itens, $ultimo) } else { 0 }
    $ultimaPasta = if ($ultimo) { $ultimo.Pasta } else { '' }   # ninguém jogou ainda: nenhum marcado. Pela pasta: os nomes podem repetir-se
    return @{ Jogadores = $jogadores; Orfao = $orfao; Itens = $itens; UltimaPasta = $ultimaPasta; Indice = $indice; Topo = -1 }
}

function Show-EcraDoMenu {
    param([hashtable]$Menu)
    Initialize-Ecra; Show-Titulo
    if ($Menu.Itens.Count -eq 0) { Show-Vazio; return }
    $Menu.Topo = Show-Menu $Menu.Jogadores $Menu.UltimaPasta $Menu.Orfao $Menu.Indice
}

function Move-Destaque {
    param([hashtable]$Menu, [string]$Direcao)
    $passo = if ($Direcao -eq 'Cima') { -1 } else { 1 }
    $novo = [math]::Max(0, [math]::Min($Menu.Itens.Count - 1, $Menu.Indice + $passo))
    if ($Menu.Itens.Count -eq 0 -or $novo -eq $Menu.Indice) { return }
    $Menu.Indice = $novo
    Update-CaixaDoMenu $Menu.Topo $Menu.Jogadores $Menu.UltimaPasta $Menu.Orfao $novo
}

# Antes de abrir o jogo, confirma sempre. O órfão vai para "dar nome".
function Confirm-Item {
    param($Item, [hashtable]$Menu, [hashtable]$Registo)
    if ([object]::ReferenceEquals($Item, $Menu.Orfao)) { return (Read-DonoDoOrfao $Registo) }
    # J e não Enter: o menu começa em quem jogou por último, e Enter, Enter abria os jogos dessa pessoa.
    if (Confirm-Escolha ($script:Textos.JogarComo -f $Item.Rotulo) -TeclaSim $script:Textos.TeclaSim -Rotulo $script:Textos.RotuloJogar) { return $Item }
    return 'voltar'
}

# Traduz a tecla do menu: jogador confirmado, 'voltar' (redesenhar), 'ignorar' (nada) ou $null (sair).
function Resolve-TeclaDoMenu {
    param([string]$Tecla, [hashtable]$Menu, [hashtable]$Registo)
    if ($Tecla -eq $script:Textos.TeclaSair -or $Tecla -eq 'Fim') { return $null }
    if ($Tecla -eq $script:Textos.TeclaNovo) { return (Read-JogadorNovo $Registo) }
    if ($Tecla -eq $script:Textos.TeclaOrfao -and $Menu.Orfao) { return (Read-DonoDoOrfao $Registo) }
    if ($Tecla -eq 'Enter' -and $Menu.Itens.Count) { return (Confirm-Item $Menu.Itens[$Menu.Indice] $Menu $Registo) }
    if ($Tecla -match '^[1-9]$' -and [int]$Tecla -le $Menu.Jogadores.Count) { return (Confirm-Item $Menu.Jogadores[[int]$Tecla - 1] $Menu $Registo) }
    return 'ignorar'
}

# Desenha o menu uma vez; setas só mexem o destaque, e teclas sem função não fazem nada.
function Select-Jogador {
    param([hashtable]$Registo)
    $menu = Get-EstadoDoMenu $Registo
    Clear-TeclasPendentes
    Show-EcraDoMenu $menu
    while ($true) {
        $tecla = Read-Tecla
        if ($tecla -eq 'Cima' -or $tecla -eq 'Baixo') { Move-Destaque $menu $tecla; continue }
        $escolha = Resolve-TeclaDoMenu $tecla $menu $Registo
        if (-not ($escolha -is [string] -and $escolha -eq 'ignorar')) { return $escolha }
    }
}

function Invoke-Jogo {
    param($Jogador, [hashtable]$Registo)
    $exe = Join-Path $TotkDir 'totk.exe'
    if ($Teste) { Show-Comando $exe (Get-ArgumentoDoPerfil $Jogador.Caminho) $TotkDir; return }
    if (-not (Wait-JogoFechado)) { return }
    if ($Jogador.Estreia) { New-PastaDeEstreia $Jogador.Caminho }
    # Grava antes de abrir: se o jogo não arrancar, a pasta nova não fica sem o nome bonito.
    $Registo.nomes[$Jogador.Pasta] = $Jogador.Nome
    $Registo.ultimo = $Jogador.Pasta
    Save-RegistoDeJogadores $ArquivoJogadores $Registo
    Initialize-Ecra; Show-Titulo
    Show-Despedida -Nome $Jogador.Nome -Estreia:([bool]$Jogador.Estreia) -SemAnimacao:$SemAnimacao
    Start-Jogo $TotkDir $Jogador.Caminho
    Start-Sleep -Seconds 2
}

# O jogo não está onde se esperava (S2): pede a pasta, confere o totk.exe e grava-a para as próximas vezes.
# Enter vazio: o erro de sempre. Com -Teste usa a pasta, mas não grava. -PrimeiraVez: ainda não há pasta nenhuma.
function Read-PastaDoJogo {
    param([switch]$PrimeiraVez)
    $erro = $script:Textos.PastaNaoEncontrada -f "$TotkDir\totk.exe"
    $semPasta = $erro
    if ($PrimeiraVez) { $erro = ''; $semPasta = $script:Textos.PastaEmFalta }
    while ($true) {
        Initialize-Ecra; Show-Titulo -Compacto; Show-PastaDoJogo -Erro $erro -PrimeiraVez:$PrimeiraVez
        $pasta = (Read-Linha).Trim().Trim('"').TrimEnd('\')
        if (-not $pasta) { throw $semPasta }
        $pasta = (ConvertTo-CaminhoAbsoluto $pasta $PWD.ProviderPath).TrimEnd('\')
        if (Test-Path -LiteralPath (Join-Path $pasta 'totk.exe')) {
            if (-not $Teste) { [IO.File]::WriteAllText($ArquivoPastaDoJogo, $pasta, (New-Object Text.UTF8Encoding $false)) }
            $script:TotkDir = $pasta
            return
        }
        $erro = $script:Textos.PastaTambemNao -f "$pasta\totk.exe"
    }
}

# Uma janela de cada vez: duas confirmadas no mesmo segundo abriam dois jogos no mesmo perfil (auditoria de 30/11).
function Invoke-Lancador {
    $trinco = New-Object Threading.Mutex($false, 'Local\MorgZeldaTotkLancador')
    try {
        if (-not (Enter-Trinco $trinco)) { Show-LancadorJaAberto; return }
        try { Invoke-MenuEJogo } finally { $trinco.ReleaseMutex() }
    } finally { $trinco.Dispose() }
}

function Enter-Trinco {
    param([Threading.Mutex]$Trinco)
    try { return $Trinco.WaitOne(0) }
    catch [Threading.AbandonedMutexException] { return $true }   # a outra janela morreu sem o largar: o trinco fica nosso
}

function Show-LancadorJaAberto {
    Initialize-Ecra; Show-Titulo -Compacto
    Show-Mensagem $script:Textos.LancadorJaAberto $script:Cor.Aviso $script:Textos.RotuloFechar
    [void](Read-TeclaPermitida @('Enter'))
}

function Invoke-MenuEJogo {
    if (-not $TotkDir) { Read-PastaDoJogo -PrimeiraVez }
    elseif (-not (Test-Path -LiteralPath (Join-Path $TotkDir 'totk.exe'))) { Read-PastaDoJogo }
    while ($true) {
        if (-not (Wait-JogoFechado)) { return }
        $registo = Read-RegistoDeJogadores $ArquivoJogadores
        $escolha = Select-Jogador $registo
        if ($null -eq $escolha) { return }
        if ($escolha -is [string]) { continue }
        Invoke-Jogo $escolha $registo
        return
    }
}

# O erro completo (posição e pilha) num ficheiro: o ecrã só mostra a mensagem. Devolve o caminho, ou '' se não gravou.
function Save-ErroCompleto {
    param($Erro)
    $texto = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')`r`n$($Erro | Out-String)`r`nPilha:`r`n$($Erro.ScriptStackTrace)`r`n"
    try { [IO.File]::WriteAllText($ArquivoErro, $texto, (New-Object Text.UTF8Encoding $true)); return $ArquivoErro }
    catch { return '' }   # pasta só de leitura: o ecrã de erro a seguir importa mais do que o registo
}

# ---------------------------------------------------------------- início
try {
    Invoke-Lancador
} catch {
    $arquivoDoErro = Save-ErroCompleto $_
    try { Initialize-Ecra -SemLimpar } catch { }   # a mensagem de erro a seguir importa mais do que as cores
    Show-Erro $_.Exception.Message $arquivoDoErro
    if (-not [Console]::IsInputRedirected) { [void](Read-Host) }
    exit 1
}
