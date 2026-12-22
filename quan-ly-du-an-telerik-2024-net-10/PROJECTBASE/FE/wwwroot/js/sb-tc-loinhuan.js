/* 12/12/2026 — «Quản lý Tài chính › 04. Lợi nhuận – Phân phối» («Mô tả smartbee»: Lợi nhuận và phân chia cho các phòng ban).
   Màn sổ theo NĂM, chỉ đọc: lợi nhuận theo tháng / theo loại dự án, phương án phân phối từng kỳ (năm + 4 quý) và số chia cho phòng ban.
   Nguồn DÙNG CHUNG với Tài chính › Tổng quan (không tính riêng):
     · dh-tonghop  (sp_DUAN_DieuHanhTaiChinh) — thu / chi theo dự án và theo tháng;
     · tctq-doc    (sp_TC_TongQuan DOC)       — quy chế, dự phòng thuế, phương án phân phối + bảng phân bổ phòng ban của kỳ.
   Lập / trình / duyệt / chốt phương án và sửa bảng % phòng ban vẫn ở màn gốc Tổng quan (nút «Mở để lập / sửa» — link sâu ?tqnam=&tqky=&tqso=).
   Quyền: BE kiểm như Tổng quan (Xem Bảng lương, mucXem ≥ 2) — không có quyền thì báo, không lộ số. */
