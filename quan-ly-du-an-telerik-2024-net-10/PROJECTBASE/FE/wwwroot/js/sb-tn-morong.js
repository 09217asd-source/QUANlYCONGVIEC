/* sb-tn-morong.js — «Chấm công – Thu nhập» MỞ RỘNG · Đợt 1: Xuất Excel (mẫu mở rộng) (16/12/2026) · Đợt 3: tab «KPI mới» màn Thu nhập (17/12/2026, quyền «luong_thunhap_kpimoicontroller»: Xem · Thêm quy tắc · Duyệt chốt) · Đợt 2: Gửi thông báo Telegram (17/12/2026, quyền «luong_thunhap_guitelegramcontroller»: Xem = nhật ký / xem trước, Thêm = gửi)
   Chủ dự án «Duyệt, làm Đợt 1» — đề xuất DOCUMENTS/NhanSu/ChamCongThuNhap/MoRong/DeXuat_MoRong_XuatExcel_Telegram_KPI_16-12.md.
   CHỈ THÊM: nút «Xuất Excel (mẫu mở rộng)» cạnh nút xuất cũ (nút cũ giữ nguyên). Hiện khi có chức năng SYS_MENU
   «luong_thunhap_xuatexcelmorongcontroller» (admin / CEO tick ở /VaiTro).
   Số liệu lấy lại từ API sẵn có — giữ nguyên phạm vi quyền của từng API, không công thức mới:
     · màn lương (/Luong/ThuNhap, /Luong/TongThuNhap): /Luong/TncnApi/tong-thu-nhap từng tháng + /Luong/MoRongApi/kpi (điểm KPI, ngày công)
     · màn Tiền công (/ChamCongNhanVien/TienCong*, SanLuongThuNhap): /ChamCongNhanVien/SanLuongThuNhapApi/ds (DongBo 0 — chỉ đọc) từng dự án × tháng
   Tệp dựng ở BE bằng Aspose.Cells (/Luong/MoRongApi/xuat). Không ghi CCCD / SĐT / địa chỉ; sheet chuyển khoản chỉ khi có quyền «Chuyển khoản MB». */
