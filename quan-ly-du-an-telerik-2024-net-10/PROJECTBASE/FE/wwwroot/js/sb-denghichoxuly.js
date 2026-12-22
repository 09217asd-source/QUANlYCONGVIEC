/* 04/12/2026 — Tab con Tạm ứng & thanh toán · Nghỉ phép & WFH của tab «Việc hôm nay» (lưới phục hồi từ XuLyCongViec/Index-bk.cshtml; partial _DeNghiChoXuLy.cshtml) */
var vhnTongTU = 0, vhnTongTTTU = 0, vhnTongDNTT = 0;
function vhnGridTamUng_RequestEnd(e) { vhnTongTU = (e.response || {}).TongTienTamUng || 0; }
function vhnGridTamUng_DataBound() { $("#vhnGridTamUng_TongTienTamUng").text("Tổng tiền tạm ứng: " + kendo.toString(vhnTongTU, "n0") + " đ"); }
function vhnGridTTTamUng_RequestEnd(e) { vhnTongTTTU = (e.response || {}).TongTienThanhToan || 0; }
function vhnGridTTTamUng_DataBound() { $("#vhnGridTTTamUng_TongTienThanhToan").text("Tổng tiền thanh toán: " + kendo.toString(vhnTongTTTU, "n0") + " đ"); }
function vhnGridDNTT_RequestEnd(e) { vhnTongDNTT = (e.response || {}).TongTienThanhToan || 0; }
function vhnGridDNTT_DataBound() { $("#vhnGridDNTT_TongTienThanhToan").text("Tổng tiền thanh toán: " + kendo.toString(vhnTongDNTT, "n0") + " đ"); }
function vhnGridNghiPhepFilter() { return { XuLyCongViec: true }; }
function vhnGridWFHFilter() { return { XuLyCongViec: true }; }
var vhnLuoiCuaTab = { "#vhn-tamung": "#vhnGridTamUng", "#vhn-thanhtoantamung": "#vhnGridTTTamUng", "#vhn-denghithanhtoantamung": "#vhnGridDNTT", "#vhn-nghiphep": "#vhnGridNghiPhep", "#vhn-wfh": "#vhnGridWFH" };
// Bấm tab: lưới chưa đọc thì đọc (lưới tab ẩn để AutoBind(false) cho mở khối nhanh)
function vhnMoLuoi(btn) {
    var g = $(vhnLuoiCuaTab[btn.getAttribute("data-target")]).data("kendoGrid"); if (!g) return;
    if (!g.dataSource.data().length && !g._vhnDaDoc) { g._vhnDaDoc = true; g.dataSource.read(); }
    setTimeout(function () { g.resize(); }, 200);
}
// Mở mục: đọc mọi lưới của mục cùng lúc → hiện số trên từng tab, tự chuyển sang tab đầu tiên đang có việc
function vhnDemDeNghi(pane) {
    var cho = $(pane).find(".nav-tabs [data-target]").map(function () {
        var btn = this, g = $(vhnLuoiCuaTab[btn.getAttribute("data-target")]).data("kendoGrid"); if (!g) return null;
        g._vhnDaDoc = true;
        return $.when(g.dataSource.read()).then(function () { var n = g.dataSource.total() || 0; $(btn).find(".vhn-dem").remove(); $(btn).append(" <span class='vhn-dem" + (n ? " co" : "") + "'>" + n + "</span>"); return { btn: btn, n: n }; });
    }).get();
    $.when.apply($, cho).done(function () {
        var kq = [].slice.call(arguments), dang = kq.filter(function (x) { return x && $(x.btn).hasClass("active"); })[0];
        if (dang && !dang.n) { var co = kq.filter(function (x) { return x && x.n; })[0]; if (co) $(co.btn).trigger("click"); }
    });
}
function vhnDocLai(sel) { var g = $(sel).data("kendoGrid"); if (g) g.dataSource.page(1); }
function vhnMo(url, size, sel) {
    showModal(url, size);
    var w = $("#popupWindowModal").data("kendoWindow"); if (w && sel) w.one("deactivate", function () { vhnDocLai(sel); });
}
var vhnLuoiCuaCtl = { QuanLyTamUng: "#vhnGridTamUng", QuanLyThanhToanTamUng: "#vhnGridTTTamUng", QuanLyDeNghiThanhToan: "#vhnGridDNTT" };
function vhnXemTU(controller, id) { vhnMo("/" + controller + "/ShowViewPopup?id=" + id + "&ManHinh=XuLyCongViec", "lg", vhnLuoiCuaCtl[controller]); }
function vhnSuaTU(controller, id) {
    var mo = function () { vhnMo("/" + controller + "/ShowUpdatePopup?id=" + id + "&ManHinh=XuLyCongViec", "lg", vhnLuoiCuaCtl[controller]); };
    // 13/12/2026 TU-C: tạm ứng / thanh toán tạm ứng có quyền màn → mở trang Lập (quay về đây), không thì popup như cũ
    if (window.sbMoPhieuTU && (controller === "QuanLyTamUng" || controller === "QuanLyThanhToanTamUng")) sbMoPhieuTU(controller, id, null, mo); else mo();
}
function vhnXoaTU(controller, id) {
    var xoa = function () {
        showLoading(true);
        $.ajax({ url: "/" + controller + "/Delete", type: "POST", dataType: "json", data: { listSelectedId: [id] } })
            .done(function (data) { if (data.IsSuccess) { showSuccessNotify(deleteSuccess); vhnDocLai(vhnLuoiCuaCtl[controller]); } else showErrorNotify(data.Message); })
            .fail(function () { showErrorNotify(errorMessage); })
            .always(function () { showLoading(false); });
    };
    return xoFunc.confirmDialogYesNo(deleteContent, titleConfirm, xoa);
}
$(function () {
    // Bấm dòng như bản bk: tạm ứng / thanh toán → sửa; nghỉ phép / WFH → xem (gắn một lần dù partial nạp 2 phần)
    $(document).off("click.vhndn").on("click.vhndn", ".vhn-dn tbody tr", function (e) {
        if ($(e.target).closest("input[type=checkbox], .btn").length) return;
        var $g = $(this).closest("[data-role=grid]"), g = $g.data("kendoGrid"); if (!g) return;
        var v = g.dataItem(this); if (!v) return;
        var id = $g.attr("id");
        if (id === "vhnGridTamUng") vhnSuaTU("QuanLyTamUng", v.Id);
        else if (id === "vhnGridTTTamUng") vhnSuaTU("QuanLyThanhToanTamUng", v.Id);
        else if (id === "vhnGridDNTT") vhnSuaTU("QuanLyDeNghiThanhToan", v.Id);
        else if (id === "vhnGridNghiPhep") vhnMo("/nghiphep/ShowViewPopup?id=" + v.Id + "&ManHinh=XuLyCongViec", "full", "#vhnGridNghiPhep");
        else if (id === "vhnGridWFH") vhnMo("/lamviectainha/ShowViewPopup?id=" + v.Id + "&ManHinh=XuLyCongViec", "full", "#vhnGridWFH");
    });
});
/* 05/12/2026: popup Xem nghỉ phép / làm việc tại nhà mở từ tab này (ManHinh=XuLyCongViec) có nút Duyệt / Không duyệt gọi
   duyetThongTinNghiPhepNew / duyetThongTinLamViecTaiNhaNew — trước chỉ có ở Index-bk → trang chủ bấm Duyệt bị lỗi. Bổ sung đúng như bản bk
   (trạng thái 2 = Đã duyệt, 3 = Không duyệt — MODELS.COMMON.TrangThaiDuyetNghiPhep / TrangThaiDuyetLamViecTaiNha). */
