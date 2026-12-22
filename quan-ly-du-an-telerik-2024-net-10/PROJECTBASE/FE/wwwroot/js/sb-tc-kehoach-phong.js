/* 12/12/2026 — KẾ HOẠCH PHÒNG BAN NĂM («Mô tả smartbee» 4.2 — hình 53 Phòng Dự án · 54 Phòng Công nghệ · 55 Phòng Triển khai). Một màn, chọn phòng.
   /ChiPhiDuAn/KeHoachPhongBan?nam=&phong= — dữ liệu /ChiPhiDuAn/LaiLoApi/tckp-doc | tckp-ghi → sp_TC_KeHoachPhong.
   - Nhân sự + chi phí nhân sự = dòng của phòng trong Kế hoạch chi phí năm toàn công ty (một nguồn — sửa ở màn đó); công thức tháng dùng chung SBTcKeHoach.tinh.
   - Danh mục dự án kế hoạch: chép từ dự án có người chủ trì thuộc phòng (giá trị HĐ, Kế hoạch chi phí dự án), sửa / thêm dự án dự kiến;
     doanh thu & chi phí dự án chia đều theo ngày trong khoảng thời gian thực hiện → tháng / quý.
   - Chi phí vận hành phòng theo tháng + chỉ tiêu hiệu quả (KPI) nhập tại màn. Luồng như kế hoạch năm (Lưu nháp → Trình → Duyệt CEO), lịch sử + phục hồi.
   Cần sb-tc-kehoach.js nạp trước. SBTcKeHoachPhong.ve(host, { nam, phong }) */
