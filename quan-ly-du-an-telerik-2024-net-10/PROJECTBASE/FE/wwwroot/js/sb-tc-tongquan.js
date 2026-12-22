/* 11/12/2026 khuya — TỔNG QUAN TÀI CHÍNH («Mô tả smartbee» 4.1 · hình BGĐ): Thu – Chi – Lợi nhuận – Chia lợi nhuận theo Quy chế.
   Tab đầu /DashBoardTaiChinh/Index#tong-quan. Chủ dự án chọn: cơ cấu thu theo LOẠI DỰ ÁN; kế hoạch / tỷ suất LN kỳ vọng / tỷ lệ chia LN sửa tại màn (CEO + Kế toán);
   đủ luồng Lập phương án phân phối → Trình phê duyệt → Duyệt (CEO) → Chốt quyết toán (CEO, khoá số; chỉ CEO mở khoá).
   SỐ THU / CHI: nguồn dùng chung tab «Điều hành» (dh-tonghop → sp_DUAN_DieuHanhTaiChinh) — doanh thu ghi nhận = nghiệm thu (chưa có thì thực thu),
   định phí = nhân công + chi định kỳ, biến phí = CTV + đề nghị TT + công tác phí + phiếu chi. Không tính lại ở đây.
   Dự phòng thuế = doanh thu × tỷ lệ dự phòng (bảng khoán ngầm, mặc định 17%); LN = thu − chi − dự phòng thuế;
   khoán công = doanh thu × (1 − dự phòng) × tỷ lệ khoán loại dự án; LN kỳ vọng = doanh thu × (1 − dự phòng) × tỷ suất kỳ vọng.
   Cấu hình + phương án: tctq-* → sp_TC_TongQuan (DOCUMENTS/TaiChinh/tc_tongquan_phanphoi_11-12.sql).
   12/12 — 4.1 hình «Trưởng phòng / leader»: lọc Dự án + khối «Phân bổ chi bổ sung theo phòng ban» — bảng % (loại dự án × phòng) RIÊNG THEO KỲ
   (TC_PHANBO_PHONG, lệnh LUU_PB / PHUCHOI_PB, tc_phanbo_phong_12-12.sql); số tiền phòng = Σ max(0, LN loại) × % (LN loại = thu − chi − dự phòng của dự án thuộc loại).
   Quyền giữ như cũ (xem: quyền Xem Bảng lương; sửa: CEO / Kế toán; khoá khi phương án kỳ đã trình / duyệt / chốt).
   13/12 — chủ dự án duyệt «Menu Quản lý Tài chính + Tổng quan phân bổ»: hình 2 BGĐ = MỘT bảng Cơ cấu thu + chi bổ sung phòng (nút gạt %/giá trị), thẻ 4 «Chia lợi nhuận»
   (Xem chi tiết = quỹ + lối sang Lợi nhuận – Phân phối), hàng dưới 3 cột (vòng tròn phòng · cơ cấu chi phí · thao tác nhanh); xem thêm được khi admin bật dòng
   «Dashboard tài chính · Tổng quan». Hình 3 Trưởng phòng = mountPhong (trang /ChiPhiDuAn/TongQuanPhong, số do BE cắt). */
