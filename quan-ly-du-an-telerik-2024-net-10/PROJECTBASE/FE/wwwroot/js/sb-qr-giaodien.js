/* =====================================================================================
   16/12/2026 — sb-qr-giaodien.js: NGƯỜI LAO ĐỘNG TỰ ĐỔI GIAO DIỆN NGAY TRÊN TRANG QUÉT QR
   Chủ dự án: «cho người lao động được đổi giao diện qua qrcode luôn».
   Nút 🎨 ở đầu trang → chọn màu (sáng / tối / theo máy) + cỡ chữ; đổi là thấy ngay, nhớ trên điện thoại này, không cần tài khoản, không gửi gì lên máy chủ.
   Nạp trong <head> để trang mở ra đúng màu ngay, không nháy.
   ===================================================================================== */
(function (w, d) {
    "use strict";
    var KHOA = "sbcc_giaodien", g = d.documentElement;
    var MAU = [["xanhduong", "Xanh dương", "#3166b3"], ["xanhla", "Xanh lá", "#1b7a4b"], ["ngoc", "Xanh ngọc", "#0f766e"], ["cam", "Cam đất", "#b4480f"], ["hong", "Hồng", "#be185d"], ["tim", "Tím", "#6d4bc3"]];
    var NEN = [["sang", "Sáng"], ["toi", "Tối"], ["may", "Theo máy"]], CHU = [["1", "Vừa"], ["1.15", "Lớn"], ["1.3", "Rất lớn"]];
    var x = { mau: "xanhduong", nen: "sang", chu: "1" };
    var daChon = false;   // 16/12: người dùng đã tự chọn màu trên máy này thì không gợi ý theo giới tính nữa
    try { var c = JSON.parse(localStorage.getItem(KHOA) || "{}"); daChon = !!c.mau && !c.goiY; [["mau", MAU], ["nen", NEN], ["chu", CHU]].forEach(function (k) { if (k[1].some(function (m) { return m[0] === c[k[0]]; })) x[k[0]] = c[k[0]]; }); } catch (e) { }
    var css = d.createElement("style");
    css.textContent = MAU.slice(1).map(function (m) { return "html[data-mau=" + m[0] + "]{--primary-color:" + m[2] + "}"; }).join("") +
        "html[data-nen=toi]{color-scheme:dark;--bg-color:#12171f;--bg-card:#1c232e;--text-color:#e8edf4;--font-color:#a9b5c6;--border-color:#364152;--primary-color:#8ab4f8;--cn-ok:#5ed08f;--cn-loi:#ff9a8f;--cn-cho:#f2c062;--cn-ra:#f5a95b}" +
        "html[data-nen=toi][data-mau=xanhla]{--primary-color:#6fd3a0}html[data-nen=toi][data-mau=ngoc]{--primary-color:#5fd0c5}html[data-nen=toi][data-mau=cam]{--primary-color:#f7a873}html[data-nen=toi][data-mau=hong]{--primary-color:#f79ac0}html[data-nen=toi][data-mau=tim]{--primary-color:#bda7f5}" +
        // nền tối: màu chính sáng nên chữ trên nút đặc là chữ đậm
        "html[data-nen=toi] .nut:not(.phu2):not(:disabled),html[data-nen=toi] .dx-loai .nut.on,html[data-nen=toi] .ql a.chinh,html[data-nen=toi] .ct-gat button.on,html[data-nen=toi] .ct-tab button.on,html[data-nen=toi] .ct-n.on{color:#10151d}" +
        "html[data-nen=toi] textarea{background:var(--bg-color);color:var(--text-color)}html[data-nen=toi] .tin-ql{background:#26344a!important}html[data-nen=toi] .tin-toi{background:#2a313c!important}" +
        // mã QR luôn nằm trên nền trắng để máy khác quét được; chữ lớn thì hàng nút tự xuống dòng
        "html[data-nen=toi] .maxn{background:#fff}html[data-chu=lon] .hang{flex-wrap:wrap}" +
        ".gd-nut{flex:0 0 41px;width:41px;height:41px;border:1px solid var(--border-color);border-radius:8px;background:var(--bg-card,#fff);font-size:20px;line-height:1;cursor:pointer;padding:0}" +
        ".gd-nen{position:fixed;inset:0;z-index:30;background:rgba(15,20,30,.55);display:flex;align-items:flex-end;justify-content:center}.gd-hop{width:100%;max-width:480px;max-height:88vh;overflow:auto;background:var(--bg-card,#fff);color:var(--text-color);border-radius:10px 10px 0 0;padding:0 16px calc(16px + env(safe-area-inset-bottom,0px))}" +
        ".gd-dau{display:flex;align-items:center;min-height:62px}.gd-dau b{flex:1;font-size:17px}.gd-dau button{width:41px;height:41px;border:0;background:none;color:inherit;font-size:20px;cursor:pointer}" +
        ".gd-hop small{display:block;margin:12px 0 6px;color:var(--font-color);font-size:13px;font-weight:700}.gd-luoi{display:grid;grid-template-columns:repeat(3,1fr);gap:8px}" +
        ".gd-luoi button{min-height:48px;border:1px solid var(--border-color);border-radius:8px;background:var(--bg-card,#fff);color:var(--text-color);font:inherit;font-size:14px;cursor:pointer;padding:4px}.gd-luoi button.on{border:2px solid var(--primary-color);font-weight:800}" +
        ".gd-luoi i{display:inline-block;width:16px;height:16px;border-radius:50%;margin-right:6px;vertical-align:-3px;color:#fff;font:700 12px/16px sans-serif;text-align:center}" +
        "@media (min-width:560px){.gd-nen{align-items:center}.gd-hop{border-radius:10px}}";
    d.head.appendChild(css);
    var mq = w.matchMedia ? w.matchMedia("(prefers-color-scheme: dark)") : null;
    function ap() {
        g.setAttribute("data-mau", x.mau); g.setAttribute("data-nen", x.nen === "may" ? (mq && mq.matches ? "toi" : "sang") : x.nen);
        g.setAttribute("data-chu", x.chu === "1" ? "vua" : "lon"); var k = d.querySelector("main.khung"); if (k) k.style.zoom = x.chu === "1" ? "" : x.chu;
        var m = d.querySelector("meta[name=theme-color]"); if (m) m.content = g.getAttribute("data-nen") === "toi" ? "#1c232e" : MAU.filter(function (a) { return a[0] === x.mau; })[0][2];
    }
    if (mq && mq.addEventListener) mq.addEventListener("change", ap);
    ap();
    function mo(nut) {
        var o = d.createElement("div"); o.className = "gd-nen";
        function hang(k, ds) { return "<div class='gd-luoi' role='group'>" + ds.map(function (m) { return "<button type='button' data-k='" + k + "' data-v='" + m[0] + "' aria-pressed='" + (x[k] === m[0]) + "' class='" + (x[k] === m[0] ? "on" : "") + "'>" + (m[2] ? "<i style='background:" + m[2] + "'>" + (x[k] === m[0] ? "✓" : "") + "</i>" : "") + m[1] + (x[k] === m[0] && !m[2] ? " ✓" : "") + "</button>"; }).join("") + "</div>"; }
        function ve() { o.innerHTML = "<div class='gd-hop' role='dialog' aria-modal='true' aria-label='Đổi giao diện'><div class='gd-dau'><b>Đổi giao diện</b><button type='button' data-dong aria-label='Đóng'>✕</button></div><small style='margin-top:0'>Màu</small>" + hang("mau", MAU) + "<small>Nền</small>" + hang("nen", NEN) + "<small>Cỡ chữ</small>" + hang("chu", CHU) + leHang() + "</div>"; }
        // 16/12: đang dịp lễ (sb-ngayle-hieuung.js nạp) → bật / tắt hiệu ứng ngày lễ trên điện thoại này (cùng khoá với người có tài khoản: SmartBee.UI:anonymous:ngayle-hieuung)
        function leHang() {
            if (!w.sbNgayLeHieuUng) return ""; var tat = false; try { tat = localStorage.getItem("SmartBee.UI:" + (g.getAttribute("data-sb-user") || "anonymous") + ":ngayle-hieuung") === "tat"; } catch (z) { }
            return "<small>Hiệu ứng ngày lễ</small><div class='gd-luoi' role='group'>" + [["bat", "Bật"], ["tat", "Tắt"], ["xem", "Xem lại"]].map(function (m) { var on = m[0] === (tat ? "tat" : "bat"); return "<button type='button' data-le='" + m[0] + "' aria-pressed='" + on + "' class='" + (on ? "on" : "") + "'>" + m[1] + (on ? " ✓" : "") + "</button>"; }).join("") + "</div>";
        }
        function dong() { d.removeEventListener("keydown", phim); o.remove(); nut.focus(); } function phim(e) { if (e.key === "Escape") dong(); }
        o.addEventListener("click", function (e) {
            var b = e.target.closest("button"); if (e.target === o || (b && b.hasAttribute("data-dong"))) return dong(); if (!b) return;
            if (b.hasAttribute("data-le")) { var lv = b.getAttribute("data-le"); if (lv === "xem") { dong(); w.sbNgayLeHieuUng.xemLai(); } else { w.sbNgayLeHieuUng.dat(lv === "bat"); ve(); } return; }
            var k = b.getAttribute("data-k"), v = b.getAttribute("data-v"); x[k] = v; if (k === "mau") daChon = true; try { localStorage.setItem(KHOA, JSON.stringify({ mau: x.mau, nen: x.nen, chu: x.chu, goiY: daChon ? 0 : 1 })); } catch (z) { } ap(); ve(); o.querySelector("[data-k='" + k + "'][data-v='" + v + "']").focus();
        });
        d.addEventListener("keydown", phim); ve(); d.body.appendChild(o); o.querySelector("[data-dong]").focus();
    }
    /* 16/12/2026 (chủ dự án «cho mặc định màu giao diện người dùng theo giới tính, nếu có thể dùng AI phân biệt»):
       chưa tự chọn màu → nữ màu Hồng, nam Xanh dương. Giới tính lấy từ hồ sơ nếu trang có; không có thì đoán theo họ tên ngay trên điện thoại
       (đệm «Thị» / «Văn», tên thường gặp) — cùng quy tắc FE/Helpers/Common.DoanGioiTinh; không gửi tên ra dịch vụ AI. Không chắc thì giữ màu chung. */
    var NU = { lan: 1, hoa: 1, "hương": 1, mai: 1, linh: 1, trang: 1, "thảo": 1, "hà": 1, nga: 1, nhung: 1, "hằng": 1, "phương": 1, "yến": 1, oanh: 1, vy: 1, vi: 1, my: 1, "mỹ": 1, nhi: 1, trinh: 1, "diễm": 1, "hạnh": 1, "huyền": 1, loan: 1, "thúy": 1, "thủy": 1, "tuyết": 1, "ngân": 1, giang: 1, "hiền": 1, "liên": 1, ly: 1, "lý": 1, "duyên": 1, "quyên": 1, "thư": 1, "uyên": 1, "vân": 1, "nguyệt": 1, "hồng": 1, dung: 1, chi: 1, "trâm": 1, "nhàn": 1, "thơ": 1, "huệ": 1, "cúc": 1, "đào": 1, "hậu": 1, "thắm": 1, "xuyến": 1 };
    var NAM = { "hùng": 1, "dũng": 1, "tuấn": 1, "cường": 1, long: 1, phong: 1, "thắng": 1, "hoàng": 1, "sơn": 1, nam: 1, "quân": 1, "đức": 1, trung: 1, "kiên": 1, "hiếu": 1, khoa: 1, "tài": 1, "toàn": 1, vinh: 1, "việt": 1, "thành": 1, "tiến": 1, "hưng": 1, huy: 1, "đạt": 1, "lực": 1, "mạnh": 1, "hải": 1, "hiệp": 1, "tùng": 1, "phúc": 1, quang: 1, "thịnh": 1, "tú": 1, "bình": 1, "lâm": 1, "trí": 1, "nghĩa": 1, danh: 1, duy: 1, "tân": 1, "tín": 1, "nhân": 1, "phát": 1, "lộc": 1, "khải": 1, "kiệt": 1 };
    function doanGioiTinh(hoTen) {
        var t = String(hoTen || "").normalize("NFC").toLowerCase().replace(/\(.*?\)/g, " ").trim().split(/\s+/).filter(Boolean); if (!t.length) return null;
        var dem = t.length > 2 ? t.slice(1, -1) : [];
        if (dem.indexOf("thị") >= 0) return 1; if (dem.indexOf("văn") >= 0) return 0;
        var ten = t[t.length - 1]; return NU[ten] ? 1 : NAM[ten] ? 0 : null;
    }
    function goiY(hoTen, gioiTinh) {
        if (daChon) return;
        var g2 = gioiTinh === 0 || gioiTinh === 1 ? gioiTinh : doanGioiTinh(hoTen), m = g2 === 1 ? "hong" : "xanhduong";
        if (x.mau === m) return; x.mau = m; ap();
        try { localStorage.setItem(KHOA, JSON.stringify({ mau: x.mau, nen: x.nen, chu: x.chu, goiY: 1 })); } catch (z) { }   // nhớ để lần sau mở ra đúng màu ngay, vẫn coi là gợi ý
    }
    w.SBQrGiaoDien = { goiY: goiY, doanGioiTinh: doanGioiTinh };
    d.addEventListener("DOMContentLoaded", function () {
        ap(); var h = d.querySelector(".dau"); if (!h) return;
        var b = d.createElement("button"); b.type = "button"; b.className = "gd-nut"; b.title = "Đổi giao diện: màu, nền tối, cỡ chữ"; b.setAttribute("aria-label", b.title); b.textContent = "🎨"; b.onclick = function () { mo(b); }; h.appendChild(b);
    });
})(window, document);
