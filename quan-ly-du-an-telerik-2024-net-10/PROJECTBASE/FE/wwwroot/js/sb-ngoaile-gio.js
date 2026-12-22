/* 12/12/2026 — ĐỢT 3 «GỢI Ý XEM LẠI GIỜ CÔNG» (rà soát công việc theo bộ chuẩn + đối chiếu chấm công)
   Báo cáo: DOCUMENTS/DuAn/RaSoat_CongViec_BoChuan_ChamCong_12-12.md mục 5.3 / 5.7 · SQL: DOCUMENTS/DuAn/ngoaile_giocong_dot3_12-12.sql (dbo.sp_CV_NgoaiLe)
   Nguyên tắc chủ dự án: LINH HOẠT giờ công, KHÔNG siết nhân viên — chỉ gợi ý (màu trung tính), không chặn, không trừ điểm / tiền,
   không đổi giờ đã khai. Người làm: «Không cần» / «Ghi giải thích» (không bắt buộc). Người quản lý trực tiếp: chỉ mục lệch LỚN và lặp lại,
   «Chấp nhận» / «Ghi điều chỉnh» (ghi nhận số giờ nên tính — tham khảo), hàng loạt; hoàn tác / phục hồi theo lần.
   Dùng: SBNgoaiLeGio.mo(khung) — gắn dưới «Bảng giờ công tuần» ở Trang chủ › «Công của tôi». Gọi /ChamCongNhanVien/ChamNhanhApi/nl-*.
   Liên kết sâu: #sbNgoaiLeGio (của tôi) · #sbNgoaiLeGio-phong (cần xem cùng nhân viên). */
