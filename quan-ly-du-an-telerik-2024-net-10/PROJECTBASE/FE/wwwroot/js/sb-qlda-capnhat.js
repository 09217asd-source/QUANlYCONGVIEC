/* 01/12/2026 — Quản lý dự án › Popup THÊM / CẬP NHẬT dự án (Views/DuAn/QuanLyDuAn/PopupDetail.cshtml): bố trí khoa học
   (tham khảo ClickUp task view, Jira issue "Details", Base Wework / MISA AMIS / 1Office hồ sơ dự án):
   1) THANH THUỘC TÍNH CHÍNH ngay dưới thanh tab: Trạng thái · Chủ trì · Bên A · Giai đoạn · Bắt đầu · Hạn (còn / quá N ngày) · Giá trị HĐ.
      Đọc trực tiếp từ ô nhập, tự cập nhật khi sửa; bấm một thuộc tính → chuyển đúng tab, cuộn tới và đặt con trỏ vào ô đó.
   2) MỤC LỤC từng tab (tab có từ 3 khối): bấm để nhảy tới khối; khối thiếu trường bắt buộc có chấm đỏ.
   3) Bố cục 2 cột trên màn rộng (CSS sb-qlda-capnhat.css): khối chính bên trái, khối chi tiết bên phải; khối "rộng" chiếm cả hàng.
   Không đổi tên/Id ô nhập, không đổi luồng lưu — chỉ bố trí & điều hướng. */
