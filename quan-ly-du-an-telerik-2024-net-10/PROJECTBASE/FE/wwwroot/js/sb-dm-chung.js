/* =====================================================================================================================
   12/12/2026 — BỘ MÁY DANH MỤC CHUNG (SBDmChung) — một lưới chuẩn cho mọi danh mục đơn giản trong «Danh mục dùng chung».
   Cấu hình cột lấy từ máy chủ (DM_CHUNG_CAUHINH qua lệnh dm), không viết màn riêng cho từng danh mục.
   Bản 4 (chủ dự án «hãy thiết kế theo chuẩn theme của hệ thống»): dựng bằng THÀNH PHẦN CHUẨN của hệ thống, không tự vẽ —
   · khung card[data-panel] + card-header [data-card-icon] (như Nhà cung cấp, sb-mau-ds), nút .btn btn-light border, nhóm lọc .btn-group,
     ô tìm .input-group (sb-o-tim tự đưa kính lúp vào ô), nhãn .sbm-pill, dòng phụ .sbm-phu;
   · lưới Kendo Grid (cột chọn, STT, sắp xếp, kéo cột, phân trang, «Không có dữ liệu», tự thành thẻ trên điện thoại, cột Thao tác ghim phải — hook chung site.js);
   · Thêm / Sửa trong cửa sổ Kendo như PopupDetail chuẩn (modal-body · modal-footer: ⟵ · Lưu · Lưu và thêm), ô số Kendo NumericTextBox, ô chọn Kendo DropDownList;
   · xác nhận bằng xoFunc.confirmDialogYesNo, thông báo toastr / showSuccessNotify.
   Nghiệp vụ giữ nguyên: tìm không dấu, Tất cả / Đang dùng / Ngừng dùng / Đã xoá, «Nơi dùng», xoá mềm (đang dùng thì máy chủ chặn), nhật ký, xuất Excel.
   Quyền: q = "t s x" (Thêm / Sửa / Xoá) theo controller danh mục — chỉ ẩn nút; BE api/danhmucchung kiểm lại.
   Dữ liệu: POST /DanhMucDungChung/Chung/{lenh}.
   ===================================================================================================================== */
