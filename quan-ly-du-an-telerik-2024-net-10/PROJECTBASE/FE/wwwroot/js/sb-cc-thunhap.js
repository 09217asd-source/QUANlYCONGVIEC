/* 11/12/2026 khuya — màn riêng «Chấm công – Thu nhập» (Views/Luong/ChamCongThuNhap.cshtml) theo «Mô tả smartbee» 3.3.2 Thu nhập.
   Chủ dự án: «có 4 loại xem màn hình này: Cá nhân, Trưởng phòng, BGĐ, quản lý tài chính theo thứ tự các hình … mọi người đều xem được cá nhân mình,
   nếu có thêm quyền Trưởng phòng, BGĐ, quản lý tài chính thì xem thêm các màn hình khác theo thẩm quyền».
   Thẩm quyền do BE trả (/Luong/TncnApi/tn-phamvi — BE/Helper/ThuNhapPhamVi.cs, BE kiểm lại từng lệnh):
   · Cá nhân (mọi người, hình 1): thu nhập của chính mình — pl-toi (chỉ tháng đã duyệt / chi trả).
   · Trưởng phòng (người quản lý trực tiếp, hình 2): phòng ban mình quản lý — thu nhập từng người, chọn nhân sự, OT chờ duyệt của phòng.
   · Ban Giám đốc (Cấu hình chung › Ban Giám đốc, hình 3): chi nhân sự toàn công ty theo nhóm NS01–NS04 từng tháng trong năm.
   · Quản lý tài chính (quyền Xem màn lương, hình 4–5): quy trình lương 6 bước + tổng hợp thu nhập toàn công ty theo phòng, OT chờ duyệt.
   Chỉ đọc, không SQL mới, không nhúng màn khác. */
