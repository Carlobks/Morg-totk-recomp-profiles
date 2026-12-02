# Zelda TotK — vários jogadores

*In English: [README.md](README.md).*

**Versão 1.1.0.** Testado no Windows 11 com o **TotK Recomp 0.5.1** (build 889da4e7) e o jogo **1.4.3**. Noutras
versões do Recomp deve funcionar, mas não foi testado: faça antes uma cópia das pastas de saves. Os ecrãs existem em
português (`Jogar Zelda.bat`) e em inglês (`Play Zelda.bat`); os dois usam os mesmos jogadores e os mesmos saves.

Lançador para o *Zelda: Tears of the Kingdom* no [TotK Recomp](https://github.com/valentderah/totk-pc-recomp) (o port
para PC): quando várias pessoas jogam no mesmo computador, cada uma tem os seus próprios jogos guardados. O lançador
pergunta quem vai jogar e abre o jogo com a pasta de saves dessa pessoa (`profile_<nome>`, dentro da pasta do jogo).
Nada é renomeado nem copiado durante o jogo.

> **Projeto de fãs, não oficial**, sem ligação à Nintendo nem aos autores do TotK Recomp. Não inclui o jogo nem
> ficheiros dele: precisa da sua própria cópia. *The Legend of Zelda* é marca da Nintendo.

## O que é preciso

- Windows 10 ou 11, com o Windows PowerShell 5.1 (já vem com o Windows).
- O TotK Recomp instalado e a funcionar (a pasta onde está o `totk.exe`), com a sua própria cópia do jogo.

## Instalar

1. Descarregue o ZIP da release (ou faça `git clone`).
2. Antes de descompactar: botão direito no ZIP > **Propriedades** > marque **Desbloquear** > **OK**. Assim o Windows
   não trata cada ficheiro como vindo da Internet.
3. Descompacte numa pasta sua, por exemplo `Documentos\Jogar Zelda`. Deixe-a fora da pasta do jogo.

## Primeira vez

1. Duplo clique em `Jogar Zelda.bat`. O lançador pergunta **em que pasta está o `totk.exe`**: cole o caminho e carregue
   em Enter. Fica guardado em `pasta-do-jogo.txt` para as próximas vezes.
