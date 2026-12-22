/* 11/12/2026 — QLDA › 05. Báo cáo & Thống kê › tab «Báo cáo» (hình 27–28) + tab «Thống kê» (hình 29) theo «Mô tả smartbee». CHỈ ĐỌC.
   Nguồn: GET /QuanLyCongViec/QldaBaoCaoTk (BE qcv-vitri-duyet/qlda-baocaotk → sp_QLDA_BaoCaoThongKe; phạm vi + tiền + quyền xem báo cáo kiểm ở BE/SP).
   - «Báo cáo»: nút gạt «Danh sách báo cáo» (mới: báo cáo mọi dự án + khối chi tiết + biểu đồ hạng mục) | «Lập báo cáo theo dự án» (2 cột sẵn có, sb-baocao-tk.js).
     «＋ Tạo báo cáo» = chọn dự án → mở form báo cáo SẴN CÓ của dự án (popup Xem dự án › Báo cáo: ngày / tuần / đột xuất, khối lượng hạng mục từ chấm công,
     khó khăn, kế hoạch tiếp) — không làm form song song.
   - «Thống kê»: một dự án — tiến độ KH vs thực tế theo tháng, phân loại hồ sơ, chi phí / thu theo tháng (khi được xem tiền), bảng chỉ tiêu KH / TT / chênh lệch.
   Thanh tab do sb-baocao-tonghop.js giữ; tệp này nhận SBBaoCaoDS.hien(tab, sub). */
