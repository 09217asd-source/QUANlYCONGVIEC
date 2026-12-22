/* sb-hddt-rasoat.js (05/12/2026) — Bàn làm việc hóa đơn hàng loạt: rà soát cảnh báo (thiếu/lệch/chưa ghi sổ)
   + xuất Excel. FE-only: đọc lại HdList (RA+VAO) theo kỳ đang chọn, tính cảnh báo phía client, bấm dòng → mở HĐ sửa
   (window.HddtOpenModal). Xuất Excel dùng SBKT.xuatExcel sẵn có. KHÔNG đổi lưới/lưu/ghi sổ sẵn có. */
(function (w, d) {
    "use strict";
    if (w.HddtRaSoat) return;
    var $ = w.jQuery, loc = "tatca";

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); }
    function so(n) { return (Math.round(+n || 0)).toLocaleString("vi-VN"); }
    function dsMang(res) {
        if (Array.isArray(res)) return res;
        if (res && Array.isArray(res.Data)) return res.Data;
        if (res && res.Data && Array.isArray(res.Data.Data)) return res.Data.Data;
        if (res && typeof res.Data === "string") { try { var p = JSON.parse(res.Data); return Array.isArray(p) ? p : (p.Data || []); } catch (e) { } }
        return [];
    }
    function canhBao(r) {
        var cb = [], kct = !!r.KhongChiuThue, truoc = +r.TienTruocThue || 0, ts = +r.ThueSuat || 0, thue = +r.TienThue || 0, tong = +r.TongThanhToan || 0;
        if (!r.SoHoaDon) cb.push("Thiếu số HĐ");
        if (!r.DoiTac) cb.push("Thiếu đối tác");
        if (!r.MST) cb.push("Thiếu MST");
        if (kct) { if (thue > 0 || ts > 0) cb.push("KCT nhưng có thuế"); }
        else { var ky = Math.round(truoc * ts / 100); if (Math.abs(thue - ky) > 1) cb.push("Tiền thuế lệch (đúng " + so(ky) + ")"); }
        if (Math.abs(tong - (truoc + thue)) > 1) cb.push("Tổng lệch");
        if (!r.ButToanId && r.TrangThai && !/nh[áa]p|h[ủu]y/i.test(r.TrangThai)) cb.push("Chưa ghi sổ");
        return cb;
    }

    function khung() {
        if (d.getElementById("hdRsModal")) return;
        var html =
            '<div class="modal fade" id="hdRsModal" tabindex="-1" role="dialog" aria-hidden="true"><div class="modal-dialog modal-xl modal-dialog-centered modal-dialog-scrollable" role="document"><div class="modal-content">' +
            '<div class="modal-header"><h5 class="modal-title"><i class="fas fa-list-check mr-2"></i>Rà soát hóa đơn hàng loạt</h5><button type="button" class="close" data-dismiss="modal" aria-label="Đóng"><span>&times;</span></button></div>' +
            '<div class="modal-body">' +
            '<div class="row" id="hdRsKpi" style="margin-bottom:12px"></div>' +
            '<div class="d-flex flex-wrap align-items-center" style="gap:8px;margin-bottom:10px">' +
            '<div class="btn-group btn-group-sm" role="group" id="hdRsLoc">' +
            '<button type="button" class="btn btn-outline-secondary active" data-loc="tatca">Tất cả</button>' +
            '<button type="button" class="btn btn-outline-danger" data-loc="canhbao">Có cảnh báo</button>' +
            '<button type="button" class="btn btn-outline-warning" data-loc="chuaghiso">Chưa ghi sổ</button></div>' +
            '<input id="hdRsTim" class="form-control form-control-sm sb-o-tim" style="max-width:240px" placeholder="Tìm số HĐ / đối tác..." />' +
            '<button type="button" class="btn btn-sm btn-primary ml-auto" id="hdRsGhiSo" disabled><i class="fas fa-book mr-1"></i>Ghi sổ đã chọn (<span id="hdRsSoChon">0</span>)</button>' +
            '<button type="button" class="btn btn-sm btn-outline-success" id="hdRsXuat"><i class="fas fa-file-excel mr-1"></i>Xuất Excel</button></div>' +
            '<div class="table-responsive"><table class="table table-hover table-sm" style="margin-bottom:0"><thead><tr>' +
            '<th class="text-center" style="width:34px"><input type="checkbox" id="hdRsAll" title="Chọn tất cả HĐ có thể ghi sổ" /></th>' +
            '<th>Số HĐ</th><th>Ngày</th><th>Đối tác</th><th class="text-center">Loại</th><th class="text-right">Trước thuế</th><th class="text-center">TS</th><th class="text-right">Thuế</th><th class="text-right">Tổng</th><th>Trạng thái</th><th>Cảnh báo</th>' +
            '</tr></thead><tbody id="hdRsBody"></tbody></table></div></div>' +
            '<div class="modal-footer"><span id="hdRsGi" class="text-muted mr-auto small"></span><button type="button" class="btn btn-secondary" data-dismiss="modal">Đóng</button></div>' +
            '</div></div></div>';
        $("body").append(html);
        $("#hdRsLoc").on("click", "button", function () { $("#hdRsLoc button").removeClass("active"); $(this).addClass("active"); loc = $(this).data("loc"); ve(); });
        $("#hdRsTim").on("input", ve);
        $("#hdRsXuat").on("click", xuat);
        $("#hdRsBody").on("click", ".hdrs-sua", function (e) { if ($(e.target).closest(".hdrs-ckwrap").length) return; var i = +$(this).data("i"); var r = DATA[i]; if (r && w.HddtOpenModal) { $("#hdRsModal").modal("hide"); w.HddtOpenModal(r.Loai || (r.Loai === "VAO" ? "VAO" : "RA"), r); } });
        $("#hdRsBody").on("change", ".hdrs-ck", demChon);
        $("#hdRsAll").on("change", function () { var c = this.checked; $("#hdRsBody .hdrs-ck:not(:disabled)").prop("checked", c); demChon(); });
        $("#hdRsGhiSo").on("click", ghiSoChon);
    }
    function demChon() { var n = $("#hdRsBody .hdrs-ck:checked").length; $("#hdRsSoChon").text(n); $("#hdRsGhiSo").prop("disabled", n === 0); }
    function idChon() { return $("#hdRsBody .hdrs-ck:checked").map(function () { return $(this).data("id"); }).get(); }
    // có thể ghi sổ = chưa có bút toán, trạng thái khác Nháp/Hủy, tổng > 0 (khớp điều kiện BE)
    function coThe(r) { return !r.ButToanId && (+r.TongThanhToan > 0) && r.TrangThai && !/nh[áa]p|h[ủu]y/i.test(r.TrangThai); }

    function ghiSoChon() {
        var ids = idChon(); if (!ids.length) return;
        if (!confirm("Ghi sổ kế toán " + ids.length + " hóa đơn đã chọn?\n(Sinh bút toán Nợ/Có theo nhóm doanh thu; HĐ đã ghi sổ sẽ bỏ qua.)")) return;
        $("#hdRsGhiSo").prop("disabled", true).html('<i class="fas fa-spinner fa-spin mr-1"></i>Đang ghi sổ...');
        $.post("/HoaDonDienTu/HdGhiSo", { tuNgay: $("#hdTu").val() || "", denNgay: $("#hdDen").val() || "", cheDo: "TT200", ids: ids.join(",") })
            .done(function (res) {
                if (res && res.IsSuccess) { if (w.toastr) toastr.success("Đã ghi sổ " + ids.length + " hóa đơn."); mo(); if (w.reloadAll) try { w.reloadAll(); } catch (e) { } }
                else { if (w.toastr) toastr.error((res && res.Message) || "Ghi sổ thất bại."); else alert((res && res.Message) || "Ghi sổ thất bại."); }
            })
            .fail(function () { if (w.toastr) toastr.error("Lỗi kết nối khi ghi sổ."); })
            .always(function () { $("#hdRsGhiSo").html('<i class="fas fa-book mr-1"></i>Ghi sổ đã chọn (<span id="hdRsSoChon">0</span>)'); demChon(); });
    }

    var DATA = [];
    function locDS(rows) {
        var q = ($("#hdRsTim").val() || "").toLowerCase();
        return rows.filter(function (r) {
            if (loc === "canhbao" && !r._cb.length) return false;
            if (loc === "chuaghiso" && r._cb.indexOf("Chưa ghi sổ") < 0) return false;
            if (q && !sbCo((String(r.SoHoaDon || "") + " " + String(r.DoiTac || "")), q)) return false;
            return true;
        });
    }
    function ve() {
        var rows = locDS(DATA);
        $("#hdRsBody").html(rows.length ? rows.map(function (r) {
            var i = r._i, cb = r._cb;
            var badge = cb.length ? cb.map(function (c) { return '<span class="badge badge-' + (/lệch|KCT/.test(c) ? "danger" : "warning") + ' mr-1">' + esc(c) + "</span>"; }).join("") : '<span class="badge badge-success">OK</span>';
            return '<tr class="hdrs-sua" data-i="' + i + '" style="cursor:pointer" title="Bấm để mở sửa">' +
                "<td class='text-center hdrs-ckwrap'>" + (coThe(r) ? "<input type='checkbox' class='hdrs-ck' data-id='" + esc(r.Id) + "' />" : "<span class='text-muted' title='Không ghi sổ được (Nháp/Hủy hoặc đã ghi sổ)'>—</span>") + "</td>" +
                "<td>" + esc(r.SoHoaDon) + "</td><td>" + esc(r.NgayLap) + "</td><td class='text-truncate' style='max-width:180px'>" + esc(r.DoiTac) + "</td>" +
                "<td class='text-center'>" + (r.Loai === "VAO" ? "Vào" : "Ra") + "</td>" +
                "<td class='text-right'>" + so(r.TienTruocThue) + "</td><td class='text-center'>" + (r.KhongChiuThue ? "KCT" : (r.ThueSuat || 0) + "%") + "</td>" +
                "<td class='text-right'>" + so(r.TienThue) + "</td><td class='text-right font-weight-bold'>" + so(r.TongThanhToan) + "</td>" +
                "<td>" + esc(r.TrangThai) + (r.ButToanId ? ' <i class="fas fa-book text-success" title="Đã ghi sổ"></i>' : "") + "</td><td>" + badge + "</td></tr>";
        }).join("") : '<tr><td colspan="11" class="text-center text-muted py-3">Không có hóa đơn khớp.</td></tr>');
        $("#hdRsAll").prop("checked", false); demChon();
        $("#hdRsGi").text("Hiển thị " + rows.length + " / " + DATA.length + " hóa đơn");
    }

    function kpi() {
        var cb = DATA.filter(function (r) { return r._cb.length; }).length;
        var cgs = DATA.filter(function (r) { return r._cb.indexOf("Chưa ghi sổ") >= 0; }).length;
        var thue = DATA.reduce(function (s, r) { return s + (+r.TienThue || 0); }, 0);
        function o(mau, nhan, gt) { return '<div class="col-6 col-md-3 mb-2"><div class="card" data-panel><div class="card-body py-2"><div class="text-muted small">' + nhan + '</div><div class="h4 font-weight-bold mb-0 text-' + mau + '">' + gt + "</div></div></div></div>"; }
        $("#hdRsKpi").html(o("primary", "Tổng hóa đơn", so(DATA.length)) + o("danger", "Có cảnh báo", so(cb)) + o("warning", "Chưa ghi sổ", so(cgs)) + o("info", "Tổng tiền thuế", so(thue)));
    }

    function xuat() {
        if (!w.SBKT || !SBKT.xuatExcel) { if (w.toastr) toastr.warning("Chưa sẵn công cụ xuất Excel."); return; }
        var rows = locDS(DATA);
        var cot = ["Số HĐ", "Ký hiệu", "Ngày", "Loại", "Đối tác", "MST", "Dự án", "Trước thuế", "Thuế suất", "Tiền thuế", "Tổng", "Trạng thái", "Đã ghi sổ", "Cảnh báo"];
        var dong = rows.map(function (r) {
            return [r.SoHoaDon || "", r.KyHieu || "", r.NgayLap || "", r.Loai === "VAO" ? "Vào" : "Ra", r.DoiTac || "", r.MST || "", r.TenDuAn || "",
            +r.TienTruocThue || 0, r.KhongChiuThue ? "KCT" : (r.ThueSuat || 0) + "%", +r.TienThue || 0, +r.TongThanhToan || 0, r.TrangThai || "", r.ButToanId ? "x" : "", r._cb.join("; ")];
        });
        SBKT.xuatExcel("HoaDon_RaSoat_" + ($("#hdTu").val() || "") + "_" + ($("#hdDen").val() || ""), cot, dong);
    }

    function mo() {
        khung();
        var tu = $("#hdTu").val() || "", den = $("#hdDen").val() || "";
        $("#hdRsBody").html('<tr><td colspan="10" class="text-center text-muted py-4"><i class="fas fa-spinner fa-spin mr-1"></i>Đang tải hóa đơn...</td></tr>');
        $("#hdRsModal").modal("show");
        var g = function (loai) { return $.get("/HoaDonDienTu/HdList", { loai: loai, tuNgay: tu, denNgay: den }).then(dsMang, function () { return []; }); };
        $.when(g("RA"), g("VAO")).done(function (ra, vao) {
            DATA = [].concat(ra || []).map(function (x) { x.Loai = "RA"; return x; }).concat((vao || []).map(function (x) { x.Loai = "VAO"; return x; }));
            DATA.forEach(function (r, i) { r._i = i; r._cb = canhBao(r); });
            kpi(); ve();
        });
    }

    $(d).on("click", "#hdRaSoat", mo);
    w.HddtRaSoat = { mo: mo };
})(window, document);
