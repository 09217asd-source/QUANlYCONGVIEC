/* sb-bm12.js (04/12/2026) — SỔ SHSL (số hoá – chỉnh lý; tên cũ BM12): quản lý nhân sự thời vụ dự án SỐ HOÁ – CHỈNH LÝ (thay file «BM12 HNV T.. SoHoa DU-SH_<dự án>_T...xlsm»).
   POPUP toàn màn hình mở từ các chức năng sẵn có (không thêm màn hình / controller): window.SBBm12.mo({ duAnId, thang }).
   - Đủ 16 sheet như file, cùng tên / thứ tự / cột; công thức tính bằng chính công thức của file (sb-bm12-ct.js) + sheet «Tong hop» (tổng hợp số liệu, đối chiếu).
   - Sửa ô nhập ngay trên sheet (ô nền nhập), lưu từng lần có lịch sử; ô đã sửa đánh dấu, chuột phải: lịch sử ô / về trước lần này / trả về gốc; sheet «Log» = nhật ký.
   - Kế thừa: nhân sự (Nhân sự dự án + Nhân lực dự án), định mức (Danh mục công việc), chấm công lao động → Nhap NS; đối chiếu chi trả thời vụ.
   - Nhập file BM12 cũ (.xlsm/.xlsx) và Export .xlsx đúng mẫu BM12 (cùng sheet, cột, định dạng, công thức; giá trị đã tính sẵn).
   - Sổ đã chốt (đã chi) khoá sửa. Quyền: dùng chung «Chấm công lao động». Màu theo theme-*, icon không nền. */
