-- vim.pack declarations and plugin setups (see :help vim.pack)
local gh = function(repo)
	return "https://github.com/" .. repo
end

local specs = {
	-- Syntax / treesitter (main-branch API; v0.10.0 is the legacy architecture)
	{ src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },

	-- LSP (external tools are managed by global mise; attached server names
	-- are shown in lua/statusline.lua)
	{ src = gh("neovim/nvim-lspconfig"), version = vim.version.range("2") },

	-- Picker & completion (fzf-lua uses system fzf/rg; blink.cmp uses vim.snippet)
	{ src = gh("saghen/blink.cmp"), version = vim.version.range("1.10") },

	-- Formatting & linting
	{ src = gh("stevearc/conform.nvim"), version = vim.version.range("9") },
	{ src = gh("mfussenegger/nvim-lint"), version = "master" },

	-- Git (gitsigns + fzf-lua git providers)
	{ src = gh("lewis6991/gitsigns.nvim"), version = vim.version.range("2") },

	-- UI, themes & icons
	{ src = gh("catppuccin/nvim"), name = "catppuccin", version = vim.version.range("2") },
	{ src = gh("folke/tokyonight.nvim"), version = vim.version.range("4") },
	{ src = gh("gruvbox-community/gruvbox"), version = vim.version.range("3.6") },
	{ src = gh("bluz71/vim-moonfly-colors"), version = "master" },
	{ src = gh("nvim-tree/nvim-web-devicons"), version = "master" },
}

-- Deferred specs: installed and registered, but kept off 'runtimepath' until
-- first use (no-op `load`); loaded later via `:packadd` (see fzf-lua/markview
-- loaders below). A second vim.pack.add() would be a no-op for these.
local deferred_specs = {
	{ src = gh("ibhagwan/fzf-lua"), version = "main" },
	{ src = gh("OXY2DEV/markview.nvim"), version = vim.version.range("29") },
}

vim.pack.add(specs)
vim.pack.add(deferred_specs, { load = function() end })

--------------------------------------------------------------------------------
-- Plugin setups (run eagerly at startup unless noted; no config/opts hooks)
--------------------------------------------------------------------------------

-- nvim-treesitter -------------------------------------------------------------
require("nvim-treesitter").setup()

vim.api.nvim_create_augroup("UserTreesitter", { clear = true })
vim.api.nvim_create_autocmd("FileType", {
	group = "UserTreesitter",
	callback = function()
		if pcall(vim.treesitter.start) then
			vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})

-- catppuccin + colorscheme ----------------------------------------------------
require("catppuccin").setup({
	flavour = "mocha",
	color_overrides = {
		mocha = { crust = "#313245" },
	},
	custom_highlights = function(colors)
		return {
			Normal = { bg = "#000000" },
			NormalNC = { bg = colors.base },
		}
	end,
	integrations = {
		native_lsp = {
			enabled = true,
			virtual_text = {
				errors = { "italic" },
				hints = { "italic" },
				warnings = { "italic" },
				information = { "italic" },
				ok = { "italic" },
			},
			underlines = {
				errors = { "undercurl" },
				hints = { "undercurl" },
				warnings = { "undercurl" },
				information = { "undercurl" },
				ok = { "undercurl" },
			},
			inlay_hints = {
				background = true,
			},
		},
	},
})

vim.cmd.colorscheme("catppuccin-mocha")

-- nvim-web-devicons (kept for fzf-lua file icons) -----------------------------
require("nvim-web-devicons").setup()

-- blink.cmp (LSP + path + buffer; built-in vim.snippet for LSP snippets) -----
require("blink.cmp").setup({
	keymap = {
		preset = "default",
		["<CR>"] = { "select_and_accept", "fallback" },
		["<C-d>"] = { "scroll_documentation_up", "fallback" },
	},
	sources = {
		default = { "lsp", "path", "buffer" },
	},
	completion = {
		menu = { border = "rounded" },
		documentation = { window = { border = "rounded" } },
	},
})

-- fzf-lua (deferred: packadd + setup on first picker/LSP jump) --------------
-- Global so lua/lsp.lua's LspAttach maps can reuse the same loader.
local fzf_loaded = false
_G.load_fzf_lua = function()
	if not fzf_loaded then
		fzf_loaded = true
		vim.cmd.packadd("fzf-lua")
		require("fzf-lua").setup({ grep = { hidden = true } })
	end
	return require("fzf-lua")
end
local fzf_picker = function(provider, opts)
	return function()
		_G.load_fzf_lua()[provider](opts)
	end
end

vim.keymap.set("n", "<leader>fo", fzf_picker("oldfiles"), { desc = "[O] Find recently opened files" })
vim.keymap.set(
	"n",
	"<leader>\\",
	fzf_picker("buffers", {
		previewer = false,
		winopts = { height = 0.4, width = 0.6, row = 0.35 },
	}),
	{ desc = "[\\] Find existing buffers" }
)
vim.keymap.set("n", "<leader>/", fzf_picker("blines"), { desc = "[/] Fuzzily search in current buffer" })

