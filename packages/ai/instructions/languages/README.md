# Language preferences

One file per language holds my defaults for that language: `typescript.md`,
`python.md` and so on. The global instructions tell an agent to read the file
for a language before it writes code in that language, so a file costs nothing
in sessions that never touch the language.

To add a language, create `<language>.md` here. Use the lowercase name an agent
would guess. Keep each line a choice an agent can act on, such as a tool, a
version or a layout. Say why when the reason is not obvious.

These files describe new projects and choices a repo has not made yet. An
existing repo's tools and patterns always come first.

`~/.config/ai` links to `packages/ai`, so the files are live at
`~/.config/ai/instructions/languages/` as soon as they are in the checkout.
