/* ============================================================================
   14/12/2026 — «Thống kê phiếu chi» › chế độ «Theo nguồn chi» (chủ dự án chọn «Thống kê theo nguồn chi»).
   Lý do: PROD không còn phiếu chi từ 2024 — chi năm 2026 nằm ở lương (nhân công), cộng tác viên, đề nghị thanh toán,
   công tác phí, chi định kỳ … nên báo cáo phiếu chi luôn ra 0.
   MỘT NGUỒN SỐ: /ChiPhiDuAn/LaiLoApi/dh-tonghop (sp_DUAN_DieuHanhTaiChinh) — cùng số màn «Tổng hợp – Đối chiếu – Quyết toán»
   và tab «Điều hành»; quyền xem lương theo quyền sẵn có (không có quyền lương thì cột Nhân công = 0 như các màn kia).
   Chỉ đọc, không SQL mới. Báo cáo phiếu chi cũ giữ nguyên ở chế độ «Phiếu chi».
   ============================================================================ */
(function (w, $) {
    "use strict";
    var NGUON = [
        ["NhanCong", "Nhân công (lương)", "fa-user-tie", "Lương nhân sự phân bổ theo giờ công"],
        ["CTV", "Cộng tác viên", "fa-users", "Tiền công cộng tác viên / thời vụ theo chấm công"],
        ["DeNghiTT", "Đề nghị thanh toán", "fa-file-invoice", "Đề nghị thanh toán đã duyệt"],
        ["CongTacPhi", "Công tác phí", "fa-plane", "Tạm ứng công tác + chi thêm − thu hồi"],
        ["PhieuChi", "Phiếu chi", "fa-receipt", "Phiếu chi gắn dự án"],
        ["DinhKy", "Chi định kỳ", "fa-redo", "Thuê, điện, phần mềm … định kỳ"]
    ];
    var vi = new Intl.NumberFormat("vi-VN", { maximumFractionDigits: 0 }), vi1 = new Intl.NumberFormat("vi-VN", { maximumFractionDigits: 1 });
    function t0(v) { return vi.format(Math.round(+v || 0)); }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function iso(d) { if (!d) return null; return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function ddmm(s) { if (!s) return ""; var p = String(s).slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] + "/" + p[0] : s; }
    function napXlsx() { return w.XLSX ? $.Deferred().resolve().promise() : $.ajax({ url: "/lib/sheetjs/xlsx.full.min.js", dataType: "script", cache: true }); }

    var S = { seq: 0, d: null, $r: null };

    function loc() {
        var tu = $("#FilterTuNgay").data("kendoDatePicker"), den = $("#FilterDenNgay").data("kendoDatePicker"), da = $("#FilterDuAnId").data("kendoDropDownList");
        return { TuNgay: iso(tu && tu.value()), DenNgay: iso(den && den.value()), DuAnId: (da && da.value()) || null, TenDuAn: da && da.value() ? da.text() : "" };
    }

    function xem() {
        var L = loc(), my = ++S.seq;
        if (!L.TuNgay || !L.DenNgay) { S.$r.html("<div class='tknc-trong'><i class='far fa-calendar-times'></i><p>Chọn Từ ngày và Đến ngày.</p></div>"); return; }
        S.$r.html("<div class='tknc-trong'><i class='fas fa-spinner fa-spin'></i><p>Đang tổng hợp chi phí theo nguồn…</p></div>");
        $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/dh-tonghop", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false,
            data: JSON.stringify({ TuNgay: L.TuNgay, DenNgay: L.DenNgay, DuAnId: L.DuAnId }) })
            .done(function (r) {
                if (my !== S.seq) return;
                if (!r || !r.Success) { loi((r && r.Message) || "Không lấy được số liệu."); return; }
                S.d = r.Result || {}; S.L = L; ve();
            })
            .fail(function (x) { if (my === S.seq) loi(x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : "Mất kết nối máy chủ."); });
    }
    function loi(m) { S.d = null; S.$r.html("<div class='tknc-trong is-loi'><i class='fas fa-exclamation-triangle'></i><p>" + E(m) + "</p></div>"); }

    function ve() {
        var d = S.d, T = d.Tong || {}, L = S.L, tong = +T.ChiPhiKy || 0;
        var duAn = (d.DuAn || []).filter(function (x) { return (+x.ChiPhiKy || 0) !== 0; }).sort(function (a, b) { return (+b.ChiPhiKy || 0) - (+a.ChiPhiKy || 0); });
        var thang = (d.Thang || []).filter(function (m) { return (+m.ChiPhi || 0) !== 0; }), khoan = d.Khoan || [];
        if (!tong && !duAn.length) {
            S.$r.html("<div class='tknc-trong'><i class='fas fa-inbox'></i><p>Không có khoản chi nào từ " + ddmm(L.TuNgay) + " đến " + ddmm(L.DenNgay) + (L.TenDuAn ? " · " + E(L.TenDuAn) : "") + ".</p></div>");
            return;
        }
        var h = "<div class='tknc-dau'><div><b>Tổng chi theo nguồn</b><small>Từ " + ddmm(L.TuNgay) + " đến " + ddmm(L.DenNgay) + (L.TenDuAn ? " · " + E(L.TenDuAn) : " · " + duAn.length + " dự án có chi") +
            " · cùng số màn Tổng hợp – Đối chiếu – Quyết toán</small></div><button type='button' class='btn btn-outline-primary tknc-excel'><i class='far fa-file-excel'></i> Xuất Excel</button></div>";
        // thẻ: tổng + từng nguồn
        h += "<div class='tknc-the'><div class='tknc-o is-tong'><span><i class='fas fa-coins'></i>Tổng chi</span><b>" + t0(tong) + "</b><small>đồng</small></div>";
        NGUON.forEach(function (n) {
            var v = +T[n[0] + "Ky"] || 0;
            h += "<div class='tknc-o" + (v ? "" : " is-0") + "' title='" + E(n[1] + " — " + n[3]) + "'><span><i class='fas " + n[2] + "'></i>" + n[1] + "</span><b>" + t0(v) + "</b><small>" +
                (tong ? vi1.format(100 * v / tong) + "% tổng chi" : "—") + "</small></div>";
        });
        h += "</div>";
        if (+d.MucXem < 2) h += "<p class='tknc-ghi'><i class='far fa-info-circle'></i> Bạn chưa có quyền xem lương — cột Nhân công không tính lương nhân sự.</p>";
        // theo tháng
        if (thang.length) {
            h += "<h6 class='tknc-h'><i class='far fa-calendar-alt'></i> Theo tháng</h6><div class='tknc-cuon'><table class='tknc-bang'><thead><tr><th>Tháng</th>" +
                NGUON.map(function (n) { return "<th class='so'>" + n[1] + "</th>"; }).join("") + "<th class='so'>Tổng chi</th></tr></thead><tbody>";
            thang.forEach(function (m) {
                h += "<tr><td>T" + m.Thang + "/" + m.Nam + "</td>" + NGUON.map(function (n) { return "<td class='so'>" + t0(m[n[0]]) + "</td>"; }).join("") + "<td class='so'><b>" + t0(m.ChiPhi) + "</b></td></tr>";
            });
            h += "</tbody><tfoot><tr><td>Cộng</td>" + NGUON.map(function (n) { return "<td class='so'>" + t0(T[n[0] + "Ky"]) + "</td>"; }).join("") + "<td class='so'>" + t0(tong) + "</td></tr></tfoot></table></div>";
        }
        // theo dự án
        if (duAn.length) {
            h += "<h6 class='tknc-h'><i class='far fa-folder-open'></i> Theo dự án <small>(" + duAn.length + " dự án có chi, nhiều nhất trước)</small></h6><div class='tknc-cuon'><table class='tknc-bang'><thead><tr><th>STT</th><th>Dự án</th>" +
                NGUON.map(function (n) { return "<th class='so'>" + n[1] + "</th>"; }).join("") + "<th class='so'>Tổng chi</th><th class='so'>% tổng</th></tr></thead><tbody>";
            duAn.forEach(function (x, i) {
                h += "<tr><td class='stt'>" + (i + 1) + "</td><td class='ten'><b>" + E(x.MaDuAn) + "</b><span>" + E(x.TenDuAn) + "</span></td>" +
                    NGUON.map(function (n) { return "<td class='so'>" + t0(x[n[0] + "Ky"]) + "</td>"; }).join("") +
                    "<td class='so'><b>" + t0(x.ChiPhiKy) + "</b></td><td class='so'>" + (tong ? vi1.format(100 * x.ChiPhiKy / tong) + "%" : "—") + "</td></tr>";
            });
            h += "</tbody></table></div>";
        }
        // chi tiết khoản (khi chọn một dự án — SP chỉ trả chi tiết cho một dự án; SP ghi chi là số âm theo dòng tiền → đổi dấu để hiện số chi dương)
        if (L.DuAnId) {
            h += "<h6 class='tknc-h'><i class='far fa-list-alt'></i> Chi tiết khoản chi <small>(" + khoan.length + " khoản)</small></h6>";
            if (!khoan.length) h += "<p class='tknc-ghi'>Không có khoản chi chi tiết trong kỳ (lương phân bổ theo giờ công không có dòng khoản).</p>";
            else {
                h += "<div class='tknc-cuon'><table class='tknc-bang'><thead><tr><th>Ngày</th><th>Nguồn</th><th>Nội dung</th><th>Trạng thái</th><th class='so'>Số tiền</th></tr></thead><tbody>" +
                    khoan.map(function (k) { return "<tr><td>" + ddmm(k.Ngay) + "</td><td>" + E(tenNguon(k.Nguon)) + "</td><td>" + E(k.NoiDung) + "</td><td>" + E(k.TrangThai) + "</td><td class='so'>" + t0(-(+k.SoTien || 0)) + "</td></tr>"; }).join("") +
                    "</tbody></table></div>";
            }
        } else h += "<p class='tknc-ghi'><i class='far fa-lightbulb'></i> Chọn một dự án ở bộ lọc để xem chi tiết từng khoản chi.</p>";
        S.$r.html(h);
    }
    function tenNguon(m) {
        var k = { NC: "Nhân công (lương)", CTV: "Cộng tác viên", DNTT: "Đề nghị thanh toán", CTP: "Công tác phí", CHI: "Phiếu chi", TUCHI: "Chi phí tự chi", DK: "Chi định kỳ" };
        return k[String(m || "").toUpperCase()] || m || "";
    }

    function excel() {
        if (!S.d) return;
        var d = S.d, T = d.Tong || {}, L = S.L, hdr = NGUON.map(function (n) { return n[1]; });
        var s1 = [["THỐNG KÊ CHI THEO NGUỒN"], ["Từ " + ddmm(L.TuNgay) + " đến " + ddmm(L.DenNgay) + (L.TenDuAn ? " · " + L.TenDuAn : "")], [],
            ["Nguồn chi", "Số tiền (đ)", "% tổng chi"]];
        var tong = +T.ChiPhiKy || 0;
        NGUON.forEach(function (n) { var v = +T[n[0] + "Ky"] || 0; s1.push([n[1], v, tong ? Math.round(1000 * v / tong) / 10 : 0]); });
        s1.push(["Tổng chi", tong, 100]);
        var s2 = [["Tháng"].concat(hdr, ["Tổng chi"])];
        (d.Thang || []).forEach(function (m) { s2.push(["T" + m.Thang + "/" + m.Nam].concat(NGUON.map(function (n) { return +m[n[0]] || 0; }), [+m.ChiPhi || 0])); });
        var s3 = [["STT", "Mã dự án", "Tên dự án"].concat(hdr, ["Tổng chi"])];
        (d.DuAn || []).filter(function (x) { return (+x.ChiPhiKy || 0) !== 0; }).sort(function (a, b) { return b.ChiPhiKy - a.ChiPhiKy; })
            .forEach(function (x, i) { s3.push([i + 1, x.MaDuAn, x.TenDuAn].concat(NGUON.map(function (n) { return +x[n[0] + "Ky"] || 0; }), [+x.ChiPhiKy || 0])); });
        var ds = [{ ten: "Theo nguon", dong: s1 }, { ten: "Theo thang", dong: s2 }, { ten: "Theo du an", dong: s3 }];
        if (L.DuAnId) ds.push({ ten: "Chi tiet khoan", dong: [["Ngày", "Nguồn", "Nội dung", "Trạng thái", "Số tiền"]].concat((d.Khoan || []).map(function (k) { return [ddmm(k.Ngay), tenNguon(k.Nguon), k.NoiDung || "", k.TrangThai || "", -(+k.SoTien || 0)]; })) });
        napXlsx().done(function () {
            var wb = XLSX.utils.book_new();
            ds.forEach(function (s) { XLSX.utils.book_append_sheet(wb, XLSX.utils.aoa_to_sheet(s.dong), s.ten); });
            XLSX.writeFile(wb, "ThongKeChi_TheoNguon_" + L.TuNgay + "_" + L.DenNgay + ".xlsx");
        }).fail(function () { if (w.showErrorNotify) w.showErrorNotify("Không nạp được thư viện Excel."); });
    }

    /* chế độ: NGUON (mặc định) | PHIEU (báo cáo phiếu chi cũ) — nhớ theo trình duyệt */
    function cheDo(m) {
        var nguon = m !== "PHIEU";
        $(".tknc-gat button").removeClass("is-on").filter("[data-m='" + (nguon ? "NGUON" : "PHIEU") + "']").addClass("is-on");
        $(".tk-rp").toggleClass("tknc-nguon", nguon);
        $(".tknc-chiphieu").toggle(!nguon);
        $(".tk-rp-bc").toggle(!nguon); S.$r.toggle(nguon);
        try { localStorage.setItem("sb-tknc-chedo", nguon ? "NGUON" : "PHIEU"); } catch (e) { }
        if (nguon && !S.d) xem();
    }

    /* 14/12: trang còn view cũ (chưa deploy FE.dll) → tự dựng nút gạt, khung kết quả, đánh dấu ô lọc phiếu chi, móc nút «Xem báo cáo». View mới đã có sẵn thì bỏ qua. */
    function dungKhung() {
        var $tk = $(".tk-rp"); if (!$tk.length) return;
        if (!$(".tknc-gat").length) $tk.find(".tk-rp-dau").first().append('<div class="tknc-gat" role="tablist" aria-label="Kiểu thống kê"><button type="button" data-m="NGUON" role="tab"><i class="fas fa-layer-group mr-1" aria-hidden="true"></i>Theo nguồn chi</button><button type="button" data-m="PHIEU" role="tab"><i class="fas fa-receipt mr-1" aria-hidden="true"></i>Phiếu chi</button></div>');
        $tk.find(".tk-rp-loc label").each(function () { var t = $.trim($(this).children("span").first().text()); if (t === "Loại phiếu" || t === "Người chi") $(this).addClass("tknc-chiphieu"); });
        if (!$("#tkncKetQua").length) $('<section id="tkncKetQua" class="tknc-kq" aria-live="polite" style="display:none"></section>').insertAfter($tk.find(".tk-rp-bc").first());
        var goc = w.btnXem_Click;
        if (typeof goc === "function" && !goc.__tknc) { var moi = function () { if (w.SBTkNguonChi && w.SBTkNguonChi.xem()) return; return goc.apply(this, arguments); }; moi.__tknc = 1; w.btnXem_Click = moi; }
    }

    w.SBTkNguonChi = {
        init: function () {
            if (S.khoiTao) return; S.khoiTao = 1;
            dungKhung();
            S.$r = $("#tkncKetQua");
            $(document).on("click", ".tknc-gat button", function () { cheDo($(this).data("m")); });
            $(document).on("click", ".tknc-excel", excel);
            var m = "NGUON"; try { m = localStorage.getItem("sb-tknc-chedo") || "NGUON"; } catch (e) { }
            cheDo(m);
        },
        xem: function () { if ($(".tk-rp").hasClass("tknc-nguon")) { xem(); return true; } return false; }
    };
})(window, jQuery);
