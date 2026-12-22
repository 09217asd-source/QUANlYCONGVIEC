/* SBDT — Điểm đánh giá tháng · điểm tích luỹ · thưởng cuối năm (Phase 20, 30/11/2026)
   API: POST /ThongTinNhanSu/DtApi/{id} (JSON) → BE api/diemthang/{id}.
   - SBDT.trang(el): màn đầy đủ (Của tôi · Bảng điểm tháng · Chấm điểm · Khiếu nại · Thưởng cuối năm · Thang điểm)
   - SBDT.the(el, {gon:true}): thẻ "Điểm của tôi" gắn ở Quản lý công việc, Duyệt giờ công, trang chủ…
   Quy trình công khai: Hướng dẫn › Quy trình nội bộ › "Quy trình đánh giá nhân viên hằng tháng & điểm tích luỹ". */
(function () {
    "use strict";
    var HD = "/Home/HuongDan?nhom=" + encodeURIComponent("Quy trình nội bộ");
    var HD_KPI = "/Home/HuongDan?ma=kpi-diem-tichluy-cho-moi-nguoi";   // 11/12/2026: bài đọc nhanh KPI & điểm tích luỹ cho mọi người (HETHONG_HUONGDAN)
    var QUYCHE = "/ThongTinNhanSu/QuyCheKPI"; // 08/12/2026: trang Quy chế Lương–Thưởng & cách tính KPI (công khai, chỉ đọc)
    function api(id, d) {
        return fetch("/ThongTinNhanSu/DtApi/" + id, { method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(d || {}) })
            .then(function (r) { return r.json(); }).then(function (j) { if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || "Lỗi máy chủ"); return j.Data; });
    }
    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n, k) { n = Number(n || 0); return n.toLocaleString("vi-VN", { maximumFractionDigits: k == null ? 1 : k }); }
    function tien(n) { return Math.round(Number(n || 0)).toLocaleString("vi-VN") + " đ"; }
    function bao(m, loi) { if (window[loi ? "showErrorNotify" : "showSuccessNotify"]) window[loi ? "showErrorNotify" : "showSuccessNotify"](m); else alert(m); }
    var MAU = { A: "#15803d", B: "#2563eb", C: "#0f766e", D: "#b45309", F: "#b91c1c" };
    // 11/12/2026: dòng giải thích điểm tích luỹ của trưởng phòng / người phụ trách (ChiTietJson.TruongPhong do sp_DIEMTHANG_Tinh ghi)
    function tpDong(ct) {
        var t = ct && ct.TruongPhong; if (!t || !(t.GioQuanLy > 0)) return "";
        return '<br><span title="Giờ quản lý = bình quân giờ đã duyệt của 1 nhân viên phụ trách × hệ số chức danh; không thấp hơn nhân viên cao nhất × 1,01. Xem hướng dẫn mục 5a.">Phụ trách ' + so(t.SoNhanVien, 0) + ' NV: +' + so(t.GioQuanLy) + ' h quản lý' +
            (t.ApDungSan ? ' <span class="dt-mu">(theo mức sàn: cao hơn nhân viên cao nhất)</span>' : ' = ' + so(t.GioBinhQuan1Nguoi) + ' h/NV × ' + so(t.HeSoChucDanh || 1, 2)) +
            (t.TyLeDaDuyet != null && t.TyLeDaDuyet < 0.999 ? ' · <span class="dt-am" title="Giờ nhân viên chưa duyệt không tính vào bình quân — duyệt giờ công để tăng phần quản lý">giờ NV mới duyệt ' + so(t.TyLeDaDuyet * 100, 0) + '%</span>' : '') + '</span>';
    }
    function loai(x, ten) { if (!x) return '<span class="dt-xl dt-xl0">—</span>'; return '<span class="dt-xl" style="background:' + (MAU[x] || "#6b7280") + '" title="' + e(ten || "") + '">' + e(x) + "</span>"; }
    var TEN_SL = { DungHan: "Đúng hạn", SomHan: "Sớm hạn", Tre13: "Trễ 1–3 ngày", Tre3: "Trễ > 3 ngày", KhongLoi: "Không lỗi", OT: "Có OT", TraVe: "Bị trả về", QuaHan: "Quá hạn không báo cáo", NoiQuy: "Vi phạm nội quy", NgayNghi: "Ngày nghỉ", CcNgayDu: "Ngày đủ giờ", CcNgayThieu: "Ngày thiếu giờ", SoXetKL: "Việc xét «Không lỗi»" };
    var CSS = ".dt{--bd:var(--bs-border-color,#e5e7eb);--mu:#6b7280;font-size:13px}.dt *{box-sizing:border-box}" +
        ".dt-tabs{display:flex;gap:4px;flex-wrap:wrap;border-bottom:1px solid var(--bd);margin-bottom:12px}.dt-tabs button{border:0;background:none;padding:8px 12px;font-weight:600;color:var(--mu);border-bottom:2px solid transparent}.dt-tabs button.on{color:var(--primary-color,#4f46e5);border-bottom-color:currentColor}" +
        ".dt-the{border:1px solid var(--bd);border-radius:14px;background:var(--bg-color-white,#fff);padding:14px 16px;margin-bottom:12px}.dt-the h4{font-size:14px;margin:0 0 10px;display:flex;align-items:center;gap:8px}" +
        ".dt-kpi{display:grid;grid-template-columns:repeat(auto-fit,minmax(130px,1fr));gap:10px}.dt-kpi>div{border:1px solid var(--bd);border-radius:12px;padding:10px 12px}.dt-kpi b{display:block;font-size:20px;font-variant-numeric:tabular-nums}.dt-kpi small{color:var(--mu)}" +
        ".dt-xl{display:inline-flex;align-items:center;justify-content:center;min-width:26px;height:22px;padding:0 6px;border-radius:6px;color:#fff;font-weight:700;font-size:12px}.dt-xl0{background:#e5e7eb;color:#6b7280}" +
        ".dt table{width:100%;border-collapse:collapse}.dt th{font-size:11.5px;color:#4b5563;background:#f7f8fa;text-align:left;padding:6px 8px;border-bottom:1px solid var(--bd);white-space:nowrap}.dt td{padding:6px 8px;border-bottom:1px solid #f1f3f6;vertical-align:top}.dt .so{text-align:right;font-variant-numeric:tabular-nums;white-space:nowrap}" +
        ".dt-bar{display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin-bottom:10px}.dt-bar select,.dt-bar input,.dt-f select,.dt-f input,.dt-f textarea{height:32px;border:1px solid #d6dbe3;border-radius:8px;padding:0 8px;font-size:13px;background:#fff}.dt-f textarea{height:auto;padding:6px 8px;width:100%}" +
        ".dt-f{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:8px 10px;align-items:end}.dt-f label{display:flex;flex-direction:column;gap:3px;font-size:11.5px;color:var(--mu)}" +
        ".dt-chip{display:inline-flex;gap:6px;align-items:center;border:1px solid var(--bd);border-radius:999px;padding:4px 10px;font-size:12px;background:#fff}.dt-mu{color:var(--mu)}.dt-am{color:#b91c1c}.dt-duong{color:#15803d}" +
        ".dt-cot{display:flex;gap:4px;align-items:flex-end;height:64px}.dt-cot span{flex:1;background:#c7d2fe;border-radius:4px 4px 0 0;position:relative;min-width:10px}.dt-cot span i{position:absolute;bottom:-16px;left:0;right:0;text-align:center;font-style:normal;font-size:10px;color:var(--mu)}" +
        ".dt-luuy{font-size:13px;line-height:1.5;color:var(--text-color,#4b5563);background:var(--primary-color-soft,#f6f9ff);border:1px solid var(--border-color,#e5e9ef);border-radius:10px;padding:8px 12px;margin:0 0 12px}.dt-luuy i{color:var(--primary-color,#4f46e5)}" +
        ".dt th[data-sx],.dt th.dt-sx{cursor:pointer;user-select:none;white-space:nowrap}.dt th[data-sx]:hover,.dt th.dt-sx:hover{color:var(--primary-color,#2563eb)}.dt th .dt-mui{font-size:10px;margin-left:3px;opacity:.85}" +
        ".dt-rong{padding:24px;text-align:center;color:var(--mu)}.dt-gon .dt-kpi b{font-size:16px}" +
        ".dt-sua{display:inline-block;font-size:10.5px;font-weight:600;color:#92400e;background:#fef3c7;border-radius:4px;padding:0 5px;margin-left:4px;cursor:help}" +
        ".dt-ov{position:fixed;inset:0;background:rgba(15,23,42,.35);z-index:1060;display:flex;justify-content:flex-end}.dt-hop{background:#fff;width:min(620px,96vw);height:100%;overflow:auto;padding:16px 18px;box-shadow:-10px 0 30px rgba(0,0,0,.15)}.dt-hop h3{font-size:16px;margin:0 0 4px}" +
        /* 10/12/2026: tab Toàn công ty */
        ".dt-cty-so{display:grid;grid-template-columns:repeat(auto-fit,minmax(130px,1fr));gap:8px;margin-bottom:12px}.dt-cty-o{border:1px solid var(--bd);border-radius:10px;padding:10px 12px;background:var(--bg-color-white,#fff);display:flex;flex-direction:column;gap:2px}.dt-cty-o small{font-size:12px;color:var(--mu)}.dt-cty-o b{font-size:20px;font-variant-numeric:tabular-nums}" +
        ".dt-cty-bd{display:grid;grid-template-columns:repeat(12,minmax(28px,1fr));gap:6px;align-items:end;min-height:190px;overflow-x:auto}.dt-cty-cot{border:0;background:none;padding:0;min-height:0;display:flex;flex-direction:column;align-items:stretch;gap:4px;cursor:pointer}.dt-cty-gt{font-size:12px;text-align:center;font-variant-numeric:tabular-nums;min-height:16px}.dt-cty-ong{height:150px;display:flex;align-items:flex-end;border-bottom:1px solid var(--bd)}.dt-cty-ong i{display:block;width:100%;background:var(--primary-color,#4f46e5);opacity:.55;border-radius:4px 4px 0 0}.dt-cty-cot:hover .dt-cty-ong i,.dt-cty-cot.on .dt-cty-ong i{opacity:1}.dt-cty-th{font-size:12px;text-align:center;color:var(--mu)}.dt-cty-cot.on .dt-cty-th{color:var(--primary-color,#4f46e5);font-weight:600}" +
        ".dt-nut-td{border:0;background:none;padding:0;font-size:12px;font-weight:500;color:var(--primary-color,#4f46e5);cursor:pointer;min-height:0}.dt-nut-td:hover{text-decoration:underline}.dt-the h4{flex-wrap:wrap}.dt-the-lk{margin-left:auto;display:inline-flex;gap:14px;align-items:center;white-space:nowrap}.dt-the-lk>*{white-space:nowrap}.dt-the-lk i{margin-right:5px}.dt-tdb td:last-child,.dt-tdb th:not(:first-child),.dt-tdb td.so{white-space:nowrap}@media (max-width:767.98px){.dt-the-lk{flex-basis:100%;margin-left:0;gap:18px}.dt-the-lk>*{min-height:40px;display:inline-flex;align-items:center}}.dt-tdh{font-size:13.5px;font-weight:700;margin:14px 0 6px}.dt-ds{margin:0;padding-left:18px;font-size:13px;line-height:1.55}";
    /* 11/12/2026: lý do từng khoản trừ + tab «Chấm công dự án» (trừ điểm người quản lý chấm công dự án) */
    CSS += ".dt-lydo{margin:4px 0 0;padding-left:18px;font-size:12px;line-height:1.45;color:var(--mu)}.dt-lydo li{margin:1px 0}.dt-lydo-them{list-style:none;margin-left:-18px}" +
        ".dt-cc{overflow:auto;min-height:443px}.dt-cc-rong{min-height:413px;display:flex;align-items:center;justify-content:center}.dt-cc table{min-width:760px}.dt-cc td.o{text-align:center;padding:4px 3px}.dt-cc-o{border:0;background:none;padding:2px 4px;border-radius:6px;min-height:0;line-height:1.2;cursor:pointer;font-variant-numeric:tabular-nums}.dt-cc-o:hover{background:var(--primary-color-soft,#eef2ff)}.dt-cc-o b{display:block;font-size:13px}.dt-cc-o small{font-size:11px;color:var(--mu)}" +
        ".dt-canh{color:#b45309;font-weight:700}.dt-moc input[type=date]{height:32px;border:1px solid #d6dbe3;border-radius:8px;padding:0 4px;font-size:13px;width:128px}.dt-moc th,.dt-moc td{padding:6px 5px}.dt-moc td{vertical-align:middle}.dt-moc td:first-child{min-width:172px}.dt-moc .k-datepicker.sb-ngayvi{width:142px!important;min-width:0}.dt-moc .dt-nut-td,.dt-moc .dt-chip{white-space:nowrap}" +
        ".dt-ly-ov{z-index:1075;justify-content:center;align-items:center}.dt-ly{background:#fff;border-radius:10px;width:min(440px,94vw);padding:14px 16px;box-shadow:0 12px 40px rgba(0,0,0,.2)}.dt-ly-dau{display:flex;align-items:flex-start;gap:8px}.dt-ly-dau h3{flex:1;font-size:15px;margin:0 0 10px}.dt-ly-dau .dt-x{border:0;background:none;font-size:16px;min-width:36px;min-height:36px;cursor:pointer;color:#64748b}.dt-ly-nhan{display:block;font-size:13px;font-weight:600}.dt-ly-nhan textarea{display:block;width:100%;margin-top:6px;border:1px solid #d6dbe3;border-radius:8px;padding:8px;font-size:14px;font-weight:400;resize:vertical}.dt-ly-nhan input{display:block;width:100%;margin:6px 0 8px;height:41px;border:1px solid #d6dbe3;border-radius:8px;padding:0 10px;font-size:14px;font-weight:400}.dt-ly-goiy{display:flex;flex-wrap:wrap;gap:8px;margin-top:8px}.dt-ly-goiy button{min-height:36px;padding:0 12px;border:1px solid #d6dbe3;border-radius:18px;background:#f8fafc;font-size:13px;cursor:pointer}.dt-ly-goiy button:hover{border-color:var(--primary-color,#4f46e5);color:var(--primary-color,#4f46e5)}.dt-ly-mota{font-size:13px;color:#475569;margin:-4px 0 10px;line-height:1.5}.dt-ly-loi{color:#b91c1c;font-size:12.5px;margin-top:4px}.dt-ly-nut{display:flex;justify-content:flex-end;gap:8px;margin-top:12px}.dt-ly-b{min-height:41px;min-width:max-content;padding:0 16px;border-radius:8px;border:1px solid #d6dbe3;background:#fff;font-weight:600;cursor:pointer}.dt-ly-ok{color:var(--primary-color,#4f46e5);border-color:var(--primary-color,#4f46e5)}@media (max-width:767.98px){.dt-ly-ov{align-items:flex-end}.dt-ly{width:100vw;border-radius:10px 10px 0 0}.dt-ly-nut>*{flex:1}}";
    function css() { if (!document.getElementById("sbdt-css")) { var s = document.createElement("style"); s.id = "sbdt-css"; s.textContent = CSS; document.head.appendChild(s); } }

    /* ---------- Thẻ "Điểm của tôi" (gắn ở nhiều màn) ---------- */
    function the(el, o) {
        o = o || {}; css(); if (typeof el === "string") el = document.querySelector(el); if (!el) return;
        el.classList.add("dt"); if (o.gon) el.classList.add("dt-gon");
        el.innerHTML = '<div class="dt-the"><div class="dt-rong">Đang tải điểm của bạn…</div></div>';
        return api("cua-toi", { Nam: o.nam, Thang: o.thang, TaiKhoanId: o.taiKhoanId }).then(function (d) {
            var t = d.ThongKe || {}, c = d.ChiTietThang || {}, ct = c.ChiTietJson || {}, sl = ct.SoLieu || {}, td = (d.ThangDiem && d.ThangDiem.ThamSoJson) || {};
            var xl = (td.xepLoai || []).filter(function (x) { return x.ma === (c.XepLoai || t.XepLoaiThangNay); })[0];
            var thang = (t.CacThang || []); var max = Math.max.apply(null, [1].concat(thang.map(function (x) { return x.DiemTichLuy || 0; })));
            var h = '<div class="dt-the"><h4><span><i class="fas fa-medal"></i> Điểm đánh giá & tích luỹ — tháng ' + (d.Thang || o.thang || new Date().getMonth() + 1) + "/" + (d.Nam || o.nam || new Date().getFullYear()) + "</span>" +
                (c.TrangThai === 1 ? ' <span class="dt-chip">Đã chốt</span>' : ' <span class="dt-chip dt-mu">Tạm tính theo thời gian thực</span>') +
                '<span class="dt-the-lk"><button type="button" class="dt-nut-td" data-xtd title="Xem thang điểm đang áp dụng cho tháng này (chỉ đọc)"><i class="fas fa-list-ol"></i> Thang điểm</button>' +
                '<button type="button" class="dt-nut-td" data-xthuong title="Thưởng dự án đã công khai cho bạn"><i class="fas fa-gift"></i> Thưởng của tôi</button>' +
                '<a href="' + QUYCHE + '" target="_blank" rel="noopener" style="font-size:12px;font-weight:500" title="Trang quy chế: cách tính Giờ công hiệu suất, điểm đánh giá & chia thưởng"><i class="fas fa-scroll"></i> Chi tiết quy chế</a>' +
                '<a href="' + HD + '" target="_blank" rel="noopener" style="font-size:12px;font-weight:500"><i class="far fa-question-circle"></i> Xem quy trình</a></span></h4>' +
                // 03/12/2026: tài khoản · phòng ban · công ty
                (d.NguoiDung ? '<div class="dt-mu" style="font-size:13px;margin:-4px 0 10px;display:flex;flex-wrap:wrap;gap:4px 14px">' +
                    '<span><i class="far fa-user"></i> ' + e(d.NguoiDung.HoTen || "") + (d.NguoiDung.UserName ? " (" + e(d.NguoiDung.UserName) + ")" : "") + '</span>' +
                    (d.NguoiDung.ChucVu ? '<span><i class="far fa-id-badge"></i> ' + e(d.NguoiDung.ChucVu) + '</span>' : "") +
                    '<span><i class="fas fa-sitemap"></i> ' + e(d.NguoiDung.PhongBan || "Chưa gán phòng ban") + '</span>' +
                    (d.NguoiDung.CongTy ? '<span><i class="far fa-building"></i> ' + e(d.NguoiDung.CongTy) + '</span>' : "") + '</div>' : "") +
                // 03/12/2026: lưu ý mục đích — để người dùng hiểu điểm tích luỹ dùng để làm gì
                '<div class="dt-luuy"><i class="fas fa-info-circle"></i> <b>Điểm tích luỹ dùng để quy đổi thưởng cuối năm.</b> Mỗi tháng: tích luỹ = giờ công đã duyệt × điểm đánh giá tháng ÷ 100. Cuối năm, quỹ thưởng (trích từ lợi nhuận dự án) được chia theo tỷ lệ điểm tích luỹ của từng người — làm đúng hạn, ít lỗi, giờ công được duyệt càng nhiều thì phần thưởng càng lớn.</div>' +
                '<div class="dt-kpi">' +
                "<div><small>Điểm tháng" + (ct.DiemGocTinh != null && Math.abs(ct.DiemGocTinh - c.Diem) > 0.001 ? ' <span class="dt-sua" title="Hệ thống tính: ' + so(ct.DiemGocTinh, 2) + '">đã điều chỉnh</span>' : "") + "</small><b>" + (c.Diem != null ? so(c.Diem, 2) : "—") + " " + loai(c.XepLoai, xl && xl.ten) + "</b><small>" + e(xl ? xl.ten + " · " + (xl.heQua || "") : "") + "</small></div>" +
                "<div><small>Giờ công đã duyệt tháng này</small><b>" + so(c.GioCong) + " h</b><small>" + (sl.GioChoDuyet ? '<span class="dt-am">' + so(sl.GioChoDuyet) + " h chờ duyệt</span>" : "") + "</small></div>" +
                "<div><small>Tích luỹ tháng này</small><b>" + so(c.DiemTichLuy) + '</b><small>= ' + (ct.GioQD != null && Math.abs(ct.GioQD - (c.GioCong || 0)) > 0.001 ? '<span title="Giờ nhân hệ số sao Độ khó của từng việc">' + so(ct.GioQD) + " giờ quy đổi (độ khó)</span>" : "giờ") + ' × ' + so(c.HeSo || 1, 2) + (ct.TangCa ? '<br><span title="Giờ tăng ca tính tích luỹ: chỉ ngày khớp chấm công, tối đa ' + (ct.TangCa.TranGio != null ? so(ct.TangCa.TranGio, 0) + ' giờ/tháng' : 'không giới hạn') + ', ngày nghỉ × ' + so(ct.TangCa.HeSoNgayNghi || 1, 2) + '">Tăng ca: khai ' + so(ct.TangCa.OtKhai) + ' h, tính ' + so(ct.TangCa.OtTinh) + ' h' +
                    (ct.TangCa.OtKhongKhop ? ' · <span class="dt-am">' + so(ct.TangCa.OtKhongKhop) + ' h chưa khớp chấm công</span>' : '') + (ct.TangCa.OtVuotTran ? ' · <span class="dt-am">' + so(ct.TangCa.OtVuotTran) + ' h vượt trần</span>' : '') + '</span>' : '') + tpDong(ct) + "</small></div>" +   // 06/12/2026: giờ quy đổi theo sao Độ khó · 10/12: dòng tăng ca
                "<div><small>Tích luỹ năm " + (d.Nam || o.nam || new Date().getFullYear()) + "</small><b>" + so(t.TichLuyNam) + "</b><small>" + (t.XepHangTichLuy ? "Hạng " + t.XepHangTichLuy + "/" + (t.SoNguoi || "?") : "") + "</small></div>" +
                "</div>";
            if (!o.gon) {
                h += '<div style="display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:14px;margin-top:12px">' +
                    "<div><div class='dt-mu' style='margin-bottom:4px'>Cộng / trừ tháng này</div><table><tbody>" +
                    ((ct.TieuChi || []).map(function (x) { var ten = tenTieuChi(td, x.Ma, x.Nhom); return "<tr" + (x.Nhom === "TRU" ? ' data-tru="' + e(x.Ma) + '"' : "") + "><td>" + e(ten) + (x.SoLan ? ' <span class="dt-mu">× ' + so(x.SoLan, 0) + "</span>" : "") + (x.DaSua ? ' <span class="dt-sua" title="Lãnh đạo phòng đã điều chỉnh — hệ thống tính: ' + so(x.Goc, 2) + '">đã điều chỉnh</span>' : "") + '</td><td class="so ' + (x.Nhom === "CONG" ? "dt-duong" : "dt-am") + '">' + (x.Nhom === "CONG" ? "+" : "−") + so(x.Diem, 2) + "</td></tr>"; }).join("") +
                    (ct.PhuLuc || []).map(function (x) { return "<tr><td>Phụ lục I · " + e(tenPhuLuc(td, x.TieuChi)) + '</td><td class="so ' + (x.Diem >= 0 ? "dt-duong" : "dt-am") + '">' + (x.Diem >= 0 ? "+" : "") + so(x.Diem, 2) + "</td></tr>"; }).join("") ||
                    '<tr><td class="dt-mu" colspan="2">Chưa có cộng/trừ — giữ 100 điểm.</td></tr>') + "</tbody></table></div>" +
                    "<div><div class='dt-mu' style='margin-bottom:4px'>Tích luỹ theo tháng</div><div class='dt-cot'>" +
                    thang.map(function (x) { return '<span title="T' + x.Thang + ": " + so(x.DiemTichLuy) + " · " + so(x.Diem, 2) + " điểm (" + (x.XepLoai || "") + ')" style="height:' + Math.max(4, Math.round((x.DiemTichLuy || 0) * 60 / max)) + 'px"><i>' + x.Thang + "</i></span>"; }).join("") +
                    "</div><div style='height:18px'></div><div class='dt-mu'>" + Object.keys(TEN_SL).filter(function (k) { return sl[k]; }).map(function (k) { return TEN_SL[k] + ": <b>" + so(sl[k], 0) + "</b>"; }).join(" · ") + "</div></div></div>";
                if (c.TrangThai === 1 && c.HanKhieuNai && new Date(c.HanKhieuNai) >= new Date(new Date().toDateString()) && c.TaiKhoanId !== null)
                    h += '<div style="margin-top:10px"><button type="button" class="btn btn-outline-secondary btn-sm" data-kn="' + c.Id + '"><i class="far fa-comment-dots"></i> Khiếu nại điểm tháng (hạn ' + new Date(c.HanKhieuNai).toLocaleDateString("vi-VN") + ")</button></div>";
            }
            el.innerHTML = h + "</div>";
            if (!o.gon) ganLyDo(el, td, { TaiKhoanId: o.taiKhoanId, Nam: d.Nam || o.nam, Thang: d.Thang || o.thang });   // 11/12: lý do từng khoản trừ
            var bt = el.querySelector("[data-xtd]"); if (bt) bt.onclick = function () { xemThangDiem(d); };   // 06/12: thang điểm công khai, chỉ đọc
            var btw = el.querySelector("[data-xthuong]"); if (btw) btw.onclick = thuongCuaToi;   // 08/12: thưởng dự án đã công khai cho tôi + nhân viên của tôi
            var b = el.querySelector("[data-kn]");
            if (b) b.onclick = function () { hoiLyDo("Khiếu nại điểm tháng", { batBuoc: true, nhan: "Nội dung khiếu nại (lý do, việc liên quan)", nutOk: "Gửi khiếu nại", goiYs: ["Thiếu giờ công đã làm", "Ngày nghỉ có phép", "Sai số chấm công"] }, function (nd) { api("khieu-nai", { Loai: "GUI", Id: b.getAttribute("data-kn"), NoiDung: nd }).then(function () { bao("Đã gửi khiếu nại, quản lý sẽ xem xét."); }).catch(function (x) { bao(x.message, 1); }); }); };
            return d;
        }).catch(function (x) { el.innerHTML = '<div class="dt-the"><div class="dt-rong">' + e(x.message) + "</div></div>"; });
    }
    /* ---------- 06/12/2026: Thang điểm CÔNG KHAI (chỉ đọc) — mọi người đăng nhập xem từ thẻ «Điểm của tôi»; dữ liệu = d.ThangDiem của api cua-toi (phiên bản áp dụng cho tháng đang xem). Sửa: Cấu hình chung / Điểm đánh giá › Thang điểm (ceo, quản trị). ---------- */
    var TEN_NGUON = { TUDONG: "Tự động", CHAMTAY: "Chấm tay", CHAMCONG: "Chấm công", CUOITHANG: "Việc cuối tháng", CHUYENCAN: "Chuyên cần (ngày)", CHAMCONG_CTY: "Chấm công tại công ty", CHAMCONG_DUAN: "Chấm công dự án" };   // 11/12: + 2 nguồn thiếu chấm công
    function xemThangDiem(d) {
        css(); var tdv = d.ThangDiem || {}, td = tdv.ThamSoJson || {}; if (typeof td === "string") { try { td = JSON.parse(td); } catch (x) { td = {}; } }
        var ov = document.createElement("div"); ov.className = "dt-ov dt"; ov.setAttribute("role", "dialog"); ov.setAttribute("aria-label", "Thang điểm đánh giá");
        function dong() { ov.remove(); document.removeEventListener("keydown", phim); }
        function phim(ev) { if (ev.key === "Escape") dong(); }
        ov.onclick = function (ev) { if (ev.target === ov) dong(); }; document.addEventListener("keydown", phim);
        var cc = td.chuyenCan || {}, ccC = (td.cong || []).filter(function (x) { return x.ma === "CHUYENCAN"; })[0], ccT = (td.tru || []).filter(function (x) { return x.ma === "CHUYENCAN"; })[0];
        function bang(l, dau) {
            l = (l || []).filter(function (x) { return x.ma !== "CHUYENCAN"; });
            return l.length ? "<table class='dt-tdb'><thead><tr><th>Tiêu chí</th><th class='so'>Điểm</th><th class='so'>Trần/tháng</th><th>Nguồn</th></tr></thead><tbody>" + l.map(function (x) {
                var dm = x.diemMucDo ? " <span class='dt-mu'>(" + Object.keys(x.diemMucDo).map(function (k) { return "mức " + k + ": " + dau + so(x.diemMucDo[k], 2); }).join(", ") + ")</span>" : "";
                return "<tr><td>" + e(x.ten || x.ma) + dm + "</td><td class='so " + (dau === "+" ? "dt-duong" : "dt-am") + "'>" + dau + so(x.diem, 2) + "</td><td class='so'>" + (x.tran == null ? "<span class='dt-mu'>—</span>" : dau + so(x.tran, 2)) + "</td><td>" + e(TEN_NGUON[x.nguon] || x.nguon || "") + "</td></tr>";
            }).join("") + "</tbody></table>" : "<div class='dt-mu'>Không có tiêu chí.</div>";
        }
        // 10/12/2026 giảm áp lực nhập việc: thang điểm có $.chuyenCan.khongTru / khongHanGhi (hoặc điểm trừ 0 / ân hạn ≥ 30 ngày)
        var ccKhongTru = !!(cc && (cc.khongTru || (ccT && ccT.diem === 0))), ccKhongHan = !!(cc && (cc.khongHanGhi || cc.anHanGio >= 720));
        var xl = (td.xepLoai || []).slice().sort(function (a, b) { return (b.tu || 0) - (a.tu || 0); });
        var tl = td.tichLuy || {}, mt = td.mienTru || {};
        var h = '<div style="display:flex;align-items:flex-start;gap:8px"><div style="flex:1"><h3><i class="fas fa-list-ol"></i> Thang điểm đánh giá & tích luỹ</h3><div class="dt-mu">Áp dụng cho tháng ' + (d.Thang || "") + "/" + (d.Nam || "") +
            (tdv.PhienBan ? " · phiên bản " + tdv.PhienBan : "") + (tdv.HieuLucTu ? " · hiệu lực từ " + new Date(tdv.HieuLucTu).toLocaleDateString("vi-VN") : "") + ' · <i>chỉ xem</i></div></div><button type="button" class="btn btn-light btn-sm" data-dong aria-label="Đóng">✕</button></div>';
        if (!tdv.ThamSoJson) h += "<div class='dt-rong'>Chưa có thang điểm cho tháng này.</div>";
        else {
            h += '<div class="dt-kpi" style="margin:12px 0"><div><small>Điểm gốc mỗi tháng</small><b>' + so(td.diemGoc == null ? 100 : td.diemGoc, 0) + "</b></div>" +
                "<div><small>Cộng tối đa (chất lượng/tiến độ)</small><b>+" + so(td.tranCong == null ? 20 : td.tranCong, 0) + "</b><small>" + (td.chuanHoa === "TYLE" ? "chuẩn hoá theo tỷ lệ việc đạt" : "cộng theo số lần") + "</small></div>" +
                (cc.bat ? "<div><small>Chuyên cần giờ công</small><b>" + (ccKhongTru ? "+" : "±") + so((ccC && ccC.diem) || 1, 0) + "/ngày</b><small>cộng tối đa +" + so((ccC && ccC.tran) || 10, 0) + " (tính riêng)" + (ccKhongTru ? " · thiếu giờ không trừ" : "") + "</small></div>" : "") + "</div>" +
                "<h5 class='dt-tdh'>Tiêu chí cộng</h5>" + bang(td.cong, "+") +
                "<h5 class='dt-tdh'>Tiêu chí trừ</h5>" + bang(td.tru, "−");
            if (cc.bat) h += "<h5 class='dt-tdh'>Chuyên cần giờ công theo ngày</h5><ul class='dt-ds'>" +
                "<li>Cuối mỗi ngày làm việc: tổng giờ (giờ tự làm + giờ duyệt chia đều cho số người duyệt) <b>đủ</b> giờ tiêu chuẩn → <b class='dt-duong'>+" + so((ccC && ccC.diem) || 1, 2) + "</b>; <b>thiếu</b> → " + (ccKhongTru ? "<b>không trừ</b>, chỉ nhắc lưu ý" : "<b class='dt-am'>−" + so((ccT && ccT.diem) || 1, 2) + "</b>") + (ccT && ccT.tran != null ? " (trừ tối đa −" + so(ccT.tran, 0) + "/tháng)" : "") + ".</li>" +
                (ccKhongHan ? "<li>Giờ ghi <b>lúc nào cũng được tính</b> cho đúng ngày làm — nhập việc trước hay sau đều được" : "<li>Giờ tự làm phải ghi trước <b>24:00" + (cc.anHanGio ? " + ân hạn " + so(cc.anHanGio, 0) + " giờ" : "") + "</b> của chính ngày đó") + (cc.dungSai ? "; được thiếu tối đa " + so(cc.dungSai, 2) + " giờ" : "") + ".</li>" +
                "<li>Bỏ qua thứ 7, chủ nhật, ngày lễ, nghỉ phép, công tác / làm từ xa đã duyệt. Quản lý duyệt muộn thì ngày đó được tính lại.</li></ul>";
            var ot = td.otTichLuy || {};   // 10/12/2026: tăng ca trong điểm tích luỹ
            if (ot.bat) h += "<h5 class='dt-tdh'>Tăng ca trong điểm tích luỹ" + (ot.apDungTu ? " <span class='dt-mu'>(từ " + new Date(ot.apDungTu).toLocaleDateString("vi-VN") + ")</span>" : "") + "</h5><ul class='dt-ds'>" +
                (ot.chiKhopChamCong !== false ? "<li>Chỉ tính giờ tăng ca của ngày <b>có chấm công</b> (tại công ty, dự án, hiện trường hoặc làm từ xa đã duyệt) và không khai vượt giờ có mặt quá 1 giờ. Ngày lệch: không cộng tích luỹ — bổ sung chấm công / giải trình được duyệt thì tính lại.</li>" : "") +
                (ot.tranGioThang != null ? "<li>Tính tối đa <b>" + so(ot.tranGioThang, 0) + " giờ tăng ca / tháng</b> (theo giới hạn làm thêm của Bộ luật Lao động); phần vượt vẫn được trả lương tăng ca nhưng không cộng tích luỹ.</li>" : "") +
                (ot.heSoNgayNghi && +ot.heSoNgayNghi !== 1 ? "<li>Tăng ca ngày nghỉ / lễ (có chấm công): giờ tính tích luỹ <b>× " + so(ot.heSoNgayNghi, 2) + "</b>.</li>" : "") +
                "<li>Tiêu chí cộng «Nhận việc gấp / OT» và tiền lương tăng ca giữ nguyên.</li></ul>";
            if (xl.length) h += "<h5 class='dt-tdh'>Xếp loại</h5><table><thead><tr><th>Loại</th><th>Điểm</th><th>Hệ quả</th></tr></thead><tbody>" + xl.map(function (x, i) {
                var tren = i ? xl[i - 1].tu : null, kh = x.tu <= -100 ? "Dưới " + so(tren, 0) : tren == null ? "Từ " + so(x.tu, 0) : so(x.tu, 0) + " – " + so(tren - 1, 0);
                return "<tr><td>" + loai(x.ma, x.ten) + " " + e(x.ten || "") + "</td><td>" + kh + "</td><td>" + e(x.heQua || "") + "</td></tr>"; }).join("") + "</tbody></table>" +
                (td.diemLiet ? "<div class='dt-mu' style='margin-top:4px'><b>Điểm liệt:</b> " + e(td.diemLiet) + "</div>" : "");
            if ((td.phuLuc || []).length) h += "<h5 class='dt-tdh'>Phụ lục I (quản lý chấm)</h5><table><thead><tr><th>Tiêu chí</th><th class='so'>Cộng/lần</th><th class='so'>Trừ/lần</th></tr></thead><tbody>" +
                td.phuLuc.map(function (x) { return "<tr><td>" + e(x.ten) + "</td><td class='so dt-duong'>+" + so(x.cong, 0) + "</td><td class='so dt-am'>−" + so(x.tru, 0) + "</td></tr>"; }).join("") + "</tbody></table>";
            h += "<h5 class='dt-tdh'>Điểm tích luỹ & thưởng cuối năm</h5><ul class='dt-ds'>" +
                "<li>Tích luỹ tháng = giờ công " + (tl.chiGioDaDuyet !== false ? "đã duyệt" : "") + (tl.nhanHeSo !== false ? " (nhân hệ số độ khó)" : "") + " × " + so(tl.diemMoiGio == null ? 1 : tl.diemMoiGio, 2) + " × điểm tháng ÷ 100.</li>" +
                "<li>Cuối năm, quỹ thưởng chia theo tỷ lệ điểm tích luỹ của từng người.</li>" +
                ((mt.ceo || mt.ngoaiDienLuong) ? "<li>Không tính điểm: " + [mt.ceo ? "CEO" : "", mt.ngoaiDienLuong ? "người không hưởng lương trong tháng" : ""].filter(Boolean).join(", ") + ".</li>" : "") +
                (td.khieuNaiNgay ? "<li>Khiếu nại điểm tháng trong " + so(td.khieuNaiNgay, 0) + " ngày sau khi chốt.</li>" : "") + "</ul>";
        }
        h += '<div style="margin-top:14px;display:flex;flex-wrap:wrap;gap:8px 18px">' +
            '<a href="' + HD_KPI + '" target="_blank" rel="noopener"><i class="fas fa-book-open"></i> Đọc nhanh: KPI và điểm tích luỹ</a>' +
            '<a href="' + QUYCHE + '" target="_blank" rel="noopener"><i class="fas fa-scroll"></i> Trang quy chế & cách tính thưởng</a>' +
            '<a href="' + HD + '" target="_blank" rel="noopener"><i class="far fa-question-circle"></i> Xem quy trình đánh giá đầy đủ</a></div>';
        ov.innerHTML = '<div class="dt-hop">' + h + "</div>"; document.body.appendChild(ov);
        ov.querySelector("[data-dong]").onclick = dong; ov.querySelector("[data-dong]").focus();
    }
    /* ---------- 08/12/2026: «Thưởng của tôi» — chi thưởng dự án đã công khai (mức 2) cho chính mình; người quản lý xem thêm thưởng của nhân viên mình (mức ≥1). Chỉ đọc, dữ liệu nhạy cảm chỉ hiện khi đã công khai. ---------- */
    var TT_DOT = ["Nháp", "Đã chốt", "Đã chi"];
    function thuongCuaToi() {
        css();
        var ov = document.createElement("div"); ov.className = "dt-ov dt"; ov.setAttribute("role", "dialog"); ov.setAttribute("aria-label", "Thưởng dự án của tôi");
        function dong() { ov.remove(); document.removeEventListener("keydown", phim); }
        function phim(ev) { if (ev.key === "Escape") dong(); }
        ov.onclick = function (ev) { if (ev.target === ov) dong(); }; document.addEventListener("keydown", phim);
        ov.innerHTML = '<div class="dt-hop"><div class="dt-rong">Đang tải…</div></div>'; document.body.appendChild(ov);
        function bangToi(l) {
            if (!l.length) return '<div class="dt-rong">Chưa có khoản thưởng dự án nào được công khai cho bạn.</div>';
            var tong = l.reduce(function (a, x) { return a + Number(x.SoTien || 0); }, 0);
            return '<table class="dt-tdb"><thead><tr><th>Dự án</th><th>Vai trò</th><th class="so">Số tiền</th><th class="so">Đã tạm ứng</th><th class="so">Còn lại</th><th>Đợt</th></tr></thead><tbody>' +
                l.map(function (x) { return "<tr><td><b>" + e(x.MaDuAn || "") + "</b> " + e(x.TenDuAn || "") + "</td><td>" + e(x.VaiTro || "") + '</td><td class="so">' + tien(x.SoTien) + '</td><td class="so">' + tien(x.DaTamUng) + '</td><td class="so"><b>' + tien(x.ConLai) + '</b></td><td><span class="dt-chip dt-mu">' + e(TT_DOT[Number(x.TrangThaiDot || 0)]) + "</span></td></tr>"; }).join("") +
                '<tr><td colspan="2"><b>Tổng cộng</b></td><td class="so"><b>' + tien(tong) + '</b></td><td colspan="3"></td></tr></tbody></table>';
        }
        function bangNV(l) {
            if (!l.length) return "";
            return '<h5 class="dt-tdh"><i class="fas fa-users"></i> Thưởng nhân viên của tôi <span class="dt-mu" style="font-weight:400">(theo dõi, chỉ đọc)</span></h5>' +
                '<table class="dt-tdb"><thead><tr><th>Nhân viên</th><th>Dự án</th><th class="so">Điểm ĐG</th><th class="so">Số tiền</th><th>Mức</th><th>Đợt</th></tr></thead><tbody>' +
                l.map(function (x) { var ck = Number(x.TrangThaiCK || 0); return "<tr><td>" + e(x.HoTen || "") + '</td><td>' + e(x.MaDuAn || "") + '</td><td class="so">' + so(x.DiemDongGop) + '</td><td class="so">' + tien(x.SoTien) + '</td><td><span class="dt-chip ' + (ck === 2 ? "dt-duong" : "dt-mu") + '">' + (ck === 2 ? "Công khai" : "Nội bộ") + '</span></td><td><span class="dt-chip dt-mu">' + e(TT_DOT[Number(x.TrangThaiDot || 0)]) + "</span></td></tr>"; }).join("") +
                "</tbody></table>";
        }
        Promise.all([api("quy-thuong-toi", {}).catch(function () { return { Dong: [] }; }), api("quy-thuong-nhanvien", {}).catch(function () { return { Dong: [] }; })]).then(function (kq) {
            var toi = (kq[0] && kq[0].Dong) || [], nv = (kq[1] && kq[1].Dong) || [];
            var h = '<div style="display:flex;align-items:flex-start;gap:8px"><div style="flex:1"><h3><i class="fas fa-gift"></i> Thưởng dự án của tôi</h3><div class="dt-mu">Chỉ hiển thị khoản thưởng đã được công khai. Khoản chưa công khai không hiện ở đây.</div></div><button type="button" class="btn btn-light btn-sm" data-dong aria-label="Đóng">✕</button></div>' +
                '<div style="margin-top:12px">' + bangToi(toi) + "</div>" + bangNV(nv);
            ov.querySelector(".dt-hop").innerHTML = h; ov.querySelector("[data-dong]").onclick = dong; ov.querySelector("[data-dong]").focus();
        }).catch(function (x) { ov.querySelector(".dt-hop").innerHTML = '<div class="dt-rong">' + e(x.message) + '</div><div style="text-align:center"><button type="button" class="btn btn-light btn-sm" data-dong>Đóng</button></div>'; ov.querySelector("[data-dong]").onclick = dong; });
    }
    function tenTieuChi(td, ma, nhom) { var l = (nhom === "CONG" ? td.cong : td.tru) || []; var x = l.filter(function (t) { return t.ma === ma; })[0]; return x ? x.ten : ma === "QLCC_DEUDAN" ? "Quản lý chấm công dự án đều đặn cả tuần" : ma === "KETQUA_SAO" ? "Sao kết quả công việc (bình quân theo giờ)" : ma === "LOI_CUOITHANG" ? "Lỗi việc chốt cuối tháng (trễ hạn, tính lỗi)" : ma; }   // 06/12/2026: tiêu chí chấm sao
    function tenPhuLuc(td, ma) { var x = (td.phuLuc || []).filter(function (t) { return t.ma === ma; })[0]; return x ? x.ten : ma; }

    /* ---------- Màn đầy đủ ---------- */
    function trang(el) {
        css(); if (typeof el === "string") el = document.querySelector(el); if (!el) return;
        var nay = new Date(), S = { nam: nay.getFullYear(), thang: nay.getMonth() + 1, ds: [], td: null, xem: false };
        el.classList.add("dt");
        el.innerHTML = '<div class="dt-tabs" role="tablist">' + [["toi", "Của tôi"], ["tg", "Theo thời gian"], ["vd", "Vinh danh"], ["bang", "Bảng điểm tháng"], ["cham", "Chấm điểm"], ["kn", "Khiếu nại"], ["thuong", "Thưởng cuối năm"], ["cs", "Chính sách thưởng"], ["ccda", "Chấm công dự án"], ["cty", "Toàn công ty"], ["thang", "Thang điểm"]]
            .map(function (t, i) { return '<button type="button" role="tab" data-t="' + t[0] + '"' + (i ? "" : ' class="on"') + (t[0] === "cty" || t[0] === "ccda" || t[0] === "cs" ? " hidden" : "") + ">" + t[1] + "</button>"; }).join("") +
            '<a href="' + HD + '" target="_blank" rel="noopener" style="margin-left:auto;align-self:center;font-size:12px"><i class="far fa-question-circle"></i> Quy trình đánh giá</a></div><div data-nd></div>';
        var nd = el.querySelector("[data-nd]");
        // 11/12/2026: các bảng còn lại (Điểm tích luỹ năm, Thưởng cuối năm, Toàn công ty…) — bấm tiêu đề cột để sắp xếp tại chỗ
        function ganSapBang() {
            [].forEach.call(nd.querySelectorAll("table"), function (tb) {
                if (tb._sx || tb.querySelector("tbody[data-dtb]") || !tb.tHead || !tb.tBodies[0]) return; tb._sx = 1;
                var hang = tb.tHead.rows[tb.tHead.rows.length - 1]; if (!hang) return;
                [].forEach.call(hang.cells, function (th, ci) {
                    if (th.colSpan > 1 || !th.textContent.trim()) return;
                    th.classList.add("dt-sx"); th.title = "Bấm để sắp xếp";
                    th.onclick = function () {
                        var tbody = tb.tBodies[0], d = th._d = th._d === -1 ? 1 : -1;
                        var rows = [].slice.call(tbody.rows).filter(function (r) { return r.cells.length === hang.cells.length; });
                        var gt = function (r) { var t = (r.cells[ci] && r.cells[ci].textContent || "").trim(); var n = t.replace(/[^\d,.\-−]/g, "").replace(/\./g, "").replace(",", ".").replace("−", "-"); return n && !isNaN(+n) && /\d/.test(t) && !/[a-zà-ỹ]{3,}/i.test(t.replace(/\d+\/\d+/g, "")) ? +n : t.toLowerCase(); };
                        rows.sort(function (a, b) { var x = gt(a), y = gt(b); return typeof x === "number" && typeof y === "number" ? d * (x - y) : d * String(x).localeCompare(String(y), "vi"); });
                        rows.forEach(function (r) { tbody.appendChild(r); });
                        [].forEach.call(hang.cells, function (h) { var m = h.querySelector(".dt-mui"); if (m) m.remove(); if (h !== th) h._d = 0; });
                        th.insertAdjacentHTML("beforeend", '<span class="dt-mui">' + (d < 0 ? "▼" : "▲") + "</span>");
                    };
                });
            });
        }
        if (window.MutationObserver) new MutationObserver(ganSapBang).observe(nd, { childList: true, subtree: true });
        el.querySelector(".dt-tabs").onclick = function (ev) { var b = ev.target.closest("[data-t]"); if (!b) return; [].forEach.call(this.querySelectorAll("[data-t]"), function (x) { x.classList.toggle("on", x === b); }); mo(b.getAttribute("data-t")); };
        function chonKy(coThang) {
            var y = ""; for (var n = nay.getFullYear(); n >= nay.getFullYear() - 3; n--) y += '<option value="' + n + '"' + (n === S.nam ? " selected" : "") + ">" + n + "</option>";
            var m = ""; if (coThang) for (var t = 1; t <= 12; t++) m += '<option value="' + t + '"' + (t === S.thang ? " selected" : "") + ">Tháng " + t + "</option>";
            return (coThang ? '<select data-k="thang">' + m + "</select>" : "") + '<select data-k="nam">' + y + "</select>";
        }
        function docKy(root, sau) { [].forEach.call(root.querySelectorAll("[data-k=nam],[data-k=thang]"), function (s) { s.onchange = function () { S[s.getAttribute("data-k")] = +s.value; sau(); }; }); }
        function mo(t) {
            nd.innerHTML = '<div class="dt-rong">Đang tải…</div>';
            ({ toi: moToi, tg: moTg, vd: moVd, bang: moBang, cham: moCham, kn: moKn, thuong: moThuong, cs: moCs, ccda: moCcda, cty: moCty, thang: moThang })[t]();
        }
        // 15/12/2026: tab «Theo thời gian» — component dùng chung sb-hieusuat.js: bảng tổng hợp + đánh giá nhanh mọi người được xem → chi tiết từng người, chỉ đọc, quyền cắt ở máy chủ
        function moTg() {
            nd.innerHTML = "<div data-hs></div>"; var b = nd.firstChild, ve = function () { if (b.isConnected) window.SBHieuSuat.trang(b); };
            if (window.SBHieuSuat) return ve();
            var s = document.createElement("script"); s.src = "/js/sb-hieusuat.js?v=1515hs5"; s.onload = ve; s.onerror = function () { b.innerHTML = '<div class="dt-rong">Không tải được màn này, hãy tải lại trang.</div>'; }; document.head.appendChild(s);
        }
        // 15/12/2026: tab «Vinh danh» — bảng vinh danh + thả cảm xúc + chúc mừng (sb-vinhdanh.js); ?tab=vd&bai=<id> mở thẳng một bài
        function moVd() { if (window.SBVinhDanh) window.SBVinhDanh.mo(nd, { bai: (/[?&]bai=([0-9a-fA-F-]{36})/.exec(location.search) || [])[1] }); else nd.innerHTML = '<div class="dt-rong">Thiếu sb-vinhdanh.js</div>'; }
        function moToi() { nd.innerHTML = '<div class="dt-bar">' + chonKy(true) + '</div><div data-x></div>'; docKy(nd, moToi); the(nd.querySelector("[data-x]"), { nam: S.nam, thang: S.thang }).then(function (d) { if (d) S.xem = d.XemTatCa; hienCty(); }); }
        function moBang() {
            api("danh-sach", { Nam: S.nam, Thang: S.thang }).then(function (d) {
                S.ds = d.Dong || []; S.xem = d.XemTatCa; hienCty();
                nd.innerHTML = '<div class="dt-bar">' + chonKy(true) + (S.xem ? '<button type="button" class="btn btn-light btn-sm" data-a="tinh"><i class="fas fa-sync-alt"></i> Tính lại tháng</button><button type="button" class="btn btn-primary btn-sm" data-a="chot"><i class="fas fa-lock"></i> Chốt tháng</button>' : "") +
                    '<span class="dt-mu" style="margin-left:auto">' + S.ds.length + " người · điểm gốc 100, cộng tối đa +20</span></div>" +
                    (S.ds.length ? "<div style='overflow:auto'><table><thead><tr><th data-sx='HoTen'>Nhân viên</th><th data-sx='PhongBan'>Phòng ban</th><th class='so' data-sx='Diem'>Điểm</th><th>Xếp loại</th><th class='so' data-sx='DiemCong'>Cộng</th><th class='so' data-sx='DiemTru'>Trừ</th><th class='so' data-sx='DiemPhuLuc'>Phụ lục</th><th class='so' data-sx='SoViecHT'>Việc HT</th><th class='so' data-sx='GioCong'>Giờ duyệt</th><th class='so' data-sx='DiemTichLuy'>Tích luỹ tháng</th><th class='so' data-sx='TichLuyNam'>Tích luỹ năm</th><th>Trạng thái</th><th></th></tr></thead><tbody data-dtb></tbody></table></div>"
                        : '<div class="dt-rong">Chưa có điểm tháng này.' + (S.xem ? " Bấm <b>Tính lại tháng</b> để tính từ dữ liệu công việc." : "") + "</div>");
                docKy(nd, moBang);
                // 05/12/2026: gom nhóm bảng điểm tháng (sb-nhomds.js) theo phòng ban / xếp loại / trạng thái; data-ct vẫn là chỉ số trong S.ds
                var dtTb = nd.querySelector("tbody[data-dtb]"), dtNH = null;
                var dtDong = function (x) { var i = S.ds.indexOf(x); var dc = x.ChiTietJson && (x.ChiTietJson.DieuChinh || []).length; return "<tr><td><a href=\"#\" data-ct=\"" + i + "\"><b>" + e(x.HoTen || x.UserName) + "</b></a>" + (dc ? ' <span class="dt-sua" title="Có ' + dc + ' số liệu đã điều chỉnh">đã điều chỉnh</span>' : "") + '<div class="dt-mu">' + e(x.UserName) + "</div></td><td>" + e(x.PhongBan || "") + '</td><td class="so"><b>' + so(x.Diem, 2) + "</b></td><td>" + loai(x.XepLoai) + (x.DiemLiet ? ' <span class="dt-am" title="Điểm liệt">●</span>' : "") + '</td><td class="so dt-duong">+' + so(x.DiemCong, 2) + '</td><td class="so dt-am">−' + so(x.DiemTru, 2) + '</td><td class="so">' + so(x.DiemPhuLuc, 2) + '</td><td class="so">' + x.SoViecHT + '</td><td class="so">' + so(x.GioCong) + '</td><td class="so">' + so(x.DiemTichLuy) + '</td><td class="so"><b>' + so(x.TichLuyNam) + "</b></td><td>" + (x.TrangThai === 1 ? "Đã chốt" : "Tạm tính") + (x.KhieuNaiCho ? ' <span class="dt-chip dt-am">' + x.KhieuNaiCho + " khiếu nại</span>" : "") + "</td><td>" + (x.DuocCham && !x.LaToi && x.TrangThai !== 1 ? '<button type="button" class="btn btn-link btn-sm p-0" data-cham="' + x.TaiKhoanId + '">Chấm</button>' : "") + "</td></tr>"; };
                // 11/12/2026 (chủ dự án «tôi muốn sort điểm tích luỹ»): bấm tiêu đề cột để sắp xếp (bấm lại đổi chiều), nhớ theo máy; mặc định Tích luỹ năm giảm dần
                var sx = (function () { try { return JSON.parse(localStorage.getItem("dtSx") || "null"); } catch (_) { return null; } })() || { k: "TichLuyNam", d: -1 };
                var sapDs = function () {
                    S.ds.sort(function (a, b) {
                        var x = a[sx.k], y = b[sx.k];
                        if (typeof x === "string" || typeof y === "string") return sx.d * String(x || "").localeCompare(String(y || ""), "vi");
                        return sx.d * ((x == null ? -1e12 : +x) - (y == null ? -1e12 : +y));
                    });
                    [].forEach.call(nd.querySelectorAll("th[data-sx]"), function (th) {
                        var m = th.querySelector(".dt-mui"); if (m) m.remove();
                        th.removeAttribute("aria-sort");
                        if (th.getAttribute("data-sx") === sx.k) { th.insertAdjacentHTML("beforeend", '<span class="dt-mui">' + (sx.d < 0 ? "▼" : "▲") + "</span>"); th.setAttribute("aria-sort", sx.d < 0 ? "descending" : "ascending"); }
                    });
                };
                [].forEach.call(nd.querySelectorAll("th[data-sx]"), function (th) {
                    th.title = "Bấm để sắp xếp";
                    th.onclick = function () {
                        var k = th.getAttribute("data-sx");
                        sx = sx.k === k ? { k: k, d: -sx.d } : { k: k, d: (k === "HoTen" || k === "PhongBan") ? 1 : -1 };
                        try { localStorage.setItem("dtSx", JSON.stringify(sx)); } catch (_) { }
                        sapDs(); veDtTb();
                    };
                });
                sapDs();
                var veDtTb = function () {
                    if (!dtTb) return;
                    dtTb.innerHTML = dtNH ? dtNH.html(S.ds, dtDong, 13) : S.ds.map(dtDong).join("");
                    [].forEach.call(dtTb.querySelectorAll("[data-ct]"), function (a) { a.onclick = function (ev) { ev.preventDefault(); chiTiet(S.ds[+a.getAttribute("data-ct")], moBang); }; });
                    [].forEach.call(dtTb.querySelectorAll("[data-cham]"), function (b) { b.onclick = function () { S.chonNv = b.getAttribute("data-cham"); el.querySelector('[data-t="cham"]').click(); }; });
                };
                if (dtTb && window.sbNhomDs) {
                    dtNH = sbNhomDs({ khoa: "dtNhom", dat: dtTb.closest("div"), ve: veDtTb,
                        chon: { pb: ["Phòng ban", function (x) { return x.PhongBan; }], xl: ["Xếp loại", function (x) { return x.XepLoai; }, { thuTu: Object.keys(MAU) }], tt: ["Trạng thái", function (x) { return x.TrangThai === 1 ? "Đã chốt" : "Tạm tính"; }] } });
                    dtNH.gan(dtTb);
                }
                veDtTb();
                var bt = nd.querySelector("[data-a=tinh]"); if (bt) bt.onclick = function () { bt.disabled = true; api("tinh", { Nam: S.nam, Thang: S.thang }).then(function (r) { bao("Đã tính " + r.SoNguoi + " người"); moBang(); }).catch(function (x) { bao(x.message, 1); bt.disabled = false; }); };
                var bc = nd.querySelector("[data-a=chot]"); if (bc) bc.onclick = function () { if (!confirm("Chốt điểm tháng " + S.thang + "/" + S.nam + "? Sau khi chốt không chấm thêm; nhân viên có hạn khiếu nại theo thang điểm.")) return; api("chot", { Nam: S.nam, Thang: S.thang }).then(function (r) { bao("Đã chốt " + (r ? r.SoNguoi : "") + " người"); moBang(); }).catch(function (x) { bao(x.message, 1); }); };
            }).catch(function (x) { nd.innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
        }
        /* Chi tiết điểm 1 người: số liệu, điều chỉnh (đánh dấu) và phục hồi — lãnh đạo phòng / ban giám đốc */
        function chiTiet(x, sau) {
            napTd().then(function (td) {
                td = td || {};
                var ov = document.createElement("div"); ov.className = "dt-ov dt"; ov.innerHTML = '<div class="dt-hop"><div class="dt-rong">Đang tải…</div></div>'; document.body.appendChild(ov);
                function dong() { ov.remove(); if (sau) sau(); }
                ov.onclick = function (ev) { if (ev.target === ov) dong(); };
                var sua = x.DuocCham && !x.LaToi && x.TrangThai !== 1;
                function ve(d, ls) {
                    var ct = (d && d.ChiTietJson) || x.ChiTietJson || {}, tc = ct.TieuChi || [], gioGoc = ct.GioGoc, diemGoc = ct.DiemGocTinh;
                    function nut(truong, gt, ten) { return sua ? ' <button type="button" class="btn btn-link btn-sm p-0" data-s="' + truong + '" data-v="' + (gt == null ? "" : gt) + '" data-ten="' + e(ten) + '" title="Điều chỉnh">✎</button>' : ""; }
                    var dongTc = tc.map(function (t) {
                        var ten = tenTieuChi(td, t.Ma, t.Nhom), truong = "TC:" + t.Nhom + ":" + t.Ma;
                        return "<tr" + (t.Nhom === "TRU" ? ' data-tru="' + e(t.Ma) + '"' : "") + "><td>" + e(ten) + (t.SoLan ? ' <span class="dt-mu">× ' + so(t.SoLan, 0) + "</span>" : "") + (t.DaSua ? ' <span class="dt-sua" title="Hệ thống tính: ' + so(t.Goc, 2) + '">đã điều chỉnh</span>' : "") + '</td><td class="so ' + (t.Nhom === "CONG" ? "dt-duong" : "dt-am") + '">' + (t.Nhom === "CONG" ? "+" : "−") + so(t.Diem, 2) + nut(truong, t.Diem, ten) + "</td></tr>";
                    }).join("");
                    var dd = d || x;
                    ov.querySelector(".dt-hop").innerHTML = '<div style="display:flex;align-items:flex-start;gap:8px"><div style="flex:1"><h3>' + e(x.HoTen || x.UserName) + "</h3><div class='dt-mu'>Tháng " + S.thang + "/" + S.nam + " · " + (x.TrangThai === 1 ? "Đã chốt" : "Tạm tính") + '</div></div><button type="button" class="btn btn-light btn-sm" data-dong>✕</button></div>' +
                        '<div class="dt-kpi" style="margin:12px 0"><div><small>Điểm tháng' + (diemGoc != null && Math.abs(diemGoc - dd.Diem) > 0.001 ? ' <span class="dt-sua" title="Hệ thống tính: ' + so(diemGoc, 2) + '">đã điều chỉnh</span>' : "") + "</small><b>" + so(dd.Diem, 2) + " " + loai(dd.XepLoai) + nut("DIEM", dd.Diem, "Điểm cuối tháng") + "</b></div>" +
                        "<div><small>Giờ công tính tích luỹ" + (gioGoc != null && Math.abs(gioGoc - dd.GioCong) > 0.001 ? ' <span class="dt-sua" title="Hệ thống tính: ' + so(gioGoc) + ' h">đã điều chỉnh</span>' : "") + "</small><b>" + so(dd.GioCong) + " h" + nut("GIOCONG", dd.GioCong, "Giờ công tính tích luỹ") + "</b></div>" +
                        "<div><small>Tích luỹ tháng</small><b>" + so(dd.DiemTichLuy) + "</b>" + (tpDong(ct) ? "<small>" + tpDong(ct).replace(/^<br>/, "") + "</small>" : "") + "</div></div>" +
                        "<table><thead><tr><th>Tiêu chí</th><th class='so'>Điểm</th></tr></thead><tbody>" + (dongTc || '<tr><td colspan="2" class="dt-mu">Không có cộng/trừ.</td></tr>') + "</tbody></table>" +
                        (sua ? '<div style="margin:8px 0" class="dt-bar"><select data-them>' + [].concat((td.cong || []).map(function (t) { return ["TC:CONG:" + t.ma, "+ " + t.ten]; }), (td.tru || []).map(function (t) { return ["TC:TRU:" + t.ma, "− " + t.ten]; }))
                            .filter(function (o) { return !tc.some(function (t) { return "TC:" + t.Nhom + ":" + t.Ma === o[0]; }); }).map(function (o) { return '<option value="' + o[0] + '">' + e(o[1]) + "</option>"; }).join("") +
                            '</select><button type="button" class="btn btn-light btn-sm" data-themb>Điều chỉnh thêm tiêu chí</button></div>' : "") +
                        "<h4 style='font-size:13px;margin:14px 0 6px'>Lịch sử điều chỉnh</h4>" +
                        ((ls || []).length ? "<table><thead><tr><th>Mục</th><th class='so'>Trước</th><th class='so'>Sau</th><th>Lý do · người sửa</th><th>Trạng thái</th><th></th></tr></thead><tbody>" + ls.map(function (h) {
                            var ten = h.Truong === "DIEM" ? "Điểm cuối tháng" : h.Truong === "GIOCONG" ? "Giờ công" : tenTieuChi(td, h.Truong.split(":")[2], h.Truong.split(":")[1]);
                            return "<tr><td>" + e(ten) + '</td><td class="so">' + so(h.GiaTriCu, 2) + '</td><td class="so"><b>' + so(h.GiaTriMoi, 2) + "</b></td><td>" + e(h.LyDo) + '<div class="dt-mu">' + e(h.NguoiSua) + " · " + new Date(h.NgaySua).toLocaleString("vi-VN") + "</div></td><td>" +
                                ["Đã phục hồi" + (h.NguoiPhucHoi ? '<div class="dt-mu">' + e(h.NguoiPhucHoi) + "</div>" : ""), "Đang áp dụng", "Bị thay thế"][h.TrangThai] + "</td><td>" + (h.DuocPhucHoi && sua ? '<button type="button" class="btn btn-link btn-sm p-0" data-ph="' + h.Id + '">Phục hồi</button>' : "") + "</td></tr>";
                        }).join("") + "</tbody></table>" : '<div class="dt-mu">Chưa có điều chỉnh — số liệu là số hệ thống tự tính.</div>') +
                        (sua ? "<div class='dt-mu' style='margin-top:8px'>Điều chỉnh được đánh dấu, ghi lý do và người sửa; bấm <b>Phục hồi</b> để trả về số hệ thống tính.</div>" : "");
                    ov.querySelector("[data-dong]").onclick = dong;
                    function suaMuc(truong, gt, ten) {
                        hoiLyDo("Điều chỉnh: " + ten, { batBuoc: true, moTa: "Giá trị hiện tại: <b>" + e(String(gt)) + "</b> — điểm trừ nhập số dương. Điều chỉnh được đánh dấu, phục hồi được.", so: { nhan: "Giá trị mới", giaTri: gt }, nhan: "Lý do điều chỉnh (bắt buộc, lưu lịch sử)", nutOk: "Điều chỉnh", goiYs: ["Theo khiếu nại đã duyệt", "Hệ thống tính sai", "Bổ sung dữ liệu"] }, function (ly, v) {
                            api("dieu-chinh", { Loai: "SUA", TaiKhoanId: x.TaiKhoanId, Nam: S.nam, Thang: S.thang, Truong: truong, GiaTri: v, GhiChu: ly })
                                .then(function (r) { bao("Đã điều chỉnh"); ve(r.DiemThang, r.LichSu); }).catch(function (er) { bao(er.message, 1); });
                        });
                    }
                    ganLyDo(ov, td, { TaiKhoanId: x.TaiKhoanId, Nam: S.nam, Thang: S.thang });   // 11/12: lý do từng khoản trừ
                    [].forEach.call(ov.querySelectorAll("[data-s]"), function (b) { b.onclick = function () { suaMuc(b.getAttribute("data-s"), b.getAttribute("data-v"), b.getAttribute("data-ten")); }; });
                    var bt = ov.querySelector("[data-themb]"); if (bt) bt.onclick = function () { var se = ov.querySelector("[data-them]"); if (se.value) suaMuc(se.value, 0, se.selectedOptions[0].text); };
                    [].forEach.call(ov.querySelectorAll("[data-ph]"), function (b) { b.onclick = function () { b.disabled = true; api("dieu-chinh", { Loai: "PHUCHOI", Id: b.getAttribute("data-ph"), TaiKhoanId: x.TaiKhoanId, Nam: S.nam, Thang: S.thang, GhiChu: "" }).then(function (r) { bao("Đã phục hồi về số hệ thống tính (ghi lịch sử)."); ve(r.DiemThang, r.LichSu); }).catch(function (er) { b.disabled = false; bao(er.message, 1); }); }; });
                }
                api("dieu-chinh", { Loai: "DS", TaiKhoanId: x.TaiKhoanId, Nam: S.nam, Thang: S.thang }).then(function (r) { ve(r.DiemThang, r.LichSu); }).catch(function (er) { ov.querySelector(".dt-hop").innerHTML = '<div class="dt-rong">' + e(er.message) + "</div>"; });
            });
        }
        function napTd() { return S.td ? Promise.resolve(S.td) : api("thang-diem", {}).then(function (d) { S.td = d.HienHanh && d.HienHanh.ThamSoJson; S.tdDs = d.PhienBan; return S.td; }); }
        function moCham() {
            Promise.all([napTd(), S.ds.length ? Promise.resolve() : api("danh-sach", { Nam: S.nam, Thang: S.thang }).then(function (d) { S.ds = d.Dong || []; S.xem = d.XemTatCa; })]).then(function () {
                var td = S.td || {}, nv = S.ds.filter(function (x) { return x.DuocCham && !x.LaToi; });
                function opt(l, f) { return l.map(function (x) { return '<option value="' + e(x.ma) + '">' + e(x.ten) + " (" + f(x) + ")</option>"; }).join(""); }
                var cong = (td.cong || []).filter(function (x) { return x.nguon === "CHAMTAY"; }), tru = (td.tru || []), pl = td.phuLuc || [];
                nd.innerHTML = '<div class="dt-bar">' + chonKy(true) + '<span class="dt-mu">Quản lý chấm cho nhân viên cấp dưới · không tự chấm cho mình</span></div>' +
                    (nv.length ? '<div class="dt-the"><div class="dt-f">' +
                        '<label>Nhân viên<select data-f="nv">' + nv.map(function (x) { return '<option value="' + x.TaiKhoanId + '"' + (S.chonNv === x.TaiKhoanId ? " selected" : "") + ">" + e(x.HoTen || x.UserName) + " — " + so(x.Diem, 2) + " (" + (x.XepLoai || "") + ")</option>"; }).join("") + "</select></label>" +
                        '<label>Loại<select data-f="loai"><option value="PL">Phụ lục I — chấm theo bậc</option><option value="CONG">Cộng điểm</option><option value="TRU">Trừ điểm</option><option value="MIEN">Miễn trừ (lỗi/trả về do đổi yêu cầu)</option><option value="LIET">Điểm liệt → xếp loại F</option></select></label>' +
                        '<label>Tiêu chí<select data-f="tc"></select></label>' +
                        '<label data-w="bac">Bậc<select data-f="bac">' + (td.bacTen || ["Bậc I", "Bậc II", "Bậc III", "Bậc IV", "Bậc V"]).map(function (b, i) { return '<option value="' + (i + 1) + '"' + (i === 2 ? " selected" : "") + ">" + e(b) + "</option>"; }).join("") + "</select></label>" +
                        '<label data-w="sl">Số lần<input type="number" min="1" max="100" value="1" data-f="sl"></label>' +
                        '<label style="grid-column:1/-1">Ghi chú / căn cứ<input type="text" maxlength="1000" data-f="gc" placeholder="VD: việc X — khách hàng khen; trả về do đổi phạm vi…"></label>' +
                        '<label data-w="ck" style="grid-column:1/-1;display:flex;align-items:center;gap:8px;font-weight:400"><input type="checkbox" data-f="ck" checked style="width:18px;height:18px"> Đăng lên bảng vinh danh (cả công ty thấy, thả cảm xúc / chúc mừng) — chỉ với điểm cộng</label>' +
                        '<div style="grid-column:1/-1;display:flex;gap:10px;align-items:center"><button type="button" class="btn btn-primary btn-sm" data-a="luu">Ghi điểm</button><span class="dt-mu" data-mota></span></div>' +
                        "</div></div>" : '<div class="dt-rong">Bạn chưa có nhân viên cấp dưới nào có điểm tháng này (hoặc tháng đã chốt).</div>') + '<div data-ds></div>';
                docKy(nd, moCham);
                var f = function (k) { return nd.querySelector('[data-f="' + k + '"]'); };
                function doiLoai() {
                    if (!f("loai")) return; var l = f("loai").value;
                    f("tc").innerHTML = l === "PL" ? opt(pl, function (x) { return "+" + x.cong + " / −" + x.tru + " mỗi lần"; }) : l === "CONG" ? opt(cong, function (x) { return "+" + x.diem; }) : l === "TRU" ? opt(tru, function (x) { return "−" + x.diem; }) : l === "MIEN" ? opt(tru.filter(function (x) { return x.nguon === "TUDONG"; }), function (x) { return "hoàn " + x.diem; }) : '<option value="DIEMLIET">Bỏ việc gây hậu quả / gian lận kết quả</option>';
                    nd.querySelector('[data-w="bac"]').style.display = l === "PL" ? "" : "none";
                    nd.querySelector('[data-w="sl"]').style.display = l === "PL" || l === "LIET" ? "none" : "";
                    nd.querySelector('[data-w="ck"]').style.display = l === "PL" || l === "CONG" ? "" : "none";
                    moTa();
                }
                function moTa() {
                    var l = f("loai").value, m = f("tc").value, o = nd.querySelector("[data-mota]");
                    if (l === "PL") { var x = pl.filter(function (p) { return p.ma === m; })[0], b = +f("bac").value; o.textContent = x && x.bac ? (td.bacTen ? td.bacTen[b - 1] : "Bậc " + b) + ": " + x.bac[b - 1] + (x.moTa ? " — " + x.moTa : "") : ""; }
                    else if (l === "LIET") o.textContent = td.diemLiet || "";
                    else { var y = (l === "CONG" ? cong : tru).filter(function (t) { return t.ma === m; })[0]; o.textContent = y && y.moTa ? y.moTa : ""; }
                }
                if (f("loai")) { f("loai").onchange = doiLoai; f("tc").onchange = moTa; f("bac").onchange = moTa; doiLoai(); }
                var bl = nd.querySelector("[data-a=luu]");
                if (bl) bl.onclick = function () {
                    bl.disabled = true;
                    api("cham", { TaiKhoanId: f("nv").value, Nam: S.nam, Thang: S.thang, Loai: f("loai").value, TieuChi: f("tc").value, SoLan: +f("sl").value || 1, Bac: f("loai").value === "PL" ? +f("bac").value : null, GhiChu: f("gc").value, CongKhai: !!f("ck").checked })
                        .then(function (r) { bao("Đã ghi · điểm mới " + so(r && r.Diem, 2) + " (" + (r && r.XepLoai) + ")"); f("gc").value = ""; S.ds = []; S.chonNv = f("nv").value; moCham(); })
                        .catch(function (x) { bao(x.message, 1); bl.disabled = false; });
                };
                api("cham-ds", { Nam: S.nam, Thang: S.thang }).then(function (l) {
                    var ds = nd.querySelector("[data-ds]"); if (!ds) return;
                    ds.innerHTML = (l || []).length ? "<div class='dt-the'><h4>Đã chấm tháng " + S.thang + "/" + S.nam + "</h4><table><thead><tr><th>Nhân viên</th><th>Loại</th><th>Tiêu chí</th><th class='so'>Điểm</th><th>Ghi chú</th><th>Người chấm</th><th></th></tr></thead><tbody>" + l.map(function (x) {
                        var ten = x.Loai === "PL" ? tenPhuLuc(td, x.TieuChi) + (x.Bac ? " · " + ((td.bacTen || [])[x.Bac - 1] || "Bậc " + x.Bac) : "") : x.Loai === "LIET" ? "Điểm liệt" : tenTieuChi(td, x.TieuChi, x.Loai === "CONG" ? "CONG" : "TRU");
                        return "<tr><td>" + e(x.HoTen || x.UserName) + "</td><td>" + ({ PL: "Phụ lục I", CONG: "Cộng", TRU: "Trừ", MIEN: "Miễn trừ", LIET: "Điểm liệt" })[x.Loai] + "</td><td>" + e(ten) + (x.SoLan > 1 ? " × " + x.SoLan : "") + '</td><td class="so ' + (x.Diem >= 0 ? "dt-duong" : "dt-am") + '">' + (x.Diem > 0 ? "+" : "") + so(x.Diem, 2) + "</td><td>" + e(x.GhiChu || "") + "</td><td>" + e(x.NguoiCham) + "</td><td>" + (x.DuocXoa ? '<button type="button" class="btn btn-link btn-sm p-0 text-danger" data-xoa="' + x.Id + '">Xoá</button>' : "") + "</td></tr>";
                    }).join("") + "</tbody></table></div>" : "";
                    [].forEach.call(ds.querySelectorAll("[data-xoa]"), function (b) { b.onclick = function () { if (confirm("Xoá dòng chấm này?")) api("cham-xoa", { Id: b.getAttribute("data-xoa") }).then(function () { S.ds = []; moCham(); }).catch(function (x) { bao(x.message, 1); }); }; });
                });
            }).catch(function (x) { nd.innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
        }
        function moKn() {
            api("khieu-nai", { Loai: "DS" }).then(function (l) {
                l = l || [];
                nd.innerHTML = l.length ? "<table><thead><tr><th>Nhân viên</th><th>Tháng</th><th class='so'>Điểm</th><th>Nội dung</th><th>Trạng thái</th><th></th></tr></thead><tbody>" + l.map(function (x) {
                    return "<tr><td>" + e(x.HoTen || x.UserName) + "</td><td>" + x.Thang + "/" + x.Nam + '</td><td class="so">' + so(x.Diem, 2) + " " + loai(x.XepLoai) + "</td><td>" + e(x.NoiDung) + (x.PhanHoi ? '<div class="dt-mu">↳ ' + e(x.PhanHoi) + " — " + e(x.NguoiXuLy || "") + "</div>" : "") + "</td><td>" + ["Chờ xử lý", "Chấp nhận", "Không chấp nhận"][x.TrangThai] + "</td><td>" +
                        (x.TrangThai === 0 ? '<button type="button" class="btn btn-link btn-sm p-0" data-xl="' + x.Id + '" data-ok="1">Chấp nhận</button> · <button type="button" class="btn btn-link btn-sm p-0 text-danger" data-xl="' + x.Id + '" data-ok="0">Từ chối</button>' : "") + "</td></tr>";
                }).join("") + "</tbody></table><div class='dt-mu' style='margin-top:6px'>Chấp nhận khiếu nại sẽ mở lại tháng của nhân viên để chấm bù / miễn trừ, sau đó chốt lại.</div>" : '<div class="dt-rong">Không có khiếu nại.</div>';
                [].forEach.call(nd.querySelectorAll("[data-xl]"), function (b) { b.onclick = function () { var dongY = b.getAttribute("data-ok") === "1", gui = function (ph) { api("khieu-nai", { Loai: "XULY", Id: b.getAttribute("data-xl"), NoiDung: ph, ChapNhan: dongY }).then(function () { bao("Đã xử lý"); moKn(); }).catch(function (x) { b.disabled = false; bao(x.message, 1); }); };
                    if (dongY) { b.disabled = true; gui(""); } else hoiLyDo("Từ chối khiếu nại", { batBuoc: true, nhan: "Lý do từ chối (bắt buộc, gửi người khiếu nại)", nutOk: "Từ chối", goiYs: ["Số liệu đã đúng", "Thiếu minh chứng", "Quá hạn khiếu nại"] }, gui); }; });
            }).catch(function (x) { nd.innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
        }
        function moThuong(ghi, chot) {
            api("thuong-nam", { Nam: S.nam, Ghi: !!ghi, Chot: !!chot }).then(function (d) {
                /* 10/12/2026: CÔNG KHAI điểm tích luỹ KPI cho mọi người; tiền thưởng chỉ ceo / quyền Duyệt «Điểm đánh giá & KPI» (BE trả XemTien) */
                var bt = el.querySelector("[data-t=thuong]"); if (bt) bt.textContent = d.XemTien === false ? "Điểm tích luỹ năm" : "Thưởng cuối năm";
                if (d.XemTien === false) {
                    var ds = d.Nguoi || [];
                    nd.innerHTML = '<div class="dt-bar">' + chonKy(false) + '<span class="dt-mu" style="margin-left:auto">Công khai điểm tích luỹ KPI cả năm của mọi người · căn cứ thưởng cuối năm (số tiền do ban giám đốc quyết định)</span></div>' +
                        '<div class="dt-the" style="overflow:auto"><h4>Bảng điểm tích luỹ ' + S.nam + (ds.length ? " — từ đầu năm đến nay (" + Math.max.apply(null, ds.map(function (x) { return +x.SoThang || 0; })) + " tháng đã tính)" : "") + "</h4>" + (ds.length ? '<table><thead><tr><th class="so">Hạng</th><th>Nhân viên · phòng ban</th><th class="so">Điểm tích luỹ</th><th class="so">KPI bình quân</th><th class="so">Số tháng</th></tr></thead><tbody>' +
                        ds.map(function (x) { return "<tr" + (x.LaToi ? ' style="background:var(--sb-nen-chon,#eef4ff);font-weight:600"' : "") + '><td class="so">' + (x.XepHang || "") + "</td><td>" + e(x.HoTen || x.UserName) + (x.PhongBan ? '<small class="dt-mu" style="display:block">' + e(x.PhongBan) + "</small>" : "") + '</td><td class="so"><b>' + so(x.DiemTichLuy) + '</b></td><td class="so">' + so(x.DiemTB) + '</td><td class="so">' + (x.SoThang || 0) + "</td></tr>"; }).join("") +
                        "</tbody></table>" : '<div class="dt-rong">Không có dữ liệu</div>') + "</div>";
                    docKy(nd, function () { moThuong(); });
                    return;
                }
                var nguoi = d.Nguoi || [], quy = d.Quy || [], tong = quy.reduce(function (a, x) { return a + (x.SoTienQuy || 0); }, 0);
                /* 10/12/2026: nhắc nhở chấm công (ceo đã duyệt ở Sổ lương › Nhắc nhở) trừ vào thưởng khi chốt; thưởng không đủ = còn nợ */
                var cong = function (k) { return nguoi.reduce(function (a, x) { return a + (+x[k] || 0); }, 0); }, coTT = cong("TruyThu") > 0, cho = d.TruyThuCho || {};
                var coCC = cong("ThuongChuyenCan") > 0;
                var coDA = cong("ThuongDuAnDaNhan") > 0;   // 12/12/2026 cấu hình thưởng động đợt 11: thưởng cuối năm trừ chi thưởng dự án đã nhận trong năm (QUY.TRU_THUONGDUAN_NAM)   // 10/12 bản 7: thưởng chuyên cần cả năm (Cấu hình nhắc nhở chấm công, ceo đặt)
                var ttCho = cho.SoDongCho ? '<div class="dt-mu" style="margin:0 0 10px;padding:8px 10px;border:1px solid #e67e22;border-radius:8px;color:#a04000">⚠ Còn <b>' + cho.SoDongCho + "</b> dòng nhắc nhở chưa ceo duyệt (" + tien(cho.TienCho) + ") — chưa trừ vào thưởng. " +
                    '<a href="/Luong/SoLuong?truythu=1" target="_blank" rel="noopener">Duyệt ở Sổ lương › Nhắc nhở</a>' + (d.DaChot ? "" : " trước khi chốt") + ".</div>" : "";
                nd.innerHTML = '<div class="dt-bar">' + chonKy(false) + (d.DaChot ? '<span class="dt-chip">Đã chốt bởi ' + e(d.DaChot.NguoiChot) + "</span>" : d.CoGhi === false ? '<span class="dt-chip" title="12/12/2026: tài chính xem để cân đối; lưu tạm / chốt do ceo hoặc quyền Duyệt «Điểm đánh giá & KPI»">Chỉ xem</span>' : '<button type="button" class="btn btn-light btn-sm" data-a="luu">Lưu tạm</button><button type="button" class="btn btn-primary btn-sm" data-a="chot"><i class="fas fa-lock"></i> Chốt thưởng năm</button>') +
                    '<span class="dt-mu" style="margin-left:auto">Quỹ = cơ sở quỹ cả năm (lãi dự án P&L hoặc doanh thu nghiệm thu — đặt ở Chính sách thưởng) × tỷ lệ trích · chia theo ' + (quy[0] && quy[0].CachChia === "CHUNG" ? "một quỹ chung" : "từng dự án") + " theo điểm tích luỹ</span></div>" +
                    '<div class="dt-kpi" style="margin-bottom:12px"><div><small>Tổng quỹ thưởng</small><b>' + tien(tong) + "</b></div>" + (coTT ? "<div><small>Trừ theo nhắc nhở" + (d.DaChot ? " (đã trừ)" : " (khi chốt)") + "</small><b>" + tien(cong("TruThuong")) + "</b></div><div><small>Thực chi thưởng</small><b>" + tien(cong("ThucNhan")) + "</b></div>" + (cong("ConNo") > 0 ? "<div><small>Còn nợ (nhắc nhở)</small><b>" + tien(cong("ConNo")) + "</b></div>" : "") : "") + "" + (coCC ? "<div><small>Thưởng chuyên cần</small><b>" + tien(cong("ThuongChuyenCan")) + "</b><small>" + nguoi.filter(function (x) { return x.ThuongChuyenCan > 0; }).length + " người cả năm không vắng</small></div>" + (coTT ? "" : "<div><small>Thực chi thưởng</small><b>" + tien(cong("ThucNhan")) + "</b></div>") : "") + (coDA ? "<div><small>Trừ thưởng dự án đã nhận</small><b>" + tien(cong("ThuongDuAnDaNhan")) + "</b><small>" + nguoi.filter(function (x) { return x.ThuongDuAnDaNhan > 0; }).length + " người</small></div>" + (coTT || coCC ? "" : "<div><small>Thực chi thưởng</small><b>" + tien(cong("ThucNhan")) + "</b></div>") : "") + "<div><small>Số người được chia</small><b>" + nguoi.filter(function (x) { return x.SoTien > 0; }).length + "</b></div><div><small>Dự án có lãi</small><b>" + quy.filter(function (x) { return x.SoTienQuy > 0; }).length + "/" + quy.length + "</b></div></div>" +
                    ttCho + '<div style="display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1.3fr);gap:14px"><div class="dt-the" style="overflow:auto"><h4>Theo nhân viên</h4><table><thead><tr><th>Nhân viên</th><th class="so">Tích luỹ</th><th class="so">Thưởng</th>' + (coCC ? '<th class="so" title="Cả năm không ngày vắng (Cấu hình nhắc nhở chấm công)">Chuyên cần</th>' : "") +
                    (coDA ? '<th class="so" title="Chi thưởng dự án đã nhận trong năm — trừ vào thưởng cuối năm (Chính sách thưởng)">Thưởng DA đã nhận</th>' : "") +
                    (!coTT && (coCC || coDA) ? '<th class="so">Thực nhận</th>' : "") +
                    (coTT ? '<th class="so" title="Nhắc nhở chấm công ceo đã duyệt">Nhắc nhở</th><th class="so">Trừ vào thưởng</th><th class="so">Thực nhận</th><th class="so">Còn nợ</th>' : "") + "</tr></thead><tbody>" +
                    (nguoi.map(function (x) { return "<tr><td>" + e(x.HoTen || x.UserName) + '</td><td class="so">' + so(x.DiemTichLuy) + '</td><td class="so">' + (coTT || coCC || coDA ? tien(x.SoTien) : "<b>" + tien(x.SoTien) + "</b>") + "</td>" +
                        (coCC ? '<td class="so" style="color:#1e7e34">' + (x.ThuongChuyenCan > 0 ? "+" + tien(x.ThuongChuyenCan) : "") + "</td>" : "") +
                        (coDA ? '<td class="so dt-am" title="' + (x.SoDuAnDaNhan || 0) + ' dự án">' + (x.ThuongDuAnDaNhan > 0 ? "−" + tien(x.ThuongDuAnDaNhan) : "") + "</td>" : "") +
                        (!coTT && (coCC || coDA) ? '<td class="so"><b>' + tien(x.ThucNhan) + "</b></td>" : "") +
                        (coTT ? '<td class="so">' + (x.TruyThu ? tien(x.TruyThu) : "") + '</td><td class="so dt-am">' + (x.TruThuong ? "−" + tien(x.TruThuong) : "") + '</td><td class="so"><b>' + tien(x.ThucNhan) + '</b></td><td class="so dt-am">' + (x.ConNo > 0 ? tien(x.ConNo) : "") + "</td>" : "") + "</tr>"; }).join("") ||
                        '<tr><td colspan="' + (3 + (coCC ? 1 : 0) + (coTT ? 4 : (coCC || coDA ? 1 : 0)) + (coDA ? 1 : 0)) + '" class="dt-mu">Chưa có điểm tích luỹ (cần giờ công đã duyệt).</td></tr>') + "</tbody></table>" +
                    (coTT ? '<div class="dt-mu" style="font-size:12px;margin-top:6px">Nhắc nhở chấm công (ngày vắng bị trừ điểm KPI, xem như tạm ứng đã chi) trừ vào thưởng của chính người đó khi chốt, tháng sớm trừ trước; thưởng không đủ thì còn nợ — khấu trừ vào kỳ lương sau ở Sổ lương › Nhắc nhở (mỗi kỳ tối đa trần % thực lĩnh, mặc định 90%).</div>' : "") + "</div>" +
                    '<div class="dt-the"><h4>Theo dự án</h4><table><thead><tr><th>Dự án</th><th class="so" title="Lãi/lỗ dự án hoặc doanh thu nghiệm thu trong năm, theo Chính sách thưởng">Cơ sở quỹ năm</th><th class="so">Tỷ lệ trích</th><th class="so">Quỹ</th><th class="so">Tổng điểm</th></tr></thead><tbody>' +
                    quy.filter(function (x) { return x.LaiLo || x.TongDiem; }).map(function (x) { return "<tr><td>" + e((x.MaDuAn ? x.MaDuAn + " — " : "") + (x.TenDuAn || "Quỹ chung")) + '</td><td class="so ' + (x.LaiLo < 0 ? "dt-am" : "") + '">' + tien(x.LaiLo) + '</td><td class="so">' + (x.DuAnId && !d.DaChot ? '<input type="number" min="0" max="100" step="0.5" value="' + (x.TyLeTrich == null ? "" : x.TyLeTrich) + '" data-tl="' + x.DuAnId + '" style="width:64px;height:26px;text-align:right">%' : so(x.TyLeTrich, 2) + "%") + '</td><td class="so"><b>' + tien(x.SoTienQuy) + '</b></td><td class="so">' + so(x.TongDiem) + "</td></tr>"; }).join("") + "</tbody></table></div></div>";
                docKy(nd, function () { moThuong(); });
                var bl = nd.querySelector("[data-a=luu]"); if (bl) bl.onclick = function () { moThuong(true); bao("Đã lưu tạm"); };
                var bc = nd.querySelector("[data-a=chot]"); if (bc) bc.onclick = function () { if (confirm("Chốt thưởng năm " + S.nam + "? Sau khi chốt số tiền không đổi." + (coTT ? " Nhắc nhở ceo đã duyệt sẽ trừ vào thưởng (" + tien(cong("TruThuong")) + ") và khoá các dòng nhắc nhở đó." : "") + (cho.SoDongCho ? " Còn " + cho.SoDongCho + " dòng nhắc nhở chưa ceo duyệt sẽ KHÔNG được trừ." : ""))) moThuong(true, true); };
                [].forEach.call(nd.querySelectorAll("[data-tl]"), function (i) { i.onchange = function () { api("ty-le-luu", { DuAnId: i.getAttribute("data-tl"), TyLe: +i.value, HieuLucTu: S.nam + "-01-01" }).then(function () { bao("Đã đặt tỷ lệ trích"); moThuong(); }).catch(function (x) { bao(x.message, 1); }); }; });
            }).catch(function (x) { nd.innerHTML = '<div class="dt-bar">' + chonKy(false) + '</div><div class="dt-rong">' + e(x.message) + "</div>"; docKy(nd, function () { moThuong(); }); });
        }
        /* 12/12/2026: tab «Chính sách thưởng» (cấu hình thưởng động đợt 5, sb-thuong-chinhsach.js) — chỉ hiện khi fn_THUONG_Quyen ≥ 1; ?tab=cs&duan=<id>&ten= mở thẳng cấp dự án */
        function moCs() { if (window.SBTCS) window.SBTCS.mo(nd); else nd.innerHTML = '<div class="dt-rong">Thiếu sb-thuong-chinhsach.js</div>'; }
        if (window.SBTCS) window.SBTCS.coQuyen().then(function (q) {
            var b = el.querySelector("[data-t=cs]"); if (b && q >= 1) b.hidden = false;   // ?tab=cs: link sâu sẵn có cuối trang() đã mở tab
        });
        /* 10/12/2026: tab «Toàn công ty» — chỉ ceo / quản trị (S.xem; BE kiểm lại). Thẻ số · điểm TB 12 tháng · phòng ban · tiêu chí (bấm xem người) */
        function hienCty() { var b = el.querySelector("[data-t=cty]"); if (b) b.hidden = !S.xem; }
        function moCty() {
            if (S.ctyThang == null) S.ctyThang = 0;
            Promise.all([napTd(), api("tong-cong-ty", { Nam: S.nam, Thang: S.ctyThang || 0 })]).then(function (kq) {
                var td = kq[0] || {}, d = kq[1] || {}, tt = d.TheoThang || [], pb = d.PhongBan || [], tc = d.TieuChi || [], ng = d.Nguoi || [];
                var cot = S.ctyThang ? tt.filter(function (x) { return x.Thang === S.ctyThang; }) : tt;
                var sum = function (l, k) { return l.reduce(function (a, x) { return a + (+x[k] || 0); }, 0); };
                var luot = sum(cot, "SoNguoi"), tb = luot ? cot.reduce(function (a, x) { return a + (+x.DiemTB || 0) * x.SoNguoi; }, 0) / luot : null;
                var opt = '<option value="0">Cả năm</option>' + tt.map(function (x) { return '<option value="' + x.Thang + '"' + (x.Thang === S.ctyThang ? " selected" : "") + ">Tháng " + x.Thang + "</option>"; }).join("");
                var y = ""; for (var n = nay.getFullYear(); n >= nay.getFullYear() - 3; n--) y += '<option value="' + n + '"' + (n === S.nam ? " selected" : "") + ">" + n + "</option>";
                var oSo = function (nhan, v, phu) { return '<div class="dt-cty-o"><small>' + nhan + "</small><b>" + v + "</b>" + (phu ? "<small>" + phu + "</small>" : "") + "</div>"; };
                var h = '<div class="dt-bar"><select data-c="thang" aria-label="Kỳ">' + opt + '</select><select data-c="nam" aria-label="Năm">' + y + "</select>" +
                    '<span class="dt-mu" style="margin-left:auto">Tháng chưa chốt là điểm tạm tính</span></div>';
                if (!sum(tt, "SoNguoi")) { nd.innerHTML = h + '<div class="dt-rong">Năm ' + S.nam + " chưa có điểm tháng nào. Vào <b>Bảng điểm tháng</b> › Tính lại tháng.</div>"; ganCty(); return; }
                h += '<div class="dt-cty-so">' + oSo("Điểm trung bình", tb == null ? "—" : so(tb), luot + " lượt người-tháng") +
                    ["A", "B", "C", "D", "F"].map(function (l) { return oSo("Xếp loại " + loai(l), so(sum(cot, "So" + l), 0)); }).join("") +
                    oSo("Tổng điểm cộng", "+" + so(sum(cot, "TongCong")), "") + oSo("Tổng điểm trừ", "−" + so(sum(cot, "TongTru")), "") + "</div>";
                /* biểu đồ một chuỗi: điểm TB theo tháng (thang 0–120) */
                var max = 120;
                h += '<div class="dt-the"><h4><i class="fas fa-chart-bar"></i> Điểm trung bình theo tháng — năm ' + S.nam + '</h4><div class="dt-cty-bd" role="img" aria-label="Điểm trung bình 12 tháng">' +
                    tt.map(function (x) {
                        var v = x.DiemTB == null ? null : +x.DiemTB, hh = v == null ? 0 : Math.max(2, Math.min(v, max) / max * 100);
                        var tip = "Tháng " + x.Thang + (v == null ? ": chưa có điểm" : ": TB " + so(v) + " · " + x.SoNguoi + " người · A " + x.SoA + " · B " + x.SoB + " · C " + x.SoC + " · D " + x.SoD + " · F " + x.SoF + " · cộng +" + so(x.TongCong) + " · trừ −" + so(x.TongTru));
                        return '<button type="button" class="dt-cty-cot' + (x.Thang === S.ctyThang ? " on" : "") + '" data-th="' + x.Thang + '" title="' + e(tip) + '"><span class="dt-cty-gt">' + (v == null ? "" : so(v, 0)) + '</span><span class="dt-cty-ong"><i style="height:' + hh.toFixed(1) + '%"></i></span><span class="dt-cty-th">T' + x.Thang + "</span></button>";
                    }).join("") + '</div><div class="dt-mu" style="font-size:12px;margin-top:6px">Bấm một cột để xem riêng tháng đó. Cột trống = chưa tính điểm.</div></div>';
                h += '<div class="dt-the"><h4><i class="fas fa-sitemap"></i> Theo phòng ban' + (S.ctyThang ? " — tháng " + S.ctyThang : " — cả năm") + "</h4>" + (pb.length ? "<div style='overflow:auto'><table><thead><tr><th>Phòng ban</th><th class='so'>Người</th><th class='so'>Điểm TB</th><th class='so'>Thấp – cao</th><th>A</th><th>B</th><th>C</th><th>D</th><th>F</th><th class='so'>Cộng</th><th class='so'>Trừ</th><th class='so'>Tích luỹ</th></tr></thead><tbody>" +
                    pb.map(function (x) { return "<tr><td>" + e(x.PhongBan) + '</td><td class="so">' + x.SoNguoi + '</td><td class="so"><b>' + so(x.DiemTB) + '</b></td><td class="so">' + so(x.DiemThap) + " – " + so(x.DiemCao) + "</td>" + ["A", "B", "C", "D", "F"].map(function (l) { return "<td>" + (x["So" + l] || "") + "</td>"; }).join("") + '<td class="so">+' + so(x.TongCong) + '</td><td class="so">−' + so(x.TongTru) + '</td><td class="so">' + so(x.TongTichLuy) + "</td></tr>"; }).join("") + "</tbody></table></div>" : '<div class="dt-rong">Không có dữ liệu</div>') + "</div>";
                var tru = tc.filter(function (x) { return x.Nhom !== "CONG"; }), cong = tc.filter(function (x) { return x.Nhom === "CONG"; });
                var bangTc = function (l, dau) { return l.length ? "<table><thead><tr><th>Tiêu chí</th><th class='so'>Số người</th><th class='so'>Số lần</th><th class='so'>Tổng điểm</th></tr></thead><tbody>" + l.map(function (x) { return '<tr><td><a href="#" data-tc="' + e(x.Nhom + "|" + x.Ma) + '">' + e(tenTieuChi(td, x.Ma, x.Nhom)) + '</a></td><td class="so">' + x.SoNguoi + '</td><td class="so">' + so(x.SoLan, 0) + '</td><td class="so"><b>' + dau + so(x.TongDiem) + "</b></td></tr>"; }).join("") + "</tbody></table>" : '<div class="dt-rong">Không có dữ liệu</div>'; };
                h += '<div class="dt-the"><h4><i class="fas fa-minus-circle"></i> Tiêu chí bị trừ nhiều nhất</h4><div style="overflow:auto">' + bangTc(tru, "−") + '</div></div>' +
                    '<div class="dt-the"><h4><i class="fas fa-plus-circle"></i> Tiêu chí được cộng</h4><div style="overflow:auto">' + bangTc(cong, "+") + "</div></div>";
                nd.innerHTML = h; ganCty();
                [].forEach.call(nd.querySelectorAll("[data-th]"), function (b) { b.onclick = function () { var t = +b.getAttribute("data-th"); S.ctyThang = S.ctyThang === t ? 0 : t; moCty(); }; });
                [].forEach.call(nd.querySelectorAll("[data-tc]"), function (a) {
                    a.onclick = function (ev) {
                        ev.preventDefault(); var k = a.getAttribute("data-tc").split("|"), l = ng.filter(function (x) { return x.Nhom === k[0] && x.Ma === k[1]; });
                        var ov = document.createElement("div"); ov.className = "dt-ov"; ov.innerHTML = '<div class="dt-hop" role="dialog" aria-modal="true"></div>';
                        var dong = function () { ov.remove(); document.removeEventListener("keydown", esc); }, esc = function (x) { if (x.key === "Escape") dong(); };
                        ov.querySelector(".dt-hop").innerHTML = '<div style="display:flex;align-items:flex-start;gap:8px"><h3 style="flex:1;margin:0">' + e(tenTieuChi(td, k[1], k[0])) + ' <span class="dt-mu" style="font-weight:400;font-size:13px">' + (S.ctyThang ? "tháng " + S.ctyThang : "cả năm") + " " + S.nam + " · " + l.length + ' người</span></h3><button type="button" class="btn btn-light btn-sm" data-dong aria-label="Đóng">✕</button></div>' +
                            "<div style='overflow:auto;margin-top:10px'><table><thead><tr><th>Nhân viên</th><th>Phòng ban</th><th class='so'>Số tháng</th><th class='so'>Số lần</th><th class='so'>Điểm</th></tr></thead><tbody>" +
                            l.map(function (x) { return "<tr><td><b>" + e(x.HoTen || x.UserName) + '</b><div class="dt-mu">' + e(x.UserName) + "</div></td><td>" + e(x.PhongBan) + '</td><td class="so">' + x.SoThang + '</td><td class="so">' + so(x.SoLan, 0) + '</td><td class="so"><b>' + (k[0] === "CONG" ? "+" : "−") + so(x.TongDiem) + "</b></td></tr>"; }).join("") + "</tbody></table></div>";
                        ov.onclick = function (x) { if (x.target === ov) dong(); }; ov.querySelector("[data-dong]").onclick = dong; document.addEventListener("keydown", esc);
                        document.body.appendChild(ov); ov.querySelector("[data-dong]").focus();
                    };
                });
            }).catch(function (x) { nd.innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
            function ganCty() {
                var st = nd.querySelector("[data-c=thang]"), sn = nd.querySelector("[data-c=nam]");
                if (st) st.onchange = function () { S.ctyThang = +st.value; moCty(); };
                if (sn) sn.onchange = function () { S.nam = +sn.value; moCty(); };
            }
        }
        function moThang() { S.td = null; thangDiem(nd); }
        /* 11/12/2026: tab «Chấm công dự án» — người quản lý chấm công dự án không chấm công đầy đủ → trừ điểm tháng; theo người × tháng của năm.
           Hiện khi có liên quan (phụ trách / cấp dưới phụ trách / ceo, kế toán, Duyệt KPI) — lệnh tcda-co. */
        ccApi("tcda-co", {}).then(function (d) { var b = el.querySelector("[data-t=ccda]"); if (b && d && d.Co) b.hidden = false; }).catch(function () { });
        function moCcda() {
            ccApi("tcda-ds", { Nam: S.nam }).then(function (d) {
                var ds = d.Ds || [], th = []; for (var i = 1; i <= 12; i++) th.push(i);
                nd.innerHTML = '<div data-tt></div><div data-dd></div><div class="dt-bar">' + chonKy(false) + '<button type="button" class="btn btn-light btn-sm" data-moc><i class="far fa-calendar-alt"></i> Mốc chấm công của tôi</button><span class="dt-mu" style="margin-left:auto">' + ds.length + " người quản lý có ngày thiếu</span></div>" +
                    '<div class="dt-luuy"><i class="fas fa-info-circle"></i> Người quản lý chấm công dự án (dự án có người lao động): mỗi ngày làm việc T2–T6 trong <b>mốc chấm công</b> mà dự án không có chấm công → trừ <b>' + so(d.DiemMoiNgay) + "</b> điểm tháng/ngày, tối đa <b>" + so(d.TranDiem) + "</b>/tháng; <b>lần đầu trong năm chỉ nhắc</b>. " +
                    'Chưa khai mốc thì lấy mốc dự án <span class="dt-canh">⚠</span> — người quản lý hoặc trưởng phòng khai mốc đúng; ngày dự án nghỉ (mưa, chờ hồ sơ…) khai «Ngày nghỉ dự án» để không bị trừ. ' +
                    '<b>Từ 12/12:</b> chỉ tính từ ngày được giao (cộng ân hạn) và chỉ tính <b>người phụ trách chính</b> của dự án (★ — người khác chỉ chịu những ngày được người chính uỷ quyền); đổi người chính ở «Mốc · ngày nghỉ dự án».</div>' +
                    (ds.length ? '<div class="dt-cc"><table><thead><tr><th>Người quản lý</th>' + th.map(function (t) { return "<th class='so'>T" + t + "</th>"; }).join("") + "<th class='so'>Cả năm</th></tr></thead><tbody>" +
                        ds.map(function (x) {
                            var m = {}; (x.Thang || []).forEach(function (o) { m[o.t] = o; });
                            return "<tr><td><a href='#' data-ng='" + x.TkId + "'><b>" + e(x.HoTen || x.UserName) + "</b></a>" + (x.LaToi ? ' <span class="dt-chip">Tôi</span>' : "") + "<div class='dt-mu'>" + e(x.PhongBan || "") + "</div></td>" +
                                th.map(function (t) {
                                    var o = m[t]; if (!o) return "<td class='o dt-mu'>·</td>";
                                    return "<td class='o'><button type='button' class='dt-cc-o' data-ct='" + x.TkId + "|" + t + "' title='" + o.n + " ngày × dự án thiếu chấm công" + (o.nda ? " · " + o.nda + " ngày đang dùng mốc dự án" : "") + (o.ld ? " · lần đầu: chỉ nhắc" : "") + "'><b class='" + (o.d > 0 ? "dt-am" : "dt-mu") + "'>" + (o.d > 0 ? "−" + so(o.d) : o.ld ? "nhắc" : "0") + (o.nda ? " <span class='dt-canh'>⚠</span>" : "") + "</b><small>" + o.n + " ngày</small></button></td>";
                                }).join("") +
                                "<td class='so'><b class='" + (x.TongDiem > 0 ? "dt-am" : "") + "'>" + (x.TongDiem > 0 ? "−" : "") + so(x.TongDiem) + "</b><div class='dt-mu'>" + x.TongNgay + " ngày" + (x.TongMocDA ? " · <span class='dt-canh'>⚠ " + x.TongMocDA + "</span>" : "") + "</div></td></tr>";
                        }).join("") + "</tbody></table></div>"
                        : '<div class="dt-rong dt-cc-rong">Không có dữ liệu — không có ngày thiếu chấm công dự án trong năm ' + S.nam + ".</div>");
                docKy(nd, moCcda);
                ttBang(nd.querySelector("[data-tt]")); ddBang(nd.querySelector("[data-dd]"));
                nd.querySelector("[data-moc]").onclick = function () { mocCC({}, moCcda); };
                [].forEach.call(nd.querySelectorAll("[data-ng]"), function (a) { a.onclick = function (ev) { ev.preventDefault(); mocCC({ TaiKhoanId: a.getAttribute("data-ng") }, moCcda); }; });
                [].forEach.call(nd.querySelectorAll("[data-ct]"), function (b) { b.onclick = function () { var p = b.getAttribute("data-ct").split("|"); ccChiTiet(p[0], S.nam, +p[1], moCcda); }; });
            }).catch(function (x) { nd.innerHTML = '<div data-tt></div><div data-dd></div><div class="dt-rong">' + e(x.message) + "</div>"; ttBang(nd.querySelector("[data-tt]")); ddBang(nd.querySelector("[data-dd]")); });
        }
        /* 12/12/2026: TUÂN THỦ CHẤM CÔNG DỰ ÁN — bảng xếp hạng tuần / tháng + huy hiệu (lệnh tcda-tt-ds; tham số CC_DUAN_TUANTHU ở Cấu hình chung).
           Mọi người thấy Top đạt ngưỡng + người tiến bộ; đủ danh sách (cả dưới ngưỡng) chỉ ceo / người xem hết / chính mình / cấp trên. */
        var HH = { MAUMUC: ["🏆", "Mẫu mực", "Chỉ số ≥ ngưỡng Tốt"], CHUOI: ["🔥", "Chuỗi", "Chuỗi ngày liên tiếp chấm đúng hạn"], SACH: ["✨", "Sạch sai sót", "Không có sai sót quá hạn xử lý"], TIENBO: ["🚀", "Tiến bộ", "Tăng mạnh so với kỳ trước"] };
        var XL = { TOT: ["Tốt", "dt-tt-tot"], DAT: ["Đạt", "dt-tt-dat"], CHUA: ["Chưa đạt", "dt-tt-chua"], KEM: ["Kém", "dt-tt-kem"] };

        /* 16/12/2026: LỌC THEO KỲ dùng chung cho tab «Chấm công dự án» (chủ dự án «cho lọc theo thời gian, định kỳ»):
           Tuần · Tháng · Quý · Năm + ◀ kỳ trước / kỳ sau ▶ + chọn ngày bất kỳ trong kỳ; áp cho cả «Tuân thủ» và «Đều đặn hằng ngày». */
        var TEN_KY = { tuan: "Tuần", thang: "Tháng", quy: "Quý", nam: "Năm" };
        function kyHop(k) { return TEN_KY[k] ? k : "tuan"; }
        function isoD(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
        function homQua() { var d = new Date(); d.setDate(d.getDate() - 1); return isoD(d); }
        function kyKhoang(k, iso) {
            var d = new Date((iso || homQua()) + "T00:00:00"), y = d.getFullYear(), m = d.getMonth(), tu, den;
            if (k === "nam") { tu = new Date(y, 0, 1); den = new Date(y, 11, 31); }
            else if (k === "quy") { var q = Math.floor(m / 3) * 3; tu = new Date(y, q, 1); den = new Date(y, q + 3, 0); }
            else if (k === "thang") { tu = new Date(y, m, 1); den = new Date(y, m + 1, 0); }
            else { var t = (d.getDay() + 6) % 7; tu = new Date(y, m, d.getDate() - t); den = new Date(y, m, d.getDate() - t + 6); }
            return { tu: isoD(tu), den: isoD(den) };
        }
        function kyDich(k, iso, n) {
            var d = new Date((iso || homQua()) + "T00:00:00");
            if (k === "nam") d = new Date(d.getFullYear() + n, 0, 1);
            else if (k === "quy") d = new Date(d.getFullYear(), Math.floor(d.getMonth() / 3) * 3 + 3 * n, 1);
            else if (k === "thang") d = new Date(d.getFullYear(), d.getMonth() + n, 1);
            else d.setDate(d.getDate() + 7 * n);
            return isoD(d);
        }
        function kyTen(k, iso) {
            var r = kyKhoang(k, iso), d = new Date(r.tu + "T00:00:00");
            return k === "nam" ? "Năm " + d.getFullYear() : k === "quy" ? "Quý " + (Math.floor(d.getMonth() / 3) + 1) + "/" + d.getFullYear()
                : k === "thang" ? "Tháng " + (d.getMonth() + 1) + "/" + d.getFullYear() : ngVN(r.tu).slice(0, 5) + "–" + ngVN(r.den);
        }
        function kyLoc() {
            var k = kyHop(S.ttKy), iso = S.ttNgay || homQua(), sau = kyKhoang(k, kyDich(k, iso, 1)).tu > homQua();
            return '<span class="dt-tt-kyloc" style="margin-left:auto;display:inline-flex;align-items:center;gap:8px;flex-wrap:wrap">' +
                '<span class="dt-tt-gat" role="group" aria-label="Kỳ" style="margin-left:0">' + ["tuan", "thang", "quy", "nam"].map(function (x) { return '<button type="button" data-k="' + x + '"' + (x === k ? ' class="on"' : "") + ">" + TEN_KY[x] + "</button>"; }).join("") + "</span>" +
                '<span style="display:inline-flex;align-items:center;gap:4px"><button type="button" class="btn btn-light btn-sm" data-kylui title="Kỳ trước" aria-label="Kỳ trước" style="min-width:41px;min-height:41px"><i class="fas fa-chevron-left"></i></button>' +
                '<b style="min-width:110px;text-align:center;font-size:13px">' + e(kyTen(k, iso)) + "</b>" +
                '<button type="button" class="btn btn-light btn-sm" data-kytoi title="Kỳ sau" aria-label="Kỳ sau" style="min-width:41px;min-height:41px"' + (sau ? " disabled" : "") + '><i class="fas fa-chevron-right"></i></button></span>' +
                '<input type="date" data-kyngay value="' + iso + '" max="' + homQua() + '" aria-label="Chọn ngày trong kỳ" style="height:41px">' +
                (iso !== homQua() ? '<button type="button" class="btn btn-light btn-sm" data-kynay style="min-height:41px">Kỳ hiện tại</button>' : "") + "</span>";
        }
        function kyVe(box) { var p = box && box.parentNode; ttBang(box); if (p) ddBang(p.querySelector("[data-dd]")); }
        function kyGan(box) {
            [].forEach.call(box.querySelectorAll("[data-k]"), function (b) { b.onclick = function () { S.ttKy = b.getAttribute("data-k"); kyVe(box); }; });
            var l = box.querySelector("[data-kylui]"), t = box.querySelector("[data-kytoi]"), n = box.querySelector("[data-kyngay]"), h = box.querySelector("[data-kynay]");
            if (l) l.onclick = function () { S.ttNgay = kyDich(kyHop(S.ttKy), S.ttNgay, -1); kyVe(box); };
            if (t) t.onclick = function () { var x = kyDich(kyHop(S.ttKy), S.ttNgay, 1); S.ttNgay = x > homQua() ? homQua() : x; kyVe(box); };
            if (n) n.onchange = function () { if (this.value) { S.ttNgay = this.value > homQua() ? homQua() : this.value; kyVe(box); } };
            if (h) h.onclick = function () { S.ttNgay = homQua(); kyVe(box); };
        }
        function ttBang(box) {
            if (!box) return;
            if (!document.getElementById("sbdt-tt-css")) {
                var st = document.createElement("style"); st.id = "sbdt-tt-css";
                st.textContent = ".dt-tt{border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px);padding:10px 12px;margin:0 0 12px}.dt-tt h4{font-size:14px;margin:0;display:flex;align-items:center;gap:8px;flex-wrap:wrap}" +
                    ".dt-tt-gat{display:inline-flex;border:1px solid var(--border-color,#e5e7eb);border-radius:999px;overflow:hidden;margin-left:auto}.dt-tt-gat button{border:0;background:none;padding:6px 14px;min-height:34px;font-size:13px;cursor:pointer;color:var(--text-color,#374151)}.dt-tt-gat button.on{background:var(--primary-color,#4f46e5);color:#fff}" +
                    ".dt-tt-ds{display:flex;flex-direction:column;gap:6px;margin-top:8px}.dt-tt-dong{display:grid;grid-template-columns:34px minmax(140px,1fr) minmax(90px,30%) 64px;gap:10px;align-items:center;padding:6px 8px;border-radius:8px;font-size:13px}" +
                    ".dt-tt-dong.is-toi{background:var(--primary-color-soft,#f6f9ff)}.dt-tt-hang{font-weight:700;text-align:center;color:var(--font-color,#6b7280)}.dt-tt-ong{height:8px;border-radius:99px;background:var(--border-color,#eef0f3);position:relative;overflow:hidden}.dt-tt-ong i{position:absolute;inset:0 auto 0 0;border-radius:99px;background:var(--primary-color,#4f46e5)}" +
                    ".dt-tt-diem{text-align:right;font-weight:700;font-size:15px}.dt-tt-diem small{display:block;font-weight:400;font-size:12px}.dt-tt-hh{display:inline-flex;gap:4px;flex-wrap:wrap;margin-left:6px}.dt-tt-hh span{font-size:12px;border:1px solid var(--border-color,#e5e7eb);border-radius:999px;padding:0 6px;white-space:nowrap}" +
                    ".dt-tt-tot{color:var(--success-color,#15803d)}.dt-tt-dat{color:var(--primary-color,#4f46e5)}.dt-tt-chua{color:var(--warning-color,#b45309)}.dt-tt-kem{color:var(--danger-color,#b91c1c)}.dt-tt-ct{grid-column:2/-1;font-size:12px;color:var(--font-color,#6b7280)}" +
                    "@media(max-width:767.98px){.dt-tt-dong{grid-template-columns:28px 1fr 56px}.dt-tt-ong{grid-column:2/-1;grid-row:2}}";
                document.head.appendChild(st);
            }
            box.innerHTML = '<div class="dt-tt"><h4><i class="fas fa-medal" aria-hidden="true"></i> Tuân thủ chấm công dự án<span class="dt-mu" data-ttky style="font-weight:400;font-size:12px"></span>' +
                kyLoc() + "</h4>" +
                '<div data-ttthan><div class="dt-rong">Đang tính…</div></div></div>';
            kyGan(box);
            ccApi("tcda-tt-ds", { Ky: kyHop(S.ttKy), Ngay: S.ttNgay || homQua() }).then(function (d) {
                var than = box.querySelector("[data-ttthan]");
                if (!d || !d.Bat) { box.innerHTML = ""; return; }
                var c = d.CauHinh || {}, w = c.TrongSo || {}, ds = d.Ds || [];
                box.querySelector("[data-ttky]").textContent = " · " + ngVN(d.Tu).slice(0, 5) + "–" + ngVN(d.Den) + " (so với " + ngVN(d.TruocTu).slice(0, 5) + "–" + ngVN(d.TruocDen).slice(0, 5) + ")";
                than.innerHTML = (ds.length ? '<div class="dt-tt-ds">' + ds.map(function (x) {
                    var xl = XL[x.XepLoai] || ["", ""], hh = (x.HuyHieu || "").split(",").filter(Boolean);
                    return '<div class="dt-tt-dong' + (x.LaToi ? " is-toi" : "") + '"><span class="dt-tt-hang">' + (x.XemDu ? "#" + x.Hang : x.LyDoHien === "tienbo" ? "🚀" : "#" + x.Hang) + "</span>" +
                        "<span><b>" + e(x.HoTen || x.UserName) + "</b>" + (x.LaToi ? ' <span class="dt-chip">Tôi</span>' : "") + (hh.length ? '<span class="dt-tt-hh">' + hh.map(function (h) { var o = HH[h] || ["", h, ""]; return '<span title="' + e(o[2]) + '">' + o[0] + " " + e(o[1]) + (h === "CHUOI" ? " " + x.Chuoi + " ngày" : "") + "</span>"; }).join("") + "</span>" : "") +
                        '<div class="dt-mu" style="font-size:12px">' + e(x.PhongBan || "") + "</div></span>" +
                        '<span class="dt-tt-ong" title="Chỉ số ' + x.Diem + '/100"><i style="width:' + Math.max(2, Math.min(100, x.Diem)) + '%"></i></span>' +
                        '<span class="dt-tt-diem ' + xl[1] + '">' + x.Diem + "<small>" + e(xl[0]) + (x.TienBo != null ? " · " + (x.TienBo > 0 ? "▲" + x.TienBo : x.TienBo < 0 ? "▼" + (-x.TienBo) : "=") : "") + "</small></span>" +
                        (x.XemDu ? '<div class="dt-tt-ct">Đủ ngày ' + (x.PDuNgay == null ? "—" : x.PDuNgay + "%") + " (" + x.SoCo + "/" + x.SoNgay + ") · đúng hạn " + (x.PDungHan == null ? "—" : x.PDungHan + "%") + " (" + x.SoDungHan + ")" +
                            (x.TkN ? " · duyệt tự khai kịp " + x.TkDung + "/" + x.TkN : "") + (x.SsN ? " · sai sót xử lý kịp " + x.SsDung + "/" + x.SsN : "") + (x.SoChuaHan ? " · " + x.SoChuaHan + " ngày chưa tới hạn" : "") +
                            ((x.DuAn || []).length ? "<br>" + x.DuAn.map(function (a) { return (a.LaChinh ? "★ " : "") + e(a.MaDuAn) + " " + a.SoDungHan + "/" + a.SoNgay; }).join(" · ") : "") + "</div>" : "") + "</div>";
                }).join("") + "</div>" : '<div class="dt-rong">Không có dữ liệu — chưa có người quản lý chấm công nào có ngày trách nhiệm trong kỳ.</div>') +
                    (d.SoAn ? '<div class="dt-mu" style="font-size:12px;margin-top:6px">' + d.SoAn + "/" + d.TongNguoi + " người chưa đạt ngưỡng công khai — chỉ chính họ, cấp trên và ceo xem.</div>" : "") +
                    '<div class="dt-mu" style="font-size:12px;margin-top:6px">Chỉ số 0–100 = đủ ngày ' + so(w.DuNgay) + "% + chấm đúng hạn (trong " + (w.HanNgay || 1) + " ngày làm việc) " + so(w.DungHan) + "% + duyệt tự khai trong " + (w.GioDuyetTuKhai || 24) + " giờ " + so(w.TuKhai) + "% + xử lý sai sót trong " + (w.NgayXuLySaiSot || 3) + " ngày " + so(w.SaiSot) + "%. Tốt ≥ " + c.Tot + " · Đạt ≥ " + c.Dat + ". Chỉ ghi nhận, không đổi điểm tháng.</div>";
            }).catch(function (x) { var t = box.querySelector("[data-ttthan]"); if (t) t.innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
        }   // 06/12/2026: dùng chung với Cấu hình hệ thống › Cấu hình chung
        /* 16/12/2026: «ĐỀU ĐẶN HẰNG NGÀY» người quản lý chấm công dự án (api qlcc-deudan → dbo.sp_CL_QLCC_DeuDan; job BE QlccDeuDanService).
           Ngày trách nhiệm: chấm đúng hạn 50 + vào xem 20 + kiểm tra 30; Đạt ≥ 70 và không có cờ. Cả tuần Đạt → +điểm KPI + vinh danh + bản tin thứ Hai.
           Mọi người thấy số ngày Đạt; lịch từng ngày + cờ chỉ chính mình / cấp trên / ceo / chức năng «Xem đánh giá đều đặn». */
        var CO_DD = { NHAP_DON: "Nhập dồn nhiều ngày công một lúc", BAM_QUA: "Điểm danh hàng loạt mà không mở xem" };
        function ddBang(box) {
            if (!box) return;
            if (!document.getElementById("sbdt-dd-css")) {
                var st = document.createElement("style"); st.id = "sbdt-dd-css";
                st.textContent = ".dt-dd{border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px);padding:10px 12px;margin:0 0 12px}.dt-dd h4{font-size:14px;margin:0 0 8px;display:flex;align-items:center;gap:8px;flex-wrap:wrap}" +
                    ".dt-dd h4 .dt-dd-nut{margin-left:auto;display:flex;gap:8px;flex-wrap:wrap}.dt-dd-nut button{min-height:var(--sb-nut,41px);min-width:max-content}" +
                    ".dt-dd-dong{display:grid;grid-template-columns:minmax(140px,1fr) minmax(100px,35%) auto;gap:10px;align-items:center;padding:6px 8px;border-radius:8px}.dt-dd-dong.is-toi{background:var(--primary-color-soft,#f6f9ff)}" +
                    ".dt-dd-ong{height:8px;border-radius:99px;background:var(--border-color,#eef0f3);overflow:hidden}.dt-dd-ong i{display:block;height:100%;background:var(--success-color,#15803d)}" +
                    ".dt-dd-so{text-align:right;white-space:nowrap}.dt-dd-so b{font-size:15px}.dt-dd-lich{grid-column:1/-1;display:flex;flex-wrap:wrap;gap:4px;padding:4px 0}" +
                    ".dt-dd-o{width:31px;height:31px;border-radius:6px;display:inline-flex;align-items:center;justify-content:center;font-size:12px;font-weight:600;border:1px solid var(--border-color,#e5e7eb);color:var(--text-main,#0f172a)}" +
                    ".dt-dd-o.dat{background:var(--color-success-bg,#dcfce7);border-color:var(--success-color,#15803d)}.dt-dd-o.chua{background:var(--color-warning-bg,#fef3c7);border-color:var(--warning-color,#b45309)}" +
                    ".dt-dd-o.co{background:var(--color-danger-bg,#fee2e2);border-color:var(--danger-color,#b91c1c)}.dt-dd-o.cho{opacity:.6;border-style:dashed}" +
                    ".dt-dd-tuan{grid-column:1/-1;font-size:12px;color:var(--text-muted,#64748b)}.dt-dd-tuan p{margin:2px 0}.dt-dd-ai{margin-top:8px;padding:8px 10px;border-radius:8px;background:var(--bg-soft,var(--primary-color-soft,#f6f9ff))}" +
                    ".dt-dd-ai ul{margin:4px 0 0 18px;padding:0}@media(max-width:767.98px){.dt-dd-dong{grid-template-columns:1fr auto}.dt-dd-ong{grid-column:1/-1;grid-row:2}}";
                document.head.appendChild(st);
            }
            var tat = false; try { tat = localStorage.getItem("sbhu.tat") === "1"; } catch (x) { }
            box.innerHTML = '<div class="dt-dd"><h4><i class="fas fa-seedling" aria-hidden="true"></i> Đều đặn hằng ngày <span class="dt-mu" style="font-weight:400;font-size:12px">· ' + e(kyTen(kyHop(S.ttKy), S.ttNgay || homQua())) + "</span>" +
                '<span class="dt-dd-nut"><button type="button" class="btn btn-light btn-sm" data-ddai><i class="fas fa-magic" aria-hidden="true"></i> Tóm tắt hôm qua</button>' +
                '<label class="dt-mu" style="display:inline-flex;align-items:center;gap:6px;font-size:12px;font-weight:400;min-height:41px"><input type="checkbox" data-ddtat' + (tat ? " checked" : "") + '> Tắt hiệu ứng hoa / pháo</label></span></h4>' +
                '<div data-ddthan><div class="dt-rong">Đang tải…</div></div><div data-ddkq></div>' +
                '<div class="dt-mu" style="font-size:12px;margin-top:6px">Mỗi ngày làm việc: chấm công đúng hạn mọi dự án phụ trách (50) + vào xem màn chấm công (20) + kiểm tra / duyệt / sửa công (30). Đạt từ 70 điểm và không có dấu hiệu «chấm cho có». Cả tuần Đạt → cộng điểm KPI tháng + lên Bảng vinh danh + bản tin thứ Hai cho cả công ty.</div></div>';
            box.querySelector("[data-ddtat]").onchange = function () { if (window.SBHieuUng && SBHieuUng.tatHieuUng) SBHieuUng.tatHieuUng(this.checked); };
            box.querySelector("[data-ddai]").onclick = function () {
                var kq = box.querySelector("[data-ddkq]"), b = this; b.disabled = true; kq.innerHTML = '<div class="dt-dd-ai dt-mu">Đang tóm tắt…</div>';
                api("qlcc-deudan-ai", {}).then(function (d) {
                    var r = d && d.KetQua, ds = (d && d.Ds) || [];
                    function li(a) { return a && a.length ? "<ul>" + a.map(function (x) { return "<li>" + e(x) + "</li>"; }).join("") + "</ul>" : ""; }
                    kq.innerHTML = '<div class="dt-dd-ai">' + (r ? "<b>" + e(r.tom_tat || "") + "</b>" + (r.tot && r.tot.length ? "<div>Làm tốt:</div>" + li(r.tot) : "") + (r.can_nhac && r.can_nhac.length ? "<div>Cần nhắc:</div>" + li(r.can_nhac) : "") +
                        (r.bat_thuong && r.bat_thuong.length ? "<div>Cần xem lại:</div>" + li(r.bat_thuong) : "") + '<div class="dt-mu" style="font-size:12px">Nguồn: ' + e(d.Ai) + " (tóm tắt từ số liệu, tên đã đổi thành mã khi gửi)</div>"
                        : (d && d.TomTat ? e(d.TomTat) : '<div class="dt-mu" style="font-size:12px">' + e((d && d.Loi) || "AI chưa bật") + " — bảng số:</div>" +
                            ds.map(function (x) { return "<div>" + (x.Dat ? "✓ " : "· ") + e(x.HoTen) + ": " + x.SoDungHan + "/" + x.SoDuAn + " dự án đúng hạn, " + x.LuotXem + " lượt xem, " + x.LuotKiemTra + " lượt kiểm tra — " + so(x.Diem) + " điểm" + (x.Co ? " ⚑ " + e(x.Co) : "") + "</div>"; }).join(""))) + "</div>";
                }).catch(function (x) { kq.innerHTML = '<div class="dt-dd-ai">' + e(x.message) + "</div>"; }).then(function () { b.disabled = false; });
            };
            var kk = kyKhoang(kyHop(S.ttKy), S.ttNgay || homQua()), hq = homQua(); if (kk.den > hq) kk.den = hq;
            api("qlcc-deudan", { Lenh: "ds", Tu: kk.tu, Den: kk.den }).then(function (ds) {
                var than = box.querySelector("[data-ddthan]"); ds = ds || [];
                if (!ds.length) { than.innerHTML = '<div class="dt-rong">Không có dữ liệu — chưa có ngày trách nhiệm chấm công dự án nào được đánh giá trong kỳ này (tính từ 16/12/2026; ngày hôm nay có kết quả từ ngày mai).</div>'; return; }
                than.innerHTML = ds.map(function (x) {
                    var p = x.SoNgay ? Math.round(100 * x.SoNgayDat / x.SoNgay) : 0;
                    return '<div class="dt-dd-dong" data-tk="' + e(x.TaiKhoanId) + '"><span><b>' + e(x.HoTen || x.UserName) + "</b>" + (x.ChuoiNgay >= 3 ? ' <span title="Chuỗi ngày Đạt liên tiếp">🔥 ' + x.ChuoiNgay + "</span>" : "") +
                        (x.SoTuanDat ? ' <span class="dt-chip" title="Tuần đạt trọn">🏅 ' + x.SoTuanDat + " tuần</span>" : "") + (x.XemChiTiet ? ' <a href="#" data-ddlich>Xem lịch</a>' : "") + "</span>" +
                        '<span class="dt-dd-ong" title="' + x.SoNgayDat + "/" + x.SoNgay + ' ngày Đạt"><i style="width:' + Math.max(2, p) + '%"></i></span>' +
                        '<span class="dt-dd-so"><b>' + x.SoNgayDat + "/" + x.SoNgay + '</b> <span class="dt-mu">ngày Đạt</span>' + (x.DiemCong > 0 ? ' · <b class="dt-duong">+' + so(x.DiemCong, 2) + "</b> KPI" : "") +
                        (x.SoCo ? ' · <span class="dt-am" title="Ngày có dấu hiệu chấm cho có">⚑ ' + x.SoCo + "</span>" : "") + "</span></div>";
                }).join("");
                [].forEach.call(than.querySelectorAll("[data-ddlich]"), function (a) {
                    a.onclick = function (ev) {
                        ev.preventDefault(); var dong = a.closest("[data-tk]"), cu = dong.querySelector(".dt-dd-lich");
                        if (cu) { cu.remove(); var t2 = dong.querySelector(".dt-dd-tuan"); if (t2) t2.remove(); return; }
                        api("qlcc-deudan", { Lenh: "ct", TaiKhoanId: dong.getAttribute("data-tk"), Tu: kk.tu, Den: kk.den }).then(function (d) {
                            var ng = (d && d.Ngay) || [], tu = (d && d.Tuan) || [];
                            var l = document.createElement("div"); l.className = "dt-dd-lich";
                            l.innerHTML = ng.length ? ng.map(function (o) {
                                var c = o.Co ? "co" : o.Dat ? "dat" : "chua";
                                var t = o.Ngay.split("-").reverse().join("/") + " · " + so(o.Diem) + " điểm (chấm " + so(o.DiemCham) + " · xem " + so(o.DiemXem) + " · kiểm tra " + so(o.DiemKiemTra) + ")\n" +
                                    o.SoDungHan + "/" + o.SoDuAn + " dự án đúng hạn · " + o.LuotXem + " lượt xem · " + o.LuotKiemTra + " lượt kiểm tra" +
                                    (o.Co ? "\n⚑ " + String(o.Co).split(",").filter(Boolean).map(function (k) { return CO_DD[k] || k; }).join("; ") : "") + (o.Chot ? "" : "\nChưa hết hạn chấm — số còn đổi");
                                return '<span class="dt-dd-o ' + c + (o.Chot ? "" : " cho") + '" title="' + e(t) + '"' + (ng.length > 35 ? ' style="width:auto;padding:0 6px"' : "") + ">" + (ng.length > 35 ? o.Ngay.slice(8, 10) + "/" + o.Ngay.slice(5, 7) : +o.Ngay.slice(8)) + "</span>";
                            }).join("") : '<span class="dt-mu">Không có dữ liệu.</span>';
                            dong.appendChild(l);
                            if (tu.length) { var w2 = document.createElement("div"); w2.className = "dt-dd-tuan"; w2.innerHTML = tu.slice(0, 4).map(function (x) { return "<p>🏅 " + e(x.LoiKhen) + (x.LoiKhenAI ? " <i>(" + e(x.LoiKhenAI) + ")</i>" : "") + "</p>"; }).join(""); dong.appendChild(w2); }
                        }).catch(function (x) { bao(x.message, true); });
                    };
                });
                // hoa nhẹ khi chính mình đang có chuỗi ≥ 5 ngày (một lần / ngày / máy)
                var toi = ds.filter(function (x) { return x.XemChiTiet && x.ChuoiNgay >= 5; })[0], k = "sbdd.hoa." + new Date().toISOString().slice(0, 10);
                try { if (toi && window.SBHieuUng && SBHieuUng.hoa && !localStorage.getItem(k) && document.querySelector('[data-tk="' + toi.TaiKhoanId + '"]')) { localStorage.setItem(k, "1"); SBHieuUng.hoa({ el: box }); } } catch (x) { }
            }).catch(function (x) { var t = box.querySelector("[data-ddthan]"); if (t) t.innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
        }

        // 10/12/2026: link sâu ?tab=toi|bang|cham|kn|thuong|thang (biểu tượng KPI trên header → «KPI của tôi» / «Điểm tích luỹ mọi người»)
        (function () { var t = (/[?&]tab=([a-z]+)/.exec(location.search) || [])[1], b = t && t !== "cty" ? el.querySelector("[data-t=" + t + "]") : null;
            if (b) { [].forEach.call(el.querySelectorAll("[data-t]"), function (x) { x.classList.toggle("on", x === b); }); mo(t); } else mo("toi"); })();
    }
    /* ---------- 03/12/2026: SO SÁNH điểm của mọi người được trả lương (NV + CTV) — trang chủ › Điểm tích luỹ ---------- */
    function soSanh(el, o) {
        o = o || {}; css(); if (typeof el === "string") el = document.querySelector(el); if (!el) return;
        var hn = new Date(), S = { nam: o.nam || hn.getFullYear(), thang: o.thang || hn.getMonth() + 1, loai: "", do: "Diem", d: null };
        el.classList.add("dt");
        function khung() {
            el.innerHTML = '<div class="dt-the dt-ss"><h4><i class="fas fa-chart-bar"></i> So sánh điểm — nhân viên & CTV được trả lương<span class="dt-mu dt-ss-ky" style="font-weight:400;font-size:12px"></span></h4>' +
                '<div class="dt-bar"><select data-k="thang" aria-label="Tháng">' + Array.apply(null, Array(12)).map(function (_, i) { return '<option value="' + (i + 1) + '"' + (i + 1 === S.thang ? " selected" : "") + ">Tháng " + (i + 1) + "</option>"; }).join("") + "</select>" +
                '<select data-k="nam" aria-label="Năm">' + [0, 1].map(function (i) { var y = hn.getFullYear() - i; return "<option" + (y === S.nam ? " selected" : "") + ">" + y + "</option>"; }).join("") + "</select>" +
                '<select data-k="do" aria-label="Chỉ số"><option value="Diem">Điểm tháng</option><option value="TichLuyNam">Tích luỹ năm</option></select>' +
                '<span class="dt-ss-chip"></span></div><div class="dt-ss-than"><div class="dt-rong">Đang tính điểm…</div></div></div>';
            el.querySelector("[data-k=do]").value = S.do;
            el.querySelectorAll("select").forEach(function (s) { s.onchange = function () { S[s.getAttribute("data-k")] = s.getAttribute("data-k") === "do" ? s.value : +s.value; if (s.getAttribute("data-k") === "do") ve(); else tai(); }; });
        }
        function tai() {
            el.querySelector(".dt-ss-than").innerHTML = '<div class="dt-rong">Đang tính điểm…</div>';
            api("so-sanh", { Nam: S.nam, Thang: S.thang }).then(function (d) { S.d = d || {}; ve(); }).catch(function (x) { el.querySelector(".dt-ss-than").innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
        }
        function ve() {
            var ds = (S.d.Dong || []), ky = S.d.Ky || {};
            el.querySelector(".dt-ss-ky").textContent = " · tháng " + S.thang + "/" + S.nam + (ky.ThangTraLuong && ky.ThangTraLuong !== S.thang ? " (danh sách trả lương T" + ky.ThangTraLuong + ")" : "");
            var dem = { "": ds.length, NV: ds.filter(function (x) { return x.Loai === "NV"; }).length, CTV: ds.filter(function (x) { return x.Loai === "CTV"; }).length };
            el.querySelector(".dt-ss-chip").innerHTML = [["", "Tất cả"], ["NV", "Nhân viên"], ["CTV", "CTV"]].map(function (c) { return '<button type="button" class="dt-chip' + (S.loai === c[0] ? " dt-ss-on" : "") + '" data-l="' + c[0] + '">' + c[1] + " <b>" + dem[c[0]] + "</b></button>"; }).join(" ");
            el.querySelectorAll(".dt-ss-chip button").forEach(function (b) { b.onclick = function () { S.loai = b.getAttribute("data-l"); ve(); }; });
            var l = ds.filter(function (x) { return !S.loai || x.Loai === S.loai; }).slice().sort(function (a, b) { return (b[S.do] == null ? -1e9 : +b[S.do]) - (a[S.do] == null ? -1e9 : +a[S.do]); });
            var co = l.filter(function (x) { return x[S.do] != null; }), max = Math.max.apply(null, [1].concat(co.map(function (x) { return +x[S.do]; }))), tb = co.length ? co.reduce(function (a, x) { return a + +x[S.do]; }, 0) / co.length : null;
            var toi = l.filter(function (x) { return x.LaToi; })[0], hang = toi ? co.indexOf(toi) + 1 : 0;
            el.querySelector(".dt-ss-than").innerHTML = (l.length ? '<div class="dt-ss-tom">' + (tb != null ? "Trung bình <b>" + so(tb) + "</b> · " : "") + co.length + "/" + l.length + " người có điểm" + (hang ? " · Bạn xếp <b>" + hang + "/" + co.length + "</b>" : "") + "</div>" +
                '<div class="dt-ss-ds">' + l.map(function (x) {
                    var v = x[S.do], w = v == null ? 0 : Math.max(2, v / max * 100);
                    return '<div class="dt-ss-dong' + (x.LaToi ? " is-toi" : "") + '" title="' + e(x.HoTen + " · " + (x.PhongBan || "") + " · " + (v == null ? "chưa có điểm" : so(v))) + '"><span class="dt-ss-ten">' + e(x.HoTen || "") + ' <small>' + (x.Loai === "CTV" ? "CTV" : "NV") + "</small>" +
                        /* 04/12/2026: dòng phụ dưới tên — phòng ban · chức vụ · tài khoản */
                        ([x.PhongBan, x.ChucVu, x.TaiKhoan].filter(Boolean).length ? '<span class="dt-ss-phu">' + [x.PhongBan, x.ChucVu, x.TaiKhoan].filter(Boolean).map(e).join(" · ") + "</span>" : "") + "</span>" +
                        '<span class="dt-ss-ong"><i style="width:' + w.toFixed(1) + '%"></i>' + (tb != null && S.do === "Diem" ? '<em style="left:' + (tb / max * 100).toFixed(1) + '%"></em>' : "") + "</span>" +
                        "<b>" + (v == null ? '<span class="dt-mu">—</span>' : so(v)) + "</b>" + (S.do === "Diem" ? loai(x.XepLoai) : "") + "</div>";
                }).join("") + "</div>" : '<div class="dt-rong">Chưa có danh sách trả lương trong kỳ.</div>') +
                '<div class="dt-mu" style="font-size:11.5px;margin-top:8px">Điểm tích luỹ cả năm là căn cứ quy đổi thưởng cuối năm (quỹ thưởng chia theo tỷ lệ tích luỹ). Tháng chưa chốt là điểm tạm tính theo thời gian thực. «—» = chưa có việc / giờ công được tính trong tháng. Vạch dọc = điểm trung bình.</div>';
        }
        if (!document.getElementById("sbdt-ss-css")) {
            var s = document.createElement("style"); s.id = "sbdt-ss-css";
            s.textContent = ".dt-ss-chip{display:inline-flex;gap:6px;flex-wrap:wrap}.dt-ss-chip .dt-chip{cursor:pointer}.dt-ss-chip .dt-ss-on{border-color:var(--primary-color,#4f46e5);color:var(--primary-color,#4f46e5);background:var(--primary-color-soft,#f6f9ff)}" +
                ".dt-ss-tom{font-size:13px;color:var(--font-color,#6b7280);margin:0 0 8px}.dt-ss-ds{display:flex;flex-direction:column;gap:4px;max-height:420px;overflow:auto}" +
                ".dt-ss-dong{display:grid;grid-template-columns:minmax(120px,26%) 1fr 54px 30px;gap:8px;align-items:center;font-size:13px;padding:2px 4px;border-radius:6px}" +
                ".dt-ss-dong.is-toi{background:var(--primary-color-soft,#f6f9ff);font-weight:600}.dt-ss-ten{white-space:nowrap;overflow:hidden;text-overflow:ellipsis;color:var(--text-color,#374151)}.dt-ss-ten small{color:var(--font-color,#9aa3af);font-weight:400}" +
                ".dt-ss-phu{display:block;margin-top:1px;font-size:11.5px;font-weight:400;color:var(--font-color,#8a93a3);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.dt-ss-dong{padding-top:4px;padding-bottom:4px}" +
                ".dt-ss-ong{position:relative;height:10px;background:var(--bg-color,#f2f4f7);border-radius:5px}.dt-ss-ong i{position:absolute;left:0;top:0;bottom:0;border-radius:5px;background:color-mix(in srgb,var(--primary-color,#4f46e5) 55%,var(--color-white,#fff))}" +
                ".dt-ss-dong.is-toi .dt-ss-ong i{background:var(--primary-color,#4f46e5)}.dt-ss-ong em{position:absolute;top:-3px;bottom:-3px;width:2px;background:var(--font-color,#6b7280);opacity:.6}.dt-ss-dong b{text-align:right;font-variant-numeric:tabular-nums}" +
                "@media (max-width:575.98px){.dt-ss-dong{grid-template-columns:minmax(90px,34%) 1fr 44px 26px}}";
            document.head.appendChild(s);
        }
        khung(); tai();
    }

    // 06/12/2026: khoá theo đặc tả «Tính điểm tích luỹ» — thiếu khoá = như phiên bản cũ (tắt)
    function dacTa(td) {
        var cc = td.chuyenCan || {}, mt = td.mienTru || {}, kl = td.khongLoi || {};
        function cn(n, v, t) { return '<label>' + t + '<select data-n="' + n + '"><option value="true"' + (v === true ? " selected" : "") + '>Có</option><option value="false"' + (v === true ? "" : " selected") + ">Không</option></select></label>"; }
        function sn(n, v, t, st, ph) { return '<label>' + t + '<input type="number" step="' + (st || 1) + '" data-n="' + n + '" value="' + (v == null ? "" : v) + '"' + (ph ? ' placeholder="' + ph + '"' : "") + "></label>"; }
        return '<div style="margin-top:12px"><b>Chuyên cần giờ công · miễn trừ · chống phạt kép</b> <span class="dt-mu">(điểm/trần chuyên cần sửa ở dòng «Chuyên cần» trong bảng Cộng / Trừ; giờ chuẩn/ngày ở Nhắc thiếu giờ công)</span></div>' +
            '<div class="dt-f" style="margin-top:6px">' +
            cn("chuyenCan.bat", cc.bat, "Chấm chuyên cần theo ngày") + sn("chuyenCan.dungSai", cc.dungSai, "Dung sai thiếu (giờ)", 0.5, "0") + sn("chuyenCan.anHanGio", cc.anHanGio, "Ân hạn ghi giờ sau 24:00 (giờ)", 1, "0") +
            cn("mienTru.ceo", mt.ceo, "Miễn tính điểm CEO") + cn("mienTru.ngoaiDienLuong", mt.ngoaiDienLuong, "Miễn người không hưởng lương") +
            cn("loiChiTinhLoiThat", td.loiChiTinhLoiThat, "Chỉ đếm lỗi thật (có lỗi)") + cn("traVeTachLoi", td.traVeTachLoi, "Trả về không trừ trùng lỗi cùng ngày") +
            sn("khongLoi.doKhoToiThieu", kl.doKhoToiThieu, "«Không lỗi»: độ khó tối thiểu (1–5★)", 1, "không xét") + cn("khongLoi.canNghiemThu", kl.canNghiemThu, "«Không lỗi»: cần nghiệm thu độc lập") +
            sn("otUuTienTu", td.otUuTienTu, "Việc gấp: mức ưu tiên từ", 1, "chỉ OT") + "</div>" +
            // 10/12/2026: tăng ca trong điểm tích luỹ ($.otTichLuy) — chỉ đổi giờ quy đổi tích luỹ, không đổi lương
            '<div style="margin-top:12px"><b>Tăng ca trong điểm tích luỹ</b> <span class="dt-mu">(chỉ ảnh hưởng điểm tích luỹ; lương tăng ca không đổi)</span></div>' +
            '<div class="dt-f" style="margin-top:6px">' +
            cn("otTichLuy.bat", (td.otTichLuy || {}).bat, "Áp dụng quy tắc tăng ca") +
            '<label>Áp dụng từ ngày<input type="date" data-n="otTichLuy.apDungTu" value="' + e((td.otTichLuy || {}).apDungTu || "") + '"></label>' +
            sn("otTichLuy.tranGioThang", (td.otTichLuy || {}).tranGioThang, "Tối đa giờ tăng ca / tháng", 1, "không giới hạn") +
            cn("otTichLuy.chiKhopChamCong", (td.otTichLuy || {}).chiKhopChamCong, "Chỉ tính ngày khớp chấm công") +
            sn("otTichLuy.heSoNgayNghi", (td.otTichLuy || {}).heSoNgayNghi, "Hệ số tăng ca ngày nghỉ / lễ", 0.1, "1") + "</div>";
    }
    /* ---------- Thang điểm (phiên bản + ngày hiệu lực) — dùng ở màn Điểm đánh giá và Cấu hình chung (06/12/2026) ---------- */
    function thangDiem(nd) {
        css(); if (typeof nd === "string") nd = document.querySelector(nd); if (!nd) return; nd.classList.add("dt");
            api("thang-diem", {}).then(function (d) {
                var ds = d.PhienBan || [], hh = d.HienHanh || {}, cur = ds.filter(function (x) { return x.IsActived !== false && x.IsActived !== 0; })[0] || hh, td = (cur && cur.ThamSoJson) || {};   // 06/12: bỏ qua phiên bản đã tắt (IsActived=0)
                function o(l, k) { return (l || []).map(function (x, i) { return "<tr><td>" + e(x.ten) + '</td><td class="so"><input type="number" step="0.5" data-n="' + k + "." + i + '.diem" value="' + (x.diem == null ? "" : x.diem) + '" style="width:70px"></td><td class="so"><input type="number" step="0.5" data-n="' + k + "." + i + '.tran" value="' + (x.tran == null ? "" : x.tran) + '" style="width:70px" placeholder="không"></td><td class="dt-mu">' + ({ TUDONG: "Tự động", CHAMTAY: "Chấm tay", CHAMCONG: "Chấm công", CUOITHANG: "Việc cuối tháng", CHUYENCAN: "Chuyên cần (ngày)" })[x.nguon] + "</td></tr>"; }).join(""); }
                nd.innerHTML = '<div class="dt-the"><h4>Phiên bản đang áp dụng: ' + (hh.PhienBan || "—") + (hh.HieuLucTu ? " · hiệu lực từ " + new Date(hh.HieuLucTu).toLocaleDateString("vi-VN") : "") + '</h4><table><thead><tr><th>Phiên bản</th><th>Hiệu lực từ</th><th>Ghi chú</th><th class="so">Đã dùng (người·tháng)</th></tr></thead><tbody>' +
                    ds.map(function (x) { var tat = x.IsActived === false || x.IsActived === 0; return "<tr" + (tat ? ' style="opacity:.55" title="Phiên bản đã tắt — không dùng để tính điểm"' : "") + "><td>" + x.PhienBan + (tat ? " <small>(đã tắt)</small>" : "") + "</td><td>" + new Date(x.HieuLucTu).toLocaleDateString("vi-VN") + "</td><td>" + e(x.GhiChu || "") + '</td><td class="so">' + x.SoLanDung + "</td></tr>"; }).join("") + "</tbody></table></div>" +
                    '<div class="dt-the"><h4>Sửa / tạo phiên bản mới</h4><div class="dt-f">' +
                    '<label title="Hiệu lực từ ngày này: ngày/tháng tính điểm từ ngày này trở đi dùng phiên bản này; trước đó giữ phiên bản cũ">Ngày áp dụng<input type="date" data-g="hl" value="' + ((cur && cur.HieuLucTu) ? String(cur.HieuLucTu).slice(0, 10) : new Date().toISOString().slice(0, 8) + "01") + '"></label>' +
                    '<label>Điểm gốc<input type="number" data-n="diemGoc" value="' + (td.diemGoc || 100) + '"></label><label>Trần cộng<input type="number" data-n="tranCong" value="' + (td.tranCong || 20) + '"></label>' +
                    '<label>Chuẩn hoá<select data-n="chuanHoa"><option value="TYLE"' + (td.chuanHoa !== "SOLUONG" ? " selected" : "") + '>Theo tỷ lệ (P/a 2)</option><option value="SOLUONG"' + (td.chuanHoa === "SOLUONG" ? " selected" : "") + ">Theo số việc</option></select></label>" +
                    '<label>Hạn khiếu nại (ngày)<input type="number" data-n="khieuNaiNgay" value="' + (td.khieuNaiNgay || 5) + '"></label>' +
                    '<label>Điểm tích luỹ / giờ<input type="number" step="0.1" data-n="tichLuy.diemMoiGio" value="' + ((td.tichLuy || {}).diemMoiGio || 1) + '"></label>' +
                    '<label>Nhân hệ số điểm tháng<select data-n="tichLuy.nhanHeSo"><option value="true">Có</option><option value="false"' + ((td.tichLuy || {}).nhanHeSo === false ? " selected" : "") + ">Không</option></select></label>" +
                    '<label>Cách chia quỹ<select data-n="quy.cachChia"><option value="DUAN">Theo từng dự án</option><option value="CHUNG"' + ((td.quy || {}).cachChia === "CHUNG" ? " selected" : "") + ">Một quỹ chung</option></select></label>" +
                    '<label>Tỷ lệ trích mặc định (%)<input type="number" step="0.5" data-n="quy.tyLeTrichMacDinh" value="' + ((td.quy || {}).tyLeTrichMacDinh || 10) + '"></label>' +
                    '<label style="grid-column:1/-1">Ghi chú phiên bản<input type="text" data-g="gc" placeholder="VD: Điều chỉnh trần trễ hạn từ tháng 1/2027"></label></div>' +
                    '<div style="display:grid;grid-template-columns:1fr 1fr;gap:14px;margin-top:10px"><div><b>Cộng điểm</b><table><thead><tr><th>Tiêu chí</th><th class="so">Điểm</th><th class="so">Trần</th><th>Nguồn</th></tr></thead><tbody>' + o(td.cong, "cong") + '</tbody></table></div><div><b>Trừ điểm</b><table><thead><tr><th>Tiêu chí</th><th class="so">Điểm</th><th class="so">Trần</th><th>Nguồn</th></tr></thead><tbody>' + o(td.tru, "tru") + "</tbody></table></div></div>" +
                    dacTa(td) +
                    '<div style="margin-top:10px"><b>Xếp loại</b> ' + (td.xepLoai || []).map(function (x, i) { return '<span class="dt-chip">' + loai(x.ma) + " từ <input type='number' data-n='xepLoai." + i + ".tu' value='" + x.tu + "' style='width:60px;height:24px'></span>"; }).join(" ") + "</div>" +
                    '<details style="margin-top:10px"><summary>JSON nâng cao (Phụ lục I, mô tả bậc, nguồn…)</summary><textarea data-g="js" rows="14" style="width:100%;font-family:ui-monospace,Menlo,monospace;font-size:11.5px">' + e(JSON.stringify(td, null, 2)) + "</textarea></details>" +
                    '<div style="margin-top:10px;display:flex;gap:10px;align-items:center"><button type="button" class="btn btn-primary btn-sm" data-a="luu">Lưu thang điểm</button><span class="dt-mu">Phiên bản đã dùng để tính điểm sẽ không bị sửa — hệ thống tạo phiên bản mới, điểm các tháng cũ giữ nguyên căn cứ.</span></div></div>';
                nd.querySelector("[data-a=luu]").onclick = function () {
                    var js; try { js = JSON.parse(nd.querySelector('[data-g="js"]').value); } catch (x) { return bao("JSON nâng cao không hợp lệ.", 1); }
                    [].forEach.call(nd.querySelectorAll("[data-n]"), function (i) {
                        var p = i.getAttribute("data-n").split("."), o2 = js; for (var k = 0; k < p.length - 1; k++) { o2 = o2[isNaN(p[k]) ? p[k] : +p[k]] = o2[isNaN(p[k]) ? p[k] : +p[k]] || {}; }
                        var v = i.value, last = p[p.length - 1]; o2[last] = v === "" ? null : v === "true" ? true : v === "false" ? false : isNaN(v) ? v : +v;
                    });
                    api("thang-diem-luu", { Id: cur && cur.Id, HieuLucTu: nd.querySelector('[data-g="hl"]').value, ThamSoJson: JSON.stringify(js), GhiChu: nd.querySelector('[data-g="gc"]').value })
                        .then(function (r) { bao(r.Moi ? "Đã tạo phiên bản mới" : "Đã cập nhật phiên bản"); thangDiem(nd); }).catch(function (x) { bao(x.message, 1); });
                };
            }).catch(function (x) { nd.innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
    }
    /* ---------- 11/12/2026: lý do từng khoản trừ (api ly-do-tru) — dưới mỗi dòng tiêu chí trừ (tr[data-tru]); lý do không có dòng trừ (vd «lần đầu chỉ nhắc») thêm dòng 0 điểm ---------- */
    function ganLyDo(root, td, q) {
        return api("ly-do-tru", q).then(function (d) {
            var tb = root.querySelector("tbody");
            ((d && d.Ds) || []).forEach(function (g) {
                var ly = g.LyDo || []; if (!ly.length) return;
                var tr = root.querySelector('tr[data-tru="' + g.Ma + '"]');
                if (!tr) {
                    if (!tb) return;
                    [].forEach.call(tb.querySelectorAll("td[colspan]"), function (c) { c.parentNode.remove(); });
                    tr = document.createElement("tr"); tr.setAttribute("data-tru", g.Ma);
                    tr.innerHTML = "<td>" + e(tenTieuChi(td || {}, g.Ma, "TRU")) + ' <span class="dt-chip dt-mu">chỉ nhắc</span></td><td class="so dt-mu">0</td>'; tb.appendChild(tr);
                }
                var c0 = tr.cells[0]; if (c0.querySelector(".dt-lydo")) return;
                var li = ly.map(function (t) { return "<li>" + e(t) + "</li>"; }), nhieu = li.length > 4;
                c0.insertAdjacentHTML("beforeend", '<ul class="dt-lydo">' + li.slice(0, 4).join("") + (nhieu ? '<li class="dt-lydo-them"><button type="button" class="dt-nut-td">Xem thêm ' + (li.length - 4) + " lý do</button></li>" : "") + "</ul>");
                if (nhieu) c0.querySelector(".dt-lydo-them button").onclick = function () { this.parentNode.outerHTML = li.slice(4).join(""); };
            });
        }).catch(function () { });
    }
    /* ---------- 11/12/2026: chấm công dự án — mốc chấm công từng người quản lý × dự án + ngày nghỉ dự án (api /ChamCongNhanVien/ChamNhanhApi/tcda-*) ---------- */
    function ccApi(id, d) {
        return fetch("/ChamCongNhanVien/ChamNhanhApi/" + id, { method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(d || {}) })
            .then(function (r) { return r.json(); }).then(function (j) { if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || "Lỗi máy chủ"); return j.Data; });
    }
    function ngVN(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : "?"; }
    /* 12/12: hộp nhập lý do trong màn (thay window.prompt) — ✕ / Huỷ / Esc / bấm nền = không làm; Esc chỉ đóng hộp này (không đóng hộp bên dưới);
       Gọi: hoiLyDo(tieuDe, { batBuoc, goiY, goiYs:[…], nhan, moTa, nutOk, so: { nhan, giaTri } }, function (lyDo, so) { … }) — có «so» thì thêm ô số bắt buộc.
       Ít thao tác: lý do hay dùng (goiYs) bấm một chạm là gửi; Enter = gửi (Shift+Enter xuống dòng). Chỉ gọi hộp khi lý do bắt buộc. */
    function hoiLyDo(tieuDe, tc, lam) {
        css(); tc = tc || {};
        var ov = document.createElement("div"); ov.className = "dt-ov dt dt-ly-ov";
        ov.innerHTML = '<div class="dt-ly" role="dialog" aria-modal="true" aria-label="' + e(tieuDe) + '"><div class="dt-ly-dau"><h3>' + e(tieuDe) + '</h3><button type="button" class="dt-x" data-huy aria-label="Đóng">✕</button></div>' +
            (tc.moTa ? '<div class="dt-ly-mota">' + tc.moTa + '</div>' : '') +
            (tc.so ? '<label class="dt-ly-nhan">' + e(tc.so.nhan || "Giá trị mới") + '<input type="number" step="any" inputmode="decimal" data-so></label><div class="dt-ly-loi" data-loiso hidden>Nhập giá trị số.</div>' : '') +
            '<label class="dt-ly-nhan">' + e(tc.nhan || (tc.batBuoc ? "Lý do (bắt buộc, lưu lịch sử)" : "Lý do (tuỳ chọn, lưu lịch sử)")) + '<textarea rows="2" maxlength="500" data-ly></textarea></label>' +
            ((tc.goiYs || []).length ? '<div class="dt-ly-goiy">' + tc.goiYs.map(function (g) { return '<button type="button" data-gy="' + e(g) + '">' + e(g) + '</button>'; }).join("") + '</div>' : '') +
            '<div class="dt-ly-loi" data-loi hidden>Nhập lý do.</div><div class="dt-ly-nut"><button type="button" class="dt-ly-b" data-huy>Huỷ</button><button type="button" class="dt-ly-b dt-ly-ok" data-ok>' + e(tc.nutOk || "Đồng ý") + '</button></div></div>';
        document.body.appendChild(ov);
        var ta = ov.querySelector("[data-ly]"), oSo = ov.querySelector("[data-so]"); ta.value = tc.goiY || "";
        if (oSo) { oSo.value = tc.so.giaTri == null ? "" : String(tc.so.giaTri); oSo.oninput = function () { ov.querySelector("[data-loiso]").hidden = true; }; }
        setTimeout(function () { (oSo || ta).focus(); if (oSo) oSo.select(); }, 0);
        function dong() { ov.remove(); window.removeEventListener("keydown", phim, true); }
        function ok() {
            var v = null;
            if (oSo) { v = parseFloat(String(oSo.value).replace(",", ".")); if (oSo.value === "" || isNaN(v)) { ov.querySelector("[data-loiso]").hidden = false; oSo.focus(); return; } }
            var l = ta.value.trim(); if (tc.batBuoc && !l) { ov.querySelector("[data-loi]").hidden = false; ta.focus(); return; }
            dong(); lam(l, v);
        }
        function phim(ev) {
            if (ev.key === "Escape") { ev.stopImmediatePropagation(); ev.preventDefault(); dong(); }
            else if (ev.key === "Enter" && !ev.shiftKey && ov.contains(ev.target)) { ev.preventDefault(); ok(); }
        }
        window.addEventListener("keydown", phim, true);
        ov.onclick = function (ev) { if (ev.target === ov) dong(); };
        [].forEach.call(ov.querySelectorAll("[data-huy]"), function (b) { b.onclick = dong; });
        ov.querySelector("[data-ok]").onclick = ok;
        [].forEach.call(ov.querySelectorAll("[data-gy]"), function (g) { g.onclick = function () { ta.value = g.getAttribute("data-gy"); ok(); }; });
        ta.oninput = function () { ov.querySelector("[data-loi]").hidden = true; };
    }
    function hop(tieuDe, sau) {
        css();
        var ov = document.createElement("div"); ov.className = "dt-ov dt"; ov.innerHTML = '<div class="dt-hop" style="width:min(720px,96vw)" role="dialog" aria-label="' + e(tieuDe) + '"><div style="display:flex;align-items:flex-start;gap:8px;margin-bottom:10px"><h3 style="flex:1">' + e(tieuDe) + '</h3><button type="button" class="btn btn-light btn-sm" data-dong aria-label="Đóng">✕</button></div><div data-than><div class="dt-rong">Đang tải…</div></div></div>';
        document.body.appendChild(ov);
        function dong() { ov.remove(); document.removeEventListener("keydown", esc); if (sau && ov._doi) sau(); }
        function esc(ev) { if (ev.key === "Escape") dong(); }
        ov.onclick = function (ev) { if (ev.target === ov) dong(); }; ov.querySelector("[data-dong]").onclick = dong; document.addEventListener("keydown", esc);
        return ov;
    }
    function ccChiTiet(tk, nam, thang, sau) {
        var ov = hop("Thiếu chấm công dự án — tháng " + thang + "/" + nam, sau), than = ov.querySelector("[data-than]");
        ccApi("tcda-ct", { TaiKhoanId: tk, Nam: nam, Thang: thang }).then(function (d) {
            var t = d.TongHop || {}, ds = d.DuAn || [];
            than.innerHTML = '<div class="dt-kpi" style="margin-bottom:10px"><div><small>Ngày × dự án thiếu</small><b>' + (t.SoNgay || 0) + "</b></div><div><small>Điểm trừ</small><b class='" + (t.DiemTru > 0 ? "dt-am" : "") + "'>" + (t.DiemTru > 0 ? "−" + so(t.DiemTru) : t.LanDau ? "chỉ nhắc" : "0") + "</b><small>" + (t.LanDau ? "Lần đầu trong năm" : "") + "</small></div></div>" +
                (ds.length ? "<table><thead><tr><th>Dự án</th><th>Ngày không có chấm công</th></tr></thead><tbody>" + ds.map(function (x) {
                    return "<tr><td><b>" + e(x.MaDuAn) + "</b><div class='dt-mu'>" + e(x.TenDuAn || "") + "</div>" + (x.DungMocDA ? "<div class='dt-canh'>⚠ chưa khai mốc chấm công — đang dùng mốc dự án</div>" : "") + "</td><td>" + e(String(x.Ngay || "").replace(/,/g, ", ")) + "/" + thang + " <span class='dt-mu'>(" + x.SoNgay + " ngày)</span><div><button type='button' class='dt-nut-td' data-da='" + x.DuAnId + "'><i class='far fa-calendar-alt'></i> Mốc · ngày nghỉ dự án</button></div></td></tr>";
                }).join("") + "</tbody></table>" : '<div class="dt-rong">Không có dữ liệu</div>');
            [].forEach.call(than.querySelectorAll("[data-da]"), function (b) { b.onclick = function () { ov._doi = 1; mocCC({ DuAnId: b.getAttribute("data-da") }, function () { ov.remove(); ccChiTiet(tk, nam, thang, sau); }); }; });
        }).catch(function (x) { than.innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
    }
    // q: {DuAnId} → mọi người quản lý của dự án + ngày nghỉ dự án · {TaiKhoanId} → mọi dự án của người đó · {} → của tôi
    function mocCC(q, sau) {
        var ov = hop(q.DuAnId ? "Mốc chấm công · ngày nghỉ dự án" : "Mốc chấm công dự án", sau), than = ov.querySelector("[data-than]");
        function nap(d) {
            var ds = d.Ds || [];
            than.innerHTML = '<div class="dt-luuy"><i class="fas fa-info-circle"></i> Khai ngày <b>bắt đầu / kết thúc chấm công</b> của người quản lý ở từng dự án. Bỏ trống = lấy mốc dự án <span class="dt-canh">⚠</span>. Ai sửa: chính người quản lý, trưởng phòng của họ, ceo. Sửa lại mốc đã khai cần lý do; có lịch sử.' + (d.ChiTruChinh ? " Ngày thiếu chỉ tính <b>người phụ trách chính ★</b> (người khác chỉ chịu ngày được người chính uỷ quyền)." : "") + (d.TinhTuNgayGiao ? " Tính từ ngày được giao (cộng ân hạn)." : "") + '</div>' +
                (ds.length ? '<div style="overflow-x:auto"><table class="dt-moc"><thead><tr><th>' + (q.DuAnId ? "Người quản lý" : "Dự án") + "</th><th>Mốc dự án</th><th>Bắt đầu chấm công</th><th>Kết thúc chấm công</th><th class='so' title='Số ngày thiếu chấm công trong năm " + d.Nam + "'>Thiếu</th><th></th></tr></thead><tbody>" + ds.map(function (x, i) {
                    var dis = x.SuaDuoc ? "" : " disabled";
                    return "<tr data-i='" + i + "'><td><b>" + e(q.DuAnId ? (x.HoTen || x.UserName) : x.MaDuAn) + "</b><div class='dt-mu'>" + e(q.DuAnId ? x.UserName : (x.TenDuAn || "")) + "</div>" + (x.LaChinh ? "<div><span class='dt-chip' title='Người phụ trách chính chấm công dự án" + (x.ChinhDaChon ? " (đã chọn)" : " (mặc định: người được giao sớm nhất)") + "'>★ Phụ trách chính</span></div>" : "") +
                        (q.DuAnId && d.ChinhSuaDuoc && !x.LaChinh && !x.LaUyQuyen ? "<div><button type='button' class='dt-nut-td' data-chinh='" + x.TaiKhoanId + "'>★ Đặt làm phụ trách chính</button></div>" : "") +
                        (q.DuAnId && d.ChinhSuaDuoc && x.ChinhDaChon ? "<div><button type='button' class='dt-nut-td' data-chinhxoa>Về mặc định</button></div>" : "") +
                        (x.LaUyQuyen ? "<div class='dt-mu'>Nhận uỷ quyền</div>" : "") + (x.NgayGiao ? "<div class='dt-mu'>Giao " + ngVN(x.NgayGiao) + "</div>" : "") +
                        (x.DungMocDA ? "<div class='dt-canh'>⚠ chưa khai mốc</div>" : "") + (!x.CoNLD ? "<div class='dt-mu'>Chưa có người lao động — không tính</div>" : "") + "</td>" +
                        "<td class='dt-mu' style='white-space:nowrap;font-size:12px'>" + ngVN(x.DuAnBatDau) + "<br>" + ngVN(x.DuAnKetThuc) + "</td>" +
                        "<td><input type='date' data-bd value='" + (x.BatDau || "") + "'" + dis + " aria-label='Bắt đầu chấm công'></td><td><input type='date' data-kt value='" + (x.KetThuc || "") + "'" + dis + " aria-label='Kết thúc chấm công'></td>" +
                        "<td class='so'>" + (x.SoNgayThieu || 0) + "</td><td style='white-space:nowrap'>" + (x.SuaDuoc ? "<button type='button' class='btn btn-primary btn-sm' data-luu>Lưu</button> " : "") + (!q.DuAnId ? "<button type='button' class='dt-nut-td' data-da='" + x.DuAnId + "'>Ngày nghỉ dự án</button>" : "") + "</td></tr>";
                }).join("") + "</tbody></table></div>" : '<div class="dt-rong">Không có dữ liệu — chưa được phân công quản lý chấm công dự án nào.</div>') +
                (q.DuAnId ? '<h4 style="font-size:13px;margin:16px 0 6px">Ngày dự án nghỉ (không tính thiếu chấm công)</h4>' +
                    ((d.NgayNghi || []).length ? "<table><tbody>" + d.NgayNghi.map(function (n) { return "<tr><td style='white-space:nowrap'><b>" + ngVN(n.Ngay) + "</b></td><td>" + e(n.LyDo || "") + "<div class='dt-mu'>" + e(n.Nguoi || "") + "</div></td><td>" + (d.NghiSuaDuoc ? "<button type='button' class='btn btn-link btn-sm p-0 text-danger' data-xoa='" + n.Ngay + "'>Bỏ</button>" : "") + "</td></tr>"; }).join("") + "</tbody></table>" : '<div class="dt-mu">Chưa có ngày nghỉ nào trong năm.</div>') +
                    (d.NghiSuaDuoc ? '<div class="dt-bar" style="margin-top:8px"><input type="date" data-nn aria-label="Ngày nghỉ"><input type="text" data-nnly placeholder="Lý do (mưa, chờ hồ sơ…)" style="flex:1;min-width:160px"><button type="button" class="btn btn-light btn-sm" data-nnthem>＋ Thêm ngày nghỉ</button></div>' : "") +
                    '<div style="margin-top:12px"><button type="button" class="dt-nut-td" data-ls><i class="fas fa-history"></i> Lịch sử sửa mốc / ngày nghỉ</button><div data-lsd></div></div>' : "");
            [].forEach.call(than.querySelectorAll("tr[data-i]"), function (tr) {
                var x = ds[+tr.getAttribute("data-i")], b = tr.querySelector("[data-luu]"), dn = tr.querySelector("[data-da]");
                if (dn) dn.onclick = function () { mocCC({ DuAnId: dn.getAttribute("data-da") }); };
                if (!b) return;
                b.onclick = function () {
                    var bd = tr.querySelector("[data-bd]").value, kt = tr.querySelector("[data-kt]").value, ly = "";
                    if (bd && kt && kt < bd) return bao("Ngày kết thúc phải sau ngày bắt đầu.", 1);
                    var luu = function (ly) {
                        b.disabled = true;
                        ccApi("tcda-moc-luu", { DuAnId: x.DuAnId, TaiKhoanId: x.TaiKhoanId, BatDau: bd, KetThuc: kt, LyDo: ly }).then(function () { ov._doi = 1; bao("Đã lưu mốc chấm công — điểm tháng tính lại theo mốc mới."); ccApi("tcda-moc-ds", q).then(nap); })
                            .catch(function (er) { b.disabled = false; bao(er.message, 1); });
                    };
                    if (x.BatDau || x.KetThuc) hoiLyDo("Sửa lại mốc chấm công — " + (x.HoTen || x.UserName || x.MaDuAn || ""), { batBuoc: true, goiYs: ["Khai nhầm ngày", "Được giao muộn hơn", "Dự án kéo dài", "Kết thúc sớm"] }, luu); else luu("");
                };
            });
            // 12/12: chọn / bỏ người phụ trách chính (lý do bắt buộc khi đổi người đã chọn; lịch sử chung «Lịch sử sửa mốc»)
            var daChon = ds.some(function (x) { return x.ChinhDaChon; });
            [].forEach.call(than.querySelectorAll("[data-chinh],[data-chinhxoa]"), function (b) { b.onclick = function () {
                var xoa = b.hasAttribute("data-chinhxoa");
                var luu = function (ly) {
                    b.disabled = true;
                    ccApi("tcda-chinh-luu", xoa ? { DuAnId: q.DuAnId, Xoa: true, LyDo: ly } : { DuAnId: q.DuAnId, TaiKhoanId: b.getAttribute("data-chinh"), LyDo: ly })
                        .then(function (r) { ov._doi = 1; bao("Đã đổi người phụ trách chính — ngày thiếu chấm công tính theo người mới."); nap(r); }).catch(function (er) { b.disabled = false; bao(er.message, 1); });
                };
                if (!daChon) return luu("");
                var nguoi = xoa ? null : ds.filter(function (x) { return String(x.TaiKhoanId) === b.getAttribute("data-chinh"); })[0];
                hoiLyDo(xoa ? "Trả về mặc định (người được giao sớm nhất)" : "Đổi người phụ trách chính → " + ((nguoi && (nguoi.HoTen || nguoi.UserName)) || ""), { batBuoc: true, goiYs: xoa ? ["Chọn nhầm người"] : ["Người này theo dõi chính", "Đổi người phụ trách", "Chọn nhầm người"] }, luu);
            }; });
            var bt = than.querySelector("[data-nnthem]");
            if (bt) bt.onclick = function () {
                var ng = than.querySelector("[data-nn]").value, ly = than.querySelector("[data-nnly]").value.trim();
                if (!ng || !ly) return bao("Chọn ngày và ghi lý do dự án nghỉ.", 1);
                ccApi("tcda-nghi-luu", { DuAnId: q.DuAnId, Ngay: ng, LyDo: ly }).then(function (r) { ov._doi = 1; nap(r); }).catch(function (er) { bao(er.message, 1); });
            };
            [].forEach.call(than.querySelectorAll("[data-xoa]"), function (b) { b.onclick = function () { if (!confirm("Bỏ ngày nghỉ " + ngVN(b.getAttribute("data-xoa")) + "? Ngày này sẽ tính thiếu chấm công nếu không có chấm công.")) return; ccApi("tcda-nghi-luu", { DuAnId: q.DuAnId, Ngay: b.getAttribute("data-xoa"), Xoa: true }).then(function (r) { ov._doi = 1; nap(r); }).catch(function (er) { bao(er.message, 1); }); }; });
            var bl = than.querySelector("[data-ls]");
            if (bl) bl.onclick = function () {
                ccApi("tcda-ls", { DuAnId: q.DuAnId }).then(function (l) {
                    than.querySelector("[data-lsd]").innerHTML = (l || []).length ? "<table style='margin-top:6px'><tbody>" + l.map(function (h) { return "<tr><td class='dt-mu' style='white-space:nowrap'>" + e(h.Luc) + "<div>" + e(h.Nguoi || "") + "</div></td><td>" + (h.Loai === "MOC" ? "Mốc của <b>" + e(h.NguoiQuanLy || "") + "</b>: " + (h.BatDauCu || h.KetThucCu ? ngVN(h.BatDauCu) + "–" + ngVN(h.KetThucCu) : "chưa khai") + " → " + (h.BatDauMoi || h.KetThucMoi ? ngVN(h.BatDauMoi) + "–" + ngVN(h.KetThucMoi) : "bỏ trống (mốc dự án)") + (h.LyDo ? " — " + e(h.LyDo) : "") : h.Loai === "CHINH" ? e(h.LyDo || "") : ngVN(h.Ngay) + ": " + e(h.LyDo || "")) + "</td></tr>"; }).join("") + "</tbody></table>" : '<div class="dt-mu">Chưa có lịch sử.</div>';
                }).catch(function (er) { bao(er.message, 1); });
            };
        }
        ccApi("tcda-moc-ds", q).then(nap).catch(function (x) { than.innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
    }
    window.SBDT = { trang: trang, the: the, api: api, soSanh: soSanh, thangDiem: thangDiem, mocCC: function (duAnId) { mocCC(duAnId ? { DuAnId: duAnId } : {}); } };
})();
