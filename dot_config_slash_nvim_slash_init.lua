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
opt.number = true
opt.relativenumber = false
opt.signcolumn = "yes"      -- Always show the gutter, so text never shifts
opt.colorcolumn = "80"

-- =============================================================================
-- 2. PLUGIN BOOTSTRAP (Lazy.nvim)
-- =============================================================================
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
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

  -- ---------------------------------------------------------------------------
  -- THE THEME (Catppuccin)
  -- ---------------------------------------------------------------------------
  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = false,
    priority = 1000, -- must load before anything that sets highlights
    config = function()
      require("catppuccin").setup({
        flavour = "mocha", -- latte | frappe | macchiato | mocha
        background = { light = "latte", dark = "mocha" },
        term_colors = true,

        styles = {
          comments = { "italic" },
          conditionals = {},
          keywords = { "bold" },
          types = {},
          functions = { "bold" },
        },

        -- v2.0.0 moved LSP diagnostic styling here, out of integrations.native_lsp
        lsp_styles = {
          virtual_text = {
            hints = { "italic" },
            information = { "italic" },
          },
          underlines = {
            errors = { "underline" },
            warnings = { "underline" },
          },
          inlay_hints = { background = false },
        },

        -- NOTE: treesitter, semantic_tokens, native_lsp and markdown are always
        -- on as of v2.0.0 and must NOT be listed here.
        integrations = {
          nvimtree = true,
        },

        -- ---------------------------------------------------------------------
        -- C++20 highlight overrides.
        -- Treesitter supplies the @keyword.* / @type.* captures.
        -- clangd supplies the @lsp.* ones (templates, concepts, deduced auto).
        -- Run :Inspect on anything that looks wrong to find its group name.
        -- ---------------------------------------------------------------------
        custom_highlights = function(C)
          return {
            -- constexpr / consteval / constinit / const / static / mutable
            ["@keyword.modifier.cpp"] = { fg = C.peach, style = { "bold" } },
            -- template / requires / concept / typename
            ["@keyword.type.cpp"] = { fg = C.mauve, style = { "bold" } },

            -- clangd: template parameters (T, Alloc, ...)
            ["@lsp.type.typeParameter.cpp"] = { fg = C.yellow, style = { "italic" } },
            -- clangd: C++20 concepts, a clangd-specific token kind
            ["@lsp.type.concept.cpp"] = { fg = C.mauve, style = { "bold" } },
            ["@lsp.type.class.cpp"] = { fg = C.blue },
            ["@lsp.type.namespace.cpp"] = { fg = C.lavender, style = { "italic" } },

            -- clangd modifiers
            ["@lsp.mod.deduced.cpp"] = { fg = C.sky, style = { "italic" } },     -- auto
            ["@lsp.mod.dependentName.cpp"] = { style = { "italic" } },           -- resolved at instantiation
            ["@lsp.typemod.function.defaultLibrary.cpp"] = { fg = C.teal },      -- std::
            ["@lsp.typemod.class.defaultLibrary.cpp"] = { fg = C.teal },

            -- Make the 80-col ruler visible but not shouty
            ColorColumn = { bg = C.surface0 },
            LineNr = { fg = C.overlay0 },
          }
        end,
      })

      vim.cmd.colorscheme("catppuccin-nvim") -- renamed in v2.0.0; NOT "catppuccin"
    end,
  },

  -- THE FILE TREE
  {
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      require("nvim-tree").setup()
      require("nvim-tree.api").tree.open()
    end,
  },

  -- ---------------------------------------------------------------------------
  -- THE HIGHLIGHTER (Treesitter, main branch)
  -- ---------------------------------------------------------------------------
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main", -- explicit: master is frozen and breaks on 0.12
    build = ":TSUpdate",
    lazy = false,
    config = function()
      require("nvim-treesitter").install({ "python", "cpp", "c", "lua" })

      -- main branch removed `highlight = { enable = true }`; start it yourself
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          local lang = vim.treesitter.language.get_lang(vim.bo[args.buf].filetype)
          if lang and vim.treesitter.language.add(lang) then
            vim.treesitter.start(args.buf, lang)
          end
        end,
      })
    end,
  },

  -- THE INTELLIGENCE (LSP)
  {
    "neovim/nvim-lspconfig",
    config = function()
      vim.lsp.config("pyright", {})
      vim.lsp.enable("pyright")

      vim.lsp.config("clangd", {
        cmd = { "clangd", "--background-index", "--clang-tidy", "--header-insertion=never" },
        init_options = {
          -- Used when no compile_commands.json / compile_flags.txt is present.
          -- Without a C++20 standard clangd emits no semantic tokens at all.
          fallbackFlags = { "-std=c++20" },
        },
      })
      vim.lsp.enable("clangd")
    end,
  },

  -- THE AI (Claude integration)
  {
    "olimorris/codecompanion.nvim",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
    config = true,
  },
})

-- =============================================================================
-- 3. KEYMAPS (Muscle Memory)
-- =============================================================================
local keymap = vim.keymap

-- Clipboard (Yank/Paste to System)
keymap.set({ "n", "v" }, "<leader>y", '"+y')
keymap.set("n", "<leader>Y", '"+yg_')
keymap.set("n", "<leader>yy", '"+yy')
keymap.set({ "n", "v" }, "<leader>p", '"+p')

-- Terminal Navigation & Clear Hack
keymap.set("t", "<C-h>", [[<C-\><C-N><C-w>h]])
keymap.set("t", "<C-j>", [[<C-\><C-N><C-w>j]])
keymap.set("t", "<C-k>", [[<C-\><C-N><C-w>k]])
keymap.set("t", "<C-l>", [[<C-\><C-N><C-w>l]])
keymap.set("t", "<C-c>l", function()
  vim.api.nvim_chan_send(vim.bo.channel, "\027c\027[3J")
end, { desc = "Clear terminal scrollback" })

-- Navigation & Utilities
keymap.set("n", "<C-s><C-b>", ":BufExplorer<CR>")

-- Coding Flow
keymap.set("n", "<C-s>p", ":Make<CR>", { desc = "Compile current file" })
keymap.set("n", "<C-s>n", ":NvimTreeToggle<CR>", { desc = "Toggle Sidebar" })
keymap.set("n", "<C-s>i", ":ClangFormat<CR>", { desc = "Format Code" })
keymap.set("n", "<C-s>d", vim.diagnostic.open_float, { desc = "Line Diagnostics" })

-- emacs style commenting
keymap.set("n", "<C-s>;", "gcc", { remap = true, desc = "Comment line" })
keymap.set("v", "<C-s>;", "gc", { remap = true, desc = "Comment selection" })

-- navigate neovim diagnostics (goto_next/goto_prev deprecated in 0.11)
keymap.set("n", "<C-g>n", function()
  vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "Next error" })
keymap.set("n", "<C-g>p", function()
  vim.diagnostic.jump({ count = -1, float = true })
end, { desc = "Prev error" })

-- Handy while tuning colors: show highlight groups under the cursor
keymap.set("n", "<C-s>h", ":Inspect<CR>", { desc = "Inspect highlight groups" })

-- C++ Compile Command
opt.makeprg = "clang++ -std=c++20 -fsanitize=address -DDEBUG -g -Wall -Werror %"

-- =============================================================================
-- 4. Diagnostics Visibility
-- =============================================================================

-- disabled for interview practice; turn back on for more serious work
vim.diagnostic.config({
  virtual_text = false,
  signs = false,
  underline = false,
  update_in_insert = false,
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "qf",
  callback = function()
    vim.cmd("wincmd L")
    vim.cmd("vertical resize 45")
  end,
})
