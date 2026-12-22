/* =============================================================================
   SBThuVienCv — Thư viện công việc chuẩn (11/12/2026)
   - boChon(): bộ chọn mẫu ở popup Giao việc (THÊM MỚI) — điền tên · giờ dự kiến = giờ chuẩn · DoD vào Mô tả;
     người thực hiện là thời vụ / làm theo ngày → thu gọn thành nút «＋ Áp dụng định mức công việc chuẩn»;
     khối ưu tiên theo việc đã giao + phòng ban người thực hiện. Lưu xong → ganmoi (bảng DUAN_CONGVIEC_MAUMA).
   - chipSua(): popup SỬA — chỉ hiện mã mẫu đã gắn (không cho đổi, giữ lịch sử).
   - quanTri(): tab quản trị trong «Quy chế lương – thưởng & KPI» (thêm/sửa/ngừng/phục hồi, gán nhãn dữ liệu cũ).
     Bản 2 (11/12): 3 phần «Thư viện · Đề xuất điều chỉnh · Rà soát & phụ trách» — hệ thống tự phân tích việc thực tế mỗi tháng,
     đề xuất (giờ chuẩn / hệ số / ngừng / mẫu mới / từ khoá / cờ OT), nhắc người phụ trách khối; KHÔNG tự đổi mẫu.
     Người phụ trách khối sửa được mẫu khối mình; cờ «thường làm ngoài giờ» chỉ nhắc khai OT; đơn giá ước tính tiền OT.
     12/12 Đợt 2: phần thứ 4 «Gán mã việc cũ» — hệ thống tự gán mã khớp nhất (ngữ cảnh phòng ban người làm), ở đây quản trị /
     người phụ trách khối chọn mã cho việc còn mơ hồ (một chạm hoặc hàng loạt «Giữ mã gợi ý»), «Việc khác» cho việc ngoài bộ chuẩn,
     hoàn tác / phục hồi theo lần chọn. Lệnh gmtk / gmds / gmchon / gmphuchoi / gmlo (sp_DUAN_CongViecMau_GanMa). Chỉ là nhãn.
   Nguồn: /QuanLyCongViec/ThuVienChuan → api qcv-vitri-duyet/thuvien → sp_DUAN_CongViecMau.
   BẤT HỒI TỐ: không đổi giờ / điểm của việc đã có; mẫu chỉ là gợi ý, người giao vẫn sửa tự do.
   ============================================================================= */
