/* sb-ngay-vi.js — 06/12/2026: ô ngày / tháng / ngày-giờ TIẾNG VIỆT cho mọi màn.
   Ô gốc trình duyệt <input type="date|month|datetime-local"> hiện theo ngôn ngữ máy (vd «December 2026», «mm/dd/yyyy»)
   → tự đổi thành DatePicker / DateTimePicker Kendo văn hoá vi-VN (đã nạp ở _Layout): dd/MM/yyyy, «Tháng 12/2026», dd/MM/yyyy HH:mm.
   KHÔNG phải sửa mã màn cũ: ô gốc được ẩn nhưng vẫn ở nguyên chỗ, giữ id/name/lớp và giá trị ISO
   (yyyy-MM-dd · yyyy-MM · yyyy-MM-ddTHH:mm) → .val() / .value / FormData / serialize đọc như cũ; gán .val(x) hoặc .value = x
   thì ô hiển thị tự cập nhật; chọn ngày → phát sự kiện input + change trên ô gốc; form.reset() đồng bộ lại;
   disabled / readonly / min / max theo ô gốc; required + data-val GIỮ ở ô gốc (ô gốc chỉ thu nhỏ, không display:none) → kiểm hợp lệ, gửi BE, lưu DB y như trước.
   Ô giờ type="time" → TimePicker 24 giờ HH:mm (06/12). Không đổi: ô trong [data-no-vi] hoặc có data-no-vi; ô đã là widget Kendo; type="week"; ô đang focus (sửa tại chỗ); ô hiện rộng < 90px (ô sửa trong lưới).
*/
(function (w, $) {
    "use strict";
    if (!$ || w.SBNgayVi) return;
    var CHON = 'input[type="date"],input[type="month"],input[type="datetime-local"],input[type="time"]';
    var KIEU = {
        "date": { w: "kendoDatePicker", fmt: "dd/MM/yyyy", parse: ["dd/MM/yyyy", "d/M/yyyy", "dd-MM-yyyy", "ddMMyyyy", "yyyy-MM-dd"], iso: "yyyy-MM-dd", opt: {} },
        "month": { w: "kendoDatePicker", fmt: "'Tháng' MM/yyyy", parse: ["MM/yyyy", "M/yyyy", "'Tháng' MM/yyyy", "'Tháng' M/yyyy", "yyyy-MM"], iso: "yyyy-MM", opt: { start: "year", depth: "year" } },
        "time": { w: "kendoTimePicker", fmt: "HH:mm", parse: ["HH:mm", "H:mm", "HH:mm:ss", "HHmm"], iso: "HH:mm", opt: { interval: 15 } },
        "datetime-local": { w: "kendoDateTimePicker", fmt: "dd/MM/yyyy HH:mm", parse: ["dd/MM/yyyy HH:mm", "d/M/yyyy H:mm", "dd/MM/yyyy", "yyyy-MM-ddTHH:mm", "yyyy-MM-ddTHH:mm:ss"], iso: "yyyy-MM-ddTHH:mm", opt: { interval: 15 } }
    };
    var GOC = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value");

    function docIso(s, k) {
        if (!s) return null;
        if (k === "time") { var g = /^(\d{1,2}):(\d{2})/.exec(s); return g ? new Date(2000, 0, 1, +g[1], +g[2]) : null; }
        var m = /^(\d{4})-(\d{2})(?:-(\d{2}))?(?:T(\d{2}):(\d{2}))?/.exec(s);
        if (!m) return null;
        return new Date(+m[1], +m[2] - 1, k === "month" ? 1 : +(m[3] || 1), +(m[4] || 0), +(m[5] || 0));
    }
    function boQua(el) {
        return el.__sbNgayVi || el.hasAttribute("data-no-vi") || $(el).closest("[data-no-vi]").length ||
            $(el).data("kendoDatePicker") || $(el).data("kendoDateTimePicker") || $(el).data("kendoTimePicker") || $(el).data("thangVi") || $(el).parent().closest(".k-datepicker,.k-datetimepicker,.k-timepicker,.k-dateinput").length;
    }

    function doi(el) {
        if (boQua(el)) return;
        var k = el.type, c = KIEU[k]; if (!c || !$.fn[c.w]) return;
        // ô đang được gõ/sửa tại chỗ (vd sửa ngày trên dòng QLCV: tạo ô → focus → lưu khi blur/Enter) → giữ ô gốc, đổi sẽ làm ô tự đóng
        if (el === document.activeElement) return;
        var $g = $(el), dangDat = false;
        // ô gốc nằm lọt trong khung có viền sẵn (vd .sb-ky__khoang, nhãn .tqns-o): ô gốc không viền → ô Kendo cũng không viền, co theo chỗ
        var csG = w.getComputedStyle(el), lot = el.offsetParent !== null && parseFloat(csG.borderTopWidth) === 0 && parseFloat(csG.borderBottomWidth) === 0,
            rongGoc = el.offsetParent !== null ? el.getBoundingClientRect().width : 0;
        // ô sửa tí hon trong ô lưới (< 90px, không lọt khung) → giữ nguyên, ô Kendo sẽ làm vỡ dòng
        if (rongGoc > 0 && rongGoc < 90 && !lot) return;
        var $v = $('<input class="sb-ngayvi" autocomplete="off">').attr("aria-label", el.getAttribute("aria-label") || el.getAttribute("placeholder") || (k === "time" ? "Chọn giờ" : "Chọn ngày"));
        if (el.id) $v.attr("data-cho", el.id);
        $v.insertAfter($g);
        var opt = $.extend({}, c.opt, {
            format: c.fmt, parseFormats: c.parse, value: docIso(GOC.get.call(el), k),
            change: function () {
                if (dangDat) return;
                var t = this.value(), iso = t ? kendo.toString(t, c.iso) : "";
                if (GOC.get.call(el) === iso) return;
                GOC.set.call(el, iso);
                el.dispatchEvent(new Event("input", { bubbles: true }));
                el.dispatchEvent(new Event("change", { bubbles: true }));
            }
        });
        var mn = docIso(el.getAttribute("min"), k), mx = docIso(el.getAttribute("max"), k);
        if (mn) opt.min = mn; if (mx) opt.max = mx;
        $v[c.w](opt);
        var p = $v.data(c.w);
        el.__sbNgayVi = p; $g.data("sbNgayVi", p);
        // khung bọc: rộng như ô gốc (ô khối form-control / kt-input → đủ hàng)
        var rong = el.style.width || (/\b(form-control|kt-input|k-textbox)\b/.test(el.className) ? "100%" : "");
        p.wrapper.addClass("sb-ngayvi-w").css("width", rong);
        if (lot) {
            p.wrapper.addClass("sb-ngayvi-lot");
            if (!rong && rongGoc > 40) {
                // các ô cùng khung (Từ → Đến) chia đều: lấy độ rộng gốc lớn nhất (ô đổi trước làm hẹp chỗ của ô sau)
                var $ae = p.wrapper.siblings(".sb-ngayvi-lot").add(p.wrapper), cs = Math.max(rongGoc, k === "month" ? 165 : k === "date" ? 135 : 0);
                $ae.each(function () { cs = Math.max(cs, +($(this).data("sbCoSo") || 0)); });
                $ae.data("sbCoSo", cs).css({ width: "auto", flex: "1 1 " + Math.round(cs) + "px" });
            }
        }
        // ô tháng: thiếu chỗ cho «Tháng 12/2026» → rút gọn «12/2026»
        if (k === "month") {
            var vuaThang = function () {
                var hep = $v[0].clientWidth > 0 && $v[0].clientWidth < 118, f = hep ? "MM/yyyy" : c.fmt;
                if (p.options.format !== f) { var gt = p.value(); p.setOptions({ format: f }); p.value(gt); }
            };
            setTimeout(vuaThang, 0); $(w).on("resize", function () { clearTimeout(p.__hen); p.__hen = setTimeout(vuaThang, 150); });
        }
        if (el.style.minWidth) p.wrapper.css("min-width", el.style.minWidth);
        if (el.style.maxWidth) p.wrapper.css("max-width", el.style.maxWidth);
        $g.addClass("sb-ngayvi-goc");
        $g.attr("tabindex", "-1");

        function dongBo() {
            dangDat = true;
            try { p.value(docIso(GOC.get.call(el), k)); } finally { dangDat = false; }
        }
        function trangThai() {
            p.enable(!el.disabled);
            p.readonly(!!el.readOnly && !el.disabled);
            var a = docIso(el.getAttribute("min"), k), b = docIso(el.getAttribute("max"), k);
            if (a) p.min(a); if (b) p.max(b);
        }
        trangThai();
        // gán giá trị bằng code (jQuery .val() cũng đi qua .value) → cập nhật ô hiển thị
        try {
            Object.defineProperty(el, "value", {
                configurable: true,
                get: function () { return GOC.get.call(this); },
                set: function (v) { GOC.set.call(this, v); dongBo(); }
            });
        } catch (e) { }
        new MutationObserver(trangThai).observe(el, { attributes: true, attributeFilter: ["disabled", "readonly", "min", "max", "required"] });
        if (el.form) $(el.form).on("reset", function () { setTimeout(dongBo, 0); });
        // .focus() trên ô gốc (ô ẩn) → chuyển sang ô hiển thị
        $g.on("focus", function () { $v.trigger("focus"); });
    }

    function quet(goc) {
        if (!w.kendo || !kendo.ui || !kendo.ui.DatePicker) return;
        var $ds = $(goc || document).find(CHON);
        if (goc && goc.matches && goc.matches(CHON)) $ds = $ds.add(goc);
        $ds.each(function () { try { doi(this); } catch (e) { if (w.console) console.warn("sb-ngay-vi", e); } });
    }

    // CSS: ẩn ô gốc, ô hiển thị cao ≥41px theo chuẩn chung
    $("<style id='sb-ngay-vi-css'>").text(
        /* 06/12 (nhóm C): thêm bộ chọn có id — quy tắc form-control 100% !important của khung trang đè width:1px → ô gốc rộng theo popup, thân popup cuộn ngang */
        "input.sb-ngayvi-goc,html body :is(#idpagebodywrapper,*) input.sb-ngayvi-goc.sb-ngayvi-goc{position:absolute !important;left:0 !important;top:0 !important;max-width:1px !important;clip-path:inset(50%) !important;width:1px !important;height:1px !important;min-width:0 !important;min-height:0 !important;padding:0 !important;margin:0 !important;border:0 !important;opacity:0 !important;pointer-events:none !important;overflow:hidden !important}" +
        ".k-widget.sb-ngayvi-w{min-width:150px;max-width:100%;vertical-align:middle}" +
        ".k-widget.k-datetimepicker.sb-ngayvi-w{min-width:190px}.k-widget.k-timepicker.sb-ngayvi-w{min-width:92px}" +
                ".k-widget.sb-ngayvi-w.sb-ngayvi-lot{min-width:118px;border:0 !important;box-shadow:none !important;background:transparent !important}" +
        ".k-widget.sb-ngayvi-lot .k-picker-wrap{border:0 !important;box-shadow:none !important;background:transparent !important}" +
        ".k-widget.sb-ngayvi-lot .k-picker-wrap .k-input{min-height:0;height:37px !important;background:transparent !important}" +
        ".k-widget.k-datepicker.form-control,.k-widget.k-datetimepicker.form-control,.k-widget.k-timepicker.form-control{padding:0 !important;height:auto !important;min-height:41px}" +
        ".k-widget.k-datepicker .k-picker-wrap .k-input,.k-widget.k-datetimepicker .k-picker-wrap .k-input,.k-widget.k-timepicker .k-picker-wrap .k-input{padding-left:10px !important;padding-right:4px !important;padding-top:0 !important;padding-bottom:0 !important;box-sizing:border-box;height:39px !important;line-height:39px !important;min-height:0;text-overflow:clip}" +
        ".k-widget.k-datepicker .k-picker-wrap,.k-widget.k-timepicker .k-picker-wrap{padding-right:32px !important}" +
        ".k-widget.k-datepicker .k-select,.k-widget.k-timepicker .k-select{width:32px !important;min-width:32px}" +
        ".k-widget.k-datepicker .k-picker-wrap .k-input,.k-widget.k-timepicker .k-picker-wrap .k-input{margin:0 !important;flex:1 1 auto;min-width:0}" +
        // ô giờ «HH:mm» ngắn: nút và lề gọn hơn để vừa cột hẹp (vd cột col-4 trên điện thoại)
        ".k-widget.k-timepicker .k-picker-wrap{padding-right:28px !important}.k-widget.k-timepicker .k-select{width:28px !important;min-width:28px}" +
        ".k-widget.k-timepicker .k-picker-wrap .k-input{padding-left:8px !important;padding-right:2px !important}" +
        // ô sửa ngày trong ô lưới Kendo (incell/inline) giữ cao gọn theo dòng
        ".k-grid td .k-widget.k-datepicker,.k-grid td .k-widget.k-datetimepicker,.k-grid td .k-widget.k-timepicker{min-height:0}" +
        ".k-grid td .k-widget.k-datepicker .k-picker-wrap .k-input,.k-grid td .k-widget.k-datetimepicker .k-picker-wrap .k-input,.k-grid td .k-widget.k-timepicker .k-picker-wrap .k-input{min-height:0;height:auto !important;line-height:normal !important}"
    ).appendTo(document.head || document.documentElement);

    var hen = null, cho = [];
    function henQuet(n) { cho.push(n); if (hen) return; hen = setTimeout(function () { var ds = cho; cho = []; hen = null; ds.forEach(function (x) { if (x.isConnected !== false) quet(x); }); }); }
    $(function () {
        quet(document);
        new MutationObserver(function (ms) {
            ms.forEach(function (m) {
                if (m.type === "attributes") { if (m.target.matches && m.target.matches(CHON)) henQuet(m.target); return; }
                for (var i = 0; i < m.addedNodes.length; i++) { var n = m.addedNodes[i]; if (n.nodeType === 1 && (n.tagName === "INPUT" || n.querySelector)) henQuet(n); }
            });
        }).observe(document.body, { childList: true, subtree: true, attributes: true, attributeFilter: ["type"] });
    });

    w.SBNgayVi = { quet: quet, doi: doi };
})(window, window.jQuery);
