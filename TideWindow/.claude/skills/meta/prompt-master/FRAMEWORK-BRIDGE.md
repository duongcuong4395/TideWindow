# Framework Bridge — Prompt Master × iOS-Claude-Code-Framework-v24.0-OPTIMAL

Tài liệu này KHÔNG phải một phần của skill gốc (nidhinjs/prompt-master). Đây là lớp
cầu nối do framework này tự thêm vào, mô tả 5 điểm hook nơi Prompt Master được gọi
tự động bên trong framework — độc lập với cách dùng thủ công `/prompt-master` của
người dùng.

---

## Nguyên tắc chung

Framework này đã có sẵn một "Memory Block" thực sự dưới dạng `.claude/agent-memory/`:

| File agent-memory | Vai trò |
|---|---|
| `project-decisions.md` | Quyết định kiến trúc đã chốt |
| `architecture-snapshot.md` | Bản đồ module hiện tại |
| `api-contracts.md` | Hợp đồng API mọi agent phải tuân theo |
| `known-issues.md` | Lỗi đã biết, tránh lặp lại |
| `team-preferences.md` | Quy ước team đã chốt |

Khi bất kỳ hook nào dưới đây gọi Prompt Master, nội dung 5 file trên **chính là**
nguồn cho khối `## Memory (Carry Forward)` mà Prompt Master tạo ra — không cần nhập
tay, không cần hỏi lại người dùng.

---

## Hook 1 — `ios-orchestrator` sinh delegation brief cho sub-agent

**Vị trí:** `.claude/agents/ios-orchestrator.md`, mục "5. Merge Orchestration" /
ngay trước khi tạo khối "Agent Assignments".

**Khi nào kích hoạt:** mỗi khi orchestrator chuẩn bị giao một workstream song song
cho 1 specialist agent (VD: `@security-reviewer`, `@ui-reviewer`).

**Việc cần làm:**
1. Đọc `project-decisions.md` + `api-contracts.md` + `architecture-snapshot.md`
2. Gọi Prompt Master với target = "Claude Code sub-agent", memory = nội dung 3 file
   trên, task = mô tả workstream
3. Dùng output (Scope / Stop Conditions / Done When) thay cho dòng brief tự do hiện
   tại trong khối "Agent Assignments"

**Vì sao cần:** hiện tại brief cho mỗi sub-agent do orchestrator tự viết tay, dễ
thiếu Stop Conditions hoặc quên nhắc quyết định kiến trúc đã chốt → sub-agent có thể
đi lệch hướng khi chạy song song trên worktree riêng.

---

## Hook 2 — `/debug` làm rõ bug report mơ hồ

**Vị trí:** `.claude/commands/debug.md`, chèn giữa Step 1 (Gather information) và
Step 2 (Read domain context).

**Khi nào kích hoạt:** khi người dùng mô tả bug bằng 1 câu ngắn, thiếu steps to
reproduce hoặc error message.

**Việc cần làm:** gọi Prompt Master ở chế độ sửa prompt mơ hồ (pattern-fix mode) để
biến mô tả ngắn thành bug report đầy đủ theo đúng 4 mục Step 1 đòi hỏi, trước khi
đưa vào `.claude/skills/quality/ios-debugger-agent/SKILL.md`.

**Vì sao cần:** tránh @ios-debugger-agent phải tự đoán "steps to reproduce", giảm số
lần quay lại hỏi người dùng.

---

## Hook 3 — `/init-prd` nhận ý tưởng thô thay vì PRD chuẩn

**Vị trí:** `.claude/commands/init-prd.md`, ngay trước STEP 0.

**Khi nào kích hoạt:** khi input đưa vào `/init-prd` là một đoạn mô tả ý tưởng ngắn,
không theo cấu trúc PRD_iOS_Ultimate_v6.4 (27 section — Section 0 → Section 26 —
và 14 Quality Gates, G-01 → G-14).

**Việc cần làm:** gọi Prompt Master để cấu trúc lại ý tưởng thô thành input đúng
định dạng mà `/init-prd` parser cần đọc (khớp `config` block machine-readable), rồi
mới chạy STEP 0 như bình thường.

**Vì sao cần:** `/init-prd` parser cần field chính xác; ý tưởng thô dễ khiến STEP 0
tạo PROJECT_CONTEXT.md thiếu field, phải sửa tay sau đó.

