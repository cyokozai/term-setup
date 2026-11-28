-- 自分用のキーマップをここに書く（LazyVim の既定は変更しない）
-- 既定の一覧: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- 例: vim.keymap.set("n", "<leader>xx", "<cmd>echo 'hi'<cr>", { desc = "例" })

-- 背景透過のオン・オフ（<leader>ub は LazyVim の「背景の明暗」なので大文字の B）
Snacks.toggle({
  name = "Transparent Background",
  get = function()
    return require("user.transparent").enabled()
  end,
  set = function(state)
    require("user.transparent").set(state)
  end,
}):map("<leader>uB")
