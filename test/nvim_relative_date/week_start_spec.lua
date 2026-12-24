local expect = require("mini.test").expect
local clock = require("test.clock")
local extmarks_utils = require("test.nvim_relative_date.relative_date_extmarks_utils")
local nvim_relative_date = require("nvim_relative_date")
local week_start = require("nvim_relative_date.week_start")

describe("from_locale", function()
	for locale, expected in pairs({
		["en_US.UTF-8"] = "sunday",
		["en_US"] = "sunday",
		["pt_BR.utf8"] = "sunday",
		["en-US"] = "sunday",
		["zh_Hant_TW.UTF-8"] = "sunday",
		["en_GB.UTF-8"] = "monday",
		["pl_PL.UTF-8"] = "monday",
		["de_DE@euro"] = "monday",
		["C"] = "monday",
		["C.UTF-8"] = "monday",
		["POSIX"] = "monday",
		[""] = "monday",
		["pl"] = "monday",
		["English_United States.1252"] = "monday",
	}) do
		it(string.format("returns %s for %q", expected, locale), function()
			expect.equality(expected, week_start.from_locale(locale))
		end)
	end
end)

describe("week_start option", function()
	before_each(function()
		-- NOTE: a Sunday
		clock.freeze({ year = 2023, month = 10, day = 22 })
	end)

	after_each(function()
		clock.unfreeze()
	end)

	---@param config nvim_relative_date.Config
	---@return string
	local function get_friday_label(config)
		nvim_relative_date.setup(config)

		local bufnr = vim.api.nvim_create_buf(true, false)
		vim.api.nvim_buf_set_lines(bufnr, 0, -1, true, { "2023-10-27" })
		vim.api.nvim_win_set_buf(0, bufnr)
		nvim_relative_date.attach_buffer(bufnr)

		return extmarks_utils.get_all_extmarks(bufnr)[1][4].virt_text[1][1]
	end

	it("sets the first day of the week", function()
		expect.equality(" (next Friday)", get_friday_label({ week_start = "monday" }))
		expect.equality(" (Friday)", get_friday_label({ week_start = "sunday" }))
	end)

	it("uses the locale by default", function()
		local expected = week_start.from_locale(vim.v.lc_time) == "sunday" and " (Friday)" or " (next Friday)"

		expect.equality(expected, get_friday_label({}))
	end)

	it("rejects invalid values", function()
		local ok, message = pcall(nvim_relative_date.setup, { week_start = "tuesday" })

		expect.equality(false, ok)
		expect.equality(true, vim.startswith(message, 'nvim-relative-date: invalid week_start: "tuesday"'))
	end)
end)
