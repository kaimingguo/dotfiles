# Commit message instructions

Write every commit message in English, whatever language the code
comments, the diff or the chat are in.

Do not use the Conventional Commits format: no `<type>[optional scope]:
<description>` prefix such as `feat:`, `fix(csh):` or `chore:`. Start
the summary directly with a capitalized imperative verb.

## Format

```
Short (72 chars or less) summary

<optional body>

<optional footer>
```

A message has up to three parts, separated by one blank line each:

1. **Summary**: one line, always present.
2. **Body**: optional paragraphs explaining the change.
3. **Footer**: optional trailers, such as related issues or co-authors.

### Summary

- 72 characters or less.
- Imperative mood ("Add", "Fix", "Remove", "Update"), the way `git
  merge` and `git revert` write theirs: "Fix bug", not "Fixed bug" or
  "Fixes bug".
- Capitalized, no trailing period.

### Body

- Optional. Omit it for small, self-explanatory changes.
- Wrap it at 72 characters.
- Explain what changed and why, not how.
- Separate further paragraphs with blank lines.
- Bullet points use a hyphen or asterisk followed by a single space,
  with a hanging indent for wrapped lines.

### Footer

- Optional. It comes last, after a blank line, even when there is no
  body.
- One `Token: value` trailer per line, in the format `git
  interpret-trailers` reads: the token has no spaces (use `-` instead),
  followed by a colon and a space. Do not wrap a trailer.
- No blank lines between trailers; nothing but trailers after the first
  one.
- Common trailers:
  - `Fixes: #123` or `Closes: #123`: the issue the commit resolves.
  - `Refs: #123`: a related issue, discussion or commit.
  - `Co-Authored-By: Name <email>`: another author of the change.
  - `Signed-off-by: Name <email>`: added by `git commit -s`.
- Keep any trailer a tool adds (for example `Co-Authored-By`) and put
  it in the footer with the others.

## Examples

Summary only:

```
Add .editorconfig file
```

Summary and body:

```
Add csh startup files

Split the configuration into ~/.config/csh/rc and numbered rc.d
snippets so each concern can be enabled on its own.

- Load rc.d/*.csh in lexical order from rc
- Keep host-specific settings in a private login file
```

Summary, body and footer:

```
Reload files changed by agent CLIs

Enable tmux focus-events and run :checktime when Vim gets the focus
back, so 'autoread' picks up files an agent changed in another pane.

Refs: #42
Co-Authored-By: Jane Doe <jane@example.com>
```

Summary and footer, without a body:

```
Fix typo in tmux.conf comment

Fixes: #57
```
