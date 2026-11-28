# term-setup

![DJ コントローラーを操作する手](docs/images/header.jpg)

Neovim（LazyVim）と Ghostty の設定を、`make` で導入するリポジトリ。自分用の設定を `config/` と `ghostty/` に置き、LazyVim の starter に重ねて配置する。

初めて使うときは [QUICKSTART.md](QUICKSTART.md) を上から順に実行する。

## 前提

- macOS は Homebrew、Linux は apt（sudo）または Homebrew
- git、GNU make（macOS 標準の 3.81 で動く）、bash
- Neovim 0.11.2 以上（Linux の apt 経路では公式バイナリを `~/.local/opt` に入れる）

## 使い方

```sh
git clone https://github.com/cyokozai/term-setup
cd term-setup
make install   # 依存ツール、LazyVim、設定、プラグインを導入
make ghostty   # Ghostty の設定を配置（Ghostty を使う機械）
```

SSH 先の Linux 機でも、同じ手順で `make install` すれば同じ Neovim 設定になる。SSH 中は OSC 52 で yank が手元の端末のクリップボードへ届く（手元の Ghostty が OSC 52 の書き込みを許可している必要がある）。

初回の `make install` では、既存の `~/.config/nvim` などが `.bak.<日時>` に退避される。設定を壊さずに試すときは `make try` を使う（`~/.config/lazyvim` に別環境として入る。起動は `NVIM_APPNAME=lazyvim nvim`、削除は `make try-clean`）。

## make ターゲット

| ターゲット | 内容 |
|---|---|
| `make` | ターゲットの一覧 |
| `make install` | 依存ツール、LazyVim starter、`config/`、プラグイン同期を順に実行 |
| `make update` | `config/` を再適用し、プラグインを同期 |
| `make ghostty` | `ghostty/config.ghostty` を Ghostty の設定場所に配置 |
| `make try` / `make try-clean` | 別環境（`~/.config/lazyvim`）の導入と削除 |
| `make check` | 必要なツールとバージョンの確認 |
| `make health` | `:checkhealth` の結果を `health.log` に出力 |
| `make uninstall` | 導入した環境の削除（`.bak.*` は残る） |

## 変数

| 変数 | 既定値 | 内容 |
|---|---|---|
| `APPNAME` | `nvim` | 導入先 `~/.config/$(APPNAME)`。`NVIM_APPNAME` としても渡す |
| `LINK` | `1` | `1` で設定を symlink、`0` でコピー |

`LINK=1` の設定ファイルは、clone した場所を指す symlink になる。clone したディレクトリを移動・削除すると設定が切れる。

## 自分の設定を足す

`config/` 以下が `~/.config/nvim` に重なる。

- `config/lua/config/options.lua`、`keymaps.lua`、`autocmds.lua`: オプション、キーマップ、autocmd
- `config/lua/plugins/user.lua`: プラグインの追加・設定変更

既存ファイルの編集は nvim の再起動で効く。`config/` に新しいファイルを足したときは `make update` で配置する。

## Ghostty

`ghostty/config.ghostty` に、フォント（`JetBrainsMono Nerd Font`）と、SSH 先へ terminfo を送る設定（`shell-integration-features = ssh-terminfo,ssh-env`）を置く。配置先は `$XDG_CONFIG_HOME/ghostty/config.ghostty`（未設定なら `~/.config/ghostty/config.ghostty`）。macOS では、そのあとに `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` も読まれる。

背景には `ghostty/background.jpg`（冒頭と同じ画像）を使い、`make ghostty` が設定と同じ場所に配置する。濃さは `config.ghostty` の `background-image-opacity` で変える（小さいほど薄い。仮の値は 0.25）。背景は手元の Ghostty が描くので、SSH 先の機械には何も置かなくてよい。
