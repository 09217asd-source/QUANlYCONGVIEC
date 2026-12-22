/* 07/12/2026 — MÀN DANH MỤC ĐƠN dùng chung (Dân tộc / Tôn giáo / Quốc tịch / Mối quan hệ gia đình / Nơi làm việc chấm công lao động / Loại dự án / Đơn vị tính).
   Mối quan hệ: bảng không có xoá mềm → ẩn «Đã xoá», xoá hẳn mục chưa dùng. View: Views/DanhMuc/_DanhMucDon.cshtml.
   Sửa tại chỗ: bấm ô → gõ → Enter / rời ô = lưu, Esc = huỷ; «Thêm» = dòng trống đầu bảng (lưu khi có tên); chọn nhiều → Xoá (xoá mềm);
   «Đã xoá» → chọn → Phục hồi. Dữ liệu: POST /<loai>/DanhMucDon/{ds|luu|xoa|phuchoi} → BE api/<loai>/dm-* (BE kiểm quyền + chặn xoá mục đang dùng). */
(function () {
    "use strict";
    var $k = $("#dmdKhung"); if (!$k.length) return;
    var loai = $k.data("loai"), tenDm = $k.data("ten");
    var coThem = $k.data("them") == 1, coSua = $k.data("sua") == 1, coXoa = $k.data("xoa") == 1;
    var qt = loai === "quoctich", mqh = loai === "moiquanhe", nlv = loai === "noilamviecchinhly", lda = loai === "loaiduan", dvt = loai === "donvitinh";
    var xoaMem = !mqh;
    var DEM = dvt ? { t: "Số tài sản", g: "Số tài sản đang dùng đơn vị này" } : lda ? { t: "Số dự án", g: "Số dự án + cơ hội kinh doanh đang dùng" } : nlv ? { t: "Lượt dùng", g: "Số lượt đang dùng ở nhân sự / chấm công / bảng lương lao động dự án" }
        : mqh ? { t: "Đang dùng", g: "Số quan hệ gia đình trong hồ sơ nhân sự đang dùng" } : { t: "Số người", g: "Số hồ sơ nhân sự đang dùng" };
    // cột: k = khoá dữ liệu, t = tiêu đề, kieu: text | so | bat (bật/tắt)
    var COT = mqh ? [{ k: "TenGoi", t: "Mối quan hệ" }]
        : dvt ? [{ k: "TenGoi", t: "Đơn vị tính" }, { k: "Ma", t: "Mã" }, { k: "MoTa", t: "Mô tả" }, { k: "DangDung", t: "Đang dùng", kieu: "bat" }]
        : lda ? [{ k: "TenGoi", t: "Loại dự án" }, { k: "Ma", t: "Mã" }, { k: "DangDung", t: "Đang dùng", kieu: "bat" }]
        : nlv ? [{ k: "TenGoi", t: "Tên nơi làm việc" }, { k: "Ma", t: "Mã" }, { k: "DiaChi", t: "Địa chỉ" }, { k: "MoTa", t: "Mô tả" }, { k: "ThuTu", t: "Thứ tự", kieu: "so" }, { k: "GhiChu", t: "Ghi chú" }]
        : qt
        ? [{ k: "TenTiengViet", t: "Tên nước", bat: 1 }, { k: "TenGoi", t: "Quốc tịch" }, { k: "TenTiengAnh", t: "Tên tiếng Anh" },
           { k: "KhuVuc", t: "Khu vực" }, { k: "ThuTu", t: "Thứ tự", kieu: "so" }, { k: "DangDung", t: "Đang dùng", kieu: "bat" },
           { k: "MacDinh", t: "Mặc định", kieu: "bat" }, { k: "GhiChu", t: "Ghi chú" }]
        : [{ k: "TenGoi", t: "Tên " + String(tenDm).toLowerCase(), bat: 1 }, { k: "MoTa", t: "Mô tả" }, { k: "ThuTu", t: "Thứ tự", kieu: "so" }, { k: "GhiChu", t: "Ghi chú" }];
    var KHOA_TEN = COT[0].k;
    var ds = [], daXoa = false, chon = {}, tim = "";

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function khongDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function ngay(s) { if (!s) return ""; var d = new Date(s); return isNaN(d) ? "" : ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear(); }
    function bao(ok, m) { if (ok) { if (window.showSuccessNotify) showSuccessNotify(m, 2500); } else if (window.showErrorNotify) showErrorNotify(m); else alert(m); }
    function goi(tt, body) {
        return $.ajax({ url: "/" + loai + "/DanhMucDon/" + tt, type: "POST", contentType: "application/json", data: JSON.stringify(body || {}), dataType: "json" })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Có lỗi, thử lại.").promise(); return r.Data; },
                  function () { return $.Deferred().reject("Không kết nối được máy chủ.").promise(); });
    }

    function tai() {
        $("#dmdBang").html('<div class="dmd-rong"><i class="far fa-spinner fa-spin mr-2"></i>Đang tải…</div>');
        goi("ds", { DaXoa: daXoa }).done(function (d) { ds = d || []; chon = {}; ve(); })
            .fail(function (m) { $("#dmdBang").html('<div class="dmd-rong">' + esc(m) + "</div>"); });
    }

    function loc() {
        if (!tim) return ds;
        var q = khongDau(tim);
        return ds.filter(function (x) { return COT.some(function (c) { return khongDau(x[c.k]).indexOf(q) >= 0; }); });
    }

    function oHtml(x, c) {
        var v = x[c.k];
        if (c.kieu === "bat") return v ? '<i class="far fa-check-circle text-success"></i>' : '<span class="text-muted">—</span>';
        return esc(v);
    }

    function ve() {
        var hien = loc(), duocSua = coSua && !daXoa;
        var h = '<table><thead><tr><th class="dmd-chon"><input type="checkbox" id="dmdTatCa" aria-label="Chọn tất cả"></th>';
        COT.forEach(function (c) { h += "<th" + (c.kieu === "so" ? ' class="dmd-so"' : "") + ">" + esc(c.t) + "</th>"; });
        h += '<th class="dmd-so" title="' + DEM.g + '">' + DEM.t + "</th>" + (mqh ? "" : "<th>" + (daXoa ? "Xoá bởi" : "Cập nhật") + "</th>") + "</tr></thead><tbody>";
        hien.forEach(function (x) {
            var id = x.Id || "";
            h += '<tr data-id="' + esc(id) + '"' + (id ? "" : ' class="is-moi"') + '><td class="dmd-chon">' + (id ? '<input type="checkbox" class="dmd-ck"' + (chon[id] ? " checked" : "") + ">" : "") + "</td>";
            COT.forEach(function (c) {
                var sua = duocSua || (!id && coThem);
                h += '<td data-k="' + c.k + '" class="' + (sua ? "dmd-o " : "") + (c.kieu === "so" ? "dmd-so" : "") + '"' + (c.kieu === "bat" ? ' data-bat="1"' : "") + ">" + oHtml(x, c) + "</td>";
            });
            h += '<td class="dmd-so">' + (x.SoNguoi ? '<span class="dmd-chip">' + x.SoNguoi + "</span>" : "") + "</td>";
            if (!mqh) h += '<td class="dmd-phu">' + (id ? esc(daXoa ? (x.NguoiXoa || "") + " · " + ngay(x.NgayXoa) : (x.Sua || "") + " · " + ngay(x.NgaySua)) : "chưa lưu") + "</td>";
            h += "</tr>";
        });
        h += "</tbody></table>";
        if (!hien.length) h += '<div class="dmd-rong">' + (tim ? "Không có mục khớp «" + esc(tim) + "»" : "Không có dữ liệu") + "</div>";
        $("#dmdBang").html(h).toggleClass("co-dl", hien.length > 0);
        $("#dmdDem").text(ds.filter(function (x) { return x.Id; }).length + " mục" + (daXoa ? " đã xoá" : ""));
        nutChon();
    }

    function nutChon() {
        var n = Object.keys(chon).length;
        $("#dmdXoa").prop("disabled", !n).toggleClass("d-none", daXoa).find("span").text(n ? "Xoá (" + n + ")" : "Xoá");
        $("#dmdPhucHoi").prop("disabled", !n).toggleClass("d-none", !daXoa).find("span").text(n ? "Phục hồi (" + n + ")" : "Phục hồi");
        $("#dmdThem").toggleClass("d-none", daXoa);
    }

    function dongDl(id) { return ds.filter(function (x) { return (x.Id || "") === id; })[0]; }

    function luu(x, $tr) {
        if (!String(x[KHOA_TEN] || "").trim()) { if (!x.Id) return; bao(false, "Tên không được để trống."); ve(); return; }
        // đang lưu thì xếp hàng một lần nữa (dòng mới: lần đầu nhận Id rồi các lần sau là sửa — không tạo trùng)
        if (x._dangLuu) { x._cho = 1; return; }
        x._dangLuu = 1; $tr.addClass("is-luu");
        var body = $.extend({}, x, { Id: x.Id || "" }); delete body._dangLuu; delete body._cho;
        if (body.ThuTu === "" || body.ThuTu == null) body.ThuTu = null; else body.ThuTu = parseInt(body.ThuTu, 10) || null;
        goi("luu", body).done(function (d) {
            var moi = !x.Id; x._dangLuu = 0;
            if (moi && d && d.Id) { x.Id = String(d.Id); $tr.attr("data-id", x.Id).removeData("id").removeClass("is-moi"); $tr.find("td.dmd-chon").html('<input type="checkbox" class="dmd-ck">'); $tr.find("td.dmd-phu").text("vừa thêm"); }
            bao(true, moi ? "Đã thêm «" + x[KHOA_TEN] + "»." : "Đã lưu.");
            $tr.removeClass("is-luu");
            if (x._cho) { x._cho = 0; luu(x, $tr); return; }
            if (qt && x.MacDinh) tai();
            else $("#dmdDem").text(ds.filter(function (y) { return y.Id; }).length + " mục");
        }).fail(function (m) { x._dangLuu = 0; x._cho = 0; bao(false, m); tai(); });
    }

    // sửa tại chỗ
    $("#dmdBang").on("click", "td.dmd-o", function () {
        var $td = $(this); if ($td.find("input").length) return;
        var $tr = $td.closest("tr"), id = $tr.data("id") + "", x = dongDl(id === "undefined" ? "" : id); if (!x) return;
        var k = $td.data("k");
        if ($td.data("bat")) { x[k] = !x[k]; $td.html(oHtml(x, { k: k, kieu: "bat" })); if (x.Id) luu(x, $tr); return; }
        var cu = x[k] == null ? "" : x[k];
        var $i = $('<input type="' + ($td.hasClass("dmd-so") ? "number" : "text") + '" maxlength="250">').val(cu);
        $td.empty().append($i); $i.trigger("focus").trigger("select");
        var xong = false;
        function ket(giu) {
            if (xong) return; xong = true;
            var v = String($i.val()).trim();
            if (!giu || v === String(cu)) { $td.html(oHtml(x, { k: k })); if (!x.Id && !String(x[KHOA_TEN] || "").trim() && !giu) { /* dòng mới bỏ trống giữ để nhập tiếp */ } return; }
            x[k] = v; $td.html(oHtml(x, { k: k })); luu(x, $tr);
        }
        $i.on("keydown", function (e) {
            if (e.key === "Enter") { e.preventDefault(); ket(true); var $sau = $td.next("td.dmd-o:not([data-bat])"); if ($sau.length && !x.Id) $sau.trigger("click"); }
            else if (e.key === "Escape") { e.preventDefault(); ket(false); }
            else if (e.key === "Tab") { e.preventDefault(); ket(true); ($td[e.shiftKey ? "prevAll" : "nextAll"]("td.dmd-o:not([data-bat])").first()).trigger("click"); }
        }).on("blur", function () { ket(true); });
    });

    $("#dmdBang").on("change", ".dmd-ck", function () {
        var id = $(this).closest("tr").data("id") + "";
        if (this.checked) chon[id] = 1; else delete chon[id]; nutChon();
    }).on("change", "#dmdTatCa", function () {
        var on = this.checked; chon = {};
        $("#dmdBang .dmd-ck").each(function () { this.checked = on; if (on) chon[$(this).closest("tr").data("id") + ""] = 1; }); nutChon();
    });

    $("#dmdThem").on("click", function () {
        if (ds.some(function (x) { return !x.Id; })) { $("#dmdBang tr.is-moi td.dmd-o").first().trigger("click"); return; }
        var m = { Id: "", SoNguoi: 0 }; if (qt || lda || dvt) m.DangDung = true; ds.unshift(m); tim = ""; $("#dmdTim").val(""); ve();
        $("#dmdBang tr.is-moi td.dmd-o").first().trigger("click");
    });

    function hoi(tieuDe, noiDung, nut) {
        if (window.Swal) return Swal.fire({ title: tieuDe, html: noiDung, icon: "question", showCancelButton: true, confirmButtonText: nut, cancelButtonText: "Huỷ", showCloseButton: true })
            .then(function (r) { return r.isConfirmed; });
        return Promise.resolve(confirm(tieuDe));
    }
    $("#dmdXoa").on("click", function () {
        var ids = Object.keys(chon); if (!ids.length) return;
        hoi("Xoá " + ids.length + " mục?", xoaMem ? "Mục xoá vẫn xem và phục hồi được ở «Đã xoá». Mục đang được dùng sẽ không xoá."
            : "Mối quan hệ xoá hẳn (không phục hồi). Chỉ xoá được mục chưa có quan hệ gia đình nào dùng.", "Xoá").then(function (ok) {
            if (ok) goi("xoa", { Ids: ids }).done(function (d) { bao(true, "Đã xoá " + ((d && d.So) || 0) + " mục."); tai(); }).fail(function (m) { bao(false, m); });
        });
    });
    $("#dmdPhucHoi").on("click", function () {
        var ids = Object.keys(chon); if (!ids.length) return;
        goi("phuchoi", { Ids: ids }).done(function (d) { bao(true, "Đã phục hồi " + ((d && d.So) || 0) + " mục."); tai(); }).fail(function (m) { bao(false, m); });
    });
    $k.on("click", ".dmd-gat button", function () {
        $(this).addClass("is-on").siblings().removeClass("is-on"); daXoa = $(this).data("xoa") == 1; tai();
    });
    var hen; $("#dmdTim").on("input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { tim = v.trim(); ve(); }, 150); });

    if (!xoaMem) $k.find(".dmd-gat").addClass("d-none");
    tai();
})();
