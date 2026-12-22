/* 11/12/2026 — QLDA › 05. Báo cáo & Thống kê › tab «Tổng hợp chung» theo hình 26 «Mô tả smartbee».
   Chỉ đọc, dùng lại nguồn danh sách dự án 2.2: GET /QuanLyCongViec/QldaDanhSach (sp_QLDA_DanhSach — phạm vi + tiền theo quyền ở BE).
   Bổ sung (11/12 tối): GET /QuanLyCongViec/QldaBaoCaoTk?lenh=tonghop (sp_QLDA_BaoCaoThongKe, PROD ✓) → cột «Hồ sơ» (số tệp), «Hồ sơ chưa hoàn thiện / sắp hết hạn»
   trong «Cần xử lý», «Mốc công việc sắp tới» (việc lá 30 ngày). Lỗi nguồn phụ → giữ như cũ (mốc theo hạn dự án), không chặn màn.
   Thanh tab: Tổng hợp chung (mặc định) · Báo cáo (2 cột sẵn có của sb-baocao-tk.js). Bấm dự án → sang tab Báo cáo đúng dự án. */
(function (w, $) {
    "use strict";
    if (!$) return;
    var TT = { TRE: ["Quá hạn", "th-tre"], SAP: ["Sắp trễ", "th-sap"], DUNG: ["Đang thực hiện", "th-dung"], XONG: ["Hoàn thành", "th-xong"] };
    var ds = [], hs = {}, moc = null, vb = null, st = { k: "", ng: "", tt: "", tu: "", den: "", trang: 1 }, lo = false, hen;
    function E(s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v) { return v == null ? "" : Math.round(v).toLocaleString("vi-VN"); }
    function trd(v) { return v == null ? "—" : (v / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " trđ"; }
    function ngay(v) { if (!v) return ""; var d = new Date(v); return isNaN(d) ? "" : ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear(); }
    function pt(a, b) { return b ? " (" + (100 * a / b).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%)" : ""; }
    function css() {
        if (document.getElementById("bcthCss")) return;
        var s = document.createElement("style"); s.id = "bcthCss";
        s.textContent =
            ".bcth-tabs{display:flex;gap:8px;margin:0 0 12px;overflow-x:auto}" +
            ".bcth-tabs button{min-height:41px;min-width:max-content;padding:0 16px;border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--text-color,#1f2937);font-weight:600}" +
            ".bcth-tabs button.on{background:var(--primary-color,#2f6fed);border-color:var(--primary-color,#2f6fed);color:var(--primary-color-contrast,#fff)}" +
            ".bcth-loc{display:grid;grid-template-columns:repeat(5,minmax(140px,1fr)) auto;gap:8px;align-items:end;margin-bottom:12px}" +
            ".bcth-loc label{display:flex;flex-direction:column;gap:3px;margin:0;font-size:12px;color:var(--text-muted,#6b7280)}" +
            ".bcth-loc input,.bcth-loc select{min-height:41px;border:1px solid var(--border-color-second,#ced4da);border-radius:var(--sb-bo-o,8px);padding:0 10px;background:var(--bg-card,#fff);color:var(--text-color,#1f2937)}" +
            ".bcth-loc .btn{min-height:41px;min-width:max-content}" +
            ".bcth-the{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin-bottom:12px}" +
            ".bcth-the>div{border:1px solid var(--border-color,#e3e6ea);border-radius:var(--sb-bo-khung,10px);padding:12px 14px;background:var(--bg-card,#fff);display:flex;gap:12px;align-items:center}" +
            ".bcth-the i{font-size:24px;color:var(--primary-color,#2f6fed)}.bcth-the .t-dung i{color:var(--success-color,#16a34a)}.bcth-the .t-xong i{color:var(--success-color,#16a34a)}.bcth-the .t-tre i,.bcth-the .t-tre b{color:var(--danger-color,#dc2626)}" +
            ".bcth-the small{display:block;color:var(--text-muted,#6b7280);font-size:13px}.bcth-the b{font-size:22px}.bcth-the span{font-size:13px;color:var(--text-muted,#6b7280)}" +
            ".bcth-bo{display:grid;grid-template-columns:minmax(0,1fr) 340px;gap:12px;align-items:start}" +
            ".bcth-bo>*{min-width:0}.bcth-bang td:nth-child(2){min-width:190px}" +
            ".bcth-khoi{border:1px solid var(--border-color,#e3e6ea);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff);overflow:hidden}" +
            ".bcth-khoi>h3{font-size:15px;font-weight:700;margin:0;padding:12px 14px;border-bottom:1px solid var(--border-color,#eef0f2)}" +
            ".bcth-bang{width:100%;border-collapse:collapse;font-size:13px}.bcth-cuon{overflow-x:auto;min-height:413px}" +
            ".bcth-bang th{background:var(--bg-body,#f4f6f8);font-weight:600;padding:9px 10px;text-align:left;white-space:nowrap}" +
            ".bcth-bang td{padding:9px 10px;border-top:1px solid var(--border-color,#eef0f2);vertical-align:middle}" +
            ".bcth-bang tr[data-id]{cursor:pointer}.bcth-bang tr[data-id]:hover td{background:var(--bg-body,#f7f9fb)}" +
            ".bcth-bang .ten{font-weight:600;color:var(--primary-color,#2f6fed)}.bcth-bang small{display:block;color:var(--text-muted,#6b7280)}" +
            ".bcth-thanh{display:flex;align-items:center;gap:8px;min-width:150px}.bcth-thanh>div{flex:1;height:6px;border-radius:3px;background:var(--border-color,#e5e7eb);overflow:hidden}.bcth-thanh>div>i{display:block;height:100%;background:var(--primary-color,#2f6fed)}" +
            ".bcth-nhan{display:inline-block;padding:3px 9px;border-radius:999px;font-size:12px;font-weight:600;white-space:nowrap}" +
            ".th-tre{background:var(--color-danger-bg,#fee2e2);color:var(--color-danger-text,#b91c1c)}.th-sap{background:var(--color-warning-bg,#fef3c7);color:var(--color-warning-text,#92400e)}.th-dung{background:var(--color-success-bg,#dcfce7);color:var(--color-success-text,#15803d)}.th-xong{background:var(--primary-subtle,#f2f4fa);color:var(--primary-on-light,#374d8a)}" +
            ".bcth-trang{display:flex;justify-content:space-between;align-items:center;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color,#eef0f2);font-size:13px;flex-wrap:wrap}" +
            ".bcth-tt{color:var(--text-muted,#6b7280)}.bcth-tt b{color:var(--text-color,#1f2937);font-weight:600}" +
            ".bcth-pg{display:flex;align-items:center;gap:6px;flex-wrap:wrap}" +
            ".bcth-pg .pg{min-width:var(--sb-nut,41px);height:var(--sb-nut,41px);padding:0 10px;display:inline-flex;align-items:center;justify-content:center;border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--text-color,#1f2937);font-size:14px;font-weight:600;line-height:1;cursor:pointer;transition:border-color .15s,color .15s,background .15s}" +
            ".bcth-pg .pg:hover:not(:disabled):not(.on){border-color:var(--primary-color,#2f6fed);color:var(--primary-color,#2f6fed)}" +
            ".bcth-pg .pg:focus-visible{outline:2px solid var(--primary-color,#2f6fed);outline-offset:2px}" +
            ".bcth-pg .pg.on{background:var(--primary-color,#2f6fed);border-color:var(--primary-color,#2f6fed);color:var(--primary-color-contrast,#fff);cursor:default}" +
            ".bcth-pg .pg:disabled{opacity:.45;cursor:default}.bcth-pg .pg i{font-size:12px;margin:0!important}" +
            ".bcth-pg .pg-ba{min-width:20px;text-align:center;color:var(--text-muted,#6b7280)}" +
            "@media(max-width:767.98px){.bcth-trang{justify-content:center;text-align:center}.bcth-tt{flex:1 1 100%}.bcth-pg{justify-content:center}}" +
            ".bcth-muc{list-style:none;margin:0;padding:6px 8px}.bcth-muc li{display:flex;gap:10px;align-items:center;padding:10px 6px;border-bottom:1px solid var(--border-color,#eef0f2);cursor:pointer}" +
            ".bcth-muc li:last-child{border-bottom:0}.bcth-muc li>i{width:20px;text-align:center}.bcth-muc li>div{flex:1;min-width:0}.bcth-muc small{display:block;color:var(--text-muted,#6b7280);font-size:12px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}" +
            ".bcth-muc .dem{min-width:28px;text-align:center;border-radius:999px;padding:2px 8px;font-weight:700;font-size:12px}" +
            ".bcth-trong{color:var(--text-muted,#64748b);text-align:center;padding:40px 10px}" +
            "@media(max-width:1199.98px){.bcth-bo{grid-template-columns:1fr}.bcth-loc{grid-template-columns:repeat(3,minmax(0,1fr))}}" +
            // 13/12/2026: biểu tượng dính / chồng chữ — theme.css «.btn > i:only-child{margin:0!important}» (không tính chữ) xoá mr-1 của nút; tiêu đề khung chỉ 4px.
            // Đặt khoảng cách riêng cho màn (id → thắng theme.css), biểu tượng không co, rộng cố định để chữ thẳng hàng.
            "#bctkWrap :is(.bcth-tabs button,.bcth-loc .btn,.bcd-gat button,.bctk-thanh .btn){display:inline-flex;align-items:center;justify-content:center;column-gap:8px}" +
            "#bctkWrap :is(.bcth-tabs button,.bcth-loc .btn,.bcd-gat button,.bctk-thanh .btn)>i{margin:0!important;flex:0 0 auto;width:1.15em;text-align:center}" +
            "#bctkWrap .bcth-khoi>h3{line-height:1.4}#bctkWrap .bcth-khoi>h3>i{margin:0 8px 0 0!important;width:1.15em;text-align:center}" +
            "#bctkWrap .bcth-the>div>i{flex:0 0 auto;width:28px;text-align:center}#bctkWrap .bcth-the>div>div{min-width:0}" +
            "#bctkWrap .bcth-muc li>i{flex:0 0 auto}" +
            // 13/12/2026: tiêu đề màn bị mờ — h1 không lớp nhận kiểu AdminLTE (~40px, nét mảnh, không theo biến màu) → chuẩn tiêu đề màn như các màn khác (theme.css hr-head / qv-dau)
            // 13/12/2026: «Xuất báo cáo» nút trắng chữ màu, cùng cỡ ô lọc (chuẩn hạn chế nút màu); không dùng .btn để theme.css không tô đè
            "#bctkWrap .bcth-xuat{height:var(--sb-nut,41px);min-width:max-content;padding:0 16px;display:inline-flex;align-items:center;justify-content:center;column-gap:8px;border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--primary-color,#2f6fed);font-size:14px;font-weight:600;line-height:1;cursor:pointer;transition:border-color .15s,background .15s}" +
            "#bctkWrap .bcth-xuat:hover{border-color:var(--primary-color,#2f6fed);background:color-mix(in srgb,var(--primary-color,#2f6fed) 6%,var(--bg-card,#fff))}" +
            "#bctkWrap .bcth-xuat:focus-visible{outline:2px solid var(--primary-color,#2f6fed);outline-offset:2px}#bctkWrap .bcth-xuat>i{font-size:15px;margin:0!important}" +
            "html body #bctkWrap .bctk-dau h1{margin:0!important;color:var(--text-title-color,var(--text-color,#1f2937))!important;font-size:16pt!important;font-weight:700!important;line-height:1.3!important;opacity:1}" +
            "html body #bctkWrap .bctk-dau small{display:block;margin-top:2px;color:var(--text-muted,#6b7280)!important;font-size:13px;line-height:1.45}" +
            "@media(max-width:767.98px){html body #bctkWrap .bctk-dau h1{font-size:14.5pt!important}}" +
            // 13/12/2026 làm lại giao diện (chủ dự án «còn quá xấu»): khung lọc, thẻ số có ô biểu tượng, đầu khung 62px, bảng đầu cột có nền, thanh tiến độ theo trạng thái, mục 0 mờ
            "#bctkWrap .bcth-loc{background:var(--bg-card,#fff);border:1px solid var(--border-color,#e3e6ea);border-radius:var(--sb-bo-khung,10px);padding:12px 14px;gap:10px 12px}" +
            "#bctkWrap .bcth-loc label{font-size:12.5px!important;font-weight:600;color:var(--text-muted,#6b7280);gap:5px}" +
            "#bctkWrap .bcth-loc input,#bctkWrap .bcth-loc select{height:var(--sb-nut,41px);min-height:var(--sb-nut,41px);font-size:14px!important;font-weight:400;border-color:var(--border-color-second,#d0d5dd)}" +
            "#bctkWrap .bcth-loc input:focus,#bctkWrap .bcth-loc select:focus{outline:0;border-color:var(--primary-color,#2f6fed);box-shadow:0 0 0 3px color-mix(in srgb,var(--primary-color,#2f6fed) 15%,transparent)}" +
            "#bctkWrap .bcth-the{gap:12px}#bctkWrap .bcth-the>div{padding:14px 16px;gap:14px}" +
            // biểu tượng không nền (nguyên tắc chung; theme.css cũng xoá nền ô biểu tượng) — cỡ biểu tượng chính 31px, màu theo thẻ
            "#bctkWrap .bcth-the .o{flex:0 0 auto;width:var(--sb-icon-lon,31px);display:inline-flex;align-items:center;justify-content:center;--m:var(--primary-color,#2f6fed);color:var(--m)}" +
            "#bctkWrap .bcth-the .o i{font-size:var(--sb-icon-lon,31px)!important;color:inherit!important;width:auto;line-height:1}" +
            "#bctkWrap .bcth-the .t-dung .o{--m:var(--info-color,#0284c7)}#bctkWrap .bcth-the .t-xong .o{--m:var(--success-color,#16a34a)}#bctkWrap .bcth-the .t-tre .o{--m:var(--danger-color,#dc2626)}" +
            "#bctkWrap .bcth-the small{font-size:13px;margin-bottom:2px}#bctkWrap .bcth-the b{font-size:24px;font-weight:700;line-height:1.15;color:var(--text-title-color,var(--text-color,#1f2937))}#bctkWrap .bcth-the .t-tre b{color:var(--danger-color,#dc2626)}" +
            "#bctkWrap .bcth-khoi>h3{height:var(--sb-cao-thanh,62px);line-height:var(--sb-cao-thanh,62px);padding:0 16px;font-size:15px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            "#bctkWrap .bcth-bang th{background:color-mix(in srgb,var(--primary-color,#2f6fed) 5%,var(--bg-card,#fff));color:var(--text-muted,#6b7280);font-size:12.5px;font-weight:600;padding:10px 12px;border-bottom:1px solid var(--border-color,#e3e6ea)}" +
            "#bctkWrap .bcth-bang td{padding:10px 12px}#bctkWrap .bcth-bang .ten{font-size:13.5px}#bctkWrap .bcth-bang small{font-size:12px;margin-top:1px}" +
            "#bctkWrap .bcth-bang td.hs b{font-weight:600}#bctkWrap .bcth-bang td.hs small{display:inline;margin-left:4px}" +
            "#bctkWrap .bcth-thanh>div{height:8px;border-radius:4px}#bctkWrap .bcth-thanh>div>i{border-radius:4px}#bctkWrap .bcth-thanh>b{min-width:38px;font-weight:600}" +
            "#bctkWrap .bcth-thanh>div>i.b-TRE{background:var(--danger-color,#dc2626)}#bctkWrap .bcth-thanh>div>i.b-SAP{background:var(--warning-color,#d97706)}#bctkWrap .bcth-thanh>div>i.b-XONG{background:var(--success-color,#16a34a)}" +
            "#bctkWrap .bcth-muc{padding:4px 10px}#bctkWrap .bcth-muc li{padding:11px 4px;border-radius:8px}#bctkWrap .bcth-muc li:hover{background:color-mix(in srgb,var(--primary-color,#2f6fed) 5%,transparent)}" +
            "#bctkWrap .bcth-muc li b{font-size:13.5px;font-weight:600}#bctkWrap .bcth-muc li.rong{opacity:.55}" +
            "#bctkWrap .bcth-muc li.rong .dem{background:var(--border-color,#e5e7eb)!important;color:var(--text-muted,#6b7280)!important}" +
            "#bctkWrap .bcth-lap{overflow:auto;min-height:413px}#bctkWrap .bcth-lap thead th{position:sticky;top:0;z-index:2}" +
            "#bctkWrap .bcth-lap>.bcth-trong,#bctkWrap .bcth-lap>.bcd-trong{min-height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;box-sizing:border-box}" +
            "@media(max-width:767.98px){.bcth-loc{grid-template-columns:1fr 1fr}.bcth-the{grid-template-columns:1fr 1fr}#bctkWrap .bcth-the>div{padding:12px;gap:10px}#bctkWrap .bcth-the .o i{font-size:var(--sb-icon,25px)!important}#bctkWrap .bcth-the b{font-size:20px}}";
        document.head.appendChild(s);
    }
    function loc() {
        return ds.filter(function (x) {
            if (st.ng && String(x.NguoiChuTriId || "").toLowerCase() !== st.ng) return false;
            if (st.tt === "HSCHUA") return !!(hs[x.Id] && hs[x.Id].HoSoChuaHT);
            if (st.tt === "HSHAN") return !!(hs[x.Id] && hs[x.Id].HoSoDenHan);
            if (st.tt === "DANGTH" ? x.TrangThai === "XONG" : (st.tt && x.TrangThai !== st.tt)) return false;
            return true;
        });
    }
    function veThe(L) {
        var n = L.length, c = { TRE: 0, SAP: 0, DUNG: 0, XONG: 0 };
        L.forEach(function (x) { c[x.TrangThai] = (c[x.TrangThai] || 0) + 1; });
        var dang = n - c.XONG;
        return "<div class='t-tong'><span class='o'><i class='fas fa-folder-open' aria-hidden='true'></i></span><div><small>Tổng số dự án</small><b>" + n + "</b></div></div>" +
            "<div class='t-dung'><span class='o'><i class='fas fa-play-circle' aria-hidden='true'></i></span><div><small>Đang thực hiện</small><b>" + dang + "</b> <span>" + pt(dang, n) + "</span></div></div>" +
            "<div class='t-xong'><span class='o'><i class='fas fa-check-circle' aria-hidden='true'></i></span><div><small>Hoàn thành</small><b>" + c.XONG + "</b> <span>" + pt(c.XONG, n) + "</span></div></div>" +
            "<div class='t-tre'><span class='o'><i class='fas fa-clock' aria-hidden='true'></i></span><div><small>Quá hạn</small><b>" + c.TRE + "</b> <span>" + pt(c.TRE, n) + "</span></div></div>";
    }
    function veBang(L) {
        var M = 20, tong = Math.max(1, Math.ceil(L.length / M)); if (st.trang > tong) st.trang = tong;
        var P = L.slice((st.trang - 1) * M, st.trang * M), tien = ds.length && ds[0].XemTien;
        if (!P.length) return "<div class='bcth-cuon bcth-lap'><div class='bcth-trong'>Không có dữ liệu</div></div>";
        var h = "<div class='bcth-cuon bcth-lap'><table class='bcth-bang'><thead><tr><th>#</th><th>Dự án</th><th>Tiến độ</th>" + (tien ? "<th style='text-align:right'>Ngân sách</th>" : "") + "<th style='text-align:center'>Hồ sơ</th><th>Hạn</th><th>Trạng thái</th></tr></thead><tbody>" +
            P.map(function (x, i) {
                var td = Math.max(0, Math.min(100, +x.TienDo || 0)), t = TT[x.TrangThai] || ["", ""];
                return "<tr data-id='" + E(x.Id) + "'><td>" + ((st.trang - 1) * M + i + 1) + "</td><td>" + (window.SBDuAnAnh ? SBDuAnAnh.html(x.Id, x.MaDuAn, { kieu: "phu", ten: x.TenDuAn }) : "") + "<span class='ten'>" + E(x.TenDuAn) + "</span>" + (w.SBChamNhanh && w.SBChamNhanh.qrNho ? " " + w.SBChamNhanh.qrNho(x.Id) : "") + "<small>" + E([x.MaDuAn, x.ChuDauTu].filter(Boolean).join(" · ")) + "</small></td>" +
                    "<td><div class='bcth-thanh' title='Kế hoạch " + so(x.KeHoach) + "%'><b>" + so(td) + "%</b><div><i class='b-" + E(x.TrangThai || "") + "' style='width:" + td + "%'></i></div></div></td>" +
                    (tien ? "<td style='text-align:right;white-space:nowrap'>" + trd(x.GiaTriHD) + "</td>" : "") + veHs(hs[x.Id]) +
                    "<td style='white-space:nowrap'>" + ngay(x.KetThuc) + "</td><td><span class='bcth-nhan " + t[1] + "'>" + t[0] + "</span></td></tr>";
            }).join("") + "</tbody></table></div>";
        // 13/12/2026: phân trang chuẩn theme (nút riêng .bcth-pg, không dùng btn-light/btn-primary bị theme.css tô lại), «…» ở chỗ nhảy trang, 1 trang thì ẩn nút
        var so_ = [], k; if (tong <= 7) for (k = 1; k <= tong; k++) so_.push(k);
        else { so_.push(1); if (st.trang > 3) so_.push(0); for (k = Math.max(2, st.trang - 1); k <= Math.min(tong - 1, st.trang + 1); k++) so_.push(k); if (st.trang < tong - 2) so_.push(0); so_.push(tong); }
        var pg = tong <= 1 ? "" : "<nav class='bcth-pg' aria-label='Phân trang'>" +
            "<button type='button' class='pg' data-th-tr='" + (st.trang - 1) + "'" + (st.trang <= 1 ? " disabled" : "") + " aria-label='Trang trước' title='Trang trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button>" +
            so_.map(function (n) { return n === 0 ? "<span class='pg-ba' aria-hidden='true'>…</span>" : "<button type='button' class='pg" + (n === st.trang ? " on' aria-current='page'" : "'") + " data-th-tr='" + n + "' aria-label='Trang " + n + "'>" + n + "</button>"; }).join("") +
            "<button type='button' class='pg' data-th-tr='" + (st.trang + 1) + "'" + (st.trang >= tong ? " disabled" : "") + " aria-label='Trang sau' title='Trang sau'><i class='fas fa-chevron-right' aria-hidden='true'></i></button></nav>";
        return h + "<div class='bcth-trang'><span class='bcth-tt'>Hiển thị <b>" + ((st.trang - 1) * M + 1) + "–" + ((st.trang - 1) * M + P.length) + "</b> / " + L.length + " dự án</span>" + pg + "</div>";
    }
    function veHs(h) {
        if (!h) return "<td style='text-align:center;color:var(--text-muted,#6b7280)'>—</td>";
        var ghi = [];
        if (h.HoSoChuaHT) ghi.push(h.HoSoChuaHT + " chưa hoàn thiện" + (h.HoSoQuaHan ? " (" + h.HoSoQuaHan + " quá hạn)" : ""));
        if (h.HoSoDenHan) ghi.push(h.HoSoDenHan + " sắp hết hạn");
        return "<td class='hs' style='text-align:center;white-space:nowrap' title='" + E(ghi.join(" · ") || "Hồ sơ đầy đủ") + "'><b>" + so(h.SoTep || 0) + "</b><small>tệp" +
            (h.HoSoQuaHan || h.HoSoDenHan ? " <i class='fas fa-exclamation-circle' style='color:var(--danger-color,#dc2626)' aria-hidden='true'></i>" : (h.HoSoChuaHT ? " <i class='fas fa-exclamation-circle' style='color:var(--warning-color,#d97706)' aria-hidden='true'></i>" : "")) + "</small></td>";
    }
    function veXuLy(L) {
        var nay = new Date(); nay.setHours(0, 0, 0, 0);
        var tre = L.filter(function (x) { return x.TrangThai === "TRE"; }), sap = L.filter(function (x) { return x.TrangThai === "SAP"; }),
            chua = L.filter(function (x) { return x.TrangThai !== "XONG" && !x.SoHopDong; }),
            hsChua = L.filter(function (x) { return hs[x.Id] && hs[x.Id].HoSoChuaHT; }),
            hsHan = L.filter(function (x) { return hs[x.Id] && hs[x.Id].HoSoDenHan; });
        function dong(icon, mau, ten, mang, tt) {
            return "<li data-th-tt='" + tt + "'" + (mang.length ? "" : " class='rong'") + "><i class='fas " + icon + "' style='color:" + mau + "' aria-hidden='true'></i><div><b>" + ten + " (" + mang.length + ")</b><small>" +
                E(mang.slice(0, 3).map(function (x) { return x.TenDuAn; }).join(", ") || "Không có") + "</small></div><span class='dem' style='background:color-mix(in srgb," + mau + " 12%,transparent);color:" + mau + "'>" + mang.length + "</span></li>";
        }
        var coHs = !$.isEmptyObject(hs), dk = coHs ? hsChua.length + hsHan.length : 0, cv = null, vbL = null;
        if (vb) { var idv = {}; L.forEach(function (x) { idv[x.Id] = 1; }); vbL = vb.filter(function (v) { return idv[v.DuAnId]; }); dk += vbL.length; }
        if (moc) { var id = {}; L.forEach(function (x) { id[x.Id] = 1; }); cv = moc.filter(function (m) { return id[m.DuAnId]; }).slice(0, 8); }
        var mocDa = L.filter(function (x) { if (x.TrangThai === "XONG" || !x.KetThuc) return false; var d = new Date(x.KetThuc); return d >= nay && (d - nay) / 864e5 <= 30; })
            .sort(function (a, b) { return new Date(a.KetThuc) - new Date(b.KetThuc); }).slice(0, 6);
        return "<div class='bcth-khoi' style='margin-bottom:12px'><h3><i class='fas fa-exclamation-triangle mr-1' style='color:var(--color-warning,#d97706)' aria-hidden='true'></i>Cần xử lý (" + (tre.length + sap.length + chua.length + dk) + ")</h3><ul class='bcth-muc'>" +
            dong("fa-clock", "var(--color-danger,#dc2626)", "Dự án quá hạn", tre, "TRE") + dong("fa-hourglass-half", "var(--color-warning,#d97706)", "Dự án sắp trễ", sap, "SAP") +
            (vbL ? "<li data-th-url='/QuanLyVanBanDen'" + (vbL.length ? "" : " class='rong'") + " title='Mở Văn bản đến để xử lý'><i class='fas fa-file-import' style='color:var(--color-warning,#d97706)' aria-hidden='true'></i><div><b>Văn bản đến hạn (" + vbL.length + ")</b><small>" +
                E(vbL.length ? "Cần xử lý trước " + ngay(vbL[0].Han) + " · " + vbL.slice(0, 2).map(function (v) { return v.Ten; }).join(", ") : "Không có") + "</small></div><span class='dem' style='background:color-mix(in srgb,var(--color-warning,#d97706) 12%,transparent);color:var(--color-warning,#d97706)'>" + vbL.length + "</span></li>" : "") +
            (coHs ? dong("fa-calendar-times", "var(--color-danger,#dc2626)", "Hồ sơ sắp hết hạn (30 ngày)", hsHan, "HSHAN") + dong("fa-folder-minus", "var(--color-warning,#d97706)", "Hồ sơ chưa hoàn thiện", hsChua, "HSCHUA") : "") +
            dong("fa-file-signature", "var(--chart-2,#8A70C1)", "Chưa có hợp đồng", chua, "") + "</ul></div>" +
            (cv ? "<div class='bcth-khoi' style='margin-bottom:12px'><h3><i class='fas fa-tasks mr-1' aria-hidden='true'></i>Mốc công việc sắp tới (30 ngày)</h3>" +
                (cv.length ? "<ul class='bcth-muc'>" + cv.map(function (m) { return "<li data-th-mo='" + E(m.DuAnId) + "' title='Mở báo cáo dự án'><i class='far fa-calendar-check' aria-hidden='true'></i><div><b style='font-size:13px;font-weight:600'>" + E(m.TenCongViec) + "</b><small>Hạn: " + ngay(m.Han) + " · " + E([m.MaDuAn || m.TenDuAn, m.NguoiThucHien].filter(function (v) { return v && $.trim(v); }).join(" · ")) + "</small></div></li>"; }).join("") + "</ul>"
                    : "<div class='bcth-trong' style='padding:24px 10px'>Không có việc đến hạn trong 30 ngày tới</div>") + "</div>" : "") +
            "<div class='bcth-khoi'><h3><i class='fas fa-calendar-alt mr-1' aria-hidden='true'></i>Mốc hoàn thành dự án (30 ngày)</h3>" +
            (mocDa.length ? "<ul class='bcth-muc'>" + mocDa.map(function (x) { return "<li data-th-mo='" + E(x.Id) + "'><i class='far fa-flag' aria-hidden='true'></i><div><b>" + E(x.TenDuAn) + "</b><small>Hạn: " + ngay(x.KetThuc) + " · " + E(x.NguoiPhuTrach || "") + "</small></div></li>"; }).join("") + "</ul>"
                : "<div class='bcth-trong' style='padding:24px 10px'>Không có mốc trong 30 ngày tới</div>") + "</div>";
    }
    function ve() {
        var L = loc(), $h = $("#bcthNoi");
        $h.find("[data-th='the']").html(veThe(L));
        $h.find("[data-th='bang']").html(veBang(L));
        $h.find("[data-th='xuly']").html(veXuLy(L));
        $h.find("[data-th='dem']").text(L.length);
        lap($h.find(".bcth-lap")[0]);
    }
    /* 13/12/2026 (chủ dự án «nội dung lấp đầy màn hình · nhiều hơn thì cuộn, bảng không thấp hơn 413px»): vùng bảng chính của tab cao tới đáy màn
       (cách chân trang 26px), dữ liệu dài cuộn trong bảng, đầu cột ghim; không dưới 413px; điện thoại giữ cao tự nhiên ≥ 413px. Dùng chung cho sb-baocao-ds.js. */
    function lap(el) {
        if (!el || !el.offsetParent) return;
        el.classList.add("bcth-lap"); el.style.height = "";
        if (w.matchMedia && w.matchMedia("(max-width:767.98px)").matches) { el.style.minHeight = "413px"; return; }
        var r = el.getBoundingClientRect(), k = el.closest(".bcth-khoi,.bcd-khoi"), duoi = k ? Math.max(0, k.getBoundingClientRect().bottom - r.bottom) : 0;
        var day = w.innerHeight, ft = document.querySelector(".main-footer");
        if (ft) { var c = getComputedStyle(ft); if (c.position === "fixed" && c.display !== "none") day = ft.getBoundingClientRect().top; }
        var cuon = w.scrollY || 0; for (var p = el.parentElement; p; p = p.parentElement) cuon += p.scrollTop || 0;
        el.style.height = Math.max(413, Math.floor(day - 26 - (r.top + cuon) - duoi)) + "px";
    }
    function lapHet() { $("#bctkWrap .bcth-lap:visible").each(function () { lap(this); }); }
    function nap() {
        $("#bcthNoi [data-th='bang']").html("<div class='bcth-cuon bcth-lap'><div class='bcth-trong'>Đang tải…</div></div>");
        $.ajax({ url: "/QuanLyCongViec/QldaDanhSach", type: "GET", dataType: "json", global: false, data: { tuNgay: st.tu || null, denNgay: st.den || null, tuKhoa: st.k || null } })
            .done(function (r) {
                if (!r || !r.IsSuccess) { ds = []; ve(); $("#bcthNoi [data-th='bang']").html("<div class='bcth-cuon bcth-lap'><div class='bcth-trong text-danger'>" + E((r && r.Message) || "Không tải được.") + "</div></div>"); return; }
                var D = r.Data || []; ds = (D[0] || []).map(function (x) { x.Id = String(x.Id).toLowerCase(); return x; });
                if (!lo) { lo = true; $("#bcthNoi [data-th-loc='ng']").append((D[2] || []).map(function (x) { return "<option value='" + E(String(x.Id).toLowerCase()) + "'>" + E(x.Ten) + "</option>"; }).join("")); }
                ve(); napHs();
            }).fail(function () { ds = []; ve(); $("#bcthNoi [data-th='bang']").html("<div class='bcth-cuon bcth-lap'><div class='bcth-trong text-danger'>Mất kết nối, hãy thử lại.</div></div>"); });
    }
    function napHs() {   // nguồn phụ: lỗi / chưa deploy BE → bỏ qua, màn vẫn như cũ
        $.ajax({ url: "/QuanLyCongViec/QldaBaoCaoTk", type: "GET", dataType: "json", global: false, data: { lenh: "tonghop", tuNgay: st.tu || null, denNgay: st.den || null } })
            .done(function (r) {
                if (!r || !r.IsSuccess || !$.isArray(r.Data)) return;
                hs = {}; (r.Data[0] || []).forEach(function (x) { hs[String(x.DuAnId).toLowerCase()] = x; });
                moc = (r.Data[1] || []).map(function (m) { m.DuAnId = String(m.DuAnId).toLowerCase(); return m; });
                // 13/12/2026 «Báo cáo tổng hợp»: tập 3 = văn bản đến hạn (sp_QLDA_BaoCaoThongKe bản 2); SP cũ chưa có tập 3 → không hiện mục
                vb = $.isArray(r.Data[2]) ? r.Data[2].map(function (v) { v.DuAnId = String(v.DuAnId).toLowerCase(); return v; }) : null;
                ve();
            });
    }
    function xuat() {
        var L = loc(), tien = ds.length && ds[0].XemTien, nayS = (function (d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); })(new Date());   // ngày theo giờ máy (toISOString là UTC → lệch ngày buổi sáng)
        var dau = ["STT", "Mã dự án", "Tên dự án", "Chủ đầu tư", "Người phụ trách", "Tiến độ %", "Kế hoạch %"].concat(tien ? ["Giá trị HĐ (đồng)"] : []).concat(["Số tệp hồ sơ", "Hồ sơ chưa hoàn thiện", "Hồ sơ sắp hết hạn", "Hạn", "Trạng thái"]);
        function hangDa(x, i) { var h = hs[x.Id] || {}; return [i + 1, x.MaDuAn, x.TenDuAn, x.ChuDauTu, x.NguoiPhuTrach, num(x.TienDo), num(x.KeHoach)].concat(tien ? [num(x.GiaTriHD)] : []).concat([num(h.SoTep), num(h.HoSoChuaHT), num(h.HoSoDenHan), ngay(x.KetThuc), (TT[x.TrangThai] || [""])[0]]); }
        function num(v) { return v == null || v === "" || isNaN(+v) ? null : +v; }
        // 13/12/2026: xuất .xlsx (kendo.ooxml + jszip đã nạp ở _Layout, như sb-bento.js); thiếu Kendo → CSV như cũ
        if (!(w.kendo && kendo.ooxml && kendo.ooxml.Workbook)) {
            var dong = [dau].concat(L.map(hangDa));
            var csv = "\ufeff" + dong.map(function (r) { return r.map(function (v) { v = v == null ? "" : String(v); return /[",\n;]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; }).join(","); }).join("\r\n");
            var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" })); a.download = "BaoCaoTongHop_" + nayS + ".csv";
            document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
            return;
        }
        var NEN = "#E8EEF7", nc = dau.length;
        function tieuDe(t, n) {
            var loc1 = [st.tu || st.den ? "Thời gian: " + (st.tu ? ngay(st.tu) : "…") + " – " + (st.den ? ngay(st.den) : "…") : "", st.k ? "Tìm: " + st.k : "",
                st.ng ? "Người phụ trách: " + $("#bcthNoi [data-th-loc='ng'] option:selected").text() : "", st.tt ? "Trạng thái: " + $("#bcthNoi [data-th-loc='tt'] option:selected").text() : ""].filter(Boolean).join(" · ");
            return [{ cells: [{ value: t, bold: true, fontSize: 14, colSpan: n }] },
                { cells: [{ value: "Xuất lúc " + new Date().toLocaleString("vi-VN") + (loc1 ? " · " + loc1 : ""), color: "#666666", colSpan: n }] }, { cells: [] }];
        }
        function hDau(a) { return { cells: a.map(function (v) { return { value: v, bold: true, background: NEN, wrap: true, vAlign: "center", borderBottom: { color: "#9CA3AF", size: 1 } }; }) }; }
        // Sheet 1 — tiến độ các dự án (đúng bộ lọc đang chọn)
        var iTien = tien ? 7 : -1;
        var r1 = tieuDe("Báo cáo tổng hợp — Tiến độ các dự án (" + L.length + " dự án)", nc).concat([hDau(dau)]).concat(L.map(function (x, i) {
            return { cells: hangDa(x, i).map(function (v, k) { return { value: v, format: k === iTien ? "#,##0" : (k === 5 || k === 6 ? "0.#" : undefined), color: k === nc - 1 && x.TrangThai === "TRE" ? "#B91C1C" : undefined }; }) };
        }));
        var c1 = [{ width: 44 }, { width: 110 }, { width: 300 }, { width: 200 }, { width: 160 }, { width: 70 }, { width: 76 }].concat(tien ? [{ width: 130 }] : []).concat([{ width: 80 }, { width: 100 }, { width: 100 }, { width: 86 }, { width: 110 }]);
        // Sheet 2 — cần xử lý (cùng tiêu chí khung «Cần xử lý»)
        var id = {}; L.forEach(function (x) { id[x.Id] = 1; });
        var r2 = tieuDe("Cần xử lý", 4).concat([hDau(["Nhóm", "Dự án", "Chi tiết", "Hạn"])]);
        function nhom(ten, mang, ct, han) { mang.forEach(function (x) { r2.push({ cells: [{ value: ten }, { value: x.TenDuAn || x.MaDuAn }, { value: ct ? ct(x) : "" }, { value: han ? han(x) : ngay(x.KetThuc) }] }); }); }
        nhom("Dự án quá hạn", L.filter(function (x) { return x.TrangThai === "TRE"; }), function (x) { return "Tiến độ " + so(x.TienDo) + "% · " + (x.NguoiPhuTrach || ""); });
        nhom("Dự án sắp trễ", L.filter(function (x) { return x.TrangThai === "SAP"; }), function (x) { return "Tiến độ " + so(x.TienDo) + "% · " + (x.NguoiPhuTrach || ""); });
        if (vb) vb.filter(function (v) { return id[v.DuAnId]; }).forEach(function (v) { r2.push({ cells: [{ value: "Văn bản đến hạn" }, { value: v.TenDuAn || v.MaDuAn }, { value: v.Ten || "" }, { value: ngay(v.Han) }] }); });
        nhom("Hồ sơ sắp hết hạn (30 ngày)", L.filter(function (x) { return hs[x.Id] && hs[x.Id].HoSoDenHan; }), function (x) { return hs[x.Id].HoSoDenHan + " hồ sơ"; }, function () { return ""; });
        nhom("Hồ sơ chưa hoàn thiện", L.filter(function (x) { return hs[x.Id] && hs[x.Id].HoSoChuaHT; }), function (x) { return hs[x.Id].HoSoChuaHT + " hồ sơ" + (hs[x.Id].HoSoQuaHan ? " (" + hs[x.Id].HoSoQuaHan + " quá hạn)" : ""); }, function () { return ""; });
        nhom("Chưa có hợp đồng", L.filter(function (x) { return x.TrangThai !== "XONG" && !x.SoHopDong; }), function (x) { return x.NguoiPhuTrach || ""; });
        if (r2.length === 4) r2.push({ cells: [{ value: "Không có việc cần xử lý", colSpan: 4, color: "#666666" }] });
        // Sheet 3 — mốc công việc 30 ngày tới
        var r3 = tieuDe("Mốc công việc sắp tới (30 ngày)", 4).concat([hDau(["Hạn", "Công việc", "Dự án", "Người thực hiện"])]);
        (moc || []).filter(function (m) { return id[m.DuAnId]; }).forEach(function (m) { r3.push({ cells: [{ value: ngay(m.Han) }, { value: m.TenCongViec }, { value: m.TenDuAn || m.MaDuAn }, { value: m.NguoiThucHien || "" }] }); });
        if (r3.length === 4) r3.push({ cells: [{ value: "Không có việc đến hạn trong 30 ngày tới", colSpan: 4, color: "#666666" }] });
        var wb = new kendo.ooxml.Workbook({ creator: "SmartBee", sheets: [
            { title: "Tiến độ dự án", columns: c1, rows: r1, freezePane: { rowSplit: 4 } },
            { title: "Cần xử lý", columns: [{ width: 190 }, { width: 300 }, { width: 300 }, { width: 90 }], rows: r2, freezePane: { rowSplit: 4 } },
            { title: "Mốc công việc", columns: [{ width: 90 }, { width: 340 }, { width: 300 }, { width: 180 }], rows: r3, freezePane: { rowSplit: 4 } }] });
        $.when(wb.toDataURLAsync ? wb.toDataURLAsync() : wb.toDataURL()).done(function (u) { kendo.saveAs({ dataURI: u, fileName: "BaoCaoTongHop_" + nayS + ".xlsx" }); });
    }
    function moBaoCao(id) {
        if (w.SBBaoCaoDS) { chuyenTab("baocao", "duan"); w.SBBaoCaoDS.moLap(id); return; }
        chuyenTab("baocao");
        var li = document.querySelector("#bctkDs li[data-id='" + id + "']");
        if (li) { li.click(); li.scrollIntoView({ block: "nearest" }); }
        else { var o = document.getElementById("bctkTim"); if (o) { var x = ds.filter(function (d) { return d.Id === id; })[0]; if (x) { o.value = x.MaDuAn || x.TenDuAn; o.dispatchEvent(new Event("input")); } } }
    }
    function chuyenTab(t, sub) {
        if (["tonghop", "baocao", "thongke"].indexOf(t) < 0) t = "tonghop";
        $(".bcth-tabs button").each(function () { var on = this.getAttribute("data-th-tab") === t; $(this).toggleClass("on", on).attr("aria-selected", on); });
        $("#bcthNoi").toggle(t === "tonghop");
        if (w.SBBaoCaoDS) w.SBBaoCaoDS.hien(t, sub); else $("#bctkBaoCao").toggle(t === "baocao");   // 11/12: tab Báo cáo / Thống kê do sb-baocao-ds.js
        setTimeout(lapHet, 30);
        try { history.replaceState(null, "", location.pathname + location.search + (t === "tonghop" ? "" : "#" + t)); } catch (e) { }
    }
    function khoiTao() {
        var $n = $("#bcthNoi"); if (!$n.length || $n.data("da")) return; $n.data("da", 1); css();
        var nam = new Date().getFullYear();
        st.tu = nam + "-01-01"; st.den = nam + "-12-31";
        $n.html("<div class='bcth-loc'>" +
            "<label>Dự án<input type='search' data-th-loc='k' placeholder='Tìm mã, tên, số HĐ, CĐT…' autocomplete='off'></label>" +
            "<label>Từ ngày<input type='date' data-th-loc='tu' value='" + st.tu + "'></label>" +
            "<label>Đến ngày<input type='date' data-th-loc='den' value='" + st.den + "'></label>" +
            "<label>Người phụ trách<select data-th-loc='ng'><option value=''>Tất cả</option></select></label>" +
            "<label>Trạng thái dự án<select data-th-loc='tt'><option value=''>Tất cả</option><option value='DANGTH'>Đang thực hiện</option><option value='TRE'>Quá hạn</option><option value='SAP'>Sắp trễ</option><option value='DUNG'>Đúng tiến độ</option><option value='XONG'>Hoàn thành</option><option value='HSCHUA'>Hồ sơ chưa hoàn thiện</option><option value='HSHAN'>Hồ sơ sắp hết hạn</option></select></label>" +
            "<button type='button' class='bcth-xuat' data-th-xuat title='Tải về Excel (.xlsx) theo bộ lọc đang chọn'><i class='fas fa-file-excel' aria-hidden='true'></i>Xuất báo cáo</button></div>" +
            "<div class='bcth-the' data-th='the'></div>" +
            "<div class='bcth-bo'><div class='bcth-khoi'><h3><i class='fas fa-layer-group mr-1' aria-hidden='true'></i>Tiến độ các dự án (<span data-th='dem'>0</span> dự án)</h3><div data-th='bang'></div></div><div data-th='xuly'></div></div>");
        $n.on("input", "[data-th-loc='k']", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { st.k = $.trim(v); st.trang = 1; nap(); }, 350); })
            .on("change", "input[type=date][data-th-loc]", function () { st[this.getAttribute("data-th-loc")] = this.value; st.trang = 1; nap(); })
            .on("change", "select[data-th-loc]", function () { st[this.getAttribute("data-th-loc")] = this.value; st.trang = 1; ve(); })
            .on("click", "[data-th-tr]", function () { st.trang = +this.getAttribute("data-th-tr"); ve(); })
            .on("click", "[data-th-tt]", function () { var t = this.getAttribute("data-th-tt"); if (!t) return; st.tt = t; st.trang = 1; $n.find("[data-th-loc='tt']").val(t); ve(); })
            .on("click", "[data-th-url]", function () { location.href = this.getAttribute("data-th-url"); })
            .on("click", "tr[data-id],[data-th-mo]", function () { moBaoCao(this.getAttribute("data-id") || this.getAttribute("data-th-mo")); })
            .on("click", "[data-th-xuat]", xuat);
        $(document).on("click", ".bcth-tabs button", function () { chuyenTab(this.getAttribute("data-th-tab")); });
        chuyenTab((/^#(baocao|thongke)/.exec(location.hash) || [])[1] || "tonghop");
        nap();
    }
    $(khoiTao);
    var henLap = null; $(w).on("resize", function () { clearTimeout(henLap); henLap = setTimeout(lapHet, 120); });
    w.SBBaoCaoTongHop = { nap: nap }; w.SBBcthLap = lap;
})(window, window.jQuery);