(function () {
    "use strict";
    if (window.SBBm12) return;
    var MAU_URL = "/files/mau/bm12/bm12-mau.json?v=0712hd2",   /* 07/12: tiêu đề chung chấm công – sản lượng */ XLSX_URL = "/files/mau/bm12/BMChiTiet_mau.xlsx" /* 12/12: chủ dự án «BM12_mau đặt thành BMChiTiet_…» */, API = "/ChamCongNhanVien/Bm12Api/";
    var CT = null, MAU = null, st = null;   // st: trạng thái sổ đang mở
    var TONG_HOP = "Tong hop";

    function api(lenh, d) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); if (r.Quyen) st && (st.quyen = r.Quyen); return r.Data; },
                  function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết hạn — đăng nhập lại rồi thử lại." : ((x && x.responseJSON && x.responseJSON.Message) || (x && x.statusText) || "Không kết nối được máy chủ.")); });
    }
    function napScript(src) { return new Promise(function (ok, ko) { var s = document.createElement("script"); s.src = src; s.onload = ok; s.onerror = function () { ko("Không nạp được " + src); }; document.head.appendChild(s); }); }
    function chuanBi() {
        var p = [];
        if (!window.SBBm12CT) p.push(napScript("/js/sb-bm12-ct.js?v=0712ng2"));
        if (!MAU) p.push(fetch(MAU_URL + "?v=0412d").then(function (r) { if (!r.ok) throw "Không nạp được mẫu BMChiTiet."; return r.json(); }).then(function (j) { MAU = j; }));
        return Promise.all(p).then(function () { CT = window.SBBm12CT; });
    }
    var _zip3 = null;
    function jszip3() {   // JSZip 3 (đọc/ghi bất đồng bộ) — không đè JSZip 2 của Kendo
        if (_zip3) return Promise.resolve(_zip3);
        return fetch("/theme/plugins/jszip/jszip.min.js").then(function (r) { return r.text(); }).then(function (src) {
            var m = { exports: {} }; (new Function("module", "exports", "define", "window", src))(m, m.exports, undefined, {}); _zip3 = m.exports; return _zip3;
        });
    }
    function esc(s) { return String(s === null || s === undefined ? "" : s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); }
    // 07/12: bớt cảnh báo — thông báo thành công hiện gọn một dòng trên thanh công thức (thay thông báo cũ, tự tắt), bỏ «Đã lưu 0 ô»; chỉ lỗi mới bật hộp nổi (một hộp)
    var tbHen = 0;
    function thongBao(m, loi) {
        m = String(m && m.message || m || ""); if (!loi && /^Đã lưu 0 ô/.test(m)) return;
        var ct = !loi && st && st.el && st.el.querySelector(".b12-ct");
        if (ct) {
            var x = ct.querySelector(".b12-tb"); if (!x) { x = document.createElement("span"); x.className = "b12-tb"; ct.insertBefore(x, ct.querySelector(".tt")); }
            x.innerHTML = "<i class='fa fa-check'></i> " + esc(m); x.title = m; clearTimeout(tbHen); tbHen = setTimeout(function () { x.remove(); }, 6000); return;
        }
        if (window.toastr) { toastr.clear(); toastr[loi ? "error" : "success"](m); } else if (window.kendo && window.notification) notification.show(m, loi ? "error" : "success"); else alert(m);
    }
    function so2(n, d) { return (+n).toLocaleString("vi-VN", { maximumFractionDigits: d === undefined ? 2 : d, minimumFractionDigits: 0 }); }

    /* ---------- CSS ---------- */
    function css() {
        if (document.getElementById("sbBm12Css")) return;
        var s = document.createElement("style"); s.id = "sbBm12Css";
        s.textContent =
            ".b12{position:fixed;inset:0;z-index:1050;background:var(--color-white,#fff);display:flex;flex-direction:column;font-size:13px;color:var(--text-color,#4c5768)}" +
            ".b12-dau{display:flex;align-items:center;gap:8px;padding:8px 13px 8px 13px;border-bottom:1px solid var(--border-color,#e2e7ee);flex-wrap:nowrap;overflow-x:auto;scrollbar-width:thin}.b12-dau>*{flex:0 0 auto}.b12-dau .b12-da{flex:0 1 380px;min-width:180px}" +
            "@media (max-width:1280px){.b12-dau h3 .b12-phu{display:none}}" +   /* 07/12: chỉ ẩn dòng phụ — giữ tên «Chấm công dự án» + nhãn nút chính trên máy tính */
            ".b12-dau h3{margin:0 6px 0 0;font-size:15px;font-weight:600;color:var(--text-title-color,#35445c);white-space:nowrap}" +
            ".b12-dau select,.b12-dau input{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;font:inherit;background:var(--color-white,#fff);color:inherit;max-width:420px}" +
            ".b12-nut{height:41px;min-width:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);padding:0 12px;cursor:pointer;display:inline-flex;align-items:center;gap:6px;white-space:nowrap;font:inherit}" +
            ".b12-nut:hover{background:var(--bg-color,#f3f6fa)}.b12-nut[disabled]{opacity:.45;cursor:default}.b12-nut.chinh{background:var(--primary-color,#3166b3);color:#fff;border-color:var(--primary-color,#3166b3)}" +
            ".b12-dong{margin-left:auto;width:41px;justify-content:center;color:var(--font-color,#6b7686)}" +
            /* 07/12/2026: thanh nút cuộn ngang khi hẹp → nút ✕ DÍNH góc phải (không trôi khỏi màn theo thanh cuộn) */
            ".b12-dau>.b12-dong{position:sticky;right:0;z-index:3;background:var(--color-white,#fff);box-shadow:14px 0 0 0 var(--color-white,#fff),-10px 0 10px -6px color-mix(in srgb,var(--text-title-color,#35445c) 22%,transparent)}" +
            ".b12-ct{display:flex;align-items:center;gap:8px;padding:4px 13px;border-bottom:1px solid var(--border-color,#e2e7ee);min-height:32px}" +
            ".b12-ct .o{min-width:70px;font-weight:600;color:var(--primary-color,#3166b3)}.b12-ct .f{flex:1;font-family:ui-monospace,Menlo,Consolas,monospace;font-size:12px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".b12-ct .tt{color:var(--font-color,#8a94a3);white-space:nowrap}" +
            ".b12-than{flex:1 1 auto;min-height:0;overflow:auto;position:relative;-webkit-overflow-scrolling:touch;overscroll-behavior:contain;touch-action:pan-x pan-y}" +
            ".b12-tb{flex:0 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;color:var(--color-success,#2e7d32);font-size:12.5px;margin-right:8px}.b12-tb i{margin-right:4px}" +
            ".b12{height:100vh;height:100dvh}.b12.b12-nhung{position:relative;inset:auto;z-index:1;height:auto;min-height:443px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-khung,10px);overflow:hidden}.b12-tab{flex:0 0 auto}.b12-ct{flex:0 0 auto}.b12-dau{flex:0 0 auto}" +
            "table.b12-t{border-collapse:separate;border-spacing:0;table-layout:fixed;font-variant-numeric:tabular-nums}" +
            "table.b12-t td,table.b12-t th{border-right:1px solid var(--border-color,#e2e7ee);border-bottom:1px solid var(--border-color,#e2e7ee);padding:1px 4px;height:22px;overflow:hidden;white-space:nowrap;text-overflow:ellipsis;max-width:0}" +
            "table.b12-t thead th{position:sticky;top:0;z-index:3;background:color-mix(in srgb,var(--bg-color,#f3f6fa) 70%,var(--border-color,#e2e7ee));font-weight:500;font-size:10.5px;color:var(--font-color,#8a94a3);text-align:center}" +
            "table.b12-t th.h{position:sticky;left:0;z-index:2;background:color-mix(in srgb,var(--bg-color,#f3f6fa) 70%,var(--border-color,#e2e7ee));font-weight:500;font-size:10.5px;color:var(--font-color,#8a94a3);text-align:center;width:38px}" +
            "table.b12-t thead th.h{z-index:4}" +
            "table.b12-t thead th[data-c],table.b12-t tbody th.h{position:sticky}.b12-kr,.b12-kd{position:absolute;z-index:6;touch-action:none}" +
            ".b12-kr{top:0;right:-4px;width:8px;height:100%;cursor:col-resize}.b12-kd{left:0;bottom:-4px;width:100%;height:8px;cursor:row-resize}" +
            ".b12-kr:hover,.b12-kr.on{background:linear-gradient(90deg,transparent 3px,var(--primary-color,#3166b3) 3px,var(--primary-color,#3166b3) 5px,transparent 5px)}" +
            ".b12-kd:hover,.b12-kd.on{background:linear-gradient(180deg,transparent 3px,var(--primary-color,#3166b3) 3px,var(--primary-color,#3166b3) 5px,transparent 5px)}" +
            ".b12-keo-c,.b12-keo-c *{cursor:col-resize!important;user-select:none}.b12-keo-r,.b12-keo-r *{cursor:row-resize!important;user-select:none}" +
            "@media (pointer:coarse){.b12-kr{right:-8px;width:16px}.b12-kd{bottom:-8px;height:16px}}" +
            "table.b12-t td .wr{overflow:hidden;white-space:normal;word-break:break-word;line-height:1.25}table.b12-t td.b{font-weight:700}table.b12-t td.i{font-style:italic}table.b12-t td.w{white-space:normal;word-break:break-word}" +
            ".b12-bd{padding:10px 13px;color:var(--text-color,#4c5768)}.b12-bd b{display:block;margin-bottom:6px;color:var(--text-title-color,#35445c)}table.b12-t td.dinh{background-color:var(--color-white,#fff)}table.b12-t tbody th.h{position:sticky;left:0;z-index:2}table.b12-t td,table.b12-t th{vertical-align:middle}table.b12-t td.b12vt{vertical-align:top}.b12-lnv{margin:14px 13px 0;padding:12px 13px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;color:var(--text-color,#4c5768);max-width:980px}.b12-lnv .dau{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin-bottom:8px}.b12-lnv .dau b{color:var(--text-title-color,#35445c)}.b12-lnv .tt{font-size:12px;padding:2px 10px;border-radius:999px;border:1px solid currentColor;color:var(--primary-color,#3b5998)}.b12-lnv .tt-UOCTINH{color:var(--color-warning-text, #c26a00)}.b12-lnv .tt-DACHI{color:var(--color-success-text, #1f8a4c)}.b12-lnv .mo{display:block;font-size:12px;color:var(--text-muted,#8a94a6);margin:6px 0 0}.b12-lnv .cuon{overflow-x:auto}.b12-lnvt{border-collapse:collapse;min-width:100%;font-variant-numeric:tabular-nums}.b12-lnvt th,.b12-lnvt td{border:1px solid var(--b12-vien,#d5dbe4);padding:4px 8px;white-space:nowrap}.b12-lnvt th{font-weight:700;background:var(--bg-light,#f4f6fa)}.b12-lnvt td.r{text-align:right}.b12-lnvt td.c{text-align:center}.b12-lnvt td.b,.b12-lnvt tfoot td{font-weight:700}.b12-lnv .cach{margin-top:10px}.b12-lnv .cach summary{cursor:pointer;min-height:32px;display:flex;align-items:center;color:var(--primary-color,#3b5998);font-weight:600}.b12-lnv .cach ol{margin:6px 0 0;padding-left:20px;line-height:1.6}.b12-luu.dang i{animation:b12quay 1s linear infinite}@keyframes b12quay{to{transform:rotate(360deg)}}table.b12-t td.kv{border-right-color:transparent!important;border-bottom-color:transparent!important;background-image:none}table.b12-t td.vtr{border-top:1px solid var(--b12-vien,var(--border-color,#e2e7ee))}table.b12-t td.vtt{border-left:1px solid var(--b12-vien,var(--border-color,#e2e7ee))}table.b12-t td{display:table-cell}table.b12-t td.dau.w,table.b12-t td.dau .wr{text-align:center}table.b12-t td.dau.w.l,table.b12-t td.dau.l .wr{text-align:left}table.b12-t td.dau.w.r,table.b12-t td.dau.r .wr{text-align:right}table.b12-t td.rong{text-align:left!important;padding-left:14px}table.b12-t td.r{text-align:right}table.b12-t td.so{font-variant-numeric:tabular-nums;padding-right:6px}table.b12-t td.c{text-align:center}table.b12-t td.l{text-align:left}" +
            "table.b12-t td.dau{color:var(--text-title-color,#35445c)}" +
            "table.b12-t{border-top:1px solid var(--b12-vien);border-left:1px solid var(--b12-vien)}.b12{--b12-vien:color-mix(in srgb,var(--border-color,#e2e7ee) 55%,var(--text-color,#4c5768))}table.b12-t td,table.b12-t th{border-right-color:var(--b12-vien)!important;border-bottom-color:var(--b12-vien)!important}" +
            "table.b12-t td.kn0{background-image:repeating-linear-gradient(45deg,transparent 0 5px,color-mix(in srgb,var(--border-color,#dfe4eb) 85%,transparent) 5px 10px)}" +   // 10/12: sọc rõ như lưới Nhập nhanh sản lượng
            "table.b12-t td{cursor:default}table.b12-t td.nhap{cursor:cell}" +
            "table.b12-t td.de{color:var(--color-danger,#d9534f)!important;box-shadow:inset 0 0 0 1px color-mix(in srgb,var(--color-danger,#d9534f) 45%,transparent)}table.b12-t td.ctde{background:color-mix(in srgb,var(--bg-color,#f3f6fa) 55%,transparent)}table.b12-t td.nhan,table.b12-t td.dau{font-weight:700;color:var(--text-title-color,#35445c)}table.b12-t td.khong{color:color-mix(in srgb,var(--font-color,#8a94a3) 70%,transparent);font-weight:400}table.b12-t td.am{color:var(--color-danger,#d9534f)}table.b12-t td.loi{color:var(--color-danger,#d9534f)}" +
            "table.b12-t td.vuot24,table.b12-t td.vuot24.sua{background-color:color-mix(in srgb,var(--warning-color,#d9822b) 18%,transparent);box-shadow:inset 0 0 0 1.5px var(--warning-color,#d9822b)}" +   // 12/12: > 24 giờ / ngày
            "table.b12-t td.sua{background-image:linear-gradient(225deg,var(--color-danger,#d9534f) 5px,transparent 5px)}" +
            "table.b12-t td.chon{box-shadow:inset 0 0 0 2px var(--primary-color,#3166b3)}" +
            "table.b12-t td input,table.b12-t td select{width:100%;height:20px;border:0;outline:0;font:inherit;padding:0;background:var(--color-white,#fff)}" +
            ".b12-tab{display:flex;gap:2px;padding:4px 13px 26px 13px;border-top:1px solid var(--border-color,#e2e7ee);overflow-x:auto;background:var(--bg-color,#f7f9fd)}" +
            ".b12-tab button{height:30px;border:0;border-bottom:2px solid transparent;background:none;padding:0 10px;color:var(--text-color,#4c5768);cursor:pointer;white-space:nowrap;font:inherit;border-radius:0}" +
            ".b12-tab button.on{border-bottom-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);font-weight:600}.b12-tab button.an{opacity:.55}.b12-tab button.moi{color:var(--color-success,#28a745)}.b12-tab button.xem{background:var(--color-warning-bg,color-mix(in srgb,var(--color-warning,#f0a020) 14%,transparent));color:var(--color-warning-text,var(--color-warning,#b26a00))}.b12-tab button.xem .but{color:inherit}.b12-tab button.xem.on{border-bottom-color:var(--color-warning,#f0a020);color:var(--color-warning-text,var(--color-warning,#b26a00))}.b12-tab button .but{color:var(--primary-color,#3166b3);margin-right:4px;font-size:11px}" +
            ".b12-tab-ngan{align-self:center;margin:0 6px 0 10px;padding-left:10px;border-left:1px solid var(--border-color,#d5dbe3);font-size:12px;color:var(--text-muted,#8a94a6);white-space:nowrap}" +   // 10/12: vạch ngăn sheet nhập | chỉ xem
            ".b12-trong{padding:40px;text-align:center;color:var(--font-color,#8a94a3)}.b12-trong .b12-nut{margin:6px}" +
            ".b12-menu{position:fixed;z-index:20070;min-width:220px;padding:4px;background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;box-shadow:0 10px 28px rgba(20,30,50,.18)}" +
            ".b12-menu button{display:flex;width:100%;gap:10px;align-items:center;min-height:36px;padding:0 10px;border:0;background:none;border-radius:6px;text-align:left;cursor:pointer;font:inherit;color:inherit}.b12-menu button:hover{background:var(--bg-color,#f3f6fa)}" +
            ".b12-menu i{width:16px;text-align:center;color:var(--primary-color,#3166b3)}" +
            ".b12-hop{position:fixed;inset:0;z-index:20080;background:rgba(20,30,50,.35);display:flex;align-items:center;justify-content:center}" +
            ".b12-hop>div{background:var(--color-white,#fff);border-radius:10px;width:min(760px,94vw);max-height:86vh;display:flex;flex-direction:column;box-shadow:0 16px 40px rgba(20,30,50,.25)}" +
            ".b12-hop .hd{display:flex;align-items:center;padding:10px 13px;border-bottom:1px solid var(--border-color,#e2e7ee);font-weight:600;color:var(--text-title-color,#35445c)}.b12-hop .hd button{margin-left:auto}" +
            ".b12-hop .bd{padding:13px;overflow:auto}.b12-hop .ft{display:flex;gap:8px;padding:10px 13px 13px;border-top:1px solid var(--border-color,#e2e7ee)}.b12-hop .ft .b12-nut{flex:1;justify-content:center}" +
            ".b12-hop table{width:100%;border-collapse:collapse}.b12-hop td,.b12-hop th{border-bottom:1px solid var(--border-color,#e2e7ee);padding:4px 6px;text-align:left;vertical-align:top}" +
            ".b12-hop label{display:flex;gap:8px;align-items:center;margin:6px 0}" +
            ".b12-cho{position:absolute;inset:0;background:color-mix(in srgb,var(--color-white,#fff) 65%,transparent);display:flex;align-items:center;justify-content:center;z-index:9;font-weight:600;color:var(--primary-color,#3166b3)}" +
            ".b12-loi{color:var(--color-danger,#d9534f)}" +
            ".b12-mo{display:inline-flex;align-items:center;gap:6px;height:41px;padding:0 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);cursor:pointer;font:inherit;white-space:nowrap}" +
            "tr.b12-dongnhung,tr.b12-dongnhung:hover{background:transparent!important}tr.b12-dongnhung>td.b12-dongnhung-o{padding:8px 6px 13px!important;display:table-cell!important;grid-column:1/-1;border:0!important;white-space:normal}" +
            "[data-cards] tr.b12-dongnhung{display:block!important}[data-cards] tr.b12-dongnhung>td.b12-dongnhung-o{display:block!important;padding:0 0 13px!important}" +
            ".b12-dongmo.on{border-color:var(--primary-color,#3166b3)!important;background:color-mix(in srgb,var(--primary-color,#3166b3) 10%,transparent)!important}" +
            ".b12-mo:hover{background:var(--bg-color,#f3f6fa)}.b12-mo .b12-xl{color:var(--color-success-text, #1d6f42);font-size:16px}.b12-mo.on{border-color:var(--primary-color,#3166b3);box-shadow:inset 0 -2px 0 var(--primary-color,#3166b3)}" +
            /* ===== 07/12/2026 THIẾT KẾ LẠI (chủ dự án: «chấm công dự án dễ dùng nhất, hiện tại khó dùng»):
               đầu popup gọn — thao tác chính rõ (Lưu · Sản lượng), phụ gom vào «⋯»; không cuộn ngang / không cắt nút; ✕ luôn ở góc phải.
               Chưa chọn dự án → MÀN BẮT ĐẦU: lối vào chấm công (của tôi / chấm nhanh·QR / sản lượng / mã QR) + danh sách dự án có số người, số ngày, trạng thái tháng. */
            ".b12-dau{flex-wrap:wrap;overflow:visible;row-gap:8px}.b12-dau>.b12-dong{position:static;box-shadow:none;order:9;margin-left:0}" +
            ".b12-dau h3{flex:0 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;display:flex;align-items:center;gap:6px}.b12-dau h3 .b12-phu{font-weight:400;color:var(--font-color,#8a94a3)}" +
            ".b12-chon{flex:0 1 380px;min-width:0;height:41px;display:inline-flex;align-items:center;gap:8px;padding:0 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:inherit;font:inherit;cursor:pointer;text-align:left}" +
            ".b12-chon:hover{border-color:var(--primary-color,#3166b3)}.b12-chon .ten{flex:1 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.b12-chon .ma{font-weight:600;color:var(--text-title-color,#35445c);white-space:nowrap;min-width:0;overflow:hidden;text-overflow:ellipsis;flex:0 1 auto}.b12-chon>i{color:var(--font-color,#8a94a3);flex:0 0 auto}" +
            ".b12-thangbox{flex:0 0 150px;width:150px;min-width:0;display:flex}.b12-thangbox>*{width:100%!important;min-width:0!important}.b12-dau .b12-thang{width:100%}.b12.bat-dau .b12-ct{display:none}.b12-gian{flex:1 1 0;min-width:0}.b12-ve{flex:0 0 41px;justify-content:center;padding:0}" +
            ".b12-dau .b12-tt{font-size:12px;border:1px solid currentColor;border-radius:8px;padding:2px 8px;white-space:nowrap}" +
            ".b12-menu hr{margin:4px 6px;border:0;border-top:1px solid var(--border-color,#e2e7ee)}.b12-menu .nhom{padding:6px 10px 2px;font-size:12px;color:var(--font-color,#8a94a3)}.b12-menu button{min-height:41px}.b12-menu button[disabled]{opacity:.45;cursor:default}" +
            ".b12-menu{max-height:calc(100vh - 24px);overflow-y:auto}" +
            ".b12-bd0{max-width:1180px;margin:0 auto;padding:16px 13px 26px;display:flex;flex-direction:column;gap:16px}" +
            ".b12-h{font-size:14px;font-weight:600;color:var(--text-title-color,#35445c);margin:0 0 8px;display:flex;align-items:center;gap:8px;flex-wrap:wrap}.b12-h small{font-weight:400;color:var(--font-color,#8a94a3);font-size:12px}" +
            ".b12-lv{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px}" +
            ".b12-lv button{display:flex;align-items:center;gap:12px;text-align:left;min-height:72px;padding:12px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);color:inherit;font:inherit;cursor:pointer}" +
            ".b12-lv button:hover{border-color:var(--primary-color,#3166b3)}.b12-lv i.lon{font-size:22px;width:28px;text-align:center;color:var(--primary-color,#3166b3);flex:0 0 auto}" +
            ".b12-lv b{display:block;color:var(--text-title-color,#35445c);font-size:14px}.b12-lv span{display:block;min-width:0}.b12-lv small{display:block;font-size:12px;color:var(--font-color,#8a94a3);line-height:1.35}" +
            ".b12-tiep{display:flex;align-items:center;gap:12px;padding:12px;border:1px solid var(--primary-color,#3166b3);border-radius:10px;background:color-mix(in srgb,var(--primary-color,#3166b3) 6%,var(--color-white,#fff))}" +
            ".b12-cu{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff)}.b12-cu>summary{list-style:none;cursor:pointer;padding:13px;font-weight:600;color:var(--text-title-color,#35445c);display:flex;align-items:center;gap:8px}.b12-cu>summary::-webkit-details-marker{display:none}.b12-cu>summary>i:first-child{color:var(--primary-color,#3166b3)}.b12-cu-mt{margin-left:auto;color:var(--font-color,#8a94a3);font-size:12px;transition:transform .15s}.b12-cu[open] .b12-cu-mt{transform:rotate(180deg)}.b12-cu>section{padding:0 13px 13px}" +
            ".b12-tiep .nd{flex:1 1 auto;min-width:0}.b12-tiep .nd b{display:block;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;color:var(--text-title-color,#35445c)}.b12-tiep .nd small{color:var(--font-color,#8a94a3);font-size:12px}" +
            ".b12-loc{display:flex;gap:8px;align-items:center;flex-wrap:wrap}.b12-loc .tim{flex:1 1 260px;min-width:0;position:relative}.b12-loc .tim i{position:absolute;left:12px;top:13px;color:var(--font-color,#8a94a3)}" +
            ".b12-loc .tim input{width:100%;height:41px;padding:0 12px 0 34px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;font:inherit;background:var(--color-white,#fff);color:inherit}" +
            ".b12-gat{display:inline-flex;gap:4px;padding:3px;border-radius:10px;background:var(--bg-color,#f3f6fa);max-width:100%;overflow-x:auto}" +
            ".b12-gat button{min-height:35px;border:0;border-radius:8px;background:transparent;padding:0 12px;font:inherit;color:var(--font-color,#6b7686);cursor:pointer;white-space:nowrap;min-width:max-content}.b12-gat button.on{background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-weight:600;box-shadow:0 1px 4px rgba(20,40,80,.12)}" +
            ".b12-dsda{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:12px;min-height:413px;align-content:start}" +
            ".b12-the{display:flex;align-items:stretch;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);overflow:hidden}.b12-the:hover{border-color:var(--primary-color,#3166b3)}.b12-the.gan{border-color:var(--primary-color,#3166b3)}" +
            ".b12-the .mo{flex:1 1 auto;min-width:0;display:flex;flex-direction:column;gap:4px;text-align:left;padding:12px;border:0;background:none;font:inherit;color:inherit;cursor:pointer}" +
            ".b12-the .d1{display:flex;align-items:center;gap:8px;min-width:0}.b12-the .d1 b{color:var(--text-title-color,#35445c);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;min-width:0}" +
            ".b12-the .ten{overflow:hidden;text-overflow:ellipsis;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;line-height:1.35}" +
            ".b12-the .so{display:flex;flex-wrap:wrap;gap:4px 12px;font-size:12px;color:var(--font-color,#8a94a3)}.b12-the .so i{margin-right:4px}" +
            ".b12-the .phu{display:flex;flex-direction:column;border-left:1px solid var(--border-color,#e2e7ee)}.b12-the .phu button{flex:1 1 0;width:44px;min-height:41px;border:0;background:none;color:var(--primary-color,#3166b3);cursor:pointer}.b12-the .phu button+button{border-top:1px solid var(--border-color,#e2e7ee)}.b12-the .phu button:hover{background:var(--bg-color,#f3f6fa)}" +
            ".b12-tt{margin-left:auto;flex:0 0 auto;font-size:12px;border-radius:8px;padding:1px 8px;border:1px solid currentColor;white-space:nowrap}.b12-tt.dang{color:var(--primary-color,#3166b3)}.b12-tt.chot{color:var(--color-success-text,#1f9d55)}.b12-tt.chua{color:var(--font-color,#8a94a3)}.b12-tt.toi{color:var(--color-warning-text,#c77700)}" +
            ".b12-rong{grid-column:1/-1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:8px;color:var(--font-color,#8a94a3);text-align:center;padding:24px}" +
            "@media (max-width:1100px){.b12-lv{grid-template-columns:repeat(2,minmax(0,1fr))}}" +
            "@media (max-width:767.98px){.b12-dau{padding:8px 10px}.b12-dau h3{flex:1 1 0;font-size:14px}.b12-dau h3 .b12-phu{display:none}.b12-dau>.b12-dong{order:2}.b12-xuong{order:3;flex-basis:100%;height:0}" +
            ".b12-dau>.b12-chon,.b12-dau>.b12-thangbox,.b12-dau>.b12-gian,.b12-dau>.b12-luu,.b12-dau>.b12-sl,.b12-dau>.b12-them,.b12-dau>.b12-tt{order:4}.b12-chon{flex:1 1 0}.b12-thangbox{flex:0 0 132px;width:132px}.b12-dau>.b12-gian{display:none}" +
            ".b12-dau .b12-nut .nhan,.b12-dau>.b12-sl{display:none}.b12-dau>.b12-tt{display:none}" +
            "@media (min-width:560px) and (max-width:767.98px){.b12-xuong{display:none}.b12-dau h3{display:none}.b12-dau>.b12-dong{order:9}}" +   /* 07/12: màn 560–767px đủ chỗ — đầu sổ một hàng (bỏ dòng tiêu đề chỉ có chữ, đỡ trống) */
            ".b12-bd0{padding:10px 10px 26px;gap:12px}.b12-lv{gap:8px}.b12-lv button{min-height:64px;padding:10px;gap:8px}.b12-lv small{display:none}.b12-dsda{grid-template-columns:1fr;min-height:0}.b12-tiep{flex-wrap:wrap}.b12-tiep .b12-nut{flex:1 1 auto;justify-content:center}}" +
            "@media (min-width:768px){.b12-xuong{display:none}}";
        document.head.appendChild(s);
    }

    /* ---------- khung popup ---------- */
    function khung(vao) {
        css();
        var el = document.createElement("div"); el.className = "b12" + (vao ? " b12-nhung" : ""); el.tabIndex = -1;
        el.innerHTML =
            // 07/12/2026: đầu gọn — [‹ về danh sách] tiêu đề · [dự án ▾] [tháng] … [Lưu] [Sản lượng] [⋯] [✕]; select/checkbox cũ giữ (ẩn) cho logic sẵn có
            "<div class='b12-dau'><button type='button' class='b12-nut b12-ve' title='Về danh sách dự án' aria-label='Về danh sách dự án' hidden><i class='fa fa-arrow-left'></i></button>" +
            "<h3><i class='fa fa-table'></i><span>Chấm công dự án</span><span class='b12-phu'>— thời vụ số hoá, chỉnh lý</span><span class='b12-ky' style='font-weight:600;font-size:13px;color:var(--primary-color,#1769aa);margin-left:6px;white-space:nowrap' title='Tháng đang chấm'></span></h3>" +
            "<span class='b12-xuong'></span>" +
            "<button type='button' class='b12-chon' title='Chọn / đổi dự án'><span class='ma'></span><span class='ten'>Chọn dự án</span><i class='fa fa-chevron-down' aria-hidden='true'></i></button>" +
            "<span class='b12-qrda' style='line-height:0'></span>" +   // 07/12: QR dự án đang mở, cạnh tên (SBChamNhanh.qrNho)
            "<select class='b12-da' title='Dự án' hidden></select><input type='checkbox' class='b12-tatca' hidden>" +
            "<span class='b12-thangbox'><input type='month' class='b12-thang' title='Tháng'></span><span class='b12-tt' hidden></span><span class='b12-gian'></span>" +
            "<button class='b12-nut chinh b12-luu' title='Lưu các ô đang chờ (Ctrl+S)' hidden><i class='fa fa-save'></i><span class='nhan'> Lưu</span></button>" +
            "<button type='button' class='b12-nut b12-sl' title='Nhập nhanh sản lượng người × công việc cho cả tổ (dán Excel)'><i class='fa fa-bolt'></i><span class='nhan'> Sản lượng</span></button>" +
            "<button type='button' class='b12-nut b12-them' title='Thao tác khác: chấm nhanh / QR, mã QR dự án, kế thừa, nhập file, export, chốt, chức năng liên quan' aria-haspopup='menu'><i class='fa fa-ellipsis-h'></i><span class='nhan'> Thêm</span></button>" +
            "<span hidden class='b12-an'>" +
            "<button class='b12-nut b12-kethua' title='Kế thừa dữ liệu sẵn có: nhân sự dự án / nhân lực dự án, định mức công việc, chấm công lao động'><i class='fa fa-link'></i><span class='nhan'> Kế thừa</span></button>" +
            "<button class='b12-nut b12-nhap' title='Nhập file Excel mẫu BMChiTiet hoặc BM12 cũ (.xlsm/.xlsx)'><i class='fa fa-file-import'></i><span class='nhan'> Nhập file</span></button>" +
            "<button class='b12-nut b12-xuat' title='Xuất .xlsx đủ các sheet theo mẫu BMChiTiet'><i class='fa fa-file-excel'></i><span class='nhan'> Export</span></button>" +
            "<button class='b12-nut b12-khoa' title='Chốt sổ (đã chi) / mở khoá'><i class='fa fa-lock'></i><span class='nhan'> Chốt</span></button>" +
            "<button class='b12-nut b12-lienket' title='Mở chức năng liên quan (sổ chấm công dự án)'><i class='fa fa-sitemap'></i><span class='nhan'> Liên quan</span></button></span>" +
            "<button class='b12-nut b12-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='fa fa-times'></i></button></div>" +
            "<div class='b12-ct'><span class='o'></span><span class='f'></span><span class='tt'></span></div>" +
            "<div class='b12-than'></div><div class='b12-tab'></div><input type='file' class='b12-tep' accept='.xlsm,.xlsx' style='display:none'>";
        if (vao) {   // 07/12: gọi nhúng trong màn (không phủ toàn màn hình) — cao lấp đầy tới đáy, cách chân 26px
            vao.insertBefore(el, vao.firstChild); el.querySelector(".b12-dong").title = "Thu gọn sổ (Esc)";   // đầu vùng nội dung: thấy ngay
            var cao = function () { if (!el.isConnected) { window.removeEventListener("resize", cao); return; } var hop = el.closest(".k-window-content, .modal-body"), day = hop ? hop.getBoundingClientRect().bottom : window.innerHeight - chanCoDinh();   // 07/12: trừ chân trang cố định (che thanh sheet)   // trong popup Xem dự án: lấp tới đáy popup
                el.style.height = (vao.hasAttribute("data-b12-dong") ? Math.max(443, Math.min(760, window.innerHeight - chanCoDinh() - 130))   // 07/12: nhúng dưới dòng dự án → cao vừa một màn (không phụ thuộc vị trí dòng)
                    : Math.max(443, day - el.getBoundingClientRect().top - (hop ? 10 : 26))) + "px"; };   // không vẽ lại (bàn phím điện thoại đổi cỡ cửa sổ → mất ô đang nhập)
            // nhúng trong <form> (popup Xem dự án…): nút của sổ không gửi form, Enter trong ô nhập không gửi form — thao tác dữ liệu như khi mở riêng
            el.addEventListener("click", function (e) { var b = e.target.closest("button"); if (b && el.contains(b) && (b.getAttribute("type") || "submit") === "submit") b.type = "button"; }, true);
            el.addEventListener("keydown", function (e) { if (e.key === "Enter" && /^(INPUT|SELECT)$/.test(e.target.tagName)) e.preventDefault(); }, true);
            setTimeout(cao, 0); window.addEventListener("resize", cao);
        } else document.body.appendChild(el);
        el.querySelector(".b12-dong").onclick = dong;
        el.addEventListener("keydown", phim);
        return el;
    }
    function dong() {
        if (st && Object.keys(st.cho).length && !confirm("Còn " + Object.keys(st.cho).length + " ô chưa lưu. Đóng không lưu?")) return;
        var kn = st && st.nhung && st.el && st.el.parentNode;
        if (st && st.el) st.el.remove(); st = null; dongMenu();
        if (kn && kn.id === "sbB12Nhung") { kn.remove(); var nb = document.querySelector(".b12-mo.on"); if (nb) nb.classList.remove("on"); }
        if (kn && kn.hasAttribute("data-b12-dong")) { var trN = kn.closest("tr.b12-dongnhung"); (trN || kn).remove(); [].forEach.call(document.querySelectorAll(".b12-dongmo.on"), function (x) { x.classList.remove("on"); }); }
        if (kn) setTimeout(function () { window.dispatchEvent(new Event("resize")); }, 0);   // 07/12: sổ nhúng đóng → khung trang tính lại chiều cao (trước kẹt 320px + đệm đáy 200px → khoảng trống lớn dưới danh sách)
    }
    function cho(m) { var t = st.el.querySelector(".b12-than"), c = t.querySelector(".b12-cho"); if (!m) { if (c) c.remove(); return; } if (!c) { c = document.createElement("div"); c.className = "b12-cho"; t.appendChild(c); } c.textContent = m; }

    /* ---------- mở ---------- */
    function mo(opt) {
        opt = opt || {};
        if (opt.duAnId && !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(String(opt.duAnId)) || /^0{8}-0{4}-/.test(String(opt.duAnId || ""))) opt.duAnId = null;   // 07/12: id rỗng / Guid.Empty → màn bắt đầu
        if (st) dong(); if (st) return;
        var vao = typeof opt.vao === "string" ? document.querySelector(opt.vao) : opt.vao;
        st = { el: khung(vao), nhung: !!vao, cho: {}, sheet: "Nhap NS", chon: null, quyen: { Xem: true, Sua: false }, so: null, du: null, hienAn: false };
        // 07/12/2026: tự nhớ dự án + tháng gần nhất — mở lại đúng dự án đã làm thì lấy tháng đã làm; còn lại tháng hiện tại
        var now = new Date(), gn = ganNhat(), th = opt.thang || (opt.duAnId && gn && gn.id === String(opt.duAnId).toLowerCase() && gn.thang) || (now.getFullYear() + "-" + ("0" + (now.getMonth() + 1)).slice(-2));
        st.el.querySelector(".b12-thang").value = th.slice(0, 7);
        // 09/12/2026 (chủ dự án): hiện rõ THÁNG đang chấm cạnh tiêu đề popup
        function capKyBm12() { try { var t = st.el.querySelector(".b12-thang").value, k = st.el.querySelector(".b12-ky"); if (k) k.textContent = t ? "· Tháng " + t.slice(5, 7) + "/" + t.slice(0, 4) : ""; } catch (e) { } }
        capKyBm12();
        st.el.querySelector(".b12-than").innerHTML = "<div class='b12-trong'>Đang nạp mẫu sổ chấm công dự án…</div>";
        st.el.focus();
        chuanBi().then(function () { return napDuAn(opt.duAnId); }).then(moSo).catch(function (e) { st && (st.el.querySelector(".b12-than").innerHTML = "<div class='b12-trong b12-loi'>" + esc(e && e.message || e) + "</div>"); });
        var e = st.el;
        e.querySelector(".b12-da").onchange = moSo; e.querySelector(".b12-thang").onchange = function () { capKyBm12(); moSo(); };
        e.querySelector(".b12-tatca").onchange = function () { napDuAn(e.querySelector(".b12-da").value).then(moSo); };
        e.querySelector(".b12-luu").onclick = function () {   // 07/12: nút Lưu luôn phản hồi — chốt ô đang gõ, lưu ngay; không còn gì chờ thì báo đã lưu (sổ tự lưu 1,5 giây sau mỗi lần sửa)
            var b = this, dang = st && st.el.querySelector("table.b12-t td input, table.b12-t td select"); if (dang) dang.blur();
            if (!st || !st.du) return;
            if (!Object.keys(st.cho).length) { thongBao("✓ Đã lưu hết — không còn ô chờ (sổ tự lưu ngay sau mỗi lần sửa)."); return; }
            b.disabled = true; b.classList.add("dang");
            luuCho().then(function () { b.disabled = false; b.classList.remove("dang"); }, function () { b.disabled = false; b.classList.remove("dang"); });
        };
        e.querySelector(".b12-xuat").onclick = xuat;
        e.querySelector(".b12-nhap").onclick = function () { e.querySelector(".b12-tep").click(); };
        e.querySelector(".b12-tep").onchange = function () { var f = this.files[0]; this.value = ""; if (f) nhapFile(f); };
        e.querySelector(".b12-kethua").onclick = keThua;
        e.querySelector(".b12-khoa").onclick = khoa;
        e.querySelector(".b12-lienket").onclick = function (ev) { menuLienKet(ev); };
        e.querySelector(".b12-ve").onclick = veDanhSach;
        e.querySelector(".b12-chon").onclick = veDanhSach;
        e.querySelector(".b12-sl").onclick = function () { moSanLuong(e.querySelector(".b12-da").value); };
        e.querySelector(".b12-them").onclick = function (ev) { var r = this.getBoundingClientRect(); menuThem({ clientX: r.right - 260, clientY: r.bottom + 4 }); };
        napCuaToi();
    }

    /* ---------- 07/12/2026: MÀN BẮT ĐẦU + lối vào chấm công (một chỗ dễ thấy, máy tính + điện thoại) ---------- */
    var GN_KHOA = "sb.b12.gannhat";
    function ganNhat() { try { var g = JSON.parse(localStorage.getItem(GN_KHOA) || "null"); return g && g.id ? g : null; } catch (z) { return null; } }
    function nhoGanNhat(d) { try { localStorage.setItem(GN_KHOA, JSON.stringify({ id: String(d.DuAnId || "").toLowerCase(), thang: String(d.Thang || "").slice(0, 7), ma: d.MaDuAn || "", ten: d.TenDuAn || "" })); } catch (z) { } }
    function thangChu(t) { return t ? "T" + t.slice(5, 7) + "/" + t.slice(0, 4) : ""; }
    // dự án «của tôi» = được phân công quản lý chấm công (API chấm nhanh sẵn có); lỗi / không quyền → bỏ qua
    function napCuaToi() {
        if (st.cuaToi) return;
        $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/duan", type: "POST", contentType: "application/json; charset=utf-8", data: "{}", dataType: "json", global: false })
            .then(function (r) { var m = {}; ((r && r.IsSuccess && r.Data && r.Data.DuAn) || []).forEach(function (x) { m[String(x.Id).toLowerCase()] = 1; }); if (st) { st.cuaToi = m; if (st.batDau) veBatDau(); } }, function () { if (st) st.cuaToi = {}; });
    }
    function moSanLuong(id) {
        var f = function () { window.SBSanLuongNhanh.mo({ duAnId: id || "" }); };
        if (window.SBSanLuongNhanh) f(); else $.ajax({ url: "/js/sb-sanluong-nhanh.js?v=1313av", dataType: "script", cache: true }).then(f, function () { thongBao("Không tải được chức năng nhập nhanh sản lượng.", true); });
    }
    function moChamNhanh(id, tab) { if (window.SBChamNhanh) SBChamNhanh.mo({ duAnId: id || null, tab: tab || "" }); else thongBao("Trang này chưa nạp chức năng chấm công nhanh.", true); }
    function moMaQr(id, ten) { if (window.SBChamNhanh && SBChamNhanh.maDuAn) SBChamNhanh.maDuAn(id, ten); else moChamNhanh(id, "the"); }
    function moChamCuaToi() {
        if (typeof showModal === "function") showModal("/CHAMCONGTAIHIENTRUONG/ShowChamCongMobilePopup", "full");
        else location.href = "/ChamCongTaiHienTruong";
    }
    function veDanhSach() {
        if (!st) return;
        if (Object.keys(st.cho).length && !confirm("Còn " + Object.keys(st.cho).length + " ô chưa lưu sẽ bỏ. Về danh sách dự án?")) return;
        st.cho = {}; st.el.querySelector(".b12-da").value = ""; moSo();
    }
    function trangThaiDa(d) {
        if (d.TrangThaiThang === 1) return ["chot", "Đã chốt"];
        if (d.SoThangId) return ["dang", "Đang chấm"];
        if (d.SoThangId === undefined && d.TrangThaiThang === undefined && st.dsThang && d.ThangMoi && d.ThangMoi.slice(0, 7) === st.dsThang.slice(0, 7)) return ["dang", "Đang chấm"];   // SP cũ (PROD chưa chạy bản 07/12)
        return ["chua", "Chưa có sổ"];
    }
    function veBatDau() {
        var than = st.el.querySelector(".b12-than"), thang = thangChon();
        st.batDau = true; st.el.classList.add("bat-dau"); st.el.querySelector(".b12-tab").innerHTML = ""; st.el.querySelector(".b12-ve").hidden = true; st.el.querySelector(".b12-luu").hidden = true; st.el.querySelector(".b12-tt").hidden = true;
        var chon = st.el.querySelector(".b12-chon"); chon.querySelector(".ma").textContent = ""; chon.querySelector(".ten").textContent = "Chọn dự án";
        if (st.dsThang !== thang) { than.innerHTML = "<div class='b12-trong'>Đang tải danh sách dự án…</div>"; st.dsThang = thang; return napDuAn().then(veBatDau, function (m) { than.innerHTML = "<div class='b12-trong b12-loi'>" + esc(m) + "</div>"; }); }
        var gn = ganNhat(), mine = st.cuaToi || {}, ds = st.dsDuAn || [], soToi = ds.filter(function (d) { return mine[d.Id.toLowerCase()]; }).length;
        if (!st.loc || (st.locTuDong && soToi && st.loc === "so")) { st.locTuDong = !st.cuaToi; st.loc = soToi ? "toi" : "so"; }   // tự chọn «Của tôi» khi danh sách của tôi về sau
        if (st.loc === "toi" && !soToi && st.cuaToi) st.loc = "so";
        var tatCa = st.el.querySelector(".b12-tatca").checked, q = (st.timDa || "").toLowerCase();
        var l = ds.filter(function (d) { return st.loc === "toi" ? mine[d.Id.toLowerCase()] : st.loc === "so" ? (d.LaSoHoa || d.SoSo) : true; })
            .filter(function (d) { return !q || sbCo(((d.MaDuAn || "") + " " + (d.TenDuAn || "") + " " + (d.ChuDauTu || "")), q); })
            .sort(function (a, b) { var ga = gn && a.Id.toLowerCase() === gn.id ? 0 : 1, gb = gn && b.Id.toLowerCase() === gn.id ? 0 : 1; return (ga - gb) || ((b.SoThangId ? 1 : 0) - (a.SoThangId ? 1 : 0)) || ((b.SoSo || 0) - (a.SoSo || 0)) || String(a.MaDuAn || "").localeCompare(String(b.MaDuAn || ""), "vi"); });
        var gnDa = gn && ds.filter(function (d) { return d.Id.toLowerCase() === gn.id; })[0];
        var lv = function (k, ic, t, mo) { return "<button type='button' data-lv='" + k + "'><i class='fa " + ic + " lon' aria-hidden='true'></i><span><b>" + t + "</b><small>" + mo + "</small></span></button>"; };
        var quanLy = !!(soToi && window.SBDaCuaToi);   // 08/12: người được phân công chấm công → danh sách dự án của tôi lên đầu, công cụ nhanh thu gọn
        var secNhanh = "<section><h4 class='b12-h'><i class='fa fa-hand-pointer' style='color:var(--primary-color)'></i>Chấm công nhanh<small>— dùng được trên điện thoại và máy tính</small></h4><div class='b12-lv'>" +
            lv("toi", "fa-camera", "Chấm công của tôi", "Vào / ra ca bằng ảnh + vị trí") +
            lv("nhanh", "fa-user-check", "Điểm danh · chấm hộ", "Cả tổ có mặt, duyệt tự chấm, thẻ QR") +
            lv("sl", "fa-bolt", "Nhập nhanh sản lượng", "Người × công việc, dán Excel") +
            lv("qr", "fa-qrcode", "Mã QR dự án", "In A4/A5, gửi Zalo cho người lao động") + "</div></section>";
        var strTiep = (gnDa ? "<div class='b12-tiep'><i class='fa fa-history' style='color:var(--primary-color);font-size:20px'></i><div class='nd'><small>Làm tiếp sổ gần nhất</small><b>" + esc((gnDa.MaDuAn || "") + " — " + (gnDa.TenDuAn || "")) + "</b><small>" + thangChu(gn.thang) + "</small></div>" +
                "<button type='button' class='b12-nut chinh' data-tiep='1'><i class='fa fa-folder-open'></i> Mở sổ " + thangChu(gn.thang) + "</button></div>" : "");
        var secSo = "<section><h4 class='b12-h'><i class='fa " + (quanLy ? "fa-hard-hat" : "fa-table") + "' style='color:var(--primary-color)'></i>" + (quanLy ? "Dự án tôi được phân chấm công" + (soToi ? " (" + soToi + ")" : "") : "Sổ chấm công dự án " + thangChu(thang)) + "<small>— bấm một dự án để mở sổ chấm công</small></h4>" +
            "<div class='b12-loc'><label class='tim'><i class='fa fa-search' aria-hidden='true'></i><input type='search' class='b12-timda' placeholder='Tìm mã, tên dự án, chủ đầu tư…' aria-label='Tìm dự án' value='" + esc(st.timDa || "") + "'></label>" +
            "<div class='b12-gat' role='group' aria-label='Lọc dự án'>" +
            (st.cuaToi && soToi ? "<button type='button' data-loc='toi' class='" + (st.loc === "toi" ? "on" : "") + "'>Của tôi " + soToi + "</button>" : "") +
            "<button type='button' data-loc='so' class='" + (st.loc === "so" ? "on" : "") + "'>Số hoá – chỉnh lý</button>" +
            "<button type='button' data-loc='tat' class='" + (st.loc === "tat" ? "on" : "") + "'>" + (tatCa ? "Mọi dự án " + ds.length : "Mọi dự án") + "</button></div></div>" +
            "<div class='b12-dsda' style='margin-top:12px'>" + (l.length ? l.map(function (d) {
                var tt = trangThaiDa(d), toi = mine[d.Id.toLowerCase()], soNg = d.SoThangId ? (d.SoNhanSuThang || 0) : (d.SoPhanCong || 0);
                return "<div class='b12-the" + (gn && gn.id === d.Id.toLowerCase() ? " gan" : "") + "'><button type='button' class='mo' data-da='" + d.Id.toLowerCase() + "' title='Mở sổ chấm công " + esc(d.MaDuAn) + " " + thangChu(thang) + "'>" +
                    "<span class='d1'><b>" + (window.SBDuAnAnh ? SBDuAnAnh.html(d.Id, d.MaDuAn, { kieu: "phu", ten: d.TenDuAn }) : "") + esc(d.MaDuAn || "") + "</b>" + (toi && st.loc !== "toi" ? "<span class='b12-tt toi' title='Bạn được phân công quản lý chấm công dự án này'>Của tôi</span>" : "") + "<span class='b12-tt " + tt[0] + "'" + (toi && st.loc !== "toi" ? " style='margin-left:0'" : "") + ">" + tt[1] + "</span></span>" +
                    "<span class='ten'>" + esc(d.TenDuAn || "") + "</span>" +
                    "<span class='so'><span><i class='fa fa-users'></i>" + soNg + " người" + (d.SoThangId ? "" : " phân công") + "</span>" +
                    (d.SoThangId ? "<span><i class='fa fa-calendar-check'></i>" + (d.SoNgayThang || 0) + " ngày đã chấm</span>" : d.ThangMoi ? "<span><i class='fa fa-history'></i>Sổ gần nhất " + thangChu(d.ThangMoi) + "</span>" : "") + "</span></button>" +
                    (window.SBChamNhanh && SBChamNhanh.qrNho ? "<span style='display:flex;align-items:center;padding:0 8px;line-height:0'>" + SBChamNhanh.qrNho(d.Id) + "</span>" : "") +   // 07/12: QR dự án trên thẻ (ô riêng, ngoài cột nút)
                    "<div class='phu'>" + (toi ? "<button type='button' data-dd='" + d.Id.toLowerCase() + "' title='Điểm danh · chấm hộ · duyệt' aria-label='Điểm danh " + esc(d.MaDuAn) + "'><i class='fa fa-user-check'></i></button>" : "") + (toi && window.SBDaCuaToi ? "<button type='button' data-dact='" + d.Id.toLowerCase() + "' title='Dự án của tôi: người lao động, duyệt, sản lượng, thu nhập' aria-label='Quản lý người lao động " + esc(d.MaDuAn) + "'><i class='fa fa-users-cog'></i></button>" : "") + "<button type='button' data-qr='" + d.Id.toLowerCase() + "' title='Mã QR chấm công của dự án' aria-label='Mã QR chấm công " + esc(d.MaDuAn) + "'><i class='fa fa-qrcode'></i></button>" +
                    "<button type='button' data-sl='" + d.Id.toLowerCase() + "' title='Nhập nhanh sản lượng dự án này' aria-label='Nhập nhanh sản lượng " + esc(d.MaDuAn) + "'><i class='fa fa-bolt'></i></button></div></div>";
            }).join("") : "<div class='b12-rong'><i class='fa fa-folder-open' style='font-size:28px;color:var(--primary-color)'></i>" + (q ? "Không có dự án khớp «" + esc(st.timDa) + "»." : st.loc === "toi" ? "Bạn chưa được phân công dự án nào." : "Chưa có dự án số hoá – chỉnh lý.") +
                (st.loc !== "tat" ? "<button type='button' class='b12-nut' data-loc='tat'>Xem mọi dự án</button>" : "") + "</div>") + "</div></section>";
        than.innerHTML = "<div class='b12-bd0'>" +
            (quanLy
                ? secSo + strTiep + "<details class='b12-cu'><summary><i class='fa fa-th-large' aria-hidden='true'></i>Công cụ chấm công nhanh &amp; mã QR chung<i class='fa fa-chevron-down b12-cu-mt' aria-hidden='true'></i></summary>" + secNhanh + "</details>"
                : secNhanh + strTiep + secSo) +
            "</div>";
        var tenCua = function (id) { var d = ds.filter(function (x) { return x.Id.toLowerCase() === id; })[0]; return d ? d.TenDuAn : ""; };
        than.querySelectorAll("[data-lv]").forEach(function (b) {
            b.onclick = function () {
                var k = b.getAttribute("data-lv"), id = gnDa ? gn.id : "";
                if (k === "toi") moChamCuaToi(); else if (k === "nhanh") moChamNhanh(id, "dd"); else if (k === "sl") moSanLuong(id);
                else if (id) moMaQr(id, gnDa.TenDuAn); else moChamNhanh("", "ma");
            };
        });
        than.querySelectorAll("[data-da]").forEach(function (b) { b.onclick = function () { st.el.querySelector(".b12-da").value = b.getAttribute("data-da"); moSo(); }; });
        than.querySelectorAll("[data-qr]").forEach(function (b) { b.onclick = function () { var id = b.getAttribute("data-qr"); moMaQr(id, tenCua(id)); }; });
        than.querySelectorAll("[data-sl]").forEach(function (b) { b.onclick = function () { moSanLuong(b.getAttribute("data-sl")); }; });
        than.querySelectorAll("[data-dd]").forEach(function (b) { b.onclick = function () { moChamNhanh(b.getAttribute("data-dd"), "dd"); }; });   // 08/12: điểm danh nhanh ngay trên thẻ dự án của tôi
        than.querySelectorAll("[data-dact]").forEach(function (b) { b.onclick = function () { if (window.SBDaCuaToi) window.SBDaCuaToi.mo({ duAnId: b.getAttribute("data-dact") === "1" ? (gnDa && mine[gn.id] ? gn.id : "") : b.getAttribute("data-dact") }); }; });   // 07/12
        var tiep = than.querySelector("[data-tiep]"); if (tiep) tiep.onclick = function () { st.el.querySelector(".b12-thang").value = gn.thang; st.el.querySelector(".b12-da").value = gn.id; moSo(); };
        than.querySelectorAll("[data-loc]").forEach(function (b) {
            b.onclick = function () {
                st.loc = b.getAttribute("data-loc"); st.locTuDong = false; var cb = st.el.querySelector(".b12-tatca");
                if (st.loc === "tat" && !cb.checked) { cb.checked = true; st.dsThang = null; } veBatDau();
            };
        });
        var tim = than.querySelector(".b12-timda"), hen = null;
        tim.oninput = function () { clearTimeout(hen); hen = setTimeout(function () { st.timDa = tim.value; var c = tim.selectionStart; veBatDau(); var t2 = st.el.querySelector(".b12-timda"); t2.focus(); try { t2.setSelectionRange(c, c); } catch (z) { } }, 250); };
        tim.onkeydown = function (ev) { if (ev.key === "Enter") { var b = than.querySelector("[data-da]"); if (b) b.click(); } };
    }
    // «⋯ Thêm»: chấm nhanh / QR, mã QR, sản lượng (khi điện thoại), kế thừa, nhập file, export, chốt, liên quan — nút ẩn giữ logic cũ (.click())
    function menuThem(e) {
        var el = st.el, id = el.querySelector(".b12-da").value, da = (st.dsDuAn || []).filter(function (x) { return x.Id.toLowerCase() === id; })[0] || {}, coSo = !!st.du;
        var b = function (c) { return el.querySelector("." + c); }, l = [];
        l.push({ t: "Điểm danh · chấm hộ · duyệt", ic: "fa-user-check", f: function () { moChamNhanh(id, "dd"); } });
        l.push({ t: "Mã QR chấm công" + (da.MaDuAn ? " " + da.MaDuAn : ""), ic: "fa-qrcode", f: function () { id ? moMaQr(id, da.TenDuAn) : moChamNhanh("", "ma"); } });
        l.push({ t: "Nhập nhanh sản lượng", ic: "fa-bolt", f: function () { moSanLuong(id); } });
        l.push({ t: "Chấm công của tôi (ảnh + vị trí)", ic: "fa-camera", f: moChamCuaToi });
        if (coSo) {
            l.push("-");
            [["b12-kethua", "Kế thừa nhân sự, định mức, chấm công", "fa-link"], ["b12-nhap", "Nhập file Excel (mẫu BMChiTiet / BM12 cũ)", "fa-file-import"], ["b12-xuat", "Export Excel đúng mẫu", "fa-file-excel"],
             ["b12-khoa", st.khoa ? "Mở khoá sổ" : "Chốt sổ (đã chi)", st.khoa ? "fa-lock-open" : "fa-lock"]].forEach(function (x) {
                var n = b(x[0]); l.push({ t: x[1], ic: x[2], tat: n.disabled, title: n.title, f: function () { n.click(); } });
            });
        }
        if (coSo) l.push({ t: st.hienTrong ? "Ẩn dòng trống" : "Hiện dòng trống để nhập thêm", ic: st.hienTrong ? "fa-eye-slash" : "fa-plus-square", title: "Dòng không có dữ liệu mặc định được bỏ khỏi bảng — bật để có chỗ nhập dòng mới", f: function () { st.hienTrong = !st.hienTrong; ve(); } });
        if (coSo) { var csM = coSheet(st.sheet); l.push({ t: "Về cỡ dòng / cột mặc định (sheet này)", ic: "fa-arrows-alt-h", tat: !Object.keys(csM.c).length && !Object.keys(csM.r).length, title: "Bỏ chiều cao / chiều rộng đã kéo chỉnh của sheet đang xem", f: function () { luuCo(st.sheet, null); ve(); } }); }
        l.push("-", { t: "Chức năng liên quan…", ic: "fa-sitemap", f: function () { menuLienKet({ clientX: e.clientX, clientY: e.clientY - 20 }); } });
        if (coSo) l.push({ t: "Về danh sách dự án", ic: "fa-list", f: veDanhSach });
        menu(e, l);
    }
    function napDuAn(chon) {
        var e = st.el, sel = e.querySelector(".b12-da");
        return api("duan", { TatCa: e.querySelector(".b12-tatca").checked ? 1 : 0, Thang: thangChon() }).then(function (ds) {   // 07/12: kèm tháng → tình trạng sổ tháng (SP bản 07/12)
            st.dsThang = thangChon();
            st.dsDuAn = ds || [];
            sel.innerHTML = "<option value=''>— Chọn dự án —</option>" + st.dsDuAn.map(function (d) {
                return "<option value='" + d.Id.toLowerCase() + "'>" + esc((d.MaDuAn || "") + " — " + (d.TenDuAn || "")) + (d.SoSo ? " (" + d.SoSo + " sổ)" : "") + (d.LaSoHoa ? "" : " · ngoài nhóm số hoá") + "</option>";
            }).join("");
            if (chon) {
                chon = String(chon).toLowerCase();
                if (!st.dsDuAn.some(function (d) { return d.Id.toLowerCase() === chon; })) {
                    // 07/12/2026: trước đây gọi lại VÔ HẠN khi dự án không có cả trong «Mọi dự án» (đã xoá / id rỗng) → kẹt «Đang nạp mẫu…». Chỉ thử «Mọi dự án» một lần.
                    if (!e.querySelector(".b12-tatca").checked) { e.querySelector(".b12-tatca").checked = true; return napDuAn(chon); }
                    thongBao("Không tìm thấy dự án này trong sổ chấm công dự án — chọn dự án trong danh sách.", true); sel.value = ""; return;
                }
                sel.value = chon;
            }
        });
    }
    function thangChon() { var v = st.el.querySelector(".b12-thang").value; return v ? v + "-01" : null; }
    function moSo() {
        if (!st) return;
        if (Object.keys(st.cho).length && !confirm("Còn ô chưa lưu sẽ bỏ. Tiếp tục?")) return;
        st.cho = {}; st.keThuaDL = null; st.chiTra = null;
        var duAnId = st.el.querySelector(".b12-da").value, thang = thangChon(), than = st.el.querySelector(".b12-than");
        if (!thang) { st.el.querySelector(".b12-thang").value = new Date().toISOString().slice(0, 7); thang = thangChon(); }
        var qrDa = st.el.querySelector(".b12-qrda"); if (qrDa) qrDa.innerHTML = duAnId && window.SBChamNhanh && SBChamNhanh.qrNho ? SBChamNhanh.qrNho(duAnId) : "";
        if (!duAnId) { st.du = null; st.so = null; return veBatDau(); }   // 07/12: màn bắt đầu (danh sách dự án + lối vào) thay dòng chữ trống
        st.batDau = false; st.el.classList.remove("bat-dau");
        var daChon = (st.dsDuAn || []).filter(function (x) { return x.Id.toLowerCase() === duAnId; })[0] || {}, chon = st.el.querySelector(".b12-chon");
        chon.querySelector(".ma").textContent = daChon.MaDuAn || ""; chon.querySelector(".ten").textContent = daChon.TenDuAn || "Dự án"; chon.title = (daChon.MaDuAn || "") + " — " + (daChon.TenDuAn || "") + " · bấm để đổi dự án";
        st.el.querySelector(".b12-ve").hidden = false; st.el.querySelector(".b12-luu").hidden = false; st.el.querySelector(".b12-tt").hidden = true;
        nhoGanNhat({ DuAnId: duAnId, Thang: thang, MaDuAn: daChon.MaDuAn, TenDuAn: daChon.TenDuAn });
        than.innerHTML = "<div class='b12-trong'>Đang mở sổ…</div>";
        return api("mo", { DuAnId: duAnId, Thang: thang }).then(function (d) {
            if (!d || d.ChuaCo) return chuaCoSo(duAnId, thang);
            st.du = d; dungSo(); veTab(); ve(); tuDongBo();
        }).catch(function (e) { than.innerHTML = "<div class='b12-trong b12-loi'>" + esc(e) + "</div>"; });
    }
    function chuaCoSo(duAnId, thang) {
        var than = st.el.querySelector(".b12-than"); st.du = null; st.so = null; st.el.querySelector(".b12-tab").innerHTML = "";
        api("ds", { DuAnId: duAnId }).then(function (ds) {
            var truoc = (ds || []).filter(function (x) { return x.Thang < thang; })[0];
            var da0 = (st.dsDuAn || []).filter(function (x) { return x.Id.toLowerCase() === duAnId; })[0] || {};
            // 07/12 (chủ dự án «sổ tự phát sinh đồng bộ với dữ liệu hệ thống, không phải thao tác lệnh»): có phân công hoặc sổ tháng trước → tự lập ngay
            // (kế thừa sổ tháng trước, đồng bộ người · công việc · định mức · chấm công); không bấm «Tạo sổ».
            if ((da0.SoPhanCong > 0 || truoc) && st.quyen.Sua && !st.dangTuLap) {
                st.dangTuLap = true; than.innerHTML = "<div class='b12-trong'>Đang lập sổ tháng " + thang.slice(5, 7) + "/" + thang.slice(0, 4) + " theo dữ liệu dự án…</div>";
                return taoSo(duAnId, thang, truoc ? truoc.Id : null, false, true).then(function () { st.dangTuLap = false; }, function () { st.dangTuLap = false; });
            }
            // chưa có dữ liệu nào để lập (không phân công, không sổ trước) hoặc không có quyền sửa → chỉ báo, không tạo sổ rỗng
            than.innerHTML = "<div class='b12-trong'><p>" + (st.quyen.Sua ? "Dự án chưa có người lao động được phân công — sổ tự lập khi có phân công ở «Nhân sự dự án»." : "Dự án chưa có số liệu chấm công tháng " + thang.slice(5, 7) + "/" + thang.slice(0, 4) + ".") + "</p>" +
                (st.quyen.Sua ? "<a class='b12-nut chinh' href='/NhanSuDuAn' target='_top'><i class='fa fa-users'></i> Phân công người lao động</a> <button class='b12-nut' data-nhap='1' title='Đã có file Excel BM12 của tháng này → nhập thành sổ'><i class='fa fa-file-import'></i> Có file BM12 cũ</button>" : "") +
                ((ds || []).length ? "<p style='margin-top:14px'>Các sổ đã có: " + ds.map(function (x) { return "<a href='#' data-th='" + x.Thang + "'>T" + x.Thang.slice(5, 7) + "/" + x.Thang.slice(0, 4) + (x.TrangThai ? " 🔒" : "") + "</a>"; }).join(" · ") + "</p>" : "") + "</div>";
            than.querySelectorAll("[data-nhap]").forEach(function (b) { b.onclick = function () { taoSo(duAnId, thang, null, true); }; });
            than.querySelectorAll("[data-th]").forEach(function (a) { a.onclick = function (e) { e.preventDefault(); st.el.querySelector(".b12-thang").value = a.getAttribute("data-th").slice(0, 7); moSo(); }; });
        });
    }
    function cuoiThang(t) { var d = new Date(Date.UTC(+t.slice(0, 4), +t.slice(5, 7), 0)); return d.toISOString().slice(0, 10); }
    function taoSo(duAnId, thang, tuSoId, sauDoNhapFile, tuDong) {
        var da = (st.dsDuAn || []).filter(function (x) { return x.Id.toLowerCase() === duAnId; })[0] || {};
        var O = [
            { S: "BC Tong hop", D: "H4", V: thang, K: "d" }, { S: "Bang luong", D: "H2", V: thang, K: "d" }, { S: "Bang luong", D: "K2", V: cuoiThang(thang), K: "d" },
            { S: "Tra cuu", D: "D3", V: thang, K: "d" }, { S: "Tra cuu", D: "H3", V: cuoiThang(thang), K: "d" }, { S: "Tra cuu", D: "I2", V: "ALL" }, { S: "Tra cuu 4", D: "L3", V: "ALL" }, { S: "Bieu do", D: "B2", V: thang, K: "d" }, { S: "Bieu do", D: "D2", V: cuoiThang(thang), K: "d" }
        ];
        if (!tuSoId) O.push({ S: "BC Tong hop", D: "C2", V: da.MaDuAn || "" }, { S: "BC Tong hop", D: "E2", V: da.TenDuAn || "" }, { S: "BC Tong hop", D: "E3", V: da.ChuDauTu || "" });
        if (tuDong) st.daDongBo = "cho-ke-thua";   // tự lập: đồng bộ sau khi kế thừa xong (đủ người)
        return api("tao", { DuAnId: duAnId, Thang: thang, TuSoId: tuSoId, O: O }).then(function () { thongBao(tuDong ? "Đã tự lập sổ chấm công dự án từ phân công Nhân sự dự án." : "Đã tạo sổ chấm công dự án."); return moSo(); })
            .then(function () { if (sauDoNhapFile) st.el.querySelector(".b12-tep").click(); else if (tuDong) keThua(true, true); else if (!tuSoId) keThua(true); })
            .catch(function (e) { thongBao(e, true); });
    }

    /* ---------- dựng sổ tính từ dữ liệu ---------- */
    function kieuGT(v) { return typeof v === "number" ? "n" : typeof v === "boolean" ? "b" : "s"; }
    function docGT(v, k) { if (v === null || v === undefined) return null; if (k === "n") return +v; if (k === "d") return CT.soNgay(v); if (k === "b") return v === "1" || v === "true"; if (k === "e") return ""; return v; }   // e: ô để trống có chủ đích (đè giá trị sẵn của mẫu)
    function dungSo() {
        var d = st.du, du = { o: {}, ngay: {} };
        st.ngoai = { ns: {} };
        (d.O || []).forEach(function (x) {
            var v = docGT(x.V, x.K);
            if (x.S.indexOf("NS:") === 0) { (du.ngay[x.S.slice(3)] = du.ngay[x.S.slice(3)] || {})[x.D] = v; return; }
            if (x.S === "_NS") { st.ngoai.ns[x.D] = x.V; return; }
            (du.o[x.S] = du.o[x.S] || {})[x.D] = v;
        });
        if (st.sheetNgay) du.ngayNhap = st.sheetNgay;
        // sổ cũ / nhập file chưa có khoảng thống kê «Bieu do»: hiển thị mặc định theo tháng của sổ (chưa lưu, sửa ô thì lưu)
        var bd = du.o["Bieu do"] = du.o["Bieu do"] || {};
        if (!bd.B2) { bd.B2 = CT.soNgay(d.Thang); bd.D2 = CT.soNgay(cuoiThang(d.Thang)); }
        // «Tra cuu»: chưa chọn công việc → việc được chấm nhiều nhất trong tháng; chưa có khoảng ngày → theo tháng của sổ
        var tc = du.o["Tra cuu"] = du.o["Tra cuu"] || {};
        if (!tc.D3) { tc.D3 = CT.soNgay(d.Thang); tc.H3 = CT.soNgay(cuoiThang(d.Thang)); }
        if (!tc.I2) tc.I2 = "ALL";
        if (!tc.C2) { var dem2 = {}; Object.keys(du.ngay).forEach(function (n) { var o = du.ngay[n]; Object.keys(o).forEach(function (a2) { if (/^F\d+$/.test(a2) && +a2.slice(1) >= 36 && o[a2]) dem2[o[a2]] = (dem2[o[a2]] || 0) + 1; }); });
            var top = Object.keys(dem2).sort(function (x, y) { return dem2[y] - dem2[x]; })[0]; if (top) tc.C2 = top; }
        // 07/12: «Kế hoạch chi phí / Chi phí thực tế» lấy từ màn Chi phí dự án (dữ liệu tổ chức), không lấy sheet nháp «Theo doi chi phi»
        var daId = (st.el.querySelector(".b12-da").value || "").toLowerCase(), bcO = du.o["BC Tong hop"] = du.o["BC Tong hop"] || {};
        if (st.cpDA && st.cpDA.id === daId) { bcO.M2 = st.cpDA.kh; bcO.M3 = st.cpDA.tt; } else napChiPhiDA(daId);
        st.dulieu = du;
        st.so = new CT.So(MAU); CT.napSo(st.so, du);
        st.sua = {}; (d.Sua || []).forEach(function (x) { st.sua[x.S + "!" + x.D] = x; });
        themTongHop();
        var khoa = d.TrangThai === 1, b = st.el.querySelector(".b12-khoa");
        b.innerHTML = khoa ? "<i class='fa fa-lock-open'></i><span class='nhan'> Mở khoá</span>" : "<i class='fa fa-lock'></i><span class='nhan'> Chốt</span>";
        st.khoa = khoa;
        ["b12-luu", "b12-kethua", "b12-nhap"].forEach(function (c) { st.el.querySelector("." + c).disabled = khoa || !st.quyen.Sua; });
        var ttc = st.el.querySelector(".b12-tt"); ttc.hidden = false; ttc.className = "b12-tt " + (khoa ? "chot" : "dang"); ttc.textContent = khoa ? "Đã chốt" : "Đang chấm";   // 07/12: trạng thái tháng ngay đầu popup
        var kb = st.el.querySelector(".b12-khoa"); kb.disabled = khoa ? !d.DuocMoKhoa : !st.quyen.Sua; kb.title = khoa ? (d.DuocMoKhoa ? "Mở khoá sổ đã chốt (ceo / quyền Kế toán)" : "Sổ đã chốt" + (d.NguoiChot ? " bởi " + d.NguoiChot + " lúc " + d.NgayChot : "") + " — chỉ ceo hoặc người có quyền Kế toán mới mở khoá") : "Chốt sổ (đã chi) — khoá sửa";
        // đối chiếu chi trả + chấm công (chỉ đọc) cho sheet Tổng hợp
        if (!st.chiTra) api("chitra", { SoId: d.Id }).then(function (ct) { st.chiTra = ct || []; themTongHop(); if (st.sheet === TONG_HOP) ve(); });
        if (!st.keThuaDL) napKeThua().then(function () { themTongHop(); if (/^(Tong hop|Nhap NS|Nang suat|Start|Bang luong)$/.test(st.sheet)) ve(); });
    }
    function napChiPhiDA(daId) {
        if (!daId || st.cpDAdang === daId) return; st.cpDAdang = daId;
        $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/khcp-ds", type: "POST", contentType: "application/json; charset=utf-8", data: "{}", dataType: "json", global: false })
            .then(function (r) { var ds = (r && r.Result && r.Result.DuAn) || [], x = ds.filter(function (y) { return (y.DuAnId || "").toLowerCase() === daId; })[0] || {}; return { id: daId, kh: x.KeHoach || null, tt: x.TongThucTe || null }; }, function () { return { id: daId, kh: null, tt: null }; })   // không có quyền Chi phí dự án → để trống
            .then(function (cp) {
                st.cpDAdang = null; st.cpDA = cp;
                if (!st.dulieu || (st.el.querySelector(".b12-da").value || "").toLowerCase() !== daId) return;
                var o = st.dulieu.o["BC Tong hop"] = st.dulieu.o["BC Tong hop"] || {}; o.M2 = cp.kh; o.M3 = cp.tt;
                if (cp.kh || cp.tt) tinhLai();
            });
    }
    function soNhanSu() { var n = 0; for (var k = 1; k <= CT.SO_NS_TOI_DA; k++) if (st.so.sh.Start.o.get(CT.key(3 + k, 7)) !== undefined) n = k; return n; }

    /* ---------- sheet «Tong hop» (tổng hợp số liệu, đối chiếu) — dựng bằng công thức tham chiếu các sheet BM12 ---------- */
    var TH_COT = ["STT", "Họ và tên", "Loại lao động", "Giờ thường (h)", "Giờ OT (h)", "Số NC thường", "NC OT quy đổi", "Tiền NS", "Tiền CC", "Tiền NS.OT", "Tiền CC.OT", "Phát sinh tăng", "Phát sinh giảm", "Tổng cộng (dự án)", "Đã chi trả thời vụ", "Chênh lệch", "% năng suất TB", "Tiền theo chấm công lao động", "Lệch so với chấm công"];
    function themTongHop() {
        var so = st.so, n = Math.max(soNhanSu(), 1), m = { n: TONG_HOP, st: "visible", mr: 1, mc: TH_COT.length, cw: { A: 6, B: 28, C: 11 }, rh: {}, hr: [], hc: [], mg: [], c: {}, f: [], dv: [] };
        var s = so.sh[TONG_HOP] || so.themSheet(m); s.o.clear(); s.f.clear(); s.m = m;
        function o(a, v, kieu) { so.datO(TONG_HOP, a, v); if (kieu) m.c[a] = [null, kieu]; }
        function f(a, fm) { so.datCongThuc(TONG_HOP, a, fm); }
        var B = "'Bang luong'!", C = "'CP NC chi tiet'!", CN = "'CP NC chi tiet CN'!";
        // 07/12: khối số liệu chung xếp dọc «nhãn – giá trị» (cột B – D), bảng theo người bắt đầu từ dòng H
        var H = 13;
        o("A1", "TỔNG HỢP SỐ LIỆU CHẤM CÔNG DỰ ÁN");
        o("B2", "Dự án"); f("D2", "'BC Tong hop'!C2&\" – \"&'BC Tong hop'!E2");
        o("B3", "Kỳ"); f("D3", "TEXT('Bang luong'!H2,\"dd/mm/yyyy\")&\" – \"&TEXT('Bang luong'!K2,\"dd/mm/yyyy\")");
        o("B4", "Số người có tiền công"); f("D4", "COUNTIF(N" + (H + 1) + ":N" + (H + n) + ",\">0\")");
        o("B5", "Ngày công ước tính"); f("D5", "SUM(F" + (H + 1) + ":G" + (H + n) + ")");
        o("B6", "Tổng tiền công dự án (chấm công)"); f("D6", B + "S6");
        o("B7", "Đã chi trả thời vụ"); f("D7", "SUM(O" + (H + 1) + ":O" + (H + n) + ")");
        o("B8", "Còn phải chi (chênh lệch)"); f("D8", "D6-D7");
        o("B9", "Kế hoạch chi phí dự án"); f("D9", "'BC Tong hop'!M2");
        o("B10", "Chi phí thực tế dự án"); f("D10", "'BC Tong hop'!M3");
        o("A12", "I"); o("B12", "TIỀN CÔNG THEO NGƯỜI LAO ĐỘNG");
        TH_COT.forEach(function (t, i) { o(CT.colChu(i + 1) + H, t); });
        for (var k = 1; k <= n; k++) {
            var r = H + k, rb = 6 + k, rc = 5 + 4 * k;   // Bang luong hàng 6+k; CP NC hàng 5+4k..
            o("A" + r, k); f("B" + r, "Start!G" + (3 + k)); f("C" + r, "Start!H" + (3 + k));
            f("D" + r, C + "BH" + rc + "+" + CN + "BH" + rc); f("E" + r, C + "BI" + rc + "+" + CN + "BI" + rc);
            f("F" + r, B + "E" + rb); f("G" + r, B + "G" + rb); f("H" + r, B + "K" + rb); f("I" + r, B + "L" + rb); f("J" + r, B + "M" + rb); f("K" + r, B + "N" + rb);
            f("L" + r, B + "P" + rb); f("M" + r, B + "R" + rb); f("N" + r, B + "S" + rb);
            var nsId = (st.ngoai.ns["G" + (3 + k)] || "").toLowerCase(), ten = so.sh.Start.o.get(CT.key(3 + k, 7));
            var tien = (st.chiTra || []).filter(function (x) { return (nsId && (x.NhanSuId || "").toLowerCase() === nsId) || (!nsId && ten && x.HoTen && chuanTen(x.HoTen) === chuanTen(ten)); }).reduce(function (a, x) { return a + (+x.ThanhTien || 0); }, 0);
            o("O" + r, tien || null); f("P" + r, "N" + r + "-O" + r);
            f("Q" + r, "IFERROR(AVERAGE('% NS'!D" + (6 + k) + ":AE" + (6 + k) + "),\"\")");
            var tienCC = ((st.keThuaDL || {}).ChamCong || []).filter(function (x) { return (nsId && (x.NhanSuId || "").toLowerCase() === nsId) || (!nsId && ten && x.HoTen && chuanTen(x.HoTen) === chuanTen(ten)); }).reduce(function (a, x) { return a + (+x.ThanhTien || 0); }, 0);
            o("R" + r, tienCC || null); f("S" + r, "IF(R" + r + "=\"\",\"\",N" + r + "-R" + r + ")");
        }
        var rt = H + 1 + n; o("B" + rt, "TỔNG CỘNG");
        "DEFGHIJKLMNOPRS".split("").forEach(function (c) { f(c + rt, "SUM(" + c + (H + 1) + ":" + c + (H + n) + ")"); });
        // khối sản lượng theo công việc (tiến độ)
        var r0 = rt + 2; o("A" + r0, "II"); o("B" + r0, "SẢN LƯỢNG THEO CÔNG VIỆC"); ["STT", "Nội dung công việc", "ĐVT", "KL theo HĐ", "KL lũy kế", "% hoàn thành", "Trong kỳ thống kê", "Năng suất định mức"].forEach(function (t, i) { o(CT.colChu(i + 1) + (r0 + 1), t); });
        var dongs = [9, 10, 11, 12, 13, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 30, 31, 32, 33, 34, 35], rr = r0 + 2;
        dongs.forEach(function (bd) { f("A" + rr, "'BC Tong hop'!A" + bd); f("B" + rr, "'BC Tong hop'!B" + bd); f("C" + rr, "'BC Tong hop'!E" + bd); f("D" + rr, "'BC Tong hop'!F" + bd); f("E" + rr, "'BC Tong hop'!G" + bd); f("F" + rr, "'BC Tong hop'!H" + bd); f("G" + rr, "'BC Tong hop'!T" + bd); f("H" + rr, "'BC Tong hop'!K" + bd); rr++; });
        m.mr = rr; s.mr = rr; m.dau = [H, r0 + 1]; m.tong = [rt, 1, 12, r0]; m.fz = "C" + (H + 1); m.dl = [[r0 + 2, rr, "D", "G"]]; st.thH = H; m.mg = ["A1:H1", "D2:H2", "D3:H3", "B12:H12", "B" + r0 + ":H" + r0]; m.fmt = { D: "#,##0.##", E: "#,##0.##", F: "0.00", G: "0.00", H: "#,##0", I: "#,##0", J: "#,##0", K: "#,##0", L: "#,##0", M: "#,##0", N: "#,##0", O: "#,##0", P: "#,##0", Q: "0.0%", R: "#,##0", S: "#,##0" };
        m.cw = { A: 6, B: 34, C: 12, D: 15, E: 12, F: 16, G: 11, H: 13, I: 13, J: 16, K: 13, L: 14, M: 12, N: 15, O: 15, P: 14, Q: 11, R: 16, S: 14 };
        so.xoaNho();
    }
    function chuanTen(s) { return String(s || "").normalize("NFC").trim().toLowerCase().replace(/\s+/g, " "); }

    /* ---------- tab sheet ---------- */
    function dsSheet() { return st.so.thuTu; }
    var MO_TA_NHAP = { "Start": "nhân sự, công việc, định mức, lương dự án, hệ số", "Nhap NS": "năng suất theo ngày (CV1–CV4)", "Nang suat": "năng suất cả tháng theo ngày",
        "Tra cuu": "sản lượng người × ngày của việc đang tra", "Bang luong": "phát sinh tăng / giảm", "BC Tong hop": "thông tin dự án, vấn đề cần giải quyết",
        "BC rut gon": "số liệu báo cáo rút gọn", "Theo doi chi phi": "chi phí theo dõi", "Bieu do": "khoảng ngày thống kê", "Tra cuu 4": "loại tra cứu" };
    function sheetNhap(n) {
        if (n === "Log" || n === TONG_HOP || !(MAU.nhap[n] || n === "Nang suat")) return "";
        return (st.khoa ? "Sổ đã chốt — mở khoá để sửa. " : "") + "Sheet cập nhật số liệu: " + (MO_TA_NHAP[n] || "có ô nhập");
    }
    // 07/12 (chủ dự án «mẫu BM12 chỉ là một dự án · nháp nhiều quá»): tên sheet hiển thị tiếng Việt chung cho chấm công – sản lượng mọi dự án
    // (tên gốc giữ nguyên để công thức / xuất Excel không đổi); mặc định chỉ hiện sheet làm việc chính, sheet kỹ thuật vào «+ sheet phụ».
    var TEN_SHEET = { "Huong dan": "Hướng dẫn", "Log": "Nhật ký sửa", "Start": "Người & công việc", "BC rut gon": "Báo cáo rút gọn", "BC Tong hop": "Báo cáo tổng hợp",
        "Bieu do": "Biểu đồ", "Nhap NS": "Nhập sản lượng", "CP NC chi tiet": "Chi phí NC chi tiết", "CP NC chi tiet CN": "Chi phí NC chủ nhật", "Bang luong": "Bảng tiền công",
        "Nang suat": "Chấm công ngày", "Nhat ky": "Nhật ký", "Tra cuu": "Tra cứu", "Tra cuu 4": "Tra cứu 4", "% NS": "% năng suất", "Theo doi chi phi": "Theo dõi chi phí", "Tong hop": "Tổng hợp" };
    var SHEET_CHINH = { "Start": 1, "Nhap NS": 1, "Nang suat": 1, "Bang luong": 1, "BC Tong hop": 1, "Tong hop": 1 };
    var SHEET_NHAP_SL = { "Nhap NS": 1, "Nang suat": 1, "Start": 1 };   // 12/12: sổ = mẫu nhập sản lượng mở rộng → chỉ hiện các sheet này trên thanh sheet
    var THU_TU_NHAP = { "Nhap NS": 1, "Nang suat": 2, "Start": 3, "Bang luong": 4, "BC Tong hop": 5 };   // 10/12: thứ tự sheet nhập liệu trên thanh sheet
    function tenSheet(n) { return TEN_SHEET[n] || n; }
    // 07/12 (chủ dự án «tự động canh chỉnh cho đúng với dữ liệu tổ chức»): loại lao động lấy theo hồ sơ nhân sự (THONGTINNHANSU.LoaiNhanVienId),
    // không ghi cứng «HNV» của mẫu một dự án; sổ cũ lưu «HNV» / «thời vụ» vẫn đọc được (hiện theo hồ sơ nếu nối được người).
    var LOAI_NV = { 1: "Chính thức", 2: "Thử việc", 3: "Cộng tác viên", 4: "Tập sự", 5: "Thực tập", 6: "Không lương", 7: "Theo ngày", 8: "Khoán tháng", 9: "Thời vụ" };
    function loaiHien(rStart, goc) {
        var id = String((st.ngoai && st.ngoai.ns && st.ngoai.ns["G" + rStart]) || "").toLowerCase();
        var ns = id && st.keThuaDL && (st.keThuaDL.NhanSu || []).filter(function (x) { return String(x.NhanSuId || "").toLowerCase() === id; })[0];
        if (ns && LOAI_NV[ns.LoaiNhanVienId]) return LOAI_NV[ns.LoaiNhanVienId];
        return goc === "HNV" ? "Chính thức" : goc === "thời vụ" ? "Thời vụ" : goc;
    }
    function veTab() {
        var t = st.el.querySelector(".b12-tab");
        // 10/12 (chủ dự án «sheet nào điền dữ liệu thì đưa lên trước»): sheet nhập liệu đứng đầu theo thứ tự hay dùng, rồi vạch ngăn, sau là sheet chỉ xem;
        // chỉ đổi thứ tự hiển thị — st.so.thuTu (xuất Excel / công thức) giữ nguyên.
        var dsGoc = dsSheet(), dsHien = dsGoc.filter(function (n) { return sheetNhap(n) && SHEET_NHAP_SL[n]; }).sort(function (a, b) { return (THU_TU_NHAP[a] || 99) - (THU_TU_NHAP[b] || 99) || dsGoc.indexOf(a) - dsGoc.indexOf(b); });
        // 12/12/2026 (chủ dự án «riêng bảng BM12, ẩn hết các sheet không thao tác được, nhập xong cho export đầy đủ các sheet theo biểu mẫu»):
        // + «tôi chỉ muốn mẫu này là mẫu nhập sản lượng (mở rộng) để người dùng có nhiều cách cập nhật sản lượng»:
        // thanh sheet chỉ còn sheet nhập sản lượng (SHEET_NHAP_SL); tiền công / báo cáo / sheet phụ vẫn tính trong sổ và có đủ trong file Export (xuat() ghi mọi sheet của mẫu + Tổng hợp).
        if (!dsHien.length) dsHien = dsGoc.slice();   // mẫu không khai ô nhập → giữ như cũ, không để sổ trống
        if (dsHien.indexOf(st.sheet) < 0) { st.sheet = dsHien[0]; st.chon = null; }
        t.innerHTML = dsHien.map(function (n) {
            var s = st.so.sh[n], an = (s.m.st && s.m.st !== "visible") || !SHEET_CHINH[n];
            var sua = sheetNhap(n);   // sheet có ô nhập / sửa được số liệu → đánh dấu bút
            var ngan = "";
            return ngan + "<button data-s='" + esc(n) + "' class='" + (n === st.sheet ? "on " : "") + (an ? "an " : "") + (n === TONG_HOP ? "moi " : "") + (sua ? "" : "xem") + "'" + (n === "Bang luong" ? " data-sb-cung='tc'" : n === "Nang suat" ? " data-sb-cung='bc'" : "") /* 10/12: dấu cùng dữ liệu */ + " title='" + esc(sua || "Chỉ xem — số tự tính, không nhập / sửa trên sheet này") + "'" + ">" + (sua ? "<i class='fa fa-pencil but'></i>" : "<i class='fa fa-lock but'></i>") + esc(tenSheet(n)) + "</button>";
        }).join("") + "<span class='b12-tab-ngan'></span><button data-xuatdu='1' title='Lưu các ô đang nhập rồi xuất file Excel đủ " + (dsGoc.length + (dsGoc.indexOf(TONG_HOP) < 0 ? 1 : 0)) + " sheet theo biểu mẫu (kể cả sheet chỉ xem đang ẩn trên màn)'><i class='fa fa-file-excel mr-1' aria-hidden='true'></i>Export đủ sheet theo mẫu</button>";
        if (window.sbCungGan) window.sbCungGan(t);   // 10/12/2026: nhãn TC / BC — cùng dữ liệu với tab Tổng hợp màn Chấm công sản lượng
        t.querySelectorAll("[data-s]").forEach(function (b) { b.onclick = function () { st.sheet = b.getAttribute("data-s"); st.chon = null; veTab(); ve(); }; });
        t.querySelector("[data-xuatdu]").onclick = xuat;
    }

    /* ---------- ô nhập ---------- */
    function trongVung(r, c, rgs) { for (var i = 0; i < rgs.length; i++) { var v = rgs[i].indexOf(":") > 0 ? rgs[i].split(":") : [rgs[i], rgs[i]], a = CT.diaChi(v[0]), b = CT.diaChi(v[1]); if (r >= a.r && r <= b.r && c >= a.c && c <= b.c) return true; } return false; }
    function batDau() { var v = st.so.o("BC Tong hop", 4, 8); return typeof v === "number" && v > 0 ? v : null; }
    // ô nhập → khoá lưu {S, D}; null nếu không nhập được (ô công thức + ô không cần sửa đều khoá)
    // 07/12: sheet thông tin — sổ chưa chốt (chưa chi) thì mọi ô số liệu sửa được ngay trên sheet như ô sản lượng (ô công thức: sửa tay, tô đỏ, xoá ô = về công thức)
    var SHEET_TT = { "Start": 1, "BC Tong hop": 1, "Bang luong": 1 };
    function khoaNhap(ten, r, c) { var kn = khoaNhap0(ten, r, c); return kn && !lyDoKhoa(ten, r, c) ? kn : null; }
    function coNguoi(k) { var t = st.so.sh.Start.o.get(CT.key(3 + k, 7)); return k >= 1 && k <= CT.SO_NS_TOI_DA && t !== undefined && t !== null && t !== ""; }
    function soNguoi() { var n = 0; for (var k = 1; k <= CT.SO_NS_TOI_DA; k++) if (coNguoi(k)) n = k; return n; }
    // lý do khoá ô trong vùng nhập của mẫu — chỉ mở chỗ thật sự cần sửa
    function lyDoKhoa(ten, r, c) {
        if (ten === "Start" && r >= 4 && r <= 103 && c >= 7 && c <= 12) {
            var k = r - 3;
            if (k > soNguoi() + 1) return "dòng trống — thêm người ở «Nhân sự dự án» (sổ tự cập nhật)";
            if (!coNguoi(k) && c !== 7) return "nhập họ tên trước";
            if ((c === 7 || c === 8) && st.ngoai.ns["G" + r]) return "họ tên / loại lấy từ hồ sơ nhân sự";
        }
        if (ten === "Start" && r >= 4 && r <= 26 && c === 2) {
            var tv = st.so.o("Start", r, 2), dm = ((st.keThuaDL || {}).CongViec || []);
            if (tv && dm.some(function (x) { return khoaViec(x.TenGoi) === khoaViec(tv); })) return "tên việc lấy từ danh mục Công việc";
        }
        if ((ten === "Nhap NS" || ten === "Nang suat") && r >= 36) {
            if (!coNguoi(Math.floor((r - 36) / 4) + 1)) return "dòng chưa có nhân sự trong Start";
            if (ten === "Nang suat") { var bd = batDau(), i = Math.floor((c - 4) / 4), tc = st.du && st.du.Thang; if (bd && tc && CT.isoCua(bd + i).slice(0, 7) !== tc.slice(0, 7)) return "ngày ngoài tháng của sổ"; }
        }
        if (ten === "Bang luong" && r >= 7 && r <= 106 && !coNguoi(r - 6)) return "dòng chưa có nhân sự";
        return null;
    }
    function khoaNhap0(ten, r, c) {
        if (ten === "Tra cuu" && r >= 7 && c >= 4) {   // sản lượng người × ngày của việc đang tra → sửa thẳng vào Nhap NS ngày đó
            var nTc = st.so.o("Tra cuu", 4, c), kTc = st.so.o("Tra cuu", r, 1), bdTc = batDau();
            if (typeof nTc !== "number" || !nTc || typeof kTc !== "number" || kTc < 1 || !bdTc || nTc < bdTc) return null;
            return { S: "Tra cuu", D: CT.colChu(c) + r, tc: { iso: CT.isoCua(nTc), k: kTc } };
        }
        if (st.so.laCongThuc(ten, r, c)) return SHEET_TT[ten] && !st.khoa ? { S: "DE:" + ten, D: CT.colChu(c) + r, de: 1 } : null;   // 07/12: sheet thông tin, sổ chưa chốt → sửa tay đè công thức (giữ công thức gốc)
        if (ten === "Nhap NS") {
            if (r === 32 && c === 6) return { S: "Nhap NS", D: "F32", ngay: 1 };
            if (r >= 36 && c >= 4 && c <= 7) { var n = st.so.o("Nhap NS", 32, 6); if (typeof n !== "number" || !n) return null; return { S: "NS:" + CT.isoCua(n), D: CT.colChu(c) + r }; }
            return null;
        }
        if (ten === "Nang suat") {
            var bd = batDau(); if (!bd || r < 36 || c < 4 || c > 3 + CT.SO_NGAY_TOI_DA * 4) return null;
            var i = Math.floor((c - 4) / 4); return { S: "NS:" + CT.isoCua(bd + i), D: CT.colChu(4 + (c - 4) % 4) + r };
        }
        var rgs = MAU.nhap[ten]; if (!rgs || !trongVung(r, c, rgs)) return null;
        return { S: ten, D: CT.colChu(c) + r };
    }

    /* ---------- vẽ sheet ---------- */
    // định dạng hiển thị như Excel (vi-VN): mục dương;âm;không;chữ — kế toán «-» cho 0, (x) cho số âm; ngày theo mẫu ô
    var THANG3 = ["Th1", "Th2", "Th3", "Th4", "Th5", "Th6", "Th7", "Th8", "Th9", "Th10", "Th11", "Th12"];   // 07/12: tên tháng tiếng Việt
    function tachMuc(nf) { var a = [], cur = "", q = false; for (var i = 0; i < nf.length; i++) { var ch = nf[i]; if (ch === '"') q = !q; if (ch === ";" && !q) { a.push(cur); cur = ""; } else cur += ch; } a.push(cur); return a; }
    function chanCoDinh() { var ft = document.querySelector(".main-footer"), cs = ft && getComputedStyle(ft); return (ft && cs.display !== "none" && cs.position === "fixed") ? ft.offsetHeight : 0; }
    function dinhNgay(v, nf) {
        var d = CT.ngayTu(v), p2 = function (x) { return ("0" + x).slice(-2); };
        if (nf === "mm-dd-yy" || nf === "m/d/yyyy" || nf === "d/m/yyyy") return p2(d.getUTCDate()) + "/" + p2(d.getUTCMonth() + 1) + "/" + d.getUTCFullYear();
        var f = nf.replace(/^\[[^\]]*\]|^B\d/g, "").replace(/\\/g, "").replace(/"([^"]*)"/g, "$1");
        // 07/12: ngày kiểu tiếng Việt — định dạng tên tháng Excel (d-mmm «9-Jan», mmm-yy…) hiện dd/mm[/yyyy], không chữ tháng tiếng Anh
        if (!/[hs]/i.test(f)) f = f.replace(/([dmy]+)[.\-](?=[dmy])/gi, "$1/");   // 07/12: dd.mm.yyyy / d-m → dd/mm/yyyy (kiểu Việt Nam)
        if (/mmm/i.test(f) && /d/i.test(f)) return p2(d.getUTCDate()) + "/" + p2(d.getUTCMonth() + 1) + (/y/i.test(f) ? "/" + d.getUTCFullYear() : "");
        return f.replace(/yyyy|yy|mmmm|mmm|mm|m|dd|d|hh|h|ss/gi, function (t) {
            switch (t.toLowerCase()) {
                case "yyyy": return d.getUTCFullYear(); case "yy": return String(d.getUTCFullYear()).slice(-2);
                case "mmmm": case "mmm": return THANG3[d.getUTCMonth()]; case "mm": return p2(d.getUTCMonth() + 1); case "m": return d.getUTCMonth() + 1;
                case "dd": return p2(d.getUTCDate()); case "d": return d.getUTCDate(); default: return "00";
            }
        });
    }
    function hienThi(v, sty, fmt) {
        if (v === null || v === undefined || v === "") return "";
        if (CT.laLoi(v)) return v.e;
        if (typeof v === "boolean") return v ? "TRUE" : "FALSE";
        if (typeof v !== "number") return String(v).replace(/\s+$/, "");
        var nf = fmt || (sty && sty.nf) || "";
        if (!nf) { var ax = Math.abs(v); return (+v).toLocaleString("vi-VN", { maximumFractionDigits: ax >= 1000 ? 0 : ax >= 1 ? 2 : 4, useGrouping: ax >= 10000 }); }   // 07/12 General thông minh: số lớn phân nhóm nghìn, bỏ đuôi sai số (0,30000000004 → 0,3)
        var muc = tachMuc(nf), m0 = v > 0 || muc.length === 1 ? muc[0] : v < 0 ? (muc[1] !== undefined ? muc[1] : muc[0]) : (muc[2] !== undefined ? muc[2] : muc[0]);
        var bo = m0.replace(/"[^"]*"/g, "");
        if (/[dy]/i.test(bo) && !/[#0]/.test(bo)) return dinhNgay(v, m0);
        if (v === 0 && muc.length > 2) { if (!/[#0]/.test(bo)) { var lit = /"([^"]*)"/.exec(m0); return lit ? lit[1] : ""; } }
        var le = (bo.split(".")[1] || ""), tMin = le.replace(/[^0]/g, "").length, tp = le.replace(/[^0#]/g, "").length;   // 0 bắt buộc, # tuỳ chọn
        if (/%/.test(bo)) return (v < 0 && muc.length === 1 ? "-" : "") + Math.abs(v * 100).toLocaleString("vi-VN", { minimumFractionDigits: tMin, maximumFractionDigits: tp }) + "%";
        var nhom = /#,#|,0/.test(bo), x = Math.abs(v), t = x.toLocaleString("vi-VN", { minimumFractionDigits: tMin, maximumFractionDigits: tp, useGrouping: nhom });
        if (v < 0) return /\\\(|\(/.test(m0) && muc.length > 1 ? "(" + t + ")" : "-" + t;
        return t;
    }
    function anHang(ten) {   // ẩn dòng của nhân sự chưa dùng (mẫu có sẵn 100 dòng) — như macro «thu gọn»
        var n = Math.max(soNhanSu(), 1), an = {};
        var kh = { "Nhap NS": [36, 4], "Nang suat": [36, 4], "CP NC chi tiet": [9, 4], "CP NC chi tiet CN": [9, 4], "Tra cuu 4": [9, 4], "% NS": [7, 1], "Bang luong": [7, 1], "Tra cuu": [7, 1] }[ten];
        if (kh) for (var k = n + 1; k <= CT.SO_NS_TOI_DA; k++) for (var j = 0; j < kh[1]; j++) an[kh[0] + (k - 1) * kh[1] + j] = 1;
        if (ten === "Start") for (var r = Math.max(27, 4 + n + 2); r <= 103; r++) an[r] = 1;
        return an;
    }
    // 07/12: «có dữ liệu» = số khác 0 hoặc chữ thật (không tính "-", "%", "CV1"…, TRUE/FALSE, lỗi)
    function coNghia(v) {
        if (v === null || v === undefined || v === "" || typeof v === "boolean") return false;
        if (typeof v === "number") return v !== 0; if (CT.laLoi(v)) return false;
        var t = String(v).trim(); return !!t && !/^[\s%\-–—.,:;0]*$/.test(t) && !/^CV[1-4]$/.test(t);
    }
    // dòng không có dữ liệu → ẩn (dòng nhập trống giữ 2 dòng đầu mỗi đoạn để nhập tiếp); cột không có gì và không nhập → ẩn
    function gonSheet(ten, m, an, hr, hc, mc, gop, anO) {
        var kq = { r: {}, c: {} }; if (/^(Log|Huong dan)$/.test(ten)) return kq; var chiCot = ten === "Bieu do";   // 07/12: Biểu đồ chỉ bỏ cột trống (vùng đặt hình biểu đồ của file Excel), giữ dòng
        var mr = st.so.sh[ten].mr, dl = m.dl || [], chay = 0, neo = {}, trongKhoi = {}, coCot = {}, nhapCot = {};
        Object.keys(gop).forEach(function (k) { var g = gop[k]; if (g[0] > 1) { var r0 = Math.floor(k / CT.CMAX); trongKhoi[r0] = 1; for (var x = r0 + 1; x < r0 + g[0]; x++) { neo[x] = r0; trongKhoi[x] = 1; } } });
        var giu = st.chon && st.chon.sh === ten ? st.chon.r : 0;
        for (var r = 1; r <= mr; r++) {
            if (an[r] || hr[r]) continue;
            var vung = null; dl.forEach(function (x) { if (r >= x[0] && r <= x[1]) vung = x; });
            var c1 = vung ? CT.colNum(vung[2]) : 1, c2 = vung ? CT.colNum(vung[3]) : mc, co = false, nhap = false;
            for (var c = 1; c <= mc; c++) {
                if (hc[c]) continue;
                var knG = khoaNhap(ten, r, c); if (knG && !knG.de) { nhap = true; nhapCot[c] = 1; }   // ô công thức sửa tay được không tính là cột / dòng nhập
                if (anO[CT.colChu(c) + r]) continue;
                var v = st.so.o(ten, r, c), nghia = coNghia(v) || (typeof v === "string" && /^CV[1-4]$/.test(v) && /^(Nhap NS|Nang suat)$/.test(ten) && !!nhanCV(ten, r));
                if (nghia) coCot[c] = 1;
                if (co || c < c1 || c > c2 || (c === 1 && typeof v === "number" && !vung)) continue;   // cột STT không tính là dữ liệu
                if (nghia) co = true;
            }
            if (co || r === giu || chiCot) { chay = 0; continue; }
            if (nhap && !vung && !trongKhoi[r] && st.hienTrong) { chay++; if (chay <= 2) continue; }   // 07/12: mặc định bỏ hẳn dòng không dữ liệu; menu ⋯ bật «hiện dòng trống» để nhập thêm
            kq.r[r] = 1;
        }
        Object.keys(neo).forEach(function (x) { if (!kq.r[x] && !an[x] && !hr[x] && kq.r[neo[x]]) delete kq.r[neo[x]]; });   // ô gộp: giữ dòng đầu khi còn dòng con
        for (var c3 = 1; c3 <= mc; c3++) if (!hc[c3] && !coCot[c3] && !nhapCot[c3]) kq.c[c3] = 1;
        return kq;
    }
    function ve() {
        if (!st || !st.so) return;
        var ten = st.sheet, s = st.so.sh[ten], m = s.m, than = st.el.querySelector(".b12-than");
        if (ten === "Log") return veLog();
        var t0 = performance.now(), an = anHang(ten), hr = {}; (m.hr || []).forEach(function (r) { hr[r] = 1; });
        var hc = {}; (m.hc || []).forEach(function (c) { hc[CT.colNum(c)] = 1; });
        var mr = s.mr, mc = Math.min(s.mc, ten === "Nang suat" ? 4 + CT.SO_NGAY_TOI_DA * 4 + 6 : s.mc);
        // ô gộp
        var gop = {}, bo = {};
        (m.mg || []).forEach(function (g) { var p = g.split(":"), a = CT.diaChi(p[0]), b = CT.diaChi(p[1]); gop[CT.key(a.r, a.c)] = [b.r - a.r + 1, b.c - a.c + 1]; for (var r = a.r; r <= b.r; r++) for (var c = a.c; c <= b.c; c++) if (r !== a.r || c !== a.c) bo[CT.key(r, c)] = 1; });
        var anO = {}; (m.an || []).forEach(function (a) { anO[a] = 1; });
        var gon = gonSheet(ten, m, an, hr, hc, mc, gop, anO);   // 07/12: ẩn dòng không có dữ liệu + cột dư
        Object.keys(gon.r).forEach(function (r) { an[r] = 1; }); Object.keys(gon.c).forEach(function (c) { hc[c] = 1; });
        var hienHang = function (r) { return !an[r] && !hr[r]; };
        // ô gộp có ô đầu nằm ở cột ẩn (vd «Tra cuu» C2:G2, cột C ẩn): hiện nội dung ở cột hiện đầu tiên của vùng
        var nguon = {};
        Object.keys(gop).forEach(function (k0) {
            var r0 = Math.floor(k0 / CT.CMAX), c0 = k0 % CT.CMAX; if (!hc[c0]) return;
            var g0 = gop[k0], cv = 0; for (var x0 = c0 + 1; x0 < c0 + g0[1]; x0++) if (!hc[x0]) { cv = x0; break; }
            if (!cv) return;
            var kv = CT.key(r0, cv); gop[kv] = [g0[0], g0[1] - (cv - c0)]; delete bo[kv]; nguon[kv] = c0;
        });
        var cols = [], tongW = 38, coRieng = coSheet(ten), rongC = {}, canC = {};   // 07/12: cỡ dòng / cột người dùng kéo chỉnh (như Excel)
        for (var c = 1; c <= mc; c++) { if (hc[c]) continue; var w = Math.round(((m.cw || {})[CT.colChu(c)] || 8.43) * 7.6 + 6); if (c === 3 && (ten === "Nhap NS" || ten === "Nang suat") && st.keThuaDL && (st.keThuaDL.NhanSu || []).length) w = Math.max(w, 150); if (coRieng.c[c]) w = coRieng.c[c]; rongC[c] = w; cols.push(""); tongW += w; }
        var h = [""];   // đầu bảng + colgroup dựng sau vòng dòng (cột số tự nới cho vừa)
        h.push("</colgroup><thead><tr><th class='h'></th>");
        for (c = 1; c <= mc; c++) if (!hc[c]) h.push("<th data-c='" + c + "'>" + CT.colChu(c) + "<span class='b12-kr' title='Kéo để chỉnh chiều rộng cột · nhấp đúp: về mặc định'></span></th>");
        h.push("</tr></thead><tbody>");
        var dau = {}; (m.dau || []).forEach(function (r) { dau[r] = 1; }); var tong = {}; (m.tong || []).forEach(function (r) { tong[r] = 1; });
        for (var r = 1; r <= mr; r++) {
            if (an[r] || hr[r]) continue;
            var rh = (m.rh || {})[r], cao = coRieng.r[r] || (rh ? Math.max(18, Math.round(rh * 4 / 3)) : 22);
            var dongTong = false;   // dòng tổng: có nhãn «Tổng / Cộng» trong dòng → số liệu in đậm
            for (var c3 = 1; c3 <= Math.min(mc, 12) && !dongTong; c3++) { var t3 = st.so.o(ten, r, c3); if (typeof t3 === "string" && /^\s*(tổng|cộng|tong cong)/i.test(t3)) dongTong = true; }
            h.push("<tr data-r='" + r + "' style='height:" + cao + "px'><th class='h'>" + r + "<span class='b12-kd' title='Kéo để chỉnh chiều cao dòng · nhấp đúp: về mặc định'></span></th>");
            var tran = {};   // 07/12: ô bị chữ dài bên trái «tràn» qua (gộp hiển thị như Excel)
            for (c = 1; c <= mc; c++) {
                var k = CT.key(r, c); if (bo[k] || hc[c] || tran[c]) continue;
                var cN = nguon[k] || c, cl = m.c[CT.colChu(cN) + r], sty = cl ? MAU.st[cl[1]] : null, v = st.so.o(ten, r, cN);
                var kn = khoaNhap(ten, r, cN), chs = [], g = gop[k];
                if (g) {   // phạm vi gộp chỉ đếm hàng / cột đang hiện
                    var gr = 0, gc = 0, x2; for (x2 = r; x2 < r + g[0]; x2++) if (hienHang(x2)) gr++; for (x2 = c; x2 < c + g[1]; x2++) if (!hc[x2]) gc++;
                    g = [Math.max(1, gr), Math.max(1, gc), g[1]];
                }
                if (sty) { if (sty.b) chs.push("b"); if (sty.i) chs.push("i"); if (sty.w) chs.push("w"); if (sty.h === "c") chs.push("c"); else if (sty.h === "r") chs.push("r"); else if (sty.h === "l") chs.push("l"); if (sty.bg && !kn) chs.push("dau"); }
                if (dau[r] || tong[r]) chs.push("b", "dau");
                if (g && g[2] >= 8) chs.push("rong");   // tiêu đề gộp rất rộng: căn trái để thấy ngay (Excel căn giữa cả vùng)
                var coChu = sty && sty.sz && sty.sz > 11 ? " style='font-size:" + Math.min(18, Math.round(sty.sz * 1.2)) + "px'" : "";
                if (sty && sty.v === "t") chs.push("b12vt");
                // canh lề số: số canh phải (như bảng tài chính), trừ cột STT / ô ngày / tiêu đề
                if (typeof v === "number" && !dau[r] && !tong[r]) {
                    var laNgayO2 = sty && sty.nf && /[dy]/i.test(sty.nf.replace(/"[^"]*"/g, "")) && !/[#0]/.test(sty.nf.replace(/"[^"]*"/g, ""));
                    var laStt = c === 1 || (sty && sty.b && sty.bg);
                    chs = chs.filter(function (x) { return x !== "c" && x !== "l" && x !== "r"; });
                    chs.push(laNgayO2 || laStt ? "c" : "r", "so");
                }
                if (typeof v === "string" && !dau[r] && !tong[r] && !(sty && (sty.bg || sty.w)) && !(g && (g[0] > 1 || g[2] > 1)) && ten !== "Huong dan") {   // 07/12: canh lề đồng nhất — chữ thường canh trái, «-» / «–» canh phải như số
                    var dash = /^\s*[-–—]\s*$/.test(v);
                    chs = chs.filter(function (x) { return x !== "c" && x !== "l" && x !== "r"; }); chs.push(dash ? "r" : "l"); if (dash) chs.push("so", "khong");
                }
                if (typeof v === "number" && (dongTong || laTongCot(ten, r, c))) chs.push("b", "tong");
                if (typeof v === "number" && v < 0) chs.push("am"); if (CT.laLoi(v)) chs.push("loi");
                if (kn) { chs.push("nhap"); var sk = kn.S + "!" + kn.D; if (st.sua[sk]) chs.push("sua"); if (st.cho[sk] !== undefined) chs.push("sua"); if (kn.de) chs.push(st.so.laDe(ten, r, cN) ? "de" : "ctde"); }
                // 12/12/2026 (test nhập liệu): tổng giờ một người một ngày (4 dòng việc / người, cả OT) > 24 → tô vàng, VẪN lưu — như Nhập nhanh / Sản lượng theo tổ (chủ dự án 07/12: «chỉ đánh dấu để quản lý nhận biết»)
                var vuot24 = 0;
                if (kn && typeof v === "number" && v > 0 && r >= 36 && ((ten === "Nhap NS" && cN === 4) || (ten === "Nang suat" && cN >= 4 && (cN - 4) % 4 === 0))) {
                    for (var r24 = 36 + Math.floor((r - 36) / 4) * 4, e24 = r24 + 4; r24 < e24; r24++) { var x24 = st.so.o(ten, r24, cN); if (typeof x24 === "number") vuot24 += x24; }
                    if (vuot24 > 24) chs.push("vuot24"); else vuot24 = 0;
                }
                var txt = anO[CT.colChu(cN) + r] ? "" : hienThi(v, sty, m.fmt && m.fmt[CT.colChu(c)]);
                if (v === 0 && !kn && txt !== "" && st.so.laCongThuc(ten, r, cN)) { txt = "–"; chs.push("khong"); if (c !== 1) { chs = chs.filter(function (x) { return x !== "c" && x !== "l"; }); chs.push("r"); } }   // 07/12: ô công thức = 0 → «–» mờ (kiểu kế toán), bảng đỡ rối số 0
                if (typeof v === "number" && txt && !g && !coRieng.c[c]) { var can = Math.ceil(txt.length * 6.9 + (chs.indexOf("b") >= 0 ? 16 : 12)); if (can > (canC[c] || 0)) canC[c] = Math.min(can, 260); }   // số không bao giờ bị cắt / «###»
                if (!kn && !dau[r] && !tong[r] && !(sty && sty.bg) && (txt !== "" ? (typeof v === "number" || st.so.laCongThuc(ten, r, cN) || khoaNhap0(ten, r, cN)) : (sheetNhap(ten) && sty && sty.bd))) chs.push("kn0");   // 10/12 (chủ dự án «ô nào không nhập thì cho sọc ô»): cả ô số tự tính + ô trống trong bảng của sheet nhập liệu
                else if (!kn && typeof v === "string" && txt && txt.length <= 70 && ten !== "Huong dan" && !st.so.laCongThuc(ten, r, cN) && !khoaNhap0(ten, r, cN)) chs.push("nhan");   // 07/12: ô tiêu đề / nhãn cố định của mẫu → chữ đậm   // 07/12: ô không cho nhập → nền lưới
                if (txt && ((ten === "Start" && cN === 8 && r >= 4 && r <= 103) || (ten === "Bang luong" && cN === 3 && r >= 7 && r <= 106) || (ten === TONG_HOP && cN === 3 && st.thH && r > st.thH && r <= st.thH + CT.SO_NS_TOI_DA))) txt = loaiHien(ten === "Start" ? r : ten === TONG_HOP ? r - st.thH + 3 : r - 3, txt);   // 07/12: loại lao động theo hồ sơ tổ chức
                if (c === 3 && r >= 36 && (ten === "Nhap NS" || ten === "Nang suat") && /^CV[1-4]$/.test(txt)) { var vc = nhanCV(ten, r); if (vc) { txt = vc; chs.push("cvten"); } }
                if (!g && !kn && typeof v === "string" && txt.length > 3 && !(sty && sty.w) && !(sty && (sty.h === "r" || sty.h === "c"))) {   // chữ dài hơn ô → gộp sang các ô trống liền phải cùng dòng (Excel cho chữ tràn, sổ cắt «…»)
                    var canW = txt.length * 7.4 + 12, coW = rongC[c] || 60, cx = c + 1, them = 0;
                    while (coW < canW && cx <= mc) {
                        if (hc[cx]) { cx++; continue; }
                        var kx = CT.key(r, cx), vx = st.so.o(ten, r, cx);
                        if (bo[kx] || gop[kx] || (vx !== null && vx !== undefined && vx !== "") || khoaNhap(ten, r, cx)) break;
                        tran[cx] = 1; coW += rongC[cx] || 60; them++; cx++;
                    }
                    if (them) { var gcx = 1; for (var x3 = c + 1; x3 < cx; x3++) if (!hc[x3]) gcx++; g = [1, gcx, gcx]; chs.push("tran"); }
                }
                if (txt === "" && !kn && !(sty && sty.bd) && !dau[r] && !tong[r] && ten !== TONG_HOP) chs.push("kv");   // 07/12: chỉ kẻ lưới vùng có số liệu (theo viền của mẫu) — ô trống ngoài bảng không kẻ
                h.push("<td data-c='" + cN + "'" + (g ? " rowspan='" + g[0] + "' colspan='" + g[1] + "'" : "") + (chs.length ? " class='" + chs.join(" ") + "'" : "") + coChu + (vuot24 ? " title='Tổng giờ trong ngày " + so2(vuot24) + " giờ — vượt 24 giờ (vẫn tính và lưu, chỉ đánh dấu để quản lý kiểm tra)'" : txt.length > 12 ? " title='" + esc(txt) + "'" : "") + ">" + (sty && sty.w ? "<div class='wr' style='max-height:" + ((g ? g[0] : 1) * cao - 4) + "px'>" + esc(txt) + "</div>" : esc(txt)) + "</td>");
            }
            h.push("</tr>");
        }
        h.push("</tbody></table>");
        Object.keys(canC).forEach(function (c4) { if (rongC[c4] && canC[c4] > rongC[c4]) { tongW += canC[c4] - rongC[c4]; rongC[c4] = canC[c4]; } });
        h[0] = "<table class='b12-t' tabindex='0' style='width:" + tongW + "px'><colgroup><col style='width:38px'>" + Object.keys(rongC).map(function (c4) { return "<col data-c='" + c4 + "' style='width:" + rongC[c4] + "px'>"; }).join("");
        var cuon = than.scrollTop, cuonX = than.scrollLeft;
        than.innerHTML = (ten === "Bieu do" ? bieuDo() : "") + h.join("") + (ten === TONG_HOP ? luongNV() : "");
        than.scrollTop = cuon; than.scrollLeft = cuonX;
        var tb = than.querySelector("table");
        gopTieuDe(tb);
        vungDL(tb);
        vienVung(tb);
        coDinh(tb, m, ten);
        batCot(than, tb);
        tb.addEventListener("pointerdown", function (e) { keoCo(e, tb, ten); });
        tb.addEventListener("dblclick", function (e) { var k = e.target.closest(".b12-kr, .b12-kd"); if (!k) return; e.stopPropagation(); var cs = coSheet(ten), th = k.parentNode; if (k.classList.contains("b12-kr")) delete cs.c[th.getAttribute("data-c")]; else delete cs.r[th.parentNode.getAttribute("data-r")]; luuCo(ten, cs); ve(); }, true);
        tb.addEventListener("mousedown", function (e) { var td = e.target.closest("td"); if (td && e.button === 0) chonO(td); });
        tb.addEventListener("dblclick", function (e) { var td = e.target.closest("td"); if (td) suaO(td); });
        tb.addEventListener("contextmenu", function (e) { var td = e.target.closest("td"); if (!td) return; e.preventDefault(); chonO(td); menuO(e, td); });
        var cb = st.so.canhBao || [], tt = st.el.querySelector(".b12-ct .tt");
        tt.innerHTML = (st.khoa ? "<b>🔒 Sổ đã chốt</b> · " : "") + (cb.length ? "<span class='b12-loi'>" + esc(cb[0]) + "</span> · " : "") + (Object.keys(st.cho).length ? "<b>" + Object.keys(st.cho).length + " ô chưa lưu</b> · " : "") + Math.round(performance.now() - t0) + " ms";
        if (st.chon && st.chon.sh === ten) { var td0 = tb.querySelector("tr[data-r='" + st.chon.r + "'] td[data-c='" + st.chon.c + "']"); if (td0) chonO(td0); }
    }
    // 07/12: viền chỉ trong vùng có số liệu — gom các dòng liền nhau có dữ liệu thành khối, khối kéo từ cột dữ liệu đầu tới cột cuối;
    //       ô trống ngoài khối (dòng trống, lề trái/phải, vùng gộp trống) không kẻ viền dù mẫu Excel có viền
    // 07/12: tiêu đề bảng (ô gộp / chữ lớn ở 3 dòng đầu, bên phải toàn ô trống) → gộp lấp đầy tới hết bề rộng bảng
    function gopTieuDe(tb) {
        var docTren = false;   // dòng trên có ô gộp dọc → không gộp ngang dòng dưới (tránh chồng ô)
        [].slice.call(tb.tBodies[0].rows, 0, 3).forEach(function (tr) {
            var coDoc = [].some.call(tr.cells, function (x) { return x.rowSpan > 1; }), bo = docTren; docTren = docTren || coDoc; if (bo) return;
            var tds = [].filter.call(tr.cells, function (x) { return x.tagName === "TD"; });
            tds.forEach(function (td) {   // tiêu đề = chữ IN HOA dài (BẢNG THỐNG KÊ…, TỔNG HỢP…) → nuốt các ô trống liền phải tới ô có dữ liệu kế tiếp
                var t = td.textContent.trim(); if (!td.isConnected || t.length < 6 || t !== t.toLocaleUpperCase("vi") || !/[A-ZÀ-Ỹ]{3}/.test(t) || td.classList.contains("nhap")) return;
                var them = 0, x = td.nextElementSibling;
                while (x && x.tagName === "TD" && x.rowSpan === 1 && !x.classList.contains("nhap") && x.textContent.trim() === "") { var y = x.nextElementSibling; them += x.colSpan || 1; x.remove(); x = y; }
                if (them) { td.colSpan = (td.colSpan || 1) + them; td.classList.add("tdgop"); }
            });
        });
    }
    function vungDL(tb) {
        var rows = tb.tBodies[0].rows, chiem = [], o = [], i, x;
        for (i = 0; i < rows.length; i++) {
            chiem[i] = chiem[i] || {}; var vt = 0, ds = [];
            [].forEach.call(rows[i].cells, function (td) {
                if (td.tagName !== "TD") return;
                while (chiem[i][vt]) vt++;
                var cs = td.colSpan || 1, rs = td.rowSpan || 1;
                for (var a = 0; a < rs; a++) { chiem[i + a] = chiem[i + a] || {}; for (var b = 0; b < cs; b++) chiem[i + a][vt + b] = 1; }
                ds.push({ td: td, x: vt, x2: vt + cs - 1, dl: td.textContent.trim() !== "" || td.classList.contains("nhap") });
                vt += cs;
            });
            o[i] = ds;
        }
        var ext = [], dau = -1, mn = 1e9, mx = -1;
        function dong(den) { for (var j = dau; j < den; j++) ext[j] = [mn, mx]; dau = -1; mn = 1e9; mx = -1; }
        for (i = 0; i <= rows.length; i++) {
            var co = i < rows.length && o[i].some(function (c) { return c.dl; });
            if (co) { if (dau < 0) dau = i; o[i].forEach(function (c) { if (c.dl) { if (c.x < mn) mn = c.x; if (c.x2 > mx) mx = c.x2; } }); }
            else if (dau >= 0) dong(i);
        }
        for (i = 0; i < rows.length; i++) o[i].forEach(function (c) {
            if (c.dl || c.td.classList.contains("kv")) return;
            var e = ext[i]; if (!e || c.x2 < e[0] || c.x > e[1]) c.td.classList.add("kv");
        });
    }
    // 07/12: ô có số liệu cạnh ô không kẻ (kv) → tự kẻ mép trên / trái để vùng số liệu luôn khép kín
    function vienVung(tb) {
        var truoc = {};
        [].forEach.call(tb.tBodies[0].rows, function (tr) {
            var nay = {}, trai = null;
            [].forEach.call(tr.cells, function (td) {
                if (td.tagName !== "TD") { trai = null; return; }
                var c = +td.getAttribute("data-c"), kv = td.classList.contains("kv");
                for (var x = 0; x < td.colSpan; x++) nay[c + x] = kv ? 1 : 2;
                if (!kv) { if (truoc[c] === 1) td.classList.add("vtr"); if (trai === true) td.classList.add("vtt"); }
                trai = kv;
            });
            Object.keys(truoc).forEach(function (k) { if (!(k in nay)) nay[k] = truoc[k]; });   // ô gộp dọc: giữ trạng thái dòng trên
            truoc = nay;
        });
    }
    // 07/12: cuộn ngang dừng đúng mép cột như Excel — cột ngay sau vùng cố định luôn hiện trọn, không còn «cột dư» cắt dở
    function batCot(than, tb) {
        if (than._batCot) than.removeEventListener("scroll", than._batCot);
        var hen = 0, bat = function () {
            clearTimeout(hen); hen = setTimeout(function () {
                if (!tb.isConnected || st.el.classList.contains("b12-keo-c")) return;
                var x = than.scrollLeft, toiDa = than.scrollWidth - than.clientWidth; if (x <= 0) return;
                var ths = tb.tHead.rows[0].cells, coDinhW = 0, moc = [];
                [].forEach.call(ths, function (th, i) { if (i === 0 || th.style.left) coDinhW += th.offsetWidth; });   // cột dính: offsetLeft đổi theo cuộn → cộng bề rộng
                [].forEach.call(ths, function (th, i) { if (i > 0 && !th.style.left) moc.push(th.offsetLeft - coDinhW); });
                moc = moc.filter(function (m) { return m <= toiDa + 1; });   // cuộn hết bên phải: lùi về mép cột gần nhất (không để cột cắt dở sát cột cố định)
                var tot = moc.reduce(function (a, b) { return Math.abs(b - x) < Math.abs(a - x) ? b : a; }, 0);
                if (Math.abs(tot - x) > 1) than.scrollTo({ left: Math.max(0, tot), behavior: "smooth" });
            }, 140);
        };
        than._batCot = bat; than.addEventListener("scroll", bat, { passive: true });
    }
    // 07/12: kéo chỉnh chiều cao dòng / chiều rộng cột như Excel — cỡ nhớ theo sheet trên máy người dùng (chỉ hiển thị, không đổi dữ liệu / file xuất)
    var CO_KHOA = "sb.b12.co";
    function coTatCa() { try { return JSON.parse(localStorage.getItem(CO_KHOA) || "{}") || {}; } catch (z) { return {}; } }
    function coSheet(ten) { var a = coTatCa()[ten] || {}; return { c: a.c || {}, r: a.r || {} }; }
    function luuCo(ten, cs) { var a = coTatCa(); if (cs && (Object.keys(cs.c).length || Object.keys(cs.r).length)) a[ten] = cs; else delete a[ten]; try { localStorage.setItem(CO_KHOA, JSON.stringify(a)); } catch (z) { } }
    function keoCo(e, tb, ten) {
        var k = e.target.closest(".b12-kr, .b12-kd"); if (!k || e.button > 0) return;
        e.preventDefault(); e.stopPropagation();
        var laCot = k.classList.contains("b12-kr"), th = k.parentNode, x0 = e.clientX, y0 = e.clientY, col, tr, w0, h0, tw0 = tb.offsetWidth, moi;
        if (laCot) { col = tb.querySelector("colgroup col[data-c='" + th.getAttribute("data-c") + "']"); w0 = col.getBoundingClientRect().width || parseInt(col.style.width) || 60; }
        else { tr = th.parentNode; h0 = tr.getBoundingClientRect().height; }
        st.el.classList.add(laCot ? "b12-keo-c" : "b12-keo-r"); k.classList.add("on");
        try { k.setPointerCapture(e.pointerId); } catch (z) { }
        var di = function (ev) {
            if (laCot) { moi = Math.max(24, Math.min(900, Math.round(w0 + ev.clientX - x0))); col.style.width = moi + "px"; tb.style.width = (tw0 + moi - w0) + "px"; }
            else { moi = Math.max(18, Math.min(400, Math.round(h0 + ev.clientY - y0))); tr.style.height = moi + "px"; }
            k.title = (laCot ? "Rộng " : "Cao ") + moi + " px";
        };
        var tha = function () {
            k.removeEventListener("pointermove", di); k.removeEventListener("pointerup", tha); k.removeEventListener("pointercancel", tha);
            st.el.classList.remove("b12-keo-c", "b12-keo-r"); k.classList.remove("on");
            if (moi === undefined) return;
            var cs = coSheet(ten); if (laCot) cs.c[th.getAttribute("data-c")] = moi; else cs.r[tr.getAttribute("data-r")] = moi;
            luuCo(ten, cs); ve();   // vẽ lại để cột / dòng cố định tính lại vị trí
        };
        k.addEventListener("pointermove", di); k.addEventListener("pointerup", tha); k.addEventListener("pointercancel", tha);
    }
    // ô cộng dồn cả cột: =SUM(X7:X107) / SUBTOTAL(9,…) trên vùng dọc ≥ 3 hàng → số tổng
    function laTongCot(ten, r, c) {
        if (!st.so.laCongThuc(ten, r, c)) return false;
        var f = st.so.congThuc(ten, r, c) || "", m2 = /^=\s*(SUM|SUBTOTAL\(9,)\(?\s*\$?([A-Z]{1,3})\$?(\d+):\$?([A-Z]{1,3})\$?(\d+)\)\s*$/i.exec(f);
        return !!(m2 && m2[2] === m2[4] && Math.abs(+m2[5] - +m2[3]) >= 2);
    }
    // cố định hàng / cột như Freeze Panes của mẫu (giới hạn để không chiếm quá nửa màn hình)
    function coDinh(tb, m, ten) {
        var fz = m.fz && CT.diaChi(m.fz); if (!fz) return;
        var than = tb.parentNode, hep = than.clientWidth < 768, gioiH = than.clientHeight * (hep ? 0.28 : 0.45), gioiW = than.clientWidth * (hep ? 0.4 : 0.5);   // màn hẹp: cố định ít hơn để còn chỗ cuộn
        var top = tb.tHead.offsetHeight, rows = tb.tBodies[0].rows, chon = [], cao = 0;
        // 07/12: chỉ cố định các dòng sát bảng (tiêu đề cột) vừa khung — không cố định nửa chừng gây che nội dung
        for (var i = 0; i < rows.length && +rows[i].getAttribute("data-r") < fz.r; i++);
        for (var j = i - 1; j >= 0; j--) { if (top + cao + rows[j].offsetHeight > gioiH) break; cao += rows[j].offsetHeight; chon.unshift(rows[j]); }
        chon.forEach(function (row) {
            [].forEach.call(row.cells, function (c) { c.style.position = "sticky"; c.style.top = top + "px"; c.style.zIndex = c.classList.contains("h") ? 3 : 2; c.classList.add("dinh"); });
            top += row.offsetHeight;
        });
        var left = 38, lefts = {}, cuoi = 0;
        [].some.call(tb.querySelectorAll("colgroup col[data-c]"), function (col) { var c = +col.getAttribute("data-c"); if (c >= fz.c) return true; var w = parseInt(col.style.width) || 0; if (left + w > gioiW) return true; lefts[c] = left; left += w; cuoi = c; return false; });
        [].forEach.call(tb.tHead.rows[0].querySelectorAll("th[data-c]"), function (th) { var c = +th.getAttribute("data-c"); if (lefts[c] !== undefined) { th.style.left = lefts[c] + "px"; th.style.zIndex = 5; } });
        [].forEach.call(tb.querySelectorAll("tbody td[data-c]"), function (td) {
            var c = +td.getAttribute("data-c"); if (lefts[c] === undefined || (td.colSpan > 1 && c + td.colSpan - 1 > cuoi)) return;
            td.style.position = "sticky"; td.style.left = lefts[c] + "px"; td.style.zIndex = td.classList.contains("dinh") ? 4 : 1; td.classList.add("dinh");
        });
    }
    /* 07/12 (chủ dự án «chi phí nội suy lương của nhân viên công ty tham gia, cho xem cách tính để minh bạch»):
       khung dưới sheet Tổng hợp — số lấy từ CHÍNH nguồn Lương → chi phí dự án (/Luong/TncnApi/cpda-ds, lệnh CT = sp_DUAN_LuongDuAn_GhiNhan chỉ tính, không ghi),
       lọc đúng dự án + tháng của sổ. Không có quyền xem lương (máy chủ từ chối) → không hiện. Bỏ dòng «Chỉnh lý gắn dự án» (thời vụ đã tính ở Bảng tiền công của sổ). */
    var LNV_NGUON = { BANGLUONG: "Bảng lương", KHOAN: "Lương khoán", UOCTINH: "Ước tính (nội suy)", TAMUNG_DA: "Tạm ứng dự án (N)", KHOAN_DUAN: "Khoán gắn dự án", KHONG_CO: "Chưa có lương" };
    var LNV_TT = { UOCTINH: ["Ước tính", "Tháng chưa có bảng lương: giờ × đơn giá giờ tháng gần nhất — số sẽ thay bằng bảng lương thật khi có."], TAMTINH: ["Tạm tính", "Đã có bảng lương nhưng chưa chi — tự cập nhật khi bảng lương đổi."], DACHI: ["Đã chi 🔒", "Bảng lương đã chi — số đã khoá, không đổi."] };
    function napLuongNV() {
        var daId = (st.el.querySelector(".b12-da").value || "").toLowerCase(), th = st.du && st.du.Thang ? String(st.du.Thang).slice(0, 7) : "", k = daId + "|" + th;
        if (!daId || !th || (st.lnv && st.lnv.k === k)) return;
        st.lnv = { k: k, dang: 1 };
        $.ajax({ url: "/Luong/TncnApi/cpda-ds", type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify({ Nam: +th.slice(0, 4), Thang: +th.slice(5, 7), HanhDong: "CT" }) })
            .then(function (r) {
                if (!st.lnv || st.lnv.k !== k) return;
                if (!r || !r.IsSuccess) { st.lnv = { k: k, khong: 1 }; return; }
                var d = r.Data || {}, cung = function (x) { return String(x.DuAnId || "").toLowerCase() === daId; };
                st.lnv = { k: k, tt: d.TomTat || {}, da: (d.DuAn || []).filter(cung)[0] || null,
                    ds: gopNguoi((d.Nguoi || []).filter(function (x) { return cung(x) && x.Loai === "DUAN" && x.Nguon !== "CHINHLY" && (+x.ChiPhi || +x.SoGio); })) };
                if (st.sheet === TONG_HOP) ve();
            }, function () { if (st.lnv && st.lnv.k === k) st.lnv = { k: k, khong: 1 }; });
    }
    function gopNguoi(ds) {   // cùng người + cùng nguồn (vd. giờ thường / OT tách dòng) → một dòng; đơn giá = chi phí ÷ giờ
        var m = {}, kq = [];
        ds.forEach(function (x) { var k = (x.NhanSuId || x.HoTen) + "|" + x.Nguon, y = m[k];
            if (!y) { y = m[k] = $.extend({}, x, { SoGio: 0, ChiPhi: 0 }); kq.push(y); }
            y.SoGio += +x.SoGio || 0; y.ChiPhi += +x.ChiPhi || 0; });
        kq.forEach(function (y) { if (y.Nguon !== "TAMUNG_DA" && y.SoGio) y.DonGiaGio = y.ChiPhi / y.SoGio; });
        return kq;
    }
    function luongNV() {
        napLuongNV();
        var L = st.lnv; if (!L || L.khong) return "";
        if (L.dang) return "<div class='b12-lnv'><b>Chi phí lương nhân viên công ty tham gia dự án</b><span class='mo'>Đang tính…</span></div>";
        var n0 = function (v) { return v == null || v === "" ? "" : Math.round(+v || 0).toLocaleString("vi-VN"); }, th = L.k.split("|")[1], tt = LNV_TT[L.tt.TrangThai] || null;
        var tong = 0, gio = 0, nguoi = {};
        L.ds.forEach(function (x) { tong += +x.ChiPhi || 0; gio += x.Nguon === "TAMUNG_DA" ? 0 : (+x.SoGio || 0); nguoi[x.NhanSuId || x.HoTen] = 1; });
        var h = "<div class='b12-lnv'><div class='dau'><b>Chi phí lương nhân viên công ty tham gia dự án — tháng " + esc(th.slice(5) + "/" + th.slice(0, 4)) + "</b>" +
            (tt ? "<span class='tt tt-" + esc(L.tt.TrangThai) + "' title='" + esc(tt[1]) + "'>" + esc(tt[0]) + (L.tt.ThangDonGia && L.tt.TrangThai === "UOCTINH" ? " · đơn giá giờ " + esc(L.tt.ThangDonGia) : "") + "</span>" : "") + "</div>";
        if (!L.ds.length) h += "<p class='mo'>Tháng này chưa có nhân viên công ty ghi giờ công cho dự án.</p>";
        else h += "<div class='cuon'><table class='b12-lnvt'><thead><tr><th>STT</th><th>Họ tên</th><th>Giờ dự án</th><th>Đơn giá giờ</th><th>Chi phí</th><th>Nguồn số</th></tr></thead><tbody>" +
            L.ds.map(function (x, i) { var cach = x.Nguon === "TAMUNG_DA" ? "Tạm ứng dự án (N) tháng chia theo tỷ lệ giờ làm dự án" : n0(x.SoGio) + " giờ × " + n0(x.DonGiaGio) + " đ/giờ = " + n0(x.ChiPhi) + " đ";
                return "<tr title='" + esc(cach) + "'><td class='c'>" + (i + 1) + "</td><td>" + esc(x.HoTen || "") + "</td><td class='r'>" + (x.Nguon === "TAMUNG_DA" ? "" : (+x.SoGio || 0).toLocaleString("vi-VN", { maximumFractionDigits: 2 })) + "</td><td class='r'>" + (x.Nguon === "TAMUNG_DA" ? "" : n0(x.DonGiaGio)) + "</td><td class='r b'>" + n0(x.ChiPhi) + "</td><td>" + esc(LNV_NGUON[x.Nguon] || x.Nguon || "") + "</td></tr>"; }).join("") +
            "</tbody><tfoot><tr><td></td><td>Cộng " + Object.keys(nguoi).length + " người</td><td class='r'>" + gio.toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + "</td><td></td><td class='r'>" + n0(tong) + "</td><td></td></tr></tfoot></table></div>";
        if (L.da && L.da.DangGhi != null && Math.abs((+L.da.DangGhi || 0) - (+L.da.TinhLai || 0)) >= 1)
            h += "<p class='mo'>Đang ghi nhận vào chi phí dự án: <b>" + n0(L.da.DangGhi) + " đ</b> — khác số tính lại (" + n0(L.da.TinhLai) + " đ); kế toán bấm «Ghi nhận tháng» ở Sổ lương › Lương → chi phí dự án để cập nhật.</p>";
        h += "<details class='cach'><summary>Cách tính</summary><ol>" +
            "<li><b>Chi phí tháng một người</b> = Tổng thu nhập trên bảng lương − Tạm ứng dự án (N) + BH công ty đóng (21,5%).</li>" +
            "<li><b>Đơn giá giờ</b> = Chi phí tháng ÷ MAX(giờ chuẩn của tháng, tổng giờ công tháng).</li>" +
            "<li><b>Chi phí vào dự án</b> = Giờ công ghi cho dự án × Đơn giá giờ. Giờ không thuộc dự án nào không tính vào dự án.</li>" +
            "<li><b>Tạm ứng dự án (N)</b> chia vào các dự án theo tỷ lệ giờ làm.</li>" +
            "<li><b>Ước tính</b> (tháng chưa có bảng lương): Giờ × đơn giá giờ tháng gần nhất có bảng lương; người thiếu thì lấy bảng lương gần nhất của chính người đó (cộng tác viên: lương khoán). <b>Tạm tính</b>: bảng lương chưa chi, tự cập nhật. <b>Đã chi</b>: khoá, không đổi số.</li>" +
            "<li>Không gồm lao động thời vụ chấm trên sổ này (đã tính ở «Bảng tiền công»), để không tính trùng.</li></ol>" +
            "<p class='mo'>Cùng một nguồn với Sổ lương › «Lương → chi phí dự án», Chi phí dự án và P&amp;L. Rê chuột lên từng dòng để xem phép tính.</p></details></div>";
        return h;
    }
    function bieuDo() {   // biểu đồ sản lượng theo công việc trong khoảng B2–D2 (như biểu đồ của mẫu)
        var ds = [];
        for (var r = 6; r <= 28; r++) { var t = st.so.o("Bieu do", r, 2), v = st.so.o("Bieu do", r, 3); if (t && typeof v === "number" && v > 0) ds.push([String(t), v, st.so.o("Bieu do", r, 4)]); }
        if (!ds.length) return "<div class='b12-bd'>Chưa có sản lượng trong khoảng thống kê (ô B2 – D2).</div>";
        var max = Math.max.apply(null, ds.map(function (x) { return x[1]; })), w = Math.max(200, Math.min(560, (st.el.querySelector('.b12-than').clientWidth || 800) - 300)), hang = 22;
        return "<div class='b12-bd'><b>Sản lượng thực hiện theo công việc</b><svg width='" + (w + 290) + "' height='" + (ds.length * hang + 6) + "' role='img'>" + ds.map(function (x, i) {
            var bw = Math.max(2, Math.round(x[1] / max * w)), y = i * hang + 3;
            return "<text x='150' y='" + (y + 14) + "' text-anchor='end' font-size='12' fill='currentColor'>" + esc(x[0]) + "</text><rect x='158' y='" + y + "' width='" + bw + "' height='16' rx='3' fill='var(--primary-color,#3166b3)'/><text x='" + (164 + bw) + "' y='" + (y + 13) + "' font-size='11.5' fill='currentColor'>" + so2(x[1], 0) + " " + esc(x[2] || "") + "</text>";
        }).join("") + "</svg></div>";
    }
    function oCua(td) { return { sh: st.sheet, r: +td.parentNode.getAttribute("data-r"), c: +td.getAttribute("data-c") }; }
    function chonO(td) {
        var tb = td.closest("table"), cu = tb.querySelector("td.chon"); if (cu) cu.classList.remove("chon");
        td.classList.add("chon"); st.chon = oCua(td); st.tdChon = td;
        var ct = st.el.querySelector(".b12-ct"), x = st.chon, fm = st.so.congThuc(x.sh, x.r, x.c), v = st.so.o(x.sh, x.r, x.c), kn = khoaNhap(x.sh, x.r, x.c);
        ct.querySelector(".o").textContent = CT.colChu(x.c) + x.r;
        if (kn && kn.de) { ct.querySelector(".f").textContent = st.so.laDe(x.sh, x.r, x.c) ? (CT.laLoi(v) ? v.e : String(v)) + "   ✎ sửa tay — công thức gốc " + fm + " · Delete = về công thức" : fm + "   ✎ sổ chưa chốt — gõ số để sửa tay (giữ công thức gốc)"; return; }
        ct.querySelector(".f").textContent = fm || (v === null ? "" : (CT.laLoi(v) ? v.e : String(v))) + (kn ? "   ✎ ô nhập" + (kn.S.indexOf("NS:") === 0 ? " — ngày " + kn.S.slice(3) : "") : (khoaNhap0(x.sh, x.r, x.c) ? "   🔒 " + lyDoKhoa(x.sh, x.r, x.c) : ""));
    }
    function diChuyen(dr, dc) {
        if (!st.tdChon) return; var tr = st.tdChon.parentNode, td;
        if (dc) { td = dc > 0 ? st.tdChon.nextElementSibling : st.tdChon.previousElementSibling; if (td && td.tagName === "TD") chonO(td); }
        if (dr) { var tr2 = dr > 0 ? tr.nextElementSibling : tr.previousElementSibling; if (tr2) { td = tr2.querySelector("td[data-c='" + st.chon.c + "']"); if (td) chonO(td); } }
        if (st.tdChon) st.tdChon.scrollIntoView({ block: "nearest", inline: "nearest" });
    }
    function phim(e) {
        if (!st) return;
        if (e.key === "Escape" && !e.target.closest("td") && st && st.nhung && (menuEl || document.querySelector(".b12-hop"))) { dongMenu(); return; }
        if (e.key === "Escape" && !e.target.closest("td")) { if (document.querySelector(".b12-hop")) return; if (menuEl) { dongMenu(); return; } dong(); return; }
        if (e.target.tagName === "INPUT" || e.target.tagName === "SELECT") return;
        if ((e.ctrlKey || e.metaKey) && e.key === "s") { e.preventDefault(); luuCho(); return; }
        if ((e.ctrlKey || e.metaKey) && e.key === "c" && st.chon) { var v = st.so.o(st.chon.sh, st.chon.r, st.chon.c); try { navigator.clipboard.writeText(v === null ? "" : CT.laLoi(v) ? v.e : String(v)); } catch (x) { } return; }
        var mv = { ArrowUp: [-1, 0], ArrowDown: [1, 0], ArrowLeft: [0, -1], ArrowRight: [0, 1], Enter: [1, 0], Tab: [0, 1] }[e.key];
        if (mv && st.tdChon) { e.preventDefault(); diChuyen(mv[0], mv[1]); return; }
        if ((e.key === "Delete" || e.key === "Backspace") && st.chon) { var kn = khoaNhap(st.chon.sh, st.chon.r, st.chon.c); if (kn && duocSua()) { datCho(kn, null); } return; }
        if (e.key === "F2" && st.tdChon) { suaO(st.tdChon); return; }
        if (e.key.length === 1 && !e.ctrlKey && !e.metaKey && st.tdChon) { e.preventDefault(); suaO(st.tdChon, e.key); }   // 12/12 (test nhập liệu): không chặn mặc định → ký tự vừa gõ vào ô mới lần nữa («6» thành «66»)
    }
    function duocSua() { if (st.khoa) { thongBao("Sổ đã chốt (đã chi) — mở khoá trước khi sửa.", true); return false; } if (!st.quyen.Sua) { thongBao("Bạn chưa có quyền cập nhật Chấm công lao động.", true); return false; } return true; }
    function dsChon(x) {   // danh sách chọn theo cột (như Data Validation của file)
        if ((x.sh === "Nhap NS" && x.c === 5) || (x.sh === "Nang suat" && (x.c - 4) % 4 === 1)) return ["", "NS", "CC", "NS.OT", "CC.OT"];
        if ((x.sh === "Nhap NS" && x.c === 6) || (x.sh === "Nang suat" && (x.c - 4) % 4 === 2)) {
            var a = [], v, r, cua = x.r >= 36 ? viecCuaDong(x.r).map(khoaViec) : [], dau = [], sau = [];
            for (r = 4; r <= 26; r++) { v = st.so.o("Start", r, 2); if (v) (cua.indexOf(khoaViec(v)) >= 0 ? dau : sau).push(v); }
            a = [""].concat(dau.length ? dau.map(function (t) { return "★ " + t; }) : [], sau, ["Ghép file mềm", "Upload", "Xuất dữ liệu", "Tích hợp vào hệ thống của KH", "Bàn giao dữ liệu", "Ký nghiệm thu"]);
            return a;
        }
        if (x.sh === "Tra cuu" && x.r === 2 && x.c === 9) return ["ALL", "NS", "CC", "NS.OT", "CC.OT"];
        if (x.sh === "Tra cuu" && x.r === 2 && x.c === 3) { var vt = []; for (var r2 = 4; r2 <= 26; r2++) { var v2 = st.so.o("Start", r2, 2); if (v2) vt.push(v2); } return vt; }
        if (x.sh === "Start" && x.c === 8) return [""].concat(Object.keys(LOAI_NV).map(function (k) { return LOAI_NV[k]; }));   // 07/12: danh mục loại nhân viên của tổ chức
        if (x.sh === "BC Tong hop" && x.c === 14 && x.r >= 9 && x.r <= 35) return ["", "x"];
        return null;
    }
    function suaO(td, kyTu) {
        var x = oCua(td), kn = khoaNhap(x.sh, x.r, x.c);
        if (!kn) { if (kyTu === undefined) { var ly = lyDoKhoa(x.sh, x.r, x.c); if (ly) thongBao("🔒 Ô khoá: " + ly + "."); } return; }   // 07/12: ô công thức (kể cả đang trống) không báo — thanh công thức đã ghi; ô khoá chỉ báo thường, không tô đỏ như lỗi
        if (!duocSua()) return;
        var v = st.so.o(x.sh, x.r, x.c), laNgay = kn.ngay || (x.sh === "Bieu do" && x.r === 2 && (x.c === 2 || x.c === 4)) || /(^|[^A-Z])(H4|K2|K3|K4|H2|D3|H3)$/.test(x.sh + x.c) || (x.sh === "BC Tong hop" && x.r <= 4 && (x.c === 8 || x.c === 11)) || (x.sh === "Bang luong" && x.r === 2) || (x.sh === "Tra cuu" && x.r === 3);
        var ds = dsChon(x), cu = td.innerHTML, inp;
        if (ds) { inp = document.createElement("select"); inp.innerHTML = ds.map(function (o) { return "<option value='" + esc(o.replace(/^★ /, "")) + "'" + (o.replace(/^★ /, "") === v ? " selected" : "") + ">" + esc(o) + "</option>"; }).join(""); }
        else { inp = document.createElement("input"); if (laNgay) { inp.type = "date"; inp.value = typeof v === "number" ? CT.isoCua(v) : ""; } else inp.value = kyTu !== undefined ? kyTu : (v === null ? "" : String(v)); }
        td.innerHTML = ""; td.appendChild(inp); inp.focus(); if (inp.select && kyTu === undefined && inp.type !== "date") inp.select();
        var xong = false;
        function ket(luu, buoc) {
            if (xong) return; xong = true;
            if (!luu) { td.innerHTML = cu; st.el.focus(); return; }
            var t = inp.value.replace(/^★ /, ""), gt;
            if (t === "") gt = null; else if (inp.type === "date") gt = { d: t }; else { var so = t.replace(/\s/g, ""); if (/^-?[\d.]*,\d+$/.test(so)) so = so.replace(/\./g, "").replace(",", "."); gt = so !== "" && !isNaN(+so) && !/^0\d/.test(so) ? +so : t; }
            if (kn.tc) suaTraCuu(kn.tc, gt); else datCho(kn, gt);
            st.el.focus(); if (buoc) diChuyen(buoc[0], buoc[1]);
        }
        inp.addEventListener("keydown", function (e) { if (e.key === "Enter") { e.preventDefault(); ket(true, [1, 0]); } else if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); ket(false); } else if (e.key === "Tab") { e.preventDefault(); ket(true, [0, 1]); } });
        inp.addEventListener("blur", function () { ket(true); });
        if (ds) inp.addEventListener("change", function () { ket(true); });
    }
    // đặt giá trị chờ lưu + tính lại ngay
    function datCho(kn, gt) {
        if (kn.tc) return suaTraCuu(kn.tc, gt);   // ô Tra cuu (xoá / dán) → dòng việc Nhap NS
        var sk = kn.S + "!" + kn.D; st.cho[sk] = { S: kn.S, D: kn.D, v: gt };
        var dd = CT.diaChi(kn.D); if (kn.S.indexOf("NS:") === 0) st.nhanCV = null;
        if (kn.S.indexOf("NS:") === 0 && dd && dd.r >= 36 && (dd.c === 4 || dd.c === 7) && gt !== null) {
            var ngay0 = st.dulieu.ngay[kn.S.slice(3)] || {}, vc0 = nhanCV("Nang suat", dd.r);   // ô CV chưa có việc → lấy đúng việc đang hiện ở nhãn cột C
            if (vc0 && !ngay0["F" + dd.r] && !st.cho[kn.S + "!F" + dd.r]) {
                var tv = (dongViecStart().filter(function (x) { return x.ten && khoaViec(x.ten) === khoaViec(vc0); })[0] || {}).ten || vc0;
                var kF = { S: kn.S, D: "F" + dd.r }; st.cho[kn.S + "!F" + dd.r] = { S: kn.S, D: "F" + dd.r, v: tv }; apGiaTri(kF, tv);
                var loai0 = ((st.keThuaDL || {}).CongViec || []).filter(function (x) { return khoaViec(x.TenGoi) === khoaViec(vc0); })[0];
                if (!ngay0["E" + dd.r] && !st.cho[kn.S + "!E" + dd.r]) { var lv = loai0 && +loai0.LoaiChamCongId === 2 ? "NS" : "CC"; st.cho[kn.S + "!E" + dd.r] = { S: kn.S, D: "E" + dd.r, v: lv }; apGiaTri({ S: kn.S, D: "E" + dd.r }, lv); }
            }
        }
        apGiaTri(kn, gt); tinhLai();
        clearTimeout(st.henLuu); st.henLuu = setTimeout(luuCho, 1500);   // tự lưu sau 1,5 giây (gộp thành 1 lần)
    }
    function apGiaTri(kn, gt) {
        var du = st.dulieu, v = gt && gt.d ? CT.soNgay(gt.d) : gt;
        if (kn.S.indexOf("NS:") === 0) { var iso = kn.S.slice(3), ng = du.ngay[iso] = du.ngay[iso] || {}; Object.keys(ng).forEach(function (a) { var d = CT.diaChi(a); if (d && d.r <= 33 && d.c >= 4) delete ng[a]; }); if (v === null) delete ng[kn.D]; else ng[kn.D] = v; ng.A1 = 1; }
        else { (du.o[kn.S] = du.o[kn.S] || {}); if (v === null) delete du.o[kn.S][kn.D]; else du.o[kn.S][kn.D] = v; }
        if (kn.S === "Nhap NS" && kn.D === "F32") du.ngayNhap = v ? CT.isoCua(v) : null;
    }
    function suaTraCuu(tc, gt) {
        if (gt !== null && typeof gt !== "number") { thongBao("Nhập số sản lượng.", true); return; }
        var viec = st.so.o("Tra cuu", 2, 3), loai = String(st.so.o("Tra cuu", 2, 9) || "ALL").toUpperCase(), o = st.dulieu.ngay[tc.iso] || {};
        if (!viec) { thongBao("Chọn «Công việc» ở ô C2 trước.", true); return; }
        var r0 = 36 + (tc.k - 1) * 4, dong = 0, trong = 0;
        for (var i = 0; i < 4; i++) {
            var rr = r0 + i, f = o["F" + rr], e = String(o["E" + rr] || "").toUpperCase();
            if (f && khoaViec(f) === khoaViec(viec) && (loai === "ALL" || e === loai)) { dong = rr; break; }
            if (!trong && !f && !o["D" + rr] && !o["G" + rr]) trong = rr;
        }
        var S = "NS:" + tc.iso;
        if (dong) { datCho({ S: S, D: "G" + dong }, gt); return; }
        if (gt === null) return;
        if (!trong) { thongBao("Người này đã đủ 4 việc trong ngày — sửa ở «Nhap NS».", true); return; }
        var lc = ((st.keThuaDL || {}).CongViec || []).filter(function (x) { return khoaViec(x.TenGoi) === khoaViec(viec); })[0];
        var lv = loai !== "ALL" ? loai : (lc && +lc.LoaiChamCongId === 2 ? "NS" : "CC");
        st.cho[S + "!F" + trong] = { S: S, D: "F" + trong, v: viec }; apGiaTri({ S: S, D: "F" + trong }, viec);
        st.cho[S + "!E" + trong] = { S: S, D: "E" + trong, v: lv }; apGiaTri({ S: S, D: "E" + trong }, lv);
        datCho({ S: S, D: "G" + trong }, gt);
    }
    function tinhLai() { var so = new CT.So(MAU); CT.napSo(so, st.dulieu); st.so = so; themTongHop(); ve(); }
    function giaTriLuu(v) {
        if (v === null || v === undefined) return { V: null, K: "s" };
        if (v.d) return { V: v.d, K: "d" }; if (typeof v === "number") return { V: String(v), K: "n" }; if (typeof v === "boolean") return { V: v ? "1" : "0", K: "b" };
        return { V: String(v), K: "s" };
    }
    function luuCho(hanhDong, ghiChu) {
        clearTimeout(st && st.henLuu);
        if (!st || !st.du) return Promise.resolve();
        var ds = Object.keys(st.cho).map(function (k) { var x = st.cho[k], g = giaTriLuu(x.v); return { S: x.S, D: x.D, V: g.V, K: g.K }; });
        // ngày có sửa năng suất: bỏ khối tổng giữ từ file (tính lại theo công thức) + đánh dấu đã cập nhật
        var ngay = {}; ds.forEach(function (x) { if (x.S.indexOf("NS:") === 0) ngay[x.S] = 1; });
        Object.keys(ngay).forEach(function (s) {
            ds.push({ S: s, D: "A1", V: "1", K: "n" });
            (st.du.O || []).forEach(function (o) { if (o.S === s) { var d = CT.diaChi(o.D); if (d && d.r <= 33 && d.c >= 4) ds.push({ S: s, D: o.D, V: null, K: "s" }); } });
        });
        if (!ds.length) return Promise.resolve();
        var gui = st.cho; st.cho = {};
        var ngayGhi = !hanhDong ? Object.keys(ngay).map(function (x) { return x.slice(3); }) : [];   // chỉ sửa tay mới ghi ngược sang chấm công
        var nguoiGhi = {}; Object.keys(gui).forEach(function (k) { var x = gui[k], d = CT.diaChi(x.D); if (x.S.indexOf("NS:") === 0 && d && d.r >= 36) (nguoiGhi[x.S.slice(3)] = nguoiGhi[x.S.slice(3)] || {})[Math.floor((d.r - 36) / 4) + 1] = 1; });
        return api("luu", { SoId: st.du.Id, O: ds, HanhDong: hanhDong, GhiChu: ghiChu }).then(function (r) {
            thongBao("Đã lưu " + (r && r.SoO || 0) + " ô.");
            if (ngayGhi.length) return ghiChamCong(ngayGhi, nguoiGhi).then(function () { return r; });
            return r;
        }).then(function (r) {
            return api("mo", { SoId: st.du.Id }).then(function (d) { st.du = d; dungSo(); ve(); tuDongBo(); });
        }).catch(function (e) { Object.keys(gui).forEach(function (k) { st.cho[k] = gui[k]; }); thongBao(e, true); ve(); });
    }

    /* ---------- menu chuột phải: lịch sử ô, phục hồi ---------- */
    var menuEl = null;
    function dongMenu() { if (menuEl) { menuEl.remove(); menuEl = null; } }
    function menu(e, ds) {
        dongMenu(); menuEl = document.createElement("div"); menuEl.className = "b12-menu";
        // 07/12: mục bị khoá (tat) hiện mờ + lý do ở title; không tràn mép trái/trên trên điện thoại; Esc đóng menu
        menuEl.setAttribute("role", "menu");
        menuEl.innerHTML = ds.map(function (x, i) { return x === "-" ? "<hr>" : "<button type='button' role='menuitem' data-i='" + i + "'" + (x.tat ? " disabled" : "") + (x.title ? " title='" + esc(x.title) + "'" : "") + "><i class='fa " + x.ic + "'></i>" + esc(x.t) + "</button>"; }).join("");
        document.body.appendChild(menuEl);
        var w = menuEl.offsetWidth, h = menuEl.offsetHeight; menuEl.style.left = Math.max(8, Math.min(e.clientX, innerWidth - w - 8)) + "px"; menuEl.style.top = Math.max(8, Math.min(e.clientY, innerHeight - h - 8)) + "px";
        menuEl.onclick = function (ev) { var b = ev.target.closest("button"); if (!b || b.disabled) return; var x = ds[+b.getAttribute("data-i")]; dongMenu(); x.f(); };
        menuEl.onkeydown = function (ev) { if (ev.key === "Escape") { ev.stopPropagation(); dongMenu(); } };
        var b0 = menuEl.querySelector("button:not([disabled])"); if (b0) b0.focus();
        setTimeout(function () { document.addEventListener("mousedown", function h1(ev) { if (menuEl && !menuEl.contains(ev.target)) { dongMenu(); document.removeEventListener("mousedown", h1); } }); }, 0);
    }
    function menuO(e, td) {
        var x = oCua(td), kn = khoaNhap(x.sh, x.r, x.c), ds = [];
        ds.push({ t: "Sao chép giá trị", ic: "fa-copy", f: function () { var v = st.so.o(x.sh, x.r, x.c); try { navigator.clipboard.writeText(v === null ? "" : String(v.e || v)); } catch (z) { } } });
        if (kn) {
            ds.push({ t: "Lịch sử ô " + CT.colChu(x.c) + x.r, ic: "fa-history", f: function () { lichSuO(kn); } });
            if (st.sua[kn.S + "!" + kn.D]) ds.push({ t: "Trả về gốc (giá trị ban đầu)", ic: "fa-undo", f: function () { phucHoiO(kn, "goc"); } });
            if (kn.de) { if (st.so.laDe(x.sh, x.r, x.c)) ds.push({ t: "Về công thức gốc", ic: "fa-function", f: function () { if (duocSua()) datCho(kn, null); } }); }
            else ds.push({ t: "Xoá ô", ic: "fa-eraser", f: function () { if (duocSua()) datCho(kn, null); } });
        }
        if (x.sh === "Tra cuu" && x.r >= 7 && x.c >= 4) {   // ô sản lượng người × ngày → mở đúng ngày ở Nhap NS để sửa
            var nTc = st.so.o("Tra cuu", 4, x.c);
            if (typeof nTc === "number" && nTc > 0) ds.push("-", { t: "Sửa ngày " + CT.isoCua(nTc).split("-").reverse().join("/") + " ở «Nhap NS»", ic: "fa-calendar", f: function () { st.dulieu.ngayNhap = st.sheetNgay = CT.isoCua(nTc); st.sheet = "Nhap NS"; st.chon = { sh: "Nhap NS", r: 36 + (x.r - 7) * 4, c: 4 }; tinhLai(); veTab(); } });
        }
        if (x.sh === "Nhap NS" || x.sh === "Nang suat") ds.push("-", { t: "Mở ngày này ở «Nhap NS»", ic: "fa-calendar", f: function () { var bd = batDau(); if (x.sh === "Nang suat" && bd && x.c >= 4) { st.dulieu.ngayNhap = CT.isoCua(bd + Math.floor((x.c - 4) / 4)); st.sheetNgay = st.dulieu.ngayNhap; } st.sheet = "Nhap NS"; tinhLai(); veTab(); } });
        menu(e, ds);
    }
    function hop(tieuDe, noiDung, nut) {
        var h = document.createElement("div"); h.className = "b12-hop";
        h.innerHTML = "<div><div class='hd'>" + esc(tieuDe) + "<button class='b12-nut b12-x' title='Đóng'><i class='fa fa-times'></i></button></div><div class='bd'>" + noiDung + "</div><div class='ft'></div></div>";
        var ft = h.querySelector(".ft");
        (nut || []).concat([{ t: "Đóng", f: function () { } }]).forEach(function (n) { var b = document.createElement("button"); b.className = "b12-nut" + (n.chinh ? " chinh" : ""); b.innerHTML = n.t; b.onclick = function () { var kq = n.f(h); if (kq !== false) h.remove(); }; ft.appendChild(b); });
        h.querySelector(".b12-x").onclick = function () { h.remove(); };
        h.addEventListener("keydown", function (e) { if (e.key === "Escape") { e.stopPropagation(); h.remove(); } });
        document.body.appendChild(h); return h;
    }
    function hienGT(v, k) { if (v === null || v === undefined || k === "e") return "<i>(trống)</i>"; if (k === "d") return v.split("-").reverse().join("/"); if (k === "n") return so2(+v, 4); return esc(v); }
    function lichSuO(kn) {
        api("ls", { SoId: st.du.Id, Sheet: kn.S, DiaChi: kn.D }).then(function (ds) {
            var h = hop("Lịch sử ô " + kn.S + "!" + kn.D, "<table><tr><th>Lúc</th><th>Người</th><th>Việc</th><th>Cũ</th><th>Mới</th><th></th></tr>" + (ds || []).map(function (x) {
                return "<tr><td>" + esc(x.NgayTao) + "</td><td>" + esc(x.NguoiTao) + "</td><td>" + esc(x.HanhDong) + "</td><td>" + hienGT(x.Cu, x.KieuCu) + "</td><td>" + hienGT(x.Moi, x.KieuMoi) + "</td><td><button class='b12-nut' data-ls='" + x.Id + "' data-lay='cu' title='Đặt lại giá trị TRƯỚC lần này'>↶ trước</button> <button class='b12-nut' data-ls='" + x.Id + "' data-lay='moi' title='Dùng giá trị của lần này'>dùng bản này</button></td></tr>";
            }).join("") + "</table>" + ((ds || []).length ? "" : "<p>Chưa có lịch sử.</p>"));
            h.querySelectorAll("[data-ls]").forEach(function (b) { b.onclick = function () { if (!duocSua()) return; api("phuchoi", { SoId: st.du.Id, LsId: +b.getAttribute("data-ls"), Lay: b.getAttribute("data-lay") }).then(function () { h.remove(); thongBao("Đã phục hồi."); moLai(); }).catch(function (e) { thongBao(e, true); }); }; });
        });
    }
    function phucHoiO(kn, lay) {
        if (!duocSua()) return;
        api("ls", { SoId: st.du.Id, Sheet: kn.S, DiaChi: kn.D, Top: 1 }).then(function (ds) { if (!ds || !ds.length) return; return api("phuchoi", { SoId: st.du.Id, LsId: ds[0].Id, Lay: lay }); })
            .then(function () { thongBao("Đã trả về gốc."); moLai(); }).catch(function (e) { thongBao(e, true); });
    }
    function moLai() { return api("mo", { SoId: st.du.Id }).then(function (d) { st.du = d; dungSo(); ve(); }); }

    /* ---------- sheet Log = nhật ký thay đổi theo lần ---------- */
    function veLog() {
        var than = st.el.querySelector(".b12-than"); than.innerHTML = "<div class='b12-trong'>Đang nạp nhật ký…</div>";
        api("ls", { SoId: st.du.Id, Top: 3000 }).then(function (ds) {
            var lan = [], theoLan = {};
            (ds || []).forEach(function (x) { if (!theoLan[x.LanId]) { theoLan[x.LanId] = { x: x, n: 0, o: [] }; lan.push(theoLan[x.LanId]); } theoLan[x.LanId].n += x.Sheet ? 1 : 0; if (x.Sheet && theoLan[x.LanId].o.length < 6) theoLan[x.LanId].o.push(x.Sheet + "!" + x.DiaChi); });
            var h = ["<table class='b12-t' style='min-width:100%;width:1008px'><colgroup><col style='width:38px'><col style='width:160px'><col style='width:150px'><col style='width:120px'><col style='width:70px'><col style='width:300px'><col style='width:170px'></colgroup><thead><tr><th class='h'></th><th>Thời gian cập nhật</th><th>Người</th><th>Sự kiện</th><th>Số ô</th><th>Ghi chú / ô thay đổi</th><th></th></tr></thead><tbody>"];
            lan.forEach(function (l, i) {
                h.push("<tr><th class='h'>" + (i + 1) + "</th><td>" + esc(l.x.NgayTao) + "</td><td>" + esc(l.x.NguoiTao) + "</td><td>" + esc(l.x.HanhDong) + "</td><td class='r'>" + l.n + "</td><td title='" + esc(l.o.join(", ")) + "'>" + esc((l.x.GhiChu ? l.x.GhiChu + " · " : "") + l.o.join(", ") + (l.n > l.o.length ? "…" : "")) + "</td><td>" + (l.n ? "<button class='b12-nut' style='height:22px' data-lan='" + l.x.LanId + "' title='Đưa mọi ô của lần này về giá trị trước lần đó'>↶ về trước lần này</button>" : "") + "</td></tr>");
            });
            h.push("</tbody></table>");
            var lg = logFile();
            if (lg.length) {
                h.push("<div class='b12-bd'><b>Nhật ký gốc từ file Excel (sheet Log) — " + lg.length + " dòng</b></div><table class='b12-t' style='min-width:100%;width:1048px'><colgroup><col style='width:38px'><col style='width:160px'><col style='width:190px'><col style='width:110px'><col style='width:290px'><col style='width:150px'><col style='width:110px'></colgroup><thead><tr><th class='h'></th><th>Thời gian cập nhật</th><th>Sự kiện</th><th>Ngày thi công</th><th>Ghi chú</th><th>Computer name</th><th>Username</th></tr></thead><tbody>");
                lg.forEach(function (x, i) { h.push("<tr><th class='h'>" + (i + 1) + "</th><td>" + esc(gioTu(x.A)) + "</td><td>" + esc(x.B || "") + "</td><td class='c'>" + esc(x.C ? hienNgay(x.C) : "") + "</td><td>" + esc(x.D || "") + "</td><td>" + esc(x.E || "") + "</td><td>" + esc(x.F || "") + "</td></tr>"); });
                h.push("</tbody></table>");
            }
            than.innerHTML = h.join("");
            than.querySelectorAll("[data-lan]").forEach(function (b) { b.onclick = function () { if (!duocSua() || !confirm("Phục hồi mọi ô của lần này về giá trị trước đó?")) return; api("phuchoi", { SoId: st.du.Id, LanId: b.getAttribute("data-lan") }).then(function () { thongBao("Đã phục hồi."); moLai(); }).catch(function (e) { thongBao(e, true); }); }; });
        });
    }

    // nhật ký gốc từ file (Log!A2:F…), mới nhất trước
    function logFile() {
        var o = (st.dulieu && st.dulieu.o && st.dulieu.o.Log) || {}, dong = {};
        Object.keys(o).forEach(function (a) { var d = CT.diaChi(a); if (!d || d.r < 2 || d.c > 6 || o[a] === null || o[a] === "") return; (dong[d.r] = dong[d.r] || { r: d.r })[CT.colChu(d.c)] = o[a]; });
        return Object.keys(dong).map(function (r) { return dong[r]; }).sort(function (a, b) { return (+b.A || 0) - (+a.A || 0) || b.r - a.r; });
    }
    function gioTu(v) {   // số ngày Excel (có phần giờ) → dd/mm/yyyy hh:mm:ss
        if (typeof v !== "number") return v == null ? "" : String(v);
        var d = new Date(Math.round((v - 25569) * 864e5)), p2 = function (x) { return ("0" + x).slice(-2); };
        return p2(d.getUTCDate()) + "/" + p2(d.getUTCMonth() + 1) + "/" + d.getUTCFullYear() + " " + p2(d.getUTCHours()) + ":" + p2(d.getUTCMinutes()) + ":" + p2(d.getUTCSeconds());
    }
    function hienNgay(v) { if (typeof v !== "number") return String(v); var d = CT.ngayTu(v), p2 = function (x) { return ("0" + x).slice(-2); }; return p2(d.getUTCDate()) + "/" + p2(d.getUTCMonth() + 1) + "/" + d.getUTCFullYear(); }
    function soExcel(chuoi) { var m = /^(\d{4})-(\d\d)-(\d\d)[ T](\d\d):(\d\d)(?::(\d\d))?/.exec(chuoi || ""); return m ? (Date.UTC(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +(m[6] || 0)) / 864e5) + 25569 : null; }

    /* ---------- chốt / mở khoá ---------- */
    function khoa() {
        if (!st.du) return; var khoaMoi = st.khoa ? 0 : 1;
        var ly = prompt(khoaMoi ? "Chốt sổ chấm công dự án (đã chi) — khoá sửa. Ghi chú:" : "Mở khoá sổ đã chốt để điều chỉnh. Lý do:", "");
        if (ly === null) return;
        luuCho().then(function () { return api("khoa", { SoId: st.du.Id, Khoa: khoaMoi, GhiChu: ly }); }).then(function () { thongBao(khoaMoi ? "Đã chốt sổ." : "Đã mở khoá."); moLai(); }).catch(function (e) { thongBao(e, true); });
    }

    /* ---------- KẾ THỪA dữ liệu sẵn có — luồng: Công việc (danh mục, định mức) → Nhân sự dự án (người · nhiều việc · mức công riêng,
       quy tắc tính) → Chấm công nhân sự dự án (hằng ngày) → sổ chấm công dự án (Nhap NS CV1–CV4) → Bảng công / Bảng lương dự án ---------- */
    function khoaViec(t) { return chuanTen(t).replace(/[\s._\-\/]+/g, ""); }   // «Check scan» = «CheckScan»
    function dongViecStart() { var a = []; for (var r = 4; r <= 26; r++) a.push({ r: r, ten: st.so.o("Start", r, 2) }); return a; }
    function napKeThua() {   // nạp một lần / sổ: danh sách việc theo người cho ô chọn CV1–CV4
        if (!st.du || st.keThuaDL) return Promise.resolve(st.keThuaDL);
        return api("kethua", { SoId: st.du.Id }).then(function (k) { st.keThuaDL = k || {}; return st.keThuaDL; }, function () { st.keThuaDL = {}; });
    }
    // so sánh cấu hình «Nhân sự dự án» + Công việc với sổ → các phần cần đưa vào (dùng cho Kế thừa và tự áp khi mở sổ)
    function tinhKeThua(k, nl) {
        // 1) công việc: danh mục + việc cấu hình cho người + việc đã chấm công
        var dm = {}; (k.CongViec || []).forEach(function (c) { dm[khoaViec(c.TenGoi)] = { ten: c.TenGoi, dm: c.DinhMuc8h, dv: c.DonViTinh }; });
        var canViec = {};
        (k.NhanSu || []).forEach(function (x) { (x.CongViec || []).forEach(function (c) { if (c.TenGoi) canViec[khoaViec(c.TenGoi)] = { ten: c.TenGoi, dm: (dm[khoaViec(c.TenGoi)] || {}).dm || c.DinhMuc8h, dv: (dm[khoaViec(c.TenGoi)] || {}).dv || c.DonViTinh }; }); });
        (k.ChamCong || []).forEach(function (x) { if (x.CongViec && !canViec[khoaViec(x.CongViec)]) canViec[khoaViec(x.CongViec)] = { ten: x.CongViec, dm: x.DinhMuc8h || (dm[khoaViec(x.CongViec)] || {}).dm, dv: (dm[khoaViec(x.CongViec)] || {}).dv }; });
        var dongs = dongViecStart(), coViec = {}; dongs.forEach(function (d) { if (d.ten) coViec[khoaViec(d.ten)] = d.r; });
        var dungViec = {}; Object.keys(st.dulieu.ngay || {}).forEach(function (n) { var o = st.dulieu.ngay[n]; Object.keys(o).forEach(function (a) { if (/^F\d+$/.test(a) && +a.slice(1) >= 36 && o[a]) dungViec[khoaViec(o[a])] = 1; }); });
        // danh sách việc ở Start đồng bộ theo danh mục «Công việc» (congviec/index): việc cấu hình cho người trước, rồi các việc còn lại của danh mục
        var thieuViec = Object.keys(canViec).filter(function (kv) { return !coViec[kv]; }).map(function (kv) { return canViec[kv]; })
            .concat(Object.keys(dm).filter(function (kv) { return !coViec[kv] && !canViec[kv]; }).map(function (kv) { return dm[kv]; }));
        // dòng trống, hoặc việc của file mẫu không có trong danh mục và chưa dùng ngày nào — thay bằng việc thiếu; còn thừa thì xoá tên
        var coDm = Object.keys(dm).length > 0;
        var rong = dongs.filter(function (d) { var kv = d.ten && khoaViec(d.ten); return !d.ten || (coDm && !dungViec[kv] && !canViec[kv] && !dm[kv]); });
        var rongTen = rong.filter(function (d) { return d.ten; }), rongTrong = rong.filter(function (d) { return !d.ten; });
        var choThay = rongTen.concat(rongTrong);   // ưu tiên thay dòng có tên lạ, giữ thứ tự dòng
        var thayViec = thieuViec.slice(0, choThay.length).map(function (v, i) { return { r: choThay[i].r, cu: choThay[i].ten, ten: v.ten, dm: v.dm, dv: v.dv }; });
        var xoaViec = choThay.slice(thayViec.length).filter(function (d) { return d.ten; }).map(function (d) { return { r: d.r, cu: d.ten }; });
        var dmCap = [];
        // định mức / 8h ở Start = định nghĩa của danh mục «Công việc» (congviec/index); danh mục chưa có định mức mới lấy theo cấu hình người
        dongs.forEach(function (d) { var kv = d.ten && khoaViec(d.ten), c0 = kv && dm[kv], c1 = kv && canViec[kv], c = c0 && c0.dm ? c0 : c1; if (c && c.dm && st.so.o("Start", d.r, 3) !== +c.dm) dmCap.push({ r: d.r, ten: d.ten, dm: c.dm, dv: c.dv || (c0 || {}).dv }); });
        // 2) nhân sự: Nhân sự dự án (mức công theo việc) + Nhân lực dự án
        var ds = {}, thuTu = [];
        (k.NhanSu || []).concat(nl).forEach(function (x) {
            var id = (x.NhanSuId || "").toLowerCase(), mc = (x.CongViec || []).map(function (c) { return +c.MucCong || 0; }).filter(Boolean);
            var don = mc.length ? Math.max.apply(null, mc) : (x.DonGia || x.MucCong || null);
            if (!ds[id]) { ds[id] = { id: id, ten: x.HoTen, loai: x.LoaiNhanVienId, don: don, hsOT: x.HeSoOT || null, hsCN: x.HeSoCN || null, khacMuc: mc.length && Math.min.apply(null, mc) !== Math.max.apply(null, mc) }; thuTu.push(ds[id]); }
            else if (!ds[id].don) ds[id].don = don;
        });
        var coSan = {}, nMax = 0;
        for (var r = 4; r <= 103; r++) { var t = st.so.sh.Start.o.get(CT.key(r, 7)); if (t !== undefined) { coSan[chuanTen(t)] = r; nMax = r - 3; } var id0 = (st.ngoai.ns["G" + r] || "").toLowerCase(); if (id0) coSan[id0] = r; }
        var moiNS = thuTu.filter(function (x) { return !coSan[x.id] && !coSan[chuanTen(x.ten)]; });
        var capDon = thuTu.filter(function (x) { var rr = coSan[x.id] || coSan[chuanTen(x.ten)]; return rr && ((x.don && st.so.o("Start", rr, 10) !== x.don) || (x.hsOT && st.so.o("Start", rr, 11) !== x.hsOT) || (x.hsCN && st.so.o("Start", rr, 12) !== x.hsCN)); }).map(function (x) { return { r: coSan[x.id] || coSan[chuanTen(x.ten)], ten: x.ten, don: x.don, hsOT: x.hsOT, hsCN: x.hsCN, id: x.id }; });
        // mức công/hệ số tự cập nhật khi ô trong sổ vẫn bằng giá trị lần áp trước (_NS!J/K/L) hoặc còn trống → ô đã sửa tay giữ nguyên
        capDon.forEach(function (x) { [["don", 10, "J"], ["hsOT", 11, "K"], ["hsCN", 12, "L"]].forEach(function (q) { var hien = st.so.o("Start", x.r, q[1]), dau = st.ngoai.ns[q[2] + x.r]; x[q[0] + "TuDong"] = x[q[0]] && (hien === null || hien === undefined || hien === "" || (dau !== undefined && dau !== null && +dau === +hien)); }); });
        return { k: k, moiNS: moiNS, capDon: capDon, thayViec: thayViec.concat(xoaViec), thieuViec: thieuViec, dmCap: dmCap, nMax: nMax, cc: k.ChamCong || [] };
    }
    function keThua(sauTao, tuDong) {
        if (!st.du || !duocSua()) return;
        cho("Đang đọc dữ liệu sẵn có…"); st.keThuaDL = null;
        Promise.all([napKeThua(), api("nhanluc", { SoId: st.du.Id })]).then(function (kq) {
            cho(); var t = tinhKeThua(kq[0] || {}, kq[1] || []), k = t.k, moiNS = t.moiNS, capDon = t.capDon, thayViec = t.thayViec, thieuViec = t.thieuViec, dmCap = t.dmCap, nMax = t.nMax;
            var cc = k.ChamCong || [];
            if (tuDong) { apKeThua(moiNS, dmCap, cc, nMax, thayViec, []); return; }
            var h = hop("Kế thừa dữ liệu sẵn có vào sổ chấm công dự án",
                "<p style='color:var(--font-color,#8a94a3);margin-top:0'>Nguồn: <b>Công việc</b> (danh mục, định mức) · <b>Nhân sự dự án</b> (người, các việc, mức công) · <b>Chấm công nhân sự dự án</b> (hằng ngày).</p>" +
                "<label><input type='checkbox' class='kt-ns' " + (moiNS.length ? "checked" : "disabled") + "> Thêm <b>" + moiNS.length + "</b> nhân sự vào Start (đang có " + nMax + ")</label>" +
                (moiNS.length ? "<div style='margin-left:26px;color:var(--font-color,#8a94a3)'>" + esc(moiNS.slice(0, 12).map(function (x) { return x.ten + (x.don ? " (" + so2(x.don, 0) + (x.khacMuc ? ", nhiều mức" : "") + ")" : ""); }).join(", ")) + (moiNS.length > 12 ? "…" : "") + "</div>" : "") +
                "<label><input type='checkbox' class='kt-don' " + (capDon.length ? "" : "disabled") + "> Cập nhật lương dự án/8h, hệ số OT, hệ số CN theo «Nhân sự dự án» cho <b>" + capDon.length + "</b> người đã có</label>" +
                "<label><input type='checkbox' class='kt-viec' " + (thayViec.length ? "checked" : "disabled") + "> Đưa <b>" + thayViec.length + "</b> công việc chưa có vào Start" + (thayViec.length ? " (thay dòng chưa dùng: " + esc(thayViec.map(function (x) { return (x.cu || "trống") + " → " + x.ten; }).join(", ")) + ")" : "") + "</label>" +
                (thieuViec.length > thayViec.length ? "<div class='b12-loi' style='margin-left:26px'>Còn " + (thieuViec.length - thayViec.length) + " việc không còn dòng trống trong mẫu (tối đa 23 việc).</div>" : "") +
                "<label><input type='checkbox' class='kt-dm' " + (dmCap.length ? "checked" : "disabled") + "> Cập nhật định mức/8h cho <b>" + dmCap.length + "</b> công việc</label>" +
                "<label><input type='checkbox' class='kt-cc' " + (cc.length ? "checked" : "disabled") + "> Đổ <b>" + cc.length + "</b> dòng chấm công tháng này vào Nhap NS (theo «loại chấm công» của việc ở màn Công việc: theo giờ → CC, theo sản lượng → NS; phần OT → CC.OT / NS.OT; ghi đè ngày trùng)</label>" +
                "<p style='color:var(--font-color,#8a94a3);margin-top:8px'>Tiền theo chấm công lao động tháng này: <b>" + so2(k.TienChamCong || 0, 0) + "</b> — đối chiếu ở sheet «" + TONG_HOP + "».</p>",
                [{ t: "<i class='fa fa-check'></i> Áp dụng", chinh: 1, f: function (hp) {
                    apKeThua(hp.querySelector(".kt-ns").checked ? moiNS : [], hp.querySelector(".kt-dm").checked ? dmCap : [], hp.querySelector(".kt-cc").checked ? cc : [], nMax,
                        hp.querySelector(".kt-viec").checked ? thayViec : [], hp.querySelector(".kt-don").checked ? capDon : []);
                } }]);
            if (sauTao === true && !moiNS.length && !dmCap.length && !cc.length && !thayViec.length) h.remove();
        }).catch(function (e) { cho(); thongBao(e, true); });
    }
    function apKeThua(moiNS, dmCap, cc, nMax, thayViec, capDon, tuMo) {
        var O = [], r = 3 + nMax, tenViec = {};
        dongViecStart().forEach(function (d) { if (d.ten) tenViec[khoaViec(d.ten)] = d.ten; });
        (thayViec || []).forEach(function (x) { O.push(x.ten ? { S: "Start", D: "B" + x.r, V: x.ten } : { S: "Start", D: "B" + x.r, V: "-", K: "e" }, { S: "Start", D: "C" + x.r, V: x.dm ? String(x.dm) : (x.ten ? null : "-"), K: x.dm || x.ten ? "n" : "e" }, { S: "Start", D: "D" + x.r, V: x.dv || (x.ten ? null : "-"), K: x.dv || x.ten ? "s" : "e" }); if (x.ten) tenViec[khoaViec(x.ten)] = x.ten; });
        moiNS.forEach(function (x) {
            r++; if (r > 103) return;
            O.push({ S: "Start", D: "G" + r, V: x.ten }, { S: "Start", D: "H" + r, V: LOAI_NV[x.loai] || "Thời vụ" }, { S: "Start", D: "K" + r, V: String(x.hsOT || 1.3), K: "n" }, { S: "Start", D: "L" + r, V: String(x.hsCN || 1.3), K: "n" }, { S: "_NS", D: "G" + r, V: x.id },
                { S: "_NS", D: "K" + r, V: String(x.hsOT || 1.3) }, { S: "_NS", D: "L" + r, V: String(x.hsCN || 1.3) });   // _NS!J/K/L = giá trị lấy từ cấu hình (để biết ô nào đã sửa tay)
            if (x.don) O.push({ S: "Start", D: "J" + r, V: String(x.don), K: "n" }, { S: "_NS", D: "J" + r, V: String(x.don) });
        });
        (capDon || []).forEach(function (x) { [["don", "J"], ["hsOT", "K"], ["hsCN", "L"]].forEach(function (q) { if (x[q[0]]) O.push({ S: "Start", D: q[1] + x.r, V: String(x[q[0]]), K: "n" }, { S: "_NS", D: q[1] + x.r, V: String(x[q[0]]) }); }); if (x.id && !st.ngoai.ns["G" + x.r]) O.push({ S: "_NS", D: "G" + x.r, V: x.id }); });
        dmCap.forEach(function (x) { O.push({ S: "Start", D: "C" + x.r, V: String(x.dm), K: "n" }); if (x.dv && !st.so.o("Start", x.r, 4)) O.push({ S: "Start", D: "D" + x.r, V: x.dv }); });
        if (cc.length) { var dbo = oDongBo(cc, !tuMo, moiNS, nMax); O = O.concat(dbo.O); if (dbo.thieu) thongBao(dbo.thieu + " dòng chấm công không khớp nhân sự trong Start hoặc quá 4 việc/ngày — bỏ qua.", true); }
        if (!O.length) return;
        api("luu", { SoId: st.du.Id, O: O, HanhDong: "ke-thua", GhiChu: (tuMo ? "Tự áp cấu hình Nhân sự dự án: " : "Kế thừa: ") + moiNS.length + " nhân sự, " + (thayViec || []).length + " việc mới, " + dmCap.length + " định mức, " + (capDon || []).length + " mức công, " + cc.length + " dòng chấm công lao động" })
            .then(function (r) { thongBao((tuMo ? "Đã tự áp cấu hình «Nhân sự dự án» (" + moiNS.length + " người mới, " + (capDon || []).length + " mức công/hệ số, " + ((thayViec || []).length + dmCap.length) + " việc/định mức) và tính lại — " : "Đã kế thừa ") + (r && r.SoO || 0) + " ô."); st.keThuaDL = null; st.daDongBo = tuMo ? st.du.Id : null; moLai().then(tuMo ? function () { return napKeThua().then(apChenh); } : tuDongBo); }).catch(function (e) { st.daDongBo = null; thongBao(e, true); });
    }
    /* ---------- ĐỒNG BỘ khai báo kết quả từ chấm công (Chấm công nhân sự dự án / chấm công nhanh đã duyệt) → «Nhap NS» ----------
       Mỗi ngày lưu «dấu» nội dung chấm công ở ô B1 của ngày (NS:yyyy-mm-dd!B1). Chỉ ngày có dấu khác (chấm công mới / sửa / xoá) mới ghi lại;
       ngày không đổi giữ nguyên phần đã sửa tay trong sổ. Ghi có lịch sử (lần «dong-bo-cham-cong»), phục hồi được; sổ đã chốt không đồng bộ. */
    function dauNgay(rows) {
        var t = rows.map(function (x) { return [(x.NhanSuId || "").toLowerCase(), chuanTen(x.HoTen), khoaViec(x.CongViec || ""), +x.LoaiChamCongId || 1, x.TGian || 0, x.KLuong || 0, x.OT_TGian || 0, x.OT_KLuong || 0].join("|"); }).sort().join(";");
        var h = 2166136261; for (var i = 0; i < t.length; i++) { h ^= t.charCodeAt(i); h = Math.imul(h, 16777619) >>> 0; }
        return "cc4" + h.toString(36) + "." + rows.length;   // cc3 (04/12): xếp CV theo việc làm nhiều nhất + cấu hình người, xoá theo chấm công đã xoá → các ngày cũ đồng bộ lại 1 lần
    }
    function oDongBo(cc, tatCa, moiNS, nMax) {
        var O = [], thieu = 0, ngaySua = [], tenViec = {};
        dongViecStart().forEach(function (d) { if (d.ten) tenViec[khoaViec(d.ten)] = d.ten; });
        var dong = {}; for (var k = 1; k <= 100; k++) { var t = st.so.sh.Start.o.get(CT.key(3 + k, 7)); if (t !== undefined) dong[chuanTen(t)] = k; var id = (st.ngoai.ns["G" + (3 + k)] || "").toLowerCase(); if (id) dong[id] = k; }
        (moiNS || []).forEach(function (x, i) { dong[x.id] = nMax + 1 + i; dong[chuanTen(x.ten)] = nMax + 1 + i; });
        var theoNgay = {}; cc.forEach(function (x) { if (x.Ngay) (theoNgay[x.Ngay] = theoNgay[x.Ngay] || []).push(x); });
        // ngày đã đồng bộ từ chấm công (dấu «cc…») mà nay chấm công bị xoá hết → làm trống theo chấm công
        var thangSo = st.du && st.du.Thang ? st.du.Thang.slice(0, 7) : "";
        Object.keys(st.dulieu.ngay || {}).forEach(function (iso) { if (!theoNgay[iso] && iso.slice(0, 7) === thangSo && /^cc/.test(String(st.dulieu.ngay[iso].B1 || ""))) theoNgay[iso] = []; });
        // thứ tự ô CV1–CV4 của mỗi người: việc làm nhiều ngày nhất trong tháng trước, rồi theo cấu hình → mỗi ô CV giữ ổn định một việc
        var tanSuat = {}; cc.forEach(function (x) { var kk1 = dong[(x.NhanSuId || "").toLowerCase()] || dong[chuanTen(x.HoTen)]; if (!kk1) return; var t1 = tanSuat[kk1] = tanSuat[kk1] || {}, kv1 = khoaViec(x.CongViec || ""); if (x.TGian || x.KLuong) t1[kv1] = (t1[kv1] || 0) + 1; if (x.OT_TGian || x.OT_KLuong) t1[kv1 + "#ot"] = (t1[kv1 + "#ot"] || 0) + 1; });
        var oViec = {}; Object.keys(dong).forEach(function (key) { var kk0 = dong[key]; if (!oViec[kk0]) oViec[kk0] = viecCuaK(kk0).map(khoaViec); });
        (moiNS || []).forEach(function (x, i) { var ng = ((st.keThuaDL || {}).NhanSu || []).filter(function (y) { return (y.NhanSuId || "").toLowerCase() === x.id; })[0]; if (ng) oViec[nMax + 1 + i] = (ng.CongViec || []).map(function (c) { return khoaViec(c.TenGoi); }); });
        Object.keys(tanSuat).forEach(function (kk1) { var ts = tanSuat[kk1], ds1 = (oViec[kk1] || []).slice(); Object.keys(ts).forEach(function (kv1) { if (ds1.indexOf(kv1) < 0) ds1.push(kv1); });
            oViec[kk1] = ds1.map(function (kv1, i) { return [kv1, i]; }).sort(function (a, b) { return ((ts[b[0]] || 0) - (ts[a[0]] || 0)) || (a[1] - b[1]); }).map(function (a) { return a[0]; }); });
        Object.keys(theoNgay).sort().forEach(function (iso) {
            var rows = theoNgay[iso], s = "NS:" + iso, dau = dauNgay(rows), cu = (st.dulieu.ngay[iso] || {});
            if (!tatCa && cu.B1 === dau) return;
            ngaySua.push(iso);
            var dem = {}, ghi = {}, boNgay = 0;
            rows.forEach(function (x) {
                var kk = dong[(x.NhanSuId || "").toLowerCase()] || dong[chuanTen(x.HoTen)]; if (!kk) { thieu++; boNgay++; return; }
                var coDm = +x.LoaiChamCongId === 2, viec = tenViec[khoaViec(x.CongViec || "")] || x.CongViec || "";
                function them(tg, loai, kl) {
                    var dung = dem[kk] = dem[kk] || [false, false, false, false], i = (oViec[kk] || viecCuaK(kk).map(khoaViec)).indexOf(khoaViec(viec) + (/OT$/.test(loai) ? "#ot" : ""));   // phần OT của việc giữ ô CV riêng
                    if (!(i >= 0 && i < 4 && !dung[i])) i = dung.indexOf(false);   // việc ngoài cấu hình / OT cùng việc → ô CV trống đầu tiên
                    if (i < 0) { thieu++; return; } dung[i] = true; var rr = 36 + (kk - 1) * 4 + i; ghi["D" + rr] = tg ? String(tg) : null; ghi["E" + rr] = loai; ghi["F" + rr] = viec; ghi["G" + rr] = kl ? String(kl) : null; }
                if (x.TGian || x.KLuong) them(x.TGian, coDm ? "NS" : "CC", x.KLuong);
                if (x.OT_TGian || x.OT_KLuong) them(x.OT_TGian, coDm ? "NS.OT" : "CC.OT", x.OT_KLuong);
            });
            // xoá dòng cũ của những người có chấm công ngày này + khối tổng giữ từ file → tính lại theo công thức
            Object.keys(cu).forEach(function (a) { var d = CT.diaChi(a); if (!d) return; var kk2 = d.r >= 36 ? Math.floor((d.r - 36) / 4) + 1 : 0; if ((d.r <= 33 && d.c >= 4 && d.c <= 7) || (kk2 && (dem[kk2] !== undefined || /^cc/.test(String(cu.B1 || ""))) && d.c >= 4 && d.c <= 7 && ghi[a] === undefined)) O.push({ S: s, D: a, V: null, K: "s" }); });
            Object.keys(ghi).forEach(function (a) { var laSo = /^[DG]/.test(a); O.push({ S: s, D: a, V: ghi[a], K: laSo ? "n" : "s" }); });
            // ngày còn dòng chưa khớp nhân sự: KHÔNG đóng dấu → lần mở sau (sau khi «Kế thừa» thêm người) đồng bộ lại
            O.push({ S: s, D: "A1", V: "1", K: "n" }, { S: s, D: "B1", V: boNgay ? null : dau, K: "s" });
        });
        return { O: O, thieu: thieu, ngay: ngaySua };
    }
    // GHI NGƯỢC: dòng CV1–CV4 của người·ngày vừa sửa → bảng công «Chấm công nhân sự dự án» (một nguồn dữ liệu)
    function ghiChamCong(dsNgay, nguoiTheoNgay) {
        return napKeThua().then(function (k) {
            k = k || {}; var viecId = {}; (k.CongViec || []).forEach(function (c) { if (c.Id) viecId[khoaViec(c.TenGoi)] = c.Id; });
            var nsTheoTen = {}; (k.NhanSu || []).forEach(function (x) { nsTheoTen[chuanTen(x.HoTen)] = x.NhanSuId; });
            var boQua = [], chuoi = Promise.resolve(), tong = 0;
            dsNgay.forEach(function (iso) {
                var o = st.dulieu.ngay[iso] || {}, Nguoi = [];
                Object.keys(nguoiTheoNgay[iso] || {}).forEach(function (kk) {
                    kk = +kk; var ten = st.so.sh.Start.o.get(CT.key(3 + kk, 7)), id = st.ngoai.ns["G" + (3 + kk)] || nsTheoTen[chuanTen(ten)];
                    if (!id) { boQua.push((ten || "dòng " + kk) + " (chưa gắn hồ sơ nhân sự)"); return; }
                    var Dong = [], loi = false;
                    for (var i = 0; i < 4; i++) {
                        var rr = 36 + (kk - 1) * 4 + i, tg = +o["D" + rr] || 0, loai = String(o["E" + rr] || "").toUpperCase(), viec = o["F" + rr], kl = +o["G" + rr] || 0;
                        if (!viec || (!tg && !kl)) continue;
                        var cid = viecId[khoaViec(viec)]; if (!cid) { boQua.push(ten + ": «" + viec + "» chưa có trong danh mục Công việc"); loi = true; break; }
                        var ot = /\.OT$/.test(loai);
                        Dong.push({ CongViecId: cid, TGian: ot ? 0 : tg, OT_TGian: ot ? tg : 0, KLuong: ot ? 0 : kl, OT_KLuong: ot ? kl : 0 });
                    }
                    if (!loi) Nguoi.push({ NhanSuId: id, Dong: Dong });
                });
                if (!Nguoi.length) return;
                chuoi = chuoi.then(function () { return api("ghicc", { SoId: st.du.Id, Ngay: iso, Nguoi: Nguoi }).then(function (r) { tong += (r && r.SoGhi || 0); }); });
            });
            return chuoi.then(function () {
                if (tong) thongBao("Đã ghi " + tong + " dòng việc vào «Chấm công nhân sự dự án».");
                if (boQua.length) thongBao("Chưa ghi sang chấm công: " + boQua.slice(0, 3).join("; ") + (boQua.length > 3 ? "…" : ""), true);
                st.keThuaDL = null; st.daDongBo = null;   // đọc lại chấm công + cập nhật dấu ngày
            }, function (e) { thongBao("Chưa ghi được sang chấm công: " + e, true); });
        });
    }
    // gọi khi mở sổ (chưa chốt + có quyền sửa), mỗi sổ một lần mỗi lần mở: cấu hình «Nhân sự dự án» (người, mức công, hệ số OT/CN, việc, định mức)
    // đã có từ tháng trước / mới đổi → tự đưa vào sổ, kèm kết quả chấm công ngày mới/đổi → công thức tự tính. Không cần bấm «Kế thừa».
    function tuDongBo() {
        if (!st || !st.du || st.khoa || !st.quyen.Sua || st.daDongBo === st.du.Id || st.daDongBo === "cho-ke-thua") return;   // tự lập: kế thừa xong mới đồng bộ
        st.daDongBo = st.du.Id; var soId = st.du.Id;
        Promise.all([napKeThua(), api("nhanluc", { SoId: soId }).catch(function () { return []; })]).then(function (kq) {
            if (!st.du || st.du.Id !== soId) return;
            var t = tinhKeThua(kq[0] || {}, kq[1] || []), cc = t.cc;
            var capTd = t.capDon.map(function (x) { return { r: x.r, id: x.id, don: x.donTuDong ? x.don : null, hsOT: x.hsOTTuDong ? x.hsOT : null, hsCN: x.hsCNTuDong ? x.hsCN : null }; }).filter(function (x) { return x.don || x.hsOT || x.hsCN; });
            if (t.moiNS.length || capTd.length || t.thayViec.length || t.dmCap.length) { apKeThua(t.moiNS, t.dmCap, cc, t.nMax, t.thayViec, capTd, true); return; }
            if (!cc.length) return apChenh();
            var r = oDongBo(cc, false, [], 0); if (!r.ngay.length) return apChenh();
            api("luu", { SoId: soId, O: r.O, HanhDong: "dong-bo-cham-cong", GhiChu: "Tự đồng bộ kết quả chấm công " + r.ngay.length + " ngày: " + r.ngay.map(function (d) { return d.slice(8) + "/" + d.slice(5, 7); }).join(", ") })
                .then(function (x) { thongBao("Đã đồng bộ kết quả chấm công " + r.ngay.length + " ngày vào sổ (" + (x && x.SoO || 0) + " ô)" + (r.thieu ? " — " + r.thieu + " dòng chưa khớp nhân sự (thiếu ở «Nhân sự dự án»)." : ".")); moLai().then(apChenh); })
                .catch(function (e) { thongBao("Chưa đồng bộ được chấm công: " + e, true); });
        });
    }
    /* ---------- CHÊNH MỨC CÔNG THEO VIỆC → «Phát sinh tăng / giảm» (Bang luong O:R) ----------
       Mẫu BM12 có một «Lương dự án / 8h» (Start!J) cho mỗi người; «Nhân sự dự án» cấu hình mức công riêng từng việc.
       Phần chênh = Σ theo việc (mức công việc − lương dự án) × khối lượng quy đổi ở «CP NC chi tiet» / «CP NC chi tiet CN»
       (cùng hệ số OT / CN như công thức mẫu) → tổng tiền của sổ khớp bảng công. Chỉ ghi vào ô Phát sinh còn trống hoặc do sổ tự ghi
       (nội dung «Chênh mức công theo việc»); lương dự án đã sửa tay thì không bù. */
    var ND_CHENH = "Theo chấm công: chênh mức công + thưởng thêm", ND_CU = ["Chênh mức công theo việc"];   // ô do sổ tự ghi (kể cả nhãn cũ)
    function laNdTuGhi(nd) { return nd === ND_CHENH || ND_CU.indexOf(nd) >= 0; }
    function tinhChenh() {
        var dl = st.keThuaDL || {}, kq = {};
        for (var k = 1; k <= CT.SO_NS_TOI_DA; k++) {
            if (!coNguoi(k)) continue;
            var r0 = 3 + k, id = (st.ngoai.ns["G" + r0] || "").toLowerCase(), ten = st.so.sh.Start.o.get(CT.key(r0, 7));
            var ng = (dl.NhanSu || []).filter(function (x) { return (id && (x.NhanSuId || "").toLowerCase() === id) || (!id && chuanTen(x.HoTen) === chuanTen(ten)); })[0];
            // thưởng thêm nhập ở «Chấm công nhân sự dự án» (sổ BM12 không có cột riêng) → cộng vào phát sinh
            var thuong = (dl.ChamCong || []).reduce(function (t, x) { return t + ((id && (x.NhanSuId || "").toLowerCase() === id) || (!id && chuanTen(x.HoTen) === chuanTen(ten)) ? (+x.TienThuongThem || 0) : 0); }, 0);
            var lda = +st.so.o("Start", r0, 10) || 0; if (!ng || !lda) { kq[k] = Math.round(thuong); continue; }
            var dau = st.ngoai.ns["J" + r0]; if (dau !== undefined && dau !== null && +dau !== lda) { kq[k] = Math.round(thuong); continue; }   // lương dự án sửa tay → giữ ý người sửa (chỉ cộng thưởng)
            var muc = {}; (ng.CongViec || []).forEach(function (c) { var kv = khoaViec(c.TenGoi); if (c.MucCong && muc[kv] === undefined) muc[kv] = +c.MucCong; });   // mức hiệu lực trước (SP đã sắp)
            if (!Object.keys(muc).some(function (kv) { return muc[kv] !== lda; })) { kq[k] = Math.round(thuong); continue; }
            var hsOT = +st.so.o("Start", r0, 11) || 1, hsCN = +st.so.o("Start", r0, 12) || 1, chenh = 0;
            ["CP NC chi tiet", "CP NC chi tiet CN"].forEach(function (sh) {
                var e4 = +st.so.o(sh, 4, 5) || 1, cn = sh === "CP NC chi tiet CN";
                for (var t = 0; t < 4; t++) {
                    var r = 9 + (k - 1) * 4 + t, nhan = t < 2 ? 1 : (cn ? hsCN : hsOT);
                    for (var c = 6; c <= 57; c++) {
                        var v = st.so.o(sh, r, c); if (typeof v !== "number" || !v) continue;
                        var tg = /^TG/.test(String(st.so.o(sh, 3, c) || "")), viec = st.so.o(sh, 2, tg ? c - 1 : c), m = muc[khoaViec(viec)];
                        if (m === undefined) continue;   // việc chưa cấu hình mức công cho người → giữ lương dự án
                        var co = t % 2 === 0 ? (tg ? 0 : v * (+st.so.o(sh, 6, c) || 0)) : (tg ? e4 / 8 * v : 0);
                        chenh += (m - lda) * co * nhan;
                    }
                }
            });
            kq[k] = Math.round(chenh + thuong);
        }
        return kq;
    }
    function apChenh() {
        if (!st || !st.du || st.khoa || !st.quyen.Sua || !st.keThuaDL) return;
        var soId = st.du.Id, kq = tinhChenh(), O = [], n = 0;
        Object.keys(kq).forEach(function (k) {
            var r = 6 + +k, v = kq[k], o = st.so.o("Bang luong", r, 15), q = st.so.o("Bang luong", r, 17);
            var laTang = v > 0, laGiam = v < 0;
            function ghi(cN, cV, co, gt) {   // cN: ô nội dung, cV: ô giá trị; chỉ đụng ô trống hoặc do sổ tự ghi
                var nd = st.so.o("Bang luong", r, cN); if (nd && !laNdTuGhi(nd)) return;
                var cu = +st.so.o("Bang luong", r, cV) || 0, moi = co ? gt : 0;
                if (co && (nd !== ND_CHENH || Math.abs(cu - moi) > 0.5)) { O.push({ S: "Bang luong", D: CT.colChu(cN) + r, V: ND_CHENH }, { S: "Bang luong", D: CT.colChu(cV) + r, V: String(moi), K: "n" }); n++; }
                else if (!co && laNdTuGhi(nd)) { O.push({ S: "Bang luong", D: CT.colChu(cN) + r, V: null }, { S: "Bang luong", D: CT.colChu(cV) + r, V: null, K: "n" }); n++; }
            }
            ghi(15, 16, laTang, v); ghi(17, 18, laGiam, v);
        });
        if (!O.length) return;
        return api("luu", { SoId: soId, O: O, HanhDong: "chenh-muc-cong", GhiChu: "Tự bù chênh mức công theo việc («Nhân sự dự án») cho " + n + " ô phát sinh" })
            .then(function (x) { thongBao("Đã bù chênh mức công theo việc vào «Phát sinh tăng/giảm» Bảng lương (" + (x && x.SoO || 0) + " ô)."); return moLai(); })
            .catch(function (e) { thongBao("Chưa bù được chênh mức công: " + e, true); });
    }
    // việc theo người (Nhân sự dự án) cho ô chọn «Nội dung» CV1–CV4: việc của người đó lên đầu
    function viecCuaDong(r) { return viecCuaK(Math.floor((r - 36) / 4) + 1); }
    // nhãn cột C (CV1–CV4) = việc thật trong ô đó: «Nhap NS» theo ngày đang xem; «Nang suat» khi cả tháng ô đó chỉ một việc;
    // ô chưa có dữ liệu → việc theo cấu hình người; ô có nhiều việc khác nhau trong tháng → giữ «CVn» như mẫu
    function nhanCV(ten, r) {
        var ng = st.dulieu.ngay || {};
        if (ten === "Nhap NS") { var n = st.so.o("Nhap NS", 32, 6), o = typeof n === "number" ? ng[CT.isoCua(n)] : null; if (o && o["F" + r]) return o["F" + r]; }
        if (!st.nhanCV || st.nhanCV.du !== st.dulieu) {
            var m = { du: st.dulieu, v: {} };
            Object.keys(ng).forEach(function (iso) { var o = ng[iso]; Object.keys(o).forEach(function (a) { if (!/^F\d+$/.test(a) || +a.slice(1) < 36 || !o[a]) return; var t = m.v[a.slice(1)] = m.v[a.slice(1)] || {}; t[khoaViec(o[a])] = o[a]; }); });
            st.nhanCV = m;
        }
        var ds = st.nhanCV.v[r], ks = ds ? Object.keys(ds) : [];
        if (ks.length === 1) return ds[ks[0]];
        if (ks.length > 1) return null;
        return viecCuaDong(r)[(r - 36) % 4] || null;
    }
    function viecCuaK(k) {
        var id = (st.ngoai.ns["G" + (3 + k)] || "").toLowerCase(), ten = st.so.sh.Start.o.get(CT.key(3 + k, 7)), dl = st.keThuaDL || {};
        var ng = (dl.NhanSu || []).filter(function (x) { return (id && (x.NhanSuId || "").toLowerCase() === id) || (!id && ten && chuanTen(x.HoTen) === chuanTen(ten)); })[0];
        return ng ? (ng.CongViec || []).map(function (c) { return c.TenGoi; }).filter(Boolean) : [];
    }

    /* ---------- NHẬP FILE BM12 (.xlsm/.xlsx) ---------- */
    function docXlsx(buf) {
        return jszip3().then(function (Z) { return Z.loadAsync(buf); }).then(function (z) {
            var p = { z: z };
            return Promise.all([z.file("xl/workbook.xml").async("string"), z.file("xl/_rels/workbook.xml.rels").async("string"), z.file("xl/sharedStrings.xml") ? z.file("xl/sharedStrings.xml").async("string") : ""]).then(function (a) {
                p.sheets = {}; var re = /<sheet [^>]*name="([^"]+)"[^>]*r:id="(rId\d+)"/g, m;
                while ((m = re.exec(a[0]))) { var t = new RegExp('Id="' + m[2] + '"[^>]*Target="([^"]+)"').exec(a[1]) || new RegExp('Target="([^"]+)"[^>]*Id="' + m[2] + '"').exec(a[1]); if (t) p.sheets[m[1].replace(/&amp;/g, "&")] = "xl/" + t[1].replace(/^\/?xl\//, ""); }
                p.sst = []; var rs = /<si>([\s\S]*?)<\/si>/g, x; while ((x = rs.exec(a[2]))) p.sst.push(xmlChu(x[1]));
                return p;
            });
        });
    }
    function xmlChu(s) { var out = "", re = /<t[^>]*>([\s\S]*?)<\/t>/g, m; while ((m = re.exec(s))) out += m[1]; return out.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&#(\d+);/g, function (q, n) { return String.fromCharCode(+n); }).replace(/&#x([0-9a-f]+);/gi, function (q, n) { return String.fromCharCode(parseInt(n, 16)); }).replace(/&amp;/g, "&")
        .replace(/_x([0-9A-F]{4})_/g, function (q, n) { return String.fromCharCode(parseInt(n, 16)); }).replace(/\r\n?/g, "\n"); }   // như Excel: thoát _xHHHH_, chuẩn XML \r\n → \n
    function docSheet(p, ten) {
        var f = p.sheets[ten] && p.z.file(p.sheets[ten]); if (!f) return Promise.resolve({});
        return f.async("string").then(function (x) {
            var o = {}, re = /<c r="([A-Z]+\d+)"([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g, m;
            while ((m = re.exec(x))) {
                var body = m[3] || ""; if (/<f[ >\/]/.test(body)) continue;
                var v = /<v>([\s\S]*?)<\/v>/.exec(body), t = /t="(\w+)"/.exec(m[2]); t = t && t[1];
                if (t === "inlineStr") { o[m[1]] = xmlChu(body); continue; }
                if (!v) continue;
                o[m[1]] = t === "s" ? p.sst[+v[1]] : t === "str" ? xmlChu("<t>" + v[1] + "</t>") : t === "b" ? v[1] === "1" : t === "e" ? null : +v[1];
            }
            return o;
        });
    }
    function laNgayO(ten, a) { return (ten === "Bieu do" && /^(B2|D2)$/.test(a)) || (ten === "BC Tong hop" && /^(H4|K2|K3|K4|I2|I3)$/.test(a)) || (ten === "Bang luong" && /^(H2|K2)$/.test(a)) || (ten === "Tra cuu" && /^(D3|H3)$/.test(a)) || (ten === "Theo doi chi phi" && /^C\d+$/.test(a)); }
    function nhapFile(file) {
        if (!st.du || !duocSua()) return;
        cho("Đang đọc file " + file.name + "…");
        var fr = new FileReader();
        fr.onload = function () {
            docXlsx(fr.result).then(function (p) {
                var ds = Object.keys(MAU.nhap).filter(function (s) { return s !== "Nhap NS"; });
                return Promise.all(ds.map(function (s) { return docSheet(p, s); }).concat([docSheet(p, "Nang suat"), docSheet(p, "Nhap NS"), docSheet(p, "Log")])).then(function (kq) {
                    var O = [], k;
                    ds.forEach(function (s, i) {
                        var o = kq[i];
                        Object.keys(o).forEach(function (a) { var d = CT.diaChi(a); if (!trongVung(d.r, d.c, MAU.nhap[s])) return; var v = o[a]; if (v === null || v === "") return;
                            if (typeof v === "number" && laNgayO(s, a)) O.push({ S: s, D: a, V: CT.isoCua(v), K: "d" }); else { var g = giaTriLuu(v); O.push({ S: s, D: a, V: g.V, K: g.K }); } });
                    });
                    // năng suất: mỗi khối 4 cột có ngày ở hàng 33 → 1 ngày (giữ nguyên khối tổng hàng 1–33 như file)
                    var ns = kq[ds.length], soNgay = 0;
                    for (var i = 0; i < CT.SO_NGAY_TOI_DA; i++) {
                        var c0 = 4 + 4 * i, dn = ns[CT.colChu(c0) + "33"]; if (typeof dn !== "number" || !dn) continue;
                        var s2 = "NS:" + CT.isoCua(dn); soNgay++; O.push({ S: s2, D: "A1", V: "1", K: "n" });
                        Object.keys(ns).forEach(function (a) { var d = CT.diaChi(a); if (d.c < c0 || d.c >= c0 + 4 || d.r === 34 || d.r === 35) return; var v = ns[a]; if (v === null || v === "") return; var g = giaTriLuu(v); O.push({ S: s2, D: CT.colChu(4 + d.c - c0) + d.r, V: g.V, K: g.K }); });
                    }
                    var nn = kq[ds.length + 1]; if (typeof nn.F32 === "number") O.push({ S: "Nhap NS", D: "F32", V: CT.isoCua(nn.F32), K: "d" });
                    // sheet «Log» của file = nhật ký thao tác gốc (thời điểm cập nhật năng suất từng ngày, lưu, cập nhật nhân sự, máy, người) → giữ nguyên
                    var lg = kq[ds.length + 2], soLog = 0;
                    Object.keys(lg).forEach(function (a) { var d = CT.diaChi(a); if (!d || d.r < 2 || d.c > 6) return; var v = lg[a]; if (v === null || v === "") return;
                        if (d.c === 1) soLog++;
                        if (d.c === 3 && typeof v === "number") O.push({ S: "Log", D: a, V: CT.isoCua(v), K: "d" }); else { var g = giaTriLuu(v); O.push({ S: "Log", D: a, V: g.V, K: g.K }); } });
                    // ô trống trong file nhưng sổ đang có → xoá (file là bản đầy đủ)
                    var co = {}; O.forEach(function (x) { co[x.S + "!" + x.D] = 1; });
                    (st.du.O || []).forEach(function (x) { if (x.S !== "_NS" && !co[x.S + "!" + x.D]) O.push({ S: x.S, D: x.D, V: null, K: "s" }); });
                    cho();
                    if (!confirm("File " + file.name + ": " + O.length + " ô, " + soNgay + " ngày năng suất" + (soLog ? ", " + soLog + " dòng nhật ký (sheet Log)" : "") + ". Ghi vào sổ (có lịch sử, phục hồi được)?")) return;
                    cho("Đang ghi…");
                    return api("luu", { SoId: st.du.Id, O: O, HanhDong: "nhap-file", GhiChu: "Nhập file " + file.name }).then(function (r) { cho(); thongBao("Đã nhập " + (r && r.SoO || 0) + " ô từ file."); st.dulieu = null; st.sheetNgay = null; moLai(); });
                });
            }).catch(function (e) { cho(); thongBao("Không đọc được file: " + (e && e.message || e), true); });
        };
        fr.readAsArrayBuffer(file);
    }

    /* ---------- EXPORT .xlsx đúng mẫu BM12 ---------- */
    function xmlEsc(s) { return String(s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }).replace(/[\x00-\x08\x0B\x0C\x0E-\x1F]/g, ""); }
    function oXml(a, sAttr, f, v, laCT) {
        var fx = f || "";
        if (v === null || v === undefined || (v === "" && !laCT)) return "<c r=\"" + a + "\"" + sAttr + (fx ? ">" + fx + "</c>" : "/>");
        if (CT.laLoi(v)) return "<c r=\"" + a + "\"" + sAttr + " t=\"e\">" + fx + "<v>" + v.e + "</v></c>";
        if (typeof v === "boolean") return "<c r=\"" + a + "\"" + sAttr + " t=\"b\">" + fx + "<v>" + (v ? 1 : 0) + "</v></c>";
        if (typeof v === "number") return "<c r=\"" + a + "\"" + sAttr + ">" + fx + "<v>" + (isFinite(v) ? +v.toPrecision(15) : 0) + "</v></c>";
        if (laCT) return "<c r=\"" + a + "\"" + sAttr + " t=\"str\">" + fx + "<v>" + xmlEsc(v) + "</v></c>";
        return "<c r=\"" + a + "\"" + sAttr + " t=\"inlineStr\"><is><t xml:space=\"preserve\">" + xmlEsc(v) + "</t></is></c>";
    }
    function ghiSheet(x, ten) {
        var so = st.so, s = so.sh[ten];
        // các ô giá trị (nhập + dẫn xuất) theo hàng
        var theoHang = {}; s.o.forEach(function (v, k) { var r = Math.floor(k / CT.CMAX); (theoHang[r] = theoHang[r] || {})[k % CT.CMAX] = 1; });
        var daCo = {};
        x = x.replace(/<row r="(\d+)"([^>]*?)(?:\/>|>([\s\S]*?)<\/row>)/g, function (m0, rs, attrs, body) {
            var r = +rs; daCo[r] = 1; var cs = [], coCot = {};
            (body || "").replace(/<c r="([A-Z]+)(\d+)"([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g, function (c0, col, rr, ca, cb) {
                var c = CT.colNum(col), sA = (/ s="\d+"/.exec(ca) || [""])[0], f = cb && (/<f[^>]*\/>|<f[^>]*>[\s\S]*?<\/f>/.exec(cb) || [null])[0];
                coCot[c] = 1;
                if (f && so.laDe(ten, r, c)) cs.push([c, oXml(col + r, sA, "", so.o(ten, r, c), false)]);   // 07/12: ô sửa tay → ghi giá trị
                else if (f) cs.push([c, oXml(col + r, sA, f, so.o(ten, r, c), true)]);
                else { var v = s.o.get(CT.key(r, c)); cs.push([c, oXml(col + r, sA, "", v === undefined ? null : v, false)]); }
                return c0;
            });
            var them = theoHang[r] ? Object.keys(theoHang[r]).map(Number).filter(function (c) { return !coCot[c]; }) : [];
            them.forEach(function (c) { cs.push([c, oXml(CT.colChu(c) + r, "", "", s.o.get(CT.key(r, c)), false)]); });
            if (them.length) cs.sort(function (a, b) { return a[0] - b[0]; });
            var at = them.length ? attrs.replace(/ spans="[^"]*"/, "") : attrs;
            return "<row r=\"" + r + "\"" + at + (cs.length ? ">" + cs.map(function (z) { return z[1]; }).join("") + "</row>" : "/>");
        });
        // hàng chưa có trong mẫu
        var thieu = Object.keys(theoHang).map(Number).filter(function (r) { return !daCo[r]; }).sort(function (a, b) { return a - b; });
        if (thieu.length) {
            x = x.replace(/<sheetData\/>/, "<sheetData></sheetData>");
            thieu.forEach(function (r) {
                var row = "<row r=\"" + r + "\">" + Object.keys(theoHang[r]).map(Number).sort(function (a, b) { return a - b; }).map(function (c) { return oXml(CT.colChu(c) + r, "", "", s.o.get(CT.key(r, c)), false); }).join("") + "</row>";
                var re = new RegExp("<row r=\"(\\d+)\""), pos = -1, idx = 0, all = /<row r="(\d+)"/g, mm;
                while ((mm = all.exec(x))) { if (+mm[1] > r) { pos = mm.index; break; } }
                if (pos < 0) pos = x.indexOf("</sheetData>");
                x = x.slice(0, pos) + row + x.slice(pos); void re; void idx;
            });
        }
        return x;
    }
    function sheetTongHopXml() {
        var so = st.so, s = so.sh[TONG_HOP], h = ["<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\"><cols>"];
        Object.keys(s.m.cw).forEach(function (c) { var n = CT.colNum(c); h.push("<col min=\"" + n + "\" max=\"" + n + "\" width=\"" + s.m.cw[c] + "\" customWidth=\"1\"/>"); });
        h.push("</cols><sheetData>");
        for (var r = 1; r <= s.mr; r++) {
            var cs = [];
            for (var c = 1; c <= TH_COT.length; c++) {
                var k = CT.key(r, c), a = CT.colChu(c) + r;
                if (s.f.has(k)) { var fm = so.congThuc(TONG_HOP, r, c).slice(1); cs.push(oXml(a, "", "<f>" + xmlEsc(fm) + "</f>", so.o(TONG_HOP, r, c), true)); }
                else if (s.o.has(k)) cs.push(oXml(a, "", "", s.o.get(k), false));
            }
            if (cs.length) h.push("<row r=\"" + r + "\">" + cs.join("") + "</row>");
        }
        h.push("</sheetData></worksheet>"); return h.join("");
    }
    // sheet «Log» khi xuất: dòng gốc từ file giữ nguyên, nối thêm mỗi lần thao tác trên hệ thống (cũ → mới) theo đúng cột của mẫu
    function ghiLogXuat(ds) {
        var L = st.so.sh.Log; if (!L) return;
        var r = 1;
        var o = (st.dulieu.o.Log) || {}; Object.keys(o).forEach(function (a) { var d = CT.diaChi(a); if (d && d.r > r && o[a] !== null && o[a] !== "") r = d.r; });
        var lan = {}, ds2 = [];
        (ds || []).slice().reverse().forEach(function (x) { if (lan[x.LanId]) { lan[x.LanId].n += x.Sheet ? 1 : 0; return; } lan[x.LanId] = { x: x, n: x.Sheet ? 1 : 0 }; ds2.push(lan[x.LanId]); });
        ds2.forEach(function (l) {
            r++; var x = l.x;
            L.o.set(CT.key(r, 1), soExcel(x.NgayTao)); L.o.set(CT.key(r, 2), "SmartBee: " + x.HanhDong);
            L.o.set(CT.key(r, 4), (x.GhiChu || "") + (l.n ? " (" + l.n + " ô)" : "")); L.o.set(CT.key(r, 5), "SmartBee"); L.o.set(CT.key(r, 6), x.NguoiTao || "");
        });
    }
    function xuat() {
        if (!st.so || !st.du) return;
        cho("Đang tạo file Excel chấm công dự án theo mẫu…");
        luuCho().then(function () { return api("ls", { SoId: st.du.Id, Top: 5000 }).then(ghiLogXuat, function () { }); })
            .then(function () { return Promise.all([jszip3(), fetch(XLSX_URL + "?v=1212ct").then(function (r) { if (!r.ok) throw "Không tải được mẫu BMChiTiet_mau.xlsx"; return r.arrayBuffer(); })]); })
            .then(function (a) { return a[0].loadAsync(a[1]); })
            .then(function (z) {
                return Promise.all([z.file("xl/workbook.xml").async("string"), z.file("xl/_rels/workbook.xml.rels").async("string"), z.file("[Content_Types].xml").async("string")]).then(function (a) {
                    var wb = a[0], rels = a[1], ctp = a[2], viec = [], re = /<sheet [^>]*name="([^"]+)"[^>]*r:id="(rId\d+)"/g, m;
                    while ((m = re.exec(wb))) {
                        (function (ten, rid) {
                            var t = new RegExp('Id="' + rid + '"[^>]*Target="([^"]+)"').exec(rels), duong = "xl/" + t[1];
                            viec.push(z.file(duong).async("string").then(function (x) { z.file(duong, ghiSheet(x, ten)); }));
                        })(m[1].replace(/&amp;/g, "&"), m[2]);
                    }
                    // thêm sheet «Tong hop» (tổng hợp số liệu) cuối sổ
                    var n = 1; while (z.file("xl/worksheets/sheet" + n + ".xml")) n++;
                    z.file("xl/worksheets/sheet" + n + ".xml", sheetTongHopXml());
                    var maxId = 0; rels.replace(/Id="rId(\d+)"/g, function (q, d) { maxId = Math.max(maxId, +d); });
                    var maxSid = 0; wb.replace(/sheetId="(\d+)"/g, function (q, d) { maxSid = Math.max(maxSid, +d); });
                    rels = rels.replace("</Relationships>", "<Relationship Id=\"rId" + (maxId + 1) + "\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet" + n + ".xml\"/></Relationships>");
                    wb = wb.replace("</sheets>", "<sheet name=\"" + TONG_HOP + "\" sheetId=\"" + (maxSid + 1) + "\" r:id=\"rId" + (maxId + 1) + "\"/></sheets>");
                    ctp = ctp.replace("</Types>", "<Override PartName=\"/xl/worksheets/sheet" + n + ".xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/></Types>");
                    z.file("xl/workbook.xml", wb); z.file("xl/_rels/workbook.xml.rels", rels); z.file("[Content_Types].xml", ctp);
                    return Promise.all(viec).then(function () { return z.generateAsync({ type: "blob", compression: "DEFLATE", compressionOptions: { level: 6 }, mimeType: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" }); });
                });
            })
            .then(function (blob) {
                cho(); var d = st.du, th = d.Thang.slice(5, 7), ma = (d.MaDuAn || "duan").replace(/[\\/:*?"<>|]/g, "-");
                var a = document.createElement("a"); a.href = URL.createObjectURL(blob); a.download = "BMChiTiet_" + ma + "_T" + +th + ".xlsx";   /* 12/12: tên tệp BMChiTiet_<mã dự án>_T<tháng>; 07/12: bỏ «HNV … SoHoa» của mẫu một dự án */
                document.body.appendChild(a); a.click();   // 12/12: hai lệnh này trước nằm lọt trong chú thích «//» → Export không tải tệp
                setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 2000);
            })
            .catch(function (e) { cho(); thongBao("Không xuất được: " + (e && e.message || e), true); });
    }

    /* ---------- liên kết chức năng liên quan (2 chiều) ---------- */
    var LIEN_KET = [
        ["Nhân sự dự án", "/NhanSuDuAn", "fa-users"], ["Chấm công nhân sự dự án", "/ChamCongNhanSuDuAn", "fa-user-clock"], ["Dữ liệu chấm công lao động", "/ChamCongNhanVien", "fa-fingerprint"],
        ["Bảng công", "/BangCong", "fa-calendar-check"], ["Bảng lương dự án", "/BangLuongChinhLy", "fa-money-check-alt"], ["Danh mục công việc", "/CongViec", "fa-tasks"],
        ["Quản lý dự án", "/QuanLyDuAn", "fa-project-diagram"], ["Chi phí dự án", "/ChiPhiDuAn/IndexNew", "fa-coins"], ["Kế hoạch chi phí", "/KeHoachChiPhi", "fa-clipboard-list"],
        ["Ghi nhận chi phí thực tế", "/GhiNhanChiPhiThucTeDuAn", "fa-receipt"], ["Kế toán", "/KeToan", "fa-calculator"], ["Thông tin nhân sự (thời vụ)", "/ThongTinNhanSu", "fa-id-card"]
    ];
    function menuLienKet(e) {
        var da = st && st.el.querySelector(".b12-da").value;
        menu({ clientX: e.clientX, clientY: e.clientY + 20 }, LIEN_KET.map(function (x) { return { t: x[0], ic: x[2], f: function () { window.open(x[1] + (da ? "?duAnId=" + da : ""), "_blank"); } }; }));
    }
    // nút «Sổ BM12» trên các màn liên quan (không sửa view từng màn): chèn vào thanh công cụ / tiêu đề trang
    var MAN = /^\/(NhanSuDuAn|ChamCongNhanSuDuAn|ChamCongNhanVien|ChamCongChinhLy|BangCong|BangLuongChinhLy|CongViec|QuanLyDuAn|ChiPhiDuAn|KeHoachChiPhi|GhiNhanChiPhiThucTeDuAn|KeToan|ThongTinNhanSu)(\/|$)/i;
    // 07/12: nhúng sổ đầu vùng nội dung trang (không mở cửa sổ); đang mở thì thu gọn
    function moNhung(duAnId, nut) {
        if (!duAnId) {   // dự án đang lọc trên trang (Chi phí dự án / Kế hoạch / Ghi nhận: #DuAnIdFilter) hoặc ?duAnId=
            var dl = window.$ && $("#DuAnIdFilter").data("kendoDropDownList"), q = new URLSearchParams(location.search), v = (dl && dl.value()) || q.get("duAnId") || q.get("DuAnId") || "";
            duAnId = /^[0-9a-f-]{36}$/i.test(v) && !/^0{8}-/.test(v) ? v : null;
        }
        var k = document.getElementById("sbB12Nhung");
        if (k && k.querySelector(".b12")) { if (st && st.nhung) dong(); if (!st) { k.remove(); if (nut) nut.classList.remove("on"); } return; }
        var vung = document.querySelector(".content-wrapper .content, main .content, main, .content-wrapper") || document.body;
        k = document.createElement("div"); k.id = "sbB12Nhung"; k.style.margin = "0 0 13px"; vung.insertBefore(k, vung.firstChild);
        mo({ duAnId: duAnId, vao: k }); if (nut) nut.classList.add("on");
        try { k.scrollIntoView({ block: "start", behavior: "smooth" }); } catch (z) { }
    }
    function ganNut() {
        if (!MAN.test(location.pathname) || document.querySelector(".b12-mo")) return;
        if (/^\/ThongTinNhanSu\/TongQuanNhanSu(\/|$)/i.test(location.pathname)) return;
        if (/^\/NhanSuDuAn(\/?$|\/Index)/i.test(location.pathname)) return;   // 10/12/2026 (chủ dự án bỏ mục 2): màn Nhân lực chỉ còn 1 nút «Mở chấm công dự án này» → màn gốc   // 06/12: màn tổng quan không có thanh công cụ → nút nổi đè số liệu; không gắn
        css();
        var noi = document.querySelector(".content-wrapper .content-header .breadcrumb, .page-title-box, .content-header h1, .card-header, .k-grid-toolbar, .page-header")
            || document.querySelector(".pj2-dau .pj2-nut");   // 06/12: Dự án, hợp đồng — hàng nút đầu trang (trước rơi xuống nút nổi đè danh sách)
        var b = document.createElement("button"); b.type = "button"; b.className = "b12-mo"; b.title = "Chấm công dự án — chấm công, năng suất, tính tiền nhân sự thời vụ dự án số hoá – chỉnh lý (giống file Excel BM12)";
        b.innerHTML = "<i class='fas fa-file-excel b12-xl'></i> Chấm công dự án";   // 07/12: nút đại diện kiểu Excel — bấm nhúng sổ ngay trong trang, bấm lại thu gọn
        b.onclick = function () { var q = new URLSearchParams(location.search), da = q.get("duAnId") || q.get("DuAnId") || q.get("id"); var cb = document.querySelector("[name='DuAnId'], #DuAnId, #duAnId"); var v = cb && (cb.value || (window.$ && $(cb).data("kendoComboBox") && $(cb).data("kendoComboBox").value())); moNhung((/^[0-9a-f-]{36}$/i.test(v || "") ? v : null) || (/^[0-9a-f-]{36}$/i.test(da || "") ? da : null), b); };
        // 05/12: thanh công cụ lưới có sẵn nhóm nút (vd «Xuất Excel» trong khối con rộng 100%) → đứng cùng nhóm đó, không rơi xuống dòng riêng
        var nutDau = noi && noi.matches(".k-grid-toolbar") ? noi.querySelector(".btn") : null;
        if (nutDau && nutDau.parentElement !== noi) { nutDau.parentElement.appendChild(b); b.style.marginLeft = "0"; }
        else if (noi && noi.matches(".pj2-nut")) { b.className = "btn btn-light border b12-mo"; noi.insertBefore(b, noi.querySelector(".btn-primary")); }   // cùng kiểu các nút đầu trang, nút chính vẫn cuối
        else if (noi) { noi.appendChild(b); b.style.marginLeft = "8px"; } else {
            // 06/12: chân trang (.main-footer) cố định ở đáy → nút nổi đặt TRÊN chân trang, không đè lên
            var ft = document.querySelector(".main-footer"), cs = ft && getComputedStyle(ft), hFt = (ft && cs.display !== "none" && cs.position === "fixed") ? ft.offsetHeight : 0;
            b.style.cssText = "position:fixed;right:13px;bottom:" + (hFt + 13) + "px;z-index:1040;box-shadow:0 6px 18px rgba(20,30,50,.15)"; document.body.appendChild(b);
        }
    }
    // 07/12: mở sổ «Chấm công dự án» NGAY DƯỚI dòng dự án trong danh sách (Ghi nhận chi phí / Kế hoạch chi phí…); bấm lại thu gọn
    function moDuoiDong(duAnId, nut, thang) {
        if (window.event) { try { window.event.stopPropagation(); } catch (z) { } }
        var tr = nut && nut.closest("tr"); if (!tr || !duAnId) return moNhung(duAnId, nut);
        var dangMo = nut.classList.contains("on");
        if (st) dong(); if (st) return;   // còn ô chưa lưu, người dùng không đồng ý đóng
        if (dangMo) return;
        // 07/12: hai nút xổ cạnh nhau — đang mở «Nhập nhanh sản lượng» dưới một dòng thì đóng trước (còn ô chưa lưu: hỏi, không đóng thì thôi)
        var SL = window.SBSanLuongNhanh; if (SL && SL.nhungDuAn && SL.nhungDuAn()) { SL.dong(); if (SL.nhungDuAn()) return; }
        css();
        var soCot = 0; [].forEach.call(tr.cells, function (c) { soCot += c.colSpan || 1; });
        var trN = document.createElement("tr"); trN.className = "b12-dongnhung";
        var td = document.createElement("td"); td.colSpan = Math.max(1, soCot); td.className = "b12-dongnhung-o";
        // dạng thẻ trên điện thoại: CSS thẻ của màn ép td cao cố định + overflow hidden (bộ chọn #id rất mạnh) → đặt thẳng trên phần tử
        [["height", "auto"], ["max-height", "none"], ["min-height", "0"], ["overflow", "visible"], ["white-space", "normal"]].forEach(function (x) { td.style.setProperty(x[0], x[1], "important"); trN.style.setProperty(x[0], x[1], "important"); });
        // 07/12 khuya (chủ dự án «các cửa sổ nhúng bỏ nền lót»): dòng chứa sổ không mang khung thẻ / nền / viền của lưới — chỉ còn chính khung sổ
        [["background", "transparent"], ["border", "0"], ["box-shadow", "none"], ["border-radius", "0"], ["padding", "0"], ["margin", "0 0 13px"]].forEach(function (x) { trN.style.setProperty(x[0], x[1], "important"); });
        [["background", "transparent"], ["border", "0"], ["box-shadow", "none"], ["padding", "0"]].forEach(function (x) { td.style.setProperty(x[0], x[1], "important"); });
        var k = document.createElement("div"); k.setAttribute("data-b12-dong", "1"); td.appendChild(k); trN.appendChild(td);
        ["click", "dblclick", "mousedown", "pointerdown", "keydown"].forEach(function (ev) { trN.addEventListener(ev, function (e) { e.stopPropagation(); }); });   // thao tác trong sổ không kích hoạt sự kiện dòng của lưới (mở popup Xem…)
        tr.parentNode.insertBefore(trN, tr.nextSibling);
        mo({ duAnId: duAnId, vao: k, thang: thang }); nut.classList.add("on");
        try { tr.scrollIntoView({ block: "start", behavior: "smooth" }); } catch (z) { }
    }
    window.SBBm12 = { mo: mo, dong: dong, nhung: moNhung, duoiDong: moDuoiDong };
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", function () { setTimeout(ganNut, 600); }); else setTimeout(ganNut, 600);
    // link sâu: ?bm12=1&duAnId=..&thang=yyyy-mm
    try { var q0 = new URLSearchParams(location.search); if (q0.get("bm12") === "nhung" && q0.get("duAnId") && document.querySelector("span.b12-mo[hidden]")) {   // 07/12: màn danh sách có nút từng dự án → mở dưới đúng dòng dự án (chờ lưới nạp ≤ 6 s), không thấy dòng thì nhúng đầu trang
        var idQ = q0.get("duAnId").toLowerCase(), lan = 0;
        (function cho1() { var n = [].filter.call(document.querySelectorAll(".b12-dongmo"), function (x) { return (x.getAttribute("onclick") || "").toLowerCase().indexOf(idQ) >= 0; })[0];
            if (n && n === cho1.n && n.isConnected) return moDuoiDong(idQ, n, q0.get("thang"));   // cùng một nút qua 2 lần dò (lưới đã nạp xong, không vẽ lại xoá mất sổ)
            cho1.n = n; if (++lan < 30) return setTimeout(cho1, 500); moNhung(idQ, null); })();
    } else if (q0.get("bm12")) setTimeout(function () { /* 08/12: mọi giá trị ?bm12=.. (kể cả =1) đều NHÚNG trong trang, KHÔNG nhảy cửa sổ nổi — nhúng vào vùng nội dung, không thấy mới để nổi */ var nh = document.querySelector(".content-wrapper .content, main .content, main, .content-wrapper"); mo({ duAnId: q0.get("duAnId"), thang: q0.get("thang"), vao: nh || undefined }); }, 800); } catch (z) { }
})();
