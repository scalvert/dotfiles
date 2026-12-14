# Python

My defaults for a new project. An existing repo's tools and patterns come
first.

- A current Python version, set with mise.
- Type hints on all code. Use modern syntax, such as `list[str]` and
  `str | None`.
- uv for packages and environments, with `uv.lock` committed.
- Ruff for linting and formatting.
- Pyright for type checking.
- pytest for tests.