function vhnDuyetDon(ctl, luoi, id, tt) {
    var lam = function () {
        showLoading(true);
        $.ajax({ url: "/" + ctl + "/UpdateTrangThaiDuyetForList", type: "POST", dataType: "json", data: { Ids: [id], TrangThaiDuyetId: tt } })
            .done(function (data) {
                if (data.IsSuccess) { showSuccessNotify("Xét duyệt thành công"); vhnDocLai(luoi); if (typeof closePopUp === "function") closePopUp(); else if (typeof hideModal === "function") hideModal(); }
                else showErrorNotify(data.Message);
            })
            .fail(function () { showErrorNotify(errorMessage); })
            .always(function () { showLoading(false); });
    };
    return xoFunc.confirmDialogYesNo(tt == 2 ? "Duyệt thông tin đã chọn" : "Không duyệt thông tin đã chọn?", titleConfirm, lam);
}
if (typeof window.duyetThongTinNghiPhepNew !== "function") window.duyetThongTinNghiPhepNew = function (id, tt) { return vhnDuyetDon("NghiPhep", "#vhnGridNghiPhep", id, tt); };
if (typeof window.duyetThongTinLamViecTaiNhaNew !== "function") window.duyetThongTinLamViecTaiNhaNew = function (id, tt) { return vhnDuyetDon("lamviectainha", "#vhnGridWFH", id, tt); };
