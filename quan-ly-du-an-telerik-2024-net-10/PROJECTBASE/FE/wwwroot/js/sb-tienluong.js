/* 13/12/2026 — «Chấm công – Thu nhập › Tiền lương» (/Luong/TienLuong) — 6 bước mở TẠI CHỖ trong một view (không popup), nhớ bước + tháng.
   KHÔNG công thức / thủ tục mới — mọi số đọc từ nguồn lương sẵn có, mọi nút gọi đúng hành động sẵn có của phân hệ Lương:
     bảng lương tháng (đã lưu)      /Luong/TncnApi/bl-tonghop   (sp_HR_BANGLUONG_TongHop — cùng nguồn sheet NS 3341 của Sổ lương)
     duyệt lương                    /Luong/TncnApi/ld-ds · ld   (sp_HR_LUONG_TrinhDuyet — TRINH / DUYET / TRALAI / HUY như Sổ lương)
     kỳ chi trả                     /Luong/TncnApi/sl-chitra-ds (sp_HR_LUONG_KyChiTra, chỉ đọc — xác nhận chi trả ở Sổ lương)
     tỷ lệ BH · điều chỉnh · tệp    tlbh-ds · sl-dc-ds / sl-dc-ls · tep-ds      giờ OT (QLCV) ot-ds      đơn vị ns-donvi
     bảng công tháng                /ChamCongNhanVien/ChamNhanhApi/bc-thang (KhongTongHop = 1 khi xem; «Lấy dữ liệu» = tổng hợp lại như màn Chấm công tháng)
     mức lương tối thiểu vùng       /MucLuongCoSo/GetListPaging (giai đoạn hiệu lực cuối tháng — như Sổ lương)
     tính lương                     /Luong/CalculateAll (= nút «Lưu bảng lương tháng» của Sổ lương; tháng đã duyệt / đã chi BE chặn, ở đây ẩn nút)
   Cột bảng thanh toán = cột sheet NS 3341 (E…Q) lấy SỐ ĐÃ LƯU; sửa ô / phục hồi / xác nhận chi trả làm trong Sổ lương (link sâu cùng tháng). */
