/* sb-nhacngay.js (03/12/2026) — mỗi ngày 1 lần khi mở hệ thống: kiểm ngày làm việc trước thiếu công việc / chấm công
   (sp_NHAC_NgayTruoc tự tạo lời nhắc NHACNGAY nếu thiếu, trừ tài khoản cấu hình không nhắc) → khung Nhắc việc đọc lại và hiện chung với nhắc tồn đọng. */
(function () {
    if (window.__sbNhacNgay || window.self !== window.top || /^\/Account\//i.test(location.pathname)) return; window.__sbNhacNgay = true;
    var hn = new Date(), k = "sbNhacNgay_" + ((function () { try { return localStorage.getItem("sbNguoiDungCuoi") || ""; } catch (e) { return ""; } })()), d = hn.getFullYear() + "-" + (hn.getMonth() + 1) + "-" + hn.getDate();
    try { if (localStorage.getItem(k) === d) return; } catch (e) { }
    function chay() {
        fetch("/ThongTinNhanSu/TcApi/nhac-ngay", { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: "{}" })
            .then(function (r) { return r.json(); }).then(function (r) {
                if (!r || !r.IsSuccess) return; try { localStorage.setItem(k, d); } catch (e) { }
                if (r.Data && r.Data.DaNhac && window.jQuery) jQuery(document).trigger("sb:nhacden");
            }).catch(function () { });
    }
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", function () { setTimeout(chay, 2000); }); else setTimeout(chay, 2000);
})();
