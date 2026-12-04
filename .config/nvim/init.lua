-- GLOBAL OPTIONS

vim.g.mapleader = " "
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.relativenumber = true
vim.opt.nu = true
vim.opt.numberwidth = 1
vim.opt.wrap = false
vim.opt.undofile = true
vim.opt.undolevels = 5000
vim.opt.scrolloff = 8
vim.opt.signcolumn = "number"
vim.opt.cursorline = true
vim.opt.updatetime = 300

-- KEYMAPS

vim.keymap.set('n', '<leader>s', ':w<CR>', { desc = "Save File" })
vim.keymap.set('n', '<leader>z', ':set wrap!<CR>', { desc = "Toggle Wrap" })
vim.keymap.set('n', "n", "nzzzv", { desc = "Center Next Search" })
vim.keymap.set('n', "N", "Nzzzv", { desc = "Center Prev Search" })
vim.keymap.set('n', "<leader>y", "\"+y", { desc = "Copy to System Clipboard" })
vim.keymap.set('v', "<leader>y", "\"+y", { desc = "Copy to System Clipboard" })
vim.keymap.set('n', "<leader>Y", "\"+Y", { desc = "Copy to System Clipboard" })
vim.keymap.set('n', '<leader>gg', ':G ', { desc = "Git prefix" })
vim.keymap.set('n', '<leader>ff', ":Telescope find_files<CR>", { desc = "Telescope: find files" })
vim.keymap.set('n', '<leader>fg', ":Telescope git_files<CR>", { desc = "Telescope: git files" })
vim.keymap.set('n', '<leader>fs', ":Telescope live_grep<CR>", { desc = "Telescope: live grep" })
vim.keymap.set('n', '<leader>fr', ":Telescope oldfiles<CR>", { desc = "Telescope: oldfiles" })
vim.keymap.set('n', '<leader>tt', ':Trouble<CR>', { desc = "Open Trouble" })
vim.keymap.set("n", "-", "<CMD>Oil<CR>", { desc = "Open parent directory" })

vim.api.nvim_create_user_command("ShowPR", function()
    local file = vim.fn.expand("%:p")
    local line = vim.fn.line(".")

    if file == "" then
        vim.notify("No file associated with current buffer", vim.log.levels.WARN)
        return
    end

    -- Run commands from the file's directory so git/gh find the right repo
    local file_dir = vim.fn.fnamemodify(file, ":h")

    -- 1. Get the commit hash for the current line
    local blame_cmd = string.format(
        "git -C %s blame -L %d,%d --porcelain %s",
        vim.fn.shellescape(file_dir),
        line,
        line,
        vim.fn.shellescape(file)
    )
    local blame_out = vim.fn.system(blame_cmd)
    local commit = blame_out:match("^(%x+)")

    if not commit or commit:match("^0+$") then
        vim.notify("Line is uncommitted or not tracked by git", vim.log.levels.WARN)
        return
    end

    vim.notify("Searching PR for commit " .. commit:sub(1, 7) .. "...", vim.log.levels.INFO)

    -- 2. Use GitHub CLI to find the merged PR for this commit (runs asynchronously)
    vim.fn.jobstart({
        "gh",
        "pr",
        "list",
        "--search",
        commit,
        "--state",
        "merged",
        "--json",
        "url",
        "--jq",
        ".[0].url",
    }, {
        cwd = file_dir,
        stdout_buffered = true,
        on_stdout = function(_, data)
            local url = table.concat(data, ""):gsub("%s+", "")
            if url ~= "" and url:match("^https?://") then
                -- 3. Open the URL in Zen Browser on macOS
                vim.fn.jobstart({ "open", "-a", "Brave Browser", url }, { detach = true })
            else
                vim.schedule(function()
                    vim.notify("No merged PR found for commit " .. commit:sub(1, 7), vim.log.levels.WARN)
                end)
            end
        end,
        on_stderr = function(_, data)
            local err = table.concat(data, "\n"):gsub("^%s+", ""):gsub("%s+$", "")
            if err ~= "" then
                vim.schedule(function()
                    vim.notify("gh error: " .. err, vim.log.levels.ERROR)
                end)
            end
        end,
    })
end, { desc = "Open the GitHub PR for the current line in Brave Browser" })

-- PLUGINS

vim.api.nvim_create_autocmd('PackChanged', {
    callback = function(ev)
        local cmds = {
            ['nvim-treesitter'] = 'TSUpdate',
            ['vim-go'] = 'GoUpdateBinaries',
        }
        if cmds[ev.data.spec.name] and (ev.data.kind == 'install' or ev.data.kind == 'update') then
            if not ev.data.active then vim.cmd.packadd(ev.data.spec.name) end
            vim.cmd(cmds[ev.data.spec.name])
        end
    end,
})

