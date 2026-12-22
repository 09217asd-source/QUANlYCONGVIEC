/* sb-phieuchi.js (03/12/2026) — Phiếu chi theo mẫu Figma 4–7 (QuanLyChi › PopupDetailNew)
   - Khối «Thanh toán»: hình thức (Tiền mặt / Chuyển khoản → hiện tài khoản chuyển), người nhận, người duyệt, có / không hóa đơn VAT, số tiền bằng chữ (tự đọc).
   - «In phiếu»: phiếu chi mẫu 02-TT (TT 133/2016 & 200/2014) từ dữ liệu đang nhập — in thẳng, không cần lưu file.
   Dùng các trường có sẵn của PostQuanLyChiRequest (PhuongThucThanhToan, TaiKhoanChuyenId, NguoiNhanTienId, NguoiDuyetId, IsHoaDonVAT, SoTienBangChu). */
(function (w, $) {
    "use strict";
    if (w.SBPhieuChi) return;
    var SO = ["không", "một", "hai", "ba", "bốn", "năm", "sáu", "bảy", "tám", "chín"];
    function ba(n, day) {   // đọc nhóm 3 chữ số; day = có nhóm đứng trước (đọc đủ «không trăm», «lẻ»)
        var tr = Math.floor(n / 100), ch = Math.floor(n % 100 / 10), dv = n % 10, s = [];
        if (tr > 0 || day) s.push(SO[tr] + " trăm");
        if (ch > 1) { s.push(SO[ch] + " mươi"); if (dv === 1) s.push("mốt"); else if (dv === 5) s.push("lăm"); else if (dv > 0) s.push(SO[dv]); }
        else if (ch === 1) { s.push("mười"); if (dv === 5) s.push("lăm"); else if (dv > 0) s.push(SO[dv]); }
        else if (dv > 0) { if (tr > 0 || day) s.push("lẻ"); s.push(SO[dv]); }
        return s.join(" ");
    }
    function docTien(v) {
        var n = Math.round(Math.abs(Number(v) || 0));
        if (!n) return "Không đồng";
        var DV = ["", " nghìn", " triệu", " tỷ", " nghìn tỷ", " triệu tỷ"], nhom = [];
        while (n > 0) { nhom.push(n % 1000); n = Math.floor(n / 1000); }
        var out = [];
        for (var i = nhom.length - 1; i >= 0; i--) {
            if (nhom[i] === 0) continue;
            out.push(ba(nhom[i], i < nhom.length - 1) + DV[i]);
        }
        var s = out.join(" ").replace(/\s+/g, " ").trim();
        return (Number(v) < 0 ? "Âm " : "") + s.charAt(0).toUpperCase() + s.slice(1) + " đồng";
    }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function txt(sel) { var k = $(sel).data("kendoDropDownList") || $(sel).data("kendoComboBox"); return k ? (k.value() ? k.text() : "") : ""; }

    function capNhatTien(tong) {
        var $b = $("#SoTienBangChu"); if (!$b.length) return;
        if ($b.data("sua-tay") === 1) return;   // người dùng tự sửa → không đè
        $b.val(docTien(tong));
    }
    function hinhThuc() {
        var k = $("#PhuongThucThanhToan").data("kendoDropDownList"), ck = k && String(k.value()) === "1";
        $(".pc-tkchuyen").prop("hidden", !ck);
    }
    function ganForm() {
        var $f = $("#frmQuanLyChiNew"); if (!$f.length || $f.data("sb-pc")) return; $f.data("sb-pc", 1);
        var k = $("#PhuongThucThanhToan").data("kendoDropDownList"); if (k) k.bind("change", hinhThuc);
        hinhThuc();
        $("#SoTienBangChu").on("input", function () { $(this).data("sua-tay", this.value ? 1 : 0); });
        if (!$.trim($("#SoTienBangChu").val())) capNhatTien($("#TongTien").val());
        $f.on("click", "#btnInPhieuChi", inPhieu);
    }

    function inPhieu() {
        var tong = Number($("#TongTien").val()) || 0, ngay = $("#NgayChungTu").data("kendoDatePicker"), d = ngay && ngay.value() || new Date();
        var loai = { "1": "Thực chi", "2": "Tạm ứng", "3": "Thanh toán tạm ứng" }[String($("#LoaiPhieuChiId").val() || "1")] || "";
        var ht = txt("#PhuongThucThanhToan"), tk = ht && String(($("#PhuongThucThanhToan").data("kendoDropDownList") || {}).value && $("#PhuongThucThanhToan").data("kendoDropDownList").value()) === "1" ? txt("#TaiKhoanChuyenId") : "";
        var soCT = ($("#TepDinhKemIDs").val() || "").split(/[,;]/).filter(Boolean).length;
        var duAn = txt("#DuAnId");
        var html = "<!doctype html><html><head><meta charset='utf-8'><title>Phiếu chi " + E($("#SoPhieu").val() || "") + "</title><style>" +
            "body{font-family:'Times New Roman',serif;font-size:14px;margin:28px 36px;color:#000}table{width:100%;border-collapse:collapse}.c{text-align:center}.r{text-align:right}" +
            ".dong{display:flex;gap:6px;margin:7px 0}.dong b{font-weight:normal}.dong span{flex:1;border-bottom:1px dotted #666}.ky td{width:20%;text-align:center;vertical-align:top;padding-top:14px}" +
            "h1{font-size:22px;margin:16px 0 2px}.nho{font-size:12px;font-style:italic}@media print{body{margin:10mm 12mm}}</style></head><body>" +
            "<table><tr><td style='width:60%'><b>Đơn vị:</b> ..................................<br><b>Địa chỉ:</b> ..................................</td>" +
            "<td class='c'><b>Mẫu số 02 - TT</b><br><span class='nho'>(Ban hành theo Thông tư số 133/2016/TT-BTC<br>ngày 26/08/2016 của Bộ Tài chính)</span></td></tr></table>" +
            "<table><tr><td style='width:25%'></td><td class='c'><h1>PHIẾU CHI</h1><i>Ngày " + kendo.toString(d, "dd") + " tháng " + kendo.toString(d, "MM") + " năm " + kendo.toString(d, "yyyy") + "</i></td>" +
            "<td style='width:25%'>Quyển số: ........<br>Số: <b>" + E($("#SoPhieu").val() || "") + "</b><br>Nợ: ........<br>Có: ........</td></tr></table>" +
            "<div class='dong'><b>Họ và tên người nhận tiền:</b><span>" + E(txt("#NguoiNhanTienId")) + "</span></div>" +
            "<div class='dong'><b>Địa chỉ:</b><span>" + E(duAn ? "Dự án: " + duAn : "") + "</span></div>" +
            "<div class='dong'><b>Lý do chi:</b><span>" + E(($("#NoiDungChi").val() || "") + (loai ? " (" + loai + ")" : "")) + "</span></div>" +
            "<div class='dong'><b>Số tiền:</b><span><b style='font-weight:bold'>" + kendo.toString(tong, "n0") + " đ</b>" + (ht ? " — " + E(ht) + (tk ? ": " + E(tk) : "") : "") + "</span></div>" +
            "<div class='dong'><b>Viết bằng chữ:</b><span><i>" + E($("#SoTienBangChu").val() || docTien(tong)) + "</i></span></div>" +
            "<div class='dong'><b>Kèm theo:</b><span>" + (soCT ? soCT + " chứng từ gốc" : "") + ($("input[name=IsHoaDonVAT]:checked").val() === "true" ? (soCT ? " · " : "") + "có hóa đơn GTGT" : "") + "</span></div>" +
            "<table class='ky'><tr><td><b>Giám đốc</b><br><i class='nho'>(Ký, họ tên, đóng dấu)</i></td><td><b>Kế toán trưởng</b><br><i class='nho'>(Ký, họ tên)</i></td>" +
            "<td><b>Thủ quỹ</b><br><i class='nho'>(Ký, họ tên)</i></td><td><b>Người lập phiếu</b><br><i class='nho'>(Ký, họ tên)</i></td><td><b>Người nhận tiền</b><br><i class='nho'>(Ký, họ tên)</i></td></tr>" +
            "<tr><td style='height:90px;vertical-align:bottom'>" + E(txt("#NguoiDuyetId")) + "</td><td></td><td></td><td></td><td style='vertical-align:bottom'>" + E(txt("#NguoiNhanTienId")) + "</td></tr></table>" +
            "<p style='margin-top:18px'>Đã nhận đủ số tiền (viết bằng chữ): ...................................................................................</p>" +
            "<script>window.onload=function(){setTimeout(function(){window.print();},200);};<\/script></body></html>";
        var cs = w.open("", "_blank", "width=900,height=1000");
        if (!cs) { if (w.showErrorNotify) showErrorNotify("Trình duyệt chặn cửa sổ in — cho phép popup rồi thử lại."); return; }
        cs.document.open(); cs.document.write(html); cs.document.close();
    }

    w.SBPhieuChi = { docTien: docTien, capNhatTien: capNhatTien, ganForm: ganForm, inPhieu: inPhieu };
})(window, jQuery);
