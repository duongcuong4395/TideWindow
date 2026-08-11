# PHASE_2: Project Scaffold (XcodeGen)
> Slice of `docs/BUILD_WORKFLOW.md` (v25.2 Workflow Slicing) — `/go` reads ONLY this file
> for the current phase. Index + the rule for which slice to load: `docs/BUILD_WORKFLOW.md`.

---

## PHASE_2: Project Scaffold (XcodeGen)
> **NEW in v25.1.** Up to v24.14, `grep -rn "xcodeproj|pbxproj|XcodeGen|Tuist"`
> across `docs/`, `.claude/commands/` and `scripts/bootstrap.sh` returned **zero
> hits** — nothing in the framework created or maintained an Xcode project. For
> an autonomous loop that generates dozens of Swift files across ten phases,
> adding those files to the build target is the single most mechanically
> fragile operation, and it had no strategy. The usual symptom: GATE 1 fails
> with "cannot find type in scope" on a file that exists on disk but was never
> added to the target, and the loop has no instruction for what to do.

**skills_needed:** none
**gate:** FW-GATE-1 (compiles) + FW-GATE-17 (project.yml ↔ disk in sync)

### TASK_2.1: choose-project-generator
**type:** prompt_execute
**action:**
```
Default: XcodeGen. Rationale — one declarative project.yml, sources declared
by DIRECTORY not by file, so a newly written Swift file joins the target with
no project-file edit at all. That property is what makes an autonomous file-
generating loop viable; it removes the entire "file on disk but not in target"
failure class.

Tuist is the supported alternative when you need multi-module graphs, cached
binary dependencies, or shared config across several apps. It is heavier
(a Swift manifest, its own toolchain) and slower to bootstrap.

Committing a hand-managed .xcodeproj is the third option and the one to avoid:
it puts a binary-ish, merge-hostile file in the loop's write path.

Record the choice in PROJECT_CONTEXT.md. If Tuist: see docs/XCODE_PROJECT.md
for the Project.swift equivalent of everything below.
```

### TASK_2.2: generate-project-yml
**type:** file_create
**path:** `project.yml`
**action:**
```
Copy .claude/templates/project.yml.template, substituting the identity values
captured in TASK_1.3. Then:

  brew install xcodegen      # if absent
  xcodegen generate

Verify: the .xcodeproj now exists and `xcodebuild -list` shows the scheme.
```
**blocking:** yes

### TASK_2.3: enable-strict-concurrency
**type:** prompt_execute
**action:**
```
Set in project.yml settings (already present in the template):
  SWIFT_VERSION: 6.0
  SWIFT_STRICT_CONCURRENCY: complete
  SWIFT_UPCOMING_FEATURE_*: as listed in the template

v25.2: prior versions gated Swift 6 data-race safety behind FW-GATE-9, which
ran `swift build -Xswiftc -strict-concurrency=complete`. That command needs a
Package.swift; this framework builds an .xcodeproj and never creates one, so
GATE 9 could not run — and it was additionally conditioned on a `--swift6`
flag that appears nowhere else in the repo. Strict concurrency is now a BUILD
SETTING, verified by FW-GATE-1's xcodebuild on every task. Not opt-in.

Expect real errors on first enable. They are genuine data races. Fix them with
@MainActor isolation and Sendable conformance — do NOT silence them with
@unchecked Sendable or @preconcurrency import.
```

### TASK_2.4: git-init-and-ignore
**type:** command
**action:**
```bash
git init 2>/dev/null || true
# .gitignore must ignore the GENERATED project when using XcodeGen:
#   *.xcodeproj/   ← generated from project.yml, never hand-edited
bash scripts/bootstrap.sh
```

### TASK_2.5: verify-empty-app-builds
**type:** command
**action:**
```bash
set -o pipefail
xcodebuild build -scheme "$SCHEME" -destination "$DESTINATION" \
  CODE_SIGNING_ALLOWED=NO | xcpretty
```
**blocking:** yes — an empty app that does not compile means the scaffold is
wrong, and every later phase inherits the fault.
**checkpoint_after:** task
**git_commit_after:** phase

---
