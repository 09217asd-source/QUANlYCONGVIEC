/* =====================================================================================================
   sb-kh-thu.js — THU DỰ ÁN trong kế hoạch chi phí (06/12/2026)
   Chủ dự án: «Cập nhật thêm quản lý thu dự án và đưa vào kế hoạch luôn». Đặc tả «Nghiep vu cap nhat.md» mục 5.1.
   - Kế hoạch thu theo đợt (tạm ứng HĐ / thanh toán theo nghiệm thu / phụ lục tăng KL / quyết toán): số tiền (theo % giá trị HĐ
     hoặc phụ lục), ngày dự kiến, điều kiện → đợt thanh toán HĐ sẵn có (DUAN_QUANLYDUAN_DOTTHANHTOAN, một nguồn với QLDA 360,
     Điều hành tài chính, Theo dõi thu).
   - Thực thu = phiếu thu dự án + đợt đánh dấu đã về; gắn phiếu thu vào đợt = thu trước HĐ + cấn trừ (KT_HOPDONG_THUTRUOC sẵn có).
   - Hai luồng trạng thái mỗi đợt: tiền đã về chưa · hồ sơ/bản lưu đã thu hồi chưa (TC_THU_THEODOI) → «Cần làm gì?».
   - Kế hoạch thu ↔ thực thu ↔ còn phải thu, dòng tiền thu − chi theo tháng, lãi dự kiến = kế hoạch thu − kế hoạch chi.
   Gắn tự động: (1) /ChiPhiDuAn/IndexNew (bàn sb-cp-ban.js) — khối «Thu dự án» trong chi tiết dự án + thẻ số + dòng danh sách;
                (2) popup Lập/Sửa kế hoạch chi phí (Views/DuAn/KeHoachChiPhi/PopupDetailNew.cshtml) — thẻ «Kế hoạch thu» cuối popup.
   API: /ChiPhiDuAn/LaiLoApi/khcp-thu-* → BE chiphiduan/khcp-thu-* → sp_DUAN_KHCP_Thu (DOCUMENTS/TaiChinh/khcp_thu_06-12.sql).
   Không sửa sb-cp-ban.js: đọc DOM của bàn + bắt kết quả khcp-nguon (ajaxSuccess) để lấy chi theo tháng.
   ===================================================================================================== */
