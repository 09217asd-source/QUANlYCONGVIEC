/* 11/12/2026 — «Mô tả smartbee» hình 45: Chấm công – Thu nhập › Tiền lương › NHẬP GIỜ CÔNG OT (Views/Luong/GioOT.cshtml).
   CHỈ ĐỌC /Luong/TncnApi/ot-ds (sp_HR_OT_DanhSach): giờ OT khai ở việc con theo luồng Quản lý công việc; duyệt / sửa bằng «Mở việc».
   Thẻ số · bảng Theo nhân sự / Theo dự án · lọc tháng / nhóm NS / phòng ban / trạng thái / tìm không dấu · Xuất Excel (Kendo ooxml). */
(function (w, $) {
    "use strict";
    var R = document.getElementById("lot"); if (!R || !$) return;
    var TH = document.getElementById("lotThang"), NH = document.getElementById("lotNhom"), PB = document.getElementById("lotPb"), TT = document.getElementById("lotTt"),
        TIM = document.getElementById("lotTim"), THE = document.getElementById("lotThe"), BANG = document.getElementById("lotBang"), XEM = document.getElementById("lotXem");
    var st = { d: null, xem: "ns", ma: 0 };
    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function n(v) { v = Number(v); return isFinite(v) ? v : 0; }
    function so(v, d) { return n(v).toLocaleString("vi-VN", { minimumFractionDigits: 0, maximumFractionDigits: d == null ? 0 : d }); }
    function boDau(s) { return w.sbBoDau ? w.sbBoDau(s) : String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function ngay(s) { var m = /^(\d{4})-(\d{2})-(\d{2})(?: (\d{2}:\d{2}))?/.exec(s || ""); return m ? m[3] + "/" + m[2] + (m[4] ? " " + m[4] : "/" + m[1]) : ""; }
    var TTH = { DUYET: ["Đã phê duyệt", "ok", "fas fa-check-circle"], CHO_CON: ["Chờ duyệt việc con", "cam", "far fa-hourglass"], CHO_HT: ["Chờ hoàn thành việc", "xam", "far fa-clock"] };
    function nhan(tt) { var x = TTH[tt] || TTH.CHO_HT; return '<span class="ttn-b ttn-b--' + x[1] + '"><i class="' + x[2] + '" aria-hidden="true"></i>' + x[0] + "</span>"; }
    function the(ic, k, nhanT, gt, phu) { return '<div class="ttn-k" style="--ttn-k:var(' + k + ')"><i class="' + ic + '" aria-hidden="true"></i><div><small>' + e(nhanT) + "</small><b>" + gt + "</b>" + (phu ? "<em>" + phu + "</em>" : "") + "</div></div>"; }

    function tai() {
        var m = /^(\d{4})-(\d{2})$/.exec(TH.value || ""); if (!m) return;
        var ma = ++st.ma;
        try { var u = new URL(location.href); u.searchParams.set("thang", TH.value); if (TT.value) u.searchParams.set("tt", TT.value); else u.searchParams.delete("tt"); history.replaceState(null, "", u); } catch (er) { }
        BANG.innerHTML = '<div class="ttn-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang tải…</div>'; THE.innerHTML = "";
        $.ajax({ url: "/Luong/TncnApi/ot-ds?sbph=luong", type: "POST", contentType: "application/json", dataType: "json", global: false,
                 data: JSON.stringify({ Nam: +m[1], Thang: +m[2], Nhom: NH.value || null, PhongBanId: PB.value || null }) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu."); })
            .then(function (d) {
                if (ma !== st.ma) return; st.d = d || {};
                var cu = PB.value; PB.innerHTML = '<option value="">Tất cả</option>' + (st.d.DsPhongBan || []).map(function (x) { return '<option value="' + e(x.Id) + '">' + e(x.Ten) + "</option>"; }).join("");
                if (cu && !PB.querySelector('option[value="' + cu + '"]')) PB.insertAdjacentHTML("beforeend", '<option value="' + e(cu) + '">(đang chọn)</option>');
                PB.value = cu; ve();
            }, function (err) {
                if (ma !== st.ma) return; st.d = null;
                var msg = typeof err === "string" ? err : (err && (err.responseJSON && err.responseJSON.Message || err.statusText)) || "";
                BANG.innerHTML = '<div class="ttn-rong ttn-loi"><i class="fas fa-exclamation-triangle" aria-hidden="true"></i> ' + e(String(msg).slice(0, 300)) + "</div>";
            });
    }
    function loc() {
        var q = boDau(TIM.value.trim()), tt = TT.value;
        return ((st.d && st.d.Ds) || []).filter(function (x) {
            if (tt === "DUYET" && x.TrangThai !== "DUYET") return false;
            if (tt === "CHO" && x.TrangThai === "DUYET") return false;
            return !q || boDau([x.HoTen, x.UserName, x.MaNhanSu, x.MaDuAn, x.TenDuAn, x.NoiDung, x.TenCongViec].join(" ")).indexOf(q) >= 0;
        });
    }
    function gop(ds, khoa) {
        var m = {}, ra = [];
        ds.forEach(function (x) {
            var k = khoa(x), g = m[k]; if (!g) { g = m[k] = { k: k, x: x, ds: [], gio: 0, duyet: 0, tien: 0, coTien: false }; ra.push(g); }
            g.ds.push(x); g.gio += n(x.Gio); if (x.TrangThai === "DUYET") g.duyet += n(x.Gio); if (x.ThanhTien != null) { g.tien += n(x.ThanhTien); g.coTien = true; }
        });
        return ra;
    }
    function ve() {
        var ds = loc(), t = { gio: 0, duyet: 0, cho: 0, tien: 0, ng: {}, viec: {} };
        ds.forEach(function (x) { t.gio += n(x.Gio); if (x.TrangThai === "DUYET") t.duyet += n(x.Gio); else t.cho += n(x.Gio); t.tien += n(x.ThanhTien); t.ng[x.TkId] = 1; t.viec[x.CongViecId] = 1; });
        THE.innerHTML =
            the("fas fa-users", "--primary-color", "Tổng giờ OT", so(t.gio, 2) + " <small>giờ</small>", Object.keys(t.ng).length + " người") +
            the("fas fa-check-circle", "--color-success", "Đã phê duyệt", so(t.duyet, 2) + " <small>giờ</small>") +
            the("fas fa-hourglass-half", "--color-warning", "Chờ duyệt", so(t.cho, 2) + " <small>giờ</small>") +
            the("fas fa-coins", "--primary-color", "Chi phí OT (theo bảng lương)", so(t.tien) + " <small>đ</small>", t.tien ? "" : "chưa có bảng lương tháng") +
            the("fas fa-tasks", "--primary-color", "Số công việc có OT", so(Object.keys(t.viec).length));
        if (!ds.length) { BANG.innerHTML = '<div class="ttn-rong"><i class="far fa-folder-open" aria-hidden="true"></i> Không có giờ OT trong tháng / bộ lọc này.</div>'; return; }
        var dongCt = function (x, i, coNguoi) {
            return "<tr><td>" + (i + 1) + "</td>" +
                (coNguoi ? '<td><b>' + e(x.HoTen) + '</b><small class="ttn-phu-o">' + e(x.UserName || "") + "</small></td><td>" + e(x.Nhom === "KHAC" ? "—" : x.Nhom) + "</td>" : "") +
                "<td>" + (x.MaDuAn ? "<b>" + e(x.MaDuAn) + "</b> · " : "") + e(x.TenDuAn || "—") + "</td>" +
                '<td class="lot-nd">' + e(x.NoiDung || "") + (x.TenCongViec ? '<small class="ttn-phu-o">' + e(x.TenCongViec) + "</small>" : "") + "</td>" +
                "<td>" + ngay(x.Ngay) + '</td><td class="so">' + so(x.Gio, 2) + '</td><td class="so">' + (x.DonGia != null ? so(x.DonGia) : "—") + '</td><td class="so">' + (x.ThanhTien != null ? so(x.ThanhTien) : "—") + "</td>" +
                "<td>" + nhan(x.TrangThai) + "</td><td>" + (x.NguoiXacNhan ? e(x.NguoiXacNhan) + (x.NgayDuyet ? '<small class="ttn-phu-o">' + ngay(x.NgayDuyet) + "</small>" : "") : "—") + "</td>" +
                '<td><a class="lot-mo" href="/QuanLyCongViec/Index?module=phanViec&moViec=' + e(x.CongViecId) + '" title="Mở công việc để xác nhận / duyệt / sửa giờ"><i class="fas fa-external-link-alt" aria-hidden="true"></i><span>Mở việc</span></a></td></tr>';
        };
        var dau = function (coNguoi) {
            return "<thead><tr><th>STT</th>" + (coNguoi ? "<th>Nhân sự</th><th>Nhóm NS</th>" : "") + "<th>Dự án OT</th><th>Nội dung / kết quả cần đạt</th><th>Ngày</th><th class='so'>Số giờ</th><th class='so'>Đơn giá (đ/giờ)</th><th class='so'>Thành tiền (đ)</th><th>Trạng thái</th><th>Xác nhận quản lý</th><th></th></tr></thead>";
        };
        var h = "";
        if (st.xem === "ns") {
            h = '<table class="ttn-bang lot-bang">' + dau(true) + "<tbody>" + ds.map(function (x, i) { return dongCt(x, i, true); }).join("") + "</tbody>" +
                '<tfoot><tr><th colspan="6">Tổng cộng</th><td class="so">' + so(t.gio, 2) + '</td><td></td><td class="so">' + so(t.tien) + '</td><td colspan="3"></td></tr></tfoot></table>';
        } else {
            h = '<table class="ttn-bang lot-bang"><thead><tr><th>STT</th><th>Dự án</th><th class="so">Số người</th><th class="so">Số giờ OT</th><th class="so">Đã phê duyệt</th><th class="so">Chờ duyệt</th><th class="so">Thành tiền (đ)</th></tr></thead><tbody>' +
                gop(ds, function (x) { return x.MaDuAn || x.TenDuAn || "—"; }).map(function (g, i) {
                    var ng = {}; g.ds.forEach(function (x) { ng[x.TkId] = 1; });
                    return "<tr><td>" + (i + 1) + "</td><td>" + (g.x.MaDuAn ? "<b>" + e(g.x.MaDuAn) + "</b> · " : "") + e(g.x.TenDuAn || "Không gắn dự án") + '</td><td class="so">' + Object.keys(ng).length +
                        '</td><td class="so">' + so(g.gio, 2) + '</td><td class="so">' + so(g.duyet, 2) + '</td><td class="so">' + so(g.gio - g.duyet, 2) + '</td><td class="so">' + (g.coTien ? so(g.tien) : "—") + "</td></tr>";
                }).join("") + '</tbody><tfoot><tr><th colspan="3">Tổng cộng</th><td class="so">' + so(t.gio, 2) + '</td><td class="so">' + so(t.duyet, 2) + '</td><td class="so">' + so(t.cho, 2) + '</td><td class="so">' + so(t.tien) + "</td></tr></tfoot></table>";
        }
        BANG.innerHTML = h;
    }
    function xuat() {
        var ds = loc(); if (!ds.length || !w.kendo || !kendo.ooxml) return;
        var cot = ["STT", "Nhân sự", "Tài khoản", "Nhóm NS", "Phòng ban", "Mã dự án", "Dự án", "Nội dung", "Công việc", "Ngày", "Số giờ", "Đơn giá", "Thành tiền", "Trạng thái", "Xác nhận quản lý"];
        var rows = [{ cells: [{ value: "GIỜ CÔNG OT THÁNG " + TH.value, bold: true }] }, { cells: cot.map(function (c) { return { value: c, bold: true, background: "#e8eef9" }; }) }];
        ds.forEach(function (x, i) {
            rows.push({ cells: [{ value: i + 1 }, { value: x.HoTen }, { value: x.UserName }, { value: x.Nhom }, { value: x.PhongBan }, { value: x.MaDuAn }, { value: x.TenDuAn }, { value: x.NoiDung }, { value: x.TenCongViec },
                { value: ngay(x.Ngay) }, { value: n(x.Gio), format: "#,##0.00" }, { value: x.DonGia != null ? n(x.DonGia) : null, format: "#,##0" }, { value: x.ThanhTien != null ? n(x.ThanhTien) : null, format: "#,##0" },
                { value: (TTH[x.TrangThai] || TTH.CHO_HT)[0] }, { value: x.NguoiXacNhan }] });
        });
        var wb = new kendo.ooxml.Workbook({ sheets: [{ title: "Gio OT", columns: cot.map(function (c, i) { return { width: i === 0 ? 40 : i === 7 || i === 8 ? 260 : 120 }; }), rows: rows }] });
        kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "GioCongOT_" + TH.value + ".xlsx" });
    }

    var q = new URLSearchParams(location.search), d0 = new Date();
    TH.value = /^\d{4}-\d{2}$/.test(q.get("thang") || "") ? q.get("thang") : d0.getFullYear() + "-" + ("0" + (d0.getMonth() + 1)).slice(-2);
    if (/^(DUYET|CHO)$/.test(q.get("tt") || "")) TT.value = q.get("tt");
    var hen; function taiSau() { clearTimeout(hen); hen = setTimeout(tai, 200); }
    $(TH).on("change", taiSau); NH.addEventListener("change", taiSau); PB.addEventListener("change", taiSau);
    TT.addEventListener("change", function () { try { var u = new URL(location.href); if (TT.value) u.searchParams.set("tt", TT.value); else u.searchParams.delete("tt"); history.replaceState(null, "", u); } catch (er) { } if (st.d) ve(); });
    ["input", "search"].forEach(function (ev) { TIM.addEventListener(ev, function () { if (st.d) ve(); }); });
    XEM.addEventListener("click", function (ev) { var b = ev.target.closest("button[data-x]"); if (!b) return; st.xem = b.getAttribute("data-x"); XEM.querySelectorAll("button").forEach(function (x) { x.setAttribute("aria-pressed", String(x === b)); }); if (st.d) ve(); });
    document.getElementById("lotXuat").addEventListener("click", xuat);
    tai();
})(window, window.jQuery);
