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
. (Join-Path $raiz 'lancador-textos.ps1')
$script:Textos = Import-Textos (Join-Path $raiz 'textos.pt.psd1')   # as mensagens das funções vêm daqui, como no lançador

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
    param([string]$TotkDir, [string[]]$Teclas, [switch]$SemTeste, [switch]$SemTotkDir, [string]$ArquivoTextos = '', [string]$Idioma = '')
    $argumentos = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $raiz 'lancador.ps1'))
    if (-not $SemTotkDir) { $argumentos += @('-TotkDir', $TotkDir) }   # sem ele: a pasta vem de pasta-do-jogo.txt (S2)
    if ($ArquivoTextos) { $argumentos += @('-ArquivoTextos', $ArquivoTextos) }
    if ($Idioma) { $argumentos += @('-Idioma', $Idioma) }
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
# 1.1 (f): cortado ao meio, o fim do nome fica à vista; cortado no fim, «Ana Beatriz Silva» e «… Sousa» saíam iguais.
$cortados = @((Format-Nome 'Ana Beatriz Silva' 14), (Format-Nome 'Ana Beatriz Sousa' 14))
Assert-Igual "$($cortados -join '|')|$(($cortados -ne $cortados[0]).Count)" "Ana Bea$([char]0x2026) Silva|Ana Bea$([char]0x2026) Sousa|1" 'nome comprido cortado ao meio: 14 caracteres e distinguíveis'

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
    # 1.1 (a): vazio ou só espaços (gravação cortada a meio) conta como estragado e fica guardado.
    [IO.File]::WriteAllText("$falso\branco.json", "  `r`n")
    [void](Read-RegistoDeJogadores "$falso\branco.json")
    Assert-Igual @(Get-ChildItem -LiteralPath $falso -Filter 'branco.json.estragado-*').Count 1 'json vazio ou só espaços é guardado como estragado'
    # 1.1 (a): grava num .tmp e troca; a versão anterior fica no .bak e não sobra nenhum .tmp.
    Save-RegistoDeJogadores "$falso\r.json" @{ ultimo = 'ana'; nomes = @{ ana = 'Ana' } }
    Assert-Igual "$((Read-RegistoDeJogadores "$falso\r.json").ultimo)|$((Read-RegistoDeJogadores "$falso\r.json.bak").ultimo)|$(Test-Path -LiteralPath "$falso\r.json.tmp")" 'ana|joao|False' 'a gravação troca o ficheiro: a anterior fica no .bak, sem .tmp'
    # 1.1 (e): os números do menu seguem a ordem de registo; quem entra depois vai para o fim, e as pastas fora do registo
    # ficam no fim, por nome. Por ordem alfabética, o «bruno» empurrava a «rita» para baixo.
    $ordenados = "$falso\ordem"
    New-Item -ItemType Directory -Path "$ordenados\profile_ana", "$ordenados\profile_rita", "$ordenados\profile_bruno", "$ordenados\profile_carla" -Force | Out-Null
    Save-RegistoDeJogadores "$ordenados\j.json" @{ ultimo = ''; nomes = @{ ana = 'Ana'; rita = 'Rita' }; ordem = @('rita', 'ana') }
    $regOrdem = Read-RegistoDeJogadores "$ordenados\j.json"
    $regOrdem.nomes['bruno'] = 'Bruno'
    Save-RegistoDeJogadores "$ordenados\j.json" $regOrdem
    $regOrdem = Read-RegistoDeJogadores "$ordenados\j.json"
    Assert-Igual (@(Get-Jogadores $ordenados $regOrdem.nomes $regOrdem.ordem).Pasta -join ',') 'rita,ana,bruno,carla' 'menu pela ordem de registo; os novos e os de fora no fim'
    # 1.1 (d): dois jogadores com o mesmo nome mostram a pasta (sem «profile_»), e a marca do último vai pela pasta.
    $iguais = "$falso\iguais"
    New-Item -ItemType Directory -Path "$iguais\profile_ana", "$iguais\profile_rita" -Force | Out-Null
    $gemeos = @(Get-Jogadores $iguais @{ ana = 'Rita'; rita = 'Rita' } @('ana', 'rita'))
    Assert-Igual ($gemeos.Rotulo -join '|') 'Rita (ana)|Rita (rita)' 'nomes iguais: o menu mostra a pasta'
    $linhasGemeos = Get-LinhasDoMenu $gemeos 'rita' $null
    Assert-Igual "$([bool]$linhasGemeos[1][3][0].Trim())|$([bool]$linhasGemeos[2][3][0].Trim())" 'False|True' 'nomes iguais: só a pasta de quem jogou leva a marca do último'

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
    Assert-Igual (Get-PerfilOrfao $falso).Nome $script:Textos.OrfaoNome 'profile\save com ficheiro é órfão'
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
    $antes = Read-RegistoDeJogadores "$falso\jogadores.json"
    $noUm = @(Get-Jogadores $falso $antes.nomes $antes.ordem)[0].Pasta   # pela ordem de registo (1.1 e), não alfabética
    $saida = Invoke-LancadorDeTeste $falso @('1', 'J') -SemTeste
    Assert-Igual ($saida -match 'propriedade|property') $false 'jogador que já existe: sem erro de propriedade'
    Assert-Igual (Read-RegistoDeJogadores "$falso\jogadores.json").ultimo $noUm 'jogador que já existe (o do 1) fica como último'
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
    # 1.1 (b): um Recomp novo com outro nome de .exe também conta, se correr de dentro da pasta do jogo.
    Copy-Item -LiteralPath "$env:SystemRoot\System32\PING.EXE" -Destination "$fingido\recomp_novo.exe"
    $processo = Start-Process -FilePath "$fingido\recomp_novo.exe" -ArgumentList '-n 6 127.0.0.1' -WindowStyle Hidden -PassThru
    Assert-Igual "$(Test-JogoAberto -Nomes @('nao_existe_xyz') -TotkDir $falso)|$(Test-JogoAberto -Nomes @('nao_existe_xyz') -TotkDir "$falso\vazio")" 'True|False' 'jogo aberto também pelo caminho do processo, só dentro da pasta do jogo'
    $saida = Invoke-LancadorDeTeste $falso @('', 'S')
    Assert-Igual ($saida -match 'O Zelda já está aberto') $true 'jogo com outro nome de .exe: o lançador avisa'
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
    # 1.1 (c): um caminho relativo escrito à mão conta a partir da pasta do pasta-do-jogo.txt, e o --profile sai absoluto.
    [IO.File]::WriteAllText("$semJogo\pasta-do-jogo.txt", '..\', (New-Object Text.UTF8Encoding $false))
    $saida = Invoke-LancadorDeTeste $semJogo @('1', 'J') -SemTotkDir
    Assert-Igual ($saida -match [regex]::Escape("--profile `"$falso\profile_")) $true 'caminho relativo na pasta gravada: --profile absoluto'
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

    Write-Host 'Ficheiro de textos (1.1)'
    # Sem a tabela dos textos, o lançador trava logo e diz qual falta, em vez de ecrãs com buracos.
    $semTextos = "$falso\nao-ha\textos.pt.psd1"
    $saida = Invoke-LancadorDeTeste $falso @('S') -ArquivoTextos $semTextos
    Assert-Igual "$($saida -match 'Falta o ficheiro de textos')|$($saida.Contains($semTextos))|$LASTEXITCODE" 'True|True|1' 'sem o ficheiro de textos: para, diz qual falta e sai com 1'
    Assert-Igual ($saida -match 'Missing the text file') $true 'sem o ficheiro de textos: a mensagem também em inglês (ainda não se sabe a língua)'

    Write-Host 'Inglês (1.1, Play Zelda.bat)'
    # -Idioma en escolhe textos.en.psd1: o ecrã e as teclas mudam, as pastas dos saves não.
    # Pasta falsa própria: na de cima os testes anteriores já criaram outros jogadores, e o 1 deixou de ser a Rita.
    $ingles = New-TotkFalso
    $saida = Invoke-LancadorDeTeste $ingles @('1', 'Y') -Idioma en
    Assert-Igual "$($saida -match 'Who is playing today\?')|$($saida -match 'Play as Rita\?')|$($saida.Contains("$ingles\profile_rita"))" 'True|True|True' 'em inglês: o menu em inglês e Y abre o profile_ certo'
    $saida = Invoke-LancadorDeTeste $ingles @('1', 'J') -Idioma en
    Assert-Igual ($saida -match '--profile') $false 'em inglês: J não confirma'
    $saida = Invoke-LancadorDeTeste $ingles @('Q', '1', 'Y') -Idioma en
    Assert-Igual ($saida -match '--profile') $false 'em inglês: Q sai logo'
    $saida = Invoke-LancadorDeTeste $ingles @('1', 'Y') -Idioma pt
    Assert-Igual "$($saida -match 'Quem vai jogar hoje\?')|$($saida -match '--profile')" 'True|False' 'com -Idioma pt: o português de sempre (Y não confirma)'
    $saida = Invoke-LancadorDeTeste $ingles @('S') -Idioma fr
    Assert-Igual ($saida -match '--profile') $false 'uma língua que não existe não abre o jogo'
    Remove-Item -LiteralPath $ingles -Recurse -Force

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
    # 1.1 (G4): -Idioma en cria um atalho próprio para o Play Zelda.bat, sem apagar o português.
    $saida = & powershell.exe @argumentosDoAtalho -ArquivoPastaDoJogo "$pastaDoAtalho\pasta-do-jogo.txt" -Idioma en | Out-String
    $atalhoIngles = (New-Object -ComObject WScript.Shell).CreateShortcut("$pastaDoAtalho\Play Zelda TotK.lnk")
    Assert-Igual "$($atalhoIngles.TargetPath)|$($atalhoIngles.Description)" "$(Join-Path $raiz 'Play Zelda.bat')|Choose who plays and open Zelda TotK" 'com -Idioma en: o atalho abre o Play Zelda.bat, descrito em inglês'
    Assert-Igual "$(Test-Path -LiteralPath "$pastaDoAtalho\Zelda TotK.lnk")|$($saida -match 'Shortcut created')" 'True|True' 'com -Idioma en: o atalho português fica, e a mensagem sai em inglês'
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
$tuteio = @(Select-String -Path (Join-Path $raiz '*.ps1'), (Join-Path $raiz '*.psd1') -Pattern '\b(tua|tuas|teu|teus|contigo)\b' | ForEach-Object { "$($_.Filename):$($_.LineNumber)" })
Assert-Igual ($tuteio -join ', ') '' 'textos sem «tu» (tratamento por «você»)'
# 1.1: num hashtable, uma chave mal escrita dá $null calado (o StrictMode não a apanha); por isso a relação é medida.
$tabelaDosTextos = Import-PowerShellDataFile (Join-Path $raiz 'textos.pt.psd1')
$codigoDoLancador = @(Get-ChildItem -LiteralPath $raiz -Filter 'lancador*.ps1' | ForEach-Object { $_.FullName })
$chavesUsadas = @(Select-String -LiteralPath $codigoDoLancador -Pattern '\$script:Textos\.(\w+)' -AllMatches -CaseSensitive |
    ForEach-Object { $_.Matches } | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$chavesEmFalta = @($chavesUsadas | Where-Object { -not $tabelaDosTextos.ContainsKey($_) })
$chavesMortas = @($tabelaDosTextos.Keys | Where-Object { $chavesUsadas -cnotcontains $_ } | Sort-Object)
Assert-Igual "$($chavesEmFalta -join ',')|$($chavesMortas -join ',')" '|' 'cada texto usado está na tabela, e a tabela não tem textos mortos'
# 1.1 (G4): o inglês tem as mesmas chaves que o português (a relação, não os textos), e as teclas não se repetem.
$tabelaInglesa = @{}
if (Test-Path -LiteralPath (Join-Path $raiz 'textos.en.psd1')) { $tabelaInglesa = Import-PowerShellDataFile (Join-Path $raiz 'textos.en.psd1') }
$soNumaTabela = @(Compare-Object @($tabelaDosTextos.Keys) @($tabelaInglesa.Keys) | ForEach-Object { $_.InputObject } | Sort-Object)
Assert-Igual ($soNumaTabela -join ',') '' 'textos.en.psd1 tem as mesmas chaves que textos.pt.psd1'
$teclasInglesas = @('TeclaSim', 'TeclaNovo', 'TeclaSair', 'TeclaOrfao' | Where-Object { $tabelaInglesa.ContainsKey($_) } | ForEach-Object { $tabelaInglesa[$_] })
Assert-Igual "$($teclasInglesas -join '')|$(@($teclasInglesas | Sort-Object -Unique).Count)" 'YNQA|4' 'teclas em inglês: Y, N, Q, A, sem repetir'
Assert-Igual "$(@($tabelaInglesa['Meses']).Count)|$(@($tabelaDosTextos.Meses).Count)" '12|12' 'os 12 meses nas duas línguas'
# O nome do órfão no menu vai pelo Format-Nome (14): mais comprido, saía cortado ao meio, «Perfil …m nome» (dono, 02/12).
$orfaosCortados = @(@($tabelaDosTextos, $tabelaInglesa) | Where-Object { $_.ContainsKey('OrfaoNome') -and (Format-Nome $_.OrfaoNome 14).Trim() -cne $_.OrfaoNome } | ForEach-Object { $_.OrfaoNome })
Assert-Igual ($orfaosCortados -join ', ') '' 'o nome do perfil sem nome cabe na coluna do menu, nas duas línguas'
$batIngles = Get-Content -LiteralPath (Join-Path $raiz 'Play Zelda.bat') -Raw -ErrorAction SilentlyContinue
Assert-Igual ([bool]($batIngles -match 'lancador\.ps1" -Idioma en %\*')) $true 'Play Zelda.bat chama o mesmo lancador.ps1 com -Idioma en'

Write-Host ''
$naoCorreram = (Get-CasosPrevistos) - $script:Total
if ($naoCorreram -gt 0) { Write-Host "$naoCorreram casos não correram (exceção a meio de um bloco)." -ForegroundColor Red; $script:Falhas++ }
if ($script:Falhas) { Write-Host "$($script:Falhas) de $($script:Total) falharam." -ForegroundColor Red; exit 1 }
Write-Host "Todos os $($script:Total) passaram." -ForegroundColor Green
exit 0
