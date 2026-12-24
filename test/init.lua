-- Inspired by https://github.com/folke/lazy.nvim/blob/main/tests/init.lua

local M = {}

function M.root(root)
	local f = debug.getinfo(1, "S").source:sub(2)
	return vim.fn.fnamemodify(f, ":p:h:h") .. "/" .. (root or "")
end

---Runs a git command, aborting the test run when it fails.
---Continuing without the dependencies would make headless Neovim hang.
---@param args string[]
local function git(args)
	local output = vim.fn.system(vim.list_extend({ "git" }, args))
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_err_writeln(string.format("git %s failed:\n%s", table.concat(args, " "), output))
		os.exit(1)
	end
	return output
end

---@param plugin string
---@param commit string Full SHA of the commit to use
function M.load(plugin, commit)
	local name = plugin:match("[^/]*/(.*)")
	local package_dir = M.root(".tests/site/pack/deps/start/") .. name

	if not vim.uv.fs_stat(package_dir .. "/.git") then
		vim.fn.mkdir(package_dir, "p")
		git({ "init", "--quiet", package_dir })
	end

	local current_commit = vim.trim(vim.fn.system({ "git", "-C", package_dir, "rev-parse", "HEAD" }))
	if current_commit ~= commit then
		print(string.format("Installing %s@%s\n", plugin, commit))
		git({ "-C", package_dir, "fetch", "--quiet", "--depth=1", "https://github.com/" .. plugin .. ".git", commit })
		git({ "-C", package_dir, "checkout", "--quiet", "--detach", commit })
	end
end

function M.setup()
	-- Test files run in parallel, and their processes would compete for the same
	-- swap files of unnamed buffers (E303)
	vim.opt.swapfile = false
	vim.cmd([[set runtimepath=$VIMRUNTIME]])
	-- Neovim's bundled tree-sitter parsers, used by the default markdown ftplugin
	vim.opt.runtimepath:append(vim.fn.fnamemodify(vim.env.VIMRUNTIME, ":h:h:h") .. "/lib/nvim")
	vim.opt.runtimepath:append(M.root())
	vim.opt.packpath = { M.root(".tests/site"), vim.env.VIMRUNTIME }
	-- NOTE: plenary.nvim is no longer maintained, so there are no updates to follow
	M.load("nvim-lua/plenary.nvim", "74b06c6c75e4eeb3108ec01852001636d85a932b")
	vim.env.XDG_CONFIG_HOME = M.root(".tests/config")
	vim.env.XDG_DATA_HOME = M.root(".tests/data")
	vim.env.XDG_STATE_HOME = M.root(".tests/state")
	vim.env.XDG_CACHE_HOME = M.root(".tests/cache")
end

M.setup()
