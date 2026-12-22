/* 12/12/2026 — PHÂN CẤP CHI PHÍ THEO DỰ ÁN (BE/Helper/ChiPhiPhanCap.cs, DOCUMENTS/TaiChinh/DeXuat_PhanCap_ChiPhiDuAn_12-12.md)
   Dùng ở Kế hoạch chi phí · Ghi nhận chi phí thực tế · Chi phí dự án. Trang đặt window.SB_CP_PC = {MoiDuAn, DuAn:[{DuAnId, Muc}]}
   (BaseController.PhanCapChiPhiJson). Có «Chi phí dự án · Xem mọi dự án» (MoiDuAn) → theo quyền màn như cũ; không có → thao tác vẫn
   theo quyền màn admin cấp nhưng chỉ trên dự án mình chủ trì / quản lý chấm công. Chỉ ẩn / hiện nút — BE vẫn kiểm thật. */
(function (w) {
    "use strict";
    function pc() { return w.SB_CP_PC || { MoiDuAn: true }; }
    function muc(da) {
        da = String(da || "").toUpperCase(); var m = 0;
        (pc().DuAn || []).forEach(function (y) { if (String(y.DuAnId).toUpperCase() === da) m = Math.max(m, +y.Muc || 0); });
        return m;
    }
    /* NGUYÊN TẮC 12/12: mọi quyền do admin phân công — thao tác = quyền màn (vt); chỉ thu hẹp PHẠM VI dự án.
       da: DuAnId, "*" = bất kỳ dự án nào của mình */
    function co(k, vt, da) {
        var p = pc(); if (!vt) return false; if (p.MoiDuAn) return true;
        if (da === "*") return (p.DuAn || []).length > 0;
        return muc(da) >= 1;
    }
    w.SBCpPhanCap = { co: co, muc: muc, moi: function () { return !!pc().MoiDuAn; } };
})(window);
