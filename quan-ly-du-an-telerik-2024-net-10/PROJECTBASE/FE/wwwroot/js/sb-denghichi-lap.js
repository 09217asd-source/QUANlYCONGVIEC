/* 16/12/2026 — làm gọn trang lập «Xin tạm ứng / Hoàn ứng / Xin thanh toán» (<section class="content dnl">): người lập chỉ thấy ô phải điền.
   Form, kiểm tra và cách lưu giữ nguyên PopupDetail; ở đây chỉ ẩn ô máy tự điền (người xử lý, trạng thái chi, số tiền bằng chữ…), đổi nhãn cho dễ hiểu,
   đưa bảng khoản chi lên trước phần chứng từ. Ô nào người dùng SỬA được (kế toán, hiệu chỉnh hộ) thì vẫn hiện. */
(function (w, $) {
    "use strict";
    $(function () {
        var $g = $(".dnl"), $f = $g.find("form").first(), $b = $f.find(".modal-body").first();
        if (!$b.length) return;
        $f[0].addEventListener("submit", function (e) { e.preventDefault(); });   // biểu mẫu luôn gửi bằng ajax; chặn trình duyệt tự gửi (trang trắng, mất phần đã nhập)
        function cot(id) { return $f.find("#" + id).first().closest("[class*='col-']"); }
        function khoa(id) { var $x = $f.find("#" + id), o = $x.data("kendoDropDownList"); return $x.length && ($x.prop("disabled") || (o && o.wrapper.find(".k-disabled,.k-state-disabled").addBack(".k-disabled,.k-state-disabled").length > 0)); }
        function nhan($c, chu) { var $l = $c.find("label").first(), $s = $l.find(".text-danger").detach(); $l.text(chu + " ").append($s); }
        ["LyDoFix", "LyDo"].forEach(function (i) { if ($f.find("#" + i).length) nhan(cot(i), "Nội dung"); });

        // 1) ô máy tự điền
        giuNguoi();
        setTimeout(function () {
            ["TrangThaiChiId", "NguoiXacNhanId", "ddlNguoiYeuCauId"].forEach(function (i) { if (khoa(i)) cot(i).addClass("dnl-an"); });
            don();
        }, 0);
        cot("SoTienTamUng_Chu").addClass("dnl-an");
        // phiếu đã duyệt đủ: máy chủ khoá sửa (KhoaPhieuTaiChinh) nên «Lưu» / «Gửi» luôn bị từ chối → không hiện; người hiệu chỉnh hộ (có ô Level) giữ nguyên
        if (/true/i.test($f.find("[name=IsDuyet]").val() || "") && $f.find("[name=Level]").is("[type=hidden]")) { $f.find("#btnLuu,#btnKeToanLuu").remove(); $f.find(".modal-footer").filter(function () { return !$(this).find("button:not(.mr-auto)").length; }).addClass("dnl-an"); }
        if ($f.find("[data-tc-phieu]").length) cot("LyDoTraVeText").addClass("dnl-an");   // lý do trả lại đã có ở thanh tiến trình đầu phiếu

        // 1b) lập mới: không chọn sẵn dự án đầu danh sách (dễ gửi nhầm dự án); mở từ một dự án / một phiếu tạm ứng thì giữ
        var moi = /false/i.test($f.find("[name=IsEdit]").val() || ""), thamSo = new URLSearchParams(location.search);
        function oDuAn() { return $f.find("#DuAnId").data("kendoDropDownList"); }
        function coDuAn() { var o = oDuAn(), v = o ? String(o.value() || "") : ""; return !o || (v && !/^0{8}-/.test(v)); }
        // danh sách dự án lỗi mạng một nhịp thì tự tải lại 3 lần (trước đây ô trống hẳn, phải tải lại trang)
        (function (o) {
            if (!o) return;
            var lan = 0;
            (function xem() {
                if (o.dataSource.total() || lan++ >= 3) { if (!o.dataSource.total()) loi("Chưa tải được danh sách dự án. Kiểm tra mạng rồi tải lại trang."); return; }
                setTimeout(function () { if (!o.dataSource.total()) o.dataSource.read(); xem(); }, 2500);
            })();
        })(oDuAn());
        if (moi && !thamSo.get("duAn") && !thamSo.get("tamung")) (function (o) {
            if (!o) return;
            function trong() { if (o.dataSource.total() > 1) { o.value(""); o.text("Chọn dự án"); o.trigger("change"); } }
            if (o.dataSource.total()) trong(); else o.one("dataBound", function () { setTimeout(trong, 0); });
        })(oDuAn());

        // 1c) Hoàn ứng: dự án luôn là dự án của phiếu tạm ứng gốc (biểu mẫu cũ để ô này nhảy về dự án đầu danh sách → quyết toán nhầm dự án)
        if ($f.find("#TamUngId").length) $(document).ajaxSuccess(function (e, x, s) {
            if (!/\/QuanLyTamUng\/GetById/i.test(s.url || "")) return;
            var d = x.responseJSON && x.responseJSON.Data, o = oDuAn();
            if (!d || !d.DuAnId || !o) return;
            function dat() {
                var id = String(d.DuAnId).toLowerCase();
                if (!o.dataSource.data().some(function (r) { return String(r.Value).toLowerCase() === id; })) o.dataSource.add({ Text: $.trim((d.MaDuAn || "") + " " + (d.TenDuAn || "")) || "Dự án của phiếu tạm ứng", Value: d.DuAnId });
                o.value(d.DuAnId); o.trigger("change");
            }
            if (o.dataSource.total()) dat(); else o.one("dataBound", function () { setTimeout(dat, 0); });
        });

        // Người đang giữ phiếu không có trong danh sách chọn (vd. giám đốc) → ô tự nhảy về người đầu danh sách, lưu là đổi nhầm người giữ phiếu.
        // Giữ đúng người của phiếu; luồng duyệt tự động (không phải hiệu chỉnh hộ) thì ô này không cần hiện.
        function giuNguoi() {
            var $x = $f.find("#NguoiXacNhanId"), o = $x.data("kendoDropDownList"), goc = $x.length && $x[0].defaultValue;
            if (!o || !goc) return;
            function dat() {
                if (!o.dataSource.total() || o.value().toLowerCase() === goc.toLowerCase()) return;
                if (!o.dataSource.data().some(function (r) { return String(r.Value).toLowerCase() === goc.toLowerCase(); })) o.dataSource.add({ Text: "Người đang giữ phiếu", Value: goc });
                o.value(goc);
            }
            if (o.dataSource.total()) dat(); else o.one("dataBound", function () { setTimeout(dat, 0); });
            if (/true/i.test($f.find("[name=IsQuyTrinhTuDong]").val() || "") && $f.find("[name=Level]").is("[type=hidden]")) cot("NguoiXacNhanId").addClass("dnl-an");
        }

        // 2) «Ghi chú» bắt buộc ở biểu mẫu cũ: chưa ghi gì thì lấy theo nội dung, không bắt nhập hai lần
        var $ly = $f.find("#LyDoFix,#LyDo").first(), $gc = $f.find("#GhiChuFix").first(), tay = false;
        if ($gc.length && $ly.length) {
            if (!$.trim($gc.val()) || $.trim($gc.val()) === $.trim($ly.val())) {
                cot("GhiChuFix").addClass("dnl-an");
                $ly.on("input change", function () { if (!tay) $gc.val($ly.val()); });
                if ($.trim($ly.val())) $gc.val($ly.val());
            }
            $gc.on("input", function () { tay = true; });
        }

        // 3) bảng khoản chi trước, chứng từ sau
        var $ct = $f.find(".formChiTiet").first(), $tep = $f.find("#uploadFileBase").closest(".formTepDinhKem,.row");
        if ($ct.length) {
            nhan($ct, "Các khoản chi");
            var $khoi = $ct.nextAll().addBack();
            if ($tep.length && !$.contains($ct[0], $tep[0]) && $khoi.index($tep) < 0) {
                var $dau = $tep.parent()[0] === $ct.parent()[0] ? $tep : $tep.parentsUntil($ct.parent()).last();
                $khoi.filter(":not(script):not(style)").each(function () { $dau[0].parentNode.insertBefore(this, $dau[0]); });   // DOM thuần: jQuery .insertBefore chạy lại script trong khối → lưới khởi tạo hai lần
            }
        }
        var $tu = $f.find("#tabChiTiet").first();   // «Xin tạm ứng»: bảng khoản chi nằm trong tab
        if ($tu.length && $tep.length) {
            var neo = $tep.parentsUntil($b).addBack().first()[0];   // cả khối tệp (nhãn, nút quét), không chen vào giữa
            [$tu[0], $f.find("#tabChiTietContent")[0]].forEach(function (e) { if (e) $b[0].insertBefore(e, neo); });
            $tu.find("#ChiTiet-tab").text("Các khoản chi");
            if (moi) $tu.find("#hoanung-tab").closest("li").addClass("dnl-an");   // phiếu mới chưa có gì để hoàn ứng; các khoản còn treo xem ở khung bên phải
        }
        $f.find("label").filter(function () { return /^\s*Tệp đính kèm\s*$/.test($(this).text()); }).text("Hoá đơn, chứng từ");
        var $tong = $f.find("#TongTienTamUng,#SoTienTamUng").filter("[readonly]").first();
        if ($tong.length && ($ct.length || $tu.length)) $tong.closest("[class*='col-']").find("label").first().append(" <span class='dnl-goiy'>tự cộng từ các khoản chi bên dưới</span>");

        // Mở trong trang thì lưới dựng SAU đoạn nối «tự cộng tiền» của biểu mẫu (popup thì trước) → nối lại ở đây, nếu không số tiền đứng ở 0
        function noiTong(lan) {
            var g = $f.find("#gridDataChiTiet,#gridDataSubTask").first().data("kendoGrid"), tinh = w.calculateTongTienTamUng;
            if (typeof tinh !== "function") return;
            if (!g) { if (lan < 25) setTimeout(function () { noiTong(lan + 1); }, 200); return; }
            vuaKhung(g);
            g.bind("edit", function (e) { e.container.find("[name=NoiDung]").attr("placeholder", "Nội dung khoản chi"); });
            function boNull() { g.tbody.find("td").each(function () { if (!this.children.length && $.trim(this.textContent) === "null") this.textContent = ""; }); }   // khoản mới chưa có số: lưới in chữ «null»
            g.bind("edit", boNull); g.bind("dataBound", boNull);
            // Sửa theo ô (Xin tạm ứng): chạm sang ô khác thì ô cũ đóng, thẻ xê dịch nên cú chạm bị mất → tự mở đúng ô vừa chạm
            if (g.wrapper.is("#gridDataSubTask")) g.wrapper.on("mousedown", "tr[data-uid] > td", function () {
                var uid = $(this).parent().attr("data-uid"), i = this.cellIndex, c = g.columns[i];
                if (!c || c.command || !c.field || c.field === "ThanhTien" || $(this).hasClass("k-edit-cell")) return;
                setTimeout(function () {
                    var $o = g.tbody.find("tr[data-uid='" + uid + "']").children().eq(i);
                    if ($o.length && !$o.hasClass("k-edit-cell") && (!g.editable || g.editable.end())) { if (g.editable) g.closeCell(); g.editCell(g.tbody.find("tr[data-uid='" + uid + "']").children().eq(i)); }
                }, 220);
            });
            g.dataSource.unbind("change", tinh); g.dataSource.bind("change", tinh);
            var hen = null;
            g.dataSource.bind("change", function () {   // biểu mẫu gán số tiền bằng mã nên ô không báo đổi → khung «Tình hình tạm ứng gốc» đứng ở 0 đ, báo thừa sai
                clearTimeout(hen); hen = setTimeout(function () { var o = $f.find("#TongTienTamUng").data("kendoNumericTextBox"); if (o) o.trigger("change"); }, 400);
            });
            if (g.dataSource.view().length) tinh();
        }
        // Bảng khoản chi vừa khung: cột số co lại theo nội dung, «Nội dung» lấy phần còn lại (trước đây «Thành tiền» bị đẩy khuất sang phải)
        function vuaKhung(g) {
            var R = { DonViTinh: 84, SoLuong: 84, DonGia: 124, ThanhTien: 132, GhiChu: 110 }, con = g.wrapper.width() - 2, nd = null;
            if (con < 640 || typeof g.resizeColumn !== "function") return;   // điện thoại: lưới tự thành thẻ / cuộn ngang
            g.columns.forEach(function (c) { if (c.hidden) return; if (c.field === "NoiDung") { nd = c; return; } var r = R[c.field] || (c.command ? ($tu.length ? 60 : 112) : parseInt(c.width, 10) || 90); if (R[c.field] || c.command && c.command.length === 1) g.resizeColumn(c, r); con -= r; });
            if (nd && con > 120) g.resizeColumn(nd, con);
        }
        noiTong(0);

        // 3b) «Quét OCR»: khai báo cũ trỏ tới ô không có trong biểu mẫu nên không điền được gì. Nội dung → ô Nội dung (nếu trống); số tiền → thêm một khoản chi để người lập kiểm lại
        $f.on("sb:ocr", function (e) {
            var ra = e.ra || {}, g = $f.find("#gridDataChiTiet,#gridDataSubTask").first().data("kendoGrid"), nd = ra.trichYeu || "";
            if (nd && $ly.length && !$.trim($ly.val())) { $ly.val(nd).trigger("input").trigger("change"); e.da.push("Nội dung"); }
            if (!g || !(ra.soTien > 0)) return;
            if (dangSua().length) { e.da.push("số tiền " + kendo.toString(ra.soTien, "n0") + " đ chưa thêm vì có khoản chi đang nhập dở"); return; }
            g.one("edit", function (x) {
                var m = x.model, v = { NoiDung: nd || "Theo hoá đơn", DonViTinh: "lần", DonGia: ra.soTien };
                v["SoLan" in m ? "SoLan" : "SoLuong"] = 1;
                setTimeout(function () {
                    if (g.wrapper.is("#gridDataSubTask")) {   // sửa theo ô: đóng ô đang mở rồi ghi thẳng vào dòng
                        if (g.editable) g.closeCell();
                        Object.keys(v).forEach(function (k) { m.set(k, v[k]); }); m.set("ThanhTien", ra.soTien); g.refresh(); return;
                    }
                    Object.keys(v).forEach(function (k) {   // sửa theo dòng: điền vào ô nhập như người gõ (ghi thẳng vào dòng bị bộ kiểm tra ô trống chặn)
                        var $o = x.container.find("[name='" + k + "']"), n = $o.data("kendoNumericTextBox") || $o.data("kendoTextBox");
                        if (n) { n.value(v[k]); n.trigger("change"); }
                        else if ($o[0]) { $o[0].value = v[k]; $o[0].dispatchEvent(new Event("input", { bubbles: true })); $o[0].dispatchEvent(new Event("change", { bubbles: true })); }
                    });
                    var t = x.container.find("[name='ThanhTien']").data("kendoNumericTextBox"); if (t) { t.value(ra.soTien); t.trigger("change"); }
                }, 60);
            });
            g.addRow();
            e.da.push("khoản chi " + kendo.toString(ra.soTien, "n0") + " đ, kiểm lại rồi gửi");
        });

        // 4) «Gửi» khi dòng khoản chi còn đang sửa: tự lưu dòng rồi gửi tiếp; chưa có khoản nào (0 đ) thì không gửi — biểu mẫu cũ để lọt phiếu 0 đ
        var qua = false, dangDoi = false, can0 = !$f.find("#SoTienThanhToanTamUngDeNghi").length;   // hoàn ứng: được phép 0 đ
        function dangSua() { return $f.find(".k-grid .k-grid-update").filter(":visible").first(); }
        function tong() { var o = $f.find("#TongTienTamUng").data("kendoNumericTextBox"); return o ? Number(o.value()) || 0 : 1; }
        function loi(m) { (w.showErrorNotify || w.alert)(m); }
        // 16/12 (test thêm): từng khoản phải có nội dung, số lượng là số nguyên (CSDL lưu số nguyên; gõ 1,5 máy chủ báo lỗi tiếng Anh)
        function khoanSai() {
            var m = "";
            $f.find(".k-grid").each(function () {
                var lg = $(this).data("kendoGrid"), fs = lg && lg.dataSource.options.schema && lg.dataSource.options.schema.model && lg.dataSource.options.schema.model.fields;
                if (m || !fs || !fs.NoiDung || !fs.ThanhTien || !(fs.SoLuong || fs.SoLan)) return;
                $.each(lg.dataSource.data(), function (i, r) {
                    var sl = fs.SoLan ? r.SoLan : r.SoLuong;
                    if (!$.trim(r.NoiDung || "")) m = "Khoản chi dòng " + (i + 1) + " chưa ghi nội dung.";
                    else if (sl == null || sl === "" || Number(sl) % 1) m = "Khoản chi dòng " + (i + 1) + ": số lượng phải là số nguyên. Số lẻ thì ghi số lượng 1 và sửa đơn giá.";
                    return !m;
                });
            });
            return m;
        }
        // ô bắt buộc còn trống: biểu mẫu cũ chỉ hiện chữ nhỏ cạnh ô (có khi khuất màn) → báo rõ và cuộn tới ô
        function oThieu() {
            var v = $f.data("kendoValidator"); if (!v || v.validate()) return "";
            var $l = $f.find(".k-invalid,.input-validation-error").first(), $o = $l.closest("[class*='col-']");
            if ($o.length) $o[0].scrollIntoView({ block: "center" });
            return (v.errors() || [])[0] || "Còn ô bắt buộc chưa nhập.";
        }
        // chống bấm Gửi hai lần: đang gửi (hoặc vừa gửi xong, trang sắp chuyển) thì bỏ qua lần bấm sau
        var dangGui = false;
        $(document).ajaxSend(function (e, x, o) { if (/^\/QuanLy(TamUng|ThanhToanTamUng|DeNghiThanhToan)\/Post$/i.test(o.url || "")) dangGui = true; })
            .ajaxComplete(function (e, x, o) { if (/^\/QuanLy(TamUng|ThanhToanTamUng|DeNghiThanhToan)\/Post$/i.test(o.url || "") && !(x.responseJSON && x.responseJSON.IsSuccess)) dangGui = false; });
        $f[0].addEventListener("click", function (e) {
            if (dangGui && e.target.closest && e.target.closest(".modal-footer button")) { e.preventDefault(); e.stopImmediatePropagation(); }
        }, true);
        $f[0].addEventListener("click", function (e) {
            var nut = e.target.closest && e.target.closest("#btnLuu,#btnLuuTiep"); if (!nut || qua) return;
            var $s = dangSua();
            if (!coDuAn()) { e.preventDefault(); e.stopImmediatePropagation(); loi("Chọn dự án trước khi gửi."); oDuAn().focus(); return; }
            var $nd = $f.find("#LyDoFix,#LyDo").filter("textarea,[type=text]").first();
            if ($nd.length && !$.trim($nd.val())) { e.preventDefault(); e.stopImmediatePropagation(); loi("Nhập nội dung trước khi gửi."); $nd[0].scrollIntoView({ block: "center" }); $nd.trigger("focus"); return; }
            var $o = $f.find(".k-grid td.k-edit-cell").first(), lg = $o.closest(".k-grid").data("kendoGrid");
            if (!$s.length && lg) {   // lưới sửa theo ô: ô đang gõ chưa vào bảng → chốt ô rồi bấm lại
                e.preventDefault(); e.stopImmediatePropagation();
                if (document.activeElement) document.activeElement.blur();
                setTimeout(function () {
                    if (lg.editable && !lg.editable.end()) { loi("Khoản chi đang nhập còn thiếu ô bắt buộc. Điền đủ rồi bấm Gửi."); return; }
                    if (lg.editable) lg.closeCell();
                    nut.click();
                }, 60);
                return;
            }
            if (!$s.length) {
                var sai = can0 && tong() <= 0 ? "Phiếu chưa có số tiền. Bấm «Thêm» ở bảng khoản chi, nhập ít nhất một khoản." : khoanSai() || oThieu();
                if (sai) { e.preventDefault(); e.stopImmediatePropagation(); loi(sai); }
                return;
            }
            e.preventDefault(); e.stopImmediatePropagation();
            if (dangDoi) return;
            dangDoi = true;
            if (document.activeElement && $.contains($f[0], document.activeElement)) document.activeElement.blur();   // ô đang gõ dở: ghi giá trị vào dòng trước
            $s[0].click();
            var lan = 0, t = setInterval(function () {
                var con = dangSua().length;
                if (!con && (tong() > 0 || !can0)) { clearInterval(t); dangDoi = false; qua = true; nut.click(); qua = false; }
                else if (++lan > 30) { clearInterval(t); dangDoi = false; loi(con ? "Khoản chi đang nhập còn thiếu ô bắt buộc. Điền đủ rồi bấm Gửi." : "Phiếu chưa có số tiền."); }
            }, 200);
        }, true);

        function don() {   // hàng không còn ô nào → bỏ luôn khoảng trống; ô còn lại một mình → rộng hết hàng
            $b.find(".row").each(function () {
                var $c = $(this).children("[class*='col-']"); if (!$c.length) return;
                var con = $c.filter(function () { return !$(this).hasClass("dnl-an"); });
                $(this).toggleClass("dnl-an", !con.length); con.toggleClass("dnl-rong", con.length === 1 && $c.length > 1);
            });
        }
        don();
        if (moi && /^\/QuanLyTamUng\/Lap/i.test(location.pathname) && w.SBTcDuyet && SBTcDuyet.canhBaoTU) SBTcDuyet.canhBaoTU(null, $b.children().first());   // xin tạm ứng mới khi còn khoản cũ: chỉ nhắc, vẫn gửi được
        $g.addClass("is-xong");
    });
})(window, window.jQuery);