(function ($) {
    if (window.SBKhThu) { setTimeout(function () { window.SBKhThu.ganPopup(); }, 350); return; }   // popup nạp lại (partial) → gắn lại thẻ
    var API = "/ChiPhiDuAn/LaiLoApi/", RONG = "00000000-0000-0000-0000-000000000000";
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function so(v) { var n = typeof v === "number" ? v : parseFloat(String(v == null ? "" : v).replace(/[^\d.-]/g, "")); return isNaN(n) ? 0 : n; }
    function tien(v) { return v == null || v === "" ? "—" : Math.round(+v).toLocaleString("vi-VN"); }
    function gon(v) {
        if (v == null || v === "") return "—";
        var n = +v, a = Math.abs(n);
        if (a >= 1e9) return (n / 1e9).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " tỷ";
        if (a >= 1e6) return (n / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " tr";
        return Math.round(n).toLocaleString("vi-VN");
    }
    function ngay(v) { if (!v) return ""; var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(v); return m ? m[3] + "/" + m[2] + "/" + m[1] : ""; }
    function iso(v) { if (!v) return ""; var m = /^(\d{4}-\d{2}-\d{2})/.exec(v); return m ? m[1] : ""; }
    function homNay() { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function goi(ten, data) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(data || {}), dataType: "json", global: false })
            .then(function (r) { if (r && r.Success) return r.Result; return $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise(); },
                function () { return $.Deferred().reject("Lỗi kết nối máy chủ.").promise(); });
    }
    function bao(ok, msg) {
        if (ok && window.showSuccessNotify) return showSuccessNotify(msg);
        if (!ok && window.showErrorNotify) return showErrorNotify(msg);
        (ok ? console.log : alert)(msg);
    }

    var LOAI = { 1: ["Tạm ứng", "hand-holding-usd"], 2: ["Thanh toán theo nghiệm thu", "clipboard-check"], 3: ["Phụ lục tăng KL", "file-medical"], 4: ["Quyết toán / bảo hành", "file-invoice-dollar"], 9: ["Khác", "circle"] };
    var TIEN = { DATHU: ["Đã về", "ok"], MOTPHAN: ["Về một phần", "warn"], QUAHAN: ["Quá hạn", "bad"], DENHAN: ["Đến hạn", "warn"], CHUA: ["Chưa đến hạn", "mute"] };
    var HOSO = { CHUAGUI: ["Chưa gửi", "mute"], CHOTHUHOI: ["Chờ thu hồi bản lưu", "warn"], DATHUHOI: ["Đã thu hồi", "ok"], KHONGCAN: ["Không cần bản lưu", "ok"] };
    var TRUONG = { TenDot: "Tên đợt", SoDot: "Số đợt", LoaiDot: "Loại", HopDongId: "Hợp đồng", PhuLucId: "Phụ lục", MocDieuKien: "Điều kiện", TyLePhanTram: "Tỷ lệ %",
        SoTien: "Số tiền", NgayDuKien: "Ngày dự kiến", NgayNghiemThu: "Ngày nghiệm thu", NgayXuatHoaDon: "Ngày xuất HĐ", SoHoaDon: "Số hoá đơn", NgayThucTe: "Ngày tiền về",
        DaThanhToan: "Đã thu", GhiChu: "Ghi chú", _THEM: "Thêm đợt", _XOA: "Xoá đợt", _KHOIPHUC: "Khôi phục" };
    /* mẫu lập nhanh — % theo giá trị HĐ (phụ lục: theo giá trị phụ lục) */
    var MAU = [
        { ten: "Tạm ứng 30% · thanh toán 70% khi nghiệm thu", dot: [[1, "Tạm ứng hợp đồng", 30, "Sau khi ký hợp đồng + bảo lãnh tạm ứng", 7], [2, "Thanh toán khi nghiệm thu, bàn giao", 70, "Biên bản nghiệm thu + hoá đơn", 90]] },
        { ten: "Tạm ứng 30% · GĐ1 40% · quyết toán 30%", dot: [[1, "Tạm ứng hợp đồng", 30, "Sau khi ký hợp đồng", 7], [2, "Thanh toán giai đoạn 1", 40, "Nghiệm thu giai đoạn 1 + hoá đơn", 60], [4, "Quyết toán hợp đồng", 30, "Biên bản quyết toán + hồ sơ hoàn công", 120]] },
        { ten: "Thanh toán theo nghiệm thu 50% · 70% · 100%", dot: [[2, "Nghiệm thu đợt 1 (lũy kế 50%)", 50, "Nghiệm thu 50% khối lượng + hoá đơn", 45], [2, "Nghiệm thu đợt 2 (lũy kế 70%)", 20, "Nghiệm thu 70% khối lượng + hoá đơn", 75], [4, "Nghiệm thu hoàn thành (100%)", 30, "Nghiệm thu hoàn thành + quyết toán", 120]] },
        { ten: "Thanh toán 100% một lần khi nghiệm thu", dot: [[2, "Thanh toán khi nghiệm thu", 100, "Biên bản nghiệm thu + hoá đơn", 60]] },
        { ten: "Phụ lục tăng khối lượng: tạm ứng bổ sung 30% · thanh toán 70%", phuLuc: true, dot: [[3, "Tạm ứng bổ sung theo phụ lục", 30, "Sau khi ký phụ lục", 7], [3, "Thanh toán khối lượng phụ lục", 70, "Nghiệm thu khối lượng phụ lục + hoá đơn", 60]] }
    ];

    var daCss = false;
    function css() {
        if (daCss) return; daCss = true;
        var c = [
            ".sbthu{display:flex;flex-direction:column;gap:10px;font-size:14px;color:var(--text-color,#3f4a5c)}",
            ".sbthu-dau{display:flex;align-items:center;gap:8px;flex-wrap:wrap}",
            ".sbthu-dau h3{font-size:15px;font-weight:700;color:var(--primary-color,#4b69bd);margin:0;display:flex;align-items:center;gap:8px;flex:1 1 auto;min-width:0}",
            ".sbthu-dau h3 small{font-weight:400;color:var(--font-color,#6b768a);font-size:12.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;min-width:0}",
            ".sbthu-lenh{display:flex;gap:8px;flex-wrap:wrap}",
            ".sbthu-nut{display:inline-flex;align-items:center;justify-content:center;gap:8px;min-height:41px;min-width:max-content;padding:0 14px;border-radius:8px;border:1px solid var(--border-color,#dfe5ee);background:var(--color-white,#fff);color:var(--primary-color,#4b69bd);font-weight:600;font-size:13.5px;white-space:nowrap;cursor:pointer}",
            ".sbthu-nut:hover{border-color:var(--primary-color,#4b69bd)}.sbthu-nut.chiico{width:41px;padding:0}.sbthu-nut[disabled]{opacity:.55;cursor:default}",
            ".sbthu-nut.chinh{background:var(--primary-color,#4b69bd);border-color:var(--primary-color,#4b69bd);color:#fff}",
            ".sbthu-nut.nho{min-height:34px;padding:0 10px;font-size:12.5px}.sbthu-nut.nho.chiico{width:34px;padding:0}",
            ".sbthu-nut.xoa{color:var(--color-danger-text, #c0392b)}",
            ".sbthu-so{display:grid;grid-template-columns:repeat(auto-fit,minmax(104px,1fr));gap:8px}",
            ".sbthu-o{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:9px 12px;display:flex;flex-direction:column;gap:2px;min-width:0}",
            ".sbthu-o span{font-size:12.5px;color:var(--font-color,#6b768a);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".sbthu-o b{font-size:17px;font-weight:700;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".sbthu-o small{font-size:12px;color:var(--font-color,#6b768a);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".sbthu-o.ok b{color:var(--color-success-text, #1e8e5a)}.sbthu-o.bad b{color:var(--color-danger-text, #c0392b)}.sbthu-o.warn b{color:var(--color-warning-text, #b9770e)}",
            ".sbthu-thanh{position:relative;height:10px;border-radius:6px;background:var(--bg-color,#eef1f6);overflow:hidden}",
            ".sbthu-thanh i{position:absolute;left:0;top:0;bottom:0;background:var(--success-color, #2ea66f);border-radius:6px}",
            ".sbthu-canh{display:flex;flex-wrap:wrap;gap:6px}",
            ".sbthu-chip{display:inline-flex;align-items:center;gap:6px;min-height:30px;padding:0 10px;border-radius:15px;font-size:12.5px;font-weight:600;background:var(--bg-color,#f3f6fa);color:var(--font-color,#5b6678);border:0;cursor:default}",
            "button.sbthu-chip{cursor:pointer}",
            ".sbthu-chip.bad{background:#fdecea;color:var(--color-danger-text, #c0392b)}.sbthu-chip.warn{background:var(--warning-bg, #fff4e0);color:var(--color-warning-text, #a5610a)}.sbthu-chip.ok{background:#e7f6ee;color:var(--color-success-text, #1e8e5a)}",
            ".sbthu-tt{display:inline-flex;align-items:center;gap:5px;padding:2px 8px;border-radius:10px;font-size:12px;font-weight:600;white-space:nowrap;background:var(--bg-color,#f3f6fa);color:var(--font-color,#5b6678)}",
            ".sbthu-tt.ok{background:#e7f6ee;color:var(--color-success-text, #1e8e5a)}.sbthu-tt.bad{background:#fdecea;color:var(--color-danger-text, #c0392b)}.sbthu-tt.warn{background:var(--warning-bg, #fff4e0);color:var(--color-warning-text, #a5610a)}",
            ".sbthu-cuon{overflow-x:auto;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff)}",
            /* 07/12: trong thẻ mục màn Chi phí dự án — bỏ thẻ lồng: ô số thành dải ngăn vạch mảnh, bảng không khung riêng */
            ".cpb-muc.sbthu .sbthu-so{gap:0;overflow:hidden}.cpb-muc.sbthu .sbthu-o{background:transparent;border:0;border-radius:0;box-shadow:-1px 0 0 var(--border-color,#e2e7ee),0 -1px 0 var(--border-color,#e2e7ee);padding:6px 12px}.cpb-muc.sbthu .sbthu-cuon{border:0;border-radius:0;background:transparent}",
            ".sbthu-bang{width:100%;border-collapse:collapse;font-size:13px}",
            ".sbthu-bang th{position:sticky;top:0;background:var(--bg-color,#f6f8fb);font-weight:600;color:var(--font-color,#5b6678);text-align:left;padding:8px 10px;white-space:nowrap;border-bottom:1px solid var(--border-color,#e2e7ee)}",
            ".sbthu-bang td{padding:8px 10px;border-bottom:1px solid var(--border-color,#eef1f6);vertical-align:top}",
            ".sbthu-bang tr:last-child td{border-bottom:0}",
            ".sbthu-bang .so{text-align:right;white-space:nowrap}.sbthu-bang .am{color:var(--color-danger-text, #c0392b)}.sbthu-bang .duong{color:var(--color-success-text, #1e8e5a)}",
            ".sbthu-bang td small{display:block;color:var(--font-color,#6b768a);font-size:12px}",
            ".sbthu-bang tfoot td{font-weight:700;background:var(--bg-color,#f6f8fb)}",
            ".sbthu-can{font-weight:600}.sbthu-can.bad{color:var(--color-danger-text, #c0392b)}.sbthu-can.warn{color:var(--color-warning-text, #a5610a)}.sbthu-can.ok{color:var(--color-success-text, #1e8e5a)}.sbthu-can.mute{color:var(--font-color,#6b768a)}",
            ".sbthu-tn{display:flex;gap:6px;justify-content:flex-end;flex-wrap:nowrap}",
            ".sbthu-trong{display:flex;align-items:center;justify-content:center;gap:8px;min-height:90px;color:var(--font-color,#6b768a);text-align:center;padding:12px}",
            ".sbthu details>summary{cursor:pointer;font-weight:600;color:var(--primary-color,#4b69bd);min-height:34px;display:flex;align-items:center;gap:8px}",
            ".sbthu-ghi{font-size:12px;color:var(--font-color,#6b768a);margin:0}",
            /* cửa sổ nổi */
            ".sbthu-nen{position:fixed;inset:0;background:rgba(20,30,50,.45);z-index:20050;display:flex;align-items:center;justify-content:center;padding:16px}",
            ".sbthu-hop{background:var(--color-white,#fff);border-radius:10px;box-shadow:0 12px 40px rgba(0,0,0,.25);width:min(620px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column}",
            ".sbthu-hop.rong{width:min(860px,100%)}",
            ".sbthu-nhung{margin:8px 0 12px}.cpb-muc .sbthu-nhung{margin:8px -12px 12px}.cpb-muc .sbthu-nhung>.sbthu-hop{border-radius:0;border-right:0}.sbthu-nhung>.sbthu-hop,.sbthu-nhung>.sbthu-hop.rong{width:100%;max-height:none;height:auto;box-shadow:none;border:1px solid var(--primary-color,#4b69bd);border-left-width:3px}",
            ".sbthu-nhung>.sbthu-hop>.than{overflow:visible}.sbthu-nhung>.sbthu-hop>header{background:var(--primary-color-light,#f3f6fc)}",
            ".sbthu-hop>header{display:flex;align-items:center;gap:10px;padding:12px 16px;border-bottom:1px solid var(--border-color,#e2e7ee)}",
            ".sbthu-hop>header h4{margin:0;font-size:16px;font-weight:700;color:var(--primary-color,#4b69bd);flex:1;min-width:0}",
            ".sbthu-hop>.than{padding:14px 16px;overflow:auto;flex:1 1 auto;display:flex;flex-direction:column;gap:10px}",
            ".sbthu-hop>footer{display:flex;gap:8px;justify-content:flex-end;padding:10px 16px;border-top:1px solid var(--border-color,#e2e7ee)}",
            ".sbthu-luoi{display:grid;grid-template-columns:1fr 1fr;gap:10px 12px}",
            ".sbthu-luoi .rong2{grid-column:1/-1}",
            ".sbthu-luoi label{display:flex;flex-direction:column;gap:4px;font-size:12.5px;font-weight:600;color:var(--font-color,#5b6678);margin:0;min-width:0}",
            ".sbthu-luoi input,.sbthu-luoi select,.sbthu-luoi textarea{min-height:41px;border:1px solid var(--border-color,#dfe5ee);border-radius:8px;padding:6px 10px;font-size:14px;font-weight:400;color:var(--text-color,#3f4a5c);background:var(--color-white,#fff);width:100%}",
            ".sbthu-luoi .k-widget.sb-ngayvi-w{width:100% !important;max-width:100%}",
            ".sbthu-luoi textarea{min-height:64px}",
            ".sbthu-radio{display:flex;gap:8px;flex-wrap:wrap}.sbthu-radio label{flex-direction:row;align-items:center;gap:6px;min-height:41px;padding:0 12px;border:1px solid var(--border-color,#dfe5ee);border-radius:8px;cursor:pointer;font-weight:600}",
            ".sbthu-radio input{width:auto;min-height:0}",
            ".sbthu-mau{display:flex;flex-direction:column;gap:6px}.sbthu-mau label{flex-direction:row;align-items:center;gap:8px;min-height:41px;padding:0 12px;border:1px solid var(--border-color,#dfe5ee);border-radius:8px;cursor:pointer}",
            ".sbthu-mau input{width:auto;min-height:0}.sbthu-hop .sbthu-mau label{display:flex!important;padding:8px 12px;line-height:1.35;margin:0}.sbthu-hop .sbthu-mau input[type=radio]{flex:0 0 auto;margin:0}.sbthu-hop .sbthu-mau label{flex-wrap:wrap;column-gap:8px;row-gap:0}.sbthu-hop .sbthu-mau label>span{flex:1 1 0;min-width:0}.sbthu-hop .sbthu-mau label>small{flex:1 1 100%;padding-left:21px}",
            ".sbthu-bang input{min-height:36px;border:1px solid var(--border-color,#dfe5ee);border-radius:8px;padding:4px 8px;width:100%;min-width:90px}",
            /* khối trên bàn Chi phí dự án */
            ".cpb-thu{display:flex;flex-direction:column;gap:10px}",
            ".cpb-d .sbthu-ds{display:flex;gap:6px;align-items:center;font-size:12px;color:var(--font-color,#6b768a);margin-top:4px;flex-wrap:wrap}",
            /* popup kế hoạch */
            "#boxKeHoachThu .card-body{padding:12px}",
            ".sbthu-vuot{color:var(--color-danger-text,#c0392b);font-size:13px;line-height:1.4}",
            /* bảng đợt → thẻ khi khung hẹp (< 720px, mọi màn) */
            ".sbthu-bang.the thead{display:none}.sbthu-bang.the,.sbthu-bang.the tbody,.sbthu-bang.the tr,.sbthu-bang.the td{display:block;width:100%}",
            ".sbthu-bang.the tr{border-bottom:1px solid var(--border-color,#e2e7ee);padding:8px 2px;display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));column-gap:14px}",
            ".sbthu-bang.the td.dot,.sbthu-bang.the td.sbthu-tn-o,.sbthu-bang.the td.can{grid-column:1/-1}",
            ".sbthu-bang.the td{border:0;padding:3px 10px;display:flex;justify-content:space-between;gap:10px;text-align:right}",
            ".sbthu-bang.the td::before{content:attr(data-nhan);font-weight:600;color:var(--font-color,#6b768a);text-align:left;flex:0 0 auto}",
            ".sbthu-bang.the td.dot{display:block;text-align:left}.sbthu-bang.the td.dot::before{content:none}",
            ".sbthu-bang.the td.sbthu-tn-o{justify-content:flex-end}.sbthu-bang.the td.sbthu-tn-o::before{content:none}",
            ".sbthu-bang.the .sbthu-nut.nho{min-height:40px}.sbthu-bang.the .sbthu-nut.nho.chiico{width:40px}",
            ".sbthu-bang.the .sbthu-tn{flex-wrap:wrap;gap:8px;width:100%}.sbthu-bang.the .sbthu-tn>.sbthu-nut.nho.chiico{flex:1 1 0;width:auto}.sbthu-bang.the .sbthu-tn>.sbthu-nut:not(.chiico){flex:1 0 100%}",
            ".sbthu-bang.the tfoot,.sbthu-bang.the tfoot tr{display:block;width:100%}.sbthu-bang.the tfoot td:empty{display:none}",
            "@media (max-width:767.98px){",
            ".sbthu-nen{padding:0;align-items:stretch}.sbthu-hop,.sbthu-hop.rong{width:100%;max-height:none;height:100%;border-radius:0}",
            ".sbthu-hop>footer{position:sticky;bottom:0;background:var(--color-white,#fff)}.sbthu-hop>footer .sbthu-nut{flex:1 1 0}",
            ".sbthu-nhung>.sbthu-hop,.sbthu-nhung>.sbthu-hop.rong{height:auto;border-radius:var(--sb-bo-khung,10px)}.sbthu-nhung>.sbthu-hop>footer{position:static}",
            ".sbthu-luoi{grid-template-columns:1fr}",
            ".sbthu-dau h3{flex-basis:100%}.sbthu-lenh{width:100%}.sbthu-lenh .sbthu-nut{flex:1 1 auto}.sbthu-lenh{flex-wrap:nowrap}.sbthu-lenh .sbthu-nut:not(.chiico){padding:0 10px;min-width:max-content}.sbthu-lenh .sbthu-nut.chiico{flex:0 0 41px}.cpb-muc .sbthu-nhung{margin:8px -10px 10px}.cpb-muc .sbthu-nhung>.sbthu-hop{border-radius:0;border-right:0}",
            ".sbthu-so{grid-template-columns:1fr 1fr}",
            "}"
        ];
        $("<style id='sbthu-css'>").text(c.join("\n")).appendTo("head");
    }

    /* ---------- cửa sổ nổi (✕, Esc, bấm nền) ---------- */
    /* 07/12/2026 (chủ dự án «tự động nhúng các nút»): có $cho (khối Thu dự án) → hộp hiện NHÚNG ngay dưới đầu khối (không phủ nền / cửa sổ),
       một hộp một lúc, ✕ / Đóng / Esc (chỉ đóng hộp, không đóng khung kế hoạch); khối vẽ lại vẫn giữ hộp. Xác nhận (xacNhan) vẫn là hộp nhỏ. */
    function chenNhung($cho, $n) { var $d = $cho.children(".sbthu-dau").first(); if ($d.length) $n.insertAfter($d); else $n.prependTo($cho); }
    function hop(tieuDe, noiDung, nut, rong, $cho) {
        css();
        var nhung = $cho && $cho.length && document.contains($cho[0]);
        if (nhung) { var cu = $cho.data("sbthuP"); if (cu && cu.dong) cu.dong(); }
        var $n = $(nhung ? "<div class='sbthu-nhung' role='region' aria-label='" + E(tieuDe) + "'>" : "<div class='sbthu-nen' role='dialog' aria-modal='true'>").html(
            "<div class='sbthu-hop" + (rong ? " rong" : "") + "'><header><h4>" + E(tieuDe) + "</h4>" +
            "<button type='button' class='sbthu-nut chiico sbthu-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times'></i></button></header>" +
            "<div class='than'></div><footer></footer></div>");
        if (nhung) { chenNhung($cho, $n); $cho.data("sbthuP", $n); setTimeout(function () { try { $n[0].scrollIntoView({ block: "nearest", behavior: "smooth" }); } catch (e) { } }, 30); }
        else $n.appendTo("body");
        $n.find(".than").append(noiDung);
        var $f = $n.find("footer");
        (nut || []).forEach(function (b) { $("<button type='button' class='sbthu-nut" + (b.chinh ? " chinh" : "") + "'>").html((b.icon ? "<i class='fas fa-" + b.icon + "'></i>" : "") + E(b.ten)).on("click", function () { b.bam($n, $(this)); }).appendTo($f); });
        if (!(nut || []).length) $f.remove();
        function escN(e) {
            if (e.key !== "Escape" || !document.contains($n[0]) || $(".sbthu-nen,.k-window:visible,.swal2-container,.k-animation-container:visible>.k-popup:visible").length) return;
            e.stopPropagation(); e.preventDefault(); dong();
        }
        function dong() {
            $n.daDong = true; $n.remove(); $(document).off("keydown.sbthu");
            if (nhung) { window.removeEventListener("keydown", escN, true); if ($cho.data("sbthuP") === $n) $cho.removeData("sbthuP"); }
        }
        $n.on("click", function (e) { if (!nhung && e.target === this) dong(); }).on("click", ".sbthu-dong", dong);
        if (nhung) window.addEventListener("keydown", escN, true);
        else $(document).off("keydown.sbthu").on("keydown.sbthu", function (e) { if (e.key === "Escape") dong(); });
        $n.dong = dong;
        setTimeout(function () { $n.find("input:visible,select:visible").first().trigger("focus"); }, 30);
        return $n;
    }
    function xacNhan(cau, ok) {
        hop("Xác nhận", $("<p style='margin:0'>").text(cau), [{ ten: "Huỷ", bam: function ($n) { $n.dong(); } }, { ten: "Đồng ý", chinh: true, icon: "check", bam: function ($n) { $n.dong(); ok(); } }]);
    }

    /* =====================================================================================================
       KHỐI THU MỘT DỰ ÁN
       o.chiThang(): [{Nam,Thang,Chi}] (bàn chi phí) · o.keHoachChi(): số (popup — kế hoạch chi đang lập) · o.gon: bỏ bảng thực thu chi tiết
       ===================================================================================================== */
    function khoi(host, duAnId, o) {
        css(); o = o || {};
        var $h = $(host).addClass("sbthu"), st = { d: null };
        var hopK = function (t, n, b, rg) { return hop(t, n, b, rg, $h); };   // 07/12: hộp của khối nhúng trong khối
        function tai() {
            if (!duAnId || duAnId === RONG) { $h.html("<div class='sbthu-trong'><i class='fas fa-info-circle'></i>Chọn dự án để lập kế hoạch thu.</div>"); return; }
            if (!$h.children().length) $h.html("<div class='sbthu-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            goi("khcp-thu-duan", { DuAnId: duAnId }).done(function (d) { st.d = d || {}; ve(); })
                .fail(function (m) { $h.html("<div class='sbthu-trong'>" + E(m) + "</div>"); });
        }
        function khChi() { var v = o.keHoachChi ? o.keHoachChi() : null; return v == null ? so((st.d.Tong || {}).KeHoachChi) : v; }
        function ve() {
            var t = st.d.Tong || {}, dot = st.d.Dot || [], gt = so(t.GiaTriSauPhuLuc), kh = so(t.KeHoachThu), da = so(t.DaThu), con = so(t.ConPhaiThu);
            var chi = khChi(), lai = Math.max(gt, kh) - chi, pt = kh > 0 ? Math.min(100, da / kh * 100) : 0;
            var canh = [];
            if (!dot.length) canh.push(["warn", "info-circle", "Chưa lập kế hoạch thu — bấm «Lập nhanh đợt»", "lap"]);
            // 06/12: kế hoạch thu vượt giá trị HĐ (sau phụ lục) → cảnh báo đỏ, không chặn (linh hoạt nhưng kiểm soát)
            if (gt > 0 && kh > gt) canh.push(["bad", "exclamation-triangle", "Kế hoạch thu vượt giá trị HĐ " + gon(kh - gt) + " (" + gon(kh) + " / " + gon(gt) + ") — kiểm tra lại các đợt hoặc bổ sung phụ lục", ""]);
            if (so(t.ChuaChiaDot) > 0 && dot.length) canh.push(["warn", "puzzle-piece", "Còn " + gon(t.ChuaChiaDot) + " giá trị HĐ chưa chia đợt", "them"]);
            if (+t.SoQuaHan) canh.push(["bad", "exclamation-triangle", t.SoQuaHan + " đợt quá hạn chưa thu", ""]);
            if (+t.SoCanhBaoHoSo) canh.push(["warn", "folder-open", t.SoCanhBaoHoSo + " đợt đã thu tiền, chưa thu hồi hồ sơ gốc", ""]);
            if (so(t.ThuChuaGanDot) > 0) canh.push(["", "link", gon(t.ThuChuaGanDot) + " phiếu thu chưa gắn đợt", ""]);
            if (so(t.SoDuThuTruoc) > 0) canh.push(["", "wallet", "Số dư thu trước chưa cấn trừ " + gon(t.SoDuThuTruoc), ""]);
            if (gt <= 0 && dot.length === 0) canh.push(["", "file-contract", "Dự án chưa có giá trị hợp đồng — nhập số tiền từng đợt", ""]);
            var $p = $h.data("sbthuP"); if ($p) $p.detach();   // giữ hộp nhúng đang mở khi vẽ lại
            $h.html(
                "<div class='sbthu-dau'><h3><i class='fas fa-hand-holding-usd'></i>Thu dự án<small>kế hoạch ↔ thực thu ↔ hồ sơ</small></h3><div class='sbthu-lenh'>" +
                "<button type='button' class='sbthu-nut chinh' data-l='them'><i class='fas fa-plus'></i>Thêm đợt</button>" +
                "<button type='button' class='sbthu-nut' data-l='lap' title='Tạo các đợt theo mẫu (tạm ứng / nghiệm thu / phụ lục)'><i class='fas fa-bolt'></i>Lập nhanh đợt</button>" +
                "<button type='button' class='sbthu-nut chiico' data-l='ls' title='Lịch sử sửa đợt thu · phục hồi' aria-label='Lịch sử'><i class='fas fa-history'></i></button>" +
                "<button type='button' class='sbthu-nut chiico' data-l='tai' title='Tải lại' aria-label='Tải lại'><i class='fas fa-sync-alt'></i></button></div></div>" +
                "<div class='sbthu-so'>" + [
                    ["Giá trị HĐ", gon(gt), so(t.PhuLucTang) ? "gồm phụ lục " + gon(t.PhuLucTang) : (so(t.TongHopDong) ? "" : "theo dự án"), ""],
                    ["Kế hoạch thu", gon(kh), dot.length + " đợt", ""],
                    ["Đã thu", gon(da), kh ? pt.toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "% kế hoạch" : "", "ok"],
                    ["Còn phải thu", gon(con), +t.SoQuaHan ? t.SoQuaHan + " đợt quá hạn" : "", +t.SoQuaHan ? "bad" : (con > 0 ? "warn" : "")],
                    ["Kế hoạch chi", gon(chi), o.keHoachChi ? "đang lập" : "", ""],
                    ["Lãi dự kiến", gon(lai), (Math.max(gt, kh) > 0 ? (lai / Math.max(gt, kh) * 100).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "% doanh thu" : ""), lai < 0 ? "bad" : "ok"]
                ].map(function (x) { return "<div class='sbthu-o " + x[3] + "'><span>" + x[0] + "</span><b>" + E(x[1]) + "</b><small>" + E(x[2] || " ") + "</small></div>"; }).join("") + "</div>" +
                (kh ? "<div class='sbthu-thanh' title='Đã thu " + pt.toFixed(1) + "% kế hoạch thu'><i style='width:" + pt.toFixed(2) + "%'></i></div>" : "") +
                (canh.length ? "<div class='sbthu-canh'>" + canh.map(function (c) { return (c[3] ? "<button type='button' data-l='" + c[3] + "'" : "<span") + " class='sbthu-chip " + c[0] + "'><i class='fas fa-" + c[1] + "'></i>" + E(c[2]) + (c[3] ? "</button>" : "</span>"); }).join("") + "</div>" : "") +
                veDot(dot) + veThang() + (o.gon ? "" : veThucThu()) +
                "<p class='sbthu-ghi'><i class='fas fa-info-circle'></i> Đợt thu dùng chung với Hợp đồng dự án, Điều hành tài chính và Theo dõi thu (một nguồn). Thực thu = phiếu thu của dự án + đợt đánh dấu đã về chưa có phiếu thu. Lãi dự kiến = MAX(giá trị HĐ, kế hoạch thu) − kế hoạch chi.</p>");
            if ($p && !$p.daDong) chenNhung($h, $p);
            $h.find(".sbthu-bang.dot").toggleClass("the", $h.width() < 720);
            if (o.khiDoi) o.khiDoi(st.d);
        }
        function veDot(dot) {
            if (!dot.length) return "<div class='sbthu-cuon'><div class='sbthu-trong'><i class='fas fa-calendar-plus'></i>Chưa có đợt thu nào. Lập theo mẫu: tạm ứng HĐ, thanh toán theo nghiệm thu, phụ lục tăng khối lượng.</div></div>";
            var tong = 0, daThu = 0;
            return "<div class='sbthu-cuon'><table class='sbthu-bang dot'><thead><tr><th>Đợt thu</th><th class='so'>Số tiền</th><th>Dự kiến</th><th>Tiền về</th><th>Hồ sơ</th><th>Cần làm gì?</th><th></th></tr></thead><tbody>" +
                dot.map(function (r) {
                    tong += so(r.SoTien); daThu += so(r.DaThu);
                    var l = LOAI[r.LoaiDot] || null, tt = TIEN[r.TrangThaiTien] || ["", "mute"], hs = HOSO[r.TrangThaiHoSo] || ["", "mute"];
                    var chuaVe = r.TrangThaiTien !== "DATHU";
                    return "<tr data-id='" + E(r.Id) + "'>" +
                        "<td class='dot'><b>Đợt " + E(r.SoDot || "") + " · " + E(r.TenDot || "") + "</b>" +
                        "<small>" + (l ? "<i class='fas fa-" + l[1] + "'></i> " + E(l[0]) : "") + (r.MocDieuKien ? (l ? " · " : "") + E(r.MocDieuKien) : "") + "</small></td>" +
                        "<td class='so' data-nhan='Số tiền'><span>" + tien(r.SoTien) + (r.TyLePhanTram ? "<small>" + (+r.TyLePhanTram).toLocaleString("vi-VN") + "%</small>" : "") + "</span></td>" +
                        "<td data-nhan='Dự kiến'><span>" + (ngay(r.NgayDuKien) || "—") + (r.TreNgay ? "<small class='am'>trễ " + r.TreNgay + " ngày</small>" : "") + "</span></td>" +
                        "<td data-nhan='Tiền về'><span><span class='sbthu-tt " + tt[1] + "'>" + E(tt[0]) + "</span>" +
                        (so(r.DaThu) > 0 ? "<small>" + (r.TrangThaiTien === "MOTPHAN" ? tien(r.DaThu) + " · " : "") + (ngay(r.NgayTienVe) || "") + (r.SoPhieu ? " · phiếu thu" : "") + "</small>" : "") + "</span></td>" +
                        "<td data-nhan='Hồ sơ'><span><span class='sbthu-tt " + hs[1] + "'>" + E(hs[0]) + "</span>" +
                        "<small>" + [r.NgayGuiHoSo ? "gửi " + ngay(r.NgayGuiHoSo) : "", r.NgayXuatHD ? "HĐ " + ngay(r.NgayXuatHD) : "", +r.SoTep ? "📎 " + r.SoTep + " tệp" : ""].filter(Boolean).join(" · ") + "</small></span></td>" +
                        "<td class='can' data-nhan='Cần làm gì?'><span class='sbthu-can " + E(r.MucDo || "mute") + "'>" + E(r.CanLam || "") + "</span></td>" +
                        "<td class='sbthu-tn-o'><div class='sbthu-tn'>" +
                        (chuaVe ? "<button type='button' class='sbthu-nut nho' data-l='ve' title='Đánh dấu tiền đã về tài khoản'><i class='fas fa-check'></i>Đã về</button>" +
                                  "<button type='button' class='sbthu-nut nho chiico' data-l='gan' title='Gắn phiếu thu đã có vào đợt (không nhập lại tiền)' aria-label='Gắn phiếu thu'><i class='fas fa-link'></i></button>" : "") +
                        "<button type='button' class='sbthu-nut nho chiico' data-l='hoso' title='Hồ sơ thanh toán / bản lưu' aria-label='Hồ sơ thanh toán'><i class='fas fa-folder-open'></i></button>" +
                        "<button type='button' class='sbthu-nut nho chiico' data-l='sua' title='Sửa đợt' aria-label='Sửa đợt'><i class='fas fa-pen'></i></button>" +
                        "<button type='button' class='sbthu-nut nho chiico xoa' data-l='xoa' title='Xoá đợt' aria-label='Xoá đợt'><i class='fas fa-trash-alt'></i></button>" +
                        "</div></td></tr>";
                }).join("") + "</tbody><tfoot><tr><td>Tổng " + dot.length + " đợt</td><td class='so' data-nhan='Kế hoạch thu'>" + tien(tong) + "</td><td></td><td data-nhan='Đã thu theo đợt'>" + tien(daThu) + "</td><td></td><td></td><td></td></tr></tfoot></table></div>";
        }
        function veThang() {
            var th = {}, chi = o.chiThang ? (o.chiThang() || []) : null, coChi = !!(chi && chi.length);
            (st.d.Thang || []).forEach(function (r) { var k = r.Nam * 12 + r.Thang; th[k] = th[k] || { k: k, kh: 0, tt: 0, chi: 0 }; th[k].kh += so(r.ThuKeHoach); th[k].tt += so(r.ThucThu); });
            (chi || []).forEach(function (r) { var k = r.Nam * 12 + r.Thang; th[k] = th[k] || { k: k, kh: 0, tt: 0, chi: 0 }; th[k].chi += so(r.Chi); });
            var l = Object.keys(th).map(function (k) { return th[k]; }).sort(function (a, b) { return a.k - b.k; });
            if (!l.length) return "";
            var now = new Date(), kNay = now.getFullYear() * 12 + now.getMonth() + 1;
            l = l.filter(function (x) { return x.k >= kNay - 17; });
            var lk = 0;
            return "<details" + (l.length <= 14 ? " open" : "") + "><summary><i class='fas fa-exchange-alt'></i>Dòng tiền thu − chi theo tháng</summary><div class='sbthu-cuon'><table class='sbthu-bang'><thead><tr><th>Tháng</th><th class='so'>Thu kế hoạch</th><th class='so'>Thực thu</th>" +
                (coChi ? "<th class='so'>Chi</th><th class='so'>Ròng (thu − chi)</th><th class='so'>Lũy kế</th>" : "") + "</tr></thead><tbody>" +
                l.map(function (x) {
                    var rong = x.tt - x.chi; lk += rong;
                    var tl = ("0" + (x.k - Math.floor((x.k - 1) / 12) * 12)).slice(-2) + "/" + Math.floor((x.k - 1) / 12);
                    return "<tr" + (x.k > kNay ? " style='color:var(--font-color,#6b768a)'" : "") + "><td>" + tl + (x.k > kNay ? " <small style='display:inline'>(tới)</small>" : "") + "</td><td class='so'>" + (x.kh ? tien(x.kh) : "") + "</td><td class='so duong'>" + (x.tt ? tien(x.tt) : "") + "</td>" +
                        (coChi ? "<td class='so am'>" + (x.chi ? tien(x.chi) : "") + "</td><td class='so " + (rong < 0 ? "am" : "duong") + "'>" + tien(rong) + "</td><td class='so " + (lk < 0 ? "am" : "") + "'>" + tien(lk) + "</td>" : "") + "</tr>";
                }).join("") + "</tbody></table></div>" + (coChi ? "" : "<p class='sbthu-ghi'>Chi theo tháng xem ở màn Chi phí dự án.</p>") + "</details>";
        }
        function veThucThu() {
            var l = st.d.ThucThu || [];
            return "<details><summary><i class='fas fa-receipt'></i>Thực thu (" + l.length + ")</summary>" + (l.length ? "<div class='sbthu-cuon'><table class='sbthu-bang'><thead><tr><th>Ngày</th><th>Nội dung</th><th class='so'>Số tiền</th><th>Gắn</th></tr></thead><tbody>" +
                l.map(function (r) {
                    return "<tr><td>" + ngay(r.Ngay) + "</td><td>" + (r.SoPhieu ? "<b>" + E(r.SoPhieu) + "</b> · " : "") + E(r.NoiDung || "") + "</td><td class='so duong'>" + tien(r.SoTien) + "</td><td>" +
                        (r.Nguon === "DOT" ? "<span class='sbthu-tt'>đánh dấu theo đợt</span>" : (r.GanHopDong ? "<span class='sbthu-tt ok'>" + E(r.GanHopDong) + "</span>" : "") + (so(r.ChuaGan) > 0 ? " <span class='sbthu-tt warn'>chưa gắn " + gon(r.ChuaGan) + "</span>" : "")) + "</td></tr>";
                }).join("") + "</tbody></table></div>" : "<div class='sbthu-trong'>Chưa có phiếu thu.</div>") + "</details>";
        }

        /* ---------- thao tác ---------- */
        function dotTheoId(id) { return (st.d.Dot || []).filter(function (x) { return x.Id === id; })[0]; }
        function luu(ds, msg, $n) {
            return goi("khcp-thu-luu", { DanhSach: JSON.stringify(ds) }).done(function () { if ($n) $n.dong(); bao(true, msg || "Đã lưu kế hoạch thu."); tai(); })
                .fail(function (m) { bao(false, m); });
        }
        function coSo(hdId, plId) {
            var pl = (st.d.PhuLuc || []).filter(function (x) { return x.Id === plId; })[0];
            if (pl) return so(pl.GiaTriThayDoi);
            var hd = (st.d.HopDong || []).filter(function (x) { return x.Id === hdId; })[0] || (st.d.HopDong || [])[0];
            return hd && so(hd.GiaTriHopDong) ? so(hd.GiaTriHopDong) : so((st.d.Tong || {}).GiaTriHDDuAn);
        }
        function formDot(r) {
            r = r || {}; var moi = !r.Id, hdL = st.d.HopDong || [], plL = st.d.PhuLuc || [];
            var $f = $("<div class='sbthu-luoi'>").html(
                "<label class='rong2'>Tên đợt *<input name='TenDot' maxlength='300' value='" + E(r.TenDot || "") + "' placeholder='VD: Tạm ứng hợp đồng'></label>" +
                "<label>Loại đợt<select name='LoaiDot'><option value=''>—</option>" + Object.keys(LOAI).map(function (k) { return "<option value='" + k + "'" + (String(r.LoaiDot) === k ? " selected" : "") + ">" + LOAI[k][0] + "</option>"; }).join("") + "</select></label>" +
                "<label>Số đợt<input name='SoDot' type='number' min='1' step='1' value='" + E(r.SoDot || "") + "' placeholder='tự đánh số'></label>" +
                (hdL.length > 1 ? "<label class='rong2'>Hợp đồng<select name='HopDongId'>" + hdL.map(function (h) { return "<option value='" + E(h.Id) + "'" + (h.Id === r.HopDongId ? " selected" : "") + ">" + E((h.SoHopDong || "") + " · " + gon(h.GiaTriHopDong)) + "</option>"; }).join("") + "</select></label>" : "") +
                "<label class='rong2 sbthu-pl'" + (plL.length ? "" : " hidden") + ">Phụ lục (đợt bổ sung theo phụ lục)<select name='PhuLucId'><option value=''>— không —</option>" + plL.map(function (p) { return "<option value='" + E(p.Id) + "'" + (p.Id === r.PhuLucId ? " selected" : "") + ">" + E((p.SoPhuLuc || "Phụ lục") + " · " + (so(p.GiaTriThayDoi) >= 0 ? "+" : "") + gon(p.GiaTriThayDoi)) + "</option>"; }).join("") + "</select></label>" +
                "<label>Tỷ lệ % <small class='sbthu-co'></small><input name='TyLePhanTram' type='number' min='0' step='0.01' value='" + E(r.TyLePhanTram == null ? "" : r.TyLePhanTram) + "'></label>" +
                "<label>Số tiền (đ)<input name='SoTien' inputmode='numeric' value='" + E(r.SoTien == null ? "" : tien(r.SoTien)) + "'></label>" +
                "<div class='rong2 sbthu-vuot' role='alert' hidden></div>" +
                "<label>Ngày dự kiến thu<input name='NgayDuKien' type='date' value='" + iso(r.NgayDuKien) + "'></label>" +
                "<label>Điều kiện / mốc<input name='MocDieuKien' maxlength='500' value='" + E(r.MocDieuKien || "") + "' placeholder='VD: Biên bản nghiệm thu + hoá đơn'></label>" +
                "<label>Ngày nghiệm thu<input name='NgayNghiemThu' type='date' value='" + iso(r.NgayNghiemThu) + "'></label>" +
                "<label>Ngày xuất hoá đơn<input name='NgayXuatHoaDon' type='date' value='" + iso(r.NgayXuatHD) + "'></label>" +
                "<label>Số hoá đơn<input name='SoHoaDon' maxlength='50' value='" + E(r.SoHoaDon || "") + "'></label>" +
                "<label>Ngày tiền về TK<input name='NgayThucTe' type='date' value='" + iso(r.NgayThucTe) + "'></label>" +
                "<label class='rong2'>Ghi chú<textarea name='GhiChu' maxlength='1000'>" + E(r.GhiChu || "") + "</textarea></label>");
            function base() { return coSo($f.find("[name=HopDongId]").val() || r.HopDongId, $f.find("[name=PhuLucId]").val()); }
            function veCo() { var b = base(); $f.find(".sbthu-co").text(b ? "× " + gon(b) : "(chưa có giá trị HĐ)"); veVuot(); }
            // 06/12: tổng kế hoạch thu sau khi lưu đợt này vượt giá trị HĐ (sau phụ lục) → cảnh báo đỏ, vẫn cho lưu
            function veVuot() {
                var t = st.d.Tong || {}, gt = so(t.GiaTriSauPhuLuc), v = so($f.find("[name=SoTien]").val());
                var tong = so(t.KeHoachThu) - (moi ? 0 : so(r.SoTien)) + v;
                $f.find(".sbthu-vuot").prop("hidden", !(gt > 0 && tong > gt))
                    .html("<i class='fas fa-exclamation-triangle'></i> Sau khi lưu, kế hoạch thu " + gon(tong) + " vượt giá trị HĐ " + gon(gt) + " (thêm " + gon(tong - gt) + ") — vẫn lưu được, nên kiểm tra lại hoặc bổ sung phụ lục.");
            }
            $f.on("input", "[name=TyLePhanTram]", function () { var b = base(), v = parseFloat(this.value); if (b && !isNaN(v)) $f.find("[name=SoTien]").val(tien(Math.round(b * v / 100))); })
                .on("input", "[name=SoTien]", function () { var b = base(), v = so(this.value); if (b && v) $f.find("[name=TyLePhanTram]").val(Math.round(v / b * 10000) / 100); })
                .on("blur", "[name=SoTien]", function () { if (this.value) this.value = tien(so(this.value)); })
                .on("input change", "[name=SoTien],[name=TyLePhanTram]", function () { veVuot(); })
                .on("change", "[name=PhuLucId],[name=HopDongId]", function () { veCo(); $f.find("[name=TyLePhanTram]").trigger("input"); })
                .on("change", "[name=LoaiDot]", function () { if (this.value === "3") $f.find(".sbthu-pl").prop("hidden", false); });
            veCo();
            hopK(moi ? "Thêm đợt thu" : "Sửa đợt " + (r.SoDot || ""), $f, [
                { ten: "Đóng", bam: function ($n) { $n.dong(); } },
                { ten: "Lưu", chinh: true, icon: "save", bam: function ($n, $b) {
                    var x = { DuAnId: duAnId }; if (!moi) x.Id = r.Id;
                    $f.find("[name]").each(function () { x[this.name] = this.name === "SoTien" ? (this.value ? String(so(this.value)) : "") : this.value; });
                    if (!x.TenDot.trim()) return bao(false, "Nhập tên đợt.");
                    if (moi && !x.SoDot) delete x.SoDot;
                    if (!$f.find("[name=HopDongId]").length) delete x.HopDongId;
                    $b.prop("disabled", true); luu([x], moi ? "Đã thêm đợt thu." : "Đã lưu đợt thu.", $n).always(function () { $b.prop("disabled", false); });
                } }]);
        }
        function lapNhanh() {
            var plL = st.d.PhuLuc || [], d0 = new Date();
            var $f = $("<div>").html(
                "<div class='sbthu-mau'>" + MAU.map(function (m, i) { return "<label><input type='radio' name='mau' value='" + i + "'" + (i === 0 ? " checked" : "") + (m.phuLuc && !plL.length ? " disabled" : "") + "><span>" + E(m.ten) + "</span>" + (m.phuLuc && !plL.length ? " <small class='text-muted'>(dự án chưa có phụ lục)</small>" : "") + "</label>"; }).join("") + "</div>" +
                "<div class='sbthu-luoi'><label class='sbthu-plc' hidden>Phụ lục<select name='pl'>" + plL.map(function (p) { return "<option value='" + E(p.Id) + "'>" + E((p.SoPhuLuc || "Phụ lục") + " · " + gon(p.GiaTriThayDoi)) + "</option>"; }).join("") + "</select></label>" +
                "<label>Tính trên giá trị (đ)<input name='co' inputmode='numeric'></label><label>Ngày bắt đầu tính hạn<input name='tu' type='date' value='" + homNay() + "'></label></div>" +
                "<div class='sbthu-cuon'><table class='sbthu-bang'><thead><tr><th>Tên đợt</th><th class='so'>%</th><th class='so'>Số tiền</th><th>Dự kiến</th></tr></thead><tbody></tbody></table></div>" +
                "<p class='sbthu-ghi'>Sửa trực tiếp trên bảng trước khi tạo. Đợt mới đánh số tiếp theo các đợt đã có.</p>");
            function mau() { return MAU[+$f.find("[name=mau]:checked").val()] || MAU[0]; }
            function datCo() { var m = mau(); $f.find(".sbthu-plc").prop("hidden", !m.phuLuc); $f.find("[name=co]").val(tien(m.phuLuc ? coSo(null, $f.find("[name=pl]").val()) : Math.max(coSo(), 0) - 0)); }
            function veBang() {
                var m = mau(), co = so($f.find("[name=co]").val()), tu = new Date($f.find("[name=tu]").val() || d0);
                $f.find("tbody").html(m.dot.map(function (x) {
                    var dk = new Date(tu.getTime() + x[4] * 864e5), dks = dk.getFullYear() + "-" + ("0" + (dk.getMonth() + 1)).slice(-2) + "-" + ("0" + dk.getDate()).slice(-2);
                    return "<tr data-loai='" + x[0] + "' data-moc='" + E(x[3]) + "'><td><input name='ten' value='" + E(x[1]) + "'></td><td class='so'><input name='tl' type='number' step='0.01' value='" + x[2] + "' style='width:80px;min-width:80px'></td>" +
                        "<td class='so'><input name='tien' inputmode='numeric' value='" + tien(Math.round(co * x[2] / 100)) + "'></td><td><input name='ngay' type='date' value='" + dks + "' data-no-vi></td></tr>";
                }).join(""));
            }
            $f.on("change", "[name=mau],[name=pl]", function () { datCo(); veBang(); }).on("change", "[name=co],[name=tu]", veBang)
                .on("input", "[name=tl]", function () { $(this).closest("tr").find("[name=tien]").val(tien(Math.round(so($f.find("[name=co]").val()) * (parseFloat(this.value) || 0) / 100))); });
            datCo(); veBang();
            hopK("Lập nhanh đợt thu", $f, [
                { ten: "Đóng", bam: function ($n) { $n.dong(); } },
                { ten: "Tạo các đợt", chinh: true, icon: "bolt", bam: function ($n, $b) {
                    var m = mau(), pl = m.phuLuc ? $f.find("[name=pl]").val() : null, ds = [];
                    $f.find("tbody tr").each(function () {
                        var $r = $(this), x = { DuAnId: duAnId, TenDot: $r.find("[name=ten]").val(), LoaiDot: +$r.data("loai"), MocDieuKien: String($r.data("moc") || ""),
                            TyLePhanTram: $r.find("[name=tl]").val(), SoTien: String(so($r.find("[name=tien]").val())), NgayDuKien: $r.find("[name=ngay]").val() };
                        if (pl) x.PhuLucId = pl;
                        if (x.TenDot.trim()) ds.push(x);
                    });
                    if (!ds.length) return bao(false, "Chưa có đợt nào.");
                    if (!so($f.find("[name=co]").val())) return xacNhan("Giá trị tính bằng 0 — các đợt sẽ có số tiền 0. Vẫn tạo?", function () { luu(ds, "Đã tạo " + ds.length + " đợt thu.", $n); });
                    $b.prop("disabled", true); luu(ds, "Đã tạo " + ds.length + " đợt thu.", $n).always(function () { $b.prop("disabled", false); });
                } }], true);
        }
        function daVe(r) {
            var $f = $("<div class='sbthu-luoi'>").html("<label>Ngày tiền về tài khoản<input name='NgayThucTe' type='date' value='" + homNay() + "'></label><label>Số tiền đợt<input value='" + tien(r.SoTien) + "' disabled></label>" +
                "<p class='sbthu-ghi rong2'>Nếu đã có phiếu thu cho khoản này, dùng nút <i class='fas fa-link'></i> «Gắn phiếu thu» để không tính trùng thực thu.</p>");
            hopK("Tiền đợt " + (r.SoDot || "") + " đã về", $f, [{ ten: "Đóng", bam: function ($n) { $n.dong(); } },
                { ten: "Lưu", chinh: true, icon: "check", bam: function ($n) { var v = $f.find("[name=NgayThucTe]").val(); if (!v) return bao(false, "Chọn ngày."); luu([{ Id: r.Id, NgayThucTe: v }], "Đã đánh dấu tiền về.", $n); } }]);
        }
        function hoSo(r) {
            var bl = r.BanLuu == null || r.BanLuu < 0 ? 1 : r.BanLuu;
            var $f = $("<div class='sbthu-luoi'>").html(
                "<label>Ngày gửi hồ sơ thanh toán<input name='NgayGuiHoSo' type='date' value='" + iso(r.NgayGuiHoSo) + "'></label>" +
                "<label>Hạn xử lý<input name='HanXuLy' type='date' value='" + iso(r.HanXuLy) + "'></label>" +
                "<div class='rong2'><div style='font-size:12.5px;font-weight:600;color:var(--font-color,#5b6678);margin-bottom:4px'>Bản lưu / hồ sơ gốc</div><div class='sbthu-radio'>" +
                [[0, "Không cần"], [1, "Chờ thu hồi"], [2, "Đã thu hồi"]].map(function (x) { return "<label><input type='radio' name='BanLuu' value='" + x[0] + "'" + (bl === x[0] ? " checked" : "") + ">" + x[1] + "</label>"; }).join("") + "</div></div>" +
                "<label>Ngày thu hồi bản lưu<input name='NgayThuHoiBanLuu' type='date' value='" + iso(r.NgayThuHoiBanLuu) + "'></label><span></span>" +
                "<label class='rong2'>Cần làm gì? (để trống = máy tự gợi ý)<input name='ViecCanLam' maxlength='500' value='" + E(r.ViecCanLam || "") + "' placeholder='" + E(r.CanLam || "") + "'></label>" +
                "<p class='sbthu-ghi rong2'><i class='fas fa-info-circle'></i> Lưu vào «Theo dõi thu & hồ sơ lưu» (Quản lý thu) — cùng một bản ghi, không nhập lại. " +
                "<a href='/QuanLyThu/TheoDoiThu' target='_blank' rel='noopener'>Mở Theo dõi thu</a>" + (r.TheoDoiId && window.SBKT ? " · <a href='#' class='sbthu-dk'>📎 Đính kèm bản scan (" + (+r.SoTep || 0) + ")</a>" : "") + "</p>");
            $f.on("click", ".sbthu-dk", function (e) { e.preventDefault(); window.SBKT.dinhKem("TCTHU", r.TheoDoiId, "Đợt " + r.SoDot + " · " + r.TenDot, tai, "/QuanLyThu/TheoDoiThuDinhKem/"); });
            hopK("Hồ sơ thanh toán · đợt " + (r.SoDot || ""), $f, [{ ten: "Đóng", bam: function ($n) { $n.dong(); } },
                { ten: "Lưu", chinh: true, icon: "save", bam: function ($n, $b) {
                    var x = { DotId: r.Id, NgayGuiHoSo: $f.find("[name=NgayGuiHoSo]").val(), HanXuLy: $f.find("[name=HanXuLy]").val(), BanLuu: $f.find("[name=BanLuu]:checked").val(),
                        NgayThuHoiBanLuu: $f.find("[name=NgayThuHoiBanLuu]").val(), ViecCanLam: $f.find("[name=ViecCanLam]").val() };
                    $b.prop("disabled", true);
                    goi("khcp-thu-hoso", { DanhSach: JSON.stringify(x) }).done(function () { $n.dong(); bao(true, "Đã lưu hồ sơ thanh toán."); tai(); })
                        .fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
                } }]);
        }
        function ganPhieu(r) {
            var pt = st.d.PhieuChuaGan || [], du = so((st.d.Tong || {}).SoDuThuTruoc), con = so(r.SoTien) - so(r.DaThu);
            if (!pt.length && du <= 0) return bao(false, "Dự án chưa có phiếu thu nào còn phần chưa gắn. Lập phiếu thu ở Quản lý thu (chọn dự án) rồi gắn lại.");
            var $f = $("<div class='sbthu-luoi'>").html(
                "<label class='rong2'>Phiếu thu<select name='pt'>" + (du > 0 ? "<option value=''>Cấn trừ từ số dư thu trước của HĐ (" + tien(du) + ")</option>" : "") +
                pt.map(function (p) { return "<option value='" + E(p.Id) + "' data-con='" + so(p.ConLai) + "'>" + E((p.SoPhieu || "Phiếu") + " · " + ngay(p.Ngay) + " · còn " + tien(p.ConLai)) + "</option>"; }).join("") + "</select></label>" +
                "<label>Số tiền gắn (đ)<input name='tien' inputmode='numeric'></label><label>Đợt còn phải thu<input value='" + tien(con) + "' disabled></label>" +
                "<p class='sbthu-ghi rong2'>Phiếu thu được ghi vào «Thu trước» của hợp đồng rồi cấn trừ vào đợt (cùng chức năng Hợp đồng › Thu trước). Đủ tiền thì đợt tự chuyển «Đã về».</p>");
            function mac() { var $o = $f.find("[name=pt] option:selected"), c = $o.val() ? so($o.data("con")) : du; $f.find("[name=tien]").val(tien(Math.max(0, Math.min(c, con)))); }
            $f.on("change", "[name=pt]", mac).on("blur", "[name=tien]", function () { this.value = tien(so(this.value)); }); mac();
            hopK("Gắn phiếu thu · đợt " + (r.SoDot || ""), $f, [{ ten: "Đóng", bam: function ($n) { $n.dong(); } },
                { ten: "Gắn", chinh: true, icon: "link", bam: function ($n, $b) {
                    var x = { DotId: r.Id, PhieuThuId: $f.find("[name=pt]").val() || null, SoTien: so($f.find("[name=tien]").val()) || null };
                    $b.prop("disabled", true);
                    goi("khcp-thu-ganphieu", { DanhSach: JSON.stringify(x) }).done(function () { $n.dong(); bao(true, "Đã gắn phiếu thu vào đợt."); tai(); })
                        .fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
                } }]);
        }
        function lichSu() {
            var $f = $("<div>").html("<div class='sbthu-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            var $n = hopK("Lịch sử sửa đợt thu", $f, [{ ten: "Đóng", bam: function ($n) { $n.dong(); } }], true);
            goi("khcp-thu-ls", { DuAnId: duAnId }).done(function (l) {
                l = l || []; if (!l.length) return $f.html("<div class='sbthu-trong'>Chưa có lần sửa nào.</div>");
                var nhom = [], m = {};
                l.forEach(function (x) { if (!m[x.LanId]) { m[x.LanId] = { lan: x.LanId, ngay: x.NgaySua, nguoi: x.NguoiSua, lyDo: x.LyDo, da: x.DaPhucHoi, ds: [] }; nhom.push(m[x.LanId]); } m[x.LanId].ds.push(x); });
                $f.html("<div class='sbthu-cuon'><table class='sbthu-bang'><thead><tr><th>Lúc · người</th><th>Thay đổi</th><th></th></tr></thead><tbody>" + nhom.map(function (g) {
                    var t = String(g.ngay || "").replace("T", " ").slice(0, 16);
                    return "<tr><td>" + E(ngay(t) + " " + t.slice(11)) + "<small>" + E(g.nguoi || "") + (g.lyDo ? " · " + E(g.lyDo) : "") + "</small></td><td>" + g.ds.map(function (x) {
                        var dot = "Đợt " + (x.SoDot || "") + (x.TenDot ? " · " + x.TenDot : "");
                        if (x.Truong === "_THEM" || x.Truong === "_XOA" || x.Truong === "_KHOIPHUC") return "<div>" + E(TRUONG[x.Truong]) + ": " + E(dot) + "</div>";
                        var f = function (v) { return /^Ngay/.test(x.Truong) ? ngay(v) : (x.Truong === "SoTien" ? tien(v) : (x.Truong === "LoaiDot" ? ((LOAI[v] || [v])[0]) : (/Id$/.test(x.Truong) ? (v ? "(đổi)" : "") : v))); };
                        return "<div>" + E(dot) + " — " + E(TRUONG[x.Truong] || x.Truong) + ": <s>" + E(f(x.GiaTriCu) || "trống") + "</s> → <b>" + E(f(x.GiaTriMoi) || "trống") + "</b></div>";
                    }).join("") + "</td><td>" + (g.da ? "<span class='sbthu-tt'>đã phục hồi</span>" : "<button type='button' class='sbthu-nut nho' data-lan='" + E(g.lan) + "'><i class='fas fa-undo'></i>Phục hồi</button>") + "</td></tr>";
                }).join("") + "</tbody></table></div>");
            }).fail(function (msg) { $f.html("<div class='sbthu-trong'>" + E(msg) + "</div>"); });
            $f.on("click", "[data-lan]", function () {
                var lan = $(this).data("lan");
                xacNhan("Phục hồi lần sửa này (đưa các ô về giá trị trước khi sửa)?", function () {
                    goi("khcp-thu-phuchoi", { DanhSach: JSON.stringify({ LanId: lan }) }).done(function () { $n.dong(); bao(true, "Đã phục hồi."); tai(); }).fail(function (m) { bao(false, m); });
                });
            });
        }
        $h.on("click", "[data-l]", function () {
            var l = $(this).data("l"), r = dotTheoId($(this).closest("tr").data("id"));
            if (l === "tai") return tai();
            if (l === "them") return formDot(null);
            if (l === "lap") return lapNhanh();
            if (l === "ls") return lichSu();
            if (!r) return;
            if (l === "sua") return formDot(r);
            if (l === "ve") return daVe(r);
            if (l === "hoso") return hoSo(r);
            if (l === "gan") return ganPhieu(r);
            if (l === "xoa") return xacNhan("Xoá đợt " + (r.SoDot || "") + " · " + (r.TenDot || "") + "? (xoá mềm, phục hồi được ở Lịch sử)", function () {
                goi("khcp-thu-xoa", { DanhSach: JSON.stringify({ Id: r.Id }) }).done(function () { bao(true, "Đã xoá đợt thu."); tai(); }).fail(function (m) { bao(false, m); });
            });
        });
        $(window).on("resize.sbthu", function () { $h.find(".sbthu-bang.dot").toggleClass("the", $h.width() < 720); });
        tai();
        return { tai: tai, ve: function () { if (st.d) ve(); }, doiDuAn: function (id) { duAnId = id; st.d = null; $h.empty(); tai(); } };
    }

    /* =====================================================================================================
       (1) /ChiPhiDuAn/IndexNew — gắn vào bàn sb-cp-ban.js (đọc DOM, không sửa tệp đó)
       ===================================================================================================== */
    var chiThang = {};   // DuAnId (HOA) → [{Nam,Thang,Chi}] bắt từ khcp-nguon
    $(document).ajaxSuccess(function (e, xhr, s) {
        if (!s || !/LaiLoApi\/khcp-nguon/i.test(s.url || "")) return;
        try {
            var q = JSON.parse(s.data || "{}"), r = xhr.responseJSON || JSON.parse(xhr.responseText);
            if (!q.DuAnId || !r || !r.Success || !r.Result) return;
            var id = String(q.DuAnId).toUpperCase();
            chiThang[id] = (r.Result.Thang || []).map(function (x) { return { Nam: x.Nam, Thang: x.Thang, Chi: so(x.DaChi) + so(x.DuKien) + so(x.Luong) }; });
            var k = banKhoi[id]; if (k) k.ve();
        } catch (ex) { }
    });
    var banKhoi = {}, dsThu = null;
    function ganBan($ban) {
        if ($ban.data("sbthu")) return; $ban.data("sbthu", 1); css();
        // chi tiết dự án: chèn khối Thu sau «Mức dùng kế hoạch»
        new MutationObserver(function () {
            var $ct = $ban.find(".cpb-ct"), $than = $ct.find(".cpb-ct-than");
            if (!$than.length || $than.find(".cpb-thu").length) return;
            var id = String($ban.find(".cpb-d.on").data("id") || (/[?&]duAnId=([0-9a-f-]{36})/i.exec(location.search) || [])[1] || "").toUpperCase();
            if (!id) return;
            var $k = $("<div class='cpb-muc cpb-thu'>");
            var $muc = $than.children(".cpb-muc").first();
            if ($muc.length) $k.insertAfter($muc); else $than.prepend($k);
            banKhoi = {}; banKhoi[id] = khoi($k, id, { chiThang: function () { return chiThang[id] || null; }, khiDoi: function () { taiDs(true); } });
        }).observe($ban[0], { childList: true, subtree: true });
        // danh sách + thẻ số: kế hoạch thu / còn phải thu
        new MutationObserver(function () { trangTriDs($ban); }).observe($ban.find(".cpb-ds")[0] || $ban[0], { childList: true });
        taiDs();
        function taiDs(lai) {
            if (lai) dsThu = null;
            goi("khcp-thu-ds", {}).done(function (l) { dsThu = {}; (l || []).forEach(function (x) { dsThu[String(x.DuAnId).toUpperCase()] = x; }); trangTriDs($ban); });
        }
    }
    function trangTriDs($ban) {
        if (!dsThu) return;
        $ban.find(".cpb-d").each(function () {
            var $d = $(this), x = dsThu[String($d.data("id")).toUpperCase()];
            $d.find(".sbthu-ds").remove();
            if (!x || (!so(x.KeHoachThu) && !so(x.DaThu))) return;
            var pt = so(x.KeHoachThu) ? Math.round(so(x.DaThu) / so(x.KeHoachThu) * 100) : null;
            $d.append("<div class='sbthu-ds'><i class='fas fa-hand-holding-usd'></i>Thu " + gon(x.DaThu) + (so(x.KeHoachThu) ? " / " + gon(x.KeHoachThu) + " (" + pt + "%)" : "") +
                (+x.SoQuaHan ? " <span class='sbthu-tt bad'>" + x.SoQuaHan + " đợt quá hạn</span>" : "") + (+x.SoCanhBaoHoSo ? " <span class='sbthu-tt warn'>hồ sơ</span>" : "") + "</div>");
        });
        var $so = $ban.find(".cpb-so");
        if ($so.length) {
            var kh = 0, da = 0, con = 0, qh = 0;
            Object.keys(dsThu).forEach(function (k) { var x = dsThu[k]; kh += so(x.KeHoachThu); da += so(x.DaThu); con += so(x.ConPhaiThu); qh += so(x.TienQuaHan); });
            $so.find(".sbthu-so-o").remove();
            if (kh || da) $so.append("<div class='cpb-o sbthu-so-o " + (qh > 0 ? "bad" : "") + "' title='Kế hoạch thu " + E(tien(kh)) + " · đã thu " + E(tien(da)) + (qh > 0 ? " · quá hạn " + E(tien(qh)) : "") + "'><span><i class=\"fas fa-hand-holding-usd\"></i>Còn phải thu</span><b>" + E(gon(con)) + "</b><small>" +
                (qh > 0 ? "Quá hạn " + E(gon(qh)) : "Kế hoạch thu " + E(gon(kh))) + "</small></div>");
        }
    }

    /* =====================================================================================================
       (2) Popup Lập/Sửa kế hoạch chi phí — thẻ «Kế hoạch thu» cuối popup; lãi dự kiến theo kế hoạch chi đang lập
       ===================================================================================================== */
    function ganPopup() {
        if (!$("#boxNhapDongKeHoach").length || $("#boxKeHoachThu").length) return;
        var $grid = $("#gridChiTiet").closest("[data-panel]"), $neo = $grid.length ? $grid : $("#boxNhapDongKeHoach");
        var $card = $("<div class='card border mt-3 mb-0' data-panel id='boxKeHoachThu'><div class='card-body'></div></div>").insertAfter($neo);
        function duAn() { var v = $("#DuAnId").val(); return v && v !== RONG ? v : ""; }
        var k = khoi($card.find(".card-body"), duAn(), { gon: true, keHoachChi: function () { var v = parseFloat($("#TongChiPhiKeHoach").val()); return isNaN(v) ? null : v; } });
        $("#DuAnId").off("change.sbthu").on("change.sbthu", function () { setTimeout(function () { k.doiDuAn(duAn()); }, 0); });
        var lbl = document.getElementById("lblTongKeHoach");
        if (lbl) new MutationObserver(function () { k.ve(); }).observe(lbl, { childList: true, characterData: true, subtree: true });
    }

    window.SBKhThu = { khoi: khoi, ganPopup: ganPopup };
    $(function () {
        setTimeout(ganPopup, 350);
        var $ban = $(".cpb"); if ($ban.length) ganBan($ban.first());
        else {   // bàn có thể dựng sau DOM ready
            var n = 0, t = setInterval(function () { var $b = $(".cpb"); if ($b.length || ++n > 40) { clearInterval(t); if ($b.length) ganBan($b.first()); } }, 250);
        }
    });
})(jQuery);
