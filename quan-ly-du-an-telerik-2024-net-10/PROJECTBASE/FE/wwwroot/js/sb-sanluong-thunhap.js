/* 13/12/2026 (chủ dự án «Tạo chức năng: Sản lượng - Thu nhập, gắn trong nhóm Chấm công - Sản lượng») — màn /ChamCongNhanVien/SanLuongThuNhap.
   Dự án × tháng: mỗi người lao động — sản lượng theo từng việc, đơn giá, thành tiền, đã chi trả / tạm ứng, còn phải trả / chi thừa.
   Nguồn số DUY NHẤT: SP sp_CL_SANLUONG_THUNHAP (đồng bộ thành tiền như Bảng tiền công: sp_CL_DongBoThanhTien / fn_CL_MucCongNgay / fn_CL_QuyDoi;
   chi trả HR_THOIVU_CHITRA) — màn này KHÔNG tự tính tiền, chỉ cộng / trình bày.
   · Xuất Excel đúng bố cục tệp mẫu của công ty («T10. chi ctv số hóa Thuận Giao», «T11. chi ctv chỉnh lý DU Lái Thiêu»):
     sheet «Bảng lương Tm» (STT · Họ và tên · Nơi làm việc · Giờ công / Khối lượng · Giờ công OT · Đơn giá OT · Thành tiền OT · Đơn giá thường · Thành tiền · Ghi chú,
     dòng Tổng, Đơn giá bình quân, chữ ký Người lập / Quản lý / Kế toán / Tổng giám đốc) + «Mb ck» (danh sách chuyển khoản số còn phải trả)
     + «Sản lượng theo việc» + «Đối chiếu chi trả» (+ «Đối chiếu tệp» khi vừa đối chiếu).
   · Đối chiếu tệp: chọn tệp Excel bảng lương → so theo họ tên (bỏ dấu) cột «Thành tiền» với phần mềm, hộp kết quả (✕ / Esc / bấm nền).
   · «Xuất bảng chấm công theo mẫu» dùng lại SBBmChamCong (BM3 = bố cục sheet «Bảng chấm công» trong tệp mẫu).
   QR dự án (SBChamNhanh.qrNho) cạnh tên dự án, QR người (SBChamNhanh.qrNguoi) cạnh tên người lao động. */
