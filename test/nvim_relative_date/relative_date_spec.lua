local expect = require("mini.test").expect
local relative_date = require("nvim_relative_date.relative_date")

describe("get_relative_date", function()
	describe("when current date is in the middle of the year", function()
		local current_date = os.date("*t", os.time({ year = 2023, month = 10, day = 20 }))

		it("matches last Friday", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 10, day = 13 }))

			expect.equality("last Friday", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches next Sunday", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 10, day = 29 }))

			expect.equality("next Sunday", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches Sunday", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 10, day = 22 }))

			expect.equality("Sunday", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches last Sunday", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 10, day = 15 }))

			expect.equality("last Sunday", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches Monday", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 10, day = 16 }))

			expect.equality("Monday", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches today", function()
			expect.equality("today", relative_date.get_relative_date(current_date, current_date))
		end)

		it("matches tomorrow", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 10, day = 21 }))

			expect.equality("tomorrow", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches yesterday", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 10, day = 19 }))

			expect.equality("yesterday", relative_date.get_relative_date(current_date, target_date))
		end)

		it("does not match same date next year", function()
			local target_date = os.date("*t", os.time({ year = 2024, month = 10, day = 20 }))

			expect.equality(nil, relative_date.get_relative_date(current_date, target_date))
		end)
	end)

	describe("when current date is at the end of the year", function()
		local current_date = os.date("*t", os.time({ year = 2023, month = 12, day = 30 }))

		it("matches last Friday", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 12, day = 22 }))

			expect.equality("last Friday", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches next Sunday", function()
			local target_date = os.date("*t", os.time({ year = 2024, month = 1, day = 7 }))

			expect.equality("next Sunday", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches last Sunday", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 12, day = 24 }))

			expect.equality("last Sunday", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches Monday", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 12, day = 25 }))

			expect.equality("Monday", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches next Monday", function()
			local target_date = os.date("*t", os.time({ year = 2024, month = 1, day = 1 }))

			expect.equality("next Monday", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches tomorrow", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 12, day = 31 }))

			expect.equality("tomorrow", relative_date.get_relative_date(current_date, target_date))
		end)

		it("matches yesterday", function()
			local target_date = os.date("*t", os.time({ year = 2023, month = 12, day = 29 }))

			expect.equality("yesterday", relative_date.get_relative_date(current_date, target_date))
		end)
	end)

	---@param year integer
	---@param month integer
	---@param day integer
	---@return osdate
	local function get_osdate(year, month, day)
		return os.date("*t", os.time({ year = year, month = month, day = day })) --[[@as osdate]]
	end

	---@param current_date osdate
	---@param first_offset integer Days from the current date
	---@param last_offset integer Days from the current date
	---@param week_start nvim_relative_date.WeekStart | nil
	---@return (string | "-")[] relative_dates "-" when there is no relative date
	local function get_relative_dates(current_date, first_offset, last_offset, week_start)
		local relative_dates = {}
		for offset = first_offset, last_offset do
			local target_date = get_osdate(current_date.year, current_date.month, current_date.day + offset)
			table.insert(relative_dates, relative_date.get_relative_date(current_date, target_date, week_start) or "-")
		end
		return relative_dates
	end

	describe("uses weeks that start on Monday by default", function()
		it("when current date is Monday", function()
			-- stylua: ignore
			expect.equality({
				"-",
				"last Monday", "last Tuesday", "last Wednesday", "last Thursday", "last Friday", "last Saturday", "yesterday",
				"today", "tomorrow", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday",
				"next Monday", "next Tuesday", "next Wednesday", "next Thursday", "next Friday", "next Saturday", "next Sunday",
				"-",
			}, get_relative_dates(get_osdate(2023, 10, 16), -8, 14))
		end)

		it("when current date is Friday", function()
			-- stylua: ignore
			expect.equality({
				"-",
				"last Monday", "last Tuesday", "last Wednesday", "last Thursday", "last Friday", "last Saturday", "last Sunday",
				"Monday", "Tuesday", "Wednesday", "yesterday", "today", "tomorrow", "Sunday",
				"next Monday", "next Tuesday", "next Wednesday", "next Thursday", "next Friday", "next Saturday", "next Sunday",
				"-",
			}, get_relative_dates(get_osdate(2023, 10, 20), -12, 10))
		end)

		it("when current date is Sunday", function()
			-- stylua: ignore
			expect.equality({
				"-",
				"last Monday", "last Tuesday", "last Wednesday", "last Thursday", "last Friday", "last Saturday", "last Sunday",
				"Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "yesterday", "today",
				"tomorrow", "next Tuesday", "next Wednesday", "next Thursday", "next Friday", "next Saturday", "next Sunday",
				"-",
			}, get_relative_dates(get_osdate(2023, 10, 22), -14, 8))
		end)
	end)

	describe("uses weeks that start on Sunday", function()
		it("when current date is Sunday", function()
			-- stylua: ignore
			expect.equality({
				"-",
				"last Sunday", "last Monday", "last Tuesday", "last Wednesday", "last Thursday", "last Friday", "yesterday",
				"today", "tomorrow", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday",
				"next Sunday", "next Monday", "next Tuesday", "next Wednesday", "next Thursday", "next Friday", "next Saturday",
				"-",
			}, get_relative_dates(get_osdate(2023, 10, 22), -8, 14, "sunday"))
		end)

		it("when current date is Saturday", function()
			-- stylua: ignore
			expect.equality({
				"-",
				"last Sunday", "last Monday", "last Tuesday", "last Wednesday", "last Thursday", "last Friday", "last Saturday",
				"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "yesterday", "today",
				"tomorrow", "next Monday", "next Tuesday", "next Wednesday", "next Thursday", "next Friday", "next Saturday",
				"-",
			}, get_relative_dates(get_osdate(2023, 10, 21), -14, 8, "sunday"))
		end)
	end)

	it("never uses the same relative date for two different dates", function()
		-- NOTE: includes year boundaries and a leap year
		local duplicates = {}
		for _, week_start in ipairs({ "monday", "sunday" }) do
			for day = 1, 3 * 365 do
				local current_date = get_osdate(2023, 1, day)
				local seen = {}
				for _, label in ipairs(get_relative_dates(current_date, -21, 21, week_start)) do
					if label ~= "-" and seen[label] then
						table.insert(duplicates, string.format("%s on day %d", label, day))
					end
					seen[label] = true
				end
			end
		end

		expect.equality({}, duplicates)
	end)

	describe("around DST changes", function()
		local original_tz = vim.env.TZ

		after_each(function()
			vim.env.TZ = original_tz
		end)

		-- NOTE: in Cairo and Santiago the clock changes at midnight
		for timezone, date in pairs({
			["Europe/Warsaw"] = { 2024, 3, 31 },
			["America/New_York"] = { 2024, 11, 3 },
			["Africa/Cairo"] = { 2024, 4, 26 },
			["America/Santiago"] = { 2024, 9, 8 },
		}) do
			it("finds the neighboring dates in " .. timezone, function()
				vim.env.TZ = timezone

				for offset = -1, 1 do
					for _, hour in ipairs({ 0, 1, 12, 23 }) do
						local current_date = os.date(
							"*t",
							os.time({ year = date[1], month = date[2], day = date[3] + offset, hour = hour, min = 30 })
						) --[[@as osdate]]

						expect.equality({ "yesterday", "today", "tomorrow" }, get_relative_dates(current_date, -1, 1))
					end
				end
			end)
		end
	end)
end)
