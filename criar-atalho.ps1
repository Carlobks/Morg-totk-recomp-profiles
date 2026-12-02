<#
  Cria o atalho "Zelda TotK" no Ambiente de Trabalho, a abrir o "Jogar Zelda.bat" desta pasta.
  O ícone é o do totk.exe da pasta gravada pelo lançador (pasta-do-jogo.txt); sem ela, o do PowerShell.

  Uso: botão direito neste ficheiro > Executar com o PowerShell (ou, numa janela do PowerShell nesta pasta:
       powershell -ExecutionPolicy Bypass -File .\criar-atalho.ps1). Correr de novo substitui o atalho.
    -PastaDestino       outra pasta para o atalho (testes; padrão: o Ambiente de Trabalho)
    -ArquivoPastaDoJogo outro pasta-do-jogo.txt (testes)
    -Idioma en          cria o atalho "Play Zelda TotK", para o "Play Zelda.bat" (em inglês); o português fica
#>
param(
    [string]$PastaDestino = '',
    [string]$ArquivoPastaDoJogo = '',
    [ValidateSet('pt', 'en')][string]$Idioma = 'pt'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
# GetFolderPath segue o Ambiente de Trabalho onde ele estiver (por exemplo, dentro do OneDrive).
if (-not $PastaDestino) { $PastaDestino = [Environment]::GetFolderPath('Desktop') }
if (-not $ArquivoPastaDoJogo) { $ArquivoPastaDoJogo = Join-Path $PSScriptRoot 'pasta-do-jogo.txt' }
# Um atalho por língua, cada um com o seu .bat: os dois podem estar no Ambiente de Trabalho ao mesmo tempo.
$porIdioma = @{
    pt = @{ Nome = 'Zelda TotK.lnk'; Bat = 'Jogar Zelda.bat'; Descricao = 'Escolher quem joga e abrir o Zelda TotK'
        Criado = 'Atalho criado: {0}'; SemIcone = 'Para ter o ícone do jogo, abra o lançador uma vez (ele pergunta a pasta do jogo) e corra este script de novo.' }
    en = @{ Nome = 'Play Zelda TotK.lnk'; Bat = 'Play Zelda.bat'; Descricao = 'Choose who plays and open Zelda TotK'
        Criado = 'Shortcut created: {0}'; SemIcone = 'To get the game icon, open the launcher once (it asks for the game folder) and run this script again.' }
}
$escolhido = $porIdioma[$Idioma]

# O totk.exe da pasta gravada, ou '' se ainda não houver pasta (o lançador grava-a na primeira vez).
function Get-ExeDoJogoGravado {
    param([string]$Arquivo)
    if (-not (Test-Path -LiteralPath $Arquivo)) { return '' }
    $exe = Join-Path ([IO.File]::ReadAllText($Arquivo)).Trim().TrimEnd('\') 'totk.exe'
    if (-not (Test-Path -LiteralPath $exe)) { return '' }
    return $exe
}

function New-AtalhoDoLancador {
    param([string]$Pasta, [string]$Icone, [hashtable]$Lingua)
    $caminho = Join-Path $Pasta $Lingua.Nome
    $atalho = (New-Object -ComObject WScript.Shell).CreateShortcut($caminho)
    $atalho.TargetPath = Join-Path $PSScriptRoot $Lingua.Bat
    $atalho.WorkingDirectory = $PSScriptRoot
    $atalho.IconLocation = "$Icone,0"
    $atalho.Description = $Lingua.Descricao
    $atalho.Save()
    return $caminho
}

$exe = Get-ExeDoJogoGravado $ArquivoPastaDoJogo
$icone = if ($exe) { $exe } else { Join-Path $PSHOME 'powershell.exe' }
Write-Host ($escolhido.Criado -f (New-AtalhoDoLancador $PastaDestino $icone $escolhido))
if (-not $exe) { Write-Host $escolhido.SemIcone }
