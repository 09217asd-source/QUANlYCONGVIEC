/* sb-sinhnhat.js (03/12/2026) — SINH NHẬT người dùng (nạp trong _Layout, mọi trang)
   - Đúng ngày sinh nhật: dùng cửa sổ chúc mừng CÓ SẴN (site.js sbSinhNhat); script này chỉ hiện dự phòng nếu cửa sổ cũ không hiện.
   - Sắp đến (≤ 10 ngày): nhãn nhắc nhỏ góc dưới — càng gần ngày càng SÁNG / nổi bật hơn (độ đậm màu tăng theo số ngày lùi). Đóng được trong ngày.
   Dữ liệu: POST /ThongTinNhanSu/TcApi/sinh-nhat (chỉ ngày sinh của chính người đăng nhập), nhớ trong ngày (localStorage) để không gọi lại mỗi trang. */
(function () {
    // Lưu ý: window.sbSinhNhat là tính năng CÓ SẴN (site.js + Header: chúc mừng đúng ngày cho mình và đồng nghiệp) — không dùng tên này
    if (window.__sbSnSapDen || window.self !== window.top || /^\/Account\//i.test(location.pathname)) return;
    window.__sbSnSapDen = true;
    var BIEN_DO = 10, hn = new Date(); hn.setHours(0, 0, 0, 0);
    var ngayKhoa = hn.getFullYear() + "-" + (hn.getMonth() + 1) + "-" + hn.getDate();
    var ai = ""; try { ai = localStorage.getItem("sbNguoiDungCuoi") || ""; } catch (e) { }
    function nho(k, v) { try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v); } catch (e) { } return null; }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function soNgayToi(ns) {
        var d = new Date(ns); if (isNaN(d)) { var m = /\/Date\((-?\d+)/.exec(ns || ""); d = m ? new Date(+m[1]) : null; } if (!d || isNaN(d)) return null;
        var lan = new Date(hn.getFullYear(), d.getMonth(), d.getDate()); if (lan < hn) lan = new Date(hn.getFullYear() + 1, d.getMonth(), d.getDate());
        return { con: Math.round((lan - hn) / 864e5), tuoi: lan.getFullYear() - d.getFullYear() };
    }
    function css() {
        if (document.getElementById("sbSnCss")) return;
        var s = document.createElement("style"); s.id = "sbSnCss";
        s.textContent = ".sbsn-man{position:fixed;inset:0;z-index:20010;background:rgba(15,23,42,.35);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".sbsn-the{position:relative;background:var(--color-white,#fff);border-radius:18px;max-width:400px;width:100%;padding:28px 24px 22px;text-align:center;box-shadow:0 20px 50px rgba(0,0,0,.25);overflow:hidden}" +
            ".sbsn-the .sbsn-banh{font-size:54px;line-height:1;margin-bottom:8px;animation:sbsnNay 1.6s ease-in-out infinite}" +
            ".sbsn-the h2{font-size:20px;font-weight:800;margin:0 0 6px;color:var(--text-title-color,#35445c)}.sbsn-the p{font-size:13.5px;line-height:1.55;color:var(--text-color,#4c5768);margin:0 0 16px}" +
            ".sbsn-the button.sbsn-ok{height:41px;padding:0 22px;border:0;border-radius:10px;background:var(--primary-color,#3166b3);color:#fff;font-weight:600;cursor:pointer}" +
            ".sbsn-x{position:absolute;top:8px;right:8px;width:41px;height:41px;border:0;background:none;font-size:22px;color:var(--font-color,#8a94a3);cursor:pointer;border-radius:8px}" +
            ".sbsn-giay{position:absolute;top:-10px;width:8px;height:14px;border-radius:2px;opacity:.85;animation:sbsnRoi 3.2s linear infinite}" +
            "@keyframes sbsnRoi{to{transform:translateY(460px) rotate(540deg)}}@keyframes sbsnNay{50%{transform:translateY(-6px) scale(1.06)}}" +
            ".sbsn-nhan{position:fixed;left:50%;transform:translateX(-50%);bottom:56px;z-index:1040;display:flex;align-items:center;gap:8px;max-width:calc(100vw - 32px);padding:8px 8px 8px 12px;border-radius:12px;font-size:13px;" +
            "color:var(--text-title-color,#35445c);border:1px solid color-mix(in srgb,var(--primary-color,#3166b3) var(--sbsn-vien,25%),var(--color-white,#fff));" +
            "background:color-mix(in srgb,var(--primary-color,#3166b3) var(--sbsn-dam,8%),var(--color-white,#fff));box-shadow:0 4px 16px rgba(0,0,0,calc(var(--sbsn-bong,.06)))}" +
            ".sbsn-nhan b{font-weight:700}.sbsn-nhan button{width:32px;height:32px;border:0;background:none;color:var(--font-color,#6b7686);border-radius:8px;cursor:pointer;font-size:16px}" +
            "@media (prefers-reduced-motion:reduce){.sbsn-banh,.sbsn-giay{animation:none!important}}";
        document.head.appendChild(s);
    }
    function chucMung(x) {
        if (nho("sbSnChuc_" + ai) === ngayKhoa) return; nho("sbSnChuc_" + ai, ngayKhoa); css();
        var giay = ""; for (var i = 0; i < 18; i++) giay += "<i class='sbsn-giay' style='left:" + (i * 5.6) + "%;animation-delay:" + (i % 6) * .45 + "s;background:" + ["#f59e0b", "#ec4899", "#3b82f6", "#10b981", "#8b5cf6", "#ef4444"][i % 6] + "'></i>";
        var d = document.createElement("div"); d.className = "sbsn-man"; d.setAttribute("role", "dialog"); d.setAttribute("aria-modal", "true"); d.setAttribute("aria-label", "Chúc mừng sinh nhật");
        d.innerHTML = "<div class='sbsn-the'>" + giay + "<button type='button' class='sbsn-x' aria-label='Đóng'>&times;</button><div class='sbsn-banh' aria-hidden='true'>🎂</div>" +
            "<h2>Chúc mừng sinh nhật" + (x.HoTen ? ", " + E(x.HoTen.split(" ").pop()) : "") + "!</h2><p>Chúc bạn tuổi " + x.tuoi + " thật nhiều sức khoẻ, niềm vui và thành công. Cảm ơn bạn đã đồng hành cùng công ty! 🎉</p>" +
            "<button type='button' class='sbsn-ok'>Cảm ơn!</button></div>";
        document.body.appendChild(d);
        function dong() { d.remove(); }
        d.addEventListener("click", function (e) { if (e.target === d || e.target.closest(".sbsn-x, .sbsn-ok")) dong(); });
        document.addEventListener("keydown", function k(e) { if (e.key === "Escape") { dong(); document.removeEventListener("keydown", k); } });
        setTimeout(function () { var b = d.querySelector(".sbsn-ok"); if (b) b.focus(); }, 50);
    }
    function nhacSapDen(x) {
        if (nho("sbSnAn_" + ai) === ngayKhoa) return; css();
        var gan = (BIEN_DO - x.con) / (BIEN_DO - 1);   // 0 (còn 10 ngày) → 1 (còn 1 ngày): càng gần càng sáng / đậm
        var d = document.createElement("div"); d.className = "sbsn-nhan"; d.setAttribute("role", "status");
        d.style.setProperty("--sbsn-dam", Math.round(6 + gan * 26) + "%"); d.style.setProperty("--sbsn-vien", Math.round(20 + gan * 55) + "%"); d.style.setProperty("--sbsn-bong", (0.05 + gan * 0.12).toFixed(2));
        d.innerHTML = "<span aria-hidden='true' style='font-size:" + Math.round(16 + gan * 8) + "px'>🎂</span><span>" + (x.con === 1 ? "<b>Ngày mai</b> là sinh nhật của bạn!" : "Còn <b>" + x.con + " ngày</b> nữa là sinh nhật của bạn") + "</span><button type='button' aria-label='Ẩn hôm nay' title='Ẩn hôm nay'>&times;</button>";
        document.body.appendChild(d);
        d.querySelector("button").addEventListener("click", function () { nho("sbSnAn_" + ai, ngayKhoa); d.remove(); });
    }
    // Đúng ngày: cửa sổ chúc mừng của tính năng có sẵn (sbSinhNhat, Header) đã hiện → ở đây chỉ dự phòng khi tính năng cũ không hiện được
    function xet(ns, hoTen) { var x = soNgayToi(ns); if (!x) return; x.HoTen = hoTen; if (x.con === 0) { setTimeout(function () { if (!document.querySelector(".sn-pop")) chucMung(x); }, 4000); } else if (x.con <= BIEN_DO) nhacSapDen(x); }
    function chay() {
        var k = "sbSnDl_" + ai, c = null; try { c = JSON.parse(nho(k) || "null"); } catch (e) { }
        if (c && c.d === ngayKhoa) { if (c.ns) xet(c.ns, c.ten); return; }
        fetch("/ThongTinNhanSu/TcApi/sinh-nhat", { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: "{}" })
            .then(function (r) { return r.json(); }).then(function (r) {
                var x = r && r.IsSuccess && r.Data || {}; nho(k, JSON.stringify({ d: ngayKhoa, ns: x.NgaySinh || null, ten: x.HoTen || "" }));
                if (x.NgaySinh) xet(x.NgaySinh, x.HoTen);
            }).catch(function () { });
    }
    // không chờ sự kiện load (trang có ảnh / kết nối realtime chậm có thể rất lâu mới «load»): chạy sau khi DOM sẵn sàng 3 giây
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", function () { setTimeout(chay, 3000); }); else setTimeout(chay, 3000);
})();
