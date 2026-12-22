/* =====================================================================
   16/12/2026 — «TẠM ỨNG VÀ THU HỒI» (/QuanLyTamUng/ThuHoi), chủ dự án «Làm theo mẫu»
     Của tôi        khoản mình xin: đang chờ duyệt, đang giữ (còn phải quyết toán, hạn), đã xong
     Chờ tôi duyệt  tạm ứng chờ duyệt · chờ chi tiền · hoá đơn / tiền nộp lại chờ xác nhận · xin gia hạn
     Cần thu hồi    từng người đang giữ bao nhiêu, quá hạn bao lâu, nút Nhắc (người xem được phiếu của người khác)
   Phiếu tạm ứng + duyệt: trang Lap và sp_TC_DuyetPhieu sẵn có (SBTcDuyet). Thu hồi: /QuanLyTamUng/ThuHoiApi/{lenh} → sp_TC_TamUng_ThuHoi; máy chủ kiểm mọi quyền.
   ===================================================================== */
(function (w, $) {
    "use strict";
    var T = w.SBTcDuyet, CH = w.SB_TUTH || {}, $g = $("#sbTamUngThuHoi");
    if (!$g.length || !T) return;
    var enc = T.enc, ngay = T.ngay,
        // 16/12: định dạng tiền kiểu Việt ngay từ lần vẽ đầu (kendo có thể chưa nạp văn hoá vi-VN lúc đó → «74,150,000»)
        so0 = function (v) { return (Math.round(Number(v) || 0)).toLocaleString("vi-VN"); }, tien = function (v) { return so0(v) + " đ"; }, NAY = "/QuanLyTamUng/ThuHoi", VE = "ve=" + encodeURIComponent(NAY);
    var q = new URLSearchParams(location.search);
    var st = { muc: q.get("muc") || "", tim: "", qua: false, mo: {}, ds: [], xn: [], gh: [], tu: [], tt: [], cau: {} };
    function kd(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function cong(ds, f) { return ds.reduce(function (a, x) { return a + (Number(x[f]) || 0); }, 0); }
    function iso(d) { var p = function (n) { return (n < 10 ? "0" : "") + n; }; return d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate()); }
    function them(d, n) { var x = new Date(d); x.setDate(x.getDate() + n); return x; }
    function soTien(x) { return Number(x.TienDeNghi != null ? x.TienDeNghi : x.SoTien) || 0; }
    function nut(l, ic, chu, lop, attr) { return "<button type='button' class='btn " + (lop || "btn-light border") + "' data-l='" + l + "'" + (attr || "") + "><i class='fas " + ic + "' aria-hidden='true'></i><span>" + chu + "</span></button>"; }
    function goi(duong, lenh, o) {
        return $.ajax({ url: "/QuanLyTamUng/" + duong + "/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify(o || {}) })
            .then(function (r) { return r && r.IsSuccess ? r.Data || [] : $.Deferred().reject(r && r.Message && !/<|^Lỗi (API|hệ thống|kết nối)/.test(r.Message) ? r.Message : "Chưa thực hiện được, hãy thử lại.").promise(); },
                function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    function api(lenh, o) { return goi("ThuHoiApi", lenh, o); }

    // ---------- khung ----------
    $g.html("<div class='dnc-dau'><div class='dnc-tab' role='tablist' aria-label='Phần việc'></div><div class='dnc-nuts'>" +
        (CH.tuThem ? "<a class='btn btn-primary' href='/QuanLyTamUng/Lap?" + VE + "'><i class='fas fa-plus' aria-hidden='true'></i><span>Xin tạm ứng</span></a>" : "") +
        "<button type='button' class='btn btn-light border' data-xuat title='Xuất danh sách đang xem'><i class='fas fa-file-excel' aria-hidden='true'></i><span>Xuất Excel</span></button>" +
        "<button type='button' class='btn btn-light border' data-in title='In danh sách đang xem'><i class='fas fa-print' aria-hidden='true'></i><span>In</span></button>" +
        "<button type='button' class='btn btn-light border' data-quydinh title='Hạn quyết toán và lịch nhắc'><i class='fas fa-sliders-h' aria-hidden='true'></i><span>Quy định</span></button></div></div>" +
        "<div class='dnc-the tuth-the' role='group' aria-label='Số tổng'></div>" +
        "<div class='dnc-loc'><div class='dnc-tim'><input type='search' placeholder='Tìm người, nội dung, dự án' aria-label='Tìm khoản tạm ứng' /></div></div>" +
        "<div class='dnc-bao' hidden></div><div class='dnc-ds' aria-live='polite'></div>");

    // ---------- tải ----------
    var lan = 0;
    function nap(giu) {
        var l = ++lan, loi = [];
        function cho(p, f) { return p.then(f, function (m) { loi.push(m); return $.Deferred().resolve(); }); }
        if (!giu) $g.find(".dnc-ds").html("<div class='dnc-rong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>Đang tải</div>");
        return $.when(
            cho(api("ds"), function (b) { if (l === lan) { st.ds = b[0] || []; st.xn = b[1] || []; st.gh = b[2] || []; st.cau = (b[3] || [])[0] || {}; } }),
            CH.tuXem ? cho(T.api("TU", "ds", {}), function (d) { if (l === lan) st.tu = d || []; }) : 0,
            CH.ttXem ? cho(T.api("TT", "ds", {}), function (d) { if (l === lan) st.tt = d || []; }) : 0
        ).then(function () {
            if (l !== lan) return;
            st.loi = loi[0] || "";
            if (!/^(toi|duyet|thu)$/.test(st.muc)) st.muc = demDuyet() ? "duyet" : cuaToi().some(function (x) { return x.Mo; }) || !conNo(true).length ? "toi" : "thu";
            if (st.muc === "thu" && !coThu()) st.muc = "toi";
            ve();
        });
    }
    // thứ tự: đang giữ tiền (quá hạn lâu nhất trước) → phiếu bị trả lại → phiếu đang đi → đã xong
    function thu(x) { return !x.Mo ? 3 : !x.Phieu ? 0 : /^(NHAP|TRALAI)$/.test(x.Phieu.Buoc) ? 1 : 2; }
    function cuaToi() {   // phiếu đang đi duyệt + khoản đã chi, gộp một danh sách
        var da = {}, ds = st.ds.filter(function (x) { return x.CuaToi; }).map(function (x) { da[x.Id.toLowerCase()] = 1; return $.extend({ Mo: Number(x.ConLai) > 0 }, x); });
        return st.tu.filter(function (x) { return kd(x.NguoiLap) === kd(CH.toi) && !da[String(x.Id).toLowerCase()] && x.Buoc !== "DACHI"; })
            .map(function (x) { return { Id: x.Id, NoiDung: x.NoiDung, NgayChi: x.NgayPhieu || x.NgayTao, DuAnId: x.DuAnId, MaDuAn: x.MaDuAn, TenDuAn: x.TenDuAn, SoTien: soTien(x), Phieu: x, Mo: x.Buoc !== "TUCHOI" }; })
            .concat(ds).sort(function (a, b) { return thu(a) - thu(b) || (Number(b.QuaHan) || 0) - (Number(a.QuaHan) || 0); });
    }
    function conNo(nguoiKhac) { return st.ds.filter(function (x) { return Number(x.ConLai) > 0 && (!nguoiKhac || !x.CuaToi); }); }
    function coThu() { return st.cau.XemHet || st.ds.some(function (x) { return !x.CuaToi; }); }
    function choDuyet(ds) { return ds.filter(function (x) { return x.LaToi && /^CHO_|DANGXULY/.test(x.Buoc); }); }
    function choChi() { return st.tu.filter(function (x) { return x.DuocChi && x.Buoc === "DADUYET"; }); }
    function demDuyet() { return choDuyet(st.tu).length + choDuyet(st.tt).length + choChi().length + st.xn.length + st.gh.length; }
    function loc(ds) {
        var t = kd(st.tim).split(/\s+/).filter(Boolean);
        return !t.length ? ds : ds.filter(function (x) { var s = kd([x.TenNguoi, x.Nguoi, x.TenNguoiLap, x.NoiDung, x.LyDoTamUng, x.So, x.SoPhieu, x.MaDuAn, x.TenDuAn, x.SoTien, x.SoChungTu].join(" ")); return t.every(function (m) { return s.indexOf(m) >= 0; }); });
    }
    function qr(x) { return x.DuAnId && w.SBChamNhanh && typeof SBChamNhanh.qrNho === "function" ? SBChamNhanh.qrNho(x.DuAnId) : ""; }
    function duAn(x) { return x.MaDuAn ? "<div class='tuth-da'><span title='" + enc(x.TenDuAn) + "'>" + enc(x.MaDuAn) + "</span>" + qr(x) + "</div>" : ""; }

    // ---------- vẽ ----------
    function ve() {
        var n = demDuyet(), no = conNo().length, tab = [["toi", "Của tôi", ""]];
        if (n || st.muc === "duyet") tab.push(["duyet", "Chờ tôi duyệt", "<em class='" + (n ? "can" : "") + "'>" + n + "</em>"]);
        if (coThu()) tab.push(["thu", "Cần thu hồi", "<em>" + no + "</em>"]);
        $g.find(".dnc-tab").html(tab.map(function (t) { return "<button type='button' role='tab' data-muc='" + t[0] + "' aria-selected='" + (st.muc === t[0]) + "'>" + t[1] + t[2] + "</button>"; }).join(""));
        var goc = st.muc === "thu" ? conNo() : st.ds.filter(function (x) { return x.CuaToi && Number(x.ConLai) > 0; }), qua = goc.filter(function (x) { return x.QuaHan > 0; });
        function the(ten, so, phu, lop, loc) { return "<button type='button'" + (loc != null ? " data-qua='" + loc + "' aria-pressed='" + (loc === 1 && st.qua) + "'" : " disabled") + " class='" + (lop || "") + "'><span>" + ten + "</span><b>" + so + "</b><small>" + phu + "</small></button>"; }
        var nguoi = {}; goc.forEach(function (x) { nguoi[x.Nguoi] = 1; });
        var cho = cuaToi().filter(function (x) { return x.Phieu && x.Mo; });
        $g.find(".dnc-the").prop("hidden", st.muc === "duyet").html(
            the("Chưa quyết toán", tien(cong(goc, "ConLai")), goc.length + " khoản", "", 0) +
            the("Quá hạn", tien(cong(qua, "ConLai")), qua.length + " khoản", qua.length ? "loi" : "", 1) +
            (st.muc === "thu" ? the("Đang giữ tiền", Object.keys(nguoi).length + " người", "hạn quyết toán " + (st.cau.SoNgay || 30) + " ngày") : the("Đang xin", tien(cong(cho, "SoTien")), cho.length + " phiếu chưa chi")));
        $g.find(".dnc-loc").prop("hidden", st.muc === "toi" && cuaToi().length < 8);
        $g.find("[data-xuat],[data-in]").prop("hidden", st.muc === "duyet" || !(st.muc === "thu" ? conNo() : cuaToi()).length);
        $g.find(".dnc-bao").prop("hidden", !st.loi).html(st.loi ? "<span>Chưa tải đủ. " + enc(st.loi) + "</span><button type='button' class='btn btn-light border' data-lai>Tải lại</button>" : "");
        (st.muc === "duyet" ? veDuyet : st.muc === "thu" ? veThu : veToi)();
    }
    function rong(chu, ic, n) { $g.find(".dnc-ds").html("<div class='dnc-rong'><i class='far " + (ic || "fa-folder-open") + "' aria-hidden='true'></i><span>" + chu + "</span>" + (n || "") + "</div>"); }
    function hanHtml(x) {
        if (!(Number(x.ConLai) > 0)) return "<span class='tuth-xong'><i class='fas fa-check-circle' aria-hidden='true'></i>Đã quyết toán</span>";
        var d = Number(x.QuaHan);
        return "<span class='" + (d > 0 ? "tuth-qua" : d >= -3 ? "tuth-sap" : "") + "'>" + (d > 0 ? "Quá hạn " + d + " ngày" : d === 0 ? "Đến hạn hôm nay" : "Còn " + -d + " ngày") + "</span><small>Hạn " + ngay(x.Han) + (x.GiaHanCho ? ", đang xin gia hạn" : "") + "</small>";
    }
    function conHtml(x) {
        var t = Number(x.SoTien) || 0, c = Number(x.ConLai) || 0, pt = t ? Math.round((t - c) / t * 100) : 100;
        return "<b>" + tien(c) + "</b><div class='tuth-tl' role='img' aria-label='Đã quyết toán " + pt + " phần trăm'><i style='width:" + pt + "%'></i></div>" +
            (Number(x.Cho) > 0 ? "<small>Chờ xác nhận " + tien(x.Cho) + "</small>" : x.TTId && !x.TTDuyet ? "<small>Có phiếu hoàn ứng chờ duyệt</small>" : "");
    }
    function dong(x, coNguoi) {
        var p = x.Phieu, c = p && T.dongChu(p, "TU"), n = "";
        if (p) { if (/^(NHAP|TRALAI)$/.test(p.Buoc)) n = nut("sua", "fa-pen", p.Buoc === "NHAP" ? "Sửa, gửi" : "Sửa, gửi lại"); }
        else if (Number(x.ConLai) > Number(x.Cho) && x.CuaToi && !(x.TTId && !x.TTDuyet)) n = (x.TTDuyet ? "" : nut("hd", "fa-file-invoice", "Gửi hoá đơn")) + nut("nop", "fa-money-bill-wave", "Nộp lại");
        // 16/12: người chi tiền (kế toán / CEO) ghi thu hồi ngay trên dòng ở «Cần thu hồi», không phải mở chi tiết mới thấy nút
        else if (Number(x.ConLai) > Number(x.Cho) && !x.CuaToi && st.cau.LaNguoiChi && !(x.TTId && !x.TTDuyet)) n = (x.TTDuyet ? "" : nut("hd", "fa-file-invoice", "Ghi hoá đơn")) + nut("nop", "fa-money-bill-wave", "Ghi tiền nộp");
        return "<tr data-id='" + enc(x.Id) + "'" + (p ? " data-phieu='1'" : "") + " tabindex='0'><td class='dnc-nd'><b>" + enc(x.NoiDung || "Chưa ghi nội dung") + "</b><small>" + (p ? "Xin ngày " : "Nhận ngày ") + ngay(x.NgayChi) + (coNguoi ? " · " + enc(x.TenNguoi) : "") + "</small></td>" +
            "<td class='dnc-da'>" + duAn(x) + "</td><td class='so' data-nhan='Tạm ứng'>" + tien(x.SoTien) + "</td>" +
            (p ? "<td class='dnc-tt' colspan='2'><div class='tcd-chu " + c.lop + "'>" + c.html + "</div></td>" : "<td class='so' data-nhan='Còn phải quyết toán'>" + conHtml(x) + "</td><td class='tuth-han'>" + hanHtml(x) + "</td>") +
            "<td class='dnc-nut'><span>" + n + "</span></td></tr>";
    }
    var DAU = "<thead><tr><th>Nội dung</th><th>Dự án</th><th class='so'>Tạm ứng</th><th class='so'>Còn phải quyết toán</th><th>Hạn</th><th></th></tr></thead>";
    function veToi() {
        var ds = loc(cuaToi()); if (st.qua) ds = ds.filter(function (x) { return x.QuaHan > 0; });
        if (!ds.length) return rong(st.loi ? enc(st.loi) : st.tim || st.qua ? "Không có khoản nào khớp." : "Bạn chưa có khoản tạm ứng nào. Cần tiền trước khi làm thì bấm «Xin tạm ứng».", st.loi ? "fa-exclamation-triangle" : "", st.qua ? "<button type='button' class='btn btn-light border' data-boloc>Bỏ lọc</button>" : "");
        $g.find(".dnc-ds").html("<table class='dnc-bang'>" + DAU + "<tbody>" + ds.map(function (x) { return dong(x); }).join("") + "</tbody></table>");
    }
    function veDuyet() {
        var h = "", tu = loc(choDuyet(st.tu)), tt = loc(choDuyet(st.tt)), chi = loc(choChi()), xn = loc(st.xn), gh = loc(st.gh);
        function khoi(ten, ds, f) { if (ds.length) h += "<h2 class='tuth-kh'>" + ten + " <em>" + ds.length + "</em></h2><ul class='tuth-viec'>" + ds.map(f).join("") + "</ul>"; }
        function viec(x, loai, tren, duoi, so, n) { return "<li data-id='" + enc(x.Id) + "' data-k='" + loai + "'><div class='tuth-v1'><b>" + tren + "</b><small>" + duoi + "</small></div><div class='tuth-vs'>" + so + "</div><div class='tuth-vn'>" + n + "</div></li>"; }
        function phieu(loai) { return function (x) { return viec(x, loai, enc(x.TenNguoiLap || x.NguoiLap) + ": " + enc(x.NoiDung || x.LyDoTamUng || "Chưa ghi nội dung"), ngay(x.NgayPhieu || x.NgayTao) + (x.MaDuAn ? " · " + enc(x.MaDuAn) + " " + qr(x) : ""), "<b>" + tien(soTien(x)) + "</b>", nut("xemduyet", "fa-check", "Xem và duyệt", "btn-light border tcd-ok")); }; }
        khoi("Xin tạm ứng", tu, phieu("TU"));
        khoi("Hoá đơn và tiền nộp lại", xn, function (x) {
            return viec(x, "XN", enc(x.TenNguoi) + (x.Kieu === "HD" ? " gửi hoá đơn" : " nộp lại tiền") + (x.NoiDung ? ": " + enc(x.NoiDung) : ""), [x.Kieu === "NOP" ? HT[x.HinhThuc] : "", ngay(x.Ngay), x.SoChungTu ? "số " + enc(x.SoChungTu) : "", "cho khoản " + enc(x.LyDoTamUng)].filter(Boolean).join(" · "),
                "<b>" + tien(x.SoTien) + "</b><small>trên " + tien(x.ConLai) + " còn phải thu</small>", tepNut(x) + nut("nhan", "fa-check", "Xác nhận", "btn-light border tcd-ok") + nut("khong", "fa-times", "Không nhận"));
        });
        khoi("Xin gia hạn", gh, function (x) {
            return viec(x, "GH", enc(x.TenNguoi) + " xin lùi hạn đến " + ngay(x.HanMoi), "Hạn cũ " + ngay(x.HanCu) + ". " + enc(x.LyDo) + ". Khoản " + enc(x.LyDoTamUng), "<b>" + tien(x.ConLai) + "</b>", nut("ghco", "fa-check", "Đồng ý", "btn-light border tcd-ok") + nut("ghkhong", "fa-times", "Không"));
        });
        khoi("Phiếu hoàn ứng", tt, phieu("TT"));
        khoi("Đã duyệt, chờ chi tiền", chi, function (x) { return viec(x, "CHI", enc(x.TenNguoiLap || x.NguoiLap) + ": " + enc(x.NoiDung || ""), ngay(x.NgayPhieu || x.NgayTao) + (x.MaDuAn ? " · " + enc(x.MaDuAn) + " " + qr(x) : ""), "<b>" + tien(soTien(x)) + "</b>", nut("dachi", "fa-money-bill-wave", "Đã chi tiền", "btn-light border tcd-ok")); });
        if (!h) return rong(st.tim ? "Không có việc nào khớp." : "Không có việc nào chờ bạn.", "fa-check-circle");
        $g.find(".dnc-ds").html(h);
    }
    function nhomNguoi() {
        var m = {}, ra = [];
        loc(conNo()).forEach(function (x) { if (st.qua && !(x.QuaHan > 0)) return; if (!m[x.Nguoi]) ra.push(m[x.Nguoi] = { Nguoi: x.Nguoi, Ten: x.TenNguoi, ds: [], nhac: false }); m[x.Nguoi].ds.push(x); m[x.Nguoi].nhac = m[x.Nguoi].nhac || x.DuocNhac; });
        ra.forEach(function (n) { n.Con = cong(n.ds, "ConLai"); n.Qua = Math.max.apply(null, n.ds.map(function (x) { return Number(x.QuaHan); })); n.TienQua = cong(n.ds.filter(function (x) { return x.QuaHan > 0; }), "ConLai"); });
        return ra.sort(function (a, b) { return b.TienQua - a.TienQua || b.Con - a.Con; });
    }
    function veThu() {
        var ds = nhomNguoi();
        if (!ds.length) return rong(st.tim || st.qua ? "Không có khoản nào khớp." : "Không ai còn giữ tạm ứng chưa quyết toán.", "fa-check-circle", st.qua ? "<button type='button' class='btn btn-light border' data-boloc>Bỏ lọc</button>" : "");
        $g.find(".dnc-ds").html((st.cau.LaNguoiChi ? "<p class='tuth-goiy'><i class='fas fa-info-circle' aria-hidden='true'></i>Bấm «Thu hồi» ở người cần thu, rồi «Ghi hoá đơn» hoặc «Ghi tiền nộp» ở từng khoản. Bạn ghi thì số được xác nhận luôn.</p>"
            : "<p class='tuth-goiy'><i class='fas fa-info-circle' aria-hidden='true'></i>Bạn xem và nhắc được. Ghi nhận hoá đơn hay tiền nộp lại do kế toán / người chi tiền làm; người nhận tạm ứng tự gửi ở mục «Của tôi».</p>") +
            "<table class='dnc-bang tuth-ng'><thead><tr><th>Người nhận</th><th class='so'>Số khoản</th><th class='so'>Đang giữ</th><th>Quá hạn</th><th></th></tr></thead><tbody>" + ds.map(function (n) {
            var mo = !!st.mo[n.Nguoi];
            return "<tr class='tuth-n' data-n='" + enc(n.Nguoi) + "' tabindex='0' aria-expanded='" + mo + "'><td class='dnc-nd'><b><i class='fas fa-chevron-" + (mo ? "down" : "right") + "' aria-hidden='true'></i>" + enc(n.Ten) + "</b></td><td class='so' data-nhan='Số khoản'>" + n.ds.length + "</td><td class='so' data-nhan='Đang giữ'><b>" + tien(n.Con) + "</b></td><td class='tuth-han'>" +
                (n.Qua > 0 ? "<span class='tuth-qua'>" + tien(n.TienQua) + "</span><small>lâu nhất " + n.Qua + " ngày</small>" : "<span>Chưa quá hạn</span>") + "</td><td class='dnc-nut'><span>" + (st.cau.LaNguoiChi ? nut("mo", "fa-hand-holding-usd", mo ? "Thu gọn" : "Thu hồi", mo ? "btn-light border" : "btn-light border tcd-ok") : "") + (n.nhac ? nut("nhac", "fa-bell", "Nhắc") : "") + "</span></td></tr>" +
                (mo ? "<tr class='tuth-ct'><td colspan='5'><table class='dnc-bang'>" + DAU + "<tbody>" + n.ds.map(function (x) { return dong(x); }).join("") + "</tbody></table></td></tr>" : "");
        }).join("") + "</tbody><tfoot><tr><td>Tổng cộng " + ds.length + " người</td><td class='so'>" + cong(ds.map(function (n) { return { a: n.ds.length }; }), "a") + "</td><td class='so'>" + tien(cong(ds, "Con")) + "</td><td>" + tien(cong(ds, "TienQua")) + "</td><td></td></tr></tfoot></table>");
    }

    // ---------- chi tiết một khoản ----------
    var HT = { CK: "Chuyển khoản", TM: "Tiền mặt", TL: "Đã trừ lương" }, TTH = { 0: "Chờ xác nhận", 1: "", 2: "Không nhận", 3: "Đã rút lại", 4: "Đã bỏ xác nhận" };
    function tepNut(r) { return "<button type='button' class='btn btn-light border' data-l='tep' title='Tệp đính kèm' aria-label='Tệp đính kèm, " + (r.SoTep || 0) + " tệp'><i class='fas fa-paperclip' aria-hidden='true'></i><span>" + (r.SoTep ? r.SoTep + " tệp" : "Chưa có tệp") + "</span></button>"; }
    function tep(r) { if (w.SBKT) SBKT.dinhKem("TUTH", r.Id, r.Kieu === "HD" ? "Hoá đơn " + tien(r.SoTien) : "Biên lai " + tien(r.SoTien), function () { xong(); }, "/QuanLyTamUng/ThuHoiTepApi/"); }
    var $k = null, dangMo = "";
    function xong() { nap(true); if ($k && $.contains(document.documentElement, $k[0]) && dangMo) moChiTiet(dangMo); }
    function moChiTiet(id, form) {
        return api("chitiet", { Id: id }).then(function (b) {
            var x = b[0][0], ds = b[1] || [], gh = b[2] || [], ls = b[3] || [], duoc = Number(x.ConLai) - Number(x.Cho);
            if (dangMo !== id || !$k || !$.contains(document.documentElement, $k[0])) $k = T.moKhung("Khoản tạm ứng", "", "rong");
            dangMo = id;
            var h = "<div class='tuth-dau'><div><b>" + enc(x.NoiDung || "Chưa ghi nội dung") + "</b><small>" + enc(x.TenNguoi) + " · nhận ngày " + ngay(x.NgayChi) + (x.MaDuAn ? " · " + enc(x.MaDuAn) + " " + qr(x) : "") + "</small></div><div class='tuth-han'>" + hanHtml(x) + "</div></div>" +
                "<table class='tuth-so'><tbody><tr><td>Đã nhận tạm ứng<small>" + ngay(x.NgayChi) + "</small></td><td class='so'>" + tien(x.SoTien) + "</td><td></td></tr>";
            if (x.TTId && x.TTDuyet) h += "<tr><td>Phiếu hoàn ứng đã duyệt<small>" + (Number(x.TTThua) > 0 ? "Tiền thừa phải nộp lại " + tien(x.TTThua) : "Không có tiền thừa") + "</small></td><td class='so'>−" + tien(Number(x.SoTien) - Number(x.TTThua)) + "</td><td></td></tr>";
            ds.forEach(function (r) {
                var mo = r.TrangThai !== 1, n = tepNut(r);
                if (r.TrangThai === 0 && x.DuocXacNhan) n += nut("nhan", "fa-check", "Xác nhận", "btn-light border tcd-ok") + nut("khong", "fa-times", "Không nhận");
                else if (r.TrangThai === 0 && r.LaNguoiGui) n += nut("rut", "fa-undo-alt", "Rút lại");
                else if (r.TrangThai === 1 && x.DuocXacNhan) n += nut("huy", "fa-undo-alt", "Bỏ xác nhận");
                h += "<tr data-r='" + enc(r.Id) + "' class='" + (mo ? r.TrangThai === 0 ? "cho" : "bo" : "") + "'><td>" + (r.Kieu === "HD" ? "Hoá đơn" + (r.SoChungTu ? " " + enc(r.SoChungTu) : "") : "Nộp lại tiền, " + (HT[r.HinhThuc] || "").toLowerCase()) +
                    "<small>" + ngay(r.Ngay) + (r.NoiDung ? " · " + enc(r.NoiDung) : "") + (mo ? " · <b>" + TTH[r.TrangThai] + (r.LyDo ? ": " + enc(r.LyDo) : "") + "</b>" : "") + "</small></td><td class='so'>−" + tien(r.SoTien) + "</td><td class='tuth-nut'><span>" + n + "</span></td></tr>";
            });
            h += "</tbody><tfoot><tr><td>Còn phải thu</td><td class='so'>" + tien(x.ConLai) + "</td><td></td></tr></tfoot></table>";
            gh.forEach(function (r) {
                h += "<div class='tuth-gh' data-g='" + enc(r.Id) + "'><span>" + (r.TrangThai === 1 ? "Đã gia hạn đến " : r.TrangThai === 0 ? "Xin gia hạn đến " : r.TrangThai === 2 ? "Không đồng ý gia hạn đến " : "Đã rút đề nghị gia hạn đến ") + "<b>" + ngay(r.HanMoi) + "</b>. " + enc(r.LyDo) + (r.LyDoXuLy ? " (" + enc(r.LyDoXuLy) + ")" : "") + "</span>" +
                    (r.TrangThai === 0 ? "<span class='tuth-cum'>" + (x.DuocDuyetHan ? nut("ghco", "fa-check", "Đồng ý", "btn-light border tcd-ok") + nut("ghkhong", "fa-times", "Không") : "") + (kd(r.NguoiGui) === kd(CH.toi) ? nut("ghrut", "fa-undo-alt", "Rút lại") : "") + "</span>" : "") + "</div>";
            });
            if (x.TTId && !x.TTDuyet) h += "<div class='tcd-cb'><i class='fas fa-info-circle' aria-hidden='true'></i><span>Khoản này có phiếu hoàn ứng chờ duyệt. Duyệt xong phiếu đó thì ghi tiếp ở đây.</span><button type='button' class='btn btn-light border' data-l='xemtt'>Xem phiếu</button></div>";
            h += "<div class='tuth-form' hidden></div><details class='tuth-ls'><summary>Nhật ký (" + ls.length + ")</summary><ul>" + ls.map(function (r) { return "<li><b>" + enc(r.Viec) + (r.SoTien ? " " + tien(r.SoTien) : "") + "</b> " + enc(r.Nguoi) + ", " + ngay(r.Ngay, true) + (r.GhiChu ? "<small>" + enc(r.GhiChu) + "</small>" : "") + "</li>"; }).join("") + "</ul></details>" +
                "<div class='tcd-khung-chan'>" + nut("phieu", "fa-eye", "Xem phiếu gốc") + nut("inqt", "fa-print", "In quyết toán") + (x.DuocGiaHan ? nut("giahan", "fa-calendar-plus", x.CuaToi ? "Xin gia hạn" : "Gia hạn") : "") + (x.DuocGhi ? nut("nop", "fa-money-bill-wave", x.CuaToi ? "Nộp lại tiền" : "Ghi nhận tiền nộp") + (x.TTDuyet ? "" : nut("hd", "fa-file-invoice", x.CuaToi ? "Quyết toán hoá đơn" : "Ghi nhận hoá đơn", "btn-primary")) : "") + "</div>";
            $k.find(".tcd-khung-than").html(h);
            $k.off(".tuth").on("click.tuth", "[data-l]", function () {
                var l = $(this).attr("data-l"), rid = $(this).closest("[data-r]").attr("data-r"), gid = $(this).closest("[data-g]").attr("data-g"), r = ds.filter(function (y) { return y.Id === rid; })[0];
                if (l === "inqt") w.SBTcIn.quyetToan(x, ds);
                else if (l === "phieu") w.showModal("/QuanLyTamUng/ShowViewPopup?id=" + x.Id, "lg");
                else if (l === "xemtt") w.showModal("/QuanLyThanhToanTamUng/ShowViewPopup?id=" + x.TTId, "lg");
                else if (l === "hd" || l === "nop" || l === "giahan") veForm(l, x, duoc);
                else if (gid) ghXuLy(l, gid);
                else if (r) xuLy(l, r);
            });
            if (form) veForm(form, x, duoc);
        }, function (m) { T.bao(false, m); });
    }
    // máy nhập số: giữ dấu chấm hàng nghìn
    function docSo($i) { return Number(String($i.val()).replace(/[^\d]/g, "")) || 0; }
    function veForm(l, x, duoc) {
        var $f = $k.find(".tuth-form"), hom = new Date(), f = "", gui = "Gửi kế toán";
        function o(nhan, inp, lop) { return "<label class='" + (lop || "") + "'><span>" + nhan + "</span>" + inp + "</label>"; }
        var oTien = o("Số tiền", "<input name='tien' inputmode='numeric' autocomplete='off' value='" + so0(duoc) + "' />"), oTep = o(l === "hd" ? "Ảnh hoặc tệp hoá đơn" : "Biên lai (nếu có)", "<input type='file' name='tep' multiple accept='image/*,.pdf,.xml,.doc,.docx,.xls,.xlsx' />", "rong");
        if (l === "giahan") {
            var md = them(x.QuaHan > 0 ? hom : new Date(x.Han), 15);
            f = o("Hạn mới", "<input type='date' name='ngay' value='" + iso(md) + "' min='" + iso(them(hom, 1)) + "' max='" + iso(them(hom, 180)) + "' />") + o("Lý do", "<input name='nd' maxlength='500' autocomplete='off' />", "rong");
            gui = x.CuaToi && !st.cau.LaCeo ? "Gửi đề nghị" : "Gia hạn";
        } else {
            if (!x.CuaToi) gui = "Ghi nhận";
            f = (l === "nop" ? o("Hình thức", "<select name='ht'><option value='CK'>Chuyển khoản</option><option value='TM'>Tiền mặt</option>" + (x.LaNguoiChi ? "<option value='TL'>Đã trừ lương</option>" : "") + "</select>") : "") + oTien +
                o(l === "hd" ? "Ngày hoá đơn" : "Ngày nộp", "<input type='date' name='ngay' value='" + iso(hom) + "' max='" + iso(hom) + "' />") + o(l === "hd" ? "Số hoá đơn (nếu có)" : "Mã giao dịch (nếu có)", "<input name='so' maxlength='100' autocomplete='off' />") +
                o(l === "hd" ? "Nội dung chi" : "Ghi chú", "<input name='nd' maxlength='500' autocomplete='off' />", "rong") + oTep;
        }
        $f.prop("hidden", false).html("<h3>" + ({ hd: "Quyết toán hoá đơn", nop: "Nộp lại tiền chưa dùng", giahan: "Xin gia hạn" })[l] + "</h3><form novalidate>" + f + "<p class='tuth-vuot' hidden></p><div class='tuth-cum'><button type='button' class='btn btn-light border' data-dong>Huỷ</button><button type='submit' class='btn btn-primary'><span>" + gui + "</span></button></div></form>");
        $k.find(".tcd-khung-chan").prop("hidden", true);
        var $t = $f.find("[name=tien]"), $v = $f.find(".tuth-vuot");
        function xemVuot() {
            var v = docSo($t) - duoc;
            $v.prop("hidden", !(v > 0)).html(v > 0 ? l === "hd" ? "Hoá đơn vượt số còn lại <b>" + tien(v) + "</b>. Khoản này ghi " + tien(duoc) + ", phần vượt lập đề nghị thanh toán để công ty trả thêm." : "Chỉ còn phải nộp " + tien(duoc) + "." : "");
        }
        $t.on("input", function () { var n = docSo($t); $t.val(n ? so0(n) : ""); xemVuot(); });
        $f.off("click.f").on("click.f", "[data-dong]", function () { $f.prop("hidden", true).empty(); $k.find(".tcd-khung-chan").prop("hidden", false); });
        $f.find("form").on("submit", function (e) {
            e.preventDefault();
            var $n = $f.find("[type=submit]"), nd = $.trim($f.find("[name=nd]").val()), ng = $f.find("[name=ngay]").val(), tep = l === "giahan" ? [] : Array.prototype.slice.call($f.find("[name=tep]")[0].files || []), t = docSo($t), vuot = l === "hd" ? Math.max(t - duoc, 0) : 0;
            function loi(m, ten) { T.bao(false, m); $f.find("[name=" + ten + "]").trigger("focus"); }
            if (l === "giahan") { if (!ng) return loi("Chọn hạn mới.", "ngay"); if (!nd) return loi("Nhập lý do.", "nd"); }
            else {
                if (!t) return loi("Nhập số tiền.", "tien");
                if (l === "nop" && t > duoc) return loi("Chỉ còn phải nộp " + tien(duoc) + ".", "tien");
                if (!ng) return loi("Chọn ngày.", "ngay");
                if (l === "hd" && !nd) return loi("Ghi nội dung chi.", "nd");
                if (l === "hd" && x.CuaToi && !tep.length) return loi("Đính kèm ảnh hoặc tệp hoá đơn.", "tep");
                if (tep.some(function (a) { return a.size > 20 * 1048576; })) return loi("Mỗi tệp tối đa 20 MB.", "tep");
            }
            $n.prop("disabled", true);
            (l === "giahan" ? api("giahan", { TamUngId: x.Id, HanMoi: ng, LyDo: nd })
                : api("gui", { TamUngId: x.Id, Kieu: l === "hd" ? "HD" : "NOP", HinhThuc: $f.find("[name=ht]").val() || null, SoTien: t - vuot, Ngay: ng, SoChungTu: $.trim($f.find("[name=so]").val()), NoiDung: nd + (vuot ? " (hoá đơn " + tien(t) + ", vượt " + tien(vuot) + ")" : "") }))
                .then(function (b) {
                    return taiTep(b[0][0].Id, tep).then(function (hong) {
                        T.bao(true, l === "giahan" ? (gui === "Gia hạn" ? "Đã gia hạn." : "Đã gửi đề nghị gia hạn.") : gui === "Ghi nhận" ? "Đã ghi nhận " + tien(t - vuot) + "." : "Đã gửi, chờ kế toán xác nhận.");
                        if (hong.length) T.bao(false, "Chưa tải được tệp: " + hong.join(", ") + ". Bấm nút tệp ở dòng vừa gửi để thêm lại.");
                        xong();
                        if (vuot && CH.dnThem) T.hoiCo("Còn " + tien(vuot) + " chi vượt", "Lập đề nghị thanh toán để công ty trả thêm phần này?", "Lập đề nghị").then(function () { location.href = "/QuanLyDeNghiThanhToan/Lap?" + (x.DuAnId ? "duAn=" + x.DuAnId + "&" : "") + VE; });
                    });
                }, function (m) { $n.prop("disabled", false); T.bao(false, m); });
        });
        $f[0].scrollIntoView({ block: "nearest" });
        $f.find(l === "giahan" ? "[name=nd]" : "[name=tien]").trigger("focus").trigger("select");
    }
    function taiTep(id, ds) {
        var hong = [];
        return ds.reduce(function (p, f) {
            return p.then(function () {
                var d = $.Deferred(), r = new FileReader();
                r.onerror = function () { hong.push(f.name); d.resolve(); };
                r.onload = function () { goi("ThuHoiTepApi", "dinh-kem-luu", { RefId: id, TenFile: f.name, LoaiFile: f.type || "", NoiDungBase64: String(r.result).split(",")[1] || "" }).then(function () { d.resolve(); }, function () { hong.push(f.name); d.resolve(); }); };
                r.readAsDataURL(f);
                return d.promise();
            });
        }, $.Deferred().resolve().promise()).then(function () { return hong; });
    }

    // ---------- thao tác ----------
    function chay(p, chu) { return p.then(function () { T.bao(true, chu); xong(); }, function (m) { if (m) { T.bao(false, m); nap(true); } }); }
    function xuLy(l, r) {
        if (l === "tep") tep(r);
        else if (l === "nhan") T.hoiCo("Xác nhận " + tien(r.SoTien) + "?", r.Kieu === "HD" ? (r.SoTep ? "Hoá đơn hợp lệ thì số này trừ vào khoản tạm ứng." : "<b>Chưa có tệp hoá đơn kèm theo.</b> Vẫn xác nhận?") : "Chỉ bấm khi tiền đã về công ty.", "Xác nhận").then(function () { chay(api("xacnhan", { Ids: [r.Id] }), "Đã xác nhận " + tien(r.SoTien) + "."); });
        else if (l === "khong") T.hoiLyDo("Không nhận " + tien(r.SoTien), "Lý do, người gửi sẽ thấy để gửi lại", "Không nhận").then(function (m) { chay(api("tuchoi", { Id: r.Id, LyDo: m }), "Đã trả lại người gửi."); });
        else if (l === "huy") T.hoiLyDo("Bỏ xác nhận " + tien(r.SoTien), "Lý do, người nhận tạm ứng sẽ thấy", "Bỏ xác nhận").then(function (m) { chay(api("huy", { Id: r.Id, LyDo: m }), "Đã bỏ xác nhận."); });
        else if (l === "rut") T.hoiCo("Rút lại " + tien(r.SoTien) + "?", "Kế toán chưa xử lý nên rút lại được.", "Rút lại").then(function () { chay(api("rut", { Id: r.Id }), "Đã rút lại."); });
    }
    function ghXuLy(l, id) {
        if (l === "ghco") T.hoiCo("Đồng ý gia hạn?", "Hạn quyết toán đổi sang ngày mới.", "Đồng ý").then(function () { chay(api("giahan-xl", { Id: id, Duyet: true }), "Đã gia hạn."); });
        else if (l === "ghkhong") T.hoiLyDo("Không đồng ý gia hạn", "Lý do, người xin sẽ thấy", "Gửi").then(function (m) { chay(api("giahan-xl", { Id: id, Duyet: false, LyDo: m }), "Đã trả lời."); });
        else if (l === "ghrut") chay(api("giahan-rut", { Id: id }), "Đã rút đề nghị.");
    }
    function moDuyet(loai, x) { T.moDuyetNhanh(loai, x.Id, { tien: soTien(x), xem: function () { w.showModal("/" + (loai === "TU" ? "QuanLyTamUng" : "QuanLyThanhToanTamUng") + "/ShowViewPopup?id=" + x.Id, "lg"); } }); }
    function daChi(x) {
        T.hoiCo("Đã chi " + tien(soTien(x)) + "?", "Chỉ bấm khi tiền đã chi thật. Từ hôm nay tính hạn quyết toán " + (st.cau.SoNgay || 30) + " ngày.", "Đã chi tiền").then(function () { chay(T.api("TU", "dachi", { Ids: [x.Id] }), "Đã đánh dấu đã chi."); });
    }
    function quyDinh() {
        api("quydinh").then(function (b) {
            var d = b[0][0], kho = d.DuocSua ? "" : " disabled";
            function o(ten, k, dv) { return "<label><span>" + ten + "</span><span class='tuth-dv'><input type='number' name='" + k + "' value='" + d[k] + "' min='0' max='365'" + kho + " />" + dv + "</span></label>"; }
            var $q = T.moKhung("Quy định tạm ứng", "<form class='tuth-form' novalidate>" + o("Hạn quyết toán kể từ ngày nhận tiền", "SoNgay", "ngày") + o("Nhắc trước hạn", "NhacTruoc", "ngày") + o("Quá hạn thì nhắc lại mỗi", "NhacLai", "ngày") + o("Báo thêm trưởng phòng và CEO khi quá hạn từ", "LeoThang", "ngày") +
                "<label class='rong tuth-chk'><input type='checkbox' name='Bat'" + (d.Bat ? " checked" : "") + kho + " /><span>Tự động nhắc qua chuông</span></label>" +
                (d.DuocSua ? "<div class='tuth-cum'><button type='submit' class='btn btn-primary'><span>Lưu</span></button></div>" : "<p class='rong'>Chỉ CEO hoặc quản trị được đổi.</p>") + "</form>");
            dangMo = "";
            $q.find("form").on("submit", function (e) {
                e.preventDefault();
                var o2 = { Bat: $q.find("[name=Bat]").prop("checked") };
                ["SoNgay", "NhacTruoc", "NhacLai", "LeoThang"].forEach(function (k) { o2[k] = parseInt($q.find("[name=" + k + "]").val(), 10); });
                api("quydinh-luu", o2).then(function () { T.bao(true, "Đã lưu quy định."); $q.dong(); nap(true); }, function (m) { T.bao(false, m); });
            });
        }, function (m) { T.bao(false, m); });
    }
    // một bảng cho cả Excel và bản in: «Cần thu hồi» theo người, «Của tôi» gồm cả phiếu đang xin
    function xuat(inRa) {
        var C = function (t, k, r) { return { Ten: t, Kieu: k, Rong: r }; }, toi = st.muc !== "thu", ds = [];
        if (toi) { ds = loc(cuaToi()); if (st.qua) ds = ds.filter(function (x) { return x.QuaHan > 0; }); } else nhomNguoi().forEach(function (n) { ds = ds.concat(n.ds); });
        if (!ds.length) { T.bao(false, "Không có khoản nào trong danh sách."); return; }
        function tt(x) { return x.Phieu ? $("<i>").html(T.dongChu(x.Phieu, "TU").html).text() : Number(x.ConLai) > 0 ? Number(x.QuaHan) > 0 ? "Quá hạn " + x.QuaHan + " ngày" : "Chưa quyết toán" : "Đã quyết toán"; }
        // phiếu đang xin chưa phải tiền đã nhận: không cộng vào tổng tạm ứng
        var nhan = ds.filter(function (x) { return !x.Phieu; }), cot = [C("STT", "so", 55)].concat(toi ? [] : [C("Người nhận", "chu", 160)], [C("Nội dung", "chu", 280), C("Dự án", "chu", 125), C(toi ? "Ngày nhận / xin" : "Ngày nhận", "ngay", 95), C("Hạn", "ngay", 95)],
            toi ? [C("Tình trạng", "chu", 170)] : [C("Quá hạn (ngày)", "so", 75)], [C("Tạm ứng", "tien", 110), C("Đã có hoá đơn", "tien", 110), C("Đã nộp lại", "tien", 110), C("Còn phải thu", "tien", 110)]);
        if (toi) cot[cot.length - 1].Ten = "Còn phải quyết toán";
        // phần quyết toán qua phiếu hoàn ứng (cách cũ): thêm cột khi có, để cộng ngang khớp với số còn lại
        ds.forEach(function (x) { x.QuaHU = x.Phieu ? 0 : (Number(x.SoTien) || 0) - (Number(x.DaHD) || 0) - (Number(x.DaNop) || 0) - (Number(x.ConLai) || 0); });
        var coHU = ds.some(function (x) { return x.QuaHU > 0; }); if (coHU) cot.splice(cot.length - 1, 0, C("Phiếu hoàn ứng", "tien", 110));
        function so(x, f) { return x.Phieu ? null : Number(x[f]) || 0; }
        var dong = ds.map(function (x, i) { return { O: [i + 1].concat(toi ? [] : [x.TenNguoi], [x.NoiDung || "", x.MaDuAn || "", x.NgayChi, x.Han || null], toi ? [tt(x)] : [Math.max(0, Number(x.QuaHan))], [Number(x.SoTien), so(x, "DaHD"), so(x, "DaNop")], coHU ? [so(x, "QuaHU")] : [], [so(x, "ConLai")]) }; });
        dong.push({ Dam: true, O: [""].concat(toi ? ["TỔNG ĐÃ NHẬN"] : ["TỔNG CỘNG", ""], ["", "", "", ""], [cong(nhan, "SoTien"), cong(nhan, "DaHD"), cong(nhan, "DaNop")], coHU ? [cong(nhan, "QuaHU")] : [], [cong(nhan, "ConLai")]) });
        var trang = [{ Ten: toi ? "Tạm ứng của tôi" : "Tạm ứng cần thu hồi", Cot: cot, Dong: dong }], ky = "Ngày " + kendo.toString(new Date(), "dd/MM/yyyy") + (toi ? " · " + (nhan[0] && nhan[0].TenNguoi || CH.toi) : "");
        if (inRa) w.SBTcIn.bang(trang, ky); else w.sbXuatSo(trang, (toi ? "TamUngCuaToi_" : "TamUngCanThuHoi_") + kendo.toString(new Date(), "ddMMyyyy"), ky);
    }
    function tim(ds, id) { return ds.filter(function (x) { return String(x.Id) === String(id); })[0]; }

    var hen;
    $g.on("click", "[data-muc]", function () { st.muc = $(this).attr("data-muc"); st.qua = false; ve(); })
        .on("click", "[data-qua]", function () { st.qua = $(this).attr("data-qua") === "1" && !st.qua; ve(); })
        .on("input", ".dnc-tim input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { st.tim = v; ve(); }, 200); })
        .on("click", "[data-boloc]", function () { st.qua = false; st.tim = ""; $g.find(".dnc-tim input").val(""); ve(); })
        .on("click", "[data-lai]", function () { nap(); }).on("click", "[data-quydinh]", quyDinh).on("click", "[data-xuat]", function () { xuat(); }).on("click", "[data-in]", function () { xuat(true); })
        .on("click", ".tuth-viec [data-l]", function () {
            var $li = $(this).closest("li"), id = $li.attr("data-id"), k = $li.attr("data-k"), l = $(this).attr("data-l");
            if (k === "TU") moDuyet("TU", tim(st.tu, id)); else if (k === "TT") moDuyet("TT", tim(st.tt, id)); else if (k === "CHI") daChi(tim(st.tu, id));
            else if (k === "XN") xuLy(l, tim(st.xn, id)); else ghXuLy(l, id);
        })
        .on("click", "tr.tuth-n", function (e) {
            var n = $(this).attr("data-n");
            if ($(e.target).closest("[data-l='nhac']").length) { chay(api("nhac", { Nguoi: n }), "Đã nhắc."); return; }
            st.mo[n] = !st.mo[n]; veThu();
        })
        .on("click", "tr[data-id]", function (e) {
            if ($(e.target).closest("a,img,canvas,svg,.sbcn-qr").length) return;
            var id = $(this).attr("data-id"), l = $(e.target).closest("[data-l]").attr("data-l");
            if (l === "sua") location.href = "/QuanLyTamUng/Lap?id=" + id + "&" + VE;
            else if ($(this).attr("data-phieu")) w.showModal("/QuanLyTamUng/ShowViewPopup?id=" + id, "lg");
            else moChiTiet(id, l);
        })
        .on("keydown", "tr[tabindex]", function (e) { if (e.key === "Enter" && e.target === this) $(this).trigger("click"); });

    w.refreshGrid = w.refreshGridTamUng = w.refreshGridThanhToanTamUng = function () { nap(true); };   // hộp duyệt / popup phiếu xong việc gọi lại
    nap().then(function () { if (/^[0-9a-f-]{36}$/i.test(q.get("khoan") || "")) moChiTiet(q.get("khoan").toLowerCase()); });
})(window, window.jQuery);
