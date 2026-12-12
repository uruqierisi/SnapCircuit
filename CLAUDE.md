# SNAP CIRCUIT — Claude Code project instructions

This project's instructions live in `AGENTS.md`, which is shared with OpenAI
Codex and other agents. It is imported below so both tools always read the same
rules. Edit `AGENTS.md`, not this file.

@AGENTS.md

## Claude Code–specific notes

- This is a Flutter/Flame mobile game. The global "Website Build Pipeline" and
  "SaaS Ideation Pipeline" from the user-level CLAUDE.md do **not** apply here;
  this project file takes precedence.
- Phase gate: do not start Phase 1 (or any gameplay work) without the owner's
  explicit approval in the conversation, even if asked to "continue".
- Shell on the dev machine is Windows (PowerShell + Git Bash). `flutter.bat`
  mangles JSON-style arguments (e.g. `pub add 'pkg:{"sdk":...}'`); edit
  `pubspec.yaml` directly instead.