(function ($, w) {
    "use strict";
    if (!$) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var TT = [
        ["tt", "Trạng thái", "fa-flag", ["TrangThaiDuAnId"], "dd"],
        ["ct", "Chủ trì", "fa-user-tie", ["NguoiChuTriId"], "dd"],
        ["kh", "Bên A (CĐT)", "fa-building", ["ChuDauTuId"], "dd"],
        ["gd", "Giai đoạn", "fa-stream", ["GiaiDoanId"], "dd"],
        ["bd", "Bắt đầu", "fa-play", ["ThoiGianBatDau", "NgayBatDau", "DieuKienTrienKhai_BatDau"], "date"],
        ["kt", "Hạn", "fa-flag-checkered", ["DieuKienTrienKhai_KetThuc", "ThoiGianKetThuc", "NgayBanGiao"], "date"],
        ["gt", "Giá trị HĐ", "fa-coins", ["GiaTriHD"], "num"]
    ];
    function oNhap($f, ten) { return $f.find("[name='" + ten + "']").filter("input,select,textarea").first(); }
    function wg($i) { return $i.data("kendoDropDownList") || $i.data("kendoComboBox") || $i.data("kendoDatePicker") || $i.data("kendoNumericTextBox") || null; }
    function docGiaTri($f, t) {
        for (var i = 0; i < t[3].length; i++) {
            var $i = oNhap($f, t[3][i]); if (!$i.length) continue; var k = wg($i);
            if (t[4] === "dd") { var v = k ? k.value() : $i.val(); if (v && !/^0{8}-0{4}/.test(v)) return { o: t[3][i], v: (k && k.text ? k.text() : $i.find(":selected").text()) || v }; }
            else if (t[4] === "date") { var d = k ? k.value() : ($i.val() ? kendo.parseDate($i.val(), ["dd/MM/yyyy", "yyyy-MM-dd"]) : null); if (d) return { o: t[3][i], v: kendo.toString(d, "dd/MM/yyyy"), d: d }; }
            else { var n = k ? k.value() : Number(String($i.val() || "").replace(/[^\d.-]/g, "")); if (n) return { o: t[3][i], v: kendo.toString(n, "n0") + " đ" }; }
        }
        return { o: t[3].filter(function (n) { return oNhap($f, n).length; })[0] || t[3][0], v: "" };
    }
    function veThanh($f) {
        var $b = $f.find(".qa-tt"); if (!$b.length) return;
        $b.html(TT.map(function (t) {
            var g = docGiaTri($f, t), phu = "", cls = "";
            if (t[0] === "kt" && g.d) {
                var h = new Date(); h.setHours(0, 0, 0, 0); var n = Math.round((new Date(g.d).setHours(0, 0, 0, 0) - h) / 864e5);
                phu = n < 0 ? "Quá " + -n + " ngày" : n === 0 ? "Hôm nay" : "Còn " + n + " ngày"; cls = n < 0 ? " is-xau" : n <= 30 ? " is-canh" : "";
            }
            return "<button type='button' class='qa-tt__o" + cls + (g.v ? "" : " is-trong") + "' data-qa-den='" + E(g.o) + "' title='" + E(t[1] + (g.v ? ": " + g.v : ": chưa có — bấm để nhập")) + "'>" +
                "<small><i class='fas " + t[2] + "' aria-hidden='true'></i>" + t[1] + "</small><b>" + E(g.v || "Chưa có") + "</b>" + (phu ? "<em>" + phu + "</em>" : "") + "</button>";
        }).join(""));
    }
    function den($f, ten) {
        var $i = oNhap($f, ten); if (!$i.length) return;
        var $p = $i.closest(".tab-pane"), id = $p.attr("id");
        var $t = $f.find("[data-target='#" + id + "'], [href='#" + id + "']").first();
        if ($t.length && !$p.hasClass("active")) $t.tab ? $t.tab("show") : $t.trigger("click");
        setTimeout(function () {
            var $o = $i.closest("[data-ui~='qa-field'], .form-group"); ($o[0] || $i[0]).scrollIntoView({ block: "center", behavior: "smooth" });
            $o.addClass("qa-nhay"); setTimeout(function () { $o.removeClass("qa-nhay"); }, 1600);
            var k = wg($i); if (k && k.focus) k.focus(); else $i.trigger("focus");
        }, 220);
    }
    function veMucLuc($f) {
        $f.find(".tab-pane").each(function () {
            var $p = $(this), $s = $p.find("section[data-ui~='qa-section']").filter(function () { return $(this).closest(".tab-pane")[0] === $p[0] && this.id !== "grpTomTat" && $(this).css("display") !== "none"; });
            if ($s.length < 3 || $p.children(".qa-ml").length) return;
            var h = "<nav class='qa-ml' aria-label='Mục trong tab'>" + $s.map(function () {
                var $h = $(this).find("[data-ui~='qa-section__head']").first(), ten = $.trim($h.find("h5, h6").first().clone().children("small").remove().end().text()) || $.trim($h.text()).slice(0, 40), ic = $h.find("i").first().attr("class") || "fas fa-square";
                return "<button type='button' data-qa-muc='" + E(this.id) + "'><i class='" + E(ic.replace(/text-\w+|mr-\d/g, "")) + "' aria-hidden='true'></i>" + E(ten) + "</button>";
            }).get().join("") + "</nav>";
            $p.prepend(h);
        });
    }
    function danhDauThieu($f) {
        return;   // 01/12/2026: không đánh dấu thiếu ở mục lục — đầu mỗi khối đã có "n chưa nhập", tab đã có tổng
        $f.find(".qa-ml [data-qa-muc]").each(function () {
            var $s = $("#" + this.getAttribute("data-qa-muc")), thieu = 0;
            $s.find("label").filter(function () { return $(this).find(".text-danger").text().indexOf("*") >= 0; }).each(function () {
                var f = this.getAttribute("for"), $i = f ? oNhap($f, f) : $(); if (!$i.length) $i = $("#" + f);
                var v = $i.length ? (wg($i) ? wg($i).value() : $i.val()) : "x"; if (v == null || v === "" || /^0{8}-0{4}/.test(String(v))) thieu++;
            });
            $(this).find(".qa-ml__thieu").prop("hidden", !thieu).attr("title", thieu ? "Thiếu " + thieu + " trường bắt buộc" : "");
        });
    }
    function khoi() {
        var $f = $("#frmQuanLyDuAn"); if (!$f.length || $f.data("qaCapNhat")) return; $f.data("qaCapNhat", 1);
        var $nav = $f.find("#tabQuanLyDuAn").first();
        var $wrap = $nav.closest("[data-ui~='qa-tabs-wrap']"); if (!$wrap.length) $wrap = $nav;
        if ($nav.length) $("<div class='qa-tt' role='group' aria-label='Thuộc tính chính của dự án'></div>").insertAfter($wrap);
        // mục lục dính ngay dưới thanh tab (thanh tab cũng dính ở đầu khung cuộn)
        var doCao = function () { $f[0].style.setProperty("--qa-tab-h", ($wrap.outerHeight() || 0) + "px"); }; doCao(); $(w).off("resize.qaCn").on("resize.qaCn", doCao);   /* 12/12: gỡ bản của lần mở trước */
        $f.addClass("qa-bocuc");
        // 01/12/2026: tab "Công việc & Báo cáo" — Tổng quan (tiến độ + chỉ số) lên đầu, rồi biểu đồ, rồi danh sách đầu việc;
        // các phần lặp lại (đầu trang dự án, dải chỉ số thứ hai, "Thông tin dự án", danh sách công việc thứ hai) ẩn bằng CSS
        var $td = $f.find("#grpTheoDoi"), $bc = $f.find("#grpBaoCao");
        var $cv = $f.find("#grpCongViec");
        if ($td.length && $bc.length) { if ($cv.length) { $td.insertBefore($cv); $bc.insertAfter($td); } else $td.insertBefore($bc); $td.find("[data-ui~='qa-section__head'] h5").first().html("Tổng quan công việc <small>Tiến độ, số việc, giờ công và tiến độ theo giai đoạn</small>"); }
        veMucLuc($f); veThanh($f);
        var hen; $f.on("change.qaCn input.qaCn", "input, select, textarea", function () { clearTimeout(hen); hen = setTimeout(function () { veThanh($f); danhDauThieu($f); }, 150); })
            .on("click.qaCn", "[data-qa-den]", function () { den($f, this.getAttribute("data-qa-den")); })
            .on("click.qaCn", "[data-qa-muc]", function () { var s = document.getElementById(this.getAttribute("data-qa-muc")); if (s) s.scrollIntoView({ block: "start", behavior: "smooth" }); });
        // dữ liệu dropdown (Kendo) về sau mới có chữ → vẽ lại vài lần đầu
        [400, 1200, 2500].forEach(function (t) { setTimeout(function () { veThanh($f); danhDauThieu($f); }, t); });
    }
    $(function () { khoi(); setTimeout(khoi, 300); });
    w.sbQldaCapNhat = khoi;
})(window.jQuery, window);
