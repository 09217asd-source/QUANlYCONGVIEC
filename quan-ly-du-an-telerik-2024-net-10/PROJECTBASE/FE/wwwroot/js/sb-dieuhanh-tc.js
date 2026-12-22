/* 03/12/2026 — ĐIỀU HÀNH TÀI CHÍNH DỰ ÁN (tab «Điều hành» /DashBoardTaiChinh/Index) — SBDieuHanh.mount(host)
   Lãnh đạo theo dõi kịp thời: KPI kỳ (so kỳ trước) · đèn sức khỏe dự án · «Cần quyết ngay» (gửi thông báo người liên quan) ·
   sheet kiểu Excel (như Sổ lương): sửa ô trực tiếp, tự tính lại, nhật ký + phục hồi.
   Dữ liệu: POST /ChiPhiDuAn/LaiLoApi/dh-* → BE api/chiphiduan/dieuhanh-* → sp_DUAN_DieuHanhTaiChinh* (DOCUMENTS/DuAn/dieuhanh_taichinh_03-12.sql)
   Nguồn kế thừa: lương phân bổ theo giờ công · chi trực tiếp/CTV (Drive) · đề nghị thanh toán · tạm ứng · phiếu chi · Server/License ·
   đợt thu hợp đồng (nghiệm thu) · phiếu thu · kế hoạch chi phí (ngân sách) · cấu hình quỹ thưởng. Quyền & mức xem do BE kiểm. */
