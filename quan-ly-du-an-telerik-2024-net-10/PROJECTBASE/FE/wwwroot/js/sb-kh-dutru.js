/* sb-kh-dutru.js (06/12/2026) — DỰ TRÙ CÔNG VIỆC & KINH PHÍ theo NGƯỜI LAO ĐỘNG × CÔNG VIỆC trong popup Lập / Sửa kế hoạch chi phí
   (Views/DuAn/KeHoachChiPhi/PopupDetailNew.cshtml). Chủ dự án: «Thêm vào những công việc (congviecController) để dự trù khối lượng và tự động
   tính chi phí thực hiện dự án. Thao tác nhập giống như chấm sản lượng nhưng xác định người lao động cụ thể để ước kinh phí thực hiện»
   · «Hãy bỏ luôn các ô nhập đang có và làm lại view này» · «Khi chấm sản lượng thì có số liệu chi tiết và đối chiếu…».
   - Thẻ #boxDuTru thay thẻ «Khối lượng số hoá» + «Nhập dòng kế hoạch» (hai thẻ cũ ẩn, ô vẫn trong form để lưu như cũ; form dòng chỉ hiện khi
     sửa một dòng cũ không thuộc dự trù).
   - Lưới: hàng = người lao động (nhân lực dự án + người thêm bằng ô tìm + «Chung — chưa xác định người»), cột = công việc danh mục
     (việc đã phân công dự án / đã dự trù / dòng kế hoạch đã gắn / đã chấm công + thêm bằng ô tìm, «＋ Công việc mới», «Bộ số hoá»).
     Ô = khối lượng (ĐVT công việc; việc tính giờ không có định mức = số giờ); chế độ «Đơn giá» = đơn giá riêng người × việc.
     Thành tiền tính ở máy chủ bằng cùng bộ quy đổi chấm công (sp_DUAN_KHCP_DuTru 'TINH' → fn_CL_QuyDoi), mỗi ô hiện «đã chấm» lũy kế.
   - Mỗi công việc có dự trù → MỘT dòng kế hoạch (gắn công việc, nội dung = tên việc, SL = tổng khối lượng, thành tiền = tổng dự trù);
     dòng cũ khác vẫn giữ. Lưu kế hoạch thành công → lưu dự trù (khcp-dutru-luu; tuỳ chọn phân công việc cho người lao động).
   - SBKhDuTru.soSanh(duAnId, ten) — khung «So với kế hoạch» (người × việc: dự trù ↔ đã chấm) dùng ở Nhập nhanh sản lượng.
   API: /ChiPhiDuAn/LaiLoApi/khcp-dutru-* → BE chiphiduan/khcp-du-tru-* → sp_DUAN_KHCP_DuTru (DOCUMENTS/TaiChinh/khcp_dutru_nguoi_congviec_06-12.sql). */
