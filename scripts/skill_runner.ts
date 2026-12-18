import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
