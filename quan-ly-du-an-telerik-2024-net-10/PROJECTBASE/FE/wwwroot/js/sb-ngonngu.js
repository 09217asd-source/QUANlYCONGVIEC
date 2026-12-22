/* ===========================================================================================
   sb-ngonngu.js — Nhiều nước Đợt N2 (14/12/2026): giao diện tiếng Anh (English) — CHUẨN BỊ, làm dần theo màn.
   Thiết kế: DOCUMENTS/CongViec/ThietKe_NhieuNuoc_MuiGio_NgonNgu_14-12.md (chủ dự án «chỉ chuẩn bị» → N0 + N2).
   - Chọn ở menu tài khoản › «Ngôn ngữ» (Tiếng Việt / English) — nhớ THEO TÀI KHOẢN (HT_CAIDAT_VUNG.NgonNgu, N0) + bản sao localStorage «sb_ngonngu»;
     đơn vị có thể đặt mặc định (quản trị, sp_HT_CaiDatVung) — tài khoản tự chọn thắng.
   - Tiếng Việt (mặc định): tệp này không làm gì.
   - English: dịch NHÃN GIAO DIỆN trùng KHỚP NGUYÊN VĂN trong từ điển (chữ trong thẻ, title, placeholder, aria-label),
     theo dõi phần vẽ thêm (MutationObserver). KHÔNG dịch dữ liệu: bỏ qua ô nhập, ô lưới dữ liệu (tbody), [data-no-dich].
     Không có trong từ điển → giữ tiếng Việt (không vỡ màn). GIỮ Kendo culture vi-VN (ngày dd/MM/yyyy, số 1.234,5) vì nhiều chỗ đọc ngày theo culture.
   - Code mới: sbT("Chuỗi tiếng Việt") trả bản dịch khi đang English.
   - Từ điển hiện có: khung chung + Quản lý công việc (Phân việc, Việc của tôi, Xử lý nhanh, Hộp tạo việc…). Màn khác bổ sung vào TU.
   =========================================================================================== */