(function (w, $) {
    "use strict";
    if (!$) return;
    var API = "/QuanLyCongViec/QldaBaoCaoTk";
    var LOAI = { NGAY: "Báo cáo ngày", TUAN: "Báo cáo tuần", DOTXUAT: "Báo cáo đột xuất" };
    var TTBC = { NHAP: ["Đang lập", "bcd-nhap", "Bản nháp — chỉ người lập thấy", "fa-pen"], CHO: ["Chờ xem", "bcd-cho", "Đã gửi, người quản lý chưa xem", "fa-clock"], DAXEM: ["Đã xem", "bcd-xem", "Người quản lý đã xem", "fa-check-circle"] };
    var DGIA = { DUNG: "Đúng tiến độ", CHAM: "Chậm tiến độ", RUIRO: "Có rủi ro" };
    var bc = { ds: [], da: [], xem: true, trang: 1, chon: null, sub: "ds", lo: false, k: "", hen: null, tai: false, M: 5, tick: {} };   // 13/12/2026 chủ dự án (hình tab Báo cáo): mở thẳng Danh sách báo cáo
    var tk = { duAn: "", tu: "", den: "", kq: null, lo: false, nhom: "thang", loai: "", tim: "", lech: false };   // 13/12/2026 hình tab Thống kê: Nhóm theo · Loại chỉ tiêu · Tìm
    function E(s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function N(v) { v = +v; return isFinite(v) ? v : 0; }
    function so(v, d) { return v == null || v === "" ? "—" : N(v).toLocaleString("vi-VN", { maximumFractionDigits: d == null ? 0 : d }); }
    function trd(v) { return v == null ? "—" : (N(v) / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " trđ"; }
    function ngay(v) { if (!v) return ""; var d = new Date(v); return isNaN(d) ? "" : ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear(); }
    function ngayGio(v) { if (!v) return ""; var d = new Date(v); return isNaN(d) ? "" : ngay(v) + " " + ("0" + d.getHours()).slice(-2) + ":" + ("0" + d.getMinutes()).slice(-2); }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function goi(data) { return $.ajax({ url: API, type: "GET", dataType: "json", global: false, data: data }); }
    function loiMsg(r, mac) { return (r && r.Message) || mac; }
    function thongBao(m, loi) { if (w.kendo && w.toastr) { try { (loi ? w.toastr.error : w.toastr.success)(m); return; } catch (e) { } } if (loi) alert(m); }

    function css() {
        if (document.getElementById("bcdsCss")) return;
        var s = document.createElement("style"); s.id = "bcdsCss";
        s.textContent =
            ".bcd-gat{display:inline-flex;gap:4px;padding:4px;border:1px solid var(--border-color,#dfe3ea);border-radius:999px;background:var(--bg-card,#fff);margin:0 0 12px;max-width:100%;overflow-x:auto}" +
            ".bcd-gat button{min-height:41px;min-width:max-content;padding:0 16px;border:0;border-radius:999px;background:transparent;color:var(--text-color,#1f2937);font-weight:600}" +
            ".bcd-gat button.on{background:var(--primary-color,#2f6fed);color:#fff}" +
            "@media(max-width:767.98px){.bcd-gat{display:flex}.bcd-gat button{flex:1;padding:0 10px}}" +
            ".bcd-loc{display:grid;grid-template-columns:repeat(6,minmax(130px,1fr)) auto;gap:8px;align-items:end;margin-bottom:12px}" +
            ".bcd-loc.tk{grid-template-columns:minmax(220px,2fr) repeat(2,minmax(130px,1fr)) auto}" +
            ".bcd-loc label{display:flex;flex-direction:column;gap:3px;margin:0;font-size:12px;color:var(--text-muted,#6b7280);min-width:0}" +
            ".bcd-loc input,.bcd-loc select{min-height:41px;width:100%;border:1px solid var(--border-color-second,#ced4da);border-radius:var(--sb-bo-o,8px);padding:0 10px;background:var(--bg-card,#fff);color:var(--text-color,#1f2937)}" +
            ".bcd-loc .btn{min-height:41px;min-width:max-content}" +
            ".bcd-khoi{border:1px solid var(--border-color,#e3e6ea);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff);overflow:hidden;min-width:0}" +
            ".bcd-khoi>h3{font-size:15px;font-weight:700;margin:0;padding:12px 14px;border-bottom:1px solid var(--border-color,#eef0f2);display:flex;align-items:center;gap:8px;flex-wrap:wrap}" +
            ".bcd-khoi>h3 small{font-weight:400;color:var(--text-muted,#6b7280);font-size:12px}" +
            ".bcd-cuon{overflow-x:auto}.bcd-cuon.cao{min-height:413px}" +
            ".bcd-bang{width:100%;border-collapse:collapse;font-size:13px}" +
            ".bcd-bang th{background:var(--bg-body,#f4f6f8);font-weight:600;padding:9px 10px;text-align:left;white-space:nowrap}" +
            ".bcd-bang td{padding:9px 10px;border-top:1px solid var(--border-color,#eef0f2);vertical-align:middle}" +
            ".bcd-bang td.so,.bcd-bang th.so{text-align:right;white-space:nowrap}" +
            ".bcd-bang tr[data-bc]{cursor:pointer}.bcd-bang tr[data-bc]:hover td{background:var(--bg-body,#f7f9fb)}" +
            ".bcd-bang tr.chon td{background:var(--primary-color-soft,#eef3fd)}" +
            ".bcd-bang .ten{font-weight:600;color:var(--primary-color,#2f6fed)}.bcd-bang small{display:block;color:var(--text-muted,#6b7280)}" +
            ".bcd-nhan{display:inline-block;padding:3px 9px;border-radius:999px;font-size:12px;font-weight:600;white-space:nowrap}" +
            ".bcd-nhap{background:var(--bg-body,#f8fafc);color:var(--text-muted,#64748b)}.bcd-cho{background:var(--color-warning-bg,#fef3c7);color:var(--color-warning-text,#92400e)}.bcd-xem{background:var(--color-success-bg,#dcfce7);color:var(--color-success-text,#15803d)}" +
            ".bcd-nut{min-height:41px;min-width:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--primary-color,#2f6fed);padding:0 10px}" +
            ".bcd-trang{display:flex;justify-content:space-between;align-items:center;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color,#eef0f2);font-size:13px;flex-wrap:wrap}" +
            ".bcd-trang .btn{min-height:41px;min-width:41px}" +
            ".bcd-trong{color:var(--text-muted,#64748b);text-align:center;padding:40px 10px}" +
            ".bcd-ct{margin-top:12px}.bcd-ct-than{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1.2fr);gap:12px;padding:14px}" +
            ".bcd-tt{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px 14px;font-size:13px;margin-bottom:10px}.bcd-tt small{display:block;color:var(--text-muted,#6b7280);font-size:12px}" +
            ".bcd-chu{font-size:13px;margin-top:10px}.bcd-chu b{display:block;margin-bottom:3px}.bcd-chu div{white-space:pre-wrap;color:var(--text-color,#1f2937);background:var(--bg-body,#f7f9fb);border-radius:var(--sb-bo-o,8px);padding:8px 10px}" +
            ".bcd-ct-nut{display:flex;gap:8px;flex-wrap:wrap;padding:0 14px 14px}" +
            ".bcd-ct-nut .btn{min-height:41px;min-width:max-content}" +
            ".bcd-tk{display:grid;grid-template-columns:minmax(0,1.4fr) minmax(0,1fr);gap:12px}.bcd-tk .rong{grid-column:1/-1}" +
            ".bcd-bd{padding:10px 14px}.bcd-bd svg{width:100%;height:auto;display:block}.bcd-bd text{font-size:11px;fill:var(--text-muted,#6b7280)}" +
            ".bcd-cg{display:flex;gap:14px;flex-wrap:wrap;font-size:12px;padding:0 14px 12px;color:var(--text-muted,#6b7280)}.bcd-cg i{display:inline-block;width:12px;height:12px;border-radius:3px;margin-right:5px;vertical-align:-1px}" +
            ".bcd-tron{display:flex;gap:16px;align-items:center;padding:12px 14px;flex-wrap:wrap}.bcd-tron svg{width:170px;height:170px;flex:0 0 auto}" +
            ".bcd-tron ul{list-style:none;margin:0;padding:0;font-size:13px;flex:1;min-width:160px}.bcd-tron li{display:flex;gap:8px;align-items:center;padding:4px 0}.bcd-tron li b{margin-left:auto}" +
            ".bcd-am{color:var(--danger-color,#dc2626)}.bcd-duong{color:var(--success-color,#16a34a)}" +
            ".bcd-chon{position:fixed;inset:0;background:rgba(15,23,42,.45);z-index:100010;display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".bcd-chon>div{background:var(--bg-card,#fff);border-radius:var(--sb-bo-khung,10px);width:min(520px,100%);max-height:90vh;display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}" +
            ".bcd-chon header{display:flex;align-items:center;justify-content:space-between;padding:12px 14px;border-bottom:1px solid var(--border-color,#eef0f2)}" +
            ".bcd-chon header b{font-size:15px}.bcd-chon .than{padding:14px;display:flex;flex-direction:column;gap:10px;overflow:auto}" +
            ".bcd-chon input{min-height:41px;border:1px solid var(--border-color-second,#ced4da);border-radius:var(--sb-bo-o,8px);padding:0 10px}" +
            ".bcd-chon ul{list-style:none;margin:0;padding:0;max-height:50vh;overflow:auto}.bcd-chon li{padding:10px;border-radius:var(--sb-bo-o,8px);cursor:pointer}.bcd-chon li:hover,.bcd-chon li:focus{background:var(--bg-body,#f4f6f8);outline:0}" +
            ".bcd-chon li small{display:block;color:var(--text-muted,#6b7280)}" +
            "@media(max-width:1199.98px){.bcd-loc{grid-template-columns:repeat(3,minmax(0,1fr))}.bcd-ct-than,.bcd-tk{grid-template-columns:1fr}}" +
            "@media(max-width:767.98px){.bcd-loc,.bcd-loc.tk{grid-template-columns:1fr 1fr}.bcd-loc label.rong2{grid-column:1/-1}.bcd-tt{grid-template-columns:1fr}" +
            ".bcd-chon{padding:0}.bcd-chon>div{width:100%;height:100%;max-height:none;border-radius:0}.bcd-chon ul{max-height:none}}";
        s.textContent +=
            // 13/12/2026: thống kê tổng hợp mọi dự án — thanh ngang KH / thực tế, nhãn trạng thái
            ".bcd-ngang{list-style:none;margin:0;padding:6px 14px 12px}.bcd-ngang li{padding:9px 6px;border-radius:8px;cursor:pointer}.bcd-ngang li:hover{background:color-mix(in srgb,var(--primary-color,#2f6fed) 5%,transparent)}" +
            ".bcd-ngang .t{display:flex;justify-content:space-between;gap:10px;font-size:13px;margin-bottom:5px}.bcd-ngang .t b{font-weight:600;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;min-width:0}" +
            ".bcd-ngang .t span{white-space:nowrap;color:var(--text-muted,#6b7280);font-size:12px}.bcd-ngang .t em{font-style:normal;color:var(--danger-color,#dc2626);font-weight:600}" +
            ".bcd-ngang .v{position:relative;height:10px;border-radius:5px;background:var(--border-color,#e5e7eb);overflow:hidden}.bcd-ngang .v i{position:absolute;left:0;top:0;bottom:0;border-radius:5px}" +
            ".bcd-ngang .v i.kh{background:color-mix(in srgb,var(--text-muted,#6b7280) 35%,transparent)}" +
            ".bcd-tt-DUNG{background:var(--color-info-bg,#e0f2fe);color:var(--color-info-text,#075985)}.bcd-tt-SAP{background:var(--color-warning-bg,#fef3c7);color:var(--color-warning-text,#92400e)}" +
            ".bcd-tt-TRE{background:var(--color-danger-bg,#fee2e2);color:var(--color-danger-text,#b91c1c)}.bcd-tt-XONG{background:var(--color-success-bg,#dcfce7);color:var(--color-success-text,#15803d)}" +
            "#bctkTk .bcth-the{margin-bottom:12px}" +
            // khung lọc như tab Tổng hợp chung; «.tk» trùng lớp theme.css (nền var(--color-white)) → đặt nền thẻ theo id
            "#bctkWrap .bcd-loc{background:var(--bg-card,#fff)!important;border:1px solid var(--border-color,#e3e6ea);border-radius:var(--sb-bo-khung,10px);padding:12px 14px;gap:10px 12px}" +
            "#bctkWrap .bcd-loc label{font-size:12.5px;font-weight:600;gap:5px}#bctkWrap .bcd-loc input,#bctkWrap .bcd-loc select{height:var(--sb-nut,41px);font-size:14px}" +
            "#bctkWrap .bcd-loc input:focus,#bctkWrap .bcd-loc select:focus{outline:0;border-color:var(--primary-color,#2f6fed);box-shadow:0 0 0 3px color-mix(in srgb,var(--primary-color,#2f6fed) 15%,transparent)}" +
            // 13/12/2026 (chủ dự án «các nút bên trong tab khác màu, dùng màu của theme»): thanh tab chính = nền màu chính đặc; nút gạt / nút trong tab = nền màu chính pha nhạt,
            // chữ màu chính (đọc rõ mọi bộ màu, sáng / tối); nút thao tác = nền thẻ, chữ màu chính. Ghi đè cả mẫu «Tạo báo cáo» (sb-baocao-nhanh.js) chỉ trong màn này.
            "#bctkWrap .bcd-gat{background:var(--bg-card,#fff)}" +
            "#bctkWrap :is(.bcd-gat,.bnm-gat) button.on{background:color-mix(in srgb,var(--primary-color,#2f6fed) 14%,var(--bg-card,#fff))!important;color:var(--primary-color,#2f6fed)!important;box-shadow:inset 0 0 0 1px color-mix(in srgb,var(--primary-color,#2f6fed) 45%,transparent)}" +
            "#bctkWrap :is(.bcd-gat,.bnm-gat) button:not(.on):hover{color:var(--primary-color,#2f6fed)}" +
            "#bctkWrap .bnm-muc button.on b{background:color-mix(in srgb,var(--primary-color,#2f6fed) 14%,var(--bg-card,#fff))!important;border-color:color-mix(in srgb,var(--primary-color,#2f6fed) 45%,transparent)!important;color:var(--primary-color,#2f6fed)!important}" +
            "#bctkWrap :is(#bcbcTao,#bcbcDs,#bctkTk,#bctkBaoCao) .btn.btn-primary{background:color-mix(in srgb,var(--primary-color,#2f6fed) 12%,var(--bg-card,#fff))!important;border:1px solid color-mix(in srgb,var(--primary-color,#2f6fed) 45%,transparent)!important;color:var(--primary-color,#2f6fed)!important;box-shadow:none!important;font-weight:600}" +
            "#bctkWrap :is(#bcbcTao,#bcbcDs,#bctkTk,#bctkBaoCao) .btn.btn-light{background:var(--bg-card,#fff)!important;border:1px solid var(--border-color,#dfe3ea)!important;color:var(--primary-color,#2f6fed)!important;font-weight:600}" +
            "#bctkWrap :is(#bcbcTao,#bcbcDs,#bctkTk,#bctkBaoCao) .btn:is(.btn-primary,.btn-light):hover{border-color:var(--primary-color,#2f6fed)!important}" +
            "#bctkWrap :is(#bcbcTao,#bcbcDs,#bctkTk,#bctkBaoCao) .btn{display:inline-flex;align-items:center;justify-content:center;column-gap:8px}#bctkWrap :is(#bcbcTao,#bcbcDs,#bctkTk,#bctkBaoCao) .btn>i{margin:0!important}" +
            "#bctkWrap :is(#bcbcTao,#bcbcDs,#bctkTk,#bctkBaoCao) .btn{font-size:14px!important;min-height:var(--sb-nut,41px);line-height:1.2}" +
            "#bctkWrap .bcd-bang thead th{background:color-mix(in srgb,var(--primary-color,#2f6fed) 5%,var(--bg-card,#fff));color:var(--text-muted,#6b7280);font-size:12.5px}" +
            // 13/12/2026 chủ dự án «tab Báo cáo được thiết kế theo hình»: lọc một hàng (Dự án · Loại · Kỳ · Tìm · ⛛ · Tạo báo cáo), bảng có ô chọn + Thao tác (xem · tải · ⋯),
            // phân trang «N / trang», khung chi tiết dưới bảng 3 cột (thông tin · biểu đồ hạng mục KH/TH có số · Xem / Tải xuống / Chia sẻ). Màu theo theme.
            "#bctkWrap .bcd-loc.bcd-loc2{grid-template-columns:minmax(200px,1.3fr) minmax(150px,1fr) minmax(250px,1.4fr) minmax(180px,1.4fr) auto auto;align-items:end}" +
            "#bctkWrap .bcd-loc2 .bcd-ky{display:flex;align-items:center;gap:6px}#bctkWrap .bcd-loc2 .bcd-ky>span{color:var(--text-muted,#6b7280)}#bctkWrap .bcd-loc2 .bcd-ky input{flex:1;min-width:0}" +
            "#bctkWrap .bcd-loc2 .bcd-otim{position:relative}#bctkWrap .bcd-loc2 .bcd-otim i{position:absolute;left:12px;bottom:13px;color:var(--text-muted,#6b7280);pointer-events:none}#bctkWrap .bcd-loc2 .bcd-otim input{padding-left:34px}" +
            "#bctkWrap .bcd-loc2 .bcd-nut.on{background:color-mix(in srgb,var(--primary-color,#2f6fed) 12%,var(--bg-card,#fff));border-color:var(--primary-color,#2f6fed)}" +
            "#bctkWrap .bcd-loc2 .bcd-them{grid-column:1/-1;display:flex;gap:12px;flex-wrap:wrap}#bctkWrap .bcd-loc2 .bcd-them[hidden]{display:none}#bctkWrap .bcd-loc2 .bcd-them label{min-width:180px}" +
            "#bctkWrap #bcbcDs .bcd-khoi{margin-top:12px}#bctkWrap #bcbcDs .bcd-khoi>h3{font-size:16px;padding:14px}#bctkWrap #bcbcDs .bcd-khoi>h3>i{color:var(--primary-color,#2f6fed);font-size:20px}" +
            ".bcd-bang .ck{width:44px;text-align:center}.bcd-bang .ck input{width:18px;height:18px;cursor:pointer;vertical-align:middle}" +
            ".bcd-bang .tenbc{display:flex;align-items:center;gap:10px}.bcd-bang .tenbc>i{color:var(--primary-color,#2f6fed);font-size:18px;flex:0 0 auto}.bcd-bang .tenbc b{font-weight:600}" +
            ".bcd-bang .tt{white-space:nowrap}.bcd-nhan>i{margin-right:5px}" +
            ".bcd-bang .tac{white-space:nowrap;text-align:center}.bcd-bang .tac .bcd-nut{border-color:transparent;background:transparent}.bcd-bang .tac .bcd-nut:hover{border-color:var(--border-color,#e2e7ee);background:var(--bg-card,#fff)}" +
            ".bcd-nhap{background:var(--color-warning-bg,#fef3c7)!important;color:var(--color-warning-text,#92400e)!important}.bcd-cho{background:var(--color-info-bg,#e0f2fe)!important;color:var(--color-info-text,#075985)!important}" +
            ".bcd-menu{position:fixed;z-index:100020;min-width:230px;background:var(--bg-card,#fff);border:1px solid var(--border-color,#e3e6ea);border-radius:var(--sb-bo-o,8px);box-shadow:0 10px 30px rgba(15,23,42,.18);padding:4px}" +
            ".bcd-menu button{display:flex;align-items:center;gap:10px;width:100%;min-height:41px;padding:0 12px;border:0;background:transparent;color:var(--text-color,#1f2937);border-radius:6px;text-align:left}" +
            ".bcd-menu button:hover,.bcd-menu button:focus{background:color-mix(in srgb,var(--primary-color,#2f6fed) 8%,transparent);outline:0}.bcd-menu button i{color:var(--primary-color,#2f6fed);width:16px;text-align:center}" +
            ".bcd-trang2{display:flex;align-items:center;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color,#eef0f2);font-size:13px;flex-wrap:wrap}" +
            ".bcd-trang2 .tt{color:var(--text-muted,#6b7280);margin-right:auto}.bcd-trang2 select{min-height:41px;border:1px solid var(--border-color-second,#ced4da);border-radius:var(--sb-bo-o,8px);padding:0 8px;background:var(--bg-card,#fff);color:var(--text-color,#1f2937)}" +
            ".bcd-trang2 .pg{min-width:41px;min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--text-color,#1f2937)}" +
            ".bcd-trang2 .pg.on{background:var(--primary-color,#2f6fed);border-color:var(--primary-color,#2f6fed);color:#fff}.bcd-trang2 .pg:disabled{opacity:.45}.bcd-trang2 .ba{color:var(--text-muted,#6b7280)}" +
            ".bcd-ct2{display:grid;grid-template-columns:minmax(230px,1fr) minmax(0,2.2fr) 220px;gap:0;padding:0}.bcd-ct2>div{padding:16px}.bcd-ct2>div+div{border-left:1px solid var(--border-color,#eef0f2)}" +
            ".bcd-ct2 h4{font-size:16px;font-weight:700;margin:0 0 12px;display:flex;align-items:center;gap:10px}.bcd-ct2 h4>i{color:var(--primary-color,#2f6fed);font-size:24px}" +
            ".bcd-ct2 ul.tt{list-style:none;margin:0;padding:0;font-size:13.5px}.bcd-ct2 ul.tt li{display:flex;gap:10px;align-items:flex-start;padding:6px 0}.bcd-ct2 ul.tt li>i{color:var(--text-muted,#6b7280);width:18px;text-align:center;margin-top:2px}" +
            ".bcd-ct2 ul.tt li span{color:var(--text-muted,#6b7280)}.bcd-ct2 .bd-dau{display:flex;align-items:center;gap:10px;flex-wrap:wrap;font-weight:700;font-size:14px}.bcd-ct2 .bd-dau>i{color:var(--primary-color,#2f6fed)}.bcd-ct2 .bd-dau .bcd-cg{margin-left:auto;padding:0}" +
            ".bcd-ct2 .bcd-bd{padding:8px 0 0}.bcd-ct2 .nut{display:flex;flex-direction:column;gap:10px;justify-content:center}.bcd-ct2 .nut .btn{width:100%}" +
            ".bcd-bd text.bcd-so-cot{font-size:11px;font-weight:700;fill:var(--text-color,#1f2937)}" +
            ".bcd-noidung{border-top:1px solid var(--border-color,#eef0f2);padding:14px 16px}.bcd-noidung[hidden]{display:none}" +
            ".bcd-ve{display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin:0 0 12px}.bcd-ve[hidden]{display:none}" +
            "#bctkWrap .bcd-loc.bcd-loc2.tk2{grid-template-columns:minmax(180px,1.2fr) minmax(250px,1.5fr) minmax(130px,.9fr) minmax(150px,1fr) minmax(170px,1.3fr) auto auto}" +
            "#bctkWrap{color:var(--text-color,#1f2937)}" +
            ".bcd-tk.bcd-tk2{grid-template-columns:minmax(0,1fr) minmax(0,1.25fr);margin-top:12px}.bcd-tk.mot{grid-template-columns:1fr}" +
            ".bcd-ctieu{display:inline-flex;align-items:center;gap:10px}.bcd-ctieu>i{color:var(--primary-color,#2f6fed);width:20px;text-align:center;font-size:16px}" +
            ".bcd-pill{display:inline-block;min-width:56px;text-align:center;padding:2px 10px;border-radius:999px;font-weight:700;background:var(--bg-light,#f1f5f9)}" +
            ".bcd-pill.am{background:var(--color-danger-bg,#fee2e2);color:var(--color-danger-text,#b91c1c)}.bcd-pill.duong{background:var(--color-success-bg,#dcfce7);color:var(--color-success-text,#15803d)}" +
            "@media(max-width:1199.98px){.bcd-tk.bcd-tk2{grid-template-columns:1fr}#bctkWrap .bcd-loc.bcd-loc2.tk2{grid-template-columns:repeat(2,minmax(0,1fr)) auto auto}}" +
            "@media(max-width:1199.98px){#bctkWrap .bcd-loc.bcd-loc2{grid-template-columns:repeat(2,minmax(0,1fr)) auto auto}.bcd-ct2{grid-template-columns:1fr}.bcd-ct2>div+div{border-left:0;border-top:1px solid var(--border-color,#eef0f2)}.bcd-ct2 .nut{flex-direction:row;flex-wrap:wrap}.bcd-ct2 .nut .btn{width:auto;flex:1}}" +
            "@media(max-width:767.98px){#bctkWrap .bcd-loc.bcd-loc2{grid-template-columns:1fr 1fr}#bctkWrap .bcd-loc2>label{grid-column:1/-1}.bcd-trang2 .tt{width:100%}}";
        document.head.appendChild(s);
    }

    /* ---------------- biểu đồ SVG nhỏ (màu theo theme --chart-n) ---------------- */
    function mau(i) { return "var(--chart-" + ((i % 8) + 1) + ",#4B69BD)"; }
    function chuGon(v) { var a = Math.abs(v); return a >= 1e9 ? (v / 1e9).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " tỷ" : a >= 1e6 ? (v / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " tr" : so(v); }
    function truc(max, W, H, L, T, B, fmt) {
        var h = "", i; for (i = 0; i <= 4; i++) { var y = T + (H - T - B) * (1 - i / 4); h += "<line x1='" + L + "' x2='" + (W - 8) + "' y1='" + y + "' y2='" + y + "' stroke='var(--border-color,#e5e7eb)' stroke-width='1'/><text x='" + (L - 6) + "' y='" + (y + 4) + "' text-anchor='end'>" + fmt(max * i / 4) + "</text>"; }
        return h;
    }
    function nhanX(nhan, W, L, H, B, buoc) {
        var n = nhan.length, h = ""; nhan.forEach(function (t, i) { if (n > 12 && i % 2) return; var x = L + (W - 8 - L) * (n === 1 ? .5 : (buoc ? (i + .5) / n : i / (n - 1))); h += "<text x='" + x + "' y='" + (H - B + 16) + "' text-anchor='middle'>" + E(t) + "</text>"; }); return h;
    }
    function bieuDuong(nhan, ds, max, fmt, W0, ghiSo) {
        var W = Math.max(360, Math.round(W0 || 640)), H = 240, L = 44, T = ghiSo ? 22 : 10, B = 26; max = max || 100;
        var h = "<svg viewBox='0 0 " + W + " " + H + "' role='img' aria-label='Biểu đồ đường'>" + truc(max, W, H, L, T, B, fmt);
        ds.forEach(function (s, k) {
            var d = "", dot = "";
            s.v.forEach(function (v, i) {
                if (v == null) return; var x = L + 10 + (W - (ghiSo ? 40 : 18) - L) * (nhan.length === 1 ? .5 : i / (nhan.length - 1)), y = T + (H - T - B) * (1 - Math.min(N(v), max) / max);
                d += (d ? "L" : "M") + x.toFixed(1) + " " + y.toFixed(1);
                if (ghiSo && k < 2) dot += "<text class='bcd-so-cot' x='" + x.toFixed(1) + "' y='" + (k ? y + 16 : y - 8).toFixed(1) + "' text-anchor='middle' style='fill:" + s.m + "'>" + E(fmt(v)) + "</text>";
                dot += "<circle cx='" + x.toFixed(1) + "' cy='" + y.toFixed(1) + "' r='" + (ghiSo ? 4 : 3) + "' style='fill:var(--bg-card,#fff);stroke:" + s.m + ";stroke-width:2'><title>" + E(s.t + " " + nhan[i] + ": " + fmt(v)) + "</title></circle>";
            });
            h += "<path d='" + d + "' fill='none' style='stroke:" + s.m + "' stroke-width='2.5'" + (s.net ? " stroke-dasharray='6 5'" : "") + "/>" + dot;
        });
        return h + nhanX(nhan, W - (ghiSo ? 22 : 0), L + 10, H, B) + "</svg>";
    }
    function bieuCot(nhan, ds, fmt, W0, ghiSo) {
        var W = Math.max(360, Math.round(W0 || 640)), H = 240, L = 54, T = ghiSo ? 22 : 10, B = 26, max = 0;
        ds.forEach(function (s) { s.v.forEach(function (v) { if (N(v) > max) max = N(v); }); }); if (!max) max = 1; if (ghiSo) max = Math.ceil(max / 40) * 40;
        var n = nhan.length, o = (W - 8 - L) / Math.max(1, n), bw = Math.max(3, Math.min(ghiSo ? 52 : 28, (o - (ghiSo ? 24 : 8)) / ds.length));
        var h = "<svg viewBox='0 0 " + W + " " + H + "' role='img' aria-label='Biểu đồ cột'>" + truc(max, W, H, L, T, B, fmt);
        nhan.forEach(function (t, i) {
            var x0 = L + o * i + (o - bw * ds.length) / 2;
            ds.forEach(function (s, k) { var v = N(s.v[i]), hh = (H - T - B) * v / max; h += "<rect x='" + (x0 + k * bw).toFixed(1) + "' y='" + (H - B - hh).toFixed(1) + "' width='" + (bw - 1) + "' height='" + Math.max(0, hh).toFixed(1) + "' rx='2' style='fill:" + s.m + "'><title>" + E(s.t + " " + t + ": " + fmt(v)) + "</title></rect>" +
                (ghiSo && s.v[i] != null ? "<text class='bcd-so-cot' x='" + (x0 + k * bw + (bw - 1) / 2).toFixed(1) + "' y='" + (H - B - hh - 5).toFixed(1) + "' text-anchor='middle'>" + E(fmt(v)) + "</text>" : ""); });
        });
        return h + nhanX(nhan, W, L, H, B, true) + "</svg>";
    }
    function bieuTron(ds, don, rong) {
        var tong = ds.reduce(function (a, x) { return a + N(x.v); }, 0); if (!tong) return "<div class='bcd-trong' style='padding:24px'>" + (rong || "Chưa có tệp hồ sơ") + "</div>";
        var R = 70, C = 2 * Math.PI * R, lk = 0, h = "<svg viewBox='0 0 180 180' role='img' aria-label='Phân loại hồ sơ'><g transform='rotate(-90 90 90)'>";
        ds.forEach(function (x, i) { var p = N(x.v) / tong; h += "<circle cx='90' cy='90' r='" + R + "' fill='none' stroke-width='26' style='stroke:" + (x.m || mau(i)) + "' stroke-dasharray='" + (p * C).toFixed(2) + " " + C.toFixed(2) + "' stroke-dashoffset='" + (-lk * C).toFixed(2) + "'><title>" + E(x.t + ": " + so(x.v)) + "</title></circle>"; lk += p; });
        h += "</g><text x='90' y='88' text-anchor='middle' style='font-size:22px;font-weight:700;fill:var(--text-color,#1f2937)'>" + so(tong) + "</text><text x='90' y='106' text-anchor='middle'>" + E(don || "tệp") + "</text></svg>";
        return "<div class='bcd-tron'>" + h + "<ul>" + ds.map(function (x, i) { return "<li><i style='display:inline-block;width:12px;height:12px;border-radius:3px;background:" + (x.m || mau(i)) + "'></i>" + E(x.t) + "<b>" + so(x.v) + " (" + so(100 * N(x.v) / tong, 1) + "%)</b></li>"; }).join("") + "</ul></div>";
    }
    /* 13/12/2026: vẽ SVG theo bề rộng thật của khung (trước viewBox 640 cố định → màn rộng chữ / cột phóng to quá khổ) */
    function rongKhung(sel, phan) {
        var Wk = $(sel).width() || 900, motCot = w.matchMedia && w.matchMedia("(max-width:1199.98px)").matches;
        return motCot ? Wk - 30 : (Wk - 12) * (phan || 1) - 30;
    }
    function lap(el) { if (w.SBBcthLap) w.SBBcthLap(el); }
    function chuGiai(ds) { return "<div class='bcd-cg'>" + ds.map(function (s) { return "<span><i style='background:" + s.m + "'></i>" + E(s.t) + "</span>"; }).join("") + "</div>"; }

    /* ---------------- tab «Báo cáo» ---------------- */
    function kyBC(x) {
        if (!x.TuNgay) return "";
        var t = ngay(x.TuNgay), d = x.DenNgay ? ngay(x.DenNgay) : t; if (d === t) return (x.Loai === "NGAY" ? "Ngày " : "") + t;
        return (x.Loai === "TUAN" ? "Tuần " : "") + (t.slice(6) === d.slice(6) ? t.slice(0, 5) : t) + " – " + d;
    }
    function tenBC(x) { return (LOAI[x.Loai] || "Báo cáo") + (x.TuNgay ? " " + ngay(x.TuNgay) + (x.DenNgay && x.DenNgay !== x.TuNgay ? " – " + ngay(x.DenNgay) : "") : ""); }
    function locBC() {
        var $n = $("#bcbcDs"); return {
            lenh: "baocao", duAnId: $n.find("[data-bd-loc='da']").val() || null, loai: $n.find("[data-bd-loc='loai']").val() || null,
            trangThai: $n.find("[data-bd-loc='tt']").val() || null, tuNgay: $n.find("[data-bd-loc='tu']").val() || null, denNgay: $n.find("[data-bd-loc='den']").val() || null, tuKhoa: bc.k || null
        };
    }
    function napBC() {
        var $b = $("#bcbcDs [data-bd='bang']"); $b.html("<div class='bcd-cuon cao bcth-lap'><div class='bcd-trong'>Đang tải…</div></div>");
        $("#bcbcDs [data-bd='ct']").empty(); bc.chon = null;
        goi(locBC()).done(function (r) {
            if (!r || !r.IsSuccess) { bc.ds = []; veBC(); $b.html("<div class='bcd-cuon cao bcth-lap'><div class='bcd-trong text-danger'>" + E(loiMsg(r, "Không tải được danh sách báo cáo.")) + "</div></div>"); return; }
            var D = r.Data || []; bc.ds = D[0] || []; bc.da = D[1] || bc.da; bc.xem = !!((D[2] || [])[0] || {}).XemBaoCao;
            if (!bc.lo) {
                bc.lo = true;
                $("#bcbcDs [data-bd-loc='da']").append(bc.da.map(function (x) { return "<option value='" + E(String(x.Id).toLowerCase()) + "'>" + E((x.MaDuAn ? x.MaDuAn + " · " : "") + x.TenDuAn) + "</option>"; }).join(""));
            }
            bc.trang = 1; bc.tick = {}; veBC(); if (bc.ds.length) veCT(bc.ds[0].Id, true);
        }).fail(function () { bc.ds = []; $b.html("<div class='bcd-cuon cao bcth-lap'><div class='bcd-trong text-danger'>Mất kết nối, hãy thử lại.</div></div>"); });
    }
    function demChon() {
        var n = Object.keys(bc.tick).length, $n = $("#bcbcDs");
        $n.find("[data-bd='sochon']").text(n); $n.find("[data-bd-taichon]").prop("hidden", !n); $n.find("[data-bd-xuat]").css("margin-left", n ? "0" : "auto");
        var $c = $n.find("[data-bd-ck]"), dc = $c.filter(":checked").length; $n.find("[data-bd-ckall]").prop({ checked: !!$c.length && dc === $c.length, indeterminate: dc > 0 && dc < $c.length });
    }
    function menuDong(nut, id) {   /* ⋯ trên dòng: Xem chi tiết · Mở trong dự án · Tải xuống · Chia sẻ (✕ = Esc / bấm ngoài) */
        $(".bcd-menu").remove(); var x = bc.ds.filter(function (b) { return b.Id === id; })[0]; if (!x) return;
        var da = E(String(x.DuAnId).toLowerCase()), r = nut.getBoundingClientRect();
        var $m = $("<div class='bcd-menu' role='menu'>" +
            "<button type='button' role='menuitem' data-m='xem'><i class='far fa-eye' aria-hidden='true'></i>Xem chi tiết</button>" +
            "<button type='button' role='menuitem' data-m='mo'><i class='fas fa-external-link-alt' aria-hidden='true'></i>Mở trong dự án (sửa · gửi · in)</button>" +
            "<button type='button' role='menuitem' data-m='tai'><i class='fas fa-download' aria-hidden='true'></i>Tải xuống Excel</button>" +
            "<button type='button' role='menuitem' data-m='chiase'><i class='fas fa-share-alt' aria-hidden='true'></i>Chia sẻ liên kết</button></div>").appendTo("body");
        var mw = $m.outerWidth(), mh = $m.outerHeight();
        $m.css({ left: Math.max(8, Math.min(r.right - mw, w.innerWidth - mw - 8)), top: r.bottom + mh + 8 > w.innerHeight ? Math.max(8, r.top - mh - 4) : r.bottom + 4 });
        var dong = function () { $m.remove(); $(document).off(".bcdmenu"); };
        $m.on("click", "[data-m]", function () {
            var k = this.getAttribute("data-m"); dong();
            if (k === "xem") veCT(id); else if (k === "mo") moLap(da); else if (k === "tai") xuatBC([id]); else chiaSe(da);
        });
        setTimeout(function () { $(document).on("click.bcdmenu", function (e) { if (!$(e.target).closest(".bcd-menu").length) dong(); }).on("keydown.bcdmenu", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); try { nut.focus(); } catch (er) { } } }); }, 0);
        $m.find("button").first().trigger("focus");
    }
    function veBC() {
        var M = bc.M || 5, L = bc.ds, tong = Math.max(1, Math.ceil(L.length / M)); if (bc.trang > tong) bc.trang = tong; if (bc.trang < 1) bc.trang = 1;
        var P = L.slice((bc.trang - 1) * M, bc.trang * M), $b = $("#bcbcDs [data-bd='bang']"), motDa = !!$("#bcbcDs [data-bd-loc='da']").val();
        $("#bcbcDs [data-bd='dem']").text(L.length);
        if (!P.length) {
            $b.html("<div class='bcd-cuon cao bcth-lap'><div class='bcd-trong'>Không có dữ liệu" + (bc.xem ? "" : "<br><small>Bạn chỉ thấy báo cáo của dự án mình chủ trì hoặc mình lập.</small>") + "</div></div>"); lap($b.find(".bcth-lap")[0]); demChon(); return;
        }
        var h = "<div class='bcd-cuon cao bcth-lap'><table class='bcd-bang'><thead><tr><th class='ck'><input type='checkbox' data-bd-ckall aria-label='Chọn tất cả báo cáo trang này'></th><th>Tên báo cáo</th><th>Kỳ báo cáo</th><th>Người lập</th><th>Ngày cập nhật</th><th>Trạng thái</th><th class='tac' style='width:1%'>Thao tác</th></tr></thead><tbody>" +
            P.map(function (x) {
                var t = TTBC[x.TrangThai] || ["", "", "", ""];
                return "<tr data-bc='" + E(x.Id) + "'" + (bc.chon === x.Id ? " class='chon'" : "") + "><td class='ck'><input type='checkbox' data-bd-ck='" + E(x.Id) + "'" + (bc.tick[x.Id] ? " checked" : "") + " aria-label='Chọn báo cáo'></td>" +
                    "<td><span class='tenbc'><i class='far fa-file-alt' aria-hidden='true'></i><span><b>" + E(LOAI[x.Loai] || "Báo cáo") + "</b>" +
                    (motDa ? "" : "<small>" + E((x.MaDuAn ? x.MaDuAn + " · " : "") + (x.TenDuAn || "")) + "</small>") + "</span></span></td>" +
                    "<td style='white-space:nowrap'>" + E(kyBC(x)) + "</td><td>" + E(x.NguoiLap || "") + "</td>" +
                    "<td style='white-space:nowrap'>" + ngayGio(x.NgayCapNhat) + "</td>" +
                    "<td class='tt'><span class='bcd-nhan " + t[1] + "' title='" + E(t[2] || "") + "'>" + (t[3] ? "<i class='" + (t[3] === "fa-clock" ? "far " : "fas ") + t[3] + "' aria-hidden='true'></i>" : "") + t[0] + "</span></td>" +
                    "<td class='tac'><button type='button' class='bcd-nut' data-bd-xem='" + E(x.Id) + "' title='Xem' aria-label='Xem báo cáo'><i class='far fa-eye' aria-hidden='true'></i></button>" +
                    "<button type='button' class='bcd-nut' data-bd-tai='" + E(x.Id) + "' title='Tải xuống Excel' aria-label='Tải xuống báo cáo'><i class='fas fa-download' aria-hidden='true'></i></button>" +
                    "<button type='button' class='bcd-nut' data-bd-them='" + E(x.Id) + "' title='Thao tác khác' aria-label='Thao tác khác' aria-haspopup='menu'><i class='fas fa-ellipsis-h' aria-hidden='true'></i></button></td></tr>";
            }).join("") + "</tbody></table></div>";
        var so_ = []; for (var i = 1; i <= tong; i++) { if (tong <= 7 || i === 1 || i === tong || Math.abs(i - bc.trang) <= 1) so_.push(i); else if (so_[so_.length - 1] !== 0) so_.push(0); }
        var nut = function (tr, ic, nhan, tat) { return "<button type='button' class='pg' data-bd-tr='" + tr + "'" + (tat ? " disabled" : "") + " aria-label='" + nhan + "' title='" + nhan + "'><i class='fas " + ic + "' aria-hidden='true'></i></button>"; };
        $b.html(h + "<div class='bcd-trang2'><span class='tt'>Hiển thị " + ((bc.trang - 1) * M + 1) + " – " + ((bc.trang - 1) * M + P.length) + " / " + L.length + " báo cáo</span>" +
            "<select data-bd-m aria-label='Số báo cáo mỗi trang'>" + [5, 10, 20, 50].map(function (n) { return "<option value='" + n + "'" + (n === M ? " selected" : "") + ">" + n + " / trang</option>"; }).join("") + "</select>" +
            nut(1, "fa-angle-double-left", "Trang đầu", bc.trang <= 1) + nut(bc.trang - 1, "fa-chevron-left", "Trang trước", bc.trang <= 1) +
            so_.map(function (n) { return n === 0 ? "<span class='ba' aria-hidden='true'>…</span>" : "<button type='button' class='pg" + (n === bc.trang ? " on' aria-current='page'" : "'") + " data-bd-tr='" + n + "'>" + n + "</button>"; }).join("") +
            nut(bc.trang + 1, "fa-chevron-right", "Trang sau", bc.trang >= tong) + nut(tong, "fa-angle-double-right", "Trang cuối", bc.trang >= tong) + "</div>");
        lap($b.find(".bcth-lap")[0]); demChon();
    }
    function docKL(x) { if (!x || !x.KhoiLuong) return []; try { var a = JSON.parse(x.KhoiLuong); return Array.isArray(a) ? a : []; } catch (e) { return []; } }
    function luyKe(x) {   /* luỹ kế từng hạng mục = tổng «Kỳ» của các báo cáo đã gửi cùng dự án tới kỳ này (trong danh sách đang tải) */
        var m = {}; bc.ds.filter(function (b) { return b.DuAnId === x.DuAnId && b.TrangThai !== "NHAP" && String(b.DenNgay || "") <= String(x.DenNgay || "") || b.Id === x.Id; })
            .forEach(function (b) { docKL(b).forEach(function (h) { var k = String(h.Id || h.Ten).toLowerCase(); m[k] = N(m[k]) + N(h.Ky); }); });
        return m;
    }
    function veCT(id, khongCuon) {
        var x = bc.ds.filter(function (b) { return b.Id === id; })[0], $c = $("#bcbcDs [data-bd='ct']"); if (!x) { $c.empty(); return; }
        bc.chon = id; $("#bcbcDs tr[data-bc]").removeClass("chon").filter("[data-bc='" + id + "']").addClass("chon");
        var t = TTBC[x.TrangThai] || ["", ""], kl = docKL(x).filter(function (h) { return N(h.KH) || N(h.Ky); }), lk = luyKe(x);
        function chu(tieuDe, v) { return v ? "<div class='bcd-chu'><b>" + tieuDe + "</b><div>" + E(v) + "</div></div>" : ""; }
        var bieu = kl.length ? (function () {
            var nhan = kl.map(function (h) { var s2 = String(h.Ten || ""); return s2.length > 14 ? s2.slice(0, 13) + "…" : s2; });
            var pTH = kl.map(function (h) { var k = String(h.Id || h.Ten).toLowerCase(); return N(h.KH) ? Math.round(1000 * N(lk[k]) / N(h.KH)) / 10 : null; });
            var ds = [{ t: "Kế hoạch", m: mau(0), v: kl.map(function () { return 100; }) }, { t: "Thực hiện", m: mau(1), v: pTH }];
            return { cg: chuGiai(ds), svg: "<div class='bcd-bd'>" + bieuCot(nhan, ds, function (v) { return so(v, 0) + "%"; }, Math.max(420, rongKhung("#bcbcDs", 2.2 / 3.6) - 40), true) + "</div>" };
        })() : { cg: "", svg: "<div class='bcd-trong' style='padding:30px 10px'>Báo cáo không có số liệu hạng mục</div>" };
        $c.html("<div class='bcd-khoi bcd-ct'><div class='bcd-ct2'>" +
            "<div><h4><i class='far fa-file-alt' aria-hidden='true'></i>" + E(LOAI[x.Loai] || "Báo cáo") + "<button type='button' class='bcd-nut' data-bd-dong style='margin-left:auto' title='Đóng (Esc)' aria-label='Đóng chi tiết'><i class='fas fa-times' aria-hidden='true'></i></button></h4><ul class='tt'>" +
            "<li><i class='fas fa-info-circle' aria-hidden='true'></i><div><span>Dự án:</span> " + E((x.MaDuAn ? x.MaDuAn + " · " : "") + (x.TenDuAn || "")) + "</div></li>" +
            "<li><i class='far fa-calendar-alt' aria-hidden='true'></i><div><span>Kỳ báo cáo:</span> " + E(kyBC(x)) + "</div></li>" +
            "<li><i class='far fa-user' aria-hidden='true'></i><div><span>Người lập:</span> " + E(x.NguoiLap || "") + "</div></li>" +
            "<li><i class='far fa-clock' aria-hidden='true'></i><div><span>Ngày cập nhật:</span> " + ngayGio(x.NgayCapNhat) + "</div></li>" +
            "<li><i class='fas fa-tasks' aria-hidden='true'></i><div><span>Tiến độ ước tính:</span> <b>" + (x.TienDo == null ? "—" : so(x.TienDo, 1) + "%") + "</b>" + (DGIA[x.DanhGia] ? " · " + E(DGIA[x.DanhGia]) : "") + "</div></li>" +
            "<li><i class='" + (t[3] === "fa-clock" ? "far " : "fas ") + (t[3] || "fa-circle") + "' aria-hidden='true'></i><div><span>Trạng thái:</span> <span class='bcd-nhan " + t[1] + "'>" + t[0] + "</span>" + (x.NgayXem ? "<br><small>" + E(x.NguoiXem || "") + " · " + ngayGio(x.NgayXem) + "</small>" : "") + "</div></li></ul></div>" +
            "<div><div class='bd-dau'><i class='fas fa-chart-bar' aria-hidden='true'></i>Tiến độ thực hiện theo hạng mục" + bieu.cg + "</div>" + bieu.svg + "</div>" +
            "<div class='nut'><button type='button' class='btn btn-primary' data-bd-noidung aria-expanded='false'><i class='far fa-eye' aria-hidden='true'></i><span>Xem</span></button>" +
            "<button type='button' class='btn btn-light border' data-bd-xuat1><i class='fas fa-download' aria-hidden='true'></i>Tải xuống</button>" +
            "<button type='button' class='btn btn-light border' data-bd-chiase='" + E(String(x.DuAnId).toLowerCase()) + "'><i class='fas fa-share-alt' aria-hidden='true'></i>Chia sẻ</button>" +
            "<button type='button' class='btn btn-light border' data-bd-mo='" + E(String(x.DuAnId).toLowerCase()) + "'><i class='fas fa-external-link-alt' aria-hidden='true'></i>Mở trong dự án</button></div></div>" +
            "<div class='bcd-noidung' hidden>" + (chu("Kết quả thực hiện trong kỳ", x.NoiDung) + chu("Khó khăn, vướng mắc", x.KhoKhan) + chu("Kế hoạch kỳ tiếp theo", x.KeHoachTiep) || "<div class='bcd-trong' style='padding:12px'>Báo cáo chưa có nội dung chữ.</div>") +
            (kl.length ? "<div class='bcd-cuon' style='margin-top:12px'><table class='bcd-bang'><thead><tr><th>Hạng mục</th><th>ĐVT</th><th class='so'>Kế hoạch</th><th class='so'>Kỳ này</th><th class='so'>Luỹ kế</th><th class='so'>%</th></tr></thead><tbody>" +
                kl.map(function (h) { var k = String(h.Id || h.Ten).toLowerCase(), pt = N(h.KH) ? Math.round(1000 * N(lk[k]) / N(h.KH)) / 10 : null; return "<tr><td>" + E(h.Ten) + (h.Nguon === "TAY" ? " <small style='display:inline' title='Sửa tay'>✎</small>" : "") + "</td><td>" + E(h.DVT || "") + "</td><td class='so'>" + so(h.KH, 2) + "</td><td class='so'>" + so(h.Ky, 2) + "</td><td class='so'>" + so(lk[k], 2) + "</td><td class='so'>" + (pt == null ? "—" : so(pt, 1) + "%") + "</td></tr>"; }).join("") +
                "</tbody></table></div>" : "") + "</div></div>");
        var el = $c[0]; if (!khongCuon && el && el.scrollIntoView) el.scrollIntoView({ behavior: "smooth", block: "nearest" });
    }
    function xuatBC(ids) {
        var mot = !!(ids && ids.length === 1);
        if (!w.sbXuatSo) { thongBao("Chưa nạp được bộ xuất Excel.", true); return; }
        var c = function (t, k, r) { return { Ten: t, Kieu: k || "chu", Rong: r || 120 }; };
        var L = ids ? bc.ds.filter(function (b) { return ids.indexOf(b.Id) >= 0; }) : bc.ds; if (!L.length) { thongBao("Chưa chọn báo cáo nào.", true); return; }
        var trang = [{ Ten: "Danh sách báo cáo", Cot: [c("Tên báo cáo", "chu", 220), c("Mã dự án"), c("Tên dự án", "chu", 240), c("Từ ngày", "ngay", 90), c("Đến ngày", "ngay", 90), c("Người lập", "chu", 150), c("Cập nhật", "chu", 120), c("Tiến độ %", "pt", 80), c("Đánh giá"), c("Trạng thái"), c("Kết quả", "chu", 300), c("Khó khăn", "chu", 240), c("Kế hoạch tiếp", "chu", 240)],
            Dong: L.map(function (x) { return { O: [tenBC(x), x.MaDuAn, x.TenDuAn, x.TuNgay, x.DenNgay, x.NguoiLap, ngayGio(x.NgayCapNhat), x.TienDo, DGIA[x.DanhGia] || "", (TTBC[x.TrangThai] || [""])[0], x.NoiDung, x.KhoKhan, x.KeHoachTiep] }; }) }];
        if (mot && L[0]) trang.push({ Ten: "Hạng mục", Cot: [c("Hạng mục", "chu", 260), c("ĐVT", "chu", 70), c("Kế hoạch", "so", 100), c("Kỳ này", "so", 100)], Dong: docKL(L[0]).map(function (h) { return { O: [h.Ten, h.DVT, h.KH, h.Ky] }; }) });
        w.sbXuatSo(trang, mot && L[0] ? "BaoCao_" + String(L[0].MaDuAn || "DuAn").replace(/[^\w.-]+/g, "_") + "_" + String(L[0].DenNgay || "").slice(0, 10) : "DanhSach_BaoCao_DuAn", "Báo cáo dự án");
    }
    function chiaSe(id) {
        var u = location.origin + "/QuanLyDuAn/Index#sbxem=" + id + "&tab=baocao";
        if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(u).then(function () { thongBao("Đã chép liên kết báo cáo dự án."); }, function () { prompt("Chép liên kết:", u); });
        else prompt("Chép liên kết:", u);
    }
    function chonDuAnHop(tieuDe, xong) {   /* hộp chọn dự án (✕ / Esc / bấm nền) */
        var DS = bc.da.length ? bc.da : [];
        var go = function (L) {
            var $h = $("<div class='bcd-chon' role='dialog' aria-modal='true' aria-label='" + E(tieuDe) + "'><div><header><b>" + E(tieuDe) + "</b><button type='button' class='bcd-nut' data-dong aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></header>" +
                "<div class='than'><input type='search' placeholder='Tìm mã, tên dự án…' aria-label='Tìm dự án' autocomplete='off'><ul></ul></div></div></div>").appendTo("body");
            var ve = function () {
                var q = $.trim($h.find("input").val()), f = w.sbCo || function (a, b) { return String(a).toLowerCase().indexOf(String(b).toLowerCase()) >= 0; };
                var D = L.filter(function (x) { return !q || f(x.MaDuAn || "", q) || f(x.TenDuAn || "", q); }).slice(0, 200);
                $h.find("ul").html(D.length ? D.map(function (x) { return "<li tabindex='0' data-id='" + E(String(x.Id).toLowerCase()) + "'><b>" + E(x.MaDuAn || "") + "</b><small>" + E(x.TenDuAn || "") + "</small></li>"; }).join("") : "<li class='bcd-trong' style='cursor:default'>Không có dự án phù hợp</li>");
            };
            var dong = function () { $(document).off("keydown.bcdchon"); $h.remove(); };
            ve(); $h.find("input").on("input", ve).trigger("focus");
            $h.on("click", function (e) { if (e.target === $h[0]) dong(); }).on("click", "[data-dong]", dong)
                .on("click keydown", "li[data-id]", function (e) { if (e.type === "keydown" && e.key !== "Enter") return; var id = this.getAttribute("data-id"); dong(); xong(id); });
            $(document).on("keydown.bcdchon", function (e) { if (e.key === "Escape") dong(); });
        };
        if (DS.length) go(DS);
        else if (w.SBBaoCaoTK) w.SBBaoCaoTK.cho().then(function (L) { go(L || []); }); else go([]);
    }
    function moLap(id) {
        hien("baocao", "duan");
        var lam = function () { if (w.SBBaoCaoTK) w.SBBaoCaoTK.chon(id); var li = document.querySelector("#bctkDs li[data-id='" + id + "']"); if (li) li.scrollIntoView({ block: "nearest" }); };
        if (w.SBBaoCaoTK) w.SBBaoCaoTK.cho().then(lam); else lam();
    }
    function khoiBC() {
        var $n = $("#bcbcDs"); if ($n.data("da")) return; $n.data("da", 1);
        var d = new Date(), tu = new Date(d.getFullYear(), d.getMonth() - 2, 1);
        $n.html("<div class='bcd-loc bcd-loc2'>" +
            "<label>Dự án<select data-bd-loc='da'><option value=''>Tất cả dự án</option></select></label>" +
            "<label>Loại báo cáo<select data-bd-loc='loai'><option value=''>Tất cả loại báo cáo</option><option value='NGAY'>Báo cáo ngày</option><option value='TUAN'>Báo cáo tuần</option><option value='DOTXUAT'>Đột xuất</option></select></label>" +
            "<label>Kỳ báo cáo<span class='bcd-ky'><input type='date' data-bd-loc='tu' value='" + iso(tu) + "' aria-label='Từ ngày'><span>–</span><input type='date' data-bd-loc='den' value='" + iso(d) + "' aria-label='Đến ngày'></span></label>" +
            "<label class='bcd-otim'><span class='sr-only'>Tìm báo cáo</span><i class='fas fa-search' aria-hidden='true'></i><input type='search' data-bd-tim placeholder='Tìm nội dung, người lập…' aria-label='Tìm báo cáo' autocomplete='off'></label>" +
            "<button type='button' class='bcd-nut' data-bd-locthem aria-expanded='false' title='Lọc thêm (trạng thái)' aria-label='Lọc thêm'><i class='fas fa-filter' aria-hidden='true'></i></button>" +
            "<button type='button' class='btn btn-primary' data-bd-tao><i class='fas fa-plus' aria-hidden='true'></i>Tạo báo cáo</button>" +
            "<div class='bcd-them' hidden><label>Trạng thái<select data-bd-loc='tt'><option value=''>Tất cả trạng thái</option><option value='NHAP'>Đang lập</option><option value='CHO'>Chờ xem</option><option value='DAXEM'>Đã xem</option></select></label></div></div>" +
            "<div class='bcd-khoi'><h3><i class='far fa-file-alt' aria-hidden='true'></i><span>Danh sách báo cáo (<span data-bd='dem'>0</span>)</span>" +
            "<button type='button' class='btn btn-light border' data-bd-taichon hidden style='margin-left:auto'><i class='fas fa-download' aria-hidden='true'></i>Tải xuống (<span data-bd='sochon'>0</span>)</button>" +
            "<button type='button' class='btn btn-light border' data-bd-xuat style='margin-left:auto'><i class='fas fa-file-excel' aria-hidden='true'></i>Xuất Excel</button></h3><div data-bd='bang'></div></div>" +
            "<div data-bd='ct'></div>");
        $n.on("change", "[data-bd-loc]", napBC)
            .on("input", "[data-bd-tim]", function () { var v = this.value; clearTimeout(bc.hen); bc.hen = setTimeout(function () { bc.k = $.trim(v); napBC(); }, 350); })
            .on("click", "[data-bd-tr]", function () { bc.trang = +this.getAttribute("data-bd-tr"); veBC(); })
            .on("click", "tr[data-bc]", function (e) { if ($(e.target).closest("[data-bd-mo]").length) return; veCT(this.getAttribute("data-bc")); })
            .on("click", "[data-bd-xem]", function (e) { e.stopPropagation(); veCT(this.getAttribute("data-bd-xem")); })
            .on("click", "[data-bd-mo]", function (e) { e.stopPropagation(); moLap(this.getAttribute("data-bd-mo")); })
            .on("click", "[data-bd-dong]", function () { bc.chon = null; $("#bcbcDs tr[data-bc]").removeClass("chon"); $n.find("[data-bd='ct']").empty(); })
            .on("click", "[data-bd-chiase]", function () { chiaSe(this.getAttribute("data-bd-chiase")); })
            .on("click", "[data-bd-xuat]", function () { xuatBC(null); })
            .on("click", "[data-bd-xuat1]", function () { xuatBC([bc.chon]); })
            .on("click", "[data-bd-tao]", function () { hien("baocao", "tao"); })
            .on("click", "[data-bd-locthem]", function () { var $t = $n.find(".bcd-them"), mo = $t.prop("hidden"); $t.prop("hidden", !mo); $(this).toggleClass("on", mo).attr("aria-expanded", mo); })
            .on("change", "[data-bd-m]", function () { bc.M = +this.value || 5; bc.trang = 1; veBC(); })
            .on("click", "[data-bd-ck]", function (e) { e.stopPropagation(); var id = this.getAttribute("data-bd-ck"); if (this.checked) bc.tick[id] = 1; else delete bc.tick[id]; demChon(); })
            .on("click", "[data-bd-ckall]", function (e) { var on = this.checked; $n.find("[data-bd-ck]").each(function () { this.checked = on; var id = this.getAttribute("data-bd-ck"); if (on) bc.tick[id] = 1; else delete bc.tick[id]; }); demChon(); })
            .on("click", "td.ck", function (e) { e.stopPropagation(); if (e.target.tagName !== "INPUT") $(this).find("input").trigger("click"); })
            .on("click", "[data-bd-tai]", function (e) { e.stopPropagation(); xuatBC([this.getAttribute("data-bd-tai")]); })
            .on("click", "[data-bd-taichon]", function () { xuatBC(Object.keys(bc.tick)); })
            .on("click", "[data-bd-them]", function (e) { e.stopPropagation(); menuDong(this, this.getAttribute("data-bd-them")); })
            .on("click", "[data-bd-noidung]", function () { var $c = $n.find(".bcd-noidung"), mo = $c.prop("hidden"); $c.prop("hidden", !mo); $(this).attr("aria-expanded", mo).find("span").text(mo ? "Thu gọn" : "Xem"); });
        $(document).on("keydown.bcdct", function (e) { if (e.key === "Escape" && bc.chon && !$(".bcd-chon").length && $n.is(":visible")) $n.find("[data-bd-dong]").trigger("click"); });
        napBC();
    }

    /* ---------------- tab «Thống kê» ---------------- */
    function napTK() {
        var $n = $("#bctkTk"), $k = $n.find("[data-tk='noi']");
        tk.duAn = $n.find("[data-tk-loc='da']").val() || ""; tk.tu = $n.find("[data-tk-loc='tu']").val(); tk.den = $n.find("[data-tk-loc='den']").val();
        if (!tk.duAn) { tk.kq = null; napTQ(); return; }
        tk.tq = null;
        $k.html("<div class='bcd-khoi'><div class='bcd-cuon cao bcth-lap'><div class='bcd-trong'>Đang tải…</div></div></div>");
        goi({ lenh: "thongke", duAnId: tk.duAn, tuNgay: tk.tu || null, denNgay: tk.den || null }).done(function (r) {
            if (!r || !r.IsSuccess) { tk.kq = null; $k.html("<div class='bcd-khoi'><div class='bcd-cuon cao bcth-lap'><div class='bcd-trong text-danger'>" + E(loiMsg(r, "Không tải được thống kê.")) + "</div></div></div>"); return; }
            tk.kq = r.Data || []; veTK();
        }).fail(function () { tk.kq = null; $k.html("<div class='bcd-khoi'><div class='bcd-cuon cao bcth-lap'><div class='bcd-trong text-danger'>Mất kết nối, hãy thử lại.</div></div></div>"); });
    }
    var LOAI_CT = { TIENDO: "TIENDO", CONGVIEC: "TIENDO", DOANHTHU: "TAICHINH", CHIPHI: "TAICHINH", LOINHUAN: "TAICHINH", NHANSU: "NGUONLUC", LAODONG: "NGUONLUC", TAISAN: "NGUONLUC" };
    var ICON_CT = { TIENDO: "fa-bullseye", CONGVIEC: "fa-tasks", DOANHTHU: "fa-layer-group", CHIPHI: "fa-coins", LOINHUAN: "fa-chart-bar", NHANSU: "fa-users", LAODONG: "fa-hard-hat", TAISAN: "fa-print" };
    function gomKy(th) {   /* Nhóm theo quý: tiến độ lấy tháng cuối có số, tiền cộng dồn */
        if (tk.nhom !== "quy") return th;
        var R = [], m = {};
        th.forEach(function (x) {
            var d = new Date(x.Thang), k = d.getFullYear() + "-" + Math.floor(d.getMonth() / 3), q = m[k];
            if (!q) { q = m[k] = { Thang: new Date(d.getFullYear(), Math.floor(d.getMonth() / 3) * 3, 1).toISOString(), ChiPhi: 0, ThuKeHoach: 0, ThucThu: 0 }; R.push(q); }
            ["KeHoach", "TienDoBaoCao", "TienDoCongViec"].forEach(function (f) { if (x[f] != null) q[f] = x[f]; });
            ["ChiPhi", "ThuKeHoach", "ThucThu"].forEach(function (f) { q[f] += N(x[f]); });
        });
        return R;
    }
    function veTK() {
        var D = tk.kq, tt = (D[0] || [])[0] || {}, th = gomKy(D[1] || []), hs = D[2] || [], ct0 = D[3] || [], tien = !!tt.XemTien, $k = $("#bctkTk [data-tk='noi']");
        var ct = ct0.filter(function (c) {
            if (tk.loai && (LOAI_CT[c.Ma] || "") !== tk.loai) return false;
            if (tk.tim && !(w.sbCo ? w.sbCo(c.ChiTieu, tk.tim) : String(c.ChiTieu).toLowerCase().indexOf(tk.tim.toLowerCase()) >= 0)) return false;
            if (tk.lech && (c.KeHoach == null || c.ThucTe == null || N(c.ThucTe) >= N(c.KeHoach))) return false;
            return true;
        });
        var hien = function (l) { return !tk.loai || tk.loai === l; };
        var nhan = th.map(function (x) { var d = new Date(x.Thang); return tk.nhom === "quy" ? "Q" + (Math.floor(d.getMonth() / 3) + 1) + "/" + d.getFullYear() : (d.getMonth() + 1 < 10 ? "0" : "") + (d.getMonth() + 1) + "/" + d.getFullYear(); });
        var coBC = th.some(function (x) { return x.TienDoBaoCao != null; });
        var sTd = [{ t: "Kế hoạch", m: mau(6), v: th.map(function (x) { return x.KeHoach; }), net: true },
                   { t: coBC ? "Thực tế (theo báo cáo)" : "Thực tế (theo công việc hoàn thành)", m: mau(0), v: th.map(function (x) { return coBC ? x.TienDoBaoCao : x.TienDoCongViec; }) }];
        if (coBC && th.some(function (x) { return x.TienDoCongViec != null; })) sTd.push({ t: "Công việc hoàn thành", m: mau(2), v: th.map(function (x) { return x.TienDoCongViec; }) });
        var tdHtml = th.length ? "<div class='bcd-bd'>" + bieuDuong(nhan, sTd, 100, function (v) { return so(v, 0) + "%"; }, rongKhung("#bctkTk", 1.4 / 2.4), th.length <= 14) + "</div>" + chuGiai(sTd) : "<div class='bcd-trong'>Không có dữ liệu</div>";
        var tienHtml = "";
        if (tien) {
            var sT = [{ t: "Chi phí thực tế", m: mau(4), v: th.map(function (x) { return x.ChiPhi; }) }, { t: "Thu theo kế hoạch", m: mau(6), v: th.map(function (x) { return x.ThuKeHoach; }) }, { t: "Thực thu", m: mau(2), v: th.map(function (x) { return x.ThucThu; }) }];
            var lkCp = th.reduce(function (a, x) { return a + N(x.ChiPhi); }, 0), ns = (ct.filter(function (c) { return c.Ma === "CHIPHI"; })[0] || {}).KeHoach;
            tienHtml = "<div class='bcd-khoi'><h3><i class='fas fa-layer-group' aria-hidden='true'></i>Ngân sách và giải ngân <small>(triệu đồng) · Chi luỹ kế trong kỳ " + trd(lkCp) + (ns ? " / ngân sách (kế hoạch chi phí) " + trd(ns) + " · " + so(100 * lkCp / ns, 1) + "%" : "") + "</small></h3>" +
                (th.some(function (x) { return N(x.ChiPhi) || N(x.ThuKeHoach) || N(x.ThucThu); }) ? "<div class='bcd-bd'>" + bieuCot(nhan, sT, function (v) { return so(N(v) / 1e6, 0); }, rongKhung("#bctkTk", 1 / 2.25), th.length <= 8) + "</div>" + chuGiai(sT) : "<div class='bcd-trong'>Không có số tiền trong kỳ</div>") + "</div>";
        }
        var bang = "<div class='bcd-cuon bcth-lap'><table class='bcd-bang'><thead><tr><th>Chỉ tiêu</th><th class='so'>Kế hoạch</th><th class='so'>Thực tế</th><th class='so'>Chênh lệch</th><th class='so'>Tỷ lệ</th></tr></thead><tbody>" +
            ct.map(function (c) {
                var tienD = c.DonVi === "đ", f = function (v) { return v == null ? "—" : tienD ? trd(v) : so(v, c.DonVi === "%" ? 1 : 0) + (c.DonVi === "%" ? "%" : " " + c.DonVi); };
                var cl = c.KeHoach == null || c.ThucTe == null ? null : N(c.ThucTe) - N(c.KeHoach), tl = c.KeHoach ? 100 * N(c.ThucTe) / N(c.KeHoach) : null;
                return "<tr><td><span class='bcd-ctieu'><i class='fas " + (ICON_CT[c.Ma] || "fa-chart-bar") + "' aria-hidden='true'></i>" + E(c.ChiTieu) + "</span></td><td class='so'>" + f(c.KeHoach) + "</td><td class='so'><b>" + f(c.ThucTe) + "</b></td>" +
                    "<td class='so'>" + (cl == null ? "—" : "<span class='bcd-pill " + (cl < 0 ? "am" : cl > 0 ? "duong" : "") + "'>" + (cl > 0 ? "+" : "") + f(cl) + "</span>") + "</td><td class='so'>" + (tl == null ? "—" : so(tl, 1) + "%") + "</td></tr>";
            }).join("") + (ct.length ? "" : "<tr><td colspan='5' class='bcd-trong' style='padding:20px'>Không có chỉ tiêu khớp bộ lọc</td></tr>") + "</tbody></table></div>";
        var k1 = (hien("TIENDO") ? "<div class='bcd-khoi'><h3><i class='fas fa-chart-line' aria-hidden='true'></i>Tiến độ theo thời gian <small>" + E((tt.MaDuAn || "") + " · " + (tt.BatDau ? ngay(tt.BatDau) : "?") + " → " + (tt.KetThuc ? ngay(tt.KetThuc) : "?")) + "</small></h3>" + tdHtml + "</div>" : "") +
            (hien("HOSO") ? "<div class='bcd-khoi'><h3><i class='far fa-file-alt' aria-hidden='true'></i>Phân loại hồ sơ</h3>" + bieuTron(hs.map(function (x) { return { t: x.Nhom, v: x.SoTep }; }), "hồ sơ") + "</div>" : "");
        var k2 = (hien("TAICHINH") ? tienHtml : "") + (tk.loai === "HOSO" ? "" : "<div class='bcd-khoi'><h3><i class='fas fa-table' aria-hidden='true'></i>Thống kê thực hiện dự án <small>" + ngay(tk.tu) + " – " + ngay(tk.den) + (tien ? "" : " · số tiền ẩn theo quyền") + "</small></h3>" + bang + "</div>");
        $k.html((k1 ? "<div class='bcd-tk" + (k1.split("bcd-khoi'").length > 2 ? "" : " mot") + "'>" + k1 + "</div>" : "") + (k2 ? "<div class='bcd-tk bcd-tk2" + (k2.split("<div class='bcd-khoi'>").length > 2 ? "" : " mot") + "'>" + k2 + "</div>" : ""));
        lap($k.find(".bcth-lap").last()[0]);
    }
    /* 13/12/2026 (chủ dự án «làm thêm chức năng cho các tab còn lại»): «Thống kê» khi chưa chọn dự án = THỐNG KÊ TỔNG HỢP MỌI DỰ ÁN trong phạm vi người xem
       (trước chỉ khung trống «Chọn dự án»). Nguồn = danh sách dự án sẵn có /QuanLyCongViec/QldaDanhSach (cùng nguồn tab Tổng hợp chung; phạm vi + tiền BE đã lọc).
       Thẻ số · dự án chậm tiến độ nhất · phân bổ trạng thái · dự án kết thúc theo tháng · bảng thống kê từng dự án (bấm dòng → thống kê riêng dự án đó). */
    var TTDA = { DUNG: ["Đúng tiến độ", "var(--info-color,#0284c7)"], SAP: ["Sắp trễ", "var(--warning-color,#d97706)"], TRE: ["Quá hạn", "var(--danger-color,#dc2626)"], XONG: ["Hoàn thành", "var(--success-color,#16a34a)"] };
    function oTrong(chu, loi) { return "<div class='bcd-khoi'><div class='bcd-cuon cao bcth-lap'><div class='bcd-trong" + (loi ? " text-danger" : "") + "'>" + chu + "</div></div></div>"; }
    function napTQ() {
        var $k = $("#bctkTk [data-tk='noi']");
        $k.html(oTrong("Đang tải…")); lap($k.find(".bcth-lap")[0]);
        $.ajax({ url: "/QuanLyCongViec/QldaDanhSach", type: "GET", dataType: "json", global: false, data: { tuNgay: tk.tu || null, denNgay: tk.den || null } })
            .done(function (r) {
                if (tk.duAn) return;
                if (!r || !r.IsSuccess) { tk.tq = null; $k.html(oTrong(E(loiMsg(r, "Không tải được danh sách dự án.")), true)); lap($k.find(".bcth-lap")[0]); return; }
                tk.tq = ((r.Data || [])[0] || []).map(function (x) { x.Id = String(x.Id).toLowerCase(); x.Lech = x.TrangThai === "XONG" || x.KeHoach == null ? null : N(x.KeHoach) - N(x.TienDo); return x; });
                veTQ();
            }).fail(function () { if (tk.duAn) return; tk.tq = null; $k.html(oTrong("Mất kết nối, hãy thử lại.", true)); lap($k.find(".bcth-lap")[0]); });
    }
    function veTQ() {
        var L = tk.tq || [], $k = $("#bctkTk [data-tk='noi']"), n = L.length, tien = n && !!L[0].XemTien;
        if (!n) { $k.html(oTrong("<i class='fas fa-chart-line' style='font-size:34px;opacity:.5' aria-hidden='true'></i><br>Không có dự án trong khoảng thời gian này")); lap($k.find(".bcth-lap")[0]); return; }
        var dem = { DUNG: 0, SAP: 0, TRE: 0, XONG: 0 }; L.forEach(function (x) { dem[x.TrangThai] = (dem[x.TrangThai] || 0) + 1; });
        var dang = L.filter(function (x) { return x.TrangThai !== "XONG"; }), bq = function (A, f) { return A.length ? A.reduce(function (a, x) { return a + N(f(x)); }, 0) / A.length : null; };
        var tdTT = bq(dang, function (x) { return x.TienDo; }), tdKH = bq(dang.filter(function (x) { return x.KeHoach != null; }), function (x) { return x.KeHoach; });
        var cham = dang.filter(function (x) { return x.Lech != null && x.Lech > 0; }).sort(function (a, b) { return b.Lech - a.Lech; });
        var gt = L.reduce(function (a, x) { return a + N(x.GiaTriHD); }, 0);
        var the = "<div class='bcth-the'>" +
            "<div class='t-tong'><span class='o'><i class='fas fa-chart-pie' aria-hidden='true'></i></span><div><small>Tiến độ bình quân (đang làm)</small><b>" + (tdTT == null ? "—" : so(tdTT, 1) + "%") + "</b> <span>" + (tdKH == null ? "" : "KH " + so(tdKH, 1) + "%") + "</span></div></div>" +
            "<div class='t-tre'><span class='o'><i class='fas fa-hourglass-half' aria-hidden='true'></i></span><div><small>Dự án chậm so với kế hoạch</small><b>" + cham.length + "</b> <span>/ " + dang.length + " đang làm</span></div></div>" +
            "<div class='t-xong'><span class='o'><i class='fas fa-check-circle' aria-hidden='true'></i></span><div><small>Hoàn thành</small><b>" + dem.XONG + "</b> <span>" + so(100 * dem.XONG / n, 1) + "%</span></div></div>" +
            (tien ? "<div class='t-dung'><span class='o'><i class='fas fa-file-invoice-dollar' aria-hidden='true'></i></span><div><small>Tổng giá trị hợp đồng</small><b>" + chuGon(gt) + "</b> <span>" + n + " dự án</span></div></div>"
                  : "<div class='t-dung'><span class='o'><i class='fas fa-folder-open' aria-hidden='true'></i></span><div><small>Tổng số dự án</small><b>" + n + "</b> <span>" + dang.length + " đang làm</span></div></div>") + "</div>";
        // dự án chậm nhất: thanh ngang KH (nhạt) / thực tế (màu trạng thái)
        var top = cham.slice(0, 8);
        var chamH = top.length ? "<ul class='bcd-ngang'>" + top.map(function (x) {
            var m = (TTDA[x.TrangThai] || TTDA.DUNG)[1];
            return "<li data-tq-da='" + E(x.Id) + "' title='Xem thống kê dự án'><div class='t'><b>" + E(x.TenDuAn || x.MaDuAn) + "</b><span>" + so(x.TienDo, 0) + "% / KH " + so(x.KeHoach, 0) + "% · <em>chậm " + so(x.Lech, 0) + "%</em></span></div>" +
                "<div class='v'><i class='kh' style='width:" + Math.min(100, N(x.KeHoach)) + "%'></i><i class='tt' style='width:" + Math.min(100, N(x.TienDo)) + "%;background:" + m + "'></i></div></li>";
        }).join("") + "</ul>" : "<div class='bcd-trong' style='padding:24px'>Không có dự án chậm so với kế hoạch</div>";
        // kết thúc theo tháng trong kỳ lọc
        var nam = new Date().getFullYear(), t0 = new Date(tk.tu || nam + "-01-01"), t1 = new Date(tk.den || nam + "-12-31"), thang = [];
        for (var d = new Date(t0.getFullYear(), t0.getMonth(), 1); d <= t1 && thang.length < 24; d = new Date(d.getFullYear(), d.getMonth() + 1, 1)) thang.push(d);
        var khoa = function (v) { var x = new Date(v); return isNaN(x) ? "" : x.getFullYear() + "-" + x.getMonth(); };
        var sKT = [{ t: "Hoàn thành", m: TTDA.XONG[1], v: [] }, { t: "Chưa hoàn thành", m: TTDA.TRE[1], v: [] }];
        thang.forEach(function (m) { var k = m.getFullYear() + "-" + m.getMonth(), A = L.filter(function (x) { return x.KetThuc && khoa(x.KetThuc) === k; }); sKT[0].v.push(A.filter(function (x) { return x.TrangThai === "XONG"; }).length); sKT[1].v.push(A.filter(function (x) { return x.TrangThai !== "XONG"; }).length); });
        var nhanKT = thang.map(function (m) { return "T" + (m.getMonth() + 1) + (thang.length > 12 || m.getMonth() === 0 ? "/" + String(m.getFullYear()).slice(2) : ""); });
        var coKT = sKT[0].v.concat(sKT[1].v).some(function (v) { return v; });
        // bảng thống kê từng dự án (chậm nhất lên đầu)
        var B = L.slice().sort(function (a, b) { var x = a.Lech == null ? -1e9 : a.Lech, y = b.Lech == null ? -1e9 : b.Lech; return y - x; });
        var bang = "<div class='bcd-cuon bcth-lap'><table class='bcd-bang'><thead><tr><th>#</th><th>Dự án</th><th>Người phụ trách</th><th class='so'>Kế hoạch</th><th class='so'>Thực tế</th><th class='so'>Chênh lệch</th>" + (tien ? "<th class='so'>Giá trị HĐ</th>" : "") + "<th>Kết thúc</th><th>Trạng thái</th></tr></thead><tbody>" +
            B.map(function (x, i) {
                var t = TTDA[x.TrangThai] || ["", ""], cl = x.KeHoach == null || x.TrangThai === "XONG" ? null : N(x.TienDo) - N(x.KeHoach);
                return "<tr data-tq-da='" + E(x.Id) + "' style='cursor:pointer' title='Xem thống kê dự án'><td>" + (i + 1) + "</td><td><span class='ten'>" + E(x.TenDuAn || "") + "</span><small>" + E((x.MaDuAn || "") + (x.ChuDauTu ? " · " + x.ChuDauTu : "")) + "</small></td><td>" + E(x.NguoiPhuTrach || "") + "</td>" +
                    "<td class='so'>" + (x.KeHoach == null ? "—" : so(x.KeHoach, 0) + "%") + "</td><td class='so'><b>" + so(x.TienDo, 0) + "%</b></td><td class='so " + (cl == null ? "" : cl < 0 ? "bcd-am" : "bcd-duong") + "'>" + (cl == null ? "—" : (cl > 0 ? "+" : "") + so(cl, 0) + "%") + "</td>" +
                    (tien ? "<td class='so'>" + trd(x.GiaTriHD) + "</td>" : "") + "<td style='white-space:nowrap'>" + ngay(x.KetThuc) + "</td><td><span class='bcd-nhan bcd-tt-" + E(x.TrangThai || "") + "'>" + t[0] + "</span></td></tr>";
            }).join("") + "</tbody></table></div>";
        $k.html(the + "<div class='bcd-tk'>" +
            "<div class='bcd-khoi'><h3><i class='fas fa-hourglass-half' aria-hidden='true'></i>Dự án chậm tiến độ nhất <small>thực tế so với kế hoạch · bấm để xem chi tiết</small></h3>" + chamH + "</div>" +
            "<div class='bcd-khoi'><h3><i class='fas fa-chart-pie' aria-hidden='true'></i>Phân bổ trạng thái</h3>" + bieuTron(["DUNG", "SAP", "TRE", "XONG"].map(function (k) { return { t: TTDA[k][0], v: dem[k], m: TTDA[k][1] }; }), "dự án", "Không có dự án") + "</div>" +
            "<div class='bcd-khoi rong'><h3><i class='fas fa-calendar-alt' aria-hidden='true'></i>Dự án kết thúc theo tháng <small>" + ngay(tk.tu) + " – " + ngay(tk.den) + "</small></h3>" +
                (coKT ? "<div class='bcd-bd'>" + bieuCot(nhanKT, sKT, function (v) { return so(v); }, rongKhung("#bctkTk", 1)) + "</div>" + chuGiai(sKT) : "<div class='bcd-trong' style='padding:24px'>Không có dự án kết thúc trong kỳ</div>") + "</div>" +
            "<div class='bcd-khoi rong'><h3><i class='fas fa-table' aria-hidden='true'></i>Thống kê theo dự án <small>" + n + " dự án · chậm nhất lên đầu" + (tien ? "" : " · số tiền ẩn theo quyền") + "</small></h3>" + bang + "</div></div>");
        lap($k.find(".bcth-lap").last()[0]);
    }
    function xuatTQ() {
        var L = tk.tq || []; if (!L.length) { thongBao("Chưa có dữ liệu để xuất.", true); return; }
        if (!w.sbXuatSo) { thongBao("Chưa nạp được bộ xuất Excel.", true); return; }
        var c = function (t, k, r) { return { Ten: t, Kieu: k || "chu", Rong: r || 110 }; }, tien = !!L[0].XemTien;
        w.sbXuatSo([{ Ten: "Thống kê theo dự án", Cot: [c("Mã dự án"), c("Tên dự án", "chu", 260), c("Người phụ trách", "chu", 160), c("Kế hoạch %", "pt", 90), c("Thực tế %", "pt", 90)].concat(tien ? [c("Giá trị HĐ", "tien", 140)] : []).concat([c("Kết thúc", "ngay", 90), c("Trạng thái")]),
            Dong: L.map(function (x) { return { O: [x.MaDuAn, x.TenDuAn, x.NguoiPhuTrach, x.KeHoach, x.TienDo].concat(tien ? [x.GiaTriHD] : []).concat([x.KetThuc, (TTDA[x.TrangThai] || [""])[0]]) }; }) }],
            "ThongKe_TatCaDuAn", "Thống kê tổng hợp dự án · " + ngay(tk.tu) + " – " + ngay(tk.den));
    }
    function xuatTK() {
        if (!tk.duAn) { xuatTQ(); return; }
        if (!tk.kq) { thongBao("Thống kê dự án chưa tải xong.", true); return; }
        if (!w.sbXuatSo) { thongBao("Chưa nạp được bộ xuất Excel.", true); return; }
        var c = function (t, k, r) { return { Ten: t, Kieu: k || "chu", Rong: r || 110 }; }, D = tk.kq, tt = (D[0] || [])[0] || {}, tien = !!tt.XemTien;
        w.sbXuatSo([
            { Ten: "Chỉ tiêu", Cot: [c("Chỉ tiêu", "chu", 280), c("Đơn vị", "chu", 70), c("Kế hoạch", "so"), c("Thực tế", "so")], Dong: (D[3] || []).map(function (x) { return { O: [x.ChiTieu, x.DonVi, x.KeHoach, x.ThucTe] }; }) },
            { Ten: "Theo tháng", Cot: [c("Tháng", "ngay", 90), c("Tiến độ KH %", "pt"), c("Theo báo cáo %", "pt"), c("Công việc xong %", "pt")].concat(tien ? [c("Chi phí", "tien", 130), c("Thu kế hoạch", "tien", 130), c("Thực thu", "tien", 130)] : []),
              Dong: (D[1] || []).map(function (x) { return { O: [x.Thang, x.KeHoach, x.TienDoBaoCao, x.TienDoCongViec].concat(tien ? [x.ChiPhi, x.ThuKeHoach, x.ThucThu] : []) }; }) },
            { Ten: "Hồ sơ", Cot: [c("Nhóm hồ sơ", "chu", 220), c("Số tệp", "so")], Dong: (D[2] || []).map(function (x) { return { O: [x.Nhom, x.SoTep] }; }) }
        ], "ThongKe_" + String(tt.MaDuAn || "DuAn").replace(/[^\w.-]+/g, "_"), (tt.MaDuAn || "") + " · " + (tt.TenDuAn || "") + " · " + ngay(tk.tu) + " – " + ngay(tk.den));
    }
    function khoiTK() {
        var $n = $("#bctkTk"); if ($n.data("da")) return; $n.data("da", 1);
        var nam = new Date().getFullYear();
        $n.html("<div class='bcd-loc bcd-loc2 tk2'><label>Dự án<select data-tk-loc='da'><option value=''>Tất cả dự án (tổng hợp)</option></select></label>" +
            "<label>Thời gian *<span class='bcd-ky'><input type='date' data-tk-loc='tu' value='" + nam + "-01-01' aria-label='Từ ngày'><span>–</span><input type='date' data-tk-loc='den' value='" + nam + "-12-31' aria-label='Đến ngày'></span></label>" +
            "<label>Nhóm theo<select data-tk-ve='nhom'><option value='thang'>Theo tháng</option><option value='quy'>Theo quý</option></select></label>" +
            "<label>Loại chỉ tiêu<select data-tk-ve='loai'><option value=''>Tất cả</option><option value='TIENDO'>Tiến độ</option><option value='TAICHINH'>Tài chính</option><option value='NGUONLUC'>Nguồn lực (nhân sự · máy móc)</option><option value='HOSO'>Hồ sơ</option></select></label>" +
            "<label class='bcd-otim'><span class='sr-only'>Tìm chỉ tiêu</span><i class='fas fa-search' aria-hidden='true'></i><input type='search' data-tk-tim placeholder='Tìm chỉ tiêu, hạng mục…' aria-label='Tìm chỉ tiêu' autocomplete='off'></label>" +
            "<button type='button' class='bcd-nut' data-tk-lech aria-pressed='false' title='Chỉ hiện chỉ tiêu chưa đạt kế hoạch' aria-label='Chỉ hiện chỉ tiêu chưa đạt kế hoạch'><i class='fas fa-filter' aria-hidden='true'></i></button>" +
            "<button type='button' class='btn btn-primary' data-tk-xuat><i class='fas fa-download' aria-hidden='true'></i>Xuất Excel</button></div><div data-tk='noi'></div>");
        var veLai = function () { if (tk.duAn) { if (tk.kq) veTK(); } else if (tk.tq) veTQ(); };
        $n.on("change", "[data-tk-loc]", napTK).on("click", "[data-tk-xuat]", xuatTK)
            .on("change", "[data-tk-ve]", function () { tk[this.getAttribute("data-tk-ve")] = this.value; veLai(); })
            .on("input", "[data-tk-tim]", function () { var v = this.value; clearTimeout(tk.hen); tk.hen = setTimeout(function () { tk.tim = $.trim(v); veLai(); }, 250); })
            .on("click", "[data-tk-lech]", function () { tk.lech = !tk.lech; $(this).toggleClass("on", tk.lech).attr("aria-pressed", tk.lech); veLai(); })
            .on("click", "[data-tq-da]", function () { $n.find("[data-tk-loc='da']").val(this.getAttribute("data-tq-da")); napTK(); var t = $n.offset(); if (t) w.scrollTo({ top: Math.max(0, t.top - 80), behavior: "smooth" }); });
        var dien = function (L) {
            $n.find("[data-tk-loc='da']").append((L || []).map(function (x) { return "<option value='" + E(String(x.Id).toLowerCase()) + "'>" + E((x.MaDuAn ? x.MaDuAn + " · " : "") + (x.TenDuAn || "")) + "</option>"; }).join(""));
            if (tk.cho) { $n.find("[data-tk-loc='da']").val(tk.cho); tk.cho = null; } napTK();
        };
        if (bc.da.length) dien(bc.da); else goi({ lenh: "baocao", tuNgay: "1900-01-01", denNgay: "1900-01-02" }).done(function (r) { bc.da = (r && r.IsSuccess && (r.Data || [])[1]) || []; dien(bc.da); }).fail(function () { dien([]); });
    }

    /* ---------------- hiển thị theo tab ---------------- */
    function hien(tab, sub) {
        css();
        if (sub) bc.sub = sub;
        var $g = $("#bcbcGat");
        $("#bcbcWrap").toggle(tab === "baocao"); $("#bctkTk").toggle(tab === "thongke");
        if (tab === "baocao") {
            $g.find("button").each(function () { var on = this.getAttribute("data-bd-sub") === bc.sub; $(this).toggleClass("on", on).attr("aria-pressed", on); });
            // 13/12/2026 (hình tab Báo cáo): bỏ nút gạt — mở thẳng Danh sách; «＋ Tạo báo cáo» mở mẫu Tạo báo cáo, có thanh quay về + «Lập theo dự án»
            $g.hide();
            var $v = $("#bcbcVe"); if (!$v.length) $v = $("<div class='bcd-ve' id='bcbcVe' hidden><button type='button' class='btn btn-light border' data-bd-ve><i class='fas fa-arrow-left' aria-hidden='true'></i>Danh sách báo cáo</button>" +
                "<button type='button' class='btn btn-light border' data-bd-lapda><i class='fas fa-pen-square' aria-hidden='true'></i>Lập theo dự án</button></div>").insertAfter($g);
            $v.prop("hidden", bc.sub === "ds"); $v.find("[data-bd-lapda]").prop("hidden", bc.sub !== "tao");
            $("#bcbcDs").toggle(bc.sub === "ds"); $("#bctkBaoCao").toggle(bc.sub === "duan");
            // 11/12/2026 khuya: «Tạo báo cáo» = mẫu Báo cáo nhanh (sb-baocao-nhanh.js), dựng lần đầu khi mở
            $("#bcbcTao").toggle(bc.sub === "tao");
            if (bc.sub === "tao" && w.SBBaoCaoNhanh && !$("#bcbcTao").data("da")) { $("#bcbcTao").data("da", 1); w.SBBaoCaoNhanh.ve("#bcbcTao", {}); }
            if (bc.sub === "ds") khoiBC();
        } else $("#bctkBaoCao").hide();
        if (tab === "thongke") khoiTK();
    }
    function moThongKe(id) { tk.cho = id; if ($("#bctkTk").data("da")) { $("#bctkTk [data-tk-loc='da']").val(id); napTK(); } }
    $(function () {
        $(document).on("click", "#bcbcGat button", function () { hien("baocao", this.getAttribute("data-bd-sub")); })
            .on("click", "#bcbcVe [data-bd-ve]", function () { hien("baocao", "ds"); })
            .on("click", "#bcbcVe [data-bd-lapda]", function () { chonDuAnHop("Lập báo cáo theo dự án — chọn dự án", moLap); });
    });
    w.SBBaoCaoDS = { hien: hien, moLap: moLap, moThongKe: moThongKe };
})(window, window.jQuery);
