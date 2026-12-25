local bar_bg
local icon_hl_cached
local setup_statusline_hl = function()
	local hl = function(group)
		return vim.api.nvim_get_hl(0, { name = group })
	end
	local bg = hl("CursorLine").bg or hl("StatusLine").bg
	bar_bg = bg
	icon_hl_cached = nil
	local fg = hl("Normal").fg or "#cdd6f5"
	local on_mode = hl("Normal").bg or "#000000"
	local define = function(name, opts)
		vim.api.nvim_set_hl(0, name, vim.tbl_extend("force", { bg = bg }, opts))
	end

	define("SlText", { fg = fg })
	define("SlDim", { fg = hl("Comment").fg or fg })
	define("SlBranch", { fg = hl("Identifier").fg or fg })
	define("SlError", { fg = hl("Error").fg or fg })
	define("SlWarn", { fg = hl("WarningMsg").fg or fg })

	define("SlModeNormal", { fg = on_mode, bg = hl("Function").fg or fg, bold = true })
	define("SlModeInsert", { fg = on_mode, bg = hl("String").fg or fg, bold = true })
	define("SlModeVisual", { fg = on_mode, bg = hl("Type").fg or fg, bold = true })
	define("SlModeOther", { fg = on_mode, bg = hl("Error").fg or fg, bold = true })
end

setup_statusline_hl()
vim.api.nvim_create_augroup("UserStatusline", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", {
	group = "UserStatusline",
	callback = setup_statusline_hl,
})

vim.api.nvim_create_autocmd("User", {
	group = "UserStatusline",
	pattern = "GitSignsUpdate",
	callback = function()
		vim.cmd.redrawstatus()
	end,
})

-- Refresh the LSP server segment when servers attach/detach.
vim.api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
	group = "UserStatusline",
	callback = function()
		vim.cmd.redrawstatus()
	end,
})

function _G.Statusline()
	local mode = vim.fn.mode(1)
	local label = ({
		n = "NORMAL",
		i = "INSERT",
		v = "VISUAL",
		V = "V-LINE",
		["\22"] = "V-BLOCK",
		c = "COMMAND",
		r = "REPLACE",
		R = "REPLACE",
		t = "TERMINAL",
		s = "SELECT",
	})[mode] or mode:upper()
	local mode_hl = mode:match("^i")
			and "SlModeInsert"
			or (mode:match("^[vVsS]") and "SlModeVisual"
				or (mode:match("^[cRr!t]") and "SlModeOther" or "SlModeNormal"))

	local parts = {}
	local add = function(group, text)
		parts[#parts + 1] = "%#" .. group .. "#" .. text .. "%*"
	end

	add(mode_hl, " " .. label .. " ")

	local head = vim.b.gitsigns_head
	if head then
		local git = "  " .. head
		local diff = vim.b.gitsigns_status_dict
		if diff then
			if diff.added and diff.added > 0 then git = git .. " +" .. diff.added end
			if diff.changed and diff.changed > 0 then git = git .. " ~" .. diff.changed end
			if diff.removed and diff.removed > 0 then git = git .. " -" .. diff.removed end
		end
		add("SlBranch", git .. " ")
	end

	local diags = vim.diagnostic.get(0)
	local errors, warns = 0, 0
	for _, d in ipairs(diags) do
		if d.severity == vim.diagnostic.severity.ERROR then errors = errors + 1 end
		if d.severity == vim.diagnostic.severity.WARN then warns = warns + 1 end
	end
	local signs = vim.diagnostic.config().signs.text
	if errors > 0 then add("SlError", " " .. signs[vim.diagnostic.severity.ERROR] .. errors) end
	if warns > 0 then add("SlWarn", " " .. signs[vim.diagnostic.severity.WARN] .. warns) end

	-- %< : on overflow Neovim truncates here, sacrificing the filename
	-- instead of the right side.
	add("SlText", "%< %f%m%r ")
	add("SlDim", "%=")

	-- LSP servers attached to this buffer (right side, before the icon).
	local clients = vim.lsp.get_clients({ bufnr = 0 })
	if #clients > 0 then
		local names = {}
		for _, client in ipairs(clients) do
			names[#names + 1] = client.name
		end
		add("SlDim", " [" .. table.concat(names, ", ") .. "] ")
	end

	local icon, icon_hl = require("nvim-web-devicons").get_icon_by_filetype(
		vim.bo.filetype,
		{ default = true }
	)
	if icon and icon_hl then
		if icon_hl ~= icon_hl_cached then
			local icon_fg = vim.api.nvim_get_hl(0, { name = icon_hl }).fg or "#cdd6f5"
			vim.api.nvim_set_hl(0, "SlIcon", { fg = icon_fg, bg = bar_bg })
			icon_hl_cached = icon_hl
		end
		parts[#parts + 1] = "%#SlIcon#" .. icon .. "%*"
	end
	local ft = vim.bo.filetype ~= "" and vim.bo.filetype or "text"
	add("SlDim", " " .. ft .. " ")
	add("SlText", "%l:%c ")
	return table.concat(parts)
end

vim.opt.statusline = "%!v:lua.Statusline()"
