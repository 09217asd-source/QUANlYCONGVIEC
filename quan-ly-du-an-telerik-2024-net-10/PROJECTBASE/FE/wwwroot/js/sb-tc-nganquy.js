/* =====================================================================
   16/12/2026 — «THU – CHI (New)» (/QuanLyThu/ThuChiMoi), chủ dự án «làm như các tập đoàn lớn»: quản trị ngân quỹ một màn.
     Dòng tiền  tiền vào / ra theo tháng (năm chọn), còn phải thu, chờ chi, dự báo 13 tuần
     Phải thu   đợt thanh toán hợp đồng chưa thu, xếp theo tuổi nợ; ghi «Đã thu» tại chỗ hoặc lập phiếu thu
     Phải trả   tạm ứng / hoàn ứng / đề nghị thanh toán: đã duyệt chờ chi (đánh dấu đã chi hàng loạt) + đang chờ duyệt
     Sổ thu chi mọi khoản tiền vào + tiền ra đã ghi nhận trong năm, lọc tháng, xuất Excel
   Nguồn: /QuanLyThu/NganQuyApi (sp_TC_NganQuy), /QuanLyThu/TongQuanThuApi (congno, da-thu), /QuanLyChi/TongQuanChiApi/ds, SBTcDuyet (DuyetPhieuApi).
   Máy chủ kiểm mọi quyền; ở đây chỉ ẩn nút không có quyền.
   ===================================================================== */
