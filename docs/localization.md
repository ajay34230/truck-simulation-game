# Languages
English is the source text. Hindi is complete for menus, settings, help, results and driving messages; choose it in Settings > Screen > Language.

- `scripts/hindi_text.gd` holds the table and adds it to Godot's TranslationServer. `MenuKit.t()` looks up a text: exact first, then with every number replaced by `#`, then part by part for lines joined with ` · `, ` • `, ` / `, `: `, ` | ` or a new line.
- So a new text with numbers needs one entry such as `"# km left"`. `tests/test_simple_menu.gd` walks every page in Hindi and fails on a text without an entry.
- Godot's built-in font has no Devanagari letters. They come from the system font (Godot's system fallback). Android phones ship one; this was checked on Linux only.
- To add a language: copy the table, add it in `install()`, add a choice to the `language` setting, map it in `main.gd` `_apply_settings`, extend the locale check in `MenuKit.t()` and run the walk test for it. Do not list a language before its table is complete.
- Road signs in the 3D world stay in English.
