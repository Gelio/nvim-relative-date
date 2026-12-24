# Run a single test file using `make test TEST_FILE=test/path/to_spec.lua`
.PHONY: test
test:
	TEST_FILE="$(TEST_FILE)" nvim --headless --noplugin -u test/init.lua -c "luafile test/run.lua"

.PHONY: test_clean
test_clean:
	rm .tests -rf

.PHONY: lint
lint:
	stylua --check lua test
	selene lua test
