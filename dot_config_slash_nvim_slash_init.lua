-- =============================================================================
-- 0. LEADER (must be set BEFORE lazy.nvim and any <leader> keymaps)
-- =============================================================================
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Kill netrw so nvim-tree owns directory buffers outright
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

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
opt.clipboard = "unnamedplus" -- y/p use the system clipboard directly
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
  -- (vim-commentary removed: builtin gcc/gc has covered this since nvim 0.10)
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

  -- THE FILE TREE (no auto-open; toggle with <leader>e, see section 3)
  {
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      require("nvim-tree").setup()
    end,
  },

  -- THE FUZZY FINDER (needs: brew install fzf ripgrep)
  {
    "ibhagwan/fzf-lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      require("fzf-lua").setup({})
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
      require("nvim-treesitter").install({ "python", "cpp", "c", "lua", "rust" })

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
  -- Completion is deliberately absent: <C-n> buffer-word completion on demand,
  -- nothing pops unprompted. Navigation uses the 0.11 builtins:
  --   gd (definition) / grr (references) / grn (rename)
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

      vim.lsp.config("rust_analyzer", {
        cmd = { "rust-analyzer" },
        filetypes = { "rust" },
        root_markers = { "Cargo.toml" },
      })
      vim.lsp.enable("rust_analyzer")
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

-- Clipboard: handled globally by `opt.clipboard = "unnamedplus"` (section 1).
-- Plain y / p / Y / yy now talk to the system clipboard directly, so the old
-- <leader>y / <leader>p (briefly <leader>] / <leader>[) family is gone.

-- Terminal Navigation & Clear Hack
keymap.set("t", "<C-h>", [[<C-\><C-N><C-w>h]])
keymap.set("t", "<C-j>", [[<C-\><C-N><C-w>j]])
keymap.set("t", "<C-k>", [[<C-\><C-N><C-w>k]])
keymap.set("t", "<C-l>", [[<C-\><C-N><C-w>l]])
keymap.set("t", "<C-c>l", function()
  vim.api.nvim_chan_send(vim.bo.channel, "\027c\027[3J")
end, { desc = "Clear terminal scrollback" })

-- Navigation & Utilities
keymap.set("n", "<leader><Tab>", ":BufExplorer<CR>") -- was <C-s><C-b>
keymap.set("n", "<leader>e", function()
  require("nvim-tree.api").tree.toggle()
end, { desc = "Toggle file tree" })
keymap.set("n", "<leader>E", ":NvimTreeFindFile<CR>", { desc = "Reveal file in tree" })

-- Fuzzy finding (fzf-lua)
keymap.set("n", "<leader>ff", function() require("fzf-lua").files() end,     { desc = "Find files" })
keymap.set("n", "<leader>fg", function() require("fzf-lua").live_grep() end, { desc = "Live grep" })
keymap.set("n", "<leader>fr", function() require("fzf-lua").oldfiles() end,  { desc = "Recent files" })
keymap.set("n", "<leader>fs", function() require("fzf-lua").lsp_document_symbols() end, { desc = "Symbols" })
keymap.set("n", "<leader>fd", function() require("fzf-lua").diagnostics_workspace() end, { desc = "All diagnostics" })

-- References in a little cursor-anchored box (shadows builtin grr -> quickfix).
-- Single reference? jump1 skips the box and just goes.
keymap.set("n", "grr", function()
  require("fzf-lua").lsp_references({
    winopts = {
      relative = "cursor",   -- anchor to cursor, not editor
      row = 1, col = 0,      -- one line below, aligned left
      width = 0.5,
      height = 0.3,
      preview = { hidden = true }, -- no preview pane = stays a "little box"
    },
    jump1 = true,               -- exactly 1 reference? skip the box, just go
    includeDeclaration = false, -- don't list the definition as a "reference"
  })
end, { desc = "References (cursor popup)" })

-- Coding Flow
keymap.set("n", "<leader>p", ":Make<CR>", { desc = "Compile current file" }) -- was <C-s>p
keymap.set("n", "<leader>i", ":ClangFormat<CR>", { desc = "Format Code" })
-- ...except in rust buffers, where <leader>i formats via rust-analyzer (rustfmt)
vim.api.nvim_create_autocmd("FileType", {
  pattern = "rust",
  callback = function(args)
    keymap.set("n", "<leader>i", function()
      vim.lsp.buf.format({ bufnr = args.buf })
    end, { buffer = args.buf, desc = "Format Code (rustfmt)" })
  end,
})
keymap.set("n", "<leader>d", vim.diagnostic.open_float, { desc = "Line Diagnostics" })
-- Last <C-s> standing: no prefix siblings left, so it fires instantly.
keymap.set("n", "<C-s>", vim.lsp.buf.hover, { desc = "Hover: signature/docs" })

-- ---------------------------------------------------------------------------
-- THE RUNNER (<leader>r): run the current project, stream output into a
-- persistent NORMAL buffer (bottom console). Navigate it like any file.
-- Window persists until you close it; output clears between runs.
-- <leader>R kills a runaway process ([killed] appended).
-- ---------------------------------------------------------------------------
local runner = { win = nil, buf = nil, job = nil, killed = false }

local function project_run_cmd()
  local file = vim.api.nvim_buf_get_name(0)
  local ft = vim.bo.filetype
  if ft == "rust" then
    if file:match("/src/bin/[^/]+/main%.rs$") then
      return { vim.fn.expand("%:p:h") .. "/main" } -- competitive binary (build with <leader>p)
    end
    local root = vim.fs.root(0, "Cargo.toml")
    if root then
      return { "cargo", "run", "--manifest-path", root .. "/Cargo.toml" }
    end
    return { vim.fn.expand("%:p:r") }
  elseif ft == "cpp" or ft == "c" then
    return { "./a.out" }
  end
  return nil
end

keymap.set("n", "<leader>r", function()
  local cmd = project_run_cmd()
  if not cmd then
    vim.notify("no run recipe for this filetype", vim.log.levels.WARN)
    return
  end

  -- One run at a time: kill a still-running previous job.
  if runner.job then vim.fn.jobstop(runner.job) end
  runner.killed = false

  -- Buffer: create once, reuse forever (normal scratch buffer).
  if not (runner.buf and vim.api.nvim_buf_is_valid(runner.buf)) then
    runner.buf = vim.api.nvim_create_buf(false, true) -- unlisted scratch
    vim.bo[runner.buf].buftype = "nofile"
  end
  -- Self-cleaning: wipe contents at the start of each run.
  vim.api.nvim_buf_set_lines(runner.buf, 0, -1, false, { "$ " .. table.concat(cmd, " ") })

  -- Window: reuse if open, recreate if you closed it.
  local code_win = vim.api.nvim_get_current_win()
  if not (runner.win and vim.api.nvim_win_is_valid(runner.win)) then
    vim.cmd("botright 15split")
    runner.win = vim.api.nvim_get_current_win()
    vim.api.nvim_set_current_win(code_win)
  end
  vim.api.nvim_win_set_buf(runner.win, runner.buf)

  local function append(id, data)
    if id ~= runner.job or not data then return end -- ignore stale jobs
    -- jobstart delivers partial lines: first chunk continues the last line.
    local last = vim.api.nvim_buf_get_lines(runner.buf, -2, -1, false)[1] or ""
    data[1] = last .. data[1]
    vim.api.nvim_buf_set_lines(runner.buf, -2, -1, false, data)
    if vim.api.nvim_win_is_valid(runner.win) then
      vim.api.nvim_win_set_cursor(runner.win, { vim.api.nvim_buf_line_count(runner.buf), 0 })
    end
  end

  runner.job = vim.fn.jobstart(cmd, {
    on_stdout = append,
    on_stderr = append,
    on_exit = function(id, code)
      if id ~= runner.job then return end -- a newer run owns the buffer now
      local tail = runner.killed and "[killed]" or ("[exit " .. code .. "]")
      vim.api.nvim_buf_set_lines(runner.buf, -1, -1, false, { "", tail })
      runner.job = nil
    end,
  })
end, { desc = "Run current project in console" })

keymap.set("n", "<leader>R", function()
  if runner.job then
    runner.killed = true
    vim.fn.jobstop(runner.job) -- SIGTERM, then SIGKILL if ignored
  else
    vim.notify("nothing running", vim.log.levels.INFO)
  end
end, { desc = "Kill running project" })

-- emacs style commenting (remaps onto the builtin gcc/gc operators)
keymap.set("n", "<leader>;", "gcc", { remap = true, desc = "Comment line" })
keymap.set("v", "<leader>;", "gc", { remap = true, desc = "Comment selection" })

-- navigate neovim diagnostics (goto_next/goto_prev deprecated in 0.11)
keymap.set("n", "<C-g>n", function()
  vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "Next error" })
