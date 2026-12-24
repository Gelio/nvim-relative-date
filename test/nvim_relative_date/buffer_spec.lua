local expect = require("mini.test").expect
local relative_date_buffer = require("nvim_relative_date.buffer")
local extmarks_utils = require("test.nvim_relative_date.relative_date_extmarks_utils")

describe("show_relative_dates_in_line_range", function()
	it("sets the extmarks for the dates in the line range", function()
		local lines, expected_extmarks = extmarks_utils.parse_test_text([[
      Hello, today is 2023-10-22 and I am working
RD:                              (today)
      on nvim-relative-date, which is a super cool
      project I started 2023-10-21.
RD:                                (yesterday)
      I hope to finish it by 2024-01-01


      Last Monday was 2023-10-09
      and tomorrow is 2023-10-23
    ]])
		local bufnr = vim.api.nvim_create_buf(true, false)
		vim.api.nvim_buf_set_lines(bufnr, 0, -1, true, lines)

		local highlight_group = "Red"
		local current_osdate = os.date("*t", os.time({ year = 2023, month = 10, day = 22 })) --[[@as osdate]]

		relative_date_buffer.show_relative_dates_in_line_range(
			bufnr,
			1,
			-- NOTE: only show the relative dates in the first paragraph
			4,
			highlight_group,
			current_osdate
		)

		local extmarks = extmarks_utils.get_all_extmarks(bufnr)
		extmarks_utils.expect_extmarks_to_match(expected_extmarks, extmarks)

		-- NOTE: simulate some changes (the date in the first line changed)
		lines, expected_extmarks = extmarks_utils.parse_test_text([[
      Hello, today is 2023-09-22 and I am working
      on nvim-relative-date, which is a super cool
      project I started 2023-10-21.
RD:                                (yesterday)
      I hope to finish it by 2024-01-01


      Last Monday was 2023-10-09
      and tomorrow is 2023-10-23
    ]])
		vim.api.nvim_buf_set_lines(bufnr, 0, -1, true, lines)

		relative_date_buffer.show_relative_dates_in_line_range(
			bufnr,
			1,
			-- NOTE: only show the relative dates in the first paragraph
			4,
			highlight_group,
			current_osdate
		)

		extmarks = extmarks_utils.get_all_extmarks(bufnr)
		extmarks_utils.expect_extmarks_to_match(expected_extmarks, extmarks)
	end)
end)

describe("date detection", function()
	---@param line string
	---@param current_date osdateparam
	---@return string[] labels Virtual texts, in the order they appear in the line
	local function get_labels(line, current_date)
		local bufnr = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_buf_set_lines(bufnr, 0, -1, true, { line })

		relative_date_buffer.show_relative_dates_in_line_range(
			bufnr,
			1,
			1,
			"Comment",
			os.date("*t", os.time(current_date)) --[[@as osdate]]
		)

		local labels = vim.tbl_map(function(extmark)
			return extmark[4].virt_text[1][1]
		end, extmarks_utils.get_all_extmarks(bufnr))
		vim.api.nvim_buf_delete(bufnr, { force = true })
		return labels
	end

	local march_1 = { year = 2024, month = 3, day = 1 }

	it("finds dates anywhere in the line", function()
		expect.equality(
			{ " (yesterday)", " (today)", " (tomorrow)" },
			get_labels("2024-02-29,2024-03-01 (2024-03-02)", march_1)
		)
	end)

	it("shows a label for each occurrence of the same date", function()
		expect.equality({ " (today)", " (today)" }, get_labels("2024-03-01 2024-03-01", march_1))
	end)

	it("finds dates next to letters and punctuation", function()
		expect.equality({ " (today)" }, get_labels("2024-03-01T10:00:00Z", march_1))
		expect.equality({ " (today)" }, get_labels("notes_2024-03-01.md", march_1))
		expect.equality({ " (today)" }, get_labels("**2024-03-01**", march_1))
	end)

	it("ignores dates that do not exist", function()
		-- NOTE: `os.time` normalizes these to dates close to March 1st
		expect.equality({}, get_labels("2024-02-30", march_1))
		expect.equality({}, get_labels("2024-02-31", march_1))
		expect.equality({}, get_labels("2024-03-00", march_1))
		expect.equality({}, get_labels("2023-15-01", march_1))
		expect.equality({}, get_labels("0000-00-00", march_1))
		expect.equality({}, get_labels("9999-99-99", march_1))
		-- NOTE: 2023 is not a leap year
		expect.equality({}, get_labels("2023-02-29", { year = 2023, month = 3, day = 1 }))
	end)

	it("ignores longer numbers that contain a date", function()
		expect.equality({}, get_labels("12024-03-01", march_1))
		expect.equality({}, get_labels("2024-03-011", march_1))
	end)
end)
