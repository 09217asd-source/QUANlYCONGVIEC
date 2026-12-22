/* 15/12/2026 — «QUẢN LÝ KHO LƯU TRỮ & HIỆU NĂNG MÁY CHỦ» — ĐỢT 1 CHỈ ĐỌC
   Thiết kế: DOCUMENTS/HeThong/ThietKe_LuuTru_DiDong_GiamSatMayChu_15-12.md
   Dùng ở: /CauHinhHeThong/KhoLuuTru và tab «Kho lưu trữ & Máy chủ» của /CauHinhHeThong.
   API: /CauHinhHeThong/KhoLuuTruApi/{tong-quan|theo-nam|quet-tep} → BE api/system/kholuutru/…
   Tổng quan tự làm mới 30 giây khi trang đang hiện; «theo năm» và «quét tệp» chỉ chạy khi bấm nút (máy chủ nhớ 15 / 30 phút).
   15/12: khối «Cất kho · Dọn · Phục hồi» (SBCatKho) — cất theo năm cũ nhất trước + xoá trên máy chủ, gói tải về / tải lên, phục hồi, lịch sử;
   nút theo quyền từng thao tác (Xoá / Cập nhật / Thống kê) của chức năng cauhinhhethong_kholuutrucontroller.
   16/12: khối «Tối ưu kho tệp» nạp từ sb-khotep.js (SBKhoTep) — đặt trên khối Cất kho.
   SBKhoLuuTru.mount($el) */
