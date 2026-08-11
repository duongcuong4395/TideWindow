# Framework Task Brief Template

Bản đồ cố định (không để Claude tự diễn giải mỗi lần) giữa **Template M — Opus Task
Brief** của Prompt Master (`references/templates.md`, dòng 399+) và các nguồn dữ
liệu thật đã có sẵn trong framework này. `ios-orchestrator` dùng đúng bảng này khi
gọi Prompt Master ở bước 4.5 — Prompt Master chỉ có nhiệm vụ VIẾT LẠI cho súc tích,
không được tự bịa nội dung field.

| Field của Template M | Nguồn lấy dữ liệu trong framework | Ghi chú |
|---|---|---|
| `## Objective` | 1 dòng task trong "Parallelization Plan" ứng với agent này | Nguyên văn, không diễn giải thêm |
| `## Context` | `.claude/agent-memory/architecture-snapshot.md` | Chỉ phần liên quan module agent sẽ đụng vào |
| `## Target State` | Gate tương ứng trong `.claude/gates/registry.json` (26 gates — v26; `bash scripts/gate-run.sh --list`; trước đó tài liệu này ghi "Quality Gate tương ứng trong PRD" nhưng không có Quality Gate section nào trong PRD template — Quality Gates là 1 file cố định của framework, dùng chung cho mọi app, không sinh từ PRD. Riêng GATE 13/14 của file đó tự trỏ tiếp sang `.claude/context/ux-behavior.md`/`interaction.md` nếu cần chi tiết theo PRD) | VD: agent Security → GATE 5 (Security) |
| `## Scope` — Work only in | Danh sách file trong khối "Agent Assignments" (mục 4 Conflict Prevention) | Đúng bằng "claimed files" đã log |
| `## Scope` — Do NOT touch | Mọi file KHÔNG nằm trong claimed files + `.env`, `*.xcconfig`, `Package.resolved` | Cố định, luôn thêm dù task là gì |
| `## Constraints` | `.claude/agent-memory/api-contracts.md` + `.claude/agent-memory/team-preferences.md` + TECH RULES trong `CLAUDE.md` | 3 nguồn gộp lại, không thêm gì khác |
| `## Acceptance Criteria` | Checklist con của đúng Gate ở dòng Target State, lấy từ `.claude/gates/registry.json` (`pass` field) + prose trong `ux-hig-enforcement.md` | Copy nguyên checkbox, không viết lại |
| `## Stop Conditions` | Cố định 4 dòng mặc định (xem dưới) + mọi rủi ro được gắn cờ trong `.claude/agent-memory/known-issues.md` liên quan module này | |
| `## Progress` | Format: `[task_id] → ✅ [việc đã làm] + timestamp` | Giống hệt GO_PROTOCOL bước 4g — ghi vào PROGRESS.md, không phải format riêng |
| `## Session Strategy` | Luôn là `New session` (mỗi sub-agent chạy trên worktree riêng) trừ khi agent đang resume một worktree bị gián đoạn → khi đó `Continue` | |

## Stop Conditions mặc định (áp dụng mọi brief, không cần Prompt Master sinh lại)

```
Stop and ask before:
- Deleting any file
- Adding any dependency (Package.swift, Podfile, SPM)
- Modifying database/SwiftData schema or migrations
- Touching anything outside Scope
- Any change conflicting with .claude/agent-memory/project-decisions.md
```

## Ví dụ đầu ra hoàn chỉnh — agent `@security-reviewer` cho CoinTrack

```
## Objective
Audit và khắc phục lưu trữ API key CoinTrack đang nằm trong UserDefaults thay vì
Keychain (task từ Parallelization Plan, Group "audit").

## Context
architecture-snapshot.md: CoinTrack dùng KeychainService protocol nhưng
PriceFeedManager.swift hiện đang inject trực tiếp UserDefaults cho API key thay vì
qua KeychainService — lệch với phần còn lại của codebase.

## Target State
Đạt FW-5 (Security) trong `.claude/gates/registry.json` — mục "Không có secret nào lưu ngoài Keychain".

## Scope
- Work only in: Sources/CoinTrack/Data/Network/PriceFeedManager.swift,
  Sources/CoinTrack/Security/
- Do NOT touch: .env, *.xcconfig, Package.resolved, mọi file ngoài danh sách trên

## Constraints
- api-contracts.md: PriceFeedManager interface không được đổi chữ ký public
- team-preferences.md: dùng KeychainService protocol đã có, không tạo wrapper mới
- CLAUDE.md TECH RULES: Swift 6.0 strict concurrency, không force-unwrap

## Acceptance Criteria
- [ ] API key không còn trong UserDefaults ở bất kỳ file nào
- [ ] PriceFeedManager inject qua KeychainService protocol
- [ ] 0 warning Swift 6 concurrency sau khi sửa

## Stop Conditions
Stop and ask before:
- Deleting any file
- Adding any dependency
- Modifying database/SwiftData schema or migrations
- Touching anything outside Scope
- Any change conflicting with project-decisions.md

## Progress
security-audit-01 → ✅ [việc đã làm] + timestamp   (ghi vào PROGRESS.md)

## Session Strategy
New session
```
