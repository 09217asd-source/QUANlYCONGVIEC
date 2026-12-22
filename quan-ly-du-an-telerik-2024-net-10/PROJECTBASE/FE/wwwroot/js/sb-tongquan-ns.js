/* 06/12/2026 — Tổng quan nhân sự (/ThongTinNhanSu/TongQuanNhanSu)
   Một lần gọi G3Api "ns-tongquan" (sp_HR_NhanSu_TongQuan) → vẽ:
     Màn 1 (toàn công ty / một đơn vị): thẻ KPI + tab Cơ cấu tổ chức · Hiệu suất · Giờ công & Chấm công · Chi phí · Đào tạo · Biến động.
     Màn 2 (chọn một phòng ban): thẻ KPI + tab Tổng quan · Cơ cấu nhân sự · Vị trí việc làm · Hiệu suất · Giờ công & Chấm công · Chi phí · Đào tạo · Biến động.
   Biểu đồ: Kendo Chart 2021.2.511 (kendo.all đã nạp ở _Layout). Màu theo biến theme. Xuất Excel: kendo.ooxml. */
(function (w, $) {
    "use strict";
    var R = document.getElementById("tqns");
    if (!R || !$ || !w.kendo) return;
    var BE = (R.getAttribute("data-be") || "/").replace(/\/?$/, "/");
    var NOI = document.getElementById("tqnsNoi"), THE = document.getElementById("tqnsThe"), TABS = document.getElementById("tqnsTabs");
    var SEL = document.getElementById("tqnsPhamVi"), THANG = document.getElementById("tqnsThang");
    var st = { d: null, tab: "", loc: { q: "", nhom: "", bd: "" }, ma: 0, dangTai: false };
    var LOAI = { 1: "Chính thức", 2: "Thử việc", 3: "Cộng tác viên", 4: "Tập sự", 5: "Thực tập", 6: "Không trả lương", 7: "Theo ngày", 8: "Khoán tháng", 9: "Thời vụ" };
    var NHOM = [
        { ma: "NS01", ten: "Cố định", bien: "--chart-1", fb: "#4B69BD" },
        { ma: "NS02", ten: "CTV thường xuyên", bien: "--chart-2", fb: "#8A70C1" },
        { ma: "NS03", ten: "Chuyên gia quản lý", bien: "--chart-3", fb: "#50A0AE" },
        { ma: "NS04", ten: "CTV chỉnh lý – Số hoá", bien: "--chart-4", fb: "#354981" },
        { ma: "KHAC", ten: "Chưa phân loại", bien: "--chart-6", fb: "#64748B" }
    ];

    /* ---------- tiện ích ---------- */
    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function n(v) { v = Number(v); return isFinite(v) ? v : 0; }
    function so(v, d) { return n(v).toLocaleString("vi-VN", { minimumFractionDigits: d || 0, maximumFractionDigits: d || 0 }); }
    function gio(v) { var x = n(v); return so(x, Math.abs(x - Math.round(x)) > 0.001 ? 1 : 0); }
    function tr(v) { return so(n(v) / 1e6, 1); }
    function pt(a, b, d) { return n(b) ? so(n(a) * 100 / n(b), d == null ? 1 : d) + "%" : "—"; }
    function mau(bien, fb) { var v = getComputedStyle(document.documentElement).getPropertyValue(bien).trim(); return v && w.CSS && CSS.supports("color", v) ? v : fb; }
    function mauNhom(ma) { var g = NHOM.filter(function (x) { return x.ma === ma; })[0] || NHOM[4]; return mau(g.bien, g.fb); }
    function tenNhom(ma) { var g = NHOM.filter(function (x) { return x.ma === ma; })[0]; return g ? g.ten : ma; }
    function chip(ma) { return ma ? '<span class="tqns-chip" style="--tq-k:' + mauNhom(ma) + '">' + e(ma === "KHAC" ? "Chưa PL" : ma) + "</span>" : ""; }
    function viTat(t) { var p = String(t || "").trim().split(/\s+/); return e(((p.length > 1 ? p[p.length - 2].charAt(0) : "") + (p[p.length - 1] || "?").charAt(0)).toUpperCase()); }
    function anh(p, ten, nho) {
        var c = "tqns-anh" + (nho ? " tqns-anh--n" : "");
        if (p) return '<img class="' + c + '" src="' + e(BE + String(p).replace(/^\/+/, "")) + '" alt="" loading="lazy" onerror="this.outerHTML=\'<span class=&quot;' + c + '&quot;>' + viTat(ten) + '</span>\'" />';
        return '<span class="' + c + '" aria-hidden="true">' + viTat(ten) + "</span>";
    }
    function bien(a, b, nguoc, donVi, d) {   // so sánh với tháng trước: nguoc = giảm là tốt
        if (b == null || a == null || !isFinite(Number(a)) || !isFinite(Number(b)) || (Number(b) === 0 && Number(a) === 0)) return '<em>— so với tháng trước</em>';
        var x = n(a) - n(b), tot = nguoc ? x <= 0 : x >= 0;
        var t = (x > 0 ? "+" : x < 0 ? "−" : "±") + so(Math.abs(x), d == null ? 1 : d) + (donVi || "");
        return '<em class="' + (x === 0 ? "" : tot ? "tqns-len" : "xuong tqns-xuong") + '"><i class="fas fa-arrow-' + (x >= 0 ? "up" : "down") + '" aria-hidden="true"></i> ' + t + "</em>";
    }
    function tenThang(nam, th) { return (th < 10 ? "0" : "") + th + "/" + nam; }
    function thamSoUrl() { var q = new URLSearchParams(location.search); return { thang: q.get("thang") || "", dv: q.get("dv") || "", pb: q.get("pb") || "", tab: q.get("tab") || "" }; }
    function ghiUrl() {
        var q = new URLSearchParams(location.search);
        q.set("thang", THANG.value); var v = SEL.value || "";
        q.delete("dv"); q.delete("pb");
        if (v.indexOf("dv:") === 0) q.set("dv", v.slice(3)); else if (v.indexOf("pb:") === 0) q.set("pb", v.slice(3));
        if (st.tab) q.set("tab", st.tab); else q.delete("tab");
        history.replaceState(null, "", location.pathname + "?" + q.toString() + location.hash);   // 07/12: giữ #tab của thanh tab gom (sbTabGom)
    }
    function laPhong() { return (SEL.value || "").indexOf("pb:") === 0; }

    /* ---------- tải dữ liệu ---------- */
    function tai() {
        var m = /^(\d{4})-(\d{2})$/.exec(THANG.value || ""), v = SEL.value || "", ts = {};
        if (m) { ts.Nam = +m[1]; ts.Thang = +m[2]; }
        if (v.indexOf("dv:") === 0) ts.DonViId = v.slice(3);
        if (v.indexOf("pb:") === 0) ts.PhongBanId = v.slice(3);
        var ma = ++st.ma;
        NOI.innerHTML = '<div class="tqns-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang tổng hợp số liệu…</div>';
        ghiUrl();
        w.g3("ns-tongquan", { ThamSoJson: JSON.stringify(ts) }).then(function (d) {
            if (ma !== st.ma) return;
            st.d = d || {};
            dungPhamVi(st.d);
            ve();
        }).catch(function (err) {
            if (ma !== st.ma) return;
            THE.innerHTML = "";
            NOI.innerHTML = '<div class="tqns-rong tqns-loi"><i class="fas fa-exclamation-triangle" aria-hidden="true"></i> Không tải được số liệu: ' + e(String((err && err.message) || '').slice(0, 300)) + "</div>";
        });
    }
    function dungPhamVi(d) {
        if (SEL.getAttribute("data-xong")) return;
        var dv = d.DsDonVi || [], pb = d.DsPhongBan || [], cu = SEL.getAttribute("data-chon") || SEL.value, h = '<option value="">Tất cả đơn vị</option>';
        dv.forEach(function (x) {
            var con = pb.filter(function (p) { return String(p.DonViId || "").toLowerCase() === String(x.Id).toLowerCase(); });
            h += '<optgroup label="' + e(x.Ten) + '"><option value="dv:' + e(x.Id) + '">Toàn đơn vị · ' + e(x.Ten) + "</option>" +
                con.map(function (p) { return '<option value="pb:' + e(p.Id) + '">' + e(p.Ten) + "</option>"; }).join("") + "</optgroup>";
        });
        var le = pb.filter(function (p) { return !dv.some(function (x) { return String(x.Id).toLowerCase() === String(p.DonViId || "").toLowerCase(); }); });
        if (le.length) h += '<optgroup label="Phòng ban khác">' + le.map(function (p) { return '<option value="pb:' + e(p.Id) + '">' + e(p.Ten) + "</option>"; }).join("") + "</optgroup>";
        SEL.innerHTML = h;
        if (cu) { var o = Array.prototype.filter.call(SEL.options, function (x) { return x.value.toLowerCase() === cu.toLowerCase(); })[0]; if (o) SEL.value = o.value; }
        SEL.setAttribute("data-xong", "1");
    }
    function chonPhong(id) {
        var o = Array.prototype.filter.call(SEL.options, function (x) { return x.value.toLowerCase() === ("pb:" + id).toLowerCase(); })[0];
        if (!o) return;
        SEL.value = o.value; st.tab = ""; st.loc = { q: "", nhom: "", bd: "" }; tai();
    }

    /* ---------- vẽ chung ---------- */
    // 11/12/2026 — thứ tự tab theo hình 31 «Mô tả smartbee»: Cơ cấu tổ chức · Vị trí việc làm · Biến động · Điểm danh hôm nay · Hiệu suất phòng ban (giữ thêm Giờ công / Chi phí / Đào tạo)
    var TAB1 = [["cocau", "Cơ cấu tổ chức", "fa-sitemap"], ["vitri", "Vị trí việc làm", "fa-user-tie"], ["biendong", "Biến động nhân sự", "fa-user-clock"],
        ["diemdanh", "Điểm danh hôm nay", "fa-user-check"], ["kpi", "Hiệu suất phòng ban", "fa-chart-line"], ["gio", "Giờ công & Chấm công", "fa-clock"],
        ["chiphi", "Chi phí nhân sự", "fa-coins"], ["daotao", "Đào tạo", "fa-graduation-cap"]];
    var TAB2 = [["tongquan", "Tổng quan", "fa-th-large"], ["cocau", "Cơ cấu nhân sự", "fa-users"], ["vitri", "Vị trí việc làm", "fa-user-tie"], ["kpi", "Hiệu suất (KPI)", "fa-chart-line"],
        ["gio", "Giờ công & Chấm công", "fa-clock"], ["chiphi", "Chi phí nhân sự", "fa-coins"], ["daotao", "Đào tạo", "fa-graduation-cap"], ["biendong", "Biến động nhân sự", "fa-user-clock"]];
    // 12/12/2026 P1-5: tab «Chi phí nhân sự» = dòng SYS_MENU con, không có quyền thì bỏ tab
    var AN_CP = (document.getElementById("tqns") || {}).getAttribute && document.getElementById("tqns").getAttribute("data-an-chiphi") === "1";
    function dsTab() { return (laPhong() ? TAB2 : TAB1).filter(function (t) { return !(AN_CP && t[0] === "chiphi"); }); }

    function ve() {
        var d = st.d, ky = d.Ky || {}, pv = d.PhamVi || {}, p = laPhong();
        if (!ky.Nam || !ky.Thang) { var tv = String(THANG.value || "").split("-"); ky = { Nam: +tv[0] || new Date().getFullYear(), Thang: +tv[1] || (new Date().getMonth() + 1) }; }
        var ten = p ? "Tổng quan nhân sự – " + (pv.TenPhongBan || "Phòng ban") : pv.TenDonVi ? "Tổng quan nhân sự – " + pv.TenDonVi : "Tổng quan nhân sự";
        document.getElementById("tqnsTen").textContent = ten;
        document.getElementById("tqnsMoTa").textContent = p ? (AN_CP ? "Bức tranh nhân sự và hiệu suất của " : "Bức tranh nhân sự, chi phí và hiệu suất của ") + (pv.TenPhongBan || "phòng") + " tháng " + tenThang(ky.Nam, ky.Thang) + " và so sánh với toàn công ty."
            : "Bức tranh tổng hợp nhân sự, cơ cấu tổ chức, hiệu suất làm việc" + (AN_CP ? " " : " và chi phí nhân sự ") + (pv.TenDonVi ? "của " + pv.TenDonVi : "trong toàn công ty") + " tháng " + tenThang(ky.Nam, ky.Thang) + ".";
        document.title = ten;
        veThe();
        var vc = document.getElementById("tqnsVeCty"); if (vc) vc.hidden = !p;   // 11/12: «← Toàn công ty» khi đang xem một phòng (hình 32)
        var tabs = dsTab();
        if (!tabs.some(function (t) { return t[0] === st.tab; })) st.tab = tabs[0][0];
        // 13/12/2026 hình chủ dự án: thanh tab dạng nút, toàn công ty hiện 5 tab chính (Cơ cấu · Vị trí · Biến động · Điểm danh · Hiệu suất), tab ít dùng thu vào «⋯»
        var soChinh = p ? tabs.length : 5, moThem = st.themTab || tabs.slice(soChinh).some(function (t) { return t[0] === st.tab; });
        TABS.innerHTML = tabs.map(function (t, i) {
            return '<button type="button" role="tab" data-tab="' + t[0] + '" aria-selected="' + (t[0] === st.tab) + '"' + (i >= soChinh ? ' class="tqns-tab-them"' + (moThem ? "" : " hidden") : "") + '><i class="fas ' + t[2] + '" aria-hidden="true"></i>' + e(t[1]) + "</button>";
        }).join("") + (tabs.length > soChinh ? '<button type="button" class="tqns-tab-nut" data-tab-them aria-expanded="' + moThem + '" title="' + (moThem ? "Thu gọn" : "Giờ công · Chi phí · Đào tạo") + '" aria-label="Tab khác"><i class="fas fa-' + (moThem ? "chevron-left" : "ellipsis-h") + '" aria-hidden="true"></i></button>' : "");
        veTab();
    }

    function veThe() {
        var d = st.d, T = d.Tong || {}, P = d.Truoc || {}, C = d.Cty || {}, X = d.XuatSac, h = "";
        var dungHan = n(T.Gio) ? (n(T.Gio) - n(T.GioTre)) * 100 / n(T.Gio) : null;
        var xs = X ? '<div class="tqns-xs">' + anh(X.Anh, X.HoTen) + "<div><b title=\"" + e(X.HoTen) + '" style="font-size:16px">' + e(X.HoTen) + "</b><em><i class=\"far fa-clock\" aria-hidden=\"true\"></i> " + gio(X.Gio) + " h (cao nhất)" + (X.Kpi != null ? " · KPI " + so(X.Kpi, 1) + "%" : "") + "</em></div></div>"
            : '<b style="font-size:15px">—</b><em>Chưa có giờ công hoàn thành</em>';
        if (!laPhong()) {
            var khac = n(T.Tong) - n(T.NS01), dTong = n(T.Tong) - n(P.Tong);
            h += the("fa-users", "Nhân sự cố định / CTV", so(T.NS01) + " / " + so(khac),
                '<em class="' + (dTong >= 0 ? "tqns-len" : "tqns-xuong") + '"><i class="fas fa-arrow-' + (dTong >= 0 ? "up" : "down") + '" aria-hidden="true"></i> ' + (dTong >= 0 ? "+" : "−") + so(Math.abs(dTong)) + " (" + pt(Math.abs(dTong), P.Tong) + ") so tháng trước</em>");
            h += the("fa-clock", "Giờ công trễ / Hoàn thành", gio(T.GioTre) + " h / " + gio(T.Gio) + " h", "<em>Tỷ lệ đúng hạn: " + (dungHan == null ? "—" : so(dungHan, 1) + "%") + "</em>", mau("--color-success", "#16a34a"));
            if (!AN_CP) h += the("fa-coins", "Tổng chi NS / Tổng chi phí", tr(T.ChiPhi) + " tr / " + tr(C.TongChiPhi) + " tr", "<em>Chiếm " + pt(T.ChiPhi, C.TongChiPhi) + (d.PhamVi && d.PhamVi.DonViId ? " tổng chi phí công ty" : "") + "</em>", mau("--color-warning", "#d97706"));
            h += '<div class="tqns-k" style="--tq-k:' + mau("--color-purple", "#7c3aed") + '"><i class="fas fa-trophy" aria-hidden="true"></i><div><small>Nhân sự xuất sắc trong tháng</small>' + xs + "</div></div>";
        } else {
            h += the("fa-users", "Tổng nhân sự", so(T.Tong), "<em>NS01: " + so(T.NS01) + " | NS02: " + so(T.NS02) + " | NS03: " + so(T.NS03) + " | NS04: " + so(T.NS04) + "</em>");
            h += the("fa-clock", "Giờ công hoàn thành", gio(T.Gio) + " giờ", "<em>Đúng hạn: " + (dungHan == null ? "—" : so(dungHan, 1) + "%") + "</em>", mau("--color-success", "#16a34a"));
            if (!AN_CP) h += the("fa-coins", "Tổng chi phí nhân sự", tr(T.ChiPhi) + " tr", "<em>Chiếm " + pt(T.ChiPhi, C.TongChiPhi) + " tổng chi phí</em>", mau("--color-warning", "#d97706"));
            h += the("fa-chart-bar", "Hiệu suất (KPI)", T.Kpi == null ? "—" : so(T.Kpi, 1) + "%", T.Kpi == null ? "<em>Chưa tính điểm tháng</em>" : bien(T.Kpi, P.Kpi, false, " điểm %"), mau("--color-purple", "#7c3aed"));
            h += '<div class="tqns-k" style="--tq-k:' + mau("--color-warning", "#d97706") + '"><i class="fas fa-trophy" aria-hidden="true"></i><div><small>Nhân sự xuất sắc</small>' + xs + "</div></div>";
        }
        THE.innerHTML = h;
    }
    function the(ic, nhan, gt, phu, mauK) {
        return '<div class="tqns-k"' + (mauK ? ' style="--tq-k:' + mauK + '"' : "") + '><i class="fas ' + ic + '" aria-hidden="true"></i><div><small>' + e(nhan) + "</small><b title=\"" + e(gt) + '">' + e(gt) + "</b>" + (phu || "") + "</div></div>";
    }

    function veTab() {
        var p = laPhong(), t = st.tab, h;
        Array.prototype.forEach.call(TABS.querySelectorAll("button"), function (b) { b.setAttribute("aria-selected", String(b.getAttribute("data-tab") === t)); });
        if (!p) h = t === "cocau" ? tabCoCau() : t === "vitri" ? tabViTriCty() : t === "diemdanh" ? tabDiemDanh() : t === "kpi" ? tabKpi() : t === "gio" ? tabGio() : t === "chiphi" ? tabChiPhi() : t === "daotao" ? tabDaoTao() : tabBienDong();
        else h = t === "tongquan" ? tabTongQuanPhong() : t === "cocau" ? tabCoCauPhong() : t === "vitri" ? tabViTri() : t === "biendong" ? tabBienDong() : tabNguoi(t);
        NOI.innerHTML = h;
        // màn tổng quan (dashboard) không kéo giãn khối; tab bảng → khung bảng cuối lấp đầy màn (layout-2.js, tối thiểu 413px)
        if (NOI.querySelector("[data-fit-fill]")) R.removeAttribute("data-fit-fill"); else R.setAttribute("data-fit-fill", "off");
        veBieuDo();
        ghiUrl();
        setTimeout(function () { $(w).trigger("resize"); }, 30);
    }

    /* ---------- bảng ---------- */
    // cot: { t: tiêu đề, s: chú thích nhỏ, f: function(r) → html, c: "so"|"giua", tong: function(ds) → html, x: function(r) → giá trị Excel }
    function bang(id, cot, ds, opt) {
        opt = opt || {};
        var h = '<div class="tqns-boc' + (opt.lon ? " tqns-boc--lon" : "") + '"' + (opt.lon ? " data-fit-fill" : " data-no-min") + ' id="' + id + '"><table class="tqns-bang"><thead><tr>' +
            cot.map(function (c) { return "<th>" + e(c.t) + (c.s ? "<small>" + e(c.s) + "</small>" : "") + "</th>"; }).join("") + "</tr></thead><tbody>";
        h += ds.map(function (r, i) {
            return "<tr" + (opt.dong ? " " + opt.dong(r) : "") + ">" + cot.map(function (c) { return '<td class="' + (c.c || "") + '">' + c.f(r, i) + "</td>"; }).join("") + "</tr>";
        }).join("");
        h += "</tbody>";
        if (ds.length && cot.some(function (c) { return c.tong; })) h += "<tfoot><tr>" + cot.map(function (c) { return '<td class="' + (c.c || "") + '">' + (c.tong ? c.tong(ds) : "") + "</td>"; }).join("") + "</tr></tfoot>";
        h += "</table>" + (ds.length ? "" : '<div class="tqns-rong">Không có dữ liệu</div>') + "</div>";
        st.xuat = st.xuat || {};
        st.xuat[id] = { cot: cot, ds: ds, ten: opt.ten || "Tong quan nhan su" };
        return h;
    }
    function tong(k) { return function (ds) { return so(ds.reduce(function (s, r) { return s + n(r[k]); }, 0)); }; }
    function tongGio(k) { return function (ds) { return gio(ds.reduce(function (s, r) { return s + n(r[k]); }, 0)); }; }
    function tongTr(k) { return function (ds) { return tr(ds.reduce(function (s, r) { return s + n(r[k]); }, 0)); }; }
    function xuatExcel(id) {
        var x = st.xuat && st.xuat[id]; if (!x) return;
        var ky = st.d.Ky || {};
        var wb = new kendo.ooxml.Workbook({ sheets: [taoSheet(x, "Tong quan")] });
        kendo.saveAs({ dataURI: wb.toDataURL(), fileName: x.ten + "_" + (ky.Nam || "") + "-" + (ky.Thang < 10 ? "0" : "") + (ky.Thang || "") + ".xlsx" });
    }
    // 11/12/2026 — «Xuất báo cáo» (hình 31/32): một tệp nhiều sheet = các bảng chính của phạm vi đang xem (không gọi máy chủ thêm)
    function xuatBaoCao() {
        if (!st.d) return;
        st.xuat = {};
        var ds = laPhong() ? [["tqBNguoi", tabTongQuanPhong], ["tqBNguoiCC", tabCoCauPhong], ["tqBViTri", tabViTri], ["tqBBienDong", tabBienDong]]
            : [["tqBCoCau", tabCoCau], ["tqBViTriCty", tabViTriCty], ["tqBDiemDanh", tabDiemDanh], ["tqBKpi", tabKpi], ["tqBGio", tabGio], ["tqBChiPhi", tabChiPhi], ["tqBBienDong", tabBienDong]];
        var luuLoc = st.loc.bd; st.loc.bd = "";
        var sheets = [];
        ds.forEach(function (x) { try { x[1](); } catch (er) { return; } var b = st.xuat[x[0]]; if (b) sheets.push(taoSheet(b, b.ten.slice(0, 31))); });
        st.loc.bd = luuLoc;
        var ky = st.d.Ky || {};
        var wb = new kendo.ooxml.Workbook({ sheets: sheets });
        kendo.saveAs({ dataURI: wb.toDataURL(), fileName: (document.getElementById("tqnsTen").textContent || "Tong quan nhan su").replace(/[\\/:*?"<>|]/g, "") + "_" + (ky.Nam || "") + "-" + (ky.Thang < 10 ? "0" : "") + (ky.Thang || "") + ".xlsx" });
        veTab();   // vẽ lại tab đang xem (bảng xuất đã đăng ký lại)
    }
    function taoSheet(x, ten) {
        var don = function (html) { var t = document.createElement("div"); t.innerHTML = String(html == null ? "" : html); return (t.textContent || "").replace(/\s+/g, " ").trim(); };
        var giaTri = function (c, r, i) {
            if (c.x) return c.x(r, i);
            var s = don(c.f(r, i)); if (c.c === "so" && /^[−\-]?[\d.]+(,\d+)?%?$/.test(s) && s.indexOf("%") < 0) return Number(s.replace(/\./g, "").replace(",", ".").replace("−", "-"));
            return s;
        };
        var ky = st.d.Ky || {}, rows = [{ cells: [{ value: (document.getElementById("tqnsTen").textContent || "") + " — tháng " + tenThang(ky.Nam, ky.Thang), bold: true, fontSize: 14 }] }, { cells: [] }];
        rows.push({ cells: x.cot.map(function (c) { return { value: c.t + (c.s ? " (" + c.s + ")" : ""), bold: true, background: "#eef2ff", wrap: true }; }) });
        x.ds.forEach(function (r, i) { rows.push({ cells: x.cot.map(function (c) { return { value: giaTri(c, r, i) }; }) }); });
        if (x.ds.length && x.cot.some(function (c) { return c.tong; })) rows.push({ cells: x.cot.map(function (c) { return { value: c.tong ? don(c.tong(x.ds)) : "", bold: true }; }) });
        return { title: ten, columns: x.cot.map(function (c, i) { return { width: i === 0 || /tên|phòng|chức|chi tiết/i.test(c.t) ? 200 : 110 }; }), rows: rows };
    }
    function nutXuat(id) { return '<button type="button" class="btn btn-light" data-xuat="' + id + '"><i class="fas fa-file-excel" style="color:' + mau("--color-success", "#16a34a") + '" aria-hidden="true"></i>Xuất Excel</button>'; }
    function khoi(tieuDe, ic, noi, nut, cls) {
        return '<div class="tqns-khoi' + (cls ? " " + cls : "") + '"><div class="tqns-khoi-dau"><h2><i class="fas ' + ic + '" aria-hidden="true"></i>' + tieuDe + "</h2>" + (nut ? '<div class="tqns-nutn">' + nut + "</div>" : "") + "</div>" + noi + "</div>";
    }
    function tron(loai, cao) {   // biểu đồ vòng + chữ giữa (lớp phủ HTML)
        var T = st.d.Tong || {}, cp = loai === "tronChiPhi";
        return '<div class="tqns-tronbd"' + (cao ? ' style="height:' + cao + 'px"' : "") + '><div class="tqns-bd" data-bd="' + loai + '"' + (cao ? ' style="height:' + cao + 'px"' : "") + '></div><div class="tqns-giua"><b>' + (cp ? tr(T.ChiPhi) : so(T.Tong)) + "</b><small>" + (cp ? "Triệu đồng" : "Nhân sự") + "</small></div></div>";
    }
    function thangKy() { var k = st.d.Ky || {}; return tenThang(k.Nam, k.Thang); }

    /* ---------- cột theo phòng ---------- */
    function cotPhong() {
        return { t: "Đơn vị / Phòng ban", f: function (r) { return '<span class="tqns-ten"><i class="' + (r.PhongBanId ? "far fa-plus-square" : "fas fa-question-circle") + '" aria-hidden="true"></i><b>' + e(r.Ten) + "</b></span>"; }, tong: function () { return "Tổng cộng"; }, x: function (r) { return r.Ten; } };
    }
    function dongPhong(r) { return r.PhongBanId ? 'data-pb="' + e(r.PhongBanId) + '" title="Xem tổng quan ' + e(r.Ten) + '"' : ""; }
    function dsPhong() { return st.d.TheoPhong || []; }
    function coKhac() { return dsPhong().some(function (r) { return n(r.KHAC) > 0; }); }

    /* ===== MÀN 1 ===== */
    function tabCoCau() {
        var d = st.d, T = d.Tong || {}, ds = dsPhong();
        // 11/12/2026 — cột theo hình 31: Phòng ban · NS01–NS04 · Tổng NS · Giờ công · Hiệu suất (chi phí ở khối «Chi phí nhân sự theo phòng ban», biến động ở khối dưới)
        var cot = [cotPhong()];
        NHOM.forEach(function (g) {
            if (g.ma === "KHAC" && !coKhac()) return;
            cot.push({ t: g.ma === "KHAC" ? "Chưa PL" : g.ma, s: g.ten, c: "so", f: function (r) { return n(r[g.ma]) ? so(r[g.ma]) : "0"; }, tong: tong(g.ma), x: function (r) { return n(r[g.ma]); } });
        });
        cot.push({ t: "Tổng NS", c: "so", f: function (r) { return "<b>" + so(r.Tong) + "</b>"; }, tong: tong("Tong"), x: function (r) { return n(r.Tong); } });
        cot.push({ t: "Giờ công", s: "(tháng)", c: "so", f: function (r) { return gio(r.Gio) + " h"; }, tong: function (a) { return gio(a.reduce(function (s2, r) { return s2 + n(r.Gio); }, 0)) + " h"; }, x: function (r) { return n(r.Gio); } });
        cot.push({ t: "Hiệu suất", s: "KPI", c: "so", f: function (r) { return r.Kpi == null ? "—" : '<b class="tqns-pill ' + (n(r.Kpi) >= 95 ? "tot" : n(r.Kpi) < 90 ? "xau" : "vua") + '">' + so(r.Kpi, 0) + "%</b>"; },
            tong: function () { return T.Kpi == null ? "—" : so(T.Kpi, 1) + "%"; }, x: function (r) { return r.Kpi == null ? "" : n(r.Kpi); } });
        var trai = khoi("Cơ cấu tổ chức & nguồn lực nhân sự", "fa-sitemap", bang("tqBCoCau", cot, ds, { lon: true, dong: dongPhong, ten: "Co cau to chuc" }),
            '<a class="btn btn-light" href="/ThongTinNhanSu/Index"><i class="fas fa-list-ul" aria-hidden="true"></i>Chi tiết</a>' + nutXuat("tqBCoCau"));
        var tongNhom = NHOM.filter(function (g) { return g.ma !== "KHAC" || n(T.KHAC) > 0; });
        var phai = '<div class="tqns-cot">' +
            khoi("Cơ cấu nhân sự theo nhóm", "fa-chart-pie", '<div class="tqns-tron">' + tron("tronNhom") + '<ul class="tqns-chu">' + tongNhom.map(function (g) {
                return '<li style="--tq-k:' + mauNhom(g.ma) + '"><i></i><span>' + e(g.ma === "KHAC" ? g.ten : g.ma + " – " + g.ten) + "</span><b>" + so(T[g.ma]) + "</b><em>(" + pt(T[g.ma], T.Tong) + ")</em></li>";
            }).join("") + "</ul></div>") +
            khoi("Tình hình vị trí việc làm", "fa-user-tie", veViTriTien(T)) + "</div>";
        var h = '<div class="tqns-luoi tqns-luoi--2">' + trai + phai + "</div>";
        h += '<div class="tqns-luoi tqns-luoi--2b">' + khoi("Biến động nhân sự <small>(tháng " + thangKy() + ")</small>", "fa-user-clock", veBienDongO()) +
            (AN_CP ? "" : khoi("Chi phí nhân sự theo phòng ban <small>(tháng " + thangKy() + ")</small>", "fa-coins", veChiPhiKhoi())) + "</div>";
        h += khoi("Hiệu suất tổng quan (KPI) tháng " + thangKy(), "fa-bullseye", veDai());
        return h;
    }
    function veBienDong(t, g) {
        return '<span class="' + (n(t) ? "tqns-len" : "") + '" style="font-weight:700">' + (n(t) ? "+" + so(t) : "0") + '</span> / <span class="' + (n(g) ? "tqns-xuong" : "") + '" style="font-weight:700">' + (n(g) ? "−" + so(g) : "0") + "</span>";
    }
    function veViTriTien(T) {
        var kh = n(T.DinhBien), tt = n(T.NS01), max = Math.max(kh, tt, 1);
        return '<div class="tqns-tien" style="--tq-k:' + mau("--primary-color", "#2563eb") + '"><span>Kế hoạch (tổng)</span><div><i style="width:' + (kh * 100 / max) + '%"></i></div><b>' + (kh ? so(kh) : "—") + "</b></div>" +
            '<div class="tqns-tien" style="--tq-k:' + mau("--color-success", "#16a34a") + '"><span>Thực tế NS01</span><div><i style="width:' + (tt * 100 / max) + '%"></i></div><b>' + so(tt) + (kh ? ' <small style="color:var(--tq-mo);font-weight:500">' + pt(tt, kh) + "</small>" : "") + "</b></div>" +
            '<p class="tqns-ghichu"><i class="fas fa-info-circle" aria-hidden="true"></i><span>' + (kh ? "Kế hoạch = định biên phòng ban (Khai báo tổ chức). " : "Chưa khai báo định biên phòng ban (Khai báo tổ chức › Phòng ban). ") + "Vị trí NS02, NS03, NS04 phát sinh theo từng dự án, từng thời điểm.</span></p>";
    }
    function demBd(l) { return (st.d.BienDong || []).filter(function (x) { return x.Loai === l; }).length; }
    function veBienDongO() {   // 11/12: theo hình 31 — Tăng mới · Nghỉ việc · Điều chuyển (đổi phòng ban) · Thay đổi khác (chuyển nhóm); đi trễ chuyển sang tab «Điểm danh hôm nay»
        var T = st.d.Tong || {};
        function o(loai, ic, nhan, so1, phu, k) { return '<button type="button" class="tqns-n" data-mo-bd="' + loai + '" style="--tq-k:' + k + '"><small><i class="fas ' + ic + '" aria-hidden="true"></i>' + nhan + "</small><b>" + so(so1) + "</b><em>" + phu + "</em></button>"; }
        return '<div class="tqns-o4">' +
            o("TANG", "fa-user-plus", "Tăng mới", T.Tang, "Vào làm trong tháng", mau("--color-success", "#16a34a")) +
            o("GIAM", "fa-user-minus", "Nghỉ việc", T.Giam, "Kết thúc đợt làm việc", mau("--color-danger", "#dc2626")) +
            o("DIEUCHUYEN", "fa-exchange-alt", "Điều chuyển", demBd("DIEUCHUYEN"), "Đổi phòng ban", mau("--primary-color", "#2563eb")) +
            o("CHUYEN", "fa-random", "Thay đổi khác", T.ChuyenNhom, "Chuyển nhóm nhân sự", mau("--color-warning", "#d97706")) + "</div>";
    }
    function veChiPhiKhoi() {   // 11/12: hình 31 — biểu đồ cột theo phòng + bảng Phòng ban / Chi phí / Tỷ trọng
        var ds = dsPhong().filter(function (r) { return n(r.ChiPhi) !== 0; }), T = st.d.Tong || {};
        var cot = [{ t: "Phòng ban", f: function (r) { return e(r.Ten); }, tong: function () { return "Tổng cộng"; } },
            { t: "Chi phí", s: "(tr)", c: "so", f: function (r) { return tr(r.ChiPhi); }, tong: tongTr("ChiPhi"), x: function (r) { return n(r.ChiPhi) / 1e6; } },
            { t: "Tỷ trọng", c: "so", f: function (r) { return pt(r.ChiPhi, T.ChiPhi); }, tong: function () { return ds.length ? "100%" : ""; } }];
        return '<div class="tqns-luoi tqns-cpk"><div><p style="margin:0 0 4px;font-size:12.5px;color:var(--tq-mo)">Chi phí (triệu đồng)</p><div class="tqns-bd" data-bd="cotChiPhi"></div></div>' +
            bang("tqBChiPhiKhoi", cot, ds, { ten: "Chi phi theo phong" }) + "</div>";
    }
    function veDai() {
        var T = st.d.Tong || {}, P = st.d.Truoc || {};
        var dh = n(T.Gio) ? (n(T.Gio) - n(T.GioTre)) * 100 / n(T.Gio) : null, dhP = n(P.Gio) ? (n(P.Gio) - n(P.GioTre)) * 100 / n(P.Gio) : null;
        var ns = n(T.SoCoGio) ? n(T.Gio) / n(T.SoCoGio) : null, nsP = n(P.SoCoGio) ? n(P.Gio) / n(P.SoCoGio) : null;
        var cg = n(T.Gio) ? n(T.ChiPhi) / n(T.Gio) / 1e6 : null, cgP = n(P.Gio) ? n(P.ChiPhi) / n(P.Gio) / 1e6 : null;
        function o(ic, nhan, gt, bd) { return '<div><i class="fas ' + ic + ' tqns-dai-ic" aria-hidden="true"></i><div><small>' + e(nhan) + "</small><b>" + gt + "</b>" + bd + "</div></div>"; }
        function pct(a, b) { return a == null || b == null ? null : (a - b) * 100 / (b || 1); }
        return '<div class="tqns-dai">' +
            o("fa-bullseye", "Tỷ lệ hoàn thành KPI", T.Kpi == null ? "—" : so(T.Kpi, 1) + "%", T.Kpi == null ? "<em style=\"color:var(--tq-mo)\">Chưa tính điểm tháng</em>" : bien(T.Kpi, P.Kpi, false, "%")) +
            o("fa-briefcase", "Tỷ lệ đúng hạn công việc", dh == null ? "—" : so(dh, 1) + "%", bien(dh, dhP, false, "%")) +
            o("fa-users", "Năng suất bình quân", ns == null ? "—" : gio(ns) + ' h <span style="font-size:14px;color:var(--tq-mo)">/ người</span>', ns == null || nsP == null ? bien(null, null) : bien(pct(ns, nsP), 0, false, "%")) +
            (AN_CP ? "" : o("fa-coins", "Chi phí NS / 1 giờ công", cg == null ? "—" : so(cg, 3) + " tr", cg == null || cgP == null ? bien(null, null) : bien(pct(cg, cgP), 0, true, "%"))) + "</div>";
    }
    function tabKpi() {
        var ds = dsPhong();
        var cot = [cotPhong(), { t: "Tổng nhân sự", c: "so", f: function (r) { return so(r.Tong); }, tong: tong("Tong"), x: function (r) { return n(r.Tong); } },
            { t: "Có điểm tháng", c: "so", f: function (r) { return so(r.SoKpi); }, tong: tong("SoKpi"), x: function (r) { return n(r.SoKpi); } },
            { t: "KPI bình quân", s: "(%)", c: "so", f: function (r) { return r.Kpi == null ? "—" : "<b>" + so(r.Kpi, 1) + "%</b>"; }, tong: function () { var T = st.d.Tong || {}; return T.Kpi == null ? "—" : so(T.Kpi, 1) + "%"; }, x: function (r) { return r.Kpi == null ? "" : n(r.Kpi); } },
            { t: "Xếp loại A", c: "so", f: function (r) { return so(r.KpiA); }, tong: tong("KpiA"), x: function (r) { return n(r.KpiA); } },
            { t: "Xếp loại D–F", c: "so", f: function (r) { return n(r.KpiD) ? '<b class="tqns-xuong">' + so(r.KpiD) + "</b>" : "0"; }, tong: tong("KpiD"), x: function (r) { return n(r.KpiD); } }];
        return '<div class="tqns-luoi tqns-luoi--2">' + khoi("Xu hướng hiệu suất (KPI) 6 tháng", "fa-chart-line", '<div class="tqns-bd" data-bd="duongKpi"></div><p class="tqns-ghichu"><i class="fas fa-info-circle" aria-hidden="true"></i><span>KPI = điểm tháng (100 ± điểm cộng/trừ) ở «Điểm đánh giá & tích luỹ», trung bình người có điểm.</span></p>') +
            khoi("Tóm tắt", "fa-bullseye", veDai().replace('class="tqns-dai"', 'class="tqns-dai" style="grid-template-columns:repeat(2,minmax(0,1fr));row-gap:12px"')) + "</div>" +
            khoi("Hiệu suất theo phòng ban <small>(tháng " + thangKy() + ")</small>", "fa-chart-line", bang("tqBKpi", cot, ds, { lon: true, dong: dongPhong, ten: "KPI theo phong" }), '<a class="btn btn-light" href="/ThongTinNhanSu/DiemDanhGia"><i class="fas fa-medal" aria-hidden="true"></i>Điểm đánh giá</a>' + nutXuat("tqBKpi"));
    }
    function tabGio() {
        var ds = dsPhong();
        var cot = [cotPhong(),
            { t: "Giờ công", s: "hoàn thành (h)", c: "so", f: function (r) { return "<b>" + gio(r.Gio) + "</b>"; }, tong: tongGio("Gio"), x: function (r) { return n(r.Gio); } },
            { t: "Giờ trễ hạn", s: "(h)", c: "so", f: function (r) { return n(r.GioTre) ? '<span class="tqns-xuong">' + gio(r.GioTre) + "</span>" : "0"; }, tong: tongGio("GioTre"), x: function (r) { return n(r.GioTre); } },
            { t: "Đúng hạn", s: "(%)", c: "so", f: function (r) { return n(r.Gio) ? pt(n(r.Gio) - n(r.GioTre), r.Gio) : "—"; }, tong: function () { var T = st.d.Tong || {}; return n(T.Gio) ? pt(n(T.Gio) - n(T.GioTre), T.Gio) : "—"; } },
            { t: "Người có giờ", c: "so", f: function (r) { return so(r.SoCoGio); }, tong: tong("SoCoGio"), x: function (r) { return n(r.SoCoGio); } },
            { t: "Năng suất", s: "(h / người)", c: "so", f: function (r) { return n(r.SoCoGio) ? gio(n(r.Gio) / n(r.SoCoGio)) : "—"; }, tong: function () { var T = st.d.Tong || {}; return n(T.SoCoGio) ? gio(n(T.Gio) / n(T.SoCoGio)) : "—"; } },
            { t: "Đi trễ", s: "(lần trong tháng)", c: "so", f: function (r) { return so(r.DiTre); }, tong: tong("DiTre"), x: function (r) { return n(r.DiTre); } },
            { t: "Thời gian trễ", s: "(giờ)", c: "so", f: function (r) { return so(n(r.PhutTre) / 60, 1); }, tong: function (a) { return so(a.reduce(function (s, r) { return s + n(r.PhutTre); }, 0) / 60, 1); }, x: function (r) { return Math.round(n(r.PhutTre) / 6) / 10; } },
            { t: "Trễ hôm nay", c: "so", f: function (r) { return so(r.TreHomNay); }, tong: tong("TreHomNay"), x: function (r) { return n(r.TreHomNay); } },
            { t: "Vắng hôm nay", s: "(NS01, NS02)", c: "so", f: function (r) { return so(r.Vang); }, tong: tong("Vang"), x: function (r) { return n(r.Vang); } }];
        return khoi("Giờ công & chấm công theo phòng ban <small>(tháng " + thangKy() + ")</small>", "fa-clock", bang("tqBGio", cot, ds, { lon: true, dong: dongPhong, ten: "Gio cong cham cong" }) + ghiChuGio(),
            '<a class="btn btn-light" href="/ThongKeSoGioCong/Index"><i class="fas fa-stopwatch" aria-hidden="true"></i>Thống kê giờ công</a>' + nutXuat("tqBGio"));
    }
    function ghiChuGio() {
        var ky = st.d.Ky || {};
        return '<p class="tqns-ghichu"><i class="fas fa-info-circle" aria-hidden="true"></i><span>Giờ công = «Thống kê số giờ công» (công việc hoàn thành). Giờ trễ hạn = giờ chi tiết hoàn thành sau hạn công việc. Đi trễ: vào sau giờ bắt đầu ca + 15 phút (như bảng công). Điểm danh ngày ' +
            e((ky.NgayDiemDanh || "").split("-").reverse().join("/")) + (ky.LaNgayLam ? "" : " (cuối tuần — không tính vắng)") + ".</span></p>";
    }
    function tabChiPhi() {
        var ds = dsPhong(), T = st.d.Tong || {};
        var cot = [cotPhong()];
        NHOM.forEach(function (g) { if (g.ma === "KHAC" && !n(T.ChiKHAC)) return; cot.push({ t: g.ma === "KHAC" ? "Chưa PL" : g.ma, s: g.ten, c: "so", f: function (r) { return tr(r["Chi" + g.ma]); }, tong: tongTr("Chi" + g.ma), x: function (r) { return n(r["Chi" + g.ma]) / 1e6; } }); });
        cot.push({ t: "Tổng chi", s: "(triệu đồng)", c: "so", f: function (r) { return "<b>" + tr(r.ChiPhi) + "</b>"; }, tong: tongTr("ChiPhi"), x: function (r) { return n(r.ChiPhi) / 1e6; } });
        cot.push({ t: "Tỷ trọng", c: "so", f: function (r) { return pt(r.ChiPhi, T.ChiPhi); }, tong: function () { return "100%"; } });
        cot.push({ t: "Chi phí / giờ công", s: "(nghìn đồng)", c: "so", f: function (r) { return n(r.Gio) ? so(n(r.ChiPhi) / n(r.Gio) / 1e3) : "—"; }, tong: function () { return n(T.Gio) ? so(n(T.ChiPhi) / n(T.Gio) / 1e3) : "—"; } });
        var C = st.d.Cty || {};
        return '<div class="tqns-luoi tqns-luoi--2b">' + khoi("Cơ cấu chi phí theo nhóm", "fa-chart-pie", '<div class="tqns-tron">' + tron("tronChiPhi") + chuChiPhi(T) + "</div>") +
            khoi("Chi phí nhân sự / tổng chi phí", "fa-coins", '<div class="tqns-o3"><div class="tqns-n"><small>Chi phí nhân sự</small><b>' + tr(T.ChiPhi) + ' tr</b><em>Lương + khoán + thời vụ</em></div><div class="tqns-n" style="--tq-k:' + mau("--color-warning", "#d97706") + '"><small>Chi phí khác (dự án)</small><b>' + tr(C.ChiKhac) + ' tr</b><em>Chi phí thực tế dự án, không gồm tiền công</em></div><div class="tqns-n" style="--tq-k:' + mau("--color-success", "#16a34a") + '"><small>Tỷ lệ chi phí NS</small><b>' + pt(T.ChiPhi, C.TongChiPhi) + "</b><em>trên " + tr(C.TongChiPhi) + " tr tổng chi phí</em></div></div>" +
                '<p class="tqns-ghichu"><i class="fas fa-info-circle" aria-hidden="true"></i><span>Chi phí nhân sự cùng cách «Chi phí nhân sự theo phòng»: chính thức/thử việc/tập sự = thực lĩnh + tạm ứng + khấu trừ (bảng lương); loại khác = tiền công khoán (trừ khoản chuyển gộp qua tổ trưởng).</span></p>') + "</div>" +
            khoi("Chi phí nhân sự theo nhóm & phòng ban <small>(tháng " + thangKy() + ")</small>", "fa-coins", bang("tqBChiPhi", cot, ds, { lon: true, dong: dongPhong, ten: "Chi phi nhan su" }), nutXuat("tqBChiPhi"));
    }
    function chuChiPhi(T) {
        return '<ul class="tqns-chu">' + NHOM.filter(function (g) { return g.ma !== "KHAC" || n(T.ChiKHAC); }).map(function (g) {
            return '<li style="--tq-k:' + mauNhom(g.ma) + '"><i></i><span>' + e(g.ma === "KHAC" ? g.ten : g.ma) + "</span><b>" + tr(T["Chi" + g.ma]) + " tr</b><em>(" + pt(T["Chi" + g.ma], T.ChiPhi) + ")</em></li>";
        }).join("") + "</ul>";
    }
    function tabDaoTao() {
        var ds = dsPhong(), ky = st.d.Ky || {};
        var cot = [cotPhong(), { t: "Tổng nhân sự", c: "so", f: function (r) { return so(r.Tong); }, tong: tong("Tong"), x: function (r) { return n(r.Tong); } },
            { t: "Được đào tạo", s: "(người, năm " + ky.Nam + ")", c: "so", f: function (r) { return "<b>" + so(r.DaoTao) + "</b>"; }, tong: tong("DaoTao"), x: function (r) { return n(r.DaoTao); } },
            { t: "Lượt đào tạo", c: "so", f: function (r) { return so(r.LuotDaoTao); }, tong: tong("LuotDaoTao"), x: function (r) { return n(r.LuotDaoTao); } },
            { t: "Tỷ lệ", s: "(% nhân sự)", c: "so", f: function (r) { return pt(r.DaoTao, r.Tong); }, tong: function () { var T = st.d.Tong || {}; return pt(T.DaoTao, T.Tong); } }];
        return khoi("Đào tạo – bồi dưỡng theo phòng ban <small>(năm " + ky.Nam + ")</small>", "fa-graduation-cap", bang("tqBDaoTao", cot, ds, { lon: true, dong: dongPhong, ten: "Dao tao" }),
            '<a class="btn btn-light" href="/ThongTinNhanSu/DaoTao"><i class="fas fa-graduation-cap" aria-hidden="true"></i>Quyết định đào tạo</a>' + nutXuat("tqBDaoTao"));
    }
    function tabBienDong() {
        var ds = st.d.BienDong || [], loc = st.loc.bd;
        var ten = { TANG: "Tăng mới", GIAM: "Nghỉ việc", DIEUCHUYEN: "Điều chuyển", CHUYEN: "Chuyển nhóm" }, mauL = { TANG: mau("--color-success", "#16a34a"), GIAM: mau("--color-danger", "#dc2626"), DIEUCHUYEN: mau("--primary-color", "#2563eb"), CHUYEN: mau("--color-warning", "#d97706") };
        var dem = function (l) { return ds.filter(function (x) { return x.Loai === l; }).length; };
        var gat = '<div class="tqns-gat" role="group" aria-label="Lọc biến động">' + [["", "Tất cả (" + ds.length + ")"], ["TANG", "Tăng mới (" + dem("TANG") + ")"], ["GIAM", "Nghỉ việc (" + dem("GIAM") + ")"], ["DIEUCHUYEN", "Điều chuyển (" + dem("DIEUCHUYEN") + ")"], ["CHUYEN", "Chuyển nhóm (" + dem("CHUYEN") + ")"]].map(function (x) {
            return '<button type="button" data-loc-bd="' + x[0] + '" aria-pressed="' + (loc === x[0]) + '">' + e(x[1]) + "</button>";
        }).join("") + "</div>";
        var dsL = ds.filter(function (x) { return !loc || x.Loai === loc; });
        var cot = [{ t: "Loại", c: "giua", f: function (r) { return '<span class="tqns-chip" style="--tq-k:' + mauL[r.Loai] + '">' + e(ten[r.Loai] || r.Loai) + "</span>"; }, x: function (r) { return ten[r.Loai] || r.Loai; } },
            { t: "Họ và tên", f: function (r) { return '<span class="tqns-ten">' + anh(r.Anh, r.HoTen, true) + "<b>" + e(r.HoTen) + "</b></span>"; }, x: function (r) { return r.HoTen; } },
            { t: "Mã NS", f: function (r) { return e(r.Ma); } },
            { t: "Phòng ban", f: function (r) { return e(r.PhongBan || "—"); } },
            { t: "Ngày", c: "giua", f: function (r) { return e((r.Ngay || "").split("-").reverse().join("/")); } },
            { t: "Chi tiết", f: function (r) { return r.Loai === "TANG" ? chip(r.ChiTiet) : e(r.ChiTiet || ""); } }];
        return khoi("Biến động nhân sự <small>(tháng " + thangKy() + " — so với tháng trước, theo đợt làm việc)</small>", "fa-user-clock",
            '<div style="margin-bottom:8px">' + gat + "</div>" + bang("tqBBienDong", cot, dsL, { lon: true, dong: function (r) { return 'data-ns="' + e(r.Ma || "") + '" title="Mở hồ sơ"'; }, ten: "Bien dong nhan su" }),
            '<a class="btn btn-light" href="/ThongTinNhanSu/Index"><i class="fas fa-id-card" aria-hidden="true"></i>Hồ sơ nhân sự</a>' + nutXuat("tqBBienDong"));
    }

    /* ----- 11/12/2026: tab «Vị trí việc làm» + «Điểm danh hôm nay» cấp công ty (hình 31) — cùng số liệu sp_HR_NhanSu_TongQuan, không gọi thêm ----- */
    function tabViTriCty() {
        var T = st.d.Tong || {}, ds = dsPhong().filter(function (r) { return r.PhongBanId; }), kh = n(T.DinhBien);
        var cot = [cotPhong(),
            { t: "Kế hoạch", s: "định biên", c: "so", f: function (r) { return n(r.DinhBien) ? so(r.DinhBien) : "—"; }, tong: tong("DinhBien"), x: function (r) { return n(r.DinhBien); } },
            { t: "Thực tế NS01", c: "so", f: function (r) { return "<b>" + so(r.NS01) + "</b>"; }, tong: tong("NS01"), x: function (r) { return n(r.NS01); } },
            { t: "Đạt", s: "(%)", c: "so", f: function (r) { return n(r.DinhBien) ? pt(r.NS01, r.DinhBien) : "—"; }, tong: function () { return kh ? pt(T.NS01, kh) : "—"; } },
            { t: "Thiếu / thừa", c: "so", f: function (r) { if (!n(r.DinhBien)) return "—"; var x = n(r.NS01) - n(r.DinhBien); return x < 0 ? '<b class="tqns-xuong">Thiếu ' + so(-x) + "</b>" : x > 0 ? '<b class="tqns-len">Thừa ' + so(x) + "</b>" : "Đủ"; },
                x: function (r) { return n(r.DinhBien) ? n(r.NS01) - n(r.DinhBien) : ""; } },
            { t: "NS02 – NS04", s: "theo dự án", c: "so", f: function (r) { return so(n(r.Tong) - n(r.NS01)); }, tong: function (a) { return so(a.reduce(function (s2, r) { return s2 + n(r.Tong) - n(r.NS01); }, 0)); }, x: function (r) { return n(r.Tong) - n(r.NS01); } }];
        var thieu = ds.filter(function (r) { return n(r.DinhBien) && n(r.NS01) < n(r.DinhBien); }).length;
        return '<div class="tqns-luoi tqns-luoi--2b">' + khoi("Kế hoạch & thực tế", "fa-sitemap", veViTriTien(T)) +
            khoi("Đạt kế hoạch", "fa-check-circle", '<div class="tqns-o3"><div class="tqns-n"><small>Kế hoạch (định biên)</small><b>' + (kh ? so(kh) : "—") + '</b></div><div class="tqns-n" style="--tq-k:' + mau("--color-success", "#16a34a") + '"><small>Thực tế NS01</small><b>' + so(T.NS01) +
                '</b><em>' + (kh ? "Đạt " + pt(T.NS01, kh) : "Chưa khai báo định biên") + '</em></div><div class="tqns-n" style="--tq-k:' + mau("--color-danger", "#dc2626") + '"><small>Phòng còn thiếu</small><b>' + so(thieu) + "</b><em>so với định biên</em></div></div>") + "</div>" +
            khoi("Vị trí việc làm theo phòng ban <small>(tháng " + thangKy() + ")</small>", "fa-user-tie", bang("tqBViTriCty", cot, ds, { lon: true, dong: dongPhong, ten: "Vi tri viec lam theo phong" }),
                '<a class="btn btn-light" href="/ViTriViecLam/Index"><i class="fas fa-sitemap" aria-hidden="true"></i>Vị trí việc làm</a>' + nutXuat("tqBViTriCty"));
    }
    function tabDiemDanh() {
        var d = st.d, T = d.Tong || {}, ky = d.Ky || {}, nn = d.TreNhieuNhat, tre = d.TreHomNay || [], ds = dsPhong();
        var ngay = (ky.NgayDiemDanh || "").split("-").reverse().join("/");
        var mat = tre.slice(0, 4).map(function (x) { return anh(x.Anh, x.HoTen, true); }).join("") + (tre.length > 4 ? "<span>+" + (tre.length - 4) + "</span>" : "");
        var o4 = '<div class="tqns-o4">' +
            '<button type="button" class="tqns-n" data-hop="vang" style="--tq-k:' + mau("--primary-color", "#2563eb") + '"><small><i class="fas fa-user-slash" aria-hidden="true"></i>Vắng mặt</small><b>' + so(T.Vang) + "</b><em>Chưa chấm công · NS01, NS02</em></button>" +
            '<button type="button" class="tqns-n" data-hop="tre" style="--tq-k:' + mau("--color-warning", "#d97706") + '"><small><i class="fas fa-clock" aria-hidden="true"></i>Đi trễ</small>' + (tre.length ? '<div class="tqns-mat">' + mat + "</div>" : "<b>0</b>") + "<em>Ngày " + e(ngay) + "</em></button>" +
            '<div class="tqns-n" style="--tq-k:' + mau("--color-danger", "#dc2626") + '"><small><i class="fas fa-stopwatch" aria-hidden="true"></i>Đi trễ nhiều nhất tháng</small>' +
            (nn ? '<b style="font-size:15px">' + e(nn.HoTen) + '</b><em>' + so(n(nn.Phut) / 60, 1) + " giờ · " + so(nn.SoLan) + " lần</em>" : "<b>—</b><em>Không ai đi trễ</em>") + "</div>" +
            '<div class="tqns-n" style="--tq-k:' + mau("--color-success", "#16a34a") + '"><small><i class="fas fa-user-check" aria-hidden="true"></i>Đi trễ trong tháng</small><b>' + so(T.DiTre) + "</b><em>lần · " + so(n(T.PhutTre) / 60, 1) + " giờ</em></div></div>" +
            (ky.LaNgayLam ? "" : '<p class="tqns-ghichu"><i class="fas fa-info-circle" aria-hidden="true"></i><span>Ngày ' + e(ngay) + " là cuối tuần — không tính vắng.</span></p>");
        var cot = [cotPhong(), { t: "Tổng nhân sự", c: "so", f: function (r) { return so(r.Tong); }, tong: tong("Tong"), x: function (r) { return n(r.Tong); } },
            { t: "Vắng hôm nay", c: "so", f: function (r) { return n(r.Vang) ? '<b class="tqns-xuong">' + so(r.Vang) + "</b>" : "0"; }, tong: tong("Vang"), x: function (r) { return n(r.Vang); } },
            { t: "Trễ hôm nay", c: "so", f: function (r) { return n(r.TreHomNay) ? '<b style="color:var(--tq-canh)">' + so(r.TreHomNay) + "</b>" : "0"; }, tong: tong("TreHomNay"), x: function (r) { return n(r.TreHomNay); } },
            { t: "Đi trễ tháng", s: "(lần)", c: "so", f: function (r) { return so(r.DiTre); }, tong: tong("DiTre"), x: function (r) { return n(r.DiTre); } },
            { t: "Thời gian trễ", s: "(giờ)", c: "so", f: function (r) { return so(n(r.PhutTre) / 60, 1); }, tong: function (a) { return so(a.reduce(function (s2, r) { return s2 + n(r.PhutTre); }, 0) / 60, 1); }, x: function (r) { return n(r.PhutTre) / 60; } }];
        return khoi("Điểm danh hôm nay <small>(ngày " + e(ngay) + ")</small>", "fa-user-check", o4) +
            khoi("Điểm danh theo phòng ban", "fa-building", bang("tqBDiemDanh", cot, ds, { lon: true, dong: dongPhong, ten: "Diem danh theo phong" }), nutXuat("tqBDiemDanh"));
    }

    /* ===== MÀN 2 (một phòng ban) ===== */
    function dsNguoi() { return st.d.DanhSach || []; }
    function tabTongQuanPhong() {
        var d = st.d, T = d.Tong || {}, C = d.Cty || {}, P = d.Truoc || {}, CT = d.CtyTruoc || {}, pv = d.PhamVi || {};
        var tyCP = n(C.ChiPhi) ? n(T.ChiPhi) * 100 / n(C.ChiPhi) : 0, tyGio = n(C.Gio) ? n(T.Gio) * 100 / n(C.Gio) : 0;
        var chenh = T.Kpi != null && C.Kpi != null ? n(T.Kpi) - n(C.Kpi) : null;
        var tpb = pv.TenPhongBan || "", dg = (/^(phòng|ban|bộ phận|trung tâm|văn phòng)\b/i.test(tpb) ? "" : "Phòng ") + tpb + " có " + so(T.Tong) + " nhân sự (" + pt(T.Tong, C.Tong) + " toàn công ty), " + (AN_CP ? "" : "chiếm " + so(tyCP, 1) + "% chi phí nhân sự và ") + "đóng góp " + so(tyGio, 1) + "% giờ công toàn công ty" +
            (chenh == null ? "; chưa có điểm KPI tháng để so sánh." : ", hiệu suất KPI " + so(T.Kpi, 1) + "% (" + (chenh >= 0 ? "cao hơn" : "thấp hơn") + " mức bình quân " + so(C.Kpi, 1) + "% của toàn công ty).");
        if (n(T.Giam)) dg += " Trong tháng giảm " + so(T.Giam) + " người" + (n(T.Tang) ? ", tăng mới " + so(T.Tang) + "." : ".");
        var ss = '<div class="tqns-o4 tqns-ss">' +
            (AN_CP ? "" : '<div class="tqns-n"><small><i class="fas fa-coins" aria-hidden="true"></i>Chi phí nhân sự</small><b>' + tr(T.ChiPhi) + " tr / " + tr(C.ChiPhi) + " tr</b><em>→ Tỷ lệ: " + so(tyCP, 1) + "%</em></div>") +
            '<div class="tqns-n" style="--tq-k:' + mau("--color-success", "#16a34a") + '"><small><i class="fas fa-chart-bar" aria-hidden="true"></i>Hiệu suất (KPI)</small><b>' + (T.Kpi == null ? "—" : so(T.Kpi, 1) + "%") + " / " + (C.Kpi == null ? "—" : so(C.Kpi, 1) + "%") + "</b><em>" + (chenh == null ? "Chưa tính điểm tháng" : "→ " + (chenh >= 0 ? "Cao hơn " : "Thấp hơn ") + so(Math.abs(chenh), 1) + " điểm %") + "</em></div>" +
            '<div class="tqns-n" style="--tq-k:' + mau("--color-purple", "#7c3aed") + '"><small><i class="far fa-clock" aria-hidden="true"></i>Giờ công hoàn thành</small><b>' + gio(T.Gio) + " h / " + gio(C.Gio) + " h</b><em>→ Tỷ lệ: " + so(tyGio, 1) + "%</em></div>" +
            '<div class="tqns-n tqns-danhgia" style="--tq-k:' + mau("--color-danger", "#dc2626") + '"><small><i class="fas fa-bullseye" aria-hidden="true"></i>Đánh giá nhanh</small><p>' + e(dg) + "</p></div></div>";
        var tongNhom = NHOM.filter(function (g) { return g.ma !== "KHAC" || n(T.KHAC) > 0; });
        var coCau = '<div class="tqns-tron">' + tron("tronNhom") + '<ul class="tqns-chu">' + tongNhom.map(function (g) {
            return '<li style="--tq-k:' + mauNhom(g.ma) + '" title="' + e(g.ten) + '"><i></i><span>' + e(g.ma === "KHAC" ? g.ten : g.ma) + "</span><b>" + so(T[g.ma]) + "</b><em>(" + pt(T[g.ma], T.Tong) + ")</em></li>";
        }).join("") + "</ul></div>";
        var kh = n(T.DinhBien), vt = '<div class="tqns-o3"><div class="tqns-n"><small><i class="fas fa-sitemap" aria-hidden="true"></i>Kế hoạch</small><b>' + (kh ? so(kh) : "—") + '</b></div><div class="tqns-n" style="--tq-k:' + mau("--color-success", "#16a34a") + '"><small><i class="fas fa-user" aria-hidden="true"></i>Thực tế NS01</small><b>' + so(T.NS01) + '</b></div><div class="tqns-n" style="--tq-k:' + mau("--color-success", "#16a34a") + '"><small><i class="fas fa-check-circle" aria-hidden="true"></i>Đạt kế hoạch</small><b>' + (kh ? pt(T.NS01, kh) : "—") + "</b></div></div>" +
            '<div class="tqns-tien" style="--tq-k:' + mau("--color-success", "#16a34a") + ';grid-template-columns:minmax(0,1fr)"><div><i style="width:' + (kh ? Math.min(100, n(T.NS01) * 100 / kh) : 0) + '%"></i></div></div>' + (kh ? "" : '<p class="tqns-ghichu"><i class="fas fa-info-circle" aria-hidden="true"></i><span>Chưa khai báo định biên phòng (Khai báo tổ chức).</span></p>');
        var ky = d.Ky || {};
        var dd = '<div class="tqns-o2"><button type="button" class="tqns-n" data-hop="vang" style="--tq-k:' + mau("--primary-color", "#2563eb") + '"><small><i class="fas fa-user-slash" aria-hidden="true"></i>Vắng mặt</small><b>' + so(T.Vang) + '</b><em>Chưa chấm công</em></button>' +
            '<button type="button" class="tqns-n" data-hop="tre" style="--tq-k:' + mau("--color-warning", "#d97706") + '"><small><i class="fas fa-clock" aria-hidden="true"></i>Đi trễ</small><b>' + so(T.TreHomNay) + "</b><em>Ngày " + e((ky.NgayDiemDanh || "").split("-").reverse().join("/")) + "</em></button></div>" +
            (ky.LaNgayLam ? "" : '<p class="tqns-ghichu"><i class="fas fa-info-circle" aria-hidden="true"></i><span>Cuối tuần — không tính vắng.</span></p>');
        var h = khoi("So sánh với toàn công ty", "fa-balance-scale", ss);
        h += '<div class="tqns-luoi tqns-luoi--3">' + khoi("Cơ cấu theo nhóm nhân sự", "fa-chart-pie", coCau) + khoi("Vị trí việc làm", "fa-user-tie", vt) + khoi("Điểm danh nhân sự hôm nay", "fa-calendar-check", dd) + "</div>";
        h += '<div class="tqns-luoi tqns-luoi--3">' + khoi("Giờ công theo tuần <small>Tổng: " + gio(T.Gio) + " giờ</small>", "fa-chart-bar", '<div class="tqns-bd tqns-bd--nho" data-bd="cotTuan"></div>') +
            khoi("Xu hướng hiệu suất (KPI)", "fa-chart-line", '<div class="tqns-bd tqns-bd--nho" data-bd="duongKpi"></div>') +
            (AN_CP ? "" : khoi("Tổng chi phí nhân sự theo nhóm", "fa-coins", '<div class="tqns-tron" style="grid-template-columns:150px minmax(0,1fr)">' + tron("tronChiPhi", 150) + chuChiPhi(T) + "</div>")) + "</div>";
        h += bangNguoi("Danh sách nhân sự – " + e(pv.TenPhongBan || ""), "fa-list", cotNguoiTQ(), "tqBNguoi");
        return h;
    }
    function locNguoi() {
        var q = boDau(st.loc.q), nh = st.loc.nhom;
        return dsNguoi().filter(function (r) { return (!nh || r.Nhom === nh) && (!q || boDau([r.Ma, r.HoTen, r.ChucVu, r.Nhom].join(" ")).indexOf(q) >= 0); });
    }
    function bangNguoi(tieuDe, ic, cot, id) {
        var ds = locNguoi();
        var cc = '<div class="tqns-cc"><label class="tqns-o"><i class="fas fa-search" aria-hidden="true"></i><input type="search" data-loc-q placeholder="Tìm kiếm…" value="' + e(st.loc.q) + '" aria-label="Tìm nhân sự" /></label>' +
            '<label class="tqns-o"><i class="fas fa-filter" aria-hidden="true"></i><select data-loc-nhom aria-label="Bộ lọc nhóm"><option value="">Tất cả nhóm</option>' +
            NHOM.map(function (g) { return '<option value="' + g.ma + '"' + (st.loc.nhom === g.ma ? " selected" : "") + ">" + e(g.ma === "KHAC" ? g.ten : g.ma + " – " + g.ten) + "</option>"; }).join("") + "</select></label>" + nutXuat(id) + "</div>";
        var opt = { lon: true, dong: function (r) { return 'data-ns="' + e(r.Ma || "") + '" title="Mở hồ sơ ' + e(r.HoTen) + '"'; }, ten: "Danh sach nhan su" };
        st.bn = { id: id, cot: cot, opt: opt };   // ô tìm chỉ vẽ lại bảng, không vẽ lại cả tab (giữ ô tìm + biểu đồ)
        return khoi(tieuDe + ' <small data-bn-so>(' + so(ds.length) + ")</small>", ic, '<div data-bn>' + bang(id, cot, ds, opt) + "</div>", cc);
    }
    var TT = { LAM: ["Đang làm", "--color-success", "#16a34a"], MOI: ["Mới vào", "--primary-color", "#2563eb"], NGHI: ["Đã nghỉ", "--color-danger", "#dc2626"] };
    function cotSTT() { return { t: "STT", c: "giua", f: function (r, i) { return i + 1; }, x: function (r, i) { return i + 1; } }; }
    function cotTen() { return { t: "Họ và tên", f: function (r) { return '<span class="tqns-ten">' + anh(r.Anh, r.HoTen, true) + "<b>" + e(r.HoTen) + "</b></span>"; }, tong: function (ds) { return "Tổng cộng (" + so(ds.length) + " nhân sự)"; }, x: function (r) { return r.HoTen; } }; }
    function cotMa() { return { t: "Mã NS", f: function (r) { return e(r.Ma); } }; }
    function cotNhom() { return { t: "Nhóm NS", c: "giua", f: function (r) { return chip(r.Nhom); }, x: function (r) { return r.Nhom; } }; }
    function cotTT() { return { t: "Trạng thái", f: function (r) { var t = TT[r.TrangThai] || TT.LAM; return '<span style="white-space:nowrap"><i class="tqns-cham" style="--tq-k:' + mau(t[1], t[2]) + '"></i>' + t[0] + "</span>"; }, x: function (r) { return (TT[r.TrangThai] || TT.LAM)[0]; } }; }
    function kpiTB(ds) { var c = ds.filter(function (r) { return r.Kpi != null; }); return c.length ? so(c.reduce(function (s, r) { return s + n(r.Kpi); }, 0) / c.length, 1) + "%" : "—"; }
    function gioChuanKy() {   // công chuẩn = số ngày T2–T6 trong tháng × 8 giờ (cùng quy tắc «Tổng quan theo vai» sp_QCV_TongQuan_CaNhan)
        var ky = st.d.Ky || {}, a = new Date((ky.Tu || "") + "T00:00:00"), b = new Date((ky.Den || "") + "T00:00:00"), so1 = 0;
        if (isNaN(a) || isNaN(b)) return null;
        for (var x = new Date(a); x <= b; x.setDate(x.getDate() + 1)) { var t = x.getDay(); if (t > 0 && t < 6) so1++; }
        return so1 * 8;
    }
    function cotNguoiTQ() {   // 11/12/2026 — cột theo hình 32: công chuẩn · tăng thêm (OT) · hoàn thành · trễ · KPI · chi phí · trạng thái · thao tác
        var gc = gioChuanKy();
        return [cotSTT(), cotMa(), cotTen(), cotNhom(), { t: "Vị trí / Chức danh", f: function (r) { return e(r.ChucVu || "—"); } },
            { t: "Công chuẩn", s: "(h)", c: "so", f: function () { return gc == null ? "—" : gio(gc); }, tong: function (ds) { return gc == null ? "—" : gio(gc * ds.length); }, x: function () { return gc == null ? "" : gc; } },
            { t: "Công tăng thêm", s: "OT (h)", c: "so", f: function (r) { return n(r.GioOT) ? gio(r.GioOT) : "0"; }, tong: tongGio("GioOT"), x: function (r) { return n(r.GioOT); } },
            { t: "Công hoàn thành", s: "(h)", c: "so", f: function (r) { return "<b>" + gio(r.Gio) + "</b>"; }, tong: tongGio("Gio"), x: function (r) { return n(r.Gio); } },
            { t: "Công trễ", s: "(h)", c: "so", f: function (r) { return n(r.GioTre) ? '<span class="tqns-xuong">' + gio(r.GioTre) + "</span>" : "0"; }, tong: tongGio("GioTre"), x: function (r) { return n(r.GioTre); } },
            { t: "KPI", s: "(%)", c: "so", f: function (r) { return r.Kpi == null ? "—" : '<b style="color:' + mau(n(r.Kpi) >= 100 ? "--color-success" : n(r.Kpi) >= 90 ? "--primary-color" : "--color-danger", "#16a34a") + '">' + so(r.Kpi, 1) + "%</b>"; }, tong: kpiTB, x: function (r) { return r.Kpi == null ? "" : n(r.Kpi); } },
            AN_CP ? null : { t: "Chi phí", s: "(tr)", c: "so", f: function (r) { return tr(r.ChiPhi); }, tong: tongTr("ChiPhi"), x: function (r) { return n(r.ChiPhi) / 1e6; } },
            cotTT(),
            { t: "Thao tác", c: "giua", f: function (r) { return '<button type="button" class="btn btn-light tqns-nut-xem" title="Xem hồ sơ ' + e(r.HoTen) + '" aria-label="Xem hồ sơ"><i class="far fa-eye" aria-hidden="true"></i></button>'; } }].filter(Boolean);
    }
    function tabNguoi(t) {
        var ky = st.d.Ky || {}, cot, ten, ic, nut = "";
        if (t === "kpi") {
            ten = "Hiệu suất (KPI) từng nhân sự"; ic = "fa-chart-line"; nut = '<a class="btn btn-light" href="/ThongTinNhanSu/DiemDanhGia"><i class="fas fa-medal" aria-hidden="true"></i>Điểm đánh giá</a>';
            cot = [cotSTT(), cotMa(), cotTen(), cotNhom(), cotTT(),
                { t: "KPI", s: "(%)", c: "so", f: function (r) { return r.Kpi == null ? "—" : "<b>" + so(r.Kpi, 1) + "%</b>"; }, tong: kpiTB, x: function (r) { return r.Kpi == null ? "" : n(r.Kpi); } },
                { t: "Xếp loại", c: "giua", f: function (r) { return e(r.XepLoai || "—"); } },
                { t: "Giờ công", s: "(h)", c: "so", f: function (r) { return gio(r.Gio); }, tong: tongGio("Gio"), x: function (r) { return n(r.Gio); } }];
            return '<div class="tqns-luoi tqns-luoi--2b">' + khoi("Xu hướng KPI 6 tháng", "fa-chart-line", '<div class="tqns-bd" data-bd="duongKpi"></div>') + khoi("Tóm tắt", "fa-bullseye", veDai().replace('class="tqns-dai"', 'class="tqns-dai" style="grid-template-columns:repeat(2,minmax(0,1fr));row-gap:12px"')) + "</div>" + bangNguoi(ten, ic, cot, "tqBNguoiKpi");
        }
        if (t === "gio") {
            ten = "Giờ công & chấm công (tháng " + thangKy() + ")"; ic = "fa-clock";
            cot = [cotSTT(), cotMa(), cotTen(), cotNhom(),
                { t: "Giờ công", s: "hoàn thành (h)", c: "so", f: function (r) { return "<b>" + gio(r.Gio) + "</b>"; }, tong: tongGio("Gio"), x: function (r) { return n(r.Gio); } },
                { t: "Giờ trễ hạn", s: "(h)", c: "so", f: function (r) { return n(r.GioTre) ? '<span class="tqns-xuong">' + gio(r.GioTre) + "</span>" : "0"; }, tong: tongGio("GioTre"), x: function (r) { return n(r.GioTre); } },
                { t: "Đúng hạn", c: "so", f: function (r) { return n(r.Gio) ? pt(n(r.Gio) - n(r.GioTre), r.Gio) : "—"; } },
                { t: "Đi trễ", s: "(lần)", c: "so", f: function (r) { return so(r.DiTre); }, tong: tong("DiTre"), x: function (r) { return n(r.DiTre); } },
                { t: "Thời gian trễ", s: "(phút)", c: "so", f: function (r) { return so(r.PhutTre); }, tong: tong("PhutTre"), x: function (r) { return n(r.PhutTre); } },
                { t: "Hôm nay", c: "giua", f: function (r) { return r.Vang ? '<span class="tqns-xuong">Vắng</span>' : n(r.TreHomNay) ? '<span style="color:var(--tq-canh)">Trễ ' + so(r.TreHomNay) + "'</span>" : "—"; }, x: function (r) { return r.Vang ? "Vắng" : n(r.TreHomNay) ? "Trễ " + r.TreHomNay + " phút" : ""; } }];
            return bangNguoi(ten, ic, cot, "tqBNguoiGio") + ghiChuGio();
        }
        if (t === "chiphi") {
            ten = "Chi phí nhân sự (tháng " + thangKy() + ")"; ic = "fa-coins";
            cot = [cotSTT(), cotMa(), cotTen(), cotNhom(), { t: "Loại nhân viên", f: function (r) { return e(LOAI[r.Loai] || "—"); } },
                { t: "Chi phí", s: "(triệu đồng)", c: "so", f: function (r) { return "<b>" + tr(r.ChiPhi) + "</b>"; }, tong: tongTr("ChiPhi"), x: function (r) { return n(r.ChiPhi) / 1e6; } },
                { t: "Giờ công", s: "(h)", c: "so", f: function (r) { return gio(r.Gio); }, tong: tongGio("Gio"), x: function (r) { return n(r.Gio); } },
                { t: "Chi phí / giờ", s: "(nghìn đồng)", c: "so", f: function (r) { return n(r.Gio) ? so(n(r.ChiPhi) / n(r.Gio) / 1e3) : "—"; } }];
            var T = st.d.Tong || {};
            return '<div class="tqns-luoi tqns-luoi--2b">' + khoi("Cơ cấu chi phí theo nhóm", "fa-chart-pie", '<div class="tqns-tron">' + tron("tronChiPhi") + chuChiPhi(T) + "</div>") +
                khoi("So với toàn công ty", "fa-balance-scale", '<div class="tqns-o2"><div class="tqns-n"><small>Chi phí NS của phòng</small><b>' + tr(T.ChiPhi) + ' tr</b><em>' + pt(T.ChiPhi, (st.d.Cty || {}).ChiPhi) + ' chi phí NS công ty</em></div><div class="tqns-n" style="--tq-k:' + mau("--color-warning", "#d97706") + '"><small>Chiếm tổng chi phí</small><b>' + pt(T.ChiPhi, (st.d.Cty || {}).TongChiPhi) + "</b><em>trên " + tr((st.d.Cty || {}).TongChiPhi) + " tr</em></div></div>") + "</div>" +
                bangNguoi(ten, ic, cot, "tqBNguoiCP");
        }
        // đào tạo
        ten = "Đào tạo – bồi dưỡng (năm " + ky.Nam + ")"; ic = "fa-graduation-cap";
        cot = [cotSTT(), cotMa(), cotTen(), cotNhom(), { t: "Chức danh / Vị trí", f: function (r) { return e(r.ChucVu || "—"); } },
            { t: "Lượt đào tạo", s: "(năm " + ky.Nam + ")", c: "so", f: function (r) { return n(r.DaoTao) ? "<b>" + so(r.DaoTao) + "</b>" : "0"; }, tong: tong("DaoTao"), x: function (r) { return n(r.DaoTao); } }];
        return bangNguoi(ten, ic, cot, "tqBNguoiDT");
    }
    function tabCoCauPhong() {
        var T = st.d.Tong || {}, ds = dsNguoi().filter(function (r) { return r.TrangThai !== "NGHI"; });
        var loai = {}; ds.forEach(function (r) { var k = r.Nhom + "|" + (r.Loai || 0); (loai[k] = loai[k] || { Nhom: r.Nhom, Loai: r.Loai, So: 0, ChiPhi: 0 }); loai[k].So++; loai[k].ChiPhi += n(r.ChiPhi); });
        var dsL = Object.keys(loai).map(function (k) { return loai[k]; }).sort(function (a, b) { return a.Nhom < b.Nhom ? -1 : a.Nhom > b.Nhom ? 1 : b.So - a.So; });
        var cot = [cotNhom(), { t: "Loại nhân viên", f: function (r) { return e(LOAI[r.Loai] || "Chưa phân loại"); }, tong: function () { return "Tổng cộng"; } },
            { t: "Số người", c: "so", f: function (r) { return "<b>" + so(r.So) + "</b>"; }, tong: tong("So"), x: function (r) { return r.So; } },
            { t: "Tỷ lệ", c: "so", f: function (r) { return pt(r.So, T.Tong); } },
            AN_CP ? null : { t: "Chi phí", s: "(triệu đồng)", c: "so", f: function (r) { return tr(r.ChiPhi); }, tong: tongTr("ChiPhi"), x: function (r) { return r.ChiPhi / 1e6; } }].filter(Boolean);
        var tongNhom = NHOM.filter(function (g) { return g.ma !== "KHAC" || n(T.KHAC) > 0; });
        var cn = [cotSTT(), cotMa(), cotTen(), cotNhom(), { t: "Loại nhân viên", f: function (r) { return e(LOAI[r.Loai] || "—"); } }, { t: "Chức danh / Vị trí", f: function (r) { return e(r.ChucVu || "—"); } }, cotTT()];
        return '<div class="tqns-luoi tqns-luoi--2b">' + khoi("Cơ cấu theo nhóm", "fa-chart-pie", '<div class="tqns-tron">' + tron("tronNhom") + '<ul class="tqns-chu">' + tongNhom.map(function (g) {
            return '<li style="--tq-k:' + mauNhom(g.ma) + '"><i></i><span>' + e(g.ma === "KHAC" ? g.ten : g.ma + " – " + g.ten) + "</span><b>" + so(T[g.ma]) + "</b><em>(" + pt(T[g.ma], T.Tong) + ")</em></li>";
        }).join("") + "</ul></div>") + khoi("Nhóm × loại nhân viên", "fa-layer-group", bang("tqBLoai", cot, dsL, { ten: "Co cau nhom loai" }), nutXuat("tqBLoai")) + "</div>" +
            bangNguoi("Nhân sự theo nhóm", "fa-users", cn, "tqBNguoiCC");
    }
    function tabViTri() {
        var T = st.d.Tong || {}, ds = st.d.ViTri || [], kh = n(T.DinhBien);
        var cot = [{ t: "Chức vụ / Vị trí", f: function (r) { return '<span class="tqns-ten"><i class="fas fa-user-tie" aria-hidden="true"></i><b>' + e(r.ChucVu) + "</b></span>"; }, tong: function () { return "Tổng cộng"; }, x: function (r) { return r.ChucVu; } },
            { t: "Số người", s: "(đang làm)", c: "so", f: function (r) { return "<b>" + so(r.So) + "</b>"; }, tong: tong("So"), x: function (r) { return n(r.So); } },
            { t: "Trong đó NS01", c: "so", f: function (r) { return so(r.NS01); }, tong: tong("NS01"), x: function (r) { return n(r.NS01); } },
            { t: "NS02 – NS04", c: "so", f: function (r) { return so(n(r.So) - n(r.NS01)); }, tong: function (a) { return so(a.reduce(function (s, r) { return s + n(r.So) - n(r.NS01); }, 0)); } }];
        return '<div class="tqns-luoi tqns-luoi--2b">' + khoi("Kế hoạch & thực tế", "fa-sitemap", veViTriTien(T)) +
            khoi("Đạt kế hoạch", "fa-check-circle", '<div class="tqns-o3"><div class="tqns-n"><small>Kế hoạch (định biên)</small><b>' + (kh ? so(kh) : "—") + '</b></div><div class="tqns-n" style="--tq-k:' + mau("--color-success", "#16a34a") + '"><small>Thực tế NS01</small><b>' + so(T.NS01) + '</b></div><div class="tqns-n" style="--tq-k:' + mau("--color-success", "#16a34a") + '"><small>Đạt</small><b>' + (kh ? pt(T.NS01, kh) : "—") + "</b></div></div>") + "</div>" +
            khoi("Nhân sự theo vị trí việc làm", "fa-user-tie", bang("tqBViTri", cot, ds, { lon: true, ten: "Vi tri viec lam" }), '<a class="btn btn-light" href="/ViTriViecLam/Index"><i class="fas fa-sitemap" aria-hidden="true"></i>Vị trí việc làm</a>' + nutXuat("tqBViTri"));
    }

    /* ---------- biểu đồ (Kendo Chart) ---------- */
    function veBieuDo() {
        var d = st.d, T = d.Tong || {}, chu = mau("--text-color-1", "#64748b"), luoi = mau("--border-color", "#e5e7eb"), font = "12px " + (getComputedStyle(document.body).fontFamily || "sans-serif");
        Array.prototype.forEach.call(NOI.querySelectorAll("[data-bd]"), function (el) {
            var loai = el.getAttribute("data-bd"), cfg = null;
            var nen = { background: "transparent", chartArea: { background: "transparent", margin: 0 }, legend: { visible: false }, transitions: false };
            if (loai === "tronNhom" || loai === "tronChiPhi") {
                var cp = loai === "tronChiPhi", ds = NHOM.filter(function (g) { return n(cp ? T["Chi" + g.ma] : T[g.ma]) > 0; }).map(function (g) { return { category: g.ma, value: n(cp ? T["Chi" + g.ma] : T[g.ma]), color: mauNhom(g.ma) }; });
                if (!ds.length) ds = [{ category: "", value: 1, color: luoi }];
                cfg = $.extend(true, {}, nen, {
                    seriesDefaults: { type: "donut", holeSize: Math.max(24, Math.round((Math.min(el.clientWidth, el.clientHeight) || 170) * 0.27)),   // lỗ theo cỡ khung: vòng dày ~ 1/4 bán kính
                     startAngle: 90, overlay: { gradient: "none" } },
                    series: [{ data: ds, field: "value", categoryField: "category", colorField: "color", border: { width: 2, color: mau("--bg-color-white", "#fff") } }],
                    tooltip: { visible: true, template: cp ? "#= category #: #= kendo.toString(value / 1e6, 'n1') # tr" : "#= category #: #= value # người" }
                });
            } else if (loai === "cotChiPhi") {
                var dp = dsPhong().filter(function (r) { return n(r.ChiPhi) !== 0; }).slice(0, 12);
                cfg = $.extend(true, {}, nen, {
                    seriesDefaults: { type: "column", gap: .6, overlay: { gradient: "none" }, labels: { visible: true, position: "outsideEnd", font: font, color: chu, template: "#= kendo.toString(value, 'n1') #" } },
                    series: [{ data: dp.map(function (r) { return Math.round(n(r.ChiPhi) / 1e5) / 10; }), color: mau("--primary-color", "#2563eb") }],
                    categoryAxis: { categories: dp.map(function (r) { return r.Ten; }), labels: { font: font, color: chu, rotation: dp.length > 5 ? -35 : 0, template: "#= value.length > 16 ? value.substring(0, 15) + '…' : value #" }, majorGridLines: { visible: false }, line: { color: luoi } },
                    valueAxis: { labels: { font: font, color: chu }, majorGridLines: { color: luoi }, line: { visible: false } },
                    tooltip: { visible: true, template: "#= category #: #= kendo.toString(value, 'n1') # tr" }
                });
            } else if (loai === "cotTuan") {
                var tu = d.GioTuan || [];
                cfg = $.extend(true, {}, nen, {
                    seriesDefaults: { type: "column", gap: .7, overlay: { gradient: "none" }, labels: { visible: true, position: "outsideEnd", font: font, color: chu, template: "#= kendo.toString(value, 'n0') # h" } },
                    series: [{ data: tu.map(function (x) { return n(x.Gio); }), color: mau("--color-warning", "#f97316") }],
                    categoryAxis: { categories: tu.map(function (x) { return "Tuần " + x.Tuan; }), labels: { font: font, color: chu }, majorGridLines: { visible: false }, line: { color: luoi } },
                    valueAxis: { labels: { font: font, color: chu }, majorGridLines: { color: luoi }, line: { visible: false } },
                    tooltip: { visible: true, template: "#= category #: #= kendo.toString(value, 'n1') # giờ" }
                });
            } else if (loai === "duongKpi") {
                var xh = d.KpiXuHuong || [], co = xh.some(function (x) { return x.Kpi != null || x.KpiCty != null; });
                if (!co) { el.innerHTML = '<div class="tqns-rong" style="height:100%">Chưa có điểm tháng trong 6 tháng gần nhất</div>'; return; }
                var phamVi = laPhong() || (d.PhamVi && d.PhamVi.DonViId);
                var ser = [{ name: phamVi ? "Phạm vi đang xem" : "Toàn công ty", data: xh.map(function (x) { return x.Kpi == null ? null : n(x.Kpi); }), color: mau("--color-danger", "#dc2626") }];
                if (phamVi) ser.push({ name: "Toàn công ty", data: xh.map(function (x) { return x.KpiCty == null ? null : n(x.KpiCty); }), color: mau("--text-color-1", "#94a3b8"), dashType: "dash", labels: { visible: false } });
                cfg = $.extend(true, {}, nen, {
                    legend: { visible: !!phamVi, position: "bottom", labels: { font: font, color: chu } },
                    seriesDefaults: { type: "line", missingValues: "gap", markers: { visible: true, size: 7 }, labels: { visible: true, font: font, color: chu, template: "#= kendo.toString(value, 'n1') #%" } },
                    series: ser,
                    categoryAxis: { categories: xh.map(function (x) { return "T" + x.Thang + "/" + (el.clientWidth < 420 ? String(x.Nam).slice(-2) : x.Nam); }), /* khung hẹp: T11/26 */ labels: { font: font, color: chu }, majorGridLines: { visible: false }, line: { color: luoi } },
                    valueAxis: { labels: { font: font, color: chu, template: "#= value #%" }, majorGridLines: { color: luoi }, line: { visible: false } },
                    tooltip: { visible: true, template: "#= series.name # · #= category #: #= kendo.toString(value, 'n1') #%" }
                });
            }
            if (cfg) { var old = $(el).data("kendoChart"); if (old) old.destroy(); $(el).kendoChart(cfg); }
        });
    }

    /* ---------- hộp danh sách (đi trễ / vắng) ---------- */
    function moHop(loai) {
        var d = st.d, ds = loai === "vang" ? (d.VangHomNay || []) : (d.TreHomNay || []), ky = d.Ky || {};
        var tieuDe = (loai === "vang" ? "Vắng mặt" : "Đi trễ") + " ngày " + (ky.NgayDiemDanh || "").split("-").reverse().join("/") + " (" + ds.length + ")";
        var noi = ds.length ? '<table class="tqns-bang"><tbody>' + ds.map(function (x, i) {
            return "<tr><td class=\"giua\" style=\"width:40px\">" + (i + 1) + '</td><td><span class="tqns-ten">' + anh(x.Anh, x.HoTen, true) + "<b>" + e(x.HoTen) + "</b></span></td><td class=\"so\">" + (loai === "vang" ? e(x.PhongBan || "") : so(x.Phut) + " phút") + "</td></tr>";
        }).join("") + "</tbody></table>" : '<div class="tqns-rong">Không có ai</div>';
        var hop = document.createElement("div");
        hop.className = "tqns-hop"; hop.setAttribute("role", "dialog"); hop.setAttribute("aria-modal", "true");
        hop.innerHTML = '<div><header><b>' + e(tieuDe) + '</b><button type="button" data-dong aria-label="Đóng">✕</button></header><div class="tqns-hop-noi">' + noi + "</div></div>";
        function dong() { hop.remove(); document.removeEventListener("keydown", phim); }
        function phim(ev) { if (ev.key === "Escape") dong(); }
        hop.addEventListener("click", function (ev) { if (ev.target === hop || ev.target.closest("[data-dong]")) dong(); });
        document.addEventListener("keydown", phim);
        document.body.appendChild(hop);
        hop.querySelector("[data-dong]").focus();
    }

    /* ---------- sự kiện ---------- */
    TABS.addEventListener("click", function (ev) { if (ev.target.closest("[data-tab-them]")) { st.themTab = !TABS.querySelector(".tqns-tab-them:not([hidden])"); ve(); return; } var b = ev.target.closest("[data-tab]"); if (!b) return; st.tab = b.getAttribute("data-tab"); veTab(); });
    NOI.addEventListener("click", function (ev) {
        var t = ev.target, b;
        if ((b = t.closest("[data-xuat]"))) { xuatExcel(b.getAttribute("data-xuat")); return; }
        if ((b = t.closest("[data-hop]"))) { moHop(b.getAttribute("data-hop")); return; }
        if ((b = t.closest("[data-mo-bd]"))) { st.loc.bd = b.getAttribute("data-mo-bd"); st.tab = "biendong"; veTab(); return; }
        if ((b = t.closest("[data-loc-bd]"))) { st.loc.bd = b.getAttribute("data-loc-bd"); veTab(); return; }
        if ((b = t.closest("tr[data-pb]"))) { chonPhong(b.getAttribute("data-pb")); return; }
        if ((b = t.closest("tr[data-ns]")) && b.getAttribute("data-ns")) { w.open("/ThongTinNhanSu/Index?q=" + encodeURIComponent(b.getAttribute("data-ns")), "_blank"); }
    });
    var hen = 0;
    NOI.addEventListener("input", function (ev) {
        if (!ev.target.matches("[data-loc-q]")) return;
        st.loc.q = ev.target.value; clearTimeout(hen);
        hen = setTimeout(function () {
            var hop = NOI.querySelector("[data-bn]"), so2 = NOI.querySelector("[data-bn-so]"), ds = locNguoi();
            if (!hop || !st.bn) { veTab(); return; }
            hop.innerHTML = bang(st.bn.id, st.bn.cot, ds, st.bn.opt);
            if (so2) so2.textContent = "(" + so(ds.length) + ")";
            $(w).trigger("resize");   // layout-2 tính lại lấp đầy cho bảng mới
        }, 250);
    });
    NOI.addEventListener("change", function (ev) { if (ev.target.matches("[data-loc-nhom]")) { st.loc.nhom = ev.target.value; veTab(); } });
    var nutLm = document.getElementById("tqnsLamMoi"), nutXbc = document.getElementById("tqnsXuat"), nutCty = document.getElementById("tqnsVeCty");
    if (nutLm) nutLm.addEventListener("click", function () { tai(); });
    if (nutXbc) nutXbc.addEventListener("click", function () { xuatBaoCao(); });
    if (nutCty) nutCty.addEventListener("click", function () { SEL.value = ""; st.tab = ""; st.loc = { q: "", nhom: "", bd: "" }; tai(); });
    THANG.addEventListener("change", function () { if (/^\d{4}-\d{2}$/.test(THANG.value)) tai(); });
    SEL.addEventListener("change", function () { st.tab = ""; st.loc = { q: "", nhom: "", bd: "" }; tai(); });
    var hoan = 0;
    $(w).on("resize.tqns", function () { clearTimeout(hoan); hoan = setTimeout(function () { kendo.resize($(NOI)); }, 150); });

    /* ---------- khởi động ---------- */
    var u = thamSoUrl(), nay = new Date();
    THANG.value = /^\d{4}-\d{2}$/.test(u.thang) ? u.thang : nay.getFullYear() + "-" + ("0" + (nay.getMonth() + 1)).slice(-2);
    if (u.pb) SEL.setAttribute("data-chon", "pb:" + u.pb); else if (u.dv) SEL.setAttribute("data-chon", "dv:" + u.dv);
    if (u.pb || u.dv) { var o = document.createElement("option"); o.value = u.pb ? "pb:" + u.pb : "dv:" + u.dv; o.textContent = "…"; SEL.appendChild(o); SEL.value = o.value; }
    st.tab = u.tab || "";
    tai();
})(window, window.jQuery);
