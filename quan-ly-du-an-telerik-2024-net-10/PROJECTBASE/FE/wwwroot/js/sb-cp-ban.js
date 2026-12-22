/* sb-cp-ban.js (06/12/2026) — khung chung 3 màn CHI PHÍ DỰ ÁN (Mo ta quy trinh chi phi.docx, mục II)
   Chủ dự án: «các màn chi phí chưa đầy đủ, dư thừa, không rõ ràng, quá xấu» · «lấp đầy, tránh khoảng trắng» ·
   «tiêu đề ngắn gọn, đúng ý nghĩa» · «bỏ nút liên kết không cần thiết».
   - SBCpBan.nav(man)        thay mọi nhóm nút liên kết cũ bằng MỘT thanh chuyển màn: Tổng quan · Kế hoạch · Ghi nhận
   - SBCpBan.ban(el)         bàn điều khiển «Chi phí dự án» (ChiPhiDuAn/IndexNew): 1 bộ số chung mọi dự án,
                             danh sách dự án (trái) ↔ chi tiết dự án đang chọn (phải), lấp đầy màn, cách chân trang 26px.
   Số liệu: POST /ChiPhiDuAn/LaiLoApi/khcp-ds | khcp-nguon | khcp-cv (sp_DUAN_KHCP_TheoDoi — cùng nguồn Lãi/lỗ, Điều hành).
   Không thêm API / quyền mới. Màu theo theme-*, icon không nền. Lương / lợi nhuận chỉ hiện khi BE trả MucXem ≥ 2. */
