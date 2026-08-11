#!/bin/bash
# audit-existing-codebase.sh — iOS Claude Code Framework v26.7
# Quét (read-only, không sửa gì) một project iOS có sẵn/đang xây dở, in ra
# báo cáo có cấu trúc để command /onboard-existing dùng làm bằng chứng khi
# tạo lại PROJECT_CONTEXT.md / PROGRESS.md / CHECKPOINT.md cho project đó.
#
# Dùng: bash scripts/audit-existing-codebase.sh   (chạy tại root repo)

set -uo pipefail

echo "════════════════════════════════════════════════════════════════"
echo " iOS Codebase Audit — $(date '+%Y-%m-%d %H:%M:%S')"
echo "════════════════════════════════════════════════════════════════"

count_files () {
  find . -name "$1" -not -path "*/.build/*" -not -path "*/DerivedData/*" \
    -not -path "*/Pods/*" -not -path "*/build/*" 2>/dev/null | wc -l | tr -d ' '
}

grep_file_count () {
  grep -rl -- "$1" --include="*.swift" . 2>/dev/null | wc -l | tr -d ' '
}

echo ""
echo "── Quy mô codebase ──────────────────────────────────────────────"
SWIFT_FILES=$(count_files "*.swift")
echo "Tổng số file .swift: $SWIFT_FILES"
if [ "$SWIFT_FILES" -lt 10 ]; then
  echo "⚠️  Rất ít file Swift — có thể đây là project gần như trống, cân nhắc"
  echo "    dùng skill init-prd (bắt đầu mới) thay vì onboard-existing."
fi

echo ""
echo "── Cấu trúc thư mục cấp cao ─────────────────────────────────────"
find . -maxdepth 2 -type d \
  -not -path "*/.git*" -not -path "*/.build*" -not -path "*/DerivedData*" \
  -not -path "*/Pods*" -not -path "*/build*" -not -path "*/node_modules*" \
  | sort

echo ""
echo "── UI framework đang dùng ───────────────────────────────────────"
SWIFTUI=$(grep_file_count "import SwiftUI")
UIKIT=$(grep_file_count "import UIKit")
echo "File import SwiftUI : $SWIFTUI"
echo "File import UIKit    : $UIKIT"

echo ""
echo "── Phong cách concurrency ───────────────────────────────────────"
ASYNC=$(grep_file_count "async func\|await ")
COMPLETION=$(grep_file_count "completion: @escaping")
COMBINE=$(grep_file_count "import Combine")
echo "File dùng async/await          : $ASYNC"
echo "File dùng completion-handler    : $COMPLETION"
echo "File dùng Combine                : $COMBINE"

echo ""
echo "── Test coverage (tín hiệu thô) ─────────────────────────────────"
TEST_FILES=$(count_files "*Tests.swift")
echo "Số file test (*Tests.swift): $TEST_FILES"

echo ""
echo "── Tài liệu / PRD / framework state đã có sẵn ───────────────────"
find . -maxdepth 3 \( -iname "*PRD*" -o -iname "PROJECT_CONTEXT.md" \
  -o -iname "PROGRESS.md" -o -iname "CHECKPOINT.md" \) \
  -not -path "*/.git*" 2>/dev/null

echo ""
echo "── CI hiện có ────────────────────────────────────────────────────"
if [ -d ".github/workflows" ]; then
  echo "Đã có GitHub Actions:"
  ls .github/workflows/
else
  echo "Chưa có .github/workflows"
fi

echo ""
echo "── Quét forbidden pattern (xem rules/swift-forbidden.md) ────────"
for pat in "foregroundColor(" "cornerRadius(" ": ObservableObject" \
           "NavigationView(" "AnyView(" "NSLocalizedString(" \
           "DispatchQueue.main.async"; do
  C=$(grep_file_count -- "$pat")
  printf "  %-32s → %s file(s)\n" "$pat" "$C"
done

echo ""
echo "── Ghi chú kỹ thuật còn tồn đọng ────────────────────────────────"
TODO_COUNT=$(grep -rn "// TODO\|// FIXME" --include="*.swift" . 2>/dev/null | wc -l | tr -d ' ')
echo "Tổng số // TODO và // FIXME: $TODO_COUNT"

echo ""
echo "── Lịch sử git ───────────────────────────────────────────────────"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  COMMITS=$(git log --oneline 2>/dev/null | wc -l | tr -d ' ')
  echo "Số commit: $COMMITS"
  echo "Commit gần nhất:"
  git log -1 --format="  %h %ad %s" --date=short 2>/dev/null
else
  echo "Chưa phải git repo (hoặc chưa init)"
fi

echo ""
echo "── SwiftLint (nếu có cài) ───────────────────────────────────────"
if command -v swiftlint >/dev/null 2>&1; then
  swiftlint lint --quiet 2>/dev/null | wc -l | xargs echo "Số vi phạm SwiftLint hiện tại:"
else
  echo "swiftlint chưa được cài — bỏ qua bước này"
fi

echo ""
echo "════════════════════════════════════════════════════════════════"
echo " Kết thúc audit — đưa toàn bộ output này cho skill onboard-existing"
echo "════════════════════════════════════════════════════════════════"
