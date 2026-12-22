/* =====================================================================================================================
   14/12/2026 — PHẢN HỒI KHI CỘNG ĐIỂM KPI / ĐIỂM TÍCH LUỸ (kpiRewardNotifier) — dùng lại SBHieuUng (sb-hieuung.js/.css), không thư viện ngoài.
   window.SBKpiThuong / window.triggerKpiRewardFeedback(ev):
     ev = { cap: 1|2|3, diem, loai: "tichluy"|"kpi", lyDo, nhom, tong, mucTieu, el, khoa, chu }
     Cấp 1 (cộng nhỏ hằng ngày): toast nhỏ góc dưới phải 3,5s (rê chuột giữ lại) «+5 điểm tích luỹ • lý do → Tổng: 85»; huy hiệu điểm
           đang hiện thì số chạy 600ms + viền sáng nhẹ. Cộng liên tiếp trong 2 giây → gộp MỘT toast «+15 điểm tích luỹ từ 3 …».
     Cấp 2 (cột mốc — chủ dự án chọn: điểm tháng đạt ngưỡng xếp loại cao nhất của thang điểm hiện hành, ~105): pháo giấy cục bộ 1,8s
           bắn từ huy hiệu 🏅 / thẻ KPI, huy hiệu chuyển xanh lá → hổ phách, toast hổ phách «Chúc mừng! …». Mỗi khoá chỉ mừng một lần.
     Cấp 3 (thưởng nóng / ghi nhận): chuông (sp_DIEMTHANG_ChamTay gửi loại GHINHAN, thẻ chuông nổi bật — site.js) + huy hiệu 🏅
           sáng + chấm «mới» tới khi bấm xem. Không toast riêng (tránh hai chỗ báo cùng một việc). Bảng tin nội bộ: chưa có.
   Không modal, không âm thanh, không lấy focus; tắt chuyển động khi máy đặt «giảm chuyển động» (SBHieuUng tự xử lý).
   Nguồn dữ liệu: điểm được máy chủ tính lại khi gọi /ThongTinNhanSu/DtApi/cua-toi (huy hiệu header, Header/Default.cshtml).
     Header phát sự kiện «sb:diemcuatoi» (detail = dữ liệu cua-toi) → nhanDuLieu so với ảnh chụp lần trước (localStorage theo tài khoản)
     → phát cấp 1/2/3. Lần đầu trên máy chỉ ghi ảnh chụp, không báo.
   Gọi kiểm lại ngay sau hành động có thể làm đổi điểm: SBKpiThuong.kiemTra() (gộp 2s, tối thiểu 30s/lần) — tự gắn với
     sb:qlcvDaLuu (lưu popup công việc) + ajax ghi giờ / hoàn thành / xác nhận / duyệt ở QLCV; màn khác có thể phát sự kiện DOM «sb:diemDoi».
   ===================================================================================================================== */
