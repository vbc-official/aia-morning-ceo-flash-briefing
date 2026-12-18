#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="455"
SKILL_SLUG="aia-morning-ceo-flash-briefing"
REPO_URL="https://github.com/vbc-official/aia-morning-ceo-flash-briefing.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Nguồn dữ liệu bán hàng & Chi phí" "API/Database từ POS, ERP, Haravan/Sapo, Sàn TMĐT, tài khoản quảng cáo và số dư ngân hàng/công nợ."
  printf '  - %s: %s\n' "Định nghĩa chỉ số chuẩn của công ty" "Cách tính Doanh thu thuần, Giá trị đơn trung bình (AOV), Tỷ lệ hủy/hoàn và Mục tiêu tháng (Target)."
  printf '  - %s: %s\n' "Kênh & Thời điểm nhận tin" "Telegram/Slack/Zalo/Email, danh sách người nhận và khung giờ cố định (ví dụ 07:30 sáng mỗi ngày)."
  printf '  - %s: %s\n' "Ngưỡng cảnh báo ngoại lệ" "Mức sụt giảm doanh thu cần bôi đỏ (ví dụ < -20% so với trung bình 7 ngày) hoặc ngưỡng tồn kho an toàn."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Bảng định nghĩa công thức KPI chuẩn (Data Dictionary) thống nhất giữa Kế toán và Kinh doanh."
  printf '%s\n' "2. [ ] Script SQL/Code tổng hợp số liệu T-1 kèm kiểm tra Data Freshness Gate."
  printf '%s\n' "3. [ ] Mẫu bản tin Telegram/Slack/Email ngắn gọn đọc trong dưới 60 giây."
  printf '%s\n' "4. [ ] Cơ chế cảnh báo khi có nguồn dữ liệu bị lỗi đồng bộ."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
