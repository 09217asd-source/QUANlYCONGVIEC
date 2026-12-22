/* sb-ky-loc.js — 09/12/2026 (chủ dự án): thanh LỌC NHANH «Kỳ» dùng chung.
   Opt-in: đặt <div data-sb-kyloc></div> nơi muốn hiện thanh. Helper tự nhận ô lọc ngày của màn
   (#tuNgayFilter+#denNgayFilter = khoảng ngày · #ThangFilter = tháng · #NgayChamCongFilterNew = ngày đơn),
   dựng các nút preset phù hợp (Hôm nay / 7 ngày / Tháng này / Tháng trước / Tuỳ chọn), đặt giá trị + bắn
   change để lưới tải lại, và hiện khoảng ngày đang chọn. KHÔNG thêm màn / controller. */
(function () {
    if (window.SBKyLoc) return;
    var $ = window.jQuery;

    function css() {
        if (document.getElementById("sbkl-css")) return;
        var s = document.createElement("style"); s.id = "sbkl-css";
        s.textContent =
            // 09/12/2026 (chủ dự án, ảnh mẫu): NÚT GẠT phân đoạn — khung nền nhạt bo tròn, nút trong suốt, nút đang chọn nền trắng + chữ màu chủ đạo đậm.
            //   Thanh chỉ cuộn ngang (không xuống dòng) theo chuẩn thanh tab; điện thoại vùng bấm ≥40px.
            ".sbkl{display:flex;align-items:center;gap:10px;margin:2px 0 10px;min-width:0}" +
            ".sbkl-nhan{flex:0 0 auto;font-size:14px;color:var(--font-color,#475569);opacity:.85}" +
            ".sbkl-nhom{display:flex;align-items:center;gap:2px;padding:4px;min-width:0;max-width:100%;overflow-x:auto;scrollbar-width:thin;border:1px solid var(--border-color,#e2e7ee);border-radius:12px;background:color-mix(in srgb,var(--primary-color,#1769aa) 4%,var(--bg-body,#f6f8fb))}" +
            ".sbkl-nut{flex:0 0 auto;min-width:max-content;min-height:38px;padding:0 16px;border:0;border-radius:9px;background:transparent;font:inherit;font-size:14px;line-height:38px;color:var(--font-color,#475569);cursor:pointer;white-space:nowrap;transition:background .12s,color .12s,box-shadow .12s}" +
            ".sbkl-nut:hover{color:var(--primary-color,#1769aa);background:color-mix(in srgb,var(--bg-card,#fff) 60%,transparent)}" +
            ".sbkl-nut:focus-visible{outline:2px solid var(--primary-color,#1769aa);outline-offset:1px}" +
            ".sbkl-nut.on{color:var(--primary-on-light,var(--primary-color,#1769aa));font-weight:700;background:var(--color-white,#fff);box-shadow:0 1px 3px rgba(15,23,42,.12),0 0 0 1px rgba(15,23,42,.04)}" +
            "@media (max-width:767.98px){.sbkl{gap:8px}.sbkl-nut{min-height:40px;line-height:40px;padding:0 13px;font-size:13.5px}}";
        document.head.appendChild(s);
    }

    // ---- tiện ích ngày ----
    function hnay() { var d = new Date(); d.setHours(0, 0, 0, 0); return d; }
    function themNgay(d, n) { var x = new Date(d); x.setDate(x.getDate() + n); return x; }
    function dauThang(d) { return new Date(d.getFullYear(), d.getMonth(), 1); }
    function cuoiThang(d) { return new Date(d.getFullYear(), d.getMonth() + 1, 0); }
    function dauQuy(d) { return new Date(d.getFullYear(), Math.floor(d.getMonth() / 3) * 3, 1); }
    function cuoiQuy(d) { return new Date(d.getFullYear(), Math.floor(d.getMonth() / 3) * 3 + 3, 0); }
    function dauNam(d) { return new Date(d.getFullYear(), 0, 1); }
    function cuoiNam(d) { return new Date(d.getFullYear(), 11, 31); }
    function dd(d) { return ("0" + d.getDate()).slice(-2); }
    function mm(d) { return ("0" + (d.getMonth() + 1)).slice(-2); }
    function iso(d) { return d.getFullYear() + "-" + mm(d) + "-" + dd(d); }
    function vi(d) { return dd(d) + "/" + mm(d) + "/" + d.getFullYear(); }
    function cungNgay(a, b) { return a && b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate(); }

    function co(sel) { return !!document.querySelector(sel); }
    function kendo(sel) { try { var el = $ && $(sel); return (el && (el.data("kendoDatePicker") || el.data("kendoDateTimePicker"))) || null; } catch (e) { return null; } }
    function datNgay(sel, d) {
        var w = kendo(sel); if (w) { w.value(d); w.trigger("change"); return; }
        var el = document.querySelector(sel); if (!el) return;
        el.value = (el.type === "month") ? (d.getFullYear() + "-" + mm(d)) : iso(d);
        el.dispatchEvent(new Event("change", { bubbles: true }));
    }
    function docNgay(sel) { var w = kendo(sel); if (w) return w.value(); var el = document.querySelector(sel); if (!el || !el.value) return null; var p = el.value.split("-"); return p.length >= 2 ? new Date(+p[0], +p[1] - 1, +(p[2] || 1)) : null; }

    // ---- loại màn ----
    // 09/12/2026: mỗi thanh có thể TỰ KHAI loại + ô của mình (một trang có cả ô ngày đơn lẫn khoảng ngày):
    //   <div data-sb-kyloc="khoang" data-tu="#idTu" data-den="#idDen"></div> · data-sb-kyloc="ngay" data-ngay="#id" · ="thang" data-thang="#id".
    //   Không khai (data-sb-kyloc rỗng) → tự nhận theo trang như trước.
    function cauHinh(mount) {
        var ds = (mount && mount.dataset) || {};
        return { lo: ds.sbKyloc || "", tu: ds.tu || "#tuNgayFilter", den: ds.den || "#denNgayFilter", thang: ds.thang || "#ThangFilter", ngay: ds.ngay || "#NgayChamCongFilterNew" };
    }
    function loai(c) {
        c = c || cauHinh(null);
        if (c.lo === "khoang" || c.lo === "thang" || c.lo === "ngay") return c.lo;
        if (co(c.tu) && co(c.den)) return "khoang";
        if (co(c.thang)) return "thang";
        if (co(c.ngay)) return "ngay";
        return null;
    }

    // ---- preset theo loại ----
    function presets(lo) {
        if (lo === "khoang") return [
            { k: "homnay", t: "Hôm nay", r: function () { var d = hnay(); return [d, d]; } },
            { k: "7ngay", t: "7 ngày", r: function () { var d = hnay(); return [themNgay(d, -6), d]; } },
            { k: "thangnay", t: "Tháng này", r: function () { var d = hnay(); return [dauThang(d), cuoiThang(d)]; } },
            { k: "thangtruoc", t: "Tháng trước", r: function () { var d = new Date(hnay().getFullYear(), hnay().getMonth() - 1, 1); return [dauThang(d), cuoiThang(d)]; } },
            { k: "quynay", t: "Quý này", r: function () { var d = hnay(); return [dauQuy(d), cuoiQuy(d)]; } },
            { k: "quytruoc", t: "Quý trước", r: function () { var d = new Date(dauQuy(hnay()).getFullYear(), dauQuy(hnay()).getMonth() - 3, 1); return [dauQuy(d), cuoiQuy(d)]; } },   // 09/12
            { k: "namnay", t: "Năm nay", r: function () { var d = hnay(); return [dauNam(d), cuoiNam(d)]; } },
            { k: "namtruoc", t: "Năm trước", r: function () { var d = new Date(hnay().getFullYear() - 1, 0, 1); return [dauNam(d), cuoiNam(d)]; } },   // 09/12
            { k: "toanbo", t: "Toàn bộ", r: function () { return [new Date(2000, 0, 1), hnay()]; } },   // cả quá trình dự án (từ rất sớm → hôm nay; SP lọc theo khoảng → lấy hết)
            { k: "tuychon", t: "Tuỳ chọn", tuy: true }
        ];
        if (lo === "thang") return [
            { k: "thangnay", t: "Tháng này", r: function () { return [hnay(), hnay()]; } },
            { k: "thangtruoc", t: "Tháng trước", r: function () { var d = new Date(hnay().getFullYear(), hnay().getMonth() - 1, 1); return [d, d]; } },
            { k: "tuychon", t: "Tuỳ chọn", tuy: true }
        ];
        return [  // ngày đơn
            { k: "homnay", t: "Hôm nay", r: function () { return [hnay(), hnay()]; } },
            { k: "homqua", t: "Hôm qua", r: function () { var d = themNgay(hnay(), -1); return [d, d]; } },
            { k: "tuychon", t: "Tuỳ chọn", tuy: true }
        ];
    }

    // ---- đặt khoảng theo loại ----
    function dat(lo, tu, den, c) {
        c = c || cauHinh(null);
        if (lo === "khoang") { datNgay(c.tu, tu); datNgay(c.den, den); }
        else if (lo === "thang") { datNgay(c.thang, tu); }
        else { datNgay(c.ngay, tu); }
    }

    // ---- chữ khoảng đang chọn ----
    function chuKhoang(lo, c) {
        c = c || cauHinh(null);
        if (lo === "khoang") {
            var tu = docNgay(c.tu), den = docNgay(c.den);
            if (tu && den) return cungNgay(tu, den) ? vi(tu) : (vi(tu) + " – " + vi(den));
            if (tu) return "từ " + vi(tu); if (den) return "đến " + vi(den); return "";
        }
        if (lo === "thang") { var t = docNgay(c.thang) || hnay(); return "Tháng " + (t.getMonth() + 1) + "/" + t.getFullYear(); }
        var n = docNgay(c.ngay) || hnay(); return vi(n);
    }

    function dungMot(mount) {
        var c = cauHinh(mount), lo = loai(c); if (!lo) return;
        var ps = presets(lo);
        var box = document.createElement("div"); box.className = "sbkl";
        var nhan = document.createElement("span"); nhan.className = "sbkl-nhan"; nhan.textContent = "Kỳ"; box.appendChild(nhan);
        var nhom = document.createElement("div"); nhom.className = "sbkl-nhom";
        var dangDat = false;   // đang áp preset → bỏ qua tô «Tuỳ chọn» cho change do chính preset bắn ra
        // 09/12: ghi kỳ đang chọn lên thanh (data-kl-chon) → màn ẩn/hiện ô Từ–Đến chỉ khi «Tuỳ chọn» bằng CSS
        function choOn(k) { [].forEach.call(nhom.children, function (x) { x.classList.toggle("on", x.getAttribute("data-kl") === k); }); mount.setAttribute("data-kl-chon", k || ""); }
        ps.forEach(function (p) {
            var b = document.createElement("button"); b.type = "button"; b.className = "sbkl-nut"; b.textContent = p.t; b.setAttribute("data-kl", p.k);
            b.addEventListener("click", function () {
                choOn(p.k);
                if (p.tuy) { var el = document.querySelector(lo === "khoang" ? c.tu : (lo === "thang" ? c.thang : c.ngay)); var w = el && kendo("#" + el.id); if (w && w.open) { try { w.open(); } catch (e) { } } else if (el) { var vis = el.parentElement && el.parentElement.querySelector("input:not([type=hidden]):not(.sb-ngayvi-goc)"); setTimeout(function () { try { (vis || el).focus(); } catch (e) { } }, 30); } return; }
                dangDat = true; var rg = p.r(); dat(lo, rg[0], rg[1], c); setTimeout(function () { dangDat = false; }, 80);
            });
            nhom.appendChild(b);
        });
        box.appendChild(nhom);
        mount.innerHTML = ""; mount.appendChild(box);
        // bám đổi ở ô gốc: nếu người dùng TỰ chọn ngày (không qua preset) → tô «Tuỳ chọn»
        function onDoiTay() { if (!dangDat) choOn("tuychon"); }   // 09/12 (chủ dự án): người dùng TỰ chọn Từ / Đến → luôn sáng «Tuỳ chọn» (đặt bằng code thì gọi SBKyLoc.capNhat để tô kỳ khớp)
        var sels = lo === "khoang" ? [c.tu, c.den] : (lo === "thang" ? [c.thang] : [c.ngay]);
        sels.forEach(function (s) { var w = kendo(s); if (w) w.bind("change", onDoiTay); else { var el = document.querySelector(s); if (el) el.addEventListener("change", onDoiTay); } });
        // mặc định «trong tháng»: tải trang tô sáng preset khớp giá trị lọc hiện tại (thường là tháng này);
        // nếu lọc đang trống thì CHỌN luôn kỳ mặc định (khoảng/tháng = Tháng này · ngày = Hôm nay).
        function toSang() {
            var cur = lo === "khoang" ? [docNgay(c.tu), docNgay(c.den)] : [docNgay(lo === "thang" ? c.thang : c.ngay)];
            var khop = null;
            ps.forEach(function (p) {
                if (p.tuy || khop) return; var rg = p.r();
                var ok = lo === "khoang" ? (cur[0] && cur[1] && cungNgay(cur[0], rg[0]) && cungNgay(cur[1], rg[1]))
                    : lo === "thang" ? (cur[0] && cur[0].getFullYear() === rg[0].getFullYear() && cur[0].getMonth() === rg[0].getMonth())
                        : (cur[0] && cungNgay(cur[0], rg[0]));
                if (ok) khop = p.k;
            });
            choOn(khop || "tuychon");
            try {   // thanh tràn ngang → chỉ cuộn vừa đủ để thấy nút đang chọn (không cuộn trang)
                var bt = nhom.querySelector(".sbkl-nut.on");
                if (bt && nhom.scrollWidth > nhom.clientWidth) {
                    var rN = nhom.getBoundingClientRect(), rB = bt.getBoundingClientRect();
                    if (rB.left < rN.left) nhom.scrollLeft -= (rN.left - rB.left) + 8; else if (rB.right > rN.right) nhom.scrollLeft += (rB.right - rN.right) + 8;
                }
            } catch (e) { }
        }
        mount.__sbklToSang = toSang;
        (function macDinh() {
            var cur = lo === "khoang" ? [docNgay(c.tu), docNgay(c.den)] : [docNgay(lo === "thang" ? c.thang : c.ngay)];
            var trong = lo === "khoang" ? (!cur[0] && !cur[1]) : !cur[0];
            if (trong) { var dk = mount.dataset.macdinh || (lo === "ngay" ? "homnay" : "thangnay"), bt = nhom.querySelector("[data-kl='" + dk + "']"); if (bt) bt.click(); return; }
            toSang();
        })();
    }

    // sb-ngay-vi.js biến ô ngày thành Kendo picker → chờ Kendo sẵn sàng rồi mới dựng để preset bắn change đúng chỗ;
    // quá lâu không có Kendo (ô gốc / data-no-vi) thì ép dùng ô gốc.
    function kendoSan(lo, c) {
        c = c || cauHinh(null);
        if (lo === "khoang") return !!(kendo(c.tu) && kendo(c.den));
        if (lo === "thang") return !!kendo(c.thang);
        return !!kendo(c.ngay);
    }
    function quet(ep) {
        var ms = document.querySelectorAll("[data-sb-kyloc]"); if (!ms.length) return false;
        var xong = true;
        [].forEach.call(ms, function (m) {
            if (m.__sbkl) return; var c = cauHinh(m), lo = loai(c);
            if (!lo) { xong = false; return; }
            if (!kendoSan(lo, c) && !ep) { xong = false; return; }
            m.__sbkl = 1; css(); dungMot(m);
        });
        return xong;
    }
    function khoiDong() {
        var lan = 0;
        (function thu() { if (quet(lan >= 12)) return; if (++lan > 40) return; setTimeout(thu, 200); })();
    }
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", khoiDong); else khoiDong();
    // 09/12: capNhat() — tô lại kỳ khớp sau khi màn tự đặt ngày bằng code (vd ‹ › đổi ngày); nhan(tu, den) — chữ kỳ dễ đọc («Tháng 12/2026», «Quý 4/2026», «Năm 2026», «01/12 – 15/12/2026»).
    function nhanKy(tu, den) {
        if (!tu) return ""; den = den || tu;
        if (cungNgay(tu, den)) return vi(tu);
        if (cungNgay(tu, dauThang(tu)) && cungNgay(den, cuoiThang(tu))) return "Tháng " + (tu.getMonth() + 1) + "/" + tu.getFullYear();
        if (cungNgay(tu, dauQuy(tu)) && cungNgay(den, cuoiQuy(tu))) return "Quý " + (Math.floor(tu.getMonth() / 3) + 1) + "/" + tu.getFullYear();
        if (cungNgay(tu, dauNam(tu)) && cungNgay(den, cuoiNam(tu))) return "Năm " + tu.getFullYear();
        return vi(tu) + " – " + vi(den);
    }
    window.SBKyLoc = { quet: quet, capNhat: function () { [].forEach.call(document.querySelectorAll("[data-sb-kyloc]"), function (m) { if (m.__sbklToSang) m.__sbklToSang(); }); }, nhan: nhanKy };
})();