(function (w, $) {
    "use strict";
    var BE = "/ChiPhiDuAn/LaiLoApi/";
    function so(v) { var n = Number(v); return isFinite(n) ? n : 0; }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function ty(v) { return (so(v) / 1e9).toLocaleString("vi-VN", { minimumFractionDigits: 2, maximumFractionDigits: 2 }); }
    function trieu(v) { return Math.round(so(v) / 1e6).toLocaleString("vi-VN"); }
    function pt(v, d) { return so(v).toLocaleString("vi-VN", { maximumFractionDigits: d == null ? 1 : d }) + "%"; }
    function api(ten, body) {
        return $.ajax({ url: BE + ten, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) { if (r && r.Success) return r.Result; return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : "Mất kết nối máy chủ.").promise(); });
    }
    var KY = [{ ky: "NAM", so: 0, ten: "Cả năm" }, { ky: "QUY", so: 1, ten: "Quý 1" }, { ky: "QUY", so: 2, ten: "Quý 2" }, { ky: "QUY", so: 3, ten: "Quý 3" }, { ky: "QUY", so: 4, ten: "Quý 4" }];
    var nay = new Date();
    var S = { $r: null, nam: nay.getFullYear(), seq: 0, d: null, c: [], T: null };
    function TQ() { return w.SBTcTongQuan || {}; }
    function TT(m) { var t = (TQ().TT || {})[m]; return t || ["Chưa lập", "is-nhap"]; }
    function mau(i) { return "var(" + ["--chart-1", "--chart-2", "--chart-3", "--chart-4", "--chart-5", "--chart-6", "--chart-7", "--chart-8"][i % 8] + ")"; }
    function linkTq(k) { return "/DashBoardTaiChinh/Index?tqnam=" + S.nam + "&tqky=" + k.ky + (k.so ? "&tqso=" + k.so : "") + "#tong-quan"; }

    function khung() {
        var nam = [];
        for (var y = nay.getFullYear() + 1; y >= 2024; y--) nam.push("<option value='" + y + "'" + (y === S.nam ? " selected" : "") + ">" + y + "</option>");
        S.$r.html("<div class='tcq tln'>" +
            "<div class='tcq-dau'><div class='tcq-ten'><span class='tcq-ico'><i class='fas fa-chart-pie'></i></span><div><b>Lợi nhuận – Phân phối</b>" +
            "<small>Lợi nhuận và phân chia cho các quỹ, phòng ban theo Quy chế — theo năm và từng quý</small></div></div>" +
            "<div class='tcq-phai'><a class='tcq-nut is-chinh' data-tln-lap href='" + linkTq(KY[0]) + "'><i class='fas fa-edit'></i> Lập / sửa phương án</a>" +
            "<button type='button' class='tcq-nut' data-tln='xuat'><i class='fas fa-file-export'></i> Xuất báo cáo</button></div></div>" +
            "<div class='tcq-loc'><label class='tcq-nhan'>Năm:<select class='tcq-o' data-tln-nam>" + nam.join("") + "</select></label>" +
            "<span class='tln-chu'>Số lợi nhuận = doanh thu − chi phí − dự phòng thuế (cùng nguồn Tổng quan tài chính, Điều hành, Lãi lỗ dự án).</span></div>" +
            "<div class='tcq-than'><div class='tcq-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp số liệu…</div></div></div>");
    }
    function tai() {
        var my = ++S.seq, y = S.nam;
        S.$r.find("[data-tln-lap]").attr("href", linkTq(KY[0]));
        S.$r.find(".tcq-than").html("<div class='tcq-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp số liệu năm " + y + "…</div>");
        var ds = [api("dh-tonghop", { TuNgay: y + "-01-01", DenNgay: y + "-12-31" })].concat(KY.map(function (k) { return api("tctq-doc", { Nam: y, Ky: k.ky, Thang: k.so }); }));
        $.when.apply($, ds).done(function (d) {
            if (my !== S.seq) return;
            S.d = d || {}; S.c = [].slice.call(arguments, 1).map(function (x) { return x || {}; });
            tinh(); ve();
        }).fail(function (m) {
            if (my !== S.seq) return;
            S.$r.find(".tcq-than").html("<div class='tcq-cho is-loi'><i class='fas fa-exclamation-triangle'></i> " + E(/quyền/i.test(m || "") ? "Bạn chưa có quyền xem lợi nhuận công ty (cần quyền Xem Bảng lương)." : m) + "</div>");
        });
    }

    function tinh() {
        var f = TQ().tinhSo; if (!f) return;
        var cN = S.c[0], dp = so(cN.DuPhongThue) / 100;
        var T = f(cN, S.d, { k: { heSo: 1, ten: "năm " + S.nam }, laNam: true });
        // lợi nhuận theo tháng (doanh thu tháng: nghiệm thu, tháng chưa nghiệm thu thì thực thu — như cột Doanh thu của Điều hành)
        T.thang = [];
        for (var m = 1; m <= 12; m++) {
            var r = (S.d.Thang || []).filter(function (x) { return so(x.Thang) === m; })[0] || {};
            var dt = so(r.NghiemThu) > 0 ? so(r.NghiemThu) : so(r.ThucThu), chi = so(r.ChiPhi);
            T.thang.push({ m: m, dt: dt, chi: chi, ln: dt - chi - dt * dp });
        }
        // phương án từng kỳ
        T.kyDs = KY.map(function (k, i) {
            var c = S.c[i] || {}, pa = c.PhuongAn || null, sl = pa && pa.SoLieu ? pa.SoLieu : null;
            var quy = sl ? (sl.Quy || []).reduce(function (a, q) { return a + so(q.SoTien); }, 0) : null;
            var phong = sl && sl.PhanBoPhong ? sl.PhanBoPhong : null;
            return { k: k, pa: pa, sl: sl, quy: quy, phong: phong, pb: c.PhanBo || null, keThua: c.PhanBoKeThua || "", coSua: !!c.CoSua };
        });
        // bảng phòng ban × kỳ: kỳ có phương án đã chụp → số chụp; còn lại để trống (năm: số dự kiến theo bảng % hiện hành)
        var phong = {}, thu = [];
        function them(id, ten) { id = String(id || "").toLowerCase(); if (!phong[id]) { phong[id] = { id: id, ten: ten, kyTien: {} }; thu.push(phong[id]); } return phong[id]; }
        T.kyDs.forEach(function (x, i) { (x.phong || []).forEach(function (p) { them(p.PhongBanId, p.Ten).kyTien[i] = so(p.SoTien); }); });
        if (!T.kyDs[0].phong) T.pb.phong.forEach(function (p) { var o = them(p.id, p.ten); o.kyTien[0] = p.tien; o.duKien = true; });
        thu.sort(function (a, b) { return so(b.kyTien[0]) - so(a.kyTien[0]) || a.ten.localeCompare(b.ten, "vi"); });
        T.phongKy = thu;
        S.T = T;
    }

    function the(ico, lop, ten, phu, gt, duoi) {
        return "<div class='tcq-the " + lop + "'><span class='tcq-the-ico'><i class='fas " + ico + "'></i></span><div class='tcq-the-so'><small>" + ten + (phu ? " <em>(" + phu + ")</em>" : "") + "</small>" +
            "<b>" + gt + "</b></div><div class='tcq-the-kh'>" + duoi + "</div></div>";
    }
    function khoi(ico, ten, phu, than, them) {
        return "<section class='tcq-khoi" + (them ? " " + them : "") + "'><header><b><i class='fas " + ico + "'></i>" + ten + (phu ? " <em>" + phu + "</em>" : "") + "</b></header>" + than + "</section>";
    }
    function ve() {
        var T = S.T; if (!T) { S.$r.find(".tcq-than").html("<div class='tcq-cho is-loi'>Thiếu thư viện Tổng quan tài chính.</div>"); return; }
        var n = T.kyDs[0], slN = n.sl, daChia = slN ? n.quy : T.pp, phongTong = T.phongKy.reduce(function (a, p) { return a + so(p.kyTien[0]); }, 0);
        var tt = TT(n.pa ? n.pa.TrangThai : "");
        var h = "<div class='tcq-kpi'>" +
            the("fa-chart-line", "is-ln", "Lợi nhuận năm " + S.nam, "sau dự phòng thuế", ty(T.ln) + " tỷ", "<span>Doanh thu " + ty(T.thu) + " tỷ · chi " + ty(T.chi) + " tỷ</span>") +
            the("fa-balance-scale", "is-thu", "Lợi nhuận phân phối", "sau bù lỗ", ty(T.pp) + " tỷ", "<span>Bù lỗ năm trước: " + ty(T.buLo) + " tỷ</span>") +
            the("fa-piggy-bank", "is-tl", "Chia các quỹ", slN ? "theo phương án" : "dự kiến", ty(daChia) + " tỷ", "<span class='tcq-nhanTT " + tt[1] + "'>Phương án năm: " + tt[0] + "</span>") +
            the("fa-sitemap", "is-pb", "Chi bổ sung phòng ban", slN && n.phong ? "theo phương án" : "dự kiến", ty(phongTong) + " tỷ", "<span>" + T.phongKy.length + " phòng ban</span>") +
            "</div>" +
            "<div class='tcq-luoi'><div class='tcq-cot'>" + veThang(T) + "</div><div class='tcq-cot'>" + veKy(T) + "</div></div>" +
            "<div class='tcq-luoi'><div class='tcq-cot'>" + veLoai(T) + "</div><div class='tcq-cot'>" + vePhong(T) + "</div></div>";
        S.$r.find(".tcq-than").html(h);
    }
    function veThang(T) {
        var max = T.thang.reduce(function (a, x) { return Math.max(a, Math.abs(x.ln)); }, 0) || 1, W = 560, H = 220, gy = H / 2, bw = W / 12;
        var cot = T.thang.map(function (x, i) {
            var hh = Math.abs(x.ln) / max * (gy - 18), y = x.ln >= 0 ? gy - hh : gy;
            return "<g><rect x='" + (i * bw + bw * .18).toFixed(1) + "' y='" + y.toFixed(1) + "' width='" + (bw * .64).toFixed(1) + "' height='" + Math.max(1, hh).toFixed(1) + "' rx='3' fill='" + (x.ln >= 0 ? "var(--chart-2, #16a34a)" : "var(--danger-color, #d92d20)") + "'>" +
                "<title>Tháng " + x.m + ": doanh thu " + trieu(x.dt) + " tr · chi " + trieu(x.chi) + " tr · lợi nhuận " + trieu(x.ln) + " tr</title></rect>" +
                "<text x='" + (i * bw + bw / 2).toFixed(1) + "' y='" + (H + 14) + "' text-anchor='middle' class='tln-truc'>T" + x.m + "</text></g>";
        }).join("");
        var luyKe = 0, dong = T.thang.map(function (x) { luyKe += x.ln; return "<tr><td>T" + x.m + "</td><td>" + trieu(x.dt) + "</td><td>" + trieu(x.chi) + "</td><td class='" + (x.ln < 0 ? "is-am" : "") + "'>" + trieu(x.ln) + "</td><td class='" + (luyKe < 0 ? "is-am" : "") + "'>" + trieu(luyKe) + "</td></tr>"; }).join("");
        return khoi("fa-chart-bar", "Lợi nhuận theo tháng", "(triệu đồng)",
            "<div class='tln-chuthich'><span><i class='tcq-cham' style='background:var(--chart-2, #16a34a)'></i>Lãi</span><span><i class='tcq-cham' style='background:var(--danger-color, #d92d20)'></i>Lỗ</span><span>Cột cao nhất: " + trieu(max) + " triệu · rê chuột xem số</span></div>" +
            "<svg class='tln-bieudo' viewBox='0 0 " + W + " " + (H + 22) + "' role='img' aria-label='Lợi nhuận theo tháng'><line x1='0' x2='" + W + "' y1='" + gy + "' y2='" + gy + "' class='tln-truc0'/>" + cot + "</svg>" +
            "<details class='tln-chitiet'><summary>Bảng số theo tháng</summary><div class='tcq-bang-cuon'><table class='tcq-bang is-trai tln-bang'><thead><tr><th>Tháng</th><th>Doanh thu</th><th>Chi phí</th><th>Lợi nhuận</th><th>Luỹ kế</th></tr></thead><tbody>" + dong + "</tbody></table></div></details>");
    }
    function veKy(T) {
        var dong = T.kyDs.map(function (x, i) {
            var tt = TT(x.pa ? x.pa.TrangThai : ""), sl = x.sl;
            var ai = x.pa ? (x.pa.NguoiChot || x.pa.NguoiDuyet || x.pa.NguoiTrinh || x.pa.NguoiLap || "") + " · " + (x.pa.NgayChot || x.pa.NgayDuyet || x.pa.NgayTrinh || x.pa.NgayLap || "") : "";
            return "<tr><td><b>" + x.k.ten + "</b></td><td><span class='tcq-nhanTT " + tt[1] + "'>" + tt[0] + "</span>" + (ai ? "<small class='tln-ai'>" + E(ai) + "</small>" : "") + "</td>" +
                "<td>" + (sl ? ty(sl.LoiNhuan) : "—") + "</td><td>" + (sl ? ty(sl.PhanPhoi) : "—") + "</td><td>" + (x.quy != null ? ty(x.quy) : "—") + "</td>" +
                "<td>" + (x.phong ? ty(x.phong.reduce(function (a, p) { return a + so(p.SoTien); }, 0)) : (x.pb ? "<small>có bảng %</small>" : x.keThua ? "<small>kế thừa</small>" : "—")) + "</td>" +
                "<td><a class='tcq-nut tln-nho' href='" + linkTq(x.k) + "'>" + (x.pa ? "Mở" : "Lập") + "</a></td></tr>";
        }).join("");
        return khoi("fa-clipboard-check", "Phương án phân phối theo kỳ", "(tỷ đồng · số đã chụp khi lập phương án)",
            "<div class='tcq-bang-cuon'><table class='tcq-bang is-trai tln-bang'><thead><tr><th>Kỳ</th><th>Trạng thái</th><th>Lợi nhuận</th><th>LN phân phối</th><th>Chia quỹ</th><th>Chia phòng ban</th><th></th></tr></thead><tbody>" + dong + "</tbody></table></div>" +
            "<p class='tcq-chu'>Lập phương án ở Tổng quan tài chính: Nháp → Trình → CEO duyệt → Chốt quyết toán. Phương án đã trình trở đi giữ nguyên số đã chụp.</p>");
    }
    function veLoai(T) {
        var ds = T.loai.filter(function (g) { return g.dt || g.ln || !g.chua; }), tdt = 0, tln = 0, tpb = 0;
        var pbMa = {}; (T.pb.dong || []).forEach(function (d) { pbMa[d.ma] = d; });
        var dong = ds.map(function (g, i) {
            var d = pbMa[g.ma]; tdt += g.dt; tln += g.ln; tpb += d ? d.tien : 0;
            return "<tr><td><i class='tcq-cham' style='background:" + mau(i) + "'></i>" + E(g.ten) + "</td><td>" + (g.n || 0) + "</td><td>" + ty(g.dt) + "</td><td class='" + (g.ln < 0 ? "is-am" : "") + "'>" + ty(g.ln) + "</td>" +
                "<td>" + (g.dt ? pt(g.ln * 100 / g.dt) : "—") + "</td><td>" + (g.kv ? pt(g.kv) : "—") + "</td><td>" + (d && d.tien ? ty(d.tien) : "—") + "</td></tr>";
        }).join("") || "<tr><td colspan='7' class='tcq-rong'>Không có dữ liệu</td></tr>";
        return khoi("fa-layer-group", "Lợi nhuận theo loại dự án", "(tỷ đồng · năm " + S.nam + ")",
            "<div class='tcq-bang-cuon'><table class='tcq-bang is-trai tln-bang'><thead><tr><th>Loại dự án</th><th>DA có thu</th><th>Doanh thu</th><th>Lợi nhuận</th><th>Tỷ suất</th><th>Kỳ vọng</th><th>Chia phòng</th></tr></thead><tbody>" + dong + "</tbody>" +
            "<tfoot><tr><td>Tổng cộng</td><td></td><td>" + ty(tdt) + "</td><td>" + ty(tln) + "</td><td>" + (tdt ? pt(tln * 100 / tdt) : "—") + "</td><td></td><td>" + ty(tpb) + "</td></tr></tfoot></table></div>" +
            "<p class='tcq-chu'>Loại đang lỗ và dự án chưa phân loại không chia cho phòng ban. Dự phòng thuế " + pt(T.dpTyLe) + " doanh thu.</p>");
    }
    function vePhong(T) {
        var ds = T.phongKy;
        if (!ds.length) return khoi("fa-sitemap", "Chia cho phòng ban", "", "<div class='tcq-cho tln-rong'>Không có dữ liệu — chưa có bảng % phân bổ phòng ban cho năm " + S.nam + ".</div>");
        var tong = KY.map(function (k, i) { return ds.reduce(function (a, p) { return a + so(p.kyTien[i]); }, 0); });
        var dong = ds.map(function (p, j) {
            return "<tr><td><i class='tcq-cham' style='background:" + mau(j) + "'></i>" + E(p.ten) + (p.duKien ? " <small>(dự kiến)</small>" : "") + "</td>" +
                KY.map(function (k, i) { return "<td>" + (p.kyTien[i] != null ? ty(p.kyTien[i]) : "—") + "</td>"; }).join("") +
                "<td>" + (tong[0] ? pt(so(p.kyTien[0]) * 100 / tong[0]) : "—") + "</td></tr>";
        }).join("");
        return khoi("fa-sitemap", "Chia cho phòng ban", "(tỷ đồng)",
            "<div class='tcq-bang-cuon'><table class='tcq-bang is-trai tln-bang'><thead><tr><th>Phòng ban</th>" + KY.map(function (k) { return "<th>" + k.ten + "</th>"; }).join("") + "<th>Tỷ trọng năm</th></tr></thead><tbody>" + dong + "</tbody>" +
            "<tfoot><tr><td>Tổng cộng</td>" + tong.map(function (v) { return "<td>" + ty(v) + "</td>"; }).join("") + "<td></td></tr></tfoot></table></div>" +
            "<p class='tcq-chu'>Kỳ có phương án đã lập: số đã chụp. Năm chưa lập phương án: dự kiến theo bảng % phân bổ hiện hành.</p>");
    }
    function xuat() {
        var T = S.T; if (!T) return;
        var r = [["Lợi nhuận – Phân phối năm " + S.nam], [], ["Chỉ tiêu", "Số tiền (đồng)"], ["Doanh thu", Math.round(T.thu)], ["Chi phí", Math.round(T.chi)], ["Dự phòng thuế", Math.round(T.dp)],
            ["Lợi nhuận", Math.round(T.ln)], ["Bù lỗ", Math.round(T.buLo)], ["Lợi nhuận phân phối", Math.round(T.pp)], [], ["Tháng", "Doanh thu", "Chi phí", "Lợi nhuận"]];
        T.thang.forEach(function (x) { r.push(["T" + x.m, Math.round(x.dt), Math.round(x.chi), Math.round(x.ln)]); });
        r.push([], ["Kỳ", "Trạng thái phương án", "Lợi nhuận", "LN phân phối", "Chia quỹ", "Chia phòng ban"]);
        T.kyDs.forEach(function (x) { var sl = x.sl; r.push([x.k.ten, TT(x.pa ? x.pa.TrangThai : "")[0], sl ? sl.LoiNhuan : "", sl ? sl.PhanPhoi : "", x.quy != null ? x.quy : "", x.phong ? x.phong.reduce(function (a, p) { return a + so(p.SoTien); }, 0) : ""]); });
        r.push([], ["Loại dự án", "Số dự án", "Doanh thu", "Lợi nhuận"]);
        T.loai.forEach(function (g) { if (g.dt || g.ln || !g.chua) r.push([g.ten, g.n || 0, Math.round(g.dt), Math.round(g.ln)]); });
        r.push([], ["Phòng ban"].concat(KY.map(function (k) { return k.ten; })));
        T.phongKy.forEach(function (p) { r.push([p.ten + (p.duKien ? " (dự kiến)" : "")].concat(KY.map(function (k, i) { return p.kyTien[i] != null ? Math.round(p.kyTien[i]) : ""; }))); });
        var csv = "﻿" + r.map(function (x) { return x.map(function (v) { v = String(v == null ? "" : v); return /[",;\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; }).join(","); }).join("\r\n");
        var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" }));
        a.download = "LoiNhuan_PhanPhoi_" + S.nam + ".csv"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
    }
    function mount(sel, o) {
        S.$r = $(sel); if (!S.$r.length) return;
        if (o && +o.nam > 2000) S.nam = +o.nam;
        khung(); tai();
        S.$r.on("change", "[data-tln-nam]", function () { S.nam = +this.value; tai(); })
            .on("click", "[data-tln=xuat]", xuat);
    }
    w.SBTcLoiNhuan = { mount: mount };
})(window, window.jQuery);