keymap.set("n", "<C-g>p", function()
  vim.diagnostic.jump({ count = -1, float = true })
end, { desc = "Prev error" })

-- =============================================================================
-- Compile Commands (per-filetype makeprg, so <leader>p does the right thing)
-- =============================================================================
-- Global default: C++ (matches old behavior for stray/other buffers too)
opt.makeprg = "clang++ -std=c++20 -fsanitize=address -DDEBUG -g -Wall -Werror %"

-- Rust: competitive files compile in-place with rustc; real projects use cargo.
vim.api.nvim_create_autocmd("FileType", {
  pattern = "rust",
  callback = function(args)
    local file = vim.api.nvim_buf_get_name(args.buf)
    local root = vim.fs.root(args.buf, "Cargo.toml")

    if file:match("/src/bin/[^/]+/main%.rs$") then
      -- Competitive file: binary lands next to the source (src/bin/0001/main).
      -- Build with <leader>p, run with <leader>r.
      vim.cmd.compiler("rustc") -- sets errorformat; makeprg overridden below
      vim.opt_local.makeprg = "rustc -g --edition 2021 % -o %:h/main"
    elseif root then
      -- Real Cargo project.
      vim.cmd.compiler("cargo")
      vim.opt_local.makeprg = "cargo build --manifest-path "
        .. vim.fn.shellescape(root .. "/Cargo.toml")
    else
      -- Lone .rs file.
      vim.opt_local.makeprg = "rustc -g % -o %:r"
    end
  end,
})

-- Keep rust-analyzer in sync: bump Cargo.toml's mtime when a competitive
-- file is saved, so RA discovers newly added bin targets.
-- (Verify this actually triggers RA's watcher; utime changes attrs, not content.)
vim.api.nvim_create_autocmd("BufWritePost", {
  pattern = "*/src/bin/*/main.rs",
  callback = function(args)
    local root = vim.fs.root(args.buf, "Cargo.toml")
    if root then
      vim.uv.fs_utime(root .. "/Cargo.toml")
    end
  end,
})

-- =============================================================================
-- 4. Diagnostics Visibility
-- =============================================================================

-- Fully visible. For interview practice, flip virtual_text/signs/underline
-- back to false to silence the editor.
vim.diagnostic.config({
  virtual_text = true,
  signs = true,
  underline = true,
  update_in_insert = false,
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "qf",
  callback = function()
    vim.cmd("wincmd L")
    vim.cmd("vertical resize 45")
  end,
})
