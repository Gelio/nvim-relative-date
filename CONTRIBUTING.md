# Contributing to nvim-relative-date

Contributions are welcome!

For small changes, feel free to open a Pull Request right away.

For larger changes, please open an Issue first in the interest of both our time.
By discussing the feature/change request beforehand, we will spend less time in
a back-and-forth discussion in a Pull Request, and likely there will be fewer
necessary changes.

In either case, make sure to follow these guidelines:

1. Make sure [the tests](#tests) pass.

   I would also appreciate adding new tests for the functionalities you add.

2. Use [StyLua](https://github.com/JohnnyMorganz/StyLua) for formatting Lua code
   and [selene](https://github.com/Kampfkarren/selene) for linting it.

   Run `make lint` to check both.

3. Follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/)
   commit message format.

## Tests

Tests are run using [mini.test](https://github.com/nvim-mini/mini.test), with
its emulation of busted (`describe`, `it`, `before_each`, `after_each`). For
assertions, use `expect` from `require("mini.test")`.

Tests are stored in the [test](./test) directory. Their file structure matches
the structure of the [lua](./lua) directory.

Tests must not depend on the current date. Use
[test/clock.lua](./test/clock.lua) to freeze the time.

## Running tests

The easiest way to run tests is using `make`:

```sh
make test
```

This downloads the test dependencies to `.tests/` and does not use your Neovim
config.

To run a single test file, use:

```sh
make test TEST_FILE=test/nvim_relative_date/relative_date_spec.lua
```
