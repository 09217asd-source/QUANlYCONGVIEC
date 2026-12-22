/* 12/12/2026 — ĐĂNG NHẬP GOOGLE: nhắc liên kết + khối liên kết + thẻ cấu hình (đặc tả Google SSO phần II).
   FE: AccountController.Google.cs (GoogleBatDau / GoogleCallback), TaiKhoanController.Google.cs (GoogleApi/{lệnh}); BE TaiKhoanController.Google.cs.
   - Mọi trang (đã đăng nhập, quản trị đã bật Google, tài khoản chưa liên kết):
       banner «Mới: …» + «Liên kết ngay» + ✕ / Esc — đóng thì 7 ngày không hiện lại (theo tài khoản, máy này);
       chấm đỏ ở tên người dùng + mục «Hồ sơ của tôi» tới khi liên kết xong.
   - Sau khi Google trả về: toast thành công / lỗi (cookie ngắn sb_gg_kq do máy chủ đặt).
   - SBGoogle.khoi(el)          — khối «Đăng nhập bằng Google» trong Hồ sơ của tôi (liên kết / huỷ).
   - SBGoogle.cauHinh($el, o)   — thẻ «Đăng nhập Google» trong Cấu hình chung (chỉ admin / ceo; máy chủ kiểm) + danh sách liên kết.
   Chỉ dùng biến theme, không màu cứng ngoài màu logo Google. */
