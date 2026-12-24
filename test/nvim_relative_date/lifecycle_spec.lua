local expect = require("mini.test").expect
local clock = require("test.clock")
local extmarks_utils = require("test.nvim_relative_date.relative_date_extmarks_utils")
local nvim_relative_date = require("nvim_relative_date")
local relative_date_buffer = require("nvim_relative_date.buffer")

---@param bufnr integer
---@return integer
local function count_autocmds(bufnr)
	return #vim.api.nvim_get_autocmds({ group = "nvim_relative_date", buffer = bufnr })
end

---@param bufnr integer
---@return integer
local function count_labels(bufnr)
	return #extmarks_utils.get_all_extmarks(bufnr)
end

local real_new_timer = vim.uv.new_timer
---@type uv_timer_t[] Timers created during the current test
local created_timers = {}

---@return integer
local function count_open_timers()
	return #vim.tbl_filter(function(timer)
		return not timer:is_closing()
	end, created_timers)
end

describe("buffer lifecycle", function()
	local bufnr

	before_each(function()
		clock.freeze({ year = 2023, month = 10, day = 20 })
		created_timers = {}
		vim.uv.new_timer = function()
			local timer = real_new_timer()
			table.insert(created_timers, timer)
			return timer
		end

		nvim_relative_date.setup({ debounce_ms = 20 })

		bufnr = vim.api.nvim_create_buf(true, false)
		vim.api.nvim_buf_set_lines(bufnr, 0, -1, true, { "2023-10-20" })
		vim.api.nvim_win_set_buf(0, bufnr)
	end)

	after_each(function()
		if vim.api.nvim_buf_is_valid(bufnr) then
			vim.api.nvim_buf_delete(bufnr, { force = true })
		end
		vim.uv.new_timer = real_new_timer
		clock.unfreeze()
	end)

	it("attaches, detaches and toggles using the Ex commands", function()
		vim.cmd("RelativeDateAttach")
		expect.equality(true, relative_date_buffer.is_attached(bufnr))
		expect.equality(1, count_labels(bufnr))

		vim.cmd("RelativeDateDetach")
		expect.equality(false, relative_date_buffer.is_attached(bufnr))
		expect.equality(0, count_labels(bufnr))
		expect.equality(0, count_autocmds(bufnr))

		vim.cmd("RelativeDateToggle")
		expect.equality(true, relative_date_buffer.is_attached(bufnr))
		expect.equality(1, count_labels(bufnr))

		vim.cmd("RelativeDateToggle")
		expect.equality(false, relative_date_buffer.is_attached(bufnr))
		expect.equality(0, count_labels(bufnr))
	end)

	it("does not attach to special buffers by default", function()
		vim.bo[bufnr].buftype = "nofile"
		vim.bo[bufnr].filetype = "markdown"

		expect.equality(false, relative_date_buffer.is_attached(bufnr))
	end)

	it("does not duplicate autocmds when attached more than once", function()
		nvim_relative_date.attach_buffer(bufnr)
		local autocmds_count = count_autocmds(bufnr)

		nvim_relative_date.attach_buffer(bufnr)
		-- NOTE: happens for example when reloading the file using `:edit`
		vim.bo[bufnr].filetype = "markdown"
		vim.bo[bufnr].filetype = "markdown"

		expect.equality(autocmds_count, count_autocmds(bufnr))
	end)

	it("treats buffer 0 as the current buffer", function()
		nvim_relative_date.attach_buffer(0)
		expect.equality(true, relative_date_buffer.is_attached(bufnr))
		expect.equality(1, count_labels(bufnr))

		nvim_relative_date.toggle_buffer(0)
		expect.equality(false, relative_date_buffer.is_attached(bufnr))
	end)

	it("stops the pending update when detaching", function()
		local timers_count = count_open_timers()

		nvim_relative_date.attach_buffer(bufnr)
		vim.cmd.doautocmd("TextChanged")
		expect.equality(timers_count + 1, count_open_timers())

		nvim_relative_date.detach_buffer(bufnr)
		expect.equality(timers_count, count_open_timers())

		vim.wait(60)
		expect.equality(0, count_labels(bufnr))
	end)

	it("stops the pending update when the buffer is wiped out", function()
		local timers_count = count_open_timers()

		nvim_relative_date.attach_buffer(bufnr)
		vim.cmd.doautocmd("TextChanged")
		vim.api.nvim_buf_delete(bufnr, { force = true })

		expect.equality(timers_count, count_open_timers())
	end)

	it("uses the new debounce_ms after calling setup again", function()
		nvim_relative_date.setup({ debounce_ms = 60000 })
		nvim_relative_date.attach_buffer(bufnr)
		vim.cmd.doautocmd("TextChanged")

		nvim_relative_date.setup({ debounce_ms = 20 })
		nvim_relative_date.attach_buffer(bufnr)
		vim.api.nvim_buf_set_lines(bufnr, 0, -1, true, { "2023-10-20 2023-10-21" })
		vim.cmd.doautocmd("TextChanged")

		vim.wait(1000, function()
			return count_labels(bufnr) == 2
		end)
		expect.equality(2, count_labels(bufnr))
	end)
end)
