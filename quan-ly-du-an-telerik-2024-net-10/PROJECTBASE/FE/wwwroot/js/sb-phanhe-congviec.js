/* ===== SmartBee – Cửa sổ phân hệ CÔNG VIỆC. Dùng lại factory SBModuleWindow (sb-phanhe-ts-ns.js).
   WRAPPER thuần: chỉ nhúng các màn QLCV sẵn có qua iframe, KHÔNG sửa view/controller QLCV.
   File riêng để không đụng code phiên khác. Nạp SAU sb-phanhe-ts-ns.js. ===== */
(function (w) {
    "use strict";
    if (!w.SBModuleWindow) return;   // cần factory đã nạp trước
    w.SBModuleWindow({
        hostId: "cvHost", sbph: "congviec", title: "Phân hệ Công việc", headIcon: "fa-tasks", homeLabel: "Công việc", openName: "openCongViec",
        // LƯU Ý: KHÔNG chặn ô tổ ong "Công việc" — tile vẫn mở thẳng trang QuanLyCongViec như cũ (bổ sung, không đổi hành vi có sẵn).
        // Cửa sổ phân hệ là lối PHỤ: nút góc (nutTile) trên ô tổ ong, hoặc link data-congviec-window / openCongViec().
        triggers: "a[data-congviec-window]",
        nutTile: "#sbToOng a[data-o='Công việc']",
        modules: [
            { nhom: "Công việc", url: "/QuanLyCongViec/Index", icon: "fa-tasks", ten: "Quản lý công việc" },
            { nhom: "Công việc", url: "/QuanLyCongViec/KanbanPro", icon: "fa-th-large", ten: "Kanban Pro" },
            { nhom: "Công việc", url: "/QuanLyCongViec/TrangThai", icon: "fa-clipboard-list", ten: "Trạng thái công việc" },
            { nhom: "Công việc", url: "/QuanLyCongViec/LapLai", icon: "fa-redo-alt", ten: "Công việc lặp lại" },
            { nhom: "Công việc", url: "/QuanLyCongViec/TruongTuyBien", icon: "fa-list-ul", ten: "Trường tuỳ biến" },
            { nhom: "Công việc", url: "/QuanLyCongViec/TuDong", icon: "fa-robot", ten: "Tự động hoá" },
            { nhom: "Công việc", url: "/Home/DeXuat", icon: "fa-stamp", ten: "Đề xuất & phê duyệt" },
            { nhom: "Công việc", url: "/Home/HoatDong", icon: "fa-tasks", ten: "Hoạt động của tôi" },
            { nhom: "Công việc", url: "/Home/TaiLieu", icon: "fa-folder-open", ten: "Kho tài liệu" },
            { nhom: "Tổng quan", url: "/QuanLyCongViec/TongQuan", icon: "fa-chart-pie", ten: "Dashboard công việc" },
            { nhom: "Tổng quan", url: "/QuanLyCongViec/Okr", icon: "fa-bullseye", ten: "OKR · Mục tiêu" },
            { nhom: "Lịch", url: "/QuanLyCongViec/LichCongTac", icon: "fa-calendar-alt", ten: "Lịch công tác" },
            { nhom: "Lịch", url: "/QuanLyCongViec/LichCongViec", icon: "fa-calendar-check", ten: "Lịch công việc" },
            { nhom: "Lịch", url: "/Home/PhongHop", icon: "fa-door-open", ten: "Đặt phòng họp · thiết bị" },
            { nhom: "Lịch", url: "/Home/CuocHop", icon: "fa-clipboard-list", ten: "Biên bản cuộc họp" }
        ],
        // Màn gốc → view bọc trong QuanLyCongViecController (QuanLyCongViecController.PhanHe.cs, không sửa view QLCV)
        biDanh: { "/quanlycongviecpro/index": "/QuanLyCongViec/KanbanPro", "/trangthaicongviec/index": "/QuanLyCongViec/TrangThai",
            "/dashboardcongviec/index": "/QuanLyCongViec/TongQuan", "/dangkylichcongtac/index": "/QuanLyCongViec/LichCongTac" }
    });
    // Nút góc trên ô tổ ong "Công việc" do factory tự chèn (cfg.nutTile ở trên).
})(window);