(function () {
    if (window.SBGoogle) return;
    var NGAY7 = 7 * 24 * 3600 * 1000;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function nguoi() { var a = document.querySelector("#sbHoursTrigger"); return ((a && a.getAttribute("data-sb-owner")) || (window.localStorage && localStorage.getItem("sbNguoiDungCuoi")) || "").toLowerCase(); }
    function api(lenh, d) {
        return $.ajax({ url: "/TaiKhoan/GoogleApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Có lỗi, vui lòng thử lại.").promise(); },
                  function () { return $.Deferred().reject("Không kết nối được máy chủ.").promise(); });
    }
    function bao(ok, m) { if (ok && window.showSuccessNotify) showSuccessNotify(m, 7000); else if (!ok && window.showErrorNotify) showErrorNotify(m, 8000); else alert(m); }
    function ngay(s) { if (!s) return ""; var d = window.kendo ? kendo.parseDate(s) : new Date(s); return d ? (window.kendo ? kendo.toString(d, "HH:mm dd/MM/yyyy") : d.toLocaleString()) : ""; }
    function moLienKet() { location.href = "/Account/GoogleBatDau?cheDo=lienket&ReturnUrl=" + encodeURIComponent(location.pathname + location.search); }
    var G_SVG = "<svg viewBox='0 0 48 48' aria-hidden='true' focusable='false'><path fill='#FFC107' d='M43.6 20.5H42V20H24v8h11.3C33.7 32.7 29.2 36 24 36c-6.6 0-12-5.4-12-12s5.4-12 12-12c3.1 0 5.8 1.2 7.9 3.1l5.7-5.7C34 6.1 29.3 4 24 4 12.9 4 4 12.9 4 24s8.9 20 20 20 20-8.9 20-20c0-1.3-.1-2.4-.4-3.5z'/><path fill='#FF3D00' d='M6.3 14.7l6.6 4.8C14.7 15.1 19 12 24 12c3.1 0 5.8 1.2 7.9 3.1l5.7-5.7C34 6.1 29.3 4 24 4 16.3 4 9.7 8.3 6.3 14.7z'/><path fill='#4CAF50' d='M24 44c5.2 0 9.9-2 13.4-5.2l-6.2-5.2C29.2 35.1 26.7 36 24 36c-5.2 0-9.6-3.3-11.3-7.9l-6.5 5C9.5 39.6 16.2 44 24 44z'/><path fill='#1976D2' d='M43.6 20.5H42V20H24v8h11.3c-.8 2.2-2.2 4.2-4.1 5.6l6.2 5.2C37 39.2 44 34 44 24c0-1.3-.1-2.4-.4-3.5z'/></svg>";

    function css() {
        if (document.getElementById("sbGgCss")) return;
        var s = document.createElement("style"); s.id = "sbGgCss";
        s.textContent =
            ".sbgg-ban{display:flex;align-items:center;gap:10px;flex-wrap:wrap;margin:0 0 10px;padding:8px 10px 8px 14px;border:1px solid var(--border-color,#e2e7ee);border-left:4px solid var(--primary-color,#3166b3);border-radius:10px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);font-size:13.5px}" +
            ".sbgg-ban svg,.sbgg-nut svg{width:18px;height:18px;flex:none}.sbgg-ban__chu{flex:1 1 260px;min-width:0}.sbgg-ban__chu b{color:var(--primary-color,#3166b3)}" +
            ".sbgg-nut{display:inline-flex;align-items:center;justify-content:center;gap:8px;min-height:41px;min-width:max-content;padding:0 14px;border:1px solid var(--primary-color,#3166b3);border-radius:8px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-weight:600;cursor:pointer}" +
            ".sbgg-nut:hover{background:var(--bg-color,#f7f9fd)}.sbgg-nut--phu{border-color:var(--border-color,#e2e7ee);color:var(--text-color,#4c5768)}.sbgg-nut--chinh{background:var(--primary-color,#3166b3);color:var(--color-white,#fff)}.sbgg-nut--chinh:hover{filter:brightness(.95);background:var(--primary-color,#3166b3)}" +
            ".sbgg-x{flex:none;width:41px;height:41px;border:0;border-radius:8px;background:none;color:var(--font-color,#6b7686);font-size:16px;cursor:pointer}.sbgg-x:hover{background:var(--bg-color,#f7f9fd)}" +
            ".sbgg-mnu__email{color:var(--text-muted,#6b7280);overflow:hidden;text-overflow:ellipsis;max-width:180px;display:inline-block;vertical-align:bottom}.sbgg-mnu__moi{margin-left:6px;font-size:12px;font-weight:600;color:var(--primary-color)}" +
            ".sbgg-cham{position:relative}.sbgg-cham::after{content:'';position:absolute;top:4px;right:2px;width:9px;height:9px;border-radius:50%;background:var(--color-danger-text,#d93025);box-shadow:0 0 0 2px var(--color-white,#fff);pointer-events:none}" +
            ".sbgg-khoi{display:flex;align-items:center;gap:12px;flex-wrap:wrap;margin:0 0 12px;padding:12px 14px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff)}" +
            ".sbgg-khoi__chu{flex:1 1 240px;min-width:0;font-size:13.5px;color:var(--text-color,#4c5768);line-height:1.5}.sbgg-khoi__chu b{color:var(--text-title-color,#35445c)}.sbgg-khoi__chu small{display:block;color:var(--font-color,#6b7686);font-size:12.5px}" +
            ".sbgg-o{display:grid;grid-template-columns:repeat(auto-fit,minmax(260px,1fr));gap:10px 14px}.sbgg-o label{display:flex;flex-direction:column;gap:4px;margin:0;font-size:13px;color:var(--font-color,#6b7686);font-weight:600}" +
            ".sbgg-o input[type=text],.sbgg-o input[type=password]{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;font-size:13.5px;font-weight:400;color:var(--text-color,#4c5768);background:var(--color-white,#fff)}" +
            ".sbgg-uri{display:flex;gap:8px;align-items:center}.sbgg-uri input{flex:1;min-width:0}.sbgg-kq{font-size:13px;flex-basis:100%;order:-1}.sbgg-kq:empty{display:none}.sbgg-kq.is-ok{color:var(--color-success-text,#1e7b34)}.sbgg-kq.is-loi{color:var(--color-danger-text,#b42318)}" +
            ".sbgg-ds{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;max-height:360px;overflow:auto}.sbgg-ds table{width:100%;border-collapse:collapse;font-size:13px}.sbgg-ds th,.sbgg-ds td{padding:8px 10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);text-align:left;vertical-align:middle}.sbgg-ds th{position:sticky;top:0;background:var(--bg-color,#f7f9fd);color:var(--font-color,#6b7686);font-weight:600}" +
            "@media (max-width:767.98px){.sbgg-ban{padding:8px}.sbgg-ban .sbgg-nut{flex:1}}";
        document.head.appendChild(s);
    }

    /* ---------- trạng thái tài khoản (nhớ 10 phút trong phiên trình duyệt) ---------- */
    var _tt = null;
    function trangThai(moi) {
        var k = "sbGG:" + nguoi();
        if (!moi) { try { var c = JSON.parse(sessionStorage.getItem(k) || "null"); if (c && Date.now() - c.t < 600000) return $.Deferred().resolve(c.d).promise(); } catch (_) { } }
        if (_tt && !moi) return _tt;
        _tt = api("trangthai").then(function (d) { try { sessionStorage.setItem(k, JSON.stringify({ t: Date.now(), d: d })); } catch (_) { } return d; });
        return _tt;
    }
    function xoaNho() { try { sessionStorage.removeItem("sbGG:" + nguoi()); } catch (_) { } _tt = null; }

    function veCham(can) {
        $(".sb-user-link, [onclick='ChangeProfile()']").toggleClass("sbgg-cham", !!can).each(function () {
            if (can) this.setAttribute("data-sbgg-goi", "Chưa liên kết Google"); else this.removeAttribute("data-sbgg-goi");
        });
    }
    function daDong() { try { var t = +localStorage.getItem("sbGGDong:" + nguoi()) || 0; return Date.now() - t < NGAY7; } catch (_) { return false; } }
    function veBanner() {
        if (daDong() || document.getElementById("sbGgBan")) return;
        if (window.top !== window.self || /[?&]sbembed=1/.test(location.search)) return;
        var $noi = $(".content-wrapper > .content, section.content").first(); if (!$noi.length) $noi = $(".content-wrapper").first(); if (!$noi.length) return;
        var $b = $("<div class='sbgg-ban' id='sbGgBan' role='region' aria-label='Gợi ý liên kết Google'>" + G_SVG +
            "<span class='sbgg-ban__chu'><b>Mới:</b> Bạn có thể liên kết tài khoản Gmail để đăng nhập nhanh một chạm vào hệ thống.</span>" +
            "<button type='button' class='sbgg-nut' data-gg-lk>Liên kết ngay</button>" +
            "<button type='button' class='sbgg-x' data-gg-dong title='Đóng (Esc) — 7 ngày không nhắc lại' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>");
        $noi.prepend($b);
        function dong() { try { localStorage.setItem("sbGGDong:" + nguoi(), String(Date.now())); } catch (_) { } $b.remove(); $(document).off("keydown.sbgg"); }
        $b.on("click", "[data-gg-dong]", dong).on("click", "[data-gg-lk]", moLienKet);
        // Esc đóng banner khi không có cửa sổ nào đang mở (không tranh Esc của popup)
        $(document).on("keydown.sbgg", function (e) { if (e.key === "Escape" && !$(".k-window:visible, .modal.show, .sb-xemtep:visible").length) dong(); });
    }

    function docKetQua() {
        var m = document.cookie.match(/(?:^|;\s*)sb_gg_kq=([^;]*)/); if (!m) return;
        document.cookie = "sb_gg_kq=; Max-Age=0; path=/";
        var kq = null; try { kq = JSON.parse(decodeURIComponent(decodeURIComponent(m[1]))); } catch (_) { return; }
        if (kq.LienKet) { xoaNho(); bao(true, "Đã liên kết thành công với tài khoản Google " + (kq.Email || "") + ". Từ lần sau bạn có thể đăng nhập bằng Google."); }
        else if (kq.Loi) bao(false, kq.Loi);
    }

    function chay() {
        if (!document.querySelector(".sb-user-link")) return;   // chưa đăng nhập / trang không có đầu trang
        css(); docKetQua();
        trangThai().then(function (d) {
            var can = d && d.Bat && !d.DaLienKet;
            veCham(can); if (can) veBanner(); veMenu(d);
        });
    }
    // 12/12/2026 (chủ dự án): dòng «Liên kết Google» ngay trong cửa sổ tài khoản (dưới «Hồ sơ của tôi»);
    //   chưa liên kết → bấm mở Google; đã liên kết → hiện Gmail, bấm mở Hồ sơ của tôi để huỷ / đổi. Quản trị chưa bật → không hiện.
    function veMenu(d) {
        $(".sbgg-mnu").remove();
        if (!d || !d.Bat) return;
        var $hs = $(".dropdown-menu [onclick='ChangeProfile()']").first(); if (!$hs.length) return;
        var $a = $("<a class='dropdown-item sb-dropdown-item sbgg-mnu' href='javascript:void(0)'></a>");
        if (d.DaLienKet) $a.attr("title", "Đã liên kết Google — mở Hồ sơ của tôi để huỷ / đổi").html("<i class='fab fa-google mr-2'></i> Google: <span class='sbgg-mnu__email'>" + E(d.Email) + "</span>")
            .on("click", function () { if (window.ChangeProfile) window.ChangeProfile(); });
        else $a.addClass("sbgg-cham").attr("data-sbgg-goi", "Chưa liên kết Google").html("<i class='fab fa-google mr-2'></i> Liên kết Google <b class='sbgg-mnu__moi'>Liên kết ngay</b>")
            .on("click", moLienKet);
        $hs.after($a);
    }

    /* ---------- khối trong «Hồ sơ của tôi» ---------- */
    function khoi(el) {
        var $k = $(el); if (!$k.length) return; css();
        $k.html("");
        trangThai(true).then(function (d) {
            veMenu(d);
            if (!d || !d.Bat) { $k.empty(); return; }
            veCham(!d.DaLienKet);
            if (d.DaLienKet) {
                $k.html("<div class='sbgg-khoi'>" + G_SVG + "<div class='sbgg-khoi__chu'><b>Đã liên kết Google:</b> " + E(d.Email) +
                    "<small>Liên kết lúc " + E(ngay(d.NgayLienKet)) + (d.LanDangNhapCuoi ? " · đăng nhập Google gần nhất " + E(ngay(d.LanDangNhapCuoi)) : "") + "</small></div>" +
                    "<button type='button' class='sbgg-nut sbgg-nut--phu' data-gg-huy>Huỷ liên kết</button></div>");
            } else {
                $k.html("<div class='sbgg-khoi'>" + G_SVG + "<div class='sbgg-khoi__chu'><b>Đăng nhập bằng Google</b><small>Liên kết Gmail của bạn để lần sau đăng nhập một chạm. Chỉ tài khoản Google bạn tự chọn mới đăng nhập được vào tài khoản này.</small></div>" +
                    "<button type='button' class='sbgg-nut sbgg-nut--chinh' data-gg-lk>Liên kết tài khoản Google</button></div>");
            }
        }, function () { $k.empty(); });
        $k.off(".sbgg").on("click.sbgg", "[data-gg-lk]", moLienKet).on("click.sbgg", "[data-gg-huy]", function () {
            if (!confirm("Huỷ liên kết Google? Sau đó bạn đăng nhập bằng tên đăng nhập và mật khẩu.")) return;
            var $n = $(this).prop("disabled", true);
            api("huy").then(function () { xoaNho(); bao(true, "Đã huỷ liên kết Google."); khoi(el); }, function (m) { $n.prop("disabled", false); bao(false, m); });
        });
    }

    /* ---------- thẻ «Đăng nhập Google» trong Cấu hình chung (admin / ceo) ---------- */
    function cauHinh($k, o) {
        $k = $($k); css();
        api("cauhinh-doc").then(function (d) { ve(d); }, function () { $k.remove(); });   // không phải admin / ceo → không hiện thẻ
        function ve(d) {
            var uri = location.origin + "/Account/GoogleCallback";
            $k.html("<section class='chc-the'><h3><i class='fab fa-google'></i>Đăng nhập Google <small>— đăng nhập một chạm bằng Gmail đã liên kết</small></h3>" +
                "<p class='chc-ghi'>Tạo OAuth Client trên Google Cloud Console (loại <b>Web application</b>), khai đúng <b>địa chỉ trả về</b> bên dưới, rồi dán Client ID + Client Secret. " +
                "Người dùng tự liên kết ở <b>Hồ sơ của tôi</b>; hệ thống <b>không</b> tự tạo tài khoản từ Google. Client Secret được mã hoá, không hiện lại." +
                (d.TuMayChu ? " <b>Máy chủ đang đặt sẵn Client ID / Secret (biến môi trường) — giá trị đó được ưu tiên.</b>" : "") + "</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-g='Bat'" + (d.Bat ? " checked" : "") + "> Bật «Đăng nhập với Google»</label>" +
                "<label><input type='checkbox' data-g='ChanPhienKhoa'" + (d.ChanPhienKhoa !== false ? " checked" : "") + "> Chặn phiên khi tài khoản bị khoá / nhân sự nghỉ việc (≤ 30 giây, mọi cách đăng nhập)</label></div>" +
                "<div class='sbgg-o'><label>Địa chỉ trả về (Authorized redirect URI)<span class='sbgg-uri'><input type='text' readonly value='" + E(uri) + "' data-g-uri><button type='button' class='sbgg-nut sbgg-nut--phu' data-g-chep>Chép</button></span></label>" +
                "<label>Client ID<input type='text' data-g='ClientId' value='" + E(d.ClientId || "") + "' placeholder='…apps.googleusercontent.com' autocomplete='off' spellcheck='false'></label>" +
                "<label>Client Secret<input type='password' data-g='ClientSecret' value='' placeholder='" + (d.CoSecret ? "•••••••• đã lưu — để trống để giữ nguyên" : "Dán Client Secret") + "' autocomplete='new-password'></label>" +
                "<label>Chỉ chấp nhận tên miền Google Workspace (tuỳ chọn)<input type='text' data-g='Hd' value='" + E(d.Hd || "") + "' placeholder='vd: congty.vn — để trống: mọi Gmail' spellcheck='false'></label></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (d.SoLienKet || 0) + " tài khoản đã liên kết" + (d.NguoiSua ? " · Sửa lần cuối: " + E(d.NguoiSua) + " · " + E(ngay(d.NgaySua)) : "") + "</span>" +
                "<span class='sbgg-kq' data-g-kq></span>" +
                "<button type='button' class='sbgg-nut sbgg-nut--phu' data-g-ds>Danh sách liên kết</button>" +
                "<button type='button' class='sbgg-nut sbgg-nut--phu' data-g-kt>Kiểm tra</button>" +
                "<button type='button' class='chc-luu' data-g-luu style='margin-left:0'>Lưu</button></div><div data-g-dsk></div></section>");
            if (o && o.sua === false) $k.find("input:not([readonly]),[data-g-luu]").prop("disabled", true);
        }
        function lay() { return { Bat: $k.find("[data-g=Bat]").prop("checked"), ChanPhienKhoa: $k.find("[data-g=ChanPhienKhoa]").prop("checked"), ClientId: $.trim($k.find("[data-g=ClientId]").val()), ClientSecret: $.trim($k.find("[data-g=ClientSecret]").val()), Hd: $.trim($k.find("[data-g=Hd]").val()) }; }
        $k.on("click", "[data-g-chep]", function () {
            var v = $k.find("[data-g-uri]").val();
            (navigator.clipboard ? navigator.clipboard.writeText(v) : $.Deferred().reject()).then(function () { bao(true, "Đã chép địa chỉ trả về."); }, function () { $k.find("[data-g-uri]").select(); document.execCommand("copy"); });
        }).on("click", "[data-g-kt]", function () {
            var $n = $(this).prop("disabled", true), $kq = $k.find("[data-g-kq]").removeClass("is-ok is-loi").text("Đang hỏi Google…");
            api("cauhinh-kiemtra", lay()).then(function (r) { $kq.addClass(r.Dung ? "is-ok" : "is-loi").text(r.ThongBao); }, function (m) { $kq.addClass("is-loi").text(m); }).always(function () { $n.prop("disabled", false); });
        }).on("click", "[data-g-luu]", function () {
            var g = lay();
            if (!g.ChanPhienKhoa && !confirm("Tắt chặn phiên: tài khoản bị khoá / nghỉ việc vẫn dùng được tới khi hết phiên (8 giờ). Tiếp tục?")) return;
            var $n = $(this).prop("disabled", true);
            api("cauhinh-luu", g).then(function () { xoaNho(); bao(true, "Đã lưu cấu hình đăng nhập Google."); api("cauhinh-doc").then(ve); }, function (m) { bao(false, m); }).always(function () { $n.prop("disabled", false); });
        }).on("click", "[data-g-ds]", function () {
            var $d = $k.find("[data-g-dsk]");
            if ($d.children().length) { $d.empty(); return; }
            $d.html("<div class='chc-trong'>Đang tải…</div>");
            dsLienKet($d);
        });
    }
    function dsLienKet($d) {
        api("ds").then(function (ds) {
            ds = ds || [];
            if (!ds.length) { $d.html("<div class='chc-trong'>Chưa có tài khoản nào liên kết Google.</div>"); return; }
            $d.html("<div class='sbgg-ds'><table><thead><tr><th>Tài khoản</th><th>Gmail</th><th>Liên kết lúc</th><th>Đăng nhập Google gần nhất</th><th></th></tr></thead><tbody>" +
                ds.map(function (x) {
                    return "<tr><td><b>" + E(x.HoTen || x.UserName) + "</b><br><small>" + E(x.UserName) + (x.IsActived === false ? " · đã khoá" : "") + "</small></td><td>" + E(x.Email) + "</td><td>" + E(ngay(x.NgayLienKet)) +
                        "</td><td>" + E(ngay(x.LanDangNhapCuoi)) + "</td><td><button type='button' class='sbgg-nut sbgg-nut--phu' data-g-huyad='" + E(x.TaiKhoanId) + "'>Huỷ liên kết</button></td></tr>";
                }).join("") + "</tbody></table></div>");
        }, function (m) { $d.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $d.off(".sbgg").on("click.sbgg", "[data-g-huyad]", function () {
            var ly = prompt("Lý do huỷ liên kết Google của tài khoản này?", "Quản trị huỷ"); if (ly === null) return;
            var $n = $(this).prop("disabled", true);
            api("huy-admin", { TaiKhoanId: this.getAttribute("data-g-huyad"), LyDo: ly }).then(function () { bao(true, "Đã huỷ liên kết."); dsLienKet($d); }, function (m) { $n.prop("disabled", false); bao(false, m); });
        });
    }

    window.SBGoogle = { khoi: khoi, cauHinh: cauHinh, ds: dsLienKet, xoaNho: xoaNho };
    $(chay);
})();