vim.keymap.set("n", "<leader>ff", fzf_picker("files", { hidden = true }), { desc = "[F]ind [F]iles" })
-- rg_glob = true by default: append ` -- --iglob <glob>` to filter results
vim.keymap.set("n", "<leader>fg", fzf_picker("live_grep"), { desc = "[F]ind by [G]rep" })
vim.keymap.set("n", "<leader>fw", fzf_picker("grep_cword"), { desc = "[F]ind current [W]ord" })
vim.keymap.set("n", "<leader>fW", function()
	local paths = {}
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_loaded(buf) then
			local name = vim.api.nvim_buf_get_name(buf)
			if name ~= "" then
				paths[#paths + 1] = name
			end
		end
	end
	_G.load_fzf_lua().grep({ search = vim.fn.expand("<cword>"), search_paths = paths })
end, { desc = "[F]ind current [W]ord in opened files" })
vim.keymap.set("n", "<leader>fh", fzf_picker("helptags"), { desc = "[F]ind [H]elp" })
vim.keymap.set("n", "<leader>fD", fzf_picker("diagnostics_workspace"), { desc = "[F]ind [D]iagnostics in workspace" })
vim.keymap.set(
	"n",
	"<leader>fd",
	fzf_picker("diagnostics_document"),
	{ desc = "[F]ind [D]iagnostics in current buffer" }
)
vim.keymap.set("n", "<leader>fk", fzf_picker("keymaps"), { desc = "[F]ind [K]eymaps" })
vim.keymap.set("n", "<leader>fq", fzf_picker("quickfix"), { desc = "[F]ind [Q]uickfix" })
vim.keymap.set("n", "<leader>fc", fzf_picker("commands"), { desc = "[F]ind [C]ommands" })
vim.keymap.set("n", "<leader>fa", fzf_picker("builtin"), { desc = "[F]ind [A]ll" })
vim.keymap.set(
	"n",
	"<leader>fr",
	fzf_picker("oldfiles", { cwd_only = true }),
	{ desc = "[F]ind [R]ecent Files in CWD" }
)

-- Git pickers (fzf-lua; gitsigns hunk keymaps live below)
vim.keymap.set("n", "<leader>gs", fzf_picker("git_status"), { desc = "[G]it [S]tatus" })
vim.keymap.set("n", "<leader>gD", fzf_picker("git_diff"), { desc = "[G]it [D]iff" })
vim.keymap.set("n", "<leader>gf", fzf_picker("git_files"), { desc = "[G]it [F]iles" })
vim.keymap.set("n", "<leader>gc", fzf_picker("git_commits"), { desc = "[G]it [C]ommits" })
vim.keymap.set("n", "<leader>gC", fzf_picker("git_bcommits"), { desc = "[G]it [C]ommits (current buffer)" })
vim.keymap.set("n", "<leader>gB", fzf_picker("git_blame"), { desc = "[G]it [B]lame (file)" })
vim.keymap.set("n", "<leader>gb", fzf_picker("git_branches"), { desc = "[G]it [B]ranches" })
vim.keymap.set("n", "<leader>gz", fzf_picker("git_stash"), { desc = "[G]it [S]tash" })
vim.keymap.set("n", "<leader>gw", fzf_picker("git_worktrees"), { desc = "[G]it [W]orktrees" })

-- conform.nvim ----------------------------------------------------------------
local conform = require("conform")

conform.setup({
	formatters_by_ft = {
		lua = { "stylua" },
		javascript = { "prettierd" },
		typescript = { "prettierd" },
		json = { "prettierd" },
		vue = { "prettierd" },
	},
})

vim.keymap.set("", "<leader>gq", function()
	require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format buffer", noremap = true, silent = true })

vim.api.nvim_create_user_command("Format", function(args)
	local range = nil
	if args.count ~= -1 then
		local end_line = vim.api.nvim_buf_get_lines(0, args.line2 - 1, args.line2, true)[1]
		range = {
			start = { args.line1, 0 },
			["end"] = { args.line2, end_line:len() },
		}
	end
	require("conform").format({ async = true, lsp_format = "fallback", range = range })
end, { range = true })

-- nvim-lint -------------------------------------------------------------------
local lint = require("lint")
lint.linters_by_ft = {
	javascript = { "eslint_d" },
	typescript = { "eslint_d" },
	vue = { "eslint_d" },
}

vim.api.nvim_create_user_command("Lint", function(_)
	if vim.opt_local.modifiable:get() then
		lint.try_lint()
	end
end, { desc = "Run linter" })

local try_lint = function()
	if vim.opt_local.modifiable:get() then
		lint.try_lint()
	end
end
vim.api.nvim_create_augroup("UserLint", { clear = true })
vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
	group = "UserLint",
	callback = try_lint,
})

-- gitsigns.nvim -------------------------------------------------------------
local nmap = require("utils").nmap

require("gitsigns").setup({
	signs = {
		add = { text = "▋" },
		change = { text = "▋" },
		delete = { text = "▋" },
		topdelete = { text = "▔" },
		changedelete = { text = "▎" },
		untracked = { text = "▋" },
	},
	on_attach = function(bufnr)
		nmap("[c", ":Gitsigns prev_hunk<CR>", { buf = bufnr })
		nmap("]c", ":Gitsigns next_hunk<CR>", { buf = bufnr })
		nmap("<leader>gp", ":Gitsigns preview_hunk<CR>", { buf = bufnr })
		nmap("<leader>gr", ":Gitsigns reset_hunk<CR>", { buf = bufnr })
		nmap("<leader>gbl", ":Gitsigns blame_line<CR>", { buf = bufnr })
	end,
})

-- markview.nvim: packadd + setup deferred to ftplugin/markdown.lua
