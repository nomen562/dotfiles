-- ========================================================================== --
-- 1. GLOBAL OPTIONS
-- ========================================================================== --
vim.opt.termguicolors = true
vim.opt.encoding = "utf-8"
vim.scriptencoding = "utf-8"
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.mouse = "a"
vim.g.mapleader = " "
vim.opt.signcolumn = "yes"

-- ========================================================================== --
-- 2. PRETTIER DIAGNOSTICS (Modern API)
-- ========================================================================== --
local signs = {
  [vim.diagnostic.severity.ERROR] = "󰅚 ",
  [vim.diagnostic.severity.WARN]  = "󱄊 ",
  [vim.diagnostic.severity.HINT]  = "󰌵 ",
  [vim.diagnostic.severity.INFO]  = "󰋽 ",
}

vim.diagnostic.config({
  signs = { text = signs },
  virtual_text = { prefix = "●" },
  update_in_insert = false,
  underline = true,
  severity_sort = true,
})

-- ========================================================================== --
-- 3. FILE-SPECIFIC CONFIGURATION
-- ========================================================================== --
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "c", "cpp", "lua", "java" },
  callback = function()
  vim.opt_local.tabstop = 4
  vim.opt_local.shiftwidth = 4
  vim.opt_local.expandtab = true
  end,
})

-- ========================================================================== --
-- 4. LAZY.NVIM BOOTSTRAP
-- ========================================================================== --
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git", "--branch=stable", lazypath
  })
  end
  vim.opt.rtp:prepend(lazypath)

  -- ========================================================================== --
  -- 5. PLUGIN SETUP
  -- ========================================================================== --
  require("lazy").setup({

    -- Theme
    {
      "folke/tokyonight.nvim",
      lazy = false,
      priority = 1000,
      config = function()
      vim.cmd([[colorscheme tokyonight-moon]])
      end,
    },

    -- Tree-sitter (New Configuration Style)
  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    main = "nvim-treesitter.configs", -- Force lazy to find the module if needed
    opts = {
      ensure_installed = { "c", "cpp", "lua", "java", "vim", "vimdoc" },
      auto_install = true,
      highlight = { enable = true },
      indent = { enable = true },
    },
    config = function(_, opts)
    local status, ts_configs = pcall(require, "nvim-treesitter.configs")
    if status then
      ts_configs.setup(opts)
      else
        require("nvim-treesitter").setup(opts)
        end
    end,
  },

  -- LSP Configuration (0.11+ Syntax)
  {
    "neovim/nvim-lspconfig",
    dependencies = { "hrsh7th/cmp-nvim-lsp" },
    config = function()
    local capabilities = require("cmp_nvim_lsp").default_capabilities()

    vim.lsp.config("clangd", {
      cmd = {
        "clangd",
        "--background-index",
        "--clang-tidy",
        "--compile-commands-dir=build", -- Points clangd to your build folder
        "--header-insertion=iwyu",
        "--completion-style=detailed",
        "--fallback-style=llvm",
      },
      capabilities = capabilities,
    })

    vim.lsp.enable("clangd")

    -- Keymaps
    vim.keymap.set("n", "K", vim.lsp.buf.hover, {})
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, {})
    vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, {})
    end,
  },

  -- Autopairs
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    opts = {}
  },

  -- Autocompletion (UPDATED with LuaSnip)
  {
    "hrsh7th/nvim-cmp",
    event = "InsertEnter",
    dependencies = { 
      "hrsh7th/cmp-nvim-lsp",
      "L3MON4D3/LuaSnip",             -- Added LuaSnip dependency
      "saadparwaiz1/cmp_luasnip",     -- Added cmp source for LuaSnip
    },
    config = function()
    local cmp = require("cmp")
    local luasnip = require("luasnip")

    cmp.setup({
      snippet = {
        expand = function(args)
          luasnip.lsp_expand(args.body)
        end,
      },
      mapping = cmp.mapping.preset.insert({
        ["<Tab>"] = cmp.mapping(function(fallback)
          if cmp.visible() then
            cmp.select_next_item()
          elseif luasnip.expand_or_jumpable() then
            luasnip.expand_or_jump()
          else
            fallback()
            end
        end, { "i", "s" }),

        ["<S-Tab>"] = cmp.mapping(function(fallback)
        if cmp.visible() then
          cmp.select_prev_item()
        elseif luasnip.jumpable(-1) then
          luasnip.jump(-1)
        else
          fallback()
        end
      end, { "i", "s" }),

        ["<CR>"] = cmp.mapping.confirm({ select = true }),
      }),
      sources = cmp.config.sources({
        { name = "nvim_lsp" },
        { name = "luasnip" }, -- Enabled LuaSnip source
      }),
    })
    end,
  },

  -- ======================================================================== --
  -- GIT INTEGRATION ADDITIONS
  -- ======================================================================== --

  -- Gitsigns: Real-time gutter status and inline git blame
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
    require("gitsigns").setup({
      current_line_blame = true, -- Shows line author inline automatically
    })
    -- Gitsigns Keymaps
    vim.keymap.set("n", "<leader>gp", ":Gitsigns preview_hunk<CR>", { desc = "Preview Git Hunk" })
    vim.keymap.set("n", "<leader>gb", ":Gitsigns toggle_current_line_blame<CR>", { desc = "Toggle Git Blame" })
    end
  },

  -- Neogit & Diffview: Complete interactive interface and vertical layout diffs
  {
    "NeogitOrg/neogit",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "sindrets/diffview.nvim"
    },
    config = function()
    require("neogit").setup({})
    -- Git UI Keymaps
    vim.keymap.set("n", "<leader>gg", ":Neogit<CR>", { desc = "Open Neogit Panel" })
    vim.keymap.set("n", "<leader>gd", "<cmd>DiffviewOpen<cr>", { desc = "Open Split Diffview" })
    vim.keymap.set("n", "<leader>gX", "<cmd>DiffviewClose<cr>", { desc = "Close Split Diffview" })
    end
  },

  }, {
    rocks = { enabled = false, hererocks = false },
  })

  -- ========================================================================== --
  -- 6. HIGHLIGHTS & COSMETICS
  -- ========================================================================== --
  vim.api.nvim_set_hl(0, "LineNr", { fg = "#787c99" })         -- Inactive/Static numbers
  vim.api.nvim_set_hl(0, "LineNrAbove", { fg = "#565f89" })    -- Numbers above cursor
  vim.api.nvim_set_hl(0, "LineNrBelow", { fg = "#565f89" })    -- Numbers below cursor
  vim.api.nvim_set_hl(0, "CursorLineNr", { fg = "#ff9e64", bold = true }) -- Current line number
