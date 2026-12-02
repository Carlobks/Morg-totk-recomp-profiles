<#
  Testes do lançador. Nunca tocam no jogo real: usam um TOTK falso numa pasta temporária.
  Correr:  powershell -NoProfile -ExecutionPolicy Bypass -File testes\testar-lancador.ps1
  Sai com 0 se tudo passar; 1 se alguma falhar.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest   # as funções de lancador-perfis.ps1 correm aqui como no lançador (S1)
$OutputEncoding = New-Object Text.UTF8Encoding $false   # sem BOM, que viraria parte da 1.ª tecla; o pipe para o lançador leva acentos (o padrão do PS 5.1 é ASCII)
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false   # a saída do lançador vem em UTF-8; sem isto, com chcp 850 os acentos chegam estragados
$raiz = Split-Path -Parent $PSScriptRoot
. (Join-Path $raiz 'lancador-perfis.ps1')
. (Join-Path $raiz 'lancador-ecras.ps1')   # só desenha; aqui serve para testar Format-Data

$script:Falhas = 0
$script:Total = 0
function Assert-Igual {
    param($Obtido, $Esperado, [string]$Caso)
    $script:Total++
    if ($Obtido -ceq $Esperado) { Write-Host "  ok    $Caso" -ForegroundColor Green; return }
    $script:Falhas++
    Write-Host "  FALHA $Caso`n        esperado: [$Esperado]`n        obtido:   [$Obtido]" -ForegroundColor Red
}

# S4: uma exceção inesperada conta como FALHA e o teste segue no bloco seguinte; o resumo sai sempre.
$script:Excecoes = 0
trap {
    $script:Excecoes++; $script:Falhas++
    Write-Host "  FALHA exceção inesperada (linha $($_.InvocationInfo.ScriptLineNumber)): $($_.Exception.Message)" -ForegroundColor Red
    continue
}

# Quantos Assert-Igual há neste ficheiro (pela AST): os que não correram ficam visíveis no resumo.
function Get-CasosPrevistos {
    $ast = [Management.Automation.Language.Parser]::ParseFile($PSCommandPath, [ref]$null, [ref]$null)
    return @($ast.FindAll({ $args[0] -is [Management.Automation.Language.CommandAst] -and $args[0].GetCommandName() -eq 'Assert-Igual' }, $true)).Count
}

# Corre $Acao com funções de lancador-perfis.ps1 trocadas por substitutos; repõe-nas sempre.
# Devolve a mensagem do erro lançado, ou '' se não houve erro.
function Get-ErroComSubstitutos {
    param([hashtable]$Substitutos, [scriptblock]$Acao)
    $reais = @{}
    foreach ($nome in $Substitutos.Keys) {
        $reais[$nome] = (Get-Item "function:$nome").ScriptBlock
        Set-Item "function:script:$nome" $Substitutos[$nome]
    }
    try { [void](& $Acao); return '' } catch { return $_.Exception.Message }
    finally { foreach ($nome in $reais.Keys) { Set-Item "function:script:$nome" $reais[$nome] } }
}

function New-TotkFalso {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('totk-falso-' + [guid]::NewGuid().ToString('N').Substring(0, 8) + ' é')
    New-Item -ItemType Directory -Path "$dir\profile_rita\save\abc\slot_00" -Force | Out-Null
    Set-Content -LiteralPath "$dir\totk.exe" -Value 'falso'
    Set-Content -LiteralPath "$dir\profile_rita\playtime.txt" -Value 'total_seconds 3036'
    Set-Content -LiteralPath "$dir\profile_rita\save\abc\slot_00\progress.sav" -Value 'x'
    New-Item -ItemType Directory -Path "$dir\profile_Maiusculas", "$dir\profile_rita (copia)" -Force | Out-Null
    return $dir
}

# Corre o lançador noutro processo, com cada linha de $Teclas como uma tecla. Devolve a saída como texto.
function Invoke-LancadorDeTeste {
    param([string]$TotkDir, [string[]]$Teclas, [switch]$SemTeste, [switch]$SemTotkDir)
    $argumentos = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $raiz 'lancador.ps1'))
    if (-not $SemTotkDir) { $argumentos += @('-TotkDir', $TotkDir) }   # sem ele: a pasta vem de pasta-do-jogo.txt (S2)
    $argumentos += @('-ArquivoPastaDoJogo', "$TotkDir\pasta-do-jogo.txt", '-ArquivoJogadores', "$TotkDir\jogadores.json", '-PastaBackups', "$TotkDir\backups", '-ArquivoErro', "$TotkDir\lancador-erro.log", '-SemAnimacao')
    if (-not $SemTeste) { $argumentos += '-Teste' }
    return (($Teclas -join "`n") | & powershell.exe @argumentos | Out-String)
}

