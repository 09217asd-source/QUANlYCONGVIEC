/* =====================================================================================================================
   13/12/2026 — SỨC KHOẺ TÀI CHÍNH & QUỸ GIỜ DỰ ÁN — Đợt 1 (DOCUMENTS/DuAn/DeXuat_QuanTriChiPhi_QuyGio_LoiLo_13-12.md)
   Nguồn: sp_DUAN_QuanTriChiPhi qua /ChiPhiDuAn/LaiLoApi/qt-* — số kế hoạch / đã chi / % / tình trạng = đúng số màn Kế hoạch chi phí
   (sp_DUAN_KHCP_TheoDoi), «chưa dự trù» = chưa lập kế hoạch chi phí; nhắc mở thẳng «Lập kế hoạch chi phí» (?lap=).
   · SBSucKhoe.thanh(el, duAnId, {api, gon}) thanh đầu popup Kế hoạch chi phí; Xem dự án dùng gon (ô số trên đó đã có kế hoạch / thực tế / % — chỉ hiện khi chưa dự trù, sắp vượt, vượt)
   · SBSucKhoe.banner(el, duAnId)         popup nhập việc: chỉ hiện khi chưa dự trù (banner cam + nút nhắc) hoặc sắp vượt / vượt
   · SBSucKhoe.noiBo(el)                  Kế toán: tick «Dự án nội bộ / chi phí chung»
   Đợt 2 (13/12): quỹ giờ H = C × R_NC ÷ P_TB (theo hạng mục định mức, chưa có thì kế hoạch chi phí × R_NC chung) trên thanh + banner;
   · SBSucKhoe.capBac(el)  Kế toán: đơn giá giờ nội bộ theo cấp bậc (chỉ kế hoạch / dự báo — chi phí thực tế vẫn theo lương thật từng người) + gán chức vụ
   · SBSucKhoe.rnc(el)     Kế toán: tỷ trọng nhân công R_NC theo loại dự án (tầng 1); R_NC từng hạng mục sửa ngay trên thanh sức khoẻ (tầng 2)
   Đợt 3 (13/12): cảnh báo mềm khi ghi giờ + mã nguyên nhân vượt + tiến độ / EAC
   · SBSucKhoe.truocGhiGio({CongViecId, DuAnId?, SoGio | TongMoi}) → Deferred: < 80% quỹ im lặng · 80–100% nhắc «còn X giờ» · vượt → hộp đỏ bắt chọn
     mã nguyên nhân + ghi chú (Huỷ = không lưu). Lỗi / không có quyền / chưa có quỹ → cho lưu luôn (không bao giờ chặn vì lỗi mạng).
   · SBSucKhoe.sauGhiGio(lyDo, {CongViecId, DuAnId?, SoGio}) — gọi sau khi lưu giờ thành công, ghi lý do gắn dòng giờ vừa lưu.
   · Thanh sức khoẻ: tiến độ (tự tính / chủ trì – Kế toán ghi đè) + dự báo khi xong (EAC) + «Giải trình vượt giờ» (dòng vượt chưa có lý do).
   · SBSucKhoe.baoCaoLyDo(el) Kế toán: nguyên nhân vượt giờ theo mã × dự án.
   Tiền chỉ hiện khi máy chủ trả XemTien (quyền xem chi phí dự án / chủ trì / Kế toán); nhân viên chỉ thấy giờ + %.
   ===================================================================================================================== */
