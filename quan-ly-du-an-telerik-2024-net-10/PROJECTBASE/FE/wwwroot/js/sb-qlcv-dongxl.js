/* 02/12/2026 — XỬ LÝ CÔNG VIỆC NGAY TRÊN DANH SÁCH (Phân việc) — kiểu Jira / ClickUp / Base / Odoo, không mở popup.
   1) Nút «Duyệt» ngay trên dòng cho việc MỚI chưa xác nhận khi bạn là người được chuyển xử lý (AssignTo) và khác người thực hiện
      → /QuanLyCongViec/DuyetMoi (sp_QCV_DUYET_Moi kiểm quyền lần cuối, ghi lịch sử như popup).
   2) Mở rộng dòng (▸ đầu dòng hoặc phím E): khung xử lý tại chỗ
      • Thông tin: lấy NGAY từ dòng (không gọi thêm)
      • Quyền + bình luận: 1 lần /QuanLyCongViec/XlChiTiet (sp_QCV_XL_ChiTiet_Quyen: CoSua / CoChuyen / CoGhiGio)
      • Việc con: /QuanLyCongViec/GetListChiTiet — tick hoàn thành tự lưu (CapNhatTruongViecCon)
      • Thao tác theo trạng thái + quyền: Duyệt việc mới · Duyệt hoàn thành / Trả lại · Dời hạn · Đổi người thực hiện · Chuyển đến ·
        Ghi giờ · Ưu tiên · Bình luận (kèm nhắc tên) · Mở đầy đủ (popup)
   Mọi thao tác đi qua API có sẵn (máy chủ kiểm quyền). Xong → tải lại danh sách và MỞ LẠI đúng dòng đang xử lý. */
