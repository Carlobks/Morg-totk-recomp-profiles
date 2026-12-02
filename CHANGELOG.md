# Changelog

Formato: [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/); versões: [SemVer](https://semver.org/lang/pt-BR/).

## [1.1.0] — 2026-12-02

### Adicionado
- Ecrãs em inglês: `Play Zelda.bat` abre o mesmo lançador com `-Idioma en` (teclas **Y** sim, **N** novo, **Q**
  sair, **A** perfil sem nome). O `Jogar Zelda.bat` continua igual. Os jogadores e os saves são os mesmos nas duas
  línguas.
- `criar-atalho.ps1 -Idioma en` cria o atalho **Play Zelda TotK**, ao lado do português.
- Os textos dos ecrãs passam para `textos.pt.psd1` e `textos.en.psd1`. Sem eles, o lançador para e diz qual falta.

### Mudado
- O menu mostra os jogadores pela ordem em que foram criados (antes, por ordem alfabética).
- Dois jogadores com o mesmo nome aparecem com a pasta ao lado, por exemplo «Rita (ana)».
- Os nomes compridos são encurtados ao meio («Ana Bea… Silva»), para se distinguirem.
- O perfil sem nome aparece no menu como **Sem nome** (o «Perfil sem nome» saía cortado).

### Corrigido
- `jogadores.json` é gravado num ficheiro à parte e só depois trocado, com uma cópia `.bak`. Um ficheiro vazio conta
  como estragado e é guardado à parte.
- O jogo conta como aberto também quando corre da pasta do jogo com outro nome de processo.
- Um caminho relativo em `pasta-do-jogo.txt` passa a absoluto antes de abrir o jogo.

## [1.0.1] — 2026-12-02

Só segurança de quem contribui; o lançador em si não muda.

### Segurança
- Hook de pre-push (`.githooks/pre-push`): o [gitleaks](https://github.com/gitleaks/gitleaks) procura segredos nos
  commits que vão sair. Sem o gitleaks instalado, o push não sai.
- Os testes procuram caminhos da pasta pessoal do Windows e e-mails em todos os ficheiros do repositório, não só
  nos `.ps1` e `.bat` da raiz.

## [1.0.0] — 2026-11-30

Primeira versão pública. Testada no Windows 11 com o TotK Recomp 0.5.1 (build 889da4e7) e o jogo 1.4.3.

### Adicionado
- Lançador (`Jogar Zelda.bat` + `lancador.ps1`): pergunta quem joga e abre `totk.exe --profile` com a pasta
  `profile_<nome>` dessa pessoa; nada é renomeado durante o jogo.
- Menu com setas, números, tempo de jogo e data do último jogo; confirmação com **J** antes de abrir.
- Jogador novo (**N**) com nome livre (acentos e espaços); recusa nomes que dariam a pasta de outra pessoa.
- «Perfil sem nome» (**A**): dá nome aos saves da pasta `profile` depois de uma cópia em `backups\` conferida por
  SHA-256, com o jogo fechado.
- Proteções: avisa com o jogo aberto; só uma janela do lançador de cada vez; `jogadores.json` estragado é guardado à
  parte; erro completo em `lancador-erro.log`.
- Na primeira vez, pergunta a pasta do jogo e guarda-a em `pasta-do-jogo.txt`.
- `criar-atalho.ps1`: cria o atalho no Ambiente de Trabalho com o ícone do jogo.
- Testes com uma pasta do jogo falsa (`testes\testar-lancador.ps1`) e hook de pre-commit.
