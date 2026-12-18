---
name: aia-morning-ceo-flash-briefing
description: >-
  Kích hoạt khi: CEO và Ban điều hành phải chờ đến trưa hoặc cuối tuần mới có báo cáo doanh thu hôm qua do nhân viên phải xuất nhiều file Excel thủ công. Thiết kế luồng tự động tổng hợp số liệu doanh thu, đơn hàng, tồn kho cảnh báo, dòng tiền và hiệu quả quảng cáo từ POS/ERP/Sàn TMĐT vào 7h30 sáng hằng ngày, tính sẵn biến động WoW/MoM và gửi bản tin ngắn gọn cho CEO qua Telegram/Zalo/Slack. Đầu ra: Bảng định nghĩa công thức KPI chuẩn (Data Dictionary) thống nhất giữa Kế toán và Kinh doanh.
---

# Tự động tổng hợp báo cáo nhanh doanh thu - đơn hàng mỗi sáng cho CEO

> **Nhóm chuyên môn:** AI Agent, Tự động hóa & BI Dữ liệu | **Repository:** `vbc-official/aia-morning-ceo-flash-briefing`

## 1. Khi nào kích hoạt
- CEO và Ban điều hành phải chờ đến trưa hoặc cuối tuần mới có báo cáo doanh thu hôm qua do nhân viên phải xuất nhiều file Excel thủ công.
- Dữ liệu bán hàng nằm phân tán ở nhiều nguồn (POS cửa hàng, Shopee/TikTok Shop, Website, Quảng cáo Meta/Google) cần gom về một bức tranh nhất quán.
- Cần phát hiện sớm ngày hôm qua bị tụt doanh thu, tăng tỷ lệ hủy đơn hoặc hết hàng các SKU chủ lực ngay đầu ngày làm việc.

## 2. Căn cứ pháp lý & Chuẩn nghiệp vụ
- Nguyên tắc quản trị điều hành theo ngoại lệ (Management by Exception): bản tin sáng chỉ dài dưới 1 trang màn hình điện thoại, ưu tiên số liệu so sánh và điểm bất thường.
- Chuẩn nhất quán định nghĩa doanh thu (Gross GMV vs Net Revenue sau chiết khấu/hủy đơn) và múi giờ chốt ngày (Asia/Ho_Chi_Minh UTC+7).
- Nguyên tắc kiểm soát chất lượng dữ liệu trước khi gửi (Data Freshness Gate): không gửi số liệu thiếu do job đồng bộ đêm qua bị lỗi.

## 3. Dữ liệu đầu vào cần thu thập
| Thông tin cần có | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Nguồn dữ liệu bán hàng & Chi phí** | API/Database từ POS, ERP, Haravan/Sapo, Sàn TMĐT, tài khoản quảng cáo và số dư ngân hàng/công nợ. |
| **Định nghĩa chỉ số chuẩn của công ty** | Cách tính Doanh thu thuần, Giá trị đơn trung bình (AOV), Tỷ lệ hủy/hoàn và Mục tiêu tháng (Target). |
| **Kênh & Thời điểm nhận tin** | Telegram/Slack/Zalo/Email, danh sách người nhận và khung giờ cố định (ví dụ 07:30 sáng mỗi ngày). |
| **Ngưỡng cảnh báo ngoại lệ** | Mức sụt giảm doanh thu cần bôi đỏ (ví dụ < -20% so với trung bình 7 ngày) hoặc ngưỡng tồn kho an toàn. |

## 4. Quy trình thực hiện từng bước
### Bước 1: Đồng bộ dữ liệu ngày hôm qua theo múi giờ chuẩn UTC+7
  - Lên lịch chạy lúc 06:45 sáng lấy dữ liệu từ 00:00:00 đến 23:59:59 ngày T-1 theo đúng múi giờ Việt Nam (UTC+7).
  - Kiểm tra tính toàn vẹn dữ liệu (Data Freshness Check): xác nhận tất cả các nguồn chính đều đã cập nhật xong trước khi tổng hợp.

