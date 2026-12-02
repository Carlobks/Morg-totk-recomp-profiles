# Launcher texts in English (the "Play Zelda.bat"). Loaded by Import-Textos (lancador-textos.ps1).
# The {0} and {1} are filled in by -f (name, folder, number). The spaces around the texts stay in the code.
# Same keys as textos.pt.psd1 (the "Textos" test checks it). The menu columns fit: player 27, time 13, mark 12.
@{
    # ---------------------------------------------------------------- keys (upper case, as Read-Tecla returns them)
    TeclaSim   = 'Y'
    TeclaNovo  = 'N'
    TeclaSair  = 'Q'
    TeclaOrfao = 'A'

    # ---------------------------------------------------------------- key labels
    RotuloSim       = 'yes'
    RotuloJogar     = 'play'
    RotuloSair      = 'quit'
    RotuloVoltar    = 'back'
    RotuloContinuar = 'continue'
    RotuloFechar    = 'close'
    RotuloConfirmar = 'confirm'

    # ---------------------------------------------------------------- title
    TituloDaJanela = 'Zelda - Who is playing?'
    Subtitulo      = 'player launcher  ·  TotK Recomp'

    # ---------------------------------------------------------------- time and dates
    Meses             = @('Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec')
    TempoNenhum       = 'nothing yet'
    TempoMinutos      = '{0} min'
    TempoHoras        = '{0} h'
    TempoHorasMinutos = '{0} h {1} min'
    DataNunca         = 'never played'
    DataHoje          = 'today, {0}'
    DataOntem         = 'yesterday, {0}'
    DataDiaMes        = '{0} {1}'

    # ---------------------------------------------------------------- menu
    MenuPergunta      = 'Who is playing today?'
    MenuColunaJogador = 'Player'
    MenuColunaTempo   = 'Time played'
    MenuColunaUltimo  = 'Last played'
    MenuMarcaUltimo   = 'last time'
    MenuEscolher      = 'choose'
    MenuNovo          = 'new player'
    MenuOrfao         = 'assign a name to the unnamed profile'
    MenuPedido        = 'Use the arrows or the number of who is playing'
    JogarComo         = 'Play as {0}?'

    # ---------------------------------------------------------------- no players
    VazioTitulo    = 'No players yet.'
    VazioIlha      = 'This island is waiting for its first adventurer.'
    VazioExplica1  = 'Each person has their own adventure: one player''s saved'
    VazioExplica2  = 'games never get mixed up with another''s.'
    VazioCriar     = 'create the first player'
    VazioPedido    = 'Press {0} to start'

    # ---------------------------------------------------------------- asking for a name
    PedirRotuloNome = 'Name'
    PedirSemTexto   = 'Enter with no name goes back to the list'

    # ---------------------------------------------------------------- game folder
    PastaTituloPrimeira = 'First time: where is the game?'
    PastaTitulo         = 'Where is the game?'
    PastaPergunta       = 'Which folder has totk.exe?'
    PastaRotulo         = 'Folder'
    PastaSemTexto       = 'Empty Enter quits'
    PastaDica1          = 'Paste the path, for example: C:\Games\TOTK'
    PastaDica2          = 'It is saved for next time.'
    PastaNaoEncontrada  = 'Could not find the game in {0}.'
    PastaEmFalta        = 'Could not find the game: the totk.exe folder is missing.'
    PastaTambemNao      = 'It is not in {0} either.'

    # ---------------------------------------------------------------- new player
    NovoTitulo         = 'New player'
    NovoPergunta       = 'What is the name of who is playing?'
    NovoDica           = 'The first name is enough, for example: Marta'
    NovoPastaEscondida = 'The folder {0} already exists, and the menu does not show it. Use another name.'
    NovoCriar          = 'Create the player {0} and play?'
    NovoJaExiste       = 'The player {0} already exists. Play as {0}?'
    NovoOutroNome      = 'Choose another name.'
    NomeComprido       = 'Name too long: use up to 20 letters.'
    NomeSemLetras      = 'Use at least one letter or number in the name.'

    # ---------------------------------------------------------------- unnamed profile (orphan)
    OrfaoNome          = 'No name'   # up to 14: it is the menu column
    OrfaoPergunta      = 'Whose saved games are these?'
    OrfaoDica1         = 'The game was opened without the launcher and saved in the "profile" folder.'
    OrfaoDica2         = 'Before renaming it, I make a backup copy.'
    OrfaoJaExiste      = 'A player with that name already exists. Choose another (games do not get mixed).'
    OrfaoConfirmar     = 'Give these saved games to {0}? I make a copy first.'
    OrfaoRenomearTeste = '{0} (after copying to {1})'
    OrfaoPronto        = 'Done: these saved games now belong to {0}. Backup copy in {1}'

    # ---------------------------------------------------------------- game open
    AvisoEtiqueta = '! Warning'
    AvisoAberto   = 'Zelda is already open.'
    AvisoLinha1   = 'Close the game first (save before quitting) and then'
    AvisoLinha2   = 'come back here. That way each person''s saved games'
    AvisoLinha3   = 'stay in the right place.'
    AvisoTentar   = 'I closed it, try again'
    LancadorJaAberto = 'The launcher is already open in another window. Use that one (see the taskbar).'

    # ---------------------------------------------------------------- errors
    ErroTitulo          = 'Something went wrong'
    ErroNadaApagado     = 'No saved game was deleted.'
    ErroDetalhes        = 'Details for whoever helps: {0}'
    ErroEstreiaExiste   = 'The folder {0} already exists; nothing was opened.'
    ErroOrfaoPastaExiste = 'The folder {0} already exists. Nothing was changed.'
    ErroJogoAberto      = 'The game is open. Close it and try again; nothing was changed.'
    ErroJogoAbriu       = 'The game opened during the copy. Close it and try again; nothing was renamed.'
    ErroCopiaNaoConfere = 'The backup copy does not match ({0} files differ). Nothing was renamed.'

    # ---------------------------------------------------------------- -Teste mode
    ComandoModoTeste  = 'TEST MODE: the game was NOT opened.'
    ComandoPrograma   = 'Program: {0}'
    ComandoArgumentos = 'Arguments: {0}'
    ComandoPasta      = 'Working folder: {0}'

    # ---------------------------------------------------------------- farewell
    DespedidaEstreia  = 'Your adventure starts now.'
    DespedidaContinua = 'The adventure goes on up there.'
    DespedidaBomJogo  = 'Have a good game, {0}!'
    DespedidaAbrir    = 'Opening the game… this window closes by itself.'
}
