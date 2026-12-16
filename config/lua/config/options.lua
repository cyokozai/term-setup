-- 自分用のオプションをここに書く（LazyVim の既定は変更しない）
-- 既定の一覧: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- 例: vim.opt.relativenumber = false

-- SSH 接続中は LazyVim が clipboard を空にするため、yank が手元の端末に届かない。
-- OSC 52 で手元の端末のクリップボードへ送る。paste は端末が応答しないと固まるので、レジスタの中身を返す。
if vim.env.SSH_TTY then
  local osc52 = require("vim.ui.clipboard.osc52")
  local function paste()
    return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") }
  end
  vim.g.clipboard = {
    name = "OSC 52 (copy only)",
    copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
    paste = { ["+"] = paste, ["*"] = paste },
  }
  vim.opt.clipboard = "unnamedplus"
end

-- zsh のファイル（.zsh / .zshrc など）を bash の treesitter parser で色付けする
vim.treesitter.language.register("bash", "zsh")

-- 背景透過（Ghostty の背景画像を透かす）。false で起動時から塗る。<leader>uB で切り替え
vim.g.user_transparent = true
require("user.transparent").setup()
