/* sb-banlamviec.js (03/12/2026; 04/12 thêm thẻ theo hình Drive nhóm 1 — xem tongHop) — BÀN LÀM VIỆC (mẫu Figma 22–24): 4 thẻ tổng hợp trên trang chủ (tab «Bàn làm việc», ?tab=ban).
   KHÔNG có API riêng: mỗi thẻ gọi API sẵn có của màn gốc nên dùng chung đúng quyền màn đó (không phát sinh quyền mới):
     1. Thu nhập của tôi   → /ChiPhiDuAn/LaiLoApi/tc-canhan   (Tài chính cá nhân — chỉ dữ liệu của chính mình)
     2. Thu nhập các phòng → /Luong/TncnApi/bl-chiphi        (quyền Xem «Lương»; không có quyền thì thẻ báo, không lộ số)
     3. Thu – chi theo quý → /ChiPhiDuAn/LaiLoApi/dh-tonghop   (Điều hành tài chính)
     4. Hồ sơ quyết toán   → /HoSoDuAn/QtApi/hsqt-ds           (quyền Xem «Hồ sơ dự án»)
   Màu theo theme-* (nhã: nền trắng, thanh màu chính nhạt). Mỗi thẻ có liên kết sang màn chi tiết. */
(function () {
    if (window.SBBanLamViec) return;
    function E(s) { return s == null ? "" : String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v) { v = +v; return isFinite(v) ? v : 0; }
    function tien(v) { return Math.round(so(v)).toLocaleString("vi-VN"); }
    function gon(v) { v = so(v); var a = Math.abs(v); return a >= 1e9 ? (v / 1e9).toFixed(a >= 1e10 ? 0 : 1).replace(".", ",") + " tỷ" : a >= 1e6 ? Math.round(v / 1e6).toLocaleString("vi-VN") + " tr" : tien(v); }
    // Gọi API, chấp nhận cả 2 dạng trả về của hệ thống: {Success, Result} và {IsSuccess, Data}
    function goi(url, body) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false }).then(function (r) {
            if (r && (r.Success === true || r.IsSuccess === true)) return r.Result !== undefined ? r.Result : r.Data;
            return $.Deferred().reject((r && r.Message) || "Không có quyền hoặc chưa có dữ liệu.").promise();
        }, function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : "Mất kết nối máy chủ.").promise(); });
    }
    function khung(id, icon, ten, lk, lkTen) {
        return "<section class='blv-the' id='" + id + "'><div class='blv-dau'><i class='fas " + icon + "' aria-hidden='true'></i><b>" + ten + "</b>" +
            "<a class='blv-lk' href='" + lk + "'>" + lkTen + " &rsaquo;</a></div><div class='blv-than'><div class='blv-cho'><i class='fas fa-circle-notch fa-spin'></i></div></div></section>";
    }
    function loi($el, m) { $el.addClass("is-loi").find(".blv-than").html("<div class='blv-rong'><i class='fas fa-lock' aria-hidden='true'></i> " + E(m) + "</div>"); }
    // Biểu đồ cột ngang gọn (mỗi dòng: nhãn · thanh · số)
    function cotNgang(ds, max) {
        max = max || Math.max.apply(null, [1].concat(ds.map(function (x) { return so(x.v); })));
        return "<div class='blv-cot'>" + ds.map(function (x) {
            return "<div class='blv-dong' title='" + E(x.t + ": " + tien(x.v)) + "'><span class='blv-nhan'>" + E(x.t) + "</span><span class='blv-ong'><i style='width:" + Math.max(1.5, so(x.v) / max * 100).toFixed(1) + "%'></i></span><b>" + gon(x.v) + "</b></div>";
        }).join("") + "</div>";
    }

    /* ===== 04/12/2026 — thẻ tổng hợp theo hình Drive nhóm 1 (TỔNG HỢP CHI NĂM · TH CÔNG VIỆC · GIẢI NGÂN · THU THEO QUÝ · DỰ ÁN/CÔNG VIỆC ĐANG THỰC HIỆN · LỊCH THÁNG + LỊCH CÔNG TÁC)
       Một API chỉ đọc: /ThongKeBaoCaoCongViecCaNhan/BcMauApi/ban-th → sp_HT_BanLamViec_TongHop (DOCUMENTS/HeThong/banlamviec_tonghop_04-12.sql).
       Số liệu tài chính toàn công ty máy chủ chỉ trả cho quản trị → người khác không thấy 3 thẻ đó (không lộ số). ===== */
    var LA_MA = ["", "I", "II", "III", "IV"];
    function pt(a, b) { a = so(a); b = so(b); return b > 0 ? Math.round(a / b * 100) : null; }
    function ngay(d) { if (!d) return ""; var x = String(d).slice(0, 10).split("-"); return x.length === 3 ? x[2] + "/" + x[1] + "/" + x[0] : String(d); }
    function goiTh(nam, thang) { return goi("/ThongKeBaoCaoCongViecCaNhan/BcMauApi/ban-th", { Json: JSON.stringify({ Nam: nam, Thang: thang || null }) }).then(function (r) { return (r && r.B) || []; }); }
    // dòng tiến độ: nhãn · % · thanh (kiểu «QUÝ I: 10/200 tỷ … 5%»)
    function dongPt(nhan, phai, p, cls) {
        return "<div class='blv-pt" + (cls ? " " + cls : "") + "'><div><span>" + nhan + "</span><b>" + (p == null ? "—" : p + "%") + "</b></div>" +
            "<span class='blv-ong'><i style='width:" + Math.min(100, Math.max(p ? 1.5 : 0, p || 0)) + "%'></i></span>" + (phai ? "<small>" + phai + "</small>" : "") + "</div>";
    }
    function theTh(id, icon, ten, lk, lkTen, than) {
        return "<section class='blv-the' id='" + id + "'><div class='blv-dau'><i class='fas " + icon + "' aria-hidden='true'></i><b>" + ten + "</b>" +
            (lk ? "<a class='blv-lk' href='" + lk + "'>" + lkTen + " &rsaquo;</a>" : "") + "</div><div class='blv-than'>" + than + "</div></section>";
    }
    function theViec(v, ds) {
        v = v || {}; var tong = so(v.Tong);
        var gio = so(v.GioTuan), chuan = v.GioChuan == null ? null : so(v.GioChuan);
        var dau = "<div class='blv-gio'><span>Giờ công tuần này</span><b>" + (Math.round(gio * 10) / 10).toLocaleString("vi-VN") + "h" + (chuan ? "<small>/" + chuan + "h</small>" : "") + "</b></div>" +
            (chuan ? "<span class='blv-ong'><i style='width:" + Math.min(100, gio / chuan * 100).toFixed(1) + "%'></i></span>" : "");
        var dem = dongPt("Đang thực hiện: <b>" + so(v.DangLam) + "</b>/" + tong, "", pt(v.DangLam, tong)) +
            dongPt("Đã hoàn thành (30 ngày): <b>" + so(v.Xong) + "</b>/" + tong, "", pt(v.Xong, tong), "is-xong") +
            dongPt("Trễ hạn: <b class='is-tre'>" + so(v.Tre) + "</b>/" + tong, "", pt(v.Tre, tong), "is-tre");
        var sap = "<div class='blv-sap'><span>Việc sắp tới hạn</span><b>" + (v.SapHan ? ngay(v.SapHan) : "—") + "</b></div>";
        var list = (ds || []).length ? "<ul class='blv-ds blv-ds-so'>" + ds.map(function (x, i) {
            return "<li><em>" + ("0" + (i + 1)).slice(-2) + "</em><a href='/QuanLyCongViec/Index?module=phanViec&moViec=" + E(x.Id) + "' title='" + E(x.TenCongViec) + "'>" + E(x.TenCongViec) + "</a>" +
                (so(x.SoViecCon) ? "<span title='Việc con'><i class='fas fa-sitemap'></i> " + so(x.SoViecCon) + "</span>" : "") +
                "<span class='" + (x.Tre ? "is-tre" : "") + "'>" + (x.Han ? ngay(x.Han) : "chưa hạn") + "</span></li>";
        }).join("") + "</ul>" : "<div class='blv-rong'>Không có việc đang mở của bạn.</div>";
        return theTh("blvViec", "fa-tasks", "Dự án đang thực hiện: " + so(v.SoDuAn), "/XuLyCongViec/Index", "Việc của tôi", dau + dem + sap) +
            theTh("blvViecDs", "fa-list-ol", "Công việc đang thực hiện: " + (ds || []).length, "/XuLyCongViec/Index", "Xử lý", list);
    }
    function theQuyViec(q) {
        var than = (q || []).map(function (x) {
            return dongPt("Quý " + LA_MA[x.Quy], so(x.Xong) + "/" + so(x.Tong) + " việc hoàn thành" + (so(x.Tre) ? " · <span class='is-tre'>" + so(x.Tre) + " trễ</span>" : ""), pt(x.Xong, x.Tong), "q" + x.Quy);
        }).join("");
        return theTh("blvQuyViec", "fa-clipboard-check", "Tổng hợp công việc theo quý", "/ThongKeBaoCaoCongViecCaNhan/Index?tab=dienbien", "Diễn biến", than);
    }
    function theChi(c, h) {
        if (!c || !c.length) return "";
        var tong = c.reduce(function (s, x) { return s + so(x.SoTien); }, 0), kh = so(c[0].KeHoach);
        var cot = "<div class='blv-dung'>" + c.map(function (x, i) {
            var p = pt(x.SoTien, tong) || 0;
            return "<div title='" + E(x.Ten + ": " + tien(x.SoTien)) + "'><small>" + E(x.Ten) + "</small><span class='blv-dung-o'><i class='d" + (i + 1) + "' style='height:" + Math.max(p ? 3 : 0, p) + "%'></i><b>" + p + "%</b></span><em>" + gon(x.SoTien) + "</em></div>";
        }).join("") + "</div>";
        return theTh("blvChi", "fa-coins", "Tổng hợp chi năm " + h.Nam, "/QuanLyChi/Index?xem=doichieu", "Đối chiếu chi phí", cot +
            "<div class='blv-tong'>" + (kh ? "<b class='is-chinh'>" + pt(tong, kh) + "%</b> so với kế hoạch chi phí đã lập · " : "") + "Tổng chi đến " + ngay(h.DenNgayChi) + ": <b>" + gon(tong) + "</b>" + (kh ? " / " + gon(kh) : "") + "</div>" +
            "<div class='blv-ghi'>Tỷ lệ cột = phần của khoản mục trong tổng chi. Nhân công = lương phân bổ theo giờ công + tiền công thời vụ; Quản lý = công tác + chi định kỳ.</div>");
    }
    function theThu(t, h) {
        if (!t || !t.length) return "";
        var kh = 0, tt = 0; t.forEach(function (x) { kh += so(x.KeHoach); tt += so(x.ThucThu); });
        var than = t.map(function (x) { return dongPt("Quý " + LA_MA[x.Quy], gon(x.ThucThu) + " / " + gon(x.KeHoach), pt(x.ThucThu, x.KeHoach), "q" + x.Quy); }).join("") +
            "<div class='blv-tong'>Thực thu năm: <b>" + gon(tt) + "</b> / kế hoạch thu theo đợt thanh toán: <b>" + gon(kh) + "</b></div>";
        return theTh("blvThu", "fa-hand-holding-usd", "Tổng hợp thu năm " + h.Nam, "/DashBoardTaiChinh#dieu-hanh", "Điều hành", than);
    }
    function theGiaiNgan(g, h) {
        if (!g || !g.length) return "";
        var kh = so(g[0].KeHoachVon), tong = g.reduce(function (s, x) { return s + so(x.GiaiNgan); }, 0);
        var than = kh || tong ? g.map(function (x) { return dongPt("Quý " + LA_MA[x.Quy] + ": " + gon(x.GiaiNgan) + (kh ? "/" + gon(kh) : ""), "", pt(x.GiaiNgan, kh), "q" + x.Quy); }).join("") +
            "<div class='blv-tong'>Đã giải ngân: <b>" + gon(tong) + "</b>" + (kh ? " / kế hoạch vốn " + gon(kh) + " (" + pt(tong, kh) + "%)" : "") + "</div>"
            : "<div class='blv-rong'>Chưa có kế hoạch vốn / giải ngân năm " + h.Nam + ". Nhập ở QLDA 360 › Kế hoạch vốn – Giải ngân.</div>";
        return theTh("blvGiaiNgan", "fa-university", "Tổng hợp giải ngân dự án năm " + h.Nam, "/QuanLyDuAn/Index", "Danh sách dự án", than);
    }
    /* --- mẫu «Managerin» (04/12): ô số · việc theo trạng thái (vòng) · nghỉ hôm nay · khách hàng thanh toán --- */
    function oSo(k, qt) {
        k = k || {};
        var o = [["fa-project-diagram", "Dự án đang thực hiện", k.SoDuAn, "/QuanLyDuAn/Index"], ["fa-handshake", "Khách hàng", k.SoKhachHang, "/ChuDauTu/Index"],
                 ["fa-tasks", qt ? "Công việc đang mở" : "Việc của tôi đang mở", k.SoViecMo, "/XuLyCongViec/Index"], ["fa-users", "Tài khoản hoạt động" /* 05/12: SoNhanSu = số tài khoản đang hoạt động; nhân sự đang làm ở thẻ «Tổng quan công ty» */, k.SoNhanSu, "/ThongTinNhanSu/Index"]]
            .filter(function (x) { return x[2] != null; });
        return "<div class='blv-oso'>" + o.map(function (x) { return "<a class='blv-oso-o' href='" + x[3] + "'><span><i class='fas " + x[0] + "'></i></span><div><small>" + x[1] + "</small><b>" + so(x[2]).toLocaleString("vi-VN") + "</b></div></a>"; }).join("") + "</div>";
    }
    function theTrangThai(ds, qt) {
        ds = ds || []; var tong = ds.reduce(function (s, x) { return s + so(x.SoViec); }, 0), qh = ds.reduce(function (s, x) { return s + so(x.QuaHan); }, 0);
        var xong = ds.filter(function (x) { return x.TrangThaiId === 6; }).reduce(function (s, x) { return s + so(x.SoViec); }, 0);
        // các phần vòng: đậm nhạt của màu chính theo theme; «Hoàn thành» đậm nhất
        // 04/12/2026: màu theo NGỮ NGHĨA (biến theme-*) để phân biệt rõ: xong = màu chính · đang làm = cảnh báo · chờ kiểm tra/xác nhận = màu chính nhạt · mới/đã giao = xám · lỗi = đỏ
        var mau = function (i, x) {
            var t = x.TrangThaiId, ten = String(x.Ten || "").toLowerCase();
            // nhận theo tên trước (mã trạng thái khác nhau giữa các nguồn), rồi theo mã
            if (/hoàn thành|xong/.test(ten)) t = 6; else if (/lỗi|sửa/.test(ten)) t = 7; else if (/kiểm|xác nhận|duyệt|chờ/.test(ten)) t = 4; else if (/đang/.test(ten)) t = 3; else if (/giao|mới|chưa/.test(ten)) t = 1;
            return t === 6 ? "var(--primary-color, #3166b3)" : t === 3 ? "var(--color-warning, #d97706)" : t === 4 || t === 5 ? "color-mix(in srgb, var(--primary-color, #3166b3) 45%, var(--bg-color-white, #fff))"
                : t === 7 || t === 8 ? "var(--color-danger, #c0392b)" : "color-mix(in srgb, var(--font-color, #8a94a3) 55%, var(--bg-color-white, #fff))";
        };
        var goc = 0, vong = ds.map(function (x, i) { var d = tong ? so(x.SoViec) / tong * 360 : 0, r = mau(i, x) + " " + goc.toFixed(2) + "deg " + (goc + d).toFixed(2) + "deg"; goc += d; return r; }).join(",");
        var than = tong ? "<div class='blv-vong-hop'><div class='blv-vong' style='background:conic-gradient(" + vong + ")'><div><small>Hoàn thành</small><b>" + xong.toLocaleString("vi-VN") + "</b><em>/" + tong.toLocaleString("vi-VN") + " việc</em></div></div>" +
            "<ul class='blv-chu-dung blv-tt-ds'>" + ds.map(function (x, i) { return "<li><i style='background:" + mau(i, x) + "'></i><span>" + E(x.Ten) + "</span><b>" + so(x.SoViec).toLocaleString("vi-VN") + "</b><em>" + (pt(so(x.SoViec), tong) || 0) + "%</em></li>"; }).join("") + "</ul></div>" +
            "<div class='blv-so blv-so-nho'><div><small>Tổng việc</small><b>" + tong.toLocaleString("vi-VN") + "</b></div><div><small>Quá hạn</small><b class='" + (qh ? "is-am" : "") + "'>" + qh.toLocaleString("vi-VN") + "</b></div><div><small>Tỷ lệ xong</small><b>" + (pt(xong, tong) || 0) + "%</b></div></div>"
            : "<div class='blv-rong'>Chưa có công việc.</div>";
        return theTh("blvTrangThai", "fa-chart-pie", qt ? "Thống kê công việc" : "Việc của tôi theo trạng thái", qt ? "/ThongKeSoGioCong/Index#xep-hang" : "/DashBoardCongViec/Index", "Dashboard công việc", than);
    }
    function theNghi(ds, qt) {
        var tt = { 1: ["is-cho", "Chờ duyệt"], 2: ["is-duyet", "Đã duyệt"] };
        var than = (ds || []).length ? "<ul class='blv-ds blv-nghi'>" + ds.map(function (x) {
            var t = tt[x.TrangThaiDuyetId] || ["", ""];
            return "<li><span class='blv-av'>" + E(String(x.HoTen || x.UserName || "?").trim().split(" ").pop().charAt(0)) + "</span><div><b>" + E(x.HoTen || x.UserName) + "</b><small>" + E([x.PhongBan, x.LoaiPhep].filter(Boolean).join(" · ")) + "</small></div>" +
                "<div class='blv-nghi-p'><small>" + ngay(x.TuNgay) + (x.DenNgay && x.DenNgay !== x.TuNgay ? " – " + ngay(x.DenNgay) : "") + "</small><span class='blv-nhan-tt " + t[0] + "'>" + t[1] + "</span></div></li>";
        }).join("") + "</ul>" : "<div class='blv-rong'><i class='fas fa-mug-hot'></i> Hôm nay không ai nghỉ" + (qt ? "" : " trong phòng") + ".</div>";
        return theTh("blvNghi", "fa-user-clock", "Nghỉ hôm nay" + ((ds || []).length ? ": " + ds.length : ""), "/NghiPhep/Index", "Nghỉ phép", than);
    }
    function theThanhToan(ds) {
        if (!ds || !ds.length) return "";
        var than = "<ul class='blv-ds blv-tt'>" + ds.map(function (x) {
            return "<li><div><b title='" + E(x.KhachHang) + "'>" + E(x.KhachHang) + "</b><small>" + E((x.MaDuAn ? x.MaDuAn + " · " : "") + (x.TenDot || "Đợt " + (x.SoDot || ""))) + "</small></div>" +
                "<div class='blv-tt-p'><b>" + gon(x.SoTien) + "</b><small>" + ngay(x.Ngay) + "</small><span class='blv-nhan-tt " + (x.DaThanhToan ? "is-duyet" : x.QuaHan ? "is-tre" : "is-cho") + "'>" + (x.DaThanhToan ? "Đã thu" : x.QuaHan ? "Quá hạn" : "Chờ thu") + "</span></div></li>";
        }).join("") + "</ul>";
        return theTh("blvThanhToan", "fa-file-invoice-dollar", "Khách hàng thanh toán", "/QuanLyThu/Index", "Phiếu thu", than);
    }
    // lịch tháng + lịch công tác
    function lich(nam, thang, ds) {
        var d1 = new Date(nam, thang - 1, 1), so0 = d1.getDay(), soNgay = new Date(nam, thang, 0).getDate(), hn = new Date();
        var coLich = {}; (ds || []).forEach(function (x) {
            var a = new Date(String(x.Ngay).slice(0, 10)), b = new Date(String(x.Ve || x.Ngay).slice(0, 10));
            for (var d = new Date(a); d <= b; d.setDate(d.getDate() + 1)) if (d.getMonth() === thang - 1 && d.getFullYear() === nam) coLich[d.getDate()] = (coLich[d.getDate()] || 0) + 1;
        });
        var o = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"].map(function (t) { return "<b>" + t + "</b>"; }).join("");
        for (var i = 0; i < so0; i++) o += "<span></span>";
        for (var n = 1; n <= soNgay; n++) {
            var homNay = n === hn.getDate() && thang === hn.getMonth() + 1 && nam === hn.getFullYear();
            o += "<span class='" + (homNay ? "is-nay" : "") + (coLich[n] ? " co" : "") + "' title='" + (coLich[n] ? coLich[n] + " lịch công tác" : "") + "'>" + ("0" + n).slice(-2) + (coLich[n] ? "<i></i>" : "") + "</span>";
        }
        var list = (ds || []).length ? "<ul class='blv-ds blv-ds-so'>" + ds.slice(0, 6).map(function (x, i) {
            return "<li><em>" + ngay(x.Ngay).slice(0, 5) + "</em><a href='/DangKyLichCongTac_ThanhPhan/Index' title='" + E(x.NoiDung) + "'>" + E((x.Gio ? x.Gio + " " : "") + (x.NoiDung || "")) + (x.DiaDiem ? ", tại " + E(x.DiaDiem) : "") + "</a>" + (x.MaDuAn ? "<span>" + E(x.MaDuAn) + "</span>" : "") + "</li>";
        }).join("") + "</ul>" + (ds.length > 6 ? "<div class='blv-ghi'>+ " + (ds.length - 6) + " lịch khác</div>" : "") : "<div class='blv-rong'>Không có lịch công tác trong tháng.</div>";
        return "<div class='blv-lich-dau'><button type='button' class='blv-lich-nut' data-d='-1' aria-label='Tháng trước'><i class='fas fa-chevron-left'></i></button><b>Tháng " + thang + " năm " + nam + "</b>" +
            "<button type='button' class='blv-lich-nut' data-d='1' aria-label='Tháng sau'><i class='fas fa-chevron-right'></i></button></div><div class='blv-lich'>" + o + "</div>" +
            "<div class='blv-lich-tieu'>Lịch công tác: <b>" + (ds || []).length + "</b></div>" + list;
    }
    // 04/12: «Việc trong tuần» (hình Bàn làm việc CEO) — dòng thời gian T2→CN, hôm nay nổi bật, nhãn trạng thái
    function theTuan(ds) {
        ds = ds || [];
        var dd = function (d) { return ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear(); }, hn = new Date(), t2 = new Date(hn.getFullYear(), hn.getMonth(), hn.getDate() - ((hn.getDay() + 6) % 7)), tt = { XONG: "Hoàn thành", TRE: "Trễ hạn", SAP: "Sắp trễ", DANG: "Đang làm" };
        var o = [0, 1, 2, 3, 4, 5, 6].map(function (i) {
            var d = new Date(t2); d.setDate(t2.getDate() + i);
            var k = d.toDateString(), viec = ds.filter(function (x) { var n = new Date(x.Ngay); return !isNaN(n) && n.toDateString() === k; });
            return "<li class='" + (k === hn.toDateString() ? "is-nay" : "") + "'><div class='blv-tuan-ngay'><b>" + (i === 6 ? "CN" : "T" + (i + 2)) + "</b><small>" + dd(d).slice(0, 5) + "</small></div><div class='blv-tuan-viec'>" +
                (viec.length ? viec.slice(0, 3).map(function (x) {
                    return "<a href='/QuanLyCongViec/Index?moViec=" + E(x.Id) + "' data-cv='/QuanLyCongViec/Index?moViec=" + E(x.Id) + "' title='Mở trong phân hệ Công việc: " + E(x.TenCongViec) + "'>" + (x.MaDuAn ? "<span class='blv-tuan-da'>" + E(x.MaDuAn) + "</span>" : "") + "<em>" + E(x.TenCongViec) + "</em><i class='blv-tt blv-tt-" + x.TinhTrang + "'>" + (tt[x.TinhTrang] || "") + "</i></a>";
                }).join("") + (viec.length > 3 ? "<small class='blv-ghi'>+ " + (viec.length - 3) + " việc</small>" : "") : "<small class='blv-rong-n'>—</small>") + "</div></li>";
        }).join("");
        return theTh("blvTuan", "fa-stream", "Việc trong tuần · hôm nay " + dd(hn), "/QuanLyCongViec/Index", "Quản lý công việc", "<ul class='blv-tuan'>" + o + "</ul>");
    }
    /* ===== 05/12/2026 (lượt 27 rà hình Drive, nhóm 16 «Desktop - 3-4» Dashboard): «Tổng quan công ty» — CHỈ quản trị (máy chủ không trả số cho người khác).
       /BcMauApi/ban-db → sp_HT_BanLamViec_Dashboard (DOCUMENTS/HeThong/banlamviec_dashboard_05-12.sql, chỉ đọc). Cùng cách tính với «Tổng hợp chi năm». ===== */
    function goiDb(nam, thang) { return goi("/ThongKeBaoCaoCongViecCaNhan/BcMauApi/ban-db", { Json: JSON.stringify({ Nam: nam, Thang: thang }) }).then(function (r) { return (r && r.B) || []; }); }
    var DB_ICON = { NS: "fa-users", DA: "fa-briefcase", GT: "fa-file-contract", CHI: "fa-coins" }, DB_LK = { NS: "/ThongTinNhanSu/Index", DA: "/QuanLyDuAn/Index", GT: "/QuanLyDuAn/Index", CHI: "/QuanLyChi/Index?xem=doichieu" };
    function theDbTong(ds) {
        // % so với kỳ trước; kỳ trước = 0 → không tính % (ghi «mới»). Chi tăng = xấu (đỏ), các ô khác tăng = tốt.
        return theTh("blvDbTong", "fa-building", "Tổng quan công ty", "/DashBoardTaiChinh#dieu-hanh", "Điều hành", "<div class='blv-db-o'>" + (ds || []).map(function (x) {
            var gt = so(x.GiaTri), ss = so(x.SoSanh), p = ss > 0 ? Math.round((gt - ss) / ss * 1000) / 10 : null, xau = x.Ma === "CHI" ? p > 0 : p < 0;
            var chip = p == null ? (gt ? "<em class='is-moi' title='Kỳ trước chưa có số'>mới</em>" : "") :
                "<em class='" + (p === 0 ? "" : xau ? "is-xau" : "is-tot") + "' title='So với " + E(x.SoVoi) + ": " + (x.Ma === "GT" || x.Ma === "CHI" ? tien(ss) + " đ" : tien(ss)) + "'><i class='fas " + (p > 0 ? "fa-arrow-up" : p < 0 ? "fa-arrow-down" : "fa-equals") + "' aria-hidden='true'></i>" + Math.abs(p).toLocaleString("vi-VN") + "%</em>";
            return "<a href='" + DB_LK[x.Ma] + "'><small><i class='fas " + (DB_ICON[x.Ma] || "fa-circle") + "' aria-hidden='true'></i>" + E(x.Ten) + "</small><b title='" + tien(gt) + "'>" + (x.Ma === "GT" || x.Ma === "CHI" ? gon(gt) : tien(gt)) + "</b>" +
                "<span>" + chip + "<span>" + E(x.DonVi) + (p == null ? "" : " · so với " + E(x.SoVoi)) + "</span></span></a>";
        }).join("") + "</div>");
    }
    function theDbChi(ds, nam) {
        ds = ds || []; var tong = function (x) { return so(x.NC) + so(x.VT) + so(x.QL); }, max = Math.max.apply(null, [1].concat(ds.map(tong)));
        var hn = new Date(), N = [["NC", "Nhân công", "d1"], ["VT", "Vật tư, SXC", "d2"], ["QL", "Quản lý", "d3"]];
        var cot = ds.map(function (x) {
            var t = tong(x), tuongLai = nam > hn.getFullYear() || nam === hn.getFullYear() && x.Thang > hn.getMonth() + 1;
            return "<span" + (tuongLai ? " class='is-chua'" : "") + " title='Tháng " + x.Thang + "/" + nam + (t ? ": " + tien(t) + " đ\n" + N.map(function (n) { return n[1] + ": " + tien(x[n[0]]); }).join("\n") : ": chưa có chi") + "'>" +
                "<span class='blv-db-chong' style='height:" + (t ? Math.max(2, t / max * 100) : 0).toFixed(1) + "%'>" + N.map(function (n) { var v = so(x[n[0]]); return v ? "<i class='" + n[2] + "' style='flex-grow:" + v + "'></i>" : ""; }).join("") + "</span>" +
                "<small>" + (t ? gon(t) : "") + "</small><em>T" + x.Thang + "</em></span>";
        }).join("");
        var T = N.map(function (n) { return ds.reduce(function (s, x) { return s + so(x[n[0]]); }, 0); }), TT = T[0] + T[1] + T[2];
        return theTh("blvDbChi", "fa-chart-bar", "So sánh chi phí theo tháng · " + nam, "/QuanLyChi/Index?xem=doichieu", "Đối chiếu chi phí",
            "<div class='blv-chu'>" + N.map(function (n, i) { return "<span><i class='" + n[2] + "'></i>" + n[1] + " <b>" + gon(T[i]) + "</b>" + (TT ? " (" + pt(T[i], TT) + "%)" : "") + "</span>"; }).join("") + "</div>" +
            (TT ? "<div class='blv-db-cot'>" + cot + "</div>" : "<div class='blv-rong'>Chưa có chi phí trong năm " + nam + ".</div>") +
            "<div class='blv-ghi'>Cùng nguồn với «Tổng hợp chi năm»: chi phí thực tế dự án + lương phân bổ theo giờ công. Rê chuột lên cột để xem từng khoản.</div>");
    }
    function theDbNhanSu(ds) {
        ds = ds || []; var tong = ds.reduce(function (s, x) { return s + so(x.SoNguoi); }, 0);
        var mau = function (x, i) { return x.GioiTinh === "Chưa khai" ? "var(--border-color-grid, #dfe4ec)" : "color-mix(in srgb, var(--primary-color, #3166b3) " + [85, 45, 25][i] + "%, var(--color-white, #fff))"; };
        var goc = 0, vong = ds.map(function (x, i) { var d = tong ? so(x.SoNguoi) / tong * 360 : 0, r = mau(x, i) + " " + goc.toFixed(2) + "deg " + (goc + d).toFixed(2) + "deg"; goc += d; return r; }).join(",");
        return theTh("blvDbNs", "fa-venus-mars", "Chi tiết nhân sự", "/ThongTinNhanSu/Index", "Nhân sự", tong ?
            "<div class='blv-vong-hop'><div class='blv-vong' style='background:conic-gradient(" + vong + ")'><div><small>Đang làm</small><b>" + tien(tong) + "</b><em>người</em></div></div>" +
            "<ul class='blv-chu-dung blv-tt-ds'>" + ds.map(function (x, i) { return "<li><i style='background:" + mau(x, i) + "'></i><span>" + E(x.GioiTinh) + "</span><b>" + tien(x.SoNguoi) + "</b><em>" + pt(x.SoNguoi, tong) + "%</em></li>"; }).join("") + "</ul></div>" +
            "<div class='blv-ghi'>Nhân sự còn làm tại ngày (theo đợt làm việc / hợp đồng), giới tính theo hồ sơ.</div>" : "<div class='blv-rong'>Chưa có nhân sự đang làm.</div>");
    }
    /* ===== 05/12/2026 (lượt 28, hình Drive nhóm 35 «qlv-3»): 4 khối Bàn làm việc — Nhân sự–Tài sản · Khách hàng · Đào tạo · Quy trình nội bộ.
       Bộ 4–7 của sp_HT_BanLamViec_Dashboard; máy chủ còn bản cũ (chưa có bộ 4–7) → không vẽ khối nào. Mỗi dòng mở màn gốc. ===== */
    function dongDb(lk, icon, ten, gt, phu) {
        return "<li><a href='" + lk + "'><i class='fas " + icon + "' aria-hidden='true'></i><span>" + E(ten) + (phu ? "<small>" + phu + "</small>" : "") + "</span><b>" + gt + "</b></a></li>";
    }
    function theDbKhoi(B, nam) {
        if (!B[4] || !B[7]) return "";
        // 07/12/2026: mỗi khối hiện theo quyền Xem màn gốc (SP trả cờ Xem* ở bộ 0; máy chủ cũ không có cờ → như trước: chỉ quản trị gọi tới đây)
        var h0 = (B[0] || [])[0] || {}, co = function (k) { return h0[k] === undefined ? true : !!h0[k]; };
        var r = {}; (B[4] || []).forEach(function (x) { r[x.Nhom] = x; });
        var kh = (B[5] || [])[0] || {}, dt = (B[6] || [])[0] || {}, qt = (B[7] || [])[0] || {}, ns = function (m) { return tien((r[m] || {}).SoNguoi); };
        var ts = function (m, ten) {
            var x = r[m] || {}; return dongDb("/ThongTinTaiSan/Index", m === "TSCD" ? "fa-building" : "fa-tools", ten, tien(x.SoLuong),
                tien(x.SoNguoi) + " mã · nguyên giá " + gon(x.NguyenGia) + " đ" + (so(x.SoHong) ? " · <em class='is-xau'>" + tien(x.SoHong) + " không bình thường</em>" : ""));
        };
        var khoi = function (id, icon, ten, lk, nhan, dong, ghi) { return theTh(id, icon, ten, lk, nhan, "<ul class='blv-db-ds'>" + dong.join("") + "</ul>" + (ghi ? "<div class='blv-ghi'>" + ghi + "</div>" : "")); };
        var cNs = co("XemNs"), cTs = co("XemTs");
        return (cNs || cTs ? khoi("blvDbNsTs", "fa-people-carry", cNs && cTs ? "Nhân sự – Tài sản" : cNs ? "Nhân sự" : "Tài sản", cNs ? "/ThongTinNhanSu/Index" : "/ThongTinTaiSan/Index", cNs ? "Nhân sự" : "Tài sản", [
                cNs ? dongDb("/ThongTinNhanSu/Index", "fa-user-tie", "Trả lương", ns("TL"), "chính thức · thử việc · tập sự") : "",
                cNs ? dongDb("/ThongTinNhanSu/Index", "fa-user-clock", "CTV · khoán · thời vụ", ns("CTV")) : "",
                (cNs && so((r.KHAC || {}).SoNguoi) ? dongDb("/ThongTinNhanSu/Index", "fa-user", "Không trả lương / chưa phân loại", ns("KHAC")) : ""),
                cTs ? ts("TSCD", "Tài sản cố định") : "", cTs ? ts("CCDC", "Công cụ – dụng cụ") : ""],
                (cNs ? "Người: còn làm tại ngày (theo đợt làm việc). " : "") + (cTs ? "Tài sản: số lượng · số mã · nguyên giá." : "")) : "") +
            (!co("XemKh") ? "" : khoi("blvDbKh", "fa-handshake", "Quản lý khách hàng", "/ChuDauTu/Index", "Khách hàng", [
                dongDb("/ChuDauTu/Index", "fa-address-book", "Tổng khách hàng", tien(kh.TongKH)),
                dongDb("/ChuDauTu/Index", "fa-user-plus", "Khách mới năm " + nam, tien(kh.KHMoi)),
                dongDb("/QuanLyDuAn/Index", "fa-briefcase", "Khách đang có dự án", tien(kh.KHCoDuAn), so(kh.TongKH) ? pt(kh.KHCoDuAn, kh.TongKH) + "% tổng khách" : ""),
                (h0.LaQuanTri ? dongDb("/DashBoardTaiChinh#dieu-hanh", "fa-hand-holding-usd", "Thực thu năm " + nam, gon(kh.ThucThu) + " đ") : "")])) +
            (!co("XemDt") ? "" : khoi("blvDbDt", "fa-graduation-cap", "Quản lý đào tạo", "/QuyetDinhDaoTaoBoiDuong/Index", "Đào tạo", [
                dongDb("/QuyetDinhDaoTaoBoiDuong/Index", "fa-file-signature", "Quyết định đào tạo năm " + nam, tien(dt.SoQuyetDinh)),
                dongDb("/QuyetDinhDaoTaoBoiDuong/Index", "fa-user-graduate", "Lượt nhân sự được cử", tien(dt.SoLuotNhanSu)),
                dongDb("/QuyetDinhDaoTaoBoiDuong/Index", "fa-coins", "Kinh phí", gon(dt.KinhPhi) + " đ"),
                dongDb("/QuyetDinhDaoTaoBoiDuong/Index", "fa-chalkboard-teacher", "Đang diễn ra", tien(dt.DangDienRa))],
                so(dt.SoQuyetDinh) ? "" : "Chưa có quyết định đào tạo trong năm — bấm «Đào tạo» để thêm.")) +
            (!co("XemQt") ? "" : khoi("blvDbQt", "fa-sitemap", "Quy trình nội bộ", "/ThongTinNhanSu/KhaiBaoToChuc", "Tổ chức", [
                dongDb("/ThongTinNhanSu/KhaiBaoToChuc", "fa-network-wired", "Phòng ban", tien(qt.SoPhongBan), so(qt.SoTepToChuc) ? tien(qt.SoTepToChuc) + " tệp tổ chức" : ""),
                dongDb("/QuanLyVanBanDen/Index", "fa-inbox", "Văn bản đến năm " + nam, tien(qt.VanBanDen)),
                dongDb("/QuanLyVanBanDi/Index", "fa-paper-plane", "Văn bản đi năm " + nam, tien(qt.VanBanDi)),
                dongDb("/Home/HuongDan", "fa-book", "Hướng dẫn · quy trình", tien(qt.SoHuongDan))]));
    }
    /* ===== 07/12/2026 — «Ghi chú» dán (hình Drive Smartbee, Dashboard): ghi chú RIÊNG của từng người, dùng kho hoạt động / ghi chú chung
       HT_HOATDONG qua /Home/HdApi (RefType GHICHUDAN — máy chủ ép RefId = tài khoản đang đăng nhập, không ai đọc được ghi chú của người khác).
       Bấm thẻ để sửa tại chỗ (tự lưu khi rời ô / Ctrl+Enter), đổi màu, xoá (xoá mềm). Không tạo bảng / quyền mới. ===== */
    var MAU_GC = { vang: "#fff4b8", xanh: "#d9f2e3", hong: "#fde2e4", lam: "#dcecfb", tim: "#ece3fb" };
    function hdApi(id, body) {
        return $.ajax({ url: "/Home/HdApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(body || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess !== false ? r.Data : $.Deferred().reject((r && r.Message) || "Lỗi gọi máy chủ.").promise(); },
                function () { return $.Deferred().reject("Không kết nối được máy chủ.").promise(); });
    }
    function ghiChuDan($o) {
        if (!$("#blvGcCss").length) $("<style id='blvGcCss'>").text([
            ".blv-gc{display:grid;grid-template-columns:repeat(auto-fill,minmax(190px,1fr));gap:10px}",
            ".blv-gc-the{position:relative;border-radius:var(--sb-bo-o,8px);padding:10px 10px 30px;min-height:110px;box-shadow:0 1px 3px rgba(0,0,0,.12);font-size:13px;white-space:pre-wrap;word-break:break-word;cursor:text}",
            ".blv-gc-the textarea{width:100%;min-height:80px;border:0;background:transparent;resize:vertical;font-size:13px;outline:0;padding:0}",
            ".blv-gc-cong{display:flex;align-items:center;justify-content:center;gap:8px;min-height:110px;border:1px dashed var(--primary-color);color:var(--primary-color);background:var(--bg-card, #fff);border-radius:var(--sb-bo-o,8px);font-size:13.5px}",
            ".blv-gc-chan{position:absolute;left:8px;right:6px;bottom:4px;display:flex;align-items:center;gap:4px}.blv-gc-chan small{color:rgba(0,0,0,.45);margin-right:auto;font-size:12px;white-space:nowrap}",
            ".blv-gc-chan button{border:0;background:transparent;width:24px;height:24px;border-radius:50%;padding:0;color:rgba(0,0,0,.5)}",
            ".blv-gc-chan .blv-gc-m{width:16px;height:16px;border:1px solid rgba(0,0,0,.2)}",
            "@media (max-width:767.98px){.blv-gc{grid-template-columns:1fr 1fr}.blv-gc-chan button{width:32px;height:32px}.blv-gc-chan .blv-gc-m{width:22px;height:22px}}"
        ].join("")).appendTo("head");
        var RONG = "00000000-0000-0000-0000-000000000000", ds = [], dangSua = null;
        $o.append(theTh("blvGhiChu", "fa-sticky-note", "Ghi chú", "", "", "<div class='blv-cho'><i class='fas fa-circle-notch fa-spin'></i></div>"));
        var $t = $("#blvGhiChu .blv-than");
        function nap() { hdApi("danh-sach", { RefType: "GHICHUDAN", RefId: RONG }).then(function (d) { ds = (d || []).filter(function (x) { return x.Loai === "GHICHU"; }); ve(); }, function (m) { $t.html("<div class='blv-rong'>" + E(m) + "</div>"); }); }
        function ve() {
            $t.html("<div class='blv-gc'>" + ds.map(function (x, i) {
                var mau = MAU_GC[x.RefTen] ? x.RefTen : "vang";
                return "<div class='blv-gc-the' data-i='" + i + "' tabindex='0' style='background:" + MAU_GC[mau] + "' title='Bấm để sửa'>" +
                    (dangSua === i ? "<textarea maxlength='2000' aria-label='Nội dung ghi chú'>" + E(x.NoiDung || x.TieuDe || "") + "</textarea>" : E(x.NoiDung || x.TieuDe || "")) +
                    "<div class='blv-gc-chan'><small>" + ngay(x.NgayTao) + "</small>" + Object.keys(MAU_GC).map(function (k) { return "<button type='button' class='blv-gc-m' data-mau='" + k + "' style='background:" + MAU_GC[k] + "' title='Đổi màu' aria-label='Màu " + k + "'></button>"; }).join("") +
                    "<button type='button' data-xoa title='Xoá ghi chú' aria-label='Xoá ghi chú'><i class='fas fa-times' aria-hidden='true'></i></button></div></div>";
            }).join("") + "<button type='button' class='blv-gc-cong' data-them><i class='fas fa-plus' aria-hidden='true'></i>Thêm ghi chú</button></div>");
            if (dangSua != null) { var ta = $t.find("textarea")[0]; if (ta) { ta.focus(); ta.setSelectionRange(ta.value.length, ta.value.length); } }
        }
        function luu(x, nd, mau) {
            nd = $.trim(nd == null ? (x.NoiDung || "") : nd);
            if (!nd) { if (!x.Id) { ds.splice(ds.indexOf(x), 1); dangSua = null; ve(); } return; }
            return hdApi("luu", { Id: x.Id || null, RefType: "GHICHUDAN", RefId: RONG, RefTen: mau || x.RefTen || "vang", Loai: "GHICHU", NoiDung: nd })
                .then(function () { dangSua = null; nap(); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); });
        }
        $t.on("click", ".blv-gc-the", function (e) { if ($(e.target).closest("button,textarea").length) return; var i = +this.getAttribute("data-i"); if (dangSua === i) return; dangSua = i; ve(); })
            .on("keydown", ".blv-gc-the", function (e) { if (e.key === "Enter" && !$(e.target).is("textarea")) { dangSua = +this.getAttribute("data-i"); ve(); } })
            .on("blur", "textarea", function () { var x = ds[dangSua]; if (x) luu(x, this.value); })
            .on("keydown", "textarea", function (e) { if (e.key === "Escape") { e.stopPropagation(); var x = ds[dangSua]; if (x && !x.Id) ds.splice(dangSua, 1); dangSua = null; ve(); } else if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) this.blur(); })
            .on("mousedown", ".blv-gc-chan button", function (e) { e.preventDefault(); })   // giữ ô đang sửa — không lưu hai lần
            .on("click", "[data-mau]", function () { var x = ds[+$(this).closest(".blv-gc-the").attr("data-i")], m = this.getAttribute("data-mau"); if (!x) return; var ta = $t.find("textarea")[0]; if (x.Id || ta) luu(x, ta ? ta.value : null, m); else { x.RefTen = m; ve(); } })
            .on("click", "[data-xoa]", function () {
                var i = +$(this).closest(".blv-gc-the").attr("data-i"), x = ds[i]; if (!x) return;
                if (!x.Id) { ds.splice(i, 1); dangSua = null; ve(); return; }
                if (!confirm("Xoá ghi chú này?")) return;
                hdApi("xoa", { Id: x.Id }).then(function () { dangSua = null; nap(); }, function (m) { if (window.showErrorNotify) showErrorNotify(m); });
            })
            .on("click", "[data-them]", function () { ds.unshift({ RefTen: "vang", NoiDung: "" }); dangSua = 0; ve(); });
        nap();
    }
    function tongQuanCty($o, nam) {
        var hn = new Date(), thang = nam === hn.getFullYear() ? hn.getMonth() + 1 : 12;
        goiDb(nam, thang).then(function (B) {
            var h = (B[0] || [])[0] || {};
            if (!h.LaQuanTri && !h.XemNs && !h.XemTs && !h.XemKh && !h.XemDt && !h.XemQt) return;
            $o.prepend((h.LaQuanTri ? theDbTong(B[1]) + theDbNhanSu(B[3]) + theDbChi(B[2], nam) : "") + theDbKhoi(B, nam));
        }, function () { /* máy chủ chưa có SP / lỗi → bỏ qua, các thẻ khác vẫn chạy */ });
    }

    function tongHop(nam) {
        var $o = $("#blvTongHop"), hn = new Date();
        var thang = nam === hn.getFullYear() ? hn.getMonth() + 1 : 1;
        goiTh(nam, thang).then(function (B) {
            var h = (B[0] || [])[0] || { Nam: nam };
            var tc = h.QuanTri || h.XemTaiChinh;   // 07/12/2026: số tài chính toàn công ty theo quyền Xem «Dashboard tài chính» (SP trả XemTaiChinh)
            $o.before(oSo((B[8] || [])[0], h.QuanTri));
            $o.html(theTuan(B[12]) + theTrangThai(B[9], h.QuanTri) + theNghi(B[10], h.QuanTri) + (tc ? theThanhToan(B[11]) : "") + theViec((B[5] || [])[0], B[6]) +
                theTh("blvLich", "fa-calendar-alt", "Lịch tháng · lịch công tác", "/DangKyLichCongTac_ThanhPhan/Index", "Lịch công tác", lich(nam, thang, B[7])) +
                theQuyViec(B[2]) + (tc ? theChi(B[1], h) + theThu(B[4], h) + theGiaiNgan(B[3], h) : ""));
            ghiChuDan($o);   // 07/12/2026: «Ghi chú» dán (hình Drive Smartbee) — ghi chú riêng của mình
            tongQuanCty($o, nam);   // 07/12/2026: SP tự quyết khối nào được xem (tổng quan: quản trị / Dashboard tài chính; 4 khối qlv-3: theo quyền Xem màn gốc)
            $o.on("click", ".blv-lich-nut", function () {
                var m = thang + (+$(this).data("d")), y = nam; if (m < 1) { m = 12; y--; } if (m > 12) { m = 1; y++; }
                var $t = $("#blvLich .blv-than").css("opacity", .5);
                goiTh(y, m).then(function (B2) { nam = y; thang = m; $t.html(lich(y, m, B2[7])).css("opacity", 1); }, function (msg) { $t.css("opacity", 1); loi($("#blvLich"), msg); });
            });
        }, function (m) { $o.html("<div class='blv-rong'>" + E(m) + "</div>"); });
    }

    // 04/12/2026: thẻ chỉ có một dòng trống / lỗi → thu gọn (không chừa khoảng trắng); theo dõi một lần cho cả Bàn làm việc
    function gonThe(root) {
        $(root).find(".blv-the").each(function () {
            var $t = $(this).find(".blv-than").first(), con = $t.children(), rong = con.length === 1 && con.is(".blv-rong");
            $(this).toggleClass("is-rong", rong);
        });
    }
    function theoDoiGon(root) {
        if (root.__blvGon || !window.MutationObserver) return; var hen = 0;
        root.__blvGon = new MutationObserver(function () { clearTimeout(hen); hen = setTimeout(function () { gonThe(root); }, 60); });
        root.__blvGon.observe(root, { childList: true, subtree: true });
    }
    function mount(el, nam) {
        theoDoiGon(el.jquery ? el[0] : el);
        // 04/12/2026: «Việc trong tuần» gắn vào PHÂN HỆ CÔNG VIỆC — bấm việc / «Quản lý công việc» mở cửa sổ phân hệ (openCongViec, sb-phanhe-congviec.js)
        // và bung đúng việc (?moViec=); trang không có cửa sổ phân hệ → mở thẳng màn Quản lý công việc như liên kết thường.
        $(el).off("click.blvcv").on("click.blvcv", "#blvTuan a[data-cv], #blvTuan .blv-dau a[href='/QuanLyCongViec/Index']", function (e) {
            var top = window.top || window, mo = top.openCongViec || window.openCongViec; if (typeof mo !== "function" || e.ctrlKey || e.metaKey) return;
            e.preventDefault(); mo(this.getAttribute("data-cv") || "/QuanLyCongViec/Index");
        });
        var $r = $(el); nam = nam || new Date().getFullYear();
        var hn = new Date(), denThang = nam === hn.getFullYear() ? hn.getMonth() + 1 : 12;
        $r.html("<div class='blv'><div class='blv-thanh'><span class='blv-nhan-o'>Năm</span><select class='blv-o' aria-label='Năm'>" +
            [0, 1, 2].map(function (i) { var y = hn.getFullYear() - i; return "<option" + (y === nam ? " selected" : "") + ">" + y + "</option>"; }).join("") + "</select>" +
            "<span class='blv-ghi'>Số liệu theo quyền của bạn ở từng màn.</span></div>" +
            "<div class='blv-luoi blv-luoi-th' id='blvTongHop'><div class='blv-cho'><i class='fas fa-circle-notch fa-spin'></i></div></div><div class='blv-luoi'>" +
            khung("blvCaNhan", "fa-wallet", "Thu nhập của tôi", "/Luong/ThuNhap", "Thu nhập") +
            khung("blvPhong", "fa-users", "Thu nhập các phòng", "/Luong/SoLuong", "Sổ lương") +
            khung("blvQuy", "fa-chart-bar", "Thu – chi theo quý", "/DashBoardTaiChinh#dieu-hanh", "Điều hành tài chính") +
            khung("blvHsqt", "fa-file-signature", "Hồ sơ quyết toán", "/HoSoDuAn/QuyetToan", "Mở danh sách") +
            khung("blvChamCong", "fa-user-clock", "Chấm công phòng hôm nay", "/Home/Index?tab=chamcong", "Mở «Hôm nay»") +
            khung("blvKhaiGio", "fa-stream", "Mức độ chi tiết khai giờ", "/Home/Index?tab=congtoi#sbNgoaiLeGio-phong", "Gợi ý xem lại") + "</div></div>");   // 12/12/2026 Đợt 6 rà soát công việc
        $r.find(".blv-o").on("change", function () { mount(el, +this.value); });
        tongHop(nam);
        if (window.SBBoCuc && SBBoCuc.xepBan) SBBoCuc.xepBan(el); else $(function () { if (window.SBBoCuc && SBBoCuc.xepBan) SBBoCuc.xepBan(el); });   // mở thẳng ?tab=ban: sb-bocuc.js (cuối layout) nạp sau   // 07/12/2026: xếp khối theo mẫu bố cục của vị trí (chỉ thứ tự các khối đã hiện theo quyền) + nút «Sắp xếp» riêng

        // 1. Thu nhập của tôi
        goi("/ChiPhiDuAn/LaiLoApi/tc-canhan", { Nam: nam }).then(function (r) {
            var t = r.Tong || {}, l = r.Thang || [], d = r.DuAn || [];
            var luong = l.reduce(function (s, x) { return s + so(x.TongThuNhap); }, 0) || so(t.LuongNam);
            var thuong = d.reduce(function (s, x) { return s + so(x.ThanhTien); }, 0), con = d.reduce(function (s, x) { return s + so(x.ConLai); }, 0);
            var daNhan = l.filter(function (x) { return x.DaNhan; }).length, coSo = l.filter(function (x) { return x.TongThuNhap != null; }).length;
            var max = Math.max.apply(null, [1].concat(l.map(function (x) { return so(x.TongThuNhap); })));
            // 04/12/2026 (hình Hiday «TH thu nhập CN»): tiền tạm ứng = tạm ứng lương các tháng + thưởng dự án đã tạm ứng
            var tamUng = l.reduce(function (s, x) { return s + so(x.TamUng); }, 0) + so(t.ThuongDaTamUng);
            $("#blvCaNhan .blv-than").html("<div class='blv-so'><div><small>Lương & phụ cấp</small><b>" + gon(luong) + "</b><em>" + daNhan + "/" + coSo + " tháng đã nhận</em></div>" +
                "<div><small>Thưởng dự án</small><b>" + gon(thuong) + "</b><em>còn lại " + gon(con) + "</em></div><div><small>Tổng thu nhập</small><b>" + gon(luong + thuong) + "</b><em>năm " + nam + "</em></div>" +
                "<div><small>Tiền tạm ứng</small><b>" + gon(tamUng) + "</b><em>lương + thưởng dự án</em></div></div>" +
                "<div class='blv-tg' data-tg><div class='blv-cho'><i class='fas fa-circle-notch fa-spin'></i></div></div>");
            // 04/12/2026: biểu đồ «Thời gian / Thu nhập» theo tháng — giờ công việc đã hoàn thành (chỉ đọc viec-da) cạnh thu nhập; thiếu quyền thì bỏ qua
            goi("/ThongKeBaoCaoCongViecCaNhan/BcMauApi/viec-da", { Json: JSON.stringify({ TuNgay: nam + "-01-01", DenNgay: nam + "-12-31", PhamVi: "TOI" }) }).then(function (d) {
                var ds = (d && d.B && d.B[0]) || [], gio = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
                ds.forEach(function (x) { if (!x.NgayHoanThanh) return; var n = new Date(x.NgayHoanThanh); if (n.getFullYear() === nam) gio[n.getMonth()] += so(x.GioCong); });
                // thang đo chống tháng đột biến: trần = min(lớn nhất, 3 × trung vị các tháng > 0); cột vượt trần có mũi ▲
                var tran = function (a) { var c = a.filter(function (v) { return v > 0; }).sort(function (x, y) { return x - y; }); if (!c.length) return 1; return Math.max(1, Math.min(c[c.length - 1], c[Math.floor(c.length / 2)] * 3)); };
                var tn = l.map(function (x) { return so(x.TongThuNhap); }), mg = tran(gio), mt = tran(tn);
                var cao = function (v, m) { return v <= 0 ? 0 : Math.max(3, Math.min(1, v / m) * 86); }, vuot = function (v, m) { return v > m * 1.001 ? " is-vuot" : ""; };
                $("#blvCaNhan [data-tg]").html("<div class='blv-tg-dau'><b>Thời gian / Thu nhập</b><span title='Giờ công các việc đã hoàn thành trong tháng'><i class='gio'></i>Giờ công</span><span><i class='tn'></i>Thu nhập</span></div><div class='blv-tg-cot'>" +
                    gio.map(function (g, i) {
                        var t = tn[i] || 0;
                        return "<span title='Tháng " + (i + 1) + ": " + (Math.round(g * 10) / 10).toLocaleString("vi-VN") + "h · " + (t ? tien(t) + (l[i] && l[i].DaNhan ? " · đã nhận" : " · chưa nhận") : "chưa có thu nhập") + "'><i class='gio" + vuot(g, mg) + "' style='height:" + cao(g, mg).toFixed(0) + "%'></i><i class='tn" + (l[i] && l[i].DaNhan ? "" : " is-chua") + vuot(t, mt) + "' style='height:" + cao(t, mt).toFixed(0) + "%'></i><small>T" + (i + 1) + "</small></span>";
                    }).join("") + "</div>");
            }, function () {   // không xem được giờ công → vẫn vẽ thu nhập
                var tn = l.map(function (x) { return so(x.TongThuNhap); }), c = tn.filter(function (v) { return v > 0; }).sort(function (x, y) { return x - y; }), mt = c.length ? Math.max(1, Math.min(c[c.length - 1], c[Math.floor(c.length / 2)] * 3)) : 1;
                $("#blvCaNhan [data-tg]").html("<div class='blv-tg-dau'><b>Thu nhập theo tháng</b><span><i class='tn'></i>Thu nhập</span></div><div class='blv-tg-cot'>" + tn.map(function (t, i) {
                    return "<span title='Tháng " + (i + 1) + ": " + (t ? tien(t) : "chưa có") + "'><i class='tn" + (l[i] && l[i].DaNhan ? "" : " is-chua") + (t > mt * 1.001 ? " is-vuot" : "") + "' style='height:" + (t <= 0 ? 0 : Math.max(3, Math.min(1, t / mt) * 86)).toFixed(0) + "%'></i><small>T" + (i + 1) + "</small></span>";
                }).join("") + "</div>");
            });
        }, function (m) { loi($("#blvCaNhan"), m); });

        // 2. Thu nhập các phòng (quyền Lương)
        goi("/Luong/TncnApi/bl-chiphi", { Nam: nam, TuThang: 1, DenThang: denThang }).then(function (r) {
            var dong = (r && r.Dong) || [], g = {};
            dong.forEach(function (x) { var k = x.Nhom || x.PhongBan || "Khác"; g[k] = (g[k] || 0) + so(x.TongChi); });
            var ds = Object.keys(g).map(function (k) { return { t: k, v: g[k] }; }).sort(function (a, b) { return b.v - a.v; });
            var tong = ds.reduce(function (s, x) { return s + x.v; }, 0);
            if (!ds.length) { loi($("#blvPhong"), "Chưa có bảng lương trong kỳ."); return; }
            $("#blvPhong .blv-than").html("<div class='blv-tong'>Tổng chi nhân sự T1–T" + denThang + "/" + nam + ": <b>" + gon(tong) + "</b> · " + dong.length + " người</div>" + cotNgang(ds.slice(0, 8)) +
                (ds.length > 8 ? "<div class='blv-ghi'>+ " + (ds.length - 8) + " nhóm khác</div>" : ""));
        }, function (m) { loi($("#blvPhong"), /quyền/i.test(m) ? "Cần quyền xem «Lương» để xem thẻ này." : m); });

        // 3. Thu – chi theo quý
        goi("/ChiPhiDuAn/LaiLoApi/dh-tonghop", { TuNgay: nam + "-01-01", DenNgay: nam + "-12-31" }).then(function (r) {
            var th = (r && r.Thang) || [], q = [1, 2, 3, 4].map(function (i) { return { q: i, dt: 0, tt: 0, cp: 0 }; });
            th.forEach(function (x) { if (so(x.Nam) !== nam && x.Nam != null) return; var k = q[Math.floor((so(x.Thang) - 1) / 3)]; if (!k) return; k.dt += so(x.NghiemThu); k.tt += so(x.ThucThu); k.cp += so(x.ChiPhi); });
            var max = Math.max.apply(null, [1].concat(q.map(function (x) { return Math.max(x.dt, x.tt, x.cp); })));
            var T = q.reduce(function (s, x) { s.dt += x.dt; s.tt += x.tt; s.cp += x.cp; return s; }, { dt: 0, tt: 0, cp: 0 });
            $("#blvQuy .blv-than").html("<div class='blv-chu'><span><i class='c1'></i>Doanh thu nghiệm thu</span><span><i class='c2'></i>Thực thu</span><span><i class='c3'></i>Chi phí</span></div>" +
                "<div class='blv-quy'>" + q.map(function (x) {
                    return "<div><div class='blv-quy-cot'>" + [["c1", x.dt, "Doanh thu"], ["c2", x.tt, "Thực thu"], ["c3", x.cp, "Chi phí"]].map(function (c) {
                        return "<i class='" + c[0] + "' style='height:" + Math.max(2, c[1] / max * 100).toFixed(0) + "%' title='Quý " + x.q + " · " + c[2] + ": " + tien(c[1]) + "'></i>"; }).join("") + "</div><small>Quý " + x.q + "</small></div>";
                }).join("") + "</div><div class='blv-so blv-so-nho'><div><small>Thực thu năm</small><b>" + gon(T.tt) + "</b></div><div><small>Chi phí năm</small><b>" + gon(T.cp) + "</b></div><div><small>Chênh lệch</small><b class='" + (T.tt - T.cp < 0 ? "is-am" : "") + "'>" + gon(T.tt - T.cp) + "</b></div></div>");
        }, function (m) { loi($("#blvQuy"), m); });

        // 4. Hồ sơ quyết toán (quyền Hồ sơ dự án)
        goi("/HoSoDuAn/QtApi/hsqt-ds", {}).then(function (r) {
            var p = (r && r.Phieu) || [], dem = [0, 0, 0], thieu = 0;
            p.forEach(function (x) { dem[so(x.TrangThai)] = (dem[so(x.TrangThai)] || 0) + 1; if (so(x.TrangThai) < 2) thieu += so(x.SoConThieu); });
            var ganNhat = p.filter(function (x) { return so(x.TrangThai) < 2; }).slice(0, 4);
            $("#blvHsqt .blv-than").html("<div class='blv-so'><div><small>Đang lập</small><b>" + dem[0] + "</b></div><div><small>Đang quyết toán</small><b>" + dem[1] + "</b></div><div><small>Đã quyết toán</small><b>" + dem[2] + "</b></div></div>" +
                (ganNhat.length ? "<ul class='blv-ds'>" + ganNhat.map(function (x) {
                    return "<li><a href='/HoSoDuAn/QuyetToan?duAnId=" + E(x.DuAnId) + "' title='" + E(x.TenDuAn) + "'>" + E(x.MaDuAn) + " — " + E(x.TenDuAn) + "</a><span>" + (so(x.SoConThieu) ? "thiếu " + so(x.SoConThieu) : "đủ hồ sơ") + "</span></li>";
                }).join("") + "</ul>" : "<div class='blv-rong'>" + (p.length ? "Không có hồ sơ đang xử lý." : "Chưa có phiếu giao nhận hồ sơ quyết toán.") + "</div>") +
                (thieu ? "<div class='blv-ghi'>Còn thiếu tổng " + thieu + " hồ sơ ở các dự án đang lập / đang quyết toán.</div>" : ""));
        }, function (m) { loi($("#blvHsqt"), /quyền/i.test(m) ? "Cần quyền xem «Hồ sơ dự án»." : m); });

        // 5. 10/12/2026 (chấm công công ty Đợt 4): CHẤM CÔNG PHÒNG HÔM NAY — số tóm tắt màn «Hôm nay» (ctytd-tongquan, cùng phạm vi: trưởng phòng → cấp dưới,
        //    ceo / Quản lý chấm công → cả công ty); không quản lý ai / chưa có lệnh trên máy chủ → ẩn khối. Bấm số mở Trang chủ › Chấm công «Hôm nay».
        if (nam === hn.getFullYear()) goi("/ChamCongNhanVien/ChamNhanhApi/ctytd-tongquan", {}).then(function (r) {
            var t = (r && r.The) || {}, ds = (r && r.Goc && r.Goc.Ds) || [], tong = ds.length, lk = "/Home/Index?tab=chamcong";
            if (!tong) { $("#blvChamCong").remove(); return; }
            var o = function (nhan, v, phu, cls) { return "<a href='" + lk + "' class='" + (cls || "") + "'><small>" + nhan + "</small><b>" + so(v).toLocaleString("vi-VN") + "</b><em>" + phu + "</em></a>"; };
            $("#blvChamCong .blv-than").html((r.HeSoNgay === 0 ? "<div class='blv-ghi'><i class='fas fa-umbrella-beach' aria-hidden='true'></i> Hôm nay là ngày nghỉ theo lịch — không tính «chưa chấm».</div>" : "") +
                "<div class='blv-so blv-so-cc'>" + o("Có mặt tại công ty", t.HienDien, "/ " + tong + " người") +
                o("Chưa chấm", t.ChuaCham, so(t.ChoMay) ? so(t.ChoMay) + " chờ máy chấm công" : "đến giờ này", so(t.ChuaCham) ? "is-do" : "") +
                o("Đi muộn", t.DiMuon, so(t.ThieuRa) + " thiếu giờ ra", so(t.DiMuon) ? "is-cam" : "") +
                o("Ngoài văn phòng", t.NgoaiVanPhong, so(t.ChoDuyet) ? so(t.ChoDuyet) + " chờ duyệt" : "làm từ xa · công tác · dự án") + "</div>" +
                (so(t.SaiLech) ? "<div class='blv-ghi'><a href='" + lk + "'>" + so(t.SaiLech) + " sai lệch cần xem (ngoài bán kính, không ảnh…) &rsaquo;</a></div>" : ""));
        }, function () { $("#blvChamCong").remove(); });
        else $("#blvChamCong").remove();
        khaiGio();   // 6. 12/12/2026 Đợt 6: mức độ chi tiết khai giờ theo phòng
        if (!$("#blvCcCss").length) $("<style id='blvCcCss'>").text(".blv-so-cc{grid-template-columns:repeat(2,minmax(0,1fr))}.blv-so-cc>a{display:block;background:var(--bg-color,#f7f9fd);border-radius:10px;padding:8px 10px;min-width:0;min-height:41px}.blv-so-cc a{color:inherit;text-decoration:none;border-radius:var(--sb-bo-o,8px)}.blv-so-cc a:hover{background:rgba(0,0,0,.03)}" +
            ".blv-so-cc a.is-do b{color:var(--color-danger-text,#c62828)}.blv-so-cc a.is-cam b{color:var(--color-warning-text,#b26a00)}").appendTo("head");
    }

    /* 12/12/2026 — ĐỢT 6 rà soát công việc: «MỨC ĐỘ CHI TIẾT KHAI GIỜ» theo phòng (trưởng phòng / ban giám đốc). Chỉ đọc, KHÔNG xếp hạng cá nhân, không tên người.
       Nguồn: /ChamCongNhanVien/ChamNhanhApi/nl-thephong → dbo.sp_CV_NgoaiLe → sp_CV_KhaiGio_ThePhong (DOCUMENTS/DuAn/khaigio_thephong_dot6_12-12.sql).
       Không quản lý ai / chưa có lệnh trên máy chủ → ẩn khối. Chọn tháng trong thẻ (mặc định tháng trước). */
    function khaiGio(thang) {
        var $k = $("#blvKhaiGio"); if (!$k.length) return;
        if (!$("#blvKgCss").length) $("<style id='blvKgCss'>").text(
            ".blv-kg-dau{display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin-bottom:8px;font-size:12.5px;color:var(--font-color,#6b7686)}.blv-kg-dau select{min-height:41px;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:8px;padding:0 8px;background:var(--color-white,#fff);color:var(--text-color,#374151);font-size:13px}" +
            ".blv-kg-so{grid-template-columns:repeat(3,minmax(0,1fr))}.blv-kg-so em{display:block;font-style:normal;font-size:11.5px;color:var(--font-color,#6b7686)}" +
            ".blv-kg-bang{width:100%;border-collapse:collapse;margin-top:10px;font-size:12.5px}.blv-kg-bang th,.blv-kg-bang td{padding:6px 6px;border-bottom:1px solid var(--border-color-grid,#eef1f5);text-align:right;white-space:nowrap}" +
            ".blv-kg-bang th{font-weight:600;color:var(--font-color,#6b7686);background:var(--bg-color,#f7f9fd)}.blv-kg-bang th:first-child,.blv-kg-bang td:first-child{text-align:left;white-space:normal}" +
            ".blv-kg-cuon{overflow-x:auto}@media (max-width:767.98px){.blv-kg-so{grid-template-columns:1fr}}").appendTo("head");
        var hn = new Date(), opt = [];
        for (var i = 1; i <= 6; i++) { var d = new Date(hn.getFullYear(), hn.getMonth() - i + 1, 1), v = d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2); opt.push([v, (d.getMonth() + 1) + "/" + d.getFullYear()]); }
        goi("/ChamCongNhanVien/ChamNhanhApi/nl-thephong", thang ? { Thang: thang } : {}).then(function (r) {
            if (!r) { $k.remove(); return; }
            var t = r.Tong || {}, ph = r.Phong || [];
            var pct = function (v) { return v == null ? "—" : (Math.round(so(v) * 10) / 10).toLocaleString("vi-VN") + "%"; };
            var xu = function (a, b) { if (a == null || b == null) return "tháng trước —"; var c = Math.round((so(a) - so(b)) * 10) / 10; return (c > 0 ? "▲ " : c < 0 ? "▼ " : "") + Math.abs(c).toLocaleString("vi-VN") + " điểm so với tháng trước"; };
            var dau = "<div class='blv-kg-dau'><select aria-label='Tháng'>" + opt.map(function (o) { return "<option value='" + o[0] + "'" + (o[0] === r.Thang ? " selected" : "") + ">Tháng " + o[1] + "</option>"; }).join("") + "</select>" +
                "<span>" + so(t.SoNguoi).toLocaleString("vi-VN") + " người · " + gon(t.TongGio) + " giờ" + (r.DaChiLuong ? " · tháng đã chi lương — chỉ tham khảo" : "") + "</span></div>";
            if (!ph.length) { $k.find(".blv-than").html(dau + "<div class='blv-rong'>Không có dữ liệu</div>"); }
            else $k.find(".blv-than").html(dau +
                "<div class='blv-so blv-kg-so'><div><small>Giờ ở dòng ≤ " + so(r.GioGop) + " giờ</small><b>" + pct(t.PtGioDongNho) + "</b><em>" + xu(t.PtGioDongNho, t.PtGioDongNhoTruoc) + "</em></div>" +
                "<div><small>Việc có mã chuẩn</small><b>" + pct(t.PtViecCoMa) + "</b><em>" + so(t.SoViecCanChon).toLocaleString("vi-VN") + " việc còn cần chọn mã</em></div>" +
                "<div><small>Mục nên xem cùng nhân viên</small><b>" + so(t.LonMo).toLocaleString("vi-VN") + "</b><em>" + so(t.GoiYMo).toLocaleString("vi-VN") + " gợi ý nhỏ người làm tự xem</em></div></div>" +
                (ph.length > 1 || r.ToanCty ? "<div class='blv-kg-cuon'><table class='blv-kg-bang'><thead><tr><th>Phòng</th><th>Người</th><th>Giờ</th><th>Dòng ≤ " + so(r.GioGop) + "h</th><th>Có mã chuẩn</th><th>Cần chọn mã</th><th>Nên xem</th></tr></thead><tbody>" +
                    ph.map(function (x) { return "<tr><td>" + E(x.PhongBan) + "</td><td>" + so(x.SoNguoi) + "</td><td>" + gon(x.TongGio) + "</td><td title='" + E(xu(x.PtGioDongNho, x.PtGioDongNhoTruoc)) + "'>" + pct(x.PtGioDongNho) + "</td><td title='" + E(xu(x.PtViecCoMa, x.PtViecCoMaTruoc)) + "'>" + pct(x.PtViecCoMa) + "</td><td>" + so(x.SoViecCanChon) + "</td><td>" + so(x.LonMo) + "</td></tr>"; }).join("") +
                    "</tbody></table></div>" : "") +
                "<div class='blv-ghi'>Chỉ để theo dõi xu hướng theo phòng — không xếp hạng cá nhân, không ảnh hưởng điểm hay lương. Chọn mã ở <a href='/ThongTinNhanSu/QuyCheKPI?tab=thuvien&rs=gm'>Gán mã việc cũ</a>.</div>");
            $k.find(".blv-kg-dau select").on("change", function () { $k.find(".blv-than").html("<div class='blv-cho'><i class='fas fa-circle-notch fa-spin'></i></div>"); khaiGio(this.value); });
        }, function () { $k.remove(); });
    }

    window.SBBanLamViec = { mount: mount };
})();
