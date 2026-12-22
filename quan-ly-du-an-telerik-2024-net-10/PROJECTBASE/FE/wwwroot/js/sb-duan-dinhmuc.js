/* sb-duan-dinhmuc.js (12/12/2026) — ĐỊNH MỨC CHI PHÍ DỰ ÁN 2 TẦNG + DỰ TRÙ TRIỂN KHAI (mở rộng khoán ngầm; sp_DUAN_DINHMUC,
   DOCUMENTS/DuAn/duan_dinhmuc_chiphi_2tang_12-12.sql). MỘT chức năng, MỘT nguồn dữ liệu dùng ở:
     · màn Kế toán «Định mức chi phí dự án» (/KeToan/DinhMucChiPhi) — SBDinhMuc.mau(el): loại dự án (thêm / đổi tên / ngừng),
       % chi phí chuẩn, dự phòng thuế chuẩn, nhóm công việc mặc định (danh mục Công việc), lịch sử cũ → mới;
     · popup Thêm / Cập nhật dự án (tab Giá trị hợp đồng) và popup Kế hoạch chi phí — SBDinhMuc.duTru(el, duAnId):
       mỗi hạng mục HĐ chọn loại → V_i, % loại (chỉ đọc, «Tùy chỉnh: x% - Chuẩn: y%»), C_DT,i = V_i × (1 − thuế) × % loại,
       công việc con của loại = công việc ở bảng «Dự trù công việc» của Kế hoạch chi phí (tự ra tiền khối lượng × đơn giá); tổng công việc con
       vượt tiền của loại thì CẢNH BÁO (đặc tả hoàn chỉnh 12/12 — không chặn lưu), tổng C_DT = ngân sách khoán.
       Người có quyền Sửa «Kế toán · Định mức chi phí dự án» sửa % / thuế / loại đặc thù của hợp đồng ngay tại khối này.
   Công việc của loại lưu THEO TỪNG DỰ ÁN (DUAN_KHOAN_LOAI_CV; bộ chuẩn chỉ là mẫu ban đầu) — thêm / bỏ ở khối dự trù, chọn loại ở bảng Dự trù công việc (lệnh HD_CV).
   Sự kiện: $(document).trigger("sb:dinhMucDoi", [duAnId, tongC]) sau mỗi lần lưu (kế hoạch chi phí nghe để cập nhật trần). */
