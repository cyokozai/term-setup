-- 見比べるためのカラースキーム候補。どれも lazy 読み込みで、:colorscheme や <leader>uC で選んだときに読まれる。
-- 既定のテーマは LazyVim のまま（tokyonight）。決めたら次のように書く:
--   { "LazyVim/LazyVim", opts = { colorscheme = "kanagawa" } },
-- 透過のオン・オフは lua/user/transparent.lua（<leader>uB）。
local T = require("user.transparent")

return {
  -- tokyonight（LazyVim 既定）: tokyonight / tokyonight-moon / -storm / -night / -day
  {
    "folke/tokyonight.nvim",
    opts = T.opts(function(on)
      return {
        transparent = on,
        styles = {
          sidebars = on and "transparent" or "dark",
          floats = on and "transparent" or "dark",
        },
      }
    end),
  },

  -- catppuccin（LazyVim に同梱）: catppuccin / catppuccin-latte / -frappe / -macchiato / -mocha
  {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = T.opts(function(on)
      return {
        transparent_background = on,
        float = { transparent = on },
        integrations = { rainbow_delimiters = true },
      }
    end),
  },

  -- kanagawa: kanagawa / kanagawa-wave / -dragon / -lotus
  {
    "rebelot/kanagawa.nvim",
    lazy = true,
    opts = T.opts(function(on)
      return {
        transparent = on,
        colors = { theme = { all = { ui = { bg_gutter = on and "none" or nil } } } },
        overrides = function()
          if not on then
            return {}
          end
          return {
            NormalFloat = { bg = "none" },
            FloatBorder = { bg = "none" },
            FloatTitle = { bg = "none" },
          }
        end,
      }
    end),
  },

  -- rose-pine: rose-pine / rose-pine-main / -moon / -dawn
  {
    "rose-pine/neovim",
    name = "rose-pine",
    lazy = true,
    opts = T.opts(function(on)
      return { styles = { transparency = on } }
    end),
  },

  -- nightfox: nightfox / duskfox / nordfox / terafox / carbonfox / dayfox / dawnfox
  {
    "EdenEast/nightfox.nvim",
    lazy = true,
    opts = T.opts(function(on)
      return { options = { transparent = on } }
    end),
  },

  -- onedark（navarasu）: onedark。style は dark / darker / cool / deep / warm / warmer / light
  {
    "navarasu/onedark.nvim",
    lazy = true,
    opts = T.opts(function(on)
      return {
        style = "dark",
        transparent = on,
        lualine = { transparent = on },
      }
    end),
  },
}
