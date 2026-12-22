/* sb-khoaphien.js (03/12/2026) — MÀN HÌNH KHOÁ KHI HẾT PHIÊN ĐĂNG NHẬP (nguyên tắc chung toàn hệ thống)
   Hết phiên: KHÔNG tự chuyển trang. Khoá màn hình hiện tại (làm mờ nội dung) và để người dùng chọn:
     • «Tiếp tục làm việc»: nhập mật khẩu → đăng nhập lại ngay tại chỗ (POST /Account/Login, AJAX), giữ nguyên trang & dữ liệu đang nhập;
       đổi sang tài khoản khác thì tải lại trang để không lẫn quyền / dữ liệu.
     • «Đăng xuất»: về trang đăng nhập.
   Dùng ở: site.js (sbHetPhien — AJAX/fetch nhận 401) và Views/Shared/Error.cshtml (mở trang khi đã hết phiên → khoá rồi tải lại trang).
   Tên đăng nhập gần nhất lưu ở localStorage «sbNguoiDungCuoi» (_Layout ghi mỗi lần mở trang). Màu theo theme-* (có giá trị dự phòng). */
(function () {
    if (window.sbKhoaPhien) return;
    var dangMo = false;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    window.sbKhoaPhien = function (o) {
        o = o || {};
        if (dangMo) return; dangMo = true;
        var ten = ""; try { ten = localStorage.getItem("sbNguoiDungCuoi") || ""; } catch (e) { }
        var st = document.createElement("style");
        st.textContent =
            ".sbkp{position:fixed;inset:0;z-index:2147483000;display:flex;align-items:center;justify-content:center;padding:16px;background:rgba(15,23,42,.38);-webkit-backdrop-filter:blur(6px);backdrop-filter:blur(6px);font-family:inherit}" +
            ".sbkp-the{background:var(--color-white,#fff);border-radius:16px;width:100%;max-width:380px;padding:24px 22px 20px;box-shadow:0 20px 50px rgba(0,0,0,.25);color:var(--text-color,#374151)}" +
            ".sbkp-ic{width:48px;height:48px;border-radius:14px;display:flex;align-items:center;justify-content:center;margin:0 auto 10px;background:var(--primary-color-soft,#eef2ff);color:var(--primary-color,#4f46e5);font-size:20px}" +
            ".sbkp h2{font-size:17px;font-weight:700;margin:0 0 4px;text-align:center;color:var(--text-title-color,#111827)}" +
            ".sbkp p{font-size:13px;line-height:1.5;margin:0 0 14px;text-align:center;color:var(--font-color,#6b7280)}" +
            ".sbkp label{display:block;font-size:12px;font-weight:600;margin:0 0 4px;color:var(--font-color,#6b7280)}" +
            ".sbkp input{width:100%;box-sizing:border-box;height:41px;border:1px solid var(--border-color,#d6dbe3);border-radius:10px;padding:0 12px;font-size:14px;margin:0 0 10px;background:var(--color-white,#fff);color:var(--text-title-color,#111827)}" +
            ".sbkp input:focus{outline:2px solid var(--primary-color,#4f46e5);outline-offset:-1px}" +
            ".sbkp-ten{display:flex;align-items:center;gap:8px;height:41px;border:1px solid var(--border-color,#d6dbe3);border-radius:10px;padding:0 12px;margin:0 0 10px;font-size:14px;background:var(--bg-color,#f7f9fd)}" +
            ".sbkp-ten b{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;color:var(--text-title-color,#111827)}" +
            ".sbkp-ten button{border:0;background:none;color:var(--primary-color,#4f46e5);font-size:13px;cursor:pointer;padding:0}" +
            ".sbkp-loi{min-height:18px;font-size:13px;color:var(--color-danger,#c0392b);margin:-4px 0 8px}" +
            ".sbkp-nut{display:flex;gap:8px}.sbkp-nut button{flex:1;height:41px;border-radius:10px;font-size:14px;font-weight:600;cursor:pointer;border:1px solid var(--border-color,#d6dbe3);background:var(--color-white,#fff);color:var(--text-color,#374151)}" +
            ".sbkp-nut .chinh{background:var(--primary-color,#4f46e5);border-color:var(--primary-color,#4f46e5);color:#fff}.sbkp-nut button[disabled]{opacity:.6;cursor:wait}";
        var d = document.createElement("div");
        d.className = "sbkp"; d.setAttribute("role", "alertdialog"); d.setAttribute("aria-modal", "true"); d.setAttribute("aria-labelledby", "sbkpTieuDe");
        d.innerHTML = '<form class="sbkp-the" autocomplete="on"><div class="sbkp-ic" aria-hidden="true">🔒</div>' +
            '<h2 id="sbkpTieuDe">Phiên làm việc đã hết hạn</h2><p>Màn hình đã khoá để bảo vệ dữ liệu. Nhập mật khẩu để tiếp tục làm việc ngay tại trang này' + (o.taiLai ? "" : " — dữ liệu đang nhập vẫn được giữ") + '.</p>' +
            (ten ? '<div class="sbkp-ten"><span aria-hidden="true">👤</span><b>' + E(ten) + '</b><button type="button" data-k="doi">Đổi tài khoản</button></div><input type="text" name="UserName" value="' + E(ten) + '" autocomplete="username" hidden>'
                 : '<label for="sbkpTen">Tên đăng nhập</label><input id="sbkpTen" type="text" name="UserName" autocomplete="username" required>') +
            '<label for="sbkpMk">Mật khẩu</label><input id="sbkpMk" type="password" name="Password" autocomplete="current-password" required>' +
            '<div class="sbkp-loi" role="alert"></div><div class="sbkp-nut"><button type="button" data-k="thoat">Đăng xuất</button><button type="submit" class="chinh">Tiếp tục làm việc</button></div></form>';
        (document.head || document.documentElement).appendChild(st);
        (document.body || document.documentElement).appendChild(d);
        var f = d.querySelector("form"), loi = d.querySelector(".sbkp-loi"), nut = d.querySelector("button[type=submit]");
        setTimeout(function () { (d.querySelector("#sbkpMk") || d.querySelector("input:not([hidden])")).focus(); }, 30);
        d.addEventListener("click", function (e) {
            var k = e.target.closest("[data-k]"); if (!k) return;
            if (k.getAttribute("data-k") === "thoat") { location.href = "/Account/Logout"; return; }
            if (k.getAttribute("data-k") === "doi") {
                var tenO = d.querySelector(".sbkp-ten"); var an = d.querySelector("input[name=UserName]");
                tenO.outerHTML = '<label for="sbkpTen">Tên đăng nhập</label>'; an.hidden = false; an.id = "sbkpTen"; an.value = ""; an.required = true; an.focus();
            }
        });
        // giữ phím Tab trong khung khoá
        d.addEventListener("keydown", function (e) {
            if (e.key !== "Tab") return;
            var ds = [].slice.call(d.querySelectorAll("input:not([hidden]),button")); var dau = ds[0], cuoi = ds[ds.length - 1];
            if (e.shiftKey && document.activeElement === dau) { e.preventDefault(); cuoi.focus(); } else if (!e.shiftKey && document.activeElement === cuoi) { e.preventDefault(); dau.focus(); }
        });
        f.addEventListener("submit", function (e) {
            e.preventDefault();
            var u = (f.UserName.value || "").trim(), p = f.Password.value || "";
            if (!u || !p) { loi.textContent = "Nhập tên đăng nhập và mật khẩu."; return; }
            nut.disabled = true; loi.textContent = "";
            var body = "UserName=" + encodeURIComponent(u) + "&Password=" + encodeURIComponent(p);
            fetch("/Account/Login", { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/x-www-form-urlencoded; charset=UTF-8", "X-Requested-With": "XMLHttpRequest" }, body: body })
                .then(function (r) { return r.json(); })
                .then(function (r) {
                    if (!r || !r.IsSuccess) { nut.disabled = false; loi.textContent = (r && r.Message) || "Đăng nhập không thành công."; f.Password.value = ""; f.Password.focus(); return; }
                    var doiNguoi = ten && u.toLowerCase() !== ten.toLowerCase();
                    try { localStorage.setItem("sbNguoiDungCuoi", u.toLowerCase()); } catch (x) { }
                    if (o.taiLai || doiNguoi) { location.reload(); return; }
                    document.cookie = "sb_chon_dv=; Max-Age=0; path=/";   // 14/12: đăng nhập lại cùng người tại chỗ → không hỏi chọn đơn vị
                    d.remove(); st.remove(); dangMo = false;
                    try { window.dispatchEvent(new CustomEvent("sb:dangNhapLai")); } catch (x) { }
                })
                .catch(function () { nut.disabled = false; loi.textContent = "Không kết nối được máy chủ, thử lại."; });
        });
    };
})();