(function (w, $) {
    "use strict";
    if (!$ || w.SBThuVienCv) return;
    var URL = "/QuanLyCongViec/ThuVienChuan";
    function goi(lenh, duLieu, congViecId) {
        return $.ajax({ url: URL, type: "POST", data: { lenh: lenh, congViecId: congViecId || null, duLieu: JSON.stringify(duLieu || {}) } });
    }
    function bo(s) {
        if (w.sbBoDau) return w.sbBoDau(String(s || "")).toLowerCase();
        return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "d").toLowerCase();
    }
    function khop(chuoi, t) { var c = bo(chuoi); return String(t).split(/\s+/).filter(Boolean).every(function (x) { return c.indexOf(x) >= 0; }); }   // mọi từ đều có (không cần liền nhau)
    function h(s) { return $("<i>").text(s == null ? "" : String(s)).html(); }
    function so(x) { var n = Number(x); return isFinite(n) ? n.toLocaleString("vi-VN", { maximumFractionDigits: 2 }) : ""; }
    function sao(n) { n = Number(n) || 3; return "★".repeat(n); }
    function baoLoi(r, mac) { var m = (r && r.Message) || mac || "Có lỗi, thử lại."; if (w.toastr) toastr.error(m); else alert(m); }
    function baoOk(m) { if (w.toastr) toastr.success(m); }
    function khoiNgan(k) { return String(k || "").replace(/^\d+\.\s*/, ""); }
    function soKhoi(k) { var m = /^(\d+)\./.exec(k || ""); return m ? +m[1] : 99; }

    /* ---------------------------------------------------------------- bộ chọn (popup Giao việc) */
    function boChon(opt) {
        var $f = $(opt.form || "#frmQuanLyCongViec");
        var $ten = $f.find("[name='TenCongViec']").first(); if (!$ten.length) return;
        var $g = $ten.closest(".form-group"); if (!$g.length || $g.find(".tvc").length) return;
        var ds = [], ctx = {}, khoi = "", chon = null, truoc = null, moTay = null, timer = null;
        var $b = $('<div class="tvc" role="group" aria-label="Thư viện công việc chuẩn">' +
            '<button type="button" class="tvc-mo" hidden><i class="fas fa-plus" aria-hidden="true"></i> Áp dụng định mức công việc chuẩn</button>' +
            '<div class="tvc-than">' +
            '<div class="tvc-dau"><span class="tvc-tieude"><i class="fas fa-books" aria-hidden="true"></i> Thư viện công việc chuẩn</span>' +
            '<input type="search" class="form-control tvc-tim" placeholder="Tìm đầu việc chuẩn (mã, tên)…" autocomplete="off" aria-label="Tìm đầu việc chuẩn">' +
            '<button type="button" class="tvc-dong" title="Thu gọn" aria-label="Thu gọn thư viện"><i class="fas fa-chevron-up" aria-hidden="true"></i></button></div>' +
            '<div class="tvc-khoi" role="tablist"></div><div class="tvc-ds" role="listbox"></div></div>' +
            '<div class="tvc-chon" hidden></div><div class="tvc-goiy" hidden></div></div>');
        $g.prepend($b);
        var $than = $b.find(".tvc-than"), $mo = $b.find(".tvc-mo"), $dsx = $b.find(".tvc-ds"), $kh = $b.find(".tvc-khoi"), $chon = $b.find(".tvc-chon");

        function wg(name) { var $i = $f.find("#" + name); return $i.data("kendoNumericTextBox") || $i.data("kendoTextBox") || $i.data("kendoTextArea") || null; }
        function lay(name) { var x = wg(name); return x ? x.value() : $f.find("[name='" + name + "']").first().val(); }
        function dat(name, v) {
            var x = wg(name), $i = $f.find("[name='" + name + "']").first();
            if (x) { x.value(v); x.trigger && x.trigger("change"); } else $i.val(v);
            $i.trigger("change").trigger("input");
        }
        function thuGon(thu) {
            $than.prop("hidden", thu); $mo.prop("hidden", !thu || !!chon);
            $b.toggleClass("is-thu", !!thu);
        }
        function veKhoi() {
            var ten = {}; ds.forEach(function (m) { ten[soKhoi(m.Khoi)] = m.Khoi; });
            var uu = String(ctx.UuTienKhoi || "").split(",").filter(Boolean).map(Number);
            var thuTu = Object.keys(ten).map(Number).sort(function (a, b) {
                var ia = uu.indexOf(a), ib = uu.indexOf(b); ia = ia < 0 ? 99 : ia; ib = ib < 0 ? 99 : ib; return ia - ib || a - b;
            });
            if (khoi === "") khoi = uu.length ? String(uu[0]) : "*";
            var html = '<button type="button" class="tvc-chip' + (khoi === "*" ? " is-on" : "") + '" data-k="*">Tất cả</button>';
            thuTu.forEach(function (k) {
                html += '<button type="button" class="tvc-chip' + (String(k) === khoi ? " is-on" : "") + (uu.indexOf(k) >= 0 ? " is-uu" : "") + '" data-k="' + k + '" title="' + h(ten[k]) + '">' +
                    h(khoiNgan(ten[k]).replace(/\s*\(.*\)$/, "")) + '</button>';
            });
            $kh.html(html);
        }
        function veDs() {
            var t = bo($b.find(".tvc-tim").val()).trim(), kq = ds.filter(function (m) {
                if (t) return khop(m.Ma + " " + m.TenGoi + " " + m.Khoi, t);   // tìm thì bỏ lọc khối
                return khoi === "*" || khoi === "" || String(soKhoi(m.Khoi)) === khoi;
            });
            if (!kq.length) { $dsx.html('<div class="tvc-rong">Không có đầu việc phù hợp — cứ nhập tên tự do.</div>'); return; }
            $dsx.html(kq.map(function (m) {
                return '<button type="button" class="tvc-muc" role="option" data-ma="' + h(m.Ma) + '"><b class="tvc-ma">' + h(m.Ma) + '</b>' +
                    '<span class="tvc-ten">' + h(m.TenGoi) + (m.LaDeXuat ? ' <em class="tvc-dx">đề xuất</em>' : '') +
                    (m.ThuongOT ? ' <i class="fas fa-moon tvc-ot" title="Thường làm ngoài giờ" aria-label="Thường làm ngoài giờ"></i>' : '') + '</span>' +
                    '<span class="tvc-so">' + so(m.GioChuan) + 'h · ×' + so(m.HeSoKho) + ' <span class="tvc-sao" title="Độ khó gợi ý">' + sao(m.SaoGoiY) + '</span></span></button>';
            }).join(""));
        }
        function veChon() {
            if (!chon) { $chon.prop("hidden", true).empty(); thuGon(!!ctx.LaThoiVu && !moTay); return; }
            $chon.prop("hidden", false).html('<span class="tvc-chon-nhan"><i class="fas fa-check-circle" aria-hidden="true"></i> Theo mẫu <b>' + h(chon.Ma) + '</b> · ' + so(chon.GioChuan) + ' giờ chuẩn · độ khó gợi ý ×' + so(chon.HeSoKho) + ' ' + sao(chon.SaoGoiY) + '</span>' +
                (chon.DoD ? '<span class="tvc-dod"><b>Nghiệm thu (DoD):</b> ' + h(chon.DoD) + '</span>' : '') +
                (chon.ThuongOT ? '<span class="tvc-otnhac"><i class="fas fa-moon" aria-hidden="true"></i> Việc này thường phải làm ngoài giờ — khi làm thêm nhớ khai OT ở việc con để được tính tăng ca.</span>' : '') +
                '<span class="tvc-chon-nut"><button type="button" class="btn btn-sm tvc-doi">Đổi mẫu</button><button type="button" class="btn btn-sm tvc-bo" title="Bỏ mẫu, trả lại nội dung trước khi chọn">✕ Bỏ mẫu</button></span>');
            $than.prop("hidden", true); $mo.prop("hidden", true);
        }
        function apDung(m) {
            truoc = truoc || { ten: lay("TenCongViec"), gio: lay("GioCongDuKien"), ghiChu: lay("GhiChu") };
            dat("TenCongViec", m.TenGoi);
            var coKL = $.trim($f.find("[data-qkl=KhoiLuongKH]").val() || "") !== "";
            var $gy = $b.find(".tvc-goiy");
            if (coKL) $gy.prop("hidden", false).text("Giờ công dự kiến đang tính theo khối lượng giao — giữ nguyên; giờ chuẩn mẫu " + so(m.GioChuan) + " giờ chỉ để so sánh.");
            else { dat("GioCongDuKien", Number(m.GioChuan)); $gy.prop("hidden", true); }
            var gc = $.trim(lay("GhiChu") || "");
            if (m.DoD && (!gc || (truoc && gc === $.trim(truoc.ghiChuMau || "")))) { var v = "Tiêu chí nghiệm thu (DoD): " + m.DoD; dat("GhiChu", v); truoc.ghiChuMau = v; }
            chon = m; veChon();
        }
        function boMau() {
            if (truoc) { dat("TenCongViec", truoc.ten || ""); if (truoc.gio != null && truoc.gio !== "") dat("GioCongDuKien", truoc.gio); else dat("GioCongDuKien", null); dat("GhiChu", truoc.ghiChu || ""); }
            chon = null; truoc = null; $b.find(".tvc-goiy").prop("hidden", true); moTay = true; veChon(); thuGon(false);
        }
        function napCtx() {
            var nth = lay("NguoiThucHienId") || ($f.find("#NguoiThucHienId").data("kendoDropDownList") || { value: function () { return ""; } }).value();
            return goi("ds", { NguoiThucHienId: nth || null }).done(function (r) {
                if (!r || !r.IsSuccess) return;
                ds = (r.Data && r.Data[0]) || []; ctx = (r.Data && r.Data[1] && r.Data[1][0]) || {};
                khoi = ""; veKhoi(); veDs();
                if (!chon) thuGon(!!ctx.LaThoiVu && !moTay);
                $b.toggleClass("is-thoivu", !!ctx.LaThoiVu);
                if (ctx.CoQuanTri && !$b.find(".tvc-ql").length)   // link sâu tới màn quản trị (chỉ người có quyền)
                    $b.find(".tvc-dong").before('<a class="tvc-ql" href="/ThongTinNhanSu/QuyCheKPI?tab=thuvien" target="_blank" rel="noopener" title="Quản trị thư viện công việc chuẩn"><i class="fas fa-cog" aria-hidden="true"></i></a>');
            });
        }
        $b.on("click", ".tvc-chip", function () { khoi = String($(this).data("k")); $b.find(".tvc-tim").val(""); veKhoi(); veDs(); });
        $b.on("input", ".tvc-tim", function () { clearTimeout(timer); timer = setTimeout(veDs, 120); });
        $b.on("keydown", ".tvc-tim", function (e) { if (e.key === "Enter") { e.preventDefault(); $dsx.find(".tvc-muc").first().trigger("click"); } if (e.key === "Escape") { e.stopPropagation(); this.value = ""; veDs(); } });
        $b.on("click", ".tvc-muc", function () { var ma = $(this).data("ma"), m = ds.filter(function (x) { return x.Ma === ma; })[0]; if (m) apDung(m); });
        $b.on("click", ".tvc-mo", function () { moTay = true; thuGon(false); $b.find(".tvc-tim").trigger("focus"); });
        $b.on("click", ".tvc-dong", function () { moTay = false; thuGon(true); });
        $b.on("click", ".tvc-doi", function () { $chon.prop("hidden", true); thuGon(false); $b.find(".tvc-tim").trigger("focus"); });
        $b.on("click", ".tvc-bo", boMau);
        var nthW = $f.find("#NguoiThucHienId").data("kendoDropDownList");
        if (nthW) nthW.bind("change", function () { moTay = null; napCtx(); }); else $f.on("change", "#NguoiThucHienId", function () { moTay = null; napCtx(); });
        napCtx();

        // gọi khi Lưu thêm mới thành công (PopupDetail › /QuanLyCongViec/Post) — API thêm không trả Id → SP tìm việc vừa tạo
        w.qlcvTvcLuu = function () {
            if (!chon) return;
            var da = $f.find("#DuAnId").data("kendoDropDownList") || $f.find("#DuAnId").data("kendoComboBox");
            goi("ganmoi", { Ma: chon.Ma, TenCongViec: $.trim(lay("TenCongViec") || ""), DuAnId: da ? da.value() : $f.find("#DuAnId").val() })
                .done(function (r) { if (r && !r.IsSuccess && w.console) console.warn("Thư viện công việc chuẩn:", r.Message); });
        };
    }

    /* ---------------------------------------------------------------- chip mã mẫu (popup Sửa, chỉ đọc) */
    function chipSua(opt) {
        var $f = $(opt.form || "#frmQuanLyCongViec"), $g = $f.find("[name='TenCongViec']").first().closest(".form-group");
        if (!$g.length || !opt.congViecId) return;
        goi("maviec", {}, opt.congViecId).done(function (r) {
            var d = r && r.IsSuccess && r.Data && r.Data[0] && r.Data[0][0]; if (!d) return;
            var nguon = { TAO_MOI: "chọn khi giao việc", NGUOI: "quản trị gán", GAN_NHAN: "gán nhãn tự động (tham khảo)" }[d.Nguon] || "";
            $g.prepend('<div class="tvc-the" title="' + h(d.DoD ? "DoD: " + d.DoD : "") + '"><i class="fas fa-books" aria-hidden="true"></i> Mẫu <b>' + h(d.Ma) + '</b> · ' + h(d.TenGoi || "") +
                (d.GioChuanLuc != null ? ' · ' + so(d.GioChuanLuc) + 'h chuẩn' : '') + (d.PhienBanLuc ? ' · phiên bản v' + d.PhienBanLuc + (d.PhienBan && d.PhienBan !== d.PhienBanLuc ? ' (thư viện nay v' + d.PhienBan + ')' : '') : '') +
                ' <small>(' + h(nguon) + ')</small></div>');
        });
    }

    /* ---------------------------------------------------------------- quản trị (tab trong Quy chế KPI) */
    function quanTri(sel) {
        var $r = $(sel); if (!$r.length || $r.data("tvc")) return; $r.data("tvc", 1);
        var ds = [], qt = false, pt = [], tim = "", khoi = "*", tatCa = false, phan = "tv", dxKhoi = "", dxTT = "CHO";
        var qs = new URLSearchParams(w.location.search);
        if (qs.get("rs") === "dx") { phan = "dx"; dxKhoi = qs.get("khoi") || ""; } else if (qs.get("rs") === "tt") phan = "tt"; else if (qs.get("rs") === "gm") phan = "gm";
        function duocSua(k) { return qt || pt.indexOf(soKhoi(k)) >= 0; }
        $r.html('<div class="tvq-phan" role="tablist" aria-label="Phần thư viện">' +
            '<button type="button" class="tvq-p" data-p="tv" role="tab"><i class="fas fa-books" aria-hidden="true"></i> Thư viện</button>' +
            '<button type="button" class="tvq-p" data-p="dx" role="tab"><i class="fas fa-lightbulb-on" aria-hidden="true"></i> Đề xuất điều chỉnh <b class="tvq-dem" hidden></b></button>' +
            '<button type="button" class="tvq-p" data-p="tt" role="tab"><i class="fas fa-user-check" aria-hidden="true"></i> Rà soát &amp; phụ trách</button>' +
            '<button type="button" class="tvq-p" data-p="gm" role="tab" hidden><i class="fas fa-tags" aria-hidden="true"></i> Gán mã việc cũ <b class="tvq-dem tvq-gmdem" hidden></b></button></div>' +
            '<div class="tvq-vung" data-v="tv"><div class="tvq-dau"><div class="tvq-loc"><input type="search" class="form-control tvq-tim" placeholder="Tìm mã / tên / khối…" aria-label="Tìm trong thư viện">' +
            '<select class="form-control tvq-khoi" aria-label="Lọc khối"><option value="*">Tất cả khối</option></select>' +
            '<label class="tvq-tatca" hidden><input type="checkbox"> Gồm mẫu đã ngừng / nhãn thống kê</label></div>' +
            '<div class="tvq-nut"><button type="button" class="btn tvq-them" hidden><i class="fas fa-plus" aria-hidden="true"></i> Thêm đầu việc</button>' +
            '<button type="button" class="btn tvq-gan" hidden><i class="fas fa-tags" aria-hidden="true"></i> Gán nhãn dữ liệu cũ</button>' +
            '<button type="button" class="btn tvq-tk"><i class="fas fa-chart-bar" aria-hidden="true"></i> Thống kê theo mã</button></div></div>' +
            '<p class="tvq-ghichu">Định mức giờ chuẩn và hệ số độ khó là <b>gợi ý</b> khi giao việc cho nhân viên; giờ và điểm của công việc đã có không bị thay đổi (bất hồi tố). ' +
            'Quản trị thư viện: admin, vai trò Hành chính và người được cấp quyền Thêm/Cập nhật màn này; người phụ trách khối sửa được mẫu của khối mình. ' +
            '<i class="fas fa-moon" aria-hidden="true"></i> = thường làm ngoài giờ (chỉ nhắc khai OT).</p>' +
            '<div class="tvq-bang"></div></div>' +
            '<div class="tvq-vung" data-v="dx" hidden></div><div class="tvq-vung" data-v="tt" hidden></div><div class="tvq-vung" data-v="gm" hidden></div>');
        function moPhan(p) {
            phan = p; $r.find(".tvq-p").each(function () { var on = $(this).data("p") === p; $(this).toggleClass("is-on", on).attr("aria-selected", on); });
            $r.find(".tvq-vung").each(function () { this.hidden = $(this).data("v") !== p; });
            if (p === "gm" && !qt && !pt.length) return moPhan("tv");
            if (p === "dx") napDx(); else if (p === "tt") napTt(); else if (p === "gm") napGm();
        }
        function nap() {
            return goi("ds", { TatCa: tatCa ? 1 : 0 }).done(function (r) {
                if (!r || !r.IsSuccess) return baoLoi(r);
                ds = (r.Data && r.Data[0]) || []; var cx = (r.Data && r.Data[1] && r.Data[1][0]) || {};
                qt = !!cx.CoQuanTri; pt = String(cx.PhuTrachKhoi || "").split(",").filter(Boolean).map(Number);
                $r.find(".tvq-gan,.tvq-tatca").prop("hidden", !qt); $r.find(".tvq-them").prop("hidden", !qt && !pt.length);
                $r.find(".tvq-p[data-p=gm]").prop("hidden", !qt && !pt.length);
                $r.find(".tvq-dem").prop("hidden", !cx.SoDeXuatCho).text(cx.SoDeXuatCho || "");
                var $k = $r.find(".tvq-khoi"), cu = $k.val(), seen = {};
                $k.find("option:not(:first)").remove();
                ds.forEach(function (m) { if (!seen[m.Khoi]) { seen[m.Khoi] = 1; $k.append($("<option>").val(m.Khoi).text(m.Khoi)); } });
                $k.val(seen[cu] ? cu : "*"); khoi = $k.val(); ve();
            }).fail(function () { baoLoi(null, "Không tải được thư viện."); });
        }
        var TEN_TT = { TAO: "tạo mới", SUA: "cập nhật", NGUNG: "ngừng áp dụng", DUNG: "dùng lại", PHUCHOI: "phục hồi", TUKHOA: "đổi từ khoá", PHUTRACH: "đổi người phụ trách", CAUHINH: "đổi cấu hình" };
        var TEN_TRUONG = { Khoi: "Khối", TenGoi: "Tên", GioChuan: "Giờ chuẩn", HeSoKho: "Hệ số khó", DoD: "DoD", Sort: "Thứ tự", ThuongOT: "Ngoài giờ" };
        function ngayGio(d) { return d ? new Date(String(d).replace(" ", "T")).toLocaleString("vi-VN", { day: "2-digit", month: "2-digit", year: "numeric", hour: "2-digit", minute: "2-digit" }) : ""; }
        function dongPb(m) {
            return '<div class="tvq-pb"><b>v' + (m.PhienBan || 1) + '</b> · Tác giả: ' + h(m.TacGia || m.NguoiTao || "") + ' · tạo ' + h(m.NgayTao ? new Date(String(m.NgayTao).replace(" ", "T")).toLocaleDateString("vi-VN") : "") +
                (m.NgaySua && (m.PhienBan || 1) > 1 ? ' · sửa gần nhất: ' + h(m.NguoiSuaTen || m.NguoiSua || "") + ' ' + h(new Date(String(m.NgaySua).replace(" ", "T")).toLocaleDateString("vi-VN")) : '') + '</div>';
        }
        function khacBiet(x) {
            var a = {}, b = {};
            try { a = JSON.parse(x.Truoc || "null"); b = JSON.parse(x.Sau || "null"); } catch (e) { return ""; }
            var tk = function (v) { return (v || []).map(function (y) { return String(y.Mau || "").replace(/%/g, "").trim(); }).join(", ") || "(trống)"; };
            if (x.ThaoTac === "TUKHOA") return h(tk(a)) + " → " + h(tk(b));
            if (x.ThaoTac === "PHUTRACH" || x.ThaoTac === "CAUHINH" || !a || !b || Array.isArray(a)) return "";
            return Object.keys(TEN_TRUONG).filter(function (k) { return String(a[k] == null ? "" : a[k]) !== String(b[k] == null ? "" : b[k]); }).map(function (k) {
                var f = function (v) { return k === "ThuongOT" ? (+v ? "có" : "không") : (typeof v === "number" ? so(v) : String(v == null ? "" : v)); };
                var cu = f(a[k]), moi = f(b[k]); if (cu.length > 60) cu = cu.slice(0, 57) + "…"; if (moi.length > 60) moi = moi.slice(0, 57) + "…";
                return TEN_TRUONG[k] + ": " + h(cu) + " → " + h(moi);
            }).join(" · ");
        }
        function veLs(ls, choPhucHoi, coMa) {
            if (!ls.length) return '<div class="tvq-rong">Không có dữ liệu</div>';
            return '<ul class="tvq-lsds">' + ls.map(function (x) {
                var kb = khacBiet(x);
                return '<li><span class="tvq-lspb">' + (x.PhienBan ? 'v' + x.PhienBan : '—') + '</span><div class="tvq-lsnd"><div>' +
                    (coMa && x.Ma ? '<b class="tvq-ma">' + h(x.Ma) + '</b> ' : '') + '<b>' + h(TEN_TT[x.ThaoTac] || x.ThaoTac) + '</b> · ' + h(x.HoTen || x.Nguoi || "") + ' · ' + h(ngayGio(x.Ngay)) +
                    (x.LyDo ? ' — ' + h(x.LyDo) : '') + '</div>' + (kb ? '<small>' + kb + '</small>' : '') + '</div>' +
                    (choPhucHoi && x.Truoc && (x.ThaoTac === "SUA" || x.ThaoTac === "PHUCHOI" || x.ThaoTac === "TUKHOA") ? '<button type="button" class="btn btn-sm tvq-ph" data-ls="' + x.Id + '">↩ Về bản trước</button>' : '') + '</li>';
            }).join("") + '</ul>';
        }
        function xemLs(m) {
            var $n = $('<div><p class="tvq-pbdau">' + dongPb(m) + '</p><div class="tvq-ls"><div class="tvq-rong">Đang tải…</div></div></div>');
            var $h = hop("Lịch sử & phiên bản — " + m.Ma, $n, []);
            goi("ct", { Id: m.Id }).done(function (r) {
                if (!r || !r.IsSuccess) return baoLoi(r);
                $n.find(".tvq-ls").html(veLs((r.Data && r.Data[1]) || [], duocSua(m.Khoi)));
            });
            $n.on("click", ".tvq-ph", function () {
                if (!confirm("Đưa mẫu về nội dung trước lần thay đổi này? (tạo phiên bản mới, không xoá lịch sử)")) return;
                goi("phuchoi", { LsId: $(this).data("ls") }).done(function (r2) { if (!r2 || !r2.IsSuccess) return baoLoi(r2); baoOk("Đã phục hồi."); $h.dong(); nap(); });
            });
        }
        function ve() {
            var t = bo(tim), kq = ds.filter(function (m) { return (khoi === "*" || m.Khoi === khoi) && (!t || khop(m.Ma + " " + m.TenGoi + " " + m.Khoi + " " + (m.DoD || ""), t)); });
            if (!kq.length) { $r.find(".tvq-bang").html('<div class="tvq-rong">Không có dữ liệu</div>'); return; }
            var coTT = true;
            var html = '<table class="table tvq-tb"><thead><tr><th>Mã</th><th>Đầu việc chuẩn</th><th class="so">Giờ chuẩn</th><th class="so">Hệ số khó</th><th>Tiêu chí nghiệm thu (DoD)</th><th class="so">Việc đã gắn</th>' + (coTT ? '<th class="tvq-tt">Thao tác</th>' : '') + '</tr></thead><tbody>';
            var k0 = null;
            kq.forEach(function (m) {
                if (m.Khoi !== k0) { k0 = m.Khoi; html += '<tr class="tvq-nhom"><td colspan="' + (coTT ? 7 : 6) + '">' + h(m.Khoi) + '</td></tr>'; }
                html += '<tr class="' + (m.IsActived ? "" : "is-ngung") + '"><td class="tvq-ma">' + h(m.Ma) + (m.LaDeXuat ? '<em class="tvc-dx">đề xuất</em>' : '') + (m.IsActived ? '' : '<em class="tvq-ngung">ngừng</em>') + '</td>' +
                    '<td>' + h(m.TenGoi) + (m.ThuongOT ? ' <i class="fas fa-moon tvc-ot" title="Thường làm ngoài giờ" aria-label="Thường làm ngoài giờ"></i>' : '') + dongPb(m) + '</td><td class="so">' + so(m.GioChuan) + '</td><td class="so">×' + so(m.HeSoKho) + ' <span class="tvc-sao">' + sao(m.SaoGoiY) + '</span></td>' +
                    '<td class="tvq-dod">' + h(m.DoD || "") + '</td><td class="so">' + so(m.SoViec) + '</td>' +
                    (coTT ? '<td class="tvq-tt"><button type="button" class="btn btn-sm tvq-lsm" data-id="' + m.Id + '" title="Lịch sử &amp; phiên bản"><i class="fas fa-history" aria-hidden="true"></i></button>' + (!duocSua(m.Khoi) ? '' : '<button type="button" class="btn btn-sm tvq-sua" data-id="' + m.Id + '" title="Sửa"><i class="fas fa-pen" aria-hidden="true"></i></button>' +
                        '<button type="button" class="btn btn-sm tvq-bat" data-id="' + m.Id + '" data-l="' + (m.IsActived ? "ngung" : "dung") + '" title="' + (m.IsActived ? "Ngừng áp dụng" : "Dùng lại") + '"><i class="fas ' + (m.IsActived ? "fa-pause" : "fa-play") + '" aria-hidden="true"></i></button>') + '</td>' : '') + '</tr>';
            });
            $r.find(".tvq-bang").html(html + '</tbody></table>');
        }
        function hop(tieuDe, noiDung, nut) {
            var $m = $('<div class="tvq-hop" role="dialog" aria-modal="true"><div class="tvq-hop-k"><div class="tvq-hop-dau"><b></b><button type="button" class="tvq-x" aria-label="Đóng">✕</button></div><div class="tvq-hop-than"></div><div class="tvq-hop-chan"></div></div></div>');
            $m.find(".tvq-hop-dau b").text(tieuDe); $m.find(".tvq-hop-than").append(noiDung);
            (nut || []).forEach(function (n) { $m.find(".tvq-hop-chan").append($('<button type="button" class="btn">').addClass(n.cls || "").text(n.ten).on("click", function () { n.f($m); })); });
            $m.find(".tvq-hop-chan").append($('<button type="button" class="btn">Đóng</button>').on("click", function () { dong(); }));
            function dong() { $m.remove(); $(document).off("keydown.tvq"); }
            $m.on("click", function (e) { if (e.target === $m[0]) dong(); }); $m.find(".tvq-x").on("click", dong);
            $(document).on("keydown.tvq", function (e) { if (e.key === "Escape") dong(); });
            $("body").append($m); $m.find("input,textarea,select").first().trigger("focus"); $m.dong = dong; return $m;
        }
        function form(m) {
            m = m || {};
            var khois = []; ds.forEach(function (x) { if (khois.indexOf(x.Khoi) < 0 && !x.ChiNhan && duocSua(x.Khoi)) khois.push(x.Khoi); });
            var $f = $('<div class="tvq-form">' +
                '<label>Mã<input class="form-control" data-f="Ma" maxlength="30" placeholder="VD: DEV-08"' + (m.Id ? " disabled" : "") + '></label>' +
                '<label>Khối nghiệp vụ<select class="form-control" data-f="Khoi"></select></label>' +
                '<label class="tvq-rong2">Tên đầu việc chuẩn<input class="form-control" data-f="TenGoi" maxlength="500"></label>' +
                '<label>Giờ chuẩn (≤ 8)<input class="form-control" data-f="GioChuan" type="number" min="0.25" max="8" step="0.25"></label>' +
                '<label>Hệ số độ khó (1,0 – 1,5)<input class="form-control" data-f="HeSoKho" type="number" min="1" max="1.5" step="0.1"></label>' +
                '<label class="tvq-rong2">Tiêu chí nghiệm thu (DoD)<textarea class="form-control" data-f="DoD" rows="3"></textarea></label>' +
                '<label>Thứ tự<input class="form-control" data-f="Sort" type="number" step="1"></label>' +
                '<label class="tvq-chk"><input type="checkbox" data-f="ThuongOT"> Thường làm ngoài giờ (chỉ nhắc khai OT, không tự tính tăng ca)</label>' +
                (m.Id ? '<label>Lý do sửa<input class="form-control" data-f="LyDo" maxlength="500"></label>' : '') +
                '<label class="tvq-rong2">Từ khoá gán nhãn tự động (mỗi dòng một từ, để trống = giữ nguyên)<textarea class="form-control" data-f="TuKhoa" rows="2" placeholder="VD: sửa theo góp ý"></textarea></label>' +
                '</div><div class="tvq-ls"></div>');
            khois.forEach(function (k) { $f.find("[data-f=Khoi]").append($("<option>").val(k).text(k)); });
            if (m.Khoi && khois.indexOf(m.Khoi) < 0) $f.find("[data-f=Khoi]").append($("<option>").val(m.Khoi).text(m.Khoi));
            ["Ma", "Khoi", "TenGoi", "GioChuan", "HeSoKho", "DoD", "Sort"].forEach(function (k) { if (m[k] != null) $f.find("[data-f=" + k + "]").val(m[k]); });
            if (!m.Id) $f.find("[data-f=HeSoKho]").val("1.0");
            $f.find("[data-f=ThuongOT]").prop("checked", !!m.ThuongOT);
            return $f;
        }
        function moForm(m) {
            var $f = form(m);
            var $h = hop(m ? "Sửa đầu việc " + m.Ma : "Thêm đầu việc chuẩn", $f, [{
                ten: "Lưu", cls: "tvq-luu", f: function ($m) {
                    var d = { Id: m ? m.Id : null }; $m.find("[data-f]").each(function () { var k = this.getAttribute("data-f"); if (k === "ThuongOT") d[k] = this.checked ? 1 : 0; else if (k !== "TuKhoa") d[k] = $.trim(this.value); });
                    if (m) delete d.Ma;
                    var tk = $.trim($m.find("[data-f=TuKhoa]").val() || "");
                    goi("luu", d).done(function (r) {
                        if (!r || !r.IsSuccess) return baoLoi(r);
                        var ma = (r.Data && r.Data[0] && r.Data[0][0] && r.Data[0][0].Ma) || d.Ma;
                        var xong = function () { baoOk("Đã lưu " + ma + "."); $m.dong(); nap(); };
                        if (tk) goi("tukhoaluu", { Ma: ma, DanhSach: tk.split(/\n+/) }).always(xong); else xong();
                    }).fail(function () { baoLoi(null); });
                }
            }]);
            if (!m) return;
            goi("ct", { Id: m.Id }).done(function (r) {
                if (!r || !r.IsSuccess) return;
                var ls = (r.Data && r.Data[1]) || [], tk = (r.Data && r.Data[2]) || [];
                if (tk.length) $h.find("[data-f=TuKhoa]").attr("placeholder", "Hiện có " + tk.length + " mẫu: " + tk.slice(0, 6).map(function (x) { return x.Mau.replace(/%/g, "").trim(); }).join(" · ") + (tk.length > 6 ? "…" : ""));
                $h.find(".tvq-ls").html('<b>Lịch sử &amp; phiên bản</b>' + dongPb(m) + veLs(ls, true));
                $h.on("click", ".tvq-ph", function () {
                    if (!confirm("Đưa mẫu về nội dung trước lần sửa này?")) return;
                    goi("phuchoi", { LsId: $(this).data("ls") }).done(function (r2) { if (!r2 || !r2.IsSuccess) return baoLoi(r2); baoOk("Đã phục hồi."); $h.dong(); nap(); });
                });
            });
        }
        function ganNhan(opt) {
            var ghiDe = !!(opt && opt.ghiDe === true);
            var $f = $('<div class="tvq-form"><label>Việc tạo từ ngày<input class="form-control" type="date" data-f="TuNgay"></label><label>đến ngày<input class="form-control" type="date" data-f="DenNgay"></label>' +
                '<label class="tvq-rong2 tvq-chk"><input type="checkbox" data-f="GhiDe"> Tính lại cả nhãn tự động cũ (không bao giờ đổi mã do người chọn / gán tay)</label></div>' +
                '<p class="tvq-ghichu">Chỉ điền mã mẫu tham khảo cho thống kê. <b>Không</b> đổi giờ công, giờ duyệt, sao hay điểm KPI. Chạy thử trước, rồi bấm «Ghi nhãn». Mỗi lần ghi là một lô — phục hồi được theo lô.</p><div class="tvq-kq"></div>');
            if (ghiDe) $f.find("[data-f=GhiDe]").prop("checked", true);
            var $h = hop("Gán nhãn nhóm tự động cho dữ liệu cũ", $f, [
                { ten: "Chạy thử", cls: "tvq-thu", f: function ($m) { chay($m, 1); } },
                { ten: "Ghi nhãn", cls: "tvq-ghi", f: function ($m) { if (confirm("Ghi nhãn cho các việc khớp? (phục hồi được theo lô)")) chay($m, 0); } }]);
            function chay($m, thu) {
                var d = { ChayThu: thu, TuNgay: $m.find("[data-f=TuNgay]").val() || null, DenNgay: $m.find("[data-f=DenNgay]").val() || null, GhiDe: $m.find("[data-f=GhiDe]").prop("checked") ? 1 : 0 };
                $m.find(".tvq-kq").html('<div class="tvq-rong">Đang xử lý…</div>');
                goi("gannhan", d).done(function (r) {
                    if (!r || !r.IsSuccess) { $m.find(".tvq-kq").empty(); return baoLoi(r); }
                    var tom = (r.Data[2] && r.Data[2][0]) || {}, theoMa = r.Data[0] || [], mau = r.Data[1] || [];
                    $m.find(".tvq-kq").html('<p><b>' + (tom.ChayThu ? "Chạy thử" : "Đã ghi") + ':</b> xét ' + so(tom.SoXet) + ' việc · khớp ' + so(tom.SoKhop) + (tom.ChayThu ? '' : ' · ghi ' + so(tom.SoGhi)) + '</p>' +
                        '<table class="table tvq-tb"><thead><tr><th>Mã</th><th>Đầu việc</th><th class="so">Số việc</th><th class="so">Tin cậy cao</th></tr></thead><tbody>' +
                        theoMa.map(function (x) { return '<tr><td class="tvq-ma">' + h(x.Ma) + '</td><td>' + h(x.TenGoi || "") + '</td><td class="so">' + so(x.SoViec) + '</td><td class="so">' + so(x.TinCayCao) + '</td></tr>'; }).join("") + '</tbody></table>' +
                        (mau.length ? '<details><summary>Ví dụ ' + mau.length + ' việc (chưa khớp trước)</summary><ul>' + mau.map(function (x) { return '<li>' + h(x.TenCongViec) + ' → <b>' + h(x.Ma || "—") + '</b></li>'; }).join("") + '</ul></details>' : ''));
                    if (tom.SoCanChon != null) $m.find(".tvq-kq > p").first().append(' · theo phòng ban người làm ' + so(tom.SoTheoNguCanh) + ' · còn cần người chọn ' + so(tom.SoCanChon));
                    if (!tom.ChayThu) { nap(); if (phan === "gm") napGm(true); }
                }).fail(function () { baoLoi(null); });
            }
        }
        function thongKe() {
            goi("tk", {}).done(function (r) {
                if (!r || !r.IsSuccess) return baoLoi(r);
                var ma = r.Data[0] || [], tong = (r.Data[1] && r.Data[1][0]) || {}, lo = r.Data[2] || [];
                var $n = $('<div><p>' + so(tong.DaCoMa) + ' / ' + so(tong.TongViec) + ' công việc đã có mã mẫu.</p>' +
                    '<table class="table tvq-tb"><thead><tr><th>Mã</th><th>Đầu việc</th><th class="so">Giờ chuẩn</th><th class="so">Số việc</th><th class="so">Chọn khi giao</th><th class="so">Gán tay</th><th class="so">Nhãn tự động</th><th class="so">Giờ đã khai</th><th class="so">Giờ dự kiến TB</th></tr></thead><tbody>' +
                    ma.filter(function (x) { return x.SoViec > 0; }).map(function (x) { return '<tr><td class="tvq-ma">' + h(x.Ma) + '</td><td>' + h(x.TenGoi) + '</td><td class="so">' + so(x.GioChuan) + '</td><td class="so">' + so(x.SoViec) + '</td><td class="so">' + so(x.SoTaoMoi) + '</td><td class="so">' + so(x.SoGanTay) + '</td><td class="so">' + so(x.SoGanNhan) + '</td><td class="so">' + so(x.GioKhai) + '</td><td class="so">' + so(x.GioDuKienTB) + '</td></tr>'; }).join("") +
                    '</tbody></table>' + (qt && lo.length ? '<b>Lô gán nhãn tự động</b><ul class="tvq-lo">' + lo.map(function (x) { return '<li>' + h(new Date(x.Ngay).toLocaleString("vi-VN")) + ' · ' + h(x.Nguoi) + ' · ' + so(x.SoViec) + ' việc <button type="button" class="btn btn-sm tvq-bolo" data-lo="' + h(x.Lo) + '">↩ Phục hồi lô</button></li>'; }).join("") + '</ul>' : '') + '</div>');
                var $h = hop("Thống kê theo mã mẫu", $n, []);
                $h.on("click", ".tvq-bolo", function () {
                    if (!confirm("Bỏ nhãn của lô này (đưa về mã trước lô)?")) return;
                    goi("bonhan", { Lo: $(this).data("lo") }).done(function (r2) { if (!r2 || !r2.IsSuccess) return baoLoi(r2); baoOk("Đã phục hồi " + so(r2.Data[0][0].SoPhucHoi) + " việc."); $h.dong(); nap(); });
                });
            });
        }
        /* ---------- Đề xuất điều chỉnh — hệ thống tự phân tích hằng tháng, người phụ trách / quản trị quyết (không tự đổi mẫu) ---------- */
        var TEN_LOAI = { GIO: "Giờ chuẩn", HESO: "Hệ số khó", NGUNG: "Ngừng mẫu", MAUMOI: "Mẫu mới", TUKHOA: "Từ khoá", OT: "Ngoài giờ" };
        function suaSo(k) { return qt || pt.indexOf(+k) >= 0; }
        function dsKhoi() { var o = {}; ds.forEach(function (x) { if (!x.ChiNhan) o[soKhoi(x.Khoi)] = x.Khoi; }); return o; }
        function tenKhoi(k) { var o = dsKhoi(); return o[+k] || (+k ? "Khối " + k : "Chưa rõ khối"); }
        function ngay(d) { return d ? new Date(d).toLocaleDateString("vi-VN") : ""; }
        function goiYMa(k) {
            if (!k) return "";
            var dem = {}, max = {};
            ds.forEach(function (x) {
                if (soKhoi(x.Khoi) !== +k) return; var mm = /^([A-Z]+)-(\d+)$/.exec(x.Ma); if (!mm) return;
                dem[mm[1]] = (dem[mm[1]] || 0) + 1; max[mm[1]] = Math.max(max[mm[1]] || 0, +mm[2]);
            });
            var p = Object.keys(dem).sort(function (a, b) { return dem[b] - dem[a]; })[0]; if (!p) return "";
            var n = max[p] + 1, ma = function () { return p + "-" + (n < 10 ? "0" : "") + n; };
            while (ds.some(function (x) { return x.Ma === ma(); })) n++;
            return ma();
        }
        function napDx() {
            var $v = $r.find("[data-v=dx]");
            if (!$v.children().length) {
                var o = dsKhoi(), opt = '<option value="">Tất cả khối</option>' + Object.keys(o).sort(function (a, b) { return a - b; })
                    .map(function (k) { return '<option value="' + k + '">' + h(o[k]) + '</option>'; }).join("") + '<option value="0">Chưa rõ khối</option>';
                $v.html('<div class="tvq-dau"><div class="tvq-loc"><select class="form-control tvq-dxkhoi" aria-label="Lọc khối">' + opt + '</select>' +
                    '<select class="form-control tvq-dxtt" aria-label="Trạng thái"><option value="CHO">Chờ xử lý</option><option value="XONG">Đã xử lý</option></select></div>' +
                    '<div class="tvq-nut"><button type="button" class="btn tvq-dxnhan" hidden><i class="fas fa-check" aria-hidden="true"></i> Chấp nhận đã chọn</button>' +
                    '<button type="button" class="btn tvq-dxbo" hidden><i class="fas fa-times" aria-hidden="true"></i> Bỏ qua đã chọn</button>' +
                    '<button type="button" class="btn tvq-daras" hidden><i class="fas fa-clipboard-check" aria-hidden="true"></i> Đã rà soát kỳ này</button></div></div>' +
                    '<p class="tvq-ghichu">Mỗi tháng hệ thống tự phân tích giờ khai thực tế, sao độ khó, giờ OT và các việc chưa khớp mẫu rồi đề xuất. ' +
                    '<b>Không có gì tự thay đổi</b>: chỉ khi bấm «Chấp nhận» mới ghi vào thư viện (có lịch sử, phục hồi được). Giờ chuẩn mới chỉ áp cho việc giao sau đó.</p>' +
                    '<div class="tvq-dxds"></div>');
            }
            $v.find(".tvq-dxkhoi").val(dxKhoi); $v.find(".tvq-dxtt").val(dxTT);
            $v.find(".tvq-daras").prop("hidden", !(dxTT === "CHO" && dxKhoi !== "" && dxKhoi !== "0" && suaSo(dxKhoi)));
            var $ds = $v.find(".tvq-dxds").html('<div class="tvq-rong">Đang tải…</div>');
            return goi("rsdx", { SoKhoi: dxKhoi === "" ? null : +dxKhoi, TrangThai: dxTT }).done(function (r) {
                if (!r || !r.IsSuccess) { $ds.empty(); return baoLoi(r); }
                var a = (r.Data && r.Data[0]) || [];
                $v.find(".tvq-dxnhan,.tvq-dxbo").prop("hidden", !(dxTT === "CHO" && a.some(function (x) { return x.DuocSua; })));
                if (!a.length) { $ds.html('<div class="tvq-rong">' + (dxTT === "CHO" ? "Không có đề xuất nào chờ xử lý — thư viện đang khớp với thực tế." : "Không có dữ liệu") + '</div>'); return; }
                $ds.html(a.map(theDx).join(""));
            }).fail(function () { $ds.empty(); baoLoi(null, "Không tải được đề xuất."); });
        }
        function theDx(x) {
            var sl = {}, gtm = {}, cho = x.TrangThai === "CHO", sua = cho && x.DuocSua, moi = x.GiaTriMoi;
            try { sl = JSON.parse(x.SoLieu || "{}") || {}; } catch (e) { sl = {}; }
            if (x.Loai === "MAUMOI") { try { gtm = JSON.parse(moi || "{}") || {}; } catch (e) { gtm = {}; } }
            var o = '<div class="tvq-dx' + (x.MucDo === 1 && cho ? " is-manh" : "") + '" data-id="' + x.Id + '" data-loai="' + h(x.Loai) + '">' +
                '<div class="tvq-dx-dau">' + (sua ? '<input type="checkbox" class="tvq-dxchk" aria-label="Chọn đề xuất">' : '') +
                '<span class="tvq-dx-loai">' + h(TEN_LOAI[x.Loai] || x.Loai) + '</span>' +
                (x.Ma ? '<b class="tvq-ma">' + h(x.Ma) + '</b><span class="tvq-dx-ten">' + h(x.TenGoi || "") + '</span>' : '<span class="tvq-dx-ten"><b>' + h(gtm.TenGoi || "") + '</b></span>') +
                '<span class="tvq-dx-khoi">' + h(khoiNgan(tenKhoi(x.SoKhoi || 0))) + '</span>' +
                (x.MucDo === 1 && cho ? '<span class="tvq-dx-manh"><i class="fas fa-bolt" aria-hidden="true"></i> biến động mạnh</span>' : '') + '</div>' +
                '<p class="tvq-dx-lydo">' + h(x.LyDo || "") + '</p>';
            if (x.Loai === "MAUMOI" && sl.ViDu && sl.ViDu.length) o += '<p class="tvq-dx-vd">Ví dụ: ' + sl.ViDu.map(function (v) { return h(v.TenCongViec); }).join(" · ") + '</p>';
            if (x.Loai === "TUKHOA" && sl.ViDu) o += '<p class="tvq-dx-vd">Ví dụ: ' + h(sl.ViDu) + '</p>';
            if (cho) {
                var dis = sua ? "" : " disabled";
                if (x.Loai === "GIO" || x.Loai === "HESO")
                    o += '<div class="tvq-dx-gt"><span>Hiện tại <b>' + so(x.GiaTriCu) + '</b></span><i class="fas fa-arrow-right" aria-hidden="true"></i>' +
                        '<label>Đề xuất <input class="form-control tvq-dxv" type="number" step="' + (x.Loai === "GIO" ? "0.25" : "0.1") + '" min="' + (x.Loai === "GIO" ? "0.25" : "1") +
                        '" max="' + (x.Loai === "GIO" ? "8" : "1.5") + '" value="' + h(Number(moi)) + '"' + dis + '></label>' + (x.Loai === "GIO" ? '<span>giờ</span>' : '') + '</div>';
                else if (x.Loai === "TUKHOA")
                    o += '<div class="tvq-dx-gt"><label>Từ khoá thêm cho ' + h(x.Ma) + ' <input class="form-control tvq-dxv" value="' + h(String(moi || "").replace(/%/g, "").trim()) + '"' + dis + '></label></div>';
                else if (x.Loai === "OT")
                    o += '<div class="tvq-dx-gt"><span><i class="fas fa-moon" aria-hidden="true"></i> ' + (String(moi) === "1" ? "Bật" : "Bỏ") + ' cờ «Thường làm ngoài giờ» — chỉ nhắc khai OT, không tự tính tăng ca.</span></div>';
                else if (x.Loai === "MAUMOI") {
                    var o2 = dsKhoi(), opts = Object.keys(o2).filter(function (k) { return suaSo(k); })
                        .map(function (k) { return '<option value="' + k + '"' + (+k === +gtm.SoKhoi ? " selected" : "") + '>' + h(o2[k]) + '</option>'; }).join("");
                    var maGy = suaSo(gtm.SoKhoi) ? goiYMa(gtm.SoKhoi) : "";
                    o += '<div class="tvq-form tvq-dx-mm"><label>Mã<input class="form-control" data-m="Ma" maxlength="30" placeholder="VD: DEV-08" value="' + h(maGy) + '"' + dis + '></label>' +
                        '<label>Khối<select class="form-control" data-m="SoKhoi"' + dis + '><option value="">— chọn khối —</option>' + opts + '</select></label>' +
                        '<label class="tvq-rong2">Tên đầu việc chuẩn<input class="form-control" data-m="TenGoi" maxlength="500" value="' + h(gtm.TenGoi || "") + '"' + dis + '></label>' +
                        '<label>Giờ chuẩn (≤ 8)<input class="form-control" data-m="GioChuan" type="number" step="0.25" min="0.25" max="8" value="' + h(gtm.GioChuan || 1) + '"' + dis + '></label>' +
                        '<label>Từ khoá gán nhãn<input class="form-control" data-m="TuKhoa" value="' + h(String(gtm.TuKhoa || "").replace(/%/g, "").trim()) + '"' + dis + '></label></div>';
                }
                if (sua) o += '<div class="tvq-dx-nut"><input class="form-control tvq-dxgc" placeholder="Ghi chú (không bắt buộc)" maxlength="500" aria-label="Ghi chú">' +
                    '<button type="button" class="btn tvq-dxok"><i class="fas fa-check" aria-hidden="true"></i> Chấp nhận</button>' +
                    '<button type="button" class="btn tvq-dxno"><i class="fas fa-times" aria-hidden="true"></i> Bỏ qua</button></div>';
                else o += '<p class="tvq-dx-vd">Chỉ người phụ trách khối hoặc quản trị thư viện xử lý được đề xuất này.</p>';
            } else
                o += '<p class="tvq-dx-kq"><b>' + h({ CHAPNHAN: "Đã chấp nhận", BOQUA: "Bỏ qua", TUHET: "Tự đóng" }[x.TrangThai] || x.TrangThai) + '</b>' +
                    (x.KetQua ? ' — ' + h(x.KetQua) : '') + ' · ' + h(x.NguoiXuLy || "") + ' · ' + h(x.NgayXuLy ? new Date(x.NgayXuLy).toLocaleString("vi-VN") : "") +
                    (x.GhiChu ? ' · ' + h(x.GhiChu) : '') + '</p>';
            return o + '</div>';
        }
        function xuLy(ids, hd, $the) {
            var d = { Ids: ids, HanhDong: hd };
            if ($the) {
                d.GhiChu = $.trim($the.find(".tvq-dxgc").val() || "") || null;
                var loai = $the.data("loai");
                if (hd === "CHAPNHAN" && loai === "MAUMOI") {
                    var g = {}; $the.find("[data-m]").each(function () { g[this.getAttribute("data-m")] = $.trim(this.value); });
                    if (!g.SoKhoi) return baoLoi(null, "Chọn khối cho mẫu mới.");
                    if (!g.Ma) return baoLoi(null, "Nhập mã cho mẫu mới.");
                    g.SoKhoi = +g.SoKhoi; g.TuKhoa = g.TuKhoa ? "% " + bo(g.TuKhoa).trim() + " %" : null; d.GiaTri = g;
                } else if (hd === "CHAPNHAN" && $the.find(".tvq-dxv").length) {
                    var v = $.trim($the.find(".tvq-dxv").val());
                    if (!v) return baoLoi(null, "Nhập giá trị đề xuất.");
                    d.GiaTri = loai === "TUKHOA" ? "% " + bo(v).trim() + " %" : v;
                }
            } else if (hd === "CHAPNHAN" && ids.some(function (id) { return $r.find(".tvq-dx[data-id=" + id + "]").data("loai") === "MAUMOI"; }))
                return baoLoi(null, "Mẫu mới cần nhập mã — chấp nhận từng đề xuất mẫu mới.");
            goi("rsxuly", d).done(function (r) {
                if (!r || !r.IsSuccess) return baoLoi(r);
                baoOk(hd === "CHAPNHAN" ? "Đã cập nhật thư viện (" + ids.length + " đề xuất)." : "Đã bỏ qua " + ids.length + " đề xuất.");
                nap(); napDx();
            }).fail(function () { baoLoi(null); });
        }
        function ganDx() {
            var $v = $r.find("[data-v=dx]");
            $v.on("change", ".tvq-dxkhoi", function () { dxKhoi = this.value; napDx(); });
            $v.on("change", ".tvq-dxtt", function () { dxTT = this.value; napDx(); });
            $v.on("click", ".tvq-dxok", function () { var $t = $(this).closest(".tvq-dx"); xuLy([$t.data("id")], "CHAPNHAN", $t); });
            $v.on("click", ".tvq-dxno", function () { var $t = $(this).closest(".tvq-dx"); xuLy([$t.data("id")], "BOQUA", $t); });
            $v.on("click", ".tvq-dxnhan,.tvq-dxbo", function () {
                var ids = $v.find(".tvq-dxchk:checked").map(function () { return $(this).closest(".tvq-dx").data("id"); }).get();
                if (!ids.length) return baoLoi(null, "Tick chọn đề xuất trước.");
                var hd = $(this).hasClass("tvq-dxnhan") ? "CHAPNHAN" : "BOQUA";
                if (confirm((hd === "CHAPNHAN" ? "Chấp nhận " : "Bỏ qua ") + ids.length + " đề xuất đã chọn (theo giá trị đề xuất)?")) xuLy(ids, hd, null);
            });
            $v.on("click", ".tvq-daras", function () {
                var $n = $('<div><p>Xác nhận đã rà soát <b>' + h(tenKhoi(dxKhoi)) + '</b> trong kỳ này. Các đề xuất còn chờ của khối sẽ được ghi «Bỏ qua — giữ nguyên» và không nhắc lại trong 2 kỳ.</p>' +
                    '<label class="tvq-form"><span>Ghi chú (không bắt buộc)</span><textarea class="form-control" rows="2" maxlength="1000"></textarea></label></div>');
                hop("Đã rà soát kỳ này", $n, [{
                    ten: "Xác nhận", cls: "tvq-luu", f: function ($m) {
                        goi("rsdaras", { SoKhoi: +dxKhoi, GhiChu: $.trim($m.find("textarea").val()) || null }).done(function (r) {
                            if (!r || !r.IsSuccess) return baoLoi(r); baoOk("Đã ghi nhận rà soát."); $m.dong(); nap(); napDx();
                        });
                    }
                }]);
            });
            $v.on("change", "[data-m=SoKhoi]", function () { var $ma = $(this).closest(".tvq-dx").find("[data-m=Ma]"); if (!$ma.data("tay")) $ma.val(goiYMa(this.value)); });
            $v.on("input", "[data-m=Ma]", function () { $(this).data("tay", 1); });
        }

        /* ---------- Rà soát & phụ trách: tình trạng từng khối, người phụ trách, cơ chế tự động, đơn giá OT ---------- */
        var ptGoiY = {};
        function napTt() {
            var $v = $r.find("[data-v=tt]").html('<div class="tvq-rong">Đang tải…</div>');
            $.when(goi("rstt", {}), goi("rspt", {})).done(function (a, b) {
                var r = a[0], r2 = b[0]; if (!r || !r.IsSuccess) { $v.empty(); return baoLoi(r); }
                var kh = r.Data[0] || [], c = (r.Data[1] && r.Data[1][0]) || {}, ptd = (r2 && r2.IsSuccess && r2.Data[0]) || [];
                var cfg = {}, job = {}, ot = {};
                try { cfg = JSON.parse(c.CauHinh || "{}") || {}; } catch (e) { }
                try { job = JSON.parse(c.TrangThaiJob || "{}") || {}; } catch (e) { }
                try { ot = JSON.parse(c.OtUocTinh || "{}") || {}; } catch (e) { }
                ptGoiY = {}; ptd.forEach(function (x) { ptGoiY[x.SoKhoi] = x; });
                var chuKy = +cfg.ChuKy || 3, leo = +cfg.NgayLeoThang || 14, hn = new Date(), tiep = new Date(hn.getFullYear(), hn.getMonth() + 1, 1);
                while (tiep.getMonth() % chuKy !== 0) tiep.setMonth(tiep.getMonth() + 1);
                var html = '<div class="tvq-tt-tom"><span><i class="fas fa-robot" aria-hidden="true"></i> Tự động: gán nhãn việc mới mỗi ngày · phân tích đề xuất mùng 1 hằng tháng · ' +
                    'nhắc người phụ trách cuối mỗi kỳ ' + chuKy + ' tháng (khối biến động mạnh / mẫu mới: nhắc ngay giữa kỳ; khối ổn định: không làm phiền).</span>' +
                    '<span>Phân tích gần nhất: <b>' + h(job.PhanTichLuc ? new Date(String(job.PhanTichLuc).replace(" ", "T")).toLocaleString("vi-VN") : "chưa chạy") + '</b> · Kỳ rà soát tới: <b>' + h(tiep.toLocaleDateString("vi-VN")) + '</b>' +
                    (cfg.Bat === 0 ? ' · <b class="tvq-do">đang tắt</b>' : '') + '</span>' +
                    (qt ? '<span class="tvq-nut"><button type="button" class="btn tvq-phantich"><i class="fas fa-sync" aria-hidden="true"></i> Phân tích ngay</button>' +
                        '<button type="button" class="btn tvq-ptgoiy"><i class="fas fa-magic" aria-hidden="true"></i> Áp dụng gợi ý người phụ trách</button></span>' : '') + '</div>';
                html += '<table class="table tvq-tb tvq-tttb"><thead><tr><th>Khối</th><th>Người phụ trách</th><th class="so">Đề xuất chờ</th><th>Rà soát gần nhất</th><th>Điều chỉnh gần nhất</th><th>Tình trạng</th>' + (qt ? '<th class="tvq-tt">Thao tác</th>' : '') + '</tr></thead><tbody>';
                kh.forEach(function (k) {
                    var g = ptGoiY[k.SoKhoi] || {}, quaHan = k.SoCanNhac > 0 && k.ChoTu && (hn - new Date(k.ChoTu)) / 864e5 > leo;
                    var tt = quaHan ? '<span class="tvq-the is-do">Quá ' + leo + ' ngày chưa xử lý</span>' : k.SoCho > 0 ? '<span class="tvq-the is-vang">' + k.SoCho + ' đề xuất chờ</span>' : '<span class="tvq-the is-xanh">Ổn định</span>';
                    html += '<tr><td>' + h(k.TenKhoi) + ' <small>(' + so(k.SoMau) + ' mẫu)</small></td>' +
                        '<td>' + (k.PhuTrach ? h(k.PhuTrach) : '<span class="tvq-mo">Chưa có — quản trị chung nhận nhắc</span>' + (g.GoiYHoTen ? '<br><small>Gợi ý: ' + h(g.GoiYHoTen) + ' (quản lý ' + so(g.GoiYSoNhanVien) + ' người)</small>' : '')) + '</td>' +
                        '<td class="so">' + (k.SoCho ? '<button type="button" class="btn btn-sm tvq-moDx" data-k="' + k.SoKhoi + '">' + so(k.SoCho) + '</button>' : '0') + '</td>' +
                        '<td>' + h(ngay(k.LanRaSoat)) + '</td><td>' + h(ngay(k.LanDieuChinh)) + '</td><td>' + tt + '</td>' +
                        (qt ? '<td class="tvq-tt"><button type="button" class="btn btn-sm tvq-ptsua" data-k="' + k.SoKhoi + '" title="Đổi người phụ trách"><i class="fas fa-user-edit" aria-hidden="true"></i></button></td>' : '') + '</tr>';
                });
                html += '</tbody></table>';
                if (c.SoChoChuaRoKhoi) html += '<p class="tvq-ghichu"><button type="button" class="btn btn-sm tvq-moDx" data-k="0">' + so(c.SoChoChuaRoKhoi) + '</button> đề xuất mẫu mới chưa rõ khối — quản trị chung xử lý.</p>';
                var dis = qt ? "" : " disabled";
                html += '<div class="tvq-the2"><h4><i class="fas fa-sliders-h" aria-hidden="true"></i> Cơ chế rà soát tự động</h4><div class="tvq-form tvq-ch">' +
                    '<label class="tvq-chk"><input type="checkbox" data-c="Bat"' + (cfg.Bat === 0 ? "" : " checked") + dis + '> Bật tự động phân tích &amp; nhắc</label>' +
                    '<label>Chu kỳ rà soát<select class="form-control" data-c="ChuKy"' + dis + '>' + [1, 3, 6].map(function (n) { return '<option value="' + n + '"' + (n === chuKy ? " selected" : "") + '>' + { 1: "Hằng tháng", 3: "Hằng quý", 6: "6 tháng" }[n] + '</option>'; }).join("") + '</select></label>' +
                    '<label>Đề xuất giờ chuẩn khi lệch quá (%)<input class="form-control" type="number" min="10" max="100" data-c="LechGio" value="' + h(cfg.LechGio || 30) + '"' + dis + '></label>' +
                    '<label>Số việc tối thiểu để đề xuất<input class="form-control" type="number" min="3" max="200" data-c="SoViecToiThieu" value="' + h(cfg.SoViecToiThieu || 10) + '"' + dis + '></label>' +
                    '<label>Cụm việc chưa khớp tối thiểu (mẫu mới)<input class="form-control" type="number" min="3" max="200" data-c="CumToiThieu" value="' + h(cfg.CumToiThieu || 5) + '"' + dis + '></label>' +
                    '<label>Gợi ý cờ ngoài giờ khi tỷ lệ việc có OT ≥ (%)<input class="form-control" type="number" min="10" max="100" data-c="TyLeOT" value="' + h(cfg.TyLeOT || 40) + '"' + dis + '></label>' +
                    '<label>Nhắc lại sau (ngày)<input class="form-control" type="number" min="1" max="60" data-c="NgayNhacLai" value="' + h(cfg.NgayNhacLai || 7) + '"' + dis + '></label>' +
                    '<label>Báo quản trị chung sau (ngày)<input class="form-control" type="number" min="2" max="90" data-c="NgayLeoThang" value="' + h(cfg.NgayLeoThang || 14) + '"' + dis + '></label>' +
                    '</div>' + (qt ? '<div class="tvq-nut"><button type="button" class="btn tvq-chluu"><i class="fas fa-save" aria-hidden="true"></i> Lưu cơ chế</button></div>' : '') + '</div>';
                html += '<div class="tvq-the2"><h4><i class="fas fa-business-time" aria-hidden="true"></i> Đơn giá ước tính tiền tăng ca (OT)</h4>' +
                    '<p class="tvq-ghichu">Dashboard công việc › «Của tôi» hiện «Ước tính tiền OT» = giờ OT đã khai × đơn giá này, để nhân viên tham khảo. Số chính thức vẫn tính ở Sổ lương.</p>' +
                    '<div class="tvq-form tvq-ch"><label>Đơn giá (đ/giờ)<input class="form-control" type="number" min="0" step="1000" data-ot="DonGia" value="' + h(ot.DonGia != null ? ot.DonGia : 80000) + '"' + dis + '></label>' +
                    '<span class="tvq-ghichu">' + (c.OtSuaLuc ? "Sửa lần cuối: " + h(c.OtSuaLuc) : "Chưa cấu hình — đang dùng mặc định 80.000 đ/giờ") + '</span></div>' +
                    (qt ? '<div class="tvq-nut"><button type="button" class="btn tvq-otluu"><i class="fas fa-save" aria-hidden="true"></i> Lưu đơn giá</button></div>' : '') + '</div>';
                var o3 = dsKhoi();
                html += '<div class="tvq-the2"><h4><i class="fas fa-history" aria-hidden="true"></i> Lịch sử thay đổi thư viện</h4>' +
                    '<div class="tvq-loc tvq-lsloc"><select class="form-control tvq-lskhoi" aria-label="Lọc khối"><option value="">Tất cả khối</option>' +
                    Object.keys(o3).sort(function (a, b) { return a - b; }).map(function (k) { return '<option value="' + k + '">' + h(o3[k]) + '</option>'; }).join("") + '</select>' +
                    '<input type="search" class="form-control tvq-lstim" placeholder="Tìm mã, tên, người sửa…" aria-label="Tìm trong lịch sử"></div>' +
                    '<p class="tvq-ghichu">Mỗi lần thêm mới / cập nhật / điều chỉnh (kể cả chấp nhận đề xuất tự động, đổi từ khoá, ngừng, phục hồi) lưu người thực hiện, thời điểm và tăng số phiên bản (v). Việc đã gắn mẫu giữ phiên bản lúc gắn.</p>' +
                    '<div class="tvq-lstv"><div class="tvq-rong">Đang tải…</div></div></div>';
                $v.html(html); napLstv();
            }).fail(function () { $v.empty(); baoLoi(null, "Không tải được tình trạng rà soát."); });
        }
        function napLstv() {
            var $v = $r.find("[data-v=tt]"), kh = $v.find(".tvq-lskhoi").val();
            goi("lstv", { SoKhoi: kh ? +kh : null, Tim: $.trim($v.find(".tvq-lstim").val() || "") || null }).done(function (r) {
                $v.find(".tvq-lstv").html(r && r.IsSuccess ? veLs((r.Data && r.Data[0]) || [], false, true) : '<div class="tvq-rong">Không tải được lịch sử.</div>');
            });
        }
        function moPhuTrach(k) {
            var g = ptGoiY[k] || {}, ds0 = []; try { ds0 = JSON.parse(g.PhuTrach || "[]") || []; } catch (e) { ds0 = []; }
            var chon = ds0.map(function (x) { return { Id: x.Id, HoTen: x.HoTen }; });
            var $n = $('<div><div class="tvq-ptchon"></div>' + (g.GoiYId ? '<p><button type="button" class="btn btn-sm tvq-ptgy">＋ Gợi ý: ' + h(g.GoiYHoTen) + '</button></p>' : '') +
                '<input type="search" class="form-control tvq-pttim" placeholder="Tìm người (tên, tài khoản)…" aria-label="Tìm người"><div class="tvq-ptkq"></div>' +
                '<p class="tvq-ghichu">Người phụ trách nhận chuông khi có đề xuất của khối, sửa được mẫu khối mình và xác nhận «Đã rà soát». Có thể chọn nhiều người.</p></div>');
            function ve() {
                $n.find(".tvq-ptchon").html(chon.length ? chon.map(function (x, i) { return '<span class="tvq-chip">' + h(x.HoTen) + ' <button type="button" class="tvq-ptbo" data-i="' + i + '" aria-label="Bỏ ' + h(x.HoTen) + '">✕</button></span>'; }).join("") : '<span class="tvq-mo">Chưa có người phụ trách</span>');
            }
            function them(x) { if (!chon.some(function (y) { return y.Id.toUpperCase() === String(x.Id).toUpperCase(); })) chon.push({ Id: x.Id, HoTen: x.HoTen }); ve(); }
            var tmr = null;
            $n.on("input", ".tvq-pttim", function () {
                var t = this.value; clearTimeout(tmr);
                tmr = setTimeout(function () {
                    if ($.trim(t).length < 2) { $n.find(".tvq-ptkq").empty(); return; }
                    goi("rsnguoi", { Tim: t }).done(function (r) {
                        var a = (r && r.IsSuccess && r.Data[0]) || [];
                        $n.find(".tvq-ptkq").html(a.length ? a.map(function (x) { return '<button type="button" class="tvq-ptmuc" data-id="' + h(x.Id) + '" data-ten="' + h(x.HoTen) + '">' + h(x.HoTen) + ' <small>' + h(x.UserName) + (x.PhongBan ? ' · ' + h(x.PhongBan) : '') + '</small></button>'; }).join("") : '<div class="tvq-rong">Không có dữ liệu</div>');
                    });
                }, 250);
            });
            $n.on("click", ".tvq-ptmuc", function () { them({ Id: $(this).data("id"), HoTen: $(this).data("ten") }); });
            $n.on("click", ".tvq-ptbo", function () { chon.splice(+$(this).data("i"), 1); ve(); });
            $n.on("click", ".tvq-ptgy", function () { them({ Id: g.GoiYId, HoTen: g.GoiYHoTen }); });
            ve();
            hop("Người phụ trách — " + tenKhoi(k), $n, [{
                ten: "Lưu", cls: "tvq-luu", f: function ($m) {
                    goi("rsptluu", { SoKhoi: +k, DanhSach: chon.map(function (x) { return x.Id; }) }).done(function (r) {
                        if (!r || !r.IsSuccess) return baoLoi(r); baoOk("Đã lưu người phụ trách."); $m.dong(); nap(); napTt();
                    });
                }
            }]);
        }
        function ganTt() {
            var $v = $r.find("[data-v=tt]");
            var tLs = null;
            $v.on("change", ".tvq-lskhoi", napLstv);
            $v.on("input", ".tvq-lstim", function () { clearTimeout(tLs); tLs = setTimeout(napLstv, 300); });
            $v.on("click", ".tvq-moDx", function () { dxKhoi = String($(this).data("k")); dxTT = "CHO"; moPhan("dx"); });
            $v.on("click", ".tvq-ptsua", function () { moPhuTrach($(this).data("k")); });
            $v.on("click", ".tvq-ptgoiy", function () {
                var can = Object.keys(ptGoiY).filter(function (k) { var g = ptGoiY[k]; return g.GoiYId && (!g.PhuTrach || g.PhuTrach === "[]"); });
                if (!can.length) return baoOk("Khối nào có gợi ý đều đã có người phụ trách.");
                if (!confirm("Đặt người phụ trách theo gợi ý cho " + can.length + " khối chưa có người:\n" + can.map(function (k) { return "• " + tenKhoi(k) + ": " + ptGoiY[k].GoiYHoTen; }).join("\n"))) return;
                $.when.apply($, can.map(function (k) { return goi("rsptluu", { SoKhoi: +k, DanhSach: [ptGoiY[k].GoiYId] }); }))
                    .always(function () { baoOk("Đã áp dụng gợi ý."); nap(); napTt(); });
            });
            $v.on("click", ".tvq-phantich", function () {
                var $b = $(this).prop("disabled", true);
                goi("rsphantich", {}).done(function (r) {
                    if (!r || !r.IsSuccess) return baoLoi(r);
                    baoOk("Đã phân tích: " + so(r.Data[0][0].SoDeXuatCho) + " đề xuất đang chờ."); nap(); napTt();
                }).always(function () { $b.prop("disabled", false); });
            });
            $v.on("click", ".tvq-chluu", function () {
                var c = {}; $v.find("[data-c]").each(function () { var k = this.getAttribute("data-c"); c[k] = this.type === "checkbox" ? (this.checked ? 1 : 0) : +this.value; });
                goi("rschluu", { CauHinh: c }).done(function (r) { if (!r || !r.IsSuccess) return baoLoi(r); baoOk("Đã lưu cơ chế rà soát."); napTt(); });
            });
            $v.on("click", ".tvq-otluu", function () {
                var v = +$v.find("[data-ot=DonGia]").val();
                goi("rsotluu", { DonGia: v }).done(function (r) { if (!r || !r.IsSuccess) return baoLoi(r); baoOk("Đã lưu đơn giá ước tính tiền OT."); napTt(); });
            });
        }
        /* ---------- 12/12 Đợt 2: Gán mã việc cũ — chọn mã cho việc còn mơ hồ (chỉ nhãn thống kê, không đổi giờ / sao / KPI) ---------- */
        var gm = { loai: "C2", khoi: "", tim: "", trang: 1, tong: 0, co: 50, lastLo: null, hen: null };
        var TEN_LOP = { C2: "cần chọn mã", C1: "nhiều mã cùng khối", CN: "tách theo phòng ban", D: "ngoài bộ chuẩn", B: "khớp chắc", N: "nhãn thống kê", A: "người đã chọn", XN: "đã xác nhận giữ" };
        function tenMa(ma) { if (ma === "KHAC-00") return "Việc khác ngoài bộ chuẩn"; var m = ds.filter(function (x) { return x.Ma === ma; })[0]; return m ? m.TenGoi : ""; }
        function maDuocChon() { return ds.filter(function (x) { return x.IsActived && !x.ChiNhan && (qt || pt.indexOf(soKhoi(x.Khoi)) >= 0); }); }
        function napGm(lamMoi) {
            var $v = $r.find("[data-v=gm]");
            if (!$v.children().length) {
                var o = dsKhoi(), opt = '<option value="">' + (qt ? "Tất cả khối" : "Các khối tôi phụ trách") + '</option>' + Object.keys(o).sort(function (a, b) { return a - b; })
                    .filter(function (k) { return qt || pt.indexOf(+k) >= 0; }).map(function (k) { return '<option value="' + k + '">' + h(o[k]) + '</option>'; }).join("");
                $v.html('<div class="tvq-gmtt"></div><div class="tvq-gmbao" hidden></div>' +
                    '<div class="tvq-dau"><div class="tvq-loc"><select class="form-control tvq-gmkhoi" aria-label="Lọc khối">' + opt + '</select>' +
                    '<input type="search" class="form-control tvq-gmtim" placeholder="Tìm tên công việc / mã…" aria-label="Tìm công việc"></div>' +
                    '<div class="tvq-nut"><button type="button" class="btn tvq-gmgiu" disabled><i class="fas fa-check-double" aria-hidden="true"></i> Giữ mã gợi ý (<b>0</b>)</button>' +
                    '<button type="button" class="btn tvq-gmhoan" hidden><i class="fas fa-undo" aria-hidden="true"></i> Hoàn tác lần vừa chọn</button>' +
                    '<button type="button" class="btn tvq-gmlo"><i class="fas fa-history" aria-hidden="true"></i> Các lần chọn</button>' +
                    (qt ? '<button type="button" class="btn tvq-gmluat"><i class="fas fa-magic" aria-hidden="true"></i> Áp dụng luật mới cho việc cũ</button>' : '') + '</div></div>' +
                    '<p class="tvq-ghichu">Hệ thống đã <b>tự gán mã khớp nhất</b> cho việc cũ; việc khớp nhiều khối thì ưu tiên khối của phòng ban người làm. ' +
                    'Ở đây chỉ cần xem các việc còn mơ hồ: bấm mã đúng (lưu ngay), «Giữ» nếu mã đang gợi ý đã đúng, «Việc khác» nếu không thuộc đầu việc chuẩn nào. ' +
                    'Đây chỉ là nhãn thống kê — <b>không</b> đổi giờ công, giờ duyệt, sao hay điểm KPI; hoàn tác / phục hồi được theo từng lần chọn.</p>' +
                    '<div class="tvq-gmds"></div><div class="tvq-gmtrang"></div>');
            }
            taiTkGm(); taiDsGm(lamMoi);
        }
        function taiTkGm() {
            goi("gmtk", {}).done(function (r) {
                if (!r || !r.IsSuccess) return baoLoi(r);
                var dem = {}; ((r.Data && r.Data[0]) || []).forEach(function (x) { dem[x.Lop] = x.SoViec; });
                var cx = (r.Data && r.Data[2] && r.Data[2][0]) || {}, $v = $r.find("[data-v=gm]");
                $r.find(".tvq-gmdem").prop("hidden", !dem.C2).text(dem.C2 || "");
                var the = function (lop, icon, muc) {
                    return { so: dem[lop] || 0, nhan: TEN_LOP[lop], icon: icon, muc: gm.loai === lop ? "warn" : (muc || ""), anKhi0: lop !== "C2",
                        title: "Xem danh sách «" + TEN_LOP[lop] + "»", onClick: function () { gm.loai = lop; gm.trang = 1; taiTkGm(); taiDsGm(); } };
                };
                var ds0 = [the("C2", "question-circle"), the("C1", "layer-group"), the("CN", "sitemap")];
                if (qt) ds0.push(the("D", "folder-open"));
                ds0.push(the("B", "check", "ok"), { so: (dem.A || 0) + (dem.XN || 0), nhan: "người đã chọn / xác nhận", icon: "user-check", anKhi0: false }, { so: dem.N || 0, nhan: "nhãn thống kê (nghỉ / gộp)", icon: "tag" });
                if (w.SBTomTat) w.SBTomTat.ve($v.find(".tvq-gmtt")[0], ds0, { sau: false });
                $v.find(".tvq-gmbao").prop("hidden", !(qt && cx.ChuaPhanLoai)).html(cx.ChuaPhanLoai ? '<i class="fas fa-info-circle" aria-hidden="true"></i> Còn <b>' + so(cx.ChuaPhanLoai) +
                    '</b> việc gán nhãn trước Đợt 2 chưa được phân loại theo luật mới — bấm «Áp dụng luật mới cho việc cũ» (chạy thử trước, phục hồi được theo lô).' : "");
            });
        }
        function taiDsGm(giuTrang) {
            var $v = $r.find("[data-v=gm]"), $d = $v.find(".tvq-gmds");
            if (!giuTrang) $d.html('<div class="tvq-rong">Đang tải…</div>');
            goi("gmds", { Loai: gm.loai, SoKhoi: gm.khoi || null, Tim: gm.tim || null, Trang: gm.trang, CoTrang: gm.co }).done(function (r) {
                if (!r || !r.IsSuccess) { $d.html('<div class="tvq-rong">Không tải được danh sách.</div>'); return baoLoi(r); }
                var rows = (r.Data && r.Data[0]) || [], t = (r.Data && r.Data[1] && r.Data[1][0]) || {};
                gm.tong = t.Tong || 0; veDsGm(rows);
            }).fail(function () { $d.html('<div class="tvq-rong">Không tải được danh sách.</div>'); });
        }
        function veDsGm(rows) {
            var $v = $r.find("[data-v=gm]"), $d = $v.find(".tvq-gmds");
            $v.find(".tvq-gmgiu").prop("disabled", true).find("b").text("0");
            if (!rows.length) {
                $d.html('<div class="tvq-rong">Không có dữ liệu' + (gm.loai === "C2" && !gm.tim ? ' — không còn việc nào cần chọn mã.' : '') + '</div>'); $v.find(".tvq-gmtrang").empty(); return;
            }
            var khac = maDuocChon(), optKhac = '<option value="">Mã khác…</option>', k0 = null;
            khac.forEach(function (m) { if (m.Khoi !== k0) { if (k0 !== null) optKhac += '</optgroup>'; k0 = m.Khoi; optKhac += '<optgroup label="' + h(m.Khoi) + '">'; } optKhac += '<option value="' + h(m.Ma) + '">' + h(m.Ma + " · " + m.TenGoi) + '</option>'; });
            if (k0 !== null) optKhac += '</optgroup>';
            var html = '<table class="table tvq-tb tvq-gmtb"><thead><tr><th class="tvq-gmchk"><input type="checkbox" class="tvq-gmall" aria-label="Chọn tất cả việc có mã gợi ý"></th>' +
                '<th>Công việc</th><th>Mã đang gợi ý</th><th>Chọn mã đúng</th></tr></thead><tbody>';
            rows.forEach(function (x) {
                var goiY = String(x.GoiY || "").split(",").filter(Boolean), phu = [x.NguoiThucHien || x.UserName, x.PhongBan, x.TenDuAn].filter(Boolean).map(h).join(" · ");
                var nut = goiY.map(function (ma) {
                    return '<button type="button" class="btn btn-sm tvq-gmma' + (ma === x.MaHienTai ? ' is-on' : '') + '" data-ma="' + h(ma) + '" title="' + h(tenMa(ma)) + '">' + h(ma) + '</button>';
                }).join("");
                html += '<tr data-id="' + h(x.Id) + '"><td class="tvq-gmchk">' + (x.MaHienTai ? '<input type="checkbox" class="tvq-gmc" aria-label="Chọn việc này">' : '') + '</td>' +
                    '<td class="tvq-gmten"><b>' + h(x.TenCongViec) + '</b><div class="tvq-gmphu">' + phu + (phu ? ' · ' : '') + h(ngay(x.NgayTao)) + (x.SoGio ? ' · ' + so(x.SoGio) + ' giờ' : '') + '</div></td>' +
                    '<td class="tvq-gmhien">' + (x.MaHienTai ? '<b class="tvq-ma">' + h(x.MaHienTai) + '</b><small>' + h(tenMa(x.MaHienTai)) + '</small>' : '<span class="tvq-gmchua">Chưa khớp mã nào</span>') + '</td>' +
                    '<td class="tvq-gmnut"><div>' + nut + (x.MaHienTai ? '<button type="button" class="btn btn-sm tvq-gmma tvq-gmgiu1" data-ma="GIU" title="Mã đang gợi ý đã đúng"><i class="fas fa-check" aria-hidden="true"></i> Giữ</button>' : '') +
                    (qt || x.MaHienTai ? '<button type="button" class="btn btn-sm tvq-gmma" data-ma="KHAC-00" title="Không thuộc đầu việc chuẩn nào (vẫn tính giờ)">Việc khác</button>' : '') +
                    '<select class="form-control tvq-gmkhac" aria-label="Chọn mã khác">' + optKhac + '</select></div></td></tr>';
            });
            $d.html(html + '</tbody></table>');
            var soTrang = Math.max(1, Math.ceil(gm.tong / gm.co));
            $v.find(".tvq-gmtrang").html('<span>' + so(gm.tong) + ' việc «' + h(TEN_LOP[gm.loai] || gm.loai) + '»' + (soTrang > 1 ? ' · trang ' + gm.trang + ' / ' + soTrang : '') + '</span>' +
                (soTrang > 1 ? '<button type="button" class="btn btn-sm tvq-gmtr" data-d="-1"' + (gm.trang <= 1 ? ' disabled' : '') + ' aria-label="Trang trước"><i class="fas fa-chevron-left" aria-hidden="true"></i></button>' +
                    '<button type="button" class="btn btn-sm tvq-gmtr" data-d="1"' + (gm.trang >= soTrang ? ' disabled' : '') + ' aria-label="Trang sau"><i class="fas fa-chevron-right" aria-hidden="true"></i></button>' : ''));
        }
        function chonGm(danhSach, $nut) {
            if (!danhSach.length) return;
            if ($nut) $nut.prop("disabled", true);
            goi("gmchon", { DanhSach: danhSach }).done(function (r) {
                if (!r || !r.IsSuccess) return baoLoi(r);
                var kq = (r.Data && r.Data[0] && r.Data[0][0]) || {}, $v = $r.find("[data-v=gm]");
                gm.lastLo = kq.Lo || gm.lastLo; $v.find(".tvq-gmhoan").prop("hidden", !gm.lastLo);
                baoOk("Đã lưu " + so(kq.SoGhi) + " việc.");
                danhSach.forEach(function (x) { $v.find('tr[data-id="' + x.Id + '"]').remove(); });
                gm.tong = Math.max(0, gm.tong - danhSach.length);
                clearTimeout(gm.hen); gm.hen = setTimeout(function () { taiTkGm(); if (!$v.find(".tvq-gmtb tbody tr").length) taiDsGm(); else capNhatChon(); }, 300);
            }).fail(function () { baoLoi(null); }).always(function () { if ($nut) $nut.prop("disabled", false); });
        }
        function capNhatChon() {
            var $v = $r.find("[data-v=gm]"), n = $v.find(".tvq-gmc:checked").length;
            $v.find(".tvq-gmgiu").prop("disabled", !n).find("b").text(n);
        }
        function xemLoGm() {
            var $n = $('<div class="tvq-ls"><div class="tvq-rong">Đang tải…</div></div>'), $h = hop("Các lần chọn mã việc cũ", $n, []);
            function nap1() {
                goi("gmlo", {}).done(function (r) {
                    if (!r || !r.IsSuccess) return baoLoi(r);
                    var lo = (r.Data && r.Data[0]) || [];
                    $n.html(!lo.length ? '<div class="tvq-rong">Không có dữ liệu</div>' : '<ul class="tvq-lo">' + lo.map(function (x) {
                        return '<li>' + h(ngayGio(x.Ngay)) + ' · ' + h(x.Nguoi) + ' · ' + so(x.SoViec) + ' việc' + (x.SoGiu ? ' (giữ ' + so(x.SoGiu) + ')' : '') +
                            (x.DaPhucHoi ? ' · <em>đã phục hồi</em>' : x.ConPhucHoi ? ' <button type="button" class="btn btn-sm tvq-gmph" data-lo="' + h(x.Lo) + '">↩ Phục hồi (' + so(x.ConPhucHoi) + ')</button>' : '') + '</li>';
                    }).join("") + '</ul>');
                });
            }
            $n.on("click", ".tvq-gmph", function () {
                if (!confirm("Đưa các việc của lần chọn này về mã như trước? (việc đã đổi tiếp sau lần đó giữ nguyên)")) return;
                goi("gmphuchoi", { Lo: $(this).data("lo") }).done(function (r2) { if (!r2 || !r2.IsSuccess) return baoLoi(r2); baoOk("Đã phục hồi " + so(r2.Data[0][0].SoPhucHoi) + " việc."); nap1(); napGm(true); });
            });
            nap1();
        }
        function ganGm() {
            var $v = $r.find("[data-v=gm]");
            $v.on("change", ".tvq-gmkhoi", function () { gm.khoi = this.value; gm.trang = 1; taiDsGm(); });
            $v.on("input", ".tvq-gmtim", function () { var t = this.value; clearTimeout(gm.henTim); gm.henTim = setTimeout(function () { gm.tim = t.trim(); gm.trang = 1; taiDsGm(); }, 350); });
            $v.on("click", ".tvq-gmtr", function () { gm.trang += +$(this).data("d"); taiDsGm(); });
            $v.on("click", ".tvq-gmma", function () { var $b = $(this); chonGm([{ Id: $b.closest("tr").data("id"), Ma: $b.data("ma") }], $b); });
            $v.on("change", ".tvq-gmkhac", function () { if (!this.value) return; chonGm([{ Id: $(this).closest("tr").data("id"), Ma: this.value }], $(this)); });
            $v.on("change", ".tvq-gmall", function () { $v.find(".tvq-gmc").prop("checked", this.checked); capNhatChon(); });
            $v.on("change", ".tvq-gmc", capNhatChon);
            $v.on("click", ".tvq-gmgiu", function () {
                var ids = $v.find(".tvq-gmc:checked").map(function () { return { Id: $(this).closest("tr").data("id"), Ma: "GIU" }; }).get();
                if (ids.length && confirm("Giữ mã đang gợi ý cho " + ids.length + " việc đã chọn?")) chonGm(ids, $(this));
            });
            $v.on("click", ".tvq-gmhoan", function () {
                if (!gm.lastLo || !confirm("Hoàn tác lần chọn vừa rồi?")) return;
                goi("gmphuchoi", { Lo: gm.lastLo }).done(function (r) { if (!r || !r.IsSuccess) return baoLoi(r); baoOk("Đã hoàn tác " + so(r.Data[0][0].SoPhucHoi) + " việc."); gm.lastLo = null; $v.find(".tvq-gmhoan").prop("hidden", true); napGm(); });
            });
            $v.on("click", ".tvq-gmlo", xemLoGm);
            $v.on("click", ".tvq-gmluat", function () { ganNhan({ ghiDe: true }); });
        }
        $r.on("input", ".tvq-tim", function () { tim = this.value; ve(); });
        $r.on("change", ".tvq-khoi", function () { khoi = this.value; ve(); });
        $r.on("change", ".tvq-tatca input", function () { tatCa = this.checked; nap(); });
        $r.on("click", ".tvq-them", function () { moForm(null); });
        $r.on("click", ".tvq-sua", function () { var id = $(this).data("id"); moForm(ds.filter(function (x) { return x.Id === id; })[0]); });
        $r.on("click", ".tvq-bat", function () {
            var l = $(this).data("l"); if (l === "ngung" && !confirm("Ngừng áp dụng mẫu này? Việc cũ vẫn giữ mã.")) return;
            goi(l, { Id: $(this).data("id") }).done(function (r) { if (!r || !r.IsSuccess) return baoLoi(r); nap(); });
        });
        $r.on("click", ".tvq-gan", ganNhan);
        $r.on("click", ".tvq-tk", thongKe);
        $r.on("click", ".tvq-p", function () { moPhan($(this).data("p")); });
        $r.on("click", ".tvq-lsm", function () { var id = +$(this).data("id"); xemLs(ds.filter(function (x) { return x.Id === id; })[0]); });
        ganDx(); ganTt(); ganGm();
        nap().always(function () { moPhan(phan); });
    }

    w.SBThuVienCv = { boChon: boChon, chipSua: chipSua, quanTri: quanTri };
})(window, window.jQuery);
