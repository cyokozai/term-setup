# QuickStart

初めて clone した人が、上から順に実行すれば Neovim と Ghostty の設定が使える状態になる手順。macOS と、SSH 先の Linux 機の両方を扱う。

## 1. 前提の確認

- macOS: Homebrew が入っていること（https://brew.sh）。make は macOS 標準の 3.81 で動く
- Linux: apt と sudo が使えること。実行中に sudo のパスワードを聞かれる
- 共通: git と make が入っていること

```sh
git --version
```

```sh
make --version
```

## 2. clone

```sh
git clone https://github.com/cyokozai/term-setup
```

```sh
cd term-setup
```

## 3. ターゲットの一覧を見る

```sh
make
```

主なターゲットと、変数 `APPNAME`・`LINK` の現在値が表示される。

## 4. 導入する

```sh
make install
```

次の順に実行される。

1. `deps`: 依存ツールの導入。Homebrew があれば brew で、なければ Linux では apt で入れる。Linux では Neovim が 0.11.2 未満のときだけ公式バイナリを `~/.local/opt` に展開し、`~/.local/bin/nvim` に symlink を作る
2. `check`: nvim のバージョンと、git・lazygit・rg・fd・fzf・tree-sitter・curl の有無を表示する。nvim が無い、または 0.11.2 未満ならここで止まる
3. `apply`: 初回は、既存の `~/.config/nvim`、`~/.local/share/nvim`、`~/.local/state/nvim`、`~/.cache/nvim` を `.bak.<日時>` に退避し、LazyVim starter を `~/.config/nvim` に clone する。そのあと `config/` の中身を重ねて配置する。2 回目以降は退避も clone もせず、配置だけを行う
4. `sync`: プラグインを headless で同期する

Linux で apt 経路を使った場合は、`~/.local/bin` を PATH に通す。bash なら次の 1 行を `~/.bashrc` に足す（zsh なら `~/.zshrc`）。

```sh
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
```

## 5. Ghostty の設定を配置する（Ghostty を使う機械）

```sh
make ghostty
```

`ghostty/config.ghostty` と背景画像 `ghostty/background.jpg` が `~/.config/ghostty/`（`XDG_CONFIG_HOME` を設定していればその下）に配置される。既存のファイルがあれば、それぞれ `.bak.<日時>` に退避される。配置したら Ghostty を再起動するか、設定をリロードする。

背景画像の濃さは `ghostty/config.ghostty` の `background-image-opacity` で変える（小さいほど薄い）。背景は手元の Ghostty が描くので、SSH 先の機械には関係しない。

フォントの `JetBrainsMono Nerd Font` は、macOS では `make install` の中で brew の cask として入る。Linux では自動で入らない。SSH 先で使うだけなら、フォントは手元の Mac にあればよい。

## 6. 起動して確認する

```sh
nvim
```

nvim の中で次を実行し、警告やエラーがないか確認する。

```vim
:LazyHealth
```

## 7. テーマを見比べる

```sh
nvim samples/sample.yaml
```

`<leader>uC`（`<leader>` は Space）でテーマを選ぶ。選択中はプレビューされる。`<leader>uB` を押すと、背景の透過のオン・オフが切り替わる。

最初の起動では、treesitter の parser のコンパイルが裏で続く。色が付かないファイルがあれば、しばらく待つか、nvim を開き直す。

## 既存の設定を壊さずに試す

`~/.config/nvim` に触らず、別環境として導入できる。依存ツールの導入（`deps`）は通常の `make install` と同じく実行される。

```sh
make try
```

```sh
NVIM_APPNAME=lazyvim nvim
```

試し終わったら削除する。

```sh
make try-clean
```

## 設定を変えたあと

`config/` 以下を編集する。`LINK=1`（既定）では配置されたファイルが symlink なので、既存ファイルの編集は nvim の再起動だけで効く。

`config/` に新しいファイルを足したとき、または `LINK=0` で導入したときは、再適用が必要になる。

```sh
make update
```

`update` は `config/` の再配置とプラグインの同期を行う。導入済みでなければ止まる。

## 困ったとき

必要なツールとバージョンを確認する。

```sh
make check
```

`:checkhealth` の結果を `health.log` に出力する。

```sh
make health
```

元に戻す。`uninstall` は、設定・データ・状態・キャッシュの 4 つのディレクトリを削除する。`.bak.<日時>` は残り、brew や apt で入れたツールも残る。

```sh
make uninstall
```

退避されていた元の設定を戻すには、`.bak.<日時>` を元の名前に `mv` する。

```sh
mv ~/.config/nvim.bak.<日時> ~/.config/nvim
```

## SSH 先の Linux 機

versteck のような Linux 機でも、同じ手順（2 から 4 と 6）で使える。

- `make install` の途中で sudo のパスワードを聞かれる
- 接続元の Ghostty の設定（5）には、SSH 先へ terminfo を送る `ssh-terminfo` が入っている
- SSH 中の nvim では、yank が OSC 52 で手元の端末のクリップボードに届く。手元の端末が OSC 52 の書き込みを許可している必要がある