(function ($, w) {
    "use strict";
    if (!$ || w.SBDongXL) return;
    var LUOI = "#gridData", moLai = null;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function d(v) { if (!v) return null; var x = v instanceof Date ? v : new Date(v); return isNaN(x) ? null : x; }
    function ngay(v, nam) { var x = d(v); return x ? ("0" + x.getDate()).slice(-2) + "/" + ("0" + (x.getMonth() + 1)).slice(-2) + (nam ? "/" + x.getFullYear() : "") : ""; }
    function iso(x) { x = d(x); return x ? x.getFullYear() + "-" + ("0" + (x.getMonth() + 1)).slice(-2) + "-" + ("0" + x.getDate()).slice(-2) : ""; }
    function la(a, b) { return !!a && !!b && String(a).toLowerCase() === String(b).toLowerCase(); }
    function toi() { return w.__myId || ""; }
    function luoi() { return $(LUOI).data("kendoGrid"); }
    function bao(ok, m) { var f = ok ? w.showSuccessNotify : w.showErrorNotify; if (typeof f === "function") f(m); }
    function gui(url, data) { return $.ajax({ url: url, type: "POST", data: data, dataType: "json", global: false }).then(function (r) { if (r && r.IsSuccess) return r; return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); }, function () { return $.Deferred().reject("Mất kết nối.").promise(); }); }
    w.SBTuLuu = w.SBTuLuu || { ghi: function (ids, truong, giaTri) { return $.ajax({ url: "/QuanLyCongViec/CapNhatTruongViecCon", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify({ Ids: ids, Truong: truong, GiaTri: giaTri == null ? null : String(giaTri) }) }); } };

    /* ---------- quy tắc hiển thị (máy chủ vẫn kiểm lại) ---------- */
    /* NGUYÊN TẮC (người dùng 02/12): CHỈ người đang được chuyển xử lý (AssignTo) mới thao tác — khớp tab «Việc đến» của truy vấn danh sách
       (sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V3: AssignTo = tôi, chưa hoàn thành). Người khác: chỉ xem + bình luận.
       CoQuyenDuyet: BE điền từ fn_QCV_CoQuyenDuyet (sp_QCV_CoQuyenDuyet_TheoDs) — chưa deploy BE (undefined) thì bỏ qua điều kiện này. */
    function laAssign(x) { return !!x && la(x.AssignTo, toi()) && Number(x.TrangThaiId) !== 6; }
    function quyenDuyet(x) { return x.CoQuyenDuyet === undefined || x.CoQuyenDuyet === null || x.CoQuyenDuyet === true; }
    /* 03/12/2026: XÁC NHẬN NHANH việc chờ xác nhận — máy chủ báo SanSangXacNhan (sp_QCV_CoQuyenDuyet_TheoDs.SanSangXN, cùng điều kiện sp_QCV_DUYET_Moi):
       như nút «Phê duyệt» của popup — người có quyền duyệt việc này (khác NTH); ceo toàn quyền. BE chưa deploy (undefined) → quy tắc cũ AssignTo = tôi. */
    function coDuyetMoi(x) {
        if (!x || x.IsXacNhan || Number(x.TrangThaiId) === 6 || !x.NguoiThucHienId) return false;
        if (x.SanSangXacNhan === true || x.SanSangXacNhan === false) return x.SanSangXacNhan;
        return laAssign(x) && !la(x.NguoiThucHienId, toi()) && quyenDuyet(x);
    }
    function coDuyetHT(x) { return laAssign(x) && x.IsXacNhan && !la(x.NguoiThucHienId, toi()) && (Number(x.TrangThaiId) === 4 || Number(x.TrangThaiId) === 5) && quyenDuyet(x); }

    /* ---------- 03/12: sửa nhanh Hạn / Người thực hiện / Chuyển đến trên dòng (như thanh nhanh PopupDetail) ---------- */
    function isoNgay(v) { var t = v ? d(v) : null; if (!t || isNaN(t)) return ""; return t.getFullYear() + "-" + ("0" + (t.getMonth() + 1)).slice(-2) + "-" + ("0" + t.getDate()).slice(-2); }
    var NGUOI = null;
    function dsNguoi() { return NGUOI ? $.Deferred().resolve(NGUOI).promise() : $.getJSON("/TaiKhoan/GetList_Combobox").then(function (l) { var ds = (l || []).map(function (u) { return { id: u.Value || u.value, ten: u.Text || u.text }; }).filter(function (u) { return u.id; }); if (ds.length) NGUOI = ds; return ds; }); }
    $(document).on("focus mousedown", LUOI + " select[data-qx-sn]", function () {
        var $s = $(this); if ($s.data("napDs")) return; $s.data("napDs", 1);
        dsNguoi().done(function (l) { if (!l.length) { $s.removeData("napDs"); return; } var cu = String($s.val() || "").toLowerCase(); $s.append(l.filter(function (u) { return String(u.id).toLowerCase() !== cu; }).map(function (u) { return "<option value='" + E(u.id) + "'>" + E(u.ten) + "</option>"; }).join("")); });
    });
    $(document).on("change", LUOI + " [data-qx-sn]", function () {
        var $i = $(this), k = $i.attr("data-qx-sn"), id = $i.closest(".qx").attr("data-id"), g = luoi(), x = g && $.grep(g.dataSource.data(), function (r) { return la(r.Id, id); })[0]; if (!x) return;
        var v = $i.val(), dl = { congViecId: x.Id }, hoi = "";
        if (k === "han") { if (!v || v === isoNgay(x.DuKienDenNgay)) return; dl.denNgay = v; }
        else { var ten = $i.find("option:selected").text(); if (!v) return;
            if (k === "nth") { if (la(v, x.NguoiThucHienId)) return; dl.nguoiThucHienId = v; hoi = "Đổi người thực hiện «" + (x.TenCongViec || "") + "» sang " + ten + "?"; }
            else { if (la(v, x.AssignTo)) return; dl.assignTo = v; hoi = "Chuyển xử lý «" + (x.TenCongViec || "") + "» đến " + ten + "?\nSau khi chuyển, chỉ người đó thao tác trên dòng."; }
            if (!w.confirm(hoi)) { $i.val(k === "nth" ? (x.NguoiThucHienId || "") : (x.AssignTo || "")); return; } }
        $i.prop("disabled", true);
        gui("/QuanLyCongViec/XlCapNhat", dl).done(function (r) { bao(true, "Đã cập nhật: " + ((r.Data && r.Data.ThongBao) || (x.TenCongViec || ""))); taiLai(k === "as" ? null : x.Id); })
            .fail(function (m) { bao(false, m); $i.prop("disabled", false).val(k === "han" ? isoNgay(x.DuKienDenNgay) : k === "nth" ? (x.NguoiThucHienId || "") : (x.AssignTo || "")); });
    });

    /* ---------- tải lại danh sách, mở lại đúng dòng ---------- */
    // 10/12/2026 hiệu ứng vi mô: nút vừa xử lý xong → dấu ✓ nảy + xanh ngọc (~280ms) rồi mới tải lại lưới
    function tickXong($b) {
        if (!w.SBHieuUng || !$b || !$b.length) return taiLai(null);
        $b.html("<i class='fas fa-check' aria-hidden='true'></i>");
        w.SBHieuUng.tick($b.find("i")[0]).then(function () { taiLai(null); });
    }
    function taiLai(id) {
        moLai = id || null;
        if (typeof w.refreshGrid === "function") w.refreshGrid(); else { var g = luoi(); if (g) g.dataSource.read(); }
        if (typeof w.wmTaiSoDem === "function") try { w.wmTaiSoDem(); } catch (e) { }
    }

    /* ---------- 1) nút Duyệt trên dòng ---------- */
    function ganNutDong() {
        var g = luoi(); if (!g) return;
        g.tbody.children("tr.k-master-row, tr[data-uid]").each(function () {
            var x = g.dataItem(this); if (!x) return;
            var $grp = $(this).find("td.wm-cot-thaotac .btn-group").first(); if (!$grp.length || $grp.find(".qx-duyet, .qx-duyetht").length) return;
            // 02/12/2026: Duyệt hoàn thành nhanh — chỉ khi máy chủ báo đủ điều kiện (SanSangDuyetHT: AssignTo = tôi, có quyền duyệt, chi tiết xong hết, kiểm thử đạt)
            if (x.SanSangDuyetHT === true && Number(x.TrangThaiId) !== 6) {
                // 03/12: GIỮ nút xử lý cũ (mở popup) — nút nhanh chỉ thêm vào trước
                $grp.prepend("<button type='button' class='btn btn-primary qx-duyetht' title='Duyệt hoàn thành ngay (đủ điều kiện: chi tiết xong, kiểm thử đạt)' aria-label='Duyệt hoàn thành'><i class='fas fa-user-check'></i></button>");
                return;
            }
            if (coDuyetMoi(x)) {
                // nút ✓ cũ «Duyệt công việc» (mở popup) thay bằng nút duyệt ngay — popup vẫn mở được bằng «Mở đầy đủ» / Enter
                // 03/12: GIỮ nút xử lý cũ (mở popup) — nút nhanh chỉ thêm vào trước
                $grp.prepend("<button type='button' class='btn btn-success qx-duyet' title='Xác nhận nhanh việc chờ xác nhận (không mở popup)' aria-label='Xác nhận nhanh'><i class='fas fa-check-double'></i></button>");
            }
        });
        noiCotThaoTac(g);
    }
    /* 03/12: thêm nút nhanh mà vẫn giữ nút cũ → nới cột Thao tác cho đủ chỗ (không tràn, vẫn cách mép phải 13px) */
    function noiCotThaoTac(g) {
        var $th = g.thead.find("th.wm-cot-thaotac").first(); if (!$th.length) return;
        var i = $th.parent().children().filter(function () { return this.style.display !== "none"; }).index($th), can = 0;   // cột ẩn không có <col>
        g.tbody.find("td.wm-cot-thaotac .btn-group").each(function () {
            var r = 0; $(this).children(":visible").each(function () { r += $(this).outerWidth(true); });
            var td = this.parentNode, cs = getComputedStyle(td);
            can = Math.max(can, Math.max(r, this.scrollWidth, this.offsetWidth) + parseFloat(cs.paddingLeft) + parseFloat(cs.paddingRight) + 2);
        });
        can = Math.ceil(can); if (!can) return;
        var $cols = g.thead.closest("table").find("colgroup col").eq(i).add(g.tbody.closest("table").find("colgroup col").eq(i));
        var cu = parseFloat($cols.first().css("width")) || $th.outerWidth();
        if (can > cu) $cols.css("width", can + "px");
    }
    $(document).on("click.qx", LUOI + " .qx-duyet", function (e) {
        e.preventDefault(); e.stopPropagation();
        var g = luoi(), x = g && g.dataItem($(this).closest("tr")), $b = $(this); if (!x) return;
        // 03/12/2026: hỏi xác nhận trước khi thực hiện (như nút Duyệt hoàn thành nhanh)
        var nth = x.TenNguoiThucHien || x.HoTenNguoiThucHien || x.NguoiThucHien || "";
        if (!w.confirm("Xác nhận công việc «" + (x.TenCongViec || "") + "»?" + (nth ? "\nNgười thực hiện: " + nth : "") + "\nViệc chuyển sang Đã phân công và giao cho người thực hiện.")) return;
        $b.prop("disabled", true).html("<i class='fas fa-spinner fa-spin'></i>");
        gui("/QuanLyCongViec/DuyetMoi", { congViecId: x.Id }).done(function () { bao(true, "Đã xác nhận: " + (x.TenCongViec || "")); tickXong($b); })
            .fail(function (m) { bao(false, m); $b.prop("disabled", false).html("<i class='fas fa-check-double'></i>"); });
    });

    // 11/12/2026: hộp «Xác nhận duyệt hoàn thành» dùng chung (sb-qlcv-vitri-duyet.js, nạp khi cần) — hỏi lại + sửa ngày hoàn thành
    function xacNhanHT(items, tiep, huy) {
        function mo() { if (w.sbXacNhanHT) return w.sbXacNhanHT(items, tiep, huy); if (w.confirm("Duyệt hoàn thành " + items.length + " công việc?")) tiep({}); else if (huy) huy(); }
        if (w.sbXacNhanHT) return mo();
        $.ajax({ url: "/js/sb-qlcv-vitri-duyet.js?v=1112ng", dataType: "script", cache: true }).always(mo);
    }
    $(document).on("click.qx", LUOI + " .qx-duyetht", function (e) {
        e.preventDefault(); e.stopPropagation();
        var g = luoi(), x = g && g.dataItem($(this).closest("tr")), $b = $(this); if (!x) return;
        xacNhanHT([x], function (kq) {   // 11/12/2026: thay hộp confirm — giờ duyệt vẫn ghi tự động như nút Duyệt nhanh
        $b.prop("disabled", true).html("<i class='fas fa-spinner fa-spin'></i>");
        gui("/QuanLyCongViec/DuyetHtNhanh", { congViecId: x.Id, ngayHT: kq[x.Id] || "" }).done(function () { bao(true, "Đã duyệt hoàn thành: " + (x.TenCongViec || "")); tickXong($b); })
            .fail(function (m) { bao(false, m); $b.prop("disabled", false).html("<i class='fas fa-user-check'></i>"); });
        });
    });

    /* ---------- 2) khung xử lý khi mở rộng dòng ---------- */
    function nut(a, i, t, lop) { return "<button type='button' class='qx-nut" + (lop ? " " + lop : "") + "' data-qx='" + a + "'><i class='" + i + "'></i>" + t + "</button>"; }
    function veKhung($o, x) {
        var tre = x.DuKienDenNgay && Number(x.TrangThaiId) !== 6 && d(x.DuKienDenNgay) < new Date(new Date().toDateString());
        var td = Math.max(0, Math.min(100, Number(x.TienDo) || 0));
        /* 02/12: «Duyệt việc mới» và «Duyệt hoàn thành» chỉ ở CỘT THAO TÁC của dòng chính (người dùng chốt); trong khung chỉ còn «Trả lại» */
        var dau = (coDuyetHT(x) ? nut("tralai", "fas fa-undo", "Trả lại") : "") +
            /* 02/12: bỏ nút «Trình duyệt» (người dùng chốt) — trình duyệt làm trong PopupDetail («Mở») */
            "<span class='qx-quyen'></span>";
        /* góc phải hàng thông tin: nhãn khoá (nếu chỉ xem) + Tệp + Mở đầy đủ — nút nhỏ, gọn */
        var phai = "<span class='qx-khoa' hidden></span>" +
            "<button type='button' class='qx-nho' data-sb-tep='VIEC' data-id='" + E(x.Id) + "' data-ten='" + E(x.TenCongViec) + "' title='Tệp đính kèm / minh chứng'><i class='fas fa-paperclip'></i>Tệp" + (Number(x.CountFiles) ? " " + Number(x.CountFiles) : "") + "</button>" +
            "<button type='button' class='qx-nho' data-qx='mo' title='Mở đầy đủ (PopupDetail)'><i class='fas fa-external-link-alt'></i>Mở</button>";
        /* bố cục (02/12): 1) thanh bước + chỉ số gọn  2) thanh thao tác  3) hai cột — trái: Việc con, Kiểm thử (làm việc); phải: Tệp, Bình luận (tham khảo).
           Bỏ khối «Thông tin» vì trùng các cột trên dòng (người thực hiện, kiểm tra…). */
        var chip = function (i, nd, lop, tt) { return "<span class='qx-chip" + (lop ? " " + lop : "") + "'" + (tt ? " title='" + E(tt) + "'" : "") + "><i class='" + i + "'></i>" + nd + "</span>"; };
        var meta = (x.BlockedFlag ? "<b class='qx-the is-do'>Bị dừng</b>" : "") +
            chip("far fa-calendar-alt", x.DuKienTuNgay || x.DuKienDenNgay ? ngay(x.DuKienTuNgay) + " → " + ngay(x.DuKienDenNgay, true) + (tre ? " · quá hạn" : "") : "Chưa có hạn", tre ? "is-do" : "", "Thời gian dự kiến") +
            chip("far fa-clock", "<b data-qx-gio>" + (Number(x.TongSoGioCong) || 0) + "</b>/" + (Number(x.GioCongDuKien) || 0) + "h", "", "Giờ công đã ghi / dự kiến") +
            chip("fas fa-chart-line", "<span class='qx-td'><u style='width:" + td + "%'></u></span><b>" + td + "%</b>", "qx-chip-td", "Tiến độ") +
            chip("fas fa-share", E(x.AssignName || "—") + (la(x.AssignTo, toi()) ? " <b class='qx-the'>Bạn</b>" : ""), "", "Đang chuyển xử lý (AssignTo)");
        $o.html("<div class='qx' data-id='" + E(x.Id) + "'>" +
            "<div class='qx-dau'>" + veLuong(x, "buoc") + "</div>" +
            "<div class='qx-dong1'><div class='qx-meta'>" + meta + "</div><div class='qx-goc'>" + phai + "</div></div>" +
            "<div class='qx-thanh'>" + dau + "</div>" +
            "<div class='qx-form' hidden></div>" +
            "<div class='qx-luoi'><div class='qx-cot'>" +
            "<section data-qx-ct><h4><i class='fas fa-tasks'></i>Việc con <em></em></h4><div data-qx-cb></div><div class='qx-cho'></div></section>" +
            "<section data-qx-kt><h4><i class='fas fa-vial'></i>Kiểm thử <em></em>" + (coTaoKT(x) ? "<button type='button' class='qx-mini' data-qx='themkt' title='Thêm kiểm thử nhanh'><i class='fas fa-plus'></i></button>" : "") + "</h4><div class='qx-cho'></div></section>" +
            /* 06/12: bỏ tab Bình luận · Kết quả · Lịch sử — mỗi phần một mục, hiện liền (người dùng: «cần thiết thì bỏ luôn tab») */
            "<section class='qx-ngan' data-qx-kq><h4><i class='fas fa-flag-checkered'></i>Kết quả <em data-qx-dem='kq'>" + (x.KetQuaCongViec ? "✓" : "") + "</em></h4>" + (laAssign(x) && Number(x.TrangThaiId) !== 6
                ? "<textarea rows='3' data-f='kq' placeholder='Kết quả đã làm được, đường dẫn sản phẩm, ghi chú bàn giao…'>" + E($("<div>").html(x.KetQuaCongViec || "").text()) + "</textarea><div class='qx-form__nut'><button type='button' class='qx-nut is-chinh' data-qx='luukq'><i class='fas fa-check'></i>Lưu kết quả</button><small class='qx-goi'>Trình duyệt sẽ dùng kết quả này.</small></div>"
                : "<div class='qx-kqxem'>" + (x.KetQuaCongViec ? E($("<div>").html(x.KetQuaCongViec).text()) : "<p class='qx-trong'>Chưa có kết quả.</p>") + "</div>") + "</section>" +
            "</div><div class='qx-cot qx-cot-phu'>" +
            "<section data-qx-tep" + (laAssign(x) ? " class='co-dinhkem'" : "") + "><h4><i class='fas fa-paperclip'></i>Tệp <em></em>" +
                "<button type='button' class='qx-mini qx-chiase' data-qx-chiase hidden title='Chia sẻ tệp cho người khác (vào Hồ sơ dùng chung của họ)'><i class='fas fa-share-alt'></i>Chia sẻ</button>" + (laAssign(x) ? "<button type='button' class='qx-mini' data-qx-chontep title='Chọn tệp để đính kèm'><i class='fas fa-plus'></i></button>" : "") + "</h4>" +
            (laAssign(x) ? "<label class='qx-keo' data-qx-chontep><input type='file' multiple hidden><i class='fas fa-cloud-upload-alt'></i><span>Kéo thả, dán (Ctrl+V) hoặc bấm để đính kèm</span></label>" : "") + "<div class='qx-cho'></div></section>" +
            /* Hoạt động: Bình luận · Kết quả · Lịch sử (như các ngăn bên phải của PopupDetail) */
            "<section class='qx-hd qx-ngan' data-qx-bl><h4><i class='far fa-comments'></i>Bình luận <em data-qx-dem='bl'></em></h4><button type='button' class='qx-mobl' data-qx-mobl><i class='far fa-edit'></i>Viết bình luận…</button><div class='qx-viet' hidden><textarea rows='2' placeholder='Viết bình luận, @tên để nhắc… (Ctrl+Enter gửi)'></textarea><button type='button' data-qx='gui' title='Gửi (Ctrl+Enter)'><i class='fas fa-paper-plane'></i></button></div><div class='qx-cho'></div></section>" +
            "<section class='qx-ngan qx-lsw'><h4><i class='fas fa-history'></i>Lịch sử</h4><div data-qx-ls><div class='qx-cho'></div></div></section>" +
            "</div></div></div>");
        /* 10/12/2026 — việc chính đã chia công việc con: giờ ghi ở đây không tính điểm tích luỹ (chỉ cảnh báo) */
        if (w.sbViecConCanhBao) w.sbViecConCanhBao(x.Id, $o.find('[data-qx-cb]')[0], { gon: true });
        // quyền + bình luận (1 lần gọi) — việc con (1 lần gọi) — song song
        $.getJSON("/QuanLyCongViec/XlChiTiet", { congViecId: x.Id, _: Date.now() }).done(function (r) {
            var q = (r && r.IsSuccess && r.Data && r.Data.Quyen) || {}, bl = (r && r.Data && r.Data.BinhLuan) || [];
            $o.data("qxQuyen", q);
            var t = "";
            if (laAssign(x)) {   // chỉ AssignTo thao tác; trong đó nút nào hiện còn theo quyền máy chủ
                // 03/12: thao tác như thanh nhanh của PopupDetail — Hạn · Người thực hiện · Chuyển đến, sửa ngay trên dòng (XlCapNhat = sp_QCV_XL_CapNhatNhanh kiểm quyền, ghi lịch sử)
                // («Ghi giờ» / «Ưu tiên» cấp công việc vẫn không có — giờ công tính từ việc con, ưu tiên ở việc con, như PopupDetail)
                if (q.CoSua) t += "<label class='qx-sn' title='Hạn kết thúc dự kiến'><i class='far fa-calendar-alt'></i><span>Hạn</span><input type='date' data-qx-sn='han' value='" + isoNgay(x.DuKienDenNgay) + "'></label>" +
                    "<label class='qx-sn' title='Người thực hiện'><i class='far fa-user'></i><span>Người thực hiện</span><select data-qx-sn='nth'><option value='" + E(x.NguoiThucHienId || "") + "'>" + E(x.NguoiThucHien || "—") + "</option></select></label>";
                if (q.CoChuyen) t += "<label class='qx-sn' title='Chuyển xử lý đến (AssignTo)'><i class='fas fa-share'></i><span>Chuyển đến</span><select data-qx-sn='as'><option value='" + E(x.AssignTo || "") + "'>" + E(x.AssignName || "—") + "</option></select></label>";
            }
            $o.find(".qx-quyen").replaceWith(t);
            if (!$.trim($o.find(".qx-thanh").html())) $o.find(".qx-thanh").remove();   // không có nút nào → bỏ hẳn hàng thao tác
            if (!laAssign(x)) $o.find(".qx-khoa").prop("hidden", false).attr("title", Number(x.TrangThaiId) === 6 ? "Việc đã hoàn thành." : "Chỉ người được chuyển xử lý (" + (x.AssignName || "AssignTo") + ") mới thao tác — bạn có thể xem và bình luận.").html("<i class='fas fa-lock'></i>" + (Number(x.TrangThaiId) === 6 ? "Đã xong" : "Chỉ xem"));
            if (q.GioDaGhi != null) $o.find("[data-qx-gio]").text(Number(q.GioDaGhi).toLocaleString("vi-VN", { maximumFractionDigits: 2 }));
            veBL($o, bl);
        }).fail(function () { $o.find(".qx-quyen").replaceWith("<span class='qx-quyen'>Không tải được quyền.</span>"); veBL($o, null); });
        taiCT($o, x.Id, laAssign(x) && x.IsXacNhan && [4, 5].indexOf(Number(x.TrangThaiId)) < 0);
        taiKT($o, x);
        taiTep($o, x);
        taiLS($o, x);
    }
    /* luồng trạng thái như stepper của PopupDetail; trạng thái do hệ thống tự xác định từ chi tiết + kiểm thử (không chọn tự do) */
    function coTrinh(x) { return laAssign(x) && la(x.NguoiThucHienId, toi()) && x.IsXacNhan && [2, 3, 7, 8].indexOf(Number(x.TrangThaiId)) >= 0; }
    function veLuong(x, kieu) {
        var tt = Number(x.TrangThaiId), buoc = [["Chờ xác nhận", !x.IsXacNhan], ["Đã phân công", x.IsXacNhan && tt === 2], ["Đang thực hiện", x.IsXacNhan && [3, 7, 8].indexOf(tt) >= 0], ["Chờ duyệt", tt === 4 || tt === 5], ["Hoàn thành", tt === 6]];
        var den = -1; buoc.forEach(function (b, i) { if (b[1]) den = i; });
        // chọn trạng thái (như PopupDetail): AssignTo chỉ chọn 2 ↔ 3 (sp_QCV_XL_DoiTrangThai); «Chờ duyệt» = Trình duyệt; 1/6 không tự chọn
        var chon = laAssign(x) && x.IsXacNhan && (tt === 2 || tt === 3);
        var bam = function (i) { return !chon || i === den ? "" : i === 1 ? "2" : i === 2 ? "3" : i === 3 && coTrinh(x) ? "trinh" : ""; };
        var goi = { "2": "Chọn «Đã phân công» (chưa bắt đầu)", "3": "Chọn «Đang thực hiện»", trinh: "Trình duyệt hoàn thành (nhập kết quả)" };
        // thanh trạng thái (người dùng yêu cầu hiện lại 02/12): chấm – đường mảnh, bước được phép thì bấm được
        if (kieu === "buoc") {
            /* đủ các trạng thái như PopupDetail (SYS_TRANGTHAICONGVIEC): 1 Chưa phân công · 2 Đã phân công · 3 Đang thực hiện · 4 Đang chờ duyệt/test · 5 Lỗi · 6 Hoàn thành
               + chưa xác nhận (chờ duyệt việc mới) và vòng lỗi 7/8 (Test → Lỗi → Sửa lỗi → Test) gộp vào bước «Lỗi» */
            var hien = [7, 8].indexOf(tt) >= 0 ? 5 : tt, coLoi = hien === 5 || Number(x.TongSoLoi) > 0;
            var BUOC = [[1, "Chưa phân công"], [2, "Đã phân công"], [3, "Đang thực hiện"], [4, "Chờ duyệt / test"], [5, "Lỗi"], [6, "Hoàn thành"]];
            var bam2 = function (v) { return !chon || v === hien ? "" : v === 2 ? "2" : v === 3 ? "3" : ""; };
            return "<ol class='qx-luong" + (chon ? " is-chon" : "") + "'>" + BUOC.map(function (b) {
                var v = b[0], lop = v === hien ? "is-dang" : v < hien ? "is-qua" : "";
                if (v === 5) lop = hien === 5 ? "is-dang is-loi" : (coLoi && hien > 5 ? "is-qua is-loi" : "is-nhanh" + (hien > 5 ? " is-bo" : ""));   // nhánh lỗi: chỉ đi qua khi có lỗi
                if (v < hien && v === 1 && hien > 1) lop = "is-qua";
                var phu = v === hien && !x.IsXacNhan ? " <small>· chờ xác nhận</small>" : v === 5 && tt === 7 ? " <small>· đang sửa</small>" : v === 5 && tt === 8 ? " <small>· chờ test lại</small>" : v === 5 && Number(x.TongSoLoi) > 0 && hien !== 5 ? " <small>(" + Number(x.TongSoLoi) + ")</small>" : "";
                var k = bam2(v), nd = E(b[1]) + phu;
                return "<li class='" + lop + (k ? " co-bam" : "") + "'>" + (k ? "<button type='button' data-qx-tt='" + k + "' title='" + E(goi[k]) + "'>" + nd + "</button>" : nd) + "</li>";
            }).join("") + "</ol>";
        }
        // chỉ ghi THÔNG TIN (không vẽ sơ đồ): trạng thái hiện tại + nút chuyển được phép
        var ten = den >= 0 ? buoc[den][0] + ([7, 8].indexOf(tt) >= 0 ? " (có lỗi)" : "") : (x.TrangThai || "—");
        var menu = chon || coTrinh(x);   // bấm nhãn trạng thái → chọn bước kế tiếp được phép
        return "<" + (menu ? "button type='button' data-qx-ttmenu title='Đổi trạng thái'" : "span title='Trạng thái'") + " class='qx-tt is-b" + den + "'><i class='qx-tt__dot'></i>" + E(ten) + (menu ? "<i class='fas fa-chevron-down qx-tt__mo'></i></button>" : "</span>");
    }
    $(document).on("click.qx", LUOI + " .qx [data-qx-tt]", function (e) {
        e.preventDefault(); e.stopPropagation();
        var $o = $(this).closest("td"), g = luoi(), x = g && g.dataItem($o.closest("tr").prev("tr.k-master-row")), k = this.getAttribute("data-qx-tt");
        if (!x) return;
        if (k === "trinh") return $o.find(".qx-thanh [data-qx=trinh]").trigger("click");
        var $b = $(this).prop("disabled", true);
        gui("/QuanLyCongViec/XlDoiTrangThai", { congViecId: x.Id, trangThaiId: k }).done(function () { xong(x, "Đã chuyển sang «" + (k === "3" ? "Đang thực hiện" : "Đã phân công") + "»."); })
            .fail(function (m) { bao(false, m); $b.prop("disabled", false); });
    });

    /* ---------- tệp đính kèm: bấm là XEM NGAY (sbXemTep), kéo-thả/dán/chọn để đính kèm (Home/UploadFile → XlDinhKem) ---------- */
    var LOAITEP = [["anh", "file-image", /^\.(jpe?g|png|gif|webp|bmp|svg|jfif)$/i], ["pdf", "file-pdf", /^\.pdf$/i], ["van", "file-word", /^\.(docx?|odt|rtf|dotx?)$/i], ["bang", "file-excel", /^\.(xlsx?|xlsm|csv|ods)$/i], ["chieu", "file-powerpoint", /^\.(pptx?|odp)$/i], ["tieng", "file-audio", /^\.(mp3|wav|ogg|m4a|aac|wma|webm)$/i], ["phim", "file-video", /^\.(mp4|mov|avi|mkv|m4v)$/i], ["nen", "file-archive", /^\.(zip|rar|7z|tar|gz)$/i], ["khac", "file-alt", /./]];
    var NGUONTEP = { VIEC: "Công việc", LOI: "Kiểm thử, lỗi", NOIDUNG: "Trong nội dung việc", TRAODOI: "Trao đổi", YEUCAU: "Yêu cầu" };
    function loaiTep(t) { return LOAITEP.filter(function (l) { return l[2].test(t.MoRong || ""); })[0] || LOAITEP[8]; }
    function dungTep(b) { b = Number(b) || 0; return b >= 1048576 ? (b / 1048576).toFixed(1) + " MB" : b >= 1024 ? Math.round(b / 1024) + " KB" : b ? b + " B" : ""; }
    function moiTep(may) {
        var u = function (t) { var s = t.Url; try { s = decodeURI(s); } catch (e) { } return String(may || "").replace(/\/+$/, "") + "/" + encodeURI(s).replace(/#/g, "%23"); };
        return { url: u, loai: loaiTep, dung: dungTep, ngay: function (v) { return ngay(v, true); }, nguon: function (t) { return NGUONTEP[t.Nguon] || ""; },
            tai: function (t) { var s = t.Url; try { s = decodeURI(s); } catch (e) { } var a = document.createElement("a"); a.href = "/Home/Download?filePath=" + encodeURIComponent(s); a.download = t.Ten + t.MoRong; document.body.appendChild(a); a.click(); a.remove(); } };
    }
    function taiTep($o, x) {
        var $m = $o.find("[data-qx-tep]");
        $.ajax({ url: "/QuanLyDuAn/TepTatCa", data: { congViecId: x.Id }, dataType: "json", global: false, cache: false }).done(function (r) {
            var ds = (r && r.IsSuccess && r.Data && r.Data.Tep) || [], h = moiTep(r && r.May);
            ds.sort(function (a, b) { return String(b.Ngay || "").localeCompare(String(a.Ngay || "")); });
            $m.data("qxTep", { ds: ds, h: h });
            $m.find("h4 em").text(ds.length ? "(" + ds.length + ")" : "");
            $o.find(".qx-goc [data-sb-tep]").html("<i class='fas fa-paperclip'></i>Tệp" + (ds.length ? " " + ds.length : ""));
            $m.find(".qx-cho, .qx-tep, .qx-trong, .qx-tepxem").remove();
            $m.find("[data-qx-chiase]").prop("hidden", !ds.length || typeof w.sbChiaSeTep !== "function").data("qxCS", (r && r.Data) || {});
            if (!ds.length) return $m.append("<p class='qx-trong'>Chưa có tệp.</p>");
            $m.append("<ul class='qx-tep'>" + ds.slice(0, 12).map(function (t, i) {
                var l = loaiTep(t), anh = l[0] === "anh" && t.Con;
                return "<li><button type='button' data-qx-xem='" + i + "' title='Xem: " + E(t.Ten + t.MoRong) + (t.Thuoc ? " — " + E(t.Thuoc) : "") + "'" + (t.Con ? "" : " class='is-mat'") + ">" +
                    (anh ? "<img loading='lazy' src='" + E(h.url(t)) + "' alt=''>" : "<i class='fas fa-" + l[1] + "' data-l='" + l[0] + "'></i>") +
                    "<span><b>" + E(t.Ten) + "<small>" + E(t.MoRong) + "</small></b><small>" + E([NGUONTEP[t.Nguon], dungTep(t.DoLon), ngay(t.Ngay)].filter(Boolean).join(" · ")) + "</small></span></button></li>";
            }).join("") + "</ul>" + (ds.length > 12 ? "<button type='button' class='qx-mini qx-hetTep' data-sb-tep='VIEC' data-id='" + E(x.Id) + "' data-ten='" + E(x.TenCongViec) + "'>Xem tất cả " + ds.length + " tệp</button>" : ""));
        }).fail(function () { $m.find(".qx-cho").replaceWith("<p class='qx-trong'>Không tải được tệp.</p>"); });
    }
    $(document).on("click.qx", LUOI + " .qx [data-qx-xem]", function (e) {
        e.preventDefault(); e.stopPropagation();
        var k = $(this).closest("[data-qx-tep]").data("qxTep"); if (!k || typeof w.sbXemTep !== "function" && typeof w.sbXemTepDs !== "function") return;
        /* 06/12: đọc tệp NGAY TRONG KHUNG dòng (không mở cửa sổ phủ) — khung .qx-tepxem dưới danh sách tệp; ⤢ trong khung để xem toàn màn */
        var $s = $(this).closest("[data-qx-tep]"), $x = $s.children(".qx-tepxem");
        if (!$x.length) $x = $("<div class='qx-tepxem'></div>").appendTo($s);
        $s.find("[data-qx-xem]").removeAttr("aria-current"); $(this).attr("aria-current", "true");
        var vt = Number(this.getAttribute("data-qx-xem")), dongXem = function () { $s.find("[data-qx-xem]").removeAttr("aria-current"); };
        /* kế thừa trình xem của Hồ sơ dùng chung (sbXemTepDs: đọc qua /QuanLyDuAn/TepDb cùng máy chủ → đọc được .zip/.rar, Office, PDF, ảnh, âm thanh/video; chế độ chỉ xem) */
        if (typeof w.sbXemTepDs === "function") w.sbXemTepDs(k.ds, vt, { nguon: NGUONTEP[(k.ds[vt] || {}).Nguon] || "", vao: $x[0], dong: dongXem });
        else w.sbXemTep(k.ds, vt, $.extend({}, k.h, { vao: $x[0], dong: dongXem }));
    });
    /* 06/12: chia sẻ tệp của việc → Hồ sơ dùng chung người nhận (site.js sbChiaSeTep; nhiều tệp thì chọn trước) */
    $(document).on("click.qx", LUOI + " .qx [data-qx-chiase]", function (e) {
        e.preventDefault(); e.stopPropagation();
        var $s = $(this).closest("[data-qx-tep]"), k = $s.data("qxTep"), d = $(this).data("qxCS") || {}, c = chuDong($(this));
        if (k && w.sbChiaSeTep) w.sbChiaSeTep(k.ds, { ten: c && c.x.TenCongViec, chiaSe: d.ChoChiaSe || d.DacQuyen ? true : undefined });
    });
    function dinhKem($o, x, files) {
        files = Array.prototype.slice.call(files || []).filter(function (f) { return f && f.size > 0; });
        if (!files.length) return;
        var to = files.filter(function (f) { return f.size > 50 * 1048576; })[0];
        if (to) return bao(false, "Tệp «" + to.name + "» vượt quá 50MB.");
        var $m = $o.find("[data-qx-tep]").addClass("is-tai"), fd = new FormData(), thu = (w.crypto && w.crypto.randomUUID) ? w.crypto.randomUUID() : "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, function (c) { var r = Math.random() * 16 | 0; return (c === "x" ? r : (r & 3 | 8)).toString(16); });
        fd.append("FolderName", thu); files.forEach(function (f) { fd.append("file", f); });
        $m.find(".qx-keo span").text("Đang tải " + files.length + " tệp…");
        $.ajax({ url: "/Home/UploadFile", type: "POST", data: fd, contentType: false, processData: false, dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Không tải lên được.").promise(); return gui("/QuanLyCongViec/XlDinhKem", { congViecId: x.Id, thuMuc: thu }); }, function () { return $.Deferred().reject("Mất kết nối khi tải tệp.").promise(); })
            .done(function (r) { bao(true, "Đã đính kèm " + ((r.Data && r.Data.SoTep) || files.length) + " tệp."); taiTep($o, x); })
            .fail(function (m) { bao(false, m); })
            .always(function () { $m.removeClass("is-tai is-keo").find(".qx-keo span").text("Kéo thả, dán (Ctrl+V) hoặc bấm để đính kèm"); });
    }
    function chuDong($el) { var $o = $el.closest("td"), g = luoi(), x = g && g.dataItem($o.closest("tr").prev("tr.k-master-row")); return x ? { $o: $o, x: x } : null; }
    $(document).on("click.qx", LUOI + " .qx [data-qx-chontep]", function (e) { e.preventDefault(); e.stopPropagation(); $(this).closest("[data-qx-tep]").find("input[type=file]").trigger("click"); })
        .on("change.qx", LUOI + " .qx [data-qx-tep] input[type=file]", function () { var c = chuDong($(this)); if (c) dinhKem(c.$o, c.x, this.files); this.value = ""; })
        .on("dragover.qx dragenter.qx", LUOI + " .qx [data-qx-tep].co-dinhkem", function (e) { e.preventDefault(); $(this).addClass("is-keo"); })
        .on("dragleave.qx", LUOI + " .qx [data-qx-tep].co-dinhkem", function (e) { if (!this.contains(e.originalEvent.relatedTarget)) $(this).removeClass("is-keo"); })
        .on("drop.qx", LUOI + " .qx [data-qx-tep].co-dinhkem", function (e) { e.preventDefault(); $(this).removeClass("is-keo"); var c = chuDong($(this)), dt = e.originalEvent.dataTransfer; if (c && dt) dinhKem(c.$o, c.x, dt.files); })
        .on("paste.qx", LUOI + " .qx", function (e) {
            var $t = $(this).find("[data-qx-tep].co-dinhkem"), cd = e.originalEvent.clipboardData; if (!$t.length || !cd || !cd.files || !cd.files.length || $(e.target).is("input[type=text],textarea")) return;
            e.preventDefault(); var c = chuDong($t); if (c) dinhKem(c.$o, c.x, cd.files);
        });
    /* kiểm thử: /QuanLyCongViec_Loi/GetList; xử lý qua /QuanLyCongViec/DuyetTestXuLy (sp_QCV_DUYET_TestXuLy: kiểm AssignTo rồi gọi SP gốc) */
    function ttKT(l) {
        var x = Number(l.TrangThaiXuLyId || 0);
        if (x === 6 || (x !== 4 && x !== 5 && l.NgayTest && (!l.IsCoLoi || l.TrangThaiId === true || l.LoaiKetQuaId === 3 || l.LoaiKetQuaId === 4))) return ["Đạt", "ok"];
        if (x === 4) return ["Chờ test lại", "cho"];
        if (l.IsCoLoi) return [l.NgayFix && x !== 5 ? "Đã sửa — chờ gửi test" : "Có lỗi — cần sửa", "loi"];
        return ["Chưa test", "cho"];
    }
    function taiKT($o, x) {
        var sua = laAssign(x);
        $.ajax({ url: "/QuanLyCongViec_Loi/GetList", type: "POST", data: { page: 1, pageSize: 50, CongViecId: x.Id }, dataType: "json", global: false }).done(function (r) {
            var ds = (r && r.Data) || [], $m = $o.find("[data-qx-kt]");
            var dat = ds.filter(function (l) { return ttKT(l)[1] === "ok"; }).length;
            $m.find("h4 em").text(ds.length ? dat + "/" + ds.length + " đạt" : "");
            $m.children(":not(h4,.qx-ktnhanh)").remove();
            if (!ds.length) return $m.append("<p class='qx-trong'>Chưa có kiểm thử.</p>");
            $m.append("<ul class='qx-kt'>" + ds.map(function (l) {
                var t = ttKT(l), nutKT = "";
                if (sua && t[1] === "loi") nutKT = "<button type='button' class='qx-mini' data-qx-kt='FIX' title='Cập nhật đã sửa lỗi'>Sửa xong</button><button type='button' class='qx-mini' data-qx-kt='GUILAI' title='Gửi lại để test'>Gửi test</button>";
                if (sua && t[1] === "cho" && Number(l.TrangThaiXuLyId) === 4) nutKT = "<button type='button' class='qx-mini' data-qx-kt='DAT' title='Test lại đạt'>Đạt</button>";
                return "<li data-id='" + E(l.Id) + "'><b class='qx-kq is-" + t[1] + "'>" + E(t[0]) + "</b><span>" + E(l.TenGoi || l.TenChiTietCongViec || "") + (l.TenChiTietCongViec && l.TenGoi ? "<small>" + E(l.TenChiTietCongViec) + "</small>" : "") + "</span>" + nutKT + "</li>";
            }).join("") + "</ul>");
        }).fail(function () { $o.find("[data-qx-kt] .qx-cho").replaceWith("<p class='qx-trong'>Không tải được kiểm thử.</p>"); });
    }
    /* kiểm thử nhanh trên dòng: cùng API của form kiểm thử (/QuanLyCongViec_Loi/Post → Insert: chỉ AssignTo ≠ người thực hiện, việc chưa hoàn thành) */
    function coTaoKT(x) { return laAssign(x) && x.IsXacNhan && !la(x.NguoiThucHienId, toi()); }
    function veFormKT($o) {
        var g = luoi(), x = g && g.dataItem($o.closest("tr").prev("tr.k-master-row")), $m = $o.find("[data-qx-kt]");
        if (!x || !coTaoKT(x)) return;
        var ct = $o.data("qxCT") || [], $c = $m.find(".qx-ktnhanh"), chon = $c.find("[data-f=ct]").val();
        var opt = ct.length ? ct.map(function (c) { return "<option value='" + E(c.Id) + "'>" + E(c.TenCongViecCon) + "</option>"; }).join("") : "<option value=''>— chưa có việc con —</option>";
        if ($c.length) { $c.find("[data-f=ct]").html(opt).val(chon || (ct[0] && ct[0].Id) || ""); return; }
        /* đủ các ô như form kiểm thử của PopupDetail (Loi/PopupDetail): Việc con, Có lỗi, Tên, Mức độ, Mô tả, Ngày test, Số giờ test, Có OT + Lý do OT, Tệp */
        $m.find("h4").after("<div class='qx-ktnhanh' hidden>" +
            "<label class='qx-kt__o'>Việc con<select data-f='ct' title='Việc con được kiểm thử'>" + opt + "</select></label>" +
            "<input type='text' data-f='ten' maxlength='500' placeholder='Tên kết quả kiểm thử… (Enter lưu)'>" +
            "<span class='qx-kqchon' role='radiogroup' aria-label='Kết quả'><label><input type='radio' name='kq" + E(x.Id) + "' value='0' checked><b class='is-ok'>Đạt</b></label><label><input type='radio' name='kq" + E(x.Id) + "' value='1'><b class='is-loi'>Có lỗi</b></label></span>" +
            "<label class='qx-kt__o' data-o='mucdo' hidden>Mức độ<select data-f='mucdo'><option value='2'>Bình thường</option><option value='1'>Nghiêm trọng</option><option value='3'>Không nghiêm trọng</option></select></label>" +
            "<label class='qx-kt__o'>Ngày test<input type='date' data-f='ngay' value='" + iso(new Date()) + "'></label>" +
            "<label class='qx-kt__o'>Giờ test<input type='number' data-f='gio' step='0.25' min='0' placeholder='0'></label>" +
            "<label class='qx-chk'><input type='checkbox' data-f='ot'> Có OT</label><input type='text' data-f='lydoot' maxlength='500' placeholder='Lý do OT (bắt buộc khi OT)' hidden>" +
            "<textarea data-f='mota' rows='2' placeholder='Mô tả lỗi / bước tái hiện (để trống = theo tên)'></textarea>" +
            "<label class='qx-ktfile' title='Đính kèm ảnh/tệp minh chứng'><input type='file' data-f='tep' multiple hidden><i class='fas fa-paperclip'></i>Tệp<span></span></label>" +
            "<button type='button' class='qx-them__nut' data-qx-luukt><i class='fas fa-check'></i>Lưu kiểm thử</button></div>");
    }
    function luuKT($o, x) {
        var $k = $o.find(".qx-ktnhanh"), ten = $.trim($k.find("[data-f=ten]").val()), ct = $k.find("[data-f=ct]").val(), coLoi = $k.find("input[type=radio]:checked").val() === "1";
        if (!ct) return bao(false, "Cần có việc con để kiểm thử — thêm việc con trước.");
        if (!ten) { $k.find("[data-f=ten]").trigger("focus"); return bao(false, "Nhập tên kiểm thử."); }
        var ot = $k.find("[data-f=ot]").prop("checked"), lyOT = $.trim($k.find("[data-f=lydoot]").val());
        if (ot && !lyOT) { $k.find("[data-f=lydoot]").trigger("focus"); return bao(false, "Nhập lý do OT."); }
        var files = Array.prototype.slice.call($k.find("[data-f=tep]")[0].files || []), thu = (w.crypto && w.crypto.randomUUID) ? w.crypto.randomUUID() : "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, function (c) { var r = Math.random() * 16 | 0; return (c === "x" ? r : (r & 3 | 8)).toString(16); });
        var $b = $k.find("[data-qx-luukt]").prop("disabled", true);
        var tai = files.length ? (function () { var fd = new FormData(); fd.append("FolderName", thu); files.forEach(function (f) { fd.append("file", f); }); return $.ajax({ url: "/Home/UploadFile", type: "POST", data: fd, contentType: false, processData: false, dataType: "json", global: false }).then(function (r) { return r && r.IsSuccess ? r : $.Deferred().reject((r && r.Message) || "Không tải được tệp.").promise(); }, function () { return $.Deferred().reject("Mất kết nối khi tải tệp.").promise(); }); })() : $.Deferred().resolve().promise();
        tai.then(function () {
            return gui("/QuanLyCongViec_Loi/Post", { CongViecId: x.Id, ChiTietCongViecId: ct, TenGoi: ten, MoTa: $.trim($k.find("[data-f=mota]").val()) || ten, IsCoLoi: coLoi, MucDoId: coLoi ? $k.find("[data-f=mucdo]").val() : 2,
                SoGioTest: Number(String($k.find("[data-f=gio]").val() || "0").replace(",", ".")) || 0, NgayTest: $k.find("[data-f=ngay]").val() || iso(new Date()), IsOT: ot, LyDoOT: ot ? lyOT : "", ThaoTac: "LUU", IsEdit: false,
                FolderUploadLoi: thu, IsTepDinhKemLoi: files.length > 0, TepDinhKemLoiIDs: "[]" });
        }).done(function () {
            bao(true, coLoi ? "Đã ghi lỗi — chuyển người thực hiện sửa." : "Đã ghi kiểm thử đạt.");
            $k.find("[data-f=ten],[data-f=mota],[data-f=gio],[data-f=lydoot]").val(""); $k.find("[data-f=ot]").prop("checked", false).trigger("change"); $k.find("[data-f=tep]").val("").trigger("change");
            taiKT($o, x); if (files.length) taiTep($o, x);
            if (coLoi) taiLai(x.Id);   // có lỗi → trạng thái/AssignTo đổi theo luồng lỗi
            else setTimeout(function () { $k.find("[data-f=ten]").trigger("focus"); }, 200);
        }).fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
    }
    $(document).on("change.qx", LUOI + " .qx-ktnhanh [data-f=ot]", function () { var $l = $(this).closest(".qx-ktnhanh").find("[data-f=lydoot]").prop("hidden", !this.checked); if (this.checked) $l.trigger("focus"); });
    $(document).on("change.qx", LUOI + " .qx-ktnhanh input[type=radio]", function () { var $k = $(this).closest(".qx-ktnhanh"); $k.find("[data-o=mucdo]").prop("hidden", $k.find("input[type=radio]:checked").val() !== "1"); })
        .on("change.qx", LUOI + " .qx-ktnhanh [data-f=tep]", function () { var n = (this.files || []).length; $(this).closest(".qx-ktfile").toggleClass("co", n > 0).find("span").text(n ? n : ""); })
        .on("click.qx", LUOI + " .qx-ktnhanh [data-qx-luukt]", function (e) { e.preventDefault(); e.stopPropagation(); var c = chuDong($(this)); if (c) luuKT(c.$o, c.x); })
        .on("keydown.qx", LUOI + " .qx-ktnhanh input[type=text], " + LUOI + " .qx-ktnhanh input[type=number]", function (e) { e.stopPropagation(); if (e.key === "Enter") { e.preventDefault(); var c = chuDong($(this)); if (c) luuKT(c.$o, c.x); } });
    function taiCT($o, id, sua) {
        $.ajax({ url: "/QuanLyCongViec/GetListChiTiet", type: "POST", data: { page: 1, pageSize: 300, CongViecId: id }, dataType: "json", global: false }).done(function (r) {
            var ds = (r && r.Data) || [], $m = $o.find("[data-qx-ct]");
            $o.data("qxCT", ds); veFormKT($o);
            var xong = ds.filter(function (c) { return Number(c.TrangThaiId) === 6; }).length;
            /* tiến độ việc con: thanh MẢNH nhỏ ngay trên tiêu đề, cạnh số đếm (thay thanh dày hết bề ngang) */
            var pt = ds.length ? Math.round(xong * 100 / ds.length) : 0;
            $m.find("h4 em").html(ds.length ? "<span class='qx-tien" + (pt === 100 ? " is-du" : "") + "' title='" + pt + "% hoàn thành'><u style='width:" + pt + "%'></u></span><b>" + xong + "/" + ds.length + "</b>" : "");
            $m.children(":not(h4)").remove();
            /* thêm việc con: HIỆN SẴN đủ các ô như bảng chi tiết của PopupDetail — Tên, Giờ, Ngày hoàn thành, Xong, Độ khó, Ưu tiên, Dừng, OT + lý do, Vị trí */
            if (sua) $m.append("<div class='qx-them'><input type='text' data-f='ten' placeholder='＋ Thêm chi tiết… (Enter)' maxlength='500'>" +
                "<input type='number' data-f='gio' step='0.25' min='0' max='16' placeholder='giờ' title='Giờ công'><input type='date' data-f='ngay' value='" + iso(new Date()) + "' title='Ngày hoàn thành'>" +
                "<label title='Đã làm xong'><input type='checkbox' data-f='xong'> xong</label>" +
                "<div class='qx-them__phu'>" +
                "<label>Độ khó<select data-f='weight'><option value='0.5'>0,5 · Rất nhỏ</option><option value='1' selected>1 · Bình thường</option><option value='2'>2 · Cao</option><option value='3'>3 · Rất cao</option><option value='5'>5 · Siêu cao</option></select></label>" +
                "<label>Ưu tiên<select data-f='priority'><option value='1'>1 · Thấp</option><option value='2' selected>2 · Trung bình</option><option value='3'>3 · Cao</option><option value='4'>4 · Khẩn</option><option value='5'>5 · Rất khẩn</option></select></label>" +
                "<label class='qx-chk'><input type='checkbox' data-f='dung'> Bị dừng</label>" +
                "<label class='qx-chk'><input type='checkbox' data-f='ot'> OT</label><input type='text' data-f='lydoot' maxlength='500' placeholder='Lý do OT (bắt buộc khi OT)' hidden>" +
                "<button type='button' class='qx-nho' data-qx-vitri title='Lấy vị trí hiện tại (GPS)'><i class='fas fa-map-marker-alt'></i><span>Vị trí</span></button></div>" +
                "<button type='button' class='qx-them__nut' data-qx='themct' title='Thêm (Enter)'><i class='fas fa-plus'></i>Thêm việc con</button></div>");
            if (!ds.length) return $m.append("<p class='qx-trong'>Chưa có việc con.</p>");
            $m.append("<ul class='qx-ct'>" + ds.map(function (c) {
                var ok = Number(c.TrangThaiId) === 6;
                var w0 = c.Weight == null ? 1 : Number(c.Weight), p0 = c.Priority == null ? 2 : Number(c.Priority);
                var nhan = (c.BlockedFlag ? "<b class='qx-nhan is-do' title='Bị dừng'>Dừng</b>" : "") + (c.IsOT ? "<b class='qx-nhan is-cam' title='" + E("OT: " + (c.LyDoOT || "")) + "'>OT</b>" : "") +
                    (p0 >= 3 ? "<b class='qx-nhan is-uu' title='Ưu tiên " + p0 + "'>Ư" + p0 + "</b>" : "") + (w0 !== 1 ? "<b class='qx-nhan' title='Độ khó " + w0 + "'>K" + String(w0).replace(".", ",") + "</b>" : "");
                return "<li class='" + (ok ? "is-xong" : "") + "' data-id='" + E(c.Id) + "' data-w='" + w0 + "' data-p='" + p0 + "' data-dung='" + (c.BlockedFlag ? 1 : 0) + "' data-ot='" + (c.IsOT ? 1 : 0) + "' data-lydo='" + E(c.LyDoOT || "") + "'>" + (sua ? "<button type='button' class='qx-tick' data-qx-tick title='" + (ok ? "Bỏ hoàn thành" : "Hoàn thành") + " (tự lưu)'>" : "<span class='qx-tick' title='Chỉ AssignTo được đánh dấu'>") + "<i class='" + (ok ? "fas fa-check-circle" : "far fa-circle") + "'></i>" + (sua ? "</button>" : "</span>") + (sua && !ok ? "<span class='qx-sua-ten' data-qx-ten title='Bấm để sửa tên (tự lưu)'>" : "<span>") + E(c.TenCongViecCon) + "</span>" +
                    (sua ? "<em class='qx-sua-gio' data-qx-giocon='" + (Number(c.SoGioCong) || 0) + "' title='Bấm để sửa giờ (tự lưu)'>" + (Number(c.SoGioCong) || 0) + "h</em>" : (c.SoGioCong ? "<em>" + c.SoGioCong + "h</em>" : "")) + (sua && !ok ? "<em class='qx-sua-gio' data-qx-ngaycon='" + iso(c.NgayHoanThanh) + "' title='Bấm để đổi ngày (tự lưu)'>" + (c.NgayHoanThanh ? ngay(c.NgayHoanThanh) : "ngày") + "</em>" : c.NgayHoanThanh ? "<em>" + ngay(c.NgayHoanThanh) + "</em>" : "") + nhan + (sua && !ok ? "<button type='button' class='qx-ctmo' data-qx-ctmo title='Độ khó, ưu tiên, dừng, OT' aria-expanded='false'><i class='fas fa-ellipsis-h'></i></button>" : "") + "</li>";
            }).join("") + "</ul>");
        }).fail(function () { $o.find("[data-qx-ct] .qx-cho").replaceWith("<p class='qx-trong'>Không tải được việc con.</p>"); });
    }
    function veBL($o, bl) {
        var $m = $o.find("[data-qx-bl]"); $m.find(".qx-cho, .qx-bl, .qx-trong").remove();
        if (bl == null) return $m.append("<p class='qx-trong'>Không tải được bình luận.</p>");
        $o.find("[data-qx-dem=bl]").text(bl.length || "");
        if (!bl.length) return $m.append("<p class='qx-trong'>Chưa có bình luận.</p>");
        $m.append("<ul class='qx-bl'>" + bl.slice(0, 6).map(function (b) {
            var chu = $("<div>").html(b.NoiDungHtml || "").text().trim();
            return "<li><b>" + E(b.NguoiGui || "") + "</b><small>" + ngay(b.NgayGui) + "</small><p>" + E(chu.length > 220 ? chu.slice(0, 220) + "…" : chu) + "</p></li>";
        }).join("") + "</ul>");
    }

    /* ngăn Hoạt động */
    $(document).on("click.qx", LUOI + " .qx [data-qx-tab]", function (e) {
        e.preventDefault(); e.stopPropagation(); var k = this.getAttribute("data-qx-tab"), $h = $(this).closest(".qx-hd");
        $h.find("[data-qx-tab]").removeClass("is-on").attr("aria-selected", "false"); $(this).addClass("is-on").attr("aria-selected", "true");
        $h.find(".qx-ngan").prop("hidden", true).filter("[data-qx-" + k + "]").prop("hidden", false);
        if (k === "ls" && !$h.data("lsXong")) { var c = chuDong($(this)); if (c) taiLS(c.$o, c.x); }
        if (k === "kq") setTimeout(function () { $h.find("[data-f=kq]").trigger("focus"); }, 0);
    });
    $(document).on("click.qx", LUOI + " .qx [data-qx-mobl]", function (e) {
        e.preventDefault(); e.stopPropagation(); var $v = $(this).prop("hidden", true).next(".qx-viet").prop("hidden", false); $v.find("textarea").trigger("focus");
    }).on("keydown.qx", LUOI + " .qx .qx-viet textarea", function (e) {
        if (e.key === "Escape" && !$.trim(this.value)) { e.preventDefault(); $(this).closest(".qx-viet").prop("hidden", true).prev("[data-qx-mobl]").prop("hidden", false); }
    });
    function taiLS($o, x) {
        var $m = $o.find("[data-qx-ls]");
        $.ajax({ url: "/QuanLyCongViec/GetLichSuTongHop", data: { congViecId: x.Id }, dataType: "json", cache: false, global: false }).done(function (r) {
            var ds = (r && (r.IsSuccess || r.isSuccess) && (r.Data || r.data)) || [];
            $m.empty();
            if (!ds.length) return $m.append("<p class='qx-trong'>Chưa có lịch sử.</p>");
            var v = function (o, k) { return o[k] != null ? o[k] : o[k.charAt(0).toLowerCase() + k.slice(1)]; };
            $m.append("<ol class='qx-ls'>" + ds.slice(0, 8).map(function (h) {
                var t = d(v(h, "CreatedDate") || v(h, "ThoiGian") || v(h, "NgayTao")), nd = $("<div>").html(v(h, "NoiDung") || "").text().trim();
                return "<li><time>" + (t ? ngay(t) + " " + ("0" + t.getHours()).slice(-2) + ":" + ("0" + t.getMinutes()).slice(-2) : "") + "</time><div><b>" + E(v(h, "TieuDe") || v(h, "LoaiSuKien") || "Cập nhật") + "</b> <small>" + E(v(h, "TenNguoiThucHien") || v(h, "NguoiThucHien") || "") + "</small>" + (nd ? "<p>" + E(nd.length > 200 ? nd.slice(0, 200) + "…" : nd) + "</p>" : "") + "</div></li>";
            }).join("") + "</ol>" + (ds.length > 8 ? "<button type='button' class='qx-mini' data-qx='mo'>Xem đầy đủ " + ds.length + " mục</button>" : ""));
        }).fail(function () { $m.html("<p class='qx-trong'>Không tải được lịch sử.</p>"); });
    }

    /* ---------- thao tác trong khung ---------- */
    function form($o, html, luu) {
        var $f = $o.find(".qx-form").html(html + "<div class='qx-form__nut'><button type='button' class='qx-nut is-chinh' data-qxf='luu'>Lưu</button><button type='button' class='qx-nut' data-qxf='huy'>Huỷ</button></div>").prop("hidden", false);
        $f.off(".qxf").on("click.qxf", "[data-qxf]", function () {
            if (this.getAttribute("data-qxf") === "huy") return $f.prop("hidden", true).empty();
            var $b = $(this).prop("disabled", true); luu($f).always(function () { $b.prop("disabled", false); });
        }).on("keydown.qxf", function (e) { if (e.key === "Enter" && !$(e.target).is("textarea")) { e.preventDefault(); $f.find("[data-qxf=luu]").trigger("click"); } else if (e.key === "Escape") { e.preventDefault(); $f.prop("hidden", true).empty(); } });
        setTimeout(function () { $f.find("input,select,textarea").first().trigger("focus"); }, 0);
    }
    function xong(x, m) { bao(true, m); taiLai(x.Id); }
    $(document).on("click.qx", LUOI + " .qx [data-qx]", function (e) {
        e.preventDefault(); e.stopPropagation();
        var a = this.getAttribute("data-qx"), $o = $(this).closest("td"), g = luoi(), $tr = $o.closest("tr").prev("tr.k-master-row"), x = g && g.dataItem($tr); if (!x) return;
        if (a === "mo") return typeof w.suaThongTinNew === "function" && w.suaThongTinNew(x.Id);
        if (a === "duyetmoi") { if (!w.confirm("Xác nhận công việc «" + (x.TenCongViec || "") + "»?\nViệc chuyển sang Đã phân công và giao cho người thực hiện.")) return; return gui("/QuanLyCongViec/DuyetMoi", { congViecId: x.Id }).done(function () { xong(x, "Đã duyệt việc mới."); }).fail(function (m) { bao(false, m); }); }
        if (a === "duyetht") return form($o, "<label>Duyệt hoàn thành: «" + E(x.TenCongViec) + "»</label><input type='text' class='form-control form-control-sm' data-f='nd' placeholder='Nhận xét (không bắt buộc)'>",
            function ($f) {   // 11/12/2026: hỏi xác nhận lại + ngày hoàn thành trước khi gửi
                var d = $.Deferred(), nd = $f.find("[data-f=nd]").val();
                xacNhanHT([x], function (kq) { gui("/QuanLyCongViec/DuyetHtNhanh", { congViecId: x.Id, noiDung: nd, ngayHT: kq[x.Id] || "" }).done(function () { xong(x, "Đã duyệt hoàn thành."); d.resolve(); }).fail(function (m) { bao(false, m); d.reject(); }); }, function () { d.reject(); });
                return d.promise();
            });
        if (a === "tralai") return form($o, "<label>Lý do trả lại</label><input type='text' class='form-control form-control-sm' data-f='nd' placeholder='Cần sửa gì…'>",
            function ($f) { var ly = $.trim($f.find("[data-f=nd]").val()); if (!ly) { bao(false, "Nhập lý do trả lại."); return $.Deferred().reject().promise(); } return gui("/QuanLyCongViec/DuyetHtTraLai", { congViecId: x.Id, lyDo: ly }).done(function () { xong(x, "Đã trả lại."); }).fail(function (m) { bao(false, m); }); });
        if (a === "gui") return guiBL($o, x);
        if (a === "trinh") return form($o, "<label>Kết quả công việc (bắt buộc khi trình duyệt)</label><textarea class='form-control form-control-sm' rows='3' data-f='kq' placeholder='Đã làm được gì, link/minh chứng…'>" + E($("<div>").html(x.KetQuaCongViec || "").text()) + "</textarea><small class='text-muted'>Điều kiện như popup: có chi tiết và tất cả hoàn thành, kiểm thử đều đạt. Sau khi trình, việc chuyển cho người duyệt.</small>",
            function ($f) { var kq = $.trim($f.find("[data-f=kq]").val()); if (!kq) { bao(false, "Nhập kết quả công việc."); return $.Deferred().reject().promise(); } return gui("/QuanLyCongViec/XlTrinhDuyet", { congViecId: x.Id, ketQua: kq }).done(function (r) { xong(x, "Đã trình duyệt" + (r.Data && r.Data.NguoiDuyet ? " → " + r.Data.NguoiDuyet : "") + "."); }).fail(function (m) { bao(false, m); }); });
        if (a === "luukq") { var $t = $o.find("[data-f=kq]"), kqv = $.trim($t.val()), $bb = $(this).prop("disabled", true);
            return gui("/QuanLyCongViec/XlKetQua", { congViecId: x.Id, ketQua: kqv }).done(function () { x.KetQuaCongViec = kqv; bao(true, "Đã lưu kết quả."); $o.find("[data-qx-dem=kq]").text(kqv ? "✓" : ""); taiLS($o, x); })
                .fail(function (m) { bao(false, m); }).always(function () { $bb.prop("disabled", false); }); }
        if (a === "themct") return themCT($o, x);
        if (a === "themkt") { var $k = $o.find(".qx-ktnhanh"); if ($k.length) { var an = !$k.prop("hidden"); $k.prop("hidden", an); $(this).attr("aria-expanded", String(!an)).find("i").attr("class", an ? "fas fa-plus" : "fas fa-times"); if (!an) $k.find("[data-f=ten]").trigger("focus"); return; } }
    });
    $(document).on("keydown.qx", LUOI + " .qx textarea", function (e) { if ((e.ctrlKey || e.metaKey) && e.key === "Enter") { e.preventDefault(); var $o = $(this).closest("td"), g = luoi(), x = g && g.dataItem($o.closest("tr").prev("tr.k-master-row")); if (x) guiBL($o, x); } e.stopPropagation(); });
    /* 13/12 quản trị chi phí Đợt 3: kiểm quỹ giờ dự án trước khi ghi (vượt → hỏi mã nguyên nhân, vẫn lưu; lỗi → lưu luôn) */
    function quaQuyGio(o) {
        var d = $.Deferred();
        var chay = function () { if (!w.SBSucKhoe) return d.resolve(null); w.SBSucKhoe.truocGhiGio(o).done(d.resolve).fail(d.reject); };
        if (w.SBSucKhoe) chay();
        else {
            if (!$("link[href*='sb-duan-suckhoe.css']").length) $("<link rel='stylesheet' href='/css/sb-duan-suckhoe.css?v=1414wff'>").appendTo("head");
            $.ajax({ url: "/js/sb-duan-suckhoe.js?v=1414wff", dataType: "script", cache: true }).always(chay);
        }
        return d.promise();
    }
    function themCT($o, x) {
        var $t = $o.find(".qx-them"), ten = $.trim($t.find("[data-f=ten]").val()); if (!ten) { $t.find("[data-f=ten]").trigger("focus"); return; }
        var ot = $t.find("[data-f=ot]").prop("checked"), ly = $.trim($t.find("[data-f=lydoot]").val());
        if (ot && !ly) { $t.find("[data-f=lydoot]").trigger("focus"); return bao(false, "Nhập lý do OT."); }
        $t.find("input,button,select").prop("disabled", true);
        var soGioMoi = Number(String($t.find("[data-f=gio]").val() || "0").replace(",", ".")) || 0, lyDo = null;
        (soGioMoi > 0 ? quaQuyGio({ CongViecId: x.Id, DuAnId: x.DuAnId || null, SoGio: soGioMoi }) : $.Deferred().resolve(null).promise()).then(function (l) { lyDo = l; return gui("/QuanLyCongViec/XlThemChiTiet", { congViecId: x.Id, ten: ten, soGio: $t.find("[data-f=gio]").val(), ngay: $t.find("[data-f=ngay]").val(), xong: $t.find("[data-f=xong]").prop("checked"),
            weight: $t.find("[data-f=weight]").val(), priority: $t.find("[data-f=priority]").val(), dung: $t.find("[data-f=dung]").prop("checked"), isOT: ot, lyDoOT: ot ? ly : "",
            lat: $t.attr("data-lat") || "", lon: $t.attr("data-lon") || "" }); }).done(function (r) {
            if (lyDo && w.SBSucKhoe) w.SBSucKhoe.sauGhiGio(lyDo, { CongViecId: x.Id, SoGio: soGioMoi });
            bao(true, "Đã thêm chi tiết.");
            if (r.Data && Number(r.Data.TrangThaiId) !== Number(x.TrangThaiId)) return taiLai(x.Id);   // 2 → 3: tải lại dòng
            taiCT($o, x.Id, true); setTimeout(function () { $o.find(".qx-them [data-f=ten]").trigger("focus"); }, 300);
        }).fail(function (m) { if (m !== "huy") bao(false, m); $t.find("input,button,select").prop("disabled", false); });
    }
    $(document).on("click.qx", LUOI + " .qx [data-qx-themmo]", function (e) {
        e.preventDefault(); e.stopPropagation(); var $p = $(this).closest(".qx-them").find(".qx-them__phu"), mo = $p.prop("hidden");
        $p.prop("hidden", !mo); $(this).attr("aria-expanded", mo ? "true" : "false").toggleClass("is-on", mo);
    }).on("change.qx", LUOI + " .qx-them [data-f=ot]", function () {
        var $l = $(this).closest(".qx-them").find("[data-f=lydoot]").prop("hidden", !this.checked); if (this.checked) $l.trigger("focus");
    }).on("click.qx", LUOI + " .qx [data-qx-vitri]", function (e) {
        e.preventDefault(); e.stopPropagation(); var $b = $(this), $t = $b.closest(".qx-them");
        if ($t.attr("data-lat")) { $t.removeAttr("data-lat data-lon"); $b.removeClass("is-on").find("span").text("Vị trí"); return; }
        if (!navigator.geolocation) return bao(false, "Thiết bị không hỗ trợ định vị.");
        $b.prop("disabled", true).find("span").text("Đang lấy…");
        navigator.geolocation.getCurrentPosition(function (p) {
            $t.attr({ "data-lat": p.coords.latitude.toFixed(6), "data-lon": p.coords.longitude.toFixed(6) });
            $b.prop("disabled", false).addClass("is-on").attr("title", "Bấm để bỏ vị trí").find("span").text(p.coords.latitude.toFixed(4) + ", " + p.coords.longitude.toFixed(4));
        }, function () { $b.prop("disabled", false).find("span").text("Vị trí"); bao(false, "Không lấy được vị trí — kiểm tra quyền định vị."); }, { enableHighAccuracy: true, timeout: 8000, maximumAge: 60000 });
    });
    $(document).on("keydown.qx", LUOI + " .qx-them input", function (e) { e.stopPropagation(); if (e.key === "Enter") { e.preventDefault(); var $o = $(this).closest("td"), g = luoi(), x = g && g.dataItem($o.closest("tr").prev("tr.k-master-row")); if (x) themCT($o, x); } });
    $(document).on("click.qx", LUOI + " .qx [data-qx-giocon]", function (e) {
        e.stopPropagation(); var $em = $(this), $li = $em.closest("li"), cu = $em.attr("data-qx-giocon");
        var $i = $("<input type='number' step='0.25' min='0' class='qx-o-gio'>").val(cu); $em.replaceWith($i); $i.trigger("focus").select();
        var luu = function () {
            var v = $i.val(); if (v === "" || Number(v) === Number(cu)) { $i.replaceWith($em); return; }
            $i.prop("disabled", true);
            w.SBTuLuu.ghi([$li.attr("data-id")], "SoGioCong", v).done(function (r) {
                var kq = r && r.IsSuccess && Array.isArray(r.Data) ? r.Data[0] : null;
                if (kq && kq.Ok) { $em.attr("data-qx-giocon", v).text(Number(v) + "h"); bao(true, "Đã lưu giờ."); if (kq.SoGioThucTeCha != null) $li.closest(".qx").find("[data-qx-gio]").text(Number(kq.SoGioThucTeCha).toLocaleString("vi-VN", { maximumFractionDigits: 2 })); }
                else bao(false, (kq && kq.Loi) || (r && r.Message) || "Chưa lưu được.");
            }).fail(function () { bao(false, "Mất kết nối — chưa lưu."); }).always(function () { $i.replaceWith($em); });
        };
        $i.on("keydown", function (ev) { ev.stopPropagation(); if (ev.key === "Enter") { ev.preventDefault(); luu(); } else if (ev.key === "Escape") $i.replaceWith($em); }).on("blur", luu);
    });
    /* thuộc tính việc con (như các cột Độ khó / Ưu tiên / Dừng / OT của bảng chi tiết PopupDetail) — đổi là tự lưu */
    $(document).on("click.qx", LUOI + " .qx [data-qx-ctmo]", function (e) {
        e.preventDefault(); e.stopPropagation(); var $li = $(this).closest("li"), $n = $li.next(".qx-ctsua");
        if ($n.length) { $n.remove(); $(this).attr("aria-expanded", "false").removeClass("is-on"); return; }
        $(this).attr("aria-expanded", "true").addClass("is-on");
        var w0 = $li.attr("data-w"), p0 = $li.attr("data-p"), ot = $li.attr("data-ot") === "1";
        var opt = function (ds, v) { return ds.map(function (o) { return "<option value='" + o[0] + "'" + (String(o[0]) === String(v) ? " selected" : "") + ">" + o[1] + "</option>"; }).join(""); };
        $li.after("<li class='qx-ctsua' data-for='" + E($li.attr("data-id")) + "'>" +
            "<label>Độ khó<select data-ct='Weight'>" + opt([[0.5, "0,5 · Rất nhỏ"], [1, "1 · Bình thường"], [2, "2 · Cao"], [3, "3 · Rất cao"], [5, "5 · Siêu cao"]], w0) + "</select></label>" +
            "<label>Ưu tiên<select data-ct='Priority'>" + opt([[1, "1 · Thấp"], [2, "2 · Trung bình"], [3, "3 · Cao"], [4, "4 · Khẩn"], [5, "5 · Rất khẩn"]], p0) + "</select></label>" +
            "<label class='qx-chk'><input type='checkbox' data-ct='BlockedFlag'" + ($li.attr("data-dung") === "1" ? " checked" : "") + "> Bị dừng</label>" +
            "<label class='qx-chk'><input type='checkbox' data-ct='IsOT'" + (ot ? " checked" : "") + "> OT</label>" +
            "<input type='text' data-ct='LyDoOT' maxlength='500' placeholder='Lý do OT (bắt buộc)' value='" + E($li.attr("data-lydo")) + "'" + (ot ? "" : " hidden") + ">" +
            "<button type='button' class='qx-nho qx-xoact' data-qx-xoact title='Xoá việc con (xoá mềm, có lịch sử)'><i class='far fa-trash-alt'></i>Xoá</button></li>");
    });
    $(document).on("click.qx", LUOI + " .qx [data-qx-xoact]", function (e) {
        e.preventDefault(); e.stopPropagation(); var $b = $(this), $s = $b.closest(".qx-ctsua"), $li = $s.prev("li"), c = chuDong($b); if (!c) return;
        if (!w.confirm("Xoá việc con «" + $.trim($li.find("[data-qx-ten], span").not(".qx-tick").first().text()) + "»?")) return;
        $b.prop("disabled", true);
        gui("/QuanLyCongViec/XlXoaChiTiet", { chiTietId: $s.attr("data-for") }).done(function () { bao(true, "Đã xoá việc con."); taiCT(c.$o, c.x.Id, true); })
            .fail(function (m) { bao(false, m); $b.prop("disabled", false); });
    });
    function ghiCT($el, truong, v, xong) {
        var id = $el.closest(".qx-ctsua").attr("data-for");
        return w.SBTuLuu.ghi([id], truong, v).done(function (r) {
            var kq = r && r.IsSuccess && Array.isArray(r.Data) ? r.Data[0] : null;
            if (kq && kq.Ok) { if (xong) xong(); bao(true, "Đã lưu."); } else bao(false, (kq && kq.Loi) || (r && r.Message) || "Chưa lưu được.");
        }).fail(function () { bao(false, "Mất kết nối — chưa lưu."); });
    }
    $(document).on("change.qx", LUOI + " .qx-ctsua select, " + LUOI + " .qx-ctsua input[type=checkbox]", function (e) {
        e.stopPropagation(); var $el = $(this), t = $el.attr("data-ct"), $s = $el.closest(".qx-ctsua"), $li = $s.prev("li");
        if (t === "IsOT") {
            var $l = $s.find("[data-ct=LyDoOT]");
            if (this.checked) { $l.prop("hidden", false).trigger("focus"); if (!$.trim($l.val())) return; }   // bật OT: lưu khi đã có lý do
            return ghiCT($el, "IsOT", String(this.checked), function () { $li.attr("data-ot", $el.prop("checked") ? 1 : 0); if (!$el.prop("checked")) $l.prop("hidden", true); });
        }
        var v = $el.is(":checkbox") ? String(this.checked) : $el.val();
        ghiCT($el, t, v, function () { $li.attr(t === "Weight" ? "data-w" : t === "Priority" ? "data-p" : "data-dung", $el.is(":checkbox") ? ($el.prop("checked") ? 1 : 0) : v); });
    }).on("keydown.qx", LUOI + " .qx-ctsua [data-ct=LyDoOT]", function (e) {
        e.stopPropagation(); if (e.key === "Enter") { e.preventDefault(); $(this).trigger("blur"); }
    }).on("blur.qx", LUOI + " .qx-ctsua [data-ct=LyDoOT]", function () {
        var $l = $(this), v = $.trim($l.val()), $s = $l.closest(".qx-ctsua"), $li = $s.prev("li"), $ot = $s.find("[data-ct=IsOT]");
        if (!$ot.prop("checked") || v === ($li.attr("data-lydo") || "")) return;
        if (!v) return bao(false, "Nhập lý do OT.");
        ghiCT($l, "LyDoOT", v, function () { $li.attr("data-lydo", v); if ($li.attr("data-ot") !== "1") ghiCT($l, "IsOT", "true", function () { $li.attr("data-ot", 1); }); });
    });

    /* sửa tên / ngày việc con tại chỗ (CapNhatTruongViecCon — chỉ AssignTo, máy chủ kiểm) */
    function suaTaiCho($el, truong, $i, hien) {
        var $li = $el.closest("li"), cu = $i.val(); $el.replaceWith($i); $i.trigger("focus"); if ($i.is("[type=text]")) $i.select();
        var xongSua = false, luu = function () {
            if (xongSua) return; var v = $.trim($i.val());
            if (!v || v === cu) { xongSua = true; $i.replaceWith($el); return; }
            xongSua = true; $i.prop("disabled", true);
            w.SBTuLuu.ghi([$li.attr("data-id")], truong, v).done(function (r) {
                var kq = r && r.IsSuccess && Array.isArray(r.Data) ? r.Data[0] : null;
                if (kq && kq.Ok) { hien(v); bao(true, "Đã lưu."); } else bao(false, (kq && kq.Loi) || (r && r.Message) || "Chưa lưu được.");
            }).fail(function () { bao(false, "Mất kết nối — chưa lưu."); }).always(function () { $i.replaceWith($el); });
        };
        $i.on("keydown", function (ev) { ev.stopPropagation(); if (ev.key === "Enter") { ev.preventDefault(); luu(); } else if (ev.key === "Escape") { xongSua = true; $i.replaceWith($el); } }).on("blur", luu).on("click", function (ev) { ev.stopPropagation(); });
    }
    $(document).on("click.qx", LUOI + " .qx [data-qx-ten]", function (e) {
        e.stopPropagation(); var $s = $(this);
        suaTaiCho($s, "TenCongViecCon", $("<input type='text' maxlength='500' class='qx-o-ten'>").val($s.text()), function (v) { $s.text(v); });
    });
    $(document).on("click.qx", LUOI + " .qx [data-qx-ngaycon]", function (e) {
        e.stopPropagation(); var $em = $(this);
        suaTaiCho($em, "NgayHoanThanh", $("<input type='date' class='qx-o-gio qx-o-ngay'>").val($em.attr("data-qx-ngaycon") || iso(new Date())), function (v) { $em.attr("data-qx-ngaycon", v).text(ngay(v)); });
    });
    $(document).on("click.qx", LUOI + " .qx [data-qx-kt]", function (e) {
        e.preventDefault(); e.stopPropagation();
        var tt = this.getAttribute("data-qx-kt"), loiId = $(this).closest("li").attr("data-id"), $o = $(this).closest("td"), g = luoi(), x = g && g.dataItem($o.closest("tr").prev("tr.k-master-row")); if (!x || !loiId) return;
        var chay = function (p) { return gui("/QuanLyCongViec/DuyetTestXuLy", $.extend({ loiId: loiId, thaoTac: tt }, p)).then(function (r) {
            var d0 = r.Data && (Array.isArray(r.Data) ? r.Data[0] : r.Data); if (d0 && (d0.Success === false || d0.Status === false)) return $.Deferred().reject(d0.Message || "Không thực hiện được.").promise();
            bao(true, (d0 && d0.Message) || "Đã cập nhật kiểm thử."); taiKT($o, x); }).fail(function (m) { bao(false, m); }); };
        if (tt === "FIX") return form($o, "<label>Đã sửa lỗi — nội dung sửa</label><input type='text' class='form-control form-control-sm' data-f='nd' placeholder='Đã sửa gì…'><div class='qx-dong'><label>Số giờ sửa</label><input type='number' step='0.25' min='0' class='form-control form-control-sm' data-f='gio' style='max-width:90px'></div>",
            function ($f) { return chay({ noiDung: $f.find("[data-f=nd]").val(), soGio: $f.find("[data-f=gio]").val() }).done(function () { $f.prop("hidden", true).empty(); }); });
        chay({});
    });
    function guiBL($o, x) {
        var $t = $o.find("[data-qx-bl] textarea"), chu = $.trim($t.val()); if (!chu) return;
        var html = "<p>" + E(chu).replace(/\n/g, "<br>") + "</p>"; $t.prop("disabled", true);
        gui("/PhanHoi_CongViec/Post", { ParentId: "", LienKetId: x.Id, NoiDungHtml: html }).done(function () {
            $t.val(""); $t.closest(".qx-viet").prop("hidden", true).prev("[data-qx-mobl]").prop("hidden", false); bao(true, "Đã gửi bình luận.");
            var nhac = function () { if (w.SBNHAC && w.SBNHAC.thongBao) w.SBNHAC.thongBao(x.Id, html); };
            if (w.SBNHAC) nhac(); else $.ajax({ url: "/js/sb-qlcv-nhacten.js", dataType: "script", cache: true }).done(nhac);
            $.getJSON("/QuanLyCongViec/XlChiTiet", { congViecId: x.Id, _: Date.now() }).done(function (r) { veBL($o, (r && r.Data && r.Data.BinhLuan) || []); });
        }).fail(function (m) { bao(false, m); }).always(function () { $t.prop("disabled", false); });
    }
    $(document).on("click.qx", LUOI + " .qx [data-qx-tick]", function (e) {
        e.preventDefault(); e.stopPropagation();
        var $li = $(this).closest("li"), idCon = $li.attr("data-id"), da = $li.hasClass("is-xong"), $b = $(this).prop("disabled", true);
        $li.toggleClass("is-xong", !da).find(".qx-tick i").attr("class", !da ? "fas fa-check-circle" : "far fa-circle");
        w.SBTuLuu.ghi([idCon], "TrangThaiId", da ? "3" : "6").done(function (r) {
            var kq = r && r.IsSuccess && Array.isArray(r.Data) ? r.Data[0] : null;
            if (!kq || !kq.Ok) { $li.toggleClass("is-xong", da).find(".qx-tick i").attr("class", da ? "fas fa-check-circle" : "far fa-circle"); bao(false, (kq && kq.Loi) || (r && r.Message) || "Chưa lưu được."); return; }
            var $ul = $li.closest("ul"), n = $ul.children().length, x2 = $ul.children(".is-xong").length;
            var $em2 = $li.closest("section").find("h4 em"); $em2.find("b").text(x2 + "/" + n); $em2.find(".qx-tien").toggleClass("is-du", x2 === n).attr("title", Math.round(x2 * 100 / n) + "% hoàn thành").find("u").css("width", Math.round(x2 * 100 / n) + "%");
            if (kq.SoGioThucTeCha != null) $li.closest(".qx").find("[data-qx-gio]").text(Number(kq.SoGioThucTeCha).toLocaleString("vi-VN", { maximumFractionDigits: 2 }));
        }).fail(function () { $li.toggleClass("is-xong", da).find(".qx-tick i").attr("class", da ? "fas fa-check-circle" : "far fa-circle"); bao(false, "Mất kết nối — chưa lưu."); }).always(function () { $b.prop("disabled", false); });
    });

    function vua() { var g = luoi(); if (!g) return; if (g.wrapper.hasClass("is-wmc")) { $(LUOI + " .qx").css({ width: "" }); return; } var wv = (g.content && g.content[0] ? g.content[0].clientWidth : $(LUOI).width()) - 46; $(LUOI + " .qx").css({ width: Math.max(320, wv) + "px" }); }
    /* ---------- gắn vào lưới ---------- */
    function gan() {
        var g = luoi(); if (!g || g.__qx) return; g.__qx = true;
        g.bind("detailInit", function (e) { var x = e.data; e.detailCell.empty(); veKhung(e.detailCell, x); vua(); });
        // thẻ mobile: nút «Xử lý» mở/đóng khung ngay dưới thẻ
        g.wrapper.off("click.qxmo").on("click.qxmo", "[data-qx-mo]", function (e) {
            e.preventDefault(); e.stopPropagation(); var $tr = $(this).closest("tr.k-master-row");
            if ($tr.hasClass("qx-mo")) g.collapseRow($tr); else g.expandRow($tr);
            $(this).attr("aria-expanded", $tr.hasClass("qx-mo") ? "true" : "false");
        });
        // đánh dấu dòng đang mở → vẽ đường line nối nút mở với khung chi tiết (không dùng :has vì chậm)
        g.bind("detailExpand", function (e) { e.masterRow.addClass("qx-mo"); g.wrapper.addClass("qx-co-mo"); e.masterRow.find(".k-hierarchy-cell a").attr({ title: "Thu gọn chi tiết (E)", "aria-label": "Thu gọn chi tiết", "aria-expanded": "true" }); });
        g.bind("detailCollapse", function (e) { e.masterRow.removeClass("qx-mo"); setTimeout(function () { g.wrapper.toggleClass("qx-co-mo", g.tbody.find("> tr.qx-mo").length > 0); }, 0); e.masterRow.find(".k-hierarchy-cell a").attr({ title: "Mở chi tiết, xử lý ngay trên dòng (E)", "aria-label": "Mở chi tiết", "aria-expanded": "false" }); });
        /* bảng rộng hơn màn hình (nhiều cột) → khung xử lý dính theo VÙNG ĐANG NHÌN của bảng, không chạy theo bề ngang cột */
        $(w).off("resize.qx").on("resize.qx", function () { clearTimeout(w.__qxVua); w.__qxVua = setTimeout(vua, 120); });
        g.bind("dataBound", function () {
            g.wrapper.removeClass("qx-co-mo");
            setTimeout(ganNutDong, 0);
            g.tbody.find("> tr.k-master-row > .k-hierarchy-cell > a").attr({ title: "Mở chi tiết, xử lý ngay trên dòng (E)", "aria-label": "Mở chi tiết", "aria-expanded": "false" });
            if (moLai) { var id = moLai; moLai = null; var it = $.grep(g.dataSource.view(), function (v) { return la(v.Id, id); })[0]; if (it) { var $tr = g.tbody.find("tr[data-uid='" + it.uid + "']"); if ($tr.length) g.expandRow($tr); } }
        });
        ganNutDong();
    }
    var n = 0, t = setInterval(function () { if (luoi()) { gan(); clearInterval(t); } else if (++n > 100) clearInterval(t); }, 300);
    /* phím E: mở / đóng khung xử lý của dòng đang chọn (J/K của thao tác nhanh) */
    document.addEventListener("keydown", function (e) {
        var tg = e.target; if (tg && (/^(INPUT|TEXTAREA|SELECT)$/.test(tg.tagName) || tg.isContentEditable)) return;
        if (e.ctrlKey || e.metaKey || e.altKey || (e.key !== "e" && e.key !== "E")) return;
        if ($(".k-window:visible, .modal.show:visible, .qn-k, #sbTaoNhanh").length) return;
        var g = luoi(), $r = $(LUOI + " tbody tr.qn-con").first(); if (!g || !$r.length) return;
        e.preventDefault(); e.stopImmediatePropagation();
        if ($r.next("tr.k-detail-row").is(":visible")) g.collapseRow($r); else g.expandRow($r);
    }, true);

    var CSS = "#gridData .qx{position:sticky;left:0;box-sizing:border-box;padding:10px 12px 12px;background:var(--bg-body, #fbfcfb);}" +
        "#gridData .qx-thanh{display:flex;flex-wrap:wrap;gap:6px;align-items:center;margin-bottom:8px;}" +
        "#gridData .qx-nut{display:inline-flex;align-items:center;gap:6px;height:32px;padding:0 12px;border:1px solid var(--border-color, #dfe4e1);border-radius:8px;background:var(--bg-card, #fff);color:var(--text-main, #33403a);font-size:13px;font-weight:500;white-space:nowrap;}" +
        "#gridData .qx-nut:hover{border-color:var(--primary-color,#2e7d4f);color:var(--primary-color,#2e7d4f);}#gridData .qx-nut.is-chinh{background:var(--primary-color,#2e7d4f);border-color:var(--primary-color,#2e7d4f);color:var(--primary-color-contrast,#fff);}#gridData .qx-nut.qx-phai{margin-left:auto;}" +
        "#gridData .qx-quyen{color:var(--text-muted,#8a958f);font-size:12px;}" +
        "#gridData .qx-form{display:flex;flex-direction:column;gap:6px;margin:0 0 10px;padding:10px;border:1px solid var(--border-color, #e3e8e5);border-radius:10px;background:var(--bg-card, #fff);max-width:640px;}#gridData .qx-form label{margin:0;font-size:12px;font-weight:600;color:var(--color-label, #55625c);}" +
        "#gridData .qx-form__nut,#gridData .qx-dong{display:flex;gap:6px;align-items:center;flex-wrap:wrap;}#gridData .qx-ot{display:inline-flex;gap:4px;align-items:center;font-weight:500!important;}" +
        "#gridData .qx-thanh .qx-sn{display:inline-flex;align-items:center;gap:6px;min-height:41px;padding:0 4px 0 10px;border:1px solid var(--border-color, #e3e8e5);border-radius:10px;background:var(--bg-card, #fff);font-size:13px;color:var(--color-label, #4b5752);margin:0 6px 6px 0;}#gridData .qx-sn i{color:var(--text-muted, #7b8782);}#gridData .qx-sn span{white-space:nowrap;}#gridData .qx-sn input,#gridData .qx-sn select{height:34px;border:0;background:var(--bg-body, #f6f8f7);border-radius:8px;padding:0 8px;font:inherit;color:var(--text-main, #1f2a25);max-width:220px;}#gridData .qx-sn input:focus,#gridData .qx-sn select:focus{outline:2px solid var(--primary-color,#2e7d4f);}" +
        "#gridData .qx-luoi{display:grid;grid-template-columns:minmax(0,1fr);gap:10px;align-items:start;}#gridData .qx-cot{display:flex;flex-direction:column;gap:10px;min-width:0;}" +
        "#gridData .qx-dau{display:flex;align-items:center;gap:12px;margin:0 0 8px;}#gridData .qx-dau .qx-luong{flex:1 1 auto;min-width:0;margin:0!important;}#gridData .qx-meta{display:flex;align-items:center;gap:6px;flex:0 1 auto;flex-wrap:wrap;justify-content:flex-end;margin-left:auto;}#gridData .qx-thanh .qx-meta{order:9;flex:1 1 100%;justify-content:flex-start;margin:2px 0 0;padding-top:8px;border-top:1px dashed var(--border-color, #e6eae8);}#gridData .qx-dau{padding:2px 4px 4px;}#gridData .qx-them button{flex:0 0 30px;width:30px;height:30px;padding:0;border-radius:7px;}" +
        "#gridData .qx-chip{display:inline-flex;align-items:center;gap:5px;height:26px;padding:0 9px;border:1px solid var(--border-color, #e3e8e5);border-radius:999px;background:var(--bg-card, #fff);font-size:12px;color:var(--color-label, #4a5751);white-space:nowrap;}#gridData .qx-chip>i{color:var(--text-muted,#8a958f);font-size:11.5px;}#gridData .qx-chip b{font-weight:700;color:var(--text-main, #26322c);}#gridData .qx-chip.is-do{color:var(--color-danger-text, #b03a2e);border-color:var(--color-danger,#f2c9c4);background:var(--color-danger-bg,#fdf3f2);}#gridData .qx-chip.is-do>i{color:var(--color-danger-text, #b03a2e);}#gridData .qx-chip-td .qx-td{flex:0 0 56px;min-width:56px;height:5px;}" +
        "#gridData .qx-luong{display:flex;margin:0 0 10px;padding:0;list-style:none;font-size:12px;}#gridData .qx-luong li{flex:1 1 0;position:relative;padding:5px 8px 5px 16px;background:var(--bg-body,#eef1ef);color:var(--text-muted, #7b8782);text-align:center;white-space:nowrap;clip-path:polygon(0 0,calc(100% - 10px) 0,100% 50%,calc(100% - 10px) 100%,0 100%,10px 50%);}#gridData .qx-luong li:first-child{clip-path:polygon(0 0,calc(100% - 10px) 0,100% 50%,calc(100% - 10px) 100%,0 100%);border-radius:6px 0 0 6px;}" +
        "#gridData .qx-luong li.is-qua{background:color-mix(in srgb,var(--primary-color,#2e7d4f) 18%,#fff);color:var(--primary-color,#2e7d4f);}#gridData .qx-luong li.is-dang{background:var(--primary-color,#2e7d4f);color:var(--primary-color-contrast,#fff);font-weight:600;}" +
        "#gridData .qx-them{display:flex;gap:4px;align-items:center;margin-bottom:6px;}#gridData .qx-them input{height:30px;border:1px solid var(--border-color, #dfe4e1);border-radius:7px;padding:0 8px;font-size:13px;min-width:0;}#gridData .qx-them{flex-wrap:wrap;}#gridData .qx-them [data-f=ten]{flex:1 1 100%;}#gridData .qx-them label{display:inline-flex;align-items:center;gap:3px;margin:0;font-size:12px;}#gridData .qx-them button{margin-left:auto;}#gridData .qx-them [data-f=gio]{width:62px;}#gridData .qx-them [data-f=ngay]{width:136px;}#gridData .qx-them label{display:inline-flex;gap:3px;align-items:center;margin:0;font-size:12px;white-space:nowrap;}#gridData .qx-them button{width:30px;height:30px;border:0;border-radius:7px;background:var(--primary-color,#2e7d4f);color:var(--primary-color-contrast,#fff);}" +
        "#gridData .qx-sua-gio{cursor:pointer;border:1px dashed transparent;}#gridData .qx-sua-gio:hover{border-color:var(--primary-color,#2e7d4f);}#gridData .qx-o-gio{width:58px;height:24px;font-size:12px;border:1px solid var(--primary-color,#2e7d4f);border-radius:5px;padding:0 4px;}" +
        "#gridData .qx-mini{margin-left:4px;height:24px;padding:0 8px;border:1px solid var(--border-color, #dfe4e1);border-radius:6px;background:var(--bg-card, #fff);color:var(--text-main, #33403a);font-size:11.5px;white-space:nowrap;}#gridData .qx-mini:hover{border-color:var(--primary-color,#2e7d4f);color:var(--primary-color,#2e7d4f);}#gridData .qx h4 .qx-mini{margin-left:6px;}" +
        "#gridData .qx-kt li{display:flex;align-items:center;gap:6px;padding:4px 2px;border-bottom:1px solid var(--border-color, #f2f4f3);font-size:13px;}#gridData .qx-kt li span{flex:1 1 auto;min-width:0;}#gridData .qx-kt small{display:block;color:var(--text-muted,#95a09b);font-size:11px;}" +
        "#gridData .qx-kq{flex:0 0 auto;font-size:11px;padding:1px 6px;border-radius:5px;}#gridData .qx-kq.is-ok{background:var(--color-success-bg,#e8f6ee);color:var(--color-success-text, #2c7a4b);}#gridData .qx-kq.is-loi{background:var(--color-danger-bg,#fdeaea);color:var(--color-danger-text, #b03a2e);}#gridData .qx-kq.is-cho{background:var(--warning-bg, #fff1d6);color:var(--color-warning-text, #9a5b00);}" +
        "#gridData .qx-luoi section{padding:10px 12px;border:1px solid var(--border-color, #edf0ee);border-radius:10px;background:var(--bg-card, #fff);min-width:0;}" +
        "#gridData .qx h4{display:flex;align-items:center;gap:7px;margin:0 0 8px;font-size:13px;font-weight:700;color:var(--text-main, #33403a);}#gridData .qx h4 i{color:var(--primary-color,#2e7d4f);}#gridData .qx h4 em{margin-left:auto;font-style:normal;color:var(--text-muted, #7b8782);font-size:12px;}" +
        "#gridData .qx dl{display:grid;grid-template-columns:86px 1fr;gap:4px 8px;margin:0;font-size:13px;}#gridData .qx dt{color:var(--text-muted, #7b8782);font-weight:500;}#gridData .qx dd{margin:0;display:flex;align-items:center;gap:6px;flex-wrap:wrap;}#gridData .qx dd.is-do{color:var(--color-danger-text, #c0392b);font-weight:600;}" +
        "#gridData .qx-the{font-size:11px;padding:1px 6px;border-radius:5px;background:var(--primary-subtle,#eef3ff);color:var(--primary-color, #3c55b8);}#gridData .qx-the.is-cam{background:var(--warning-bg, #fff1d6);color:var(--color-warning-text, #9a5b00);}#gridData .qx-the.is-do{background:var(--color-danger-bg,#fdeaea);color:var(--color-danger-text, #b03a2e);}" +
        "#gridData .qx-td,#gridData .qx-tien{flex:1 1 auto;display:block;height:6px;border-radius:6px;background:var(--bg-body,#eef1ef);overflow:hidden;min-width:60px;}#gridData .qx-td u,#gridData .qx-tien u{display:block;height:100%;background:var(--primary-color,#2e7d4f);}#gridData .qx-tien{margin-bottom:6px;}" +
        "#gridData .qx-cho{height:40px;border-radius:8px;background:linear-gradient(90deg,#f2f4f3 25%,#e8ecea 37%,#f2f4f3 63%);background-size:400% 100%;animation:qxCho 1.2s ease infinite;}@keyframes qxCho{0%{background-position:100% 0}100%{background-position:0 0}}" +
        "#gridData .qx-trong{margin:0;color:var(--text-muted,#95a09b);font-size:13px;}#gridData .qx ul{list-style:none;margin:0;padding:0;max-height:220px;overflow:auto;}" +
        "#gridData .qx-ct li{display:flex;align-items:center;gap:6px;padding:4px 2px;border-bottom:1px solid var(--border-color, #f2f4f3);font-size:13px;}#gridData .qx-ct li span{flex:1 1 auto;min-width:0;}#gridData .qx-ct li.is-xong span{text-decoration:none;}" +
        "#gridData .qx-ct em{font-style:normal;font-size:11px;color:var(--text-muted, #6b7772);background:var(--bg-body, #f3f5f4);padding:0 5px;border-radius:4px;}#gridData .qx-tick{width:22px;height:22px;padding:0;border:0;background:none;color:var(--text-muted,#b8c1bd);font-size:15px;}#gridData .qx-ct li.is-xong .qx-tick{color:var(--primary-color,#2e7d4f);}" +
        "#gridData .qx-viet{display:flex;gap:6px;margin-bottom:6px;}#gridData .qx-viet textarea{flex:1 1 auto;min-height:36px;padding:6px 8px;border:1px solid var(--border-color, #dfe4e1);border-radius:8px;font-size:13px;resize:vertical;}#gridData .qx-viet button{flex:0 0 36px;border:0;border-radius:8px;background:var(--primary-color,#2e7d4f);color:var(--primary-color-contrast,#fff);}" +
        "#gridData .qx-bl li{padding:4px 0;border-bottom:1px solid var(--border-color, #f2f4f3);font-size:13px;}#gridData .qx-bl small{margin-left:6px;color:var(--text-muted,#95a09b);font-size:11px;}#gridData .qx-bl p{margin:2px 0 0;color:var(--text-main, #33403a);white-space:pre-wrap;word-break:break-word;}" +
        "#gridData .qx-duyet{font-weight:700;}html body #gridData td .btn-group>.btn.qx-an{display:none!important;}" +
        /* chọn trạng thái trên thanh bước */
        "#gridData .qx-luong li>button{all:unset;display:block;width:100%;cursor:pointer;border-radius:4px;}#gridData .qx-luong.is-chon li:not(.is-dang):not(.is-qua) button{color:var(--primary-color,#2e7d4f);font-weight:600;}" +
        "#gridData .qx-luong li>button:hover{text-decoration:underline;text-underline-offset:3px;}#gridData .qx-luong li>button:focus-visible{outline:2px solid var(--primary-color,#2e7d4f);outline-offset:-2px;}#gridData .qx-luong li>button[disabled]{opacity:.6;cursor:progress;}" +
        /* tệp: bấm là xem ngay */
        "#gridData .qx-tep{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:6px;max-height:232px!important;}#gridData .qx-tep li{border:0!important;padding:0!important;}" +
        "#gridData .qx-tep button{display:flex;align-items:center;gap:8px;width:100%;height:46px;padding:4px 8px;border:1px solid var(--border-color, #e6eae8);border-radius:8px;background:var(--bg-card, #fff);text-align:left;cursor:zoom-in;}#gridData .qx-tep button:hover{border-color:var(--primary-color,#2e7d4f);background:var(--bg-body, #f7faf8);}" +
        "#gridData .qx-tep button.is-mat{opacity:.55;}#gridData .qx-tep img{flex:0 0 34px;width:34px;height:34px;object-fit:cover;border-radius:5px;}#gridData .qx-tep i{flex:0 0 34px;font-size:22px;text-align:center;color:var(--text-muted, #7b8782);}" +
        "#gridData .qx-tep i[data-l=pdf]{color:var(--color-danger-text, #c0392b);}#gridData .qx-tep i[data-l=van]{color:var(--primary-color, #2b5797);}#gridData .qx-tep i[data-l=bang]{color:var(--color-success-text, #1e7145);}#gridData .qx-tep i[data-l=chieu]{color:#d24726;}#gridData .qx-tep i[data-l=anh]{color:#8e44ad;}" +
        "#gridData .qx-tep span{min-width:0;display:flex;flex-direction:column;}#gridData .qx-tep b{font-size:12px;font-weight:600;color:var(--text-main, #33403a);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}#gridData .qx-tep b small{font-weight:400;color:var(--text-muted,#95a09b);}#gridData .qx-tep span>small{font-size:10.5px;color:var(--text-muted,#95a09b);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}" +
        "#gridData .qx-keo{display:flex;align-items:center;justify-content:center;gap:8px;margin:0 0 8px;padding:8px;border:1.5px dashed var(--border-color-second, #cfd7d3);border-radius:8px;color:var(--text-muted, #7b8782);font-size:12px;cursor:pointer;}#gridData .qx-keo:hover,#gridData [data-qx-tep].is-keo .qx-keo{border-color:var(--primary-color,#2e7d4f);color:var(--primary-color,#2e7d4f);background:var(--bg-body, #f3f9f5);}" +
        "#gridData [data-qx-tep].is-tai .qx-keo{pointer-events:none;opacity:.7;}#gridData .qx-hetTep{margin:6px 0 0!important;}" +
        /* kiểm thử nhanh */
        "#gridData .qx-ktnhanh{display:flex;flex-wrap:wrap;gap:4px;align-items:center;margin:0 0 8px;padding:6px;border:1px solid var(--border-color, #e6eae8);border-radius:8px;background:var(--bg-body, #fafbfa);}#gridData .qx-ktnhanh[hidden]{display:none;}" +
        "#gridData .qx-ktnhanh select,#gridData .qx-ktnhanh input[type=text],#gridData .qx-ktnhanh input[type=number],#gridData .qx-ktnhanh textarea{height:30px;border:1px solid var(--border-color, #dfe4e1);border-radius:7px;padding:0 8px;font-size:13px;min-width:0;background:var(--bg-card, #fff);}" +
        "#gridData .qx-ktnhanh select[data-f=ct]{flex:1 1 100%;}#gridData .qx-ktnhanh [data-f=ten]{flex:1 1 140px;}#gridData .qx-ktnhanh [data-f=gio]{width:62px;}#gridData .qx-ktnhanh textarea{flex:1 1 100%;padding-top:5px;resize:vertical;}#gridData .qx-ktnhanh select[hidden]{display:none;}" +
        "#gridData .qx-kqchon{display:inline-flex;border:1px solid var(--border-color, #dfe4e1);border-radius:7px;overflow:hidden;}#gridData .qx-kqchon label{margin:0;cursor:pointer;}#gridData .qx-kqchon input{position:absolute;opacity:0;pointer-events:none;}#gridData .qx-kqchon b{display:block;height:28px;line-height:28px;padding:0 10px;font-size:12px;font-weight:600;color:var(--text-muted, #7b8782);background:var(--bg-card, #fff);}" +
        "#gridData .qx-kqchon input:checked+b.is-ok{background:var(--success-color, #2c7a4b);color:var(--primary-color-contrast,#fff);}#gridData .qx-kqchon input:checked+b.is-loi{background:var(--danger-color, #b03a2e);color:var(--primary-color-contrast,#fff);}#gridData .qx-kqchon input:focus-visible+b{outline:2px solid var(--primary-color,#2e7d4f);}" +
        "#gridData .qx-ktfile{display:inline-flex;align-items:center;gap:3px;height:30px;margin:0;padding:0 9px;border:1px solid var(--border-color, #dfe4e1);border-radius:7px;background:var(--bg-card, #fff);color:var(--text-muted, #7b8782);cursor:pointer;}#gridData .qx-ktfile.co{border-color:var(--primary-color,#2e7d4f);color:var(--primary-color,#2e7d4f);font-weight:600;}#gridData .qx-ktnhanh .qx-nut{height:30px;}" +
        /* nút mở chi tiết: chevron trong ô vuông bo góc, xoay khi mở; đường line nối dòng ↔ khung chi tiết */
        "#gridData tr.k-master-row>td.k-hierarchy-cell{position:relative;text-align:center;vertical-align:middle;}" +
        "#gridData tr.k-master-row>td.k-hierarchy-cell>a.k-icon{position:relative;z-index:1;display:inline-flex;align-items:center;justify-content:center;width:26px;height:26px;margin:0;border:1px solid var(--border-color-second, #d5ddd9)!important;border-radius:7px!important;background:var(--bg-card, #fff)!important;font-size:0!important;line-height:0!important;color:var(--primary-color,#2e7d4f)!important;box-shadow:0 1px 2px rgba(16,24,20,.06);transition:background .15s,border-color .15s,box-shadow .15s;}" +
        "#gridData tr.k-master-row>td.k-hierarchy-cell>a.k-icon::before{content:''!important;display:block;width:7px;height:7px;border:solid currentColor;border-width:0 2px 2px 0;transform:translateX(-1px) rotate(-45deg);transition:transform .18s ease;}" +
        "#gridData tr.k-master-row>td.k-hierarchy-cell>a.k-icon:hover{border-color:var(--primary-color,#2e7d4f)!important;box-shadow:0 0 0 3px color-mix(in srgb,var(--primary-color,#2e7d4f) 15%,transparent);}" +
        "#gridData tr.k-master-row>td.k-hierarchy-cell>a.k-i-collapse,#gridData tr.k-master-row.qx-mo>td.k-hierarchy-cell>a.k-icon{background:var(--primary-color,#2e7d4f)!important;border-color:var(--primary-color,#2e7d4f)!important;color:var(--primary-color-contrast,#fff)!important;}" +
        "#gridData tr.k-master-row>td.k-hierarchy-cell>a.k-i-collapse::before,#gridData tr.k-master-row.qx-mo>td.k-hierarchy-cell>a.k-icon::before{transform:translateY(-2px) rotate(45deg);}" +
        "#gridData tr.k-master-row.qx-mo>td{border-bottom-color:transparent!important;}#gridData tr.k-master-row.qx-mo{background:color-mix(in srgb,var(--primary-color,#2e7d4f) 5%,#fff);}" +
        "#gridData .qx-sua-ten{cursor:text;border-radius:4px;padding:0 2px;}#gridData .qx-sua-ten:hover{background:var(--bg-body, #f3f6f4);box-shadow:inset 0 -1px 0 var(--primary-color,#2e7d4f);}#gridData .qx-o-ten{flex:1 1 auto;min-width:0;height:24px;font-size:13px;border:1px solid var(--primary-color,#2e7d4f);border-radius:5px;padding:0 6px;}#gridData .qx-o-ngay{width:128px!important;}" +
        /* thanh bước kiểu chấm – đường mảnh (thay mũi tên khối) */
        "#gridData .qx-luong{display:flex;gap:0;font-size:11.5px;}#gridData .qx-luong li,#gridData .qx-luong li:first-child,#gridData .qx-luong li.is-qua,#gridData .qx-luong li.is-dang{flex:1 1 0;position:relative;padding:17px 2px 0;background:none!important;clip-path:none!important;border-radius:0;color:var(--text-muted,#9aa4a0);font-weight:500;text-align:center;white-space:nowrap;}" +
        "#gridData .qx-luong li::before{content:'';position:absolute;top:3px;left:50%;width:11px;height:11px;margin-left:-5.5px;border-radius:50%;background:var(--bg-card,#fff);border:2px solid var(--border-color,#cfd7d3);z-index:1;box-sizing:border-box;}" +
        "#gridData .qx-luong li::after{content:'';position:absolute;top:8px;left:-50%;width:100%;height:2px;background:var(--bg-body,#e3e8e5);}#gridData .qx-luong li:first-child::after{display:none;}" +
        "#gridData .qx-luong li.is-qua{color:var(--color-label, #4a5751);}#gridData .qx-luong li.is-qua::before{background:var(--primary-color,#2e7d4f);border-color:var(--primary-color,#2e7d4f);}#gridData .qx-luong li.is-qua::after,#gridData .qx-luong li.is-dang::after{background:var(--primary-color,#2e7d4f);}" +
        "#gridData .qx-luong li.is-dang{color:var(--primary-color,#2e7d4f);font-weight:700;}#gridData .qx-luong li.is-dang::before{top:1px;width:15px;height:15px;margin-left:-7.5px;border:4px solid var(--primary-color,#2e7d4f);box-shadow:0 0 0 3px color-mix(in srgb,var(--primary-color,#2e7d4f) 16%,transparent);}" +
        "#gridData .qx-luong li>button{padding:0 4px;}#gridData .qx-luong.is-chon li:not(.is-dang):not(.is-qua)>button{color:var(--primary-color,#2e7d4f);font-weight:600;}#gridData .qx-luong li.co-bam::before{border-color:var(--primary-color,#2e7d4f);border-style:dashed;}" +
        "#gridData .qx-mobl{display:flex;align-items:center;gap:7px;width:100%;height:34px;margin:0 0 8px;padding:0 10px;border:1px dashed var(--border-color-second, #d5ddd9);border-radius:8px;background:var(--bg-body, #fafbfa);color:var(--text-muted,#8a958f);font-size:13px;text-align:left;cursor:text;}#gridData .qx-mobl:hover{border-color:var(--primary-color,#2e7d4f);color:var(--primary-color,#2e7d4f);}#gridData .qx-mobl[hidden],#gridData .qx-viet[hidden]{display:none;}" +
        "#gridData .qx-chip-tt{font-weight:600;color:var(--text-main, #33403a);}#gridData .qx-chip-tt>i{font-size:8px;color:var(--text-muted,#9aa4a0);}#gridData .qx-chip-tt.is-b1>i{color:var(--primary-color, #3c55b8);}#gridData .qx-chip-tt.is-b2>i{color:var(--color-success-text, #2e7d4f);}#gridData .qx-chip-tt.is-b3>i{color:var(--color-warning-text, #c57d0a);}#gridData .qx-chip-tt.is-b4>i{color:var(--color-success-text, #2c7a4b);}#gridData .qx-chip-tt.is-b0>i{color:var(--color-warning-text, #9a5b00);}#gridData .qx-meta .qx-mini{margin:0;height:26px;}" +
        /* thanh trạng thái gọn: nhãn trạng thái dạng viên màu nhạt (bấm để đổi), các thông tin còn lại là chữ + biểu tượng, ngăn bằng vạch mảnh */
        "#gridData .qx-thanh .qx-meta{gap:0;row-gap:4px;padding-top:7px;border-top:1px solid var(--border-color, #eef1ef);}#gridData .qx-meta .qx-chip{height:24px;padding:0 12px;border:0;border-left:1px solid var(--border-color, #e3e8e5);border-radius:0;background:none;color:var(--color-label, #55625c);font-size:13px;}#gridData .qx-meta .qx-tt+.qx-chip,#gridData .qx-meta>.qx-chip:first-child{border-left:0;padding-left:2px;}" +
        "#gridData .qx-meta .qx-chip.is-do{background:none;color:var(--color-danger-text, #b03a2e);font-weight:600;}#gridData .qx-meta .qx-chip-td .qx-td{flex:0 0 52px;min-width:52px;height:5px;background:var(--bg-body,#e9edeb);}" +
        "#gridData .qx-tt{display:inline-flex;align-items:center;gap:7px;height:26px;margin-right:6px;padding:0 10px 0 9px;border:0;border-radius:7px;font-size:13px;font-weight:700;white-space:nowrap;--c:#6b7772;color:var(--c);background:color-mix(in srgb,var(--c) 11%,#fff);}" +
        "#gridData .qx-tt.is-b0{--c:#b26a00;}#gridData .qx-tt.is-b1{--c:#3c55b8;}#gridData .qx-tt.is-b2{--c:var(--primary-color,#2e7d4f);}#gridData .qx-tt.is-b3{--c:#a45a00;}#gridData .qx-tt.is-b4{--c:#2c7a4b;}" +
        "#gridData .qx-tt__dot{width:7px;height:7px;border-radius:50%;background:var(--c);box-shadow:0 0 0 3px color-mix(in srgb,var(--c) 22%,transparent);}#gridData .qx-tt__mo{font-size:9.5px;opacity:.7;margin-left:1px;}" +
        "#gridData button.qx-tt{cursor:pointer;}#gridData button.qx-tt:hover{background:color-mix(in srgb,var(--c) 18%,#fff);}#gridData button.qx-tt:focus-visible{outline:2px solid var(--c);outline-offset:1px;}" +
        /* hàng 1: thông tin (trái) + khoá/Tệp/Mở (phải) trên một dòng; hàng 2: thao tác (chỉ khi có) */
        "#gridData .qx-dong1{display:flex;align-items:center;gap:10px;margin:0 0 8px;padding:0 0 7px;border-bottom:1px solid var(--border-color, #eef1ef);}#gridData .qx-dong1 .qx-meta{flex:1 1 auto;min-width:0;margin:0!important;padding:0!important;border:0!important;order:0;}" +
        "#gridData .qx-goc{display:flex;align-items:center;gap:4px;flex:0 0 auto;}#gridData .qx-nho{display:inline-flex;flex:0 0 auto;white-space:nowrap;align-items:center;gap:5px;height:26px;padding:0 9px;border:1px solid var(--border-color, #e3e8e5);border-radius:7px;background:var(--bg-card, #fff);color:var(--color-label, #4a5751);font-size:12px;font-weight:500;}#gridData .qx-nho:hover{border-color:var(--primary-color,#2e7d4f);color:var(--primary-color,#2e7d4f);}#gridData .qx-nho i{font-size:11px;}" +
        "#gridData .qx-khoa{display:inline-flex;align-items:center;gap:5px;height:24px;padding:0 8px;border-radius:6px;background:var(--bg-body,#f1f3f2);color:var(--text-muted, #7b8782);font-size:11.5px;font-weight:600;cursor:help;}#gridData .qx-khoa[hidden]{display:none;}#gridData .qx-khoa i{font-size:10px;}" +
        "#gridData .qx-thanh{margin:0 0 10px;}" +
        "#gridData .qx-them{display:flex;flex-wrap:wrap;gap:4px;align-items:center;}#gridData .qx-them select{height:30px;border:1px solid var(--border-color, #dfe4e1);border-radius:7px;padding:0 6px;font-size:13px;background:var(--bg-card, #fff);}" +
        "#gridData .qx-them .qx-them__them,#gridData .qx-them .qx-them__luu{flex:0 0 30px;width:30px;height:30px;padding:0;border:1px solid var(--border-color, #dfe4e1);border-radius:7px;background:var(--bg-card, #fff);color:var(--text-muted, #6b7772);}#gridData .qx-them .qx-them__luu{margin-left:0;background:var(--primary-color,#2e7d4f);border-color:var(--primary-color,#2e7d4f);color:var(--primary-color-contrast,#fff);}#gridData .qx-them .qx-them__them.is-on{border-color:var(--primary-color,#2e7d4f);color:var(--primary-color,#2e7d4f);}" +
        "#gridData .qx-them__phu{flex:1 1 100%;display:flex;flex-wrap:wrap;gap:6px 10px;align-items:center;padding:6px 8px;border:1px solid var(--border-color, #edf0ee);border-radius:8px;background:var(--bg-body, #fafbfa);}#gridData .qx-them__phu[hidden]{display:none;}#gridData .qx-them__phu>label{display:inline-flex;align-items:center;gap:5px;margin:0;font-size:12px;color:var(--text-muted, #6b7772);font-weight:500;}#gridData .qx-them__phu [data-f=lydoot]{flex:1 1 180px;}#gridData .qx-them__phu [data-f=lydoot][hidden]{display:none;}#gridData .qx-nho.is-on{border-color:var(--primary-color,#2e7d4f);color:var(--primary-color,#2e7d4f);}" +
        "#gridData .qx-nhan{flex:0 0 auto;font-size:10.5px;font-weight:700;padding:0 5px;border-radius:4px;background:var(--bg-body,#eef1ef);color:var(--color-label, #55625c);line-height:17px;}#gridData .qx-nhan.is-do{background:var(--color-danger-bg,#fdeaea);color:var(--color-danger-text, #b03a2e);}#gridData .qx-nhan.is-cam{background:var(--warning-bg, #fff1d6);color:var(--color-warning-text, #9a5b00);}#gridData .qx-nhan.is-uu{background:var(--primary-subtle,#eef3ff);color:var(--primary-color, #3c55b8);}" +
        "#gridData .qx-ctmo{flex:0 0 24px;width:24px;height:22px;padding:0;border:0;border-radius:5px;background:none;color:var(--text-muted,#9aa4a0);opacity:.55;}#gridData .qx-ct li:hover .qx-ctmo,#gridData .qx-ctmo.is-on,#gridData .qx-ctmo:focus-visible{opacity:1;}#gridData .qx-ctmo:hover,#gridData .qx-ctmo.is-on{background:var(--bg-body,#eef1ef);color:var(--primary-color,#2e7d4f);}" +
        "#gridData .qx-ct li.qx-ctsua{display:flex;flex-wrap:wrap;gap:6px 10px;align-items:center;margin:0 0 4px 26px;padding:6px 8px;border:1px solid var(--border-color, #edf0ee)!important;border-radius:8px;background:var(--bg-body, #fafbfa);}#gridData .qx-ctsua label{display:inline-flex;align-items:center;gap:5px;margin:0;font-size:12px;color:var(--text-muted, #6b7772);font-weight:500;}#gridData .qx-ctsua select,#gridData .qx-ctsua input[type=text]{height:28px;border:1px solid var(--border-color, #dfe4e1);border-radius:6px;padding:0 6px;font-size:12px;background:var(--bg-card, #fff);}#gridData .qx-ctsua input[type=text]{flex:1 1 160px;}#gridData .qx-ctsua [hidden]{display:none;}" +
        "#gridData .qx{margin-bottom:31px;text-align:left;}#gridData .qx .qx-luoi section{margin:0!important;}#gridData tr.k-detail-row>td.k-hierarchy-cell,#gridData tr.k-detail-row>td.k-group-cell{background:var(--bg-body, #f4f6f5)!important;border-color:#f4f6f5!important;}" +
        "#gridData .qx-dau{margin:0 0 6px;padding:2px 4px 2px;}#gridData .qx-xoact{margin-left:auto;color:var(--color-danger-text, #b03a2e);}#gridData .qx-xoact:hover{border-color:var(--danger-color, #b03a2e)!important;color:var(--color-danger-text, #b03a2e)!important;}" +
        "#gridData .qx-luong li.is-loi.is-dang{color:var(--color-danger-text, #b03a2e);}#gridData .qx-luong li.is-loi.is-dang::before{border-color:var(--danger-color, #b03a2e);box-shadow:0 0 0 3px rgba(176,58,46,.16);}#gridData .qx-luong li.is-loi.is-qua::before{background:var(--color-danger,#d9776c);border-color:var(--color-danger,#d9776c);}" +
        "#gridData .qx-luong li.is-nhanh{color:var(--text-muted,#b8c1bd);}#gridData .qx-luong li.is-nhanh::before{border-style:dashed;}#gridData .qx-luong li.is-bo::before{background:var(--bg-body,#f1f3f2);border-color:var(--border-color, #dfe4e1);}#gridData .qx-luong li.is-bo{text-decoration:line-through;text-decoration-color:var(--border-color,#d5ddd9);}#gridData .qx-luong small{font-weight:500;opacity:.85;}" +
        /* máy tính: khung chi tiết là một thẻ trắng nổi trên nền xám nhạt của dòng chi tiết */
        "@media (min-width:768px){#gridData tr.k-detail-row>td.k-detail-cell{padding:10px 14px 0 4px!important;background:var(--bg-body, #f4f6f5)!important;}#gridData .qx{padding:14px 16px 12px;background:var(--bg-card, #fff);border:1px solid var(--border-color, #e3e8e5);border-radius:12px;box-shadow:0 2px 12px rgba(16,24,20,.06);}" +
        "#gridData .qx .qx-luoi section{background:var(--bg-body, #fbfcfb);border-color:var(--border-color, #eef1ef);}#gridData tr.k-master-row.qx-mo>td{background:var(--bg-body, #f4f6f5)!important;}}" +
        "#gridData .qx-them{padding:8px;border:1px solid var(--border-color, #e6eae8);border-radius:9px;background:var(--bg-card, #fff);margin-bottom:8px;}#gridData .qx-them__phu{flex:1 1 auto;padding:0;border:0;background:none;gap:6px 10px;}#gridData .qx-them>label{margin-right:4px;}" +
        "#gridData .qx-them__nut{flex:0 0 auto;display:inline-flex;align-items:center;gap:6px;height:30px;margin-left:auto;padding:0 12px;border:0;border-radius:7px;background:var(--primary-color,#2e7d4f);color:var(--primary-color-contrast,#fff);font-size:13px;font-weight:600;}#gridData .qx-them__nut:disabled{opacity:.6;}#gridData .qx-them .qx-them__nut,#gridData .qx-them .qx-nho{width:auto!important;flex:0 0 auto!important;padding:0 10px!important;}#gridData .qx-them .qx-nho{background:var(--bg-card, #fff)!important;color:var(--color-label, #4a5751)!important;border:1px solid var(--border-color, #e3e8e5)!important;height:30px;}#gridData .qx-them .qx-nho.is-on{color:var(--primary-color,#2e7d4f)!important;border-color:var(--primary-color,#2e7d4f)!important;}" +
        "#gridData .qx-ktnhanh{display:flex;flex-wrap:wrap;gap:6px 10px;align-items:center;padding:8px;border:1px solid var(--border-color, #e6eae8);border-radius:9px;background:var(--bg-card, #fff);}#gridData .qx-ktnhanh [data-f=ten],#gridData .qx-ktnhanh textarea{flex:1 1 100%;}#gridData .qx-kt__o{display:inline-flex;align-items:center;gap:5px;margin:0;font-size:12px;color:var(--text-muted, #6b7772);font-weight:500;}#gridData .qx-kt__o[hidden],#gridData .qx-ktnhanh [hidden]{display:none!important;}" +
        "#gridData .qx-kt__o:first-child{flex:1 1 100%;}#gridData .qx-kt__o:first-child select{flex:1 1 auto;}#gridData .qx-ktnhanh [data-f=gio]{width:70px;}#gridData .qx-ktnhanh [data-f=lydoot]{flex:1 1 180px;}#gridData .qx-ktnhanh .qx-chk{display:inline-flex;align-items:center;gap:5px;margin:0;font-size:12px;color:var(--text-muted, #6b7772);}" +
        "#gridData .qx-ktnhanh .qx-ktfile{gap:5px;font-size:12px;width:auto;padding:0 10px;}#gridData .qx-ktnhanh .qx-them__nut{margin-left:auto;}#gridData .qx-ktnhanh textarea{height:auto!important;min-height:52px;padding:6px 8px!important;}#gridData .qx-ktnhanh input[type=date]{height:30px;border:1px solid var(--border-color, #dfe4e1);border-radius:7px;padding:0 8px;font-size:13px;background:var(--bg-card, #fff);}" +
        "#gridData .qx-hd .qx-mobl{display:flex!important;width:100%!important;max-width:none!important;box-sizing:border-box;}#gridData .qx-hd .qx-viet{display:flex;width:100%;}#gridData .qx-hd .qx-viet textarea{flex:1 1 auto;width:auto;}#gridData .qx-hd .qx-ngan{width:100%;}" +
        /* nút duyệt nhanh trên cột thao tác — 15/12/2026: theo chuẩn theme «nút trắng + biểu tượng màu» (trước nền đặc + chữ trắng bị quy tắc chung
           sb-chuan-giao-dien.css «nút phụ nền trắng» đè nền → ô trắng trống); viền + chữ đậm màu để vẫn khác các nút sẵn có */
        "html body #idpagebodywrapper #gridData td .btn-group>.btn.btn.qx-duyet,html body #idpagebodywrapper #gridData td .btn-group>.btn.btn.qx-duyetht,html body #gridData td .btn-group>.btn.btn.qx-duyet.qx-duyet,html body #gridData td .btn-group>.btn.btn.qx-duyetht.qx-duyetht{background:var(--bg-color-white,#fff)!important;background-image:none!important;box-shadow:none!important;}" +
        "html body #idpagebodywrapper #gridData td .btn-group>.btn.btn.qx-duyet,html body #gridData td .btn-group>.btn.btn.qx-duyet.qx-duyet{color:var(--color-success-text,var(--success-color,#2c7a4b))!important;border:1px solid color-mix(in srgb,var(--success-color,#2c7a4b) 55%,var(--border-color,#e5e7eb))!important;}" +
        "html body #idpagebodywrapper #gridData td .btn-group>.btn.btn.qx-duyetht,html body #gridData td .btn-group>.btn.btn.qx-duyetht.qx-duyetht{color:var(--primary-color,#2e7d4f)!important;border:1px solid color-mix(in srgb,var(--primary-color,#2e7d4f) 55%,var(--border-color,#e5e7eb))!important;}" +
        "html body #idpagebodywrapper #gridData td .btn-group>.btn.btn.qx-duyet:hover,html body #idpagebodywrapper #gridData td .btn-group>.btn.btn.qx-duyetht:hover{background:var(--primary-color-soft,#eef6f1)!important;}html body #gridData td .btn-group>.btn.qx-duyet i,html body #gridData td .btn-group>.btn.qx-duyetht i{color:inherit!important;}" +
        "#gridData h4 em .qx-tien{display:inline-block;flex:0 0 64px;width:64px;min-width:0;height:4px;margin-right:8px;border-radius:4px;background:var(--bg-body,#e6eae8);overflow:hidden;vertical-align:middle;}#gridData h4 em .qx-tien u{display:block;height:100%;border-radius:4px;background:var(--primary-color,#2e7d4f);transition:width .25s ease;}" +
        "#gridData h4 em .qx-tien.is-du u{background:var(--success-color, #2c7a4b);}#gridData h4 em{display:inline-flex;align-items:center;}#gridData h4 em b{font-weight:600;color:var(--color-label, #55625c);}" +
        "#gridData .qx .qx-ct li>span,#gridData .qx .qx-kt li>span,#gridData .qx .qx-bl li,#gridData .qx .qx-ls li{text-align:left!important;justify-content:flex-start;}" +
        "#gridData .qx .qx-ct li>.qx-tick{flex:0 0 22px!important;width:22px!important;display:inline-flex;align-items:center;justify-content:center;}" +
        "#gridData .qx-tabs{display:flex;gap:2px;margin:-2px 0 8px;border-bottom:1px solid var(--border-color, #edf0ee);}#gridData .qx-tabs button{display:inline-flex;align-items:center;gap:6px;height:32px;padding:0 10px;border:0;border-bottom:2px solid transparent;margin-bottom:-1px;background:none;color:var(--text-muted, #6b7772);font-size:13px;font-weight:600;}#gridData .qx-tabs button i{font-size:12px;}#gridData .qx-tabs button em{font-style:normal;font-size:11px;color:var(--text-muted,#8a958f);}" +
        "#gridData .qx-tabs button:hover{color:var(--primary-color,#2e7d4f);}#gridData .qx-tabs button.is-on{color:var(--primary-color,#2e7d4f);border-bottom-color:var(--primary-color,#2e7d4f);}#gridData .qx-ngan[hidden]{display:none;}" +
        "#gridData .qx-ngan textarea[data-f=kq]{width:100%;min-height:96px;padding:8px 10px;border:1px solid var(--border-color, #dfe4e1);border-radius:8px;font-size:13px;resize:vertical;margin-bottom:6px;}#gridData .qx-goi{color:var(--text-muted,#95a09b);font-size:11.5px;}#gridData .qx-kqxem{font-size:13px;white-space:pre-wrap;color:var(--text-main, #33403a);max-height:220px;overflow:auto;}" +
        "#gridData .qx-ls{list-style:none;margin:0;padding:0 0 0 2px;max-height:260px;overflow:auto;}#gridData .qx-ls li{display:grid;grid-template-columns:86px 1fr;gap:8px;padding:5px 0;border-bottom:1px solid var(--border-color, #f2f4f3);font-size:12px;}#gridData .qx-ls time{color:var(--text-muted,#95a09b);font-size:11px;padding-top:1px;}#gridData .qx-ls b{font-weight:600;color:var(--text-main, #33403a);}#gridData .qx-ls small{color:var(--text-muted,#8a958f);}#gridData .qx-ls p{margin:2px 0 0;color:var(--color-label, #55625c);word-break:break-word;}" +
        "@media (max-width:1099.98px){#gridData .qx-luoi{grid-template-columns:1fr;}#gridData .qx-dau{flex-wrap:wrap;}#gridData .qx-meta{justify-content:flex-start;}}" +
        "@media (max-width:767.98px){#gridData .qx-dong1{flex-wrap:wrap;}#gridData .qx-goc{margin-left:auto;}#gridData .qx{position:static;padding:8px 8px 10px;}#gridData.is-wmc .qx-meta{display:none;}#gridData .qx-dau{display:block;}#gridData .qx-luoi{gap:6px;}#gridData .qx-luoi section{padding:8px 10px;}#gridData .qx h4{margin-bottom:6px;}#gridData .qx-luong{margin-bottom:8px;}#gridData .qx-thanh{gap:4px;margin-bottom:8px;}#gridData .qx-cho{height:24px;}#gridData .qx-viet textarea{min-height:40px;}#gridData .qx-luong{overflow:visible;font-size:10.5px;}#gridData .qx-luong li,#gridData .qx-luong li:first-child,#gridData .qx-luong li.is-qua,#gridData .qx-luong li.is-dang{flex:1 1 0;min-width:0;white-space:normal;line-height:1.2;padding-left:1px;padding-right:1px;}#gridData .qx-luong small{display:block;}#gridData .qx-thanh{flex-wrap:wrap;}#gridData .qx-nut{height:40px;}#gridData .qx-ktnhanh select,#gridData .qx-ktnhanh input,#gridData .qx-ktnhanh textarea,#gridData .qx-them input{height:40px!important;font-size:16px!important;}#gridData .qx-tep{grid-template-columns:1fr 1fr;}}";
    /* 06/12 — khung chi tiết dòng GỌN, KHÔNG LỒNG KHUNG, KHÔNG TAB (người dùng: «bỏ luôn tab», «thao tác nhanh, dễ dùng nhất», «đọc file trực tiếp trong view»):
       một nền trắng, các mục ngăn bằng đường kẻ; hàng sửa nhanh (Hạn · Người thực hiện · Chuyển đến) chia đều 1 hàng; nút ≥40px; form kiểm thử mở khi bấm +; tệp đọc ngay trong khung. */
    var G = "html body #gridData .qx";
    CSS += G + "{background:var(--bg-card, #fff)!important;padding:12px 14px 14px!important;}" +
        G + " .qx-luoi{gap:0 24px!important;}" + G + " .qx-cot{gap:0!important;}" +
        G + " .qx-luoi section{padding:12px 0!important;border:0!important;border-top:1px solid var(--border-color,#e8ecea)!important;border-radius:0!important;background:transparent!important;box-shadow:none!important;}" +
        G + " h4{min-height:28px;margin:0 0 8px!important;font-size:13.5px!important;}" + G + " h4 em{font-style:normal;font-weight:600;color:var(--text-muted,#7b8782);}" +
        G + " h4 .qx-mini{margin-left:auto;min-width:32px;height:32px;border-radius:8px;}" +
        G + " .qx-thanh{display:grid!important;grid-template-columns:repeat(auto-fit,minmax(190px,1fr));gap:8px!important;margin:4px 0 10px!important;}" +
        G + " .qx-thanh .qx-sn{margin:0!important;min-height:41px;border-radius:8px!important;min-width:0;}" + G + " .qx-thanh .qx-sn select," + G + " .qx-thanh .qx-sn input{flex:1 1 auto;min-width:0;}" +
        G + " .qx-nho{min-height:36px;padding:0 12px!important;border-radius:8px!important;}" +
        G + " .qx-ktnhanh[hidden]{display:none!important;}" + G + " .qx-ktnhanh{background:var(--primary-color-soft,#f5f8f6)!important;border:0!important;border-radius:8px!important;}" +
        G + " .qx-mobl{height:40px!important;border-radius:8px!important;background:var(--bg-card, #fff)!important;}" +
        G + " .qx-ngan textarea[data-f=kq]{min-height:72px!important;}" + G + " .qx-kqxem .qx-trong," + G + " .qx-trong{margin:0;color:var(--text-muted,#95a09b);font-size:12.5px;}" +
        G + " .qx-ls{max-height:none!important;}" +
        G + " .qx-tep button[aria-current]{border-color:var(--primary-color,#2e7d4f)!important;background:var(--primary-color-soft,#eef5f1)!important;}" + G + " .qx-tep button{cursor:pointer!important;}" +
        G + " h4 .qx-chiase{margin-left:auto;width:auto;padding:0 10px;gap:6px;display:inline-flex;align-items:center;}" + G + " h4 .qx-chiase[hidden]{display:none!important;}" + G + " h4 .qx-chiase+.qx-mini{margin-left:6px;}" + G + " .qx-tep{grid-template-columns:repeat(auto-fill,minmax(210px,1fr))!important;grid-auto-flow:row!important;overflow-x:hidden!important;}" + G + " .qx-tep li," + G + " .qx-tep button{min-width:0!important;}" + G + " .qx-tep button{height:auto!important;min-height:48px;}" + G + " .qx-tep button>span{min-width:0;flex:1 1 auto;overflow:hidden;}" + G + " .qx-tep button>span b," + G + " .qx-tep button>span>small{display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}" + G + " .qx-tepxem:empty{display:none;}" + G + " .qx-tepxem{margin-top:10px;}" + G + " .qx-tepxem .xt.xt--nhung{height:min(64vh,560px);}" +
        "@media (max-width:767.98px){" + G + "{padding:10px 10px 12px!important;}" + G + " .qx-thanh{grid-template-columns:1fr;}" + G + " .qx-tep{grid-template-columns:1fr!important;}" + G + " .qx-tepxem .xt.xt--nhung{height:68vh;}}";
    $("head").append("<style id='sbDongXlCss'>" + CSS + "</style>");
    w.SBDongXL = { taiLai: taiLai };
})(window.jQuery, window);

/* 06/12/2026 — THAO TÁC HÀNG LOẠT trên tab Công việc (Phân việc): tick chọn nhiều việc → thanh #wmLoat đầu danh sách.
   Xác nhận · Bắt đầu · Hoàn thành (bấm 2 lần) · Dời hạn · Ưu tiên (4 mức) · Giao người thực hiện · Chuyển xử lý · Sao chép · Xoá (nếu có quyền xoá) · Bỏ chọn.
   Chỉ gửi việc HỢP với thao tác (theo dòng đang có trên trang; việc chọn ở trang khác vẫn gửi — máy chủ kiểm quyền từng việc).
   Dùng route sẵn có của QuanLyCongViecController (XacNhanNhanh, MoveStatus, HoanThanhViecChinh, DatUuTien, XlCapNhat), tối đa 4 yêu cầu song song;
   xong báo «x/y việc», việc không được nêu lý do đầu tiên. TrangThaiId: 1 mới · 2 chờ làm · 3 đang làm · 4/5 chờ duyệt · 6 hoàn thành. */
(function ($, w) {
    "use strict";
    if (!$ || w.SBLoatPv) return;
    var GUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i, choXong = 0, henXong = 0, dangChay = false;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function luoi() { return $("#gridData").data("kendoGrid"); }
    function daChon() { var g = luoi(); return g ? (g.selectedKeyNames() || []).filter(Boolean) : []; }
    function dong(id) { var g = luoi(), ds = g && g.dataSource; return ds && ds.get ? ds.get(id) : null; }
    function tt(x) { return x ? Number(x.TrangThaiId) : null; }
    // điều kiện từng thao tác (null = việc ở trang khác, không biết trạng thái → để máy chủ quyết)
    var LOAI = {
        xacnhan: { ten: "Xác nhận", i: "fas fa-check", g: "Xác nhận các việc chưa xác nhận đã chọn", hop: function (x) { return !x || (!x.IsXacNhan && tt(x) !== 6 && !!x.NguoiThucHienId); },
            goi: function (id) { return { url: "/QuanLyCongViec/XacNhanNhanh", data: { id: id } }; } },
        batdau: { ten: "Bắt đầu", i: "fas fa-play", g: "Chuyển các việc chờ làm sang Đang thực hiện", hop: function (x) { return !x || tt(x) === 2; },
            goi: function (id) { return { url: "/QuanLyCongViec/MoveStatus", data: { id: id, trangThaiId: 3 } }; } },
        xong: { ten: "Hoàn thành", i: "fas fa-check-double", g: "Hoàn thành / duyệt hoàn thành theo quy trình — bấm 2 lần để chắc chắn", hai: true,
            hop: function (x) { return !x || [3, 4, 5].indexOf(tt(x)) >= 0; }, goi: function (id) { return { url: "/QuanLyCongViec/HoanThanhViecChinh", data: { id: id } }; } },
        uutien: { ten: "Đổi ưu tiên", chon: [["4", "Khẩn cấp"], ["3", "Cao"], ["2", "Trung bình"], ["1", "Thấp"]], i: "fas fa-layer-group", g: "Đặt mức ưu tiên cho các việc đã chọn", hop: function (x) { return !x || tt(x) !== 6; },
            goi: function (id, v) { return { url: "/QuanLyCongViec/DatUuTien", data: { congViecId: id, muc: v } }; } },
        nth: { ten: "Giao cho", nguoi: true, hoi: "Giao {n} việc cho {t} thực hiện?", i: "fas fa-user-check", g: "Đổi người thực hiện các việc đã chọn", hop: function (x) { return !x || tt(x) !== 6; },
            goi: function (id, v) { return { url: "/QuanLyCongViec/XlCapNhat", data: { congViecId: id, nguoiThucHienId: v } }; } },
        as: { ten: "Chuyển xử lý", nguoi: true, hoi: "Chuyển {n} việc đến {t} xử lý?\nSau khi chuyển, chỉ người đó thao tác trên dòng.", i: "fas fa-share", g: "Chuyển các việc đã chọn đến người xử lý (AssignTo)", hop: function (x) { return !x || tt(x) !== 6; },
            goi: function (id, v) { return { url: "/QuanLyCongViec/XlCapNhat", data: { congViecId: id, assignTo: v } }; } },
        han: { ten: "Dời hạn", i: "far fa-calendar-alt", g: "Đặt ngày dự kiến xong mới cho các việc đã chọn", hop: function (x) { return !x || tt(x) !== 6; },
            goi: function (id, v) { return { url: "/QuanLyCongViec/XlCapNhat", data: { congViecId: id, denNgay: v } }; } }
    };
    function hopLe(k, ids) { return ids.filter(function (id) { return LOAI[k].hop(dong(id)); }); }
    function ketQua(rs) {
        var ok = !!(rs && (rs.Success === true || rs.success === true || rs.IsSuccess === true || rs.Data === true || rs.Data === "true" || (typeof rs.Success === "string" && GUID.test(rs.Success)) || (typeof rs.Data === "string" && GUID.test(rs.Data))));
        if (rs && (rs.Data === false || rs.Data === "false")) ok = false;
        if (rs && rs.Data && rs.Data.Loi) ok = false;
        var m = rs && (typeof rs.Message === "string" ? rs.Message : typeof rs.message === "string" ? rs.message : (rs.Data && rs.Data.ThongBao) || "");
        return { ok: ok, m: m };
    }
    function ve() {
        var $b = $("#wmLoat"); if (!$b.length) return;
        var ids = daChon();
        $("#wmDsTieuDe").text(ids.length ? "Đã chọn " + ids.length + " việc" : "Danh sách công việc");
        if (!ids.length) { $b.attr("hidden", true).empty(); choXong = 0; $("#wmGridArea").removeClass("wm-co-loat"); $("body").removeClass("wm-loat-mo"); return; }
        var h = "<span class='wm-loat-so'><b>" + ids.length + "</b> việc đã chọn</span><div class='wm-loat-nut'>";
        $.each(LOAI, function (k, o) {
            var n = hopLe(k, ids).length; if (!n) return;
            if (k === "han") { h += "<label class='wm-loat-han' title='" + E(o.g) + " (" + n + " việc) — chọn ngày là dời'><span>Dời hạn</span><input type='date' data-loat-han aria-label='Dời hạn " + n + " việc đến ngày'></label>"; return; }
            /* 06/12/2026: nhãn ô chọn bỏ «(n)» — số việc đã ở đầu thanh («n việc đã chọn»); điện thoại chữ «Chuyển xử lý (2)…» bị cắt */
            if (o.chon || o.nguoi) { h += "<label class='wm-loat-chon' title='" + E(o.g) + " (" + n + " việc)'><i class='" + o.i + "' aria-hidden='true'></i><select data-loat-chon='" + k + "' aria-label='" + E(o.ten) + "'><option value=''>" + o.ten + "…</option>" +
                (o.chon || NGUOI || []).map(function (c) { return "<option value='" + E(c[0]) + "'>" + E(c[1]) + "</option>"; }).join("") + "</select></label>"; return; }
            var hai = o.hai && choXong === ids.length;
            h += "<button type='button' class='btn btn-light border" + (hai ? " is-hoi" : "") + "' data-loat='" + k + "' title='" + E(o.g) + "'><i class='" + o.i + "' aria-hidden='true'></i>" + (hai ? "Bấm lần nữa để hoàn thành" : o.ten) + " <b>" + n + "</b></button>";
        });
        h += "<button type='button' class='btn btn-light border' data-loat-chep title='Sao chép tên việc · người thực hiện · hạn của các việc đã chọn (dán vào Zalo, Excel…)'><i class='far fa-copy' aria-hidden='true'></i>Sao chép</button>";
        if ($("#btnXoaThongTin").length) h += "<button type='button' class='btn btn-light border text-danger' data-loat-xoa title='Xoá các việc đã chọn (có hỏi lại)'><i class='fas fa-trash-alt' aria-hidden='true'></i>Xoá</button>";
        h += "</div><button type='button' class='btn btn-light border wm-loat-dong' data-loat-bo title='Bỏ chọn tất cả (Esc)' aria-label='Bỏ chọn tất cả'><i class='fas fa-times' aria-hidden='true'></i></button>";
        $b.html(h).removeAttr("hidden");
        datCho();
        if (!NGUOI) setTimeout(napNguoi, 0);
    }
    // thanh nổi canh theo khung danh sách (không lọt dưới menu trái), lưới chừa đáy bằng chiều cao thanh
    function datCho() {
        var $b = $("#wmLoat"), k = document.getElementById("wmTasksSection"); if (!$b.length || $b.is("[hidden]") || !k) return;
        var r = k.getBoundingClientRect();
        if (w.innerWidth >= 768) $b.css({ left: Math.max(8, r.left) + "px", right: Math.max(8, w.innerWidth - r.right) + "px" });
        $("body").addClass("wm-loat-mo");
        $("#wmGridArea").addClass("wm-co-loat")[0].style.setProperty("--wm-loat-cao", ($b.outerHeight() + 16) + "px");
    }
    $(w).on("resize.wmLoat", function () { clearTimeout(w.__wmLoatHen); w.__wmLoatHen = setTimeout(datCho, 100); });
    function chay(k, v) {
        if (dangChay) return;
        var ids = hopLe(k, daChon()); if (!ids.length) return;
        dangChay = true; $("#wmLoat").addClass("is-chay").find("button").prop("disabled", true);
        var con = ids.slice(), ok = 0, loi = [], dangGui = 0, d = $.Deferred();
        function tiep() {
            if (!con.length && !dangGui) return d.resolve();
            while (dangGui < 4 && con.length) {
                var id = con.shift(), c = LOAI[k].goi(id, v); dangGui++;
                $.ajax({ url: c.url, type: "POST", data: c.data, dataType: "json", global: false })
                    .done(function (rs) { var r = ketQua(rs); if (r.ok) ok++; else loi.push(r.m || "Không thực hiện được"); })
                    .fail(function () { loi.push("Mất kết nối"); })
                    .always(function () { dangGui--; tiep(); });
            }
        }
        tiep();
        d.done(function () {
            dangChay = false; choXong = 0; $("#wmLoat").removeClass("is-chay");
            var ten = LOAI[k].ten.toLowerCase();
            if (ok && typeof w.showSuccessNotify === "function") w.showSuccessNotify("Đã " + ten + " " + ok + "/" + ids.length + " việc.");
            if (loi.length && typeof w.showErrorNotify === "function") w.showErrorNotify(loi.length + " việc không " + ten + " được: " + loi[0]);
            var g = luoi(); if (ok && g) { g.clearSelection(); if (typeof w.refreshGrid === "function") w.refreshGrid(); else g.dataSource.read(); }
            ve();
        });
    }
    var NGUOI = null;
    function napNguoi() {
        if (NGUOI) return;
        NGUOI = [];
        $.getJSON("/TaiKhoan/GetList_Combobox").done(function (l) { NGUOI = (l || []).map(function (u) { return [u.Value || u.value, u.Text || u.text]; }).filter(function (u) { return u[0] && u[1]; }); if (daChon().length) ve(); }).fail(function () { NGUOI = null; });
    }
    function chep() {
        var ids = daChon(), dong1 = ids.map(function (id, i) {
            var x = dong(id); if (!x) return (i + 1) + ". (việc ở trang khác)";
            var han = x.DuKienDenNgay ? kendo.toString(kendo.parseDate(x.DuKienDenNgay) || new Date(x.DuKienDenNgay), "dd/MM/yyyy") : "chưa có hạn";
            return (i + 1) + ". " + (x.TenCongViec || "") + " — " + (x.NguoiThucHien || "chưa giao") + " — hạn " + han + (x.DuAn ? " — " + String(x.DuAn).replace(/<[^>]*>/g, "") : "");
        }).join("\n");
        var xong = function () { if (typeof w.showSuccessNotify === "function") w.showSuccessNotify("Đã sao chép " + ids.length + " việc."); };
        if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(dong1).then(xong, function () { w.prompt("Sao chép (Ctrl+C):", dong1); });
        else w.prompt("Sao chép (Ctrl+C):", dong1);
    }
    $(document)
        .on("change.wmLoat", "#wmLoat [data-loat-chon]", function () {
            var k = this.getAttribute("data-loat-chon"), v = this.value, o = LOAI[k]; if (!v) return;
            var ten = $(this).find("option:selected").text(), n = hopLe(k, daChon()).length;
            if (o.hoi && !w.confirm(o.hoi.replace("{n}", n).replace("{t}", ten))) { this.value = ""; return; }
            chay(k, v);
        })
        .on("focus.wmLoat mousedown.wmLoat", "#wmLoat [data-loat-chon]", napNguoi)
        .on("click.wmLoat", "#wmLoat [data-loat-chep]", chep)
        .on("click.wmLoat", "#wmLoat [data-loat]", function () {
            var k = this.getAttribute("data-loat"), n = daChon().length;
            if (LOAI[k].hai && choXong !== n) { choXong = n; ve(); clearTimeout(henXong); henXong = setTimeout(function () { choXong = 0; ve(); }, 4000); return; }
            clearTimeout(henXong); chay(k);
        })
        .on("change.wmLoat", "#wmLoat [data-loat-han]", function () {
            var v = this.value; if (!v || dangChay) return;
            var n = hopLe("han", daChon()).length, a = v.split("-");
            if (!w.confirm("Dời hạn " + n + " việc đến " + a[2] + "/" + a[1] + "/" + a[0] + "?")) { var me = this; setTimeout(function () { $(me).val("").trigger("input"); }, 0); return; }
            chay("han", v);
        })
        .on("click.wmLoat", "#wmLoat [data-loat-xoa]", function () { if (typeof w.xoaThongTin === "function") w.xoaThongTin(); })
        .on("click.wmLoat", "#wmLoat [data-loat-bo]", function () { var g = luoi(); if (g) g.clearSelection(); ve(); })
        .on("keydown.wmLoat", function (e) {
            if (e.key !== "Escape" || !daChon().length || $(e.target).is("input, textarea, select, [contenteditable]") || $(".modal.show, .k-window:visible").length) return;
            var g = luoi(); if (g) g.clearSelection(); ve();
        });
    function gan(lan) {
        var g = luoi();
        if (!g) { if ((lan || 0) < 80) setTimeout(function () { gan((lan || 0) + 1); }, 250); return; }
        if (g.__wmLoat) return; g.__wmLoat = true;
        g.bind("change", function () { setTimeout(ve, 0); }); g.bind("dataBound", function () { setTimeout(ve, 0); });
        ve();
    }
    $(function () { if ($("#wmLoat").length) gan(0); });
    w.SBLoatPv = { ve: ve };
})(window.jQuery, window);
