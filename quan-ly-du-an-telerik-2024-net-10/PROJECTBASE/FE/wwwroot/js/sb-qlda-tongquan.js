/* =====================================================================================================
   11/12/2026 — QLDA › «01. Tổng quan» theo hình 19 «Mô tả smartbee» (màn /DashBoardDuAn).
   Thanh lọc (Năm · Loại dự án · Trạng thái · Phòng ban) + «Thêm dự án» (theo quyền Thêm Quản lý dự án);
   6 thẻ (Tổng số dự án · Giá trị hợp đồng · Doanh thu ghi nhận · Chi phí thực tế · Lợi nhuận tạm tính · Dòng tiền ròng);
   Tiến độ các dự án đang thực hiện (vòng) · Doanh thu – Chi phí theo tháng (cột + luỹ kế) · Dòng tiền dự án;
   Danh sách dự án trọng điểm · Cảnh báo & việc cần xử lý.
   Dữ liệu: /QuanLyCongViec/QldaTongQuan → BE qcv-vitri-duyet/qlda-tongquan → sp_QLDA_TongQuan (chỉ đọc).
   Tiền chỉ có khi được xem hợp đồng (máy chủ trả NULL) → thẻ / cột tiền tự ẩn.
   ===================================================================================================== */
(function (w, $) {
    "use strict";
    if (!$ || w.SBQldaTongQuan) return;
    var E = function (t) { return $("<i>").text(t == null ? "" : String(t)).html(); };
    var so = function (n) { return n == null ? "–" : Number(n).toLocaleString("vi-VN"); };
    var ty = function (n) { return n == null ? "–" : (Number(n) / 1e9).toLocaleString("vi-VN", { minimumFractionDigits: 2, maximumFractionDigits: 2 }) + " tỷ"; };
    var ng = function (x) { if (!x) return "–"; var d = new Date(String(x).slice(0, 10) + "T00:00:00"); return isNaN(d) ? "–" : String(d.getDate()).padStart(2, "0") + "/" + String(d.getMonth() + 1).padStart(2, "0") + "/" + d.getFullYear(); };
    var TT = { DUNG: ["Đúng tiến độ", "is-dung", "fa-check-circle"], SAP: ["Sắp đến hạn", "is-sap", "fa-exclamation-triangle"], TRE: ["Trễ hạn", "is-tre", "fa-times-circle"] };
    var ICON = { TRE: "fa-clock", SAPHAN: "fa-exclamation-triangle", VUOTCP: "fa-coins", DENHANTT: "fa-file-invoice-dollar", BAOHANH: "fa-shield-alt", COHOI: "fa-handshake" };

    function vong(d) {
        var t = d.Tong || 0, r = 52, cv = 2 * Math.PI * r, o = 0, s = "";
        [["Dung", "var(--qtq-dung)"], ["Sap", "var(--qtq-sap)"], ["Tre", "var(--qtq-tre)"]].forEach(function (k) {
            var v = d[k[0]] || 0; if (!t || !v) return;
            var l = cv * v / t; s += "<circle r='" + r + "' cx='70' cy='70' fill='none' stroke='" + k[1] + "' stroke-width='26' stroke-dasharray='" + Math.max(l - 2, 0) + " " + (cv - Math.max(l - 2, 0)) + "' stroke-dashoffset='" + (-o) + "' transform='rotate(-90 70 70)'/>"; o += l;
        });
        return "<svg viewBox='0 0 140 140' class='qtq-vong' role='img' aria-label='Tiến độ dự án'><circle r='" + r + "' cx='70' cy='70' fill='none' stroke='var(--qtq-nen)' stroke-width='26'/>" + s +
            "<text x='70' y='68' text-anchor='middle' class='qtq-vong-so'>" + t + "</text><text x='70' y='86' text-anchor='middle' class='qtq-vong-chu'>Dự án</text></svg>";
    }
    function cot(ds) {
        var W = 560, H = 220, L = 34, B = 24, T = 10, max = 0, lk = 0, luy = ds.map(function (x) { lk += Number(x.DoanhThu || 0); return lk; });
        ds.forEach(function (x) { max = Math.max(max, Number(x.DoanhThu || 0), Number(x.ChiPhi || 0)); }); max = Math.max(max, lk, 1);
        var buoc = Math.pow(10, Math.floor(Math.log10(max / 1e9 / 4 || 1))), tyMax = Math.ceil(max / 1e9 / buoc / 4) * buoc * 4 || 1;
        var y = function (v) { return T + (H - T - B) * (1 - v / 1e9 / tyMax); }, cw = (W - L) / 12, s = "";
        for (var i = 0; i <= 4; i++) { var v = tyMax * i / 4, yy = y(v * 1e9); s += "<line x1='" + L + "' x2='" + W + "' y1='" + yy + "' y2='" + yy + "' class='qtq-luoi'/><text x='" + (L - 6) + "' y='" + (yy + 4) + "' text-anchor='end' class='qtq-truc'>" + v.toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "</text>"; }
        ds.forEach(function (x, i) {
            var x0 = L + i * cw + cw * 0.18, bw = cw * 0.3;
            [[x.DoanhThu, "var(--qtq-dt)", 0, "Doanh thu"], [x.ChiPhi, "var(--qtq-cp)", 1, "Chi phí"]].forEach(function (c) {
                var v = Number(c[0] || 0), yy = y(v); if (v > 0) s += "<rect x='" + (x0 + c[2] * (bw + 2)) + "' y='" + yy + "' width='" + bw + "' height='" + Math.max(H - B - yy, 0) + "' rx='2' fill='" + c[1] + "'><title>T" + x.Thang + " · " + c[3] + ": " + so(v) + " đ</title></rect>";
            });
            s += "<text x='" + (L + i * cw + cw / 2) + "' y='" + (H - 6) + "' text-anchor='middle' class='qtq-truc'>T" + x.Thang + "</text>";
        });
        s += "<polyline fill='none' stroke='var(--qtq-lk)' stroke-width='2' points='" + luy.map(function (v, i) { return (L + i * cw + cw / 2) + "," + y(v); }).join(" ") + "'/>";
        luy.forEach(function (v, i) { s += "<circle cx='" + (L + i * cw + cw / 2) + "' cy='" + y(v) + "' r='3.5' fill='var(--card-bg,#fff)' stroke='var(--qtq-lk)' stroke-width='2'><title>Luỹ kế T" + (i + 1) + ": " + so(v) + " đ</title></circle>"; });
        return "<svg viewBox='0 0 " + W + " " + H + "' class='qtq-cot' role='img' aria-label='Doanh thu – chi phí theo tháng (tỷ đồng)'>" + s + "</svg>";
    }

    function mo($el, opt) {
        opt = opt || {};
        var nam = new Date().getFullYear(), loc = { nam: nam, loai: "", tt: "", pb: "", pv: "" }, daVeLoc = false;
        // 11/12/2026 khuya — chủ dự án chọn «Xem theo» 3 nút: Dự án của tôi (Leader) · Phòng (Trưởng phòng) · Toàn công ty (QLDA / BGĐ / Kế toán);
        // SP trả phạm vi được phép (result set 8); mặc định = phạm vi rộng nhất như trước; chỉ 1 nút thì ẩn thanh. Quyền / tiền không đổi.
        $el.addClass("qtq").html("<div class='lc-bar qtq-xemtheo' data-q-pv hidden><div class='lc-switch' role='tablist' aria-label='Xem theo'></div></div><div class='qtq-loc'>" +
            "<label class='qtq-o'><i class='far fa-calendar-alt' aria-hidden='true'></i><select class='form-control' data-q='nam' aria-label='Năm'>" +
            [nam + 1, nam, nam - 1, nam - 2, nam - 3].map(function (n) { return "<option value='" + n + "'" + (n === nam ? " selected" : "") + ">Năm " + n + "</option>"; }).join("") + "</select></label>" +
            "<label class='qtq-o'><i class='far fa-folder' aria-hidden='true'></i><select class='form-control' data-q='loai' aria-label='Loại dự án'><option value=''>Tất cả loại dự án</option></select></label>" +
            "<label class='qtq-o'><i class='fas fa-chart-line' aria-hidden='true'></i><select class='form-control' data-q='tt' aria-label='Trạng thái'><option value=''>Tất cả trạng thái</option><option value='DUNG'>Đúng tiến độ</option><option value='SAP'>Sắp trễ hạn</option><option value='TRE'>Trễ hạn</option></select></label>" +
            "<label class='qtq-o'><i class='far fa-user-friends' aria-hidden='true'></i><select class='form-control' data-q='pb' aria-label='Phòng ban'><option value=''>Tất cả phòng ban</option></select></label>" +
            (opt.them ? "<button type='button' class='btn btn-primary qtq-them' data-q-them><i class='fas fa-plus' aria-hidden='true'></i> Thêm dự án</button>" : "") +
            "</div><div data-q-noi><div class='sb-hu-khung' style='padding:12px' aria-busy='true' aria-label='Đang tải'><i></i><i></i><i></i></div></div>");

        function vePhamVi(p) {
            if (!p) return;
            var ds = [];
            if (p.CoToi) ds.push(["TOI", "fa-user-tie", "Dự án của tôi"]);
            if (p.CoPhong) ds.push(["PHONG", "fa-users", "Phòng"]);
            ds.push(["", p.CoCongTy ? "fa-building" : "fa-folder-open", p.CoCongTy ? "Toàn công ty" : "Dự án tham gia"]);
            var $b = $el.find("[data-q-pv]"), dang = p.Dang === "TOI" || p.Dang === "PHONG" ? p.Dang : "";
            $b.prop("hidden", ds.length < 2).find(".lc-switch").html(ds.map(function (x) {
                return "<button type='button' role='tab' data-q-pvx='" + x[0] + "' aria-selected='" + (x[0] === dang) + "'><i class='fas " + x[1] + "' aria-hidden='true'></i> " + x[2] + "</button>";
            }).join(""));
        }
        function ve(D) {
            vePhamVi((D[7] || [])[0]);
            var a = (D[0] || [])[0] || {}, t = (D[1] || [])[0] || {}, th = D[2] || [], top = D[3] || [], cb = D[4] || [], tien = !!a.XemTien;
            if (!daVeLoc) {
                daVeLoc = true;
                $el.find("[data-q='loai']").append((D[5] || []).map(function (x) { return "<option value='" + x.Id + "'>" + E(x.TenGoi) + "</option>"; }).join(""));
                $el.find("[data-q='pb']").append((D[6] || []).map(function (x) { return "<option value='" + x.Id + "'>" + E(x.TenGoi) + "</option>"; }).join(""));
            }
            var tang = a.TongDuAnNamTruoc ? Math.round(100 * (a.TongDuAn - a.TongDuAnNamTruoc) / a.TongDuAnNamTruoc) : null;
            var bien = a.DoanhThu ? (100 * a.LoiNhuan / a.DoanhThu) : null;
            var the = function (ic, mau, ten, gt, phu) { return "<div class='qtq-the'><span class='qtq-ic " + mau + "' aria-hidden='true'><i class='fas " + ic + "'></i></span><div><small>" + ten + "</small><b>" + gt + "</b>" + (phu || "") + "</div></div>"; };
            // 12/12/2026 khuya «lấp đầy»: không xem tiền → bọc thẻ + khối tiến độ một hàng (.qtq-gonhang, CSS ở view)
            var h = (tien ? "" : "<div class='qtq-gonhang'>") + "<div class='qtq-the6" + (tien ? "" : " is-gon") + "'>" +
                the("fa-folder-open", "c1", "Tổng số dự án", so(a.TongDuAn), tang == null ? "" : "<em class='" + (tang >= 0 ? "is-tang" : "is-giam") + "'>" + (tang >= 0 ? "▲ +" : "▼ ") + tang + "%</em>") +
                (tien ? the("fa-handshake", "c2", "Giá trị hợp đồng", ty(a.GiaTriHD)) + the("fa-chart-bar", "c3", "Doanh thu ghi nhận", ty(a.DoanhThu)) +
                    the("fa-coins", "c4", "Chi phí thực tế", ty(a.ChiPhi)) +
                    the("fa-chart-line", "c5", "Lợi nhuận tạm tính", ty(a.LoiNhuan), bien == null ? "" : "<em class='is-tang'>Biên LN: " + bien.toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%</em>") +
                    the("fa-money-bill-wave", "c6", "Dòng tiền ròng", (a.DongTienRong > 0 ? "+" : "") + ty(a.DongTienRong)) : "") + "</div>";
            var pt = function (v) { return t.Tong ? (100 * (v || 0) / t.Tong).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%" : "0%"; };
            h += "<div class='qtq-hang" + (tien ? "" : " is-gon") + "'>" +
                "<section class='qtq-khung'><h3><i class='fas fa-chart-pie' aria-hidden='true'></i> Tiến độ các dự án đang thực hiện (" + (t.Tong || 0) + ")</h3><div class='qtq-td'>" + vong(t) +
                "<ul>" + [["Dung", "Đúng tiến độ", "is-dung", "DUNG"], ["Sap", "Sắp trễ hạn", "is-sap", "SAP"], ["Tre", "Trễ hạn", "is-tre", "TRE"]].map(function (k) {
                    return "<li><button type='button' data-q-tt='" + k[3] + "'><i class='qtq-cham " + k[2] + "'></i>" + k[1] + "<b>" + (t[k[0]] || 0) + " dự án</b><span>(" + pt(t[k[0]]) + ")</span></button></li>"; }).join("") + "</ul></div></section>" +
                (tien ? "<section class='qtq-khung'><h3><i class='fas fa-chart-bar' aria-hidden='true'></i> Doanh thu – Chi phí theo tháng <small>(tỷ đồng)</small></h3>" +
                    "<div class='qtq-chu'><span><i class='qtq-cham is-dt'></i>Doanh thu</span><span><i class='qtq-cham is-cp'></i>Chi phí</span><span><i class='qtq-cham is-lk'></i>Luỹ kế doanh thu</span></div>" + cot(th) + "</section>" +
                    "<section class='qtq-khung'><h3><i class='fas fa-wallet' aria-hidden='true'></i> Dòng tiền dự án <small>(tỷ đồng)</small></h3><ul class='qtq-dt'>" +
                    "<li><i class='fas fa-arrow-down is-xanh' aria-hidden='true'></i>Thực thu<b>" + ty(a.ThucThu) + "</b></li><li><i class='fas fa-arrow-up is-do' aria-hidden='true'></i>Thực chi<b>" + ty(a.ThucChi) + "</b></li>" +
                    "<li class='is-ron'><i class='fas fa-chart-bar' aria-hidden='true'></i>Dòng tiền ròng<b class='" + (a.DongTienRong >= 0 ? "is-xanh" : "is-do") + "'>" + (a.DongTienRong > 0 ? "+" : "") + ty(a.DongTienRong) + "</b></li>" +
                    "<li title='Doanh thu đã nghiệm thu nhưng chưa thu tiền (phần hợp đồng chưa nghiệm thu không tính là công nợ)'><i class='far fa-file-alt' aria-hidden='true'></i>Công nợ phải thu<small class='qtq-dt__ghi'>đã nghiệm thu, chưa thu</small><b>" + ty(a.CongNo) + "</b></li></ul></section>" : "") + "</div>" + (tien ? "" : "</div>");
            h += "<div class='qtq-hang2'><section class='qtq-khung'><h3><i class='fas fa-list' aria-hidden='true'></i> Danh sách dự án trọng điểm (" + top.length + ")<a href='/QuanLyDuAn/Index' class='qtq-xem'>Xem tất cả <i class='fas fa-arrow-right' aria-hidden='true'></i></a></h3>" +
                "<div class='qtq-cuon'><table class='table qtq-bang'><thead><tr><th>#</th><th>Mã dự án</th><th>Tên dự án</th>" + (tien ? "<th class='so'>Giá trị HĐ<br><small>(tỷ)</small></th><th class='so'>Doanh thu<br><small>(tỷ)</small></th><th class='so'>Chi phí TT<br><small>(tỷ)</small></th>" : "") +
                "<th>Tiến độ</th><th>Hạn hoàn thành</th><th>Trạng thái</th></tr></thead><tbody>" +
                (top.length ? top.map(function (r, i) {
                    var k = TT[r.TrangThai] || TT.DUNG, p = Math.max(0, Math.min(100, Number(r.TienDo || 0))), t2 = function (v) { return v == null ? "–" : (Number(v) / 1e9).toLocaleString("vi-VN", { minimumFractionDigits: 2, maximumFractionDigits: 2 }); };
                    return "<tr><td>" + (i + 1) + "</td><td>" + (window.SBDuAnAnh ? SBDuAnAnh.html(r.Id, r.MaDuAn, { kieu: "phu", ten: r.TenDuAn }) : "") + "<a href='/QuanLyDuAn/Index?id=" + r.Id + "'>" + E(r.MaDuAn) + "</a>" + (w.SBChamNhanh && SBChamNhanh.qrNho ? " " + SBChamNhanh.qrNho(r.Id) : "") + "</td><td class='qtq-ten' title='" + E(r.TenDuAn) + "'>" + E(r.TenDuAn) + "</td>" +
                        (tien ? "<td class='so'>" + t2(r.GiaTriHD) + "</td><td class='so'>" + t2(r.DoanhThu) + "</td><td class='so'>" + t2(r.ChiPhi) + "</td>" : "") +
                        "<td><div class='qtq-thanh'><i class='" + k[1] + "' style='width:" + p + "%'></i></div><span class='qtq-pt'>" + p.toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%</span></td>" +
                        "<td>" + ng(r.Han) + "</td><td><span class='qtq-nhan " + k[1] + "'><i class='fas " + k[2] + "' aria-hidden='true'></i> " + k[0] + "</span></td></tr>";
                }).join("") : "<tr><td colspan='" + (tien ? 9 : 6) + "' class='qtq-trong'>Không có dữ liệu</td></tr>") + "</tbody></table></div></section>" +
                "<section class='qtq-khung'><h3><i class='far fa-bell' aria-hidden='true'></i> Cảnh báo & việc cần xử lý (" + cb.reduce(function (s, x) { return s + (x.So || 0); }, 0) + ")<a href='/ThongBao/Index' class='qtq-xem'>Xem tất cả <i class='fas fa-arrow-right' aria-hidden='true'></i></a></h3><ul class='qtq-cb'>" +
                cb.filter(function (x) { return x.So != null; }).map(function (x) {
                    return "<li><a href='" + E(x.Url) + "'><i class='fas " + (ICON[x.Ma] || "fa-bell") + " is-" + x.MucDo + "' aria-hidden='true'></i><span>" + E(x.Ten) + "</span><b class='is-" + x.MucDo + "'>" + x.So + "</b><i class='fas fa-chevron-right' aria-hidden='true'></i></a></li>"; }).join("") +
                "</ul></section></div>";
            $el.find("[data-q-noi]").html(h);
        }
        function nap() {
            $.ajax({ url: "/QuanLyCongViec/QldaTongQuan", type: "GET", dataType: "json", global: false, data: { nam: loc.nam, loaiDuAnId: loc.loai || null, trangThai: loc.tt || null, phongBanId: loc.pb || null, phamVi: loc.pv || null } })
                .done(function (r) { if (r && r.IsSuccess) ve(r.Data || []); else $el.find("[data-q-noi]").html("<p class='qtq-trong text-danger'>" + E((r && r.Message) || "Không tải được.") + "</p>"); })
                .fail(function () { $el.find("[data-q-noi]").html("<p class='qtq-trong text-danger'>Mất kết nối, hãy thử lại.</p>"); });
        }
        $el.on("click", "[data-q-pvx]", function () { var v = this.getAttribute("data-q-pvx"); if (v === loc.pv) return; loc.pv = v; $el.find("[data-q-pvx]").attr("aria-selected", function () { return this.getAttribute("data-q-pvx") === v; }); nap(); });
        $el.on("change", "[data-q]", function () { loc[this.getAttribute("data-q")] = this.value; nap(); })
            .on("click", "[data-q-tt]", function () { var v = this.getAttribute("data-q-tt"); loc.tt = loc.tt === v ? "" : v; $el.find("[data-q='tt']").val(loc.tt); nap(); })
            .on("click", "[data-q-them]", function () { if (typeof w.showModal === "function") w.showModal("/QuanLyDuAn/ShowInsertPopup", "full"); else location.href = "/QuanLyDuAn/Index"; });
        nap();
    }
    w.SBQldaTongQuan = { mo: mo };
})(window, window.jQuery);