(function ($, w) {
    "use strict";
    var API = "/ChiPhiDuAn/LaiLoApi/";
    function goi(ten, duAnId, ds) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false,
            data: JSON.stringify({ DuAnId: duAnId || null, DanhSach: ds ? JSON.stringify(ds) : null }) })
            .then(function (r) { return r && r.Success ? r.Result : $.Deferred().reject((r && r.Message) || "Lỗi máy chủ").promise(); },
                  function (x) { return $.Deferred().reject(x && x.status === 403 ? "Bạn chưa có quyền dùng chức năng này." : "Không kết nối được máy chủ.").promise(); });
    }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(x) { var n = Number(String(x == null ? "" : x).replace(/\./g, "").replace(",", ".")); return isFinite(n) ? n : 0; }
    function tien(x) { return x == null ? "—" : Math.round(Number(x) || 0).toLocaleString("vi-VN"); }
    function pt(x) { return x == null ? "chưa có" : (Number(x).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + "%"); }
    function bao(t, loi) { if (w.sbToast) w.sbToast(t, loi ? "error" : "success"); else if (loi) alert(t); }
    function ds(x) { return $.isArray(x) ? x : []; }
    function lichSu(ls) {
        ls = ds(ls); if (!ls.length) return "<div class='dm-trong'>Chưa có thay đổi.</div>";
        return "<table class='dm-bang dm-ls'><thead><tr><th>Lúc</th><th>Người</th><th>Mục</th><th>Cũ</th><th>Mới</th><th>Lý do</th></tr></thead><tbody>" +
            ls.map(function (s) { return "<tr><td>" + E(s.Ngay) + "</td><td>" + E(s.Nguoi) + "</td><td>" + E(String(s.Khoa || "").replace(/^(MAU|LOAI|HM|PHANBO):/, "")) +
                "</td><td>" + E(s.Cu == null ? "—" : s.Cu) + "</td><td>" + E(s.Moi == null ? "—" : s.Moi) + "</td><td>" + E(s.LyDo || "") + "</td></tr>"; }).join("") + "</tbody></table>";
    }
    /* bộ chọn công việc (ô tìm + danh sách tick) */
    function chonCv(tatCa, daChon) {
        var set = {}; ds(daChon).forEach(function (c) { set[String(c.Id).toLowerCase()] = 1; });
        return "<div class='dm-cv'><input type='search' class='form-control dm-cv-tim' placeholder='Tìm công việc…'><div class='dm-cv-ds'>" +
            ds(tatCa).map(function (c) { var id = String(c.Id).toLowerCase();
                return "<label data-ten='" + E((c.TenGoi || "") + " " + (c.Ma || "")).toLowerCase() + "'><input type='checkbox' value='" + id + "'" + (set[id] ? " checked" : "") + "> " + E(c.TenGoi) + "</label>"; }).join("") +
            "</div></div>";
    }
    $(document).on("input", ".dm-cv-tim", function () {
        var q = $(this).val().toLowerCase().trim(), bd = w.sbBoDau || function (s) { return s; };
        $(this).siblings(".dm-cv-ds").children("label").each(function () { $(this).toggle(!q || bd($(this).data("ten") + "").indexOf(bd(q)) >= 0); });
    });

    /* ================= TẦNG 1 — màn Kế toán ================= */
    function mau(el) {
        var $r = $(el).addClass("sb-dinhmuc"), D = null;
        function ve() {
            var sua = !!D.CoSua;
            $r.html("<div class='dm-dau'><div><b>Bộ định mức chuẩn công ty</b><small>Áp dụng khi tạo hợp đồng mới — hợp đồng đã có giữ tỷ lệ riêng, sửa ở từng dự án.</small></div>" +
                "<label class='dm-thue'>Dự phòng thuế chuẩn <input type='number' class='form-control dm-thue-o' min='0' max='99' step='0.5' value='" + E(D.DuPhongThue) + "'" + (sua ? "" : " disabled") + "> %</label>" +
                (sua ? "<button type='button' class='btn btn-light dm-them'><i class='fa fa-plus'></i> Loại dự án</button><button type='button' class='btn btn-primary dm-luu'><i class='fa fa-save'></i> Lưu</button>" : "<span class='dm-chidoc'>Chỉ xem</span>") +
                "</div><table class='dm-bang dm-mau'><thead><tr><th>Mã</th><th>Loại dự án</th><th>Tỷ lệ chi phí</th><th>Nhóm công việc</th><th>Hợp đồng dùng</th><th>Đang dùng</th></tr></thead><tbody>" +
                ds(D.Loai).map(function (l) { return dong(l, sua); }).join("") + "</tbody></table>" +
                "<details class='dm-lsbox'><summary>Lịch sử thay đổi</summary>" + lichSu(D.LichSu) + "</details>");
        }
        function dong(l, sua) {
            var moi = !l.LoaiDuAnId;
            return "<tr data-id='" + E(l.LoaiDuAnId || "") + "'><td>" + (moi ? "<input class='form-control dm-ma' maxlength='50' placeholder='Mã'>" : E(l.Ma)) +
                "</td><td><input class='form-control dm-ten' maxlength='200' value='" + E(l.TenGoi || "") + "'" + (sua ? "" : " disabled") + "></td>" +
                "<td><input type='number' class='form-control dm-tl' min='0' max='100' step='0.5' value='" + (l.TyLe == null ? "" : E(l.TyLe)) + "' placeholder='chưa có'" + (sua ? "" : " disabled") + "></td>" +
                "<td><button type='button' class='btn btn-light dm-cvnut'>" + ds(l.CongViec).length + " công việc</button><div class='dm-cvbox' hidden>" + chonCv(D.CongViecDs, l.CongViec) + "</div></td>" +
                "<td class='dm-so'>" + (l.SoHopDong || 0) + "</td><td><input type='checkbox' class='dm-dung'" + (l.IsActived !== false ? " checked" : "") + (sua ? "" : " disabled") + "></td></tr>";
        }
        function nap() { $r.html("<div class='dm-trong'>Đang tải…</div>"); goi("dinhmuc-mau-kt").then(function (d) { D = d || {}; ve(); }, function (m) { $r.html("<div class='dm-trong'>" + E(m) + "</div>"); }); }
        $r.on("click", ".dm-them", function () { $r.find(".dm-mau tbody").append(dong({ IsActived: true, CongViec: [] }, true)); $r.find(".dm-mau tbody tr:last .dm-ma").focus(); });
        $r.on("click", ".dm-cvnut", function () { var b = $(this).next(); b.prop("hidden", !b.prop("hidden")); });
        $r.on("change", ".dm-cvbox input[type=checkbox]", function () { var b = $(this).closest(".dm-cvbox"); b.prev().text(b.find("input:checked").length + " công việc"); });
        $r.on("click", ".dm-luu", function () {
            var ly = w.prompt ? w.prompt("Lý do thay đổi (ghi vào lịch sử):", "") : "";
            if (ly === null) return;
            var loai = $r.find(".dm-mau tbody tr").map(function () {
                var $t = $(this), v = $t.find(".dm-tl").val(), o = { LoaiDuAnId: $t.data("id") || null, TenGoi: $t.find(".dm-ten").val(), TyLe: v === "" ? null : so(v), IsActived: $t.find(".dm-dung").is(":checked") };
                if (!o.LoaiDuAnId) o.Ma = $t.find(".dm-ma").val();
                if ($t.find(".dm-cvbox").data("dung") !== false) o.CongViec = $t.find(".dm-cvbox input:checked").map(function () { return this.value; }).get();
                return o;
            }).get().filter(function (o) { return o.LoaiDuAnId || o.Ma || o.TenGoi; });
            var $b = $(this).prop("disabled", true);
            goi("dinhmuc-mau-luu", null, { DuPhongThue: so($r.find(".dm-thue-o").val()), Loai: loai, LyDo: ly })
                .then(function (d) { D = d; ve(); bao("Đã lưu bộ định mức chuẩn."); }, function (m) { $b.prop("disabled", false); bao(m, true); });
        });
        nap();
        return { napLai: nap };
    }

    /* ================= TẦNG 2 + DỰ TRÙ TRIỂN KHAI — popup dự án / kế hoạch chi phí ================= */
    function duTru(el, duAnId, opt) {
        opt = opt || {};
        var $r = $(el).addClass("sb-dinhmuc"), D = null,
            T = { o: {}, e: {}, dm: null, tg: {} };   // o: dòng dự trù chung đã lưu theo công việc · e: đang sửa chưa lưu · dm: danh mục công việc (cách tính, ĐVT)
        if (!duAnId) { $r.html("<div class='dm-trong'>Lưu dự án trước để lập dự trù triển khai.</div>"); return {}; }
        function nhanTl(l) {
            if (!l) return "";
            if (l.DacThu) return "<span class='dm-nhan dm-tuychinh'>Đặc thù: " + pt(l.TyLe) + "</span>";
            return l.TuyChinh ? "<span class='dm-nhan dm-tuychinh'>Tùy chỉnh: " + pt(l.TyLe) + " - Chuẩn: " + pt(l.TyLeChuan) + "</span>" : "<span class='dm-nhan'>" + pt(l.TyLe) + "</span>";
        }
        function ve() {
            var L = {}; ds(D.Loai).forEach(function (l) { L[String(l.Id).toLowerCase()] = l; });
            var hm = ds(D.HangMuc), gt = Number(D.GiaTriHD) || 0, tongV = Number(D.TongV) || 0;
            var canh = !hm.length ? "<div class='dm-canh'>Hợp đồng chưa có hạng mục — nhập ở tab «Giá trị hợp đồng» rồi chọn loại dự án cho từng hạng mục.</div>"
                : (gt > 0 && tongV > gt + 1 ? "<div class='dm-canh dm-loi'>Tổng giá trị hạng mục " + tien(tongV) + " vượt giá trị hợp đồng " + tien(gt) + ".</div>"
                : (gt > 0 && tongV < gt - 1 ? "<div class='dm-canh'>Tổng hạng mục " + tien(tongV) + " nhỏ hơn giá trị hợp đồng " + tien(gt) + " (còn " + tien(gt - tongV) + " chưa phân tách).</div>" : ""));
            $r.html("<div class='dm-dau'><div><b>Dự trù triển khai theo định mức</b><small>Chi phí dự trù = giá trị hạng mục × (1 − dự phòng thuế " + pt(D.DuPhongThue) +
                ") × tỷ lệ loại dự án. Dự trù công việc ở Kế hoạch chi phí vượt số này sẽ được cảnh báo đỏ.</small></div>" +
                (D.CoSua ? "<button type='button' class='btn btn-light dm-hd-mo'><i class='fa fa-sliders-h'></i> Tỷ lệ hợp đồng</button>" : "") + "</div>" + canh +
                "<table class='dm-bang dm-hm'><thead><tr><th>Hạng mục hợp đồng</th><th>Loại dự án</th><th class='dm-so'>Giá trị V<sub>i</sub></th><th>Tỷ lệ</th><th class='dm-so'>Chi phí theo định mức</th></tr></thead><tbody>" +
                hm.map(function (h) {
                    var l = L[String(h.KhoanLoaiId || "").toLowerCase()];
                    var sel = "<select class='form-control dm-hm-loai'" + (D.CoPhanBo ? "" : " disabled") + "><option value=''>— chọn loại —</option>" +
                        ds(D.Loai).map(function (x) { return "<option value='" + E(x.Id) + "'" + (l && l.Id === x.Id ? " selected" : "") + ">" + E(x.TenLoai) + "</option>"; }).join("") + "</select>";
                    return "<tr data-hm='" + E(h.Id) + "'><td>" + E(h.NoiDung) + "<small>" + E(h.SoLuong) + " " + E(h.DVT) + "</small></td><td>" + sel + "</td><td class='dm-so'>" + tien(h.V) +
                        "</td><td>" + nhanTl(l) + "</td><td class='dm-so'><b>" + tien(h.C) + "</b></td></tr>";
                }).join("") +
                "</tbody><tfoot><tr><td colspan='2'>Tổng</td><td class='dm-so'>" + tien(D.TongV) + "</td><td></td><td class='dm-so'><b>" + tien(D.TongC) + "</b></td></tr></tfoot></table>" + veNhom() +
                "<div class='dm-hd' hidden></div><details class='dm-lsbox'><summary>Lịch sử định mức hợp đồng</summary>" + lichSu(D.LichSu) + "</details>");
            $(document).trigger("sb:dinhMucDoi", [duAnId, D.TongC, D]); setTimeout(giuThanh, 0);
        }
        /* loại → công việc con: tiền loại theo công thức; 13/12 chủ dự án: mỗi công việc nhập ước Khối lượng / Đơn giá → Thành tiền tự tính theo
           cách quy đổi khai ở danh mục Công việc (khcp-dutru-tinh), lưu chung bảng dự trù với Kế hoạch chi phí (khcp-dutru-luu, có lịch sử + phục hồi).
           Trong popup Kế hoạch chi phí (opt.khcp) chỉ xem — ở đó đã có lưới dự trù đầy đủ. */
        function suaDuoc() { return D.CoPhanBo && !opt.khcp && T.dm; }
        function soVn(x) { return x == null || x === "" || x === 0 ? "" : Number(x).toLocaleString("vi-VN", { maximumFractionDigits: 4 }); }
        function cvDm(id) { return T.dm ? T.dm[String(id).toLowerCase()] : null; }
        function dongCv(c, g, stt) {
            var id = String(c.CongViecId).toLowerCase(), x = T.e[id] || T.o[id] || {}, cv = cvDm(id) || {};
            var dv = cv.Nhap === "GIO" ? "giờ" : (cv.DVT || ""), khac = (Number(c.DuTru) || 0) - (Number((T.o[id] || {}).ThanhTien) || 0);
            var tt = T.e[id] ? (Number(T.e[id].ThanhTien) || 0) + khac : (Number(c.DuTru) || 0);
            var gm = cv.MucDuAn || cv.MucCongMin, ghi = T.e[id] && T.e[id].Thieu ? "<small class='dm-loi' title='Công việc chưa có mức công / đơn giá trong danh mục — nhập Đơn giá'>⚠ nhập đơn giá</small>"
                : (khac > 0.5 ? "<small>gồm " + tien(khac) + " dự trù theo người</small>" : "");
            if (tt > 0 && g && g.TranChi > 0) ghi += "<small class='dm-ptdong' title='Chiếm " + phanTram(tt / g.TranChi) + " định mức nhóm'>" + phanTram(tt / g.TranChi) + "</small>";
            var sua = suaDuoc();
            return "<tr data-cv='" + E(c.CongViecId) + "'" + (T.e[id] ? " class='dm-doi'" : "") + "><td class='dm-stt'>" + (stt || "") + "</td><td class='dm-cvten' title='" + E((cv.Ma ? cv.Ma + " · " : "") + c.TenGoi) + "'><div class='dm-ten-o'><span>" + E(c.TenGoi) + "</span>" +
                    (D.CoPhanBo ? "<button type='button' class='dm-cv-bo sbx-lenh' data-cv='" + E(c.CongViecId) + "' title='Bỏ khỏi nhóm' aria-label='Bỏ " + E(c.TenGoi) + " khỏi nhóm'><i class='fa fa-times'></i></button>" : "") + "</div></td>" +
                "<td class='dm-so" + (sua ? " dm-onhap" : "") + "'>" + (sua ? "<input type='text' inputmode='decimal' class='form-control dm-kl' value='" + E(soVn(x.KhoiLuong)) + "' placeholder='' aria-label='Khối lượng " + E(c.TenGoi) + "'>" : soVn(x.KhoiLuong) || "—") + "</td>" +
                "<td class='dm-dvt'>" + E(dv) + "</td>" +
                "<td class='dm-so" + (sua ? " dm-onhap" : "") + "'>" + (sua ? "<input type='text' inputmode='decimal' class='form-control dm-dg' value='" + E(soVn(x.DonGia)) + "' placeholder='" + (gm ? E(tien(gm)) : "") + "' aria-label='Đơn giá " + E(c.TenGoi) + "'>" : (x.DonGia != null ? tien(x.DonGia) : "—")) + "</td>" +
                "<td class='dm-so dm-tt'><b>" + (tt ? tien(tt) : "—") + "</b>" + ghi + "</td></tr>";
        }
        function dongThem(g) {   // dòng thêm công việc ngay trong lưới (như dòng trống cuối sheet)
            if (!D.CoPhanBo) return "";
            return "<tr class='dm-themdong'><td class='dm-stt'>＋</td><td colspan='4' class='dm-cv-them'><input type='text' class='form-control' list='dmCvDs' data-loai='" + E(g.Id) +
                "' placeholder='Thêm công việc — gõ tên / mã rồi Enter' aria-label='Thêm công việc vào " + E(g.TenLoai) + "'></td><td></td></tr>";
        }
        function tongLoai(g) {   // đã dự trù của loại khi có sửa chưa lưu = số máy chủ + chênh lệch các dòng đang sửa
            var da = Number(g.DaDuTru) || 0;
            ds(g.CongViec).forEach(function (c) { var id = String(c.CongViecId).toLowerCase(); if (T.e[id]) da += (Number(T.e[id].ThanhTien) || 0) - (Number((T.o[id] || {}).ThanhTien) || 0); });
            return da;
        }
        function phanTram(x) { return (Math.round(x * 1000) / 10).toLocaleString("vi-VN") + "%"; }
        function thanhPt(da, tran) {   // thanh % đã dùng định mức: ≤90% bình thường, 90–100% cảnh báo, >100% vượt
            if (!(tran > 0)) return "";
            var p = da / tran, cl = p > 1.0001 ? "dm-pt-vuot" : p >= 0.9 ? "dm-pt-gan" : "";
            return "<span class='dm-pt " + cl + "' title='Đã dự trù / định mức'><i style='width:" + Math.min(100, p * 100).toFixed(1) + "%'></i><em>" + phanTram(p) + "</em></span>";
        }
        function tongHop() {   // số đối chiếu toàn bộ: cập nhật ngay khi nhập
            var tran = 0, da = 0, vuot = 0;
            ds(D.Nhom).forEach(function (g) { var d = tongLoai(g); da += d; if (g.TranChi != null) { tran += Number(g.TranChi) || 0; if (d > g.TranChi + 0.5) vuot++; } });
            var con = tran - da;
            return "<div class='dm-th-o'><small>Tổng định mức</small><b>" + tien(tran) + "</b></div><div class='dm-th-o'><small>Đã dự trù</small><b>" + tien(da) + "</b></div>" +
                "<div class='dm-th-o" + (con < 0 ? " dm-loi" : "") + "'><small>" + (con < 0 ? "Vượt" : "Còn có thể dự trù") + "</small><b>" + tien(Math.abs(con)) + "</b></div>" +
                "<div class='dm-th-o dm-th-pt'><small>Đã dùng định mức" + (vuot ? " · <span class='dm-loi'>" + vuot + " nhóm vượt</span>" : "") + "</small>" + thanhPt(da, tran) + "</div>";
        }
        function dauLoai(g) {
            var da = tongLoai(g), con = g.TranChi == null ? null : g.TranChi - da;
            return "<b>" + E(g.TenLoai) + "</b><span title='" + E(tien(g.V) + " × (1 − " + pt(D.DuPhongThue) + ") × " + pt(g.TyLe) + " = " + tien(g.TranChi)) + "'>Định mức <b>" + tien(g.TranChi) + "</b></span><span>Đã dự trù <b>" + tien(da) + "</b></span><span class='" + (con != null && con < 0 ? "dm-loi" : "") + "'>Còn <b>" + tien(con) + "</b>" +
                (con != null && con < 0 ? " (vượt)" : "") + "</span>" + thanhPt(da, g.TranChi);
        }
        function veNhom() {
            var n = ds(D.Nhom); if (!n.length) return "";
            return "<div class='dm-nhom'><div class='dm-tonghop' aria-live='polite'>" + tongHop() + "</div>" + n.map(function (g) {
                return "<div class='dm-loai' data-loai='" + E(g.Id) + "'><div class='dm-loai-dau'>" + dauLoai(g) + "</div>" +
                    (ds(g.CongViec).length || D.CoPhanBo ? "<div class='dm-cvcuon'><table class='dm-bang dm-cvbang' data-sbx='1' data-no-pin='1' data-no-cards='1' data-no-min='1'><colgroup><col class='dm-c-stt'><col><col class='dm-c-kl'><col class='dm-c-dv'><col class='dm-c-dg'><col class='dm-c-tt'></colgroup><thead><tr><th class='dm-stt'></th><th>Công việc</th><th class='dm-so'>Khối lượng</th><th>ĐVT</th><th class='dm-so' title='Bỏ trống = theo mức công / đơn giá của danh mục Công việc'>Đơn giá</th><th class='dm-so'>Thành tiền</th>" +
                        "</tr></thead><tbody>" + ds(g.CongViec).map(function (c, i) { return dongCv(c, g, i + 1); }).join("") + dongThem(g) + "</tbody><tfoot><tr class='dm-tongnhom'><td class='dm-stt'></td><td colspan='4'>Tổng nhóm</td><td class='dm-so'><b>" + tien(tongLoai(g)) + "</b></td></tr></tfoot></table></div>"
                        : "<div class='dm-trong'>Nhóm chưa có công việc.</div>") +
                    "</div>";
            }).join("") + "<div class='dm-luuthanh'" + (Object.keys(T.e).length ? "" : " hidden") + "><span class='dm-luu-tt'></span><button type='button' class='btn btn-light dm-dt-huy'>Huỷ sửa</button>" +
                "<button type='button' class='btn btn-primary dm-dt-luu'><i class='fa fa-save'></i> Lưu dự trù</button></div>" + "<datalist id='dmCvDs'>" + ds(D.CongViecDs).map(function (c) { return "<option value='" + E(c.TenGoi) + "'>" + E(c.Ma || "") + "</option>"; }).join("") + "</datalist>" + (opt.khcp ? "" : "<div class='dm-nut'><a class='btn btn-light' href='/ChiPhiDuAn/IndexNew?duAnId=" + encodeURIComponent(duAnId) + "&lap=1' target='_blank' rel='noopener'><i class='fa fa-calculator'></i> Lập dự trù công việc ở Kế hoạch chi phí</a></div>") + "</div>";
        }
        function veHd() {
            var $h = $r.find(".dm-hd");
            $h.html("<div class='dm-dau'><div><b>Tỷ lệ riêng hợp đồng</b><small>Sao chép từ bộ chuẩn khi tạo — sửa ở đây chỉ áp dụng cho hợp đồng này.</small></div>" +
                "<label class='dm-thue'>Dự phòng thuế <input type='number' class='form-control dm-hd-thue' min='0' max='99' step='0.5' value='" + E(D.DuPhongThue) + "'> % <small>(chuẩn " + pt(D.DuPhongThueChuan) + ")</small></label></div>" +
                "<table class='dm-bang'><thead><tr><th>Loại</th><th>Tỷ lệ</th><th>Chuẩn</th><th>Nhóm công việc</th><th>Hạng mục</th><th></th></tr></thead><tbody>" +
                ds(D.Loai).map(dongHd).join("") + "</tbody></table><div class='dm-nut'><button type='button' class='btn btn-light dm-hd-them'><i class='fa fa-plus'></i> Loại đặc thù</button>" +
                "<button type='button' class='btn btn-light dm-hd-dong'>Đóng</button><button type='button' class='btn btn-primary dm-hd-luu'><i class='fa fa-save'></i> Lưu tỷ lệ</button></div>");
        }
        function dongHd(l) {
            return "<tr data-id='" + E(l.Id || "") + "'><td>" + (l.DacThu || !l.Id ? "<input class='form-control dm-hd-ten' maxlength='200' value='" + E(l.TenLoai || "") + "' placeholder='Tên loại đặc thù'>" : E(l.TenLoai)) +
                "</td><td><input type='number' class='form-control dm-hd-tl' min='0' max='100' step='0.5' value='" + (l.TyLe == null ? "" : E(l.TyLe)) + "' placeholder='chưa có'></td><td>" + (l.DacThu || !l.Id ? "—" : pt(l.TyLeChuan)) +
                "</td><td><button type='button' class='btn btn-light dm-cvnut'>" + ds(l.CongViec).length + " công việc</button><div class='dm-cvbox' hidden></div></td><td class='dm-so'>" + (l.SoHangMuc || 0) +
                "</td><td>" + (l.SoHangMuc ? "" : "<button type='button' class='btn btn-light dm-hd-bo' title='Bỏ khỏi hợp đồng'><i class='fa fa-times'></i></button>") + "</td></tr>";
        }
        function napDuTru(d) {   // dữ liệu dự trù chung (NhanSuId trống) + danh mục công việc từ khcp-dutru-ds
            T.o = {}; T.dm = {}; T.ds = d || {};
            ds(d && d.O).forEach(function (x) { if (!x.NhanSuId) T.o[String(x.CongViecId).toLowerCase()] = x; });
            ds(d && d.DanhMuc).forEach(function (x) { T.dm[String(x.CongViecId).toLowerCase()] = x; });
        }
        function nap() {
            var a = goi("dinhmuc-hd", duAnId), b = opt.khcp ? null : $.ajax({ url: API + "khcp-dutru-ds", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false,
                data: JSON.stringify({ DuAnId: duAnId }) }).then(function (r) { return r && r.Success ? r.Result : null; }, function () { return $.Deferred().resolve(null).promise(); });
            return $.when(a, b).then(function (d, t) { D = d || {}; if (t) napDuTru(typeof t === "string" ? JSON.parse(t) : t); else T.dm = null; ve(); },
                function (m) { $r.html("<div class='dm-trong'>" + E(m) + "</div>"); });
        }
        /* nhập KL / đơn giá → tính lại dòng theo cách quy đổi của danh mục, cập nhật tổng loại ngay */
        function capNhatDong(id) {
            var $tr = $r.find("tr[data-cv]").filter(function () { return String($(this).data("cv")).toLowerCase() === id; });
            var g = ds(D.Nhom).filter(function (n) { return ds(n.CongViec).some(function (c) { return String(c.CongViecId).toLowerCase() === id; }); })[0];
            if (g) { var c = ds(g.CongViec).filter(function (c) { return String(c.CongViecId).toLowerCase() === id; })[0];
                var $moi = $(dongCv(c, g)); $tr.find(".dm-tt").replaceWith($moi.find(".dm-tt")); $tr.toggleClass("dm-doi", !!T.e[id]);
                $r.find(".dm-loai").filter(function () { return String($(this).data("loai")) === String(g.Id); }).find(".dm-loai-dau").html(dauLoai(g)); }
            $r.find(".dm-tonghop").html(tongHop());
            if (g) $tr.closest("table").find("tr.dm-tongnhom .dm-so b").text(tien(tongLoai(g)));
            if (g) $tr.closest("tbody").children("tr[data-cv]").each(function () {   // % định mức các dòng cùng nhóm
                var cid = String($(this).data("cv")).toLowerCase(), c2 = ds(g.CongViec).filter(function (x) { return String(x.CongViecId).toLowerCase() === cid; })[0];
                if (c2) $(this).find(".dm-tt").replaceWith($(dongCv(c2, g)).find(".dm-tt"));
            });
            var n = Object.keys(T.e).length, $t = $r.find(".dm-luuthanh").prop("hidden", !n); giuThanh();
            var tong = 0; ds(D.Nhom).forEach(function (x) { tong += tongLoai(x); });
            $t.find(".dm-luu-tt").html(n ? "Đang sửa <b>" + n + "</b> công việc · Tổng dự trù các loại <b>" + tien(tong) + "</b>" : "");
        }
        function tinh(id) {
            var x = T.e[id]; if (!x) return;
            clearTimeout(T.tg[id]);
            T.tg[id] = setTimeout(function () {
                var gui = { O: [{ NhanSuId: null, CongViecId: x.CongViecId, KhoiLuong: x.KhoiLuong || 0, DonGia: x.DonGia }] };
                goi("khcp-dutru-tinh", duAnId, gui).then(function (r) {
                    r = typeof r === "string" ? JSON.parse(r) : r; var q = ds(r && r.O)[0] || {};
                    if (T.e[id] !== x) return;   // đã sửa tiếp / huỷ
                    x.ThanhTien = Number(q.ThanhTien) || 0; x.Thieu = q.NguonGia === "THIEU" && q.Cach !== "CHIPHI" && (x.KhoiLuong || 0) > 0 && x.DonGia == null;
                    capNhatDong(id);
                }, function (m) { bao(m, true); });
            }, 300);
        }
        function oNhap($i) {
            var id = String($i.closest("tr").data("cv")).toLowerCase(), cu = T.o[id] || {}, $tr = $i.closest("tr");
            var kl = $.trim($tr.find(".dm-kl").val()), dg = $.trim($tr.find(".dm-dg").val());
            var x = { CongViecId: $tr.data("cv"), KhoiLuong: kl === "" ? null : so(kl), DonGia: dg === "" ? null : so(dg), GhiChu: cu.GhiChu || null, SoNguoi: cu.SoNguoi || null,
                      ThanhTien: T.e[id] ? T.e[id].ThanhTien : cu.ThanhTien };
            if ((x.KhoiLuong || 0) < 0 || (x.DonGia || 0) < 0) { bao("Khối lượng / đơn giá phải ≥ 0.", true); return; }
            var giong = (x.KhoiLuong || 0) === (Number(cu.KhoiLuong) || 0) && (x.DonGia == null ? cu.DonGia == null : x.DonGia === Number(cu.DonGia));
            if (giong) { delete T.e[id]; capNhatDong(id); return; }
            T.e[id] = x; capNhatDong(id); tinh(id);
        }
        function luuDuTru() {
            var $b = $r.find(".dm-dt-luu").prop("disabled", true);
            /* đọc lại dữ liệu mới nhất rồi ghép (lệnh lưu thay cả bộ dự trù của dự án — giữ nguyên dòng theo người và công việc khác) */
            $.ajax({ url: API + "khcp-dutru-ds", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify({ DuAnId: duAnId }) })
                .then(function (r) { if (!r || !r.Success) return $.Deferred().reject((r && r.Message) || "Không đọc được dự trù hiện có.").promise(); var d = typeof r.Result === "string" ? JSON.parse(r.Result) : r.Result;
                    var o = ds(d && d.O).map(function (x) { return { NhanSuId: x.NhanSuId || null, CongViecId: x.CongViecId, KhoiLuong: x.KhoiLuong, DonGia: x.DonGia, SoNguoi: x.SoNguoi, GhiChu: x.GhiChu }; });
                    Object.keys(T.e).forEach(function (id) {
                        var e = T.e[id], i = -1; o.forEach(function (x, k) { if (!x.NhanSuId && String(x.CongViecId).toLowerCase() === id) i = k; });
                        var dong = { NhanSuId: null, CongViecId: e.CongViecId, KhoiLuong: e.KhoiLuong || 0, DonGia: e.DonGia, SoNguoi: e.SoNguoi, GhiChu: e.GhiChu };
                        if (i >= 0) o[i] = dong; else o.push(dong);
                    });
                    return goi("khcp-dutru-luu", duAnId, { O: o }); }, function () { return $.Deferred().reject("Không kết nối được máy chủ.").promise(); })
                .then(function (k) { k = typeof k === "string" ? JSON.parse(k) : k || {}; T.e = {}; bao("Đã lưu dự trù — tổng " + tien(k.Tong) + " đ.");
                    $(document).trigger("sb:dinhMucNhom", [duAnId]); return nap(); }, function (m) { bao(m, true); })
                .always(function () { $b.prop("disabled", false); });
        }
        /* 13/12 «giữ thanh khi scroll»: có sửa chưa lưu → thanh Lưu dự trù nổi cố định ở đáy vùng nhìn (trên chân popup), theo bề ngang khối */
        function giuThanh() {
            var t = $r.find(".dm-luuthanh")[0]; if (!t) return;
            if (t.hidden || !$r.is(":visible")) { $(t).removeClass("dm-noi").css({ left: "", width: "", bottom: "" }); $r.css("padding-bottom", ""); return; }
            var r = $r[0].getBoundingClientRect(), f = $r.closest(".qlda-add, .modal, .k-window").find(".qa-foot, .modal-footer, .k-window-buttongroup").filter(":visible")[0];
            var day = f ? Math.max(8, window.innerHeight - f.getBoundingClientRect().top + 8) : 12;
            $(t).addClass("dm-noi").css({ left: r.left + "px", width: r.width + "px", bottom: day + "px" });
            $r.css("padding-bottom", (t.offsetHeight + 12) + "px");
        }
        $(window).off("resize.dmthanh").on("resize.dmthanh", giuThanh);
        document.addEventListener("scroll", function () { if ($r.find(".dm-luuthanh.dm-noi").length) giuThanh(); }, true);
        document.addEventListener("click", function () { if ($r.find(".dm-luuthanh.dm-noi").length) setTimeout(giuThanh, 50); }, true);   // đổi tab → ẩn thanh nổi
        $r.off(".dm");
        $r.on("change.dm", ".dm-kl, .dm-dg", function () { oNhap($(this)); });
        $r.on("input.dm", ".dm-kl, .dm-dg", function () { var $i = $(this); clearTimeout($i.data("tg")); $i.data("tg", setTimeout(function () { oNhap($i); }, 500)); });
        $r.on("focus.dm", ".dm-kl, .dm-dg", function () { this.select && this.select(); });
        $r.on("blur.dm", ".dm-kl, .dm-dg", function () { var v = $.trim(this.value); if (v !== "") this.value = soVn(so(v)); });
        $r.on("keydown.dm", ".dm-kl, .dm-dg", function (e) {   // Enter / ↓ xuống dòng dưới cùng cột, ↑ lên
            if (e.key !== "Enter" && e.key !== "ArrowDown" && e.key !== "ArrowUp") return; e.preventDefault();
            var c = $(this).hasClass("dm-kl") ? ".dm-kl" : ".dm-dg", $all = $r.find(c), i = $all.index(this), j = e.key === "ArrowUp" ? i - 1 : i + 1;
            if (j >= 0 && j < $all.length) $all.eq(j).trigger("focus");
        });
        /* dán khối từ Excel: nhiều dòng → các dòng bên dưới cùng cột; có tab → cột Khối lượng rồi Đơn giá */
        $r.on("paste.dm", ".dm-kl, .dm-dg", function (e) {
            var t = ((e.originalEvent || e).clipboardData || w.clipboardData || { getData: function () { return ""; } }).getData("text");
            if (!/[\t\n]/.test($.trim(t))) return;
            e.preventDefault();
            var $tr0 = $(this).closest("tr"), $rows = $tr0.closest("tbody").children("tr[data-cv]"), i0 = $rows.index($tr0), laKl = $(this).hasClass("dm-kl");
            $.trim(t).split(/\r?\n/).forEach(function (dong, k) {
                var $tr = $rows.eq(i0 + k); if (!$tr.length) return;
                var o = dong.split("\t"), $a = $tr.find(laKl ? ".dm-kl" : ".dm-dg");
                $a.val($.trim(o[0])); if (laKl && o.length > 1) $tr.find(".dm-dg").val($.trim(o[1]));
                oNhap($a);
                $tr.find(".dm-kl, .dm-dg").each(function () { var v = $.trim(this.value); if (v !== "") this.value = soVn(so(v)); });
            });
        });
        $r.on("click.dm", ".dm-dt-luu", luuDuTru);
        $r.on("click.dm", ".dm-dt-huy", function () { T.e = {}; ve(); });
        $r.on("change.dm", ".dm-hm-loai", function () {
            var hm = $(this).closest("tr").data("hm");
            goi("dinhmuc-hm-loai", duAnId, { HangMucId: hm, KhoanLoaiId: $(this).val() || null }).then(function (d) { D = d; ve(); }, function (m) { bao(m, true); nap(); });
        });
        /* phân nhóm công việc vào loại của dự án này (lưu theo dự án) */
        function cvNhom(cvId, loaiId) {
            return goi("dinhmuc-hd-cv", duAnId, { CongViecId: cvId, KhoanLoaiId: loaiId || null }).then(function (d) { D = d; ve(); }, function (m) { bao(m, true); });
        }
        $r.on("click.dm", ".dm-cv-bo", function () { cvNhom($(this).data("cv"), null); });
        function timCv(v) { v = $.trim(v).toLowerCase(); return ds(D.CongViecDs).filter(function (x) { return String(x.TenGoi).toLowerCase() === v || String(x.Ma || "").toLowerCase() === v; })[0]; }
        $r.on("keydown.dm", ".dm-cv-them input", function (e) {
            if (e.key !== "Enter") return; e.preventDefault();
            var c = timCv($(this).val());
            if (!c) { bao("Không thấy công việc trong danh mục — chọn từ danh sách gợi ý.", true); return; }
            cvNhom(c.Id, $(this).data("loai"));
        });
        $r.on("change.dm", ".dm-cv-them input", function () { var c = timCv($(this).val()); if (c) cvNhom(c.Id, $(this).data("loai")); });   // chọn từ gợi ý
        $(document).off("sb:dinhMucNhom.dm").on("sb:dinhMucNhom.dm", function (e, da) { if ($r.closest("body").length && String(da).toLowerCase() === String(duAnId).toLowerCase()) nap(); });
        /* Kế toán: tỷ lệ riêng hợp đồng */
        var cvTatCa = null;
        $r.on("click.dm", ".dm-hd-mo", function () { var $h = $r.find(".dm-hd"); if ($h.prop("hidden")) { veHd(); $h.prop("hidden", false); } else $h.prop("hidden", true); });
        $r.on("click.dm", ".dm-hd-dong", function () { $r.find(".dm-hd").prop("hidden", true); });
        $r.on("click.dm", ".dm-hd-them", function () { $r.find(".dm-hd tbody").append(dongHd({ CongViec: [] })); });
        $r.on("click.dm", ".dm-hd-bo", function () { $(this).closest("tr").remove(); });
        $r.on("click.dm", ".dm-hd .dm-cvnut", function () {
            var $b = $(this).next(), $t = $(this).closest("tr");
            if (!$b.prop("hidden")) { $b.prop("hidden", true); return; }
            function mo() { if (!$b.children().length) { var l = ds(D.Loai).filter(function (x) { return x.Id === $t.data("id"); })[0]; $b.html(chonCv(cvTatCa, l ? l.CongViec : [])); } $b.prop("hidden", false); }
            if (cvTatCa) mo(); else goi("dinhmuc-mau").then(function (m) { cvTatCa = m.CongViecDs; mo(); }, function (m) { bao(m, true); });
        });
        $r.on("change.dm", ".dm-hd .dm-cvbox input", function () { var b = $(this).closest(".dm-cvbox"); b.prev().text(b.find("input:checked").length + " công việc"); });
        $r.on("click.dm", ".dm-hd-luu", function () {
            var ly = w.prompt ? w.prompt("Lý do đổi tỷ lệ hợp đồng (ghi vào lịch sử):", "") : "";
            if (ly === null) return;
            var loai = $r.find(".dm-hd tbody tr").map(function () {
                var $t = $(this), v = $t.find(".dm-hd-tl").val(), o = { Id: $t.data("id") || null, TyLe: v === "" ? null : so(v) };
                var ten = $t.find(".dm-hd-ten"); if (ten.length) o.TenLoai = ten.val();
                var l = ds(D.Loai).filter(function (x) { return x.Id === o.Id; })[0]; if (l) o.LoaiDuAnId = l.LoaiDuAnId;
                if ($t.find(".dm-cvbox").children().length) o.CongViec = $t.find(".dm-cvbox input:checked").map(function () { return this.value; }).get();
                return o;
            }).get().filter(function (o) { return o.Id || o.TenLoai; });
            var $b = $(this).prop("disabled", true);
            goi("dinhmuc-hd-luu", duAnId, { DuPhongThue: so($r.find(".dm-hd-thue").val()), Loai: loai, LyDo: ly })
                .then(function (d) { D = d; ve(); bao("Đã lưu tỷ lệ hợp đồng — chi phí dự trù đã tính lại."); }, function (m) { $b.prop("disabled", false); bao(m, true); });
        });
        nap();
        return { napLai: nap, duLieu: function () { return D; } };
    }

    /* ================= TẦNG 1 tại danh mục Công việc (CongViecController): HẠNG MỤC = NHÓM CÔNG VIỆC =================
       Khung gom công việc theo nhóm (tỷ lệ % chỉ đọc — Kế toán đặt), thêm / bỏ công việc, gán hàng loạt cho dòng đang chọn trong lưới.
       Chỉ đổi bộ chuẩn — dự án đã lập giữ cấu hình riêng. */
    function nhomCv(opt) {
        opt = opt || {};
        $(".dm-cvnen").remove();
        var $n = $("<div class='dm-cvnen' role='dialog' aria-modal='true' aria-label='Nhóm công việc (hạng mục)'><div class='dm-cvkhung sb-dinhmuc'><div class='dm-dau'><div><b>Nhóm công việc (hạng mục)</b>" +
            "<small>Mỗi hạng mục = một nhóm công việc. Chi phí dự trù hạng mục = giá trị hợp đồng của các công việc trong nhóm × (1 − dự phòng thuế) × tỷ lệ % (Kế toán đặt). Đổi ở đây áp dụng cho dự án lập sau.</small></div>" +
            "<button type='button' class='btn btn-light dm-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='fa fa-times'></i></button></div><div class='dm-cvthan'><div class='dm-trong'>Đang tải…</div></div></div></div>").appendTo("body");
        var D = null;
        function dong() { $n.remove(); $(document).off("keydown.dmcv"); }
        $n.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".dm-dong", dong);
        $(document).on("keydown.dmcv", function (e) { if (e.key === "Escape") dong(); });
        function ve() {
            var thuoc = {};
            var h = ds(D.Loai).filter(function (l) { return l.IsActived !== false; }).map(function (l) {
                ds(l.CongViec).forEach(function (c) { thuoc[String(c.Id).toLowerCase()] = 1; });
                return "<div class='dm-loai'><div class='dm-loai-dau'><b>" + E(l.TenGoi) + "</b><span>Tỷ lệ chi phí " + pt(l.TyLe) + " <small>(Kế toán đặt)</small></span><span>" + ds(l.CongViec).length + " công việc</span></div>" +
                    "<div class='dm-cvcon'>" + ds(l.CongViec).map(function (c) { return "<span><i>" + E(c.TenGoi) + "</i>" + (opt.sua ? "<button type='button' class='dm-cv-bo' data-cv='" + E(c.Id) + "' data-loai='" + E(l.LoaiDuAnId) + "' title='Bỏ khỏi nhóm'>✕</button>" : "") + "</span>"; }).join("") + "</div>" +
                    (opt.sua ? "<div class='dm-cv-them'><input type='text' class='form-control' list='dmCvDsMau' data-loai='" + E(l.LoaiDuAnId) + "' placeholder='＋ Thêm công việc vào nhóm (gõ tên / mã, Enter)…'></div>" : "") + "</div>";
            }).join("");
            var chua = ds(D.CongViecDs).filter(function (c) { return !thuoc[String(c.Id).toLowerCase()]; });
            h += "<div class='dm-loai'><div class='dm-loai-dau'><b>Chưa thuộc nhóm</b><span>" + chua.length + " công việc</span></div><div class='dm-cvcon'>" + chua.map(function (c) { return "<span><i>" + E(c.TenGoi) + "</i></span>"; }).join("") + "</div></div>";
            h += "<datalist id='dmCvDsMau'>" + ds(D.CongViecDs).map(function (c) { return "<option value='" + E(c.TenGoi) + "'>" + E(c.Ma || "") + "</option>"; }).join("") + "</datalist>";
            $n.find(".dm-cvthan").html("<div class='dm-nhom'>" + h + "</div>");
        }
        function luu(cv, loai, bo) {
            return goi("dinhmuc-cv-loai-luu", null, { CongViec: [].concat(cv), LoaiDuAnId: loai || null, Bo: bo ? 1 : 0 })
                .then(function (d) { D = d; ve(); bao(bo ? "Đã bỏ khỏi nhóm." : "Đã thêm vào nhóm."); if (opt.sauLuu) opt.sauLuu(D); }, function (m) { bao(m, true); });
        }
        function tim(v) { v = $.trim(v).toLowerCase(); return ds(D.CongViecDs).filter(function (x) { return String(x.TenGoi).toLowerCase() === v || String(x.Ma || "").toLowerCase() === v; })[0]; }
        $n.on("click", ".dm-cv-bo", function () { luu($(this).data("cv"), $(this).data("loai"), true); });
        $n.on("keydown", ".dm-cv-them input", function (e) { if (e.key !== "Enter") return; e.preventDefault(); var c = tim($(this).val()); if (c) luu(c.Id, $(this).data("loai")); else bao("Chọn công việc từ danh sách gợi ý.", true); });
        $n.on("change", ".dm-cv-them input", function () { var c = tim($(this).val()); if (c) luu(c.Id, $(this).data("loai")); });
        goi("dinhmuc-mau-cv").then(function (d) { D = d || {}; ve(); }, function (m) { $n.find(".dm-cvthan").html("<div class='dm-trong'>" + E(m) + "</div>"); });
        return { luu: luu };
    }
    /* gán hàng loạt các công việc đang chọn vào một nhóm (bỏ: chọn «Bỏ khỏi mọi nhóm») */
    function ganNhom(ids, sauLuu) {
        if (!ids || !ids.length) { bao("Chọn công việc trong lưới trước.", true); return; }
        goi("dinhmuc-mau-cv").then(function (d) {
            $(".dm-cvnen").remove();
            var $n = $("<div class='dm-cvnen' role='dialog' aria-modal='true' aria-label='Gán nhóm công việc'><div class='dm-cvkhung dm-gan sb-dinhmuc'><div class='dm-dau'><div><b>Gán " + ids.length + " công việc vào nhóm</b></div>" +
                "<button type='button' class='btn btn-light dm-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='fa fa-times'></i></button></div>" +
                "<select class='form-control dm-gan-chon'><option value=''>— Bỏ khỏi mọi nhóm —</option>" + ds(d.Loai).filter(function (l) { return l.IsActived !== false; }).map(function (l) { return "<option value='" + E(l.LoaiDuAnId) + "'>" + E(l.TenGoi) + "</option>"; }).join("") +
                "</select><div class='dm-nut'><button type='button' class='btn btn-light dm-dong'>Huỷ</button><button type='button' class='btn btn-primary dm-gan-luu'><i class='fa fa-save'></i> Lưu</button></div></div></div>").appendTo("body");
            function dong() { $n.remove(); $(document).off("keydown.dmgan"); }
            $n.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".dm-dong", dong);
            $(document).on("keydown.dmgan", function (e) { if (e.key === "Escape") dong(); });
            $n.on("click", ".dm-gan-luu", function () {
                var l = $n.find(".dm-gan-chon").val();
                goi("dinhmuc-cv-loai-luu", null, { CongViec: ids, LoaiDuAnId: l || null, Bo: l ? 0 : 1 }).then(function (x) { dong(); bao("Đã lưu nhóm cho " + ids.length + " công việc."); if (sauLuu) sauLuu(x); }, function (m) { bao(m, true); });
            });
        }, function (m) { bao(m, true); });
    }

    /* Ô «Dịch vụ / Hạng mục chính» popup dự án: nạp từ danh mục Loại dự án (bộ chuẩn) — giữ id + cách lưu cũ (giá trị = mã loại). */
    function oDichVu($box, chon) {
        var DOI = { PHANMEM: "PM", CHINHLY: "CL", PHANCUNG: "PC", SOHOA: "SH", TUVAN: "TV", TRIENKHAI: "TK" };   // mã cũ ô viết cứng (11/12) → mã danh mục
        function ma(x) { x = String(x || "").trim().toUpperCase(); return DOI[x] || x; }
        var cu = {}; String(chon || "").split(",").forEach(function (x) { if (x.trim()) cu[ma(x)] = 1; });
        $box.find("input:checked").each(function () { cu[ma(this.value)] = 1; });
        function giu() {   // mã đang lưu mà danh mục không còn → vẫn hiện + tích, để Lưu không làm mất
            $box.find("input").each(function () { if (cu[ma(this.value)]) this.checked = true; });
            Object.keys(cu).forEach(function (m) { if (!$box.find("input").filter(function () { return ma(this.value) === m; }).length)
                $box.append("<label title='Không còn trong danh mục Loại dự án'><input type='checkbox' value='" + E(m) + "' checked> " + E(m) + "</label>"); });
        }
        function ve(l) {
            l = l.filter(function (x) { return x.IsActived !== false || cu[String(x.Ma).toUpperCase()]; });
            $box.find("input:checked").each(function () { cu[ma(this.value)] = 1; });   // ô người dùng vừa tích trong lúc chờ
            var khoa = $box.find("input").length > 0 && !$box.find("input:not(:disabled)").length;   // popup chỉ xem đã khoá ô → danh sách nạp sau cũng phải khoá
            if (l.length) $box.html(l.map(function (x) { var ma = String(x.Ma || "").toUpperCase();
                return "<label><input type='checkbox' value='" + E(ma) + "'" + (cu[ma] ? " checked" : "") + "> " + E(x.TenGoi) + "</label>"; }).join(""));
            giu();
            if (khoa) $box.find("input").prop("disabled", true);
        }
        // 15/12: «dinhmuc-mau» cần quyền Xem Chi phí dự án — người không có quyền bị từ chối, trước đây kẹt ở danh sách viết sẵn (thiếu loại mới, mất dấu tích).
        // Khi đó đọc ô chọn Loại dự án dùng chung (không cần quyền, không có tỷ lệ / tiền): Text = «Mã - Tên».
        return goi("dinhmuc-mau").then(function (d) { var l = ds(d && d.Loai); return l.length ? l : $.Deferred().reject().promise(); }).then(null, function () {
            return $.ajax({ url: "/LoaiDuAn/GetList_Combobox", dataType: "json", global: false }).then(function (r) {
                return ds(r).map(function (x) { var t = String(x.Text || ""), i = t.indexOf(" - "); return i > 0 ? { Ma: t.slice(0, i).trim(), TenGoi: t.slice(i + 3).trim() } : null; }).filter(Boolean); });
        }).then(ve, giu);
    }

    w.SBDinhMuc = { mau: mau, duTru: duTru, oDichVu: oDichVu, nhomCv: nhomCv, ganNhom: ganNhom };
})(jQuery, window);
