/* =====================================================================================================
   sb-qlcv-tinh-cdt.js (06/12/2026 — GĐ3, kế hoạch DOCUMENTS/KeHoach_NangCap_ERP_06-12.md mục 7): lọc Quản lý công việc
   (tab Công việc / Phân việc — Views/DuAn/QuanLyCongViec/PhanViec.cshtml) theo TỈNH / CHỦ ĐẦU TƯ. Chỉ FE, không SQL / BE mới.
   - Chủ đầu tư: SP lưới + đếm tab ĐÃ có @iChuDauTu (so DA.ChuDauTu không dấu) → bọc wmBaseFilter() (pv-2.js) thêm ChuDauTu
     ⇒ lưới, số trên tab, Gantt, Xuất Excel cùng lọc ở máy chủ.
   - Tỉnh: (06/12/2026) lọc ở MÁY CHỦ — gửi TinhThanhId cùng bộ lọc lưới (wmBaseFilter → lưới, số trên tab, lọc nhanh, tổng nhóm);
     SQL DOCUMENTS/CongViec/qlcv_loc_tinh_06-12.sql (4 SP thêm @iTinhThanhId) + BE GetListQuanLyCongViecRequest/PvDemReq.TinhThanhId.
     Đồng thời vẫn thu hẹp danh sách Chủ đầu tư theo tỉnh. Không có Id tỉnh (nguồn chỉ CĐT) → chỉ thu hẹp CĐT như trước.
   Nguồn danh sách: POST /QuanLyDuAn/DanhSach (dự án + CĐT + tỉnh, quyền Quản lý dự án); không có quyền đó → /QuanLyCongViec/GetListChuDauTu
   (chỉ CĐT, quyền QLCV) và ẩn ô Tỉnh. Lựa chọn giữ trong phiên (sessionStorage) khi chuyển module QLCV.
   ===================================================================================================== */