(function (w, $) {
    "use strict";
    if (!$ || w.SBTcTongQuan) return;
    var BE = "/ChiPhiDuAn/LaiLoApi/";
    function so(v) { var n = Number(v); return isFinite(n) ? n : 0; }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function ty(v) { return (so(v) / 1e9).toLocaleString("vi-VN", { minimumFractionDigits: 2, maximumFractionDigits: 2 }); }
    function tien(v) { return Math.round(so(v)).toLocaleString("vi-VN"); }
    function pt(v, d) { return so(v).toLocaleString("vi-VN", { maximumFractionDigits: d == null ? 1 : d }) + "%"; }
    function docSo(s) { s = String(s == null ? "" : s).trim().replace(/\s|đ|₫/g, ""); if (!s) return 0; if (/^-?[\d.]+,\d+$/.test(s)) s = s.replace(/\./g, "").replace(",", "."); else s = s.replace(/[.,](?=\d{3}(\D|$))/g, "").replace(",", "."); var n = Number(s); return isFinite(n) ? n : NaN; }
    function bao(ok, m) { var f = ok ? w.showSuccessNotify : w.showErrorNotify; if (typeof f === "function") f(m); else if (!ok) alert(m); }
    function api(ten, body) {
        return $.ajax({ url: BE + ten, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) { if (r && r.Success) return r.Result; return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : "Mất kết nối máy chủ.").promise(); });
    }
    function iso(y, m, d) { return y + "-" + ("0" + m).slice(-2) + "-" + ("0" + d).slice(-2); }
    function cuoiThang(y, m) { return new Date(y, m, 0).getDate(); }

    var TT = { NHAP: ["Nháp", "is-nhap"], TRINH: ["Chờ CEO duyệt", "is-trinh"], DUYET: ["Đã duyệt", "is-duyet"], CHOT: ["Đã chốt quyết toán", "is-chot"] };
    var nay = new Date();
    var S = { $r: null, ky: "NAM", nam: nay.getFullYear(), so: nay.getMonth() + 1, d: null, c: null, kq: null, seq: 0, duAn: "", dv: "pt" };
    try { if (localStorage.getItem("sbTcqDv") === "gt") S.dv = "gt"; } catch (e) { }   // 13/12: nút gạt %/giá trị nhớ theo trình duyệt
    var MAU = ["--chart-1", "--chart-2", "--chart-3", "--chart-4", "--chart-5", "--chart-6", "--chart-7", "--chart-8"];

    function khoangKy() {
        var y = S.nam;
        if (S.ky === "THANG") return { tu: iso(y, S.so, 1), den: iso(y, S.so, cuoiThang(y, S.so)), heSo: 1 / 12, ten: "tháng " + S.so + "/" + y };
        if (S.ky === "QUY") { var m1 = (S.so - 1) * 3 + 1; return { tu: iso(y, m1, 1), den: iso(y, m1 + 2, cuoiThang(y, m1 + 2)), heSo: 1 / 4, ten: "quý " + S.so + "/" + y }; }
        return { tu: iso(y, 1, 1), den: iso(y, 12, 31), heSo: 1, ten: "năm " + y };
    }

    function khung() {
        var nam = [], y0 = nay.getFullYear();
        for (var y = y0 + 1; y >= 2024; y--) nam.push("<option value='" + y + "'" + (y === S.nam ? " selected" : "") + ">" + y + "</option>");
        S.$r.html(
            "<div class='tcq'>" +
            "<div class='tcq-dau'><div class='tcq-ten'><span class='tcq-ico'><i class='fas fa-chart-bar'></i></span><div><b>Tổng quan tài chính</b>" +
            "<small>Theo dõi Thu – Chi – Lợi nhuận và phân phối lợi nhuận theo Quy chế</small></div></div>" +
            "<div class='tcq-phai'><button type='button' class='tcq-nut' data-tcq='cauhinh' hidden><i class='fas fa-sliders-h'></i> Kế hoạch &amp; quy chế</button>" +
            "<button type='button' class='tcq-nut is-chinh' data-tcq='tinh'><i class='fas fa-calculator'></i> Tính phân phối</button>" +
            "<button type='button' class='tcq-nut' data-tcq='xuat'><i class='fas fa-file-export'></i> Xuất báo cáo</button></div></div>" +
            "<div class='tcq-loc'><span>Kỳ theo dõi:</span><div class='lc-switch tcq-gat' role='tablist' aria-label='Kỳ theo dõi'>" +
            ["THANG:Tháng", "QUY:Quý", "NAM:Năm"].map(function (x) { var a = x.split(":"); return "<button type='button' data-tcq-ky='" + a[0] + "' class='" + (S.ky === a[0] ? "active" : "") + "'>" + a[1] + "</button>"; }).join("") +
            "</div><select class='tcq-o' data-tcq-so hidden aria-label='Tháng / quý'></select>" +
            "<label class='tcq-nhan'>Năm:<select class='tcq-o' data-tcq-nam>" + nam.join("") + "</select></label>" +
            "<label class='tcq-nhan tcq-nhan-da'>Dự án:<select class='tcq-o tcq-o-da' data-tcq-da><option value=''>Tất cả dự án</option></select></label>" +
            "<span class='tcq-tt' data-tcq-tt></span></div>" +
            "<div class='tcq-than'><div class='tcq-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp số liệu…</div></div></div>");
        veChonSo();
    }
    function veChonSo() {
        var $s = S.$r.find("[data-tcq-so]");
        if (S.ky === "NAM") { $s.prop("hidden", true); return; }
        var n = S.ky === "QUY" ? 4 : 12, h = [];
        if (S.so > n) S.so = n;
        for (var i = 1; i <= n; i++) h.push("<option value='" + i + "'" + (i === S.so ? " selected" : "") + ">" + (S.ky === "QUY" ? "Quý " : "Tháng ") + i + "</option>");
        $s.html(h.join("")).prop("hidden", false);
    }

    function tai() {
        var my = ++S.seq, k = khoangKy();
        S.$r.find(".tcq-than").html("<div class='tcq-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp số liệu " + E(k.ten) + "…</div>");
        $.when(api("tctq-doc", { Nam: S.nam, Ky: S.ky, Thang: S.ky === "NAM" ? 0 : S.so }), api("dh-tonghop", { TuNgay: k.tu, DenNgay: k.den }))
            .done(function (c, d) { if (my !== S.seq) return; S.c = c || {}; S.d = d || {}; tinh(); ve(); })
            .fail(function (m) {
                if (my !== S.seq) return;
                if (/quyền/i.test(m || "") && S.boTab) { S.boTab(); return; }
                S.$r.find(".tcq-than").html("<div class='tcq-cho is-loi'><i class='fas fa-exclamation-triangle'></i> " + E(m) + "</div>");
            });
    }

    /* ---------- tính toàn bộ số của màn từ 2 nguồn ---------- */
    function tinh() { S.kq = tinhSo(S.c, S.d, { k: khoangKy(), laNam: S.ky === "NAM", duAn: S.duAn }); }
    /* 12/12: tính thuần (dùng chung cho màn «Lợi nhuận – Phân phối», «Tổng hợp – Đối chiếu – Quyết toán») */
    function tinhSo(c, d, o) {
        c = c || {}; d = d || {}; o = o || {};
        var ch = c.CauHinh || {}, kh = ch.KeHoach || {}, dp = so(c.DuPhongThue) / 100, k = o.k || { heSo: 1, ten: "" };
        var loai = {}, thuTu = [];
        (c.Loai || []).forEach(function (l) { loai[String(l.Id).toLowerCase()] = { ten: l.Ten, ma: l.Ma, khoan: l.TyLeKhoan == null ? null : so(l.TyLeKhoan), kv: so((ch.LnKyVong || {})[l.Ma]), dt: 0, n: 0 }; });
        var map = {}; (c.DuAn || []).forEach(function (x) { map[String(x.Id).toLowerCase()] = String(x.L).toLowerCase(); });
        var chua = { ten: "Chưa phân loại dự án", ma: "", khoan: null, kv: 0, dt: 0, n: 0, chua: 1 };
        var T = { thu: 0, dinh: 0, bien: 0 };
        Object.keys(loai).forEach(function (id) { loai[id].ln = 0; }); chua.ln = 0;
        (d.DuAn || []).forEach(function (x) {
            if (o.duAn && String(x.DuAnId).toLowerCase() !== o.duAn) return;   // 12/12: lọc một dự án
            var dt = so(x.DoanhThuKy), g = loai[map[String(x.DuAnId).toLowerCase()]] || chua;
            var dinh = so(x.NhanCongKy) + so(x.DinhKyKy), bien = so(x.CTVKy) + so(x.DeNghiTTKy) + so(x.CongTacPhiKy) + so(x.PhieuChiKy);
            g.dt += dt; if (dt) g.n++;
            g.ln += dt - dinh - bien - dt * dp;
            T.thu += dt;
            T.dinh += dinh;
            T.bien += bien;
        });
        Object.keys(loai).forEach(function (id) { thuTu.push(loai[id]); });
        thuTu.sort(function (a, b) { return b.dt - a.dt || a.ten.localeCompare(b.ten, "vi"); });
        if (chua.dt) thuTu.push(chua);
        thuTu.forEach(function (g) { g.khoanTien = g.khoan == null ? null : g.dt * (1 - dp) * g.khoan / 100; g.lnkv = g.dt * (1 - dp) * g.kv / 100; });
        T.chi = T.dinh + T.bien; T.dp = T.thu * dp; T.ln = T.thu - T.chi - T.dp; T.tyLe = T.thu ? T.ln * 100 / T.thu : 0;
        var buLo = o.laNam ? Math.max(0, so(ch.BuLo)) : 0;
        T.buLo = Math.min(buLo, Math.max(0, T.ln)); T.pp = Math.max(0, T.ln - T.buLo);
        T.quy = (ch.Quy || []).map(function (q) { return { ma: q.Ma, ten: q.Ten, tyLe: so(q.TyLe), tien: T.pp * so(q.TyLe) / 100 }; });
        T.kh = { thu: so(kh.Thu) * k.heSo, chi: so(kh.Chi) * k.heSo, ln: so(kh.LN) * k.heSo, tyLe: so(kh.TyLeLN) };
        T.loai = thuTu; T.dpTyLe = dp * 100; T.ky = k;
        T.pb = tinhPhanBo(thuTu, c.PhanBo);
        return T;
    }
    /* 12/12: chi bổ sung theo phòng = Σ max(0, LN loại) × % phòng của loại */
    function tinhPhanBo(loaiDs, pb) {
        pb = pb || {}; var tl = pb.TyLe || {}, gc = pb.GhiChu || {};
        var phong = (pb.Phong || []).map(function (p) { return { id: String(p.Id).toLowerCase(), ten: p.Ten, tien: 0, tyLe: 0 }; });
        var dong = loaiDs.filter(function (g) { return !g.chua; }).map(function (g) {
            var r = tl[g.ma] || {}, m = {}, tong = 0;
            Object.keys(r).forEach(function (k) { m[String(k).toLowerCase()] = so(r[k]); });
            var lnDuong = Math.max(0, g.ln);
            phong.forEach(function (p) { var v = m[p.id] || 0; tong += v; p.tien += lnDuong * v / 100; });
            return { ma: g.ma, ten: g.ten, ln: g.ln, pt: m, tong: tong, tien: lnDuong * tong / 100, ghiChu: gc[g.ma] || "" };
        });
        var tien = phong.reduce(function (a, p) { return a + p.tien; }, 0);
        phong.forEach(function (p) { p.tyLe = tien ? p.tien * 100 / tien : 0; });
        return { phong: phong, dong: dong, tien: tien, lnDuong: loaiDs.reduce(function (a, g) { return a + (g.chua ? 0 : Math.max(0, g.ln)); }, 0) };
    }
    function soLieuChup() {
        var T = S.kq;
        return { Ky: T.ky.ten, Thu: Math.round(T.thu), DinhPhi: Math.round(T.dinh), BienPhi: Math.round(T.bien), DuPhongThue: Math.round(T.dp), TyLeDuPhong: T.dpTyLe,
            LoiNhuan: Math.round(T.ln), BuLo: Math.round(T.buLo), PhanPhoi: Math.round(T.pp),
            Quy: T.quy.map(function (q) { return { Ma: q.ma, Ten: q.ten, TyLe: q.tyLe, SoTien: Math.round(q.tien) }; }),
            PhanBoPhong: T.pb.phong.map(function (p) { return { PhongBanId: p.id, Ten: p.ten, SoTien: Math.round(p.tien) }; }) };   // 12/12: chụp số chia phòng
    }

    /* ---------- vẽ ---------- */
    function sosanh(thuc, kh, tang) {
        if (!kh) return "<span class='tcq-ss'>chưa đặt</span>";
        var p = thuc * 100 / kh, tot = tang ? p >= 100 : p <= 100;
        return "<span class='tcq-ss " + (tot ? "is-tot" : "is-xau") + "'><i class='fas fa-caret-" + (p >= 100 ? "up" : "down") + "'></i> " + pt(p) + "</span>";
    }
    function the(ico, lop, ten, phu, gt, kh, ssHtml) {
        return "<div class='tcq-the " + lop + "'><span class='tcq-the-ico'><i class='fas " + ico + "'></i></span><div class='tcq-the-so'><small>" + ten + (phu ? " <em>(" + phu + ")</em>" : "") + "</small>" +
            "<b>" + gt + "</b></div><div class='tcq-the-kh'><span>Kế hoạch: " + kh + "</span>" + ssHtml + "</div></div>";
    }
    function ve() {
        var T = S.kq, c = S.c, pa = c.PhuongAn || null, khoa = pa && pa.TrangThai !== "NHAP";
        var pv = khoa && pa.SoLieu ? pa.SoLieu : null;   // đã trình / duyệt / chốt → chia lợi nhuận theo số đã chụp
        S.$r.find("[data-tcq=cauhinh]").prop("hidden", !c.CoSua);
        var tt = pa ? TT[pa.TrangThai] : null;
        S.$r.find("[data-tcq-tt]").html(tt ? "<span class='tcq-nhanTT " + tt[1] + "'>Phương án " + E(T.ky.ten) + ": " + tt[0] + "</span>" : "");
        var dTyLe = T.tyLe - T.kh.tyLe;
        var h = "<div class='tcq-kpi'>" +
            the("fa-coins", "is-thu", "Tổng thu", "Doanh thu", ty(T.thu) + " tỷ", ty(T.kh.thu) + " tỷ", sosanh(T.thu, T.kh.thu, true)) +
            the("fa-hand-holding-usd", "is-chi", "Tổng chi", "", ty(T.chi) + " tỷ", ty(T.kh.chi) + " tỷ", sosanh(T.chi, T.kh.chi, false)) +
            the("fa-chart-line", "is-ln", "Lợi nhuận", "dự kiến", ty(T.ln) + " tỷ", ty(T.kh.ln) + " tỷ", sosanh(T.ln, T.kh.ln, true)) +
            // 13/12 (hình 2): thẻ 4 = Chia lợi nhuận (số phân phối) · «Xem chi tiết» mở quỹ theo Quy chế + lối sang «Lợi nhuận – Phân phối»
            "<div class='tcq-the is-tl'><span class='tcq-the-ico'><i class='fas fa-hand-holding-heart'></i></span><div class='tcq-the-so'><small>Chia lợi nhuận <em>(phân phối)</em></small>" +
            "<b>" + ty(pv ? so(pv.PhanPhoi) : T.pp) + " tỷ</b></div><div class='tcq-the-kh'><span>LN/Doanh thu " + pt(T.tyLe) + (T.kh.tyLe ? " · KH " + pt(T.kh.tyLe) : "") +
            (T.kh.tyLe ? " <span class='tcq-ss " + (dTyLe >= 0 ? "is-tot" : "is-xau") + "'>" + (dTyLe >= 0 ? "+" : "") + dTyLe.toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " đ.p</span>" : "") + "</span>" +
            "<button type='button' class='tcq-xem' data-tcq-xem='chia'>Xem chi tiết <i class='fas fa-angle-right'></i></button></div></div>" +
            "</div>" + veBangGop(T, pv, pa) +
            "<div class='tcq-ba-cot'>" + veTron(T, pv) + veChi(T) + veThaoTac(pa) + "</div>";
        S.$r.find(".tcq-than").html(h);
        veChonDuAn();
    }
    function khoi(ico, ten, phu, xem, than) {
        return "<section class='tcq-khoi'><header><b><i class='fas " + ico + "'></i>" + ten + (phu ? " <em>" + phu + "</em>" : "") + "</b>" +
            (xem ? "<button type='button' class='tcq-xem' data-tcq-xem='" + xem + "'>Xem chi tiết <i class='fas fa-angle-right'></i></button>" : "") + "</header>" + than + "</section>";
    }
    function veChi(T) {
        function dong(ico, lop, ten, phu, mo, gt) { return "<div class='tcq-chi " + lop + "'><span class='tcq-chi-ico'><i class='fas " + ico + "'></i></span><div><b>" + ten + (phu ? " <em>" + phu + "</em>" : "") + "</b><small>" + mo + "</small></div><strong>" + ty(gt) + " tỷ</strong></div>"; }
        return khoi("fa-sitemap", "Cơ cấu chi phí", "", "doi-chieu-chi-phi",
            dong("fa-building", "is-dinh", "Định phí", "", "Nhân công hưởng lương, chi phí định kỳ (thuê, điện, phần mềm…)", T.dinh) +
            dong("fa-cogs", "is-bien", "Biến phí", "", "Tiền công cộng tác viên, đề nghị thanh toán, công tác phí, phiếu chi", T.bien) +
            dong("fa-shield-alt", "is-dp", "Dự phòng thuế", "(quy chế quản trị)", pt(T.dpTyLe) + " doanh thu trước thuế", T.dp));
    }
    function donut(ds, tong) {
        var R = 54, C = 2 * Math.PI * R, off = 0, mau = ["--chart-1", "--chart-2", "--chart-3", "--chart-4", "--chart-5", "--chart-6", "--chart-7", "--chart-8"];
        var cung = tong > 0 ? ds.map(function (q, i) {
            var l = C * q.tien / tong, s = "<circle r='" + R + "' cx='70' cy='70' fill='none' stroke='var(" + mau[i % 8] + ")' stroke-width='26' stroke-dasharray='" + l.toFixed(2) + " " + (C - l).toFixed(2) + "' stroke-dashoffset='" + (-off).toFixed(2) + "'><title>" + E(q.ten + " · " + pt(q.tyLe)) + "</title></circle>";
            off += l; return s;
        }).join("") : "<circle r='" + R + "' cx='70' cy='70' fill='none' stroke='var(--border-color, #e5e9ef)' stroke-width='26'/>";
        return "<svg class='tcq-donut' viewBox='0 0 140 140' role='img' aria-label='Cơ cấu phân phối lợi nhuận'><g transform='rotate(-90 70 70)'>" + cung + "</g>" +
            "<text x='70' y='68' text-anchor='middle' class='tcq-donut-so'>" + ty(tong) + " tỷ</text><text x='70' y='86' text-anchor='middle' class='tcq-donut-chu'>Phân phối</text></svg>";
    }
    function veChia(T, pv, pa) {
        var ln = pv ? so(pv.LoiNhuan) : T.ln, bl = pv ? so(pv.BuLo) : T.buLo, ppTien = pv ? so(pv.PhanPhoi) : T.pp;
        var quy = pv ? (pv.Quy || []).map(function (q) { return { ten: q.Ten, tyLe: so(q.TyLe), tien: so(q.SoTien) }; }) : T.quy;
        var mau = ["--chart-1", "--chart-2", "--chart-3", "--chart-4", "--chart-5", "--chart-6", "--chart-7", "--chart-8"], tl = 0, tg = 0;
        var bang = quy.map(function (q, i) { tl += q.tyLe; tg += q.tien; return "<tr><td><i class='tcq-cham' style='background:var(" + mau[i % 8] + ")'></i>" + E(q.ten) + "</td><td>" + pt(q.tyLe) + "</td><td>" + ty(q.tien) + "</td></tr>"; }).join("");
        var lech = pv && Math.abs(so(pv.LoiNhuan) - T.ln) >= 1e6 ? "<p class='tcq-chu is-canh'><i class='fas fa-info-circle'></i> Số theo phương án đã " + (pa.TrangThai === "TRINH" ? "trình" : pa.TrangThai === "DUYET" ? "duyệt" : "chốt") +
            "; lợi nhuận hiện tại " + ty(T.ln) + " tỷ (lệch " + ty(T.ln - so(pv.LoiNhuan)) + " tỷ).</p>" : "";
        var than = "<div class='tcq-ba'><div><small>Lợi nhuận sau thuế <em>(dự kiến)</em></small><b>" + ty(ln) + " tỷ</b></div>" +
            "<div><small>Bù lỗ các năm trước</small><b>" + ty(bl) + " tỷ</b></div><div class='is-chinh'><small>Lợi nhuận phân phối</small><b>" + ty(ppTien) + " tỷ</b></div></div>" +
            "<div class='tcq-chia'>" + donut(quy, ppTien) + "<div class='tcq-bang-cuon'><table class='tcq-bang is-quy'><thead><tr><th>Nội dung phân phối</th><th>Tỷ lệ</th><th>Số tiền<small>(tỷ đồng)</small></th></tr></thead><tbody>" +
            (bang || "<tr><td colspan='3' class='tcq-rong'>Chưa có quy chế phân phối</td></tr>") + "</tbody><tfoot><tr><td>Tổng cộng</td><td>" + pt(tl) + "</td><td>" + ty(tg) + "</td></tr></tfoot></table></div></div>" + lech +
            (S.ky !== "NAM" ? "<p class='tcq-chu'>Bù lỗ các năm trước chỉ trừ ở kỳ năm.</p>" : "");
        return khoi("fa-chart-pie", "Chia lợi nhuận", "(theo Quy chế chi tiêu nội bộ)", "lichsu", than);
    }
    function veChonDuAn() {
        var $s = S.$r.find("[data-tcq-da]"), ds = (S.d.DuAn || []).filter(function (x) { return so(x.DoanhThuKy) || so(x.NhanCongKy) || so(x.DinhKyKy) || so(x.CTVKy) || so(x.DeNghiTTKy) || so(x.CongTacPhiKy) || so(x.PhieuChiKy); })
            .map(function (x) { return { id: String(x.DuAnId).toLowerCase(), ten: (x.MaDuAn ? x.MaDuAn + " — " : "") + (x.TenDuAn || "") }; })
            .sort(function (a, b) { return a.ten.localeCompare(b.ten, "vi"); });
        if (S.duAn && !ds.some(function (x) { return x.id === S.duAn; })) ds.unshift({ id: S.duAn, ten: "(dự án không phát sinh trong kỳ)" });
        $s.html("<option value=''>Tất cả dự án (" + ds.length + ")</option>" + ds.map(function (x) { return "<option value='" + E(x.id) + "'" + (x.id === S.duAn ? " selected" : "") + ">" + E(x.ten) + "</option>"; }).join(""));
    }
    /* 13/12 — hình 2 «Ban Giám đốc»: MỘT bảng Cơ cấu thu (khoán công · LN kỳ vọng) + chi bổ sung theo phòng (12/12 «4.1 Trưởng phòng»: bảng % RIÊNG THEO KỲ
       TC_PHANBO_PHONG) + nút gạt «Theo tỷ lệ (%) / Theo giá trị (tỷ đồng)» (nhớ theo trình duyệt). Số tiền phòng = Σ max(0, LN loại) × % phòng. */
    function nutGat(dv) {
        return "<div class='lc-switch tcq-gat' role='tablist' aria-label='Hiển thị theo'>" +
            "<button type='button' data-tcq-dv='pt' class='" + (dv !== "gt" ? "active" : "") + "'>Theo tỷ lệ (%)</button>" +
            "<button type='button' data-tcq-dv='gt' class='" + (dv === "gt" ? "active" : "") + "'>Theo giá trị (tỷ đồng)</button></div>";
    }
    function tienPhongKy(T, pv) {   // phương án đã trình / duyệt / chốt → số phòng theo bản chụp
        var P = T.pb;
        if (!(pv && pv.PhanBoPhong)) return P.phong;
        var m = {}; pv.PhanBoPhong.forEach(function (x) { m[String(x.PhongBanId).toLowerCase()] = so(x.SoTien); });
        var ds = P.phong.map(function (p) { return { id: p.id, ten: p.ten, tien: m[p.id] != null ? m[p.id] : p.tien, tyLe: 0 }; });
        var tg = ds.reduce(function (a, x) { return a + x.tien; }, 0); ds.forEach(function (x) { x.tyLe = tg ? x.tien * 100 / tg : 0; });
        return ds;
    }
    function veBangGop(T, pv, pa) {
        var c = S.c, P = T.pb, khoa = pa && pa.TrangThai !== "NHAP", gt = S.dv === "gt";
        var nut = c.CoSua ? "<button type='button' class='tcq-nut' data-tcq='phanbo'" + (khoa ? " disabled title='Phương án kỳ đã trình / duyệt / chốt'" : "") + "><i class='fas fa-pen'></i> Sửa bảng phân bổ</button>" : "";
        var nguon = c.PhanBoKeThua ? "<p class='tcq-chu is-canh'><i class='fas fa-info-circle'></i> Kỳ " + E(T.ky.ten) + " chưa đặt bảng tỷ lệ phòng riêng — đang dùng bảng của " + E(c.PhanBoKeThua) + (c.CoSua ? "; bấm «Sửa bảng phân bổ» → Lưu để đặt cho kỳ này." : ".") + "</p>"
            : c.PhanBoNguoi ? "<p class='tcq-chu'>Bảng tỷ lệ phòng kỳ " + E(T.ky.ten) + " · sửa lần cuối " + E(c.PhanBoNguoi) + " · " + E(c.PhanBoNgay) + "</p>" : "";
        var ph = P.phong, pbMa = {}; P.dong.forEach(function (d) { pbMa[d.ma] = d; });
        var ds = T.loai.filter(function (g) { return g.dt || !g.chua; });
        var tong = { dt: 0, kh: 0, kv: 0, cb: 0 }, tongP = ph.map(function () { return 0; });
        var dong = ds.map(function (g, i) {
            var d = pbMa[g.ma] || { pt: {}, tong: 0, tien: 0, ghiChu: "" }, lnD = g.chua ? 0 : Math.max(0, g.ln);
            tong.dt += g.dt; tong.kh += so(g.khoanTien); tong.kv += g.lnkv; tong.cb += d.tien;
            var oP = ph.map(function (p, k) { var v = d.pt[p.id] || 0, tien = lnD * v / 100; tongP[k] += tien; return "<td>" + (v ? (gt ? ty(tien) : pt(v, 2)) : "—") + "</td>"; }).join("");
            return "<tr" + (g.dt || d.tong ? "" : " class='is-rong'") + "><td>" + (i + 1) + "</td><td>" + E(g.ten) + (g.n ? " <small>· " + g.n + " dự án</small>" : "") + "</td><td>" + ty(g.dt) + "</td>" +
                "<td>" + (g.khoan == null ? "—" : gt ? ty(g.khoanTien) : pt(g.khoan, 2)) + "</td><td>" + (g.chua ? "—" : gt ? ty(g.lnkv) : pt(g.kv, 2)) + "</td>" + oP +
                (ph.length ? "<td><span class='tcq-pb-tong'>" + (gt ? ty(d.tien) : pt(d.tong, 2)) + "</span></td><td class='tcq-pb-gc'>" + E(d.ghiChu) + "</td>" : "") + "</tr>";
        }).join("");
        var tp = tienPhongKy(T, pv), tongTp = tp.reduce(function (a, x) { return a + x.tien; }, 0);
        var dau = "<tr><th rowspan='2'>STT</th><th rowspan='2'>Cơ cấu thu (loại dự án)</th><th rowspan='2'>Doanh thu<small>(tỷ đồng)</small></th>" +
            "<th rowspan='2'>Khoán công<small>" + (gt ? "(tỷ đồng)" : "(tỷ suất)") + "</small></th><th rowspan='2'>LN kỳ vọng<small>" + (gt ? "(tỷ đồng)" : "(tỷ suất)") + "</small></th>" +
            (ph.length ? "<th colspan='" + ph.length + "' class='tcq-pb-nhom'>Chi bổ sung theo tỷ lệ công đóng góp của phòng" + (gt ? " (tỷ đồng)" : " (% lợi nhuận)") + "</th><th rowspan='2'>Tổng chi<small>bổ sung</small></th><th rowspan='2'>Ghi chú</th>" : "") + "</tr>" +
            (ph.length ? "<tr>" + ph.map(function (p, i) { return "<th><i class='tcq-cham' style='background:var(" + MAU[i % 8] + ")'></i>" + E(p.ten) + "</th>"; }).join("") + "</tr>" : "");
        var chan = "<tr><td colspan='2'>Tổng cộng</td><td>" + ty(tong.dt) + "</td><td>" + (gt ? ty(tong.kh) : "—") + "</td><td>" + (gt ? ty(tong.kv) : "—") + "</td>" +
            (ph.length ? tp.map(function (p) { return "<td>" + (gt ? ty(p.tien) : pt(p.tyLe)) + "</td>"; }).join("") + "<td>" + (gt ? ty(tongTp) : (P.lnDuong ? pt(P.tien * 100 / P.lnDuong) : "—")) + "</td><td></td>" : "") + "</tr>";
        var than = "<div class='tcq-bang-cuon'><table class='tcq-bang tcq-bang-pb tcq-bang-gop'><thead>" + dau + "</thead><tbody>" +
            (dong || "<tr><td colspan='" + (5 + (ph.length ? ph.length + 2 : 0)) + "' class='tcq-rong'>Không có dữ liệu</td></tr>") + "</tbody><tfoot>" + chan + "</tfoot></table></div>" +
            (ph.length ? "" : "<div class='tcq-cho'>Chưa có bảng tỷ lệ công đóng góp của các phòng ban" + (c.CoSua ? " — bấm «Sửa bảng phân bổ» để chọn phòng và nhập % theo loại dự án." : " — CEO / Kế toán đặt bảng này.") + "</div>") +
            "<p class='tcq-chu'>Khoán công = doanh thu × (1 − " + pt(T.dpTyLe) + " dự phòng thuế) × tỷ suất khoán; LN kỳ vọng tính cùng cách theo tỷ suất kỳ vọng. " +
            "Chi bổ sung phòng = lợi nhuận (sau dự phòng thuế) của loại dự án × % đóng góp; loại dự án lỗ không chia." + (gt && ph.length ? " Dòng «Tổng cộng» các phòng theo " + (pv && pv.PhanBoPhong ? "phương án đã " + (pa.TrangThai === "TRINH" ? "trình" : pa.TrangThai === "DUYET" ? "duyệt" : "chốt") : "số hiện tại") + "." : "") + "</p>";
        return "<section class='tcq-khoi tcq-pb'><header><b><i class='fas fa-layer-group'></i>Cơ cấu thu &amp; phân bổ chi phí <em>(" + E(T.ky.ten) + (S.duAn ? " · một dự án" : "") + ")</em></b>" +
            "<span class='tcq-pb-nut'>" + nutGat(S.dv) + nut + "</span></header>" + nguon + than + "</section>";
    }
    function veTron(T, pv) {
        var tp = tienPhongKy(T, pv), tong = tp.reduce(function (a, x) { return a + x.tien; }, 0);
        var than = tp.length ? "<div class='tcq-chia'>" + donutPb(tp, tong) + "<div class='tcq-bang-cuon'><table class='tcq-bang is-quy'><thead><tr><th>Phòng ban</th><th>Tỷ lệ</th><th>Giá trị<small>(tỷ đồng)</small></th></tr></thead><tbody>" +
            tp.map(function (p, i) { return "<tr><td><i class='tcq-cham' style='background:var(" + MAU[i % 8] + ")'></i>" + E(p.ten) + "</td><td>" + pt(p.tyLe) + "</td><td>" + ty(p.tien) + "</td></tr>"; }).join("") +
            "</tbody><tfoot><tr><td>Tổng cộng</td><td>" + (tong ? "100%" : "—") + "</td><td>" + ty(tong) + "</td></tr></tfoot></table></div></div>"
            : "<div class='tcq-cho'>Chưa có bảng tỷ lệ phòng ban trong kỳ.</div>";
        return khoi("fa-chart-pie", "Tổng phân bổ chi bổ sung theo phòng ban", "", "", than);
    }
    /* 13/12 — thẻ 4 «Chia lợi nhuận» › Xem chi tiết: quỹ theo Quy chế (khối cũ) + lối sang «Lợi nhuận – Phân phối» */
    function moChia() {
        var T = S.kq, pa = S.c.PhuongAn || null, pv = pa && pa.TrangThai !== "NHAP" && pa.SoLieu ? pa.SoLieu : null;
        var $h = $("<div class='tcq-nen'><div class='tcq-hop is-rong' role='dialog' aria-modal='true'><header><b><i class='fas fa-chart-pie'></i> Chia lợi nhuận — " + E(T.ky.ten) + "</b><button type='button' class='tcq-x' aria-label='Đóng'>✕</button></header>" +
            "<div class='tcq-hop-than'>" + veChia(T, pv, pa) + "</div><footer><a class='tcq-nut' href='/ChiPhiDuAn/LoiNhuanPhanPhoi?nam=" + S.nam + "'><i class='fas fa-book-open'></i> Mở «Lợi nhuận – Phân phối»</a>" +
            "<span class='tcq-gian'></span><button type='button' class='tcq-nut' data-huy>Đóng</button></footer></div></div>").appendTo("body");
        function dong() { $h.remove(); $(document).off("keydown.tcqchia"); }
        $h.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".tcq-x,[data-huy]", dong)
            .on("click", "[data-tcq-xem='lichsu']", function () { dong(); moLichSu(); });
        $(document).on("keydown.tcqchia", function (e) { if (e.key === "Escape") { e.stopImmediatePropagation(); dong(); } });
    }
    function donutPb(ds, tong) {
        var R = 54, C = 2 * Math.PI * R, off = 0;
        var cung = tong > 0 ? ds.map(function (q, i) {
            var l = C * q.tien / tong, s = "<circle r='" + R + "' cx='70' cy='70' fill='none' stroke='var(" + MAU[i % 8] + ")' stroke-width='26' stroke-dasharray='" + l.toFixed(2) + " " + (C - l).toFixed(2) + "' stroke-dashoffset='" + (-off).toFixed(2) + "'><title>" + E(q.ten + " · " + pt(q.tyLe)) + "</title></circle>";
            off += l; return s;
        }).join("") : "<circle r='" + R + "' cx='70' cy='70' fill='none' stroke='var(--border-color, #e5e9ef)' stroke-width='26'/>";
        return "<svg class='tcq-donut' viewBox='0 0 140 140' role='img' aria-label='Phân bổ chi bổ sung theo phòng ban'><g transform='rotate(-90 70 70)'>" + cung + "</g>" +
            "<text x='70' y='68' text-anchor='middle' class='tcq-donut-so'>" + ty(tong) + " tỷ</text><text x='70' y='86' text-anchor='middle' class='tcq-donut-chu'>Chi bổ sung</text></svg>";
    }
    function moPhanBo() {
        var c = S.c, pb = $.extend(true, { Phong: [], TyLe: {}, GhiChu: {} }, c.PhanBo || {}), loai = (c.Loai || []);
        var $h = $("<div class='tcq-nen'><div class='tcq-hop is-rong is-pb' role='dialog' aria-modal='true'><header><b><i class='fas fa-users-cog'></i> Bảng phân bổ chi bổ sung theo phòng ban — " + E(S.kq.ky.ten) + "</b><button type='button' class='tcq-x' aria-label='Đóng'>✕</button></header>" +
            "<div class='tcq-hop-than'>" + (c.PhanBoKeThua ? "<p class='tcq-chu is-canh'>Kỳ này chưa có bảng riêng — đang mở bảng của " + E(c.PhanBoKeThua) + ". Lưu sẽ đặt bảng cho " + E(S.kq.ky.ten) + ".</p>" : "") +
            "<div class='tcq-pb-them'><select class='tcq-o' data-pb-chon><option value=''>＋ Thêm phòng ban…</option></select></div>" +
            "<div class='tcq-bang-cuon' data-pb-bang></div>" +
            "<p class='tcq-chu'>Nhập % lợi nhuận của loại dự án chi cho từng phòng (ví dụ 21 = 21%). Tổng một loại không vượt 100%.</p>" +
            "<label class='tcq-ch-o is-dai'><span>Lý do thay đổi</span><input class='tcq-o' data-lydo placeholder='Không bắt buộc'></label></div>" +
            "<footer><button type='button' class='tcq-nut' data-ls><i class='fas fa-history'></i> Lịch sử</button><span class='tcq-gian'></span><button type='button' class='tcq-nut' data-huy>Huỷ</button><button type='button' class='tcq-nut is-chinh' data-luu><i class='fas fa-save'></i> Lưu</button></footer></div></div>").appendTo("body");
        function docBang() {   // giữ số đang gõ khi thêm / bỏ phòng
            $h.find("[data-pb-o]").each(function () { var a = this.getAttribute("data-pb-o").split("|"), v = docSo(this.value); pb.TyLe[a[0]] = pb.TyLe[a[0]] || {}; if (!isNaN(v) && v) pb.TyLe[a[0]][a[1]] = v; else delete pb.TyLe[a[0]][a[1]]; });
            $h.find("[data-pb-gc]").each(function () { var v = $.trim(this.value); if (v) pb.GhiChu[this.getAttribute("data-pb-gc")] = v; else delete pb.GhiChu[this.getAttribute("data-pb-gc")]; });
        }
        function veBang() {
            var co = {}; pb.Phong.forEach(function (p) { co[String(p.Id).toLowerCase()] = 1; });
            $h.find("[data-pb-chon]").html("<option value=''>＋ Thêm phòng ban…</option>" + (c.PhongBan || []).filter(function (p) { return !co[String(p.Id).toLowerCase()]; }).map(function (p) { return "<option value='" + E(p.Id) + "'>" + E(p.Ten) + "</option>"; }).join(""));
            if (!pb.Phong.length) { $h.find("[data-pb-bang]").html("<div class='tcq-cho'>Chọn phòng ban tham gia chia ở ô «＋ Thêm phòng ban».</div>"); return; }
            $h.find("[data-pb-bang]").html("<table class='tcq-bang tcq-bang-pb'><thead><tr><th>Loại dự án</th>" +
                pb.Phong.map(function (p, i) { return "<th>" + E(p.Ten) + " <button type='button' class='tcq-xp' data-pb-bo='" + i + "' aria-label='Bỏ phòng " + E(p.Ten) + "'>✕</button></th>"; }).join("") + "<th>Tổng</th><th>Ghi chú</th></tr></thead><tbody>" +
                loai.map(function (l) {
                    var r = pb.TyLe[l.Ma] || {}, m = {}; Object.keys(r).forEach(function (k) { m[k.toLowerCase()] = r[k]; });
                    return "<tr><td>" + E(l.Ten) + "</td>" + pb.Phong.map(function (p) { var id = String(p.Id).toLowerCase(); return "<td><input class='tcq-o tcq-pb-o' inputmode='decimal' data-pb-o='" + E(l.Ma) + "|" + id + "' value='" + (m[id] ? String(m[id]).replace(".", ",") : "") + "' aria-label='" + E(l.Ten + " · " + p.Ten) + "'></td>"; }).join("") +
                        "<td data-pb-tong='" + E(l.Ma) + "'></td><td><input class='tcq-o' data-pb-gc='" + E(l.Ma) + "' value='" + E(pb.GhiChu[l.Ma] || "") + "' aria-label='Ghi chú " + E(l.Ten) + "'></td></tr>";
                }).join("") + "</tbody></table>");
            tong();
        }
        function tong() {
            var loi = false;
            loai.forEach(function (l) {
                var t = 0; $h.find("[data-pb-o^='" + l.Ma + "|']").each(function () { t += so(docSo(this.value)); });
                if (t > 100.0001) loi = true;
                $h.find("[data-pb-tong='" + l.Ma + "']").html("<b class='" + (t > 100.0001 ? "is-xau" : "") + "'>" + pt(t, 2) + "</b>");
            });
            return !loi;
        }
        function dong() { $h.remove(); $(document).off("keydown.tcqpb"); }
        veBang();
        $h.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".tcq-x,[data-huy]", dong)
            .on("input", "[data-pb-o]", tong)
            .on("change", "[data-pb-chon]", function () { var id = this.value; if (!id) return; docBang(); var p = (c.PhongBan || []).filter(function (x) { return x.Id === id; })[0]; if (p) pb.Phong.push({ Id: p.Id, Ten: p.Ten }); veBang(); })
            .on("click", "[data-pb-bo]", function () {
                docBang(); var i = +this.getAttribute("data-pb-bo"), id = String(pb.Phong[i].Id).toLowerCase();
                pb.Phong.splice(i, 1); Object.keys(pb.TyLe).forEach(function (m) { Object.keys(pb.TyLe[m]).forEach(function (k) { if (k.toLowerCase() === id) delete pb.TyLe[m][k]; }); });
                veBang();
            })
            .on("click", "[data-ls]", function () { dong(); moLichSu(); })
            .on("click", "[data-luu]", function () {
                var loi = "";
                $h.find("[data-pb-o]").each(function () { var v = docSo(this.value); if (isNaN(v) || v < 0 || v > 100) loi = "Tỷ lệ phải từ 0 đến 100%."; });
                if (!loi && !tong()) loi = "Tổng chi bổ sung của một loại dự án không vượt 100%.";
                if (loi) { bao(false, loi); return; }
                docBang();
                var $n = $(this).prop("disabled", true);
                api("tctq-ghi", { Lenh: "LUU_PB", Nam: S.nam, Ky: S.ky, Thang: S.ky === "NAM" ? 0 : S.so, DanhSach: JSON.stringify({ PhanBo: pb, LyDo: $.trim($h.find("[data-lydo]").val()) || null }) })
                    .done(function (c2) { dong(); S.c = c2 || S.c; tinh(); ve(); bao(true, "Đã lưu bảng phân bổ " + S.kq.ky.ten + "."); })
                    .fail(function (m) { $n.prop("disabled", false); bao(false, m); });
            });
        $(document).on("keydown.tcqpb", function (e) { if (e.key === "Escape") { e.stopImmediatePropagation(); dong(); } });
    }
    function veThaoTac(pa) {
        var c = S.c, tt = pa ? pa.TrangThai : "", n = [];
        function nut(ma, ico, ten, lop, tat, goiY) { n.push("<button type='button' class='tcq-nut " + (lop || "") + "' data-tcq-lenh='" + ma + "'" + (tat ? " disabled title='" + E(goiY || "") + "'" : "") + "><i class='fas " + ico + "'></i> " + ten + "</button>"); }
        if (c.CoSua) {
            nut("LAP", "fa-file-signature", tt === "NHAP" ? "Cập nhật phương án phân phối" : "Lập phương án phân phối", "", tt && tt !== "NHAP", "Phương án đang trình / đã duyệt / đã chốt");
            nut("TRINH", "fa-paper-plane", "Trình phê duyệt", "", tt !== "NHAP", tt ? "Chỉ trình phương án nháp" : "Lập phương án trước");
        }
        if (c.LaCeo) {
            if (tt === "TRINH") { nut("DUYET", "fa-check", "Duyệt phương án", "is-chinh"); nut("TRALAI", "fa-undo", "Trả lại"); }
            nut("CHOT", "fa-lock", "Chốt quyết toán", "", tt !== "DUYET", "Cần duyệt phương án trước");
            if (tt === "CHOT") nut("MOKHOA", "fa-lock-open", "Mở khoá quyết toán");
        }
        var nk = "";
        if (pa) {
            var b = [];
            if (pa.NguoiLap) b.push("Lập: " + E(pa.NguoiLap) + " · " + E(pa.NgayLap));
            if (pa.NguoiTrinh) b.push("Trình: " + E(pa.NguoiTrinh) + " · " + E(pa.NgayTrinh));
            if (pa.NguoiDuyet) b.push("Duyệt: " + E(pa.NguoiDuyet) + " · " + E(pa.NgayDuyet));
            if (pa.NguoiChot) b.push("Chốt: " + E(pa.NguoiChot) + " · " + E(pa.NgayChot));
            nk = "<p class='tcq-chu'>" + b.join(" &nbsp;·&nbsp; ") + "</p>";
        }
        var tat = "<div class='tcq-nuts'><a class='tcq-nut' href='/ChiPhiDuAn/KeHoachTaiChinh?nam=" + S.nam + "'><i class='fas fa-clipboard-list'></i> Lập kế hoạch</a>" +
            "<button type='button' class='tcq-nut' data-tcq='tinh'><i class='fas fa-calculator'></i> Tính phân bổ</button>" +
            "<button type='button' class='tcq-nut' data-tcq-xem='doi-chieu-chi-phi'><i class='fas fa-coins'></i> Theo dõi chi phí</button>" +
            "<a class='tcq-nut' href='/QuanLyDuAn/Index'><i class='fas fa-chart-bar'></i> Báo cáo dự án</a></div>";   // 12/12: lối tắt theo hình 4.1 Trưởng phòng
        return khoi("fa-bolt", "Thao tác nhanh", "", "",
            (n.length ? "<div class='tcq-nuts'>" + n.join("") + "</div>" : "<p class='tcq-chu'>Phương án do CEO / Kế toán lập, CEO duyệt và chốt quyết toán.</p>") + tat + nk);
    }

    /* ---------- thao tác ---------- */
    function hoiLyDo(tieuDe, cb) {
        var $h = $("<div class='tcq-nen'><div class='tcq-hop' role='dialog' aria-modal='true'><header><b>" + E(tieuDe) + "</b><button type='button' class='tcq-x' aria-label='Đóng'>✕</button></header>" +
            "<textarea class='tcq-o tcq-lydo' rows='3' placeholder='Lý do (bắt buộc)'></textarea><footer><button type='button' class='tcq-nut' data-huy>Huỷ</button><button type='button' class='tcq-nut is-chinh' data-ok>Xác nhận</button></footer></div></div>").appendTo("body");
        function dong() { $h.remove(); $(document).off("keydown.tcqhop"); }
        $h.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".tcq-x,[data-huy]", dong)
            .on("click", "[data-ok]", function () { var v = $.trim($h.find(".tcq-lydo").val()); if (!v) { bao(false, "Nhập lý do."); return; } dong(); cb(v); });
        $(document).on("keydown.tcqhop", function (e) { if (e.key === "Escape") { e.stopImmediatePropagation(); dong(); } });
        setTimeout(function () { $h.find(".tcq-lydo").trigger("focus"); }, 30);
    }
    function ghi(lenh, json, ok) {
        return api("tctq-ghi", { Lenh: lenh, Nam: S.nam, Ky: S.ky, Thang: S.ky === "NAM" ? 0 : S.so, DanhSach: JSON.stringify(json || {}) })
            .done(function (c) { S.c = c || S.c; tinh(); ve(); bao(true, ok); }).fail(function (m) { bao(false, m); });
    }
    function lenh(ma) {
        var T = S.kq;
        if (ma === "LAP") {
            if (T.ln <= 0 && !confirm("Lợi nhuận kỳ này ≤ 0 — vẫn lập phương án (mọi quỹ = 0)?")) return;
            ghi("LAP", { SoLieu: soLieuChup() }, "Đã lưu phương án phân phối " + T.ky.ten + ".");
        } else if (ma === "TRINH") { if (confirm("Trình CEO duyệt phương án phân phối " + T.ky.ten + "?")) ghi("TRINH", {}, "Đã trình CEO."); }
        else if (ma === "DUYET") { if (confirm("Duyệt phương án phân phối " + T.ky.ten + "?")) ghi("DUYET", {}, "Đã duyệt phương án."); }
        else if (ma === "CHOT") { if (confirm("Chốt quyết toán " + T.ky.ten + "? Số phân phối sẽ bị khoá (chỉ CEO mở khoá).")) ghi("CHOT", {}, "Đã chốt quyết toán."); }
        else if (ma === "TRALAI") hoiLyDo("Trả lại phương án " + T.ky.ten, function (v) { ghi("TRALAI", { LyDo: v }, "Đã trả lại phương án."); });
        else if (ma === "MOKHOA") hoiLyDo("Mở khoá quyết toán " + T.ky.ten, function (v) { ghi("MOKHOA", { LyDo: v }, "Đã mở khoá quyết toán."); });
    }

    /* kế hoạch & quy chế — CEO / Kế toán */
    function moCauHinh() {
        var c = S.c, ch = $.extend(true, {}, c.CauHinh || {}), kh = ch.KeHoach || {}, kv = ch.LnKyVong || {};
        var loai = (c.Loai || []).map(function (l) { return "<label class='tcq-ch-o'><span>" + E(l.Ten) + "</span><input class='tcq-o' data-kv='" + E(l.Ma) + "' inputmode='decimal' value='" + so(kv[l.Ma]) + "'><em>%</em></label>"; }).join("");
        function dongQuy(q) { return "<div class='tcq-ch-quy'><input class='tcq-o' data-q-ten value='" + E(q.Ten || "") + "' placeholder='Tên quỹ'><input class='tcq-o' data-q-tl inputmode='decimal' value='" + so(q.TyLe) + "'><em>%</em><input type='hidden' data-q-ma value='" + E(q.Ma || "") + "'><button type='button' class='tcq-nut' data-q-xoa aria-label='Xoá quỹ'><i class='fas fa-trash-alt'></i></button></div>"; }
        var $h = $("<div class='tcq-nen'><div class='tcq-hop is-rong' role='dialog' aria-modal='true'><header><b><i class='fas fa-sliders-h'></i> Kế hoạch &amp; quy chế chia lợi nhuận năm " + S.nam + "</b><button type='button' class='tcq-x' aria-label='Đóng'>✕</button></header>" +
            "<div class='tcq-hop-than'>" + (c.DaDatNam ? "" : "<p class='tcq-chu is-canh'>Năm " + S.nam + " chưa đặt — đang lấy theo năm gần nhất / mặc định; Lưu để đặt riêng.</p>") +
            "<h5>Kế hoạch năm (đồng)</h5><div class='tcq-ch-luoi'>" +
            "<label class='tcq-ch-o'><span>Tổng thu</span><input class='tcq-o' data-kh='Thu' inputmode='numeric' value='" + tien(kh.Thu) + "'></label>" +
            "<label class='tcq-ch-o'><span>Tổng chi</span><input class='tcq-o' data-kh='Chi' inputmode='numeric' value='" + tien(kh.Chi) + "'></label>" +
            "<label class='tcq-ch-o'><span>Lợi nhuận</span><input class='tcq-o' data-kh='LN' inputmode='numeric' value='" + tien(kh.LN) + "'></label>" +
            "<label class='tcq-ch-o'><span>Tỷ lệ LN/Doanh thu</span><input class='tcq-o' data-kh='TyLeLN' inputmode='decimal' value='" + so(kh.TyLeLN) + "'><em>%</em></label>" +
            "<label class='tcq-ch-o'><span>Bù lỗ các năm trước</span><input class='tcq-o' data-bulo inputmode='numeric' value='" + tien(ch.BuLo) + "'></label></div>" +
            "<p class='tcq-chu'>Kỳ tháng / quý so với kế hoạch năm chia 12 / 4. Tỷ suất khoán công sửa ở cấu hình Khoán dự án (dự phòng thuế " + pt(c.DuPhongThue) + ").</p>" +
            "<h5>Tỷ suất lợi nhuận kỳ vọng theo loại dự án</h5><div class='tcq-ch-luoi'>" + loai + "</div>" +
            "<h5>Quy chế phân phối lợi nhuận <span data-q-tong></span></h5><div data-q-ds>" + (ch.Quy || []).map(dongQuy).join("") + "</div>" +
            "<button type='button' class='tcq-nut' data-q-them><i class='fas fa-plus'></i> Thêm quỹ</button>" +
            "<label class='tcq-ch-o is-dai'><span>Lý do thay đổi</span><input class='tcq-o' data-lydo placeholder='Không bắt buộc'></label></div>" +
            "<footer><button type='button' class='tcq-nut' data-ls><i class='fas fa-history'></i> Lịch sử</button><span class='tcq-gian'></span><button type='button' class='tcq-nut' data-huy>Huỷ</button><button type='button' class='tcq-nut is-chinh' data-luu><i class='fas fa-save'></i> Lưu</button></footer></div></div>").appendTo("body");
        function tong() { var t = 0; $h.find("[data-q-tl]").each(function () { t += so(docSo(this.value)); }); $h.find("[data-q-tong]").html("· tổng <b class='" + (Math.abs(t - 100) < 0.001 ? "is-tot" : "is-xau") + "'>" + pt(t, 2) + "</b> (phải 100%)"); return t; }
        function dong() { $h.remove(); $(document).off("keydown.tcqch"); }
        tong();
        $h.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".tcq-x,[data-huy]", dong)
            .on("input", "[data-q-tl]", tong)
            .on("click", "[data-q-xoa]", function () { $(this).closest(".tcq-ch-quy").remove(); tong(); })
            .on("click", "[data-q-them]", function () { $h.find("[data-q-ds]").append(dongQuy({ Ma: "Q" + Date.now().toString(36).toUpperCase(), Ten: "", TyLe: 0 })); tong(); })
            .on("click", "[data-ls]", function () { dong(); moLichSu(); })
            .on("click", "[data-luu]", function () {
                var loi = "", moi = { KeHoach: {}, BuLo: 0, LnKyVong: {}, Quy: [] };
                $h.find("[data-kh]").each(function () { var v = docSo(this.value); if (isNaN(v) || v < 0) loi = "Kế hoạch không hợp lệ."; moi.KeHoach[this.getAttribute("data-kh")] = v; });
                var bl = docSo($h.find("[data-bulo]").val()); if (isNaN(bl) || bl < 0) loi = "Bù lỗ không hợp lệ."; moi.BuLo = bl;
                $h.find("[data-kv]").each(function () { var v = docSo(this.value); if (isNaN(v) || v < 0 || v > 100) loi = "Tỷ suất kỳ vọng phải từ 0 đến 100%."; moi.LnKyVong[this.getAttribute("data-kv")] = v; });
                $h.find(".tcq-ch-quy").each(function () {
                    var t = $.trim($(this).find("[data-q-ten]").val()), v = docSo($(this).find("[data-q-tl]").val());
                    if (!t || isNaN(v) || v < 0) loi = "Mỗi quỹ cần tên và tỷ lệ không âm.";
                    moi.Quy.push({ Ma: $(this).find("[data-q-ma]").val(), Ten: t, TyLe: v });
                });
                if (!loi && Math.abs(tong() - 100) > 0.001) loi = "Tổng tỷ lệ các quỹ phải bằng 100%.";
                if (loi) { bao(false, loi); return; }
                var $n = $(this).prop("disabled", true);
                api("tctq-ghi", { Lenh: "LUU_CH", Nam: S.nam, Ky: S.ky, Thang: S.ky === "NAM" ? 0 : S.so, DanhSach: JSON.stringify({ CauHinh: moi, LyDo: $.trim($h.find("[data-lydo]").val()) || null }) })
                    .done(function (c2) { dong(); S.c = c2 || S.c; tinh(); ve(); bao(true, "Đã lưu kế hoạch & quy chế năm " + S.nam + "."); })
                    .fail(function (m) { $n.prop("disabled", false); bao(false, m); });
            });
        $(document).on("keydown.tcqch", function (e) { if (e.key === "Escape") { e.stopImmediatePropagation(); dong(); } });
    }
    function moLichSu() {
        var $h = $("<div class='tcq-nen'><div class='tcq-hop is-rong' role='dialog' aria-modal='true'><header><b><i class='fas fa-history'></i> Lịch sử quy chế &amp; phương án năm " + S.nam + "</b><button type='button' class='tcq-x' aria-label='Đóng'>✕</button></header>" +
            "<div class='tcq-hop-than'><div class='tcq-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tải…</div></div></div></div>").appendTo("body");
        function dong() { $h.remove(); $(document).off("keydown.tcqls"); }
        $h.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".tcq-x", dong);
        $(document).on("keydown.tcqls", function (e) { if (e.key === "Escape") { e.stopImmediatePropagation(); dong(); } });
        var TEN = { LAP: "Lập / cập nhật", TRINH: "Trình duyệt", DUYET: "Duyệt", TRALAI: "Trả lại", CHOT: "Chốt quyết toán", MOKHOA: "Mở khoá" };
        api("tctq-ls", { Nam: S.nam, Ky: S.ky, Thang: S.ky === "NAM" ? 0 : S.so }).done(function (r) {
            r = r || {};
            var pp = (r.PhanPhoi || []).map(function (x) { return "<tr><td>" + E(x.Ngay) + "</td><td>" + (x.Ky === "NAM" ? "Năm" : (x.Ky === "QUY" ? "Quý " : "Tháng ") + x.So) + "</td><td>" + E(TEN[x.HanhDong] || x.HanhDong) + "</td><td>" + E(x.Nguoi) + "</td><td>" + E(x.LyDo || "") + "</td></tr>"; }).join("");
            var ch = (r.CauHinh || []).map(function (x) { return "<tr><td>" + E(x.Ngay) + "</td><td>" + E(x.Nguoi) + "</td><td>" + E(x.LyDo || "") + "</td><td>" + (S.c.CoSua ? "<button type='button' class='tcq-nut' data-ph='" + E(x.Id) + "'><i class='fas fa-undo'></i> Về trước lần này</button>" : "") + "</td></tr>"; }).join("");
            var pbl = (r.PhanBo || []).map(function (x) { return "<tr><td>" + E(x.Ngay) + "</td><td>" + (x.Ky === "NAM" ? "Năm" : (x.Ky === "QUY" ? "Quý " : "Tháng ") + x.So) + "</td><td>" + E(x.Nguoi) + "</td><td>" + E(x.LyDo || "") + "</td><td>" + (S.c.CoSua && x.PhucHoi ? "<button type='button' class='tcq-nut' data-phpb='" + E(x.Id) + "'><i class='fas fa-undo'></i> Về trước lần này</button>" : "") + "</td></tr>"; }).join("");
            $h.find(".tcq-hop-than").html("<h5>Bảng phân bổ chi bổ sung theo phòng ban</h5><div class='tcq-bang-cuon'><table class='tcq-bang is-trai'><thead><tr><th>Lúc</th><th>Kỳ</th><th>Người</th><th>Lý do</th><th></th></tr></thead><tbody>" +
                (pbl || "<tr><td colspan='5' class='tcq-rong'>Không có dữ liệu</td></tr>") + "</tbody></table></div>" +
                "<h5>Phương án phân phối</h5><div class='tcq-bang-cuon'><table class='tcq-bang is-trai'><thead><tr><th>Lúc</th><th>Kỳ</th><th>Thao tác</th><th>Người</th><th>Lý do</th></tr></thead><tbody>" +
                (pp || "<tr><td colspan='5' class='tcq-rong'>Không có dữ liệu</td></tr>") + "</tbody></table></div>" +
                "<h5>Kế hoạch &amp; quy chế</h5><div class='tcq-bang-cuon'><table class='tcq-bang is-trai'><thead><tr><th>Lúc</th><th>Người</th><th>Lý do</th><th></th></tr></thead><tbody>" +
                (ch || "<tr><td colspan='4' class='tcq-rong'>Không có dữ liệu</td></tr>") + "</tbody></table></div>");
        }).fail(function (m) { $h.find(".tcq-hop-than").html("<div class='tcq-cho is-loi'>" + E(m) + "</div>"); });
        $h.on("click", "[data-phpb]", function () {
            var id = this.getAttribute("data-phpb");
            if (!confirm("Phục hồi bảng phân bổ kỳ " + S.kq.ky.ten + " về trước lần lưu này?")) return;
            api("tctq-ghi", { Lenh: "PHUCHOI_PB", Nam: S.nam, Ky: S.ky, Thang: S.ky === "NAM" ? 0 : S.so, DanhSach: JSON.stringify({ LsId: id }) })
                .done(function (c2) { dong(); S.c = c2 || S.c; tinh(); ve(); bao(true, "Đã phục hồi bảng phân bổ."); }).fail(function (m) { bao(false, m); });
        });
        $h.on("click", "[data-ph]", function () {
            var id = this.getAttribute("data-ph");
            if (!confirm("Phục hồi kế hoạch & quy chế về trạng thái trước lần lưu này?")) return;
            api("tctq-ghi", { Lenh: "PHUCHOI_CH", Nam: S.nam, Ky: S.ky, Thang: S.ky === "NAM" ? 0 : S.so, DanhSach: JSON.stringify({ LsId: id }) })
                .done(function (c2) { dong(); S.c = c2 || S.c; tinh(); ve(); bao(true, "Đã phục hồi."); }).fail(function (m) { bao(false, m); });
        });
    }
    function xuat() {
        var T = S.kq; if (!T) return;
        var r = [["Tổng quan tài chính " + T.ky.ten], [], ["Chỉ tiêu", "Thực hiện (đồng)", "Kế hoạch (đồng)"],
            ["Tổng thu", Math.round(T.thu), Math.round(T.kh.thu)], ["Tổng chi", Math.round(T.chi), Math.round(T.kh.chi)],
            ["Lợi nhuận (dự kiến)", Math.round(T.ln), Math.round(T.kh.ln)], ["Tỷ lệ LN/Doanh thu (%)", T.tyLe.toFixed(1), T.kh.tyLe], [],
            ["Cơ cấu thu", "Doanh thu", "Tỷ suất khoán (%)", "Khoán công", "Tỷ suất LN kỳ vọng (%)", "LN kỳ vọng"]];
        T.loai.forEach(function (g) { if (g.dt || !g.chua) r.push([g.ten, Math.round(g.dt), g.khoan == null ? "" : g.khoan, g.khoanTien == null ? "" : Math.round(g.khoanTien), g.kv, Math.round(g.lnkv)]); });
        r.push([], ["Cơ cấu chi", "Số tiền"], ["Định phí", Math.round(T.dinh)], ["Biến phí", Math.round(T.bien)], ["Dự phòng thuế (" + T.dpTyLe + "%)", Math.round(T.dp)], [],
            ["Chia lợi nhuận", "Tỷ lệ (%)", "Số tiền"], ["Lợi nhuận sau thuế", "", Math.round(T.ln)], ["Bù lỗ các năm trước", "", Math.round(T.buLo)], ["Lợi nhuận phân phối", "", Math.round(T.pp)]);
        T.quy.forEach(function (q) { r.push([q.ten, q.tyLe, Math.round(q.tien)]); });
        if (T.pb.phong.length) {
            r.push([], ["Phân bổ chi bổ sung theo phòng ban", "Lợi nhuận"].concat(T.pb.phong.map(function (p) { return p.ten + " (%)"; }), ["Tổng (%)", "Số tiền", "Ghi chú"]));
            T.pb.dong.forEach(function (d) { r.push([d.ten, Math.round(d.ln)].concat(T.pb.phong.map(function (p) { return d.pt[p.id] || ""; }), [d.tong, Math.round(d.tien), d.ghiChu])); });
            r.push(["Số tiền theo phòng", ""].concat(T.pb.phong.map(function (p) { return Math.round(p.tien); }), ["", Math.round(T.pb.tien), ""]));
        }
        var csv = "﻿" + r.map(function (x) { return x.map(function (v) { v = String(v == null ? "" : v); return /[",;\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; }).join(","); }).join("\r\n");
        var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" }));
        a.download = "TongQuanTaiChinh_" + (S.ky === "NAM" ? S.nam : S.ky + S.so + "_" + S.nam) + ".csv"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
    }

    function mount(sel, o) {
        S.$r = $(sel); if (!S.$r.length) return;
        S.boTab = o && o.boTab;
        try {   // 12/12: link sâu ?tqnam=2026&tqky=QUY&tqso=2 (từ màn Lợi nhuận – Phân phối)
            var q = new URLSearchParams(location.search), qk = (q.get("tqky") || "").toUpperCase();
            if (+q.get("tqnam") > 2000) S.nam = +q.get("tqnam");
            if (qk === "NAM" || qk === "QUY" || qk === "THANG") { S.ky = qk; S.so = Math.max(1, +q.get("tqso") || 1); }
        } catch (e) { }
        khung(); tai();
        S.$r.on("click", "[data-tcq-ky]", function () { S.ky = this.getAttribute("data-tcq-ky"); S.so = S.ky === "QUY" ? Math.ceil((nay.getMonth() + 1) / 3) : nay.getMonth() + 1; $(this).addClass("active").siblings().removeClass("active"); veChonSo(); tai(); })
            .on("change", "[data-tcq-so]", function () { S.so = +this.value; tai(); })
            .on("change", "[data-tcq-nam]", function () { S.nam = +this.value; tai(); })
            .on("change", "[data-tcq-da]", function () { S.duAn = this.value; if (S.d) { tinh(); ve(); } })
            .on("click", "[data-tcq=phanbo]", moPhanBo)
            .on("click", "[data-tcq=tinh]", function () { tai(); })
            .on("click", "[data-tcq=xuat]", xuat)
            .on("click", "[data-tcq=cauhinh]", moCauHinh)
            .on("click", "[data-tcq-lenh]", function () { lenh(this.getAttribute("data-tcq-lenh")); })
            .on("click", "[data-tcq-dv]", function () { S.dv = this.getAttribute("data-tcq-dv"); try { localStorage.setItem("sbTcqDv", S.dv); } catch (e) { } if (S.kq) ve(); })
            .on("click", "[data-tcq-xem]", function () { var x = this.getAttribute("data-tcq-xem"); if (x === "lichsu") moLichSu(); else if (x === "chia") moChia(); else if (w.fdxMoTab) w.fdxMoTab(x); else if (x === "doi-chieu-chi-phi" || x === "dieu-hanh") location.href = x === "doi-chieu-chi-phi" ? "/QuanLyChi/Index?xem=doichieu" : "/DashBoardTaiChinh/Index#" + x; });
    }
    /* ================= 13/12/2026 — «Tổng quan phân bổ – phòng mình» (hình 3 Trưởng phòng / leader; /ChiPhiDuAn/TongQuanPhong) =================
       Số do BE cắt sẵn (tctq-phong → CORE LaiLoDuAnService.TongQuanPhong.cs): % đạt kế hoạch công ty (không số tiền), tỷ lệ chia mọi phòng (quy chế công khai),
       số tiền CHỈ của phòng người xem. Không sửa, không lập / trình phương án (việc của CEO / Kế toán ở bản Ban Giám đốc). */
    var Q = { $r: null, ky: "NAM", nam: nay.getFullYear(), so: nay.getMonth() + 1, seq: 0, dv: S.dv, kq: null, duAn: "" };
    function khungPhong() {
        var nam = [], y0 = nay.getFullYear();
        for (var y = y0 + 1; y >= 2024; y--) nam.push("<option value='" + y + "'" + (y === Q.nam ? " selected" : "") + ">" + y + "</option>");
        Q.$r.html("<div class='tcq tcq-phong'>" +
            "<div class='tcq-dau'><div class='tcq-ten'><span class='tcq-ico'><i class='fas fa-users-cog'></i></span><div><b>Tổng quan phân bổ tài chính <span data-tqp-ten></span></b>" +
            "<small>Tình hình thực hiện kế hoạch của công ty và phần chi bổ sung của phòng bạn theo Quy chế</small></div></div></div>" +
            "<div class='tcq-loc'><span>Kỳ theo dõi:</span><div class='lc-switch tcq-gat' role='tablist' aria-label='Kỳ theo dõi'>" +
            ["THANG:Tháng", "QUY:Quý", "NAM:Năm"].map(function (x) { var a = x.split(":"); return "<button type='button' data-tqp-ky='" + a[0] + "' class='" + (Q.ky === a[0] ? "active" : "") + "'>" + a[1] + "</button>"; }).join("") +
            "</div><select class='tcq-o' data-tqp-so hidden aria-label='Tháng / quý'></select>" +
            "<label class='tcq-nhan'>Năm:<select class='tcq-o' data-tqp-nam>" + nam.join("") + "</select></label>" +
            // 13/12: lọc một dự án — chỉ dự án phòng bạn tham gia có phát sinh trong kỳ (danh sách do BE trả)
            "<label class='tcq-nhan tcq-nhan-da'>Dự án:<select class='tcq-o tcq-o-da' data-tqp-da><option value=''>Dự án phòng bạn tham gia</option></select></label>" +
            "<span class='tcq-tt' data-tqp-tt></span></div>" +
            "<div class='tcq-than'><div class='tcq-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp số liệu…</div></div></div>");
        veChonSoPhong();
    }
    function veChonSoPhong() {
        var $s = Q.$r.find("[data-tqp-so]");
        if (Q.ky === "NAM") { $s.prop("hidden", true); return; }
        var n = Q.ky === "QUY" ? 4 : 12, h = [];
        if (Q.so > n) Q.so = n;
        for (var i = 1; i <= n; i++) h.push("<option value='" + i + "'" + (i === Q.so ? " selected" : "") + ">" + (Q.ky === "QUY" ? "Quý " : "Tháng ") + i + "</option>");
        $s.html(h.join("")).prop("hidden", false);
    }
    function taiPhong() {
        var my = ++Q.seq;
        Q.$r.find(".tcq-than").html("<div class='tcq-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp số liệu…</div>");
        var gui = { Nam: Q.nam, Ky: Q.ky, Thang: Q.ky === "NAM" ? 0 : Q.so };
        if (Q.duAn) gui.DuAnId = Q.duAn;
        api("tctq-phong", gui)
            .done(function (r) { if (my !== Q.seq) return; Q.kq = r || {}; vePhong(); })
            .fail(function (m) { if (my !== Q.seq) return; Q.$r.find(".tcq-than").html("<div class='tcq-cho is-loi'><i class='fas fa-exclamation-triangle'></i> " + E(m) + "</div>"); });
    }
    function thePt(ico, lop, ten, v, phu) {
        return "<div class='tcq-the " + lop + "'><span class='tcq-the-ico'><i class='fas " + ico + "'></i></span><div class='tcq-the-so'><small>" + ten + "</small>" +
            "<b>" + (v == null ? "—" : pt(v)) + "</b></div><div class='tcq-the-kh'><span>" + (v == null ? "Chưa đặt kế hoạch kỳ" : phu) + "</span></div></div>";
    }
    function vePhong() {
        var r = Q.kq, P = r.PhanBo || {}, ph = P.Phong || [], gt = Q.dv === "gt", toi = r.Phong || null, k = r.Kpi || {};
        var dsDa = r.DuAn || []; Q.duAn = r.DuAnId || "";   // dự án không còn trong danh sách kỳ này → BE bỏ lọc
        Q.$r.find("[data-tqp-da]").html("<option value=''>Dự án phòng bạn tham gia (" + dsDa.length + ")</option>" +
            dsDa.map(function (x) { return "<option value='" + E(x.Id) + "'" + (x.Id === Q.duAn ? " selected" : "") + ">" + E(x.Ten) + "</option>"; }).join(""));
        var mot = !!Q.duAn, dv = mot ? "dự án" : "công ty";
        Q.$r.find("[data-tqp-ten]").text(toi && toi.Ten ? "— " + toi.Ten : "");
        var tt = r.PhuongAn ? TT[r.PhuongAn] : null;
        Q.$r.find("[data-tqp-tt]").html(tt ? "<span class='tcq-nhanTT " + tt[1] + "'>Phương án " + E(r.KyTen) + ": " + tt[0] + "</span>" : "");
        var h = "<div class='tcq-kpi'>" +
            thePt("fa-coins", "is-thu", "Doanh thu " + dv, k.Thu, mot ? "so với kế hoạch thu kỳ của công ty" : "đạt so với kế hoạch kỳ") +
            thePt("fa-hand-holding-usd", "is-chi", "Tổng chi " + dv, k.Chi, mot ? "so với kế hoạch chi kỳ của công ty" : "so với kế hoạch chi kỳ") +
            thePt("fa-chart-line", "is-ln", "Lợi nhuận " + dv, k.LoiNhuan, mot ? "so với kế hoạch lợi nhuận kỳ của công ty" : "đạt so với kế hoạch kỳ") +
            "<div class='tcq-the is-pb'><span class='tcq-the-ico'><i class='fas fa-hand-holding-heart'></i></span><div class='tcq-the-so'><small>Chi bổ sung phòng bạn <em>(dự kiến)</em></small>" +
            "<b>" + (P.CoPhongToi ? ty(P.TienToi) + " tỷ" : "—") + "</b></div><div class='tcq-the-kh'><span>" +
            (!toi ? "Tài khoản chưa gắn phòng ban trong hồ sơ nhân sự" : P.CoPhongToi ? "Chiếm " + pt(P.TyLeToi) + " tổng chi bổ sung" : "Phòng bạn chưa có tỷ lệ trong kỳ") + "</span></div></div></div>";
        if (!ph.length) {
            h += "<section class='tcq-khoi'><header><b><i class='fas fa-layer-group'></i>Cơ cấu thu &amp; phân bổ chi phí</b></header><div class='tcq-cho'>Kỳ " + E(r.KyTen) + " chưa có bảng tỷ lệ công đóng góp của các phòng ban (CEO / Kế toán đặt bảng này).</div></section>";
            Q.$r.find(".tcq-than").html(h); return;
        }
        var dau = "<tr><th rowspan='2'>STT</th><th rowspan='2'>Cơ cấu thu (loại dự án)</th><th colspan='" + ph.length + "' class='tcq-pb-nhom'>Chi bổ sung theo tỷ lệ công đóng góp của phòng" + (gt ? " (tỷ đồng — chỉ phòng bạn)" : " (% lợi nhuận)") + "</th><th rowspan='2'>Tổng chi<small>bổ sung</small></th><th rowspan='2'>Ghi chú</th></tr><tr>" +
            ph.map(function (p, i) { return "<th class='" + (p.LaToi ? "is-toi" : "") + "'><i class='tcq-cham' style='background:var(" + MAU[i % 8] + ")'></i>" + E(p.Ten) + (p.LaToi ? " <em>(phòng bạn)</em>" : "") + "</th>"; }).join("") + "</tr>";
        var than = (P.Dong || []).map(function (d, i) {
            var pt0 = d.Pt || {};
            return "<tr" + (d.Tong ? "" : " class='is-rong'") + "><td>" + (i + 1) + "</td><td>" + E(d.Ten) + "</td>" +
                ph.map(function (p) { var v = so(pt0[p.Id]); return "<td class='" + (p.LaToi ? "is-toi" : "") + "'>" + (!v ? "—" : gt ? (p.LaToi ? ty(d.TienToi) : "·") : pt(v, 2)) + "</td>"; }).join("") +
                "<td><span class='tcq-pb-tong'>" + pt(d.Tong, 2) + "</span></td><td class='tcq-pb-gc'>" + E(d.GhiChu) + "</td></tr>";
        }).join("");
        var chan = "<tr><td colspan='2'>Tỷ lệ trong tổng chi bổ sung</td>" + ph.map(function (p) { return "<td class='" + (p.LaToi ? "is-toi" : "") + "'>" + (gt && p.LaToi ? ty(p.Tien) : pt(p.TyLe)) + "</td>"; }).join("") + "<td>100%</td><td></td></tr>";
        h += "<section class='tcq-khoi tcq-pb'><header><b><i class='fas fa-layer-group'></i>Cơ cấu thu &amp; phân bổ chi phí <em>(" + E(r.KyTen) + (mot ? " · một dự án" : "") + ")</em></b><span class='tcq-pb-nut'>" + nutGat(Q.dv) + "</span></header>" +
            (mot && r.PhuongAn && r.PhuongAn !== "NHAP" ? "<p class='tcq-chu is-canh'><i class='fas fa-info-circle'></i> Đang xem một dự án: số tạm tính theo dự án, không phải số trong phương án đã " + (r.PhuongAn === "CHOT" ? "chốt" : "trình / duyệt") + " (phương án tính cho cả công ty).</p>" : "") +
            (P.KeThua ? "<p class='tcq-chu is-canh'><i class='fas fa-info-circle'></i> Kỳ " + E(r.KyTen) + " chưa đặt bảng riêng — đang dùng bảng của " + E(P.KeThua) + ".</p>" : "") +
            "<div class='tcq-bang-cuon'><table class='tcq-bang tcq-bang-pb tcq-bang-gop'><thead>" + dau + "</thead><tbody>" + than + "</tbody><tfoot>" + chan + "</tfoot></table></div>" +
            "<p class='tcq-chu'>Tỷ lệ là quy chế công khai cho mọi phòng; số tiền chỉ hiện phần của phòng bạn. Chi bổ sung = lợi nhuận (sau dự phòng thuế) của loại dự án × % đóng góp; loại dự án lỗ không chia.</p></section>";
        var dsT = ph.map(function (p) { return { ten: p.Ten, tien: so(p.TyLe), tyLe: so(p.TyLe) }; });
        h += "<div class='tcq-ba-cot is-hai'>" + khoi("fa-chart-pie", "Tỷ lệ chi bổ sung giữa các phòng", "", "",
            "<div class='tcq-chia'>" + donutTyLe(dsT, P.CoPhongToi ? pt(P.TyLeToi) : "—") + "<div class='tcq-bang-cuon'><table class='tcq-bang is-quy'><thead><tr><th>Phòng ban</th><th>Tỷ lệ</th><th>Giá trị<small>(tỷ đồng)</small></th></tr></thead><tbody>" +
            ph.map(function (p, i) { return "<tr class='" + (p.LaToi ? "is-toi" : "") + "'><td><i class='tcq-cham' style='background:var(" + MAU[i % 8] + ")'></i>" + E(p.Ten) + "</td><td>" + pt(p.TyLe) + "</td><td>" + (p.LaToi ? ty(p.Tien) : "—") + "</td></tr>"; }).join("") +
            "</tbody></table></div></div>") +
            khoi("fa-bolt", "Lối tắt", "", "", "<div class='tcq-nuts'><a class='tcq-nut' href='/QuanLyDuAn/Index'><i class='fas fa-chart-bar'></i> Báo cáo dự án</a>" +
                "<a class='tcq-nut' href='/ChiPhiDuAn/Index'><i class='fas fa-coins'></i> Chi phí dự án</a><a class='tcq-nut' href='/ChiPhiDuAn/KeHoachPhongBan?nam=" + Q.nam + "'><i class='fas fa-clipboard-list'></i> Kế hoạch phòng ban</a></div>" +
                "<p class='tcq-chu'>Số tiền toàn công ty và phương án phân phối do Ban Giám đốc / Kế toán theo dõi ở «Tổng quan tài chính».</p>") + "</div>";
        Q.$r.find(".tcq-than").html(h);
    }
    function donutTyLe(ds, giua) {
        var R = 54, C = 2 * Math.PI * R, off = 0, tong = ds.reduce(function (a, q) { return a + q.tien; }, 0);
        var cung = tong > 0 ? ds.map(function (q, i) {
            var l = C * q.tien / tong, x = "<circle r='" + R + "' cx='70' cy='70' fill='none' stroke='var(" + MAU[i % 8] + ")' stroke-width='26' stroke-dasharray='" + l.toFixed(2) + " " + (C - l).toFixed(2) + "' stroke-dashoffset='" + (-off).toFixed(2) + "'><title>" + E(q.ten + " · " + pt(q.tyLe)) + "</title></circle>";
            off += l; return x;
        }).join("") : "<circle r='" + R + "' cx='70' cy='70' fill='none' stroke='var(--border-color, #e5e9ef)' stroke-width='26'/>";
        return "<svg class='tcq-donut' viewBox='0 0 140 140' role='img' aria-label='Tỷ lệ chi bổ sung giữa các phòng'><g transform='rotate(-90 70 70)'>" + cung + "</g>" +
            "<text x='70' y='68' text-anchor='middle' class='tcq-donut-so'>" + E(giua) + "</text><text x='70' y='86' text-anchor='middle' class='tcq-donut-chu'>Phòng bạn</text></svg>";
    }
    function mountPhong(sel, o) {
        Q.$r = $(sel); if (!Q.$r.length) return; o = o || {};
        if (o.nam > 2000) Q.nam = o.nam;
        if (o.ky === "NAM" || o.ky === "QUY" || o.ky === "THANG") { Q.ky = o.ky; Q.so = Math.max(1, o.so || (o.ky === "QUY" ? Math.ceil((nay.getMonth() + 1) / 3) : nay.getMonth() + 1)); }
        khungPhong(); taiPhong();
        Q.$r.on("click", "[data-tqp-ky]", function () { Q.ky = this.getAttribute("data-tqp-ky"); Q.so = Q.ky === "QUY" ? Math.ceil((nay.getMonth() + 1) / 3) : nay.getMonth() + 1; $(this).addClass("active").siblings().removeClass("active"); veChonSoPhong(); taiPhong(); })
            .on("change", "[data-tqp-so]", function () { Q.so = +this.value; taiPhong(); })
            .on("change", "[data-tqp-nam]", function () { Q.nam = +this.value; taiPhong(); })
            .on("change", "[data-tqp-da]", function () { Q.duAn = this.value; taiPhong(); })
            .on("click", "[data-tcq-dv]", function () { Q.dv = this.getAttribute("data-tcq-dv"); try { localStorage.setItem("sbTcqDv", Q.dv); } catch (e) { } if (Q.kq) vePhong(); });
    }
    w.SBTcTongQuan = { mount: mount, mountPhong: mountPhong, tinhSo: tinhSo, TT: TT, MAU: MAU, donut: donut, tai: function () { if (S.$r) tai(); } };
})(window, window.jQuery);
