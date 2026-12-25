-- markview.nvim: packadd + setup on the first Markdown buffer only.
if vim.g.user_markview_setup then
	return
end
vim.g.user_markview_setup = true

vim.cmd.packadd("markview.nvim")
require("markview").setup()
