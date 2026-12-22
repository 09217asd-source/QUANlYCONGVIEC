/* sb-quatrinh-bac.js (03/12/2026) — QUÁ TRÌNH BẬC LƯƠNG theo THANG BẢNG LƯƠNG, dùng chung ThongTinNhanSu ↔ Lương (MỘT NGUỒN)
   - Danh sách: /Luong/TncnApi/qt-ns (sp_HR_QuaTrinhBac_TheoNguoi — HR_QUATRINH_BACLUONG + VTVL + chức vụ).
   - «Thêm / đổi bậc»: ĐÚNG luồng của Sổ lương — qt-them-goiy GOIY (chức vụ nhóm theo vị trí thang) / XEM (bậc · hệ số · Lmin · mức đóng
     theo phiên bản thang tại «từ ngày», rà soát áp dụng từng tháng) → qt-them GHI (khép dòng trước, ghi Lương CB nếu chọn, tháng đã chi giữ
     nguyên chỉ đánh dấu, lưu lịch sử, phục hồi được ở Sổ lương). Quyền = quyền chức năng Lương (xem / cập nhật).
   Màu theo theme-*; hộp thoại có nút đóng. */
(function (w, $) {
    if (w.SBQuaTrinhBac) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var so = function (v) { return v == null || v === "" ? "—" : (+v).toLocaleString("vi-VN", { maximumFractionDigits: 4 }); };
    var ngay = function (s) { if (!s) return ""; var p = String(s).slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] + "/" + p[0] : s; };
    function goi(op, d) {
        var h = new Date();
        return $.ajax({ url: "/Luong/TncnApi/" + op, type: "POST", contentType: "application/json", dataType: "json", global: false,
                        data: JSON.stringify($.extend({ Nam: h.getFullYear(), Thang: h.getMonth() + 1 }, d || {})) })
            .then(function (r) { return r && r.IsSuccess ? { d: r.Data, q: r.Quyen || {} } : $.Deferred().reject((r && r.Message) || "Không thực hiện được."); });
    }
    function css() {
        if (document.getElementById("sbQtbCss")) return;
        var s = document.createElement("style"); s.id = "sbQtbCss";
        s.textContent = ".qtb-dau{display:flex;align-items:center;gap:10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);padding-bottom:8px;margin-bottom:10px}" +
            ".qtb-dau h2{font-size:14.5px;font-weight:700;margin:0;color:var(--text-title-color,#35445c);flex:1;min-width:0}.qtb-dau h2 i{color:var(--primary-color,#3166b3);margin-right:8px}" +
            ".qtb-dau small{font-weight:400;color:var(--font-color,#8a94a3);margin-left:6px}" +
            ".qtb-nut{height:41px;padding:0 14px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-weight:600;cursor:pointer;white-space:nowrap}" +
            ".qtb-nut.chinh{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:#fff}" +
            ".qtb-bang{width:100%;border-collapse:collapse;font-size:13px}.qtb-bang th{font-weight:600;color:var(--font-color,#6b7686);background:var(--bg-color-grid,#f7f9fd);padding:8px;text-align:left;white-space:nowrap}" +
            ".qtb-bang td{padding:8px;border-top:1px solid var(--border-color-grid,#ecf0f5);color:var(--text-color,#4c5768);vertical-align:top}.qtb-bang td.n{text-align:right;white-space:nowrap}" +
            ".qtb-bang tr.hh td{background:color-mix(in srgb,var(--primary-color,#3166b3) 7%,var(--color-white,#fff))}.qtb-hh{font-size:11px;color:var(--primary-color,#3166b3);font-weight:600}" +
            ".qtb-ly{min-width:200px;max-width:320px}.qtb-ly span{display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden}.qtb-bang td:first-child,.qtb-bang td:nth-child(2){white-space:nowrap}" +
            ".qtb-mo{color:var(--font-color,#8a94a3)}.qtb-ten{min-width:200px;max-width:280px}.qtb-ten small{display:block;color:var(--font-color,#8a94a3)}.qtb-trong{padding:16px;text-align:center;color:var(--font-color,#8a94a3)}" +
            ".qtb-man{position:fixed;inset:0;z-index:20000;background:rgba(15,23,42,.35);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".qtb-hop{background:var(--color-white,#fff);border-radius:14px;width:min(760px,100%);max-height:92vh;display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}" +
            ".qtb-hop header{display:flex;align-items:center;gap:8px;padding:12px 16px;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}.qtb-hop header b{flex:1;color:var(--text-title-color,#35445c)}" +
            ".qtb-x{width:41px;height:41px;border:0;background:none;font-size:22px;color:var(--font-color,#8a94a3);cursor:pointer;border-radius:8px}" +
            ".qtb-than{padding:14px 16px;overflow:auto}.qtb-chan{display:flex;justify-content:flex-end;gap:10px;padding:12px 16px;border-top:1px solid var(--border-color-grid,#ecf0f5)}" +
            ".qtb-luoi{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:10px 14px}.qtb-luoi label{display:flex;flex-direction:column;gap:4px;font-size:13px;color:var(--font-color,#6b7686);margin:0}" +
            ".qtb-luoi label.rong{grid-column:1/-1}.qtb-luoi input,.qtb-luoi select{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;font-size:13px;min-width:0;width:100%;color:var(--text-color,#4c5768);background:var(--color-white,#fff)}" +
            ".qtb-luoi label.chk{flex-direction:row;align-items:center;gap:8px}.qtb-luoi label.chk input{width:auto;height:auto}" +
            ".qtb-xem{margin-top:12px}.qtb-xem .do{color:var(--color-danger,#d9534f)}.qtb-ghichu{font-size:13px;color:var(--font-color,#8a94a3);margin:0 0 10px}";
        document.head.appendChild(s);
    }

    function mount(el) {
        css();
        var $r = $(el), ns = $r.data("nhansu"), xemOnly = String($r.data("xem")) === "1", hoTen = $r.data("hoten") || "";
        if (!ns) { $r.html("<div class='qtb-trong'>Lưu hồ sơ trước, sau đó thêm quá trình bậc lương.</div>"); return; }
        function nap(napLaiLCB) {
            $r.html("<div class='qtb-trong'>Đang tải quá trình bậc lương…</div>");
            goi("qt-ns", { NhanSuId: ns }).then(function (k) {
                // sau khi thêm / đổi bậc có ghi Lương CB: nạp lại lưới «Lương cơ bản» của popup để lần Lưu hồ sơ sau không ghi đè số mới bằng số cũ
                var g = napLaiLCB && w.jQuery && $("#gridDataLuongCoBan").data("kendoGrid");
                if (g && k.d && k.d.LuongCB) g.dataSource.data(k.d.LuongCB.map(function (x) { return { Id: x.Id, NhanSuId: x.NhanSuId, LuongCoBan: x.LuongCoBan, NgayApDung: kendo.parseDate(x.NgayApDung, "yyyy-MM-dd"), GhiChu: x.GhiChu || "" }; }));
                var ds = (k.d && k.d.Dong) || [], suaDuoc = !xemOnly && (k.q.IsThem || k.q.IsCapNhat);
                var h = "<div class='qtb-dau'><h2><i class='fas fa-layer-group' aria-hidden='true'></i>Quá trình bậc lương<small>theo Thang bảng lương — dùng chung với chức năng Lương</small></h2>" +
                    (suaDuoc ? "<button type='button' class='qtb-nut chinh' data-qtb-them><i class='fas fa-plus' aria-hidden='true'></i> Thêm / đổi bậc</button>" : "") + "</div>";
                h += ds.length ? "<div class='table-responsive'><table class='qtb-bang'><thead><tr><th>Từ ngày</th><th>Đến ngày</th><th>Vị trí (thang) · chức vụ</th><th>Bậc</th><th>Hệ số × Lmin</th><th>Mức đóng</th><th>Lý do</th></tr></thead><tbody>" +
                    ds.map(function (x) {
                        return "<tr" + (x.HienHanh ? " class='hh'" : "") + "><td>" + ngay(x.TuNgay) + (x.HienHanh ? "<div class='qtb-hh'>đang áp dụng</div>" : "") + "</td><td>" + (x.DenNgay ? ngay(x.DenNgay) : "<span class='qtb-mo'>nay</span>") + "</td>" +
                            "<td class='qtb-ten'>" + E(x.TenChucVu || "—") + "<small>" + E([x.MaVTVL, x.TenVTVL].filter(Boolean).join(" · ")) + "</small></td>" +
                            "<td>" + (x.Bac != null ? x.Bac + (x.SoBac ? "/" + x.SoBac : "") : "—") + "</td><td class='n'>" + so(x.HeSo) + " × " + so(x.Lmin) + "</td><td class='n'><b>" + so(x.MucDong) + "</b></td>" +
                            "<td class='qtb-ly'><span title='" + E(x.LyDo || x.Loai || "") + "'>" + E(x.LyDo || x.Loai || "") + "</span></td></tr>";
                    }).join("") + "</tbody></table></div>"
                    : "<div class='qtb-trong'>Chưa có quá trình bậc lương theo thang bảng lương." + (suaDuoc ? " Bấm «Thêm / đổi bậc» để xếp bậc." : "") + "</div>";
                $r.html(h);
            }, function (m) { $r.html("<div class='qtb-trong'>" + E(m) + "</div>"); });
        }
        $r.off(".qtb").on("click.qtb", "[data-qtb-them]", function () { moThem(ns, hoTen, function () { nap(true); }); });
        nap();
    }

    function moThem(ns, hoTen, xong) {
        css();   // gọi thẳng từ trang khác (Thang bảng lương cá nhân) cũng có kiểu hộp thoại
        goi("qt-them-goiy", { HanhDong: "GOIY" }).then(function (k) {
            var gy = k.d || {}, n0 = (gy.NhanSu || []).filter(function (n) { return String(n.NhanSuId).toLowerCase() === String(ns).toLowerCase(); })[0] || {};
            var h0 = new Date(), tu0 = h0.getFullYear() + "-" + ("0" + (h0.getMonth() + 1)).slice(-2) + "-01";
            var nhom = {}, thu = [];
            (gy.ChucVu || []).forEach(function (c) { var k2 = c.VTVLId ? (c.MaVTVL || "") + " · " + (c.TenVTVL || "") : "⚠ Chưa gắn thang"; if (!nhom[k2]) { nhom[k2] = []; thu.push(k2); } nhom[k2].push(c); });
            var cvOpt = "<option value=''>— chọn chức vụ —</option>" + thu.map(function (k2) { return "<optgroup label='" + E(k2) + "'>" + nhom[k2].map(function (c) { return "<option value='" + E(c.ChucVuId) + "'" + (c.VTVLId ? "" : " disabled") + ">" + E(c.TenChucVu) + "</option>"; }).join("") + "</optgroup>"; }).join("");
            var $m = $("<div class='qtb-man' role='dialog' aria-modal='true' aria-label='Thêm / đổi bậc lương'><div class='qtb-hop'><header><i class='fas fa-layer-group' style='color:var(--primary-color)' aria-hidden='true'></i><b>Thêm / đổi bậc — " + E(hoTen || n0.HoTen || "") + "</b><button type='button' class='qtb-x' aria-label='Đóng'>&times;</button></header>" +
                "<div class='qtb-than'><p class='qtb-ghichu'>Cùng chức năng «Thêm dòng Quá trình thâm niên» của Lương: bậc · hệ số · Lmin · mức đóng tính theo Thang bảng lương (phiên bản hiệu lực tại «từ ngày»). Tháng đã chi trả giữ nguyên số thực chi, chỉ đánh dấu.</p>" +
                "<div class='qtb-luoi'><label>Từ ngày<input class='qtb-tu' type='date' value='" + tu0 + "'></label>" +
                "<label class='rong'>Chức vụ — theo vị trí việc làm của Thang bảng lương<select class='qtb-cv'>" + cvOpt + "</select></label>" +
                "<label>Bậc<select class='qtb-bac'><option value=''>tự động</option></select></label>" +
                "<label>Mức đóng (bỏ trống = theo thang)<input class='qtb-muc' type='text' inputmode='numeric' autocomplete='off'></label>" +
                "<label class='chk rong'><input class='qtb-ap' type='checkbox' checked> Ghi Lương cơ bản = mức đóng từ «từ ngày» (cập nhật luôn bảng Lương cơ bản phía trên)</label>" +
                "<label class='rong'>Lý do<input class='qtb-ly' type='text' autocomplete='off' placeholder='vd: lên bậc 3 · bổ nhiệm trưởng phòng'></label></div>" +
                "<div class='qtb-xem'><p class='qtb-ghichu'>Chọn từ ngày và chức vụ để xem trước.</p></div></div>" +
                "<div class='qtb-chan'><button type='button' class='qtb-nut' data-dong>Đóng</button><button type='button' class='qtb-nut chinh' data-luu disabled><i class='fas fa-save' aria-hidden='true'></i> Lưu & rà soát áp dụng</button></div></div></div>");
            $("body").append($m);
            if (n0.QtChucVuId || n0.ChucVuId) $m.find(".qtb-cv").val(n0.QtChucVuId || n0.ChucVuId);
            var kq = null, hen;
            function thamSo() {
                var muc = $.trim($m.find(".qtb-muc").val()).replace(/[.\s]/g, "");
                return { NhanSuId: ns, TuNgay: $m.find(".qtb-tu").val(), ChucVuId: $m.find(".qtb-cv").val() || null, Bac: $m.find(".qtb-bac").val() ? +$m.find(".qtb-bac").val() : null,
                         MucDong: muc ? +muc : null, ApLuongCB: $m.find(".qtb-ap").prop("checked") ? 1 : 0, LyDo: $.trim($m.find(".qtb-ly").val()) || null };
            }
            function xem() {
                clearTimeout(hen); hen = setTimeout(function () {
                    var t = thamSo(); kq = null; $m.find("[data-luu]").prop("disabled", true);
                    if (!t.TuNgay || !t.ChucVuId) return;
                    goi("qt-them-goiy", $.extend({ HanhDong: "XEM" }, t)).then(function (k2) {
                        var d = kq = k2.d || {}, $b = $m.find(".qtb-bac"), bc = $b.val();
                        $b.html("<option value=''>tự động (" + (d.Bac || 1) + ")</option>" + Array.apply(null, { length: d.SoBac || 9 }).map(function (_, i) { return "<option value='" + (i + 1) + "'>Bậc " + (i + 1) + "</option>"; }).join("")).val(bc);
                        var tr = d.DongTruoc, rs = d.RaSoat || [];
                        var x = "<table class='qtb-bang'><tbody><tr><th>Vị trí (thang)</th><td>" + E((d.TenVTVL || "") + (d.MaVTVL ? " (" + d.MaVTVL + ")" : "")) + (d.PhienBanTu ? " · phiên bản từ " + ngay(d.PhienBanTu) : "") + "</td></tr>" +
                            "<tr><th>Bậc × hệ số × Lmin</th><td><b>" + d.Bac + "/" + d.SoBac + " × " + so(d.HeSo) + " × " + so(d.Lmin) + "</b></td></tr>" +
                            "<tr><th>Mức đóng</th><td><b>" + so(d.MucDong) + "</b>" + (d.MucThang != null && Math.abs((+d.MucDong) - (+d.MucThang)) >= 1 ? " (theo thang " + so(d.MucThang) + ")" : "") + "</td></tr>" +
                            "<tr><th>Hiệu lực</th><td>" + ngay(d.TuNgay) + " → " + (d.DenNgay ? ngay(d.DenNgay) : "nay") + (tr ? " · dòng trước (từ " + ngay(tr.TuNgay) + ", bậc " + (tr.Bac || "") + ") kết thúc trước ngày này" : "") + "</td></tr>" +
                            (d.CanhBao ? "<tr><th>⚠ Lưu ý</th><td class='do'>" + E(d.CanhBao) + "</td></tr>" : "") + "</tbody></table>";
                        if (rs.length) x += "<p class='qtb-ghichu' style='margin-top:10px'>Rà soát áp dụng " + rs.length + " tháng · tháng đã chi trả: " + (rs.filter(function (r) { return r.DaChiTra; }).map(function (r) { return r.Thang + "/" + r.Nam; }).join(", ") || "không") + " (giữ nguyên số thực chi).</p>";
                        $m.find(".qtb-xem").html(x); $m.find("[data-luu]").prop("disabled", false);
                    }, function (m) { $m.find(".qtb-xem").html("<p class='do'>" + E(m) + "</p>"); });
                }, 300);
            }
            function dong() { $m.remove(); $(document).off("keydown.qtb"); }
            $m.on("input change", "input, select", function (e) { if (!$(e.target).is(".qtb-ly")) xem(); });
            $m.on("click", ".qtb-x, [data-dong]", dong);
            $m.on("click", function (e) { if (e.target === $m[0]) dong(); });
            $(document).on("keydown.qtb", function (e) { if (e.key === "Escape") dong(); });
            $m.on("click", "[data-luu]", function () {
                if (!kq) return;
                if (!w.confirm("Thêm dòng quá trình từ " + ngay(kq.TuNgay) + ": bậc " + kq.Bac + "/" + kq.SoBac + ", mức đóng " + so(kq.MucDong) + "?\nTháng đã chi trả giữ nguyên số thực chi — chỉ đánh dấu. Lưu lịch sử, phục hồi được.")) return;
                var $n = $(this).prop("disabled", true);
                goi("qt-them", $.extend({ HanhDong: "GHI" }, thamSo())).then(function (k3) {
                    if (k3.d && k3.d.DemoKhongGhi) { if (w.showErrorNotify) showErrorNotify("Bản demo: không ghi dữ liệu thật."); $n.prop("disabled", false); return; }
                    dong(); if (w.showSuccessNotify) showSuccessNotify("Đã thêm dòng quá trình bậc lương (dùng chung với Lương)." + (thamSo().ApLuongCB ? " Đã nạp lại bảng Lương cơ bản." : ""));
                    if (xong) xong();
                }, function (m) { $n.prop("disabled", false); if (w.showErrorNotify) showErrorNotify(m); else alert(m); });
            });
            xem(); setTimeout(function () { $m.find(".qtb-tu").trigger("focus"); }, 50);
        }, function (m) { if (w.showErrorNotify) showErrorNotify(m); else alert(m); });
    }

    w.SBQuaTrinhBac = { mount: mount, moThem: moThem };
})(window, jQuery);
