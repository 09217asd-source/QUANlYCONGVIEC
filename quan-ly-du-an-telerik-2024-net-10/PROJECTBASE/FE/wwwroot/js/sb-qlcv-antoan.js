/* 15/12/2026 — P0 AN TOÀN KHI LƯU popup công việc (Thêm + Cập nhật). Chủ dự án «Làm nhóm P0».
   • Đóng (nút Đóng, ✕, Esc) khi còn thay đổi → hỏi: Lưu · Bỏ thay đổi · Ở lại. Không đổi gì thì đóng ngay như cũ.
   • Người khác vừa sửa cùng ô → hỏi: Tải lại · Lưu đè · Huỷ (máy chủ trả «[SB_TRUNG_SUA]{…}», chưa ghi gì).
   • Dòng giờ: ghi nhớ dòng người dùng bấm xoá (máy chủ chỉ xoá đúng các dòng này); xem / phục hồi dòng đã xoá.
   • Ctrl+Enter / Ctrl+S lưu cả khi con trỏ đang ở trong bảng giờ. */
(function ($, w) {
    "use strict";
    if (!$ || w.SBQlcvAnToan) return;
    var FORM = "#frmQuanLyCongViec", LUOI = "#gridDataSubTask", DAU = "[SB_TRUNG_SUA]";
    var goc = null, $f = null, kw = null, cho = false, tepGoc = null, xoa = {};
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function luoi() { return $f ? $f.find(LUOI).data("kendoGrid") || $(LUOI).data("kendoGrid") : null; }
    function laMoi(x) { return !x.Id || /^0{8}-/.test(String(x.Id)); }

    /* ---------- hộp hỏi dùng chung ---------- */
    function hoi(tieuDe, html, nut) {   // nut: [[nhãn, fn, lớp]] — nút đầu là nút chính; đóng hộp / Esc = không làm gì
        $("#qatHop").remove();
        var truoc = document.activeElement;
        var $k = $("<div id='qatHop' class='vcn-hop qat-hop' role='alertdialog' aria-modal='true' aria-labelledby='qatTd' aria-describedby='qatNd'><div class='vcn-hop__khung'>" +
            "<div class='vcn-hop__dau'><b id='qatTd'>" + E(tieuDe) + "</b><button type='button' class='vcn-dong' aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
            "<div id='qatNd' class='qat-nd'>" + html + "</div><div class='vcn-hop__chan'></div></div></div>").appendTo("body");
        function dong() { $k.remove(); document.removeEventListener("keydown", phim, true); if (truoc && truoc.isConnected) try { truoc.focus(); } catch (e) { } }
        function phim(e) {
            if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); dong(); }
            else if ((e.ctrlKey || e.metaKey) && /^(Enter|s|S)$/.test(e.key)) { e.preventDefault(); e.stopPropagation(); }
            else if (e.key === "Tab") { var b = $k.find("button:visible"), i = b.index(document.activeElement); e.preventDefault(); e.stopPropagation(); b.eq((i + (e.shiftKey ? -1 : 1) + b.length) % b.length).trigger("focus"); }
        }
        document.addEventListener("keydown", phim, true);
        nut.forEach(function (n, i) { $("<button type='button' class='vcn-nut " + (n[2] || "") + (i ? "" : " is-chinh") + "'></button>").text(n[0]).on("click", function () { dong(); if (n[1]) n[1](); }).appendTo($k.find(".vcn-hop__chan")); });
        $k.on("click", ".vcn-dong", dong).on("mousedown", function (e) { if (e.target === $k[0]) dong(); });
        setTimeout(function () { $k.find(".vcn-hop__chan button").first().trigger("focus"); }, 0);
        return { $: $k, dong: dong };
    }

    /* ---------- nhận biết thay đổi: so với lúc người dùng bắt đầu thao tác ---------- */
    function chup() {
        var r = {};
        $f.find(":input[name]").each(function () {
            if (this.type === "file" || this.type === "button" || this.type === "submit" || $(this).closest(".k-grid, .k-animation-container, .k-list-container, [data-qat-bo]").length) return;
            if (this.type === "hidden" || /^(__|FolderUpload|FolderTemp|TepDinhKemIDs|IsTepDinhKem|BanGoc|SoGioThucTe|TongThoiGianThucHien)/.test(this.name)) return;   // 2 ô giờ thực tế do máy tự cộng
            if ((this.type === "radio" || this.type === "checkbox")) { if (this.type === "radio" && !this.checked) return; r[this.name] = this.type === "radio" ? this.value : String(this.checked); return; }
            var v = $(this).val(); r[this.name] = Array.isArray(v) ? v.join(",") : $.trim(v == null ? "" : v);
        });
        return r;
    }
    function nhan(ten) {
        var $i = $f.find("[name='" + ten + "']").first(), $g = $i.closest(".form-group");
        var t = $.trim($g.find("label").first().text()).replace(/[*:\s]+$/, "").replace(/\s+/g, " ");
        return { TienDo: "Tiến độ", TrangThaiId: "Trạng thái", NguoiThucHienId: "Người thực hiện", NguoiKiemTraId: "Người kiểm tra", AssignTo: "Chuyển đến", DuKienTuNgay: "Từ ngày", DuKienDenNgay: "Đến ngày", DuAnId: "Dự án", TenCongViec: "Tên công việc", GioCongDuKien: "Giờ công", KetQuaCongViec: "Kết quả", GhiChu: "Ghi chú" }[ten] || (t.length > 1 && t.length < 50 ? t : "");
    }
    function thayDoi() {   // danh sách chữ mô tả phần chưa lưu
        if (!$f || !$f[0].isConnected) return [];
        var nay = goc ? chup() : {}, ds = [], khac = 0;
        Object.keys(goc || {}).forEach(function (k) { if (k in nay && nay[k] !== goc[k]) { var n = nhan(k); if (n) { if (ds.indexOf(n) < 0) ds.push(n); } else khac++; } });
        if (khac && !ds.length) ds.push("Một số ô khác");
        var g = luoi();
        if (g) {
            var moi = $.grep(g.dataSource.data(), function (x) { return laMoi(x) && ($.trim(x.TenCongViecCon || "") || Number(x.SoGioCong) > 0); }).length, x = dsXoa().length;
            if (moi) ds.push(moi + " dòng giờ mới"); if (x) ds.push("Xoá " + x + " dòng giờ");
        }
        var tep = typeof w.qlcvTepChuaLuu === "function" ? w.qlcvTepChuaLuu() : "";
        if (goc && tep && tep !== tepGoc) ds.push("Tệp đính kèm");
        return ds;
    }
    function batDau() { if (!goc && $f) { goc = chup(); tepGoc = typeof w.qlcvTepChuaLuu === "function" ? w.qlcvTepChuaLuu() : ""; } }
    ["pointerdown", "keydown", "focusin"].forEach(function (t) { document.addEventListener(t, function (e) { if ($f && !goc && $f[0].isConnected && $f.closest(".k-window")[0] && $f.closest(".k-window")[0].contains(e.target) && e.isTrusted !== false) batDau(); }, true); });

    function gan() {
        var $m = $(FORM).first(); if (!$m.length || ($f && $f[0] === $m[0])) return;
        $f = $m; goc = null; tepGoc = null; cho = false; xoa = {};
        kw = $f.closest(".k-window-content").data("kendoWindow");
        if (kw && !kw.__qatDong) {
            kw.__qatDong = kw._close;   // mọi lối đóng (nút Đóng, ✕, Esc) đều qua _close
            kw._close = function () {
                if ($f && $f[0].contains(document.activeElement)) document.activeElement.blur();   // nhận chữ đang gõ dở
                var t = this, a = arguments, con = $f && $f[0].isConnected && t.element[0].contains($f[0]) && !cho ? thayDoi() : [];
                if (!con.length) return t.__qatDong.apply(t, a);
                var coLuu = $f.find("#btnLuu").length && !$f.find("#btnLuu").prop("disabled");
                var nut = [["Bỏ thay đổi", function () { cho = true; t.__qatDong.apply(t, a); }, "is-xoa"], ["Ở lại", null]];
                if (coLuu) nut.unshift(["Lưu", function () { $f.find("#btnLuu").trigger("click"); }]);
                hoi("Còn thay đổi chưa lưu", "<p>" + con.map(E).join(" · ") + "</p>", nut);
            };
        }
        var g = luoi();
        if (g) g.dataSource.bind("change", function (e) { if (e.action === "remove") (e.items || []).forEach(function (x) { if (!laMoi(x)) xoa[String(x.Id).toLowerCase()] = 1; }); });
    }
    function dsXoa() {
        var g = luoi(), con = {}; if (g) g.dataSource.data().forEach(function (x) { con[String(x.Id).toLowerCase()] = 1; });
        return Object.keys(xoa).filter(function (id) { return !con[id]; });
    }

    /* ---------- lưu: người khác vừa sửa ---------- */
    function trungSua(message, luuDe, id) {
        if (String(message || "").indexOf(DAU) < 0) return false;
        var d = {}; try { d = JSON.parse(String(message).slice(String(message).indexOf(DAU) + DAU.length)); } catch (e) { }
        hoi("Công việc vừa được người khác sửa", "<p><b>" + E(d.Nguoi || "Người khác") + "</b>" + (d.Luc ? " đã lưu lúc " + E(d.Luc) : " đã lưu") + ", sau khi bạn mở cửa sổ này.</p><p>Ô bị đổi: <b>" + (d.O || []).map(E).join(", ") + "</b></p><p class='qat-mo'>«Lưu đè» thay các ô trên bằng nội dung của bạn, dòng giờ người khác vừa ghi vẫn được giữ. «Tải lại» lấy bản mới, mọi phần bạn chưa lưu (kể cả dòng giờ mới) sẽ mất.</p>",
            [["Tải lại", function () { cho = true; var u = "/QuanLyCongViec/ShowUpdatePopup?id=" + encodeURIComponent(id); if (kw && kw.element[0].id === "popupWindowModalP" && w.reloadModalP) w.reloadModalP(u); else if (w.reloadModal) w.reloadModal(u); else w.showModal(u, "lx"); }],
             ["Lưu đè", luuDe, "is-xoa"], ["Huỷ", null]]);
        return true;
    }

    /* ---------- dòng giờ đã xoá ---------- */
    function daXoa(congViecId) {
        $.post("/QuanLyCongViec/ViecConDaXoa", { congViecId: congViecId, lenh: "ds" }).done(function (r) {
            if (!r || !r.IsSuccess) return w.showErrorNotify && showErrorNotify((r && r.Message) || "Không tải được danh sách đã xoá.");
            var ds = r.Data || [];
            var h = ds.length ? "<ul class='qat-ds'>" + ds.map(function (x) {
                return "<li><div><b>" + E(x.TenCongViecCon) + "</b><small>" + (Number(x.SoGioCong) || 0) + " giờ · " + (x.NgayHoanThanh ? kendo.toString(new Date(x.NgayHoanThanh), "dd/MM/yyyy") : "") + " · " + E(x.NguoiXoa) + " xoá lúc " + kendo.toString(new Date(x.NgayXoa), "HH:mm dd/MM/yyyy") + "</small></div>" +
                    (x.CoPhucHoi ? "<button type='button' class='vcn-nut' data-ph='" + E(x.Id) + "'><i class='fas fa-undo'></i>Phục hồi</button>" : "") + "</li>";
            }).join("") + "</ul>" : "<p class='qat-trong'>Không có dòng giờ nào đã xoá.</p>";
            var hop = hoi("Dòng giờ đã xoá", h, [["Đóng", null]]);
            hop.$.on("click", "[data-ph]", function () {
                var $b = $(this).prop("disabled", true), id = $b.attr("data-ph");
                $.post("/QuanLyCongViec/ViecConDaXoa", { congViecId: congViecId, lenh: "phuchoi", ids: id }).done(function (k) {
                    if (!k || !k.IsSuccess) { $b.prop("disabled", false); return w.showErrorNotify && showErrorNotify((k && k.Message) || "Không phục hồi được."); }
                    var g = luoi(), x = (k.Data || [])[0];
                    if (g && x) { g.dataSource.insert(0, { Id: x.Id, CongViecId: congViecId, TenCongViecCon: x.TenCongViecCon, SoGioCong: x.SoGioCong, NgayHoanThanh: x.NgayHoanThanh ? new Date(x.NgayHoanThanh) : null, TrangThaiId: x.TrangThaiId,
                        ClientTrangThaiCongViec: { Value: String(x.TrangThaiId), Text: x.TenTrangThai || "" }, IsOT: !!x.IsOT, LyDoOT: x.LyDoOT || "", Weight: x.Weight, Priority: x.Priority, ReturnCount: x.ReturnCount, BlockedFlag: !!x.BlockedFlag, LAT: null, LON: null }); delete xoa[String(x.Id).toLowerCase()]; }
                    $b.closest("li").remove(); if (typeof w.updateSubTaskSummary === "function") w.updateSubTaskSummary();
                    if (w.showSuccessNotify) showSuccessNotify("Đã phục hồi dòng giờ.");
                }).fail(function () { $b.prop("disabled", false); if (w.showErrorNotify) showErrorNotify("Mất kết nối, chưa phục hồi được."); });
            });
        }).fail(function () { if (w.showErrorNotify) showErrorNotify("Mất kết nối, chưa tải được danh sách đã xoá."); });
    }

    /* ---------- Ctrl+Enter / Ctrl+S trong bảng giờ: bảng Kendo chặn phím nên bắt ở bước đầu ---------- */
    document.addEventListener("keydown", function (e) {
        if (!(e.ctrlKey || e.metaKey) || e.shiftKey || !/^(Enter|s|S)$/.test(e.key) || !$f || !$f[0].isConnected || $("#qatHop, #vcnDan").length || !$(e.target).closest(LUOI).length) return;
        var $b = $f.find("#btnLuu"); e.preventDefault(); e.stopPropagation();
        if (!$b.length || $b.prop("disabled")) return;
        if (document.activeElement) document.activeElement.blur();   // nhận giá trị đang gõ
        setTimeout(function () { var g = luoi(); if (g && g.tbody.find(".k-edit-cell").length) { if (g.editable && g.editable.validatable && !g.editable.validatable.validate()) return; g.closeCell(); } $b.trigger("click"); }, 0);
    }, true);

    /* ---------- Tab / Shift+Tab đi đủ các ô của dòng giờ: Tên → Giờ → Trạng thái → Ngày → …, hết dòng sang dòng kế.
       Kendo vẽ lại dòng sau mỗi ô nên con trỏ rơi về đầu bảng → tự mở ô kế theo uid của dòng. ---------- */
    function moO(g, uid, cot, buoc) {
        var $tr = g.tbody.find("tr[data-uid='" + uid + "']"), lan = 0;
        for (cot += buoc; $tr.length && lan < 60; cot += buoc, lan++) {
            if (cot < 0 || cot >= g.columns.length) { $tr = buoc > 0 ? $tr.next("tr[data-uid]") : $tr.prev("tr[data-uid]"); cot = buoc > 0 ? -1 : g.columns.length; continue; }
            var c = g.columns[cot]; if (!c.field || c.hidden) continue;
            var $td = $tr.children("td").eq(cot); g.editCell($td);
            if (!$td.hasClass("k-edit-cell")) continue;
            var $o = $td.find("textarea, input, select, .k-dropdown, .k-dropdownlist").filter(":visible").first(); $o.trigger("focus"); if ($o[0] && $o[0].select && !$o.closest(".k-datepicker").length) $o[0].select();
            return true;
        }
        return false;
    }
    document.addEventListener("keydown", function (e) {
        if (e.key !== "Tab" || e.ctrlKey || e.altKey || e.metaKey || !$f || !$f[0].isConnected) return;
        var $td = $(e.target).closest(LUOI + " td.k-edit-cell"), g = $td.length && luoi(); if (!g) return;
        e.preventDefault(); e.stopPropagation();
        var uid = $td.closest("tr").attr("data-uid"), cot = $td.index();
        if (document.activeElement) document.activeElement.blur();   // nhận giá trị đang gõ; làm liền một mạch để người gõ nhanh không mất ký tự
        if (g.tbody.find(".k-edit-cell").length) { if (g.editable && g.editable.validatable && !g.editable.validatable.validate()) { $td.find("input:visible, textarea:visible").first().trigger("focus"); return; } g.closeCell(); }
        var buoc = e.shiftKey ? -1 : 1, lan = 0;
        if (!moO(g, uid, cot, buoc)) { $("#gridDataSubTask_btnAdd").trigger("focus"); return; }
        (function giu() {   // hàm cộng giờ (trễ 50 ms) vẽ lại dòng → ô vừa mở bị đóng: mở lại, trừ khi người dùng đã sang chỗ khác
            var n = document.activeElement, trong = !n || n === document.body || $(n).closest(LUOI).length;
            if (!g.tbody.find(".k-edit-cell").length && trong) moO(g, uid, cot, buoc);
            if (trong && ++lan < 6) setTimeout(giu, 30);
        })();
    }, true);

    $(document).on("ajaxComplete.qat", function () { setTimeout(gan, 0); });
    $(gan);
    w.SBQlcvAnToan = { gan: gan, dsXoa: dsXoa, thayDoi: thayDoi, daLuu: function () { cho = true; }, trungSua: trungSua, daXoa: daXoa };
})(window.jQuery, window);
