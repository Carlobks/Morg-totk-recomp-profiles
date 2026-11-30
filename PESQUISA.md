# Pesquisa — multisaves no TotK Recomp

Registo do que já foi verificado, para não pesquisar de novo. Data da pesquisa: 2026-11-29.

## Ambiente

- Jogo: `<pasta do jogo>\` (a pasta `TOTK` do instalador) — **TotK Recomp** (port nativo para PC),
  release **0.5.1+889da4e7** (`build-kit/VERSION`, `totk-install.json`), jogo **1.4.3**, idioma pt-BR.
- Repositório: <https://github.com/valentderah/totk-pc-recomp> (docs em `docs/settings.md`).
- Mods instalados no PC do teste (globais): `mods/The Second Quest 1.4.3`, `mods/Unbreakable Weapons (TotK 1.4.3)`.

## Pasta de perfil (onde ficam os saves)

Padrão: `TOTK\profile\` ao lado do `totk.exe` (valor gravado no exe na compilação, `--profile` do
`build_game.py`). Conteúdo:

| Item | O que é |
|---|---|
| `account.uid` | ID da conta (16 bytes). O nome de `save/<hash>` deriva dele. Criado se faltar. |
| `save/<hash>/` | `option.sav`, `slot_00`…`slot_05` (`progress.sav`, `footprint.sav`, `caption.sav`, `direct_file_save_related.sav`), `album/` (fotos JPG) |
| `save-backup/AAAAMMDD-HHMMSS-mmm/` | cópias automáticas completas do save |
| `save-tx/work/`, `temp/`, `cache/0/` | cópia de trabalho e caches montados pelo jogo (`fs mount save -> save-tx/work`, ver log) |
| `quicksave/` | quick save (F6/F7, opção `quicksave = 1`) |
| `playtime.txt` | `total_seconds N` — tempo de jogo total |
| `loading-time.txt` | tempos do arranque |
| `mods/ResourceSizeTable...rsizetable.zs` | tabela de tamanhos fundida dos mods (regenerada no arranque) |

Formato dos `.sav`: binário TotK, cabeçalho `04 03 02 01 46 E9 49 00`, tabela hash(4 B)+valor; sem compressão.

## Como escolher outra pasta de perfil (VERIFICADO no exe/código)

1. **Linha de comando:** `totk.exe --profile "PASTA"`
   - Texto de ajuda dentro do `totk.exe`: `usage: %s [--exefs DIR] [--romfs DIR] [--profile DIR] ...`
   - `build-kit/tools/build_game.py:20`: o exe usa o perfil padrão *"unless its own command line names others"*.
   - `build-kit/runtime/host.h`: `RtConfig { exefs, romfs, profile }`; `fs.h`: `fs_host_set_profile(dir)`.
2. **Configuração `profile_dir`** (totk.ini) ou variável de ambiente **`TOTK_PROFILE_DIR`**.
   - `docs/settings.md`: "Another folder means a different set of saves." Default: pasta `profile` ao lado do exe.
   - Regra geral: toda chave pode ir como `TOTK_<NOME>` no ambiente, que vence o `totk.ini`.
   - A string `TOTK_PROFILE_DIR` existe no exe. O `totk.ini.example` local NÃO lista `profile_dir`.

⚠️ **`TOTK_PROFILE` (sem `_DIR`) é o profiler de amostragem**, não a pasta. Não usar.

## Partilhado entre todos os perfis (não muda com a pasta)

- `totk.ini` (vídeo, áudio, controles, idioma, F11 grava fullscreen aqui).
- `TOTK\mods\` (mods ligados valem para todos).
- `pipeline-cache.bin`, `shader-*`, `logs\`.

## Teste real (2026-11-29) — VERIFICADO

- `Start-Process totk.exe -WorkingDirectory TOTK -ArgumentList "--profile `"TOTK\profile teste é`""` (pasta
  vazia, com espaço e acento): o jogo criou `account.uid` ("new local account"), saves em
  `profile teste é\save\<hash novo>`, `save-tx\work`, `temp`, `cache\0`, `mods\` e `playtime.txt` lá dentro.
  O jogo mostrou "Novo jogo" sem saves. Caminhos com espaço e acento funcionam.
- Precedência: com `TOTK_PROFILE_DIR` = outra pasta **e** `--profile`, venceu o `--profile`; a pasta da
  variável ficou vazia.
- Reabrir o mesmo perfil reaproveita a conta (mesmo `save\<hash>`).
- A pasta `profile` ficou intacta: 195 ficheiros, 0 diferenças de SHA-256 antes/depois.

## Achados da auditoria (2026-11-29)

- O instalador do Recomp recria `TOTK\profile\` vazio a cada reinstalação/update (passo Cleanup,
  `always=True`, `build-kit\installer\steps.py:1110` e `:1938`); nunca apaga `profile_*`.
- `save-tx\work` fica em disco depois de fechar e é apagado no arranque seguinte **daquele** perfil
  ("host save recovery"): é por perfil, trocar de perfil é seguro.
- O jogo não tem proteção contra duas instâncias.
- O `.bat` antigo de renomear pastas tinha falhas críticas (`ren` sem conferir erro; nomes "on"/"off",
  `&`, `!`). Não reaproveitar.

## Migração (fase 3, 2026-11-29) — VERIFICADO

- Backup com `robocopy /E` para `backups\` (fora da pasta do jogo), conferido: 195/195 ficheiros, 0 diferenças
  SHA-256. Depois `Rename-Item TOTK\profile profile_<nome>`: igual ao backup (195 ficheiros, 94 233 308 bytes).
- O primeiro `Rename-Item` falhou com a pasta presa por um processo; mudar só o `Set-Location` não resolveu,
  reiniciar o processo que a prendia resolveu. Por isso o lançador confere o erro de cada passo e para.

## Lançador (fase 4, 2026-11-29) — VERIFICADO

- `Start-Process -FilePath <totk.exe> -WorkingDirectory <TOTK> -ArgumentList "--profile `"<caminho>`""`: o
  argumento vai como **uma só string**, com o caminho entre aspas e sem `\` final (um `\` antes da aspa
  escapava-a). `Remove-Item Env:TOTK_PROFILE_DIR` antes, para nada herdado confundir.
- O `playtime.txt` (`total_seconds N`) dá o tempo de jogo; a data dele serve de «último jogo».
- PowerShell 5.1: um texto com acentos mandado por pipe a outro `powershell.exe` precisa de `$OutputEncoding`
  em UTF-8 **sem BOM** (o padrão é ASCII e troca «á» por «?»; com BOM, o BOM cola-se à primeira linha).
- `2>&1` num `powershell.exe` filho com `$ErrorActionPreference = 'Stop'` torna qualquer linha do stderr num
  erro fatal: não usar.
- Redesenhar parte do ecrã com `[Console]::SetCursorPosition` mostra o cursor a percorrer as linhas: esconder
  com `[Console]::CursorVisible = $false` durante o redesenho (falha com a saída redirecionada; apanhar o erro).
- Atalho no Ambiente de Trabalho (fase 5): `WScript.Shell.CreateShortcut`, alvo `Jogar Zelda.bat`, ícone
  `totk.exe,0`.

## Não verificado (ainda)

- Se um save copiado de um perfil para outro carrega (o `save/<hash>` depende do `account.uid`;
  copiar também o `account.uid` deve evitar o problema — não testado).
- Duas instâncias ao mesmo tempo (ficheiros partilhados) — evitar; o lançador recusa abrir uma segunda.

## Abordagens para o lançador

- **A) `--profile` por jogador** (`profile_marta`, `profile_rita`): nada é renomeado; se o jogo
  fechar mal, nada fica trocado. Recomendada.
- **B) Renomear a pasta para `profile`** (ideia original): funciona com o exe sem argumentos, mas um
  fecho anormal / pasta aberta no Explorer pode deixar o perfil errado ativo ou falhar o rename.

## Decisões (2026-11-29)

- Abordagem **A (`--profile`)**: cada jogador com a sua pasta `profile_<nome>`; nada é renomeado durante o jogo.
- Visual: **menu colorido no prompt** (.bat que chama PowerShell), com lista de jogadores, tempo de jogo e "novo jogador".
- O desenvolvimento segue as regras **Morg-laws** (regras para trabalhar com agentes de IA).