(function ($, w) {
    "use strict";
    var API = "/ChiPhiDuAn/LaiLoApi/", RONG = "00000000-0000-0000-0000-000000000000";
    var BO_SO_HOA = ["scanA4", "scanA3", "scanA2A0", "checkscan", "nl", "checknl", "datten", "bm12-tichhop"];
    var S = null;

    function goi(ten, data) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(data || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.Success ? r.Result : $.Deferred().reject((r && r.Message) || "Lỗi máy chủ").promise(); },
                  function (x) { return $.Deferred().reject(x && x.status === 403 ? "Cần quyền «Quản lý chi phí dự án»." : "Không kết nối được máy chủ.").promise(); });
    }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function lo(x) { return String(x || "").toLowerCase(); }
    function so(x) { var n = Number(x); return isFinite(n) ? n : 0; }
    function fmt(x, d) { var n = so(x); return n.toLocaleString("vi-VN", { maximumFractionDigits: d == null ? 2 : d }); }
    function tien(x) { return Math.round(so(x)).toLocaleString("vi-VN"); }
    function trieu(x) { var n = so(x); return Math.abs(n) >= 1e6 ? fmt(n / 1e6, 1) + " tr" : tien(n) + " đ"; }
    function docSo(s) {
        s = String(s == null ? "" : s).trim().replace(/\s/g, "");
        if (!s) return null;
        if (/^-?\d{1,3}(\.\d{3})+(,\d+)?$/.test(s)) s = s.replace(/\./g, "").replace(",", ".");
        else s = s.replace(",", ".");
        var n = Number(s); return isFinite(n) ? n : NaN;
    }
    function bao(ok, m) { var f = ok ? w.showSuccessNotify : w.showErrorNotify; if (typeof f === "function") f(m); }
    function duAnId() { var v = $("#DuAnId").val(); return v && v !== RONG ? v : ""; }
    function k(ns, cv) { return lo(ns) + "|" + lo(cv); }
    function ds() { return (w.listChiTiet = w.listChiTiet || []); }

    /* ---------------- dữ liệu ---------------- */
    function cvCua(id) { return S && S.dm[lo(id)]; }
    function donVi(cv) { return !cv ? "" : cv.Nhap === "GIO" ? "giờ" : (cv.DVT || "đv"); }
    function giaMacDinh(cv) { return !cv ? null : (cv.MucDuAn != null ? cv.MucDuAn : (cv.MucCongMin || null)); }
    // 06/12 khuya — chủ dự án: «không phân công giao chi tiết từng người, chỉ phân tổng» → mỗi công việc MỘT dòng dự trù (NhanSuId NULL)
    function o(cv) { var kk = k("", cv), x = S.o[kk]; if (!x) x = S.o[kk] = { ns: null, cv: cv, kl: null, sn: null, dg: null, tt: 0 }; return x; }
    function coSo(x) { return x && ((x.kl != null && x.kl !== 0) || x.dg != null || x.sn != null); }

    function nap() {
        var da = duAnId();
        if (!$("#boxDuTru").length) return;
        if (!da) { S = null; $("#khdtThan").html("<div class='khdt-rong'><i class='fas fa-project-diagram fa-2x d-block mb-2' aria-hidden='true'></i>Chọn dự án ở «Thông tin chung» để dự trù công việc và kinh phí.</div>"); veDk(); veTom(); tienDo(); return; }
        if (S && S.da === da && S.daNap) return;
        $("#khdtThan").html("<div class='khdt-rong'><i class='fas fa-spinner fa-spin fa-2x d-block mb-2' aria-hidden='true'></i>Đang tải công việc của dự án…</div>");
        var giu = S && S.da === da ? S : null;
        // 16/12: chờ liên kết dòng ↔ công việc (khcp-cv) xong mới ghép. Trước đây liên kết về chậm hơn thì không nhận ra dòng cũ → thêm trùng mọi dòng, tổng kế hoạch gấp đôi.
        $.when(goi("khcp-dutru-ds", { DuAnId: da }), w.SBKhCongViec && w.SBKhCongViec.san ? w.SBKhCongViec.san() : null).then(function (d) {
            if (duAnId() !== da) return;
            d = d || {};
            S = { da: da, daNap: true, dm: {}, cot: [], o: {}, tt: {}, doi: false, lanCuoi: d.LanCuoi || null, nguoiDa: d.Nguoi || [], dk: [] };
            (d.DanhMuc || []).forEach(function (c) { S.dm[lo(c.CongViecId)] = c; });
            (d.Cot || []).forEach(function (c) { if (cvCua(c.CongViecId)) S.cot.push(lo(c.CongViecId)); });
            // thực tế theo công việc (cộng mọi người)
            (d.ThucTe || []).forEach(function (t) {
                var c = lo(t.CongViecId), a = S.tt[c] = S.tt[c] || { kl: 0, tg: 0, tien: 0, ng: {} };
                a.kl += so(t.KLuong); a.tg += so(t.TGian); a.tien += so(t.ThanhTien); if (t.NhanSuId) a.ng[lo(t.NhanSuId)] = 1;
            });
            // dự trù đã lưu: dòng chung giữ nguyên; dòng theo người (bản trước) gộp vào dòng chung, lưu lại sẽ thành tổng
            var gop = 0, demNg = {};
            (d.O || []).forEach(function (x) {
                var c = lo(x.CongViecId); if (!cvCua(c)) return;
                var r = o(c);
                if (!x.NhanSuId) { r.kl = r.kl == null && x.KhoiLuong == null ? null : so(r.kl) + so(x.KhoiLuong); r.dg = x.DonGia; r.sn = x.SoNguoi || r.sn; r.gc = x.GhiChu; }
                else { gop++; r.kl = so(r.kl) + so(x.KhoiLuong); demNg[c] = (demNg[c] || 0) + 1; }
                r.tt = so(r.tt) + so(x.ThanhTien);
                if (S.cot.indexOf(c) < 0) S.cot.push(c);
            });
            Object.keys(demNg).forEach(function (c) { var r = o(c); if (r.sn == null) r.sn = demNg[c]; });
            S.dk = (d.NguoiDuKien || []).map(function (n) { return { NhanSuId: n.NhanSuId, HoTen: n.HoTen, MaNhanSu: n.MaNhanSu, CoTrongDuAn: n.CoTrongDuAn }; });
            if (gop) S.doi = true;
            var co = {}; Object.keys(S.o).forEach(function (kk) { if (coSo(S.o[kk])) co[S.o[kk].cv] = 1; });
            // dòng kế hoạch cùng công việc thứ 2, 3… (dữ liệu cũ nhiều dòng / việc) đã gộp vào dự trù → đánh dấu __gop, dongBo bỏ
            // dòng 0đ của công việc có trong bảng dự trù (chưa nhập số) cũng thuộc dự trù → không hiện lặp ở «ngoài dự trù», giữ nguyên dòng
            ds().forEach(function (it) { var c = lo(cuaDong(it)); if (!c || (!co[c] && S.cot.indexOf(c) < 0)) return; if (!daCoDongDt(c)) it.__dt = c; else if (it.__dt !== c) it.__gop = c; });
            veDsCp();
            veLuoi(); veDk(); veDs(); tienDo(); napDinhMuc(da);
            if (Object.keys(co).length) { if (giu && giu.sauNap === "phuchoi") S.doi = true; tinh(); }
        }, function (m) {
            S = null;
            $("#khdtThan").html("<div class='khdt-rong text-danger'><i class='fas fa-exclamation-triangle fa-2x d-block mb-2' aria-hidden='true'></i>" + E(typeof m === "string" ? m : "Chưa tải được công việc của dự án — đóng rồi mở lại kế hoạch.") + "</div>");
            veTom();
        });
    }
    /* ================= BẢNG TÍNH TIẾN ĐỘ TRIỂN KHAI = sản lượng chấm công cả dự án (tự lấy, chỉ đọc) =================
       Chủ dự án 06/12: «Bảng tính tiến độ triển khai chính là kết quả sản lượng từ chấm công của tổng thể dự án» ·
       «tự động lấy dữ liệu sản lượng đã có (đánh dấu đã chi hoặc chưa chi)». Lưới nhập tay cũ (gridTienDo) ẩn, giữ trong form để lưu như cũ. */
    var TD = null, TD_XEM = "td", TT_TD = { DACHI: ["Đã chi", "dat"], DACHOT: ["Đã chốt · chưa chi", "gan"], CHUACHI: ["Chưa chi", ""] };
    function theTienDo() {
        var $b = $("#boxBangTinhTienDo"); if (!$b.length || $b.data("khtd")) return $b;
        $b.data("khtd", 1);
        $b.find("[data-grid-incell], #btnAddTienDoRow").addClass("d-none");
        $b.find(".card-header small.text-muted").first().text("Tự tổng hợp từ chấm công của cả dự án theo từng công việc — đã chi / đã chốt / chưa chi, so với dự trù");
        $b.find(".card-header h6").first().text("Tiến độ & đánh giá kế hoạch");
        $b.find(".card-header").first().append("<div class='khtd-dau'><div class='khdt-gat' role='group' aria-label='Xem'><button type='button' class='btn' data-khtd='td'>Tiến độ</button><button type='button' class='btn' data-khtd='dg'>Kế hoạch ↔ đã chi</button></div>" +
            "<button type='button' class='btn khtd-nap' id='khtdNapLai' title='Lấy lại số chấm công mới nhất' aria-label='Lấy lại'><i class='fas fa-sync-alt' aria-hidden='true'></i></button></div>");
        $b.on("click", "[data-khtd]", function () { TD_XEM = this.getAttribute("data-khtd"); veTienDo(); });
        $b.append("<div class='khtd-than' id='khtdThan'></div>");
        $b.on("click", "#khtdNapLai", function () { tienDo(true); });
        return $b;
    }
    function tienDo(epNap) {
        var $b = theTienDo(); if (!$b.length) return;
        var da = duAnId(), $t = $("#khtdThan");
        if (!da) { TD = null; $t.html("<div class='khdt-rong'><i class='fas fa-tasks fa-2x d-block mb-2' aria-hidden='true'></i>Chọn dự án để xem tiến độ theo chấm công của dự án.</div>"); kpi(0, 0, 0); veHd(); return; }
        if (TD && TD.da === da && !epNap) return veTienDo();
        $t.html("<div class='khdt-rong'><i class='fas fa-spinner fa-spin fa-2x d-block mb-2' aria-hidden='true'></i>Đang lấy sản lượng chấm công của dự án…</div>");
        goi("khcp-dutru-tiendo", { DuAnId: da }).then(function (d) {
            if (duAnId() !== da) return;
            TD = { da: da, d: d || {} }; veTienDo(); veHd(); veCpTt(); veNhomChi(da);
        }, function (m) { $t.html("<div class='khdt-rong text-danger'><i class='fas fa-exclamation-triangle fa-2x d-block mb-2' aria-hidden='true'></i>" + E(m) + "</div>"); });
    }
    function veTienDo() {
        var $t = $("#khtdThan"); if (!TD || !$t.length) return;
        var d = TD.d, dong = (d.Dong || []).slice(), th = d.Thang || [];
        // dự trù đang sửa trên màn (chưa lưu) thay số đã lưu
        if (S && S.da === TD.da) {
            var g = {};
            Object.keys(S.o).forEach(function (kk) { var x = S.o[kk]; if (!coSo(x)) return; var a = g[x.cv] = g[x.cv] || { kl: 0, tt: 0, n: 0 }; a.kl += so(x.kl); a.tt += so(x.tt); a.n++; });
            dong.forEach(function (r) { var a = g[lo(r.CongViecId)]; r.KlDuTru = a ? a.kl : null; r.TienDuTru = a ? a.tt : null; r.NguoiDuTru = a ? a.n : null; delete g[lo(r.CongViecId)]; });
            Object.keys(g).forEach(function (c) { var cv = cvCua(c); if (cv && cv.Cach !== "CHIPHI") dong.push({ CongViecId: c, TenGoi: cv.TenGoi, Ma: cv.Ma, DVT: cv.DVT, Nhap: cv.Nhap, KlDuTru: g[c].kl, TienDuTru: g[c].tt, NguoiDuTru: g[c].n }); });
        }
        dong = dong.filter(function (r) { return so(r.KlDaCham) || so(r.TienDaCham) || so(r.KlDuTru); });
        if (!dong.length) { $t.html("<div class='khdt-rong'><i class='fas fa-clipboard-list fa-2x d-block mb-2' aria-hidden='true'></i>Dự án chưa có sản lượng chấm công và chưa dự trù công việc.</div>"); return; }
        var tg = { kh: 0, da: 0, chi: 0, chot: 0, chua: 0 }, hd = d.DuAn || {}, con = hd.ConNgay;
        var h = ["<div class='khtd-thang'>"];
        h.push("<span class='khtd-gio'><i class='far fa-calendar-alt mr-1' aria-hidden='true'></i>" + (d.TuNgay ? E(ngayVi(d.TuNgay)) + " → " + E(ngayVi(d.DenNgay)) + " · " + so(d.SoNgayDuAn) + " ngày chấm · " + so(d.SoNguoiDuAn) + " người" : "Chưa chấm công") + "</span>");
        th.forEach(function (m) { var t = TT_TD[m.TrangThai] || TT_TD.CHUACHI; h.push("<span class='khdt-dg " + t[1] + "' title='Chấm công " + tien(m.TienChamCong) + " đ" + (so(m.TienChiTra) ? " · đã chi trả " + tien(m.TienChiTra) + " đ" : "") + " · " + so(m.SoNguoi) + " người'>T" + E(m.Thang.slice(5)) + "/" + E(m.Thang.slice(0, 4)) + " · " + t[0] + "</span>"); });
        h.push("</div><div class='khtd-cuon'><table class='khdt-ss khtd-bang'><thead><tr><th>Công việc</th><th>ĐVT</th><th class='text-right'>Dự trù</th><th style='min-width:150px'>Đã chấm (lũy kế)</th>"
            + "<th class='text-right'>Đã chi</th><th class='text-right'>Đã chốt<br><small>chưa chi</small></th><th class='text-right'>Chưa chi</th>"
            + "<th class='text-right'>Tiền đã chấm<br><small>/ dự trù</small></th><th class='text-right'>Người · ngày</th><th class='text-right'>Tốc độ<br><small>/ ngày</small></th><th class='text-right'>Còn lại</th></tr></thead><tbody>");
        dong.forEach(function (r) {
            var dv = r.Nhap === "GIO" ? "giờ" : (r.DVT || ""), kh = so(r.KlDuTru), da = so(r.KlDaCham), chi = so(r.KlDaChi), chot = so(r.KlDaChot), chua = Math.max(0, da - chi - chot);
            var pct = kh > 0 ? da / kh * 100 : null, tocDo = so(r.SoNgay) ? da / so(r.SoNgay) : 0, con = kh > da ? kh - da : 0;
            var tienDa = so(r.TienDaCham), tienKh = so(r.TienDuTru);
            tg.kh += tienKh; tg.da += tienDa; tg.chi += so(r.TienDaChi); tg.chot += so(r.TienDaChot); tg.chua += Math.max(0, tienDa - so(r.TienDaChi) - so(r.TienDaChot));
            var mau = pct == null ? "" : pct > 100 ? "vuot" : pct >= 100 ? "dat" : "";
            var conTxt = !kh ? "<span class='khdt-dg ngoai'>Chưa dự trù</span>" : !con ? "<span class='khdt-dg dat'>Xong KL</span>"
                : tocDo > 0 ? "≈ " + fmt(Math.ceil(con / tocDo), 0) + " ngày" + (hd.HanKetThuc != null && hd.ConNgay != null ? (Math.ceil(con / tocDo) > Math.max(0, so(hd.ConNgay)) ? " <span class='khdt-dg vuot' title='Theo tốc độ hiện tại sẽ xong sau hạn hợp đồng'>trễ hạn</span>" : " <span class='khdt-dg dat'>kịp hạn</span>") : "") + "<br><small class='text-muted'>" + fmt(con) + " " + E(dv) + "</small>" : "<small class='text-muted'>" + fmt(con) + " " + E(dv) + "</small>";
            h.push("<tr><td><b>" + E(r.TenGoi) + "</b>" + (r.Ma ? " <small class='text-muted'>" + E(r.Ma) + "</small>" : "") + (r.TuNgay ? "<br><small class='text-muted'>" + E(ngayVi(r.TuNgay)) + " → " + E(ngayVi(r.DenNgay)) + "</small>" : "") + "</td>"
                + "<td>" + E(dv) + "</td><td class='text-right'>" + (kh ? fmt(kh) : "—") + "</td>"
                + "<td><div class='khtd-so'><b>" + fmt(da) + "</b>" + (pct != null ? " <span class='khdt-dg " + mau + "'>" + fmt(pct, 0) + "%</span>" : "") + "</div>"
                + (pct != null ? "<div class='khtd-thanh' title='Đã chi / đã chốt / chưa chi'><i class='chi' style='width:" + Math.min(100, chi / kh * 100) + "%'></i><i class='chot' style='width:" + Math.min(100, chot / kh * 100) + "%'></i><i class='chua' style='width:" + Math.min(100, chua / kh * 100) + "%'></i></div>" : "") + "</td>"
                + "<td class='text-right'>" + (chi ? fmt(chi) + "<br><small class='text-muted'>" + tien(r.TienDaChi) + " đ</small>" : "—") + "</td>"
                + "<td class='text-right'>" + (chot ? fmt(chot) + "<br><small class='text-muted'>" + tien(r.TienDaChot) + " đ</small>" : "—") + "</td>"
                + "<td class='text-right'>" + (chua ? fmt(chua) + "<br><small class='text-muted'>" + tien(tienDa - so(r.TienDaChi) - so(r.TienDaChot)) + " đ</small>" : "—") + "</td>"
                + "<td class='text-right'>" + (tienDa ? tien(tienDa) : "—") + "<br><small class='text-muted'>/ " + (tienKh ? tien(tienKh) : "—") + "</small></td>"
                + "<td class='text-right'>" + (r.SoNguoi ? so(r.SoNguoi) + " · " + so(r.SoNgay) : "—") + (r.NguoiDuTru ? "<br><small class='text-muted'>dự trù " + so(r.NguoiDuTru) + " người</small>" : "") + "</td>"
                + "<td class='text-right'>" + (tocDo ? fmt(tocDo, 1) : "—") + "</td><td class='text-right'>" + conTxt + "</td></tr>");
        });
        h.push("</tbody><tfoot><tr><th colspan='4'>Tổng tiền công</th><td class='text-right'><b>" + tien(tg.chi) + "</b></td><td class='text-right'><b>" + tien(tg.chot) + "</b></td><td class='text-right'><b>" + tien(tg.chua) + "</b></td>"
            + "<td class='text-right'><b>" + tien(tg.da) + "</b><br><small class='text-muted'>/ " + tien(tg.kh) + (tg.kh ? " · " + fmt(tg.da / tg.kh * 100, 0) + "%" : "") + "</small></td><td colspan='3'></td></tr></tfoot></table></div>");
        $("#boxBangTinhTienDo [data-khtd]").each(function () { $(this).toggleClass("active", this.getAttribute("data-khtd") === TD_XEM); });
        $t.html(TD_XEM === "dg" ? danhGia(dong) : h.join("")); kpi();
    }
    /* Bảng đánh giá so khớp KẾ HOẠCH ↔ ĐÃ CHI (chủ dự án 06/12) — theo công việc: kế hoạch (dự trù) · đã thực hiện (chấm công) ·
       trong đó đã chi · còn được chi · đơn giá / đv kế hoạch ↔ thực tế · đánh giá */
    function danhGia(dong) {
        var t = { kh: 0, th: 0, chi: 0, chot: 0 }, h = [];
        dong.forEach(function (r) {
            var kh = so(r.TienDuTru), th = so(r.TienDaCham), chi = so(r.TienDaChi), chot = so(r.TienDaChot), klKh = so(r.KlDuTru), klTh = so(r.KlDaCham);
            t.kh += kh; t.th += th; t.chi += chi; t.chot += chot;
            var pKl = klKh ? klTh / klKh * 100 : null, pTien = kh ? th / kh * 100 : null, dgKh = klKh ? kh / klKh : 0, dgTh = klTh ? th / klTh : 0, dg;
            if (!kh && th) dg = ["Ngoài kế hoạch", "ngoai"];
            else if (!th) dg = ["Chưa thực hiện", ""];
            else if (th > kh) dg = [pKl != null && pKl >= 100 ? "Vượt chi (KL cũng vượt)" : "Vượt chi", "vuot"];
            else if (pKl != null && pTien - pKl > 10) dg = ["Chi nhanh hơn KL", "gan"];
            else if (pKl != null && pKl >= 100) dg = ["Đạt KL, tiết kiệm " + tien(kh - th) + " đ", "dat"];
            else if (dgKh && dgTh && dgTh > dgKh * 1.1) dg = ["Đơn giá cao hơn KH", "gan"];
            else dg = ["Đúng kế hoạch", "dat"];
            h.push("<tr><td><b>" + E(r.TenGoi) + "</b></td>"
                + "<td class='text-right'>" + (kh ? tien(kh) : "—") + "<br><small class='text-muted'>" + (klKh ? fmt(klKh) : "—") + "</small></td>"
                + "<td class='text-right'>" + (th ? tien(th) : "—") + "<br><small class='text-muted'>" + (klTh ? fmt(klTh) : "—") + (pKl != null && klTh ? " · " + fmt(pKl, 0) + "% KL" : "") + "</small></td>"
                + "<td class='text-right'>" + (chi ? "<b>" + tien(chi) + "</b>" : "—") + (kh && chi ? "<br><small class='text-muted'>" + fmt(chi / kh * 100, 0) + "% KH</small>" : "") + "</td>"
                + "<td class='text-right'>" + (chot ? tien(chot) : "—") + "</td>"
                + "<td class='text-right" + (kh && kh - chi - chot < 0 ? " text-danger" : "") + "'>" + (kh ? tien(kh - chi - chot) : "—") + "</td>"
                + "<td class='text-right'>" + (dgKh ? tien(dgKh) : "—") + "<br><small class='" + (dgKh && dgTh > dgKh * 1.1 ? "text-danger" : "text-muted") + "'>" + (dgTh ? tien(dgTh) : "—") + "</small></td>"
                + "<td><span class='khdt-dg " + dg[1] + "'>" + E(dg[0]) + "</span></td></tr>");
        });
        var con = t.kh - t.chi - t.chot, hd = (TD && TD.d && TD.d.DuAn) || {}, ghd = so(hd.GiaTriHD);
        return "<div class='khtd-dg-tieude'><small class='text-muted'>Đã chi = tháng đã chi trả thời vụ · Đã chốt = tháng khoá, chờ chi</small></div>"
            + "<div class='khtd-dg-the'><div><small>Kế hoạch (dự trù)</small><b>" + tien(t.kh) + "</b></div><div><small>Đã thực hiện (chấm công)</small><b>" + tien(t.th) + "</b>" + (t.kh ? " <span class='khdt-dg " + (t.th > t.kh ? "vuot" : "dat") + "'>" + fmt(t.th / t.kh * 100, 0) + "%</span>" : "") + "</div>"
            + "<div><small>Đã chi</small><b class='text-success'>" + tien(t.chi) + "</b></div><div><small>Đã chốt · chờ chi</small><b>" + tien(t.chot) + "</b></div>"
            + "<div><small>Kế hoạch còn được chi</small><b class='" + (con < 0 ? "text-danger" : "") + "'>" + tien(con) + "</b></div>"
            + (ghd ? "<div><small>Dự trù công việc / giá trị HĐ</small><b class='" + (t.kh > ghd ? "text-danger" : "") + "'>" + fmt(t.kh / ghd * 100, 0) + "%</b></div>" : "") + "</div>"
            + "<div class='khtd-cuon'><table class='khdt-ss khtd-bang'><thead><tr><th>Công việc</th><th class='text-right'>Kế hoạch<br><small>tiền · KL</small></th><th class='text-right'>Đã thực hiện<br><small>tiền · KL</small></th>"
            + "<th class='text-right'>Đã chi</th><th class='text-right'>Đã chốt<br><small>chờ chi</small></th><th class='text-right'>Còn được chi<br><small>KH − đã chi − chốt</small></th><th class='text-right'>Đơn giá / đv<br><small>KH · thực tế</small></th><th>Đánh giá</th></tr></thead><tbody>"
            + h.join("") + "</tbody></table></div>";
    }
    /* thông tin hợp đồng / hạn dự án (DUAN_QUANLYDUAN) — chủ dự án 06/12 */
    function hopDong(hd) {
        if (!hd || !hd.MaDuAn) return "";
        var con = hd.ConNgay, han = hd.HanKetThuc ? (con == null ? "" : con < 0 ? "<span class='khdt-dg vuot'>quá hạn " + fmt(-con, 0) + " ngày</span>" : con <= 15 ? "<span class='khdt-dg gan'>còn " + fmt(con, 0) + " ngày</span>" : "<span class='khdt-dg dat'>còn " + fmt(con, 0) + " ngày</span>") : "<span class='khdt-dg'>chưa có hạn</span>";
        var o = function (n, v) { return v ? "<div><small>" + n + "</small><b>" + v + "</b></div>" : ""; };
        return "<div class='khtd-hd'>" +
            o("Hợp đồng", E(hd.SoHopDong || "—") + (hd.KyNgay ? " <small class='text-muted'>ký " + E(ngayVi(hd.KyNgay)) + "</small>" : "")) +
            o("Chủ đầu tư", E(hd.ChuDauTu || "")) +
            o("Giá trị hợp đồng", hd.GiaTriHD ? tien(hd.GiaTriHD) + " đ" : "—") +
            o("Thời gian thực hiện", (hd.BatDau ? E(ngayVi(hd.BatDau)) : "?") + " → " + (hd.HanKetThuc ? E(ngayVi(hd.HanKetThuc)) : "?") + " " + han) +
            (hd.NgayNghiemThu ? o("Nghiệm thu", E(ngayVi(hd.NgayNghiemThu))) : "") + "</div>";
    }
    /* giá trị hợp đồng + hạn dự án (DUAN_QUANLYDUAN) ở thẻ «Thông tin chung» (chủ dự án 06/12: «bổ sung giá trị hợp đồng … trong view này»)
       + ô «Tổng kế hoạch»: % so với giá trị hợp đồng */
    function veHd() {
        var hd = (TD && TD.da === duAnId() && TD.d && TD.d.DuAn) || null, $h = $("#khHopDong");
        $h.html(hd && hd.MaDuAn ? hopDong(hd) : (duAnId() ? "" : "<small class='text-muted'>Chọn dự án để xem hợp đồng, giá trị hợp đồng và hạn thực hiện.</small>"));
        veHdPct();
    }
    function veHdPct() {
        var $p = $("#khTongPhu"); if (!$p.length) return;
        var coTd = TD && TD.da === duAnId() && TD.d, hd = (coTd && TD.d.DuAn) || {}, ghd = so(hd.GiaTriHD);
        var tong = docSo(($("#lblTongKeHoach").text() || "").replace(/[^\d.,-]/g, "")) || 0;
        $p.removeClass("text-danger text-warning font-weight-bold").addClass("text-muted").removeAttr("title");
        if (!coTd) return $p.text("Triển khai + thưởng");
        // hợp đồng = 0 / chưa nhập → cảnh báo (không tính được %)
        if (!ghd) return $p.removeClass("text-muted").addClass("text-danger font-weight-bold").attr("title", "Nhập giá trị hợp đồng ở hồ sơ dự án để so sánh").html("<i class='fas fa-exclamation-triangle mr-1' aria-hidden='true'></i>Chưa có giá trị hợp đồng (= 0)");
        var pct = tong / ghd * 100;
        $p.toggleClass("text-danger font-weight-bold", pct > 100).toggleClass("text-muted", pct <= 100).attr("title", "Tổng kế hoạch " + tien(tong) + " đ ÷ giá trị hợp đồng " + tien(ghd) + " đ")
          .text(fmt(pct, 1) + "% giá trị HĐ (" + tien(ghd) + " đ)" + (pct > 100 ? " — vượt" : ""));
    }
    function ngayVi(s) { var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(s || ""); return m ? m[3] + "/" + m[2] + "/" + m[1] : (s || ""); }
    /* ================= NHÂN LỰC: người lao động đăng ký / duyệt + phân công người chấm công (chủ dự án 06/12) =================
       Dùng lại màn sẵn có: SBPcld (sb-pcld.js — đăng ký → duyệt / trả lại, bổ sung, cho nghỉ) gắn tại chỗ, nạp khi bấm;
       SBSanLuongNhanh tab «Phân công người chấm» (sb-sanluong-nhanh.js). Cùng quyền của các màn đó. */
    function napJs(ten, coSan, src) { return w[coSan] ? $.Deferred().resolve().promise() : $.ajax({ url: src, dataType: "script", cache: true }); }
    // khung nổi của các màn dùng lại (sln 10060, pcld 10050, sai sót 10070, ngăn kéo…) thấp hơn cửa sổ Kendo (100000) → nâng lên trên khi mở từ popup này
    function cuaSoTren() { var z = 0; $(".k-window:visible").each(function () { z = Math.max(z, parseInt($(this).css("z-index"), 10) || 0); }); return z; }
    function nangKhung(el) {
        var zw = cuaSoTren(); if (!zw || !el || el.nodeType !== 1 || /\bk-(window|overlay|animation-container|widget)\b/.test(el.className || "")) return;
        var cs = w.getComputedStyle(el); if (cs.position !== "fixed") return;
        var z = parseInt(cs.zIndex, 10) || 0; if (z > 0 && z < zw) el.style.zIndex = String(zw + 10 + (z % 100));
    }
    var theoKhung = null;
    function batNangKhung() {
        if (theoKhung || !w.MutationObserver) return;
        theoKhung = new MutationObserver(function (ds) {
            if (!$("#boxDuTru").length) { theoKhung.disconnect(); theoKhung = null; return; }
            if (!$("#boxDuTru").is(":visible")) return;
            ds.forEach(function (m) { Array.prototype.forEach.call(m.addedNodes, function (n) { setTimeout(function () { nangKhung(n); }, 0); }); });
        });
        theoKhung.observe(document.body, { childList: true });
    }
    function theNhanLuc() {
        if (!$("#boxDuTru").length || $("#boxDuTru").data("khnl")) return;
        $("#boxDuTru").data("khnl", 1);
        batNangKhung();
        $("#boxDuTru").on("click", "#khnlDong", function () { $("#khnlLd").trigger("click"); });
        $("#boxDuTru").on("click", "#khnlLd", function () {
            var da = duAnId(); if (!da) return bao(false, "Chọn dự án trước.");
            var $t = $("#khnlThan"), mo = $t.prop("hidden");
            if (!mo) { $t.prop("hidden", true); $(this).removeClass("active"); if (S) { S.daNap = false; nap(); } return; }   // đóng → nạp lại dự trù (người vừa duyệt)
            $t.prop("hidden", false); $(this).addClass("active");
            var h = document.getElementById("khnlHost");
            napJs("pcld", "SBPcld", "/js/sb-pcld.js?v=1515hs5").then(function () { w.SBPcld.gan(h, da); },
                function () { h.innerHTML = "<div class='text-danger p-3'>Không nạp được màn người lao động.</div>"; });
        });
        $("#boxDuTru").on("click", "#khnlPc", function () {
            var da = duAnId(); if (!da) return bao(false, "Chọn dự án trước.");
            napJs("sln", "SBSanLuongNhanh", "/js/sb-sanluong-nhanh.js?v=1313av").then(function () { w.SBSanLuongNhanh.mo({ duAnId: da, tab: "pc" }); $(".sln-nen").each(function () { nangKhung(this); }); },
                function () { bao(false, "Không nạp được màn phân công người chấm."); });
        });
        $("#DuAnId").off("change.khnl").on("change.khnl", function () { $("#khnlThan").prop("hidden", true); $("#khnlLd").removeClass("active"); var h = document.getElementById("khnlHost"); if (h) { h._pcld = null; h._pcldId = null; h.innerHTML = ""; } });
    }
    function cuaDong(it) { return w.SBKhCongViec && w.SBKhCongViec.cua ? w.SBKhCongViec.cua(it) : null; }
    function daCoDongDt(c) { return ds().some(function (it) { return it.__dt === c; }); }

    /* ---------------- vẽ: mỗi dòng một công việc ---------------- */
    var GIO_CONG = 8;
    function soNgay(x, cv) {
        // số ngày ≈ khối lượng ÷ (định mức / ngày × số người); việc tính giờ: giờ ÷ (8 × số người)
        if (!x || !so(x.kl) || !cv || cv.Cach === "CHIPHI") return null;
        var cong = cv.Nhap === "GIO" ? so(x.kl) / GIO_CONG : so(cv.DonVi) > 0 ? so(x.kl) / so(cv.DonVi) : (x.cong || null);
        if (!cong) return null;
        return { cong: cong, ngay: so(x.sn) > 0 ? cong / so(x.sn) : null };
    }
    /* 12/12 khuya — ĐỊNH MỨC 2 TẦNG (sb-duan-dinhmuc.js, sp_DUAN_DINHMUC): công việc nhóm theo LOẠI DỰ ÁN của hạng mục hợp đồng.
       Dòng loại tự ra tiền theo công thức (giá trị hạng mục × (1 − dự phòng thuế) × % loại — không nhập), công việc con bên dưới;
       tổng công việc con vượt tiền loại → tô đỏ + cảnh báo (không chặn lưu). Không có định mức (chưa gắn loại / không quyền) → bảng như cũ. */
    function napDinhMuc(da) {
        $.ajax({ url: API + "dinhmuc-hd", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify({ DuAnId: da }) })
            .done(function (r) {
                if (!S || S.da !== da) return;
                var n = r && r.Success && r.Result ? (r.Result.Nhom || []) : [];
                S.nhom = n.length ? n : null; S.cvLoai = {};
                (S.nhom || []).forEach(function (g, i) { (g.CongViec || []).forEach(function (c) { S.cvLoai[lo(c.CongViecId)] = i; }); });
                S.dmThue = r && r.Result ? r.Result.DuPhongThue : null;
                veLuoi();
                // cùng khối «Dự trù triển khai theo định mức» như popup Cập nhật dự án (chọn loại cho hạng mục, Kế toán sửa tỷ lệ)
                var hm = r && r.Result && (r.Result.HangMuc || []).length;
                if (hm && !$("#khDinhMuc").length) {
                    var $k = $("<div id='khDinhMuc' class='khdt-dinhmuc'></div>").insertBefore("#boxDuTru");
                    var chay = function () { SBDinhMuc.duTru($k, da, { khcp: true }); };
                    if (w.SBDinhMuc) chay(); else $.ajax({ url: "/js/sb-duan-dinhmuc.js?v=1415b", dataType: "script", cache: true }).done(chay);
                } else if (!hm) $("#khDinhMuc").remove();
            });
    }
    $(document).on("sb:dinhMucDoi", function (e, da, tongC) { if (S && S.da && lo(S.da) === lo(da) && S.dmTong !== tongC + "|" + JSON.stringify((arguments[3] || {}).Nhom || [])) { S.dmTong = tongC + "|" + JSON.stringify((arguments[3] || {}).Nhom || []); napDinhMuc(S.da); } });
    function nhomCua(c) { return S.nhom && S.cvLoai[c] != null ? S.cvLoai[c] : (S.nhom ? S.nhom.length : 0); }
    function veLuoi() {
        if (!S) return;
        if (S.nhom) { var vt = {}; S.cot.forEach(function (c, i) { vt[c] = i; }); S.cot.sort(function (a, b) { return (nhomCua(a) - nhomCua(b)) || (vt[a] - vt[b]); }); }
        var cot = S.cot, nhTruoc = -1;
        var h = ["<div class='khdt-cuon'><table class='khdt-bang khdt-dong'><thead><tr><th class='khdt-ng'>Công việc <small>" + cot.length + " việc</small></th>" +
            "<th>ĐVT</th><th class='text-right'>Khối lượng</th><th class='text-right'>Số người<br><small>dự kiến</small></th><th class='text-right'>Số ngày<br><small>≈ / số công</small></th>" +
            "<th class='text-right'>Đơn giá<br><small>để trống = mức chung</small></th><th class='text-right'>Thành tiền</th><th class='text-right'>Đã thực hiện<br><small>chấm công</small></th></tr></thead><tbody>"];
        cot.forEach(function (c, ri) {
            if (S.nhom) { var gi = nhomCua(c); if (gi !== nhTruoc) { nhTruoc = gi; h.push(dongLoai(gi)); } }
            var cv = cvCua(c), x = S.o[k("", c)] || {}, cp = cv.Cach === "CHIPHI", gm = giaMacDinh(cv);
            var o1 = function (f, ci, v, ph, nhan) {
                return "<td class='o" + (f === "dg" && x.dg != null ? " rieng" : "") + "' data-cv='" + c + "' data-f='" + f + "' data-r='" + ri + "' data-c='" + ci + "'>" +
                    "<input type='text' inputmode='decimal' autocomplete='off' class='khdt-in' value='" + (v != null && v !== "" ? E(fmt(v)) : "") + "'" + (ph ? " placeholder='" + E(ph) + "'" : "") +
                    " aria-label='" + E(cv.TenGoi + " — " + nhan) + "'></td>";
            };
            h.push("<tr data-cv='" + c + "'><th class='khdt-ng'><button type='button' class='khdt-bo' data-bo='" + c + "' title='Bỏ công việc khỏi dự trù' aria-label='Bỏ công việc'>✕</button>" +
                "<span class='ten'>" + E(cv.TenGoi) + "</span><small>" + E(cv.Ma || "") + (cp ? " · chi phí" : cv.DonVi ? " · " + fmt(cv.DonVi) + " " + E(cv.DVT || "") + "/ngày/người" : "") + "</small>" + chonLoai(c) + "</th>" +
                "<td>" + E(donVi(cv)) + "</td>" +
                o1("kl", 0, x.kl, "", cp ? "số lượng" : "khối lượng") +
                (cp ? "<td class='text-muted text-center'>—</td>" : o1("sn", 1, x.sn, "", "số người")) +
                "<td class='text-right' data-ngay='" + c + "'></td>" +
                o1("dg", cp ? 1 : 2, x.dg, gm ? tien(gm) + (cp ? "" : "/công") : (cp ? "đ / " + (cv.DVT || "đv") : "đ / công"), "đơn giá") +
                "<td class='text-right khdt-tt' data-tt='" + c + "'></td><td class='text-right' data-da='" + c + "'></td></tr>");
        });
        // dòng mới kiểu Excel: gõ tên / mã công việc (hoặc dán nhiều dòng «tên ⇥ khối lượng ⇥ số người ⇥ đơn giá») → Enter thêm dòng, con trỏ sang ô Khối lượng
        h.push("<tr class='khdt-moi'><th class='khdt-ng'><input type='text' id='khdtDongMoi' list='khdtDsCv' class='khdt-in khdt-in-moi' data-r='" + cot.length + "' data-c='-1' autocomplete='off' placeholder='＋ Gõ tên / mã công việc (chưa có → tạo mới)…' aria-label='Thêm dòng công việc'></th>" +
            "<td colspan='7' class='text-muted small'>" + (cot.length ? "Enter để thêm (tên chưa có trong danh mục → tạo công việc mới ngay) · dán nhiều dòng từ Excel: Tên công việc ⇥ Khối lượng ⇥ Số người ⇥ Đơn giá" : "Chưa có công việc — gõ tên ở đây, «＋ Công việc mới», «Mẫu số hoá» hoặc «Theo thực tế đã chấm». Dán được nhiều dòng từ Excel: Tên công việc ⇥ Khối lượng ⇥ Số người ⇥ Đơn giá") + "</td></tr>");
        h.push("</tbody><tfoot><tr><th class='khdt-ng'>Tổng</th><td></td><td></td><td class='text-right' id='khdtTongNg'></td><td class='text-right' id='khdtTongCong'></td><td></td>" +
            "<td class='text-right khdt-tong' id='khdtTongO'></td><td class='text-right' id='khdtTongDa'></td></tr></tfoot></table></div>");
        $("#khdtThan").html(h.join(""));
        veTong();
    }
    // chọn loại dự án cho công việc — lưu theo dự án (sp_DUAN_DINHMUC 'HD_CV'); chỉ khi hợp đồng đã có loại cho hạng mục
    function chonLoai(c) {
        if (!S.nhom) return "";
        var gi = S.cvLoai[c];
        return "<select class='khdt-loai-chon' data-cvloai='" + c + "' aria-label='Loại dự án của công việc'><option value=''>Ngoài định mức</option>" +
            S.nhom.map(function (g, i) { return "<option value='" + E(g.Id) + "'" + (gi === i ? " selected" : "") + ">" + E(g.TenLoai) + "</option>"; }).join("") + "</select>";
    }
    $(document).on("change", ".khdt-loai-chon", function () {
        var $s = $(this).prop("disabled", true), da = S && S.da;
        $.ajax({ url: API + "dinhmuc-hd-cv", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false,
            data: JSON.stringify({ DuAnId: da, DanhSach: JSON.stringify({ CongViecId: $s.data("cvloai"), KhoanLoaiId: $s.val() || null }) }) })
            .done(function (r) {
                if (!r || !r.Success) { $s.prop("disabled", false); if (w.sbToast) sbToast((r && r.Message) || "Lỗi máy chủ", "error"); return; }
                napDinhMuc(da); $(document).trigger("sb:dinhMucNhom", [da]);
            }).fail(function () { $s.prop("disabled", false); });
    });
    function dongLoai(gi) {
        var g = S.nhom[gi];
        if (!g) return "<tr class='khdt-loai khdt-loai-ngoai'><th class='khdt-ng' colspan='6'>Ngoài định mức <small>công việc chưa thuộc loại dự án nào của hợp đồng</small></th><td class='text-right' data-loai-tt='" + gi + "'></td><td></td></tr>";
        return "<tr class='khdt-loai'><th class='khdt-ng' colspan='5'><span class='ten'>" + E(g.TenLoai) + "</span><small>" + tien(g.V) + " × (1 − " + fmt(S.dmThue, 2) + "%) × " +
            (g.TyLe == null ? "chưa có tỷ lệ" : fmt(g.TyLe, 2) + "%") + " — tự tính theo định mức, không nhập</small></th><td class='text-right'><small class='d-block text-muted'>theo định mức</small><b>" + (g.TranChi == null ? "—" : tien(g.TranChi)) +
            "</b></td><td class='text-right' data-loai-tt='" + gi + "'></td><td class='text-right' data-loai-con='" + gi + "'></td></tr>";
    }
    function veTong() {
        if (!S) return veTom();
        if (S.nhom) {
            var tg = {}; S.cot.forEach(function (c) { var x = S.o[k("", c)], gi = nhomCua(c); if (x && coSo(x)) tg[gi] = (tg[gi] || 0) + so(x.tt); });
            $("#khdtThan [data-loai-tt]").each(function () {
                var gi = +$(this).attr("data-loai-tt"), g = S.nhom[gi], t = tg[gi] || 0, vuot = g && g.TranChi != null && t > g.TranChi + 0.5;
                $(this).html("<small class='d-block text-muted'>dự trù</small><b class='" + (vuot ? "text-danger" : "") + "'>" + tien(t) + "</b>");
                $("#khdtThan [data-loai-con='" + gi + "']").html(g && g.TranChi != null ? "<small class='d-block text-muted'>còn</small><b class='" + (vuot ? "text-danger" : "") + "'>" + tien(g.TranChi - t) + "</b>" + (vuot ? "<small class='d-block text-danger'>vượt định mức</small>" : "") : "");
            });
        }
        var $t = $("#khdtThan"), tong = 0, cong = 0, daTien = 0, ngMax = 0;
        S.cot.forEach(function (c) {
            var cv = cvCua(c), x = S.o[k("", c)], t = S.tt[c], kl = x ? so(x.kl) : 0, nd = soNgay(x, cv);
            if (x && coSo(x)) { tong += so(x.tt); if (nd) cong += nd.cong; ngMax = Math.max(ngMax, so(x.sn)); }
            $t.find("[data-ngay='" + c + "']").html(nd ? (nd.ngay != null ? "<b>" + fmt(Math.ceil(nd.ngay * 10) / 10, 1) + "</b> ngày" : "") + "<small class='d-block text-muted'>" + fmt(nd.cong, 1) + " công</small>" : "<small class='text-muted'>—</small>");
            $t.find("[data-tt='" + c + "']").html(x && x.tt ? "<b>" + tien(x.tt) + "</b>" + (x.mc && !x.dg ? "<small class='d-block text-muted'>mức " + tien(x.mc) + "</small>" : "") : "<small class='text-muted'>—</small>");
            var da = t ? (cv.Nhap === "GIO" ? t.tg : t.kl) : 0, pct = kl > 0 && da ? Math.round(da / kl * 100) : null;
            if (t) daTien += t.tien;
            $t.find("[data-da='" + c + "']").html(t ? fmt(da) + " " + (pct != null ? "<span class='khdt-pct " + (pct > 100 ? "vuot" : pct >= 80 ? "gan" : "") + "'>" + pct + "%</span>" : "") +
                "<small class='d-block text-muted'>" + tien(t.tien) + " đ · " + Object.keys(t.ng).length + " người</small>" : "<small class='text-muted'>chưa chấm</small>");
        });
        $("#khdtTongO").html("<b>" + tien(tong) + "</b>");
        $("#khdtTongCong").html(cong ? fmt(cong, 1) + " công" : "");
        $("#khdtTongNg").html(S.dk.length ? S.dk.length + " người<small class='d-block text-muted'>dự kiến</small>" : "");
        $("#khdtTongDa").html(tien(daTien));
        S.tongTien = tong; S.daTien = daTien; S.cong = cong;
        veTom();
    }
    /* 4 ô tổng quan đầu popup (chung mọi dự án): nhân công dự trù · đã thực hiện · đã chi · thời gian triển khai */
    var KPI = { kh: 0, ng: 0, cong: 0 };
    function kpi(kh, ng, cong) {
        if (kh != null) KPI = { kh: kh, ng: ng, cong: cong };
        if (!$("#khKpiNc").length) return;
        if (!S && !TD) { $("#khKpiNc,#khKpiTh,#khKpiChi,#khKpiNgay").text("—"); return; }
        $("#khKpiNc").text(KPI.ng || KPI.cong ? (KPI.ng ? KPI.ng + " người" : "") + (KPI.cong ? (KPI.ng ? " · " : "") + fmt(KPI.cong, 1) + " công" : "") : "—");
        $("#khKpiNcPhu").text(KPI.kh ? "dự trù " + trieu(KPI.kh) : "chưa dự trù");
        var d = TD && TD.da === duAnId() ? TD.d : null, th = 0, chi = 0, chot = 0;
        (d && d.Dong || []).forEach(function (r) { th += so(r.TienDaCham); chi += so(r.TienDaChi); chot += so(r.TienDaChot); });
        $("#khKpiTh").text(d ? trieu(th) : "—");
        $("#khKpiThPhu").text(KPI.kh ? fmt(th / KPI.kh * 100, 0) + "% dự trù" : "theo chấm công");
        // 07/12: «Đã chi thực tế» = chi phí thực tế MỘT NGUỒN (fn_DUAN_ChiPhiThucTe — cùng số cột «Đã chi thực tế» danh sách /KeHoachChiPhi);
        // dòng phụ = tiền công chấm công đã chi / đã chốt chờ chi (một phần trong đó)
        var cpt = d && d.ChiPhi;
        $("#khKpiChi").text(d ? trieu(cpt ? cpt.DaChi : chi) : "—").attr("title", cpt ? "Mọi khoản chi thực tế của dự án (tự chi, phiếu chi, đề nghị thanh toán, tạm ứng, ghi nhận, thời vụ…) — " + tien(cpt.DaChi) + " đ" : null);
        $("#khKpiChiPhu").text(cpt ? "chấm công đã chi " + trieu(chi) + (chot ? " · chờ chi " + trieu(chot) : "") : (chot ? "đã chốt chờ chi " + trieu(chot) : "đã chốt chờ chi 0"));
        $("#khKpiNgay").text(d && d.SoNgayDuAn ? so(d.SoNgayDuAn) + " ngày làm" : "—");
        var hd = d && d.DuAn || {};
        $("#khKpiNgayPhu").text(hd.HanKetThuc ? "hạn " + ngayVi(hd.HanKetThuc) + (hd.ConNgay < 0 ? " · quá " + (-hd.ConNgay) + " ngày" : " · còn " + hd.ConNgay + " ngày") : d && d.TuNgay ? ngayVi(d.TuNgay) + " → " + ngayVi(d.DenNgay) : "chưa chấm công")
            .toggleClass("text-danger", hd.ConNgay < 0).toggleClass("text-muted", !(hd.ConNgay < 0));
    }
    function veTom() {
        var $m = $("#khdtTom"); if (!$m.length) return;
        if (!S) { $m.html(""); kpi(0, 0, 0); return; }
        var nc = 0, cp = 0;
        Object.keys(S.o).forEach(function (kk) { var x = S.o[kk], cv = cvCua(x.cv); if (!coSo(x) || !cv) return; if (cv.Cach === "CHIPHI") cp += so(x.tt); else nc += so(x.tt); });
        $m.html("<div class='khdt-o'><span>Dự trù kinh phí</span><b>" + tien(nc + cp) + " đ</b><small>" + (S.doi ? "<span class='text-warning'>chưa lưu</span>" : S.lanCuoi ? "lưu " + E(S.lanCuoi.NgaySua || "") : "chưa lưu lần nào") + "</small></div>" +
            "<div class='khdt-o'><span>Tiền công</span><b>" + tien(nc) + " đ</b><small>" + (S.cong ? fmt(S.cong, 1) + " công" : "theo khối lượng × mức công") + "</small></div>" +
            "<div class='khdt-o'><span>Chi phí khác</span><b>" + tien(cp) + " đ</b><small>vật tư, thuê ngoài, công tác…</small></div>" +
            "<div class='khdt-o'><span>Đã thực hiện</span><b>" + tien(S.daTien || 0) + " đ</b><small>" + ((nc + cp) > 0 ? Math.round(so(S.daTien) / (nc + cp) * 100) + "% dự trù" : "theo chấm công") + "</small></div>");
        kpi(nc + cp, S.dk.length, S.cong);
    }
    /* người lao động dự kiến tham gia (chỉ danh sách — giao việc do người quản lý chấm công phân công ở chức năng khác) */
    function veDk() {
        var $d = $("#khdtDk"); if (!$d.length) return;
        if (!S) { $d.html(""); return; }
        var trong = S.nguoiDa.filter(function (n) { return n.CoTrongDuAn && !S.dk.some(function (x) { return lo(x.NhanSuId) === lo(n.NhanSuId); }); }).length;
        $d.html("<div class='khdk-dau'><b><i class='fas fa-user-friends mr-1' aria-hidden='true'></i>Người lao động dự kiến tham gia <span class='khdt-dg'>" + S.dk.length + "</span></b>" +
            (trong ? "<button type='button' class='btn' id='khdkLayDa' title='Thêm những người đang trong dự án vào danh sách dự kiến'><i class='fas fa-user-plus' aria-hidden='true'></i>Thêm " + trong + " người đang trong dự án</button>" : "") +
            "<small class='text-muted'>Chỉ để dự kiến nhân lực — giao việc cho từng người do người quản lý chấm công phân công.</small></div>" +
            (S.dk.length ? "<div class='khdk-ds'>" + S.dk.map(function (n) {
                return "<span class='khdk-chip" + (n.CoTrongDuAn ? " trong" : "") + "' title='" + (n.CoTrongDuAn ? "Đã vào dự án" : "Chưa vào dự án") + "'>" + E(n.HoTen) + (n.MaNhanSu ? " <small>" + E(n.MaNhanSu) + "</small>" : "") +
                    "<button type='button' data-bodk='" + E(lo(n.NhanSuId)) + "' aria-label='Bỏ khỏi danh sách dự kiến' title='Bỏ'>✕</button></span>";
            }).join("") + "</div>" : "<div class='text-muted small py-1'>Chưa có — gõ tên ở ô «Thêm người lao động dự kiến».</div>"));
    }

    /* ---------------- nhập ---------------- */
    var hTinh = null, soLan = 0;
    function henTinh() { clearTimeout(hTinh); hTinh = setTimeout(tinh, 450); }
    function oGui() {
        var a = [];
        Object.keys(S.o).forEach(function (kk) {
            var x = S.o[kk]; if (!coSo(x) || S.cot.indexOf(x.cv) < 0) return;
            a.push({ NhanSuId: null, CongViecId: x.cv, KhoiLuong: x.kl == null ? 0 : x.kl, DonGia: x.dg, SoNguoi: x.sn, GhiChu: x.gc || null, _k: kk });
        });
        return a;
    }
    function tinh() {
        if (!S) return;
        var a = oGui(), lan = ++soLan, da = S.da;
        if (!a.length) { Object.keys(S.o).forEach(function (kk) { S.o[kk].tt = 0; }); veO(); dongBo(); veTienDo(); return; }
        goi("khcp-dutru-tinh", { DuAnId: da, DanhSach: JSON.stringify({ O: a.map(function (x) { return { NhanSuId: null, CongViecId: x.CongViecId, KhoiLuong: x.KhoiLuong, DonGia: x.DonGia }; }) }) })
            .then(function (r) {
                if (!S || S.da !== da || lan !== soLan) return;
                var kq = (r && r.O) || [];
                Object.keys(S.o).forEach(function (kk) { if (!coSo(S.o[kk])) S.o[kk].tt = 0; });
                kq.forEach(function (q) { var x = a[q.i] && S.o[a[q.i]._k]; if (x) { x.tt = so(q.ThanhTien); x.mc = q.MucCong; x.ng = q.NguonGia; x.cong = q.CongQuyDoi; } });
                veO(); dongBo(); veTienDo();
                var thieu = kq.filter(function (q) { return q.NguonGia === "THIEU" && q.Cach !== "CHIPHI"; }).length;
                $("#khdtCanh").html(thieu ? "<i class='fas fa-exclamation-triangle mr-1' aria-hidden='true'></i>" + thieu + " công việc chưa có mức công (danh mục chưa có mức tối thiểu, dự án chưa có mức) → 0 đ. Nhập «Đơn giá» cho dòng đó." : "");
            }, function (m) { bao(false, "Chưa tính được thành tiền: " + m); });
    }
    function veO() {
        $("#khdtThan td.o[data-f='dg']").each(function () { var x = S.o[k("", this.getAttribute("data-cv"))]; $(this).toggleClass("rieng", !!(x && x.dg != null)); });
        veTong();
    }
    function nhapO(td, giaTri, imLang) {
        var c = td.getAttribute("data-cv"), f = td.getAttribute("data-f"), v = docSo(giaTri);
        if (v !== null && (isNaN(v) || v < 0)) { if (!imLang) bao(false, "Nhập số ≥ 0."); return false; }
        if (f === "sn" && v != null) v = Math.round(v);
        var x = o(c), cu = x[f];
        if (cu === v) return true;
        if (f === "kl") { var dgO = x.kl ? so(x.tt) / so(x.kl) : 0; if (dgO) x.tt = so(v) * dgO; else if (!v) x.tt = 0; }
        if (f === "dg") { var g = so(x.dg != null ? x.dg : x.mc); if (v != null && g) x.tt = so(x.tt) * v / g; }
        x[f] = v; S.doi = true;
        if (f !== "sn") { clearTimeout(hTinh); hTinh = setTimeout(tinh, 300); } else dongBo();
        return true;
    }

    /* ---------------- dòng kế hoạch ← dự trù ---------------- */
    function nhomMd(cv) {
        var d = $("#detail_NhomViecId").data("kendoDropDownList"), dm = d ? d.dataSource.data().toJSON().filter(function (x) { return x.Value; }) : [];
        var dem = {}; ds().forEach(function (x) { if (x.NhomViecId && (cv.Cach === "CHIPHI") === /chi phí|khác/i.test(x.TenNhomViec || "")) dem[x.NhomViecId] = (dem[x.NhomViecId] || 0) + 1; });
        var top = Object.keys(dem).sort(function (a, b) { return dem[b] - dem[a]; })[0], x = null;
        if (top) { var it = ds().filter(function (y) { return y.NhomViecId === top; })[0]; x = { Value: top, Text: it.TenNhomViec, Sort: it.NhomViecSort }; }
        var low = function (n) { return lo(n.Text); };
        if (!x && cv.Cach === "CHIPHI") x = dm.filter(function (n) { return /chi phí|khác/.test(low(n)); })[0];
        if (!x) x = dm.filter(function (n) { return low(n).indexOf("nhân sự") >= 0 && low(n).indexOf("thi công") >= 0; })[0] || dm.filter(function (n) { return low(n).indexOf("nhân sự") >= 0; })[0] || dm[0];
        if (!x) return { NhomViecId: null, TenNhomViec: "Chưa phân nhóm", NhomViecSort: 999, NhomViecGroupKey: "Chưa phân nhóm" };
        var sort = x.Sort != null && x.Sort !== "" ? Number(x.Sort) : 999;
        return { NhomViecId: x.Value, TenNhomViec: x.Text, NhomViecSort: sort, NhomViecGroupKey: typeof w.getGroupKey === "function" ? w.getGroupKey(sort, x.Text) : x.Text };
    }
    function dongBo() {
        if (!S) return;
        var g = {};
        Object.keys(S.o).forEach(function (kk) {
            var x = S.o[kk]; if (!coSo(x) || !so(x.kl) || S.cot.indexOf(x.cv) < 0) return;
            g[x.cv] = { kl: so(x.kl), tt: so(x.tt), sn: so(x.sn), nd: soNgay(x, cvCua(x.cv)) };
        });
        var l = ds(), doi = false;
        for (var i = l.length - 1; i >= 0; i--) {
            if (l[i].__gop) { l.splice(i, 1); doi = true; continue; }
            if (l[i].__tab04 || !l[i].__dt || g[l[i].__dt]) continue;
            // công việc còn trong bảng dự trù nhưng chưa / hết số → giữ dòng, về 0; bỏ công việc khỏi bảng (✕) → bỏ dòng
            if (S.cot.indexOf(l[i].__dt) >= 0) { if (so(l[i].ThanhTien)) { l[i].ThanhTien = 0; l[i].SoLuong = 0; l[i].DonGia = 0; doi = true; } }
            else { l.splice(i, 1); doi = true; }
        }
        Object.keys(g).forEach(function (c) {
            var a = g[c], cv = cvCua(c), it = l.filter(function (y) { return y.__dt === c; })[0];
            if (!it) { it = l.filter(function (y) { return !y.__dt && lo(cuaDong(y)) === c; })[0]; if (it) it.__dt = c; }
            if (it && it.__tab04) return;   // 16/12: dòng của tab «Kế hoạch thực hiện» — số theo tab đó, không ghi đè / không thêm dòng trùng
            var moi = !it;
            if (moi) {
                it = $.extend({ rowId: typeof w.generateRowId === "function" ? w.generateRowId() : "dt_" + Math.random().toString(36).slice(2), Id: null, CachTinhId: 0, IsDauRa: false, HeSoQuyDoi: 1, __dt: c }, nhomMd(cv));
                l.push(it);
                if (w.SBKhCongViec && w.SBKhCongViec.dat) w.SBKhCongViec.dat(it.rowId, cvCua(c).CongViecId);
            }
            if (!it.NhomViecId) { var nv = nhomMd(cv); if (nv.NhomViecId) { $.extend(it, nv); doi = true; } }
            var gc = "Dự trù" + (a.sn && cv.Cach !== "CHIPHI" ? ": " + a.sn + " người" : "") + (a.nd ? " · " + fmt(a.nd.cong, 1) + " công" + (a.nd.ngay ? " ≈ " + fmt(Math.ceil(a.nd.ngay * 10) / 10, 1) + " ngày" : "") : "");
            var tt = Math.round(a.tt), dg = a.kl ? Math.round(a.tt / a.kl * 100) / 100 : 0;
            // giữ ghi chú người nhập trước đó (phần sau « — »; ghi chú cũ không bắt đầu bằng «Dự trù»)
            var cu = String(it.GhiChu || ""), gcCu = cu.indexOf("Dự trù") === 0 ? (cu.indexOf(" — ") >= 0 ? cu.slice(cu.indexOf(" — ") + 3) : "") : cu.trim();
            if (gcCu) gc += " — " + gcCu;
            if (moi || it.SoLuong !== a.kl || it.ThanhTien !== tt || it.GhiChu !== gc) doi = true;
            it.NoiDungChi = it.NoiDungChi || cv.TenGoi;
            it.DVT = cv.Nhap === "GIO" ? "Giờ" : cv.Cach === "CHIPHI" ? (it.DVT || cv.DVT || "") : (cv.DVT || it.DVT || "");
            it.SoLuong = a.kl; it.ThoiGian = 1; it.DonGia = dg; it.ThanhTien = tt; it.GhiChu = gc;
        });
        if (!doi) return veDsCp();
        if (typeof w.renderTableChiTiet === "function") w.renderTableChiTiet();
        if (typeof w.calculateTongChiPhi === "function") try { w.calculateTongChiPhi(); } catch (e) { }
        var n = l.filter(function (y) { return y.__dt; }).length, cu = l.length - n;
        $("#khdtDong").text(n ? n + " dòng kế hoạch theo dự trù" + (cu ? " · " + cu + " dòng khác giữ nguyên" : "") : "");
        veDsCp();
    }
    /* «Danh sách chi phí kế hoạch» dư thừa (chủ dự án 06/12): dòng kế hoạch sinh từ dự trù → ẩn cả thẻ (lưới vẫn trong form để Lưu);
       chỉ hiện khi còn dòng KHÔNG thuộc dự trù (dữ liệu cũ chưa gắn công việc) với tên «Dòng chi phí ngoài dự trù» để sửa / xoá */
    function veDsCp() {
        var $b = $("#boxDsChiPhi"); if (!$b.length) return;
        var ngoai = ds().filter(function (x) { return !x.__dt && !x.__gop; }).length;
        $b.toggleClass("d-none", !ngoai);
        $b.find(".khds-ten").text(ngoai ? "Dòng chi phí ngoài dự trù" : "Danh sách chi phí kế hoạch");
    }

    /* ---------------- công việc / người dự kiến ---------------- */
    function themCot(id, im) {
        var c = lo(id); if (!S || !cvCua(c)) return false;
        if (S.cot.indexOf(c) < 0) { S.cot.push(c); if (!im) veLuoi(); }
        if (!im) setTimeout(function () { var $r = $("#khdtThan tr[data-cv='" + c + "']"); if ($r[0] && $r[0].scrollIntoView) $r[0].scrollIntoView({ block: "nearest" }); $r.find("td.o input").first().focus(); }, 30);
        return true;
    }
    function boCot(c) {
        var co = Object.keys(S.o).filter(function (kk) { return S.o[kk].cv === c && coSo(S.o[kk]); });
        var lam = function () { co.forEach(function (kk) { delete S.o[kk]; }); S.cot = S.cot.filter(function (x) { return x !== c; }); if (co.length) S.doi = true; veLuoi(); dongBo(); veTienDo(); };
        if (!co.length) return lam();
        hoi("Bỏ công việc «" + cvCua(c).TenGoi + "» khỏi dự trù và bỏ dòng kế hoạch tương ứng?", lam);
    }
    function hoi(m, lam) {
        if (w.xoFunc && xoFunc.confirmDialogYesNo) xoFunc.confirmDialogYesNo(m, "Dự trù công việc", lam);
        else if (w.confirm(m)) lam();
    }
    function themNguoi(n) {
        if (!S || !n || !n.NhanSuId) return;
        if (S.dk.some(function (x) { return lo(x.NhanSuId) === lo(n.NhanSuId); })) return bao(true, n.HoTen + " đã có trong danh sách dự kiến.");
        S.dk.push({ NhanSuId: n.NhanSuId, HoTen: n.HoTen, MaNhanSu: n.MaNhanSu, CoTrongDuAn: n.CoTrongDuAn || 0 });
        S.doi = true; veDk(); veTong();
    }

    /* ---------------- thẻ ---------------- */
    function dungThe() {
        var $tt = $("#boxDuTru");
        if (!$tt.length || $tt.data("khdt")) return;
        $tt.data("khdt", 1);
        $tt.html("<div class='card-header bg-transparent d-flex flex-wrap align-items-center py-2'>" +
            "<span class='mr-2' data-card-icon='sm' aria-hidden='true'><i class='fas fa-th'></i></span>" +
            "<div class='mr-auto'><h6 class='h6 font-weight-bold text-primary mb-0'>Dự trù công việc &amp; nhân công</h6>" +
            "<small class='text-muted'>Mỗi dòng một công việc: khối lượng, số người dự kiến, đơn giá — kinh phí và số ngày tự tính theo định mức / mức công của công việc</small></div></div>" +
            "<div class='card-body px-3 pt-2 pb-3'>" +
            "<div class='khdt-tom' id='khdtTom'></div>" +
            // thao tác nhanh gọn (chủ dự án 06/12): hàng 1 = 2 ô tìm thêm; hàng 2 = nút cùng cỡ chia nhóm Thêm nhanh · Nhân lực · Lịch sử
            "<div class='khdt-thanh'>" +
            "<datalist id='khdtDsCv'></datalist>" +
            "<div class='khdt-tim'><i class='fas fa-user-plus' aria-hidden='true'></i><input type='text' id='khdtTimNg' class='form-control' placeholder='Thêm người lao động dự kiến (tên / mã)…' autocomplete='off' aria-label='Thêm người lao động dự kiến'><div class='khdt-goiy' id='khdtGoiY' hidden></div></div></div>" +
            "<div class='khdt-nhom'>" +
            "<span class='khdt-nhan'>Thêm nhanh</span><span id='khdtCvMoi'></span>" +
            "<button type='button' class='btn' id='khdtBo' title='Bộ việc mẫu cho dự án số hoá / chỉnh lý tài liệu — thêm một lượt: scan A4/A3/A2–A0, check scan, nhập liệu, check nhập liệu, đặt tên, tích hợp'><i class='fas fa-layer-group' aria-hidden='true'></i>Mẫu số hoá</button>" +
            "<button type='button' class='btn' id='khdtTheoCc' title='Điền khối lượng và số người đã chấm công của từng công việc vào các ô còn trống'><i class='fas fa-user-clock' aria-hidden='true'></i>Theo thực tế đã chấm</button>" +
            "<span class='khdt-nhan'>Nhân lực</span>" +
            "<button type='button' class='btn' id='khnlLd' title='Người lao động của dự án: duyệt / trả lại đăng ký tham gia, bổ sung, cho nghỉ — người được duyệt vào ngay bảng dự trù'><i class='fas fa-user-check' aria-hidden='true'></i>Người lao động · duyệt</button>" +
            "<button type='button' class='btn' id='khnlPc' title='Giao người chấm công (tổ trưởng / quản lý) cho người lao động của dự án'><i class='fas fa-user-tag' aria-hidden='true'></i>Người chấm công</button>" +
            "<button type='button' class='btn' id='khdtLs' title='Các lần lưu dự trù — phục hồi theo lần'><i class='fas fa-history' aria-hidden='true'></i>Lịch sử</button></div>" +
            "<div class='khnl-than' id='khnlThan' hidden><div class='khnl-dau'><b><i class='fas fa-users mr-1' aria-hidden='true'></i>Người lao động dự án</b><button type='button' class='khnl-dong' id='khnlDong' title='Đóng' aria-label='Đóng'>✕</button></div><div id='khnlHost'></div></div>" +
            "<div class='khdt-canh' id='khdtCanh' aria-live='polite'></div>" +
            "<div id='khdtThan'></div>" +
            "<div class='khdt-chan'><small class='text-muted' id='khdtDong'></small>" +
            "<small class='text-muted ml-auto'>Enter / ↑↓←→ chuyển ô · dán cột từ Excel · ô nền vàng = đơn giá riêng</small></div>" +
            "<div class='khdk' id='khdtDk'></div>" +
            "</div>");
        $tt.on("change", "#khdtTimCv", function () { chonCv(this.value); });
        $tt.on("keydown", "#khdtTimCv", function (e) { if (e.key === "Enter") { e.preventDefault(); chonCv(this.value); } });
        $tt.on("click", "#khdtBo", function () {
            if (!S) return bao(false, "Chọn dự án trước.");
            var n = 0; BO_SO_HOA.forEach(function (m) { var c = Object.keys(S.dm).filter(function (x) { return lo(S.dm[x].Ma) === lo(m); })[0]; if (c && S.cot.indexOf(c) < 0 && themCot(c, true)) n++; });
            veLuoi(); bao(true, n ? "Đã thêm " + n + " công việc số hoá." : "Các công việc số hoá đã có trong bảng.");
        });
        $tt.on("click", "#khdtTheoCc", function () {
            if (!S) return bao(false, "Chọn dự án trước.");
            var n = 0;
            Object.keys(S.tt).forEach(function (c) {
                var t = S.tt[c], cv = cvCua(c); if (!cv) return;
                var v = cv.Nhap === "GIO" ? so(t.tg) : so(t.kl); if (!v) return;
                if (S.cot.indexOf(c) < 0) themCot(c, true);
                var x = o(c), sn = Object.keys(t.ng).length;
                if (x.kl == null || x.kl === 0) { x.kl = v; n++; }
                if (x.sn == null && sn && cv.Cach !== "CHIPHI") x.sn = sn;
            });
            if (!n) return bao(true, "Không có công việc nào còn trống có sản lượng đã chấm.");
            S.doi = true; veLuoi(); tinh(); bao(true, "Đã điền " + n + " công việc theo thực tế đã chấm — sửa tiếp để dự trù phần còn lại.");
        });
        $tt.on("click", "[data-bo]", function () { boCot(this.getAttribute("data-bo")); });
        $tt.on("click", "[data-bodk]", function () { var id = this.getAttribute("data-bodk"); S.dk = S.dk.filter(function (n) { return lo(n.NhanSuId) !== id; }); S.doi = true; veDk(); veTong(); });
        $tt.on("click", "#khdkLayDa", function () {
            S.nguoiDa.forEach(function (n) { if (n.CoTrongDuAn && !S.dk.some(function (x) { return lo(x.NhanSuId) === lo(n.NhanSuId); })) S.dk.push({ NhanSuId: n.NhanSuId, HoTen: n.HoTen, MaNhanSu: n.MaNhanSu, CoTrongDuAn: 1 }); });
            S.doi = true; veDk(); veTong();
        });
        var hTim = null;
        $tt.on("input", "#khdtTimNg", function () {
            var q = this.value.trim(); clearTimeout(hTim);
            if (q.length < 2 || !S) { $("#khdtGoiY").prop("hidden", true); return; }
            hTim = setTimeout(function () {
                goi("khcp-dutru-tim", { DuAnId: S.da, DanhSach: JSON.stringify({ Tim: q }) }).then(function (a) {
                    a = a || [];
                    $("#khdtGoiY").html(a.length ? a.map(function (n, i) { return "<button type='button' data-gy='" + i + "'>" + E(n.HoTen) + " <small>" + E(n.MaNhanSu || "") + "</small></button>"; }).join("") : "<span class='text-muted px-2'>Không thấy</span>")
                        .prop("hidden", false).data("ds", a);
                });
            }, 250);
        });
        $tt.on("click", "[data-gy]", function () { var a = $("#khdtGoiY").data("ds") || []; themNguoi(a[+this.getAttribute("data-gy")]); $("#khdtGoiY").prop("hidden", true); $("#khdtTimNg").val(""); });
        $tt.on("keydown", "#khdtTimNg", function (e) { if (e.key === "Escape") { $("#khdtGoiY").prop("hidden", true); e.stopPropagation(); } });
        $tt.on("click", "#khdtLs", lichSu);
        // ô
        $tt.on("focus", "td.o input", function () { this.select(); $(this).closest("td").addClass("dang"); });
        $tt.on("blur", "td.o input", function () {
            var td = $(this).closest("td").removeClass("dang")[0];
            if (!S || !nhapO(td, this.value)) return;
            var x = S.o[k("", td.getAttribute("data-cv"))], v = x ? x[td.getAttribute("data-f")] : null;
            this.value = v != null ? fmt(v) : "";
        });
        // gõ tới đâu tính tới đó (chủ dự án 06/12: «khi nhập số liệu tự động cập nhật các số liệu tính toán»):
        // ước tạm ngay theo đơn giá đang có của ô, máy chủ tính lại chính xác sau 300 ms → thành tiền, tổng, dòng kế hoạch, tiến độ
        $tt.on("input", "td.o input", function () {
            if (!S) return;
            if (nhapO($(this).closest("td")[0], this.value, true)) { veO(); veTienDo(); }
        });
        function timCv(v) {
            v = lo(String(v || "").trim()); if (!v) return null;
            return Object.keys(S.dm).filter(function (x) { var d = S.dm[x]; return lo((d.Ma ? d.Ma + " — " : "") + d.TenGoi) === v || lo(d.Ma) === v || lo(d.TenGoi) === v; })[0] || null;
        }
        $tt.on("keydown", "#khdtDongMoi", function (e) {
            if (e.key === "Escape") { e.stopPropagation(); this.value = ""; this.blur(); return; }
            if (e.key === "ArrowUp") { e.preventDefault(); $("#khdtThan td.o[data-r='" + (S.cot.length - 1) + "'][data-c='0'] input").focus(); return; }
            if (e.key !== "Enter" || !S) return;
            e.preventDefault();
            var c = timCv(this.value);
            var ten = this.value.trim(); if (!ten) return;
            this.value = "";
            if (!c) return taoCvTrongBang(ten);   // chưa có trong danh mục → tạo công việc mới ngay trong bảng
            themCot(c);
        });
        $tt.on("change", "#khdtDongMoi", function () { var c = S && timCv(this.value); if (c) { this.value = ""; themCot(c); } });
        $tt.on("paste", "#khdtDongMoi", function (e) {
            var t = ((e.originalEvent || e).clipboardData || w.clipboardData); t = t && t.getData("text");
            if (!t || !S || !/[\t\n]/.test(t.trim())) return;
            e.preventDefault();
            var them = 0, thieu = [], cho = [];
            t.replace(/\r/g, "").split("\n").forEach(function (dong) {
                if (!dong.trim()) return;
                var a = dong.split("\t"), c = timCv(a[0]);
                var gt = { kl: docSo(a[1]), sn: docSo(a[2]), dg: docSo(a[3]) };
                Object.keys(gt).forEach(function (f) { if (gt[f] == null || isNaN(gt[f]) || gt[f] < 0) delete gt[f]; else if (f === "sn") gt[f] = Math.round(gt[f]); });
                if (!c) { thieu.push(a[0].trim()); cho.push({ ten: a[0].trim(), gt: gt }); return; }
                themCot(c, true); var x = o(c);
                [["kl", a[1]], ["sn", a[2]], ["dg", a[3]]].forEach(function (p) { var v = docSo(p[1]); if (p[1] != null && p[1].trim() !== "" && v !== null && !isNaN(v) && v >= 0) x[p[0]] = p[0] === "sn" ? Math.round(v) : v; });
                them++;
            });
            if (them) { S.doi = true; veLuoi(); tinh(); }
            if (them) bao(true, "Đã thêm " + them + " dòng.");
            // công việc chưa có trong danh mục → mở lần lượt hộp tạo công việc mới (điền sẵn tên + số đã dán)
            var tiep = function () { var x = cho.shift(); if (x) taoCvTrongBang(x.ten, x.gt, tiep); };
            if (cho.length) { bao(true, cho.length + " công việc chưa có trong danh mục — tạo lần lượt: " + thieu.slice(0, 5).join(", ") + (thieu.length > 5 ? "…" : "")); tiep(); }
        });
        $tt.on("keydown", "td.o input", function (e) {
            var td = $(this).closest("td"), r = +td.attr("data-r"), c = +td.attr("data-c"), d = null;
            if (e.key === "Enter" || e.key === "ArrowDown") d = [r + (e.shiftKey && e.key === "Enter" ? -1 : 1), c];
            else if (e.key === "ArrowUp") d = [r - 1, c];
            else if (e.key === "ArrowRight" && this.selectionEnd === this.value.length) d = [r, c + 1];
            else if (e.key === "ArrowLeft" && this.selectionStart === 0) d = [r, c - 1];
            else if (e.key === "Escape") { e.stopPropagation(); this.blur(); return; }
            if (!d) return;
            e.preventDefault();
            var $n = $("#khdtThan td.o[data-r='" + d[0] + "'][data-c='" + d[1] + "'] input"); if ($n.length) $n.focus();
            else if (S && d[0] >= S.cot.length) $("#khdtDongMoi").focus();
        });
        $tt.on("paste", "td.o input", function (e) {
            var t = ((e.originalEvent || e).clipboardData || w.clipboardData); t = t && t.getData("text");
            if (!t || !/[\t\n]/.test(t.trim())) return;
            e.preventDefault();
            var td = $(this).closest("td"), r0 = +td.attr("data-r"), c0 = +td.attr("data-c"), n = 0;
            t.replace(/\r/g, "").replace(/\n$/, "").split("\n").forEach(function (dong, i) {
                dong.split("\t").forEach(function (v, j) {
                    var $o = $("#khdtThan td.o[data-r='" + (r0 + i) + "'][data-c='" + (c0 + j) + "']");
                    if ($o.length && nhapO($o[0], v)) { $o.find("input").val(v.trim()); n++; }
                });
            });
            if (n) bao(true, "Đã dán " + n + " ô.");
        });
        var cvMoi = w.SBCvTaoNhanh && w.SBCvTaoNhanh.nut ? w.SBCvTaoNhanh.nut({
            ten: function () { return $("#khdtDongMoi").val(); }, duAnId: duAnId, cach: "SANLUONG",
            khiXong: function (cv) { $("#khdtDongMoi").val(""); nhanCvMoi(cv); }
        }) : null;
        if (cvMoi) $("#khdtCvMoi").append(cvMoi);
        veGat();
    }
    function veGat() { }
    /* công việc vừa tạo trong danh mục (CongViecController, qua SBCvTaoNhanh) → vào danh mục của bảng + thêm dòng */
    function nhanCvMoi(cv, giaTri) {
        if (!S || !cv) return;
        var c = lo(cv.Id);
        if (!S.dm[c]) S.dm[c] = { CongViecId: cv.Id, Ma: cv.Ma, TenGoi: cv.TenGoi, DVT: cv.DinhMuc, DonVi: cv.DonVi, MucCongMin: cv.MucCongMin, LoaiChamCongId: cv.LoaiChamCongId,
            Cach: +cv.LoaiChamCongId === 2 ? "SANLUONG" : "GIO", Nhap: +cv.LoaiChamCongId === 2 || cv.DonVi > 0 ? "KL" : "GIO" };
        if (w.SBKhCongViec && w.SBKhCongViec.themDm) w.SBKhCongViec.themDm(cv);
        veDs();
        if (giaTri) { themCot(c, true); var x = o(c); ["kl", "sn", "dg"].forEach(function (f) { if (giaTri[f] != null) x[f] = giaTri[f]; }); S.doi = true; veLuoi(); tinh(); }
        else themCot(c);
    }
    function taoCvTrongBang(ten, giaTri, sau) {
        if (!w.SBCvTaoNhanh || !w.SBCvTaoNhanh.mo) return bao(false, "Không thấy công việc «" + ten + "» trong danh mục.");
        w.SBCvTaoNhanh.mo({ ten: ten, duAnId: duAnId(), cach: "SANLUONG", tieuDe: "Thêm công việc vào danh mục", khiXong: function (cv) { nhanCvMoi(cv, giaTri); if (sau) setTimeout(sau, 50); } });
    }
    function veDs() {
        if (!S) return;
        $("#khdtDsCv").html(Object.keys(S.dm).map(function (c) { var x = S.dm[c]; return "<option value='" + E((x.Ma ? x.Ma + " — " : "") + x.TenGoi) + "'>"; }).join(""));
    }
    function chonCv(v) {
        if (!S) return bao(false, "Chọn dự án trước.");
        v = lo(String(v || "").trim()); if (!v) return;
        var c = Object.keys(S.dm).filter(function (x) { var d = S.dm[x]; return lo((d.Ma ? d.Ma + " — " : "") + d.TenGoi) === v || lo(d.Ma) === v || lo(d.TenGoi) === v; })[0];
        if (!c) return; // gõ dở — chờ chọn
        $("#khdtTimCv").val(""); themCot(c);
    }

    /* ---------------- lịch sử ---------------- */
    function khung(tieuDe, than) {
        var z = 2000; $(".k-window:visible, .modal.show, .khdt-nen").each(function () { var v = parseInt($(this).css("z-index"), 10); if (v >= z) z = v + 2; });
        var $n = $("<div class='khdt-nen' role='dialog' aria-modal='true'><div class='khdt-hop'><div class='khdt-hop-dau'><b>" + E(tieuDe) + "</b>" +
            "<button type='button' class='khdt-dong' aria-label='Đóng' title='Đóng (Esc)'>✕</button></div><div class='khdt-hop-than'>" + than + "</div></div></div>").css("z-index", z).appendTo("body");
        var dong = function () { $n.remove(); w.removeEventListener("keydown", esc, true); };
        function esc(e) { if (e.key === "Escape") { e.stopPropagation(); e.preventDefault(); dong(); } }
        w.addEventListener("keydown", esc, true);
        $n.on("click", function (e) { if (e.target === $n[0]) dong(); }).on("click", ".khdt-dong", dong);
        $n.dong = dong; return $n;
    }
    /* 07/12 (chủ dự án «Nút Xem lịch sử cũng nhúng luôn»): lịch sử hiện NGAY TRONG thẻ dự trù (dưới thanh thao tác, cùng kiểu khung
       «Người lao động dự án»), ✕ / Esc / bấm lại «Lịch sử» để đóng — không mở hộp nổi. Thiếu thẻ → hộp cũ (khung). */
    function khungNhung(tieuDe, than) {
        var $cho = $("#khnlThan"); if (!$cho.length) return khung(tieuDe, than);
        dongNhung();
        var $n = $("<div class='khnl-than khdt-nhung' id='khdtNhung' role='region' aria-label='" + E(tieuDe) + "'><div class='khnl-dau'><b><i class='fas fa-history mr-1' aria-hidden='true'></i>" + E(tieuDe) + "</b>" +
            "<button type='button' class='khnl-dong' title='Đóng (Esc)' aria-label='Đóng'>✕</button></div><div class='khdt-nhung-than'>" + than + "</div></div>").insertAfter($cho);
        var dong = function () { $n.remove(); w.removeEventListener("keydown", esc, true); $("#khdtLs").removeClass("active").attr("aria-expanded", "false"); };
        function esc(e) {
            if (e.key !== "Escape" || !document.contains($n[0])) return;
            if ($(".k-window:visible,.modal.show,.swal2-container,.khdt-nen,.k-animation-container:visible>.k-popup:visible").length) return;   // hộp xác nhận phục hồi đang mở: Esc của nó
            e.stopPropagation(); e.preventDefault(); dong();   // chỉ đóng lịch sử, không đóng khung sửa
        }
        w.addEventListener("keydown", esc, true);
        $n.on("click", ".khnl-dong", dong); $n[0]._dong = dong; $n.dong = dong;
        $("#khdtLs").addClass("active").attr("aria-expanded", "true");
        try { $n[0].scrollIntoView({ block: "nearest", behavior: "smooth" }); } catch (e) { }
        return $n;
    }
    function dongNhung() { var n = $("#khdtNhung")[0]; if (n && n._dong) n._dong(); else $(n).remove(); }
    function lichSu() {
        if (!S) return;
        if ($("#khdtNhung").length) return dongNhung();   // bấm lại = đóng
        goi("khcp-dutru-ls", { DuAnId: S.da }).then(function (a) {
            a = a || [];
            var $n = khungNhung("Lịch sử dự trù", a.length ? "<table class='table table-sm mb-0'><thead><tr><th>Lúc</th><th>Người</th><th>Việc</th><th class='text-right'>Số ô</th><th class='text-right'>Trước</th><th class='text-right'>Sau</th><th></th></tr></thead><tbody>" +
                a.map(function (x) {
                    return "<tr><td>" + E(x.NgaySua) + "</td><td>" + E(x.NguoiSua) + "</td><td>" + (x.HanhDong === "phuchoi" ? "Phục hồi" : "Lưu") + "</td><td class='text-right'>" + (x.SoO || 0) +
                        "</td><td class='text-right'>" + tien(x.TongCu) + "</td><td class='text-right'>" + tien(x.TongMoi) + "</td>" +
                        "<td><button type='button' class='btn btn-sm btn-light border' data-ph='" + E(x.LanId) + "' title='Đưa dự trù về trạng thái TRƯỚC lần này'>Phục hồi</button></td></tr>";
                }).join("") + "</tbody></table>" : "<div class='text-muted p-3'>Chưa lưu dự trù lần nào.</div>");
            $n.on("click", "[data-ph]", function () {
                var lan = this.getAttribute("data-ph");
                hoi("Phục hồi dự trù về trước lần lưu này? (ghi ngay; sau đó bấm «Lưu kế hoạch» để cập nhật các dòng kế hoạch)", function () {
                    goi("khcp-dutru-phuchoi", { DuAnId: S.da, DanhSach: JSON.stringify({ LanId: lan }) }).then(function () {
                        $n.dong(); S.daNap = false; S.sauNap = "phuchoi"; nap();
                        bao(true, "Đã phục hồi dự trù. Bấm «Lưu kế hoạch» để cập nhật dòng kế hoạch.");
                    }, function (m) { bao(false, m); });
                });
            });
        }, function (m) { bao(false, m); });
    }

    /* ---------------- lưu kế hoạch xong → lưu dự trù ---------------- */
    $(document).off("ajaxSuccess.sbkhdt").on("ajaxSuccess.sbkhdt", function (ev, xhr, st, res) {
        if (!st || !/\/KeHoachChiPhi\/(Post|Duyet)/i.test(st.url || "") || !res || !res.IsSuccess || !S || !S.doi) return;
        var p; try { p = JSON.parse(st.data || "{}"); } catch (e) { return; }
        if (lo(p.DuAnId) !== lo(S.da)) return;
        var a = oGui().map(function (x) { return { NhanSuId: null, CongViecId: x.CongViecId, KhoiLuong: x.KhoiLuong, DonGia: x.DonGia, SoNguoi: x.SoNguoi, GhiChu: x.GhiChu }; }), st2 = S;
        goi("khcp-dutru-luu", { DuAnId: S.da, DanhSach: JSON.stringify({ O: a, Nguoi: S.dk.map(function (n) { return n.NhanSuId; }) }) }).then(function (r) {
            st2.doi = false;
            bao(true, "Đã lưu dự trù " + ((r && r.SoO) || 0) + " công việc (" + tien(r && r.Tong) + " đ) · " + st2.dk.length + " người dự kiến.");
        }, function (m) { bao(false, "Kế hoạch đã lưu, nhưng chưa lưu được dự trù: " + m); });
    });

    /* ---------------- gắn vào popup ---------------- */
    function bocHam(ten, truoc, sau) {
        var f = w[ten]; if (typeof f !== "function" || f.__khdt) return;
        var g = function () { if (truoc && truoc.apply(this, arguments) === false) return; var r = f.apply(this, arguments); if (sau) sau.apply(this, arguments); return r; };
        g.__khdt = 1; w[ten] = g;
    }
    function gan() {
        if (!$("#boxDuTru").length) return;
        dungThe(); theNhanLuc(); veDsCp(); veHd();
        var lbl = document.getElementById("lblTongKeHoach");
        if (lbl && w.MutationObserver && !lbl.__khhd) { lbl.__khhd = 1; new MutationObserver(veHdPct).observe(lbl, { childList: true, characterData: true, subtree: true }); }
        // sửa dòng: dòng dự trù → về ô dự trù; dòng khác → hiện form dòng cũ (ẩn lại khi lưu / huỷ)
        bocHam("editDetailRow", function (i) {
            var it = ds()[i];
            if (it && it.__dt) {
                var $th = $("#khdtThan tr[data-cv='" + it.__dt + "']");
                if ($th[0] && $th[0].scrollIntoView) { $("#boxDuTru")[0].scrollIntoView({ behavior: "smooth", block: "start" }); $th[0].scrollIntoView({ block: "nearest" }); }
                $th.addClass("nhay"); setTimeout(function () { $th.removeClass("nhay"); }, 1600);
                bao(true, "Dòng này lấy từ dự trù công việc — sửa khối lượng / số người / đơn giá ở bảng dự trù.");
                var gr = $("#gridChiTiet").data("kendoGrid"); if (gr) gr.clearSelection();
                return false;
            }
            $("#boxNhapDongKeHoach").removeClass("d-none");
        });
        bocHam("cancelEditDetail", null, function () { $("#boxNhapDongKeHoach").addClass("d-none"); });
        bocHam("addOrUpdateDetail", null, function () { if (parseInt($("#editDetailIndex").val(), 10) < 0) $("#boxNhapDongKeHoach").addClass("d-none"); });
        bocHam("deleteDetailRow", function (i) {
            var it = ds()[i]; if (!it || !it.__dt || !S) return;
            var c = it.__dt;
            Object.keys(S.o).forEach(function (kk) { if (S.o[kk].cv === c) delete S.o[kk]; });
            S.doi = true; veLuoi();
        });
        bocHam("submitForm", function () {
            if (S) dongBo();
            var thieu = ds().filter(function (it) { return !it.NhomViecId; });
            if (thieu.length) { bao(false, thieu.length + " dòng kế hoạch chưa có nhóm việc (" + thieu.slice(0, 3).map(function (x) { return x.NoiDungChi; }).join(", ") + ") — chờ danh mục nhóm việc nạp xong rồi bấm Lưu lại."); return false; }
        });
        $("#DuAnId").off("change.khdt").on("change.khdt", function () { setTimeout(function () { if (S && S.da !== duAnId()) S = null; nap(); }, 0); });
        var lan = 0, cho = function () {
            // chờ liên kết công việc của dòng (sb-kh-congviec) nạp xong để nhận đúng dòng dự trù
            if (++lan < 20 && w.SBKhCongViec && w.SBKhCongViec.dm && !w.SBKhCongViec.dm().length && duAnId()) return setTimeout(cho, 250);
            nap();
        };
        setTimeout(cho, 350);
    }

    /* ================= POPUP XEM (chỉ đọc) — Views/DuAn/KeHoachChiPhi/PopupView.cshtml (07/12/2026) =================
       Chủ dự án: «sửa lại kehoachchiphi/Popupview giống mô tả của kehoachchiphi/PopupDetail» → cùng bố cục & nguồn số với popup Lập / Sửa:
       dự trù công việc (1 dòng / công việc) · người dự kiến · hợp đồng + % giá trị HĐ · tiến độ & đánh giá (chấm công) · chi phí thực tế một nguồn.
       Dùng lại tienDo / veHd / kpi (cùng id: #DuAnId ẩn, #lblTongKeHoach, #khTongPhu, #khHopDong, #khKpi*, #boxBangTinhTienDo). */
    var NGUON_TEN = { TUCHI: "Chi trực tiếp", PHIEUCHI: "Phiếu chi", DNTT: "Đề nghị thanh toán", CONGTAC: "Tạm ứng công tác", GHINHAN: "Ghi nhận theo kế hoạch",
        THOIVU: "Tiền công thời vụ", THUCHIEN: "Giải ngân 360", DINHKY: "Chi phí định kỳ", TAISAN: "Thiết bị giao dự án", XE: "Xe giao dự án" };
    /* 07/12/2026: chi phí thực tế theo nguồn — sản lượng chấm công / nội suy từ lương / chi khác (sb-nhomchi.js) — popup Sửa (#khNhomChi) */
    function veNhomChi(da) {
        var $n = $("#khNhomChi"); if (!$n.length || !w.SBNhomChi || !da) return;
        if ($n.data("ncDa") === da) return;
        $n.data("ncDa", da); w.SBNhomChi.ct($n, da, {});
    }
    function veCpTt() {
        var $c = $("#khxThucTe"); if (!$c.length) return;
        var cpt = TD && TD.d && TD.d.ChiPhi, kh = so($("#khxTongKH").attr("data-so"));
        if (!cpt) { $c.html("<div class='khdt-rong'>Chưa lấy được chi phí thực tế.</div>"); return; }
        var a = cpt.Nguon || [], con = kh - so(cpt.DaChi), pct = kh > 0 ? so(cpt.DaChi) / kh * 100 : null;
        $("#khxDaChi").text(tien(cpt.DaChi) + " đ");
        $("#khxConLai").text((con < 0 ? "Vượt " : "Còn lại ") + tien(Math.abs(con)) + " đ" + (pct != null ? " · đã dùng " + fmt(pct, 1) + "%" : ""))
            .toggleClass("text-danger font-weight-bold", con < 0).toggleClass("text-muted", con >= 0);
        // 07/12: tách theo nguồn (sản lượng chấm công / nội suy từ lương / chi khác) — bảng nguồn + theo tháng trong sb-nhomchi.js
        if (w.SBNhomChi && duAnId()) { if ($c.data("ncDa") !== duAnId()) { $c.data("ncDa", duAnId()); w.SBNhomChi.ct($c, duAnId(), {}); } return; }
        $c.html(a.length ? "<div class='khtd-cuon'><table class='khdt-ss khtd-bang'><thead><tr><th>Nguồn chi</th><th class='text-right'>Số khoản</th><th class='text-right'>Đã chi</th><th class='text-right'>Dự kiến<br><small>chưa chi / tạm tính</small></th><th style='min-width:140px'>Tỷ trọng</th></tr></thead><tbody>" +
            a.map(function (x) {
                var p = so(cpt.DaChi) > 0 ? so(x.DaChi) / so(cpt.DaChi) * 100 : 0;
                return "<tr><td><b>" + E(NGUON_TEN[x.Nguon] || x.Nguon) + "</b></td><td class='text-right'>" + fmt(x.SoKhoan, 0) + "</td><td class='text-right'>" + (so(x.DaChi) ? "<b>" + tien(x.DaChi) + "</b>" : "—") + "</td>" +
                    "<td class='text-right'>" + (so(x.DuKien) ? tien(x.DuKien) : "—") + "</td><td><div class='khtd-thanh'><i class='chi' style='width:" + Math.min(100, p) + "%'></i></div><small class='text-muted'>" + fmt(p, 1) + "%</small></td></tr>";
            }).join("") +
            "</tbody><tfoot><tr><th colspan='2'>Tổng</th><td class='text-right'><b>" + tien(cpt.DaChi) + "</b></td><td class='text-right'>" + (so(cpt.DuKien) ? tien(cpt.DuKien) : "—") + "</td><td></td></tr></tfoot></table></div>"
            : "<div class='khdt-rong'><i class='fas fa-receipt fa-2x d-block mb-2' aria-hidden='true'></i>Dự án chưa phát sinh khoản chi thực tế.</div>");
    }
    function xem() {
        var $r = $("#khxDuTru"), da = duAnId(); if (!$r.length || !da) return;
        S = null; TD = null;
        $r.html("<div class='khdt-rong'><i class='fas fa-spinner fa-spin fa-2x d-block mb-2' aria-hidden='true'></i>Đang tải dự trù công việc…</div>");
        tienDo(true);
        goi("khcp-dutru-ds", { DuAnId: da }).then(function (d) {
            if (duAnId() !== da) return;
            d = d || {};
            var dm = {}, tt = {}, o2 = {}, thu = [];
            (d.DanhMuc || []).forEach(function (c) { dm[lo(c.CongViecId)] = c; });
            (d.ThucTe || []).forEach(function (t) {
                var c = lo(t.CongViecId), a = tt[c] = tt[c] || { kl: 0, tg: 0, tien: 0, ng: {} };
                a.kl += so(t.KLuong); a.tg += so(t.TGian); a.tien += so(t.ThanhTien); if (t.NhanSuId) a.ng[lo(t.NhanSuId)] = 1;
            });
            (d.O || []).forEach(function (x) {
                var c = lo(x.CongViecId), r = o2[c];
                if (!r) { r = o2[c] = { kl: 0, sn: null, dg: null, tt: 0, gc: "", n: 0 }; thu.push(c); }
                r.kl += so(x.KhoiLuong); r.tt += so(x.ThanhTien);
                if (!x.NhanSuId) { r.dg = x.DonGia; r.sn = x.SoNguoi || r.sn; r.gc = x.GhiChu || r.gc; } else r.n++;
            });
            var dk = d.NguoiDuKien || [], tong = 0, nc = 0, cp = 0, cong = 0, daTien = 0, h = [];
            thu.forEach(function (c) {
                var cv = dm[c] || { TenGoi: "(công việc đã xoá khỏi danh mục)", Ma: "" }, x = o2[c], t = tt[c], laCp = cv.Cach === "CHIPHI";
                if (x.sn == null && x.n) x.sn = x.n;
                var nd = soNgay(x, cv), da1 = t ? (cv.Nhap === "GIO" ? t.tg : t.kl) : 0, pct = x.kl > 0 && da1 ? Math.round(da1 / x.kl * 100) : null;
                tong += x.tt; if (laCp) cp += x.tt; else nc += x.tt; if (nd) cong += nd.cong; if (t) daTien += t.tien;
                h.push("<tr><th class='khdt-ng'><span class='ten'>" + E(cv.TenGoi) + "</span><small>" + E(cv.Ma || "") + (laCp ? " · chi phí" : cv.DonVi ? " · " + fmt(cv.DonVi) + " " + E(cv.DVT || "") + "/ngày/người" : "") + "</small>" +
                    (x.gc ? "<small class='d-block text-muted' title='" + E(x.gc) + "'>" + E(String(x.gc).length > 90 ? String(x.gc).slice(0, 90) + "…" : x.gc) + "</small>" : "") + "</th>" +
                    "<td>" + E(donVi(cv)) + "</td><td class='text-right'>" + (x.kl ? fmt(x.kl) : "—") + "</td>" +
                    "<td class='text-right'>" + (laCp ? "—" : x.sn ? fmt(x.sn, 0) : "—") + "</td>" +
                    "<td class='text-right'>" + (nd ? (nd.ngay != null ? "<b>" + fmt(Math.ceil(nd.ngay * 10) / 10, 1) + "</b> ngày" : "") + "<small class='d-block text-muted'>" + fmt(nd.cong, 1) + " công</small>" : "<small class='text-muted'>—</small>") + "</td>" +
                    "<td class='text-right'>" + (x.dg != null ? tien(x.dg) : "<small class='text-muted'>mức chung</small>") + "</td>" +
                    "<td class='text-right khdt-tt'><b>" + tien(x.tt) + "</b></td>" +
                    "<td class='text-right'>" + (t ? fmt(da1) + " " + (pct != null ? "<span class='khdt-pct " + (pct > 100 ? "vuot" : pct >= 80 ? "gan" : "") + "'>" + pct + "%</span>" : "") +
                        "<small class='d-block text-muted'>" + tien(t.tien) + " đ · " + Object.keys(t.ng).length + " người</small>" : "<small class='text-muted'>chưa chấm</small>") + "</td></tr>");
            });
            var tom = "<div class='khdt-tom'><div class='khdt-o'><span>Dự trù kinh phí</span><b>" + tien(tong) + " đ</b><small>" + (d.LanCuoi && d.LanCuoi.NgaySua ? "lưu " + E(d.LanCuoi.NgaySua) : thu.length + " công việc") + "</small></div>" +
                "<div class='khdt-o'><span>Tiền công</span><b>" + tien(nc) + " đ</b><small>" + (cong ? fmt(cong, 1) + " công" : "theo khối lượng × mức công") + "</small></div>" +
                "<div class='khdt-o'><span>Chi phí khác</span><b>" + tien(cp) + " đ</b><small>vật tư, thuê ngoài, công tác…</small></div>" +
                "<div class='khdt-o'><span>Đã thực hiện</span><b>" + tien(daTien) + " đ</b><small>" + (tong > 0 ? Math.round(daTien / tong * 100) + "% dự trù" : "theo chấm công") + "</small></div></div>";
            var bang = thu.length ? "<div class='khdt-cuon'><table class='khdt-bang khdt-dong khdt-xem'><thead><tr><th class='khdt-ng'>Công việc <small>" + thu.length + " việc</small></th>" +
                "<th>ĐVT</th><th class='text-right'>Khối lượng</th><th class='text-right'>Số người<br><small>dự kiến</small></th><th class='text-right'>Số ngày<br><small>≈ / số công</small></th>" +
                "<th class='text-right'>Đơn giá</th><th class='text-right'>Thành tiền</th><th class='text-right'>Đã thực hiện<br><small>chấm công</small></th></tr></thead><tbody>" + h.join("") +
                "</tbody><tfoot><tr><th class='khdt-ng'>Tổng</th><td></td><td></td><td class='text-right'>" + (dk.length ? dk.length + " người<small class='d-block text-muted'>dự kiến</small>" : "") + "</td>" +
                "<td class='text-right'>" + (cong ? fmt(cong, 1) + " công" : "") + "</td><td></td><td class='text-right khdt-tong'><b>" + tien(tong) + "</b></td><td class='text-right'>" + tien(daTien) + "</td></tr></tfoot></table></div>"
                : "<div class='khdt-rong'><i class='fas fa-th fa-2x d-block mb-2' aria-hidden='true'></i>Kế hoạch chưa có dự trù công việc — các dòng chi phí xem ở «Dòng kế hoạch chi phí» bên dưới.</div>";
            var nguoi = "<div class='khdk'><div class='khdk-dau'><b><i class='fas fa-user-friends mr-1' aria-hidden='true'></i>Người lao động dự kiến tham gia <span class='khdt-dg'>" + dk.length + "</span></b></div>" +
                (dk.length ? "<div class='khdk-ds'>" + dk.map(function (n) { return "<span class='khdk-chip" + (n.CoTrongDuAn ? " trong" : "") + "' title='" + (n.CoTrongDuAn ? "Đã vào dự án" : "Chưa vào dự án") + "'>" + E(n.HoTen) + (n.MaNhanSu ? " <small>" + E(n.MaNhanSu) + "</small>" : "") + "</span>"; }).join("") + "</div>"
                    : "<div class='text-muted small py-1'>Chưa có người dự kiến.</div>") + "</div>";
            $r.html(tom + bang + nguoi);
            $("#khxSoCv").text(thu.length);
            kpi(tong, dk.length, cong);
        }, function (m) { $r.html("<div class='khdt-rong text-danger'><i class='fas fa-exclamation-triangle fa-2x d-block mb-2' aria-hidden='true'></i>" + E(m) + "</div>"); });
    }

    /* ================= SO VỚI KẾ HOẠCH (Nhập nhanh sản lượng) ================= */
    /* $cho (07/12, chủ dự án «Nút So với kế hoạch cũng nhúng luôn»): khung chứa của màn gọi → vẽ NHÚNG vào đó (đầu: tiêu đề + ✕ .khdt-ssn-dong,
       người gọi tự đóng); không có → hộp nổi như cũ. */
    function soSanh(da, ten, $cho) {
        if (!da) return bao(false, "Chọn dự án trước.");
        var tai_ = "<div class='khdt-rong'><i class='fas fa-spinner fa-spin fa-2x d-block mb-2' aria-hidden='true'></i>Đang tải…</div>", $n;
        if ($cho && $cho.length) {
            $n = $cho.html("<div class='khdt-ssn-dau'><b><i class='fas fa-balance-scale mr-1' aria-hidden='true'></i>So với kế hoạch — " + E(ten || "Dự án") + "</b>" +
                "<button type='button' class='khdt-ssn-dong' title='Đóng (Esc)' aria-label='Đóng'>✕</button></div><div class='khdt-hop-than khdt-ssn-than'>" + tai_ + "</div>");
        } else { $n = khung("So với kế hoạch — " + (ten || "Dự án"), tai_); $n.find(".khdt-hop").addClass("rong"); }
        goi("khcp-dutru-sosanh", { DuAnId: da }).then(function (r) {
            r = r || {};
            var a = r.O || [], cv = {}, ng = {}, ngTen = {};
            a.forEach(function (x) {
                var c = lo(x.CongViecId); cv[c] = cv[c] || { Ma: x.Ma, TenGoi: x.TenGoi, DVT: x.Nhap === "GIO" ? "giờ" : (x.DVT || "đv"), klKH: 0, klTT: 0, tKH: 0, tTT: 0, dong: [] };
                var v = cv[c]; v.klKH += so(x.KlKH); v.klTT += so(x.KlTT); v.tKH += so(x.TienKH); v.tTT += so(x.TienTT); v.dong.push(x);
                var nk = lo(x.NhanSuId); ng[nk] = ng[nk] || { kh: 0, tt: 0 }; ng[nk].kh += so(x.TienKH); ng[nk].tt += so(x.TienTT); ngTen[nk] = x.HoTen || "Chung — chưa xác định người";
            });
            var pct = function (t, kh) { return kh > 0 ? Math.round(t / kh * 100) : null; };
            var the = function (p) { return p == null ? "" : "<span class='khdt-pct " + (p > 100 ? "vuot" : p >= 80 ? "gan" : "") + "'>" + p + "%</span>"; };
            var danh = function (x) {
                var kl = so(x.KlKH), t = so(x.KlTT), tk = so(x.TienKH), tt = so(x.TienTT);
                if (!kl && !tk) return "<span class='khdt-dg ngoai'>Ngoài dự trù</span>";
                if (!t && !tt) return "<span class='khdt-dg'>Chưa chấm</span>";
                if (tk && tt > tk * 1.0001) return "<span class='khdt-dg vuot'>Vượt tiền dự trù</span>";
                if (kl && t >= kl) return "<span class='khdt-dg dat'>Đạt khối lượng</span>";
                if (kl && tk && tt / tk > t / kl + 0.1) return "<span class='khdt-dg gan'>Chi nhanh hơn KL</span>";
                return "<span class='khdt-dg'>Đang làm</span>";
            };
            var kh = r.KeHoach || {}, h = [];
            h.push("<div class='khdt-tom'>" +
                "<div class='khdt-o'><span>Dự trù (người × việc)</span><b>" + tien(r.TongKH) + " đ</b><small>" + (r.SoO || 0) + " ô" + (kh.TongChiPhiKeHoach ? " · kế hoạch " + trieu(kh.TongChiPhiKeHoach) : "") + "</small></div>" +
                "<div class='khdt-o'><span>Đã chấm công</span><b>" + tien(r.TongTT) + " đ</b><small>" + (so(r.TongKH) ? pct(so(r.TongTT), so(r.TongKH)) + "% dự trù" : "lũy kế dự án") + "</small></div>" +
                "<div class='khdt-o'><span>Còn lại theo dự trù</span><b>" + tien(so(r.TongKH) - so(r.TongTT)) + " đ</b><small>" + (so(r.TongTT) > so(r.TongKH) && so(r.TongKH) ? "<span class='text-danger'>đã vượt</span>" : "dự trù − đã chấm") + "</small></div></div>");
            if (!r.SoO) h.push("<div class='khdt-canh'>Dự án chưa có dự trù theo người × công việc. Lập ở «Kế hoạch chi phí dự án» → thẻ «Dự trù công việc &amp; kinh phí».</div>");
            h.push("<div class='khdt-cuon'><table class='khdt-ss'><thead><tr><th>Công việc / người lao động</th><th class='text-right'>KL dự trù</th><th class='text-right'>KL đã chấm</th><th>Tiến độ KL</th>" +
                "<th class='text-right'>Tiền dự trù</th><th class='text-right'>Tiền đã chấm</th><th>% tiền</th><th>Đánh giá</th></tr></thead><tbody>");
            Object.keys(cv).forEach(function (c) {
                var v = cv[c];
                h.push("<tr class='nhom' data-mo='" + c + "'><td><i class='fas fa-chevron-down mr-1' aria-hidden='true'></i><b>" + E(v.TenGoi) + "</b> <small class='text-muted'>" + E(v.Ma || "") + " · " + E(v.DVT) + "</small></td>" +
                    "<td class='text-right'>" + (v.klKH ? fmt(v.klKH) : "—") + "</td><td class='text-right'>" + (v.klTT ? fmt(v.klTT) : "—") + "</td><td>" + the(pct(v.klTT, v.klKH)) + "</td>" +
                    "<td class='text-right'>" + (v.tKH ? tien(v.tKH) : "—") + "</td><td class='text-right'>" + (v.tTT ? tien(v.tTT) : "—") + "</td><td>" + the(pct(v.tTT, v.tKH)) + "</td>" +
                    "<td>" + danh({ KlKH: v.klKH, KlTT: v.klTT, TienKH: v.tKH, TienTT: v.tTT }) + "</td></tr>");
                v.dong.forEach(function (x) {
                    h.push("<tr class='con' data-cua='" + c + "'><td><span class='ml-3'>" + E(x.HoTen || "Chung — chưa xác định người") + "</span>" + (x.DenNgay ? " <small class='text-muted'>chấm đến " + E(x.DenNgay.split("-").reverse().join("/")) + "</small>" : "") + "</td>" +
                        "<td class='text-right'>" + (x.KlKH ? fmt(x.KlKH) : "—") + "</td><td class='text-right'>" + (x.KlTT ? fmt(x.KlTT) : "—") + "</td><td>" + the(pct(so(x.KlTT), so(x.KlKH))) + "</td>" +
                        "<td class='text-right'>" + (x.TienKH ? tien(x.TienKH) : "—") + "</td><td class='text-right'>" + (x.TienTT ? tien(x.TienTT) : "—") + "</td><td>" + the(pct(so(x.TienTT), so(x.TienKH))) + "</td><td>" + danh(x) + "</td></tr>");
                });
            });
            if (!a.length) h.push("<tr><td colspan='8' class='text-center text-muted py-4'>Chưa có dự trù và chưa chấm công.</td></tr>");
            h.push("</tbody></table></div>");
            h.push("<div class='khdt-chan'><button type='button' class='btn btn-light border' id='khdtSsCp'><i class='fas fa-coins mr-1' aria-hidden='true'></i>Theo chi phí kế hoạch (cả chi phí khác)</button>" +
                "<small class='text-muted ml-auto'>Khối lượng việc tính giờ (không định mức) = số giờ. Đã chấm = lũy kế mọi ngày của dự án.</small></div>");
            $n.find(".khdt-hop-than").html(h.join(""));
            $n.off("click.khss");   // khung nhúng dùng lại (quay lại từ «Theo chi phí kế hoạch») → không gắn trùng
            $n.on("click.khss", "[data-mo]", function () { var c = this.getAttribute("data-mo"), $c = $n.find("tr[data-cua='" + c + "']"), mo = !$c.first().is(":visible"); $c.toggle(mo); $(this).find("i").toggleClass("fa-chevron-down", mo).toggleClass("fa-chevron-right", !mo); });
            $n.on("click.khss", "#khdtSsCp", function () {
                (w.SBKhcp ? $.Deferred().resolve().promise() : $.ajax({ url: "/js/sb-khcp.js?v=1212gn", dataType: "script", cache: true }))
                    .then(function () {
                        if (!w.SBKhcp) return;
                        // nhúng (07/12): vẽ vào cùng khung, nút ← quay lại so sánh dự trù, ✕ đóng như khung so sánh (người gọi bắt .khdt-ssn-dong)
                        if ($cho && $cho.length) w.SBKhcp.moDuAn(da, ten || "Dự án", { tab: "cv", $cho: $cho, lopDong: "khdt-ssn-dong", quayLai: function () { soSanh(da, ten, $cho); } });
                        else w.SBKhcp.moDuAn(da, ten || "Dự án", { tab: "cv" });
                    });
            });
        }, function (m) { $n.find(".khdt-hop-than").html("<div class='khdt-rong text-danger'>" + E(m) + "</div>"); });
    }

    w.SBKhDuTru = { gan: gan, xem: xem, tienDo: tienDo, nap: function () { if (S) S.daNap = false; nap(); }, soSanh: soSanh, trangThai: function () { return S; } };
    $(function () { gan(); });
})(jQuery, window);