(function (w, $) {
    "use strict";
    var T = w.SBTcDuyet, CH = w.SB_TCNQ || {}, $g = $("#sbTcNganQuy");
    if (!$g.length || !T) return;
    var enc = T.enc, ngay = T.ngay;
    function so0(v) { return Math.round(Number(v) || 0).toLocaleString("vi-VN"); }
    function tien(v) { return so0(v) + " đ"; }
    function trieu(v) { var n = (Number(v) || 0) / 1e6; return (Math.abs(n) >= 100 ? Math.round(n) : Math.round(n * 10) / 10).toLocaleString("vi-VN") + " tr"; }
    function kd(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function cong(ds, f) { return ds.reduce(function (a, x) { return a + (Number(typeof f === "function" ? f(x) : x[f]) || 0); }, 0); }
    function iso(d) { var p = function (n) { return (n < 10 ? "0" : "") + n; }; return d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate()); }
    function goi(url, o) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify(o || {}) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject(r && r.Message && !/<|^Lỗi (API|hệ thống|kết nối)/.test(r.Message) ? r.Message : "Chưa thực hiện được, hãy thử lại.").promise(); },
                function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    function json(d) { if (typeof d === "string") { try { return JSON.parse(d); } catch (e) { return null; } } return d; }
    function qr(id) { return id && w.SBChamNhanh && typeof SBChamNhanh.qrNho === "function" ? SBChamNhanh.qrNho(id) : ""; }
    function duAn(x) { return x.Ma ? "<div class='tcnq-da'><span title='" + enc(x.Ten || "") + "'>" + enc(x.Ma) + "</span>" + qr(x.DuAnId) + "</div>" : "<span class='tcnq-mo'>Chung công ty</span>"; }
    function rong(chu, ic) { return "<div class='dnc-rong'><i class='far " + (ic || "fa-folder-open") + "' aria-hidden='true'></i><span>" + chu + "</span></div>"; }
    function nut(l, ic, chu, lop, attr) { return "<button type='button' class='btn " + (lop || "btn-light border") + "' data-l='" + l + "'" + (attr || "") + "><i class='fas " + ic + "' aria-hidden='true'></i><span>" + chu + "</span></button>"; }

    var q = new URLSearchParams(location.search), NAM_NAY = new Date().getFullYear();
    var TAB = [["dongtien", "Dòng tiền"], ["phaithu", "Phải thu"], ["phaitra", "Phải trả"], ["so", "Sổ thu chi"]].filter(function (t) {
        return t[0] === "dongtien" || t[0] === "so" || (t[0] === "phaithu" ? CH.thuXem : CH.tuXem || CH.ttXem || CH.dnXem);
    });
    var st = { tab: TAB.some(function (t) { return t[0] === q.get("tab"); }) ? q.get("tab") : "dongtien", nam: NAM_NAY, tim: "", tuoi: "", thang: 0, loaiSo: "", chon: {}, mo: "" };
    var D = {};   // dữ liệu đã nạp theo năm: dt, cn, chi, thu, pt

    // ---------- khung ----------
    var namOpt = ""; for (var y = NAM_NAY + 1; y >= NAM_NAY - 4; y--) namOpt += "<option value='" + y + "'" + (y === NAM_NAY ? " selected" : "") + ">Năm " + y + "</option>";
    $g.html("<div class='dnc-dau'><div class='dnc-tab' role='tablist' aria-label='Phần'>" + TAB.map(function (t) { return "<button type='button' role='tab' data-tab='" + t[0] + "'>" + t[1] + "<em></em></button>"; }).join("") + "</div>" +
        "<div class='dnc-nuts'><select class='form-control tcnq-nam' aria-label='Năm'>" + namOpt + "</select>" +
        (CH.thuThem ? "<a class='btn btn-light border' href='/QuanLyThu/LapPhieu'><i class='fas fa-plus' aria-hidden='true'></i><span>Phiếu thu</span></a>" : "") +
        (CH.chiThem ? "<a class='btn btn-light border' href='/QuanLyChi/LapPhieu'><i class='fas fa-plus' aria-hidden='true'></i><span>Phiếu chi</span></a>" : "") +
        "<button type='button' class='btn btn-light border' data-xuat title='Xuất danh sách đang xem'><i class='fas fa-file-excel' aria-hidden='true'></i><span>Xuất Excel</span></button>" +
        "<button type='button' class='btn btn-light border' data-in title='In danh sách đang xem'><i class='fas fa-print' aria-hidden='true'></i><span>In</span></button>" +
        "<div class='tcnq-xo'><button type='button' class='btn btn-light border' data-xo aria-haspopup='true' aria-expanded='false' title='Thêm'><i class='fas fa-ellipsis-h' aria-hidden='true'></i><span class='sr-only'>Thêm</span></button>" +
        "<div class='tcnq-xo-ds' hidden><a href='/QuanLyTamUng/DeNghiChi'>Đề nghị chi</a><a href='/QuanLyTamUng/ThuHoi'>Tạm ứng và thu hồi</a>" +
        (CH.thuXem ? "<a href='/QuanLyThu'>Quản lý thu (màn cũ: kế hoạch thu, sổ theo dõi…)</a>" : "") + (CH.chiXem ? "<a href='/QuanLyChi'>Quản lý chi (màn cũ: kế hoạch chi…)</a>" : "") + "</div></div></div></div>" +
        "<div class='dnc-the tcnq-the' role='group' aria-label='Số tổng'></div><div class='dnc-loc tcnq-loc'></div><div class='dnc-bao' hidden></div><div class='dnc-ds' aria-live='polite'></div>");

    // ---------- nạp ----------
    function napDongTien() { return goi("/QuanLyThu/NganQuyApi/dongtien", { Nam: st.nam }).then(function (d) { D.dt = json(d) || {}; }); }
    function napCongNo() { return CH.thuXem ? goi("/QuanLyThu/TongQuanThuApi/congno", {}).then(function (d) { D.cn = (json(d) || []).filter(function (x) { return Number(x.ConNo) > 0; }); }) : $.Deferred().resolve().promise(); }
    function napChi() { return CH.chiXem ? goi("/QuanLyChi/TongQuanChiApi/ds", { Nam: st.nam, KemTamUng: "1" }).then(function (d) { var a = json(d) || []; D.chi = a.filter(function (x) { return Number(x.TinhVao) === 1; }); D.giu = a.filter(function (x) { return Number(x.TinhVao) !== 1; }); }) : $.Deferred().resolve().promise(); }
    function napThu() { return goi("/QuanLyThu/NganQuyApi/thu-ds", { Nam: st.nam }).then(function (d) { D.thu = json(d) || []; }); }
    function napPhaiTra() {
        var loai = [["TU", CH.tuXem], ["TT", CH.ttXem], ["DN", CH.dnXem]].filter(function (x) { return x[1]; }), ra = [];
        return $.when.apply($, loai.map(function (l) { return T.api(l[0], "ds", {}).then(function (d) { (d || []).forEach(function (x) { x.Loai = l[0]; ra.push(x); }); }); }))
            .then(function () { D.pt = ra; });
    }
    var CAN = { dongtien: ["dt", "cn", "chi"], phaithu: ["cn"], phaitra: ["pt"], so: ["thu", "chi"] }, NAP = { dt: napDongTien, cn: napCongNo, chi: napChi, thu: napThu, pt: napPhaiTra };
    var lan = 0;
    function nap(lai) {
        var l = ++lan, loi = [];
        if (lai) D = {};
        var thieu = CAN[st.tab].filter(function (k) { return !D[k]; });
        if (thieu.length) $g.find(".dnc-ds").html("<div class='dnc-rong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>Đang tải</div>");
        return $.when.apply($, thieu.map(function (k) { return NAP[k]().then(null, function (m) { loi.push(m); D[k] = D[k] || (k === "dt" ? {} : []); return $.Deferred().resolve(); }); }))
            .then(function () { if (l !== lan) return; st.loi = loi[0] || ""; ve(); });
    }

    // ---------- vẽ ----------
    function the(ten, so, phu, lop, data) { return "<button type='button'" + (data ? " " + data : " disabled") + " class='" + (lop || "") + "'><span>" + ten + "</span><b>" + so + "</b><small>" + (phu || "") + "</small></button>"; }
    function ve() {
        $g.find("[data-tab]").each(function () { this.setAttribute("aria-selected", this.getAttribute("data-tab") === st.tab); });
        $g.find("[data-tab=phaithu] em").text(D.cn ? D.cn.length : "");
        var choChi = (D.pt || []).filter(laChoChi).length; $g.find("[data-tab=phaitra] em").toggleClass("can", choChi > 0).text(D.pt ? choChi || "" : "");
        $g.find(".dnc-bao").prop("hidden", !st.loi).html(st.loi ? "<span>Chưa tải đủ. " + enc(st.loi) + "</span><button type='button' class='btn btn-light border' data-lai>Tải lại</button>" : "");
        ({ dongtien: veDongTien, phaithu: vePhaiThu, phaitra: vePhaiTra, so: veSo })[st.tab]();
    }

    // khoản chi đã ghi nhận nhưng chưa xác nhận đã trả tiền (tạm tính chấm công, ghi nhận theo kế hoạch)
    function uocTinh(x) { return /tạm tính|chưa chi trả|theo kế hoạch/i.test(x.TrangThai || ""); }

    // Dòng tiền
    // tiền ra theo tháng: cùng nguồn với «Sổ thu chi» (chi phí dự án + lương đã ghi nhận) khi xem được Quản lý chi
    function thangDT() {
        var th = ((D.dt || {}).Thang || []).map(function (x) { return $.extend({}, x); });
        if (D.chi && CH.chiXem) th.forEach(function (x) { x.Chi = cong(D.chi.filter(function (r) { return Number(String(r.Ngay || "").slice(5, 7)) === x.Thang && String(r.Ngay || "").slice(0, 4) === String(st.nam); }), "SoTien"); });
        return th;
    }
    function veDongTien() {
        var d = D.dt || {}, th = thangDT(), tu = d.Tuan || [], cn = D.cn || [];
        var vao = cong(th, "Thu"), ra = cong(th, "Chi");
        var uoc = cong((D.chi || []).filter(uocTinh), "SoTien"), giu = cong(D.giu || [], "SoTien"), qua = cong(cn.filter(function (x) { return tuoi(x) === "quangay"; }), "ConNo"), khongHan = cong(cn.filter(function (x) { return !x.Han; }), "ConNo");
        var conNo = cong(cn, "ConNo"), quaHan = cong(cn.filter(function (x) { return x.SoNgayQua > 0; }), "ConNo");
        $g.find(".tcnq-the").html(
            the("Tiền vào năm " + st.nam, tien(vao), "đợt hợp đồng đã thu + phiếu thu", "", "data-sang='so' data-loai='VAO'") +
            the("Chi đã ghi nhận năm " + st.nam, tien(ra), CH.chiXem ? "chi phí dự án + lương" + (uoc ? ", trong đó " + tien(uoc) + " chưa xác nhận đã trả" : "") + (giu ? "; chưa gồm tạm ứng đang giữ " + tien(giu) : "") : "chi phí đã ghi nhận vào dự án", "", "data-sang='so' data-loai='RA'") +
            the("Còn phải thu", tien(conNo), quaHan ? "<b class='tcnq-do'>quá hạn " + tien(quaHan) + "</b>" : cn.length + " đợt", quaHan ? "loi" : "", CH.thuXem ? "data-sang='phaithu'" : "") +
            the("Chờ chi tiền", tien(d.ChoChi), "đang chờ duyệt " + tien(d.ChoDuyet), Number(d.ChoChi) > 0 ? "can" : "", "data-sang='phaitra'"));
        $g.find(".tcnq-loc").prop("hidden", true);
        var max = Math.max.apply(null, th.map(function (x) { return Math.max(Number(x.Thu) || 0, Number(x.Chi) || 0); }).concat([1])), thNay = st.nam === NAM_NAY ? new Date().getMonth() + 1 : 13;
        var h = "<h2 class='tcnq-kh'>Tiền vào và chi đã ghi nhận theo tháng năm " + st.nam + "</h2><div class='tcnq-cot' role='img' aria-label='Biểu đồ tiền vào, tiền ra theo tháng'>" + th.map(function (x) {
            return "<div class='tcnq-c" + (x.Thang > thNay ? " sau" : "") + "' title='Tháng " + x.Thang + ": vào " + tien(x.Thu) + ", ra " + tien(x.Chi) + "'><div class='tcnq-c-cot'><i class='vao' style='height:" + Math.round((Number(x.Thu) || 0) / max * 100) + "%'></i><i class='ra' style='height:" + Math.round((Number(x.Chi) || 0) / max * 100) + "%'></i></div><span>T" + x.Thang + "</span></div>";
        }).join("") + "</div><div class='tcnq-chu'><span><i class='vao'></i>Tiền vào</span><span><i class='ra'></i>Chi đã ghi nhận</span></div>";
        var luy = 0;
        h += "<h2 class='tcnq-kh'>Dự báo 13 tuần tới<small>Thu theo ngày dự kiến của đợt hợp đồng; chi = khoản đã duyệt chờ chi" + (CH.thuXem ? (quaHan || qua ? ". Chưa tính: đã qua ngày dự kiến " + tien(quaHan + qua) : "") + (khongHan ? (quaHan || qua ? ", " : ". Chưa tính: ") + "chưa có ngày dự kiến " + tien(khongHan) : "") : "") + "</small></h2>" +
            "<table class='dnc-bang tcnq-bang'><thead><tr><th>Tuần</th><th class='so'>Dự kiến thu</th><th class='so'>Dự kiến chi</th><th class='so'>Chênh lệch luỹ kế</th></tr></thead><tbody>" + tu.map(function (x) {
                luy += (Number(x.ThuDuKien) || 0) - (Number(x.ChiDuKien) || 0);
                return "<tr><td>" + ngay(x.TuNgay) + " – " + ngay(x.DenNgay) + "</td><td class='so' data-nhan='Dự kiến thu'>" + (Number(x.ThuDuKien) ? tien(x.ThuDuKien) : "–") + "</td><td class='so' data-nhan='Dự kiến chi'>" + (Number(x.ChiDuKien) ? tien(x.ChiDuKien) : "–") + "</td><td class='so " + (luy < 0 ? "tcnq-do" : "") + "' data-nhan='Luỹ kế'>" + tien(luy) + "</td></tr>";
            }).join("") + "</tbody></table>";
        $g.find(".dnc-ds").html(h);
    }

    // Phải thu: tuổi nợ
    var TUOI = [["", "Tất cả"], ["chuahan", "Chưa đến hạn"], ["quangay", "Qua ngày dự kiến, thiếu hồ sơ"], ["khonghan", "Chưa có hạn"], ["1-30", "Quá 1–30 ngày"], ["31-60", "Quá 31–60 ngày"], ["61-90", "Quá 61–90 ngày"], ["90", "Quá trên 90 ngày"]];
    function tuoi(x) { var n = Number(x.SoNgayQua) || 0; return !x.Han ? "khonghan" : n <= 0 ? String(x.Han).slice(0, 10) < iso(new Date()) ? "quangay" : "chuahan" : n <= 30 ? "1-30" : n <= 60 ? "31-60" : n <= 90 ? "61-90" : "90"; }
    function loc(ds, f) {
        var t = kd(st.tim).split(/\s+/).filter(Boolean);
        return ds.filter(function (x) { if (!t.length) return true; var s = kd(f(x)); return t.every(function (m) { return s.indexOf(m) >= 0; }); });
    }
    function oTim(ph) { return "<div class='dnc-tim'><input type='search' placeholder='" + ph + "' aria-label='" + ph + "' value='" + enc(st.tim) + "' /></div>"; }
    function dsPhaiThu() {
        return loc(D.cn || [], function (x) { return [x.Ma, x.Ten, x.KhachHang, x.TenDot, x.SoHoaDon, x.Tinh].join(" "); }).filter(function (x) { return !st.tuoi || tuoi(x) === st.tuoi; })
            .sort(function (a, b) { return (Number(b.SoNgayQua) || 0) - (Number(a.SoNgayQua) || 0) || (Number(b.ConNo) || 0) - (Number(a.ConNo) || 0); });
    }
    function vePhaiThu() {
        var cn = D.cn || [];
        $g.find(".tcnq-the").html(TUOI.slice(1).filter(function (t) { return !/^(khonghan|quangay)$/.test(t[0]) || cn.some(function (x) { return tuoi(x) === t[0]; }); }).map(function (t) {
            var ds = cn.filter(function (x) { return tuoi(x) === t[0]; });
            return the(t[1], tien(cong(ds, "ConNo")), ds.length + " đợt", /^(1-30|31-60|61-90|90)$/.test(t[0]) && ds.length ? "loi" : "", "data-tuoi='" + t[0] + "' aria-pressed='" + (st.tuoi === t[0]) + "'");
        }).join(""));
        $g.find(".tcnq-loc").prop("hidden", false).html(oTim("Tìm dự án, khách hàng, đợt, số hoá đơn"));
        var ds = dsPhaiThu();
        if (!ds.length) { $g.find(".dnc-ds").html(rong(st.tim || st.tuoi ? "Không có đợt nào khớp." : "Không còn khoản phải thu.", "fa-check-circle")); return; }
        $g.find(".dnc-ds").html("<table class='dnc-bang tcnq-bang'><thead><tr><th>Đợt thu</th><th>Dự án</th><th>Khách hàng</th><th class='so'>Còn phải thu</th><th>Hạn</th><th></th></tr></thead><tbody>" + ds.map(function (x) {
            var n = Number(x.SoNgayQua) || 0, han = !x.Han ? "<span class='tcnq-mo'>Chưa có hạn</span>" : "<span class='" + (n > 0 ? "tcnq-do" : "") + "'>" + (n > 0 ? "Quá hạn " + n + " ngày" : (tuoi(x) === "quangay" ? "Dự kiến " : "Hạn ") + ngay(x.Han)) + "</span>" + (n > 0 ? "<small>Hạn " + ngay(x.Han) + "</small>" : tuoi(x) === "quangay" ? "<small>Chưa nghiệm thu hoặc xuất hoá đơn</small>" : "");
            var nuts = (CH.thuSua && !x.CoPhieu ? nut("dathu", "fa-check", "Đã thu", "btn-light border tcd-ok") : "") + (CH.thuThem ? "<a class='btn btn-light border' href='/QuanLyThu/LapPhieu?dot=" + enc(x.Id) + "&duAn=" + enc(x.DuAnId) + "'><i class='fas fa-file-invoice-dollar' aria-hidden='true'></i><span>Phiếu thu</span></a>" : "");
            return "<tr data-id='" + enc(x.Id) + "'><td class='dnc-nd'><b>" + enc(x.TenDot || ("Đợt " + x.SoDot)) + "</b><small>" + [x.SoHoaDon ? "HĐ " + enc(x.SoHoaDon) : "", x.NgayXuatHoaDon ? "xuất " + ngay(x.NgayXuatHoaDon) : "", Number(x.DaThu) ? "đã thu " + tien(x.DaThu) : ""].filter(Boolean).join(" · ") + "</small></td>" +
                "<td class='dnc-da'>" + duAn(x) + "</td><td class='tcnq-kh2'>" + enc(x.KhachHang || "") + "</td><td class='so' data-nhan='Còn phải thu'><b>" + tien(x.ConNo) + "</b></td><td class='tcnq-han'>" + han + "</td><td class='dnc-nut'><span>" + nuts + "</span></td></tr>" +
                (st.mo === x.Id ? "<tr class='tcnq-form'><td colspan='6'>" + formDaThu(x) + "</td></tr>" : "");
        }).join("") + "</tbody><tfoot><tr><td colspan='3'>Tổng " + ds.length + " đợt</td><td class='so'>" + tien(cong(ds, "ConNo")) + "</td><td colspan='2'></td></tr></tfoot></table>");
    }
    function formDaThu(x) {
        var hom = iso(new Date());
        return "<form class='tcnq-f' data-dot='" + enc(x.Id) + "' novalidate><b>Ghi nhận đã thu " + tien(x.ConNo) + " — " + enc(x.TenDot || "") + " (" + enc(x.Ma || "") + ")</b>" +
            "<label><span>Ngày tiền về *</span><input type='date' name='NgayThu' value='" + hom + "' max='" + hom + "' /></label>" +
            "<label><span>Số hoá đơn</span><input name='SoHoaDon' maxlength='50' value='" + enc(x.SoHoaDon || "") + "' /></label>" +
            "<label><span>Ngày hoá đơn</span><input type='date' name='NgayHoaDon' value='" + (x.NgayXuatHoaDon ? String(x.NgayXuatHoaDon).slice(0, 10) : "") + "' /></label>" +
            "<label class='rong'><span>Ghi chú</span><input name='GhiChu' maxlength='500' /></label>" +
            "<p class='rong tcnq-mo'>Ghi nhận cả đợt đã thu đủ. Thu một phần hoặc cần định khoản thì bấm «Phiếu thu».</p>" +
            "<div class='rong tcnq-cum'><button type='button' class='btn btn-light border' data-l='huy'>Huỷ</button><button type='submit' class='btn btn-primary'>Lưu đã thu</button></div></form>";
    }

    // Phải trả
    var LOAI = { TU: "Tạm ứng", TT: "Hoàn ứng", DN: "Đề nghị thanh toán" }, MAN = { TU: "QuanLyTamUng", TT: "QuanLyThanhToanTamUng", DN: "QuanLyDeNghiThanhToan" };
    function soTien(x) { return Number(x.TienDeNghi != null ? x.TienDeNghi : x.SoTien) || 0; }
    function laChoChi(x) { return x.Buoc === "DADUYET"; }
    function laChoDuyet(x) { return /^CHO_|DANGXULY/.test(x.Buoc || ""); }
    function timPT(x) { return [x.TenNguoiLap, x.NguoiLap, x.NoiDung, x.SoPhieu, x.MaDuAn, x.TenDuAn, LOAI[x.Loai]].join(" "); }
    function vePhaiTra() {
        var pt = D.pt || [], chi = pt.filter(laChoChi), duyet = pt.filter(laChoDuyet), coChi = chi.some(function (x) { return x.DuocChi; });
        $g.find(".tcnq-the").html(
            the("Đã duyệt – chờ chi", tien(cong(chi, soTien)), chi.length + " phiếu", chi.length ? "can" : "") +
            the("Đang chờ duyệt", tien(cong(duyet, soTien)), duyet.length + " phiếu") +
            the("Chờ tôi duyệt", duyet.filter(function (x) { return x.LaToi; }).length + " phiếu", "bấm để mở Đề nghị chi", "", "data-sang-url='/QuanLyTamUng/DeNghiChi'"));
        $g.find(".tcnq-loc").prop("hidden", false).html(oTim("Tìm người lập, nội dung, dự án, số phiếu") + (coChi ? "<button type='button' class='btn btn-primary' data-dachi disabled><i class='fas fa-money-bill-wave' aria-hidden='true'></i><span>Đánh dấu đã chi</span></button>" : ""));
        function dong(x, co) {
            var c = T.dongChu(x, x.Loai);
            return "<tr data-id='" + enc(x.Id) + "' data-loai='" + x.Loai + "'>" + (co ? "<td class='tcnq-chk'>" + (x.DuocChi ? "<input type='checkbox' aria-label='Chọn phiếu' " + (st.chon[x.Loai + x.Id] ? "checked" : "") + " />" : "") + "</td>" : "") +
                "<td class='dnc-nd'><b>" + enc(x.NoiDung || "Chưa ghi nội dung") + "</b><small>" + LOAI[x.Loai] + (x.SoPhieu ? " " + enc(x.SoPhieu) : "") + " · " + enc(x.TenNguoiLap || x.NguoiLap || "") + " · " + ngay(x.NgayPhieu || x.NgayTao) + "</small></td>" +
                "<td class='dnc-da'>" + duAn({ Ma: x.MaDuAn, Ten: x.TenDuAn, DuAnId: x.DuAnId }) + "</td><td class='so' data-nhan='Số tiền'><b>" + tien(soTien(x)) + "</b></td><td class='dnc-tt'><div class='tcd-chu " + c.lop + "'>" + c.html + "</div></td><td class='dnc-nut'><span>" + nut("in", "fa-print", "In phiếu") + "</span></td></tr>";
        }
        var a = loc(chi, timPT), b = loc(duyet, timPT), h = "";
        if (a.length) h += "<h2 class='tcnq-kh'>Đã duyệt – chờ chi tiền <em>" + a.length + "</em></h2><table class='dnc-bang tcnq-bang'><thead><tr><th class='tcnq-chk'>" + (coChi ? "<input type='checkbox' data-tatca aria-label='Chọn tất cả' />" : "") + "</th><th>Nội dung</th><th>Dự án</th><th class='so'>Số tiền</th><th>Trạng thái</th><th></th></tr></thead><tbody>" + a.map(function (x) { return dong(x, true); }).join("") + "</tbody></table>";
        if (b.length) h += "<h2 class='tcnq-kh'>Đang chờ duyệt <em>" + b.length + "</em></h2><table class='dnc-bang tcnq-bang'><thead><tr><th>Nội dung</th><th>Dự án</th><th class='so'>Số tiền</th><th>Đang ở bước</th><th></th></tr></thead><tbody>" + b.map(function (x) { return dong(x, false); }).join("") + "</tbody></table>";
        $g.find(".dnc-ds").html(h || rong(st.tim ? "Không có phiếu nào khớp." : "Không có khoản nào chờ chi hay chờ duyệt.", "fa-check-circle"));
        demChon();
    }
    function demChon() { var n = Object.keys(st.chon).length; $g.find("[data-dachi]").prop("disabled", !n).find("span").text(n ? "Đánh dấu đã chi (" + n + ")" : "Đánh dấu đã chi"); }

    // Sổ thu chi
    function dongSo() {
        var vao = (D.thu || []).map(function (x) { return { Ngay: x.Ngay, Vao: Number(x.SoTien) || 0, Ra: 0, Loai: "VAO", Nguon: x.Nguon === "PHIEU" ? "Phiếu thu" : "Đợt hợp đồng", NoiDung: x.NoiDung, Ma: x.Ma, Ten: x.Ten, DuAnId: x.DuAnId, Url: x.Url }; });
        var ra = (D.chi || []).map(function (x) { return { Ngay: String(x.Ngay || "").slice(0, 10), Vao: 0, Ra: Number(x.SoTien) || 0, Loai: "RA", Nguon: x.Nhom || x.Nguon, NoiDung: x.NoiDung, TrangThai: x.TrangThai, Ma: x.Ma, Ten: x.Ten, DuAnId: x.DuAnId, Url: x.Url }; });
        return vao.concat(ra).filter(function (x) { return (!st.thang || Number(x.Ngay.slice(5, 7)) === st.thang) && (!st.loaiSo || x.Loai === st.loaiSo); })
            .sort(function (a, b) { return a.Ngay < b.Ngay ? 1 : a.Ngay > b.Ngay ? -1 : 0; });
    }
    function dsSo() { return loc(dongSo(), function (x) { return [x.NoiDung, x.Ma, x.Ten, x.Nguon, x.TrangThai].join(" "); }); }
    function veSo() {
        var ds = dsSo(), vao = cong(ds, "Vao"), ra = cong(ds, "Ra");
        $g.find(".tcnq-the").html(the("Tiền vào", tien(vao), ds.filter(function (x) { return x.Vao; }).length + " khoản", "", "data-loai='VAO' aria-pressed='" + (st.loaiSo === "VAO") + "'") +
            the("Chi đã ghi nhận", tien(ra), ds.filter(function (x) { return x.Ra; }).length + " khoản", "", "data-loai='RA' aria-pressed='" + (st.loaiSo === "RA") + "'") +
            the("Chênh lệch", tien(vao - ra), st.thang ? "tháng " + st.thang + "/" + st.nam : "năm " + st.nam, vao - ra < 0 ? "loi" : ""));
        var thOpt = "<option value='0'>Cả năm</option>"; for (var i = 1; i <= 12; i++) thOpt += "<option value='" + i + "'" + (st.thang === i ? " selected" : "") + ">Tháng " + i + "</option>";
        $g.find(".tcnq-loc").prop("hidden", false).html("<select class='form-control tcnq-thang' aria-label='Tháng'>" + thOpt + "</select>" + oTim("Tìm nội dung, dự án, nguồn"));
        if (!ds.length) { $g.find(".dnc-ds").html(rong(st.tim || st.thang || st.loaiSo ? "Không có khoản nào khớp." : "Chưa có khoản thu chi nào trong năm " + st.nam + ".")); return; }
        var hien = ds.slice(0, st.nhieu ? ds.length : 300);
        $g.find(".dnc-ds").html("<table class='dnc-bang tcnq-bang'><thead><tr><th>Ngày</th><th>Nội dung</th><th>Dự án</th><th class='so'>Tiền vào</th><th class='so'>Chi đã ghi nhận</th></tr></thead><tbody>" + hien.map(function (x) {
            return "<tr" + (x.Url ? " data-url='" + enc(x.Url) + "' tabindex='0'" : "") + "><td class='tcnq-ngay'>" + ngay(x.Ngay) + "</td><td class='dnc-nd'><b>" + enc(x.NoiDung || "") + "</b><small>" + enc(x.Nguon || "") + (x.TrangThai ? " · " + enc(x.TrangThai) : "") + "</small></td><td class='dnc-da'>" + duAn(x) + "</td>" +
                "<td class='so tcnq-vao' data-nhan='Tiền vào'>" + (x.Vao ? tien(x.Vao) : "") + "</td><td class='so tcnq-ra' data-nhan='Chi đã ghi nhận'>" + (x.Ra ? tien(x.Ra) : "") + "</td></tr>";
        }).join("") + "</tbody><tfoot><tr><td colspan='3'>Tổng " + ds.length + " khoản</td><td class='so'>" + tien(vao) + "</td><td class='so'>" + tien(ra) + "</td></tr></tfoot></table>" +
            (hien.length < ds.length ? "<div class='tcnq-them'><button type='button' class='btn btn-light border' data-nhieu>Xem thêm " + (ds.length - hien.length) + " khoản</button></div>" : ""));
    }

    // ---------- Excel + in: cùng một bảng, đúng phần đang lọc ----------
    function xuat(inRa) {
        var C = function (t, k, r) { return { Ten: t, Kieu: k, Rong: r }; }, ten, trang, ky = "Ngày " + ngay(new Date());
        function T1(t, cot, ds, o, tong) { return { Ten: t, Cot: cot, Dong: ds.map(function (x) { return { O: o(x) }; }).concat([{ Dam: true, O: tong }]), n: ds.length }; }
        if (st.tab === "dongtien") {
            var th = thangDT(), tu = (D.dt || {}).Tuan || [], luy = 0; ten = "DongTien_" + st.nam; ky = "Năm " + st.nam + ", lập ngày " + ngay(new Date());
            trang = [T1("Dòng tiền theo tháng", [C("Tháng", "chu", 110), C("Tiền vào", "tien", 140), C("Chi đã ghi nhận", "tien", 140), C("Chênh lệch", "tien", 140)], th, function (x) { return ["Tháng " + x.Thang, Number(x.Thu) || 0, Number(x.Chi) || 0, (Number(x.Thu) || 0) - (Number(x.Chi) || 0)]; }, ["CẢ NĂM", cong(th, "Thu"), cong(th, "Chi"), cong(th, "Thu") - cong(th, "Chi")]),
                T1("Dự báo 13 tuần tới", [C("Tuần", "chu", 190), C("Dự kiến thu", "tien", 140), C("Dự kiến chi", "tien", 140), C("Chênh lệch luỹ kế", "tien", 140)], tu, function (x) { luy += (Number(x.ThuDuKien) || 0) - (Number(x.ChiDuKien) || 0); return [ngay(x.TuNgay) + " – " + ngay(x.DenNgay), Number(x.ThuDuKien) || 0, Number(x.ChiDuKien) || 0, luy]; }, ["TỔNG CỘNG", cong(tu, "ThuDuKien"), cong(tu, "ChiDuKien"), cong(tu, "ThuDuKien") - cong(tu, "ChiDuKien")])];
        } else if (st.tab === "phaithu") {
            var a = dsPhaiThu(); ten = "PhaiThu";
            trang = [T1("Phải thu", [C("Dự án", "chu", 130), C("Khách hàng", "chu", 200), C("Đợt", "chu", 200), C("Hạn", "ngay", 95), C("Quá hạn (ngày)", "so", 80), C("Giá trị đợt", "tien", 120), C("Đã thu", "tien", 120), C("Còn phải thu", "tien", 120)], a,
                function (x) { return [x.Ma, x.KhachHang || "", x.TenDot || "Đợt " + x.SoDot, x.Han, Math.max(0, Number(x.SoNgayQua) || 0), Number(x.SoTien), Number(x.DaThu), Number(x.ConNo)]; }, ["TỔNG CỘNG", "", "", "", "", cong(a, "SoTien"), cong(a, "DaThu"), cong(a, "ConNo")])];
        } else if (st.tab === "phaitra") {
            var b = loc((D.pt || []).filter(laChoChi), timPT).concat(loc((D.pt || []).filter(laChoDuyet), timPT)); ten = "PhaiTra";
            trang = [T1("Phải trả", [C("Loại", "chu", 110), C("Số phiếu", "chu", 120), C("Người lập", "chu", 150), C("Nội dung", "chu", 300), C("Dự án", "chu", 120), C("Ngày", "ngay", 95), C("Số tiền", "tien", 120), C("Trạng thái", "chu", 150)], b,
                function (x) { return [LOAI[x.Loai], x.SoPhieu || "", x.TenNguoiLap || x.NguoiLap || "", x.NoiDung || "", x.MaDuAn || "", x.NgayPhieu || x.NgayTao, soTien(x), laChoChi(x) ? "Đã duyệt, chờ chi" : "Đang chờ duyệt"]; }, ["TỔNG CỘNG", "", "", "", "", "", cong(b, soTien), ""])];
        } else {
            var s = dsSo(); ten = "SoThuChi_" + st.nam + (st.thang ? "_T" + st.thang : ""); ky = (st.thang ? "Tháng " + st.thang + "/" : "Năm ") + st.nam + ", lập ngày " + ngay(new Date());
            trang = [T1("Sổ thu chi", [C("Ngày", "ngay", 90), C("Nội dung", "chu", 320), C("Nguồn", "chu", 130), C("Tình trạng", "chu", 130), C("Dự án", "chu", 120), C("Tiền vào", "tien", 115), C("Chi đã ghi nhận", "tien", 115)], s,
                function (x) { return [x.Ngay, x.NoiDung || "", x.Nguon || "", x.TrangThai || "", x.Ma || "", x.Vao || null, x.Ra || null]; }, ["", "TỔNG CỘNG", "", "", "", cong(s, "Vao"), cong(s, "Ra")])];
        }
        if (!trang.some(function (t) { return t.n; })) { T.bao(false, "Không có dòng nào trong danh sách."); return; }
        if (inRa) w.SBTcIn.bang(trang, ky); else w.sbXuatSo(trang, ten + "_" + iso(new Date()).replace(/-/g, ""), ky);
    }

    // ---------- thao tác ----------
    function sangTab(t) { st.tab = t; st.tim = ""; history.replaceState(null, "", "?tab=" + t); nap(); }
    var hen;
    $g.on("click", "[data-tab]", function () { sangTab(this.getAttribute("data-tab")); })
        .on("change", ".tcnq-nam", function () { st.nam = Number(this.value); D.dt = D.chi = D.giu = D.thu = null; nap(); })
        .on("change", ".tcnq-thang", function () { st.thang = Number(this.value); ve(); })
        .on("input", ".dnc-tim input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { st.tim = v; ve(); var i = $g.find(".dnc-tim input")[0]; if (i) { i.focus(); i.setSelectionRange(v.length, v.length); } }, 250); })
        .on("click", "[data-lai]", function () { nap(true); }).on("click", "[data-xuat]", function () { xuat(); }).on("click", "[data-in]", function () { xuat(true); }).on("click", "[data-l='in']", function () { var $r = $(this).closest("tr"), id = $r.attr("data-id"), l = $r.attr("data-loai"); w.SBTcIn.phieu((D.pt || []).filter(function (x) { return x.Id === id && x.Loai === l; })); }).on("click", "[data-nhieu]", function () { st.nhieu = true; ve(); })
        .on("click", "[data-xo]", function (e) { e.stopPropagation(); var $d = $g.find(".tcnq-xo-ds"); $d.prop("hidden", !$d.prop("hidden")); this.setAttribute("aria-expanded", !$d.prop("hidden")); })
        .on("click", "[data-sang]", function () { var t = this.getAttribute("data-sang"); if (this.hasAttribute("data-loai")) st.loaiSo = this.getAttribute("data-loai"); sangTab(t); })
        .on("click", "[data-sang-url]", function () { location.href = this.getAttribute("data-sang-url"); })
        .on("click", "[data-tuoi]", function () { var t = this.getAttribute("data-tuoi"); st.tuoi = st.tuoi === t ? "" : t; ve(); })
        .on("click", ".tcnq-the [data-loai]", function () { if (st.tab !== "so" || this.hasAttribute("data-sang")) return; var t = this.getAttribute("data-loai"); st.loaiSo = st.loaiSo === t ? "" : t; ve(); })
        .on("click", "[data-l='dathu']", function () { var id = $(this).closest("tr").attr("data-id"); st.mo = st.mo === id ? "" : id; ve(); var f = $g.find(".tcnq-f")[0]; if (f) { f.scrollIntoView({ block: "nearest" }); $(f).find("[name=NgayThu]").trigger("focus"); } })
        .on("click", ".tcnq-f [data-l='huy']", function () { st.mo = ""; ve(); })
        .on("submit", ".tcnq-f", function (e) {
            e.preventDefault();
            var $f = $(this), o = { DotId: $f.attr("data-dot") }, $n = $f.find("[type=submit]");
            $f.find("[name]").each(function () { o[this.name] = $.trim(this.value); });
            if (!o.NgayThu) { T.bao(false, "Nhập ngày tiền về."); return; }
            $n.prop("disabled", true);
            goi("/QuanLyThu/TongQuanThuApi/da-thu", o).then(function () { T.bao(true, "Đã ghi nhận đã thu."); st.mo = ""; D.cn = D.dt = D.thu = null; nap(); }, function (m) { $n.prop("disabled", false); T.bao(false, m); });
        })
        .on("change", ".tcnq-chk input[type=checkbox]:not([data-tatca])", function () { var $r = $(this).closest("tr"), k = $r.attr("data-loai") + $r.attr("data-id"); if (this.checked) st.chon[k] = 1; else delete st.chon[k]; demChon(); })
        .on("change", "[data-tatca]", function () { var on = this.checked; $g.find(".tcnq-chk input[type=checkbox]:not([data-tatca])").each(function () { this.checked = on; $(this).trigger("change"); }); })
        .on("click", "[data-dachi]", function () {
            var nhom = {}; Object.keys(st.chon).forEach(function (k) { (nhom[k.slice(0, 2)] = nhom[k.slice(0, 2)] || []).push(k.slice(2)); });
            var ds = (D.pt || []).filter(function (x) { return st.chon[x.Loai + x.Id]; }), tong = cong(ds, soTien);
            T.hoiCo("Đã chi " + tien(tong) + "?", ds.length + " phiếu. Chỉ bấm khi tiền đã chi thật; tạm ứng bắt đầu tính hạn quyết toán từ hôm nay.", "Đã chi tiền").then(function () {
                $.when.apply($, Object.keys(nhom).map(function (l) { return T.api(l, "dachi", { Ids: nhom[l] }); }))
                    .then(function () { T.bao(true, "Đã đánh dấu đã chi " + ds.length + " phiếu."); st.chon = {}; D.pt = D.dt = null; nap(); }, function (m) { T.bao(false, m); st.chon = {}; D.pt = null; nap(); });
            });
        })
        .on("click", ".tcnq-bang tbody tr[data-loai]", function (e) {
            if ($(e.target).closest("input,a,button,.sbqr-nho").length) return;
            w.showModal("/" + MAN[this.getAttribute("data-loai")] + "/ShowViewPopup?id=" + this.getAttribute("data-id"), "lg");
        })
        .on("click keydown", "tr[data-url]", function (e) { if (e.type === "keydown" && e.key !== "Enter") return; if ($(e.target).closest("a,button,.sbqr-nho").length) return; location.href = this.getAttribute("data-url"); });
    $(document).on("click", function (e) { if (!$(e.target).closest(".tcnq-xo").length) $g.find(".tcnq-xo-ds").prop("hidden", true); });
    w.refreshGrid = w.refreshGridTamUng = w.refreshGridThanhToanTamUng = w.refreshGridDeNghiThanhToan = function () { D.pt = null; nap(); };
    nap();
})(window, window.jQuery);
