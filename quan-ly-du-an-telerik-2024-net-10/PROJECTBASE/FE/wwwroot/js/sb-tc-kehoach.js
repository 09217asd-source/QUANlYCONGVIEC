/* 12/12/2026 — KẾ HOẠCH CHI PHÍ TOÀN CÔNG TY NĂM («Mô tả smartbee» 4.2 — hình 50 Kế hoạch chung · 51 NS01 cố định · 52 NS02 thường xuyên).
   Màn /ChiPhiDuAn/KeHoachTaiChinh (menu Quản lý Tài chính › 02. Kế hoạch tài chính). Dữ liệu: /ChiPhiDuAn/LaiLoApi/tckh-doc | tckh-ghi → sp_TC_KeHoachNam.
   - Một kế hoạch / năm: dòng nhân sự NS01 / NS02 (lương CB · cơm trưa theo thâm niên · xăng xe · BH công ty · chuyên cần · khác, từ tháng – đến tháng)
     + chi phí vận hành theo tháng. Mọi số tháng / quý / năm tính tại đây từ dòng — một công thức cho bảng, biểu đồ, xuất Excel.
   - «Lấy dữ liệu hiện tại»: đọc lương hiện hành (Quá trình thâm niên, khoán 3 tháng gần nhất, BH theo bảng lương) — chỉ đọc, phải «Lưu nháp» mới ghi.
   - Cơm trưa tự tăng theo bậc thâm niên trong năm (Quy chế, sửa ở «Cài đặt»); bỏ «Tự động» ở dòng thì giữ mức nhập.
   - Luồng: Lưu nháp → Trình duyệt (CEO / Kế toán) → Duyệt / Trả lại (CEO) · Mở khoá (CEO). Lịch sử mỗi lần lưu + Phục hồi.
   SBTcKeHoach.ve(host, { nam }) */