### Bước 2: Tính toán chỉ số cốt lõi và tỷ lệ so sánh đa chiều
  - Tính bằng code/SQL các chỉ số: Doanh thu thuần, Số đơn thành công/hủy, AOV, Chi phí Ads/Doanh thu (CIR), Lũy kế tháng so với Target (%).
  - So sánh ngày T-1 với cùng ngày tuần trước (WoW) và trung bình 7 ngày gần nhất để loại bỏ nhiễu cuối tuần/ngày thường.

### Bước 3: Sàng lọc điểm bất thường và Top SKU cần chú ý
  - Trích xuất Top 3 sản phẩm/chi nhánh tăng trưởng tốt nhất và Top 3 điểm sụt giảm hoặc SKU sắp hết hàng (< 5 ngày bán).
  - Đánh dấu cờ cảnh báo nếu tỷ lệ hủy đơn hoặc chi phí quảng cáo trên doanh thu vượt ngưỡng an toàn.

### Bước 4: Định dạng bản tin điều hành súc tích (không dùng AI bịa số)
  - Đổ các con số đã tính bằng SQL/Code vào mẫu bản tin cố định (Template); nếu dùng LLM viết 2-3 câu nhận xét thì chỉ truyền JSON số đã tính sẵn và kiểm tra chéo.
  - Trình bày rõ ràng bằng emoji trạng thái, phân tách các khối: Tổng quan doanh thu - Kênh bán - Cảnh báo - Tiến độ mục tiêu tháng.

### Bước 5: Gửi tin đúng giờ và xử lý dự phòng khi nguồn lỗi
  - Gửi bản tin vào 07:30 sáng tới nhóm CEO/Quản lý; lưu bản sao vào bảng lịch sử báo cáo để tra cứu lại.
  - Nếu một nguồn dữ liệu bị lỗi API lúc 06:45, tự động retry 3 lần và nếu vẫn lỗi thì ghi chú rõ '[Nguồn X đang trễ dữ liệu]' thay vì báo cáo bằng 0.

## 5. Công thức & Quy tắc kiểm soát
- Tiến độ mục tiêu tháng (%) = (Doanh_thu_luy_ke_thang / Muc_tieu_thang) * 100 so với Tiến độ thời gian (%) = (So_ngay_da_qua / Tong_so_ngay_thang) * 100.
- Tỷ lệ chi phí quảng cáo (CIR) = (Tong_chi_phi_Ads / Doanh_thu_thuan) * 100.
- Nguyên tắc Zero-LLM-Math: Mọi phép cộng, trừ, chia phần trăm bắt buộc thực hiện bằng SQL/Code, tuyệt đối không giao cho LLM tự tính.

## 6. Lỗi thường gặp & Checklist nghiệm thu
### Lỗi thực tế cần tránh
- [!] Lệch múi giờ UTC khiến doanh thu từ 00:00 đến 07:00 sáng bị nhảy sang ngày hôm trước hoặc hôm sau.
- [!] Tính nhầm đơn đã hủy hoặc đơn nháp vào doanh thu khiến số báo cáo buổi sáng cao hơn thực tế kế toán chốt cuối tháng.
- [!] Báo cáo quá dài (hơn 100 dòng số liệu) khiến CEO lười đọc và bỏ qua cảnh báo quan trọng.

### Checklist đầu ra bắt buộc
- [ ] Bảng định nghĩa công thức KPI chuẩn (Data Dictionary) thống nhất giữa Kế toán và Kinh doanh.
- [ ] Script SQL/Code tổng hợp số liệu T-1 kèm kiểm tra Data Freshness Gate.
- [ ] Mẫu bản tin Telegram/Slack/Email ngắn gọn đọc trong dưới 60 giây.
- [ ] Cơ chế cảnh báo khi có nguồn dữ liệu bị lỗi đồng bộ.