(function (w, $) {
    "use strict";
    if (!$ || w.SBNgoaiLeGio) return;
    var API = "/ChamCongNhanVien/ChamNhanhApi/";
    function api(l, d) {
        return $.ajax({ url: API + l, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function () { return $.Deferred().reject("Không kết nối được máy chủ."); });
    }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, loi) {
        if (w.kendo && $.fn.kendoNotification) {
            var $n = $("#sbNlgTb"); if (!$n.length) $n = $("<span id='sbNlgTb'></span>").appendTo("body");
            var n = $n.data("kendoNotification") || $n.kendoNotification({ position: { top: 70, right: 16 }, autoHideAfter: 3500 }).data("kendoNotification");
            n.show(m, loi ? "error" : "success");
        } else alert(m);
    }
    var g = function (n) { n = Number(n || 0); return (Math.round(n * 10) / 10).toLocaleString("vi-VN"); };
    var LOAI = {
        VUOT_COMAT: ["Giờ khai cao hơn có mặt", "fa-balance-scale"], KHONG_CC: ["Ngày chưa thấy chấm công", "fa-user-clock"],
        OT_KHONG_CM: ["OT ngày nghỉ chưa thấy chấm công", "fa-moon"], TRUNG: ["Dòng giờ trùng", "fa-clone"],
        DONG_GOP: ["Dòng gộp nhiều giờ", "fa-layer-group"], NGAY_SAU: ["Ghi cho ngày sau", "fa-calendar-plus"], CHUNG_CHUNG: ["Việc tên chung", "fa-tags"]
    };
    var TT = { MO: "Cần xem", BOQUA: "Không cần", GIAITRINH: "Đã giải thích", CHAPNHAN: "Đã chấp nhận", DIEUCHINH: "Đã ghi điều chỉnh", HET: "Đã tự hết (đã sửa)" };
    var thangVi = function (t) { return t ? t.slice(5) + "/" + t.slice(0, 4) : ""; };

    function css() {
        if (document.getElementById("sbNlgCss")) return;
        var s = document.createElement("style"); s.id = "sbNlgCss";
        s.textContent =
            ".nlg{display:flex;flex-direction:column;gap:10px}" +
            ".nlg-dau{display:flex;flex-wrap:wrap;align-items:center;gap:8px}" +
            ".nlg-dau h3{margin:0 8px 0 0;font-size:16px;font-weight:700;color:var(--text-title-color,#1f2937);line-height:41px}" +
            ".nlg-gat{display:inline-flex;gap:4px;padding:4px;border-radius:12px;background:var(--bg-table-header,#f1f5f9);max-width:100%;overflow-x:auto}" +
            ".nlg-gat button{min-height:41px;min-width:max-content;padding:0 14px;border:0;border-radius:var(--sb-bo-o,8px);background:transparent;color:var(--text-color,#374151);font-size:13px;font-weight:500}" +
            ".nlg-gat button.on{background:var(--color-white,#fff);color:var(--primary-color);box-shadow:0 1px 3px rgba(15,23,42,.12)}" +
            ".nlg-dau select,.nlg-dau input[type=month]{min-height:41px;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);padding:0 10px;font-size:13px;background:var(--color-white,#fff);color:var(--text-color,#374151)}" +
            ".nlg-ghichu{font-size:12.5px;color:var(--text-muted-color,#6b7280);line-height:1.5}" +
            ".nlg-hang{display:flex;flex-wrap:wrap;gap:8px;align-items:center}" +
            ".nlg-hang .btn,.nlg-muc .btn{min-height:41px;min-width:max-content;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--primary-color);font-size:13px;padding:0 12px}" +
            ".nlg-ds{display:grid;gap:8px;align-content:start;min-height:413px}" +
            ".nlg-rong{display:flex;align-items:center;justify-content:center;min-height:413px;border:1px dashed var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-khung,10px);color:var(--text-muted-color,#6b7280);font-size:14px;text-align:center;padding:16px}" +
            ".nlg-muc{border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-khung,10px);background:var(--color-white,#fff);padding:10px 12px;display:grid;grid-template-columns:auto 1fr;gap:4px 10px}" +
            ".nlg-muc.lon{border-left:4px solid var(--warning-color,#d97706)}" +
            ".nlg-muc .chk{grid-row:1/span 3;padding-top:2px}.nlg-muc .chk input{width:18px;height:18px}" +
            ".nlg-muc .dau{display:flex;flex-wrap:wrap;gap:6px;align-items:center;font-size:13px}" +
            ".nlg-nhan{display:inline-flex;align-items:center;gap:5px;font-size:12px;line-height:22px;padding:0 8px;border-radius:999px;background:var(--bg-table-header,#f1f4f8);color:var(--text-color,#374151);font-weight:600}" +
            ".nlg-nhan.lon{background:var(--warning-bg,rgba(217,119,6,.12));color:var(--color-warning-text,#92400e)}" +
            ".nlg-nhan.tt{font-weight:500;color:var(--text-muted-color,#6b7280)}" +
            ".nlg-muc .mota{font-size:13px;color:var(--text-color,#374151);line-height:1.5}" +
            ".nlg-muc .phu{font-size:12px;color:var(--text-muted-color,#6b7280)}.nlg-muc .phu a{color:var(--primary-color)}" +
            ".nlg-muc .gc{font-size:12.5px;color:var(--text-color,#374151);background:var(--bg-table-header,#f7f9fc);border-radius:var(--sb-bo-o,8px);padding:6px 10px}" +
            ".nlg-muc .nut{grid-column:2;display:flex;flex-wrap:wrap;gap:6px;margin-top:4px}" +
            ".nlg-hop{position:fixed;inset:0;z-index:10060;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".nlg-hop-k{background:var(--color-white,#fff);border-radius:var(--sb-bo-khung,10px);width:min(520px,100%);max-height:90vh;display:flex;flex-direction:column;box-shadow:0 10px 30px rgba(0,0,0,.2)}" +
            ".nlg-hop-dau{display:flex;align-items:center;gap:8px;padding:10px 14px;border-bottom:1px solid var(--border-color-grid,#e5e9ef)}.nlg-hop-dau b{flex:1;font-size:15px;color:var(--text-title-color,#1f2937)}" +
            ".nlg-hop-dau button{min-width:41px;min-height:41px;border:0;background:transparent;font-size:18px;color:var(--text-muted-color,#6b7280)}" +
            ".nlg-hop-than{padding:12px 14px;display:grid;gap:10px;overflow:auto}.nlg-hop-than label{display:grid;gap:4px;font-size:13px;margin:0}" +
            ".nlg-hop-than textarea,.nlg-hop-than input{min-height:41px;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);padding:8px 10px;font-size:13px;background:var(--color-white,#fff);color:var(--text-color,#374151)}" +
            ".nlg-hop-chan{display:flex;justify-content:flex-end;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color-grid,#e5e9ef)}" +
            ".nlg-hop-chan .btn{min-height:41px;min-width:max-content}" +
            "@media (max-width:767.98px){.nlg-hop{padding:0}.nlg-hop-k{width:100%;height:100%;max-height:none;border-radius:0}.nlg-hop-chan{margin-top:auto}.nlg-hop-chan .btn{flex:1 1 0}" +
            ".nlg-muc .nut .btn{flex:1 1 auto}.nlg-dau select,.nlg-dau input[type=month]{flex:1 1 140px}}";
        document.head.appendChild(s);
    }

    /* hộp nhập nhỏ (có ✕ / Esc / bấm nền) */
    function hop(tieuDe, noiDung, nutOk, xuLy) {
        var $m = $("<div class='nlg-hop' role='dialog' aria-modal='true'><div class='nlg-hop-k'><div class='nlg-hop-dau'><b></b><button type='button' aria-label='Đóng'>✕</button></div>" +
            "<div class='nlg-hop-than'></div><div class='nlg-hop-chan'><button type='button' class='btn btn-light nlg-huy'>Huỷ</button><button type='button' class='btn btn-primary nlg-ok'></button></div></div></div>");
        $m.find(".nlg-hop-dau b").text(tieuDe); $m.find(".nlg-hop-than").append(noiDung); $m.find(".nlg-ok").text(nutOk);
        var dong = function () { $(document).off("keydown.nlg"); $m.remove(); };
        $m.on("click", function (e) { if (e.target === $m[0]) dong(); });
        $m.find(".nlg-hop-dau button,.nlg-huy").on("click", dong);
        $(document).on("keydown.nlg", function (e) { if (e.key === "Escape") dong(); });
        $m.find(".nlg-ok").on("click", function () { var $b = $(this).prop("disabled", true); $.when(xuLy($m)).then(dong, function () { $b.prop("disabled", false); }); });
        $m.appendTo("body"); setTimeout(function () { $m.find("textarea,input").first().trigger("focus"); }, 30);
        return $m;
    }

    function mo(host) {
        host = $(host)[0]; if (!host) return; css();
        var st = { tab: /#sbNgoaiLeGio-phong/.test(location.hash) ? "phong" : "toi", tt: "CAN", thang: "", d: null, loLast: null };
        function tai() {
            $(host).find(".nlg-ds").html("<div class='nlg-rong'>Đang tải…</div>");
            api(st.tab === "phong" ? "nl-phong" : "nl-toi", { TrangThai: st.tt, Thang: st.thang || null }).then(function (d) { st.d = d; ve(); },
                function (m) {
                    if (st.tab === "phong") { st.tab = "toi"; return tai(); }
                    $(host).find(".nlg-ds").html("<div class='nlg-rong'>" + esc(m) + "</div>");
                });
        }
        function khung() {
            host.innerHTML = "<div class='nlg'><div class='nlg-dau'><h3><i class='fas fa-lightbulb' aria-hidden='true'></i> Gợi ý xem lại giờ công</h3>" +
                "<div class='nlg-gat' role='tablist'><button type='button' role='tab' data-tab='toi'>Của tôi</button><button type='button' role='tab' data-tab='phong' hidden>Cần xem cùng nhân viên</button></div>" +
                "<select class='nlg-tt' aria-label='Trạng thái'><option value='CAN'>Cần xem</option><option value='DAXL'>Đã xử lý</option><option value='HET'>Đã tự hết</option><option value='TATCA'>Tất cả</option></select>" +
                "<input type='month' class='nlg-thang' aria-label='Tháng' min='2024-01'></div>" +
                "<div class='nlg-tt-the'></div>" +
                "<div class='nlg-ghichu'></div><div class='nlg-hang'></div><div class='nlg-ds'></div></div>";
            var $h = $(host);
            $h.on("click", ".nlg-gat button", function () { st.tab = this.getAttribute("data-tab"); st.tt = "CAN"; $h.find(".nlg-tt").val("CAN"); tai(); });
            $h.on("change", ".nlg-tt", function () { st.tt = this.value; tai(); });
            $h.on("change", ".nlg-thang", function () { st.thang = this.value; tai(); });
            $h.on("change", ".nlg-all", function () { $h.find(".nlg-c").prop("checked", this.checked); demChon(); });
            $h.on("change", ".nlg-c", demChon);
            $h.on("click", "[data-hd]", function () { var $b = $(this), id = $b.closest(".nlg-muc").data("id"); hanhDong($b.data("hd"), id ? [id] : chon()); });
            $h.on("click", ".nlg-hoan", function () {
                if (!st.loLast) return;
                api("nl-phuchoi", { Lo: st.loLast }).then(function (r) { bao("Đã hoàn tác " + (r && r.SoPhucHoi || 0) + " mục."); st.loLast = null; tai(); }, function (m) { bao(m, true); });
            });
            $h.on("click", "a[data-cv]", function (e) { if (typeof w.showModal === "function") { e.preventDefault(); w.showModal(this.getAttribute("href"), "full"); } });
        }
        function chon() { return $(host).find(".nlg-c:checked").map(function () { return $(this).closest(".nlg-muc").data("id"); }).get(); }
        function demChon() { var n = chon().length; $(host).find(".nlg-nhieu").prop("disabled", !n).find("b").text(n); }
        function gui(hd, ids, gc, gio) {
            return api("nl-xl", { DanhSach: ids, HanhDong: hd, GhiChu: gc || null, Gio: gio == null ? null : gio }).then(function (r) {
                st.loLast = r && r.Lo; bao({ BOQUA: "Đã ẩn gợi ý.", GIAITRINH: "Đã lưu giải thích.", CHAPNHAN: "Đã chấp nhận.", DIEUCHINH: "Đã ghi điều chỉnh.", MOLAI: "Đã mở lại." }[hd] + " (" + (r && r.SoDong || 0) + ")");
                tai();
            }, function (m) { bao(m, true); return $.Deferred().reject(); });
        }
        function hanhDong(hd, ids) {
            if (!ids || !ids.length) return;
            if (hd === "GIAITRINH") {
                var $t = $("<label>Giải thích ngắn (người quản lý thấy khi xem)<textarea rows='3' maxlength='1000' placeholder='Ví dụ: làm tại cơ quan khách hàng, quên chấm công, đã sửa giờ…'></textarea></label>");
                return hop("Ghi giải thích" + (ids.length > 1 ? " cho " + ids.length + " mục" : ""), $t, "Lưu", function ($m) {
                    var v = $.trim($m.find("textarea").val()); if (!v) { bao("Ghi vài chữ giải thích.", true); return $.Deferred().reject(); }
                    return gui(hd, ids, v);
                });
            }
            if (hd === "DIEUCHINH") {
                var $f = $("<div style='display:grid;gap:10px'><p class='nlg-ghichu' style='margin:0'>Chỉ ghi nhận số giờ nên tính để tham khảo khi duyệt — không đổi giờ đã khai, không trừ điểm. Muốn sửa giờ thật, mở công việc và sửa dòng giờ.</p>" +
                    "<label>Số giờ nên tính<input type='number' min='0' step='0.5' class='nlg-gio'></label><label>Lý do<textarea rows='3' maxlength='1000'></textarea></label></div>");
                return hop("Ghi điều chỉnh" + (ids.length > 1 ? " cho " + ids.length + " mục" : ""), $f, "Lưu", function ($m) {
                    var gio = parseFloat($m.find(".nlg-gio").val()), v = $.trim($m.find("textarea").val());
                    if (isNaN(gio) || gio < 0 || !v) { bao("Nhập số giờ và lý do.", true); return $.Deferred().reject(); }
                    return gui(hd, ids, v, gio);
                });
            }
            gui(hd, ids);
        }
        function ve() {
            var d = st.d || {}, dem = d.Dem || {}, $h = $(host), phong = st.tab === "phong";
            $h.find(".nlg-gat button[data-tab=phong]").prop("hidden", !d.CoPhong).html("Cần xem cùng nhân viên" + (dem.PhongCan ? " <b class='nlg-nhan lon'>" + dem.PhongCan + "</b>" : ""));
            $h.find(".nlg-gat button").each(function () { var on = this.getAttribute("data-tab") === st.tab; $(this).toggleClass("on", on).attr("aria-selected", on); });
            if (w.SBTomTat) w.SBTomTat.ve($h.find(".nlg-tt-the")[0], phong ? [
                { so: dem.PhongCan || 0, nhan: "mục nên xem cùng nhân viên", icon: "user-friends", muc: dem.PhongCan ? "warn" : "", anKhi0: false },
                { so: dem.PhongNguoi || 0, nhan: "người", icon: "users", anKhi0: false }
            ] : [
                { so: dem.ToiCan || 0, nhan: "gợi ý cần xem", icon: "lightbulb", anKhi0: false, onClick: function () { st.tt = "CAN"; $h.find(".nlg-tt").val("CAN"); tai(); } },
                { so: dem.ToiLon || 0, nhan: "trưởng phòng sẽ xem cùng", icon: "user-friends", muc: dem.ToiLon ? "warn" : "" },
                { so: dem.ToiDaXl || 0, nhan: "đã xử lý", icon: "check", muc: "ok", onClick: function () { st.tt = "DAXL"; $h.find(".nlg-tt").val("DAXL"); tai(); } },
                { so: dem.ToiHet || 0, nhan: "đã tự hết sau khi sửa", icon: "magic", onClick: function () { st.tt = "HET"; $h.find(".nlg-tt").val("HET"); tai(); } }
            ], { sau: false });
            $h.find(".nlg-ghichu").html(phong
                ? "Chỉ mục <b>lệch lớn và lặp lại</b> trong tháng của người bạn quản lý (giờ khai cao hơn có mặt nhiều, nhiều ngày chưa thấy chấm công, dòng trùng). Xem cùng nhân viên rồi «Chấp nhận» hoặc ghi số giờ nên tính. <b>Không trừ điểm, không đổi giờ đã khai.</b>"
                : "Chỉ là <b>gợi ý để bạn tự xem lại</b> — không bắt buộc làm gì, không ảnh hưởng điểm hay lương. Sửa giờ trong công việc thì gợi ý tự hết ở lần quét sau; không cần thì bấm «Không cần». Mục có viền cam trưởng phòng sẽ xem cùng bạn — ghi vài chữ giải thích nếu cần.");
            var ds = d.Dong || [], laCan = st.tt === "CAN";
            $h.find(".nlg-hang").html((phong && laCan && ds.length ? "<label class='nlg-ghichu' style='display:inline-flex;align-items:center;gap:6px;min-height:41px;margin:0'><input type='checkbox' class='nlg-all' style='width:18px;height:18px'> Chọn tất cả</label>" +
                "<button type='button' class='btn nlg-nhieu' data-hd='CHAPNHAN' disabled><i class='fas fa-check-double' aria-hidden='true'></i> Chấp nhận đã chọn (<b>0</b>)</button>" : "") +
                (!phong && laCan && ds.some(function (x) { return x.Muc !== "LON"; }) ? "<label class='nlg-ghichu' style='display:inline-flex;align-items:center;gap:6px;min-height:41px;margin:0'><input type='checkbox' class='nlg-all' style='width:18px;height:18px'> Chọn tất cả</label>" +
                "<button type='button' class='btn nlg-nhieu' data-hd='BOQUA' disabled><i class='fas fa-eye-slash' aria-hidden='true'></i> Không cần — đã chọn (<b>0</b>)</button>" : "") +
                (st.loLast ? "<button type='button' class='btn nlg-hoan'><i class='fas fa-undo' aria-hidden='true'></i> Hoàn tác lần vừa rồi</button>" : ""));
            if (!ds.length) {
                $h.find(".nlg-ds").html("<div class='nlg-rong'>" + (laCan ? (phong ? "Không có mục nào cần xem cùng nhân viên." : "Không có gợi ý nào cần xem — cách khai giờ của bạn đang rất gọn.") : "Không có dữ liệu") + "</div>");
                return;
            }
            $h.find(".nlg-ds").html(ds.map(function (x) {
                var L = LOAI[x.Loai] || [x.Loai, "fa-info-circle"], lon = x.Muc === "LON";
                var chk = laCan && ((phong && lon) || (!phong && !lon)) ? "<span class='chk'><input type='checkbox' class='nlg-c' aria-label='Chọn mục này'></span>" : "<span class='chk'></span>";
                var nut = [];
                if (!phong) {
                    if (x.TrangThai === "MO" && !lon) nut.push("<button type='button' class='btn' data-hd='BOQUA'><i class='fas fa-eye-slash' aria-hidden='true'></i> Không cần</button>");
                    if (x.TrangThai === "MO") nut.push("<button type='button' class='btn' data-hd='GIAITRINH'><i class='fas fa-comment-dots' aria-hidden='true'></i> Ghi giải thích</button>");
                    if (x.TrangThai === "BOQUA" || x.TrangThai === "GIAITRINH") nut.push("<button type='button' class='btn' data-hd='MOLAI'><i class='fas fa-undo' aria-hidden='true'></i> Mở lại</button>");
                } else {
                    if (x.TrangThai === "MO" || x.TrangThai === "GIAITRINH") nut.push("<button type='button' class='btn' data-hd='CHAPNHAN'><i class='fas fa-check' aria-hidden='true'></i> Chấp nhận</button>",
                        "<button type='button' class='btn' data-hd='DIEUCHINH'><i class='fas fa-pen' aria-hidden='true'></i> Ghi điều chỉnh</button>");
                    if (x.TrangThai === "CHAPNHAN" || x.TrangThai === "DIEUCHINH") nut.push("<button type='button' class='btn' data-hd='MOLAI'><i class='fas fa-undo' aria-hidden='true'></i> Mở lại</button>");
                }
                var phu = [phong ? esc(x.HoTen) + (x.PhongBan ? " · " + esc(x.PhongBan) : "") : "", x.Ngay ? x.Ngay.split("-").reverse().join("/") : "Tháng " + thangVi(x.Thang),
                    x.CongViecId ? "<a href='/QuanLyCongViec/ShowViewPopup?id=" + encodeURIComponent(x.CongViecId) + "' data-cv='" + esc(x.CongViecId) + "'>" + esc(x.TenCongViec || "Mở công việc") + "</a>" : "",
                    x.DaChiLuong ? "tháng đã chi lương — chỉ tham khảo" : ""].filter(Boolean).join(" · ");
                return "<div class='nlg-muc" + (lon ? " lon" : "") + "' data-id='" + esc(x.Id) + "'>" + chk +
                    "<div class='dau'><span class='nlg-nhan" + (lon ? " lon" : "") + "'><i class='fas " + L[1] + "' aria-hidden='true'></i> " + esc(L[0]) + "</span>" +
                    (lon ? "<span class='nlg-nhan lon'>Nên xem cùng trưởng phòng</span>" : "") + (x.TrangThai !== "MO" ? "<span class='nlg-nhan tt'>" + esc(TT[x.TrangThai] || x.TrangThai) + (x.NguoiXuLy ? " · " + esc(x.NguoiXuLy) : "") + "</span>" : "") + "</div>" +
                    "<div class='mota'>" + esc(x.MoTa) + "</div><div class='phu'>" + phu + "</div>" +
                    (x.GhiChu || x.GioDieuChinh != null ? "<div class='gc' style='grid-column:2'>" + (x.GhiChu ? "<i class='fas fa-comment-dots' aria-hidden='true'></i> " + esc(x.GhiChu) : "") + (x.GioDieuChinh != null ? " · nên tính " + g(x.GioDieuChinh) + " giờ" : "") + "</div>" : "") +
                    (nut.length ? "<div class='nut'>" + nut.join("") + "</div>" : "") + "</div>";
            }).join(""));
            demChon();
        }
        khung(); tai();
        if (/#sbNgoaiLeGio/.test(location.hash)) setTimeout(function () { host.scrollIntoView({ behavior: "smooth", block: "start" }); }, 600);
    }
    w.SBNgoaiLeGio = { mo: mo };
})(window, window.jQuery);