(function (w, $) {
    "use strict";
    var R = document.getElementById("cctn"); if (!R || !$) return;
    var KY = document.getElementById("cctnKy"), XEM = document.getElementById("cctnXem"), NS = document.getElementById("cctnNs"), PB = document.getElementById("cctnPb"),
        NOI = document.getElementById("cctnNoi"), OT = document.getElementById("cctnOtDs"), NAM = document.getElementById("cctnNam"), TABS = document.getElementById("cctnTabs");
    var st = { pv: null, tab: "tong", xem: "canhan", toi: [], hoSo: null, ct: {}, tong: {}, ma: 0 };

    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function n(v) { v = Number(v); return isFinite(v) ? v : 0; }
    function so(v, d) { return n(v).toLocaleString("vi-VN", { minimumFractionDigits: d || 0, maximumFractionDigits: d || 0 }); }
    function dong(v) { return so(v) + " đ"; }
    function gon(v) { var x = Math.abs(n(v)); return x >= 1e9 ? so(n(v) / 1e9, 2) + " tỷ" : x >= 1e6 ? so(n(v) / 1e6, 1) + " tr" : so(v); }
    function pt(a, b) { return n(b) ? so(n(a) * 100 / n(b), 1) + "%" : "—"; }
    function mau(bien, fb) { var v = getComputedStyle(document.documentElement).getPropertyValue(bien).trim(); return v && w.CSS && CSS.supports("color", v) ? v : fb; }
    function hai(x) { return ("0" + x).slice(-2); }
    function rong(t, loi) { return '<div class="ttn-rong' + (loi ? " ttn-loi" : "") + '"><i class="' + (loi ? "fas fa-exclamation-triangle" : "far fa-folder-open") + '" aria-hidden="true"></i> ' + e(t) + "</div>"; }
    function cho() { return '<div class="ttn-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang tải…</div>'; }
    function the(ic, mauK, nhan, gt, phu, title) {
        return '<div class="ttn-k" style="--ttn-k:' + mauK + '"' + (title ? ' title="' + e(title) + '"' : "") + '><i class="' + ic + '" aria-hidden="true"></i><div><small>' + e(nhan) + "</small><b>" + gt + "</b>" + (phu ? "<em>" + phu + "</em>" : "") + "</div></div>";
    }
    function goi(url, d) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify(d || {}) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu."); },
                  function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập — đăng nhập lại." : "Lỗi kết nối máy chủ."); });
    }
    function kyDangChon() { var m = /^(\d{4})-(\d{2})$/.exec(KY.value || ""); return m ? { Nam: +m[1], Thang: +m[2] } : null; }
    function khoangKy(k) { var cuoi = new Date(k.Nam, k.Thang, 0).getDate(); return { TuNgay: k.Nam + "-" + hai(k.Thang) + "-01", DenNgay: k.Nam + "-" + hai(k.Thang) + "-" + hai(cuoi) }; }
    function tongThuNhap(k, them) {
        var ts = $.extend(khoangKy(k), them || {}), khoa = JSON.stringify(ts);
        if (st.tong[khoa]) return $.Deferred().resolve(st.tong[khoa]).promise();
        return goi("/Luong/TncnApi/tong-thu-nhap?sbph=luong", ts).then(function (d) { st.tong[khoa] = d || {}; return st.tong[khoa]; });
    }

    /* ---------- biểu đồ tròn (Kendo 2021.2.511) ---------- */
    function donut(id, ds, tong, nhan) {
        var el = document.getElementById(id); if (!el || !w.kendo || !$.fn.kendoChart) return;
        $(el).kendoChart({
            chartArea: { background: "transparent", margin: 2 }, legend: { visible: false }, transitions: false,
            seriesDefaults: { type: "donut", startAngle: 90 },
            series: [{ data: ds.map(function (x) { return { category: x.ten, value: x.gt, color: x.mau }; }), holeSize: 46, size: 34,
                labels: { visible: true, position: "center", background: "transparent", color: mau("--xl-on", "#fff"), font: "600 11px sans-serif", template: function (x) { return x.percentage >= 0.06 ? so(x.percentage * 100, 1) + "%" : ""; } } }],
            tooltip: { visible: true, template: function (x) { return e(x.category) + ": " + dong(x.value) + " (" + so(x.percentage * 100, 1) + "%)"; } }
        });
        var g = document.createElement("div"); g.className = "ttn-giua"; g.innerHTML = "<b>" + gon(tong) + "</b><small>" + e(nhan || "Tổng thu nhập") + "</small>"; el.appendChild(g);
    }

    /* ---------- dòng đầu: người đang xem ---------- */
    function dauNguoi(ten, phu) {
        var chu = (String(ten || "?").trim().split(/\s+/).pop() || "?").charAt(0);
        return '<div class="cctn-nguoi"><div class="cctn-av" aria-hidden="true">' + e(chu) + '</div><div><b>' + e(ten || "—") + "</b><small>" + e(phu || "") + "</small></div></div>";
    }
    function bangTn(nhomDs, tong, nhan, tieuDe) {
        // 13/12/2026 (hình 2): cột «Ghi chú» khi có dòng kèm ghi chú (z[2]) — STT A/B/C/D · Khoản mục · Số tiền · Ghi chú
        var coGc = nhomDs.some(function (g) { return g.ds.some(function (z) { return z[2]; }); }), gc = function (z) { return coGc ? '<td class="ttn-tn-gc">' + e(z && z[2] || "") + "</td>" : ""; };
        var hang = nhomDs.filter(function (g) { return g.ds.length || g.am; }).map(function (g, i) {
            var t = g.ds.reduce(function (s, z) { return s + n(z[1]); }, 0);
            return '<tr class="ttn-tn-nhom"><th scope="rowgroup">' + String.fromCharCode(65 + i) + ". " + e(g.ten) + '</th><td class="' + (g.am ? "ttn-am" : "") + '">' + (g.am && t ? "−" : "") + so(t) + "</td>" + (coGc ? "<td></td>" : "") + "</tr>" +
                g.ds.map(function (z) { return '<tr><td class="ttn-tn-con">' + e(z[0]) + '</td><td class="' + (g.am ? "ttn-am" : "") + '">' + (g.am && n(z[1]) ? "−" : "") + so(z[1]) + "</td>" + gc(z) + "</tr>"; }).join("");
        }).join("");
        return '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-list-ul" aria-hidden="true"></i>' + e(tieuDe) + '</h2></div>' +
            '<div class="ttn-cuon"><table class="ttn-bang ttn-bang--tn' + (coGc ? " tnh-co-gc" : "") + '"><thead><tr><th scope="col">Khoản mục</th><th scope="col">Số tiền (đ)</th>' + (coGc ? '<th scope="col">Ghi chú</th>' : "") + "</tr></thead><tbody>" + hang + "</tbody>" +
            '<tfoot><tr class="tnh-thucnhan"><th scope="row">Thực nhận</th><td>' + so(nhan) + "</td>" + (coGc ? "<td></td>" : "") + "</tr></tfoot></table></div></section>";
    }
    function khoiCoCau(id, coCau, tong) {
        return '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-chart-pie" aria-hidden="true"></i>Cơ cấu thu nhập</h2></div>' +
            (coCau.length ? '<div class="ttn-donut ttn-donut--nho"><div class="ttn-bd ttn-bd--nho" id="' + id + '"></div><ul class="ttn-chu">' +
                coCau.map(function (z) { return '<li><i style="background:' + z.mau + '" aria-hidden="true"></i><span>' + e(z.ten) + "</span><b>" + so(z.gt) + " đ (" + pt(z.gt, tong) + ")</b></li>"; }).join("") + "</ul></div>"
                : rong("Không có dữ liệu")) + "</section>";
    }

    /* ---------- tab trong màn (cá nhân / trưởng phòng): lọc bảng chi tiết theo tab ---------- */
    function locTab(nhom) {
        if (st.tab === "luong") return nhom.filter(function (g) { return g.ten !== "Tiền công"; });
        if (st.tab === "cong") return nhom.filter(function (g) { return g.ten === "Tiền công"; });
        if (st.tab === "bh") return nhom.map(function (g) { return g.am ? { ten: "Bảo hiểm người lao động đóng", am: true, ds: g.ds.filter(function (z) { return /bảo hiểm/i.test(z[0]); }) } : null; }).filter(Boolean);
        return nhom;
    }
    function tieuDeTab() { return { luong: "Tiền lương", cong: "Tiền công", bh: "Bảo hiểm" }[st.tab] || "Chi tiết thu nhập"; }

    /* ---------- CÁ NHÂN — của tôi (pl-toi CT: chi tiết đã duyệt / chi trả) ----------
       13/12/2026 «Thu nhập» hình 1: Theo tháng / Luỹ kế năm (cộng các tháng đã duyệt / chi trả từ tháng 1 tới kỳ đang chọn),
       Dự án (chỉ tiền công thời vụ có gắn dự án — lương / thưởng không chia theo dự án), giờ OT đã duyệt (ot-ds của chính mình), ngày chi trả, cột Ghi chú. */
    function thangCuaToi(k) {
        return st.lk ? st.toi.filter(function (z) { return z.Nam === k.Nam && z.Thang <= k.Thang; }).sort(function (a, b) { return a.Thang - b.Thang; })
                     : st.toi.filter(function (z) { return z.Nam === k.Nam && z.Thang === k.Thang; });
    }
    function ctThang(x) {
        var khoa = x.Nam + "-" + x.Thang;
        return st.ct[khoa] ? $.Deferred().resolve(st.ct[khoa]).promise() : goi("/Luong/TncnApi/pl-toi", { HanhDong: "CT", Nam: x.Nam, Thang: x.Thang }).then(function (d) { st.ct[khoa] = d || {}; return st.ct[khoa]; });
    }
    function otThang(x) {   // giờ OT của chính mình (không đọc được → coi như không có, không chặn màn)
        var khoa = "ot" + x.Nam + "-" + x.Thang;
        if (st.ct[khoa]) return $.Deferred().resolve(st.ct[khoa]).promise();
        return goi("/Luong/TncnApi/ot-ds?sbph=luong", { Nam: x.Nam, Thang: x.Thang, TkId: R.getAttribute("data-tk") || "" })
            .then(function (d) { st.ct[khoa] = (d && d.Ds) || []; return st.ct[khoa]; }, function () { return $.Deferred().resolve([]); });
    }
    function veToi(k) {
        var ds = thangCuaToi(k), h = st.hoSo || {};
        if (!ds.length) { hien("cctnDaO", false); NOI.innerHTML = dauNguoi(h.HoTen, [h.MaNhanSu, h.ChucVu].filter(Boolean).join(" · ")) + rong(st.toi.length ? "Tháng " + hai(k.Thang) + "/" + k.Nam + " chưa duyệt / chi trả lương cho bạn — chọn kỳ khác." : (h.MaNhanSu ? "Chưa có tháng lương nào đã duyệt / chi trả cho bạn." : "Tài khoản chưa gắn hồ sơ nhân sự — liên hệ phòng nhân sự.")); return; }
        var ma = ++st.ma;
        NOI.innerHTML = cho();
        $.when.apply($, ds.map(ctThang).concat(ds.map(otThang))).then(function () {
            if (ma !== st.ma) return;
            var r = [].slice.call(arguments);
            veToiCt(k, ds, r.slice(0, ds.length), r.slice(ds.length));
        }, function (m) { if (ma === st.ma) NOI.innerHTML = rong(m, true); });
    }
    function veToiCt(k, dsThang, cts, ots) {
        var m = {}, thu = [];
        function cong(nhom, ten, gt, gc) { var kk = nhom + "|" + ten; if (!m[kk]) { m[kk] = { nhom: nhom, ten: ten, gt: 0, gc: [] }; thu.push(kk); } m[kk].gt += n(gt); if (gc && m[kk].gc.indexOf(gc) < 0) m[kk].gc.push(gc); }
        var ngayCong = 0, ngayChuan = 0, gioHC = 0, gioOT = 0, gioOTCho = 0, ngayChi = "", duAnDs = {}, da = document.getElementById("cctnDa").value;
        cts.forEach(function (d, i) {
            var l = d.Luong, kh = d.Khoan, tv = d.ThoiVu || [], sum = 0;
            (tv || []).forEach(function (z) { if (z.DuAn) duAnDs[z.DuAn] = 1; if (z.NgayChi && z.NgayChi > ngayChi) ngayChi = z.NgayChi; });
            if (!da && l) {
                var pc = n(l.PhuCapAnTrua) + n(l.PhuCapXangXe) + n(l.PhuCapDienThoai) + n(l.PhuCapCongTacPhiThuongXuyen) + n(l.PhuCapDocHai) + n(l.PhuCapChuyenCan) + n(l.PhuCapKhac);
                ngayCong += n(l.SoNgayCongThucTe); ngayChuan += n(l.SoNgayCongChuan); gioHC += n(l.SoNgayCongThucTe) * 8;
                cong("A", "Lương cơ bản (theo ngày công)", l.LuongTheoNgayCong, "Theo HĐLĐ / quá trình thâm niên");
                cong("A", "Phụ cấp", pc, "ăn trưa, xăng xe, điện thoại, công tác…");
                cong("B", "Công làm thêm – OT", l.OvertimeAmount, "giờ OT đã duyệt × đơn giá");
                cong("C", "Thưởng hiệu quả công việc (KPI)", l.KpiAmount, "theo điểm KPI tháng");
                cong("C", "Thưởng khác", l.ThuongKhac);
                var lech = n(l.TongThuNhap) - n(l.LuongTheoNgayCong) - pc - n(l.OvertimeAmount) - n(l.KpiAmount) - n(l.ThuongKhac);
                if (Math.abs(lech) >= 1) cong("A", "Điều chỉnh khác", lech, "chênh lệch bảng lương");
                cong("D", "Bảo hiểm (BHXH, BHYT, BHTN)", l.TongBaoHiemNlD, "người lao động đóng");
                cong("D", "Thuế TNCN", l.ThueTncn);
                cong("D", "Tạm ứng lương", l.TamUng);
                cong("D", "Khấu trừ khác", l.KhauTruKhac);
                var kt = n(l.TongBaoHiemNlD) + n(l.ThueTncn) + n(l.TamUng) + n(l.KhauTruKhac), lech2 = (n(l.TongThuNhap) - n(l.ThucLinh)) - kt;
                if (Math.abs(lech2) >= 1) cong("D", "Giảm trừ khác", lech2);
            }
            if (!da && kh) {
                gioHC += n(kh.SoNgayCong) * 8;
                cong("B", "Tiền công khoán", n(kh.ThanhTien) + n(kh.NgayNghiTangThem), "theo ngày công khoán / CTV");
                var gk = n(kh.ThanhTien) + n(kh.NgayNghiTangThem) - n(kh.TongThucLanh); if (Math.abs(gk) >= 1) cong("D", "Tạm ứng / giảm trừ tiền công khoán", gk);
            }
            var tvL = tv.filter(function (z) { return !da || z.DuAn === da; });
            if (tvL.length) {
                cong("B", da ? "Tiền công dự án " + da : "Tiền công thời vụ", tvL.reduce(function (s, z) { return s + n(z.ThanhTien || z.ThucNhan); }, 0), tvL.length + " lần chi");
                var gt = tvL.reduce(function (s, z) { return s + n(z.ThanhTien || z.ThucNhan) - n(z.ThucNhan); }, 0); if (Math.abs(gt) >= 1) cong("D", "Thuế / giảm trừ tiền công", gt);
            }
            (ots[i] || []).forEach(function (z) { if (z.TrangThai === "DUYET") gioOT += n(z.Gio); else gioOTCho += n(z.Gio); });
        });
        // ô chọn dự án: chỉ hiện khi có tiền công gắn dự án
        var dsDa = Object.keys(duAnDs).sort(function (a, b) { return a.localeCompare(b, "vi"); }), oDa = document.getElementById("cctnDa");
        oDa.innerHTML = '<option value="">Tất cả</option>' + dsDa.map(function (x) { return '<option value="' + e(x) + '">' + e(x) + "</option>"; }).join("");
        oDa.value = dsDa.indexOf(da) >= 0 ? da : ""; hien("cctnDaO", dsDa.length > 0);
        var nhomDs = { A: [], B: [], C: [], D: [] };
        thu.forEach(function (kk) { var z = m[kk]; if (Math.abs(z.gt) >= 1) nhomDs[z.nhom].push([z.ten, z.gt, z.gc.join("; ")]); });
        var sum = function (a) { return a.reduce(function (s, z) { return s + n(z[1]); }, 0); };
        var A = nhomDs.A, B = nhomDs.B, C = nhomDs.C, D = nhomDs.D;
        if (ngayChuan && A.length) A[0][2] = "Theo HĐLĐ · " + so(ngayCong, 1).replace(/,0$/, "") + "/" + so(ngayChuan, 1).replace(/,0$/, "") + " ngày công";
        if (gioOT) B.forEach(function (z) { if (z[0] === "Công làm thêm – OT") z[2] = so(gioOT, 1).replace(/,0$/, "") + " giờ OT đã duyệt"; });
        var tA = sum(A), tB = sum(B), tC = sum(C), tD = sum(D), tong = tA + tB + tC, nhan = tong - tD, c = mau("--primary-color", "#2563eb");
        var coCau = [{ ten: "Tiền lương", gt: tA, mau: mau("--chart-1", "#4B69BD") }, { ten: "Tiền công", gt: tB, mau: mau("--chart-2", "#8A70C1") }, { ten: "Thưởng / khác", gt: tC, mau: mau("--chart-3", "#50A0AE") }].filter(function (z) { return z.gt > 0; });
        var cuoi = dsThang[dsThang.length - 1], d0 = cts[cts.length - 1] || {}, h = st.hoSo || {};
        var thg = st.lk ? "luỹ kế T" + dsThang[0].Thang + " – T" + cuoi.Thang + "/" + cuoi.Nam + " (" + dsThang.length + " tháng)" : "tháng " + hai(cuoi.Thang) + "/" + cuoi.Nam;
        var phieu = (st.dong || []).filter(function (g) { return g.Nam === cuoi.Nam && g.Thang === cuoi.Thang; })[0];
        var ngay = function (s) { return s ? String(s).slice(0, 10).split("-").reverse().join("/") : ""; };
        var phuTT = ngayChi ? "Ngày chi trả: " + ngay(ngayChi) : phieu && phieu.NgayGui ? "Phiếu lương gửi " + ngay(phieu.NgayGui) : (cuoi.PhieuId ? "đã phát phiếu lương" : "chưa phát phiếu lương");
        NOI.innerHTML =
            dauNguoi(d0.HoTen || h.HoTen, [d0.MaNhanSu || h.MaNhanSu, d0.ChucVu || h.ChucVu].filter(Boolean).join(" · ")) +
            '<div class="ttn-the ttn-the--toi tnh-the4">' +
            the("fas fa-coins", c, "Tổng thu nhập", dong(tong), "", "Tiền lương + tiền công + thưởng trước khấu trừ") +
            the("fas fa-minus-circle", mau("--color-danger", "#dc2626"), "Tổng khấu trừ", dong(tD), "", "Bảo hiểm, thuế TNCN, tạm ứng, khấu trừ khác") +
            the("fas fa-hand-holding-usd", mau("--color-warning", "#d97706"), "Thực nhận", dong(nhan)) +
            the("far fa-check-circle", mau("--color-success", "#16a34a"), "Trạng thái chi trả", st.lk ? "Đã duyệt / chi trả " + dsThang.length + " tháng" : "Đã duyệt / chi trả", phuTT) +
            "</div>" +
            '<div class="ttn-luoi ttn-luoi--toi">' +
            bangTn(locTab([{ ten: "Tiền lương", ds: A }, { ten: "Tiền công", ds: B }, { ten: "Thưởng / khác", ds: C }, { ten: "Khấu trừ", ds: D, am: true }]), tong, nhan, tieuDeTab() + " " + thg) +
            '<div class="ttn-cot">' + khoiCoCau("cctnBd", coCau, tong) +
            '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="far fa-clock" aria-hidden="true"></i>Thông tin công</h2></div><div class="ttn-the ttn-the--cong">' +
            the("far fa-calendar-check", c, "Công HC", gioHC ? so(gioHC, 1).replace(/,0$/, "") + " <small>giờ</small>" : "—", ngayCong ? so(ngayCong, 1).replace(/,0$/, "") + " ngày công" : "") +
            the("far fa-clock", c, "Công OT", so(gioOT, 1).replace(/,0$/, "") + " <small>giờ</small>", gioOTCho ? "+ " + so(gioOTCho, 1).replace(/,0$/, "") + " giờ chờ duyệt" : "đã duyệt") +
            "</div></section>" +
            '<div class="ttn-toi-nut">' +
            '<a class="btn btn-light ttn-nut" href="/Home/Index?tab=luongtoi&nam=' + cuoi.Nam + "&thang=" + cuoi.Thang + '"><i class="fas fa-file-pdf" aria-hidden="true"></i><span>Tải phiếu lương (PDF)</span></a>' +
            '<a class="btn btn-light ttn-nut" href="/Home/Index?tab=congtoi"><i class="far fa-comment-dots" aria-hidden="true"></i><span>Đề nghị rà soát</span></a>' +
            "</div></div></div>" +
            (da ? '<p class="ttn-phu"><i class="fas fa-info-circle" aria-hidden="true"></i> Lọc theo dự án chỉ gồm tiền công của dự án; tiền lương, thưởng, bảo hiểm không chia theo dự án.</p>' : "");
        if (coCau.length) donut("cctnBd", coCau, tong);
    }

    /* ---------- CÁ NHÂN — người khác (quản lý; tong-thu-nhap lọc 1 nhân sự, chỉ số tổng hợp) ---------- */
    function veNguoi(k, nsId) {
        // 13/12/2026 «Thu nhập» hình 2: thẻ người (mã – tên, phòng, nhóm), Theo tháng / Luỹ kế năm, bảng STT · Khoản mục · Số tiền · Ghi chú, Thống kê công OT.
        var ma = ++st.ma; NOI.innerHTML = cho();
        var pb = !toanCty() && pbCuaNs(nsId) ? pbCuaNs(nsId) : "", cuoiTh = khoangKy(k).DenNgay;
        var them = $.extend({ NhanSuId: nsId }, pb ? { PhongBanId: pb } : {}, st.lk ? { TuNgay: k.Nam + "-01-01", DenNgay: cuoiTh } : {});
        var ot = goi("/Luong/TncnApi/ot-ds?sbph=luong", $.extend({ Nam: k.Nam, Thang: k.Thang }, pb ? { PhongBanId: pb } : {})).then(function (d) { return (d && d.Ds) || []; }, function () { return $.Deferred().resolve(null); });
        $.when(tongThuNhap(k, them), ot).then(function (d, otDs) {
            if (ma !== st.ma) return;
            var idT = String(nsId).toLowerCase(), t = d.Tong || {}, c = mau("--primary-color", "#2563eb");
            var nv = (d.DsNhanSu || []).filter(function (x) { return String(x.Id).toLowerCase() === idT; })[0] || {};
            var cn = (d.CaNhan || []).filter(function (x) { return String(x.Id).toLowerCase() === idT; })[0] || {};
            var tenNhom = {}; (d.Nhom || []).forEach(function (g) { tenNhom[g.Ma] = g.Ten; });
            var thuong = n(t.Thuong), luong = n(t.ThuNhap) - thuong, nhan = n(t.ThucNhan), kt = n(t.GiamTru);
            var gioOT = 0, gioCho = 0; (otDs || []).filter(function (z) { return nv.Ma && z.MaNhanSu === nv.Ma; }).forEach(function (z) { if (z.TrangThai === "DUYET") gioOT += n(z.Gio); else gioCho += n(z.Gio); });
            var thg = st.lk ? "luỹ kế T1 – T" + k.Thang + "/" + k.Nam : "tháng " + hai(k.Thang) + "/" + k.Nam;
            var coCau = [{ ten: "Lương, tiền công", gt: luong, mau: mau("--chart-1", "#4B69BD") }, { ten: "Thưởng", gt: thuong, mau: mau("--chart-3", "#50A0AE") }].filter(function (z) { return z.gt > 0; });
            var phu = [nv.Ma || cn.Ma, cn.PhongBan, cn.Nhom ? cn.Nhom + (tenNhom[cn.Nhom] ? " · " + tenNhom[cn.Nhom] : "") : ""].filter(Boolean).join(" · ");
            NOI.innerHTML = dauNguoi(nv.HoTen || cn.HoTen || NS.options[NS.selectedIndex].text, phu) +
                (!n(t.ThuNhap) && !kt ? rong("Không có thu nhập " + thg + ".") :
                '<div class="ttn-the ttn-the--toi tnh-the4">' +
                the("fas fa-coins", c, "Tổng thu nhập", dong(t.ThuNhap)) + the("fas fa-minus-circle", mau("--color-danger", "#dc2626"), "Tổng khấu trừ", dong(kt)) +
                the("fas fa-hand-holding-usd", mau("--color-warning", "#d97706"), "Thực nhận", dong(nhan), pt(nhan, t.ThuNhap) + " tổng thu nhập") +
                the("far fa-check-circle", mau("--color-success", "#16a34a"), "Trạng thái chi trả", "Đã chốt", n(cn.SoThang) > 1 ? so(cn.SoThang) + " tháng có thu nhập" : "theo bảng lương / chi trả đã chốt") + "</div>" +
                '<div class="ttn-luoi ttn-luoi--toi">' +
                bangTn(st.tab === "bh" ? [{ ten: "Bảo hiểm người lao động đóng", am: true, ds: [["Bảo hiểm (BHXH, BHYT, BHTN)", t.BH, "người lao động đóng"]] }]
                     : [{ ten: "Lương, tiền công", ds: [["Lương, tiền công, phụ cấp", luong, "Theo HĐLĐ / bảng lương, lương khoán, thời vụ"]] }, { ten: "Thưởng", ds: thuong ? [["KPI + thưởng khác", thuong, "theo điểm KPI"]] : [] },
                        { ten: "Khấu trừ", am: true, ds: [["Bảo hiểm (BHXH, BHYT, BHTN)", t.BH, "người lao động đóng"], ["Thuế TNCN", t.Thue, ""], ["Khấu trừ khác", t.Khac2, "tạm ứng, khấu trừ khác"]].filter(function (z) { return n(z[1]); }) }],
                       n(t.ThuNhap), nhan, "Chi tiết thu nhập – " + (nv.Ma || cn.Ma || nv.HoTen || "") + " (" + thg + ")") +
                '<div class="ttn-cot">' + khoiCoCau("cctnBd", coCau, n(t.ThuNhap)) +
                (otDs ? '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="far fa-clock" aria-hidden="true"></i>Thống kê công tháng ' + hai(k.Thang) + "/" + k.Nam + '</h2></div><div class="ttn-the ttn-the--cong">' +
                    the("far fa-clock", c, "Công OT", so(gioOT, 1).replace(/,0$/, "") + " <small>giờ</small>", gioCho ? "+ " + so(gioCho, 1).replace(/,0$/, "") + " giờ chờ duyệt" : "đã duyệt") + "</div></section>" : "") +
                '<button type="button" class="btn btn-light ttn-nut" data-cctn-ve-phong><i class="fas fa-arrow-left" aria-hidden="true"></i><span>Về danh sách phòng</span></button>' +
                (!st.pv.TaiChinh ? "" : '<a class="btn btn-light ttn-nut" href="/Luong/TongThuNhap?sbph=luong&bang=canhan&ns=' + encodeURIComponent(nsId) + "&" + $.param(khoangKy(k)).replace("TuNgay", "tu").replace("DenNgay", "den") + '"><i class="fas fa-chart-bar" aria-hidden="true"></i><span>Báo cáo tổng thu nhập</span></a>' +
                    '<a class="btn btn-light ttn-nut" href="/Luong/ChamCongThang?sbph=luong"><i class="far fa-calendar-check" aria-hidden="true"></i><span>Xem chi tiết công</span></a>') +
                "</div></div>");
            if (coCau.length) donut("cctnBd", coCau, n(t.ThuNhap));
        }, function (m) { if (ma === st.ma) NOI.innerHTML = rong(m, true); });
    }

    /* ---------- TRƯỞNG PHÒNG (hình 2): thu nhập từng người của phòng ban mình quản lý (tong-thu-nhap PhongBanId bắt buộc — BE kiểm phạm vi) ---------- */
    function veTruongPhong(k) {
        var ma = ++st.ma; NOI.innerHTML = cho();
        if (!PB.value) { NOI.innerHTML = rong("Chọn phòng ban."); return; }
        tongThuNhap(k, { PhongBanId: PB.value }).then(function (d) {
            if (ma !== st.ma) return;
            var t = d.Tong || {}, c = mau("--primary-color", "#2563eb"), ds = d.CaNhan || [], ten = PB.options[PB.selectedIndex].text;
            var hang = ds.map(function (x, i) {
                return "<tr class='cctn-dong' data-ns='" + e(x.Id) + "' tabindex='0' title='Xem chi tiết người này'><td class='c'>" + (i + 1) + "</td><td class='pb'><b>" + e(x.HoTen) + "</b><small class='cctn-ma'>" + e(x.Ma || "") + "</small></td><td class='c'>" + e(x.Nhom || "") +
                    "</td><td class='s'>" + so(x.ThuNhap) + "</td><td class='s'>" + so(x.GiamTru) + "</td><td class='s'><b>" + so(x.ThucNhan) + "</b></td></tr>";
            }).join("");
            NOI.innerHTML =
                '<div class="ttn-the ttn-the--toi">' +
                the("fas fa-users", c, "Số nhân sự", so(t.SoNguoi), e(ten)) + the("fas fa-coins", c, "Tổng thu nhập", dong(t.ThuNhap)) +
                the("fas fa-wallet", c, "Tổng khấu trừ", dong(t.GiamTru)) + the("fas fa-hand-holding-usd", c, "Thực nhận", dong(t.ThucNhan), pt(t.ThucNhan, t.ThuNhap) + " tổng thu nhập") + "</div>" +
                '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-user-friends" aria-hidden="true"></i>Thu nhập nhân sự ' + e(ten) + " — tháng " + hai(k.Thang) + "/" + k.Nam + "</h2></div>" +
                (ds.length ? '<div class="ttn-cuon"><table class="ttn-bang"><thead><tr><th>STT</th><th>Họ và tên</th><th>Nhóm</th><th>Tổng thu nhập (đ)</th><th>Khấu trừ (đ)</th><th>Thực nhận (đ)</th></tr></thead><tbody>' + hang +
                    "</tbody><tfoot><tr><td></td><td>Tổng cộng (" + so(t.SoNguoi) + " người)</td><td></td><td class='s'>" + so(t.ThuNhap) + "</td><td class='s'>" + so(t.GiamTru) + "</td><td class='s'>" + so(t.ThucNhan) + "</td></tr></tfoot></table></div>"
                    : rong("Không có thu nhập trong tháng " + hai(k.Thang) + "/" + k.Nam + ".")) + "</section>";
        }, function (m) { if (ma === st.ma) NOI.innerHTML = rong(m, true); });
    }

    /* ---------- QUẢN LÝ TÀI CHÍNH (hình 4–5): quy trình lương 6 bước (lối vào màn sẵn có) + thu nhập toàn công ty theo phòng ban ---------- */
    /* ---------- tab «Quản lý tiền lương» (chỉ quản lý tài chính / TK KT): quy trình lương 6 bước theo hình 4 — mỗi bước gọi các màn gốc sẵn có (link, không nhúng) ---------- */
    var SL = "/Luong/SoLuong?sbph=luong&sheet=";
    var BUOC = [
        ["fas fa-sliders-h", "Thiết lập tiền lương", "Khai báo danh mục và quy tắc tính lương", [
            ["fas fa-layer-group", "Danh mục lương", "bậc, hệ số, mức lương", "/Luong/ThangLuongCaNhan?sbph=luong"],
            ["fas fa-coins", "Danh mục phụ cấp", "ăn trưa, xăng xe, trách nhiệm…", "/Luong/PPCChiaMuc?sbph=luong"],
            ["fas fa-shield-alt", "Danh mục khấu trừ", "BHXH, BHYT, BHTN, thuế TNCN", SL + "tlbh"],
            ["fas fa-cogs", "Quy tắc & công thức tính lương", "cấu hình lương tháng", SL + "chl"],
            ["fas fa-users", "Nhóm nhân sự", "NS01, NS02, NS03, NS04", SL + "nhansu"],
            ["fas fa-tags", "Định mức, đơn giá", "mức lương cơ sở, quá trình thâm niên", "/Luong/MucLuongCoSo?sbph=luong"]]],
        ["far fa-calendar-check", "Kiểm tra dữ liệu chấm công", "Tổng hợp, rà soát công HC, OT, nghỉ việc", [
            ["far fa-calendar-check", "Bảng chấm công tháng", "công HC, đi muộn, nghỉ, sai lệch", "/Luong/ChamCongThang?sbph=luong"],
            ["fas fa-business-time", "Giờ công", "giờ công theo công việc", "/Luong/PGioCong?sbph=luong"],
            ["far fa-clock", "Giờ công OT", "OT đã khai, chờ duyệt", "/Luong/GioOT?sbph=luong"],
            ["fas fa-chart-line", "Thống kê giờ công", "theo người, theo kỳ", SL + "giocong"]]],
        ["fas fa-calculator", "Tính lương", "Tự động tính lương, phụ cấp, bảo hiểm, tạm ứng", [
            ["fas fa-file-invoice-dollar", "Lương chính thức", "bảng NS 3341", SL + "ns3341"],
            ["far fa-credit-card", "Lương CTV / khoán", "tiền công cộng tác viên", SL + "ctv"],
            ["fas fa-user-clock", "Thời vụ", "tiền công thời vụ", SL + "thoivu"],
            ["fas fa-hourglass-half", "Phụ cấp thêm giờ", "tiền OT", SL + "themgio"],
            ["fas fa-hand-holding-usd", "Tạm ứng", "khấu trừ tạm ứng", "/Luong/PTamUng?sbph=luong"],
            ["fas fa-shield-alt", "Bảo hiểm", "trích nộp BH", "/Luong/PBaoHiem?sbph=luong"]]],
        ["fas fa-edit", "Kiểm tra & điều chỉnh", "Rà soát kết quả tính lương, điều chỉnh (nếu có)", [
            ["fas fa-random", "Biến động nhân sự", "tham số tính lương thay đổi", SL + "biendong"],
            ["fas fa-history", "Nhật ký thay đổi", "lịch sử điều chỉnh, phục hồi", SL + "nhatky"],
            ["fas fa-wallet", "Lương khoán", "khoán tháng, CTV", "/Luong/LuongKhoan?sbph=luong"]]],
        ["far fa-check-circle", "Duyệt bảng lương", "Trình và phê duyệt theo quy trình", [
            ["far fa-check-circle", "Bảng lương tháng", "trình / duyệt / trả lại", "/Luong/BangLuongThang?sbph=luong"],
            ["fas fa-user-check", "Duyệt trong Sổ lương", "đang chờ bạn duyệt", SL + "ns3341&duyet=1"]]],
        ["fas fa-file-export", "Xuất báo cáo & thanh toán", "Xuất bảng lương, file chuyển khoản, báo cáo tổng hợp", [
            ["fas fa-university", "Thanh toán lương", "lập lệnh / file chuyển khoản", "/Luong/ChiLuongThang?sbph=luong"],
            ["far fa-file-alt", "Phiếu lương", "chi tiết từng nhân sự", SL + "phieu"],
            ["fas fa-building", "Tổng hợp theo phòng ban", "chi phí theo phòng", SL + "phong"],
            ["fas fa-chart-pie", "Tổng chi theo nhóm", "NS01, NS02, NS03, NS04", "/Luong/TongThuNhap?sbph=luong"],
            ["fas fa-shield-alt", "Bảng kê BHXH, BHYT, BHTN", "trích nộp bảo hiểm", SL + "bhxh"],
            ["fas fa-balance-scale", "Báo cáo quản trị", "tổng hợp chi phí, hạch toán", SL + "tongcp"]]]
    ];
    function veQuanLy(k) {
        var ma = ++st.ma, b = st.buoc || 0, x = BUOC[b], c = mau("--primary-color", "#2563eb");
        NOI.innerHTML = '<ol class="cctn-buoc cctn-buoc--chon" role="tablist">' + BUOC.map(function (z, i) {
                return '<li><button type="button" role="tab" data-buoc="' + i + '" aria-selected="' + (i === b) + '"><span class="cctn-buoc-so">' + (i + 1) + '/6</span><i class="' + z[0] + '" aria-hidden="true"></i><b>' + e(z[1]) + "</b></button></li>"; }).join("") + "</ol>" +
            '<div class="ttn-the ttn-the--toi" id="cctnQlThe">' + cho() + "</div>" +
            '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="' + x[0] + '" aria-hidden="true"></i>' + (b + 1) + "/6 · " + e(x[1]) + ' <small class="ttn-phu">' + e(x[2]) + "</small></h2></div>" +
            '<div class="cctn-ql-o">' + x[3].map(function (o) { return '<a href="' + o[3] + '"><i class="' + o[0] + '" aria-hidden="true"></i><b>' + e(o[1]) + "</b><small>" + e(o[2]) + "</small></a>"; }).join("") + "</div>" +
            '<div class="cctn-ql-chuyen">' + (b > 0 ? '<button type="button" class="btn btn-light ttn-nut" data-buoc="' + (b - 1) + '"><i class="fas fa-arrow-left" aria-hidden="true"></i><span>Bước trước</span></button>' : "<span></span>") +
                (b < 5 ? '<button type="button" class="btn btn-light ttn-nut" data-buoc="' + (b + 1) + '"><span>Bước tiếp</span><i class="fas fa-arrow-right" aria-hidden="true"></i></button>' : "") + "</div></section>";
        if (w.sbAnKhongQuyen) try { w.sbAnKhongQuyen.quet(); } catch (er) { }
        tongThuNhap(k).then(function (d) {
            if (ma !== st.ma) return; var t = (d && d.Tong) || {};
            document.getElementById("cctnQlThe").innerHTML =
                the("fas fa-users", c, "Số nhân sự tháng " + hai(k.Thang) + "/" + k.Nam, so(t.SoNguoi || ((d && d.CaNhan) || []).length)) +
                the("fas fa-coins", mau("--color-warning", "#d97706"), "Tổng thu nhập", so(t.ThuNhap) + " đ") +
                the("fas fa-minus-circle", mau("--color-danger", "#dc2626"), "Tổng khấu trừ", so(t.GiamTru) + " đ") +
                the("fas fa-wallet", mau("--color-success", "#16a34a"), "Thực chi", so(t.ThucNhan) + " đ");
        }, function () { var o = document.getElementById("cctnQlThe"); if (o && ma === st.ma) o.innerHTML = ""; });
    }
    function veTheoPhong(k) {   // phạm vi Phòng, «Tất cả» (BGĐ / tài chính): thu nhập toàn công ty theo phòng ban
        var ma = ++st.ma, o = NOI; NOI.innerHTML = cho();
        tongThuNhap(k).then(function (d) {
            if (ma !== st.ma) return;
            var t = d.Tong || {}, c = mau("--primary-color", "#2563eb"), ds = (d.TheoPhong || []).slice().sort(function (a, b) { return n(b.ThuNhap) - n(a.ThuNhap); });
            var hang = ds.map(function (x, i) { return "<tr" + (x.PhongBanId ? " class='cctn-dong' data-pb='" + e(x.PhongBanId) + "' tabindex='0' title='Xem từng người của phòng'" : "") + "><td class='c'>" + (i + 1) + "</td><td class='pb'>" + e(x.Ten || "Chưa có phòng ban") + "</td><td class='s'>" + so(x.SoNguoi) + "</td><td class='s'>" + so(x.ThuNhap) + "</td><td class='s'>" + so(x.ThucNhan) + "</td><td class='s'>" + pt(x.ThuNhap, t.ThuNhap) + "</td></tr>"; }).join("");
            if (ma !== st.ma) return;
            o.innerHTML =
                '<div class="ttn-the ttn-the--toi">' +
                the("fas fa-users", c, "Số nhân sự", so(t.SoNguoi)) + the("fas fa-coins", c, "Tổng thu nhập", dong(t.ThuNhap)) +
                the("fas fa-wallet", c, "Tổng khấu trừ", dong(t.GiamTru)) + the("fas fa-hand-holding-usd", c, "Thực nhận", dong(t.ThucNhan), pt(t.ThucNhan, t.ThuNhap) + " tổng thu nhập") + "</div>" +
                '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-building" aria-hidden="true"></i>Thu nhập theo phòng ban — tháng ' + hai(k.Thang) + "/" + k.Nam + '</h2>' +
                '<span class="cctn-lk"><a href="/Luong/BangLuongThang?sbph=luong">Bảng thanh toán tiền lương</a> · <a href="/Luong/TongThuNhap?sbph=luong&tu=' + khoangKy(k).TuNgay + "&den=" + khoangKy(k).DenNgay + '">Báo cáo tổng thu nhập</a></span></div>' +
                (ds.length ? '<div class="ttn-cuon"><table class="ttn-bang"><thead><tr><th>STT</th><th>Phòng ban</th><th>Số người</th><th>Tổng thu nhập (đ)</th><th>Thực nhận (đ)</th><th>Tỷ trọng</th></tr></thead><tbody>' + hang +
                    "</tbody><tfoot><tr><td></td><td>Tổng cộng</td><td class='s'>" + so(t.SoNguoi) + "</td><td class='s'>" + so(t.ThuNhap) + "</td><td class='s'>" + so(t.ThucNhan) + "</td><td class='s'>100%</td></tr></tfoot></table></div>"
                    : rong("Không có dữ liệu")) + "</section>";
        }, function (m) { if (ma === st.ma) o.innerHTML = rong(m, true); });
    }

    /* ---------- TOÀN CÔNG TY — «Chung BGĐ» (3.3.2 hình 3): chi phí nhân sự theo nhóm NS × tháng trong năm (tong-thu-nhap, mỗi nhóm một lần gọi) ---------- */
    var NHOM = [["NS01", "--chart-1", "#4B69BD"], ["NS02", "--chart-2", "#8A70C1"], ["NS03", "--chart-3", "#50A0AE"], ["NS04", "--chart-4", "#354981"], ["KHAC", "--chart-6", "#64748B"]];
    function veCty(nam) {
        var ma = ++st.ma, kc = { Nam: nam, Thang: 1 }, ts = { TuNgay: nam + "-01-01", DenNgay: nam + "-12-31" };
        NOI.innerHTML = cho();
        var goiNam = function (dt) { var t = $.extend({}, ts, dt ? { DoiTuong: dt } : {}), khoa = JSON.stringify(t); return st.tong[khoa] ? $.Deferred().resolve(st.tong[khoa]).promise() : goi("/Luong/TncnApi/tong-thu-nhap?sbph=luong", t).then(function (d) { st.tong[khoa] = d || {}; return st.tong[khoa]; }); };
        goiNam(null).then(function (tong) {
            var coNhom = (tong.TheoNhom || []).filter(function (x) { return n(x.ChiNS); }).map(function (x) { return x.Ma; });
            var ds = NHOM.filter(function (g) { return coNhom.indexOf(g[0]) >= 0; });
            return $.when.apply($, ds.map(function (g) { return goiNam(g[0]); })).then(function () { var r = [].slice.call(arguments); return { tong: tong, ds: ds, theo: r }; });
        }).then(function (kq) {
            if (ma !== st.ma) return;
            var t = kq.tong.Tong || {}, ten = {}; (kq.tong.Nhom || []).forEach(function (x) { ten[x.Ma] = x.Ten; }); ten.KHAC = ten.KHAC || "Chưa phân loại";
            var tongNhom = {}; (kq.tong.TheoNhom || []).forEach(function (x) { tongNhom[x.Ma] = x; });
            var bang = {}; kq.ds.forEach(function (g, i) { (kq.theo[i].TheoThang || []).forEach(function (x) { (bang[x.Thang] = bang[x.Thang] || {})[g[0]] = x; }); });
            var thangCo = Object.keys(bang).map(Number).filter(function (m) { return kq.ds.some(function (g) { return n((bang[m][g[0]] || {}).ChiNS); }); });
            var cuoi = thangCo.length ? Math.max.apply(null, thangCo) : 0, chiThang = function (m) { return kq.ds.reduce(function (s, g) { return s + n((bang[m] && bang[m][g[0]] || {}).ChiNS); }, 0); };
            var daChi = 0; for (var m = 1; m <= cuoi; m++) daChi += chiThang(m);
            var gan = []; for (m = cuoi; m >= 1 && gan.length < 3; m--) if (chiThang(m)) gan.push(chiThang(m));
            var binhQuan = gan.length ? gan.reduce(function (a, b) { return a + b; }, 0) / gan.length : 0, conLai = 12 - cuoi, uoc = daChi + binhQuan * conLai;
            var c = mau("--primary-color", "#2563eb"), tr = function (v) { return so(n(v) / 1e6, 1); };
            var mauG = function (g) { return mau(g[1], g[2]); };
            var the1 = the("fas fa-users", c, "Tổng chi nhân sự năm " + nam, dong(t.ChiNS), so(t.SoNguoi) + " người có thu nhập", "Tổng thu nhập + BH công ty đóng") +
                kq.ds.map(function (g) { var x = tongNhom[g[0]] || {}; return the("fas fa-user-friends", mauG(g), g[0] + " · " + (ten[g[0]] || ""), dong(x.ChiNS), pt(x.ChiNS, t.ChiNS) + " · " + so(x.SoNguoi) + " người"); }).join("");
            var dau = "<tr><th rowspan='2'>Tháng</th>" + kq.ds.map(function (g) { return "<th colspan='2' style='color:" + mauG(g) + "'>" + g[0] + "</th>"; }).join("") + "<th colspan='2'>Tổng cộng</th></tr><tr>" +
                kq.ds.map(function () { return "<th>Số người</th><th>Chi phí (tr)</th>"; }).join("") + "<th>Số người</th><th>Chi phí (tr)</th></tr>";
            var than = "", tc = {};
            for (m = 1; m <= 12; m++) {
                var sn = 0, cp = 0;
                than += "<tr><td class='c'>T" + m + "/" + nam + "</td>" + kq.ds.map(function (g) { var x = bang[m] && bang[m][g[0]] || {}; sn += n(x.SoNguoi); cp += n(x.ChiNS); tc[g[0]] = (tc[g[0]] || 0) + n(x.ChiNS); return "<td class='s'>" + (n(x.SoNguoi) ? so(x.SoNguoi) : "—") + "</td><td class='s'>" + (n(x.ChiNS) ? tr(x.ChiNS) : "—") + "</td>"; }).join("") +
                    "<td class='s'>" + (sn ? so(sn) : "—") + "</td><td class='s'><b>" + (cp ? tr(cp) : "—") + "</b></td></tr>";
            }
            var chan = "<tr><td>Cả năm " + nam + "</td>" + kq.ds.map(function (g) { return "<td class='s'>" + so((tongNhom[g[0]] || {}).SoNguoi) + "</td><td class='s'>" + tr(tc[g[0]]) + "</td>"; }).join("") + "<td class='s'>" + so(t.SoNguoi) + "</td><td class='s'>" + tr(t.ChiNS) + "</td></tr>";
            var coCau = kq.ds.map(function (g) { return { ten: g[0] + " · " + (ten[g[0]] || ""), gt: n((tongNhom[g[0]] || {}).ChiNS), mau: mauG(g) }; }).filter(function (z) { return z.gt > 0; });
            var lk = "/Luong/TongThuNhap?sbph=luong&tu=" + ts.TuNgay + "&den=" + ts.DenNgay;
            NOI.innerHTML =
                '<div class="ttn-the cctn-the-cty">' + the1 + "</div>" +
                '<div class="ttn-luoi cctn-cty-2">' +
                '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-chart-bar" aria-hidden="true"></i>Chi nhân sự theo tháng (triệu đồng)</h2></div><div class="cctn-cot-bd" id="cctnCot"></div></section>' +
                '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-chart-pie" aria-hidden="true"></i>Cơ cấu chi nhân sự năm ' + nam + "</h2></div>" +
                (coCau.length ? '<div class="ttn-donut ttn-donut--nho"><div class="ttn-bd ttn-bd--nho" id="cctnBd"></div><ul class="ttn-chu">' + coCau.map(function (z) { return '<li><i style="background:' + z.mau + '" aria-hidden="true"></i><span>' + e(z.ten) + "</span><b>" + gon(z.gt) + " (" + pt(z.gt, t.ChiNS) + ")</b></li>"; }).join("") + "</ul></div>" : rong("Không có dữ liệu")) +
                "</section></div>" +
                '<div class="ttn-luoi cctn-cty-3">' +
                '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-table" aria-hidden="true"></i>Bảng tổng hợp chi nhân sự theo nhóm (triệu đồng)</h2></div>' +
                '<div class="ttn-cuon"><table class="ttn-bang cctn-bang-cty"><thead>' + dau + "</thead><tbody>" + than + "</tbody><tfoot>" + chan + "</tfoot></table></div></section>" +
                '<div class="ttn-cot">' +
                '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-bullseye" aria-hidden="true"></i>Ước chi nhân sự năm ' + nam + '</h2></div><table class="ttn-bang ttn-bang--tn"><tbody>' +
                "<tr><td>Thực hiện" + (cuoi ? " T1 – T" + cuoi : "") + "</td><td>" + gon(daChi) + "</td></tr>" +
                (conLai > 0 ? "<tr><td>Ước " + conLai + " tháng còn lại (bình quân " + gan.length + " tháng gần nhất)</td><td>" + gon(binhQuan * conLai) + "</td></tr>" : "") +
                "</tbody><tfoot><tr><th scope='row'>Ước cả năm</th><td>" + gon(uoc) + "</td></tr></tfoot></table></section>" +
                '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-bolt" aria-hidden="true"></i>Thao tác nhanh</h2></div><div class="cctn-nhanh">' +
                '<a class="btn btn-light ttn-nut" href="/Luong/SoLuong?sbph=luong"><i class="fas fa-calculator" aria-hidden="true"></i><span>Tính lương tháng</span></a>' +
                '<a class="btn btn-light ttn-nut" href="/Luong/BangLuongThang?sbph=luong"><i class="far fa-check-circle" aria-hidden="true"></i><span>Duyệt bảng lương</span></a>' +
                '<a class="btn btn-light ttn-nut" href="' + lk + '"><i class="fas fa-file-export" aria-hidden="true"></i><span>Xuất báo cáo (Excel / PDF)</span></a>' +
                "</div></section></div></div>" +
                '<p class="ttn-phu"><i class="fas fa-info-circle" aria-hidden="true"></i> Chi nhân sự = tổng thu nhập + bảo hiểm công ty đóng (bảng lương, khoán / CTV, thời vụ). Ước cả năm = thực hiện + bình quân 3 tháng gần nhất × số tháng còn lại.</p>';
            if (w.kendo && $.fn.kendoChart) $("#cctnCot").kendoChart({
                chartArea: { background: "transparent", margin: 2 }, transitions: false, legend: { position: "bottom", labels: { font: "12px sans-serif" } },
                seriesDefaults: { type: "column", stack: true, gap: 0.6 },
                series: kq.ds.map(function (g) { var arr = []; for (var i = 1; i <= 12; i++) arr.push(+(n((bang[i] && bang[i][g[0]] || {}).ChiNS) / 1e6).toFixed(1)); return { name: g[0] + " · " + (ten[g[0]] || ""), data: arr, color: mauG(g) }; }),
                categoryAxis: { categories: ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8", "T9", "T10", "T11", "T12"], majorGridLines: { visible: false } },
                valueAxis: { labels: { format: "N0" }, line: { visible: false } },
                tooltip: { visible: true, template: "#= series.name #: #= kendo.toString(value, 'N1') # tr" }
            });
            if (coCau.length) donut("cctnBd", coCau, n(t.ChiNS), "Tổng chi nhân sự");
        }, function (m) { if (ma === st.ma) NOI.innerHTML = rong(m, true); });
    }

    /* ---------- 13/12/2026 mô-đun dùng chung «Đăng ký làm thêm ngoài giờ» (wwwroot/js/sb-dangky-ot.js — tác tử khác, kế thừa luồng OT / duyệt QLCV):
       có window.SBDangKyOT thì nhúng (cheDo canhan | quanly | ketoan); chưa có (chưa deploy) → giữ danh sách ot-ds chỉ đọc + «Mở việc» như cũ. ---------- */
    function napDangKyOt() {
        if (w.SBDangKyOT && typeof w.SBDangKyOT.mount === "function") return $.Deferred().resolve(true).promise();
        if (!st.otNap) st.otNap = $.ajax({ url: "/js/sb-dangky-ot.js", dataType: "script", cache: true, global: false })
            .then(function () { return !!(w.SBDangKyOT && typeof w.SBDangKyOT.mount === "function"); }, function () { return $.Deferred().resolve(false); });
        return st.otNap;
    }
    function ganDangKyOt(el, cheDo, k, them) {   // true = đã nhúng mô-đun
        try { w.SBDangKyOT.mount(el, $.extend({ cheDo: cheDo, thang: k.Nam + "-" + hai(k.Thang) }, them || {})); return true; } catch (er) { return false; }
    }
    function cheDoQl() { return st.pv.TaiChinh ? "ketoan" : "quanly"; }

    /* ---------- Đề nghị OT chờ duyệt (quản lý; ot-ds chỉ đọc — duyệt theo luồng công việc: «Mở việc») ---------- */
    function veOt(k) {
        OT.innerHTML = cho();
        goi("/Luong/TncnApi/ot-ds?sbph=luong", $.extend({ Nam: k.Nam, Thang: k.Thang }, (st.xem === "phong" && PB.value) ? { PhongBanId: PB.value } : (!toanCty() && st.pv.PhongBan[0] ? { PhongBanId: (st.xem === "phong" && PB.value) || st.pv.PhongBan[0].Id } : {}))).then(function (d) {
            var ds = ((d && d.Ds) || []).filter(function (x) { return x.TrangThai !== "DUYET"; });
            ["cctnOtDem", "cctnTabOtDem"].forEach(function (id) { var dem = document.getElementById(id); if (dem) { dem.hidden = !ds.length; dem.textContent = ds.length > 99 ? "99+" : ds.length; } });
            var lk = "/Luong/GioOT?sbph=luong&tt=CHO&thang=" + k.Nam + "-" + hai(k.Thang);
            document.getElementById("cctnOtTatCa").href = lk; document.getElementById("cctnOtLk").href = lk;
            document.getElementById("cctnOtTatCa").hidden = !st.pv.TaiChinh;
            var tde = document.querySelector("#cctnOt h2"); if (tde) tde.lastChild.textContent = "Đề nghị OT chờ duyệt" + (st.xem === "phong" && PB.value ? " (" + PB.options[PB.selectedIndex].text + ")" : "");   // màn Giờ OT cần quyền lương; trưởng phòng duyệt qua «Mở việc»
            var veDs = function () { OT.innerHTML = ds.length ? "<ul>" + ds.slice(0, 8).map(function (x) {
                return '<li><b>' + e(x.HoTen) + '</b><span class="so">' + so(x.Gio, 1) + ' giờ</span><small>' + e(x.NoiDung || x.TenCongViec || "") + "</small>" +
                    '<a class="lot-mo" href="/QuanLyCongViec/Index?module=phanViec&moViec=' + e(x.CongViecId) + '" title="Mở công việc để duyệt / sửa giờ"><i class="fas fa-external-link-alt" aria-hidden="true"></i><span>Mở việc</span></a></li>';
            }).join("") + "</ul>" : rong("Không có OT chờ duyệt tháng này."); };
            napDangKyOt().then(function (co) { if (!co || !ganDangKyOt(OT, cheDoQl(), k, (st.xem === "phong" && PB.value) ? { phongBanId: PB.value } : {})) veDs(); });
        }, function (m) { OT.innerHTML = rong(m, true); });
    }

    /* ---------- tab «Duyệt OT» trong màn (trưởng phòng): toàn bộ đề nghị OT chờ duyệt của phòng — duyệt theo luồng công việc («Mở việc») ---------- */
    function veOtTrang(k, ma, NOI) {
        var pb = PB.value || (st.pv.PhongBan[0] && st.pv.PhongBan[0].Id) || "";
        napDangKyOt().then(function (co) { if (ma !== st.ma) return; if (!co || !ganDangKyOt(NOI, cheDoQl(), k, !toanCty() && pb ? { phongBanId: pb } : {})) veOtTrangDs(k, ma, NOI, pb); });
    }
    function veOtTrangDs(k, ma, NOI, pb) {
        goi("/Luong/TncnApi/ot-ds?sbph=luong", $.extend({ Nam: k.Nam, Thang: k.Thang }, !toanCty() && pb ? { PhongBanId: pb } : {})).then(function (d) {
            if (ma !== st.ma) return;
            var ds = ((d && d.Ds) || []).filter(function (x) { return x.TrangThai !== "DUYET"; });
            NOI.innerHTML = '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="far fa-clock" aria-hidden="true"></i>Đề nghị OT chờ duyệt — tháng ' + hai(k.Thang) + "/" + k.Nam + "</h2></div>" +
                (ds.length ? '<div class="ttn-cuon"><table class="ttn-bang"><thead><tr><th>STT</th><th>Nhân sự</th><th>Nội dung</th><th>Số giờ OT</th><th></th></tr></thead><tbody>' +
                    ds.map(function (x, i) { return "<tr><td class='c'>" + (i + 1) + "</td><td class='pb'>" + e(x.HoTen) + "</td><td>" + e(x.NoiDung || x.TenCongViec || "") + "</td><td class='s'>" + so(x.Gio, 1) +
                        "</td><td class='c'><a class='lot-mo' href='/QuanLyCongViec/Index?module=phanViec&moViec=" + e(x.CongViecId) + "' title='Mở công việc để duyệt / sửa giờ'><i class='fas fa-external-link-alt' aria-hidden='true'></i> Mở việc</a></td></tr>"; }).join("") +
                    "</tbody></table></div>" : rong("Không có OT chờ duyệt tháng này.")) + "</section>";
        }, function (m) { if (ma === st.ma) NOI.innerHTML = rong(m, true); });
    }

    /* ---------- tab «Nhập giờ công OT» (mọi người): giờ OT của chính mình trong tháng — khai ở việc con đánh dấu OT (luồng Quản lý công việc) ---------- */
    function veNhapOt(k, ma, o) {
        napDangKyOt().then(function (co) { if (ma !== st.ma) return; if (!co || !ganDangKyOt(o, "canhan", k, { nhanSuId: (st.hoSo && st.hoSo.Id) || "" })) veNhapOtDs(k, ma, o); });
    }
    function veNhapOtDs(k, ma, o) {
        goi("/Luong/TncnApi/ot-ds?sbph=luong", { Nam: k.Nam, Thang: k.Thang, TkId: R.getAttribute("data-tk") || "" }).then(function (d) {
            if (ma !== st.ma) return;
            var ds = (d && d.Ds) || [], duyet = 0, chox = 0, c = mau("--primary-color", "#2563eb"), NOI = o;
            ds.forEach(function (x) { if (x.TrangThai === "DUYET") duyet += n(x.Gio); else chox += n(x.Gio); });
            NOI.innerHTML = '<div class="ttn-the ttn-the--toi">' +
                the("far fa-clock", c, "Tổng giờ OT", so(duyet + chox, 1) + " <small>giờ</small>", ds.length + " lần khai") +
                the("far fa-check-circle", mau("--color-success", "#16a34a"), "Đã phê duyệt", so(duyet, 1) + " <small>giờ</small>", "tính vào lương") +
                the("far fa-hourglass", mau("--color-warning", "#d97706"), "Chờ duyệt", so(chox, 1) + " <small>giờ</small>") + "</div>" +
                '<section class="ttn-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-user-clock" aria-hidden="true"></i>Giờ công OT của tôi — tháng ' + hai(k.Thang) + "/" + k.Nam + "</h2>" +
                '<a class="btn btn-light ttn-nut" href="/QuanLyCongViec/Index?module=phanViec" title="Đăng ký OT = khai việc con đánh dấu OT trong công việc của bạn"><i class="fas fa-plus" aria-hidden="true"></i><span>Đăng ký OT (trong công việc)</span></a></div>' +
                (ds.length ? '<div class="ttn-cuon"><table class="ttn-bang"><thead><tr><th>STT</th><th>Ngày</th><th>Nội dung</th><th>Số giờ</th><th>Trạng thái</th><th></th></tr></thead><tbody>' +
                    ds.map(function (x, i) { return "<tr><td class='c'>" + (i + 1) + "</td><td class='c'>" + e(x.Ngay ? String(x.Ngay).slice(0, 10).split("-").reverse().join("/") : "") + "</td><td>" + e(x.NoiDung || x.TenCongViec || "") + "</td><td class='s'>" + so(x.Gio, 1) +
                        "</td><td class='c'>" + (x.TrangThai === "DUYET" ? "Đã duyệt" : "Chờ duyệt") + "</td><td class='c'><a class='lot-mo' href='/QuanLyCongViec/Index?module=phanViec&moViec=" + e(x.CongViecId) + "'><i class='fas fa-external-link-alt' aria-hidden='true'></i> Mở việc</a></td></tr>"; }).join("") +
                    "</tbody></table></div>" : rong("Tháng " + hai(k.Thang) + "/" + k.Nam + " bạn chưa khai giờ OT nào.")) +
                '<p class="ttn-phu"><i class="fas fa-info-circle" aria-hidden="true"></i> Giờ OT khai ở việc con đánh dấu OT; người quản lý trực tiếp xác nhận và phê duyệt theo luồng Quản lý công việc, Sổ lương tính tiền OT theo giờ đã duyệt.</p></section>';
        }, function (m) { if (ma === st.ma) NOI.innerHTML = rong(m, true); });
    }

    /* ---------- tab «Giờ công OT» (một tab): mọi người nhập / xem giờ OT của mình; trưởng phòng, BGĐ, tài chính thêm khối duyệt OT ngay dưới ---------- */
    function veGioOt(k) {
        var ma = ++st.ma;
        NOI.innerHTML = '<div id="cctnOtToi">' + cho() + "</div>" + (quanLy() ? '<div id="cctnOtDuyet" class="cctn-ot-duyet">' + cho() + "</div>" : "");
        veNhapOt(k, ma, document.getElementById("cctnOtToi"));
        if (quanLy()) veOtTrang(k, ma, document.getElementById("cctnOtDuyet"));
    }

    /* ---------- điều khiển ----------
       Mọi người: Cá nhân = thu nhập của mình (hình 1), không thanh tab.
       Trưởng phòng / BGĐ / tài chính thêm: «Xem theo» Cá nhân | Phòng (+ Toàn công ty cho BGĐ / tài chính), combobox chọn nhân viên, OT chờ duyệt (hình 2).
       Trưởng phòng chỉ phòng ban mình quản lý, KHÔNG có các tab khác; BGĐ / tài chính có thanh tab sang các màn khác (hình 3–4). */
    function hien(id, co) { var el = document.getElementById(id); if (el) el.hidden = !co; }
    function quanLy() { return st.pv.TruongPhong || st.pv.BanGiamDoc || st.pv.TaiChinh; }
    function toanCty() { return st.pv.BanGiamDoc || st.pv.TaiChinh; }
    function pbCuaNs(ns) { return st.nsPb[String(ns || "").toLowerCase()] || ""; }
    function napNhanVien(k) {   // combobox nhân viên: trưởng phòng = người trong phòng mình (mỗi phòng một lần gọi), BGĐ / tài chính = mọi người
        var ds = toanCty() ? [null] : st.pv.PhongBan.map(function (z) { return z.Id; });
        return $.when.apply($, ds.map(function (pb) { return tongThuNhap(k, pb ? { PhongBanId: pb } : null).then(null, function () { return $.Deferred().resolve({}); }); })).then(function () {
            var gop = {}, r = [].slice.call(arguments);
            r.forEach(function (d, i) { (d && d.DsNhanSu || []).forEach(function (z) { var id = String(z.Id).toLowerCase(); if (!gop[id]) { gop[id] = z; if (ds[i]) st.nsPb[id] = ds[i]; } }); });
            var toi = String((st.hoSo && st.hoSo.Id) || "").toLowerCase();
            var mang = Object.keys(gop).filter(function (id) { return id !== toi; }).map(function (id) { return gop[id]; }).sort(function (a, b) { return String(a.HoTen).localeCompare(String(b.HoTen), "vi"); });
            dienChon(NS, mang.map(function (z) { return [z.Id, (z.Ma ? z.Ma + " · " : "") + z.HoTen]; }), "Tôi");
        });
    }
    function ve() {
        var x = st.xem, k = kyDangChon(), ql = quanLy();
        R.classList.toggle("cctn--ot", ql && x !== "cty");
        R.classList.toggle("cctn--cty", x === "cty");
        hien("cctnXem", ql);
        hien("cctnKyO", x !== "cty"); hien("cctnNamO", x === "cty");
        hien("cctnPbO", x === "phong"); hien("cctnNsO", ql && x === "canhan");
        hien("cctnOt", ql && x !== "cty"); hien("cctnOtLk", false);   // «Duyệt OT» đã có trên thanh tab (BGĐ / tài chính); trưởng phòng duyệt qua «Mở việc» ở khối OT
        hien("cctnBuoc", false);   // quy trình 6 bước ở tab «Quản lý tiền lương»
        // 13/12 «Thu nhập»: Theo tháng / Luỹ kế năm cho phạm vi cá nhân (của tôi / người đang chọn); Dự án chỉ khi xem của tôi và có tiền công gắn dự án
        hien("cctnLk", x === "canhan" && st.tab !== "ot" && st.tab !== "ql");
        if (!(x === "canhan" && !NS.value && st.tab !== "ot" && st.tab !== "ql")) hien("cctnDaO", false);
        var h1 = R.querySelector(".ttn-tieude h1"); if (h1) h1.textContent = x === "cty" ? "Thu nhập nhân sự" : (/\/luong\/thunhap/i.test(location.pathname) ? "Thu nhập" : "Chấm công – Thu nhập");
        document.getElementById("cctnPhu").textContent = x === "cty" ? "Tổng hợp chi phí nhân sự theo nhóm (NS01, NS02, NS03, NS04)"
            : ql ? "Quản lý thu nhập, tiền lương, tiền công, bảo hiểm và duyệt đề nghị OT" : "Tra cứu thu nhập, tiền lương, tiền công và bảo hiểm cá nhân";
        try { var u = new URL(location.href); if (KY.value) u.searchParams.set("ky", KY.value);
            if (ql) u.searchParams.set("xem", x); else u.searchParams.delete("xem");
            if (x === "cty") u.searchParams.set("nam", NAM.value); else u.searchParams.delete("nam");
            if (x === "canhan" && NS.value) u.searchParams.set("ns", NS.value); else u.searchParams.delete("ns");
            if (x === "phong" && PB.value) u.searchParams.set("pb", PB.value); else u.searchParams.delete("pb");
            history.replaceState(null, "", u); } catch (er) { }
        TABS.querySelectorAll("a[data-tab]").forEach(function (a) { if (a.getAttribute("data-tab") === st.tab) a.setAttribute("aria-current", "page"); else a.removeAttribute("aria-current"); });
        if (st.tab === "ql" && k && st.pv.TaiChinh) { hien("cctnOt", false); R.classList.remove("cctn--ot", "cctn--cty"); hien("cctnXem", false); hien("cctnNsO", false); hien("cctnPbO", false); hien("cctnKyO", true); hien("cctnNamO", false); veQuanLy(k); return; }
        if (st.tab === "ot" && k) { hien("cctnOt", false); R.classList.remove("cctn--ot"); if (quanLy()) veOt(k); veGioOt(k); return; }
        if (x === "cty") { veCty(+NAM.value || new Date().getFullYear()); return; }
        if (!k) { NOI.innerHTML = rong("Chọn kỳ xem."); return; }
        if (ql) { veOt(k); if (!st.daNapNs) { st.daNapNs = true; napNhanVien(k).then(function () { if (st.xem === "canhan" && NS.value && NS.getAttribute("data-cu") !== NS.value) ve(); }); } }
        if (x === "phong") { if (PB.value) veTruongPhong(k); else veTheoPhong(k); return; }
        if (NS.value) { NS.setAttribute("data-cu", NS.value); veNguoi(k, NS.value); } else veToi(k);
    }
    function dienChon(o, ds, dau) {
        var cu = o.value || o.getAttribute("data-chon") || "";
        o.innerHTML = (dau ? '<option value="">' + e(dau) + "</option>" : "") + ds.map(function (x) { return '<option value="' + e(x[0]) + '">' + e(x[1]) + "</option>"; }).join("");
        if (cu) { var t = [].filter.call(o.options, function (x) { return x.value.toLowerCase() === cu.toLowerCase(); })[0]; if (t) o.value = t.value; }
        o.removeAttribute("data-chon");
    }
    function dienKy() {
        var m = {}, ds = [];
        st.toi.forEach(function (x) { var k = x.Nam + "-" + hai(x.Thang); if (!m[k]) { m[k] = 1; ds.push(k); } });
        if (quanLy()) { var d = new Date(); for (var i = 0; i < 13; i++) { var k = d.getFullYear() + "-" + hai(d.getMonth() + 1); if (!m[k]) { m[k] = 1; ds.push(k); } d.setMonth(d.getMonth() - 1); } }
        ds.sort().reverse();
        KY.innerHTML = ds.length ? ds.map(function (k) { return '<option value="' + k + '">Tháng ' + k.slice(5) + "/" + k.slice(0, 4) + "</option>"; }).join("") : '<option value="">Chưa có kỳ</option>';
        var nam = {}; ds.forEach(function (k) { nam[k.slice(0, 4)] = 1; }); nam[String(new Date().getFullYear())] = 1;
        NAM.innerHTML = Object.keys(nam).sort().reverse().map(function (y) { return '<option value="' + y + '">' + y + "</option>"; }).join("");
        var q = new URLSearchParams(location.search).get("ky"), qn = new URLSearchParams(location.search).get("nam"); if (qn && nam[qn]) NAM.value = qn;
        // người quản lý: mặc định tháng trước (tháng vừa có bảng lương); cá nhân: tháng gần nhất đã chi trả cho mình
        var tt = new Date(); tt.setMonth(tt.getMonth() - 1); var truoc = tt.getFullYear() + "-" + hai(tt.getMonth() + 1);
        // 14/12 (chủ dự án «Tổng thu nhập không có dữ liệu»): người quản lý đang xem «Cá nhân» cũng mở tháng gần nhất đã chi trả cho mình (trước mở tháng trước → T11 chưa duyệt thì trống)
        KY.value = q && m[q] ? q : (quanLy() && st.xem !== "canhan" && m[truoc] ? truoc : (st.toi.length ? st.toi[0].Nam + "-" + hai(st.toi[0].Thang) : (m[truoc] ? truoc : ds[0] || "")));
    }
    function chonCach(x) {
        st.xem = x;
        XEM.querySelectorAll("button[data-x]").forEach(function (b) { b.setAttribute("aria-pressed", String(b.getAttribute("data-x") === x)); });
    }

    KY.addEventListener("change", function () { st.daNapNs = false; ve(); });
    NAM.addEventListener("change", ve);
    document.getElementById("cctnDa").addEventListener("change", ve);
    document.getElementById("cctnLk").addEventListener("click", function (ev) {
        var b = ev.target.closest("button[data-lk]"); if (!b) return;
        st.lk = b.getAttribute("data-lk") === "1";
        this.querySelectorAll("button[data-lk]").forEach(function (x) { x.setAttribute("aria-pressed", String(x === b)); });
        ve();
    });
    NS.addEventListener("change", ve);
    PB.addEventListener("change", ve);
    XEM.addEventListener("click", function (ev) {
        var b = ev.target.closest("button[data-x]"); if (!b || b.hidden) return;
        chonCach(b.getAttribute("data-x")); st.tab = "tong"; ve();
    });
    TABS.addEventListener("click", function (ev) {
        var a = ev.target.closest("a[data-tab]"); if (!a) return;
        if (toanCty() && a.getAttribute("data-tab") !== "tong" && a.getAttribute("data-tab") !== "ql") return;   // BGĐ / tài chính: mở màn gốc (href = data-goc)
        ev.preventDefault(); st.tab = a.getAttribute("data-tab");
        if (st.tab !== "tong" && st.tab !== "ql" && st.xem !== "canhan") chonCach("canhan");
        if (st.tab === "ot") NS.value = "";   // phần nhập giờ OT là của chính mình   // tab Tiền lương / Tiền công / Bảo hiểm là chi tiết của một người
        ve();
    });
    NOI.addEventListener("click", function (ev) {
        var bb = ev.target.closest("[data-buoc]"); if (bb) { st.buoc = +bb.getAttribute("data-buoc"); ve(); return; }
        if (ev.target.closest("[data-cctn-ve-phong]")) { var pb = pbCuaNs(NS.value); NS.value = ""; chonCach("phong"); if (pb) PB.value = pb; ve(); return; }
        var tr = ev.target.closest("tr.cctn-dong"); if (!tr) return;
        if (tr.getAttribute("data-pb")) { PB.value = tr.getAttribute("data-pb"); ve(); return; }        // bảng theo phòng → từng người của phòng
        if (tr.getAttribute("data-ns")) { chonCach("canhan"); NS.value = tr.getAttribute("data-ns"); ve(); }   // bảng người → chi tiết người đó
    });
    NOI.addEventListener("keydown", function (ev) { if (ev.key === "Enter" && ev.target.matches && ev.target.matches("tr.cctn-dong")) ev.target.click(); });

    // khởi động: thẩm quyền (BE) + hồ sơ của tôi + các tháng đã chi trả của tôi
    var khong = function () { return $.Deferred().resolve(null); };
    // BE chưa có «tn-phamvi» (chưa deploy) → dự phòng: tài chính = quyền Xem màn lương (data-xem), BGĐ = /Home/LaBanGiamDocApi; trưởng phòng cần BE mới
    var phamVi = goi("/Luong/TncnApi/tn-phamvi?sbph=luong").then(null, function () {
        return $.ajax({ url: "/Home/LaBanGiamDocApi", dataType: "json", global: false }).then(function (r) { return { TaiChinh: R.getAttribute("data-xem") === "1", BanGiamDoc: !!(r && r.Data), PhongBan: [] }; },
            function () { return { TaiChinh: R.getAttribute("data-xem") === "1", PhongBan: [] }; });
    });
    $.when(phamVi, goi("/ThongTinNhanSu/HscnApi/doc").then(null, khong), goi("/Luong/TncnApi/pl-toi", { HanhDong: "TOI" }).then(null, khong))
        .then(function (pv, hs, toi) {
            st.pv = { TaiChinh: !!(pv && pv.TaiChinh), BanGiamDoc: !!(pv && pv.BanGiamDoc), TruongPhong: !!(pv && pv.TruongPhong && pv.PhongBan && pv.PhongBan.length), PhongBan: (pv && pv.PhongBan) || [] };
            st.hoSo = (hs && hs.HoSo) || null;
            st.toi = (toi && toi.ChiTra) || [];
            st.dong = (toi && toi.Dong) || [];   // 13/12: ngày gửi phiếu lương (trạng thái chi trả)
            st.nsPb = {};
            var ql = quanLy();
            XEM.hidden = !ql;                                                  // chỉ cá nhân → không có «Xem theo»
            document.getElementById("cctnTabQl").hidden = !st.pv.TaiChinh;    // TK KT: chức năng riêng «Quản lý tiền lương»
            // 13/12 «Thu nhập» hình 2: người quản lý thấy tab «Duyệt OT» (cùng tab Giờ công OT — phần OT của mình + duyệt OT phòng)
            if (ql) { var tOt = document.getElementById("cctnTabOt"); [].forEach.call(tOt.childNodes, function (c) { if (c.nodeType === 3 && c.textContent.trim()) c.textContent = "Duyệt OT"; }); }
            // lớp cá nhân theo mã NS (tư vấn menu 11/12 khuya, mục 3.1): NS02_CTV_ / NS04_ không có Tiền lương · Bảo hiểm của mình; NS04_ không nhập giờ OT.
            // Chỉ ẩn khi KHÔNG có vai trưởng phòng / BGĐ / tài chính (quyền hiện có giữ nguyên). Không đọc được vai → giữ như cũ.
            if (!ql && w.sbVai) w.sbVai().then(function (v) {
                var nm = v && v.NhomMa; if (nm !== "NS02_CTV" && nm !== "NS04") return;
                ["luong", "bh"].concat(nm === "NS04" ? ["ot"] : []).forEach(function (t) { var a = TABS.querySelector('a[data-tab="' + t + '"]'); if (a) a.hidden = true; if (st.tab === t) { st.tab = "tong"; ve(); } });
            });
            if (location.hash === "#ql" && st.pv.TaiChinh) st.tab = "ql";
            // 13/12: link sâu từ trang Tiền lương (#cong / #bh / #tong / #ot / #luong) mở đúng tab nếu tab đang hiện
            (function () { var h = (location.hash || "").slice(1), a = h && TABS.querySelector('a[data-tab="' + h + '"]'); if (a && !a.hidden) st.tab = h; })();
            if (toanCty()) { TABS.querySelectorAll("a[data-goc]").forEach(function (a) { a.href = a.getAttribute("data-goc"); }); if (w.sbAnKhongQuyen) try { w.sbAnKhongQuyen.quet(); } catch (er) { } }
            XEM.querySelector('[data-x="cty"]').hidden = !toanCty();
            // phòng ban: trưởng phòng chỉ phòng mình quản lý; BGĐ / tài chính mọi phòng (danh sách từ tong-thu-nhap)
            if (toanCty()) { PB.innerHTML = '<option value="">Tất cả phòng ban</option>'; }
            else dienChon(PB, st.pv.PhongBan.map(function (z) { return [z.Id, z.Ten]; }), null);
            var q = new URLSearchParams(location.search), qx = q.get("xem");
            chonCach(ql && (qx === "phong" || (qx === "cty" && toanCty())) ? qx : "canhan");
            if (q.get("pb")) PB.setAttribute("data-chon", q.get("pb"));
            if (q.get("ns") && ql) NS.setAttribute("data-chon", q.get("ns"));
            dienKy();
            if (toanCty()) { var k = kyDangChon(); if (k) tongThuNhap(k).then(function (d) { dienChon(PB, (d.DsPhongBan || []).map(function (z) { return [z.Id, z.Ten]; }), "Tất cả phòng ban"); if (st.xem === "phong" && PB.value) ve(); }); }
            else if (PB.getAttribute("data-chon")) dienChon(PB, st.pv.PhongBan.map(function (z) { return [z.Id, z.Ten]; }), null);
            ve();
        });
})(window, window.jQuery);
