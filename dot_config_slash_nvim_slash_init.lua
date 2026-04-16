vim.opt.termguicolors = true

-- =============================================================================
-- 1. GLOBAL SETTINGS (The "Vim" feel)
-- =============================================================================
local opt = vim.opt

opt.belloff = "all"         -- No flashing
opt.ignorecase = true       -- Smart search
opt.smartcase = true
opt.expandtab = true        -- Spaces > Tabs
opt.tabstop = 2             -- Default Chromium/C++ width
opt.softtabstop = 2
opt.shiftwidth = 2
opt.exrc = true             -- Support for local folder configs
opt.secure = true
opt.scrollback = 100000     -- Big terminal buffer
opt.formatoptions:remove({ "c", "r", "o" }) -- Stop auto-commenting new lines
opt.number = true          -- Keep this true (shows the current line number)
opt.relativenumber = false -- Change this to false (stops the 1, 2, 3 counting away)
opt.signcolumn = "yes" -- Always show the gutter, so text never shifts
opt.colorcolumn = "80"

-- =============================================================================
-- 2. PLUGIN BOOTSTRAP (Lazy.nvim)
-- =============================================================================
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git", "--branch=stable", lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  -- THE CLASSICS
  "tpope/vim-commentary",
  "tpope/vim-dispatch",
  "jlanzarotta/bufexplorer",
  "rhysd/vim-clang-format",
  "kana/vim-operator-user",

  -- {
  --   "maxmx03/solarized.nvim",
  --   lazy = false,
  --   priority = 1000,
  --   config = function()
  --     require('solarized').setup({
  --       -- 'autumn' is the classic deep dark. 'spring' is the classic light.
  --       -- If 'autumn' is still washed out, try 'winter' (higher contrast).
  --       variant = 'autumn', 
  --       transparent = { enabled = false },
  --       styles = {
  --         comments = { italic = true },
  --         functions = { bold = true },
  --         variables = { italic = false },
  --       },
  --       on_highlights = function()
  --         return {
  --           -- Keeps the gutter from being a weird grey bar
  --           SignColumn = { bg = 'NONE' },
  --           -- Makes your C++20 Line Numbers actually readable
  --           LineNr = { fg = '#586e75' }, 
  --         }
  --       end,
  --     })
      
  --     vim.o.background = 'dark'
  --     require('solarized').set()
  --   end,
  -- },

  -- THE FILE TREE
  {
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function() 
      require("nvim-tree").setup() 
      require("nvim-tree.api").tree.open()
    end
  },

  -- THE HIGHLIGHTER (Treesitter)
  { 
    "nvim-treesitter/nvim-treesitter", 
    build = ":TSUpdate",
    config = function()
      -- Modern Treesitter API (main branch rewrite)
      require('nvim-treesitter').install({ "python", "cpp", "c", "lua" })
      
      -- Enable highlighting globally via Neovim's native start function
      vim.api.nvim_create_autocmd('FileType', {
        callback = function()
          pcall(vim.treesitter.start)
        end,
      })
    end
  },

  -- THE INTELLIGENCE (LSP)
  {
    "neovim/nvim-lspconfig",
    config = function()
      -- The modern, native Neovim 0.11+ setup
      
      -- Setup Python
      vim.lsp.config('pyright', {})
      vim.lsp.enable('pyright')
      
      -- Setup C++ (with C++20 support)
      vim.lsp.config('clangd', {
        init_options = {
          -- Applies C++20 standard when no compile_commands.json is present
          fallbackFlags = { "-std=c++20" },
        },
      })
      vim.lsp.enable('clangd')
    end
  },

  -- THE AI (Claude integration)
  {
    "olimorris/codecompanion.nvim",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
    config = true
  },
})

-- =============================================================================
-- 3. KEYMAPS (Muscle Memory)
-- =============================================================================
local keymap = vim.keymap

-- Clipboard (Yank/Paste to System)
keymap.set({'n', 'v'}, '<leader>y', '"+y')
keymap.set('n', '<leader>Y', '"+yg_')
keymap.set('n', '<leader>yy', '"+yy')
keymap.set({'n', 'v'}, '<leader>p', '"+p')

-- Terminal Navigation & Clear Hack
keymap.set('t', '<C-h>', [[<C-\><C-N><C-w>h]]) -- Jump Left
keymap.set('t', '<C-j>', [[<C-\><C-N><C-w>j]]) -- Jump Down
keymap.set('t', '<C-k>', [[<C-\><C-N><C-w>k]]) -- Jump Up
keymap.set('t', '<C-l>', [[<C-\><C-N><C-w>l]]) -- Jump Right
keymap.set('t', '<C-c>l', function()
  vim.api.nvim_chan_send(vim.bo.channel, "\027c\027[3J")
end, { desc = "Clear terminal scrollback" })

-- Navigation & Utilities
keymap.set('n', '<C-s><C-b>', ':BufExplorer<CR>')

-- Coding Flow
keymap.set('n', '<C-s>p', ':Make<CR>', { desc = "Compile current file" })
keymap.set('n', '<C-s>n', ':NvimTreeToggle<CR>', { desc = "Toggle Sidebar" })
keymap.set('n', '<C-s>i', ':ClangFormat<CR>', { desc = "Format Code" })
keymap.set('n', '<C-s>d', vim.diagnostic.open_float, { desc = "Line Diagnostics" })

-- C++ Compile Command
opt.makeprg = "clang++ -std=c++20 -fsanitize=address -DDEBUG -g -Wall -Werror %"
