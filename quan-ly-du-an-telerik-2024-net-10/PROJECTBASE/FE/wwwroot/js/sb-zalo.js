/* sb-zalo.js (06/12/2026) — TÍCH HỢP ZALO OA (DOCUMENTS/HeThong/TichHop_Zalo_06-12.md)
   SBZalo.cauHinh($r)  : mục «Zalo OA» trong tab Cấu hình chung (Hệ thống › Cấu hình) — CEO nhập App ID / Secret / OA Secret / token,
                         người xử lý hộp thư, gửi thông báo qua Zalo, ZNS; xem trạng thái token, nhật ký webhook + nhật ký gửi.
   SBZalo.hopThu()     : cửa sổ «Hộp thư Zalo OA» (CEO + người xử lý): danh sách hội thoại, trả lời văn bản/ảnh/tệp, phụ trách, trạng thái,
                         «… đang trả lời», tự cập nhật qua SignalR (Action = ZALO).
   SBZalo.lienKet($el) : «Liên kết Zalo của tôi» (mọi tài khoản) — lấy mã SB-xxxxxx nhắn cho OA để nhận thông báo SmartBee qua Zalo.
   Nạp qua window.sbZalo(lenh, thamSo) (site.js). API: POST /CauHinhHeThong/ZaloApi/{…}. Màu theo theme-*, popup có nút đóng. */
