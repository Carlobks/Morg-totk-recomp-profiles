# Zelda TotK — multiple players

*Em português: [LEIA-ME.md](LEIA-ME.md).*

**Version 1.1.0.** Tested on Windows 11 with **TotK Recomp 0.5.1** (build 889da4e7) and game version **1.4.3**. It
should work with other Recomp versions, but they were not tested: back up your save folders first. The screens come in
English (`Play Zelda.bat`) and in Portuguese (`Jogar Zelda.bat`); both use the same players and saves.

A launcher for *Zelda: Tears of the Kingdom* on [TotK Recomp](https://github.com/valentderah/totk-pc-recomp) (the PC
port): when several people play on the same computer, each one keeps their own saves. The launcher asks who is going
to play and opens the game with that person's save folder (`profile_<name>`, inside the game folder). Nothing is
renamed or copied while the game is running.

> **Unofficial fan project**, not affiliated with Nintendo or with the TotK Recomp authors. It does not include the
> game or any of its files: you need your own copy. *The Legend of Zelda* is a trademark of Nintendo.

## Requirements

- Windows 10 or 11, with Windows PowerShell 5.1 (it comes with Windows).
- TotK Recomp installed and working (the folder that holds `totk.exe`), with your own copy of the game.

## Install

1. Download the release ZIP (or `git clone`).
2. Before extracting: right-click the ZIP > **Properties** > tick **Unblock** > **OK**. This way Windows does not
   treat each file as coming from the Internet.
3. Extract it to a folder of your own, for example `Documents\Jogar Zelda`. Keep it outside the game folder.

## First run

1. Double-click `Play Zelda.bat`. The launcher asks **which folder holds `totk.exe`**: paste the path and press
   Enter. It is saved in `pasta-do-jogo.txt` for next time.
2. **If you already play:** your existing saves are in the game's `profile` folder. The menu shows them as **No
   name**: press **A** and type whose they are (see [Unnamed profile](#unnamed-profile-key-a)). Nothing is deleted.
3. **Shortcut (optional):** open PowerShell in the launcher folder and run
   `powershell -ExecutionPolicy Bypass -File .\criar-atalho.ps1 -Idioma en`. It creates a **Play Zelda TotK**
   shortcut on the desktop, with the game's icon. Running it again replaces the shortcut. (Right-click >
   **Run with PowerShell** creates the Portuguese one, **Zelda TotK**.)

## Playing

1. Open the **Play Zelda TotK** shortcut (or `Play Zelda.bat`).
2. Pick who plays:
   - **↑ ↓** move the highlight (it starts on whoever played last); **Enter** picks;
   - or the player's **number**;
   - **N** creates a new player; **Q** quits.
3. Confirm with **Y** ("Play as …?"). **Enter** or **Esc** go back to the menu, so pressing Enter repeatedly never
   opens someone else's game.

Players are listed in the order they were added. Two players with the same name show their folder next to it, for
example «Rita (ana)»; long names are shortened in the middle.

The menu shows each player's play time and the date of their last session. If the game is already running, the
launcher says so and does not open another one: close the game and press Enter. Only one launcher window opens at a
time.

## Adding a player

In the menu, press **N** and type the name (up to 20 letters; accents and spaces are fine). The game starts with no
saves, like a new game. The folder gets the name without accents, in lowercase (for example «João Pedro» →
`profile_joao_pedro`); the name with accents is kept in `jogadores.json`. If the name already exists, the launcher
asks whether you want to play as that player (confirm with **Y**); it never merges two games.

## Unnamed profile (key A)

If the game was opened without the launcher, or on the first run of someone who already played, there may be saves in
the game's `profile` folder. The menu shows it as **No name**. Press **A** to give it a name: the launcher
first copies it to `backups\profile_sem_nome_<date>`, checks the copy file by file (SHA-256), and only then renames it
to `profile_<name>`. It refuses while the game is running.

## ⚠️ Opening the game without the launcher

If you open `totk.exe` directly, the game uses the `profile` folder and **seems to have no saves**. Your games are not
gone: they are in `profile_<name>`. Close the game and open it again through the launcher. Anything you saved that
way shows up in the menu as **No name**.

## Where things are

| What | Where |
|---|---|
| Each player's saves | `<game folder>\profile_<name>\` |
| Names with accents and last player | `jogadores.json` (in the launcher folder) |
| Backups | `backups\` (in the launcher folder) |
| Game folder | `pasta-do-jogo.txt` (in the launcher folder; delete it to be asked again) |
| Last launcher error | `lancador-erro.log` (in the launcher folder) |
| Game options and mods | `<game folder>\totk.ini` and `<game folder>\mods\` — shared by all players |

To keep a player somewhere else, close the game and copy the whole `profile_<name>` folder. The launcher never deletes
the copies in `backups\`; you can delete old ones once you are sure they are not needed.

## Updating the launcher

Replace the `.bat`, `.ps1` and `.psd1` files with the new version's. **Do not delete** `jogadores.json`, `pasta-do-jogo.txt` or
the `backups\` folder.

## Updating Recomp

Before updating Recomp, **close the game and copy the `profile_*` folders somewhere else**. In the tested version
(0.5.1), the installer recreates an empty `profile` folder but does not touch `profile_*`; other versions were not
checked.

## Uninstalling

Delete the launcher folder and the shortcut. The saves stay in the game folder, in `profile_<name>`. To play one
person's games without the launcher again: close the game, keep a copy, and rename `profile_<name>` to `profile`.

## Limitations

- Game options (`totk.ini`) and mods are shared by all players.
- Only one game running at a time.
- The launcher detects the running game by its process name (`totk`) or by a program running from the game folder;
  a future Recomp version that runs from elsewhere under another name would not be seen.

## Security

- The `.bat` runs `lancador.ps1` with `-ExecutionPolicy Bypass` for that run only; it does not change your Windows
  policy.
- The launcher never deletes saves. The only step that touches a save folder (naming the unnamed profile) runs only
  with the game closed, after a verified copy and your confirmation.

## If «Something went wrong» appears

That is the error screen: it shows the error in a few words. The full error is in `lancador-erro.log`, in the launcher
folder: send that file to whoever is helping (check it first for anything you do not want to share, such as your user
name in paths). No saved game is deleted by a launcher error.

## For contributors

- `lancador.ps1` (menu and flow), `lancador-ecras.ps1` (drawing), `lancador-perfis.ps1` (folders, registry, starting
  the game), `criar-atalho.ps1` (shortcut). The screen texts and keys are in `textos.en.psd1` and `textos.pt.psd1`
  (same keys; a test checks it), loaded by `lancador-textos.ps1`. PowerShell 5.1; `.ps1` and `.psd1` files are UTF-8
  with BOM and CRLF.
- See the command without opening the game or writing anything: `.\lancador.ps1 -Teste`.
- Tests (they use a fake, temporary game folder, never the real game; close the game before running them):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File testes\testar-lancador.ps1
```

- To run the tests before each commit: `git config core.hooksPath .githooks`. This also turns on a secret scan
  before each push, which needs [gitleaks](https://github.com/gitleaks/gitleaks) installed. Without it, the push is
  refused.
- What is known about the game and why these choices were made (in Portuguese): [PESQUISA.md](PESQUISA.md).

## License

GPL-3.0 — see [LICENSE](LICENSE). Changes per version: [CHANGELOG.md](CHANGELOG.md).
