    /* SBMac — nút cửa sổ kiểu macOS cho mọi popup. Cửa sổ Kendo: bổ sung action THẬT Thu nhỏ (cửa sổ không modal) + Phóng to cạnh Đóng
       (màu chấm do theme.css "Nút cửa sổ (Kendo Window) kiểu macOS"). Modal Bootstrap + popup tự làm (SBMac.gan(thanhTieuDe, { dong, hop, an })):
       chấm bên phải, xanh = phóng to / thu về, đỏ = đóng (dùng lại nút đóng gốc). */
    (function () {
        // Bổ sung action THẬT: Thu nhỏ (chỉ cửa sổ không modal) + Phóng to, Đóng ngoài cùng bên phải; giữ nút riêng (ghim, làm mới…)
        function nangCap(kw) {
            try {
                var o = kw && kw.options; if (!o || o.__sbMac) return; o.__sbMac = true;
                var a = (o.actions || []).map(String), th = a.map(function (x) { return x.toLowerCase(); });
                if (th.indexOf("close") < 0) return;
                if (th.indexOf("maximize") >= 0 && (o.modal || th.indexOf("minimize") >= 0)) return;
                var moi = a.filter(function (x) { return ["close", "minimize", "maximize", "restore"].indexOf(x.toLowerCase()) < 0; });
                if (!o.modal) moi.push("Minimize"); moi.push("Maximize"); moi.push("Close");
                kw.setOptions({ actions: moi });
            } catch (e) { }
        }
        function vaKendo() {
            if (!window.kendo || !kendo.ui || !kendo.ui.Window || kendo.ui.Window.fn.__sbMac) return;
            var W = kendo.ui.Window.fn, goc = W.open; W.__sbMac = true;
            W.open = function () { nangCap(this); var kq = goc.apply(this, arguments); theoGiua(this); return kq; };
            // 02/12/2026: cửa sổ đã canh giữa (center()) mà nội dung nạp sau (AJAX, bảng dài) → tự canh lại giữa màn hình
            // cho tới khi người dùng kéo cửa sổ đi chỗ khác. Áp cho MỌI kendoWindow (hộp thoại lương, kế toán…).
            var gocCenter = W.center;
            W.center = function () { this.__sbGiua = true; return gocCenter.apply(this, arguments); };
        }
        function theoGiua(kw) {
            try {
                if (!kw || !kw.wrapper || kw.__sbTheo || !window.ResizeObserver) return; kw.__sbTheo = true;
                var canh = function () { if (!kw.__sbGiua || !kw.wrapper || !kw.wrapper.is(":visible") || (kw.options && kw.options.isMaximized)) return; gocCanh(kw); };
                var hen = null, ro = new ResizeObserver(function () { clearTimeout(hen); hen = setTimeout(canh, 30); });
                ro.observe(kw.wrapper[0]);
                kw.bind("dragend", function () { kw.__sbGiua = false; });
                kw.bind("resizeEnd", function () { kw.__sbGiua = false; });
                var onR = function () { clearTimeout(hen); hen = setTimeout(canh, 60); }; window.addEventListener("resize", onR);
                var gd = kw.destroy; kw.destroy = function () { try { ro.disconnect(); window.removeEventListener("resize", onR); } catch (e) { } return gd.apply(this, arguments); };
            } catch (e) { }
        }
        function gocCanh(kw) {
            // canh giữa VÙNG NHÌN (cả khi trang đã cuộn); cửa sổ cao hơn màn hình thì bám mép trên
            var el = kw.wrapper[0], vw = window.innerWidth, vh = window.innerHeight, sx = window.pageXOffset || 0, sy = window.pageYOffset || 0;
            var fixed = getComputedStyle(el).position === "fixed";
            var l = Math.max(8, (vw - el.offsetWidth) / 2), t = Math.max(8, (vh - el.offsetHeight) / 2);
            el.style.left = Math.round(l + (fixed ? 0 : sx)) + "px"; el.style.top = Math.round(t + (fixed ? 0 : sy)) + "px";
        }
        function cham(dong, phong, coThuGon) {
            var d = document.createElement("span"); d.className = "sb-mac-dots";
            d.innerHTML = (phong ? '<button type="button" data-mac="max" title="Phóng to / thu về" aria-label="Phóng to"></button>' : "") + '<button type="button" data-mac="close" title="Đóng" aria-label="Đóng"></button>';
            d.querySelector('[data-mac="close"]').onclick = function (e) { e.preventDefault(); e.stopPropagation(); dong(); };
            if (phong) d.querySelector('[data-mac="max"]').onclick = function (e) { e.preventDefault(); e.stopPropagation(); var h = typeof phong === "function" ? phong() : phong; if (h) h.classList.toggle("sb-mac-max"); };
            return d;
        }
        function macModal(h) {
            if (h.__sbMac || h.closest(".k-window")) return;
            var x = h.querySelector(".close, .btn-close, [data-dismiss='modal'], [data-bs-dismiss='modal']"); if (!x) return;
            h.__sbMac = true; h.classList.add("sb-mac-mh"); x.classList.add("sb-mac-an");
            h.appendChild(cham(function () { x.click(); }, function () { return h.closest(".modal-dialog"); }));
        }
        // Popup tự làm có sẵn (không sửa file gốc): thanh tiêu đề · nút đóng gốc · khung phóng to · lớp "đang mở" (nếu đóng bằng cách đổi lớp)
        var TU_DONG = [
            { h: ".sbai-head", x: ".sbai-x", hop: "#sbAiPanel", lop: "show" },   // Hỏi AI (sb-ai.js)
            { h: ".sbmm-modal__h", x: "[data-x]", hop: ".sbmm-modal" },          // sơ đồ tư duy (sb-mindmap.js)
            { h: ".pl-adjm__h", x: ".pl-adjm__x", hop: ".pl-adjm" },              // sửa tay số liệu lương (BangLuong)
            { h: ".sbh-head", x: "#sbhClose", hop: "#sbHelpDrawer", lop: "show" }, // hướng dẫn sử dụng F1 (sb-ai.js)
            { h: ".sbdt-modal__h", x: "[data-x]", hop: ".sbdt-modal" },            // đấu thầu (sb-dauthau.js)
            { h: ".sbdg-modal-head", x: "button", hop: ".sbdg-modal-box" },        // đánh giá điểm (sb-dg.js)
            { h: ".sbpl-modal__h", x: "button", hop: ".sbpl-modal" },              // P&L (sb-pl.js)
            { h: ".sbqr-h", x: "[data-x]", hop: ".sbqr" },                         // QR chuyển khoản (sb-vietqr.js)
            { h: ".sheet-h", x: "[data-x]", hop: ".sheet" },                       // form tài chính / tiến độ / đấu thầu dự án (sb-duan*-app.js)
            { h: ".dt-hop > div:first-child", x: "[data-dong]", hop: ".dt-hop" },   // chi tiết điểm tháng (sb-diemthang.js)
            { h: ".bt-top", x: ".bt-x", hop: ".bt-scroll", lop: "show" }            // Bản tin AI hàng ngày (sb-bantin: .bt-mask.show)
        ];
        function quet() {
            try {
                vaKendo();
                if (window.jQuery) document.querySelectorAll(".k-window > .k-window-content").forEach(function (c) { nangCap(jQuery(c).data("kendoWindow")); });   // cửa sổ mở sẵn (visible: true) không qua open()
                document.querySelectorAll(".modal-header").forEach(macModal);
                TU_DONG.forEach(function (t) {
                    document.querySelectorAll(t.h).forEach(function (h) {
                        if (h.__sbMac) return; var x = h.querySelector(t.x); if (!x) return;
                        var box = h.closest(t.hop) || document.querySelector(t.hop);
                        window.SBMac.gan(h, { dong: function () { if (box && box.classList.contains("sb-mac-max")) box.classList.remove("sb-mac-max"); x.click(); }, hop: box, an: x, lop: t.lop });
                    });
                });
            } catch (e) { }
        }
        window.SBMac = {
            // thanhTieuDe: phần tử đầu popup; o.dong: hàm đóng; o.hop: phần tử (hoặc hàm trả phần tử) để phóng to; o.an: nút đóng cũ cần ẩn;
            // o.lop: lớp "đang mở" của o.hop (khi lớp này mất → tự bỏ phóng to)
            gan: function (thanh, o) {
                if (!thanh || thanh.__sbMac) return; o = o || {}; thanh.__sbMac = true;
                if (o.an) o.an.classList.add("sb-mac-an");
                // popup đóng bằng cách bỏ lớp "đang mở" (o.lop): bỏ luôn trạng thái phóng to để popup ẩn đúng
                var hop = typeof o.hop === "function" ? null : o.hop;
                // CHỈ xoá khi đang có "sb-mac-max": classList.remove luôn ghi lại thuộc tính class (kể cả lớp không có) → sinh thay đổi mới → bộ theo dõi chạy lại vô hạn → TREO TRANG khi đóng (lỗi 30/11/2026: cửa sổ Hướng dẫn F1, Hỏi AI)
                if (o.lop && hop) try { new MutationObserver(function () { if (!hop.classList.contains(o.lop) && hop.classList.contains("sb-mac-max")) hop.classList.remove("sb-mac-max"); }).observe(hop, { attributes: true, attributeFilter: ["class"] }); } catch (e) { }
                if (getComputedStyle(thanh).display !== "flex") { thanh.style.display = "flex"; thanh.style.alignItems = "center"; }
                thanh.appendChild(cham(o.dong || function () { }, o.hop));
            },
            quet: quet
        };
        var cho = false;
        // setTimeout (không dùng requestAnimationFrame): rAF không chạy khi trang không vẽ khung → lần quét bị treo và chặn mọi lần sau
        try { new MutationObserver(function () { if (cho) return; cho = true; setTimeout(function () { cho = false; quet(); }, 30); }).observe(document.body, { childList: true, subtree: true }); } catch (e) { }
        if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", quet); else quet();
    })();
    
