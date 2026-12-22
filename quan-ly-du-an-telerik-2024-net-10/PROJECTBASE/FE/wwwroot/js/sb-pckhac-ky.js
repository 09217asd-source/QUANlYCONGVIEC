/* 14/12/2026 — Phụ cấp khác (/PCKhac): khối «Phụ cấp theo tháng (từ bảng lương)» — CHỈ XEM.
   Màn /PCKhac cũ đọc NHANSU_PHUCAP_KHAC (mẫu phụ cấp, đang 0 dòng) nên luôn «Không có dữ liệu», trong khi phụ cấp thật từng người
   theo tháng (thêm giờ / mừng SN, tạm ứng dự án, điện thoại, VPP, chuyên cần, độc hại…) nằm ở bảng lương tháng (HR_PHUCAP_KY → HR_BANGLUONG_THANG).
   Nguồn: lệnh đọc sẵn có /Luong/TncnApi/bl-tonghop (sp_HR_BANGLUONG_TongHop) — không thêm API / SQL. Sửa số ở Sổ lương.
   Không có quyền xem dữ liệu lương → khối tự báo, màn cũ giữ nguyên. */
(function ($, w) {
    "use strict";
    var HOP = document.getElementById("pckKy"); if (!HOP || !$) return;
    var COT = [["ThuongKhac", "Thêm giờ / mừng SN"], ["TamUngDuAn", "Tạm ứng dự án"], ["PcDienThoai", "Điện thoại"], ["PcVpp", "Văn phòng phẩm"],
               ["PcCtp", "Công tác phí"], ["ChuyenCan", "Chuyên cần"], ["PcDocHai", "Độc hại"]];
    var nay = new Date(), st = { nam: nay.getFullYear(), thang: nay.getMonth() + 1, tuLui: true };
    function n(v) { v = Number(v); return isFinite(v) ? v : 0; }
    function so(v) { return n(v).toLocaleString("vi-VN"); }
    function e(t) { return String(t == null ? "" : t).replace(/[&<>"']/g, function (c) { return "&#" + c.charCodeAt(0) + ";"; }); }
    HOP.innerHTML =
        "<div class='pckk-dau'><div class='pckk-ten'><i class='fas fa-calendar-alt' aria-hidden='true'></i><b>Phụ cấp theo tháng (từ bảng lương)</b>" +
        "<small>Chỉ xem · sửa số ở Sổ lương</small></div>" +
        "<div class='pckk-loc'><label class='sr-only' for='pckkThang'>Tháng</label><input type='month' id='pckkThang' class='form-control'>" +
        "<a class='btn btn-light' href='/Luong/SoLuong?sbph=luong'><i class='fas fa-book-open' aria-hidden='true'></i> Mở Sổ lương</a></div></div>" +
        "<div id='pckkNoi' class='pckk-noi'></div>";
    var O = document.getElementById("pckkThang"), NOI = document.getElementById("pckkNoi");
    function gan() { O.value = st.nam + "-" + (st.thang < 10 ? "0" : "") + st.thang; }
    function tai() {
        gan(); NOI.innerHTML = "<p class='pckk-trong'>Đang tải…</p>";
        $.ajax({ url: "/Luong/TncnApi/bl-tonghop?sbph=luong", type: "POST", contentType: "application/json", dataType: "json", headers: { "X-SB-PH": "luong" },
                 data: JSON.stringify({ Nam: st.nam, Thang: st.thang }) })
            .done(function (r) {
                if (!r || r.IsSuccess === false) { NOI.innerHTML = "<p class='pckk-trong'>" + e((r && r.Message) || "Không đọc được dữ liệu lương.") + "</p>"; return; }
                var ds = ((r.Data || {}).Dong || []).filter(function (x) { return COT.some(function (c) { return n(x[c[0]]); }); });
                // mở màn: tháng này chưa có phụ cấp → lùi về tháng gần nhất có (tối đa 12 tháng)
                if (!ds.length && st.tuLui && st.lui !== 12) { st.lui = (st.lui || 0) + 1; if (--st.thang < 1) { st.thang = 12; st.nam--; } tai(); return; }
                st.tuLui = false; ve(ds);
            })
            .fail(function (x) { NOI.innerHTML = "<p class='pckk-trong'>" + (x && x.status === 403 ? "Bạn chưa có quyền xem dữ liệu lương." : "Không đọc được dữ liệu lương.") + "</p>"; });
    }
    function ve(ds) {
        if (!ds.length) { NOI.innerHTML = "<p class='pckk-trong'>Không có dữ liệu phụ cấp tháng " + st.thang + "/" + st.nam + ".</p>"; return; }
        var cot = COT.filter(function (c) { return ds.some(function (x) { return n(x[c[0]]); }); }), tong = {};
        cot.forEach(function (c) { tong[c[0]] = ds.reduce(function (s, x) { return s + n(x[c[0]]); }, 0); });
        NOI.innerHTML = "<div class='pckk-cuon'><table class='pckk-bang'><thead><tr><th>STT</th><th>Nhân sự</th><th>Phòng ban</th>" +
            cot.map(function (c) { return "<th class='s'>" + e(c[1]) + "</th>"; }).join("") + "<th>Ghi chú</th></tr></thead><tbody>" +
            ds.map(function (x, i) {
                return "<tr><td>" + (i + 1) + "</td><td><b>" + e(x.HoTen) + "</b><small>" + e(x.MaNhanSu || "") + "</small></td><td>" + e(x.PhongBan || "") + "</td>" +
                    cot.map(function (c) { return "<td class='s'>" + (n(x[c[0]]) ? so(x[c[0]]) : "") + "</td>"; }).join("") +
                    "<td class='pckk-gc'>" + e(x.GhiChu || "") + "</td></tr>";
            }).join("") + "</tbody><tfoot><tr><th></th><th>Cộng (" + ds.length + " người)</th><th></th>" +
            cot.map(function (c) { return "<th class='s'>" + so(tong[c[0]]) + "</th>"; }).join("") + "<th></th></tr></tfoot></table></div>" +
            (tong.TamUngDuAn ? "<p class='pckk-ghi'>Tạm ứng dự án là tiền ứng để chi cho dự án, không tính vào thu nhập (Tổng thu nhập đã loại ra).</p>" : "");
    }
    O.addEventListener("change", function () { var p = String(O.value || "").split("-"); if (p.length === 2) { st.nam = +p[0]; st.thang = +p[1]; st.tuLui = false; tai(); } });
    tai();
})(window.jQuery, window);