(function (w, $) {
    "use strict";
    if (!$ || w.SBTnMoRong) return;
    var API = "/Luong/MoRongApi/";
    var Q = null, quyenP = null;

    function n(x) { x = Number(x); return isFinite(x) ? x : 0; }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function lo(s) { return String(s || "").toLowerCase(); }
    function bao(ok, m) { try { if (ok && w.showSuccessNotify) return showSuccessNotify(m); if (!ok && w.showErrorNotify) return showErrorNotify(m); } catch (e) { } if (!ok) alert(m); }
    function api(url, d) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập." : "Không kết nối được máy chủ."); });
    }
    function quyen() {
        if (!quyenP) quyenP = api(API + "quyen", {}).then(function (d) { Q = d || {}; return Q; }, function () { Q = {}; return Q; });
        return quyenP;
    }
    function thangNay() { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2); }
    function dsThang(tu, den) {
        if (tu > den) { var t = tu; tu = den; den = t; }
        var a = [], y = +tu.slice(0, 4), m = +tu.slice(5, 7);
        while (a.length < 12) { var k = y + "-" + ("0" + m).slice(-2); a.push(k); if (k >= den) break; m++; if (m > 12) { m = 1; y++; } }
        return a;
    }
    function cuoiThang(k) { var y = +k.slice(0, 4), m = +k.slice(5, 7); return k + "-" + ("0" + new Date(y, m, 0).getDate()).slice(-2); }
    function nhanThang(k) { return k.slice(5, 7) + "/" + k.slice(0, 4); }
    // chạy lần lượt tối đa 3 lệnh cùng lúc
    function chayLan(viec, soLuong, moi) {
        var d = $.Deferred(), kq = new Array(viec.length), i = 0, xong = 0, loi = null;
        if (!viec.length) return d.resolve(kq).promise();
        function tiep() {
            if (loi) return;
            if (i >= viec.length) return;
            var j = i++;
            viec[j]().then(function (x) { kq[j] = x; xong++; if (moi) moi(xong, viec.length); if (xong === viec.length) d.resolve(kq); else tiep(); },
                function (e) { loi = e; d.reject(e); });
        }
        for (var k = 0; k < Math.min(soLuong || 3, viec.length); k++) tiep();
        return d.promise();
    }

    /* ---------------- hộp chọn ---------------- */
    function hop(cfg) {
        $("#tnmrHop").remove();
        var t0 = cfg.thang || thangNay();
        var html = '<div class="tnmr-nen" id="tnmrHop" role="dialog" aria-modal="true" aria-labelledby="tnmrTieuDe"><div class="tnmr-hop">' +
            '<div class="tnmr-dau"><h3 id="tnmrTieuDe"><i class="fas fa-file-excel" aria-hidden="true"></i>Xuất Excel (mẫu mở rộng)</h3>' +
            '<button type="button" class="tnmr-tat" data-tat title="Đóng (Esc)" aria-label="Đóng"><i class="fas fa-times" aria-hidden="true"></i></button></div>' +
            '<div class="tnmr-than">' +
            '<div class="tnmr-hang"><label><span>Từ tháng</span><input type="month" id="tnmrTu" value="' + esc(cfg.tu || t0) + '" /></label>' +
            '<label><span>Đến tháng</span><input type="month" id="tnmrDen" value="' + esc(t0) + '" /></label></div>' +
            '<div class="tnmr-gat" role="group" aria-label="Gộp theo">' + cfg.gop.map(function (g, i) {
                return '<label><input type="radio" name="tnmrGop" value="' + g[0] + '"' + (i ? "" : " checked") + ' /><span>' + esc(g[1]) + '</span></label>';
            }).join("") + '</div>' +
            (cfg.phamVi ? '<div class="tnmr-gat" role="group" aria-label="Phạm vi">' + cfg.phamVi.map(function (g, i) {
                return '<label><input type="radio" name="tnmrPv" value="' + g[0] + '"' + (i ? "" : " checked") + ' /><span>' + esc(g[1]) + '</span></label>';
            }).join("") + '</div>' : "") +
            '<p class="tnmr-ghi"><i class="fas fa-info-circle" aria-hidden="true"></i>' + esc(cfg.ghi) + ' Tối đa 12 tháng. Không xuất CCCD / số điện thoại.' +
            (Q && Q.ChuyenKhoan && cfg.coCk ? " Có thêm sheet chuyển khoản (bạn có quyền «Chuyển khoản MB»)." : "") + '</p>' +
            '<div class="tnmr-tien" id="tnmrTien" hidden></div></div>' +
            '<div class="tnmr-chan sb-hang-nut"><button type="button" class="btn btn-default" data-tat>Huỷ</button>' +
            '<button type="button" class="btn btn-default chinh" id="tnmrXuat"><i class="fas fa-file-download" aria-hidden="true"></i><span>Xuất Excel</span></button></div>' +
            '</div></div>';
        var $h = $(html).appendTo(document.body);
        function dong() { $h.remove(); $(document).off("keydown.tnmr"); }
        $h.on("click", "[data-tat]", dong).on("mousedown", function (e) { if (e.target === this) dong(); });
        $(document).on("keydown.tnmr", function (e) { if (e.key === "Escape") dong(); });
        $h.on("click", "#tnmrXuat", function () {
            var tu = $("#tnmrTu").val(), den = $("#tnmrDen").val();
            if (!/^\d{4}-\d{2}$/.test(tu) || !/^\d{4}-\d{2}$/.test(den)) return bao(false, "Chọn đủ Từ tháng / Đến tháng.");
            var thang = dsThang(tu, den), gop = $h.find("input[name=tnmrGop]:checked").val(), pv = $h.find("input[name=tnmrPv]:checked").val();
            var $n = $(this).prop("disabled", true), $t = $("#tnmrTien").prop("hidden", false).text("Đang lấy số liệu…");
            cfg.lam({ thang: thang, gop: gop, pv: pv }, function (a, b) { $t.text("Đang lấy số liệu… " + a + "/" + b); })
                .then(function (req) { $t.text("Đang dựng tệp Excel…"); return api(API + "xuat", req); })
                .then(function (f) { taiTep(f); dong(); bao(true, "Đã xuất " + (f && f.TenTep || "tệp Excel") + "."); },
                    function (e) { $n.prop("disabled", false); $t.text(""); bao(false, typeof e === "string" ? e : "Không xuất được."); });
        });
        setTimeout(function () { $h.find("#tnmrXuat").trigger("focus"); }, 30);
    }
    function taiTep(f) {
        if (!f || !f.Base64) throw "Máy chủ không trả tệp.";
        var bin = atob(f.Base64), u = new Uint8Array(bin.length);
        for (var i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i);
        var b = new Blob([u], { type: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" });
        var a = document.createElement("a"); a.href = URL.createObjectURL(b); a.download = f.TenTep || "ThuNhap_MoRong.xlsx";
        document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 1500);
    }
    function tieuDe(ten, ky) {
        return [{ Chu: "HỆ THỐNG SMARTBEE", Dam: true, Co: 10 }, { Chu: ten, Dam: true, Co: 14, CanGiua: true }, { Chu: ky, Nghieng: true, CanGiua: true }];
    }
    function chanTrang() { var d = new Date(); return ["Xuất lúc " + d.toLocaleString("vi-VN") + " — số liệu đọc từ phần mềm theo phạm vi quyền của người xuất; không tính lại số."]; }
    function cot(ten, kieu, rong) { var c = { Ten: ten, Kieu: kieu || "chu" }; if (rong) c.Rong = rong; return c; }

    /* ---------------- màn lương: tổng thu nhập + KPI ---------------- */
    function locTtn() {
        var g = function (id) { var e = document.getElementById(id); return e ? (e.value || e.getAttribute("data-chon") || null) : null; };
        return { DoiTuong: g("ttnDt"), PhongBanId: g("ttnPb"), NhanSuId: g("ttnNs") };
    }
    function lamLuong(o, moi) {
        var loc = locTtn();
        var viec = o.thang.map(function (k) {
            return function () { return api("/Luong/TncnApi/tong-thu-nhap?sbph=luong", $.extend({ TuNgay: k + "-01", DenNgay: cuoiThang(k) }, loc)); };
        });
        return chayLan(viec, 3, moi).then(function (ds) {
            var dong = [], ids = {};
            ds.forEach(function (d, i) {
                ((d && d.CaNhan) || []).forEach(function (p) { ids[lo(p.Id)] = p.Id; dong.push($.extend({ _k: o.thang[i] }, p)); });
            });
            if (!dong.length) return $.Deferred().reject("Không có số liệu thu nhập trong kỳ đã chọn.");
            var idArr = Object.keys(ids).map(function (k) { return ids[k]; });
            return api(API + "kpi", { Tu: o.thang[0], Den: o.thang[o.thang.length - 1], NhanSuIds: idArr }).then(function (kp) {
                var mk = {};
                ((kp && kp.Dong) || []).forEach(function (x) { mk[lo(x.NhanSuId) + "|" + x.Nam + "-" + ("0" + x.Thang).slice(-2)] = x; });
                return dungLuong(o, dong, mk);
            });
        });
    }
    function dungLuong(o, dong, mk) {
        var ky = "Kỳ: " + nhanThang(o.thang[0]) + (o.thang.length > 1 ? " – " + nhanThang(o.thang[o.thang.length - 1]) : "");
        dong.forEach(function (p) { p._kpi = mk[lo(p.Id) + "|" + p._k] || {}; });
        dong.sort(function (a, b) { return (a._k < b._k ? -1 : a._k > b._k ? 1 : 0) || String(a.PhongBan || "").localeCompare(String(b.PhongBan || ""), "vi") || String(a.HoTen || "").localeCompare(String(b.HoTen || ""), "vi"); });
        // tổng hợp theo nhân sự / bộ phận
        var nhom = {}, theoPb = o.gop === "pb";
        dong.forEach(function (p) {
            var k = theoPb ? (p.PhongBan || "(Chưa có phòng ban)") : lo(p.Id);
            var g = nhom[k] || (nhom[k] = { p: p, ng: {}, sl: 0, cong: 0, tn: 0, th: 0, bh: 0, thue: 0, gt: 0, tnh: 0, dn: 0, chi: 0, dk: 0, sd: 0, tl: 0, gio: 0 });
            g.ng[lo(p.Id)] = 1; g.sl++;
            g.cong += n(p._kpi.NgayCong); g.tn += n(p.ThuNhap); g.th += n(p.Thuong); g.bh += n(p.BH); g.thue += n(p.Thue);
            g.gt += n(p.Khac); g.tnh += n(p.ThucNhan); g.dn += n(p.BhDn); g.chi += n(p.ChiNS);
            if (p._kpi.Diem != null) { g.dk += n(p._kpi.Diem); g.sd++; } g.tl += n(p._kpi.DiemTichLuy); g.gio += n(p._kpi.GioCong);
        });
        var keys = Object.keys(nhom).sort(function (a, b) { var x = nhom[a].p, y = nhom[b].p; return theoPb ? a.localeCompare(b, "vi") : (String(x.PhongBan || "").localeCompare(String(y.PhongBan || ""), "vi") || String(x.HoTen || "").localeCompare(String(y.HoTen || ""), "vi")); });
        var shTong = theoPb ? {
            Ten: "Tổng hợp theo bộ phận", TieuDe: tieuDe("TỔNG HỢP CHẤM CÔNG – THU NHẬP THEO BỘ PHẬN", ky), Tong: true, ChanTrang: chanTrang(),
            Cot: [cot("STT", "stt"), cot("Bộ phận"), cot("Số người", "so"), cot("Ngày công", "gio"), cot("Giờ công (KPI)", "gio"), cot("Tổng thu nhập", "tien"), cot("Thưởng", "tien"), cot("BH người LĐ", "tien"), cot("Thuế TNCN", "tien"), cot("Giảm trừ khác", "tien"), cot("Thực nhận", "tien"), cot("BH công ty đóng", "tien"), cot("Chi nhân sự", "tien"), cot("Điểm KPI bình quân", "diem")],
            Dong: keys.map(function (k, i) { var g = nhom[k]; return [i + 1, k, Object.keys(g.ng).length, g.cong, g.gio, g.tn, g.th, g.bh, g.thue, g.gt, g.tnh, g.dn, g.chi, g.sd ? Math.round(g.dk / g.sd * 10) / 10 : ""]; })
        } : {
            Ten: "Tổng hợp theo nhân sự", TieuDe: tieuDe("TỔNG HỢP CHẤM CÔNG – THU NHẬP THEO NHÂN SỰ", ky), Tong: true, ChanTrang: chanTrang(),
            Cot: [cot("STT", "stt"), cot("Mã NS"), cot("Họ và tên"), cot("Bộ phận"), cot("Nhóm"), cot("Số tháng", "so"), cot("Ngày công", "gio"), cot("Giờ công (KPI)", "gio"), cot("Tổng thu nhập", "tien"), cot("Thưởng", "tien"), cot("BH người LĐ", "tien"), cot("Thuế TNCN", "tien"), cot("Giảm trừ khác", "tien"), cot("Thực nhận", "tien"), cot("Chi nhân sự", "tien"), cot("Điểm KPI bình quân", "diem"), cot("Điểm tích luỹ", "diem")],
            Dong: keys.map(function (k, i) { var g = nhom[k], p = g.p; return [i + 1, p.Ma || "", p.HoTen || "", p.PhongBan || "", p.Nhom || "", g.sl, g.cong, g.gio, g.tn, g.th, g.bh, g.thue, g.gt, g.tnh, g.chi, g.sd ? Math.round(g.dk / g.sd * 10) / 10 : "", g.tl]; })
        };
        var shCt = {
            Ten: "Chi tiết theo tháng", TieuDe: tieuDe("CHI TIẾT CHẤM CÔNG – THU NHẬP – KPI THEO THÁNG", ky), Tong: true, ChanTrang: chanTrang(),
            Cot: [cot("STT", "stt"), cot("Tháng"), cot("Mã NS"), cot("Họ và tên"), cot("Bộ phận"), cot("Nhóm"), cot("Ngày công chuẩn", "gio"), cot("Ngày công thực tế", "gio"), cot("Tổng thu nhập", "tien"), cot("Thưởng", "tien"), cot("BH người LĐ", "tien"), cot("Thuế TNCN", "tien"), cot("Giảm trừ khác", "tien"), cot("Thực nhận", "tien"), cot("BH công ty đóng", "tien"), cot("Chi nhân sự", "tien"), cot("Điểm KPI", "diem"), cot("Xếp loại"), cot("Giờ công (KPI)", "gio"), cot("Điểm tích luỹ", "diem")],
            Dong: dong.map(function (p, i) {
                var k = p._kpi;
                return [i + 1, nhanThang(p._k), p.Ma || "", p.HoTen || "", p.PhongBan || "", p.Nhom || "", k.SoNgayCongChuan, k.NgayCong, n(p.ThuNhap), n(p.Thuong), n(p.BH), n(p.Thue), n(p.Khac), n(p.ThucNhan), n(p.BhDn), n(p.ChiNS), k.Diem, k.XepLoai || "", k.GioCong, k.DiemTichLuy];
            })
        };
        return { TenTep: "ThuNhap_MoRong_" + o.thang[0].replace("-", "") + (o.thang.length > 1 ? "-" + o.thang[o.thang.length - 1].replace("-", "") : ""), Sheets: [shTong, shCt] };
    }

    /* ---------------- màn Tiền công: dự án × tháng ---------------- */
    function lamDuAn(o, moi) {
        var $s = $("#sltnDuAn"), da = [];
        if (o.pv === "tatca") $s.find("option").each(function () { if (this.value) da.push({ Id: this.value, Ten: $(this).attr("data-ten") || $(this).text(), Ma: $(this).attr("data-ma") || "" }); });
        else if ($s.val()) { var op = $s.find("option:selected"); da.push({ Id: $s.val(), Ten: op.attr("data-ten") || op.text(), Ma: op.attr("data-ma") || "" }); }
        if (!da.length) return $.Deferred().reject("Chọn dự án trước khi xuất.");
        if (da.length * o.thang.length > 240) return $.Deferred().reject("Quá nhiều dự án × tháng (" + da.length + " × " + o.thang.length + "). Thu hẹp kỳ hoặc chọn một dự án.");
        var cap = [];
        da.forEach(function (d) { o.thang.forEach(function (k) { cap.push({ da: d, k: k }); }); });
        var viec = cap.map(function (c) { return function () { return api("/ChamCongNhanVien/SanLuongThuNhapApi/ds", { DuAnId: c.da.Id, Thang: c.k, DongBo: 0 }).then(function (d) { return d; }, function (e) { return { _loi: e }; }); }; });
        return chayLan(viec, 3, moi).then(function (ds) {
            var bo = [];
            ds.forEach(function (d, i) { if (d && !d._loi && (d.Nguoi || []).length) bo.push({ da: cap[i].da, k: cap[i].k, d: d }); });
            if (!bo.length) return $.Deferred().reject("Không có số liệu chấm công / tiền công trong kỳ đã chọn.");
            return dungDuAn(o, bo);
        });
    }
    function dungDuAn(o, bo) {
        var ky = "Kỳ: " + nhanThang(o.thang[0]) + (o.thang.length > 1 ? " – " + nhanThang(o.thang[o.thang.length - 1]) : "");
        var dong = [];
        bo.forEach(function (b) {
            var duan = b.d.DuAn || {};
            (b.d.Nguoi || []).forEach(function (p) { dong.push({ k: b.k, ma: duan.MaDuAn || b.da.Ma, ten: duan.TenDuAn || b.da.Ten, p: p, viec: (b.d.Viec || []).filter(function (v) { return lo(v.NhanSuId) === lo(p.NhanSuId); }) }); });
        });
        // Tổng hợp theo dự án hoặc theo nhân sự
        var nhom = {}, theoDa = o.gop === "da";
        dong.forEach(function (x) {
            var k = theoDa ? x.ma + "|" + x.ten : lo(x.p.NhanSuId);
            var g = nhom[k] || (nhom[k] = { x: x, ng: {}, da: {}, gio: 0, ot: 0, cong: 0, ngay: 0, hc: 0, tot: 0, them: 0, tt: 0, con: 0 });
            g.ng[lo(x.p.NhanSuId)] = 1; g.da[x.ma] = 1;
            g.gio += n(x.p.Gio); g.ot += n(x.p.OT); g.cong += n(x.p.Cong); g.ngay += n(x.p.SoNgay);
            g.hc += n(x.p.TienTrongGio); g.tot += n(x.p.TienOT); g.them += n(x.p.TienThem); g.tt += n(x.p.ThanhTien); g.con += n(x.p.ConLai);
        });
        var keys = Object.keys(nhom).sort(function (a, b) { var x = nhom[a].x, y = nhom[b].x; return theoDa ? a.localeCompare(b, "vi") : String(x.p.HoTen || "").localeCompare(String(y.p.HoTen || ""), "vi"); });
        var shTong = theoDa ? {
            Ten: "Tổng hợp theo dự án", TieuDe: tieuDe("TỔNG HỢP CHẤM CÔNG – TIỀN CÔNG THEO DỰ ÁN", ky), Tong: true, ChanTrang: chanTrang(),
            Cot: [cot("STT", "stt"), cot("Mã dự án"), cot("Tên dự án", "chu", 46), cot("Số người", "so"), cot("Ngày làm", "so"), cot("Giờ hành chính", "gio"), cot("Giờ OT", "gio"), cot("Công (8h)", "gio"), cot("Tiền trong giờ", "tien"), cot("Tiền OT", "tien"), cot("Tiền thêm", "tien"), cot("Thành tiền", "tien"), cot("Còn phải trả", "tien")],
            Dong: keys.map(function (k, i) { var g = nhom[k]; return [i + 1, g.x.ma, g.x.ten, Object.keys(g.ng).length, g.ngay, g.gio, g.ot, g.cong, g.hc, g.tot, g.them, g.tt, g.con]; })
        } : {
            Ten: "Tổng hợp theo nhân sự", TieuDe: tieuDe("TỔNG HỢP CHẤM CÔNG – TIỀN CÔNG THEO NHÂN SỰ", ky), Tong: true, ChanTrang: chanTrang(),
            Cot: [cot("STT", "stt"), cot("Mã NS"), cot("Họ và tên"), cot("Số dự án", "so"), cot("Ngày làm", "so"), cot("Giờ hành chính", "gio"), cot("Giờ OT", "gio"), cot("Công (8h)", "gio"), cot("Tiền trong giờ", "tien"), cot("Tiền OT", "tien"), cot("Tiền thêm", "tien"), cot("Thành tiền", "tien"), cot("Còn phải trả", "tien")],
            Dong: keys.map(function (k, i) { var g = nhom[k], p = g.x.p; return [i + 1, p.MaNhanSu || "", p.HoTen || "", Object.keys(g.da).length, g.ngay, g.gio, g.ot, g.cong, g.hc, g.tot, g.them, g.tt, g.con]; })
        };
        var sheets = [shTong];
        // theo từng tháng: «Chấm công» (CV1–CV4) + «Bảng tính» như mẫu bảng thanh toán tiền lương
        o.thang.forEach(function (k) {
            var dk = dong.filter(function (x) { return x.k === k; });
            if (!dk.length) return;
            var t = +k.slice(5, 7);
            dk.sort(function (a, b) { return a.ma.localeCompare(b.ma, "vi") || String(a.p.HoTen || "").localeCompare(String(b.p.HoTen || ""), "vi"); });
            sheets.push({
                Ten: "Chấm công T" + t + (o.thang.length > 12 ? "" : "") + "-" + k.slice(2, 4), TieuDe: tieuDe("BẢNG CHẤM CÔNG THÁNG " + nhanThang(k), "Giờ hành chính / OT / công việc trong tháng"), Tong: true, ChanTrang: chanTrang(),
                Cot: [cot("STT", "stt"), cot("Họ và tên"), cot("Mã NS"), cot("Mã DA"), cot("Ngày làm", "so"), cot("Giờ HC", "gio"), cot("Giờ OT", "gio"), cot("Tổng giờ", "gio"), cot("Công (8h)", "gio"), cot("CV1"), cot("Giờ CV1", "gio"), cot("CV2"), cot("Giờ CV2", "gio"), cot("CV3"), cot("Giờ CV3", "gio"), cot("CV4"), cot("Giờ CV4", "gio"), cot("Việc khác (giờ)", "gio")],
                Dong: dk.map(function (x, i) {
                    var v = x.viec.slice().sort(function (a, b) { return (n(b.Gio) + n(b.OT)) - (n(a.Gio) + n(a.OT)); }), r = [i + 1, x.p.HoTen || "", x.p.MaNhanSu || "", x.ma, n(x.p.SoNgay), n(x.p.Gio), n(x.p.OT), n(x.p.Gio) + n(x.p.OT), n(x.p.Cong)], khac = 0;
                    for (var j = 0; j < 4; j++) { var c = v[j]; r.push(c ? (c.TenGoi || c.Ma || "") : ""); r.push(c ? n(c.Gio) + n(c.OT) : ""); }
                    v.slice(4).forEach(function (c) { khac += n(c.Gio) + n(c.OT); });
                    r.push(khac || ""); return r;
                })
            });
            sheets.push({
                Ten: "Bảng tính T" + t + "-" + k.slice(2, 4), TieuDe: tieuDe("BẢNG THANH TOÁN TIỀN CÔNG THÁNG " + nhanThang(k), "Đơn giá bình quân = thành tiền ÷ giờ (theo cách tính của từng công việc)"), Tong: true, ChanTrang: chanTrang(),
                Cot: [cot("STT", "stt"), cot("Họ và tên"), cot("Mã NS"), cot("Mã DA"), cot("Giờ HC", "gio"), cot("Đơn giá HC / giờ", "dongia"), cot("Thành tiền HC", "tien"), cot("Giờ OT", "gio"), cot("Đơn giá OT / giờ", "dongia"), cot("Thành tiền OT", "tien"), cot("Tiền thêm", "tien"), cot("Tổng chi", "tien"), cot("Đã chi trả", "tien"), cot("Còn phải trả", "tien"), cot("Ghi chú")],
                Dong: dk.map(function (x, i) {
                    var p = x.p, g = n(p.Gio), ot = n(p.OT);
                    return [i + 1, p.HoTen || "", p.MaNhanSu || "", x.ma, g, g ? Math.round(n(p.TienTrongGio) / g) : "", n(p.TienTrongGio), ot, ot ? Math.round(n(p.TienOT) / ot) : "", n(p.TienOT), n(p.TienThem), n(p.ThanhTien), n(p.ThanhTien) - n(p.ConLai), n(p.ConLai), p.DaKhoa ? "Đã khoá" : (n(p.SoDonGia) > 1 ? "Nhiều đơn giá" : "")];
                })
            });
        });
        // chuyển khoản (BE bỏ khi người xuất không có quyền «Chuyển khoản MB»)
        var ck = {};
        dong.forEach(function (x) {
            var p = x.p, k = lo(p.NhanSuId), c = ck[k] || (ck[k] = { p: p, tien: 0, da: {} });
            c.tien += n(p.ConLai); c.da[x.ma] = 1;
        });
        var ckKeys = Object.keys(ck).filter(function (k) { return ck[k].tien > 0; }).sort(function (a, b) { return String(ck[a].p.HoTen || "").localeCompare(String(ck[b].p.HoTen || ""), "vi"); });
        if (ckKeys.length) sheets.push({
            Ten: "Tổng CK", LaCK: true, TieuDe: tieuDe("DANH SÁCH CHUYỂN KHOẢN (CÒN PHẢI TRẢ)", ky), Tong: true, ChanTrang: chanTrang().concat(["Số tiền = còn phải trả chưa làm tròn; lệnh chuyển khoản chính thức lập ở bước «Chuyển khoản MB»."]),
            Cot: [cot("STT", "stt"), cot("Số tài khoản"), cot("Chủ tài khoản"), cot("Ngân hàng"), cot("Số tiền", "tien"), cot("Nội dung"), cot("Mã NS")],
            Dong: ckKeys.map(function (k, i) { var c = ck[k], p = c.p; return [i + 1, p.SoTaiKhoan ? String(p.SoTaiKhoan) : "", p.ChuTaiKhoan || p.HoTen || "", p.NganHang || "", Math.round(c.tien), "Tien cong " + ky.replace("Kỳ: ", "") + " " + Object.keys(c.da).join(","), p.MaNhanSu || ""]; })
        });
        return { TenTep: "TienCong_MoRong_" + o.thang[0].replace("-", "") + (o.thang.length > 1 ? "-" + o.thang[o.thang.length - 1].replace("-", "") : ""), Sheets: sheets };
    }

    /* ---------------- gắn nút ---------------- */
    function taoNut(lop) {
        return $('<button type="button" class="' + lop + ' tnmr-nut" data-tnmr title="Xuất Excel mẫu mở rộng: tổng hợp chấm công, giờ, thu nhập, KPI theo nhân sự / bộ phận / dự án"><i class="fas fa-file-excel" aria-hidden="true"></i><span>Xuất Excel (mẫu mở rộng)</span></button>');
    }
    function moLuong() {
        var t = (document.getElementById("ttnDen") || {}).value || "";
        hop({ thang: /^\d{4}-\d{2}/.test(t) ? t.slice(0, 7) : thangNay(), gop: [["ns", "Gộp theo nhân sự"], ["pb", "Gộp theo bộ phận"]], ghi: "Số thu nhập theo bảng lương / lương khoán (cùng nguồn màn Tổng thu nhập, theo bộ lọc đang chọn) + điểm KPI tháng + ngày công.", lam: lamLuong });
    }
    function moDuAn() {
        var t = $("#sltnThang").val() || thangNay();
        hop({ thang: t, gop: [["ns", "Gộp theo nhân sự"], ["da", "Gộp theo dự án"]], phamVi: [["mot", "Dự án đang chọn"], ["tatca", "Mọi dự án tôi xem được"]], coCk: true, ghi: "Số chấm công / tiền công theo dự án × tháng (cùng nguồn Bảng tiền công, chỉ đọc), mỗi tháng thêm sheet Chấm công (CV1–CV4) + Bảng tính.", lam: lamDuAn });
    }
    /* ================= Đợt 2 (17/12): Gửi thông báo Telegram ================= */
    // Gửi = tạo thông báo (chuông) qua sp_HR_TN_ThongBao → sp_HT_Nhac_Gui → hàng đợi Telegram sẵn có tự chép. Số trong tin do máy chủ tự lấy.
    var TT = {
        THANHCONG: ["Thành công", "ok"], THATBAI: ["Thất bại", "loi"], CHUA_CAUHINH: ["Chưa cấu hình Telegram", "nhat"], DANGCHO: ["Đang chờ gửi", "cho"],
        TRUNG: ["Trùng — đã gửi trước", "nhat"], KHONG_SO: ["Không có số liệu", "nhat"]
    };
    function chip(t, lop) { return '<span class="tnmr-chip tnmr-chip--' + (lop || "nhat") + '">' + esc(t) + "</span>"; }
    function ttNguoi(x) {
        if (!x.DuocXem) return chip("Ngoài phạm vi bạn xem", "loi");
        if (!x.CoSo) return chip("Không có số liệu kỳ này");
        if (!x.CoTaiKhoan) return chip("Không có tài khoản");
        var a = [];
        if (x.DaGui) a.push(chip("Đã gửi cùng nội dung", "ok"));
        else if (x.CapNhat) a.push(chip("Bản cập nhật (số đổi)", "cho"));
        a.push(x.ChonGui ? chip("Telegram", "ok") : chip("Chỉ chuông — chưa chọn gửi Telegram"));
        return a.join(" ");
    }
    function hopTg(cfg) {
        $("#tnmrHop").remove();
        var q = Q || {}, ky = cfg.thang || thangNay(), S = { ds: [], ky: ky };
        var $h = $('<div class="tnmr-nen" id="tnmrHop" role="dialog" aria-modal="true" aria-labelledby="tnmrTieuDe"><div class="tnmr-hop tnmr-hop--rong">' +
            '<div class="tnmr-dau"><h3 id="tnmrTieuDe"><i class="fas fa-paper-plane" aria-hidden="true"></i>Gửi thông báo Telegram — ' + esc(cfg.ten) + '</h3>' +
            '<button type="button" class="tnmr-tat" data-tat title="Đóng (Esc)" aria-label="Đóng"><i class="fas fa-times" aria-hidden="true"></i></button></div>' +
            '<div class="tnmr-than">' +
            '<div class="tnmr-thanh"><label class="tnmr-thang"><span>Tháng</span><input type="month" id="tnmrKy" value="' + esc(ky) + '" /></label>' +
            '<div class="tnmr-gat" role="tablist"><label><input type="radio" name="tnmrTab" value="gui" checked /><span>Danh sách gửi</span></label>' +
            '<label><input type="radio" name="tnmrTab" value="nk" /><span>Nhật ký gửi</span></label></div></div>' +
            '<div id="tnmrNoi" class="tnmr-noi"></div></div>' +
            '<div class="tnmr-chan tnmr-chan--gui">' +
            '<label class="tnmr-guilai"><input type="checkbox" id="tnmrGuiLai" /> Gửi lại cho người đã nhận cùng nội dung</label>' +
            '<input type="text" id="tnmrLyDo" class="form-control" placeholder="Lý do gửi lại (bắt buộc)" maxlength="500" hidden />' +
            '<span class="tnmr-dem" id="tnmrDem"></span>' +
            '<button type="button" class="btn btn-default" data-tat>Đóng</button>' +
            (q.TelegramGui ? '<button type="button" class="btn btn-default chinh" id="tnmrGui" disabled><i class="fas fa-paper-plane" aria-hidden="true"></i><span>Gửi</span></button>' : "") +
            '</div></div></div>').appendTo(document.body);
        function dong() { $h.remove(); $(document).off("keydown.tnmr"); }
        $h.on("click", "[data-tat]", dong).on("mousedown", function (e) { if (e.target === this) dong(); });
        $(document).on("keydown.tnmr", function (e) { if (e.key === "Escape") dong(); });
        var $noi = $h.find("#tnmrNoi");
        function cho(t) { $noi.html('<div class="tnmr-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> ' + esc(t) + "</div>"); }
        function dem() {
            var chon = S.ds.filter(function (x) { return x._chon; }), gl = $("#tnmrGuiLai").prop("checked");
            var guiDuoc = chon.filter(function (x) { return x.CoTaiKhoan && x.CoSo && (!x.DaGui || gl); });
            $("#tnmrDem").text(chon.length ? "Chọn " + chon.length + " người · sẽ gửi " + guiDuoc.length : "");
            $("#tnmrGui").prop("disabled", !guiDuoc.length);
        }
        function veDs() {
            if (!S.ds.length) { $noi.html('<div class="tnmr-rong">Không có người nào có số liệu kỳ ' + esc(nhanThang(S.ky)) + ".</div>"); dem(); return; }
            var th = S.ds.length, tk = S.ds.filter(function (x) { return x.CoTaiKhoan; }).length, tg = S.ds.filter(function (x) { return x.ChonGui; }).length, dg = S.ds.filter(function (x) { return x.DaGui; }).length;
            $noi.html('<p class="tnmr-ghi"><i class="fas fa-info-circle" aria-hidden="true"></i>' + th + " người · " + tk + " có tài khoản (nhận chuông) · " + tg + " được chọn gửi Telegram · " + dg + " đã gửi cùng nội dung kỳ này." +
                (S.tgBat ? "" : " Telegram hệ thống đang tắt — chỉ gửi chuông.") + " Người chưa được chọn gửi Telegram vẫn nhận chuông; admin chọn ở Thông tin nhân sự › Telegram.</p>" +
                '<div class="tnmr-bang-khung"><table class="tnmr-bang"><thead><tr><th><input type="checkbox" id="tnmrTatCa" aria-label="Chọn tất cả" /></th><th>Mã NS</th><th>Họ và tên</th><th>Tình trạng</th><th></th></tr></thead><tbody>' +
                S.ds.map(function (x, i) {
                    var duoc = x.DuocXem && x.CoSo && x.CoTaiKhoan;
                    return '<tr data-i="' + i + '"><td><input type="checkbox" class="tnmr-chon"' + (x._chon ? " checked" : "") + (duoc ? "" : " disabled") + ' aria-label="Chọn ' + esc(x.HoTen) + '" /></td><td>' + esc(x.MaNS || "") + "</td><td>" + esc(x.HoTen || "") + "</td><td>" + ttNguoi(x) + "</td>" +
                        '<td>' + (x.Nd ? '<button type="button" class="tnmr-xem" title="Xem trước nội dung"><i class="far fa-eye" aria-hidden="true"></i></button>' : "") + "</td></tr>" +
                        '<tr class="tnmr-tin" data-tin="' + i + '" hidden><td></td><td colspan="4"><b>' + esc(x.TieuDe || "") + "</b><pre>" + esc(x.Nd || "") + "</pre></td></tr>";
                }).join("") + "</tbody></table></div>");
            dem();
        }
        function napDs() {
            S.ky = $("#tnmrKy").val() || thangNay(); cho("Đang lấy danh sách…");
            cfg.layDs(S.ky).then(function (thamSo) { S.thamSo = thamSo; return api(API + "tb-xemtruoc", thamSo); })
                .then(function (d) {
                    d = d || {}; S.tgBat = d.TelegramBat;
                    S.ds = (d.Dong || []).map(function (x) { x._chon = !!(x.DuocXem && x.CoSo && x.CoTaiKhoan && !x.DaGui); return x; });
                    veDs();
                }, function (e) { $noi.html('<div class="tnmr-rong tnmr-loi">' + esc(typeof e === "string" ? e : "Không lấy được danh sách.") + "</div>"); S.ds = []; dem(); });
        }
        function napNk() {
            S.ky = $("#tnmrKy").val() || thangNay(); cho("Đang đọc nhật ký…");
            api(API + "tb-nhatky", cfg.thamSoNk(S.ky)).then(function (d) {
                var a = (d && d.Dong) || [];
                if (!a.length) return $noi.html('<div class="tnmr-rong">Chưa gửi thông báo nào kỳ ' + esc(nhanThang(S.ky)) + ".</div>");
                var tk = {}; a.forEach(function (x) { tk[x.TrangThai] = (tk[x.TrangThai] || 0) + 1; });
                $noi.html('<p class="tnmr-ghi">' + Object.keys(tk).map(function (k) { return chip((TT[k] || [k])[0] + ": " + tk[k], (TT[k] || [0, "nhat"])[1]); }).join(" ") + "</p>" +
                    '<div class="tnmr-bang-khung"><table class="tnmr-bang"><thead><tr><th>Lúc gửi</th><th>Người gửi</th><th>Mã NS</th><th>Họ và tên</th><th>Trạng thái</th><th>Ghi chú</th></tr></thead><tbody>' +
                    a.map(function (x) {
                        var t = TT[x.TrangThai] || [x.TrangThai, "nhat"];
                        return "<tr><td>" + esc(String(x.NgayTao || "").replace("T", " ").slice(0, 16)) + "</td><td>" + esc(x.NguoiGui || "") + "</td><td>" + esc(x.MaNS || "") + "</td><td>" + esc(x.HoTen || "") + "</td><td>" + chip(t[0], t[1]) + (x.DaDoc ? " " + chip("Đã xem", "ok") : "") + "</td><td>" + esc(x.Loi || "") + "</td></tr>";
                    }).join("") + "</tbody></table></div>");
            }, function (e) { $noi.html('<div class="tnmr-rong tnmr-loi">' + esc(typeof e === "string" ? e : "Không đọc được nhật ký.") + "</div>"); });
        }
        function tab() { var nk = $h.find("input[name=tnmrTab]:checked").val() === "nk"; $h.find(".tnmr-chan--gui").toggleClass("tnmr-an-gui", nk); if (nk) napNk(); else napDs(); }
        $h.on("change", "input[name=tnmrTab], #tnmrKy", tab);
        $h.on("change", "#tnmrTatCa", function () { var c = this.checked; S.ds.forEach(function (x) { if (x.DuocXem && x.CoSo && x.CoTaiKhoan) x._chon = c; }); veDs(); });
        $h.on("change", ".tnmr-chon", function () { S.ds[+$(this).closest("tr").attr("data-i")]._chon = this.checked; dem(); });
        $h.on("click", ".tnmr-xem", function () { var i = $(this).closest("tr").attr("data-i"); var $t = $h.find('[data-tin="' + i + '"]'); $t.prop("hidden", !$t.prop("hidden")); });
        $h.on("change", "#tnmrGuiLai", function () { $("#tnmrLyDo").prop("hidden", !this.checked); dem(); });
        $h.on("click", "#tnmrGui", function () {
            var gl = $("#tnmrGuiLai").prop("checked"), ly = $.trim($("#tnmrLyDo").val() || "");
            if (gl && !ly) { $("#tnmrLyDo").trigger("focus"); return bao(false, "Ghi lý do gửi lại."); }
            var chon = S.ds.filter(function (x) { return x._chon; });
            var se = chon.filter(function (x) { return x.CoTaiKhoan && x.CoSo && (!x.DaGui || gl); }).length;
            if (!se) return;
            if (!w.confirm("Gửi thông báo thu nhập kỳ " + nhanThang(S.ky) + " cho " + se + " người?\nNgười chưa chọn gửi Telegram chỉ nhận chuông.")) return;
            var $n = $(this).prop("disabled", true);
            var ts = $.extend({}, S.thamSo, { NhanSuIds: chon.map(function (x) { return x.NhanSuId; }), GuiLai: gl ? 1 : 0, LyDo: ly });
            api(API + "tb-gui", ts).then(function (r) {
                r = r || {};
                bao(true, "Đã tạo " + (r.SoGui || 0) + " thông báo" + (r.SoTrung ? " · " + r.SoTrung + " trùng bỏ qua" : "") + (r.SoKhongTk ? " · " + r.SoKhongTk + " không có tài khoản" : "") + (r.SoChuaChonGui ? " · " + r.SoChuaChonGui + " chỉ nhận chuông" : "") + ".");
                $("#tnmrGuiLai").prop("checked", false); $("#tnmrLyDo").val("").prop("hidden", true);
                $h.find("input[name=tnmrTab][value=nk]").prop("checked", true); tab();
            }, function (e) { $n.prop("disabled", false); bao(false, typeof e === "string" ? e : "Không gửi được."); });
        });
        napDs();
    }
    function tgLuong() {
        var t = (document.getElementById("ttnDen") || {}).value || "";
        hopTg({
            ten: "Thu nhập", thang: /^\d{4}-\d{2}/.test(t) ? t.slice(0, 7) : thangNay(),
            layDs: function (k) {
                return api("/Luong/TncnApi/tong-thu-nhap?sbph=luong", $.extend({ TuNgay: k + "-01", DenNgay: cuoiThang(k) }, locTtn())).then(function (d) {
                    return { Nguon: "LUONG", Ky: k, NhanSuIds: ((d && d.CaNhan) || []).map(function (p) { return p.Id; }) };
                });
            },
            thamSoNk: function (k) { return { Nguon: "LUONG", Ky: k }; }
        });
    }
    function tgDuAn() {
        var da = $("#sltnDuAn").val();
        if (!da) return bao(false, "Chọn dự án trước.");
        hopTg({
            ten: "Tiền công dự án", thang: $("#sltnThang").val() || thangNay(),
            layDs: function (k) { return $.Deferred().resolve({ Nguon: "TIENCONG", Ky: k, DuAnId: da, NhanSuIds: [] }).promise(); },
            thamSoNk: function (k) { return { Nguon: "TIENCONG", Ky: k, DuAnId: da }; }
        });
    }
    function taoNutTg(lop) {
        return $('<button type="button" class="' + lop + ' tnmr-nut" data-tnmr-tg title="Gửi thông báo thu nhập / tiền công qua chuông + Telegram (từng người hoặc hàng loạt), xem nhật ký gửi"><i class="fas fa-paper-plane" aria-hidden="true"></i><span>Gửi Telegram</span></button>');
    }

    /* ================= Đợt 3 (17/12): KPI & điểm thưởng mới (song song, không ghi đè điểm tháng) ================= */
    // Tab «KPI mới» trên màn Thu nhập (#cctnTabs, như tab «Thưởng dự án»: không data-tab → sb-cc-thunhap.js không xử lý).
    // Nguồn: sp_HR_KpiMoi (tính chỉ đọc từ HR_DIEMTHANG + sao công việc; chốt chỉ ghi HR_KPIMOI_KETQUA; huỷ chốt phục hồi bản trước).
    var K = { d: null, qt: [], ky: null };
    function so1(x, k) { if (x == null || x === "") return ""; x = Number(x); return isFinite(x) ? x.toLocaleString("vi-VN", { maximumFractionDigits: k == null ? 2 : k }) : ""; }
    function pt(x) { return x == null ? "" : so1(x * 100, 0) + " %"; }
    function kyTruoc() { var d = new Date(); d.setDate(1); d.setMonth(d.getMonth() - 1); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2); }
    function moKpi() {
        var R = document.getElementById("cctn"), B = document.getElementById("cctnKpi"), T = document.getElementById("cctnTabKpi");
        if (!R || !B) return;
        R.classList.remove("cctn--thuong"); var th = document.getElementById("cctnThuong"); if (th) th.hidden = true;
        R.classList.add("cctn--kpimoi"); B.hidden = false;
        document.querySelectorAll("#cctnTabs a").forEach(function (a) { if (a === T) a.setAttribute("aria-current", "page"); else a.removeAttribute("aria-current"); });
        history.replaceState(null, "", location.pathname + location.search + "#kpimoi");
        if (!K.daVe) veKhungKpi(B);
    }
    function dongKpi() {
        var R = document.getElementById("cctn"), B = document.getElementById("cctnKpi"), T = document.getElementById("cctnTabKpi");
        if (!R || !B) return; R.classList.remove("cctn--kpimoi"); B.hidden = true; if (T) T.removeAttribute("aria-current");
    }
    function veKhungKpi(B) {
        K.daVe = true; var q = Q || {};
        B.innerHTML = '<div class="tnk">' +
            '<div class="tnk-thanh">' +
            '<label class="tnmr-thang"><span>Tháng</span><input type="month" id="tnkKy" value="' + esc(K.ky || kyTruoc()) + '" /></label>' +
            '<label class="tnmr-thang"><span>Quy tắc</span><select id="tnkQt"><option value="">Đang áp dụng</option></select></label>' +
            '<label class="tnmr-thang"><span>Phòng ban</span><select id="tnkPb"><option value="">Tất cả</option></select></label>' +
            '<label class="tnmr-thang tnk-tim"><span>Tìm</span><input type="search" id="tnkTim" placeholder="Mã, họ tên…" /></label>' +
            '<div class="tnk-nut sb-hang-nut">' +
            '<button type="button" class="btn btn-default" id="tnkGiaLapNut" aria-expanded="false"><i class="fas fa-sliders-h" aria-hidden="true"></i><span>Giả lập trọng số</span></button>' +
            (q.KpiDuyet ? '<button type="button" class="btn btn-default chinh" id="tnkChotNut"><i class="fas fa-lock" aria-hidden="true"></i><span>Chốt kết quả</span></button>' : "") +
            '<a class="btn btn-default" href="/ThongTinNhanSu/DiemDanhGia?tab=bang" title="Điểm tháng hiện hành (màn gốc KPI)"><i class="fas fa-medal" aria-hidden="true"></i><span>Điểm đánh giá & KPI</span></a>' +
            '</div></div>' +
            '<div class="tnk-gialap" id="tnkGiaLap" hidden>' +
            '<label>Giờ công <input type="number" id="tnkWG" min="0" max="100" step="5" value="50" /> %</label>' +
            '<label>Chất lượng <input type="number" id="tnkWC" min="0" max="100" step="5" value="30" /> %</label>' +
            '<label>Đúng hạn <input type="number" id="tnkWD" min="0" max="100" step="5" value="20" /> %</label>' +
            '<button type="button" class="btn btn-default" id="tnkTinhThu"><i class="fas fa-calculator" aria-hidden="true"></i><span>Tính thử</span></button>' +
            '<button type="button" class="btn btn-default" id="tnkBoGiaLap"><span>Bỏ giả lập</span></button>' +
            '<span class="tnmr-ghi">Chỉ xem — không lưu. Muốn dùng lâu dài: lập phiên bản quy tắc mới (mục «Quy tắc»).</span></div>' +
            '<div class="tnk-chot" id="tnkChot" hidden></div>' +
            '<div id="tnkTom" class="tnk-tom"></div>' +
            '<div id="tnkBang" class="tnmr-noi"></div>' +
            '<details class="tnk-phu" id="tnkLanKhoi"><summary><i class="fas fa-history" aria-hidden="true"></i> Lần chốt của tháng</summary><div id="tnkLan"></div></details>' +
            '<details class="tnk-phu" id="tnkQtKhoi"><summary><i class="fas fa-cogs" aria-hidden="true"></i> Quy tắc KPI mới (phiên bản)</summary><div id="tnkQtDs"></div></details>' +
            '<p class="tnk-ghichu"><i class="fas fa-info-circle" aria-hidden="true"></i> KPI mới = 100 × (trọng số giờ × hiệu suất giờ công + trọng số chất lượng × chất lượng + trọng số đúng hạn × tỷ lệ đúng hạn). Hiệu suất giờ = giờ quy đổi của điểm tháng ÷ (ngày công chuẩn × 8), có trần; chất lượng = sao «Kết quả» TB ÷ 5 (không có sao → tỷ lệ không lỗi). Bảng này <b>không thay đổi điểm tháng hiện hành</b>; «Chốt» chỉ lưu kết quả mới để đối chiếu, huỷ được theo lần.</p>' +
            "</div>";
        var $B = $(B);
        $B.on("change", "#tnkKy, #tnkQt", function () { napKpi(); });
        $B.on("change", "#tnkPb", veBangKpi).on("input", "#tnkTim", veBangKpi);
        $B.on("click", "#tnkGiaLapNut", function () { var $g = $("#tnkGiaLap"), m = $g.prop("hidden"); $g.prop("hidden", !m); $(this).attr("aria-expanded", m ? "true" : "false"); });
        $B.on("click", "#tnkTinhThu", function () {
            var wg = n($("#tnkWG").val()), wc = n($("#tnkWC").val()), wd = n($("#tnkWD").val());
            if (Math.abs(wg + wc + wd - 100) > 0.01) return bao(false, "Tổng ba trọng số phải bằng 100 %.");
            var ts = $.extend(true, {}, (K.d && K.d.ThamSo) || {}, { wGio: wg / 100, wChatLuong: wc / 100, wDungHan: wd / 100 });
            napKpi(ts);
        });
        $B.on("click", "#tnkBoGiaLap", function () { napKpi(); });
        $B.on("click", "#tnkChotNut", function () {
            var d = K.d; if (!d) return;
            if (d.GiaLap) return bao(false, "Đang giả lập — bỏ giả lập rồi mới chốt (chốt luôn theo quy tắc đã duyệt).");
            var soN = locDong().length;
            $("#tnkChot").prop("hidden", false).html('<b>Chốt KPI mới tháng ' + esc(nhanThang(K.ky)) + " cho " + soN + " người (đang lọc) theo quy tắc «" + esc(d.QuyTacTen || "") + "» phiên bản " + esc(d.PhienBan) + "?</b>" +
                '<span>Điểm tháng hiện hành không đổi. Người đã chốt trước sẽ được thay (bản cũ giữ trong lịch sử, huỷ lần chốt này là phục hồi).</span>' +
                '<input type="text" class="form-control" id="tnkLyDo" maxlength="500" placeholder="Lý do / ghi chú (bắt buộc)" />' +
                '<div class="sb-hang-nut"><button type="button" class="btn btn-default" id="tnkChotHuy">Thôi</button><button type="button" class="btn btn-default chinh" id="tnkChotXn"><i class="fas fa-lock" aria-hidden="true"></i><span>Xác nhận chốt</span></button></div>');
            $("#tnkLyDo").trigger("focus");
        });
        $B.on("click", "#tnkChotHuy", function () { $("#tnkChot").prop("hidden", true).empty(); });
        $B.on("click", "#tnkChotXn", function () {
            var ly = $.trim($("#tnkLyDo").val() || ""); if (!ly) { $("#tnkLyDo").trigger("focus"); return bao(false, "Ghi lý do chốt."); }
            var ids = locDong().map(function (x) { return x.TaiKhoanId; });
            if (!ids.length) return;
            var $n = $(this).prop("disabled", true);
            api(API + "kpi-chot", { Ky: K.ky, LyDo: ly, TaiKhoanIds: ids }).then(function (r) {
                bao(true, "Đã chốt KPI mới cho " + ((r && r.SoNguoi) || 0) + " người."); $("#tnkChot").prop("hidden", true).empty(); napKpi();
            }, function (e) { $n.prop("disabled", false); bao(false, typeof e === "string" ? e : "Không chốt được."); });
        });
        $B.on("click", "[data-huylan]", function () {
            var lan = $(this).attr("data-huylan"), $o = $(this).closest(".tnk-lan");
            if ($o.find(".tnk-huy").length) return;
            $o.append('<div class="tnk-huy"><input type="text" class="form-control" maxlength="500" placeholder="Lý do huỷ (bắt buộc)" /><button type="button" class="btn btn-default chinh" data-huyxn="' + esc(lan) + '">Xác nhận huỷ</button></div>');
            $o.find(".tnk-huy input").trigger("focus");
        });
        $B.on("click", "[data-huyxn]", function () {
            var $o = $(this).closest(".tnk-huy"), ly = $.trim($o.find("input").val() || "");
            if (!ly) return bao(false, "Ghi lý do huỷ.");
            api(API + "kpi-huychot", { LanChot: $(this).attr("data-huyxn"), LyDo: ly }).then(function (r) {
                bao(true, "Đã huỷ lần chốt (" + ((r && r.SoHuy) || 0) + " người" + (r && r.SoPhucHoi ? ", phục hồi " + r.SoPhucHoi + " kết quả chốt trước" : "") + ")."); napKpi();
            }, function (e) { bao(false, typeof e === "string" ? e : "Không huỷ được."); });
        });
        $B.on("toggle", "#tnkQtKhoi", function () { if (this.open) napQt(); });
        $B.on("click", "#tnkQtMoi", function () { $("#tnkQtForm").prop("hidden", false); });
        $B.on("click", "#tnkQtLuu", function () {
            var thuong = [], loi = false;
            String($("#tnkQtThuong").val() || "").split(/[,;\n]/).forEach(function (t) {
                t = t.trim(); if (!t) return; var m = t.match(/^(-?\d+(?:[.,]\d+)?)\s*[:=]\s*([+-]?\d+(?:[.,]\d+)?)$/);
                if (!m) { loi = true; return; } thuong.push({ tu: n(m[1].replace(",", ".")), diem: n(m[2].replace(",", ".")) });
            });
            if (loi || !thuong.length) return bao(false, "Bậc điểm thưởng dạng «105:3, 90:1, 60:0, -1000:-2».");
            var ts = $.extend(true, {}, (K.d && K.d.ThamSo) || {}, {
                wGio: n($("#tnkQtWG").val()) / 100, wChatLuong: n($("#tnkQtWC").val()) / 100, wDungHan: n($("#tnkQtWD").val()) / 100,
                tranGio: n($("#tnkQtTran").val()) || 1.2, thuong: thuong
            });
            api(API + "kpi-luuquytac", { Ten: $("#tnkQtTen").val(), HieuLucTu: ($("#tnkQtHl").val() || thangNay()) + "-01", GhiChu: $("#tnkQtGc").val(), ThamSo: ts })
                .then(function () { bao(true, "Đã lưu quy tắc nháp — người có quyền Duyệt duyệt thì mới dùng để chốt."); napQt(true); }, function (e) { bao(false, typeof e === "string" ? e : "Không lưu được."); });
        });
        $B.on("click", "[data-qtduyet]", function () {
            var id = $(this).attr("data-qtduyet"), tt = +$(this).attr("data-tt");
            if (!w.confirm(tt === 1 ? "Duyệt quy tắc này? Kỳ từ ngày hiệu lực sẽ chốt theo quy tắc mới." : "Ngừng quy tắc này?")) return;
            api(API + "kpi-duyetquytac", { Id: id, TrangThai: tt }).then(function () { bao(true, "Đã cập nhật quy tắc."); napQt(true); napKpi(); }, function (e) { bao(false, typeof e === "string" ? e : "Không cập nhật được."); });
        });
        napQt(true, true); napKpi();
    }
    function napQt(veLai, chiSelect) {
        return api(API + "kpi-quytac", {}).then(function (d) {
            K.qt = (d && d.Ds) || [];
            var $s = $("#tnkQt"), v = $s.val();
            $s.html('<option value="">Đang áp dụng (đã duyệt)</option>' + K.qt.map(function (x) {
                return '<option value="' + esc(x.Id) + '">v' + esc(x.PhienBan) + " · " + esc(x.Ten) + (x.TrangThai === 0 ? " (nháp)" : x.TrangThai === 2 ? " (ngừng)" : "") + "</option>";
            }).join("")).val(v || "");
            if (chiSelect && !veLai) return;
            var q = Q || {}, TTQ = ["Nháp", "Đã duyệt", "Ngừng"];
            $("#tnkQtDs").html((q.KpiThem ? '<div class="sb-hang-nut tnk-qtnut"><button type="button" class="btn btn-default" id="tnkQtMoi"><i class="fas fa-plus" aria-hidden="true"></i><span>Lập phiên bản mới</span></button></div>' +
                '<div class="tnk-qtform" id="tnkQtForm" hidden>' +
                '<label>Tên <input type="text" id="tnkQtTen" class="form-control" maxlength="200" value="KPI giờ công + chất lượng" /></label>' +
                '<label>Hiệu lực từ tháng <input type="month" id="tnkQtHl" value="' + esc(thangNay()) + '" /></label>' +
                '<label>Giờ công % <input type="number" id="tnkQtWG" value="50" /></label><label>Chất lượng % <input type="number" id="tnkQtWC" value="30" /></label><label>Đúng hạn % <input type="number" id="tnkQtWD" value="20" /></label>' +
                '<label>Trần hiệu suất giờ <input type="number" id="tnkQtTran" step="0.05" value="1.2" /></label>' +
                '<label class="tnk-rong">Bậc điểm thưởng (KPI từ : điểm) <input type="text" id="tnkQtThuong" class="form-control" value="105:3, 90:1, 60:0, -1000:-2" /></label>' +
                '<label class="tnk-rong">Ghi chú <input type="text" id="tnkQtGc" class="form-control" maxlength="1000" /></label>' +
                '<div class="sb-hang-nut"><button type="button" class="btn btn-default chinh" id="tnkQtLuu"><i class="fas fa-save" aria-hidden="true"></i><span>Lưu nháp</span></button></div></div>' : "") +
                '<div class="tnmr-bang-khung"><table class="tnmr-bang"><thead><tr><th>Phiên bản</th><th>Tên</th><th>Trọng số giờ / chất lượng / đúng hạn</th><th>Bậc thưởng</th><th>Hiệu lực từ</th><th>Trạng thái</th><th></th></tr></thead><tbody>' +
                K.qt.map(function (x) {
                    var t = x.ThamSo || {};
                    return "<tr><td>v" + esc(x.PhienBan) + "</td><td>" + esc(x.Ten) + "</td><td>" + pt(t.wGio) + " / " + pt(t.wChatLuong) + " / " + pt(t.wDungHan) + "</td><td>" +
                        esc((t.thuong || []).map(function (b) { return "≥" + b.tu + ": " + (b.diem > 0 ? "+" : "") + b.diem; }).join(" · ")) + "</td><td>" + esc(String(x.HieuLucTu || "").slice(0, 7)) + "</td><td>" +
                        chip(TTQ[x.TrangThai] || "", x.TrangThai === 1 ? "ok" : x.TrangThai === 0 ? "cho" : "nhat") + "</td><td>" +
                        (q.KpiDuyet && x.TrangThai !== 1 ? '<button type="button" class="btn btn-default" data-qtduyet="' + esc(x.Id) + '" data-tt="1">Duyệt</button>' : "") +
                        (q.KpiDuyet && x.TrangThai === 1 ? '<button type="button" class="btn btn-default" data-qtduyet="' + esc(x.Id) + '" data-tt="2">Ngừng</button>' : "") + "</td></tr>";
                }).join("") + "</tbody></table></div>");
        }, function () { });
    }
    function napKpi(thamSo) {
        K.ky = $("#tnkKy").val() || kyTruoc();
        $("#tnkBang").html('<div class="tnmr-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang tính…</div>'); $("#tnkTom").empty();
        var ts = { Ky: K.ky }; var qt = $("#tnkQt").val(); if (qt) ts.QuyTacId = qt; if (thamSo) ts.ThamSo = thamSo;
        api(API + "kpi-tinh", ts).then(function (d) {
            K.d = d || {}; var pbs = {};
            (K.d.Dong || []).forEach(function (x) { if (x.PhongBan) pbs[x.PhongBan] = 1; });
            var $p = $("#tnkPb"), v = $p.val();
            $p.html('<option value="">Tất cả</option>' + Object.keys(pbs).sort(function (a, b) { return a.localeCompare(b, "vi"); }).map(function (p) { return '<option>' + esc(p) + "</option>"; }).join(""));
            if (v && pbs[v]) $p.val(v);
            veBangKpi(); veLanChot();
        }, function (e) { K.d = null; $("#tnkBang").html('<div class="tnmr-rong tnmr-loi">' + esc(typeof e === "string" ? e : "Không tính được.") + "</div>"); $("#tnkLan").empty(); });
    }
    function locDong() {
        var d = (K.d && K.d.Dong) || [], pb = $("#tnkPb").val() || "", tu = (w.sbBoDau ? w.sbBoDau : function (x) { return x; })(lo($("#tnkTim").val()));
        return d.filter(function (x) {
            if (pb && x.PhongBan !== pb) return false;
            if (!tu) return true;
            var t = lo((x.MaNS || "") + " " + (x.HoTen || "") + " " + (x.UserName || "")); if (w.sbBoDau) t = w.sbBoDau(t);
            return t.indexOf(tu) >= 0;
        });
    }
    function muiTen(v) { v = Number(v); if (!isFinite(v) || Math.abs(v) < 0.005) return '<span class="tnk-ngang">0</span>'; return v > 0 ? '<span class="tnk-tang">▲ ' + so1(v, 1) + "</span>" : '<span class="tnk-giam">▼ ' + so1(-v, 1) + "</span>"; }
    function veBangKpi() {
        var d = K.d; if (!d) return;
        var a = locDong();
        if (!a.length) { $("#tnkBang").html('<div class="tnmr-rong">Không có dữ liệu — tháng ' + esc(nhanThang(K.ky)) + " chưa có điểm tháng trong phạm vi bạn xem.</div>"); $("#tnkTom").empty(); return; }
        var tbCu = 0, tbMoi = 0, tang = 0, giam = 0, chot = 0, thuong = 0, nCu = 0;
        a.forEach(function (x) { if (x.KpiCu != null) { tbCu += n(x.KpiCu); nCu++; } tbMoi += n(x.KpiMoi); if (n(x.ChenhLech) > 0.005) tang++; else if (n(x.ChenhLech) < -0.005) giam++; if (x.DaChot) chot++; thuong += n(x.Thuong); });
        $("#tnkTom").html(chip(a.length + " người") + " " + chip("KPI cũ TB " + so1(nCu ? tbCu / nCu : 0, 1)) + " " + chip("KPI mới TB " + so1(tbMoi / a.length, 1), "ok") + " " +
            chip("▲ " + tang + " · ▼ " + giam, "cho") + " " + chip("Điểm thưởng mới Σ " + so1(thuong, 1)) + " " + chip("Đã chốt " + chot + "/" + a.length, chot ? "ok" : "nhat") +
            (d.GiaLap ? " " + chip("Đang giả lập — chưa lưu", "loi") : " " + chip("Quy tắc v" + d.PhienBan + " · " + (d.QuyTacTen || ""))) +
            " " + chip("Giờ chuẩn tháng " + so1(d.GioChuan, 0) + " giờ"));
        var NCL = { SAO: "sao", KHONGLOI: "không lỗi", THIEU: "thiếu dữ liệu" };
        $("#tnkBang").html('<div class="tnmr-bang-khung tnk-bang"><table class="tnmr-bang"><thead><tr><th>Mã NS</th><th>Họ và tên</th><th>Phòng ban</th><th class="so">Giờ quy đổi</th><th class="so">Hiệu suất giờ</th><th class="so">Chất lượng</th><th class="so">Đúng hạn</th><th class="so">KPI cũ</th><th class="so">KPI mới</th><th class="so">Chênh</th><th class="so">Điểm thưởng cũ → mới</th><th>Đã chốt</th></tr></thead><tbody>' +
            a.map(function (x) {
                return "<tr><td>" + esc(x.MaNS || x.UserName || "") + "</td><td>" + esc(x.HoTen || "") + "</td><td>" + esc(x.PhongBan || "") + '</td><td class="so">' + so1(x.GioCong, 1) +
                    '</td><td class="so" title="Chưa trần: ' + pt(x.HieuSuatGoc) + '">' + pt(x.HieuSuatGio) + '</td><td class="so">' + pt(x.ChatLuong) + ' <small>' + esc(NCL[x.NguonCL] || "") + '</small></td><td class="so">' + pt(x.DungHan) +
                    '</td><td class="so">' + so1(x.KpiCu, 1) + (x.XlCu ? " <small>" + esc(x.XlCu) + "</small>" : "") + '</td><td class="so"><b>' + so1(x.KpiMoi, 1) + "</b> <small>" + esc(x.XlMoi || "") + '</small></td><td class="so">' + muiTen(x.ChenhLech) +
                    '</td><td class="so">' + (x.ThuongCu == null ? "" : (x.ThuongCu > 0 ? "+" : "") + so1(x.ThuongCu, 1)) + " → <b>" + (x.Thuong > 0 ? "+" : "") + so1(x.Thuong, 1) + "</b></td><td>" +
                    (x.DaChot ? chip(so1(x.ChotKpi, 1) + " · v" + x.ChotPhienBan, "ok") : "") + "</td></tr>";
            }).join("") + "</tbody></table></div>");
    }
    function veLanChot() {
        var l = (K.d && K.d.LanChot) || [], q = Q || {};
        $("#tnkLanKhoi summary").html('<i class="fas fa-history" aria-hidden="true"></i> Lần chốt của tháng (' + l.length + ")");
        $("#tnkLan").html(l.length ? l.map(function (x) {
            return '<div class="tnk-lan"><span>' + esc(String(x.NgayChot || "").replace("T", " ").slice(0, 16)) + " · " + esc(x.NguoiChot || "") + " · " + esc(x.SoNguoi) + " người · " + esc(x.LyDo || "") + "</span>" +
                (q.KpiDuyet ? '<button type="button" class="btn btn-default" data-huylan="' + esc(x.LanChot) + '"><i class="fas fa-undo" aria-hidden="true"></i><span>Huỷ lần chốt</span></button>' : "") + "</div>";
        }).join("") : '<p class="tnmr-ghi">Chưa chốt lần nào.</p>');
    }
    function ganTabKpi() {
        var nav = document.getElementById("cctnTabs"), R = document.getElementById("cctn");
        if (!nav || !R || document.getElementById("cctnTabKpi")) return;
        var a = document.createElement("a"); a.href = "#kpimoi"; a.id = "cctnTabKpi";
        a.innerHTML = '<i class="fas fa-chart-pie" aria-hidden="true"></i>KPI mới';
        a.title = "Bảng tính KPI & điểm thưởng mới (song song, không thay đổi điểm tháng hiện hành)";
        nav.appendChild(a);
        var B = document.createElement("div"); B.id = "cctnKpi"; B.hidden = true;
        var th = document.getElementById("cctnThuong"); (th || nav).insertAdjacentElement("afterend", B);
        a.addEventListener("click", function (e) { e.preventDefault(); moKpi(); });
        nav.addEventListener("click", function (e) { var x = e.target.closest("a"); if (x && x !== a) dongKpi(); }, true);
        if (w.MutationObserver) new MutationObserver(function () {
            if (!R.classList.contains("cctn--kpimoi")) return;
            nav.querySelectorAll("a[aria-current]").forEach(function (x) { if (x !== a) x.removeAttribute("aria-current"); });
        }).observe(nav, { subtree: true, attributes: true, attributeFilter: ["aria-current"] });
        if (location.hash === "#kpimoi") setTimeout(moKpi, 50);
    }

    function gan() {
        quyen().then(function (q) {
            if (q && q.KpiXem) ganTabKpi();
            if (!q || (!q.XuatMoRong && !q.TelegramXem)) return;
            function dat($moc, lopNut, moX, moT) {
                if (!$moc.length) return;
                var $sau = $moc;
                if (q.XuatMoRong && !$moc.parent().find("[data-tnmr]").length) $sau = taoNut(lopNut).insertAfter($sau).on("click", moX);
                if (q.TelegramXem && !$moc.parent().find("[data-tnmr-tg]").length) taoNutTg(lopNut).insertAfter($moc.parent().find("[data-tnmr]").last().length ? $moc.parent().find("[data-tnmr]").last() : $sau).on("click", moT);
            }
            dat($("#sltnXuat"), "btn btn-default", moDuAn, tgDuAn);
            dat($("#ttnXuat"), "btn btn-light ttn-nut", moLuong, tgLuong);
            var noi = document.getElementById("cctnNoi");
            if (noi) {
                var g = function () {
                    var $c = $(noi).find(".cctn-nhanh");
                    if (!$c.length) return;
                    if (q.XuatMoRong && !$c.find("[data-tnmr]").length) taoNut("btn btn-light ttn-nut").appendTo($c).on("click", moLuong);
                    if (q.TelegramXem && !$c.find("[data-tnmr-tg]").length) taoNutTg("btn btn-light ttn-nut").appendTo($c).on("click", tgLuong);
                };
                g(); new MutationObserver(g).observe(noi, { childList: true, subtree: true });
            }
        });
    }
    w.SBTnMoRong = { moLuong: moLuong, moDuAn: moDuAn, tgLuong: tgLuong, tgDuAn: tgDuAn, moKpi: moKpi, _dungLuong: dungLuong, _dungDuAn: dungDuAn };
    $(gan);
})(window, window.jQuery);
