/* 06/12/2026 — BẢN QUYỀN PHẦN MỀM (kiểm thẳng từ Google Apps Script — stateless, không lưu khoá, không ô nhập)
   Dùng ở: /License (Views/HeThong/CauHinhHeThong/BanQuyen.cshtml) và tab «Bản quyền» của /CauHinhHeThong.
   API: POST /License/Api/{trangthai|kiemlai} (CauHinhHeThongController.BanQuyen.cs → BE api/cauhinhhethong/banquyen-trangthai).
   SBBanQuyen.mount($el, { lyDo: "lý do bị chuyển về" }) */
(function (w, $) {
    "use strict";
    if (w.SBBanQuyen) return;
    var E = function (s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var NG = function (v, f) { if (!v) return ""; var d = w.kendo ? kendo.parseDate(v) : new Date(v); return d ? (w.kendo ? kendo.toString(d, f || "dd/MM/yyyy") : d.toLocaleDateString("vi-VN")) : ""; };
    function api(lenh) {
        var d = $.Deferred();
        $.ajax({ url: "/License/Api/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: "{}", dataType: "json", global: false, timeout: 60000 })
            .done(function (r) { if (r && r.IsSuccess) d.resolve(r.Data || {}, r); else d.reject((r && r.Message) || "Không thực hiện được."); })
            .fail(function () { d.reject("Không kết nối được máy chủ."); });
        return d.promise();
    }
    var MAU = { ACTIVE: "ok", BO_QUA: "ok", PENDING: "canh", EXPIRED: "loi", LOCKED: "loi", MAT_KET_NOI: "loi", CHUA_CAU_HINH: "canh" };
    var TEN = { ACTIVE: "Hợp lệ", BO_QUA: "Bỏ qua kiểm tra", PENDING: "Chờ kích hoạt", EXPIRED: "Hết hạn", LOCKED: "Đã khoá", MAT_KET_NOI: "Mất kết nối máy chủ bản quyền", CHUA_CAU_HINH: "Chưa cấu hình" };

    function css() {
        if (document.getElementById("sbBqCss")) return;
        var s = document.createElement("style"); s.id = "sbBqCss";
        s.textContent =
            ".bq{display:flex;flex-direction:column;gap:10px}.bq *{box-sizing:border-box}" +
            ".bq-the{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-khung,10px);padding:14px 16px;display:flex;flex-direction:column;gap:12px}" +
            ".bq-dau{display:flex;align-items:center;gap:10px;flex-wrap:wrap}.bq-dau h3{flex:1 1 auto;font-size:14.5px;font-weight:700;margin:0;display:flex;gap:8px;align-items:center;color:var(--text-title-color,#35445c)}.bq-dau h3 i{color:var(--primary-color,#3166b3)}" +
            ".bq-chip{display:inline-flex;align-items:center;gap:6px;padding:2px 10px;border-radius:999px;border:1px solid currentColor;font-size:12.5px;font-weight:600;white-space:nowrap}" +
            ".bq-chip.ok{color:var(--success,#198754)}.bq-chip.canh{color:var(--warning-dark,#b7791f)}.bq-chip.loi{color:var(--danger,#dc3545)}" +
            ".bq-o{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-o,8px);overflow:hidden}" +
            ".bq-o>div{padding:10px 12px;border-right:1px solid var(--border-color-grid,#ecf0f5);border-bottom:1px solid var(--border-color-grid,#ecf0f5);min-width:0}" +
            ".bq-o small{display:block;color:var(--text-muted,#6b7686);font-size:12px}.bq-o b{display:block;font-size:14px;overflow-wrap:anywhere}.bq-o b.so{font-size:20px;color:var(--primary-color,#3166b3)}" +
            ".bq-ghi{margin:0;color:var(--text-muted,#6b7686);font-size:13px;line-height:1.55}.bq-ghi code{font-size:12px}" +
            ".bq-bao{padding:10px 12px;border-radius:var(--sb-bo-o,8px);border:1px solid currentColor;font-size:13.5px}.bq-bao.loi{color:var(--danger,#dc3545)}.bq-bao.canh{color:var(--warning-dark,#b7791f)}.bq-bao span{color:var(--text-color,#35445c)}" +
            ".bq-nut{display:flex;gap:10px;flex-wrap:wrap;justify-content:flex-end}.bq-nut .btn{min-height:41px;border-radius:var(--sb-bo-o,8px);min-width:max-content;padding:0 16px;display:inline-flex;align-items:center;gap:8px;background:var(--bg-card, #fff);border:1px solid var(--border-color,#d6dbe3);color:var(--primary-color,#3166b3)}" +
            ".bq-rong{display:flex;align-items:center;justify-content:center;min-height:200px;color:var(--text-muted,#6b7686)}" +
            "@media(max-width:767.98px){.bq-o{grid-template-columns:1fr 1fr}.bq-nut .btn{flex:1 1 0}.bq-the{padding:10px}}";
        document.head.appendChild(s);
    }

    function mount($r, o) {
        o = o || {}; css();
        $r.html("<div class='bq'><div class='bq-rong'>Đang tải…</div></div>");
        function tai(lenh) {
            return api(lenh || "trangthai").then(function (d, r) { ve(d || {}, !!(r && r.RutGon)); }, function (m) { $r.html("<div class='bq'><div class='bq-bao loi'>" + E(m) + "</div></div>"); });
        }
        function o1(nhan, gt, cls) { return "<div><small>" + E(nhan) + "</small><b" + (cls ? " class='" + cls + "'" : "") + ">" + (gt === "" || gt == null ? "—" : gt) + "</b></div>"; }
        function ve(t, rutGon) {
            var mau = MAU[t.TrangThai] || (t.HopLe ? "ok" : "loi"), h = "<div class='bq'>";
            if (o.lyDo) h += "<div class='bq-bao loi'><b>Phần mềm đang bị khoá theo bản quyền.</b> <span>" + E(o.lyDo) + "</span></div>";
            if (t.CanhBao) h += "<div class='bq-bao canh'>" + E(t.CanhBao) + "</div>";
            h += "<section class='bq-the'><div class='bq-dau'><h3><i class='fas fa-certificate' aria-hidden='true'></i>Bản quyền phần mềm</h3><span class='bq-chip " + mau + "'>" + E(TEN[t.TrangThai] || t.TenTrangThai || t.TrangThai || "") + "</span></div>";
            if (t.LyDo && t.TrangThai !== "ACTIVE") h += "<p class='bq-ghi'>" + E(t.LyDo) + "</p>";
            if (!rutGon) {
                var soNgay = t.ConNgay == null ? "" : (t.ConNgay < 0 ? "Quá hạn " + (-t.ConNgay) + " ngày" : t.ConNgay + " ngày");
                var dangDung = t.SoTaiKhoan != null ? " <small style='display:inline'>(đang hoạt động " + E(t.SoTaiKhoan) + ")</small>" : "";
                h += "<div class='bq-o'>" +
                    o1("Đơn vị", E(t.CustomerName || "")) + o1("Gói", E(t.PlanName || "")) +
                    o1("Số tài khoản tối đa", (t.MaxUsers ? E(t.MaxUsers) : "Không giới hạn") + dangDung) +
                    o1("Ngày hết hạn", E(NG(t.ExpireDate))) + o1("Số ngày còn lại", E(soNgay), "so") +
                    o1("Định danh máy chủ (bound)", E(t.Bound || "")) + o1("Kiểm lúc", E(NG(t.LucKiem, "HH:mm:ss dd/MM/yyyy"))) +
                    o1("Nhớ tạm trên RAM đến", E(NG(t.NhoDen, "HH:mm:ss dd/MM/yyyy"))) +
                    // 06/12/2026 — CSDL theo dòng bản quyền (cột KetNoi trên Sheet): chỉ tên CSDL + tên chuỗi, không bao giờ có chuỗi kết nối
                    o1("Cơ sở dữ liệu", t.CsdlRieng ? E(t.CsdlRieng) + " <small style='display:inline'>(" + E(t.KetNoiTen || "chuỗi sb1 trên Sheet") + ")</small>" : "Mặc định (DatabaseContext)", t.LoiKetNoi ? "loi" : "") + "</div>";
                var cheDo = t.BoQua ? "Bỏ qua kiểm tra (" + E(t.LyDoBoQua) + ")" : (t.Enforce ? "Đang <b>chặn</b> khi Google không cho phép" : "Chỉ <b>cảnh báo</b> — nhà cung cấp bật cột «Chặn» trên Google Sheet để chặn");
                h += "<p class='bq-ghi'>Chế độ: " + cheDo + " · Tên miền đang mở: <b>" + E(t.Host || location.hostname) + "</b> · Máy chủ: <b>" + E(t.MayChu || "") + "</b>" +
                    " · Máy chủ bản quyền: " + (t.CoApiUrl ? "Google Sheet" : "<b>chưa gắn</b>") + " · Kết quả được phép nhớ " + E(t.CacheMinutes || 15) + " phút trên RAM; " +
                    "không lưu khoá / thông tin bản quyền vào CSDL hay ổ đĩa. Kích hoạt, gia hạn, khoá: nhà cung cấp làm trên Google Sheets.</p>" +
                    "<div class='bq-nut'><button type='button' class='btn' data-kiemlai><i class='fas fa-sync-alt' aria-hidden='true'></i> Kiểm tra lại ngay</button></div>";
            } else h += "<p class='bq-ghi'>Liên hệ quản trị hệ thống nếu phần mềm bị khoá.</p>";
            $r.html(h + "</section></div>");
        }
        $r.on("click", "[data-kiemlai]", function () {
            var $b = $(this).prop("disabled", true);
            try { sessionStorage.removeItem("sbBqCanhBao"); } catch (e) { }
            tai("kiemlai").always(function () { $b.prop("disabled", false); });
        });
        tai();
    }
    w.SBBanQuyen = { mount: mount };
})(window, jQuery);
