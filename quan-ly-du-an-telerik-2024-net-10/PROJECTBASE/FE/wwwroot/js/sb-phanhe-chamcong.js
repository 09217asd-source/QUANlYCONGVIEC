/* ===== SmartBee – Cửa sổ phân hệ CHẤM CÔNG. Dùng lại factory SBModuleWindow (sb-phanhe-ts-ns.js).
   File riêng để không đụng file của phiên khác. Nạp SAU sb-phanhe-ts-ns.js. ===== */
(function (w) {
    "use strict";
    if (!w.SBModuleWindow) return;   // cần factory đã nạp trước
    w.SBModuleWindow({
        hostId: "ccHost", sbph: "chamcong", title: "Phân hệ Chấm công", headIcon: "fa-fingerprint", homeLabel: "Chấm công", openName: "openChamCong",
        // Tile "Chấm công" mở THẲNG màn chính như cũ; nút góc (nutTile) mở cửa sổ phân hệ (lối phụ).
        triggers: "a[data-chamcong-window]",
        nutTile: "#sbToOng a[data-o='Chấm công']",
        modules: [
            { nhom: "Chấm công", url: "/QuanLyChamCong/HienTruong", icon: "fa-map-marker-alt", ten: "Chấm công tại hiện trường" },
            { nhom: "Chấm công", url: "/QuanLyChamCong/Index", icon: "fa-user-check", ten: "Quản lý chấm công" },
            { nhom: "Chấm công", url: "/QuanLyChamCong/DuLieu", icon: "fa-database", ten: "Dữ liệu chấm công" }
        ],
        // Màn gốc → view bọc trong QuanLyChamCongController (QuanLyChamCongController.PhanHe.cs)
        biDanh: { "/chamcongtaihientruong/index": "/QuanLyChamCong/HienTruong", "/dulieuchamcong/index": "/QuanLyChamCong/DuLieu" }
    });
})(window);
