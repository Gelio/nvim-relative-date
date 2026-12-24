---Runs all test files, or only the one from the `TEST_FILE` environment variable.
---Exits with a non-zero code when a test fails.

local test_file = vim.env.TEST_FILE or ""
local files = test_file ~= "" and { test_file } or vim.fn.glob("test/**/*_spec.lua", true, true)

local ok, message = pcall(require("mini.test").run, {
	collect = {
		emulate_busted = true,
		find_files = function()
			return files
		end,
	},
})

-- For example, a test file does not exist or has a syntax error.
-- Without exiting explicitly, headless Neovim would hang.
if not ok then
	vim.api.nvim_err_writeln(message)
	vim.cmd("1cquit")
end
