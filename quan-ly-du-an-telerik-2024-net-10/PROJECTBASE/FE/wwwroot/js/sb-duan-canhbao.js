/* =====================================================================================================================
   15/12/2026 — CẢNH BÁO DỰ ÁN: TIẾN ĐỘ · CHI PHÍ · DÒNG TIỀN (DOCUMENTS/CongViec/DeXuat_AI_CanhBao_TienDo_TaiChinh_15-12.md)
   Nguồn: sp_DUAN_CanhBao qua /ChiPhiDuAn/LaiLoApi/cb-* — cảnh báo tính bằng QUY TẮC SQL (miễn phí); AI chỉ «✨ Diễn giải» khi bấm.
   · SBCanhBaoDA.kiem(el, {duAnId, congViecId, nguoiIds, tuNgay, denNgay, gioDuKien, an:[mã bỏ qua]})
       dải đỏ / vàng khi tạo / sửa việc — KHÔNG BAO GIỜ chặn lưu; không có cờ / lỗi → ẩn.
   · SBCanhBaoDA.ganForm({khung, duAn, nguoi, tu, den, gio, congViecId, an}) đọc ô (Kendo hoặc ô thường), tự kiểm lại khi đổi (chờ 0,6 giây).
   · SBCanhBaoDA.hop(nhom) hộp «Cảnh báo dự án» 3 tab theo 3 chức năng SYS_MENU (Tiến độ · Chi phí – Kế toán · Dòng tiền – Tài chính),
       admin bật / tắt ở /VaiTro; chuông bản tin mở bằng ?sbcbda=tiendo|chiphi|dongtien (site.js).
   ===================================================================================================================== */
