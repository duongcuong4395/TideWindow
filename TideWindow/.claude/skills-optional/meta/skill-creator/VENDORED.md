# skill-creator — vendored, not written here

**Upstream:** https://github.com/anthropics/skills/tree/main/skills/skill-creator
**Commit:** `f17010c9bb483898c1d9c9f42dde2b3a98889434` (`2026-08-07`)
**Licence:** Apache 2.0 — `LICENSE.txt` in this directory is upstream's and is
preserved unmodified, as the licence requires. Nothing in this directory is the
framework's work.

## Why it is opt-in

It lives in `.claude/skills-optional/` so it costs **zero resident context**.
This framework already carries 60 resident skills ≈ 6,640 tokens of
always-loaded frontmatter; a tool used when *authoring* skills has no business
being loaded while building an app.

Enable it when you need it:

```bash
bash scripts/skills-optional.sh --enable skill-creator
```

## Why it is here at all

The framework hand-writes 60 skills with no authoring standard and no way to
test whether a `description` triggers when it should. `claude plugin eval`
exists in the installed CLI and this framework has never used it. skill-creator
is the missing meta-layer, and its description-optimisation loop targets exactly
the problem the 1,536-character skill-listing cap creates.

## What was checked before importing it

A targeted read, not a line-by-line audit of all 2,368 lines of Python:

- **Licence** — Apache 2.0, `LICENSE.txt` present and preserved.
- **No** `shell=True`, `os.system`, `eval()`, `exec()`, `__import__`,
  `shutil.rmtree`, or network calls beyond `webbrowser.open`.
- **Three `subprocess` call sites**, all list-form:
  - `scripts/run_eval.py` and `scripts/improve_description.py` spawn
    `claude -p`, stripping `CLAUDECODE` from the environment so the CLI can
    nest inside a session.
  - `eval-viewer/generate_review.py::_kill_port()` runs `lsof -ti :<port>`
    and sends **SIGTERM to whatever is listening on that port**. It is cleaning
    up its own viewer server, but it is not scoped to processes it started.
    **Know this before running the eval viewer on a machine with a long-lived
    server on the same port.**

## Drift

This is a copy. Upstream will move and nothing here will notice — the framework
has no mechanism to detect drift in vendored third-party code, and inventing one
for a single opt-in skill would be worse than the problem. Re-sync deliberately:

```bash
git clone --depth 1 https://github.com/anthropics/skills.git /tmp/anthropic-skills
diff -ru /tmp/anthropic-skills/skills/skill-creator .claude/skills-optional/meta/skill-creator
```

Ignore `VENDORED.md` in that diff — it is the only file here the framework wrote.
