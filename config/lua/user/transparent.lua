-- 背景透過の切り替え。Ghostty の背景画像を nvim の中でも透かす。
--   既定はオン。起動時から塗りたいときは options.lua で vim.g.user_transparent = false にする。
--   <leader>uB（keymaps.lua）でオン・オフを切り替える。色を見比べるときは塗ったほうが正確。
local M = {}

-- テーマの lazy.nvim 上の名前と、setup を持つモジュール名
M.themes = {
  { plugin = "tokyonight.nvim", main = "tokyonight" },
  { plugin = "catppuccin", main = "catppuccin" },
  { plugin = "kanagawa.nvim", main = "kanagawa" },
  { plugin = "rose-pine", main = "rose-pine" },
  { plugin = "nightfox.nvim", main = "nightfox" },
  { plugin = "onedark.nvim", main = "onedark" },
}

-- テーマが透過にしきれない所の保険。ColorScheme のたびに背景色を消す
M.groups = {
  "Normal",
  "NormalNC",
  "SignColumn",
  "FoldColumn",
  "LineNr",
  "EndOfBuffer",
}

function M.enabled()
  return vim.g.user_transparent ~= false
end

-- テーマの opts を「透過の状態を受け取る関数」で書くための包み
---@param fn fun(on: boolean): table
function M.opts(fn)
  return function(_, opts)
    return vim.tbl_deep_extend("force", opts or {}, fn(M.enabled()))
  end
end

local function clear_bg()
  if not M.enabled() then
    return
  end
  for _, name in ipairs(M.groups) do
    local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
    hl.bg, hl.ctermbg = nil, nil
    vim.api.nvim_set_hl(0, name, hl)
  end
end

function M.set(on)
  vim.g.user_transparent = on
  -- 読み込み済みのテーマだけ、新しい opts で setup し直す
  local Config = require("lazy.core.config")
  local Plugin = require("lazy.core.plugin")
  for _, t in ipairs(M.themes) do
    local p = Config.plugins[t.plugin]
    if p and p._.loaded then
      -- values() は最初の結果を覚えているので、_values() で opts を計算し直す
      require(t.main).setup(Plugin._values(p, p, "opts", false))
    end
  end
  if vim.g.colors_name then
    vim.cmd.colorscheme(vim.g.colors_name)
  end
end

function M.setup()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("user_transparent", { clear = true }),
    callback = clear_bg,
  })
end

return M