(function ($) {
    if (!$ || window.SBZalo) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function api(id, d) { return $.ajax({ url: "/CauHinhHeThong/ZaloApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false }).then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); }, function () { return $.Deferred().reject("Không kết nối được máy chủ.").promise(); }); }
    function ok(m) { if (window.showSuccessNotify) showSuccessNotify(m); }
    function loi(m) { if (window.showErrorNotify) showErrorNotify(E(m)); }
    function gio(v) { if (!v) return ""; var d = kendo.parseDate(v) || new Date(v); if (isNaN(d)) return ""; var h = new Date(), cungNgay = d.toDateString() === h.toDateString(); return kendo.toString(d, cungNgay ? "HH:mm" : "HH:mm dd/MM"); }
    function css() {
        if (document.getElementById("sbZaloCss")) return;
        var s = document.createElement("style"); s.id = "sbZaloCss";
        s.textContent =
            ".zl-the{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:12px;padding:14px 16px;display:flex;flex-direction:column;gap:12px;margin:0 0 26px}" +
            ".zl-the h3{font-size:14.5px;font-weight:700;margin:0;display:flex;gap:8px;align-items:center;color:var(--text-title-color,#35445c)}.zl-the h3 i{color:var(--primary-color,#3166b3)}" +
            ".zl-ghi{font-size:13px;color:var(--font-color,#6b7686);margin:0;line-height:1.5}.zl-luoi{display:grid;grid-template-columns:repeat(auto-fill,minmax(240px,1fr));gap:10px 14px}" +
            ".zl-luoi label,.zl-o{display:flex;flex-direction:column;gap:4px;margin:0;font-size:13px;font-weight:600;color:var(--font-color,#6b7686);min-width:0}" +
            ".zl-luoi input[type=text],.zl-luoi input[type=password],.zl-luoi input:not([type]),.zl-o textarea{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;font-weight:400;color:var(--text-color,#4c5768);width:100%}" +
            ".zl-o textarea{height:auto;min-height:70px;padding:8px 10px;font-family:inherit}.zl-dong{display:flex;flex-wrap:wrap;gap:8px 18px;align-items:center}.zl-dong label{margin:0;font-size:13px;display:inline-flex;gap:6px;align-items:center;color:var(--text-color,#4c5768);font-weight:400}" +
            ".zl-nut{display:flex;flex-wrap:wrap;gap:10px;justify-content:flex-end}.zl-nut button,.zl-btn{height:41px;padding:0 16px;border:1px solid var(--primary-color,#3166b3);border-radius:10px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-weight:600;cursor:pointer;min-width:max-content;display:inline-flex;align-items:center;gap:6px}" +
            ".zl-nut .zl-chinh,.zl-chinh{background:var(--primary-color,#3166b3);color:#fff;border-color:var(--primary-color,#3166b3)}.zl-nut button:disabled{opacity:.6;cursor:default}" +
            ".zl-tt{display:flex;flex-wrap:wrap;gap:8px}.zl-chip{font-size:12.5px;border-radius:999px;padding:3px 10px;background:var(--bg-color,#f3f6fb);color:var(--text-color,#4c5768)}.zl-chip.is-tot{color:var(--color-success-text,#1e8e5a)}.zl-chip.is-xau{color:var(--color-danger-text,#d64545)}" +
            ".zl-bang{width:100%;border-collapse:collapse;font-size:12.5px}.zl-bang th,.zl-bang td{padding:6px 8px;border-top:1px solid var(--border-color-grid,#ecf0f5);text-align:left;vertical-align:top}.zl-bang th{background:var(--bg-color,#f7f9fd);font-weight:600}.zl-cuon{max-height:320px;overflow:auto;border:1px solid var(--border-color,#e2e7ee);border-radius:10px}" +
            ".zl-ng{display:grid;grid-template-columns:repeat(auto-fill,minmax(220px,1fr));gap:2px 12px;max-height:240px;overflow:auto;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:8px 10px}.zl-ng label{margin:0;font-size:13px;display:flex;gap:6px;align-items:flex-start;font-weight:400;color:var(--text-color,#4c5768)}.zl-ng small{color:var(--font-color,#9aa3af)}" +
            /* hộp thư */
            ".zl-ht{display:flex;height:100%;min-height:413px;border:1px solid var(--border-color,#e2e7ee);border-radius:12px;overflow:hidden;background:var(--color-white,#fff)}" +
            ".zl-ds{flex:0 0 320px;display:flex;flex-direction:column;border-right:1px solid var(--border-color,#e2e7ee);min-width:0}.zl-ds-dau{padding:10px;display:flex;flex-direction:column;gap:8px;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}" +
            ".zl-ds-dau input{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px}.zl-loc{display:flex;gap:6px;overflow-x:auto;padding-bottom:2px}.zl-loc button{flex:0 0 auto;min-width:max-content;height:32px;padding:0 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:999px;background:var(--color-white,#fff);font-size:12.5px;color:var(--text-color,#4c5768);cursor:pointer}.zl-loc button.is-chon{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);font-weight:600}" +
            ".zl-dsl{flex:1;overflow:auto;min-height:0}.zl-ds,.zl-ct,.zl-tin{min-height:0}.zl-hk{display:flex;gap:10px;padding:10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);cursor:pointer;align-items:flex-start}.zl-hk:hover,.zl-hk.is-chon{background:var(--primary-color-soft,#eef3fb)}" +
            ".zl-av{flex:0 0 40px;width:40px;height:40px;border-radius:50%;background:var(--bg-color,#eef1f6) center/cover no-repeat;display:flex;align-items:center;justify-content:center;color:var(--primary-color,#3166b3);font-weight:700}" +
            ".zl-hk>div{min-width:0;flex:1}.zl-hk b{display:flex;justify-content:space-between;gap:6px;font-size:13.5px;color:var(--text-title-color,#35445c)}.zl-hk b span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.zl-hk b small{font-weight:400;color:var(--font-color,#8a94a3);flex:0 0 auto}" +
            ".zl-hk p{margin:2px 0 0;font-size:12.5px;color:var(--font-color,#6b7686);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.zl-hk em{font-style:normal;font-size:12px;color:var(--primary-color,#3166b3)}.zl-so{background:var(--danger-color,#d64545);color:#fff;border-radius:999px;font-size:11px;padding:0 6px;margin-left:4px}" +
            ".zl-ct{flex:1;display:flex;flex-direction:column;min-width:0}.zl-ct-dau{display:flex;flex-wrap:wrap;gap:8px 12px;align-items:center;padding:10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}.zl-ct-dau h4{margin:0;font-size:15px;flex:1 1 180px;min-width:0;color:var(--text-title-color,#35445c)}.zl-ct-dau h4 small{display:block;font-weight:400;font-size:12.5px;color:var(--font-color,#8a94a3)}" +
            ".zl-ct-dau select{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 30px 0 10px;max-width:220px;background-position:right 12px center}.zl-lui{display:none}" +
            ".zl-tin{flex:1;overflow:auto;padding:12px;display:flex;flex-direction:column;gap:8px;background:var(--bg-color,#f7f9fd)}.zl-m{max-width:75%;align-self:flex-start;background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:12px;padding:8px 10px;font-size:13.5px;white-space:pre-wrap;word-break:break-word}" +
            ".zl-m.is-ra{align-self:flex-end;background:var(--primary-color-soft,#e8f0fd)}.zl-m small{display:block;margin-top:4px;font-size:11.5px;color:var(--font-color,#8a94a3)}.zl-m small.is-xau{color:var(--color-danger-text,#d64545)}.zl-m img{max-width:240px;max-height:240px;border-radius:8px;display:block;cursor:zoom-in}" +
            ".zl-go{border-top:1px solid var(--border-color-grid,#ecf0f5);padding:10px;display:flex;flex-direction:column;gap:8px}.zl-go textarea{width:100%;min-height:60px;max-height:160px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:8px 10px;resize:vertical;font-family:inherit}" +
            ".zl-go-nut{display:flex;gap:10px;align-items:center;flex-wrap:wrap}.zl-go-nut .zl-tep{flex:1;font-size:12.5px;color:var(--font-color,#6b7686);min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.zl-trong{margin:auto;padding:30px;text-align:center;color:var(--font-color,#8a94a3)}" +
            ".zl-canh{font-size:12.5px;color:var(--color-warning-text,#b7791f);padding:6px 10px;background:var(--bg-color,#fff8eb);border-radius:8px}" +
            ".zl-ma{font-size:24px;font-weight:700;letter-spacing:3px;color:var(--primary-color,#3166b3)}" +
            "@media (max-width:767.98px){.zl-ht{flex-direction:column;border-radius:10px}.zl-ds{flex:1 1 auto;border-right:0}.zl-ht.is-mo .zl-ds{display:none}.zl-ht:not(.is-mo) .zl-ct{display:none}.zl-lui{display:inline-flex}.zl-m{max-width:88%}.zl-ct-dau select{max-width:none;flex:1 1 140px}}";
        document.head.appendChild(s);
    }

    /* ======================== CẤU HÌNH (CEO) ======================== */
    function cauHinh($r) {
        css();
        var $k = $("<section class='zl-the'><h3><i class='fas fa-comment-dots'></i>Zalo OA — tin nhắn 2 chiều + thông báo qua Zalo</h3><div class='zl-ghi'>Đang tải…</div></section>").appendTo($r);
        api("cauhinh-doc").then(function (d) { ve($k, d); }, function (m) {
            $k.find(".zl-ghi").html(E(m) + (/CEO/.test(m) ? " <button type='button' class='zl-btn' data-zl-mo-hopthu><i class='fas fa-inbox'></i>Hộp thư Zalo OA</button>" : ""));
        });
        $k.on("click", "[data-zl-mo-hopthu]", function () { hopThu(); });
    }
    function ve($k, d) {
        var c = d.CauHinh || {}, t = d.Token || {}, tk = d.TaiKhoan || [], nxl = {}, tkg = d.ThongKe || {};
        (c.NguoiXuLy || []).forEach(function (x) { nxl[String(x).toLowerCase()] = 1; });
        var goc = location.origin, wh = goc + "/CauHinhHeThong/ZaloWebhook";
        var zns = c.ZnsThamSo && Object.keys(c.ZnsThamSo).length ? JSON.stringify(c.ZnsThamSo, null, 1) : "";
        function chip(dk, chu) { return "<span class='zl-chip " + (dk ? "is-tot" : "is-xau") + "'>" + E(chu) + "</span>"; }
        $k.html("<h3><i class='fas fa-comment-dots'></i>Zalo OA — tin nhắn 2 chiều + thông báo qua Zalo</h3>" +
            "<p class='zl-ghi'>Tin nhắn khách gửi vào Zalo Official Account của công ty đổ về SmartBee (Hộp thư Zalo OA), nhân viên được giao trả lời ngay trên web. Lời nhắc chuông của nhân viên đã liên kết Zalo được gửi kèm qua Zalo OA. " +
            "Khoá bí mật chỉ lưu trên máy chủ, không hiện lại ở đây (để trống = giữ khoá cũ). Cần OA đã xác thực doanh nghiệp + ứng dụng trên developers.zalo.me.</p>" +
            "<div class='zl-tt'>" + chip(c.Bat, c.Bat ? "Đang bật" : "Đang tắt") + chip(t.CoAccessToken, t.CoAccessToken ? "Access token hạn đến " + (gio(t.HetHan) || "?") : "Chưa có access token") +
            chip(t.CoRefreshToken, t.CoRefreshToken ? "Có refresh token" + (t.LamMoiLuc ? " · làm mới " + gio(t.LamMoiLuc) : "") : "Chưa có refresh token") +
            (t.Loi ? "<span class='zl-chip is-xau' title='" + E(t.Loi) + "'>Lỗi token: " + E(String(t.Loi).slice(0, 80)) + "</span>" : "") +
            "<span class='zl-chip'>" + (tkg.HoiThoai || 0) + " hội thoại · " + (tkg.LienKet || 0) + " nhân viên đã liên kết" + (tkg.WebhookCuoi ? " · webhook cuối " + gio(tkg.WebhookCuoi) : "") + "</span>" +
            (tkg.Loi7Ngay ? "<span class='zl-chip is-xau'>" + tkg.Loi7Ngay + " tin gửi lỗi (7 ngày)</span>" : "") + "</div>" +
            "<div class='zl-dong'><label><input type='checkbox' data-z='Bat'" + (c.Bat ? " checked" : "") + "> Bật tích hợp Zalo OA</label><label><input type='checkbox' data-z='KiemChuKy'" + (c.KiemChuKy !== false ? " checked" : "") + "> Kiểm chữ ký webhook (khuyên dùng)</label>" +
            "<label><input type='checkbox' data-z='GuiThongBao'" + (c.GuiThongBao ? " checked" : "") + "> Gửi lời nhắc chuông qua Zalo cho nhân viên đã liên kết</label></div>" +
            "<div class='zl-luoi'>" +
            "<label>OA ID<input data-z='OaId' value='" + E(c.OaId) + "' autocomplete='off'></label><label>App ID<input data-z='AppId' value='" + E(c.AppId) + "' autocomplete='off'></label>" +
            "<label>App Secret Key<input type='password' data-z='SecretKey' placeholder='" + (c.CoSecretKey ? "Đã có — để trống = giữ" : "Nhập Secret Key") + "' autocomplete='new-password'></label>" +
            "<label>OA Secret Key (chữ ký webhook)<input type='password' data-z='OaSecretKey' placeholder='" + (c.CoOaSecretKey ? "Đã có — để trống = giữ" : "Nhập OA Secret Key") + "' autocomplete='new-password'></label>" +
            "<label>Access token (nhập tay khi cấp mới)<input type='password' data-z='AccessToken' placeholder='Để trống = giữ' autocomplete='new-password'></label>" +
            "<label>Refresh token (nhập tay khi cấp mới)<input type='password' data-z='RefreshToken' placeholder='Để trống = giữ' autocomplete='new-password'></label>" +
            "<label>Địa chỉ web SmartBee (link trong tin)<input data-z='DiaChiWeb' value='" + E(c.DiaChiWeb || goc) + "'></label>" +
            "<label>Loại lời nhắc gửi qua Zalo<input data-z='LoaiNhac' value='" + E((c.LoaiNhac || []).join(", ")) + "' placeholder='NHAC, TAICHINH, NHACNGAY, TBNHANH' title='TBNHANH = Thông báo nhanh'></label>" +
            "<label>ZNS template ID (ngoài 48 giờ, có phí)<input data-z='ZnsTemplateId' value='" + E(c.ZnsTemplateId) + "' placeholder='Để trống = không dùng ZNS'></label></div>" +
            "<label class='zl-o'>Tham số mẫu ZNS (JSON: tên tham số → {TieuDe} {HoTen} {Url} {Ngay} {Loai})<textarea data-z='ZnsThamSo' rows='3' placeholder='{\"ten\":\"{HoTen}\",\"noi_dung\":\"{TieuDe}\"}'>" + E(zns) + "</textarea></label>" +
            "<p class='zl-ghi'>Địa chỉ Webhook khai báo trên Zalo for Developers: <b>" + E(wh) + "</b> (HTTPS công khai). Sự kiện cần bật: user_send_text/image/file/sticker/location/link, user_seen_message, follow/unfollow, oa_send_text. Xoá khoá: <label style='display:inline'><input type='checkbox' data-z='XoaSecretKey'> App Secret</label> <label style='display:inline'><input type='checkbox' data-z='XoaOaSecretKey'> OA Secret</label></p>" +
            "<div><b class='zl-ghi' style='font-weight:600'>Người xử lý hộp thư Zalo OA</b> <span class='zl-ghi'>(CEO luôn xử lý được; người được chọn thấy Hộp thư Zalo OA và nhận báo tin mới)</span></div>" +
            "<div class='zl-ng'>" + tk.map(function (x) { return "<label><input type='checkbox' data-nxl='" + E(x.Id) + "'" + (nxl[String(x.Id).toLowerCase()] ? " checked" : "") + "><span>" + E(x.HoTen || x.UserName) + " <small>" + E(x.UserName) + (x.PhongBan ? " · " + E(x.PhongBan) : "") + "</small></span></label>"; }).join("") + "</div>" +
            "<div class='zl-nut'><button type='button' data-c='kiemtra'><i class='fas fa-plug'></i>Kiểm tra kết nối</button><button type='button' data-c='lammoi'><i class='fas fa-sync'></i>Làm mới token</button>" +
            "<button type='button' data-c='nhatky'><i class='fas fa-list'></i>Nhật ký</button><button type='button' data-zl-mo-hopthu><i class='fas fa-inbox'></i>Hộp thư Zalo OA</button><button type='button' class='zl-chinh' data-c='luu'><i class='fas fa-save'></i>Lưu cấu hình Zalo</button></div>" +
            "<div class='zl-nk' hidden></div>");
        $k.off(".zl").on("click.zl", "[data-c]", function () {
            var c2 = this.getAttribute("data-c"), $b = $(this);
            if (c2 === "nhatky") { var $n = $k.find(".zl-nk"); $n.prop("hidden", !$n.prop("hidden")); if (!$n.prop("hidden")) $n.html(nhatKy(d)); return; }
            $b.prop("disabled", true);
            var p = c2 === "luu" ? api("cauhinh-luu", thu($k)) : c2 === "kiemtra" ? api("cauhinh-kiemtra") : api("cauhinh-lammoi");
            p.then(function (x) {
                if (c2 === "kiemtra") ok("Kết nối được OA: " + (x.TenOA || x.OaId || ""));
                else { ok(c2 === "luu" ? "Đã lưu cấu hình Zalo OA." : "Đã làm mới token Zalo."); api("cauhinh-doc").then(function (dd) { d = dd; ve($k, dd); }); }
            }, loi).always(function () { $b.prop("disabled", false); });
        });
    }
    function thu($k) {
        var g = {}; $k.find("[data-z]").each(function () { var k = this.getAttribute("data-z"); g[k] = this.type === "checkbox" ? this.checked : this.value; });
        g.LoaiNhac = String(g.LoaiNhac || "").split(/[,;\s]+/).filter(Boolean);
        try { g.ZnsThamSo = g.ZnsThamSo && g.ZnsThamSo.trim() ? JSON.parse(g.ZnsThamSo) : {}; } catch (e) { loi("Tham số mẫu ZNS không phải JSON hợp lệ — bỏ qua."); g.ZnsThamSo = {}; }
        g.NguoiXuLy = $k.find("[data-nxl]:checked").map(function () { return this.getAttribute("data-nxl"); }).get();
        return g;
    }
    function nhatKy(d) {
        var tt = { CHO: "Đang gửi", DAGUI: "Đã gửi", DAXEM: "Đã xem", LOI: "Lỗi", BOQUA: "Bỏ qua" };
        return "<b class='zl-ghi'>Nhật ký gửi (30 tin gần nhất)</b><div class='zl-cuon'><table class='zl-bang'><tr><th>Lúc</th><th>Nguồn</th><th>Đến</th><th>Nội dung</th><th>Trạng thái</th></tr>" +
            (d.NhatKyGui || []).map(function (x) { return "<tr><td>" + gio(x.NgayTao) + "</td><td>" + E(x.Nguon) + (x.NguoiGui ? "<br><small>" + E(x.NguoiGui) + "</small>" : "") + "</td><td>" + E(x.Nguoi) + "</td><td>" + E(x.NoiDung) + "</td><td>" + E(tt[x.TrangThai] || x.TrangThai) + (x.Loi ? "<br><small style='color:var(--color-danger-text,#d64545)'>" + E(x.Loi) + "</small>" : "") + "</td></tr>"; }).join("") +
            "</table></div><b class='zl-ghi'>Webhook (20 lần gần nhất)</b><div class='zl-cuon'><table class='zl-bang'><tr><th>Lúc</th><th>Sự kiện</th><th>Chữ ký</th><th>Xử lý</th><th>Ghi chú</th></tr>" +
            (d.Webhook || []).map(function (x) { return "<tr><td>" + gio(x.NhanLuc) + "</td><td>" + E(x.SuKien) + "</td><td>" + (x.ChuKyHopLe ? "Hợp lệ" : "—") + "</td><td>" + (x.DaXuLy ? "Xong " + gio(x.XuLyLuc) : "Chờ") + "</td><td>" + E(x.Loi) + "</td></tr>"; }).join("") + "</table></div>";
    }

    /* ======================== HỘP THƯ ZALO OA ======================== */
    var dangMo = null;
    // 06/12/2026 (chủ dự án: «cửa sổ chat Zalo nằm trong phần mềm luôn»): khung chat NEO GÓC PHẢI, không che trang (modal: false),
    // kéo / phóng to / thu nhỏ được; đang mở thì chuyển trang tự mở lại (sessionStorage sbZaloMo). Điện thoại: toàn màn hình.
    var KHOA_MO = "sbZaloMo";
    function nhoMo(v) { try { if (v) sessionStorage.setItem(KHOA_MO, "1"); else sessionStorage.removeItem(KHOA_MO); } catch (e) { } }
    function khungNeo(tieuDe, dung) {
        var nho = window.innerWidth < 768, $w = $("<div>"), $o = $("<div class='sb-khoi'>").appendTo($w.addClass("sb-cuon"));
        if (nho) return window.sbMoKhoi(tieuDe, dung);
        var rong = Math.min(980, window.innerWidth - 26), cao = Math.min(660, window.innerHeight - 90);
        var w = $w.kendoWindow({ title: tieuDe, modal: false, visible: false, draggable: true, resizable: true, minWidth: 640, minHeight: 480, width: rong, height: cao,
            actions: ["Minimize", "Maximize", "Close"], deactivate: function () { this.destroy(); } }).data("kendoWindow");
        w.wrapper.addClass("zl-neo").css({ position: "fixed" });
        w.setOptions({ position: { top: Math.max(10, window.innerHeight - cao - 70), left: Math.max(10, window.innerWidth - rong - 26) } });
        w.open(); dung($o);
        return w;
    }
    function hopThu() {
        css();
        if (dangMo) { try { dangMo.restore && dangMo.restore(); dangMo.toFront(); } catch (e) { } return; }
        var st = { loc: "TATCA", tim: "", ds: [], chon: null, nxl: [], tep: null, goLuc: 0 }, $o, w;
        w = khungNeo("Hộp thư Zalo OA", function ($x) { $o = $x; });
        dangMo = w; nhoMo(true);
        w.bind("close", function (e) { dangMo = null; if (e && e.userTriggered !== false) nhoMo(false); });
        w.bind("resize", function () { setTimeout(vua, 0); }); w.bind("maximize", function () { setTimeout(vua, 50); }); w.bind("restore", function () { setTimeout(vua, 50); });
        $o.html("<div class='zl-ht'><aside class='zl-ds'><div class='zl-ds-dau'><input type='search' placeholder='Tìm tên, số điện thoại, nội dung…' aria-label='Tìm hội thoại'><div class='zl-loc'>" +
            [["TATCA", "Tất cả"], ["CHUADOC", "Chưa đọc"], ["CUATOI", "Của tôi"], ["MOI", "Mới"], ["DANGXL", "Đang xử lý"], ["DONG", "Đã đóng"]].map(function (l, i) { return "<button type='button' data-loc='" + l[0] + "'" + (i ? "" : " class='is-chon'") + ">" + l[1] + "</button>"; }).join("") +
            "</div></div><div class='zl-dsl'><div class='zl-trong'>Đang tải…</div></div></aside><section class='zl-ct'><div class='zl-trong'>Chọn một cuộc trò chuyện</div></section></div>");
        var $ht = $o.find(".zl-ht");
        // lấp đầy cửa sổ (≥413px): chiều cao vùng nội dung trừ phần đệm/khung bao quanh hộp thư
        function vua() { var c = $o.closest(".k-window-content")[0]; if (!c) return; var cs = getComputedStyle(c), du = $o.outerHeight(true) - $ht.outerHeight() + (parseFloat(cs.paddingTop) || 0) + (parseFloat(cs.paddingBottom) || 0); $ht.css("height", Math.max(413, c.clientHeight - du) + "px"); }
        vua(); $(window).on("resize.zlht", vua); w.bind("close", function () { $(window).off(".zlht"); });
        function taiDs() {
            return api("hopthu", { Lenh: "DS", Loc: st.loc, Tim: st.tim }).then(function (d) {
                st.ds = d.HoiThoai || []; st.nxl = d.NguoiXuLy || []; st.ban = d.Ban;
                $o.find(".zl-dsl").html(st.ds.length ? st.ds.map(function (h) {
                    var ten = h.TenHienThi || ("Người dùng Zalo " + String(h.ZaloUserId).slice(-4));
                    return "<div class='zl-hk" + (st.chon === h.Id ? " is-chon" : "") + "' data-h='" + E(h.Id) + "'><span class='zl-av'" + (h.AnhDaiDien ? " style=\"background-image:url('" + E(h.AnhDaiDien) + "')\"" : "") + ">" + (h.AnhDaiDien ? "" : E(ten.charAt(0).toUpperCase())) + "</span><div><b><span>" + E(ten) + (h.SoChuaDoc ? "<i class='zl-so'>" + h.SoChuaDoc + "</i>" : "") + "</span><small>" + gio(h.TinCuoiLuc) + "</small></b><p>" + E(h.TinCuoi || "") + "</p>" +
                        (h.DangTraLoi ? "<em><i class='fas fa-pen'></i> " + E(h.DangTraLoi) + " đang trả lời</em>" : h.NhanVien ? "<em>Nhân viên: " + E(h.NhanVien) + "</em>" : h.NguoiPhuTrach ? "<em>Phụ trách: " + E(h.NguoiPhuTrach) + "</em>" : "") + "</div></div>";
                }).join("") : "<div class='zl-trong'>" + (d.BatTichHop ? "Chưa có cuộc trò chuyện nào." : "Tích hợp Zalo OA đang tắt — CEO bật ở Hệ thống › Cấu hình › Cấu hình chung.") + "</div>");
                if (st.chon) veDau();
            }, function (m) { $o.find(".zl-dsl").html("<div class='zl-trong'>" + E(m) + "</div>"); if (/chưa được CEO giao/.test(m)) nhoMo(false); });
        }
        function hienTai() { return st.ds.filter(function (x) { return x.Id === st.chon; })[0]; }
        function veDau() {
            var h = hienTai(); if (!h) return; var ten = h.TenHienThi || ("Người dùng Zalo " + String(h.ZaloUserId).slice(-4));
            $o.find(".zl-ct-dau").html("<button type='button' class='zl-btn zl-lui' data-c='lui' aria-label='Quay lại danh sách'><i class='fas fa-arrow-left'></i></button><h4>" + E(ten) + "<small>" + E([h.SoDienThoai, h.NhanVien ? "nhân viên " + h.NhanVien : "", h.DangQuanTam ? "" : "đã bỏ quan tâm OA", h.Trong48h ? "trong 48 giờ — gửi được tin tư vấn" : "quá 48 giờ — tin tư vấn có thể bị Zalo chặn"].filter(Boolean).join(" · ")) + "</small></h4>" +
                "<select data-c='phutrach' aria-label='Người phụ trách'><option value=''>— Chưa giao phụ trách —</option>" + st.nxl.map(function (n) { return "<option value='" + E(n.Id) + "'" + (String(n.Id).toLowerCase() === String(h.NguoiPhuTrachId || "").toLowerCase() ? " selected" : "") + ">" + E(n.HoTen || n.UserName) + "</option>"; }).join("") + "</select>" +
                "<select data-c='trangthai' aria-label='Trạng thái'>" + [["0", "Mới"], ["1", "Đang xử lý"], ["2", "Đã đóng"]].map(function (t) { return "<option value='" + t[0] + "'" + (String(h.TrangThai) === t[0] ? " selected" : "") + ">" + t[1] + "</option>"; }).join("") + "</select>" +
                "<button type='button' class='zl-btn' data-c='hoso' title='Cập nhật tên, ảnh từ Zalo' aria-label='Cập nhật hồ sơ'><i class='fas fa-id-card'></i></button>");
            $o.find(".zl-canh").prop("hidden", !!h.Trong48h);
        }
        function moHt(id) {
            st.chon = id; st.tep = null; $ht.addClass("is-mo");
            $o.find(".zl-hk").removeClass("is-chon").filter("[data-h='" + id + "']").addClass("is-chon");
            $o.find(".zl-ct").html("<div class='zl-ct-dau'></div><div class='zl-tin'><div class='zl-trong'>Đang tải…</div></div><div class='zl-go'><div class='zl-canh' hidden>Khách không nhắn trong 48 giờ qua: Zalo chỉ cho gửi tin tư vấn miễn phí trong 48 giờ kể từ tin cuối của khách (tối đa 8 tin). Ngoài thời gian này cần ZNS theo mẫu đã duyệt.</div>" +
                "<textarea placeholder='Nhập tin trả lời… (Ctrl+Enter để gửi)' aria-label='Nội dung trả lời' maxlength='2000'></textarea><div class='zl-go-nut'><label class='zl-btn' style='margin:0'><i class='fas fa-paperclip'></i>Ảnh / tệp<input type='file' class='sr-only' data-c='tep' accept='.jpg,.jpeg,.png,.gif,.pdf,.doc,.docx,.xls,.xlsx,.csv,.txt,.zip,.rar'></label><span class='zl-tep'></span><button type='button' class='zl-btn zl-chinh' data-c='gui'><i class='fas fa-paper-plane'></i>Gửi</button></div></div>");
            veDau(); taiTin(true);
        }
        function taiTin(cuoi) {
            if (!st.chon) return; var id = st.chon;
            return api("hopthu", { Lenh: "TIN", HoiThoaiId: id }).then(function (d) {
                if (st.chon !== id) return; var $t = $o.find(".zl-tin"), sat = $t[0] && $t[0].scrollHeight - $t.scrollTop() - $t.innerHeight() < 60;
                var tt = { CHO: "đang gửi", DAGUI: "đã gửi", DAXEM: "đã xem", LOI: "lỗi", BOQUA: "bỏ qua" }, ng = { TRALOI: "", THONGBAO: "thông báo SmartBee", LIENKET: "liên kết", ZNS: "ZNS", OA: "gửi từ Zalo OA" };
                $t.html((d.Tin || []).map(function (m) {
                    var ra = m.Huong === "OUT", tep = m.TepUrl || m.TepGoc, anh = m.Loai === "image" && tep;
                    return "<div class='zl-m" + (ra ? " is-ra" : "") + "'>" + (anh ? "<img src='" + E(m.TepUrl ? "/Home/Download?filePath=" + encodeURIComponent(m.TepUrl) : m.TepGoc) + "' alt='Ảnh' data-xem='" + E(tep) + "'>" : "") +
                        (m.Loai === "file" && tep ? "<a href='#' data-xem='" + E(tep) + "' data-ten='" + E(m.TepTen || "Tệp") + "'><i class='fas fa-file'></i> " + E(m.TepTen || "Tệp đính kèm") + "</a>\n" : "") +
                        (m.Loai === "sticker" ? "[Nhãn dán]" : E(m.NoiDung || "")) + "<small" + (m.TrangThai === "LOI" ? " class='is-xau'" : "") + ">" + gio(m.NgayTao) +
                        (ra ? " · " + E([m.NguoiGui, ng[m.Nguon] || "", tt[m.TrangThai] || m.TrangThai].filter(Boolean).join(" · ")) : "") + (m.Loi ? " — " + E(m.Loi) : "") + "</small></div>";
                }).join("") || "<div class='zl-trong'>Chưa có tin nhắn.</div>");
                if (cuoi || sat) $t.scrollTop($t[0].scrollHeight);
                var h = hienTai(); if (h && h.SoChuaDoc) { h.SoChuaDoc = 0; $o.find(".zl-hk[data-h='" + id + "'] .zl-so").remove(); }
            }, loi);
        }
        function gui() {
            var $ta = $o.find(".zl-go textarea"), chu = $ta.val().trim(); if (!chu && !st.tep) return;
            var $b = $o.find("[data-c='gui']").prop("disabled", true);
            api("hopthu", { Lenh: "GUI", HoiThoaiId: st.chon, NoiDung: chu, Tep: st.tep }).then(function () { $ta.val(""); st.tep = null; $o.find(".zl-tep").text(""); taiTin(true); taiDs(); }, function (m) { loi(m); taiTin(true); }).always(function () { $b.prop("disabled", false); });
        }
        $o.on("click", ".zl-hk", function () { moHt(this.getAttribute("data-h")); })
            .on("click", "[data-loc]", function () { st.loc = this.getAttribute("data-loc"); $(this).addClass("is-chon").siblings().removeClass("is-chon"); taiDs(); })
            .on("input", ".zl-ds-dau input", function () { st.tim = this.value; clearTimeout(st.cho); st.cho = setTimeout(taiDs, 350); })
            .on("click", "[data-c='gui']", gui)
            .on("click", "[data-c='lui']", function () { $ht.removeClass("is-mo"); })
            .on("click", "[data-c='hoso']", function () { api("hopthu", { Lenh: "HOSO", HoiThoaiId: st.chon }).then(function () { ok("Đã cập nhật hồ sơ từ Zalo."); taiDs(); }, loi); })
            .on("change", "[data-c='phutrach']", function () { api("hopthu", { Lenh: "PHUTRACH", HoiThoaiId: st.chon, NguoiPhuTrachId: this.value }).then(taiDs, loi); })
            .on("change", "[data-c='trangthai']", function () { api("hopthu", { Lenh: "TRANGTHAI", HoiThoaiId: st.chon, TrangThai: this.value }).then(taiDs, loi); })
            .on("keydown", ".zl-go textarea", function (e) { if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) { e.preventDefault(); gui(); } })
            .on("input", ".zl-go textarea", function () { var n = Date.now(); if (n - st.goLuc > 30000 && st.chon) { st.goLuc = n; api("hopthu", { Lenh: "DANGTRALOI", HoiThoaiId: st.chon }); } })
            .on("change", "[data-c='tep']", function () {
                var f = this.files && this.files[0]; this.value = ""; if (!f) return;
                if (f.size > 5e6) return loi("Tệp quá 5 MB (giới hạn của Zalo OA).");
                var rd = new FileReader(); rd.onload = function () { st.tep = { Ten: f.name, Base64: String(rd.result).split(",")[1] || "" }; $o.find(".zl-tep").text(f.name); }; rd.readAsDataURL(f);
            })
            .on("click", "[data-xem]", function (e) { e.preventDefault(); var u = this.getAttribute("data-xem"); if (window.sbXemTepUrl) sbXemTepUrl(u, this.getAttribute("data-ten") || null); else window.open(u, "_blank", "noopener"); });
        // thời gian thực: NotificationHub sẵn có (Action = ZALO) → tải lại danh sách + hội thoại đang mở
        if (window.connection && connection.on) {
            var nghe = function (msg) { try { var o = JSON.parse(msg); if (o && o.Action === "ZALO" && dangMo) { taiDs(); taiTin(false); } } catch (e) { } };
            connection.on("ReceiveMessage", nghe); w.bind("close", function () { if (connection.off) connection.off("ReceiveMessage", nghe); });
        }
        var hen = setInterval(function () { if (!dangMo) return clearInterval(hen); if (!document.hidden) { taiDs(); taiTin(false); } }, 60000);   // dự phòng khi mất SignalR
        taiDs();
    }

    /* ======================== LIÊN KẾT ZALO CỦA TÔI ======================== */
    function lienKet($el) {
        css(); if (!$el || !$el.length) return;
        function ve(d) {
            if (!d.BatTichHop && !d.LaCeo) return $el.empty();
            var oa = d.OaId ? "https://zalo.me/" + encodeURIComponent(d.OaId) : "";
            $el.html("<section class='zl-the'><h3><i class='fas fa-comment-dots'></i>Zalo OA công ty</h3>" +
                (!d.BatTichHop ? "<p class='zl-ghi'>Tích hợp Zalo OA đang tắt. CEO cấu hình ở Hệ thống › Cấu hình › Cấu hình chung › Zalo OA.</p>"
                    : d.DaLienKet ? "<p class='zl-ghi'><b>Đã liên kết Zalo</b>" + (d.LienKetLuc ? " lúc " + gio(d.LienKetLuc) : "") + ". " + (d.GuiThongBao ? "Lời nhắc SmartBee được gửi kèm qua Zalo OA." : "CEO chưa bật gửi lời nhắc qua Zalo.") + "</p><div class='zl-dong'><label><input type='checkbox' data-c='thongbao'" + (d.NhanThongBao ? " checked" : "") + "> Nhận thông báo SmartBee qua Zalo</label></div>"
                    : d.Ma ? "<p class='zl-ghi'>Mở Zalo, nhắn mã sau cho OA công ty" + (oa ? " (<a href='" + E(oa) + "' target='_blank' rel='noopener'>mở OA</a>)" : "") + ". Mã hết hạn lúc " + gio(d.MaHetHan) + ".</p><div class='zl-ma'>SB-" + E(d.Ma) + "</div>"
                        : "<p class='zl-ghi'>Liên kết Zalo cá nhân để nhận lời nhắc SmartBee qua Zalo OA của công ty. Bấm «Lấy mã liên kết», rồi nhắn mã đó cho OA.</p>") +
                "<div class='zl-nut'>" + (d.BatTichHop && !d.DaLienKet ? "<button type='button' data-c='ma'><i class='fas fa-key'></i>" + (d.Ma ? "Lấy mã mới" : "Lấy mã liên kết") + "</button>" : "") +
                (d.BatTichHop && d.Ma && !d.DaLienKet ? "<button type='button' data-c='kiem'><i class='fas fa-sync'></i>Đã nhắn, kiểm tra</button>" : "") +
                (d.DaLienKet ? "<button type='button' data-c='huy'><i class='fas fa-unlink'></i>Huỷ liên kết</button>" : "") +
                (d.CoHopThu ? "<button type='button' class='zl-chinh' data-zl-mo-hopthu><i class='fas fa-inbox'></i>Hộp thư Zalo OA</button>" : "") + "</div></section>");
        }
        function goi(x) { return api("lienket", x || {}).then(ve, function (m) { $el.empty(); if (x) loi(m); }); }
        $el.off(".zllk").on("click.zllk", "[data-c='ma']", function () { goi({ Lenh: "MA" }); })
            .on("click.zllk", "[data-c='kiem']", function () { goi({}); })
            .on("click.zllk", "[data-c='huy']", function () { if (confirm("Huỷ liên kết Zalo? Bạn sẽ không nhận thông báo SmartBee qua Zalo nữa.")) goi({ Lenh: "HUY" }); })
            .on("change.zllk", "[data-c='thongbao']", function () { goi({ Lenh: "THONGBAO", Bat: this.checked }); })
            .on("click.zllk", "[data-zl-mo-hopthu]", function () { hopThu(); });
        goi();
    }

    window.SBZalo = { cauHinh: cauHinh, hopThu: hopThu, lienKet: lienKet, moLai: function () { var co = false; try { co = sessionStorage.getItem(KHOA_MO) === "1"; } catch (e) { } if (co && !dangMo) hopThu(); } };
})(window.jQuery);
