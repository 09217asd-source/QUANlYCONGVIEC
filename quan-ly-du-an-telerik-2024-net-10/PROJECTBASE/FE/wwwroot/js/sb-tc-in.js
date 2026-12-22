/* =====================================================================
   16/12/2026 — In dùng chung cho «Đề nghị chi», «Tạm ứng và thu hồi», «Thu – Chi (New)».
     SBTcIn.bang(trang, ky)      in danh sách: cùng cấu trúc { Ten, Cot, Dong } với sbXuatSo → bản in và Excel luôn cùng số
     SBTcIn.phieu(ds)            in phiếu tạm ứng / hoàn ứng / đề nghị thanh toán (mỗi phiếu một trang), có chữ ký theo bước duyệt
     SBTcIn.quyetToan(x, ds)     in biên bản quyết toán một khoản tạm ứng
   In qua khung ẩn (không mở cửa sổ mới nên không bị chặn). Màu in luôn đen trắng, không theo theme. Cần sb-phieuchi.js (đọc số tiền).
   ===================================================================== */
(function (w, $) {
    "use strict";
    if (w.SBTcIn) return;
    var T = w.SBTcDuyet, TOI_DA = 30;
    var LOAI = { TU: { man: "QuanLyTamUng", ten: "GIẤY ĐỀ NGHỊ TẠM ỨNG", ngan: "Tạm ứng" }, TT: { man: "QuanLyThanhToanTamUng", ten: "GIẤY THANH TOÁN TẠM ỨNG", ngan: "Hoàn ứng" }, DN: { man: "QuanLyDeNghiThanhToan", ten: "GIẤY ĐỀ NGHỊ THANH TOÁN", ngan: "Đề nghị thanh toán" } };
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v) { return v == null || v === "" ? "" : Math.round(Number(v) || 0).toLocaleString("vi-VN"); }
    function ngay(v) { var d = v ? kendo.parseDate(v) : null; return d ? kendo.toString(d, "dd/MM/yyyy") : ""; }
    function ngayChu(d) { return "Ngày " + kendo.toString(d, "dd") + " tháng " + kendo.toString(d, "MM") + " năm " + kendo.toString(d, "yyyy"); }
    function chu(v) { return w.SBPhieuChi ? w.SBPhieuChi.docTien(v) : ""; }

    var CSS = "@page{size:A4 HUONG;margin:10mm 12mm}*{box-sizing:border-box}html,body{margin:0;background:#fff;color:#000;font:13px/1.45 'Times New Roman',Times,serif}" +
        "h1{font-size:18px;margin:14px 0 2px;text-align:center}.giua{text-align:center}.nghieng{font-style:italic}.phai{text-align:right}.dv{font-weight:bold;text-transform:uppercase}" +
        "table.b{width:100%;border-collapse:collapse;margin:10px 0}table.b th,table.b td{border:1px solid #000;padding:4px 6px;vertical-align:top;overflow-wrap:anywhere}table.b th{text-align:center}table.b th:first-child{white-space:nowrap}table.b .s{text-align:right;white-space:nowrap}table.b .g{text-align:center;white-space:nowrap}" +
        "table.b thead{display:table-header-group}table.b tr,.ky{break-inside:avoid}tr.d td{font-weight:bold}" +
        ".gon{font-size:12px}.gon table.b th,.gon table.b td{padding:3px 5px}.tt{margin:12px 0 4px}.tt p{margin:4px 0}.trang+.trang{break-before:page}" +
        ".ky{break-before:avoid;display:flex;margin-top:14px;text-align:center}.ky div{flex:1;padding:0 4px}.ky b,.ky i,.ky span,.ky small{display:block}.ky i{font-size:12px}.ky span{margin-top:54px;min-height:1em}.ky small{font-size:11px}" +
        ".chan{margin-top:10px;font-size:11px;font-style:italic}";

    // tên công ty = đơn vị đang chọn
    var hua = null;
    function donVi() {
        if (!hua) hua = $.ajax({ url: "/TaiKhoan/GetDonViCuaToi", type: "POST", dataType: "json", global: false }).then(function (r) {
            var ds = (r && r.IsSuccess && r.Data) || [], c = ds.filter(function (x) { return x.IsDangChon; })[0] || (ds.length === 1 ? ds[0] : null);
            return c ? String(c.TenDonVi || "").trim() : "";
        }, function () { hua = null; return $.Deferred().resolve(""); });
        return hua;
    }
    function inRa(than, tieuDe, ngang) {
        $("#sbTcInKhung").remove();
        var f = $("<iframe id='sbTcInKhung' aria-hidden='true' tabindex='-1' style='position:fixed;left:-10000px;top:0;width:" + (ngang ? 1120 : 794) + "px;height:600px;border:0'></iframe>").appendTo(document.body)[0], d = f.contentDocument, ten = document.title;
        d.open(); d.write("<!doctype html><html lang='vi'><head><meta charset='utf-8'><title>" + E(tieuDe) + "</title><style>" + CSS.replace("HUONG", ngang ? "landscape" : "portrait") + "</style></head><body>" + than + "</body></html>"); d.close();
        setTimeout(function () {
            document.title = tieuDe;   // tên tệp khi «Lưu thành PDF»
            try { f.contentWindow.focus(); f.contentWindow.print(); } finally { setTimeout(function () { document.title = ten; }, 1000); }
        }, 150);
    }
    function o(v, k) { return k === "tien" || k === "so" ? "<td class='s'>" + so(v) + "</td>" : k === "ngay" ? "<td class='g'>" + ngay(v) + "</td>" : "<td>" + E(v) + "</td>"; }
    function bang(trang, ky) {
        return donVi().then(function (dv) {
            var ngang = trang.some(function (t) { return t.Cot.length > 6; });
            inRa(trang.map(function (t) {
                var tong = t.Cot.reduce(function (a, c) { return a + c.Rong; }, 0);
                return "<section class='trang" + (t.Cot.length > 8 ? " gon" : "") + "'><div class='dv'>" + E(dv) + "</div><h1>" + E(t.Ten.toUpperCase()) + "</h1><div class='giua nghieng'>" + E(ky) + "</div><table class='b'><colgroup>" +
                    t.Cot.map(function (c) { return "<col style='width:" + (c.Rong / tong * 100).toFixed(2) + "%'>"; }).join("") + "</colgroup><thead><tr>" + t.Cot.map(function (c) { return "<th>" + E(c.Ten) + "</th>"; }).join("") + "</tr></thead><tbody>" +
                    t.Dong.map(function (r) { return "<tr" + (r.Dam ? " class='d'" : "") + ">" + t.Cot.map(function (c, i) { return o(r.O[i], c.Kieu); }).join("") + "</tr>"; }).join("") + "</tbody></table></section>";
            }).join("") + kyTen([["Người lập", ""], ["Kế toán", ""], ["Giám đốc", ""]]), trang[0].Ten, ngang);
        });
    }
    function kyTen(ds) { return "<div class='ky'>" + ds.map(function (k) { return "<div><b>" + k[0] + "</b><i>(Ký, họ tên)</i><span>" + E(k[1]) + "</span>" + (k[2] ? "<small>" + E(k[2]) + "</small>" : "") + "</div>"; }).join("") + "</div>"; }

    function motPhieu(x, p, d, dv) {
        var l = LOAI[x.Loai], h = p.Phieu || {}, g = d.Phieu || {}, ls = d.LichSu || [], dong = (p.Dong && p.Dong.length ? p.Dong : h.Dong) || [], tien = Number(h.SoTien) || 0;
        var ng = kendo.parseDate(h.Ngay || x.NgayPhieu || g.NgayTao) || new Date(), coGhi = dong.some(function (r) { return r.GhiChu; });
        // người đã duyệt ở từng bước: chỉ ghi khi phiếu đã qua bước đó; ngày lấy từ lịch sử duyệt
        function ky(buoc, ten) {
            if (!ten || !(Number(g.BuocSo) > buoc)) return ["", ""];
            var c = ls.filter(function (r) { return r.NguoiThaoTac === ten && r.Action === "Gửi"; }).pop();
            return [ten, "Đã duyệt trên phần mềm" + (c ? " " + ngay(c.NgayTao) : "")];
        }
        var tp = ky(2, g.TenTruongPhong), kt = ky(3, g.TenKeToan), gd = g.BoQuaCeo ? ["", "Không cần duyệt, dưới hạn mức"] : ky(4, g.TenCeo);
        var tt = { NHAP: "BẢN NHÁP, CHƯA GỬI DUYỆT", TRALAI: "PHIẾU BỊ TRẢ LẠI", TUCHOI: "PHIẾU BỊ TỪ CHỐI" }[g.Buoc] || (/^(DADUYET|DACHI)$/.test(g.Buoc) ? "" : "PHIẾU CHƯA DUYỆT XONG");
        var t = "<section class='trang'><div class='dv'>" + E(dv) + "</div><h1>" + l.ten + "</h1><div class='giua nghieng'>" + ngayChu(ng) + (h.So ? " · Số: " + E(h.So) : "") + "</div>" + (tt ? "<div class='giua'><b>" + tt + "</b></div>" : "") +
            "<div class='tt'><p>Người đề nghị: <b>" + E(g.TenNguoiLap || g.NguoiLap || x.TenNguoiLap || "") + "</b></p>" + (x.MaDuAn || x.TenDuAn ? "<p>Dự án: " + E([x.MaDuAn, x.TenDuAn].filter(Boolean).join(" - ")) + "</p>" : "") +
            "<p>" + (x.Loai === "TU" ? "Lý do tạm ứng: " : "Nội dung: ") + E(h.LyDo || x.NoiDung || "") + "</p>" + (h.GhiChu ? "<p>Ghi chú: " + E(h.GhiChu) + "</p>" : "") + "</div>";
        t += "<table class='b'><thead><tr><th style='width:6%'>STT</th><th>Nội dung</th><th style='width:9%'>ĐVT</th><th style='width:9%'>" + (x.Loai === "TT" ? "Số lần" : "Số lượng") + "</th><th style='width:14%'>Đơn giá</th><th style='width:15%'>Thành tiền</th>" + (coGhi ? "<th style='width:16%'>Ghi chú</th>" : "") + "</tr></thead><tbody>" +
            dong.map(function (r, i) { return "<tr><td class='g'>" + (i + 1) + "</td><td>" + E(r.NoiDung) + "</td><td class='g'>" + E(r.DonViTinh) + "</td><td class='s'>" + so(r.SoLuong) + "</td><td class='s'>" + so(r.DonGia) + "</td><td class='s'>" + so(r.ThanhTien) + "</td>" + (coGhi ? "<td>" + E(r.GhiChu) + "</td>" : "") + "</tr>"; }).join("") +
            "<tr class='d'><td colspan='5'>" + (x.Loai === "TT" ? "Tổng thực chi" : "Tổng cộng") + "</td><td class='s'>" + so(tien) + "</td>" + (coGhi ? "<td></td>" : "") + "</tr>";
        var doc = tien;
        if (x.Loai === "TT") {
            var ung = Number(h.DaUng) || 0, lech = tien - ung; doc = Math.abs(lech);
            t += "<tr><td colspan='5'>Đã tạm ứng</td><td class='s'>" + so(ung) + "</td>" + (coGhi ? "<td></td>" : "") + "</tr><tr class='d'><td colspan='5'>" + (lech < 0 ? "Hoàn lại công ty" : "Công ty trả thêm") + "</td><td class='s'>" + so(doc) + "</td>" + (coGhi ? "<td></td>" : "") + "</tr>";
        }
        return t + "</tbody></table><p>Bằng chữ: <i>" + E(chu(doc)) + "</i></p>" + (h.SoTep ? "<p>Kèm theo: " + h.SoTep + " tệp chứng từ</p>" : "") +
            kyTen([["Người đề nghị", g.TenNguoiLap || ""], ["Trưởng phòng", tp[0], tp[1]], ["Kế toán", kt[0], kt[1]], ["Giám đốc", gd[0], gd[1]]]) + "</section>";
    }
    function phieu(ds) {
        ds = [].concat(ds || []);
        if (!ds.length) return $.Deferred().resolve().promise();
        if (ds.length > TOI_DA) { T.bao(false, "Mỗi lần in tối đa " + TOI_DA + " phiếu, bạn đang chọn " + ds.length + "."); return $.Deferred().resolve().promise(); }
        var kq = [];
        function doc(i) {   // lần lượt từng phiếu, lỗi một phiếu thì dừng và báo, không in thiếu
            if (i >= ds.length) return $.Deferred().resolve().promise();
            var x = ds[i];
            return $.when($.ajax({ url: "/" + LOAI[x.Loai].man + "/InPhieu", data: { id: x.Id }, dataType: "json", global: false, cache: false }).then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không đọc được phiếu.").promise(); }, function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); }),
                T.api(x.Loai, "ls", { Id: x.Id })).then(function (p, d) { kq.push([x, p, d || {}]); return doc(i + 1); });
        }
        return $.when(donVi(), doc(0)).then(function (dv) {
            inRa(kq.map(function (k) { return motPhieu(k[0], k[1], k[2], dv); }).join(""), ds.length === 1 ? LOAI[ds[0].Loai].ngan + " " + (kq[0][2].Phieu && kq[0][2].Phieu.TenNguoiLap || "") : "In " + ds.length + " phiếu", false);
        }, function (m) { T.bao(false, typeof m === "string" ? m : "Chưa in được, hãy thử lại."); });
    }

    // x = khoản tạm ứng, ds = các lần quyết toán (ThuHoiApi/chitiet); chỉ in lần đã xác nhận
    function quyetToan(x, ds) {
        var HT = { CK: "chuyển khoản", TM: "tiền mặt", TL: "đã trừ lương" }, da = ds.filter(function (r) { return r.TrangThai === 1; }), cho = ds.filter(function (r) { return r.TrangThai === 0; }), n = 1, con = Number(x.ConLai) || 0;
        function r(nd, ng, sct, tien) { return "<tr><td class='g'>" + (n++) + "</td><td>" + E(nd) + "</td><td class='g'>" + ngay(ng) + "</td><td>" + E(sct) + "</td><td class='s'>" + so(tien) + "</td></tr>"; }
        return donVi().then(function (dv) {
            inRa("<section class='trang'><div class='dv'>" + E(dv) + "</div><h1>BIÊN BẢN QUYẾT TOÁN TẠM ỨNG</h1><div class='giua nghieng'>" + ngayChu(new Date()) + "</div><div class='tt'><p>Người nhận tạm ứng: <b>" + E(x.TenNguoi) + "</b></p>" +
                (x.MaDuAn || x.TenDuAn ? "<p>Dự án: " + E([x.MaDuAn, x.TenDuAn].filter(Boolean).join(" - ")) + "</p>" : "") + "<p>Nội dung tạm ứng: " + E(x.NoiDung) + "</p><p>Ngày nhận: " + ngay(x.NgayChi) + ". Hạn quyết toán: " + ngay(x.Han) + "</p><p>Số tiền đã nhận: <b>" + so(x.SoTien) + " đ</b></p></div>" +
                "<table class='b'><thead><tr><th style='width:6%'>STT</th><th>Nội dung quyết toán</th><th style='width:13%'>Ngày</th><th style='width:18%'>Số chứng từ</th><th style='width:17%'>Số tiền</th></tr></thead><tbody>" +
                (x.TTId && x.TTDuyet ? r("Phiếu hoàn ứng đã duyệt", null, "", Number(x.SoTien) - Number(x.TTThua || 0)) : "") +
                da.map(function (k) { return r((k.Kieu === "HD" ? "Hoá đơn" : "Nộp lại tiền, " + (HT[k.HinhThuc] || "")) + (k.NoiDung ? ": " + k.NoiDung : ""), k.Ngay, k.SoChungTu, k.SoTien); }).join("") +
                "<tr class='d'><td colspan='4'>Đã quyết toán</td><td class='s'>" + so(Number(x.SoTien) - con) + "</td></tr><tr class='d'><td colspan='4'>Còn phải thu</td><td class='s'>" + so(con) + "</td></tr></tbody></table>" +
                "<p>Còn phải thu bằng chữ: <i>" + E(chu(con)) + "</i></p>" + (cho.length ? "<p class='chan'>Còn " + cho.length + " lần gửi chờ xác nhận, chưa tính vào biên bản này.</p>" : "") +
                kyTen([["Người nhận tạm ứng", x.TenNguoi], ["Kế toán", ""], ["Giám đốc", ""]]) + "</section>", "Quyết toán tạm ứng " + x.TenNguoi, false);
        });
    }
    w.SBTcIn = { bang: bang, phieu: phieu, quyetToan: quyetToan };
})(window, window.jQuery);