(function ($, w, d) {
    "use strict";
    var LOC_TINH_MAY_CHU = true;   // 06/12/2026: SQL qlcv_loc_tinh_06-12.sql + BE nhận TinhThanhId
    var KHOA = "sbQlcvTinhCdt";
    var S = w.__sbQlcvTinhCdt = w.__sbQlcvTinhCdt || { tinh: "", tinhId: "", cdt: "", ds: null, nguon: "" };
    try { var nho = JSON.parse(sessionStorage.getItem(KHOA) || "null"); if (nho && !S._daDoc) { S.tinh = nho.tinh || ""; S.tinhId = nho.tinhId || ""; S.cdt = nho.cdt || ""; } } catch (e) { }
    S._daDoc = true;
    function luu() { try { sessionStorage.setItem(KHOA, JSON.stringify({ tinh: S.tinh, tinhId: S.tinhId, cdt: S.cdt })); } catch (e) { } }
    function E(v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bo(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/gi, "d").toLowerCase().trim(); }

    /* ---------- bọc bộ lọc lưới (pv-2.js nạp lại mỗi lần mở module → bọc lại) ---------- */
    function boc() {
        var goc = w.wmBaseFilter;
        if (typeof goc !== "function" || goc.__sbTinhCdt) return;
        var moi = function () {
            var p = goc.apply(this, arguments) || {};
            if (S.cdt) p.ChuDauTu = S.cdt;
            if (LOC_TINH_MAY_CHU && S.tinhId) p.TinhThanhId = S.tinhId;
            return p;
        };
        moi.__sbTinhCdt = true;
        w.wmBaseFilter = moi;
    }

    /* ---------- dữ liệu dự án → tỉnh / CĐT ---------- */
    function napDs() {
        if (S.ds) return $.Deferred().resolve(S.ds).promise();
        return $.ajax({ url: "/QuanLyDuAn/DanhSach", type: "POST", data: { trang: 1, so: 500 }, dataType: "json", global: false })
            .then(function (r) {
                if (!r || !r.IsSuccess || !$.isArray(r.Data)) return $.Deferred().reject().promise();
                S.nguon = "duan";
                return (S.ds = r.Data.map(function (x) { return { cdt: $.trim(x.ChuDauTu || ""), tinh: $.trim(x.TinhThanh || ""), tinhId: x.TinhThanhId || "" }; }));
            })
            .then(null, function () {
                return $.ajax({ url: "/QuanLyCongViec/GetListChuDauTu", type: "POST", data: {}, dataType: "json", global: false }).then(function (r) {
                    var l = (r && (r.Data || r.data)) || [];
                    S.nguon = "cdt";
                    return (S.ds = l.map(function (x) { return { cdt: $.trim(x.Text || x.text || ""), tinh: "", tinhId: "" }; }).filter(function (x) { return x.cdt && x.cdt !== "Chưa xác định"; }));
                }, function () { S.nguon = ""; return (S.ds = []); });
            });
    }
    function duyNhat(l) { var m = {}, kq = []; l.forEach(function (v) { var k = bo(v); if (v && !m[k]) { m[k] = 1; kq.push(v); } }); return kq.sort(function (a, b) { return a.localeCompare(b, "vi"); }); }
    function dsTinh() { return duyNhat(S.ds.map(function (x) { return x.tinh; })); }
    function dsCdt() { return duyNhat(S.ds.filter(function (x) { return !S.tinh || bo(x.tinh) === bo(S.tinh); }).map(function (x) { return x.cdt; })); }
    function idTinh(ten) { var x = S.ds.filter(function (y) { return bo(y.tinh) === bo(ten) && y.tinhId; })[0]; return x ? String(x.tinhId) : ""; }

    /* ---------- giao diện: 1 hàng trong khung «Tìm kiếm và lọc công việc» ---------- */
    function ve() {
        var $body = $("#workFilterPanel .card-body").first();
        if (!$body.length || $("#sbLocTinhCdt").length) return false;
        $body.append(
            "<hr class='mt-0'><div class='row' id='sbLocTinhCdt'>" +
            "<div class='col-sm-6 col-xl-3' data-o='tinh'><div class='form-group'><label for='FilterTinhThanh'><i class='fas fa-map-marked-alt text-primary mr-1' aria-hidden='true'></i>Tỉnh / thành</label><input id='FilterTinhThanh' style='width:100%' /></div></div>" +
            "<div class='col-sm-6 col-xl-3' data-o='cdt'><div class='form-group'><label for='FilterChuDauTu'><i class='fas fa-handshake text-primary mr-1' aria-hidden='true'></i>Chủ đầu tư</label><input id='FilterChuDauTu' style='width:100%' /></div></div>" +
            "<div class='col-xl-6 d-flex align-items-center'><p class='small text-muted mb-3' id='sbLocTinhGhi' role='status'></p></div>" +
            "</div>");
        var dd = function (id, nhan, doi) {
            return $("#" + id).kendoDropDownList({ dataSource: [], optionLabel: nhan, filter: "contains", autoBind: true, valuePrimitive: true, change: doi, noDataTemplate: "Không có dữ liệu" }).data("kendoDropDownList");
        };
        var kTinh = dd("FilterTinhThanh", "-- Tất cả tỉnh / thành --", function () {
            S.tinh = this.value() || ""; S.tinhId = idTinh(S.tinh);
            var l = dsCdt(); kCdt.setDataSource(l);
            if (S.cdt && l.map(bo).indexOf(bo(S.cdt)) < 0) S.cdt = "";
            kCdt.value(S.cdt);
            luu(); ghiChu(); apDung();
        });
        var kCdt = dd("FilterChuDauTu", "-- Tất cả chủ đầu tư --", function () { S.cdt = this.value() || ""; luu(); ghiChu(); apDung(); });
        napDs().always(function () {
            var ds = S.ds || [];
            var tinh = dsTinh();
            $("#sbLocTinhCdt [data-o=tinh]").toggle(tinh.length > 0);
            if (tinh.length && S.tinh && tinh.map(bo).indexOf(bo(S.tinh)) < 0) S.tinh = "";
            // 06/12/2026: tỉnh nhớ từ phiên trước chưa có Id (trước khi lọc tỉnh ở máy chủ) → bổ sung Id rồi lọc lại một lần
            if (S.tinh && !S.tinhId && LOC_TINH_MAY_CHU) { S.tinhId = idTinh(S.tinh); if (S.tinhId) { luu(); setTimeout(apDung, 0); } }
            kTinh.setDataSource(tinh); kTinh.value(S.tinh);
            kCdt.setDataSource(dsCdt()); kCdt.value(S.cdt);
            if (!ds.length) $("#sbLocTinhCdt [data-o=cdt]").find("label").append(" <small class='text-muted'>(chưa đọc được danh sách)</small>");
            ghiChu();
        });
        return true;
    }
    function ghiChu() {
        var t = [];
        if (S.cdt) t.push("Đang lọc chủ đầu tư «" + S.cdt + "».");
        if (S.tinh && LOC_TINH_MAY_CHU && S.tinhId) t.push("Đang lọc tỉnh / thành «" + S.tinh + "».");
        else if (S.tinh) t.push("Tỉnh chỉ thu hẹp danh sách chủ đầu tư — chọn chủ đầu tư để lọc công việc (lọc thẳng theo tỉnh chờ cập nhật máy chủ).");
        $("#sbLocTinhGhi").text(t.join(" "));
        // nút bộ lọc: đánh dấu đang lọc
        $("[data-target='#workFilterPanel'], [href='#workFilterPanel']").toggleClass("sb-co-loc-tinhcdt", !!(S.cdt || (LOC_TINH_MAY_CHU && S.tinhId)));
    }
    function apDung() {
        boc();
        if (typeof w.invalidateWorkStatisticCache === "function") w.invalidateWorkStatisticCache();
        if (typeof w.onSimpleFilterChange === "function") w.onSimpleFilterChange();
        else if (typeof w.reloadGridNow === "function") w.reloadGridNow();
    }

    function batDau() {
        boc();
        ve();
        if (S.cdt || (LOC_TINH_MAY_CHU && S.tinhId)) setTimeout(apDung, 50);   // lựa chọn đã nhớ: lưới đã tải lần đầu trước khi tệp này chạy → tải lại một lần
    }
    boc();
    $(function () { batDau(); setTimeout(boc, 0); });
    w.SBQlcvTinhCdt = { trangThai: function () { return { tinh: S.tinh, tinhId: S.tinhId, cdt: S.cdt, nguon: S.nguon, locTinhMayChu: LOC_TINH_MAY_CHU }; }, boc: boc };
})(jQuery, window, document);
