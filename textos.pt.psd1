# Textos do lançador em português (o «Jogar Zelda.bat»). Carregados por Import-Textos (lancador-textos.ps1).
# Os {0} e {1} são trocados pelo -f (nome, pasta, número). Os espaços à volta dos textos ficam no código.
# Cada chave aqui tem de ser usada no código, e cada uma usada tem de estar aqui (o teste «Textos» mede-o).
@{
    # ---------------------------------------------------------------- teclas (em maiúscula, como as devolve o Read-Tecla)
    TeclaSim   = 'J'
    TeclaNovo  = 'N'
    TeclaSair  = 'S'
    TeclaOrfao = 'A'

    # ---------------------------------------------------------------- rótulos das teclas
    RotuloSim       = 'sim'
    RotuloJogar     = 'jogar'
    RotuloSair      = 'sair'
    RotuloVoltar    = 'voltar'
    RotuloContinuar = 'continuar'
    RotuloFechar    = 'fechar'
    RotuloConfirmar = 'confirmar'

    # ---------------------------------------------------------------- título
    TituloDaJanela = 'Zelda - Quem vai jogar?'
    Subtitulo      = 'lançador de jogadores  ·  TotK Recomp'

    # ---------------------------------------------------------------- tempo e datas
    Meses             = @('jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez')
    TempoNenhum       = 'ainda nada'
    TempoMinutos      = '{0} min'
    TempoHoras        = '{0} h'
    TempoHorasMinutos = '{0} h {1} min'
    DataNunca         = 'nunca jogou'
    DataHoje          = 'hoje, {0}'
    DataOntem         = 'ontem, {0}'
    DataDiaMes        = '{0} {1}'

    # ---------------------------------------------------------------- menu
    MenuPergunta      = 'Quem vai jogar hoje?'
    MenuColunaJogador = 'Jogador'
    MenuColunaTempo   = 'Tempo de jogo'
    MenuColunaUltimo  = 'Último jogo'
    MenuMarcaUltimo   = 'última vez'
    MenuEscolher      = 'escolher'
    MenuNovo          = 'novo jogador'
    MenuOrfao         = 'dar nome ao perfil sem nome'
    MenuPedido        = 'Use as setas ou o número de quem vai jogar'
    JogarComo         = 'Jogar como {0}?'

    # ---------------------------------------------------------------- sem jogadores
    VazioTitulo    = 'Ainda não há jogadores.'
    VazioIlha      = 'Esta ilha está à espera do primeiro aventureiro.'
    VazioExplica1  = 'Cada pessoa tem a sua própria aventura: os jogos guardados'
    VazioExplica2  = 'de um jogador nunca se misturam com os de outro.'
    VazioCriar     = 'criar o primeiro jogador'
    VazioPedido    = 'Prima {0} para começar'

    # ---------------------------------------------------------------- pedir um nome
    PedirRotuloNome = 'Nome'
    PedirSemTexto   = 'Enter sem nome volta à lista'

    # ---------------------------------------------------------------- pasta do jogo
    PastaTituloPrimeira = 'Primeira vez: onde está o jogo?'
    PastaTitulo         = 'Onde está o jogo?'
    PastaPergunta       = 'Em que pasta está o totk.exe?'
    PastaRotulo         = 'Pasta'
    PastaSemTexto       = 'Enter vazio sai'
    PastaDica1          = 'Cole o caminho, por exemplo: C:\Jogos\TOTK'
    PastaDica2          = 'Fica guardado para as próximas vezes.'
    PastaNaoEncontrada  = 'Não encontrei o jogo em {0}.'
    PastaEmFalta        = 'Não encontrei o jogo: falta a pasta do totk.exe.'
    PastaTambemNao      = 'Também não está em {0}.'

    # ---------------------------------------------------------------- jogador novo
    NovoTitulo         = 'Novo jogador'
    NovoPergunta       = 'Como se chama quem vai jogar?'
    NovoDica           = 'Basta o primeiro nome, por exemplo: Marta'
    NovoPastaEscondida = 'Já existe a pasta {0}, que o menu não mostra. Use outro nome.'
    NovoCriar          = 'Criar o jogador {0} e jogar?'
    NovoJaExiste       = 'Já existe o jogador {0}. Jogar como {0}?'
    NovoOutroNome      = 'Escolha outro nome.'
    NomeComprido       = 'Nome comprido demais: use até 20 letras.'
    NomeSemLetras      = 'Use pelo menos uma letra ou um número no nome.'

    # ---------------------------------------------------------------- perfil sem nome (órfão)
    OrfaoNome          = 'Sem nome'   # até 14: é a coluna do menu
    OrfaoPergunta      = 'De quem são estes jogos guardados?'
    OrfaoDica1         = 'O jogo foi aberto sem o lançador e guardou na pasta "profile".'
    OrfaoDica2         = 'Antes de mudar o nome, faço uma cópia de segurança.'
    OrfaoJaExiste      = 'Já existe um jogador com esse nome. Escolha outro (não se misturam jogos).'
    OrfaoConfirmar     = 'Dar estes jogos guardados a {0}? Faço uma cópia antes.'
    OrfaoRenomearTeste = '{0} (depois de copiar para {1})'
    OrfaoPronto        = 'Pronto: estes jogos guardados agora são de {0}. Cópia de segurança em {1}'

    # ---------------------------------------------------------------- jogo aberto
    AvisoEtiqueta = '! Atenção'
    AvisoAberto   = 'O Zelda já está aberto.'
    AvisoLinha1   = 'Feche o jogo primeiro (guarde antes de sair) e depois'
    AvisoLinha2   = 'volte aqui. Assim os jogos guardados de cada pessoa'
    AvisoLinha3   = 'ficam no sítio certo.'
    AvisoTentar   = 'já fechei, tentar de novo'
    LancadorJaAberto = 'O lançador já está aberto noutra janela. Use essa (veja na barra de tarefas).'

    # ---------------------------------------------------------------- erros
    ErroTitulo          = 'Algo correu mal'
    ErroNadaApagado     = 'Nenhum jogo guardado foi apagado.'
    ErroDetalhes        = 'Detalhes para quem ajuda: {0}'
    ErroEstreiaExiste   = 'A pasta {0} já existe; nada foi aberto.'
    ErroOrfaoPastaExiste = 'Já existe a pasta {0}. Nada foi mudado.'
    ErroJogoAberto      = 'O jogo está aberto. Feche-o e tente de novo; nada foi mudado.'
    ErroJogoAbriu       = 'O jogo abriu durante a cópia. Feche-o e tente de novo; nada foi renomeado.'
    ErroCopiaNaoConfere = 'A cópia de segurança não confere ({0} ficheiros diferentes). Nada foi renomeado.'

    # ---------------------------------------------------------------- modo -Teste
    ComandoModoTeste  = 'MODO TESTE: o jogo NÃO foi aberto.'
    ComandoPrograma   = 'Programa: {0}'
    ComandoArgumentos = 'Argumentos: {0}'
    ComandoPasta      = 'Pasta de trabalho: {0}'

    # ---------------------------------------------------------------- despedida
    DespedidaEstreia  = 'A sua aventura começa agora.'
    DespedidaContinua = 'A aventura continua lá em cima.'
    DespedidaBomJogo  = 'Bom jogo, {0}!'
    DespedidaAbrir    = 'A abrir o jogo… esta janela fecha-se sozinha.'
}