2. **Se já joga:** os jogos que já tem estão na pasta `profile` do jogo. No menu aparecem como **Sem nome**:
   carregue em **A** e diga de quem são (ver [«Perfil sem nome»](#perfil-sem-nome-tecla-a)). Nada é apagado.
3. **Atalho (opcional):** botão direito em `criar-atalho.ps1` > **Executar com o PowerShell**. Cria o atalho
   **Zelda TotK** no Ambiente de Trabalho, com o ícone do jogo. Correr outra vez substitui o atalho.

## Jogar

1. Abra o atalho **Zelda TotK** (ou `Jogar Zelda.bat`).
2. Escolha quem joga:
   - **↑ ↓** movem o destaque (começa em quem jogou da última vez); **Enter** escolhe;
   - ou o **número** do jogador;
   - **N** cria um jogador novo; **S** sai.
3. Confirme com **J** («Jogar como …?»). **Enter** ou **Esc** voltam ao menu: assim, carregar em Enter várias vezes
   nunca abre o jogo de outra pessoa.

Os jogadores aparecem pela ordem em que foram criados. Dois jogadores com o mesmo nome mostram a pasta ao lado, por
exemplo «Rita (ana)»; os nomes compridos são encurtados ao meio.

O menu mostra, por jogador, o tempo de jogo e a data do último jogo. Se o jogo já estiver aberto, o lançador avisa e
não abre outro: feche o jogo e carregue em Enter. Só uma janela do lançador abre de cada vez.

## Acrescentar um jogador

No menu, **N** e escreva o nome (até 20 letras; acentos e espaços servem). O jogo começa sem saves, como um jogo novo.
A pasta fica com o nome sem acentos e em minúsculas (por exemplo, «João Pedro» → `profile_joao_pedro`); o nome com
acentos fica guardado em `jogadores.json`. Se o nome já existir, o lançador pergunta se quer jogar com esse jogador
(confirme com **J**); nunca junta dois jogos.

## «Perfil sem nome» (tecla A)

Se o jogo for aberto sem o lançador, ou na primeira vez de quem já jogava, pode haver saves na pasta `profile` do jogo.
O menu mostra-a como **Sem nome**. Com **A** dá-lhe um nome: o lançador copia-a primeiro para
`backups\profile_sem_nome_<data>`, confere a cópia ficheiro a ficheiro (SHA-256) e só então a renomeia para
`profile_<nome>`. Com o jogo aberto, recusa.

## ⚠️ Abrir o jogo sem o lançador

Se abrir o `totk.exe` diretamente, o jogo usa a pasta `profile` e **parece não ter saves**. Os seus jogos não
desapareceram: estão em `profile_<nome>`. Feche o jogo e volte a abri-lo pelo lançador. Se chegou a gravar alguma
coisa assim, ela aparece no menu como **Sem nome**.

## Onde estão as coisas

| O quê | Onde |
|---|---|
| Saves de cada jogador | `<pasta do jogo>\profile_<nome>\` |
| Nomes com acentos e último jogador | `jogadores.json` (na pasta do lançador) |
| Cópias de segurança | `backups\` (na pasta do lançador) |
| Pasta do jogo | `pasta-do-jogo.txt` (na pasta do lançador; apagá-lo faz o lançador perguntar de novo) |
| Último erro do lançador | `lancador-erro.log` (na pasta do lançador) |
| Opções do jogo e mods | `<pasta do jogo>\totk.ini` e `<pasta do jogo>\mods\` — valem para todos os jogadores |

Para guardar um jogador noutro lado, feche o jogo e copie a pasta `profile_<nome>` inteira. As cópias em `backups\`
nunca são apagadas pelo lançador; pode apagar as antigas quando tiver a certeza de que não fazem falta.

## Atualizar o lançador

Substitua os ficheiros `.bat`, `.ps1` e `.psd1` pelos da versão nova. **Não apague** `jogadores.json`, `pasta-do-jogo.txt` nem
a pasta `backups\`.

## Atualizar o Recomp

Antes de atualizar o Recomp, **feche o jogo e copie as pastas `profile_*` para outro sítio**. Na versão testada
(0.5.1), o instalador recria a pasta `profile` vazia mas não mexe nas `profile_*`; noutras versões não foi verificado.

## Desinstalar

Apague a pasta do lançador e o atalho. Os jogos guardados ficam na pasta do jogo, em `profile_<nome>`. Para voltar a
jogar sem o lançador com os jogos de uma pessoa: feche o jogo, guarde uma cópia e renomeie `profile_<nome>` para
`profile`.

## Limitações

- As opções do jogo (`totk.ini`) e os mods valem para todos os jogadores.
- Só um jogo aberto de cada vez.
- O lançador reconhece o jogo aberto pelo nome do processo (`totk`) ou por um programa a correr da pasta do jogo; uma
  versão futura do Recomp que corra de outro sítio com outro nome não seria vista.

## Segurança

- O `.bat` corre o `lancador.ps1` com `-ExecutionPolicy Bypass` só para essa execução; não muda a política do seu
  Windows.
- O lançador nunca apaga saves. O único passo que mexe numa pasta de saves (dar nome ao perfil sem nome) só corre
  com o jogo fechado, depois de uma cópia conferida e da sua confirmação.

## Se aparecer «Algo correu mal»

O ecrã mostra o erro em poucas palavras. O erro completo fica em `lancador-erro.log`, na pasta do lançador: é esse
ficheiro que se manda a quem ajuda (veja antes se não tem nada que não queira partilhar, como o seu nome de utilizador
nos caminhos). Nenhum jogo guardado é apagado por um erro do lançador.

## Para quem mexe no código

- `lancador.ps1` (menu e fluxo), `lancador-ecras.ps1` (desenho), `lancador-perfis.ps1` (pastas, registo, abrir o
  jogo), `criar-atalho.ps1` (atalho; com `-Idioma en`, o atalho inglês). Os textos e as teclas dos ecrãs estão em
  `textos.pt.psd1` e `textos.en.psd1` (as mesmas chaves; um teste confere-o), lidos por `lancador-textos.ps1`.
  PowerShell 5.1; os `.ps1` e os `.psd1` em UTF-8 com BOM e CRLF.
- Ver o comando sem abrir o jogo nem gravar nada: `.\lancador.ps1 -Teste`.
- Testes (usam uma pasta do jogo falsa, temporária, nunca o jogo real; feche o jogo antes de os correr):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File testes\testar-lancador.ps1
```

- Para os testes correrem antes de cada commit: `git config core.hooksPath .githooks`. Isto também liga a
  verificação de segredos antes de cada push, que precisa do [gitleaks](https://github.com/gitleaks/gitleaks)
  instalado. Sem ele, o push não sai.
- O que se sabe do jogo e o porquê destas escolhas: [PESQUISA.md](PESQUISA.md).

## Licença

GPL-3.0 — ver [LICENSE](LICENSE). Mudanças por versão: [CHANGELOG.md](CHANGELOG.md).