(function (w, $) {
    "use strict";
    if (w.SBSanLuongThuNhap) return;
    var API = "/ChamCongNhanVien/SanLuongThuNhapApi/", API_SL = "/ChamCongNhanVien/SanLuongNhanhApi/", NHO = "sltn-nho";
    var S = { d: null, loc: "tat", tim: "", mo: {}, doiChieu: null, dsDuAn: [], buoc: 1, ky: "", chon: {}, locB: {}, coSo: false };
    try { S.buoc = Math.min(6, Math.max(1, +localStorage.getItem("sltn-buoc") || 1)); } catch (e) { }
    // 14/12 (chủ dự án «6 màn hình là sáu chức năng gắn vào menu, chứ không phải tab»): mở từ chức năng TienCong* → khoá vào bước đó,
    // không thanh 6 tab; điều hướng trước / sau là link sang chức năng menu khác (ẩn khi không có quyền nhờ sbAnKhongQuyen)
    var CO_DINH = +(document.getElementById("sltnMan") || { getAttribute: function () { return 0; } }).getAttribute("data-buoc-co-dinh") || 0;
    if (CO_DINH >= 1 && CO_DINH <= 6) S.buoc = CO_DINH; else CO_DINH = 0;
    var URL_BUOC = { 1: "TienCongChamCong", 2: "TienCongSanLuong", 3: "TienCongKeHoach", 4: "TienCongTinh", 5: "TienCongBangKe", 6: "TienCongChuyenKhoan" };
    function urlBuoc(b) { var q = []; try { var da = $("#sltnDuAn").val(), t = $("#sltnThang").val(); if (da) q.push("duAnId=" + encodeURIComponent(da)); if (t) q.push("thang=" + encodeURIComponent(t)); } catch (e) { } return "/ChamCongNhanVien/" + URL_BUOC[b] + (q.length ? "?" + q.join("&") : ""); }
    S.nhom = ""; try { S.nhom = localStorage.getItem("sltn-nhom") || ""; } catch (e) { }
    /* 14/12 (màn «Tiền công», theo hình): ô «Nhóm nhân sự» — nhóm suy từ tiền tố mã nhân sự theo quy cách 11/12
       (NS01_NS_ cố định · NS01_ trưởng phòng/BGĐ · NS02_CTV_ cộng tác viên · NS04_ thời vụ), cùng một nguồn ds, chỉ lọc ở trình duyệt.
       Lọc áp cho thẻ số + bước 1, 2, 4; bảng kê / chuyển khoản / Xuất Excel luôn cả dự án (số trình xác nhận không bị cắt theo nhóm). */
    var NHOM = [
        { k: "NS01NS", ten: "NS01 · Nhân sự cố định", ngan: "NS01 · Cố định", f: function (m) { return /^NS01_NS_/i.test(m); } },
        { k: "NS01", ten: "NS01 · Trưởng phòng / BGĐ", ngan: "NS01 · Quản lý", f: function (m) { return /^NS01_/i.test(m); } },
        { k: "NS02", ten: "NS02 · Cộng tác viên", ngan: "NS02 · CTV", f: function (m) { return /^NS02_/i.test(m); } },
        { k: "NS03", ten: "NS03", f: function (m) { return /^NS03_/i.test(m); } },
        { k: "NS04", ten: "NS04 · Thời vụ", ngan: "NS04 · Thời vụ", f: function (m) { return /^NS04_/i.test(m); } },
        { k: "KHAC", ten: "Chưa có hồ sơ / mã khác", ngan: "Chưa có hồ sơ", f: function () { return true; } }
    ];
    function nhomCua(p) { var m = String(p.MaNhanSu || "").trim(); if (!p.NhanSuId || !m) return "KHAC"; for (var i = 0; i < NHOM.length; i++) if (NHOM[i].f(m)) return NHOM[i].k; return "KHAC"; }
    function trongNhom(p) { return !S.nhom || p._nhom === S.nhom; }
    function dsNguoi() { return S.nhom ? S.d.Nguoi.filter(trongNhom) : S.d.Nguoi; }

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function lo(x) { return String(x || "").toLowerCase(); }
    function boDau(s) { s = String(s == null ? "" : s); if (w.sbBoDau) return w.sbBoDau(s); return s.normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function chuanTen(s) { return boDau(s).toLowerCase().replace(/[^a-z0-9 ]/g, " ").replace(/\s+/g, " ").trim(); }
    function n(x) { return +x || 0; }
    function tien(x) { x = Math.round(n(x)); return x ? x.toLocaleString("vi-VN") : "0"; }
    function so(x, k) { x = n(x); if (!x) return ""; return x.toLocaleString("vi-VN", { maximumFractionDigits: k == null ? 2 : k }); }
    function bao(ok, m) { try { if (ok && w.showSuccessNotify) return showSuccessNotify(m); if (!ok && w.showErrorNotify) return showErrorNotify(m); } catch (e) { } if (!ok) alert(m); }
    function api(url, d) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập." : "Không kết nối được máy chủ."); });
    }
    function thangMacDinh() { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2); }
    function daChon() { return $("#sltnDuAn").val() || ""; }
    function thangChon() { var t = $("#sltnThang").val() || ""; return /^\d{4}-\d{2}$/.test(t) ? t : ""; }
    function duAnObj() { var id = lo(daChon()); return S.dsDuAn.filter(function (d) { return lo(d.Id) === id; })[0] || null; }
    function nho() { try { localStorage.setItem(NHO, JSON.stringify({ da: daChon(), t: thangChon() })); } catch (e) { } }
    function docNho() { try { return JSON.parse(localStorage.getItem(NHO) || "{}") || {}; } catch (e) { return {}; } }
    function ganUrl() {
        try { var u = new URL(location.href); u.searchParams.set("duAnId", daChon()); u.searchParams.set("thang", thangChon()); history.replaceState(null, "", u.toString()); } catch (e) { }
    }
    function qrDa(id) { return w.SBChamNhanh && w.SBChamNhanh.qrNho ? w.SBChamNhanh.qrNho(id) : ""; }
    function qrNg(ns, da) { return ns && w.SBChamNhanh && w.SBChamNhanh.qrNguoi ? w.SBChamNhanh.qrNguoi(ns, da) : ""; }
    function rong(msg, loi, icon) { $("#sltnBang").html("<div class='sltn-rong" + (loi ? " loi" : "") + "' role='status'><i class='fas " + (icon || (loi ? "fa-exclamation-triangle" : "fa-inbox")) + "' aria-hidden='true'></i>" + esc(msg) + "</div>"); }
    function anPhu() {
        $("#sltnDau,#sltnThe,#sltnLoc,#sltnBuoc,#sltnTacVu,#sltnDieuHuong").attr("hidden", true).empty();
        $("#sltnLoc").html("<div class='sltn-chip' role='tablist' aria-label='Lọc'></div><span class='sltn-ky-o' hidden><label for='sltnKy'>Kỳ công</label><select id='sltnKy' class='form-control'></select></span>" +
            "<label class='sr-only' for='sltnTim'>Tìm người lao động</label><input type='search' id='sltnTim' class='form-control' placeholder='Tìm tên, mã, CCCD, số tài khoản…' />");
    }

    /* ---------- dự án ---------- */
    // 13/12 bản 2: danh sách dự án (~3 s ở máy chủ) không còn chặn việc nạp số liệu — vẽ ngay từ bản nhớ lần trước
    // (chỉ để hiện tên; quyền vẫn xét ở máy chủ mỗi lần nạp), nạp số liệu song song, danh sách mới về thì vẽ lại giữ lựa chọn.
    var NHO_DA = "sltn-duan";
    function veDuAn(a, chon) {
        S.dsDuAn = a;
        var sel = $("#sltnDuAn");
        if (!a.length) { sel.html("<option value=''>Bạn chưa được phân công dự án chấm công nào</option>"); dauDuAn(); return; }
        sel.html("<option value=''>— Chọn dự án —</option>" + a.map(function (d) {
            var ten = String(d.TenDuAn || "").replace(/^\s*\[[^\]]*\]\s*-?\s*/, function (m) { return m.replace(/[\[\]]/g, "").replace(/\s*-\s*$/, "") + " · "; }).trim();
            var t = (ten || d.MaDuAn || "") + (d.MaDuAn && ten ? "  ·  " + d.MaDuAn : ""); if (t.length > 90) t = t.slice(0, 88) + "…";
            return "<option value='" + esc(d.Id) + "' data-ten='" + esc(ten || d.MaDuAn || "") + "' data-ma='" + esc(d.MaDuAn || "") + "' title='" + esc((d.MaDuAn ? d.MaDuAn + " — " : "") + (d.TenDuAn || "")) + "'>" + esc(t) + "</option>";
        }).join(""));
        var co = a.filter(function (d) { return lo(d.Id) === lo(chon); })[0];
        if (co) sel.val(co.Id); else if (a.length === 1) sel.val(a[0].Id);
        dauDuAn();
    }
    // khung chọn dự án: ô select gốc trong suốt phủ lên trên (giữ bàn phím / điện thoại chọn như cũ), phần hiện là tên lớn + chip mã
    function dauDuAn() {
        var o = $("#sltnDuAn option:selected"), ten = o.attr("data-ten") || o.text() || "— Chọn dự án —", ma = o.attr("data-ma") || "";
        $("#sltnDuAn").attr("title", o.attr("title") || o.text() || "");
        $("#sltnDaTen").text(ten).toggleClass("trong", !o.val());
        $("#sltnDaMa").text(ma).prop("hidden", !ma);
    }
    function doiThang(b) {
        var t = thangChon() || thangMacDinh(), y = +t.slice(0, 4), m = +t.slice(5, 7) + b;
        if (m < 1) { m = 12; y--; } else if (m > 12) { m = 1; y++; }
        $("#sltnThang").val(y + "-" + (m < 10 ? "0" : "") + m).trigger("change");
    }
    function taiDuAn() {
        return api(API_SL + "duan", {}).then(function (a) {
            a = (a || []).filter(function (d) { return (n(d.Quyen) & 1) === 1; });
            a.sort(function (x, y) { return String(x.MaDuAn || "").localeCompare(String(y.MaDuAn || "")); });
            try { localStorage.setItem(NHO_DA, JSON.stringify(a.map(function (d) { return { Id: d.Id, MaDuAn: d.MaDuAn, TenDuAn: d.TenDuAn, Quyen: d.Quyen }; }))); } catch (e) { }
            return a;
        });
    }
    function docNhoDuAn() { try { var a = JSON.parse(localStorage.getItem(NHO_DA) || "null"); return $.isArray(a) ? a : null; } catch (e) { return null; } }

    /* ---------- nạp dữ liệu ---------- */
    var _lan = 0;
    function napLai() { nap(true); }
    function banNut(ban) { $("#sltnTai,#sltnXuat").prop("disabled", !!ban).toggleClass("dang-tai", !!ban); $("#sltnTai i").toggleClass("fa-spin", !!ban); }
    function chuanBi(d) {
        d = d || {}; d.Nguoi = d.Nguoi || []; d.Viec = d.Viec || []; d.Tong = d.Tong || {}; d.DuAn = d.DuAn || duAnObj() || {};
        d.NgayCT = d.NgayCT || []; d.RaSoat = d.RaSoat || []; d.KyLS = d.KyLS || []; d.Ky = d.Ky || { TrangThai: 0, LamTron: 1000 }; d.QuyenKy = d.QuyenKy || {};
        d._rs = {}; d.RaSoat.forEach(function (r) { (d._rs[r.Buoc] = d._rs[r.Buoc] || {})[lo(r.Khoa)] = r; });
        d._vt = {}; d.Viec.forEach(function (v) { var k = lo(v.CongViecId); if (!d._vt[k]) d._vt[k] = { Ma: String(v.Ma || "").trim(), TenGoi: String(v.TenGoi || "").trim(), Cach: v.Cach }; });
        d._ng = {}; d.NgayCT.forEach(function (x) { (d._ng[lo(x.N)] = d._ng[lo(x.N)] || []).push(x); });
        var vm = {}; d.Viec.forEach(function (v) { (vm[lo(v.NhanSuId)] = vm[lo(v.NhanSuId)] || []).push(v); });
        d.Nguoi.forEach(function (p) { p._viec = p.NhanSuId ? (vm[lo(p.NhanSuId)] || []) : []; p._tim = boDau([p.HoTen, p.MaNhanSu, p.CCCD, p.SoTaiKhoan, p.SoDienThoai, p.NoiLamViec].join(" ")); p._nhom = nhomCua(p); });
        return d;
    }
    // dongBo = true («Tải lại» / trước khi xuất Excel): máy chủ đồng bộ thành tiền đầy đủ; mở xem thường: chỉ đồng bộ khi dữ liệu đổi
    function nap(dongBo) {
        dongBo = dongBo === true;
        var da = daChon(), t = thangChon();
        S.d = null; S.mo = {}; S.doiChieu = null; S.chon = {}; anPhu();   // đổi dự án / tháng: xoá dữ liệu cũ ngay (không giữ số kỳ trước)
        nho(); ganUrl();
        if (!da || !t) { rong("Chọn dự án và tháng để xem sản lượng – thu nhập của người lao động.", false, "fa-hand-point-up"); return; }
        var lan = ++_lan;
        $("#sltnBang").html("<div class='sltn-rong' role='status'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i>Đang tính sản lượng – thu nhập…</div>");
        banNut(true);
        return api(API + "ds", { DuAnId: da, Thang: t, DongBo: dongBo ? 1 : 0 }).then(function (d) {
            if (lan !== _lan) return;
            S.d = chuanBi(d); ve();
        }, function (m) { if (lan === _lan) rong(m, true); }).always(function () { if (lan === _lan) banNut(false); });
    }

    /* ---------- lọc ---------- */
    var LOC = [
        { k: "tat", ten: "Tất cả", f: function () { return true; } },
        { k: "tien", ten: "Có thu nhập", f: function (p) { return n(p.ThanhTien) > 0.5; } },
        { k: "con", ten: "Còn phải trả", f: function (p) { return n(p.ConLai) > 0.5; } },
        { k: "thua", ten: "Chi thừa", f: function (p) { return n(p.ConLai) < -0.5; } },
        { k: "chuachi", ten: "Chưa có chi trả", f: function (p) { return n(p.ThanhTien) > 0.5 && !n(p.CoChiTra); } },
        { k: "khongcc", ten: "Chi trả không có chấm công", f: function (p) { return n(p.CoChiTra) && !(n(p.ThanhTien) > 0.5); } }
    ];
    function dsLoc() {
        var f = (LOC.filter(function (x) { return x.k === S.loc; })[0] || LOC[0]).f, tu = boDau(S.tim).trim();
        return S.d.Nguoi.filter(function (p) { return trongNhom(p) && f(p) && (!tu || p._tim.indexOf(tu) >= 0); });
    }

    /* ---------- vẽ ---------- */
    function cachTen(c) { return c === "SANLUONG" ? "Sản lượng" : c === "TRON" ? "Nhiều cách" : c === "GIO" ? "Theo giờ" : (c || ""); }
    // 13/12 (chủ dự án «giao diện còn xấu»): một dải số liệu gọn (quan trọng trước: thu nhập → đã chi → còn phải trả → chi thừa),
    // không lặp tên dự án (đã ở ô chọn), bảng 9 cột một dòng / người, cột tên ghim trái; ô «Còn phải trả» / «Chi thừa» bấm là lọc.
    // nhãn nguồn số liệu (theo hình «Dữ liệu từ Excel»): chấm công lấy từ phần mềm; đã chi trả lấy từ tệp Excel chuyển khoản (Drive, nhãn drive-ck)
    // hay nhập trên phần mềm; đã đối chiếu tệp thì báo tên tệp + số người khớp
    var TEN_NGUON = { "drive-ck": "tệp Excel chuyển khoản (Drive)", "ke-thua-lk": "lô chuyển khoản kế thừa" };
    function nguonHtml() {
        var m = {}, coChi = 0;
        dsNguoi().forEach(function (p) { if (!n(p.CoChiTra)) return; coChi++; String(p.NguonChiTra || "").split(",").forEach(function (x) { x = x.trim(); m[x || "pm"] = 1; }); });
        var ds = Object.keys(m), excel = ds.some(function (x) { return x === "drive-ck"; });
        var chi = !coChi ? "chưa có chi trả" : ds.map(function (x) { return x === "pm" ? "nhập trên phần mềm" : (TEN_NGUON[x] || x); }).join(" + ");
        var tip = "Chấm công / sản lượng: phần mềm (Chấm công dự án) · Đã chi trả: " + chi;
        var h = "<span class='sltn-nhan nguon" + (excel ? " excel" : "") + "' id='sltnNguon' title='" + esc(tip) + "'><i class='fas " + (excel ? "fa-file-excel" : "fa-database") + "' aria-hidden='true'></i>" +
            (excel ? "Dữ liệu chi trả từ Excel" : "Dữ liệu từ phần mềm") + "</span>";
        var dc = S.doiChieu;
        if (dc) h += "<span class='sltn-nhan nguon excel' title='" + esc("Đối chiếu tệp «" + dc.tep + "» · sheet «" + dc.sheet + "» — bấm để xem lại") + "' data-lam='xemdc' role='button' tabindex='0'><i class='fas fa-balance-scale' aria-hidden='true'></i>Đã đối chiếu Excel · khớp " + dc.khop + "/" + dc.soTep + "</span>";
        return h;
    }
    function tongNhom() {   // thẻ số khi lọc nhóm: cộng lại từ dòng người (cùng nguồn ds); không lọc thì dùng tổng máy chủ
        if (!S.nhom) return S.d.Tong || {};
        var T = { ThanhTien: 0, TienOT: 0, ChiTra: 0, DaTamUng: 0, SoNguoiCoTien: 0, SoNguoi: 0, Gio: 0, OT: 0, KL: 0 };
        dsNguoi().forEach(function (p) {
            T.ThanhTien += n(p.ThanhTien); T.TienOT += n(p.TienOT); T.ChiTra += n(p.ChiTra); T.DaTamUng += n(p.DaTamUng); T.SoNguoi++;
            if (n(p.ThanhTien) > 0.5) T.SoNguoiCoTien++; T.Gio += n(p.Gio); T.OT += n(p.OT); T.KL += n(p.KL);
        });
        return T;
    }
    function veNhom() {   // ô chọn nhóm: chỉ các nhóm có người trong tháng, kèm số người
        var $s = $("#sltnNhom"), dem = {}, tong = S.d ? S.d.Nguoi.length : 0;
        if (S.d) S.d.Nguoi.forEach(function (p) { dem[p._nhom] = (dem[p._nhom] || 0) + 1; });
        if (S.nhom && !dem[S.nhom]) S.nhom = "";
        $s.html("<option value=''>Tất cả nhóm" + (tong ? " (" + tong + ")" : "") + "</option>" + NHOM.filter(function (x) { return dem[x.k]; }).map(function (x) {
            return "<option value='" + x.k + "'" + (x.k === S.nhom ? " selected" : "") + ">" + esc(x.ten) + " (" + dem[x.k] + ")</option>";
        }).join(""));
        var cur = NHOM.filter(function (x) { return x.k === S.nhom; })[0];
        $("#sltnNhomTen").text(cur ? (cur.ngan || cur.ten) : "Tất cả nhóm").attr("title", cur ? cur.ten : "").toggleClass("trong", !cur);
        $(".sltn-o-nhom").toggleClass("on", !!cur);
    }
    function ve() {
        veNhom();   // trước tongNhom(): bỏ nhóm không có người trong tháng
        var d = S.d, da = d.DuAn || {}, T = tongNhom();
        var con = 0, thua = 0, soCon = 0, soThua = 0;
        dsNguoi().forEach(function (p) { var c = n(p.ConLai); if (c > 0.5) { con += c; soCon++; } else if (c < -0.5) { thua += -c; soThua++; } });
        var khoa = d.ChotLyDo ? "<span class='sltn-nhan khoa' title='Tháng đã chốt — số tiền lấy theo số đã lưu, không tính lại'><i class='fas fa-lock' aria-hidden='true'></i>" + esc(d.ChotLyDo) + "</span>"
            : "<span class='sltn-nhan mo' title='Số tạm tính theo chấm công hiện tại — sẽ cố định khi chốt Bảng tiền công'><i class='fas fa-lock-open' aria-hidden='true'></i>Chưa chốt · số tạm tính</span>";
        var pv = d.PhamVi ? "<span class='sltn-nhan'><i class='fas fa-user-friends' aria-hidden='true'></i>Chỉ người bạn phụ trách</span>" : "";
        var avDa = w.SBDuAnAnh ? w.SBDuAnAnh.html(da.Id || daChon(), da.MaDuAn, { sua: true, ten: da.TenDuAn }) : "";   // 13/12: ảnh đại diện dự án cạnh QR
        $("#sltnDau").html(avDa + qrDa(da.Id || daChon())).removeAttr("hidden");
        if (!d.Nguoi.length) { $("#sltnThe").html("<div class='sltn-trangthai'>" + khoa + pv + nguonHtml() + "</div>").removeAttr("hidden"); veBang(); return; }   // các vùng bước / lọc đã ẩn ở anPhu()   // tháng rỗng: chỉ trạng thái + «Không có dữ liệu», không vẽ số 0
        function o(cls, nhan, so, phu, loc) {
            return (loc ? "<button type='button' class='sltn-so " + cls + "' data-loc='" + loc + "' title='Bấm để lọc'>" : "<div class='sltn-so " + cls + "'>") +
                "<small>" + nhan + "</small><b>" + so + "</b><em>" + phu + "</em>" + (loc ? "</button>" : "</div>");
        }
        var locNhom = S.nhom ? "<span class='sltn-nhan' title='Thẻ số và bước 1, 2, 4 đang lọc theo nhóm; bảng kê / chuyển khoản / Xuất Excel vẫn cả dự án'><i class='fas fa-filter' aria-hidden='true'></i>" + esc($("#sltnNhomTen").text()) + "</span>" : "";
        $("#sltnThe").html("<div class='sltn-trangthai'>" + khoa + pv + locNhom + nguonHtml() + "</div>" +
            o("chinh", "Tổng thu nhập", tien(T.ThanhTien), "OT " + tien(T.TienOT)) +
            o("", "Đã chi trả", tien(T.ChiTra), n(T.DaTamUng) ? "tạm ứng " + tien(T.DaTamUng) : "theo chi trả đã nhập") +
            o("duong", "Còn phải trả", tien(con), soCon + " người", "con") +
            o("am", "Chi thừa", tien(thua), soThua + " người", "thua") +
            o("", "Người có thu nhập", n(T.SoNguoiCoTien) + " / " + n(T.SoNguoi), "trên danh sách tháng") +
            o("", "Giờ công · OT", (so(T.Gio, 1) || "0") + " · " + (so(T.OT, 1) || "0"), "khối lượng " + (so(T.KL, 0) || "0"))).removeAttr("hidden");
        veBuoc();
    }
    function veBang() {
        var d = S.d, ds = dsLoc(), daId = (d.DuAn && d.DuAn.Id) || daChon();
        if (!d.Nguoi.length) { rong("Không có dữ liệu chấm công / chi trả của dự án trong tháng này."); return; }
        if (!ds.length) { rong("Không có dữ liệu phù hợp bộ lọc."); return; }
        var t = { g: 0, o: 0, k: 0, tt: 0, ot: 0, ct: 0, cl: 0 };
        var h = ["<table><thead><tr><th class='c-ten'>Người lao động</th><th>Giờ công</th><th>Giờ OT</th><th>Khối lượng</th><th>Đơn giá</th><th>Tiền OT</th><th>Thành tiền</th><th>Đã chi trả</th><th>Còn lại</th></tr></thead><tbody>"];
        ds.forEach(function (p, i) {
            t.g += n(p.Gio); t.o += n(p.OT); t.k += n(p.KL); t.tt += n(p.ThanhTien); t.ot += n(p.TienOT); t.ct += n(p.ChiTra); t.cl += n(p.ConLai);
            var cl = n(p.ConLai), clCls = cl > 0.5 ? "duong" : cl < -0.5 ? "am" : "dung", moRa = !!S.mo[p.Khoa], coViec = p._viec.length > 0;
            var dgTip = [cachTen(p.Cach), n(p.SoDonGia) > 1 ? n(p.SoDonGia) + " đơn giá — xem theo việc" : "", n(p.DonGiaOT) ? "đơn giá OT " + so(p.DonGiaOT) : ""].filter(Boolean).join(" · ");
            var ghi = !n(p.CoChiTra) && n(p.ThanhTien) > 0.5 ? "chưa có chi trả" : (n(p.CoChiTra) && !(n(p.ThanhTien) > 0.5) ? "chi trả không có chấm công" : "");
            var phu = [p.MaNhanSu, p.NoiLamViec].filter(Boolean).join(" · ");
            h.push("<tr class='ng" + (moRa ? " mo-ra" : "") + "' data-k='" + esc(p.Khoa) + "'>" +
                "<td class='c-ten'><div class='ten-o'>" +
                    (coViec ? "<button type='button' class='mo' aria-expanded='" + moRa + "' title='Sản lượng theo việc'><i class='fas fa-chevron-right' aria-hidden='true'></i></button>" : "<span class='mo-cho' aria-hidden='true'></span>") +
                    qrNg(p.NhanSuId, daId) +
                    "<span class='chu'><b><span class='stt'>" + (i + 1) + ".</span> " + esc(p.HoTen || "") + "</b><small title='" + esc(phu) + "'>" + esc(phu) + "</small>" +
                    "<small class='dt'>Thành tiền <b>" + tien(p.ThanhTien) + "</b> · còn lại <b class='" + clCls + "'>" + (Math.abs(cl) > 0.5 ? tien(cl) : "✓") + "</b></small></span></div></td>" +
                "<td class='so'>" + so(p.Gio) + "</td><td class='so'>" + so(p.OT) + "</td>" +
                "<td class='so'>" + so(p.KL, 0) + (n(p.OKL) ? " <small class='phu'>+" + so(p.OKL, 0) + " OT</small>" : "") + "</td>" +
                "<td class='so' title='" + esc(dgTip) + "'>" + (n(p.DonGiaThuong) ? so(p.DonGiaThuong) : "") + (n(p.SoDonGia) > 1 || p.Cach === "TRON" ? " <i class='fas fa-layer-group phu' aria-label='nhiều đơn giá'></i>" : p.Cach === "SANLUONG" ? " <small class='phu'>/SL</small>" : "") + "</td>" +
                "<td class='so'>" + (n(p.TienOT) ? tien(p.TienOT) : "") + "</td>" +
                "<td class='so tt' title='" + (n(p.TienThem) ? "gồm thưởng thêm " + tien(p.TienThem) : "") + "'>" + tien(p.ThanhTien) + "</td>" +
                "<td class='so' title='" + esc([n(p.DaTamUng) ? "tạm ứng " + tien(p.DaTamUng) : "", p.NgayChi ? "chi ngày " + p.NgayChi : "", ghi].filter(Boolean).join(" · ")) + "'>" + (n(p.CoChiTra) ? tien(p.ChiTra) : "<small class='phu'>" + (ghi ? "chưa chi" : "") + "</small>") + "</td>" +
                "<td class='so cl " + clCls + "'>" + (Math.abs(cl) > 0.5 ? tien(cl) : "<i class='fas fa-check' aria-label='đủ'></i>") + "</td></tr>");
            if (moRa || S.coSo) h.push(chiTietHtml(p));
        });
        h.push("<tr class='tong'><td class='c-ten'>Tổng " + ds.length + " người</td><td class='so'>" + so(t.g) + "</td><td class='so'>" + so(t.o) + "</td><td class='so'>" + so(t.k, 0) +
            "</td><td></td><td class='so'>" + tien(t.ot) + "</td><td class='so tt'>" + tien(t.tt) + "</td><td class='so'>" + tien(t.ct) + "</td><td class='so cl " + (t.cl > 0.5 ? "duong" : t.cl < -0.5 ? "am" : "") + "'>" + tien(t.cl) + "</td></tr>");
        h.push("</tbody></table>");
        $("#sltnBang").html(h.join(""));
    }
    function chiTietHtml(p) {
        var h = "<tr class='ct'><td colspan='9'><table class='viec'><thead><tr><th>Mã</th><th>Công việc</th><th>Cách tính</th><th>Ngày</th><th>Giờ</th><th>Giờ OT</th><th>Khối lượng</th><th>KL OT</th><th>Đơn giá</th><th>Hệ số</th><th>Tiền trong giờ</th><th>Tiền OT</th><th>Thành tiền</th></tr></thead><tbody>";
        p._viec.forEach(function (v) {
            h += "<tr><td>" + esc(v.Ma || "") + "</td><td>" + esc(v.TenGoi || "") + "</td><td class='giua'>" + esc(cachTen(v.Cach)) + "</td><td class='so'>" + n(v.SoNgay) +
                "</td><td class='so'>" + so(v.Gio) + "</td><td class='so'>" + so(v.OT) + "</td><td class='so'>" + so(v.KL, 0) + "</td><td class='so'>" + so(v.OKL, 0) +
                "</td><td class='so'>" + so(v.DonGia) + (n(v.SoDonGia) > 1 ? "<span class='mo-nhat'>" + n(v.SoDonGia) + " mức</span>" : "") + "</td><td class='so'>" + (n(v.HeSo) && n(v.HeSo) !== 1 ? so(v.HeSo) : "") +
                "</td><td class='so'>" + tien(v.TienTrongGio) + "</td><td class='so'>" + (n(v.TienOT) ? tien(v.TienOT) : "") + "</td><td class='so'><b>" + tien(v.ThanhTien) + "</b></td></tr>";
        });
        return h + "</tbody></table></td></tr>";
    }

    /* ---------- QUY TRÌNH 6 BƯỚC (13/12 bản 3, theo «Prototype kế toán tiền công HINOVA») ----------
       1 Tổng hợp chấm công (theo kỳ tuần, rà soát) · 2 Chấm sản lượng (việc / ĐVT, rà soát) · 3 So với kế hoạch (khung dùng chung SBKhDuTru.soSanh)
       · 4 Tính tiền công (bảng 9 cột sẵn có + cơ sở tính) · 5 Bảng kê chi (làm tròn từng người, trình → người chủ trì xác nhận → «Chốt Bảng tiền công» sẵn có)
       · 6 Chuyển khoản MB (6 cột sheet «Mb ck», 3 điều kiện mới cho xuất). Rà soát / trình / xác nhận lưu ở máy chủ (lệnh rs / ky), quyền kiểm trong SP.
       Số tiền không tính lại ở đây: bước 1–2 cộng từ dòng từng ngày của cùng nguồn (NgayCT), bước 4–6 dùng số tháng của máy chủ. */
    var BUOC = [
        { s: 1, ten: "Tổng hợp chấm công", ic: "fa-calendar-check" },
        { s: 2, ten: "Chấm sản lượng", ic: "fa-tasks" },
        { s: 3, ten: "So sánh kế hoạch – thực tế", ic: "fa-balance-scale" },
        { s: 4, ten: "Tính tiền công", ic: "fa-calculator" },
        { s: 5, ten: "Bảng kê chi tiền công", ic: "fa-file-signature" },
        { s: 6, ten: "Chuyển khoản MB", ic: "fa-university" }
    ];
    var TT_KY = ["Nháp", "Chờ chủ trì xác nhận", "Chủ trì đã xác nhận"];
    function qk() { return (S.d && S.d.QuyenKy) || {}; }
    function daChot() { return !!(S.d && (S.d.ChotLyDo || qk().DaChot)); }
    function coGhi() { return !!qk().Ghi && !daChot(); }
    function dmy(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) : ""; }
    // kỳ công: cả tháng + từng tuần thứ Hai → Chủ nhật, cắt theo tháng
    function kyDs() {
        var t = (S.d && S.d.Thang) || thangChon(); if (!t) return [];
        var y = +t.slice(0, 4), m = +t.slice(5, 7), cuoi = new Date(y, m, 0).getDate(), a = [{ k: "", ten: "Cả tháng" }], bd = 1, i = 1;
        for (var d = 1; d <= cuoi; d++) {
            var thu = new Date(y, m - 1, d).getDay();
            if (thu === 0 || d === cuoi) {
                var tu = t + "-" + ("0" + bd).slice(-2), den = t + "-" + ("0" + d).slice(-2);
                a.push({ k: tu + "|" + den, ten: "Tuần " + i + " · " + dmy(tu) + "–" + dmy(den), tu: tu, den: den }); bd = d + 1; i++;
            }
        }
        return a;
    }
    function trongKy(D) { if (!S.ky) return true; var p = S.ky.split("|"); return D >= p[0] && D <= p[1]; }
    function lamTron(x) { var L = n(S.d.Ky.LamTron) || 1; x = n(x); return x > 0.5 ? Math.round(x / L) * L : 0; }
    function rsCua(b, k) { return ((S.d._rs[b] || {})[lo(k)]) || null; }
    function nhanRs(r) { return r ? "<span class='sltn-rs da' title='" + esc((r.Nguoi || "") + " · " + (r.Luc || "") + (r.GhiChu ? " · " + r.GhiChu : "")) + "'><i class='fas fa-check-circle' aria-hidden='true'></i>Đã rà soát</span>" : "<span class='sltn-rs'>Chưa rà soát</span>"; }
    function oChon(k) { return coGhi() ? "<input type='checkbox' class='sltn-cb' data-k='" + esc(k) + "'" + (S.chon[k] ? " checked" : "") + " aria-label='Chọn' />" : ""; }

    /* --- số liệu từng bước --- */
    function dongNguoi(p) { return p.NhanSuId ? (S.d._ng[lo(p.NhanSuId)] || []).filter(function (x) { return trongKy(x.D); }) : []; }
    function b1Ds() {
        var tu = boDau(S.tim).trim();
        return dsNguoi().map(function (p) {
            var a = dongNguoi(p), ngay = {}, nd = {}, g = 0, o = 0;
            a.forEach(function (x) { g += n(x.G); o += n(x.O); if (n(x.G) + n(x.O) + n(x.K) + n(x.OK) > 0) ngay[x.D] = 1; if (x.ND) nd[String(x.ND).trim()] = 1; });
            return { p: p, a: a, g: g, o: o, soNgay: Object.keys(ngay).length, ghi: Object.keys(nd).join(" · "), rs: rsCua(1, p.Khoa) };
        }).filter(function (r) { return r.a.length && (!tu || r.p._tim.indexOf(tu) >= 0); });
    }
    function b2Ds() {
        var m = {}, tu = boDau(S.tim).trim(), ids = null;
        if (S.nhom) { ids = {}; dsNguoi().forEach(function (p) { if (p.NhanSuId) ids[lo(p.NhanSuId)] = 1; }); }
        S.d.NgayCT.forEach(function (x) {
            if (!trongKy(x.D) || (ids && !ids[lo(x.N)])) return;
            var k = lo(x.V), v = m[k] = m[k] || { k: x.V, vt: S.d._vt[k] || {}, nguoi: {}, luot: 0, coKL: 0, khongKL: 0, dv: {}, g: 0, o: 0, t: 0 };
            var kl = n(x.K) + n(x.OK), dv = x.DV ? String(x.DV).trim() : "";
            v.luot++; if (kl > 0) v.coKL++; else v.khongKL++;
            v.g += n(x.G); v.o += n(x.O); v.t += n(x.T);   // 14/12: T (= Tien) đã gồm tiền OT — trước cộng thêm TO_ → bước 2 thừa đúng tiền OT (26.cly.dhdn T11: 81.578.750 thay 70.905.000)
            if (kl > 0) v.dv[dv] = (v.dv[dv] || 0) + kl;
            var ng = v.nguoi[lo(x.N)] = v.nguoi[lo(x.N)] || { luot: 0, g: 0, dv: {} }; ng.luot++; ng.g += n(x.G) + n(x.O); if (kl > 0) ng.dv[dv] = (ng.dv[dv] || 0) + kl;
        });
        return Object.keys(m).map(function (k) {
            var v = m[k]; v.soDv = Object.keys(v.dv).filter(Boolean).length; v.thieuDv = v.dv[""] > 0; v.rs = rsCua(2, v.k);
            v.tim = boDau((v.vt.Ma || "") + " " + (v.vt.TenGoi || "")); return v;
        }).filter(function (v) { return !tu || v.tim.indexOf(tu) >= 0; }).sort(function (a, b) { return String(a.vt.Ma || "").localeCompare(String(b.vt.Ma || "")); });
    }
    function bangKe() {
        var ds = S.d.Nguoi.filter(function (p) { return n(p.ConLai) > 0.5; }).map(function (p) { return { p: p, goc: n(p.ConLai), tron: lamTron(p.ConLai) }; });
        var t = { goc: 0, tron: 0, tt: 0, ct: 0, thieuTk: 0 };
        ds.forEach(function (r) { t.goc += r.goc; t.tron += r.tron; if (!String(r.p.SoTaiKhoan || "").trim() || !String(r.p.NganHang || "").trim()) t.thieuTk++; });
        S.d.Nguoi.forEach(function (p) { t.tt += n(p.ThanhTien); t.ct += n(p.ChiTra); });
        return { ds: ds, t: t };
    }
    function dieuKienMb() {
        var bk = bangKe(), k = S.d.Ky || {}, xn = n(k.TrangThai) === 2;
        var tongDung = xn ? Math.abs(n(k.TongXacNhan) - bk.t.tron) < 1 : daChot();
        return [
            { ok: xn || daChot(), ten: "Bảng kê đã được người chủ trì xác nhận (hoặc tháng đã chốt Bảng tiền công)", phu: xn ? "xác nhận " + (k.NguoiXacNhan || "") + " · " + (k.NgayXacNhan || "") : daChot() ? S.d.ChotLyDo || "đã chốt" : TT_KY[n(k.TrangThai)] || "Nháp" },
            { ok: bk.ds.length > 0 && !bk.t.thieuTk, ten: "Mọi người nhận tiền có số tài khoản + ngân hàng", phu: bk.t.thieuTk ? bk.t.thieuTk + " người thiếu — bổ sung ở hồ sơ" : bk.ds.length + " người" },
            { ok: bk.ds.length > 0 && tongDung, ten: "Tổng chuyển khoản khớp tổng bảng kê đã xác nhận", phu: xn ? tien(bk.t.tron) + " / " + tien(k.TongXacNhan) + (tongDung ? "" : " — số đã đổi sau khi xác nhận, trình lại") : tien(bk.t.tron) }
        ];
    }

    /* --- thanh bước + điều hướng --- */
    function veThanhBuoc() {
        var d = S.d, b1 = b1Ds(), da1 = b1.filter(function (r) { return r.rs; }).length;
        var keepKy = S.ky; S.ky = ""; var b2 = b2Ds(); S.ky = keepKy;
        var thieu = b2.filter(function (v) { return v.thieuDv; }).length, da2 = b2.filter(function (v) { return v.rs; }).length;
        var dk = dieuKienMb(), soDk = dk.filter(function (x) { return x.ok; }).length, tt = n(d.Ky.TrangThai);
        var phu = {
            1: b1.length ? da1 + "/" + b1.length + " đã rà soát" : "không có chấm công",
            2: thieu ? thieu + " việc thiếu ĐVT" : da2 + "/" + b2.length + " việc đã rà soát",
            3: "dự trù ↔ đã chấm",
            4: tien(d.Tong.ThanhTien) + " đ",
            5: daChot() ? "Đã chốt" : TT_KY[tt] || "Nháp",
            6: soDk + "/3 điều kiện"
        };
        var xong = { 1: b1.length && da1 === b1.length, 2: b2.length && !thieu && da2 === b2.length, 3: false, 4: n(d.Tong.ThanhTien) > 0, 5: tt === 2 || daChot(), 6: soDk === 3 };
        if (CO_DINH) {
            // 14/12 chủ dự án «khi click vào tab thì chọn đúng chức năng trong số 6 chức năng đó»: thanh 6 bước giữ nguyên hình,
            // mỗi ô là LINK mở đúng chức năng menu (menu trái sáng đúng mục), không đổi tab tại chỗ
            $("#sltnBuoc").html("<ol class='sltn-buoc' aria-label='Quy trình kế toán tiền công — 6 chức năng'>" + BUOC.map(function (b) {
                var on = S.buoc === b.s;
                return "<li><a href='" + urlBuoc(b.s) + "' data-buoc-url='" + b.s + "' class='" + (on ? "on " : "") + (xong[b.s] ? "xong" : "") + "'" + (on ? " aria-current='page'" : "") + ">" +
                    "<span class='so'>" + (xong[b.s] && !on ? "✓" : b.s) + "</span><span class='chu'><b>" + esc(b.ten) + "</b><small>" + esc(phu[b.s]) + "</small></span></a></li>";
            }).join("") + "</ol>").removeAttr("hidden");
            var ol1 = $("#sltnBuoc ol")[0], on1 = $("#sltnBuoc a.on")[0];
            if (ol1 && on1 && ol1.scrollWidth > ol1.clientWidth) ol1.scrollLeft = on1.parentNode.offsetLeft - (ol1.clientWidth - on1.parentNode.offsetWidth) / 2;
            var tr = S.buoc > 1 ? BUOC[S.buoc - 2] : null, sau = S.buoc < 6 ? BUOC[S.buoc] : null;
            $("#sltnDieuHuong").html((tr ? "<a class='btn btn-default' href='" + urlBuoc(tr.s) + "' title='Chức năng trước trong quy trình tiền công'><i class='fas fa-chevron-left' aria-hidden='true'></i><span>" + esc(tr.ten) + "</span></a>" : "<span></span>") +
                "<span class='vt'>Bước " + S.buoc + "/6 · " + esc(phu[S.buoc]) + "</span>" +
                (sau ? "<a class='btn btn-default chinh' href='" + urlBuoc(sau.s) + "' title='Chức năng tiếp theo trong quy trình tiền công'><span>" + esc(sau.ten) + "</span><i class='fas fa-chevron-right' aria-hidden='true'></i></a>" : "<span></span>")).removeAttr("hidden");
            return;
        }
        $("#sltnBuoc").html("<ol class='sltn-buoc' role='tablist' aria-label='Quy trình kế toán tiền công'>" + BUOC.map(function (b) {
            var on = S.buoc === b.s;
            return "<li><button type='button' role='tab' data-buoc='" + b.s + "' class='" + (on ? "on " : "") + (xong[b.s] ? "xong" : "") + "' aria-selected='" + on + "'>" +
                "<span class='so'>" + (xong[b.s] && !on ? "✓" : b.s) + "</span>"   /* ký tự, không <i>: theme.css xoá nền span chỉ có một <i> */ +
                "<span class='chu'><b>" + esc(b.ten) + "</b><small>" + esc(phu[b.s]) + "</small></span></button></li>";
        }).join("") + "</ol>").removeAttr("hidden");
        var ol = $("#sltnBuoc ol")[0], on = $("#sltnBuoc button.on")[0];   // điện thoại: thanh bước cuộn ngang → đưa bước đang mở vào giữa
        if (ol && on && ol.scrollWidth > ol.clientWidth) ol.scrollLeft = on.parentNode.offsetLeft - (ol.clientWidth - on.parentNode.offsetWidth) / 2;
        $("#sltnDieuHuong").html("<button type='button' class='btn btn-default' data-di='-1'" + (S.buoc === 1 ? " disabled" : "") + "><i class='fas fa-chevron-left' aria-hidden='true'></i><span>Bước trước</span></button>" +
            "<span class='vt'>Bước " + S.buoc + "/6 · " + esc(BUOC[S.buoc - 1].ten) + "</span>" +
            "<button type='button' class='btn btn-default chinh' data-di='1'" + (S.buoc === 6 ? " disabled" : "") + "><span>Bước sau</span><i class='fas fa-chevron-right' aria-hidden='true'></i></button>").removeAttr("hidden");
    }
    function chipHtml(ds, cur) {
        return ds.map(function (x) { return "<button type='button' role='tab' data-loc='" + x.k + "' class='" + (cur === x.k ? "on" : "") + "' aria-selected='" + (cur === x.k) + "'>" + esc(x.ten) + "<span>" + x.c + "</span></button>"; }).join("");
    }
    var LOC_B = {
        1: [{ k: "tat", ten: "Tất cả", f: function () { return true; } }, { k: "ghi", ten: "Có ghi chú", f: function (r) { return !!r.ghi; } },
            { k: "chua", ten: "Chưa rà soát", f: function (r) { return !r.rs; } }, { k: "da", ten: "Đã rà soát", f: function (r) { return !!r.rs; } }],
        2: [{ k: "tat", ten: "Tất cả", f: function () { return true; } }, { k: "thieu", ten: "Thiếu ĐVT", f: function (v) { return v.thieuDv; } },
            { k: "nhieu", ten: "Nhiều ĐVT", f: function (v) { return v.soDv > 1; } }, { k: "khongkl", ten: "Có lượt không khối lượng", f: function (v) { return v.khongKL > 0; } },
            { k: "chua", ten: "Chưa rà soát", f: function (v) { return !v.rs; } }],
        5: [{ k: "tat", ten: "Tất cả", f: function () { return true; } }, { k: "lech", ten: "Có chênh lệch làm tròn", f: function (r) { return Math.abs(r.tron - r.goc) >= 1; } },
            { k: "thieutk", ten: "Thiếu tài khoản", f: function (r) { return !String(r.p.SoTaiKhoan || "").trim() || !String(r.p.NganHang || "").trim(); } }]
    };
    function caDuAn(fn) { var k = S.nhom; S.nhom = ""; try { return fn(); } finally { S.nhom = k; } }
    function ghiNhom() { return S.nhom ? "<p class='sltn-qt'><i class='fas fa-filter' aria-hidden='true'></i>Bảng kê và chuyển khoản luôn tính <b>cả dự án</b> (không lọc theo nhóm nhân sự) để số trình / xác nhận không bị cắt.</p>" : ""; }
    function locB(b, ds) { var c = S.locB[b] || "tat", f = (LOC_B[b].filter(function (x) { return x.k === c; })[0] || LOC_B[b][0]).f; return ds.filter(f); }
    function veLoc(b, ds) {
        var $l = $("#sltnLoc").removeAttr("hidden"), co = !!LOC_B[b] || b === 4;
        $l.find(".sltn-chip").prop("hidden", !co).html(b === 4 ? LOC.map(function (x) { return { k: x.k, ten: x.ten, c: dsNguoi().filter(x.f).length }; }).reduce(function (h, x) { return h + chipHtml([x], S.loc); }, "")
            : co ? chipHtml(LOC_B[b].map(function (x) { return { k: x.k, ten: x.ten, c: ds.filter(x.f).length }; }), S.locB[b] || "tat") : "");
        var $k = $l.find(".sltn-ky-o").prop("hidden", b > 2);
        if (b <= 2) $k.find("select").html(kyDs().map(function (x) { return "<option value='" + x.k + "'" + (x.k === S.ky ? " selected" : "") + ">" + esc(x.ten) + "</option>"; }).join(""));
        $l.find("#sltnTim").prop("hidden", b === 3).attr("placeholder", b === 2 ? "Tìm công việc…" : "Tìm tên, mã, CCCD, số tài khoản…").val(S.tim);
    }
    function tacVu(h) { if (h) $("#sltnTacVu").html(h).removeAttr("hidden"); else $("#sltnTacVu").attr("hidden", true).empty(); }
    function quyTac(t) { return "<p class='sltn-qt'><i class='fas fa-info-circle' aria-hidden='true'></i>" + t + "</p>"; }
    function nutRs(b, so) {
        if (!coGhi()) return daChot() ? "<span class='sltn-nhan khoa'><i class='fas fa-lock' aria-hidden='true'></i>Tháng đã chốt — chỉ xem</span>" : "<span class='mo-nhat'>Bạn chỉ có quyền xem.</span>";
        return "<span class='dem'>Đã chọn <b>" + so + "</b></span>" +
            "<button type='button' class='btn btn-default chinh' data-rs='" + b + "'" + (so ? "" : " disabled") + "><i class='fas fa-check-double' aria-hidden='true'></i><span>Đánh dấu đã rà soát</span></button>" +
            "<button type='button' class='btn btn-default' data-rs-bo='" + b + "'" + (so ? "" : " disabled") + "><i class='fas fa-undo' aria-hidden='true'></i><span>Bỏ đánh dấu</span></button>";
    }
    function soChon() { return Object.keys(S.chon).filter(function (k) { return S.chon[k]; }).length; }

    function veBuoc() {
        if (!S.d || !S.d.Nguoi.length) return;
        veThanhBuoc();
        var b = S.buoc;
        if (b === 1) return veB1();
        if (b === 2) return veB2();
        if (b === 3) return veB3();
        if (b === 4) { veLoc(4); tacVu("<button type='button' class='btn btn-default' id='sltnCoSo' aria-pressed='" + S.coSo + "'><i class='fas fa-" + (S.coSo ? "compress-alt" : "search-dollar") + "' aria-hidden='true'></i><span>" + (S.coSo ? "Thu gọn cơ sở tính" : "Xem cơ sở tính") + "</span></button>" +
            quyTac("Tiền trong giờ = giờ (hoặc khối lượng) × đơn giá × hệ số · Tiền OT = giờ OT × đơn giá OT · Thành tiền = trong giờ + OT + thưởng thêm. Đơn giá lấy theo công việc dự án (cùng Bảng tiền công); bấm tên người để xem từng việc.")); return veBang(); }
        if (b === 5) return veB5();
        return veB6();
    }

    /* --- bước 1: tổng hợp chấm công --- */
    function veB1() {
        var tat = b1Ds(); veLoc(1, tat);
        var ds = locB(1, tat), cot = S.ky ? (function () { var p = S.ky.split("|"), a = []; for (var d = +p[0].slice(8); d <= +p[1].slice(8); d++) a.push({ tu: p[0].slice(0, 8) + ("0" + d).slice(-2), den: p[0].slice(0, 8) + ("0" + d).slice(-2) }); return a; })() : kyDs().slice(1);
        var da = tat.filter(function (r) { return r.rs; }).length, soC = soChon();
        tacVu("<span class='tien-do'><b>" + da + "/" + tat.length + "</b> người đã rà soát</span>" + nutRs(1, soC) +
            "<a class='btn btn-default' href='/ChamCongNhanSuDuAn/Index?duAnId=" + encodeURIComponent(daChon()) + "&tab=canxuly' title='Sai lệch giờ, tự khai chờ duyệt — người quản lý chấm công xác nhận ở màn Chấm công dự án'><i class='fas fa-user-check' aria-hidden='true'></i><span>Sai lệch cần quản lý xác nhận</span></a>" +
            quyTac("Kế toán rà soát giờ công từng người theo kỳ; sai lệch do người quản lý chấm công xác nhận ở màn Chấm công dự án. Chỉ dữ liệu đã rà soát mới đưa vào bảng kê chi (bước 5 nhắc khi còn người chưa rà soát)."));
        if (!ds.length) { rong(tat.length ? "Không có dữ liệu phù hợp bộ lọc." : "Không có chấm công trong kỳ này."); return; }
        var thu = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"];
        var h = ["<table class='b1'><thead><tr><th class='c-chon'>" + (coGhi() ? "<input type='checkbox' class='sltn-cb-tat' aria-label='Chọn tất cả' />" : "") + "</th><th class='c-ten'>Người lao động</th>"];
        cot.forEach(function (c) { h.push("<th>" + (S.ky ? dmy(c.tu) + "<small>" + thu[new Date(c.tu).getDay()] + "</small>" : dmy(c.tu) + "–" + dmy(c.den)) + "</th>"); });
        h.push("<th>Tổng giờ</th><th>Giờ OT</th><th>Ngày</th><th class='c-ghi'>Ghi chú</th><th>Rà soát</th></tr></thead><tbody>");
        var tg = 0, to = 0;
        ds.forEach(function (r, i) {
            tg += r.g; to += r.o;
            h.push("<tr" + (r.rs ? " class='da-rs'" : "") + "><td class='c-chon'>" + oChon(r.p.Khoa) + "</td><td class='c-ten'><div class='ten-o'>" + qrNg(r.p.NhanSuId, daChon()) + "<span class='chu'><b><span class='stt'>" + (i + 1) + ".</span> " + esc(r.p.HoTen || "") + "</b><small>" + esc([r.p.MaNhanSu, r.p.NoiLamViec].filter(Boolean).join(" · ")) + "</small></span></div></td>");
            cot.forEach(function (c) {
                var g = 0, o = 0; r.a.forEach(function (x) { if (x.D >= c.tu && x.D <= c.den) { g += n(x.G); o += n(x.O); } });
                h.push("<td class='so'>" + (so(g, 2) || (o ? "0" : "<span class='mo-nhat'>·</span>")) + (o ? "<small class='phu'>+" + so(o, 2) + " OT</small>" : "") + "</td>");
            });
            h.push("<td class='so tt'>" + (so(r.g, 2) || "0") + "</td><td class='so'>" + so(r.o, 2) + "</td><td class='so'>" + r.soNgay + "</td><td class='c-ghi' title='" + esc(r.ghi) + "'>" + esc(r.ghi) + "</td><td class='giua'>" + nhanRs(r.rs) + "</td></tr>");
        });
        h.push("<tr class='tong'><td></td><td class='c-ten'>Tổng " + ds.length + " người</td>" + cot.map(function () { return "<td></td>"; }).join("") + "<td class='so tt'>" + so(tg, 2) + "</td><td class='so'>" + so(to, 2) + "</td><td></td><td></td><td></td></tr></tbody></table>");
        $("#sltnBang").html(h.join(""));
    }

    /* --- bước 2: chấm sản lượng theo công việc --- */
    function klDv(dv) { return Object.keys(dv).filter(function (k) { return dv[k] > 0; }).map(function (k) { return "<span class='sltn-dv" + (k ? "" : " thieu") + "'>" + so(dv[k], 0) + " " + esc(k || "chưa có ĐVT") + "</span>"; }).join(""); }
    function veB2() {
        var tat = b2Ds(); veLoc(2, tat);
        var ds = locB(2, tat), da = tat.filter(function (v) { return v.rs; }).length, thieu = tat.filter(function (v) { return v.thieuDv; }).length, so_ = soChon();
        tacVu("<span class='tien-do'><b>" + da + "/" + tat.length + "</b> việc đã rà soát" + (thieu ? " · <b class='am'>" + thieu + "</b> việc thiếu ĐVT" : "") + "</span>" + nutRs(2, so_) +
            "<a class='btn btn-default' href='/ChamCongNhanSuDuAn/Index?slnhanh=1&duAnId=" + encodeURIComponent(daChon()) + "&thang=" + thangChon() + "' title='Bổ sung ĐVT / khối lượng — chọn theo công việc dự án'><i class='fas fa-keyboard' aria-hidden='true'></i><span>Nhập nhanh sản lượng</span></a>" +
            quyTac("Khối lượng chỉ cộng trong cùng một đơn vị tính — việc có nhiều ĐVT hiện riêng từng đơn vị, không cộng gộp. Lượt thiếu ĐVT: chọn ĐVT theo công việc dự án ở Nhập nhanh sản lượng."));
        if (!ds.length) { rong(tat.length ? "Không có dữ liệu phù hợp bộ lọc." : "Không có sản lượng trong kỳ này."); return; }
        var ten = {}; S.d.Nguoi.forEach(function (p) { if (p.NhanSuId) ten[lo(p.NhanSuId)] = p.HoTen; });
        var h = ["<table class='b2'><thead><tr><th class='c-chon'>" + (coGhi() ? "<input type='checkbox' class='sltn-cb-tat' aria-label='Chọn tất cả' />" : "") + "</th><th class='c-ten'>Công việc</th><th>Người</th><th>Lượt nhập</th><th>Có KL</th><th>Không KL</th><th class='c-dv'>Khối lượng theo ĐVT</th><th>Giờ</th><th>Giờ OT</th><th>Thành tiền</th><th>Rà soát</th></tr></thead><tbody>"];
        ds.forEach(function (v) {
            var moRa = !!S.mo["v" + v.k], soNg = Object.keys(v.nguoi).length;
            h.push("<tr class='ng" + (moRa ? " mo-ra" : "") + (v.rs ? " da-rs" : "") + "' data-k='v" + esc(v.k) + "'><td class='c-chon'>" + oChon(v.k) + "</td><td class='c-ten'><div class='ten-o'><button type='button' class='mo' aria-expanded='" + moRa + "' title='Theo người'><i class='fas fa-chevron-right' aria-hidden='true'></i></button>" +
                "<span class='chu'><b>" + esc(v.vt.TenGoi || "Công việc") + "</b><small>" + esc([v.vt.Ma, cachTen(v.vt.Cach)].filter(Boolean).join(" · ")) + (v.soDv > 1 ? " · <b class='am'>nhiều ĐVT</b>" : "") + "</small></span></div></td>" +
                "<td class='so'>" + soNg + "</td><td class='so'>" + v.luot + "</td><td class='so'>" + v.coKL + "</td><td class='so" + (v.khongKL ? " canh" : "") + "'>" + (v.khongKL || "") + "</td>" +
                "<td class='c-dv'>" + (klDv(v.dv) || "<span class='mo-nhat'>—</span>") + "</td><td class='so'>" + so(v.g, 2) + "</td><td class='so'>" + so(v.o, 2) + "</td><td class='so tt'>" + tien(v.t) + "</td><td class='giua'>" + nhanRs(v.rs) + "</td></tr>");
            if (moRa) {
                h.push("<tr class='ct'><td colspan='11'><table class='viec'><thead><tr><th>Người lao động</th><th>Lượt</th><th>Giờ (gồm OT)</th><th>Khối lượng theo ĐVT</th></tr></thead><tbody>");
                Object.keys(v.nguoi).forEach(function (k) { var x = v.nguoi[k]; h.push("<tr><td>" + esc(ten[k] || "—") + "</td><td class='so'>" + x.luot + "</td><td class='so'>" + so(x.g, 2) + "</td><td>" + (klDv(x.dv) || "") + "</td></tr>"); });
                h.push("</tbody></table></td></tr>");
            }
        });
        h.push("</tbody></table>"); $("#sltnBang").html(h.join(""));
    }

    /* --- bước 3: so với kế hoạch (khung dùng chung của Kế hoạch chi phí / Nhập nhanh sản lượng) --- */
    function veB3() {
        veLoc(3); tacVu(quyTac("So dự trù người × công việc trong kế hoạch chi phí với khối lượng / tiền đã chấm (luỹ kế dự án). Việc chưa có dự trù hiện «Ngoài dự trù» — không đánh giá đạt / vượt khi thiếu kế hoạch. Tháng này: thu nhập <b>" + tien(S.d.Tong.ThanhTien) + " đ</b>."));
        var da = daChon(), o = duAnObj() || S.d.DuAn || {};
        $("#sltnBang").html("<div class='sltn-ss'><div class='sltn-rong' role='status'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i>Đang tải so sánh với kế hoạch…</div></div>");
        (w.SBKhDuTru ? $.Deferred().resolve().promise() : $.ajax({ url: "/js/sb-kh-dutru.js?v=0712lk", dataType: "script", cache: true })).then(function () {
            if (S.buoc !== 3 || da !== daChon() || !w.SBKhDuTru) return;
            w.SBKhDuTru.soSanh(da, (o.MaDuAn ? o.MaDuAn + " — " : "") + (o.TenDuAn || ""), $("#sltnBang .sltn-ss"));
        }, function () { $("#sltnBang .sltn-ss").html("<div class='sltn-rong loi'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i>Không nạp được khung so sánh kế hoạch — tải lại trang.</div>"); });
    }

    /* --- bước 5: bảng kê chi + luồng trình duyệt --- */
    function veB5() {
        var bk = bangKe(), k = S.d.Ky, tt = n(k.TrangThai), q = qk(); veLoc(5, bk.ds);
        var chuaRs = caDuAn(b1Ds).filter(function (r) { return !r.rs; }).length;
        var buocLuong = [
            { ok: !chuaRs, ten: "Rà soát chấm công", phu: chuaRs ? chuaRs + " người chưa rà soát" : "đủ" },
            { ok: tt >= 1 || daChot(), ten: "Kế toán lập & trình", phu: k.NguoiTrinh ? k.NguoiTrinh + " · " + (k.NgayTrinh || "") : "chưa trình" },
            { ok: tt === 2 || daChot(), ten: "Chủ trì xác nhận", phu: tt === 2 ? (k.NguoiXacNhan || "") + " · " + (k.NgayXacNhan || "") : (q.ChuTri ? "chủ trì: " + q.ChuTri : "người chủ trì dự án") },
            { ok: daChot(), ten: "Chốt Bảng tiền công", phu: daChot() ? (S.d.ChotLyDo || "đã chốt") : "duyệt chính thức", url: "/BangLuongChinhLy" },
            { ok: daChot() && bk.ds.length === 0, ten: "Chi trả", phu: "đã chi " + tien(bk.t.ct) }
        ];
        var nut = [];
        if (!daChot()) {
            if (q.Ghi && tt === 0) nut.push("<button type='button' class='btn btn-default chinh' data-ky='trinh'" + (bk.ds.length ? "" : " disabled") + "><i class='fas fa-paper-plane' aria-hidden='true'></i><span>Trình chủ trì xác nhận</span></button>");
            if (q.Ghi && tt === 1) nut.push("<button type='button' class='btn btn-default' data-ky='huytrinh'><i class='fas fa-undo' aria-hidden='true'></i><span>Huỷ trình</span></button>");
            if (q.XacNhan && tt === 1) nut.push("<button type='button' class='btn btn-default chinh' data-ky='xacnhan'><i class='fas fa-check' aria-hidden='true'></i><span>Xác nhận bảng kê</span></button>");
            if (q.XacNhan && tt >= 1) nut.push("<span class='sltn-tralai'><label class='sr-only' for='sltnLyDo'>Lý do trả lại</label><input type='text' id='sltnLyDo' class='form-control' maxlength='500' placeholder='Lý do trả lại…' /><button type='button' class='btn btn-default' data-ky='tralai'><i class='fas fa-reply' aria-hidden='true'></i><span>Trả lại</span></button></span>");
            if (tt === 2) nut.push("<a class='btn btn-default chinh' href='/BangLuongChinhLy' title='Duyệt chính thức: chốt Bảng tiền công sản lượng của dự án tháng này'><i class='fas fa-lock' aria-hidden='true'></i><span>Chốt Bảng tiền công</span></a>");
        }
        var lt = [1, 100, 500, 1000, 5000, 10000], moLt = q.Ghi && tt === 0 && !daChot();
        var doiSo = tt >= 1 && Math.abs(n(tt === 2 ? k.TongXacNhan : k.TongTrinh) - bk.t.tron) >= 1;
        tacVu("<div class='sltn-luong' aria-label='Luồng trình duyệt'>" + buocLuong.map(function (x, i) {
                return "<span class='" + (x.ok ? "ok" : "") + "'><i class='fas " + (x.ok ? "fa-check-circle" : "fa-circle") + "' aria-hidden='true'></i><b>" + (i + 1) + ". " + esc(x.ten) + "</b><small>" + esc(x.phu) + "</small></span>";
            }).join("<i class='fas fa-angle-right mui' aria-hidden='true'></i>") + "</div>" +
            "<div class='sltn-tacvu-hang'><label class='sltn-lt'>Làm tròn<select id='sltnLamTron' class='form-control'" + (moLt ? "" : " disabled") + ">" + lt.map(function (x) { return "<option value='" + x + "'" + (x === n(k.LamTron) ? " selected" : "") + ">" + (x === 1 ? "Không làm tròn" : "Đến " + tien(x) + " đ") + "</option>"; }).join("") + "</select></label>" +
            nut.join("") + "<button type='button' class='btn btn-default' id='sltnHoSo' title='Hồ sơ trình duyệt: Bảng thanh toán tiền lương theo mẫu + danh sách chuyển khoản + sản lượng theo việc + đối chiếu chi trả'><i class='fas fa-file-excel' aria-hidden='true'></i><span>Hồ sơ trình duyệt</span></button></div>" +
            (k.LyDoTraLai && tt === 0 ? "<p class='sltn-canh'><i class='fas fa-reply' aria-hidden='true'></i>Bị trả lại: " + esc(k.LyDoTraLai) + "</p>" : "") +
            (chuaRs && tt === 0 ? "<p class='sltn-canh'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i>Còn " + chuaRs + " người chưa rà soát chấm công (bước 1) — vẫn trình được, người chủ trì sẽ thấy số này.</p>" : "") +
            (doiSo ? "<p class='sltn-canh'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i>Số bảng kê đã đổi sau khi " + (tt === 2 ? "xác nhận" : "trình") + " (" + tien(tt === 2 ? k.TongXacNhan : k.TongTrinh) + " → " + tien(bk.t.tron) + ") — người chủ trì trả lại để trình lại.</p>" : "") +
            ghiNhom() + (tt < 2 && !daChot() ? quyTac("Bảng kê chưa được chủ trì xác nhận / chưa chốt Bảng tiền công thì chưa lập lệnh chuyển khoản chính thức (bước 6 chỉ xuất bản nháp).") : "") +
            (S.d.KyLS.length ? "<details class='sltn-ls'><summary>Lịch sử (" + S.d.KyLS.length + ")</summary><ul>" + S.d.KyLS.map(function (l) {
                var ten = { lamtron: "Đổi làm tròn " + (l.LamTron ? tien(l.LamTron) : ""), trinh: "Trình " + tien(l.TongTien), huytrinh: "Huỷ trình", xacnhan: "Xác nhận " + tien(l.TongTien), tralai: "Trả lại" }[l.Lam] || l.Lam;
                return "<li><b>" + esc(l.Ngay) + "</b> · " + esc(l.Nguoi || "") + " · " + esc(ten) + (l.GhiChu ? " — " + esc(l.GhiChu) : "") + "</li>";
            }).join("") + "</ul></details>" : ""));
        var ds = locB(5, bk.ds);
        if (!bk.ds.length) { rong("Không còn khoản phải chi trong tháng (mọi người đã chi đủ hoặc chưa có thu nhập).", false, "fa-check-circle"); return; }
        if (!ds.length) { rong("Không có dữ liệu phù hợp bộ lọc."); return; }
        var h = ["<table class='b5'><thead><tr><th class='c-ten'>Người lao động</th><th class='c-tk'>Tài khoản nhận</th><th>Thành tiền</th><th>Đã chi trả</th><th>Còn phải chi</th><th>Số chi (làm tròn)</th><th>Chênh lệch</th></tr></thead><tbody>"];
        var t = { tt: 0, ct: 0, goc: 0, tron: 0 };
        ds.forEach(function (r, i) {
            var p = r.p, thieu = !String(p.SoTaiKhoan || "").trim() || !String(p.NganHang || "").trim(); t.tt += n(p.ThanhTien); t.ct += n(p.ChiTra); t.goc += r.goc; t.tron += r.tron;
            h.push("<tr><td class='c-ten'><div class='ten-o'>" + qrNg(p.NhanSuId, daChon()) + "<span class='chu'><b><span class='stt'>" + (i + 1) + ".</span> " + esc(p.HoTen || "") + "</b><small>" + esc([p.MaNhanSu, p.CCCD].filter(Boolean).join(" · ")) + "</small></span></div></td>" +
                "<td class='c-tk'>" + (thieu ? "<span class='sltn-dv thieu'>Thiếu " + (!String(p.SoTaiKhoan || "").trim() ? "số tài khoản" : "ngân hàng") + "</span>" : "<b>" + esc(String(p.SoTaiKhoan).trim()) + "</b><small>" + esc(String(p.NganHang).trim()) + "</small>") + "</td>" +
                "<td class='so'>" + tien(p.ThanhTien) + "</td><td class='so'>" + (n(p.ChiTra) ? tien(p.ChiTra) : "") + "</td><td class='so'>" + tien(r.goc) + "</td><td class='so tt'>" + tien(r.tron) + "</td><td class='so" + (Math.abs(r.tron - r.goc) >= 1 ? " canh" : "") + "'>" + (Math.abs(r.tron - r.goc) >= 1 ? tien(r.tron - r.goc) : "") + "</td></tr>");
        });
        h.push("<tr class='tong'><td class='c-ten'>Tổng " + ds.length + " người</td><td></td><td class='so'>" + tien(t.tt) + "</td><td class='so'>" + tien(t.ct) + "</td><td class='so'>" + tien(t.goc) + "</td><td class='so tt'>" + tien(t.tron) + "</td><td class='so'>" + tien(t.tron - t.goc) + "</td></tr></tbody></table>");
        $("#sltnBang").html(h.join(""));
    }

    /* --- bước 6: chuyển khoản MB --- */
    function noiDungCk() { var da = S.d.DuAn || {}; return "chi tien cong " + hoaKhongDau(da.MaDuAn || da.TenDuAn || "").toLowerCase() + " T" + (+S.d.Thang.slice(5, 7)); }
    function veB6() {
        veLoc(6); var dk = dieuKienMb(), du = dk.every(function (x) { return x.ok; }), bk = bangKe();
        tacVu("<ol class='sltn-dk'>" + dk.map(function (x, i) { return "<li class='" + (x.ok ? "ok" : "") + "'><i class='fas " + (x.ok ? "fa-check-circle" : "fa-times-circle") + "' aria-hidden='true'></i><b>0" + (i + 1) + ". " + esc(x.ten) + "</b><small>" + esc(x.phu) + "</small></li>"; }).join("") + "</ol>" +
            "<div class='sltn-tacvu-hang'><button type='button' class='btn btn-default chinh' id='sltnXuatMb'" + (du ? "" : " disabled title='Chưa đủ 3 điều kiện'") + "><i class='fas fa-file-excel' aria-hidden='true'></i><span>Xuất Excel MB</span></button>" +
            "<button type='button' class='btn btn-default' id='sltnXuatMbNhap' title='Bản nháp để kiểm tra — có dòng «BẢN NHÁP», không dùng chuyển khoản'><i class='fas fa-file-alt' aria-hidden='true'></i><span>Bản nháp</span></button>" +
            "<span class='tien-do'>Tổng chuyển khoản <b>" + tien(bk.t.tron) + " đ</b> · " + bk.ds.length + " người</span></div>" +
            ghiNhom() + quyTac("Sáu cột theo sheet «Mb ck» (số tiền = số chi đã làm tròn ở bảng kê). Chỉ xuất tệp chuyển khoản chính thức khi đủ 3 điều kiện."));
        if (!bk.ds.length) { rong("Không còn khoản phải chuyển trong tháng.", false, "fa-check-circle"); return; }
        var nd = noiDungCk(), h = ["<table class='b6'><thead><tr><th>STT</th><th>Số tài khoản</th><th class='c-ten'>Tên người thụ hưởng</th><th>Ngân hàng</th><th>Số tiền</th><th>Nội dung</th></tr></thead><tbody>"];
        bk.ds.forEach(function (r, i) {
            var p = r.p, tk = String(p.SoTaiKhoan || "").trim(), nh = String(p.NganHang || "").trim();
            h.push("<tr><td class='so'>" + (i + 1) + "</td><td>" + (tk ? esc(tk) : "<span class='sltn-dv thieu'>Thiếu</span>") + "</td><td class='c-ten'>" + esc(hoaKhongDau(p.ChuTaiKhoan || p.HoTen)) + "</td><td>" + (nh ? esc(nh) : "<span class='sltn-dv thieu'>Thiếu</span>") + "</td><td class='so tt'>" + tien(r.tron) + "</td><td>" + esc(nd) + "</td></tr>");
        });
        h.push("<tr class='tong'><td></td><td></td><td class='c-ten'>Tổng</td><td></td><td class='so tt'>" + tien(bk.t.tron) + "</td><td></td></tr></tbody></table>");
        $("#sltnBang").html(h.join(""));
    }
    function xuatMb(nhap) {
        if (!w.kendo || !kendo.ooxml) { bao(false, "Chưa nạp được thư viện Excel — tải lại trang."); return; }
        if (!nhap && !dieuKienMb().every(function (x) { return x.ok; })) { bao(false, "Chưa đủ 3 điều kiện xuất tệp chuyển khoản."); return; }
        var d = S.d, ma = String((d.DuAn && d.DuAn.MaDuAn) || "duan").replace(/[^\w.-]+/g, "_");
        kendo.saveAs({ dataURI: new kendo.ooxml.Workbook({ creator: "SmartBee", sheets: [sheetMbck(d, nhap)] }).toDataURL(), fileName: "MB_ck_" + ma + "_T" + d.Thang.slice(5, 7) + "-" + d.Thang.slice(0, 4) + (nhap ? "_NHAP" : "") + ".xlsx" });
    }

    /* --- ghi: rà soát / kỳ --- */
    function guiRs(b, bo) {
        var ks = Object.keys(S.chon).filter(function (k) { return S.chon[k]; }); if (!ks.length) return;
        api(API + "rs", { DuAnId: daChon(), Thang: thangChon(), Buoc: b, Khoa: ks, Bo: bo ? 1 : 0 }).then(function () {
            bao(true, (bo ? "Đã bỏ đánh dấu " : "Đã đánh dấu rà soát ") + ks.length + (b === 2 ? " việc." : " người.")); S.chon = {}; nap();
        }, function (m) { bao(false, m); });
    }
    function guiKy(lam, $nut) {
        var bk = bangKe(), d = { DuAnId: daChon(), Thang: thangChon(), Lam: lam };
        if (lam === "lamtron") d.LamTron = +$("#sltnLamTron").val();
        if (lam === "trinh" || lam === "xacnhan") d.TongTien = Math.round(bk.t.tron);
        if (lam === "tralai") { d.LyDo = $.trim($("#sltnLyDo").val() || ""); if (!d.LyDo) { bao(false, "Nhập lý do trả lại."); $("#sltnLyDo").trigger("focus"); return; } }
        if ($nut) $nut.prop("disabled", true);
        api(API + "ky", d).then(function () {
            bao(true, { lamtron: "Đã đổi mức làm tròn.", trinh: "Đã trình người chủ trì xác nhận.", huytrinh: "Đã huỷ trình.", xacnhan: "Đã xác nhận bảng kê.", tralai: "Đã trả lại bảng kê." }[lam]); nap();
        }, function (m) { bao(false, m); if ($nut) $nut.prop("disabled", false); });
    }

    /* ---------- XUẤT EXCEL theo mẫu ---------- */
    var B = { color: "#9aa5b5", size: 1 }, VIEN = { borderTop: B, borderBottom: B, borderLeft: B, borderRight: B };
    var DAU = { bold: true, background: "#dbe5f1", textAlign: "center", verticalAlign: "center", wrap: true, fontSize: 11 };
    function c0(v, x) { return $.extend({ value: v == null ? "" : v, fontSize: 11, fontFamily: "Times New Roman" }, x || {}); }
    function cv(v, x) { return $.extend({ value: v == null ? "" : v, fontSize: 11, fontFamily: "Times New Roman", verticalAlign: "center" }, VIEN, x || {}); }
    function cs(v, x) { v = Math.round(n(v) * 100) / 100; return cv(v || "", $.extend({ format: "#,##0.##", textAlign: "right" }, x || {})); }
    function ct(v, x) { v = Math.round(n(v) * 10) / 10; return cv(v || "", $.extend({ format: "#,##0", textAlign: "right" }, x || {})); }
    function hoaKhongDau(s) { return boDau(s).toUpperCase().replace(/\s+/g, " ").trim(); }
    function sheetBangLuong(d) {
        var da = d.DuAn || {}, m = d.Thang.slice(5, 7), y = d.Thang.slice(0, 4), NC = 10;
        var ds = d.Nguoi.filter(function (p) { return n(p.ThanhTien) > 0.5; });
        var rows = [
            { cells: [c0(da.TenDonVi || "", { colSpan: NC, bold: true, fontSize: 12 })] },
            { cells: [c0(da.DiaChiDonVi || "", { colSpan: NC, italic: true })] },
            { cells: [c0("")] },
            { cells: [c0("BẢNG THANH TOÁN TIỀN LƯƠNG " + String(da.TenDuAn || da.MaDuAn || "").toUpperCase() + " - THÁNG " + m + "/" + y, { colSpan: NC, bold: true, fontSize: 14, textAlign: "center" })], height: 28 },
            { cells: [c0("Mã dự án: " + (da.MaDuAn || "") + (d.ChotLyDo ? " · " + d.ChotLyDo : " · Chưa chốt (số tạm tính)"), { colSpan: NC, italic: true, textAlign: "center", color: "#555555" })] },
            { cells: ["STT", "HỌ VÀ TÊN", "Nơi làm việc", "Giờ Công / Khối lượng", "Giờ công OT", "Đơn giá OT", "Thành Tiền OT", "Đơn giá thường", "Thành Tiền", "Ghi chú"].map(function (t) { return cv(t, DAU); }), height: 36 }
        ];
        var tg = 0, tot = 0, ttot = 0, tt = 0, gioCong = 0;
        ds.forEach(function (p, i) {
            var sl = p.Cach === "SANLUONG", tron = p.Cach === "TRON";
            var luong = sl ? n(p.KL) : n(p.Gio), ot = sl ? n(p.OKL) : n(p.OT);
            var ghi = [];
            if (sl) ghi.push("Năng suất (khối lượng)");
            if (tron || n(p.SoDonGia) > 1) ghi.push("Nhiều đơn giá — xem sheet «Sản lượng theo việc»");
            if (n(p.TienThem)) ghi.push("Thưởng thêm " + tien(p.TienThem));
            tg += sl ? 0 : luong; gioCong += n(p.Gio); tot += ot; ttot += n(p.TienOT); tt += n(p.ThanhTien);
            rows.push({ cells: [cv(i + 1, { textAlign: "center" }), cv(p.HoTen || ""), cv(p.NoiLamViec || ""), cs(luong), cs(ot), cs(tron ? 0 : p.DonGiaOT), ct(p.TienOT),
                cs(tron || n(p.SoDonGia) > 1 ? 0 : p.DonGiaThuong), ct(p.ThanhTien, { bold: true }), cv(ghi.join("; "), { wrap: true })] });
        });
        rows.push({ cells: [cv("", { background: "#f2f5f9" }), cv("Tổng", { bold: true, background: "#f2f5f9" }), cv("", { background: "#f2f5f9" }), cs(tg, { bold: true, background: "#f2f5f9" }), cs(tot, { bold: true, background: "#f2f5f9" }),
            cv("", { background: "#f2f5f9" }), ct(ttot, { bold: true, background: "#f2f5f9" }), cv("", { background: "#f2f5f9" }), ct(tt, { bold: true, background: "#f2f5f9" }), cv("", { background: "#f2f5f9" })] });
        rows.push({ cells: [c0("")] });
        rows.push({ cells: [c0("Đơn giá bình quân: " + (gioCong ? Math.round(tt / gioCong).toLocaleString("vi-VN") : "—") + " đồng/h (tổng thành tiền ÷ tổng giờ công)", { colSpan: NC, italic: true })] });
        rows.push({ cells: [c0("")] });
        rows.push({ cells: [c0("", { colSpan: 6 }), c0("Ngày ..... tháng ..... năm " + y, { colSpan: 4, italic: true, textAlign: "center" })] });
        rows.push({ cells: [c0("NGƯỜI LẬP", { colSpan: 2, bold: true, textAlign: "center" }), c0("QUẢN LÝ", { colSpan: 2, bold: true, textAlign: "center" }), c0("KẾ TOÁN", { colSpan: 3, bold: true, textAlign: "center" }), c0("TỔNG GIÁM ĐỐC", { colSpan: 3, bold: true, textAlign: "center" })] });
        rows.push({ cells: [c0("(Ký, ghi rõ họ tên)", { colSpan: 2, italic: true, textAlign: "center" }), c0("(Ký, ghi rõ họ tên)", { colSpan: 2, italic: true, textAlign: "center" }), c0("(Ký, ghi rõ họ tên)", { colSpan: 3, italic: true, textAlign: "center" }), c0("(Ký, đóng dấu)", { colSpan: 3, italic: true, textAlign: "center" })] });
        return { title: ("Bảng lương T" + (+m)).slice(0, 31), columns: [40, 190, 170, 95, 75, 85, 105, 95, 115, 220].map(function (x) { return { width: x }; }), rows: rows, freezePane: { rowSplit: 6, colSplit: 2 } };
    }
    // «Mb ck» 6 cột (13/12 bản 3): số tiền = số chi đã làm tròn ở bảng kê (bước 5); chưa đủ điều kiện (bước 6) → ghi «BẢN NHÁP»
    function sheetMbck(d, nhap) {
        var da = d.DuAn || {}, m = d.Thang.slice(5, 7), nd = noiDungCk(), bk = bangKe();
        var rows = [{ cells: [c0((nhap ? "BẢN NHÁP — CHƯA ĐỦ ĐIỀU KIỆN CHUYỂN KHOẢN · " : "") + "DANH SÁCH CHUYỂN KHOẢN — " + String(da.TenDuAn || "").toUpperCase() + " — THÁNG " + m + "/" + d.Thang.slice(0, 4), { colSpan: 6, bold: true, fontSize: 13, color: nhap ? "#c00000" : "#000000" })] },
            { cells: [c0("Số tiền = còn phải trả (thành tiền − đã chi trả), làm tròn " + (n(d.Ky.LamTron) > 1 ? "đến " + tien(d.Ky.LamTron) + " đ" : "không") + (bk.t.thieuTk ? " · " + bk.t.thieuTk + " người thiếu số tài khoản / ngân hàng" : ""), { colSpan: 6, italic: true, color: "#555555" })] },
            { cells: ["STT", "Số tài khoản", "Tên người thụ hưởng", "Ngân hàng", "Số tiền", "Nội dung"].map(function (t) { return cv(t, DAU); }) }];
        bk.ds.forEach(function (r, i) {
            var p = r.p;
            rows.push({ cells: [cv(i + 1, { textAlign: "center" }), cv(String(p.SoTaiKhoan || "").trim()), cv(hoaKhongDau(p.ChuTaiKhoan || p.HoTen)), cv(String(p.NganHang || "").trim()), ct(r.tron), cv(nd)] });
        });
        rows.push({ cells: [cv(""), cv("Tổng", { bold: true }), cv(""), cv(""), ct(bk.t.tron, { bold: true }), cv("")] });
        return { title: "Mb ck", columns: [40, 140, 210, 150, 110, 260].map(function (x) { return { width: x }; }), rows: rows, freezePane: { rowSplit: 3 } };
    }
    function sheetTheoViec(d) {
        var rows = [{ cells: ["STT", "Họ và tên", "Mã việc", "Công việc", "Cách tính", "Số ngày", "Giờ", "Giờ OT", "Khối lượng", "KL OT", "Đơn giá", "Hệ số", "Tiền trong giờ", "Tiền OT", "Thành tiền"].map(function (t) { return cv(t, DAU); }) }], i = 0;
        d.Nguoi.forEach(function (p) {
            if (!p._viec.length) return; i++;
            p._viec.forEach(function (v, j) {
                rows.push({ cells: [cv(j ? "" : i, { textAlign: "center" }), cv(j ? "" : p.HoTen), cv(String(v.Ma || "").trim()), cv(String(v.TenGoi || "").trim()), cv(cachTen(v.Cach)), cs(v.SoNgay), cs(v.Gio), cs(v.OT), cs(v.KL), cs(v.OKL),
                    cs(v.DonGia), cs(n(v.HeSo) !== 1 ? v.HeSo : 0), ct(v.TienTrongGio), ct(v.TienOT), ct(v.ThanhTien, { bold: true })] });
            });
        });
        return { title: "Sản lượng theo việc", columns: [40, 180, 90, 220, 85, 60, 60, 60, 85, 70, 85, 55, 105, 95, 110].map(function (x) { return { width: x }; }), rows: rows, freezePane: { rowSplit: 1, colSplit: 2 } };
    }
    function sheetChiTra(d) {
        var rows = [{ cells: ["STT", "Họ và tên", "CCCD", "Thành tiền (phần mềm)", "Đã chi trả", "Tạm ứng", "Thuế TNCN", "Thực nhận", "Còn lại (+ thiếu / − thừa)", "Ghi chú"].map(function (t) { return cv(t, DAU); }) }];
        d.Nguoi.forEach(function (p, i) {
            var g = !n(p.CoChiTra) && n(p.ThanhTien) > 0.5 ? "Chưa có chi trả" : n(p.CoChiTra) && !(n(p.ThanhTien) > 0.5) ? "Chi trả không có chấm công tháng này" : "";
            rows.push({ cells: [cv(i + 1, { textAlign: "center" }), cv(p.HoTen), cv(String(p.CCCD || "")), ct(p.ThanhTien), ct(p.ChiTra), ct(p.DaTamUng), ct(p.ThueTncn), ct(p.ThucNhan),
                ct(p.ConLai, { color: n(p.ConLai) < -0.5 ? "#c00000" : n(p.ConLai) > 0.5 ? "#9c5700" : "#000000", bold: true }), cv(g)] });
        });
        return { title: "Đối chiếu chi trả", columns: [40, 190, 110, 120, 110, 95, 90, 110, 130, 230].map(function (x) { return { width: x }; }), rows: rows, freezePane: { rowSplit: 1, colSplit: 2 } };
    }
    function sheetDoiChieuTep(dc) {
        var rows = [{ cells: [c0("Đối chiếu với tệp «" + dc.tep + "» — sheet «" + dc.sheet + "»", { colSpan: 6, bold: true })] },
            { cells: ["STT", "Họ và tên", "Tệp", "Phần mềm", "Chênh lệch (PM − tệp)", "Ghi chú"].map(function (t) { return cv(t, DAU); }) }];
        dc.dong.forEach(function (r, i) { rows.push({ cells: [cv(i + 1, { textAlign: "center" }), cv(r.ten), ct(r.tep), ct(r.pm), ct(r.lech, { bold: true }), cv(r.ghi)] }); });
        return { title: "Đối chiếu tệp", columns: [40, 200, 120, 120, 140, 260].map(function (x) { return { width: x }; }), rows: rows, freezePane: { rowSplit: 2 } };
    }
    // Xuất Excel: tệp dùng để chuyển khoản → lấy lại số với đồng bộ đầy đủ rồi mới xuất (giữ lọc / dòng mở / đối chiếu đang có)
    var _dangXuat = false;
    function xuat() {
        if (!S.d) { bao(false, "Chọn dự án và tháng rồi tải dữ liệu trước."); return; }
        if (!w.kendo || !kendo.ooxml) { bao(false, "Chưa nạp được thư viện Excel — tải lại trang."); return; }
        if (_dangXuat) return;
        var da = daChon(), t = thangChon(), lan = _lan, $b = $("#sltnXuat, .sltn-hop [data-lam='xuat']");
        _dangXuat = true; $b.prop("disabled", true);
        api(API + "ds", { DuAnId: da, Thang: t, DongBo: 1 }).then(function (d) {
            if (lan !== _lan || da !== daChon() || t !== thangChon()) return;   // người dùng đã đổi dự án / tháng trong lúc chờ
            S.d = chuanBi(d); ve(); ghiTep();
        }, function (m) { bao(false, m); }).always(function () { _dangXuat = false; $b.prop("disabled", false); });
    }
    function ghiTep() {
        if (!S.d.Nguoi.length) { bao(false, "Không có dữ liệu để xuất."); return; }
        var d = S.d, sh = [sheetBangLuong(d), sheetMbck(d, !dieuKienMb().every(function (x) { return x.ok; })), sheetTheoViec(d), sheetChiTra(d)];
        if (S.doiChieu) sh.push(sheetDoiChieuTep(S.doiChieu));
        var ma = String((d.DuAn && d.DuAn.MaDuAn) || "duan").replace(/[^\w.-]+/g, "_");
        kendo.saveAs({ dataURI: new kendo.ooxml.Workbook({ creator: "SmartBee", sheets: sh }).toDataURL(), fileName: "SanLuong_ThuNhap_" + ma + "_T" + d.Thang.slice(5, 7) + "-" + d.Thang.slice(0, 4) + ".xlsx" });
    }

    /* ---------- ĐỐI CHIẾU TỆP ---------- */
    function napSheetJs() {
        if (w.XLSX) return $.Deferred().resolve().promise();
        return $.ajax({ url: "/lib/sheetjs/xlsx.full.min.js", dataType: "script", cache: true });
    }
    function docTep(file) {
        var dfd = $.Deferred(), r = new FileReader();
        r.onload = function (e) { try { dfd.resolve(XLSX.read(new Uint8Array(e.target.result), { type: "array" })); } catch (x) { dfd.reject("Không đọc được tệp Excel."); } };
        r.onerror = function () { dfd.reject("Không đọc được tệp."); };
        r.readAsArrayBuffer(file); return dfd.promise();
    }
    // tìm sheet có dòng đầu bảng «HỌ VÀ TÊN» + «Thành tiền» (ưu tiên sheet tên có «lương»)
    function timBang(wb) {
        var ung = [];
        wb.SheetNames.forEach(function (ten) {
            var a = XLSX.utils.sheet_to_json(wb.Sheets[ten], { header: 1, raw: true, defval: "" });
            for (var i = 0; i < Math.min(a.length, 40); i++) {
                var dong = a[i].map(function (x) { return chuanTen(x); });
                var cTen = dong.findIndex(function (x) { return x === "ho va ten" || x === "ho ten" || x === "ten nguoi lao dong"; });
                if (cTen < 0) continue;
                var cTien = -1;
                dong.forEach(function (x, j) { if (x === "thanh tien") cTien = j; });
                if (cTien < 0) dong.forEach(function (x, j) { if (x.indexOf("thanh tien") === 0 && x.indexOf("ot") < 0) cTien = j; });
                if (cTien < 0) dong.forEach(function (x, j) { if (x.indexOf("so tien") >= 0 || x.indexOf("thuc nhan") >= 0) cTien = j; });
                if (cTien < 0) continue;
                ung.push({ sheet: ten, a: a, dau: i, cTen: cTen, cTien: cTien, diem: (chuanTen(ten).indexOf("luong") >= 0 ? 2 : 0) + (chuanTen(ten).indexOf("ck") >= 0 ? -1 : 0) });
                break;
            }
        });
        ung.sort(function (x, y) { return y.diem - x.diem; });
        return ung[0] || null;
    }
    function doiChieu(file) {
        if (!S.d || !S.d.Nguoi) { bao(false, "Chọn dự án và tháng rồi tải dữ liệu trước khi đối chiếu."); return; }
        napSheetJs().then(function () { return docTep(file); }).then(function (wb) {
            var b = timBang(wb);
            if (!b) { bao(false, "Không tìm thấy bảng có cột «Họ và tên» + «Thành tiền» trong tệp."); return; }
            var tep = {}, thuTu = [];
            for (var i = b.dau + 1; i < b.a.length; i++) {
                var ten = String(b.a[i][b.cTen] || "").trim(), k = chuanTen(ten), v = b.a[i][b.cTien];
                if (!k || k === "tong" || k.indexOf("tong cong") === 0) { if (k.indexOf("tong") === 0) break; continue; }
                v = typeof v === "number" ? v : +(String(v).replace(/[^\d,.-]/g, "").replace(/\./g, "").replace(",", ".")) || 0;
                if (!tep[k]) { tep[k] = { ten: ten, tien: 0 }; thuTu.push(k); }
                tep[k].tien += v;
            }
            var pm = {}; S.d.Nguoi.forEach(function (p) { var k = chuanTen(p.HoTen); if (!k) return; pm[k] = pm[k] || { ten: p.HoTen, tien: 0 }; pm[k].tien += n(p.ThanhTien); });
            var dong = [], khop = 0, tongTep = 0, tongPm = 0;
            thuTu.forEach(function (k) {
                var t = tep[k], p = pm[k]; tongTep += t.tien;
                if (!p) { dong.push({ ten: t.ten, tep: t.tien, pm: 0, lech: -t.tien, ghi: "Chỉ có trong tệp (phần mềm chưa có chấm công tháng này)" }); return; }
                var lech = Math.round(p.tien - t.tien);
                if (Math.abs(lech) < 1) khop++; else dong.push({ ten: t.ten, tep: t.tien, pm: p.tien, lech: lech, ghi: lech > 0 ? "Phần mềm nhiều hơn tệp" : "Phần mềm ít hơn tệp" });
            });
            Object.keys(pm).forEach(function (k) { tongPm += pm[k].tien; if (!tep[k] && pm[k].tien > 0.5) dong.push({ ten: pm[k].ten, tep: 0, pm: pm[k].tien, lech: Math.round(pm[k].tien), ghi: "Chỉ có trong phần mềm" }); });
            dong.sort(function (x, y) { return Math.abs(y.lech) - Math.abs(x.lech); });
            S.doiChieu = { tep: file.name, sheet: b.sheet, dong: dong, khop: khop, soTep: thuTu.length, tongTep: tongTep, tongPm: tongPm };
            ve(); hopDoiChieu();   // ve(): nhãn «Đã đối chiếu Excel» lên dải trạng thái
        }, function (m) { bao(false, m || "Không đọc được tệp."); });
    }
    function hopDoiChieu() {
        var dc = S.doiChieu; if (!dc) return;
        $(".sltn-hop-nen").remove();
        var h = "<div class='sltn-hop-nen' role='presentation'><div class='sltn-hop' role='dialog' aria-modal='true' aria-label='Đối chiếu tệp'>" +
            "<div class='sltn-hop-dau'><i class='fas fa-balance-scale' aria-hidden='true'></i><b>Đối chiếu «" + esc(dc.tep) + "» · sheet «" + esc(dc.sheet) + "»</b><button type='button' class='dong' title='Đóng (Esc)' aria-label='Đóng'>✕</button></div>" +
            "<div class='sltn-hop-than'><div class='tomtat'>" +
            "<div><small>Tổng theo tệp</small><b>" + tien(dc.tongTep) + "</b></div><div><small>Tổng phần mềm</small><b>" + tien(dc.tongPm) + "</b></div>" +
            "<div><small>Chênh lệch (PM − tệp)</small><b>" + tien(dc.tongPm - dc.tongTep) + "</b></div><div><small>Khớp đúng</small><b>" + dc.khop + " / " + dc.soTep + " người</b></div></div>";
        if (!dc.dong.length) h += "<div class='sltn-rong' style='min-height:200px'><i class='fas fa-check-circle' aria-hidden='true'></i>Mọi người khớp với tệp.</div>";
        else {
            h += "<table><thead><tr><th>STT</th><th>Họ và tên</th><th>Tệp</th><th>Phần mềm</th><th>Chênh lệch</th><th>Ghi chú</th></tr></thead><tbody>";
            dc.dong.forEach(function (r, i) { h += "<tr><td class='so'>" + (i + 1) + "</td><td>" + esc(r.ten) + "</td><td class='so'>" + tien(r.tep) + "</td><td class='so'>" + tien(r.pm) + "</td><td class='so " + (r.lech < 0 ? "am" : "duong") + "'><b>" + tien(r.lech) + "</b></td><td>" + esc(r.ghi) + "</td></tr>"; });
            h += "</tbody></table>";
        }
        h += "<p class='mo-nhat' style='margin-top:10px'>So theo họ tên (bỏ dấu) với cột «Thành tiền» của tệp. Chênh lệch thường do: OT tệp tính giờ ×1,3 ở đơn giá thường, người tính theo năng suất / số gõ tay, giờ công khác chấm công trên phần mềm.</p></div>" +
            "<div class='sltn-hop-chan'><button type='button' class='btn btn-default' data-lam='xuat'><i class='fas fa-file-excel' aria-hidden='true'></i> Xuất Excel (kèm sheet đối chiếu)</button><button type='button' class='btn btn-default dong'>Đóng</button></div></div></div>";
        $("body").append(h);
    }
    function dongHop() { $(".sltn-hop-nen").remove(); }

    /* ---------- sự kiện ---------- */
    function ganSuKien() {
        var $m = $("#sltnMan");
        $m.on("change", "#sltnDuAn, #sltnThang", function () { dauDuAn(); nap(); });
        $m.on("click", "#sltnThangLui", function () { doiThang(-1); });
        $m.on("click", "#sltnThangToi", function () { doiThang(1); });
        $m.on("click", ".sltn-o-thang .giua", function () { var k = $(this).find("input[data-role=datepicker]").data("kendoDatePicker"); if (k) k.open(); });
        $m.on("click", "#sltnTai", napLai);
        $m.on("click", "#sltnXuat", xuat);
        $m.on("click", "#sltnDoiChieu", function () { if (!S.d) { bao(false, "Chọn dự án và tháng rồi tải dữ liệu trước khi đối chiếu."); return; } $("#sltnTep").val("").trigger("click"); });
        $m.on("change", "#sltnNhom", function () { S.nhom = this.value || ""; S.chon = {}; try { localStorage.setItem("sltn-nhom", S.nhom); } catch (e) { } if (S.d && S.d.Nguoi.length) ve(); else veNhom(); });
        $m.on("click keydown", "[data-lam=xemdc]", function (e) { if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return; e.preventDefault(); hopDoiChieu(); });
        $m.on("change", "#sltnTep", function () { var f = this.files && this.files[0]; if (f) doiChieu(f); });
        $m.on("click", ".sltn-chip button", function () { var k = $(this).data("loc"); if (S.buoc === 4) S.loc = k; else S.locB[S.buoc] = k; S.chon = {}; veBuoc(); });
        // 6 bước
        function denBuoc(b) { S.buoc = Math.min(6, Math.max(1, b)); S.chon = {}; try { localStorage.setItem("sltn-buoc", S.buoc); } catch (e) { } veBuoc(); var el = document.getElementById("sltnBuoc"); if (el && el.getBoundingClientRect().top < 0) el.scrollIntoView({ block: "start" }); }
        $m.on("click", "#sltnBuoc [data-buoc]", function () { denBuoc(+$(this).data("buoc")); });
        $m.on("click", "#sltnDieuHuong [data-di]", function () { denBuoc(S.buoc + +$(this).data("di")); });
        $m.on("change", "#sltnKy", function () { S.ky = this.value || ""; S.chon = {}; veBuoc(); });
        $m.on("change", ".sltn-cb", function () { S.chon[$(this).data("k")] = this.checked; $(this).closest("tr").toggleClass("chon", this.checked); $("#sltnTacVu .dem b").text(soChon()); $("#sltnTacVu [data-rs],#sltnTacVu [data-rs-bo]").prop("disabled", !soChon()); });
        $m.on("change", ".sltn-cb-tat", function () { var on = this.checked; $("#sltnBang .sltn-cb").each(function () { this.checked = on; S.chon[$(this).data("k")] = on; $(this).closest("tr").toggleClass("chon", on); }); $("#sltnTacVu .dem b").text(soChon()); $("#sltnTacVu [data-rs],#sltnTacVu [data-rs-bo]").prop("disabled", !soChon()); });
        $m.on("click", "#sltnTacVu [data-rs]", function () { guiRs(+$(this).data("rs"), false); });
        $m.on("click", "#sltnTacVu [data-rs-bo]", function () { guiRs(+$(this).data("rs-bo"), true); });
        $m.on("click", "#sltnTacVu [data-ky]", function () { guiKy($(this).data("ky"), $(this)); });
        $m.on("keydown", "#sltnLyDo", function (e) { if (e.key === "Enter") { e.preventDefault(); guiKy("tralai", $("#sltnTacVu [data-ky='tralai']")); } });
        $m.on("change", "#sltnLamTron", function () { guiKy("lamtron"); });
        $m.on("click", "#sltnCoSo", function () { S.coSo = !S.coSo; veBuoc(); });
        $m.on("click", "#sltnHoSo", xuat);
        $m.on("click", "#sltnXuatMb", function () { xuatMb(false); });
        $m.on("click", "#sltnXuatMbNhap", function () { xuatMb(true); });
        var hen = null;
        $m.on("input", "#sltnTim", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { S.tim = v; if (!S.d) return; if (S.buoc === 4) veBang(); else veBuoc(); }, 200); });
        $m.on("click", ".sltn-bang tr.ng .mo, .sltn-bang tr.ng .chu", function () { var tr = $(this).closest("tr"); if (!tr.find(".mo").length) return; var k = tr.data("k"); S.mo[k] = !S.mo[k]; if (S.buoc === 2) veB2(); else veBang(); });
        $m.on("click", "button.sltn-so[data-loc]", function () { var k = $(this).data("loc");
            if (CO_DINH && CO_DINH !== 4) { location.href = urlBuoc(4) + (urlBuoc(4).indexOf("?") > 0 ? "&" : "?") + "loc=" + encodeURIComponent(k); return; }   // lọc người ở chức năng «Tính tiền công»
            S.loc = S.loc === k ? "tat" : k; S.buoc = 4; ve(); });
        // menu ⋯
        $m.on("click", "#sltnThem", function (e) { e.stopPropagation(); var mo = $("#sltnMenu").prop("hidden"); $("#sltnMenu").prop("hidden", !mo); $(this).attr("aria-expanded", mo); });
        $(document).on("click", function (e) { if (!$(e.target).closest(".sltn-them").length) { $("#sltnMenu").prop("hidden", true); $("#sltnThem").attr("aria-expanded", false); } });
        $m.on("click", "#sltnMenu [data-lam]", function (e) {
            var lam = $(this).data("lam"); $("#sltnMenu").prop("hidden", true);
            var da = daChon(), t = thangChon(), q = da ? (lam === "nhapnhanh" ? "&" : "?") + "duAnId=" + encodeURIComponent(da) + (t ? "&thang=" + t : "") : "";
            if (lam === "bm3") {
                e.preventDefault();
                if (!da || !t) { bao(false, "Chọn dự án và tháng trước."); return; }
                if (!w.SBBmChamCong) { bao(false, "Chưa nạp được chức năng xuất theo mẫu — tải lại trang."); return; }
                var o = duAnObj() || {}, y = +t.slice(0, 4), mm = +t.slice(5, 7), cuoi = new Date(y, mm, 0).getDate();
                w.SBBmChamCong.mo({ duAnId: da, tenDuAn: (o.MaDuAn ? o.MaDuAn + " — " : "") + (o.TenDuAn || ""), tuNgay: t + "-01", denNgay: t + "-" + ("0" + cuoi).slice(-2), chon: ["BM3"] });
            } else if (q) { e.preventDefault(); location.href = this.getAttribute("href") + q; }
        });
        // hộp đối chiếu: ✕ / Đóng / Esc / bấm nền
        $(document).on("click", ".sltn-hop-nen", function (e) { if (e.target === this) dongHop(); });
        $(document).on("click", ".sltn-hop .dong", dongHop);
        $(document).on("click", ".sltn-hop [data-lam='xuat']", xuat);
        document.addEventListener("keydown", function (e) {
            if (e.key !== "Escape") return;
            if ($(".sltn-hop-nen").length) { e.stopPropagation(); dongHop(); return; }
            if (!$("#sltnMenu").prop("hidden")) { $("#sltnMenu").prop("hidden", true); $("#sltnThem").attr("aria-expanded", false); }
        }, true);
    }

    function batDau() {
        if (!document.getElementById("sltnMan")) return;
        var q = new URLSearchParams(location.search), m = docNho();
        var t = q.get("thang") || m.t || thangMacDinh();
        $("#sltnThang").val(/^\d{4}-\d{2}$/.test(t) ? t : thangMacDinh());
        ganSuKien();
        var chon = q.get("duAnId") || m.da || "", nhoDa = docNhoDuAn();
        if (q.get("loc") && LOC.some(function (x) { return x.k === q.get("loc"); })) S.loc = q.get("loc");   // 14/12: thẻ số bấm từ chức năng khác → lọc ở «Tính tiền công»
        // vẽ ngay (bản nhớ hoặc một dòng tạm cho dự án đã chọn) → nạp số liệu song song với danh sách dự án
        if (nhoDa && nhoDa.length) veDuAn(nhoDa, chon);
        if (chon && lo(daChon()) !== lo(chon)) $("#sltnDuAn").html("<option value=''>— Chọn dự án —</option><option value='" + esc(chon) + "'>Đang tải danh sách dự án…</option>").val(chon);
        if (!daChon()) $("#sltnDuAn").html("<option value=''>Đang tải danh sách dự án…</option>");
        dauDuAn();
        var daNap = !!daChon();
        if (daNap) nap();
        taiDuAn().then(function (a) {
            var dang = daChon();
            veDuAn(a, dang || chon);
            if (S.d && S.d.DuAn && !S.d.DuAn.MaDuAn) { var o = duAnObj(); if (o) S.d.DuAn = o; }
            if (!daNap || lo(daChon()) !== lo(dang)) nap();   // chưa nạp, hoặc dự án nhớ không còn trong quyền → nạp lại theo lựa chọn mới
        }, function (m) {
            if (!daChon()) { $("#sltnDuAn").html("<option value=''>" + esc(m) + "</option>"); dauDuAn(); }
            if (!daNap) nap();
        });
    }
    w.SBSanLuongThuNhap = { nap: nap, xuat: xuat };
    $(batDau);
})(window, jQuery);