(function (w, d) {
    "use strict";
    var KHOA = "sb_ngonngu";
    function lay() { try { return localStorage.getItem(KHOA) === "en" ? "en" : "vi"; } catch (e) { return "vi"; } }
    var NN = lay();
    w.sbNgonNgu = NN;
    /* 14/12/2026: nhớ THEO TÀI KHOẢN (HT_CAIDAT_VUNG qua /NhatKy/TdsdApi/caidat-vung → BE api/theodoisudung/caidat-vung) + bản sao trên trình duyệt.
       Đổi máy / điện thoại: lần đầu mỗi phiên đọc máy chủ, khác bản trên máy thì áp theo máy chủ (tải lại một lần). */
    var API = "/NhatKy/TdsdApi/caidat-vung";
    function goi(o) {
        return fetch(API, { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(o) })
            .then(function (r) { return r.ok ? r.json() : null; }).then(function (j) { return j && j.IsSuccess ? (j.Data || {}) : null; }).catch(function () { return null; });
    }
    function datMay(v) { try { localStorage.setItem(KHOA, v === "en" ? "en" : "vi"); } catch (e) { } }
    w.sbDatNgonNgu = function (v) {
        v = v === "en" ? "en" : "vi"; datMay(v);
        var xong = function () { try { sessionStorage.setItem("sb_nn_dongbo", "1"); } catch (e) { } location.reload(); };
        goi({ Lenh: "doc" }).then(function (cu) {
            if (!cu) return xong();
            return goi({ Lenh: "luu", DuLieu: JSON.stringify({ Loai: "TK", MuiGio: cu.MuiGioRieng || null, NgonNgu: v }) }).then(xong, xong);
        }, xong);
    };
    (function dongBo() {
        var da = null; try { da = sessionStorage.getItem("sb_nn_dongbo"); } catch (e) { }
        if (da || /\/Account\/Login/i.test(location.pathname)) return;
        try { sessionStorage.setItem("sb_nn_dongbo", "1"); } catch (e) { }
        goi({ Lenh: "doc" }).then(function (kq) {
            if (!kq || !kq.NgonNgu) return;
            var v = kq.NgonNgu === "en" ? "en" : "vi";
            if (v !== NN) { datMay(v); location.reload(); }
        });
    })();

    var TU = {
        /* khung chung */
        "Lưu": "Save", "Huỷ": "Cancel", "Huỷ bỏ": "Cancel", "Đóng": "Close", "đóng": "close", "Sửa": "Edit", "Thêm": "Add", "Xoá": "Delete",
        "Tìm": "Search", "Tìm kiếm": "Search", "Tải lại": "Reload", "Thử lại": "Retry", "Xuất Excel": "Export Excel", "Chọn": "Select",
        "Chọn tất cả": "Select all", "Bỏ chọn": "Clear selection", "Tất cả": "All", "Khác": "Other", "Mới": "New", "Mở": "Open",
        "Xem đầy đủ": "View full", "Đang tải…": "Loading…", "Đang tải": "Loading", "Lỗi": "Error", "Xác nhận": "Confirm", "Gửi": "Send",
        "Ghi chú": "Notes", "Mô tả": "Description", "Trạng thái": "Status", "Thời gian": "Time", "Từ ngày": "From", "Đến ngày": "To",
        "Hôm nay": "Today", "hôm nay": "today", "Ngày mai": "Tomorrow", "Tuần này": "This week", "Tháng này": "This month",
        "Tháng trước": "Last month", "Năm nay": "This year", "Trong 7 ngày": "Next 7 days", "Lịch sử": "History", "Thống kê": "Statistics",
        "Bộ lọc": "Filters", "Bỏ lọc": "Clear filters", "Bỏ lọc ngày": "Clear date filter", "Lọc nhanh": "Quick filter", "Danh sách": "List",
        "Lịch": "Calendar", "Tổng": "Total", "Còn lại": "Remaining", "Còn": "Left", "Người": "Person", "Nhân sự": "Staff", "Dự án": "Project",
        "dự án": "project", "Phím tắt": "Shortcuts", "Chia sẻ": "Share", "Tệp đính kèm": "Attachments", "Bình luận": "Comments", "Trả lời": "Reply",
        "Hoàn tác": "Undo", "Bỏ qua": "Skip", "— không chọn —": "— none —", "Không hạn": "No due date", "Không nhóm": "No grouping",
        "Toàn hệ thống": "Whole system", "Tất cả các dự án": "All projects", "Tất cả nhân sự": "All staff", "Tất cả trạng thái": "All statuses",
        "Chào buổi sáng": "Good morning", "Chào buổi trưa": "Good afternoon", "Chào buổi chiều": "Good afternoon", "Chào buổi tối": "Good evening",
        "Tìm chức năng / bản ghi": "Search features / records", "Chấm công": "Attendance", "Điểm của tôi": "My score", "Dự án của tôi": "My projects",
        /* công việc — danh sách / tab */
        "Công việc": "Tasks", "công việc": "task", "việc": "task(s)", "Việc của tôi": "My tasks", "Việc của tôi còn": "My open tasks",
        "Xử lý nhanh": "Quick actions", "Xử lý công việc": "Process tasks", "Việc đến": "Incoming", "Theo dõi": "Following", "Tôi giao": "Assigned by me",
        "Tôi thực hiện": "Assigned to me", "Tôi kiểm tra": "I review", "Chờ tôi xác nhận": "Awaiting my confirmation", "Chờ tôi duyệt": "Awaiting my approval",
        "Chờ tôi duyệt:": "Awaiting my approval:", "Chờ xác nhận": "Awaiting confirmation", "Chờ duyệt": "Pending approval", "Quá hạn": "Overdue",
        "Việc quá hạn": "Overdue tasks", "Sắp hạn": "Due soon", "Đến hạn hôm nay": "Due today", "Đến hạn tuần này": "Due this week",
        "đến hạn tuần này": "due this week", "việc đến hạn hôm nay": "tasks due today", "Ưu tiên": "Priority", "Ưu tiên cao": "High priority",
        "Mức ưu tiên": "Priority", "Khẩn cấp & Cao": "Urgent & High", "Việc khó": "Hard tasks", "Khẩn cấp": "Urgent", "Thấp": "Low", "Độ khó": "Difficulty", "Độ khó · Điểm": "Difficulty · Points", "Tác động": "Impact", "Bình thường": "Normal", "Trung bình": "Medium", "Chỉ việc ưu tiên cao": "High priority only",
        "Đặt ưu tiên Cao": "Set priority High", "Đặt ưu tiên Trung bình": "Set priority Medium", "Đặt ưu tiên Bình thường": "Set priority Normal",
        "Đã đổi mức ưu tiên.": "Priority changed.", "Kiểu xem": "View", "Kiểu xem công việc": "Task view", "Lịch công việc": "Task calendar",
        "Bản đồ công việc": "Task map", "Nhóm danh sách": "Group list", "Theo dự án": "By project", "Theo hạn": "By due date", "Theo trạng thái": "By status",
        "Danh sách việc": "Task list", "Việc còn mở": "Open tasks", "Việc theo hạn": "Tasks by due date", "Việc thường kỳ": "Recurring tasks",
        "Việc cuối tháng": "Month-end tasks", "Việc chốt cuối tháng": "Month-end closing tasks", "Việc chi tiết": "Sub-tasks",
        "Việc không thuộc dự án": "Tasks without project", "Không thuộc dự án": "No project", "Dự án chưa có công việc": "Project has no tasks",
        "Không động": "Inactive", "Không động trên 30 ngày": "Inactive over 30 days", "Đã xong 14 ngày": "Done in last 14 days",
        "Tìm công việc": "Search tasks", "Tìm việc": "Search tasks", "Lọc nhanh theo thời gian": "Quick time filter", "Bộ lọc đã lưu": "Saved filters",
        "Lưu bộ lọc hiện tại…": "Save current filter…", "Chọn cả nhóm": "Select group", "Chọn dòng": "Select row", "Chọn việc": "Select task",
        "Chọn ít nhất một dòng.": "Select at least one row.", "Đã chọn": "Selected", "Phím tắt — Xử lý nhanh": "Shortcuts — Quick actions",
        "Dòng sau / dòng trước": "Next / previous row",
        /* cột / trường */
        "Tên công việc": "Task name", "Người thực hiện": "Assignee", "Người giao": "Assigned by", "Hạn": "Due", "Hạn hoàn thành": "Due date",
        "Dự kiến": "Planned", "Dự kiến hoàn thành": "Planned finish", "Dự kiến xong": "Planned finish", "Tiến độ": "Progress", "Tiến độ %": "Progress %",
        "Giờ": "Hours", "giờ": "h", "Giờ công": "Work hours", "Giờ công dự kiến": "Planned hours", "Giờ dự kiến": "Planned hours",
        "Giờ đã ghi": "Hours logged", "Giờ đã khai": "Hours declared", "Giờ đã khai tuần": "Hours declared this week", "Số giờ": "Hours",
        "Kết quả": "Result", "Kết quả công việc": "Task result", "Yêu cầu": "Requirement", "Đơn vị tính": "Unit", "ĐVT": "Unit",
        "Khối lượng kế hoạch": "Planned quantity", "Công KH": "Planned effort", "Tổng công KH": "Total planned effort", "Luỹ kế": "Cumulative",
        "Luỹ kế hiện tại": "Current cumulative", "Cập nhật cuối": "Last update", "Ngày làm": "Work date", "Tổng công việc": "Total tasks",
        "Đang làm": "In progress", "Đang thực hiện": "In progress", "Hoàn thành": "Done", "hoàn thành": "done", "Đã hoàn thành": "Completed",
        "Chưa giao": "Unassigned", "Đã giao": "Assigned", "Đã phân công": "Assigned", "Chưa xác nhận": "Unconfirmed", "Đã xác nhận": "Confirmed",
        "Chưa được xác nhận": "Not confirmed", "Đã bắt đầu": "Started", "Đã xử lý": "Processed", "Đã thực hiện": "Done", "Đã ghi": "Logged",
        "Đã duyệt hoàn thành": "Completion approved", "Đã trình duyệt": "Submitted", "Đã trình — chờ duyệt": "Submitted — pending approval",
        /* thao tác */
        "Xử lý": "Process", "Thực hiện": "Do", "Bắt đầu": "Start", "Báo hoàn thành": "Report done", "Xử lý hoàn thành": "Complete",
        "Báo cáo": "Report", "Báo cáo nhanh": "Quick report", "Báo cáo tiến độ": "Progress report", "Báo cáo vướng mắc": "Report issue",
        "Báo cáo khối lượng": "Quantity report", "Gửi báo cáo": "Send report", "Đã gửi báo cáo": "Report sent", "Nội dung báo cáo": "Report content",
        "Ngày báo cáo": "Report date", "Lịch sử báo cáo": "Report history", "Lịch sử các lần báo cáo": "Report history", "Chưa có báo cáo.": "No reports yet.",
        "Trao đổi": "Discuss", "Gửi trao đổi": "Send message", "Đã gửi trao đổi.": "Message sent.", "Chưa có bình luận.": "No comments yet.",
        "Vướng mắc": "Issues", "Phản hồi vướng mắc": "Respond to issue", "Trả lời vướng mắc": "Answer issue", "Đã trả lời vướng mắc.": "Issue answered.",
        "Xem lịch sử": "View history", "Lọc lịch sử": "Filter history", "Xem kế hoạch": "View plan", "Mở công việc": "Open task", "Mở xem": "View",
        "Xem nhanh công việc": "Task quick view", "Chi tiết công việc": "Task details", "Xác nhận nhanh việc này": "Quick-confirm this task",
        "Xác nhận thất bại.": "Confirmation failed.", "Duyệt hoàn thành": "Approve completion", "Duyệt HT": "Approve", "Trả lại": "Return",
        "Trình duyệt": "Submit", "Trình duyệt hoàn thành": "Submit for approval", "Giao việc": "Assign", "Giao việc mới": "New assignment",
        "Đổi người thực hiện": "Change assignee", "Phân bổ nhiều NS": "Assign to many", "Dời hạn": "Reschedule", "Dời hạn đến": "Move due date to",
        "Chọn ngày hạn mới.": "Choose a new due date.", "Lùi hạn thêm 1 ngày": "Push due +1 day", "Lùi hạn thêm 3 ngày": "Push due +3 days",
        "Lùi hạn thêm 7 ngày": "Push due +7 days", "Chuyển đến": "Move to", "Bỏ chuyển đến": "Cancel move", "Lặp lại việc này": "Repeat this task",
        "Lặp lại định kỳ…": "Repeat periodically…", "Nhắn tin nội bộ": "Internal message", "Cảnh báo giao việc": "Assignment warning",
        "Cần giải quyết trước": "Resolve first", "Cần giải quyết trước:": "Resolve first:", "Chức năng xử lý": "Actions",
        /* ghi giờ / bấm giờ / tuần */
        "Ghi giờ": "Log time", "Ghi giờ ngay": "Log time now", "Ghi giờ / bấm giờ": "Log time / timer", "Ghi cho hôm nay": "Log for today",
        "Chép hôm qua": "Copy yesterday", "Bấm giờ": "Timer", "Bấm lần nữa": "Click again", "Huỷ bấm giờ": "Cancel timer", "Dừng và ghi giờ": "Stop and log",
        "Chọn nhanh số giờ": "Quick hours", "Điền nhanh số giờ": "Quick-fill hours", "Số giờ từ 0,25 đến 16.": "Hours from 0.25 to 16.",
        "Nhập lý do làm ngoài giờ.": "Enter overtime reason.", "ngoài giờ": "overtime", "Nộp tuần": "Submit week", "Duyệt tuần": "Approve week",
        "Tóm tắt tuần": "Weekly summary", "Tải tuần": "Weekly load", "Tải việc nhóm": "Team workload", "Lọc theo mức tải": "Filter by load",
        "Quá tải": "Overloaded", "Gần đầy": "Nearly full", "Còn rảnh": "Available", "Vừa": "OK", "Bản tin việc 8h sáng": "8 AM task digest",
        "giờ chưa vào KPI": "hours not in KPI", "Đủ công": "Full day",
        /* 14/12 thử giao diện: nhãn còn thiếu */
        "Dọn việc tồn": "Clean up stale tasks", "Lô đã dọn": "Cleanup batches", "Phục hồi": "Restore", "Chấm công cá nhân": "My attendance",
        "Thêm chi tiết (giờ dự kiến, lặp lại)": "More details (planned hours, repeat)", "Chọn dự án.": "Choose a project.",
        /* tạo việc */
        "Tạo việc": "Create task", "Tạo công việc": "Create task", "Tạo công việc mới": "New task", "Tạo công việc nhanh": "Quick task",
        "Tạo nhanh": "Quick create", "Đăng ký việc mới": "Register new task", "Form đầy đủ": "Full form", "Việc cần làm…": "What needs doing…",
        "Nhập tên công việc.": "Enter a task name.", "Gõ tên / mã dự án": "Type project name / code", "Để trống = tôi": "Empty = me",
        "Thêm chi tiết (dự án, giờ dự kiến)": "More details (project, planned hours)", "Lưu nháp": "Save draft", "Xoá nháp": "Discard draft",
        "Đã lưu nháp.": "Draft saved.", "Lưu thay đổi": "Save changes", "Lưu phần đã xong": "Save completed part", "Không có gì thay đổi.": "Nothing changed.",
        "Không thực hiện được.": "Could not be done.", "Không tải được thao tác.": "Could not load actions.", "Không thể tải nội dung.": "Could not load content.",
        "Lỗi tải danh sách": "Failed to load list", "Không tải lên được.": "Upload failed.", "Đang tải thao tác…": "Loading actions…",
        "Đã đính kèm": "Attached", "Đề nghị chờ xử lý": "Pending requests", "Kiểm tra": "Review", "Kiểm thử, lỗi": "Testing, bugs"
    };

    /* 14/12/2026 bước 3: menu trái (tên nhóm PHANQUYEN_NHOMQUYEN + chức năng SYS_MENU lấy từ PROD) + đầu trang / menu tài khoản */
    var TU2 = {
        "Quản lý Việc": "Work", "Quản lý dự án": "Projects", "Quản lý Nhân sự": "Human Resources", "Quản lý Tài chính": "Finance",
        "Quản lý Tài sản": "Assets", "Quản lý văn bản": "Documents", "Quản trị hệ thống": "Administration", "Quản lý bán hàng": "Sales",
        "Chấm công – Sản lượng dự án": "Project Attendance & Output", "Nghiệp vụ": "Operations", "Thống kê": "Statistics",
        "Thống kê - Báo cáo": "Statistics & Reports", "Lập Kế hoạch": "Planning",
        "01. Cơ cấu tổ chức": "01. Organization", "01. Tổng quan": "01. Overview", "01. Tổng quan nhân sự": "01. HR overview",
        "02. Danh mục tài sản": "02. Asset catalog", "02. Kế hoạch tài chính": "02. Financial plan", "02. Tài khoản – Phân quyền": "02. Accounts & permissions",
        "02. Thông tin dự án": "02. Project information", "02. Thông tin nhân sự": "02. Staff information", "03. Chấm công – Thu nhập": "03. Attendance & income",
        "03. Cơ hội & Báo giá": "03. Opportunities & quotes", "03. Danh mục dùng chung": "03. Shared catalogs", "03. Mua sắm – Cấp phát": "03. Purchasing & issuing",
        "03. Thu – Chi": "03. Receipts & payments", "04. Bảo trì – Kiểm kê": "04. Maintenance & stocktake", "04. Cấu hình hệ thống": "04. System settings",
        "04. Khen thưởng – Kỷ luật": "04. Rewards & discipline", "04. Kho lưu trữ hồ sơ": "04. Records archive", "04. Lợi nhuận – Phân phối": "04. Profit & distribution",
        "04. Lương – Phụ cấp": "04. Salary & allowances", "05. Báo cáo – Thống kê": "05. Reports & statistics", "05. Báo cáo & Thống kê": "05. Reports & statistics",
        "05. Chi phí dự án": "05. Project costs", "05. Nhật ký – Bảo mật": "05. Logs & security", "07. Danh mục – Thiết lập": "07. Catalogs & setup",
        "Báo cáo & Thống kê": "Reports & statistics", "Báo cáo nhân sự – công việc": "Staff & task report", "Báo cáo – Thống kê tài chính": "Financial reports",
        "Báo cáo – Thống kê tài sản": "Asset reports", "Bảng kê chi tiền công": "Wage payment list", "Bảng tổng hợp lợi nhuận": "Profit summary",
        "Bảo hiểm": "Insurance", "Bảo trì – Kiểm kê tài sản": "Asset maintenance & stocktake", "Ca làm việc": "Work shifts", "Chi tiết kế hoạch mẫu": "Template plan details",
        "Chuyển khoản MB": "MB bank transfer", "Chấm công sản lượng": "Output attendance", "Chấm công tại hiện trường": "On-site attendance",
        "Chấm công – Thu nhập": "Attendance & income", "Chấm sản lượng": "Record output", "Chốt việc định kỳ": "Periodic task closing", "Chủng loại tài sản": "Asset kinds",
        "Cài đặt bảo mật": "Security settings", "Công nợ": "Debts", "Công việc dự án & quy đổi": "Project tasks & conversion", "Công việc trong giai đoạn": "Tasks in phase",
        "Cơ cấu tổ chức": "Organization", "Cơ hội & báo giá": "Opportunities & quotes", "Cảnh báo & Nhắc việc": "Alerts & reminders", "Cấu hình hệ thống": "System settings",
        "Cập nhật & Phục hồi hệ thống": "System update & restore", "Danh hiệu khen thưởng": "Award titles", "Danh mục dùng chung": "Shared catalogs",
        "Danh sách công việc": "Task list", "Duyệt OT": "Approve overtime", "Dân tộc": "Ethnicities", "Dữ liệu chấm công cá nhân": "My attendance data",
        "Dự án quá hạn": "Overdue projects", "Ghi nhận chi phí thực tế": "Actual costs", "Giai đoạn dự án": "Project phases", "Giao nhận xe": "Vehicle handover",
        "Hàng hóa": "Goods", "Hãng sản xuất": "Manufacturers", "Hình thức khen thưởng": "Reward types", "Hình thức đào tạo": "Training types", "Hệ số lương": "Salary coefficients",
        "Hồ sơ dự án": "Project records", "Hồ sơ mẫu": "Template records", "Khen thưởng – Kỷ luật": "Rewards & discipline", "Kho hồ sơ dự án": "Project records archive",
        "Khách hàng / Chủ đầu tư": "Customers / Investors", "Khấu hao tài sản": "Asset depreciation", "Kế hoạch chi phí năm": "Annual cost plan", "Kế hoạch cá nhân": "Personal plan",
        "Kế hoạch mẫu": "Template plans", "Kế hoạch tài chính - Kế hoạch chi phí": "Financial plan - Cost plan", "Kế toán · Định mức chi phí dự án": "Accounting · Project cost norms",
        "Kết quả công việc": "Task results", "Kết quả dự án": "Project results", "Loại Hợp đồng": "Contract types", "Loại chi phí": "Cost types", "Loại công việc": "Task types",
        "Loại dự án": "Project types", "Loại hàng hóa": "Goods types", "Loại hồ sơ": "Record types", "Loại hợp đồng lao động": "Labour contract types", "Loại phép": "Leave types",
        "Loại tài chính": "Finance types", "Loại tài sản": "Asset types", "Làm việc tại nhà": "Work from home", "Lãi lỗ – Phân phối dự án": "Project profit & distribution",
        "Lý do": "Reasons", "Lập kế hoạch dự án": "Project planning", "Lợi nhuận – Phân phối": "Profit & distribution", "Menu & chức năng": "Menus & functions",
        "Mua & giao thiết bị": "Equipment purchase & delivery", "Mối quan hệ gia đình": "Family relations", "Nghỉ phép": "Leave", "Ngân hàng": "Banks", "Nhà cung cấp": "Suppliers",
        "Nhân lực dự án & phân bổ": "Project staffing & allocation", "Nhóm menu": "Menu groups", "Nhật ký": "Logs", "Phiếu in lương": "Payslips", "Phiếu nhập": "Goods receipts",
        "Phân bổ chi phí": "Cost allocation", "Phân công dự án": "Project assignment", "Phân loại thu chi": "Receipt/payment categories", "Phụ cấp khác": "Other allowances",
        "Phụ cấp xăng xe": "Fuel allowance", "Phụ lục hợp đồng lao động": "Labour contract annexes", "Quy chế lương – thưởng & KPI": "Salary, bonus & KPI policy",
        "Quy trình xử lý phiếu tài chính": "Financial voucher workflow", "Quyết định đào tạo – bồi dưỡng": "Training decisions", "Quản lý chi": "Payments",
        "Quản lý chi phí dự án": "Project cost management", "Quản lý chấm công": "Attendance management", "Quản lý chứng từ": "Vouchers", "Quản lý ngày công": "Workday management",
        "Quản lý thanh toán tạm ứng": "Advance settlements", "Quản lý thu": "Receipts", "Quản lý tạm ứng": "Advances", "Quản lý văn bản đi": "Outgoing documents",
        "Quản lý văn bản đến": "Incoming documents", "Quản lý xe": "Vehicles", "Quản lý đề nghị thanh toán": "Payment requests", "Quốc tịch": "Nationalities",
        "So sánh kế hoạch – thực tế": "Plan vs actual", "Số giờ công nhân viên so với dự án": "Staff hours vs projects", "Theo dõi dự án": "Project tracking",
        "Theo dõi sử dụng": "Usage tracking", "Theo dõi thu": "Receipt tracking", "Thông tin nhân sự": "Staff information", "Thông tin tài sản": "Asset information",
        "Thống kê cá nhân": "Personal statistics", "Thống kê giờ ra/vào": "Check-in/out statistics", "Thống kê làm thêm giờ (OT)": "Overtime statistics",
        "Thống kê số giờ công nhân viên": "Staff hours statistics", "Thống kê số giờ công theo dự án": "Hours by project", "Thống kê việc": "Task statistics",
        "Tiền lương": "Payroll", "Trạng thái tài sản": "Asset statuses", "Tài khoản": "Accounts", "Tài khoản chuyển": "Transfer accounts", "Tài sản cần xử lý": "Assets to handle",
        "Tài sản đang quản lý": "Assets in my care", "Tính tiền công": "Calculate wages", "Tôn giáo": "Religions", "Tổng hợp chấm công": "Attendance summary",
        "Tổng hợp – Đối chiếu – Quyết toán": "Summary, reconciliation & settlement", "Tổng quan": "Overview", "Tổng quan phân bổ – phòng mình": "Allocation overview – my department",
        "Tổng thu nhập": "Total income", "Vai trò": "Roles", "Việc chốt cuối tháng": "Month-end closing tasks", "Vị trí việc làm": "Job positions",
        "Xuất nhập tồn kho": "Stock in/out", "Điểm danh hôm nay": "Today's roll call", "Điểm đánh giá & KPI": "Scores & KPI", "Đánh giá & góp ý chức năng": "Feature feedback",
        "Đơn vị tính": "Units", "Địa giới hành chính": "Administrative areas",
        /* đầu trang / menu tài khoản */
        "Trang chủ": "Home", "Trang đầu": "Start page", "Giao diện": "Appearance", "Màu": "Color", "Chữ": "Text size", "Phông": "Font", "Mật độ": "Density", "Hiệu ứng": "Effects",
        "Ngôn ngữ": "Language", "Ngôn ngữ giao diện": "Interface language", "Nhỏ": "Small", "Lớn": "Large", "Rất lớn": "Extra large", "Gọn": "Compact", "Thoáng": "Comfortable",
        "Sáng": "Light", "Tối": "Dark", "Nền": "Background", "Bật": "On", "Tắt": "Off", "Cũ": "Old", "Theo hệ thống (mặc định)": "System (default)", "Theo giao diện": "Follow theme",
        "Ngày lễ": "Holidays", "Lối tắt": "Shortcuts", "Gần đây": "Recent", "Đầu menu": "Menu top", "Trợ lý": "Assistant", "Quay lại": "Back", "Chi tiết": "Details",
        "Cá nhân": "Personal", "Đơn vị làm việc": "Working unit", "Tất cả đơn vị / phòng ban": "All units / departments", "Tìm hoặc gõ lệnh…": "Search or type a command…",
        "Chờ tôi xử lý": "Waiting for me", "Chờ tôi duyệt / xác nhận": "Awaiting my approval / confirmation", "Công việc chính của tôi": "My main tasks",
        "Nhắc việc cá nhân": "Personal reminders", "Cần theo dõi": "To follow", "Thêm công việc": "Add task", "Xem công việc": "View tasks", "Điểm tích luỹ": "Accumulated points",
        "Sinh nhật tháng": "Birthdays this month", "Không có sinh nhật tháng này": "No birthdays this month", "Lỗi tải sinh nhật": "Failed to load birthdays",
        "Đang tải dữ liệu…": "Loading data…", "Tháng hiện tại": "Current month", "Năm hiện tại": "Current year", "Tự động theo vai trò": "Automatic by role",
        "Về giao diện cũ (tắt khung mới)": "Back to old layout (turn off new frame)", "Đăng xuất": "Sign out", "Hồ sơ của tôi": "My profile", "Đổi mật khẩu": "Change password"
    };
    for (var k2 in TU2) if (Object.prototype.hasOwnProperty.call(TU2, k2) && !Object.prototype.hasOwnProperty.call(TU, k2)) TU[k2] = TU2[k2];
    /* menu trái bỏ số thứ tự nhóm («02. Thông tin dự án» → «Thông tin dự án») — thêm bản không số */
    for (var k3 in TU2) { var m3 = /^\d+\.\s+(.+)$/.exec(k3), m4 = /^\d+\.\s+(.+)$/.exec(TU2[k3]); if (m3 && m4 && !Object.prototype.hasOwnProperty.call(TU, m3[1])) TU[m3[1]] = m4[1]; }
    w.sbT = function (s) { return NN === "en" && Object.prototype.hasOwnProperty.call(TU, s) ? TU[s] : s; };
    w.sbTuDienThem = function (o) { for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) TU[k] = o[k]; };
    if (NN !== "en") return;

    d.documentElement.setAttribute("lang", "en");
    var BO = { SCRIPT: 1, STYLE: 1, TEXTAREA: 1, INPUT: 1, SELECT: 0, CODE: 1, PRE: 1 };
    function boQua(el) {
        for (var e = el; e && e !== d.body; e = e.parentNode) {
            if (e.nodeType !== 1) continue;
            if (BO[e.tagName] || e.isContentEditable || e.hasAttribute("data-no-dich")) return true;
            if (e.tagName === "TBODY" || (e.classList && (e.classList.contains("k-grid-content") || e.classList.contains("k-virtual-scrollable-wrap")))) return true;
        }
        return false;
    }
    function dichChu(n) {
        var v = n.nodeValue; if (!v) return; var t = v.trim(); if (!t || t.length > 80) return;
        if (Object.prototype.hasOwnProperty.call(TU, t)) n.nodeValue = v.replace(t, TU[t]);
    }
    var THUOCTINH = ["title", "placeholder", "aria-label"];
    function dichTT(el) {
        for (var i = 0; i < THUOCTINH.length; i++) {
            var a = el.getAttribute(THUOCTINH[i]); if (!a) continue; var t = a.trim();
            if (Object.prototype.hasOwnProperty.call(TU, t)) el.setAttribute(THUOCTINH[i], TU[t]);
        }
    }
    function dich(goc) {
        if (!goc) return;
        if (goc.nodeType === 1 && (goc.tagName === "INPUT" || goc.tagName === "TEXTAREA")) { if (!boQua(goc.parentNode)) dichTT(goc); return; }
        if (boQua(goc.nodeType === 1 ? goc : goc.parentNode)) return;
        if (goc.nodeType === 3) { dichChu(goc); return; }
        if (goc.nodeType !== 1) return;
        dichTT(goc);
        var tw = d.createTreeWalker(goc, 5, { acceptNode: function (n) {   // 1|4 = phần tử + chữ
            if (n.nodeType === 1) {
                if (n.tagName === "INPUT" || n.tagName === "TEXTAREA") { dichTT(n); return 2; }   // chỉ dịch placeholder / title, không đụng giá trị
                if (BO[n.tagName] || n.tagName === "TBODY" || n.hasAttribute("data-no-dich") || n.isContentEditable) return 2;
                return 1;
            }
            return 1; } }), n;
        while ((n = tw.nextNode())) { if (n.nodeType === 3) dichChu(n); else dichTT(n); }
    }
    var cho = [], hen = 0;
    function xuLy() { hen = 0; var ds = cho; cho = []; for (var i = 0; i < ds.length; i++) if (ds[i].isConnected) dich(ds[i]); }
    function batDau() {
        dich(d.body);
        new MutationObserver(function (ms) {
            for (var i = 0; i < ms.length; i++) {
                var m = ms[i];
                if (m.type === "characterData") cho.push(m.target);
                else if (m.type === "attributes") cho.push(m.target);
                else for (var j = 0; j < m.addedNodes.length; j++) cho.push(m.addedNodes[j]);
            }
            if (!hen && cho.length) hen = requestAnimationFrame(xuLy);
        }).observe(d.body, { childList: true, subtree: true, characterData: true, attributes: true, attributeFilter: THUOCTINH });
    }
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", batDau); else batDau();
})(window, document);
