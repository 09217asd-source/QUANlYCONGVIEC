/* ===== P&L dự án · Nguồn lực · Nhắc hóa đơn · Server/License — client-render =====
   SBPL.mount(host)  — gọi BE (demo: http://localhost:7301/api/), SP sp_DUAN_* trên DB.
   Mức xem (w.SB_PL_MUCXEM): 0 chỉ giờ công · 1 + doanh thu/chi phí ngoài lương · 2 đầy đủ.
   Lưu ý: BE thật phải tự suy ra mức xem từ quyền người đăng nhập (không tin giá trị client). */
(function (w, d) {
    "use strict";
    // App thật: trang đặt window.SBPL_BE = "/ChiPhiDuAn/LaiLoApi/" (FE → BE, kiểm quyền). Không đặt → BE demo.
    var BE = (w.SBPL_BE || w.SBDT_BE || "http://localhost:7301/api/");
    var LOAI_CP = { 1: "Server/Cloud", 2: "License", 3: "SaaS/Công cụ", 9: "Khác" };
    var CHUKY = { 0: "Một lần", 1: "Hằng tháng", 3: "Hằng quý", 6: "6 tháng", 12: "Hằng năm" };
    var ST = {
        "Bench/Rảnh": "var(--pl-warn)", "Còn năng lực": "var(--pl-info)",
        "Đầy tải": "var(--pl-ok)", "Quá tải": "var(--pl-bad)"
    };

    /* ---------- tiện ích ---------- */
    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]; }); }
    function num(n) { return Number(n) || 0; }
    function money(n) { return Math.round(num(n)).toLocaleString("vi-VN"); }
    function short(n) {
        var v = num(n), a = Math.abs(v), s = v < 0 ? "−" : "";
        if (a >= 1e9) return s + (a / 1e9).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " tỷ";
        if (a >= 1e6) return s + (a / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " tr";
        return s + Math.round(a).toLocaleString("vi-VN");
    }
    function hrs(n) { return num(n).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "h"; }
    function dmy(s) { if (!s) return ""; var x = String(s).substring(0, 10).split("-"); return x.length === 3 ? x[2] + "/" + x[1] + "/" + x[0] : s; }
    function iso(s) { return s ? String(s).substring(0, 10) : ""; }
    function pad(n) { return (n < 10 ? "0" : "") + n; }
    function ym(dt) { return dt.getFullYear() + "-" + pad(dt.getMonth() + 1); }
    function firstDay(v) { return v + "-01"; }
    function lastDay(v) { var p = v.split("-"), t = new Date(+p[0], +p[1], 0); return v + "-" + pad(t.getDate()); }
    function months(a, b) { var out = [], p = a.split("-"), y = +p[0], m = +p[1], q = b.split("-"), y2 = +q[0], m2 = +q[1]; while (y < y2 || (y === y2 && m <= m2)) { out.push({ y: y, m: m }); m++; if (m > 12) { m = 1; y++; } if (out.length > 60) break; } return out; }
    function cls(v) { return num(v) < 0 ? "neg" : (num(v) > 0 ? "pos" : ""); }
    function hidden(v) { return v === null || v === undefined; }
    function lockCell() { return "<span class='lock' title='Ngoài quyền xem'><i class='fas fa-lock'></i></span>"; }
    function mv(v, f) { return hidden(v) ? lockCell() : (f || money)(v); }
    function post(path, body) {
        return fetch(BE + path, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body || {}) })
            .then(function (r) { return r.json(); })
            .then(function (r) { if (r && r.Success === false) throw new Error(r.Message || "Lỗi"); var x = (r && r.Result != null) ? r.Result : r; if (x && x.Status === false) throw new Error(x.Message || "Lỗi"); return x; });
    }
    function ok(m) { if (typeof w.showSuccessNotify === "function") w.showSuccessNotify(m); }
    function err(m) { if (typeof w.showErrorNotify === "function") w.showErrorNotify(m); else alert(m); }
    function ask(msg, yes) { if (typeof w.confirmDialogYesNo === "function") w.confirmDialogYesNo(msg, "Xác nhận", yes, "Đồng ý", "Hủy"); else if (confirm(msg)) yes(); }
    function q(sel, root) { return (root || state.root).querySelector(sel); }
    function qa(sel, root) { return Array.prototype.slice.call((root || state.root).querySelectorAll(sel)); }

    function modal(title, sub, body, foot, wide) {
        var m = d.createElement("div");
        m.className = "sbpl-mask";
        m.innerHTML = "<div class='sbpl-modal" + (wide ? " w" : "") + "' role='dialog' aria-modal='true'>" +
            "<div class='sbpl-modal__h'><div><b>" + esc(title) + "</b>" + (sub ? "<small>" + sub + "</small>" : "") + "</div><button type='button' aria-label='Đóng'>×</button></div>" +
            "<div class='sbpl-modal__b'>" + body + "</div>" + (foot ? "<div class='sbpl-modal__f'>" + foot + "</div>" : "") + "</div>";
        // gắn trong .sbpl để dùng biến màu
        var wrap = d.createElement("div"); wrap.className = "sbpl"; wrap.appendChild(m); d.body.appendChild(wrap);
        function close() { wrap.remove(); d.removeEventListener("keydown", onKey); }
        function onKey(e) { if (e.key === "Escape") close(); }
        d.addEventListener("keydown", onKey);
        m.addEventListener("click", function (e) { if (e.target === m) close(); });
        m.querySelector(".sbpl-modal__h button").addEventListener("click", close);
        return { el: m, close: close };
    }

    var now = new Date();
    var state = {
        root: null, tab: "pl",
        mx: (w.SB_PL_MUCXEM == null ? 2 : +w.SB_PL_MUCXEM),
        tu: now.getFullYear() + "-01", den: ym(now),
        plRows: [], plSort: { k: "ChiPhiLuong", asc: false }, plKw: "", plNhom: "", plDong: {},
        nlMonth: ym(new Date(now.getFullYear(), now.getMonth() - 1, 1)), nlRows: [], nlSt: "", nlKw: "", pbCache: {},
        hdDays: 30
    };

    try { state.plNhom = w.localStorage.getItem("plNhom") || ""; } catch (e) { }
    /* ---------- 04/12/2026: GOM NHÓM danh sách P&L (như «Group by» ClickUp / Jira) — mỗi cách trả [thứ tự, tên]; hàng nhóm bấm để thu / mở ---------- */
    var PL_NHOM = {
        kq: ["Kết quả", function (r) {
            if (hidden(r.LaiLo)) return [9, "Ẩn theo phân quyền"];
            if (!num(r.DoanhThuNghiemThu)) return [3, "Chưa có doanh thu"];
            var v = num(r.LaiLo); return v < 0 ? [0, "Lỗ"] : v === 0 ? [1, "Hòa vốn"] : [2, "Lãi"];
        }],
        bien: ["Biên lợi nhuận", function (r) {
            if (!hidden(r.DoanhThuNghiemThu) && !num(r.DoanhThuNghiemThu)) return [8, "Chưa có doanh thu"];   // biên rỗng vì chưa có doanh thu, không phải bị ẩn
            if (hidden(r.BienLoiNhuan)) return [9, "Ẩn theo phân quyền"];
            var v = num(r.BienLoiNhuan); return v < 0 ? [0, "Biên âm (lỗ)"] : v < 10 ? [1, "Dưới 10%"] : v < 30 ? [2, "Từ 10% đến dưới 30%"] : [3, "Từ 30% trở lên"];
        }],
        chi: ["Khoản chi lớn nhất", function (r) {
            if (hidden(r.ChiPhiLuong)) return [9, "Ẩn theo phân quyền"];
            var a = num(r.ChiPhiLuong), b = num(r.ChiPhiServerLicense), c = num(r.ChiPhiKhac) + num(r.ChiPhiCongTac);
            if (!a && !b && !c) return [3, "Chưa phát sinh chi phí"];
            return a >= b && a >= c ? [0, "Lương phân bổ"] : b >= c ? [1, "Server / License"] : [2, "Chi phí khác + công tác"];
        }]
    };
    function plKhoa(r) { var n = PL_NHOM[state.plNhom]; return n ? n[1](r) : null; }

    /* ---------- khung ---------- */
    function mount(container) {
        state.root = typeof container === "string" ? d.querySelector(container) : container;
        if (!state.root) return;
        state.root.classList.add("sbpl");
        state.root.innerHTML =
            "<div class='sbpl-tabs' role='tablist'>" +
            "<button class='sbpl-tab' data-t='pl'><i class='fas fa-balance-scale'></i>Lãi/Lỗ dự án</button>" +
            "<button class='sbpl-tab' data-t='nl'><i class='fas fa-users'></i>Nguồn lực &amp; Bench</button>" +
            "<button class='sbpl-tab' data-t='hd'><i class='fas fa-file-invoice-dollar'></i>Nhắc hóa đơn <span class='cnt' id='sbplHdCnt'></span></button>" +
            "<button class='sbpl-tab' data-t='dk'><i class='fas fa-server'></i>Server/License</button>" +
            "</div><div id='sbplBody'></div>";
        qa(".sbpl-tab").forEach(function (b) { b.addEventListener("click", function () { show(b.getAttribute("data-t")); }); });
        show(state.tab);
        // đếm nhắc hóa đơn quá hạn cho badge
        post("duan-nhachd", { SoNgay: 7 }).then(function (r) { var n = ((r && r.Data) || []).length; q("#sbplHdCnt").textContent = n ? n : ""; }).catch(function () { });
    }
    function show(t) {
        state.tab = t;
        qa(".sbpl-tab").forEach(function (b) { b.classList.toggle("on", b.getAttribute("data-t") === t); });
        ({ pl: viewPL, nl: viewNL, hd: viewHD, dk: viewDK })[t]();
    }
    function body() { return q("#sbplBody"); }

    /* =================== 1. LÃI / LỖ =================== */
    function viewPL() {
        body().innerHTML =
            "<div class='sbpl-bar'>" +
            "<label>Từ</label><input type='month' class='sbpl-in' id='plTu' value='" + state.tu + "'>" +
            "<label>Đến</label><input type='month' class='sbpl-in' id='plDen' value='" + state.den + "'>" +
            "<div class='sbpl-seg' id='plPreset'><button data-p='m'>Tháng này</button><button data-p='q'>Quý</button><button data-p='y'>Năm nay</button></div>" +
            "<input class='sbpl-in' id='plKw' placeholder='Tìm dự án…' value='" + esc(state.plKw) + "' style='min-width:160px'>" +
            "<label class='sbpl-nhomchon' title='Gom các dự án thành nhóm'><span>Nhóm theo</span><select class='sbpl-in' id='plNhom' aria-label='Nhóm dự án theo'><option value=''>Không nhóm</option>" +
            Object.keys(PL_NHOM).map(function (k) { return "<option value='" + k + "'" + (k === state.plNhom ? " selected" : "") + ">" + PL_NHOM[k][0] + "</option>"; }).join("") + "</select></label>" +
            "<div class='sbpl-sp'></div>" +
            (state.mx >= 2 ? "<button class='sbpl-btn' id='plChot'><i class='fas fa-lock'></i>Chốt phân bổ</button>" : "") +
            "<button class='sbpl-btn' id='plCsv' title='Xuất CSV'><i class='fas fa-file-csv'></i></button>" +
            "</div><div id='plKpi' class='sbpl-kpis'></div><div id='plNote'></div><div id='plList'><div class='sbpl-loading'>Đang tính…</div></div>";
        q("#plTu").addEventListener("change", function () { state.tu = this.value; loadPL(); });
        q("#plDen").addEventListener("change", function () { state.den = this.value; loadPL(); });
        q("#plKw").addEventListener("input", function () { state.plKw = this.value; renderPL(); });
        q("#plNhom").addEventListener("change", function () { state.plNhom = this.value || ""; state.plDong = {}; try { w.localStorage.setItem("plNhom", state.plNhom); } catch (e) { } renderPL(); });
        qa("#plPreset button").forEach(function (b) {
            b.addEventListener("click", function () {
                var p = b.getAttribute("data-p"), y = now.getFullYear(), m = now.getMonth();
                if (p === "m") { state.tu = state.den = ym(now); }
                if (p === "q") { var s = m - m % 3; state.tu = ym(new Date(y, s, 1)); state.den = ym(new Date(y, s + 2, 1)); }
                if (p === "y") { state.tu = y + "-01"; state.den = ym(now); }
                q("#plTu").value = state.tu; q("#plDen").value = state.den; loadPL();
            });
        });
        if (q("#plChot")) q("#plChot").addEventListener("click", openChot);
        q("#plCsv").addEventListener("click", exportCSV);
        loadPL();
    }
    function loadPL() {
        if (state.tu > state.den) { var t = state.tu; state.tu = state.den; state.den = t; q("#plTu").value = state.tu; q("#plDen").value = state.den; }
        q("#plList").innerHTML = "<div class='sbpl-loading'><i class='fas fa-spinner fa-spin'></i> Đang tính phân bổ lương &amp; lãi/lỗ…</div>";
        var seq = state.plSeq = (state.plSeq || 0) + 1;
        post("duan-pl-list", { TuNgay: firstDay(state.tu), DenNgay: lastDay(state.den), MucXem: state.mx }).then(function (r) {
            if (seq !== state.plSeq) return; // bỏ kết quả của lần lọc cũ
            // mức xem do server quyết định theo phân quyền
            if (r && r.MucXem != null) state.mx = +r.MucXem;
            var bc = q("#plChot"); if (bc) bc.style.display = state.mx >= 2 ? "" : "none";
            state.plRows = (r && r.Data) || [];
            renderPL();
        }).catch(function (e) { q("#plList").innerHTML = "<div class='sbpl-empty'><i class='fas fa-exclamation-triangle'></i>Không tải được: " + esc(e.message) + "</div>"; });
    }
    function plFiltered() {
        var kw = (state.plKw || "").toLowerCase().trim(), k = state.plSort.k, asc = state.plSort.asc;
        return state.plRows.filter(function (r) { return !kw || sbCo(((r.MaDuAn || "") + " " + (r.TenDuAn || "")), kw); })
            .sort(function (a, b) { var x = a[k], y = b[k]; if (typeof x === "string" || typeof y === "string") { x = (x || "").toString(); y = (y || "").toString(); return asc ? x.localeCompare(y) : y.localeCompare(x); } x = num(x); y = num(y); return asc ? x - y : y - x; });
    }
    function sum(rows, k) { var s = 0, any = false; rows.forEach(function (r) { if (!hidden(r[k])) { any = true; s += num(r[k]); } }); return any ? s : null; }
    function renderPL() {
        var rows = plFiltered(), mx = state.mx;
        // Gom nhóm: dòng cùng nhóm liền nhau (giữ thứ tự sắp của cột trong nhóm); data-i vẫn trỏ đúng rows[i]
        if (PL_NHOM[state.plNhom]) rows = rows.map(function (x, i) { return [plKhoa(x), i, x]; }).sort(function (a, b) { return a[0][0] - b[0][0] || a[1] - b[1]; }).map(function (z) { return z[2]; });
        var nhomTong = {};
        if (PL_NHOM[state.plNhom]) rows.forEach(function (x) { var g = plKhoa(x)[1], t = nhomTong[g] = nhomTong[g] || { n: 0, gio: 0, dt: 0, ll: 0, llAn: false }; t.n++; t.gio += num(x.SoGioCong); t.dt += num(x.DoanhThuNghiemThu); if (hidden(x.LaiLo)) t.llAn = true; else t.ll += num(x.LaiLo); });
        function dauNhom(x, i, the) {
            if (!PL_NHOM[state.plNhom]) return "";
            var g = plKhoa(x)[1]; if (i > 0 && plKhoa(rows[i - 1])[1] === g) return "";
            var t = nhomTong[g], an = !!state.plDong[g], phu = t.n + " dự án · " + hrs(t.gio) + " · DT " + short(t.dt) + (t.llAn ? "" : " · lãi/lỗ <b class='" + cls(t.ll) + "'>" + short(t.ll) + "</b>");
            return the ? "<div class='sbpl-nhom sbpl-nhom--c' data-nk='" + esc(g) + "' tabindex='0' aria-expanded='" + !an + "'><i class='fas fa-chevron-down' aria-hidden='true'></i><b>" + esc(g) + "</b><span>" + phu + "</span></div>"
                : "<tr class='sbpl-nhom' data-nk='" + esc(g) + "' tabindex='0' aria-expanded='" + !an + "' title='Bấm để thu gọn / mở nhóm'><td colspan='9'><i class='fas fa-chevron-down' aria-hidden='true'></i><b>" + esc(g) + "</b><span>" + phu + "</span></td></tr>";
        }
        function anNhom(x) { return PL_NHOM[state.plNhom] && state.plDong[plKhoa(x)[1]] ? " sbpl-an" : ""; }
        var T = { gio: sum(rows, "SoGioCong"), dt: sum(rows, "DoanhThuNghiemThu"), thu: sum(rows, "ThucThu"), luong: sum(rows, "ChiPhiLuong"), dk: sum(rows, "ChiPhiServerLicense"), khac: sum(rows, "ChiPhiKhac"), ct: sum(rows, "ChiPhiCongTac"), ll: sum(rows, "LaiLo") };
        var tongCP = (mx >= 2) ? num(T.luong) + num(T.dk) + num(T.khac) + num(T.ct) : null;
        var bien = (mx >= 2 && num(T.dt) !== 0) ? (num(T.ll) / num(T.dt) * 100) : null;
        function kpi(icon, label, val, sub, color, fmt) {
            return "<div class='sbpl-kpi' style='--k:" + color + "'><span><i class='fas " + icon + "'></i>" + label + "</span><b class='num " + (fmt === "ll" ? cls(val) : "") + "'>" +
                (hidden(val) ? (fmt === "%" && state.mx >= 2 ? "<span class='mut'>—</span>" : lockCell()) : (fmt === "h" ? hrs(val) : (fmt === "%" ? val.toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%" : short(val)))) + "</b><small>" + (sub || "&nbsp;") + "</small></div>";
        }
        q("#plKpi").innerHTML =
            kpi("fa-hand-holding-usd", "Doanh thu nghiệm thu", T.dt, hidden(T.thu) ? "" : "Thực thu " + short(T.thu), "var(--pl-ok)") +
            kpi("fa-user-clock", "Chi phí lương phân bổ", T.luong, hrs(T.gio) + " giờ công", "var(--pl-c1)") +
            kpi("fa-server", "Server / License", T.dk, "", "var(--pl-c2)") +
            kpi("fa-receipt", "Chi phí khác", hidden(T.khac) ? T.khac : num(T.khac) + num(T.ct), hidden(T.khac) ? "" : "Thực chi " + short(T.khac) + " · Công tác " + short(T.ct), "var(--pl-c3)") +
            kpi("fa-balance-scale", "Lãi / Lỗ", T.ll, hidden(tongCP) ? "" : "Tổng chi phí " + short(tongCP), num(T.ll) < 0 ? "var(--pl-bad)" : "var(--pl-ok)", "ll") +
            kpi("fa-percent", "Biên lợi nhuận", bien, rows.length + " dự án", "var(--pl-info)", "%");

        var note = "";
        if (mx >= 1 && num(T.dt) === 0 && rows.length)
            note += "<div class='sbpl-note'><i class='fas fa-info-circle'></i><div><b>Chưa có doanh thu nghiệm thu trong kỳ.</b> Lãi/lỗ hiện chỉ phản ánh chi phí. Nhập đợt thanh toán có <i>ngày thực tế / ngày nghiệm thu</i> ở tab <b>Đấu thầu &amp; HĐ</b> để ghi nhận doanh thu.</div></div>";
        if (mx < 2) note += "<div class='sbpl-note sbpl-note--i'><i class='fas fa-lock'></i><div>Bạn đang xem ở mức giới hạn: chi phí lương, lãi/lỗ và biên lợi nhuận được ẩn theo phân quyền.</div></div>";
        q("#plNote").innerHTML = note;

        if (!rows.length) { q("#plList").innerHTML = "<div class='sbpl-empty'><i class='fas fa-folder-open'></i>Không có dự án phát sinh giờ công, doanh thu hoặc chi phí trong kỳ.</div>"; return; }
        var cols = [["MaDuAn", "Dự án"], ["SoGioCong", "Giờ công"], ["DoanhThuNghiemThu", "Doanh thu NT"], ["ChiPhiLuong", "Lương phân bổ"], ["ChiPhiServerLicense", "Server/License"], ["ChiPhiKhac", "Chi phí khác"], ["ChiPhiCongTac", "Công tác phí"], ["LaiLo", "Lãi/Lỗ"], ["BienLoiNhuan", "Biên"]];
        var th = cols.map(function (c) { var s = state.plSort.k === c[0]; return "<th data-k='" + c[0] + "' class='" + (s ? "s" + (state.plSort.asc ? " asc" : "") : "") + "'>" + c[1] + "</th>"; }).join("");
        var tr = rows.map(function (r, i) {
            return dauNhom(r, i) + "<tr data-i='" + i + "'" + (anNhom(r) ? " class='sbpl-an'" : "") + "><td>" + pjCell(r) + "</td>" +
                "<td class='num'>" + hrs(r.SoGioCong) + "<div class='mut' style='font-size:11px'>" + (r.SoNhanSu || 0) + " người</div></td>" +
                "<td class='num'>" + mv(r.DoanhThuNghiemThu) + "</td>" +
                "<td class='num'>" + mv(r.ChiPhiLuong) + (num(r.LuongGiamTru) ? "<div class='mut' style='font-size:11px' title='Đã trừ nhắc nhở chấm công đã thu (trừ vào thưởng / khấu trừ kỳ lương sau), chia theo tỷ lệ lương phân bổ tháng đó'>−" + short(r.LuongGiamTru) + " nhắc nhở</div>" : "") + "</td>" +   // 10/12: giảm trừ nhắc nhở
                "<td class='num'>" + mv(r.ChiPhiServerLicense) + "</td>" +
                "<td class='num'>" + mv(r.ChiPhiKhac) + "</td>" +
                "<td class='num'>" + mv(r.ChiPhiCongTac) + "</td>" +
                "<td class='num " + cls(r.LaiLo) + "'><b>" + mv(r.LaiLo) + "</b></td>" +
                "<td>" + margin(r.BienLoiNhuan) + "</td></tr>";
        }).join("");
        var ft = "<tr><td>Tổng " + rows.length + " dự án</td><td class='num'>" + hrs(T.gio) + "</td><td class='num'>" + mv(T.dt) + "</td><td class='num'>" + mv(T.luong) + "</td><td class='num'>" + mv(T.dk) + "</td><td class='num'>" + mv(T.khac) + "</td><td class='num'>" + mv(T.ct) + "</td><td class='num " + cls(T.ll) + "'>" + mv(T.ll) + "</td><td>" + margin(bien) + "</td></tr>";
        var cards = rows.map(function (r, i) {
            return dauNhom(r, i, true) + "<div class='sbpl-card" + anNhom(r) + "' data-i='" + i + "'><div class='sbpl-card__h'>" + pjCell(r) + "<div class='num " + cls(r.LaiLo) + "' style='font-weight:800'>" + (hidden(r.LaiLo) ? lockCell() : short(r.LaiLo)) + "</div></div>" +
                "<div class='sbpl-card__g'><div><span>Giờ công</span><b>" + hrs(r.SoGioCong) + "</b></div><div><span>Doanh thu</span><b>" + (hidden(r.DoanhThuNghiemThu) ? lockCell() : short(r.DoanhThuNghiemThu)) + "</b></div>" +
                "<div><span>Lương</span><b>" + (hidden(r.ChiPhiLuong) ? lockCell() : short(r.ChiPhiLuong)) + "</b></div><div><span>Server/Lic.</span><b>" + (hidden(r.ChiPhiServerLicense) ? lockCell() : short(r.ChiPhiServerLicense)) + "</b></div>" +
                "<div><span>Khác + công tác</span><b>" + (hidden(r.ChiPhiKhac) ? lockCell() : short(num(r.ChiPhiKhac) + num(r.ChiPhiCongTac))) + "</b></div><div><span>Biên</span><b>" + margin(r.BienLoiNhuan) + "</b></div></div></div>";
        }).join("");
        q("#plList").innerHTML =
            "<div class='sbpl-leg'><span><i style='background:var(--pl-c1)'></i>Lương phân bổ</span><span><i style='background:var(--pl-c2)'></i>Server/License</span><span><i style='background:var(--pl-c3)'></i>Khác + công tác phí</span><span class='mut'>· Bấm vào dự án để xem chi phí lương từng người</span></div>" +
            "<div class='sbpl-tw hide-m'><table class='sbpl-t'><thead><tr>" + th + "</tr></thead><tbody>" + tr + "</tbody><tfoot>" + ft + "</tfoot></table></div>" +
            "<div class='sbpl-cards'>" + cards + "</div>";
        qa("#plList th").forEach(function (h) { h.addEventListener("click", function () { var k = h.getAttribute("data-k"); state.plSort = { k: k, asc: state.plSort.k === k ? !state.plSort.asc : (k === "MaDuAn") }; renderPL(); }); });
        qa("#plList [data-i]").forEach(function (t) { t.addEventListener("click", function () { openProject(rows[+t.getAttribute("data-i")]); }); });
        qa("#plList [data-nk]").forEach(function (h) {
            function bat(e) {
                if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return; e.preventDefault();
                var g = h.getAttribute("data-nk"), mo = !!state.plDong[g]; if (mo) delete state.plDong[g]; else state.plDong[g] = 1;
                qa("#plList [data-nk]").forEach(function (x) { if (x.getAttribute("data-nk") === g) x.setAttribute("aria-expanded", mo); });
                qa("#plList [data-i]").forEach(function (x) { if (plKhoa(rows[+x.getAttribute("data-i")])[1] === g) x.classList.toggle("sbpl-an", !mo); });
            }
            h.addEventListener("click", bat); h.addEventListener("keydown", bat);
        });
    }
    function pjCell(r) {
        var a = num(r.ChiPhiLuong), b = num(r.ChiPhiServerLicense), c = num(r.ChiPhiKhac) + num(r.ChiPhiCongTac), t = a + b + c;
        var mix = t > 0 ? "<div class='sbpl-mix'><i style='width:" + (a / t * 100) + "%;background:var(--pl-c1)'></i><i style='width:" + (b / t * 100) + "%;background:var(--pl-c2)'></i><i style='width:" + (c / t * 100) + "%;background:var(--pl-c3)'></i></div>" : "";
        return "<div class='sbpl-pj'><b>" + esc(r.MaDuAn || "(không mã)") + "</b><small title='" + esc(r.TenDuAn) + "'>" + esc((r.TenDuAn || "").trim()) + "</small>" + mix + "</div>";
    }
    function margin(v) { if (hidden(v)) return state.mx >= 2 ? "<span class='mut'>—</span>" : lockCell(); return "<span class='sbpl-mg " + cls(v) + "'>" + num(v).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%</span>"; }

    function openProject(r) {
        var md = modal((r.MaDuAn || "") + " — Chi phí lương theo giờ công", esc((r.TenDuAn || "").trim()) + " · " + state.tu.split("-").reverse().join("/") + " → " + state.den.split("-").reverse().join("/"),
            "<div class='sbpl-loading'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div>", "", true);
        var b = md.el.querySelector(".sbpl-modal__b");
        var head = "<div class='sbpl-kpis' style='grid-template-columns:repeat(4,minmax(0,1fr))'>" +
            "<div class='sbpl-kpi' style='--k:var(--pl-ok)'><span>Doanh thu NT</span><b class='num'>" + (hidden(r.DoanhThuNghiemThu) ? lockCell() : short(r.DoanhThuNghiemThu)) + "</b></div>" +
            "<div class='sbpl-kpi' style='--k:var(--pl-c1)'><span>Lương phân bổ</span><b class='num'>" + (hidden(r.ChiPhiLuong) ? lockCell() : short(r.ChiPhiLuong)) + "</b><small>" + hrs(r.SoGioCong) + (num(r.LuongGiamTru) ? " · đã trừ " + short(r.LuongGiamTru) + " nhắc nhở" : "") + "</small></div>" +
            "<div class='sbpl-kpi' style='--k:var(--pl-c2)'><span>Server + khác</span><b class='num'>" + (hidden(r.ChiPhiKhac) ? lockCell() : short(num(r.ChiPhiServerLicense) + num(r.ChiPhiKhac) + num(r.ChiPhiCongTac))) + "</b></div>" +
            "<div class='sbpl-kpi' style='--k:" + (num(r.LaiLo) < 0 ? "var(--pl-bad)" : "var(--pl-ok)") + "'><span>Lãi / Lỗ</span><b class='num " + cls(r.LaiLo) + "'>" + (hidden(r.LaiLo) ? lockCell() : short(r.LaiLo)) + "</b><small>" + (hidden(r.BienLoiNhuan) ? "" : "Biên " + num(r.BienLoiNhuan) + "%") + "</small></div></div>";
        if (state.mx < 2) { b.innerHTML = head + "<div class='sbpl-note sbpl-note--i'><i class='fas fa-lock'></i><div>Chi tiết lương từng người chỉ hiển thị cho người có quyền xem lương.</div></div>"; return; }
        post("duan-pl-list", { TuNgay: firstDay(state.tu), DenNgay: lastDay(state.den), DuAnId: r.DuAnId, MucXem: state.mx }).then(function (x) {
            var ct = (x && x.ChiTiet) || [], ms = months(state.tu, state.den), showM = ms.length > 1 && ms.length <= 6;
            var by = {}; ct.forEach(function (c) { var k = c.NhanSuId || c.HoTen; var p = by[k] = by[k] || { ten: c.HoTen || "(chưa khớp nhân sự)", gio: 0, cp: 0, m: {} }; p.gio += num(c.SoGio); p.cp += num(c.ChiPhiPhanBo); var mk = c.Nam + "-" + c.Thang; p.m[mk] = (p.m[mk] || 0) + num(c.ChiPhiPhanBo); });
            var list = Object.keys(by).map(function (k) { return by[k]; }).sort(function (a, b) { return b.cp - a.cp; });
            if (!list.length) { b.innerHTML = head + "<div class='sbpl-empty'><i class='fas fa-user-clock'></i>Chưa có giờ công trên dự án trong kỳ.</div>"; return; }
            var tg = 0, tc = 0; list.forEach(function (p) { tg += p.gio; tc += p.cp; });
            var mh = showM ? ms.map(function (m) { return "<th>T" + m.m + "/" + String(m.y).slice(2) + "</th>"; }).join("") : "";
            var rowsH = list.map(function (p) {
                var flag = p.cp === 0 && p.gio > 0 ? " <span class='sbpl-st' style='--c:var(--pl-warn)' title='Có giờ công nhưng chưa có dữ liệu lương tháng → chi phí 0'>thiếu lương</span>" : "";
                return "<tr><td>" + esc(p.ten) + flag + "</td><td class='num'>" + hrs(p.gio) + "</td><td class='num'>" + (p.gio ? money(p.cp / p.gio) : "—") + "</td>" +
                    (showM ? ms.map(function (m) { var v = p.m[m.y + "-" + m.m]; return "<td class='num'>" + (v ? short(v) : "<span class='mut'>·</span>") + "</td>"; }).join("") : "") +
                    "<td class='num'><b>" + money(p.cp) + "</b></td></tr>";
            }).join("");
            b.innerHTML = head +
                "<div class='sbpl-note sbpl-note--i'><i class='fas fa-calculator'></i><div>Chi phí = <b>giờ công trên dự án × đơn giá giờ</b> của từng người trong tháng (đơn giá = tổng thu nhập + BH công ty đóng, chia cho giờ chuẩn hoặc tổng giờ thực tế nếu lớn hơn).</div></div>" +
                "<div class='sbpl-tw'><table class='sbpl-t'><thead><tr><th>Nhân sự</th><th>Giờ</th><th>Đơn giá/giờ</th>" + mh + "<th>Chi phí</th></tr></thead><tbody>" + rowsH + "</tbody>" +
                "<tfoot><tr><td>" + list.length + " người</td><td class='num'>" + hrs(tg) + "</td><td class='num'>" + (tg ? money(tc / tg) : "") + "</td>" + (showM ? ms.map(function () { return "<td></td>"; }).join("") : "") + "<td class='num'>" + money(tc) + "</td></tr></tfoot></table></div>";
            qa(".sbpl-t tbody tr", b).forEach(function (t) { t.style.cursor = "default"; });
        }).catch(function (e) { b.innerHTML = head + "<div class='sbpl-empty'>" + esc(e.message) + "</div>"; });
    }

    function openChot() {
        var ms = months(state.tu, state.den);
        var md = modal("Chốt phân bổ chi phí lương", "Lưu kết quả phân bổ theo tháng để số liệu P&L không đổi khi dữ liệu nguồn thay đổi", "<div class='sbpl-loading'>Đang tải…</div>", "<button class='sbpl-btn' data-x>Đóng</button>");
        md.el.querySelector("[data-x]").addEventListener("click", md.close);
        var b = md.el.querySelector(".sbpl-modal__b");
        function load() {
            post("duan-pl-trangthai", {}).then(function (st) {
                var map = {}; (st || []).forEach(function (s) { map[s.Nam + "-" + s.Thang] = s; });
                b.innerHTML = "<div class='sbpl-note sbpl-note--i'><i class='fas fa-info-circle'></i><div>Quy trình mỗi tháng: <b>tính &amp; chốt lương → Chốt phân bổ → Khóa</b>. Tháng chưa chốt vẫn được tính trực tiếp khi xem P&amp;L. Tháng đã khóa không thể ghi đè.</div></div>" +
                    ms.map(function (m) {
                        var s = map[m.y + "-" + m.m], k = s && s.IsKhoa;
                        var badge = !s ? "<span class='sbpl-st' style='--c:var(--pl-mut)'>Chưa chốt</span>" : (k ? "<span class='sbpl-st' style='--c:var(--pl-ok)'><i class='fas fa-lock'></i> Đã khóa</span>" : "<span class='sbpl-st' style='--c:var(--pl-info)'>Đã chốt " + dmy(s.NgayChot) + "</span>");
                        return "<div class='sbpl-mrow'><b>T" + m.m + "/" + m.y + "</b>" + badge + "<div class='sbpl-sp'></div>" +
                            (k ? "<button class='sbpl-btn sbpl-btn--sm' data-a='mo' data-y='" + m.y + "' data-m='" + m.m + "'><i class='fas fa-lock-open'></i>Mở khóa</button>"
                               : "<button class='sbpl-btn sbpl-btn--sm' data-a='chot' data-y='" + m.y + "' data-m='" + m.m + "'>" + (s ? "Chốt lại" : "Chốt") + "</button>" +
                                 "<button class='sbpl-btn sbpl-btn--sm sbpl-btn--p' data-a='khoa' data-y='" + m.y + "' data-m='" + m.m + "'><i class='fas fa-lock'></i>Chốt &amp; khóa</button>") + "</div>";
                    }).join("");
                qa("[data-a]", b).forEach(function (x) {
                    x.addEventListener("click", function () {
                        var a = x.getAttribute("data-a"), y = +x.getAttribute("data-y"), m = +x.getAttribute("data-m");
                        var msg = a === "mo" ? "Mở khóa phân bổ T" + m + "/" + y + "?" : (a === "khoa" ? "Chốt và KHÓA phân bổ lương T" + m + "/" + y + "? Sau khi khóa, số liệu tháng này không bị ghi đè." : "Chốt (lưu) phân bổ lương T" + m + "/" + y + "?");
                        ask(msg, function () {
                            x.disabled = true;
                            post(a === "mo" ? "duan-pl-mokhoa" : "duan-pl-chot", { Nam: y, Thang: m, Khoa: a === "khoa" ? 1 : 0 })
                                .then(function () { ok("Đã cập nhật T" + m + "/" + y); load(); loadPL(); })
                                .catch(function (e) { err(e.message); x.disabled = false; });
                        });
                    });
                });
            }).catch(function (e) { b.innerHTML = "<div class='sbpl-empty'>" + esc(e.message) + "</div>"; });
        }
        load();
    }

    function exportCSV() {
        var rows = plFiltered(), h = ["Mã dự án", "Tên dự án", "Giờ công", "Số nhân sự", "Doanh thu NT", "Thực thu", "Chi phí lương", "Server/License", "Chi phí khác", "Tổng chi phí", "Lãi/Lỗ", "Biên LN %"];
        var k = ["MaDuAn", "TenDuAn", "SoGioCong", "SoNhanSu", "DoanhThuNghiemThu", "ThucThu", "ChiPhiLuong", "ChiPhiServerLicense", "ChiPhiKhac", "ChiPhiCongTac", "TongChiPhi", "LaiLo", "BienLoiNhuan"];
        var csv = [h.join(",")].concat(rows.map(function (r) { return k.map(function (c) { var v = r[c]; v = v == null ? "" : String(v).trim(); return /[",\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; }).join(","); })).join("\r\n");
        var a = d.createElement("a"); a.href = URL.createObjectURL(new Blob(["﻿" + csv], { type: "text/csv;charset=utf-8" }));
        a.download = "PL_DuAn_" + state.tu + "_" + state.den + ".csv"; d.body.appendChild(a); a.click(); a.remove();
    }

    /* =================== 2. NGUỒN LỰC & BENCH =================== */
    function viewNL() {
        body().innerHTML =
            "<div class='sbpl-bar'><label>Tháng</label><input type='month' class='sbpl-in' id='nlM' value='" + state.nlMonth + "'>" +
            "<input class='sbpl-in' id='nlKw' placeholder='Tìm tên / dự án / kỹ năng…' value='" + esc(state.nlKw) + "' style='min-width:220px'>" +
            "<div class='sbpl-sp'></div><div class='sbpl-chips' id='nlChips'></div></div>" +
            "<div id='nlKpi' class='sbpl-kpis' style='grid-template-columns:repeat(4,minmax(0,1fr))'></div><div id='nlList'><div class='sbpl-loading'>Đang tải…</div></div>";
        q("#nlM").addEventListener("change", function () { state.nlMonth = this.value; loadNL(); });
        q("#nlKw").addEventListener("input", function () { state.nlKw = this.value; renderNL(); });
        loadNL();
    }
    function loadNL() {
        var p = state.nlMonth.split("-");
        q("#nlList").innerHTML = "<div class='sbpl-loading'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div>";
        var seq = state.nlSeq = (state.nlSeq || 0) + 1;
        post("duan-nguonluc", { Nam: +p[0], Thang: +p[1] }).then(function (r) { if (seq !== state.nlSeq) return; state.nlRows = (r && r.Data) || []; renderNL(); })
            .catch(function (e) { q("#nlList").innerHTML = "<div class='sbpl-empty'>" + esc(e.message) + "</div>"; });
    }
    function renderNL() {
        var all = state.nlRows, cnt = {};
        all.forEach(function (r) { cnt[r.TrangThai] = (cnt[r.TrangThai] || 0) + 1; });
        q("#nlChips").innerHTML = "<button class='sbpl-chip" + (state.nlSt ? "" : " on") + "' data-s=''>Tất cả<b>" + all.length + "</b></button>" +
            Object.keys(ST).map(function (s) { return "<button class='sbpl-chip" + (state.nlSt === s ? " on" : "") + "' style='--c:" + ST[s] + "' data-s='" + s + "'>" + s + "<b>" + (cnt[s] || 0) + "</b></button>"; }).join("");
        qa("#nlChips button").forEach(function (b) { b.addEventListener("click", function () { state.nlSt = b.getAttribute("data-s"); renderNL(); }); });
        var kw = (state.nlKw || "").toLowerCase().trim();
        var rows = all.filter(function (r) { return (!state.nlSt || r.TrangThai === state.nlSt) && (!kw || sbCo([r.HoTen, r.TenChucVu, r.CacDuAn, r.KyNang].join(" "), kw)); });
        var gDA = 0, gChuan = 0; all.forEach(function (r) { gDA += num(r.GioDuAn); gChuan += num(r.GioChuan); });
        var bench = all.filter(function (r) { return r.TrangThai === "Bench/Rảnh"; }).length;
        function k(icon, l, v, s, c) { return "<div class='sbpl-kpi' style='--k:" + c + "'><span><i class='fas " + icon + "'></i>" + l + "</span><b class='num'>" + v + "</b><small>" + (s || "&nbsp;") + "</small></div>"; }
        q("#nlKpi").innerHTML = k("fa-users", "Nhân sự trong tháng", all.length, "", "var(--pl-pri)") +
            k("fa-tachometer-alt", "Tỷ lệ sử dụng chung", gChuan ? Math.round(gDA / gChuan * 100) + "%" : "—", hrs(gDA) + " / " + hrs(gChuan), "var(--pl-ok)") +
            k("fa-mug-hot", "Đang rảnh (Bench)", bench, "Dưới 30% giờ chuẩn", "var(--pl-warn)") +
            k("fa-fire", "Quá tải", cnt["Quá tải"] || 0, "Trên 110% giờ chuẩn", "var(--pl-bad)");
        if (!rows.length) { q("#nlList").innerHTML = "<div class='sbpl-empty'><i class='fas fa-user-slash'></i>Không có nhân sự phù hợp.</div>"; return; }
        q("#nlList").innerHTML = "<div class='sbpl-grid'>" + rows.map(function (r, i) {
            var c = ST[r.TrangThai] || "var(--pl-mut)", u = num(r.TyLeSuDung), w1 = Math.min(u, 150) / 150 * 100;
            var pj = (r.CacDuAn || "").split(", ").filter(Boolean).slice(0, 6).map(function (t) { return "<span class='sbpl-tag'>" + esc(t) + "</span>"; }).join("");
            var kn = (r.KyNang || "").split(", ").filter(Boolean).slice(0, 4).map(function (t) { return "<span class='sbpl-tag k'>" + esc(t) + "</span>"; }).join("");
            return "<div class='sbpl-ns' data-i='" + i + "'><div class='sbpl-ns__h'><b>" + esc(r.HoTen) + "<small>" + esc(r.TenChucVu || (r.LoaiNhanVienId === 1 ? "Chính thức" : "Cộng tác/khoán")) + "</small></b><span class='sbpl-st' style='--c:" + c + "'>" + esc(r.TrangThai) + "</span></div>" +
                "<div class='sbpl-ut' style='--c:" + c + "'><i style='width:" + w1 + "%'></i><em style='left:" + (100 / 150 * 100) + "%'></em></div>" +
                "<div class='sbpl-ns__m'><span><b>" + u.toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%</b> · " + hrs(r.GioDuAn) + " dự án" + (num(r.GioNoiBo) ? " + " + hrs(r.GioNoiBo) + " nội bộ" : "") + "</span><span>chuẩn " + hrs(r.GioChuan) + "</span></div>" +
                (pj || kn ? "<div class='sbpl-tags'>" + pj + kn + "</div>" : "<div class='sbpl-tags'><span class='mut' style='font-size:11.5px'>Chưa ghi giờ dự án trong tháng</span></div>") + "</div>";
        }).join("") + "</div>";
        qa("#nlList .sbpl-ns").forEach(function (c) { c.addEventListener("click", function () { openPerson(rows[+c.getAttribute("data-i")]); }); });
    }
    function openPerson(r) {
        var p = state.nlMonth.split("-"), key = state.nlMonth;
        var md = modal(r.HoTen, "Phân bổ chi phí lương T" + (+p[1]) + "/" + p[0] + " theo giờ công", "<div class='sbpl-loading'><i class='fas fa-spinner fa-spin'></i> Đang tính…</div>", "");
        var b = md.el.querySelector(".sbpl-modal__b");
        var go = state.pbCache[key] ? Promise.resolve(state.pbCache[key]) : post("duan-pl-phanbo", { Nam: +p[0], Thang: +p[1] }).then(function (x) { return (state.pbCache[key] = (x && x.Data) || []); });
        go.then(function (all) {
            var rows = all.filter(function (x) { return x.NhanSuId === r.NhanSuId; });
            if (!rows.length) { b.innerHTML = "<div class='sbpl-empty'><i class='fas fa-info-circle'></i>Chưa có dữ liệu lương và giờ công tháng này để phân bổ.</div>"; return; }
            var f = rows[0], showMoney = state.mx >= 2;
            var lbl = { DUAN: "", NOIBO: "Việc nội bộ (không gắn dự án)", BENCH: "Không có giờ dự án (Bench)" };
            var tb = rows.sort(function (a, b) { return (a.Loai === "BENCH") - (b.Loai === "BENCH") || num(b.ChiPhiPhanBo) - num(a.ChiPhiPhanBo); }).map(function (x) {
                return "<tr" + (x.Loai === "BENCH" ? " style='color:var(--pl-warn)'" : "") + "><td>" + (x.Loai === "DUAN" ? "<b>" + esc(x.MaDuAn) + "</b> <span class='mut'>" + esc((x.TenDuAn || "").trim().slice(0, 50)) + "</span>" : "<i>" + lbl[x.Loai] + "</i>") + "</td><td class='num'>" + hrs(x.SoGio) + "</td>" +
                    "<td class='num'>" + (showMoney ? money(x.ChiPhiPhanBo) : lockCell()) + "</td></tr>";
            }).join("");
            b.innerHTML = "<div class='sbpl-kpis' style='grid-template-columns:repeat(3,minmax(0,1fr))'>" +
                "<div class='sbpl-kpi'><span>Chi phí tháng</span><b class='num'>" + (showMoney ? short(f.TongChiPhiThang) : lockCell()) + "</b><small>" + (showMoney ? "Lương " + short(f.ChiPhiLuong) + " + BH cty " + short(f.ChiPhiBHCongTy) : "") + "</small></div>" +
                "<div class='sbpl-kpi' style='--k:var(--pl-info)'><span>Giờ thực tế / chuẩn</span><b class='num'>" + hrs(f.TongGioThang) + "</b><small>chuẩn " + hrs(f.GioChuan) + "</small></div>" +
                "<div class='sbpl-kpi' style='--k:var(--pl-ok)'><span>Đơn giá giờ</span><b class='num'>" + (showMoney ? money(f.DonGiaGio) : lockCell()) + "</b><small>" + ({ BANGLUONG: "Theo bảng lương", KHOAN: "Theo lương khoán", KHONG_CO: "Chưa có dữ liệu lương" })[f.NguonChiPhi] + "</small></div></div>" +
                (f.NguonChiPhi === "KHONG_CO" ? "<div class='sbpl-note'><i class='fas fa-exclamation-triangle'></i><div>Người này có giờ công nhưng <b>chưa có lương tháng</b> (bảng lương / lương khoán), nên chi phí đưa vào dự án đang bằng 0.</div></div>" : "") +
                "<div class='sbpl-tw'><table class='sbpl-t'><thead><tr><th>Phân bổ vào</th><th>Giờ</th><th>Chi phí</th></tr></thead><tbody>" + tb + "</tbody></table></div>";
        }).catch(function (e) { b.innerHTML = "<div class='sbpl-empty'>" + esc(e.message) + "</div>"; });
    }

    /* =================== 3. NHẮC HÓA ĐƠN =================== */
    function viewHD() {
        body().innerHTML = "<div class='sbpl-bar'><label>Nhắc trước</label><div class='sbpl-seg' id='hdDays'>" + [7, 30, 90].map(function (n) { return "<button data-n='" + n + "'" + (state.hdDays === n ? " class='on'" : "") + ">" + n + " ngày</button>"; }).join("") + "</div><div class='sbpl-sp'></div></div>" +
            "<div id='hdList'><div class='sbpl-loading'>Đang tải…</div></div>" +
            "<div class='sbpl-h3'><i class='fas fa-calendar-alt'></i>Lịch xuất hóa đơn theo hợp đồng</div><div id='hdHd'><div class='sbpl-loading'>Đang tải…</div></div>";
        qa("#hdDays button").forEach(function (b) { b.addEventListener("click", function () { state.hdDays = +b.getAttribute("data-n"); viewHD(); }); });
        loadHD();
    }
    function loadHD() {
        post("duan-nhachd", { SoNgay: state.hdDays }).then(function (r) {
            var rows = (r && r.Data) || [];
            if (!rows.length) { q("#hdList").innerHTML = "<div class='sbpl-empty'><i class='fas fa-calendar-check'></i>Không có hóa đơn đến hạn trong " + state.hdDays + " ngày tới.<br><span class='mut'>Nhắc lịch lấy từ đợt thanh toán chưa xuất hóa đơn (có ngày dự kiến) và hợp đồng thuê bao có chu kỳ.</span></div>"; return; }
            q("#hdList").innerHTML = rows.map(function (x, i) {
                var late = x.SoNgayConLai < 0, c = late ? "var(--pl-bad)" : (x.SoNgayConLai <= 3 ? "var(--pl-warn)" : "var(--pl-info)");
                return "<div class='sbpl-due' style='--c:" + c + "'><div class='sbpl-due__d'><b>" + Math.abs(x.SoNgayConLai) + "</b><small>" + (late ? "ngày quá hạn" : "ngày nữa") + "</small></div>" +
                    "<div class='sbpl-due__b'><b>" + esc(x.NoiDung) + "</b> <span class='sbpl-st' style='--c:" + c + "'>" + esc(x.TrangThai) + "</span><small>" + esc(x.LoaiLich) + " · " + esc(x.MaDuAn || "") + " · HĐ " + esc(x.SoHopDong || "") + " · hạn " + dmy(x.NgayXuatHoaDon) + "</small></div>" +
                    "<div class='sbpl-due__a'><b class='num'>" + money(x.SoTienNguyenTe) + " " + esc(x.MaTienTe) + "</b>" + (x.MaTienTe !== "VND" ? "<small class='num'>≈ " + money(x.SoTienVND) + " đ</small>" : "") + "</div>" +
                    "<button class='sbpl-btn sbpl-btn--sm sbpl-btn--p' data-i='" + i + "'><i class='fas fa-check'></i>Đã xuất HĐ</button></div>";
            }).join("");
            qa("#hdList [data-i]").forEach(function (b) { b.addEventListener("click", function () { confirmIssued(rows[+b.getAttribute("data-i")]); }); });
        }).catch(function (e) { q("#hdList").innerHTML = "<div class='sbpl-empty'>" + esc(e.message) + "</div>"; });
        post("duan-hd-lich-list", {}).then(function (r) {
            var rows = (r && r.Data) || [];
            if (!rows.length) { q("#hdHd").innerHTML = "<div class='sbpl-empty'><i class='fas fa-file-contract'></i>Chưa có hợp đồng. Tạo hợp đồng ở tab <b>Đấu thầu &amp; HĐ</b>, sau đó đặt tiền tệ và chu kỳ thuê bao tại đây.</div>"; return; }
            q("#hdHd").innerHTML = "<div class='sbpl-tw'><table class='sbpl-t'><thead><tr><th>Hợp đồng</th><th>Giá trị</th><th>Tiền tệ</th><th>Lịch xuất</th><th>Kỳ kế tiếp</th><th></th></tr></thead><tbody>" +
                rows.map(function (h, i) {
                    var lich = h.ChuKyThueBaoThang ? "Thuê bao " + (CHUKY[h.ChuKyThueBaoThang] || h.ChuKyThueBaoThang + " tháng").toLowerCase() + " · " + money(h.GiaTriMoiKy) : (h.SoDot ? "Theo tiến độ (" + h.SoDot + " đợt)" : "<span class='mut'>Chưa đặt</span>");
                    return "<tr><td><div class='sbpl-pj'><b>" + esc(h.SoHopDong || "(chưa số)") + "</b><small>" + esc(h.MaDuAn || "") + " · " + esc(h.TenHopDong || "") + "</small></div></td><td class='num'>" + money(h.GiaTriHopDong) + "</td><td>" + esc(h.MaTienTe || "VND") + "</td><td>" + lich + "</td><td>" + dmy(h.NgayXuatHDKeTiep) + "</td>" +
                        "<td><button class='sbpl-ibtn' data-i='" + i + "' title='Đặt lịch / tiền tệ'><i class='fas fa-pen'></i></button></td></tr>";
                }).join("") + "</tbody></table></div>";
            qa("#hdHd [data-i]").forEach(function (b) { b.addEventListener("click", function () { editLich(rows[+b.getAttribute("data-i")]); }); });
        }).catch(function (e) { q("#hdHd").innerHTML = "<div class='sbpl-empty'>" + esc(e.message) + "</div>"; });
    }
    function confirmIssued(x) {
        var md = modal("Xác nhận đã xuất hóa đơn", esc(x.NoiDung) + " · " + esc(x.MaDuAn || ""),
            "<div class='sbpl-form'><div><label>Số hóa đơn</label><input class='sbpl-in' id='xSo' placeholder='VD: 0000123'></div><div><label>Ngày xuất</label><input type='date' class='sbpl-in' id='xNg' value='" + iso(new Date().toISOString()) + "'></div>" +
            "<div class='full hint'>" + (x.DotThanhToanId ? "Đợt thanh toán sẽ được đánh dấu đã xuất hóa đơn." : "Lịch thuê bao sẽ chuyển sang kỳ kế tiếp.") + "</div></div>",
            "<button class='sbpl-btn' data-x>Hủy</button><button class='sbpl-btn sbpl-btn--p' data-s><i class='fas fa-check'></i>Xác nhận</button>");
        md.el.querySelector("[data-x]").addEventListener("click", md.close);
        md.el.querySelector("[data-s]").addEventListener("click", function () {
            post("duan-nhachd-xacnhan", { DotThanhToanId: x.DotThanhToanId, HopDongId: x.HopDongId, SoHoaDon: q("#xSo", md.el).value, NgayXuat: q("#xNg", md.el).value })
                .then(function () { ok("Đã ghi nhận xuất hóa đơn"); md.close(); loadHD(); }).catch(function (e) { err(e.message); });
        });
    }
    function editLich(h) {
        var md = modal("Lịch xuất hóa đơn & tiền tệ", "HĐ " + esc(h.SoHopDong || "") + " · " + esc(h.MaDuAn || ""),
            "<div class='sbpl-form'>" +
            "<div><label>Tiền tệ</label><input class='sbpl-in' id='lTt' maxlength='3' value='" + esc(h.MaTienTe || "VND") + "'></div>" +
            "<div><label>Tỷ giá cố định (VND)</label><input type='number' step='any' class='sbpl-in' id='lTg' value='" + (h.TyGia || "") + "'><div class='hint'>Để trống → lấy theo bảng tỷ giá</div></div>" +
            "<div><label>Chu kỳ thuê bao</label><select class='sbpl-in' id='lCk'><option value=''>Không (theo tiến độ / đợt)</option>" + [1, 3, 6, 12].map(function (n) { return "<option value='" + n + "'" + (h.ChuKyThueBaoThang == n ? " selected" : "") + ">" + CHUKY[n] + "</option>"; }).join("") + "</select></div>" +
            "<div><label>Giá trị mỗi kỳ (nguyên tệ)</label><input type='number' step='any' class='sbpl-in' id='lGt' value='" + (h.GiaTriMoiKy || "") + "'></div>" +
            "<div><label>Ngày xuất HĐ kế tiếp</label><input type='date' class='sbpl-in' id='lNg' value='" + iso(h.NgayXuatHDKeTiep) + "'><div class='hint'>Để trống → tính từ ngày hiệu lực " + (dmy(h.HieuLuc_TuNgay) || "(chưa có)") + "</div></div>" +
            "</div>",
            "<button class='sbpl-btn' data-x>Hủy</button><button class='sbpl-btn sbpl-btn--p' data-s>Lưu</button>");
        md.el.querySelector("[data-x]").addEventListener("click", md.close);
        md.el.querySelector("[data-s]").addEventListener("click", function () {
            var ck = q("#lCk", md.el).value;
            if (ck && !h.HieuLuc_TuNgay && !q("#lNg", md.el).value) { err("Hợp đồng chưa có ngày hiệu lực — hãy nhập Ngày xuất HĐ kế tiếp."); return; }
            post("duan-hd-lich-save", { Id: h.Id, MaTienTe: q("#lTt", md.el).value, TyGia: q("#lTg", md.el).value, ChuKyThueBaoThang: ck, GiaTriMoiKy: q("#lGt", md.el).value, NgayXuatHDKeTiep: q("#lNg", md.el).value })
                .then(function () { ok("Đã lưu lịch xuất hóa đơn"); md.close(); loadHD(); }).catch(function (e) { err(e.message); });
        });
    }

    /* =================== 4. SERVER / LICENSE =================== */
    var projects = null;
    function loadProjects() { return projects ? Promise.resolve(projects) : post("duan-list-simple", {}).then(function (r) { return (projects = r || []); }); }
    function viewDK() {
        body().innerHTML = "<div class='sbpl-bar'><div class='sbpl-sp'></div><button class='sbpl-btn sbpl-btn--p' id='dkAdd'><i class='fas fa-plus'></i>Thêm chi phí định kỳ</button></div>" +
            "<div class='sbpl-2col'><div id='dkList'><div class='sbpl-loading'>Đang tải…</div></div><div><div class='sbpl-h3' style='margin-top:0'><i class='fas fa-coins'></i>Tỷ giá</div><div id='dkTg'></div></div></div>";
        q("#dkAdd").addEventListener("click", function () { editDK(null); });
        loadDK();
    }
    function loadDK() {
        post("duan-cpdk-list", {}).then(function (r) {
            var rows = (r && r.Data) || [], tg = (r && r.TyGia) || [];
            q("#dkList").innerHTML = !rows.length ? "<div class='sbpl-empty'><i class='fas fa-server'></i>Chưa có chi phí Server/License. Chi phí định kỳ được chia đều theo tháng vào P&amp;L của dự án.</div>" :
                "<div class='sbpl-tw'><table class='sbpl-t'><thead><tr><th>Chi phí</th><th>Số tiền/kỳ</th><th>Chu kỳ</th><th>Hiệu lực</th><th></th></tr></thead><tbody>" + rows.map(function (x, i) {
                    return "<tr><td><div class='sbpl-pj'><b>" + esc(x.TenChiPhi) + "</b><small>" + esc(x.MaDuAn || "") + " · " + (LOAI_CP[x.LoaiChiPhi] || "") + (x.NhaCungCap ? " · " + esc(x.NhaCungCap) : "") + "</small></div></td>" +
                        "<td class='num'>" + money(x.SoTienNguyenTe) + " " + esc(x.MaTienTe) + (x.TyGia ? "<div class='mut' style='font-size:11px'>× " + money(x.TyGia) + "</div>" : "") + "</td><td>" + (CHUKY[x.ChuKyThang] || x.ChuKyThang + " tháng") + "</td>" +
                        "<td>" + dmy(x.TuNgay) + (x.DenNgay ? " → " + dmy(x.DenNgay) : " → nay") + "</td>" +
                        "<td style='white-space:nowrap'><button class='sbpl-ibtn' data-e='" + i + "' title='Sửa'><i class='fas fa-pen'></i></button> <button class='sbpl-ibtn d' data-d='" + i + "' title='Xóa'><i class='fas fa-trash'></i></button></td></tr>";
                }).join("") + "</tbody></table></div>";
            qa("#dkList [data-e]").forEach(function (b) { b.addEventListener("click", function (e) { e.stopPropagation(); editDK(rows[+b.getAttribute("data-e")]); }); });
            qa("#dkList [data-d]").forEach(function (b) {
                b.addEventListener("click", function (e) {
                    e.stopPropagation(); var x = rows[+b.getAttribute("data-d")];
                    ask("Xóa chi phí \"" + x.TenChiPhi + "\"?", function () { post("duan-cpdk-delete", { Id: x.Id }).then(function () { ok("Đã xóa"); loadDK(); }).catch(function (e2) { err(e2.message); }); });
                });
            });
            q("#dkTg").innerHTML = "<div class='sbpl-card'>" + (tg.length ? tg.map(function (t) { return "<div class='sbpl-mrow'><b>" + esc(t.MaTienTe) + "</b><span class='mut'>từ " + dmy(t.NgayApDung) + "</span><div class='sbpl-sp'></div><span class='num'>" + money(t.TyGia) + " đ</span></div>"; }).join("") : "<div class='mut' style='font-size:12px'>Chưa có tỷ giá. VND không cần tỷ giá.</div>") +
                "<div class='sbpl-form' style='margin-top:10px;grid-template-columns:70px 1fr 1fr'><input class='sbpl-in' id='tgMa' placeholder='USD' maxlength='3'><input type='date' class='sbpl-in' id='tgNg' value='" + iso(new Date().toISOString()) + "'><input type='number' step='any' class='sbpl-in' id='tgVal' placeholder='25.400'></div>" +
                "<button class='sbpl-btn sbpl-btn--sm' id='tgAdd' style='margin-top:8px'><i class='fas fa-plus'></i>Thêm tỷ giá</button></div>";
            q("#tgAdd").addEventListener("click", function () {
                var ma = q("#tgMa").value.trim(), v = q("#tgVal").value;
                if (!/^[A-Za-z]{3}$/.test(ma) || !(+v > 0)) { err("Nhập mã tiền tệ 3 ký tự và tỷ giá > 0."); return; }
                post("duan-tygia-save", { MaTienTe: ma, NgayApDung: q("#tgNg").value, TyGia: v }).then(function () { ok("Đã thêm tỷ giá " + ma.toUpperCase()); loadDK(); }).catch(function (e) { err(e.message); });
            });
        }).catch(function (e) { q("#dkList").innerHTML = "<div class='sbpl-empty'>" + esc(e.message) + "</div>"; });
    }
    function editDK(x) {
        x = x || { LoaiChiPhi: 1, MaTienTe: "VND", ChuKyThang: 1, TuNgay: iso(new Date().toISOString()).slice(0, 8) + "01" };
        loadProjects().then(function (pj) {
            var md = modal(x.Id ? "Sửa chi phí định kỳ" : "Thêm chi phí Server/License", "Chia đều theo tháng vào chi phí dự án",
                "<div class='sbpl-form'>" +
                "<div class='full'><label>Dự án *</label><select class='sbpl-in' id='fDa'><option value=''>— Chọn dự án —</option>" + pj.map(function (p) { return "<option value='" + p.Id + "'" + (p.Id === x.DuAnId ? " selected" : "") + ">" + esc((p.MaDuAn ? p.MaDuAn + " · " : "") + (p.TenDuAn || "").trim()) + "</option>"; }).join("") + "</select></div>" +
                "<div><label>Loại</label><select class='sbpl-in' id='fLoai'>" + Object.keys(LOAI_CP).map(function (k) { return "<option value='" + k + "'" + (+k === +x.LoaiChiPhi ? " selected" : "") + ">" + LOAI_CP[k] + "</option>"; }).join("") + "</select></div>" +
                "<div><label>Tên chi phí *</label><input class='sbpl-in' id='fTen' value='" + esc(x.TenChiPhi || "") + "' placeholder='VD: AWS EC2, License DevExpress'></div>" +
                "<div><label>Nhà cung cấp</label><input class='sbpl-in' id='fNcc' value='" + esc(x.NhaCungCap || "") + "'></div>" +
                "<div><label>Chu kỳ</label><select class='sbpl-in' id='fCk'>" + Object.keys(CHUKY).map(function (k) { return "<option value='" + k + "'" + (+k === +x.ChuKyThang ? " selected" : "") + ">" + CHUKY[k] + "</option>"; }).join("") + "</select></div>" +
                "<div><label>Số tiền mỗi kỳ *</label><input type='number' step='any' class='sbpl-in' id='fTien' value='" + (x.SoTienNguyenTe || "") + "'></div>" +
                "<div><label>Tiền tệ</label><input class='sbpl-in' id='fTt' maxlength='3' value='" + esc(x.MaTienTe || "VND") + "'></div>" +
                "<div><label>Tỷ giá cố định</label><input type='number' step='any' class='sbpl-in' id='fTg' value='" + (x.TyGia || "") + "'><div class='hint'>Trống → theo bảng tỷ giá</div></div>" +
                "<div><label>Từ ngày *</label><input type='date' class='sbpl-in' id='fTu' value='" + iso(x.TuNgay) + "'></div>" +
                "<div><label>Đến ngày</label><input type='date' class='sbpl-in' id='fDen' value='" + iso(x.DenNgay) + "'></div>" +
                "<div class='full'><label>Ghi chú</label><input class='sbpl-in' id='fGc' value='" + esc(x.GhiChu || "") + "'></div></div>",
                "<button class='sbpl-btn' data-x>Hủy</button><button class='sbpl-btn sbpl-btn--p' data-s>Lưu</button>");
            md.el.querySelector("[data-x]").addEventListener("click", md.close);
            md.el.querySelector("[data-s]").addEventListener("click", function () {
                var v = function (id) { return q("#" + id, md.el).value; };
                if (!v("fDa") || !v("fTen").trim() || !(+v("fTien") > 0) || !v("fTu")) { err("Nhập đủ Dự án, Tên, Số tiền (> 0) và Từ ngày."); return; }
                if (v("fDen") && v("fDen") < v("fTu")) { err("Đến ngày phải sau Từ ngày."); return; }
                post("duan-cpdk-save", { Id: x.Id, DuAnId: v("fDa"), LoaiChiPhi: v("fLoai"), TenChiPhi: v("fTen").trim(), NhaCungCap: v("fNcc"), ChuKyThang: v("fCk"), SoTienNguyenTe: v("fTien"), MaTienTe: v("fTt") || "VND", TyGia: v("fTg"), TuNgay: v("fTu"), DenNgay: v("fDen"), GhiChu: v("fGc") })
                    .then(function () { ok("Đã lưu chi phí"); md.close(); loadDK(); }).catch(function (e) { err(e.message); });
            });
        });
    }

    w.SBPL = { mount: mount };
})(window, document);