(function (w, $) {
    "use strict";
    if (w.SBKhoLuuTru) return;
    var E = function (s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var API = "/CauHinhHeThong/KhoLuuTruApi/";
    function DL(b) {
        if (b == null || isNaN(b)) return "—";
        var d = ["B", "KB", "MB", "GB", "TB"], i = 0, v = Number(b);
        while (v >= 1024 && i < d.length - 1) { v /= 1024; i++; }
        return (i === 0 ? v : v.toFixed(v >= 100 ? 0 : 1)).toString().replace(".", ",") + " " + d[i];
    }
    function SO(n) { return n == null ? "—" : Number(n).toLocaleString("vi-VN"); }
    function TG(giay) {
        if (giay == null) return "—";
        var n = Math.floor(giay / 86400), g = Math.floor(giay % 86400 / 3600), p = Math.floor(giay % 3600 / 60);
        return n ? n + " ngày " + g + " giờ" : (g ? g + " giờ " : "") + p + " phút";
    }
    function GIO(v) { var d = v ? new Date(v) : null; return d && !isNaN(d) ? d.toLocaleTimeString("vi-VN") + " " + d.toLocaleDateString("vi-VN") : ""; }
    function mucDo(pt) { return pt > 85 ? "do" : pt > 75 ? "vang" : "ok"; }

    function api(lenh, q) {
        var d = $.Deferred();
        $.ajax({ url: API + lenh + (q ? "?" + q : ""), type: "GET", dataType: "json", global: false, cache: false, timeout: 180000 })
            .done(function (r) { if (r && r.IsSuccess) d.resolve(r.Data); else d.reject((r && r.Message) || "Không lấy được số liệu."); })
            .fail(function (x) { d.reject(x && x.status === 403 ? (x.responseText || "Không có quyền.") : x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : (x && x.responseText && x.responseText.length < 300 ? x.responseText : "Không kết nối được máy chủ.")); });
        return d.promise();
    }

    function css() {
        if (document.getElementById("sbKltCss")) return;
        var s = document.createElement("style"); s.id = "sbKltCss";
        s.textContent =
            ".klt{display:flex;flex-direction:column;gap:10px}.klt *{box-sizing:border-box}" +
            ".klt-dau{display:flex;align-items:center;gap:10px;flex-wrap:wrap;min-height:var(--sb-cao-thanh,62px);padding:0 2px}" +
            ".klt-dau h2{flex:1 1 auto;margin:0;font-size:16px;font-weight:700;color:var(--text-title-color,#35445c);display:flex;align-items:center;gap:10px}.klt-dau h2 i{color:var(--primary-color,#3166b3);font-size:var(--sb-icon,25px)}" +
            ".klt-dau small{color:var(--text-muted,#6b7686);font-size:12.5px}" +
            ".klt .btn.klt-b{min-height:var(--sb-nut,41px);border-radius:var(--sb-bo-o,8px);min-width:max-content;padding:0 14px;display:inline-flex;align-items:center;justify-content:center;gap:8px;background:var(--bg-card,#fff);border:1px solid var(--border-color,#d6dbe3);color:var(--primary-color,#3166b3);font-weight:600}" +
            ".klt .btn.klt-b:disabled{opacity:.5;cursor:not-allowed}.klt .btn.klt-b.nho{min-height:34px;padding:0 10px;font-size:12.5px}" +
            ".klt-luoi{display:grid;grid-template-columns:repeat(auto-fit,minmax(230px,1fr));gap:10px}" +
            ".klt-the{background:var(--bg-card,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-khung,10px);padding:14px 16px;display:flex;flex-direction:column;gap:10px;min-width:0}" +
            ".klt-the h3{margin:0;font-size:14px;font-weight:700;color:var(--text-title-color,#35445c);display:flex;align-items:center;gap:8px;flex-wrap:wrap}.klt-the h3 i{color:var(--primary-color,#3166b3)}.klt-the h3 .klt-phai{margin-left:auto;display:flex;gap:8px;align-items:center}" +
            ".klt-so{font-size:26px;font-weight:700;color:var(--text-title-color,#35445c);line-height:1.1}.klt-so small{font-size:13px;font-weight:500;color:var(--text-muted,#6b7686);margin-left:4px}" +
            ".klt-phu{font-size:12.5px;color:var(--text-muted,#6b7686);overflow-wrap:anywhere}" +
            ".klt-thanh{height:10px;border-radius:99px;background:var(--border-color-grid,#ecf0f5);overflow:hidden}.klt-thanh>i{display:block;height:100%;border-radius:99px;background:var(--success,#198754);transition:width .3s}" +
            ".klt-thanh.vang>i{background:var(--warning,#f0ad4e)}.klt-thanh.do>i{background:var(--danger,#dc3545)}" +
            ".klt-o{display:flex;flex-direction:column;gap:5px}.klt-o .dong{display:flex;justify-content:space-between;gap:8px;font-size:13px}.klt-o .dong b{overflow-wrap:anywhere}" +
            ".klt-o .dong .vang{color:var(--warning-dark,#b7791f)}.klt-o .dong .do{color:var(--danger,#dc3545)}" +
            ".klt-bang{width:100%;border-collapse:collapse;font-size:13px}.klt-bang th,.klt-bang td{padding:8px 10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);text-align:left;vertical-align:middle}" +
            ".klt-bang th{font-weight:600;color:var(--text-muted,#6b7686);white-space:nowrap;background:var(--bg-body,transparent)}.klt-bang td.s,.klt-bang th.s{text-align:right;white-space:nowrap}" +
            ".klt-bang tr.hien td{color:var(--text-muted,#6b7686)}.klt-cuon{overflow-x:auto}" +
            ".klt-nhan{display:inline-flex;align-items:center;padding:1px 8px;border-radius:999px;border:1px solid currentColor;font-size:11.5px;font-weight:600;white-space:nowrap}" +
            ".klt-nhan.xam{color:var(--text-muted,#6b7686)}.klt-nhan.vang{color:var(--warning-dark,#b7791f)}.klt-nhan.xanh{color:var(--primary-color,#3166b3)}" +
            ".klt-rong{padding:22px 12px;text-align:center;color:var(--text-muted,#6b7686);font-size:13px}" +
            ".klt-bao{padding:10px 12px;border-radius:var(--sb-bo-o,8px);border:1px solid currentColor;font-size:13px}.klt-bao.loi{color:var(--danger,#dc3545)}.klt-bao.canh{color:var(--warning-dark,#b7791f)}.klt-bao span{color:var(--text-color,#35445c)}" +
            ".klt-ghi{margin:0;font-size:12.5px;color:var(--text-muted,#6b7686);line-height:1.5}" +
            ".klt-2cot{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:10px}" +
            "@media (max-width:991.98px){.klt-2cot{grid-template-columns:minmax(0,1fr)}}" +
            "@media (max-width:767.98px){.klt-dau{min-height:0;padding:6px 0}.klt-dau .klt-nutdau{width:100%;display:grid;grid-template-columns:1fr;gap:8px}.klt-so{font-size:22px}.klt-bang th,.klt-bang td{padding:7px 8px}}";
        document.head.appendChild(s);
    }

    function theThanh(ten, icon, so, donVi, pt, phu) {
        var md = pt == null ? "ok" : mucDo(pt);
        return "<div class='klt-the'><h3><i class='fas fa-" + icon + "'></i>" + E(ten) + "</h3>" +
            "<div class='klt-so'>" + so + (donVi ? "<small>" + E(donVi) + "</small>" : "") + "</div>" +
            (pt == null ? "" : "<div class='klt-thanh " + md + "' title='" + pt.toFixed(1).replace(".", ",") + " %'><i style='width:" + Math.min(100, pt) + "%'></i></div>") +
            (phu ? "<div class='klt-phu'>" + phu + "</div>" : "") + "</div>";
    }

    function veTongQuan($k, d) {
        var m = d.MayChu || {}, h = "";
        var ramPt = m.RamTong && m.RamDung != null ? m.RamDung * 100 / m.RamTong : null;
        h += "<div class='klt-luoi'>";
        h += theThanh("CPU", "microchip", m.Cpu == null ? "—" : String(m.Cpu).replace(".", ","), m.Cpu == null ? "" : "%", m.Cpu, E(m.SoLoi + " lõi · " + (m.Ten || "")));
        h += theThanh("Bộ nhớ RAM", "memory", m.RamDung == null ? "—" : DL(m.RamDung), m.RamTong ? "/ " + DL(m.RamTong) : "", ramPt, "Tiến trình BE dùng " + DL(m.RamBe));
        h += theThanh("Thời gian chạy", "clock", TG(m.UptimeMayGiay), "", null, "Máy chủ từ lúc khởi động · BE chạy " + E(TG(m.UptimeBeGiay)) + "<br>" + E(m.HeDieuHanh || ""));
        // ổ đĩa
        var od = (d.ODia || []).map(function (o) {
            var pt = o.Tong ? o.Dung * 100 / o.Tong : 0, md = mucDo(pt);
            return "<div class='klt-o'><div class='dong'><b>" + E(o.Ten) + (o.Nhan ? " <span class='klt-phu'>" + E(o.Nhan) + "</span>" : "") + "</b><span class='" + (md === "ok" ? "" : md) + "'>" + pt.toFixed(1).replace(".", ",") + " %</span></div>" +
                "<div class='klt-thanh " + md + "'><i style='width:" + Math.min(100, pt) + "%'></i></div><div class='klt-phu'>Còn trống " + DL(o.Trong) + " / " + DL(o.Tong) + "</div></div>";
        }).join("");
        h += "<div class='klt-the'><h3><i class='fas fa-hdd'></i>Ổ đĩa máy chủ BE</h3>" + (od || "<div class='klt-rong'>Không đọc được ổ đĩa.</div>") +
            "<p class='klt-ghi'>Vàng &gt; 75 %, đỏ &gt; 85 %.</p></div>";
        h += "</div>";
        // CSDL
        var c = d.Csdl;
        if (!c) h += "<div class='klt-bao loi'><b>Không đọc được CSDL:</b> <span>" + E(d.LoiCsdl || "") + "</span></div>";
        else {
            var tep = (c.Tep || []).map(function (t) {
                var pt = t.DaDung != null && t.KichThuoc ? t.DaDung * 100 / t.KichThuoc : null;
                return "<tr><td><span class='klt-nhan " + (t.Loai === "LOG" ? "vang" : "xanh") + "'>" + (t.Loai === "LOG" ? ".ldf" : ".mdf") + "</span> " + E(t.Ten) +
                    "<div class='klt-phu'>" + E(t.DuongDan) + "</div></td><td class='s'>" + DL(t.KichThuoc) + "</td><td class='s'>" + (t.DaDung == null ? "—" : DL(t.DaDung) + (pt != null ? " (" + pt.toFixed(0) + " %)" : "")) + "</td></tr>";
            }).join("");
            var top = (c.Top || []).map(function (b, i) {
                return "<tr data-bang='" + E(b.Bang.replace(/^dbo\./, "")) + "'><td>" + (i + 1) + "</td><td>" + E(b.Bang) + (b.LaSaoLuu ? " <span class='klt-nhan xam'>sao lưu tay</span>" : "") +
                    "</td><td class='s'>" + SO(b.SoDong) + "</td><td class='s'>" + DL(b.KichThuoc) + "</td><td class='s klt-catkho'>—</td></tr>";
            }).join("");
            h += "<div class='klt-2cot'>" +
                "<div class='klt-the'><h3><i class='fas fa-database'></i>Cơ sở dữ liệu " + E(c.Ten) + "</h3>" +
                "<div class='klt-cuon'><table class='klt-bang'><thead><tr><th>Tệp</th><th class='s'>Kích thước</th><th class='s'>Đã dùng</th></tr></thead><tbody>" + tep + "</tbody></table></div>" +
                "<div class='klt-o'><div class='dong'><span>Dữ liệu trong bảng</span><b>" + DL(c.TongDuLieu) + " · " + SO(c.SoBang) + " bảng</b></div>" +
                (c.SaoLuuThuCong ? "<div class='dong'><span>Bảng sao lưu tay <code>_bk_*</code></span><b>" + SO(c.SaoLuuThuCong.SoBang) + " bảng · " + DL(c.SaoLuuThuCong.KichThuoc) + "</b></div>" : "") + "</div>" +
                "<p class='klt-ghi'>Tệp <b>.ldf</b> lớn mà «đã dùng» nhỏ: nhật ký giao dịch đã từng phình, sao lưu LOG tự động (Đợt 0) sẽ giữ nó không lớn thêm. Không tự thu nhỏ tệp.</p></div>" +
                "<div class='klt-the'><h3><i class='fas fa-table'></i>Top 10 bảng lớn nhất</h3><div class='klt-cuon'><table class='klt-bang klt-top'><thead><tr><th>#</th><th>Bảng</th><th class='s'>Số dòng</th><th class='s'>Dung lượng</th><th class='s' title='Phần dữ liệu thuộc các năm trước năm hiện tại — ước theo tỷ lệ số dòng'>Năm cũ (ước)</th></tr></thead><tbody>" +
                (top || "<tr><td colspan='5'><div class='klt-rong'>Không có dữ liệu</div></td></tr>") + "</tbody></table></div>" +
                "<p class='klt-ghi'>Cột «Năm cũ» có số sau khi bấm «Tính theo năm» bên dưới.</p></div></div>";
        }
        $k.html(h);
    }

    function veTheoNam($k, d, $goc) {
        var tepNam = {};
        (d.Tep || []).forEach(function (t) { var x = tepNam[t.Nam] = tepNam[t.Nam] || { so: 0, kt: 0, ds: [] }; x.so += t.SoTep; x.kt += t.KichThuoc; x.ds.push(t); });
        var nam = {};
        (d.TheoNam || []).forEach(function (r) { nam[r.Nam] = nam[r.Nam] || {}; nam[r.Nam].dl = r; });
        Object.keys(tepNam).forEach(function (y) { nam[y] = nam[y] || {}; nam[y].tep = tepNam[y]; });
        var ds = Object.keys(nam).sort();
        var rows = ds.map(function (y) {
            var r = nam[y], dl = r.dl || {}, tp = r.tep || { so: 0, kt: 0, ds: [] };
            var hienTai = String(d.NamHienTai) === y, khongRo = y === "?";
            var nguon = tp.ds.sort(function (a, b) { return b.KichThuoc - a.KichThuoc; }).slice(0, 3).map(function (t) { return E(t.Nguon) + " " + DL(t.KichThuoc); }).join(" · ");
            var nut = khongRo ? "" : hienTai ? "<span class='klt-nhan xam'>Năm đang chạy</span>" :
                "<button type='button' class='btn klt-b nho klt-dencat'><i class='fas fa-archive'></i>Cất kho…</button>";
            return "<tr class='" + (hienTai ? "hien" : "") + "'><td><b>" + (khongRo ? "Không rõ ngày" : E(y)) + "</b></td><td class='s'>" + SO(dl.SoDong || 0) + "</td><td class='s'>" + DL(dl.KichThuoc || 0) +
                "</td><td class='s'>" + SO(tp.so) + "</td><td class='s'>" + DL(tp.kt) + "</td><td><span class='klt-phu'>" + nguon + "</span></td><td>" + nut + "</td></tr>";
        }).join("");
        $k.html("<div class='klt-cuon'><table class='klt-bang'><thead><tr><th>Năm</th><th class='s'>Dòng dữ liệu</th><th class='s'>Dữ liệu (ước)</th><th class='s'>Tệp</th><th class='s'>Dung lượng tệp</th><th>Tệp nhiều nhất</th><th></th></tr></thead><tbody>" +
            (rows || "<tr><td colspan='7'><div class='klt-rong'>Không có dữ liệu</div></td></tr>") + "</tbody></table></div>" +
            (d.LoiTep ? "<div class='klt-bao canh'>Không đọc được tệp theo năm: <span>" + E(d.LoiTep) + "</span></div>" : "") +
            "<p class='klt-ghi'>Năm lấy theo cột ngày của từng bảng (Ngày tạo → Ngày → Thời gian…); bảng dưới 500 dòng (" + DL(d.BangNho && d.BangNho.KichThuoc) + ") và bảng không có cột ngày (" + DL(d.KhongCotNgay) +
            ") không chia năm. Tệp theo số ghi trong CSDL (có thể khác đĩa thật — dùng «Quét thư mục tệp»). Tính lúc " + E(GIO(d.Luc)) + " trong " + SO(d.ThoiGianMs) + " ms.</p>");
        // cột «Năm cũ» ở Top 10
        var bang = {}; (d.Bang || []).forEach(function (b) { bang[b.Bang] = b; });
        $goc.find("table.klt-top tbody tr[data-bang]").each(function () {
            var b = bang[$(this).attr("data-bang")], $o = $(this).find(".klt-catkho");
            if (!b) { $o.text("—"); return; }
            var tong = 0, cu = 0;
            Object.keys(b.TheoNam || {}).forEach(function (y) { var v = b.TheoNam[y]; tong += v; if (y !== "?" && +y < d.NamHienTai) cu += v; });
            $o.html(tong ? DL(b.KichThuoc * cu / tong) + " <span class='klt-phu'>(" + Math.round(cu * 100 / tong) + " %)</span>" : "—");
        });
    }

    function veQuetTep($k, d) {
        var ds = (d.TheoThuMuc || []).slice(0, 40).map(function (r) {
            return "<tr><td>" + E(r.ThuMuc) + "</td><td>" + E(r.Nam) + "</td><td class='s'>" + SO(r.SoTep) + "</td><td class='s'>" + DL(r.KichThuoc) + "</td></tr>";
        }).join("");
        $k.html((d.BiCat ? "<div class='klt-bao canh'>Quét quá 2 phút nên dừng giữa chừng — <span>số dưới đây chưa đủ.</span></div>" : "") +
            "<div class='klt-o'><div class='dong'><span>" + E(d.ThuMucGoc) + "</span><b>" + SO(d.SoTep) + " tệp · " + DL(d.TongKichThuoc) + "</b></div></div>" +
            "<div class='klt-cuon'><table class='klt-bang'><thead><tr><th>Thư mục</th><th>Năm sửa tệp</th><th class='s'>Tệp</th><th class='s'>Dung lượng</th></tr></thead><tbody>" +
            (ds || "<tr><td colspan='4'><div class='klt-rong'>Không có dữ liệu</div></td></tr>") + "</tbody></table></div>" +
            "<p class='klt-ghi'>40 nhóm lớn nhất. Năm theo ngày sửa tệp trên đĩa; khi đóng gói (Đợt 2) tệp sẽ theo năm của bản ghi CSDL. Quét lúc " + E(GIO(d.Luc)) + " trong " + SO(d.ThoiGianMs) + " ms.</p>");
    }

    // ============ 15/12/2026 — CẤT KHO · DỌN · PHỤC HỒI (BE/Helper/LuuTru/CatKhoDonDep.cs) ============
    // Chủ dự án: «cái nào cất kho thì cho admin cất kho và xoá luôn khi cất» · «đóng gói tuần tự từng năm cũ nhất» · «khi nào cần thì phục hồi lại».
    var GHI = "/CauHinhHeThong/KhoLuuTruGhi/";
    function ghi(lenh, du) {
        var d = $.Deferred();
        $.ajax({ url: GHI + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(du || {}), dataType: "json", global: false, timeout: 120000 })
            .done(function (r) { if (r && r.IsSuccess) d.resolve(r.Data); else d.reject((r && r.Message) || "Không thực hiện được."); })
            .fail(function (x) { d.reject(x && x.responseText && x.responseText.length < 400 ? x.responseText : "Không kết nối được máy chủ."); });
        return d.promise();
    }
    function cssCk() {
        if (document.getElementById("sbKltCkCss")) return;
        var s = document.createElement("style"); s.id = "sbKltCkCss";
        s.textContent =
            ".klt-ck{display:flex;flex-direction:column;gap:10px}" +
            ".klt-muc{border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-o,8px);padding:12px 14px;display:flex;flex-direction:column;gap:8px}" +
            ".klt-muc h4{margin:0;font-size:13.5px;font-weight:700;color:var(--text-title-color,#35445c);display:flex;gap:8px;align-items:center;flex-wrap:wrap}.klt-muc h4 i{color:var(--primary-color,#3166b3)}" +
            ".klt-nams{display:flex;flex-wrap:wrap;gap:6px}.klt-nams .klt-nhan{font-weight:500;padding:3px 10px}" +
            ".klt-hangnut{display:flex;flex-wrap:wrap;gap:8px;align-items:center}" +
            ".klt-chon{display:flex;flex-wrap:wrap;gap:6px 14px;max-height:220px;overflow:auto;font-size:12.5px}.klt-chon label{display:inline-flex;gap:6px;align-items:center;margin:0;cursor:pointer;min-height:28px}" +
            ".klt-tiendo{border:1px solid var(--primary-color,#3166b3);border-radius:var(--sb-bo-o,8px);padding:10px 12px;display:flex;flex-direction:column;gap:8px}" +
            ".klt-tiendo pre{margin:0;max-height:220px;overflow:auto;font-size:12px;white-space:pre-wrap;background:var(--bg-body,#f6f8fb);border-radius:6px;padding:8px;color:var(--text-color,#35445c)}" +
            ".klt-tiendo .klt-thanh>i{background:var(--primary-color,#3166b3)}.klt-tiendo.loi{border-color:var(--danger,#dc3545)}" +
            ".klt-nen{position:fixed;inset:0;background:rgba(0,0,0,.35);z-index:10050;display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".klt-hop{background:var(--bg-card,#fff);border-radius:var(--sb-bo-khung,10px);width:min(520px,100%);max-height:90vh;overflow:auto;box-shadow:0 10px 40px rgba(0,0,0,.25);display:flex;flex-direction:column}" +
            ".klt-hop-dau{min-height:var(--sb-cao-thanh,62px);display:flex;align-items:center;gap:10px;padding:0 10px 0 18px;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}" +
            ".klt-hop-dau b{flex:1;font-size:15px;color:var(--text-title-color,#35445c)}.klt-hop-dau button{width:var(--sb-nut,41px);height:var(--sb-nut,41px);border:0;background:none;color:var(--text-muted,#6b7686);font-size:18px;border-radius:8px}" +
            ".klt-hop-than{padding:14px 18px;display:flex;flex-direction:column;gap:10px;font-size:13.5px}.klt-hop-than input{min-height:var(--sb-nut,41px);border:1px solid var(--border-color,#d6dbe3);border-radius:var(--sb-bo-o,8px);padding:0 12px;font-size:15px;letter-spacing:2px}" +
            ".klt-hop-chan{display:grid;grid-template-columns:1fr 1fr;gap:8px;padding:12px 18px 16px}" +
            ".klt .btn.klt-b.nguy,.klt-hop .btn.klt-b.nguy{color:var(--danger,#dc3545)}" +
            ".klt-hop .btn.klt-b{min-height:var(--sb-nut,41px);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);border:1px solid var(--border-color,#d6dbe3);color:var(--primary-color,#3166b3);font-weight:600}" +
            "@media (max-width:767.98px){.klt-nen{padding:0;align-items:stretch}.klt-hop{width:100%;max-height:none;border-radius:0}.klt-hop-chan{position:sticky;bottom:0;background:var(--bg-card,#fff)}.klt-hangnut .btn{flex:1 1 100%}}";
        document.head.appendChild(s);
    }
    /** Hộp xác nhận gõ chữ (XOA / PHUCHOI) — có ✕, Esc, bấm nền để đóng. */
    function xacNhan(tieuDe, noiDungHtml, chu, nhanNut) {
        var d = $.Deferred();
        var $n = $("<div class='klt-nen' role='dialog' aria-modal='true'><div class='klt-hop'><div class='klt-hop-dau'><b></b><button type='button' class='klt-dong' aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
            "<div class='klt-hop-than'></div><div class='klt-hop-chan'><button type='button' class='btn klt-b klt-huy'>Huỷ</button><button type='button' class='btn klt-b nguy klt-ok' disabled></button></div></div></div>").appendTo("body");
        $n.find(".klt-hop-dau b").text(tieuDe);
        $n.find(".klt-hop-than").html(noiDungHtml + "<label style='margin:0'>Gõ <b>" + E(chu) + "</b> để xác nhận</label><input type='text' autocomplete='off' spellcheck='false'/>");
        $n.find(".klt-ok").text(nhanNut);
        function dong(ok) { $(document).off("keydown.kltHop"); $n.remove(); if (ok) d.resolve(); else d.reject(); }
        $n.on("click", function (e) { if (e.target === $n[0]) dong(false); });
        $n.on("click", ".klt-dong,.klt-huy", function () { dong(false); });
        $n.on("input", "input", function () { $n.find(".klt-ok").prop("disabled", this.value.trim() !== chu); });
        $n.on("click", ".klt-ok", function () { dong(true); });
        $(document).on("keydown.kltHop", function (e) { if (e.key === "Escape") dong(false); else if (e.key === "Enter" && !$n.find(".klt-ok").prop("disabled")) dong(true); });
        setTimeout(function () { $n.find("input").trigger("focus"); }, 30);
        return d.promise();
    }

    function SBCatKho($k) {
        cssCk();
        var Q = { Xem: true }, xem = null, theoDoi = null, giu = 90, tuDong = 0;
        $k.html("<div class='klt-the'><h3><i class='fas fa-archive'></i>Cất kho · Dọn · Phục hồi<span class='klt-phai'><button type='button' class='btn klt-b nho klt-ck-nap'><i class='fas fa-sync-alt'></i>Xem lại</button></span></h3>" +
            "<p class='klt-ghi'>Cất kho = đóng gói (manifest.json + data.sqlite / tệp) → mở lại gói kiểm SHA-256 và số dòng / số tệp → <b>xoá trên máy chủ</b>. Theo năm thì phải cất <b>năm cũ nhất trước</b>; năm chỉ cất được khi đã qua hết và cũ hơn số ngày giữ lại. " +
            "Gói nằm trên máy chủ để tải về cất ngoài; khi cần thì tải lên lại và bấm «Phục hồi» (chỉ ghi phần chưa có, không ghi đè). Số liệu nghiệp vụ (lương, chấm công, công việc…) không nằm trong danh sách này.</p>" +
            "<div class='klt-ck-td'></div><div class='klt-ck-muc'><div class='klt-rong'><i class='fas fa-spinner fa-spin'></i> Đang đếm…</div></div></div>" +
            "<div class='klt-the'><h3><i class='fas fa-box'></i>Gói đã cất<span class='klt-phai'><label class='btn klt-b nho klt-ck-tailen' style='margin:0'><i class='fas fa-upload'></i>Tải gói lên để phục hồi<input type='file' accept='.zip' hidden></label></span></h3><div class='klt-ck-goi'></div></div>" +
            "<div class='klt-the'><h3><i class='fas fa-history'></i>Lịch sử cất kho / phục hồi</h3><div class='klt-ck-ls'></div></div>");

        function nutCat(m, nams, coThuMuc) {
            var du = nams.filter(function (n) { return n.DuDieuKien; });
            if (!Q.Xoa) return "<span class='klt-phu'>Cần quyền Xoá để cất kho.</span>";
            if (!du.length) return "<span class='klt-phu'>Chưa có năm nào đủ điều kiện cất (năm đang chạy / chưa đủ " + giu + " ngày).</span>";
            var cu = nams[0].Nam;
            var h = du[0].Nam === cu ? "<button type='button' class='btn klt-b nho nguy klt-ck-cat' data-ma='" + m.Ma + "' data-nam='" + cu + "'><i class='fas fa-archive'></i>Cất &amp; xoá năm " + cu + "</button>" : "";
            if (du.length > 1) h += "<button type='button' class='btn klt-b nho nguy klt-ck-cat' data-ma='" + m.Ma + "' data-lanluot='1'><i class='fas fa-layer-group'></i>Cất lần lượt " + du.length + " năm (" + du[0].Nam + " → " + du[du.length - 1].Nam + ")</button>";
            return h;
        }
        function veMuc(d) {
            var h = (d.Muc || []).map(function (m) {
                var dau = "<h4><i class='fas " + ({ LOG: "fa-clipboard-list", JOB: "fa-cogs", CHUPANH: "fa-camera", TEP: "fa-paperclip", BK: "fa-copy", TEMP: "fa-trash-alt" }[m.Ma] || "fa-box") + "'></i>" + E(m.Ten) + "</h4><span class='klt-phu'>" + E(m.MoTa) + "</span>";
                if (m.Loi) return "<div class='klt-muc'>" + dau + "<div class='klt-bao loi'>" + E(m.Loi) + "</div></div>";
                if (m.Loai === "BANG" || m.Loai === "TEP") {
                    var nams = m.Nam || [];
                    var chip = nams.map(function (n) {
                        return "<span class='klt-nhan " + (n.DuDieuKien ? "xanh" : "xam") + "' title='" + (n.DuDieuKien ? "Đủ điều kiện cất" : "Chưa cất được") + "'>" + n.Nam + " · " + SO(n.SoDong != null ? n.SoDong : n.SoTep) + (m.Loai === "TEP" ? " tệp" : " dòng") + " · " + DL(n.KichThuoc) + "</span>";
                    }).join("") || "<span class='klt-phu'>Không còn dữ liệu.</span>";
                    var tm = "";
                    if (m.Loai === "TEP") {
                        tm = "<div class='klt-phu'>Thư mục cất (tệp hệ thống / mẫu / logo không có trong danh sách):</div><div class='klt-chon klt-ck-tm'>" + (m.ThuMuc || []).map(function (t) {
                            return "<label><input type='checkbox' value='" + E(t.Ten) + "' checked> " + E(t.Ten) + " <span class='klt-phu'>(" + SO(t.SoTep) + " · " + DL(t.KichThuoc) + ")</span></label>";
                        }).join("") + "</div><div class='klt-bao canh'><span>Tệp đã cất <b>không mở được</b> trong phần mềm (công việc, hồ sơ…) cho tới khi phục hồi gói năm đó. Năm tính theo ngày sửa tệp.</span></div>";
                    }
                    return "<div class='klt-muc' data-ma='" + m.Ma + "'>" + dau + "<div class='klt-nams'>" + chip + "</div>" + tm + "<div class='klt-hangnut'>" + (nams.length ? nutCat(m, nams) : "") + "</div></div>";
                }
                if (m.Loai === "BK") {
                    var bang = m.Bang || [];
                    return "<div class='klt-muc' data-ma='BK'>" + dau + "<div class='klt-phu'>" + SO(bang.length) + " bảng cũ hơn " + m.SoNgay + " ngày · " + SO(m.SoDong) + " dòng · " + DL(m.KichThuoc) + "</div>" +
                        (bang.length ? "<div class='klt-chon klt-ck-bk'>" + bang.map(function (b) {
                            return "<label><input type='checkbox' value='" + E(b.Ten) + "' checked> " + E(b.Ten) + " <span class='klt-phu'>(" + SO(b.SoDong) + " dòng · " + DL(b.KichThuoc) + ")</span></label>";
                        }).join("") + "</div><div class='klt-hangnut'><button type='button' class='btn klt-b nho klt-ck-bkall'>Chọn / bỏ tất cả</button>" +
                        (Q.Xoa ? "<button type='button' class='btn klt-b nho nguy klt-ck-cat' data-ma='BK'><i class='fas fa-archive'></i>Cất &amp; xoá các bảng đã chọn</button>" : "") + "</div>" : "") + "</div>";
                }
                return "<div class='klt-muc' data-ma='TEMP'>" + dau + "<div class='klt-phu'>" + SO(m.SoThuMuc) + " thư mục tạm cũ hơn " + m.SoNgay + " ngày · " + SO(m.SoTep) + " tệp · " + DL(m.KichThuoc) + "</div>" +
                    (m.SoThuMuc && Q.Xoa ? "<div class='klt-hangnut'><button type='button' class='btn klt-b nho nguy klt-ck-cat' data-ma='TEMP'><i class='fas fa-trash-alt'></i>Xoá tệp tạm</button></div>" : "") + "</div>";
            }).join("");
            $k.find(".klt-ck-muc").html(h || "<div class='klt-rong'>Không có dữ liệu</div>");
            if (d.TrongDia != null) $k.find(".klt-ck-muc").append("<p class='klt-ghi'>Gói lưu ở <b>" + E(d.ThuMucGoi) + "</b> — ổ đó còn trống " + DL(d.TrongDia) + ".</p>");
        }
        function napMuc(lai) {
            api("cat-xem", "giuNgay=" + giu + (lai ? "&tinhLai=true" : "")).done(function (d) { xem = d; veMuc(d); if (d.DangChay) batTheoDoi(); })
                .fail(function (m) { $k.find(".klt-ck-muc").html("<div class='klt-bao loi'><b>Không đếm được:</b> <span>" + E(m) + "</span></div>"); });
        }
        function napGoi() {
            api("goi").done(function (d) {
                var ds = d.Goi || [];
                $k.find(".klt-ck-goi").html(ds.length ? "<div class='klt-cuon'><table class='klt-bang'><thead><tr><th>Gói</th><th>Mục</th><th>Năm</th><th class='s'>Dung lượng</th><th>Ngày cất</th><th></th></tr></thead><tbody>" + ds.map(function (g) {
                    return "<tr><td><b style='overflow-wrap:anywhere'>" + E(g.Ten) + "</b>" + (g.HopLe ? "" : " <span class='klt-nhan vang'>gói lỗi</span>") + "</td><td>" + E(g.Muc || "") + "</td><td>" + E(g.Nam || "") + "</td><td class='s'>" + DL(g.KichThuoc) + "</td><td>" + E(GIO(g.Ngay)) + "</td><td><div class='klt-hangnut'>" +
                        (Q.ThongKe ? "<a class='btn klt-b nho' href='/CauHinhHeThong/KhoLuuTruTai?ten=" + encodeURIComponent(g.Ten) + "'><i class='fas fa-download'></i>Tải về</a>" : "") +
                        (Q.CapNhat && g.HopLe ? "<button type='button' class='btn klt-b nho klt-ck-ph' data-goi='" + E(g.Ten) + "'><i class='fas fa-undo'></i>Phục hồi</button>" : "") +
                        (Q.Xoa ? "<button type='button' class='btn klt-b nho nguy klt-ck-xoagoi' data-goi='" + E(g.Ten) + "' title='Xoá gói khỏi máy chủ — chỉ khi đã tải về cất ngoài'><i class='fas fa-trash'></i></button>" : "") + "</div></td></tr>";
                }).join("") + "</tbody></table></div>" : "<div class='klt-rong'>Không có gói nào trên máy chủ.</div>");
                $k.find(".klt-ck-tailen").toggle(!!Q.CapNhat);
            }).fail(function (m) { $k.find(".klt-ck-goi").html("<div class='klt-bao loi'>" + E(m) + "</div>"); });
        }
        var TT = { DA_CAT: "Đã cất + xoá", DA_XOA: "Đã xoá", TAI_VE: "Tải về", TAI_LEN: "Tải lên", DA_PHUCHOI: "Đã phục hồi", XOA_GOI: "Xoá gói", LOI: "Lỗi" };
        function napLs() {
            api("lich-su").done(function (d) {
                var ds = d.LichSu || [];
                $k.find(".klt-ck-ls").html((d.Loi ? "<div class='klt-bao canh'><span>" + E(d.Loi) + "</span></div>" : "") + (ds.length ? "<div class='klt-cuon'><table class='klt-bang'><thead><tr><th>Lúc</th><th>Người</th><th>Việc</th><th>Mục</th><th>Năm</th><th class='s'>Dòng / tệp</th><th class='s'>Dung lượng</th><th>Gói / ghi chú</th></tr></thead><tbody>" + ds.map(function (r) {
                    return "<tr><td>" + E(GIO(r.Luc)) + "</td><td>" + E(r.Nguoi) + "</td><td><span class='klt-nhan " + (r.TrangThai === "LOI" ? "vang" : "xanh") + "'>" + E(TT[r.TrangThai] || r.TrangThai) + "</span></td><td>" + E(r.Ma) + "</td><td>" + E(r.Nam || "") +
                        "</td><td class='s'>" + (r.SoDong ? SO(r.SoDong) : "") + "</td><td class='s'>" + (r.KichThuoc ? DL(r.KichThuoc) : "") + "</td><td><span class='klt-phu'>" + E([r.Goi, r.ChiTiet].filter(Boolean).join(" · ")) + "</span></td></tr>";
                }).join("") + "</tbody></table></div>" : (d.Loi ? "" : "<div class='klt-rong'>Chưa có lần nào.</div>")));
            });
        }
        function batTheoDoi() {
            clearTimeout(theoDoi); tuDong = 0;
            var $t = $k.find(".klt-ck-td").html("<div class='klt-tiendo'><div class='klt-o'><div class='dong'><b class='klt-td-ten'>Đang chạy…</b><span class='klt-td-pt'></span></div></div><div class='klt-thanh'><i style='width:0'></i></div><pre></pre></div>");
            $k.find(".klt-ck-cat,.klt-ck-ph").prop("disabled", true);
            (function vong() {
                api("tien-do", "tu=" + tuDong).done(function (t) {
                    if (!t || !t.Ma) return;
                    if (t.NhatKy && t.NhatKy.length) { var $p = $t.find("pre"); $p.append(document.createTextNode(t.NhatKy.join("\n") + "\n")); $p.scrollTop($p[0].scrollHeight); tuDong = t.Tong; }
                    $t.find(".klt-td-ten").text((t.Xong ? (t.Loi ? "Dừng vì lỗi — " : "Xong — ") : "Đang chạy — ") + t.Ma + " (" + t.Nguoi + ")");
                    $t.find(".klt-td-pt").text(t.PhanTram + "%"); $t.find(".klt-thanh>i").css("width", t.PhanTram + "%");
                    $t.find(".klt-tiendo").toggleClass("loi", !!t.Loi);
                    if (t.Xong) { napMuc(true); napGoi(); napLs(); return; }
                    theoDoi = setTimeout(vong, 1500);
                }).fail(function () { theoDoi = setTimeout(vong, 4000); });
            })();
        }
        $k.on("click", ".klt-ck-nap", function () { napMuc(true); napGoi(); napLs(); });
        $k.on("click", ".klt-ck-bkall", function () { var $c = $k.find(".klt-ck-bk input"); $c.prop("checked", $c.filter(":checked").length !== $c.length); });
        $k.on("click", ".klt-ck-cat", function () {
            var $b = $(this), ma = $b.data("ma"), m = (xem.Muc || []).filter(function (x) { return x.Ma === ma; })[0] || {};
            var yc = { Ma: ma, XacNhan: "XOA", GiuNgay: giu }, mo;
            if (ma === "BK") {
                yc.Bang = $k.find(".klt-ck-bk input:checked").map(function () { return this.value; }).get(); yc.SoNgay = m.SoNgay;
                if (!yc.Bang.length) return;
                mo = "<div>Cất <b>" + yc.Bang.length + " bảng _bk_</b> vào một gói rồi <b>xoá các bảng đó khỏi CSDL</b>.</div>";
            } else if (ma === "TEMP") {
                mo = "<div>Xoá hẳn <b>" + SO(m.SoThuMuc) + " thư mục tải lên dở</b> (" + DL(m.KichThuoc) + "). Đây là rác, <b>không đóng gói</b>.</div>";
            } else {
                var du = (m.Nam || []).filter(function (n) { return n.DuDieuKien; });
                if ($b.data("lanluot")) yc.LanLuot = true; else yc.Nam = +$b.data("nam");
                var nams = yc.LanLuot ? du : du.filter(function (n) { return n.Nam === yc.Nam; });
                if (ma === "TEP") { yc.ThuMuc = $b.closest(".klt-muc").find(".klt-ck-tm input:checked").map(function () { return this.value; }).get(); if (!yc.ThuMuc.length) return; }
                mo = "<div><b>" + E(m.Ten) + "</b> — năm " + nams.map(function (n) { return n.Nam; }).join(", ") + (yc.LanLuot ? " (lần lượt từ năm cũ nhất, mỗi năm một gói; lỗi ở năm nào thì dừng)" : "") + ".</div>" +
                    "<div>Tổng " + SO(nams.reduce(function (a, n) { return a + (n.SoDong != null ? n.SoDong : n.SoTep); }, 0)) + (ma === "TEP" ? " tệp" : " dòng") + " · " + DL(nams.reduce(function (a, n) { return a + n.KichThuoc; }, 0)) +
                    (ma === "TEP" ? " · thư mục: " + E(yc.ThuMuc.join(", ")) : "") + ".</div><div>Đóng gói → kiểm gói → <b>xoá trên máy chủ</b>. Phục hồi lại được từ gói.</div>";
            }
            xacNhan("Cất kho và xoá trên máy chủ", mo, "XOA", ma === "TEMP" ? "Xoá" : "Cất & xoá").done(function () {
                ghi("cat", yc).done(batTheoDoi).fail(function (m2) { $k.find(".klt-ck-td").html("<div class='klt-bao loi'><b>Không chạy được:</b> <span>" + E(m2) + "</span></div>"); });
            });
        });
        $k.on("click", ".klt-ck-ph", function () {
            var g = String($(this).data("goi"));
            xacNhan("Phục hồi từ gói", "<div>Phục hồi <b>" + E(g) + "</b> vào máy chủ. Chỉ ghi phần chưa có (theo Id / tệp chưa có), <b>không ghi đè</b> dữ liệu đang có.</div>", "PHUCHOI", "Phục hồi").done(function () {
                ghi("phuc-hoi", { Goi: g, XacNhan: "PHUCHOI" }).done(batTheoDoi).fail(function (m2) { $k.find(".klt-ck-td").html("<div class='klt-bao loi'><b>Không phục hồi được:</b> <span>" + E(m2) + "</span></div>"); });
            });
        });
        $k.on("click", ".klt-ck-xoagoi", function () {
            var g = String($(this).data("goi"));
            xacNhan("Xoá gói khỏi máy chủ", "<div>Xoá <b>" + E(g) + "</b> khỏi máy chủ. Chỉ làm khi <b>đã tải gói về và cất ngoài</b> (ổ ngoài / Drive) — mất gói là mất dữ liệu đã cất.</div>", "XOA", "Xoá gói").done(function () {
                ghi("xoa-goi", { Goi: g }).done(function () { napGoi(); napLs(); }).fail(function (m2) { alert(m2); });
            });
        });
        $k.on("change", ".klt-ck-tailen input", function () {
            var f = this.files && this.files[0]; this.value = ""; if (!f) return;
            var fd = new FormData(); fd.append("file", f, f.name);
            var $l = $k.find(".klt-ck-tailen").addClass("disabled");
            $k.find(".klt-ck-td").html("<div class='klt-tiendo'><b>Đang tải lên " + E(f.name) + " (" + DL(f.size) + ")…</b><div class='klt-thanh'><i style='width:0'></i></div></div>");
            $.ajax({ url: GHI + "tai-len", type: "POST", data: fd, processData: false, contentType: false, dataType: "json", global: false, timeout: 0,
                xhr: function () { var x = $.ajaxSettings.xhr(); if (x.upload) x.upload.onprogress = function (e) { if (e.lengthComputable) $k.find(".klt-ck-td .klt-thanh>i").css("width", (e.loaded * 100 / e.total) + "%"); }; return x; } })
                .done(function (r) { $k.find(".klt-ck-td").html(r && r.IsSuccess ? "<div class='klt-bao canh'><span>Đã tải lên <b>" + E(r.Data.Goi) + "</b> — bấm «Phục hồi» ở dòng gói đó.</span></div>" : "<div class='klt-bao loi'>" + E((r && r.Message) || "Không tải lên được.") + "</div>"); napGoi(); napLs(); })
                .fail(function (x) { $k.find(".klt-ck-td").html("<div class='klt-bao loi'>" + E(x && x.responseText && x.responseText.length < 400 ? x.responseText : "Không tải lên được.") + "</div>"); })
                .always(function () { $l.removeClass("disabled"); });
        });
        $.getJSON("/CauHinhHeThong/KhoLuuTruApi/quyen").done(function (r) { Q = (r && r.Data) || Q; }).always(function () { napMuc(false); napGoi(); napLs(); api("tien-do").done(function (t) { if (t && t.Ma && !t.Xong) batTheoDoi(); }); });
    }

    function mount($el) {
        css();
        $el.off(".klt").empty();
        var hen = null;
        var $g = $("<div class='klt'/>").appendTo($el.addClass("sb-klt-goc"));
        $g.html(
            "<div class='klt-dau'><h2><i class='fas fa-server'></i>Kho lưu trữ &amp; Hiệu năng máy chủ</h2><small class='klt-luc'></small>" +
            "<div class='klt-nutdau'><button type='button' class='btn klt-b klt-lammoi'><i class='fas fa-sync-alt'></i>Làm mới</button></div></div>" +
            "<div class='klt-tq'><div class='klt-rong'><i class='fas fa-spinner fa-spin'></i> Đang đo máy chủ…</div></div>" +
            "<div class='klt-the'><h3><i class='fas fa-calendar-alt'></i>Dung lượng dữ liệu &amp; tệp theo năm<span class='klt-phai'><button type='button' class='btn klt-b nho klt-tinhnam'><i class='fas fa-calculator'></i>Tính theo năm</button></span></h3>" +
            "<div class='klt-nam'><div class='klt-rong'>Bấm «Tính theo năm» để đếm dữ liệu và tệp đính kèm từng năm (vài giây; máy chủ nhớ 15 phút).</div></div></div>" +
            "<div class='klt-the'><h3><i class='fas fa-folder-open'></i>Tệp đính kèm trên đĩa máy chủ<span class='klt-phai'><button type='button' class='btn klt-b nho klt-quet'><i class='fas fa-search'></i>Quét thư mục tệp</button></span></h3>" +
            "<div class='klt-tep'><div class='klt-rong'>Bấm «Quét thư mục tệp» để đo thư mục Files của BE theo năm (tối đa 2 phút; máy chủ nhớ 30 phút).</div></div></div>" +
            "<div class='klt-kt'></div><div class='klt-ck'></div>");
        var namNho = null;
        function napTQ(tay) {
            var $b = $g.find(".klt-lammoi").prop("disabled", true);
            api("tong-quan").done(function (d) {
                veTongQuan($g.find(".klt-tq"), d);
                $g.find(".klt-luc").text("Cập nhật " + GIO(d.Luc));
                if (namNho) veTheoNam($g.find(".klt-nam"), namNho, $g);
            }).fail(function (m) {
                if (tay || !$g.find(".klt-tq .klt-the").length) $g.find(".klt-tq").html("<div class='klt-bao loi'><b>Không đo được:</b> <span>" + E(m) + "</span></div>");
            }).always(function () { $b.prop("disabled", false); });
        }
        function hen30() {
            clearTimeout(hen);
            hen = setTimeout(function () {
                if (!$.contains(document, $g[0])) return;
                if (!document.hidden && $g.is(":visible")) napTQ(false);
                hen30();
            }, 30000);
        }
        $g.on("click", ".klt-lammoi", function () { napTQ(true); });
        $g.on("click", ".klt-dencat", function () { var o = $g.find(".klt-ck")[0]; if (o) o.scrollIntoView({ behavior: "smooth", block: "start" }); });
        $g.on("click", ".klt-tinhnam", function () {
            var $b = $(this).prop("disabled", true).html("<i class='fas fa-spinner fa-spin'></i>Đang tính…");
            api("theo-nam", namNho ? "tinhLai=true" : "").done(function (d) { namNho = d; veTheoNam($g.find(".klt-nam"), d, $g); })
                .fail(function (m) { $g.find(".klt-nam").html("<div class='klt-bao loi'><b>Không tính được:</b> <span>" + E(m) + "</span></div>"); })
                .always(function () { $b.prop("disabled", false).html("<i class='fas fa-calculator'></i>" + (namNho ? "Tính lại" : "Tính theo năm")); });
        });
        $g.on("click", ".klt-quet", function () {
            var $b = $(this).prop("disabled", true).html("<i class='fas fa-spinner fa-spin'></i>Đang quét…"), lai = $b.data("da");
            api("quet-tep", lai ? "tinhLai=true" : "").done(function (d) { $b.data("da", 1); veQuetTep($g.find(".klt-tep"), d); })
                .fail(function (m) { $g.find(".klt-tep").html("<div class='klt-bao loi'><b>Không quét được:</b> <span>" + E(m) + "</span></div>"); })
                .always(function () { $b.prop("disabled", false).html("<i class='fas fa-search'></i>" + ($b.data("da") ? "Quét lại" : "Quét thư mục tệp")); });
        });
        SBCatKho($g.find(".klt-ck"));
        // 16/12/2026: khối «Tối ưu kho tệp» (chống trùng SHA-256 · Zstd · WebP) — tệp riêng sb-khotep.js
        (function () { var $kt = $g.find(".klt-kt"); function gan() { if (w.SBKhoTep && $.contains(document, $kt[0])) w.SBKhoTep.mount($kt); }
            if (w.SBKhoTep) gan(); else $.ajax({ url: "/js/sb-khotep.js?v=1612a", dataType: "script", cache: true }).done(gan); })();
        napTQ(true); hen30();
        return { napLai: function () { napTQ(true); } };
    }

    w.SBKhoLuuTru = { mount: mount };
})(window, jQuery);
