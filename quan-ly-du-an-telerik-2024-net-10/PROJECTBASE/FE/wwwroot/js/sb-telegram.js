/* sb-telegram.js (13/12/2026) — ĐỒNG BỘ THÔNG BÁO CÁ NHÂN SANG TELEGRAM 1-1 (DOCUMENTS/ClaudeMemory/telegram-thongbao-1312.md)
   SBTelegram.cauHinh($r) : thẻ «Telegram — thông báo cá nhân 1-1» trong Hệ thống › Cấu hình › Cấu hình chung (admin / ceo / chức năng
                            «Cấu hình hệ thống · Telegram»; người khác máy chủ từ chối → thẻ tự ẩn). API ID / API Hash / số gửi,
                            đăng nhập từng bước (admin tự nhập mã OTP / mật khẩu 2 lớp), loại thông báo, giới hạn tốc độ, nhật ký gửi, thử lại.
                            Người nhận do QUẢN TRỊ quản lý (chủ dự án 13/12: không để nhân viên tự khai) — bảng mọi tài khoản đang hoạt động,
                            số mặc định = SĐT hồ sơ ThongTinNhanSu; nghỉ việc → tự khoá + xoá lịch sử tin nhắn hai bên. Sửa tên / số / bật tắt nhận tại chỗ (tự lưu), tra lại, «Tự đồng bộ danh bạ» chạy nền.
   API: POST /CauHinhHeThong/TelegramApi/{…}. Màu theo biến theme, nút 41px, không giữ bí mật ở trình duyệt. */