/* ===== 09/12/2026 — KHÔI PHỤC thanh kỳ KẾ TOÁN 03/12 (input[data-sb-ky-den]: Hóa đơn điện tử, Quản trị, Báo cáo tài chính, Bút toán) =====
   Bản 09/12 ở trên đã ghi đè mất phần này (nạp ở _Layout) → ghép lại nguyên văn, đổi tên toàn cục thành SBKyLocKT để hai kiểu cùng sống. */
/* sb-ky-loc.js (03/12/2026) — THANH CHỌN KỲ DÙNG CHUNG (mẫu từ Hóa đơn điện tử, áp cho các màn kế toán)
   Gắn: đặt trên ô «từ ngày»  data-sb-ky-den="#idDen"  [data-sb-ky-nut="#idNutLoc"]  [data-sb-ky-nhan="Kỳ kê khai"]
   → dựng tại chỗ: [📅 Kỳ] [Chọn nhanh ▾] [từ → đến]  (giữ nguyên id/ô cũ nên code của màn không đổi).
   Chọn nhanh (Tháng này / Tháng trước / Quý này / Quý trước / Năm nay / Năm trước) → điền ngày rồi bấm nút lọc
   (không có nút → phát 'change' trên ô «đến»). Sửa tay ngày → tự nhận lại kỳ khớp hoặc «Tuỳ chọn».
   Nội dung nạp sau: gọi SBKyLoc.quet(). Màu theo theme-*, cao 41px. */
