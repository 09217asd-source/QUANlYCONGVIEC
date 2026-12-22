/* =====================================================================================================
   13/12/2026 — Kế hoạch tài chính Đợt C: «Kế hoạch cá nhân» năm (DeXuat_KeHoachTaiChinh_7Hinh_13-12.md hình 7).
   Trang /ChiPhiDuAn/KeHoachCaNhan?nam=&tk= · dữ liệu POST /ChiPhiDuAn/KeHoachCaNhanApi/{doc|ds|ls|luu|trinh|duyet|tralai|mokhoa} → sp_TC_KeHoachCaNhan.
   Một nguồn: lương & phụ cấp 12 tháng = dòng của người trong Kế hoạch chi phí năm (công thức SBTcKeHoach.tinh, chỉ đọc);
   thưởng dự án dự kiến = gợi ý từ giá trị HĐ × tỷ lệ trích quỹ (Cấu hình thưởng động) ÷ số người, sửa được;
   công quản lý = tỷ lệ (mặc định 20 %) × thưởng dự kiến trong kế hoạch của cấp dưới (chỉ tính khi xem).
   Dùng khung / CSS của sb-tc-kehoach.js (.tkh-*).
   ===================================================================================================== */
(function (w, $) {
    "use strict";
    if (!$ || w.SBTcCaNhan || !w.SBTcKeHoach) return;
    var K = w.SBTcKeHoach, T = K.tinh, API = "/ChiPhiDuAn/KeHoachCaNhanApi/", THG = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
    var TT = { "": ["Chưa lập", ""], NHAP: ["Đang lập", "nhap"], TRALAI: ["Bị trả lại", "trinh"], TRINH: ["Chờ duyệt", "trinh"], DUYET: ["Đã duyệt", "duyet"] };
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function n0(v) { return Math.round(+v || 0).toLocaleString("vi-VN"); }
    function tr(v, le) { return ((+v || 0) / 1e6).toLocaleString("vi-VN", { minimumFractionDigits: le == null ? 2 : le, maximumFractionDigits: le == null ? 2 : le }); }
    function so(s) { var v = String(s == null ? "" : s).replace(/[^\d,-]/g, "").replace(",", "."); return +v || 0; }
    function sum(l) { return l.reduce(function (a, x) { return a + (+x || 0); }, 0); }
    function goi(ten, body) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                  function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    function bao(ok, m) { if (w.toastr) w.toastr[ok ? "success" : "error"](m); else if (!ok) w.alert(m); }
    var CSS2 = ".tcn-ng{min-width:220px;min-height:41px;border:1px solid var(--border-color,#dfe3ea);border-radius:8px;padding:0 8px;background:var(--bg-card,#fff);color:inherit}" +
        ".tcn-o{min-height:34px;width:100%;min-width:72px;border:1px solid var(--border-color,#dfe3ea);border-radius:6px;padding:0 6px;text-align:right;background:var(--bg-card,#fff);color:inherit}" +
        ".tcn-o.ten{text-align:left;min-width:160px}.tcn-cho{display:inline-block;margin-left:6px;padding:1px 8px;border-radius:10px;font-size:12px;font-weight:600;background:var(--color-warning,#f59e0b);color:#fff}" +
        ".tcn-luoi{display:grid;gap:10px;grid-template-columns:minmax(0,1fr) minmax(0,1fr)}@media (max-width:991.98px){.tcn-luoi{grid-template-columns:1fr}}";

    function ve(host, opt) {
        opt = opt || {};
        if (!$("#tkhCss").length) $("<style id='tkhCss'>").text(K.css).appendTo("head");
        if (!$("#tcnCss").length) $("<style id='tcnCss'>").text(CSS2).appendTo("head");
        var $h = $(host).addClass("tkh"), st = { nam: +opt.nam || new Date().getFullYear(), tk: opt.tk || null, d: null, ds: null, kh: null, doi: false };

        function nap() {
            $h.html("<div class='tkh-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải kế hoạch cá nhân…</div>");
            $.when(goi("doc", { Nam: st.nam, TkId: st.tk }), st.ds && st.ds.Nam === st.nam ? st.ds : goi("ds", { Nam: st.nam }).then(null, function () { return $.Deferred().resolve(null).promise(); }))
                .done(function (d, ds) { st.d = d; st.ds = ds; st.tk = d.TkId; st.kh = chuan(d); st.doi = false; veTat(); })
                .fail(function (m) { $h.html("<div class='tkh-trong'><i class='fas fa-lock' aria-hidden='true'></i> " + E(m) + "</div>"); });
        }
        /* kế hoạch đã lưu + gợi ý dự án mới chưa có trong kế hoạch */
        function chuan(d) {
            var k = $.extend(true, { OT: [], DonGiaOT: 0, ThuongDA: [], KPI: [], GhiChu: "" }, d.KeHoach || {});
            var ot = {}; (k.OT || []).forEach(function (x) { ot[+x.Thang] = +x.Gio || 0; }); k.OT = THG.map(function (m) { return { Thang: m, Gio: ot[m] || 0 }; });
            if (!(+k.DonGiaOT > 0) && d.NS) { var sn = +((d.CauHinh || {}).SoNgay) || 22; k.DonGiaOT = Math.round((+d.NS.Luong || 0) / sn / 8 * 1.5 / 1000) * 1000; }
            var co = {}; (k.ThuongDA || []).forEach(function (x) { if (x.DuAnId) co[String(x.DuAnId).toLowerCase()] = x; });
            (d.DuAn || []).forEach(function (a) { var x = co[String(a.DuAnId).toLowerCase()]; if (!x) k.ThuongDA.push({ DuAnId: a.DuAnId, DuKien: +a.GoiY || 0, GhiChu: "", _moi: true }); });
            return k;
        }
        function luong12() {
            var d = st.d, r = d.NS, ch = d.CauHinh || {};
            if (!r) return null;
            var sn = +ch.SoNgay || 22, coTrong = function (m) { return m >= (r.TuThang || 1) && m <= (r.DenThang || 12); };
            var dong = {
                Luong: THG.map(function (m) { return coTrong(m) ? +r.Luong || 0 : 0; }),
                Com: THG.map(function (m) { return coTrong(m) ? T.comThang(ch, r, m) * sn : 0; }),
                Xang: THG.map(function (m) { return coTrong(m) ? +r.XangXe || 0 : 0; }),
                CC: THG.map(function (m) { return coTrong(m) ? (+r.ChuyenCan || 0) + (+r.Khac || 0) : 0; }),
                BH: THG.map(function (m) { return coTrong(m) ? +r.BH || 0 : 0; })
            };
            dong.TN = THG.map(function (m, i) { return dong.Luong[i] + dong.Com[i] + dong.Xang[i] + dong.CC[i]; });
            return dong;
        }
        function tong() {
            var L = luong12(), k = st.kh, d = st.d;
            var ot = sum(k.OT.map(function (x) { return x.Gio; })) * (+k.DonGiaOT || 0);
            var tdA = sum(k.ThuongDA.map(function (x) { return x.DuKien; }));
            var cd = sum((d.CapDuoi || []).map(function (x) { return x.ThuongDA; })), ql = cd * (+d.TyLeCongQL || 0) / 100;
            var luong = L ? sum(L.TN) : 0;
            return { luong: luong, ot: ot, gioOT: sum(k.OT.map(function (x) { return x.Gio; })), tdA: tdA, ql: ql, cd: cd, tong: luong + ot + tdA + ql };
        }
        function sua() { var d = st.d; return !!d.CoSua; }

        function veTat() {
            var d = st.d, s = TT[d.TrangThai || ""] || TT[""], ds = (st.ds && st.ds.Ds) || [];
            var cho = ds.filter(function (x) { return x.ChoToiDuyet; }).length;
            $h.html(
                "<div class='tkh-dau'><div><h2><i class='fas fa-user-chart mr-1' aria-hidden='true'></i>Kế hoạch cá nhân năm " + d.Nam + (d.LaToi ? "" : " — " + E(d.HoTen)) + "</h2>" +
                "<small>Thu nhập kế hoạch: lương & phụ cấp theo Kế hoạch chi phí năm · làm thêm giờ · thưởng dự án dự kiến · công quản lý · KPI & mục tiêu. <a href='/ChiPhiDuAn/KeHoachTaiChinh?nam=" + d.Nam + "'>Kế hoạch chi phí năm ›</a></small></div>" +
                "<div class='tkh-nut'><button type='button' class='btn btn-light border' data-k='ls'><i class='fas fa-history' aria-hidden='true'></i>Lịch sử</button>" +
                "<button type='button' class='btn btn-light border' data-k='in'><i class='fas fa-print' aria-hidden='true'></i>In</button></div></div>" +
                "<div class='tkh-loc'><label>Năm: <select data-k='nam'>" + [d.Nam - 1, d.Nam, d.Nam + 1].map(function (n) { return "<option" + (n === d.Nam ? " selected" : "") + ">" + n + "</option>"; }).join("") + "</select></label>" +
                (ds.length > 1 ? "<label>Người: <select class='tcn-ng' data-k='ng'>" + ds.map(function (x) {
                    return "<option value='" + x.TkId + "'" + (String(x.TkId).toLowerCase() === String(d.TkId).toLowerCase() ? " selected" : "") + ">" + E((x.LaToi ? "Tôi — " : "") + x.HoTen + (x.PhongBan ? " · " + x.PhongBan : "") + (x.ChoToiDuyet ? " ⏳ chờ bạn duyệt" : x.TrangThai ? " (" + (TT[x.TrangThai] || TT[""])[0] + ")" : "")) + "</option>"; }).join("") + "</select>" +
                    (cho ? "<span class='tcn-cho'>" + cho + " chờ bạn duyệt</span>" : "") + "</label>" : "") +
                "<label>Trạng thái: <span class='tkh-tt " + s[1] + "'>" + s[0] + "</span></label>" + (st.doi ? "<span class='tkh-tt trinh'>Có thay đổi chưa lưu</span>" : "") +
                "<label class='mo' style='font-weight:400'>Người duyệt: <b>" + E(d.NguoiDuyetDuKien) + "</b></label></div>" +
                (d.TrangThai === "TRALAI" && d.LyDo ? "<div class='tkh-canh'><i class='fas fa-undo' aria-hidden='true'></i> Bị trả lại: " + E(d.LyDo) + (d.NguoiDuyet ? " — " + E(d.NguoiDuyet) : "") + "</div>" : "") +
                (!d.NS ? "<div class='tkh-canh'><i class='fas fa-info-circle' aria-hidden='true'></i> Chưa có dòng lương của bạn trong Kế hoạch chi phí năm " + d.Nam + " (chỉ nhân sự NS01 / NS02 có dòng). Phần lương & phụ cấp để trống; các phần khác vẫn lập được.</div>"
                    : !d.KeHoachNamTT ? "<div class='tkh-canh'><i class='fas fa-info-circle' aria-hidden='true'></i> Kế hoạch chi phí năm " + d.Nam + " chưa lập — lương & phụ cấp đang tính theo dữ liệu lương hiện tại.</div>" : "") +
                "<div data-k='kpi'></div><div data-k='than'></div>" +
                "<div class='tkh-the tkh-chan'><div class='ghi'><b><i class='fas fa-info-circle' aria-hidden='true'></i> Ghi chú</b><br>Đây là kế hoạch, không phải số chi trả. Thưởng dự án thực nhận theo Chi thưởng dự án / Thưởng cuối năm khi chốt." +
                (d.NguoiDuyet && d.TrangThai === "DUYET" ? "<br>Duyệt: " + E(d.NguoiDuyet) + " · " + E(d.NgayDuyet) : d.NguoiSua ? "<br>Sửa lần cuối: " + E(d.NguoiSua) + " · " + E(d.NgaySua) : "") + "</div>" +
                (sua() ? "<button type='button' class='btn btn-light border' data-k='luu'><i class='far fa-save' aria-hidden='true'></i>Lưu nháp</button>" +
                         "<button type='button' class='btn btn-primary' data-k='trinh'><i class='fas fa-paper-plane' aria-hidden='true'></i>Lưu & trình duyệt</button>" : "") +
                (d.CoDuyet ? "<button type='button' class='btn btn-light border' data-k='tralai'><i class='fas fa-undo' aria-hidden='true'></i>Trả lại</button><button type='button' class='btn btn-primary' data-k='duyet'><i class='fas fa-check' aria-hidden='true'></i>Duyệt</button>" : "") +
                (d.CoMoKhoa ? "<button type='button' class='btn btn-light border' data-k='mokhoa'><i class='fas fa-lock-open' aria-hidden='true'></i>Mở khoá để điều chỉnh</button>" : "") + "</div>");
            veKpi(); veThan();
        }
        function veKpi() {
            var t = tong(), d = st.d, o = function (ic, nhan, gt, phu, lop) { return "<div class='tkh-the " + (lop || "") + "'><i class='" + ic + "' aria-hidden='true'></i><span><small>" + nhan + "</small><b>" + gt + "</b><small>" + phu + "</small></span></div>"; };
            $h.find("[data-k='kpi']").html("<div class='tkh-kpi'>" +
                o("fas fa-money-check-alt", "Lương & phụ cấp", tr(t.luong) + " tr", d.NS ? tr(t.luong / 12) + " tr/tháng" : "chưa có dòng lương") +
                o("far fa-clock", "Làm thêm giờ", tr(t.ot) + " tr", n0(t.gioOT) + " giờ × " + n0(st.kh.DonGiaOT) + "đ") +
                o("fas fa-briefcase", "Thưởng dự án dự kiến", tr(t.tdA) + " tr", st.kh.ThuongDA.length + " dự án") +
                (d.SoCapDuoi ? o("fas fa-users-cog", "Công quản lý", tr(t.ql) + " tr", (+d.TyLeCongQL || 0) + "% × " + tr(t.cd) + " tr thưởng cấp dưới") : "") +
                o("fas fa-bullseye", "KPI & mục tiêu", st.kh.KPI.length + " chỉ tiêu", "") +
                o("fas fa-coins", "Tổng thu nhập kế hoạch " + d.Nam, tr(t.tong) + " tr", tr(t.tong / 12) + " tr/tháng bình quân", "nhan") + "</div>");
        }
        function o(f, v, i, ten) { return sua() ? "<input type='text' class='tcn-o" + (ten ? " ten" : "") + "' inputmode='" + (ten ? "text" : "numeric") + "' data-f='" + f + "'" + (i != null ? " data-i='" + i + "'" : "") + " value='" + (ten ? E(v || "") : n0(v)) + "'>" : (ten ? E(v || "") : n0(v)); }
        function veThan() {
            var d = st.d, k = st.kh, L = luong12(), daMap = {};
            (d.DuAn || []).forEach(function (a) { daMap[String(a.DuAnId).toLowerCase()] = a; });
            var dongL = function (ten, a, lop) { return "<tr class='" + (lop || "") + "'><td class='t'>" + ten + "</td>" + a.map(function (v) { return "<td>" + tr(v) + "</td>"; }).join("") + "<td><b>" + tr(sum(a)) + "</b></td></tr>"; };
            var htmlL = L ? "<div class='tkh-cuon'><table class='tkh-bang'><thead><tr><th>Khoản (triệu)</th>" + THG.map(function (m) { return "<th>T" + (m < 10 ? "0" : "") + m + "</th>"; }).join("") + "<th>Cả năm</th></tr></thead><tbody>" +
                dongL("Lương / tiền công", L.Luong) + dongL("Ăn trưa", L.Com) + dongL("Xăng xe", L.Xang) + dongL("Chuyên cần & khác", L.CC) + dongL("Thu nhập lương & phụ cấp", L.TN, "tong") +
                dongL("<span class='mo'>BH công ty đóng (không tính vào thu nhập)</span>", L.BH) + "</tbody></table></div>" : "<div class='tkh-trong'>Không có dòng lương trong Kế hoạch chi phí năm.</div>";
            var gioT = sum(k.OT.map(function (x) { return x.Gio; }));
            var htmlOT = "<div class='tkh-cuon'><table class='tkh-bang'><thead><tr><th>Tháng</th>" + THG.map(function (m) { return "<th>T" + (m < 10 ? "0" : "") + m + "</th>"; }).join("") + "<th>Cả năm</th></tr></thead><tbody>" +
                "<tr><td class='t'>Giờ làm thêm</td>" + k.OT.map(function (x, i) { return "<td>" + (sua() ? "<input type='text' class='tcn-o' style='min-width:56px' inputmode='decimal' data-ot='" + i + "' value='" + (x.Gio || "") + "'>" : (x.Gio || 0)) + "</td>"; }).join("") + "<td><b>" + n0(gioT) + "</b></td></tr>" +
                "<tr class='tong'><td class='t'>Thành tiền (triệu)</td>" + k.OT.map(function (x) { return "<td>" + tr(x.Gio * (+k.DonGiaOT || 0)) + "</td>"; }).join("") + "<td><b>" + tr(gioT * (+k.DonGiaOT || 0)) + "</b></td></tr></tbody></table></div>" +
                "<p class='mo' style='margin:6px 0 0'>Đơn giá 1 giờ làm thêm: " + (sua() ? "<input type='text' class='tcn-o' style='width:140px;display:inline-block' inputmode='numeric' data-k='dongia' value='" + n0(k.DonGiaOT) + "'>" : "<b>" + n0(k.DonGiaOT) + "</b>") +
                " đ (gợi ý = lương ÷ " + (+((d.CauHinh || {}).SoNgay) || 22) + " ngày ÷ 8 giờ × 150 %). Giờ làm thêm thật đăng ký ở <a href='/ChamCongNhanVien/DangKyOT'>Đăng ký làm thêm ngoài giờ</a>.</p>";
            var tdA = sum(k.ThuongDA.map(function (x) { return x.DuKien; }));
            var htmlDA = k.ThuongDA.length ? "<div class='tkh-cuon' style='max-height:420px'><table class='tkh-bang'><thead><tr><th>STT</th><th style='min-width:200px'>Dự án</th><th>Vai trò</th><th>Giá trị HĐ (tr)</th><th>Phần năm</th><th>Tỷ lệ trích quỹ</th><th>Số người</th><th>Gợi ý (tr)</th><th>Dự kiến (đ)</th><th>Ghi chú</th>" + (sua() ? "<th></th>" : "") + "</tr></thead><tbody>" +
                k.ThuongDA.map(function (x, i) {
                    var a = x.DuAnId ? daMap[String(x.DuAnId).toLowerCase()] : null;
                    return "<tr><td class='c'>" + (i + 1) + "</td><td class='t'>" + (a ? "<b>" + E(a.Ma || "") + "</b> " + E(a.Ten) : x.DuAnId ? "<span class='mo'>Dự án không còn trong phân công năm</span>" : o("Ten", x.Ten, i, true)) + "</td>" +
                        "<td class='c'>" + (a ? E(a.VaiTro) : "—") + "</td><td>" + (a ? tr(a.GiaTriHD) : "—") + "</td><td>" + (a ? Math.round((+a.PhanNam || 0) * 100) + "%" : "—") + "</td><td>" + (a ? (+a.TyLe || 0) + "%" : "—") + "</td>" +
                        "<td class='c'>" + (a ? a.SoNguoi : "—") + "</td><td>" + (a ? tr(a.GoiY) : "—") + "</td><td>" + o("DuKien", x.DuKien, i) + "</td><td class='t'>" + o("GhiChu", x.GhiChu, i, true) + "</td>" +
                        (sua() ? "<td class='c'><button type='button' class='btn btn-link p-0' data-k='xoada' data-i='" + i + "' aria-label='Bỏ khỏi kế hoạch'><i class='far fa-trash-alt' aria-hidden='true'></i></button></td>" : "") + "</tr>";
                }).join("") + "<tr class='tong'><td></td><td class='t' colspan='7'>Tổng thưởng dự án dự kiến</td><td><b>" + n0(tdA) + "</b></td><td></td>" + (sua() ? "<td></td>" : "") + "</tr></tbody></table></div>"
                : "<div class='tkh-trong'>Chưa tham gia dự án nào trong năm " + d.Nam + ".</div>";
            var htmlCD = d.SoCapDuoi ? "<div class='tkh-the' style='margin-top:10px'><h3><i class='fas fa-users-cog' aria-hidden='true'></i>Công quản lý <small class='mo'>(" + (+d.TyLeCongQL || 0) + "% thưởng dự án dự kiến của cấp dưới đã lập kế hoạch — tỷ lệ ở Cấu hình thưởng động)</small></h3>" +
                ((d.CapDuoi || []).length ? "<div class='tkh-cuon' style='max-height:300px'><table class='tkh-bang'><thead><tr><th>Người</th><th>Trạng thái</th><th>Thưởng dự kiến (tr)</th><th>Công quản lý (tr)</th></tr></thead><tbody>" +
                    d.CapDuoi.map(function (x) { return "<tr><td class='t'><a href='?nam=" + d.Nam + "&tk=" + x.TkId + "'>" + E(x.HoTen) + "</a></td><td class='c'>" + (TT[x.TrangThai] || TT[""])[0] + "</td><td>" + tr(x.ThuongDA) + "</td><td>" + tr(x.ThuongDA * (+d.TyLeCongQL || 0) / 100) + "</td></tr>"; }).join("") +
                    "</tbody></table></div>" : "<div class='tkh-trong'>" + d.SoCapDuoi + " người cấp dưới chưa lập kế hoạch cá nhân.</div>") + "</div>" : "";
            var htmlKPI = "<table class='tkh-bang'><thead><tr><th>Chỉ tiêu</th><th>Mục tiêu</th><th>Trọng số (%)</th>" + (sua() ? "<th></th>" : "") + "</tr></thead><tbody>" +
                (k.KPI.length ? k.KPI.map(function (x, i) { return "<tr><td class='t'>" + (sua() ? "<input type='text' class='tcn-o ten' data-kf='Ten' data-i='" + i + "' value='" + E(x.Ten) + "'>" : E(x.Ten)) + "</td><td class='t'>" + (sua() ? "<input type='text' class='tcn-o ten' style='min-width:110px' data-kf='MucTieu' data-i='" + i + "' value='" + E(x.MucTieu) + "'>" : E(x.MucTieu)) + "</td><td>" + (sua() ? "<input type='text' class='tcn-o' style='min-width:60px' inputmode='numeric' data-kf='TrongSo' data-i='" + i + "' value='" + (x.TrongSo || "") + "'>" : (x.TrongSo || "")) + "</td>" + (sua() ? "<td class='c'><button type='button' class='btn btn-link p-0' data-k='xoakpi' data-i='" + i + "' aria-label='Bỏ chỉ tiêu'><i class='far fa-trash-alt' aria-hidden='true'></i></button></td>" : "") + "</tr>"; }).join("")
                    : "<tr><td colspan='4' class='c mo' style='padding:14px'>Chưa có chỉ tiêu.</td></tr>") + "</tbody></table>" +
                (sua() ? "<div class='tkh-nut' style='margin-top:8px'><button type='button' class='btn btn-light border' data-k='themkpi'><i class='fas fa-plus' aria-hidden='true'></i>Thêm chỉ tiêu</button></div>" : "") +
                "<label style='display:block;margin-top:10px;font-weight:600;font-size:13px'>Ghi chú" + (sua() ? "<textarea data-k='ghichu' maxlength='1000' style='width:100%;min-height:70px;border:1px solid var(--border-color,#dfe3ea);border-radius:8px;padding:8px;font-weight:400;background:var(--bg-card,#fff);color:inherit'>" + E(k.GhiChu) + "</textarea>" : "<div style='font-weight:400'>" + (E(k.GhiChu) || "<span class='mo'>—</span>") + "</div>") + "</label>";
            $h.find("[data-k='than']").html(
                "<div class='tkh-the'><h3><i class='fas fa-money-check-alt' aria-hidden='true'></i>Lương & phụ cấp 12 tháng <small class='mo'>(theo Kế hoạch chi phí năm — chỉ xem)</small></h3>" + htmlL + "</div>" +
                "<div class='tkh-the' style='margin-top:10px'><h3><i class='far fa-clock' aria-hidden='true'></i>Kế hoạch làm thêm giờ</h3>" + htmlOT + "</div>" +
                "<div class='tkh-the' style='margin-top:10px'><h3><i class='fas fa-briefcase' aria-hidden='true'></i>Thưởng dự án dự kiến <small class='mo'>(gợi ý = giá trị HĐ phần trong năm × tỷ lệ trích quỹ ÷ số người phân công)</small></h3>" + htmlDA +
                (sua() ? "<div class='tkh-nut' style='margin-top:8px'><button type='button' class='btn btn-light border' data-k='themda'><i class='fas fa-plus' aria-hidden='true'></i>Thêm khoản dự kiến khác</button><button type='button' class='btn btn-light border' data-k='goiy'><i class='fas fa-magic' aria-hidden='true'></i>Lấy lại theo gợi ý</button></div>" : "") + "</div>" +
                htmlCD +
                "<div class='tkh-the' style='margin-top:10px'><h3><i class='fas fa-bullseye' aria-hidden='true'></i>KPI & mục tiêu năm " + d.Nam + "</h3>" + htmlKPI + "</div>");
        }
        function doi(veLai) { st.doi = true; veKpi(); if (veLai) veThan(); if (!$h.find(".tkh-loc .tkh-tt.trinh").length) $h.find(".tkh-loc").append("<span class='tkh-tt trinh'>Có thay đổi chưa lưu</span>"); }
        function bo() { return !st.doi || w.confirm("Có thay đổi chưa lưu — bỏ thay đổi?"); }
        function goiLuu() {
            var k = st.kh;
            return { OT: k.OT.filter(function (x) { return +x.Gio > 0; }), DonGiaOT: +k.DonGiaOT || 0,
                     ThuongDA: k.ThuongDA.map(function (x) { return { DuAnId: x.DuAnId || null, Ten: x.DuAnId ? null : (x.Ten || ""), DuKien: Math.max(0, +x.DuKien || 0), GhiChu: x.GhiChu || "" }; }),
                     KPI: k.KPI.filter(function (x) { return $.trim(x.Ten || ""); }), GhiChu: k.GhiChu || "" };
        }
        function ghi(lenh, body, ok) {
            var $b = $h.find(".tkh-chan .btn").prop("disabled", true);
            return goi(lenh, $.extend({ Nam: st.nam, TkId: st.tk }, body || {})).done(function (d) { st.d = d; st.kh = chuan(d); st.doi = false; st.ds = null; veTat(); bao(true, ok); goi("ds", { Nam: st.nam }).done(function (x) { st.ds = x; veTat(); }); })
                .fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
        }
        function hop(tieuDe, nd, chan) {
            $(".tkh-nen").remove();
            var $n = $("<div class='tkh-nen'><div class='tkh-hop' role='dialog' aria-modal='true'><header><h3>" + E(tieuDe) + "</h3><button type='button' class='close' data-dong aria-label='Đóng'>&times;</button></header><div class='nd'>" + nd + "</div>" + (chan ? "<footer>" + chan + "</footer>" : "") + "</div></div>").appendTo("body");
            $n.on("click", function (e) { if (e.target === this || $(e.target).closest("[data-dong]").length) $n.remove(); });
            return $n;
        }
        function lyDo(tieu, cb) {
            var $n = hop(tieu, "<label style='display:block;font-weight:600'>Lý do <textarea data-lydo style='width:100%;min-height:80px;border:1px solid var(--border-color,#dfe3ea);border-radius:8px;padding:8px' maxlength='500'></textarea></label>",
                "<button type='button' class='btn btn-light border' data-dong>Huỷ</button><button type='button' class='btn btn-primary' data-ok>Đồng ý</button>");
            $n.find("[data-lydo]").trigger("focus");
            $n.on("click", "[data-ok]", function () { var v = $.trim($n.find("[data-lydo]").val()); if (!v) { bao(false, "Nhập lý do."); return; } $n.remove(); cb(v); });
        }
        $(document).off("keydown.tcn").on("keydown.tcn", function (e) { if (e.key === "Escape" && $(".tkh-nen").length) { e.stopImmediatePropagation(); $(".tkh-nen").last().remove(); } });

        $h.off(".tcn")
            .on("change.tcn", "[data-k='nam']", function () { if (!bo()) { this.value = st.nam; return; } st.nam = +this.value; st.ds = null; nap(); })
            .on("change.tcn", "[data-k='ng']", function () { if (!bo()) { this.value = st.tk; return; } st.tk = this.value; nap(); })
            .on("change.tcn", "[data-ot]", function () { st.kh.OT[+this.getAttribute("data-ot")].Gio = Math.max(0, Math.min(200, +String(this.value).replace(",", ".") || 0)); doi(true); })
            .on("change.tcn", "[data-k='dongia']", function () { st.kh.DonGiaOT = Math.max(0, so(this.value)); doi(true); })
            .on("change.tcn", "[data-f]", function () { var x = st.kh.ThuongDA[+this.getAttribute("data-i")], f = this.getAttribute("data-f"); x[f] = f === "DuKien" ? Math.max(0, so(this.value)) : $.trim(this.value); doi(f === "DuKien"); })
            .on("change.tcn", "[data-kf]", function () { var x = st.kh.KPI[+this.getAttribute("data-i")], f = this.getAttribute("data-kf"); x[f] = f === "TrongSo" ? Math.max(0, Math.min(100, so(this.value))) : $.trim(this.value); doi(false); })
            .on("change.tcn", "[data-k='ghichu']", function () { st.kh.GhiChu = $.trim(this.value); doi(false); })
            .on("click.tcn", "[data-k='themkpi']", function () { st.kh.KPI.push({ Ten: "", MucTieu: "", TrongSo: null }); doi(true); $h.find("[data-kf='Ten']").last().trigger("focus"); })
            .on("click.tcn", "[data-k='xoakpi']", function () { st.kh.KPI.splice(+this.getAttribute("data-i"), 1); doi(true); })
            .on("click.tcn", "[data-k='themda']", function () { st.kh.ThuongDA.push({ DuAnId: null, Ten: "", DuKien: 0, GhiChu: "" }); doi(true); })
            .on("click.tcn", "[data-k='xoada']", function () { st.kh.ThuongDA.splice(+this.getAttribute("data-i"), 1); doi(true); })
            .on("click.tcn", "[data-k='goiy']", function () {
                var m = {}; (st.d.DuAn || []).forEach(function (a) { m[String(a.DuAnId).toLowerCase()] = a; });
                st.kh.ThuongDA = st.kh.ThuongDA.filter(function (x) { return !x.DuAnId || m[String(x.DuAnId).toLowerCase()]; });
                st.kh.ThuongDA.forEach(function (x) { var a = x.DuAnId && m[String(x.DuAnId).toLowerCase()]; if (a) x.DuKien = +a.GoiY || 0; });
                (st.d.DuAn || []).forEach(function (a) { if (!st.kh.ThuongDA.some(function (x) { return x.DuAnId && String(x.DuAnId).toLowerCase() === String(a.DuAnId).toLowerCase(); })) st.kh.ThuongDA.push({ DuAnId: a.DuAnId, DuKien: +a.GoiY || 0, GhiChu: "" }); });
                doi(true); bao(true, "Đã lấy lại số dự kiến theo gợi ý — kiểm tra rồi bấm Lưu.");
            })
            .on("click.tcn", "[data-k='luu']", function () { ghi("luu", { KeHoach: goiLuu() }, "Đã lưu nháp kế hoạch cá nhân."); })
            .on("click.tcn", "[data-k='trinh']", function () {
                var k = goiLuu(); if (!k.KPI.length && !w.confirm("Chưa có chỉ tiêu KPI — vẫn trình duyệt?")) return;
                goi("luu", { Nam: st.nam, TkId: st.tk, KeHoach: k }).done(function () { ghi("trinh", {}, "Đã trình kế hoạch cho " + st.d.NguoiDuyetDuKien + "."); }).fail(function (m) { bao(false, m); });
            })
            .on("click.tcn", "[data-k='duyet']", function () { if (w.confirm("Duyệt kế hoạch cá nhân của " + st.d.HoTen + "?")) ghi("duyet", {}, "Đã duyệt."); })
            .on("click.tcn", "[data-k='tralai']", function () { lyDo("Trả lại kế hoạch của " + st.d.HoTen, function (v) { ghi("tralai", { LyDo: v }, "Đã trả lại."); }); })
            .on("click.tcn", "[data-k='mokhoa']", function () { lyDo("Mở khoá kế hoạch đã duyệt", function (v) { ghi("mokhoa", { LyDo: v }, "Đã mở khoá — người lập sửa và trình lại."); }); })
            .on("click.tcn", "[data-k='in']", function () { w.print(); })
            .on("click.tcn", "[data-k='ls']", function () {
                goi("ls", { Nam: st.nam, TkId: st.tk }).done(function (r) {
                    var l = (r && r.Ds) || [], ten = { LUU: "Lưu nháp", TRINH: "Trình duyệt", DUYET: "Duyệt", TRALAI: "Trả lại", MOKHOA: "Mở khoá" };
                    hop("Lịch sử kế hoạch cá nhân " + st.nam, l.length ? "<div class='tkh-cuon' style='max-height:60vh'><table class='tkh-bang'><thead><tr><th>Thời gian</th><th>Thao tác</th><th>Người</th><th>Lý do</th></tr></thead><tbody>" +
                        l.map(function (x) { return "<tr><td class='c'>" + E(x.Ngay) + "</td><td class='c'>" + E(ten[x.Lenh] || x.Lenh) + "</td><td class='c'>" + E(x.Nguoi) + "</td><td class='t'>" + E(x.LyDo || "") + "</td></tr>"; }).join("") + "</tbody></table></div>" : "<div class='tkh-trong'>Chưa có lịch sử.</div>");
                }).fail(function (m) { bao(false, m); });
            });
        $(w).off("beforeunload.tcn").on("beforeunload.tcn", function (e) { if (st.doi) { e.preventDefault(); return ""; } });
        nap();
    }
    w.SBTcCaNhan = { ve: ve };
})(window, window.jQuery);