(function (w) {
    "use strict";
    if (w.SBKpiThuong) return;
    var d = w.document, HU = function () { return w.SBHieuUng; };
    var GOP_MS = 2000, GOP_TOI_DA = 4000, TOAST_MS = 3500;
    function so(v, le) { return (+v || 0).toLocaleString("vi-VN", { maximumFractionDigits: le == null ? 0 : le }); }
    function json(v) { if (typeof v === "string") { try { return JSON.parse(v); } catch (e) { return null; } } return v || null; }
    function lay(k) { try { return JSON.parse(localStorage.getItem(k) || "null"); } catch (e) { return null; } }
    function ghi(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) { } }
    function dangHien(el) { if (!el || !el.isConnected) return false; var r = el.getBoundingClientRect(); return r.width > 0 && r.height > 0 && r.bottom > 0 && r.top < w.innerHeight; }
    // Huy hiệu điểm đang thấy trên màn: nút 🏅 (khung mới), huy hiệu header cũ, và mọi phần tử tự khai báo data-kpi-diem="tichluy|kpi"
    function huyHieu(loai) {
        var l = [];
        if (loai !== "kpi") { var a = d.querySelector("#sbkKpiNut .sbk-kpi__so"), b = d.querySelector("#sbHdrDiem .sb-hdr-diem__so"); if (a) l.push(a); if (b) l.push(b); }
        Array.prototype.forEach.call(d.querySelectorAll("[data-kpi-diem]"), function (x) { if ((x.getAttribute("data-kpi-diem") || "tichluy") === (loai || "tichluy")) l.push(x); });
        return l.filter(dangHien);
    }
    function nguonPhao() { var c = [d.getElementById("sbkKpiNut"), d.getElementById("sbHdrDiem"), d.querySelector("[data-kpi-thanh]")]; for (var i = 0; i < c.length; i++) if (dangHien(c[i])) return c[i]; return null; }
    function sang(el) { if (!el) return; el.classList.remove("sbkt-sang"); void el.offsetWidth; el.classList.add("sbkt-sang"); setTimeout(function () { el.classList.remove("sbkt-sang"); }, 1300); }
    function chayHuyHieu(loai, tong, cu) {
        if (tong == null) return;
        huyHieu(loai).forEach(function (x) {
            var h = HU(); if (h) h.so(x, tong, { ms: 600, tu: cu != null ? cu : undefined }); else x.textContent = so(tong);
            sang(x);
        });
    }

    /* ---------- Cấp 1: gộp trong 2 giây ---------- */
    var hang = [], henGop = 0, batDauGop = 0;
    function capMot(ev) {
        hang.push(ev);
        var nay = Date.now(); if (!batDauGop) batDauGop = nay;
        clearTimeout(henGop);
        henGop = setTimeout(xa, Math.max(0, Math.min(GOP_MS, batDauGop + GOP_TOI_DA - nay)));
    }
    function xa() {
        var ds = hang; hang = []; batDauGop = 0; if (!ds.length) return;
        var nhom = {};
        ds.forEach(function (e) { var k = e.loai === "kpi" ? "kpi" : "tichluy"; (nhom[k] = nhom[k] || []).push(e); });
        Object.keys(nhom).forEach(function (k) {
            var l = nhom[k], tong = 0, cuoi = l[l.length - 1], dau = l[0], ten = k === "kpi" ? "điểm KPI tháng" : "điểm tích luỹ";
            l.forEach(function (e) { tong += +e.diem || 0; });
            if (!(tong > 0)) return;
            var chu = "+" + so(tong, 2) + " " + ten, phu;
            if (l.length > 1) {
                var cungNhom = l.every(function (e) { return e.nhom && e.nhom === dau.nhom; });
                chu += " từ " + l.length + " " + (cungNhom ? dau.nhom : "lần ghi nhận");
            } else if (dau.lyDo) chu += " • " + dau.lyDo;
            if (cuoi.tong != null) phu = "→ Tổng: " + so(cuoi.tong, 2) + (cuoi.mucTieu ? "/" + so(cuoi.mucTieu) : "") + " điểm";
            var h = HU(); if (h) h.toast(chu, { kieu: "diem", phu: phu, ms: TOAST_MS, icon: k === "kpi" ? "fas fa-chart-line" : "fas fa-coins" });
            chayHuyHieu(k, cuoi.tong, dau.tongCu);
        });
    }

    /* ---------- Cấp 2: cột mốc ---------- */
    function capHai(ev) {
        if (ev.khoa) { var k = "sbkt.moc." + ev.khoa; if (lay(k)) return false; ghi(k, Date.now()); }
        var el = ev.el || nguonPhao(), h = HU();
        if (h && h.hopQua) {   // 16/12/2026: cột mốc → hộp quà mở điểm (hoa + pháo khi mở)
            h.hopQua({ loai: "kpi", chu: ev.chu || "Chúc mừng! Bạn đã cán mốc 100% KPI tháng này.", lyDo: ev.lyDo || null });
        } else if (h) {
            if (el) h.phao({ el: el, cucBo: true, ms: 1800 }); else h.rung("ok");
            h.toast(ev.chu || "Chúc mừng! Bạn đã cán mốc 100% KPI tháng này.", { kieu: "moc", phu: ev.lyDo || null, ms: 6000, icon: "fas fa-trophy" });
        }
        datDat(true);
        var t = el && el.matches && el.matches("[data-kpi-thanh]") ? el : d.querySelector("[data-kpi-thanh]"); if (t) t.classList.add("sbkt-thanh-dat");
        return true;
    }
    function datDat(v) {
        var n = d.getElementById("sbkKpiNut"), a = d.getElementById("sbHdrDiem");
        if (n) n.classList.toggle("sbkt-dat", !!v); if (a) a.classList.toggle("sbkt-dat", !!v);
    }

    /* ---------- Cấp 3: ghi nhận / thưởng nóng ---------- */
    function capBa(ev) {
        var n = d.getElementById("sbkKpiNut");
        if (n) { n.classList.add("sbkt-moi"); n.addEventListener("click", function () { n.classList.remove("sbkt-moi"); }, { once: true }); }
        chayHuyHieu(ev.loai === "kpi" ? "kpi" : "tichluy", ev.tong, ev.tongCu);
        var h = HU();
        // 16/12/2026: ghi nhận / thưởng nóng cộng điểm → hộp quà mở điểm (chủ dự án «hộp quà mở điểm KPI, điểm thưởng… khi tăng»)
        if (h && h.hopQua && +ev.diem > 0) { h.hopQua({ diem: +ev.diem, loai: ev.loai === "kpi" ? "kpi" : "tichluy", chu: ev.chu || ("Bạn được ghi nhận +" + so(ev.diem, 2) + " điểm"), lyDo: ev.lyDo || null }); return; }
        if (h) h.rung("ok");
        if (ev.toast && h) h.toast(ev.chu || ("Bạn được ghi nhận +" + so(ev.diem, 2) + " điểm"), { kieu: "vinh", phu: ev.lyDo || null, ms: 5000, icon: "fas fa-medal" });
    }

    function trigger(ev) {
        ev = ev || {};
        var cap = +ev.cap || 1;
        if (cap === 2) return capHai(ev);
        if (cap === 3) return capBa(ev);
        capMot(ev); return true;
    }

    /* ---------- So ảnh chụp dữ liệu cua-toi ---------- */
    function nguongMoc(dl) {
        var ts = json(dl && dl.ThangDiem && dl.ThangDiem.ThamSoJson), xl = ts && ts.xepLoai, m = null;
        if (Array.isArray(xl)) xl.forEach(function (x) { var t = +x.tu; if (!isNaN(t) && (m == null || t > m)) m = t; });
        return m != null && m > 0 ? m : 105;
    }
    function tenTieuChi(dl, ma) {
        var ts = json(dl && dl.ThangDiem && dl.ThangDiem.ThamSoJson), t = null;
        ["cong", "phuLuc"].forEach(function (k) { (ts && Array.isArray(ts[k]) ? ts[k] : []).forEach(function (x) { if (!t && x.ma === ma) t = x.ten; }); });
        return t || (ma === "QLCC_DEUDAN" ? "Quản lý chấm công dự án đều đặn cả tuần" : ma) || "";   // 16/12/2026 tiêu chí hệ thống (không nằm trong thang điểm)
    }
    function nhanDuLieu(dl) {
        if (!dl || !dl.ThongKe) return;
        var tk = dl.ThongKe, ct = dl.ChiTietThang || {}, id = String(dl.TaiKhoanId || "toi").toLowerCase(), k = "sbkt.anh." + id;
        var nam = +dl.Nam, thang = +dl.Thang, tl = +tk.TichLuyNam || 0, diem = ct.Diem != null ? +ct.Diem : null, moc = nguongMoc(dl);
        var ghiNhan = (Array.isArray(dl.ChamTay) ? dl.ChamTay : []).filter(function (x) { return +x.Diem > 0 && x.Loai !== "TRU"; });
        var moi = { nam: nam, thang: thang, tl: tl, diem: diem, ct: ghiNhan.map(function (x) { return String(x.Id).toLowerCase(); }).slice(0, 200), luc: Date.now() };
        var cu = lay(k); ghi(k, moi);
        datDat(diem != null && diem >= moc);
        if (!cu || cu.nam !== nam) return;                       // lần đầu trên máy / sang năm mới: chỉ ghi ảnh chụp
        var cungThang = cu.thang === thang, daBiet = {};
        (cu.ct || []).forEach(function (x) { daBiet[x] = 1; });
        // cấp 3: ghi nhận mới (quản lý chấm tay cộng điểm) — chuông đã báo, ở đây chỉ làm sáng huy hiệu
        var tongGhiNhan = 0;
        if (cungThang) ghiNhan.filter(function (x) { return !daBiet[String(x.Id).toLowerCase()]; }).forEach(function (x) {
            tongGhiNhan += +x.Diem;
            trigger({ cap: 3, loai: "kpi", diem: +x.Diem, lyDo: tenTieuChi(dl, x.TieuChi) });
        });
        // cấp 1: điểm tích luỹ năm tăng
        if (tl > (+cu.tl || 0)) {
            var bd = json(tk.BienDong), ly = "";
            if (bd && +bd.Diem > 0 && bd.Ngay) { var nd = new Date(bd.Ngay); if (!isNaN(nd)) ly = "Chuyên cần ngày " + ("0" + nd.getDate()).slice(-2) + "/" + ("0" + (nd.getMonth() + 1)).slice(-2); }
            trigger({ cap: 1, loai: "tichluy", diem: tl - (+cu.tl || 0), tong: tl, tongCu: +cu.tl || 0, lyDo: ly || "Công việc / giờ công vừa được ghi nhận" });
        }
        // cấp 1: điểm KPI tháng tăng (phần không thuộc ghi nhận tay)
        if (cungThang && diem != null && cu.diem != null) {
            var tang = diem - cu.diem - tongGhiNhan, chamMoc = diem >= moc && cu.diem < moc;
            if (tang > 0.0001 && !chamMoc) trigger({ cap: 1, loai: "kpi", diem: Math.round(tang * 100) / 100, tong: diem, mucTieu: moc, lyDo: "Tiêu chí cộng điểm tháng " + thang });
            // cấp 2: lần đầu chạm ngưỡng xếp loại cao nhất trong tháng
            if (chamMoc) trigger({ cap: 2, khoa: id + "." + nam + "." + thang, chu: "Chúc mừng! Bạn đã cán mốc 100% KPI tháng " + thang + ".", lyDo: "Điểm tháng " + so(diem, 2) + " — đạt xếp loại cao nhất (từ " + so(moc) + ")" });
        }
    }

    /* ---------- Kiểm lại sau hành động (gộp 2s, tối thiểu 30s giữa hai lần gọi máy chủ) ---------- */
    var henKiem = 0, lanCuoi = 0;
    function kiemTra(o) {
        o = o || {};
        clearTimeout(henKiem);
        henKiem = setTimeout(function () {
            if (!o.ngay && Date.now() - lanCuoi < 30000) { henKiem = setTimeout(function () { kiemTra({ ngay: true }); }, 30000 - (Date.now() - lanCuoi)); return; }
            lanCuoi = Date.now();
            if (typeof w.sbHdrDiemNap === "function") w.sbHdrDiemNap(true);
        }, GOP_MS);
    }

    d.addEventListener("sb:diemcuatoi", function (e) { try { nhanDuLieu(e.detail); } catch (x) { } });
    d.addEventListener("sb:diemDoi", function () { kiemTra(); });
    if (w.jQuery) {
        w.jQuery(d).on("sb:qlcvDaLuu.sbkt", function () { kiemTra(); });
        var URL_DOI = /\/QuanLyCongViec\/(XlGhiGio|XlCapNhat|XlTrinhDuyet|HoanThanhViecChinh|XacNhanNhanh|DuyetHtNhanh|KhoiLuong)\b|\/ChamNhanhApi\/(tn-nop|tn-duyet)\b/i;
        w.jQuery(d).on("ajaxSuccess.sbkt", function (e, x, s) { if (s && URL_DOI.test(s.url || "")) kiemTra(); });
    }
    if (w.__sbDiemCuaToi) { try { nhanDuLieu(w.__sbDiemCuaToi); } catch (x) { } }

    w.SBKpiThuong = { trigger: trigger, nhanDuLieu: nhanDuLieu, kiemTra: kiemTra };
    w.triggerKpiRewardFeedback = trigger;
})(window);