(function (w, $) {
    "use strict";
    if (!$ || w.SBDieuHanh) return;
    var BE = w.SBDH_BE || "/ChiPhiDuAn/LaiLoApi/";
    var NGUON = {
        NC: { t: "Nhân công (lương phân bổ)", u: "/Luong/SoLuong", m: "#3b6fd8" },
        CTV: { t: "Chi trực tiếp / CTV · ghi nhận thực tế", u: "/ChiPhiDuAn/IndexNew", m: "#e08a1e" },   // 03/12: gồm tự chi, chứng từ thời vụ, ghi nhận thực tế, QLDA 360 (nguồn chung fn_DUAN_ChiPhiThucTe)
        DNTT: { t: "Đề nghị thanh toán", u: "/QuanLyDeNghiThanhToan/Index", m: "#8e44ad" },
        CTP: { t: "Công tác phí (tạm ứng)", u: "/QuanLyTamUng/Index", m: "#16a085" },
        CHI: { t: "Phiếu chi", u: "/QuanLyChi/Index", m: "#c0392b" },
        DK: { t: "Server / License", u: "/ChiPhiDuAn/IndexNew", m: "#7f8c8d" },
        NT: { t: "Nghiệm thu (doanh thu)", u: null, m: "#12b76a" },
        THU: { t: "Thực thu", u: "/QuanLyThu/Index", m: "#0e9384" }
    };
    var LOAI_NHAC = {
        DNTT_CHODUYET: "Đề nghị TT chờ duyệt", TU_CHODUYET: "Tạm ứng chờ duyệt", DNTT_CHUACHI: "Đã duyệt chưa chi", TU_CHUAQT: "Tạm ứng chưa quyết toán",
        DOT_THU: "Đợt thu hợp đồng", VUOT_NS: "Ngân sách", LO: "Lỗ / dự báo lỗ", CHI_CHUA_THU: "Chi chưa thu", DA_HETHAN: "Hạn hợp đồng / dự án", DA_BAOHANH: "Bảo hành"
    };
    var MUC = { DO: "Khẩn", CAM: "Cần xử lý", XANH: "Theo dõi", VANG: "Chú ý" };

    /* ---------- tiện ích ---------- */
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v) { var n = Number(v); return isFinite(n) ? n : 0; }
    function tien(v, rong) { if (v == null || v === "") return rong || ""; var n = Math.round(so(v)); return n.toLocaleString("vi-VN"); }
    function gon(v) { var n = so(v), a = Math.abs(n); if (a >= 1e9) return (n / 1e9).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " tỷ"; if (a >= 1e6) return (n / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " tr"; return Math.round(n).toLocaleString("vi-VN"); }
    function pt(v) { return v == null || v === "" ? "" : so(v).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%"; }
    function iso(d) { if (!d) return ""; var x = d instanceof Date ? d : new Date(d); if (isNaN(x)) return ""; return x.getFullYear() + "-" + ("0" + (x.getMonth() + 1)).slice(-2) + "-" + ("0" + x.getDate()).slice(-2); }
    function ngay(d) { var s = iso(d); return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : ""; }
    function docSo(s) { s = String(s == null ? "" : s).trim(); if (!s) return null; s = s.replace(/\s|đ|₫/g, ""); if (/^-?[\d.]+,\d+$/.test(s)) s = s.replace(/\./g, "").replace(",", "."); else s = s.replace(/[.,](?=\d{3}(\D|$))/g, "").replace(",", "."); var n = Number(s); return isFinite(n) ? n : NaN; }
    function docNgay(s) { s = String(s || "").trim(); if (!s) return null; var m = s.match(/^(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{4})$/); if (m) return m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2); m = s.match(/^(\d{4})-(\d{2})-(\d{2})/); return m ? m[0] : undefined; }
    function bao(ok, m) { var f = ok ? w.showSuccessNotify : w.showErrorNotify; if (typeof f === "function") f(m); else if (!ok) alert(m); }
    function chuCot(i) { var s = ""; i++; while (i > 0) { var r = (i - 1) % 26; s = String.fromCharCode(65 + r) + s; i = Math.floor((i - 1) / 26); } return s; }
    function guid() { return (w.crypto && w.crypto.randomUUID) ? w.crypto.randomUUID() : "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, function (c) { var r = Math.random() * 16 | 0; return (c === "x" ? r : (r & 3 | 8)).toString(16); }); }
    function api(ten, body) {
        return $.ajax({ url: BE + ten, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) { if (r && r.Success) return r.Result; return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : "Mất kết nối máy chủ.").promise(); });
    }

    /* ---------- trạng thái ---------- */
    var S = { $r: null, ky: null, duAnLoc: "", pv: "",   // pv: 11/12 khuya «Xem theo» (TOI · PHONG · "" = như cũ)
        chon: null, sheet: "duan", d: null, ct: null, sua: {}, hoanTac: [], den: "", tim: "", nhacChon: {}, ls: null, seq: 0, seqCt: 0, nhom: "", dongNhom: {} };
    try { S.nhom = w.localStorage.getItem("dhNhomDuAn") || ""; } catch (e) { }

    /* ---------- 04/12/2026: GOM NHÓM sheet «Dự án» (như «Group by» ClickUp / Jira) ----------
       Mỗi cách nhóm trả [thứ tự, tên nhóm]; dòng cùng nhóm liền nhau, hàng nhóm có số dự án + tổng chi kỳ / lũy kế / phải thu, bấm để thu / mở.
       Hàng nhóm không có data-r → sửa ô, chọn ô, phím mũi tên (đều theo data-r ↔ S._dong) không bị lệch. */
    var NHOM_DA = {
        suckhoe: ["Sức khỏe", function (x) { return { DO: [0, "Đỏ · cần xử lý"], VANG: [1, "Vàng · cần theo dõi"], XANH: [2, "Xanh · ổn"] }[x.SucKhoe] || [3, "Chưa đánh giá"]; }],
        chutri: ["Chủ trì", function (x) { var t = String(x.ChuTri || "").trim(); return t ? [0, t] : [1, "Chưa có chủ trì"]; }],
        ngansach: ["Mức dùng ngân sách", function (x) { if (!so(x.NganSach) || x.TyLeNganSach == null) return [3, "Chưa có ngân sách"]; var v = so(x.TyLeNganSach); return v >= 100 ? [0, "Vượt ngân sách"] : v >= 80 ? [1, "Sắp vượt (≥ 80%)"] : [2, "Trong ngân sách"]; }],
        han: ["Hạn kết thúc", function (x) {
            var d = x.ThoiGianKetThuc ? new Date(x.ThoiGianKetThuc) : null; if (!d || isNaN(d)) return [9e6, "Chưa có hạn kết thúc"];
            var nay = new Date(), dauThang = new Date(nay.getFullYear(), nay.getMonth(), 1);
            if (d < dauThang && so(x.TienDo) < 100) return [0, "Đã quá hạn"];
            return [d.getFullYear() * 100 + d.getMonth() + 1, "Tháng " + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear()];
        }]
    };
    function nhomDa(x) { var n = NHOM_DA[S.nhom]; return n ? n[1](x) : null; }
    function xepNhom(l) {
        if (!NHOM_DA[S.nhom]) return l;
        return l.map(function (x, i) { return [nhomDa(x), i, x]; }).sort(function (a, b) { return a[0][0] - b[0][0] || (a[0][0] === b[0][0] && a[0][1] !== b[0][1] ? a[0][1].localeCompare(b[0][1], "vi") : 0) || a[1] - b[1]; }).map(function (z) { return z[2]; });
    }
    function kyMacDinh(k) {
        var h = new Date(), y = h.getFullYear(), m = h.getMonth(), tu, den;
        if (k === "thang") { tu = new Date(y, m, 1); den = h; }
        else if (k === "thangtruoc") { tu = new Date(y, m - 1, 1); den = new Date(y, m, 0); }
        else if (k === "quy") { tu = new Date(y, Math.floor(m / 3) * 3, 1); den = h; }
        else if (k === "namtruoc") { tu = new Date(y - 1, 0, 1); den = new Date(y - 1, 11, 31); }
        else { tu = new Date(y, 0, 1); den = h; k = "nam"; }
        return { k: k, tu: iso(tu), den: iso(den) };
    }
    function luuKy() { try { localStorage.setItem("dh:ky", JSON.stringify(S.ky)); } catch (e) { } }

    /* ---------- khung ---------- */
    function veKhung() {
        S.$r.html(
            "<div class='dh'>" +
            "<div class='dh-dau'>" +
            "<span class='dh-ten'><i class='fas fa-compass'></i>Điều hành tài chính dự án</span>" +
            "<span class='dh-ky' role='group' aria-label='Kỳ'>" +
            [["thang", "Tháng này"], ["thangtruoc", "Tháng trước"], ["quy", "Quý này"], ["nam", "Năm nay"], ["namtruoc", "Năm trước"]].map(function (a) { return "<button type='button' class='dh-chip' data-ky='" + a[0] + "'>" + a[1] + "</button>"; }).join("") +
            "</span>" +
            "<input type='date' class='dh-o dh-ngay' data-dh='tu' aria-label='Từ ngày'><input type='date' class='dh-o dh-ngay' data-dh='den' aria-label='Đến ngày'>" +
            "<select class='dh-o dh-duan' data-dh='duan' aria-label='Dự án'><option value=''>Tất cả dự án</option></select>" +
            "<span class='dh-phai'>" +
            "<button type='button' class='dh-nut' data-dh='tai' title='Tải lại số liệu'><i class='fas fa-sync-alt'></i></button>" +
            "<button type='button' class='dh-nut' data-dh='xuat' title='Xuất sheet đang xem ra Excel (CSV)'><i class='fas fa-file-excel'></i><span>Xuất Excel</span></button>" +
            "</span></div>" +
            // 11/12/2026 khuya — chủ dự án «Tổng quan Tài chính theo vai»: Xem theo Dự án của tôi (Leader) · Phòng (Trưởng phòng) · Toàn công ty;
            // SP chỉ THU HẸP trong phạm vi đang được xem, mức xem tiền / quyền không đổi; chỉ một lựa chọn thì ẩn thanh.
            "<div class='lc-bar dh-xemtheo' data-dh-pv hidden><div class='lc-switch' role='tablist' aria-label='Xem theo'></div></div>" +
            "<div class='dh-kpi'></div>" +
            "<div class='dh-quyet'></div>" +
            "<div class='dh-cocau'></div>" +
            "<div class='dh-sheet'><div class='dh-sheet-dau'></div><div class='dh-cuon'><div class='dh-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp số liệu…</div></div>" +
            "<div class='dh-tabs' role='tablist'></div></div>" +
            "</div>");
        veTabs(); veKy();
    }
    function veKy() {
        S.$r.find("[data-ky]").each(function () { $(this).toggleClass("is-on", this.getAttribute("data-ky") === S.ky.k); });
        S.$r.find("[data-dh=tu]").val(S.ky.tu); S.$r.find("[data-dh=den]").val(S.ky.den);
    }
    var SHEETS = [["duan", "Dự án", "fas fa-table"], ["dotthu", "Thu theo hợp đồng", "fas fa-hand-holding-usd"], ["thang", "Dòng tiền theo tháng", "fas fa-chart-bar"],
        ["congno", "Công nợ", "fas fa-file-invoice"], ["khoan", "Chi tiết khoản", "fas fa-list-ul"], ["nhancong", "Nhân công", "fas fa-user-clock"], ["nhac", "Nhắc việc", "far fa-bell"], ["nhatky", "Nhật ký thay đổi", "fas fa-history"]];
    function veTabs() {
        var d = S.d || {}, n = (d.Nhac || []).length, nDo = (d.Nhac || []).filter(function (x) { return x.MucDo === "DO"; }).length;
        S.$r.find(".dh-tabs").html(SHEETS.map(function (s) {
            var em = s[0] === "nhac" && n ? "<em class='" + (nDo ? "do" : "") + "'>" + n + "</em>" : s[0] === "duan" && d.DuAn ? "<em>" + d.DuAn.length + "</em>" : "";
            return "<button type='button' role='tab' data-sheet='" + s[0] + "' class='" + (S.sheet === s[0] ? "is-on" : "") + "' aria-selected='" + (S.sheet === s[0]) + "'><i class='" + s[2] + "'></i>" + s[1] + em + "</button>";
        }).join("") + "<button type='button' class='dh-phongto' data-dh='phongto' aria-pressed='false' title='Phóng to sheet: đưa sheet lên đầu khung (bấm lại để hiện KPI / nhắc việc)'><i class='fas fa-expand-alt'></i></button>");
    }

    /* ---------- tải ---------- */
    function tai() {
        var my = ++S.seq;
        S.$r.find(".dh-cuon").html("<div class='dh-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp số liệu…</div>");
        return api("dh-tonghop", { TuNgay: S.ky.tu, DenNgay: S.ky.den, DuAnId: S.duAnLoc || null, PhamVi: S.pv || null }).done(function (d) {
            if (my !== S.seq) return;
            S.d = d || {}; vePhamVi(S.d.XemTheo); S.sua = {}; S.hoanTac = []; S.nhacChon = {};
            (S.d.DuAn || []).forEach(function (x) { x._goc = $.extend({}, x); });
            if (S.duAnLoc) S.chon = S.duAnLoc;
            if (S.chon && !(S.d.DuAn || []).some(function (x) { return la(x.DuAnId, S.chon); })) S.chon = null;
            napDuAn(); veKpi(); veQuyet(); veCoCau(); veTabs(); veSheet();
            if (S.chon) taiChiTiet();
        }).fail(function (m) { if (my === S.seq) S.$r.find(".dh-cuon").html("<div class='dh-cho' style='color:var(--color-danger-text, #b42318)'>" + E(m) + "</div>"); });
    }
    function taiChiTiet() {
        if (!S.chon) { S.ct = null; return; }
        if (S.duAnLoc && la(S.duAnLoc, S.chon) && S.d) { S.ct = S.d; if (["dotthu", "khoan", "nhancong"].indexOf(S.sheet) >= 0) veSheet(); return; }
        var my = ++S.seqCt; S.ct = null;
        if (["dotthu", "khoan", "nhancong"].indexOf(S.sheet) >= 0) veSheet();
        api("dh-tonghop", { TuNgay: S.ky.tu, DenNgay: S.ky.den, DuAnId: S.chon }).done(function (d) {
            if (my !== S.seqCt) return; S.ct = d || {};
            if (["dotthu", "khoan", "nhancong"].indexOf(S.sheet) >= 0) veSheet();
        }).fail(function (m) { bao(false, m); });
    }
    function vePhamVi(p) {
        var $b = S.$r.find("[data-dh-pv]");
        if (!p) { $b.prop("hidden", true); return; }
        var ds = [];
        if (p.CoToi) ds.push(["TOI", "fa-user-tie", "Dự án của tôi"]);
        if (p.CoPhong) ds.push(["PHONG", "fa-users", "Phòng"]);
        ds.push(["", p.CoCongTy ? "fa-building" : "fa-folder-open", p.CoCongTy ? "Toàn công ty" : "Dự án tham gia"]);
        var dang = p.Dang === "TOI" || p.Dang === "PHONG" ? p.Dang : "";
        S.pv = dang;
        $b.prop("hidden", ds.length < 2).find(".lc-switch").html(ds.map(function (x) {
            return "<button type='button' role='tab' data-dh-pvx='" + x[0] + "' aria-selected='" + (x[0] === dang) + "'><i class='fas " + x[1] + "' aria-hidden='true'></i> " + x[2] + "</button>";
        }).join(""));
    }
    function la(a, b) { return !!a && !!b && String(a).toLowerCase() === String(b).toLowerCase(); }
    function napDuAn() {
        var $s = S.$r.find("[data-dh=duan]"), cu = S.duAnLoc;
        if (!S.duAnLoc) S._dsDuAn = (S.d.DuAn || []).map(function (x) { return { id: x.DuAnId, ten: (x.MaDuAn ? x.MaDuAn + " — " : "") + (x.TenDuAn || "") }; }).sort(function (a, b) { return a.ten.localeCompare(b.ten, "vi"); });
        $s.html("<option value=''>Tất cả dự án</option>" + (S._dsDuAn || []).map(function (x) { return "<option value='" + E(x.id) + "'>" + E(x.ten) + "</option>"; }).join("")).val(cu || "");
    }
    function duAnChon() { var l = (S.d && S.d.DuAn) || []; for (var i = 0; i < l.length; i++) if (la(l[i].DuAnId, S.chon)) return l[i]; return null; }

    /* ---------- tự tính lại 1 dòng dự án (giống SP) ---------- */
    function tinhLai(x) {
        var muc = so((S.d.Tong || {}).MucXem);
        var td = so(x.TienDo);
        x.DuBaoChiPhi = td >= 5 && td <= 100 ? Math.round(so(x.ChiPhiLK) * 100 / td) : null;
        x.DuBaoLoiNhuan = muc >= 2 && x.DuBaoChiPhi != null && so(x.GiaTriHD) > 0 ? so(x.GiaTriHD) - x.DuBaoChiPhi : null;
        var ln = so(x.DoanhThuLK) - so(x.ChiPhiLK);
        x.QuyThuong = muc >= 2 ? Math.round(ln > 0 ? ln * so(x.TyLeThuong) / 100 : 0) : null;
        var hn = iso(new Date()), qh = x.ThoiGianKetThuc && iso(x.ThoiGianKetThuc) < hn && td < 100 && so(x.ChiPhiKy) > 0;
        var lo = muc >= 2 && so(x.DoanhThuLK) > 0 && so(x.LoiNhuanLK) < 0, ns = x.TyLeNganSach == null ? null : so(x.TyLeNganSach);
        x.SucKhoe = lo || (ns != null && ns >= 100) || (x.DuBaoLoiNhuan != null && x.DuBaoLoiNhuan < 0) || so(x.SoDotQuaHan) > 0 ? "DO"
            : (ns != null && ns >= 80) || (so(x.ChiPhiLK) > 0 && so(x.DoanhThuLK) === 0) || so(x.ChoDuyet) > 0 || qh ? "VANG" : "XANH";
        var l = [];
        if (lo) l.push("Đang lỗ");
        if (ns != null && ns >= 100) l.push("Vượt ngân sách (" + Math.round(ns) + "%)"); else if (ns != null && ns >= 80) l.push("Đã dùng " + Math.round(ns) + "% ngân sách");
        if (x.DuBaoLoiNhuan != null && x.DuBaoLoiNhuan < 0) l.push("Dự báo lỗ khi hoàn thành");
        if (so(x.SoDotQuaHan) > 0) l.push(x.SoDotQuaHan + " đợt thu quá hạn");
        if (so(x.ChiPhiLK) > 0 && so(x.DoanhThuLK) === 0) l.push("Có chi, chưa có doanh thu");
        if (so(x.ChoDuyet) > 0) l.push(x.SoPhieuChoDuyet + " phiếu chờ duyệt");
        if (qh) l.push("Quá hạn kết thúc");
        x.LyDo = l.join(" · ");
    }

    /* ---------- KPI ---------- */
    function veKpi() {
        var t = (S.d && S.d.Tong) || {}, muc = so(t.MucXem);
        if (muc < 1) { S.$r.find(".dh-kpi").html("<div class='dh-the is-canh'><small><i class='fas fa-lock'></i>Quyền xem</small><b>Chưa có quyền xem số liệu tiền</b><em>Cần quyền «Quản lý chi phí dự án»</em></div>"); return; }
        var cp = so(t.ChiPhiKy), cpt = so(t.ChiPhiKyTruoc), tang = cpt ? Math.round((cp - cpt) * 1000 / cpt) / 10 : null;
        var dt = so(t.DoanhThuKy), dtt = so(t.DoanhThuKyTruoc), tdt = dtt ? Math.round((dt - dtt) * 1000 / dtt) / 10 : null;
        var ns = so(t.NganSach), nsd = ns ? Math.round(so(t.ChiPhiLK) * 1000 / ns) / 10 : null;
        function the(i, nhan, gt, phu, lop, thanh, tt) { return "<div class='dh-the " + (lop || "") + "'" + (tt ? " title='" + E(tt) + "'" : "") + "><small><i class='" + i + "'></i>" + nhan + "</small><b>" + gt + "</b>" + (phu ? "<em class='" + (phu.lop || "") + "'>" + phu.t + "</em>" : "") + (thanh != null ? "<div class='dh-thanh'><u class='" + (thanh >= 100 ? "do" : thanh >= 80 ? "cam" : "") + "' style='width:" + Math.min(100, thanh) + "%'></u></div>" : "") + "</div>"; }
        var h = the("fas fa-file-invoice-dollar", "Doanh thu kỳ", gon(dt), { t: tdt == null ? "Kỳ trước " + gon(dtt) : (tdt >= 0 ? "▲ " : "▼ ") + Math.abs(tdt) + "% so kỳ trước", lop: tdt == null ? "" : tdt >= 0 ? "xuong" : "len" }, dt === 0 ? "is-canh" : "", null, "Nghiệm thu đợt thanh toán; chưa có nghiệm thu thì lấy thực thu")
            + the("fas fa-wallet", "Thực thu kỳ", gon(t.ThucThuKy), { t: "Phải thu lũy kế " + gon(t.PhaiThu) })
            + the("fas fa-coins", "Chi phí kỳ", gon(cp), { t: tang == null ? "Kỳ trước " + gon(cpt) : (tang >= 0 ? "▲ " : "▼ ") + Math.abs(tang) + "% so kỳ trước", lop: tang == null ? "" : tang > 0 ? "len" : "xuong" }, "", null,
                "Nhân công " + tien(t.NhanCongKy) + " · CTV/trực tiếp " + tien(t.CTVKy) + " · Đề nghị TT " + tien(t.DeNghiTTKy) + " · Công tác phí " + tien(t.CongTacPhiKy) + " · Phiếu chi " + tien(t.PhieuChiKy) + " · Server/License " + tien(t.DinhKyKy));
        if (muc >= 2) h += the("fas fa-balance-scale", "Lợi nhuận kỳ", gon(t.LoiNhuanKy), { t: t.BienLoiNhuanKy != null ? "Biên " + pt(t.BienLoiNhuanKy) : "Chưa có doanh thu" }, so(t.LoiNhuanKy) < 0 ? "is-am" : "is-duong");
        h += the("fas fa-chart-pie", "Ngân sách đã dùng", nsd == null ? "—" : pt(nsd), { t: gon(t.ChiPhiLK) + " / " + gon(ns) }, nsd >= 100 ? "is-canh" : "", nsd, "Chi phí lũy kế so tổng kế hoạch chi phí đã duyệt")
            + the("fas fa-hourglass-half", "Chờ duyệt", gon(t.ChoDuyet), { t: so(t.SoPhieuChoDuyet) + " phiếu đề nghị / tạm ứng" }, so(t.SoPhieuChoDuyet) ? "is-canh" : "");
        if (muc >= 2) h += the("fas fa-gift", "Quỹ thưởng ước tính", gon(t.QuyThuong), { t: "Kế hoạch " + gon(t.ThuongKeHoach) + " · mặc định " + pt(t.TyLeThuongMacDinh) }, "", null, "LN lũy kế > 0 × tỷ lệ trích (như thưởng cuối năm)")
            + the("fas fa-user-clock", "Nhân công / giờ", t.ChiPhiMoiGio ? tien(t.ChiPhiMoiGio) + "đ" : "—", { t: tien(t.SoGioKy) + " giờ công trong kỳ" });
        h += "<div class='dh-the'><small><i class='fas fa-heartbeat'></i>Sức khỏe " + so(t.SoDuAn) + " dự án</small><div class='dh-den'>" +
            [["DO", "Đỏ", t.SoDo], ["VANG", "Vàng", t.SoVang], ["XANH", "Xanh", t.SoXanh]].map(function (a) { return "<button type='button' data-den='" + a[0] + "' class='" + (S.den === a[0] ? "is-on" : "") + "' title='Lọc dự án " + a[1].toLowerCase() + "'><span class='dh-cham " + a[0] + "'></span>" + so(a[2]) + "</button>"; }).join("") + "</div><em>Bấm để lọc sheet Dự án</em></div>";
        S.$r.find(".dh-kpi").html(h);
    }

    /* ---------- Định phí – biến phí (mẫu 10, 03/12/2026) ----------
       Định phí = nhân công (lương chính thức) + chi định kỳ; biến phí = CTV/trực tiếp + đề nghị thanh toán + công tác phí + phiếu chi.
       Gộp theo quý (kỳ > 3 tháng) hoặc theo tháng; lợi nhuận ròng = doanh thu nghiệm thu − (định phí + biến phí). */
    function veCoCau() {
        var $c = S.$r.find(".dh-cocau"), t = (S.d && S.d.Tong) || {}, l = (S.d && S.d.Thang) || [];
        if (so(t.MucXem) < 1 || !l.length) { $c.empty(); return; }
        var theoQuy = l.length > 3, g = {}, thu = [];
        l.forEach(function (x) {
            var k = theoQuy ? x.Nam + "-Q" + Math.ceil(so(x.Thang) / 3) : x.Nam + "-" + ("0" + x.Thang).slice(-2);
            if (!g[k]) { g[k] = { nhan: theoQuy ? "Q" + Math.ceil(so(x.Thang) / 3) + "/" + String(x.Nam).slice(2) : "T" + x.Thang + "/" + String(x.Nam).slice(2), dinh: 0, bien: 0, dt: 0 }; thu.push(k); }
            g[k].dinh += so(x.NhanCong) + so(x.DinhKy); g[k].bien += so(x.CTV) + so(x.DeNghiTT) + so(x.CongTacPhi) + so(x.PhieuChi); g[k].dt += so(x.NghiemThu);
        });
        var ds = thu.map(function (k) { return g[k]; }), T = ds.reduce(function (a, x) { a.dinh += x.dinh; a.bien += x.bien; a.dt += x.dt; return a; }, { dinh: 0, bien: 0, dt: 0 });
        var max = Math.max.apply(null, [1].concat(ds.map(function (x) { return Math.max(x.dinh + x.bien, x.dt); }))), tong = T.dinh + T.bien, ln = T.dt - tong;
        var pctDinh = tong ? Math.round(T.dinh * 100 / tong) : 0;
        $c.html("<div class='dh-cc'><div class='dh-cc-trai'><b class='dh-cc-ten'><i class='fas fa-layer-group'></i>Định phí – biến phí</b>" +
            "<div class='dh-cc-so'><div><small>Định phí</small><b>" + gon(T.dinh) + "</b><em>" + pctDinh + "% chi phí · nhân công + định kỳ</em></div>" +
            "<div><small>Biến phí</small><b>" + gon(T.bien) + "</b><em>" + (100 - pctDinh) + "% · CTV, đề nghị TT, công tác phí, phiếu chi</em></div>" +
            (so(t.MucXem) >= 2 ? "<div><small>Lợi nhuận ròng</small><b class='" + (ln < 0 ? "is-am" : "") + "'>" + gon(ln) + "</b><em>doanh thu nghiệm thu " + gon(T.dt) + "</em></div>" : "") + "</div></div>" +
            "<div class='dh-cc-bieu'><div class='dh-cc-chu'><span><i class='c-dinh'></i>Định phí</span><span><i class='c-bien'></i>Biến phí</span><span><i class='c-dt'></i>Doanh thu</span></div><div class='dh-cc-cot'>" +
            ds.map(function (x) {
                return "<div title='" + E(x.nhan + " · định phí " + tien(x.dinh) + " · biến phí " + tien(x.bien) + " · doanh thu " + tien(x.dt)) + "'><div class='dh-cc-ong'><span class='dh-cc-chong'><i class='c-bien' style='height:" + (x.bien / max * 100).toFixed(1) + "%'></i><i class='c-dinh' style='height:" + (x.dinh / max * 100).toFixed(1) + "%'></i></span>" +
                    "<span class='dh-cc-dt'><i class='c-dt' style='height:" + Math.max(x.dt ? 2 : 0, x.dt / max * 100).toFixed(1) + "%'></i></span></div><small>" + x.nhan + "</small></div>";
            }).join("") + "</div></div></div>");
    }

    /* ---------- Cần quyết ngay ---------- */
    function veQuyet() {
        var l = ((S.d && S.d.Nhac) || []).filter(function (x) { return x.MucDo === "DO"; });
        var $q = S.$r.find(".dh-quyet");
        if (!l.length) { $q.html("<h4 style='color:var(--color-success-text, #027a48)'><i class='fas fa-check-circle'></i>Không có việc khẩn cần quyết</h4>"); return; }
        $q.html("<h4><i class='fas fa-bolt'></i>Cần quyết ngay (" + l.length + ")<button type='button' class='dh-nut' data-sheet='nhac'>Xem tất cả nhắc việc</button></h4><ul>" +
            l.slice(0, 8).map(function (x, i) {
                var k = (S.d.Nhac || []).indexOf(x);
                return "<li><span class='dhx-the " + x.MucDo + "'>" + E(LOAI_NHAC[x.Loai] || x.Loai) + "</span><span class='dh-nd'><b>" + E((x.MaDuAn ? x.MaDuAn + " · " : "") + x.TieuDe) + "</b><small>" + E(x.NoiDung || "") + "</small></span>" +
                    (x.SoTien != null ? "<span class='dh-tien'>" + gon(x.SoTien) + "</span>" : "") +
                    "<button type='button' class='dh-nut' data-gui='" + k + "' title='Gửi thông báo: " + E(x.NguoiNhan || "ceo") + "'" + (x.DaGuiHomNay ? " disabled" : "") + "><i class='far fa-paper-plane'></i></button>" +
                    (x.Url ? "<a class='dh-nut' href='" + E(x.Url) + "' title='Mở màn xử lý' target='_blank' rel='noopener'><i class='fas fa-external-link-alt'></i></a>" : "") + "</li>";
            }).join("") + "</ul>");
    }

    /* ---------- bảng kiểu Excel ---------- */
    function bang(cot, dong, tong, tuyChon) {
        tuyChon = tuyChon || {};
        var h = "<table class='dhx'" + (tuyChon.id ? " data-bang='" + tuyChon.id + "'" : "") + "><thead><tr><th class='dhx-so'></th>" + cot.map(function (c, i) { return "<th" + (c.ghim ? " class='dhx-ten'" : "") + ">" + chuCot(i) + "</th>"; }).join("") + "</tr>" +
            "<tr class='dhx-dau'><th class='dhx-so'>#</th>" + cot.map(function (c) { return "<th" + (c.ghim ? " class='dhx-ten'" : "") + (c.w ? " style='min-width:" + c.w + "px'" : "") + (c.g ? " title='" + E(c.g) + "'" : "") + ">" + c.t + (c.sua ? " <i class='fas fa-pen' style='font-size:9px;opacity:.5'></i>" : "") + "</th>"; }).join("") + "</tr></thead><tbody>";
        var nhomTruoc = null, demNhom = {};
        if (tuyChon.nhom) dong.forEach(function (x) { var g = tuyChon.nhom(x)[1], d = demNhom[g] = demNhom[g] || { n: 0, chi: 0, lk: 0, thu: 0 }; d.n++; d.chi += so(x.ChiPhiKy); d.lk += so(x.ChiPhiLK); d.thu += so(x.PhaiThu); });
        dong.forEach(function (x, r) {
            var gNhom = tuyChon.nhom ? tuyChon.nhom(x)[1] : null, an = gNhom != null && !!S.dongNhom[gNhom];
            if (gNhom != null && gNhom !== nhomTruoc) {
                nhomTruoc = gNhom; var dn = demNhom[gNhom];
                h += "<tr class='dhx-nhom' data-nhomk='" + E(gNhom) + "' tabindex='0' aria-expanded='" + !an + "' title='Bấm để thu gọn / mở nhóm'><td class='dhx-so'><i class='fas fa-chevron-down' aria-hidden='true'></i></td><td colspan='" + cot.length + "'><b>" + E(gNhom) + "</b><span>" + dn.n + " dự án · chi kỳ " + gon(dn.chi) + " · lũy kế " + gon(dn.lk) + (dn.thu ? " · phải thu " + gon(dn.thu) : "") + "</span></td></tr>";
            }
            h += "<tr data-r='" + r + "'" + (tuyChon.chon && tuyChon.chon(x) ? " class='is-chon" + (an ? " dhx-an" : "") + "'" : an ? " class='dhx-an'" : "") + "><td class='dhx-so'>" + (r + 1) + "</td>";
            cot.forEach(function (c, ci) {
                var v = c.lay ? c.lay(x) : x[c.k], lop = [];
                if (c.kieu === "tien" || c.kieu === "so" || c.kieu === "pt") lop.push("n");
                if (c.cong) lop.push("cong"); if (c.sua && (!c.duocSua || c.duocSua(x))) lop.push("sua"); if (c.ghim) lop.push("dhx-ten"); if (c.lop) lop.push(typeof c.lop === "function" ? c.lop(x, v) : c.lop);
                if (c.sua && tuyChon.daSua && tuyChon.daSua(x, c)) lop.push("da-sua");
                var nd = c.ve ? c.ve(x, v) : c.kieu === "tien" ? tien(v) : c.kieu === "pt" ? pt(v) : c.kieu === "ngay" ? ngay(v) : E(v);
                h += "<td data-c='" + ci + "' class='" + lop.join(" ") + "'" + (c.k && c.sua ? " data-k='" + c.k + "'" : "") + ">" + nd + "</td>";
            });
            h += "</tr>";
        });
        if (tong) h += "<tr class='dhx-tong'><td class='dhx-so'>Σ</td>" + cot.map(function (c) { var v = tong[c.k]; return "<td class='" + (c.kieu === "tien" || c.kieu === "so" || c.kieu === "pt" ? "n" : "") + (c.ghim ? " dhx-ten" : "") + "'>" + (v == null ? "" : c.kieu === "tien" ? tien(v) : c.kieu === "pt" ? pt(v) : E(v)) + "</td>"; }).join("") + "</tr>";
        return h + "</tbody></table>";
    }
    function cong(l, ks) { var t = {}; ks.forEach(function (k) { t[k] = l.reduce(function (a, x) { return a + so(x[k]); }, 0); }); return t; }
    function lopSo(x, v) { return v == null || v === "" ? "mo" : so(v) < 0 ? "am" : ""; }
    function dauSheet(tieuDe, goiY, phai) {
        S.$r.find(".dh-sheet-dau").html("<span class='dh-tieude'>" + tieuDe + "</span>" + (goiY ? "<span class='dh-goiy'>" + goiY + "</span>" : "") + "<span class='dh-phai'>" + (phai || "") + "</span>");
    }
    function nutLuu() {
        var n = Object.keys(S.sua).length;
        return (n ? "<span class='dh-sua-dem'>" + n + " ô chưa lưu</span>" : "") +
            "<button type='button' class='dh-nut' data-dh='hoantac' title='Hoàn tác ô vừa sửa (Ctrl+Z)'" + (S.hoanTac.length ? "" : " disabled") + "><i class='fas fa-undo'></i></button>" +
            "<button type='button' class='dh-nut is-xanh' data-dh='luu' title='Lưu các ô đã sửa (Ctrl+S) — có nhật ký, phục hồi được'" + (n ? "" : " disabled") + "><i class='fas fa-save'></i><span>Lưu</span></button>";
    }

    /* ---------- các sheet ---------- */
    function veSheet() {
        S.$r.find(".dh-tabs [data-sheet]").each(function () { var on = this.getAttribute("data-sheet") === S.sheet; $(this).toggleClass("is-on", on).attr("aria-selected", on); });
        if (!S.d) return;
        var f = { congno: sheetCongNo, duan: sheetDuAn, dotthu: sheetDotThu, thang: sheetThang, khoan: sheetKhoan, nhancong: sheetNhanCong, nhac: sheetNhac, nhatky: sheetNhatKy }[S.sheet] || sheetDuAn;
        f(); doCao();
    }
    function canChon(ten) {
        var x = duAnChon();
        if (!S.chon) { dauSheet(ten, "Chọn một dự án ở sheet «Dự án» (bấm tên dự án) hoặc ô Dự án phía trên."); S.$r.find(".dh-cuon").html("<div class='dh-cho'><i class='far fa-hand-point-left'></i> Chưa chọn dự án.</div>"); return null; }
        if (!S.ct) { dauSheet(ten + (x ? " · " + E(x.TenDuAn) : ""), ""); S.$r.find(".dh-cuon").html("<div class='dh-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tải chi tiết dự án…</div>"); return null; }
        return x || ((S.ct.DuAn || [])[0]) || {};
    }

    function cotDuAn() {
        var muc = so(S.d.Tong.MucXem), c = [
            { t: "Sức khỏe", w: 70, ve: function (x) { return "<span class='dh-cham " + x.SucKhoe + "' title='" + E(x.LyDo || "Ổn") + "'></span>"; } },
            { k: "MaDuAn", t: "Mã dự án", w: 120 },
            { k: "TenDuAn", t: "Tên dự án", w: 240, ghim: true, ve: function (x) { return "<button type='button' class='dhx-lk' data-chon='" + E(x.DuAnId) + "' title='Xem chi tiết dự án này ở các sheet khác'>" + E(x.TenDuAn) + "</button>"; } },
            { k: "ChuTri", t: "Chủ trì", w: 120 },
            { k: "GiaTriHD", t: "Giá trị HĐ", kieu: "tien", sua: true, w: 120, g: "Giá trị hợp đồng (sửa trực tiếp)" },
            { k: "NganSach", t: "Ngân sách (KH chi phí)", kieu: "tien", w: 120, ve: function (x) { return x.KeHoachId ? "<a class='dhx-lk' href='/KeHoachChiPhi/Index' target='_blank' title='Mở kế hoạch chi phí'>" + tien(x.NganSach) + "</a>" : "<span class='mo'>chưa lập</span>"; } },
            { k: "TienDo", t: "Tiến độ %", kieu: "pt", sua: true, w: 80 },
            { k: "ThoiGianKetThuc", t: "Hạn kết thúc", kieu: "ngay", sua: true, w: 100 },
            { k: "DoanhThuKy", t: "Doanh thu kỳ", kieu: "tien", lop: lopSo, w: 110 },
            { k: "ThucThuKy", t: "Thực thu kỳ", kieu: "tien", lop: lopSo, w: 110 }];
        if (muc >= 2) c.push({ k: "NhanCongKy", t: "Nhân công", kieu: "tien", lop: lopSo, w: 110, g: "Lương phân bổ theo giờ công" });
        c.push({ k: "CTVKy", t: "Chi trực tiếp / CTV", kieu: "tien", lop: lopSo, w: 110 }, { k: "DeNghiTTKy", t: "Đề nghị TT", kieu: "tien", lop: lopSo, w: 100 },
            { k: "CongTacPhiKy", t: "Công tác phí", kieu: "tien", lop: lopSo, w: 100 }, { k: "PhieuChiKy", t: "Phiếu chi", kieu: "tien", lop: lopSo, w: 90 },
            { k: "DinhKyKy", t: "Server / License", kieu: "tien", lop: lopSo, w: 90 },
            { k: "ChiPhiKy", t: "Tổng chi kỳ", kieu: "tien", cong: true, w: 120 },
            { k: "TangChiPhi", t: "± kỳ trước", kieu: "pt", cong: true, w: 80, lop: function (x, v) { return v == null ? "mo" : so(v) > 0 ? "am" : "duong"; } });
        if (muc >= 2) c.push({ k: "LoiNhuanKy", t: "Lợi nhuận kỳ", kieu: "tien", cong: true, lop: lopSo, w: 120 }, { k: "BienLoiNhuanKy", t: "Biên LN", kieu: "pt", cong: true, w: 70, lop: lopSo });
        c.push({ k: "ChiPhiLK", t: "Chi phí lũy kế", kieu: "tien", cong: true, w: 120 },
            { k: "TyLeNganSach", t: "% ngân sách", kieu: "pt", cong: true, w: 80, lop: function (x, v) { return v == null ? "mo" : so(v) >= 100 ? "am" : ""; } },
            { k: "DuBaoChiPhi", t: "Dự báo CP khi xong", kieu: "tien", cong: true, w: 120, g: "Chi phí lũy kế ÷ tiến độ (EAC)" });
        if (muc >= 2) c.push({ k: "DuBaoLoiNhuan", t: "Dự báo LN", kieu: "tien", cong: true, lop: lopSo, w: 110, g: "Giá trị HĐ − dự báo chi phí" });
        c.push({ k: "PhaiThu", t: "Phải thu", kieu: "tien", cong: true, w: 110 }, { k: "ChoDuyet", t: "Chờ duyệt", kieu: "tien", w: 100, lop: function (x, v) { return so(v) ? "am" : "mo"; } });
        if (muc >= 2) c.push({ k: "TyLeThuong", t: "Tỷ lệ thưởng %", kieu: "pt", sua: true, w: 80, g: "Tỷ lệ trích quỹ thưởng của dự án (trống = mặc định)", lop: function (x) { return x.TyLeThuongRieng ? "" : "mo"; } },
            { k: "QuyThuong", t: "Quỹ thưởng ước tính", kieu: "tien", cong: true, w: 120, ve: function (x) { return "<button type='button' class='dhx-lk' data-ctduan='" + E(x.DuAnId) + "' title='Mở phân bổ chi thưởng của dự án (Tài chính dự án)'>" + tien(x.QuyThuong) + "</button>"; } });
        c.push({ k: "LyDo", t: "Cảnh báo", lop: "dhx-lydo", w: 260, ve: function (x) { return "<span title='" + E(x.LyDo || "") + "'>" + E(x.LyDo || "") + "</span>"; } });
        return c;
    }
    function locDuAn() {
        var l = (S.d.DuAn || []).slice(), t = S.tim.toLowerCase();
        if (S.den) l = l.filter(function (x) { return x.SucKhoe === S.den; });
        if (t) l = l.filter(function (x) { return sbCo(((x.MaDuAn || "") + " " + (x.TenDuAn || "") + " " + (x.ChuTri || "")), t); });
        return l;
    }
    function sheetDuAn() {
        var l = xepNhom(locDuAn()), cot = cotDuAn();
        dauSheet("Dự án", (S.den ? "Đang lọc <b>" + (S.den === "DO" ? "đỏ" : S.den === "VANG" ? "vàng" : "xanh") + "</b> · " : "") + "Kỳ " + ngay(S.ky.tu) + " → " + ngay(S.ky.den) + " · lũy kế từ " + ngay(S.d.Tong.LuyKeTu) + ". Ô vàng nhạt sửa được (bấm đúp hoặc gõ), cột xanh nhạt tự tính.",
            "<label class='dh-nhomchon' title='Gom các dự án thành nhóm'><span>Nhóm theo</span><select class='dh-o' data-dh='nhom' aria-label='Nhóm dự án theo'><option value=''>Không nhóm</option>" +
            Object.keys(NHOM_DA).map(function (k) { return "<option value='" + k + "'" + (k === S.nhom ? " selected" : "") + ">" + NHOM_DA[k][0] + "</option>"; }).join("") + "</select></label>" +
            "<input type='search' class='dh-o' data-dh='tim' placeholder='Tìm dự án…' value='" + E(S.tim) + "' style='width:180px'>" + nutLuu());
        var t = cong(l, ["GiaTriHD", "NganSach", "DoanhThuKy", "ThucThuKy", "NhanCongKy", "CTVKy", "DeNghiTTKy", "CongTacPhiKy", "PhieuChiKy", "DinhKyKy", "ChiPhiKy", "LoiNhuanKy", "ChiPhiLK", "DuBaoChiPhi", "DuBaoLoiNhuan", "PhaiThu", "ChoDuyet", "QuyThuong"]);
        t.TenDuAn = l.length + " dự án"; t.TyLeNganSach = t.NganSach ? Math.round(t.ChiPhiLK * 1000 / t.NganSach) / 10 : null;
        t.BienLoiNhuanKy = t.DoanhThuKy ? Math.round(t.LoiNhuanKy * 1000 / t.DoanhThuKy) / 10 : null;
        S._cot = cot; S._dong = l;
        S.$r.find(".dh-cuon").html(l.length ? bang(cot, l, t, { id: "duan", nhom: NHOM_DA[S.nhom] ? nhomDa : null, chon: function (x) { return la(x.DuAnId, S.chon); }, daSua: function (x, c) { return !!S.sua[khoaO("DUAN_" + c.k, x.DuAnId)]; } }) : "<div class='dh-cho'>Không có dự án phù hợp.</div>");
    }
    function sheetDotThu() {
        var x = canChon("Thu theo hợp đồng"); if (!x) return;
        var l = (S.ct.DotThu || []), da = x;
        var cot = [{ k: "SoDot", t: "Đợt", kieu: "so", sua: true, w: 50 }, { k: "TenDot", t: "Tên đợt / mốc", sua: true, w: 220 },
            { k: "SoTien", t: "Số tiền", kieu: "tien", sua: true, w: 130 },
            { k: "TyLe", t: "% giá trị HĐ", kieu: "pt", cong: true, w: 80, lay: function (r) { return so(da.GiaTriHD) ? Math.round(so(r.SoTien) * 1000 / so(da.GiaTriHD)) / 10 : null; } },
            { k: "NgayDuKien", t: "Ngày dự kiến thu", kieu: "ngay", sua: true, w: 110 }, { k: "NgayNghiemThu", t: "Ngày nghiệm thu", kieu: "ngay", sua: true, w: 110, g: "Có ngày nghiệm thu = ghi nhận doanh thu" },
            { k: "NgayThucTe", t: "Ngày thu thực tế", kieu: "ngay", sua: true, w: 110, g: "Có ngày thu = đã thu" }, { k: "SoHoaDon", t: "Số hóa đơn", sua: true, w: 100 },
            { k: "GhiChu", t: "Ghi chú", sua: true, w: 200 },
            { k: "TrangThai", t: "Trạng thái", w: 110, ve: function (r) { var m = { "Đã thu": "XANH", "Quá hạn": "DO", "Đã nghiệm thu": "VANG", "Quá ngày kế hoạch, chưa nghiệm thu": "VANG" }[r.TrangThai] || ""; return "<span class='dhx-the " + m + "'>" + E(r.TrangThai) + "</span>"; } },
            { t: "", w: 40, ve: function (r) { return "<button type='button' class='dhx-nho' data-xoadot='" + E(r.Id) + "' title='Xoá đợt (xoá mềm, phục hồi được)'><i class='fas fa-trash-alt'></i></button>"; } }];
        var tong = cong(l, ["SoTien"]), daNT = l.filter(function (r) { return r.NgayNghiemThu; }).reduce(function (a, r) { return a + so(r.SoTien); }, 0), daThu = l.filter(function (r) { return r.NgayThucTe || r.DaThanhToan; }).reduce(function (a, r) { return a + so(r.SoTien); }, 0);
        tong.TenDot = l.length + " đợt"; tong.TyLe = so(da.GiaTriHD) ? Math.round(tong.SoTien * 1000 / so(da.GiaTriHD)) / 10 : null;
        dauSheet("Thu theo hợp đồng · " + E(da.TenDuAn || ""), "HĐ " + tien(da.GiaTriHD) + " · đã nghiệm thu " + tien(daNT) + " · đã thu " + tien(daThu) + " · còn phải thu " + tien(Math.max(0, daNT - daThu)) + " · chưa lập đợt " + tien(Math.max(0, so(da.GiaTriHD) - tong.SoTien)),
            "<button type='button' class='dh-nut' data-dh='themdot'><i class='fas fa-plus'></i><span>Thêm đợt thu</span></button>" + nutLuu());
        S._cot = cot; S._dong = l;
        S.$r.find(".dh-cuon").html(l.length ? bang(cot, l, tong, { id: "dotthu", daSua: function (r, c) { return !!S.sua[khoaO("DOTTT_" + c.k, r.Id)]; } })
            : "<div class='dh-cho'>Dự án chưa có đợt thu. Bấm <b>Thêm đợt thu</b> để lập lịch thu tiền theo hợp đồng (tự tạo hợp đồng chính nếu chưa có).</div>");
    }
    function sheetThang() {
        var l = S.d.Thang || [], muc = so(S.d.Tong.MucXem);
        var cot = [{ k: "_ky", t: "Tháng", w: 80, lay: function (r) { return ("0" + r.Thang).slice(-2) + "/" + r.Nam; } }, { k: "NghiemThu", t: "Doanh thu (nghiệm thu)", kieu: "tien", lop: lopSo }, { k: "ThucThu", t: "Thực thu", kieu: "tien", lop: lopSo }];
        if (muc >= 2) cot.push({ k: "NhanCong", t: "Nhân công", kieu: "tien", lop: lopSo });
        cot.push({ k: "CTV", t: "Chi trực tiếp / CTV", kieu: "tien", lop: lopSo }, { k: "DeNghiTT", t: "Đề nghị TT", kieu: "tien", lop: lopSo }, { k: "CongTacPhi", t: "Công tác phí", kieu: "tien", lop: lopSo },
            { k: "PhieuChi", t: "Phiếu chi", kieu: "tien", lop: lopSo }, { k: "DinhKy", t: "Server / License", kieu: "tien", lop: lopSo }, { k: "ChiPhi", t: "Tổng chi", kieu: "tien", cong: true },
            { k: "_dong", t: "Dòng tiền (thu − chi)", kieu: "tien", cong: true, lay: function (r) { return so(r.ThucThu) - so(r.ChiPhi); }, lop: function (r, v) { return so(v) < 0 ? "am" : "duong"; } },
            { k: "_luyke", t: "Lũy kế dòng tiền", kieu: "tien", cong: true, lay: function (r) { return r._lk; }, lop: function (r, v) { return so(v) < 0 ? "am" : "duong"; } });
        var lk = 0; l.forEach(function (r) { lk += so(r.ThucThu) - so(r.ChiPhi); r._lk = lk; });
        var t = cong(l, ["NghiemThu", "ThucThu", "NhanCong", "CTV", "DeNghiTT", "CongTacPhi", "PhieuChi", "DinhKy", "ChiPhi"]); t._ky = "Cả kỳ"; t._dong = t.ThucThu - t.ChiPhi; t._luyke = lk;
        dauSheet("Dòng tiền theo tháng", S.duAnLoc ? "Dự án đang lọc" : "Tất cả dự án đang xem", "");
        S._cot = cot; S._dong = l;
        S.$r.find(".dh-cuon").html(bieuDo(l, muc) + bang(cot, l, t, { id: "thang" }));
    }
    function bieuDo(l, muc) {
        if (!l.length) return "";
        var ks = (muc >= 2 ? ["NhanCong"] : []).concat(["CTV", "DeNghiTT", "CongTacPhi", "PhieuChi", "DinhKy"]), mau = { NhanCong: NGUON.NC.m, CTV: NGUON.CTV.m, DeNghiTT: NGUON.DNTT.m, CongTacPhi: NGUON.CTP.m, PhieuChi: NGUON.CHI.m, DinhKy: NGUON.DK.m };
        var max = 1; l.forEach(function (r) { max = Math.max(max, so(r.ChiPhi), so(r.NghiemThu), so(r.ThucThu)); });
        var W = 1000, H = 160, bw = W / l.length, g = "";
        l.forEach(function (r, i) {
            var x = i * bw + bw * 0.12, cw = bw * 0.36, y = H;
            ks.forEach(function (k) { var h = so(r[k]) / max * (H - 18); if (h > 0) { y -= h; g += "<rect x='" + x.toFixed(1) + "' y='" + y.toFixed(1) + "' width='" + cw.toFixed(1) + "' height='" + h.toFixed(1) + "' fill='" + mau[k] + "'><title>" + ("0" + r.Thang).slice(-2) + "/" + r.Nam + " · " + k + ": " + tien(r[k]) + "</title></rect>"; } });
            var dt = Math.max(so(r.NghiemThu), so(r.ThucThu)) / max * (H - 18);
            if (dt > 0) g += "<rect x='" + (x + cw + 2).toFixed(1) + "' y='" + (H - dt).toFixed(1) + "' width='" + cw.toFixed(1) + "' height='" + dt.toFixed(1) + "' fill='#12b76a'><title>Doanh thu / thu: " + tien(Math.max(so(r.NghiemThu), so(r.ThucThu))) + "</title></rect>";
            g += "<text x='" + (i * bw + bw / 2).toFixed(1) + "' y='" + (H + 12) + "' font-size='11' text-anchor='middle' fill='#6b7686'>T" + r.Thang + "</text>";
        });
        var chu = ks.map(function (k) { return "<span><i style='background:" + mau[k] + "'></i>" + ({ NhanCong: "Nhân công", CTV: "CTV / trực tiếp", DeNghiTT: "Đề nghị TT", CongTacPhi: "Công tác phí", PhieuChi: "Phiếu chi", DinhKy: "Server/License" }[k]) + "</span>"; }).join("") + "<span><i style='background:var(--success-color, #12b76a)'></i>Doanh thu / thu</span>";
        return "<div class='dh-bieudo'><svg viewBox='0 0 " + W + " " + (H + 16) + "' preserveAspectRatio='none' role='img' aria-label='Thu chi theo tháng'>" + g + "</svg></div><div class='dh-chu'>" + chu + "</div>";
    }
    /* 03/12: CÔNG NỢ — phải thu khách hàng · phải trả · tạm ứng chưa hoàn ứng; tuổi nợ theo hạn (như note ưu tiên TK-SMARTBEE: phải thu – đã thu – còn lại) */
    var NHOM_CN = { PHAITHU: "Phải thu khách hàng", KHTHU: "Kế hoạch thu, chưa nghiệm thu",   // 16/12: chưa nghiệm thu / chưa đề nghị thanh toán thì chưa phải công nợ
         PHAITRA: "Phải trả (đề nghị TT)", TAMUNG: "Tạm ứng chưa hoàn ứng" };
    var TUOI = [["CHUADEN", "Chưa đến hạn"], ["D30", "Quá hạn 1–30 ngày"], ["D60", "31–60 ngày"], ["D90", "61–90 ngày"], ["TREN90", "Trên 90 ngày"]];
    function sheetCongNo() {
        var all = S.d.CongNo || [], nhom = S.cnNhom || "PHAITHU", l = all.filter(function (x) { return x.Nhom === nhom; });
        if (S.cnTuoi) l = l.filter(function (x) { return x.TuoiNo === S.cnTuoi; });
        var tong = function (g) { return all.filter(function (x) { return x.Nhom === g; }).reduce(function (a, x) { return a + so(x.SoTien); }, 0); };
        var chip = Object.keys(NHOM_CN).map(function (g) { return "<button type='button' class='dh-chip" + (g === nhom ? " is-on" : "") + "' data-cnnhom='" + g + "'>" + NHOM_CN[g] + " <b>" + gon(tong(g)) + "</b></button>"; }).join("");
        var tuoi = TUOI.map(function (t) { var v = all.filter(function (x) { return x.Nhom === nhom && x.TuoiNo === t[0]; }).reduce(function (a, x) { return a + so(x.SoTien); }, 0); return "<button type='button' class='dh-chip" + (S.cnTuoi === t[0] ? " is-on" : "") + "' data-cntuoi='" + t[0] + "' style='min-height:34px'>" + t[1] + " <b" + (t[0] === "TREN90" && v ? " style='color:var(--color-danger-text, #b42318)'" : "") + ">" + gon(v) + "</b></button>"; }).join("");
        var cot = [{ k: "MaDuAn", t: "Dự án", w: 140 }, { k: "DoiTuong", t: nhom === "PHAITHU" || nhom === "KHTHU" ? "Khách hàng / CĐT" : nhom === "TAMUNG" ? "Người tạm ứng" : "Người đề nghị", w: 200 },
            { k: "NoiDung", t: "Nội dung", w: 320 }, { k: "TrangThai", t: "Tình trạng", w: 150 },
            { k: "SoTien", t: nhom === "KHTHU" ? "Dự kiến thu" : nhom === "PHAITHU" ? "Còn phải thu" : nhom === "TAMUNG" ? "Còn phải hoàn" : "Còn phải trả", kieu: "tien", w: 130 },
            { k: "Han", t: nhom === "TAMUNG" ? "Hạn hoàn ứng" : nhom === "KHTHU" ? "Ngày kế hoạch" : "Hạn", kieu: "ngay", w: 100 },
            { k: "SoNgayQuaHan", t: "Quá hạn (ngày)", kieu: "so", w: 80, lop: function (x, v) { return so(v) > 90 ? "am" : so(v) > 0 ? "" : "mo"; } },
            { k: "TuoiNo", t: "Tuổi nợ", w: 120, ve: function (x) { var m = { CHUADEN: "XANH", D30: "VANG", D60: "CAM", D90: "DO", TREN90: "DO" }[x.TuoiNo]; return "<span class='dhx-the " + m + "'>" + E((TUOI.filter(function (t) { return t[0] === x.TuoiNo; })[0] || [0, x.TuoiNo])[1]) + "</span>"; } },
            { t: "", w: 90, ve: function (x) { var k = all.indexOf(x); return x.DaGuiHomNay ? "<span class='dhx-the XANH'>Đã nhắc</span>" : "<button type='button' class='dhx-nho' data-cngui='" + k + "'><i class='far fa-paper-plane'></i> Nhắc</button>" + (x.Url ? " <a class='dhx-nho' href='" + E(x.Url) + "' target='_blank' rel='noopener'><i class='fas fa-external-link-alt'></i></a>" : ""); } }];
        var t = { MaDuAn: l.length + " khoản", SoTien: l.reduce(function (a, x) { return a + so(x.SoTien); }, 0) };
        dauSheet("Công nợ", "<span class='dh-ky'>" + chip + "</span>", "");
        S._cot = cot; S._dong = l;
        S.$r.find(".dh-cuon").html("<div class='dh-dau' style='border:0;border-bottom:1px solid var(--border-color, #eef0f3);border-radius:0'><span class='dh-goiy'>Tuổi nợ:</span>" + tuoi + "</div>" +
            (l.length ? bang(cot, l, t, { id: "congno" }) : "<div class='dh-cho'>" + (nhom === "PHAITHU" ? "Chưa có khoản phải thu — lập đợt thu ở sheet «Thu theo hợp đồng» hoặc đồng bộ hợp đồng từ Drive." : "Không có khoản nào.") + "</div>"));
    }
    function sheetKhoan() {
        var x = canChon("Chi tiết khoản"); if (!x) return;
        var l = S.ct.Khoan || [];
        var cot = [{ k: "Ngay", t: "Ngày", kieu: "ngay", w: 90 }, { k: "Nguon", t: "Nguồn", w: 170, ve: function (r) { var n = NGUON[r.Nguon] || {}; return "<span class='dh-cham' style='background:" + (n.m || "#999") + ";box-shadow:none'></span> " + E(n.t || r.Nguon); } },
            { k: "NoiDung", t: "Nội dung", w: 360 }, { k: "TrangThai", t: "Trạng thái", w: 130 },
            { k: "SoTien", t: "Số tiền (+ thu / − chi)", kieu: "tien", lop: function (r, v) { return so(v) < 0 ? "am" : "duong"; }, w: 130 },
            { t: "", w: 60, ve: function (r) { var n = NGUON[r.Nguon] || {}; return r.Nguon === "NT" ? "<button type='button' class='dhx-nho' data-sheet='dotthu'>Đợt thu</button>" : n.u ? "<a class='dhx-nho' href='" + n.u + "' target='_blank' rel='noopener' title='Mở chứng từ gốc'><i class='fas fa-external-link-alt'></i></a>" : ""; } }];
        var thu = l.filter(function (r) { return so(r.SoTien) > 0; }).reduce(function (a, r) { return a + so(r.SoTien); }, 0), chi = l.filter(function (r) { return so(r.SoTien) < 0; }).reduce(function (a, r) { return a - so(r.SoTien); }, 0);
        dauSheet("Chi tiết khoản · " + E(x.TenDuAn || ""), l.length + " khoản trong kỳ · thu " + tien(thu) + " · chi " + tien(chi), "");
        S._cot = cot; S._dong = l;
        S.$r.find(".dh-cuon").html(l.length ? bang(cot, l, { NoiDung: l.length + " khoản", SoTien: thu - chi }, { id: "khoan" }) : "<div class='dh-cho'>Không có khoản thu/chi nào trong kỳ.</div>");
    }
    function sheetNhanCong() {
        var x = canChon("Nhân công"); if (!x) return;
        if (so(S.d.Tong.MucXem) < 2) { dauSheet("Nhân công", "Cần quyền xem lương để xem chi phí nhân công theo người."); S.$r.find(".dh-cuon").html("<div class='dh-cho'><i class='fas fa-lock'></i> Không đủ quyền.</div>"); return; }
        var l = S.ct.NhanCong || [];
        var cot = [{ k: "HoTen", t: "Nhân sự", w: 220, ghim: true }, { k: "SoGio", t: "Giờ công", kieu: "so", ve: function (r) { return so(r.SoGio).toLocaleString("vi-VN", { maximumFractionDigits: 1 }); } },
            { k: "DonGiaGio", t: "Đơn giá / giờ", kieu: "tien" }, { k: "ChiPhi", t: "Chi phí phân bổ", kieu: "tien" },
            { k: "_tl", t: "Tỷ trọng", kieu: "pt", cong: true, lay: function (r) { var t = l.reduce(function (a, z) { return a + so(z.ChiPhi); }, 0); return t ? Math.round(so(r.ChiPhi) * 1000 / t) / 10 : null; } }];
        var t = cong(l, ["SoGio", "ChiPhi"]); t.HoTen = l.length + " người"; t.DonGiaGio = t.SoGio ? Math.round(t.ChiPhi / t.SoGio) : null;
        dauSheet("Nhân công · " + E(x.TenDuAn || ""), "Lương phân bổ theo giờ công trong kỳ (đơn giá giờ = chi phí lương tháng ÷ giờ chuẩn)", "<a class='dh-nut' href='/Luong/SoLuong' target='_blank'><i class='fas fa-coins'></i><span>Sổ lương</span></a>");
        S._cot = cot; S._dong = l;
        S.$r.find(".dh-cuon").html(l.length ? bang(cot, l, t, { id: "nhancong" }) : "<div class='dh-cho'>Chưa có giờ công / chi phí nhân công trong kỳ.</div>");
    }
    function sheetNhac() {
        var l = S.d.Nhac || [];
        var cot = [{ t: "<input type='checkbox' data-nhac-tatca aria-label='Chọn tất cả'>", w: 34, ve: function (r) { var k = l.indexOf(r); return "<input type='checkbox' data-nhac='" + k + "'" + (S.nhacChon[k] ? " checked" : "") + (r.DaGuiHomNay ? " disabled title='Đã gửi hôm nay'" : "") + ">"; } },
            { k: "MucDo", t: "Mức", w: 80, ve: function (r) { return "<span class='dhx-the " + r.MucDo + "'>" + (MUC[r.MucDo] || r.MucDo) + "</span>"; } },
            { k: "Loai", t: "Loại", w: 150, ve: function (r) { return E(LOAI_NHAC[r.Loai] || r.Loai); } },
            { k: "MaDuAn", t: "Dự án", w: 150 }, { k: "TieuDe", t: "Việc", w: 240 }, { k: "NoiDung", t: "Chi tiết", w: 320 },
            { k: "SoTien", t: "Số tiền", kieu: "tien", w: 110 }, { k: "Han", t: "Ngày", kieu: "ngay", w: 90 }, { k: "SoNgay", t: "Số ngày", kieu: "so", w: 60 },
            { k: "NguoiNhan", t: "Người nhận thông báo", w: 220, ve: function (r) { return E(r.NguoiNhan || "ceo (mặc định)"); } },
            { t: "", w: 90, ve: function (r) { var k = l.indexOf(r); return r.DaGuiHomNay ? "<span class='dhx-the XANH'>Đã gửi hôm nay</span>" : "<button type='button' class='dhx-nho' data-gui='" + k + "'><i class='far fa-paper-plane'></i> Gửi</button>" + (r.Url ? " <a class='dhx-nho' href='" + E(r.Url) + "' target='_blank' rel='noopener' title='Mở màn xử lý'><i class='fas fa-external-link-alt'></i></a>" : ""); } }];
        var n = Object.keys(S.nhacChon).length;
        dauSheet("Nhắc việc · cảnh báo", l.length + " mục · thông báo gửi vào chuông nhắc việc của người liên quan (người duyệt, kế toán, người tạm ứng, chủ trì dự án, ceo); cùng việc chỉ gửi 1 lần/ngày.",
            "<button type='button' class='dh-nut' data-dh='chondo'>Chọn mục khẩn</button><button type='button' class='dh-nut is-xanh' data-dh='guichon'" + (n ? "" : " disabled") + "><i class='far fa-paper-plane'></i><span>Gửi đã chọn</span>" + (n ? "<span class='dh-dem'>" + n + "</span>" : "") + "</button>");
        S._cot = cot; S._dong = l;
        S.$r.find(".dh-cuon").html(l.length ? bang(cot, l, null, { id: "nhac" }) : "<div class='dh-cho' style='color:var(--color-success-text, #027a48)'><i class='fas fa-check-circle'></i> Không có nhắc việc nào.</div>");
    }
    function sheetNhatKy() {
        var tieu = "Nhật ký thay đổi" + (S.chon && duAnChon() ? " · " + E(duAnChon().TenDuAn) : " · tất cả dự án");
        dauSheet(tieu, "Mỗi ô sửa trên sheet được ghi giá trị cũ / mới; «Phục hồi» đưa ô về giá trị trước lần sửa đó.", "<button type='button' class='dh-nut' data-dh='taols'><i class='fas fa-sync-alt'></i></button>");
        if (!S.ls) { S.$r.find(".dh-cuon").html("<div class='dh-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tải nhật ký…</div>"); taiLs(); return; }
        var TEN = { GiaTriHD: "Giá trị HĐ", TienDo: "Tiến độ %", ThoiGianKetThuc: "Hạn kết thúc", TyLe: "Tỷ lệ thưởng %", TenDot: "Tên đợt", SoDot: "Số đợt", SoTien: "Số tiền đợt", NgayDuKien: "Ngày dự kiến thu", NgayNghiemThu: "Ngày nghiệm thu", NgayThucTe: "Ngày thu thực tế", SoHoaDon: "Số hóa đơn", GhiChu: "Ghi chú", _THEM: "Thêm đợt thu", _XOA: "Xoá đợt thu", _KHOIPHUC: "Khôi phục đợt thu" };
        var cot = [{ k: "NgaySua", t: "Lúc", w: 130, ve: function (r) { return E(ngay(r.NgaySua) + " " + String(r.NgaySua || "").slice(11, 16)); } }, { k: "TenNguoiSua", t: "Người sửa", w: 140, ve: function (r) { return E(r.TenNguoiSua || r.NguoiSua); } },
            { k: "MaDuAn", t: "Dự án", w: 140 }, { k: "Truong", t: "Ô", w: 140, ve: function (r) { return E(TEN[r.Truong] || r.Truong); } },
            { k: "GiaTriCu", t: "Trước", w: 130 }, { k: "GiaTriMoi", t: "Sau", w: 130 }, { k: "LyDo", t: "Lý do", w: 160 },
            { t: "", w: 90, ve: function (r) { return r.DaPhucHoi ? "<span class='dhx-the XANH'>Đã phục hồi</span>" : r.Truong === "_KHOIPHUC" ? "" : "<button type='button' class='dhx-nho' data-phuchoi='" + E(r.Id) + "'><i class='fas fa-undo-alt'></i> Phục hồi</button>"; } }];
        S._cot = cot; S._dong = S.ls;
        S.$r.find(".dh-cuon").html(S.ls.length ? bang(cot, S.ls, null, { id: "nhatky" }) : "<div class='dh-cho'>Chưa có thay đổi nào.</div>");
    }
    function taiLs() { api("dh-lichsu", { DuAnId: S.chon || null }).done(function (l) { S.ls = l || []; if (S.sheet === "nhatky") sheetNhatKy(); }).fail(function (m) { S.ls = []; bao(false, m); }); }

    /* ---------- sửa ô (Excel) ---------- */
    function khoaO(loai, id) { return loai + "|" + String(id).toLowerCase(); }
    function oSua($td) {
        var b = $td.closest("table").attr("data-bang"), r = S._dong[+$td.closest("tr").attr("data-r")], c = S._cot[+$td.attr("data-c")];
        if (!r || !c || !c.sua || (b !== "duan" && b !== "dotthu")) return null;
        return { b: b, r: r, c: c };
    }
    function batDauSua($td, kyTu) {
        var o = oSua($td); if (!o || $td.find("input").length) return;
        if (so(S.d.Tong.MucXem) < 1) return;
        var v = o.r[o.c.k], gt = kyTu != null ? kyTu : o.c.kieu === "ngay" ? ngay(v) : o.c.kieu === "tien" ? (v == null ? "" : tien(v)) : v == null ? "" : String(v);
        $td.html("<input class='dhx-nhap' value='" + E(gt) + "'" + (o.c.kieu === "ngay" ? " placeholder='dd/mm/yyyy'" : "") + ">");
        var $i = $td.find("input").focus(); if (kyTu == null) $i[0].select(); else { var n = $i.val().length; $i[0].setSelectionRange(n, n); }
    }
    function ghiO($td, giaTri, huy) {
        var o = oSua($td); if (!o) return;
        if (huy) { veSheet(); return; }
        var c = o.c, r = o.r, moi;
        if (c.kieu === "tien" || c.kieu === "pt" || c.kieu === "so") { moi = docSo(giaTri); if (moi !== null && isNaN(moi)) { bao(false, "«" + c.t + "»: số không hợp lệ."); veSheet(); return; } if (c.kieu === "pt" && moi != null && (moi < 0 || moi > 100)) { bao(false, "«" + c.t + "» phải từ 0 đến 100."); veSheet(); return; } if (c.kieu === "tien" && moi != null && moi < 0) { bao(false, "Số tiền không được âm."); veSheet(); return; } }
        else if (c.kieu === "ngay") { moi = docNgay(giaTri); if (moi === undefined) { bao(false, "Ngày không hợp lệ (dd/mm/yyyy)."); veSheet(); return; } }
        else moi = String(giaTri || "").trim() || null;
        var cu = r[c.k], cuSo = c.kieu === "ngay" ? (iso(cu) || null) : cu;
        if (String(cuSo == null ? "" : cuSo) === String(moi == null ? "" : moi)) { veSheet(); return; }
        S.hoanTac.push({ b: o.b, r: r, k: c.k, cu: cu });
        r[c.k] = moi;
        if (o.b === "duan") {
            var bang = c.k === "TyLeThuong" ? "QUYTHUONG" : "DUAN", truong = c.k === "TyLeThuong" ? "TyLe" : c.k;
            if (c.k === "TyLeThuong") { r.TyLeThuongRieng = moi != null; if (moi == null) r.TyLeThuong = so(S.d.Tong.TyLeThuongMacDinh); }
            S.sua[khoaO("DUAN_" + c.k, r.DuAnId)] = { Bang: bang, Id: r.DuAnId, DuAnId: r.DuAnId, Truong: truong, GiaTri: moi == null ? null : String(moi) };
            tinhLai(r);
        } else {
            S.sua[khoaO("DOTTT_" + c.k, r.Id)] = { Bang: "DOTTT", Id: r.Id, DuAnId: S.chon, Truong: c.k, GiaTri: moi == null ? null : String(moi) };
            if (c.k === "NgayThucTe") r.DaThanhToan = !!moi;
            var hn = iso(new Date()); r.TrangThai = r.NgayThucTe || r.DaThanhToan ? "Đã thu" : r.NgayDuKien && iso(r.NgayDuKien) < hn ? (r.NgayNghiemThu || r.NgayXuatHoaDon || $.trim(r.SoHoaDon || "") ? "Quá hạn" : "Quá ngày kế hoạch, chưa nghiệm thu") : r.NgayNghiemThu ? "Đã nghiệm thu" : "Chưa đến hạn";
        }
        var vt = { r: +$td.closest("tr").attr("data-r"), c: +$td.attr("data-c") };
        veSheet(); if (S.sheet === "duan") veKpiTam();
        return vt;
    }
    function veKpiTam() { /* tổng sau sửa: cập nhật KPI quỹ thưởng & sức khỏe ngay (chưa lưu) */
        var l = S.d.DuAn || [], t = S.d.Tong; t.QuyThuong = l.reduce(function (a, x) { return a + so(x.QuyThuong); }, 0); t.GiaTriHD = l.reduce(function (a, x) { return a + so(x.GiaTriHD); }, 0);
        t.SoDo = l.filter(function (x) { return x.SucKhoe === "DO"; }).length; t.SoVang = l.filter(function (x) { return x.SucKhoe === "VANG"; }).length; t.SoXanh = l.filter(function (x) { return x.SucKhoe === "XANH"; }).length;
        veKpi();
    }
    function chonO(r, c) {
        var $td = S.$r.find("table.dhx tbody tr[data-r='" + r + "'] td[data-c='" + c + "']"); if (!$td.length) return;
        S.$r.find("td.dang-chon").removeClass("dang-chon"); $td.addClass("dang-chon"); S._o = { r: r, c: c };
        var el = $td[0]; if (el.scrollIntoView) el.scrollIntoView({ block: "nearest", inline: "nearest" });
    }
    function hoanTac() {
        var u = S.hoanTac.pop(); if (!u) return;
        u.r[u.k] = u.cu;
        var key = khoaO((u.b === "duan" ? "DUAN_" : "DOTTT_") + u.k, u.b === "duan" ? u.r.DuAnId : u.r.Id);
        var goc = u.b === "duan" && u.r._goc ? u.r._goc[u.k] : undefined;
        if (u.b === "duan" && String(goc) === String(u.cu)) delete S.sua[key];
        else if (S.sua[key]) S.sua[key].GiaTri = u.cu == null ? null : String(u.b === "duan" && u.k === "ThoiGianKetThuc" ? iso(u.cu) : u.cu);
        if (u.b === "duan") tinhLai(u.r);
        veSheet(); if (u.b === "duan") veKpiTam();
    }
    function luu() {
        var ds = Object.keys(S.sua).map(function (k) { return S.sua[k]; }); if (!ds.length) return;
        var nhieu = ds.length > 1 ? ds.length + " ô" : "1 ô";
        var lyDo = w.prompt("Lưu " + nhieu + " đã sửa. Lý do (không bắt buộc):", ""); if (lyDo === null) return;
        var $b = S.$r.find("[data-dh=luu]").prop("disabled", true);
        api("dh-sua", { DanhSach: JSON.stringify(ds), LyDo: lyDo || null }).done(function () { bao(true, "Đã lưu " + nhieu + " (có nhật ký, phục hồi được)."); S.ls = null; S.sua = {}; tai(); if (S.chon) S.ct = null; })
            .fail(function (m) { bao(false, m); $b.prop("disabled", false); });
    }
    function themDot() {
        if (!S.chon) return;
        if (Object.keys(S.sua).length && !w.confirm("Có ô chưa lưu — lưu cùng lúc thêm đợt thu?")) return;
        var id = guid(), ds = Object.keys(S.sua).map(function (k) { return S.sua[k]; }).concat([{ Bang: "DOTTT", Id: id, DuAnId: S.chon, Truong: "_THEM", GiaTri: null }]);
        api("dh-sua", { DanhSach: JSON.stringify(ds), LyDo: "Thêm đợt thu" }).done(function () { bao(true, "Đã thêm đợt thu — nhập tên, số tiền, ngày dự kiến ngay trên dòng."); S.sua = {}; S.ls = null; S.ct = null; tai(); })
            .fail(function (m) { bao(false, m); });
    }
    function xoaDot(id) {
        if (!w.confirm("Xoá đợt thu này? (xoá mềm, phục hồi được ở Nhật ký thay đổi)")) return;
        api("dh-sua", { DanhSach: JSON.stringify([{ Bang: "DOTTT", Id: id, DuAnId: S.chon, Truong: "_XOA", GiaTri: null }]), LyDo: "Xoá đợt thu" })
            .done(function () { bao(true, "Đã xoá đợt thu."); S.ls = null; S.ct = null; tai(); }).fail(function (m) { bao(false, m); });
    }

    /* ---------- gửi nhắc ---------- */
    function guiNhac(ks) {
        var l = S.d.Nhac || [], ds = ks.map(function (k) { return l[k]; }).filter(function (x) { return x && !x.DaGuiHomNay; });
        if (!ds.length) return;
        var ten = ds.length === 1 ? "«" + ds[0].TieuDe + "» đến: " + (ds[0].NguoiNhan || "ceo") : ds.length + " nhắc việc đến người liên quan";
        if (!w.confirm("Gửi thông báo " + ten + "?")) return;
        api("dh-gui-nhac", { DanhSach: JSON.stringify(ds.map(function (x) { return { Loai: x.Loai, NguonId: x.NguonId, DuAnId: x.DuAnId, TieuDe: x.TieuDe, NoiDung: x.NoiDung, Url: x.Url, MucDo: x.MucDo }; })) })
            .done(function (kq) {
                var gui = 0, bo = 0; (kq || []).forEach(function (z) { gui += so(z.DaGui); bo += so(z.BoQuaTrung); });
                ds.forEach(function (x) { x.DaGuiHomNay = true; }); S.nhacChon = {};
                bao(true, "Đã gửi " + gui + " thông báo" + (bo ? " (bỏ qua " + bo + " đã gửi hôm nay)" : "") + ".");
                veQuyet(); if (S.sheet === "nhac") sheetNhac();
            }).fail(function (m) { bao(false, m); });
    }

    /* ---------- xuất Excel (CSV) ---------- */
    function xuat() {
        var $t = S.$r.find(".dh-cuon table.dhx"); if (!$t.length) return bao(false, "Sheet đang xem không có bảng.");
        var dong = [];
        $t.find("tr").each(function (i) { if (i === 0) return; var o = []; $(this).children().each(function (j) { if (j === 0) return; o.push('"' + $(this).text().replace(/"/g, '""').trim() + '"'); }); dong.push(o.join(";")); });
        var ten = (SHEETS.filter(function (s) { return s[0] === S.sheet; })[0] || ["", "sheet"])[1];
        var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob(["﻿" + "sep=;\r\n" + dong.join("\r\n")], { type: "text/csv;charset=utf-8" }));
        a.download = "DieuHanhTaiChinh_" + ten.replace(/\s+/g, "_") + "_" + S.ky.tu + "_" + S.ky.den + ".csv"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
    }

    /* ---------- chiều cao vùng sheet: lấp màn hình (như Sổ lương) ---------- */
    function khungCuon() { var e = S.$r[0].parentElement; while (e && e !== document.body) { var oy = getComputedStyle(e).overflowY; if (oy === "auto" || oy === "scroll") return e; e = e.parentElement; } return null; }
    function doCao() {   /* như Sổ lương: khối sheet cao bằng khung nội dung − 26px; cuộn trang lên (hoặc nút ⤢) để sheet chiếm trọn khung */
        var $c = S.$r.find(".dh-cuon"); if (!$c.length) return;
        var k = khungCuon(), cao = k ? k.clientHeight : w.innerHeight, $f = $(".main-footer:visible").first();
        if (!k && $f.length && $f.css("position") === "fixed") cao = $f[0].getBoundingClientRect().top;
        var dau = S.$r.find(".dh-sheet-dau").outerHeight() || 48, tabs = S.$r.find(".dh-tabs").outerHeight() || 41;
        $c.css({ height: Math.max(260, Math.round(cao - dau - tabs - 26 - 8)) + "px", maxHeight: "none" });
    }
    function phongTo(btn) {
        var k = khungCuon(), $s = S.$r.find(".dh-sheet"); if (!k || !$s.length) return;
        var mo = btn.getAttribute("aria-pressed") !== "true";
        if (mo) { btn._cu = k.scrollTop; k.scrollTo({ top: k.scrollTop + $s[0].getBoundingClientRect().top - k.getBoundingClientRect().top, behavior: "smooth" }); }
        else k.scrollTo({ top: btn._cu || 0, behavior: "smooth" });
        btn.setAttribute("aria-pressed", mo ? "true" : "false"); $(btn).find("i").attr("class", mo ? "fas fa-compress-alt" : "fas fa-expand-alt");
    }

    /* ---------- sự kiện ---------- */
    function ganSuKien() {
        var $r = S.$r;
        $r.on("click", "[data-ky]", function () { if (!boSua()) return; S.ky = kyMacDinh(this.getAttribute("data-ky")); luuKy(); veKy(); S.ct = null; S.ls = null; tai(); })
            .on("change", "[data-dh=tu],[data-dh=den]", function () { var tu = $r.find("[data-dh=tu]").val(), den = $r.find("[data-dh=den]").val(); if (!tu || !den || !boSua()) return; S.ky = { k: "tuy", tu: tu, den: den }; luuKy(); veKy(); S.ct = null; tai(); })
            .on("click", "[data-dh-pvx]", function () {   // 11/12 khuya «Xem theo»: đổi phạm vi → bỏ lọc dự án cũ, nạp lại danh sách dự án
                var v = this.getAttribute("data-dh-pvx") || ""; if (v === S.pv || !boSua()) return;
                S.pv = v; S.duAnLoc = ""; S.chon = null; S.ct = null; S.ls = null; S._dsDuAn = null;
                S.$r.find("[data-dh-pvx]").attr("aria-selected", function () { return (this.getAttribute("data-dh-pvx") || "") === v; });
                tai();
            })
            .on("change", "[data-dh=duan]", function () { if (!boSua()) { $(this).val(S.duAnLoc || ""); return; } S.duAnLoc = this.value || ""; S.chon = S.duAnLoc || S.chon; S.ct = null; S.ls = null; tai(); })
            .on("click", "[data-dh=tai]", function () { if (!boSua()) return; S.ct = null; S.ls = null; tai(); })
            .on("click", "[data-dh=xuat]", xuat)
            .on("click", "[data-dh=phongto]", function () { phongTo(this); })
            .on("click", "[data-ctduan]", function (e) { e.stopPropagation(); var id = this.getAttribute("data-ctduan"); if (w.fdxMoTab) w.fdxMoTab("tai-chinh-du-an", { duAnId: id }); else location.href = "/DashBoardTaiChinh/Index?duan=" + id + "#tai-chinh-du-an"; })
            .on("click", "[data-sheet]", function () { S.sheet = this.getAttribute("data-sheet"); if (S.sheet === "nhatky") S.ls = null; veSheet(); if (["dotthu", "khoan", "nhancong"].indexOf(S.sheet) >= 0 && S.chon && !S.ct) taiChiTiet(); try { history.replaceState(null, "", "#dieu-hanh"); } catch (e) { } })
            .on("click", "[data-den]", function () { var d = this.getAttribute("data-den"); S.den = S.den === d ? "" : d; S.sheet = "duan"; veKpi(); veSheet(); })
            .on("change", "[data-dh=nhom]", function () { S.nhom = this.value || ""; S.dongNhom = {}; try { w.localStorage.setItem("dhNhomDuAn", S.nhom); } catch (e) { } sheetDuAn(); doCao(); })
            .on("click keydown", "tr.dhx-nhom", function (e) {
                if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return; e.preventDefault();
                var k = this.getAttribute("data-nhomk"), mo = !!S.dongNhom[k]; if (mo) delete S.dongNhom[k]; else S.dongNhom[k] = 1;
                $(this).attr("aria-expanded", mo).nextUntil("tr.dhx-nhom, tr.dhx-tong").toggleClass("dhx-an", !mo);
            })
            .on("input", "[data-dh=tim]", function () { S.tim = this.value; var p = this.selectionStart; sheetDuAn(); var $i = $r.find("[data-dh=tim]").focus(); try { $i[0].setSelectionRange(p, p); } catch (e) { } })
            .on("click", "[data-chon]", function (e) { e.stopPropagation(); var id = this.getAttribute("data-chon"); if (la(id, S.chon)) return; S.chon = id; S.ct = null; S.ls = null; $r.find("table.dhx tbody tr").removeClass("is-chon"); $(this).closest("tr").addClass("is-chon"); taiChiTiet(); bao(true, "Đã chọn dự án — xem ở sheet Thu theo hợp đồng / Chi tiết khoản / Nhân công."); })
            .on("click", "[data-dh=luu]", luu).on("click", "[data-dh=hoantac]", hoanTac)
            .on("click", "[data-dh=themdot]", themDot).on("click", "[data-xoadot]", function () { xoaDot(this.getAttribute("data-xoadot")); })
            .on("click", "[data-gui]", function (e) { e.preventDefault(); guiNhac([+this.getAttribute("data-gui")]); })
            .on("change", "[data-nhac]", function () { var k = +this.getAttribute("data-nhac"); if (this.checked) S.nhacChon[k] = 1; else delete S.nhacChon[k]; sheetNhac(); })
            .on("change", "[data-nhac-tatca]", function () { var on = this.checked; S.nhacChon = {}; if (on) (S.d.Nhac || []).forEach(function (x, k) { if (!x.DaGuiHomNay) S.nhacChon[k] = 1; }); sheetNhac(); })
            .on("click", "[data-dh=chondo]", function () { S.nhacChon = {}; (S.d.Nhac || []).forEach(function (x, k) { if (x.MucDo === "DO" && !x.DaGuiHomNay) S.nhacChon[k] = 1; }); sheetNhac(); })
            .on("click", "[data-dh=guichon]", function () { guiNhac(Object.keys(S.nhacChon).map(Number)); })
            .on("click", "[data-cnnhom]", function () { S.cnNhom = this.getAttribute("data-cnnhom"); S.cnTuoi = ""; sheetCongNo(); })
            .on("click", "[data-cntuoi]", function () { var t = this.getAttribute("data-cntuoi"); S.cnTuoi = S.cnTuoi === t ? "" : t; sheetCongNo(); })
            .on("click", "[data-cngui]", function () {
                var x = (S.d.CongNo || [])[+this.getAttribute("data-cngui")]; if (!x || !w.confirm("Gửi nhắc công nợ «" + (x.NoiDung || "") + "» đến người liên quan?")) return;
                api("dh-gui-nhac", { DanhSach: JSON.stringify([{ Loai: x.LoaiNhac, NguonId: x.NguonId, DuAnId: x.DuAnId, TieuDe: (NHOM_CN[x.Nhom] || "Công nợ") + " · " + tien(x.SoTien), NoiDung: (x.DoiTuong ? x.DoiTuong + " — " : "") + (x.NoiDung || "") + (x.SoNgayQuaHan ? " (quá hạn " + x.SoNgayQuaHan + " ngày)" : ""), Url: x.Url, MucDo: so(x.SoNgayQuaHan) > 30 ? "DO" : "CAM" }]) })
                    .done(function () { x.DaGuiHomNay = true; bao(true, "Đã gửi nhắc công nợ."); sheetCongNo(); }).fail(function (m) { bao(false, m); });
            })
            .on("click", "[data-dh=taols]", function () { S.ls = null; sheetNhatKy(); })
            .on("click", "[data-phuchoi]", function () { var id = this.getAttribute("data-phuchoi"); if (!w.confirm("Phục hồi ô này về giá trị trước lần sửa đó?")) return; api("dh-phuchoi", { LsId: id }).done(function () { bao(true, "Đã phục hồi."); S.ls = null; S.ct = null; tai().done(function () { S.sheet = "nhatky"; veSheet(); }); }).fail(function (m) { bao(false, m); }); })
            // Excel: chọn ô · bấm đúp / Enter / F2 / gõ để sửa · Enter ↓ · Tab → · Esc huỷ · mũi tên di chuyển · Delete xoá ô
            .on("mousedown", "table.dhx tbody td[data-c]", function (e) { if ($(e.target).closest("input,button,a").length) return; chonO(+$(this).closest("tr").attr("data-r"), +$(this).attr("data-c")); })
            .on("dblclick", "table.dhx tbody td.sua", function () { batDauSua($(this)); })
            .on("keydown", "td input.dhx-nhap", function (e) {
                var $td = $(this).closest("td"), r = +$td.closest("tr").attr("data-r"), c = +$td.attr("data-c");
                if (e.key === "Enter" || e.key === "Tab") { e.preventDefault(); ghiO($td, this.value); chonO(e.key === "Enter" ? (e.shiftKey ? r - 1 : r + 1) : r, e.key === "Tab" ? (e.shiftKey ? c - 1 : c + 1) : c); }
                else if (e.key === "Escape") { e.preventDefault(); ghiO($td, null, true); chonO(r, c); }
            })
            .on("blur", "td input.dhx-nhap", function () { var $td = $(this).closest("td"); if ($td.length && document.body.contains($td[0])) ghiO($td, this.value); });
        $(document).on("keydown.dh", function (e) {
            if (!S.$r || !S.$r.is(":visible")) return;
            if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "s" && Object.keys(S.sua).length) { e.preventDefault(); luu(); return; }
            if ($(e.target).is("input,textarea,select")) return;
            if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "z") { e.preventDefault(); hoanTac(); return; }
            if (!S._o) return;
            var $td = S.$r.find("table.dhx tbody tr[data-r='" + S._o.r + "'] td[data-c='" + S._o.c + "']"); if (!$td.length) return;
            var mv = { ArrowDown: [1, 0], ArrowUp: [-1, 0], ArrowRight: [0, 1], ArrowLeft: [0, -1] }[e.key];
            if (mv) { e.preventDefault(); chonO(S._o.r + mv[0], S._o.c + mv[1]); return; }
            if (!$td.hasClass("sua")) return;
            if (e.key === "Enter" || e.key === "F2") { e.preventDefault(); batDauSua($td); }
            else if (e.key === "Delete" || e.key === "Backspace") { e.preventDefault(); ghiO($td, ""); chonO(S._o.r, S._o.c); }
            else if (e.key.length === 1 && !e.ctrlKey && !e.metaKey && !e.altKey) { e.preventDefault(); batDauSua($td, e.key); }
        });
        $(w).on("resize.dh", doCao);
        $(w).on("beforeunload.dh", function () { if (Object.keys(S.sua).length) return "Có ô chưa lưu."; });
    }
    function boSua() { return !Object.keys(S.sua).length || w.confirm("Có " + Object.keys(S.sua).length + " ô chưa lưu sẽ bị bỏ. Tiếp tục?"); }

    w.SBDieuHanh = {
        mount: function (host) {
            S.$r = $(host); if (!S.$r.length) return;
            try { var k = JSON.parse(localStorage.getItem("dh:ky") || "null"); S.ky = k && k.tu && k.den ? (k.k && k.k !== "tuy" ? kyMacDinh(k.k) : k) : kyMacDinh("nam"); } catch (e) { S.ky = kyMacDinh("nam"); }
            try { var sh = new URLSearchParams(location.search).get("sheet"); if (/^(duan|dotthu|thang|congno|khoan|nhancong|nhac|nhatky)$/.test(sh || "")) S.sheet = sh; } catch (e) { }   // 12/12: link sâu ?sheet=congno (menu Thu – Chi › Công nợ)
            veKhung(); ganSuKien(); tai(); setTimeout(doCao, 300);
        },
        taiLai: function () { return tai(); }
    };
})(window, window.jQuery);
