/* 13/12/2026 (chủ dự án «trong nhóm Quản lý nhân sự thêm chức năng Chấm công như hình») — màn «CHẤM CÔNG» theo TUẦN × DỰ ÁN.
   View: Views/ChamCongNhanVien/ChamCongTuan.cshtml · CSS: css/sb-chamcong-tuan.css · tiền tố cct-.

   KHÔNG luồng song song — chỉ đọc / ghi qua lệnh SẴN CÓ (quyền theo dự án xét ở SQL như màn gốc):
   ┌ Người QUẢN LÝ chấm công (lệnh «duan» của Nhập nhanh sản lượng trả ≥ 1 dự án):
   │   · ô người × ngày × việc  : /ChamCongNhanVien/SanLuongNhanhApi/ds {DuAnId, TuNgay, DenNgay ≤ 31 ngày} (sp_CL_SANLUONG_NHANH)
   │     Công HC = TGian, Công OT = OT_TGian, SL thực hiện = KLuong + OT_KLuong (việc kế hoạch nhập theo GIỜ → TGian + OT_TGian, như SOSANH)
   │   · trạng thái              : tự khai QR ghi thẳng bảng công (NguoiSua «tukhai:») và để NGÀY ở CL_CHAMNHANH_NGAY.TrangThai 0/2 = CHỜ xác nhận
   │                               → lệnh «tk-ds» (sp_CL_CHAMNHANH). Có số trong tuần mà không còn ngày chờ = ĐÃ xác nhận (quản lý nhập / đã duyệt).
   │   · «Xác nhận»              : lệnh «tk-duyet» {DuAnId, Ids:[NgayId…]} (sp_CL_CHAMNHANH_DuyetNgay) · «Trả lại» = «tk-tuchoi» (hoàn số tự ghi)
   │   · «Thêm ngày chấm công»   : Nhập nhanh sản lượng (SBSanLuongNhanh.mo — lệnh tinh/ghi sẵn có) cho đúng dự án + tuần
   └ Người LAO ĐỘNG (không quản lý dự án nào): «Chấm công của tôi» lệnh «toi» (sp_CL_CHAMNHANH_CaNhan, 93 ngày) — dòng của chính mình;
       «Thêm ngày chấm công» / «Gửi quản lý xác nhận» mở trang tự chấm / tự khai sẵn có /ChamCongNhanVien/Qr?toi=1 (tự khai = gửi quản lý).
   · Thẻ dự án: lệnh «dact-tomtat» {DuAnId} (BatDau, KetThuc, ChuTri…) + QR SBChamNhanh.qrNho(id) (nguyên tắc QR luôn hiện).
   · Kế hoạch: /ChiPhiDuAn/LaiLoApi/khcp-dutru-sosanh {DuAnId} (KlKH người × việc cả dự án; cần quyền Xem «Chi phí dự án», thiếu → «—»).
     KẾ HOẠCH TUẦN = KlKH × (số ngày của tuần nằm trong giai đoạn dự án) ÷ (tổng số ngày giai đoạn BatDau → KetThuc). Không có giai đoạn → «—».
   · «Lưu nháp»: chỉ lưu TRÊN MÁY NÀY (localStorage theo tài khoản trình duyệt × dự án × tuần) các dòng đã chọn + ghi chú — chưa gửi đi đâu.
   Không dùng :has(); màu theo biến theme; popup có ✕ / Esc / bấm nền. */
