/* 02/12/2026 — POPUP XỬ LÝ CÔNG VIỆC (PopupDetail) · ĐỢT 1: THAO TÁC NHANH (kiểu ClickUp / Jira / Base Wework)
   Thanh thao tác dính đầu popup (chỉ khi đang sửa công việc): Trạng thái ▾ · Người thực hiện ▾ · Hạn ▾ · Tiến độ ▾ · Bấm giờ │ Bình luận · Kết quả · Lịch sử · Cập nhật.
   Chip đọc / ghi THẲNG vào ô gốc của form (TrangThaiId, NguoiThucHienId, DuKienDenNgay, TienDo…) → lưu vẫn bằng nút «Cập nhật» như cũ (không đổi logic lưu / kiểm tra).
   Phím (khi không gõ trong ô): S trạng thái · P người thực hiện · D hạn · T tiến độ · B bấm giờ · M bình luận · R kết quả · H lịch sử · 1–7 tab · ? phím tắt;
   Ctrl+Enter cập nhật (có sẵn) · Ctrl+Shift+Enter hoàn thành / duyệt (khi nút đó có trên popup). */
(function ($, w) {
    "use strict";
    // 12/12/2026: tệp được nạp lại MỖI LẦN mở popup công việc → trước đây mỗi lần thêm một ajaxComplete.qp + một MutationObserver toàn trang (chạy mãi).
    // Khối này chỉ đọc DOM hiện tại qua quet() nên một bản là đủ.
    if (!$ || w.__qpNhanh) return; w.__qpNhanh = true;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function ddl(id) { return $("#frmQuanLyCongViec #" + id).data("kendoDropDownList"); }
    function dp(id) { return $("#frmQuanLyCongViec #" + id).data("kendoDatePicker"); }
    function so(id) { return $("#frmQuanLyCongViec #" + id).data("kendoNumericTextBox"); }
    function ngayVN(d) { return d ? ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) : "—"; }
    function menu(neo, ds) {   // ds: [[icon, nhãn, fn, đangChọn]]
        if (typeof w.sbMenu === "function") return w.sbMenu(neo, ds.map(function (m) { return [m[3] ? "check" : m[0], m[1], m[2]]; }));
        var chon = w.prompt(ds.map(function (m, i) { return (i + 1) + ". " + m[1]; }).join("\n"), ""); var i = +chon - 1; if (ds[i]) ds[i][2]();
    }
    function daDoi($b) { $b.addClass("is-doi").attr("data-doi", "1"); $("#qpBar .qp-luu").addClass("is-can"); }

    function dung($f) {
        if (!$f.length || $f.data("qp")) return; $f.data("qp", true);
        if (!ddl("TrangThaiId") && !dp("DuKienDenNgay")) return;   // không phải popup xử lý đầy đủ
        var coHoanThanh = function () { return $(".k-window:visible").find("button").filter(function () { return /xacNhanHoanThanh/.test(this.getAttribute("onclick") || "") || this.getAttribute("data-approve-completion") === "true"; }).filter(":visible").first(); };
        var $bar = $("<div id='qpBar' class='qp-bar' role='toolbar' aria-label='Thao tác nhanh công việc'>" +
            "<div class='qp-trai'>" +
            "<button type='button' class='qp-chip' data-qp='tt' title='Trạng thái (S)'><i class='fas fa-circle-notch'></i><span class='qp-v'>—</span><i class='fas fa-caret-down qp-mui'></i></button>" +
            "<button type='button' class='qp-chip' data-qp='nth' title='Người thực hiện (P)'><i class='far fa-user'></i><span class='qp-v'>—</span><i class='fas fa-caret-down qp-mui'></i></button>" +
            "<button type='button' class='qp-chip' data-qp='han' title='Hạn dự kiến (D)'><i class='far fa-calendar-alt'></i><span class='qp-v'>—</span><i class='fas fa-caret-down qp-mui'></i></button>" +
            "<button type='button' class='qp-chip' data-qp='td' title='Tiến độ (T)'><i class='fas fa-tasks'></i><span class='qp-v'>—</span><i class='fas fa-caret-down qp-mui'></i></button>" +
            ($("#sbBamGioNut").length ? "<button type='button' class='qp-chip' data-qp='gio' title='Bấm giờ làm việc (B)'><i class='fas fa-stopwatch'></i><span>Bấm giờ</span></button>" : "") +
            "</div><div class='qp-phai'>" +
            ($("#btnExpandDiscussion").length ? "<button type='button' class='qp-nut' data-qp='bl' title='Bình luận / thảo luận (M)'><i class='far fa-comment-dots'></i><span>Bình luận</span></button>" : "") +
            ($("#btnOpenResult").length ? "<button type='button' class='qp-nut' data-qp='kq' title='Kết quả công việc (R)'><i class='far fa-file-alt'></i><span>Kết quả</span></button>" : "") +
            ($("#btnOpenHistory").length ? "<button type='button' class='qp-nut qp-chi-icon' data-qp='ls' title='Lịch sử (H)'><i class='fas fa-history'></i></button>" : "") +
            "<button type='button' class='qp-nut qp-ht' data-qp='ht' title='Hoàn thành / duyệt (Ctrl+Shift+Enter)' hidden><i class='fas fa-check'></i><span>Hoàn thành</span></button>" +
            "<button type='button' class='qp-nut qp-luu' data-qp='luu' title='Cập nhật (Ctrl+Enter)'><i class='fas fa-save'></i><span>Cập nhật</span><kbd>Ctrl ↵</kbd></button>" +
            "<button type='button' class='qp-nut qp-chi-icon' data-qp='phim' title='Phím tắt (?)'><i class='far fa-keyboard'></i></button>" +
            "</div></div>");
        // [02/12] người dùng: GIỮ thanh trạng thái gốc (.modal-header), chỉ làm đẹp → gộp chip vào ngay sau nhãn trạng thái, nút vào cuối thanh; cả thanh dính đầu popup
        var $hd = $f.find(".modal-header").first();
        if ($hd.length) {
            $hd.addClass("qp-hd");
            var $meta = $hd.find(".qlcv-command-meta").first();
            // [02/12] chip nhúng vào dòng «Kế hoạch & tiến độ» (đỡ chiếm diện tích); không có dòng đó (chưa duyệt) → để sau nhãn trạng thái
            var $kh = $f.find(".subtask-plan-progress-heading").first();
            // [02/12] thanh QUY TRÌNH trạng thái (Chưa phân công → … → Hoàn thành) đặt ngay TRÊN thanh thời gian kế hoạch; có thanh này thì bỏ chip trạng thái (trùng)
            var $qt = $f.find(".qlcv-status-toolbar").first(), $tg = $f.find("#subtaskTimeProgress").first();
            if ($qt.length && ($kh.length || $tg.length)) { $qt.addClass("qp-quytrinh").insertBefore($kh.length ? $kh : $tg); $bar.find("[data-qp=tt]").remove(); }   // sát TRÊN dòng «Kế hoạch & tiến độ»
            if ($kh.length) $bar.find(".qp-trai").addClass("qp-trai--kh").appendTo($kh);
            else $bar.find(".qp-trai").addClass("qp-trai--hd").appendTo($meta.length ? $meta : $hd);
            var $dong = $hd.children(".close").first();
            $bar.find(".qp-phai").addClass("qp-phai--hd").find("[data-qp=bl]").remove().end()[$dong.length ? "insertBefore" : "appendTo"]($dong.length ? $dong : $hd);
            var anChu = function () {   // nút Nhắn tin / Tệp / Ghi chú (script khác chèn sau) chỉ còn icon → tên hiện khi rê chuột
                $hd.children(".btn.nh-nutnhan").each(function () {
                    if (!this.title) this.title = $.trim($(this).text());
                    $(this).contents().filter(function () { return this.nodeType === 3 && $.trim(this.nodeValue); }).wrap("<span class='qp-an'></span>");
                });
            };
            anChu(); if (w.MutationObserver) new MutationObserver(anChu).observe($hd[0], { childList: true, subtree: true, characterData: true });
            // [02/12] dòng «Cảnh báo & lưu ý» + «Ẩn kế hoạch» chiếm riêng 1 dòng → đưa vào chỗ trống: chip cảnh báo trên thanh đầu (bấm = nút gốc, giữ logic), nút ẩn kế hoạch cuối dòng kế hoạch
            var $cbGoc = $f.find("#qlcvWarningsToggle"), $cbNhom = $f.find("#qlcvWarningsGroup");
            if ($cbGoc.length) {
                var $cb = $("<button type='button' class='qp-canhbao' title='Cảnh báo & lưu ý — bấm để mở / thu gọn'><i class='fas fa-exclamation-triangle'></i><span>Cảnh báo</span><b>0</b></button>")
                    .on("click", function () { $cbGoc.trigger("click"); });
                ($meta.length ? $meta : $hd).append($cb);
                var dongBoCb = function () { var n = $.trim($f.find("#qlcvWarningsCount").text()) || "0"; $cb.find("b").text(n); $cb.prop("hidden", $cbNhom.prop("hidden") || n === "0").toggleClass("is-mo", $cbGoc.attr("aria-expanded") === "true"); };
                dongBoCb(); if (w.MutationObserver) new MutationObserver(dongBoCb).observe($cbNhom[0], { attributes: true, subtree: true, childList: true, characterData: true });
                $cbNhom.addClass("qp-cb-an");
            }
            // [02/12] người dùng: BỎ HẲN lệnh «Ẩn kế hoạch» — gỡ nút, luôn hiện đầy đủ, xoá trạng thái ẩn đã lưu
            $f.find("#qlcvStatsToggle").remove(); $f.find("#qlcvStats").removeClass("is-compact");
            try { localStorage.removeItem("smartBee.qlcvStatsCompact"); } catch (e) { }
            // [02/12] tên dự án (có thể rất dài) → thanh tiêu đề cửa sổ, sau tên công việc: chữ mờ, cắt «…», rê chuột thấy đủ
            var $da = $hd.find(".qlcv-title-project").first(), tenDA = $.trim($da.text()), $tieuDe = $f.closest(".k-window").find(".k-window-title").first();
            if (tenDA && $tieuDe.length) {
                // 03/12/2026: tên việc + tên dự án đều rất dài → HAI DÒNG trong thanh tiêu đề (.qp-ttl: dòng 1 tên việc đậm, dòng 2 tên dự án mờ), mỗi dòng cắt «…», rê chuột thấy đủ
                var moDA = null;
                var ganDA = function () {
                    // cửa sổ được DÙNG LẠI cho popup khác (vd «Thêm công việc») → form cũ không còn: gỡ tên dự án cũ, ngừng theo dõi
                    if (!document.body.contains($f[0])) {
                        if (moDA) moDA.disconnect();
                        var $c = $tieuDe.children(".qp-ttl"), tc = $c.children(".qp-ten").text();
                        $c.remove(); $tieuDe.find(".qp-duan").remove(); $tieuDe.removeClass("qp-2dong");
                        if (tc && !$.trim($tieuDe.text())) $tieuDe.text(tc);
                        return;
                    }
                    var t = $tieuDe[0], le = function () { return Array.prototype.filter.call(t.childNodes, function (n) { return n.nodeType === 3 && $.trim(n.textContent); }); };
                    var $w = $tieuDe.children(".qp-ttl");
                    if ($w.length && $w.children(".qp-duan").length && !le().length) return;   // đã đúng → không ghi lại (tránh vòng lặp với script đồng bộ tiêu đề)
                    if (!$w.length) $w = $("<span class='qp-ttl'><span class='qp-ten'></span></span>").appendTo(t);
                    var tx = $.trim(le().map(function (n) { return n.textContent; }).join(""));
                    if (tx) { $w.children(".qp-ten").text(tx).attr("title", tx); le().forEach(function (n) { n.parentNode.removeChild(n); }); }
                    var $d = $tieuDe.find(".qp-duan");
                    if (!$d.length) $d = $("<span class='qp-duan'></span>").attr("title", "Dự án: " + tenDA).html("<i class='fas fa-project-diagram'></i>" + E(tenDA));
                    if (!$d.parent().is($w)) $w.append($d);
                    $tieuDe.addClass("qp-2dong");
                };
                ganDA(); $da.addClass("qp-da-an");
                if (w.MutationObserver) { moDA = new MutationObserver(function () { setTimeout(ganDA, 0); }); moDA.observe($tieuDe[0], { childList: true, characterData: true, subtree: true }); }   // script khác ghi lại tiêu đề → gắn lại
            }
            $bar = $hd.add($kh);   // các lệnh tìm chip bên dưới tìm trong thanh gốc + dòng kế hoạch
        } else $f.prepend($bar);

        function ve() {
            var t = ddl("TrangThaiId"), n = ddl("NguoiThucHienId"), d = dp("DuKienDenNgay"), p = so("TienDo");
            var TT = { 1: ["Mới", "fa-plus-circle"], 2: ["Đã giao", "fa-user-tag"], 3: ["Đang làm", "fa-spinner"], 4: ["Chờ test", "fa-user-check"], 5: ["Chờ xác nhận", "far fa-clock"], 6: ["Hoàn thành", "fa-check-circle"], 7: ["Lỗi", "fa-exclamation-circle"], 8: ["Sửa lỗi", "fa-tools"] }[+(t && t.value())];
            $bar.find("[data-qp=tt] .qp-v").text(t ? ($.trim(t.text()) || (TT && TT[0]) || "Trạng thái") : "—");
            $bar.find("[data-qp=tt]").attr("data-tt", t ? t.value() : "").find("i").first().attr("class", TT ? (/^far /.test(TT[1]) ? TT[1] : "fas " + TT[1]) : "fas fa-circle-notch");
            $bar.find("[data-qp=nth] .qp-v").text(n ? (n.value() ? n.text() : "Chưa giao") : "—");
            var dv = d && d.value(), tre = dv && dv < new Date(new Date().setHours(0, 0, 0, 0));
            $bar.find("[data-qp=han] .qp-v").text(dv ? "Hạn " + ngayVN(dv) : "Chưa có hạn"); $bar.find("[data-qp=han]").toggleClass("is-tre", !!tre);
            var pv = p ? (+p.value() || 0) : null; $bar.find("[data-qp=td] .qp-v").text(pv == null ? "—" : pv + "%");
            $bar.find("[data-qp=td]").css("--qp-td", (pv || 0) + "%").addClass("qp-co-td");
            var $goc = $f.find("#btnLuu").first(), khoa = $goc.length ? $goc.prop("disabled") : false;   // 03/12: việc đã hoàn thành → nút lưu gốc khoá thì nút Cập nhật nhanh cũng khoá
            $bar.find("[data-qp=luu]").prop("disabled", khoa).attr("title", khoa ? "Đang khoá (công việc đã hoàn thành hoặc chưa đủ quyền)" : "Cập nhật (Ctrl+Enter)");
            var $ht = coHoanThanh(); $bar.find("[data-qp=ht]").prop("hidden", !$ht.length).find("span").text($ht.length ? ($.trim($ht.text()) || "Hoàn thành") : "Hoàn thành");
            if (!t) $bar.find("[data-qp=tt]").prop("hidden", true); if (!n) $bar.find("[data-qp=nth]").prop("hidden", true); if (!d) $bar.find("[data-qp=han]").prop("hidden", true); if (!p) $bar.find("[data-qp=td]").prop("hidden", true);
        }
        ["TrangThaiId", "NguoiThucHienId"].forEach(function (id) { var x = ddl(id); if (x) x.bind("change", ve); });
        var d0 = dp("DuKienDenNgay"); if (d0) d0.bind("change", ve); var p0 = so("TienDo"); if (p0) p0.bind("change", ve);
        ve(); setTimeout(ve, 800); setTimeout(ve, 2500);

        function chonDS(id, neo) {
            var x = ddl(id); if (!x) return; var tf = x.options.dataTextField || "Text", vf = x.options.dataValueField || "Value", cur = String(x.value() || "");
            var ds = (x.dataSource.view() || []).slice(0, 40).map(function (it) { var v = String(it[vf] == null ? "" : it[vf]); return ["angle-right", it[tf], function () { x.value(v); x.trigger("change"); daDoi($(neo)); ve(); }, v === cur]; });
            if (!ds.length) { var bao = id === "TrangThaiId" ? "Không có trạng thái nào được phép chuyển với quyền hiện tại." : "Danh sách đang trống."; if (typeof w.showErrorNotify === "function") w.showErrorNotify(bao); return; }
            if (ds.length > 15) { x.open(); x.focus(); return; }   // danh sách dài → mở ô chọn gốc (có tìm kiếm)
            menu(neo, ds);
        }
        function datHan(neo) {
            var d = dp("DuKienDenNgay"); if (!d) return; var them = function (n) { return function () { var x = new Date(); x.setHours(0, 0, 0, 0); x.setDate(x.getDate() + n); d.value(x); d.trigger("change"); daDoi($(neo)); ve(); }; };
            menu(neo, [["calendar-day", "Hôm nay", them(0)], ["calendar-plus", "Ngày mai", them(1)], ["calendar-plus", "+3 ngày", them(3)], ["calendar-week", "+7 ngày", them(7)], ["calendar-alt", "Chọn ngày khác…", function () { d.open(); }]]);
        }
        function datTienDo(neo) {
            var p = so("TienDo"); if (!p) return; var cur = +p.value() || 0;
            menu(neo, [0, 25, 50, 75, 90, 100].map(function (v) { return ["percent", v + "%", function () { p.value(v); p.trigger("change"); daDoi($(neo)); ve(); }, v === cur]; }));
        }
        function hanhDong(a, neo) {
            if (a === "tt") return chonDS("TrangThaiId", neo);
            if (a === "nth") return chonDS("NguoiThucHienId", neo);
            if (a === "han") return datHan(neo);
            if (a === "td") return datTienDo(neo);
            if (a === "gio") return $("#sbBamGioNut").trigger("click");
            if (a === "bl") { $("#btnExpandDiscussion").trigger("click"); setTimeout(function () { var ed = typeof w.qlcvEditorBinhLuan === "function" ? w.qlcvEditorBinhLuan("CommentEditor") : $("#CommentEditor").data("kendoEditor"); if (ed) { ed.focus(); var el = $(ed.body).closest(".k-editor, .k-editor-inline")[0] || $("#CommentEditor").closest(".k-editor")[0]; if (el && el.scrollIntoView) el.scrollIntoView({ block: "center", behavior: "smooth" }); } }, 250); return; }
            if (a === "kq") { $("#btnOpenResult").trigger("click"); setTimeout(function () { $("#KetQuaCongViec").trigger("focus"); }, 250); return; }
            if (a === "ls") return $("#btnOpenHistory").trigger("click");
            if (a === "ht") { var $ht = coHoanThanh(); if ($ht.length) $ht.trigger("click"); return; }
            if (a === "luu") { var $l = $(".k-window:visible #btnLuu:visible, #btnLuu:visible").first(); if ($l.length && !$l.prop("disabled")) $l.trigger("click"); return; }
            if (a === "phim") return phim();
        }
        $bar.on("click", "[data-qp]", function () { hanhDong(this.getAttribute("data-qp"), this); });

        function phim() {
            var ds = [["S", "Đổi trạng thái"], ["P", "Đổi người thực hiện"], ["D", "Đổi hạn"], ["T", "Đổi tiến độ"], ["B", "Bấm giờ làm việc"], ["M", "Viết bình luận"], ["R", "Báo cáo kết quả"], ["H", "Xem lịch sử"], ["N", "Thêm đầu việc (chi tiết công việc)"], ["1 – 7", "Chuyển tab"], ["Ctrl + Enter", "Cập nhật"], ["Ctrl + Shift + Enter", "Hoàn thành / duyệt"], ["Esc", "Đóng menu"]];
            var $d = $("<div class='qp-phim' role='dialog' aria-label='Phím tắt'><div class='qp-phim__hop'><div class='qp-phim__dau'><b>Phím tắt — xử lý công việc</b><button type='button' aria-label='Đóng'><i class='fas fa-times'></i></button></div><table>" +
                ds.map(function (z) { return "<tr><td><kbd>" + z[0] + "</kbd></td><td>" + z[1] + "</td></tr>"; }).join("") + "</table></div></div>").appendTo("body");
            var dong = function () { $d.remove(); $(document).off("keydown.qpPhim"); };
            $d.on("click", function (e) { if (e.target === $d[0] || $(e.target).closest("button").length) dong(); });
            $(document).on("keydown.qpPhim", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } });
        }

        var TAB = ["chitietcongviec-tab", "kiemthu-tab", "diemhieuqua-tab", "morong-tab", "tepdinhkem-tab", "phancong-tab", "thongtinchung-tab"];
        $(document).off("keydown.qp").on("keydown.qp", function (e) {
            if (!$.contains(document, $bar[0]) || !$bar.first().is(":visible")) { $(document).off("keydown.qp"); return; }
            if ($(".qp-phim, .qn-k, .k-animation-container:visible .k-list-container").length) return;
            var t = e.target, go = !!t && (/^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName) || t.isContentEditable || $(t).closest(".k-editor, iframe").length);
            if ((e.ctrlKey || e.metaKey) && e.shiftKey && e.key === "Enter") { var $ht = coHoanThanh(); if ($ht.length) { e.preventDefault(); $ht.trigger("click"); } return; }
            if (go || e.ctrlKey || e.metaKey || e.altKey) return;
            var m = { s: "tt", p: "nth", d: "han", t: "td", b: "gio", m: "bl", r: "kq", h: "ls", "?": "phim" }[String(e.key).toLowerCase()];
            if (m) { var $n = $bar.find("[data-qp=" + m + "]:visible").first(); if ($n.length || m === "phim") { e.preventDefault(); hanhDong(m, $n[0] || $bar[0]); } return; }
            if (String(e.key).toLowerCase() === "n" && $("#gridDataSubTask_btnAdd:visible").length) { e.preventDefault(); $("#chitietcongviec-tab").trigger("click"); $("#gridDataSubTask_btnAdd").trigger("click"); return; }
            if (/^[1-7]$/.test(e.key)) { var $t = $("#" + TAB[+e.key - 1] + ":visible"); if ($t.length) { e.preventDefault(); $t.trigger("click"); } }
        });
    }
    function quet() {
        var $f = $("#frmQuanLyCongViec"); if (!$f.length) return;
        if ($f.is(":visible")) dung($f);
        // 03/12/2026: bố cục đã sắp xong → hiện nội dung MỘT lần (site.js mở cửa sổ với lớp sb-cho-dung để không thấy bước sắp xếp)
        var $wr = $f.closest(".k-window");
        if ($wr.hasClass("sb-cho-dung") && !$wr.data("qpDoYen")) {
            // chỉ gỡ lớp che khi bố cục ĐỨNG YÊN (vị trí thanh tab + chiều cao đầu trang không đổi ~250ms), tối đa 2,5 giây
            $wr.data("qpDoYen", true);
            var cu = "", yen = 0, bd = Date.now();
            var t = setInterval(function () {
                var tab = $f.find("#tabQuanLyDuAn")[0], hd = $f.find(".modal-header")[0];
                var m = (tab ? Math.round(tab.getBoundingClientRect().top) + ":" + tab.offsetHeight : "") + "|" + (hd ? hd.offsetHeight : "") + "|" + ($f.find("#qpBar").length ? 1 : 0);
                yen = m === cu ? yen + 1 : 0; cu = m;
                if ((yen >= 5 && $f.data("qp")) || Date.now() - bd > 2500 || !$wr.closest("body").length) {
                    clearInterval(t); $wr.removeData("qpDoYen"); w.requestAnimationFrame(function () { $wr.removeClass("sb-cho-dung"); });
                }
            }, 50);
        }
    }
    $(document).on("ajaxComplete.qp", function () { setTimeout(quet, 300); });
    if (w.MutationObserver) new MutationObserver(function () { clearTimeout(w.__qpHen); w.__qpHen = setTimeout(quet, 250); }).observe(document.body, { childList: true, subtree: false });
    $(quet);
})(window.jQuery, window);

