/* =====================================================================================================
   11/12/2026 — «Mô tả smartbee» hình «= Dashboard»: Dashboard tổng Ban Giám đốc (/Home/DashboardTong).
   CHỈ ĐỌC, gom từ API sẵn có (không SQL mới):
     /QuanLyCongViec/TongQuanCongTy  (sp_QCV_TongQuan_CongTy, năm nay)  → nhân sự, giờ công, lợi nhuận luỹ kế + phân bổ quỹ thưởng
     /QuanLyCongViec/TongQuanQLDA    (sp_QCV_TongQuan_QLDA, tháng này)  → dự án đang triển khai, tiến độ, vấn đề cần chỉ đạo
     /QuanLyCongViec/TongQuanPhong   (sp_QCV_TongQuan_Phong, tháng này; Ban Giám đốc = nhân viên công ty) → công việc theo trạng thái, giờ công luỹ kế KH ↔ TH
     /ThongBao/CanXem                (chuông «Cần xem»)                    → thông báo
   Lỗi một nguồn chỉ làm trống khối của nguồn đó.
   ===================================================================================================== */
(function (w, $) {
    "use strict";
    var $g = $("#dbTong"); if (!$g.length || $g.attr("data-co") !== "1") return;
    var E = function (t) { return $("<i>").text(t == null ? "" : String(t)).html(); };
    var so = function (n, k) { return Number(n || 0).toLocaleString("vi-VN", { minimumFractionDigits: k || 0, maximumFractionDigits: k == null ? 1 : k }); };
    var tien = function (n) { n = Number(n || 0); var a = Math.abs(n); return a >= 1e9 ? so(n / 1e9, 2) + " tỷ" : a >= 1e6 ? so(n / 1e6, 1) + " tr" : so(n, 0) + " đ"; };
    var iso = function (x) { return x.getFullYear() + "-" + String(x.getMonth() + 1).padStart(2, "0") + "-" + String(x.getDate()).padStart(2, "0"); };
    var ngn = function (d) { var x = new Date(d); return isNaN(x) ? "" : String(x.getDate()).padStart(2, "0") + "/" + String(x.getMonth() + 1).padStart(2, "0"); };
    var nay = new Date(), homNay = iso(nay), dauThang = homNay.slice(0, 8) + "01", dauNam = homNay.slice(0, 5) + "01-01";
    var trong = function (t) { return "<p class='dbt-trong'>" + (t || "Không có dữ liệu") + "</p>"; };
    var loi = function (r) { return "<p class='dbt-trong dbt-loi'>" + E((r && r.Message) || "Không tải được.") + "</p>"; };
    var goi = function (url, data) {
        return $.ajax({ url: url, data: data, dataType: "json", cache: false, global: false })
            .then(function (r) { return r && r.IsSuccess ? r : { IsSuccess: false, Message: (r && r.Message) || "Không tải được." }; },
                function () { return $.Deferred().resolve({ IsSuccess: false, Message: "Mất kết nối, hãy thử lại." }); });
    };
    $g.find("[data-dbt-ky]").text("Năm " + nay.getFullYear() + " · tháng " + (nay.getMonth() + 1) + " · cập nhật " + nay.toLocaleTimeString("vi-VN", { hour: "2-digit", minute: "2-digit" }));

    function the(icon, ten, gt, ghi, url) {
        return "<a class='dbt-khung' href='" + url + "'" + (ghi ? " title='" + E(ten + " — " + ghi) + "'" : "") + "><span class='ic'><i class='fas fa-" + icon + "' aria-hidden='true'></i></span><div><small>" + ten + "</small><b>" + gt + "</b></div></a>";
    }
    function khung(icon, ten, than, link) {
        return "<section class='dbt-khung'><h2><i class='fas fa-" + icon + "' aria-hidden='true'></i>" + ten + (link ? "<a href='" + link + "'>Xem tất cả ›</a>" : "") + "</h2>" + than + "</section>";
    }

    // Biểu đồ giờ công luỹ kế: cột kế hoạch (nhạt) + cột thực hiện (màu chính) — một trục, chọn tối đa 12 mốc ngày
    function bieuDo(lk) {
        if (!lk.length) return trong();
        var buoc = Math.max(1, Math.ceil(lk.length / 12)), ds = lk.filter(function (x, i) { return i % buoc === 0 || i === lk.length - 1; });
        var W = 520, H = 220, L = 46, B = 24, T = 10, R = 6, max = 0;
        ds.forEach(function (x) { max = Math.max(max, +x.KeHoachLuyKe || 0, +x.ThucHienLuyKe || 0); });
        if (!max) return trong();
        var mu = Math.pow(10, Math.floor(Math.log10(max))), tr = Math.ceil(max / mu) * mu, ch = H - B - T, bw = (W - L - R) / ds.length, c = Math.max(3, Math.min(14, bw * 0.32));
        var duong = [], y = function (v) { return T + ch - (v / tr) * ch; }, s = "<svg viewBox='0 0 " + W + " " + H + "' role='img' aria-label='Giờ công luỹ kế kế hoạch và thực hiện'>";
        for (var i = 0; i <= 4; i++) { var v = tr * i / 4, yy = y(v); s += "<line class='luoi' x1='" + L + "' x2='" + (W - R) + "' y1='" + yy + "' y2='" + yy + "'/><text class='chu' x='" + (L - 6) + "' y='" + (yy + 4) + "' text-anchor='end'>" + so(v, 0) + "</text>"; }
        ds.forEach(function (x, i) {
            var cx = L + bw * i + bw / 2, kh = +x.KeHoachLuyKe || 0, th = +x.ThucHienLuyKe || 0, tip = ngn(x.Ngay) + ": kế hoạch " + so(kh, 0) + " giờ · thực hiện " + so(th, 1) + " giờ";
            var cw = Math.max(4, Math.min(22, bw * 0.55));   // 11/12 khuya «như hình»: kế hoạch = cột, thực tế = đường có chấm
            s += "<g data-tip='" + E(tip) + "'><rect x='" + (cx - bw / 2) + "' y='" + T + "' width='" + bw + "' height='" + ch + "' fill='transparent'/>" +
                "<rect x='" + (cx - cw / 2) + "' y='" + y(kh) + "' width='" + cw + "' height='" + Math.max(0, T + ch - y(kh)) + "' rx='3' fill='var(--chart-2, #93c5fd)' opacity='.75'/></g>" +
                "<text class='chu' x='" + cx + "' y='" + (H - 6) + "' text-anchor='middle'>" + ngn(x.Ngay) + "</text>";
            duong.push([cx, y(th), tip]);
        });
        s += "<polyline points='" + duong.map(function (d) { return d[0] + "," + d[1]; }).join(" ") + "' fill='none' stroke='var(--xl-brand, var(--primary-color))' stroke-width='2.5' stroke-linejoin='round'/>" +
            duong.map(function (d) { return "<circle data-tip='" + E(d[2]) + "' cx='" + d[0] + "' cy='" + d[1] + "' r='4' fill='var(--xl-brand, var(--primary-color))' stroke='var(--bg-card, #fff)' stroke-width='1.5'/>"; }).join("");
        return "<div class='dbt-cg'><span><i style='background:var(--chart-2, #93c5fd)'></i>Kế hoạch</span><span><i style='background:var(--xl-brand, var(--primary-color));height:3px;vertical-align:3px'></i>Thực tế</span></div>" + s + "</svg>";
    }

    function ve(rc, rq, rp, rt) {
        var C = rc.IsSuccess ? rc.Data || [] : [], ct = (C[0] && C[0][0]) || {}, ln = (C[2] && C[2][0]) || {}, pbq = C[3] || [];
        var Q = rq.IsSuccess ? rq.Data || [] : [], qa = (Q[0] && Q[0][0]) || {}, dsDa = Q[1] || [], vd = Q[2] || [];
        var P = rp.IsSuccess ? rp.Data || [] : [], pa = (P[0] && P[0][0]) || {}, nhom = {}, lk = P[3] || [];
        (P[2] || []).forEach(function (x) { nhom[x.Nhom] = +x.SoViec || 0; });
        var tb = rt.IsSuccess ? rt.Data || [] : [];

        // 1. Sáu thẻ số
        var gKH = +ct.GioKH || 0, hs = gKH ? ((+ct.GioDat || 0) + (+ct.GioTang || 0)) * 100 / gKH : null;
        var dangXl = (+pa.TongViec || 0) - (+pa.HoanThanh || 0);
        var h = "<div class='dbt-the'>" +
            the("folder-open", "Dự án đang triển khai", rq.IsSuccess ? String(qa.SoDuAn || 0).padStart(2, "0") : "–", rq.IsSuccess ? so(qa.SoLeader) + " người phụ trách" : "", "/DashBoardDuAn/Index") +
            the("tasks", "Công việc đang xử lý", rp.IsSuccess ? so(dangXl, 0) : "–", rp.IsSuccess ? so(pa.QuaHan, 0) + " quá hạn · tháng này" : "", "/DashBoardCongViec/Index#don-vi") +
            the("users", "Nhân sự hiện có", rc.IsSuccess ? so(ct.SoNhanSu, 0) : "–", rc.IsSuccess ? so(ct.SoPhongBan, 0) + " phòng ban" : "", "/ThongTinNhanSu/TongQuanNhanSu") +
            the("coins", "Doanh thu luỹ kế", rc.IsSuccess ? tien(ln.ThucThu) : "–", "thực thu", "/DashBoardTaiChinh/Index") +
            the("file-invoice-dollar", "Chi phí luỹ kế", rc.IsSuccess ? tien(ln.ChiPhi) : "–", "chi phí thực tế", "/DashBoardTaiChinh/Index") +
            the("chart-line", "Hiệu suất chung", hs == null ? "–" : so(hs, 1) + "%", "giờ đạt + tăng ca / giờ kế hoạch năm", "/ThongKeSoGioCong/Index") + "</div>";

        // 2. Tiến độ dự án trọng điểm (5 dự án nhiều giờ công nhất tháng, có tiến độ) · Lợi nhuận luỹ kế + phân bổ
        var td = dsDa.map(function (x) { var t = x.TdLeader != null ? +x.TdLeader : x.TdThuc != null ? +x.TdThuc : null; return { x: x, t: t, kh: x.TdKH != null ? +x.TdKH : null }; })
            .filter(function (o) { return o.t != null; }).sort(function (a, b) { return (+b.x.Gio || 0) - (+a.x.Gio || 0) || (+b.x.NhanSu || 0) - (+a.x.NhanSu || 0); }).slice(0, 5);
        var tdH = !rq.IsSuccess ? loi(rq) : td.length ? "<ul class='dbt-td'>" + td.map(function (o) {
            var c = o.kh == null ? null : o.t - o.kh, p = Math.max(0, Math.min(100, o.t));
            return "<li><i class='far fa-file-alt dbt-td__ic' aria-hidden='true'></i><a href='/QuanLyDuAn/Index#sbxem=" + E(o.x.Id) + "' title='" + E(o.x.TenDuAn + " · " + (o.x.MaDuAn || "") + (o.x.Leader ? " · " + o.x.Leader : "")) + "'>" + E(o.x.TenDuAn) + "</a>" +
                "<div class='dbt-thanh' title='Tiến độ " + so(o.t, 0) + "%" + (o.kh != null ? " · kế hoạch " + so(o.kh, 0) + "%" : "") + "'><s style='width:" + p + "%'></s>" + (o.kh != null ? "<i style='left:calc(" + Math.max(0, Math.min(100, o.kh)) + "% - 1px)'></i>" : "") + "</div>" +
                "<span class='dbt-pt'>" + so(o.t, 0) + "%</span><span class='dbt-ch" + (c == null ? "" : c > 0.5 ? " is-len" : c < -0.5 ? " is-xuong" : "") + "' title='So với kế hoạch tới hôm nay'>" + (c == null ? "—" : (c > 0 ? "+" : "") + so(c, 0) + "%") + "</span></li>";
        }).join("") + "</ul>" : trong("Chưa có dự án báo tiến độ trong tháng");

        // 11/12/2026 khuya «như hình»: đầu khung = biểu tượng + «Lợi nhuận luỹ kế tới nay» + (Ước tính phần chia x% cho các phòng) + số tiền chia;
        // trái 2 ô (Tổng lợi nhuận luỹ kế · Tỷ lệ chia), phải «Phân bổ (ước tính)». Có phương án quỹ thưởng → dùng số thật;
        // chưa có → ước tính: tỷ lệ = quỹ «Thưởng Ban Giám đốc và NLĐ» trong Quy chế (Tài chính › Tổng quan, mặc định 20% nếu không đọc được),
        // chia cho các phòng theo giờ công đạt luỹ kế năm (cùng nguồn thẻ Hiệu suất), 5 phòng nhiều giờ nhất + «Các phòng khác».
        var lnH, lnDau = "", lnChia = null;
        if (!rc.IsSuccess) lnH = loi(rc);
        else {
            var lnv = +ln.LoiNhuan || 0, qt = ln.QuyThuong != null ? +ln.QuyThuong : null, ds2 = [], uoc = false, tl;
            if (qt) {
                var chung = Math.max(0, qt - (+ln.DaChia || 0)); ds2 = pbq.map(function (x) { return { Ten: x.PhongBan, Tien: +x.SoTien || 0 }; });
                if (chung > 0) ds2.push({ Ten: "Quỹ chung", Tien: chung, Ic: "piggy-bank" });
                tl = lnv > 0 ? qt * 100 / lnv : null; lnChia = qt;
            } else {
                uoc = true; tl = tyLeChia(); lnChia = Math.max(0, lnv) * tl / 100;
                var pb = (C[1] || []).filter(function (x) { return (+x.GioDat || 0) > 0; }).sort(function (a, b) { return (+b.GioDat) - (+a.GioDat); }), tg = pb.reduce(function (t, x) { return t + (+x.GioDat); }, 0);
                if (tg > 0) {
                    pb.slice(0, 5).forEach(function (x) { ds2.push({ Ten: x.PhongBan, Tien: lnChia * x.GioDat / tg, Tl: tl * x.GioDat / tg }); });
                    var con = pb.slice(5).reduce(function (t, x) { return t + (+x.GioDat); }, 0);
                    if (con > 0) ds2.push({ Ten: "Các phòng khác (" + (pb.length - 5) + ")", Tien: lnChia * con / tg, Tl: tl * con / tg, Ic: "layer-group" });
                }
            }
            lnDau = "<span class='dbt-ln__ic' aria-hidden='true'><i class='fas fa-coins'></i></span><span class='dbt-ln__tde'>Lợi nhuận luỹ kế tới nay<small>(" +
                (tl != null ? (uoc ? "Ước tính phần chia " : "Phần chia ") + so(tl, 0) + "% cho các phòng" : "chưa có lợi nhuận để chia") + ")</small></span>" +
                (lnChia != null ? "<span class='dbt-ln__tong' title='" + (uoc ? "Số tiền chia ước tính" : "Quỹ thưởng") + "'>" + tien(lnChia) + "</span>" : "");
            lnH = "<div class='dbt-ln'><div class='dbt-ln__so'><div><small>Tổng lợi nhuận luỹ kế</small><b>" + tien(lnv) + "</b></div>" +
                "<div><small>Tỷ lệ chia</small><b>" + (tl != null ? so(tl, 0) + "%" : "—") + "</b></div></div>" +
                "<div class='dbt-ln__pb'>" + (ds2.length ? "<h3>Phân bổ " + (uoc ? "(ước tính)" : "") + ": " + tien(lnChia) + "</h3><table class='dbt-bang'><thead><tr><th>Đơn vị nhận</th><th class='so'>Tỷ lệ</th><th class='so'>Số tiền " + (uoc ? "ước tính" : "") + "</th></tr></thead><tbody>" +
                    ds2.map(function (x) { var p = x.Tl != null ? x.Tl * 100 / tl : lnChia ? x.Tien * 100 / lnChia : 0;
                        return "<tr><td><i class='far fa-" + (x.Ic || "building") + "' aria-hidden='true'></i>" + E(x.Ten) + "</td><td class='so'>" + so(p, 0) + "%</td><td class='so'>" + tien(x.Tien) + "</td></tr>"; }).join("") +
                    "</tbody></table>" + (uoc ? "<p class='dbt-ln__ghi'>Ước tính theo giờ công từng phòng; số chính thức lập ở Đánh giá điểm &amp; quỹ thưởng dự án.</p>" : "")
                    : trong(lnv > 0 ? "Chưa có giờ công phòng ban để ước tính" : "Chưa có lợi nhuận để phân bổ")) + "</div></div>";
        }
        h += "<div class='dbt-hang2'>" + khung("bullseye", "Tiến độ dự án trọng điểm", tdH, "/DashBoardDuAn/Index") +
            "<section class='dbt-khung dbt-khung--ln'><h2>" + lnDau + "</h2>" + lnH + "</section></div>";

        // 3. Biểu đồ · Công việc cần xử lý · Vấn đề cần chỉ đạo · Thông báo
        var cv = [["clock", "Quá hạn", nhom.QH, "is-do"], ["hourglass-half", "Chờ kiểm tra, xác nhận", nhom.CHO, "is-cam"], ["inbox", "Đã giao, chưa bắt đầu", nhom.GIAO, ""], ["check-circle", "Hoàn thành trong tháng", nhom.HT, "is-xanh"]];
        var cvH = !rp.IsSuccess ? loi(rp) : "<ul class='dbt-ds'>" + cv.map(function (x) { return "<li><i class='fas fa-" + x[0] + " " + x[3] + "' aria-hidden='true'></i><a href='/DashBoardCongViec/Index#don-vi'>" + x[1] + "</a><em class='" + x[3] + "'>" + String(x[2] || 0).padStart(2, "0") + "</em></li>"; }).join("") + "</ul>";
        var vdH = !rq.IsSuccess ? loi(rq) : vd.length ? "<ul class='dbt-ds'>" + vd.slice(0, 5).map(function (x) {
            var k = +x.SoNgay >= 3; return "<li><i class='fas fa-flag' aria-hidden='true'></i><span class='t' title='" + E(x.NoiDung) + "'><b>" + E(x.MaDuAn) + ":</b> " + E(x.NoiDung) + "</span><em class='" + (k ? "is-do" : "is-cam") + "'>" + (k ? "Khẩn" : "Cao") + "</em></li>";
        }).join("") + "</ul>" : trong("Không có vấn đề cần chỉ đạo");
        var tbH = !rt.IsSuccess ? loi(rt) : tb.length ? "<ul class='dbt-ds'>" + tb.slice(0, 5).map(function (x) {
            var t = x.Ngay ? new Date(x.Ngay) : null, gio = t && !isNaN(t) ? (iso(t) === homNay ? t.toLocaleTimeString("vi-VN", { hour: "2-digit", minute: "2-digit" }) : ngn(x.Ngay)) : "";
            return "<li><i class='far fa-bell' aria-hidden='true'></i><span class='t'>" + (x.Url ? "<a href='" + E(x.Url) + "'>" + E(x.TieuDe) + "</a>" : E(x.TieuDe)) + "</span><small>" + gio + "</small></li>";
        }).join("") + "</ul>" : trong("Không có thông báo cần xem");
        h += "<div class='dbt-hang3'>" + khung("chart-bar", "Biểu đồ khối lượng thực hiện", !rp.IsSuccess ? loi(rp) : "<div class='dbt-bd'>" + bieuDo(lk) + "</div>") +
            khung("clipboard-list", "Công việc cần xử lý", cvH, "/DashBoardCongViec/Index#don-vi") +
            khung("flag", "Vấn đề cần chỉ đạo", vdH, vd.length > 5 ? "/DashBoardCongViec/Index#don-vi" : "") +
            khung("bell", "Thông báo", tbH, "/ThongBao") + "</div>";
        $g.find("[data-dbt-nd]").html(h);
    }

    var _tlChia = null;
    function tyLeChia() { return _tlChia != null ? _tlChia : 20; }
    function docQuyChe() {   // quỹ «Thưởng Ban Giám đốc và NLĐ» trong Quy chế phân phối năm nay; không có quyền / lỗi → mặc định 20%
        return $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/tctq-doc", type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify({ Nam: new Date().getFullYear(), Ky: "NAM", Thang: 0 }) })
            .then(function (r) { var q = (((r || {}).Result || {}).CauHinh || {}).Quy || []; q.forEach(function (x) { if (x.Ma === "BGD" && +x.TyLe > 0) _tlChia = +x.TyLe; }); }, function () { return $.Deferred().resolve(); });
    }
    function tai() {
        $g.find("[data-dbt-nd]").html("<div class='sb-hu-khung' style='padding:12px' aria-busy='true' aria-label='Đang tải'><i></i><i></i><i></i><i></i></div>");
        $.when(goi("/QuanLyCongViec/TongQuanCongTy", { tuNgay: dauNam, denNgay: homNay }),
            goi("/QuanLyCongViec/TongQuanQLDA", { tuNgay: dauThang, denNgay: homNay }),
            goi("/QuanLyCongViec/TongQuanPhong", { tuNgay: dauThang, denNgay: homNay }),
            goi("/ThongBao/CanXem"), docQuyChe()).done(function (a, b, c, d) { ve(a, b, c, d); });
    }
    $g.on("click", "[data-dbt-tai]", tai);
    // gợi ý khi rê chuột trên biểu đồ
    var $tip = null;
    $g.on("mousemove", "[data-tip]", function (e) { if (!$tip) $tip = $("<div class='dbt-tip' role='tooltip'></div>").appendTo("body"); $tip.text(this.getAttribute("data-tip")).css({ left: e.clientX + 14, top: e.clientY + 12 }).show(); })
        .on("mouseleave", "[data-tip]", function () { if ($tip) $tip.hide(); });
    tai();
})(window, window.jQuery);
