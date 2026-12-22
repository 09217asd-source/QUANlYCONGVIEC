/* [06/12/2026] Hồ sơ nhân sự — Số điện thoại + CCCD BẮT BUỘC khi THÊM MỚI (chủ dự án quyết 06/12).
 * Nạp bằng 1 dòng cuối Views/QuanLyNhanSu/ThongTinNhanSu/PopupDetail.cshtml (chạy lại mỗi lần popup nạp).
 * - Thêm mới (#IsEdit = false — đúng nhánh FE Post gọi insert): thiếu / sai dạng → CHẶN lưu bằng luật của kendoValidator
 *   sẵn có của form → cơ chế sẵn có tự chuyển tab Thông tin chung + mở khối thu gọn + cuộn tới; ở đây thêm focus ô + thông báo.
 * - Sửa hồ sơ cũ / Thay đổi hồ sơ cá nhân: thiếu / sai dạng → chỉ CẢNH BÁO ĐỎ (viền đỏ + dòng nhắc), VẪN cho lưu.
 * - Chuẩn hoá khi rời ô: SĐT bỏ dấu cách/chấm/gạch, +84 → 0; CCCD bỏ dấu cách/chấm/gạch.
 * - BE kiểm lại: PostThongTinNhanSuRequestValidator (khi !IsEdit) + ThongTinNhanSuService.Insert (kèm CCCD trùng hồ sơ khác).
 * Trang đăng ký QR có kiểm riêng — không đụng. */
