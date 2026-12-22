/* ===== SmartBee — tiện ích dùng chung cho các màn vận hành theo Google Sheet (06/12/2026) =====
   Dùng ở: /ThongTinTaiSan/GiaoNhanXe, /ThongTinTaiSan/MuaGiao, /QuanLyThu/TheoDoiThu, /QuanLyCongViec/ViecCuoiThang (+ sb-lichchi.js).
   window.SBVH = { api(duong), esc, n0, so, d, dt, iso, isoDt, cuaSo, chonKendo, thangVi, datThang, lichSu, bao }
   - api(duong)(lenh, obj) → Promise<Data>; duong là cầu nối FE (vd '/ThongTinTaiSan/GiaoNhanApi/').
   - cuaSo(tieuDe, html, luu, rong): Kendo Window modal có nút ✕ + Esc + bấm nền để đóng; luu($w) trả Promise → đóng khi xong.
*/
(function (w, $) {
    "use strict";
    if (w.SBVH) return;
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function n0(v) { return v == null || v === "" ? "" : kendo.toString(Number(v), "n0"); }
    function so(v) { var x = String(v == null ? "" : v).replace(/[^\d\-]/g, ""); return x === "" || x === "-" ? null : Number(x); }
    function nd(v) { if (!v) return null; var t = new Date(v); return isNaN(t) ? null : t; }
    function d(v) { var t = nd(v); return t ? kendo.toString(t, "dd/MM/yyyy") : ""; }
    function dt(v) { var t = nd(v); return t ? kendo.toString(t, "dd/MM/yyyy HH:mm") : ""; }
    function iso(v) { var t = nd(v); return t ? kendo.toString(t, "yyyy-MM-dd") : ""; }
    function isoDt(v) { var t = nd(v); return t ? kendo.toString(t, "yyyy-MM-ddTHH:mm") : ""; }
    function bao(msg, loai) {
        if (w.SBKT && typeof w.SBKT.bao === "function") { try { w.SBKT.bao(msg, loai); return; } catch (e) { } }
        if (w.toastr && toastr[loai === "error" ? "error" : loai === "warning" ? "warning" : "success"]) { toastr[loai === "error" ? "error" : loai === "warning" ? "warning" : "success"](msg); return; }
        alert(msg);
    }
    function api(duong) {
        return function (lenh, o) {
            return fetch(duong + lenh, {
                method: "POST", credentials: "same-origin",
                headers: { "Content-Type": "application/json; charset=utf-8", "X-Requested-With": "XMLHttpRequest" },
                body: JSON.stringify(o || {})
            }).then(function (r) { return r.json(); }).then(function (j) {
                if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || "Lỗi gọi máy chủ");
                return j.Data;
            });
        };
    }
    function cuaSo(tieuDe, html, luu, rong) {
        var $w = $('<div class="vs-form"></div>').html(html +
            (luu ? '<div class="vs-chan"><button type="button" class="kt-btn kt-btn-ghost vs-huy">Đóng</button><button type="button" class="kt-btn kt-btn-primary vs-luu"><i class="fas fa-save"></i> Lưu</button></div>' : ""))
            .appendTo("body");
        var win = $w.kendoWindow({
            title: tieuDe, modal: true, width: Math.min(rong || 720, $(w).width() - 16), maxHeight: $(w).height() - 40, actions: ["Close"],
            close: function () { setTimeout(function () { win.destroy(); $w.remove(); }, 50); }
        }).data("kendoWindow");
        // 06/12: theme.css ép .k-window-content overflow:hidden !important → thân popup không cuộn tới ô cuối (bị chân nút che); khung cửa sổ xếp cột, thân tự cuộn
        win.wrapper.addClass("vs-cua");
        win.center().open();
        if (w.innerWidth < 768) win.wrapper.addClass("sb-modal-mobile");
        $(".k-overlay").last().one("click", function () { win.close(); });   // bấm nền để đóng
        $w.on("keydown", function (e) { if (e.key === "Escape") win.close(); });
        $w.on("click", ".vs-huy", function () { win.close(); });
        $w.on("click", ".vs-luu", function () {
            var $b = $(this).prop("disabled", true);
            Promise.resolve().then(function () { return luu($w); }).then(function (kq) { if (kq !== false) win.close(); })
                .catch(function (e) { bao(e.message, "error"); }).then(function () { $b.prop("disabled", false); });
        });
        $w.data("win", win);
        return $w;
    }
    // ComboBox Kendo tìm theo chữ, dữ liệu sẵn: ds [{Id, Ten}], cho phép gõ tên tự do nếu choTuDo
    function chonKendo($el, ds, giaTri, goiY, choTuDo) {
        $el.kendoComboBox({
            dataTextField: "Ten", dataValueField: "Id", filter: "contains", suggest: true, clearButton: true,
            placeholder: goiY || "Gõ để tìm…", dataSource: ds || [], syncValueAndText: !!choTuDo
        });
        var cb = $el.data("kendoComboBox");
        // Kendo chép lớp của ô (vd .f-nn) sang khung bọc + ô hiển thị → find('.f-nn').data(...) lấy nhầm phần tử đầu; gắn widget cho cả hai (06/12)
        cb.wrapper.data("kendoComboBox", cb); cb.input.data("kendoComboBox", cb);
        if (giaTri) cb.value(giaTri);
        return cb;
    }
    function giaTriCombo(cb) {   // { Id, Ten } — Id null khi gõ tự do
        if (!cb) return { Id: null, Ten: null };
        var it = cb.dataItem();
        return it ? { Id: it.Id, Ten: it.Ten } : { Id: null, Ten: (cb.text() || "").trim() || null };
    }
    // Ô chọn tháng tiếng Việt (06/12): <input type="month"> của trình duyệt hiện theo ngôn ngữ máy («December 2026») →
    // đổi thành DatePicker Kendo chọn tháng (văn hoá vi-VN đã nạp ở _Layout). Ô gốc thành ẩn, GIỮ id/lớp + giá trị «yyyy-MM»
    // và vẫn phát sự kiện change → mã cũ đọc .val() / .on('change') không phải sửa. Đặt giá trị bằng code: SBVH.datThang($o, 'yyyy-MM').
    function ngayThang(s) { return /^\d{4}-\d{2}/.test(s || "") ? new Date(+s.slice(0, 4), +s.slice(5, 7) - 1, 1) : null; }
    function thangVi($el) {
        $($el).each(function () {
            var $h = $(this); if ($h.data("thangVi") || $h.data("sbNgayVi") || !w.kendo || !$.fn.kendoDatePicker) return;
            var $v = $('<input class="vs-thang" aria-label="Chọn tháng">').insertAfter($h);
            $h.attr("type", "hidden");
            $v.kendoDatePicker({
                start: "year", depth: "year", format: "'Tháng' MM/yyyy", parseFormats: ["MM/yyyy", "M/yyyy", "'Tháng' MM/yyyy", "'Tháng' M/yyyy"],
                value: ngayThang($h.val()),
                change: function () { var t = this.value(); $h.val(t ? kendo.toString(t, "yyyy-MM") : ""); $h.trigger("change"); }
            });
            var dp = $v.data("kendoDatePicker"); dp.wrapper.addClass("vs-thang-w"); $h.data("thangVi", dp);
        });
        return $el;
    }
    function datThang($el, s) { $el = $($el); $el.val(s); var dp = $el.data("thangVi"); if (dp) dp.value(ngayThang(s)); }
    var TEN_HD = { THEM: "Thêm", SUA: "Sửa", XOA: "Xoá", TRA: "Nhận trả", THUHOI: "Thu hồi", PHUCHOI: "Phục hồi", XONG: "Đánh dấu", MO: "Mở lại", BOLOI: "Bỏ lỗi", TINHLOI: "Tính lại lỗi", NGUNG: "Ngừng" };
    // Lịch sử thao tác: rows [{Id?, HanhDong, NoiDung, Nguoi, ThoiGian}]; phucHoi(row) (tuỳ chọn) — nút «Phục hồi bản này»
    function lichSu(tieuDe, rows, phucHoi) {
        rows = rows || [];
        var h = !rows.length ? '<div class="text-muted p-3">Chưa có lịch sử.</div>' :
            '<table class="table table-sm vs-ls"><thead><tr><th style="width:150px">Thời gian</th><th style="width:110px">Thao tác</th><th style="width:120px">Người</th><th>Bản trước khi đổi</th><th style="width:96px"></th></tr></thead><tbody>' +
            rows.map(function (r, i) {
                var ban = "";
                try { var o = JSON.parse(r.NoiDung || "null"); if (o) ban = Object.keys(o).filter(function (k) { return !/^(Id|NguoiTao|NgayTao|NguoiSua|NgaySua|IsDeleted)$/.test(k) && o[k] !== null && o[k] !== "" && !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(String(o[k])); }).map(function (k) { return '<span class="vs-kv"><b>' + esc(k) + "</b>: " + esc(/^\d{4}-\d{2}-\d{2}(T[\d:.]+)?$/.test(String(o[k])) ? (String(o[k]).indexOf("T") > 0 ? dt(o[k]) : d(o[k])) : o[k]) + "</span>"; }).join(" "); } catch (e) { ban = esc(r.NoiDung || ""); }
                return "<tr><td>" + dt(r.ThoiGian) + "</td><td>" + esc(TEN_HD[r.HanhDong] || r.HanhDong) + "</td><td>" + esc(r.Nguoi || "") + '</td><td class="vs-ban">' + (ban || '<span class="text-muted">—</span>') + "</td><td>" +
                    (phucHoi && r.NoiDung && r.Id ? '<button type="button" class="kt-btn kt-btn-ghost vs-ph" data-i="' + i + '" title="Đưa dòng về bản này">Phục hồi</button>' : "") + "</td></tr>";
            }).join("") + "</tbody></table>";
        var $w = cuaSo("🕘 Lịch sử — " + tieuDe, '<div class="vs-ls-wrap">' + h + "</div>", null, 900);
        $w.on("click", ".vs-ph", function () {
            var r = rows[+this.dataset.i];
            if (!confirm("Đưa dòng về bản lúc " + dt(r.ThoiGian) + "? (bản hiện tại vẫn được lưu vào lịch sử)")) return;
            Promise.resolve(phucHoi(r)).then(function () { $w.data("win").close(); }).catch(function (e) { bao(e.message, "error"); });
        });
        return $w;
    }
    w.SBVH = { api: api, esc: esc, n0: n0, so: so, d: d, dt: dt, iso: iso, isoDt: isoDt, cuaSo: cuaSo, chonKendo: chonKendo, giaTriCombo: giaTriCombo, thangVi: thangVi, datThang: datThang, lichSu: lichSu, bao: bao };

    // CSS dùng chung (theo chuẩn mục 5 CLAUDE.md: màu theo biến theme, ô ≥41px, nút không sát nhau)
    if (!document.getElementById("vhsCss")) {
        var css = document.createElement("style"); css.id = "vhsCss";
        css.textContent =
            ".k-window.vs-cua{display:flex !important;flex-direction:column}.k-window.vs-cua>.k-window-titlebar{flex:0 0 auto}.k-window.vs-cua>.k-window-content.vs-form{flex:1 1 auto;min-height:0;overflow-y:auto !important;overflow-x:hidden !important}.k-window.sb-modal-mobile.vs-cua>.k-window-content.vs-form{display:flex !important;flex-direction:column}.k-window.sb-modal-mobile.vs-cua>.k-window-content.vs-form>*{flex-shrink:0}.k-window.sb-modal-mobile.vs-cua .vs-chan{margin-top:auto}.vs-form{padding:4px 2px}.vs-chan .kt-btn{min-height:41px;min-width:110px;padding:0 18px;display:inline-flex;align-items:center;justify-content:center;gap:6px}.vs-form .k-combobox{width:100%}.vs-form .k-combobox .k-dropdown-wrap{display:flex;align-items:center;min-height:41px;padding-right:0 !important}.vs-form .k-combobox .k-dropdown-wrap .k-input{flex:1 1 auto;width:auto !important;min-width:0;background:transparent !important;padding:0 10px !important;height:39px !important;line-height:39px !important;box-sizing:border-box}.vs-form .k-combobox .k-select{position:static !important;flex:0 0 32px;height:39px;display:flex;align-items:center;justify-content:center}.vs-form .k-combobox .k-clear-value{position:static !important;flex:0 0 auto}.vs-form .form-row>div{margin-bottom:12px}.vs-form label{font-weight:600;font-size:.85rem;margin-bottom:4px;display:block}" +
            ".vs-form .form-control,.vs-form .k-combobox,.vs-form .k-dropdown{min-height:41px;width:100%}" +
            ".vs-chan{display:flex;justify-content:flex-end;gap:10px;padding-top:12px;border-top:1px solid var(--border-color, #eef0f3);margin-top:6px}" +
            // ô «Của tôi» trên thanh lọc: gọn như một nút, không bao giờ kéo dãn / rớt chữ
            ".vs-cuatoi{display:inline-flex!important;align-items:center;gap:8px;margin:0;min-height:41px;padding:0 12px;border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);white-space:nowrap;font-weight:500;width:auto!important;flex:0 0 auto;cursor:pointer}" +
            ".vs-cuatoi input[type=checkbox]{width:16px!important;height:16px!important;min-height:0!important;margin:0!important;flex:0 0 auto}" +
            ".vs-chk{display:flex;flex-wrap:wrap;gap:8px 16px}.vs-chk label{font-weight:400;display:inline-flex;gap:6px;align-items:center;margin:0}" +
            ".vs-tag{font-size:.75rem;font-weight:700;border-radius:9px;padding:2px 9px;white-space:nowrap;display:inline-block}" +
            ".vs-tag.xanh{background:#e6f4ea;color:var(--color-success-text, #1e8e3e)}.vs-tag.cam{background:#fff4e5;color:var(--color-warning-text, #b26a00)}.vs-tag.do{background:#fce8e6;color:var(--color-danger-text, #c5221f)}.vs-tag.xam{background:#f1f3f4;color:var(--color-label, #5f6368)}.vs-tag.lam{background:var(--primary-color-soft,#eef3fb);color:var(--primary-color,#3166B3)}" +
            ".vs-do{color:var(--color-danger-text, #c5221f);font-weight:700}.vs-cam{color:var(--color-warning-text, #b26a00);font-weight:700}" +
            ".vs-act{white-space:nowrap}.vs-act button{border:0;background:transparent;color:var(--primary-color,#3166B3);padding:4px 7px;min-height:0!important;cursor:pointer}.vs-act button.xoa{color:var(--color-danger-text, #c5221f)}" +
            ".vs-kpi{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:13px;margin-bottom:16px}" +
            ".vs-kpi>div{background:var(--bg-card, #fff);border:1px solid var(--border-color, #e5e9ef);border-radius:var(--sb-bo-khung,10px);padding:12px 16px;display:flex;flex-direction:column;gap:2px}" +
            ".vs-kpi span{font-size:1.4rem;font-weight:700;color:var(--primary-color,#3166B3)}.vs-kpi small{color:var(--text-muted, #6b778c)}" +
            "html.sb-embed .vs-ve{display:none!important}" +   // nút quay về màn cha: ẩn khi trang đang là tab nhúng của chính màn đó
            ".vs-lich{display:flex;gap:10px;align-items:flex-start;background:var(--primary-color-soft,#eef3fb);border-radius:var(--sb-bo-khung,10px);padding:10px 14px;margin-bottom:13px;font-size:.9rem}" +
            ".vs-lich i{color:var(--primary-color,#3166B3);margin-top:3px}.vs-lich b{color:var(--primary-color,#3166B3)}" +
            ".vs-thang{width:100%}.k-widget.k-datepicker.vs-thang-w{width:190px;max-width:100%}@media (max-width:767.98px){.k-widget.k-datepicker.vs-thang-w{width:auto;flex:1 1 auto}}.vs-ls-wrap{max-height:65vh;overflow:auto}.vs-ls-wrap th,.vs-ls-wrap td{padding:6px 10px !important}.vs-ls td{vertical-align:top;font-size:.85rem}.vs-kv{display:inline-block;margin:0 10px 2px 0}" +
            ".vs-sub{font-size:.8rem;color:var(--text-muted, #6b778c)}.vs-pb{margin:4px 0 0;padding:0;list-style:none;font-size:.82rem}.vs-pb li{display:flex;gap:6px;align-items:center;flex-wrap:wrap}" +
            "@media (max-width:767.98px){.vs-chan{position:sticky;bottom:0;background:var(--bg-card, #fff)}.vs-chan .kt-btn{flex:1 1 0}}" +
            // 06/12: điện thoại — ô số 2 cột gọn (trước mỗi ô một hàng, rất dài), nút gạt tab chia đều cả hàng, ghi chú chữ nhỏ hơn
            "@media (max-width:575.98px){.vs-kpi{grid-template-columns:1fr 1fr;gap:8px;margin-bottom:10px}.vs-kpi>div{padding:10px 12px}.vs-kpi span{font-size:1.25rem}.vs-kpi small{font-size:12px;line-height:1.3}" +
            ".vs-lich{font-size:13px;padding:10px 12px;margin-bottom:10px}" +
            // nút gạt: đủ chỗ thì chia đều cả hàng, thiếu chỗ thì cuộn ngang (không cắt chữ, không chồng); bỏ đệm lồng thẻ + thanh công cụ
            ".kt-toolbar>.kt-seg{display:flex;flex-wrap:wrap;width:100%;max-width:100%}.kt-toolbar>.kt-seg>button{flex:1 0 auto;white-space:nowrap;min-height:41px}.kt-toolbar>.kt-spacer{display:none}" +
            // ≥ 4 nút gạt → lưới 2 × 2 đều nhau (cuộn ngang thì nút cuối bị khuất)
            ".kt-toolbar>.kt-seg>button:first-child:nth-last-child(n+4),.kt-toolbar>.kt-seg>button:first-child:nth-last-child(n+4)~button{flex:1 1 calc(50% - 4px)}" +
            ".kt-page .card>.card-body{padding:10px}.kt-page .card>.card-body>.kt-toolbar:first-child{padding-top:0}}";
        document.head.appendChild(css);
    }
})(window, jQuery);