(function ($, w) {
    "use strict";
    var R = document.getElementById("tl"); if (!R || !$) return;
    var PH = R.getAttribute("data-ph") || "luong", CO_GHI = R.getAttribute("data-them") === "1";
    var NOI = document.getElementById("tlNoi"), THE = document.getElementById("tlThe");
    var $th = $("#tlThang"), $dv = $("#tlDv"), $pb = $("#tlPb"), $dt = $("#tlDt"), $tim = $("#tlTim");
    var BUOC = ["lap", "ot", "themgio", "tinh", "duyet", "thanhtoan"];
    var CON = [["bang", "fas fa-file-invoice-dollar", "Bảng thanh toán"], ["cc", "far fa-calendar-check", "Kiểm tra chấm công"], ["dc", "fas fa-edit", "Kiểm tra & điều chỉnh"], ["tl", "fas fa-sliders-h", "Thiết lập tiền lương"]];
    var LOAI_NHOM = { 1: "NS01", 2: "NS01", 4: "NS01", 5: "NS01", 6: "NS01", 3: "NS02", 8: "NS02", 7: "NS04", 9: "NS04" };
    var st = { buoc: "lap", con: "bang", kho: {}, dv: null, ma: 0, iframe: "", tp: "", tpDs: [] };   // tp = PhongBanId khi xem ở chế độ Trưởng phòng (13/12, chỉ đọc)

    /* ---------- tiện ích ---------- */
    function e(v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v) { var n = Number(v); return isFinite(n) ? n : 0; }
    function n0(v) { var n = Math.round(so(v)); return n ? n.toLocaleString("vi-VN") : ""; }
    function nd(v) { return Math.round(so(v)).toLocaleString("vi-VN"); }
    function n1(v) { var n = so(v); return n ? (Math.round(n * 100) / 100).toLocaleString("vi-VN") : ""; }
    function bo(t) { return String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/\s+/g, " ").trim(); }
    function mau(v, d) { try { var c = getComputedStyle(R).getPropertyValue(v).trim(); return c || d; } catch (x) { return d; } }
    function ky() { var p = String($th.val() || "").split("-"); return { nam: +p[0] || new Date().getFullYear(), thang: +p[1] || (new Date().getMonth() + 1) }; }
    function kyChu() { var k = ky(); return ("0" + k.thang).slice(-2) + "/" + k.nam; }
    function khoaKy() { var k = ky(); return k.nam + "-" + k.thang; }
    function urlSL(sheet, them) { var k = ky(); return "/Luong/SoLuong?sbph=" + PH + "&nam=" + k.nam + "&thang=" + k.thang + (sheet ? "&sheet=" + sheet : "") + (them || ""); }
    function cho() { return '<div class="ttn-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang tải…</div>'; }
    function rong(t, loi) { return '<div class="ttn-rong' + (loi ? " ttn-loi" : "") + '"><i class="' + (loi ? "fas fa-exclamation-triangle" : "far fa-folder-open") + '" aria-hidden="true"></i><span>' + e(t) + "</span></div>"; }
    function bao(m, ok) { if (ok && w.showSuccessNotify) return w.showSuccessNotify(m); if (w.showErrorNotify) return w.showErrorNotify(m); w.alert(m); }
    function the(ic, mk, nhan, gt, phu, title) {
        return '<div class="ttn-k" style="--ttn-k:' + mk + '"' + (title ? ' title="' + e(title) + '"' : "") + '><i class="' + ic + '" aria-hidden="true"></i><div><small>' + e(nhan) + "</small><b>" + gt + "</b>" + (phu ? "<em>" + phu + "</em>" : "") + "</div></div>";
    }
    function loiAjax(x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập — đăng nhập lại." : "Lỗi kết nối máy chủ."); }
    function api(op, them) {
        var k = ky();
        return $.ajax({ url: "/Luong/TncnApi/" + op, type: "POST", contentType: "application/json", dataType: "json", global: false, headers: { "X-SB-PH": PH },
            data: JSON.stringify($.extend({ Nam: k.nam, Thang: k.thang }, st.tp ? { PhongBanId: st.tp } : {}, them || {})) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu."); }, loiAjax);
    }
    function apiCn(lenh, d) {
        return $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify(d || {}) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không đọc được bảng công."); }, loiAjax);
    }
    // nhớ theo tháng: mỗi nguồn gọi một lần / tháng (Tải lại = xoá)
    function nguon(ma) {
        var key = khoaKy() + "|" + (st.tp || "") + "|" + ma; if (st.kho[key]) return st.kho[key];
        var k = ky(), p;
        if (ma === "bl") p = api("bl-tonghop").then(function (d) { return (d && d.Dong) || []; });
        else if (ma === "ld") p = api("ld-ds");
        else if (ma === "kt") p = api("sl-chitra-ds", { HanhDong: "DS", Thang: null }).then(function (d) { return ((d && d.Ky) || []).filter(function (x) { return +x.Thang === k.thang; })[0] || null; });
        else if (ma === "bh") p = api("tlbh-ds", { HanhDong: "DS", Nam: k.nam }).then(function (d) {
            var cuoi = k.nam + "-" + ("0" + k.thang).slice(-2) + "-31";
            return ((d && d.GiaiDoan) || []).filter(function (g) { return String(g.TuNgay || "") <= cuoi; }).sort(function (a, b) { return String(b.TuNgay).localeCompare(String(a.TuNgay)); })[0] || null; }, function () { return null; });
        else if (ma === "lmin") p = $.ajax({ url: "/MucLuongCoSo/GetListPaging", type: "POST", dataType: "json", global: false, headers: { "X-SB-PH": PH }, data: { page: 1, pageSize: 500 } }).then(function (r) {
            var rows = (r && (r.Data || r.data)) || [], cuoi = new Date(k.nam, k.thang, 0);
            var x = rows.filter(function (m) { var tu = w.kendo ? kendo.parseDate(m.TuNgay) : new Date(m.TuNgay), den = m.DenNgay ? (w.kendo ? kendo.parseDate(m.DenNgay) : new Date(m.DenNgay)) : null; return tu && tu <= cuoi && (!den || den >= cuoi); })
                .sort(function (a, b) { return new Date(b.TuNgay) - new Date(a.TuNgay); })[0];
            return x ? so(x.MucLuongCoSo) : 0; }, function () { return 0; });
        else if (ma === "dc") p = api("sl-dc-ds").then(function (d) { return (d && d.Dong) || []; });
        else if (ma === "dcls") p = api("sl-dc-ls").then(function (d) { return (d && d.Dong) || []; });
        else if (ma === "tep" && st.tp) p = $.Deferred().resolve([]);   // Trưởng phòng: không xem tệp bảng lương
        else if (ma === "tep") p = api("tep-ds", { HanhDong: "DS" }).then(function (d) { return ((d && d.Dong) || []).filter(function (x) { return x.KieuTep !== "thumuc"; }); }, function () { return []; });
        else if (ma === "ot") p = api("ot-ds", { TrangThai: null });
        else if (ma === "cc") p = apiCn("bc-thang", { Thang: k.nam + "-" + ("0" + k.thang).slice(-2), KhongTongHop: 1 });
        else p = $.Deferred().reject("Nguồn không hợp lệ.");
        p = p.promise ? p.promise() : p; st.kho[key] = p;
        p.fail(function () { delete st.kho[key]; });
        return p;
    }
    function xoaKho(ma) { Object.keys(st.kho).forEach(function (k) { if (!ma || k.split("|")[1] === ma) delete st.kho[k]; }); }

    /* ---------- đơn vị (cùng nguồn ns-donvi như Sổ lương) ---------- */
    var DV = { ds: [], ns: {}, tk: {}, chon: "", nguoi: "" };
    function napDonVi() {
        return api("ns-donvi").then(function (d) {
            DV.ds = (d && d.DonVi) || []; DV.nguoi = (d && d.DonViNguoi) || "";
            ((d && d.NhanSu) || []).forEach(function (n) { var dv = String(n.DonViId || "").toLowerCase(); if (n.Id) DV.ns[String(n.Id).toLowerCase()] = dv; if (n.TaiKhoanId) DV.tk[String(n.TaiKhoanId).toLowerCase()] = dv; });
            var co = DV.ds.filter(function (x) { return x.SoNhanSu > 0; });
            if (co.length > 1) {
                $dv.html('<option value="">Tất cả đơn vị</option>' + co.map(function (x) { return '<option value="' + e(x.Id) + '">' + e(x.TenGoi) + "</option>"; }).join(""));
                var nho = st.dv != null ? st.dv : DV.nguoi; $dv.val(nho); DV.chon = $dv.val() || ""; $("#tlDvO").prop("hidden", false);
            } else DV.chon = "";
        }, function () { DV.chon = ""; });
    }
    function dvDong() { var id = String(DV.chon || DV.nguoi || "").toLowerCase(); return DV.ds.filter(function (x) { return String(x.Id).toLowerCase() === id; })[0] || DV.ds[0] || null; }
    function hopDv(nsId, tkId) {
        if (!DV.chon) return true; var c = String(DV.chon).toLowerCase();
        var dv = (nsId && DV.ns[String(nsId).toLowerCase()]) || (tkId && DV.tk[String(tkId).toLowerCase()]);
        return !dv || dv === c;   // người chưa có hồ sơ đơn vị → không loại (như Sổ lương)
    }

    /* ---------- lọc chung ---------- */
    function nhomCua(ma, loai) { var m = /^(NS0[1-4])/i.exec(String(ma || "")); return m ? m[1].toUpperCase() : (LOAI_NHOM[loai] || "Khác"); }
    function hopLoc(x) {
        var dt = $dt.val(), pb = $pb.val(), q = bo($tim.val());
        if (dt && x._nhom !== dt) return false;
        if (pb && !st.tp && (x.PhongBan || "") !== pb) return false;   // Trưởng phòng: máy chủ đã lọc theo phòng chọn
        if (q && bo((x.HoTen || "") + " " + (x.MaNhanSu || x.MaNv || "") + " " + (x.PhongBan || "")).indexOf(q) < 0) return false;
        return true;
    }
    function dsBL(bl) { return (bl || []).map(function (x) { x._nhom = nhomCua(x.MaNhanSu, x.LoaiTaiKy); return x; }).filter(function (x) { return hopDv(x.NhanSuId) && hopLoc(x); }); }
    function napPb(ds) {
        if (st.tp) { $pb.html(st.tpDs.map(function (p) { return '<option value="' + e(p.Id) + '">' + e(p.Ten) + "</option>"; }).join("")).val(st.tp); return; }
        var cu = $pb.val(), pbs = {}; ds.forEach(function (x) { if (x.PhongBan) pbs[x.PhongBan] = 1; });
        var t = Object.keys(pbs).sort(function (a, b) { return a.localeCompare(b, "vi"); });
        $pb.html('<option value="">Tất cả</option>' + t.map(function (p) { return '<option value="' + e(p) + '">' + e(p) + "</option>"; }).join("")); if (cu && pbs[cu]) $pb.val(cu);
    }
    // cột sheet NS 3341 (số ĐÃ LƯU ở bảng lương tháng)
    function F(x) { return so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn); }
    function K(x) { return so(x.TienOtBangLuong) + so(x.ThuongKhac); }
    function L(x) { return so(x.PcAnTrua) + so(x.PcXangXe) + K(x); }
    function M(x) { return so(x.LcbThucLanh) + L(x); }
    function tong(ds, f) { return ds.reduce(function (s, x) { return s + so(typeof f === "function" ? f(x) : x[f]); }, 0); }
    function tyLeDN(bh) { return bh ? so(bh.BhxhDv) + so(bh.BhytDv) + so(bh.BhtnDv) : 0; }
    function bhDN(ds, bh) { var t = tyLeDN(bh) / 100; return ds.reduce(function (s, x) { return s + (F(x) > 0 ? Math.round(so(x.LuongCoBan) * t) : 0); }, 0); }

    /* ---------- thẻ số đầu trang (7 ô) ---------- */
    function veThe() {
        THE.innerHTML = cho();
        $.when(nguon("bl"), nguon("bh")).then(function (bl, bh) {
            var ds = dsBL(bl), c = mau("--primary-color", "#2563eb"), cam = mau("--color-warning", "#d97706"), xanh = mau("--color-success", "#16a34a"), tim = mau("--color-info", "#0891b2");
            var tlDn = tyLeDN(bh);
            THE.innerHTML = the("fas fa-users", c, "Tổng nhân sự", nd(ds.length), "tháng " + kyChu()) +
                the("fas fa-layer-group", c, "Quỹ lương cơ bản", nd(tong(ds, "LuongCoBan")) + " đ") +
                the("fas fa-shield-alt", tim, "Trích BH (DN đóng)", nd(bhDN(ds, bh)) + " đ", tlDn ? "theo tỷ lệ " + n1(tlDn) + "% × lương CB" : "chưa có tỷ lệ BH", "Ước theo «Tỷ lệ trích nộp BH» × mức lương (E) của người có đóng BH — số chính xác ở Sổ lương › Trích nộp bảo hiểm") +
                the("fas fa-coins", cam, "Tổng phụ cấp", nd(tong(ds, L)) + " đ", "cơm trưa, xăng xe, thêm giờ…") +
                the("fas fa-wallet", c, "Tổng lương CB & phụ cấp", nd(tong(ds, M)) + " đ") +
                the("fas fa-hand-holding-usd", cam, "Tạm ứng", nd(tong(ds, "TamUng")) + " đ", "tạm ứng dự án " + nd(tong(ds, "TamUngDuAn")) + " đ") +
                the("fas fa-money-check-alt", xanh, "Thực chi", nd(tong(ds, "ThucLanh")) + " đ");
        }, function (m) { THE.innerHTML = rong(m, true); });
    }

    /* ---------- điều hướng bước ---------- */
    function nho() { try { localStorage.setItem("tienluong:nho", JSON.stringify({ thang: $th.val(), buoc: st.buoc, con: st.con, dt: $dt.val(), dv: DV.chon })); } catch (x) { } }
    function capUrl() {
        try { var u = new URL(location.href); u.searchParams.set("thang", $th.val()); u.searchParams.set("buoc", st.buoc); if (st.buoc === "lap") u.searchParams.set("con", st.con); else u.searchParams.delete("con"); history.replaceState(null, "", u.toString()); } catch (x) { }
        $("#tlSoLuong").attr("href", urlSL(st.buoc === "themgio" ? "themgio" : "ns3341"));
    }
    function ve() {
        $("#tlBuoc [data-b]").each(function () { var on = this.getAttribute("data-b") === st.buoc; this.setAttribute("aria-selected", on); this.classList.toggle("is-chon", on); });
        $("#tlXuat, #tlIn").prop("hidden", st.buoc === "ot");
        nho(); capUrl(); st.ma++;
        ({ lap: veLap, ot: veOt, themgio: veThemGio, tinh: veTinh, duyet: veDuyet, thanhtoan: veThanhToan })[st.buoc]();
    }
    function khung(icon, tieu, phu, nut, than) {
        return '<section class="ttn-khoi tl-khoi"><div class="ttn-khoi-dau"><h2><i class="' + icon + '" aria-hidden="true"></i>' + e(tieu) + (phu ? ' <small>' + e(phu) + "</small>" : "") + "</h2>" +
            (nut ? '<div class="tl-nutkhoi">' + nut + "</div>" : "") + "</div>" + than + "</section>";
    }
    function nutLk(href, icon, chu, chinh) { return '<a class="btn ' + (chinh ? "btn-primary" : "btn-light") + ' ttn-nut" href="' + e(href) + '"><i class="' + icon + '" aria-hidden="true"></i><span>' + e(chu) + "</span></a>"; }
    function nutB(id, icon, chu, chinh, them) { return '<button type="button" class="btn ' + (chinh ? "btn-primary" : "btn-light") + ' ttn-nut" ' + (id ? 'data-tl="' + id + '"' : "") + (them || "") + '><i class="' + icon + '" aria-hidden="true"></i><span>' + e(chu) + "</span></button>"; }
    function trangThaiChip(ld, kt, coBL) {
        if ((kt && +kt.TrangThai === 1) || (ld && ld.DaChi && !ld.KyMoSua)) return '<span class="tl-chip tl-chip--ok"><i class="fas fa-lock" aria-hidden="true"></i>Đã chi trả</span>';
        if (kt && +kt.TrangThai === 2) return '<span class="tl-chip tl-chip--cam"><i class="fas fa-lock-open" aria-hidden="true"></i>Đang mở sửa sau chi</span>';
        if (ld && ld.DaDuyet) return '<span class="tl-chip tl-chip--ok"><i class="fas fa-check" aria-hidden="true"></i>Đã duyệt</span>';
        if (ld && (ld.Luot || []).some(function (l) { return l.TrangThai === "CHO"; })) return '<span class="tl-chip tl-chip--cam"><i class="far fa-hourglass" aria-hidden="true"></i>Chờ duyệt</span>';
        return coBL ? '<span class="tl-chip"><i class="far fa-edit" aria-hidden="true"></i>Đang lập</span>' : '<span class="tl-chip tl-chip--cam"><i class="far fa-file" aria-hidden="true"></i>Chưa lưu bảng lương</span>';
    }

    /* ================= 1. LẬP BẢNG LƯƠNG (bảng thanh toán NS 3341 + kiểm tra chấm công · điều chỉnh · thiết lập) ================= */
    function veLap() {
        if (st.tp) st.con = "bang";   // Trưởng phòng: chỉ bảng thanh toán của phòng (chấm công / điều chỉnh / thiết lập cần quyền lương)
        var gat = '<div class="ttn-gat tl-gat" role="group" aria-label="Lập bảng lương">' + CON.filter(function (c) { return !st.tp || c[0] === "bang"; }).map(function (c) {
            return '<button type="button" data-con="' + c[0] + '" aria-pressed="' + (st.con === c[0]) + '"><i class="' + c[1] + '" aria-hidden="true"></i>' + e(c[2]) + "</button>"; }).join("") + "</div>";
        NOI.innerHTML = gat + '<div id="tlLapNoi">' + cho() + "</div>";
        ({ bang: veBang, cc: veCC, dc: veDC, tl: veThietLap })[st.con]();
    }
    function veBang() {
        var ma = st.ma, o = document.getElementById("tlLapNoi");
        $.when(nguon("bl"), nguon("ld").then(null, function () { return $.Deferred().resolve(null); }), nguon("kt").then(null, function () { return $.Deferred().resolve(null); }), nguon("lmin"), nguon("tep")).then(function (bl, ld, kt, lmin, tep) {
            if (ma !== st.ma) return;
            var ds = dsBL(bl), dv = dvDong(), j5 = (bl || []).reduce(function (m, x) { return Math.max(m, so(x.SoCongChuan)); }, 0);
            var coThue = ds.some(function (x) { return so(x.ThueTncn) || so(x.KhauTruKhac); });
            var h = '<div class="tl-in" id="tlIn1"><div class="tl-in-dau"><div><b class="tl-cty">' + e(dv ? dv.TenGoi : "") + "</b>" + (dv && dv.DiaChi ? "<small>" + e(dv.DiaChi) + "</small>" : "") + "</div>" + trangThaiChip(ld, kt, (bl || []).length) + "</div>" +
                '<h3 class="tl-tieude">BẢNG THANH TOÁN TIỀN LƯƠNG VÀ PHỤ CẤP THÁNG ' + kyChu() + "</h3>" +
                '<div class="tl-in-phu"><span>Đơn vị: đồng</span><span>Mức lương tối thiểu vùng: <b>' + (lmin ? nd(lmin) : "—") + "</b></span><span>Số ngày làm việc trong tháng: <b>" + (j5 || "—") + "</b></span></div>";
            if (!(bl || []).length) {
                h += rong("Tháng " + kyChu() + " chưa có bảng lương đã lưu. Mở Sổ lương xem bảng dự kiến, hoặc bước 4 «Tính lương chuẩn» để lưu bảng lương tháng.") +
                    '<div class="tl-giua">' + nutLk(urlSL("ns3341"), "fas fa-table", "Xem bảng dự kiến (Sổ lương)") + nutB("di-tinh", "fas fa-calculator", "Đến bước Tính lương chuẩn", true) + "</div></div>";
                o.innerHTML = h; return;
            }
            var cot = '<colgroup><col class="c-stt"><col class="c-ten"><col class="c-ma"><col class="c-vt"></colgroup>';
            h += '<div class="ttn-boc tl-boc"><table class="ttn-bang tl-bang tl-xuat" data-sbx data-ten="Bang luong T' + kyChu().replace("/", ".") + '">' + cot + "<thead>" +
                '<tr><th rowspan="2">STT</th><th colspan="3">Nhân sự</th><th rowspan="2">Thành tiền<br><small>(mức lương)</small></th><th colspan="3">Lương cơ bản</th><th colspan="4">Phụ cấp</th>' +
                '<th rowspan="2">Tổng lương CB và PC thực lĩnh</th><th rowspan="2">Tạm ứng dự án</th><th rowspan="2">Tạm ứng lương</th>' + (coThue ? '<th rowspan="2">Thuế TNCN / khấu trừ</th>' : "") + '<th rowspan="2">Thực chi</th></tr>' +
                "<tr><th>Họ và tên</th><th>Mã NS</th><th>VTVL</th><th>Trừ bảo hiểm (10,5%)</th><th>Chấm công</th><th>Lương CB thực lĩnh</th><th>Cơm trưa</th><th>Xăng xe</th><th>Thêm giờ / Mừng SN</th><th>Tổng phụ cấp</th></tr></thead><tbody>";
            var nhom = [], theo = {}; ds.forEach(function (x) { var p = x.PhongBan || "Chưa có phòng ban"; if (!theo[p]) { theo[p] = []; nhom.push(p); } theo[p].push(x); });
            var i = 0, soCot = coThue ? 17 : 16;
            nhom.forEach(function (p, gi) {
                h += '<tr class="tl-nhom tl-nhom--' + (gi % 4) + '"><td colspan="' + soCot + '"><b>' + e(p) + "</b> <small>" + theo[p].length + " người</small></td></tr>";
                theo[p].forEach(function (x) {
                    i++; var canh = x.GhiChu && /⚠/.test(x.GhiChu);
                    h += "<tr" + (canh ? ' class="tl-canh" title="' + e(x.GhiChu) + '"' : "") + '><td class="c">' + i + '</td><td class="ten"><b>' + e(x.HoTen) + "</b>" + (canh ? ' <i class="fas fa-exclamation-triangle tl-do" aria-hidden="true"></i>' : "") + "</td><td class=\"ma\">" + e(x.MaNhanSu || "") + "</td><td class=\"vt\">" + e(x.ChucVu || "") + "</td>" +
                        '<td class="s">' + n0(x.LuongCoBan) + '</td><td class="s">' + n0(F(x)) + '</td><td class="s">' + n1(x.SoCong) + '</td><td class="s">' + n0(x.LcbThucLanh) + "</td>" +
                        '<td class="s">' + n0(x.PcAnTrua) + '</td><td class="s">' + n0(x.PcXangXe) + '</td><td class="s">' + n0(K(x)) + '</td><td class="s">' + n0(L(x)) + "</td>" +
                        '<td class="s b">' + n0(M(x)) + '</td><td class="s">' + n0(x.TamUngDuAn) + '</td><td class="s">' + n0(x.TamUng) + "</td>" + (coThue ? '<td class="s">' + n0(so(x.ThueTncn) + so(x.KhauTruKhac)) + "</td>" : "") +
                        '<td class="s b tl-thucchi">' + n0(x.ThucLanh) + "</td></tr>";
                });
            });
            h += '</tbody><tfoot><tr><td></td><td colspan="3">Tổng cộng (' + ds.length + " nhân sự)</td>" +
                '<td class="s">' + n0(tong(ds, "LuongCoBan")) + '</td><td class="s">' + n0(tong(ds, F)) + '</td><td></td><td class="s">' + n0(tong(ds, "LcbThucLanh")) + "</td>" +
                '<td class="s">' + n0(tong(ds, "PcAnTrua")) + '</td><td class="s">' + n0(tong(ds, "PcXangXe")) + '</td><td class="s">' + n0(tong(ds, K)) + '</td><td class="s">' + n0(tong(ds, L)) + "</td>" +
                '<td class="s">' + n0(tong(ds, M)) + '</td><td class="s">' + n0(tong(ds, "TamUngDuAn")) + '</td><td class="s">' + n0(tong(ds, "TamUng")) + "</td>" + (coThue ? '<td class="s">' + n0(tong(ds, function (x) { return so(x.ThueTncn) + so(x.KhauTruKhac); })) + "</td>" : "") +
                '<td class="s">' + n0(tong(ds, "ThucLanh")) + "</td></tr></tfoot></table></div>";
            h += '<div class="tl-chan"><div class="tl-ghichu"><b>Ghi chú</b><ul><li>Trừ bảo hiểm 10,5%: BHXH 8%, BHYT 1,5%, BHTN 1% (theo «Tỷ lệ trích nộp BH»).</li><li>Phụ cấp gồm cơm trưa, xăng xe, thêm giờ, mừng sinh nhật… · Thực chi = tổng lương CB và PC thực lĩnh + tạm ứng dự án − tạm ứng lương − thuế / khấu trừ.</li>' +
                "<li>Số đã lưu ở bảng lương tháng (cùng sheet NS 3341 của Sổ lương). Sửa ô, phục hồi theo lần: «Kiểm tra & điều chỉnh» hoặc Sổ lương.</li></ul></div>" +
                '<div class="tl-tep"><b>Tệp đính kèm</b>' + (tep.length ? "<ul>" + tep.slice(0, 8).map(function (t) {
                    var url = t.DriveId ? (t.KieuTep === "gsheet" ? "https://docs.google.com/spreadsheets/d/" + t.DriveId + "/edit" : "https://drive.google.com/file/d/" + t.DriveId + "/view") : "";
                    return "<li>" + (url ? '<a href="' + e(url) + '" target="_blank" rel="noopener">' : t.CoNoiDung ? '<a href="#" data-taitep="' + e(t.Id) + '">' : "<span>") + '<i class="far fa-file-alt" aria-hidden="true"></i>' + e(t.TenFile || "Tệp") + (url || t.CoNoiDung ? "</a>" : "</span>") + "</li>"; }).join("") + "</ul>"
                    : '<p class="ttn-ghi">Chưa có tệp chứng từ tháng này.</p>') + '<a href="' + e(urlSL("ns3341")) + '" class="tl-lk">Quản lý tệp ở Sổ lương › Tệp chứng từ</a></div></div></div>';
            o.innerHTML = h;
        }, function (m) { if (ma === st.ma) o.innerHTML = rong(m, true); });
    }
    $(document).on("click", "#tl [data-taitep]", function (ev) {
        ev.preventDefault();
        api("tep-ds", { HanhDong: "TAI", Id: this.getAttribute("data-taitep") }).then(function (d) {
            if (!d || !d.NoiDung) return bao("Tệp không có nội dung.");
            var bin = atob(d.NoiDung), u = new Uint8Array(bin.length); for (var q = 0; q < bin.length; q++) u[q] = bin.charCodeAt(q);
            var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([u])); a.download = d.TenFile || "tep"; a.click();
        }, function (m) { bao(m); });
    });

    /* --- Kiểm tra dữ liệu chấm công (bảng công tháng sẵn có) --- */
    function ttCong(x) {
        if (so(x.ThieuRa) > 0 || x.LechSauChot || so(x.OtLech) !== 0) return "sai";
        return so(x.TrangThai) >= 2 ? "ok" : "cho";
    }
    var TT_CONG = { ok: ["Hợp lệ", "ok"], cho: ["Chờ xác nhận", "cam"], sai: ["Sai lệch", "do"] }, TT_CHOT = ["Tạm tính", "TP đã duyệt", "KT đã duyệt", "Đã chốt"];
    function veCC(tongHop) {
        var ma = st.ma, o = document.getElementById("tlLapNoi"), k = ky();
        if (tongHop) xoaKho("cc");
        var p = tongHop ? apiCn("bc-thang", { Thang: k.nam + "-" + ("0" + k.thang).slice(-2), KhongTongHop: 0 }).then(function (d) { st.kho[khoaKy() + "|cc"] = $.Deferred().resolve(d).promise(); return d; }) : nguon("cc");
        o.innerHTML = cho();
        p.then(function (d) {
            if (ma !== st.ma) return;
            var all = ((d && d.Ds) || []).map(function (x) { x._nhom = nhomCua(x.MaNv, x.LoaiNv); x.MaNhanSu = x.MaNv; return x; }).filter(function (x) { return hopDv(null, x.TkId) && hopLoc(x); });
            var dem = { ok: 0, cho: 0, sai: 0 }; all.forEach(function (x) { x._tt = ttCong(x); dem[x._tt]++; });
            var c = mau("--primary-color", "#2563eb");
            var h = '<div class="ttn-the tl-the4">' + the("fas fa-users", c, "Tổng nhân sự", nd(all.length), "công chuẩn " + (d && d.CongChuan || "—")) + the("fas fa-check-circle", mau("--color-success", "#16a34a"), "Đủ dữ liệu", nd(dem.ok), "KT đã duyệt / đã chốt") +
                the("far fa-hourglass", mau("--color-warning", "#d97706"), "Chờ xác nhận", nd(dem.cho), "tạm tính / TP đã duyệt") + the("fas fa-exclamation-triangle", mau("--color-danger", "#dc2626"), "Có sai lệch", nd(dem.sai), "thiếu giờ ra · đổi sau chốt · lệch OT") + "</div>";
            var nut = nutB("cc-lay", "fas fa-sync-alt", "Lấy dữ liệu", true, ' title="Tổng hợp lại bảng công tháng từ dữ liệu chấm công (như màn Chấm công tháng) — dòng đã chốt không đổi"') +
                nutLk("/Luong/ChamCongThang?sbph=" + PH, "far fa-calendar-alt", "Mở bảng công tháng (sửa · duyệt · chốt)");
            var b = '<div class="ttn-boc tl-boc"><table class="ttn-bang tl-bang tl-xuat" data-sbx data-ten="Kiem tra cham cong T' + kyChu().replace("/", ".") + '"><thead><tr><th>STT</th><th>Nhân sự</th><th>Nhóm NS</th><th>Công HC</th><th>Công OT (giờ)</th><th>Ngày nghỉ</th><th>Đi muộn</th><th>Duyệt công</th><th>Tình trạng</th></tr></thead><tbody>';
            all.sort(function (a, b2) { var w2 = { sai: 0, cho: 1, ok: 2 }; return w2[a._tt] - w2[b2._tt] || String(a.HoTen).localeCompare(String(b2.HoTen), "vi"); });
            all.forEach(function (x, i) {
                var t = TT_CONG[x._tt], ly = [];
                if (so(x.ThieuRa)) ly.push(x.ThieuRa + " ngày thiếu giờ ra"); if (x.LechSauChot) ly.push("số đổi sau khi duyệt / chốt"); if (so(x.OtLech)) ly.push("OT lệch chấm công " + n1(x.OtLech) + " giờ");
                b += '<tr><td class="c">' + (i + 1) + '</td><td class="ten"><b>' + e(x.HoTen) + "</b><small>" + e(x.PhongBan || "") + "</small></td><td class=\"c\">" + e(x._nhom) + '</td><td class="s">' + n1(x.NgayCong) + (x.CongChuan ? " / " + n1(x.CongChuan) : "") + '</td><td class="s">' + n1(x.GioOT) + "</td>" +
                    '<td class="s">' + n1(so(x.NghiPhep) + so(x.NghiKhongLuong) + so(x.Vang)) + '</td><td class="s">' + (so(x.SoMuon) || "") + '</td><td class="c">' + e(TT_CHOT[so(x.TrangThai)] || "") + "</td>" +
                    '<td class="c"><span class="tl-chip tl-chip--' + t[1] + '"' + (ly.length ? ' title="' + e(ly.join(" · ")) + '"' : "") + ">" + t[0] + "</span></td></tr>";
            });
            b += "</tbody></table>" + (all.length ? "" : rong("Không có dữ liệu chấm công trong phạm vi lọc.")) + "</div>";
            o.innerHTML = khung("far fa-calendar-check", "Kiểm tra dữ liệu chấm công", "Tổng hợp, rà soát công HC, OT, nghỉ việc — tháng " + kyChu(), nut, h + b) +
                '<p class="ttn-ghi">Nguồn: bảng công tháng (chấm công tại công ty, chốt 3 cấp). Nghỉ = nghỉ phép + nghỉ không lương + vắng. Người làm theo dự án / thời vụ chấm ở Chấm công dự án.</p>';
        }, function (m) { if (ma === st.ma) o.innerHTML = khung("far fa-calendar-check", "Kiểm tra dữ liệu chấm công", "", nutLk("/Luong/ChamCongThang?sbph=" + PH, "far fa-calendar-alt", "Mở bảng công tháng"), rong(m, true)); });
    }

    /* --- Kiểm tra & điều chỉnh (ô sửa tay + lịch sử của Sổ lương; sửa ô làm trong Sổ lương) --- */
    function veDC(lichSu) {
        var ma = st.ma, o = document.getElementById("tlLapNoi");
        $.when(nguon("bl"), nguon(lichSu ? "dcls" : "dc"), nguon("ld").then(null, function () { return $.Deferred().resolve(null); })).then(function (bl, dc, ld) {
            if (ma !== st.ma) return;
            var ds = dsBL(bl), khoa = ld && ld.DaDuyet;
            // KhoaDong của Sổ lương = Id / MaNhanSu / NhanSuId / HoTen của dòng (khoaDong trong sb-soluong.js)
            var demSua = function (x) { var a = [String(x.NhanSuId || "").toLowerCase(), String(x.MaNhanSu || "").toLowerCase(), bo(x.HoTen)].filter(Boolean);
                return dc.filter(function (d) { var kd = String(d.KhoaDong || "").toLowerCase(); return a.indexOf(kd) >= 0 || a.indexOf(bo(kd)) >= 0; }).length; };
            var nut = nutLk(urlSL("ns3341"), "fas fa-edit", "Điều chỉnh (Sổ lương)", true) + nutB(lichSu ? "dc-ds" : "dc-ls", "fas fa-history", lichSu ? "Ô đang điều chỉnh" : "Lịch sử điều chỉnh") + nutLk(urlSL("nhatky"), "far fa-list-alt", "Nhật ký thay đổi");
            var b = '<div class="ttn-boc tl-boc"><table class="ttn-bang tl-bang tl-xuat" data-sbx data-ten="Dieu chinh T' + kyChu().replace("/", ".") + '"><thead><tr><th rowspan="2">Họ tên</th><th rowspan="2">Nhóm NS</th><th rowspan="2">Lương CB</th><th rowspan="2">Phụ cấp</th><th rowspan="2">OT</th>' +
                '<th colspan="4">Khấu trừ</th><th rowspan="2">Tạm ứng</th><th rowspan="2">Thực chi</th><th rowspan="2" title="Ô đã sửa tay (Sổ lương)">✎</th></tr><tr><th>BHXH</th><th>BHYT</th><th>BHTN</th><th>Thuế</th></tr></thead><tbody>';
            ds.forEach(function (x) {
                var s = dc.length ? demSua(x) : 0;
                b += "<tr" + (s ? ' class="tl-dasua"' : "") + '><td class="ten"><b>' + e(x.HoTen) + "</b><small>" + e(x.MaNhanSu || "") + '</small></td><td class="c">' + e(x._nhom) + '</td><td class="s">' + n0(x.LuongCoBan) + '</td><td class="s">' + n0(L(x)) + '</td><td class="s">' + n0(x.TienOtBangLuong) + "</td>" +
                    '<td class="s">' + n0(x.Bhxh) + '</td><td class="s">' + n0(x.Bhyt) + '</td><td class="s">' + n0(x.Bhtn) + '</td><td class="s">' + n0(x.ThueTncn) + '</td><td class="s">' + n0(so(x.TamUng)) + '</td><td class="s b">' + n0(x.ThucLanh) + "</td>" +
                    '<td class="c"><a href="' + e(urlSL("ns3341")) + '" title="' + (s ? s + " ô đã sửa — mở Sổ lương để xem / phục hồi" : "Sửa trong Sổ lương") + '" aria-label="Sửa ' + e(x.HoTen) + '"><i class="fas fa-pen" aria-hidden="true"></i>' + (s ? " " + s : "") + "</a></td></tr>";
            });
            b += '</tbody><tfoot><tr><td colspan="2">Tổng (' + ds.length + ')</td><td class="s">' + n0(tong(ds, "LuongCoBan")) + '</td><td class="s">' + n0(tong(ds, L)) + '</td><td class="s">' + n0(tong(ds, "TienOtBangLuong")) + '</td><td class="s">' + n0(tong(ds, "Bhxh")) + '</td><td class="s">' + n0(tong(ds, "Bhyt")) + '</td><td class="s">' + n0(tong(ds, "Bhtn")) +
                '</td><td class="s">' + n0(tong(ds, "ThueTncn")) + '</td><td class="s">' + n0(tong(ds, "TamUng")) + '</td><td class="s">' + n0(tong(ds, "ThucLanh")) + "</td><td></td></tr></tfoot></table>" + (ds.length ? "" : rong("Tháng chưa có bảng lương đã lưu.")) + "</div>";
            var lsH = "";
            if (dc.length || lichSu) {
                lsH = '<div class="ttn-boc tl-boc tl-boc--thap"><table class="ttn-bang tl-bang"><thead><tr><th>Sheet</th><th>Dòng</th><th>Cột</th>' + (lichSu ? "<th>Lần</th><th>Thao tác</th><th>Trước</th><th>Sau</th>" : "<th>Số gốc</th><th>Số mới</th><th>Lý do</th>") + "<th>Người</th><th>Lúc</th></tr></thead><tbody>" +
                    dc.slice(0, 300).map(function (d) { return "<tr><td>" + e(d.Sheet) + "</td><td>" + e(d.KhoaDong) + "</td><td>" + e(d.TenCot || d.Cot) + "</td>" +
                        (lichSu ? '<td class="c">' + e(d.Lan) + "</td><td>" + e(d.HanhDong) + '</td><td class="s">' + e(d.GiaTriTruoc) + '</td><td class="s">' + e(d.GiaTriSau) + "</td>" : '<td class="s">' + e(d.GiaTriGoc) + '</td><td class="s">' + e(d.GiaTriMoi) + "</td><td>" + e(d.LyDo || "") + "</td>") +
                        "<td>" + e(d.NguoiSua) + "</td><td>" + e(d.NgaySua) + "</td></tr>"; }).join("") + "</tbody></table>" + (dc.length ? "" : rong("Chưa có lần điều chỉnh nào trong tháng.")) + "</div>";
            }
            o.innerHTML = khung("fas fa-edit", "Kiểm tra & điều chỉnh", "Rà soát kết quả tính lương, điều chỉnh (nếu có) — " + (khoa ? "bảng lương đã duyệt (khoá sửa)" : dc.length + " ô đang điều chỉnh"), nut, b) +
                (lsH ? khung("fas fa-history", lichSu ? "Lịch sử điều chỉnh" : "Ô đang điều chỉnh", "bản gốc + lịch sử, phục hồi theo lần trong Sổ lương", "", lsH) : "");
        }, function (m) { if (ma === st.ma) o.innerHTML = rong(m, true); });
    }

    /* --- Thiết lập tiền lương: 6 ô lối vào màn sẵn có, nhúng TẠI CHỖ (iframe ?sbembed=1) --- */
    var TL_O = [
        ["dmluong", "fas fa-layer-group", "Danh mục lương", "bậc, hệ số, mức lương", "/Luong/ThangLuongCaNhan?sbph=luong", [["Ngạch lương", "/DanhMucDungChung?ma=ngachluong"], ["Hệ số lương", "/DanhMucDungChung?ma=hesoluong"], ["Thang lương (vị trí việc làm)", "/ViTriViecLam/Index"]]],
        ["phucap", "fas fa-coins", "Danh mục phụ cấp", "ăn trưa, xăng xe, trách nhiệm…", "/DanhMucDungChung?ma=payrollallowance", [["Phụ cấp theo mức (Lương)", "/Luong/PPCChiaMuc?sbph=luong"]]],
        ["khautru", "fas fa-shield-alt", "Danh mục khấu trừ", "BHXH, BHYT, BHTN, thuế TNCN…", "SL:tlbh", [["Thuế TNCN", "/KeToan/ThueTNCN?sbph=ketoan"]]],
        ["quytac", "fas fa-cogs", "Quy tắc & công thức tính lương", "cấu hình lương tháng", "SL:chl", [["Ngày nghỉ lễ", "/DanhMucDungChung?ma=ngaynghile"]]],
        ["nhomns", "fas fa-users", "Nhóm nhân sự", "NS01, NS02, NS03, NS04", "SL:nhansu", []],
        ["dinhmuc", "fas fa-tags", "Định mức, đơn giá", "mức lương cơ sở, tiền công, OT…", "/DanhMucDungChung?ma=mucluongcoso", [["Quá trình thâm niên", "SL:quatrinh"], ["Lương khoán / tiền công", "/Luong/LuongKhoan?sbph=luong"]]]
    ];
    function urlNhung(u) { if (/^SL:/.test(u)) u = urlSL(u.slice(3)); return u + (u.indexOf("?") >= 0 ? "&" : "?") + "sbembed=1"; }
    function urlMo(u) { return /^SL:/.test(u) ? urlSL(u.slice(3)) : u; }
    function veThietLap() {
        var o = document.getElementById("tlLapNoi"), chon = st.iframe || "";
        var h = '<div class="tl-o6">' + TL_O.map(function (x) {
            return '<button type="button" class="tl-o' + (x[0] === chon ? " is-chon" : "") + '" data-tlo="' + x[0] + '" aria-pressed="' + (x[0] === chon) + '"><i class="' + x[1] + '" aria-hidden="true"></i><b>' + e(x[2]) + "</b><small>" + e(x[3]) + "</small></button>"; }).join("") + "</div>";
        var x = TL_O.filter(function (z) { return z[0] === chon; })[0];
        if (x) {
            h += '<section class="ttn-khoi tl-khoi tl-nhung"><div class="ttn-khoi-dau"><h2><i class="' + x[1] + '" aria-hidden="true"></i>' + e(x[2]) + "</h2><div class=\"tl-nutkhoi\">" +
                x[5].map(function (l) { return '<button type="button" class="ttn-xem" data-tlsrc="' + e(l[1]) + '">' + e(l[0]) + "</button>"; }).join("") +
                '<a class="ttn-xem" href="' + e(urlMo(x[4])) + '" target="_blank" rel="noopener" title="Mở màn gốc ở tab mới"><i class="fas fa-external-link-alt" aria-hidden="true"></i>Mở riêng</a>' +
                '<button type="button" class="ttn-xem" data-tlo="" aria-label="Đóng"><i class="fas fa-times" aria-hidden="true"></i></button></div></div>' +
                '<iframe class="tl-iframe" id="tlIframe" title="' + e(x[2]) + '" src="' + e(urlNhung(x[4])) + '" loading="lazy"></iframe></section>';
        } else h += '<p class="ttn-ghi">Chọn một ô để mở danh mục / quy tắc ngay trong trang (màn gốc sẵn có — quyền sửa theo từng màn, danh mục dùng chung chỉ quản trị sửa).</p>';
        o.innerHTML = khung("fas fa-sliders-h", "Thiết lập tiền lương", "Khai báo danh mục và quy tắc tính lương", "", h);
    }

    /* ================= 2. NHẬP GIỜ CÔNG OT (mô-đun SBDangKyOT của tác tử khác; chưa có → màn Giờ công OT sẵn có) ================= */
    var OT_JS = { trangThai: 0 };   // 0 chưa nạp · 1 đang · 2 có · 3 không có
    function veOt() {
        var ma = st.ma, k = ky();
        NOI.innerHTML = khung("far fa-clock", "Nhập giờ công OT", "Giờ làm thêm khai ở công việc con, duyệt theo luồng Quản lý công việc — tháng " + kyChu(), nutLk("/Luong/GioOT?sbph=" + PH + "&thang=" + k.nam + "-" + ("0" + k.thang).slice(-2), "fas fa-external-link-alt", "Giờ công OT (màn gốc)"),
            '<div id="tlOtTom"></div><div id="tlOtMount" class="tl-otmount">' + cho() + "</div>");
        nguon("ot").then(function (d) {
            if (ma !== st.ma) return; var t = (d && d.Tong) || {}, c = mau("--primary-color", "#2563eb");
            document.getElementById("tlOtTom").innerHTML = '<div class="ttn-the tl-the4">' + the("far fa-clock", c, "Tổng giờ OT đã khai", n1(t.TongGio) || "0", nd(t.SoNguoi) + " người · " + nd(t.SoViec) + " việc") +
                the("fas fa-check-circle", mau("--color-success", "#16a34a"), "Đã duyệt", n1(t.GioDuyet) || "0", "giờ") + the("far fa-hourglass", mau("--color-warning", "#d97706"), "Chờ duyệt việc con", n1(t.GioChoCon) || "0", "giờ") +
                the("far fa-hourglass", mau("--color-warning", "#d97706"), "Chờ duyệt hoàn thành", n1(t.GioChoHt) || "0", "giờ") + "</div>";
        }, function () { });
        var mount = function () {
            if (ma !== st.ma) return; var el = document.getElementById("tlOtMount");
            try { w.SBDangKyOT.mount(el, st.tp ? { cheDo: "quanly", phongBanId: st.tp, thang: k.nam + "-" + ("0" + k.thang).slice(-2) } : { cheDo: "ketoan", thang: k.nam + "-" + ("0" + k.thang).slice(-2) }); }
            catch (x) { el.innerHTML = rong("Không mở được mô-đun Đăng ký OT: " + (x && x.message || x), true); }
        };
        var khongCo = function () {
            if (ma !== st.ma) return;
            document.getElementById("tlOtMount").innerHTML = rong("Mô-đun nhập giờ OT cho kế toán chưa sẵn sàng — dùng màn «Giờ công OT» (nút trên) để xem giờ đã khai / chờ duyệt.");
        };
        if (w.SBDangKyOT && w.SBDangKyOT.mount) return mount();
        if (OT_JS.trangThai === 3) return khongCo();
        if (OT_JS.trangThai === 1) { OT_JS.cho.push(function (ok) { ok ? mount() : khongCo(); }); return; }
        OT_JS.trangThai = 1; OT_JS.cho = [function (ok) { ok ? mount() : khongCo(); }];
        var s = document.createElement("script"); s.src = "/js/sb-dangky-ot.js?v=" + Date.now().toString(36).slice(0, 6);
        var xong = function (ok) { OT_JS.trangThai = ok ? 2 : 3; var l = OT_JS.cho || []; OT_JS.cho = []; l.forEach(function (f) { f(ok); }); };
        s.onload = function () { xong(!!(w.SBDangKyOT && w.SBDangKyOT.mount)); }; s.onerror = function () { xong(false); };
        document.head.appendChild(s);
    }

    /* ================= 3. TÍNH THÊM GIỜ (tiền OT đã có trong bảng lương ↔ giờ OT đã duyệt ở QLCV) ================= */
    function veThemGio() {
        var ma = st.ma;
        NOI.innerHTML = cho();
        $.when(nguon("bl"), nguon("ot").then(null, function () { return $.Deferred().resolve(null); })).then(function (bl, ot) {
            if (ma !== st.ma) return;
            var ds = dsBL(bl), theoNguoi = {};
            ((ot && ot.Ds) || []).forEach(function (r) {
                var key = String(r.MaNhanSu || "").toLowerCase() || "@" + bo(r.HoTen); var z = theoNguoi[key] || (theoNguoi[key] = { duyet: 0, cho: 0, HoTen: r.HoTen, MaNhanSu: r.MaNhanSu, PhongBan: r.PhongBan, Nhom: r.Nhom });
                if (r.TrangThai === "DUYET") z.duyet += so(r.Gio); else z.cho += so(r.Gio);
            });
            var dong = [], da = {};
            ds.forEach(function (x) {
                var key = String(x.MaNhanSu || "").toLowerCase(), z = theoNguoi[key] || theoNguoi["@" + bo(x.HoTen)];
                if (z) da[key || "@" + bo(x.HoTen)] = 1, z._da = 1;
                var gioBL = so(x.GioOtThuong) + so(x.GioOtCuoiTuan);
                if (!z && !gioBL && !so(x.TienOtBangLuong)) return;
                dong.push({ HoTen: x.HoTen, MaNhanSu: x.MaNhanSu, PhongBan: x.PhongBan, _nhom: x._nhom, duyet: z ? z.duyet : 0, cho: z ? z.cho : 0, gt: so(x.GioOtThuong), gc: so(x.GioOtCuoiTuan), tien: so(x.TienOtBangLuong), coBL: true });
            });
            Object.keys(theoNguoi).forEach(function (k2) { var z = theoNguoi[k2]; if (z._da) return; var y = { HoTen: z.HoTen, MaNhanSu: z.MaNhanSu, PhongBan: z.PhongBan, _nhom: z.Nhom }; if (!hopLoc(y)) return;
                dong.push({ HoTen: z.HoTen, MaNhanSu: z.MaNhanSu, PhongBan: z.PhongBan, _nhom: z.Nhom, duyet: z.duyet, cho: z.cho, gt: 0, gc: 0, tien: 0, coBL: false }); });
            var lech = function (r) { return Math.abs(r.duyet - (r.gt + r.gc)) > 0.01; };
            dong.sort(function (a, b) { return (lech(b) ? 1 : 0) - (lech(a) ? 1 : 0) || String(a.HoTen).localeCompare(String(b.HoTen), "vi"); });
            var c = mau("--primary-color", "#2563eb"), soLech = dong.filter(lech).length;
            var h = '<div class="ttn-the tl-the4">' + the("far fa-clock", c, "Giờ OT đã duyệt (QLCV)", n1(tong(dong, "duyet")) || "0", "giờ") + the("fas fa-table", c, "Giờ OT trong bảng lương", n1(tong(dong, function (r) { return r.gt + r.gc; })) || "0", "thường " + (n1(tong(dong, "gt")) || 0) + " · cuối tuần " + (n1(tong(dong, "gc")) || 0)) +
                the("fas fa-hourglass-half", mau("--color-warning", "#d97706"), "Tiền thêm giờ", nd(tong(dong, "tien")) + " đ", "cột K bảng lương (phần OT)") + the("fas fa-exclamation-triangle", mau("--color-danger", "#dc2626"), "Lệch giờ", nd(soLech), "người — duyệt ≠ bảng lương") + "</div>";
            h += '<div class="ttn-boc tl-boc"><table class="ttn-bang tl-bang tl-xuat" data-sbx data-ten="Them gio T' + kyChu().replace("/", ".") + '"><thead><tr><th>STT</th><th>Nhân sự</th><th>Nhóm NS</th><th>Giờ đã duyệt</th><th>Giờ chờ duyệt</th><th>Giờ OT thường (BL)</th><th>Giờ OT cuối tuần (BL)</th><th>Tiền thêm giờ (BL)</th><th>Đối chiếu</th></tr></thead><tbody>' +
                dong.map(function (r, i) { var l = lech(r);
                    return "<tr" + (l ? ' class="tl-canh"' : "") + '><td class="c">' + (i + 1) + '</td><td class="ten"><b>' + e(r.HoTen) + "</b><small>" + e((r.MaNhanSu || "") + (r.PhongBan ? " · " + r.PhongBan : "")) + '</small></td><td class="c">' + e(r._nhom || "") + "</td>" +
                        '<td class="s">' + n1(r.duyet) + '</td><td class="s">' + n1(r.cho) + '</td><td class="s">' + n1(r.gt) + '</td><td class="s">' + n1(r.gc) + '</td><td class="s b">' + n0(r.tien) + "</td>" +
                        '<td class="c">' + (!r.coBL ? '<span class="tl-chip tl-chip--cam">Chưa có dòng bảng lương</span>' : l ? '<span class="tl-chip tl-chip--do">Lệch ' + n1(r.duyet - r.gt - r.gc) + " giờ</span>" : '<span class="tl-chip tl-chip--ok">Khớp</span>') + "</td></tr>"; }).join("") +
                "</tbody></table>" + (dong.length ? "" : rong("Tháng không có giờ làm thêm.")) + "</div>";
            var nut = nutLk(urlSL("themgio"), "fas fa-table", "Phụ cấp thêm giờ (Sổ lương)", true) + nutB("di-tinh", "fas fa-calculator", "Tính lại (bước 4)") + nutLk(urlSL("ot"), "fas fa-chart-bar", "Thống kê làm thêm giờ");
            NOI.innerHTML = khung("fas fa-hourglass-half", "Tính thêm giờ", "Tiền OT từ số giờ đã phê duyệt — tháng " + kyChu(), nut, h) +
                '<p class="ttn-ghi">Tiền thêm giờ = số đã lưu ở bảng lương tháng (Sổ lương › Phụ cấp thêm giờ: giờ OT × lương CB ÷ 22 ÷ 8 × hệ số). Giờ đã duyệt lấy từ việc con OT đã duyệt ở Quản lý công việc. Lệch → sửa giờ ở sheet Phụ cấp thêm giờ hoặc duyệt việc, rồi Tính lại.</p>';
        }, function (m) { if (ma === st.ma) NOI.innerHTML = rong(m, true); });
    }

    /* ================= 4. TÍNH LƯƠNG CHUẨN (= «Lưu bảng lương tháng» của Sổ lương) ================= */
    function veTinh() {
        var ma = st.ma;
        NOI.innerHTML = cho();
        $.when(nguon("bl"), nguon("bh"), nguon("ld").then(null, function () { return $.Deferred().resolve(null); }), nguon("kt").then(null, function () { return $.Deferred().resolve(null); })).then(function (bl, bh, ld, kt) {
            if (ma !== st.ma) return;
            var ds = dsBL(bl), daChiT = (kt && +kt.TrangThai === 1) || (ld && ld.DaChi && !ld.KyMoSua), khoa = (ld && ld.DaDuyet) || daChiT, c = mau("--primary-color", "#2563eb");
            var nut = (CO_GHI && !khoa ? nutB("tinh", "fas fa-play", "Tính lương", true, ' title="Tính và lưu bảng lương tháng theo công thức (như nút «Lưu bảng lương tháng» của Sổ lương) — dòng đã duyệt / tháng đã chi không đổi"') : "") +
                nutLk(urlSL("ns3341"), "fas fa-table", "Sổ lương") +
                '<details class="tl-them"><summary class="btn btn-light ttn-nut" aria-label="Thêm"><i class="fas fa-ellipsis-h" aria-hidden="true"></i></summary><div class="tl-them-ds">' +
                '<a href="' + e(urlSL("ctv")) + '">Lương CTV / khoán</a><a href="' + e(urlSL("thoivu")) + '">Thời vụ</a><a href="' + e(urlSL("bhxh")) + '">Trích nộp bảo hiểm</a><a href="/Luong/PTamUng?sbph=' + PH + '">Tạm ứng</a><a href="' + e(urlSL("biendong")) + '">Biến động nhân sự</a><button type="button" data-tl="tai-lai">Tải lại số liệu</button></div></details>';
            var h = '<div class="ttn-the tl-the4">' + the("fas fa-coins", c, "Tổng thu nhập", nd(tong(ds, "TongCong")) + " đ") + the("fas fa-gift", mau("--color-warning", "#d97706"), "Tổng phụ cấp", nd(tong(ds, L)) + " đ") +
                the("fas fa-shield-alt", mau("--color-info", "#0891b2"), "BH DN (đóng)", nd(bhDN(ds, bh)) + " đ", tyLeDN(bh) ? n1(tyLeDN(bh)) + "% × lương CB" : "") + the("fas fa-hand-holding-usd", mau("--color-warning", "#d97706"), "Tạm ứng", nd(tong(ds, "TamUng")) + " đ") + "</div>";
            if (khoa) h += '<div class="tl-bao"><i class="fas fa-lock" aria-hidden="true"></i>Bảng lương tháng ' + kyChu() + " " + (daChiT ? "đã chi trả" : "đã duyệt") + " — không tính lại. Cần sửa: mở khoá theo quy trình ở Sổ lương (người duyệt / ceo).</div>";
            else if (!CO_GHI) h += '<div class="tl-bao"><i class="fas fa-info-circle" aria-hidden="true"></i>Bạn chỉ có quyền xem lương — tính lương do người có quyền Thêm / Sửa «Lương hàng tháng».</div>';
            h += '<div class="ttn-boc tl-boc"><table class="ttn-bang tl-bang tl-xuat" data-sbx data-ten="Tinh luong T' + kyChu().replace("/", ".") + '"><thead><tr><th>STT</th><th>Họ tên</th><th>Nhóm NS</th><th>Lương CB</th><th>Ngày công</th><th>Phụ cấp</th><th>Công OT (giờ)</th><th>Tổng thu nhập</th><th>Duyệt</th></tr></thead><tbody>' +
                ds.map(function (x, i) { return '<tr><td class="c">' + (i + 1) + '</td><td class="ten"><b>' + e(x.HoTen) + "</b><small>" + e(x.PhongBan || "") + '</small></td><td class="c">' + e(x._nhom) + '</td><td class="s">' + n0(x.LuongCoBan) + '</td><td class="s">' + n1(x.SoCong) + '</td><td class="s">' + n0(L(x)) + "</td>" +
                    '<td class="s">' + n1(so(x.GioOtThuong) + so(x.GioOtCuoiTuan)) + '</td><td class="s b">' + n0(x.TongCong) + '</td><td class="c">' + (so(x.DuyetLuong) >= 2 ? '<i class="fas fa-lock" title="Đã duyệt / khoá" aria-label="Đã duyệt"></i>' : "") + "</td></tr>"; }).join("") +
                '</tbody><tfoot><tr><td colspan="3">Tổng cộng (' + ds.length + ')</td><td class="s">' + n0(tong(ds, "LuongCoBan")) + '</td><td></td><td class="s">' + n0(tong(ds, L)) + '</td><td class="s">' + n1(tong(ds, function (x) { return so(x.GioOtThuong) + so(x.GioOtCuoiTuan); })) + '</td><td class="s">' + n0(tong(ds, "TongCong")) + "</td><td></td></tr></tfoot></table>" +
                (ds.length ? "" : rong("Tháng " + kyChu() + " chưa có bảng lương đã lưu — bấm «Tính lương» để tính và lưu theo công thức.")) + "</div>";
            NOI.innerHTML = khung("fas fa-calculator", "Tính lương chuẩn", "Tự động tính lương, phụ cấp, bảo hiểm, tạm ứng — tháng " + kyChu(), nut, h);
        }, function (m) { if (ma === st.ma) NOI.innerHTML = rong(m, true); });
    }
    function tinhLuong($b) {
        var k = ky();
        if (!w.confirm("Tính và lưu bảng lương tháng " + kyChu() + " theo công thức?\n(như nút «Lưu bảng lương tháng» của Sổ lương) Số sẽ ghi vào CSDL; vẫn sửa / tính lại được cho đến khi duyệt. Dòng đã duyệt / tháng đã chi không đổi.")) return;
        $b.prop("disabled", true);
        $.ajax({ url: "/Luong/CalculateAll", type: "POST", dataType: "json", global: false, headers: { "X-SB-PH": PH }, data: { Nam: k.nam, Thang: k.thang } }).then(function (r) {
            if (r && r.IsSuccess === false) return bao(r.Message || "Chưa tính được bảng lương tháng.");
            bao("Đã tính và lưu bảng lương tháng " + kyChu() + ".", true); xoaKho(); veThe(); ve();
        }, function () { bao("Không tính được bảng lương tháng."); }).always(function () { $b.prop("disabled", false); });
    }

    /* ================= 5. DUYỆT BẢNG LƯƠNG (quy trình sẵn có: trình → người duyệt → kế toán chi trả) ================= */
    function luotCho(d) { return ((d && d.Luot) || []).filter(function (l) { return l.TrangThai === "CHO"; })[0] || null; }
    function veDuyet() {
        var ma = st.ma;
        NOI.innerHTML = cho();
        $.when(nguon("bl"), nguon("ld"), nguon("kt").then(null, function () { return $.Deferred().resolve(null); })).then(function (bl, d, kt) {
            if (ma !== st.ma) return;
            var ds = dsBL(bl), all = bl || [], c = mau("--primary-color", "#2563eb"), lc = luotCho(d), cuoi = ((d && d.Luot) || [])[0], daChi = (kt && +kt.TrangThai === 1) || (d.DaChi && !d.KyMoSua);
            var tenND = ((d && d.NguoiDuyet) || []).filter(function (x) { return x.IsActive !== false; }).map(function (x) { return x.HoTen || x.UserName; }).join(", ") || "—";
            var buoc = function (so2, ten, ai, tt, lop, luc) { return '<li class="tl-qt-' + lop + '"><span class="tl-qt-so">' + so2 + "</span><div><b>" + e(ten) + "</b><small>" + e(ai) + "</small><em>" + tt + (luc ? " · " + e(luc) : "") + "</em></div></li>"; };
            var b1 = lc ? ["Đã trình", "ok", lc.NgayTrinh] : d.DaDuyet ? ["Đã trình", "ok", cuoi && cuoi.NgayTrinh] : cuoi && cuoi.TrangThai === "TRALAI" ? ["Bị trả lại — trình lại", "do", cuoi.NgayXuLy] : all.length ? ["Đang lập", "cho", ""] : ["Chưa lưu bảng lương", "cho", ""];
            var b2 = d.DaDuyet ? ["Đã duyệt", "ok", cuoi && cuoi.NgayXuLy] : lc ? ["Chờ duyệt", "cho", ""] : ["Chưa trình", "tat", ""];
            var b3 = daChi ? ["Đã chi trả", "ok", kt && kt.NgayXacNhan] : d.DaDuyet ? ["Chờ thanh toán", "cho", ""] : ["Chờ duyệt xong", "tat", ""];
            var h = '<div class="tl-duyet"><div class="tl-duyet-tom"><h3>Bảng lương tháng ' + kyChu() + " " + trangThaiChip(d, kt, all.length) + "</h3>" +
                '<dl><dt>Số nhân sự</dt><dd>' + nd(ds.length) + "</dd><dt>Tổng chi lương</dt><dd>" + nd(tong(ds, function (x) { return M(x) + so(x.TamUngDuAn); })) + " đ</dd><dt>Thực chi</dt><dd><b>" + nd(tong(ds, "ThucLanh")) + " đ</b></dd></dl>" +
                (ds.length !== all.length ? '<p class="ttn-ghi">Số trên theo bộ lọc; duyệt áp dụng cả bảng lương tháng (' + all.length + " người).</p>" : "") + "</div>" +
                '<div class="tl-duyet-qt"><h4>Quy trình duyệt</h4><ol class="tl-qt">' +
                buoc(1, "Người lập – trình duyệt", lc ? lc.NguoiTrinh : cuoi ? cuoi.NguoiTrinh : "Kế toán lương", b1[0], b1[1], b1[2]) +
                buoc(2, "Người duyệt lương", tenND, b2[0], b2[1], b2[2]) +
                buoc(3, "Kế toán – thanh toán", daChi ? ((kt && kt.NguoiXacNhan) || "Đã xác nhận") : "Xác nhận chi trả ở Sổ lương", b3[0], b3[1], b3[2]) + "</ol></div></div>";
            var coThaoTac = false, nut = "";
            if (daChi) h += '<div class="tl-bao"><i class="fas fa-lock" aria-hidden="true"></i>Tháng đã chi trả (khoá). Cần sửa: «Đề nghị mở khoá» ở Sổ lương.</div>';
            else if (lc) {
                if (d.LaNguoiDuyet) { coThaoTac = true; nut = nutB("ld-DUYET", "fas fa-check", lc.Loai === "MOKHOA" ? "Duyệt mở khoá" : "Phê duyệt", true) + nutB("ld-TRALAI", "fas fa-undo", lc.Loai === "MOKHOA" ? "Từ chối" : "Từ chối / trả lại"); }
                if (lc.NguoiTrinh === d.Toi || d.LaNguoiDuyet) { coThaoTac = true; nut += nutB("ld-HUY", "fas fa-times", "Huỷ lượt chờ"); }
                if (!d.LaNguoiDuyet) h += '<div class="tl-bao"><i class="far fa-hourglass" aria-hidden="true"></i>Đang chờ người duyệt: ' + e(tenND) + ". Người duyệt đã nhận nhắc việc.</div>";
            } else if (!d.DaDuyet && all.length && CO_GHI) { coThaoTac = true; nut = nutB("ld-TRINH", "fas fa-paper-plane", d.LaCeo ? "Duyệt ngay (ceo)" : (cuoi && cuoi.TrangThai === "TRALAI" ? "Trình duyệt lại" : "Trình duyệt"), true); }
            else if (d.DaDuyet) h += '<div class="tl-bao tl-bao--ok"><i class="fas fa-check-circle" aria-hidden="true"></i>Đã duyệt. Bước tiếp: Thanh toán (chuyển khoản) → xác nhận chi trả.</div>';
            if (coThaoTac) h += '<label class="tl-ykien"><span>Ý kiến / ghi chú</span><textarea id="tlYKien" rows="3" placeholder="' + (lc ? "Từ chối cần ghi lý do" : "Ghi chú cho người duyệt (tuỳ chọn)") + '"></textarea></label><div class="tl-nutduyet">' + nut + "</div>";
            var ls = (d.Luot || []).slice(0, 12);
            if (ls.length) h += '<h4 class="tl-h4">Lịch sử trình / duyệt</h4><div class="ttn-boc tl-boc tl-boc--thap"><table class="ttn-bang tl-bang"><thead><tr><th>Loại</th><th>Trạng thái</th><th>Người trình</th><th>Lúc trình</th><th>Người xử lý</th><th>Lúc xử lý</th><th>Ghi chú / lý do</th></tr></thead><tbody>' +
                ls.map(function (l) { return "<tr><td>" + (l.Loai === "MOKHOA" ? "Mở khoá" : "Duyệt") + "</td><td>" + e({ CHO: "Chờ duyệt", DADUYET: "Đã duyệt", TRALAI: "Trả lại", HUY: "Huỷ" }[l.TrangThai] || l.TrangThai) + "</td><td>" + e(l.NguoiTrinh) + "</td><td>" + e(l.NgayTrinh) + "</td><td>" + e(l.NguoiXuLy || "") + "</td><td>" + e(l.NgayXuLy || "") + "</td><td>" + e([l.GhiChu, l.LyDo].filter(Boolean).join(" · ")) + "</td></tr>"; }).join("") + "</tbody></table></div>";
            NOI.innerHTML = khung("far fa-check-circle", "Duyệt bảng lương", "Trình và phê duyệt theo quy trình", nutLk(urlSL("ns3341", "&duyet=1"), "fas fa-user-check", "Duyệt trong Sổ lương"), h);
        }, function (m) { if (ma === st.ma) NOI.innerHTML = rong(m, true); });
    }
    function ldLam(hd, $b) {
        nguon("ld").then(function (d) {
            var lc = luotCho(d), gc = $.trim($("#tlYKien").val() || ""), p = { HanhDong: hd, GhiChu: gc || null }, xong = "";
            if (hd === "TRINH") { if (!w.confirm(d.LaCeo ? "ceo duyệt NGAY bảng lương tháng " + kyChu() + " (không qua quy trình)? Sau khi duyệt bảng lương khoá sửa." : "Trình duyệt bảng lương tháng " + kyChu() + " cho người duyệt?")) return; xong = d.LaCeo ? "Đã duyệt bảng lương tháng " + kyChu() + "." : "Đã trình — người duyệt đã nhận thông báo."; }
            else { if (!lc) return bao("Không còn lượt chờ duyệt."); p.Id = lc.Id;
                if (hd === "TRALAI" && !gc) return bao("Cần ghi lý do từ chối / trả lại.");
                if (hd === "DUYET" && !w.confirm("Phê duyệt bảng lương tháng " + kyChu() + " (" + lc.NguoiTrinh + " trình)? Bảng lương sẽ khoá sửa.")) return;
                if (hd === "HUY" && !w.confirm("Huỷ lượt đang chờ duyệt?")) return;
                xong = hd === "DUYET" ? "Đã phê duyệt." : hd === "TRALAI" ? "Đã trả lại — người trình đã nhận thông báo." : "Đã huỷ lượt chờ duyệt."; }
            $b.prop("disabled", true);
            api("ld", p).then(function (r) {
                if (r && r.DemoKhongGhi) return bao("Bản demo: không ghi / không gửi thông báo thật.");
                bao(xong, true); xoaKho("ld"); xoaKho("kt"); xoaKho("bl"); veThe(); ve();
            }, function (m) { bao(m); }).always(function () { $b.prop("disabled", false); });
        }, function (m) { bao(m); });
    }

    /* ================= 6. THANH TOÁN (kỳ chi trả + báo cáo xuất; chuyển khoản ở màn Chi lương tháng) ================= */
    function veThanhToan() {
        var ma = st.ma;
        NOI.innerHTML = cho();
        $.when(nguon("bl"), nguon("kt").then(null, function () { return $.Deferred().resolve(null); }), nguon("ld").then(null, function () { return $.Deferred().resolve(null); })).then(function (bl, kt, ld) {
            if (ma !== st.ma) return;
            var ds = dsBL(bl), daChi = (kt && +kt.TrangThai === 1) || (ld && ld.DaChi && !ld.KyMoSua), thieuTk = ds.filter(function (x) { return so(x.ThucLanh) > 0 && !x.SoTaiKhoan; });
            var tt = daChi ? '<span class="tl-chip tl-chip--ok">Đã chi trả</span>' : kt && +kt.TrangThai === 2 ? '<span class="tl-chip tl-chip--cam">Mở sửa sau chi</span>' : ld && ld.DaDuyet ? '<span class="tl-chip tl-chip--cam">Chờ thanh toán</span>' : '<span class="tl-chip">Chưa duyệt</span>';
            var bc = [
                ["far fa-file-excel", "Bảng lương chi tiết từng nhân sự", "XLS / in", '<button type="button" class="ttn-xem" data-tl="xuat-bang">Xuất XLS</button><button type="button" class="ttn-xem" data-tl="in-bang">In / PDF</button>'],
                ["fas fa-building", "Tổng hợp chi lương theo phòng ban", "bảng dưới · Sổ lương", '<a class="ttn-xem" href="' + e(urlSL("phong")) + '">Mở</a>'],
                ["fas fa-users", "Tổng chi theo nhóm nhân sự", "NS01 – NS04 · bảng dưới", '<a class="ttn-xem" href="/Luong/TongThuNhap?sbph=luong">Tổng thu nhập</a>'],
                ["fas fa-university", "File chuyển khoản ngân hàng", "XLS theo mẫu ngân hàng", '<a class="ttn-xem" href="/Luong/ChiLuongThang?sbph=' + PH + '">Mở</a>'],
                ["fas fa-shield-alt", "Bảng kê BHXH, BHYT, BHTN", "trích nộp theo lương", '<a class="ttn-xem" href="' + e(urlSL("bhxh")) + '">Mở</a>'],
                ["fas fa-chart-line", "Báo cáo quản trị", "luỹ kế, so sánh, tổng hợp chi phí", '<a class="ttn-xem" href="' + e(urlSL("tongcp")) + '">Mở</a>'],
                ["far fa-file-alt", "Phiếu lương từng người", "gửi / in phiếu", '<a class="ttn-xem" href="' + e(urlSL("phieu")) + '">Mở</a>']];
            var nhom = function (keyFn) { var m = {}, o = []; ds.forEach(function (x) { var k2 = keyFn(x); if (!m[k2]) { m[k2] = { ten: k2, n: 0, m: 0, q: 0 }; o.push(m[k2]); } m[k2].n++; m[k2].m += M(x) + so(x.TamUngDuAn); m[k2].q += so(x.ThucLanh); }); return o.sort(function (a, b) { return b.q - a.q; }); };
            var bangNhom = function (tieu, rows) { return '<div class="ttn-boc tl-boc tl-boc--thap"><table class="ttn-bang tl-bang"><thead><tr><th>' + tieu + '</th><th>Số người</th><th>Tổng chi lương</th><th>Thực chi</th></tr></thead><tbody>' +
                rows.map(function (r) { return "<tr><td>" + e(r.ten) + '</td><td class="s">' + r.n + '</td><td class="s">' + n0(r.m) + '</td><td class="s b">' + n0(r.q) + "</td></tr>"; }).join("") + "</tbody></table>" + (rows.length ? "" : rong("Không có dữ liệu.")) + "</div>"; };
            var h = '<div class="tl-tt"><section class="ttn-khoi tl-khoi"><div class="ttn-khoi-dau"><h2><i class="fas fa-file-export" aria-hidden="true"></i>Danh mục báo cáo xuất <small>XLS / PDF</small></h2></div><ul class="tl-bc">' +
                bc.map(function (b) { return '<li><i class="' + b[0] + '" aria-hidden="true"></i><div><b>' + e(b[1]) + "</b><small>" + e(b[2]) + '</small></div><span class="tl-bc-nut">' + b[3] + "</span></li>"; }).join("") + "</ul></section>" +
                '<section class="ttn-khoi tl-khoi tl-ttl"><div class="ttn-khoi-dau"><h2><i class="fas fa-money-check-alt" aria-hidden="true"></i>Thanh toán lương</h2></div><dl>' +
                "<dt>Trạng thái</dt><dd>" + tt + "</dd><dt>Ngày chi trả</dt><dd>" + e(daChi && kt ? (kt.NgayXacNhan || "") + " · " + (kt.NguoiXacNhan || "") : daChi ? "Đã xác nhận" : "—") + "</dd>" +
                "<dt>Số tiền thanh toán</dt><dd><b>" + nd(tong(ds, "ThucLanh")) + " đ</b></dd><dt>Số người</dt><dd>" + ds.length + (thieuTk.length ? ' · <span class="tl-do" title="' + e(thieuTk.map(function (x) { return x.HoTen; }).join(", ")) + '">' + thieuTk.length + " chưa có số tài khoản</span>" : "") + "</dd></dl>" +
                '<div class="tl-nutduyet">' + nutLk("/Luong/ChiLuongThang?sbph=" + PH, "fas fa-exchange-alt", "Lập lệnh chuyển khoản", true) + nutLk(urlSL("ns3341"), "fas fa-check-double", "Xác nhận chi trả (Sổ lương)") + "</div>" +
                '<p class="ttn-ghi">Chuyển khoản 2 lần / tháng (lô KHAC trừ vào lô LUONG) ở màn Chi lương tháng; sau khi chi, «Xác nhận chi trả» ở Sổ lương khoá tháng.</p></section></div>' +
                '<div class="tl-tt2">' + khung("fas fa-building", "Tổng hợp theo phòng ban", "", "", bangNhom("Phòng ban", nhom(function (x) { return x.PhongBan || "Chưa có phòng ban"; }))) +
                khung("fas fa-users", "Tổng chi theo nhóm nhân sự", "", "", bangNhom("Nhóm NS", nhom(function (x) { return x._nhom; }))) + "</div>";
            NOI.innerHTML = h;
        }, function (m) { if (ma === st.ma) NOI.innerHTML = rong(m, true); });
    }

    /* ---------- Xuất Excel / In ---------- */
    function xuatBang(tb) {
        tb = tb || NOI.querySelector("table.tl-xuat");
        if (!tb) { if (st.buoc === "thanhtoan") { st.buoc = "lap"; st.con = "bang"; ve(); } return bao("Mở «Lập bảng lương» để xuất bảng thanh toán."); }
        if (!w.kendo || !kendo.ooxml) return bao("Chưa tải được bộ xuất Excel.");
        var rows = [], dung = {};
        $(tb).find("tr").each(function (ri) {
            if (this.closest(".sbx-cot")) return; var cells = [], ci = 0;
            $(this).children("th,td").each(function () {
                if ($(this).hasClass("sbx-cot") || $(this).hasClass("sbx-h")) return;
                while (dung[ri + ":" + ci]) { cells.push({}); ci++; }
                var cs = +this.getAttribute("colspan") || 1, rs = +this.getAttribute("rowspan") || 1, t = $.trim($(this).clone().find("small,i").remove().end().text()).replace(/\s+/g, " ");
                var cl = this.classList.contains("s"), num = cl ? Number(t.replace(/\./g, "").replace(",", ".")) : NaN;
                var c = { value: cl && t !== "" && isFinite(num) ? num : t, bold: this.tagName === "TH" || $(this).closest("tfoot").length > 0 || this.classList.contains("b") };
                if (cl) c.format = "#,##0.##"; if (cs > 1) c.colSpan = cs; if (rs > 1) c.rowSpan = rs;
                for (var a = 0; a < rs; a++) for (var b = 0; b < cs; b++) if (a || b) dung[(ri + a) + ":" + (ci + b)] = 1;
                cells.push(c); ci++;
                for (var b2 = 1; b2 < cs; b2++) { cells.push({}); ci++; }
            });
            rows.push({ cells: cells });
        });
        var dv = dvDong(), ten = tb.getAttribute("data-ten") || "Tien luong";
        if (tb.closest("#tlIn1")) rows.unshift({ cells: [{ value: dv ? dv.TenGoi : "", bold: true }] }, { cells: [{ value: "BẢNG THANH TOÁN TIỀN LƯƠNG VÀ PHỤ CẤP THÁNG " + kyChu(), bold: true }] }, { cells: [{ value: "Đơn vị: đồng" }] });
        var wb = new kendo.ooxml.Workbook({ sheets: [{ title: "Tien luong", rows: rows }] });
        kendo.saveAs({ dataURI: wb.toDataURL(), fileName: ten + ".xlsx" });
    }
    function inBang() {
        if (st.buoc !== "lap" || st.con !== "bang") { st.buoc = "lap"; st.con = "bang"; ve(); setTimeout(function () { var t = setInterval(function () { if (document.getElementById("tlIn1")) { clearInterval(t); w.print(); } }, 200); setTimeout(function () { clearInterval(t); }, 15000); }, 50); return; }
        w.print();
    }

    /* ---------- sự kiện ---------- */
    $(R).on("click", "#tlBuoc [data-b]", function () { st.buoc = this.getAttribute("data-b"); ve(); })
        .on("click", "[data-con]", function () { st.con = this.getAttribute("data-con"); ve(); })
        .on("click", "[data-tlo]", function () { st.iframe = this.getAttribute("data-tlo") || ""; veThietLap(); })
        .on("click", "[data-tlsrc]", function () { var f = document.getElementById("tlIframe"); if (f) f.src = urlNhung(this.getAttribute("data-tlsrc")); })
        .on("click", "[data-tl]", function () {
            var a = this.getAttribute("data-tl"), $b = $(this);
            if (a === "di-tinh") { st.buoc = "tinh"; return ve(); }
            if (a === "tinh") return tinhLuong($b);
            if (a === "cc-lay") return veCC(true);
            if (a === "dc-ls") return veDC(true);
            if (a === "dc-ds") return veDC(false);
            if (a === "tai-lai") { xoaKho(); veThe(); return ve(); }
            if (a === "xuat-bang") { var cu = st.buoc; st.buoc = "lap"; st.con = "bang"; ve(); var t = setInterval(function () { var tb = document.querySelector("#tlIn1 table.tl-xuat"); if (tb) { clearInterval(t); xuatBang(tb); } }, 200); setTimeout(function () { clearInterval(t); }, 15000); return; }
            if (a === "in-bang") return inBang();
            if (/^ld-/.test(a)) return ldLam(a.slice(3), $b);
        });
    $("#tlXuat").on("click", function () { xuatBang(); });
    $("#tlIn").on("click", inBang);
    $th.on("change", function () { st.iframe = ""; veThe(); ve(); });
    $dv.on("change", function () { DV.chon = this.value || ""; st.dv = DV.chon; veThe(); ve(); });
    $pb.on("change", function () { if (st.tp) { st.tp = this.value || st.tp; try { localStorage.setItem("tienluong:tp", st.tp); } catch (x) { } } veThe(); ve(); });
    $dt.on("change", function () { veThe(); ve(); });
    var hen; $tim.on("input", function () { clearTimeout(hen); hen = setTimeout(function () { veThe(); ve(); }, 300); });
    $(document).on("keydown.tl", function (ev) { if (ev.key === "Escape" && st.iframe && st.buoc === "lap" && st.con === "tl") { st.iframe = ""; veThietLap(); } });

    /* ---------- khởi động: URL ?thang=&buoc=&con= > nhớ > tháng trước ---------- */
    (function () {
        var q = new URLSearchParams(location.search), luu = {}; try { luu = JSON.parse(localStorage.getItem("tienluong:nho") || "{}") || {}; } catch (x) { }
        var d = new Date(); d.setDate(1); d.setMonth(d.getMonth() - 1);
        var macDinh = d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2), th = q.get("thang") || luu.thang || macDinh;
        if (/^\d{4}-\d{1,2}$/.test(th) && th.split("-")[1].length === 1) th = th.split("-")[0] + "-0" + th.split("-")[1];
        $th.val(/^\d{4}-\d{2}$/.test(th) ? th : macDinh);
        var b = q.get("buoc") || luu.buoc; if (BUOC.indexOf(b) >= 0) st.buoc = b;
        var c = q.get("con") || luu.con; if (CON.some(function (x) { return x[0] === c; })) st.con = c;
        if (luu.dt != null && $dt.find('option[value="' + luu.dt + '"]').length) $dt.val(luu.dt);
        if (luu.dv != null) st.dv = luu.dv;
    })();
    // 13/12/2026 chế độ Trưởng phòng: không có quyền màn lương (Sổ lương / Kế toán) nhưng quản lý phòng → chỉ xem phòng mình (BE lọc theo PhongBanId)
    function napPhamVi() {
        return $.ajax({ url: "/Luong/TncnApi/tn-phamvi", type: "POST", contentType: "application/json", dataType: "json", global: false, headers: { "X-SB-PH": PH }, data: "{}" })
            .then(function (r) {
                var d = r && r.IsSuccess ? r.Data : null;
                if (!d || d.TaiChinh || d.BanGiamDoc || !d.TruongPhong || !(d.PhongBan || []).length) return;
                st.tpDs = d.PhongBan; var nho = ""; try { nho = localStorage.getItem("tienluong:tp") || ""; } catch (x) { }
                st.tp = d.PhongBan.some(function (p) { return p.Id === nho; }) ? nho : d.PhongBan[0].Id;
                R.classList.add("tl-truongphong");
                var nhan = R.querySelector("#tlPb"); if (nhan && nhan.closest("label")) { var sp = nhan.closest("label").querySelector(".ttn-nhan"); if (sp) sp.textContent = "Phòng ban (phạm vi của bạn)"; }
            }, function () { return $.Deferred().resolve(); });
    }
    $.when(napDonVi(), napPhamVi()).always(function () {
        if (st.tp) napPb([]);
        nguon("bl").then(function (bl) { napPb((bl || []).filter(function (x) { return hopDv(x.NhanSuId); })); });
        veThe(); ve();
    });
})(window.jQuery, window);
