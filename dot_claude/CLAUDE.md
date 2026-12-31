# Git

- Never credit AI as an author of, or a help with, a commit, PR title, or PR description: no Co-Authored-By trailers, no "Generated with" lines, no mention that an AI wrote or assisted the change. Names of the products the change is about (Claude Code, Anthropic, OpenAI, Codex, Bedrock, ...) are fine.
- Never stage or commit AI agent files: CLAUDE.local.md, AGENTS.md, GEMINI.md, .claude/, .cursor/, .cursorrules, .windsurfrules, .aider*, .codex/, .gemini/, .github/copilot-instructions.md, .mcp.json. Don't force-add them past the global gitignore (~/.config/git/ignore).

## Commit messages

Conventional Commits 1.0, with the classic rules of a good message (template: ~/.config/git/commit-template.txt):

```
<type>(<scope>): <summary>

<body>

<footers>
```

- **type**, one per commit: `feat` (new behavior), `fix` (a bug), `perf` (measured speedup), `refactor` (no behavior change), `test`, `docs`, `build` (build, dependencies, toolchain), `ci`, `chore`, `revert`. A change that needs two types is two commits.
- **scope**: the area changed, one lowercase word from the repository's own vocabulary (a crate, module, or document; a repository may list its scopes in its contributing or development doc). Omit it only when the change spans the repository.
- **summary**: imperative mood ("add", "fix", "move"), lowercase first word, no trailing period, aiming for 50 characters; the whole subject line never over 72. It says what the commit does, not how.
- **body**, after a blank line, wrapped at 72 columns: why the change is needed and what it changes, for a reader who has only the history. Keep the evidence: measurements with before/after numbers, the trade-off accepted, what was considered and rejected. A refactor says "No behavior change."
- **footers**: `Refs: #123`, `Closes: #123`; a breaking change gets `!` after the type or scope and a `BREAKING CHANGE:` footer.

# Shell

- `rm` is aliased to `rm -i` in the interactive zsh, and its prompt hangs a non-interactive tool call until it times out. Delete with `command rm -rf <path>` (or `/bin/rm`).
- `claude bg-spare` processes are Claude Code background sessions, often the current session's own host. Check a process's ancestry before killing it, and never kill one of these.