(function ($) {
    if (!$ || window.SBTelegram) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function api(id, d) { return $.ajax({ url: "/CauHinhHeThong/TelegramApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false }).then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); }, function () { return $.Deferred().reject("Không kết nối được máy chủ.").promise(); }); }
    function ok(m) { if (window.showSuccessNotify) showSuccessNotify(m); }
    function loi(m) { if (window.showErrorNotify) showErrorNotify(E(m)); else alert(m); }
    function gio(v) { if (!v) return ""; var d = window.kendo ? (kendo.parseDate(v) || new Date(v)) : new Date(v); if (isNaN(d)) return ""; var p = function (n) { return (n < 10 ? "0" : "") + n; }; return p(d.getHours()) + ":" + p(d.getMinutes()) + " " + p(d.getDate()) + "/" + p(d.getMonth() + 1); }
    var LOAI = [["NHAC", "Lời nhắc / chuông"], ["NHACNGAY", "Nhắc ngày làm việc trước"], ["TAICHINH", "Tài chính"], ["GIAOVIEC", "Việc chuyển đến"], ["TBNHANH", "Thông báo nhanh"], ["HETHONG", "Thông báo hệ cũ (công việc mới, bản tin 8h)"], ["CHAT", "Tin nhắn nội bộ"]];
    var TT = { CHO: "Chờ gửi", DANGGUI: "Đang gửi", DAGUI: "Đã gửi", LOI: "Lỗi", BOQUA: "Bỏ qua" };
    var KN = { Connected: "Đã kết nối", Disconnected: "Chưa đăng nhập", WaitingCode: "Chờ nhập mã", WaitingPassword: "Chờ mật khẩu 2 lớp", Error: "Lỗi" };
    function css() {
        if (document.getElementById("sbTgCss")) return;
        var s = document.createElement("style"); s.id = "sbTgCss";
        s.textContent =
            ".tgm-the{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-khung,10px);padding:14px 16px;display:flex;flex-direction:column;gap:12px;margin:0 0 26px}" +
            ".tgm-the h3{font-size:14.5px;font-weight:700;margin:0;display:flex;gap:8px;align-items:center;color:var(--text-title-color,#35445c)}.tgm-the h3 i{color:var(--primary-color,#3166b3);font-size:var(--sb-icon,25px)}" +
            ".tgm-ghi{font-size:13px;color:var(--font-color,#6b7686);margin:0;line-height:1.5}.tgm-canh{font-size:13px;line-height:1.5;margin:0;padding:8px 12px;border-radius:var(--sb-bo-o,8px);background:var(--bg-color,#f7f9fd);border-left:3px solid var(--warning-color,#e0a100);color:var(--text-color,#4c5768)}" +
            ".tgm-luoi{display:grid;grid-template-columns:repeat(auto-fill,minmax(240px,1fr));gap:10px 14px}" +
            ".tgm-luoi label{display:flex;flex-direction:column;gap:4px;margin:0;font-size:13px;font-weight:600;color:var(--font-color,#6b7686);min-width:0}" +
            ".tgm-luoi input,.tgm-luoi select,.tgm-dn input{height:var(--sb-nut,41px);border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:0 10px;box-sizing:border-box;font-weight:400;color:var(--text-color,#4c5768);width:100%;background:var(--color-white,#fff)}" +
            ".tgm-dong{display:flex;flex-wrap:wrap;gap:8px 18px;align-items:center}.tgm-dong label{margin:0;font-size:13px;display:inline-flex;gap:6px;align-items:center;color:var(--text-color,#4c5768);font-weight:400}" +
            ".tgm-nut{display:flex;flex-wrap:wrap;gap:8px;justify-content:flex-end}.tgm-nut button{height:var(--sb-nut,41px);padding:0 16px;border:1px solid var(--primary-color,#3166b3);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-weight:600;cursor:pointer;min-width:max-content;display:inline-flex;align-items:center;gap:6px}" +
            ".tgm-nut .tgm-chinh{background:var(--primary-color,#3166b3);color:var(--color-white,#fff)}.tgm-nut button:disabled{opacity:.6;cursor:default}" +
            ".tgm-tt{display:flex;flex-wrap:wrap;gap:8px}.tgm-chip{font-size:12.5px;border-radius:999px;padding:3px 10px;background:var(--bg-color,#f3f6fb);color:var(--text-color,#4c5768)}.tgm-chip.is-tot{color:var(--color-success-text,#1e8e5a)}.tgm-chip.is-xau{color:var(--color-danger-text,#d64545)}" +
            ".tgm-dn{display:grid;grid-template-columns:1fr auto auto;gap:8px;align-items:end}.tgm-dn label{display:flex;flex-direction:column;gap:4px;margin:0;font-size:13px;font-weight:600;color:var(--font-color,#6b7686)}" +
            ".tgm-cuon{max-height:320px;overflow:auto;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px)}.tgm-bang{width:100%;min-width:560px;border-collapse:collapse;font-size:12.5px}.tgm-bang th,.tgm-bang td{padding:6px 8px;border-top:1px solid var(--border-color-grid,#ecf0f5);text-align:left;vertical-align:top}.tgm-bang td:first-child,.tgm-bang th:first-child{white-space:nowrap}.tgm-bang th{background:var(--bg-color,#f7f9fd);font-weight:600;position:sticky;top:0}" +
            ".tgm-bang .is-LOI{color:var(--color-danger-text,#d64545)}.tgm-bang .is-DAGUI{color:var(--color-success-text,#1e8e5a)}.tgm-bang button{border:0;background:none;color:var(--primary-color,#3166b3);cursor:pointer;padding:0 4px}" +
            ".tgm-loc{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,220px) auto;gap:8px 12px;align-items:center}.tgm-loc input:not([type=checkbox]),.tgm-loc select,.tgm-nn input:not([type=checkbox]){height:var(--sb-nut,41px);border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:0 10px;box-sizing:border-box;width:100%;background:var(--color-white,#fff);color:var(--text-color,#4c5768)}.tgm-loc label{margin:0;font-size:13px;display:inline-flex;gap:6px;align-items:center;font-weight:400;color:var(--text-color,#4c5768)}" +
            ".tgm-gan{justify-content:flex-start;align-items:center}.tgm-gan input{flex:1 1 170px;min-width:0;height:var(--sb-nut,41px);border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:0 10px;box-sizing:border-box;background:var(--color-white,#fff);color:var(--text-color,#4c5768)}.tgm-gan .tgm-so{flex:0 0 90px}.tgm-gan>span{font-size:13px;color:var(--text-color,#4c5768)}.tgm-db{min-width:0;table-layout:fixed;width:100%}.tgm-db td{vertical-align:middle;overflow-wrap:anywhere}.tgm-db th:first-child{width:38%}" +
            ".tgm-cao{max-height:520px}.tgm-nn{min-width:860px}.tgm-nn td{vertical-align:middle}.tgm-nn input:not([type=checkbox]){min-width:150px}" +
            ".tgm-nl{border:1px dashed var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:10px 12px;display:flex;flex-direction:column;gap:8px}.tgm-nl b{font-size:13px;color:var(--text-title-color,#35445c)}.tgm-nl p{margin:0}.tgm-nlchip button{border:0;background:none;cursor:pointer;color:inherit;padding:0 2px;min-width:24px;min-height:24px}" +
            "@media (max-width:767.98px){.tgm-loc{grid-template-columns:1fr}.tgm-dn{grid-template-columns:1fr 1fr}.tgm-dn label{grid-column:1/-1}.tgm-nut button{flex:1 1 auto}}";
        document.head.appendChild(s);
    }

    // ================= CẤU HÌNH (admin / ceo / chức năng SYS_MENU) =================
    function cauHinh($r) {
        css(); if (!$r || !$r.length) return;
        var st = { d: null, buoc: null };
        function o(k) { return $r.find("[data-tg='" + k + "']"); }
        function ve(d) {
            st.d = d; var c = d.CauHinh || {}, tk = d.ThongKe || {}, chon = String(c.LoaiNhac || "").split(",");
            var kn = c.ConnectionStatus || "Disconnected", dang = d.DangCho || (kn === "WaitingCode" ? "verification_code" : kn === "WaitingPassword" ? "password" : null);
            $r.html("<section class='tgm-the'><h3><i class='fab fa-telegram-plane' aria-hidden='true'></i>Telegram — thông báo cá nhân 1-1</h3>" +
                "<p class='tgm-ghi'>Mỗi thông báo cá nhân SmartBee (chuông, lời nhắc, giao việc, duyệt, thông báo nhanh…) được nhắn riêng qua Telegram tới đúng người. Nhân viên không phải làm gì: hệ thống tự tìm Telegram của từng người theo <b>số điện thoại hồ sơ</b> (hoặc tên Telegram quản trị nhập ở bảng Người nhận); thông báo của ai chỉ nhắn riêng người đó — không tìm được Telegram thì bỏ qua và ghi nhật ký, không gửi nhóm.</p>" +
                "<p class='tgm-canh'><b>Lưu ý:</b> cách này dùng một <b>tài khoản người dùng Telegram</b> (WTelegramClient) để nhắn hàng loạt — Telegram có thể hạn chế hoặc khoá số nếu nhắn nhiều người lạ. Giữ số tin/phút thấp; người nhận nên lưu số gửi vào danh bạ. Phương án an toàn hơn về lâu dài: Telegram Bot API.</p>" +
                "<div class='tgm-tt'><span class='tgm-chip " + (kn === "Connected" ? "is-tot" : "is-xau") + "'>" + E(KN[kn] || kn) + (c.LastConnectedAt ? " · " + gio(c.LastConnectedAt) : "") + "</span>" +
                "<span class='tgm-chip " + (c.CoApiHash ? "is-tot" : "is-xau") + "'>" + (c.CoApiHash ? "Đã có API Hash" : "Chưa có API Hash") + "</span>" +
                "<span class='tgm-chip'>Chờ gửi " + (tk.Cho || 0) + " · đã gửi 24 giờ " + (tk.DaGui24h || 0) + "</span>" +
                "<span class='tgm-chip" + (tk.Loi7Ngay ? " is-xau" : "") + "'>Lỗi 7 ngày " + (tk.Loi7Ngay || 0) + " · bỏ qua " + (tk.BoQua7Ngay || 0) + "</span>" +
                "<span class='tgm-chip'>" + (tk.DaDongBo || 0) + " người đã tìm thấy trên Telegram</span>" +
                (c.TamDungDen && new Date(c.TamDungDen) > new Date() ? "<span class='tgm-chip is-xau'>Tạm dừng đến " + gio(c.TamDungDen) + "</span>" : "") +
                (c.LoiCuoi ? "<span class='tgm-chip is-xau'>" + E(c.LoiCuoi) + "</span>" : "") + "</div>" +
                "<form class='tgm-luoi' autocomplete='off' data-tg='form'>" +
                "<label>API ID<input data-tg='ApiId' inputmode='numeric' value='" + E(c.ApiId) + "'></label>" +
                "<label>API Hash<input data-tg='ApiHash' type='password' autocomplete='new-password' placeholder='" + (c.CoApiHash ? "Đã lưu — để trống là giữ nguyên" : "32 ký tự từ my.telegram.org") + "'></label>" +
                "<label>Số điện thoại tài khoản gửi<input data-tg='PhoneNumber' inputmode='tel' value='" + E(c.PhoneNumber) + "'></label>" +
                "<label>Địa chỉ phần mềm (link trong tin)<input data-tg='AppUrl' value='" + E(c.AppUrl) + "'></label>" +
                "<label>Tên ứng dụng (App title)<input data-tg='AppTitle' maxlength='100' value='" + E(c.AppTitle) + "'></label>" +
                "<label>Tên ngắn (Short name)<input data-tg='ShortName' maxlength='50' value='" + E(c.ShortName) + "'></label>" +
                "<label>Số tin tối đa mỗi phút<input data-tg='SoTinPhut' type='number' min='1' max='60' value='" + E(c.SoTinPhut || 20) + "'></label>" +
                "<label>Tự xoá tin 1-1 sau (ngày)<input data-tg='TuXoaSauNgay' type='number' min='0' max='365' value='" + E(c.TuXoaSauNgay == null ? 5 : c.TuXoaSauNgay) + "' title='Tin đã gửi quá số ngày này tự xoá ở cả hai bên; 0 = không tự xoá'></label>" +
                "<label>Số thông báo mỗi tin<input data-tg='SoMucMoiTin' type='number' min='1' max='20' value='" + E(c.SoMucMoiTin || 5) + "' title='Mỗi tin gộp tối đa số thông báo này; còn nữa thì cuối tin có «Còn tiếp…»'></label>" +
                "<label>Chưa đọc thì nhắn tiếp sau (phút)<input data-tg='ChoDocPhut' type='number' min='0' max='120' value='" + E(c.ChoDocPhut == null ? 5 : c.ChoDocPhut) + "' title='Người nhận đọc tin là tin tiếp theo đến ngay; chưa đọc thì chờ số phút này'></label></form>" +
                "<div class='tgm-dong'><label><input type='checkbox' data-tg='IsEnabled'" + (c.IsEnabled ? " checked" : "") + "> Bật gửi thông báo qua Telegram</label>" +
                (c.CoApiHash ? "<label><input type='checkbox' data-tg='XoaApiHash'> Xoá API Hash + phiên đăng nhập</label>" : "") + "</div>" +
                "<div class='tgm-dong'><b style='font-size:13px'>Loại thông báo gửi:</b>" + LOAI.map(function (l) { return "<label><input type='checkbox' data-tg-loai='" + l[0] + "'" + (chon.indexOf(l[0]) >= 0 ? " checked" : "") + "> " + E(l[1]) + "</label>"; }).join("") + "</div>" +
                "<div class='tgm-nut'><button type='button' class='tgm-chinh' data-tg-c='luu'><i class='far fa-save' aria-hidden='true'></i>Lưu cấu hình</button></div>" +
                // bản 8: gửi bù mọi thông báo / tin nhắn đang có (chưa đọc) — mỗi người gộp vài tin, không gửi lại cái đã gửi
                "<div class='tgm-nut tgm-gan'><span>Gửi bù thông báo, tin nhắn chưa đọc trong</span><input class='tgm-so' data-tg='GuiBuNgay' type='number' min='1' max='365' aria-label='Số ngày gửi bù' value='" + E(c.GuiBuNgay || 30) + "'><span>ngày</span>" +
                "<button type='button' data-tg-c='guibu'><i class='far fa-paper-plane' aria-hidden='true'></i>Gửi bù ngay</button></div>" +
                "<p class='tgm-ghi'>" + (c.GuiBuYeuCau ? "Đang chờ gửi bù (yêu cầu " + gio(c.GuiBuYeuCau) + ")." : c.GuiBuLuc ? "Lần gửi bù gần nhất " + gio(c.GuiBuLuc) + ": " + E(c.GuiBuKetQua || "") + "." : "Chưa gửi bù lần nào.") +
                " Mỗi người nhận vài tin gộp, mỗi mục có link «Xem chi tiết trên SmartBee»; cái đã gửi không gửi lại.</p>" +
                "<h3><i class='far fa-sign-in-alt' aria-hidden='true'></i>Đăng nhập tài khoản gửi</h3>" +
                (dang ? "<div class='tgm-dn'><label>" + (dang === "password" ? "Mật khẩu xác minh 2 bước" : "Mã đăng nhập Telegram vừa gửi về ứng dụng Telegram") + "<input data-tg='ma' type='" + (dang === "password" ? "password" : "text") + "' autocomplete='one-time-code' inputmode='" + (dang === "password" ? "text" : "numeric") + "'></label>" +
                    "<div class='tgm-nut'><button type='button' class='tgm-chinh' data-tg-c='xacnhan' data-buoc='" + (dang === "password" ? "MATKHAU" : "MA") + "'>Xác nhận</button></div><div class='tgm-nut'><button type='button' data-tg-c='huy'>Huỷ</button></div></div>"
                    : "<p class='tgm-ghi'>" + (c.CoPhien ? "Đã có phiên đăng nhập (lưu mã hoá trong CSDL)." : "Chưa đăng nhập. Lưu API ID / API Hash / số điện thoại rồi bấm «Gửi mã đăng nhập»; mã về ứng dụng Telegram của số đó, bạn tự nhập vào đây.") + "</p>") +
                "<div class='tgm-nut'>" + (!dang ? "<button type='button' data-tg-c='batdau'><i class='far fa-key' aria-hidden='true'></i>" + (c.CoPhien ? "Đăng nhập lại" : "Gửi mã đăng nhập") + "</button>" : "") +
                (c.CoPhien ? "<button type='button' data-tg-c='dangxuat'><i class='far fa-sign-out-alt' aria-hidden='true'></i>Đăng xuất</button>" : "") +
                "<button type='button' data-tg-c='thu'><i class='far fa-paper-plane' aria-hidden='true'></i>Gửi thử cho tôi</button>" +
                (tk.Loi7Ngay ? "<button type='button' data-tg-c='thulai'><i class='far fa-redo' aria-hidden='true'></i>Thử lại tin lỗi</button>" : "") +
                "<button type='button' data-tg-c='tai'><i class='far fa-sync' aria-hidden='true'></i>Tải lại</button></div>" +
                "<h3><i class='fab fa-telegram' aria-hidden='true'></i>Danh bạ Telegram công ty</h3><div data-tg='db'><p class='tgm-ghi'>Đang tải…</p></div>" +
                "<h3><i class='far fa-address-book' aria-hidden='true'></i>Người nhận</h3><div data-tg='nn'><p class='tgm-ghi'>Đang tải…</p></div>" +
                "<h3><i class='far fa-list-alt' aria-hidden='true'></i>Nhật ký gửi gần đây</h3>" +
                "<div class='tgm-cuon'><table class='tgm-bang'><thead><tr><th>Lúc</th><th>Người nhận</th><th>Thông báo</th><th>Trạng thái</th><th>Ghi chú</th></tr></thead><tbody>" +
                ((d.NhatKy || []).length ? d.NhatKy.map(function (x) {
                    return "<tr><td>" + gio(x.GuiLuc || x.NgayTao) + "</td><td>" + E(x.HoTen || x.UserName || "") + "</td><td>" + E(x.Title) + "<br><small>" + E(x.Nguon + (x.LoaiNhac && x.LoaiNhac !== x.Nguon ? " · " + x.LoaiNhac : "")) + "</small></td>" +
                        "<td class='is-" + E(x.TrangThai) + "'>" + E(TT[x.TrangThai] || x.TrangThai) + (x.XoaLuc ? " · đã xoá" + (x.XoaLoi ? " (lỗi)" : "") : x.XoaYeuCauLuc ? " · đang xoá…" : "") + (x.SoLanThu > 1 ? " · lần " + x.SoLanThu : "") + "</td>" +
                        "<td>" + E(x.Loi || "") + (x.TrangThai === "LOI" ? " <button type='button' data-tg-c='thulai1' data-id='" + x.Id + "' title='Thử lại' aria-label='Thử lại'><i class='far fa-redo'></i></button>" : "") +
                        (x.TrangThai === "DAGUI" && x.TelegramMsgId && !x.XoaLuc && !x.XoaYeuCauLuc ? " <button type='button' data-tg-c='xoatin' data-id='" + x.Id + "' title='Xoá tin này ở cả hai bên' aria-label='Xoá tin'><i class='far fa-trash-alt'></i></button>" : "") +
                        (x.XoaLoi ? "<br><small>" + E(x.XoaLoi) + "</small>" : "") + "</td></tr>";
                }).join("") : "<tr><td colspan='5' style='text-align:center'>Không có dữ liệu</td></tr>") + "</tbody></table></div></section>");
        }
        function tai() { return api("cauhinh-doc").then(function (d) { ve(d); nguoiNhan(o("nn"), st); danhBa(o("db"), st); }, function () { $r.remove(); }); }
        function nut(b, p) { var $b = $(b).prop("disabled", true); return p.always(function () { $b.prop("disabled", false); }); }
        $r.off(".tg").on("click.tg", "[data-tg-c]", function () {
            var k = this.getAttribute("data-tg-c"), b = this;
            if (k === "tai") return nut(b, tai());
            if (k === "luu") {
                var loai = $r.find("[data-tg-loai]:checked").map(function () { return this.getAttribute("data-tg-loai"); }).get().join(",");
                if (!loai) return loi("Chọn ít nhất một loại thông báo.");
                if (o("XoaApiHash").prop("checked") && !confirm("Xoá API Hash và phiên đăng nhập Telegram? Sẽ phải đăng nhập lại.")) return;
                return nut(b, api("cauhinh-luu", { IsEnabled: o("IsEnabled").prop("checked"), ApiId: o("ApiId").val(), ApiHash: o("ApiHash").val(), PhoneNumber: o("PhoneNumber").val(), AppUrl: o("AppUrl").val(),
                    AppTitle: o("AppTitle").val(), ShortName: o("ShortName").val(), SoTinPhut: o("SoTinPhut").val(), TuXoaSauNgay: o("TuXoaSauNgay").val(), SoMucMoiTin: o("SoMucMoiTin").val(), ChoDocPhut: o("ChoDocPhut").val(), LoaiNhac: loai, XoaApiHash: o("XoaApiHash").prop("checked") })
                    .then(function (d) { ve(d); ok("Đã lưu cấu hình Telegram."); }, loi));
            }
            if (k === "guibu") { if (!confirm("Gửi bù qua Telegram mọi thông báo nhắc nhở và tin nhắn chưa đọc trong " + (o("GuiBuNgay").val() || 30) + " ngày cho từng người?")) return; return nut(b, api("guibu", { Ngay: o("GuiBuNgay").val() }).then(function () { ok("Đã yêu cầu gửi bù — bắt đầu trong khoảng 1 phút."); return tai(); }, loi)); }
            if (k === "batdau") return nut(b, api("dangnhap", { Buoc: "BATDAU" }).then(function (r) { if (r && r.CanNhap) ok("Telegram đã gửi mã — nhập " + (r.MoTa || "mã") + "."); else ok("Đã đăng nhập Telegram."); return tai(); }, loi));
            if (k === "xacnhan") {
                var v = o("ma").val(); if (!v) return loi("Nhập " + (this.getAttribute("data-buoc") === "MATKHAU" ? "mật khẩu" : "mã") + ".");
                return nut(b, api("dangnhap", { Buoc: this.getAttribute("data-buoc"), GiaTri: v }).then(function (r) { o("ma").val(""); if (r && r.DaKetNoi) ok("Đã đăng nhập Telegram" + (r.TaiKhoan ? " (" + r.TaiKhoan + ")" : "") + ". Bắt đầu gửi thông báo phát sinh từ bây giờ."); return tai(); }, function (m) { o("ma").val("").focus(); loi(m); }));
            }
            if (k === "huy") return nut(b, api("dangnhap", { Buoc: "HUY" }).then(tai, loi));
            if (k === "dangxuat") { if (!confirm("Đăng xuất tài khoản Telegram gửi tin? Thông báo sẽ ngừng gửi qua Telegram.")) return; return nut(b, api("dangxuat").then(function (d) { ve(d); ok("Đã đăng xuất."); }, loi)); }
            if (k === "thu") return nut(b, api("lienket", { Lenh: "THU" }).then(function () { ok("Đã đưa tin thử vào hàng đợi — tin đến trong khoảng 1 phút (tài khoản của bạn cần có trong bảng Người nhận)."); setTimeout(tai, 3000); }, loi));
            if (k === "xoatin") { if (!confirm("Xoá tin Telegram này ở CẢ HAI BÊN (tài khoản gửi và người nhận)? Không phục hồi được.")) return; return nut(b, api("xoa", { Lenh: "TIN", Ids: [this.getAttribute("data-id")] }).then(function () { ok("Đã yêu cầu xoá — tin biến mất ở cả hai bên trong khoảng 1 phút."); return tai(); }, loi)); }
            if (k === "thulai" || k === "thulai1") return nut(b, api("thulai", { Id: k === "thulai1" ? this.getAttribute("data-id") : 0 }).then(function (r) { ok("Đã đưa lại " + ((r && r.SoDong) || 0) + " tin vào hàng đợi."); return tai(); }, loi));
        });
        tai();
    }

    // ================= NGƯỜI NHẬN (quản trị quản lý) =================
    function nguoiNhan($n, st) {
        if (!$n || !$n.length) return;
        var nn = st.nn || (st.nn = { tim: "", loc: "", ds: [], tu: true });
        function trang(x) {
            if (x.DaKhoa) return "<span class='tgm-chip is-xau' title='" + E(x.XoaLichSuLoi || "") + "'>Đã nghỉ — khoá" + (x.KhoaLuc ? " " + gio(x.KhoaLuc) : "") + (x.XoaLichSuLuc ? " · đã xoá lịch sử" : x.XoaLichSuLoi ? " · xoá lịch sử chưa xong" : " · chờ xoá lịch sử") + "</span>";
            if (!x.NhanThongBao) return "<span class='tgm-chip is-xau'>Ngoại lệ — không nhắn</span>";
            if (x.DuocGui && x.NhanThongBao && !coTT(x)) return "<span class='tgm-chip is-xau' title='Đã chọn gửi nhưng hồ sơ chưa có số điện thoại và chưa có tên Telegram — nhập tên Telegram / số ở dòng này hoặc trong hồ sơ nhân sự'>Thiếu SĐT / tên</span>";
            if (x.CoHoSo === false && !x.DaDongBo) return "<span class='tgm-chip is-xau' title='Tài khoản không gắn hồ sơ Thông tin nhân sự — không đồng bộ danh bạ Telegram. Gắn hồ sơ nhân sự cho tài khoản để nhắn được.'>Không có hồ sơ NS</span>";
            if (!x.DuocGui) return "<span class='tgm-chip' title='Mặc định không gửi — tick cột «Gửi» (hoặc Phân quyền / hồ sơ nhân sự) để nhắn người này'>Chưa chọn gửi</span>";
            if (x.DaDongBo) return "<span class='tgm-chip is-tot'>Đã tìm thấy" + (x.GuiCuoi ? " · gửi " + gio(x.GuiCuoi) : "") + "</span>";
            if (x.LoiDongBo) return "<span class='tgm-chip is-xau' title='" + E(x.LoiDongBo) + "'>Chưa tìm thấy</span>";
            return "<span class='tgm-chip'>" + (coTT(x) ? "Chờ tra" : "Thiếu số / tên") + "</span>";
        }
        // 14/12: gửi được = đang làm + admin đã chọn + không ngoại lệ + có SĐT / tên Telegram (hoặc đã liên kết)
        function coTT(x) { return !!(x.DaDongBo || x.TelegramUsername || x.TenHoSo || x.TelegramPhone || x.SdtHoSo); }
        function guiDuoc(x) { return !x.DaKhoa && (x.CoHoSo !== false || x.DaDongBo) && x.DuocGui && x.NhanThongBao && coTT(x) && !(x.LoiDongBo && !x.DaDongBo); }
        function hop(x) {
            var t = nn.loc;
            if (t === "guiduoc" && !guiDuoc(x)) return false;
            if (t === "chuaduoc" && (guiDuoc(x) || x.DaKhoa)) return false;
            if (t === "thieutt" && (x.DaKhoa || !x.DuocGui || coTT(x))) return false;
            if (t === "khonghoso" && (x.DaKhoa || x.CoHoSo !== false)) return false;
            if (t === "chua" && (x.DaKhoa || x.DaDongBo || !x.NhanThongBao || !x.DuocGui)) return false;
            if (t === "gui" && (!x.DuocGui || x.DaKhoa)) return false;
            if (t === "khonggui" && (x.DuocGui || x.DaKhoa)) return false;
            if (t === "co" && !x.DaDongBo) return false;
            if (t === "tat" && x.NhanThongBao) return false;
            if (t === "khoa" && !x.DaKhoa) return false;
            if (!nn.tim) return true;
            var bo = window.sbBoDau || function (v) { return String(v || "").toLowerCase(); };
            return bo([x.HoTen, x.UserName, x.PhongBan, x.SdtHoSo, x.TelegramUsername, x.TelegramPhone].join(" ")).indexOf(bo(nn.tim)) >= 0;
        }
        function ve() {
            var ds = nn.ds.filter(hop), tong = nn.ds.length, co = nn.ds.filter(function (x) { return x.DaDongBo; }).length;
            var nl = nn.ds.filter(function (x) { return !x.NhanThongBao && !x.DaKhoa; });
            var sg = nn.ds.filter(function (x) { return x.DuocGui && !x.DaKhoa; }).length;
            $n.html("<p class='tgm-ghi'><i class='far fa-info-circle' aria-hidden='true'></i> <b>Mặc định không gửi ai.</b> Đang chọn gửi <b>" + sg + "</b> người. Cho phép gửi, sửa số điện thoại và nick Telegram ở <a href='/ThongTinNhanSu/Index#telegram' target='_blank' rel='noopener'>Thông tin nhân sự › Telegram</a> (kèm thống kê ai được gửi).</p>" +
                "<div class='tgm-nl'><b><i class='far fa-user-slash' aria-hidden='true'></i> Ngoại lệ · Không nhắn (" + nl.length + ")</b>" +
                "<p class='tgm-ghi'>Người trong danh sách này không bao giờ nhận tin Telegram, kể cả khi có số điện thoại. Bỏ ✕ là nhắn lại bình thường.</p>" +
                "<div class='tgm-tt'>" + (nl.length ? nl.map(function (x) {
                    return "<span class='tgm-chip tgm-nlchip' title='" + E((x.NgoaiLeNguoi ? "Đặt bởi " + x.NgoaiLeNguoi : "") + (x.NgoaiLeLuc ? " lúc " + gio(x.NgoaiLeLuc) : "")) + "'>" + E(x.HoTen || x.UserName) + (x.NgoaiLeLyDo ? " · " + E(x.NgoaiLeLyDo) : "") +
                        " <button type='button' data-nn-c='bonl' data-id='" + E(x.Id) + "' title='Bỏ ngoại lệ' aria-label='Bỏ ngoại lệ'>✕</button></span>";
                }).join("") : "<span class='tgm-ghi'>Chưa có ai.</span>") + "</div>" +
                "<div class='tgm-loc'><input data-nn='themnl' list='tgmNlDs' placeholder='Chọn người (gõ tên / tài khoản)…'><datalist id='tgmNlDs'>" +
                nn.ds.filter(function (x) { return x.NhanThongBao && !x.DaKhoa; }).map(function (x) { return "<option value='" + E((x.HoTen || x.UserName) + " (" + x.UserName + ")") + "'>"; }).join("") + "</datalist>" +
                "<input data-nn='lydo' maxlength='300' placeholder='Lý do (không bắt buộc)'><div class='tgm-nut'><button type='button' class='tgm-chinh' data-nn-c='themnl'><i class='far fa-plus' aria-hidden='true'></i>Thêm ngoại lệ</button></div></div>" +
                (function () {
                    var rg = nn.ds.filter(function (x) { return x.TuXoaSauNgay != null; });
                    return "<b><i class='far fa-calendar-times' aria-hidden='true'></i> Ngoại lệ · Số ngày tự xoá tin riêng (" + rg.length + ")</b>" +
                        "<p class='tgm-ghi'>Mặc định tin 1-1 tự xoá hai bên sau " + E(nn.md) + " ngày (đổi ở Cấu hình). Người dưới đây theo số ngày riêng; 0 = không tự xoá. Bỏ ✕ là về mặc định.</p>" +
                        "<div class='tgm-tt'>" + (rg.length ? rg.map(function (x) {
                            return "<span class='tgm-chip tgm-nlchip'>" + E(x.HoTen || x.UserName) + " · " + (x.TuXoaSauNgay ? E(x.TuXoaSauNgay) + " ngày" : "không tự xoá") +
                                " <button type='button' data-nn-c='bongay' data-id='" + E(x.Id) + "' title='Về mặc định' aria-label='Về mặc định'>✕</button></span>";
                        }).join("") : "<span class='tgm-ghi'>Chưa có ai.</span>") + "</div>" +
                        "<div class='tgm-loc'><input data-nn='themngay' list='tgmNgDs' placeholder='Chọn người (gõ tên / tài khoản)…'><datalist id='tgmNgDs'>" +
                        nn.ds.filter(function (x) { return !x.DaKhoa; }).map(function (x) { return "<option value='" + E((x.HoTen || x.UserName) + " (" + x.UserName + ")") + "'>"; }).join("") + "</datalist>" +
                        "<input data-nn='songay' type='number' min='0' max='365' placeholder='Số ngày (0 = không xoá)'><div class='tgm-nut'><button type='button' class='tgm-chinh' data-nn-c='themngay'><i class='far fa-plus' aria-hidden='true'></i>Đặt số ngày</button></div></div>";
                })() + "</div>" +
                "<div class='tgm-loc'><input data-nn='tim' placeholder='Tìm người, phòng ban, số…' value='" + E(nn.tim) + "'>" +
                "<select data-nn='loc' aria-label='Lọc người nhận'><option value=''>Tất cả (" + tong + ")</option>" +
                "<option value='guiduoc'>✔ Gửi được — đã chọn, đủ SĐT / tên (" + nn.ds.filter(guiDuoc).length + ")</option>" +
                "<option value='chuaduoc'>✖ Chưa gửi được (" + nn.ds.filter(function (x) { return !x.DaKhoa && !guiDuoc(x); }).length + ")</option>" +
                "<option value='thieutt'>Đã chọn nhưng thiếu SĐT / tên (" + nn.ds.filter(function (x) { return !x.DaKhoa && x.DuocGui && !coTT(x); }).length + ")</option><option value='khonghoso'>Không có hồ sơ nhân sự — không đồng bộ (" + nn.ds.filter(function (x) { return !x.DaKhoa && x.CoHoSo === false; }).length + ")</option><option value='gui'>Được chọn gửi (" + sg + ")</option><option value='khonggui'>Chưa chọn gửi (" + nn.ds.filter(function (x) { return !x.DuocGui && !x.DaKhoa; }).length + ")</option><option value='chua'>Chưa tìm thấy (" + nn.ds.filter(function (x) { return x.DuocGui && x.NhanThongBao && !x.DaKhoa && !x.DaDongBo; }).length + ")</option><option value='co'>Đã tìm thấy (" + co + ")</option><option value='tat'>Ngoại lệ — không nhắn (" + nl.length + ")</option><option value='khoa'>Đã nghỉ — khoá (" + nn.ds.filter(function (x) { return x.DaKhoa; }).length + ")</option></select>" +
                "<label><input type='checkbox' data-nn='tu'" + (nn.tu ? " checked" : "") + "> Tự đồng bộ danh bạ (1 người / 2 phút)</label></div>" +
                "<div class='tgm-nut'>" +
                "<button type='button' data-nn-c='bat'><i class='far fa-bell' aria-hidden='true'></i>Bỏ ngoại lệ (đã chọn)</button><button type='button' data-nn-c='tat'><i class='far fa-user-slash' aria-hidden='true'></i>Đặt ngoại lệ (đã chọn)</button>" +
                "<button type='button' data-nn-c='xoals'><i class='far fa-trash-alt' aria-hidden='true'></i>Xoá lịch sử tin nhắn (đã chọn)</button><button type='button' data-nn-c='tralai'><i class='far fa-search' aria-hidden='true'></i>Tra lại người chưa tìm thấy</button></div>" +
                "<div class='tgm-cuon tgm-cao'><table class='tgm-bang tgm-nn'><thead><tr><th><input type='checkbox' data-nn='tatca' aria-label='Chọn tất cả'></th><th>Người</th><th>Trạng thái</th><th title='Admin chọn gửi thông báo qua Telegram cho người này (mặc định không gửi)'>Gửi</th><th>SĐT hồ sơ</th><th>Tên Telegram</th><th>Số Telegram (khác hồ sơ)</th><th></th></tr></thead><tbody>" +
                (ds.length ? ds.map(function (x) {
                    return "<tr data-id='" + E(x.Id) + "'><td><input type='checkbox' data-nn='chon' aria-label='Chọn'></td><td><b>" + E(x.HoTen || x.UserName) + "</b><br><small>" + E(x.UserName + (x.PhongBan ? " · " + x.PhongBan : "")) + "</small></td>" +
                        "<td>" + trang(x) + "</td><td title='Chọn ở Thông tin nhân sự › Telegram'>" + (x.DuocGui ? "<i class='fas fa-check' aria-label='Được phép'></i>" : "—") + "</td>" +
                        "<td>" + E(x.SdtHoSo || "—") + "</td>" +
                        "<td><input data-nn='Username' maxlength='40' placeholder='" + E(x.TenHoSo ? "Hồ sơ: @" + x.TenHoSo : "không cần @") + "' value='" + E(x.TelegramUsername || "") + "'></td>" +
                        "<td><input data-nn='Phone' inputmode='tel' maxlength='20' placeholder='" + E(x.SdtHoSo ? "Dùng số hồ sơ" : "+84…") + "' value='" + E(x.TelegramPhone || "") + "'></td>" +
                        "<td>" + (!x.DaKhoa && !x.DaDongBo && x.NhanThongBao && x.DuocGui ? "<button type='button' data-nn-c='tra1' title='Tra lại người này' aria-label='Tra lại'><i class='far fa-redo'></i></button>" : "") +
                        (x.XoaLichSuYeuCau ? "<small>đang xoá…</small>" : x.SoTinConLai ? "<button type='button' data-nn-c='xoa1' title='Xoá toàn bộ lịch sử tin nhắn với người này (" + x.SoTinConLai + " tin) ở cả hai bên' aria-label='Xoá lịch sử'><i class='far fa-trash-alt'></i></button>" : "") + "</td></tr>";
                }).join("") : "<tr><td colspan='8' style='text-align:center'>Không có dữ liệu</td></tr>") + "</tbody></table></div>");
            $n.find("[data-nn='loc']").val(nn.loc);
        }
        function nap(x, b) {
            var $b = b ? $(b).prop("disabled", true) : null;
            return api("nguoinhan", x || {}).then(function (d) { nn.ds = d.Ds || []; nn.tu = !!d.TuDongBo; nn.md = d.TuXoaMacDinh == null ? 5 : d.TuXoaMacDinh; ve(); }, function (m) { if (x) loi(m); else $n.html("<p class='tgm-ghi'>" + E(m) + "</p>"); })
                .always(function () { if ($b) $b.prop("disabled", false); });
        }
        function chon() { return $n.find("[data-nn='chon']:checked").map(function () { return $(this).closest("tr").attr("data-id"); }).get(); }
        $n.off(".nn")
            .on("input.nn", "[data-nn='tim']", function () { nn.tim = this.value; var p = this.selectionStart; ve(); var i = $n.find("[data-nn='tim']").focus()[0]; try { i.setSelectionRange(p, p); } catch (e) { } })
            .on("change.nn", "[data-nn='loc']", function () { nn.loc = this.value; ve(); })
            .on("change.nn", "[data-nn='tatca']", function () { $n.find("[data-nn='chon']").prop("checked", this.checked); })
            .on("change.nn", "[data-nn='tu']", function () { var v = this.checked; api("tudongbo", { Bat: v }).then(function () { nn.tu = v; ok(v ? "Đã bật tự đồng bộ danh bạ." : "Đã tắt tự đồng bộ danh bạ."); }, loi); })
            .on("change.nn", "tr[data-id] [data-nn='Username'],tr[data-id] [data-nn='Phone']", function () {
                var $tr = $(this).closest("tr");   // tự lưu khi rời ô / đổi ô tick — không cần nút Lưu
                var id = $tr.attr("data-id");   // chỉ vẽ lại ô trạng thái của dòng — giữ con trỏ khi Tab sang ô kế
                api("nguoinhan", { Lenh: "LUU", TaiKhoanId: id, Username: $tr.find("[data-nn='Username']").val(), Phone: $tr.find("[data-nn='Phone']").val(), NhanThongBao: !!(nn.ds.filter(function (y) { return String(y.Id) === id; })[0] || { NhanThongBao: true }).NhanThongBao })
                    .then(function (d) {
                        nn.ds = d.Ds || nn.ds; var x = nn.ds.filter(function (y) { return String(y.Id) === id; })[0];
                        if (x) { $tr.find("td").eq(2).html(trang(x)); $tr.find("td").eq(7).html(!x.DaKhoa && !x.DaDongBo && x.NhanThongBao && x.DuocGui ? "<button type='button' data-nn-c='tra1' title='Tra lại người này' aria-label='Tra lại'><i class='far fa-redo'></i></button>" : ""); }
                        ok("Đã lưu.");
                    }, function (m) { loi(m); });
            })
            .on("change.nn", "tr[data-id] [data-nn='Gui']", function () {   // bản 11: admin chọn / bỏ gửi (ghi quyền riêng — cùng nguồn Phân quyền + hồ sơ)
                var o = this, $tr = $(o).closest("tr"), id = $tr.attr("data-id");
                api("nguoinhan", { Lenh: "GUI", Ids: [id], Gui: o.checked }).then(function (d) {
                    nn.ds = d.Ds || nn.ds; var x = nn.ds.filter(function (y) { return String(y.Id) === id; })[0];
                    if (x) $tr.find("td").eq(2).html(trang(x));
                    ok(o.checked ? "Đã chọn gửi Telegram cho người này." : "Đã bỏ gửi Telegram người này.");
                }, function (m) { o.checked = !o.checked; loi(m); });
            })
            .on("click.nn", "[data-nn-c]", function () {
                var k = this.getAttribute("data-nn-c");
                if (k === "gui1" || k === "gui0") {
                    var dg = chon(); if (!dg.length) return loi("Chọn người trong bảng trước.");
                    return nap({ Lenh: "GUI", Ids: dg, Gui: k === "gui1" }, this).then(function () { ok(k === "gui1" ? "Đã chọn gửi Telegram cho " + dg.length + " người." : "Đã bỏ gửi Telegram " + dg.length + " người."); });
                }
                if (k === "bonl") return nap({ Lenh: "NHAN", Ids: [this.getAttribute("data-id")], NhanThongBao: true }, this).then(function () { ok("Đã bỏ ngoại lệ — người này sẽ được nhắn lại."); });
                if (k === "bongay") return nap({ Lenh: "NGAYXOA", Ids: [this.getAttribute("data-id")], SoNgay: "" }, this).then(function () { ok("Đã về mặc định " + nn.md + " ngày."); });
                if (k === "themngay") {
                    var v2 = $n.find("[data-nn='themngay']").val(), m2 = /\(([^()]+)\)\s*$/.exec(v2 || ""), un2 = m2 ? m2[1] : (v2 || "").trim(), sn = $n.find("[data-nn='songay']").val();
                    var y2 = nn.ds.filter(function (y) { return y.UserName === un2 || (y.HoTen || "") === (v2 || "").trim(); })[0];
                    if (!y2) return loi("Chọn một người trong danh sách gợi ý.");
                    if (sn === "" || isNaN(+sn) || +sn < 0 || +sn > 365) return loi("Nhập số ngày từ 0 đến 365.");
                    return nap({ Lenh: "NGAYXOA", Ids: [y2.Id], SoNgay: sn }, this).then(function () { ok((y2.HoTen || y2.UserName) + ": " + (+sn ? "tự xoá tin sau " + sn + " ngày." : "không tự xoá tin.")); });
                }
                if (k === "themnl") {
                    var v = $n.find("[data-nn='themnl']").val(), m = /\(([^()]+)\)\s*$/.exec(v || ""), un = m ? m[1] : (v || "").trim();
                    var x = nn.ds.filter(function (y) { return y.UserName === un || (y.HoTen || "") === (v || "").trim(); })[0];
                    if (!x) return loi("Chọn một người trong danh sách gợi ý.");
                    return nap({ Lenh: "NHAN", Ids: [x.Id], NhanThongBao: false, LyDo: $n.find("[data-nn='lydo']").val() }, this).then(function () { ok("Đã thêm ngoại lệ: " + (x.HoTen || x.UserName) + " — không nhắn người này."); });
                }
                if (k === "xoa1" || k === "xoals") {
                    var ds = k === "xoa1" ? [$(this).closest("tr").attr("data-id")] : chon();
                    if (!ds.length) return loi("Chọn người trong bảng trước.");
                    if (!confirm("Xoá TOÀN BỘ lịch sử tin nhắn Telegram tự động với " + ds.length + " người ở CẢ HAI BÊN? Không phục hồi được.")) return;
                    return nap({}, null).then(function () { return api("xoa", { Lenh: "NGUOI", Ids: ds }); }).then(function (r) { ok("Đã yêu cầu xoá lịch sử " + ((r && r.SoDong) || 0) + " người — xong trong khoảng 1 phút."); return nap(); }, loi);
                }
                if (k === "tra1") return nap({ Lenh: "TRALAI", TaiKhoanId: $(this).closest("tr").attr("data-id") }, this).then(function () { ok("Sẽ tra lại trong vài phút."); });
                if (k === "tralai") return nap({ Lenh: "TRALAI" }, this).then(function () { ok("Đã đưa mọi người chưa tìm thấy vào danh sách tra lại (1 người / 2 phút)."); });
                var ids = chon(); if (!ids.length) return loi("Chọn người trong bảng trước.");
                return nap({ Lenh: "NHAN", Ids: ids, NhanThongBao: k === "bat" }, this).then(function () { ok(k === "bat" ? "Đã bỏ ngoại lệ." : "Đã đặt ngoại lệ — không nhắn những người này."); });
            });
        if (nn.ds.length) ve(); nap();
    }

    // ================= DANH BẠ TELEGRAM CÔNG TY (bản 9) =================
    // Dịch vụ nền đọc danh bạ tài khoản gửi (30 phút / khi bấm); quản trị gắn liên hệ vào nhân sự → nhắn thẳng tài khoản Telegram, không qua số điện thoại.
    function danhBa($d, st) {
        if (!$d || !$d.length) return;
        var db = st.db || (st.db = { tim: "", ds: [], ch: {} });
        function nguoi() { return (st.nn && st.nn.ds) || []; }
        function ve() {
            var bo = window.sbBoDau || function (v) { return String(v || "").toLowerCase(); }, t = bo(db.tim);
            var ds = db.ds.filter(function (x) { return !t || bo([x.TenDanhBa, x.TelegramTen, x.SoDienThoai, x.HoTen, x.UserName, x.GoiYHoTen].join(" ")).indexOf(t) >= 0; });
            var goiY = db.ds.filter(function (x) { return !x.TaiKhoanId && x.GoiYId && x.ConTrongDanhBa; }).length, daGan = db.ds.filter(function (x) { return x.TaiKhoanId; }).length;
            var c = db.ch || {};
            $d.html("<p class='tgm-ghi'>" + db.ds.length + " liên hệ · " + daGan + " đã gắn nhân sự" +
                (c.DanhBaYeuCau ? " · đang đồng bộ…" : c.DanhBaLuc ? " · đọc danh bạ lúc " + gio(c.DanhBaLuc) : " · chưa đọc danh bạ") + (c.DanhBaKetQua && /lỗi/i.test(c.DanhBaKetQua) ? " · " + E(c.DanhBaKetQua) : "") +
                ". Người đã gắn được nhắn thẳng vào tài khoản Telegram, không cần số điện thoại. Danh bạ tự đọc lại 30 phút một lần.</p>" +
                "<div class='tgm-nut tgm-gan'><input data-db='tim' type='search' placeholder='Tìm tên, @tên Telegram, số điện thoại…' value='" + E(db.tim) + "'>" +
                "<button type='button' data-db-c='dongbo'><i class='far fa-sync' aria-hidden='true'></i>Đồng bộ danh bạ</button>" +
                (goiY ? "<button type='button' data-db-c='gangoiy'><i class='far fa-link' aria-hidden='true'></i>Gắn " + goiY + " gợi ý (trùng SĐT hồ sơ)</button>" : "") + "</div>" +
                "<datalist id='tgmDbNg'>" + nguoi().filter(function (x) { return !x.DaKhoa; }).map(function (x) { return "<option value='" + E((x.HoTen || x.UserName) + " (" + x.UserName + ")") + "'>"; }).join("") + "</datalist>" +
                "<div class='tgm-cuon tgm-cao'><table class='tgm-bang tgm-db'><thead><tr><th>Liên hệ Telegram</th><th>Nhân sự</th></tr></thead><tbody>" +
                (ds.length ? ds.map(function (x) {
                    var lh = "<b>" + E(x.TenDanhBa || "(không tên)") + "</b>" + (x.TelegramTen ? " <small>@" + E(x.TelegramTen) + "</small>" : "") + (x.SoDienThoai ? "<br><small>" + E(x.SoDienThoai) + "</small>" : "") +
                        (x.ConTrongDanhBa ? "" : "<br><span class='tgm-chip is-xau'>Không còn trong danh bạ</span>");
                    var ns = x.TaiKhoanId
                        ? "<div class='tgm-nut tgm-gan'><span class='tgm-chip is-tot'>" + E((x.HoTen || x.UserName) + " (" + x.UserName + ")") + "</span><button type='button' data-db-c='bogan' title='Bỏ gắn' aria-label='Bỏ gắn'><i class='far fa-times' aria-hidden='true'></i></button></div>"
                        : "<div class='tgm-nut tgm-gan'>" + (x.GoiYId ? "<button type='button' data-db-c='gangy' data-tk='" + E(x.GoiYId) + "'><i class='far fa-link' aria-hidden='true'></i>Gắn " + E((x.GoiYHoTen || x.GoiYUserName) + " (" + x.GoiYUserName + ")") + "</button> " : "") +
                          "<input data-db='ng' list='tgmDbNg' placeholder='Chọn nhân sự…' aria-label='Chọn nhân sự để gắn'><button type='button' data-db-c='gan'>Gắn</button></div>";
                    return "<tr data-u='" + E(x.TelegramUserId) + "'><td>" + lh + "</td><td>" + ns + "</td></tr>";
                }).join("") : "<tr><td colspan='2' style='text-align:center'>Không có dữ liệu</td></tr>") + "</tbody></table></div>");
        }
        function nap(x, b) {
            var $b = b ? $(b).prop("disabled", true) : null;
            return api("danhba", $.extend({ Lenh: "DS" }, x || {})).then(function (d) { db.ds = d.Ds || []; db.ch = d.CauHinh || {}; ve(); return d; }, function (m) { if (x) loi(m); else $d.html("<p class='tgm-ghi'>" + E(m) + "</p>"); })
                .always(function () { if ($b) $b.prop("disabled", false); });
        }
        $d.off(".db")
            .on("input.db", "[data-db='tim']", function () { db.tim = this.value; var p = this.selectionStart; ve(); var i = $d.find("[data-db='tim']").focus()[0]; try { i.setSelectionRange(p, p); } catch (e) { } })
            .on("click.db", "[data-db-c]", function () {
                var k = this.getAttribute("data-db-c"), u = $(this).closest("tr").attr("data-u");
                if (k === "dongbo") return nap({ Lenh: "DONGBO" }, this).then(function () { ok("Đã yêu cầu đọc danh bạ — xong trong khoảng 1 phút."); setTimeout(function () { nap(); }, 45000); });
                if (k === "gangoiy") { if (!confirm("Gắn mọi liên hệ có số điện thoại trùng hồ sơ nhân sự?")) return; return nap({ Lenh: "GANGOIY" }, this).then(function () { ok("Đã gắn theo gợi ý."); }); }
                if (k === "gangy") return nap({ Lenh: "GAN", TelegramUserId: u, TaiKhoanId: this.getAttribute("data-tk") }, this).then(function () { ok("Đã gắn — từ giờ nhắn thẳng tài khoản Telegram này."); });
                if (k === "bogan") { if (!confirm("Bỏ gắn liên hệ này? Người đó quay về tự tìm theo số điện thoại hồ sơ.")) return; return nap({ Lenh: "BOGAN", TelegramUserId: u }, this).then(function () { ok("Đã bỏ gắn."); }); }
                if (k === "gan") {
                    var v = $(this).closest("tr").find("[data-db='ng']").val(), m = /\(([^()]+)\)\s*$/.exec(v || ""), un = m ? m[1] : (v || "").trim();
                    var y = nguoi().filter(function (z) { return z.UserName === un || (z.HoTen || "") === (v || "").trim(); })[0];
                    if (!y) return loi("Chọn một nhân sự trong danh sách gợi ý.");
                    return nap({ Lenh: "GAN", TelegramUserId: u, TaiKhoanId: y.Id }, this).then(function () { ok("Đã gắn " + (y.HoTen || y.UserName) + " — nhắn thẳng tài khoản Telegram này."); });
                }
            });
        if (db.ds.length) ve();
        // danh sách nhân sự để chọn lấy từ bảng Người nhận (nạp nếu chưa có)
        (nguoi().length ? $.when() : api("nguoinhan").then(function (d) { st.nn = st.nn || { tim: "", loc: "", ds: [], tu: true }; st.nn.ds = d.Ds || []; })).always(function () { nap(); });
    }

    window.SBTelegram = { cauHinh: cauHinh };
})(window.jQuery);