(function (w, $) {
    "use strict";
    if (w.SBCanhBaoDA) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var RONG = "00000000-0000-0000-0000-000000000000";
    var NHOM = { TIENDO: ["Tiến độ", "fa-calendar-times"], CHIPHI: ["Chi phí – Kế toán", "fa-file-invoice-dollar"], DONGTIEN: ["Dòng tiền – Tài chính", "fa-hand-holding-usd"] };
    var MUC = { DO: ["cbda-do", "Đỏ", "fa-times-circle"], VANG: ["cbda-vang", "Vàng", "fa-exclamation-circle"] };

    function goi(ten, duLieu) {
        return $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/" + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(duLieu || {}), global: false })
            .then(function (r) { if (!r || !r.Success) return $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise(); return r.Result; },
                  function (x) { return $.Deferred().reject(x && x.status === 403 ? "Không có quyền." : "Lỗi kết nối.").promise(); });
    }
    function ngay(v) {
        if (!v) return null;
        if (v instanceof Date) return isNaN(v) ? null : v.getFullYear() + "-" + ("0" + (v.getMonth() + 1)).slice(-2) + "-" + ("0" + v.getDate()).slice(-2);
        var s = String(v), m = s.match(/^(\d{4})-(\d{2})-(\d{2})/); if (m) return m[0];
        m = s.match(/^(\d{1,2})\/(\d{1,2})\/(\d{4})/); if (m) return m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2);
        return null;
    }
    function hopThoai(tieuDe, html) {
        $(".cbda-nen").remove();
        var $n = $("<div class='cbda-nen' role='presentation'><div class='cbda-hop' role='dialog' aria-modal='true' aria-label='" + E(tieuDe.replace(/<[^>]+>/g, "")) + "'>" +
            "<div class='cbda-hop__dau'><b>" + tieuDe + "</b><button type='button' class='cbda-x' data-cbda-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
            "<div class='cbda-hop__than'>" + html + "</div></div></div>").appendTo("body");
        var dong = function () { $n.remove(); $(document).off("keydown.cbdahop"); };
        $n.on("click", function (e) { if (e.target === this) dong(); }).on("click", "[data-cbda-dong]", dong);
        $(document).on("keydown.cbdahop", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } });
        return $n;
    }

    /* ---------- ✨ Diễn giải (AI — chỉ khi bấm, lưu lại trong ngày) ---------- */
    function dienGiai($o, duAnId, lamMoi) {
        $o.prop("hidden", false).html("<p class='cbda-cho'><i class='fas fa-circle-notch fa-spin'></i> AI đang đọc các cảnh báo…</p>");
        goi("cb-ai", { DuAnId: duAnId, Lenh: lamMoi ? "LAMMOI" : null }).done(function (k) {
            k = k || {};
            $o.html("<div class='cbda-ai'><i class='fas fa-magic'></i><div><p>" + E(k.NoiDung || "").replace(/\n/g, "<br>") + "</p>" +
                "<small>" + (k.Ai ? "Diễn giải bởi " + E(k.Ai) + (k.Luc ? " lúc " + E(k.Luc) : "") + " · " : "") + "số liệu từ quy tắc hệ thống, AI không đổi số" +
                (k.Ai ? " · <button type='button' class='cbda-lk' data-cbda-hoilai>Hỏi lại</button>" : "") + "</small></div></div>");
            $o.find("[data-cbda-hoilai]").on("click", function () { dienGiai($o, duAnId, true); });
        }).fail(function (m) {
            $o.html("<p class='cbda-cho is-loi'>" + (m === "CHUA_BAT" ? "Trợ lý AI chưa được bật (Cấu hình chung › Claude hỗ trợ công việc) — các cảnh báo ở trên vẫn đủ để xử lý." : E(m)) + "</p>");
        });
    }

    /* ---------- dải cảnh báo khi tạo / sửa việc ---------- */
    var _hen = {};
    function kiem(el, o) {
        var $el = $(el); if (!$el.length) return;
        o = o || {};
        var da = String(o.duAnId || "");
        if (!da || da === RONG) { $el.prop("hidden", true).empty(); return; }
        var nguoi = $.grep($.isArray(o.nguoiIds) ? o.nguoiIds : (o.nguoiIds ? [o.nguoiIds] : []), function (x) { return x && x !== RONG; });
        var du = { CongViecId: o.congViecId && o.congViecId !== RONG ? o.congViecId : null, NguoiIds: nguoi, TuNgay: ngay(o.tuNgay), DenNgay: ngay(o.denNgay), GioDuKien: o.gioDuKien != null && o.gioDuKien !== "" ? Number(o.gioDuKien) : null };
        var khoa = da + "|" + JSON.stringify(du); $el.data("cbdaKhoa", khoa);
        goi("cb-kiemviec", { DuAnId: da, DanhSach: JSON.stringify(du) }).done(function (k) {
            if ($el.data("cbdaKhoa") !== khoa) return;
            var an = o.an || [], co = $.grep((k && k.Co) || [], function (c) { return an.indexOf(c.Ma) < 0; });
            if (!co.length) { $el.prop("hidden", true).empty(); return; }
            var soDo = $.grep(co, function (c) { return c.Muc === "DO"; }).length, soVang = co.length - soDo;
            var dong = function (c) { var m = MUC[c.Muc] || MUC.VANG; return "<li class='" + m[0] + "'><i class='fas " + m[2] + "'></i><span><em>" + E((NHOM[c.Nhom] || [""])[0]) + "</em> " + E(c.NoiDung) + "</span></li>"; };
            $el.prop("hidden", false).html(
                "<div class='cbda-dai " + (soDo ? "cbda-do" : "cbda-vang") + "' role='status'>" +
                "<div class='cbda-dai__dau'><i class='fas fa-exclamation-triangle cbda-ic'></i><div class='cbda-dai__tt'><b>Lưu ý về dự án " + E(k.MaDuAn || "") + "</b>" +
                "<small>" + (soDo ? soDo + " đỏ" : "") + (soDo && soVang ? " · " : "") + (soVang ? soVang + " vàng" : "") + " — chỉ để lưu ý, vẫn lưu việc bình thường.</small></div>" +
                "<div class='cbda-nuts'>" + (k.CoAi ? "<button type='button' class='btn btn-sm cbda-nut' data-cbda-ai><i class='fas fa-magic'></i> Diễn giải</button>" : "") +
                (k.XemCanhBao ? "<button type='button' class='btn btn-sm cbda-nut' data-cbda-tatca title='Mọi dự án có cảnh báo trong phạm vi của bạn'><i class='fas fa-list'></i> Tất cả cảnh báo</button>" : "") + "</div></div>" +
                "<ul class='cbda-ds'>" + co.slice(0, 4).map(dong).join("") + "</ul>" +
                (co.length > 4 ? "<details class='cbda-them'><summary>Xem thêm " + (co.length - 4) + " cảnh báo</summary><ul class='cbda-ds'>" + co.slice(4).map(dong).join("") + "</ul></details>" : "") +
                "<div class='cbda-aio' hidden></div></div>");
            $el.find("[data-cbda-ai]").on("click", function () { dienGiai($el.find(".cbda-aio"), da, false); });
            $el.find("[data-cbda-tatca]").on("click", function () { hop(co[0] && co[0].Nhom === "TIENDO" ? "tiendo" : ""); });
        }).fail(function () { if ($el.data("cbdaKhoa") === khoa) $el.prop("hidden", true).empty(); });
    }

    function tim(sel, $goc) { var $o = typeof sel === "string" && $goc ? $goc.find(sel) : $(); return $o.length ? $o : $(sel); }
    function doc(sel, $goc) {
        if (!sel) return null;
        var $o = tim(sel, $goc); if (!$o.length) return null;
        var wd = $o.data("kendoMultiSelect") || $o.data("kendoDropDownList") || $o.data("kendoComboBox") || $o.data("kendoDatePicker") || $o.data("kendoDateTimePicker") || $o.data("kendoNumericTextBox");
        return wd ? wd.value() : $o.val();
    }
    function ganForm(o) {
        o = o || {};
        var $goc = o.goc ? $(o.goc) : null, id = String(o.khung);
        var chay = function () {
            clearTimeout(_hen[id]);
            _hen[id] = setTimeout(function () {
                kiem(tim(o.khung, $goc), {
                    duAnId: doc(o.duAn, $goc), congViecId: typeof o.congViecId === "function" ? o.congViecId() : o.congViecId,
                    nguoiIds: doc(o.nguoi, $goc), tuNgay: doc(o.tu, $goc), denNgay: doc(o.den, $goc), gioDuKien: doc(o.gio, $goc), an: o.an
                });
            }, 600);
        };
        $.each([o.duAn, o.nguoi, o.tu, o.den, o.gio], function (_, s) {
            if (!s) return;
            var $o = tim(s, $goc); if (!$o.length) return;
            $o.off(".cbda").on("change.cbda", chay);
            var wd = $o.data("kendoMultiSelect") || $o.data("kendoDropDownList") || $o.data("kendoComboBox") || $o.data("kendoDatePicker") || $o.data("kendoDateTimePicker") || $o.data("kendoNumericTextBox");
            if (wd && !$o.data("cbdaGan")) { $o.data("cbdaGan", 1); wd.bind("change", chay); }
        });
        chay();
        return chay;
    }

    /* ---------- hộp «Cảnh báo dự án» theo bộ phận ---------- */
    function hop(nhom) {
        var $n = hopThoai("<i class='fas fa-shield-alt'></i> Cảnh báo dự án", "<p class='cbda-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang đọc cảnh báo…</p>");
        var $b = $n.find(".cbda-hop__than"), tab = String(nhom || "").toUpperCase(), loc = "";
        function ve(d) {
            d = d || {};
            if (!d.Quyen) {
                $b.html("<div class='cbda-trong'><i class='fas fa-lock'></i><p>Bạn chưa được phân chức năng «Cảnh báo dự án · Tiến độ / Chi phí – Kế toán / Dòng tiền – Tài chính».<br>Quản trị bật ở Phân quyền (/VaiTro).</p></div>");
                return;
            }
            var coTab = $.grep(["TIENDO", "CHIPHI", "DONGTIEN"], function (t) { return d[{ TIENDO: "TienDo", CHIPHI: "ChiPhi", DONGTIEN: "DongTien" }[t]]; });
            if (coTab.indexOf(tab) < 0) tab = coTab[0];
            var ds = d.Ds || [];
            var dem = function (t, m) { return $.grep(ds, function (x) { return x.Nhom === t && (!m || x.Muc === m); }).length; };
            var pv = tab === "TIENDO" ? d.PhamViTienDo : d.PhamViTaiChinh;
            var cua = $.grep(ds, function (x) { return x.Nhom === tab && (!loc || x.Muc === loc); });
            // gom theo dự án: đỏ trước
            var theoDa = {}, thuTu = [];
            $.each(cua, function (_, x) { if (!theoDa[x.DuAnId]) { theoDa[x.DuAnId] = { x: x, co: [] }; thuTu.push(x.DuAnId); } theoDa[x.DuAnId].co.push(x); });
            thuTu.sort(function (a, b) { var da = $.grep(theoDa[a].co, function (c) { return c.Muc === "DO"; }).length, db = $.grep(theoDa[b].co, function (c) { return c.Muc === "DO"; }).length; return db - da; });
            $b.html(
                "<div class='cbda-tab' role='tablist'>" + coTab.map(function (t) {
                    return "<button type='button' role='tab' class='cbda-tab__nut" + (t === tab ? " is-chon" : "") + "' aria-selected='" + (t === tab) + "' data-tab='" + t + "'><i class='fas " + NHOM[t][1] + "'></i> " + NHOM[t][0] +
                        " <span class='cbda-so" + (dem(t, "DO") ? " is-do" : "") + "'>" + dem(t) + "</span></button>";
                }).join("") + "</div>" +
                "<div class='cbda-thanh'><div class='cbda-loc' role='group' aria-label='Lọc theo mức'>" +
                "<button type='button' class='btn btn-sm cbda-nut" + (!loc ? " is-chon" : "") + "' data-loc=''>Tất cả</button>" +
                "<button type='button' class='btn btn-sm cbda-nut" + (loc === "DO" ? " is-chon" : "") + "' data-loc='DO'><i class='fas fa-times-circle cbda-do-chu'></i> Đỏ " + dem(tab, "DO") + "</button>" +
                "<button type='button' class='btn btn-sm cbda-nut" + (loc === "VANG" ? " is-chon" : "") + "' data-loc='VANG'><i class='fas fa-exclamation-circle cbda-vang-chu'></i> Vàng " + dem(tab, "VANG") + "</button></div>" +
                "<small class='cbda-ghi'>" + (pv === "TAT" ? "Mọi dự án" : "Dự án bạn chủ trì / có thẩm quyền") + (d.Lan ? " · tính lúc " + E(d.Lan) : "") + "</small>" +
                "<button type='button' class='btn btn-sm cbda-nut' data-cbda-lammoi title='Tính lại theo số liệu hiện tại'><i class='fas fa-sync-alt'></i> Làm mới</button></div>" +
                (thuTu.length ? "<div class='cbda-cuon'>" + thuTu.map(function (id) {
                    var g = theoDa[id], x = g.x, coDo = $.grep(g.co, function (c) { return c.Muc === "DO"; }).length;
                    return "<section class='cbda-da " + (coDo ? "cbda-do" : "cbda-vang") + "'><div class='cbda-da__dau'><div><b>" + E(x.MaDuAn || "") + "</b> <span>" + E(x.TenDuAn || "") + "</span>" +
                        (x.ChuTri ? "<small>Chủ trì: " + E(x.ChuTri) + "</small>" : "") + "</div><div class='cbda-nuts'>" +
                        "<button type='button' class='btn btn-sm cbda-nut' data-cbda-ai='" + E(id) + "'><i class='fas fa-magic'></i> Diễn giải</button>" +
                        "<a class='btn btn-sm cbda-nut' href='" + E(x.Url || ("/QuanLyDuAn/Index#sbxem=" + id)) + "' target='_blank' rel='noopener' title='Mở chỗ xử lý'><i class='fas fa-external-link-alt'></i></a></div></div>" +
                        "<ul class='cbda-ds'>" + g.co.map(function (c) {
                            var m = MUC[c.Muc] || MUC.VANG;
                            return "<li class='" + m[0] + "'><i class='fas " + m[2] + "'></i><span>" + E(c.NoiDung) + "</span>" + (c.Url && c.Url !== x.Url ? " <a class='cbda-lk' href='" + E(c.Url) + "' target='_blank' rel='noopener'>Mở</a>" : "") + "</li>";
                        }).join("") + "</ul><div class='cbda-aio' hidden></div></section>";
                }).join("") + "</div>"
                    : "<div class='cbda-trong'><i class='fas fa-check-circle'></i><p>Không có cảnh báo " + E(NHOM[tab][0].toLowerCase()) + (loc ? " mức " + MUC[loc][1].toLowerCase() : "") + ".</p></div>"));
            $b.find("[data-tab]").on("click", function () { tab = this.getAttribute("data-tab"); loc = ""; ve(d); });
            $b.find("[data-loc]").on("click", function () { loc = this.getAttribute("data-loc"); ve(d); });
            $b.find("[data-cbda-lammoi]").on("click", function () { $(this).prop("disabled", true).find("i").addClass("fa-spin"); goi("cb-tinh", {}).done(ve).fail(loi); });
            $b.find("[data-cbda-ai]").on("click", function () { dienGiai($(this).closest(".cbda-da").find(".cbda-aio"), this.getAttribute("data-cbda-ai"), false); });
        }
        function loi(m) { $b.html("<p class='cbda-cho is-loi'>" + E(m) + "</p>"); }
        goi("cb-ds", {}).done(ve).fail(loi);
        return $n;
    }

    w.SBCanhBaoDA = { kiem: kiem, ganForm: ganForm, hop: hop };
})(window, jQuery);
