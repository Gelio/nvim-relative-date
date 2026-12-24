local timers = require("nvim_relative_date.timers")

describe("debounce", function()
	it("calls the callback once, with the latest arguments", function()
		local calls = {}
		local debounced = timers.debounce(function(...)
			table.insert(calls, { ... })
		end, 20)

		debounced("a", 1)
		debounced("b", 2)
		assert.are.same({}, calls)

		vim.wait(60)
		assert.are.same({ { "b", 2 } }, calls)
	end)

	it("can be called again after the callback ran", function()
		local calls_count = 0
		local debounced = timers.debounce(function()
			calls_count = calls_count + 1
		end, 10)

		debounced()
		vim.wait(50)
		debounced()
		vim.wait(50)

		assert.are.equal(2, calls_count)
	end)
end)
