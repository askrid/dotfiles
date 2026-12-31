return {
	"kawre/leetcode.nvim",
	dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim", "nvim-telescope/telescope.nvim" },
	lazy = vim.fn.argv(0, -1) ~= "leetcode.nvim", -- eager only for `nvim leetcode.nvim`
	cmd = "Leet",
	opts = {
		lang = "cpp",
		storage = { home = vim.fn.expand("~/repos/grind/solutions") },
		picker = { provider = "telescope" },
		plugins = { non_standalone = true }, -- allow :Leet in a running session
		injector = {
			cpp = {
				imports = function()
					return { '#include "../leetcode.h"' }
				end,
			},
		},
	},
}