(function (w, $) {
    "use strict";
    if (!$ || w.SBTcKeHoach) return;
    var API = "/ChiPhiDuAn/LaiLoApi/";
    var TT = { "": ["Chưa lập", ""], NHAP: ["Dự thảo", "nhap"], TRINH: ["Chờ duyệt", "trinh"], DUYET: ["Đã duyệt", "duyet"] };
    var MAU = ["var(--chart-1,#2f6fed)", "var(--chart-2,#5b9bf8)", "var(--chart-3,#a7c5fb)", "var(--chart-4,#34c38f)", "var(--chart-5,#f5b041)", "var(--chart-6,#9b8afb)", "var(--chart-7,#f46a6a)", "var(--chart-8,#50a5f1)"];
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v) { var n = parseFloat(String(v == null ? "" : v).replace(/\./g, "").replace(/\s/g, "").replace(",", ".")); return isFinite(n) ? n : 0; }
    function n0(v) { return Math.round(+v || 0).toLocaleString("vi-VN"); }
    function tr(v, le) { return ((+v || 0) / 1e6).toLocaleString("vi-VN", { minimumFractionDigits: le == null ? 3 : le, maximumFractionDigits: le == null ? 3 : le }); }
    function ty(v) { return ((+v || 0) / 1e9).toLocaleString("vi-VN", { minimumFractionDigits: 3, maximumFractionDigits: 3 }); }
    function pt(v, le) { return v == null || !isFinite(v) ? "—" : (v * 100).toLocaleString("vi-VN", { minimumFractionDigits: le == null ? 1 : le, maximumFractionDigits: le == null ? 1 : le }) + "%"; }
    function ngayVN(s) { return s ? String(s).slice(8, 10) + "/" + String(s).slice(5, 7) + "/" + String(s).slice(0, 4) : ""; }
    function tnChu(t) { t = Math.max(0, Math.round(t || 0)); var n = Math.floor(t / 12), m = t % 12; return (n ? n + " năm" : "") + (m ? (n ? " " : "") + m + " tháng" : (n ? "" : "0 tháng")); }
    function goi(ten, body) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) { return r && r.Success ? r.Result : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                  function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    function bao(ok, m) { if (w.toastr) w.toastr[ok ? "success" : "error"](m); else if (!ok) w.alert(m); }

    var CSS = ".tkh{color:var(--text-color,#1f2937)}.tkh-the{background:var(--bg-card,#fff);border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-khung,10px);padding:12px 14px}" +
        ".tkh-dau{display:flex;flex-wrap:wrap;gap:10px 14px;align-items:center;justify-content:space-between;margin-bottom:10px}.tkh-dau h2{margin:0;font-size:20px;font-weight:700;color:var(--primary-color,#2f6fed)}.tkh-dau small{display:block;color:var(--text-muted,#6b7280)}" +
        ".tkh-nut{display:flex;flex-wrap:wrap;gap:8px}.tkh .btn{min-height:41px;min-width:max-content;display:inline-flex;align-items:center;gap:6px}" +
        ".tkh-tab{display:flex;gap:6px;overflow-x:auto;border-bottom:1px solid var(--border-color,#dfe3ea);margin-bottom:10px}.tkh-tab button{border:0;background:none;min-height:44px;padding:0 14px;font-weight:600;color:var(--text-muted,#6b7280);border-bottom:3px solid transparent;white-space:nowrap}" +
        ".tkh-tab>*{flex:0 0 auto;min-width:max-content}.tkh-tab button.on{color:var(--primary-color,#2f6fed);border-bottom-color:var(--primary-color,#2f6fed)}" +
        ".tkh-gat{display:inline-flex;border:1px solid var(--border-color,#dfe3ea);border-radius:8px;overflow:hidden}.tkh-gat button{border:0;background:var(--bg-card,#fff);min-height:38px;padding:0 14px;font-weight:600;color:inherit}.tkh-gat button+button{border-left:1px solid var(--border-color,#dfe3ea)}.tkh-gat button.on{background:var(--primary-color,#2f6fed);color:var(--primary-color-contrast,#fff)}" +
        ".tkh-loc{display:flex;flex-wrap:wrap;gap:10px 16px;align-items:center;margin-bottom:10px}.tkh-loc label{margin:0;display:flex;align-items:center;gap:6px;font-weight:600;font-size:13px}.tkh-loc select{min-height:41px;border:1px solid var(--border-color,#dfe3ea);border-radius:8px;padding:0 10px;background:var(--bg-card,#fff);color:inherit}" +
        ".tkh-tt{display:inline-flex;align-items:center;min-height:32px;padding:0 12px;border-radius:16px;font-weight:600;font-size:13px;background:color-mix(in srgb,var(--text-muted,#6b7280) 12%,transparent)}.tkh-tt.nhap{background:color-mix(in srgb,var(--color-success,#16a34a) 12%,transparent);color:var(--color-success,#16a34a)}.tkh-tt.trinh{background:color-mix(in srgb,var(--color-warning,#f59e0b) 15%,transparent);color:var(--color-warning-text,#b45309)}.tkh-tt.duyet{background:var(--primary-color,#2f6fed);color:var(--primary-color-contrast,#fff)}" +
        ".tkh-kpi{display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:10px;margin-bottom:10px}.tkh-kpi>div{display:flex;gap:10px;align-items:center;min-width:0}.tkh-kpi i{font-size:26px;color:var(--primary-color,#2f6fed)}.tkh-kpi small{display:block;font-size:12px;color:var(--text-muted,#6b7280)}.tkh-kpi b{font-size:20px;color:var(--primary-color,#2f6fed);white-space:nowrap}" +
        ".tkh-kpi>.nhan{background:var(--primary-color,#2f6fed);color:var(--primary-color-contrast,#fff)}.tkh-kpi>.nhan i,.tkh-kpi>.nhan b,.tkh-kpi>.nhan small{color:inherit}" +
        ".tkh-luoi{display:grid;gap:10px;grid-template-columns:minmax(0,1fr) minmax(0,1.15fr) minmax(0,.95fr)}.tkh-luoi2{display:grid;gap:10px;grid-template-columns:minmax(0,2fr) minmax(0,1fr);margin-top:10px}" +
        ".tkh h3{font-size:15px;font-weight:700;margin:0 0 8px;display:flex;align-items:center;gap:8px}.tkh h3 i{color:var(--primary-color,#2f6fed)}" +
        ".tkh-cuon{overflow:auto}.tkh-bang{width:100%;border-collapse:collapse;font-size:13px}.tkh-bang th{background:color-mix(in srgb,var(--primary-color,#2f6fed) 8%,transparent);font-weight:600;padding:6px 8px;text-align:center;white-space:nowrap;position:sticky;top:0;z-index:1}" +
        ".tkh-bang td{padding:5px 8px;border-top:1px solid var(--border-color,#dfe3ea);text-align:right;white-space:nowrap}.tkh-bang td.t{text-align:left;white-space:normal;min-width:140px}.tkh-bang td.c{text-align:center}.tkh-bang tr.nhom td{font-weight:700;background:color-mix(in srgb,var(--primary-color,#2f6fed) 4%,transparent)}.tkh-bang tr.tong td{font-weight:700;background:color-mix(in srgb,var(--primary-color,#2f6fed) 10%,transparent)}" +
        ".tkh-bang input[type=text]{min-height:34px;width:100%;min-width:92px;border:1px solid var(--border-color,#dfe3ea);border-radius:6px;padding:0 6px;text-align:right;background:var(--bg-card,#fff);color:inherit}.tkh-bang input.ten{text-align:left;min-width:160px}.tkh-bang select{min-height:34px;border:1px solid var(--border-color,#dfe3ea);border-radius:6px}" +
        ".tkh-bang .xau{color:var(--color-danger,#dc2626)}.tkh-bang .tot{color:var(--color-success,#16a34a)}.tkh-bang .mo{color:var(--text-muted,#6b7280);font-size:12px}" +
        ".tkh-chu{display:flex;flex-wrap:wrap;gap:6px 14px;font-size:12px;margin-top:6px}.tkh-chu span{display:inline-flex;align-items:center;gap:5px}.tkh-chu i{width:10px;height:10px;border-radius:2px;display:inline-block}" +
        ".tkh-chan{display:flex;flex-wrap:wrap;gap:10px;align-items:center;justify-content:flex-end;margin-top:10px}.tkh-chan .ghi{margin-right:auto;flex:1 1 320px;font-size:13px;border-left:4px solid var(--color-warning,#f59e0b);background:color-mix(in srgb,var(--color-warning,#f59e0b) 8%,transparent);border-radius:8px;padding:8px 12px}" +
        ".tkh-canh{border-left:4px solid var(--color-warning,#f59e0b);background:color-mix(in srgb,var(--color-warning,#f59e0b) 8%,transparent);border-radius:8px;padding:8px 12px;font-size:13px;margin-bottom:10px}" +
        ".tkh-trong{padding:30px;text-align:center;color:var(--text-muted,#6b7280)}" +
        ".tkh-nen{position:fixed;inset:0;z-index:10060;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}.tkh-hop{background:var(--bg-card,#fff);color:var(--text-color,#1f2937);border-radius:12px;width:min(720px,100%);max-height:92vh;display:flex;flex-direction:column}" +
        ".tkh-hop header{display:flex;align-items:center;justify-content:space-between;padding:10px 14px;border-bottom:1px solid var(--border-color,#dfe3ea)}.tkh-hop header h3{margin:0}.tkh-hop header .close{min-width:41px;min-height:41px}.tkh-hop .nd{padding:12px 16px;overflow:auto}.tkh-hop footer{padding:10px 14px;border-top:1px solid var(--border-color,#dfe3ea);display:flex;gap:8px;justify-content:flex-end}" +
        "@media (max-width:1399.98px){.tkh-kpi{grid-template-columns:repeat(3,minmax(0,1fr))}.tkh-luoi{grid-template-columns:1fr 1fr}.tkh-luoi>:last-child{grid-column:1/-1}}" +
        "@media (max-width:767.98px){.tkh-kpi{grid-template-columns:1fr 1fr}.tkh-luoi,.tkh-luoi2{grid-template-columns:1fr}.tkh-chan .btn{flex:1 1 calc(50% - 10px)}}" +
        "@media print{.tkh-nut,.tkh-chan .btn,.tkh-tab,.tkh-loc select{display:none!important}}";

    /* ---------------- tính ---------------- */
    function bac(ch, t) { var l = (ch.ComTrua || []).slice().sort(function (a, b) { return a.Tu - b.Tu; }), m = 0; l.forEach(function (x) { if (t >= x.Tu) m = +x.Muc || 0; }); return m; }
    function comThang(ch, r, m) { var g = +r.ComNgay || 0; return r.TuDongCom && g > 0 ? Math.max(g, bac(ch, (+r.ThamNien0 || 0) + m - 1)) : g; }
    function dongThang(ch, r, m) {
        if (m < (r.TuThang || 1) || m > (r.DenThang || 12)) return 0;
        return (+r.Luong || 0) + comThang(ch, r, m) * (+ch.SoNgay || 22) + (+r.XangXe || 0) + (+r.BH || 0) + (+r.ChuyenCan || 0) + (+r.Khac || 0);
    }
    function thangTang(ch, r) {   // tháng đầu tiên mức cơm tăng trong năm
        if (!r.TuDongCom || !(+r.ComNgay > 0)) return null;
        var truoc = comThang(ch, r, 1);
        for (var m = 2; m <= 12; m++) { var c = comThang(ch, r, m); if (c > truoc) return { Thang: m, Tu: truoc, Den: c }; truoc = c; }
        return null;
    }
    function tongHop(d) {
        var ch = d.CauHinh || {}, T = { NS01: [], NS02: [], VH: [], TONG: [] }, vh = (d.VH || []).map(function (v) { return { Ten: v.Ten, T: (v.T || []).map(Number) }; });
        for (var m = 1; m <= 12; m++) {
            var a = 0, b = 0, c = 0;
            (d.NS || []).forEach(function (r) { var v = dongThang(ch, r, m); if (r.Nhom === "NS01") a += v; else b += v; });
            vh.forEach(function (v) { c += +(v.T[m - 1] || 0); });
            T.NS01.push(a); T.NS02.push(b); T.VH.push(c); T.TONG.push(a + b + c);
        }
        var sum = function (l) { return l.reduce(function (s, x) { return s + x; }, 0); };
        return { T: T, ns01: sum(T.NS01), ns02: sum(T.NS02), vh: sum(T.VH), tong: sum(T.TONG), vhDong: vh,
                 sl01: (d.NS || []).filter(function (r) { return r.Nhom === "NS01"; }).length, sl02: (d.NS || []).filter(function (r) { return r.Nhom === "NS02"; }).length };
    }
    function quy(l, q) { return l.slice((q - 1) * 3, q * 3).reduce(function (s, x) { return s + x; }, 0); }

    /* ---------------- biểu đồ SVG ---------------- */
    function donut(phan, giua) {
        var tong = phan.reduce(function (s, p) { return s + p.v; }, 0) || 1, a0 = -Math.PI / 2, r = 70, R = 100, cx = 110, cy = 110, s = "";
        phan.forEach(function (p, i) {
            var a1 = a0 + 2 * Math.PI * p.v / tong; if (p.v <= 0) return;
            if (p.v >= tong) a1 = a0 + 2 * Math.PI - 0.0001;
            var L = a1 - a0 > Math.PI ? 1 : 0, P = function (rr, a) { return (cx + rr * Math.cos(a)).toFixed(2) + " " + (cy + rr * Math.sin(a)).toFixed(2); };
            s += "<path d='M" + P(R, a0) + " A" + R + " " + R + " 0 " + L + " 1 " + P(R, a1) + " L" + P(r, a1) + " A" + r + " " + r + " 0 " + L + " 0 " + P(r, a0) + "Z' fill='" + MAU[i % MAU.length] + "'><title>" + E(p.t) + ": " + pt(p.v / tong) + "</title></path>";
            a0 = a1;
        });
        return "<svg viewBox='0 0 220 220' width='190' height='190' role='img' aria-label='Cơ cấu'>" + s + "<text x='110' y='106' text-anchor='middle' font-size='18' font-weight='700' fill='currentColor'>" + E(giua[0]) + "</text><text x='110' y='128' text-anchor='middle' font-size='12' fill='currentColor'>" + E(giua[1]) + "</text></svg>";
    }
    function cot(T, nhan) {
        var W = 520, H = 220, l = 44, b = 26, t = 10, max = Math.max.apply(null, T.TONG.concat([1])) * 1.1, bw = (W - l - 10) / 12, s = "", y = function (v) { return H - b - (H - b - t) * v / max; };
        for (var g = 0; g <= 4; g++) { var v = max * g / 4; s += "<line x1='" + l + "' x2='" + W + "' y1='" + y(v) + "' y2='" + y(v) + "' stroke='var(--border-color,#dfe3ea)'/><text x='" + (l - 4) + "' y='" + (y(v) + 4) + "' font-size='10' text-anchor='end' fill='currentColor'>" + Math.round(v / 1e6) + "</text>"; }
        var dd = [];
        for (var m = 0; m < 12; m++) {
            var x = l + m * bw + bw * 0.18, ww = bw * 0.64, day = 0;
            [["NS01", 0], ["NS02", 1], ["VH", 2]].forEach(function (k) { var v = T[k[0]][m]; if (v > 0) { s += "<rect x='" + x + "' y='" + y(day + v) + "' width='" + ww + "' height='" + (y(day) - y(day + v)) + "' fill='" + MAU[k[1]] + "'><title>" + nhan[k[1]] + " T" + (m + 1) + ": " + tr(v) + " triệu</title></rect>"; day += v; } });
            dd.push((x + ww / 2) + "," + y(T.TONG[m]));
            s += "<text x='" + (x + ww / 2) + "' y='" + (H - 8) + "' font-size='10' text-anchor='middle' fill='currentColor'>T" + (m < 9 ? "0" : "") + (m + 1) + "</text>";
        }
        s += "<polyline points='" + dd.join(" ") + "' fill='none' stroke='var(--chart-6,#7c3aed)' stroke-width='2'/>" + dd.map(function (p) { var q = p.split(","); return "<circle cx='" + q[0] + "' cy='" + q[1] + "' r='3' fill='var(--chart-6,#7c3aed)'/>"; }).join("");
        return "<svg viewBox='0 0 " + W + " " + H + "' width='100%' role='img' aria-label='Kế hoạch chi phí theo tháng'>" + s + "</svg>";
    }
    function chu(l) { return "<div class='tkh-chu'>" + l.map(function (x, i) { return "<span><i style='background:" + (x.m || MAU[i % MAU.length]) + "'></i>" + E(x.t) + "</span>"; }).join("") + "</div>"; }

    function ve(host, opt) {
        if (!$("#tkhCss").length) $("<style id='tkhCss'>").text(CSS).appendTo("head");
        opt = opt || {};
        var $h = $(host).addClass("tkh"), st = { nam: +opt.nam || 0, tab: "chung", nhom: "NS01", phu: "ds", d: null, sua: false, doi: false };

        function nap(lenh) {
            $h.html("<div class='tkh-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải kế hoạch…</div>");
            goi("tckh-doc", { Nam: st.nam || null, Lenh: lenh || "DOC" }).done(function (d) {
                st.d = d; st.nam = d.Nam; st.doi = lenh === "LAY" || !d.DaLap;
                st.sua = !!d.CoSua && (d.TrangThai === "" || d.TrangThai === "NHAP");
                veTat();
                if (lenh === "LAY") bao(true, "Đã lấy " + (d.NS || []).length + " nhân sự theo dữ liệu lương hiện tại — kiểm tra rồi bấm «Lưu nháp».");
            }).fail(function (m) { $h.html("<div class='tkh-trong'><i class='fas fa-lock' aria-hidden='true'></i> " + E(m) + "</div>"); });
        }

        function veTat() {
            var d = st.d, th = tongHop(d), t = TT[d.TrangThai] || TT[""], namCo = (d.CacNam || []).map(function (x) { return x.Nam; });
            [d.Nam - 1, d.Nam, d.Nam + 1].forEach(function (n) { if (namCo.indexOf(n) < 0) namCo.push(n); }); namCo.sort();
            $h.html(
                "<div class='tkh-dau'><div><h2><i class='far fa-calendar-alt mr-1' aria-hidden='true'></i>Kế hoạch chi phí toàn công ty năm " + d.Nam + "</h2><small>Tổng hợp định phí và biến phí, kế hoạch theo tháng / quý / năm, so sánh và theo dõi trực tiếp.</small></div>" +
                "<div class='tkh-nut'>" + (st.sua ? "<button type='button' class='btn btn-light border' data-k='lay' title='Lấy nhân sự + mức lương hiện hành (chỉ đọc, chưa ghi)'><i class='fas fa-database' aria-hidden='true'></i>Lấy dữ liệu hiện tại</button>" : "") +
                "<button type='button' class='btn btn-light border' data-k='xuat'><i class='far fa-file-excel' aria-hidden='true'></i>Xuất Excel</button>" +
                "<button type='button' class='btn btn-light border' data-k='in'><i class='fas fa-print' aria-hidden='true'></i>In kế hoạch</button>" +
                "<button type='button' class='btn btn-light border' data-k='ls'><i class='fas fa-history' aria-hidden='true'></i>Lịch sử</button>" +
                "<button type='button' class='btn btn-light border' data-k='caidat'><i class='fas fa-cog' aria-hidden='true'></i>Cài đặt</button></div></div>" +
                "<div class='tkh-tab' role='tablist'>" + [["chung", "Kế hoạch chung"], ["ns01", "NS01 – Cố định"], ["ns02", "NS02 – Thường xuyên"], ["dm", "Định mức chi"], ["bp", "Biến phí theo dự án"], ["vh", "Chi phí vận hành"], ["quy", "Phân bổ theo quý"], ["ss", "So sánh & phân tích"]].map(function (x) {
                    return "<button type='button' role='tab' data-tab='" + x[0] + "' class='" + (st.tab === x[0] ? "on" : "") + "' aria-selected='" + (st.tab === x[0]) + "'>" + x[1] + "</button>"; }).join("") + "<a class='btn btn-link' style='margin-left:auto;align-self:center;white-space:nowrap' href='/ChiPhiDuAn/KeHoachPhongBan?nam=" + d.Nam + "'><i class='fas fa-sitemap' aria-hidden='true'></i> Kế hoạch theo phòng ban</a><a class='btn btn-link' style='align-self:center;white-space:nowrap' href='/ChiPhiDuAn/KeHoachCaNhan?nam=" + d.Nam + "'><i class='fas fa-user-chart' aria-hidden='true'></i> Kế hoạch cá nhân</a></div>" +
                "<div class='tkh-loc'><label>Năm: <select data-k='nam'>" + namCo.map(function (n) { return "<option" + (n === d.Nam ? " selected" : "") + ">" + n + "</option>"; }).join("") + "</select></label>" +
                "<label>Đơn vị: <select disabled><option>Toàn công ty</option></select></label><label>Phương án: <select disabled><option>Cơ sở (theo QC chi tiêu nội bộ)</option></select></label>" +
                "<label>Trạng thái: <span class='tkh-tt " + t[1] + "'>" + t[0] + "</span></label>" +
                (st.doi ? "<span class='tkh-tt trinh'>Có thay đổi chưa lưu</span>" : "") + "</div>" +
                (!d.DaLap ? "<div class='tkh-canh'><i class='fas fa-info-circle' aria-hidden='true'></i> Năm " + d.Nam + " chưa lập kế hoạch — số dưới đây lấy từ dữ liệu lương hiện tại (ngày " + ngayVN(d.NgayLay) + "). Kiểm tra, sửa rồi bấm «Lưu nháp».</div>" : "") +
                veKpi(th) + "<div data-k='than'></div>" +
                "<div class='tkh-the tkh-chan'><div class='ghi'><b><i class='fas fa-info-circle' aria-hidden='true'></i> Ghi chú</b><br>Nhóm theo mã nhân sự (NS01_…, NS02_…). NS03, NS04: thuê theo từng dự án (biến phí) — lập ở Kế hoạch chi phí từng dự án, không đưa vào định phí. Mức ăn trưa, phụ cấp theo Quy chế chi tiêu nội bộ và thâm niên." +
                (d.NguoiDuyet ? "<br>Duyệt: " + E(d.NguoiDuyet) + " · " + E(d.NgayDuyet) : d.NguoiTrinh && d.TrangThai === "TRINH" ? "<br>Trình: " + E(d.NguoiTrinh) + " · " + E(d.NgayTrinh) : d.NguoiSua ? "<br>Sửa lần cuối: " + E(d.NguoiSua) + " · " + E(d.NgaySua) : "") + "</div>" +
                (st.sua ? "<button type='button' class='btn btn-light border' data-k='luu'><i class='far fa-save' aria-hidden='true'></i>Lưu nháp</button>" : "") +
                (d.CoSua && d.TrangThai === "NHAP" ? "<button type='button' class='btn btn-primary' data-k='trinh'><i class='fas fa-check' aria-hidden='true'></i>Trình duyệt kế hoạch</button>" : "") +
                (d.LaCeo && d.TrangThai === "TRINH" ? "<button type='button' class='btn btn-light border' data-k='tralai'><i class='fas fa-undo' aria-hidden='true'></i>Trả lại</button><button type='button' class='btn btn-primary' data-k='duyet'><i class='fas fa-check-double' aria-hidden='true'></i>Duyệt kế hoạch</button>" : "") +
                (d.LaCeo && d.TrangThai === "DUYET" ? "<button type='button' class='btn btn-light border' data-k='mokhoa'><i class='fas fa-lock-open' aria-hidden='true'></i>Mở khoá để điều chỉnh</button>" : "") + "</div>");
            veThan();
        }
        function veKpi(th) {
            var o = function (ic, nhan, gt, phu, lop) { return "<div class='tkh-the " + (lop || "") + "'><i class='" + ic + "' aria-hidden='true'></i><span><small>" + nhan + "</small><b>" + gt + "</b><small>" + phu + "</small></span></div>"; };
            var ns = th.ns01 + th.ns02;
            return "<div class='tkh-kpi'>" + o("fas fa-users", "Nhân sự thường xuyên", (th.sl01 + th.sl02) + " người", "NS01: " + th.sl01 + " · NS02: " + th.sl02) +
                o("fas fa-coins", "Chi phí nhân sự", ty(ns) + " tỷ", tr(ns / 12) + " tr/tháng") + o("far fa-building", "Chi phí vận hành", tr(th.vh) + " triệu", tr(th.vh / 12) + " tr/tháng") +
                o("fas fa-chart-line", "Tổng định phí", ty(th.tong) + " tỷ", tr(th.tong / 12) + " tr/tháng") + o("fas fa-layer-group", "Biến phí (NS03, NS04)", (st.d.BienPhi || []).map(function (x) { return x.Nhom + ": " + x.So; }).join(" · ") || "Theo từng dự án", "<a href='/ChiPhiDuAn/IndexNew'>Kế hoạch chi phí dự án</a>") +
                o("fas fa-calculator", "Tổng ngân sách " + st.d.Nam + " (định phí + biến phí)", "≥ " + ty(th.tong) + " tỷ", "định phí; cộng biến phí từng dự án", "nhan") + "</div>";
        }
        function el(k) { return $h.find("[data-k='" + k + "']"); }
        function veThan() {
            var $t = el("than"), d = st.d, th = tongHop(d);
            if (st.tab === "chung") { $t.html(veChung(th)); napTH(); }
            else if (st.tab === "ns01" || st.tab === "ns02" || st.tab === "ns") { st.nhom = st.tab === "ns02" ? "NS02" : st.tab === "ns01" ? "NS01" : st.nhom; $t.html(veNs(th)); }
            else if (st.tab === "dm") $t.html(veDm());
            else if (st.tab === "bp") { $t.html(veBp()); napTH(); }
            else if (st.tab === "vh") $t.html(veVh(th));
            else if (st.tab === "quy") $t.html(veQuy(th));
            else $t.html(veSs(th));
        }

        /* ---- Kế hoạch chung (hình 50) ---- */
        function lichTang(nhom) {
            var ch = st.d.CauHinh || {}, g = {};
            (st.d.NS || []).forEach(function (r) { if (nhom && r.Nhom !== nhom) return; var x = thangTang(ch, r); if (x) (g[x.Thang] = g[x.Thang] || []).push({ r: r, x: x }); });
            return Object.keys(g).map(Number).sort(function (a, b) { return a - b; }).map(function (m) { return { Thang: m, Ds: g[m] }; });
        }
        function bangLich(nhom) {
            var l = lichTang(nhom);
            return l.length ? "<div class='tkh-cuon' style='max-height:300px'><table class='tkh-bang'><thead><tr><th>Tháng</th><th>Số NS</th><th>Nội dung</th></tr></thead><tbody>" + l.map(function (x) {
                return "<tr><td class='c'><b>T" + (x.Thang < 10 ? "0" : "") + x.Thang + "</b></td><td class='c'>" + x.Ds.length + "</td><td class='t'>" + x.Ds.map(function (y) { return E(y.r.HoTen) + " <span class='mo'>(ăn trưa " + n0(y.x.Tu) + " → " + n0(y.x.Den) + "đ/ngày, đủ " + tnChu((+y.r.ThamNien0 || 0) + x.Thang - 1) + ")</span>"; }).join("<br>") + "</td></tr>";
            }).join("") + "</tbody></table></div>" : "<div class='tkh-trong'>Không có ai tăng mức theo thâm niên trong năm.</div>";
        }
        function namTruoc() {   // so với năm trước: kế hoạch năm trước nếu đã lập, không thì thực chi theo bảng lương / khoán
            var d = st.d, kt = d.KeHoachTruoc, tc = d.ThucTeTruoc || {};
            if (kt && kt.NS) { var x = tongHop({ CauHinh: kt.CauHinh, NS: kt.NS, VH: kt.VH }); return { nhan: "Kế hoạch " + (d.Nam - 1), ns: x.ns01 + x.ns02, vh: x.vh, tong: x.tong, ns01: x.ns01, ns02: x.ns02 }; }
            var ns01 = +tc.NS01 || 0, ns02 = +tc.NS02 || 0;
            return { nhan: "Thực chi " + (d.Nam - 1) + (tc.DenThang && tc.DenThang < 12 ? " (đến T" + tc.DenThang + ")" : ""), ns: ns01 + ns02, vh: null, tong: null, ns01: ns01, ns02: ns02 };
        }
        function tang(moi, cu) { if (cu == null || !cu) return "<td class='mo'>—</td>"; var r = (moi - cu) / cu; return "<td class='" + (r > 0.0005 ? "tot" : r < -0.0005 ? "xau" : "") + "'>" + (r > 0 ? "+" : "") + pt(r) + "</td>"; }
        function veChung(th) {
            var ns = th.ns01 + th.ns02, phan = [{ t: "NS01 – Cố định", v: th.ns01 }, { t: "NS02 – Thường xuyên", v: th.ns02 }].concat(th.vhDong.map(function (v) { return { t: v.Ten, v: v.T.reduce(function (s, x) { return s + x; }, 0) }; })),
                tong = th.tong || 1, nt = namTruoc();
            var dongTH = function (stt, ten, l, lop) { var nam = l.reduce(function (s, x) { return s + x; }, 0); return "<tr class='" + (lop || "") + "'><td class='c'>" + stt + "</td><td class='t'>" + E(ten) + "</td><td class='c'>Triệu</td><td>" + tr(nam / 12) + "</td>" + [1, 2, 3, 4].map(function (q) { return "<td>" + tr(quy(l, q)) + "</td>"; }).join("") + "<td><b>" + tr(nam) + "</b></td><td>" + pt(nam / tong, 2) + "</td></tr>"; };
            var cong = function (a, b) { return a.map(function (x, i) { return x + b[i]; }); };
            return "<div data-k='dtln'></div><div class='tkh-luoi'><div class='tkh-the'><h3><i class='fas fa-chart-pie' aria-hidden='true'></i>Cơ cấu định phí năm " + st.d.Nam + "</h3><div style='display:flex;gap:12px;align-items:center;flex-wrap:wrap'>" +
                donut(phan, [ty(th.tong), "tỷ đồng"]) + "<div style='flex:1;min-width:180px;font-size:13px'>" + phan.map(function (p, i) { return "<div style='display:flex;gap:6px;align-items:center;margin:3px 0'><i style='width:10px;height:10px;border-radius:2px;background:" + MAU[i % MAU.length] + "'></i>" + E(p.t) + ": <b>" + tr(p.v) + "</b> tr (" + pt(p.v / tong) + ")</div>"; }).join("") + "</div></div></div>" +
                "<div class='tkh-the'><h3><i class='fas fa-chart-bar' aria-hidden='true'></i>Kế hoạch chi phí theo tháng <small class='mo'>(triệu đồng)</small></h3>" + cot(th.T, ["NS01", "NS02", "Vận hành"]) + chu([{ t: "NS01" }, { t: "NS02" }, { t: "Vận hành" }, { t: "Tổng", m: "var(--chart-6,#7c3aed)" }]) + "</div>" +
                "<div class='tkh-the'><h3><i class='fas fa-balance-scale' aria-hidden='true'></i>So sánh với " + E(nt.nhan) + "</h3><table class='tkh-bang'><thead><tr><th>Chỉ tiêu</th><th>" + E(nt.nhan) + "</th><th>Kế hoạch " + st.d.Nam + "</th><th>Tăng/giảm</th></tr></thead><tbody>" +
                "<tr><td class='t'>Chi phí nhân sự</td><td>" + tr(nt.ns) + "</td><td>" + tr(ns) + "</td>" + tang(ns, nt.ns) + "</tr>" +
                "<tr><td class='t'>Chi phí vận hành</td><td>" + (nt.vh == null ? "—" : tr(nt.vh)) + "</td><td>" + tr(th.vh) + "</td>" + tang(th.vh, nt.vh) + "</tr>" +
                "<tr class='tong'><td class='t'>Tổng định phí</td><td>" + (nt.tong == null ? "—" : tr(nt.tong)) + "</td><td>" + tr(th.tong) + "</td>" + tang(th.tong, nt.tong) + "</tr></tbody></table>" +
                "<h3 style='margin-top:12px'><i class='far fa-calendar-check' aria-hidden='true'></i>Lịch tăng mức hưởng theo thâm niên</h3>" + bangLich() + "</div></div>" +
                "<div class='tkh-the' style='margin-top:10px'><h3><i class='fas fa-table' aria-hidden='true'></i>Tổng hợp kế hoạch chi phí năm " + st.d.Nam + "</h3><div class='tkh-cuon'><table class='tkh-bang'><thead><tr><th>STT</th><th>Khoản mục</th><th>ĐVT</th><th>Tháng (BQ)</th><th>Quý I</th><th>Quý II</th><th>Quý III</th><th>Quý IV</th><th>Năm " + st.d.Nam + "</th><th>Tỷ trọng</th></tr></thead><tbody>" +
                dongTH("I", "Chi phí nhân sự", cong(th.T.NS01, th.T.NS02), "nhom") + dongTH(1, "NS01 — Nhân sự cố định (" + th.sl01 + ")", th.T.NS01) + dongTH(2, "NS02 — Cộng tác viên thường xuyên (" + th.sl02 + ")", th.T.NS02) +
                dongTH("II", "Chi phí vận hành", th.T.VH, "nhom") + th.vhDong.map(function (v, i) { return dongTH(i + 1, v.Ten, v.T); }).join("") +
                dongTH("", "TỔNG ĐỊNH PHÍ", th.T.TONG, "tong") + "</tbody></table></div></div>";
        }


        /* ---- 13/12 Kế hoạch tài chính Đợt A: Doanh thu – Lợi nhuận – Phân phối (hình 1) · Biến phí theo dự án · Định mức chi ----
           Một nguồn: dự án năm + kế hoạch phòng ban + định phí phân bổ theo giờ công = tckh-th (sp_TC_KeHoachNam_TongHop);
           kế hoạch thu / quy chế phân phối / dự phòng thuế = Tổng quan tài chính (tctq-doc, sp_TC_TongQuan). Chỉ đọc — sửa ở màn gốc. */
        var TH = { nam: 0, d: null, tq: null, dang: false };
        function napTH() {
            if (TH.nam === st.d.Nam && TH.d) { veTH(); return; }
            if (TH.dang) return; TH.dang = true;
            var nam = st.d.Nam;
            $.when(goi("tckh-th", { Nam: nam }), goi("tctq-doc", { Nam: nam }).then(null, function () { return $.Deferred().resolve(null).promise(); }))
                .done(function (d, tq) { TH.nam = nam; TH.d = d || {}; TH.tq = tq; TH.dang = false; veTH(); })
                .fail(function (m) { TH.dang = false; $h.find("[data-k='dtln'],[data-k='bp']").html("<div class='tkh-canh'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> " + E(m) + "</div>"); });
        }
        function soTH() {
            var d = TH.d || {}, ds = d.DuAn || [], ch = (TH.tq && TH.tq.CauHinh) || {}, kh = ch.KeHoach || {};
            var dtDA = ds.reduce(function (a, x) { return a + (+x.DT || 0); }, 0), bp = ds.reduce(function (a, x) { return a + (+x.CP || 0); }, 0);
            var coTQ = !!(TH.tq && TH.tq.DaDatNam) && +kh.Thu > 0;   // chỉ dùng kế hoạch thu khi CEO / Kế toán đã đặt cho năm (không lấy số mặc định)
            var dt = coTQ ? +kh.Thu : dtDA, dinh = tongHop(st.d).tong, thue = TH.tq ? (+TH.tq.DuPhongThue || 0) / 100 : 0;
            var lnTruoc = dt - dinh - bp, duPhong = Math.max(0, lnTruoc) * thue, ln = lnTruoc - duPhong;
            return { dt: dt, dtDA: dtDA, dtTuTQ: coTQ, bp: bp, dinh: dinh, thue: thue, duPhong: duPhong, ln: ln, quy: (ch.Quy || []).filter(function (q) { return +q.TyLe > 0; }) };
        }
        function veTH() {
            var $o = $h.find("[data-k='dtln']"); if ($o.length && TH.d) $o.html(khoiDtLn());
            var $b = $h.find("[data-k='bp']"); if ($b.length && TH.d) $b.html(bangBp());
        }
        function khoiDtLn() {
            var x = soTH(), o = function (ic, nhan, gt, phu, lop) { return "<div class='tkh-the " + (lop || "") + "'><i class='" + ic + "' aria-hidden='true'></i><span><small>" + nhan + "</small><b>" + gt + "</b><small>" + phu + "</small></span></div>"; };
            return "<div class='tkh-kpi' style='margin-bottom:10px'>" +
                o("fas fa-hand-holding-usd", "Doanh thu kế hoạch", ty(x.dt) + " tỷ", x.dtTuTQ ? "Kế hoạch thu ở Tổng quan tài chính · danh mục dự án " + ty(x.dtDA) + " tỷ" : "Giá trị hợp đồng dự án trong năm (" + ((TH.d.DuAn || []).length) + " dự án)") +
                o("fas fa-project-diagram", "Biến phí kế hoạch", ty(x.bp) + " tỷ", "Kế hoạch chi phí dự án / kế hoạch phòng ban") +
                o("fas fa-chart-line", "Định phí kế hoạch", ty(x.dinh) + " tỷ", "NS01 + NS02 + vận hành") +
                o("fas fa-shield-alt", "Dự phòng thuế", ty(x.duPhong) + " tỷ", TH.tq ? pt(x.thue) + " lợi nhuận trước thuế" : "Cần quyền xem Tổng quan tài chính") +
                o("fas fa-coins", "Lợi nhuận kế hoạch", ty(x.ln) + " tỷ", x.dt ? "Tỷ suất " + pt(x.ln / x.dt) + " doanh thu" : "", x.ln < 0 ? "xau" : "nhan") + "</div>" +
                (x.quy.length && x.ln > 0 ? "<div class='tkh-the' style='margin-bottom:10px'><h3><i class='fas fa-sitemap' aria-hidden='true'></i>Phân phối lợi nhuận kế hoạch <small class='mo'>(theo quy chế ở Tổng quan tài chính — sửa tỷ lệ ở đó)</small></h3><div class='tkh-cuon'><table class='tkh-bang'><thead><tr><th>Khoản</th><th>Tỷ lệ</th><th>Số tiền (triệu)</th></tr></thead><tbody>" +
                    x.quy.map(function (q) { return "<tr><td class='t'>" + E(q.Ten || q.Ma) + "</td><td>" + pt((+q.TyLe || 0) / 100) + "</td><td>" + tr(x.ln * (+q.TyLe || 0) / 100) + "</td></tr>"; }).join("") +
                    "<tr class='tong'><td class='t'>Tổng lợi nhuận kế hoạch</td><td>" + pt(x.quy.reduce(function (a, q) { return a + (+q.TyLe || 0); }, 0) / 100) + "</td><td>" + tr(x.ln) + "</td></tr></tbody></table></div>" +
                    "<p class='mo' style='margin:6px 0 0'><a href='/DashBoardTaiChinh#tong-quan'>Mở Tổng quan tài chính</a> để lập phương án phân phối.</p></div>" : "");
        }
        function veBp() {
            return "<div class='tkh-the'><h3><i class='fas fa-project-diagram' aria-hidden='true'></i>Biến phí theo dự án năm " + st.d.Nam + " <small class='mo'>(NS03, NS04 và chi phí trực tiếp — lập ở Kế hoạch chi phí từng dự án)</small></h3><div data-k='bp'><div class='tkh-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</div></div></div>";
        }
        function bangBp() {
            var d = TH.d || {}, ds = d.DuAn || [], ph = d.Phong || [], ngoai = d.NgoaiDanhMuc || [];
            if (!ds.length) return "<div class='tkh-trong'>Không có dự án trong năm " + st.d.Nam + ".</div>";
            var t = { dt: 0, cp: 0, dp: 0 }; ds.forEach(function (x) { t.dt += +x.DT || 0; t.cp += +x.CP || 0; t.dp += +x.DinhPhi || 0; });
            return (ph.length ? "<div class='tkh-cuon' style='margin-bottom:10px'><table class='tkh-bang'><thead><tr><th>Phòng (người chủ trì)</th><th>Số dự án</th><th>Doanh thu (tr)</th><th>Biến phí (tr)</th><th>Định phí phân bổ (tr)</th><th>Lãi gộp (tr)</th><th>Kế hoạch phòng</th></tr></thead><tbody>" +
                    ph.map(function (p) { var lg = (+p.DT || 0) - (+p.CP || 0) - (+p.DinhPhi || 0); return "<tr><td class='t'><a href='/ChiPhiDuAn/KeHoachPhongBan?nam=" + st.d.Nam + "&phong=" + p.Id + "'>" + E(p.Ten) + "</a></td><td class='c'>" + p.SoDA + "</td><td>" + tr(p.DT) + "</td><td>" + tr(p.CP) + "</td><td>" + tr(p.DinhPhi) + "</td><td class='" + (lg < 0 ? "xau" : "") + "'>" + tr(lg) + "</td><td class='c'>" + ({ NHAP: "Nháp", TRINH: "Đã trình", DUYET: "Đã duyệt" }[p.TrangThai] || "<span class='mo'>Chưa lập</span>") + "</td></tr>"; }).join("") +
                    "</tbody></table></div>" : "") +
                "<div class='tkh-cuon'><table class='tkh-bang'><thead><tr><th>STT</th><th>Mã dự án</th><th style='min-width:220px'>Tên dự án</th><th>Phòng</th><th>Loại</th><th>Doanh thu (tr)</th><th>Biến phí KH (tr)</th><th>Định phí phân bổ (tr)</th><th>Lãi gộp (tr)</th><th>Nguồn</th></tr></thead><tbody>" +
                ds.map(function (x, i) { var lg = (+x.DT || 0) - (+x.CP || 0) - (+x.DinhPhi || 0); return "<tr><td class='c'>" + (i + 1) + "</td><td class='t'>" + E(x.Ma || "") + "</td><td class='t'>" + E(x.Ten || "") + "</td><td class='t'>" + E(x.Phong || "") + "</td><td class='t'>" + E(x.Loai || "") + "</td><td>" + tr(x.DT) + "</td><td>" + (+x.CP ? tr(x.CP) : "<span class='mo'" + (x.ChuaDuyet ? " title='Kế hoạch chi phí đã lập nhưng chưa duyệt nên chưa tính vào kế hoạch năm'>Chưa duyệt" : ">Chưa lập") + "</span>") + "</td><td>" + (x.DinhPhi == null ? "<span class='mo'>—</span>" : tr(x.DinhPhi)) + "</td><td class='" + (lg < 0 ? "xau" : "") + "'>" + tr(lg) + "</td><td class='c mo'>" + (x.Nguon === "PHONG" ? "Kế hoạch phòng" : "Dự án") + "</td></tr>"; }).join("") +
                "<tr class='tong'><td colspan='5' class='t'>Tổng cộng (" + ds.length + " dự án)</td><td>" + tr(t.dt) + "</td><td>" + tr(t.cp) + "</td><td>" + tr(t.dp) + "</td><td>" + tr(t.dt - t.cp - t.dp) + "</td><td></td></tr></tbody></table></div>" +
                (ngoai.length ? "<p class='mo' style='margin:8px 0 0'>Có " + ngoai.length + " dự án được phân bổ định phí (" + tr(ngoai.reduce(function (a, x) { return a + (+x.DinhPhi || 0); }, 0)) + " tr) nhưng không nằm trong danh mục dự án năm (dự án nội bộ / chưa có thời gian thực hiện).</p>" : "") +
                "<p class='mo' style='margin:6px 0 0'>Doanh thu = giá trị hợp đồng; biến phí = Kế hoạch chi phí dự án bản mới nhất (phòng đã lập Kế hoạch phòng ban thì theo danh mục dự án của phòng); định phí phân bổ = <a href='/QuanLyChi/Index#ke-hoach-chi'>Kế hoạch chi › phân bổ theo giờ công</a>.</p>";
        }
        function veDm() {
            var ch = st.d.CauHinh || {}, hh = st.d.CauHinhHienHanh || {}, bac = (ch.ComTrua || []).slice().sort(function (a, b) { return (+a.Tu || 0) - (+b.Tu || 0); });
            return "<div class='tkh-luoi'><div class='tkh-the'><h3><i class='fas fa-utensils' aria-hidden='true'></i>Ăn trưa theo thâm niên <small class='mo'>(Quy chế chi tiêu nội bộ)</small></h3>" +
                (bac.length ? "<table class='tkh-bang'><thead><tr><th>Từ tháng thâm niên thứ</th><th>Mức / ngày (đồng)</th></tr></thead><tbody>" + bac.map(function (x) { return "<tr><td class='c'>" + (+x.Tu || 0) + "</td><td>" + n0(x.Muc) + "</td></tr>"; }).join("") + "</tbody></table>" : "<div class='tkh-trong'>Chưa cấu hình.</div>") +
                "<p class='mo' style='margin:8px 0 0'>Số ngày công tính ăn trưa: <b>" + (ch.SoNgay || 22) + "</b> ngày / tháng.</p></div>" +
                "<div class='tkh-the'><h3><i class='fas fa-percent' aria-hidden='true'></i>Mức chung đang áp dụng</h3><table class='tkh-bang'><tbody>" +
                "<tr><td class='t'>Lương tối thiểu vùng / cơ sở (LTTV)</td><td>" + n0(hh.LTTV) + " đ</td></tr>" +
                "<tr><td class='t'>Tỷ lệ bảo hiểm công ty đóng</td><td>" + pt(hh.TyLeBhDv) + "</td></tr>" +
                "<tr><td class='t'>Chuyên cần mặc định (NS01)</td><td>" + n0(ch.ChuyenCan) + " đ / tháng</td></tr></tbody></table>" +
                "<div class='tkh-nut' style='margin-top:10px'><button type='button' class='btn btn-light border' data-k='caidat'><i class='fas fa-cog' aria-hidden='true'></i>" + (st.sua ? "Sửa định mức" : "Xem cài đặt") + "</button>" +
                "<a class='btn btn-light border' href='/KeToan/DinhMucChiPhi'><i class='fas fa-ruler-combined' aria-hidden='true'></i>Định mức chi phí dự án</a></div></div></div>";
        }

        /* ---- Chi phí nhân sự (hình 51–52) ---- */
        function veNs(th) {
            var d = st.d, ch = d.CauHinh || {}, l = (d.NS || []).map(function (r, i) { r._i = i; return r; }).filter(function (r) { return st.nhom === "TH" || r.Nhom === st.nhom; });
            var tongNhom = function (g) { return (d.NS || []).filter(function (r) { return r.Nhom === g; }).reduce(function (s, r) { var a = 0; for (var m = 1; m <= 12; m++) a += dongThang(ch, r, m); return s + a; }, 0); };
            var gat = "<div class='tkh-gat' role='group' aria-label='Nhóm nhân sự'>" + [["NS01", "NS01 – Cố định (" + th.sl01 + ")"], ["NS02", "NS02 – Thường xuyên (" + th.sl02 + ")"], ["TH", "Tổng hợp"]].map(function (x) { return "<button type='button' data-nhom='" + x[0] + "' class='" + (st.nhom === x[0] ? "on" : "") + "'>" + x[1] + "</button>"; }).join("") + "</div>";
            var phu = "<div class='tkh-gat' role='group' aria-label='Cách xem'>" + [["ds", "Danh sách nhân sự"], ["ct", "Kế hoạch chi tiết 12 tháng"], ["tm", "Tăng mức theo thâm niên"]].map(function (x) { return "<button type='button' data-phu='" + x[0] + "' class='" + (st.phu === x[0] ? "on" : "") + "'>" + x[1] + "</button>"; }).join("") + "</div>";
            var thieu = l.filter(function (r) { return !(+r.Luong > 0); }).length;
            if (st.tab !== "ns") gat = "";   // 13/12: NS01 / NS02 là tab cấp trên (Kế hoạch tài chính Đợt A)
            var dau = "<div style='display:flex;flex-wrap:wrap;gap:10px;align-items:center;justify-content:space-between;margin-bottom:8px'>" + gat + phu + "</div>" +
                "<div class='tkh-kpi' style='grid-template-columns:repeat(4,minmax(0,1fr))'><div class='tkh-the'><i class='fas fa-user-tie' aria-hidden='true'></i><span><small>NS01 (cố định)</small><b>" + th.sl01 + " người</b><small>" + ty(tongNhom("NS01")) + " tỷ/năm</small></span></div>" +
                "<div class='tkh-the'><i class='fas fa-user-friends' aria-hidden='true'></i><span><small>NS02 (thường xuyên)</small><b>" + th.sl02 + " người</b><small>" + ty(tongNhom("NS02")) + " tỷ/năm</small></span></div>" +
                "<div class='tkh-the nhan'><i class='fas fa-calculator' aria-hidden='true'></i><span><small>Tổng chi phí nhân sự</small><b>" + ty(th.ns01 + th.ns02) + " tỷ</b><small>" + tr((th.ns01 + th.ns02) / 12) + " tr/tháng</small></span></div>" +
                "<div class='tkh-the'><span style='width:100%'><small>Tỷ trọng</small><div style='display:flex;height:12px;border-radius:6px;overflow:hidden;margin:6px 0'><i style='flex:" + (th.ns01 || 0) + ";background:" + MAU[0] + "'></i><i style='flex:" + (th.ns02 || 0) + ";background:" + MAU[1] + "'></i></div><small>NS01: " + pt(th.ns01 / ((th.ns01 + th.ns02) || 1)) + " · NS02: " + pt(th.ns02 / ((th.ns01 + th.ns02) || 1)) + "</small></span></div></div>" +
                (thieu ? "<div class='tkh-canh'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> " + thieu + " người chưa có " + (st.nhom === "NS02" ? "tiền công khoán" : "lương CB / tiền công") + " trong dữ liệu lương — nhập mức dự kiến ở cột lương (ô tô đỏ).</div>" : "");
            var bang;
            if (st.phu === "tm") bang = "<div class='tkh-the'><h3><i class='far fa-calendar-check' aria-hidden='true'></i>Lịch tăng mức trong năm " + d.Nam + "</h3>" + bangLich(st.nhom === "TH" ? null : st.nhom) +
                "<h3 style='margin-top:12px'><i class='fas fa-book' aria-hidden='true'></i>Định mức ăn trưa theo thâm niên (Quy chế — sửa ở «Cài đặt»)</h3><table class='tkh-bang' style='max-width:520px'><thead><tr><th>Thâm niên từ</th><th>Mức/ngày</th><th>Dự toán/tháng (" + (ch.SoNgay || 22) + " ngày)</th></tr></thead><tbody>" +
                (ch.ComTrua || []).map(function (x) { return "<tr><td class='c'>" + tnChu(x.Tu) + "</td><td>" + n0(x.Muc) + "</td><td>" + n0(x.Muc * (ch.SoNgay || 22)) + "</td></tr>"; }).join("") + "</tbody></table></div>";
            else if (st.phu === "ct") bang = "<div class='tkh-the'><div class='tkh-cuon' style='max-height:520px'><table class='tkh-bang'><thead><tr><th>STT</th><th>Họ và tên</th>" + [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(function (m) { return "<th>T" + (m < 10 ? "0" : "") + m + "</th>"; }).join("") + "<th>Cả năm</th></tr></thead><tbody>" +
                l.map(function (r, i) { var a = 0, o = ""; for (var m = 1; m <= 12; m++) { var v = dongThang(ch, r, m); a += v; o += "<td>" + (v ? tr(v) : "<span class='mo'>—</span>") + "</td>"; } return "<tr><td class='c'>" + (i + 1) + "</td><td class='t'>" + E(r.HoTen) + "</td>" + o + "<td><b>" + tr(a) + "</b></td></tr>"; }).join("") +
                "<tr class='tong'><td></td><td class='t'>Tổng (" + l.length + " người)</td>" + [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(function (m) { return "<td>" + tr(l.reduce(function (s, r) { return s + dongThang(ch, r, m); }, 0)) + "</td>"; }).join("") + "<td>" + tr(l.reduce(function (s, r) { var a = 0; for (var m = 1; m <= 12; m++) a += dongThang(ch, r, m); return s + a; }, 0)) + "</td></tr></tbody></table></div><p class='mo' style='margin:6px 0 0'>Đơn vị: triệu đồng. Cơm trưa từng tháng theo bậc thâm niên (cột «Tự động»).</p></div>";
            else bang = bangNs(l, ch);
            return dau + bang;
        }
        function o(f, r, v, lop) { return st.sua ? "<input type='text' inputmode='numeric' data-f='" + f + "' value='" + n0(v) + "' class='" + (lop || "") + "'>" : n0(v); }
        function bangNs(l, ch) {
            var sn = ch.SoNgay || 22, tong = { L: 0, C: 0, X: 0, B: 0, CC: 0, K: 0, T: 0, N: 0 };
            var dong = l.map(function (r, i) {
                var c1 = comThang(ch, r, 1) * sn, tt = (+r.Luong || 0) + c1 + (+r.XangXe || 0) + (+r.BH || 0) + (+r.ChuyenCan || 0) + (+r.Khac || 0), nam = 0, tg = thangTang(ch, r);
                for (var m = 1; m <= 12; m++) nam += dongThang(ch, r, m);
                tong.L += +r.Luong || 0; tong.C += c1; tong.X += +r.XangXe || 0; tong.B += +r.BH || 0; tong.CC += +r.ChuyenCan || 0; tong.K += +r.Khac || 0; tong.T += tt; tong.N += nam;
                var luongTd = st.sua ? "<input type='text' inputmode='numeric' data-f='Luong' value='" + n0(r.Luong) + "'" + (+r.Luong > 0 ? "" : " style='border-color:var(--color-danger,#dc2626)'") + ">" : "<span class='" + (+r.Luong > 0 ? "" : "xau") + "'>" + n0(r.Luong) + "</span>";
                return "<tr data-i='" + r._i + "'><td class='c'>" + (i + 1) + "</td>" +
                    "<td class='t'>" + (st.sua && !r.NhanSuId ? "<input type='text' class='ten' data-f='HoTen' value='" + E(r.HoTen) + "' placeholder='Họ tên / vị trí dự kiến'>" : "<b>" + E(r.HoTen) + "</b>" + (r.Ma ? "<br><span class='mo'>" + E(r.Ma) + "</span>" : "")) + "</td>" +
                    "<td class='t'>" + E(r.PhongBan || "") + (st.nhom === "TH" ? " <span class='mo'>" + r.Nhom + "</span>" : "") + "</td><td class='c'>" + ngayVN(r.NgayVao) + "</td><td class='c'>" + tnChu(r.ThamNien0) + "</td><td class='c'>" + (tg ? "<b>T" + (tg.Thang < 10 ? "0" : "") + tg.Thang + "</b>" : "—") + "</td>" +
                    "<td>" + luongTd + "</td><td>" + o("ComNgay", r, r.ComNgay) + "<label class='mo' style='display:flex;gap:4px;align-items:center;justify-content:flex-end;margin:2px 0 0'><input type='checkbox' data-f='TuDongCom'" + (r.TuDongCom ? " checked" : "") + (st.sua ? "" : " disabled") + "> tự động</label></td>" +
                    "<td>" + o("XangXe", r, r.XangXe) + "</td><td>" + o("BH", r, r.BH) + "</td><td>" + o("ChuyenCan", r, r.ChuyenCan) + "</td><td>" + o("Khac", r, r.Khac) + "</td>" +
                    "<td><b>" + tr(tt) + "</b></td><td><b>" + tr(nam) + "</b></td>" +
                    "<td class='c'>" + (st.sua ? "<select data-f='TuThang'>" + thangOpt(r.TuThang || 1) + "</select>–<select data-f='DenThang'>" + thangOpt(r.DenThang || 12) + "</select>" : "T" + (r.TuThang || 1) + "–T" + (r.DenThang || 12)) + "</td>" +
                    (st.sua ? "<td class='c'><button type='button' class='btn btn-link p-0' data-k='xoans' title='Bỏ khỏi kế hoạch' aria-label='Bỏ khỏi kế hoạch'><i class='far fa-trash-alt'></i></button></td>" : "") + "</tr>";
            });
            var ten = st.nhom === "NS02" ? "Tiền công khoán" : st.nhom === "NS01" ? "Lương CB" : "Lương / tiền công";
            return "<div class='tkh-the'><div class='tkh-cuon' style='max-height:560px'><table class='tkh-bang'><thead><tr><th rowspan='2'>STT</th><th rowspan='2'>Họ và tên</th><th rowspan='2'>Phòng ban</th><th rowspan='2'>Ngày vào</th><th rowspan='2'>Thâm niên<br>T01/" + st.d.Nam + "</th><th rowspan='2'>Tháng<br>tăng mức</th><th colspan='6'>Định mức kế hoạch (đồng/tháng)</th><th rowspan='2'>Tổng/tháng<br>(triệu)</th><th rowspan='2'>Cả năm<br>(triệu)</th><th rowspan='2'>Tháng</th>" + (st.sua ? "<th rowspan='2'></th>" : "") + "</tr>" +
                "<tr><th>" + ten + "</th><th>Ăn trưa (đ/ngày)</th><th>Xăng xe</th><th>BH (công ty)</th><th>Chuyên cần</th><th>Khác</th></tr></thead><tbody>" +
                (dong.length ? dong.join("") + "<tr class='tong'><td></td><td class='t' colspan='5'>Tổng cộng (" + l.length + " người)</td><td>" + n0(tong.L) + "</td><td>" + n0(tong.C) + "<br><span class='mo'>/tháng</span></td><td>" + n0(tong.X) + "</td><td>" + n0(tong.B) + "</td><td>" + n0(tong.CC) + "</td><td>" + n0(tong.K) + "</td><td>" + tr(tong.T) + "</td><td>" + tr(tong.N) + "</td><td></td>" + (st.sua ? "<td></td>" : "") + "</tr>"
                    : "<tr><td colspan='17' class='c' style='padding:30px'>Không có nhân sự " + (st.nhom === "TH" ? "" : st.nhom) + " — bấm «Lấy dữ liệu hiện tại» hoặc «Thêm nhân sự».</td></tr>") +
                "</tbody></table></div>" +
                (st.sua ? "<div class='tkh-nut' style='margin-top:10px'><button type='button' class='btn btn-light border' data-k='themns'><i class='fas fa-plus' aria-hidden='true'></i>Thêm nhân sự (dự kiến tuyển)</button><button type='button' class='btn btn-light border' data-k='apdm' title='Đặt lại ăn trưa theo bậc thâm niên + bật tự động cho mọi người đang có ăn trưa'><i class='fas fa-magic' aria-hidden='true'></i>Áp dụng định mức</button></div>" : "") + "</div>";
        }
        function thangOpt(v) { var s = ""; for (var m = 1; m <= 12; m++) s += "<option" + (m === +v ? " selected" : "") + ">" + m + "</option>"; return s; }

        /* ---- Chi phí vận hành ---- */
        function veVh(th) {
            var d = st.d, l = d.VH || [];
            return "<div class='tkh-the'><h3><i class='far fa-building' aria-hidden='true'></i>Chi phí vận hành theo tháng <small class='mo'>(đồng)</small></h3><div class='tkh-cuon' style='max-height:560px'><table class='tkh-bang'><thead><tr><th>STT</th><th>Khoản mục</th>" +
                [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(function (m) { return "<th>T" + (m < 10 ? "0" : "") + m + "</th>"; }).join("") + "<th>Cả năm</th>" + (st.sua ? "<th>Điền đều / tháng</th><th></th>" : "") + "</tr></thead><tbody>" +
                l.map(function (v, i) {
                    var T = v.T || [], nam = T.reduce(function (s, x) { return s + (+x || 0); }, 0);
                    return "<tr data-v='" + i + "'><td class='c'>" + (i + 1) + "</td><td class='t'>" + (st.sua ? "<input type='text' class='ten' data-vf='Ten' value='" + E(v.Ten) + "'>" : E(v.Ten)) + "</td>" +
                        [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11].map(function (m) { return "<td>" + (st.sua ? "<input type='text' inputmode='numeric' data-vm='" + m + "' value='" + n0(T[m]) + "'>" : n0(T[m])) + "</td>"; }).join("") +
                        "<td><b>" + n0(nam) + "</b></td>" + (st.sua ? "<td><input type='text' inputmode='numeric' data-vdeu placeholder='Nhập để điền 12 tháng'></td><td class='c'><button type='button' class='btn btn-link p-0' data-k='xoavh' aria-label='Bỏ khoản'><i class='far fa-trash-alt'></i></button></td>" : "") + "</tr>";
                }).join("") +
                "<tr class='tong'><td></td><td class='t'>Tổng chi phí vận hành</td>" + th.T.VH.map(function (v) { return "<td>" + n0(v) + "</td>"; }).join("") + "<td>" + n0(th.vh) + "</td>" + (st.sua ? "<td></td><td></td>" : "") + "</tr></tbody></table></div>" +
                (st.sua ? "<div class='tkh-nut' style='margin-top:10px'><button type='button' class='btn btn-light border' data-k='themvh'><i class='fas fa-plus' aria-hidden='true'></i>Thêm khoản chi</button>" +
                    "<button type='button' class='btn btn-light border' data-k='vhmau' title='Trụ sở 10 triệu/tháng · Điện nước 7 triệu/tháng · Khấu hao TSCĐ 2 triệu/người/tháng (NS01 + NS02) — điền khoản có sẵn đang 0, khoản đã có số giữ nguyên'><i class='fas fa-list-ul' aria-hidden='true'></i>Định phí mẫu</button></div>" : "") + "</div>";
        }
        /* ---- Theo quý ---- */
        function veQuy(th) {
            var dong = function (ten, l, lop) { var n = l.reduce(function (s, x) { return s + x; }, 0); return "<tr class='" + (lop || "") + "'><td class='t'>" + ten + "</td>" + [1, 2, 3, 4].map(function (q) { return "<td>" + tr(quy(l, q)) + "</td><td class='mo'>" + pt(quy(l, q) / (n || 1)) + "</td>"; }).join("") + "<td><b>" + tr(n) + "</b></td></tr>"; };
            return "<div class='tkh-the'><h3><i class='fas fa-th' aria-hidden='true'></i>Phân bổ kế hoạch theo quý <small class='mo'>(triệu đồng)</small></h3><div class='tkh-cuon'><table class='tkh-bang'><thead><tr><th>Khoản mục</th>" + [1, 2, 3, 4].map(function (q) { return "<th>Quý " + ["I", "II", "III", "IV"][q - 1] + "</th><th>%</th>"; }).join("") + "<th>Cả năm</th></tr></thead><tbody>" +
                dong("NS01 — Nhân sự cố định", th.T.NS01) + dong("NS02 — Cộng tác viên thường xuyên", th.T.NS02) + th.vhDong.map(function (v) { return dong(E(v.Ten), v.T.map(Number)); }).join("") + dong("TỔNG ĐỊNH PHÍ", th.T.TONG, "tong") + "</tbody></table></div></div>";
        }
        /* ---- So sánh ---- */
        function veSs(th) {
            var nt = namTruoc(), ns = th.ns01 + th.ns02;
            var d = function (ten, cu, moi, lop) { return "<tr class='" + (lop || "") + "'><td class='t'>" + ten + "</td><td>" + (cu == null ? "—" : tr(cu)) + "</td><td>" + tr(moi) + "</td><td>" + (cu == null ? "—" : tr(moi - cu)) + "</td>" + tang(moi, cu) + "</tr>"; };
            var tb01 = th.sl01 ? th.ns01 / th.sl01 / 12 : 0, tb02 = th.sl02 ? th.ns02 / th.sl02 / 12 : 0;
            return "<div class='tkh-luoi2'><div class='tkh-the'><h3><i class='fas fa-balance-scale' aria-hidden='true'></i>So sánh kế hoạch " + st.d.Nam + " với " + E(nt.nhan) + " <small class='mo'>(triệu đồng)</small></h3><table class='tkh-bang'><thead><tr><th>Chỉ tiêu</th><th>" + E(nt.nhan) + "</th><th>Kế hoạch " + st.d.Nam + "</th><th>Chênh lệch</th><th>Tăng/giảm</th></tr></thead><tbody>" +
                d("NS01 — Nhân sự cố định", nt.ns01, th.ns01) + d("NS02 — Cộng tác viên thường xuyên", nt.ns02, th.ns02) + d("Chi phí nhân sự", nt.ns, ns, "nhom") + d("Chi phí vận hành", nt.vh, th.vh) + d("Tổng định phí", nt.tong, th.tong, "tong") + "</tbody></table>" +
                (nt.vh == null ? "<p class='mo' style='margin:6px 0 0'>Năm " + (st.d.Nam - 1) + " chưa lập kế hoạch năm — so chi phí nhân sự với thực chi theo bảng lương (tổng thu nhập + BH công ty) và khoán CTV.</p>" : "") + "</div>" +
                "<div class='tkh-the'><h3><i class='fas fa-user-check' aria-hidden='true'></i>Chỉ số bình quân</h3><table class='tkh-bang'><tbody><tr><td class='t'>Chi phí bình quân NS01 / người / tháng</td><td><b>" + tr(tb01) + "</b> tr</td></tr><tr><td class='t'>Chi phí bình quân NS02 / người / tháng</td><td><b>" + tr(tb02) + "</b> tr</td></tr>" +
                "<tr><td class='t'>Nhân sự / tổng định phí</td><td><b>" + pt(ns / (th.tong || 1)) + "</b></td></tr><tr><td class='t'>Tháng chi cao nhất</td><td><b>T" + (th.T.TONG.indexOf(Math.max.apply(null, th.T.TONG)) + 1) + "</b> · " + tr(Math.max.apply(null, th.T.TONG)) + " tr</td></tr>" +
                "<tr><td class='t'>Số người tăng mức ăn trưa trong năm</td><td><b>" + lichTang().reduce(function (s, x) { return s + x.Ds.length; }, 0) + "</b></td></tr></tbody></table></div></div>";
        }

        /* ---------------- hộp nổi (✕ / Esc / bấm nền) ---------------- */
        function hop(tieuDe, nd, chan) {
            $(".tkh-nen").remove();
            var $n = $("<div class='tkh-nen'><div class='tkh-hop' role='dialog' aria-modal='true'><header><h3>" + E(tieuDe) + "</h3><button type='button' class='close' data-dong aria-label='Đóng'>&times;</button></header><div class='nd'>" + nd + "</div>" + (chan ? "<footer>" + chan + "</footer>" : "") + "</div></div>").appendTo("body");
            $n.on("click", function (e) { if (e.target === this || $(e.target).closest("[data-dong]").length) $n.remove(); });
            return $n;
        }
        $(document).off("keydown.tkh").on("keydown.tkh", function (e) { if (e.key === "Escape" && $(".tkh-nen").length) { e.stopImmediatePropagation(); $(".tkh-nen").last().remove(); } });

        function ghi(lenh, du, ok) {
            var $b = $h.find(".tkh-chan .btn, .tkh-nut .btn").prop("disabled", true);
            return goi("tckh-ghi", { Nam: st.d.Nam, Lenh: lenh, DanhSach: du ? JSON.stringify(du) : null }).done(function (d) {
                st.d = d; st.doi = false; st.sua = !!d.CoSua && d.TrangThai === "NHAP"; veTat(); bao(true, ok);
            }).fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
        }
        function goiLuu() { return { CauHinh: st.d.CauHinh, NS: (st.d.NS || []).map(function (r) { var x = $.extend({}, r); delete x._i; return x; }), VH: st.d.VH, GhiChu: st.d.GhiChu || null }; }
        function lyDo(tieu, cb) {
            var $n = hop(tieu, "<label style='display:block;font-weight:600'>Lý do <textarea data-lydo style='width:100%;min-height:80px;border:1px solid var(--border-color,#dfe3ea);border-radius:8px;padding:8px' maxlength='500'></textarea></label>",
                "<button type='button' class='btn btn-light border' data-dong>Huỷ</button><button type='button' class='btn btn-primary' data-ok>Đồng ý</button>");
            $n.find("[data-lydo]").trigger("focus");
            $n.on("click", "[data-ok]", function () { var v = $.trim($n.find("[data-lydo]").val()); if (!v) { bao(false, "Nhập lý do."); return; } $n.remove(); cb(v); });
        }
        function suaXong() { st.doi = true; $h.find(".tkh-loc .tkh-tt.trinh").length || $h.find(".tkh-loc").append("<span class='tkh-tt trinh'>Có thay đổi chưa lưu</span>"); var y = $(w).scrollTop(); el("than"); $h.find(".tkh-kpi").first().replaceWith(veKpi(tongHop(st.d))); veThan(); $(w).scrollTop(y); }

        $h.off(".tkh")
            .on("click.tkh", "[data-tab]", function () { st.tab = this.getAttribute("data-tab"); $h.find("[data-tab]").removeClass("on").attr("aria-selected", false); $(this).addClass("on").attr("aria-selected", true); veThan(); })
            .on("click.tkh", "[data-nhom]", function () { st.nhom = this.getAttribute("data-nhom"); veThan(); })
            .on("click.tkh", "[data-phu]", function () { st.phu = this.getAttribute("data-phu"); veThan(); })
            .on("change.tkh", "[data-k='nam']", function () { if (st.doi && !w.confirm("Có thay đổi chưa lưu — bỏ và chuyển năm?")) { this.value = st.d.Nam; return; } st.nam = +this.value; nap(); })
            .on("change.tkh", "tr[data-i] [data-f]", function () {
                var r = st.d.NS[+$(this).closest("tr").attr("data-i")], f = this.getAttribute("data-f");
                if (f === "TuDongCom") r[f] = this.checked; else if (f === "HoTen") r[f] = $.trim(this.value);
                else if (f === "TuThang" || f === "DenThang") { r[f] = +this.value; if ((r.TuThang || 1) > (r.DenThang || 12)) { if (f === "TuThang") r.DenThang = r.TuThang; else r.TuThang = r.DenThang; } }
                else r[f] = Math.max(0, so(this.value));
                suaXong();
            })
            .on("click.tkh", "[data-k='xoans']", function () { var i = +$(this).closest("tr").attr("data-i"), r = st.d.NS[i]; if (w.confirm("Bỏ «" + r.HoTen + "» khỏi kế hoạch năm " + st.d.Nam + "?")) { st.d.NS.splice(i, 1); suaXong(); } })
            .on("click.tkh", "[data-k='themns']", function () { var g = st.nhom === "TH" ? "NS01" : st.nhom, ch = st.d.CauHinh || {}; st.d.NS.push({ NhanSuId: null, Ma: "", HoTen: "", Nhom: g, PhongBan: "", NgayVao: null, ThamNien0: 0, Luong: 0, ComNgay: g === "NS01" ? bac(ch, 0) : 0, TuDongCom: true, XangXe: 0, BH: 0, ChuyenCan: g === "NS01" ? (+ch.ChuyenCan || 0) : 0, Khac: 0, TuThang: 1, DenThang: 12 }); suaXong(); $h.find("tr[data-i] [data-f='HoTen']").last().trigger("focus"); })
            .on("click.tkh", "[data-k='apdm']", function () { var ch = st.d.CauHinh || {}, n = 0; (st.d.NS || []).forEach(function (r) { if (st.nhom !== "TH" && r.Nhom !== st.nhom) return; if (+r.ComNgay > 0) { var m = bac(ch, +r.ThamNien0 || 0); if (m && m !== +r.ComNgay) { r.ComNgay = m; n++; } r.TuDongCom = true; } }); suaXong(); bao(true, "Đã áp định mức ăn trưa theo thâm niên: " + n + " người đổi mức."); })
            .on("change.tkh", "tr[data-v] [data-vf]", function () { st.d.VH[+$(this).closest("tr").attr("data-v")].Ten = $.trim(this.value); st.doi = true; })
            .on("change.tkh", "tr[data-v] [data-vm]", function () { var v = st.d.VH[+$(this).closest("tr").attr("data-v")]; v.T = v.T || [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]; v.T[+this.getAttribute("data-vm")] = Math.max(0, so(this.value)); suaXong(); })
            .on("change.tkh", "tr[data-v] [data-vdeu]", function () { var v = st.d.VH[+$(this).closest("tr").attr("data-v")], x = Math.max(0, so(this.value)); v.T = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0].map(function () { return x; }); suaXong(); })
            .on("click.tkh", "[data-k='xoavh']", function () { var i = +$(this).closest("tr").attr("data-v"); if (w.confirm("Bỏ khoản «" + st.d.VH[i].Ten + "»?")) { st.d.VH.splice(i, 1); suaXong(); } })
            // 14/12 «cơ cấu chi phí = định phí + biến phí» theo bảng tính công ty: thêm 3 khoản định phí mẫu (chỉ thêm khoản chưa có, chưa ghi tới khi «Lưu nháp»)
            .on("click.tkh", "[data-k='vhmau']", function () {
                var ds = st.d.NS || [], them = 0, dien = 0, giu = 0;
                var nguoi = function (m) { return ds.filter(function (r) { return m >= (r.TuThang || 1) && m <= (r.DenThang || 12); }).length; };
                // khoản cùng nghĩa đã có (vd «Trụ sở (thuê văn phòng)»): đang 0 thì điền số mẫu, đã có số thì giữ; chưa có thì thêm
                [[/trụ sở/i, "Trụ sở", function () { return 10000000; }], [/điện/i, "Điện nước", function () { return 7000000; }],
                 [/khấu hao/i, "Khấu hao TSCĐ (2 triệu/người/tháng)", function (m) { return 2000000 * nguoi(m); }]].forEach(function (x) {
                    var T = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(x[2]);
                    var v = (st.d.VH || []).filter(function (v) { return x[0].test(v.Ten || ""); })[0];
                    if (!v) { st.d.VH.push({ Ten: x[1], DVT: "Đồng", T: T }); them++; return; }
                    if ((v.T || []).some(function (t) { return +t > 0; })) { giu++; return; }
                    v.T = T; dien++;
                });
                suaXong();
                bao(true, (them || dien) ? "Định phí mẫu: " + [dien ? "điền " + dien + " khoản có sẵn" : "", them ? "thêm " + them + " khoản" : "", giu ? "giữ " + giu + " khoản đã có số" : ""].filter(Boolean).join(", ") + " — sửa số nếu khác rồi bấm «Lưu nháp»." : "Các khoản định phí đã có số, không đổi.");
            })
            .on("click.tkh", "[data-k='themvh']", function () { st.d.VH.push({ Ten: "Khoản chi mới", DVT: "Đồng", T: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] }); suaXong(); $h.find("tr[data-v] [data-vf]").last().trigger("select"); })
            .on("click.tkh", "[data-k='lay']", function () { if (!w.confirm("Lấy lại danh sách nhân sự + mức lương hiện hành từ phân hệ Lương?\nDanh sách nhân sự đang sửa sẽ được thay (chi phí vận hành giữ nguyên). Chưa ghi cho tới khi bấm «Lưu nháp».")) return; var vh = st.d.VH; goi("tckh-doc", { Nam: st.d.Nam, Lenh: "LAY" }).done(function (d) { st.d.NS = d.NS; st.d.VH = vh; suaXong(); bao(true, "Đã lấy " + d.NS.length + " nhân sự — kiểm tra rồi bấm «Lưu nháp»."); }).fail(function (m) { bao(false, m); }); })
            .on("click.tkh", "[data-k='luu']", function () {
                var thieuTen = (st.d.NS || []).filter(function (r) { return !$.trim(r.HoTen || ""); }).length;
                if (thieuTen) { bao(false, "Có " + thieuTen + " dòng nhân sự chưa nhập họ tên."); return; }
                ghi("LUU", goiLuu(), "Đã lưu nháp kế hoạch năm " + st.d.Nam + ".");
            })
            .on("click.tkh", "[data-k='trinh']", function () { if (st.doi) { bao(false, "Lưu nháp trước khi trình."); return; } if (w.confirm("Trình CEO duyệt kế hoạch chi phí năm " + st.d.Nam + "?")) ghi("TRINH", null, "Đã trình duyệt."); })
            .on("click.tkh", "[data-k='duyet']", function () { if (w.confirm("Duyệt kế hoạch chi phí năm " + st.d.Nam + "? Kế hoạch sẽ khoá sửa.")) ghi("DUYET", null, "Đã duyệt kế hoạch."); })
            .on("click.tkh", "[data-k='tralai']", function () { lyDo("Trả lại kế hoạch", function (v) { ghi("TRALAI", { LyDo: v }, "Đã trả lại."); }); })
            .on("click.tkh", "[data-k='mokhoa']", function () { lyDo("Mở khoá kế hoạch để điều chỉnh", function (v) { ghi("MOKHOA", { LyDo: v }, "Đã mở khoá — kế hoạch về Dự thảo."); }); })
            .on("click.tkh", "[data-k='in']", function () { w.print(); })
            .on("click.tkh", "[data-k='xuat']", xuat)
            .on("click.tkh", "[data-k='caidat']", caiDat)
            .on("click.tkh", "[data-k='ls']", lichSu);

        function caiDat() {
            var ch = st.d.CauHinh || {}, sua = st.sua;
            var $n = hop("Cài đặt kế hoạch năm " + st.d.Nam,
                "<label style='font-weight:600'>Số ngày công tính ăn trưa / tháng <input type='text' inputmode='decimal' data-sn value='" + (ch.SoNgay || 22) + "'" + (sua ? "" : " disabled") + " style='min-height:41px;border:1px solid var(--border-color,#dfe3ea);border-radius:8px;padding:0 8px;width:120px;margin-left:8px'></label>" +
                "<h3 style='font-size:15px;margin:12px 0 6px'>Ăn trưa theo thâm niên (Quy chế chi tiêu nội bộ)</h3><table class='tkh-bang'><thead><tr><th>Từ tháng thâm niên thứ</th><th>Mức/ngày (đồng)</th>" + (sua ? "<th></th>" : "") + "</tr></thead><tbody data-bac>" +
                (ch.ComTrua || []).map(function (x) { return dongBac(x, sua); }).join("") + "</tbody></table>" + (sua ? "<button type='button' class='btn btn-light border' data-thembac style='margin-top:8px'><i class='fas fa-plus'></i> Thêm bậc</button>" : "") +
                "<p class='mo' style='margin-top:10px'>Mặc định theo Quy chế: 12 tháng đầu 50.000 · 12 tháng tiếp 80.000 · từ năm 3 100.000 · từ năm 5 200.000 · từ năm 9 300.000. LTTV hiện hành " + n0((st.d.CauHinhHienHanh || {}).LTTV) + " đ; BH công ty " + pt((st.d.CauHinhHienHanh || {}).TyLeBhDv) + ".</p>",
                sua ? "<button type='button' class='btn btn-light border' data-dong>Huỷ</button><button type='button' class='btn btn-primary' data-ok>Áp dụng</button>" : "<button type='button' class='btn btn-light border' data-dong>Đóng</button>");
            $n.on("click", "[data-thembac]", function () { $n.find("[data-bac]").append(dongBac({ Tu: 0, Muc: 0 }, true)); })
              .on("click", "[data-xoabac]", function () { $(this).closest("tr").remove(); })
              .on("click", "[data-ok]", function () {
                  var b = $n.find("[data-bac] tr").map(function () { return { Tu: Math.round(so($(this).find("[data-tu]").val())), Muc: Math.round(so($(this).find("[data-muc]").val())) }; }).get().filter(function (x) { return x.Muc > 0; }).sort(function (a, c) { return a.Tu - c.Tu; });
                  var sn = so($n.find("[data-sn]").val());
                  if (!b.length || b[0].Tu !== 0) { bao(false, "Cần bậc bắt đầu từ tháng 0."); return; }
                  if (!(sn > 0 && sn <= 31)) { bao(false, "Số ngày công không hợp lệ."); return; }
                  st.d.CauHinh = $.extend({}, ch, { SoNgay: sn, ComTrua: b }); $n.remove(); suaXong(); bao(true, "Đã áp dụng — bấm «Lưu nháp» để ghi.");
              });
        }
        function dongBac(x, sua) { return "<tr><td>" + (sua ? "<input type='text' inputmode='numeric' data-tu value='" + x.Tu + "'>" : x.Tu) + " <span class='mo'>(" + tnChu(x.Tu) + ")</span></td><td>" + (sua ? "<input type='text' inputmode='numeric' data-muc value='" + n0(x.Muc) + "'>" : n0(x.Muc)) + "</td>" + (sua ? "<td class='c'><button type='button' class='btn btn-link p-0' data-xoabac aria-label='Bỏ bậc'><i class='far fa-trash-alt'></i></button></td>" : "") + "</tr>"; }
        function lichSu() {
            var $n = hop("Lịch sử kế hoạch năm " + st.d.Nam, "<div class='tkh-trong'>Đang tải…</div>");
            var TEN = { LUU: "Lưu nháp", PHUCHOI: "Phục hồi", TRINH: "Trình duyệt", DUYET: "Duyệt", TRALAI: "Trả lại", MOKHOA: "Mở khoá" };
            goi("tckh-doc", { Nam: st.d.Nam, Lenh: "LS" }).done(function (l) {
                l = l || [];
                $n.find(".nd").html(l.length ? "<table class='tkh-bang'><thead><tr><th>Lúc</th><th>Thao tác</th><th>Người</th><th>Lý do</th><th></th></tr></thead><tbody>" + l.map(function (x) {
                    return "<tr><td class='c'>" + E(x.Ngay) + "</td><td class='t'>" + (TEN[x.HanhDong] || x.HanhDong) + "</td><td class='t'>" + E(x.Nguoi) + "</td><td class='t'>" + E(x.LyDo || "") + "</td><td>" +
                        (x.PhucHoi && st.sua ? "<button type='button' class='btn btn-light border btn-sm' data-ph='" + x.Id + "' title='Đưa kế hoạch về bản trước lần lưu này (" + x.SoNS + " nhân sự)'>Phục hồi bản trước</button>" : "") + "</td></tr>";
                }).join("") + "</tbody></table>" : "<div class='tkh-trong'>Chưa có lịch sử.</div>");
            }).fail(function (m) { $n.find(".nd").html("<div class='tkh-trong'>" + E(m) + "</div>"); });
            $n.on("click", "[data-ph]", function () { if (!w.confirm("Phục hồi kế hoạch về bản trước lần lưu này? Bản hiện tại vẫn được giữ trong lịch sử.")) return; var id = this.getAttribute("data-ph"); $n.remove(); ghi("PHUCHOI", { LsId: id }, "Đã phục hồi."); });
        }
        function xuat() {
            if (!w.sbXuatSo) { bao(false, "Không xuất được Excel trên trang này."); return; }
            var d = st.d, ch = d.CauHinh || {}, th = tongHop(d), C = function (t, k, r) { return { Ten: t, Kieu: k || "chu", Rong: r || (k === "chu" ? 200 : 110) }; };
            var thg = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
            var tongDong = function (ten, l, dam) { return { O: [ten].concat(l, [l.reduce(function (s, x) { return s + x; }, 0)]), Dam: dam }; };
            var nsSheet = function (g) {
                var l = (d.NS || []).filter(function (r) { return r.Nhom === g; });
                return { Ten: g === "NS01" ? "NS01 cố định" : "NS02 thường xuyên", Cot: [C("STT", "so", 50), C("Họ và tên", "chu", 200), C("Mã NS", "chu", 140), C("Phòng ban", "chu", 160), C("Ngày vào", "ngay"), C("Thâm niên T01 (tháng)", "so"), C(g === "NS01" ? "Lương CB" : "Tiền công khoán", "tien"), C("Ăn trưa/ngày", "tien"), C("Xăng xe", "tien"), C("BH công ty", "tien"), C("Chuyên cần", "tien"), C("Khác", "tien"), C("Từ tháng", "so"), C("Đến tháng", "so")].concat(thg.map(function (m) { return C("T" + m, "tien"); }), [C("Cả năm", "tien")]),
                    Dong: l.map(function (r, i) { var a = thg.map(function (m) { return dongThang(ch, r, m); }); return { O: [i + 1, r.HoTen, r.Ma, r.PhongBan, r.NgayVao, +r.ThamNien0 || 0, r.Luong, r.ComNgay, r.XangXe, r.BH, r.ChuyenCan, r.Khac, r.TuThang, r.DenThang].concat(a, [a.reduce(function (s, x) { return s + x; }, 0)]) }; }) };
            };
            w.sbXuatSo([
                { Ten: "Kế hoạch chung", Cot: [C("Khoản mục", "chu", 260)].concat(thg.map(function (m) { return C("T" + m, "tien"); }), [C("Cả năm", "tien")]),
                  Dong: [tongDong("NS01 — Nhân sự cố định (" + th.sl01 + ")", th.T.NS01), tongDong("NS02 — CTV thường xuyên (" + th.sl02 + ")", th.T.NS02)].concat(th.vhDong.map(function (v) { return tongDong(v.Ten, v.T.map(Number)); }), [tongDong("TỔNG ĐỊNH PHÍ", th.T.TONG, true)]) },
                nsSheet("NS01"), nsSheet("NS02")
            ], "KeHoachChiPhi_" + d.Nam, "Năm " + d.Nam + " · " + (TT[d.TrangThai] || TT[""])[0] + " · đơn vị: đồng");
        }

        nap();
    }
    // 12/12: kế hoạch phòng ban (sb-tc-kehoach-phong.js) dùng chung công thức tháng + giao diện
    w.SBTcKeHoach = { ve: ve, tinh: { bac: bac, comThang: comThang, dongThang: dongThang, thangTang: thangTang }, css: CSS, donut: donut, MAU: MAU };
})(window, window.jQuery);