(function (w, $) {
    "use strict";
    var URL = "/DanhMucDungChung/Chung/";
    var cauHinh = null, st = null, chonCache = {}, cuaSo = null;

    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bo(s) { return String(s == null ? "" : s).normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/gi, "d").toLowerCase(); }
    function bao(m, loi) {
        if (w.toastr) toastr[loi ? "error" : "success"](m);
        else if (loi && typeof w.showErrorNotify === "function") w.showErrorNotify(m);
        else if (!loi && typeof w.showSuccessNotify === "function") w.showSuccessNotify(m);
        else if (loi) alert(m);
    }
    function hoi(noiDung, tieuDe, nut, lam) {
        if (w.xoFunc && xoFunc.confirmDialogYesNo) xoFunc.confirmDialogYesNo(e(noiDung), tieuDe || "Xác nhận", lam, nut || "Đồng ý", "Huỷ");
        else if (w.confirm(noiDung)) lam();
    }
    function nutBat(el, bat) {   // như SBMau.nutBat (sb-mau-ds.js)
        if (w.SBMau && SBMau.nutBat) return SBMau.nutBat(el, bat);
        $(el).toggleClass("active", !!bat).attr("aria-pressed", bat ? "true" : "false");
    }
    function goi(lenh, than) {
        return fetch(URL + lenh, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(than || {}), credentials: "same-origin" })
            .then(function (r) {
                if (r.status === 401) { if (w.sbKhoaPhien) w.sbKhoaPhien(); throw new Error("Hết phiên đăng nhập."); }
                return r.json();
            })
            .then(function (j) { if (!j || !j.IsSuccess) throw new Error((j && j.Message) || "Không thực hiện được."); return j.Data; });
    }
    function layCauHinh() {
        if (cauHinh) return Promise.resolve(cauHinh);
        return goi("dm").then(function (d) { cauHinh = {}; (d || []).forEach(function (x) { cauHinh[x.Ma] = x; }); return cauHinh; });
    }
    function p2(n) { return (n < 10 ? "0" : "") + n; }
    function ngay(s, gio) {
        if (!s) return "";
        var d = new Date(s); if (isNaN(d)) return "";
        return p2(d.getDate()) + "/" + p2(d.getMonth() + 1) + "/" + d.getFullYear() + (gio ? " " + p2(d.getHours()) + ":" + p2(d.getMinutes()) : "");
    }
    function laSo(c) { return c.Kieu === "so" || c.Kieu === "nguyen"; }
    function giaTri(c, v) {
        if (v == null || v === "") return "";
        if (c.Kieu === "co") return v === true || v === 1 || v === "true" ? "Có" : "Không";
        if (c.Kieu === "chon") { var m = chonCache[c.ChonTu] && chonCache[c.ChonTu].map[String(v).toUpperCase()]; return m == null ? "" : m; }
        if (laSo(c)) return Number(v).toLocaleString("vi-VN");
        if (c.Kieu === "gio") return String(v).slice(0, 5);   // đợt 2: giờ:phút
        if (c.Kieu === "ngay") { var d = /^(\d{4})-(\d{2})-(\d{2})/.exec(String(v)); return d ? d[3] + "/" + d[2] + "/" + d[1] : String(v); }   // đợt 5: dd/MM/yyyy
        return String(v);
    }
    function cot(o) { return (o.cfg.Cot || []).filter(function (x) { return !x.An; }); }   // đợt 7: cột «An» chỉ lấy mặc định ở máy chủ
    // đợt 2: cột «cha» (Phòng ban ← Đơn vị, Chức danh ← Nhóm chức danh, Loại tài sản ← Chủng loại) → lọc «Thuộc …» + mặc định khi thêm
    function cotCha(o) { return cot(o).filter(function (x) { return x.Vai === "cha" && x.Kieu === "chon"; })[0] || null; }
    function khoaCha(v) { return v ? String(v).toUpperCase() : "_"; }
    function cotTen(o) { var c = cot(o); return c.filter(function (x) { return x.Vai === "ten"; })[0] || c[0]; }
    // cột hiện trên lưới: bỏ cột không dòng nào có giá trị (vẫn sửa được trong cửa sổ)
    function cotHien(o) {
        var ds = o.ds || [];
        return cot(o).filter(function (x) { return x.Vai === "ten" || x.Vai === "ma" || !ds.length || ds.some(function (r) { return r[x.Cot] != null && r[x.Cot] !== "" && !(x.Kieu === "co" && !r[x.Cot]); }); });
    }

    /* ---------- khung: card[data-panel] chuẩn ---------- */
    function veKhung(o) {
        var c = o.cfg, q = o.q, i = o.info || {}, nut = "btn btn-sm btn-light border";
        o.$k.html(
            '<div class="card mb-0 dmb" data-panel data-text="sm">' +
            '  <div class="card-header bg-transparent py-2">' +
            '    <div class="d-flex flex-nowrap align-items-center">' +
            '      <button type="button" class="' + nut + ' mr-2 dmb-ve" data-lam="ve" title="Danh sách danh mục" aria-label="Về danh sách danh mục"><i class="fas fa-arrow-left" aria-hidden="true"></i></button>' +
            '      <span class="mr-2" data-card-icon="sm" aria-hidden="true"><i class="fas fa-' + e(i.icon || "list") + '"></i></span>' +
            '      <div class="flex-grow-1 overflow-hidden">' +
            '        <h2 class="h6 font-weight-bold text-primary text-truncate mb-0">' + e(i.ten || c.TenGoi) + "</h2>" +
            '        <small class="text-muted text-truncate d-block"><span class="dmb-tk"></span>' + (i.mota ? " · " + e(i.mota) : "") + "</small>" +
            "      </div>" +
            "    </div>" +
            '    <div class="sbm-quick d-flex flex-wrap align-items-center mt-2 dmb-thanh" role="group" aria-label="Lọc nhanh">' +
            '      <div class="btn-group btn-group-sm" role="group" aria-label="Trạng thái">' +
            '        <button type="button" class="btn btn-light border" data-loc="tat">Tất cả <span class="dmb-dem"></span></button>' +
            (c.CoNgung ? '<button type="button" class="btn btn-light border" data-loc="dung">Đang dùng <span class="dmb-dem"></span></button><button type="button" class="btn btn-light border" data-loc="ngung">Ngừng <span class="dmb-dem"></span></button>' : "") +
            '        <button type="button" class="btn btn-light border" data-loc="xoa">Đã xoá</button>' +
            "      </div>" +
            '      <div class="input-group input-group-sm w-auto dmb-tim">' +
            '        <div class="input-group-prepend"><span class="input-group-text bg-white"><i class="fas fa-search text-muted" aria-hidden="true"></i></span></div>' +
            '        <input type="search" class="form-control border-left-0" placeholder="Tìm theo tên, mã..." autocomplete="off" aria-label="Tìm trong danh mục" />' +
            "      </div>" +
            (cotCha(o) ? '      <span class="dmb-chabox"><input class="dmb-cha" aria-label="' + e(cotCha(o).Nhan) + '" /></span>' : "") +
            '      <span class="ml-auto d-flex flex-wrap align-items-center dmb-nutphai">' +
            (q.s && c.CoNgung ? '<button type="button" class="' + nut + '" style="display:none" data-lo="ngung" title="Ngừng dùng các dòng đã chọn"><i class="fas fa-pause-circle mr-1" aria-hidden="true"></i><span class="sbm-chu">Ngừng dùng</span> (<b class="dmb-sochon"></b>)</button>' +
                '<button type="button" class="' + nut + '" style="display:none" data-lo="dung" title="Dùng lại các dòng đã chọn"><i class="fas fa-play-circle mr-1" aria-hidden="true"></i><span class="sbm-chu">Dùng lại</span> (<b class="dmb-sochon"></b>)</button>' : "") +
            (q.x ? '<button type="button" class="' + nut + '" style="display:none" data-lo="xoa" title="Xoá các dòng đã chọn"><i class="fas fa-trash-alt mr-1" aria-hidden="true"></i><span class="sbm-chu">Xoá</span> (<b class="dmb-sochon"></b>)</button>' : "") +
            (q.x || q.s ? '<button type="button" class="' + nut + '" style="display:none" data-lo="phuchoi" title="Phục hồi các dòng đã chọn"><i class="fas fa-undo mr-1" aria-hidden="true"></i><span class="sbm-chu">Phục hồi</span> (<b class="dmb-sochon"></b>)</button>' : "") +
            (q.s && cotSuaLoat(o).length ? '<button type="button" class="' + nut + '" style="display:none" data-lo="sualoat" title="Đặt cùng giá trị cho các dòng đã chọn"><i class="fas fa-edit mr-1" aria-hidden="true"></i><span class="sbm-chu">Sửa hàng loạt</span> (<b class="dmb-sochon"></b>)</button>' : "") +   // đợt 10
            (q.t || q.s ? '<button type="button" class="' + nut + '" data-lam="nhap" title="Nhập Excel hàng loạt"><i class="fas fa-file-import mr-1" aria-hidden="true"></i><span class="sbm-chu">Nhập</span></button>' : "") +
            (q.t ? '<button type="button" class="' + nut + '" data-lam="them" title="Thêm (phím N)"><i class="fas fa-plus mr-1" aria-hidden="true"></i><span class="sbm-chu">Thêm</span></button>' : "") +
            '        <button type="button" class="' + nut + '" data-lam="ls" title="Nhật ký thay đổi"><i class="fas fa-history mr-1" aria-hidden="true"></i><span class="sbm-chu">Nhật ký</span></button>' +
            '        <button type="button" class="' + nut + '" data-lam="xuat" title="Xuất Excel"><i class="fas fa-file-excel mr-1" aria-hidden="true"></i><span class="sbm-chu">Excel</span></button>' +
            '        <button type="button" class="' + nut + '" data-lam="nap" title="Tải lại" aria-label="Tải lại"><i class="fas fa-sync-alt" aria-hidden="true"></i></button>' +
            (i.url ? '<a class="' + nut + '" href="' + e(i.url) + '" target="_blank" rel="noopener" title="Mở màn riêng" aria-label="Mở màn riêng"><i class="fas fa-external-link-alt" aria-hidden="true"></i></a>' : "") +
            "      </span>" +
            "    </div>" +
            "  </div>" +
            '  <div class="dmb-luoi"></div>' +
            "</div>");
    }

    /* ---------- lưới Kendo ---------- */
    function locDong(o) {
        var t = bo(o.tim);
        return (o.ds || []).filter(function (r) {
            if (o.loc === "dung" && !r.DangDung) return false;
            if (o.loc === "ngung" && r.DangDung) return false;
            if (o.cha && khoaCha(r[o.chaCot]) !== o.cha) return false;
            if (!t) return true;
            return cot(o).some(function (x) { return bo(giaTri(x, r[x.Cot])).indexOf(t) >= 0; });
        });
    }
    function to(o, s) {   // tô chữ khớp ô tìm
        s = String(s); var t = bo(o.tim); if (!t) return e(s);
        var b = bo(s), i = b.indexOf(t); if (i < 0) return e(s);
        return e(s.slice(0, i)) + "<mark>" + e(s.slice(i, i + t.length)) + "</mark>" + e(s.slice(i + t.length));
    }
    function dungCot(o) {
        var chonDuoc = (o.q.s || o.q.x), cols = [], xoa = o.loc === "xoa";
        if (chonDuoc) cols.push({ selectable: true, width: 42, attributes: { "class": "text-center" }, headerAttributes: { "class": "text-center" } });
        cols.push({ title: "STT", width: 55, template: "<span class='dmb-stt text-muted'></span>", attributes: { "class": "text-center" }, headerAttributes: { "class": "text-center" } });
        cotHien(o).forEach(function (x) {
            var so = laSo(x);
            cols.push({
                field: x.Cot, title: x.Nhan, width: x.Vai === "ten" ? (so ? 100 : 220) : x.Vai === "ma" ? 120 : so ? 130 : x.Kieu === "co" || x.Kieu === "gio" ? 90 : x.Kieu === "ngay" ? 120 : x.Kieu === "chon" ? 180 : undefined,   // cột chữ dài tự giãn → lưới vừa khung
                attributes: { "class": so ? "text-right" : x.Kieu === "co" || x.Kieu === "gio" || x.Kieu === "ngay" ? "text-center" : "" }, headerAttributes: { "class": so ? "text-right" : x.Kieu === "co" || x.Kieu === "gio" || x.Kieu === "ngay" ? "text-center" : "" },
                template: function (r) {
                    var v = giaTri(x, r[x.Cot]);
                    if (x.Kieu === "co") return r[x.Cot] ? "<i class='fas fa-check text-success' aria-label='Có'></i>" : "";
                    if (v === "") return "<span class='text-muted'>—</span>";
                    if (x.Vai === "ten") return "<div class='text-truncate' title='" + e(v) + "'>" + (o.q.s && !xoa ? "<a href='#' class='font-weight-bold' data-lam='sua'>" + to(o, v) + "</a>" : "<span class='font-weight-bold'>" + to(o, v) + "</span>") + "</div>";
                    if (x.Vai === "ma") return "<span class='font-weight-bold'>" + to(o, v) + "</span>";
                    return so ? to(o, v) : "<div class='text-truncate' title='" + e(v) + "'>" + to(o, v) + "</div>";
                }
            });
        });
        if (o.cfg.CoNgung && !xoa) cols.push({
            field: "DangDung", title: "Trạng thái", width: 115, attributes: { "class": "text-center" }, headerAttributes: { "class": "text-center" },
            template: function (r) { return r.DangDung ? "<span class='sbm-pill g'>Đang dùng</span>" : "<span class='sbm-pill'>Ngừng</span>"; }
        });
        if (xoa) cols.push({ title: "Trạng thái", width: 115, attributes: { "class": "text-center" }, headerAttributes: { "class": "text-center" }, template: "<span class='sbm-pill d'>Đã xoá</span>" });
        cols.push({
            field: "SoDung", title: "Nơi dùng", width: 100, attributes: { "class": "text-right", title: "Số bản ghi ở các màn khác đang dùng giá trị này" }, headerAttributes: { "class": "text-right" },
            template: function (r) { return r.SoDung ? Number(r.SoDung).toLocaleString("vi-VN") : "<span class='text-muted'>0</span>"; }
        });
        cols.push({
            field: "NgaySua", title: "Cập nhật", width: 150,
            template: function (r) { return r.NguoiSua ? "<div>" + ngay(r.NgaySua) + "</div><div class='sbm-phu'>" + e(r.NguoiSua) + "</div>" : "<span class='text-muted'>—</span>"; }
        });
        var coThaoTac = xoa ? (o.q.x || o.q.s) : (o.q.s || o.q.x);
        if (coThaoTac) cols.push({
            title: "Thao tác", width: xoa ? 80 : (o.q.s && o.q.x ? 110 : 80), attributes: { "class": "text-center" }, headerAttributes: { "class": "text-center" },
            template: function (r) {
                if (xoa) return "<button type='button' class='btn btn-sm btn-light border' data-lam='phuchoidong' title='Phục hồi'><i class='fas fa-undo'></i></button>";
                return (o.q.s ? "<button type='button' class='btn btn-sm btn-light border' data-lam='sua' title='Sửa'><i class='fas fa-pen'></i></button>" : "") +
                    (o.q.x ? " <button type='button' class='btn btn-sm btn-light border' data-lam='xoadong' title='" + (r.SoDung ? (o.cfg.CoNgung ? "Đang dùng — chọn Ngừng dùng thay vì xoá" : "Đang dùng — không xoá được") : "Xoá") + "'" + (r.SoDung ? " disabled" : "") + "><i class='fas fa-trash-alt'></i></button>" : "");
            }
        });
        // đợt 3: cột chữ tự giãn chia phần còn lại — danh mục nhiều cột (Quốc tịch) thì không đủ chỗ → mỗi cột ≥160px, lưới cuộn ngang
        var tuGian = cols.filter(function (k) { return k.width == null; }), coDinh = cols.reduce(function (s, k) { return s + (k.width || 0); }, 0),
            rong = o.$k.find(".dmb-luoi").width() || 0;
        if (tuGian.length && rong - coDinh < 160 * tuGian.length) tuGian.forEach(function (k) { k.width = 160; });
        return cols;
    }
    function dungLuoi(o) {
        var $g = o.$k.find(".dmb-luoi"), g = $g.data("kendoGrid");
        if (g) { g.destroy(); $g.empty(); }
        var tenXoa = o.loc === "xoa";
        $g.kendoGrid({
            dataSource: { data: locDong(o), pageSize: 50, schema: { model: { id: "Id" } } },
            sortable: true, resizable: true, scrollable: true, persistSelection: true,
            pageable: { refresh: false, pageSizes: [20, 50, 100, "all"], numeric: false, input: true },
            noRecords: { template: "<div class='text-muted py-4'><i class='far fa-folder-open fa-2x d-block mb-2'></i>" + (tenXoa ? "Không có dòng nào đã xoá" : "Không có dữ liệu") + "</div>" },
            change: function () { capNhatChon(o); },
            dataBound: function () {
                var ds = this.dataSource, dau = ((ds.page() || 1) - 1) * (ds.pageSize() || 0);
                this.tbody.find(".dmb-stt").each(function (i) { this.textContent = dau + i + 1; });
                capNhatChon(o);
            },
            columns: dungCot(o)
        });
        o.cotDung = cotHien(o).map(function (x) { return x.Cot; }).join(",");
        coLai(o);
    }
    function apLoc(o) {
        var g = o.$k.find(".dmb-luoi").data("kendoGrid");
        if (!g || o.cotDung !== cotHien(o).map(function (x) { return x.Cot; }).join(",")) return dungLuoi(o);
        g.clearSelection(); g.dataSource.data(locDong(o));
    }
    function capNhatChon(o) {
        var g = o.$k.find(".dmb-luoi").data("kendoGrid"), n = g ? g.selectedKeyNames().length : 0, xoa = o.loc === "xoa";
        o.$k.find(".dmb-sochon").text(n);
        // ẩn bằng style (hook nút điện thoại của site.js ép display cho .btn, bỏ qua lớp d-none)
        o.$k.find('[data-lo="ngung"],[data-lo="dung"],[data-lo="xoa"],[data-lo="sualoat"]').toggle(!!n && !xoa);
        o.$k.find('[data-lo="phuchoi"]').toggle(!!n && xoa);
    }
    function demSo(o) {
        var ds = o.ds || [], tat = ds.length, dung = ds.filter(function (r) { return r.DangDung; }).length, coDung = ds.filter(function (r) { return r.SoDung; }).length;
        if (o.loc === "xoa") { o.$k.find(".dmb-tk").text(tat.toLocaleString("vi-VN") + " dòng đã xoá"); return; }
        o.$k.find('[data-loc="tat"] .dmb-dem').text("(" + tat + ")");
        o.$k.find('[data-loc="dung"] .dmb-dem').text("(" + dung + ")");
        o.$k.find('[data-loc="ngung"] .dmb-dem').text("(" + (tat - dung) + ")");
        o.$k.find(".dmb-tk").text((o.info.nhom ? o.info.nhom + " · " : "") + tat.toLocaleString("vi-VN") + " giá trị · " + coDung.toLocaleString("vi-VN") + " đang được dùng");
    }
    // lưới lấp đầy phần còn lại của thẻ
    function coLai(o) {
        var $g = o.$k.find(".dmb-luoi"), g = $g.data("kendoGrid"), $c = o.$k.find(".dmb");
        if (!g || !$c.length) return;
        if (w.innerWidth <= 767.98) { g.wrapper.css("height", ""); g.content && g.content.css("height", ""); return; }   // điện thoại: thẻ chảy theo trang
        var h = $c.innerHeight() - $c.children(".card-header").outerHeight();
        if (h > 200) { g.wrapper.height(h); g.resize(true); }
    }
    function chonLoc(o) { o.$k.find("[data-loc]").each(function () { nutBat(this, this.getAttribute("data-loc") === o.loc); }); }

    function nap(o) {
        kendo.ui.progress(o.$k.find(".dmb"), true);
        var can = cot(o).filter(function (x) { return x.Kieu === "chon" && x.ChonTu && !x.TuyChon && (!chonCache[x.ChonTu] || x.ChonTu === String(o.ma).toLowerCase()); });   // đợt 7: cha chọn từ chính danh mục → nạp lại mỗi lần
        return Promise.all(can.map(function (x) {
            return goi("chon", { Ma: x.ChonTu, Nguon: o.ma }).then(function (d) {
                var m = {}; (d || []).forEach(function (r) { m[String(r.Id).toUpperCase()] = r.Ten + (r.Ngung ? " (ngừng dùng)" : ""); });
                chonCache[x.ChonTu] = { ds: d || [], map: m };
            }).catch(function () { chonCache[x.ChonTu] = { ds: [], map: {} }; });
        })).then(function () { return goi("ds", { Ma: o.ma, DaXoa: o.loc === "xoa" }); })
            .then(function (d) { if (st !== o) return; o.ds = d || []; demSo(o); veCha(o); dungLuoi(o); })
            .catch(function (er) { if (st !== o) return; o.ds = []; demSo(o); dungLuoi(o); bao(er.message, true); })
            .then(function () { kendo.ui.progress(o.$k.find(".dmb"), false); });
    }

    // ô «Thuộc …»: các dòng cha có trong danh mục + số dòng con; giữ lựa chọn khi tải lại
    function veCha(o) {
        var x = cotCha(o), $i = o.$k.find(".dmb-cha");
        if (!x || !$i.length) return;
        o.chaCot = x.Cot;
        var map = (chonCache[x.ChonTu] && chonCache[x.ChonTu].map) || {}, dem = {};
        (o.ds || []).forEach(function (r) { var k = khoaCha(r[x.Cot]); dem[k] = (dem[k] || 0) + 1; });
        var ds = Object.keys(dem).map(function (k) { return { Id: k, Ten: (k === "_" ? "(Chưa chọn)" : (map[k] || "(không rõ)")) + " · " + dem[k] }; })
            .sort(function (a, b) { return a.Ten.localeCompare(b.Ten, "vi"); });
        if (o.cha && !dem[o.cha]) o.cha = "";
        var dd = $i.data("kendoDropDownList");
        if (!dd) {
            dd = $i.kendoDropDownList({
                dataTextField: "Ten", dataValueField: "Id", valuePrimitive: true, filter: "contains", autoWidth: true,
                optionLabel: "Tất cả · " + x.Nhan.replace(/^Thuộc\s+/i, "").toLowerCase(),
                change: function () { o.cha = this.value() || ""; apLoc(o); }
            }).data("kendoDropDownList");
            dd.wrapper.css("width", "220px");
        }
        dd.setDataSource(ds); dd.value(o.cha || "");
    }

    /* ---------- cửa sổ Thêm / Sửa / Nhật ký — Kendo Window như PopupDetail chuẩn ---------- */
    function moCuaSo(tieuDe, html, rong) {
        var nho = w.innerWidth <= 991;
        if (!cuaSo) {
            cuaSo = $('<div id="dmbCuaSo" class="dmb-cuaso"></div>').appendTo(document.body).kendoWindow({
                visible: false, modal: true, draggable: false, resizable: false, actions: ["close"],
                close: function () { $(document).off("keydown.dmbcs"); setTimeout(function () { if (cuaSo) cuaSo.content(""); }, 300); }
            }).data("kendoWindow");
        }
        cuaSo.setOptions({ title: tieuDe, width: nho ? "100%" : (rong || 620), height: nho ? w.innerHeight + "px" : undefined, maxHeight: nho ? w.innerHeight : Math.round(w.innerHeight * 0.9) });
        cuaSo.content(html);
        cuaSo.open();
        if (nho && typeof w.sbGhimModalMobile === "function") w.sbGhimModalMobile(cuaSo); else cuaSo.center();
        return cuaSo;
    }
    function dongCuaSo() { if (cuaSo && cuaSo.element.is(":visible")) cuaSo.close(); }
    function cuaSoMo() { return !!(cuaSo && cuaSo.element.is(":visible")); }

    function moForm(o, r) {
        var c = cot(o), moi = !r, sua = moi ? o.q.t : o.q.s && o.loc !== "xoa";
        r = r || {};
        var html = '<form class="dmb-form" novalidate><div class="modal-body"><div class="row">' +
            c.map(function (x, i) {
                var v = r[x.Cot], id = "dmbO" + i, bb = x.BatBuoc ? ' <span class="text-danger">*</span>' : "", dis = sua && !(x.KhoaKhiSua && !moi) ? "" : " disabled";   // đợt 8: «KhoaKhiSua» — mã code đang dùng (phụ cấp) chỉ nhập khi thêm
                if (moi && v == null && x.MacDinh != null) v = x.MacDinh;
                if (moi && v == null && x.Vai === "cha" && o.cha && o.cha !== "_") v = o.cha;   // đang lọc «Thuộc …» thì thêm vào đúng nhóm đó
                if (x.Kieu === "gio") return '<div class="col-md-6 form-group"><label for="' + id + '">' + e(x.Nhan) + bb + '</label><input id="' + id + '" name="' + e(x.Cot) + '" data-kieu="gio" data-i="' + i + '" style="width:100%"' + dis + "></div>";
                if (x.Kieu === "ngay") return '<div class="col-md-6 form-group"><label for="' + id + '">' + e(x.Nhan) + bb + '</label><input id="' + id + '" name="' + e(x.Cot) + '" data-kieu="ngay" data-no-vi="1" data-i="' + i + '" style="width:100%"' + dis + "></div>";   // đợt 5
                if (x.Kieu === "co") return '<div class="col-md-12 form-group"><div class="custom-control custom-checkbox"><input type="checkbox" class="custom-control-input" id="' + id + '" name="' + e(x.Cot) + '"' + (v === true || v === 1 ? " checked" : "") + dis + '><label class="custom-control-label" for="' + id + '">' + e(x.Nhan) + "</label></div></div>";
                var lb = '<label for="' + id + '">' + e(x.Nhan) + bb + "</label>", dai = /^(GhiChu|MoTa)$/i.test(x.Cot);
                if (x.Kieu === "chon") return '<div class="col-md-12 form-group">' + lb + '<input id="' + id + '" name="' + e(x.Cot) + '" data-kieu="chon" data-i="' + i + '" style="width:100%"' + dis + "></div>";
                if (laSo(x)) return '<div class="col-md-6 form-group">' + lb + '<input id="' + id + '" name="' + e(x.Cot) + '" data-kieu="so" data-i="' + i + '" style="width:100%"' + dis + "></div>";
                if (dai) return '<div class="col-md-12 form-group">' + lb + '<textarea class="form-control" rows="3" id="' + id + '" name="' + e(x.Cot) + '"' + dis + ">" + e(v) + "</textarea></div>";
                return '<div class="col-md-' + (x.Vai === "ma" ? 6 : 12) + ' form-group">' + lb + '<input class="form-control" id="' + id + '" name="' + e(x.Cot) + '" type="text" value="' + e(v) + '"' + (x.BatBuoc ? " required" : "") + dis + ' autocomplete="off"></div>';
            }).join("") +
            (moi ? "" : '<div class="col-md-12"><div class="alert alert-light border mb-0 dmb-ttin">' +
                (r.SoDung ? '<div><i class="fas fa-link text-primary mr-2" aria-hidden="true"></i>Đang dùng ở <b>' + Number(r.SoDung).toLocaleString("vi-VN") + "</b> chỗ — đổi tên sẽ hiện ở mọi nơi đang dùng.</div>" : '<div><i class="fas fa-unlink text-muted mr-2" aria-hidden="true"></i>Chưa nơi nào dùng.</div>') +
                (r.NguoiSua ? '<div class="text-muted"><i class="fas fa-user-edit mr-2" aria-hidden="true"></i>Sửa lần cuối: ' + e(r.NguoiSua) + " · " + ngay(r.NgaySua, true) + "</div>" : "") +
                '<button type="button" class="btn btn-sm btn-light border mt-1" data-lam="lsdong"><i class="fas fa-history mr-1" aria-hidden="true"></i>Lịch sử dòng này</button></div></div>') +
            '<div class="col-md-12"><div class="alert alert-danger mb-0 mt-3 dmb-loi" role="alert" hidden></div></div>' +
            "</div></div>" +
            '<div class="modal-footer justify-content-between">' +
            '<div class="d-flex flex-wrap align-items-center mr-auto dmb-chantrai">' +
            '<button type="button" class="btn btn-light" data-cs="dong" title="Quay lại (Esc)" aria-label="Quay lại"><i class="fas fa-arrow-alt-circle-left" aria-hidden="true"></i></button>' +
            (!moi && o.cfg.CoNgung && o.q.s && o.loc !== "xoa" ? '<button type="button" class="btn btn-light border" data-cs="doidung">' + (r.DangDung ? '<i class="fas fa-pause-circle mr-1" aria-hidden="true"></i>Ngừng dùng' : '<i class="fas fa-play-circle mr-1" aria-hidden="true"></i>Dùng lại') + "</button>" : "") +
            (!moi && o.q.x && o.loc !== "xoa" ? '<button type="button" class="btn btn-light border text-danger" data-cs="xoa"' + (r.SoDung ? ' disabled title="' + (o.cfg.CoNgung ? 'Đang dùng — chọn Ngừng dùng thay vì xoá' : 'Đang dùng — không xoá được') + '"' : "") + '><i class="fas fa-trash-alt mr-1" aria-hidden="true"></i>Xoá</button>' : "") +
            "</div><div>" +
            (sua ? '<button type="submit" class="btn btn-primary" title="Ctrl+S"><i class="fas fa-check-square" aria-hidden="true"></i> Lưu</button>' : "") +
            (sua && moi ? ' <button type="button" class="btn btn-success" data-cs="luutiep"><i class="fad fa-save" aria-hidden="true"></i> Lưu và thêm</button>' : "") +
            "</div></div></form>";
        var tieuDe = moi ? "Thêm " + o.cfg.TenGoi.toLowerCase() : (sua ? "Cập nhật " : "Xem ") + o.cfg.TenGoi.toLowerCase();
        var win = moCuaSo(tieuDe, html, 620), $f = win.element.find("form");
        // ô số / ô chọn: thành phần Kendo như popup chuẩn
        $f.find('[data-kieu="so"]').each(function () {
            var x = c[+this.getAttribute("data-i")], v = r[x.Cot];
            if (moi && v == null && x.MacDinh != null) v = x.MacDinh;
            $(this).kendoNumericTextBox({ format: x.Kieu === "nguyen" ? "n0" : "#,##0.##", decimals: x.Kieu === "nguyen" ? 0 : 4, restrictDecimals: x.Kieu === "nguyen", spinners: false, min: x.Min == null ? null : x.Min, max: x.Max == null ? null : x.Max, value: v == null || v === "" ? null : Number(v) });
            if (!sua) $(this).data("kendoNumericTextBox").enable(false);
        });
        $f.find('[data-kieu="gio"]').each(function () {
            var x = c[+this.getAttribute("data-i")], v = r[x.Cot] || "", m = /^(\d{1,2}):(\d{2})/.exec(String(v));
            $(this).kendoTimePicker({ format: "HH:mm", parseFormats: ["HH:mm", "H:mm", "HHmm"], interval: 15, value: m ? new Date(2000, 0, 1, +m[1], +m[2]) : null });
            if (!sua) $(this).data("kendoTimePicker").enable(false);
        });
        $f.find('[data-kieu="ngay"]').each(function () {   // đợt 5: ô ngày tiếng Việt dd/MM/yyyy
            var x = c[+this.getAttribute("data-i")], m = /^(\d{4})-(\d{2})-(\d{2})/.exec(String(r[x.Cot] || ""));
            $(this).kendoDatePicker({ format: "dd/MM/yyyy", parseFormats: ["dd/MM/yyyy", "d/M/yyyy", "ddMMyyyy", "yyyy-MM-dd"], culture: kendo.cultures["vi-VN"] ? "vi-VN" : undefined, value: m ? new Date(+m[1], +m[2] - 1, +m[3]) : null });
            if (!sua) $(this).data("kendoDatePicker").enable(false);
        });
        $f.find('[data-kieu="chon"]').each(function () {
            var x = c[+this.getAttribute("data-i")], v = r[x.Cot] || (moi && x.Vai === "cha" && o.cha && o.cha !== "_" ? o.cha : ""), vk = String(v).toUpperCase();
            // dòng «ngừng dùng» không chọn mới được, trừ giá trị đang có của dòng này
            var tuCay = x.ChonTu === String(o.ma).toLowerCase() && r && r.Id != null ? String(r.Id).toUpperCase() : null;   // đợt 7: cây tự tham chiếu — bỏ chính dòng đang sửa
            var ds = ((chonCache[x.ChonTu] && chonCache[x.ChonTu].ds) || []).filter(function (d) { return (!d.Ngung || String(d.Id).toUpperCase() === vk) && String(d.Id).toUpperCase() !== tuCay; })
                .map(function (d) { return { Id: d.Id, Ten: d.Ten + (d.Ngung ? " (ngừng dùng)" : "") }; });
            $(this).kendoDropDownList({ dataSource: ds, dataTextField: "Ten", dataValueField: "Id", optionLabel: "— Chọn —", filter: "contains", valuePrimitive: true, value: v || "" });
            if (!sua) $(this).data("kendoDropDownList").enable(false);
        });
        o.dangSua = moi ? null : r; o.sua = sua;
        win.element.off(".dmbcs")
            .on("submit.dmbcs", "form", function (ev) { ev.preventDefault(); if (o.sua) luu(o, false); })
            .on("click.dmbcs", "[data-cs]", function () {
                var l = this.getAttribute("data-cs");
                if (l === "dong") dongCuaSo();
                else if (l === "luutiep") luu(o, true);
                else if (l === "doidung" && o.dangSua) lamLo(o, o.dangSua.DangDung ? "ngung" : "dung", [o.dangSua.Id]);
                else if (l === "xoa" && o.dangSua) lamLo(o, "xoa", [o.dangSua.Id]);
            })
            .on("click.dmbcs", '[data-lam="lsdong"]', function (ev) { ev.preventDefault(); if (o.dangSua) moLs(o, o.dangSua.Id); });
        $(document).off("keydown.dmbcs").on("keydown.dmbcs", function (ev) {
            if (!cuaSoMo()) return;
            if (ev.key === "Escape" && !$(".k-animation-container:visible .k-list-container").length) { ev.preventDefault(); ev.stopImmediatePropagation(); dongCuaSo(); }
            else if ((ev.ctrlKey || ev.metaKey) && (ev.key === "s" || ev.key === "S") && o.sua && cuaSo.element.find("form").length) { ev.preventDefault(); luu(o, false); }
        });
        setTimeout(function () { var f = $f.find("input.form-control:not([disabled]),textarea:not([disabled])")[0]; if (f) f.focus(); }, 60);
    }

    function luu(o, tiep) {
        // đợt 2: giá trị các ô gửi trong khối «Dong» — cột tên «Ma» của bảng (Lý do, Ngân hàng…) không đè khoá danh mục
        var $f = cuaSo.element.find("form"), dong = {}, than = { Ma: o.ma, Dong: dong }, loi = null, $loiO = null;
        if (o.dangSua) than.Id = o.dangSua.Id;
        cot(o).forEach(function (x) {
            var $i = $f.find('[name="' + x.Cot + '"]'), v;
            if (x.Kieu === "co") v = $i.prop("checked");
            else if (x.Kieu === "chon") { var dd = $i.data("kendoDropDownList"); v = dd ? (dd.value() || "") : ""; }
            else if (laSo(x)) { var nt = $i.data("kendoNumericTextBox"), n = nt ? nt.value() : null; v = n == null ? "" : String(n); }
            else if (x.Kieu === "gio") { var tp = $i.data("kendoTimePicker"), t = tp ? tp.value() : null; v = t ? p2(t.getHours()) + ":" + p2(t.getMinutes()) : ""; if (!t && String($i.val() || "").trim()) { loi = loi || "«" + x.Nhan + "» không hợp lệ (giờ:phút)."; $loiO = $loiO || $i; } }
            else if (x.Kieu === "ngay") { var dp = $i.data("kendoDatePicker"), dt = dp ? dp.value() : null; v = dt ? dt.getFullYear() + "-" + p2(dt.getMonth() + 1) + "-" + p2(dt.getDate()) : ""; if (!dt && String($i.val() || "").trim()) { loi = loi || "«" + x.Nhan + "» không hợp lệ (ngày/tháng/năm)."; $loiO = $loiO || $i; } }
            else v = String($i.val() || "").trim();
            if (!loi && x.BatBuoc && v === "") { loi = "Chưa nhập «" + x.Nhan + "»."; $loiO = $i; }
            dong[x.Cot] = x.Kieu === "co" ? (v ? "1" : "0") : v;
        });
        var $l = $f.find(".dmb-loi");
        if (loi) { $l.text(loi).prop("hidden", false); if ($loiO) $loiO.trigger("focus"); return; }
        var $b = $f.find('[type="submit"],[data-cs="luutiep"]').prop("disabled", true);
        goi("luu", than).then(function (d) {
            bao(d && d.Moi ? "Đã thêm." : "Đã lưu.");
            delete chonCache[String(o.ma).toLowerCase()];
            return nap(o).then(function () {
                if (tiep) moForm(o, null); else dongCuaSo();
            });
        }).catch(function (er) { $l.text(er.message).prop("hidden", false); $b.prop("disabled", false); });
    }

    /* ---------- hàng loạt ---------- */
    function lamLo(o, lo, ids) {
        var g = o.$k.find(".dmb-luoi").data("kendoGrid");
        ids = ids || (g ? g.selectedKeyNames() : []);
        if (!ids.length) return;
        var ten = { xoa: "Xoá", phuchoi: "Phục hồi", ngung: "Ngừng dùng", dung: "Dùng lại" }[lo];
        var noi = lo === "xoa" ? "Xoá " + ids.length + " dòng? Dòng đang dùng sẽ không xoá được (máy chủ giữ lại). Dòng đã xoá phục hồi được ở «Đã xoá»."
            : lo === "ngung" ? "Ngừng dùng " + ids.length + " dòng? Giá trị ngừng dùng không còn hiện trong ô chọn, dữ liệu cũ vẫn giữ nguyên."
                : ten + " " + ids.length + " dòng?";
        function lam() {
            var than = { Ma: o.ma, Ids: ids };
            if (lo === "ngung" || lo === "dung") than.Dung = lo === "dung";
            goi(lo === "dung" ? "ngung" : lo, than).then(function (d) {
                bao(ten + ": " + ((d && d.SoDong) || 0) + " dòng.");
                delete chonCache[String(o.ma).toLowerCase()]; dongCuaSo(); return nap(o);
            }).catch(function (er) { bao(er.message, true); });
        }
        if (lo === "dung" || lo === "phuchoi") lam(); else hoi(noi, ten, ten, lam);
    }

    /* ---------- nhật ký ---------- */
    var TT = { THEM: ["Thêm", "g"], SUA: ["Sửa", "p"], XOA: ["Xoá", "d"], PHUCHOI: ["Phục hồi", "g"], NGUNG: ["Ngừng dùng", "w"], DUNG: ["Dùng lại", "g"] };
    function moLs(o, id) {
        var win = moCuaSo("Nhật ký" + (id ? " — dòng đang xem" : " — " + o.cfg.TenGoi), '<div class="modal-body dmb-ls"><div class="text-muted py-4 text-center"><i class="fas fa-circle-notch fa-spin mr-1" aria-hidden="true"></i>Đang tải...</div></div>' +
            '<div class="modal-footer"><button type="button" class="btn btn-light mr-auto" data-cs="dong" title="Quay lại (Esc)" aria-label="Quay lại"><i class="fas fa-arrow-alt-circle-left" aria-hidden="true"></i></button></div>', 640);
        win.element.off(".dmbcs").on("click.dmbcs", '[data-cs="dong"]', dongCuaSo);
        $(document).off("keydown.dmbcs").on("keydown.dmbcs", function (ev) { if (cuaSoMo() && ev.key === "Escape") { ev.preventDefault(); ev.stopImmediatePropagation(); dongCuaSo(); } });
        goi("ls", { Ma: o.ma, Id: id || "" }).then(function (d) {
            var c = cot(o), tenCot = cotTen(o).Cot;
            var html = (d || []).map(function (x) {
                var t = TT[x.ThaoTac] || [x.ThaoTac, ""], tr = {}, sa = {};
                try { tr = x.Truoc ? JSON.parse(x.Truoc) : {}; } catch (er) { }
                try { sa = x.Sau ? JSON.parse(x.Sau) : {}; } catch (er) { }
                var doi = x.ThaoTac === "SUA" ? c.filter(function (k) { return String(tr[k.Cot] == null ? "" : tr[k.Cot]) !== String(sa[k.Cot] == null ? "" : sa[k.Cot]); })
                    .map(function (k) { return "<li><span class='text-muted'>" + e(k.Nhan) + ":</span> <s class='text-muted'>" + (e(giaTri(k, tr[k.Cot])) || "—") + "</s> → <b>" + (e(giaTri(k, sa[k.Cot])) || "—") + "</b></li>"; }).join("") : "";
                return '<li class="list-group-item px-0"><div class="d-flex align-items-center flex-wrap" style="gap:8px"><span class="sbm-pill ' + t[1] + '">' + e(t[0]) + "</span><b>" + e((sa[tenCot] != null ? sa[tenCot] : tr[tenCot]) || "") + "</b>" +
                    '<span class="sbm-phu ml-auto">' + e(x.Nguoi || "") + " · " + ngay(x.Ngay, true) + "</span></div>" + (doi ? '<ul class="mb-0 mt-1 pl-3">' + doi + "</ul>" : "") + "</li>";
            }).join("");
            win.element.find(".dmb-ls").html(html ? '<ul class="list-group list-group-flush">' + html + "</ul>" : "<div class='text-muted py-4 text-center'><i class='far fa-folder-open fa-2x d-block mb-2'></i>Chưa có thay đổi nào qua màn này.</div>");
        }).catch(function (er) { win.element.find(".dmb-ls").html('<div class="alert alert-danger mb-0">' + e(er.message) + "</div>"); });
    }

    function xuat(o) {
        var c = cot(o), ds = locDong(o);
        function q(s) { s = String(s == null ? "" : s); return /[",;\n]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s; }
        var dong = [["STT"].concat(c.map(function (x) { return x.Nhan; }), o.cfg.CoNgung ? ["Trạng thái"] : [], ["Nơi dùng", "Người sửa", "Ngày sửa"]).map(q).join(",")];
        ds.forEach(function (r, i) {
            dong.push([i + 1].concat(c.map(function (x) { return laSo(x) ? (r[x.Cot] == null ? "" : r[x.Cot]) : giaTri(x, r[x.Cot]); }),
                o.cfg.CoNgung ? [r.DangDung ? "Đang dùng" : "Ngừng"] : [], [r.SoDung || 0, r.NguoiSua || "", ngay(r.NgaySua, true)]).map(q).join(","));
        });
        var a = document.createElement("a");
        a.href = URL_.createObjectURL(new Blob(["﻿" + dong.join("\r\n")], { type: "text/csv;charset=utf-8" }));
        a.download = bo(o.cfg.TenGoi).replace(/[^a-z0-9]+/g, "-") + ".csv";
        document.body.appendChild(a); a.click(); setTimeout(function () { URL_.revokeObjectURL(a.href); a.remove(); }, 500);
    }
    var URL_ = w.URL || w.webkitURL;

    /* ---------- đợt 10: Nhập Excel hàng loạt + Sửa hàng loạt — mỗi dòng qua lệnh «nhap» (máy chủ chạy đúng «luu»: kiểm tra + nhật ký) ---------- */
    var NHAP_TOI_DA = 500;
    function napXlsx() {
        if (w.XLSX) return Promise.resolve(w.XLSX);
        return new Promise(function (ok, loi) {
            $.ajax({ url: "/lib/sheetjs/xlsx.full.min.js", dataType: "script", cache: true })
                .done(function () { w.XLSX ? ok(w.XLSX) : loi(new Error("Không tải được thư viện Excel.")); })
                .fail(function () { loi(new Error("Không tải được thư viện Excel.")); });
        });
    }
    function cotNhap(o) { return cot(o); }
    // cột nhận ra dòng đang có: mã (khi dòng có mã); không có mã thì tên + cột «TrungCung» + cột cha (tên chỉ không trùng trong cùng nhóm)
    function cotMa(o) { return cot(o).filter(function (x) { return x.Vai === "ma"; })[0]; }
    function cotTenKhoa(o) {
        var c = cot(o), ten = c.filter(function (x) { return x.Vai === "ten"; })[0];
        if (!ten) return [];
        var ds = [ten].concat((ten.TrungCung || []).map(function (k) { return c.filter(function (x) { return x.Cot === k; })[0]; }).filter(Boolean));
        c.forEach(function (x) { if (x.Vai === "cha" && ds.indexOf(x) < 0) ds.push(x); });
        return ds;
    }
    function cotKhoa(o) { var ma = cotMa(o); return ma ? [ma] : cotTenKhoa(o); }
    function giaTriKhoa(x, v) {
        if (v == null) return "";
        if (x.Kieu === "ngay") return String(v).slice(0, 10);
        return bo(String(v)).replace(/\s+/g, " ").trim();
    }
    function khoaDong(o, d) {
        var ma = cotMa(o);
        if (ma && giaTriKhoa(ma, d[ma.Cot]) !== "") return "M\u0001" + giaTriKhoa(ma, d[ma.Cot]);
        return "T\u0001" + cotTenKhoa(o).map(function (x) { return giaTriKhoa(x, d[x.Cot]); }).join("\u0001");
    }
    function p2s(n) { return (n < 10 ? "0" : "") + n; }
    // giá trị ô Excel → giá trị gửi máy chủ; trả {v} hoặc {loi}
    function doiO(x, v) {
        if (v == null || (typeof v === "string" && v.trim() === "")) return { v: "" };
        if (x.Kieu === "co") { var s = bo(String(v)).trim(); return { v: /^(co|x|1|true|yes|dung)$/.test(s) ? "1" : /^(khong|0|false|no)$/.test(s) ? "0" : null, loi: /^(co|x|1|true|yes|dung|khong|0|false|no)$/.test(s) ? null : "«" + x.Nhan + "»: ghi Có / Không" }; }
        if (x.Kieu === "ngay") {
            if (v instanceof Date && !isNaN(v)) return { v: v.getFullYear() + "-" + p2s(v.getMonth() + 1) + "-" + p2s(v.getDate()) };
            var m = /^(\d{1,2})[\/.\-](\d{1,2})[\/.\-](\d{4})$/.exec(String(v).trim()), m2 = /^(\d{4})-(\d{2})-(\d{2})/.exec(String(v).trim());
            if (m) return { v: m[3] + "-" + p2s(+m[2]) + "-" + p2s(+m[1]) };
            if (m2) return { v: m2[1] + "-" + m2[2] + "-" + m2[3] };
            return { loi: "«" + x.Nhan + "»: ngày không đọc được (dd/mm/yyyy)" };
        }
        if (x.Kieu === "gio") {
            if (typeof v === "number") { var p = Math.round(v * 1440); return { v: p2s(Math.floor(p / 60) % 24) + ":" + p2s(p % 60) }; }
            var g = /^(\d{1,2}):(\d{2})/.exec(String(v).trim());
            return g ? { v: p2s(+g[1]) + ":" + g[2] } : { loi: "«" + x.Nhan + "»: giờ dạng HH:mm" };
        }
        if (laSo(x)) {
            if (typeof v === "number") return { v: String(v) };
            var t = String(v).trim().replace(/\s/g, "");
            if (/^-?\d{1,3}(\.\d{3})+(,\d+)?$/.test(t)) t = t.replace(/\./g, "").replace(",", ".");   // 1.234.567,5 (kiểu Việt)
            else t = t.replace(",", ".");
            return isNaN(+t) ? { loi: "«" + x.Nhan + "»: không phải số" } : { v: String(+t) };
        }
        if (x.Kieu === "chon") {
            var ds = (chonCache[x.ChonTu] && chonCache[x.ChonTu].ds) || [];
            var mk = /\[([^\]]+)\]\s*$/.exec(String(v));   // «Tên [mã]» — tệp mẫu ghi kèm mã khi tên bị trùng
            if (mk) v = mk[1];
            var b = bo(String(v)).trim();
            var h = ds.filter(function (d) { return String(d.Id).toUpperCase() === String(v).trim().toUpperCase() || bo(d.Ten).trim() === b; });
            if (h.length === 1) return { v: String(h[0].Id) };
            // mã gốc (tệp mẫu ghi mã khi giá trị đang lưu không còn trong ô chọn) → giữ nguyên, máy chủ kiểm
            if (!h.length && /^([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}|\d+)$/i.test(String(v).trim())) return { v: String(v).trim() };
            return { loi: "«" + x.Nhan + "»: không tìm thấy «" + v + "»" + (h.length > 1 ? " (trùng tên)" : "") };
        }
        return { v: String(v).trim() };
    }
    function giaTriGui(x, v) {   // giá trị đang lưu → dạng gửi lại máy chủ
        if (v == null) return "";
        if (x.Kieu === "co") return v === true || v === 1 || v === "true" ? "1" : "0";
        if (x.Kieu === "ngay") return String(v).slice(0, 10);
        if (x.Kieu === "gio") return String(v).slice(0, 5);
        return String(v);
    }
    function dongDayDu(o, r) { var d = { Id: r.Id }; cot(o).forEach(function (x) { d[x.Cot] = giaTriGui(x, r[x.Cot]); }); return d; }

    function tenChonMau(x, v) {   // tên trong ô chọn; tên trùng (hoặc không còn trong ô chọn) thì kèm mã để nhập lại đúng dòng
        var t = giaTri(x, v); if (!t) return String(v);
        var ds = (chonCache[x.ChonTu] && chonCache[x.ChonTu].ds) || [], b = bo(t).trim();
        return ds.filter(function (d) { return bo(d.Ten).trim() === b; }).length > 1 ? t + " [" + v + "]" : t;
    }
    function taiMau(o) {
        napXlsx().then(function (X) {
            var c = cotNhap(o), aoa = [c.map(function (x) { return x.Nhan + (x.BatBuoc ? " *" : ""); })];
            (o.ds || []).forEach(function (r) {
                aoa.push(c.map(function (x) { var v = r[x.Cot]; if (v == null) return ""; if (laSo(x)) return Number(v); if (x.Kieu === "chon") return tenChonMau(x, v); return x.Kieu === "co" || x.Kieu === "ngay" || x.Kieu === "gio" ? giaTri(x, v) : String(v); }));
            });
            var ws = X.utils.aoa_to_sheet(aoa); ws["!cols"] = c.map(function (x) { return { wch: x.Vai === "ten" ? 34 : 16 }; });
            var wb = X.utils.book_new(); X.utils.book_append_sheet(wb, ws, "Danh muc");
            X.writeFile(wb, bo(o.cfg.TenGoi).replace(/[^a-z0-9]+/g, "-") + "-mau-nhap.xlsx");
        }).catch(function (er) { bao(er.message, true); });
    }

    // bảng (dòng đầu = tiêu đề) → danh sách dòng gửi máy chủ + lỗi phía trình duyệt
    function phanTich(o, aoa) {
        var c = cotNhap(o), tieuDe = (aoa[0] || []).map(function (h) { return bo(String(h == null ? "" : h)).replace(/\*/g, "").trim(); });
        var viTri = {}; c.forEach(function (x) {
            var i = tieuDe.indexOf(bo(x.Nhan).trim()); if (i < 0) i = tieuDe.indexOf(bo(x.Cot)); if (i >= 0) viTri[x.Cot] = i;
        });
        var khoa = cotKhoa(o);
        if (!Object.keys(viTri).length) return { loi: "Không nhận ra cột nào — dòng đầu phải là tiêu đề như tệp mẫu." };
        var ma = cotMa(o), tk = cotTenKhoa(o);
        if (!(ma && viTri[ma.Cot] != null) && tk.some(function (x) { return viTri[x.Cot] == null; }))
            return { loi: "Thiếu cột nhận dạng: " + (ma ? "«" + ma.Nhan + "» hoặc " : "") + tk.map(function (x) { return "«" + x.Nhan + "»"; }).join(" + ") + "." };
        // dòng đang có: theo mã (nếu có) và theo tên; khoá trùng nhiều dòng thì không dùng để nhận (tránh sửa nhầm)
        var coSan = {}, nhieu = {};
        (o.ds || []).forEach(function (r) {
            var ks = [khoaDong(o, r)], kt = "T\u0001" + tk.map(function (x) { return giaTriKhoa(x, r[x.Cot]); }).join("\u0001");
            if (ks.indexOf(kt) < 0) ks.push(kt);
            ks.forEach(function (k) { if (coSan[k]) (nhieu[k] = nhieu[k] || [coSan[k]]).push(r); coSan[k] = r; });
        });
        var daGap = {}, dong = [];
        for (var i = 1; i < aoa.length; i++) {
            var hang = aoa[i] || [];
            if (!hang.some(function (v) { return v != null && String(v).trim() !== ""; })) continue;
            var d = {}, loi = [];
            c.forEach(function (x) { if (viTri[x.Cot] == null) return; var k = doiO(x, hang[viTri[x.Cot]]); if (k.loi) loi.push(k.loi); else d[x.Cot] = k.v; });
            var kd = khoaDong(o, d), cu = nhieu[kd] ? null : coSan[kd], tt = "them";
            if (nhieu[kd]) {   // dữ liệu cũ đã trùng: dòng y hệt một dòng đang có thì coi là không đổi, khác thì báo
                var y = nhieu[kd].filter(function (r) { return c.every(function (x) { return d[x.Cot] == null || String(d[x.Cot]).trim() === giaTriGui(x, r[x.Cot]).trim(); }); })[0];
                if (y) { dong.push({ hang: i + 1, tt: "giu", dong: d, ten: d[(c.filter(function (x) { return x.Vai === "ten"; })[0] || c[0]).Cot] || "", loi: null }); continue; }
                loi.push("khớp nhiều dòng đang có — thêm cột mã để phân biệt");
            }
            if (daGap[kd]) loi.push("trùng dòng " + daGap[kd] + " trong tệp");
            daGap[kd] = i + 1;
            if (cu) {
                var du = dongDayDu(o, cu); Object.keys(d).forEach(function (k) { du[k] = d[k]; });
                var doi = c.some(function (x) { return !x.KhoaKhiSua && String(du[x.Cot] || "").trim() !== giaTriGui(x, cu[x.Cot]).trim(); });
                d = du; tt = doi ? "sua" : "giu";
            }
            if (tt === "them" && !o.q.t) loi.push("bạn chưa có quyền Thêm");
            if (tt === "sua" && !o.q.s) loi.push("bạn chưa có quyền Sửa");
            dong.push({ hang: i + 1, tt: tt, dong: d, ten: c.filter(function (x) { return x.Vai === "ten"; }).map(function (x) { return d[x.Cot]; })[0] || cotKhoa(o).map(function (x) { return d[x.Cot]; }).filter(Boolean).join(" · ") || "(trống)", loi: loi.join("; ") || null });
        }
        return { dong: dong };
    }

    // bảng dán từ Excel: ô có tab / xuống dòng / nháy kép được Excel bọc trong "…" (nháy kép bên trong viết đôi)
    function tachTsv(t) {
        var hang = [], dong = [], o = "", i = 0, n = t.length, ngoac = false;
        for (; i < n; i++) {
            var ch = t[i];
            if (ngoac) {
                if (ch === '"') { if (t[i + 1] === '"') { o += '"'; i++; } else ngoac = false; }
                else o += ch;
            }
            else if (ch === '"' && o === "") ngoac = true;
            else if (ch === "\t") { dong.push(o); o = ""; }
            else if (ch === "\n" || ch === "\r") { if (ch === "\r" && t[i + 1] === "\n") i++; dong.push(o); hang.push(dong); dong = []; o = ""; }
            else o += ch;
        }
        if (o !== "" || dong.length) { dong.push(o); hang.push(dong); }
        return hang.filter(function (h) { return h.some(function (v) { return String(v).trim() !== ""; }); });
    }
    function moNhap(o) {
        if (o.loc === "xoa") { o.loc = "tat"; chonLoc(o); }
        var win = moCuaSo("Nhập Excel — " + o.cfg.TenGoi,
            '<div class="modal-body dmb-nhap">' +
            '  <ol class="pl-3 mb-3 small text-muted"><li>Tải tệp mẫu (kèm dữ liệu đang có) và sửa / thêm dòng trong Excel. Dòng trùng ' + e(cotKhoa(o).map(function (x) { return x.Nhan; }).join(" + ")) + ' với dòng đang có là <b>sửa</b>, còn lại là <b>thêm</b>.</li>' +
            '  <li>Chọn tệp hoặc dán bảng từ Excel (gồm dòng tiêu đề). Xem trước rồi bấm Lưu — có dòng lỗi thì không ghi dòng nào. Mỗi lần tối đa ' + NHAP_TOI_DA + ' dòng; mọi thay đổi ghi nhật ký, phục hồi được.</li></ol>' +
            '  <div class="d-flex flex-wrap align-items-center mb-2 dmb-nhap-nut">' +
            '    <button type="button" class="btn btn-light border" data-cs="mau"><i class="fas fa-file-download mr-1" aria-hidden="true"></i>Tải tệp mẫu</button>' +
            '    <label class="btn btn-light border mb-0"><i class="fas fa-file-upload mr-1" aria-hidden="true"></i>Chọn tệp<input type="file" accept=".xlsx,.xls,.csv" class="d-none dmb-nhap-tep" /></label>' +
            '  </div>' +
            '  <textarea class="form-control dmb-nhap-dan" rows="3" placeholder="…hoặc dán bảng từ Excel vào đây (Ctrl+V)"></textarea>' +
            '  <div class="dmb-nhap-kq mt-3"></div>' +
            "</div>" +
            '<div class="modal-footer"><button type="button" class="btn btn-light mr-auto" data-cs="dong" title="Quay lại (Esc)" aria-label="Quay lại"><i class="fas fa-arrow-alt-circle-left" aria-hidden="true"></i></button>' +
            '<button type="button" class="btn btn-success" data-cs="luunhap" disabled><i class="fad fa-save" aria-hidden="true"></i> Lưu</button></div>', 860);
        var kq = null, $k = win.element;
        function ve(pt) {
            kq = pt; var $o = $k.find(".dmb-nhap-kq"), $l = $k.find('[data-cs="luunhap"]');
            if (pt.loi) { $o.html('<div class="alert alert-danger mb-0">' + e(pt.loi) + "</div>"); $l.prop("disabled", true); return; }
            var ds = pt.dong, gui = ds.filter(function (d) { return d.tt !== "giu"; }), loi = ds.filter(function (d) { return d.loi; }).length,
                them = gui.filter(function (d) { return d.tt === "them"; }).length, sua = gui.length - them;
            var tt = { them: ['Thêm', "text-success"], sua: ['Sửa', "text-primary"], giu: ['Không đổi', "text-muted"] };
            $o.html('<div class="mb-2"><b>' + ds.length + '</b> dòng: <span class="text-success">' + them + ' thêm</span> · <span class="text-primary">' + sua + ' sửa</span> · ' + (ds.length - gui.length) + ' không đổi' +
                (loi ? ' · <span class="text-danger font-weight-bold">' + loi + " lỗi</span>" : "") + (pt.dangThu ? ' · <i class="fas fa-circle-notch fa-spin" aria-hidden="true"></i> đang kiểm tra' : "") + "</div>" +
                '<div class="table-responsive dmb-nhap-bang"><table class="table table-sm table-bordered mb-0"><thead><tr><th class="text-center" style="width:64px">Dòng</th><th style="width:96px">Thao tác</th><th>Tên</th><th>Kết quả</th></tr></thead><tbody>' +
                ds.map(function (d) { return "<tr" + (d.loi ? ' class="table-danger"' : "") + '><td class="text-center">' + d.hang + '</td><td class="' + tt[d.tt][1] + '">' + tt[d.tt][0] + "</td><td>" + e(d.ten) + "</td><td>" + (d.loi ? '<span class="text-danger">' + e(d.loi) + "</span>" : d.tt === "giu" ? "" : '<i class="fas fa-check text-success" aria-label="Hợp lệ"></i>') + "</td></tr>"; }).join("") +
                "</tbody></table></div>");
            $l.prop("disabled", !!loi || !gui.length || pt.dangThu || gui.length > NHAP_TOI_DA).html('<i class="fad fa-save" aria-hidden="true"></i> Lưu ' + gui.length + " dòng");
            if (gui.length > NHAP_TOI_DA) $o.prepend('<div class="alert alert-warning">Quá ' + NHAP_TOI_DA + " dòng cần ghi — chia tệp nhỏ hơn.</div>");
        }
        function thu(pt) {   // kiểm tra trên máy chủ (không ghi)
            if (pt.loi) return ve(pt);
            var gui = pt.dong.filter(function (d) { return d.tt !== "giu" && !d.loi; });
            if (!gui.length || gui.length > NHAP_TOI_DA) return ve(pt);
            pt.dangThu = true; ve(pt);
            goi("nhap", { Ma: o.ma, ThuNghiem: true, Dong: gui.map(function (d) { return d.dong; }) }).then(function (r) {
                (r || []).forEach(function (x) { var d = gui[x.STT - 1]; if (d && x.Loi) d.loi = x.Loi; });
            }).catch(function (er) { bao(er.message, true); pt.loiMay = true; }).then(function () { pt.dangThu = false; if (kq === pt) ve(pt); });
        }
        function docAoa(aoa) { thu(phanTich(o, aoa)); }
        $k.off(".dmbcs")
            .on("click.dmbcs", '[data-cs="dong"]', dongCuaSo)
            .on("click.dmbcs", '[data-cs="mau"]', function () { taiMau(o); })
            .on("change.dmbcs", ".dmb-nhap-tep", function () {
                var f = this.files && this.files[0]; this.value = ""; if (!f) return;
                napXlsx().then(function (X) {
                    var rd = new FileReader();
                    rd.onload = function () {
                        try {
                            var wb = X.read(new Uint8Array(rd.result), { type: "array", cellDates: true });
                            docAoa(X.utils.sheet_to_json(wb.Sheets[wb.SheetNames[0]], { header: 1, raw: true, defval: "" }));
                        } catch (er) { ve({ loi: "Không đọc được tệp: " + er.message }); }
                    };
                    rd.readAsArrayBuffer(f);
                }).catch(function (er) { bao(er.message, true); });
            })
            .on("paste.dmbcs", ".dmb-nhap-dan", function () {
                var el = this; setTimeout(function () {
                    var t = el.value; if (!t.trim()) return;
                    docAoa(tachTsv(t));
                }, 0);
            })
            .on("click.dmbcs", '[data-cs="luunhap"]', function () {
                if (!kq || !kq.dong) return;
                var gui = kq.dong.filter(function (d) { return d.tt !== "giu"; }), $b = $(this).prop("disabled", true);
                goi("nhap", { Ma: o.ma, ThuNghiem: false, Dong: gui.map(function (d) { return d.dong; }) }).then(function (r) {
                    var loi = (r || []).filter(function (x) { return x.Loi; });
                    if (loi.length) { loi.forEach(function (x) { var d = gui[x.STT - 1]; if (d) d.loi = x.Loi; }); ve(kq); bao("Có " + loi.length + " dòng lỗi — chưa ghi dòng nào.", true); return; }
                    bao("Đã nhập " + gui.length + " dòng.");
                    delete chonCache[String(o.ma).toLowerCase()]; dongCuaSo(); return nap(o);
                }).catch(function (er) { bao(er.message, true); $b.prop("disabled", false); });
            });
        $(document).off("keydown.dmbcs").on("keydown.dmbcs", function (ev) { if (cuaSoMo() && ev.key === "Escape") { ev.preventDefault(); ev.stopImmediatePropagation(); dongCuaSo(); } });
    }

    // Sửa hàng loạt: chọn nhiều dòng → đặt cùng một giá trị cho một cột
    function cotSuaLoat(o) {
        // không gồm mã / tên / cột không được trùng (đặt cùng giá trị cho nhiều dòng sẽ trùng) và cột chỉ nhập khi thêm
        return cot(o).filter(function (x) { return !x.KhoaKhiSua && x.Vai !== "ma" && x.Vai !== "ten" && !x.KhongTrung && !x.TrungToanBang; });
    }
    function moSuaLoat(o) {
        var g = o.$k.find(".dmb-luoi").data("kendoGrid"), ids = g ? g.selectedKeyNames() : [];
        var rs = (o.ds || []).filter(function (r) { return ids.indexOf(String(r.Id)) >= 0 || ids.indexOf(r.Id) >= 0; }), c = cotSuaLoat(o);
        if (!rs.length) return;
        if (!c.length) { bao("Danh mục này không có cột sửa hàng loạt được.", true); return; }
        var win = moCuaSo("Sửa hàng loạt — " + rs.length + " dòng",
            '<form class="dmb-form" novalidate><div class="modal-body"><div class="row">' +
            '<div class="col-md-6 form-group"><label for="dmbSlCot">Cột cần đổi</label><select id="dmbSlCot" class="form-control">' + c.map(function (x, i) { return '<option value="' + i + '">' + e(x.Nhan) + "</option>"; }).join("") + "</select></div>" +
            '<div class="col-md-6 form-group dmb-sl-o"></div>' +
            '<div class="col-md-12"><div class="alert alert-light border mb-0 small">Đặt cùng giá trị cho ' + rs.length + ' dòng đã chọn. Có dòng không hợp lệ thì không đổi dòng nào; mỗi dòng ghi nhật ký riêng, phục hồi được.</div></div>' +
            "</div></div>" +
            '<div class="modal-footer"><button type="button" class="btn btn-light mr-auto" data-cs="dong" title="Quay lại (Esc)" aria-label="Quay lại"><i class="fas fa-arrow-alt-circle-left" aria-hidden="true"></i></button>' +
            '<button type="submit" class="btn btn-success"><i class="fad fa-save" aria-hidden="true"></i> Áp dụng</button></div></form>', 560);
        var $k = win.element;
        function veO() {
            var x = c[+$k.find("#dmbSlCot").val()], $o = $k.find(".dmb-sl-o"), lb = '<label for="dmbSlGt">Giá trị mới</label>';
            if (x.Kieu === "co") $o.html('<label class="d-block">&nbsp;</label><div class="custom-control custom-checkbox"><input type="checkbox" class="custom-control-input" id="dmbSlGt"><label class="custom-control-label" for="dmbSlGt">' + e(x.Nhan) + "</label></div>");
            else if (x.Kieu === "chon") {
                $o.html(lb + '<input id="dmbSlGt" style="width:100%">');
                $k.find("#dmbSlGt").kendoDropDownList({ dataSource: ((chonCache[x.ChonTu] && chonCache[x.ChonTu].ds) || []).filter(function (d) { return !d.Ngung; }), dataTextField: "Ten", dataValueField: "Id", optionLabel: "— Để trống —", filter: "contains", valuePrimitive: true });
            }
            else if (x.Kieu === "ngay") { $o.html(lb + '<input id="dmbSlGt" data-no-vi="1" style="width:100%">'); $k.find("#dmbSlGt").kendoDatePicker({ format: "dd/MM/yyyy", culture: kendo.cultures["vi-VN"] ? "vi-VN" : undefined }); }
            else if (x.Kieu === "gio") $o.html(lb + '<input id="dmbSlGt" type="time" data-no-vi="1" class="form-control">');
            else $o.html(lb + '<input id="dmbSlGt" class="form-control" autocomplete="off"' + (laSo(x) ? ' inputmode="decimal"' : "") + ">");
        }
        veO();
        $k.off(".dmbcs")
            .on("click.dmbcs", '[data-cs="dong"]', dongCuaSo)
            .on("change.dmbcs", "#dmbSlCot", veO)
            .on("submit.dmbcs", "form", function (ev) {
                ev.preventDefault();
                var x = c[+$k.find("#dmbSlCot").val()], $i = $k.find("#dmbSlGt"), v;
                if (x.Kieu === "co") v = $i.prop("checked") ? "1" : "0";
                else if (x.Kieu === "chon") v = ($i.data("kendoDropDownList") && $i.data("kendoDropDownList").value()) || "";
                else if (x.Kieu === "ngay") { var d = $i.data("kendoDatePicker") && $i.data("kendoDatePicker").value(); v = d ? d.getFullYear() + "-" + p2s(d.getMonth() + 1) + "-" + p2s(d.getDate()) : ""; }
                else { var k = doiO(x, $i.val()); if (k.loi) { bao(k.loi, true); return; } v = k.v; }
                if (x.BatBuoc && v === "") { bao("Chưa nhập «" + x.Nhan + "».", true); return; }
                var $b = $k.find('[type="submit"]').prop("disabled", true);
                goi("nhap", { Ma: o.ma, ThuNghiem: false, Dong: rs.map(function (r) { var d = dongDayDu(o, r); d[x.Cot] = v; return d; }) }).then(function (r) {
                    var loi = (r || []).filter(function (y) { return y.Loi; });
                    if (loi.length) { $b.prop("disabled", false); bao("Không đổi dòng nào — " + loi.length + " dòng lỗi: " + loi.slice(0, 3).map(function (y) { return "«" + (rs[y.STT - 1] ? giaTri(cot(o).filter(function (z) { return z.Vai === "ten"; })[0] || x, rs[y.STT - 1][(cot(o).filter(function (z) { return z.Vai === "ten"; })[0] || x).Cot]) : y.STT) + "» " + y.Loi; }).join("; "), true); return; }
                    bao("Đã sửa " + rs.length + " dòng.");
                    delete chonCache[String(o.ma).toLowerCase()]; dongCuaSo(); return nap(o);
                }).catch(function (er) { bao(er.message, true); $b.prop("disabled", false); });
            });
        $(document).off("keydown.dmbcs").on("keydown.dmbcs", function (ev) { if (cuaSoMo() && ev.key === "Escape") { ev.preventDefault(); ev.stopImmediatePropagation(); dongCuaSo(); } });
    }

    /* ---------- gắn sự kiện ---------- */
    function dongCuaId(o, tr) {
        var g = o.$k.find(".dmb-luoi").data("kendoGrid"), it = g && g.dataItem($(tr).closest("tr"));
        if (!it) return null;
        return (o.ds || []).filter(function (x) { return x.Id === it.Id; })[0] || null;
    }
    function gan(o) {
        var $k = o.$k, hen = null;
        $k.on("input", ".dmb-tim input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { o.tim = v; apLoc(o); }, 150); });
        $k.on("keydown", ".dmb-tim input", function (ev) { if (ev.key === "Escape" && this.value) { ev.preventDefault(); ev.stopPropagation(); this.value = ""; o.tim = ""; apLoc(o); } });
        $k.on("click", "[data-loc]", function () {
            var cu = o.loc; o.loc = this.getAttribute("data-loc"); chonLoc(o);
            if ((cu === "xoa") !== (o.loc === "xoa")) nap(o); else apLoc(o);
        });
        $k.on("click", "[data-lo]", function () { var l = this.getAttribute("data-lo"); if (l === "sualoat") moSuaLoat(o); else lamLo(o, l); });
        $k.on("click", ".dmb-luoi [data-lam]", function (ev) {
            ev.preventDefault(); ev.stopPropagation();
            var l = this.getAttribute("data-lam"), r = dongCuaId(o, this); if (!r) return;
            if (l === "sua") moForm(o, r);
            else if (l === "xoadong") lamLo(o, "xoa", [r.Id]);
            else if (l === "phuchoidong") lamLo(o, "phuchoi", [r.Id]);
        });
        $k.on("dblclick", ".dmb-luoi tbody tr", function (ev) { if ($(ev.target).closest("input,button,a").length) return; var r = dongCuaId(o, this); if (r && o.loc !== "xoa") moForm(o, r); });
        $k.on("click", ".card-header [data-lam]", function () {
            var l = this.getAttribute("data-lam");
            if (l === "ve") { if (o.info && o.info.ve) o.info.ve(); }
            else if (l === "nap") nap(o);
            else if (l === "them") moForm(o, null);
            else if (l === "ls") moLs(o, null);
            else if (l === "xuat") xuat(o);
            else if (l === "nhap") moNhap(o);   // đợt 10
        });
        $(w).off("resize.dmb").on("resize.dmb", function () { clearTimeout(o.henCo); o.henCo = setTimeout(function () { if (st === o) coLai(o); }, 120); });
        $(document).off("keydown.dmb").on("keydown.dmb", function (ev) {
            if (st !== o || !$k.is(":visible") || cuaSoMo()) return;
            var go = ev.target && (/^(INPUT|TEXTAREA|SELECT)$/.test(ev.target.tagName) || ev.target.isContentEditable);
            if (!go && (ev.key === "n" || ev.key === "N") && !ev.ctrlKey && !ev.metaKey && !ev.altKey && o.q.t && o.loc !== "xoa") { ev.preventDefault(); moForm(o, null); }
        });
    }

    w.SBDmChung = {
        // $k: khung chứa; ma: mã danh mục (controller); q: "tsx"
        // info: { ten, mota, nhom, icon, url (màn cũ), ve (hàm quay về danh sách — điện thoại) }
        mo: function ($k, ma, q, info) {
            ma = String(ma || "").toLowerCase();
            $k.off();
            dongCuaSo();
            var o = st = { $k: $k, ma: ma, q: { t: (q || "").indexOf("t") >= 0, s: (q || "").indexOf("s") >= 0, x: (q || "").indexOf("x") >= 0 }, info: info || {}, loc: "tat", tim: "", ds: [] };
            $k.html('<div class="text-muted py-5 text-center"><i class="fas fa-circle-notch fa-spin mr-1" aria-hidden="true"></i>Đang mở...</div>');
            return layCauHinh().then(function (ch) {
                if (st !== o) return;
                o.cfg = ch[ma];
                if (o.cfg && o.cfg.ChiSua) { o.q.t = false; o.q.x = false; }
                // đợt 9: cột «TuyChon» (danh sách cố định) → dùng như ô chọn, nguồn nạp sẵn không gọi máy chủ
                if (o.cfg) (o.cfg.Cot || []).forEach(function (x) {
                    if (!x.TuyChon || x.Kieu === "chon") return;
                    x.Kieu = "chon"; x.ChonTu = "_tc_" + String(ma).toLowerCase() + "_" + x.Cot;
                    var m = {}; x.TuyChon.forEach(function (t) { m[String(t.Id).toUpperCase()] = t.Ten; });
                    chonCache[x.ChonTu] = { ds: x.TuyChon.map(function (t) { return { Id: t.Id, Ten: t.Ten }; }), map: m, coDinh: true };
                });   // đợt 8: danh mục hệ thống chỉ sửa (code dùng số cố định)
                if (!o.cfg) { $k.html('<div class="text-muted py-5 text-center"><i class="fas fa-exclamation-circle fa-2x d-block mb-2" aria-hidden="true"></i>Danh mục chưa có cấu hình bộ máy chung.</div>'); return; }
                veKhung(o); chonLoc(o); gan(o); return nap(o);
            }).catch(function (er) { if (st === o) $k.html('<div class="text-muted py-5 text-center"><i class="fas fa-exclamation-triangle fa-2x d-block mb-2" aria-hidden="true"></i>' + e(er.message) + "</div>"); });
        },
        nap: function () { if (st && st.cfg) { dongCuaSo(); return nap(st); } },
        // số dòng từng danh mục (đếm ở danh sách trái)
        soDong: function () { return layCauHinh().then(function (ch) { var m = {}; Object.keys(ch).forEach(function (k) { m[k] = ch[k].SoDong; }); return m; }); },
        dangMoNgan: function () { return cuaSoMo(); },
        dong: function () { st = null; dongCuaSo(); $(document).off("keydown.dmb keydown.dmbcs"); $(w).off("resize.dmb"); }
    };
})(window, jQuery);
