/* sb-cauhinhchung.js (03/12/2026) — Hệ thống › Cấu hình › tab «Cấu hình chung» (HT_CAUHINH_CHUNG)
   Mục 1: Nhắc khi đăng nhập — ngày làm việc trước không có công việc / không có chấm công:
          bật/tắt từng loại, ngày nghỉ trong tuần, danh sách tài khoản KHÔNG nhắc (tìm, lọc theo phòng, chọn nhiều).
   API: POST /CauHinhHeThong/ChungApi/{doc|luu} (quyền trang Cấu hình hệ thống). Màu theo theme-*. */
(function ($) {
    if (window.SBCauHinhChung) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    // 12/12/2026 đa đơn vị: DV = đơn vị đang xem ở thanh «Áp dụng cho» (rỗng = giá trị chung) — doc / luu tự kèm DonViId
    var DV = "";
    function api(id, d) { if (DV && (id === "doc" || id === "luu") && d && !d.DonViId) d = $.extend({}, d, { DonViId: DV }); var p = $.ajax({ url: "/CauHinhHeThong/ChungApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false }).then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); }); if (id === "luu" && d && d.Loai) p.then(function () { lamMoiGhi(d.Loai, nutLuu); }); return p; }
    // 12/12: Lưu xong làm mới dòng «Sửa lần cuối» của đúng khối vừa bấm (trước đây chỉ đúng sau khi tải lại trang) — đọc lại người/giờ từ máy chủ, chung cho mọi khối
    var nutLuu = null;
    document.addEventListener("click", function (e) { var b = e.target && e.target.closest && e.target.closest(".chc-luu"); if (b) nutLuu = b; }, true);
    function lamMoiGhi(loai, nut) {
        var the = nut && nut.closest(".chc-the"), o = the && the.querySelector(".chc-chan .chc-ghi"); if (!o) return;
        api("doc", { Loai: loai }).then(function (x) { var m = (x && x.CauHinh) || {}; if (!m.NguoiSua) return; var t = window.kendo ? kendo.toString(kendo.parseDate(m.NgaySua), "HH:mm dd/MM/yyyy") : ""; o.textContent = "Sửa lần cuối: " + m.NguoiSua + (t ? " · " + t : ""); });
    }
    var THU = [[2, "T2"], [3, "T3"], [4, "T4"], [5, "T5"], [6, "T6"], [7, "T7"], [1, "CN"]];
    // CSS chung của tab Cấu hình chung + Uỷ quyền (05/12: tách ra để mở thẳng #uy-quyen vẫn có kiểu)
    function chcCss() {
        if (!document.getElementById("sbChcCss")) {
            var s = document.createElement("style"); s.id = "sbChcCss";
            s.textContent = ".chc{margin:0 0 26px}.chc-the{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:12px;padding:14px 16px;display:flex;flex-direction:column;gap:12px}" +
                ".chc-the h3{font-size:14.5px;font-weight:700;margin:0;display:flex;gap:8px;align-items:center;color:var(--text-title-color,#35445c)}.chc-the h3 i{color:var(--primary-color,#3166b3)}" +
                ".chc-ghi{font-size:13px;color:var(--font-color,#6b7686);margin:0;line-height:1.5}.chc-dong{display:flex;flex-wrap:wrap;gap:8px 18px;align-items:center}.chc-dong label{margin:0;font-size:13px;display:inline-flex;gap:6px;align-items:center;color:var(--text-color,#4c5768)}.chc-dong-doc{flex-direction:column;align-items:flex-start;gap:8px}.chc-dong-doc label{align-items:flex-start;min-height:24px}.chc-dong-doc input{margin-top:3px}" +
                ".chc-nhan{font-size:13px;font-weight:600;color:var(--font-color,#6b7686)}.chc-thu{min-width:52px}" +
                ".chc-lt{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;overflow:hidden}.chc-lt-dau{display:flex;flex-wrap:wrap;gap:8px 12px;align-items:center;padding:8px 10px;background:var(--bg-color,#f7f9fd);font-size:13px}" +
                ".chc-dem{color:var(--font-color,#6b7686);font-size:13px}.chc-tim{margin-left:auto;flex:0 1 260px;height:36px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;font-size:13px}.chc-chi{margin:0;font-size:13px;display:inline-flex;gap:6px;align-items:center}" +
                ".chc-ds{max-height:420px;overflow:auto;padding:6px 10px}.chc-pb{padding:6px 0;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}.chc-pb-dau{margin:0;font-size:13px;display:flex;gap:6px;align-items:center}.chc-pb-dau small{color:var(--font-color,#8a94a3)}" +
                ".chc-ng{display:grid;grid-template-columns:repeat(auto-fill,minmax(220px,1fr));gap:2px 12px;padding:4px 0 0 22px}.chc-ng label{margin:0;font-size:13px;display:flex;gap:6px;align-items:center;color:var(--text-color,#4c5768);min-width:0}.chc-ng label{align-items:flex-start}.chc-ng label input{margin-top:3px}.chc-ng span{white-space:normal;line-height:1.35;min-width:0}.chc-ng small{color:var(--font-color,#9aa3af)}" +
                ".chc-guingay{margin-left:auto;height:41px;padding:0 16px;border:1px solid var(--primary-color,#3166b3);border-radius:10px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-weight:600;cursor:pointer}.chc-guingay+.chc-luu{margin-left:0}.chc-gio{height:36px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 8px;margin-left:6px}" +
                ".chc-chan{display:flex;align-items:center;gap:10px;flex-wrap:wrap}.chc-luu{margin-left:auto;height:41px;padding:0 16px;border:0;border-radius:10px;background:var(--primary-color,#3166b3);color:#fff;font-weight:600;cursor:pointer}.chc-trong{padding:20px;text-align:center;color:var(--font-color,#8a94a3)}";
            document.head.appendChild(s);
        }
    }
    function mount(el, o) {
        var $r = $(el), cfg = null, tk = [], loaiTru = {}, tim = "", chiChon = false;
        $r.html("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>");
        api("doc", { Loai: "NHAC_NGAYTRUOC" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            cfg.NgayNghiTuan = cfg.NgayNghiTuan || [1]; (cfg.LoaiTru || []).forEach(function (id) { loaiTru[String(id).toLowerCase()] = 1; });
            tk = d.TaiKhoan || []; ve((d.CauHinh || {}));
        }, function (m) { $r.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        function ve(meta) {
            var sua = o && o.sua !== false;
            $r.html("<div class='chc'><section class='chc-the'><h3><i class='fas fa-bell'></i>Nhắc khi đăng nhập — ngày làm việc trước</h3>" +
                "<p class='chc-ghi'>Mỗi ngày, lần đầu mở hệ thống: nếu ngày làm việc trước (bỏ ngày nghỉ trong tuần và ngày nghỉ lễ) người dùng không có công việc / không có chấm công, hệ thống tạo 1 lời nhắc trong khung Nhắc việc (hiện chung với các nhắc việc tồn đọng). Tài khoản trong danh sách bên dưới không bị nhắc.</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-c='BatViec'" + (cfg.BatViec !== false ? " checked" : "") + "> Nhắc khi không có công việc</label><label><input type='checkbox' data-c='BatChamCong'" + (cfg.BatChamCong !== false ? " checked" : "") + "> Nhắc khi không có chấm công</label></div>" +
                "<div class='chc-dong'><span class='chc-nhan'>Ngày nghỉ trong tuần</span>" + THU.map(function (t) { return "<label class='chc-thu'><input type='checkbox' data-thu='" + t[0] + "'" + (cfg.NgayNghiTuan.indexOf(t[0]) >= 0 ? " checked" : "") + ">" + t[1] + "</label>"; }).join("") + "</div>" +
                "<div class='chc-lt'><div class='chc-lt-dau'><b>Tài khoản không nhắc</b> <span class='chc-dem'></span><input type='search' class='chc-tim' placeholder='Tìm tên, tài khoản, phòng…' aria-label='Tìm tài khoản'>" +
                "<label class='chc-chi'><input type='checkbox' data-chi> Chỉ hiện đã chọn</label></div><div class='chc-ds'></div></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" + (sua ? "<button type='button' class='chc-luu'><i class='fas fa-save'></i> Lưu cấu hình</button>" : "") + "</div></section></div>");
            veDs(); if (!sua) $r.find("input").prop("disabled", true);
            veDonVi($r, el, o);   // [12/12] thanh «Áp dụng cho: Chung / đơn vị» — cấu hình riêng từng đơn vị
            moBanGiamDoc($r, o);   // [11/12] Ban Giám đốc — nhóm lãnh đạo cao nhất (BAN_GIAMDOC), xem tổng quan toàn công ty
            moChuaChi($r, o);
            moBatThuong($r, o);   // [05/12] ngưỡng tự động đánh dấu số lương bất thường (LUONG_BATTHUONG)
            moThieuGio($r, o);    // [06/12] nhắc thiếu giờ công tiêu chuẩn (NHAC_THIEUGIO) — danh sách «không nhắc» dùng chung ở trên
            moTruyThu($r, o);     // [10/12] trần khấu trừ nhắc nhở chấm công mỗi kỳ lương (TRUYTHU_CUOINAM) — cùng khoá với nút «Cấu hình trần» Sổ lương › Nhắc nhở
            moNgayLe($r, o);      // [12/12 tối] màu giao diện ngày lễ tự bật trước / sau ngày lễ bao nhiêu ngày (THEME_NGAYLE) — dùng chung mọi đơn vị
            moDungChungMay($r, o); // [12/12] chấm công QR: cho nhiều người lao động dùng chung một điện thoại (CL_DUNGCHUNG_MAY) — chỉ cảnh báo + nhật ký
            moMienDiemDanh($r, o); // [14/12] miễn điểm danh / chấm công theo phòng ban hoặc người (CC_MIEN_DIEMDANH) — vd Ban Giám đốc
            moHanChot($r, o);     // [07/12] hạn chốt bảng chấm công + OT tháng (CC_HAN_CHOT) — chốt trễ: OT dồn kỳ sau
            moTuanThu($r, o);     // [12/12] tuân thủ chấm công dự án của người quản lý (CC_DUAN_TUANTHU) — tính từ ngày giao, phụ trách chính, thẻ điểm, công khai
            moTbThamQuyen($r, o); // [12/12] thông báo cho người có thẩm quyền dự án (DUAN_TB_THAMQUYEN): tóm tắt dự án × ngày + việc cần xử lý; mỗi người tự chọn ở chuông › «Thông báo dự án của tôi»
            moTcDuyet($r, o);     // [14/12] duyệt phiếu tạm ứng / thanh toán tạm ứng / đề nghị thanh toán 4 bước (TC_DUYET_NHAC): báo từng bước, nhắc lại, leo thang
            // [14/12] Claude hỗ trợ công việc (AI_CONGVIEC): cảnh báo khai trùng + tóm tắt tuần gửi trưởng phòng — sb-ai-congviec.js (số token chỉ quản trị thấy)
            (function ($a) { var gan = function () { window.SBAiCv.cauHinh($a, o); }; if (!$("link[href*='sb-ai-congviec.css']").length) $("head").append("<link rel='stylesheet' href='/css/sb-ai-congviec.css?v=1515t4'>"); if (window.SBAiCv) gan(); else $.ajax({ url: "/js/sb-ai-congviec.js?v=1515t4", dataType: "script", cache: true }).done(gan); })($("<div class='chc'>").appendTo($r));
            moSuKienNV($r, o);    // [12/12] thông báo sự kiện công việc / tài chính / đơn xin của nhân viên (NHAC_SUKIEN_NV) → người được giao + lãnh đạo phòng
            moCanhBaoDA($r, o);   // [15/12] cảnh báo dự án tiến độ · chi phí · dòng tiền (DUAN_CANHBAO): bản tin chuông theo bộ phận + ngưỡng cờ
            moNhacBoSung($r, o);  // [12/12] nhắc bổ sung Đợt 3 (NHAC_BOSUNG): chờ duyệt quá hạn, hạn dự án, HĐLĐ, công nợ, văn bản, cơ hội, chứng từ, thành phần dự án
            moDanhGia($r, o);     // [12/12] đánh giá / góp ý chức năng (DANHGIA_CHUCNANG) — bật/tắt + chống spam số lần/ngày + số ảnh (sb-danhgia-cn.js)
            moNhacCongTy($r, o);  // [10/12] nhắc chấm công tại công ty + báo cáo chuyên cần (CC_NHAC_TUDONG) — job ctytd-nhactudong
            moThangDiem($r);      // [06/12] thang điểm đánh giá & tích luỹ (số liệu + ngày áp dụng theo phiên bản) — sb-diemthang.js SBDT.thangDiem
            // [12/12] Đăng nhập Google + công tắc «Chặn phiên khi khoá / nghỉ việc» — chỉ admin / ceo (máy chủ kiểm; người khác không thấy thẻ) — sb-google.js
            (function ($g) { var gan = function () { window.SBGoogle.cauHinh($g, o); }; if (window.SBGoogle) gan(); else $.ajax({ url: "/js/sb-google.js?v=1212gg", dataType: "script", cache: true }).done(gan); })($("<div class='chc'>").appendTo($r));
            if (window.sbZalo) window.sbZalo("cauHinh", $("<div class='chc'>").appendTo($r));   // [06/12] Zalo OA: khoá/token (chỉ CEO), người xử lý hộp thư, gửi lời nhắc qua Zalo — sb-zalo.js
            // [13/12] Telegram — thông báo cá nhân 1-1 (admin / ceo / chức năng «Cấu hình hệ thống · Telegram»; máy chủ từ chối thì thẻ tự ẩn) — sb-telegram.js
            (function ($t) { var gan = function () { window.SBTelegram.cauHinh($t); }; if (window.SBTelegram) gan(); else $.ajax({ url: "/js/sb-telegram.js?v=1412tg15", dataType: "script", cache: true }).done(gan); })($("<div class='chc'>").appendTo($r));
        }
        function veDs() {
            var q = chuan(tim), l = tk.filter(function (x) { return (!chiChon || loaiTru[String(x.Id).toLowerCase()]) && (!q || chuan([x.HoTen, x.UserName, x.PhongBan].join(" ")).indexOf(q) >= 0); });
            var g = {}, thu = []; l.forEach(function (x) { var k = x.PhongBan || "(chưa gán phòng)"; if (!g[k]) { g[k] = []; thu.push(k); } g[k].push(x); });
            $r.find(".chc-ds").html(thu.length ? thu.map(function (k) {
                var tatCa = g[k].every(function (x) { return loaiTru[String(x.Id).toLowerCase()]; });
                return "<div class='chc-pb'><label class='chc-pb-dau'><input type='checkbox' data-pb='" + E(k) + "'" + (tatCa ? " checked" : "") + "> <b>" + E(k) + "</b> <small>(" + g[k].length + ")</small></label><div class='chc-ng'>" +
                    g[k].map(function (x) { return "<label><input type='checkbox' data-id='" + x.Id + "'" + (loaiTru[String(x.Id).toLowerCase()] ? " checked" : "") + "><span>" + E(x.HoTen || x.UserName) + " <small>" + E(x.UserName) + "</small></span></label>"; }).join("") + "</div></div>";
            }).join("") : "<div class='chc-trong'>Không có tài khoản phù hợp.</div>");
            $r.find(".chc-dem").text("— đã chọn " + Object.keys(loaiTru).length + "/" + tk.length);
        }
        $r.on("change", "[data-id]", function () { var id = this.getAttribute("data-id").toLowerCase(); if (this.checked) loaiTru[id] = 1; else delete loaiTru[id]; veDs(); })
            .on("change", "[data-pb]", function () { var k = this.getAttribute("data-pb"), on = this.checked; tk.filter(function (x) { return (x.PhongBan || "(chưa gán phòng)") === k; }).forEach(function (x) { var id = String(x.Id).toLowerCase(); if (on) loaiTru[id] = 1; else delete loaiTru[id]; }); veDs(); })
            .on("input", ".chc-tim", function () { tim = this.value; veDs(); })
            .on("change", "[data-chi]", function () { chiChon = this.checked; veDs(); })
            .on("click", ".chc-luu", function () {
                // [06/12] mọi khối (chưa chi, bất thường, thiếu giờ, thang điểm, Zalo…) cùng gắn vào $r và dùng lớp chc-luu → chỉ nhận nút của khối «nhắc ngày trước» (khối .chc đầu), tránh lưu nhầm NHAC_NGAYTRUOC khi bấm nút khối khác
                if ($(this).closest(".chc")[0] !== $r.children(".chc")[0]) return;
                var g = { BatViec: $r.find("[data-c=BatViec]").prop("checked"), BatChamCong: $r.find("[data-c=BatChamCong]").prop("checked"),
                          NgayNghiTuan: $r.find("[data-thu]:checked").map(function () { return +this.getAttribute("data-thu"); }).get(), LoaiTru: Object.keys(loaiTru) };
                var $b = $(this).prop("disabled", true);
                api("luu", { Loai: "NHAC_NGAYTRUOC", Json: JSON.stringify(g) }).then(function () { if (window.showSuccessNotify) showSuccessNotify("Đã lưu cấu hình chung."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
            });
        chcCss();
    }
    /* 11/12/2026 khuya — BAN GIÁM ĐỐC (khoá BAN_GIAMDOC): nhóm lãnh đạo cao nhất, xem «Tổng quan» / «Việc đơn vị» phạm vi TOÀN CÔNG TY
       (dbo.fn_QCV_LaBanGiamDoc dùng trong sp_QCV_TongQuan_DonVi/CongTy/QLDA/DuAn). Chưa lưu lần nào → mặc định người thuộc phòng ban «Ban Giám đốc».
       Chỉ CEO lưu được, phải còn ít nhất 1 người; mỗi lần lưu ghi HT_CAUHINH_CHUNG_LS (máy chủ kiểm). Không tạo quyền mới. */
    function moBanGiamDoc($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), tk = [], chon = {}, goc = "", tim = "", chiChon = true, daCauHinh = false;
        api("doc", { Loai: "BAN_GIAMDOC" }).then(function (d) {
            var cfg = {}; try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            daCauHinh = !!(cfg && cfg.TaiKhoan);
            tk = d.TaiKhoan || []; tk.forEach(function (x) { if (x.LaBanGiamDoc) chon[String(x.Id).toLowerCase()] = 1; });
            goc = Object.keys(chon).sort().join(","); ve(d.CauHinh || {});
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        function ve(meta) {
            var sua = o && o.sua !== false;
            $k.html("<section class='chc-the'><h3><i class='fas fa-crown'></i>Ban Giám đốc <small>— nhóm lãnh đạo cao nhất</small></h3>" +
                "<p class='chc-ghi'>Người trong Ban Giám đốc xem <b>Tổng quan / Việc đơn vị</b> phạm vi <b>toàn công ty</b> (mọi phòng ban, mọi dự án). " +
                (daCauHinh ? "Đang theo danh sách CEO đã chọn." : "Chưa cấu hình: đang lấy mặc định là người thuộc phòng ban «Ban Giám đốc» theo hồ sơ nhân sự.") +
                " Chỉ CEO lưu được; mỗi lần lưu có ghi nhật ký.</p>" +
                "<div class='chc-lt'><div class='chc-lt-dau'><b>Thành viên</b> <span class='chc-dem'></span><input type='search' class='chc-tim' placeholder='Tìm tên, tài khoản, phòng…' aria-label='Tìm tài khoản'>" +
                "<label class='chc-chi'><input type='checkbox' data-chi checked> Chỉ hiện đã chọn</label></div><div class='chc-ds'></div></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-bgd'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            veDs(); if (!sua) $k.find("input,select").prop("disabled", true);
        }
        function veDs() {
            var q = chuan(tim), l = tk.filter(function (x) { return (!chiChon || chon[String(x.Id).toLowerCase()]) && (!q || chuan([x.HoTen, x.UserName, x.PhongBan].join(" ")).indexOf(q) >= 0); });
            var g = {}, thu = []; l.forEach(function (x) { var k = x.PhongBan || "(chưa gán phòng)"; if (!g[k]) { g[k] = []; thu.push(k); } g[k].push(x); });
            $k.find(".chc-ds").html(thu.length ? thu.map(function (k) {
                return "<div class='chc-pb'><div class='chc-pb-dau'><b>" + E(k) + "</b> <small>(" + g[k].length + ")</small></div><div class='chc-ng'>" +
                    g[k].map(function (x) { return "<label><input type='checkbox' data-bgd='" + x.Id + "'" + (chon[String(x.Id).toLowerCase()] ? " checked" : "") + "><span>" + E(x.HoTen || x.UserName) + " <small>" + E(x.UserName) + "</small></span></label>"; }).join("") + "</div></div>";
            }).join("") : "<div class='chc-trong'>" + (chiChon ? "Chưa chọn ai — bỏ «Chỉ hiện đã chọn» để chọn." : "Không có tài khoản phù hợp.") + "</div>");
            var n = Object.keys(chon).length, doi = Object.keys(chon).sort().join(",") !== goc;
            $k.find(".chc-dem").text("— " + n + " người" + (doi ? " · có thay đổi chưa lưu" : ""));
        }
        $k.on("change", "[data-bgd]", function () { var id = this.getAttribute("data-bgd").toLowerCase(); if (this.checked) chon[id] = 1; else delete chon[id]; veDs(); })
          .on("input", ".chc-tim", function () { tim = this.value; if (tim) { chiChon = false; $k.find("[data-chi]").prop("checked", false); } veDs(); })
          .on("change", "[data-chi]", function () { chiChon = this.checked; veDs(); })
          .on("click", ".chc-luu-bgd", function () {
              var ds = Object.keys(chon);
              if (!ds.length) { if (window.showErrorNotify) showErrorNotify("Ban Giám đốc phải có ít nhất một người."); return; }
              var $b = $(this).prop("disabled", true);
              api("luu", { Loai: "BAN_GIAMDOC", Json: JSON.stringify({ TaiKhoan: ds }) }).then(function () {
                  goc = ds.slice().sort().join(","); daCauHinh = true; veDs();
                  if (window.showSuccessNotify) showSuccessNotify("Đã lưu Ban Giám đốc (" + ds.length + " người).");
              }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
          });
    }
    /* 04/12/2026 — Mục 2: THÔNG BÁO TỔNG HỢP CHƯA CHI (khoá TC_CHUACHI) — CEO uỷ quyền người theo dõi.
       Tạm ứng / đề nghị thanh toán chưa chi, thanh toán tạm ứng chưa hoàn ứng, phiếu chi / thu chưa duyệt → chuông «Cần xem» (bấm mở đúng màn)
       hằng ngày + khi có cập nhật; email tổng hợp hằng ngày. Chỉ CEO lưu được (máy chủ kiểm). */
    function moChuaChi($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {}, tk = [], chon = {}, tim = "", chiChon = false;
        api("doc", { Loai: "TC_CHUACHI" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            (cfg.NguoiNhan || []).forEach(function (id) { chon[String(id).toLowerCase()] = 1; });
            tk = d.TaiKhoan || []; ve(d.CauHinh || {});
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        function ve(meta) {
            var sua = o && o.sua !== false, gio = cfg.Gio == null ? 8 : +cfg.Gio;
            $k.html("<section class='chc-the'><h3><i class='fas fa-file-invoice-dollar'></i>Thông báo tổng hợp khoản chưa chi</h3>" +
                "<p class='chc-ghi'>Gửi cho CEO và những người được CEO uỷ quyền bên dưới: tạm ứng và đề nghị thanh toán chưa chi, thanh toán tạm ứng chưa hoàn ứng, phiếu chi / phiếu thu chưa duyệt, chứng từ mới 7 ngày. Mỗi loại là một thông báo trong khung «Cần xem», bấm vào mở đúng màn để xử lý. Chỉ CEO lưu được cấu hình này.</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-k='Bat'" + (cfg.Bat !== false ? " checked" : "") + "> Bật thông báo</label>" +
                "<label><input type='checkbox' data-k='KhiCapNhat'" + (cfg.KhiCapNhat !== false ? " checked" : "") + "> Báo ngay khi có cập nhật</label>" +
                "<label><input type='checkbox' data-k='Email'" + (cfg.Email !== false ? " checked" : "") + "> Gửi email tổng hợp hằng ngày</label>" +
                "<label>Giờ gửi hằng ngày <select class='chc-gio' data-k='Gio'>" + [6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17].map(function (h) { return "<option value='" + h + "'" + (h === gio ? " selected" : "") + ">" + h + ":00</option>"; }).join("") + "</select></label></div>" +
                "<div class='chc-lt'><div class='chc-lt-dau'><b>Người được uỷ quyền theo dõi</b> <span class='chc-dem'></span><input type='search' class='chc-tim' placeholder='Tìm tên, tài khoản, phòng…' aria-label='Tìm tài khoản'>" +
                "<label class='chc-chi'><input type='checkbox' data-chi> Chỉ hiện đã chọn</label></div><div class='chc-ds'></div></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-guingay'><i class='fas fa-paper-plane'></i> Gửi ngay</button><button type='button' class='chc-luu chc-luu-cc'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            veDs(); if (!sua) $k.find("input,select").prop("disabled", true);
        }
        function veDs() {
            var q = chuan(tim), l = tk.filter(function (x) { return (!chiChon || chon[String(x.Id).toLowerCase()]) && (!q || chuan([x.HoTen, x.UserName, x.PhongBan].join(" ")).indexOf(q) >= 0); });
            var g = {}, thu = []; l.forEach(function (x) { var k = x.PhongBan || "(chưa gán phòng)"; if (!g[k]) { g[k] = []; thu.push(k); } g[k].push(x); });
            $k.find(".chc-ds").html(thu.length ? thu.map(function (k) {
                return "<div class='chc-pb'><div class='chc-pb-dau'><b>" + E(k) + "</b> <small>(" + g[k].length + ")</small></div><div class='chc-ng'>" +
                    g[k].map(function (x) { return "<label><input type='checkbox' data-cc='" + x.Id + "'" + (chon[String(x.Id).toLowerCase()] ? " checked" : "") + "><span>" + E(x.HoTen || x.UserName) + " <small>" + E(x.UserName) + (x.CoEmail ? "" : " · chưa có email") + "</small></span></label>"; }).join("") + "</div></div>";
            }).join("") : "<div class='chc-trong'>Không có tài khoản phù hợp.</div>");
            $k.find(".chc-dem").text("— đã chọn " + Object.keys(chon).length + " (CEO luôn nhận)");
        }
        $k.on("change", "[data-cc]", function () { var id = this.getAttribute("data-cc").toLowerCase(); if (this.checked) chon[id] = 1; else delete chon[id]; veDs(); })
          .on("input", ".chc-tim", function () { tim = this.value; veDs(); })
          .on("change", "[data-chi]", function () { chiChon = this.checked; veDs(); })
          .on("click", ".chc-luu-cc", function () {
              var g = { Bat: $k.find("[data-k=Bat]").prop("checked"), KhiCapNhat: $k.find("[data-k=KhiCapNhat]").prop("checked"), Email: $k.find("[data-k=Email]").prop("checked"),
                        Gio: +$k.find("[data-k=Gio]").val(), NguoiNhan: Object.keys(chon), DiaChiWeb: location.origin };
              var $b = $(this).prop("disabled", true);
              api("luu", { Loai: "TC_CHUACHI", Json: JSON.stringify(g) }).then(function () { if (window.showSuccessNotify) showSuccessNotify("Đã lưu người theo dõi khoản chưa chi."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
          })
          .on("click", ".chc-guingay", function () {
              var $b = $(this).prop("disabled", true);
              api("chuachi", {}).then(function (d) { if (window.showSuccessNotify) showSuccessNotify("Đã gửi thông báo cho " + ((d && d.SoNguoi) || 0) + " người" + (d && d.LoiCauHinh ? " (email chưa gửi: " + d.LoiCauHinh + ")" : (d && d.SoEmail ? ", " + d.SoEmail + " email" : "")) + "."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
          });
    }
    /* 05/12/2026 — Mục 3: TỰ ĐỘNG ĐÁNH DẤU SỐ LƯƠNG BẤT THƯỜNG (khoá LUONG_BATTHUONG) — ngưỡng dùng cho fn_HR_LUONG_BatThuong (Sổ lương:
       nút «⚠ Bất thường» ở cột Ghi chú, xác nhận số thực tế). Chỉ đánh dấu, không sửa số. */
    function moBatThuong($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        var O = [["HeSoTang", "Tăng: gấp (lần) mức thường", 2, "0.1"], ["ChenhTang", "và chênh tối thiểu (đ)", 10000000, "1000000"], ["HeSoGiam", "Giảm: dưới (tỷ lệ) mức thường", 0.5, "0.05"],
                 ["ChenhGiam", "và chênh tối thiểu (đ)", 5000000, "1000000"], ["NguongTUDA", "Tạm ứng dự án từ (đ)", 50000000, "1000000"], ["NguongMoi", "Chưa có mức thường mà thực lĩnh từ (đ)", 30000000, "1000000"], ["SoThangGoc", "Mức thường = trung vị số tháng đã duyệt gần nhất (1–3)", 3, "1"]];
        api("doc", { Loai: "LUONG_BATTHUONG" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false;
            $k.html("<section class='chc-the'><h3><i class='fas fa-exclamation-triangle'></i>Tự động đánh dấu số lương bất thường</h3>" +
                "<p class='chc-ghi'>Sổ lương tự so thực lĩnh từng người với mức thường (trung vị các tháng đã duyệt / đã chi gần nhất, bỏ tháng đã xác nhận bất thường) và đánh dấu «⚠ Bất thường» ở cột Ghi chú; người làm lương bấm vào để xác nhận số thực tế (ghi lý do, lưu vết). Chỉ đánh dấu, không sửa số.</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-bt='Bat'" + (cfg.Bat !== false ? " checked" : "") + "> Bật tự động đánh dấu</label></div>" +
                "<div class='chc-dong'>" + O.map(function (q) { var v = cfg[q[0]] == null ? q[2] : cfg[q[0]]; return "<label>" + E(q[1]) + " <input type='number' class='chc-gio' data-bt='" + q[0] + "' step='" + q[3] + "' min='0' value='" + E(v) + "' style='width:140px'></label>"; }).join("") + "</div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-bt'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-bt", function () {
            var g = { Bat: $k.find("[data-bt=Bat]").prop("checked") };
            O.forEach(function (q) { var v = parseFloat($k.find("[data-bt=" + q[0] + "]").val()); g[q[0]] = isNaN(v) || v < 0 ? q[2] : v; });
            g.SoThangGoc = Math.min(3, Math.max(1, Math.round(g.SoThangGoc)));
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "LUONG_BATTHUONG", Json: JSON.stringify(g) }).then(function () { if (window.showSuccessNotify) showSuccessNotify("Đã lưu ngưỡng đánh dấu số lương bất thường."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    /* 06/12/2026 — NHẮC THIẾU GIỜ CÔNG (khoá NHAC_THIEUGIO) — dbo.sp_CV_ThieuGioCong: giờ công tính lương (công thức Thống kê giờ công) so với chuẩn
       theo ngày trước / tuần trước / cuối tháng / kế hoạch ngày tới; người «không nhắc» = danh sách chung NHAC_NGAYTRUOC.LoaiTru. */
    function moThieuGio($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        var B = [["Bat", "Bật nhắc thiếu giờ công (ngày làm việc trước)"], ["NhacTuan", "Nhắc tuần trước thiếu (ngày làm việc đầu tuần)"], ["NhacThang", "Nhắc sắp hết tháng mà giờ công tháng chưa đủ"], ["NhacKeHoach", "Nhắc ngày làm việc tới chưa đủ việc lên kế hoạch"]];
        var O = [["GioNgay", "Giờ tiêu chuẩn / ngày", 8, "0.5", 1, 24], ["DungSai", "Bỏ qua khi thiếu không quá (giờ)", 0.5, "0.25", 0, 8], ["SoNgayCuoiThang", "Nhắc tháng khi còn ≤ (ngày làm việc)", 3, "1", 1, 10], ["NgayToi", "Số ngày làm việc tới xét kế hoạch", 5, "1", 0, 10],
            /* 10/12/2026 — đặc tả «Điểm tích luỹ» mục 4.2: ngày chỉ duyệt việc (không tự làm) dùng giờ chuẩn này cho chuyên cần / nhắc; ≥ giờ tiêu chuẩn = như cũ */
            ["GioNgayQuanLy", "Giờ chuẩn ngày chỉ duyệt việc (quản lý)", 8, "0.5", 1, 24]];
        api("doc", { Loai: "NHAC_THIEUGIO" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false;
            $k.html("<section class='chc-the'><h3><i class='fas fa-user-clock'></i>Nhắc thiếu giờ công tiêu chuẩn</h3>" +
                "<p class='chc-ghi'>Giờ công = giờ chi tiết công việc đã hoàn thành (không OT) + fix + test — cùng công thức «Thống kê giờ công» / Sổ lương; chuẩn tính ngày thứ 2–6, trừ lễ, phép đã duyệt, làm từ xa / công tác đã duyệt. Chỉ người thuộc diện trả lương có chấm công gần đây; người trong danh sách «không nhắc» ở trên được bỏ qua. Nhắc vào chuông khi đăng nhập (mỗi mục một lần).</p>" +
                "<div class='chc-dong'>" + B.map(function (q) { return "<label><input type='checkbox' data-tg='" + q[0] + "'" + (cfg[q[0]] !== false ? " checked" : "") + "> " + E(q[1]) + "</label>"; }).join("") + "</div>" +
                "<div class='chc-dong'>" + O.map(function (q) { var v = cfg[q[0]] == null ? q[2] : cfg[q[0]]; return "<label>" + E(q[1]) + " <input type='number' class='chc-gio' data-tg='" + q[0] + "' step='" + q[3] + "' min='" + q[4] + "' max='" + q[5] + "' value='" + E(v) + "' style='width:110px'></label>"; }).join("") + "</div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                "<button type='button' class='chc-luu' data-sb-thieugio='quanly' style='margin-left:auto'><i class='fas fa-users-cog'></i> Xem ai thiếu</button>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-tg'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-tg", function () {
            var g = { LoaiTru: cfg.LoaiTru || [] };
            B.forEach(function (q) { g[q[0]] = $k.find("[data-tg=" + q[0] + "]").prop("checked"); });
            O.forEach(function (q) { var v = parseFloat($k.find("[data-tg=" + q[0] + "]").val()); g[q[0]] = isNaN(v) ? q[2] : Math.min(q[5], Math.max(q[4], v)); });
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "NHAC_THIEUGIO", Json: JSON.stringify(g) }).then(function () { cfg = g; if (window.showSuccessNotify) showSuccessNotify("Đã lưu cấu hình nhắc thiếu giờ công."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    /* [10/12/2026] TRẦN KHẤU TRỪ TRUY THU CUỐI NĂM (khoá TRUYTHU_CUOINAM.TranKhauTruPhanTram, mặc định 90) — sp_HR_TruyThu_CuoiNam KHAUTRU:
       còn nợ sau khi trừ thưởng cuối năm ghi «Khấu trừ khác» kỳ lương chưa duyệt / chưa chi, mỗi người tối đa trần % thực lĩnh kỳ đó. */
    function moTruyThu($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        api("doc", { Loai: "TRUYTHU_CUOINAM" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false, t = cfg.TranKhauTruPhanTram == null ? 90 : cfg.TranKhauTruPhanTram;
            $k.html("<section class='chc-the'><h3><i class='fas fa-bell'></i>Nhắc nhở chấm công — trần khấu trừ + khuyến khích chuyên cần</h3>" +
                "<p class='chc-ghi'>Nhắc nhở (ngày V bị trừ KPI ở tháng đã chi) thu theo thứ tự: trừ vào thưởng cuối năm khi chốt, còn nợ thì khấu trừ vào ô «Khấu trừ khác» kỳ lương chưa duyệt / chưa chi (Sổ lương › Nhắc nhở › Khấu trừ kỳ lương). Mỗi kỳ trừ tối đa tỷ lệ này của thực lĩnh từng người. Mặc định 90%.</p>" +
                "<div class='chc-dong'><label>Trần mỗi kỳ (% thực lĩnh) <input type='number' class='chc-gio' data-tt='Tran' min='1' max='100' step='1' value='" + E(t) + "'></label></div>" +
                // 10/12 bản 7: khuyến khích chuyên cần (sp_HR_TruyThu_CuoiNam GOIY + sp_THUONGNAM_Tinh)
                "<p class='chc-ghi'><b>Khuyến khích chuyên cần</b> — áp dụng khi kế toán bấm «Lập đề xuất» lần sau.</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-tt='LanDau'" + (cfg.LanDauChiNhac !== false ? " checked" : "") + "> Tháng đầu tiên có ngày vắng chỉ nhắc</label></div>" +
                "<div class='chc-dong'><label>Miễn ngày vắng đầu năm <input type='number' class='chc-gio' data-tt='Mien' min='0' max='60' step='1' value='" + E(cfg.MienNgayDauNam != null ? cfg.MienNgayDauNam : 3) + "'></label></div>" +
                "<div class='chc-dong'><label>Mỗi tháng sau chấm công đầy đủ giảm (%) <input type='number' class='chc-gio' data-tt='Giam' min='0' max='100' step='5' value='" + E(cfg.TienBoGiamPhanTram != null ? cfg.TienBoGiamPhanTram : 50) + "'></label></div>" +
                "<div class='chc-dong'><label>Xét thưởng chuyên cần khi có ít nhất (tháng) <input type='number' class='chc-gio' data-tt='MinThang' min='1' max='12' step='1' value='" + E(cfg.ChuyenCanSoThangToiThieu || 6) + "'></label></div>" +
                "<p class='chc-ghi'>Thưởng chuyên cần cả năm: <b>" + (Number(cfg.ThuongChuyenCan) > 0 ? kendo.toString(Number(cfg.ThuongChuyenCan), "n0") + " đ" : "chưa bật") + "</b> — chỉ ceo đặt ở Sổ lương › Nhắc nhở › Cấu hình.</p>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-tt'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-tt", function () {
            var v = parseFloat($k.find("[data-tt=Tran]").val());
            if (!(v > 0 && v <= 100)) { if (window.showErrorNotify) showErrorNotify("Trần phải từ 1 đến 100%."); return; }
            var mi = parseInt($k.find("[data-tt=Mien]").val(), 10), gi = parseFloat($k.find("[data-tt=Giam]").val()), mt = parseInt($k.find("[data-tt=MinThang]").val(), 10);
            if (!(mi >= 0 && mi <= 60) || !(gi >= 0 && gi <= 100) || !(mt >= 1 && mt <= 12)) { if (window.showErrorNotify) showErrorNotify("Miễn 0–60 ngày, giảm 0–100%, số tháng 1–12."); return; }
            var g = cfg; g.TranKhauTruPhanTram = v; g.LanDauChiNhac = $k.find("[data-tt=LanDau]").prop("checked"); g.MienNgayDauNam = mi; g.TienBoGiamPhanTram = gi; g.ChuyenCanSoThangToiThieu = mt;
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "TRUYTHU_CUOINAM", Json: JSON.stringify(g) }).then(function () { if (window.showSuccessNotify) showSuccessNotify("Đã lưu cấu hình nhắc nhở chấm công."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    /* [07/12/2026] Hạn chốt bảng chấm công + OT tháng (khoá CC_HAN_CHOT) — luồng Người quản lý chấm công mục 4.
       Chốt (Kế toán duyệt / ceo chốt ở Bảng công tháng) sau hết ngày HanNgay tháng sau → giờ OT tháng đó dồn sang kỳ lương tháng sau
       (sp_HR_SOLUONG_GioCong + fn_HR_CongThang_ChotTre); lương theo ngày công và phụ cấp giữ nguyên. */
    /* [12/12/2026] Đánh giá / góp ý chức năng (khoá DANHGIA_CHUCNANG) — DOCUMENTS/HeThong/danhgia_chucnang_12-12.sql.
       Bat = cho người dùng gửi; SoLanNgay = số lần gửi tối đa / người / ngày (chống spam, 0 = không giới hạn); SoAnh = ảnh tối đa mỗi lần (1–5). */
    /* [12/12/2026] Nhắc bổ sung — Thống nhất thiết kế Đợt 3 (khoá NHAC_BOSUNG) — DOCUMENTS/HeThong/nhac_bosung_dot3_12-12.sql.
       Mỗi loại một khối {Bat, số…}; thiếu khoá = bật với số mặc định. Job NhacVanHanh 30′ gửi chuông từ GioGui giờ, chống trùng mỗi ngày / tuần. */
    function moNhacBoSung($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        var LOAI = [
            ["ChoDuyet", "Đơn / phiếu chờ duyệt quá hạn", "người duyệt mỗi ngày → quản lý trực tiếp → CEO", [["SauGio", "sau", "giờ", 24], ["LenQuanLyNgay", "báo quản lý sau", "ngày", 3], ["LenCeoNgay", "báo CEO sau", "ngày", 7]]],
            ["HanDuAn", "Hạn dự án", "chủ trì; còn N ngày / hết hạn hôm nay (đã quá hạn: dòng dưới; tắt dòng dưới thì gộp tuần → CEO như cũ)", [["TruocNgay", "trước", "ngày", 7], ["LenCeoNgay", "báo CEO khi quá", "ngày", 7]]],
            // [12/12/2026] dự án quá hạn / thiếu thông tin — DOCUMENTS/DuAn/nhac_quahan_thieutt_baocaotuan_12-12.sql
            ["QuaHanThieuTT", "Dự án quá hạn / thiếu thông tin", "mỗi ngày đến khi gia hạn / kết thúc / bổ sung đủ: quá hạn → người có thẩm quyền, thiếu thông tin → chủ trì; bấm mở thẳng popup cập nhật", [["GopTu", "gộp một tin khi từ", "dự án", 4], ["LenCeoNgay", "báo CEO khi quá", "ngày", 7]]],
            // [15/12/2026] hạn công việc trong kế hoạch dự án — DOCUMENTS/DuAn/duan_khth_nhachan_15-12.sql
            ["HanViecKH", "Hạn công việc trong kế hoạch dự án", "người phụ trách: bắt đầu ngày mai / sắp đến hạn / quá hạn, một chuông gộp mỗi ngày làm việc; quá lâu → chủ trì", [["TruocNgay", "trước", "ngày", 2], ["LenChuTriNgay", "báo chủ trì khi quá", "ngày", 3]]],
            ["BaoCaoTuan", "Báo cáo tuần chưa gửi", "theo lịch nhắc báo cáo tuần sẵn có, hiện ở cửa sổ nhắc góc dưới phải; tự tắt khi gửi báo cáo", []],
            // [15/12/2026] DOCUMENTS/NhanSu/DiemThang/hieusuat_nhac_haichieu_15-12.sql
            ["HieuSuat", "Kết quả & hiệu suất hằng tuần", "nhân viên nhận kết quả của mình; lãnh đạo nhận tóm tắt những người mình quản lý", [["Thu", "gửi từ thứ", "(2–6)", 4], ["GiamDiem", "nêu tên khi điểm tăng / giảm từ", "điểm", 10]]],
            ["HopDong", "Hợp đồng lao động / thử việc sắp hết hạn", "nhân sự + CEO + quản lý trực tiếp", [["TruocNgay", "trước", "ngày (và 7, 0)", 30], ["ThuViecNgay", "thử việc dài", "ngày", 60]]],
            ["CongNo", "Công nợ phải thu quá hạn", "tài chính + chủ trì, lặp mỗi tuần", []],
            ["VanBan", "Văn bản chuyển đến chưa xử lý", "người nhận → người chuyển", [["SauNgay", "sau", "ngày", 3]]],
            ["CoHoi", "Cơ hội / báo giá", "người phụ trách", [["TruocNgay", "trước", "ngày", 3]]],
            ["ChungTu", "Phiếu đã chi chưa có chứng từ", "người đề nghị, gộp tuần", [["SauNgay", "sau", "ngày", 7]]],
            ["ThanhPhan", "Dự án thiếu chủ trì / quản lý chấm công", "chủ trì + CEO, gộp tuần", [["SauNgay", "dự án tạo quá", "ngày", 3]]]
        ];
        api("doc", { Loai: "NHAC_BOSUNG" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false;
            var dong = LOAI.map(function (l) {
                var c = cfg[l[0]] || {};
                return "<div class='chc-dong' data-nbs='" + l[0] + "'><label><input type='checkbox' data-k='Bat'" + (c.Bat !== false ? " checked" : "") + "> <b>" + E(l[1]) + "</b> <small>(" + E(l[2]) + ")</small></label>" +
                    l[3].map(function (s) {
                        return "<label>" + E(s[1]) + " <input type='number' class='chc-gio' data-k='" + s[0] + "' min='0' max='365' step='1' value='" + E(c[s[0]] == null ? s[3] : c[s[0]]) + "' style='width:80px'> " + E(s[2]) + "</label>";
                    }).join("") + "</div>";
            }).join("");
            $k.html("<section class='chc-the'><h3><i class='fas fa-bell'></i>Nhắc bổ sung</h3>" +
                "<p class='chc-ghi'>Chuông tự gửi từ <input type='number' class='chc-gio' data-nbs-gio min='0' max='23' step='1' value='" + E(cfg.GioGui == null ? 8 : cfg.GioGui) + "' style='width:70px'> giờ, mỗi người một chuông gộp, không gửi lặp; bấm chuông mở thẳng màn xử lý. Bỏ chọn để tắt từng loại.</p>" +
                dong +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-nbs'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-nbs", function () {
            var g = $.extend(true, {}, cfg), gio = parseInt($k.find("[data-nbs-gio]").val(), 10);
            g.GioGui = isNaN(gio) ? 8 : Math.min(23, Math.max(0, gio));
            $k.find("[data-nbs]").each(function () {
                var ten = $(this).attr("data-nbs"), c = $.extend({}, g[ten] || {});
                $(this).find("input[data-k]").each(function () {
                    var k = $(this).attr("data-k");
                    if (k === "Bat") c.Bat = $(this).prop("checked");
                    else { var v = parseInt($(this).val(), 10); if (!isNaN(v)) c[k] = Math.min(365, Math.max(0, v)); }
                });
                g[ten] = c;
            });
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "NHAC_BOSUNG", Json: JSON.stringify(g) }).then(function () { cfg = g; if (window.showSuccessNotify) showSuccessNotify("Đã lưu cấu hình nhắc bổ sung."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    /* [15/12/2026] Cảnh báo dự án tiến độ · chi phí · dòng tiền (khoá DUAN_CANHBAO) — DOCUMENTS/DuAn/duan_canhbao_tiendo_taichinh_15-12.sql.
       Bat = gửi bản tin chuông mỗi ngày làm việc (job NhacVanHanh, từ GioGui giờ; không gửi T7 / CN / ngày lễ); ngưỡng dùng chung cho dải cảnh báo khi giao việc + bản tin.
       Người nhận theo chức năng «Cảnh báo dự án · Tiến độ / Chi phí / Dòng tiền» ở Phân quyền. Thiếu khoá = mặc định trong SP. */
    function moCanhBaoDA($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        var SO = [["GioGui", "Gửi bản tin từ", "giờ", 8, 0, 23], ["NguongTre", "Báo «dự báo trễ» khi thời gian đã qua hơn tiến độ", "điểm %", 20, 1, 100],
                  ["ViecQuaHanDo", "Tô đỏ dự án khi số việc quá hạn từ", "việc", 10, 1, 999], ["NguongUngVon", "Báo «ứng vốn» khi chi vượt đã thu từ", "triệu đồng", 100, 1, 100000]];
        api("doc", { Loai: "DUAN_CANHBAO" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false;
            var gt = function (s) { var v = cfg[s[0]]; if (v == null) return s[3]; return s[0] === "NguongUngVon" ? Math.round(v / 1e6) : v; };
            $k.html("<section class='chc-the'><h3><i class='fas fa-exclamation-triangle'></i>Cảnh báo dự án — tiến độ · chi phí · dòng tiền</h3>" +
                "<p class='chc-ghi'>Dải cảnh báo hiện khi giao / sửa việc của dự án (không chặn lưu). Bản tin chuông gửi mỗi ngày làm việc tới người có chức năng «Cảnh báo dự án · Tiến độ / Chi phí / Dòng tiền» (chỉnh người nhận ở Phân quyền). Công nợ quá hạn và việc trễ luôn xếp đầu.</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-cbda-bat" + (cfg.Bat !== false ? " checked" : "") + "> <b>Gửi bản tin chuông mỗi ngày</b> <small>(không gửi Thứ Bảy, Chủ nhật, ngày lễ)</small></label></div>" +
                SO.map(function (s) {
                    return "<div class='chc-dong'><label>" + E(s[1]) + " <input type='number' class='chc-gio' data-cbda='" + s[0] + "' min='" + s[4] + "' max='" + s[5] + "' step='1' value='" + E(gt(s)) + "' style='width:90px'> " + E(s[2]) + "</label></div>";
                }).join("") +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "Đang dùng mặc định") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-cbda'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-cbda", function () {
            var g = $.extend(true, {}, cfg);
            g.Bat = $k.find("[data-cbda-bat]").prop("checked");
            SO.forEach(function (s) {
                var v = parseInt($k.find("[data-cbda='" + s[0] + "']").val(), 10);
                if (isNaN(v)) return;
                v = Math.min(s[5], Math.max(s[4], v));
                g[s[0]] = s[0] === "NguongUngVon" ? v * 1e6 : v;
            });
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "DUAN_CANHBAO", Json: JSON.stringify(g) }).then(function () { cfg = g; if (window.showSuccessNotify) showSuccessNotify("Đã lưu cấu hình cảnh báo dự án."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    /* [12/12/2026] Thông báo cho người có thẩm quyền dự án (khoá DUAN_TB_THAMQUYEN) — DOCUMENTS/ChamCong/ChamNhanh/thongbao_thamquyen_duan_12-12.sql.
       Người nhận: chủ trì · quản lý chấm công đúng dự án (cả uỷ quyền còn hạn) · phụ trách chính ★ · đối tác có tài khoản. Mỗi người tự đổi cách nhận (sb-tb-duan.js). */
    function moTbThamQuyen($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        var CD = [["TOMTAT", "Chỉ tóm tắt"], ["DAYDU", "Đầy đủ"], ["XULY", "Chỉ việc cần xử lý"], ["TAT", "Tắt"]];
        api("doc", { Loai: "DUAN_TB_THAMQUYEN" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false, so = function (k, md) { return E(cfg[k] == null ? md : cfg[k]); };
            $k.html("<section class='chc-the'><h3><i class='fas fa-bell'></i>Thông báo cho người có thẩm quyền dự án</h3>" +
                "<p class='chc-ghi'>Chủ trì, người quản lý chấm công đúng dự án (cả người được uỷ quyền còn hạn), người phụ trách chính ★ và đối tác có tài khoản được báo khi có người điểm danh, chấm vào / ra, " +
                "xin đăng ký tham gia, báo sản lượng, được duyệt / trả lại, nhập sản lượng. Việc cần xử lý (đăng ký, tự khai chờ duyệt, việc phát sinh, lượt chấm gắn cờ) báo ngay; " +
                "còn lại gộp thành MỘT tin tóm tắt mỗi dự án mỗi ngày, tự cập nhật số mỗi 30 phút, không bật lên. Không báo việc do chính người nhận làm. " +
                "Mỗi người tự đổi cách nhận ở chuông › «Thông báo dự án của tôi».</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-tbq='Bat'" + (cfg.Bat !== false ? " checked" : "") + "> Bật thông báo người có thẩm quyền dự án</label>" +
                "<label><input type='checkbox' data-tbq='TomTat'" + (cfg.TomTat !== false ? " checked" : "") + "> Gửi tin tóm tắt hằng ngày</label>" +
                "<label><input type='checkbox' data-tbq='NvCongTyGopTomTat'" + (cfg.NvCongTyGopTomTat !== false ? " checked" : "") + "> Nhân viên công ty quét mã tại dự án: người quản lý dự án xem trong tóm tắt (trưởng phòng vẫn nhận từng lượt)</label></div>" +
                "<div class='chc-dong'><label>Cập nhật tóm tắt từ <input type='number' class='chc-gio' data-tbq-so='TuGio' min='0' max='23' step='1' value='" + so("TuGio", 6) + "' style='width:70px'> giờ</label>" +
                "<label>đến <input type='number' class='chc-gio' data-tbq-so='DenGio' min='1' max='24' step='1' value='" + so("DenGio", 22) + "' style='width:70px'> giờ</label>" +
                "<label>Đối tác mặc định <select data-tbq-md style='height:36px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 8px'>" +
                CD.map(function (c) { return "<option value='" + c[0] + "'" + ((cfg.MacDinhDoiTac || "TOMTAT") === c[0] ? " selected" : "") + ">" + c[1] + "</option>"; }).join("") + "</select></label></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-tbq'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input,select").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-tbq", function () {
            var g = $.extend(true, {}, cfg);
            $k.find("[data-tbq]").each(function () { g[$(this).attr("data-tbq")] = $(this).prop("checked"); });
            $k.find("[data-tbq-so]").each(function () { var v = parseInt($(this).val(), 10); if (!isNaN(v)) g[$(this).attr("data-tbq-so")] = Math.min(24, Math.max(0, v)); });
            if ((g.DenGio || 22) <= (g.TuGio || 0)) return window.showErrorNotify && showErrorNotify("Giờ kết thúc phải sau giờ bắt đầu.");
            g.MacDinhDoiTac = $k.find("[data-tbq-md]").val() || "TOMTAT";
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "DUAN_TB_THAMQUYEN", Json: JSON.stringify(g) }).then(function () { cfg = g; if (window.showSuccessNotify) showSuccessNotify("Đã lưu cấu hình thông báo người có thẩm quyền dự án."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    /* [12/12/2026] Thông báo sự kiện nhân viên (khoá NHAC_SUKIEN_NV) — DOCUMENTS/HeThong/nhac_sukien_nhanvien_12-12.sql, job NhacVanHanh 30′.
       Cá nhân: người được giao / người duyệt nhận chuông riêng + link sâu. Lãnh đạo phòng (fn_QCV_NguoiDuyetMacDinh) + người duyệt HT + chủ trì: tóm tắt / ngày
       (ChiTomTat) hoặc từng sự kiện. Thiếu khoá = bật. */
    function moSuKienNV($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        var NHOM = [
            ["CaNhan", "Người được giao / người duyệt — chuông riêng, mở thẳng việc / phiếu", [["CongViec", "Việc người khác giao cho mình"], ["ChoDuyetHT", "Việc chờ mình duyệt hoàn thành"], ["TaiChinh", "Đề xuất mua hàng chờ mình duyệt (tạm ứng / thanh toán tạm ứng / đề nghị thanh toán: thẻ «Duyệt phiếu tài chính»)"], ["Don", "Đơn nghỉ phép / nghỉ bù, làm việc tại nhà, bổ sung – giải trình công chờ mình duyệt"]]],
            ["LanhDao", "Lãnh đạo phòng + người quản lý (người duyệt hoàn thành, chủ trì dự án)", [["CongViec", "Việc mới (tự đăng ký / được giao)"], ["ChuyenViec", "Việc được chuyển xử lý"], ["TaiChinh", "Phiếu tài chính"], ["Don", "Đơn xin"]]],
            ["QuanLy", "Ngoài lãnh đạo phòng, báo thêm cho", [["NguoiDuyetHT", "Người duyệt hoàn thành của việc"], ["ChuTri", "Chủ trì dự án"], ["BoCeo", "Bỏ qua khi chủ trì là CEO"]]]
        ];
        api("doc", { Loai: "NHAC_SUKIEN_NV" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false, ld = cfg.LanhDao || {};
            var khoi = NHOM.map(function (n) {
                var c = cfg[n[0]] || {};
                return "<div class='chc-dong chc-dong-doc' data-sknv='" + n[0] + "'>" + (n[0] !== "QuanLy" ? "<label><input type='checkbox' data-k='Bat'" + (c.Bat !== false ? " checked" : "") + "> <b>" + E(n[1]) + "</b></label>" : "<span class='chc-nhan'>" + E(n[1]) + "</span>") +
                    "<div class='chc-dong' style='padding-left:22px'>" + n[2].map(function (x) { return "<label><input type='checkbox' data-k='" + x[0] + "'" + (c[x[0]] !== false ? " checked" : "") + "> " + E(x[1]) + "</label>"; }).join("") + "</div></div>";
            }).join("");
            $k.html("<section class='chc-the'><h3><i class='fas fa-user-tie'></i>Thông báo sự kiện nhân viên</h3>" +
                "<p class='chc-ghi'>Nhân viên công ty đăng ký / được giao việc, gửi phiếu tài chính hoặc đơn xin → chuông cho người được giao, người duyệt và lãnh đạo phòng (quản lý trực tiếp → trưởng phòng). Không gửi cho chính người thao tác; một người chỉ nhận một chuông cho mỗi sự kiện. Việc chuyển xử lý (AssignTo), bình luận @nhắc, xin quyền, đổi ca đã có thông báo riêng nên không gửi lại.</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-sknv-bat" + (cfg.Bat !== false ? " checked" : "") + "> <b>Bật</b></label>" +
                "<label><input type='checkbox' data-sknv-tt" + (ld.ChiTomTat !== false ? " checked" : "") + "> Lãnh đạo / quản lý chỉ nhận tóm tắt (một chuông mỗi ngày, tự cập nhật số)</label></div>" +
                khoi +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-sknv'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-sknv", function () {
            var g = $.extend(true, {}, cfg);
            g.Bat = $k.find("[data-sknv-bat]").prop("checked");
            $k.find("[data-sknv]").each(function () {
                var ten = $(this).attr("data-sknv"), c = $.extend({}, g[ten] || {});
                $(this).find("input[data-k]").each(function () { c[$(this).attr("data-k")] = $(this).prop("checked"); });
                g[ten] = c;
            });
            g.LanhDao = $.extend({}, g.LanhDao || {}, { ChiTomTat: $k.find("[data-sknv-tt]").prop("checked") });
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "NHAC_SUKIEN_NV", Json: JSON.stringify(g) }).then(function () { cfg = g; if (window.showSuccessNotify) showSuccessNotify("Đã lưu cấu hình thông báo sự kiện nhân viên."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    /* [14/12/2026] Duyệt phiếu tài chính 4 bước — thông báo & nhắc (khoá TC_DUYET_NHAC) — DOCUMENTS/TaiChinh/tc_duyetphieu_thongbao_14-12.sql.
       Báo ngay khi phiếu tới tay ai / bị trả lại / từ chối / duyệt chi xong; nhắc lại người đang giữ mỗi NhacLaiGio giờ trong giờ làm;
       leo thang quản lý trực tiếp / ceo. Tin đi qua chuông + Telegram + Zalo (loại TAICHINH). Thiếu khoá = bật. */
    function moTcDuyet($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        var SO = [["NhacLaiGio", "Nhắc lại người đang giữ phiếu mỗi", "giờ", 4, 1, 48], ["GioTu", "Chỉ nhắc từ", "giờ", 8, 0, 23], ["GioDen", "đến", "giờ", 18, 1, 24],
                  ["LenQuanLyNgay", "Báo quản lý trực tiếp người giữ khi chờ quá", "ngày", 2, 1, 30], ["LenCeoNgay", "Báo CEO khi chờ quá", "ngày", 4, 1, 60]];
        var CO = [["BaoNgay", "Báo ngay mỗi bước: phiếu tới tay ai thì người đó nhận tin; trả lại / từ chối báo người lập kèm lý do; duyệt chi xong báo người lập + kế toán chi tiền"],
                  ["BaoNguoiLap", "Người lập nhận tin mỗi khi phiếu qua một bước"],
                  ["NhacTraLai", "Nhắc người lập hằng ngày khi phiếu bị trả lại chưa gửi lại"],
                  ["DuyetLienTiep", "Duyệt liền bước: người giữ liền hai bước trở lên (chính họ hoặc được uỷ quyền, ví dụ vừa là Trưởng phòng vừa là Kế toán) bấm Duyệt một lần là xong các bước đó — lịch sử vẫn ghi từng bước"]];   // 14/12 chiều
        api("doc", { Loai: "TC_DUYET_NHAC" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false;
            $k.html("<section class='chc-the'><h3><i class='fas fa-file-invoice-dollar'></i>Duyệt phiếu tài chính: thông báo &amp; nhắc</h3>" +
                "<p class='chc-ghi'>Tạm ứng, thanh toán tạm ứng, đề nghị thanh toán theo luồng Người lập → Trưởng phòng → Kế toán → CEO duyệt chi " +
                "(người từng bước ở <a href='/QuyTrinhXuLyPhieuTaiChinh'>Quy trình xử lý phiếu tài chính</a>). Tin gửi qua chuông, Telegram và Zalo (khi đã bật ở thẻ Telegram / Zalo bên dưới), mở thẳng phiếu. " +
                "Nhắc lại gộp thành một tin cho mỗi người; không nhắc Chủ nhật.</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-tcd-co='Bat'" + (cfg.Bat !== false ? " checked" : "") + "> <b>Bật</b></label></div>" +
                "<div class='chc-dong chc-dong-doc'>" + CO.map(function (x) { return "<label><input type='checkbox' data-tcd-co='" + x[0] + "'" + (cfg[x[0]] !== false ? " checked" : "") + "> " + E(x[1]) + "</label>"; }).join("") + "</div>" +
                "<div class='chc-dong'>" + SO.map(function (x) {
                    return "<label>" + E(x[1]) + " <input type='number' class='chc-gio' data-tcd-so='" + x[0] + "' min='" + x[4] + "' max='" + x[5] + "' step='1' value='" + E(cfg[x[0]] == null ? x[3] : cfg[x[0]]) + "' style='width:80px'> " + E(x[2]) + "</label>";
                }).join("") + "</div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-tcd'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-tcd", function () {
            var g = $.extend(true, {}, cfg), loi = null;
            $k.find("[data-tcd-co]").each(function () { g[$(this).attr("data-tcd-co")] = $(this).prop("checked"); });
            $k.find("[data-tcd-so]").each(function () {
                var v = parseInt($(this).val(), 10), mn = +$(this).attr("min"), mx = +$(this).attr("max");
                if (isNaN(v) || v < mn || v > mx) loi = loi || ("Giá trị phải từ " + mn + " đến " + mx + ".");
                g[$(this).attr("data-tcd-so")] = v;
            });
            if (!loi && g.GioDen <= g.GioTu) loi = "Giờ kết thúc phải sau giờ bắt đầu.";
            if (!loi && g.LenCeoNgay < g.LenQuanLyNgay) loi = "Số ngày báo CEO không nhỏ hơn số ngày báo quản lý trực tiếp.";
            if (loi) { if (window.showErrorNotify) showErrorNotify(loi); return; }
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "TC_DUYET_NHAC", Json: JSON.stringify(g) }).then(function () { cfg = g; if (window.showSuccessNotify) showSuccessNotify("Đã lưu cấu hình thông báo duyệt phiếu tài chính."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    function moDanhGia($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        api("doc", { Loai: "DANHGIA_CHUCNANG" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false;
            $k.html("<section class='chc-the'><h3><i class='fas fa-star-half-alt'></i>Đánh giá / góp ý chức năng</h3>" +
                "<p class='chc-ghi'>Người dùng bấm «Đánh giá / Góp ý» ở màn bất kỳ (footer, menu tài khoản, Ctrl+K) → gửi về admin và người được cấp quyền «Đánh giá &amp; góp ý chức năng» " +
                "(<a href='/CauHinhHeThong/DanhGiaChucNang'>màn quản lý</a>). Giới hạn số lần gửi mỗi ngày để tránh gửi tràn.</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-dgc='Bat'" + (cfg.Bat !== false ? " checked" : "") + "> Cho phép gửi góp ý</label>" +
                "<label>Tối đa <input type='number' class='chc-gio' data-dgc='SoLanNgay' min='0' max='100' step='1' value='" + E(cfg.SoLanNgay == null ? 10 : cfg.SoLanNgay) + "' style='width:80px'> lần / người / ngày <small>(0 = không giới hạn)</small></label>" +
                "<label>Ảnh mỗi lần <input type='number' class='chc-gio' data-dgc='SoAnh' min='0' max='5' step='1' value='" + E(cfg.SoAnh == null ? 3 : cfg.SoAnh) + "' style='width:80px'></label></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-dgc'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-dgc", function () {
            var n = parseInt($k.find("[data-dgc=SoLanNgay]").val(), 10), a = parseInt($k.find("[data-dgc=SoAnh]").val(), 10);
            var g = $.extend({}, cfg, { Bat: $k.find("[data-dgc=Bat]").prop("checked"), SoLanNgay: isNaN(n) ? 10 : Math.min(100, Math.max(0, n)), SoAnh: isNaN(a) ? 3 : Math.min(5, Math.max(0, a)) });
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "DANHGIA_CHUCNANG", Json: JSON.stringify(g) }).then(function () { cfg = g; if (window.showSuccessNotify) showSuccessNotify("Đã lưu cấu hình góp ý chức năng."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    function moHanChot($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        api("doc", { Loai: "CC_HAN_CHOT" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false;
            $k.html("<section class='chc-the'><h3><i class='fas fa-calendar-check'></i>Hạn chốt bảng chấm công &amp; OT tháng</h3>" +
                "<p class='chc-ghi'>Bảng công tháng phải được Kế toán duyệt (hoặc CEO chốt) trước hạn. Chốt sau hạn hoặc quá hạn chưa chốt: tháng đó <b>chỉ tính lương cơ bản</b> — lương theo ngày công và phụ cấp giữ nguyên, " +
                "<b>giờ OT dồn sang kỳ lương tháng sau</b> (Sổ lương › Thống kê giờ công / làm thêm giờ ghi rõ). Tháng lương đã duyệt / đã chi giữ nguyên số.</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-hc='Bat'" + (cfg.Bat !== false ? " checked" : "") + "> Áp dụng hạn chốt</label>" +
                "<label>Hạn: hết ngày <input type='number' class='chc-gio' data-hc='HanNgay' min='1' max='28' step='1' value='" + E(cfg.HanNgay || 1) + "' style='width:80px'> của tháng sau</label>" +
                "<label>Áp dụng từ kỳ công <input type='month' class='chc-gio' data-hc='TuThang' value='" + E(cfg.TuThang || "2026-12") + "'></label></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-hc'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-hc", function () {
            var n = parseInt($k.find("[data-hc=HanNgay]").val(), 10), tu = $k.find("[data-hc=TuThang]").val();
            var g = { Bat: $k.find("[data-hc=Bat]").prop("checked"), HanNgay: isNaN(n) ? 1 : Math.min(28, Math.max(1, n)), TuThang: /^\d{4}-\d{2}$/.test(tu || "") ? tu : (cfg.TuThang || "2026-12") };
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "CC_HAN_CHOT", Json: JSON.stringify(g) }).then(function () { cfg = g; if (window.showSuccessNotify) showSuccessNotify("Đã lưu hạn chốt bảng chấm công."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    /* [12/12/2026] DÙNG CHUNG ĐIỆN THOẠI khi chấm công QR (khoá CL_DUNGCHUNG_MAY) — DOCUMENTS/ChamCong/ChamNhanh/DungChungMay/dungchungmay_chamcong_qr_12-12.sql.
       Bật (mặc định): nhiều người lao động chấm / khai trên một máy, trang quét cảnh báo vàng + «Vẫn tiếp tục», nhật ký «Dùng chung máy», nhãn ở màn duyệt.
       Tắt: máy vừa dùng cho người khác trong 12 giờ thì chặn chấm công như trước. Không ảnh hưởng xác minh SĐT + CCCD, hạn mã QR, GPS, ảnh. */
    /* [12/12/2026 tối] MÀU GIAO DIỆN NGÀY LỄ (khoá THEME_NGAYLE {Truoc, Sau}, mặc định 15 / 5): chủ dự án «trong vòng cách đó 15 ngày và sau 5 ngày
       thì giao diện tự động đổi theo sự kiện này. Ngay ngày sự kiện thì chọn cả ngày. Số ngày này được admin cấu hình». Máy chủ FE tính
       (Common.ThemeNgayLe) — khoá dùng chung toàn hệ thống nên gọi thẳng, không kèm đơn vị đang chọn ở thanh «Áp dụng cho». */
    function moNgayLe($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        function goi(id, d) { return $.ajax({ url: "/CauHinhHeThong/ChungApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d), dataType: "json", global: false }).then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); }); }
        function so(v, md) { var n = parseInt(v, 10); return isNaN(n) ? md : Math.min(45, Math.max(0, n)); }
        function giay(v) { var n = parseInt(v, 10); return isNaN(n) ? 15 : Math.min(120, Math.max(3, n)); }
        function ve(meta) {
            var sua = o && o.sua !== false, t = so(cfg.Truoc, 15), s = so(cfg.Sau, 5), gy = giay(cfg.Giay);
            $k.html("<section class='chc-the'><h3><i class='fas fa-gifts'></i>Màu giao diện ngày lễ</h3>" +
                "<p class='chc-ghi'>Vào dịp Tết Nguyên Đán, Tết Dương lịch, Giáng sinh, Giỗ Tổ, 30/4 – 1/5, 2/9, Trung thu, 8/3, 20/10, 20/11 giao diện mọi người <b>tự đổi sang màu của dịp lễ</b>: <b>đúng ngày lễ</b> hiện cả ngày; những ngày trước / sau ngày lễ chỉ hiện <b>một lát</b> ở lần mở đầu tiên trong ngày rồi nhạt dần về màu người dùng đã chọn; hết dịp trở về bình thường. " +
                "Hai dịp gần nhau thì dịp gần hôm nay hơn được chọn. Mỗi người vẫn tắt được ở menu tài khoản › Giao diện › «Ngày lễ». Áp dụng chung cho mọi đơn vị.</p>" +
                "<div class='chc-dong'><label>Bắt đầu trước ngày lễ <input type='number' class='chc-gio' data-nl='Truoc' min='0' max='45' step='1' value='" + t + "' style='width:80px'> ngày</label>" +
                "<label>Kéo dài sau ngày lễ <input type='number' class='chc-gio' data-nl='Sau' min='0' max='45' step='1' value='" + s + "' style='width:80px'> ngày</label>" +
                "<label>Ngày trước / sau hiện trong <input type='number' class='chc-gio' data-nl='Giay' min='3' max='120' step='1' value='" + gy + "' style='width:80px'> giây mỗi ngày</label></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta && meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "Đang dùng mặc định: trước 15 ngày, sau 5 ngày, hiện 15 giây.") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-nl'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }
        goi("doc", { Loai: "THEME_NGAYLE" }).then(function (d) {
            try { cfg = JSON.parse(((d && d.CauHinh) || {}).GiaTri || "{}") || {}; } catch (e) { cfg = {}; }
            ve((d && d.CauHinh) || {});
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-nl", function () {
            var g = $.extend({}, cfg, { Truoc: so($k.find("[data-nl=Truoc]").val(), 15), Sau: so($k.find("[data-nl=Sau]").val(), 5), Giay: giay($k.find("[data-nl=Giay]").val()) });
            var $b = $(this).prop("disabled", true);
            goi("luu", { Loai: "THEME_NGAYLE", Json: JSON.stringify(g) }).then(function (x) {
                cfg = g; $k.find("[data-nl=Truoc]").val(g.Truoc); $k.find("[data-nl=Sau]").val(g.Sau); $k.find("[data-nl=Giay]").val(g.Giay);
                if (window.showSuccessNotify) showSuccessNotify("Đã lưu: màu ngày lễ bật trước " + g.Truoc + " ngày, kéo dài sau " + g.Sau + " ngày, những ngày đó hiện " + g.Giay + " giây (áp dụng từ lần mở trang kế tiếp).");
                goi("doc", { Loai: "THEME_NGAYLE" }).then(function (d) { var m = (d && d.CauHinh) || {}; if (m.NguoiSua) $k.find(".chc-chan .chc-ghi").text("Sửa lần cuối: " + m.NguoiSua + " · " + kendo.toString(kendo.parseDate(m.NgaySua), "HH:mm dd/MM/yyyy")); });
            }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    function moDungChungMay($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        api("doc", { Loai: "CL_DUNGCHUNG_MAY" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}") || {}; } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false;
            $k.html("<section class='chc-the'><h3><i class='fas fa-mobile-alt'></i>Dùng chung điện thoại khi chấm công QR</h3>" +
                "<p class='chc-ghi'>Bật: nhiều người lao động thời vụ được chấm công và khai sản lượng trên <b>một điện thoại</b> (mỗi người xác nhận SĐT + 4 số cuối CCCD một lần, sau đó «Đổi người»). " +
                "Máy vừa dùng cho người khác trong 12 giờ → chỉ <b>cảnh báo</b> và ghi nhật ký «Dùng chung máy» (nhãn 👥 ở màn duyệt). Tắt: chặn như trước — mỗi người dùng điện thoại của mình.</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-dcm='Bat'" + (cfg.Bat !== false ? " checked" : "") + "> Cho dùng chung điện thoại</label>" +
                "<label>Đăng ký người mới tối đa <input type='number' class='chc-gio' data-dcm='DangKyMoiIPGio' min='1' max='500' step='1' value='" + E(String(cfg.DangKyMoiIPGio || 30)) + "' style='width:90px'> người / giờ trên cùng một điện thoại / mạng</label></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-dcm'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-dcm", function () {
            var nDk = parseInt($k.find("[data-dcm=DangKyMoiIPGio]").val(), 10);
            var g = $.extend({}, cfg, { Bat: $k.find("[data-dcm=Bat]").prop("checked"), DangKyMoiIPGio: isNaN(nDk) ? 30 : Math.min(500, Math.max(1, nDk)) });
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "CL_DUNGCHUNG_MAY", Json: JSON.stringify(g) }).then(function () { cfg = g; if (window.showSuccessNotify) showSuccessNotify(g.Bat ? "Đã cho dùng chung điện thoại khi chấm công." : "Đã chặn dùng chung điện thoại khi chấm công."); },
                function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    /* [14/12/2026] MIỄN ĐIỂM DANH / CHẤM CÔNG (khoá CC_MIEN_DIEMDANH {Bat, PhongBan[], TaiKhoan[]}) — DOCUMENTS/ChamCong/MienDiemDanh/.
       Người thuộc phòng ban được chọn (theo hồ sơ, tài khoản hoặc quan hệ làm việc ở đơn vị khác) hoặc được chọn riêng: không hiện ở «Hôm nay» /
       Điểm danh hôm nay / thống kê chấm công công ty, không bị nhắc chưa chấm, không trừ điểm thiếu chấm công. Bảng công tháng + lương không đổi. */
    function moMienDiemDanh($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {}, tk = [], pb = {}, ng = {}, tim = "", chiMien = true, sua = o && o.sua !== false;
        function khoa(x) { return String(x || "").toLowerCase(); }
        api("doc", { Loai: "CC_MIEN_DIEMDANH" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}") || {}; } catch (e) { cfg = {}; }
            (cfg.PhongBan || []).forEach(function (x) { pb[khoa(x)] = 1; }); (cfg.TaiKhoan || []).forEach(function (x) { ng[khoa(x)] = 1; });
            tk = d.TaiKhoan || []; var meta = d.CauHinh || {};
            tk.forEach(function (x) { x.MienKhac = !!x.Mien && !pb[khoa(x.PhongBanId)] && !ng[khoa(x.Id)]; });   // miễn qua phòng ban ở đơn vị khác (quan hệ làm việc)
            $k.html("<section class='chc-the'><h3><i class='fas fa-user-tie'></i>Miễn điểm danh / chấm công <small>— vd Ban Giám đốc</small></h3>" +
                "<p class='chc-ghi'>Người thuộc <b>phòng ban được chọn</b> (theo hồ sơ, tài khoản hoặc quan hệ làm việc ở đơn vị khác) hoặc <b>được chọn riêng</b>: không hiện ở «Hôm nay», «Điểm danh hôm nay» và thống kê chấm công công ty, " +
                "không bị nhắc chưa chấm công, không trừ điểm thiếu chấm công. Bảng công tháng và lương không đổi.</p>" +
                "<div class='chc-dong'><label><input type='checkbox' data-mdd='Bat'" + (cfg.Bat !== false ? " checked" : "") + "> Bật miễn điểm danh</label></div>" +
                "<div class='chc-lt'><div class='chc-lt-dau'><b>Phòng ban / người</b> <span class='chc-dem'></span><input type='search' class='chc-tim' placeholder='Tìm tên, tài khoản, phòng, đơn vị…' aria-label='Tìm tài khoản'>" +
                "<label class='chc-chi'><input type='checkbox' data-chi checked> Chỉ hiện đang miễn</label></div><div class='chc-ds'></div></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-mdd'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            veDs();
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        function mien(x) { return pb[khoa(x.PhongBanId)] || ng[khoa(x.Id)] || x.MienKhac; }   // MienKhac: máy chủ tính (quan hệ làm việc đơn vị khác)
        function veDs() {
            var q = chuan(tim), g = {}, thu = [];
            tk.forEach(function (x) {
                var kp = khoa(x.PhongBanId) || "-", nhan = (x.PhongBan || "(chưa gán phòng)") + (x.DonVi ? " · " + x.DonVi : "");
                if (!g[kp]) { g[kp] = { nhan: nhan, ds: [] }; thu.push(kp); } g[kp].ds.push(x);
            });
            var html = thu.map(function (kp) {
                var nh = g[kp], l = nh.ds.filter(function (x) { return (!chiMien || mien(x)) && (!q || chuan([x.HoTen, x.UserName, nh.nhan].join(" ")).indexOf(q) >= 0); });
                if (!l.length) return "";
                var caPhong = !!pb[kp];
                return "<div class='chc-pb'><div class='chc-pb-dau'>" + (kp !== "-" ? "<label><input type='checkbox' data-mpb='" + E(kp) + "'" + (caPhong ? " checked" : "") + "> <b>" + E(nh.nhan) + "</b></label>" : "<b>" + E(nh.nhan) + "</b>") +
                    " <small>(" + nh.ds.length + ")" + (caPhong ? " · miễn cả phòng" : "") + "</small></div><div class='chc-ng'>" +
                    l.map(function (x) {
                        var quaPhong = caPhong, khac = !quaPhong && !ng[khoa(x.Id)] && x.MienKhac;
                        return "<label><input type='checkbox' data-mtk='" + x.Id + "'" + (quaPhong || ng[khoa(x.Id)] || khac ? " checked" : "") + (quaPhong || khac ? " disabled" : "") + "><span>" + E(x.HoTen || x.UserName) +
                            " <small>" + E(x.UserName) + (quaPhong ? " · theo phòng" : khac ? " · theo phòng ở đơn vị khác" : "") + "</small></span></label>";
                    }).join("") + "</div></div>";
            }).join("");
            $k.find(".chc-ds").html(html || "<div class='chc-trong'>" + (chiMien ? "Chưa miễn ai — bỏ «Chỉ hiện đang miễn» để chọn phòng ban / người." : "Không có tài khoản phù hợp.") + "</div>");
            $k.find(".chc-dem").text("— " + tk.filter(mien).length + " người được miễn");
            if (!sua) $k.find("input").not(".chc-tim,[data-chi]").prop("disabled", true);
        }
        $k.on("change", "[data-mpb]", function () { var id = this.getAttribute("data-mpb"); if (this.checked) pb[id] = 1; else delete pb[id]; veDs(); })
          .on("change", "[data-mtk]", function () { var id = khoa(this.getAttribute("data-mtk")); if (this.checked) ng[id] = 1; else delete ng[id]; veDs(); })
          .on("input", ".chc-tim", function () { tim = this.value; if (tim) { chiMien = false; $k.find("[data-chi]").prop("checked", false); } veDs(); })
          .on("change", "[data-chi]", function () { chiMien = this.checked; veDs(); })
          .on("click", ".chc-luu-mdd", function () {
              var g = $.extend({}, cfg, { Bat: $k.find("[data-mdd=Bat]").prop("checked"), PhongBan: Object.keys(pb), TaiKhoan: Object.keys(ng) });
              var $b = $(this).prop("disabled", true);
              api("luu", { Loai: "CC_MIEN_DIEMDANH", Json: JSON.stringify(g) }).then(function () {
                  cfg = g; veDs(); if (window.showSuccessNotify) showSuccessNotify(g.Bat ? "Đã lưu miễn điểm danh." : "Đã tắt miễn điểm danh.");
              }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
          });
    }
    /* [12/12/2026] TUÂN THỦ CHẤM CÔNG DỰ ÁN của người quản lý (khoá CC_DUAN_TUANTHU) — DOCUMENTS/ChamCong/ChamNhanh/tuanthu_quanly_chamcong_12-12.sql.
       Đợt 0 công bằng (tính từ ngày giao + ân hạn, chỉ phụ trách chính) đổi số ngày trừ điểm THIEU_CC_DUAN; Đợt 1 thẻ điểm / xếp hạng / huy hiệu / ghi nhận tuần
       chỉ ghi nhận. Lưu giữ nguyên khoá khác trong JSON; lịch sử HT_CAUHINH_CHUNG_LS (lệnh tcda-tt-ls) + «Dùng lại» một bản cũ. */
    // [12/12] lịch sử cấu hình tuân thủ: hiện «mục: cũ → mới» thay JSON thô (bản đầu tiên: «Bản đầu»)
    var TT_NHAN = { Bat: "Bật thẻ điểm", TinhTuNgayGiao: "Tính từ ngày được giao", NgayAnHan: "Ân hạn (ngày)", ChiTruPhuTrachChinh: "Chỉ tính người phụ trách chính",
        HanNgay: "Chấm đúng hạn (ngày)", GioDuyetTuKhai: "Duyệt tự khai (giờ)", NgayXuLySaiSot: "Xử lý sai sót (ngày)", "TrongSo.DuNgay": "Trọng số đủ ngày", "TrongSo.DungHan": "Trọng số đúng hạn",
        "TrongSo.TuKhai": "Trọng số duyệt tự khai", "TrongSo.SaiSot": "Trọng số sai sót", "Nguong.Tot": "Ngưỡng Tốt", "Nguong.Dat": "Ngưỡng Đạt", "Nguong.Kem": "Ngưỡng Kém",
        "CongKhai.Bat": "Công khai bảng xếp hạng", "CongKhai.Top": "Top", "CongKhai.HienDuoiNguong": "Người dưới ngưỡng hiện cho", "CongKhai.ChaoTuan": "Chuông ghi nhận đầu tuần",
        NhacTheoDoi: "Chuông người theo dõi", "Nhac.LeoThang": "Nhắc leo thang", "DiemCong.Bat": "Điểm cộng tuân thủ tốt", "DiemCong.Tot": "Cộng khi Tốt", "DiemCong.Dat": "Cộng khi Đạt", "DiemCong.Tran": "Trần cộng", "DiemTru.BacThang": "Trừ bậc thang", "DiemTru.Kem": "Trừ tối thiểu khi Kém", "DiemTru.RatKem": "Trừ tối thiểu khi Rất kém", "Nguong.RatKem": "Ngưỡng Rất kém", TienBoGiam: "Tiến bộ giảm (%)", NgayToiThieu: "Ngày phụ trách tối thiểu", "Nhac.Bac1Ngay": "Leo thang quản lý trực tiếp (ngày)", "Nhac.Bac2Ngay": "Leo thang ceo (ngày)", "Nhac.CuoiThangNgay": "Cuối tháng (ngày làm việc)", "HuyHieu.ChuoiNgay": "Huy hiệu chuỗi (ngày)", "HuyHieu.TienBo": "Huy hiệu tiến bộ (điểm)" };
    function ttPhang(js) { var o = {}; try { (function di(v, t) { if (v && typeof v === "object" && !Array.isArray(v)) Object.keys(v).forEach(function (k) { di(v[k], t ? t + "." + k : k); }); else o[t] = v; })(JSON.parse(js || "{}"), ""); } catch (e) { } return o; }
    function ttGT(v) { return v === true ? "bật" : v === false ? "tắt" : v === undefined ? "(mặc định)" : String(v); }
    function ttKhac(cu, moi) {
        if (!cu) return "<span class='chc-ghi'>Bản đầu</span>";
        var a = ttPhang(cu), b = ttPhang(moi), ds = [];
        Object.keys(TT_NHAN).concat(Object.keys(b).filter(function (k) { return !TT_NHAN[k]; })).forEach(function (k) { if (JSON.stringify(a[k]) !== JSON.stringify(b[k]) && (k in a || k in b)) ds.push(E(TT_NHAN[k] || k) + ": " + E(ttGT(a[k])) + " → <b>" + E(ttGT(b[k])) + "</b>"); });
        return ds.length ? ds.join("<br>") : "<span class='chc-ghi'>Không đổi</span>";
    }
    function moTuanThu($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        function g(p, md) { var v = cfg; p.split(".").forEach(function (x) { v = v == null ? undefined : v[x]; }); return v == null ? md : v; }
        function so(p, md, mn, mx, nhan, rong) { return "<label>" + nhan + " <input type='number' class='chc-gio' data-tt='" + p + "' min='" + mn + "' max='" + mx + "' step='1' value='" + E(String(g(p, md))) + "' style='width:" + (rong || 80) + "px;min-height:41px'></label>"; }
        function hop(p, md, nhan) { return "<label><input type='checkbox' data-tt='" + p + "'" + (g(p, md) !== false ? " checked" : "") + "> " + nhan + "</label>"; }
        function ve(meta) {
            var sua = o && o.sua !== false;
            $k.html("<section class='chc-the'><h3><i class='fas fa-user-check'></i>Tuân thủ chấm công dự án của người quản lý</h3>" +
                "<p class='chc-ghi'><b>Công bằng (trừ điểm «thiếu chấm công dự án»):</b> chỉ tính từ ngày người quản lý được giao (cộng ân hạn) và chỉ tính <b>người phụ trách chính</b> mỗi dự án (người khác chỉ chịu những ngày được người chính uỷ quyền). Tắt cả hai = cách tính cũ (11/12). " +
                "<b>Thẻ điểm &amp; công khai:</b> chỉ số 0–100 theo trọng số, bảng xếp hạng tuần / tháng + huy hiệu ở Điểm đánh giá › Chấm công dự án, chuông ghi nhận đầu tuần — chỉ ghi nhận, không đổi điểm tháng.</p>" +
                "<div class='chc-dong'>" + hop("Bat", true, "Bật thẻ điểm tuân thủ") + hop("TinhTuNgayGiao", true, "Tính từ ngày được giao") + so("NgayAnHan", 3, 0, 30, "Ân hạn (ngày)") + hop("ChiTruPhuTrachChinh", true, "Chỉ tính người phụ trách chính") + "</div>" +
                "<div class='chc-dong'>" + so("HanNgay", 1, 0, 10, "Chấm đúng hạn: trong") + "<span class='chc-ghi'>ngày làm việc sau ngày công</span>" + so("GioDuyetTuKhai", 24, 1, 240, "Duyệt tự khai trong (giờ)") + so("NgayXuLySaiSot", 3, 1, 30, "Xử lý sai sót trong (ngày)") + "</div>" +
                "<div class='chc-dong'><span class='chc-nhan'>Trọng số (%)</span>" + so("TrongSo.DuNgay", 40, 0, 100, "Đủ ngày") + so("TrongSo.DungHan", 30, 0, 100, "Đúng hạn") + so("TrongSo.TuKhai", 15, 0, 100, "Duyệt tự khai") + so("TrongSo.SaiSot", 15, 0, 100, "Sai sót") + "</div>" +
                "<div class='chc-dong'><span class='chc-nhan'>Ngưỡng</span>" + so("Nguong.Tot", 95, 0, 100, "Tốt ≥") + so("Nguong.Dat", 85, 0, 100, "Đạt ≥") + so("Nguong.Kem", 50, 0, 100, "Dưới là Kém <") + "</div>" +
                "<div class='chc-dong'>" + hop("CongKhai.Bat", true, "Công khai bảng xếp hạng") + so("CongKhai.Top", 5, 1, 50, "Top") +
                "<label>Người dưới ngưỡng hiện cho <select data-tt='CongKhai.HienDuoiNguong' style='min-height:41px'><option value='quanly'>chính họ, cấp trên, ceo</option><option value='tatca'>mọi người</option></select></label>" +
                hop("CongKhai.ChaoTuan", true, "Chuông ghi nhận đầu tuần") + hop("NhacTheoDoi", true, "Chuông sáng cho người theo dõi (quản lý không phải người chính) khi dự án chưa chấm công hôm qua") + "</div>" +
                "<div class='chc-dong'>" + hop("Nhac.LeoThang", true, "Nhắc leo thang khi dự án thiếu chấm công kéo dài") + so("Nhac.Bac1Ngay", 2, 1, 20, "Báo quản lý trực tiếp khi thiếu ≥") + "<span class='chc-ghi'>ngày liên tiếp</span>" +
                    so("Nhac.Bac2Ngay", 5, 1, 30, "Báo ceo khi thiếu ≥") + so("Nhac.CuoiThangNgay", 3, 0, 10, "hoặc còn thiếu trong") + "<span class='chc-ghi'>ngày làm việc cuối tháng</span></div>" +
                "<p class='chc-ghi'><b>Điểm tháng (từ 12/2026):</b> chỉ số tháng ≥ ngưỡng Tốt / Đạt được cộng điểm (trong trần cộng chung); dưới ngưỡng Kém / Rất kém bị trừ tối thiểu theo bậc (vẫn trần trừ của thang điểm, lần đầu trong năm chỉ nhắc); chỉ số tăng so với tháng trước được giảm điểm trừ. Chỉ tính người có đủ số ngày phụ trách tối thiểu. Không đổi lương.</p>" +
                "<div class='chc-dong'>" + hop("DiemCong.Bat", true, "Cộng điểm khi tuân thủ tốt") + so("DiemCong.Tot", 2, 0, 10, "Tốt +") + so("DiemCong.Dat", 1, 0, 10, "Đạt +") + so("DiemCong.Tran", 3, 0, 20, "Tối đa +") + so("NgayToiThieu", 5, 1, 31, "Cần ≥ (ngày phụ trách)") + "</div>" +
                "<div class='chc-dong'>" + hop("DiemTru.BacThang", true, "Trừ bậc thang khi chỉ số thấp") + so("DiemTru.Kem", 5, 0, 20, "Kém: trừ ≥") + so("Nguong.RatKem", 30, 0, 100, "Rất kém <") + so("DiemTru.RatKem", 10, 0, 20, "trừ ≥") + so("TienBoGiam", 50, 0, 100, "Tiến bộ giảm (%)") + "</div>" +
                "<div class='chc-dong'><span class='chc-nhan'>Huy hiệu</span>" + so("HuyHieu.ChuoiNgay", 10, 1, 120, "🔥 Chuỗi ≥ (ngày)") + so("HuyHieu.TienBo", 20, 1, 100, "🚀 Tiến bộ ≥ (điểm)") + "</div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                "<a class='chc-luu' href='/ThongTinNhanSu/DiemDanhGia?tab=ccda' style='text-decoration:none;margin-left:auto'><i class='fas fa-external-link-alt'></i> Bảng xếp hạng</a>" +
                "<button type='button' class='chc-luu chc-tt-ls'><i class='fas fa-history'></i> Lịch sử</button>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-tt'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div><div class='chc-tt-lsd'></div></section>");
            $k.find("[data-tt='CongKhai.HienDuoiNguong']").val(g("CongKhai.HienDuoiNguong", "quanly"));
            if (!sua) $k.find("input,select").prop("disabled", true);
        }
        function doc() {
            api("doc", { Loai: "CC_DUAN_TUANTHU" }).then(function (d) {
                try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}") || {}; } catch (e) { cfg = {}; }
                ve(d.CauHinh || {});
            }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        }
        doc();
        $k.on("click", ".chc-luu-tt", function () {
            var n = $.extend(true, {}, cfg);
            $k.find("[data-tt]").each(function () {
                var p = this.getAttribute("data-tt").split("."), v = this.type === "checkbox" ? this.checked : this.type === "number" ? (isNaN(parseInt(this.value, 10)) ? 0 : Math.max(+this.min, Math.min(+this.max, parseInt(this.value, 10)))) : this.value, t = n;
                for (var i = 0; i < p.length - 1; i++) { if (typeof t[p[i]] !== "object" || t[p[i]] == null) t[p[i]] = {}; t = t[p[i]]; }
                t[p[p.length - 1]] = v;
            });
            var ts = n.TrongSo || {}; if (!(ts.DuNgay + ts.DungHan + ts.TuKhai + ts.SaiSot > 0)) { if (window.showErrorNotify) showErrorNotify("Tổng trọng số phải lớn hơn 0."); return; }
            if (n.Nhac && n.Nhac.Bac2Ngay < n.Nhac.Bac1Ngay) { if (window.showErrorNotify) showErrorNotify("Số ngày báo ceo phải ≥ số ngày báo quản lý trực tiếp."); return; }
            if (!(n.Nguong.Tot >= n.Nguong.Dat && n.Nguong.Dat >= n.Nguong.Kem && n.Nguong.Kem >= n.Nguong.RatKem)) { if (window.showErrorNotify) showErrorNotify("Ngưỡng phải theo thứ tự Tốt ≥ Đạt ≥ Kém ≥ Rất kém."); return; }
            var doiTru = n.TinhTuNgayGiao !== g("TinhTuNgayGiao", true) || n.ChiTruPhuTrachChinh !== g("ChiTruPhuTrachChinh", true) || n.NgayAnHan !== g("NgayAnHan", 3);
            if (!doiTru) ["DiemCong.Bat:true", "DiemCong.Tot:2", "DiemCong.Dat:1", "DiemCong.Tran:3", "NgayToiThieu:5", "DiemTru.BacThang:true", "DiemTru.Kem:5", "DiemTru.RatKem:10", "Nguong.RatKem:30", "TienBoGiam:50", "Nguong.Tot:95", "Nguong.Dat:85", "Nguong.Kem:50"].forEach(function (k) {   // [12/12 Đợt 3] các mục này đổi điểm tháng
                var p = k.split(":"), md = p[1] === "true" ? true : +p[1], v = n; p[0].split(".").forEach(function (x) { v = v == null ? undefined : v[x]; });
                if (v !== g(p[0], md)) doiTru = true;
            });
            if (doiTru && !confirm("Đổi cách tính ngày thiếu chấm công dự án sẽ làm điểm tháng chưa chốt tính lại theo cách mới (tháng đã chốt giữ nguyên). Tiếp tục?")) return;
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "CC_DUAN_TUANTHU", Json: JSON.stringify(n) }).then(function () { cfg = n; if (window.showSuccessNotify) showSuccessNotify("Đã lưu cấu hình tuân thủ chấm công dự án."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
        $k.on("click", ".chc-tt-ls", function () {
            var $d = $k.find(".chc-tt-lsd");
            if ($d.children().length) { $d.empty(); return; }
            $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/tcda-tt-ls", type: "POST", contentType: "application/json; charset=utf-8", data: "{}", dataType: "json", global: false }).then(function (r) {
                if (!r || r.IsSuccess === false) { $d.html("<div class='chc-trong'>" + E((r && r.Message) || "Không đọc được lịch sử.") + "</div>"); return; }
                var l = r.Data || []; if (typeof l === "string") { try { l = JSON.parse(l); } catch (e) { l = []; } }
                $d.html(l.length ? "<table class='chc-bang' style='width:100%;margin-top:8px;font-size:13px'><tbody>" + l.map(function (h, i) {
                    return "<tr><td style='white-space:nowrap;vertical-align:top'>" + E(h.Luc) + "<div class='chc-ghi'>" + E(h.NguoiSua || "") + "</div></td><td style='font-size:12.5px;line-height:1.5'>" + ttKhac(l[i + 1] && l[i + 1].GiaTriMoi, h.GiaTriMoi) + "</td><td style='vertical-align:top;white-space:nowrap'>" +
                        (o && o.sua !== false ? "<button type='button' class='chc-luu chc-tt-dung' data-i='" + i + "' title='Nạp bản này vào ô rồi bấm Lưu'>Dùng lại</button>" : "") + "</td></tr>";
                }).join("") + "</tbody></table>" : "<div class='chc-trong'>Chưa có lịch sử.</div>");
                $d.find(".chc-tt-dung").on("click", function () { try { cfg = JSON.parse(l[+this.getAttribute("data-i")].GiaTriMoi || "{}") || {}; } catch (e) { return; } ve({}); if (window.showSuccessNotify) showSuccessNotify("Đã nạp bản cũ — kiểm tra rồi bấm Lưu."); });
            }, function () { $d.html("<div class='chc-trong'>Không đọc được lịch sử.</div>"); });
        });
    }
    // [06/12/2026] Thang điểm đánh giá tháng & điểm tích luỹ: sửa số liệu + NGÀY ÁP DỤNG (phiên bản đã dùng tính điểm → tự tạo phiên bản mới).
    // Dùng chung trình sửa của màn Điểm đánh giá › Thang điểm; quyền lưu kiểm ở BE (ban giám đốc / quản trị). Mở khi bấm để không tải nặng lúc mở trang.
    /* [10/12/2026] NHẮC CHẤM CÔNG TẠI CÔNG TY (khoá CC_NHAC_TUDONG) — job sp_CC_CongTy_TheoDoi «ctytd-nhactudong» mỗi 30 phút.
       Thiếu khoá / không ghi = bật (SP đọc «<> false»); lưu giữ nguyên các khoá khác trong JSON. */
    function moNhacCongTy($r, o) {
        var $k = $("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>").appendTo($r), cfg = {};
        var B = [["BatChuaCham", "Nhắc nhân viên chưa chấm công vào trong ngày"],
                 ["BatThieuRa", "Nhắc nhân viên chưa chấm giờ ra cuối ngày"],
                 ["BatHomQua", "Sáng hôm sau nhắc ngày làm việc trước còn thiếu công (mở thẳng «Công của tôi» đúng ngày)"],
                 ["BatBaoCao", "Báo cáo chuyên cần định kỳ cho người quản lý + ceo (thứ Hai: tuần trước · ngày 1–5: tháng trước)"],
                 ["BatXacNhan", "Nhắc nhân viên xác nhận bảng công tháng trước (ngày đầu tháng + ngày hạn)"],   // 10/12 Đợt 7
                 ["BatMayChuaGan", "Báo người quản lý chấm công khi máy chấm công có lượt của mã chưa gắn người (chỉ khi có lượt mới, tối đa 1 lần/ngày)"],
                 ["BatMayImLang", "Báo người quản lý chấm công khi máy chấm công ngừng gửi dữ liệu trong ngày làm việc (tối đa 1 lần/ngày)"],   // 15/12 sp_CC_May_NhacImLang
                 ["BatVangChuaGt", "Cuối tháng nhắc nhân viên còn ngày vắng chưa giải trình (gửi bổ sung công / đơn trước khi chốt bảng công)"],   // 14/12 Workforce Đợt B
                 ["BatKietSuc", "Thứ Hai báo riêng người quản lý trực tiếp nhân viên có dấu hiệu làm việc quá sức (không công khai, không trừ điểm)"],
                 ["KhoaSauHanXn", "Khoá bảng công sau hạn xác nhận: chỉ nhân sự (Sửa / Duyệt «Quản lý chấm công») hoặc CEO được sửa giờ / ô công / duyệt bổ sung công, có lý do"]];   // 14/12 Workforce Đợt G   // 14/12 Workforce Đợt E   // 11/12 sp_CC_May_NhacChuaGan
        api("doc", { Loai: "CC_NHAC_TUDONG" }).then(function (d) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}") || {}; } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, sua = o && o.sua !== false;
            $k.html("<section class='chc-the'><h3><i class='fas fa-building'></i>Nhắc chấm công tại công ty + báo cáo chuyên cần</h3>" +
                "<p class='chc-ghi'>Gửi vào chuông, mỗi người mỗi mục một lần (không trùng). Chỉ ngày làm việc theo chính sách ngày công (Thứ 7 / lễ). Báo cáo chuyên cần: người quản lý nhận về nhân viên trực tiếp, ceo nhận toàn công ty; bấm chuông mở «Tổng hợp theo kỳ» đúng kỳ.</p>" +
                "<div class='chc-dong chc-dong-doc'>" + B.map(function (q) { return "<label><input type='checkbox' data-nct='" + q[0] + "'" + (cfg[q[0]] !== false ? " checked" : "") + "> " + E(q[1]) + "</label>"; }).join("") +
                "<label>Hạn nhân viên xác nhận bảng công: ngày <input type='number' class='chc-nct-han' min='1' max='28' step='1' value='" + E(String(+cfg.HanXacNhan || 5)) + "' style='width:80px;min-height:41px;margin:0 6px'> tháng sau (quá hạn không phản hồi = đồng ý)</label>" +
                // 14/12 Đợt 3 điểm danh theo vai trò: ngưỡng huy hiệu ngoại lệ cho người quản lý (màn Hôm nay / bảng công khai)
                "<label>Huy hiệu «Đi muộn lặp lại» khi đi muộn chưa giải trình từ <input type='number' class='chc-nct-mll' min='1' max='30' step='1' value='" + E(String(+cfg.MuonLapSoLan || 3)) + "' style='width:70px;min-height:41px;margin:0 6px'> lần trong <input type='number' class='chc-nct-mln' min='7' max='90' step='1' value='" + E(String(+cfg.MuonLapSoNgay || 30)) + "' style='width:70px;min-height:41px;margin:0 6px'> ngày gần nhất</label>" +
                // 14/12 Workforce Đợt B: ngưỡng đi muộn (Grace Period) · nhắc chưa chấm sau N phút · nhắc vắng cuối tháng (sp_CC_CongTy_TheoDoi WF-B-1412)
                "<label>Tính <b>đi muộn / về sớm</b> khi lệch giờ ca quá <input type='number' class='chc-nct-grace' min='15' max='60' step='1' value='" + E(String(+cfg.GraceMuonPhut || 15)) + "' style='width:70px;min-height:41px;margin:0 6px'> phút (15–60; áp cho Hôm nay, bảng công khai, bảng công tháng)</label>" +
                "<label>Nhắc «chưa chấm công» sau <input type='number' class='chc-nct-phut' min='5' max='120' step='1' value='" + E(String(+cfg.PhutNhacVao || 15)) + "' style='width:70px;min-height:41px;margin:0 6px'> phút từ giờ vào ca (kiểm tra mỗi 5 phút)</label>" +
                "<label>Nhắc vắng chưa giải trình trong <input type='number' class='chc-nct-vct' min='1' max='10' step='1' value='" + E(String(+cfg.NhacVangTruocChot || 3)) + "' style='width:70px;min-height:41px;margin:0 6px'> ngày cuối tháng (mỗi người một lần / tháng)</label>" +
                // 14/12 Workforce Đợt E: ngưỡng «làm việc quá sức» (fn_CC_KietSuc) — tăng ca / ra sau giờ / làm khuya
                "<label>«Làm việc quá sức» khi từ <input type='number' class='chc-nct-kssn' min='2' max='7' step='1' value='" + E(String(+cfg.KietSucSoNgay || 3)) + "' style='width:70px;min-height:41px;margin:0 6px'> ngày trong <input type='number' class='chc-nct-ksm' min='7' max='30' step='1' value='" + E(String(+cfg.KietSucCuaSo || 7)) + "' style='width:70px;min-height:41px;margin:0 6px'> ngày có tăng ca, chấm ra từ <input type='time' class='chc-nct-ksra' value='" + E(cfg.KietSucGioRa || "21:00") + "' style='min-height:41px;margin:0 6px'> hoặc làm việc từ <input type='time' class='chc-nct-kskh' value='" + E(cfg.KietSucGioKhuya || "22:00") + "' style='min-height:41px;margin:0 6px'> đến 5 giờ sáng</label>" +
                "<label>Huy hiệu «Vắng chưa giải trình» khi có từ <input type='number' class='chc-nct-vgl' min='1' max='30' step='1' value='" + E(String(+cfg.VangLapSoLan || 1)) + "' style='width:70px;min-height:41px;margin:0 6px'> ngày không chấm công, chưa có đơn bổ sung (trong cùng số ngày trên)</label></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span>" +
                (sua ? "<button type='button' class='chc-luu chc-luu-nct'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input").prop("disabled", true);
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        $k.on("click", ".chc-luu-nct", function () {
            var g = $.extend({}, cfg);
            B.forEach(function (q) { g[q[0]] = $k.find("[data-nct=" + q[0] + "]").prop("checked"); });
            var han = parseInt($k.find(".chc-nct-han").val(), 10); g.HanXacNhan = han >= 1 && han <= 28 ? han : 5;
            var mll = parseInt($k.find(".chc-nct-mll").val(), 10), mln = parseInt($k.find(".chc-nct-mln").val(), 10), vgl = parseInt($k.find(".chc-nct-vgl").val(), 10);   // 14/12 Đợt 3
            g.MuonLapSoLan = mll >= 1 && mll <= 30 ? mll : 3; g.MuonLapSoNgay = mln >= 7 && mln <= 90 ? mln : 30; g.VangLapSoLan = vgl >= 1 && vgl <= 30 ? vgl : 1;
            var gr = parseInt($k.find(".chc-nct-grace").val(), 10), ph = parseInt($k.find(".chc-nct-phut").val(), 10), vct = parseInt($k.find(".chc-nct-vct").val(), 10);   // 14/12 Workforce Đợt B
            var kssn = parseInt($k.find(".chc-nct-kssn").val(), 10), ksm = parseInt($k.find(".chc-nct-ksm").val(), 10), hh = /^\d{2}:\d{2}$/;   // 14/12 Workforce Đợt E
            g.KietSucSoNgay = kssn >= 2 && kssn <= 7 ? kssn : 3; g.KietSucCuaSo = ksm >= 7 && ksm <= 30 ? ksm : 7;
            g.KietSucGioRa = hh.test($k.find(".chc-nct-ksra").val()) ? $k.find(".chc-nct-ksra").val() : "21:00"; g.KietSucGioKhuya = hh.test($k.find(".chc-nct-kskh").val()) ? $k.find(".chc-nct-kskh").val() : "22:00";
            g.GraceMuonPhut = gr >= 15 && gr <= 60 ? gr : 15; g.PhutNhacVao = ph >= 5 && ph <= 120 ? ph : 15; g.NhacVangTruocChot = vct >= 1 && vct <= 10 ? vct : 3;
            var $b = $(this).prop("disabled", true);
            api("luu", { Loai: "CC_NHAC_TUDONG", Json: JSON.stringify(g) }).then(function () { cfg = g; if (window.showSuccessNotify) showSuccessNotify("Đã lưu cấu hình nhắc chấm công tại công ty."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
        });
    }
    function moThangDiem($r) {
        var $k = $("<div class='chc'><section class='chc-the'><h3><i class='fas fa-medal'></i>Thang điểm đánh giá &amp; điểm tích luỹ</h3>" +
            "<p class='chc-ghi'>Điểm tháng 100 ± tiêu chí (cộng tối đa +20, chuyên cần giờ công theo ngày trần riêng +10), xếp loại A/B/C/D/F, miễn tính điểm CEO và người không hưởng lương. " +
            "Mỗi lần đổi số liệu có <b>ngày áp dụng</b>; tháng đã tính theo phiên bản cũ giữ nguyên căn cứ. Nguyên tắc chi tiết: <a href='/Home/HuongDan?nhom=" + encodeURIComponent("Quy trình nội bộ") + "' target='_blank' rel='noopener'>Hướng dẫn › Quy trình nội bộ</a>.</p>" +
            "<div class='chc-chan'><a class='chc-luu' href='/ThongTinNhanSu/DiemDanhGia' style='text-decoration:none'><i class='fas fa-external-link-alt'></i> Màn Điểm đánh giá</a>" +
            "<button type='button' class='chc-luu chc-td-mo' style='margin-left:auto'><i class='fas fa-sliders-h'></i> Sửa số liệu &amp; ngày áp dụng</button></div><div class='chc-td'></div></section></div>").appendTo($r);
        $k.on("click", ".chc-td-mo", function () {
            var $b = $(this), el = $k.find(".chc-td")[0];
            if ($b.data("mo")) { $(el).empty(); $b.data("mo", 0).html("<i class='fas fa-sliders-h'></i> Sửa số liệu &amp; ngày áp dụng"); return; }
            $b.data("mo", 1).html("<i class='fas fa-times'></i> Đóng trình sửa"); el.innerHTML = "<div class='chc-trong'>Đang tải thang điểm…</div>";
            function ve() { window.SBDT.thangDiem(el); }
            if (window.SBDT && window.SBDT.thangDiem) ve(); else $.ajax({ url: "/js/sb-diemthang.js?v=1112hd", dataType: "script", cache: true }).done(ve).fail(function () { el.innerHTML = "<div class='chc-trong'>Không tải được trình sửa thang điểm.</div>"; });
        });
    }
    /* 05/12/2026 — Tab «Uỷ quyền» (Hệ thống › Cấu hình): một chỗ xem mọi uỷ quyền do CEO giao.
       1) Hồ sơ dùng chung (khoá HOSO_UYQUYEN {NguoiDung:[TAIKHOAN.Id]}) — người được uỷ quyền xem toàn bộ hồ sơ, chia sẻ, xoá / phục hồi (thùng rác). Chỉ CEO lưu (BE kiểm).
       2) Các uỷ quyền có sẵn ở màn khác — xem nhanh + nút mở: thông báo chưa chi (TC_CHUACHI), người duyệt lương, uỷ quyền quản lý tài khoản, duyệt cuối chấm công nhanh. */
    function uyQuyen(el, o) {
        DV = "";   // 12/12: tab Uỷ quyền luôn dùng giá trị chung
        chcCss();
        var $r = $(el), chon = {}, chia = {}, tk = [], tim = "", chiChon = false, laCeo = !!(o && o.laCeo);
        $r.html("<div class='chc'><div class='chc-trong'>Đang tải…</div></div>");
        $.when(api("doc", { Loai: "HOSO_UYQUYEN" }), api("doc", { Loai: "TC_CHUACHI" })).then(function (d, d2) {
            var cfg = {}, cc = {}; try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { } try { cc = JSON.parse((d2.CauHinh || {}).GiaTri || "{}"); } catch (e) { }
            (cfg.NguoiDung || []).forEach(function (id) { chon[String(id).toLowerCase()] = 1; });
            (cfg.ChiaSe || []).forEach(function (id) { chia[String(id).toLowerCase()] = 1; });   // 05/12: người được CEO cho phép chia sẻ tệp của mình
            tk = (d.TaiKhoan && d.TaiKhoan.length ? d.TaiKhoan : d2.TaiKhoan) || []; // SP Doc chỉ trả tài khoản cho NHAC_NGAYTRUOC / TC_CHUACHI
            ve(d.CauHinh || {}, (cc.NguoiNhan || []).length);
        }, function (m) { $r.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        function ve(meta, soChuaChi) {
            var the = function (ic, ten, mo, so, url, nut) { return "<div class='uq-the'><i class='fas fa-" + ic + "' aria-hidden='true'></i><div><b>" + E(ten) + "</b><small>" + mo + "</small>" + (so != null ? "<span class='uq-so'>" + so + "</span>" : "") + "</div><a class='uq-mo' href='" + url + "'>" + (nut || "Mở") + " <i class='fas fa-chevron-right' aria-hidden='true'></i></a></div>"; };
            $r.html("<div class='chc'><section class='chc-the'><h3><i class='fas fa-folder-open'></i>Hồ sơ dùng chung — người được CEO uỷ quyền</h3>" +
                "<p class='chc-ghi'>Mặc định <b>CEO xem toàn bộ tệp</b>. Người được chọn dưới đây cũng xem toàn bộ hồ sơ dùng chung (Hồ sơ chung › Tất cả tệp), được chia sẻ tệp cho người khác, <b>xoá</b> tệp khỏi hồ sơ (vào thùng rác) và phục hồi. " +
                "Người khác mặc định chỉ thấy tệp do mình tải lên và tệp được chia sẻ cho mình / phòng ban mình. <b>Quyền chia sẻ tài liệu là của CEO</b>: người dùng chỉ chia sẻ được tệp của mình khi được tích «Được chia sẻ» dưới đây." + (laCeo ? "" : " <b>Chỉ CEO được thay đổi.</b>") + "</p>" +
                "<div class='chc-lt uq-uq'><div class='chc-lt-dau'><b>Người được uỷ quyền</b> <span class='chc-dem'></span><input type='search' class='chc-tim' placeholder='Tìm tên, tài khoản, phòng…' aria-label='Tìm tài khoản' data-sb-tim-rieng='1'>" +
                "<label class='chc-chi'><input type='checkbox' data-chi> Chỉ hiện đã chọn</label></div><div class='chc-ds'></div></div>" +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) + " · " + kendo.toString(kendo.parseDate(meta.NgaySua), "HH:mm dd/MM/yyyy") : "") + "</span><a class='uq-mo' href='/HoSoDuAn/HoSoChung?tab=tep'>Mở Hồ sơ chung <i class='fas fa-chevron-right' aria-hidden='true'></i></a>" +
                (laCeo ? "<button type='button' class='chc-luu chc-luu-uq'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>" +
                "<section class='chc-the'><h3><i class='fas fa-user-shield'></i>Các uỷ quyền khác trong hệ thống</h3><p class='chc-ghi'>Mỗi uỷ quyền vẫn chỉnh ở màn của nó — bấm «Mở» để đến đúng chỗ.</p><div class='uq-ds'>" +
                // 06/12/2026: uỷ quyền tài khoản tổng quát (mọi tài khoản tự uỷ quyền; CEO/admin xem + thu hồi tất cả) — /TaiKhoan/UyQuyen
                the("user-shield", "Uỷ quyền tài khoản", "Mỗi người uỷ quyền toàn bộ / từng màn cho người khác, có thời hạn hoặc vĩnh viễn, cho làm thay; nhật ký người thực hiện thật.", null, "/TaiKhoan/UyQuyen" + (laCeo ? "?tab=tatca" : "")) +
                the("file-invoice-dollar", "Theo dõi khoản chưa chi", "Người nhận thông báo tổng hợp tạm ứng, đề nghị thanh toán, phiếu thu/chi chưa xử lý (chỉ CEO giao).", soChuaChi + " người", "#cau-hinh-chung", "Cấu hình chung") +
                the("money-check-alt", "Người duyệt lương", "Người được duyệt / trả lại / mở khoá bảng lương (CEO luôn có quyền).", null, "/ThongTinNhanSu/Index?tab=nguoiduyet") +
                the("users-cog", "Uỷ quyền quản lý tài khoản", "Ai quản lý ai — dùng khi giao, duyệt công việc và xem giờ công.", null, "/TaiKhoan/Index") +
                the("user-check", "Duyệt cuối chấm công nhanh", "Theo từng dự án: người CEO giao «Toàn quyền (gồm duyệt cuối)» — mở dự án › Chấm công › Phân công.", null, "/QuanLyDuAn/Index") +
                "</div></section></div>");
            veDs(); if (!laCeo) $r.find(".chc-ds input").prop("disabled", true);
            if (!document.getElementById("uqCss")) { var s = document.createElement("style"); s.id = "uqCss"; s.textContent =
                ".uq-ds{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:10px}.uq-the{display:flex;align-items:flex-start;gap:12px;padding:12px;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:10px}" +
                ".uq-the>i{font-size:18px;color:var(--primary-color,#3166b3);margin-top:2px}.uq-the>div{flex:1;min-width:0;font-size:13px}.uq-the b{display:block}.uq-the small{display:block;color:var(--font-color,#6b7686)}" +
                ".uq-so{display:inline-block;margin-top:4px;padding:0 8px;border-radius:10px;border:1px solid var(--border-color,#d6dbe3);font-size:12px}" +
                ".uq-mo{display:inline-flex;align-items:center;gap:6px;min-height:41px;padding:0 12px;border:1px solid var(--border-color,#d6dbe3);border-radius:10px;color:var(--primary-color,#3166b3);font-weight:600;white-space:nowrap;text-decoration:none}" +
                ".uq-uq .chc-ng{grid-template-columns:repeat(auto-fill,minmax(330px,1fr));gap:4px 16px}.uq-hang{display:flex;align-items:center;gap:8px;min-width:0}.uq-hang>label:first-child span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}@media(max-width:767.98px){.uq-uq .chc-ng{grid-template-columns:1fr;padding-left:0}}.uq-hang>label:first-child{flex:1 1 auto;min-width:0}.chc-ng .uq-cs{display:inline-flex;align-items:center;gap:6px;min-height:32px;padding:0 10px;border:1px solid var(--border-color,#d6dbe3);border-radius:8px;font-size:12px;white-space:nowrap}.uq-cs span{color:var(--primary-color,#3166b3)}" +
                ".uq-mo:hover{border-color:var(--primary-color,#3166b3)}.chc-chan .uq-mo{margin-left:auto}.chc-chan .uq-mo+.chc-luu{margin-left:0}@media(max-width:767.98px){.uq-the{flex-wrap:wrap}.uq-the .uq-mo{width:100%;justify-content:center}}";
                document.head.appendChild(s); }
        }
        function veDs() {
            var q = chuan(tim), l = tk.filter(function (x) { return (!chiChon || chon[String(x.Id).toLowerCase()] || chia[String(x.Id).toLowerCase()]) && (!q || chuan([x.HoTen, x.UserName, x.PhongBan].join(" ")).indexOf(q) >= 0) && x.UserName !== "ceo"; });
            var g = {}, thu = []; l.forEach(function (x) { var k = x.PhongBan || "(chưa gán phòng)"; if (!g[k]) { g[k] = []; thu.push(k); } g[k].push(x); });
            $r.find(".chc-ds").html(thu.length ? thu.map(function (k) {
                return "<div class='chc-pb'><div class='chc-pb-dau'><b>" + E(k) + "</b> <small>(" + g[k].length + ")</small></div><div class='chc-ng'>" +
                    g[k].map(function (x) { var id = String(x.Id).toLowerCase(), toan = !!chon[id]; return "<div class='uq-hang'><label title='Toàn quyền hồ sơ: xem toàn bộ, chia sẻ mọi tệp, xoá / phục hồi'><input type='checkbox' data-uq='" + x.Id + "'" + (toan ? " checked" : "") + (laCeo ? "" : " disabled") + "><span>" + E(x.HoTen || x.UserName) + " <small>" + E(x.UserName) + "</small></span></label><label class='uq-cs' title='Được chia sẻ tệp do chính mình tải lên cho người dùng / phòng ban khác'><input type='checkbox' data-cs='" + x.Id + "'" + (toan || chia[id] ? " checked" : "") + (laCeo && !toan ? "" : " disabled") + "><span>Được chia sẻ</span></label></div>"; }).join("") + "</div></div>";
            }).join("") : "<div class='chc-trong'>Không có tài khoản phù hợp.</div>");
            $r.find(".chc-dem").text("— toàn quyền " + Object.keys(chon).length + ", được chia sẻ " + Object.keys(chia).filter(function (k) { return !chon[k]; }).length + " (CEO luôn có quyền)");
        }
        $r.on("change", "[data-uq]", function () { var id = this.getAttribute("data-uq").toLowerCase(); if (this.checked) chon[id] = 1; else delete chon[id]; veDs(); })
          .on("change", "[data-cs]", function () { var id = this.getAttribute("data-cs").toLowerCase(); if (this.checked) chia[id] = 1; else delete chia[id]; veDs(); })
          .on("input", ".chc-tim", function () { tim = this.value; veDs(); })
          .on("change", "[data-chi]", function () { chiChon = this.checked; veDs(); })
          .on("click", ".chc-luu-uq", function () {
              var $b = $(this).prop("disabled", true);
              api("luu", { Loai: "HOSO_UYQUYEN", Json: JSON.stringify({ NguoiDung: Object.keys(chon), ChiaSe: Object.keys(chia).filter(function (k) { return !chon[k]; }) }) }).then(function () { if (window.showSuccessNotify) showSuccessNotify("Đã lưu người được uỷ quyền hồ sơ dùng chung."); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); }).always(function () { $b.prop("disabled", false); });
          })
          .on("click", "a[href='#cau-hinh-chung']", function (e) { var $t = $("[data-tt='cau-hinh-chung']").first(); if ($t.length) { e.preventDefault(); $t.trigger("click"); window.scrollTo(0, 0); } });
    }
    /* 12/12/2026 — ĐA ĐƠN VỊ: cấu hình riêng từng đơn vị (SQL dadonvi_cauhinh_donvi_12-12.sql)
       Thanh đầu tab: «Áp dụng cho» Chung (mọi đơn vị) / từng đơn vị. Chọn đơn vị → mọi khối đọc / lưu giá trị RIÊNG của đơn vị đó
       (khoá toàn hệ thống báo «dùng chung»); «Về chung» bỏ giá trị riêng. Người trong đơn vị đó dùng giá trị riêng, job nền dùng giá trị chung. */
    function veDonVi($r, el, o) {
        if (!document.getElementById("sbChcDvCss")) $("<style id='sbChcDvCss'>").text(
            ".chc-dv{border:1px solid var(--primary-color,#3166b3);border-radius:12px;padding:10px 14px;display:flex;flex-wrap:wrap;gap:8px 12px;align-items:center;background:var(--color-white,#fff)}" +
            ".chc-dv b{font-size:13.5px;color:var(--text-title-color,#35445c)}.chc-dv select{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;min-width:260px;max-width:100%;background:var(--color-white,#fff);color:inherit}" +
            ".chc-dv .chc-ghi{flex:1 1 100%}.chc-dv-rieng{display:flex;flex-wrap:wrap;gap:6px;flex:1 1 100%}.chc-dv-rieng span{display:inline-flex;align-items:center;gap:6px;border:1px solid var(--border-color,#e2e7ee);border-radius:999px;padding:2px 4px 2px 10px;font-size:12.5px}" +
            ".chc-dv-rieng button{min-height:32px;border:0;background:transparent;color:var(--primary-color,#3166b3);font-size:12.5px;cursor:pointer;border-radius:999px;padding:0 8px}" +
            ".chc.chc-codv .chc-the:not(.chc-dv){border-left:3px solid var(--primary-color,#3166b3)}@media (max-width:767.98px){.chc-dv select{min-width:0;width:100%}}").appendTo("head");
        api("dv", DV ? { DonViId: DV } : {}).then(function (d) {
            var ds = (d && d.DonVi) || []; if (ds.length < 2 && !DV) return;
            var khoa = ((d && d.Khoa) || []).map(function (x) { return x.Khoa; }), rieng = (d && d.Rieng) || [], dvHt = ds.filter(function (x) { return x.Id === DV; })[0];
            var $b = $("<section class='chc-the chc-dv'><b><i class='fas fa-building mr-1' style='color:var(--primary-color)'></i>Áp dụng cho</b><select aria-label='Áp dụng cho đơn vị'><option value=''>Chung — mọi đơn vị (mặc định)</option>" +
                ds.map(function (x) { return "<option value='" + E(x.Id) + "'" + (x.Id === DV ? " selected" : "") + ">" + E(x.TenGoi) + (x.SoRieng ? " · " + x.SoRieng + " mục riêng" : "") + "</option>"; }).join("") + "</select>" +
                "<p class='chc-ghi'>" + (DV ? "Đang sửa cấu hình <b>riêng</b> của <b>" + E(dvHt ? dvHt.TenGoi : "") + "</b>: người đang làm việc ở đơn vị này dùng giá trị riêng; mục chưa đặt riêng hiện giá trị chung, bấm Lưu để đặt riêng. " +
                    (dvHt && !dvHt.DuocSua ? "<b>Bạn chỉ xem được</b> (ceo, admin hoặc CEO đơn vị này mới sửa). " : "") + "Mục dùng chung toàn hệ thống (phân quyền, Zalo, máy chấm công…) không đặt riêng được."
                    : "Đang sửa giá trị <b>chung</b> cho mọi đơn vị. Chọn một đơn vị để đặt cấu hình riêng (" + khoa.length + " mục nghiệp vụ được đặt riêng: nhắc việc, chấm công, lương, tài chính, Ban Giám đốc…).") + "</p>" +
                (DV && rieng.length ? "<div class='chc-dv-rieng'>" + rieng.map(function (x) { return "<span>" + E(x.Khoa) + (dvHt && dvHt.DuocSua ? "<button type='button' data-ve='" + E(x.Khoa) + "' title='Bỏ giá trị riêng, dùng lại giá trị chung'>Về chung</button>" : "") + "</span>"; }).join("") + "</div>" : "") +
                "</section>");
            $r.find(".chc").first().prepend($b).toggleClass("chc-codv", !!DV);
            $b.on("change", "select", function () { DV = this.value || ""; mount(el, o); })
              .on("click", "[data-ve]", function () {
                  var k = $(this).data("ve"); if (!confirm("Bỏ giá trị riêng «" + k + "» của đơn vị này, dùng lại giá trị chung?")) return;
                  api("dv", { DonViId: DV, Json: JSON.stringify({ HanhDong: "XOA", Khoa: k }) }).then(function () { if (window.showSuccessNotify) showSuccessNotify("Đã về giá trị chung."); mount(el, o); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); });
              });
        }, function () { /* không có quyền / chưa deploy SQL → không hiện thanh */ });
    }
    window.SBCauHinhChung = { mount: mount, uyQuyen: uyQuyen };
})(jQuery);
