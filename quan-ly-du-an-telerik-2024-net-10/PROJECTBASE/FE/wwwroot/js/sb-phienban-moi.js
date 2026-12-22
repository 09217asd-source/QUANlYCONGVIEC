/* 11/12/2026 — BANNER «Hệ thống vừa nâng cấp lên phiên bản mới — Nhấn để làm mới»
   Hỏi /version (cổng điều phối hoặc FE) mỗi 60 giây + khi quay lại tab; «dauVet» khác lần đầu mở trang → hiện dải mỏng đầu màn hình.
   Nhấn → tải lại trang; ✕ → ẩn tới khi có bản mới hơn nữa. Không chặn thao tác đang làm (form đang nhập vẫn giữ tới khi người dùng tự bấm). */
(function (w, d) {
    "use strict";
    if (w.SBPhienBanMoi || !w.fetch || w.top !== w.self) return;   // trang nhúng iframe (sbembed) không hỏi riêng
    var dauVet = null, boQua = null, hen = null, CHU_KY = 60000;
    function hoi() {
        clearTimeout(hen);
        if (d.visibilityState === "hidden") return;
        fetch("/version", { cache: "no-store", credentials: "same-origin", headers: { "Accept": "application/json" } })
            .then(function (r) { return r.ok ? r.json() : null; })
            .then(function (v) {
                var dv = v && v.dauVet;
                if (!dv || /^\|*$/.test(String(dv))) return;
                if (dauVet === null) { dauVet = dv; return; }
                if (dv !== dauVet && dv !== boQua) hien(v);
            })
            .catch(function () { /* cổng đang chuyển luồng / mất mạng — thử lại chu kỳ sau */ })
            .then(function () { hen = setTimeout(hoi, CHU_KY); });
    }
    function hien(v) {
        if (d.getElementById("sbPbMoi")) return;
        if (!d.getElementById("sbPbMoiCss")) {
            var s = d.createElement("style"); s.id = "sbPbMoiCss";
            s.textContent = "#sbPbMoi{position:fixed;left:50%;top:10px;transform:translateX(-50%);z-index:10060;display:flex;align-items:center;gap:6px;max-width:calc(100vw - 20px);background:var(--color-white,#fff);color:var(--text-color,#35445c);border:1px solid var(--primary-color,#3166b3);border-radius:var(--sb-bo-khung,10px);box-shadow:0 8px 24px rgba(15,23,42,.18);padding:4px 4px 4px 12px;font-size:13.5px}" +
                "#sbPbMoi i.fa-rocket{color:var(--primary-color,#3166b3)}#sbPbMoi button{min-height:41px;border:0;background:transparent;cursor:pointer;border-radius:8px;font:inherit;color:inherit}" +
                "#sbPbMoi .lm{color:var(--primary-color,#3166b3);font-weight:600;padding:0 10px;text-align:left}#sbPbMoi .lm:hover,#sbPbMoi .x:hover{background:var(--border-color-grid,#ecf0f5)}#sbPbMoi .x{width:41px;font-size:18px;color:var(--text-muted,#6b7686)}" +
                "@media(max-width:767.98px){#sbPbMoi{top:auto;bottom:10px;width:calc(100vw - 20px)}#sbPbMoi .lm{flex:1}}";
            d.head.appendChild(s);
        }
        var b = d.createElement("div"); b.id = "sbPbMoi"; b.setAttribute("role", "status");
        var ten = v && (v.banPhatHanh || v.fe || v.be) ? " (" + String(v.banPhatHanh || v.fe || v.be).replace(/[<>&"]/g, "") + ")" : "";
        b.innerHTML = "<i class='fas fa-rocket'></i><button type='button' class='lm'>Hệ thống vừa nâng cấp lên phiên bản mới" + ten + " — Nhấn để làm mới</button><button type='button' class='x' aria-label='Đóng' title='Đóng'>&times;</button>";
        b.querySelector(".lm").onclick = function () { w.location.reload(); };
        b.querySelector(".x").onclick = function () { boQua = v.dauVet; b.remove(); };
        d.body.appendChild(b);
    }
    d.addEventListener("visibilitychange", function () { if (d.visibilityState === "visible") hoi(); });
    w.SBPhienBanMoi = { hoi: hoi };
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", function () { setTimeout(hoi, 3000); }); else setTimeout(hoi, 3000);
})(window, document);
