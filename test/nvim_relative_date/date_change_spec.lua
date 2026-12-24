local expect = require("mini.test").expect
local clock = require("test.clock")
local extmarks_utils = require("test.nvim_relative_date.relative_date_extmarks_utils")
local nvim_relative_date = require("nvim_relative_date")
local timers = require("nvim_relative_date.timers")

local before_midnight = { year = 2023, month = 12, day = 31, hour = 23, min = 59, sec = 59 }
local after_midnight = { year = 2024, month = 1, day = 1, hour = 0, min = 0, sec = 0 }

---@param bufnr integer
---@return string[]
local function get_labels(bufnr)
	return vim.tbl_map(function(extmark)
		return extmark[4].virt_text[1][1]
	end, extmarks_utils.get_all_extmarks(bufnr))
end

describe("when the date changes", function()
	before_each(function()
		clock.freeze(before_midnight)
	end)

	after_each(function()
		clock.unfreeze()
	end)

	it("updates the visible attached buffers, without any user action", function()
		nvim_relative_date.setup()

		local lines = { "2023-12-31", "2024-01-01" }
		local attached_bufnr = vim.api.nvim_create_buf(true, false)
		vim.api.nvim_buf_set_lines(attached_bufnr, 0, -1, true, lines)
		vim.api.nvim_win_set_buf(0, attached_bufnr)
		vim.bo[attached_bufnr].filetype = "markdown"

		vim.cmd.split()
		local other_bufnr = vim.api.nvim_create_buf(true, false)
		vim.api.nvim_buf_set_lines(other_bufnr, 0, -1, true, lines)
		vim.api.nvim_win_set_buf(0, other_bufnr)

		expect.equality({ " (today)", " (tomorrow)" }, get_labels(attached_bufnr))

		clock.freeze(after_midnight)
		vim.wait(3000, function()
			return get_labels(attached_bufnr)[1] ~= " (today)"
		end)

		expect.equality({ " (yesterday)", " (today)" }, get_labels(attached_bufnr))
		expect.equality({}, get_labels(other_bufnr))
	end)

	it("calls the callback once per date change", function()
		local calls_count = 0
		local stop = timers.on_date_change(function()
			calls_count = calls_count + 1
		end)

		-- NOTE: the timer can run slightly early compared to the clock
		vim.wait(1200)
		expect.equality(0, calls_count)

		clock.freeze(after_midnight)
		vim.wait(2500)
		stop()

		expect.equality(1, calls_count)
	end)

	it("does not call the callback after stopping", function()
		local calls_count = 0
		local stop = timers.on_date_change(function()
			calls_count = calls_count + 1
		end)
		stop()
		stop()

		clock.freeze(after_midnight)
		vim.wait(1500)

		expect.equality(0, calls_count)
	end)
end)
