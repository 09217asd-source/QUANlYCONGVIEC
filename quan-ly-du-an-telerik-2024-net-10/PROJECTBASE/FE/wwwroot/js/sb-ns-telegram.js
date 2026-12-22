/* sb-ns-telegram.js (14/12/2026) — Thông tin nhân sự › tab «Telegram»
   Chủ dự án: chọn được phép gửi Telegram nằm trong quản lý nhân sự, cập nhật luôn nick Telegram + số điện thoại; thống kê ai được gửi;
   mặc định tất cả CHƯA được phép.
   - Thẻ thống kê (bấm để lọc): Được phép · Gửi được · Đã liên kết · Chưa cho phép · Thiếu SĐT / nick · Không tìm thấy · Ngoại lệ · Nhận tin 7 ngày.
   - Sửa tại ô: SĐT (cột SoDienThoai hồ sơ — có lịch sử ở Quản lý nhanh), nick Telegram (sp_HR_NhanSu_Telegram), «Cho phép» (chỉ admin).
   - Chọn nhiều → Cho phép / Bỏ cho phép hàng loạt.
   API: /ThongTinNhanSu/NsnApi/{tg-ds|tg-luu|tg-tralai|luu}. */
(function ($) {
    if (window.SBNsTelegram) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function api(id, d) {
        return $.ajax({ url: "/ThongTinNhanSu/NsnApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                  function (x) { return $.Deferred().reject(x.status === 401 ? "Hết phiên đăng nhập." : "Lỗi kết nối máy chủ.").promise(); });
    }
    function bao(m, loi) { var f = loi ? window.showErrorNotify : window.showSuccessNotify; if (f) f(m); else if (loi) alert(m); }
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function gio(v) { if (!v) return ""; var d = window.kendo ? kendo.parseDate(v) : new Date(v); return d ? (window.kendo ? kendo.toString(d, "HH:mm dd/MM") : d.toLocaleString()) : ""; }
    var TT = {
        GUIDUOC: ["Gửi được", "is-tot", "Được phép, có SĐT / nick Telegram — thông báo sẽ nhắn 1-1"],
        CHUACHON: ["Chưa cho phép", "", "Mặc định không gửi — tick «Cho phép» để nhắn người này"],
        THIEUTT: ["Thiếu SĐT / nick", "is-xau", "Đã cho phép nhưng chưa có số điện thoại và nick Telegram — nhập ở dòng này"],
        KHONGTIM: ["Không tìm thấy", "is-xau", "Không tìm thấy trên Telegram theo SĐT / nick — kiểm tra lại số hoặc nick"],
        NGOAILE: ["Ngoại lệ", "is-xau", "Quản trị đặt không nhắn người này (Cấu hình hệ thống › Telegram)"],
        NGHI: ["Đã nghỉ", "", "Đã nghỉ việc / tài khoản khoá — không nhắn"]
    };
    var CSS = ".nstg{display:flex;flex-direction:column;gap:10px;padding:10px}" +
        ".nstg-the{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:8px}" +
        ".nstg-the>button{display:flex;flex-direction:column;align-items:flex-start;gap:2px;min-height:62px;padding:8px 12px;border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-khung,10px);background:var(--color-white,#fff);color:var(--text-color,#36425a);text-align:left;cursor:pointer}" +
        ".nstg-the>button>b{font-size:20px;line-height:1.2;color:var(--primary-color)}.nstg-the>button>span{font-size:12px;color:var(--text-muted,#6b7684)}" +
        ".nstg-the>button.on{border-color:var(--primary-color);background:var(--primary-color-soft,#eef2fb)}" +
        ".nstg-the>button.is-xau>b{color:var(--danger-color,#c0392b)}" +
        ".nstg-thanh{display:flex;flex-wrap:wrap;align-items:center;gap:8px}.nstg-thanh>input{flex:1 1 240px;min-width:0;height:41px}" +
        ".nstg-thanh>button{min-height:41px;min-width:max-content}" +
        ".nstg-bang{overflow:auto;min-height:413px;border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-khung,10px)}" +
        ".nstg-bang table{width:100%;border-collapse:collapse;font-size:13px}.nstg-bang th{position:sticky;top:0;background:var(--grid-header-bg,#f5f7fa);z-index:1;text-align:left;white-space:nowrap}" +
        ".nstg-bang th,.nstg-bang td{padding:6px 8px;border-bottom:1px solid var(--border-color,#eef0f4);vertical-align:middle}" +
        ".nstg-bang td input[type=text]{width:100%;min-width:130px;height:34px}.nstg-bang td small{display:block;color:var(--text-muted,#7a8699)}" +
        ".nstg-chip{display:inline-block;padding:2px 8px;border-radius:10px;font-size:12px;background:var(--grid-alt-bg,#f1f3f6);white-space:nowrap}" +
        ".nstg-chip.is-tot{background:color-mix(in srgb,var(--success-color,#2e7d32) 14%,transparent);color:var(--success-color,#2e7d32)}" +
        ".nstg-chip.is-xau{background:color-mix(in srgb,var(--danger-color,#c0392b) 12%,transparent);color:var(--danger-color,#c0392b)}" +
        ".nstg-rong{padding:40px;text-align:center;color:var(--text-muted,#7a8699)}" +
        "@media(max-width:767.98px){.nstg{padding:0}.nstg-bang th:nth-child(3),.nstg-bang td:nth-child(3){display:none}}";

    function mount($k, o) {
        o = o || {};
        if (!document.getElementById("nstg-css")) $("<style id='nstg-css'>").text(CSS).appendTo("head");
        var st = { ds: [], tk: {}, loc: "", tim: "", chon: {} };
        $k.html("<div class='nstg'><div class='nstg-the'></div><div class='nstg-thanh'></div><div class='nstg-bang'></div></div>");
        function the() {
            var t = st.tk || {}, m = [
                ["", t.DangLam, "Nhân sự có tài khoản", ""], ["phep", t.DuocPhep, "Được phép gửi", ""], ["GUIDUOC", t.GuiDuoc, "Gửi được", ""],
                ["lienket", t.DaLienKet, "Đã liên kết Telegram", ""], ["CHUACHON", t.ChuaChon, "Chưa cho phép", ""],
                ["THIEUTT", t.ThieuTT, "Được phép nhưng thiếu SĐT / nick", "is-xau"], ["KHONGTIM", t.KhongTim, "Không tìm thấy trên Telegram", "is-xau"],
                ["NGOAILE", t.NgoaiLe, "Ngoại lệ — không nhắn", ""], ["nhan7", t.DaNhan7Ngay, "Đã nhận tin 7 ngày (" + (t.SoTin7Ngay || 0) + " tin)", ""]];
            $k.find(".nstg-the").html(m.map(function (x) {
                return "<button type='button' data-loc='" + x[0] + "' class='" + x[3] + (st.loc === x[0] ? " on" : "") + "' aria-pressed='" + (st.loc === x[0]) + "'><b>" + (x[1] || 0) + "</b><span>" + E(x[2]) + "</span></button>";
            }).join(""));
        }
        function hop(x) {
            var l = st.loc;
            if (l === "phep" && !(x.DuocGui && x.TrangThai !== "NGHI")) return false;
            if (l === "lienket" && !(x.DaLienKet && x.TrangThai === "GUIDUOC")) return false;
            if (l === "nhan7" && !(x.SoTin7Ngay > 0)) return false;
            if (l && TT[l] && x.TrangThai !== l) return false;
            if (!l && x.TrangThai === "NGHI") return false;
            if (st.tim && chuan([x.MaNhanSu, x.HoTen, x.PhongBan, x.UserName, x.SoDienThoai, x.TelegramUsername].join(" ")).indexOf(chuan(st.tim)) < 0) return false;
            return true;
        }
        function thanh() {
            var sc = Object.keys(st.chon).length;
            $k.find(".nstg-thanh").html("<input type='search' data-x='tim' placeholder='Tìm người, phòng ban, SĐT, nick…' value='" + E(st.tim) + "' aria-label='Tìm'>" +
                (o.chon ? "<button type='button' class='btn btn-outline-primary' data-x='phep1'" + (sc ? "" : " disabled") + "><i class='fas fa-check mr-1'></i>Cho phép (" + sc + ")</button>" +
                    "<button type='button' class='btn btn-outline-secondary' data-x='phep0'" + (sc ? "" : " disabled") + "><i class='fas fa-ban mr-1'></i>Bỏ cho phép (" + sc + ")</button>" : "") +
                "<button type='button' class='btn btn-outline-secondary' data-x='tai' title='Tải lại'><i class='fas fa-sync-alt'></i></button>");
        }
        function bang() {
            var ds = st.ds.filter(hop);
            if (!ds.length) { $k.find(".nstg-bang").html("<div class='nstg-rong'>Không có dữ liệu</div>"); return; }
            var tatCa = ds.every(function (x) { return st.chon[x.NhanSuId]; });
            $k.find(".nstg-bang").html("<table><thead><tr>" + (o.chon ? "<th><input type='checkbox' data-x='chonhet' aria-label='Chọn tất cả'" + (tatCa ? " checked" : "") + "></th>" : "") +
                "<th>Nhân sự</th><th>Phòng ban</th><th>Số điện thoại</th><th>Nick Telegram</th>" + (o.chon ? "<th>Cho phép</th>" : "") + "<th>Trạng thái</th><th>Tin 7 ngày</th></tr></thead><tbody>" +
                ds.map(function (x) {
                    var t = TT[x.TrangThai] || ["", "", ""], sua = o.sua && x.TrangThai !== "NGHI";
                    return "<tr data-id='" + x.NhanSuId + "'>" + (o.chon ? "<td><input type='checkbox' data-x='chon' aria-label='Chọn'" + (st.chon[x.NhanSuId] ? " checked" : "") + "></td>" : "") +
                        "<td><b>" + E(x.HoTen) + "</b><small>" + E([x.MaNhanSu, x.UserName].filter(Boolean).join(" · ")) + "</small></td><td>" + E(x.PhongBan || "") + "</td>" +
                        "<td>" + (sua ? "<input type='text' class='form-control' data-x='sdt' value='" + E(x.SoDienThoai || "") + "' placeholder='Số điện thoại' inputmode='tel'>" : E(x.SoDienThoai || "—")) + "</td>" +
                        "<td>" + (sua ? "<input type='text' class='form-control' data-x='nick' value='" + E(x.TelegramUsername || "") + "' placeholder='không cần @'>" : E(x.TelegramUsername ? "@" + x.TelegramUsername : "—")) +
                        (x.TelegramTen && x.TelegramTen !== x.TelegramUsername ? "<small>Telegram: @" + E(x.TelegramTen) + "</small>" : "") + "</td>" +
                        (o.chon ? "<td><input type='checkbox' data-x='phep' aria-label='Cho phép gửi Telegram'" + (x.DuocGui ? " checked" : "") + (x.TrangThai === "NGHI" ? " disabled" : "") + "></td>" : "") +
                        "<td><span class='nstg-chip " + t[1] + "' title='" + E(x.LoiDongBo || t[2]) + "'>" + E(t[0]) + "</span></td>" +
                        "<td>" + (x.SoTin7Ngay || 0) + (x.GuiCuoi ? "<small>cuối " + E(gio(x.GuiCuoi)) + "</small>" : "") + "</td></tr>";
                }).join("") + "</tbody></table>");
        }
        function ve() { the(); thanh(); bang(); }
        function nap() {
            $k.find(".nstg-bang").html("<div class='nstg-rong'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div>");
            return api("tg-ds", {}).then(function (d) {
                st.ds = (d && d.Ds) || []; st.tk = (d && d.ThongKe) || {}; o.chon = !!(o.sua && st.tk.CoTheChon); st.chon = {}; ve();
            }, function (m) { st.ds = []; st.tk = {}; ve(); $k.find(".nstg-bang").html("<div class='nstg-rong'>" + E(m) + "</div>"); });
        }
        function dong($e) { var id = String($e.closest("tr").attr("data-id")); return st.ds.filter(function (x) { return String(x.NhanSuId) === id; })[0]; }
        function luuTg(x, gui) {
            return api("tg-luu", { Id: x.NhanSuId, GiaTri: x.TelegramUsername || "", TgGui: gui });
        }
        function phepLo(gui) {
            var ds = st.ds.filter(function (x) { return st.chon[x.NhanSuId] && x.TrangThai !== "NGHI" && !!x.DuocGui !== gui; });
            if (!ds.length) { bao("Không có ai cần đổi."); return; }
            var i = 0, loi = 0;
            (function tiep() {
                if (i >= ds.length) { bao((gui ? "Đã cho phép " : "Đã bỏ cho phép ") + (ds.length - loi) + " người" + (loi ? ", lỗi " + loi : "") + ".", !!loi); nap(); return; }
                luuTg(ds[i++], gui).then(tiep, function () { loi++; tiep(); });
            })();
        }
        $k.on("click", ".nstg-the>button", function () { var l = $(this).data("loc") || ""; st.loc = st.loc === l ? "" : l; the(); bang(); })
            .on("input", "[data-x='tim']", function () { st.tim = this.value; bang(); })
            .on("click", "[data-x='tai']", nap)
            .on("click", "[data-x='phep1']", function () { phepLo(true); })
            .on("click", "[data-x='phep0']", function () { phepLo(false); })
            .on("change", "[data-x='chonhet']", function () { var c = this.checked; st.ds.filter(hop).forEach(function (x) { if (c) st.chon[x.NhanSuId] = 1; else delete st.chon[x.NhanSuId]; }); thanh(); bang(); })
            .on("change", "[data-x='chon']", function () { var x = dong($(this)); if (this.checked) st.chon[x.NhanSuId] = 1; else delete st.chon[x.NhanSuId]; thanh(); })
            .on("change", "[data-x='phep']", function () {
                var cb = this, x = dong($(cb)), gui = cb.checked; cb.disabled = true;
                luuTg(x, gui).then(function () { bao(gui ? "Đã cho phép gửi Telegram cho " + x.HoTen + "." : "Đã bỏ cho phép " + x.HoTen + "."); nap(); },
                    function (m) { cb.checked = !gui; cb.disabled = false; bao(m, true); });
            })
            .on("change", "[data-x='nick']", function () {
                var $i = $(this), x = dong($i), v = $.trim($i.val()).replace(/^@/, ""), cu = x.TelegramUsername || "";
                if (v === cu) return;
                x.TelegramUsername = v;
                api("tg-luu", { Id: x.NhanSuId, GiaTri: v }).then(function () { bao("Đã lưu nick Telegram."); nap(); },
                    function (m) { x.TelegramUsername = cu; $i.val(cu); bao(m, true); });
            })
            .on("change", "[data-x='sdt']", function () {
                var $i = $(this), x = dong($i), v = $.trim($i.val()), cu = x.SoDienThoai || "";
                if (v === cu) return;
                api("luu", { Ids: x.NhanSuId, Cot: "SoDienThoai", GiaTri: v, GhiChu: "Tab Telegram" })
                    .then(function () { return api("tg-tralai", { Id: x.NhanSuId }); })
                    .then(function () { bao("Đã lưu số điện thoại — Telegram sẽ tra lại theo số mới."); nap(); },
                        function (m) { $i.val(cu); bao(m, true); });
            });
        nap();
    }
    window.SBNsTelegram = { mount: mount };
})(jQuery);
