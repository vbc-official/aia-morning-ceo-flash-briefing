#!/usr/bin/env python3
"""Python runner and input validator for aia-morning-ceo-flash-briefing."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "455",
  "slug": "aia-morning-ceo-flash-briefing",
  "title": "Tự động tổng hợp báo cáo nhanh doanh thu - đơn hàng mỗi sáng cho CEO",
  "description": "Thiết kế luồng tự động tổng hợp số liệu doanh thu, đơn hàng, tồn kho cảnh báo, dòng tiền và hiệu quả quảng cáo từ POS/ERP/Sàn TMĐT vào 7h30 sáng hằng ngày, tính sẵn biến động WoW/MoM và gửi bản tin ngắn gọn cho CEO qua Telegram/Zalo/Slack.",
  "category": "AI Agent, Tự động hóa & BI Dữ liệu",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Nguồn dữ liệu bán hàng & Chi phí",
      "detail": "API/Database từ POS, ERP, Haravan/Sapo, Sàn TMĐT, tài khoản quảng cáo và số dư ngân hàng/công nợ."
    },
    {
      "field": "Định nghĩa chỉ số chuẩn của công ty",
      "detail": "Cách tính Doanh thu thuần, Giá trị đơn trung bình (AOV), Tỷ lệ hủy/hoàn và Mục tiêu tháng (Target)."
    },
    {
      "field": "Kênh & Thời điểm nhận tin",
      "detail": "Telegram/Slack/Zalo/Email, danh sách người nhận và khung giờ cố định (ví dụ 07:30 sáng mỗi ngày)."
    },
    {
      "field": "Ngưỡng cảnh báo ngoại lệ",
      "detail": "Mức sụt giảm doanh thu cần bôi đỏ (ví dụ < -20% so với trung bình 7 ngày) hoặc ngưỡng tồn kho an toàn."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Đồng bộ dữ liệu ngày hôm qua theo múi giờ chuẩn UTC+7",
      "actions": [
        "Lên lịch chạy lúc 06:45 sáng lấy dữ liệu từ 00:00:00 đến 23:59:59 ngày T-1 theo đúng múi giờ Việt Nam (UTC+7).",
        "Kiểm tra tính toàn vẹn dữ liệu (Data Freshness Check): xác nhận tất cả các nguồn chính đều đã cập nhật xong trước khi tổng hợp."
      ]
    },
    {
      "stepTitle": "Tính toán chỉ số cốt lõi và tỷ lệ so sánh đa chiều",
      "actions": [
        "Tính bằng code/SQL các chỉ số: Doanh thu thuần, Số đơn thành công/hủy, AOV, Chi phí Ads/Doanh thu (CIR), Lũy kế tháng so với Target (%).",
        "So sánh ngày T-1 với cùng ngày tuần trước (WoW) và trung bình 7 ngày gần nhất để loại bỏ nhiễu cuối tuần/ngày thường."
      ]
    },
    {
      "stepTitle": "Sàng lọc điểm bất thường và Top SKU cần chú ý",
      "actions": [
        "Trích xuất Top 3 sản phẩm/chi nhánh tăng trưởng tốt nhất và Top 3 điểm sụt giảm hoặc SKU sắp hết hàng (< 5 ngày bán).",
        "Đánh dấu cờ cảnh báo nếu tỷ lệ hủy đơn hoặc chi phí quảng cáo trên doanh thu vượt ngưỡng an toàn."
      ]
    },
    {
      "stepTitle": "Định dạng bản tin điều hành súc tích (không dùng AI bịa số)",
      "actions": [
        "Đổ các con số đã tính bằng SQL/Code vào mẫu bản tin cố định (Template); nếu dùng LLM viết 2-3 câu nhận xét thì chỉ truyền JSON số đã tính sẵn và kiểm tra chéo.",
        "Trình bày rõ ràng bằng emoji trạng thái, phân tách các khối: Tổng quan doanh thu - Kênh bán - Cảnh báo - Tiến độ mục tiêu tháng."
      ]
    },
    {
      "stepTitle": "Gửi tin đúng giờ và xử lý dự phòng khi nguồn lỗi",
      "actions": [
        "Gửi bản tin vào 07:30 sáng tới nhóm CEO/Quản lý; lưu bản sao vào bảng lịch sử báo cáo để tra cứu lại.",
        "Nếu một nguồn dữ liệu bị lỗi API lúc 06:45, tự động retry 3 lần và nếu vẫn lỗi thì ghi chú rõ '[Nguồn X đang trễ dữ liệu]' thay vì báo cáo bằng 0."
      ]
    }
  ],
  "rules": [
    "Tiến độ mục tiêu tháng (%) = (Doanh_thu_luy_ke_thang / Muc_tieu_thang) * 100 so với Tiến độ thời gian (%) = (So_ngay_da_qua / Tong_so_ngay_thang) * 100.",
    "Tỷ lệ chi phí quảng cáo (CIR) = (Tong_chi_phi_Ads / Doanh_thu_thuan) * 100.",
    "Nguyên tắc Zero-LLM-Math: Mọi phép cộng, trừ, chia phần trăm bắt buộc thực hiện bằng SQL/Code, tuyệt đối không giao cho LLM tự tính."
  ],
  "pitfalls": [
    "Lệch múi giờ UTC khiến doanh thu từ 00:00 đến 07:00 sáng bị nhảy sang ngày hôm trước hoặc hôm sau.",
    "Tính nhầm đơn đã hủy hoặc đơn nháp vào doanh thu khiến số báo cáo buổi sáng cao hơn thực tế kế toán chốt cuối tháng.",
    "Báo cáo quá dài (hơn 100 dòng số liệu) khiến CEO lười đọc và bỏ qua cảnh báo quan trọng."
  ],
  "checklist": [
    "Bảng định nghĩa công thức KPI chuẩn (Data Dictionary) thống nhất giữa Kế toán và Kinh doanh.",
    "Script SQL/Code tổng hợp số liệu T-1 kèm kiểm tra Data Freshness Gate.",
    "Mẫu bản tin Telegram/Slack/Email ngắn gọn đọc trong dưới 60 giây.",
    "Cơ chế cảnh báo khi có nguồn dữ liệu bị lỗi đồng bộ."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
