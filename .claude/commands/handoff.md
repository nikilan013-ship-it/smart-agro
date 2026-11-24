---
description: Save progress, commit, and print the CONTINUE PROMPT for a new chat
---

1. Update `PROGRESS.md`: tick finished items, note blockers, set "Next item".
2. `git status` — make sure no secret files (`.env`, `secrets.h`, `google-services.json`,
   keys) are staged. If any are, STOP and tell the owner.
3. Stage and commit with a clear message describing what was finished
   (end with the project's required Co-Authored-By line). Show the commit hash.
4. Print the CONTINUE PROMPT in a code block, filled in:

```
Continue Smart Agro. Read CLAUDE.md and PROGRESS.md first. Last completed item: <item>.
Next item: <item>. Re-run the skills visibility test, then continue the checklist. Follow
the keyword rules (STATUS/GO/NEXT/VERIFY/FIX/SIMPLE/HANDOFF).
```

5. Tell the owner in one line: start a new chat (or /clear) and paste the prompt.