vim.pack.add({
    'https://github.com/brenoprata10/nvim-highlight-colors',
    'https://github.com/fatih/vim-go',
    'https://github.com/folke/trouble.nvim',
    'https://github.com/folke/which-key.nvim',
    'https://github.com/lewis6991/gitsigns.nvim',
    'https://github.com/mason-org/mason.nvim',
    'https://github.com/neovim/nvim-lspconfig',
    'https://github.com/nvim-lua/plenary.nvim',
    'https://github.com/nvim-telescope/telescope-ui-select.nvim',
    'https://github.com/nvim-treesitter/nvim-treesitter-context',
    'https://github.com/pwntester/octo.nvim',
    'https://github.com/saghen/blink.cmp',
    'https://github.com/saghen/blink.lib',
    'https://github.com/stevearc/oil.nvim.git',
    'https://github.com/tpope/vim-fugitive',
    'https://github.com/tpope/vim-surround',
    { src = 'https://github.com/catppuccin/nvim',                 name = "catppuccin" },
    { src = 'https://github.com/nvim-telescope/telescope.nvim',   version = "master" },
    { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = "main" },
})

require('mason').setup()
require("catppuccin").setup({ flavour = "auto", integrations = { mason = true, treesitter_context = true, lsp_trouble = true } })
require('nvim-highlight-colors').setup({ enable_tailwind = true })
vim.cmd.colorscheme "catppuccin"
require('oil').setup({ columns = { "icon", "mtime" } })
require('octo').setup({ file_panel = { icons = false } })
require('telescope').load_extension('ui-select')
require('trouble').setup()
require('blink.cmp').build():pwait()
require('blink.cmp').setup({
    keymap = { preset = "super-tab" },
    completion = { documentation = { auto_show = true } },
    signature = { enabled = true }
})

-- LSP

vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
        vim.keymap.set({ "n", "x" }, "<leader>p", function()
            local custom_formatter_cmds = {
                php = function()
                    if vim.fn.expand("%:p"):find("/services/travel/lavender/") then
                        -- Laravel - Pint
                        local config = os.getenv("HOME") ..
                            "/Developer/stack/services/travel/lavender/pint.json"
                        vim.cmd("!pint --config=" .. config .. " " .. vim.fn.expand("%:p"))
                    elseif vim.fn.expand("%:p"):find("/services/travel/") then
                        -- Travel - PHP-CS-Fixer
                        local config = os.getenv("HOME") ..
                            "/Developer/stack/utilities/php-cs-fixer/.php-cs-fixer.dist.php"
                        vim.cmd("!PHP_CS_FIXER_IGNORE_ENV=1 php-cs-fixer fix --config=" ..
                            config .. " " .. vim.fn.expand("%:p"))
                    end
                end,
            }

            if custom_formatter_cmds[vim.bo.filetype] then
                custom_formatter_cmds[vim.bo.filetype]()
            else
                vim.lsp.buf.format({ async = false, timeout_ms = 10000 })
            end
        end, { buffer = args.buf })
    end,
});

vim.api.nvim_create_autocmd("CursorHold", {
    callback = function()
        local opts = {
            focusable = false,
            close_events = { "BufLeave", "CursorMoved", "InsertEnter", "FocusLost" },
            border = "rounded",
            prefix = " ",
            scope = "cursor",
        }
        vim.diagnostic.open_float(nil, opts)
    end,
})


vim.lsp.config('emmet_ls', { filetypes = { "html", "css", "php", "blade", "typescriptreact" } })
vim.lsp.config('lua_ls',
    { settings = { Lua = { runtime = { version = 'LuaJIT' }, workspace = { library = { vim.env.VIMRUNTIME }, checkThirdParty = false, }, telemetry = { enable = false } } } })
vim.lsp.config('phpactor',
    { filetypes = { "php", "blade" }, init_options = { ["language_server_worse_reflection.inlay_hints.enable"] = true, ["language_server_worse_reflection.inlay_hints.types"] = true, ["language_server_configuration.auto_config"] = false, ["code_transform.import_globals"] = true, ["language_server_phpstan.enabled"] = true, ["language_server_phpstan.bin"] = os.getenv("HOME") .. "/.composer/vendor/bin/phpstan", } })
vim.lsp.enable({ "bashls", "clangd", "cssls", "dockerls", "emmet_ls", "eslint", "gopls",
    "gdscript", "gdshader_lsp", "html", "jsonls", "lua_ls", "marksman", "phpactor",
    "tailwindcss", "ts_ls", "yamlls" })


-- TREESITTER

vim.api.nvim_create_autocmd("FileType", {
    callback = function(args)
        local ok = pcall(vim.treesitter.start, args.buf)
        if ok then
            vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
    end,
})
