/* 06/12/2026 — Chấm công – Thu nhập › Tổng thu nhập (/Luong/TongThuNhap, phân hệ Lương)
   Một lần gọi /Luong/TncnApi/tong-thu-nhap (sp_HR_Luong_TongThuNhap) → vẽ:
     6 thẻ số · donut cơ cấu chi theo nhóm NS · tỷ trọng NS01+NS02 / NS03+NS04 · cột + đường biến động theo tháng ·
     bảng 3 tab (phòng ban / nhóm NS / cá nhân) có dòng tổng · donut tỷ trọng chi nhân sự / tổng chi công ty · thông tin nổi bật.
   Nhóm NS01–NS04 = ánh xạ LoaiNhanVienId dùng chung với Tổng quan nhân sự (HT_CAUHINH_CHUNG «NS_NHOM_TONGQUAN»).
   Kendo Chart 2021.2.511 (đã nạp ở _Layout), màu theo biến theme. Trạng thái bộ lọc trên URL. */
(function (w, $) {
    "use strict";
    var R = document.getElementById("ttn");
    if (!R || !$) return;
    var NOI = document.getElementById("ttnNoi"), THE = document.getElementById("ttnThe");
    var TU = document.getElementById("ttnTu"), DEN = document.getElementById("ttnDen"), DT = document.getElementById("ttnDt"),
        PB = document.getElementById("ttnPb"), NS = document.getElementById("ttnNs"), TIM = document.getElementById("ttnTim"), NHANH = document.getElementById("ttnNhanh");
    var st = { d: null, bang: "phong", q: "", ma: 0, nhanh: "nam" };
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
    function dong(v) { return so(v) + " đ"; }
    function ty(v) { return so(n(v) / 1e9, 2) + " tỷ"; }
    function gon(v) { var x = Math.abs(n(v)); return x >= 1e9 ? ty(v) : x >= 1e6 ? so(n(v) / 1e6, 1) + " tr" : so(v); }
    function pt(a, b, d) { return n(b) ? so(n(a) * 100 / n(b), d == null ? 1 : d) + "%" : "—"; }
    function mau(bien, fb) { var v = getComputedStyle(document.documentElement).getPropertyValue(bien).trim(); return v && w.CSS && CSS.supports("color", v) ? v : fb; }
    function gNhom(ma) { return NHOM.filter(function (x) { return x.ma === ma; })[0] || NHOM[4]; }
    function mauNhom(ma) { var g = gNhom(ma); return mau(g.bien, g.fb); }
    function tenNhom(ma) { var d = st.d && (st.d.Nhom || []).filter(function (x) { return x.Ma === ma; })[0]; return (d && d.Ten) || gNhom(ma).ten; }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function ngayVn(s) { var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(s || ""); return m ? m[3] + "/" + m[2] + "/" + m[1] : ""; }
    function chip(ma) { return ma ? '<span class="ttn-chip" style="--ttn-k:' + mauNhom(ma) + '">' + e(ma === "KHAC" ? "Chưa PL" : ma) + "</span>" : ""; }

    /* ---------- bộ lọc + URL ---------- */
    function khoang(k) {
        var h = new Date(), y = h.getFullYear(), m = h.getMonth();
        if (k === "thang") return [new Date(y, m, 1), new Date(y, m + 1, 0)];
        if (k === "quy") { var q = Math.floor(m / 3) * 3; return [new Date(y, q, 1), new Date(y, q + 3, 0)]; }
        return [new Date(y, 0, 1), new Date(y, 11, 31)];
    }
    function datO(o, v) { o.value = v; $(o).trigger("change.sbvi"); try { var k = $(o).data("kendoDatePicker") || $(o).siblings("input").data("kendoDatePicker"); if (k) k.value(new Date(v + "T00:00:00")); } catch (x) { } }
    function datNhanh(k) {
        st.nhanh = k;
        NHANH.querySelectorAll("button").forEach(function (b) { b.setAttribute("aria-pressed", String(b.getAttribute("data-k") === k)); });
        if (k === "tuy") { try { TU.focus(); } catch (x) { } return; }
        var r = khoang(k); datO(TU, iso(r[0])); datO(DEN, iso(r[1]));
    }
    function nhanDang() {
        var ks = ["thang", "quy", "nam"];
        for (var i = 0; i < ks.length; i++) { var r = khoang(ks[i]); if (TU.value === iso(r[0]) && DEN.value === iso(r[1])) return ks[i]; }
        return "tuy";
    }
    function ghiUrl() {
        var q = new URLSearchParams(location.search);
        [["tu", TU.value], ["den", DEN.value], ["dt", DT.value], ["pb", PB.value], ["ns", NS.value], ["bang", st.bang === "phong" ? "" : st.bang]].forEach(function (x) { if (x[1]) q.set(x[0], x[1]); else q.delete(x[0]); });
        history.replaceState(null, "", location.pathname + "?" + q.toString());
    }
    function docUrl() {
        var q = new URLSearchParams(location.search), r = khoang("nam");
        TU.value = /^\d{4}-\d{2}-\d{2}$/.test(q.get("tu") || "") ? q.get("tu") : iso(r[0]);
        DEN.value = /^\d{4}-\d{2}-\d{2}$/.test(q.get("den") || "") ? q.get("den") : iso(r[1]);
        ["dt", "pb", "ns"].forEach(function (k) { var v = q.get(k) || "", o = { dt: DT, pb: PB, ns: NS }[k]; if (v) { o.setAttribute("data-chon", v); if (k === "dt") o.value = v; } });
        if (/^(phong|nhom|canhan)$/.test(q.get("bang") || "")) st.bang = q.get("bang");
        datNhanh(nhanDang());
    }
    function chonO(o, ds, tatCa) {
        var cu = o.value || o.getAttribute("data-chon") || "";
        o.innerHTML = '<option value="">' + e(tatCa) + "</option>" + ds.map(function (x) { return '<option value="' + e(x[0]) + '">' + e(x[1]) + "</option>"; }).join("");
        if (cu) { var t = Array.prototype.filter.call(o.options, function (x) { return x.value.toLowerCase() === cu.toLowerCase(); })[0]; if (t) o.value = t.value; else if (o.getAttribute("data-chon")) o.value = ""; }
        o.removeAttribute("data-chon");
    }

    /* ---------- tải ---------- */
    function tai() {
        if (TU.value && DEN.value && TU.value > DEN.value) { var t = TU.value; datO(TU, DEN.value); datO(DEN, t); }
        var ts = { TuNgay: TU.value, DenNgay: DEN.value, DoiTuong: DT.value || null, PhongBanId: PB.value || PB.getAttribute("data-chon") || null, NhanSuId: NS.value || NS.getAttribute("data-chon") || null };
        var ma = ++st.ma;
        NOI.innerHTML = '<div class="ttn-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang tổng hợp số liệu…</div>';
        ghiUrl();
        $.ajax({ url: "/Luong/TncnApi/tong-thu-nhap?sbph=luong", type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify(ts) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu."); })
            .then(function (d) {
                if (ma !== st.ma) return;
                st.d = d || {};
                chonO(DT, (st.d.Nhom || []).filter(function (x) { return x.Ma !== "KHAC"; }).map(function (x) { return [x.Ma, x.Ma + " · " + x.Ten]; }).concat([["KHAC", "Chưa phân loại"]]), "Tất cả (NS01–NS04)");
                chonO(PB, (st.d.DsPhongBan || []).map(function (x) { return [x.Id, x.Ten]; }), "Tất cả");
                chonO(NS, (st.d.DsNhanSu || []).map(function (x) { return [x.Id, (x.Ma ? x.Ma + " · " : "") + x.HoTen]; }), "Tất cả");
                ve();
            }, function (err) {
                if (ma !== st.ma) return;
                THE.innerHTML = "";
                var m = typeof err === "string" ? err : (err && (err.responseJSON && err.responseJSON.Message || err.statusText)) || "";
                NOI.innerHTML = '<div class="ttn-rong ttn-loi"><i class="fas fa-exclamation-triangle" aria-hidden="true"></i> Không tải được số liệu: ' + e(String(m).slice(0, 300)) + "</div>";
            });
    }

    /* ---------- vẽ ---------- */
    function the(ic, mauK, nhan, gt, phu, title) {
        return '<div class="ttn-k" style="--ttn-k:' + mauK + '"' + (title ? ' title="' + e(title) + '"' : "") + '><i class="' + ic + '" aria-hidden="true"></i><div><small>' + e(nhan) + "</small><b>" + gt + "</b>" + (phu ? "<em>" + phu + "</em>" : "") + "</div></div>";
    }
    function ve() {
        var d = st.d, t = d.Tong || {}, c = mau("--primary-color", "#2563eb");
        THE.innerHTML =
            the("fas fa-users", c, "Tổng nhân sự", so(t.SoNguoi), "(" + so(t.NS01) + " NS cố định, " + so(t.Khac) + " CTV/khác)", "Người có thu nhập trong kỳ") +
            the("fas fa-coins", c, "Tổng chi cho nhân sự", dong(t.ChiNS), "gồm BH công ty đóng " + gon(t.BhDn), "Tổng thu nhập + BH công ty đóng (BHXH, BHYT, BHTN, KPCĐ phần đơn vị)") +
            the("fas fa-hand-holding-usd", c, "Tổng thu nhập", dong(t.ThuNhap), n(t.TamUngDA) ? "không gồm tạm ứng dự án " + gon(t.TamUngDA) : "", "Bảng lương: tổng thu nhập (không gồm tạm ứng dự án — tiền ứng để chi dự án) · khoán/CTV/thời vụ: thành tiền") +
            the("far fa-calendar-check", c, "Thực nhận", dong(t.ThucNhan), pt(t.ThucNhan, t.ThuNhap) + " tổng thu nhập", "Thực lĩnh + tạm ứng đã nhận") +
            the("fas fa-gift", c, "Tổng thưởng", dong(t.Thuong), "KPI + thưởng khác") +
            the("fas fa-shield-alt", c, "Tổng giảm trừ (BH, thuế, khác)", dong(t.GiamTru), "BH " + gon(t.BH) + " · thuế " + gon(t.Thue) + " · khác " + gon(t.Khac2));
        var coSo = n(t.ThuNhap) || n(t.GiamTru);
        NOI.innerHTML =
            '<div class="ttn-luoi ttn-luoi--3">' +
            khoi("ttnCoCau", "fas fa-chart-pie", "Cơ cấu chi theo nhóm nhân sự", "(theo NS)", '<div class="ttn-donut"><div class="ttn-bd" id="ttnBdCoCau"></div><ul class="ttn-chu" id="ttnChuCoCau"></ul></div>') +
            khoi("ttnTyTrong", "fas fa-layer-group", "Tỷ trọng chi theo nhóm NS", "", '<div id="ttnTT"></div>') +
            khoi("ttnThang", "fas fa-chart-bar", "Biến động thu nhập theo tháng", "", '<div class="ttn-bd ttn-bd--cot" id="ttnBdThang"></div>') +
            "</div>" +
            '<div class="ttn-luoi ttn-luoi--2">' +
            '<div class="ttn-khoi ttn-khoi--bang"><div class="ttn-khoi-dau"><div class="ttn-gat" id="ttnBangGat" role="group" aria-label="Bảng tổng hợp">' +
            [["phong", "Tổng hợp theo phòng ban", "fas fa-building"], ["nhom", "Theo nhóm NS (NS01–NS04)", "fas fa-layer-group"], ["canhan", "Theo cá nhân", "far fa-user"]].map(function (x) {
                return '<button type="button" data-b="' + x[0] + '" aria-pressed="' + (x[0] === st.bang) + '"><i class="' + x[2] + '" aria-hidden="true"></i>' + x[1] + "</button>";
            }).join("") + '</div></div><div class="ttn-boc" id="ttnBang"></div></div>' +
            '<div class="ttn-cot">' +
            khoi("ttnTyCty", "fas fa-bullseye", "Tỷ trọng chi nhân sự / tổng chi công ty", "", '<div class="ttn-donut ttn-donut--nho"><div class="ttn-bd ttn-bd--nho" id="ttnBdCty"></div><ul class="ttn-chu" id="ttnChuCty"></ul></div>') +
            khoi("ttnNoiBat", "fas fa-star", "Thông tin nổi bật", "", '<ul class="ttn-nb" id="ttnNb"></ul>') +
            "</div></div>";
        if (!coSo && !n(t.SoNguoi)) {
            NOI.querySelectorAll(".ttn-bd, #ttnTT, #ttnNb").forEach(function (x) { x.innerHTML = '<div class="ttn-rong">Không có dữ liệu</div>'; });
            veBang(); ganSuKien(); return;
        }
        veCoCau(); veTyTrong(); veThang(); veCty(); veNoiBat(); veBang(); ganSuKien();
    }
    function khoi(id, ic, ten, phu, than) {
        return '<div class="ttn-khoi" id="' + id + '"><div class="ttn-khoi-dau"><h2><i class="' + ic + '" aria-hidden="true"></i>' + e(ten) + (phu ? " <small>" + e(phu) + "</small>" : "") + "</h2></div>" + than + "</div>";
    }
    function bieuDo(id, cfg) {
        var el = document.getElementById(id); if (!el || !w.kendo || !$.fn.kendoChart) return;
        var cu = $(el).data("kendoChart"); if (cu) cu.destroy();
        $(el).kendoChart($.extend(true, { chartArea: { background: "transparent", margin: 2 }, legend: { visible: false }, transitions: false }, cfg));
    }
    function donut(id, ds, tong, nhanGiua, phuGiua) {
        bieuDo(id, {
            seriesDefaults: { type: "donut", holeSize: 0, startAngle: 90 },
            series: [{ data: ds.map(function (x) { return { category: x.ten, value: x.gt, color: x.mau }; }),
                labels: { visible: true, position: "center", background: "transparent", color: mau("--xl-on", "#fff"), font: "600 11px sans-serif", template: function (x) { return x.percentage >= 0.06 ? so(x.percentage * 100, 1) + "%" : ""; } } }],
            tooltip: { visible: true, template: function (x) { return e(x.category) + ": " + dong(x.value) + " (" + so(x.percentage * 100, 1) + "%)"; } }
        });
        var el = document.getElementById(id);
        // lỗ theo cỡ khung (lỗ cố định quá nhỏ ở khung lớn) + chữ giữa
        var c = el && $(el).data("kendoChart");
        if (c) { var kt = Math.min(el.clientWidth, el.clientHeight); c.options.series[0].holeSize = Math.max(26, Math.round(kt * 0.26)); c.options.series[0].size = Math.max(16, Math.round(kt * 0.2)); c.refresh(); }
        if (el) { var g = document.createElement("div"); g.className = "ttn-giua"; g.innerHTML = "<b>" + nhanGiua + "</b><small>" + e(phuGiua) + "</small>"; el.appendChild(g); }
    }
    function veCoCau() {
        var t = st.d.Tong || {}, nh = st.d.TheoNhom || [];
        var ds = NHOM.map(function (g) { var x = nh.filter(function (r) { return r.Ma === g.ma; })[0]; return { ma: g.ma, ten: g.ma + " · " + tenNhom(g.ma), gt: n(x && x.ChiNS), mau: mauNhom(g.ma) }; })
            .filter(function (x) { return x.gt || x.ma !== "KHAC"; });
        donut("ttnBdCoCau", ds.filter(function (x) { return x.gt > 0; }), t.ChiNS, so(n(t.ChiNS) / 1e9, 2), "Tỷ đồng (chi cho nhân sự)");
        document.getElementById("ttnChuCoCau").innerHTML = ds.map(function (x) {
            return '<li><i style="background:' + x.mau + '"></i><span>' + e(x.ma === "KHAC" ? "Chưa PL" : x.ma) + ':</span><b>' + gon(x.gt) + "</b><em>(" + pt(x.gt, t.ChiNS) + ")</em></li>";
        }).join("");
    }
    function veTyTrong() {
        var nh = st.d.TheoNhom || [], t = st.d.Tong || {};
        function tong(ms) { return nh.filter(function (r) { return ms.indexOf(r.Ma) >= 0; }).reduce(function (s, r) { return s + n(r.ChiNS); }, 0); }
        var a = tong(["NS01", "NS02"]), b = tong(["NS03", "NS04"]), k = tong(["KHAC"]), s = a + b + k, c1 = mau("--primary-color", "#2563eb");
        var pa = s ? a * 100 / s : 0, pb = s ? b * 100 / s : 0, pk = s ? k * 100 / s : 0;
        document.getElementById("ttnTT").innerHTML =
            '<div class="ttn-tt-so">NS01 + NS02: <b>' + (s ? so(pa, 1) + "%" : "—") + "</b></div>" +
            '<div class="ttn-tt-thanh" role="img" aria-label="NS01+NS02 ' + so(pa, 1) + '%, NS03+NS04 ' + so(pb, 1) + '%">' +
            (pa ? '<span style="width:' + pa + '%;background:' + c1 + '">' + (pa >= 12 ? so(pa, 1) + "%" : "") + "</span>" : "") +
            (pb ? '<span class="ttn-tt-b" style="width:' + pb + '%">' + (pb >= 12 ? so(pb, 1) + "%" : "") + "</span>" : "") +
            (pk ? '<span style="width:' + pk + '%;background:' + mauNhom("KHAC") + '" title="Chưa phân loại ' + so(pk, 1) + '%"></span>' : "") + "</div>" +
            '<ul class="ttn-chu ttn-chu--ngang"><li><i style="background:' + c1 + '"></i><span>NS01 + NS02:</span><b>' + gon(a) + '</b></li><li><i class="ttn-tt-b"></i><span>NS03 + NS04:</span><b>' + gon(b) + "</b></li>" +
            (k ? '<li><i style="background:' + mauNhom("KHAC") + '"></i><span>Chưa PL:</span><b>' + gon(k) + "</b></li>" : "") + "</ul>" +
            '<p class="ttn-ghi">Nhóm theo loại nhân viên tại từng tháng — cùng cách phân nhóm với Tổng quan nhân sự.</p>';
    }
    function veThang() {
        var ds = st.d.TheoThang || [], nhieuNam = ds.length && ds[0].Nam !== ds[ds.length - 1].Nam;
        var c = mau("--primary-color", "#2563eb");
        bieuDo("ttnBdThang", {
            legend: { visible: true, position: "bottom", labels: { font: "12px sans-serif" } },
            categoryAxis: { categories: ds.map(function (x) { return "T" + x.Thang + (nhieuNam ? "/" + String(x.Nam).slice(2) : ""); }), majorGridLines: { visible: false }, labels: { font: "12px sans-serif" } },
            valueAxis: { labels: { template: function (x) { return so(x.value / 1e9, 2); }, font: "11px sans-serif" }, title: { text: "Tỷ đồng", font: "12px sans-serif" }, line: { visible: false } },
            series: [
                { type: "column", name: "Chi cho nhân sự", data: ds.map(function (x) { return n(x.ChiNS); }), color: c, opacity: 0.28, gap: 0.6, border: { width: 0 } },
                { type: "line", name: "Thực nhận", data: ds.map(function (x) { return n(x.ThucNhan); }), color: c, width: 2.5, markers: { visible: true, size: 6, background: c } }
            ],
            tooltip: { visible: true, shared: true, template: function (x) { return e(x.series.name) + ": " + dong(x.value); } }
        });
    }
    function veCty() {
        var t = st.d.Tong || {}, ns = n(t.ChiNSCty), cty = ns + n(t.ChiKhac), loc = (st.d.Ky || {}).DangLoc, c = mau("--primary-color", "#2563eb");
        var phan = loc ? n(t.ChiNS) : ns;
        donut("ttnBdCty", [{ ten: loc ? "Chi nhân sự (đang lọc)" : "Chi nhân sự", gt: phan, mau: c }, { ten: "Chi khác của công ty", gt: Math.max(0, cty - phan), mau: mau("--chart-7", "#C7D2EC") }],
            cty, pt(phan, cty), "");
        document.getElementById("ttnChuCty").innerHTML =
            '<li><i style="background:' + c + '"></i><span>' + (loc ? "Chi NS (đang lọc)" : "Chi nhân sự") + ':</span><b>' + gon(phan) + "</b></li>" +
            '<li><i style="background:#c7d4ee"></i><span>Tổng chi công ty:</span><b>' + gon(cty) + "</b></li>" +
            '<li class="ttn-ghi">Tổng chi công ty = chi nhân sự + chi phí thực tế dự án (cùng nguồn Tổng quan nhân sự).</li>';
    }
    function veNoiBat() {
        var d = st.d, t = d.Tong || {}, nh = d.TheoNhom || [], ph = (d.TheoPhong || []).slice(), cty = n(t.ChiNSCty) + n(t.ChiKhac), loc = (d.Ky || {}).DangLoc;
        var cau = [];
        cau.push("Tổng chi nhân sự: " + gon(t.ChiNS) + (loc ? "" : ", chiếm " + pt(t.ChiNS, cty) + " tổng chi công ty") + ".");
        var a = nh.filter(function (r) { return r.Ma === "NS01" || r.Ma === "NS02"; }).reduce(function (s, r) { return s + n(r.ChiNS); }, 0);
        if (n(t.ChiNS)) cau.push("NS01 + NS02: " + gon(a) + " (" + pt(a, t.ChiNS) + " tổng chi nhân sự).");
        ph = ph.filter(function (x) { return x.PhongBanId; }).sort(function (x, y) { return n(y.ChiNS) - n(x.ChiNS); });
        if (ph.length) cau.push(ph[0].Ten + ": " + gon(ph[0].ChiNS) + " (" + pt(ph[0].ChiNS, t.ChiNS) + "), cao nhất trong các phòng.");
        if (n(t.ThuNhap)) cau.push("Thực nhận đạt " + gon(t.ThucNhan) + ", tương đương " + pt(t.ThucNhan, t.ThuNhap) + " tổng thu nhập.");
        var th = (d.TheoThang || []).filter(function (x) { return n(x.ThuNhap); });
        if (th.length > 1) {
            var cao = th.slice().sort(function (x, y) { return n(y.ChiNS) - n(x.ChiNS); })[0];
            cau.push("Tháng chi cao nhất: T" + cao.Thang + "/" + cao.Nam + " — " + gon(cao.ChiNS) + ".");
        }
        var ch = (d.TheoPhong || []).filter(function (x) { return !x.PhongBanId; })[0];
        if (ch && n(ch.ChiNS)) cau.push(so(ch.SoNguoi) + " người chưa gán phòng ban (" + gon(ch.ChiNS) + ") — chủ yếu CTV/thời vụ theo dự án.");
        document.getElementById("ttnNb").innerHTML = cau.map(function (x) { return '<li><i class="fas fa-check-circle" aria-hidden="true"></i><span>' + e(x) + "</span></li>"; }).join("");
    }

    /* ---------- bảng ---------- */
    function dongBang() {
        var d = st.d || {}, t = d.Tong || {}, q = boDau(st.q.trim()), rows;
        if (st.bang === "nhom") rows = (d.TheoNhom || []).map(function (x) { return { k: "nhom", id: x.Ma, ten: x.Ma + " · " + tenNhom(x.Ma), x: x }; });
        else if (st.bang === "canhan") rows = (d.CaNhan || []).map(function (x) { return { k: "canhan", id: x.Id, ten: x.HoTen, ma: x.Ma, phu: x.PhongBan, nhom: x.Nhom, x: x }; });
        else rows = (d.TheoPhong || []).map(function (x) { return { k: "phong", id: x.PhongBanId, ten: x.Ten, x: x }; });
        if (q) rows = rows.filter(function (r) { return boDau([r.ten, r.ma, r.phu].join(" ")).indexOf(q) >= 0; });
        return { rows: rows, t: t };
    }
    function cot() {
        var cn = st.bang === "canhan";
        return [
            { t: "STT" }, { t: st.bang === "nhom" ? "Nhóm nhân sự" : cn ? "Nhân sự" : "Phòng ban" }, cn ? { t: "Phòng ban" } : { t: "Số nhân sự", s: 1 },
            { t: "Tổng chi nhân sự (đ)", s: 1 }, { t: "Tỷ trọng /Tổng chi", s: 1 }, { t: "Tổng thu nhập (đ)", s: 1 }, { t: "Thực nhận (đ)", s: 1 },
            { t: cn ? "Bình quân (đ/tháng)" : "Bình quân thu nhập (đ/người/tháng)", s: 1 }, { t: "Thao tác" }
        ];
    }
    function veBang() {
        var b = document.getElementById("ttnBang"); if (!b) return;
        var r = dongBang(), t = r.t, cn = st.bang === "canhan", sum = { ChiNS: 0, ThuNhap: 0, ThucNhan: 0, NguoiThang: 0, SoNguoi: 0 };
        var h = "<table class='ttn-bang'><thead><tr>" + cot().map(function (c) { return "<th" + (c.s ? " class='s'" : "") + ">" + e(c.t) + "</th>"; }).join("") + "</tr></thead><tbody>";
        if (!r.rows.length) h += "</tbody></table><div class='ttn-rong'>Không có dữ liệu</div>";
        else {
            h += r.rows.map(function (o, i) {
                var x = o.x, nt = cn ? n(x.SoThang) : n(x.NguoiThang);
                sum.ChiNS += n(x.ChiNS); sum.ThuNhap += n(x.ThuNhap); sum.ThucNhan += n(x.ThucNhan); sum.NguoiThang += nt; sum.SoNguoi += cn ? 1 : n(x.SoNguoi);
                return "<tr><td class='c'>" + (i + 1) + "</td>" +
                    "<td class='ten'>" + (cn ? "<span class='ttn-ma'>" + e(o.ma || "") + "</span>" + e(o.ten) + " " + chip(o.nhom) : (st.bang === "nhom" ? chip(o.id) + " " + e(tenNhom(o.id)) : e(o.ten))) + "</td>" +
                    (cn ? "<td class='pb'>" + e(o.phu || "") + "</td>" : "<td class='s'>" + so(x.SoNguoi) + "</td>") +
                    "<td class='s'>" + so(x.ChiNS) + "</td><td class='s'>" + pt(x.ChiNS, t.ChiNS) + "</td><td class='s'>" + so(x.ThuNhap) + "</td><td class='s'>" + so(x.ThucNhan) + "</td>" +
                    "<td class='s'>" + (nt ? so(n(x.ThuNhap) / nt) : "—") + "</td>" +
                    "<td class='c'><button type='button' class='ttn-xem' data-k='" + o.k + "' data-id='" + e(o.id == null ? "" : o.id) + "'><i class='far fa-eye' aria-hidden='true'></i>Xem chi tiết</button></td></tr>";
            }).join("");
            h += "</tbody><tfoot><tr><td></td><td>Tổng cộng</td>" + (cn ? "<td></td>" : "<td class='s'>" + so(st.bang === "phong" ? t.SoNguoi : sum.SoNguoi) + "</td>") +
                "<td class='s'>" + so(sum.ChiNS) + "</td><td class='s'>" + pt(sum.ChiNS, t.ChiNS) + "</td><td class='s'>" + so(sum.ThuNhap) + "</td><td class='s'>" + so(sum.ThucNhan) + "</td>" +
                "<td class='s'>" + (sum.NguoiThang ? so(sum.ThuNhap / sum.NguoiThang) : "—") + "</td><td></td></tr></tfoot></table>";
        }
        b.innerHTML = h;
    }
    function xemChiTiet(k, id) {
        if (k === "phong") { PB.value = id || ""; if (!id) { st.bang = "canhan"; st.q = "(Chưa gán phòng)"; } st.bang = "canhan"; tai(); return; }
        if (k === "nhom") { DT.value = id || ""; st.bang = "canhan"; tai(); return; }
        var x = (st.d.CaNhan || []).filter(function (r) { return String(r.Id) === String(id); })[0]; if (!x) return;
        var ky = st.d.Ky || {};
        var h = "<div class='ttn-ct'><p class='ttn-ct-dau'><b>" + e(x.HoTen) + "</b>" + (x.Ma ? " · " + e(x.Ma) : "") + " " + chip(x.Nhom) + "<br><small>" + e(x.PhongBan || "") + " · " + ngayVn(ky.Tu) + " – " + ngayVn(ky.Den) + " · " + so(x.SoThang) + " tháng có thu nhập</small></p>" +
            "<table class='ttn-bang ttn-bang--ct'><tbody>" +
            [["Tổng thu nhập", x.ThuNhap], ["  trong đó thưởng (KPI + khác)", x.Thuong], ["Bảo hiểm người lao động", n(x.BH) ? -n(x.BH) : 0], ["Thuế TNCN", n(x.Thue) ? -n(x.Thue) : 0], ["Giảm trừ khác", n(x.Khac) ? -n(x.Khac) : 0],
             ["Thực nhận", x.ThucNhan], ["BH công ty đóng", x.BhDn], ["Tổng chi cho nhân sự", x.ChiNS]].map(function (r, i) {
                return "<tr" + (i === 5 || i === 7 ? " class='dam'" : "") + "><td>" + e(r[0]) + "</td><td class='s'>" + so(r[1]) + "</td></tr>";
            }).join("") +
            // 14/12: tạm ứng dự án nhận qua bảng lương — tiền ứng để chi dự án, không tính vào thu nhập
            (n(x.TamUngDA) ? "<tr><td>Tạm ứng dự án nhận qua bảng lương (ngoài thu nhập)</td><td class='s'>" + so(x.TamUngDA) + "</td></tr>" : "") + "</tbody></table>" +
            "<p class='ttn-ghi'>Nguồn: " + (String(x.Nguon || "").indexOf("BL") >= 0 ? "bảng lương tháng" : "") + (String(x.Nguon || "").indexOf("KHOAN") >= 0 ? (String(x.Nguon).indexOf("BL") >= 0 ? " + " : "") + "lương khoán / CTV / thời vụ" : "") + ".</p>" +
            "<div class='ttn-ct-nut'><a class='btn btn-light ttn-nut' href='/Luong/SoLuong?sbph=luong'><i class='fas fa-book-open' aria-hidden='true'></i>Mở Sổ lương</a>" +
            (x.Id ? "<a class='btn btn-light ttn-nut' href='/ThongTinNhanSu/XemNhanh?id=" + encodeURIComponent(x.Id) + "' target='_blank' rel='noopener'><i class='far fa-id-card' aria-hidden='true'></i>Hồ sơ nhân sự</a>" : "") + "</div></div>";
        if (w.SBNganKeo && w.SBNganKeo.mo) w.SBNganKeo.mo({ tieuDe: "Thu nhập · " + x.HoTen, html: h, rong: 520 });
    }
    function ganSuKien() {
        var g = document.getElementById("ttnBangGat");
        if (g) g.onclick = function (ev) { var b = ev.target.closest("button[data-b]"); if (!b) return; st.bang = b.getAttribute("data-b"); g.querySelectorAll("button").forEach(function (x) { x.setAttribute("aria-pressed", String(x === b)); }); ghiUrl(); veBang(); };
        var bg = document.getElementById("ttnBang");
        if (bg) bg.onclick = function (ev) { var b = ev.target.closest(".ttn-xem"); if (b) xemChiTiet(b.getAttribute("data-k"), b.getAttribute("data-id")); };
    }

    /* ---------- xuất / in ---------- */
    function xuat() {
        if (!st.d || !w.kendo || !kendo.ooxml) return;
        var r = dongBang(), cs = cot().slice(0, -1), cn = st.bang === "canhan", t = r.t, ky = st.d.Ky || {};
        var rows = [{ cells: [{ value: "TỔNG THU NHẬP — " + ({ phong: "theo phòng ban", nhom: "theo nhóm NS", canhan: "theo cá nhân" })[st.bang] + " · " + ngayVn(ky.Tu) + " – " + ngayVn(ky.Den), bold: true, fontSize: 14, colSpan: cs.length }] },
            { cells: cs.map(function (c) { return { value: c.t, bold: true, background: "#e8eef9", wrap: true }; }) }];
        r.rows.forEach(function (o, i) {
            var x = o.x, nt = cn ? n(x.SoThang) : n(x.NguoiThang);
            rows.push({ cells: [{ value: i + 1 }, { value: cn ? (o.ma ? o.ma + " · " : "") + o.ten : o.ten }, cn ? { value: o.phu || "" } : { value: n(x.SoNguoi) },
                { value: n(x.ChiNS), format: "#,##0" }, { value: n(t.ChiNS) ? n(x.ChiNS) / n(t.ChiNS) : 0, format: "0.0%" }, { value: n(x.ThuNhap), format: "#,##0" },
                { value: n(x.ThucNhan), format: "#,##0" }, { value: nt ? Math.round(n(x.ThuNhap) / nt) : 0, format: "#,##0" }] });
        });
        var wb = new kendo.ooxml.Workbook({ sheets: [{ title: "Tong thu nhap", columns: cs.map(function (c, i) { return { width: i === 1 ? 240 : i === 0 ? 50 : 140 }; }), rows: rows }] });
        kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "TongThuNhap_" + (ky.Tu || "") + "_" + (ky.Den || "") + ".xlsx" });
    }

    /* ---------- sự kiện ---------- */
    var hen;
    function taiSau() { clearTimeout(hen); hen = setTimeout(tai, 250); }
    NHANH.addEventListener("click", function (ev) { var b = ev.target.closest("button[data-k]"); if (!b) return; datNhanh(b.getAttribute("data-k")); if (b.getAttribute("data-k") !== "tuy") taiSau(); });
    [TU, DEN].forEach(function (o) { $(o).on("change", function () { if (!o.value) return; var k = nhanDang(); NHANH.querySelectorAll("button").forEach(function (b) { b.setAttribute("aria-pressed", String(b.getAttribute("data-k") === k)); }); taiSau(); }); });
    DT.addEventListener("change", function () { NS.value = ""; taiSau(); });
    PB.addEventListener("change", function () { NS.value = ""; taiSau(); });
    NS.addEventListener("change", function () { if (NS.value) st.bang = "canhan"; taiSau(); });
    ["input", "keyup", "search"].forEach(function (ev) { TIM.addEventListener(ev, function () { if (st.q === TIM.value) return; st.q = TIM.value; if (st.q && st.bang !== "canhan") { st.bang = "canhan"; var g = document.getElementById("ttnBangGat"); if (g) g.querySelectorAll("button").forEach(function (x) { x.setAttribute("aria-pressed", String(x.getAttribute("data-b") === "canhan")); }); ghiUrl(); } veBang(); }); });
    document.getElementById("ttnXuat").addEventListener("click", xuat);
    document.getElementById("ttnIn").addEventListener("click", function () { w.print(); });
    var hr; w.addEventListener("resize", function () { clearTimeout(hr); hr = setTimeout(function () { if (st.d) { veCoCau && document.getElementById("ttnBdCoCau") && (veCoCau(), veThang(), veCty()); } }, 200); });

    /* ---------- 11/12/2026 «Mô tả smartbee» hình 41–42: XEM THEO CÁ NHÂN (thu nhập của tôi) ----------
       Nguồn: /Luong/TncnApi/pl-toi (sp_HR_PHIEULUONG_Toi — mọi tài khoản, máy chủ lọc theo người đăng nhập, chỉ tháng đã duyệt / chi trả).
       TOI → danh sách tháng; CT {Nam,Thang} → Luong (HR_BANGLUONG_THANG) · Khoan (khoán / CTV) · ThoiVu. Số tổng luôn khớp số đã lưu
       (TongThuNhap / ThucLinh / TongThucLanh / ThucNhan) — phần không tách được dòng ghi «Khác». Chỉ đọc. */
    var TOI = document.getElementById("ttnToi"), XT = document.getElementById("ttnXemTheo"), LOC = document.getElementById("ttnLoc");
    var tt = { ds: null, i: 0, ct: {}, ma: 0, daTaiCty: false };
    function plToi(p) {
        return $.ajax({ url: "/Luong/TncnApi/pl-toi", type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify(p || {}) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu."); });
    }
    function cheDo(x) {
        var toi = x === "toi";
        R.classList.toggle("ttn--toi", toi); TOI.hidden = !toi;
        XT.querySelectorAll("button[data-x]").forEach(function (b) { b.setAttribute("aria-pressed", String(b.getAttribute("data-x") === x)); });
        try { var u = new URL(location.href); if (toi) u.searchParams.set("xem", "toi"); else u.searchParams.delete("xem"); history.replaceState(null, "", u); } catch (er) { }
        if (toi) { if (tt.ds) veToi(); else taiToi(); }
        else if (!tt.daTaiCty) { tt.daTaiCty = true; tai(); }
    }
    function taiToi() {
        TOI.innerHTML = '<div class="ttn-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang tải thu nhập của bạn…</div>';
        plToi({ HanhDong: "TOI" }).then(function (d) {
            tt.ds = (d && d.ChiTra) || []; tt.coHoSo = !(d && d.CoHoSo === false); tt.i = 0;
            var q = new URLSearchParams(location.search), nm = +q.get("nam"), th = +q.get("thang");
            if (nm && th) tt.ds.forEach(function (x, i) { if (x.Nam === nm && x.Thang === th) tt.i = i; });
            veToi();
        }, function (m) { TOI.innerHTML = '<div class="ttn-rong ttn-loi"><i class="fas fa-exclamation-triangle" aria-hidden="true"></i> ' + e(m) + "</div>"; });
    }
    function veToi() {
        var ds = tt.ds || [];
        if (!ds.length) {
            TOI.innerHTML = '<div class="ttn-rong"><i class="far fa-folder-open" aria-hidden="true"></i> ' + (tt.coHoSo ? "Chưa có tháng lương nào đã duyệt / chi trả cho bạn." : "Tài khoản chưa gắn hồ sơ nhân sự — liên hệ phòng nhân sự.") + "</div>";
            return;
        }
        var x = ds[tt.i], k = x.Nam + "-" + x.Thang, ma = ++tt.ma;
        TOI.innerHTML = '<div class="ttn-toi-ky"><span class="ttn-nhan">Kỳ xem</span><button type="button" class="ttn-tuan-n" data-tk="1" aria-label="Tháng trước" title="Tháng trước"' + (tt.i >= ds.length - 1 ? " disabled" : "") + '><i class="fas fa-chevron-left" aria-hidden="true"></i></button>' +
            '<select id="ttnToiThang" aria-label="Tháng">' + ds.map(function (y, i) { return '<option value="' + i + '"' + (i === tt.i ? " selected" : "") + ">Tháng " + ("0" + y.Thang).slice(-2) + "/" + y.Nam + "</option>"; }).join("") + "</select>" +
            '<button type="button" class="ttn-tuan-n" data-tk="-1" aria-label="Tháng sau" title="Tháng sau"' + (tt.i <= 0 ? " disabled" : "") + '><i class="fas fa-chevron-right" aria-hidden="true"></i></button></div>' +
            '<div class="ttn-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang tải…</div>';
        (tt.ct[k] ? $.Deferred().resolve(tt.ct[k]).promise() : plToi({ HanhDong: "CT", Nam: x.Nam, Thang: x.Thang })).then(function (d) {
            if (ma !== tt.ma) return; tt.ct[k] = d; veToiCt(x, d || {});
        }, function (m) { if (ma !== tt.ma) return; TOI.querySelector(".ttn-cho").outerHTML = '<div class="ttn-rong ttn-loi">' + e(m) + "</div>"; });
    }
    function veToiCt(x, d) {
        var l = d.Luong, kh = d.Khoan, tv = d.ThoiVu || [], sum = function (a) { return a.reduce(function (s, z) { return s + n(z[1]); }, 0); };
        var A = [], B = [], C = [], D = [];
        if (l) {
            var pc = n(l.PhuCapAnTrua) + n(l.PhuCapXangXe) + n(l.PhuCapDienThoai) + n(l.PhuCapCongTacPhiThuongXuyen) + n(l.PhuCapDocHai) + n(l.PhuCapChuyenCan) + n(l.PhuCapKhac);
            A.push(["Lương theo ngày công (" + so(l.SoNgayCongThucTe, 1).replace(/,0$/, "") + "/" + so(l.SoNgayCongChuan, 1).replace(/,0$/, "") + " ngày)", l.LuongTheoNgayCong]);
            A.push(["Phụ cấp (ăn trưa, xăng xe, điện thoại, công tác…)", pc]);
            if (n(l.OvertimeAmount)) B.push(["Công làm thêm – OT", l.OvertimeAmount]);
            if (n(l.KpiAmount)) C.push(["Thưởng hiệu quả công việc (KPI)", l.KpiAmount]);
            if (n(l.ThuongKhac)) C.push(["Thưởng khác", l.ThuongKhac]);
            var lech = n(l.TongThuNhap) - sum(A) - sum(B) - sum(C); if (Math.abs(lech) >= 1) A.push(["Điều chỉnh khác", lech]);
            D.push(["Bảo hiểm (BHXH, BHYT, BHTN)", l.TongBaoHiemNlD]); D.push(["Thuế TNCN", l.ThueTncn]);
            if (n(l.TamUng)) D.push(["Tạm ứng lương", l.TamUng]);
            if (n(l.KhauTruKhac)) D.push(["Khấu trừ khác", l.KhauTruKhac]);
            var lech2 = (n(l.TongThuNhap) - n(l.ThucLinh)) - sum(D); if (Math.abs(lech2) >= 1) D.push(["Giảm trừ khác", lech2]);
        }
        if (kh) {
            B.push(["Tiền công khoán (" + so(kh.SoNgayCong, 1).replace(/,0$/, "") + " ngày)", n(kh.ThanhTien) + n(kh.NgayNghiTangThem)]);
            var gk = n(kh.ThanhTien) + n(kh.NgayNghiTangThem) - n(kh.TongThucLanh); if (Math.abs(gk) >= 1) D.push(["Tạm ứng / giảm trừ tiền công khoán", gk]);
        }
        if (tv.length) {
            B.push(["Tiền công thời vụ (" + tv.length + " lần chi)", tv.reduce(function (s, z) { return s + n(z.ThanhTien || z.ThucNhan); }, 0)]);
            var gt = tv.reduce(function (s, z) { return s + n(z.ThanhTien || z.ThucNhan) - n(z.ThucNhan); }, 0); if (Math.abs(gt) >= 1) D.push(["Thuế / giảm trừ tiền công thời vụ", gt]);
        }
        var tA = sum(A), tB = sum(B), tC = sum(C), tD = sum(D), tong = tA + tB + tC, nhan = tong - tD;
        var cM = mau("--chart-1", "#4B69BD"), cOk = mau("--chart-2", "#8A70C1"), cW = mau("--chart-3", "#50A0AE"), cDo = mau("--color-danger", "#dc2626"), cM0 = mau("--primary-color", "#2563eb");   // [11/12 chuẩn theme] cơ cấu = dải --chart-*, không dùng màu trạng thái
        var thg = ("0" + x.Thang).slice(-2) + "/" + x.Nam, coPhieu = !!x.PhieuId;
        var nhom = function (ma, ten, ds, t, am) {
            return '<tr class="ttn-tn-nhom"><th scope="rowgroup">' + ma + ". " + ten + '</th><td class="' + (am ? "ttn-am" : "") + '">' + (am ? "−" : "") + so(t) + "</td></tr>" +
                ds.map(function (z) { return '<tr><td class="ttn-tn-con">' + e(z[0]) + '</td><td class="' + (am ? "ttn-am" : "") + '">' + (am ? "−" : "") + so(z[1]) + "</td></tr>"; }).join("");
        };
        var hang = (A.length ? nhom("A", "Tiền lương", A, tA) : "") + (B.length ? nhom("B", "Tiền công", B, tB) : "") + (C.length ? nhom("C", "Thưởng / khác", C, tC) : "") + nhom(String.fromCharCode(65 + [A, B, C].filter(function (z) { return z.length; }).length), "Khấu trừ", D, tD, true);
        var coCau = [{ ten: "Tiền lương", gt: tA, mau: cM }, { ten: "Tiền công", gt: tB, mau: cOk }, { ten: "Thưởng / khác", gt: tC, mau: cW }].filter(function (z) { return z.gt > 0; });
        TOI.querySelector(".ttn-cho").outerHTML =
            '<div class="ttn-the ttn-the--toi">' +
            the("fas fa-coins", cM0, "Tổng thu nhập", dong(tong), "", "Tiền lương + tiền công + thưởng trước khấu trừ") +
            the("fas fa-wallet", cM0, "Tổng khấu trừ", dong(tD), "", "Bảo hiểm, thuế TNCN, tạm ứng, khấu trừ khác") +
            the("fas fa-hand-holding-usd", cM0, "Thực nhận", dong(nhan), "", "Số thực nhận đã duyệt / chi trả") +
            the("far fa-check-circle", mau("--color-success", "#16a34a"), "Trạng thái chi trả", "Đã duyệt / chi trả", coPhieu ? "đã phát phiếu lương" : "chưa phát phiếu", "Chỉ hiện tháng đã duyệt / chi trả lương") +
            "</div>" +
            '<div class="ttn-luoi ttn-luoi--toi">' +
            '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-list-ul" aria-hidden="true"></i>Chi tiết thu nhập tháng ' + thg + '</h2></div>' +
            '<div class="ttn-cuon"><table class="ttn-bang ttn-bang--tn"><thead><tr><th scope="col">Khoản mục</th><th scope="col">Số tiền (đ)</th></tr></thead><tbody>' + hang + "</tbody>" +
            '<tfoot><tr><th scope="row">Thực nhận</th><td>' + so(nhan) + "</td></tr></tfoot></table></div></section>" +
            '<div class="ttn-cot">' +
            '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-chart-pie" aria-hidden="true"></i>Cơ cấu thu nhập</h2></div>' +
            (coCau.length ? '<div class="ttn-donut ttn-donut--nho"><div class="ttn-bd ttn-bd--nho" id="ttnBdToi"></div><ul class="ttn-chu">' +
                coCau.map(function (z) { return '<li><i style="background:' + z.mau + '" aria-hidden="true"></i><span>' + e(z.ten) + "</span><b>" + so(z.gt) + " đ (" + pt(z.gt, tong) + ")</b></li>"; }).join("") + "</ul></div>"
                : '<div class="ttn-rong">Không có dữ liệu</div>') + "</section>" +
            '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="far fa-clock" aria-hidden="true"></i>Thông tin công</h2></div><div class="ttn-the ttn-the--cong">' +
            the("far fa-calendar-check", cM0, "Công HC", l ? so(n(l.SoNgayCongThucTe) * 8, 1).replace(/,0$/, "") + " <small>giờ</small>" : kh ? so(n(kh.SoNgayCong) * 8, 1).replace(/,0$/, "") + " <small>giờ</small>" : "—", l ? so(l.SoNgayCongThucTe, 1).replace(/,0$/, "") + " ngày công" : kh ? "theo tiền công khoán" : "") +
            the("far fa-clock", cM0, "Công OT", l && n(l.OvertimeAmount) ? dong(l.OvertimeAmount) : "—", "tiền làm thêm trong tháng") +
            '</div></section>' +
            '<div class="ttn-toi-nut">' +
            '<a class="btn btn-light ttn-nut" href="/Home/Index?tab=luongtoi&nam=' + x.Nam + "&thang=" + x.Thang + '"><i class="fas fa-file-invoice-dollar" aria-hidden="true"></i><span>Xem / in phiếu lương</span></a>' +
            '<a class="btn btn-light ttn-nut" href="/Luong/ChamCongThang?sbph=luong" title="Xem chi tiết công; xác nhận hoặc khiếu nại bảng công ở Chấm công"><i class="far fa-comment-dots" aria-hidden="true"></i><span>Xem công · đề nghị rà soát</span></a>' +
            "</div></div></div>" +
            '<p class="ttn-phu"><i class="fas fa-info-circle" aria-hidden="true"></i> Số liệu theo bảng lương / tiền công / thời vụ đã duyệt hoặc chi trả của chính bạn; khoản không tách được ghi «khác» để tổng luôn khớp số đã chi.</p>';
        if (coCau.length) donut("ttnBdToi", coCau, tong, gon(tong), "Tổng thu nhập");
    }
    TOI.addEventListener("click", function (ev) { var b = ev.target.closest("button[data-tk]"); if (!b || b.disabled) return; tt.i += +b.getAttribute("data-tk"); veToi(); });
    TOI.addEventListener("change", function (ev) { if (ev.target.id === "ttnToiThang") { tt.i = +ev.target.value; veToi(); } });
    XT.addEventListener("click", function (ev) { var b = ev.target.closest("button[data-x]"); if (b) cheDo(b.getAttribute("data-x")); });

    docUrl();
    // 11/12: mặc định «Cá nhân» khi ?xem=toi hoặc không có quyền xem tổng hợp công ty; ngược lại «Phòng / công ty» như trước
    cheDo(new URLSearchParams(location.search).get("xem") === "toi" || R.getAttribute("data-xem") !== "1" ? "toi" : "cty");
})(window, window.jQuery);
