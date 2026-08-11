#!/bin/bash
# uikit-inventory.sh — iOS Claude Code Framework v26.7
# Quét (read-only) toàn bộ UIViewController/UIView/UITableViewCell... subclass
# trong project, ước lượng độ phức tạp và thứ tự migrate hợp lý (leaf-first).
# Dùng bởi command /migrate-uikit-swiftui, chạy được độc lập.
#
# Dùng: bash scripts/uikit-inventory.sh   (chạy tại root repo)

set -uo pipefail

echo "════════════════════════════════════════════════════════════════"
echo " UIKit Inventory — $(date '+%Y-%m-%d %H:%M:%S')"
echo "════════════════════════════════════════════════════════════════"

SWIFT_GLOB="--include=*.swift"

echo ""
echo "── UIViewController subclass (ứng viên migrate chính) ───────────"
grep -rln $SWIFT_GLOB -E "class +[A-Za-z0-9_]+ *: *[A-Za-z0-9_.]*UIViewController" . 2>/dev/null | while read -r f; do
  LINES=$(wc -l < "$f" | tr -d ' ')
  SEGUES=$(grep -c "prepare(for segue\|performSegue" "$f" 2>/dev/null)
  DELEGATES=$(grep -c "UITableViewDelegate\|UITableViewDataSource\|UICollectionViewDelegate\|UICollectionViewDataSource" "$f" 2>/dev/null)
  XIB=$(basename "$f" .swift)
  HAS_XIB=$([ -f "${f%.swift}.xib" ] && echo "yes" || echo "no")
  printf "%6s dòng | segue:%s delegate-conform:%s xib:%-3s | %s\n" "$LINES" "$SEGUES" "$DELEGATES" "$HAS_XIB" "$f"
done | sort -n

echo ""
echo "── UIView subclass tuỳ biến (component dùng lại — nên migrate trước) ──"
grep -rln $SWIFT_GLOB -E "class +[A-Za-z0-9_]+ *: *[A-Za-z0-9_.]*UIView\b" . 2>/dev/null | while read -r f; do
  LINES=$(wc -l < "$f" | tr -d ' ')
  printf "%6s dòng | %s\n" "$LINES" "$f"
done | sort -n

echo ""
echo "── UITableViewCell / UICollectionViewCell tuỳ biến ──────────────"
grep -rln $SWIFT_GLOB -E "class +[A-Za-z0-9_]+ *: *[A-Za-z0-9_.]*(UITableViewCell|UICollectionViewCell)" . 2>/dev/null

echo ""
echo "── Storyboard / XIB còn tồn tại ─────────────────────────────────"
find . -name "*.storyboard" -o -name "*.xib" 2>/dev/null | grep -v "/.build/\|/Pods/"

echo ""
echo "── Dấu hiệu 'khó migrate / nên giữ UIKit vĩnh viễn' ─────────────"
echo "(SDK/API chỉ có UIKit, custom drawing phức tạp — xem SKILL.md để quyết định)"
for pat in "import ARKit" "import RealityKit" "import PDFKit" "import MapKit" \
           "CAShapeLayer\|CAGradientLayer\|CADisplayLink" "WKWebView" \
           "UICollectionViewCompositionalLayout"; do
  C=$(grep -rl -- "$pat" $SWIFT_GLOB . 2>/dev/null | wc -l | tr -d ' ')
  printf "  %-42s → %s file(s)\n" "$pat" "$C"
done

echo ""
echo "── Delegate/DataSource pattern cần chuyển sang closure/binding ──"
grep -rl "protocol.*Delegate" $SWIFT_GLOB . 2>/dev/null | wc -l | xargs echo "Protocol *Delegate tự định nghĩa:"

echo ""
echo "── Navigation qua storyboard segue (cần chuyển sang NavigationStack) ──"
grep -rn "performSegue(withIdentifier" $SWIFT_GLOB . 2>/dev/null | wc -l | xargs echo "Số lời gọi performSegue:"

echo ""
echo "════════════════════════════════════════════════════════════════"
echo " Gợi ý thứ tự migrate: UIView tuỳ biến (component) → Cell → màn"
echo " hình lá (không segue) → màn hình có segue/điều hướng phức tạp."
echo " Đưa output này cho skill migrate-uikit-swiftui để lên kế hoạch."
echo "════════════════════════════════════════════════════════════════"
