---
name: cashflow-context-keeper
description: Preserve architectural context, update Spec-Kit docs, and refresh CodeGraph across sessions. Use at the start of major tasks or before ending a session.
---

# CashFlow Context Keeper

Follow `spec-kit/04-context-and-workflow.md`:

1. **Before Coding**:
   - Read `AGENTS.md` and the relevant `spec-kit/*.md` file.
   - Use `codegraph_explore` / `codegraph_query` (or `codegraph` CLI) to locate symbols and callers instead of scanning files blindly.
2. **During Implementation**:
   - Record any intentional limitation with `// shortcut: <limit>, <when to upgrade>`.
   - Keep `spec-kit/specs/<feature>.md` updated with Done / Next / Shortcuts.
3. **Before Ending Session**:
   - Run `flutter analyze` and `flutter test`.
   - Update `AGENTS.md` if new directories, commands, or pitfalls were introduced.
   - Run `codegraph index` when new files or symbols were added so the graph stays fresh.