Write-Host 'Nomes de pasta'
Assert-Igual (ConvertTo-NomeDePasta 'João') 'joao' 'acento sai'
Assert-Igual (ConvertTo-NomeDePasta 'Ana&Bia') 'ana_bia' '& vira _'
Assert-Igual (ConvertTo-NomeDePasta '  Maria  Conceição ') 'maria_conceicao' 'espaços e ç'
Assert-Igual (ConvertTo-NomeDePasta '!!!') '' 'só símbolos dá vazio'
Assert-Igual (ConvertTo-NomeDePasta 'on') 'on' '"on" é um nome como outro'
Assert-Igual (Get-ErroDoNome '!!!') 'Use pelo menos uma letra ou um número no nome.' 'recusa só símbolos'
Assert-Igual (Get-ErroDoNome ('a' * 21)) 'Nome comprido demais: use até 20 letras.' 'recusa nome comprido'
Assert-Igual (Get-ErroDoNome 'Tomás') '' 'aceita nome normal'
Assert-Igual (Get-NomeBonito 'maria_joao' @{}) 'Maria Joao' 'nome a partir da pasta'
Assert-Igual (Get-NomeBonito 'joao' @{ joao = 'João' }) 'João' 'nome do registo'

Write-Host 'Comando do jogo'
Assert-Igual (Get-ArgumentoDoPerfil 'C:\Jogos\TOTK\profile_rita\') '--profile "C:\Jogos\TOTK\profile_rita"' 'aspas e sem \ final'
Assert-Igual (Test-JogoAberto -Nomes @('nao_existe_xyz')) $false 'processo ausente'
Assert-Igual (Test-JogoAberto -Nomes @('powershell')) $true 'processo presente'

$falso = New-TotkFalso
try {
    Write-Host 'Perfis'
    $jog = @(Get-Jogadores $falso @{})
    Assert-Igual $jog.Count 1 'só profile_<a-z0-9_> conta'
    Assert-Igual $jog[0].Nome 'Rita' 'nome bonito'
    Assert-Igual $jog[0].Minutos 50 '3036 s = 50 min'
    $quando = Get-Date '2020-03-05 21:07'
    (Get-Item -LiteralPath "$falso\profile_rita\playtime.txt").LastWriteTime = $quando
    Assert-Igual (Get-UltimoJogo "$falso\profile_rita") $quando 'último jogo = data do playtime.txt'
    Assert-Igual (Get-UltimoJogo "$falso\profile_Maiusculas") $null 'sem playtime.txt: sem data'

    Write-Host 'Datas'
    $agora = Get-Date
    Assert-Igual (Format-Data $null) 'nunca jogou' 'sem data'
    Assert-Igual (Format-Data $agora) ('hoje, ' + $agora.ToString('HH:mm')) 'hoje com a hora'
    Assert-Igual (Format-Data $agora.AddDays(-1)) ('ontem, ' + $agora.AddDays(-1).ToString('HH:mm')) 'ontem com a hora'
    Assert-Igual (Format-Data $quando) '5 mar 2020' 'outro ano: dia, mês e ano'
    # Um só Assert-Igual (o S4 conta-os pela AST): em 1 e 2 de janeiro, o 1 de janeiro seria «hoje»/«ontem».
    $esteAno = if ($agora.DayOfYear -gt 2) { @((Get-Date -Year $agora.Year -Month 1 -Day 1), '1 jan') } else { @($agora.AddDays(-3), "$($agora.AddDays(-3).Day) dez $($agora.Year - 1)") }
    Assert-Igual (Format-Data $esteAno[0]) $esteAno[1] 'este ano: sem o ano'
    # M7: pasta do jogo que não se lê -> erro, não «Ainda não há jogadores» (levaria a criar um jogador novo).
    $erro = Get-ErroComSubstitutos @{} { Get-Jogadores "$falso\nao-existe" @{} }
    Assert-Igual ($erro -ne '') $true 'pasta do jogo ilegível dá erro, não lista vazia'
    Assert-Igual (Get-PerfilOrfao $falso) $null 'sem órfão'
    New-Item -ItemType Directory -Path "$falso\profile\save" -Force | Out-Null
    Assert-Igual (Get-PerfilOrfao $falso) $null 'profile\save vazio não é órfão'

    Write-Host 'Registo'
    $reg = @{ ultimo = 'joao'; nomes = @{ joao = 'João' } }
    Save-RegistoDeJogadores "$falso\r.json" $reg
    $lido = Read-RegistoDeJogadores "$falso\r.json"
    Assert-Igual "$($lido.ultimo)|$($lido.nomes['joao'])" 'joao|João' 'grava e lê com acento'
    Set-Content -LiteralPath "$falso\estragado.json" -Value '{ isto não é json'
    Assert-Igual (Read-RegistoDeJogadores "$falso\estragado.json").nomes.Count 0 'json estragado não rebenta'
    $guardado = @(Get-ChildItem -LiteralPath $falso -Filter 'estragado.json.estragado-*')
    Assert-Igual $guardado.Count 1 'json estragado é guardado antes de ser gravado por cima'
    Assert-Igual ($guardado | ForEach-Object { (Get-FileHash -LiteralPath $_.FullName).Hash }) (Get-FileHash -LiteralPath "$falso\estragado.json").Hash 'cópia do json estragado igual ao original'
    [IO.File]::WriteAllText("$falso\so-nomes.json", '{ "nomes": { "rita": "Rita" } }')
    $erro = Get-ErroComSubstitutos @{} { Read-RegistoDeJogadores "$falso\so-nomes.json" }
    Assert-Igual $erro '' 'json sem «ultimo» lê-se sem erro'
    Assert-Igual (Read-RegistoDeJogadores "$falso\so-nomes.json").nomes['rita'] 'Rita' 'json sem «ultimo» guarda os nomes'
    [IO.File]::WriteAllText("$falso\vazio.json", '{}')
    $erro = Get-ErroComSubstitutos @{} { Read-RegistoDeJogadores "$falso\vazio.json" }
    Assert-Igual $erro '' 'json {} lê-se sem erro'

    Write-Host 'Lançador inteiro (-Teste)'
    $saida = Invoke-LancadorDeTeste $falso @('1', 'J')
    Assert-Igual ($saida -match 'Jogar como Rita\?') $true 'tecla 1 pede confirmação'
    Assert-Igual ($saida -match [regex]::Escape("--profile `"$falso\profile_rita`"")) $true 'tecla 1 + J -> profile_rita entre aspas'
    Assert-Igual ($saida -match '50 min') $true 'menu mostra 50 min'
    Assert-Igual ($saida -match 'Maiusculas') $false 'pasta fora do padrão não aparece'
    $saida = Invoke-LancadorDeTeste $falso @('1')
    Assert-Igual ($saida -match 'MODO TESTE') $false 'sem confirmar não abre'
    $saida = Invoke-LancadorDeTeste $falso @('1', 'esc')
    Assert-Igual ($saida -match 'MODO TESTE') $false 'Esc na confirmação não abre'
    # Enter repetido: o menu começa em quem jogou por último; Enter, Enter abria os jogos dessa pessoa (prova do dono, 30/11).
    $saida = Invoke-LancadorDeTeste $falso @('', '', '', '')
    Assert-Igual ($saida -match 'MODO TESTE') $false 'Enter repetido não abre o jogo de ninguém'
    $saida = Invoke-LancadorDeTeste $falso @('N', 'Ana&Bia', '')
    Assert-Igual ($saida -match 'Criar o jogador Ana&Bia e jogar\?') $true 'jogador novo pede confirmação'
    Assert-Igual ($saida -match [regex]::Escape("profile_ana_bia`"")) $true 'novo jogador Ana&Bia -> profile_ana_bia'
    Assert-Igual (Test-Path -LiteralPath "$falso\profile_ana_bia") $false '-Teste não cria a pasta'
    $saida = Invoke-LancadorDeTeste $falso @('N', 'rita', 'J')
    Assert-Igual ($saida -match 'Já existe o jogador Rita') $true 'nome repetido pergunta'
    Assert-Igual ($saida -match [regex]::Escape("profile_rita`"")) $true 'e com J joga com o existente'
    # F2: Enter, Enter por hábito (nome + confirmação) não pode entrar nos jogos de outra pessoa com o mesmo nome.
    $saida = Invoke-LancadorDeTeste $falso @('N', 'rita', '')
    Assert-Igual ($saida -match 'MODO TESTE') $false 'nome repetido: Enter não joga como o existente'
    $saida = Invoke-LancadorDeTeste $falso @('N', '!!!', '')
    Assert-Igual ($saida -match 'Use pelo menos uma letra') $true 'nome inválido mostra o erro e volta'
    # F1: profile_Maiusculas não aparece no menu, mas o Windows não distingue maiúsculas: é a mesma pasta que profile_maiusculas.
    $saida = Invoke-LancadorDeTeste $falso @('N', 'Maiusculas', '')
    Assert-Igual ($saida -match 'Já existe a pasta profile_Maiusculas, que o menu não mostra') $true 'pasta escondida com maiúsculas: avisa'
    Assert-Igual ($saida -match 'MODO TESTE') $false 'pasta escondida com maiúsculas: não abre como jogo novo'
    $erroEstreia = try { New-PastaDeEstreia "$falso\profile_maiusculas"; '' } catch { $_.Exception.Message }
    Assert-Igual $erroEstreia 'A pasta profile_maiusculas já existe; nada foi aberto.' 'estreia numa pasta que já existe: recusa'
    New-PastaDeEstreia "$falso\estreia\profile_nova"
    Assert-Igual (Test-Path -LiteralPath "$falso\estreia\profile_nova") $true 'estreia numa pasta nova: cria-a'
    $saida = Invoke-LancadorDeTeste $falso @('9', 'X', '?', 'S')
    Assert-Igual ($saida -match 'MODO TESTE') $false 'tecla sem jogador não abre nada'
    Assert-Igual ([regex]::Matches($saida, 'Quem vai jogar hoje\?').Count) 1 'teclas sem função não redesenham o menu'
    $saida = Invoke-LancadorDeTeste $falso @('1', 'X', '')
    Assert-Igual ([regex]::Matches($saida, 'Jogar como Rita\?').Count) 1 'tecla sem função na confirmação é ignorada'

    Write-Host 'Uma janela de cada vez'
    # F3: duas janelas confirmadas no mesmo segundo abriam dois jogos no mesmo perfil. O teste segura o trinco do lançador.
    $trinco = New-Object Threading.Mutex($false, 'Local\MorgZeldaTotkLancador')
    [void]$trinco.WaitOne(0)
    $saida = Invoke-LancadorDeTeste $falso @('1', '')
    Assert-Igual ($saida -match 'O lançador já está aberto noutra janela') $true 'outra janela aberta: avisa'
    Assert-Igual ($saida -match 'Quem vai jogar hoje') $false 'outra janela aberta: sem menu'
    $trinco.ReleaseMutex(); $trinco.Dispose()
    $saida = Invoke-LancadorDeTeste $falso @('1', 'J')
    Assert-Igual ($saida -match 'MODO TESTE') $true 'a outra janela fechou: volta a abrir'

    Write-Host 'Setas'
    New-Item -ItemType Directory -Path "$falso\profile_zeca" -Force | Out-Null
    $saida = Invoke-LancadorDeTeste $falso @('baixo', '', 'J')
    Assert-Igual ($saida -match [regex]::Escape("profile_zeca`"")) $true 'seta abaixo + Enter -> 2.º jogador'
    $saida = Invoke-LancadorDeTeste $falso @('cima', '', 'J')
    Assert-Igual ($saida -match [regex]::Escape("profile_rita`"")) $true 'seta acima no topo fica no 1.º'
    Save-RegistoDeJogadores "$falso\jogadores.json" @{ ultimo = 'zeca'; nomes = @{} }
    $saida = Invoke-LancadorDeTeste $falso @('', 'J')
    Assert-Igual ($saida -match [regex]::Escape("profile_zeca`"")) $true 'destaque começa no último a jogar'
    Remove-Item -LiteralPath "$falso\profile_zeca", "$falso\jogadores.json"

    Write-Host 'Perfil órfão'
    Set-Content -LiteralPath "$falso\profile\save\x.sav" -Value 'y'
    Assert-Igual (Get-PerfilOrfao $falso).Nome 'Perfil sem nome' 'profile\save com ficheiro é órfão'
    $saida = Invoke-LancadorDeTeste $falso @('A', 'rita', '')
    Assert-Igual ($saida -match 'Já existe um jogador com esse nome') $true 'órfão não se junta a um jogador que existe'
    $saida = Invoke-LancadorDeTeste $falso @('baixo', '', '', 'S') -SemTeste   # rita, órfão: a seta leva ao órfão
    Assert-Igual ($saida -match 'De quem são estes jogos guardados\?') $true 'órfão escolhido com seta + Enter pede o nome'
    Assert-Igual ([regex]::Matches($saida, 'Quem vai jogar hoje\?').Count) 2 'nome vazio volta à lista'
    Assert-Igual (Test-Path -LiteralPath "$falso\profile") $true 'órfão pelas setas sem nome: profile fica'
    # Ramos de segurança da Regra n.º 1 (M2, M3): cada recusa deixa o profile onde estava.
    $backupsTeste = "$falso\backups-teste"
    $renomear = { Rename-PerfilOrfao $falso 'tomas' $backupsTeste }
    $erro = Get-ErroComSubstitutos @{ 'Test-JogoAberto' = { $true } } $renomear
    Assert-Igual ($erro -match 'O jogo está aberto') $true 'jogo aberto antes da cópia: recusa'
    Assert-Igual (Test-Path -LiteralPath $backupsTeste) $false 'jogo aberto antes da cópia: nem copia'
    $erro = Get-ErroComSubstitutos @{} { Rename-PerfilOrfao $falso 'rita' $backupsTeste }
    Assert-Igual ($erro -match 'Já existe a pasta profile_rita') $true 'destino já existe: recusa'
    $erro = Get-ErroComSubstitutos @{ 'Measure-DiferencasEntrePastas' = { 2 } } $renomear
    Assert-Igual ($erro -match 'não confere \(2 ficheiros') $true 'cópia que não confere: recusa'
    Assert-Igual (Test-Path -LiteralPath "$falso\profile_tomas") $false 'cópia que não confere: não renomeia'
    $script:JogoAbriu = $false
    $erro = Get-ErroComSubstitutos @{
        'Test-JogoAberto'       = { $script:JogoAbriu }
        'Copy-PerfilParaBackup' = { $script:JogoAbriu = $true; 'backup-falso' }   # o jogo abre durante a cópia
    } $renomear
    Assert-Igual ($erro -match 'O jogo abriu durante a cópia') $true 'jogo aberto durante a cópia: recusa'
    Assert-Igual (Test-Path -LiteralPath "$falso\profile") $true 'depois das recusas: profile fica'
    Remove-Item -LiteralPath $backupsTeste -Recurse -Force -ErrorAction SilentlyContinue
    # M1: dar o órfão a alguém não tem volta, por isso pede confirmação; Esc não muda nada.
    $saida = Invoke-LancadorDeTeste $falso @('A', 'Tomás', 'esc') -SemTeste
    Assert-Igual ($saida -match 'Dar estes jogos guardados a Tomás\?') $true 'órfão: pede confirmação antes de renomear'
    Assert-Igual (Test-Path -LiteralPath "$falso\profile_tomas") $false 'órfão: Esc na confirmação não renomeia'
    $saida = Invoke-LancadorDeTeste $falso @('A', 'Tomás', '') -SemTeste
    Assert-Igual (Test-Path -LiteralPath "$falso\profile_tomas\save\x.sav") $true 'órfão renomeado para profile_tomas'
    Assert-Igual (Test-Path -LiteralPath "$falso\profile") $false 'profile já não existe'
    $copia = @(Get-ChildItem -LiteralPath "$falso\backups" -Directory)
    Assert-Igual $copia.Count 1 'uma cópia de segurança'
    Assert-Igual (Measure-DiferencasEntrePastas "$falso\profile_tomas" $copia[0].FullName) 0 'cópia igual ao perfil (SHA-256)'
    Assert-Igual (Read-RegistoDeJogadores "$falso\jogadores.json").nomes['tomas'] 'Tomás' 'nome bonito guardado'

    Write-Host 'Jogo que não arranca'
    # O totk.exe falso é texto: o Start-Process falha a sério. O nome bonito tem de ficar gravado na mesma.
    $saida = Invoke-LancadorDeTeste $falso @('1', 'J') -SemTeste
    Assert-Igual ($saida -match 'propriedade|property') $false 'jogador que já existe: sem erro de propriedade'
    Assert-Igual (Read-RegistoDeJogadores "$falso\jogadores.json").ultimo 'rita' 'jogador que já existe fica como último'
    $saida = Invoke-LancadorDeTeste $falso @('N', 'Ana&Bia', '') -SemTeste
    Assert-Igual (Test-Path -LiteralPath "$falso\profile_ana_bia") $true 'pasta do jogador novo criada'
    Assert-Igual (Read-RegistoDeJogadores "$falso\jogadores.json").nomes['ana_bia'] 'Ana&Bia' 'jogo não arranca: nome bonito fica gravado'

    Write-Host 'Sem jogadores'
    $vazio = "$falso\vazio"
    New-Item -ItemType Directory -Path $vazio -Force | Out-Null
    Set-Content -LiteralPath "$vazio\totk.exe" -Value 'falso'
    $saida = Invoke-LancadorDeTeste $vazio @('baixo', 'S')
    Assert-Igual ($saida -match 'Ainda não há jogadores') $true 'sem jogadores: ecrã vazio'
    Assert-Igual ($saida -match 'Algo correu mal') $false 'sem jogadores: a seta não rebenta'

    Write-Host 'Jogo aberto'
    # Um processo chamado totk: cópia do ping do Windows, que acaba sozinho (~5 s). Nunca o jogo real.
    $fingido = "$falso\fingido"
    New-Item -ItemType Directory -Path $fingido -Force | Out-Null
    Copy-Item -LiteralPath "$env:SystemRoot\System32\PING.EXE" -Destination "$fingido\totk.exe"
    $processo = Start-Process -FilePath "$fingido\totk.exe" -ArgumentList '-n 6 127.0.0.1' -WindowStyle Hidden -PassThru
    $saida = Invoke-LancadorDeTeste $falso @('', 'S')
    Assert-Igual ([regex]::Matches($saida, 'O Zelda já está aberto').Count) 2 'jogo aberto: avisa, e Enter volta a ver'
    Assert-Igual ($saida -match 'Quem vai jogar hoje\?') $false 'jogo aberto: não mostra o menu'
    $processo.WaitForExit()

    Write-Host 'Pasta do jogo (S2)'
    $semJogo = "$falso\sem-jogo"   # sem totk.exe: o lançador pede a pasta
    New-Item -ItemType Directory -Path $semJogo -Force | Out-Null
    $saida = Invoke-LancadorDeTeste $semJogo @("$falso\nao-ha", "`"$falso\`"", 'S') -SemTeste
    Assert-Igual ($saida -match 'Em que pasta está o totk\.exe\?') $true 'jogo não encontrado: pede a pasta'
    Assert-Igual ($saida -match 'Também não está em') $true 'pasta sem totk.exe: diz e pede de novo'
    Assert-Igual ($saida -match 'Quem vai jogar hoje\?') $true 'pasta certa (com aspas e \ final): segue para o menu'
    Assert-Igual (Get-Content -LiteralPath "$semJogo\pasta-do-jogo.txt" -Raw -Encoding UTF8 -ErrorAction SilentlyContinue) $falso 'a pasta certa fica gravada'
    $saida = Invoke-LancadorDeTeste $semJogo @('1', 'J') -SemTotkDir
    Assert-Igual ($saida -match [regex]::Escape("--profile `"$falso\profile_")) $true 'sem -TotkDir: usa a pasta gravada'   # o 1.º por ordem alfabética, seja quem for
    Remove-Item -LiteralPath "$semJogo\pasta-do-jogo.txt"
    $saida = Invoke-LancadorDeTeste $semJogo @($falso, 'S')
    Assert-Igual (Test-Path -LiteralPath "$semJogo\pasta-do-jogo.txt") $false '-Teste não grava a pasta'
    # Release 1.0: sem -TotkDir nem pasta gravada, nada de caminho desta máquina; pergunta a pasta logo à entrada.
    $saida = Invoke-LancadorDeTeste $semJogo @('') -SemTotkDir
    Assert-Igual ($saida -match 'Primeira vez: onde está o jogo\?') $true 'sem -TotkDir nem pasta gravada: pergunta a pasta (primeira vez)'
    Assert-Igual ($saida -match 'falta a pasta do totk\.exe') $true 'primeira vez, Enter vazio: diz que falta a pasta'
    # SEG-004: mede tudo o que vai para o público (git ls-files menos o que só vive aqui), não só os .ps1/.bat da raiz.
    # Os padrões vão montados por partes para este ficheiro não se apanhar a si mesmo.
    $foraDoPublico = '^(\.context/|\.claude/|AGENTS\.md$|CLAUDE\.md$|skills-lock\.json$)'
    $ficheirosPublicos = @(git -C $raiz ls-files | Where-Object { $_ -notmatch $foraDoPublico })
    if ($ficheirosPublicos.Count -eq 0) {   # sem git (zip): os ficheiros de texto que se escrevem à mão
        $ficheirosPublicos = @(Get-ChildItem -LiteralPath $raiz -Recurse -File -Include '*.ps1', '*.bat', '*.md' |
            ForEach-Object { $_.FullName.Substring($raiz.Length + 1).Replace('\', '/') } | Where-Object { $_ -notmatch $foraDoPublico })
    }
    $padraoDoCaminho = 'C:' + '\\Users\\'
    $padraoDoEmail = '[\w.%+-]+' + '@' + '[\w-]+\.[\w.]+'
    $caminhosPublicos = @($ficheirosPublicos | ForEach-Object { Join-Path $raiz $_ })   # por -LiteralPath: pelo pipe, o Select-String leria o texto do caminho
    $achadosDaMaquina = @(Select-String -LiteralPath $caminhosPublicos -Pattern $padraoDoCaminho, $padraoDoEmail -Encoding UTF8 |
        Where-Object { $_.Line -notmatch 'noreply' })
    $ondeEstao = ($achadosDaMaquina | Select-Object -First 3 | ForEach-Object { "$($_.Filename):$($_.LineNumber)" }) -join ', '
    Assert-Igual $achadosDaMaquina.Count 0 "os ficheiros públicos não trazem caminhos de uma máquina nem e-mails ($ondeEstao)"

    Write-Host 'Jogo sem totk.exe'
    Remove-Item -LiteralPath "$falso\totk.exe"
    $saida = Invoke-LancadorDeTeste $falso @('')
    Assert-Igual ($saida -match 'Não encontrei o jogo') $true 'Enter vazio na pasta: o erro de sempre'
    Assert-Igual ($saida -match 'Detalhes para quem ajuda: lancador-erro\.log') $true 'o ecrã de erro diz onde está o registo'
    $registoDoErro = Get-Content -LiteralPath "$falso\lancador-erro.log" -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
    Assert-Igual ($registoDoErro -match 'Não encontrei o jogo' -and $registoDoErro -match 'Invoke-Lancador') $true 'o registo tem a mensagem e a pilha'
} finally {
    Remove-Item -LiteralPath $falso -Recurse -Force
}

Write-Host 'Atalho (criar-atalho.ps1)'
# Release 1.0: o atalho sai de um script, não de um comando com o caminho de uma máquina colado no LEIA-ME.
$pastaDoAtalho = Join-Path ([IO.Path]::GetTempPath()) "zelda-atalho-$PID"
New-Item -ItemType Directory -Path "$pastaDoAtalho\jogo" -Force | Out-Null
try {
    New-Item -ItemType File -Path "$pastaDoAtalho\jogo\totk.exe" -Force | Out-Null
    [IO.File]::WriteAllText("$pastaDoAtalho\pasta-do-jogo.txt", "$pastaDoAtalho\jogo\", (New-Object Text.UTF8Encoding $false))
    $argumentosDoAtalho = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $raiz 'criar-atalho.ps1'), '-PastaDestino', $pastaDoAtalho)
    $saida = & powershell.exe @argumentosDoAtalho -ArquivoPastaDoJogo "$pastaDoAtalho\pasta-do-jogo.txt" | Out-String
    $atalho = (New-Object -ComObject WScript.Shell).CreateShortcut("$pastaDoAtalho\Zelda TotK.lnk")
    Assert-Igual $atalho.TargetPath (Join-Path $raiz 'Jogar Zelda.bat') 'o atalho abre o Jogar Zelda.bat desta pasta'
    Assert-Igual $atalho.WorkingDirectory $raiz 'o atalho começa nesta pasta'
    Assert-Igual $atalho.IconLocation "$pastaDoAtalho\jogo\totk.exe,0" 'com a pasta gravada: ícone do totk.exe'
    Assert-Igual ($saida -match 'Atalho criado') $true 'diz onde criou o atalho'
    $saida = & powershell.exe @argumentosDoAtalho -ArquivoPastaDoJogo "$pastaDoAtalho\nao-ha.txt" | Out-String
    $atalho = (New-Object -ComObject WScript.Shell).CreateShortcut("$pastaDoAtalho\Zelda TotK.lnk")
    Assert-Igual ($atalho.IconLocation -match 'powershell\.exe,0$') $true 'sem pasta gravada: ícone do PowerShell'
    Assert-Igual ($saida -match 'abra o lançador uma vez') $true 'sem pasta gravada: diz como ter o ícone do jogo'
} finally {
    Remove-Item -LiteralPath $pastaDoAtalho -Recurse -Force
}

# Forma do código (a regra escrita vira teste), medida no índice do git: o que vai entrar no commit.
function Get-ExcessosDeForma {
    param([int]$MaxFicheiro = 500, [int]$MaxFuncao = 20)
    $excessos = @()
    foreach ($f in (git -C $raiz ls-files '*.ps1')) {
        $linhas = @(git -C $raiz show ":$f")
        if ($linhas.Count -gt $MaxFicheiro) { $excessos += "$f tem $($linhas.Count) linhas" }
        $tok = $null; $err = $null
        $ast = [Management.Automation.Language.Parser]::ParseInput(($linhas -join "`n"), [ref]$tok, [ref]$err)
        foreach ($fn in $ast.FindAll({ $args[0] -is [Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
            $n = $fn.Extent.EndLineNumber - $fn.Extent.StartLineNumber + 1
            if ($n -gt $MaxFuncao) { $excessos += "$f : $($fn.Name) tem $n linhas" }
        }
    }
    return ($excessos -join '; ')
}
Write-Host 'Forma do código'
Assert-Igual (Get-ExcessosDeForma) '' 'ficheiros até 500 linhas e funções até 20'
$apertado = Get-ExcessosDeForma -MaxFicheiro 1 -MaxFuncao 1
Assert-Igual ($apertado -match 'lancador\.ps1 tem \d+ linhas' -and $apertado -match 'Read-Tecla tem \d+ linhas') $true 'o medidor apanha excessos'

Write-Host 'Ficheiros que o git ignora'
# SEG-002: com o lançador dentro da pasta do jogo, um «git add .» não pode levar os saves (e o nome da pessoa na pasta) nem o jogo.
$protegidos = @(git -C $raiz check-ignore --no-index 'profile/save/a.sav' 'profile_rita/save/a.sav' 'totk.exe')
Assert-Igual ($protegidos -join ', ') 'profile/save/a.sav, profile_rita/save/a.sav, totk.exe' 'saves e totk.exe ficam fora do git'

Write-Host 'Portão do push'
# SEG-003: o pre-push corre o gitleaks nos commits que saem; sem gitleaks, o push não sai (dono, 02/12).
$prePush = Get-Content -LiteralPath (Join-Path $raiz '.githooks\pre-push') -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
Assert-Igual ($prePush -match 'gitleaks git --log-opts') $true 'o pre-push corre o gitleaks nos commits que vão sair'
Assert-Igual ($prePush -match 'não está instalado[^\n]*\n\s*exit 1') $true 'sem gitleaks, o pre-push trava'

Write-Host 'Textos'
# S5 (dono, 30/11): os ecrãs tratam quem joga por «você» (Feche, Prima, «a sua»); nada de «tu».
$tuteio = @(Select-String -Path (Join-Path $raiz '*.ps1') -Pattern '\b(tua|tuas|teu|teus|contigo)\b' | ForEach-Object { "$($_.Filename):$($_.LineNumber)" })
Assert-Igual ($tuteio -join ', ') '' 'textos sem «tu» (tratamento por «você»)'

Write-Host ''
$naoCorreram = (Get-CasosPrevistos) - $script:Total
if ($naoCorreram -gt 0) { Write-Host "$naoCorreram casos não correram (exceção a meio de um bloco)." -ForegroundColor Red; $script:Falhas++ }
if ($script:Falhas) { Write-Host "$($script:Falhas) de $($script:Total) falharam." -ForegroundColor Red; exit 1 }
Write-Host "Todos os $($script:Total) passaram." -ForegroundColor Green
exit 0
