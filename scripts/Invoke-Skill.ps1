<#
.SYNOPSIS
PowerShell runner for standalone skill repository aia-morning-ceo-flash-briefing.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/aia-morning-ceo-flash-briefing'
)

$ErrorActionPreference = 'Stop'
$SkillId = '455'
$SkillSlug = 'aia-morning-ceo-flash-briefing'
$RepoUrl = 'https://github.com/vbc-official/aia-morning-ceo-flash-briefing.git'

$RequiredInputs = @(
    @{ Field = 'Nguồn dữ liệu bán hàng & Chi phí'; Detail = 'API/Database từ POS, ERP, Haravan/Sapo, Sàn TMĐT, tài khoản quảng cáo và số dư ngân hàng/công nợ.' },
    @{ Field = 'Định nghĩa chỉ số chuẩn của công ty'; Detail = 'Cách tính Doanh thu thuần, Giá trị đơn trung bình (AOV), Tỷ lệ hủy/hoàn và Mục tiêu tháng (Target).' },
    @{ Field = 'Kênh & Thời điểm nhận tin'; Detail = 'Telegram/Slack/Zalo/Email, danh sách người nhận và khung giờ cố định (ví dụ 07:30 sáng mỗi ngày).' },
    @{ Field = 'Ngưỡng cảnh báo ngoại lệ'; Detail = 'Mức sụt giảm doanh thu cần bôi đỏ (ví dụ < -20% so với trung bình 7 ngày) hoặc ngưỡng tồn kho an toàn.' }
)
$Checklist = @(
    'Bảng định nghĩa công thức KPI chuẩn (Data Dictionary) thống nhất giữa Kế toán và Kinh doanh.',
    'Script SQL/Code tổng hợp số liệu T-1 kèm kiểm tra Data Freshness Gate.',
    'Mẫu bản tin Telegram/Slack/Email ngắn gọn đọc trong dưới 60 giây.',
    'Cơ chế cảnh báo khi có nguồn dữ liệu bị lỗi đồng bộ.'
)

$WorkflowSteps = @(
    @{ Step = 'Đồng bộ dữ liệu ngày hôm qua theo múi giờ chuẩn UTC+7'; Actions = @('Lên lịch chạy lúc 06:45 sáng lấy dữ liệu từ 00:00:00 đến 23:59:59 ngày T-1 theo đúng múi giờ Việt Nam (UTC+7).', 'Kiểm tra tính toàn vẹn dữ liệu (Data Freshness Check): xác nhận tất cả các nguồn chính đều đã cập nhật xong trước khi tổng hợp.') },
    @{ Step = 'Tính toán chỉ số cốt lõi và tỷ lệ so sánh đa chiều'; Actions = @('Tính bằng code/SQL các chỉ số: Doanh thu thuần, Số đơn thành công/hủy, AOV, Chi phí Ads/Doanh thu (CIR), Lũy kế tháng so với Target (%).', 'So sánh ngày T-1 với cùng ngày tuần trước (WoW) và trung bình 7 ngày gần nhất để loại bỏ nhiễu cuối tuần/ngày thường.') },
    @{ Step = 'Sàng lọc điểm bất thường và Top SKU cần chú ý'; Actions = @('Trích xuất Top 3 sản phẩm/chi nhánh tăng trưởng tốt nhất và Top 3 điểm sụt giảm hoặc SKU sắp hết hàng (< 5 ngày bán).', 'Đánh dấu cờ cảnh báo nếu tỷ lệ hủy đơn hoặc chi phí quảng cáo trên doanh thu vượt ngưỡng an toàn.') },
    @{ Step = 'Định dạng bản tin điều hành súc tích (không dùng AI bịa số)'; Actions = @('Đổ các con số đã tính bằng SQL/Code vào mẫu bản tin cố định (Template); nếu dùng LLM viết 2-3 câu nhận xét thì chỉ truyền JSON số đã tính sẵn và kiểm tra chéo.', 'Trình bày rõ ràng bằng emoji trạng thái, phân tách các khối: Tổng quan doanh thu - Kênh bán - Cảnh báo - Tiến độ mục tiêu tháng.') },
    @{ Step = 'Gửi tin đúng giờ và xử lý dự phòng khi nguồn lỗi'; Actions = @('Gửi bản tin vào 07:30 sáng tới nhóm CEO/Quản lý; lưu bản sao vào bảng lịch sử báo cáo để tra cứu lại.', 'Nếu một nguồn dữ liệu bị lỗi API lúc 06:45, tự động retry 3 lần và nếu vẫn lỗi thì ghi chú rõ ''[Nguồn X đang trễ dữ liệu]'' thay vì báo cáo bằng 0.') }
)
$Rules = @(
    'Tiến độ mục tiêu tháng (%) = (Doanh_thu_luy_ke_thang / Muc_tieu_thang) * 100 so với Tiến độ thời gian (%) = (So_ngay_da_qua / Tong_so_ngay_thang) * 100.',
    'Tỷ lệ chi phí quảng cáo (CIR) = (Tong_chi_phi_Ads / Doanh_thu_thuan) * 100.',
    'Nguyên tắc Zero-LLM-Math: Mọi phép cộng, trừ, chia phần trăm bắt buộc thực hiện bằng SQL/Code, tuyệt đối không giao cho LLM tự tính.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Tự động tổng hợp báo cáo nhanh doanh thu - đơn hàng mỗi sáng cho CEO'
            Category = 'AI Agent, Tự động hóa & BI Dữ liệu'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