(function (w, $) {
    "use strict";
    if (!$ || w.SBTcKeHoachPhong || !w.SBTcKeHoach) return;
    var K = w.SBTcKeHoach, T = K.tinh, MAU = K.MAU, API = "/ChiPhiDuAn/LaiLoApi/";
    var TT = { "": ["Chưa lập", ""], NHAP: ["Đang lập kế hoạch", "nhap"], TRINH: ["Chờ duyệt", "trinh"], DUYET: ["Đã duyệt", "duyet"] };
    var TTDA = { KH: ["Kế hoạch", "duyet"], CB: ["Chuẩn bị", "trinh"] };
    var THG = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v) { var n = parseFloat(String(v == null ? "" : v).replace(/\./g, "").replace(/\s/g, "").replace(",", ".")); return isFinite(n) ? n : 0; }
    function n0(v) { return Math.round(+v || 0).toLocaleString("vi-VN"); }
    function tr(v, le) { le = le == null ? 1 : le; return ((+v || 0) / 1e6).toLocaleString("vi-VN", { minimumFractionDigits: le, maximumFractionDigits: le }); }
    function pt(v) { return v == null || !isFinite(v) ? "—" : (v * 100).toLocaleString("vi-VN", { minimumFractionDigits: 1, maximumFractionDigits: 1 }) + "%"; }
    function ngayVN(s) { return s ? String(s).slice(8, 10) + "/" + String(s).slice(5, 7) + "/" + String(s).slice(0, 4) : ""; }
    function sum(l) { return l.reduce(function (a, x) { return a + (+x || 0); }, 0); }
    function goi(ten, body) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) { return r && r.Success ? r.Result : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                  function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    function bao(ok, m) { if (w.toastr) w.toastr[ok ? "success" : "error"](m); else if (!ok) w.alert(m); }
    var CSS2 = ".tkp-gantt{position:relative;height:16px;background:color-mix(in srgb,var(--border-color,#dfe3ea) 40%,transparent);border-radius:4px;min-width:240px}.tkp-gantt i{position:absolute;top:2px;bottom:2px;border-radius:4px;background:var(--primary-color,#2f6fed)}.tkp-gantt i.cb{background:var(--color-success,#16a34a)}" +
        ".tkp-kpi td input{text-align:left!important}.tkp-tt{display:inline-block;padding:2px 8px;border-radius:10px;font-size:12px;font-weight:600}.tkp-tt.duyet{background:color-mix(in srgb,var(--primary-color,#2f6fed) 14%,transparent);color:var(--primary-color,#2f6fed)}.tkp-tt.trinh{background:color-mix(in srgb,var(--color-warning,#f59e0b) 18%,transparent);color:var(--color-warning-text,#b45309)}" +
        ".tkh-bang input[type=date]{min-height:34px;border:1px solid var(--border-color,#dfe3ea);border-radius:6px;padding:0 4px}";

    /* doanh thu / chi phí dự án chia theo tháng: chia đều theo ngày trong [Tu, Den] ∩ năm */
    function chiaThang(nam, tu, den, tien) {
        var a = new Date(tu || (nam + "-01-01")), b = new Date(den || (nam + "-12-31")), d0 = new Date(nam, 0, 1), d1 = new Date(nam, 11, 31);
        if (isNaN(a) || isNaN(b) || b < a) return THG.map(function () { return 0; });
        var tong = Math.round((b - a) / 864e5) + 1;
        return THG.map(function (m) {
            var s = new Date(nam, m - 1, 1), e = new Date(nam, m, 0);
            if (s < a) s = a; if (e > b) e = b; if (s < d0) s = d0; if (e > d1) e = d1;
            var n = Math.round((e - s) / 864e5) + 1; return n > 0 ? (+tien || 0) * n / tong : 0;
        });
    }
    function tinh(d) {
        var ch = d.CauHinh || {}, R = { NS01: [], NS02: [], VH: [], DT: [], CPDA: [] };
        THG.forEach(function (m) {
            var a = 0, b = 0, c = 0;
            (d.NS || []).forEach(function (r) { var v = T.dongThang(ch, r, m); if (r.Nhom === "NS01") a += v; else b += v; });
            (d.VH || []).forEach(function (v) { c += +((v.T || [])[m - 1] || 0); });
            R.NS01.push(a); R.NS02.push(b); R.VH.push(c);
        });
        R.DT = THG.map(function () { return 0; }); R.CPDA = R.DT.slice();
        (d.DuAn || []).forEach(function (x) {
            // giá trị dự án trải hết thời gian gốc; phần rơi vào năm kế hoạch theo [Tu, Den] đã cắt trong năm
            var tu = x.TuGoc || x.Tu, den = x.DenGoc || x.Den, dt = chiaThang(d.Nam, tu, den, x.DT), cp = chiaThang(d.Nam, tu, den, x.CP);
            THG.forEach(function (m, i) { R.DT[i] += dt[i]; R.CPDA[i] += cp[i]; });
        });
        R.NS = R.NS01.map(function (v, i) { return v + R.NS02[i]; });
        R.CP = R.NS.map(function (v, i) { return v + R.VH[i] + R.CPDA[i]; });
        R.LN = R.DT.map(function (v, i) { return v - R.CP[i]; });
        var t = { ns01: sum(R.NS01), ns02: sum(R.NS02), vh: sum(R.VH), dt: sum(R.DT), cpda: sum(R.CPDA) };
        t.ns = t.ns01 + t.ns02; t.cp = t.ns + t.vh + t.cpda; t.ln = t.dt - t.cp;
        t.sl01 = (d.NS || []).filter(function (r) { return r.Nhom === "NS01"; }).length; t.sl02 = (d.NS || []).length - t.sl01;
        return { R: R, t: t };
    }
    function quy(l, q) { return sum(l.slice((q - 1) * 3, q * 3)); }

    function ve(host, opt) {
        if (!$("#tkhCss").length) $("<style id='tkhCss'>").text(K.css).appendTo("head");
        if (!$("#tkpCss").length) $("<style id='tkpCss'>").text(CSS2).appendTo("head");
        opt = opt || {};
        /* 13/12/2026 Kế hoạch tài chính Đợt B (DeXuat_KeHoachTaiChinh_7Hinh_13-12.md hình 4–6): vẫn MỘT màn chọn phòng; bộ tab theo loại phòng
           (nhận theo tên phòng ban), phòng khác dùng mẫu chung. Dữ liệu, quyền, công thức không đổi — chỉ cách trình bày. */
        function boDau(t) { return String(t || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
        function mauPhong(ten) {
            var t = boDau(ten), n = function (k) { return "Danh mục dự án (" + k + ")"; };
            if (/cong nghe|ky thuat/.test(t)) return { ma: "CN", loai: true, tab: function (k) { return [["tq", "Tổng quan"], ["da", "Kế hoạch dự án & sản phẩm (" + k + ")"], ["ns", "Nhân sự & chi phí"], ["thang", "Ngân sách theo tháng"], ["kpi", "KPI & hiệu quả"]]; } };
            if (/trien khai/.test(t)) return { ma: "TK", kpiThang: true, tab: function (k) { return [["tq", "Tổng quan"], ["da", "Kế hoạch dự án (" + k + ")"], ["ns", "Nhân sự & chi phí"], ["kpi", "KPI & hiệu quả"]]; } };
            if (/du an/.test(t)) return { ma: "DA", tab: function (k) { return [["tq", "Tổng quan"], ["da", n(k)], ["ns", "Nhân sự & chi phí"], ["thang", "Ngân sách theo tháng"], ["td", "Theo dõi thực hiện"]]; } };
            return { ma: "", tab: function (k) { return [["tq", "Tổng quan"], ["da", n(k)], ["ns", "Nhân sự & chi phí"], ["thang", "Ngân sách theo tháng"], ["kpi", "KPI & hiệu quả"]]; } };
        }
        var $h = $(host).addClass("tkh"), st = { nam: +opt.nam || 0, phong: opt.phong || null, tab: "tq", d: null, sua: false, doi: false };
        function el(k) { return $h.find("[data-k='" + k + "']"); }

        function nap(lenh) {
            $h.html("<div class='tkh-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải kế hoạch phòng ban…</div>");
            goi("tckp-doc", { Nam: st.nam || null, Id: st.phong, Lenh: lenh || "DOC" }).done(function (d) {
                st.d = d; st.nam = d.Nam; st.phong = d.PhongBanId; st.doi = !d.DaLap;
                st.sua = !!d.CoSua && (d.TrangThai === "" || d.TrangThai === "NHAP");
                try { history.replaceState(null, "", location.pathname + "?nam=" + d.Nam + "&phong=" + d.PhongBanId); } catch (e) { }
                veTat();
            }).fail(function (m) { $h.html("<div class='tkh-trong'><i class='fas fa-lock' aria-hidden='true'></i> " + E(m) + "</div>"); });
        }
        function dsTab() { var m = mauPhong(st.d.TenPhong), l = m.tab((st.d.DuAn || []).length); if (!l.some(function (x) { return x[0] === st.tab; })) st.tab = "tq"; return l; }
        function veTat() {
            var d = st.d, k = tinh(d), t = k.t, s = TT[d.TrangThai] || TT[""];
            $h.html(
                "<div class='tkh-dau'><div><h2><i class='fas fa-sitemap mr-1' aria-hidden='true'></i>Kế hoạch " + E(d.TenPhong) + " năm " + d.Nam + "</h2><small>Kế hoạch nguồn lực, chi phí, dự án và chỉ tiêu hiệu quả của phòng theo Quy chế chi tiêu nội bộ. <a href='/ChiPhiDuAn/KeHoachTaiChinh?nam=" + d.Nam + "'>Kế hoạch chi phí toàn công ty ›</a></small></div>" +
                "<div class='tkh-nut'>" + (st.sua ? "<button type='button' class='btn btn-light border' data-k='lay' title='Chép lại danh mục dự án từ dự án có người chủ trì thuộc phòng'><i class='fas fa-database' aria-hidden='true'></i>Lấy dữ liệu dự án</button>" : "") +
                "<button type='button' class='btn btn-light border' data-k='xuat'><i class='far fa-file-excel' aria-hidden='true'></i>Xuất Excel</button><button type='button' class='btn btn-light border' data-k='in'><i class='fas fa-print' aria-hidden='true'></i>In kế hoạch</button>" +
                "<button type='button' class='btn btn-light border' data-k='ls'><i class='fas fa-history' aria-hidden='true'></i>Lịch sử</button></div></div>" +
                "<div class='tkh-tab' role='tablist'>" + dsTab().map(function (x) {
                    return "<button type='button' role='tab' data-tab='" + x[0] + "' class='" + (st.tab === x[0] ? "on" : "") + "' aria-selected='" + (st.tab === x[0]) + "'>" + x[1] + "</button>"; }).join("") + "</div>" +
                "<div class='tkh-loc'><label>Năm: <select data-k='nam'>" + [d.Nam - 1, d.Nam, d.Nam + 1].map(function (n) { return "<option" + (n === d.Nam ? " selected" : "") + ">" + n + "</option>"; }).join("") + "</select></label>" +
                "<label>Phòng ban: <select data-k='phong'>" + (d.Phong || []).map(function (p) { return "<option value='" + p.Id + "'" + (p.Id === d.PhongBanId ? " selected" : "") + ">" + E(p.Ten) + " (" + p.SoNS + " NS · " + p.SoDA + " DA" + (p.TrangThai ? " · " + (TT[p.TrangThai] || [""])[0] : "") + ")</option>"; }).join("") + "</select></label>" +
                "<label>Trạng thái: <span class='tkh-tt " + s[1] + "'>" + s[0] + "</span></label>" + (st.doi ? "<span class='tkh-tt trinh'>Có thay đổi chưa lưu</span>" : "") + "</div>" +
                (!d.DaLap ? "<div class='tkh-canh'><i class='fas fa-info-circle' aria-hidden='true'></i> Phòng chưa lập kế hoạch năm " + d.Nam + " — danh mục dự án lấy từ dự án có người chủ trì thuộc phòng. Kiểm tra, thêm dự án dự kiến rồi bấm «Lưu nháp».</div>" : "") +
                (d.TrangThaiNam ? "" : "<div class='tkh-canh'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Kế hoạch chi phí năm " + d.Nam + " toàn công ty chưa lập — nhân sự của phòng đang tính theo dữ liệu lương hiện tại. <a href='/ChiPhiDuAn/KeHoachTaiChinh?nam=" + d.Nam + "'>Lập kế hoạch năm</a></div>") +
                kpi(t) + "<div data-k='than'></div>" +
                "<div class='tkh-the tkh-chan'><div class='ghi'><b><i class='fas fa-info-circle' aria-hidden='true'></i> Ghi chú</b><br>Doanh thu, chi phí dự án là kế hoạch, có thể điều chỉnh theo kết quả đấu thầu và hợp đồng ký kết. Chi phí nhân sự gồm lương, phụ cấp của nhân sự NS01, NS02 trong Kế hoạch chi phí năm. NS03, NS04 thuê theo từng dự án (biến phí)." +
                (d.NguoiDuyet ? "<br>Duyệt: " + E(d.NguoiDuyet) + " · " + E(d.NgayDuyet) : d.NguoiSua ? "<br>Sửa lần cuối: " + E(d.NguoiSua) + " · " + E(d.NgaySua) : "") + "</div>" +
                (st.sua ? "<button type='button' class='btn btn-light border' data-k='luu'><i class='far fa-save' aria-hidden='true'></i>Lưu nháp</button>" : "") +
                (d.CoSua && d.TrangThai === "NHAP" ? "<button type='button' class='btn btn-primary' data-k='trinh'><i class='fas fa-check' aria-hidden='true'></i>Trình duyệt kế hoạch</button>" : "") +
                (d.LaCeo && d.TrangThai === "TRINH" ? "<button type='button' class='btn btn-light border' data-k='tralai'><i class='fas fa-undo' aria-hidden='true'></i>Trả lại</button><button type='button' class='btn btn-primary' data-k='duyet'><i class='fas fa-check-double' aria-hidden='true'></i>Duyệt kế hoạch</button>" : "") +
                (d.LaCeo && d.TrangThai === "DUYET" ? "<button type='button' class='btn btn-light border' data-k='mokhoa'><i class='fas fa-lock-open' aria-hidden='true'></i>Mở khoá để điều chỉnh</button>" : "") + "</div>");
            veThan();
        }
        function kpi(t) {
            var o = function (ic, nhan, gt, phu, lop) { return "<div class='tkh-the " + (lop || "") + "'><i class='" + ic + "' aria-hidden='true'></i><span><small>" + nhan + "</small><b>" + gt + "</b><small>" + phu + "</small></span></div>"; };
            var cb = (st.d.DuAn || []).filter(function (x) { return x.TrangThai === "CB"; }).length;
            return "<div class='tkh-kpi' style='grid-template-columns:repeat(7,minmax(0,1fr))'>" + o("fas fa-users", "Nhân sự phụ trách", (t.sl01 + t.sl02) + " người", "NS01: " + t.sl01 + " · NS02: " + t.sl02) +
                o("fas fa-coins", "Chi phí nhân sự", tr(t.ns) + " tr", tr(t.ns / 12) + " tr/tháng") + o("far fa-building", "Chi phí vận hành", tr(t.vh) + " tr", tr(t.vh / 12) + " tr/tháng") +
                o("fas fa-briefcase", "Số dự án kế hoạch", (st.d.DuAn || []).length + " dự án", "Chuẩn bị: " + cb) + o("fas fa-file-invoice-dollar", "Doanh thu mục tiêu", tr(t.dt) + " tr", "phần trong năm " + st.d.Nam) +
                o("fas fa-layer-group", "Tổng chi phí", tr(t.cp) + " tr", "dự án " + tr(t.cpda) + " tr") + o("fas fa-bullseye", "Lợi nhuận dự kiến", tr(t.ln) + " tr", t.dt ? pt(t.ln / t.dt) + " doanh thu" : "chưa có doanh thu", "nhan") + "</div>";
        }
        function veThan() {
            var k = tinh(st.d), $t = el("than");
            $t.html(st.tab === "tq" ? veTq(k) : st.tab === "da" ? veDa(k) : st.tab === "ns" ? veNs(k) : st.tab === "thang" ? veThang(k) : st.tab === "td" ? veTd() : veKpi(k));
        }
        function truoc() {
            var d = st.d, kt = d.KeHoachTruoc, tc = d.ThucTeTruoc || {};
            if (kt && kt.DuAn) {
                var x = tinh({ Nam: d.Nam - 1, CauHinh: d.CauHinhTruoc || d.CauHinh, NS: d.NSTruoc || [], VH: kt.VH || [], DuAn: kt.DuAn });
                return { nhan: "Kế hoạch " + (d.Nam - 1), soDA: kt.DuAn.length, dt: x.t.dt, ns: x.t.ns, vh: x.t.vh, cp: x.t.cp };
            }
            return { nhan: "Năm " + (d.Nam - 1) + " (thực tế)", soDA: tc.SoDA || 0, dt: tc.DT || 0, ns: tc.NS || 0, vh: null, cp: tc.CPDA != null || tc.NS != null ? (+tc.CPDA || 0) + (+tc.NS || 0) : null };
        }
        function tang(moi, cu) { if (cu == null || !cu) return "<td class='mo'>—</td>"; var r = (moi - cu) / cu; return "<td class='" + (r > 0.0005 ? "tot" : r < -0.0005 ? "xau" : "") + "'>" + (r > 0 ? "+" : "") + pt(r) + "</td>"; }
        function cotQuy(R) {
            var W = 420, H = 210, l = 40, b = 24, tp = 12, dt = [1, 2, 3, 4].map(function (q) { return quy(R.DT, q); }), cp = [1, 2, 3, 4].map(function (q) { return quy(R.CP, q); }), ln = dt.map(function (v, i) { return v - cp[i]; });
            var max = Math.max.apply(null, dt.concat(cp, [1])) * 1.15, min = Math.min.apply(null, ln.concat([0])), rg = max - min, y = function (v) { return H - b - (H - b - tp) * (v - min) / rg; }, bw = (W - l) / 4, s = "";
            for (var g = 0; g <= 4; g++) { var v = min + rg * g / 4; s += "<line x1='" + l + "' x2='" + W + "' y1='" + y(v) + "' y2='" + y(v) + "' stroke='var(--border-color,#dfe3ea)'/><text x='" + (l - 4) + "' y='" + (y(v) + 4) + "' font-size='10' text-anchor='end' fill='currentColor'>" + Math.round(v / 1e6) + "</text>"; }
            var dd = [];
            [0, 1, 2, 3].forEach(function (i) {
                var x = l + i * bw + bw * 0.15, ww = bw * 0.32;
                s += "<rect x='" + x + "' y='" + y(dt[i]) + "' width='" + ww + "' height='" + Math.max(0, y(0) - y(dt[i])) + "' fill='" + MAU[0] + "'><title>Doanh thu: " + tr(dt[i]) + " tr</title></rect>";
                s += "<rect x='" + (x + ww + 4) + "' y='" + y(cp[i]) + "' width='" + ww + "' height='" + Math.max(0, y(0) - y(cp[i])) + "' fill='" + MAU[2] + "'><title>Chi phí: " + tr(cp[i]) + " tr</title></rect>";
                dd.push((x + ww + 2) + "," + y(ln[i]));
                s += "<text x='" + (x + ww + 2) + "' y='" + (H - 6) + "' font-size='11' text-anchor='middle' fill='currentColor'>Quý " + ["I", "II", "III", "IV"][i] + "</text>";
            });
            s += "<polyline points='" + dd.join(" ") + "' fill='none' stroke='var(--color-warning,#f59e0b)' stroke-width='2'/>" + dd.map(function (p, i) { var q = p.split(","); return "<circle cx='" + q[0] + "' cy='" + q[1] + "' r='3' fill='var(--color-warning,#f59e0b)'><title>Lợi nhuận: " + tr(ln[i]) + " tr</title></circle>"; }).join("");
            return "<svg viewBox='0 0 " + W + " " + H + "' width='100%' role='img' aria-label='Doanh thu và chi phí theo quý'>" + s + "</svg><div class='tkh-chu'><span><i style='background:" + MAU[0] + "'></i>Doanh thu</span><span><i style='background:" + MAU[2] + "'></i>Chi phí</span><span><i style='background:var(--color-warning,#f59e0b)'></i>Lợi nhuận</span></div>";
        }
        function gantt(x) {
            var n = st.d.Nam, a = new Date(x.Tu), b = new Date(x.Den), d0 = new Date(n, 0, 1), sp = 365 * 864e5;
            if (isNaN(a) || isNaN(b)) return "<div class='tkp-gantt'></div>";
            var l = Math.max(0, (a - d0) / sp), r = Math.min(1, (b - d0 + 864e5) / sp);
            return "<div class='tkp-gantt' title='" + ngayVN(x.Tu) + " – " + ngayVN(x.Den) + "'><i class='" + (x.TrangThai === "CB" ? "cb" : "") + "' style='left:" + (l * 100).toFixed(1) + "%;width:" + Math.max(1, (r - l) * 100).toFixed(1) + "%'></i></div>";
        }
        function veTq(k) {
            var t = k.t, nt = truoc(), l = st.d.DuAn || [];
            var phan = [{ t: "Chi phí dự án (biến phí)", v: t.cpda }, { t: "Chi phí nhân sự", v: t.ns }, { t: "Chi phí vận hành", v: t.vh }];
            var dong = function (ten, cu, moi, lop) { return "<tr class='" + (lop || "") + "'><td class='t'>" + ten + "</td><td>" + (cu == null ? "—" : tr(cu)) + "</td><td>" + tr(moi) + "</td>" + tang(moi, cu) + "</tr>"; };
            return "<div class='tkh-luoi'><div class='tkh-the'><h3><i class='fas fa-chart-pie' aria-hidden='true'></i>Cơ cấu ngân sách " + E(st.d.TenPhong) + "</h3><div style='display:flex;gap:12px;align-items:center;flex-wrap:wrap'>" +
                K.donut(phan, [tr(t.cp), "triệu đồng"]) + "<div style='flex:1;min-width:170px;font-size:13px'>" + phan.map(function (p, i) { return "<div style='display:flex;gap:6px;align-items:center;margin:3px 0'><i style='width:10px;height:10px;border-radius:2px;background:" + MAU[i] + "'></i>" + p.t + ": <b>" + tr(p.v) + "</b> tr (" + pt(p.v / (t.cp || 1)) + ")</div>"; }).join("") + "</div></div></div>" +
                "<div class='tkh-the'><h3><i class='fas fa-chart-bar' aria-hidden='true'></i>Doanh thu & chi phí theo quý <small class='mo'>(triệu đồng)</small></h3>" + cotQuy(k.R) + "</div>" +
                "<div class='tkh-the'><h3><i class='fas fa-balance-scale' aria-hidden='true'></i>So sánh với " + E(nt.nhan) + " <small class='mo'>(triệu)</small></h3><table class='tkh-bang'><thead><tr><th>Chỉ tiêu</th><th>" + (st.d.Nam - 1) + "</th><th>KH " + st.d.Nam + "</th><th>Tăng/giảm</th></tr></thead><tbody>" +
                "<tr><td class='t'>Số dự án</td><td>" + nt.soDA + "</td><td>" + l.length + "</td>" + tang(l.length, nt.soDA) + "</tr>" + dong("Doanh thu (giá trị dự án)", nt.dt, t.dt) + dong("Chi phí nhân sự", nt.ns, t.ns) + dong("Chi phí vận hành", nt.vh, t.vh) + dong("Tổng ngân sách chi", nt.cp, t.cp, "tong") + "</tbody></table>" +
                (nt.vh == null ? "<p class='mo' style='margin:6px 0 0'>Năm trước chưa lập kế hoạch phòng — số thực tế: dự án có người chủ trì thuộc phòng (giá trị HĐ, kế hoạch chi phí) và lương thực chi của người trong phòng.</p>" : "") + "</div></div>" +
                "<div class='tkh-luoi2'><div class='tkh-the'><h3><i class='fas fa-list' aria-hidden='true'></i>Danh mục dự án kế hoạch năm " + st.d.Nam + " (" + l.length + ")</h3>" + bangDa(l, false) + "</div>" +
                "<div class='tkh-the'><h3><i class='fas fa-stream' aria-hidden='true'></i>Tiến độ triển khai kế hoạch dự án</h3>" + (l.length ? "<table class='tkh-bang'><tbody>" + l.map(function (x) { return "<tr><td class='t' style='min-width:90px'>" + E(x.Ma || x.Ten) + "</td><td style='width:100%'>" + gantt(x) + "</td></tr>"; }).join("") + "</tbody></table>" +
                "<div class='tkh-chu'><span><i style='background:var(--primary-color,#2f6fed)'></i>Kế hoạch triển khai</span><span><i style='background:var(--color-success,#16a34a)'></i>Chuẩn bị</span></div>" : "<div class='tkh-trong'>Chưa có dự án.</div>") + "</div></div>";
        }
        function bangDa(l, sua) {
            var o = function (f, v, kieu) { return sua ? "<input type='" + (kieu || "text") + "'" + (kieu ? "" : " inputmode='numeric'") + " data-f='" + f + "' value='" + (kieu ? E(v || "") : n0(v)) + "'>" : kieu ? ngayVN(v) : tr(v); };
            if (!l.length) return "<div class='tkh-trong'>Chưa có dự án trong kế hoạch" + (sua ? " — bấm «Thêm dự án dự kiến» hoặc «Lấy dữ liệu dự án»." : ".") + "</div>";
            return "<div class='tkh-cuon' style='max-height:480px'><table class='tkh-bang'><thead><tr><th>STT</th><th>Mã dự án</th><th>Tên dự án</th><th>Khách hàng</th>" + (mauPhong(st.d.TenPhong).loai ? "<th>Loại</th>" : "") + "<th>Từ</th><th>Đến</th><th>Doanh thu " + (sua ? "(đ)" : "(tr)") + "</th><th>Chi phí " + (sua ? "(đ)" : "(tr)") + "</th><th>LN (tr)</th><th>Trạng thái</th>" + (sua ? "<th></th>" : "") + "</tr></thead><tbody>" +
                l.map(function (x, i) {
                    var s = TTDA[x.TrangThai] || TTDA.KH;
                    return "<tr data-da='" + i + "'><td class='c'>" + (i + 1) + "</td><td class='t'>" + (sua && !x.DuAnId ? "<input type='text' class='ten' style='min-width:100px' data-f='Ma' value='" + E(x.Ma) + "'>" : E(x.Ma || "") + (x.DuAnId ? "" : " <span class='mo'>(dự kiến)</span>")) + "</td>" +
                        "<td class='t'>" + (sua ? "<input type='text' class='ten' data-f='Ten' value='" + E(x.Ten) + "'>" : E(x.Ten)) + "</td><td class='t'>" + (sua ? "<input type='text' class='ten' style='min-width:120px' data-f='KhachHang' value='" + E(x.KhachHang) + "'>" : E(x.KhachHang || "")) + "</td>" +
                        (mauPhong(st.d.TenPhong).loai ? "<td class='t'>" + (sua ? "<input type='text' class='ten' style='min-width:110px' data-f='Loai' value='" + E(x.Loai) + "'>" : E(x.Loai || "")) + "</td>" : "") +
                        "<td>" + o("Tu", x.Tu, "date") + "</td><td>" + o("Den", x.Den, "date") + "</td><td>" + o("DT", x.DT) + "</td><td>" + o("CP", x.CP) + "</td><td class='" + ((+x.DT || 0) - (+x.CP || 0) < 0 ? "xau" : "") + "'>" + tr((+x.DT || 0) - (+x.CP || 0)) + "</td>" +
                        "<td class='c'>" + (sua ? "<select data-f='TrangThai'><option value='KH'" + (x.TrangThai !== "CB" ? " selected" : "") + ">Kế hoạch</option><option value='CB'" + (x.TrangThai === "CB" ? " selected" : "") + ">Chuẩn bị</option></select>" : "<span class='tkp-tt " + s[1] + "'>" + s[0] + "</span>") + "</td>" +
                        (sua ? "<td class='c'><button type='button' class='btn btn-link p-0' data-k='xoada' aria-label='Bỏ dự án khỏi kế hoạch'><i class='far fa-trash-alt'></i></button></td>" : "") + "</tr>";
                }).join("") + "<tr class='tong'><td></td><td class='t' colspan='" + (mauPhong(st.d.TenPhong).loai ? 6 : 5) + "'>Tổng cộng (" + l.length + " dự án)</td><td>" + tr(sum(l.map(function (x) { return x.DT; }))) + "</td><td>" + tr(sum(l.map(function (x) { return x.CP; }))) + "</td><td>" + tr(sum(l.map(function (x) { return (+x.DT || 0) - (+x.CP || 0); }))) + "</td><td></td>" + (sua ? "<td></td>" : "") + "</tr></tbody></table></div>";
        }
        function veDa() {
            return "<div class='tkh-the'><h3><i class='fas fa-briefcase' aria-hidden='true'></i>Danh mục dự án (kế hoạch) — cột doanh thu / chi phí là cả dự án; kế hoạch năm chỉ tính phần thời gian rơi vào năm " + st.d.Nam + "</h3>" + bangDa(st.d.DuAn || [], st.sua) +
                (st.sua ? "<div class='tkh-nut' style='margin-top:10px'><button type='button' class='btn btn-light border' data-k='themda'><i class='fas fa-plus' aria-hidden='true'></i>Thêm dự án dự kiến</button></div>" : "") +
                "<p class='mo' style='margin:8px 0 0'>Dự án có sẵn: doanh thu = giá trị hợp đồng, chi phí = Kế hoạch chi phí dự án (phiên bản mới nhất) lúc lấy dữ liệu; thời gian cắt trong năm kế hoạch.</p></div>";
        }
        function veNs(k) {
            var d = st.d, ch = d.CauHinh || {}, l = d.NS || [], sn = ch.SoNgay || 22;
            return "<div class='tkh-the'><h3><i class='fas fa-users' aria-hidden='true'></i>Nhân sự " + E(d.TenPhong) + " (" + l.length + ") <a class='btn btn-link btn-sm' href='/ChiPhiDuAn/KeHoachTaiChinh?nam=" + d.Nam + "' style='margin-left:auto'>Sửa ở Kế hoạch chi phí năm ›</a></h3>" +
                (l.length ? "<div class='tkh-cuon' style='max-height:520px'><table class='tkh-bang'><thead><tr><th>STT</th><th>Họ và tên</th><th>Nhóm</th><th>Thâm niên T01</th><th>Lương / tiền công</th><th>Ăn trưa/tháng</th><th>Xăng xe</th><th>BH công ty</th><th>Mức chi/tháng (tr)</th><th>Cả năm (tr)</th><th>Ghi chú</th></tr></thead><tbody>" +
                    l.map(function (r, i) { var a = THG.map(function (m) { return T.dongThang(ch, r, m); }), tg = T.thangTang(ch, r);
                        return "<tr><td class='c'>" + (i + 1) + "</td><td class='t'><b>" + E(r.HoTen) + "</b>" + (r.Ma ? "<br><span class='mo'>" + E(r.Ma) + "</span>" : "") + "</td><td class='c'>" + r.Nhom + "</td><td class='c'>" + Math.floor((+r.ThamNien0 || 0) / 12) + " năm " + ((+r.ThamNien0 || 0) % 12) + " tháng</td>" +
                            "<td class='" + (+r.Luong > 0 ? "" : "xau") + "'>" + n0(r.Luong) + "</td><td>" + n0(T.comThang(ch, r, 1) * sn) + "</td><td>" + n0(r.XangXe) + "</td><td>" + n0(r.BH) + "</td><td>" + tr(a[0], 3) + "</td><td><b>" + tr(sum(a), 3) + "</b></td><td class='t mo'>" + (tg ? "Tăng ăn trưa T" + tg.Thang : (r.TuThang > 1 || r.DenThang < 12 ? "T" + r.TuThang + "–T" + r.DenThang : "")) + "</td></tr>"; }).join("") +
                    "<tr class='tong'><td></td><td class='t' colspan='7'>Tổng cộng — NS01 " + k.t.sl01 + " · NS02 " + k.t.sl02 + "</td><td>" + tr(k.R.NS[0], 3) + "</td><td>" + tr(k.t.ns, 3) + "</td><td></td></tr></tbody></table></div>"
                    : "<div class='tkh-trong'>Phòng chưa có nhân sự NS01/NS02 trong Kế hoạch chi phí năm " + d.Nam + ".</div>") + "</div>";
        }
        function veThang(k) {
            var R = k.R, l = st.d.VH || [];
            var dong = function (ten, a, lop) { return "<tr class='" + (lop || "") + "'><td class='t'>" + ten + "</td>" + a.map(function (v) { return "<td>" + tr(v) + "</td>"; }).join("") + "<td><b>" + tr(sum(a)) + "</b></td></tr>"; };
            return "<div class='tkh-the'><h3><i class='fas fa-calendar-alt' aria-hidden='true'></i>Ngân sách theo tháng <small class='mo'>(triệu đồng)</small></h3><div class='tkh-cuon'><table class='tkh-bang'><thead><tr><th>Khoản mục</th>" + THG.map(function (m) { return "<th>T" + (m < 10 ? "0" : "") + m + "</th>"; }).join("") + "<th>Cả năm</th></tr></thead><tbody>" +
                dong("Doanh thu dự án", R.DT, "nhom") + dong("Chi phí dự án (biến phí)", R.CPDA) + dong("Chi phí nhân sự", R.NS) + dong("Chi phí vận hành", R.VH) + dong("Tổng chi phí", R.CP, "nhom") + dong("Lợi nhuận dự kiến", R.LN, "tong") + "</tbody></table></div></div>" +
                "<div class='tkh-the' style='margin-top:10px'><h3><i class='far fa-building' aria-hidden='true'></i>Chi phí vận hành của phòng <small class='mo'>(đồng / tháng)</small></h3><div class='tkh-cuon'><table class='tkh-bang'><thead><tr><th>Khoản chi</th>" + THG.map(function (m) { return "<th>T" + m + "</th>"; }).join("") + "<th>Cả năm</th>" + (st.sua ? "<th>Điền đều</th><th></th>" : "") + "</tr></thead><tbody>" +
                (l.length ? l.map(function (v, i) { var T2 = v.T || []; return "<tr data-v='" + i + "'><td class='t'>" + (st.sua ? "<input type='text' class='ten' data-vf='Ten' value='" + E(v.Ten) + "'>" : E(v.Ten)) + "</td>" + THG.map(function (m) { return "<td>" + (st.sua ? "<input type='text' inputmode='numeric' data-vm='" + (m - 1) + "' value='" + n0(T2[m - 1]) + "'>" : n0(T2[m - 1])) + "</td>"; }).join("") + "<td><b>" + n0(sum(T2)) + "</b></td>" +
                    (st.sua ? "<td><input type='text' inputmode='numeric' data-vdeu placeholder='Điền 12 tháng'></td><td class='c'><button type='button' class='btn btn-link p-0' data-k='xoavh' aria-label='Bỏ khoản'><i class='far fa-trash-alt'></i></button></td>" : "") + "</tr>"; }).join("")
                    : "<tr><td colspan='16' class='c mo' style='padding:16px'>Chưa có khoản chi vận hành riêng của phòng (hạ tầng, phần mềm, công tác…).</td></tr>") + "</tbody></table></div>" +
                (st.sua ? "<div class='tkh-nut' style='margin-top:10px'><button type='button' class='btn btn-light border' data-k='themvh'><i class='fas fa-plus' aria-hidden='true'></i>Thêm khoản chi</button></div>" : "") + "</div>";
        }
        function bangThangGon(k) {   // Phòng Triển khai (hình 6): chi phí / doanh thu theo tháng ngay trong tab KPI
            var R = k.R, dong = function (ten, a, lop) { return "<tr class='" + (lop || "") + "'><td class='t'>" + ten + "</td>" + a.map(function (v) { return "<td>" + tr(v) + "</td>"; }).join("") + "<td><b>" + tr(sum(a)) + "</b></td></tr>"; };
            return "<div class='tkh-the' style='margin-bottom:10px'><h3><i class='fas fa-calendar-alt' aria-hidden='true'></i>Doanh thu & chi phí theo tháng <small class='mo'>(triệu đồng)</small></h3><div class='tkh-cuon'><table class='tkh-bang'><thead><tr><th>Khoản mục</th>" +
                THG.map(function (m) { return "<th>T" + (m < 10 ? "0" : "") + m + "</th>"; }).join("") + "<th>Cả năm</th></tr></thead><tbody>" +
                dong("Doanh thu dự án", R.DT, "nhom") + dong("Tổng chi phí", R.CP) + dong("Lợi nhuận dự kiến", R.LN, "tong") + "</tbody></table></div></div>";
        }
        /* Phòng Dự án (hình 4) — «Theo dõi thực hiện»: dự án trong kế hoạch phòng ↔ chi phí thực tế (khcp-ds, nguồn chung fn_DUAN_ChiPhiThucTe như Chi phí dự án);
           chỉ tiêu trọng tâm giữ ở dưới (cùng dữ liệu tab KPI). Chỉ đọc. */
        var TD = { d: null, dang: false };
        function veTd() {
            if (!TD.d && !TD.dang) {
                TD.dang = true;
                goi("khcp-ds", {}).done(function (r) { TD.d = r || { DuAn: [] }; }).fail(function (m) { TD.d = { loi: m }; })
                    .always(function () { TD.dang = false; if (st.tab === "td") el("than").html(veTd()); });
            }
            var l = st.d.DuAn || [];
            var bang = !TD.d ? "<div class='tkh-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tổng hợp chi phí thực tế…</div>" : TD.d.loi ? "<div class='tkh-canh'>" + E(TD.d.loi) + "</div>" : (function () {
                var m = {}; (TD.d.DuAn || []).forEach(function (x) { m[String(x.DuAnId).toLowerCase()] = x; });
                if (!l.length) return "<div class='tkh-trong'>Chưa có dự án trong kế hoạch phòng.</div>";
                var tg = { kh: 0, tt: 0 };
                return "<div class='tkh-cuon' style='max-height:520px'><table class='tkh-bang'><thead><tr><th>STT</th><th>Mã dự án</th><th style='min-width:200px'>Tên dự án</th><th>Chi phí kế hoạch phòng (tr)</th><th>Đã chi (tr)</th><th>Thực tế + dự kiến (tr)</th><th>Mức dùng</th><th>Tình trạng</th></tr></thead><tbody>" +
                    l.map(function (x, i) {
                        var y = x.DuAnId ? m[String(x.DuAnId).toLowerCase()] : null, tt = y ? +y.TongThucTe || 0 : 0, r = (+x.CP || 0) ? tt / x.CP : null; tg.kh += +x.CP || 0; tg.tt += tt;
                        return "<tr><td class='c'>" + (i + 1) + "</td><td class='t'>" + E(x.Ma || "") + "</td><td class='t'>" + (x.DuAnId ? "<a href='/ChiPhiDuAn/IndexNew?duAnId=" + E(x.DuAnId) + "'>" + E(x.Ten) + "</a>" : E(x.Ten) + " <span class='mo'>(dự kiến)</span>") + "</td><td>" + tr(x.CP) + "</td><td>" + (y ? tr(y.DaChi) : "—") + "</td><td>" + (y ? tr(tt) : "—") + "</td>" +
                            "<td class='" + (r != null && r > 1 ? "xau" : r != null && r >= 0.8 ? "trinh" : "") + "'>" + (r == null ? "—" : pt(r)) + "</td><td class='c'>" + (!x.DuAnId ? "<span class='mo'>Chưa thành dự án</span>" : r == null ? "<span class='mo'>—</span>" : r > 1 ? "Vượt kế hoạch" : r >= 0.8 ? "Gần hết" : "Trong kế hoạch") + "</td></tr>";
                    }).join("") + "<tr class='tong'><td></td><td class='t' colspan='2'>Tổng cộng</td><td>" + tr(tg.kh) + "</td><td></td><td>" + tr(tg.tt) + "</td><td>" + (tg.kh ? pt(tg.tt / tg.kh) : "—") + "</td><td></td></tr></tbody></table></div>" +
                    "<p class='mo' style='margin:6px 0 0'>Thực tế = cả thời gian dự án (cùng số màn Chi phí dự án); kế hoạch = cột chi phí trong danh mục dự án của phòng.</p>";
            })();
            return "<div class='tkh-the' style='margin-bottom:10px'><h3><i class='fas fa-tasks' aria-hidden='true'></i>Theo dõi thực hiện kế hoạch dự án</h3>" + bang + "</div>" + veKpi();
        }
        function veKpi(k) {
            var l = st.d.KPI || [], t = tinh(st.d).t;
            return (mauPhong(st.d.TenPhong).kpiThang && k ? bangThangGon(k) : "") + "<div class='tkh-luoi2'><div class='tkh-the'><h3><i class='fas fa-bullseye' aria-hidden='true'></i>Chỉ tiêu trọng tâm năm " + st.d.Nam + "</h3><table class='tkh-bang tkp-kpi'><thead><tr><th>Chỉ tiêu</th><th>Mục tiêu</th>" + (st.sua ? "<th></th>" : "") + "</tr></thead><tbody>" +
                l.map(function (x, i) { return "<tr data-kpi='" + i + "'><td class='t'>" + (st.sua ? "<input type='text' class='ten' data-kf='Ten' value='" + E(x.Ten) + "'>" : E(x.Ten)) + "</td><td>" + (st.sua ? "<input type='text' data-kf='MucTieu' value='" + E(x.MucTieu) + "'>" : "<b>" + E(x.MucTieu) + "</b>") + "</td>" + (st.sua ? "<td class='c'><button type='button' class='btn btn-link p-0' data-k='xoakpi' aria-label='Bỏ chỉ tiêu'><i class='far fa-trash-alt'></i></button></td>" : "") + "</tr>"; }).join("") +
                "</tbody></table>" + (st.sua ? "<div class='tkh-nut' style='margin-top:10px'><button type='button' class='btn btn-light border' data-k='themkpi'><i class='fas fa-plus' aria-hidden='true'></i>Thêm chỉ tiêu</button></div>" : "") + "</div>" +
                "<div class='tkh-the'><h3><i class='fas fa-calculator' aria-hidden='true'></i>Chỉ số từ kế hoạch</h3><table class='tkh-bang'><tbody><tr><td class='t'>Tỷ lệ chi phí / doanh thu</td><td><b>" + (t.dt ? pt(t.cp / t.dt) : "—") + "</b></td></tr><tr><td class='t'>Biên lợi nhuận dự kiến</td><td><b>" + (t.dt ? pt(t.ln / t.dt) : "—") + "</b></td></tr>" +
                "<tr><td class='t'>Doanh thu / nhân sự / năm</td><td><b>" + ((t.sl01 + t.sl02) ? tr(t.dt / (t.sl01 + t.sl02)) + " tr" : "—") + "</b></td></tr><tr><td class='t'>Chi phí nhân sự / tổng chi phí</td><td><b>" + (t.cp ? pt(t.ns / t.cp) : "—") + "</b></td></tr></tbody></table>" +
                "<p class='mo' style='margin:8px 0 0'>Theo dõi thực hiện: tiến độ dự án ở Quản lý dự án, giờ công / KPI ở Điểm đánh giá & KPI.</p></div></div>";
        }

        function hop(tieuDe, nd, chan) {
            $(".tkh-nen").remove();
            var $n = $("<div class='tkh-nen'><div class='tkh-hop' role='dialog' aria-modal='true'><header><h3>" + E(tieuDe) + "</h3><button type='button' class='close' data-dong aria-label='Đóng'>&times;</button></header><div class='nd'>" + nd + "</div>" + (chan ? "<footer>" + chan + "</footer>" : "") + "</div></div>").appendTo("body");
            $n.on("click", function (e) { if (e.target === this || $(e.target).closest("[data-dong]").length) $n.remove(); });
            return $n;
        }
        $(document).off("keydown.tkp").on("keydown.tkp", function (e) { if (e.key === "Escape" && $(".tkh-nen").length) { e.stopImmediatePropagation(); $(".tkh-nen").last().remove(); } });
        function lyDo(tieu, cb) {
            var $n = hop(tieu, "<label style='display:block;font-weight:600'>Lý do <textarea data-lydo style='width:100%;min-height:80px;border:1px solid var(--border-color,#dfe3ea);border-radius:8px;padding:8px' maxlength='500'></textarea></label>", "<button type='button' class='btn btn-light border' data-dong>Huỷ</button><button type='button' class='btn btn-primary' data-ok>Đồng ý</button>");
            $n.find("[data-lydo]").trigger("focus");
            $n.on("click", "[data-ok]", function () { var v = $.trim($n.find("[data-lydo]").val()); if (!v) { bao(false, "Nhập lý do."); return; } $n.remove(); cb(v); });
        }
        function ghi(lenh, du, ok) {
            var $b = $h.find(".tkh-chan .btn, .tkh-nut .btn").prop("disabled", true);
            return goi("tckp-ghi", { Nam: st.d.Nam, Id: st.d.PhongBanId, Lenh: lenh, DanhSach: du ? JSON.stringify(du) : null }).done(function (d) {
                st.d = d; st.doi = false; st.sua = !!d.CoSua && d.TrangThai === "NHAP"; veTat(); bao(true, ok);
            }).fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
        }
        function doi() { st.doi = true; $h.find(".tkh-kpi").first().replaceWith(kpi(tinh(st.d).t)); if (!$h.find(".tkh-loc .tkh-tt.trinh").length) $h.find(".tkh-loc").append("<span class='tkh-tt trinh'>Có thay đổi chưa lưu</span>"); veThan(); }
        function bo(cau) { return !st.doi || w.confirm(cau || "Có thay đổi chưa lưu — bỏ thay đổi?"); }

        $h.off(".tkp")
            .on("click.tkp", "[data-tab]", function () { st.tab = this.getAttribute("data-tab"); $h.find("[data-tab]").removeClass("on").attr("aria-selected", false); $(this).addClass("on").attr("aria-selected", true); veThan(); })
            .on("change.tkp", "[data-k='nam']", function () { if (!bo()) { this.value = st.d.Nam; return; } st.nam = +this.value; nap(); })
            .on("change.tkp", "[data-k='phong']", function () { if (!bo()) { this.value = st.d.PhongBanId; return; } st.phong = this.value; nap(); })
            .on("change.tkp", "tr[data-da] [data-f]", function () { var x = st.d.DuAn[+$(this).closest("tr").attr("data-da")], f = this.getAttribute("data-f"); x[f] = f === "DT" || f === "CP" ? Math.max(0, so(this.value)) : $.trim(this.value); if (f === "Tu" || f === "Den") { delete x.TuGoc; delete x.DenGoc; } doi(); })
            .on("click.tkp", "[data-k='xoada']", function () { var i = +$(this).closest("tr").attr("data-da"); if (w.confirm("Bỏ «" + st.d.DuAn[i].Ten + "» khỏi kế hoạch phòng?")) { st.d.DuAn.splice(i, 1); doi(); } })
            .on("click.tkp", "[data-k='themda']", function () { st.d.DuAn.push({ DuAnId: null, Ma: "", Ten: "Dự án dự kiến", KhachHang: "", Tu: st.d.Nam + "-01-01", Den: st.d.Nam + "-12-31", DT: 0, CP: 0, TrangThai: "CB" }); doi(); $h.find("tr[data-da] [data-f='Ten']").last().trigger("select"); })
            .on("change.tkp", "tr[data-v] [data-vf]", function () { st.d.VH[+$(this).closest("tr").attr("data-v")].Ten = $.trim(this.value); st.doi = true; })
            .on("change.tkp", "tr[data-v] [data-vm]", function () { var v = st.d.VH[+$(this).closest("tr").attr("data-v")]; v.T = v.T || THG.map(function () { return 0; }); v.T[+this.getAttribute("data-vm")] = Math.max(0, so(this.value)); doi(); })
            .on("change.tkp", "tr[data-v] [data-vdeu]", function () { var x = Math.max(0, so(this.value)); st.d.VH[+$(this).closest("tr").attr("data-v")].T = THG.map(function () { return x; }); doi(); })
            .on("click.tkp", "[data-k='xoavh']", function () { st.d.VH.splice(+$(this).closest("tr").attr("data-v"), 1); doi(); })
            .on("click.tkp", "[data-k='themvh']", function () { st.d.VH.push({ Ten: "Khoản chi mới", T: THG.map(function () { return 0; }) }); doi(); $h.find("tr[data-v] [data-vf]").last().trigger("select"); })
            .on("change.tkp", "tr[data-kpi] [data-kf]", function () { st.d.KPI[+$(this).closest("tr").attr("data-kpi")][this.getAttribute("data-kf")] = $.trim(this.value); st.doi = true; })
            .on("click.tkp", "[data-k='xoakpi']", function () { st.d.KPI.splice(+$(this).closest("tr").attr("data-kpi"), 1); doi(); })
            .on("click.tkp", "[data-k='themkpi']", function () { st.d.KPI.push({ Ten: "Chỉ tiêu mới", MucTieu: "" }); doi(); $h.find("tr[data-kpi] [data-kf='Ten']").last().trigger("select"); })
            .on("click.tkp", "[data-k='lay']", function () { if (!w.confirm("Chép lại danh mục dự án từ dữ liệu dự án hiện có của phòng?\nDanh mục đang sửa sẽ được thay (dự án dự kiến tự thêm sẽ mất). Chưa ghi cho tới khi «Lưu nháp».")) return; st.d.DuAn = JSON.parse(JSON.stringify(st.d.DuAnHienTai || [])); doi(); bao(true, "Đã lấy " + st.d.DuAn.length + " dự án — kiểm tra rồi bấm «Lưu nháp»."); })
            .on("click.tkp", "[data-k='luu']", function () { ghi("LUU", { DuAn: st.d.DuAn, VH: st.d.VH, KPI: st.d.KPI, GhiChu: st.d.GhiChu || null }, "Đã lưu nháp kế hoạch " + st.d.TenPhong + "."); })
            .on("click.tkp", "[data-k='trinh']", function () { if (st.doi) { bao(false, "Lưu nháp trước khi trình."); return; } if (w.confirm("Trình CEO duyệt kế hoạch " + st.d.TenPhong + " năm " + st.d.Nam + "?")) ghi("TRINH", null, "Đã trình duyệt."); })
            .on("click.tkp", "[data-k='duyet']", function () { if (w.confirm("Duyệt kế hoạch " + st.d.TenPhong + " năm " + st.d.Nam + "? Kế hoạch sẽ khoá sửa.")) ghi("DUYET", null, "Đã duyệt."); })
            .on("click.tkp", "[data-k='tralai']", function () { lyDo("Trả lại kế hoạch phòng", function (v) { ghi("TRALAI", { LyDo: v }, "Đã trả lại."); }); })
            .on("click.tkp", "[data-k='mokhoa']", function () { lyDo("Mở khoá kế hoạch để điều chỉnh", function (v) { ghi("MOKHOA", { LyDo: v }, "Đã mở khoá."); }); })
            .on("click.tkp", "[data-k='in']", function () { w.print(); })
            .on("click.tkp", "[data-k='xuat']", xuat)
            .on("click.tkp", "[data-k='ls']", lichSu);

        function lichSu() {
            var $n = hop("Lịch sử kế hoạch " + st.d.TenPhong + " năm " + st.d.Nam, "<div class='tkh-trong'>Đang tải…</div>"), TEN = { LUU: "Lưu nháp", PHUCHOI: "Phục hồi", TRINH: "Trình duyệt", DUYET: "Duyệt", TRALAI: "Trả lại", MOKHOA: "Mở khoá" };
            goi("tckp-doc", { Nam: st.d.Nam, Id: st.d.PhongBanId, Lenh: "LS" }).done(function (l) {
                l = l || [];
                $n.find(".nd").html(l.length ? "<table class='tkh-bang'><thead><tr><th>Lúc</th><th>Thao tác</th><th>Người</th><th>Lý do</th><th></th></tr></thead><tbody>" + l.map(function (x) {
                    return "<tr><td class='c'>" + E(x.Ngay) + "</td><td class='t'>" + (TEN[x.HanhDong] || x.HanhDong) + "</td><td class='t'>" + E(x.Nguoi) + "</td><td class='t'>" + E(x.LyDo || "") + "</td><td>" + (x.PhucHoi && st.sua ? "<button type='button' class='btn btn-light border btn-sm' data-ph='" + x.Id + "'>Phục hồi bản trước (" + x.SoDA + " dự án)</button>" : "") + "</td></tr>"; }).join("") + "</tbody></table>" : "<div class='tkh-trong'>Chưa có lịch sử.</div>");
            }).fail(function (m) { $n.find(".nd").html("<div class='tkh-trong'>" + E(m) + "</div>"); });
            $n.on("click", "[data-ph]", function () { if (!w.confirm("Phục hồi kế hoạch về bản trước lần lưu này?")) return; var id = this.getAttribute("data-ph"); $n.remove(); ghi("PHUCHOI", { LsId: id }, "Đã phục hồi."); });
        }
        function xuat() {
            if (!w.sbXuatSo) { bao(false, "Không xuất được Excel trên trang này."); return; }
            var d = st.d, k = tinh(d), C = function (t, kk, r) { return { Ten: t, Kieu: kk || "chu", Rong: r || (kk === "chu" ? 220 : 110) }; };
            var dong = function (ten, a, dam) { return { O: [ten].concat(a, [sum(a)]), Dam: dam }; };
            w.sbXuatSo([
                { Ten: "Ngân sách theo tháng", Cot: [C("Khoản mục", "chu", 240)].concat(THG.map(function (m) { return C("T" + m, "tien"); }), [C("Cả năm", "tien")]),
                  Dong: [dong("Doanh thu dự án", k.R.DT), dong("Chi phí dự án", k.R.CPDA), dong("Chi phí nhân sự", k.R.NS), dong("Chi phí vận hành", k.R.VH), dong("Tổng chi phí", k.R.CP, true), dong("Lợi nhuận dự kiến", k.R.LN, true)] },
                { Ten: "Dự án kế hoạch", Cot: [C("Mã", "chu", 130), C("Tên dự án", "chu", 300), C("Khách hàng", "chu", 200), C("Từ", "ngay"), C("Đến", "ngay"), C("Doanh thu", "tien"), C("Chi phí", "tien"), C("Lợi nhuận", "tien"), C("Trạng thái")],
                  Dong: (d.DuAn || []).map(function (x) { return { O: [x.Ma, x.Ten, x.KhachHang, x.Tu, x.Den, x.DT, x.CP, (+x.DT || 0) - (+x.CP || 0), (TTDA[x.TrangThai] || TTDA.KH)[0]] }; }) },
                { Ten: "Nhân sự", Cot: [C("Họ và tên", "chu", 200), C("Mã NS", "chu", 140), C("Nhóm"), C("Lương / tiền công", "tien")].concat(THG.map(function (m) { return C("T" + m, "tien"); }), [C("Cả năm", "tien")]),
                  Dong: (d.NS || []).map(function (r) { var a = THG.map(function (m) { return T.dongThang(d.CauHinh || {}, r, m); }); return { O: [r.HoTen, r.Ma, r.Nhom, r.Luong].concat(a, [sum(a)]) }; }) },
                { Ten: "KPI", Cot: [C("Chỉ tiêu", "chu", 320), C("Mục tiêu", "chu", 160)], Dong: (d.KPI || []).map(function (x) { return { O: [x.Ten, x.MucTieu] }; }) }
            ], "KeHoach_" + String(d.TenPhong).replace(/[^\wÀ-ỹ]+/g, "_") + "_" + d.Nam, d.TenPhong + " · năm " + d.Nam + " · " + (TT[d.TrangThai] || TT[""])[0] + " · đơn vị: đồng");
        }
        nap();
    }
    w.SBTcKeHoachPhong = { ve: ve };
})(window, window.jQuery);