(function (w, d, $) {
    "use strict";
    if (!$ || w.SBChamCongTuan) return;
    var GOC = d.getElementById("cctMan"); if (!GOC) return;

    var S = { mode: null, tuan: null, duAnId: "", duan: [], tab: "ct", ds: null, tk: null, kh: {}, tt: {}, toi: null, chon: {}, dangTai: 0 };
    var KH_NHAP_KEY = "sbcct-nhap:";

    /* ---------- tiện ích ---------- */
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function lo(x) { return String(x || "").toLowerCase(); }
    function so(x) { var n = parseFloat(x); return isFinite(n) ? n : 0; }
    function fmt(n, k) { if (n == null || !isFinite(n)) return "—"; k = k == null ? 2 : k; var r = Math.round(n * Math.pow(10, k)) / Math.pow(10, k); return r.toLocaleString("vi-VN", { maximumFractionDigits: k }); }
    function f0(n) { return n ? fmt(n) : "<span class='cct-mo'>0</span>"; }
    function iso(dt) { return dt.getFullYear() + "-" + ("0" + (dt.getMonth() + 1)).slice(-2) + "-" + ("0" + dt.getDate()).slice(-2); }
    function vn(s) { if (!s) return ""; s = String(s).slice(0, 10).split("-"); return s.length < 3 ? "" : s[2] + "/" + s[1] + "/" + s[0]; }
    function vn2(dt) { return ("0" + dt.getDate()).slice(-2) + "/" + ("0" + (dt.getMonth() + 1)).slice(-2); }
    function ngayTu(s) { var p = String(s || "").slice(0, 10).split("-"); return p.length === 3 ? new Date(+p[0], +p[1] - 1, +p[2]) : null; }
    function thu2(dt) { var x = new Date(dt.getFullYear(), dt.getMonth(), dt.getDate()); var t = (x.getDay() + 6) % 7; x.setDate(x.getDate() - t); return x; }
    function cong(dt, n) { var x = new Date(dt.getTime()); x.setDate(x.getDate() + n); return x; }
    function soTuan(dt) {   // ISO 8601
        var x = new Date(Date.UTC(dt.getFullYear(), dt.getMonth(), dt.getDate())); var t = x.getUTCDay() || 7;
        x.setUTCDate(x.getUTCDate() + 4 - t); var dau = new Date(Date.UTC(x.getUTCFullYear(), 0, 1));
        return Math.ceil(((x - dau) / 86400000 + 1) / 7);
    }
    function tuNgay() { return iso(S.tuan); }
    function denNgay() { return iso(cong(S.tuan, 6)); }
    function ngayTuan() { var a = []; for (var i = 0; i < 7; i++) a.push(iso(cong(S.tuan, i))); return a; }
    var THU = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"];
    function bao(ok, m) {
        if (w.toastr) { (ok ? toastr.success : toastr.warning).call(toastr, m); return; }
        if (!ok) alert(m);
    }
    function post(url, data) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(data || {}), global: false })
            .then(function (r) {
                if (r && (r.IsSuccess === false || r.Success === false)) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ").promise();
                if (r && r.Success === true && r.Result !== undefined) return r.Result;
                return r && r.Data !== undefined ? r.Data : r;
            }, function (x) { return $.Deferred().reject(x && x.status === 403 ? "Bạn chưa có quyền xem phần này." : x && x.status === 401 ? "Phiên đăng nhập đã hết — vui lòng đăng nhập lại." : "Không kết nối được máy chủ.").promise(); });
    }
    function sl(lenh, d0) { return post("/ChamCongNhanVien/SanLuongNhanhApi/" + lenh, d0); }
    function cn(lenh, d0) { return post("/ChamCongNhanVien/ChamNhanhApi/" + lenh, d0); }
    function kh(lenh, d0) { return post("/ChiPhiDuAn/LaiLoApi/" + lenh, d0); }
    function mem(p) { return p.then(function (x) { return x; }, function () { return $.Deferred().resolve(null).promise(); }); }   // lỗi phụ → null, không chặn màn
    function q(id) { return d.getElementById(id); }

    /* ---------- tuần ---------- */
    function veTuan() {
        var c = cong(S.tuan, 6);
        q("cctTuanChu").textContent = "Tuần " + soTuan(S.tuan) + ": " + vn2(S.tuan) + " – " + vn2(c) + "/" + c.getFullYear();
        var dp = $("#cctNgay").data("kendoDatePicker");
        if (dp) dp.value(S.tuan); else q("cctNgay").value = tuNgay();
    }
    function datTuan(dt, khongTai) {
        S.tuan = thu2(dt); veTuan(); nhoUrl();
        if (!khongTai) taiDuLieu();
    }
    function nhoUrl() {
        try {
            var u = new URL(location.href); u.searchParams.set("ngay", tuNgay());
            if (S.duAnId) u.searchParams.set("duAnId", S.duAnId); else u.searchParams.delete("duAnId");
            history.replaceState(null, "", u.pathname + u.search + u.hash);
        } catch (e) { }
    }

    /* ---------- dự án ---------- */
    function veDuAn() {
        var $s = $("#cctDuAn").empty();
        if (!S.duan.length) { $s.append("<option value=''>Không có dự án</option>"); return; }
        S.duan.forEach(function (x) { $s.append($("<option>").val(lo(x.Id)).text((x.MaDuAn ? x.MaDuAn + " — " : "") + (x.TenDuAn || ""))); });
        $s.val(S.duAnId);
    }
    function taiDuAn() {
        var u = new URLSearchParams(location.search), muon = lo(u.get("duAnId") || "");
        return mem(sl("duan", {})).then(function (ds) {
            ds = Array.isArray(ds) ? ds : [];
            if (ds.length) {
                S.mode = "ql"; S.duan = ds;
                // mặc định: dự án trên đường dẫn → dự án vừa phát sinh chấm công gần nhất → đầu danh sách
                var moi = ds.slice().sort(function (a, b) { return String(b.MoiNhatLuc || "").localeCompare(String(a.MoiNhatLuc || "")); })[0];
                S.duAnId = ds.some(function (x) { return lo(x.Id) === muon; }) ? muon : lo((moi || ds[0]).Id);
                return true;
            }
            S.mode = "nv";
            return mem(cn("toi", muon ? { DuAnId: muon } : {})).then(function (t) {
                if (!t) { S.duan = []; return false; }
                S.toi = t; var th = t.Them || {};
                S.duan = th.DuAn || []; S.duAnId = lo(th.DuAnId || (S.duan[0] && S.duan[0].Id) || "");
                return true;
            });
        });
    }

    /* ---------- nạp dữ liệu tuần ---------- */
    function rong(msg, ic) { q("cctBang").innerHTML = "<div class='cct-rong' role='status'><i class='" + (ic || "fas fa-inbox") + "' aria-hidden='true'></i>" + msg + "</div>"; }
    function taiDuLieu() {
        var lan = ++S.dangTai;
        S.ds = null; S.tk = null; S.chon = docNhap().chon || {};
        if (!S.duAnId) { rong(S.mode === "nv" ? "Bạn chưa thuộc dự án nào có chấm công — liên hệ quản lý dự án để được phân công." : "Chưa chọn dự án."); veSo(null); q("cctThe").hidden = true; capNhatChan(); return; }
        rong("Đang tải chấm công tuần…", "fas fa-spinner fa-spin");
        var pTt = S.tt[S.duAnId] ? $.Deferred().resolve(S.tt[S.duAnId]).promise() : mem(cn("dact-tomtat", { DuAnId: S.duAnId }));
        var pKh = S.kh.hasOwnProperty(S.duAnId) ? $.Deferred().resolve(S.kh[S.duAnId]).promise() : mem(kh("khcp-dutru-sosanh", { DuAnId: S.duAnId }));
        var pDs, pTk;
        if (S.mode === "ql") {
            pDs = sl("ds", { DuAnId: S.duAnId, TuNgay: tuNgay(), DenNgay: denNgay() });
            pTk = mem(cn("tk-ds", { DuAnId: S.duAnId, TuNgay: tuNgay() }));
        } else {
            pDs = (S.toi && lo((S.toi.Them || {}).DuAnId) === S.duAnId) ? $.Deferred().resolve(S.toi).promise() : cn("toi", { DuAnId: S.duAnId });
            pTk = $.Deferred().resolve(null).promise();
        }
        $.when(pDs, pTk, pTt, pKh).then(function (ds, tk, tt, k) {
            if (lan !== S.dangTai) return;
            S.tt[S.duAnId] = tt; S.kh[S.duAnId] = k;
            if (S.mode === "nv") S.toi = ds; else { S.ds = ds; S.tk = Array.isArray(tk) ? tk : null; }
            S.mo = moHinh(); veThe(); veSo(S.mo); veBang(); capNhatChan(); veBaoTuDong();
            if (S.tuDong && !S.baoTuan && !coDuLieu(S.mo)) timTuanGan();
        }, function (m) {
            if (lan !== S.dangTai) return;
            S.mo = null; veSo(null); veThe();
            rong(E(m || "Không tải được dữ liệu.") + "<small>Màn này dùng quyền chấm công dự án sẵn có — người lao động tự chấm / tự khai ở «Chấm công của tôi».</small>", "fas fa-lock");
            capNhatChan();
        });
    }

    /* 14/12/2026 — chủ dự án «Chấm công không có dữ liệu»: mặc định mở tuần hiện tại, đầu tuần thường chưa ai chấm → trống.
       Khi người dùng CHƯA tự chọn tuần (không có ?ngay=, chưa bấm đổi tuần) mà tuần này trống: tự mở tuần gần nhất có chấm công
       trong 8 tuần trước (cùng lệnh ds / dữ liệu «toi» sẵn có, không API mới) + dòng báo + nút «Về tuần này». */
    function coDuLieu(M) { return !!(M && M.nguoi.some(function (p) { return p.co || p.cho.length; })); }
    function timTuanGan() {
        var duAn = S.duAnId, dau = iso(S.tuan), p;
        function moiNhat(ds) { var m = ""; ((ds && ds.O) || []).forEach(function (o) { if ((so(o.TGian) || so(o.OT_TGian) || so(o.KLuong) || so(o.OT_KLuong)) && o.Ngay < dau && o.Ngay > m) m = o.Ngay; }); return m; }
        function khoang(k) { return sl("ds", { DuAnId: duAn, TuNgay: iso(cong(S.tuan, -28 * k)), DenNgay: iso(cong(S.tuan, -28 * (k - 1) - 1)) }).then(moiNhat, function () { return ""; }); }   // lệnh ds tối đa 31 ngày / lần
        if (S.mode === "ql") p = khoang(1).then(function (m) { return m || khoang(2); });
        else { var m = ""; ((S.toi || {}).DaDuyet || []).forEach(function (g) { if (g.Ngay < dau && g.Ngay > m) m = g.Ngay; }); p = $.Deferred().resolve(m).promise(); }
        p.then(function (m) {
            if (!m || duAn !== S.duAnId || !S.tuDong || iso(S.tuan) !== dau) return;
            S.baoTuan = soTuan(S.tuan); datTuan(ngayTu(m));
        });
    }
    function veBaoTuDong() {
        var b = q("cctTuDong");
        if (!b) { b = d.createElement("div"); b.id = "cctTuDong"; b.className = "cct-baotuan"; b.setAttribute("role", "status"); q("cctThe").parentNode.insertBefore(b, q("cctThe")); }
        if (!S.baoTuan) { b.hidden = true; return; }
        b.hidden = false;
        b.innerHTML = "<i class='fas fa-info-circle' aria-hidden='true'></i><span>Tuần " + S.baoTuan + " (tuần này) chưa có chấm công — đang xem <b>Tuần " + soTuan(S.tuan) + "</b>, tuần gần nhất có dữ liệu.</span>" +
            "<button type='button' class='btn btn-default' id='cctVeTuanNay'><i class='fas fa-calendar-day' aria-hidden='true'></i>Về tuần này</button>";
    }
    function chonTuan(dt) { S.tuDong = false; S.baoTuan = null; veBaoTuDong(); datTuan(dt); }   // người dùng tự đổi tuần → thôi tự tìm

    /* ---------- mô hình: người × việc của tuần ---------- */
    function moHinh() {
        var ngs = ngayTuan(), tu = ngs[0], den = ngs[6];
        var M = { nguoi: [], theoId: {}, viec: {}, viecDs: [], tong: { hc: 0, ot: 0 }, coKh: false, gioKh: 0, slPct: null };
        var ttd = S.tt[S.duAnId] || {}, kq = S.kh[S.duAnId];
        // hệ số chia kế hoạch theo tuần
        var bd = ngayTu(ttd.BatDau), kt = ngayTu(ttd.KetThuc), heSo = null;
        if (bd && kt && kt >= bd) {
            var tong = Math.round((kt - bd) / 86400000) + 1, a = bd > S.tuan ? bd : S.tuan, b = kt < cong(S.tuan, 6) ? kt : cong(S.tuan, 6);
            var trong = b >= a ? Math.round((b - a) / 86400000) + 1 : 0; heSo = trong / tong;
        }
        M.heSo = heSo; M.bd = bd; M.kt = kt;
        function viecCua(id, ten, dvt, theoGio) {
            var k = lo(id || ten); if (!M.viec[k]) { M.viec[k] = { k: k, ten: ten || "(việc)", dvt: dvt || "", theoGio: !!theoGio, slTt: 0, gio: 0, slKh: null, klKhDuAn: 0, klTtDuAn: 0, tienKh: 0, ngay: {} }; M.viecDs.push(M.viec[k]); }
            return M.viec[k];
        }
        function nguoiCua(id, ten, ma, cd) {
            var k = lo(id || ma || ten); if (!M.theoId[k]) { M.theoId[k] = { k: k, id: id, ten: ten || "", ma: ma || "", cd: cd || "", hc: 0, ot: 0, ngay: {}, viec: {}, cho: [], co: false }; M.nguoi.push(M.theoId[k]); }
            return M.theoId[k];
        }
        function ghi(p, v, ngay, hc, ot, kl, okl) {
            hc = so(hc); ot = so(ot); var slx = so(kl) + so(okl);
            p.hc += hc; p.ot += ot; M.tong.hc += hc; M.tong.ot += ot;
            p.ngay[ngay] = p.ngay[ngay] || { hc: 0, ot: 0, viec: [] }; p.ngay[ngay].hc += hc; p.ngay[ngay].ot += ot; p.ngay[ngay].viec.push({ v: v, hc: hc, ot: ot, sl: slx });
            var pv = p.viec[v.k] = p.viec[v.k] || { v: v, hc: 0, ot: 0, sl: 0, slKh: null };
            pv.hc += hc; pv.ot += ot; pv.sl += slx; v.slTt += slx; v.gio += hc + ot;
            v.ngay[ngay] = (v.ngay[ngay] || 0) + slx;
            if (hc || ot || slx) p.co = true;
        }
        // kế hoạch người × việc
        var khO = (kq && kq.O) || [], khNhap = {};
        khO.forEach(function (x) { if (x.CongViecId) khNhap[lo(x.CongViecId)] = x.Nhap; });
        if (S.mode === "ql" && S.ds) {
            var cvM = {}; (S.ds.CongViec || []).forEach(function (c) { cvM[lo(c.CongViecId)] = c; });
            (S.ds.Nguoi || []).forEach(function (n) { nguoiCua(n.NhanSuId, n.HoTen, n.MaNhanSu, n.VaiTro || tenKhoi(n.Khoi)); });
            (S.ds.O || []).forEach(function (o) {
                if (o.Ngay < tu || o.Ngay > den) return;
                var c = cvM[lo(o.CongViecId)] || {}, theoGio = khNhap[lo(o.CongViecId)] === "GIO";
                var v = viecCua(o.CongViecId, c.TenGoi, theoGio ? "giờ" : (c.DinhMuc || (c.TheoGio ? "giờ" : "")), theoGio);
                var p = nguoiCua(o.NhanSuId, "", "", "");
                // việc kế hoạch nhập theo giờ → sản lượng = giờ (như SOSANH: KlTT = TGian khi Nhap = GIO)
                if (theoGio) ghi(p, v, o.Ngay, o.TGian, o.OT_TGian, o.TGian, o.OT_TGian);
                else ghi(p, v, o.Ngay, o.TGian, o.OT_TGian, (o.KLuong == null && c.TheoGio) ? o.TGian : o.KLuong, (o.OT_KLuong == null && c.TheoGio) ? o.OT_TGian : o.OT_KLuong);
            });
            (S.tk || []).forEach(function (t) {
                if (!t.NhanSuId || t.Ngay < tu || t.Ngay > den || !(t.TrangThai === 0 || t.TrangThai === 2)) return;
                var p = M.theoId[lo(t.NhanSuId)] || nguoiCua(t.NhanSuId, t.HoTen, "", "");
                if (!p.ten) p.ten = t.HoTen || "";
                p.cho.push({ id: t.Id, ngay: t.Ngay, tt: t.TrangThai, canh: t.CanhBao, dong: t.Dong || [] });
            });
        } else if (S.mode === "nv" && S.toi) {
            var t0 = S.toi, cvT = {}; (t0.CongViec || []).forEach(function (c) { cvT[lo(c.TenGoi)] = c; });
            var p = nguoiCua("toi", t0.HoTen, t0.MaNV, "Của tôi");
            (t0.DaDuyet || []).forEach(function (g) {
                if (g.Ngay < tu || g.Ngay > den) return;
                var vs = g.Viec || [];
                if (!vs.length && (g.TGian || g.OT_TGian)) vs = [{ TenGoi: "(chưa gắn việc)", TGian: g.TGian, OT_TGian: g.OT_TGian, KLuong: g.KLuong }];
                vs.forEach(function (x) {
                    var c = cvT[lo(x.TenGoi)] || {}, theoGio = c.Id && khNhap[lo(c.Id)] === "GIO";
                    var v = viecCua(c.Id || x.TenGoi, x.TenGoi, theoGio ? "giờ" : (c.DonViTinh || ""), theoGio);
                    if (theoGio) ghi(p, v, g.Ngay, x.TGian, x.OT_TGian, x.TGian, x.OT_TGian); else ghi(p, v, g.Ngay, x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong);
                });
            });
            (t0.TuKhai || []).forEach(function (n) {
                if (n.Ngay < tu || n.Ngay > den || !(n.TrangThai === 0 || n.TrangThai === 2)) return;
                p.cho.push({ id: null, ngay: n.Ngay, tt: n.TrangThai, dong: n.Dong || [] });
            });
        }
        // gắn kế hoạch tuần
        var maToi = S.mode === "nv" && S.toi ? lo(S.toi.MaNV) : null, wTong = 0, wDat = 0;
        khO.forEach(function (x) {
            var klKh = so(x.KlKH); if (!x.CongViecId) return;
            if (maToi && lo(x.MaNhanSu) !== maToi) return;
            var theoGio = x.Nhap === "GIO";
            var v = M.viec[lo(x.CongViecId)] || (klKh ? viecCua(x.CongViecId, x.TenGoi, theoGio ? "giờ" : (x.DVT || ""), theoGio) : null);
            if (!v) return;
            v.klKhDuAn += klKh; v.klTtDuAn += so(x.KlTT); v.tienKh += so(x.TienKH);
            if (!klKh) return;
            M.coKh = true;
            if (heSo == null) return;
            var khT = klKh * heSo;
            v.slKh = (v.slKh || 0) + khT;
            if (theoGio) M.gioKh += khT;
            if (x.NhanSuId) {
                var p = M.theoId[lo(x.NhanSuId)] || (maToi ? M.theoId["toi"] : null);
                if (p) { var pv = p.viec[v.k] = p.viec[v.k] || { v: v, hc: 0, ot: 0, sl: 0, slKh: null }; pv.slKh = (pv.slKh || 0) + khT; }
            }
        });
        M.viecDs.forEach(function (v) {
            if (v.slKh > 0) { var wt = v.tienKh > 0 ? v.tienKh : 1; wTong += wt; wDat += wt * (v.slTt / v.slKh); }
        });
        M.slPct = wTong > 0 ? wDat / wTong * 100 : null;
        // sắp xếp: người có công / chờ trước, theo tên
        M.nguoi.forEach(function (p) { p.trang = p.cho.length ? "cho" : p.co ? "ok" : ""; });
        M.nguoi.sort(function (a, b) { var ra = (a.co || a.cho.length) ? 0 : 1, rb = (b.co || b.cho.length) ? 0 : 1; return ra - rb || (a.ten || "").localeCompare(b.ten || "", "vi"); });
        M.viecDs.sort(function (a, b) { return (a.ten || "").localeCompare(b.ten || "", "vi"); });
        return M;
    }
    function tenKhoi(k) { return { CHINHTHUC: "Nhân viên công ty", THOIVU: "Thời vụ", CTV: "Cộng tác viên", THUVIEC: "Thử việc" }[k] || (k || ""); }

    /* ---------- thẻ dự án + tổng hợp ---------- */
    function veSo(M) {
        q("cctSoTong").textContent = M ? fmt(M.tong.hc + M.tong.ot) : "—";
        q("cctSoHc").textContent = M ? fmt(M.tong.hc) : "—";
        q("cctSoOt").textContent = M ? fmt(M.tong.ot) : "—";
    }
    function veThe() {
        var host = q("cctThe"), x = S.tt[S.duAnId], da = S.duan.filter(function (z) { return lo(z.Id) === S.duAnId; })[0] || {}, M = S.mo;
        if (!S.duAnId) { host.hidden = true; return; }
        x = x || {};
        var ten = x.TenDuAn || da.TenDuAn || "", ma = x.MaDuAn || da.MaDuAn || "", n = soTuan(S.tuan);
        var anh = w.SBDuAnAnh ? w.SBDuAnAnh.html(S.duAnId, ma, { ten: ten }) : "<span class='cct-the-anh' aria-hidden='true'><i class='fas fa-project-diagram'></i></span>";
        var qr = w.SBChamNhanh && w.SBChamNhanh.qrNho ? w.SBChamNhanh.qrNho(S.duAnId) : "";
        var gd = x.BatDau || x.KetThuc ? (vn(x.BatDau) || "…").slice(0, 5) + " – " + (vn(x.KetThuc) || "…") : "Chưa nhập ngày bắt đầu / kết thúc";
        var khG = M && M.heSo != null && M.gioKh > 0 ? fmt(M.gioKh) + " giờ" : (M && M.coKh && M.heSo == null ? "— (thiếu giai đoạn)" : "—");
        var h = "<div class='cct-the-trai'>" + anh +
            "<div class='cct-the-tt'><div class='cct-the-ten' title='" + E(ma + " — " + ten) + "'>Dự án: <b>" + E(ten || ma) + "</b>" + (ma ? " <span class='cct-chip'>" + E(ma) + "</span>" : "") + "</div>" +
            "<dl><div><dt><i class='far fa-calendar-alt' aria-hidden='true'></i>Giai đoạn</dt><dd>" + E(gd) + "</dd></div>" +
            "<div><dt><i class='fas fa-user-tie' aria-hidden='true'></i>PM</dt><dd>" + E(x.ChuTri || "Chưa có chủ trì") + "</dd></div>" +
            "<div><dt><i class='far fa-clock' aria-hidden='true'></i>Kế hoạch tuần</dt><dd>" + E(khG) + "</dd></div></dl></div>" +
            (qr ? "<span class='cct-the-qr'>" + qr + "</span>" : "") + "</div>";
        // tổng hợp tuần
        var khGio = M && M.heSo != null ? M.gioKh : 0, thGio = M ? M.tong.hc + M.tong.ot : 0;
        var coGio = khGio > 0, chenh = coGio ? thGio - khGio : null, pct = coGio ? thGio / khGio * 100 : (M ? M.slPct : null);
        h += "<div class='cct-the-phai'><div class='cct-the-tieude'>Tổng hợp chấm công dự án (Tuần " + n + ")</div><div class='cct-the-so'>" +
            "<div><small>Kế hoạch</small><b>" + (coGio ? fmt(khGio) : "—") + "</b><em>giờ</em></div>" +
            "<div><small>Thực hiện</small><b>" + fmt(thGio) + "</b><em>giờ</em></div>" +
            "<div class='" + (chenh != null && chenh < 0 ? "am" : "") + "'><small>± Chênh lệch</small><b>" + (chenh == null ? "—" : (chenh > 0 ? "+" : "") + fmt(chenh)) + "</b><em>giờ</em></div>" +
            "<div><small>Tỷ lệ hoàn thành</small><b>" + (pct == null ? "—" : fmt(pct, 1) + "%") + "</b><em>" + (coGio ? "theo giờ" : pct == null ? "chưa có kế hoạch" : "theo sản lượng") + "</em></div></div>" +
            "<div class='cct-thanh-td' role='progressbar' aria-valuemin='0' aria-valuemax='100' aria-valuenow='" + Math.round(Math.min(100, pct || 0)) + "'><i class='" + (pct != null && pct < 90 ? "thap" : "") + "' style='width:" + Math.min(100, Math.max(0, pct || 0)) + "%'></i></div></div>";
        host.innerHTML = h; host.hidden = false;
    }

    /* ---------- bảng theo tab ---------- */
    function tyLe(tt, kh) {
        if (!(kh > 0)) return "<span class='cct-mo'>—</span>";
        var p = tt / kh * 100; return "<span class='cct-pct " + (p < 90 ? "thap" : p >= 100 ? "dat" : "") + "'>" + fmt(p, 1) + "%</span>";
    }
    function trangThai(p) {
        if (p.trang === "cho") return "<span class='cct-tt cho' title='" + E(p.cho.length + " ngày tự khai chờ quản lý xác nhận") + "'><i class='far fa-clock' aria-hidden='true'></i>Chờ xác nhận</span>";
        if (p.trang === "ok") return "<span class='cct-tt ok'><i class='fas fa-check-circle' aria-hidden='true'></i>Đã xác nhận</span>";
        return "<span class='cct-mo'>Chưa chấm</span>";
    }
    function nutXem(p) { return "<button type='button' class='cct-xem' data-xem='" + E(p.k) + "' title='Xem chi tiết từng ngày' aria-label='Xem chi tiết " + E(p.ten) + "'><i class='far fa-eye' aria-hidden='true'></i></button>"; }
    function oChon(p) {
        if (S.mode !== "ql" || !p.cho.length) return "";
        return "<input type='checkbox' class='cct-chon' data-chon='" + E(p.k) + "'" + (S.chon[p.k] ? " checked" : "") + " aria-label='Chọn " + E(p.ten) + " để xác nhận' />";
    }
    function bang(thead, tbody, tfoot) { return "<div class='cct-cuon'><table class='cct-tb'><thead>" + thead + "</thead><tbody>" + tbody + "</tbody>" + (tfoot ? "<tfoot>" + tfoot + "</tfoot>" : "") + "</table></div>"; }
    function veBang() {
        var M = S.mo, host = q("cctBang");
        if (!M) return;
        var ds = M.nguoi.filter(function (p) { return p.co || p.cho.length || S.tab === "ns"; });
        var n = soTuan(S.tuan), h = "";
        if (S.tab === "ct") {
            if (!ds.length) return rong("Tuần " + n + " chưa có chấm công ở dự án này." + (S.mode === "ql" ? "<small>Bấm «Thêm ngày chấm công» để nhập giờ / sản lượng cho cả tổ.</small>" : "<small>Bấm «Thêm ngày chấm công» để tự chấm / tự khai — quản lý sẽ xác nhận.</small>"));
            var b = [], stt = 0, slTong = 0, khTong = 0;
            ds.forEach(function (p) {
                stt++;
                var vs = Object.keys(p.viec).map(function (k) { return p.viec[k]; }).filter(function (x) { return x.hc || x.ot || x.sl || x.slKh; });
                if (!vs.length) vs = [null];
                vs.forEach(function (x, i) {
                    var dau = i === 0, rs = dau && vs.length > 1 ? " rowspan='" + vs.length + "'" : "";
                    if (x) { slTong += x.sl; khTong += x.slKh || 0; }
                    b.push("<tr class='" + (dau ? "dau-nguoi" : "") + (p.trang === "cho" ? " cho" : "") + "'>" +
                        (dau ? "<td" + rs + " class='c-stt'>" + oChon(p) + "<span>" + stt + "</span></td>" +
                            "<td" + rs + " class='c-ns'><b>" + E(p.ten || "(chưa có tên)") + "</b>" + (p.ma ? "<small>" + E(p.ma) + "</small>" : "") + "</td>" +
                            "<td" + rs + " class='c-cd'>" + E(p.cd || "—") + "</td>" +
                            "<td" + rs + " class='so'>" + f0(p.hc) + canhHc(p) + "</td><td" + rs + " class='so ot'>" + f0(p.ot) + "</td><td" + rs + " class='so dam'>" + f0(p.hc + p.ot) + "</td>" : "") +
                        (x ? "<td class='c-cv'>" + E(x.v.ten) + "</td><td class='c-dvt'>" + E(x.v.dvt || "—") + "</td><td class='so'>" + (x.slKh != null ? fmt(x.slKh) : "<span class='cct-mo'>—</span>") + "</td><td class='so'>" + f0(x.sl) + "</td><td class='so'>" + tyLe(x.sl, x.slKh) + "</td>"
                            : "<td colspan='5' class='cct-mo'>Tự khai chưa ghi việc</td>") +
                        (dau ? "<td" + rs + " class='c-tt'>" + trangThai(p) + "</td><td" + rs + " class='c-xem'>" + nutXem(p) + "</td>" : "") + "</tr>");
                });
            });
            var foot = "<tr><td colspan='3'><b>Tổng cộng dự án (Tuần " + n + ")</b></td><td class='so'>" + fmt(M.tong.hc) + "</td><td class='so ot'>" + fmt(M.tong.ot) + "</td><td class='so dam'>" + fmt(M.tong.hc + M.tong.ot) + "</td>" +
                "<td colspan='2'><b>Tổng sản lượng</b> <small class='cct-mo'>(cộng mọi đơn vị)</small></td><td class='so'>" + (khTong ? fmt(khTong) : "—") + "</td><td class='so'>" + fmt(slTong) + "</td><td class='so'>" + tyLe(slTong, khTong) + "</td><td colspan='2'></td></tr>";
            h = bang("<tr><th rowspan='2' class='c-stt'>" + (S.mode === "ql" && ds.some(function (p) { return p.cho.length; }) ? "<input type='checkbox' class='cct-chon-het' aria-label='Chọn mọi người chờ xác nhận' />" : "") + "STT</th><th rowspan='2'>Nhân sự</th><th rowspan='2'>Chức danh</th>" +
                "<th rowspan='2' class='so'>Công HC<small>(giờ)</small></th><th rowspan='2' class='so ot'>Công OT<small>(giờ)</small></th><th rowspan='2' class='so'>Tổng giờ</th>" +
                "<th colspan='5' class='nhom'>Sản phẩm thực hiện</th><th rowspan='2'>Trạng thái</th><th rowspan='2' class='c-xem'><span class='sr-only'>Xem</span></th></tr>" +
                "<tr><th>Công việc</th><th>ĐVT</th><th class='so'>SL kế hoạch</th><th class='so'>SL thực hiện</th><th class='so'>Tỷ lệ %</th></tr>", b.join(""), foot);
        } else if (S.tab === "ns") {
            var ng = ngayTuan(), b2 = [], st2 = 0;
            if (!ds.length) return rong("Dự án chưa có người lao động trong tuần " + n + ".");
            ds.forEach(function (p) {
                st2++;
                var soNgay = ng.filter(function (x) { var g = p.ngay[x]; return g && (g.hc || g.ot); }).length;
                var vuot = ng.filter(function (x) { return p.ngay[x] && p.ngay[x].hc > 8; }).length;
                b2.push("<tr class='" + (p.trang === "cho" ? "cho" : "") + "'><td class='c-stt'>" + oChon(p) + "<span>" + st2 + "</span></td><td class='c-ns'><b>" + E(p.ten) + "</b>" + (p.ma ? "<small>" + E(p.ma) + "</small>" : "") + "</td><td class='c-cd'>" + E(p.cd || "—") + "</td>" +
                    ng.map(function (x) { var g = p.ngay[x]; return "<td class='so ngay" + (g && g.hc > 8 ? " vuot" : "") + "'>" + (g && (g.hc || g.ot) ? fmt(g.hc) + (g.ot ? "<small class='ot'>+" + fmt(g.ot) + "</small>" : "") : "<span class='cct-mo'>·</span>") + "</td>"; }).join("") +
                    "<td class='so'>" + soNgay + "</td><td class='so'>" + f0(p.hc) + "</td><td class='so ot'>" + f0(p.ot) + "</td><td class='so dam'>" + f0(p.hc + p.ot) + "</td>" +
                    "<td class='so'>" + (vuot ? "<span class='cct-pct thap' title='Ngày ghi Công HC trên 8 giờ — phần vượt nên chuyển sang OT'>" + vuot + "</span>" : "<span class='cct-mo'>0</span>") + "</td><td class='c-tt'>" + trangThai(p) + "</td><td class='c-xem'>" + nutXem(p) + "</td></tr>");
            });
            h = bang("<tr><th class='c-stt'>STT</th><th>Nhân sự</th><th>Chức danh</th>" + ng.map(function (x, i) { return "<th class='so ngay'>" + THU[i] + "<small>" + vn(x).slice(0, 5) + "</small></th>"; }).join("") +
                "<th class='so'>Ngày công</th><th class='so'>HC</th><th class='so ot'>OT</th><th class='so'>Tổng giờ</th><th class='so'>Ngày HC &gt; 8h</th><th>Trạng thái</th><th class='c-xem'><span class='sr-only'>Xem</span></th></tr>", b2.join(""),
                "<tr><td colspan='3'><b>Tổng cộng (Tuần " + n + ")</b></td>" + ng.map(function (x) { var t = 0; M.nguoi.forEach(function (p) { var g = p.ngay[x]; if (g) t += g.hc + g.ot; }); return "<td class='so'>" + (t ? fmt(t) : "") + "</td>"; }).join("") +
                "<td></td><td class='so'>" + fmt(M.tong.hc) + "</td><td class='so ot'>" + fmt(M.tong.ot) + "</td><td class='so dam'>" + fmt(M.tong.hc + M.tong.ot) + "</td><td colspan='3'></td></tr>") +
                "<p class='cct-chuthich'>Ô ngày: Công HC <small class='ot'>+OT</small> (giờ). Ô tô cam: Công HC trên 8 giờ trong ngày.</p>";
        } else if (S.tab === "kh") {
            var vs2 = M.viecDs.filter(function (v) { return v.slTt || v.slKh || v.klKhDuAn; });
            var ghiChuKh = !S.kh[S.duAnId] ? "Không đọc được dự trù (cần quyền Xem «Chi phí dự án») — chỉ hiện số thực hiện." :
                M.heSo == null ? "Dự án chưa nhập ngày bắt đầu / kết thúc nên không chia được kế hoạch theo tuần." :
                "Kế hoạch tuần = khối lượng dự trù người × việc × (" + Math.round(M.heSo * 10000) / 100 + "% — số ngày của tuần nằm trong giai đoạn " + vn(S.tt[S.duAnId].BatDau) + " → " + vn(S.tt[S.duAnId].KetThuc) + ").";
            if (!vs2.length) return rong("Chưa có kế hoạch hay chấm công để so sánh trong tuần " + n + ".<small>" + E(ghiChuKh) + " Dự trù lập ở «Kế hoạch chi phí dự án» → «Dự trù công việc &amp; kinh phí».</small>");
            h = bang("<tr><th>Công việc</th><th>ĐVT</th><th class='so'>KH tuần</th><th class='so'>Thực hiện tuần</th><th class='so'>± Chênh lệch</th><th class='so'>Tỷ lệ %</th><th class='so'>KH cả dự án</th><th class='so'>Luỹ kế thực hiện</th><th class='so'>% luỹ kế</th></tr>",
                vs2.map(function (v) {
                    var ch = v.slKh != null ? v.slTt - v.slKh : null;
                    return "<tr><td class='c-cv'>" + E(v.ten) + "</td><td class='c-dvt'>" + E(v.dvt || "—") + "</td><td class='so'>" + (v.slKh != null ? fmt(v.slKh) : "—") + "</td><td class='so'>" + f0(v.slTt) + "</td>" +
                        "<td class='so" + (ch != null && ch < 0 ? " am" : "") + "'>" + (ch == null ? "—" : (ch > 0 ? "+" : "") + fmt(ch)) + "</td><td class='so'>" + tyLe(v.slTt, v.slKh) + "</td>" +
                        "<td class='so'>" + (v.klKhDuAn ? fmt(v.klKhDuAn) : "—") + "</td><td class='so'>" + (v.klTtDuAn ? fmt(v.klTtDuAn) : "—") + "</td><td class='so'>" + tyLe(v.klTtDuAn, v.klKhDuAn) + "</td></tr>";
                }).join("")) + "<p class='cct-chuthich'>" + E(ghiChuKh) + " Luỹ kế = toàn bộ chấm công đã có của dự án (cùng số «So với kế hoạch» màn Kế hoạch chi phí).</p>";
        } else {
            var ng2 = ngayTuan(), vs3 = M.viecDs.filter(function (v) { return v.slTt; });
            if (!vs3.length) return rong("Tuần " + n + " chưa có sản lượng thực hiện.");
            h = bang("<tr><th>Công việc</th><th>ĐVT</th>" + ng2.map(function (x, i) { return "<th class='so ngay'>" + THU[i] + "<small>" + vn(x).slice(0, 5) + "</small></th>"; }).join("") + "<th class='so'>Cộng tuần</th><th class='so'>KH tuần</th><th class='so'>Tỷ lệ %</th></tr>",
                vs3.map(function (v) {
                    return "<tr><td class='c-cv'>" + E(v.ten) + "</td><td class='c-dvt'>" + E(v.dvt || "—") + "</td>" + ng2.map(function (x) { return "<td class='so ngay'>" + (v.ngay[x] ? fmt(v.ngay[x]) : "<span class='cct-mo'>·</span>") + "</td>"; }).join("") +
                        "<td class='so dam'>" + fmt(v.slTt) + "</td><td class='so'>" + (v.slKh != null ? fmt(v.slKh) : "—") + "</td><td class='so'>" + tyLe(v.slTt, v.slKh) + "</td></tr>";
                }).join(""));
        }
        host.innerHTML = h;
        try { w.dispatchEvent(new Event("resize")); } catch (e) { }
    }
    function canhHc(p) {
        var v = Object.keys(p.ngay).filter(function (x) { return p.ngay[x].hc > 8; }).length;
        return v ? " <i class='fas fa-exclamation-triangle cct-canh' title='" + v + " ngày ghi Công HC trên 8 giờ — phần vượt nên tính vào OT' aria-label='Có ngày HC trên 8 giờ'></i>" : "";
    }

    /* ---------- chân: nháp / gửi / thêm ngày ---------- */
    function khoaNhap() { return KH_NHAP_KEY + S.mode + ":" + S.duAnId + ":" + tuNgay(); }
    function docNhap() { try { return JSON.parse(localStorage.getItem(khoaNhap()) || "{}") || {}; } catch (e) { return {}; } }
    function soChon() { return S.mo ? S.mo.nguoi.filter(function (p) { return S.chon[p.k] && p.cho.length; }) : []; }
    function capNhatChan() {
        var gui = q("cctGui"), nhap = q("cctNhap"), them = q("cctThemNgay"), vt = q("cctVaiTro");
        var coDa = !!S.duAnId;
        them.disabled = !coDa && S.mode === "ql";
        if (S.mode === "ql") {
            var n = soChon().length, cho = S.mo ? S.mo.nguoi.filter(function (p) { return p.cho.length; }).length : 0;
            gui.querySelector("span").textContent = n ? "Xác nhận đã chọn (" + n + ")" : cho ? "Xác nhận tuần (" + cho + " người chờ)" : "Không có dòng chờ xác nhận";
            gui.disabled = !cho; gui.title = "Xác nhận các ngày tự khai đang chờ của tuần (lệnh duyệt sẵn có — ghi lịch sử, chi phí dự án cập nhật)";
            nhap.hidden = false; nhap.title = "Lưu tạm trên máy này các dòng đã chọn — chưa gửi đi, mở lại tuần này vẫn còn";
            them.title = "Nhập giờ / sản lượng cho cả tổ trong tuần (Nhập nhanh sản lượng)";
            vt.hidden = false; vt.innerHTML = "<i class='fas fa-user-shield' aria-hidden='true'></i>Quản lý chấm công";
        } else {
            gui.querySelector("span").textContent = "Gửi quản lý xác nhận"; gui.disabled = !coDa;
            gui.title = "Tự chấm / tự khai sản phẩm ở trang «Chấm công của tôi» — số ghi ngay vào bảng công, chờ quản lý xác nhận";
            nhap.hidden = true;   // người lao động: trang tự khai không có nháp (gửi là ghi luôn, quản lý xem xét)
            them.title = "Tự chấm công / khai sản phẩm một ngày (trang «Chấm công của tôi»)";
            vt.hidden = !S.mode; vt.innerHTML = "<i class='fas fa-user' aria-hidden='true'></i>Của tôi";
        }
    }
    function moToi() {
        hop("Chấm công của tôi", "<iframe class='cct-iframe' title='Chấm công của tôi' src='/ChamCongNhanVien/Qr?toi=1'></iframe>",
            [], { rong: true, khiDong: function () { S.toi = null; taiDuLieu(); } });
    }
    function moNhapNhanh() {
        if (!S.duAnId) return bao(false, "Chọn dự án trước.");
        var hn = iso(new Date()), den = denNgay() > hn ? hn : denNgay();
        if (tuNgay() > hn) return bao(false, "Tuần này chưa đến — chọn tuần hiện tại hoặc tuần trước.");
        var f = function () { w.SBSanLuongNhanh.mo({ duAnId: S.duAnId, ngay: den, tuNgay: tuNgay(), denNgay: den, khiDong: function () { taiDuLieu(); } }); };
        if (w.SBSanLuongNhanh) f(); else $.ajax({ url: "/js/sb-sanluong-nhanh.js?v=1313av", dataType: "script", cache: true }).then(f, function () { bao(false, "Không tải được chức năng Nhập nhanh sản lượng."); });
    }
    function xacNhan(ds) {
        var ids = []; ds.forEach(function (p) { p.cho.forEach(function (c) { if (c.id) ids.push(c.id); }); });
        if (!ids.length) return bao(false, "Không có ngày tự khai chờ xác nhận.");
        var ten = ds.map(function (p) { return "<li><b>" + E(p.ten) + "</b> — " + p.cho.length + " ngày (" + p.cho.map(function (c) { return vn(c.ngay).slice(0, 5); }).join(", ") + ")</li>"; }).join("");
        hop("Xác nhận chấm công", "<p>Xác nhận <b>" + ids.length + "</b> ngày tự khai của <b>" + ds.length + "</b> người ở tuần " + soTuan(S.tuan) + ":</p><ul class='cct-ds'>" + ten + "</ul>" +
            "<p class='cct-mo'>Số tự khai đã nằm trong bảng công; xác nhận chỉ chốt ngày đó là đúng (lệnh duyệt sẵn có, có lịch sử). Muốn sửa số trước → «Sửa ở Nhập nhanh».</p>",
            [{ t: "Xác nhận", c: "btn-primary", f: function (dong, nut) {
                nut.disabled = true;
                cn("tk-duyet", { DuAnId: S.duAnId, Ids: ids }).then(function (r) {
                    dong(); S.chon = {}; luuNhap(true);
                    bao(true, "Đã xác nhận " + ((r && r.SoDuyet) || ids.length) + " ngày" + (r && r.SoBoQua ? " · " + r.SoBoQua + " ngày bỏ qua (người mới chưa duyệt hồ sơ — duyệt ở «Cần xử lý»)" : "") + ".");
                    taiDuLieu();
                }, function (m) { nut.disabled = false; bao(false, m); });
            } }]);
    }
    function luuNhap(im) {
        var g = docNhap(); g.chon = S.chon; g.luc = new Date().toISOString();
        try { localStorage.setItem(khoaNhap(), JSON.stringify(g)); if (!im) bao(true, "Đã lưu nháp trên máy này (" + soChon().length + " người đã chọn) — chưa gửi đi."); }
        catch (e) { if (!im) bao(false, "Trình duyệt không cho lưu nháp."); }
    }

    /* ---------- xem chi tiết một người ---------- */
    function xemNguoi(k) {
        var M = S.mo, p = M && M.theoId[k]; if (!p) return;
        var ng = ngayTuan(), dong = [];
        ng.forEach(function (x, i) {
            var g = p.ngay[x], cho = p.cho.filter(function (c) { return c.ngay === x; })[0];
            if (!g && !cho) return;
            var vs = g ? g.viec : [];
            if (!vs.length) dong.push("<tr><td>" + THU[i] + " " + vn(x).slice(0, 5) + "</td><td colspan='4' class='cct-mo'>Tự khai chưa ghi việc</td><td>" + (cho ? "<span class='cct-tt cho'>Chờ</span>" : "") + "</td></tr>");
            vs.forEach(function (z, j) {
                dong.push("<tr>" + (j === 0 ? "<td rowspan='" + vs.length + "'>" + THU[i] + " " + vn(x).slice(0, 5) + (g.hc > 8 ? " <i class='fas fa-exclamation-triangle cct-canh' title='Công HC trên 8 giờ'></i>" : "") + "</td>" : "") +
                    "<td>" + E(z.v.ten) + "</td><td class='so'>" + f0(z.hc) + "</td><td class='so ot'>" + f0(z.ot) + "</td><td class='so'>" + f0(z.sl) + " <small class='cct-mo'>" + E(z.v.dvt) + "</small></td>" +
                    (j === 0 ? "<td rowspan='" + vs.length + "'>" + (cho ? "<span class='cct-tt cho'><i class='far fa-clock' aria-hidden='true'></i>Chờ</span>" + (cho.canh ? "<small class='cct-mo d-block'>" + E(cho.canh) + "</small>" : "") : "<span class='cct-tt ok'><i class='fas fa-check' aria-hidden='true'></i>Đã xác nhận</span>") + "</td>" : "") + "</tr>");
            });
        });
        var nut = [];
        if (S.mode === "ql") {
            nut.push({ t: "Sửa ở Nhập nhanh", c: "btn-default", f: function (dong) { dong(); moNhapNhanh(); } });
            if (p.cho.length) {
                nut.push({ t: "Trả lại", c: "btn-default", f: function (dong) { dong(); traLai(p); } });
                nut.push({ t: "Xác nhận " + p.cho.length + " ngày", c: "btn-primary", f: function (dong) { dong(); xacNhan([p]); } });
            }
        } else nut.push({ t: "Tự chấm / tự khai", c: "btn-primary", f: function (dong) { dong(); moToi(); } });
        hop(E(p.ten) + " — Tuần " + soTuan(S.tuan),
            "<div class='cct-xem-dau'><span><small>Công HC</small><b>" + fmt(p.hc) + "</b></span><span class='ot'><small>Công OT</small><b>" + fmt(p.ot) + "</b></span><span><small>Tổng giờ</small><b>" + fmt(p.hc + p.ot) + "</b></span><span>" + trangThai(p) + "</span></div>" +
            (dong.length ? bang("<tr><th>Ngày</th><th>Công việc</th><th class='so'>HC</th><th class='so ot'>OT</th><th class='so'>Sản lượng</th><th>Trạng thái</th></tr>", dong.join("")) : "<div class='cct-rong nho'>Chưa có chấm công trong tuần.</div>"), nut);
    }
    function traLai(p) {
        var ids = p.cho.map(function (c) { return c.id; }).filter(Boolean);
        hop("Trả lại tự khai — " + E(p.ten), "<label for='cctLyDo'>Lý do trả lại (người lao động thấy lý do này)</label><textarea id='cctLyDo' class='form-control' rows='3' maxlength='300'></textarea>" +
            "<p class='cct-mo'>Số đã tự ghi vào bảng công của " + ids.length + " ngày sẽ được hoàn lại (ô quản lý đã sửa giữ nguyên) — lệnh sẵn có «tk-tuchoi», có lịch sử.</p>",
            [{ t: "Trả lại", c: "btn-danger", f: function (dong, nut) {
                var ld = ($("#cctLyDo").val() || "").trim(); if (!ld) { bao(false, "Nhập lý do trả lại."); return; }
                nut.disabled = true;
                cn("tk-tuchoi", { DuAnId: S.duAnId, Ids: ids, LyDo: ld }).then(function () { dong(); bao(true, "Đã trả lại " + ids.length + " ngày."); taiDuLieu(); }, function (m) { nut.disabled = false; bao(false, m); });
            } }]);
    }

    /* ---------- hộp thoại chung (✕ · Esc · bấm nền) ---------- */
    function hop(tieuDe, than, nut, tc) {
        tc = tc || {};
        var nen = d.createElement("div"); nen.className = "cct-nen"; nen.setAttribute("role", "presentation");
        nen.innerHTML = "<div class='cct-hop" + (tc.rong ? " rong" : "") + "' role='dialog' aria-modal='true' aria-label='" + E(String(tieuDe).replace(/<[^>]+>/g, "")) + "'>" +
            "<div class='cct-hop-dau'><b>" + tieuDe + "</b><button type='button' class='cct-hop-x' title='Đóng (Esc)' aria-label='Đóng'>✕</button></div>" +
            "<div class='cct-hop-than'>" + than + "</div>" + (nut && nut.length ? "<div class='cct-hop-chan sb-hang-nut'></div>" : "") + "</div>";
        d.body.appendChild(nen);
        var daDong = false;
        function dong() { if (daDong) return; daDong = true; d.removeEventListener("keydown", phim, true); nen.remove(); if (tc.khiDong) tc.khiDong(); }
        function phim(e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } }
        d.addEventListener("keydown", phim, true);
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) dong(); });
        nen.querySelector(".cct-hop-x").addEventListener("click", dong);
        var chan = nen.querySelector(".cct-hop-chan");
        (nut || []).forEach(function (b) {
            var x = d.createElement("button"); x.type = "button"; x.className = "btn " + (b.c || "btn-default"); x.textContent = b.t;
            x.addEventListener("click", function () { b.f(dong, x); }); chan.appendChild(x);
        });
        var f = nen.querySelector("textarea, .cct-hop-chan .btn-primary, .cct-hop-x"); if (f) setTimeout(function () { f.focus(); }, 30);
        return dong;
    }

    /* ---------- sự kiện ---------- */
    function ganSuKien() {
        $("#cctTuanLui").on("click", function () { chonTuan(cong(S.tuan, -7)); });
        $("#cctTuanToi").on("click", function () { chonTuan(cong(S.tuan, 7)); });
        $("#cctTuanNhan").on("click", function (e) { e.stopPropagation(); var p = q("cctTuanChon"); p.hidden = !p.hidden; this.setAttribute("aria-expanded", String(!p.hidden)); });
        $("#cctTuanNay").on("click", function () { q("cctTuanChon").hidden = true; chonTuan(new Date()); });
        $("#cctMan").on("click", "#cctVeTuanNay", function () { chonTuan(new Date()); });
        $("#cctNgay").on("change", function () { var x = ngayTu(this.value); if (x) { q("cctTuanChon").hidden = true; q("cctTuanNhan").setAttribute("aria-expanded", "false"); chonTuan(x); } });
        $(d).on("mousedown.cct", function (e) {
            if (!$(e.target).closest("#cctTuanChon, #cctTuanNhan, .k-animation-container, .k-calendar-container").length) { q("cctTuanChon").hidden = true; q("cctTuanNhan").setAttribute("aria-expanded", "false"); }
            if (!$(e.target).closest("#cctMenu, #cctThem").length) { q("cctMenu").hidden = true; q("cctThem").setAttribute("aria-expanded", "false"); }
        });
        $(d).on("keydown.cct", function (e) {
            if (e.key === "Escape") { q("cctTuanChon").hidden = true; q("cctMenu").hidden = true; }
            if (e.altKey && (e.key === "ArrowLeft" || e.key === "ArrowRight") && !$(e.target).is("input, textarea, select")) { e.preventDefault(); chonTuan(cong(S.tuan, e.key === "ArrowLeft" ? -7 : 7)); }
        });
        $("#cctDuAn").on("change", function () { S.duAnId = lo(this.value); if (S.tuDong) { S.baoTuan = null; veBaoTuDong(); datTuan(new Date(), true); } nhoUrl(); taiDuLieu(); });
        $("#cctTabs").on("click", "[data-tab]", function () {
            S.tab = this.getAttribute("data-tab");
            $("#cctTabs [data-tab]").each(function () { var on = this.getAttribute("data-tab") === S.tab; this.classList.toggle("on", on); this.setAttribute("aria-selected", String(on)); });
            try { localStorage.setItem("sbcct-tab", S.tab); } catch (e) { }
            veBang();
        });
        $("#cctBang").on("click", "[data-xem]", function () { xemNguoi(this.getAttribute("data-xem")); })
            .on("change", ".cct-chon", function () { var k = this.getAttribute("data-chon"); if (this.checked) S.chon[k] = 1; else delete S.chon[k]; $(".cct-chon[data-chon='" + k + "']").prop("checked", this.checked); capNhatChan(); })
            .on("change", ".cct-chon-het", function () { var c = this.checked; S.chon = {}; if (c && S.mo) S.mo.nguoi.forEach(function (p) { if (p.cho.length) S.chon[p.k] = 1; }); $(".cct-chon").prop("checked", c); capNhatChan(); });
        $("#cctThem").on("click", function (e) { e.stopPropagation(); var m = q("cctMenu"); m.hidden = !m.hidden; this.setAttribute("aria-expanded", String(!m.hidden)); });
        $("#cctLkNhanh").on("click", function () { q("cctMenu").hidden = true; moNhapNhanh(); });
        $("#cctTaiLai").on("click", function () { q("cctMenu").hidden = true; S.tt = {}; S.kh = {}; S.toi = null; taiDuLieu(); });
        $("#cctLkGoc").on("click", function () { if (S.duAnId) this.href = "/ChamCongNhanSuDuAn/Index?duAnId=" + encodeURIComponent(S.duAnId); });
        $("#cctThemNgay").on("click", function () { if (S.mode === "ql") moNhapNhanh(); else moToi(); });
        $("#cctNhap").on("click", function () { luuNhap(false); });
        $("#cctGui").on("click", function () {
            if (S.mode !== "ql") return moToi();
            var ds = soChon(); if (!ds.length && S.mo) ds = S.mo.nguoi.filter(function (p) { return p.cho.length; });
            xacNhan(ds);
        });
    }

    function batDau() {
        var u = new URLSearchParams(location.search), ng = ngayTu(u.get("ngay"));
        try { var t = localStorage.getItem("sbcct-tab"); if (/^(ct|ns|kh|sl)$/.test(t || "")) S.tab = t; } catch (e) { }
        $("#cctTabs [data-tab]").each(function () { var on = this.getAttribute("data-tab") === S.tab; this.classList.toggle("on", on); this.setAttribute("aria-selected", String(on)); });
        ganSuKien();
        S.tuDong = !ng;   // không có ?ngay= → được tự tìm tuần gần nhất có dữ liệu
        datTuan(ng || new Date(), true);
        taiDuAn().then(function () { veDuAn(); capNhatChan(); nhoUrl(); taiDuLieu(); });
    }
    w.SBChamCongTuan = { taiLai: function () { taiDuLieu(); } };
    $(batDau);
})(window, document, window.jQuery);