(function (w, d) {
    "use strict";
    if (w.SBKyLocKT) return;   // 09/12/2026: tên riêng — tệp nay chứa 2 kiểu thanh (bản 09/12 dùng SBKyLoc)
    var KY = [["", "Tuỳ chọn"], ["thang", "Tháng này"], ["thangtruoc", "Tháng trước"], ["quy", "Quý này"], ["quytruoc", "Quý trước"], ["nam", "Năm nay"], ["namtruoc", "Năm trước"]];
    function so(n) { return ("0" + n).slice(-2); }
    function iso(x) { return x.getFullYear() + "-" + so(x.getMonth() + 1) + "-" + so(x.getDate()); }
    function khoang(v) {
        var n = new Date(), y = n.getFullYear(), m = n.getMonth(), q = Math.floor(m / 3);
        switch (v) {
            case "thang": return [new Date(y, m, 1), new Date(y, m + 1, 0)];
            case "thangtruoc": return [new Date(y, m - 1, 1), new Date(y, m, 0)];
            case "quy": return [new Date(y, q * 3, 1), new Date(y, q * 3 + 3, 0)];
            case "quytruoc": return [new Date(y, q * 3 - 3, 1), new Date(y, q * 3, 0)];
            case "nam": return [new Date(y, 0, 1), new Date(y, 11, 31)];
            case "namtruoc": return [new Date(y - 1, 0, 1), new Date(y - 1, 11, 31)];
        }
        return null;
    }
    function css() {
        if (d.getElementById("sbKyCss")) return;
        var s = d.createElement("style"); s.id = "sbKyCss";
        s.textContent =
            ".sb-ky{display:inline-flex;flex-wrap:wrap;align-items:center;gap:8px 10px;vertical-align:middle}" +
            ".sb-ky__nhan{display:inline-flex;align-items:center;gap:8px;font-weight:600;white-space:nowrap;color:var(--text-title-color,var(--primary-color))}" +
            ".sb-ky__nhan i{color:var(--primary-color)}" +
            "html body .sb-ky select.sb-ky__chon{width:auto;min-width:130px;height:41px;padding:0 30px 0 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--radius-control,10px);background-color:var(--color-white,#fff);color:var(--text-color,#3a4352);font-size:13px}" +
            ".sb-ky__khoang{display:inline-flex;align-items:center;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--radius-control,10px);background:var(--color-white,#fff);overflow:hidden}" +
            ".sb-ky__khoang:focus-within{border-color:var(--primary-color);box-shadow:0 0 0 3px var(--primary-color-soft,rgba(49,102,179,.12))}" +
            "html body .sb-ky__khoang input[type=date]{border:0!important;box-shadow:none!important;outline:0;width:148px!important;max-width:none!important;height:39px!important;min-height:0!important;margin:0!important;padding:0 10px!important;background:transparent!important;color:var(--text-color,#3a4352);font-size:13px}" +
            ".sb-ky__khoang>span{color:var(--font-color,#8a94a3);padding:0 2px}" +
            "@media (max-width:767.98px){.sb-ky{display:flex;width:100%}.sb-ky__khoang{flex:1 1 100%}html body .sb-ky__khoang input[type=date]{flex:1;width:auto!important;min-width:0}}";
        d.head.appendChild(s);
    }
    function boc(tu) {
        if (!tu || tu.__sbKy) return; var den = d.querySelector(tu.getAttribute("data-sb-ky-den")); if (!den) return;
        tu.__sbKy = 1; css();
        var nutSel = tu.getAttribute("data-sb-ky-nut"), nhan = tu.getAttribute("data-sb-ky-nhan") || "Kỳ";
        // vỏ cũ của từng ô (form-group/kt-field có nhãn «Từ/Đến») → thay bằng thanh mới
        function vo(i) { var g = i.closest(".form-group, .kt-field"); return g && g.querySelectorAll("input, select").length === 1 ? g : null; }
        var voTu = vo(tu), voDen = vo(den), moc = voTu || tu;
        var hop = d.createElement("span"); hop.className = "sb-ky"; hop.setAttribute("role", "group"); hop.setAttribute("aria-label", nhan);
        hop.innerHTML = "<span class='sb-ky__nhan'><i class='fas fa-calendar-alt' aria-hidden='true'></i>" + nhan.replace(/[<>&]/g, "") + "</span>" +
            "<select class='sb-ky__chon form-control' aria-label='Chọn nhanh kỳ'>" + KY.map(function (k) { return "<option value='" + k[0] + "'>" + k[1] + "</option>"; }).join("") + "</select>" +
            "<span class='sb-ky__khoang'></span>";
        moc.parentNode.insertBefore(hop, moc);
        var giua = tu.nextElementSibling;   // «→» rời giữa 2 ô (vd Quản trị)
        if (!voTu && giua && giua !== den && /^\s*(→|-|–|đến)\s*$/i.test(giua.textContent || "")) giua.remove();
        var kh = hop.querySelector(".sb-ky__khoang"), mui = d.createElement("span"); mui.textContent = "→"; mui.setAttribute("aria-hidden", "true");
        tu.setAttribute("aria-label", tu.getAttribute("aria-label") || "Từ ngày"); den.setAttribute("aria-label", den.getAttribute("aria-label") || "Đến ngày");
        tu.classList.remove("form-control-sm"); den.classList.remove("form-control-sm");
        kh.appendChild(tu); kh.appendChild(mui); kh.appendChild(den);
        if (voTu) voTu.remove(); if (voDen) voDen.remove();
        var chon = hop.querySelector("select");
        function nhanKy() { var v = ""; KY.forEach(function (k) { var r = k[0] && khoang(k[0]); if (r && iso(r[0]) === tu.value && iso(r[1]) === den.value) v = k[0]; }); chon.value = v; }
        chon.addEventListener("change", function () {
            var r = khoang(this.value); if (!r) return;
            tu.value = iso(r[0]); den.value = iso(r[1]);
            var nut = nutSel && d.querySelector(nutSel);
            if (nut) nut.click(); else den.dispatchEvent(new Event("change", { bubbles: true }));
        });
        tu.addEventListener("input", nhanKy); den.addEventListener("input", nhanKy); tu.addEventListener("change", nhanKy); den.addEventListener("change", nhanKy);
        // ngày do màn tự điền bằng code (.val() không phát sự kiện) → so lại mỗi giây khi giá trị đổi
        var truoc = ""; nhanKy(); setInterval(function () { var h = tu.value + "|" + den.value; if (h !== truoc) { truoc = h; nhanKy(); } }, 1000);
    }
    function quet(goc) { (goc || d).querySelectorAll("input[data-sb-ky-den]").forEach(boc); }
    w.SBKyLocKT = { quet: quet, boc: boc };
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", function () { quet(); }); else quet();
})(window, document);