---

## Hook 4 — `/release` sinh Metadata + Release Notes đúng tone từng app

**Vị trí:** `.claude/commands/release.md`, Step 4.5 (mới) trước Step 5 (Metadata) và
Step 6 (Release Notes).

**Khi nào kích hoạt:** một lần cho mỗi app — kết quả lưu vào
`.claude/agent-memory/brand-voice-brief.md` và tái sử dụng cho mọi bản release sau
này, chỉ tạo lại khi PRD đổi Product Category / Target Audience / Brand Personality.

**Việc cần làm:**
1. Đọc Product Category, Target Audience, Brand Personality từ `PROJECT_CONTEXT.md`
2. Gọi Prompt Master sinh brief ngắn: audience, 3 tính từ tone, từ cần tránh, 1 câu
   ví dụ đúng tone
3. `memory-manager` lưu vào `brand-voice-brief.md`
4. `asc-metadata-sync` và `asc-whats-new-writer` đọc file này trước khi viết

**Vì sao cần:** 2 skill viết marketing copy hiện có (`asc-metadata-sync`,
`asc-whats-new-writer`) dùng chung 1 bộ guideline tone cố định, không phân biệt
CoinTrack (tài chính, cần tin cậy) với HaHa!/LOLy (giải trí, cần vui nhộn) — dễ ra
copy sai tone cho ít nhất 1 trong nhiều app của bạn.

---

## Hook 5 — `/docs` sinh portfolio assets đúng audience

**Vị trí:** `.claude/commands/docs.md`, Step 5.5 (mới) trước Step 6 (Generate
Portfolio Assets D1→D5).

**Khi nào kích hoạt:** mỗi lần chạy `/docs` (hoặc `/docs --only-portfolio`), chỉ
áp dụng cho 5 file portfolio, KHÔNG áp dụng cho 16 doc kỹ thuật hay 5 diagram (những
file đó không có audience/tone, chỉ cần chính xác).

**Việc cần làm:**
1. Hỏi tối đa 3 câu: vùng ứng tuyển (VN/US/remote), khung seniority muốn thể hiện,
   mục đích chính (đăng LinkedIn ngay hay CV cho 1 job cụ thể)
2. Gọi Prompt Master gộp câu trả lời thành brief ngắn, chèn vào đầu mỗi prompt D1–D5
3. Không được thêm số liệu/claim không có thật — quy tắc "anti-invention" của
   `generate-project-docs/SKILL.md` vẫn áp dụng; Prompt Master chỉ chỉnh audience/tone

**Vì sao cần:** đây là nội dung đọc bởi nhà tuyển dụng thật, không phải tài liệu kỹ
thuật nội bộ — đúng use-case lõi nhất của Prompt Master (audience + tone là 2 trong
9 chiều intent nó trích xuất), và hiện `docs.md` NOTES đã tự thừa nhận cần "review
and fill manually" sau khi generate.

---

## Việc KHÔNG làm

- Không gọi Prompt Master cho các task nhỏ, rõ ràng trong `GO_PROTOCOL` (Section
  EXECUTE_TASK) — mục tiêu của framework là tự động hoá không cần con người can
  thiệp; thêm một bước prompt-engineering vào mỗi task nhỏ sẽ chỉ tốn token không
  cần thiết.
- Không dùng Prompt Master để tự viết lại `PROJECT_CONTEXT.md`, `PROGRESS.md`, hay
  `CHECKPOINT.md` — các file này có schema cố định do framework quản lý, không phải
  đối tượng của prompt engineering.

---

## Công cụ liên quan nhưng KHÔNG phải hook: `/prompt-audit`

5 hook ở trên là Prompt Master chạy **tự động, bên trong** một lệnh/agent khác khi
đang xử lý task của người dùng. `/prompt-audit` (`.claude/commands/prompt-audit.md`)
là một việc khác hẳn: một lệnh **thủ công, read-only**, dùng chính checklist chẩn
đoán của Prompt Master để soi lại *các file prompt của framework* (mọi command,
agent, SKILL.md) — không liên quan gì đến PRD hay bug của người dùng. Chạy nó sau
khi sửa/thêm command hoặc agent, và trước khi cắt version release mới, song song
với `/ci`.
