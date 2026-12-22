/* sb-lichchi.js — 06/12/2026, Google Sheet vận hành «HS thu chi tiền»: dải «Lịch chi tiền trong tháng» trên màn Quản lý chi.
   Đọc cấu hình chung TC_VANHANH qua /QuanLyThu/TheoDoiThuApi/cauhinh (quyền Quản lý thu); không có quyền / lỗi → im lặng, không hiện.
   Gắn: <div data-sb-lichchi></div> ở đầu trang. Sửa lịch: Quản lý thu › Theo dõi thu & hồ sơ lưu › «Lịch chi & địa chỉ». */
(function ($) {
    if (!$) return;
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    $(function () {
        var $o = $("[data-sb-lichchi]").first(); if (!$o.length) return;
        fetch("/QuanLyThu/TheoDoiThuApi/cauhinh", { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json; charset=utf-8", "X-Requested-With": "XMLHttpRequest" }, body: "{}" })
            .then(function (r) { return r.ok ? r.json() : null; })
            .then(function (j) {
                if (!j || j.IsSuccess === false || !j.Data) return;
                var k = j.Data, c = k.CauHinh || {}, ngay = k.NgayTrongThang;
                var ds = (c.LichChi || []).map(function (x) {
                    var on = ngay >= x.Tu && ngay <= x.Den;
                    return '<span style="display:inline-block;margin-right:14px;' + (on ? 'font-weight:700;color:var(--primary-color,#3166B3)' : '') + '">' + x.Tu + "–" + x.Den + ": " + esc(x.NoiDung) + "</span>";
                }).join("");
                if (!ds) return;
                $o.html('<div style="display:flex;gap:10px;align-items:flex-start;background:var(--primary-color-soft,#eef3fb);border-radius:var(--sb-bo-khung,10px);padding:8px 14px;margin-bottom:8px;font-size:.88rem">' +
                    '<i class="fas fa-calendar-check" style="color:var(--primary-color,#3166B3);margin-top:3px"></i><div><b style="color:var(--primary-color,#3166B3)">Lịch chi tiền — hôm nay ngày ' + ngay + ": " + esc(k.HomNay || "không có khung chi") + "</b><br>" + ds +
                    (c.ChiNgay ? "<span>Chi ngay: " + esc(c.ChiNgay) + "</span>" : "") + "</div></div>");
            }).catch(function () { });
    });
})(window.jQuery);
