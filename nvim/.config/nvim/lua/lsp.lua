-- LSP keymaps and server configuration
-- This function gets run when an LSP connects to a particular buffer.
vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
	callback = function(args)
		local bufnr = args.buf

		local lsp_nmap = function(keys, func, desc)
			if desc then
				desc = "LSP: " .. desc
			end

			vim.keymap.set("n", keys, func, { buf = bufnr, desc = desc })
		end

		lsp_nmap("<leader>rn", vim.lsp.buf.rename, "[R]e[n]ame")
		lsp_nmap("<leader>ca", vim.lsp.buf.code_action, "[C]ode [A]ction")
		lsp_nmap("<C-.>", vim.lsp.buf.code_action, "[C]ode [A]ction")

		local fzf_lsp = function(provider)
			return function()
				_G.load_fzf_lua()[provider]()
			end
		end

		lsp_nmap("gd", fzf_lsp("lsp_definitions"), "[G]oto [D]efinition")
		lsp_nmap("gr", fzf_lsp("lsp_references"), "[G]oto [R]eferences")
		lsp_nmap("gI", fzf_lsp("lsp_implementations"), "[G]oto [I]mplementation")
		lsp_nmap("gD", fzf_lsp("lsp_typedefs"), "Type [D]efinition")
		lsp_nmap("<leader>ds", fzf_lsp("lsp_document_symbols"), "[D]ocument [S]ymbols")
		lsp_nmap("<leader>ws", fzf_lsp("lsp_workspace_symbols"), "[W]orkspace [S]ymbols")

		lsp_nmap("K", function()
			vim.lsp.buf.hover({ max_width = 80 }) -- border from 'winborder'
		end, "Hover Documentation")

		lsp_nmap("<leader>gd", vim.lsp.buf.declaration, "[G]oto [D]eclaration")
		lsp_nmap("<leader>wa", vim.lsp.buf.add_workspace_folder, "[W]orkspace [A]dd Folder")
		lsp_nmap("<leader>wr", vim.lsp.buf.remove_workspace_folder, "[W]orkspace [R]emove Folder")
		lsp_nmap("<leader>wl", function()
			print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
		end, "[W]orkspace [L]ist Folders")
	end,
})

-- Enable the following language servers (binaries come from global mise)
-- @vue/typescript-plugin is an explicit mise tool so ts_ls can load it.
local mise_data = vim.env.XDG_DATA_HOME or (vim.env.HOME .. "/.local/share")
local vue_typescript_plugin_path = vim.fn.glob(
	mise_data .. "/mise/installs/npm-vue-typescript-plugin/**/node_modules/@vue/typescript-plugin",
	"",
	true,
	1
)[1] or ""
local servers = {
	ts_ls = {
		init_options = {
			plugins = {
				{
					name = "@vue/typescript-plugin",
					location = vue_typescript_plugin_path,
					languages = { "vue" },
					configNamespace = "typescript",
				},
			},
		},
		filetypes = { "typescript", "javascript", "javascriptreact", "typescriptreact", "vue" },
	},
	html = {
		settings = {
			html = {
				wrapAttributes = "aligned-multiple",
			},
		},
	},
	cssls = {},
	vue_ls = {},
	lua_ls = {
		settings = {
			Lua = {
				-- Neovim ships `vim.*` type stubs under $VIMRUNTIME/lua/vim/_meta;
				-- add every vim.pack plugin's lua/ dir for third-party module types
				-- (replaces lazydev.nvim).
				workspace = {
					checkThirdParty = false,
					library = vim.list_extend(
						{ vim.env.VIMRUNTIME },
						vim.fn.glob(vim.fn.stdpath("data") .. "/site/pack/core/opt/*/lua", false, true)
					),
				},
				telemetry = { enable = false },
			},
		},
	},
	tailwindcss = {
		settings = {
			tailwindCSS = {
				experimental = {
					classRegex = {
						"class:\\s*`([\\s\\S]*?)`",
						"class:\\s*\\{\\s*([^}]*\\s*:\\s*true,?\\s*)+\\}",
						-- class strings assigned to variables (e.g. `const classes = \`...\``)
						"\\b(?:className|classes|classNames)\\s*=\\s*`([\\s\\S]*?)`",
						"\\b(?:className|classes|classNames)\\s*=\\s*\"([^\"]*)\"",
						"\\b(?:className|classes|classNames)\\s*=\\s*'([^']*)'",
						-- cn()/clsx()/cva() template literals outside a className attribute
						"\\b(?:cn|clsx|cva)\\s*\\(\\s*`([\\s\\S]*?)`",
					},
				},
			},
		},
	},
}

-- blink.cmp supports additional completion capabilities, so broadcast that to servers
local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities = require("blink.cmp").get_lsp_capabilities(capabilities)

vim.lsp.config("*", { capabilities = capabilities })
for server_name, server_config in pairs(servers) do
	vim.lsp.config(server_name, server_config)
end

vim.lsp.enable(vim.tbl_keys(servers))
