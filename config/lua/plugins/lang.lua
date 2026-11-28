-- シェル・Go・YAML・Terraform を見分けやすくする設定。
-- Go / YAML / Terraform の LSP などは lazyvim.json の extras（lang.go / lang.yaml / lang.terraform）で入れる。
-- ここに import を書くと LazyVim が「import の順序が違う」と警告するため、extras は lazyvim.json に置く。
return {
  -- treesitter の parser。LazyVim の ensure_installed に足される（opts_extend）
  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = {
        "bash",
        "go",
        "gomod",
        "gosum",
        "gowork",
        "yaml",
        "hcl",
        "terraform",
      },
    },
  },

  -- シェル: bash-language-server（中で shellcheck を呼ぶ）。zsh は文法が違うので LSP は付けない
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        bashls = {},
      },
    },
  },
  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "shellcheck" } },
  },

  -- 括弧の対応を深さごとに色分けする。HCL / Terraform の入れ子の { } [ ] を追いやすくするため
  {
    "HiPhish/rainbow-delimiters.nvim",
    lazy = false,
    init = function()
      vim.g.rainbow_delimiters = {
        whitelist = { "hcl", "terraform" },
      }
    end,
  },

  -- インデントガイドを階層ごとに色分けする。YAML の入れ子の深さを見分けるため。
  -- 色は rainbow-delimiters のハイライト（各テーマが定義する）を借りる
  {
    "folke/snacks.nvim",
    opts = function(_, opts)
      local colors = { "Red", "Yellow", "Blue", "Orange", "Green", "Violet", "Cyan" }
      local groups = {}
      for i in ipairs(colors) do
        groups[i] = "UserIndent" .. i
      end
      -- :colorscheme は自前のハイライトを消すので、テーマを変えるたびに張り直す
      local function define()
        for i, c in ipairs(colors) do
          vim.api.nvim_set_hl(0, groups[i], { link = "RainbowDelimiter" .. c, default = true })
        end
      end
      define()
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("user_indent_rainbow", { clear = true }),
        callback = define,
      })
      opts.indent = vim.tbl_deep_extend("force", opts.indent or {}, {
        indent = { hl = groups },
      })
    end,
  },
}