/* 02/12 — Kiểm thử: bấm vào dòng = Xem (không cần nhắm nút nhỏ); bấm nút/ô chọn vẫn như cũ */
(function ($) {
    if (!$ || window.__sbKtDong) return; window.__sbKtDong = true;
    $(document).on("click", "#gridDataLoi .k-grid-content tbody > tr[data-uid]", function (e) {
        if ($(e.target).closest("button, a, input, label, .k-checkbox, td:first-child").length) return;
        $(this).find(".qlcv-test-row-actions .btn-info").first().trigger("click");
    });
})(window.jQuery);

/* 02/12 — NHẬN DIỆN THAY ĐỔI MỚI từ lần bạn xem trước (kiểu Jira «updated since last visit» / ClickUp chấm xanh)
   Mỗi lần mở popup lưu ảnh chụp gọn vào localStorage (smartBee.qlcvXem.<Id>): trạng thái, người thực hiện, hạn, tiến độ, đầu việc.
   Lần mở sau so với ảnh chụp: thanh 🔔 1 dòng đầu popup + nhãn «Mới»/«Đổi» trên dòng đầu việc + «Mới» trên bình luận gửi sau lần xem + chấm trên tab. */
(function ($, w) {
    "use strict";
    if (!$ || w.__qpMoi) return; w.__qpMoi = true;
    var TIEN = "smartBee.qlcvXem.";
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function ddlTxt(id) { var d = $("#frmQuanLyCongViec #" + id).data("kendoDropDownList"); return d ? { v: String(d.value() || ""), t: String(d.text() || "").trim() } : null; }
    function ngay(v) { if (!v) return ""; var d = v instanceof Date ? v : new Date(v); return isNaN(d) ? "" : ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear(); }
    function gio(t) { var d = new Date(t); return ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + " " + ("0" + d.getHours()).slice(-2) + ":" + ("0" + d.getMinutes()).slice(-2); }
    function ttCon(x) { var c = x.ClientTrangThaiCongViec || {}; return String(c.Value != null && c.Value !== "" ? c.Value : (x.TrangThaiId == null ? "" : x.TrangThaiId)); }
    function chup() {
        var g = $("#gridDataSubTask").data("kendoGrid"), dsCon = {};
        if (g) (g.dataSource.data() || []).forEach(function (x) { if (x.Id && !/^0{8}/.test(x.Id)) dsCon[String(x.Id).toLowerCase()] = [x.TenCongViecCon || "", ttCon(x), ngay(x.NgayHoanThanh), +x.SoGioCong || 0, x.BlockedFlag === true ? 1 : 0]; });
        var dp = $("#frmQuanLyCongViec #DuKienDenNgay").data("kendoDatePicker"), td = $("#frmQuanLyCongViec #TienDo").data("kendoNumericTextBox");
        return { tt: ddlTxt("TrangThaiId"), nth: ddlTxt("NguoiThucHienId"), han: dp ? ngay(dp.value()) : "", td: td ? (td.value() || 0) : null, con: dsCon };
    }
    function docCu(id) { try { return JSON.parse(localStorage.getItem(TIEN + id) || "null"); } catch (e) { return null; } }
    function luu(id, s) {
        try {
            localStorage.setItem(TIEN + id, JSON.stringify(s));
            if (Math.random() < .1) {   // dọn bớt khi quá 400 công việc
                var ks = []; for (var i = 0; i < localStorage.length; i++) { var k = localStorage.key(i); if (k && k.indexOf(TIEN) === 0) { try { ks.push([k, JSON.parse(localStorage.getItem(k)).t || 0]); } catch (e) { ks.push([k, 0]); } } }
                if (ks.length > 400) ks.sort(function (a, b) { return a[1] - b[1]; }).slice(0, ks.length - 400).forEach(function (k) { localStorage.removeItem(k[0]); });
            }
        } catch (e) { }
    }
    function soSanh(cu, moi) {
        var ds = [], hang = {};
        if (cu.tt && moi.tt && cu.tt.v !== moi.tt.v) ds.push("Trạng thái: " + (cu.tt.t || "—") + " → " + (moi.tt.t || "—"));
        if (cu.nth && moi.nth && cu.nth.v !== moi.nth.v) ds.push("Người thực hiện: " + (cu.nth.t || "chưa giao") + " → " + (moi.nth.t || "chưa giao"));
        if ((cu.han || "") !== (moi.han || "")) ds.push("Hạn: " + (cu.han || "—") + " → " + (moi.han || "—"));
        if (cu.td != null && moi.td != null && +cu.td !== +moi.td) ds.push("Tiến độ: " + cu.td + "% → " + moi.td + "%");
        var a = cu.con || {}, b = moi.con || {}, them = 0, doi = 0, bot = 0;
        Object.keys(b).forEach(function (k) {
            if (!a[k]) { them++; hang[k] = { loai: "moi", ghi: "Đầu việc mới" }; return; }
            var x = a[k], y = b[k], ly = [];
            if (x[0] !== y[0]) ly.push("tên"); if (x[1] !== y[1]) ly.push("trạng thái"); if (x[2] !== y[2]) ly.push("ngày hoàn thành " + (x[2] || "—") + " → " + (y[2] || "—"));
            if (x[3] !== y[3]) ly.push("giờ công " + x[3] + " → " + y[3]); if (x[4] !== y[4]) ly.push(y[4] ? "bị dừng" : "hết dừng");
            if (ly.length) { doi++; hang[k] = { loai: "doi", ghi: "Đã đổi: " + ly.join(", ") }; }
        });
        Object.keys(a).forEach(function (k) { if (!b[k]) bot++; });
        if (them) ds.push("+" + them + " đầu việc mới"); if (doi) ds.push(doi + " đầu việc thay đổi"); if (bot) ds.push(bot + " đầu việc bị xoá");
        return { ds: ds, hang: hang, them: them, doi: doi };
    }
    var phien = null;   // { id, cu, kq, cmMoi }
    function veThanh() {
        if (!phien || !phien.cu) return;
        var ds = phien.kq.ds.slice(); if (phien.cmMoi) ds.push(phien.cmMoi + " bình luận mới"); if (phien.loi) ds.push(phien.loi);
        var $f = $("#frmQuanLyCongViec"); $f.find(".qp-moi-thanh").remove();
        $("#chitietcongviec-tab .qp-cham").remove(); if (phien.kq.them || phien.kq.doi) $("#chitietcongviec-tab").append("<span class='qp-cham' title='Có đầu việc mới / thay đổi'></span>");
        if (!ds.length) return;
        var $t = $("<div class='qp-moi-thanh' role='status'><i class='fas fa-bell'></i><b>" + ds.length + " thay đổi</b><span class='qp-moi-tu'>từ lần bạn xem " + gio(phien.cu.t) + "</span><span class='qp-moi-ds'>" + ds.map(E).join("<i>·</i>") + "</span><button type='button' class='qp-moi-dong' title='Đã xem — ẩn'><i class='fas fa-times'></i></button></div>")
            .attr("title", ds.join("\n"));
        var $neo = $f.find("#qlcvStats").first(); if ($neo.length) $neo.before($t); else $f.prepend($t);
        $t.on("click", ".qp-moi-dong", function () { $t.remove(); });
    }
    function danhDauHang() {
        if (!phien || !phien.cu) return;
        var g = $("#gridDataSubTask").data("kendoGrid"); if (!g) return;
        g.tbody.find(".qp-moi-nhan").remove(); g.tbody.find("tr").removeClass("qp-hang-moi qp-hang-doi");
        (g.dataSource.data() || []).forEach(function (x) {
            var h = phien.kq.hang[String(x.Id || "").toLowerCase()]; if (!h) return;
            var $tr = g.tbody.find("tr[data-uid='" + x.uid + "']").addClass(h.loai === "moi" ? "qp-hang-moi" : "qp-hang-doi");
            $tr.children("td").eq(g.columns[0] && g.columns[0].command ? 1 : 0).prepend("<span class='qp-moi-nhan is-" + h.loai + "' title='" + E(h.ghi) + "'>" + (h.loai === "moi" ? "Mới" : "Đổi") + "</span>");
        });
        if (!g.__qpMoi) { g.__qpMoi = true; g.bind("dataBound", function () { setTimeout(danhDauHang, 0); }); }
    }
    function danhDauCm(arr) {
        if (!phien || !phien.cu || !Array.isArray(arr)) return;
        var n = 0;
        arr.forEach(function (c) { var t = new Date(c.NgayGui).getTime(); if (t && t > phien.cu.t) { n++; var el = document.getElementById(c.Id); if (el && !$(el).find(".qp-moi-nhan").length) $(el).addClass("qp-cm-moi").find(".qlcv-cm-head").first().prepend("<span class='qp-moi-nhan is-moi'>Mới</span>"); } });
        phien.cmMoi = n; veThanh();
    }
    /* kiểm thử: dòng tạo / sửa sau lần xem trước → «Mới» / «Đổi» (lưới chỉ nạp khi mở tab) */
    function danhDauLoi() {
        var g = $("#gridDataLoi").data("kendoGrid"); if (!g || !phien || !phien.cu) return;
        if (!g.__qpMoi) { g.__qpMoi = true; g.bind("dataBound", function () { setTimeout(danhDauLoi, 0); }); }
        var moi = 0, doi = 0; g.tbody.find(".qp-moi-nhan").remove(); g.tbody.find("tr").removeClass("qp-hang-moi qp-hang-doi");
        (g.dataSource.view() || []).forEach(function (x) {
            var tao = new Date(x.NgayTao).getTime() || 0, sua = new Date(x.NgaySua).getTime() || 0, loai = tao > phien.cu.t ? "moi" : sua > phien.cu.t ? "doi" : "";
            if (!loai) return; loai === "moi" ? moi++ : doi++;
            var $tr = g.tbody.find("tr[data-uid='" + x.uid + "']").addClass("qp-hang-" + loai), $td = $tr.children("td").filter(function () { return /TenChiTiet|chi tiết/i.test(g.columns[$(this).index()] && (g.columns[$(this).index()].field || g.columns[$(this).index()].title) || ""); }).first();
            ($td.length ? $td : $tr.children("td").eq(3)).prepend("<span class='qp-moi-nhan is-" + loai + "'>" + (loai === "moi" ? "Mới" : "Đổi") + "</span>");
        });
        phien.loi = (moi ? moi + " kiểm thử mới" : "") + (moi && doi ? " · " : "") + (doi ? doi + " kiểm thử cập nhật" : "");
        veThanh();
    }
    function batDau($f) {
        var id = String($f.find("input[name=Id]").first().val() || "").toLowerCase();
        if (!id || /^0{8}/.test(id) || $f.data("qpMoi") === id) return; $f.data("qpMoi", id);
        setTimeout(function () {
            var cu = docCu(id), moi = chup();
            phien = { id: id, cu: cu, kq: cu ? soSanh(cu, moi) : { ds: [], hang: {} }, cmMoi: 0 };
            moi.t = Date.now(); luu(id, moi);
            veThanh(); danhDauHang(); danhDauLoi();
            if (w.__qpCmCho && w.__qpCmCho.id === id) { danhDauCm(w.__qpCmCho.arr); w.__qpCmCho = null; }
        }, 700);
    }
    $(document).on("ajaxComplete.qpmoi", function (e, xhr, s) {
        if (!s || !/PhanHoi_CongViec\/GetList/i.test(s.url || "")) return;
        var m = /CongViecId=([0-9a-f-]{36})/i.exec(s.url || ""); if (!m) return;
        var arr = xhr && xhr.responseJSON; var id = m[1].toLowerCase();
        setTimeout(function () { if (phien && phien.id === id) danhDauCm(arr); else w.__qpCmCho = { id: id, arr: arr }; }, 50);
    });
    function quet() { var $f = $("#frmQuanLyCongViec"); if ($f.length && $f.is(":visible") && $("#gridDataSubTask").length) batDau($f); }
    $(document).on("ajaxComplete.qpmoi2", function () { setTimeout(quet, 400); });
    if (w.MutationObserver) new MutationObserver(function () { clearTimeout(w.__qpMoiHen); w.__qpMoiHen = setTimeout(quet, 300); }).observe(document.body, { childList: true });
})(window.jQuery, window);
