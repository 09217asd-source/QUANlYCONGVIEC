/* =====================================================================================================
   HIỆU ỨNG NGÀY LỄ VIỆT NAM (12/12/2026, chủ dự án: «Cho thêm các hiệu ứng phong phú» cho bộ màu ngày lễ)
   - Chỉ chạy khi đang dịp lễ và bộ màu ngày lễ đang bật (_Layout gắn html[data-sb-ngayle], window.sbNgayLe0 do máy chủ tính).
   - Lần mở trang ĐẦU TIÊN trong ngày: hiệu ứng rơi / bay / pháo hoa ~12 giây rồi tự tắt dần + lời chúc (có ✕, Esc).
     Các trang sau chỉ còn nút nhỏ trên đầu trang (bấm = xem lại). Không cản bấm chuột (pointer-events:none).
   - Tắt hẳn: menu tài khoản › Giao diện › «Hiệu ứng: Tắt» (khoá SmartBee.UI:<user>:ngayle-hieuung = "tat").
   - Máy đặt «giảm chuyển động» (prefers-reduced-motion) → không chạy hạt, chỉ lời chúc. Ẩn tab → tạm dừng. Điện thoại: một nửa số hạt.
   ===================================================================================================== */
(function () {
    "use strict";
    try { if (window.top !== window) return; } catch (e) { return; }
    var H = document.documentElement;
    if (H.classList.contains("sb-embed")) return;
    var U = H.getAttribute("data-sb-user") || "anonymous";
    var MK_TAT = "SmartBee.UI:" + U + ":ngayle-hieuung", MK_NGAY = "SmartBee.UI:" + U + ":ngayle-hieuung-ngay";
    function doc(k) { try { return localStorage.getItem(k); } catch (e) { return null; } }
    function ghi(k, v) { try { if (v == null) localStorage.removeItem(k); else localStorage.setItem(k, v); } catch (e) { } }
    var giam = false; try { giam = window.matchMedia("(prefers-reduced-motion: reduce)").matches; } catch (e) { }
    var dt = window.innerWidth < 768;

    // ---------- cấu hình theo dịp ----------
    var CH = {
        "le-tet": { icon: "fa-gift", loi: "Chúc mừng năm mới! An khang thịnh vượng, vạn sự như ý.", hat: [["hoa", "#FFD23F", 5], ["hoa", "#F9A8C9", 3], ["lixi", "#D7192D", 1]], phao: ["#F59E0B", "#E11D48", "#FFD23F", "#DC2626"], phaoGiay: 5 },
        "le-codo": { icon: "fa-flag", loi: "Chào mừng ngày lễ lớn của dân tộc! Chúc bạn kỳ nghỉ vui vẻ, an toàn.", mat: .6, hat: [["sao", "#F5B700", 3], ["canh", "#DA251D", 1]], phao: ["#F5B700", "#E11D2E", "#FF6B00"], phaoGiay: 12 },
        "le-trungthu": { icon: "fa-moon", loi: "Trung thu vui vẻ! Chúc bạn và gia đình một mùa trăng đoàn viên ấm áp.", mat: .4, hat: [["denlong", "#FF8A1F", 3], ["lapLanh", "#FFE7A3", 2]], trang: true },
        "le-phunu": { icon: "fa-heart", loi: "Chúc mừng ngày Phụ nữ! Luôn xinh đẹp, hạnh phúc và thành công.", mat: .8, hat: [["canh", "#F472B6", 4], ["canh", "#FB7185", 2], ["tim", "#E11D48", 2]] },
        "le-nhagiao": { icon: "fa-graduation-cap", loi: "Tri ân thầy cô nhân ngày Nhà giáo Việt Nam 20/11!", mat: .7, hat: [["hoa", "#FACC15", 2], ["hoa", "#F472B6", 2], ["hoa", "#60A5FA", 2], ["lapLanh", "#FFFFFF", 2]] },
        "le-namoi": { icon: "fa-glass-cheers", loi: "Chúc mừng năm mới! Một năm mới nhiều niềm vui và thành công.", mat: .7, hat: [["sao", "#F59E0B", 3], ["canh", "#2563EB", 1], ["canh", "#DC2626", 1], ["lapLanh", "#FCD34D", 2]], phao: ["#F59E0B", "#DC2626", "#2563EB", "#16A34A"], phaoGiay: 12 },
        "le-giangsinh": { icon: "fa-snowflake", loi: "Giáng sinh an lành! Chúc bạn một mùa lễ ấm áp bên người thân.", mat: 1.2, hat: [["tuyet", "#CBD5E1", 6], ["sao", "#F59E0B", 1]] }
    };
    function leHienTai() { var k = H.getAttribute("data-sb-ngayle"); return k && CH[k] ? k : null; }
    var info = window.sbNgayLe0 || {};
    function cauHinh(k) {
        var c = CH[k]; if (!c) return null;
        var r = Object.assign({}, c);
        if (k === "le-tet" && /Đón Tết/.test(info.ten || "")) r.loi = "Sắp Tết rồi! Chúc bạn một năm cũ khép lại thật trọn vẹn.";
        return r;
    }

    // ---------- động cơ hạt (canvas) ----------
    var cv = null, cx = null, W = 0, Hh = 0, DPR = 1, hat = [], phao = [], tia = [], chay = false, raf = 0, batDau = 0, thoiGian = 12000, cfg = null, tamDung = false;
    function khoiTao() {
        if (cv) return;
        cv = document.createElement("canvas"); cv.className = "sb-nl-canvas"; cv.setAttribute("aria-hidden", "true");
        document.body.appendChild(cv); cx = cv.getContext("2d"); doiCo();
        window.addEventListener("resize", doiCo);
        document.addEventListener("visibilitychange", function () { tamDung = document.hidden; if (!tamDung && chay) { raf = requestAnimationFrame(ve); } });
    }
    function doiCo() { if (!cv) return; DPR = Math.min(window.devicePixelRatio || 1, 2); W = window.innerWidth; Hh = window.innerHeight; cv.width = W * DPR; cv.height = Hh * DPR; cv.style.width = W + "px"; cv.style.height = Hh + "px"; cx.setTransform(DPR, 0, 0, DPR, 0, 0); }
    function ng(a, b) { return a + Math.random() * (b - a); }
    function chonLoai() { var tong = 0, i; for (i = 0; i < cfg.hat.length; i++) tong += cfg.hat[i][2]; var r = Math.random() * tong; for (i = 0; i < cfg.hat.length; i++) { r -= cfg.hat[i][2]; if (r <= 0) return cfg.hat[i]; } return cfg.hat[0]; }
    function taoHat(dau) {
        var l = chonLoai(), loai = l[0], len = loai === "denlong" || loai === "tim";
        var p = { loai: loai, mau: l[1], x: ng(0, W), y: dau ? ng(-Hh, 0) : -30, r: ng(6, 13), vx: ng(-.4, .4), vy: ng(.6, 1.6), goc: ng(0, 6.28), vg: ng(-.03, .03), lac: ng(0, 6.28), a: 1 };
        if (loai === "tuyet") { p.r = ng(2, 5); p.vy = ng(.5, 1.3); }
        if (loai === "lapLanh") { p.r = ng(1.5, 3.5); p.vy = ng(-.2, .2); p.vx = ng(-.15, .15); p.y = ng(0, Hh * .7); p.nhap = ng(0, 6.28); }
        if (loai === "lixi") { p.r = ng(9, 13); p.vy = ng(1, 1.8); }
        if (len) { p.y = dau ? ng(Hh * .3, Hh * 1.3) : Hh + 30; p.vy = -ng(.5, 1.1); p.r = loai === "denlong" ? ng(11, 18) : ng(7, 12); }
        return p;
    }
    function veHoa(p) { cx.save(); cx.translate(p.x, p.y); cx.rotate(p.goc); cx.fillStyle = p.mau; for (var i = 0; i < 5; i++) { cx.beginPath(); cx.ellipse(0, -p.r * .55, p.r * .32, p.r * .55, 0, 0, 6.29); cx.fill(); cx.rotate(1.2566); } cx.fillStyle = "#B45309"; cx.beginPath(); cx.arc(0, 0, p.r * .18, 0, 6.29); cx.fill(); cx.restore(); }
    function veCanh(p) { cx.save(); cx.translate(p.x, p.y); cx.rotate(p.goc); cx.fillStyle = p.mau; cx.beginPath(); cx.ellipse(0, 0, p.r * .45, p.r * .8, 0, 0, 6.29); cx.fill(); cx.globalAlpha *= .35; cx.fillStyle = "#fff"; cx.beginPath(); cx.ellipse(-p.r * .1, -p.r * .2, p.r * .12, p.r * .4, 0, 0, 6.29); cx.fill(); cx.restore(); }
    function veSao(p, r) { r = r || p.r; cx.save(); cx.translate(p.x, p.y); cx.rotate(p.goc); cx.fillStyle = p.mau; cx.beginPath(); for (var i = 0; i < 10; i++) { var rr = i % 2 ? r * .42 : r, g = i * .6283 - 1.5708; cx.lineTo(Math.cos(g) * rr, Math.sin(g) * rr); } cx.closePath(); cx.fill(); cx.restore(); }
    function veTim(p) { var r = p.r; cx.save(); cx.translate(p.x, p.y); cx.rotate(Math.sin(p.lac) * .25); cx.fillStyle = p.mau; cx.beginPath(); cx.moveTo(0, r * .35); cx.bezierCurveTo(-r * 1.1, -r * .35, -r * .45, -r * 1.05, 0, -r * .45); cx.bezierCurveTo(r * .45, -r * 1.05, r * 1.1, -r * .35, 0, r * .35); cx.fill(); cx.restore(); }
    function veTuyet(p) { cx.save(); cx.fillStyle = "#FFFFFF"; cx.strokeStyle = "rgba(100,116,139,.55)"; cx.lineWidth = 1; cx.beginPath(); cx.arc(p.x, p.y, p.r + .5, 0, 6.29); cx.fill(); cx.stroke(); cx.restore(); }   // trắng viền xám: thấy được cả trên nền sáng
    function veLapLanh(p) { var s = (Math.sin(p.nhap) + 1) / 2; cx.save(); cx.globalAlpha *= .3 + .7 * s; cx.strokeStyle = p.mau; cx.lineWidth = 1.2; var r = p.r * (1 + s); cx.beginPath(); cx.moveTo(p.x - r * 2, p.y); cx.lineTo(p.x + r * 2, p.y); cx.moveTo(p.x, p.y - r * 2); cx.lineTo(p.x, p.y + r * 2); cx.stroke(); cx.fillStyle = p.mau; cx.beginPath(); cx.arc(p.x, p.y, r * .5, 0, 6.29); cx.fill(); cx.restore(); }
    function veLiXi(p) { var w = p.r * 1.2, h = p.r * 1.7; cx.save(); cx.translate(p.x, p.y); cx.rotate(p.goc * .4); cx.fillStyle = p.mau; cx.fillRect(-w / 2, -h / 2, w, h); cx.fillStyle = "#F6C445"; cx.fillRect(-w / 2, -h / 2, w, h * .22); cx.beginPath(); cx.arc(0, h * .08, w * .22, 0, 6.29); cx.fill(); cx.restore(); }
    function veDenLong(p) {
        var r = p.r; cx.save(); cx.translate(p.x + Math.sin(p.lac) * 3, p.y);
        var g = cx.createRadialGradient(0, 0, r * .2, 0, 0, r * 2.4); g.addColorStop(0, "rgba(255,190,90,.45)"); g.addColorStop(1, "rgba(255,190,90,0)"); cx.fillStyle = g; cx.beginPath(); cx.arc(0, 0, r * 2.4, 0, 6.29); cx.fill();
        cx.fillStyle = p.mau; cx.beginPath(); cx.ellipse(0, 0, r * .85, r, 0, 0, 6.29); cx.fill();
        cx.strokeStyle = "rgba(120,40,0,.45)"; cx.lineWidth = 1; for (var i = -1; i <= 1; i++) { cx.beginPath(); cx.ellipse(0, 0, r * .3 * Math.abs(i) + .1, r, 0, 0, 6.29); cx.stroke(); }
        cx.fillStyle = "#7A2E00"; cx.fillRect(-r * .45, -r * 1.12, r * .9, r * .22); cx.fillRect(-r * .45, r * .9, r * .9, r * .22);
        cx.strokeStyle = "#F6C445"; cx.beginPath(); cx.moveTo(0, r * 1.12); cx.lineTo(0, r * 1.6); cx.stroke(); cx.restore();
    }
    function banPhao() {
        var mau = cfg.phao[Math.floor(Math.random() * cfg.phao.length)];
        phao.push({ x: ng(W * .15, W * .85), y: Hh, vy: -ng(Hh / 95, Hh / 70), dich: ng(Hh * .15, Hh * .45), mau: mau });
    }
    function no(f) {
        var n = dt ? 28 : 46;
        for (var i = 0; i < n; i++) { var g = i / n * 6.283, v = ng(1.5, 4.2); tia.push({ x: f.x, y: f.y, vx: Math.cos(g) * v, vy: Math.sin(g) * v, a: 1, mau: f.mau }); }
    }
    var lanPhao = 0;
    function ve(t) {
        if (!chay || tamDung) return;
        var tr = t - batDau, het = tr > thoiGian, mo = het ? Math.max(0, 1 - (tr - thoiGian) / 1500) : 1;
        cx.clearRect(0, 0, W, Hh);
        if (cfg.trang) { var gm = cx.createRadialGradient(W - 110, 110, 10, W - 110, 110, 120); gm.addColorStop(0, "rgba(255,240,190," + (.95 * mo) + ")"); gm.addColorStop(.35, "rgba(255,226,150," + (.55 * mo) + ")"); gm.addColorStop(1, "rgba(255,226,150,0)"); cx.fillStyle = gm; cx.beginPath(); cx.arc(W - 110, 110, 120, 0, 6.29); cx.fill(); }
        cx.globalAlpha = mo;
        for (var i = 0; i < hat.length; i++) {
            var p = hat[i]; p.lac += .02; p.goc += p.vg; p.x += p.vx + Math.sin(p.lac) * .5; p.y += p.vy; if (p.nhap != null) p.nhap += .06;
            if (!het) { if (p.vy > 0 && p.y > Hh + 30) Object.assign(p, taoHat(false)); if (p.vy < 0 && p.y < -40) Object.assign(p, taoHat(false)); if (p.loai === "lapLanh" && Math.random() < .002) Object.assign(p, taoHat(true)); }
            switch (p.loai) { case "hoa": veHoa(p); break; case "canh": veCanh(p); break; case "sao": veSao(p); break; case "tim": veTim(p); break; case "tuyet": veTuyet(p); break; case "lapLanh": veLapLanh(p); break; case "lixi": veLiXi(p); break; case "denlong": veDenLong(p); break; }
        }
        if (cfg.phao && !het && tr < (cfg.phaoGiay || 0) * 1000 && t - lanPhao > (dt ? 900 : 600)) { lanPhao = t; banPhao(); }
        for (i = phao.length - 1; i >= 0; i--) { var f = phao[i]; f.y += f.vy; cx.fillStyle = f.mau; cx.beginPath(); cx.arc(f.x, f.y, 2.2, 0, 6.29); cx.fill(); if (f.y <= f.dich) { no(f); phao.splice(i, 1); } }
        for (i = tia.length - 1; i >= 0; i--) { var s = tia[i]; s.vx *= .985; s.vy = s.vy * .985 + .045; s.x += s.vx; s.y += s.vy; s.a -= .011; if (s.a <= 0) { tia.splice(i, 1); continue; } cx.save(); cx.globalAlpha = mo * s.a; cx.fillStyle = s.mau; cx.shadowColor = s.mau; cx.shadowBlur = 6; cx.beginPath(); cx.arc(s.x, s.y, 2.6, 0, 6.29); cx.fill(); cx.restore(); }
        cx.globalAlpha = 1;
        if (het && mo <= 0) { dung(); return; }
        raf = requestAnimationFrame(ve);
    }
    function dung() { chay = false; cancelAnimationFrame(raf); hat = []; phao = []; tia = []; if (cx) cx.clearRect(0, 0, W, Hh); if (cv) cv.style.display = "none"; }
    function chayHieuUng(ms) {
        var k = leHienTai(); if (!k || giam) return;
        cfg = cauHinh(k); khoiTao(); cv.style.display = "block"; dung(); cv.style.display = "block";
        var n = Math.round((dt ? 34 : 70) * (cfg.mat || 1));
        hat = []; for (var i = 0; i < n; i++) hat.push(taoHat(true));
        thoiGian = ms || 12000; chay = true; lanPhao = 0; batDau = performance.now(); raf = requestAnimationFrame(function (t) { batDau = t; ve(t); });
    }

    // ---------- lời chúc (có ✕ + Esc, tự ẩn) ----------
    var loiEl = null, henLoi = 0;
    function hienLoi() {
        var k = leHienTai(); if (!k) return; var c = cauHinh(k);
        if (!loiEl) {
            loiEl = document.createElement("div"); loiEl.className = "sb-nl-loi"; loiEl.setAttribute("role", "status");
            loiEl.innerHTML = "<i class='fas sb-nl-loi__ic' aria-hidden='true'></i><div class='sb-nl-loi__nd'><strong></strong><span></span></div><button type='button' class='sb-nl-loi__dong' aria-label='Đóng lời chúc' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button>";
            document.body.appendChild(loiEl);
            loiEl.querySelector(".sb-nl-loi__dong").addEventListener("click", anLoi);
            document.addEventListener("keydown", function (e) { if (e.key === "Escape" && loiEl && loiEl.classList.contains("hien")) anLoi(); });
        }
        loiEl.querySelector(".sb-nl-loi__ic").className = "fas sb-nl-loi__ic " + c.icon;
        loiEl.querySelector("strong").textContent = info.ten || "";
        loiEl.querySelector("span").textContent = c.loi;
        requestAnimationFrame(function () { loiEl.classList.add("hien"); });
        clearTimeout(henLoi); henLoi = setTimeout(anLoi, 9000);
    }
    function anLoi() { if (loiEl) loiEl.classList.remove("hien"); clearTimeout(henLoi); }

    // ---------- nút nhỏ trên đầu trang (bấm = xem lại) ----------
    var nut = null;
    function veNut() {
        // 16/12/2026: trang quét QR không tài khoản (ChamNhanhQr) không có .main-header → đặt nút vào chỗ đánh dấu [data-sb-nl-noi] (cạnh 🎨)
        var k = leHienTai(), ul = document.querySelector(".main-header .sb-right") || document.querySelector(".main-header .navbar-nav.ml-auto") || document.querySelector("[data-sb-nl-noi]");
        if (!k) { if (nut) nut.hidden = true; return; }
        if (!ul) return;
        if (!nut) {
            nut = document.createElement(ul.tagName === "UL" ? "li" : "span"); nut.className = "nav-item sb-nl-nut-li";
            nut.innerHTML = "<button type='button' class='sb-nl-nut' aria-label='Hiệu ứng ngày lễ — bấm để xem lại'><i class='fas' aria-hidden='true'></i></button>";
            ul.insertBefore(nut, ul.firstChild);
            nut.querySelector("button").addEventListener("click", function () { hienLoi(); if (hieuUngBat()) chayHieuUng(9000); });
        }
        nut.hidden = false;
        nut.querySelector("i").className = "fas " + cauHinh(k).icon;
        nut.querySelector("button").title = (info.ten || "Ngày lễ") + " — bấm để xem lại hiệu ứng";
    }

    function hieuUngBat() { return doc(MK_TAT) !== "tat"; }
    window.sbNgayLeHieuUng = {
        bat: hieuUngBat,
        dat: function (on) { ghi(MK_TAT, on ? null : "tat"); if (!on) dung(); else if (leHienTai()) chayHieuUng(6000); },
        xemLai: function () { hienLoi(); chayHieuUng(9000); }
    };

    function batDauTrang() {
        veNut();
        var k = leHienTai(); if (!k) return;
        var homNay = new Date().toISOString().slice(0, 10), daXem = doc(MK_NGAY);
        if (daXem === homNay + ":" + k) return;   // đã chạy hôm nay → chỉ còn nút
        ghi(MK_NGAY, homNay + ":" + k);
        setTimeout(function () { hienLoi(); if (hieuUngBat()) chayHieuUng(12000); }, 600);
    }
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", batDauTrang); else batDauTrang();
    // bật / tắt màu ngày lễ hoặc tự chọn màu khác → cập nhật nút, dừng hiệu ứng khi không còn ngày lễ
    if (window.jQuery) jQuery(document).on("sbngaylechange", function () { veNut(); if (!leHienTai()) { dung(); anLoi(); } });
})();
