<#
  Cria o atalho "Zelda TotK" no Ambiente de Trabalho, a abrir o "Jogar Zelda.bat" desta pasta.
  O ícone é o do totk.exe da pasta gravada pelo lançador (pasta-do-jogo.txt); sem ela, o do PowerShell.

  Uso: botão direito neste ficheiro > Executar com o PowerShell (ou, numa janela do PowerShell nesta pasta:
       powershell -ExecutionPolicy Bypass -File .\criar-atalho.ps1). Correr de novo substitui o atalho.
    -PastaDestino       outra pasta para o atalho (testes; padrão: o Ambiente de Trabalho)
    -ArquivoPastaDoJogo outro pasta-do-jogo.txt (testes)
#>
param(
    [string]$PastaDestino = '',
    [string]$ArquivoPastaDoJogo = ''
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
# GetFolderPath segue o Ambiente de Trabalho onde ele estiver (por exemplo, dentro do OneDrive).
if (-not $PastaDestino) { $PastaDestino = [Environment]::GetFolderPath('Desktop') }
if (-not $ArquivoPastaDoJogo) { $ArquivoPastaDoJogo = Join-Path $PSScriptRoot 'pasta-do-jogo.txt' }

# O totk.exe da pasta gravada, ou '' se ainda não houver pasta (o lançador grava-a na primeira vez).
function Get-ExeDoJogoGravado {
    param([string]$Arquivo)
    if (-not (Test-Path -LiteralPath $Arquivo)) { return '' }
    $exe = Join-Path ([IO.File]::ReadAllText($Arquivo)).Trim().TrimEnd('\') 'totk.exe'
    if (-not (Test-Path -LiteralPath $exe)) { return '' }
    return $exe
}

function New-AtalhoDoLancador {
    param([string]$Pasta, [string]$Icone)
    $caminho = Join-Path $Pasta 'Zelda TotK.lnk'
    $atalho = (New-Object -ComObject WScript.Shell).CreateShortcut($caminho)
    $atalho.TargetPath = Join-Path $PSScriptRoot 'Jogar Zelda.bat'
    $atalho.WorkingDirectory = $PSScriptRoot
    $atalho.IconLocation = "$Icone,0"
    $atalho.Description = 'Escolher quem joga e abrir o Zelda TotK'
    $atalho.Save()
    return $caminho
}

$exe = Get-ExeDoJogoGravado $ArquivoPastaDoJogo
$icone = if ($exe) { $exe } else { Join-Path $PSHOME 'powershell.exe' }
Write-Host "Atalho criado: $(New-AtalhoDoLancador $PastaDestino $icone)"
if (-not $exe) { Write-Host 'Para ter o ícone do jogo, abra o lançador uma vez (ele pergunta a pasta do jogo) e corra este script de novo.' }
