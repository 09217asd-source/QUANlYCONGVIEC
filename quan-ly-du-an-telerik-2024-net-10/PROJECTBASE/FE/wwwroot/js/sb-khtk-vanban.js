/* =====================================================================================================
   sb-khtk-vanban.js — «Xem trước & Xuất văn bản – Kế hoạch triển khai» (12/12/2026, hình 4 tệp mô tả «Cập nhật dư an.docx»)
   SBKhtk.mo(duAnId, tenDuAn): cột trái thiết lập (mẫu, số VB, ngày ban hành, địa danh, gói thầu, số HĐ, ngày ký, người ký, chức vụ,
   nơi nhận, thành phần văn bản) + «Kiểm tra dữ liệu»; cột phải bản xem trước dựng từ CHÍNH tài liệu Word (BE Aspose → HTML) nên
   xem trước = tệp xuất. Nút: Đóng · In · Xuất PDF · Xuất Word. Thiết lập nhớ theo dự án (localStorage).
   Văn bản KHÔNG có giá trị hợp đồng / ngân sách / chi phí / tỷ lệ khoán. API: /ChiPhiDuAn/LaiLoApi/khcp-kh-word (quyền Xem chi phí dự án).
   Mở từ: popup dự án tab «Kế hoạch thực hiện» › Tiện ích, và màn Chi phí dự án (nút «Kế hoạch triển khai»).
   ===================================================================================================== */