(function ($) {
    if (window.SBCpBan) return;
    var API = "/ChiPhiDuAn/LaiLoApi/";
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function tien(v) { return v == null || v === "" ? "—" : Math.round(+v).toLocaleString("vi-VN"); }
    function gon(v) {
        if (v == null || v === "") return "—"; var a = Math.abs(+v), s = +v < 0 ? "−" : "";
        if (!a) return "0";
        return a >= 1e9 ? s + (a / 1e9).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " tỷ" : a >= 1e6 ? s + (a / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " tr" : s + Math.round(a).toLocaleString("vi-VN");
    }
    function ngay(v) { if (!v) return ""; var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(v); return m ? m[3] + "/" + m[2] + "/" + m[1] : ""; }
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function goi(ten, data) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(data || {}), dataType: "json" })
            .then(function (r) { if (r && r.Success) return r.Result; return $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise(); },
                function () { return $.Deferred().reject("Lỗi kết nối máy chủ.").promise(); });
    }
    /* tình trạng: [tên ngắn, icon, lớp màu] */
    var TT = {
        VUOT: ["Vượt kế hoạch", "exclamation-triangle", "bad"], PS_KHONG_KH: ["Chi khi chưa có kế hoạch", "exclamation-circle", "bad"],
        SAP_VUOT: ["Sắp vượt", "tachometer-alt", "warn"], TRONG_NS: ["Trong kế hoạch", "check-circle", "ok"],
        CHUA_PS: ["Chưa chi", "hourglass-start", "mute"], CHUA_KH: ["Chưa có kế hoạch", "file-alt", "mute"]
    };
    var NG = { LUONG: "user-tie", TUCHI: "hand-holding-usd", THOIVU: "users", GHINHAN: "clipboard-check", DNTT: "file-signature", CONGTAC: "suitcase", PHIEUCHI: "receipt", THUCHIEN: "project-diagram", DINHKY: "server", LUONG_UOC: "user-clock", MUAHANG: "truck-loading", TAISAN: "laptop", XE: "car" };
    var MAN = [["tongquan", "Tổng quan", "chart-pie", "/ChiPhiDuAn/IndexNew"], ["kehoach", "Kế hoạch", "file-invoice-dollar", "/KeHoachChiPhi/Index"], ["ghinhan", "Ghi nhận", "receipt", "/GhiNhanChiPhiThucTeDuAn/Index"]];

    var daCss = false;
    function css() {
        if (daCss) return; daCss = true;
        var c = [
            /* thanh chuyển màn — tab cấp trên kiểu nút gạt (khung nền nhạt, tab chọn nền trắng) */
            ".cpb-nav{display:inline-flex;gap:4px;padding:4px;border-radius:10px;background:var(--primary-color-soft,#eef2fb);overflow-x:auto;max-width:100%;flex-shrink:0}",
            ".cpb-nav a{display:inline-flex;align-items:center;gap:8px;min-height:41px;padding:0 16px;border-radius:8px;font-weight:600;font-size:14px;color:var(--font-color,#5b6678);white-space:nowrap;min-width:max-content;text-decoration:none!important}",
            ".cpb-nav a i{color:var(--primary-color,#4b69bd)}.cpb-nav a:hover{color:var(--primary-color,#4b69bd)}",
            ".cpb-nav a.on{background:var(--color-white,#fff);color:var(--primary-color,#4b69bd);box-shadow:0 1px 3px rgba(20,40,80,.12)}",
            /* bàn điều khiển */
            ".cpb{display:flex;flex-direction:column;gap:10px;font-size:14px;color:var(--text-color,#3f4a5c)}",
            ".cpb-dau{display:flex;align-items:center;gap:12px;flex-wrap:wrap}",
            ".cpb-dau h1{font-size:20px;font-weight:700;color:var(--primary-color,#4b69bd);margin:0;display:flex;align-items:center;gap:10px;white-space:nowrap}",
            ".cpb-dau h1 i{font-size:20px}.cpb-dau .cpb-gian{flex:1 1 auto}",
            ".cpb-ky{display:inline-flex;gap:4px;padding:4px;border-radius:10px;background:var(--bg-color,#f3f6fa);border:1px solid var(--border-color,#e2e7ee)}",
            ".cpb-ky button{border:0;background:none;min-height:33px;padding:0 12px;border-radius:7px;font-size:13px;font-weight:600;color:var(--font-color,#5b6678);white-space:nowrap}",
            ".cpb-ky button.on{background:var(--color-white,#fff);color:var(--primary-color,#4b69bd);box-shadow:0 1px 3px rgba(20,40,80,.12)}",
            ".cpb-nut{display:inline-flex;align-items:center;justify-content:center;gap:8px;min-height:41px;min-width:max-content;padding:0 14px;border-radius:8px;border:1px solid var(--border-color,#dfe5ee);background:var(--color-white,#fff);color:var(--primary-color,#4b69bd);font-weight:600;font-size:13.5px;white-space:nowrap;text-decoration:none!important;cursor:pointer}",
            ".cpb-nut:hover{border-color:var(--primary-color,#4b69bd)}.cpb-nut.chiico{width:41px;padding:0}",
            ".cpb-nut.chinh{background:var(--primary-color,#4b69bd);border-color:var(--primary-color,#4b69bd);color:var(--button-primary-text,#fff)}.cpb-nut.chinh i{color:var(--button-primary-text,#fff)}",
            ".cpb-lenh{display:flex;gap:8px;align-items:center}.cpb-tai.dang i{animation:fa-spin 1s linear infinite}.cpb-tai-bao{display:inline-flex;align-items:center;gap:5px;font-size:12px;color:var(--color-success-text, #1e7e34);white-space:nowrap}.cpb-tai-bao[hidden]{display:none}.cpb-tai-bao.loi{color:var(--color-danger-text, #c0392b);white-space:normal;max-width:260px}",
            "@media (max-width:767.98px){.cpb-lenh{flex-wrap:wrap}.cpb-tai-bao{order:9;flex:1 1 100%;max-width:none !important}}",
            /* bộ số chung */
            ".cpb-so{display:grid;grid-template-columns:repeat(auto-fit,minmax(128px,1fr));gap:8px}",
            /* 11/12: khoản treo — màu trạng thái theo biến theme */
            ".cpb-d-4{display:flex;align-items:center;gap:5px;margin-top:4px;font-size:12px;font-weight:600}.cpb-d-4.warn{color:var(--warning-color,#d97706)}.cpb-d-4.bad{color:var(--danger-color,#dc2626)}",
            ".cpb-treo.bad{border-color:color-mix(in srgb,var(--danger-color,#dc2626) 45%,transparent)}",
            ".cpb-treo-ghi{margin:0 0 8px;font-size:13px;display:flex;gap:6px;align-items:baseline}.cpb-treo-ghi.bad{color:var(--danger-color,#dc2626)}",
            ".cpb-treo-ds{display:grid;grid-template-columns:repeat(auto-fill,minmax(190px,1fr));gap:8px}",
            ".cpb-treo-o{display:grid;grid-template-columns:auto 1fr;align-items:baseline;gap:2px 10px;padding:8px 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;text-decoration:none!important;color:inherit!important;min-width:0}",
            ".cpb-treo-o:hover{background:var(--xl-subtle,#f5f7fb);border-color:var(--xl-brand,var(--primary-color))}",
            ".cpb-treo-o span{grid-column:1/-1;font-size:12.5px;color:var(--font-color,#6b768a);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".cpb-treo-o b{font-size:16px}.cpb-treo-o em{text-align:right;font-style:normal;font-size:12.5px;font-variant-numeric:tabular-nums}",
            ".cpb-treo-o.warn b{color:var(--warning-color,#d97706)}.cpb-treo-o.bad b{color:var(--danger-color,#dc2626)}",
            ".cpb-tu-o{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:8px;margin:0 0 10px}",
            ".cpb-tu-o>div{border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:8px 10px;display:flex;flex-direction:column;gap:2px;min-width:0}",
            ".cpb-tu-o span{font-size:12.5px;color:var(--font-color,#6b768a);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".cpb-tu-o b{font-size:16px;font-variant-numeric:tabular-nums;white-space:nowrap}",
            ".cpb-tu-o .am b{color:var(--color-danger-text,#d9534f)}.cpb-tu-o .chinh{border-color:var(--primary-color,#4b69bd)}.cpb-tu-o .chinh b{color:var(--primary-color,#4b69bd)}",
            ".cpb-tu{margin-top:12px}",
            ".cpb-o{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:10px 12px;display:flex;flex-direction:column;gap:2px;min-width:0}",
            ".cpb-o span{font-size:12.5px;color:var(--font-color,#6b768a);display:flex;align-items:center;gap:6px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".cpb-o span i{color:var(--primary-color,#4b69bd);width:14px;text-align:center}",
            ".cpb-o b{font-size:19px;font-weight:700;color:var(--text-color,#26303f);white-space:nowrap;font-variant-numeric:tabular-nums}",
            ".cpb-o small{font-size:12px;color:var(--font-color,#8a94a6);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".cpb-o.bad b,.cpb .am{color:var(--color-danger-text,#d0392b)!important}.cpb-o.ok b{color:var(--color-success-text,#1e9e63)}.cpb-o.warn b{color:var(--color-warning-text,#c98a07)}",
            /* thân: danh sách | chi tiết */
            ".cpb-than{display:grid;grid-template-columns:minmax(300px,360px) minmax(0,1fr);gap:10px;min-height:413px}",
            ".cpb-khung{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;display:flex;flex-direction:column;min-height:0;overflow:hidden}",
            ".cpb-ds-dau{padding:10px;display:flex;flex-direction:column;gap:8px;border-bottom:1px solid var(--border-color,#e2e7ee)}",
            ".cpb-tim{position:relative}.cpb-tim i{position:absolute;left:12px;top:13px;color:var(--font-color,#8a94a6)}",
            ".cpb-tim input{width:100%;height:41px;border:1px solid var(--border-color,#dfe5ee);border-radius:8px;padding:0 12px 0 34px;font-size:14px;background:var(--color-white,#fff)}",
            ".cpb-chip{display:flex;gap:6px;overflow-x:auto;padding-bottom:2px}",
            ".cpb-chip button{flex:0 0 auto;border:1px solid var(--border-color,#dfe5ee);background:var(--color-white,#fff);border-radius:16px;min-height:32px;padding:0 10px;font-size:12.5px;font-weight:600;color:var(--font-color,#5b6678);white-space:nowrap;display:inline-flex;align-items:center;gap:6px}",
            ".cpb-chip button b{font-weight:700}.cpb-chip button.on{border-color:var(--primary-color,#4b69bd);color:var(--primary-color,#4b69bd);background:var(--primary-color-soft,#eef2fb)}",
            ".cpb-chip button.bad i{color:var(--color-danger-text,#d0392b)}.cpb-chip button.warn i{color:var(--color-warning-text,#c98a07)}.cpb-chip button.ok i{color:var(--color-success-text,#1e9e63)}.cpb-chip button.mute i{color:var(--font-color,#8a94a6)}",
            ".cpb-sx{display:flex;align-items:center;justify-content:space-between;gap:8px;font-size:12.5px;color:var(--font-color,#6b768a)}",
            ".cpb-sx select{height:32px;border:1px solid var(--border-color,#dfe5ee);border-radius:8px;padding:0 28px 0 8px;font-size:12.5px;background-color:var(--color-white,#fff)}",
            ".cpb-ds{flex:1 1 auto;overflow-y:auto;min-height:0}",
            ".cpb-d{display:block;width:100%;text-align:left;border:0;border-bottom:1px solid var(--border-color,#eef1f5);background:none;padding:10px 12px;cursor:pointer;border-left:3px solid transparent}",
            ".cpb-d:hover{background:var(--bg-color,#f6f8fb)}.cpb-d.on{background:var(--primary-color-soft,#eef2fb);border-left-color:var(--primary-color,#4b69bd)}",
            ".cpb-d-1{display:flex;align-items:baseline;justify-content:space-between;gap:8px}",
            ".cpb-d-1 b{font-size:13.5px;color:var(--text-color,#26303f);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}",
            ".cpb-d-1 em{font-style:normal;font-weight:700;font-size:13.5px;white-space:nowrap;font-variant-numeric:tabular-nums}",
            ".cpb-d-2{font-size:12.5px;color:var(--font-color,#6b768a);overflow:hidden;text-overflow:ellipsis;white-space:nowrap;margin:1px 0 6px}",
            ".cpb-d-3{display:flex;align-items:center;gap:8px;font-size:12px;color:var(--font-color,#6b768a)}",
            ".cpb-thanh{flex:1;height:6px;border-radius:3px;background:var(--bg-color,#edf1f6);overflow:hidden;position:relative}",
            ".cpb-thanh i{position:absolute;left:0;top:0;bottom:0;border-radius:3px;background:var(--primary-color,#4b69bd)}",
            ".bad .cpb-thanh i,.cpb-thanh.bad i{background:var(--danger-color,#d0392b)}.warn .cpb-thanh i,.cpb-thanh.warn i{background:var(--warning-color,#e0a10b)}.ok .cpb-thanh i{background:var(--success-color,#1e9e63)}",
            ".cpb-tt{display:inline-flex;align-items:center;gap:5px;font-weight:600;white-space:nowrap}.cpb-tt.bad{color:var(--color-danger-text,#d0392b)}.cpb-tt.warn{color:var(--color-warning-text,#c98a07)}.cpb-tt.ok{color:var(--color-success-text,#1e9e63)}.cpb-tt.mute{color:var(--font-color,#8a94a6)}",
            ".cpb-trong{padding:40px 16px;text-align:center;color:var(--font-color,#8a94a6)}",
            /* chi tiết */
            ".cpb-ct{overflow-y:auto}",
            ".cpb-ct-dau{padding:12px 14px;display:flex;align-items:flex-start;gap:12px;flex-wrap:wrap;border-bottom:1px solid var(--border-color,#e2e7ee)}",
            ".cpb-ct-dau .t{flex:1 1 280px;min-width:0}.cpb-ct-dau h2{font-size:17px;font-weight:700;margin:0;color:var(--text-color,#26303f)}",
            ".cpb-ct-dau p{margin:2px 0 0;font-size:12.5px;color:var(--font-color,#6b768a)}",
            ".cpb-ct-dau .n{display:flex;gap:8px;flex-wrap:wrap}",
            ".cpb-lai{display:none}",
            ".cpb-ct-than{padding:12px 14px;display:flex;flex-direction:column;gap:12px}",
            ".cpb-ct>[hidden],.cpb-ct-than[hidden]{display:none !important}",   /* 07/12: khung nhúng mở → ẩn hẳn chữ chờ «Chọn một dự án…» (.cpb-trong display:flex đè [hidden]) */
            ".cpb-ct-so{display:grid;grid-template-columns:repeat(var(--n,6),minmax(0,1fr));gap:8px}@media (max-width:1399.98px){.cpb-ct-so{grid-template-columns:repeat(3,minmax(0,1fr))}}@media (max-width:991.98px) and (min-width:768px){.cpb-ct-so{grid-template-columns:repeat(var(--n,6),minmax(0,1fr))}}@media (max-width:767.98px){.cpb-ct-so{grid-template-columns:repeat(2,minmax(0,1fr))}}",
            ".cpb-ct-so .cpb-o{background:var(--bg-color,#f7f9fc);border-color:transparent}",
            ".cpb-muc{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:10px 12px}",
            ".cpb-muc h3{font-size:14px;font-weight:700;margin:0 0 8px;color:var(--text-color,#26303f);display:flex;align-items:center;gap:8px}",
            ".cpb-muc h3 i{color:var(--primary-color,#4b69bd)}.cpb-muc h3 small{margin-left:auto;font-weight:500;color:var(--font-color,#8a94a6);font-size:12px}",
            ".cpb-dung{height:14px;border-radius:7px;background:var(--bg-color,#edf1f6);position:relative;overflow:visible;display:flex}",
            ".cpb-dung span{height:100%}.cpb-dung span:first-child{border-radius:7px 0 0 7px}",
            ".cpb-dung .a{background:var(--primary-color,#4b69bd)}.cpb-dung .b{background:var(--warning-color,#e0a10b)}.cpb-dung .c{background:var(--info-color,#5aa3d8)}",
            ".cpb-dung .vach{position:absolute;top:-4px;bottom:-4px;width:2px;background:var(--text-color,#26303f)}",
            ".cpb-chu{display:flex;gap:14px;flex-wrap:wrap;font-size:12.5px;color:var(--font-color,#6b768a);margin-top:8px}",
            ".cpb-chu i.o{display:inline-block;width:10px;height:10px;border-radius:3px;margin-right:5px;vertical-align:-1px}",
            ".cpb-2{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:12px}@media (max-width:1599.98px){.cpb-2{grid-template-columns:minmax(0,1fr)}}",
            ".cpb-hang{display:grid;grid-template-columns:minmax(140px,1fr) minmax(0,1.6fr) auto;align-items:center;gap:10px;padding:5px 0;font-size:13px}",
            ".cpb-hang .ten{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.cpb-hang .ten i{color:var(--primary-color,#4b69bd);width:18px}",
            ".cpb-hang .so{font-weight:700;text-align:right;white-space:nowrap;font-variant-numeric:tabular-nums}",
            ".cpb-cot{display:flex;align-items:flex-end;gap:6px;height:150px;padding-top:6px}",
            ".cpb-cot>div{flex:1;display:flex;flex-direction:column;align-items:center;gap:4px;min-width:0;height:100%;justify-content:flex-end}",
            ".cpb-cot .tru{width:100%;max-width:44px;display:flex;flex-direction:column-reverse;border-radius:5px 5px 0 0;overflow:hidden;min-height:2px}",
            ".cpb-cot .tru span{display:block}.cpb-cot small{font-size:12px;color:var(--font-color,#6b768a);white-space:nowrap}.cpb-cot em{font-style:normal;font-size:11px;font-weight:700;white-space:nowrap}",
            ".cpb-bang{width:100%;border-collapse:collapse;font-size:13px}",
            ".cpb-bang th{font-size:12px;font-weight:600;color:var(--font-color,#6b768a);text-align:left;padding:6px 8px;border-bottom:1px solid var(--border-color,#e2e7ee);white-space:nowrap;position:sticky;top:0;background:var(--color-white,#fff)}",
            ".cpb-bang td{padding:7px 8px;border-bottom:1px solid var(--border-color,#f0f2f6);vertical-align:top}.cpb-bang .so{text-align:right;white-space:nowrap;font-variant-numeric:tabular-nums}",
            ".cpb-bang td small{display:block;color:var(--font-color,#8a94a6);font-size:12px}",
            ".cpb-bang a{color:var(--primary-color,#4b69bd)}",
            ".cpb-lk-thanh{display:flex;flex-wrap:wrap;gap:8px;justify-content:flex-end;align-items:center;margin:0 0 8px}.cpb-lk-bao{margin-right:auto;display:inline-flex;align-items:center;gap:6px;color:var(--color-success-text, #1e7e34);font-size:13px}.cpb-lk-bao.loi{color:var(--color-danger-text, #c0392b)}.cpb-lk-o{display:flex;gap:6px;margin-top:5px}.cpb-lk-o select{flex:1 1 auto;width:1px;min-width:0;height:36px;border:1px solid var(--border-color,#dfe4ec);border-radius:8px;padding:0 8px;font-size:12.5px;background:var(--color-white,#fff);color:var(--text-color,#26303f)}.cpb-lk-o .cpb-nut{height:36px;width:36px}.cpb-nut[disabled]{opacity:.5;cursor:default}",
            ".cpb-ngoai{margin-top:12px!important}.cpb-ngoai i{color:var(--color-danger-text,#d9534f)!important}",
            ".cpb-cuon{max-height:320px;overflow:auto}.cpb-bang td:first-child{min-width:160px}",
            ".cpb-ghi{font-size:12px;color:var(--font-color,#8a94a6);margin:0}",
            /* màn hẹp: 1 cột, danh sách → chạm → chi tiết (nút quay lại) */
            "@media (max-width:991.98px){.cpb-than{grid-template-columns:minmax(0,1fr);height:auto!important}.cpb-than .cpb-khung{max-height:none}.cpb-ds{max-height:none}",
            ".cpb.xem-ct .cpb-trai{display:none}.cpb:not(.xem-ct) .cpb-phai{display:none}.cpb-lai{display:inline-flex}.cpb-2{grid-template-columns:minmax(0,1fr)}}",
            "@media (max-width:767.98px){.cpb-dau h1{font-size:18px;flex:1 1 100%}.cpb-dau .cpb-gian{display:none}.cpb-nav{width:100%}.cpb-ky{flex:1 1 100%;min-width:0;overflow-x:auto}.cpb-lenh{flex:1 1 100%}.cpb-lenh .cpb-nut:not(.chiico){flex:1 1 0;justify-content:center}.cpb-so>.cpb-o:last-child:nth-child(odd),.cpb-ct-so>.cpb-o:last-child:nth-child(odd){grid-column:1/-1}.cpb-nav a,.cpb-ky button{flex:1 1 0;justify-content:center;padding:0 8px}.cpb-ky{padding:3px;gap:2px}.cpb-ky button{padding:0 5px;font-size:12.5px}",
            ".cpb-so{grid-template-columns:repeat(2,minmax(0,1fr))}.cpb-o b{font-size:17px}.cpb-ct-dau .n{width:100%}.cpb-ct-dau .n .cpb-nut{flex:1 1 40%;justify-content:center}.cpb-ct-dau .n .cpb-nut.chiico{flex:1 1 41px;min-width:41px}.cpb-muc h3 small{display:none}.cpb-hang{grid-template-columns:minmax(0,1fr) auto}.cpb-hang .cpb-thanh{grid-column:1/-1;order:3}}",
            /* 07/12: «Sửa kế hoạch» NHÚNG trong khung chi tiết (partial popup Kế hoạch chi phí sẵn có) — màn rộng: ẩn danh sách cho khung sửa đủ rộng,
               khung cuộn trong; màn hẹp: cuộn chung trang, thanh Lưu/Huỷ ghim đáy */
            ".cpb.dang-sua .cpb-so{display:none}",   /* 07/12 chủ dự án «nhúng bên phải luôn»: GIỮ danh sách dự án bên trái, khung sửa/lập ở cột phải; chỉ ẩn hàng số chung cho khung cao hơn */
            ".cpb-ct.dang-sua{overflow:hidden}.cpb-ct.dang-sua .cpb-ct-dau .n>.cpb-nut:not(.on){display:none}",
            /* lập kế hoạch cho dự án CHƯA chọn (nút «Lập kế hoạch» đầu màn): đầu khung dự án ẩn, hiện tiêu đề + ✕ của partial */
            ".cpb-ct.lap-moi>.cpb-ct-dau{display:none}.cpb-ct.lap-moi .cpb-sua [data-popup] .modal-header.modal-header{display:flex!important}",
            "@media (max-width:767.98px){html body .cpb-ct.lap-moi .cpb-sua #modalLoading#modalLoading .modal-header.modal-header{flex-direction:row!important;flex-wrap:nowrap!important;align-items:center!important;justify-content:space-between!important;padding:8px 10px!important}.cpb-lap.on i{color:inherit!important}.cpb-ct.lap-moi .cpb-sua .modal-header small{display:none!important}.cpb-ct.lap-moi .cpb-sua .modal-header h5{font-size:16px;white-space:normal}}",
            ".cpb-ct-dau .cpb-nut.on,.cpb-lap.on{background:color-mix(in srgb,var(--primary-color,#4b69bd) 10%,var(--bg-card,#fff))!important;border-color:var(--primary-color,#4b69bd)!important;color:var(--primary-color,#4b69bd)!important}",
            ".cpb-sua [data-kpi] .h3{font-size:1.2rem}",
            /* 16/12: khung «Thưởng tiết kiệm» — tiêu đề + ✕ cố định, thân cuộn (điện thoại: cuộn chung trang) */
            ".cpb-thuong-dau{display:flex;align-items:center;gap:8px;padding:8px 14px;flex:0 0 auto}.cpb-thuong-dau h3{flex:1 1 auto;min-width:0;margin:0;font-size:1rem;font-weight:600}.cpb-thuong-dau h3 i{margin-right:8px;color:var(--primary-color,#4b69bd)}",
            ".cpb-thuong-than{flex:1 1 auto;min-height:0;overflow:auto;padding:0 14px 14px}@media (max-width:991.98px){.cpb-thuong-than{overflow:visible;padding:0 0 14px}.cpb-thuong-dau{padding:8px 0}}",
            /* 07/12 chủ dự án «còn nhiều khoảng trống các thành phần»: trong cột phải thu khoảng cách khối 26px → 10px, ô KPI 2×2 khi cột hẹp (container query) */
            ".cpb-sua{container-type:inline-size}html body .cpb-sua #modalLoading#modalLoading .modal-body{padding-top:10px!important;padding-bottom:10px!important}",
            "html body .cpb-sua #modalLoading .mb-3,html body .cpb-sua #modalLoading .row.mb-3{margin-bottom:10px!important}html body .cpb-sua #modalLoading .mt-3{margin-top:10px!important}html body .cpb-sua #modalLoading .mb-2{margin-bottom:8px!important}",
            "html body .cpb-sua #modalLoading section>.row{margin-bottom:2px!important}html body .cpb-sua #modalLoading [data-kpi]{padding:10px 12px!important}",
            "html body .cpb-sua #modalLoading .card-header{padding-top:8px!important;padding-bottom:8px!important}html body .cpb-sua #modalLoading .card-body{padding-top:10px!important;padding-bottom:10px!important}",
            "@container (max-width:900px){.cpb-sua section .row>.col-xl-3{flex:0 0 50%!important;max-width:50%!important}}",
            /* Ghi nhận chi nhúng: ô nhập khoản chi theo bề rộng cột phải (6 ô/hàng của popup quá chật) */
            "@container (max-width:900px){.cpb-sua #frmGhiNhanChiPhiThucTeDuAn :is(.row,.form-row)>.col-xl-3{flex:0 0 50%!important;max-width:50%!important}.cpb-sua #frmGhiNhanChiPhiThucTeDuAn :is(.row,.form-row)>.col-xl-2{flex:0 0 33.333%!important;max-width:33.333%!important}}",
            "@container (max-width:520px){.cpb-sua #frmGhiNhanChiPhiThucTeDuAn :is(.row,.form-row)>.col-xl-2{flex:0 0 50%!important;max-width:50%!important}}",
            "html body .cpb-sua #modalLoading .card-header>.mr-auto{flex:1 1 200px;min-width:0}",   /* biểu tượng + tiêu đề khối cùng một hàng, không chiếm hàng riêng */
            "html body .cpb-sua #modalLoading .khdt-cuon{min-height:0!important}",   /* lưới dự trù trong khung: cao theo số dòng (ô trống 300px cố định → bỏ) */   /* cột phải hẹp hơn cửa sổ: số KPI không bị cắt «…» */
            ".cpb-sua{flex:1 1 auto;min-height:0;display:flex;flex-direction:column}.cpb-sua>.cpb-trong{flex:1}",
            ".cpb-sua [data-popup]{box-shadow:none!important;background:transparent}.cpb-sua [data-popup] .modal-header{display:none!important}",
            "@media (max-width:991.98px){.cpb-ct.dang-sua,.cpb.dang-sua .cpb-phai,.cpb-sua [data-popup],.cpb-sua [data-popup]>form{overflow:visible!important}.cpb-sua [data-popup],.cpb-sua [data-popup]>form{height:auto!important;max-height:none!important}.cpb-sua [data-popup] .modal-body{overflow:visible!important}",
            ".cpb-sua [data-popup] .modal-footer{position:sticky;bottom:var(--cpb-day,0px);z-index:6;box-shadow:0 -4px 12px rgba(0,0,0,.06);background:var(--color-white,#fff)!important}.cpb-sua [data-popup] .modal-footer::after{content:\"\";position:absolute;left:-10px;right:-10px;top:100%;height:calc(var(--cpb-day,0px) + 12px);background:var(--color-white,#fff);pointer-events:none}}",   /* 07/12: che khe dưới thanh Lưu ghim (nội dung cuộn không lộ ra = không «chồng lấn») */
            /* điện thoại: thanh Huỷ · Lưu một hàng (tổng đã có ở ô «Tổng kế hoạch» đầu khung), ghim trên thanh chân trang cố định (vượt quy tắc ID kép #modalLoading#modalLoading của theme.css) */
            "@media (max-width:767.98px){html body .cpb-sua #modalLoading#modalLoading>form>.modal-footer.modal-footer{flex-wrap:nowrap!important;justify-content:space-between!important;align-items:center!important;gap:8px!important}html body .cpb-sua #modalLoading#modalLoading>form>.modal-footer.modal-footer>*{margin:0!important}",
            "html body .cpb-sua #modalLoading#modalLoading>form>.modal-footer.modal-footer>.btn{flex:0 0 auto!important;width:auto!important;min-width:max-content}html body .cpb-sua #modalLoading#modalLoading>form>.modal-footer.modal-footer>div{flex:1 1 auto!important;flex-wrap:nowrap!important;justify-content:flex-end;align-items:center;gap:8px;min-width:0}",
            "html body .cpb-sua #modalLoading#modalLoading>form>.modal-footer.modal-footer>div>span{display:none!important}html body .cpb-sua #modalLoading#modalLoading>form>.modal-footer.modal-footer #khFooterTong{display:none!important}html body .cpb-sua #modalLoading#modalLoading>form>.modal-footer.modal-footer>div>.btn{flex:0 0 auto!important;width:auto!important;min-width:max-content}}",
            /* lấp đầy hai bên: thân khung sửa đệm bằng thân chi tiết (14px), không thêm lớp đệm lồng; điện thoại chỉ khung ngoài cùng đệm (chuẩn 10px) */
            "html body .cpb-sua #modalLoading#modalLoading .modal-body,html body .cpb-sua #modalLoading#modalLoading .modal-footer.modal-footer{padding-left:14px!important;padding-right:14px!important}",
            /* Xuất Excel xem trước nhúng: vùng trang tính cao hết cột phải (bảng ≥443px), điện thoại cuộn theo trang */
            ".cpb-xls{padding:10px 14px}.cpb-xls .xb-dau{gap:8px}.cpb-xls .xb-dau>b{font-size:11pt}html body .cpb-xls .xb-than{min-height:443px;max-height:calc(100vh - 290px)}",
            "@media (max-width:767.98px){.cpb-xls{padding:8px 0}html body .cpb-xls .xb-than{max-height:none}.cpb-xls .xb-dau .cpb-dong-sua{order:-1;flex:0 0 auto!important}}",
            /* Xem kế hoạch nhúng (footer không nằm trong form): điện thoại một hàng Đóng · Excel (chỉ biểu tượng) · Sửa kế hoạch */
            "@media (max-width:767.98px){html body .cpb-sua #modalLoading#modalLoading>.modal-footer.modal-footer{flex-wrap:nowrap!important;justify-content:space-between!important;align-items:center!important;gap:8px!important}html body .cpb-sua #modalLoading#modalLoading>.modal-footer.modal-footer>*{margin:0!important}html body .cpb-sua #modalLoading#modalLoading>.modal-footer.modal-footer>div{display:flex!important;flex:1 1 auto!important;flex-wrap:nowrap!important;justify-content:flex-end!important;gap:8px;min-width:0}html body .cpb-sua #modalLoading#modalLoading>.modal-footer.modal-footer .btn{flex:0 0 auto!important;width:auto!important;min-width:max-content;margin:0!important}html body .cpb-sua #modalLoading#modalLoading>.modal-footer.modal-footer .btn-outline-success{font-size:0!important;min-width:44px}html body .cpb-sua #modalLoading#modalLoading>.modal-footer.modal-footer .btn-outline-success i{font-size:16px;margin:0!important}}",
            "@media (max-width:767.98px){html body .cpb-sua #modalLoading#modalLoading .modal-body,html body .cpb-sua #modalLoading#modalLoading .modal-footer.modal-footer{padding-left:0!important;padding-right:0!important}",
            ".cpb.dang-sua .cpb-phai{border:0!important;background:transparent!important;border-radius:0!important}.cpb.dang-sua .cpb-ct-dau{padding-left:0;padding-right:0}.cpb-sua #modalLoading .modal-body{background:transparent!important}}",
            /* 07/12: mọi khổ — bỏ lớp lót cột chi tiết (khung trắng bọc ngoài + đệm lồng): đầu chi tiết và các mục (.cpb-muc) nằm thẳng trên nền trang, mỗi mục là thẻ trắng; chữ chờ vẫn trong thẻ trắng */
            ".cpb .cpb-phai.cpb-ct{border:0;background:transparent;box-shadow:none;border-radius:0}.cpb .cpb-ct-dau{padding:0 0 10px}.cpb .cpb-ct-than{padding:0}.cpb .cpb-muc{background:var(--color-white,#fff)}.cpb .cpb-ct>.cpb-trong{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;min-height:100%;display:flex;align-items:center;justify-content:center}",
            /* 07/12: mọi khổ — bỏ lớp lót cột danh sách trái: ô tìm / chip lọc / sắp xếp nằm thẳng trên nền trang, chỉ danh sách dự án (.cpb-ds, cuộn trong) là thẻ trắng */
            ".cpb .cpb-trai.cpb-khung{border:0;background:transparent;border-radius:0;box-shadow:none}.cpb .cpb-ds-dau{padding:0 0 10px;border-bottom:0}.cpb .cpb-ds{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px}",
            /* 07/12: mọi khổ — bỏ lớp lót hàng thẻ số đầu màn: số nằm thẳng trên nền trang, ngăn bằng vạch mảnh (bóng −1px, mép ngoài bị cắt nên chỉ còn vạch giữa các ô, kể cả khi xuống hàng) */
            ".cpb>.cpb-so,.cpb .cpb-ct-so{gap:0;overflow:hidden}.cpb>.cpb-so>.cpb-o,.cpb .cpb-ct-so>.cpb-o{background:transparent;border:0;border-radius:0;box-shadow:-1px 0 0 var(--border-color,#e2e7ee),0 -1px 0 var(--border-color,#e2e7ee);padding:6px 14px}",
            /* 07/12: điện thoại — bỏ lớp lót (khung trắng cột phải + đệm lồng nhau), chỉ khung ngoài cùng đệm 10px; các mục (.cpb-muc) là thẻ trắng duy nhất */
            "@media (max-width:767.98px){html body .cpb.cpb{padding-left:0!important;padding-right:0!important}.cpb .cpb-phai.cpb-ct{border:0!important;background:transparent!important;border-radius:0!important;box-shadow:none!important;overflow:visible}.cpb .cpb-ct-dau{padding:4px 0 10px}.cpb .cpb-ct-dau>.t{flex:1 1 0}.cpb .cpb-ct-dau>.sbqr-nho{flex:0 0 auto;align-self:flex-start}.cpb .cpb-ct-than{padding:0 0 4px;gap:10px}.cpb .cpb-muc{background:var(--color-white,#fff);padding:10px}.cpb.dang-sua .cpb-ct-dau .n{display:none}}"
        ].join("");
        $("<style id='sb-cp-ban-css'>").text(c).appendTo("head");
    }

    /* ---------- thanh chuyển màn (thay các nhóm nút liên kết cũ) ---------- */
    function navHtml(man) {
        return "<nav class='cpb-nav' aria-label='Chi phí dự án'>" + MAN.map(function (m) {
            return "<a href='" + m[3] + "' class='" + (m[0] === man ? "on" : "") + "'" + (m[0] === man ? " aria-current='page'" : "") + "><i class='fas fa-" + m[2] + "'></i>" + m[1] + "</a>";
        }).join("") + "</nav>";
    }
    function nav(man) {
        css();
        $(function () {
            var $cu = $("[aria-label='Điều hướng chi phí dự án']");
            $cu.remove();   // 06/12 chủ dự án: «bỏ luôn các nút Kế hoạch và Ghi nhận»
            $("#khNutCay,#khNutBieuDo,#gnNutCay,#gnNutBieuDo").addClass("d-none").hide();   // «bỏ các nút Cây và Biểu đồ»
        });
    }

    /* ---------- bàn điều khiển ---------- */
    function ban(el, o) {
        css(); o = o || {};
        var $b = $(el).addClass("cpb").html(
            "<div class='cpb-dau'><h1><i class='fas fa-chart-pie'></i>Chi phí dự án</h1><span class='cpb-gian'></span>" +
            "<div class='cpb-ky' role='group' aria-label='Kỳ'><button type='button' data-k='thang'>Tháng này</button><button type='button' data-k='quy'>Quý này</button><button type='button' data-k='nam'>Năm nay</button><button type='button' data-k='' class='on'>Lũy kế</button></div>" +
            "<div class='cpb-lenh'><button type='button' class='cpb-nut chiico cpb-tai' title='Tải lại' aria-label='Tải lại'><i class='fas fa-sync-alt'></i></button>" +
            "<button type='button' class='cpb-nut cpb-xuat' title='Xuất danh sách dự án đang lọc ra Excel'><i class='fas fa-file-excel'></i>Xuất Excel</button>" +
            "<button type='button' class='cpb-nut chinh cpb-lap' title='Lập kế hoạch dự trù cho một dự án'><i class='fas fa-plus'></i>Lập kế hoạch</button></div></div>" +
            "<div class='cpb-so'></div>" +
            "<div class='cpb-than'><div class='cpb-khung cpb-trai'><div class='cpb-ds-dau'>" +
            "<label class='cpb-tim'><i class='fas fa-search'></i><input type='search' placeholder='Tìm mã, tên dự án, chủ đầu tư' aria-label='Tìm dự án'></label>" +
            "<div class='cpb-chip' role='toolbar' aria-label='Lọc tình trạng'></div>" +
            "<div class='cpb-sx'><span class='cpb-dem'></span><select aria-label='Sắp xếp'><option value='canh'>Cần chú ý trước</option><option value='tt'>Chi nhiều nhất</option><option value='pt'>% dùng cao nhất</option><option value='ln'>Lợi nhuận thấp nhất</option><option value='ma'>Theo mã</option></select></div>" +
            "</div><div class='cpb-ds'><div class='cpb-trong'><i class='fas fa-circle-notch fa-spin'></i></div></div></div>" +
            "<div class='cpb-khung cpb-phai cpb-ct'><div class='cpb-trong'>Chọn một dự án để xem chi tiết.</div></div></div>");
        var st = { d: null, chip: "", tim: "", sx: "canh", id: null, ky: "" };
        /* 07/12/2026 — «ai có quyền gì chỉ hiện chức năng đó»: quyền HIỆU LỰC (vai trò + quyền riêng + uỷ quyền) qua /Home/QuyenChiTiet sẵn có,
           không tạo quyền mới. Chưa đọc được quyền → hiện như cũ (BE vẫn kiểm thật). KH = Kế hoạch chi phí, GN = Ghi nhận chi phí thực tế. */
        var MQ = { KH: "kehoachchiphicontroller", GN: "ghinhanchiphithucteduancontroller" };
        function co(ma, k) {
            var x = st.q && st.q[MQ[ma]], vt = !x || !!x[k];
            /* 12/12/2026 — phân cấp chi phí theo dự án (sb-cp-phancap.js): không xem mọi dự án → theo dự án đang chọn (chưa chọn: có dự án nào của mình) */
            return window.SBCpPhanCap ? SBCpPhanCap.co(k, vt, st.id || "*") : vt;
        }
        $.ajax({ url: "/Home/QuyenChiTiet", data: { ds: MQ.KH + "," + MQ.GN }, dataType: "json", global: false }).done(function (r) {
            if (!r || !r.IsSuccess || !r.Data) return;
            st.q = r.Data;
            $b.find(".cpb-lap").css("display", co("KH", "Them") ? "" : "none");
            var h = hienTai(); if (h && !st.sua) veCt(h);
        });
        var m = /[?&]duAnId=([0-9a-f-]{36})/i.exec(location.search); if (m) st.id = m[1].toUpperCase();
        if (m && /[?&]lap=1(&|$)/.test(location.search)) st.lapNgay = true;   // 11/12: từ «Thêm dự án» bước 3 → mở Lập kế hoạch ngay cho dự án mới

        $b.on("click", ".cpb-ky button", function () { st.ky = $(this).data("k") || ""; $(this).addClass("on").siblings().removeClass("on"); tai(); });
        $b.on("click", ".cpb-tai", function () { st.bamTai = true; tai(true); });
        $b.on("click", ".cpb-xuat", function () {   // 07/12: xem trước NHÚNG cột phải (In / Tải về .xlsx trong khung); bấm lại = đóng
            if (st.sua && st.sua.ds) return dongSua(false);
            dongSua(false, function () { suaTaiCho(null, false, "ds"); });
        });
        $b.on("click", ".cpb-lap", function () {   // 07/12: lập NHÚNG trong khung chi tiết; dự án đang chọn chưa có kế hoạch → chọn sẵn
            if (st.sua) return dongSua(false);
            var h = hienTai(); suaTaiCho(h && !h.KeHoachId ? h : null, true);
        });
        $b.on("click", "[data-lenh]", function () { lenh($(this).data("lenh")); });
        /* popup Kế hoạch / Ghi nhận gọi refreshGrid() của trang mẹ sau khi lưu → tải lại số, giữ dự án đang xem */
        if (typeof window.refreshGrid !== "function") window.refreshGrid = function () { tai(true); };
        $b.on("input", ".cpb-tim input", function () { st.tim = this.value; veDs(); });
        $b.on("click", ".cpb-chip button", function () { st.chip = $(this).data("c") || ""; veDs(); });
        $b.on("change", ".cpb-sx select", function () { st.sx = this.value; veDs(); });
        $b.on("click", ".cpb-d", function () { chon($(this).data("id")); });
        $b.on("click", ".cpb-lai", function () { $b.removeClass("xem-ct"); var el = $b.find(".cpb-d.on")[0]; if (el) el.scrollIntoView({ block: "center" }); });
        $(window).on("resize.cpb", lapDay);
        tai();

        function khoang() {
            var d = new Date(), tu = null;
            if (st.ky === "thang") tu = new Date(d.getFullYear(), d.getMonth(), 1);
            else if (st.ky === "quy") tu = new Date(d.getFullYear(), Math.floor(d.getMonth() / 3) * 3, 1);
            else if (st.ky === "nam") tu = new Date(d.getFullYear(), 0, 1);
            return tu ? { TuNgay: iso(tu), DenNgay: iso(d) } : {};
        }
        /* 07/12/2026 — «Tải lại» làm ngay tại chỗ: biểu tượng quay khi đang tải, xong báo «✓ HH:MM» cạnh nút (lỗi báo đỏ, giữ danh sách cũ);
           đang mở khung nhúng (sửa / lập / ghi nhận / Excel) thì GIỮ khung, chỉ làm mới số + danh sách, chi tiết dự án vẽ lại khi đóng khung;
           khung «Xem kế hoạch» (chỉ đọc) nạp lại luôn bản mới. */
        function baoTai(chu, loi) {
            var $t = $b.find(".cpb-tai").prop("disabled", false).removeClass("dang"), $o = $b.find(".cpb-tai-bao");
            if (!$o.length) $o = $("<span class='cpb-tai-bao' role='status'></span>").insertAfter($t);
            clearTimeout(st.tBao); $o.toggleClass("loi", !!loi).html(chu ? "<i class='fas fa-" + (loi ? "exclamation-circle" : "check-circle") + "'></i>" + E(chu) : "").prop("hidden", !chu);
            $t.attr("title", loi ? "Tải lại — lần trước lỗi: " + chu : chu ? "Tải lại (đã tải " + chu + ")" : "Tải lại");
            if (chu && !loi) st.tBao = setTimeout(function () { $o.prop("hidden", true); }, 6000);
        }
        function tai(giu) {
            if (giu !== true || !st.d) $b.find(".cpb-ds").html("<div class='cpb-trong'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp…</div>");
            $b.find(".cpb-tai").prop("disabled", true).addClass("dang"); $b.find(".cpb-tai-bao").prop("hidden", true);
            goi("khcp-ds", khoang()).done(function (r) {
                st.d = r || { DuAn: [], Tong: {} };
                veSo(); veDs();
                st.ctNho = null;   // 13/12: số mới → bỏ kết quả chi tiết đã nhớ
                taiTreo();
                var gio = new Date(); baoTai(st.bamTai ? ("0" + gio.getHours()).slice(-2) + ":" + ("0" + gio.getMinutes()).slice(-2) : ""); st.bamTai = false;
                if (st.sua) {   // khung nhúng đang mở: không đóng, không mất phần đang nhập
                    var s = st.sua;
                    if (s.nut === "xem" && s.duAn) { var rx = (st.d.DuAn || []).filter(function (x) { return String(x.DuAnId).toUpperCase() === s.duAn; })[0]; if (rx) return dongSua(false, function () { suaTaiCho(rx, false, "xem"); }); }
                    s.cuDl = true; return;
                }
                var ds = st.d.DuAn || [];
                if (!st.id || !ds.some(function (x) { return String(x.DuAnId).toUpperCase() === st.id; })) st.id = ds.length ? String(sapXep(ds.slice())[0].DuAnId).toUpperCase() : null;
                if (st.id) chon(st.id, true); else $b.find(".cpb-ct").html("<div class='cpb-trong'>Chưa có dự án nào phát sinh kế hoạch hoặc chi phí.</div>");
            }).fail(function (msg) {
                st.bamTai = false; baoTai("Không tải lại được" + (msg ? ": " + msg : ""), true);
                if (!st.d || giu !== true) $b.find(".cpb-ds").html("<div class='cpb-trong'>" + E(msg) + "</div>");   // có danh sách cũ thì giữ
            });
            setTimeout(lapDay, 0);
        }
        /* 11/12/2026 — KHOẢN TREO (cảnh báo chéo với 3 tab Tạm ứng – Thanh toán; sp_DUAN_KhoanTreo): tạm ứng chờ duyệt / chưa chi / chưa hoàn ứng (quá hạn),
           thanh toán tạm ứng chờ duyệt, đề nghị chờ duyệt / chưa chi; «sẽ vượt» = cộng khoản chưa tính vào tổng chi phí thì vượt kế hoạch.
           Lỗi / chưa có SP → im lặng (màn vẫn như cũ). */
        function taiTreo() {
            goi("khoantreo-ds", {}).done(function (l) {
                var m = {}; (l || []).forEach(function (x) { m[String(x.DuAnId).toUpperCase()] = x; }); st.treo = m;
                veDs(); var h = hienTai(); if (h && !st.sua) veTreo(h);
            }).fail(function () { st.treo = null; });
        }
        function treoCua(r) { return st.treo && r ? st.treo[String(r.DuAnId).toUpperCase()] : null; }
        function coTreo(r) { var k = treoCua(r); return !!(k && (+k.SoTreo > 0)); }
        var TREO = [   // [mã, nhãn, trường số, trường tiền, tab, lớp]
            ["TuQuaHan", "Tạm ứng quá hạn chưa hoàn ứng", "TuQuaHan", null, "tam-ung", "bad"],
            ["TuChuaHoan", "Tạm ứng chưa hoàn ứng", "TuChuaHoan", "TienTuChuaHoan", "tam-ung", ""],
            ["TuChoDuyet", "Tạm ứng chờ duyệt", "TuChoDuyet", "TienTuChoDuyet", "tam-ung", "warn"],
            ["TuChuaChi", "Tạm ứng đã duyệt, chưa chi", "TuChuaChi", "TienTuChuaChi", "tam-ung", "warn"],
            ["TtChoDuyet", "Thanh toán tạm ứng chờ duyệt", "TtChoDuyet", "TienTtChoDuyet", "tt-tam-ung", ""],
            ["DnChoDuyet", "Đề nghị thanh toán chờ duyệt", "DnChoDuyet", "TienDnChoDuyet", "de-nghi-tt", "warn"],
            ["DnChuaChi", "Đề nghị đã duyệt, chưa chi", "DnChuaChi", "TienDnChuaChi", "de-nghi-tt", ""]
        ];
        function urlTreo(tab, id) { return "/QuanLyTamUng/Index?duAnId=" + encodeURIComponent(String(id).toUpperCase()) + "#" + tab; }
        function veTreo(r) {
            var $t = $b.find(".cpb-treo"), k = treoCua(r);
            if (!k || !(+k.SoTreo > 0)) { $t.prop("hidden", true).empty(); return; }
            var kh = +r.KeHoach || 0, dung = +r.TongThucTe || 0, cho = +k.TienSapChi || 0, se = kh && cho && dung + cho > kh;
            $t.prop("hidden", false).attr("class", "cpb-muc cpb-treo" + (se || +k.TuQuaHan ? " bad" : "")).html(
                "<h3><i class='fas fa-hourglass-half'></i>Khoản treo<small>" + k.SoTreo + " phiếu · bấm để mở Tạm ứng – Thanh toán của dự án</small></h3>" +
                (cho ? "<p class='cpb-treo-ghi" + (se ? " bad" : "") + "'><i class='fas fa-" + (se ? "exclamation-triangle" : "info-circle") + "'></i>Chờ duyệt / chưa chi <b>" + gon(cho) +
                    "</b> chưa tính vào tổng chi phí" + (kh ? " — duyệt hết thì còn lại <b>" + gon(kh - dung - cho) + "</b>" + (se ? " (vượt kế hoạch)" : "") : "") + ".</p>" : "") +
                "<div class='cpb-treo-ds'>" + TREO.filter(function (x) { return +k[x[2]] > 0; }).map(function (x) {
                    return "<a class='cpb-treo-o " + x[5] + "' href='" + urlTreo(x[4], r.DuAnId) + "'><span>" + x[1] + (x[0] === "TuQuaHan" ? " > " + (k.SoNgayQuaHan || 30) + " ngày" : "") + "</span><b>" + k[x[2]] + "</b>" +
                        (x[3] ? "<em>" + gon(k[x[3]]) + "</em>" : "") + "</a>";
                }).join("") + "</div>");
        }
        function coLuong() { return ((st.d && st.d.Tong) || {}).MucXem >= 2; }
        function veSo() {
            var t = st.d.Tong || {}, l = coLuong();
            var tu = t.TuNgay ? "Từ " + ngay(t.TuNgay) : "";
            $b.find(".cpb-so").html([
                ["Kế hoạch", "file-invoice-dollar", gon(t.KeHoach), (t.SoCoKeHoach || 0) + "/" + (t.SoDuAn || 0) + " dự án", ""],
                ["Đã chi", "money-bill-wave", gon(t.DaChi), tu, ""],
                ["Dự kiến chi", "hourglass-half", gon(t.DuKienChi), +t.PhaiTraNCC ? "Gồm phải trả NCC " + gon(t.PhaiTraNCC) : "Đã duyệt chưa chi", "warn"],
                l ? ["Lương phân bổ", "user-tie", gon(t.ChiPhiLuong), +t.LuongTamTinh ? "Tạm tính " + gon(t.LuongTamTinh) : "Theo giờ công", ""] : null,
                ["Tổng chi phí", "calculator", gon(t.TongThucTe), "Gồm dự kiến" + (l ? ", lương" : ""), ""],
                ["Thực thu", "hand-holding-usd", gon(t.ThucThu), +t.PhaiThuKH ? "Còn phải thu " + gon(t.PhaiThuKH) : "Doanh thu " + gon(t.DoanhThu), "ok"],
                l ? ["Ước lợi nhuận", "chart-line", gon(t.LoiNhuanUoc), "Khi kết thúc", +t.LoiNhuanUoc < 0 ? "bad" : "ok"] : null
            ].filter(Boolean).map(function (x) {
                return "<div class='cpb-o " + x[4] + "' title='" + E(x[3]) + "'><span><i class='fas fa-" + x[1] + "'></i>" + x[0] + "</span><b>" + E(x[2]) + "</b><small>" + E(x[3]) + "</small></div>";
            }).join(""));
        }
        var UU = { VUOT: 0, PS_KHONG_KH: 1, SAP_VUOT: 2, TRONG_NS: 3, CHUA_PS: 4, CHUA_KH: 5 };
        function sapXep(l) {
            var k = st.sx;
            return l.sort(function (a, b) {
                if (k === "tt") return (+b.TongThucTe || 0) - (+a.TongThucTe || 0);
                if (k === "pt") return (+b.TyLeDung || -1) - (+a.TyLeDung || -1);
                if (k === "ln") return (a.LoiNhuanUoc == null ? 1e18 : +a.LoiNhuanUoc) - (b.LoiNhuanUoc == null ? 1e18 : +b.LoiNhuanUoc);
                if (k === "ma") return String(a.MaDuAn || "").localeCompare(String(b.MaDuAn || ""), "vi");
                return (UU[a.TinhTrang] - UU[b.TinhTrang]) || ((+b.TongThucTe || 0) - (+a.TongThucTe || 0));
            });
        }
        function veDs() {
            if (!st.d) return;
            var all = st.d.DuAn || [], dem = {};
            all.forEach(function (r) { dem[r.TinhTrang] = (dem[r.TinhTrang] || 0) + 1; });
            $b.find(".cpb-chip").html("<button type='button' data-c='' class='" + (st.chip ? "" : "on") + "'>Tất cả <b>" + all.length + "</b></button>" +
                Object.keys(TT).filter(function (k) { return dem[k]; }).map(function (k) {
                    return "<button type='button' data-c='" + k + "' class='" + TT[k][2] + (st.chip === k ? " on" : "") + "'><i class='fas fa-" + TT[k][1] + "'></i>" + TT[k][0] + " <b>" + dem[k] + "</b></button>";
                }).join("") + (function () { var n = all.filter(coTreo).length; return n ? "<button type='button' data-c='TREO' class='warn" + (st.chip === "TREO" ? " on" : "") + "' title='Dự án có tạm ứng / đề nghị thanh toán đang treo'><i class='fas fa-hourglass-half'></i>Có khoản treo <b>" + n + "</b></button>" : ""; })());
            var q = chuan(st.tim);
            var l = sapXep(all.filter(function (r) { return (!st.chip || r.TinhTrang === st.chip || (st.chip === "TREO" && coTreo(r))) && (!q || chuan(r.MaDuAn + " " + r.TenDuAn + " " + r.ChuDauTu).indexOf(q) >= 0); }));
            $b.find(".cpb-dem").text(l.length + " dự án");
            $b.find(".cpb-ds").html(l.length ? l.map(function (r) {
                var t = TT[r.TinhTrang] || ["", "circle", "mute"], pt = r.TyLeDung == null ? null : +r.TyLeDung;
                var on = String(r.DuAnId).toUpperCase() === st.id;
                var qrT = window.SBChamNhanh && SBChamNhanh.qrNho ? SBChamNhanh.qrNho(r.DuAnId) : "";   // 07/12: QR dự án luôn hiện cạnh tên (anh em của nút dòng)
                return "<div style='position:relative'><button type='button' class='cpb-d " + t[2] + (on ? " on" : "") + "' data-id='" + E(String(r.DuAnId).toUpperCase()) + "'" + (qrT ? " style='padding-right:75px'" : "") + ">" +
                    "<div class='cpb-d-1'><b>" + (window.SBDuAnAnh ? SBDuAnAnh.html(r.DuAnId, r.MaDuAn, { kieu: "phu", ten: r.TenDuAn }) : "") + E(r.MaDuAn || r.TenDuAn) + "</b><em>" + gon(r.TongThucTe) + "</em></div>" +
                    "<div class='cpb-d-2'>" + E(r.TenDuAn || "") + "</div>" +
                    "<div class='cpb-d-3'><span class='cpb-tt " + t[2] + "'><i class='fas fa-" + t[1] + "'></i>" + t[0] + "</span>" +
                    (pt == null ? "<span style='margin-left:auto'>KH " + gon(r.KeHoach) + "</span>" : "<div class='cpb-thanh'><i style='width:" + Math.min(pt, 100) + "%'></i></div><span>" + pt.toLocaleString("vi-VN") + "%</span>") +
                    "</div>" + (function () {   // 11/12: khoản treo
                        var k = treoCua(r); if (!k || !(+k.SoTreo > 0)) return "";
                        var se = r.TinhTrang !== "VUOT" && +r.KeHoach && +k.TienSapChi && (+r.TongThucTe || 0) + (+k.TienSapChi) > +r.KeHoach;
                        return "<div class='cpb-d-4 " + (se || +k.TuQuaHan ? "bad" : "warn") + "'><i class='fas fa-hourglass-half'></i>" + k.SoTreo + " khoản treo" +
                            (+k.TienSapChi ? " · chờ " + gon(k.TienSapChi) : "") + (+k.TuQuaHan ? " · " + k.TuQuaHan + " tạm ứng quá hạn" : "") + (se ? " · sẽ vượt KH" : "") + "</div>";
                    })() + "</button>" + (qrT ? "<span style='position:absolute;top:8px;right:15px;line-height:0'>" + qrT + "</span>" : "") + "</div>";   // 07/12: QR cách mép phải 15px = vạch màu 3px + đệm 12px bên trái → hai mép cân
            }).join("") : "<div class='cpb-trong'>Không có dự án phù hợp.</div>");
        }
        function chon(id, khongCuon) {
            if (st.sua) { var a_ = arguments; return dongSua(false, function () { chon.apply(null, a_); }); }   // đang sửa kế hoạch: hỏi trước khi bỏ
            st.id = String(id || "").toUpperCase();
            $b.find(".cpb-d").removeClass("on").filter("[data-id='" + st.id + "']").addClass("on");
            if (!khongCuon) $b.addClass("xem-ct");
            var r = (st.d.DuAn || []).filter(function (x) { return String(x.DuAnId).toUpperCase() === st.id; })[0];
            if (!r) return;
            try { history.replaceState(null, "", location.pathname + "?duAnId=" + st.id); } catch (e) { }
            if (o.khiChon) o.khiChon(r);
            veCt(r);
            if (!khongCuon && window.innerWidth < 992) { var top = $b.find(".cpb-than")[0].getBoundingClientRect().top + window.scrollY - 70; window.scrollTo({ top: top, behavior: "smooth" }); }
        }
        function veCt(r) {
            var t = TT[r.TinhTrang] || ["", "circle", "mute"], l = coLuong(), kh = +r.KeHoach || 0;
            var conLai = kh ? kh - (+r.TongThucTe || 0) : null;
            var $c = $b.find(".cpb-ct").html(
                "<div class='cpb-ct-dau'><button type='button' class='cpb-nut chiico cpb-lai' title='Danh sách dự án' aria-label='Danh sách dự án'><i class='fas fa-arrow-left'></i></button>" +
                (window.SBDuAnAnh ? SBDuAnAnh.html(r.DuAnId, r.MaDuAn, { sua: true, ten: r.TenDuAn }) : "") +   // 13/12: ảnh đại diện dự án (đổi theo quyền Cập nhật dự án / chủ trì)
                "<div class='t'><h2>" + E(r.MaDuAn ? r.MaDuAn + " · " : "") + E(r.TenDuAn || "") + "</h2>" +
                "<p><span class='cpb-tt " + t[2] + "'><i class='fas fa-" + t[1] + "'></i>" + t[0] + "</span>" + (r.ChuDauTu ? " · " + E(r.ChuDauTu) : "") +
                (r.KeHoachId ? " · Kế hoạch v" + E(r.PhienBan) + " " + E(r.TrangThaiKHText || "") : "") + (r.NgayChiCuoi ? " · Chi gần nhất " + ngay(r.NgayChiCuoi) : "") + "</p></div>" +
                (window.SBChamNhanh && SBChamNhanh.qrNho ? SBChamNhanh.qrNho(r.DuAnId) : "") +   // 07/12: QR dự án cạnh tên
                "<div class='n'>" + (r.KeHoachId
                    ? (co("GN", "CapNhat") ? "<button type='button' class='cpb-nut chinh' data-lenh='ghi' title='Ghi nhận chi phí thực tế theo từng dòng kế hoạch'><i class='fas fa-receipt'></i>Ghi nhận chi</button>" : "") +
                      (co("KH", "CapNhat") ? "<button type='button' class='cpb-nut' data-lenh='sua' title='Sửa kế hoạch dự trù'><i class='fas fa-pen'></i>Sửa kế hoạch</button>" : "") +
                      (co("KH", "Xem") ? "<button type='button' class='cpb-nut chiico' data-lenh='xem' title='Xem kế hoạch' aria-label='Xem kế hoạch'><i class='fas fa-eye'></i></button>" +
                      "<button type='button' class='cpb-nut chiico' data-lenh='excel' title='Xuất kế hoạch ra Excel' aria-label='Xuất kế hoạch ra Excel'><i class='fas fa-file-excel'></i></button>" +
                      "<button type='button' class='cpb-nut chiico' data-lenh='word' title='Xuất «Kế hoạch triển khai» ra Word' aria-label='Xuất Kế hoạch triển khai ra Word'><i class='fas fa-file-word'></i></button>" : "")
                    : co("KH", "Them") ? "<button type='button' class='cpb-nut chinh' data-lenh='lap' title='Lập kế hoạch dự trù cho dự án này'><i class='fas fa-plus'></i>Lập kế hoạch</button>" : "") +
                (o.thuong && r.KeHoachId ? "<button type='button' class='cpb-nut chiico' data-lenh='thuong' title='Thưởng tiết kiệm' aria-label='Thưởng tiết kiệm'><i class='fas fa-award'></i></button>" : "") +   // 16/12
                (o.nutPhu ? "<button type='button' class='cpb-nut chiico cpb-phu' title='" + E(o.nutPhu[0]) + "' aria-label='" + E(o.nutPhu[0]) + "'><i class='fas fa-" + o.nutPhu[1] + "'></i></button>" : "") +
                "</div></div>" +
                "<div class='cpb-ct-than'><div class='cpb-ct-so' style='--n:" + (l ? 6 : 5) + "'>" + [
                    ["Kế hoạch", gon(r.KeHoach), r.KeHoachId ? "" : "Chưa lập", ""],
                    ["Tổng chi phí", gon(r.TongThucTe), r.TyLeDung == null ? "" : (+r.TyLeDung).toLocaleString("vi-VN") + "% kế hoạch", t[2] === "bad" ? "bad" : ""],
                    ["Còn lại", conLai == null ? "—" : gon(conLai), conLai != null && conLai < 0 ? "Vượt kế hoạch" : "", conLai != null && conLai < 0 ? "bad" : ""],
                    ["Thời vụ", gon(r.NhanCongThoiVu), "Nhân công", ""],
                    ["Thực thu", gon(r.ThucThu), +r.PhaiThuKH ? "Còn phải thu " + gon(r.PhaiThuKH) : "HĐ " + gon(r.GiaTriHD), "ok"],
                    l ? ["Ước lợi nhuận", gon(r.LoiNhuanUoc), "Hiện tại " + gon(r.LoiNhuanThucTe), +r.LoiNhuanUoc < 0 ? "bad" : "ok"] : null
                ].filter(Boolean).map(function (x) { return "<div class='cpb-o " + x[3] + "'><span>" + x[0] + "</span><b>" + E(x[1]) + "</b>" + (x[2] ? "<small>" + E(x[2]) + "</small>" : "") + "</div>"; }).join("") + "</div>" +
                "<div class='cpb-muc cpb-treo' hidden></div>" +   // 11/12: khoản treo (veTreo)
                "<div class='cpb-muc'><h3><i class='fas fa-tachometer-alt'></i>Mức dùng kế hoạch<small>vạch đen = kế hoạch</small></h3>" + thanhDung(r, l) + "</div>" +
                "<div class='cpb-2'><div class='cpb-muc cpb-nguon'><h3><i class='fas fa-layer-group'></i>Theo nguồn</h3><div class='cpb-trong'><i class='fas fa-circle-notch fa-spin'></i></div></div>" +
                "<div class='cpb-muc cpb-thang'><h3><i class='fas fa-calendar-alt'></i>Theo tháng</h3><div class='cpb-trong'><i class='fas fa-circle-notch fa-spin'></i></div></div></div>" +
                "<div class='cpb-2'><div class='cpb-muc cpb-cv'><h3><i class='fas fa-tasks'></i>Kế hoạch ↔ thực tế theo dòng</h3><div class='cpb-trong'><i class='fas fa-circle-notch fa-spin'></i></div></div>" +
                "<div class='cpb-muc cpb-khoan'><h3><i class='fas fa-list'></i>Khoản chi</h3><div class='cpb-trong'><i class='fas fa-circle-notch fa-spin'></i></div></div></div>" +
                "<div class='cpb-muc cpb-tu' hidden></div>" +
                "<div class='cpb-muc cpb-khoanngam' hidden></div>" +   // 11/12: khoán ngầm — chỉ CEO / Kế toán (sb-duan-khoan.js; người khác giữ ẩn)
                "<p class='cpb-ghi'><i class='fas fa-info-circle'></i> Tổng chi phí = đã chi + dự kiến chi (đã duyệt chưa chi, chấm công thời vụ tạm tính)" + (l ? " + lương nhân viên phân bổ theo giờ công" : "") + ". Tạm ứng chưa quyết toán không tính vào đây, xem ở mục khoản treo.</p></div>");
            if (o.nutPhu) $c.find(".cpb-phu").on("click", function () { o.nutPhu[2](r); });
            veTreo(r);
            if (window.SBKhoan) SBKhoan.khoi($c.find(".cpb-khoanngam"), r.DuAnId);
            if (st.lapNgay) { st.lapNgay = false; if (!r.KeHoachId && co("KH", "Them")) setTimeout(function () { lenh("lap"); }, 60); }
            var id = r.DuAnId, kq = khoang();
            /* 13/12/2026 — vẽ lại chi tiết cùng dự án + cùng kỳ (vd. /Home/QuyenChiTiet trả về sau khcp-ds) dùng lại
               kết quả đã gọi, không gọi lại khcp-nguon / khcp-tamung / khcp-cv (trước đây mở trang gọi 2 lần) */
            var kNho = String(id).toUpperCase() + "|" + JSON.stringify(kq);
            if (!st.ctNho || st.ctNho.k !== kNho) st.ctNho = { k: kNho, g: {} };
            var nho = st.ctNho.g, goiNho = function (l, d) { return nho[l] || (nho[l] = goi(l, d).fail(function () { if (st.ctNho && st.ctNho.g === nho) delete nho[l]; })); };
            goiNho("khcp-nguon", $.extend({ DuAnId: id }, kq)).done(function (x) { if (String(id).toUpperCase() === st.id) veNguon(x || {}, r); })
                .fail(function (msg) { $c.find(".cpb-nguon .cpb-trong,.cpb-thang .cpb-trong,.cpb-khoan .cpb-trong").text(msg); });
            // 06/12/2026: tạm ứng công tác (chi − thu hồi) — lỗi/SP chưa có thì bỏ qua, bảng dòng kế hoạch vẫn hiện
            var pTu = $.Deferred();
            goiNho("khcp-tamung", { DuAnId: id }).done(function (y) { pTu.resolve(y || null); }).fail(function () { pTu.resolve(null); });
            goiNho("khcp-cv", { DuAnId: id }).done(function (x) {
                pTu.done(function (tu) { if (String(id).toUpperCase() !== st.id) return; st.tu = tu; veCv(x || {}, id); veTu(tu); });
            }).fail(function (msg) { $c.find(".cpb-cv .cpb-trong").text(msg); pTu.done(function (tu) { if (String(id).toUpperCase() === st.id) { st.tu = tu; veTu(tu); } }); });
        }
        function thanhDung(r, l) {
            var a = +r.DaChi || 0, b = +r.DuKienChi || 0, c = l ? (+r.ChiPhiLuong || 0) : 0, kh = +r.KeHoach || 0;
            var max = Math.max(kh, a + b + c, 1), p = function (v) { return (v / max * 100).toFixed(2) + "%"; };
            return "<div class='cpb-dung'><span class='a' style='width:" + p(a) + "'></span><span class='b' style='width:" + p(b) + "'></span>" + (c ? "<span class='c' style='width:" + p(c) + "'></span>" : "") +
                (kh ? "<i class='vach' style='left:" + p(kh) + "' title='Kế hoạch " + tien(kh) + "'></i>" : "") + "</div>" +
                "<div class='cpb-chu'><span><i class='o' style='background:var(--primary-color,#4b69bd)'></i>Đã chi " + gon(a) + "</span><span><i class='o' style='background:var(--warning-color,#e0a10b)'></i>Dự kiến " + gon(b) + (+r.PhaiTraNCC ? " <small>(phải trả NCC " + gon(r.PhaiTraNCC) + ")</small>" : "") + "</span>" +
                (l ? "<span><i class='o' style='background:var(--info-color,#5aa3d8)'></i>Lương " + gon(c) + (+r.LuongTamTinh ? " <small>(tạm tính " + gon(r.LuongTamTinh) + ")</small>" : "") + "</span>" : "") + "<span>Kế hoạch <b>" + (kh ? gon(kh) : "chưa lập") + "</b></span></div>";
        }
        function veNguon(x, r) {
            var $c = $b.find(".cpb-ct"), ng = (x.Nguon || []).slice().sort(function (p, q) { return ((+q.DaChi || 0) + (+q.DuKien || 0)) - ((+p.DaChi || 0) + (+p.DuKien || 0)); });
            var max = 1; ng.forEach(function (n) { max = Math.max(max, (+n.DaChi || 0) + (+n.DuKien || 0)); });
            $c.find(".cpb-nguon").html("<h3><i class='fas fa-layer-group'></i>Theo nguồn</h3>" + (ng.length ? ng.map(function (n) {
                var v = (+n.DaChi || 0) + (+n.DuKien || 0);
                return "<div class='cpb-hang' title='Đã chi " + tien(n.DaChi) + " · dự kiến " + tien(n.DuKien) + "'><span class='ten'><i class='fas fa-" + (NG[n.Nguon] || "circle") + "'></i>" + E(n.TenNguon) + (n.SoKhoan ? " <small>(" + n.SoKhoan + ")</small>" : "") + "</span>" +
                    "<div class='cpb-thanh'><i style='width:" + (v / max * 100).toFixed(1) + "%'></i></div><span class='so'>" + gon(v) + "</span></div>";
            }).join("") : "<div class='cpb-trong'>Chưa phát sinh chi phí.</div>"));
            var th = (x.Thang || []).slice().sort(function (p, q) { return (p.Nam * 12 + p.Thang) - (q.Nam * 12 + q.Thang); }).slice(-12), mx = 1;
            th.forEach(function (n) { mx = Math.max(mx, (+n.DaChi || 0) + (+n.DuKien || 0) + (+n.Luong || 0)); });
            $c.find(".cpb-thang").html("<h3><i class='fas fa-calendar-alt'></i>Theo tháng<small>12 tháng gần nhất</small></h3>" + (th.length ? "<div class='cpb-cot'>" + th.map(function (n) {
                var a = +n.DaChi || 0, b = +n.DuKien || 0, c = +n.Luong || 0, h = function (v) { return (v / mx * 110).toFixed(1) + "px"; };
                return "<div title='T" + n.Thang + "/" + n.Nam + ": đã chi " + tien(a) + " · dự kiến " + tien(b) + " · lương " + tien(c) + "'><em>" + gon(a + b + c) + "</em><div class='tru'>" +
                    "<span style='height:" + h(a) + ";background:var(--primary-color,#4b69bd)'></span><span style='height:" + h(b) + ";background:var(--warning-color,#e0a10b)'></span><span style='height:" + h(c) + ";background:var(--info-color,#5aa3d8)'></span>" +
                    "</div><small>T" + n.Thang + "/" + String(n.Nam).slice(2) + "</small></div>";
            }).join("") + "</div>" : "<div class='cpb-trong'>Chưa có số liệu theo tháng.</div>"));
            var kh = (x.Khoan || []).slice().sort(function (p, q) { return String(q.Ngay || "").localeCompare(String(p.Ngay || "")); });
            $c.find(".cpb-khoan").html("<h3><i class='fas fa-list'></i>Khoản chi<small>" + kh.length + " khoản</small></h3>" + (kh.length ? "<div class='cpb-cuon'><table class='cpb-bang'><thead><tr><th>Ngày</th><th>Nội dung</th><th class='so'>Số tiền</th></tr></thead><tbody>" + kh.map(function (k) {
                var tenNg = ((x.Nguon || []).filter(function (n) { return n.Nguon === k.Nguon; })[0] || {}).TenNguon || k.Nguon;
                return "<tr><td style='white-space:nowrap'>" + ngay(k.Ngay) + "</td><td>" + (k.Url ? "<a href='" + E(k.Url) + "'>" + E(k.NoiDung || tenNg) + "</a>" : E(k.NoiDung || tenNg)) + "<small>" + E(tenNg) + (k.TrangThai ? " · " + E(k.TrangThai) : "") + "</small></td>" +
                    "<td class='so'>" + tien(k.SoTien) + (+k.DuKien ? "<small>dự kiến</small>" : "") + "</td></tr>";
            }).join("") + "</tbody></table></div>" : "<div class='cpb-trong'>Chưa có khoản chi.</div>"));
        }
        /* Kế hoạch ↔ thực tế theo dòng + LIÊN KẾT dòng kế hoạch ↔ công việc (danh mục Công việc — định nghĩa giá trị sản lượng quy đổi tiền công).
           Lưu qua khcp-lienket (DUAN_KEHOACH_CHIPHI_CONGVIEC, có lịch sử) — cùng API cửa sổ «Theo dõi thời gian thực» (sb-khcp.js). */
        function veCv(x, duAnId, baoLuu) {
            var d = x.Dong || [], ng = x.NgoaiKeHoach || [], dm = x.DanhMuc || [], doi = {}, loiLuu = "";
            function cvId(r) { return doi[r.DongId] !== undefined ? doi[r.DongId] : r.CongViecId; }
            var tuT = (st.tu && st.tu.Tong) || {}, tuDong = String(tuT.DongKeHoachId || "").toUpperCase();
            if (tuDong) d.forEach(function (r) { if (String(r.DongId || "").toUpperCase() === tuDong) { r.ThanhTienTT = (+r.ThanhTienTT || 0) + (+tuT.ChiPhi || 0); r.LaTamUng = 1; } });
            function chon(r) {
                var v = String(cvId(r) || "").toLowerCase();
                return "<select class='cpb-lk' data-dong='" + E(r.DongId) + "' aria-label='Công việc của dòng kế hoạch'><option value=''>— chưa gắn công việc —</option>" +
                    dm.map(function (c) { return "<option value='" + E(c.Id) + "'" + (String(c.Id).toLowerCase() === v ? " selected" : "") + ">" + E(c.TenGoi + (c.Ma ? " (" + c.Ma + ")" : "")) + "</option>"; }).join("") + "</select>" +
                    (!cvId(r) && r.GoiYId ? "<button type='button' class='cpb-nut chiico cpb-goiy' data-dong='" + E(r.DongId) + "' data-cv='" + E(r.GoiYId) + "' title='Dùng gợi ý theo tên' aria-label='Dùng gợi ý theo tên'><i class='fas fa-magic'></i></button>" : "");
            }
            function ve() {
                var tkh = 0, ttt = 0, co = 0, goiY = 0, sua = Object.keys(doi).length;
                d.forEach(function (r) { tkh += +r.ThanhTienKH || 0; ttt += +r.ThanhTienTT || 0; if (cvId(r)) co++; else if (r.GoiYId) goiY++; });
                $b.find(".cpb-cv").html("<h3><i class='fas fa-tasks'></i>Kế hoạch ↔ thực tế theo dòng<small>" + co + "/" + d.length + " dòng đã gắn công việc</small></h3>" +
                    /* 07/12/2026 — «Lưu liên kết» báo kết quả ngay trên thanh (không thông báo nổi): lưu xong nạp lại bảng tại chỗ + «✓ Đã lưu N liên kết lúc …»; lỗi hiện đỏ, giữ lựa chọn */
                    (d.length ? (dm.length ? "<div class='cpb-lk-thanh'>" +
                        (loiLuu ? "<span class='cpb-lk-bao loi' role='alert'><i class='fas fa-exclamation-circle'></i>" + E(loiLuu) + "</span>" :
                            baoLuu && !sua ? "<span class='cpb-lk-bao' role='status'><i class='fas fa-check-circle'></i>" + E(baoLuu) + "</span>" : "") + (goiY ? "<button type='button' class='cpb-nut cpb-goiy-het'><i class='fas fa-magic'></i>Áp gợi ý (" + goiY + ")</button>" : "") +
                        "<button type='button' class='cpb-nut chinh cpb-lk-luu'" + (sua ? "" : " disabled") + "><i class='fas fa-save'></i>Lưu liên kết" + (sua ? " (" + sua + ")" : "") + "</button></div>" : "") +
                        "<div class='cpb-cuon'><table class='cpb-bang'><thead><tr><th>Dòng kế hoạch · công việc</th><th class='so'>Kế hoạch</th><th class='so'>Thực tế</th><th class='so'>%</th></tr></thead><tbody>" + d.map(function (r) {
                        var kh = +r.ThanhTienKH || 0, tt = r.ThanhTienTT == null ? null : +r.ThanhTienTT, pt = kh && tt != null ? Math.round(tt / kh * 100) : null;
                        return "<tr><td>" + E(r.NoiDungChi || "") + (dm.length ? "<div class='cpb-lk-o'>" + chon(r) + "</div>" : "<small>" + (r.TenCongViec ? "<i class='fas fa-link'></i> " + E(r.TenCongViec) : "Chưa gắn công việc") + "</small>") + "</td>" +
                            "<td class='so'>" + tien(kh) + (r.KhoiLuongKH != null || r.SoLuongKH ? "<small>KL " + tien(r.KhoiLuongKH != null ? r.KhoiLuongKH : r.SoLuongKH) + (r.KhoiLuongKH != null && r.DonViCongViec ? " " + E(r.DonViCongViec) : "") + "</small>" : "") + "</td><td class='so'>" + (tt == null ? "—" : tien(tt)) + (r.LaTamUng ? "<small>tạm ứng − thu hồi</small>" : "") + (r.KhoiLuongTT != null && r.CongViecId ? "<small>KL " + tien(r.KhoiLuongTT) + "</small>" : "") + "</td><td class='so " + (pt > 100 ? "am" : "") + "'>" + (pt == null ? "—" : pt + "%") + "</td></tr>";
                    }).join("") + "</tbody><tfoot><tr><td><b>Cộng</b></td><td class='so'><b>" + tien(tkh) + "</b></td><td class='so'><b>" + tien(ttt) + "</b></td><td></td></tr></tfoot></table></div>"
                        : "<div class='cpb-trong'>Dự án chưa có kế hoạch dự trù.</div>") +
                    (ng.length ? "<h3 class='cpb-ngoai'><i class='fas fa-exclamation-circle'></i>Có sản lượng nhưng ngoài kế hoạch<small>" + ng.length + " công việc</small></h3><div class='cpb-cuon'><table class='cpb-bang'><thead><tr><th>Công việc</th><th class='so'>Khối lượng</th><th class='so'>Người</th><th class='so'>Tiền công</th></tr></thead><tbody>" +
                        ng.map(function (r) { return "<tr><td>" + E((r.TenCongViec || "?") + (r.MaCongViec ? " (" + r.MaCongViec + ")" : "")) + "</td><td class='so'>" + tien(r.KhoiLuong) + "</td><td class='so'>" + (r.SoNguoi || "") + "</td><td class='so am'>" + tien(r.ThanhTien) + "</td></tr>"; }).join("") + "</tbody></table></div>" : ""));
            }
            ve();
            $b.find(".cpb-cv").off(".lk")
                .on("change.lk", "select.cpb-lk", function () { doi[$(this).data("dong")] = this.value || null; loiLuu = ""; ve(); })
                .on("click.lk", ".cpb-goiy", function () { doi[$(this).data("dong")] = $(this).data("cv"); ve(); })
                .on("click.lk", ".cpb-goiy-het", function () { d.forEach(function (r) { if (!cvId(r) && r.GoiYId) doi[r.DongId] = r.GoiYId; }); ve(); })
                .on("click.lk", ".cpb-lk-luu", function () {
                    var ds = Object.keys(doi).map(function (k) { return { DongId: k, CongViecId: doi[k], HeSo: 1 }; });
                    if (!ds.length) return;
                    $(this).prop("disabled", true).html("<i class='fas fa-circle-notch fa-spin'></i>Đang lưu…");
                    goi("khcp-lienket", { DuAnId: duAnId, DanhSach: JSON.stringify(ds) }).done(function () {
                        var t = new Date(), bao = "Đã lưu " + ds.length + " liên kết lúc " + ("0" + t.getHours()).slice(-2) + ":" + ("0" + t.getMinutes()).slice(-2);
                        goi("khcp-cv", { DuAnId: duAnId }).done(function (y) { if (String(duAnId).toUpperCase() === st.id) veCv(y || {}, duAnId, bao); })  // st.tu giữ nguyên
                            .fail(function () { doi = {}; baoLuu = bao + " (chưa nạp lại được bảng — bấm Tải lại)"; ve(); });
                    }).fail(function (m) { loiLuu = "Chưa lưu được: " + (m || "lỗi máy chủ") + " — bấm Lưu để thử lại."; ve(); });
                });
        }
        /* 06/12/2026 — Tạm ứng công tác của dự án: đã tạm ứng + chi thêm khi quyết toán − thu hồi (thừa) = chi phí thuần,
           là «thực tế» của dòng kế hoạch «Tạm ứng công tác (chi − thu hồi)» (tự thêm 0đ, sp_DUAN_KHCP_TamUng). */
        function veTu(tu) {
            var $t = $b.find(".cpb-tu"), ds = (tu && tu.Phieu) || [], t = (tu && tu.Tong) || {};
            if (!ds.length) { $t.prop("hidden", true).empty(); return; }
            var o = [["Đã tạm ứng", t.DaTamUng, ""], ["Chi thêm (quyết toán)", t.ChiThem, ""], ["Thu hồi (trừ ra)", t.ThuHoi, "am"],
                     ["Chi phí thuần", t.ChiPhi, "chinh"], ["Chưa quyết toán", t.ChuaQuyetToan, ""], ["Chờ duyệt / chưa chi", t.ChuaChi, ""]];
            $t.prop("hidden", false).html("<h3><i class='fas fa-hand-holding-usd'></i>Tạm ứng công tác<small>" + ds.length + " phiếu · " +
                (t.DongKeHoachId ? "tính vào dòng kế hoạch «Tạm ứng công tác»" : "chưa có dòng trong kế hoạch (tự thêm khi có kế hoạch)") + "</small></h3>" +
                "<div class='cpb-tu-o'>" + o.map(function (x) { return "<div class='" + x[2] + "'><span>" + x[0] + "</span><b>" + (x[2] === "am" && +x[1] ? "−" : "") + tien(x[1]) + "</b></div>"; }).join("") + "</div>" +
                "<div class='cpb-cuon'><table class='cpb-bang'><thead><tr><th>Phiếu</th><th class='so'>Tạm ứng</th><th class='so'>Chi thêm</th><th class='so'>Thu hồi</th><th class='so'>Chi phí</th></tr></thead><tbody>" +
                ds.map(function (p) {
                    return "<tr><td><a href='/QuanLyTamUng/Index'>" + E(p.SoTamUng || "?") + "</a> <small>" + ngay(p.Ngay) + (p.NguoiYeuCau ? " · " + E(p.NguoiYeuCau) : "") + " · " + E(p.TrangThai || "") +
                        (p.LyDo ? "<br>" + E(p.LyDo) : "") + "</small></td><td class='so'>" + tien(p.TamUng) + "</td><td class='so'>" + (+p.ChiThem ? tien(p.ChiThem) : "—") + "</td>" +
                        "<td class='so am'>" + (+p.ThuHoi ? "−" + tien(p.ThuHoi) : "—") + "</td><td class='so'><b>" + (+p.DaChi ? tien(p.ChiPhi) : "—") + "</b></td></tr>";
                }).join("") + "</tbody></table></div>");
        }
        /* 12/12/2026 «Cập nhật dư an.docx» hình 4: «Kế hoạch triển khai» → màn Xem trước & Xuất văn bản (sb-khtk-vanban.js: thiết lập, kiểm tra, In / PDF / Word theo mẫu công ty) */
        function xuatWord(r) {
            var mo = function () { if (window.SBKhtk) SBKhtk.mo(r.DuAnId, r.TenDuAn || r.MaDuAn || ""); };
            if (window.SBKhtk) return mo();
            $.ajax({ url: "/js/sb-khtk-vanban.js?v=1212a", dataType: "script", cache: true }).done(mo)
                .fail(function () { var m = "Không nạp được màn xuất văn bản."; if (window.toastr) toastr.error(m); else alert(m); });
            if (!$("link[href*='sb-duan-3tab.css']").length) $("<link rel='stylesheet' href='/css/sb-duan-3tab.css?v=1212k'>").appendTo("head");
        }
        function hienTai() { return (st.d && st.d.DuAn || []).filter(function (x) { return String(x.DuAnId).toUpperCase() === st.id; })[0]; }
        function lenh(l) {
            var r = hienTai(); if (!r) return;
            if (l === "lap") return st.sua ? dongSua(false) : suaTaiCho(r, true);   // 07/12: lập NHÚNG tại chỗ (dự án chọn sẵn)
            if (!r.KeHoachId) return;
            if (l === "thuong") return thuongTaiCho(r);   // 16/12: thưởng tiết kiệm NHÚNG cột phải
            if (l === "word") return xuatWord(r, this);   // 11/12: «Kế hoạch triển khai» Word (sp_DUAN_KeHoachTrienKhai, không giá trị HĐ / khoán)
            if (typeof showModal !== "function") { location.href = "/KeHoachChiPhi/Index"; return; }
            if (l === "ghi") return suaTaiCho(r, false, true);   // 07/12: ghi nhận chi NHÚNG cột phải như Sửa / Lập kế hoạch
            if (l === "sua") return suaTaiCho(r);   // 07/12: sửa NHÚNG trong khung chi tiết (chủ dự án «hạn chế dùng cửa sổ»)
            if (l === "xem") return suaTaiCho(r, false, "xem");   // 07/12: xem kế hoạch NHÚNG cột phải (chỉ đọc)
            if (l === "excel") return suaTaiCho(r, false, "excel");   // 07/12: xuất Excel → xem trước NHÚNG cột phải (In / Tải về trong khung)
        }
        /* 07/12/2026 — «Sửa kế hoạch» NHÚNG tại chỗ: nạp đúng partial popup sẵn có (/KeHoachChiPhi/ShowUpdatePopup → PopupDetailNew:
           lưới dự trù kiểu Excel sb-kh-excel/sb-kh-dutru, tiến độ, thưởng, thu…) vào khung chi tiết thay cho cửa sổ. Lưu vẫn qua
           /KeHoachChiPhi/Post (BE kiểm + lịch sử như cũ). hideModal() của partial (sau Lưu/Duyệt) → đóng khung + nạp lại số;
           closePopUp() (nút Đóng) / Esc / bấm lại «Sửa kế hoạch» / đổi dự án → huỷ, có sửa thì hỏi trước. Popup khác mở từ trong khung vẫn đóng như cũ. */
        /* lap = true: «Lập kế hoạch» nhúng (partial ShowInsertPopup — cùng PopupDetailNew), r = dự án chọn sẵn hoặc null (chọn trong ô Dự án) */
        /* ghi = true: «Ghi nhận chi» nhúng (partial /GhiNhanChiPhiThucTeDuAn/ShowUpdatePopup): mỗi khoản chi lưu ngay bằng «Lưu khoản chi»
           (BE kiểm như cũ) → không có nút Lưu chung; «Đóng» / Esc đóng khung, đang nhập dở khoản chi thì hỏi; đã lưu khoản nào thì nạp lại số. */
        /* ghi = "xem": «Xem kế hoạch» nhúng (partial /KeHoachChiPhi/ShowViewPopup, chỉ đọc — không hỏi khi đóng); xemId = bản khác (về bản hiện tại).
           Nút «Sửa» trong màn xem → chuyển thẳng sang sửa nhúng; «Lịch sử» / «Đề nghị điều chỉnh» vẫn mở hộp riêng như cũ. */
        function suaTaiCho(r, lap, ghi, xemId, tuXem) {
            if (st.sua) return dongSua(false);   // bấm lại = huỷ
            var ds = ghi === "ds", xls = ghi === "excel" || ds, xem = ghi === "xem" || xls; if (xem) ghi = false;
            if (ds ? !st.d : xem ? !co("KH", "Xem") : ghi ? !co("GN", "CapNhat") : !co("KH", lap ? "Them" : "CapNhat")) return;
            if ($("#frmKeHoachChiPhi,#frmGhiNhanChiPhiThucTeDuAn").length) { if (window.showErrorNotify) showErrorNotify("Đang mở một kế hoạch khác — đóng cửa sổ đó trước."); return; }
            var $c = $b.find(".cpb-ct"), nut = ds ? "xuat" : xls ? "excel" : xem ? "xem" : ghi ? "ghi" : lap ? "lap" : "sua",
                s = { duAn: r ? String(r.DuAnId).toUpperCase() : null, lap: !!lap, ghi: !!ghi, xem: xem, ds: ds, frm: ghi ? "#frmGhiNhanChiPhiThucTeDuAn" : "#frmKeHoachChiPhi", nut: nut, daSua: false, daLuu: false, mau: null, goc: { hide: window.hideModal, close: window.closePopUp } };
            s.xemCt = $b.hasClass("xem-ct");   // tắt khung → trả về đúng như trước (điện thoại: đang ở danh sách thì về danh sách)
            st.sua = s;
            $b.addClass("xem-ct");   // điện thoại: đang ở danh sách → sang khung chi tiết
            $c.toggleClass("lap-moi", (!!lap && !r) || ds);   // danh sách: không thuộc dự án nào → ẩn đầu dự án
            if (lap) $b.find(".cpb-lap").addClass("on");
            if (ds) $b.find(".cpb-xuat").addClass("on").attr("title", "Đóng xem trước (Esc)");
            var datDay = function () {   // thanh Lưu ghim trên chân trang cố định (điện thoại): chỉ chừa phần chân trang ĐÈ lên khung cuộn thật (khung cuộn có thể đã ngắn hơn cửa sổ)
                var $ft = $(".main-footer:visible"), day = 0;
                if ($ft.length && $ft.css("position") === "fixed") {
                    var sc = $b.closest(".content.cpda-page")[0] || $b.parent()[0], r = sc.getBoundingClientRect();
                    var day0 = (sc.scrollHeight > sc.clientHeight + 1) ? r.top + sc.clientTop + sc.clientHeight : window.innerHeight;
                    day = Math.round(day0 - Math.min($ft[0].getBoundingClientRect().top, day0)) - (parseFloat(getComputedStyle(sc).paddingBottom) || 0);   // trừ đệm đáy khung cuộn (canDay): không thì hở khe lộ nội dung dưới thanh Lưu
                }
                $b[0].style.setProperty("--cpb-day", day + "px");
            };
            datDay(); $(window).off("resize.cpbday scroll.cpbday").on("resize.cpbday scroll.cpbday", datDay); $b.closest(".content.cpda-page").off("scroll.cpbday").on("scroll.cpbday", datDay);   // 07/12: tính lại khi đổi cỡ / xoay máy (chân trang đổi cao → hở khe lộ nội dung dưới thanh Lưu)
            $b.addClass("dang-sua"); $c.addClass("dang-sua").find("[data-lenh=" + nut + "]").addClass("on").attr("title", xem || ghi ? "Đóng (Esc)" : "Huỷ (Esc)");
            $c.find(".cpb-ct-than,.cpb-ct>.cpb-trong").prop("hidden", true);
            lapDay();   // ẩn hàng số chung → khung sửa (cột phải) cao hết màn (cách chân trang 26px)
            s.$h = $("<div class='cpb-sua' data-fit-nodaycan><div class='cpb-trong'><i class='fas fa-circle-notch fa-spin'></i> Đang mở kế hoạch…</div></div>").appendTo($c);
            window.hideModal = function () {
                var w = $("#popupWindowModal").data("kendoWindow");
                if (w && w.element.closest(".k-window").is(":visible")) return s.goc.hide && s.goc.hide.apply(this, arguments);
                if (s.ghi || s.xem) return dongSua(false);   // ghi nhận / xem: partial chỉ gọi khi đóng
                if (s.lap) { var moi = $("#DuAnId").val(); if (moi) st.id = String(moi).toUpperCase(); }   // lập xong → chọn dự án vừa lập khi nạp lại
                dongSua(true);   // partial gọi sau khi Lưu / Duyệt thành công → refreshGrid() ngay sau nạp lại số
            };
            $(document).off("keydown.cpbsua").on("keydown.cpbsua", function (e) {
                if (e.key !== "Escape" || !st.sua || e.isDefaultPrevented()) return;
                if ($(".k-window:visible,.modal.show,.k-animation-container:visible>.k-popup:visible,.swal2-container,.sbx-nen:visible").length) return;   // hộp khác đang mở: Esc của nó
                if ($(e.target).closest(".k-edit-cell,.k-dropdown,.k-combobox,.k-picker,.k-datepicker").length) return;
                e.preventDefault(); dongSua(false);
            });
            if (ghi) $(document).off("ajaxSuccess.cpbsua").on("ajaxSuccess.cpbsua", function (e, x, o) {   // lưu / xoá khoản chi thành công → mốc «chưa sửa» mới + nhớ nạp lại số khi đóng
                if (st.sua !== s || !o || !/GhiNhanChiPhiThucTeDuAn\/(Post|DeleteChiTiet)/i.test(o.url || "")) return;
                var j = x && x.responseJSON; if (j && j.IsSuccess === false) return;
                s.daLuu = true; s.daSua = false; setTimeout(function () { if (st.sua === s) s.mau = chup(); }, 600);
            });
            if (xls) {   // xuất tệp như cũ (/KeHoachChiPhi/ExportExcel) rồi dựng bản xem trước bằng bộ xem chung sbXemTruoc vào khung — không mở cửa sổ
                var loiX = function (m) {
                    if (st.sua !== s) return;
                    s.$h.html("<div class='cpb-trong'>" + E(m || "Lỗi khi xuất file.") + (tuXem ? " <button type='button' class='cpb-nut cpb-ve-xem'><i class='fas fa-arrow-left'></i>Kế hoạch</button>" : "") + " <button type='button' class='cpb-nut cpb-dong-sua'>Đóng</button></div>");
                    s.$h.find(".cpb-dong-sua").on("click", function () { dongSua(false); });
                    s.$h.find(".cpb-ve-xem").on("click", function () { dongSua(false, function () { var h = hienTai(); if (h) suaTaiCho(h, false, "xem", tuXem); }); });
                };
                var hien = function (o) {   // dựng bộ xem chung vào khung + nút Đóng trên thanh của nó
                    var $x = $("<div class='xb-cho cpb-xls'></div>"); s.$h.empty().append($x);
                    window.sbXemTruoc(o, $x);
                    $x.on("click", ".cpb-dong-sua", function () { dongSua(false); })
                        .on("click", ".cpb-ve-xem", function () { dongSua(false, function () { var h = hienTai(); if (h) suaTaiCho(h, false, "xem", tuXem); }); });
                    var veXem = tuXem ? "<button type='button' class='btn btn-light border cpb-ve-xem' title='Quay lại xem kế hoạch'><i class='fas fa-arrow-left mr-1' aria-hidden='true'></i>Kế hoạch</button>" : "";
                    $x.find(".xb-dau").prepend(veXem).append("<button type='button' class='btn btn-light border cpb-dong-sua' title='Đóng (Esc)'><i class='fas fa-times mr-1' aria-hidden='true'></i>Đóng</button>");
                    var lan = 0, t = setInterval(function () {   // Excel dựng kiểu bảng tính (thanh .sx-dau, ẩn .xb-dau) → gắn nút Đóng vào thanh đó
                        var $d = $x.find(".sx-dau");
                        if (st.sua !== s || ++lan > 60 || $d.find(".cpb-dong-sua").length) return clearInterval(t);
                        if ($d.length) { if (tuXem) $d.prepend("<button type='button' class='sx-nut cpb-ve-xem' title='Quay lại xem kế hoạch'><i class='fas fa-arrow-left' aria-hidden='true'></i> Kế hoạch</button>"); $d.append("<button type='button' class='sx-nut cpb-dong-sua' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i> Đóng</button>"); clearInterval(t); }
                    }, 200);
                    lapDay();
                };
                s.$h.html("<div class='cpb-trong'><i class='fas fa-circle-notch fa-spin'></i> Đang xuất " + (ds ? "danh sách dự án" : "kế hoạch") + " ra Excel…</div>");
                if (ds) {   // danh sách dự án đang lọc → .xlsx dựng trên trình duyệt (trước 07/12 tải thẳng CSV)
                    var b = bangDs(), ten = "ChiPhiDuAn_" + iso(new Date()) + ".xlsx";
                    var wb = new kendo.ooxml.Workbook({ sheets: [{ title: "Chi phi du an", frozenRows: 1, columns: b.cot.map(function (c) { return { width: c[0] === "TenDuAn" ? 320 : c[0] === "ChuDauTu" ? 220 : c[0] === "MaDuAn" ? 130 : 110 }; }), rows: b.rows }] });
                    $.when(wb.toDataURLAsync ? wb.toDataURLAsync() : wb.toDataURL()).done(function (u) {
                        if (st.sua !== s) return;
                        var bin = atob(u.split(",")[1]), buf = new Uint8Array(bin.length); for (var k = 0; k < bin.length; k++) buf[k] = bin.charCodeAt(k);
                        if (!window.sbXemTruoc) { taiTep(new Blob([buf]), ten); return dongSua(false); }
                        hien({ ten: ten, buf: buf.buffer, id: "cpx", tai: function () { taiTep(new Blob([buf], { type: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" }), ten); } });
                    }).fail(function () { loiX(); });
                    return;
                }
                $.ajax({ url: "/KeHoachChiPhi/ExportExcel", type: "POST", data: { Id: tuXem || r.KeHoachId }, sbKhongXem: true, global: false }).done(function (res) {
                    if (st.sua !== s) return;
                    var d = res && (res.Status || res.IsSuccess) && res.Data, u = d && (d.DocumentUrl || d.documentUrl);
                    if (!u) return loiX(res && res.Message || "Xuất file thất bại");
                    if (!window.sbXemTruoc) { loiX("Không có bộ xem trước — đang tải tệp về."); location.href = (d.Host || "") + u; return; }
                    var duong = u.replace(/^[~\/]+/, ""), ten; try { ten = decodeURIComponent(duong.split("/").pop()); } catch (e) { ten = duong.split("/").pop(); }
                    hien({ ten: ten, duong: duong, url: "/Home/Download?filePath=" + encodeURIComponent(duong), id: "cpx" });
                }).fail(function () { loiX(); });
                return;
            }
            $.ajax({ url: xem ? "/KeHoachChiPhi/ShowViewPopup" : ghi ? "/GhiNhanChiPhiThucTeDuAn/ShowUpdatePopup" : lap ? "/KeHoachChiPhi/ShowInsertPopup" : "/KeHoachChiPhi/ShowUpdatePopup", data: lap ? {} : { id: xemId || r.KeHoachId }, dataType: "html", cache: false }).done(function (html) {
                if (st.sua !== s) return;
                s.$h.html(html);
                if (xem) {   // nút trong màn xem: Sửa → sửa nhúng; Về bản hiện tại → nạp lại tại chỗ (không mở cửa sổ)
                    window.khxSua = function () { dongSua(false, function () { var h = hienTai(); if (h && h.KeHoachId) suaTaiCho(h); }); };
                    window.quayVeBanHienTai = function (id) { if (id) dongSua(false, function () { var h = hienTai(); if (h) suaTaiCho(h, false, "xem", id); }); };
                    /* 07/12/2026 — nút «Xuất Excel» trong màn xem: xem trước NHÚNG ngay trong khung (bản đang xem — kể cả bản cũ), có «← Kế hoạch» quay lại, không tải thẳng / không cửa sổ */
                    var idXem = xemId || r.KeHoachId;
                    window.exportViewToExcel = function () { dongSua(false, function () { var h = hienTai(); if (h) suaTaiCho(h, false, "excel", null, idXem); }); };
                    s.$h.find(".modal-footer button[onclick*='closePopupView']").attr("title", "Đóng (Esc)");
                    s.$h.find(".modal-footer button[onclick*='exportViewToExcel']").attr({ title: "Xuất Excel", "aria-label": "Xuất Excel" });   // điện thoại chỉ hiện biểu tượng
                    lapDay(); return;
                }
                window.closePopUp = function () { dongSua(false); };   // nút Đóng của partial = Huỷ (không nạp lại) — ghi nhận: Đóng (nạp lại nếu đã lưu khoản chi)
                s.$h.find(".modal-footer button[onclick*='closePopUp']").html("<i class='fas fa-times mr-2' aria-hidden='true'></i>" + (ghi ? "Đóng" : "Huỷ")).attr("title", ghi ? "Đóng (Esc)" : "Huỷ sửa (Esc)");
                s.$h.on("input change paste", function (e) { if (e.originalEvent) s.daSua = true; })
                    .on("click", "button,.k-button,[onclick]", function (e) { if (e.originalEvent && !s.ghi && !$(this).is(".modal-footer *")) s.daSua = true; });
                lapDay();
                var chupSau = function (ms) { setTimeout(function () { if (st.sua === s) s.mau = chup(); }, ms); };
                if (lap && r) {   // chọn sẵn dự án (chờ ô Dự án nạp danh sách) rồi mới chụp mốc «chưa sửa»
                    var lan = 0, t = setInterval(function () {
                        var ddl = $("#DuAnId").data("kendoDropDownList");
                        if (st.sua !== s || ++lan > 40) { clearInterval(t); return chupSau(0); }
                        if (!ddl || !ddl.dataSource || !ddl.dataSource.data().length) return;
                        clearInterval(t);
                        var vf = ddl.options.dataValueField || "Id", hit = ddl.dataSource.data().filter(function (x) { return String(x[vf] || "").toUpperCase() === s.duAn; })[0];
                        if (hit) { ddl.value(hit[vf]); ddl.trigger("change"); }
                        chupSau(1500);
                    }, 250);
                } else chupSau(2000);
                var top = $c[0].getBoundingClientRect().top;
                if (window.innerWidth < 992 && top < 60) window.scrollTo({ top: top + window.scrollY - 70, behavior: "smooth" });
            }).fail(function () {
                if (st.sua !== s) return;
                s.$h.html("<div class='cpb-trong'>Không mở được kế hoạch. <button type='button' class='cpb-nut cpb-dong-sua'>Đóng</button></div>").find(".cpb-dong-sua").on("click", function () { dongSua(true); });
            });
        }
        /* 16/12/2026 — «Thưởng tiết kiệm» NHÚNG tại chỗ (popup «Cập nhật dự án» còn 4 tab): dùng nguyên phần «Phân chia lợi nhuận»
           sb-duan-tab-chiphi.js (số, trình / duyệt / trả lại / lịch sử qua cps-* → sp_DUAN_ChiPhiSoSanh). Bấm lại / ✕ / Esc = đóng. */
        function thuongTaiCho(r) {
            if (st.sua) { var dang = st.sua.nut; return dongSua(false, dang === "thuong" ? null : function () { var h = hienTai(); if (h) thuongTaiCho(h); }); }
            var $c = $b.find(".cpb-ct"), s = st.sua = { duAn: String(r.DuAnId).toUpperCase(), xem: true, nut: "thuong", goc: { hide: window.hideModal, close: window.closePopUp }, xemCt: $b.hasClass("xem-ct") };
            $b.addClass("xem-ct dang-sua"); $c.addClass("dang-sua").find("[data-lenh=thuong]").addClass("on").attr("title", "Đóng (Esc)");
            $c.find(".cpb-ct-than,.cpb-ct>.cpb-trong").prop("hidden", true);
            s.$h = $("<div class='cpb-sua cpb-thuong' data-fit-nodaycan><div class='cpb-thuong-dau'><h3><i class='fas fa-award'></i>Thưởng tiết kiệm</h3><button type='button' class='cpb-nut chiico cpb-dong-sua' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times'></i></button></div><div class='cpb-thuong-than'><div class='cpb-trong'><i class='fas fa-circle-notch fa-spin'></i></div></div></div>").appendTo($c);
            s.$h.on("click", ".cpb-dong-sua", function () { dongSua(false); });
            $(document).off("keydown.cpbsua").on("keydown.cpbsua", function (e) {
                if (e.key !== "Escape" || st.sua !== s || e.isDefaultPrevented() || $(".k-window:visible,.modal.show,.swal2-container,.sbx-nen:visible").length) return;
                e.preventDefault(); dongSua(false);
            });
            lapDay();
            if (!$("link[href*='sb-duan-3tab.css']").length) $("<link rel='stylesheet' href='/css/sb-duan-3tab.css?v=1612h'>").appendTo("head");
            var ve = function () { if (st.sua === s) window.SBDuAnTabCP.tao({ id: function () { return r.DuAnId; } }, s.$h.find(".cpb-thuong-than")).xem(6); };
            if (window.SBDuAnTabCP) return ve();
            $.ajax({ url: "/js/sb-duan-tab-chiphi.js?v=1612b", dataType: "script", cache: true }).done(ve)
                .fail(function () { if (st.sua === s) s.$h.find(".cpb-thuong-than").html("<div class='cpb-trong'>Không mở được phần thưởng. Tải lại trang rồi thử lại.</div>"); });
        }
        function chup() {
            var s = st.sua;
            try { return s && s.ghi ? $(s.frm).serialize() : $("#frmKeHoachChiPhi").serialize() + "|" + JSON.stringify(window.listChiTiet || []) + "|" + JSON.stringify(window.listTienDo || []); } catch (e) { return ""; }
        }
        function dongSua(luu, sau) {
            var s = st.sua; if (!s) { if (sau) sau(); return; }
            var coSua = !luu && !s.xem && (s.ghi ? (s.mau != null ? chup() !== s.mau : s.daSua) : (s.daSua || (s.mau != null && chup() !== s.mau)));
            if (coSua) {
                var hoi = s.ghi ? "Khoản chi đang nhập chưa lưu. Bỏ khoản chi này?" : "Kế hoạch có thay đổi chưa lưu. Bỏ các thay đổi này?";
                var bo = function () { s.daSua = false; s.mau = null; dongSua(false, sau); };
                if (window.xoFunc && xoFunc.confirmDialogYesNo) return xoFunc.confirmDialogYesNo(hoi, "Bỏ thay đổi", bo);
                if (!confirm(hoi)) return; return bo();
            }
            st.sua = null;
            window.hideModal = s.goc.hide; window.closePopUp = s.goc.close;
            $(document).off("keydown.cpbsua ajaxSuccess.cpbsua");
            try { if (window.kendo) kendo.destroy(s.$h); } catch (e) { }
            s.$h.remove();
            $b.removeClass("dang-sua");
            if (!s.xemCt && !luu) $b.removeClass("xem-ct");
            var $c = $b.find(".cpb-ct").removeClass("dang-sua lap-moi");
            $b.find(".cpb-lap").removeClass("on");
            $b.find(".cpb-xuat").removeClass("on").attr("title", "Xuất danh sách dự án đang lọc ra Excel");
            $c.find("[data-lenh=sua]").removeClass("on").attr("title", "Sửa kế hoạch dự trù");
            $c.find("[data-lenh=lap]").removeClass("on").attr("title", "Lập kế hoạch dự trù cho dự án này");
            $c.find("[data-lenh=thuong]").removeClass("on").attr("title", "Thưởng tiết kiệm");
            $c.find("[data-lenh=xem]").removeClass("on").attr("title", "Xem kế hoạch");
            $c.find("[data-lenh=excel]").removeClass("on").attr("title", "Xuất kế hoạch ra Excel");
            $c.find("[data-lenh=ghi]").removeClass("on").attr("title", "Ghi nhận chi phí thực tế theo từng dòng kế hoạch");
            $c.find(".cpb-ct-than,.cpb-ct>.cpb-trong").prop("hidden", false);
            if (s.cuDl && !sau) { var h = hienTai(); if (h) veCt(h); }   // đã «Tải lại» khi khung mở → vẽ lại chi tiết bằng số mới
            lapDay();
            if (s.ghi && s.daLuu && typeof window.refreshGrid === "function") window.refreshGrid();   // đã lưu / xoá khoản chi → nạp lại số (giữ dự án đang xem)
            if (sau) sau();
        }
        /* Lập kế hoạch bằng popup sẵn có (07/12: không còn gọi — đã lập NHÚNG qua suaTaiCho(r, true); giữ làm dự phòng) */
        function lapKeHoach(duAnId) {
            if (typeof showModal !== "function") { location.href = "/KeHoachChiPhi/Index" + (duAnId ? "?lap=" + duAnId : ""); return; }
            showModal("/KeHoachChiPhi/ShowInsertPopup", "full");
            if (!duAnId) return;
            var lan = 0, t = setInterval(function () {
                var ddl = $("#DuAnId").data("kendoDropDownList");
                if (++lan > 40) return clearInterval(t);
                if (!ddl || !ddl.dataSource || !ddl.dataSource.data().length) return;
                clearInterval(t);
                var hit = ddl.dataSource.data().filter(function (x) { return String(x[ddl.options.dataValueField || "Id"] || "").toUpperCase() === String(duAnId).toUpperCase(); })[0];
                if (hit) { ddl.value(hit[ddl.options.dataValueField || "Id"]); ddl.trigger("change"); }
            }, 250);
        }
        /* Bảng danh sách dự án đang lọc (07/12: xuất .xlsx xem trước nhúng; trước đó CSV tải thẳng) */
        function bangDs() {
            var q = chuan(st.tim), l = sapXep((st.d.DuAn || []).filter(function (r) { return (!st.chip || r.TinhTrang === st.chip || (st.chip === "TREO" && coTreo(r))) && (!q || chuan(r.MaDuAn + " " + r.TenDuAn + " " + r.ChuDauTu).indexOf(q) >= 0); }));
            var cot = [["MaDuAn", "Mã dự án"], ["TenDuAn", "Tên dự án"], ["ChuDauTu", "Chủ đầu tư"], ["TinhTrang", "Tình trạng"], ["KeHoach", "Kế hoạch"], ["DaChi", "Đã chi"], ["DuKienChi", "Dự kiến chi"], ["NhanCongThoiVu", "Thời vụ"]];
            if (coLuong()) cot.push(["ChiPhiLuong", "Lương phân bổ"], ["LuongTamTinh", "Lương tạm tính"]);
            cot.push(["PhaiTraNCC", "Phải trả NCC"]);
            cot.push(["TongThucTe", "Tổng chi phí"], ["TyLeDung", "% kế hoạch"], ["GiaTriHD", "Giá trị HĐ"], ["ThucThu", "Thực thu"], ["PhaiThuKH", "Còn phải thu"]);
            if (coLuong()) cot.push(["LoiNhuanUoc", "Ước lợi nhuận"]);
            var rows = [{ cells: cot.map(function (c) { return { value: c[1], bold: true, background: "#eef2f7" }; }) }].concat(l.map(function (r) {
                return { cells: cot.map(function (c) {
                    var v = r[c[0]]; if (c[0] === "TinhTrang") v = (TT[v] || [v])[0];
                    if (typeof v === "number") return { value: v, format: c[0] === "TyLeDung" ? "0.0" : "#,##0" };
                    return { value: v == null ? "" : String(v) };
                }) };
            }));
            return { cot: cot, rows: rows };
        }
        function taiTep(blob, ten) {
            var a = document.createElement("a"); a.href = URL.createObjectURL(blob);
            a.download = ten; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 1000);
        }
        /* lấp đầy: thân cao đến cách chân trang 26px, tối thiểu 413px (chỉ màn rộng) */
        function lapDay() {
            var $t = $b.find(".cpb-than");
            if (window.innerWidth < 992) { $t.css("height", ""); return; }
            var top = $t[0].getBoundingClientRect().top + window.scrollY, ft = $(".main-footer:visible").outerHeight() || 0;
            $t.css("height", Math.max(413, window.innerHeight - top - ft - 26) + "px");
        }
        return { tai: tai, chon: chon };
    }

    window.SBCpBan = { nav: nav, ban: ban, navHtml: navHtml };
})(jQuery);