(function (w, $) {
    "use strict";
    if (!$) return;

    function chuanCCCD(s) { return $.trim(s || "").replace(/[\s.\-]/g, ""); }
    function chuanSDT(s) {
        var t = $.trim(s || "").replace(/[\s.\-()]/g, "");
        if (/^\+84/.test(t)) t = "0" + t.slice(3);
        else if (/^84\d{9}$/.test(t)) t = "0" + t.slice(2);
        return t;
    }
    var O = {
        CCCD: {
            chuan: chuanCCCD,
            hopLe: function (v) { return /^(\d{9}|\d{12})$/.test(v); },
            thieu: "Thêm mới hồ sơ: bắt buộc nhập Số CCCD",
            sai: "Số CCCD phải đúng 12 chữ số (hoặc CMND cũ 9 chữ số)",
            nhacThieu: "Hồ sơ chưa có số CCCD — nên bổ sung (vẫn lưu được).",
            nhacSai: "Số CCCD chưa đúng 12 chữ số (hoặc CMND 9 số) — nên kiểm tra lại (vẫn lưu được)."
        },
        SoDienThoai: {
            chuan: chuanSDT,
            hopLe: function (v) { return /^0\d{9}$/.test(v); },
            thieu: "Thêm mới hồ sơ: bắt buộc nhập Số điện thoại di động",
            sai: "Số điện thoại phải gồm 10 chữ số, bắt đầu bằng 0",
            nhacThieu: "Hồ sơ chưa có số điện thoại — nên bổ sung (vẫn lưu được).",
            nhacSai: "Số điện thoại chưa đúng 10 số bắt đầu bằng 0 — nên kiểm tra lại (vẫn lưu được)."
        }
    };

    function datGiaTri($i, v) {
        var tb = $i.data("kendoTextBox");
        if (tb) tb.value(v); else $i.val(v);
    }
    function loiCua(id, $i) {   // "" = đạt; "thieu" | "sai"
        var c = O[id], v = c.chuan($i.val());
        if (!v) return "thieu";
        return c.hopLe(v) ? "" : "sai";
    }
    function khung($i) { var $k = $i.parent(".k-textbox, .k-widget"); return $k.length ? $k : $i; }

    function cssMotLan() {
        if (document.getElementById("sbNsBatBuocCss")) return;
        $("<style id='sbNsBatBuocCss'>" +
            "#frmThongTinNhanSu .sb-ns-canhbao:not(#_){border-color:var(--danger,#dc3545)!important;box-shadow:0 0 0 1px var(--danger,#dc3545)!important;}" +
            "#frmThongTinNhanSu .sb-ns-nhac{display:block;margin-top:3px;color:var(--danger,#dc3545);font-size:12px;line-height:1.4;}" +
            "#frmThongTinNhanSu .sb-ns-nhac i{margin-right:4px;}" +
            "</style>").appendTo(document.head);
    }

    function khoiTao($form) {
        if (!$form.length || $form.data("sbNsBb")) return true;
        var v = $form.data("kendoValidator");
        if (!v) return false;
        $form.data("sbNsBb", 1);
        cssMotLan();

        var laSua = /^true$/i.test($form.find("#IsEdit").val() || "") || /^true$/i.test($form.find("#IsChangeProfile").val() || "");

        // chuẩn hoá khi rời ô
        $.each(O, function (id, c) {
            $form.find("#" + id).on("change.sbNsBb blur.sbNsBb", function () {
                var $i = $(this), g = c.chuan($i.val());
                if (g !== ($i.val() || "")) datGiaTri($i, g);
                if (laSua) veCanhBao();
            });
        });

        if (laSua) {
            // ===== SỬA: chỉ cảnh báo đỏ, không chặn =====
            var veCanhBao = function () {
                $.each(O, function (id, c) {
                    var $i = $form.find("#" + id); if (!$i.length) return;
                    var loi = loiCua(id, $i), $k = khung($i), $n = $k.nextAll(".sb-ns-nhac").first();
                    $k.toggleClass("sb-ns-canhbao", !!loi);
                    if (!loi) { $n.remove(); return; }
                    var chu = loi === "thieu" ? c.nhacThieu : c.nhacSai;
                    if (!$n.length) $n = $("<span class='sb-ns-nhac' role='note'></span>").insertAfter($k);
                    $n.html("<i class='fas fa-exclamation-triangle' aria-hidden='true'></i>" + chu);
                });
            };
            w.sbNsVeCanhBao = veCanhBao;
            $form.on("input.sbNsBb", "#CCCD, #SoDienThoai", function () { clearTimeout($form.data("sbNsHen")); $form.data("sbNsHen", setTimeout(veCanhBao, 300)); });
            setTimeout(veCanhBao, 300); setTimeout(veCanhBao, 1200);   // Kendo gán giá trị xong
            return true;
        }

        // ===== THÊM MỚI: luật chặn lưu trong kendoValidator sẵn có =====
        v.options.rules = v.options.rules || {};
        v.options.messages = v.options.messages || {};
        $.each(O, function (id, c) {
            var khoa = "sbNsBb" + id;
            v.options.rules[khoa] = function (input) {
                if (!input.is("#" + id)) return true;
                var g = c.chuan(input.val());
                if (g && g !== (input.val() || "")) datGiaTri(input, g);
                return !!g && c.hopLe(g);
            };
            v.options.messages[khoa] = function (input) { return loiCua(id, input) === "thieu" ? c.thieu : c.sai; };
        });
        v.bind("validate", function (e) {
            if (e.valid) return;
            var ds = [];
            $.each(O, function (id, c) {
                var $i = $form.find("#" + id), loi = $i.length ? loiCua(id, $i) : "";
                if (loi) ds.push({ $i: $i, chu: loi === "thieu" ? "thiếu " + c.thieu.replace("Thêm mới hồ sơ: bắt buộc nhập ", "") : c.sai });
            });
            if (!ds.length) return;
            if (typeof w.showErrorNotify === "function")
                w.showErrorNotify("Chưa lưu được hồ sơ mới (bắt buộc SĐT + CCCD) — " + ds.map(function (x) { return x.chu; }).join("; ") + ".");
            // khối/tab đã được mở bởi cơ chế sẵn có → focus ô lỗi đầu tiên
            setTimeout(function () {
                var $tab = $('#nhanSuTab .nav-link[href="#tabThongTinChung"]');
                if ($tab.length && !$tab.hasClass("active")) $tab.trigger("click");
                ds[0].$i.closest(".ttns-muc").each(function () { if (w.ttnsMucMo) w.ttnsMucMo(this, true); });
                setTimeout(function () { try { ds[0].$i.trigger("focus"); } catch (er) { } }, 120);
            }, 150);
        });
        return true;
    }

    function chay() {
        var lan = 0;
        (function thu() {
            var $form = $("#frmThongTinNhanSu").last();
            if (khoiTao($form) || ++lan > 40) return;
            setTimeout(thu, 100);
        })();
    }
    $(chay);
})(window, window.jQuery);
