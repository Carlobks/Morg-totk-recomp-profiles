<#
  Lógica dos perfis do lançador "Jogar Zelda": listar jogadores, nomes de pasta, registo dos nomes bonitos,
  perfil órfão, backup conferido e abrir o jogo. Sem ecrãs. Carregado por lancador.ps1 (dot-source).

  Cada jogador é a pasta TOTK\profile_<pasta>, com <pasta> só em a-z0-9_. O nome bonito ("João") e o último
  jogador ficam em jogadores.json, ao lado do lançador (fora das pastas de save).
#>

# ---------------------------------------------------------------- nomes
# "João & Bia" -> "joao_bia". Pode devolver '' se o nome não tiver letras nem números.
function ConvertTo-NomeDePasta {
    param([string]$Nome)
    $decomposto = $Nome.Normalize([Text.NormalizationForm]::FormD).ToCharArray()
    $semAcento = -join ($decomposto | Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' })
    $pasta = ($semAcento.ToLowerInvariant() -replace '[^a-z0-9]+', '_').Trim('_')
    if ($pasta.Length -gt 24) { $pasta = $pasta.Substring(0, 24).TrimEnd('_') }
    return $pasta
}

# Devolve '' se o nome serve, ou a explicação do problema.
function Get-ErroDoNome {
    param([string]$Nome)
    $Nome = $Nome.Trim()
    if ($Nome.Length -gt 20) { return $script:Textos.NomeComprido }
    if (-not (ConvertTo-NomeDePasta $Nome)) { return $script:Textos.NomeSemLetras }
    return ''
}

# Nome a mostrar: o guardado no registo, ou a pasta com maiúscula ("maria_joao" -> "Maria Joao").
function Get-NomeBonito {
    param([string]$Pasta, [hashtable]$Nomes)
    if ($Nomes -and $Nomes.ContainsKey($Pasta) -and $Nomes[$Pasta]) { return $Nomes[$Pasta] }
    return (Get-Culture).TextInfo.ToTitleCase(($Pasta -replace '_', ' '))
}

# ---------------------------------------------------------------- registo (jogadores.json)
# O conteúdo do jogadores.json, ou $null se estiver estragado (o estragado fica guardado ao lado).
function Read-JsonDoRegisto {
    param([string]$Arquivo)
    try {
        $texto = [IO.File]::ReadAllText($Arquivo)
        # Vazio ou só espaços: gravação cortada a meio. O ConvertFrom-Json não reclama, mas os nomes perderam-se.
        if ([string]::IsNullOrWhiteSpace($texto)) { throw 'jogadores.json vazio' }
        return ($texto | ConvertFrom-Json)
    } catch {
        # Guarda o estragado antes que o próximo Save-RegistoDeJogadores o grave por cima (os nomes ficam recuperáveis).
        Copy-Item -LiteralPath $Arquivo -Destination ($Arquivo + '.estragado-' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
        return $null
    }
}

function Read-RegistoDeJogadores {
    param([string]$Arquivo)
    # «ordem»: as pastas pela ordem em que estão no json, que é a do menu (o hashtable dos nomes não a guarda).
    $registo = @{ ultimo = ''; nomes = @{}; ordem = @() }
    if (-not (Test-Path -LiteralPath $Arquivo)) { return $registo }
    $lido = Read-JsonDoRegisto $Arquivo
    if ($null -eq $lido) { return $registo }
    # Chaves lidas por PSObject.Properties: um json escrito à mão sem «ultimo» ou «nomes» não rebenta com o StrictMode.
    $ultimoLido = $lido.PSObject.Properties['ultimo']
    if ($ultimoLido -and $ultimoLido.Value) { $registo.ultimo = [string]$ultimoLido.Value }
    $nomesLidos = $lido.PSObject.Properties['nomes']
    if ($nomesLidos -and $nomesLidos.Value) {
        foreach ($p in $nomesLidos.Value.PSObject.Properties) { $registo.nomes[$p.Name] = [string]$p.Value; $registo.ordem += $p.Name }
    }
    return $registo
}

# Os nomes pela ordem de registo: primeiro os que já estavam (a «ordem» lida), depois os novos, por pasta.
function Get-NomesPorOrdem {
    param([hashtable]$Registo)
    $nomes = [ordered]@{}
    $pastas = @(@($Registo['ordem']) + @($Registo.nomes.Keys | Sort-Object) | Where-Object { $_ })
    foreach ($pasta in $pastas) {
        if ($Registo.nomes.ContainsKey($pasta) -and -not $nomes.Contains($pasta)) { $nomes[$pasta] = $Registo.nomes[$pasta] }
    }
    return $nomes
}

function Save-RegistoDeJogadores {
    param([string]$Arquivo, [hashtable]$Registo)
    $json = [pscustomobject]@{ ultimo = $Registo.ultimo; nomes = [pscustomobject](Get-NomesPorOrdem $Registo) } | ConvertTo-Json
    $temporario = $Arquivo + '.tmp'
    [IO.File]::WriteAllText($temporario, $json, (New-Object Text.UTF8Encoding $false))
    # Troca de uma vez: um corte a meio deixa o antigo ou o novo inteiros, nunca meio ficheiro. O anterior fica no .bak.
    if (Test-Path -LiteralPath $Arquivo) { [IO.File]::Replace($temporario, $Arquivo, $Arquivo + '.bak') }
    else { [IO.File]::Move($temporario, $Arquivo) }
}

# ---------------------------------------------------------------- ler um perfil
# playtime.txt tem "total_seconds N"; devolve os minutos (0 se não houver).
function Get-MinutosDeJogo {
    param([string]$Pasta)
    $f = Join-Path $Pasta 'playtime.txt'
    if (-not (Test-Path -LiteralPath $f)) { return 0 }
    $m = [regex]::Match([string](Get-Content -LiteralPath $f -Raw), 'total_seconds\s+(\d+)')
    if (-not $m.Success) { return 0 }
    return [int][math]::Floor([long]$m.Groups[1].Value / 60)
}

# O jogo reescreve playtime.txt ao fechar: a data dele é o último jogo.
function Get-UltimoJogo {
    param([string]$Pasta)
    $f = Join-Path $Pasta 'playtime.txt'
    if (-not (Test-Path -LiteralPath $f)) { return $null }
    return (Get-Item -LiteralPath $f).LastWriteTime
}

function New-Jogador {
    param([string]$Nome, [string]$Pasta, [string]$Caminho)
    [pscustomobject]@{
        Nome = $Nome; Pasta = $Pasta; Caminho = $Caminho.TrimEnd('\')
        Rotulo = $Nome   # o que o menu mostra; Get-Jogadores junta a pasta a um nome repetido. O Nome é o que se grava
        Minutos = Get-MinutosDeJogo $Caminho; Ultimo = Get-UltimoJogo $Caminho
        Estreia = $false   # a pasta já existe; o jogador novo (Read-JogadorNovo) traz $true. Invoke-Jogo lê-a sempre (StrictMode)
    }
}

# Os jogadores (pastas profile_<a-z0-9_>), pela ordem de registo ($Ordem); os de fora dele no fim, por ordem
# alfabética do nome. Assim os números do menu não mudam quando entra alguém. Outras pastas são ignoradas.
function Get-Jogadores {
    param([string]$TotkDir, [hashtable]$Nomes, [string[]]$Ordem = @())
    # Sem SilentlyContinue: uma pasta ilegível mostraria «Ainda não há jogadores» e levaria a criar um jogador novo.
    $pastas = Get-ChildItem -LiteralPath $TotkDir -Directory -ErrorAction Stop |
        Where-Object { $_.Name -cmatch '^profile_[a-z0-9_]+$' }
    $lista = foreach ($p in $pastas) {
        $pasta = $p.Name.Substring(8)
        New-Jogador (Get-NomeBonito $pasta $Nomes) $pasta $p.FullName
    }
    $posicao = { $i = [array]::IndexOf(@($Ordem), $_.Pasta); if ($i -lt 0) { [int]::MaxValue } else { $i } }
    $lista = @($lista | Sort-Object $posicao, Nome)
    # Dois com o mesmo nome (o registo é escrito à mão ou veio de outra versão): «Rita (ana)», para se saber qual é qual.
    foreach ($grupo in @($lista | Group-Object Nome | Where-Object { $_.Count -gt 1 })) {
        foreach ($j in $grupo.Group) { $j.Rotulo = "$($j.Nome) ($($j.Pasta))" }
    }
    return $lista
}

# TOTK\profile com jogos guardados: o jogo foi aberto sem --profile (ou o instalador recriou a pasta).
function Get-PerfilOrfao {
    param([string]$TotkDir)
    $pasta = Join-Path $TotkDir 'profile'
    $save = Join-Path $pasta 'save'
    if (-not (Test-Path -LiteralPath $save)) { return $null }
    $algum = Get-ChildItem -LiteralPath $save -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $algum) { return $null }
    return (New-Jogador $script:Textos.OrfaoNome 'profile' $pasta)
}

# ---------------------------------------------------------------- jogo
# Pelo nome, ou por um processo que corre de dentro da pasta do jogo (um Recomp novo pode trocar o nome do .exe).
function Test-JogoAberto {
    param([string[]]$Nomes = @('totk', 'totk_xlate'), [string]$TotkDir = '')
    if (Get-Process -Name $Nomes -ErrorAction SilentlyContinue) { return $true }
    if (-not $TotkDir) { return $false }
    $dentro = [IO.Path]::GetFullPath($TotkDir).TrimEnd('\') + '\'
    # Path nulo: processo protegido ou de outro utilizador (acesso negado); não é o jogo desta pessoa.
    return [bool](Get-Process | Where-Object { $_.Path -and $_.Path.StartsWith($dentro, [StringComparison]::OrdinalIgnoreCase) })
}

# Uma só string, com o caminho entre aspas (aceita espaços e acentos; verificado na fase 2).
function Get-ArgumentoDoPerfil {
    param([string]$Caminho)
    return '--profile "' + $Caminho.TrimEnd('\') + '"'
}

# Sem -Force: se a pasta já existir (outra janela, ou outras maiúsculas), um jogo «novo» abriria os jogos de outra pessoa.
function New-PastaDeEstreia {
    param([string]$Caminho)
    if (Test-Path -LiteralPath $Caminho) { throw ($script:Textos.ErroEstreiaExiste -f (Split-Path -Leaf $Caminho)) }
    New-Item -ItemType Directory -Path $Caminho -ErrorAction Stop | Out-Null
}

function Start-Jogo {
    param([string]$TotkDir, [string]$Caminho)
    Remove-Item Env:TOTK_PROFILE_DIR -ErrorAction SilentlyContinue
    $exe = Join-Path $TotkDir 'totk.exe'
    Start-Process -FilePath $exe -WorkingDirectory $TotkDir -ArgumentList (Get-ArgumentoDoPerfil $Caminho) -ErrorAction Stop | Out-Null
}

# ---------------------------------------------------------------- dar nome ao órfão (com backup conferido)
# Mapa caminho-relativo -> SHA-256 de todos os ficheiros de uma pasta.
function Get-HashesDaPasta {
    param([string]$Pasta)
    $raiz = (Get-Item -LiteralPath $Pasta).FullName.TrimEnd('\')
    $hashes = @{}
    foreach ($f in (Get-ChildItem -LiteralPath $raiz -Recurse -File -Force)) {
        $hashes[$f.FullName.Substring($raiz.Length)] = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    }
    return $hashes
}

# Quantos ficheiros faltam ou diferem entre duas pastas (0 = iguais).
function Measure-DiferencasEntrePastas {
    param([string]$PastaA, [string]$PastaB)
    $a = Get-HashesDaPasta $PastaA; $b = Get-HashesDaPasta $PastaB
    $todos = @($a.Keys) + @($b.Keys) | Sort-Object -Unique
    return @($todos | Where-Object { $a[$_] -ne $b[$_] }).Count
}

function Copy-PerfilParaBackup {
    param([string]$Origem, [string]$PastaBackups)
    $destino = Join-Path $PastaBackups ('profile_sem_nome_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
    New-Item -ItemType Directory -Path $PastaBackups -Force | Out-Null
    Copy-Item -LiteralPath $Origem -Destination $destino -Recurse -ErrorAction Stop
    $diferencas = Measure-DiferencasEntrePastas $Origem $destino
    if ($diferencas -ne 0) { throw ($script:Textos.ErroCopiaNaoConfere -f $diferencas) }
    return $destino
}

# Regra n.º 1: jogo fechado, backup conferido; o "sim" é a confirmação no lançador (Read-DonoDoOrfao).
function Rename-PerfilOrfao {
    param([string]$TotkDir, [string]$Pasta, [string]$PastaBackups)
    $origem = Join-Path $TotkDir 'profile'
    $novoNome = "profile_$Pasta"
    if (Test-Path -LiteralPath (Join-Path $TotkDir $novoNome)) { throw ($script:Textos.ErroOrfaoPastaExiste -f $novoNome) }
    if (Test-JogoAberto -TotkDir $TotkDir) { throw $script:Textos.ErroJogoAberto }
    $backup = Copy-PerfilParaBackup $origem $PastaBackups
    # A cópia leva segundos: o jogo pode ter aberto entretanto (a cópia fica em backups\).
    if (Test-JogoAberto -TotkDir $TotkDir) { throw $script:Textos.ErroJogoAbriu }
    Rename-Item -LiteralPath $origem -NewName $novoNome -ErrorAction Stop
    return $backup
}
