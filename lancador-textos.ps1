<#
  Textos do lançador "Jogar Zelda": lê a tabela textos.<língua>.psd1 para $script:Textos.
  Carregado por lancador.ps1 (dot-source). Import-PowerShellDataFile e não Import-LocalizedData: este escolhe a
  língua pela do Windows e, sem o ficheiro, só escreve um erro; aqui é o .bat que escolhe, e um ficheiro em falta trava.
#>

# A tabela dos textos, ou um erro com o caminho em falta (o lançador para antes de desenhar um ecrã com buracos).
function Import-Textos {
    param([string]$Arquivo)
    if (-not (Test-Path -LiteralPath $Arquivo)) {
        # Nas duas línguas: sem a tabela ainda não há textos, e quem lê pode ter aberto o "Play Zelda.bat".
        throw "Falta o ficheiro de textos: $Arquivo. Volte a descarregar o lançador.`nMissing the text file: $Arquivo. Download the launcher again."
    }
    return (Import-PowerShellDataFile -LiteralPath $Arquivo)
}