(function (w, $) {
    "use strict";
    if (w.SBSucKhoe) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var N = function (v) { var n = Number(v); return isFinite(n) ? n : 0; };
    var RONG = "00000000-0000-0000-0000-000000000000";
    var so = function (v, d) { return N(v).toLocaleString("vi-VN", { maximumFractionDigits: d == null ? 0 : d }); };
    var tien = function (v) {
        var n = N(v), a = Math.abs(n);
        if (a >= 1e9) return so(n / 1e9, 2) + " tỷ";
        if (a >= 1e6) return so(n / 1e6, 1) + " tr";
        return so(n) + " đ";
    };
    function goi(ten, duLieu) {
        return $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/" + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(duLieu || {}) })
            .then(function (r) { if (!r || !r.Success) return $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise(); return r.Result; },
                  function (x) { return $.Deferred().reject(x && x.status === 403 ? "Không có quyền." : "Lỗi kết nối.").promise(); });
    }
    var bao = function (ok, m) { try { (ok ? w.showSuccessNotify : w.showErrorNotify)(m, 4500); } catch (e) { if (!ok) alert(m); } };

    var DEN = { XANH: ["sksk-xanh", "Trong kế hoạch", "fa-check-circle"], VANG: ["sksk-vang", "Sắp vượt (≥ 80%)", "fa-exclamation-circle"], DO: ["sksk-do", "Vượt kế hoạch", "fa-times-circle"] };

    function nutNhac(d) {
        return d.DaNhacHomNay
            ? "<button type='button' class='btn btn-sm sksk-nut' disabled><i class='fas fa-bell-slash'></i> Đã nhắc hôm nay</button>"
            : "<button type='button' class='btn btn-sm sksk-nut' data-sksk-nhac='" + E(d.DuAnId) + "'><i class='fas fa-bell'></i> Gửi thông báo nhắc PM &amp; Kế toán</button>";
    }
    function htmlChuaDuTru(d, gon) {
        var gio = d.GioDaLam > 0 ? " Đã ghi <b>" + so(d.GioDaLam, 1) + " giờ</b> công" + (d.SoNguoi ? " (" + d.SoNguoi + " người)" : "") + " — giờ này tự vào so sánh khi có kế hoạch." : "";
        return "<div class='sksk-banner' role='status'><i class='fas fa-exclamation-triangle sksk-ic'></i><div class='sksk-noi'><b>Dự án chưa lập dự trù ngân sách</b>" +
            "<small>Chưa có kế hoạch chi phí — vẫn nhập việc và ghi giờ bình thường." + gio + "</small></div><div class='sksk-nuts'>" + nutNhac(d) +
            (d.XemTien ? "<a class='btn btn-sm sksk-nut' href='/KeHoachChiPhi/Index?lap=" + E(String(d.DuAnId).toLowerCase()) + "' target='_blank' rel='noopener'><i class='fas fa-file-invoice-dollar'></i> Lập kế hoạch chi phí</a>" : "") +
            "</div></div>";
    }
    function htmlThanh(d) {
        if (d.ChiTrangThai) return d.TrangThai === "CHUADUTRU" ? htmlChuaDuTru(d, true) : "";
        if (d.TrangThai === "NOIBO")
            return "<div class='sksk-thanh sksk-noibo'><i class='fas fa-building sksk-ic'></i><div class='sksk-noi'><b>Dự án nội bộ / chi phí chung</b><small>Không cần dự trù — " +
                so(d.GioDaLam, 1) + " giờ công tính vào chi phí chung.</small></div></div>";
        if (d.TrangThai === "CHUADUTRU") return htmlChuaDuTru(d, false);
        var den = DEN[d.Den] || DEN.XANH, pt = N(d.PhanTramDung), rong = Math.max(0, Math.min(100, pt));
        var dong1 = d.XemTien
            ? "Kế hoạch <b>" + tien(d.KeHoach) + "</b> · đã chi <b>" + tien(d.ChiPhiThucTe) + "</b> · " +
              (N(d.ConLai) >= 0 ? "còn <b class='sksk-loi'>" + tien(d.ConLai) + "</b>" : "vượt <b class='sksk-lo'>" + tien(-N(d.ConLai)) + "</b>")
            : "Đã dùng <b>" + so(pt, 1) + "%</b> kế hoạch chi phí";
        var phu = [];
        phu.push("<span><i class='far fa-clock'></i> " + so(d.GioDaLam, 1) + " giờ công" + (d.SoNguoi ? " · " + d.SoNguoi + " người" : "") + (N(d.Gio7Ngay) ? " · 7 ngày qua " + so(d.Gio7Ngay, 1) + " giờ" : "") + "</span>");
        if (N(d.QuyGio) > 0) {
            var dg = DEN[d.DenGio] || DEN.XANH;
            phu.push("<span class='" + (d.DenGio === "XANH" ? "" : dg[0] + "-chu") + "' title='Quỹ giờ = chi phí dự trù × tỷ trọng nhân công ÷ đơn giá giờ bình quân'><i class='fas fa-hourglass-half'></i> Quỹ giờ " +
                so(d.QuyGio, 0) + " giờ · đã dùng " + so(d.PhanTramGio, 1) + "%" + (N(d.GioConLai) < 0 ? " — vượt " + so(-N(d.GioConLai), 1) + " giờ" : " · còn " + so(d.GioConLai, 0) + " giờ") + "</span>");
        }
        if (d.TienDo != null || d.SuaTienDo) {
            var TDTU = { PM: "chủ trì nhập", SANLUONG: "theo sản lượng / khối lượng kế hoạch", VIEC: "theo việc đã xong" };
            phu.push("<span title='Tiến độ " + E(TDTU[d.TienDoTu] || "") + "'><i class='fas fa-tasks'></i> Tiến độ " + (d.TienDo != null ? so(d.TienDo, 0) + "%" : "—") +
                (d.SuaTienDo ? " <button type='button' class='sksk-link' data-sksk-td title='Sửa tiến độ (để trống = tự tính)'>sửa</button>" : "") + "</span>");
        }
        if (N(d.EACGio) > 0 && N(d.TienDo) >= 10)
            phu.push("<span class='" + (d.DenDuBao ? "sksk-vang-chu" : "") + "' title='Dự báo khi xong = đã làm ÷ tiến độ'><i class='fas fa-chart-line'></i> Dự báo khi xong " + so(d.EACGio, 0) + " giờ" +
                (d.XemTien && N(d.EACTien) > 0 ? " · " + tien(d.EACTien) : "") +
                (N(d.DuBaoVuotGio) > 0 ? " — vượt quỹ " + so(d.DuBaoVuotGio, 0) + " giờ" : "") + (d.XemTien && N(d.DuBaoVuotTien) > 0 ? " · vượt kế hoạch " + tien(d.DuBaoVuotTien) : "") + "</span>");
        if (d.XemTien) phu.push("<button type='button' class='sksk-link' data-sksk-cc title='Thuế · ngân sách triển khai (nhân công / thuê ngoài / vật tư) · xúc tiến · vận hành'><i class='fas fa-chart-pie'></i> Cơ cấu tài chính & dự trù</button>");   // Đợt 7
        if (N(d.SoDongVuotChuaLyDo) > 0 || d.DenGio === "DO")
            phu.push("<button type='button' class='sksk-link sksk-do-chu' data-sksk-gt><i class='fas fa-clipboard-list'></i> Giải trình vượt giờ" + (N(d.SoDongVuotChuaLyDo) ? " (" + N(d.SoDongVuotChuaLyDo) + " dòng chưa có lý do)" : "") + "</button>");
        // Đợt 6: lợi nhuận 2 cấp — cấp 1 (triển khai) cho PM trở lên, cấp 2 (ròng, sau thuế) chỉ «Dự án · Tài chính đầy đủ»; máy chủ không trả số khi không có quyền
        if (d.XemTien && d.LoiNhuanTrienKhai != null)
            phu.push("<span class='" + (N(d.LoiNhuanTrienKhai) < 0 ? "sksk-lo" : "") + "' title='Lợi nhuận triển khai = ngân sách triển khai (" + (d.NguonCDT === "DINHMUC" ? "định mức theo hạng mục" : "kế hoạch chi phí") + " " + tien(d.CDT) + ") − chi phí thực tế'>" +
                "<i class='fas fa-hard-hat'></i> Lợi nhuận triển khai <b class='" + (N(d.LoiNhuanTrienKhai) < 0 ? "sksk-lo" : "sksk-loi") + "'>" + tien(d.LoiNhuanTrienKhai) + "</b></span>");
        if (d.XemDayDu && d.LoiNhuanRong != null)
            phu.push("<span title='Lợi nhuận ròng = giá trị hợp đồng × (1 − thuế " + so(d.Thue, 1) + "%) − chi phí thực tế'><i class='fas fa-coins'></i> Lợi nhuận ròng <b class='" + (N(d.LoiNhuanRong) < 0 ? "sksk-lo" : "sksk-loi") + "'>" + tien(d.LoiNhuanRong) + "</b></span>");
        if (d.XemDayDu && N(d.GiaTri) > 0) phu.push("<span><i class='fas fa-file-contract'></i> Giá trị " + tien(d.GiaTri) + (d.Thue != null ? " · thuế " + so(d.Thue, 1) + "%" : "") + "</span>");
        if (d.XemTien && N(d.TranDinhMuc) > 0) phu.push("<span" + (d.KeHoachVuotDinhMuc ? " class='sksk-lo'" : "") + "><i class='fas fa-percentage'></i> Trần định mức " + tien(d.TranDinhMuc) + (d.KeHoachVuotDinhMuc ? " — kế hoạch vượt trần" : "") + "</span>");
        return "<div class='sksk-thanh " + den[0] + "'><i class='fas " + den[2] + " sksk-ic'></i><div class='sksk-noi'>" +
            "<div class='sksk-d1'><span class='sksk-chip'>" + den[1] + (pt ? " · " + so(pt, 1) + "%" : "") + "</span><span>" + dong1 + "</span></div>" +
            "<div class='sksk-vach' role='progressbar' aria-valuenow='" + so(pt, 1) + "' aria-valuemin='0' aria-valuemax='100'><i style='width:" + rong + "%'></i></div>" +
            "<div class='sksk-phu'>" + phu.join("") + "</div>" + htmlQuyHangMuc(d) + "</div>" +
            (d.XemTien ? "<a class='btn btn-sm sksk-nut sksk-mo' href='/KeHoachChiPhi/Index' target='_blank' rel='noopener' title='Mở Kế hoạch chi phí'><i class='fas fa-external-link-alt'></i></a>" : "") +
            "</div>";
    }

    /* Quỹ giờ theo hạng mục (khi dự án có hạng mục định mức). Kế toán sửa R_NC từng hạng mục tại chỗ (tầng 2). */
    function htmlQuyHangMuc(d) {
        var l = (d.HangMuc || []).filter(function (h) { return N(h.C) > 0 || N(h.QuyGio) > 0 || h.RNCTu === "DUAN" || N(h.SoViecGoi) > 0; });
        if (!l.length) return "";
        var coGoi = l.some(function (h) { return N(h.SoViecGoi) > 0; });   // Đợt 5b: có việc gắn gói khoán → hiện giờ đã dùng theo nhóm
        var TU = { DUAN: "riêng dự án", LOAI: "theo loại", CHUNG: "mặc định chung", BOCTACH: "bóc tách thuê ngoài / vật tư", KEHOACH: "mặc định chung" };
        return "<details class='sksk-hm'><summary>Quỹ giờ theo hạng mục (" + l.length + ")</summary><div class='sksk-cuon'><table class='table table-sm'><thead><tr><th>Hạng mục</th>" +
            (d.XemTien ? "<th class='so'>Chi phí dự trù</th>" : "") + "<th class='so'>Tỷ trọng nhân công</th><th class='so'>Quỹ giờ</th>" + (coGoi ? "<th class='so'>Đã dùng (gói)</th>" : "") + "</tr></thead><tbody>" +
            l.map(function (h) {
                var o = d.SuaKT && h.RNCTu !== "BOCTACH"   // Đợt 7: đã bóc tách thuê ngoài / vật tư (Cơ cấu tài chính) thì tỷ trọng nhân công tự tính
                    ? "<input type='number' class='form-control form-control-sm sksk-rnc' min='0' max='100' step='0.5' data-sksk-hm='" + E(h.KhoanLoaiId) + "' value='" + (h.RNCTu === "DUAN" ? E(h.RNC) : "") + "' placeholder='" + (h.RNC != null ? so(h.RNC, 1) : "—") + "' aria-label='Tỷ trọng nhân công riêng (%)'>"
                    : (h.RNC != null ? so(h.RNC, 1) + "%" : "—");
                return "<tr><td>" + E(h.TenLoai) + "</td>" + (d.XemTien ? "<td class='so'>" + (N(h.C) ? tien(h.C) : "—") + "</td>" : "") +
                    "<td class='so'>" + o + (h.RNCTu ? "<small class='d-block'>" + (TU[h.RNCTu] || "") + "</small>" : "") + "</td><td class='so'>" + (N(h.QuyGio) ? so(h.QuyGio, 0) + " giờ" : "—") + "</td>" +
                    (coGoi ? "<td class='so'>" + (N(h.SoViecGoi) ? "<span class='" + (N(h.QuyGio) && N(h.GioGoi) > N(h.QuyGio) ? "sksk-do-chu" : N(h.QuyGio) && N(h.GioGoi) >= N(h.QuyGio) * 0.8 ? "sksk-vang-chu" : "") + "'>" + so(h.GioGoi, 1) + " giờ" +
                        (N(h.QuyGio) ? " (" + so(N(h.GioGoi) * 100 / N(h.QuyGio), 0) + "%)" : "") + "</span><small class='d-block'>" + N(h.SoViecGoi) + " việc</small>" : "—") + "</td>" : "") + "</tr>";
            }).join("") + "</tbody></table></div>" +
            (d.SuaKT ? "<button type='button' class='btn btn-sm sksk-nut' data-sksk-luurnc disabled><i class='fas fa-save'></i> Lưu tỷ trọng riêng</button><small class='sksk-goiy'> Để trống = dùng tỷ trọng theo loại dự án.</small>" : "") +
            "</details>";
    }

    function nhac($el, duAnId, xong) {
        var $b = $el.find("[data-sksk-nhac]").prop("disabled", true);
        goi("qt-nhac", { DuAnId: duAnId }).done(function (r) {
            var n = r && N(r.SoChuong);
            bao(true, n > 0 ? "Đã gửi nhắc tới " + n + " người (chủ trì + Kế toán)." : "Hôm nay dự án này đã được nhắc rồi.");
            xong && xong();
        }).fail(function (m) { $b.prop("disabled", false); bao(false, m); });
    }

    function ve(el, duAnId, o) {
        var $el = $(el); if (!$el.length) return;
        o = o || {};
        if (!duAnId || duAnId === RONG) { $el.empty().prop("hidden", true); return; }
        var lan = ($el.data("skskLan") || 0) + 1; $el.data("skskLan", lan);
        goi(o.api || "qt-duan", { DuAnId: duAnId }).done(function (d) {
            if ($el.data("skskLan") !== lan) return;   // đã đổi dự án
            if (!d) { $el.empty().prop("hidden", true); return; }
            var h = o.gon
                ? (d.TrangThai === "CHUADUTRU" ? htmlChuaDuTru(d, true)
                   : ((d.Den === "VANG" || d.Den === "DO") ? "<div class='sksk-dong " + DEN[d.Den][0] + "'><i class='fas " + DEN[d.Den][2] + "'></i> Dự án " + (d.Den === "DO" ? "đã vượt" : "sắp vượt") + " kế hoạch chi phí (" + so(d.PhanTramDung, 1) + "%)</div>" : "") +
                     ((d.DenGio === "VANG" || d.DenGio === "DO") ? "<div class='sksk-dong " + DEN[d.DenGio][0] + "'><i class='fas fa-hourglass-half'></i> Đã dùng " + so(d.PhanTramGio, 1) + "% quỹ giờ dự án (" +
                        so(d.GioDaLam, 0) + " / " + so(d.QuyGio, 0) + " giờ) — vẫn ghi giờ bình thường, báo PM nếu cần thêm</div>" : ""))
                : htmlThanh(d);
            if (o.trongKhcp && d.TrangThai !== "CODUTRU") h = "";   // đang ở chính popup Lập / Sửa kế hoạch chi phí
            $el.html(h).prop("hidden", !h);
            if (o.trongKhcp) $el.find(".sksk-mo").remove();
            $el.off("click.sksk").on("click.sksk", "[data-sksk-nhac]", function () { nhac($el, duAnId, function () { ve(el, duAnId, o); }); });
            $el.off("click.skskt").on("click.skskt", "[data-sksk-td]", function () { suaTienDo(d, function () { ve(el, duAnId, o); }); })
               .on("click.skskt", "[data-sksk-gt]", function () { giaiTrinh(duAnId, d.MaDuAn, function () { ve(el, duAnId, o); }); })
               .on("click.skskt", "[data-sksk-cc]", function () { coCau(duAnId, d.MaDuAn, function () { ve(el, duAnId, o); }); });
            $el.off("input.sksk").on("input.sksk", ".sksk-rnc", function () { $el.find("[data-sksk-luurnc]").prop("disabled", false); });
            $el.off("click.skskr").on("click.skskr", "[data-sksk-luurnc]", function () {
                var l = $el.find(".sksk-rnc").map(function () { var v = $(this).val(); return { KhoanLoaiId: $(this).data("skskHm"), TyLeNhanCong: v === "" ? null : Number(v) }; }).get();
                var $b = $(this).prop("disabled", true);
                goi("qt-rnc-luu", { DanhSach: JSON.stringify({ HangMuc: l }) }).done(function () { bao(true, "Đã lưu tỷ trọng nhân công."); ve(el, duAnId, o); })
                    .fail(function (m) { $b.prop("disabled", false); bao(false, m); });
            });
        }).fail(function () { if ($el.data("skskLan") === lan) $el.empty().prop("hidden", true); });
    }

    function noiBo(el) {
        var $el = $(el), ds = [], doi = {}, loc = "can";
        $el.html("<div class='sksk-nb-dau'><h2><i class='fas fa-building'></i> Dự án nội bộ / chi phí chung</h2>" +
            "<p>Đánh dấu dự án không cần lập kế hoạch chi phí (việc công ty, việc phát sinh, việc chung…) — không hiện cảnh báo «chưa dự trù», giờ công vẫn tính vào chi phí chung. Có lịch sử ai đổi, khi nào.</p>" +
            "<div class='sksk-nb-loc'><input type='search' class='form-control' placeholder='Tìm mã / tên dự án…' data-nb-tim>" +
            "<div class='btn-group' role='group'><button type='button' class='btn btn-sm sksk-nut active' data-nb-loc='can'>Chưa dự trù có giờ</button>" +
            "<button type='button' class='btn btn-sm sksk-nut' data-nb-loc='noibo'>Đã đánh dấu</button><button type='button' class='btn btn-sm sksk-nut' data-nb-loc='tat'>Tất cả</button></div>" +
            "<button type='button' class='btn btn-sm btn-primary' data-nb-luu disabled><i class='fas fa-save'></i> Lưu</button></div></div><div class='sksk-nb-bang' data-nb-bang></div>");
        function veBang() {
            var q = (w.sbBoDau ? w.sbBoDau($el.find("[data-nb-tim]").val() || "") : ($el.find("[data-nb-tim]").val() || "")).toLowerCase();
            var l = ds.filter(function (r) {
                var nb = doi[r.DuAnId] ? doi[r.DuAnId].LaNoiBo : r.LaNoiBo;
                if (loc === "can" && (r.CoDuTru || N(r.GioDaLam) <= 0) && !nb) return false;
                if (loc === "noibo" && !nb) return false;
                if (q) { var t = ((r.MaDuAn || "") + " " + (r.TenDuAn || "")); t = (w.sbBoDau ? w.sbBoDau(t) : t).toLowerCase(); if (t.indexOf(q) < 0) return false; }
                return true;
            });
            if (!l.length) { $el.find("[data-nb-bang]").html("<div class='sksk-trong'>Không có dữ liệu</div>"); return; }
            $el.find("[data-nb-bang]").html("<table class='table table-sm sksk-nb'><thead><tr><th class='giua'>Nội bộ</th><th>Dự án</th><th class='so'>Giờ công</th><th>Kế hoạch chi phí</th><th>Ghi chú</th><th>Cập nhật</th></tr></thead><tbody>" +
                l.map(function (r) {
                    var c = doi[r.DuAnId] || r;
                    return "<tr data-id='" + E(r.DuAnId) + "'><td class='giua'><input type='checkbox' data-nb-co" + (c.LaNoiBo ? " checked" : "") + " aria-label='Dự án nội bộ'></td>" +
                        "<td><b>" + E(r.MaDuAn) + "</b><small class='d-block'>" + E(r.TenDuAn) + "</small></td><td class='so'>" + so(r.GioDaLam, 1) + "</td>" +
                        "<td>" + (r.CoDuTru ? "<span class='sksk-chip sksk-xanh'>Đã lập</span>" : "<span class='sksk-chip sksk-vang'>Chưa lập</span>") + "</td>" +
                        "<td><input type='text' class='form-control form-control-sm' maxlength='500' data-nb-gc value='" + E(c.GhiChu || "") + "'></td>" +
                        "<td><small>" + E(r.NguoiSua || "") + (r.NgaySua ? "<br>" + E(String(r.NgaySua).slice(0, 10).split("-").reverse().join("/")) : "") + "</small></td></tr>";
                }).join("") + "</tbody></table>");
        }
        function nap() {
            $el.find("[data-nb-bang]").html("<div class='sksk-trong'>Đang tải…</div>");
            goi("qt-noibo-ds", {}).done(function (r) { ds = r || []; doi = {}; $el.find("[data-nb-luu]").prop("disabled", true); veBang(); })
                .fail(function (m) { $el.find("[data-nb-bang]").html("<div class='sksk-trong'>" + E(m) + "</div>"); });
        }
        $el.on("input", "[data-nb-tim]", veBang)
           .on("click", "[data-nb-loc]", function () { loc = $(this).data("nbLoc"); $el.find("[data-nb-loc]").removeClass("active"); $(this).addClass("active"); veBang(); })
           .on("change input", "[data-nb-co], [data-nb-gc]", function () {
               var $tr = $(this).closest("tr"), id = $tr.data("id");
               doi[id] = { DuAnId: id, LaNoiBo: $tr.find("[data-nb-co]").prop("checked") ? 1 : 0, GhiChu: $tr.find("[data-nb-gc]").val() };
               $el.find("[data-nb-luu]").prop("disabled", false);
           })
           .on("click", "[data-nb-luu]", function () {
               var l = Object.keys(doi).map(function (k) { return doi[k]; }); if (!l.length) return;
               var $b = $(this).prop("disabled", true);
               goi("qt-noibo-luu", { DanhSach: JSON.stringify(l) }).done(function (r) { bao(true, "Đã lưu " + N(r && r.SoDong) + " dự án."); nap(); })
                   .fail(function (m) { $b.prop("disabled", false); bao(false, m); });
           });
        nap();
    }

    /* ---------- Đợt 3: hộp dùng chung (✕ / Esc / bấm nền) ---------- */
    function hop(tieuDe, html, lop) {
        $(".sksk-nen").remove();
        var $n = $("<div class='sksk-nen' role='presentation'><div class='sksk-hop " + (lop || "") + "' role='dialog' aria-modal='true' aria-label='" + E(tieuDe) + "'>" +
            "<div class='sksk-hop__dau'><b>" + tieuDe + "</b><button type='button' class='sksk-x' data-sksk-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
            "<div class='sksk-hop__than'>" + html + "</div></div></div>").appendTo("body");
        var dong = function () { $n.trigger("sksk:dong"); $n.remove(); $(document).off("keydown.skskhop"); };
        $n.on("click", function (e) { if (e.target === this) dong(); }).on("click", "[data-sksk-dong]", dong);
        $(document).on("keydown.skskhop", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } });
        $n.data("dong", dong);
        return $n;
    }
    function oLyDo(ds, chon) {
        return "<div class='sksk-lydo' role='radiogroup' aria-label='Mã nguyên nhân'>" + (ds || []).map(function (l) {
            return "<label><input type='radio' name='skskLyDo' value='" + E(l.Id) + "'" + (String(l.Id) === String(chon || "") ? " checked" : "") + "> " + E(l.TenGoi) + "</label>";
        }).join("") + "</div><label class='sksk-o'>Ghi chú (bắt buộc)<textarea class='form-control' rows='2' maxlength='1000' data-sksk-gc placeholder='vd: khách bổ sung 2 biểu mẫu báo cáo'></textarea></label>";
    }
    function docLyDo($n) {
        var id = $n.find("input[name=skskLyDo]:checked").val(), gc = $.trim($n.find("[data-sksk-gc]").val() || "");
        if (!id) { bao(false, "Chọn mã nguyên nhân."); return null; }
        if (!gc) { bao(false, "Ghi rõ nguyên nhân."); $n.find("[data-sksk-gc]").trigger("focus"); return null; }
        return { LyDoId: id, GhiChu: gc };
    }

    /* ---------- Đợt 3: cảnh báo mềm trước khi lưu giờ ---------- */
    function truocGhiGio(o) {
        var dfd = $.Deferred(); o = o || {};
        if (!o.CongViecId && !o.DuAnId) return dfd.resolve(null).promise();
        goi("qt-kiemgio", { DuAnId: o.DuAnId || null, DanhSach: JSON.stringify({ CongViecId: o.CongViecId || null, SoGio: o.SoGio, TongMoi: o.TongMoi }) })
            .done(function (k) {
                if (!k || k.Muc === "XANH" || !k.Muc) return dfd.resolve(null);
                if (k.Muc === "VANG") {
 bao(true, (k.LoaiQuy === "GOI" ? "Gói khoán «" + k.GoiTen + "»" : "Dự án") + " đã dùng ≥ 80% quỹ giờ — sau lần ghi này còn " + so(k.GioConLai, 1) + " / " + so(k.QuyGio, 0) + " giờ.");
                    return dfd.resolve(null);
                }
                var laGoi = k.LoaiQuy === "GOI";
                var $n = hop("<i class='fas fa-exclamation-triangle sksk-do-chu'></i> Ghi giờ vượt quỹ giờ " + (laGoi ? "gói khoán" : "dự án"),
                    "<p>" + (laGoi ? "Gói khoán giờ «" + E(k.GoiTen) + "» đã dùng hết quỹ" : "Dự án đã dùng hết quỹ giờ") + ": quỹ <b>" + so(k.QuyGio, 0) + " giờ</b>, đã ghi <b>" + so(k.GioDaLam, 1) + " giờ</b>. Lần ghi này vượt <b class='sksk-do-chu'>" +
                    so(k.GioVuot, 1) + " giờ</b>" + (k.TienVuot != null ? " (≈ " + tien(k.TienVuot) + ")" : "") + ".</p>" +
                    "<p class='sksk-goiy'>Giờ vẫn được lưu bình thường — chỉ cần cho biết nguyên nhân để chủ trì dự án và Kế toán nắm.</p>" + oLyDo(k.LyDo) +
                    "<div class='sksk-chan'><button type='button' class='btn btn-light border' data-sksk-dong>Huỷ</button><button type='button' class='btn btn-primary' data-sksk-ok><i class='fas fa-check'></i> Ghi giờ kèm lý do</button></div>", "sksk-hop-do");
                var xong = false;
                $n.on("click", "[data-sksk-ok]", function () { var l = docLyDo($n); if (!l) return; xong = true; l.SoGio = k.SoGio; $n.data("dong")(); dfd.resolve(l); })
                  .on("sksk:dong", function () { if (!xong) dfd.reject("huy"); });
                setTimeout(function () { $n.find("input[name=skskLyDo]").first().trigger("focus"); }, 30);
            })
            .fail(function () { dfd.resolve(null); });   // lỗi / không quyền: không cản ghi giờ
        return dfd.promise();
    }
    function sauGhiGio(ly, o) {
        if (!ly) return;
        o = o || {};
        goi("qt-lydo-luu", { DuAnId: o.DuAnId || null, DanhSach: JSON.stringify({ CongViecId: o.CongViecId || null, ChiTietId: o.ChiTietId || null, SoGio: ("SoGio" in o) ? o.SoGio : ly.SoGio, LyDoId: ly.LyDoId, GhiChu: ly.GhiChu }) })
            .fail(function (m) { bao(false, "Đã lưu giờ nhưng chưa ghi được lý do vượt: " + m); });
    }

    /* ---------- Đợt 3: giải trình vượt giờ (chủ trì / Kế toán) ---------- */
    function giaiTrinh(duAnId, ma, sau) {
        var $n = hop("<i class='fas fa-clipboard-list'></i> Giải trình vượt giờ" + (ma ? " — " + E(ma) : ""), "<div class='sksk-trong'>Đang tải…</div>", "sksk-hop-rong");
        var doi = false;
        $n.on("sksk:dong", function () { if (doi && sau) sau(); });
        function nap() {
            goi("qt-giaitrinh-ds", { DuAnId: duAnId }).done(function (r) {
                var l = (r && r.Dong) || [];
                if (!l.length) { $n.find(".sksk-hop__than").html("<div class='sksk-trong'>Không có dòng giờ nào vượt quỹ.</div>"); return; }
                $n.find(".sksk-hop__than").html("<p class='sksk-goiy'>Các dòng giờ ghi sau khi dự án đã dùng hết quỹ " + so(r.QuyGio, 0) + " giờ — dòng chưa có lý do lên đầu." +
                    (r.SuaGiaiTrinh ? " Bấm «Giải trình» để bổ sung nguyên nhân." : "") + "</p><div class='sksk-cuon'><table class='table table-sm sksk-nb'><thead><tr><th>Ngày</th><th>Người</th><th>Việc</th><th class='so'>Giờ vượt</th>" +
                    (r.XemTien ? "<th class='so'>≈ Tiền</th>" : "") + "<th>Nguyên nhân</th></tr></thead><tbody>" +
                    l.map(function (x) {
                        return "<tr data-ct='" + E(x.ChiTietId) + "'><td>" + E(String(x.Ngay || "").slice(0, 10).split("-").reverse().join("/")) + "</td><td>" + E(x.NguoiTen) + "</td>" +
                            "<td>" + E(x.TenViec) + (x.TenChiTiet ? "<small class='d-block'>" + E(x.TenChiTiet) + "</small>" : "") + "</td><td class='so'>" + so(x.GioVuot, 1) + "</td>" +
                            (r.XemTien ? "<td class='so'>" + (N(x.TienVuot) ? tien(x.TienVuot) : "—") + "</td>" : "") +
                            "<td>" + (x.LyDoId ? "<b>" + E(x.LyDo) + "</b><small class='d-block'>" + E(x.LyDoGhiChu) + (x.LyDoNguon === "GIAITRINH" ? " · giải trình" : "") + "</small>" : "<span class='sksk-chip sksk-vang'>Chưa có</span>") +
                            (r.SuaGiaiTrinh ? " <button type='button' class='sksk-link' data-gt-sua>" + (x.LyDoId ? "Sửa" : "Giải trình") + "</button>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table></div>");
                $n.data("lydo", r.LyDo);
            }).fail(function (m) { $n.find(".sksk-hop__than").html("<div class='sksk-trong'>" + E(m) + "</div>"); });
        }
        $n.on("click", "[data-gt-sua]", function () {
            var $tr = $(this).closest("tr"), ct = $tr.data("ct");
            $n.find(".sksk-gt-form").remove();
            var $f = $("<tr class='sksk-gt-form'><td colspan='6'>" + oLyDo($n.data("lydo")) + "<div class='sksk-chan'><button type='button' class='btn btn-light border btn-sm' data-gt-huy>Huỷ</button>" +
                "<button type='button' class='btn btn-primary btn-sm' data-gt-luu><i class='fas fa-save'></i> Lưu giải trình</button></div></td></tr>").insertAfter($tr);
            $f.on("click", "[data-gt-huy]", function () { $f.remove(); }).on("click", "[data-gt-luu]", function () {
                var lv = docLyDo($f); if (!lv) return;
                var $b = $(this).prop("disabled", true);
                goi("qt-giaitrinh-luu", { DuAnId: duAnId, DanhSach: JSON.stringify({ ChiTietId: ct, LyDoId: lv.LyDoId, GhiChu: lv.GhiChu }) })
                    .done(function () { doi = true; bao(true, "Đã lưu giải trình."); nap(); }).fail(function (m) { $b.prop("disabled", false); bao(false, m); });
            });
        });
        nap();
    }

    /* ---------- Đợt 3: chủ trì / Kế toán ghi đè tiến độ ---------- */
    function suaTienDo(d, sau) {
        var TDTU = { SANLUONG: "sản lượng chấm công ÷ khối lượng kế hoạch", VIEC: "việc đã xong theo giờ dự kiến" };
        var $n = hop("<i class='fas fa-tasks'></i> Tiến độ dự án", "<p>Tự tính: <b>" + (d.TienDoTuDong != null ? so(d.TienDoTuDong, 1) + "%" : "chưa tính được") + "</b>" +
            (d.TienDoTuDongTu ? " (" + TDTU[d.TienDoTuDongTu] + ")" : "") + ". Nhập số khác nếu thực tế khác — để trống để dùng số tự tính. Dự báo khi xong = giờ / chi phí đã dùng ÷ tiến độ (dưới 10% không dự báo).</p>" +
            "<div class='sksk-hang2'><label class='sksk-o'>Tiến độ (%)<input type='number' class='form-control' min='0' max='100' step='1' data-td value='" + (d.TienDoTu === "PM" ? E(d.TienDo) : "") + "'></label>" +
            "<label class='sksk-o'>Ghi chú<input type='text' class='form-control' maxlength='500' data-td-gc value='" + E(d.TienDoTu === "PM" ? (d.TienDoGhiChu || "") : "") + "'></label></div>" +
            "<div class='sksk-chan'><button type='button' class='btn btn-light border' data-sksk-dong>Huỷ</button><button type='button' class='btn btn-primary' data-td-luu><i class='fas fa-save'></i> Lưu</button></div>");
        $n.on("click", "[data-td-luu]", function () {
            var v = $n.find("[data-td]").val(), $b = $(this).prop("disabled", true);
            goi("qt-tiendo-luu", { DuAnId: d.DuAnId, DanhSach: JSON.stringify({ TienDo: v === "" ? null : Number(v), GhiChu: $n.find("[data-td-gc]").val() }) })
                .done(function () { bao(true, "Đã lưu tiến độ."); $n.data("dong")(); sau && sau(); }).fail(function (m) { $b.prop("disabled", false); bao(false, m); });
        });
    }

    /* ---------- Đợt 3 · Kế toán: báo cáo nguyên nhân vượt giờ ---------- */
    function baoCaoLyDo(el) {
        var $el = $(el);
        $el.html("<div class='sksk-nb-dau'><h2><i class='fas fa-hourglass-end'></i> Nguyên nhân vượt giờ dự án</h2>" +
            "<p>Lý do nhân viên chọn khi ghi giờ vượt quỹ và giải trình của chủ trì / Kế toán. Danh mục mã nguyên nhân sửa ở «03. Danh mục dùng chung › Lý do vượt giờ dự án».</p>" +
            "<div class='sksk-nb-loc sksk-ll-loc'><label class='sksk-o'>Từ ngày<input type='date' class='form-control' data-bc-tu></label><label class='sksk-o'>Đến ngày<input type='date' class='form-control' data-bc-den></label></div></div><div data-bc-bang></div>");
        function nap() {
            $el.find("[data-bc-bang]").html("<div class='sksk-trong'>Đang tải…</div>");
            goi("qt-lydo-baocao", { DanhSach: JSON.stringify({ TuNgay: $el.find("[data-bc-tu]").val() || null, DenNgay: $el.find("[data-bc-den]").val() || null }) }).done(function (r) {
                var ma = (r && r.Ma) || [], da = (r && r.DuAn) || [];
                if (!da.length) { $el.find("[data-bc-bang]").html("<div class='sksk-trong'>Không có dữ liệu</div>"); return; }
                $el.find("[data-bc-bang]").html("<div class='sksk-the'>" + ma.map(function (m) {
                    return "<div class='sksk-the__o'><small>" + E(m.TenGoi) + "</small><b>" + so(m.GioVuot, 1) + " giờ</b><small>" + N(m.SoLan) + " lần · ≈ " + tien(m.TienVuot) + "</small></div>";
                }).join("") + "</div><div class='sksk-cuon'><table class='table table-sm sksk-nb'><thead><tr><th>Dự án</th><th class='so'>Số lần</th><th class='so'>Giờ vượt</th><th class='so'>≈ Tiền</th><th>Theo nguyên nhân</th></tr></thead><tbody>" +
                    da.map(function (x) {
                        return "<tr><td><b>" + E(x.MaDuAn) + "</b><small class='d-block'>" + E(x.TenDuAn) + "</small></td><td class='so'>" + N(x.SoLan) + "</td><td class='so'>" + so(x.GioVuot, 1) + "</td><td class='so'>" + tien(x.TienVuot) + "</td>" +
                            "<td>" + (x.ChiTiet || []).map(function (c) { return E(c.TenGoi) + ": " + so(c.GioVuot, 1) + " giờ"; }).join("<br>") + "</td></tr>";
                    }).join("") + "</tbody></table></div>");
            }).fail(function (m) { $el.find("[data-bc-bang]").html("<div class='sksk-trong'>" + E(m) + "</div>"); });
        }
        $el.on("change", "[data-bc-tu], [data-bc-den]", nap);
        nap();
    }

    /* ---------- Đợt 5: gói việc khoán giờ của một công việc (popup công việc) ---------- */
    function goiKhoan(el, congViecId) {
        var $el = $(el);
        if (!congViecId) { $el.prop("hidden", true).empty(); return; }
        var ve = function (d) {
            d = d || {}; var g = d.Goi;
            if (!g && !d.SuaGoi) { $el.prop("hidden", true).empty(); return; }
            if (!g) { $el.prop("hidden", false).html("<div class='sksk-goi sksk-goi--trong'><i class='fas fa-box-open'></i><span>Chưa thuộc gói khoán giờ.</span> <button type='button' class='sksk-link' data-gk-dat>＋ Đặt gói khoán giờ</button></div>"); return; }
            var pt = N(g.PhanTram), den = g.QuyGio > 0 ? (pt > 100 ? "DO" : pt >= 80 ? "VANG" : "XANH") : null;
            $el.prop("hidden", false).html("<div class='sksk-goi'><div class='sksk-goi__dau'><b><i class='fas fa-box'></i> Gói khoán giờ · " + E(g.TenLoai) + "</b>" +
                "<span class='sksk-nhat'>" + so(g.TyLe, 1) + "% nhóm" + (N(g.TyLeChuan) && N(g.TyLeChuan) !== N(g.TyLe) ? " (chuẩn " + so(g.TyLeChuan, 1) + "%)" : "") + (N(g.SoViec) > 1 ? " · dùng chung " + N(g.SoViec) + " việc" : "") + (d.KeThua ? " · theo gói của việc cha" : "") + "</span>" +
                (d.SuaGoi ? "<button type='button' class='sksk-link' data-gk-dat>" + (d.KeThua ? "đặt gói riêng" : "đổi / bỏ") + "</button>" : "") + "</div>" +
                (g.QuyGio > 0 ? "<div class='sksk-goi__so'><span>Quỹ <b>" + so(g.QuyGio, 1) + "</b> giờ</span><span>Đã dùng <b>" + so(g.GioDaDung, 1) + "</b> (" + so(pt, 0) + "%)</span>" +
                    "<span class='" + (den === "DO" ? "sksk-do-chu" : den === "VANG" ? "sksk-vang-chu" : "") + "'>Còn <b>" + so(g.GioConLai, 1) + "</b> giờ</span>" + (g.QuyTien != null ? "<span class='sksk-nhat'>≈ " + tien(g.QuyTien) + "</span>" : "") + "</div>" +
                    "<div class='sksk-goi__vach'><i style='width:" + Math.min(100, pt) + "%' class='" + (den === "DO" ? "is-do" : den === "VANG" ? "is-vang" : "") + "'></i></div>"
                  : "<div class='sksk-nhat'>Chưa ra quỹ giờ: " + (N(g.V) || g.QuyTien != null ? "" : "dự án chưa có giá trị hợp đồng; ") + (g.RNC ? "" : "Kế toán chưa đặt tỷ trọng nhân công (R_NC). ") + "Đã dùng " + so(g.GioDaDung, 1) + " giờ.</div>") +
                ((g.Nguoi || []).length ? "<details class='sksk-goi__ct'><summary>Giờ từng người</summary>" + g.Nguoi.map(function (x) { return "<div><span>" + E(x.Ten) + "</span><b>" + so(x.Gio, 1) + " giờ</b></div>"; }).join("") + "</details>" : "") +
                "</div>");
        };
        var nap = function () { goi("qt-goikhoan-doc", { DanhSach: JSON.stringify({ CongViecId: congViecId }) }).done(function (d) { $el.data("gk", d); ve(d); }).fail(function () { $el.prop("hidden", true).empty(); }); };
        $el.off("click.gk").on("click.gk", "[data-gk-dat]", function () {
            var d = $el.data("gk") || {}, nh = d.Nhom || [];
            var $n = hop("<i class='fas fa-box'></i> Gói việc khoán giờ",
                "<p class='sksk-goiy'>Chọn nhóm công việc của dự án — quỹ giờ tự tính theo % nhóm (định mức của dự án; sửa % riêng ở popup dự án › Giá trị hợp đồng). Các việc cùng nhóm dùng chung quỹ; việc con tạo thêm trong việc này tự thuộc gói (trừ khi đặt gói riêng). Chỉ chia quỹ, không tạo thêm việc.</p>" +
                "<div class='sksk-lydo sksk-gk-ds'>" + nh.map(function (x) {
                    return "<label><input type='radio' name='skskGk' value='" + E(x.LoaiDuAnId) + "'" + (x.Chon ? " checked" : "") + (x.TyLe ? "" : " disabled") + "> <span><b>" + E(x.TenLoai) + "</b> " +
                        (x.TyLe ? so(x.TyLe, 1) + "%" : "chưa có %") + "<small class='d-block sksk-nhat'>" + (x.QuyGio ? "quỹ " + so(x.QuyGio, 1) + " giờ" : "chưa ra quỹ giờ") + (N(x.SoViec) ? " · " + N(x.SoViec) + " việc · đã dùng " + so(x.GioDaDung, 1) + " giờ" : "") + "</small></span></label>";
                }).join("") + "</div><label class='sksk-o'>Ghi chú<input type='text' class='form-control' maxlength='500' data-gk-gc value='" + E((d.Goi && d.Goi.GhiChu) || "") + "'></label>" +
                "<div class='sksk-chan'>" + (d.Goi && !d.KeThua ? "<button type='button' class='btn btn-light border me-auto' data-gk-bo><i class='fas fa-unlink'></i> Bỏ gói</button>" : "") +
                "<button type='button' class='btn btn-light border' data-sksk-dong>Huỷ</button><button type='button' class='btn btn-primary' data-gk-luu><i class='fas fa-save'></i> Lưu</button></div>");
            var luu = function (loai, $b) {
                $b.prop("disabled", true);
                goi("qt-goikhoan-luu", { DanhSach: JSON.stringify({ CongViecId: congViecId, LoaiDuAnId: loai, GhiChu: $n.find("[data-gk-gc]").val() }) })
                    .done(function (r) { bao(true, loai ? "Đã đặt gói khoán giờ." : "Đã bỏ gói khoán giờ."); $n.data("dong")(); $el.data("gk", r); ve(r); })
                    .fail(function (m) { $b.prop("disabled", false); bao(false, m); });
            };
            $n.on("click", "[data-gk-luu]", function () { var v = $n.find("input[name=skskGk]:checked").val(); if (!v) return bao(false, "Chọn nhóm công việc."); luu(v, $(this)); })
              .on("click", "[data-gk-bo]", function () { luu(null, $(this)); });
        });
        nap();
    }

    /* ---------- Đợt 3b · Kế toán: lời / lỗ theo dự án → hạng mục → nguyên nhân vượt giờ + Xuất Excel ---------- */
    function loiLo(el) {
        var $el = $(el), du = null;
        var TT = { CHUA_KH: "Chưa dự trù", PS_KHONG_KH: "Chưa dự trù", CHUA_PS: "Chưa phát sinh", TRONG_NS: "Trong kế hoạch", SAP_VUOT: "Sắp vượt", SE_VUOT: "Sẽ vượt", VUOT: "Vượt kế hoạch" };
        var mau = function (v) { return v == null ? "" : N(v) < 0 ? "sksk-do-chu" : "sksk-xanh-chu"; };
        var o = function (v) { return v == null ? "<span class='sksk-nhat'>—</span>" : tien(v); };
        $el.html("<div class='sksk-nb-dau'><h2><i class='fas fa-balance-scale'></i> Lời / lỗ dự án</h2>" +
            "<p>Lợi nhuận triển khai = ngân sách triển khai (định mức theo hạng mục, chưa có thì kế hoạch chi phí) − chi phí thực tế. Lợi nhuận ròng = giá trị hợp đồng × (1 − thuế) − chi phí thực tế; chi phí chưa phân loại tạm tính vào triển khai. «Dự báo khi xong» = chi phí đã dùng ÷ tiến độ — tiến độ dưới 10% chưa dự báo. Bấm một dòng để xem hạng mục và nguyên nhân vượt giờ. Không gồm dự án nội bộ.</p>" +
            "<div class='sksk-nb-loc sksk-ll-loc'><label class='sksk-o'>Giờ vượt từ ngày<input type='date' class='form-control' data-ll-tu></label><label class='sksk-o'>đến ngày<input type='date' class='form-control' data-ll-den></label>" +
            "<label class='sksk-ot'><input type='checkbox' data-ll-ca> Cả dự án chưa dự trù</label>" +
            "<button type='button' class='btn btn-light border' data-ll-xuat><i class='fas fa-file-excel'></i> Xuất Excel</button></div></div><div data-ll-bang></div>");
        function nap() {
            $el.find("[data-ll-bang]").html("<div class='sksk-trong'>Đang tải…</div>");
            goi("qt-loilo-baocao", { DanhSach: JSON.stringify({ TuNgay: $el.find("[data-ll-tu]").val() || null, DenNgay: $el.find("[data-ll-den]").val() || null, CaChuaDuTru: $el.find("[data-ll-ca]").prop("checked") }) }).done(function (r) {
                du = r || {}; var l = du.DuAn || [];
                if (!l.length) { $el.find("[data-ll-bang]").html("<div class='sksk-trong'>Không có dữ liệu</div>"); return; }
                var coV = l.filter(function (x) { return x.LoiNhuanRong != null; }), ll = coV.reduce(function (t, x) { return t + N(x.LoiNhuanRong); }, 0),   // chỉ dự án đã có giá trị HĐ
                    coC = l.filter(function (x) { return x.LoiNhuanTrienKhai != null; }), lt = coC.reduce(function (t, x) { return t + N(x.LoiNhuanTrienKhai); }, 0);
                // Đợt F: phân bổ cuối tháng (chỉ tháng đã chốt) — cột chỉ hiện khi có tháng chốt
                var tc = du.ThangChot || [], coPb = tc.length > 0, nCot = coPb ? 13 : 11,
                    coS = l.filter(function (x) { return x.LoiNhuanSauPhanBo != null; }), ls = coS.reduce(function (t, x) { return t + N(x.LoiNhuanSauPhanBo); }, 0),
                    kyChu = tc.map(function (k) { return k.Ky; }).join(", ");
                $el.data("llCot", nCot);
                var pb = function (x) { var t = N(x.ViecChungGan) + N(x.PhanBoVanHanh) + N(x.PhanBoQuanTri); return t ? tien(t) : "<span class='sksk-nhat'>—</span>"; },
                    pbTt = function (x) { return "Việc chung gán về: " + tien(x.ViecChungGan || 0) + " · phân bổ vận hành: " + tien(x.PhanBoVanHanh || 0) + " · phân bổ quản trị: " + tien(x.PhanBoQuanTri || 0); };
                $el.find("[data-ll-bang]").html("<div class='sksk-the'>" +
                    "<div class='sksk-the__o'><small>Giá trị hợp đồng</small><b>" + tien(du.TongGiaTri) + "</b><small>sau thuế " + tien(du.TongGiaTriSauThue) + " · " + l.length + " dự án</small></div>" +
                    "<div class='sksk-the__o'><small>Ngân sách triển khai</small><b>" + tien(du.TongCDT) + "</b><small>kế hoạch " + tien(du.TongKeHoach) + "</small></div>" +
                    "<div class='sksk-the__o'><small>Chi phí thực tế</small><b>" + tien(du.TongThucTe) + "</b></div>" +
                    "<div class='sksk-the__o'><small>Lợi nhuận triển khai</small><b class='" + mau(lt) + "'>" + tien(lt) + "</b><small>" + N(du.SoLoTrienKhai) + " dự án vượt ngân sách</small></div>" +
                    "<div class='sksk-the__o'><small>Lợi nhuận ròng</small><b class='" + mau(ll) + "'>" + tien(ll) + "</b><small>" + coV.length + " dự án có giá trị HĐ · " + N(du.SoLo) + " đang lỗ</small></div>" +
                    (coPb ? "<div class='sksk-the__o' title='Lợi nhuận ròng − việc chung gán về − phân bổ vận hành − phân bổ quản trị, chỉ các tháng đã chốt: " + E(kyChu) + "'><small>LN sau phân bổ cuối tháng</small><b class='" + mau(ls) + "'>" + tien(ls) + "</b><small>phân bổ " + tien(du.TongPhanBo) + " · " + tc.length + " tháng đã chốt</small></div>" : "") + "</div>" +
                    (coPb ? "<p class='sksk-nhat sksk-ll-ky'>Phân bổ cuối tháng tính theo các tháng đã chốt: " + E(kyChu) + ". Tháng chưa chốt chưa tính.</p>" :
                        "<p class='sksk-nhat sksk-ll-ky'>Chưa có tháng nào chốt phân bổ cuối tháng — chốt ở mục «Phân bổ cuối tháng» để có lợi nhuận sau phân bổ.</p>") +
                    "<div class='sksk-cuon'><table class='table table-sm sksk-nb sksk-ll'><thead><tr><th>Dự án</th><th class='so'>Giá trị HĐ</th><th class='so'>Thuế</th><th class='so'>Ngân sách triển khai</th><th class='so'>Thực tế</th>" +
                    "<th class='so'>LN triển khai</th><th class='so'>LN ròng</th><th class='so'>Tiến độ</th><th class='so'>Dự báo khi xong</th><th class='so'>LN ròng dự báo</th>" + (coPb ? "<th class='so'>Phân bổ</th><th class='so'>LN sau phân bổ</th>" : "") + "<th class='so'>Giờ vượt</th></tr></thead><tbody>" +
                    l.map(function (x, i) {
                        return "<tr class='sksk-ll-dong' data-i='" + i + "' tabindex='0' title='Bấm xem hạng mục / nguyên nhân'><td><b>" + E(x.MaDuAn) + "</b><small class='d-block'>" + E(x.TenDuAn) + " · " + E(TT[x.TinhTrang] || "") + "</small></td>" +
                            "<td class='so'>" + o(N(x.GiaTri) || null) + "</td><td class='so'>" + (x.Thue != null ? so(x.Thue, 1) + "%" : "—") + "</td><td class='so'>" + o(N(x.CDT) || null) + "</td><td class='so'>" + o(x.ThucTe) + "</td>" +
                            "<td class='so " + mau(x.LoiNhuanTrienKhai) + "'>" + o(x.LoiNhuanTrienKhai) + "</td><td class='so " + mau(x.LoiNhuanRong) + "'>" + o(x.LoiNhuanRong) + "</td><td class='so'>" + (x.TienDo != null ? so(x.TienDo, 0) + "%" : "—") + "</td>" +
                            "<td class='so'>" + o(x.EACTien) + "</td><td class='so " + mau(x.LoiNhuanRongDuBao) + "'>" + o(x.LoiNhuanRongDuBao) + "</td>" +
                            (coPb ? "<td class='so' title='" + E(pbTt(x)) + "'>" + pb(x) + "</td><td class='so " + mau(x.LoiNhuanSauPhanBo) + "'>" + o(x.LoiNhuanSauPhanBo) + "</td>" : "") + "<td class='so'>" + (N(x.GioVuot) ? so(x.GioVuot, 1) : "—") + "</td></tr>";
                    }).join("") + "</tbody></table></div>");
            }).fail(function (m) { $el.find("[data-ll-bang]").html("<div class='sksk-trong'>" + E(m) + "</div>"); });
        }
        function chiTiet($tr) {
            var x = (du.DuAn || [])[+$tr.data("i")]; if (!x) return;
            if ($tr.next().hasClass("sksk-ll-ct")) { $tr.next().remove(); return; }
            $el.find(".sksk-ll-ct").remove();
            var hm = x.HangMuc || [], nn = x.NguyenNhan || [];
            $("<tr class='sksk-ll-ct'><td colspan='" + ($el.data("llCot") || 11) + "'><div class='sksk-hang2'><div><b>Hạng mục hợp đồng</b>" + (hm.length ? "<table class='table table-sm sksk-nb'><thead><tr><th>Hạng mục</th><th class='so'>Giá trị</th><th class='so'>Trần định mức</th></tr></thead><tbody>" +
                hm.map(function (h) { return "<tr><td>" + E(h.TenLoai || "Chưa chọn loại") + "</td><td class='so'>" + tien(h.V) + "</td><td class='so'>" + (N(h.C) ? tien(h.C) : "—") + "</td></tr>"; }).join("") + "</tbody></table>" : "<div class='sksk-nhat'>Chưa có hạng mục hợp đồng.</div>") +
                (x.QuyGio ? "<div>Quỹ giờ " + so(x.QuyGio, 0) + " giờ · đã làm " + so(x.GioDaLam, 1) + " giờ</div>" : "") + "</div>" +
                "<div><b>Nguyên nhân vượt giờ</b>" + (nn.length ? "<table class='table table-sm sksk-nb'><thead><tr><th>Nguyên nhân</th><th class='so'>Lần</th><th class='so'>Giờ</th><th class='so'>≈ Tiền</th></tr></thead><tbody>" +
                nn.map(function (n) { return "<tr><td>" + E(n.TenGoi) + "</td><td class='so'>" + N(n.SoLan) + "</td><td class='so'>" + so(n.GioVuot, 1) + "</td><td class='so'>" + tien(n.TienVuot) + "</td></tr>"; }).join("") + "</tbody></table>" :
                "<div class='sksk-nhat'>Chưa có giờ vượt được ghi lý do.</div>") + "</div></div></td></tr>").insertAfter($tr);
        }
        function xuat() {
            var l = (du && du.DuAn) || []; if (!l.length) return bao(false, "Không có dữ liệu để xuất.");
            var h1 = [["Mã dự án", "Tên dự án", "Tình trạng", "Giá trị HĐ", "Thuế %", "Giá trị sau thuế", "Ngân sách triển khai", "Kế hoạch", "Thực tế", "LN triển khai", "LN ròng", "Tiến độ %", "Dự báo khi xong", "LN ròng dự báo", "Giờ đã làm", "Quỹ giờ", "Giờ vượt", "Tiền vượt", "Việc chung gán về", "Phân bổ vận hành", "Phân bổ quản trị", "LN sau phân bổ"]];
            var h2 = [["Mã dự án", "Hạng mục", "Giá trị", "Trần định mức"]], h3 = [["Mã dự án", "Nguyên nhân", "Số lần", "Giờ vượt", "Tiền vượt"]];
            var n = function (v) { return v == null ? "" : Number(v); };
            l.forEach(function (x) {
                h1.push([x.MaDuAn, x.TenDuAn, TT[x.TinhTrang] || x.TinhTrang, n(x.GiaTri), n(x.Thue), n(x.GiaTriSauThue), n(x.CDT), n(x.KeHoach), n(x.ThucTe), n(x.LoiNhuanTrienKhai), n(x.LoiNhuanRong), n(x.TienDo), n(x.EACTien), n(x.LoiNhuanRongDuBao), n(x.GioDaLam), n(x.QuyGio), n(x.GioVuot), n(x.TienVuot), n(x.ViecChungGan), n(x.PhanBoVanHanh), n(x.PhanBoQuanTri), n(x.LoiNhuanSauPhanBo)]);
                (x.HangMuc || []).forEach(function (h) { h2.push([x.MaDuAn, h.TenLoai || "Chưa chọn loại", n(h.V), n(h.C)]); });
                (x.NguyenNhan || []).forEach(function (y) { h3.push([x.MaDuAn, y.TenGoi, n(y.SoLan), n(y.GioVuot), n(y.TienVuot)]); });
            });
            var lam = function () {
                var X = w.XLSX, wb = X.utils.book_new();
                X.utils.book_append_sheet(wb, X.utils.aoa_to_sheet(h1), "Loi lo du an");
                X.utils.book_append_sheet(wb, X.utils.aoa_to_sheet(h2), "Hang muc");
                X.utils.book_append_sheet(wb, X.utils.aoa_to_sheet(h3), "Nguyen nhan vuot gio");
                X.utils.book_append_sheet(wb, X.utils.aoa_to_sheet([["Phân bổ cuối tháng tính theo các tháng đã chốt"]].concat(((du && du.ThangChot) || []).map(function (k) { return [k.Ky]; }))), "Thang da chot");
                X.writeFile(wb, "LoiLoDuAn_" + new Date().toISOString().slice(0, 10) + ".xlsx");
            };
            if (w.XLSX) return lam();
            $.ajax({ url: "/lib/sheetjs/xlsx.full.min.js", dataType: "script", cache: true }).done(lam).fail(function () { bao(false, "Không tải được thư viện xuất Excel."); });
        }
        $el.on("change", "[data-ll-tu], [data-ll-den], [data-ll-ca]", nap).on("click", "[data-ll-xuat]", xuat)
           .on("click", ".sksk-ll-dong", function () { chiTiet($(this)); })
           .on("keydown", ".sksk-ll-dong", function (e) { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); chiTiet($(this)); } });
        nap();
    }

    /* ---------- Đợt 2 · Kế toán: đơn giá giờ theo cấp bậc ---------- */
    function capBac(el) {
        var $el = $(el), dl = null, sua = false;
        var TU = { NHAP: "Kế toán nhập", BANGLUONG: "Bình quân bảng lương 3 tháng", CONGTY: "Bình quân công ty (cấp chưa có người)" };
        function ve() {
            if (!dl) return;
            sua = !!dl.SuaKT;
            var cb = dl.CapBac || [], cv = dl.ChucVu || [];
            var opt = function (chon) { return "<option value=''>— Chưa gán —</option>" + cb.map(function (c) { return "<option value='" + E(c.Id) + "'" + (String(c.Id) === String(chon) ? " selected" : "") + ">" + E(c.Ten) + "</option>"; }).join(""); };
            $el.find("[data-cb-bang]").html(
                "<div class='sksk-cuon'><table class='table table-sm sksk-nb sksk-cb'><thead><tr><th>Mã</th><th>Cấp bậc</th><th>Nguồn đơn giá</th><th class='so'>Đơn giá nhập (đ/giờ)</th><th class='so'>Đơn giá đang dùng</th><th class='giua'>Mặc định</th><th class='giua'></th></tr></thead><tbody>" +
                cb.map(function (c) {
                    return "<tr data-id='" + E(c.Id) + "'><td><input class='form-control form-control-sm' data-f='Ma' maxlength='30' value='" + E(c.Ma) + "'" + (sua ? "" : " disabled") + "></td>" +
                        "<td><input class='form-control form-control-sm' data-f='Ten' maxlength='200' value='" + E(c.Ten) + "'" + (sua ? "" : " disabled") + "></td>" +
                        "<td><select class='form-control form-control-sm' data-f='Nguon'" + (sua ? "" : " disabled") + "><option value='BANGLUONG'" + (c.Nguon === "BANGLUONG" ? " selected" : "") + ">Từ bảng lương</option><option value='NHAP'" + (c.Nguon === "NHAP" ? " selected" : "") + ">Nhập tay</option></select></td>" +
                        "<td class='so'><input type='number' min='0' step='1000' class='form-control form-control-sm' data-f='DonGiaGio' value='" + (c.DonGiaNhap != null ? E(c.DonGiaNhap) : "") + "'" + (sua ? "" : " disabled") + "></td>" +
                        "<td class='so'><b>" + so(c.DonGia) + "</b><small class='d-block'>" + E(TU[c.DonGiaTu] || "") + (c.DonGiaTu === "BANGLUONG" ? " · " + N(c.SoNguoiBangLuong) + " người" : "") + "</small></td>" +
                        "<td class='giua'><input type='radio' name='cbMacDinh' data-f='MacDinh'" + (c.MacDinh ? " checked" : "") + (sua ? "" : " disabled") + " aria-label='Cấp mặc định'></td>" +
                        "<td class='giua'>" + (sua ? "<button type='button' class='btn btn-sm sksk-nut' data-cb-xoa title='Bỏ cấp này' aria-label='Bỏ cấp này'><i class='fas fa-trash-alt'></i></button>" : "") + "</td></tr>";
                }).join("") + "</tbody></table></div>" +
                (sua ? "<button type='button' class='btn btn-sm sksk-nut' data-cb-them><i class='fas fa-plus'></i> Thêm cấp</button>" : ""));
            $el.find("[data-cb-cv]").html(cv.length
                ? "<table class='table table-sm sksk-nb'><thead><tr><th>Chức vụ</th><th class='so'>Số người</th><th>Cấp bậc</th></tr></thead><tbody>" +
                  cv.map(function (c) { return "<tr data-cv='" + E(c.Id) + "'><td>" + E(c.Ten) + "</td><td class='so'>" + N(c.SoNguoi) + "</td><td><select class='form-control form-control-sm' data-cv-cap" + (sua ? "" : " disabled") + ">" + opt(c.CapBacId) + "</select></td></tr>"; }).join("") + "</tbody></table>"
                : "<div class='sksk-trong'>Không có dữ liệu</div>");
            $el.find("[data-cb-tb]").text(cb.length && cb[0].BinhQuanCongTy ? "Bình quân công ty (3 tháng bảng lương gần nhất): " + so(cb[0].BinhQuanCongTy) + " đ/giờ" : "");
            $el.find("[data-cb-luu]").prop("disabled", true).prop("hidden", !sua);
        }
        function nap() {
            $el.find("[data-cb-bang]").html("<div class='sksk-trong'>Đang tải…</div>");
            goi("qt-capbac-ds", {}).done(function (r) { dl = r || {}; ve(); }).fail(function (m) { $el.find("[data-cb-bang]").html("<div class='sksk-trong'>" + E(m) + "</div>"); });
        }
        $el.html("<div class='sksk-nb-dau'><h2><i class='fas fa-user-tag'></i> Đơn giá giờ nội bộ theo cấp bậc</h2>" +
            "<p>Chỉ dùng để <b>lập kế hoạch và dự báo quỹ giờ</b>. Chi phí thực tế dự án vẫn tính theo lương thật từng người (không đổi). Mỗi chức vụ gán một cấp; người chưa gán dùng cấp mặc định.</p>" +
            "<div class='sksk-nb-loc'><small data-cb-tb></small><button type='button' class='btn btn-sm btn-primary' data-cb-luu disabled><i class='fas fa-save'></i> Lưu</button></div></div>" +
            "<div data-cb-bang></div><h3 class='sksk-h3'>Chức vụ → cấp bậc</h3><div data-cb-cv></div>");
        var bat = function () { $el.find("[data-cb-luu]").prop("disabled", false); };
        $el.on("input change", "[data-f], [data-cv-cap]", bat)
           .on("click", "[data-cb-them]", function () {
               dl.CapBac.push({ Id: null, Ma: "", Ten: "", Nguon: "NHAP", DonGiaNhap: null, DonGia: null, MacDinh: false, ThuTu: dl.CapBac.length + 1 });
               ve(); bat(); $el.find("[data-cb-bang] tbody tr:last [data-f=Ma]").trigger("focus");
           })
           .on("click", "[data-cb-xoa]", function () { $(this).closest("tr").addClass("sksk-xoa").attr("data-xoa", "1").find("input,select").prop("disabled", true); bat(); })
           .on("click", "[data-cb-luu]", function () {
               var cb = $el.find("[data-cb-bang] tbody tr").map(function (i) {
                   var $t = $(this), v = function (k) { return $t.find("[data-f=" + k + "]").val(); };
                   return { Id: $t.data("id") || null, Ma: v("Ma"), Ten: v("Ten"), Nguon: v("Nguon"), DonGiaGio: v("DonGiaGio") === "" ? null : Number(v("DonGiaGio")),
                            MacDinh: $t.find("[data-f=MacDinh]").prop("checked"), ThuTu: i + 1, Xoa: $t.attr("data-xoa") === "1" };
               }).get().filter(function (c) { return c.Id || (!c.Xoa && (c.Ma || c.Ten)); });
               var cv = $el.find("[data-cb-cv] tbody tr").map(function () { return { ChucVuId: $(this).data("cv"), CapBacId: $(this).find("[data-cv-cap]").val() || null }; }).get();
               var $b = $(this).prop("disabled", true);
               goi("qt-capbac-luu", { DanhSach: JSON.stringify({ CapBac: cb, ChucVu: cv }) }).done(function () { bao(true, "Đã lưu đơn giá cấp bậc."); nap(); })
                   .fail(function (m) { $b.prop("disabled", false); bao(false, m); });
           });
        nap();
    }

    /* ---------- Đợt 2 · Kế toán: tỷ trọng nhân công R_NC theo loại dự án ---------- */
    function rnc(el) {
        var $el = $(el);
        $el.html("<div class='sksk-nb-dau'><h2><i class='fas fa-hard-hat'></i> Tỷ trọng nhân công trực tiếp (R_NC)</h2>" +
            "<p>Phần trăm chi phí dự trù dành cho nhân công — dùng tính <b>quỹ giờ</b> dự án: quỹ giờ = chi phí dự trù × R_NC ÷ đơn giá giờ bình quân. Từng hạng mục của một dự án có thể đặt riêng trên thanh sức khoẻ dự án.</p>" +
            "<div class='sksk-nb-loc'><span></span><button type='button' class='btn btn-sm btn-primary' data-rnc-luu disabled><i class='fas fa-save'></i> Lưu</button></div></div><div data-rnc-bang></div>");
        function nap() {
            $el.find("[data-rnc-bang]").html("<div class='sksk-trong'>Đang tải…</div>");
            goi("qt-rnc-ds", {}).done(function (r) {
                var sua = r && r.SuaKT, l = (r && r.Loai) || [];
                $el.find("[data-rnc-luu]").prop("hidden", !sua).prop("disabled", true);
                $el.find("[data-rnc-bang]").html(l.length ? "<table class='table table-sm sksk-nb'><thead><tr><th>Loại dự án</th><th class='so'>Định mức chi phí (% giá trị HĐ)</th><th class='so'>Tỷ trọng nhân công (%)</th></tr></thead><tbody>" +
                    l.map(function (x) {
                        return "<tr data-loai='" + E(x.LoaiDuAnId) + "'><td>" + (x.Ma ? "<b>" + E(x.Ma) + "</b> · " : "") + E(x.Ten) + "</td><td class='so'>" + (x.TyLeDinhMuc != null ? so(x.TyLeDinhMuc, 1) + "%" : "—") + "</td>" +
                            "<td class='so'><input type='number' class='form-control form-control-sm sksk-rnc' min='0' max='100' step='0.5' value='" + (x.TyLeNhanCong != null ? E(x.TyLeNhanCong) : "") + "'" + (sua ? "" : " disabled") +
                            (x.LoaiDuAnId === RONG ? " placeholder='—'" : " placeholder='chung' title='Để trống = dùng mặc định chung'") + " aria-label='Tỷ trọng nhân công (%)'></td></tr>";
                    }).join("") + "</tbody></table>" : "<div class='sksk-trong'>Không có dữ liệu</div>");
            }).fail(function (m) { $el.find("[data-rnc-bang]").html("<div class='sksk-trong'>" + E(m) + "</div>"); });
        }
        $el.on("input", ".sksk-rnc", function () { $el.find("[data-rnc-luu]").prop("disabled", false); })
           .on("click", "[data-rnc-luu]", function () {
               var l = $el.find("[data-loai]").map(function () { var v = $(this).find("input").val(); return { LoaiDuAnId: $(this).data("loai"), TyLeNhanCong: v === "" ? null : Number(v) }; }).get();
               var $b = $(this).prop("disabled", true);
               goi("qt-rnc-luu", { DanhSach: JSON.stringify({ Loai: l }) }).done(function () { bao(true, "Đã lưu tỷ trọng nhân công."); nap(); })
                   .fail(function (m) { $b.prop("disabled", false); bao(false, m); });
           });
        nap();
    }

    /* ---------- Đợt 7 (13/12): cơ cấu tài chính & dự trù một dự án — 5 khoản ----------
       Máy chủ lọc theo quyền: PM (chủ trì / QLDA được phân công) thấy ngân sách triển khai + bóc tách + quỹ giờ + lợi nhuận triển khai;
       «Dự án · Tài chính đầy đủ» thấy thêm giá trị HĐ, thuế, xúc tiến, vận hành, lợi nhuận ròng. Thuê ngoài / vật tư: chủ trì hoặc Kế toán sửa; xúc tiến / vận hành: Kế toán. */
    function coCau(duAnId, ma, sauLuu) {
        var $n = hop("<i class='fas fa-chart-pie'></i> Cơ cấu tài chính & dự trù" + (ma ? " — " + E(ma) : ""), "<div class='sksk-trong'>Đang tải…</div>", "sksk-hop-rong");
        var doi = false;
        var oSo = function (v, attr, sua) {
            return sua ? "<input type='number' class='form-control form-control-sm sksk-cc-o' min='0' step='1000' " + attr + " value='" + (v != null ? E(v) : "") + "' placeholder='—'>" : (v != null ? tien(v) : "—");
        };
        var mau = function (v) { return v == null ? "" : N(v) < 0 ? "sksk-do-chu" : "sksk-xanh-chu"; };
        function veHop(d) {
            d = d || {}; var hm = d.HangMuc || [], kh = d.Khac || [], full = !!d.XemDayDu;
            var RT = { BOCTACH: "nhân công = ngân sách − thuê ngoài − vật tư", DUAN: "tỷ trọng nhân công riêng dự án", LOAI: "tỷ trọng nhân công theo loại dự án", CHUNG: "tỷ trọng nhân công chung", KEHOACH: "tỷ trọng nhân công chung" };
            var the = "<div class='sksk-the'>" +
                (full ? "<div class='sksk-the__o'><small>Giá trị hợp đồng</small><b>" + (d.GiaTri ? tien(d.GiaTri) : "—") + "</b><small>thuế " + so(d.Thue, 1) + "% · sau thuế " + (d.GiaTriSauThue ? tien(d.GiaTriSauThue) : "—") + "</small></div>" : "") +
                "<div class='sksk-the__o'><small>Ngân sách triển khai</small><b>" + (d.TongCDT ? tien(d.TongCDT) : "—") + "</b><small>" + (d.NguonCDT === "DINHMUC" ? "theo định mức hạng mục" : d.NguonCDT === "KEHOACH" ? "theo kế hoạch chi phí" : "chưa có") + "</small></div>" +
                (full ? "<div class='sksk-the__o'><small>Xúc tiến + vận hành (kế hoạch)</small><b>" + tien(d.TongKhac) + "</b></div>" : "") +
                (full ? "<div class='sksk-the__o'><small>Lợi nhuận ròng dự kiến</small><b class='" + mau(d.LoiNhuanDuKien) + "'>" + (d.LoiNhuanDuKien != null ? tien(d.LoiNhuanDuKien) : "—") + "</b><small>sau thuế − triển khai − xúc tiến − vận hành</small></div>" : "") +
                "<div class='sksk-the__o'><small>Chi phí thực tế</small><b>" + tien(d.ChiPhiThucTe) + "</b><small>lợi nhuận triển khai <b class='" + mau(d.LoiNhuanTrienKhai) + "'>" + (d.LoiNhuanTrienKhai != null ? tien(d.LoiNhuanTrienKhai) : "—") + "</b></small></div>" +
                (full ? "<div class='sksk-the__o'><small>Lợi nhuận ròng hiện tại</small><b class='" + mau(d.LoiNhuanRong) + "'>" + (d.LoiNhuanRong != null ? tien(d.LoiNhuanRong) : "—") + "</b><small>chi phí chưa phân loại tính vào triển khai</small></div>" : "") +
                "</div>";
            var tt = d.ThucTe || {};
            var b0 = (tt.ThueNgoai || tt.VatTu || full) ? "<h3 class='sksk-cc-h'><i class='fas fa-receipt'></i> Chi phí thực tế theo khoản</h3><div class='sksk-the'>" +
                "<div class='sksk-the__o'><small>Triển khai</small><b>" + tien(tt.TrienKhai) + "</b><small>thuê ngoài " + tien(tt.ThueNgoai) + " · vật tư " + tien(tt.VatTu) + "</small></div>" +
                (full ? "<div class='sksk-the__o'><small>Xúc tiến</small><b>" + tien(N(tt.XT_A) + N(tt.XT_B)) + "</b><small>tư vấn / môi giới " + tien(tt.XT_A) + " · kênh / đại lý " + tien(tt.XT_B) + "</small></div>" +
                        "<div class='sksk-the__o'><small>Vận hành</small><b>" + tien(tt.VH) + "</b></div>" +
                        "<div class='sksk-the__o'><small>Chưa phân loại</small><b>" + tien(tt.ChuaPhanLoai) + "</b><small>" + N(tt.SoChuaPhanLoai) + " khoản · tính vào triển khai" +
                        (N(tt.SoThieuChungTu) ? " · <span class='sksk-do-chu'>" + N(tt.SoThieuChungTu) + " khoản xúc tiến thiếu chứng từ</span>" : "") + "</small></div>" : "") +
                "</div>" + (full ? "<div class='sksk-chan sksk-chan--trai'><button type='button' class='btn btn-sm sksk-nut' data-cc-pl><i class='fas fa-tags'></i> Phân loại chi phí thực tế &amp; chứng từ xúc tiến</button></div>" : "") : "";
            var b1 = "<h3 class='sksk-cc-h'><i class='fas fa-hard-hat'></i> Ngân sách triển khai theo nhóm công việc</h3>" +
                (N(d.HangMucChuaLoai) ? "<div class='sksk-dong sksk-vang'><i class='fas fa-exclamation-triangle'></i> " + N(d.HangMucChuaLoai) + " hạng mục hợp đồng chưa chọn nhóm công việc — chưa tính vào ngân sách (chọn ở popup dự án › Giá trị hợp đồng).</div>" : "") +
                (hm.length ? "<div class='sksk-cuon'><table class='table table-sm sksk-nb sksk-cc'><thead><tr><th>Nhóm công việc</th>" + (full ? "<th class='so'>Giá trị</th>" : "") +
                    "<th class='so'>Ngân sách triển khai</th><th class='so'>Thuê ngoài</th><th class='so'>Vật tư / thiết bị</th><th class='so'>Nhân công</th><th class='so'>Quỹ giờ</th></tr></thead><tbody>" +
                    hm.map(function (h) {
                        return "<tr data-cc-hm='" + E(h.KhoanLoaiId) + "'><td>" + E(h.TenLoai) + "<small class='d-block sksk-nhat'>" + E(RT[h.RNCTu] || "") + (h.RNC != null && h.RNCTu !== "BOCTACH" ? " " + so(h.RNC, 1) + "%" : "") + "</small></td>" +
                            (full ? "<td class='so'>" + (h.V != null ? tien(h.V) : "—") + "</td>" : "") + "<td class='so'>" + (h.C ? tien(h.C) : "—") + "</td>" +
                            "<td class='so'>" + oSo(h.ThueNgoai, "data-cc-tn", d.SuaTK) + "</td><td class='so'>" + oSo(h.VatTu, "data-cc-vt", d.SuaTK) + "</td>" +
                            "<td class='so" + (h.VuotNganSach ? " sksk-do-chu" : "") + "'>" + (h.NhanCong != null ? tien(h.NhanCong) : "—") + (h.VuotNganSach ? "<small class='d-block'>thuê ngoài + vật tư vượt ngân sách</small>" : "") + "</td>" +
                            "<td class='so'>" + (h.QuyGio ? so(h.QuyGio, 0) + " giờ" : "—") + "</td></tr>";
                    }).join("") + "</tbody><tfoot><tr><th>Cộng</th>" + (full ? "<th></th>" : "") + "<th class='so'>" + tien(d.TongCDT) + "</th><th class='so'>" + tien(d.TongThueNgoai) + "</th><th class='so'>" + tien(d.TongVatTu) + "</th>" +
                    "<th class='so'>" + tien(d.TongNhanCong) + "</th><th class='so'>" + (d.QuyGio ? so(d.QuyGio, 0) + " giờ" : "—") + "</th></tr></tfoot></table></div>" +
                    "<p class='sksk-goiy'>Nhập thuê ngoài / vật tư dự kiến thì nhân công = ngân sách − thuê ngoài − vật tư, quỹ giờ tính lại theo số này" + (d.PTB ? " (đơn giá giờ bình quân " + tien(d.PTB) + ")" : "") + "; để trống cả hai = theo tỷ trọng nhân công.</p>"
                  : "<div class='sksk-trong'>Chưa có ngân sách triển khai — lập kế hoạch chi phí hoặc nhập hạng mục hợp đồng.</div>");
            var TU = { KHOAN: "khoán", DUAN: "% riêng", CHUAN: "% chuẩn" };
            var b2 = full ? "<h3 class='sksk-cc-h'><i class='fas fa-handshake'></i> Xúc tiến thương mại & vận hành <small class='sksk-nhat'>(% trên giá trị sau thuế)</small></h3>" +
                "<div class='sksk-cuon'><table class='table table-sm sksk-nb sksk-cc'><thead><tr><th>Khoản</th><th class='so'>% chuẩn</th><th class='so'>% dự án</th><th class='so'>Khoán (đ)</th><th class='so'>Thành tiền</th><th>Ghi chú</th></tr></thead><tbody>" +
                kh.map(function (x) {
                    return "<tr data-cc-k='" + E(x.Khoan) + "'><td>" + E(x.TenKhoan) + "</td><td class='so'>" + so(x.TyLeChuan, 2) + "%</td>" +
                        "<td class='so'>" + (d.SuaKT ? "<input type='number' class='form-control form-control-sm sksk-cc-o' min='0' max='100' step='0.1' data-cc-tl value='" + (x.TyLeDuAn != null ? E(x.TyLeDuAn) : "") + "' placeholder='chuẩn'>" : (x.TyLeDuAn != null ? so(x.TyLeDuAn, 2) + "%" : "—")) + "</td>" +
                        "<td class='so'>" + oSo(x.SoTienKhoan, "data-cc-st", d.SuaKT) + "</td><td class='so'>" + (x.ThanhTien != null ? tien(x.ThanhTien) : "—") + "<small class='d-block sksk-nhat'>" + E(TU[x.Tu] || "") + "</small></td>" +
                        "<td>" + (d.SuaKT ? "<input type='text' class='form-control form-control-sm sksk-cc-o' maxlength='500' data-cc-gc value='" + E(x.GhiChu || "") + "'>" : E(x.GhiChu || "")) + "</td></tr>";
                }).join("") + "</tbody></table></div><p class='sksk-goiy'>Chi thực tế của xúc tiến / vận hành lấy từ khoản chi đã phân loại; chứng từ chi xúc tiến (hợp đồng dịch vụ, biên bản nghiệm thu, khấu trừ TNCN 10% hoặc hoá đơn GTGT) ghi ở «Phân loại chi phí thực tế».</p>" : "";
            var ls = d.LichSu || [];
            var gtLs = function (l, x) { if (x == null || x === "") return "—"; return /^-?\d+(\.\d+)?$/.test(x) ? (l.Truong === "TyLe" ? so(x, 2) + "%" : tien(x)) : E(x); };
            var b3 = ls.length ? "<details class='sksk-goi__ct'><summary>Lịch sử thay đổi (" + ls.length + ")</summary>" + ls.map(function (l) {
                return "<div><span>" + E(l.DoiTuong) + " · " + E({ ThueNgoai: "thuê ngoài", VatTu: "vật tư", TyLe: "% dự án", SoTienKhoan: "khoán", GhiChu: "ghi chú" }[l.Truong] || l.Truong) + ": " + gtLs(l, l.GiaTriCu) + " → " + gtLs(l, l.GiaTriMoi) + "</span><b>" + E(l.NguoiSua || "") + " · " + E(String(l.NgaySua || "").replace("T", " ").slice(0, 16)) + "</b></div>";
            }).join("") + "</details>" : "";
            var sua = d.SuaTK || (full && d.SuaKT);
            $n.find(".sksk-hop__than").html(the + b0 + b1 + b2 + b3 + "<div class='sksk-chan'><button type='button' class='btn btn-light border' data-sksk-dong>Đóng</button>" +
                (sua ? "<button type='button' class='btn btn-primary' data-cc-luu disabled><i class='fas fa-save'></i> Lưu</button>" : "") + "</div>");
            doi = false;
        }
        function nap() { goi("qt-cocau-doc", { DuAnId: duAnId }).done(veHop).fail(function (m) { $n.find(".sksk-hop__than").html("<div class='sksk-trong'>" + E(m) + "</div>"); }); }
        var v = function ($i) { var x = $.trim($i.val() || ""); return x === "" ? null : Number(x); };
        $n.on("input", ".sksk-cc-o", function () { doi = true; $n.find("[data-cc-luu]").prop("disabled", false); })
          .on("click", "[data-cc-luu]", function () {
              var dl = {}, hm = $n.find("[data-cc-hm]").filter(function () { return $(this).find("[data-cc-tn]").length; }), kh = $n.find("[data-cc-k]").filter(function () { return $(this).find("[data-cc-tl]").length; });
              if (hm.length) dl.HangMuc = hm.map(function () { var $r = $(this); return { KhoanLoaiId: $r.data("ccHm"), ThueNgoai: v($r.find("[data-cc-tn]")), VatTu: v($r.find("[data-cc-vt]")) }; }).get();
              if (kh.length) dl.Khac = kh.map(function () { var $r = $(this); return { Khoan: $r.data("ccK"), TyLe: v($r.find("[data-cc-tl]")), SoTienKhoan: v($r.find("[data-cc-st]")), GhiChu: $.trim($r.find("[data-cc-gc]").val() || "") }; }).get();
              var $b = $(this).prop("disabled", true);
              goi("qt-cocau-luu", { DuAnId: duAnId, DanhSach: JSON.stringify(dl) }).done(function (r) { bao(true, "Đã lưu cơ cấu tài chính."); veHop(r); if (sauLuu) sauLuu(); })
                  .fail(function (m) { $b.prop("disabled", false); bao(false, m); });
          })
          .on("click", "[data-cc-pl]", function () { phanLoai(duAnId, ma, function () { coCau(duAnId, ma, sauLuu); }); })
          .on("sksk:dong", function () { if (doi) bao(false, "Thay đổi cơ cấu chưa lưu đã bỏ."); });
        nap();
    }

    /* Đợt 8 (13/12): phân loại từng khoản chi thực tế của dự án vào 5 khoản cơ cấu + chứng từ chi xúc tiến.
       Chỉ «Dự án · Tài chính đầy đủ»; sửa cần quyền Sửa định mức. Gợi ý theo nội dung chỉ hiện, không tự áp; nhân công theo chấm công cố định. */
    /* Đợt 8b: el = khối nhúng ở màn Định mức chi phí (mọi dự án, lọc + tìm ở máy chủ, tối đa 300 dòng) thay cho hộp một dự án */
    function phanLoai(duAnId, ma, sauDong, el) {
        var tatCa = !!el, $n, $than;
        if (tatCa) {
            $n = $(el).html("<div class='sksk-nb-dau'><h2><i class='fas fa-tags'></i> Phân loại chi phí thực tế — mọi dự án</h2>" +
                "<p>Gán từng khoản chi vào thuê ngoài / vật tư / nhân công / xúc tiến / vận hành và ghi chứng từ chi xúc tiến. Khoản chưa phân loại tính vào triển khai; tiền công theo chấm công tự là nhân công.</p></div><div data-pl-than><div class='sksk-trong'>Đang tải…</div></div>");
            $than = $n.find("[data-pl-than]");
        } else {
            var cu = $(".sksk-nen").data("dong"); if (cu) cu();
            $n = hop("<i class='fas fa-tags'></i> Phân loại chi phí thực tế" + (ma ? " — " + E(ma) : ""), "<div class='sksk-trong'>Đang tải…</div>", "sksk-hop-rong");
            $than = $n.find(".sksk-hop__than");
        }
        var KH = [], sua = false, loc = "CHUA", ds = [], doiId = {}, dem = null, tim = "", hen = 0;
        var tenK = function (m) { var k = KH.filter(function (x) { return x.Ma === m; })[0]; return k ? k.Ten : ""; };
        var la = function (k) { return k === "XT_A" || k === "XT_B"; };
        function oChon(r) {
            if (r.CoDinh) return "<span class='sksk-chip'>Nhân công (chấm công)</span>";
            if (!sua) return r.Khoan ? E(tenK(r.Khoan)) : "<span class='sksk-chip sksk-vang'>Chưa phân loại</span>";
            return "<select class='form-control form-control-sm sksk-pl-o' data-pl-k aria-label='Khoản'><option value=''>— chưa phân loại —</option>" +
                ["TK", "XT", "VH"].map(function (g) {
                    return "<optgroup label='" + { TK: "Triển khai", XT: "Xúc tiến", VH: "Vận hành" }[g] + "'>" + KH.filter(function (k) { return k.Nhom === g; }).map(function (k) {
                        return "<option value='" + k.Ma + "'" + (r.Khoan === k.Ma ? " selected" : "") + ">" + E(k.Ten) + "</option>"; }).join("") + "</optgroup>";
                }).join("") + "</select>" + (r.GoiY && !r.Khoan ? "<button type='button' class='btn btn-link btn-sm p-0' data-pl-goiy='" + r.GoiY + "'>Gợi ý: " + E(tenK(r.GoiY)) + "</button>" : "");
        }
        function oCt(r) {
            if (!la(r.Khoan)) return "";
            var i = function (f, ph, w) { return sua ? "<input type='text' class='form-control form-control-sm sksk-pl-o' maxlength='100' data-pl-" + f + " value='" + E(r[{ hd: "SoHopDong", bb: "BienBan", hdon: "SoHoaDon" }[f]] || "") + "' placeholder='" + ph + "'>" : E(r[{ hd: "SoHopDong", bb: "BienBan", hdon: "SoHoaDon" }[f]] || "—"); };
            return "<div class='sksk-pl-ct'>" + i("hd", "Số HĐ dịch vụ") + i("bb", "Biên bản nghiệm thu") +
                (sua ? "<select class='form-control form-control-sm sksk-pl-o' data-pl-ht aria-label='Hình thức'><option value=''>— hình thức —</option><option value='TNCN10'" + (r.HinhThuc === "TNCN10" ? " selected" : "") + ">Cá nhân · khấu trừ TNCN 10%</option><option value='GTGT'" + (r.HinhThuc === "GTGT" ? " selected" : "") + ">Doanh nghiệp · hoá đơn GTGT</option></select>"
                     : E({ TNCN10: "Khấu trừ TNCN 10%", GTGT: "Hoá đơn GTGT" }[r.HinhThuc] || "—")) +
                (r.HinhThuc === "GTGT" ? i("hdon", "Số hoá đơn") : r.HinhThuc === "TNCN10" ? (sua ? "<input type='number' class='form-control form-control-sm sksk-pl-o' min='0' step='1000' data-pl-tncn value='" + (r.TienTNCN != null ? E(r.TienTNCN) : "") + "' placeholder='TNCN đã khấu trừ (gợi ý " + so(Math.round(N(r.SoTien) * 0.1)) + ")'>" : tien(r.TienTNCN)) : "") +
                (r.ThieuChungTu ? "<small class='sksk-do-chu'>Thiếu chứng từ</small>" : "") + "</div>";
        }
        function dong(r) {
            return "<tr data-pl='" + E(r.Nguon + "|" + r.NguonId) + "'><td class='text-nowrap'>" + E(String(r.Ngay || "").slice(0, 10).split("-").reverse().join("/")) + "</td>" +
                "<td><a href='" + E(r.Url || "#") + "' target='_blank' rel='noopener'>" + E(r.NoiDung || "(không nội dung)") + "</a><small class='d-block sksk-nhat'>" + E(r.TrangThai || "") + "</small>" +
                (tatCa ? "<small class='d-block'><i class='fas fa-folder sksk-nhat'></i> " + E(r.MaDuAn ? r.MaDuAn + " · " : "") + E(r.TenDuAn || "") + "</small>" : "") + "</td>" +
                "<td class='so'>" + tien(r.SoTien) + "</td><td>" + oChon(r) + oCt(r) + "</td>" +
                "<td>" + (sua && !r.CoDinh ? "<input type='text' class='form-control form-control-sm sksk-pl-o' maxlength='500' data-pl-gc value='" + E(r.GhiChu || "") + "' placeholder='Ghi chú'>" : E(r.GhiChu || "")) + "</td></tr>";
        }
        function ve() {
            var l = ds.filter(function (r) { return loc === "TAT" || (loc === "CHUA" ? !r.Khoan && !r.CoDinh : r.ThieuChungTu); });
            var dem2 = dem || { CHUA: ds.filter(function (r) { return !r.Khoan && !r.CoDinh; }).length, THIEU: ds.filter(function (r) { return r.ThieuChungTu; }).length, TAT: ds.length };
            var coGoiY = sua && l.some(function (r) { return r.GoiY && !r.Khoan && !r.CoDinh; });
            var yCu = $than.find(".sksk-cuon").scrollTop() || 0, timCo = $than.find("[data-pl-tim]").is(":focus");
            $than.html("<div class='sksk-nb-loc'><div class='btn-group' role='group' aria-label='Lọc'>" +
                [["CHUA", "Chưa phân loại"], ["THIEU", "Thiếu chứng từ"], ["TAT", "Tất cả"]].map(function (x) {
                    return "<button type='button' class='btn btn-sm sksk-nut" + (loc === x[0] ? " active" : "") + "' data-pl-loc='" + x[0] + "' aria-pressed='" + (loc === x[0]) + "'>" + x[1] + " (" + N(dem2[x[0]]) + ")</button>"; }).join("") + "</div>" +
                (tatCa ? "<input type='search' class='form-control' data-pl-tim placeholder='Tìm nội dung chi / mã, tên dự án…' value='" + E(tim) + "'>" : "") +
                (coGoiY ? "<button type='button' class='btn btn-sm sksk-nut' data-pl-goiy-het><i class='fas fa-magic'></i> Áp mọi gợi ý đang hiện</button>" : "") + "</div>" +
                (l.length ? "<div class='sksk-cuon'><table class='table table-sm sksk-nb sksk-cc sksk-pl'><thead><tr><th>Ngày</th><th>Nội dung chi</th><th class='so'>Số tiền</th><th>Khoản · chứng từ</th><th>Ghi chú</th></tr></thead><tbody>" +
                    l.map(dong).join("") + "</tbody></table></div>" : "<div class='sksk-trong'>Không có khoản chi nào ở mục này.</div>") +
                (tatCa && dem && N(dem[loc]) > ds.length ? "<p class='sksk-goiy'>Đang hiện " + ds.length + " / " + N(dem[loc]) + " khoản mới nhất — tìm theo dự án / nội dung để thu hẹp.</p>" : "") +
                (tatCa && dem && dem.TienChua ? "<p class='sksk-goiy'>Chưa phân loại: <b>" + tien(dem.TienChua) + "</b>.</p>" : "") +
                "<p class='sksk-goiy'>Khoản chưa phân loại tính vào triển khai. Chi xúc tiến cần đủ: số hợp đồng dịch vụ, biên bản nghiệm thu và khấu trừ TNCN 10% (cá nhân) hoặc hoá đơn GTGT (doanh nghiệp).</p>" +
                "<div class='sksk-chan" + (tatCa ? " sksk-chan--trai" : "") + "'>" + (tatCa ? "" : "<button type='button' class='btn btn-light border' data-sksk-dong>Đóng</button>") +
                (sua ? "<button type='button' class='btn btn-primary' data-pl-luu" + (Object.keys(doiId).length ? "" : " disabled") + "><i class='fas fa-save'></i> Lưu</button>" : "") + "</div>");
            $than.find(".sksk-cuon").scrollTop(yCu);
            if (timCo) { var $t = $than.find("[data-pl-tim]"); $t.trigger("focus"); var v0 = $t.val(); $t[0].setSelectionRange(v0.length, v0.length); }
        }
        function docDong($r) {
            var k = String($r.data("pl")).split("|"), r = ds.filter(function (x) { return x.Nguon === k[0] && x.NguonId === k.slice(1).join("|"); })[0];
            var g = function (f) { var $i = $r.find("[data-pl-" + f + "]"); return $i.length ? ($.trim($i.val() || "") || null) : undefined; };
            [["k", "Khoan"], ["hd", "SoHopDong"], ["bb", "BienBan"], ["ht", "HinhThuc"], ["hdon", "SoHoaDon"], ["tncn", "TienTNCN"], ["gc", "GhiChu"]].forEach(function (x) { var v = g(x[0]); if (v !== undefined) r[x[1]] = x[0] === "tncn" && v != null ? Number(v) : v; });
            if (!la(r.Khoan)) { r.SoHopDong = r.BienBan = r.HinhThuc = r.SoHoaDon = r.TienTNCN = null; }
            if (r.HinhThuc !== "GTGT") r.SoHoaDon = null; if (r.HinhThuc !== "TNCN10") r.TienTNCN = null;
            doiId[r.Nguon + "|" + r.NguonId] = r; return r;
        }
        function nhan(d, dau) {
            KH = d.Khoan || KH; sua = !!d.SuaKT; ds = d.Dong || []; doiId = {}; dem = tatCa ? (d.Dem || {}) : null;
            if (dau && !tatCa && !ds.some(function (r) { return !r.Khoan && !r.CoDinh; })) loc = "TAT";
            ve();
        }
        function thamSo(them) { return { DuAnId: tatCa ? null : duAnId, DanhSach: JSON.stringify($.extend({ Loc: loc, Tim: tim }, them || {})) }; }
        function nap(dau) {
            goi(tatCa ? "qt-phanloai-tatca" : "qt-phanloai-ds", thamSo()).done(function (d) { nhan(d, dau); })
                .fail(function (m) { if (tatCa) $n.empty().prop("hidden", true); else $than.html("<div class='sksk-trong'>" + E(m) + "</div>"); });   // màn Định mức: không quyền thì ẩn khối
        }
        var boDoi = function () { return !Object.keys(doiId).length || confirm("Bỏ phân loại chưa lưu?"); };
        $n.on("click", "[data-pl-loc]", function () { if (tatCa && !boDoi()) return; loc = $(this).data("plLoc"); if (tatCa) nap(); else ve(); })
          .on("input", "[data-pl-tim]", function () { var v = $.trim($(this).val() || ""); clearTimeout(hen); hen = setTimeout(function () { if (v === tim || !boDoi()) return; tim = v; nap(); }, 400); })
          .on("change", "[data-pl-k], [data-pl-ht]", function () { docDong($(this).closest("[data-pl]")); var y = $n.find(".sksk-cuon").scrollTop(); ve(); $n.find(".sksk-cuon").scrollTop(y); })
          .on("input", ".sksk-pl-o:not([data-pl-tim])", function () { docDong($(this).closest("[data-pl]")); $n.find("[data-pl-luu]").prop("disabled", false); })
          .on("click", "[data-pl-goiy]", function () { var $r = $(this).closest("[data-pl]"); $r.find("[data-pl-k]").val($(this).data("plGoiy")); docDong($r); ve(); })
          .on("click", "[data-pl-goiy-het]", function () {
              $n.find("[data-pl-goiy]").each(function () { var $r = $(this).closest("[data-pl]"); $r.find("[data-pl-k]").val($(this).data("plGoiy")); docDong($r); }); ve();
          })
          .on("click", "[data-pl-luu]", function () {
              var l = Object.keys(doiId).map(function (k) { var r = doiId[k]; return { Nguon: r.Nguon, NguonId: r.NguonId, Khoan: r.Khoan || "", SoHopDong: r.SoHopDong || "", BienBan: r.BienBan || "", HinhThuc: r.HinhThuc || "", SoHoaDon: r.SoHoaDon || "", TienTNCN: r.TienTNCN != null ? String(r.TienTNCN) : "", GhiChu: r.GhiChu || "" }; });
              var $b = $(this).prop("disabled", true);
              goi("qt-phanloai-luu", thamSo({ Dong: l })).done(function (d) {
                  bao(true, "Đã lưu phân loại " + l.length + " khoản chi."); nhan(d);
              }).fail(function (m) { $b.prop("disabled", false); bao(false, m); });
          })
          .on("sksk:dong", function () { if (Object.keys(doiId).length) bao(false, "Phân loại chưa lưu đã bỏ."); if (sauDong) setTimeout(sauDong, 0); });
        nap(true);
    }

    /* Đợt 7: % chuẩn xúc tiến / vận hành (tầng 1) — màn Định mức chi phí, chỉ người có «Dự án · Tài chính đầy đủ»; sửa cần quyền Sửa định mức */
    function coCauChuan(el) {
        var $el = $(el);
        $el.html("<div class='sksk-nb-dau'><h2><i class='fas fa-handshake'></i> Xúc tiến thương mại & vận hành — % chuẩn</h2>" +
            "<p>Phần trăm trên giá trị hợp đồng sau thuế, áp cho mọi dự án; từng dự án đặt % riêng hoặc số tiền khoán ở «Cơ cấu tài chính & dự trù» trên thanh sức khoẻ dự án.</p>" +
            "<div class='sksk-nb-loc'><span></span><button type='button' class='btn btn-sm btn-primary' data-ccc-luu disabled><i class='fas fa-save'></i> Lưu</button></div></div><div data-ccc-bang></div>");
        function nap() {
            goi("qt-cocau-chuan-doc", {}).done(function (r) {
                var sua = r && r.SuaKT, l = (r && r.Khac) || [], ls = (r && r.LichSu) || [];
                $el.find("[data-ccc-luu]").prop("hidden", !sua).prop("disabled", true);
                $el.find("[data-ccc-bang]").html("<table class='table table-sm sksk-nb'><thead><tr><th>Khoản</th><th class='so'>% chuẩn</th><th>Sửa lần cuối</th></tr></thead><tbody>" +
                    l.map(function (x) {
                        return "<tr data-k='" + E(x.Khoan) + "'><td>" + E(x.TenKhoan) + "</td><td class='so'><input type='number' class='form-control form-control-sm sksk-ccc' min='0' max='100' step='0.1' value='" + E(x.TyLe) + "'" + (sua ? "" : " disabled") + " aria-label='% chuẩn'></td>" +
                            "<td class='sksk-nhat'>" + (x.NguoiSua ? E(x.NguoiSua) + " · " + E(String(x.NgaySua || "").replace("T", " ").slice(0, 16)) : "—") + "</td></tr>";
                    }).join("") + "</tbody></table>" +
                    (ls.length ? "<details class='sksk-goi__ct'><summary>Lịch sử (" + ls.length + ")</summary>" + ls.map(function (x) { return "<div><span>" + E(x.DoiTuong) + ": " + E(x.GiaTriCu) + "% → " + E(x.GiaTriMoi) + "%</span><b>" + E(x.NguoiSua || "") + " · " + E(String(x.NgaySua || "").replace("T", " ").slice(0, 16)) + "</b></div>"; }).join("") + "</details>" : ""));
            }).fail(function () { $el.empty().prop("hidden", true); });   // không có quyền tài chính đầy đủ → ẩn cả khối
        }
        $el.on("input", ".sksk-ccc", function () { $el.find("[data-ccc-luu]").prop("disabled", false); })
           .on("click", "[data-ccc-luu]", function () {
               var l = $el.find("[data-k]").map(function () { return { Khoan: $(this).data("k"), TyLe: Number($(this).find("input").val() || 0) }; }).get();
               var $b = $(this).prop("disabled", true);
               goi("qt-cocau-chuan-luu", { DanhSach: JSON.stringify({ Khac: l }) }).done(function () { bao(true, "Đã lưu % chuẩn."); nap(); }).fail(function (m) { $b.prop("disabled", false); bao(false, m); });
           });
        nap();
    }

    /* ---------- 14/12/2026 Workforce Đợt F: «Dự án có cờ» (sp_DUAN_QuanTriChiPhi CO_DS — chỉ đọc) ----------
       Đỏ: vượt kế hoạch chi phí / vượt quỹ giờ · Vàng: ≥ 80% / dự báo khi xong vượt · Chưa dự trù: đang có giờ mà chưa lập kế hoạch.
       Kế toán / tài chính đầy đủ thấy mọi dự án; người khác chỉ dự án mình chủ trì. Bấm dòng mở Kế hoạch chi phí của dự án. */
    function duAnCo() {
        var $n = hop("<i class='fas fa-flag'></i> Dự án có cờ", "<p class='sksk-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tính (đỏ → vàng → chưa dự trù)…</p>", "sksk-hop-rong");
        var $b = $n.find(".sksk-hop__than");
        goi("qt-co-ds", {}).done(function (d) {
            d = d || {}; var ds = d.Ds || [], loc = "";
            var MUC = { DO: ["sksk-do", "Đỏ", "fa-times-circle"], VANG: ["sksk-vang", "Vàng", "fa-exclamation-circle"], CHUA: ["sksk-chua", "Chưa dự trù", "fa-question-circle"] };
            if (!ds.length) { $b.html("<p class='sksk-cho'><i class='fas fa-check-circle'></i> Không có dự án nào bị cờ" + (d.TatCa ? "" : " trong các dự án bạn chủ trì") + ".</p>"); return; }
            function lyDo(x) {
                var l = [];
                if (x.DenTien === "DO") l.push("Vượt kế hoạch chi phí" + (x.PhanTramDung != null ? " (" + so(x.PhanTramDung, 1) + "%)" : ""));
                else if (x.DenTien === "VANG") l.push("Sắp vượt kế hoạch" + (x.PhanTramDung != null ? " (" + so(x.PhanTramDung, 1) + "%)" : ""));
                if (x.DenGio === "DO") l.push("Vượt quỹ giờ (" + so(x.GioDaLam, 1) + " / " + so(x.QuyGio, 1) + " giờ)");
                else if (x.DenGio === "VANG") l.push("Quỹ giờ đã dùng " + so(x.PhanTramGio, 1) + "%");
                if (x.DuBao) l.push("Dự báo khi xong vượt" + (x.EACTien != null && x.KeHoach ? " (" + tien(x.EACTien) + " / " + tien(x.KeHoach) + ")" : x.EACGio != null && x.QuyGio ? " (" + so(x.EACGio, 1) + " / " + so(x.QuyGio, 1) + " giờ)" : ""));
                if (x.Muc === "CHUA") l.push("Chưa lập kế hoạch chi phí — đã ghi " + so(x.GioDaLam, 1) + " giờ");
                return l.join(" · ");
            }
            function dong(x) {
                var m = MUC[x.Muc] || MUC.VANG;
                return "<tr data-m='" + x.Muc + "' data-id='" + E(x.DuAnId) + "' tabindex='0' title='Mở kế hoạch chi phí của dự án'><td><span class='sksk-den " + m[0] + "'><i class='fas " + m[2] + "'></i> " + m[1] + "</span></td>" +
                    "<td><b>" + E(x.MaDuAn || "") + "</b><small>" + E(x.TenDuAn || "") + "</small></td><td data-n='Chủ trì'>" + E(x.ChuTri || "—") + "</td><td>" + E(lyDo(x)) + "</td>" +
                    "<td class='so' data-n='Tiến độ'>" + (x.TienDo != null ? so(x.TienDo, 1) + "%" : "—") + "</td><td class='so' data-n='Giờ 7 ngày'>" + so(x.Gio7Ngay, 1) + "</td>" +
                    (d.XemTien ? "<td class='so' data-n='Kế hoạch'>" + (x.KeHoach ? tien(x.KeHoach) : "—") + "</td><td class='so' data-n='Đã chi'>" + (x.ThucTe ? tien(x.ThucTe) : "—") + "</td>" : "") + "</tr>";
            }
            $b.html("<p class='sksk-ghi'>" + (d.TatCa ? "Mọi dự án đang chạy" : "Dự án bạn chủ trì") + " — cùng số màn Kế hoạch chi phí; dự báo khi xong = đã dùng ÷ tiến độ (tiến độ dưới 10% không dự báo).</p>" +
                "<div class='sksk-loc' role='group' aria-label='Lọc theo mức'><button type='button' class='btn btn-sm btn-light border is-chon' data-loc=''>Tất cả <b>" + ds.length + "</b></button>" +
                [["DO", d.SoDo], ["VANG", d.SoVang], ["CHUA", d.SoChua]].map(function (k) { return "<button type='button' class='btn btn-sm btn-light border' data-loc='" + k[0] + "'" + (k[1] ? "" : " disabled") + "><span class='sksk-den " + MUC[k[0]][0] + "'><i class='fas " + MUC[k[0]][2] + "'></i></span> " + MUC[k[0]][1] + " <b>" + (k[1] || 0) + "</b></button>"; }).join("") + "</div>" +
                "<div class='sksk-cuon'><table class='table table-sm sksk-co'><thead><tr><th>Mức</th><th>Dự án</th><th>Chủ trì</th><th>Lý do</th><th class='so'>Tiến độ</th><th class='so'>Giờ 7 ngày</th>" +
                (d.XemTien ? "<th class='so'>Kế hoạch</th><th class='so'>Đã chi</th>" : "") + "</tr></thead><tbody>" + ds.map(dong).join("") + "</tbody></table></div>");
            $b.on("click", "[data-loc]", function () {
                loc = this.getAttribute("data-loc"); $b.find("[data-loc]").removeClass("is-chon"); $(this).addClass("is-chon");
                $b.find("tbody tr").each(function () { this.hidden = !!loc && this.getAttribute("data-m") !== loc; });
            }).on("click keydown", "tbody tr", function (e) {
                if (e.type === "keydown" && e.key !== "Enter") return;
                var id = String(this.getAttribute("data-id") || "").toLowerCase();
                if (id) w.open("/KeHoachChiPhi/Index?" + (this.getAttribute("data-m") === "CHUA" ? "lap=" : "duAnId=") + encodeURIComponent(id), "_blank", "noopener");
            });
        }).fail(function (m) { $b.html("<p class='sksk-cho is-loi'>" + E(m) + "</p>"); });
    }

    w.SBSucKhoe = {
        duAnCo: duAnCo,   // 14/12 Workforce Đợt F
        coCau: coCau,
        coCauChuan: coCauChuan,
        phanLoai: phanLoai,
        phanLoaiTatCa: function (el) { phanLoai(null, null, null, el); },
        truocGhiGio: truocGhiGio,
        sauGhiGio: sauGhiGio,
        giaiTrinh: giaiTrinh,
        baoCaoLyDo: baoCaoLyDo,
        loiLo: loiLo,
        goiKhoan: goiKhoan,
        capBac: capBac,
        rnc: rnc,
        thanh: function (el, duAnId, o) { ve(el, duAnId, $.extend({ api: "qt-duan" }, o)); },
        banner: function (el, duAnId, o) { ve(el, duAnId, $.extend({ api: "qt-duan-cv", gon: true }, o)); },
        noiBo: noiBo
    };
})(window, jQuery);