(function ($, w) {
    "use strict";
    if (w.SBKhtk) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var TP = [["CanCu", "Căn cứ hợp đồng", true], ["ThoiGian", "Thời gian thực hiện", true], ["BangKL", "Bảng khối lượng & kế hoạch thi công", true], ["MocNT", "Mốc nghiệm thu / giao nộp", true],
              ["MucDich", "Mục đích, yêu cầu", true], ["KienNghi", "Kiến nghị", true], ["Gantt", "Phụ lục tiến độ chi tiết", false], ["NhanSu", "Phụ lục bố trí nhân sự / thiết bị", false]];
    function goi(tl, duAnId) {
        return $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/khcp-kh-word", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false,
            data: JSON.stringify({ DuAnId: duAnId, DanhSach: JSON.stringify(tl) }) })
            .then(function (r) { if (r && r.Success) return r.Result; return $.Deferred().reject((r && r.Message) || "Chưa dựng được văn bản.").promise(); },
                function () { return $.Deferred().reject("Lỗi kết nối máy chủ.").promise(); });
    }
    function bao(t, loi) { if (loi) { if (w.showErrorNotify) showErrorNotify(t); else alert(t); } else if (w.showSuccessNotify) showSuccessNotify(t); }
    function taiB64(ten, b64, mime) {
        var bin = atob(b64), a = new Uint8Array(bin.length); for (var i = 0; i < bin.length; i++) a[i] = bin.charCodeAt(i);
        var url = URL.createObjectURL(new Blob([a], { type: mime })), l = document.createElement("a");
        l.href = url; l.download = ten; document.body.appendChild(l); l.click(); setTimeout(function () { URL.revokeObjectURL(url); l.remove(); }, 1500);
    }
    function homNay() { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }

    function mo(duAnId, ten) {
        if (!duAnId) return;
        $(".kv-nen").remove();
        var khoaNho = "sbKhtk:" + duAnId, nho = {};
        try { nho = JSON.parse(localStorage.getItem(khoaNho) || "{}") || {}; } catch (e) { nho = {}; }
        var $n = $("<div class='kv-nen' role='dialog' aria-modal='true' aria-label='Xem trước và xuất văn bản kế hoạch triển khai'>").appendTo("body");
        var o = function (k, nhan, kieu, bb, goiY) {
            return "<label class='kv-o'><span>" + E(nhan) + (bb ? " <b class='text-danger'>*</b>" : "") + "</span>" +
                (kieu === "area" ? "<textarea data-k='" + k + "' rows='3'>" + E(nho[k] || "") + "</textarea>" : "<input " + (kieu === "date" ? "type='date'" : "") + " data-k='" + k + "' value='" + E(nho[k] || "") + "' placeholder='" + E(goiY || "") + "'>") + "</label>";
        };
        $n.html("<div class='kv'><div class='kv-dau'><div><h4><i class='far fa-file-word'></i> Xem trước &amp; Xuất văn bản – Kế hoạch triển khai</h4><small>" + E(ten || "") + "</small></div>" +
            "<button type='button' class='kv-ic kv-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='far fa-times'></i></button></div>" +
            "<div class='kv-than'><aside class='kv-trai'><section><h6>Thiết lập văn bản</h6>" +
            "<label class='kv-o'><span>Mẫu văn bản <b class='text-danger'>*</b></span><select data-k='Mau'><option value='HNV'>Kế hoạch triển khai (mẫu công ty)</option></select></label>" +
            o("SoVB", "Số văn bản", "", true, "VD: 0312.26/KHTK-HNV") + "<div class='kv-2'>" + o("NgayBanHanh", "Ngày ban hành", "date", true) + o("DiaDanh", "Địa danh", "", true, "VD: Tp. Đồng Nai") + "</div>" +
            o("DonVi", "Đơn vị ban hành", "", false, "Mặc định: đơn vị của dự án") + o("TenGoiThau", "Tên gói thầu", "", false, "Mặc định: gói thầu / tên dự án") +
            "<div class='kv-2'>" + o("SoHD", "Số hợp đồng", "", false) + o("NgayKyHD", "Ngày ký hợp đồng", "date", false) + "</div>" +
            "<div class='kv-2'>" + o("NguoiKy", "Người ký", "", true) + o("ChucVu", "Chức vụ", "", true, "Tổng Giám đốc") + "</div>" +
            o("NoiNhan", "Nơi nhận (mỗi dòng một nơi)", "area", false) + "</section>" +
            "<section><h6>Thành phần văn bản</h6><div class='kv-tp'>" + TP.map(function (t) { var c = nho[t[0]] == null ? t[2] : !!nho[t[0]]; return "<label><input type='checkbox' data-tp='" + t[0] + "'" + (c ? " checked" : "") + "> " + E(t[1]) + "</label>"; }).join("") + "</div></section>" +
            "<section><h6>Kiểm tra dữ liệu</h6><ul class='kv-kt'><li class='mute'>Đang kiểm…</li></ul>" +
            "<p class='kv-luuy'><i class='far fa-shield-check'></i> Văn bản không hiển thị giá trị hợp đồng, ngân sách, chi phí, tỷ lệ khoán.</p></section></aside>" +
            "<main class='kv-phai'><div class='kv-cc'><span>Xem trước</span><span class='kv-gian'></span><button type='button' class='kv-ic' data-z='-1' title='Thu nhỏ'><i class='far fa-search-minus'></i></button><b class='kv-z'>100%</b>" +
            "<button type='button' class='kv-ic' data-z='1' title='Phóng to'><i class='far fa-search-plus'></i></button><button type='button' class='btn btn-light kv-nut' data-k='lammoi'><i class='far fa-sync-alt'></i> Cập nhật xem trước</button></div>" +
            "<div class='kv-giay-ngoai'><div class='kv-giay'><div class='kv-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang dựng văn bản…</div></div></div></main></div>" +
            "<div class='kv-chan'><button type='button' class='btn btn-light kv-nut kv-dong'><i class='far fa-times'></i> Đóng</button><span class='kv-gian'></span>" +
            "<button type='button' class='btn btn-light kv-nut' data-k='in'><i class='far fa-print'></i> In văn bản</button>" +
            "<button type='button' class='btn btn-light kv-nut' data-k='pdf'><i class='far fa-file-pdf'></i> Xuất PDF</button>" +
            "<button type='button' class='btn btn-primary kv-nut' data-k='docx'><i class='far fa-file-word'></i> Xuất Word</button></div></div>");
        if (!nho.NgayBanHanh) $n.find("[data-k='NgayBanHanh']").val(homNay());
        var z = 1, duLieu = null, hen = null, mat = 0;
        function tl(dang) {
            var x = { Dang: dang || "html" };
            $n.find("[data-k]").each(function () { if (this.tagName !== "BUTTON") x[this.getAttribute("data-k")] = this.value; });
            $n.find("[data-tp]").each(function () { x[this.getAttribute("data-tp")] = this.checked; });
            return x;
        }
        function nhoLai() { var x = tl(); delete x.Dang; try { localStorage.setItem(khoaNho, JSON.stringify(x)); } catch (e) { } }
        function kiem(d) {
            var da = (d && d.DuAn) || {}, kh = (d && d.KeHoach) || [], dot = (d && d.Dot) || [], t = tl();
            var ds = [
                [!!(t.SoHD || da.SoHopDong), "Số hợp đồng", t.SoHD || da.SoHopDong || "chưa có"],
                [!!(t.NgayKyHD || da.NgayKy), "Ngày ký hợp đồng", t.NgayKyHD || da.NgayKy ? "" : "chưa có — văn bản để «…/…/……»"],
                [!!(da.BatDau && da.KetThuc) || kh.some(function (x) { return x.TuNgay; }), "Thời gian thực hiện", ""],
                [kh.length > 0, "Kế hoạch thực hiện", kh.length ? kh.length + " dòng" : "chưa lập ở tab «Kế hoạch thực hiện»"],
                [dot.length > 0, "Mốc nghiệm thu / giao nộp", dot.length ? dot.length + " đợt" : "chưa lập ở tab «Giá trị hợp đồng»"],
                [!!(t.NguoiKy || da.NguoiDaiDien), "Người ký", t.NguoiKy || da.NguoiDaiDien || "chưa nhập"]
            ];
            if (!t.NguoiKy && da.NguoiDaiDien) $n.find("[data-k='NguoiKy']").attr("placeholder", da.NguoiDaiDien);
            if (!t.ChucVu && da.ChucVuDaiDien) $n.find("[data-k='ChucVu']").attr("placeholder", da.ChucVuDaiDien);
            if (!t.DiaDanh && (da.DiaDanh || da.TinhThanh)) $n.find("[data-k='DiaDanh']").attr("placeholder", da.DiaDanh || da.TinhThanh);
            if (!t.SoHD && da.SoHopDong) $n.find("[data-k='SoHD']").attr("placeholder", da.SoHopDong);
            if (!t.TenGoiThau && da.TenGoiThau) $n.find("[data-k='TenGoiThau']").attr("placeholder", da.TenGoiThau);
            if (!t.DonVi && (da.DonVi || da.NhaThau)) $n.find("[data-k='DonVi']").attr("placeholder", da.DonVi || da.NhaThau);
            $n.find(".kv-kt").html(ds.map(function (x) { return "<li class='" + (x[0] ? "ok" : "warn") + "'><i class='fas fa-" + (x[0] ? "check-circle" : "exclamation-triangle") + "'></i><span>" + E(x[1]) + (x[2] ? " <small>· " + E(x[2]) + "</small>" : "") + "</span></li>"; }).join(""));
        }
        function xem() {
            var lan = ++mat; nhoLai();
            $n.find(".kv-giay").addClass("kv-mo");
            goi(tl("html"), duAnId).done(function (r) {
                if (lan !== mat) return;
                $n.find(".kv-giay").removeClass("kv-mo").html(r.Html || "<p class='kv-cho'>Không có nội dung.</p>");
                try { duLieu = typeof r.DuLieu === "string" ? JSON.parse(r.DuLieu) : r.DuLieu; } catch (e) { duLieu = null; }
                kiem(duLieu);
            }).fail(function (m) { if (lan === mat) $n.find(".kv-giay").removeClass("kv-mo").html("<p class='kv-cho kv-loi'><i class='fas fa-exclamation-circle'></i> " + E(m) + "</p>"); });
        }
        function xuat(dang, $b) {
            var t = tl(dang), thieu = [];
            if (!t.SoVB) thieu.push("Số văn bản"); if (!t.NgayBanHanh) thieu.push("Ngày ban hành");
            if (!t.DiaDanh && !$n.find("[data-k='DiaDanh']").attr("placeholder")) thieu.push("Địa danh");
            if (!t.NguoiKy && !(duLieu && duLieu.DuAn && duLieu.DuAn.NguoiDaiDien)) thieu.push("Người ký");
            if (thieu.length) { bao("Còn thiếu: " + thieu.join(", ") + ".", true); return; }
            nhoLai(); $b.prop("disabled", true);
            goi(t, duAnId).done(function (r) { taiB64(r.TenTep, r.Data, dang === "pdf" ? "application/pdf" : "application/vnd.openxmlformats-officedocument.wordprocessingml.document"); })
                .fail(function (m) { bao(m, true); }).always(function () { $b.prop("disabled", false); });
        }
        function dong() { nhoLai(); $n.remove(); $(document).off("keydown.kv"); }
        $n.on("click", ".kv-dong", dong).on("click", function (e) { if (e.target === $n[0]) dong(); })
          .on("input change", "[data-k], [data-tp]", function () { clearTimeout(hen); hen = setTimeout(xem, 900); })
          .on("click", "[data-k='lammoi']", xem)
          .on("click", "[data-z]", function () { z = Math.max(0.5, Math.min(1.6, z + 0.1 * +this.getAttribute("data-z"))); $n.find(".kv-giay").css("zoom", z); $n.find(".kv-z").text(Math.round(z * 100) + "%"); })
          .on("click", "[data-k='docx']", function () { xuat("docx", $(this)); })
          .on("click", "[data-k='pdf']", function () { xuat("pdf", $(this)); })
          .on("click", "[data-k='in']", function () {
              var f = w.open("", "_blank"); if (!f) return bao("Trình duyệt chặn cửa sổ in — cho phép cửa sổ bật lên rồi thử lại.", true);
              f.document.write("<!DOCTYPE html><html><head><meta charset='utf-8'><title>Kế hoạch triển khai</title><style>@page{size:A4;margin:0}body{margin:0}</style></head><body>" + $n.find(".kv-giay").html() + "</body></html>");
              f.document.close(); setTimeout(function () { f.focus(); f.print(); }, 400);
          });
        $(document).off("keydown.kv").on("keydown.kv", function (e) { if (e.key === "Escape" && !$(".q3-nen").length) { e.stopPropagation(); dong(); } });
        xem();
    }
    w.SBKhtk = { mo: mo };
})(jQuery, window);
