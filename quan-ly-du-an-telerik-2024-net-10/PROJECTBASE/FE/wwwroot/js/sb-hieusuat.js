/* SBHieuSuat (EmployeePerformanceTimeline) — 15/12/2026: Theo dõi kết quả & hiệu suất nhân viên theo trục thời gian, component DÙNG CHUNG, chỉ đọc.
   SBHieuSuat.mount(el, { taiKhoanId | nhanSuId | (trống = chính mình), chonNguoi: true = có ô chọn người được xem })
   SBHieuSuat.trang(el): bảng tổng hợp + ĐÁNH GIÁ NHANH mọi người tôi được xem (mình + cấp dưới mọi cấp; Ban Giám đốc = tất cả), bấm một dòng → chi tiết; chỉ có mình thì mở thẳng chi tiết.
     SBHieuSuat.gan(root): điền nút 📈 vào mọi ô chờ <span data-sb-hs="TaiKhoanId" data-sb-hs-ten="Tên"> — chỉ với người tôi được xem (lệnh ds); bấm → ngăn kéo phải.
       Màn khác gọi sbHieuSuatGan(root) (sb-khung.js, tự nạp tệp này khi có ô chờ).
     SBHieuSuat.ngan({ taiKhoanId, ten }): mở thẳng ngăn kéo. Xuất Excel dựng trên trình duyệt, Word / PDF dựng ở máy chủ (DtApi/hieu-suat-xuat).
     SBHieuSuat.khoi(el): khối tóm tắt ở Trang chủ (#sbHieuSuatKhoi tự nạp).
     Nhắc nhân viên = cửa sổ «Nhắc việc» sẵn có (sbNhac.gui, người nhận trả lời trên chuông). Nhận xét & dự báo = DtApi/hieu-suat-ai, chỉ gọi khi bấm.
   API: POST /ThongTinNhanSu/DtApi/hieu-suat { Loai: tq | ct | tien | ds | bang, TaiKhoanId, NhanSuId, SoThang } → dbo.sp_HR_HieuSuat (DOCUMENTS/NhanSu/DiemThang/hieusuat_theothoigian_15-12.sql).
   Số lấy từ bộ tính KPI + chi thưởng dự án (màn gốc), ở đây chỉ cộng / chia tỷ lệ để vẽ. Quyền + cột tiền / trung bình phòng bị cắt ở máy chủ: thiếu dữ liệu thì không vẽ.
   Tải 3 đợt: tq (thẻ + biểu đồ) → ct (bản đồ nhiệt + dự án) → tien (tạm tính, chỉ người có quyền). Nhớ tạm trong trang 3 phút. */
(function (w, d) {
    "use strict";
    if (w.SBHieuSuat) return;
    var CSS = "/css/sb-hieusuat.css?v=1515hs5", CHART = "/lib/chartjs/chart.umd.min.js", KHOA = "sb-hs-thang", NHO = {}, HAN = 180000;
    var LOI_TU = "2026-02";   // lỗi nghiệm thu chỉ được ghi đều từ tháng này; trước đó «không lỗi» nghĩa là chưa ai ghi, không đưa vào tỷ lệ
    var CK = ["Chưa công khai", "Nội bộ", "Đã công khai"], DOT = ["Nháp", "Đã chốt", "Đã chi"];
    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function n(v) { return Number(v) || 0; }
    function so(v, k) { return n(v).toLocaleString("vi-VN", { maximumFractionDigits: k == null ? 1 : k }); }
    function tien(v) { return Math.round(n(v)).toLocaleString("vi-VN") + " đ"; }
    function ng(s) { s = String(s || "").slice(0, 10).split("-"); return s.length === 3 ? s[2] + "/" + s[1] + "/" + s[0] : ""; }
    function th(s) { s = String(s || "").slice(0, 7).split("-"); return s.length === 2 ? s[1] + "/" + s[0] : ""; }
    function iso(x) { return x.getFullYear() + "-" + ("0" + (x.getMonth() + 1)).slice(-2) + "-" + ("0" + x.getDate()).slice(-2); }
    function ngay(s) { s = String(s).slice(0, 10).split("-"); return new Date(+s[0], +s[1] - 1, +s[2]); }
    function cong(ds, f) { return ds.reduce(function (a, x) { return a + n(f(x)); }, 0); }
    function khoa(x) { return x.Nam + "-" + ("0" + x.Thang).slice(-2); }
    function bien(el, ten, mac) { return (getComputedStyle(el).getPropertyValue(ten) || "").trim() || mac; }

    function goi(p, api) {
        var k = (api || "") + JSON.stringify(p), c = NHO[k];
        if (c && Date.now() - c.luc < HAN) return c.p;
        var h = fetch("/ThongTinNhanSu/DtApi/" + (api || "hieu-suat"), { method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(p) })
            .then(function (r) { if (r.status === 401) throw new Error("Hết phiên đăng nhập, hãy đăng nhập lại."); return r.json(); })
            .then(function (j) { if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || "Không tải được dữ liệu."); return j.Data || {}; });
        NHO[k] = { luc: Date.now(), p: h }; h.catch(function () { delete NHO[k]; });
        return h;
    }
    var _chart;
    function napChart() {
        if (w.Chart) return Promise.resolve();
        return _chart || (_chart = new Promise(function (ok, loi) { var s = d.createElement("script"); s.src = CHART; s.onload = ok; s.onerror = function () { _chart = null; loi(new Error("Không tải được thư viện biểu đồ.")); }; d.head.appendChild(s); }));
    }
    function napCss() { if (!d.querySelector("link[href*='sb-hieusuat.css']")) { var l = d.createElement("link"); l.rel = "stylesheet"; l.href = CSS; d.head.appendChild(l); } }

    /* ---------- tooltip bản đồ nhiệt ---------- */
    var tip;
    function tipHien(o, html) {
        if (!tip) { tip = d.createElement("div"); tip.className = "sbhs-tip"; tip.setAttribute("role", "tooltip"); d.body.appendChild(tip); w.addEventListener("scroll", tipAn, true); }
        tip.innerHTML = html; tip.hidden = false;
        var r = o.getBoundingClientRect(), t = tip.getBoundingClientRect();
        tip.style.left = Math.max(8, Math.min(w.innerWidth - t.width - 8, r.left + r.width / 2 - t.width / 2)) + "px";
        tip.style.top = (r.top - t.height - 8 > 8 ? r.top - t.height - 8 : r.bottom + 8) + "px";
    }
    function tipAn() { if (tip) tip.hidden = true; }

    /* ---------- nhắc + nhận xét (dùng chung bảng và chi tiết) ---------- */
    function coNhac() { return !!(w.sbNhac && typeof w.sbNhac.gui === "function"); }
    function nutNhac() { return coNhac() ? '<div class="sbhs-hai"><button type="button" class="sbhs-nut" data-nhac="khen"><i class="far fa-thumbs-up" aria-hidden="true"></i> Khen</button><button type="button" class="sbhs-nut" data-nhac="nhac"><i class="far fa-bell" aria-hidden="true"></i> Nhắc</button></div>' : ""; }
    /* kieu: khen | nhac — mở cửa sổ gửi có sẵn, nội dung soạn trước theo số liệu, sửa được rồi mới gửi (không tự gửi) */
    function nhac(kieu, nguoi, quaHan, ly) {
        var url = "/ThongTinNhanSu/DiemDanhGia?tab=tg", ng = [{ Id: nguoi.TaiKhoanId, Ten: nguoi.HoTen || nguoi.UserName }];
        if (kieu === "khen") w.sbNhac.gui({ cua: "Gửi lời khen", toi: "Khen", nut: "Gửi lời khen", nguoi: ng, tieuDe: "Lời khen: bạn đang làm tốt", url: url, kieu: "MOTLAN", mucDo: "info", noiDung: (ly ? "Kết quả gần đây của bạn rất tốt: " + ly + ". " : "Cảm ơn bạn vì kết quả công việc gần đây. ") + "Hãy tiếp tục phát huy nhé." });
        else w.sbNhac.gui({ cua: "Nhắc nhân viên", nguoi: ng, tieuDe: "Xem lại kết quả công việc của bạn", url: url, kieu: "LAP", mucDo: "warn", noiDung: (ly ? "Số liệu gần đây cần chú ý: " + ly + ". " : quaHan ? "Bạn đang có " + quaHan + " việc quá hạn. " : "") + "Hãy cập nhật kết quả, xin lùi hạn nếu cần, hoặc trả lời cho tôi biết bạn đang vướng ở đâu." });
    }
    /* cửa sổ gửi mở từ trong ngăn kéo → đưa lên trên ngăn kéo */
    function noiTren() {
        var k = d.querySelector(".sbk-nk"); if (!k || k.hidden) return;
        setTimeout(function () { var c = [].filter.call(d.querySelectorAll(".k-window"), function (x) { return x.offsetWidth; }).pop(), z = parseInt(getComputedStyle(k).zIndex, 10) || 1070; if (c && (parseInt(getComputedStyle(c).zIndex, 10) || 0) <= z) c.style.setProperty("z-index", z + 5, "important"); }, 60);   // màn hẹp có quy tắc z-index !important
    }
    function veNx(r) {
        var x = r.NhanXet, b = r.DuBao, ds = function (t, l) { return l && l.length ? "<div><h5>" + t + "</h5><ul>" + l.map(function (y) { return "<li>" + e(y) + "</li>"; }).join("") + "</ul></div>" : ""; }, doan = function (t, s) { return s ? "<div><h5>" + t + "</h5>" + s + "</div>" : ""; };
        if (!x) return '<p class="sbhs-gi" style="margin:0">Chưa dùng được AI (' + e(r.LyDo || "chưa bật") + "). Bạn vẫn xem được đánh giá nhanh trong bảng.</p>";
        var db = b ? "<b>Tháng " + b.Thang + "/" + b.Nam + ":</b> khoảng " + so(b.Diem) + " điểm (" + so(b.DiemThap) + "–" + so(b.DiemCao) + "), tích luỹ khoảng " + so(b.TichLuy) + " (" + so(b.TichLuyThap) + "–" + so(b.TichLuyCao) + "). " : r.hasOwnProperty("DuBao") ? "Chưa đủ dữ liệu: cần ít nhất 3 tháng trọn. " : "";
        return '<div class="sbhs-nx"><p>' + e(x.tom_tat) + '</p><div class="sbhs-nxc">' + ds("Điểm tốt", x.diem_tot) + ds("Cần cải thiện", x.can_cai_thien) + doan("Dự báo", db + e(x.du_bao || "")) + doan("Triển vọng thưởng", e(x.thuong || "")) + ds("Nên làm", x.goi_y) + "</div>" +
            '<p class="sbhs-gi">' + (r.Ai ? "Do " + e(r.Ai) + " viết từ số liệu trên màn này, có thể sai; chỉ để tham khảo." : "Viết theo quy tắc có sẵn vì AI chưa dùng được (" + e(r.LyDo || "chưa bật") + ").") + (b ? " Dự báo là bình quân " + b.SoThangDung + " tháng gần nhất, tháng gần tính nặng hơn; không phải điểm chính thức." : "") + "</p></div>";
    }

    function mount(el, o) {
        if (typeof el === "string") el = d.querySelector(el);
        if (!el) return;
        o = o || {}; napCss();
        if (el._sbhs) el._sbhs.huy();
        var S = { thang: (function () { try { var v = localStorage.getItem(KHOA); return v == null ? 6 : +v; } catch (_) { return 6; } })(), do: "Diem", nhiet: "gio", tk: o.taiKhoanId || null, ns: o.nhanSuId || null, luot: 0, tq: null, ct: null, tien: null, het: false, ds: null }, bd = null;
        if ([0, 3, 6, 12].indexOf(S.thang) < 0) S.thang = 6;
        el.classList.add("sbhs");
        el.innerHTML = '<div class="sbhs-dau"><div class="sbhs-ai" data-ai></div><select class="sbhs-chon" data-nguoi data-sb-tim-rieng aria-label="Chọn người xem" hidden></select>' +
            '<div class="sbhs-gat" role="group" aria-label="Khoảng thời gian">' + [[3, "3 tháng"], [6, "6 tháng"], [12, "12 tháng"], [0, "Toàn bộ"]].map(function (x) { return '<button type="button" data-th="' + x[0] + '" aria-pressed="' + (x[0] === S.thang) + '">' + x[1] + "</button>"; }).join("") + '</div><button type="button" class="sbhs-nut sbhs-ainut" data-xuat aria-expanded="false" hidden><i class="far fa-file-export" aria-hidden="true"></i> Xuất báo cáo</button></div><div data-px hidden></div><div data-than></div>';
        var than = el.querySelector("[data-than]");
        function $1(q) { return than.querySelector(q); }
        function ts(loai) { var p = { Loai: loai, SoThang: S.thang }; if (S.tk) p.TaiKhoanId = S.tk; else if (S.ns) p.NhanSuId = S.ns; return p; }

        function tai() {
            var l = ++S.luot; S.tq = S.ct = S.tien = null; S.het = false; S.nx = null; huyBd(); tipAn(); anXuat(true);
            than.innerHTML = '<div class="sbhs-rong" role="status">Đang tải…</div>';
            var pChart = napChart().catch(function () { });
            goi(ts("tq")).then(function (r) {
                if (l !== S.luot || !el.isConnected) return;
                S.tq = r; veDau();
                if (!(r.Thang || []).length) { than.innerHTML = '<div class="sbhs-rong">Không có dữ liệu — người này chưa có điểm đánh giá tháng nào' + (S.thang ? " trong kỳ" : "") + ".</div>"; return; }
                khung(); veThe(); anXuat(false); pChart.then(function () { if (l === S.luot) veBd(); });
                return goi(ts("ct")).then(function (c) {
                    if (l !== S.luot || !el.isConnected) return;
                    S.ct = c; veNhiet(); veDuAn();
                    if (n((S.tq.Nguoi || {}).MucTien) !== 3) return;
                    return goi(ts("tien")).then(function (t) { if (l !== S.luot || !el.isConnected) return; S.tien = t.Dong || []; veThe(); veDuAn(); })
                        .catch(function () { if (l === S.luot) { S.tien = "loi"; veThe(); } });
                }).catch(function (x) { if (l !== S.luot) return; ["nhiet", "da"].forEach(function (k) { var b = $1("[data-" + k + "]"); if (b) b.innerHTML = '<div class="sbhs-rong">' + e(x.message) + "</div>"; }); });
            }).catch(function (x) { if (l === S.luot) than.innerHTML = '<div class="sbhs-rong">' + e(x.message) + "</div>"; });
        }
        function veDau() {
            var g = S.tq.Nguoi || {}, pv = { CHUTRI: "Chỉ việc và điểm ở " + n(g.SoDuAnCuaToi) + " dự án bạn chủ trì", TOI: "Chỉ mình bạn và cấp quản lý xem được" }[g.Muc];
            el.querySelector("[data-ai]").innerHTML = "<b>" + e(g.HoTen || g.UserName) + '</b><div class="sbhs-mo">' + [g.ChucVu, g.PhongBan, pv].filter(Boolean).map(e).join(" · ") + "</div>" + (g.Muc === "QUANLY" || g.Muc === "TATCA" && !g.LaToi ? nutNhac() : "");
        }
        function chuTri() { return (S.tq.Nguoi || {}).Muc === "CHUTRI"; }
        function khung() {
            than.innerHTML = '<div class="sbhs-the" data-the></div>' +
                (chuTri() ? "" : '<section class="sbhs-khoi"><header><h4>Nhận xét & dự báo</h4><button type="button" class="sbhs-nut sbhs-ainut" data-ai1><i class="far fa-magic" aria-hidden="true"></i> Xem nhận xét</button></header><div data-nx><p class="sbhs-gi" style="margin:0">Tóm tắt cách làm việc, điểm tốt, chỗ cần cải thiện, dự báo tháng này và triển vọng thưởng.</p></div></section>') +
                '<section class="sbhs-khoi"><header><h4>Xu hướng theo tháng</h4><div class="sbhs-gat" role="group" aria-label="Chỉ số biểu đồ"><button type="button" data-do="Diem" aria-pressed="true">Điểm tháng</button><button type="button" data-do="TichLuy" aria-pressed="false">Tích luỹ</button></div></header>' +
                '<div class="sbhs-chuthich" data-ct></div><div class="sbhs-bd"><canvas data-bd role="img" aria-label="Biểu đồ đường theo tháng, số chi tiết ở bảng bên dưới"></canvas></div><details><summary>Xem bảng số</summary><div class="sbhs-cuon" data-bang></div></details></section>' +
                '<section class="sbhs-khoi"><header><h4>Nhịp làm việc theo ngày</h4><div class="sbhs-gat" role="group" aria-label="Đo theo"><button type="button" data-nh="gio" aria-pressed="true">Giờ công</button><button type="button" data-nh="viec" aria-pressed="false">Việc xong</button></div></header><div data-nhiet><div class="sbhs-rong">Đang tải…</div></div></section>' +
                '<section class="sbhs-khoi"><header><h4>Dự án đã tham gia</h4></header><div data-da><div class="sbhs-rong">Đang tải…</div></div></section>';
            veBang();
        }

        /* ---------- 1. thẻ số ---------- */
        function o1(ten, gt, phu, thieu) { return '<div class="sbhs-o"><span>' + ten + "</span><b" + (thieu ? ' class="is-thieu"' : "") + ">" + gt + "</b>" + (phu ? "<p>" + phu + "</p>" : "") + "</div>"; }
        function veThe() {
            var g = S.tq.Nguoi || {}, T = S.tq.Thang || [], nay = T.filter(function (x) { return n(x.Ky) === 1; }), truoc = T.filter(function (x) { return n(x.Ky) === 2; }), chay = T.filter(function (x) { return n(x.Ky) === 0; })[0], h = "";
            // tích luỹ: so BÌNH QUÂN mỗi tháng có điểm, vì hai kỳ có thể khác số tháng có dữ liệu
            var tl = cong(nay, function (x) { return x.TichLuy; }), ss = "";
            if (!S.thang) ss = "Từ " + th(g.DuLieuTu);
            else if (nay.length && truoc.length >= Math.ceil(S.thang / 2)) {
                var a = tl / nay.length, b = cong(truoc, function (x) { return x.TichLuy; }) / truoc.length, pt = b > 0 ? (a - b) / b * 100 : null;
                ss = pt == null ? "Kỳ trước không có tích luỹ" : '<span class="' + (pt < 0 ? "sbhs-giam" : "sbhs-tang") + '">' + (pt < 0 ? "▼ " : "▲ ") + so(Math.abs(pt)) + "%</span> bình quân tháng so với " + S.thang + " tháng trước" + (truoc.length < S.thang || nay.length < S.thang ? " (có điểm " + nay.length + " ↔ " + truoc.length + " tháng)" : "");
            } else ss = "Chưa đủ dữ liệu kỳ trước để so";
            h += nay.length ? o1(chuTri() ? "Tích luỹ ở dự án của bạn" : "Điểm tích luỹ", so(tl) + " <small>" + nay.length + " tháng</small>", ss + (chay ? "<br>Tháng này: " + so(chay.TichLuy) + " (đang chạy)" : "")) :
                o1("Điểm tích luỹ", "Chưa đủ dữ liệu", "Chưa có tháng trọn nào trong kỳ" + (chay ? " · tháng này: " + so(chay.TichLuy) : ""), true);
            var qh = n(g.QuaHan) ? '<span class="sbhs-canh"><i class="fas fa-exclamation-triangle" aria-hidden="true"></i> ' + n(g.QuaHan) + " việc đang mở đã quá hạn</span>" : "Không có việc mở quá hạn";
            var ca = chay ? nay.concat([chay]) : nay;
            if (chuTri()) h += o1("Việc xong ở dự án của bạn", so(cong(ca, function (x) { return x.SoViec; }), 0), qh);
            else {
                var mh = cong(ca, function (x) { return x.SoCoHan; }), dh = cong(ca, function (x) { return x.DungHan; });
                h += mh ? o1("Đúng hạn", so(dh / mh * 100, 0) + "% <small>" + dh + "/" + mh + " việc</small>", (mh < 5 ? "Ít dữ liệu, chưa nên kết luận · " : "Theo ngày xong tự khai · ") + qh) : o1("Đúng hạn", "Chưa đủ dữ liệu", "Không có việc nào có hạn được xác nhận xong · " + qh, true);
                var lo = ca.filter(function (x) { return khoa(x) >= LOI_TU; }), mk = cong(lo, function (x) { return x.SoXetKL; }), co = mk - cong(lo, function (x) { return x.KhongLoi; }), tv = cong(lo, function (x) { return x.TraVe; });
                h += mk ? o1("Làm lại / lỗi nghiệm thu", so(co / mk * 100, 0) + "% <small>" + co + "/" + mk + " việc</small>", (tv ? "Bị trả về " + tv + " lần · " : "") + (mk < 5 ? "Ít dữ liệu, chưa nên kết luận" : "Mới một số dự án ghi lỗi, từ 02/2026")) : o1("Làm lại / lỗi nghiệm thu", "Chưa đủ dữ liệu", "Không có việc nào được xét lỗi trong kỳ", true);
                if (n(g.MucTien)) {
                    var ds = S.tq.Thuong || [], ck = ds.filter(function (x) { return n(x.TrangThaiCK) === 2; }), tam = Array.isArray(S.tien) ? cong(S.tien.filter(function (t) { return !ds.some(function (x) { return x.DuAnId === t.DuAnId; }); }), function (x) { return x.SoTien; }) : 0;
                    var phu = n(g.MucTien) === 1 ? "Chỉ hiện khoản đã công khai" : n(g.MucTien) === 2 ? "Gồm khoản nội bộ và đã công khai" : S.tien === "loi" ? "Không tính được phần tạm tính" : S.tien == null ? "Đang tính phần tạm tính…" : tam ? "Tạm tính thêm " + tien(tam) + ", chưa chốt" : "Không có quỹ tạm tính";
                    h += ds.length ? o1("Thưởng dự án (mọi thời gian)", tien(cong(ds, function (x) { return x.SoTien; })), "Đã nhận " + tien(cong(ds, function (x) { return x.DaNhan; })) + " · " + ck.length + "/" + ds.length + " khoản công khai · " + phu) :
                        o1("Thưởng dự án (mọi thời gian)", n(g.MucTien) === 1 ? "Chưa có khoản công khai" : tam ? tien(tam) + " <small>tạm tính</small>" : "Chưa có phiếu chi", tam ? "Chưa chốt, có thể thay đổi" : phu, !tam);
                }
            }
            $1("[data-the]").innerHTML = h;
        }

        /* ---------- 2. biểu đồ ---------- */
        function dayThang() {   // trục liên tục: tháng không có điểm để trống, không nối qua
            var T = S.tq.Thang || [], m = {}, g = S.tq.Nguoi || {}, tb = {}, loaiTb = ""; T.forEach(function (x) { m[khoa(x)] = x; });
            (S.tq.TrungBinh || []).forEach(function (x) { tb[khoa(x)] = x; loaiTb = x.Loai; });
            var a = ngay(g.Tu), den = ngay(g.DauNay), out = [];
            for (; a <= den; a = new Date(a.getFullYear(), a.getMonth() + 1, 1)) {
                var k = iso(a).slice(0, 7), x = m[k], g3 = [];
                for (var i = 0; i < 3; i++) { var y = m[iso(new Date(a.getFullYear(), a.getMonth() - i, 1)).slice(0, 7)]; if (y && n(y.Ky) !== 0) g3.push(y); }
                out.push({ k: k, x: x, chay: !!x && n(x.Ky) === 0, truot: g3.length === 3 ? { Diem: cong(g3, function (y) { return y.Diem; }) / 3, TichLuy: cong(g3, function (y) { return y.TichLuy; }) / 3 } : null, tb: tb[k] });
            }
            out.loaiTb = loaiTb; return out;
        }
        function huyBd() { if (bd) { bd.destroy(); bd = null; } }
        function veBd() {
            var cv = $1("[data-bd]"); if (!cv) return; huyBd();
            var D = dayThang(), f = S.do, chinh = bien(el, "--primary-color", "#059669"), mu = bien(el, "--text-muted", "#64748b"), nen = bien(el, "--bg-card", "#fff"), vien = bien(el, "--border-color", "#e2e8f0"), phu = bien(el, "--accent-color", "#d97706"), chu = bien(el, "--text-main", "#0f172a");
            var tenTb = D.loaiTb === "PHONG" ? "Trung bình phòng" : "Trung bình công ty (phòng dưới 3 người)", coTruot = D.some(function (x) { return x.truot; }), coTb = D.loaiTb && !chuTri();
            $1("[data-ct]").innerHTML = '<span><i class="duong"></i>' + (f === "Diem" ? "Điểm tháng" + (D.some(function (x) { return x.x && n(x.x.TrangThai) !== 1; }) ? " (tạm tính, chưa chốt)" : "") : chuTri() ? "Tích luỹ ở dự án của bạn" : "Điểm tích luỹ tháng") + "</span>" + (coTruot ? '<span><i class="duong truot"></i>Trung bình trượt 3 tháng</span>' : "") + (coTb ? '<span><i class="duong phong"></i>' + tenTb + "</span>" : "") + "<span>○ tháng đang chạy</span>";
            if (!w.Chart) { cv.parentNode.innerHTML = '<div class="sbhs-rong">Không tải được biểu đồ, hãy xem bảng số bên dưới.</div>'; return; }
            var ds = [{ label: f === "Diem" ? "Điểm tháng" : "Tích luỹ", data: D.map(function (x) { return x.x ? n(x.x[f]) : null; }), borderColor: chinh, backgroundColor: chinh, borderWidth: 2, pointRadius: 4, pointHoverRadius: 6, pointBorderWidth: 2, pointBorderColor: chinh, pointBackgroundColor: D.map(function (x) { return x.chay ? nen : chinh; }), segment: { borderDash: function (c) { return D[c.p1DataIndex].chay ? [4, 4] : undefined; } } }];
            if (coTruot) ds.push({ label: "Trung bình trượt 3 tháng", data: D.map(function (x) { return x.truot ? x.truot[f] : null; }), borderColor: phu, backgroundColor: phu, borderWidth: 2, borderDash: [7, 4], pointRadius: 0, pointHoverRadius: 4 });
            if (coTb) ds.push({ label: D.loaiTb === "PHONG" ? "Trung bình phòng" : "Trung bình công ty", data: D.map(function (x) { return x.tb ? n(x.tb[f]) : null; }), borderColor: mu, backgroundColor: mu, borderWidth: 2, borderDash: [2, 3], pointRadius: 0, pointHoverRadius: 4 });
            bd = new w.Chart(cv, { type: "line", data: { labels: D.map(function (x) { return x.k.slice(5) + "/" + x.k.slice(2, 4); }), datasets: ds }, options: {
                responsive: true, maintainAspectRatio: false, animation: false, font: { family: getComputedStyle(el).fontFamily, size: 12 }, interaction: { mode: "index", intersect: false },
                plugins: { legend: { display: false }, datalabels: { display: false }, tooltip: { backgroundColor: nen, titleColor: chu, bodyColor: chu, footerColor: mu, footerFont: { weight: "normal" }, borderColor: vien, borderWidth: 1, padding: 10, callbacks: {
                    title: function (i) { var x = D[i[0].dataIndex]; return "Tháng " + th(x.k) + (x.chay ? " (đang chạy)" : ""); },
                    label: function (c) { return " " + c.dataset.label + ": " + so(c.parsed.y) + (c.datasetIndex === 0 && f === "Diem" && D[c.dataIndex].x.XepLoai ? " (loại " + D[c.dataIndex].x.XepLoai + ")" : ""); },
                    footer: function (i) { var x = D[i[0].dataIndex].x; if (!x) return ""; var r = [so(x.SoViec, 0) + " việc xong"]; if (!chuTri()) r.push(x.NgayNghi ? "Nghỉ phép " + so(x.NgayNghi, 0) + " ngày" : "Không có đơn nghỉ phép"); r.push(n(x.SoDuAn) ? n(x.SoDuAn) + " dự án: " + (x.DuAn || "") + (n(x.SoDuAn) > 5 ? "…" : "") : "Không có giờ ở dự án nào"); return r; }
                } } },
                scales: { x: { grid: { display: false }, border: { color: vien }, ticks: { color: mu, maxRotation: 0, autoSkip: true } }, y: { beginAtZero: f !== "Diem", grace: "8%", grid: { color: vien }, border: { display: false }, ticks: { color: mu, maxTicksLimit: 6, callback: function (v) { return so(v); } } } }
            } });
        }
        function veBang() {
            var D = dayThang(), ct = chuTri(), tb = D.loaiTb;
            $1("[data-bang]").innerHTML = "<table><thead><tr><th>Tháng</th><th class='so'>Điểm</th><th>Loại</th><th class='so'>Tích luỹ</th>" + (tb ? "<th class='so'>TB " + (tb === "PHONG" ? "phòng" : "công ty") + "</th>" : "") + "<th class='so'>Việc xong</th>" + (ct ? "" : "<th class='so'>Đúng hạn</th><th class='so'>Ngày nghỉ</th>") + "<th>Dự án</th></tr></thead><tbody>" +
                D.slice().reverse().map(function (r) { var x = r.x; return "<tr><td>" + th(r.k) + (r.chay ? " (đang chạy)" : "") + "</td>" + (x ? "<td class='so'>" + so(x.Diem) + "</td><td>" + e(x.XepLoai || "") + "</td><td class='so'>" + so(x.TichLuy) + "</td>" + (tb ? "<td class='so'>" + (r.tb ? so(r.tb.Diem) : "—") + "</td>" : "") + "<td class='so'>" + so(x.SoViec, 0) + "</td>" + (ct ? "" : "<td class='so'>" + (n(x.SoCoHan) ? n(x.DungHan) + "/" + n(x.SoCoHan) : "—") + "</td><td class='so'>" + (x.NgayNghi == null ? "—" : so(x.NgayNghi, 0)) + "</td>") + "<td>" + e(x.DuAn || "—") + (n(x.SoDuAn) > 5 ? "…" : "") + "</td>" : "<td colspan='" + ((tb ? 1 : 0) + (ct ? 5 : 7)) + "' class='sbhs-mo'>Chưa có điểm</td>") + "</tr>"; }).join("") + "</tbody></table>";
        }

        /* ---------- 3. bản đồ nhiệt ---------- */
        function veNhiet() {
            var b = $1("[data-nhiet]"), g = S.tq.Nguoi || {}, N = S.ct.Ngay || []; if (!b) return;
            if (!N.length) { b.innerHTML = '<div class="sbhs-rong">Không có dữ liệu — chưa ghi giờ hay xong việc nào trong kỳ.</div>'; return; }
            var m = {}; N.forEach(function (x) { m[String(x.Ngay).slice(0, 10)] = x; });
            var nay = ngay(g.Nay), dn = ngay(g.DauNay), tu = ngay(g.Tu), min = new Date(dn.getFullYear(), dn.getMonth() - 12, 1), cat = tu < min; if (cat) tu = min;
            var a = new Date(tu); a.setDate(a.getDate() - (a.getDay() + 6) % 7);
            var h = "<span></span>" + ["T2", "", "T4", "", "T6", "", "CN"].map(function (t) { return '<span class="thu">' + t + "</span>"; }).join(""), thg = -1;
            var muc = function (x) { if (!x) return 0; if (S.nhiet === "viec") { var v = n(x.SoViec); return v <= 0 ? 0 : v === 1 ? 1 : v <= 3 ? 2 : v <= 5 ? 3 : 4; } var t = n(x.Gio) + n(x.GioDuyet); return t <= 0 ? 0 : t < 4 ? 1 : t < 7.5 ? 2 : t <= 8 ? 3 : 4; };
            while (a <= nay) {
                var cuoi = new Date(a); cuoi.setDate(cuoi.getDate() + 6);
                var moc = cuoi.getMonth() !== thg && cuoi.getDate() >= 4 || thg < 0; if (moc) thg = cuoi.getMonth();
                h += '<span class="thang">' + (moc ? "T" + (cuoi.getMonth() + 1) : "") + "</span>";
                for (var i = 0; i < 7; i++) {
                    var k = iso(a), x = m[k], ngoai = a < tu || a > nay, gio = x ? n(x.Gio) + n(x.GioDuyet) : 0, dau = x && (n(x.Ot) || n(x.Ra) || n(x.Khuya) || (x.LaNgayNghi || i > 4) && (gio > 0 || n(x.SoViec)));
                    h += '<span class="sbhs-ng m' + muc(x) + (ngoai ? " trong" : "") + (dau ? " dau" : "") + (x && n(x.DongLon) > 8 && S.nhiet === "gio" ? " gop" : "") + '" data-ng="' + k + '"></span>';
                    a.setDate(a.getDate() + 1);
                }
            }
            var dem = function (f) { return N.filter(f).length; }, ot = dem(function (x) { return n(x.Ot); }), ra = dem(function (x) { return n(x.Ra); }), kh = dem(function (x) { return n(x.Khuya); }), gop = dem(function (x) { return n(x.DongLon) > 8; }),
                ngh = dem(function (x) { var t = ngay(x.Ngay).getDay(); return (x.LaNgayNghi || t === 0 || t === 6) && (n(x.Gio) + n(x.GioDuyet) > 0 || n(x.SoViec)); });
            var dh = chuTri() ? [] : [ot ? "tăng ca " + ot + " ngày" : "", ra ? "chấm ra muộn " + ra + " ngày" : "", kh ? "nhập việc khuya " + kh + " ngày" : ""]; dh.push(ngh ? "ghi việc vào ngày nghỉ " + ngh + " ngày" : ""); dh = dh.filter(Boolean);
            var nh = S.nhiet === "gio" ? ["0", "< 4 giờ", "4–7,5", "đủ 8", "> 8 giờ"] : ["0", "1 việc", "2–3", "4–5", "> 5 việc"];
            b.innerHTML = '<div class="sbhs-cuon" data-cuon><div class="sbhs-nhiet">' + h + "</div></div>" +
                '<div class="sbhs-chuthich" style="margin-top:8px"><span class="day">' + nh[0] + [0, 1, 2, 3, 4].map(function (i) { return '<i class="sbhs-mau m' + i + '" title="' + nh[i] + '"></i>'; }).join("") + nh[4] + '</span><span><i class="sbhs-mau dau"></i>' + (chuTri() ? "ngày nghỉ" : "tăng ca, khuya hoặc ngày nghỉ") + "</span>" + (S.nhiet === "gio" ? '<span><i class="sbhs-mau m4 gop"></i>có dòng ghi gộp > 8 giờ</span>' : "") + "</div>" +
                '<p class="sbhs-gi">' + (dh.length ? "<b>Ngoài giờ:</b> " + dh.join(" · ") + ". " : "Không thấy dấu hiệu làm ngoài giờ. ") + (gop ? gop + " ngày có dòng ghi hơn 8 giờ: thường do ghi gộp nhiều ngày, chưa đủ để kết luận làm quá sức. " : "") + (cat ? "Bản đồ chỉ hiện 12 tháng gần nhất." : "") + "</p>";
            var c = b.querySelector("[data-cuon]"); c.scrollLeft = c.scrollWidth;
            var ve = function (ev) {
                var q = ev.target.closest("[data-ng]"); if (!q) { tipAn(); return; }
                var k = q.getAttribute("data-ng"), x = m[k], r = ["<b>" + ["Chủ nhật", "Thứ 2", "Thứ 3", "Thứ 4", "Thứ 5", "Thứ 6", "Thứ 7"][ngay(k).getDay()] + ", " + ng(k) + (x && x.LaNgayNghi ? " (ngày nghỉ)" : "") + "</b>"];
                if (!x) r.push("Không có giờ ghi");
                else {
                    r.push(so(x.Gio, 2) + " giờ tự làm" + (n(x.GioDuyet) ? " + " + so(x.GioDuyet, 2) + " giờ duyệt" : "") + " · " + n(x.SoViec) + " việc xong");
                    var t = [n(x.Ot) ? "tăng ca" : "", n(x.Ra) ? "chấm ra muộn" : "", n(x.Khuya) ? "nhập việc khuya" : ""].filter(Boolean); if (t.length) r.push("Có " + t.join(", "));
                    if (n(x.DongLon) > 8) r.push("Dòng lớn nhất " + so(x.DongLon, 2) + " giờ: có thể ghi gộp nhiều ngày");
                }
                tipHien(q, r.join("<br>").replace("</b><br>", "</b>"));
            };
            c.onmouseover = ve; c.onclick = ve; c.onmouseleave = tipAn;
        }

        /* ---------- 4. dự án ---------- */
        function veDuAn() {
            var b = $1("[data-da]"), D = S.ct.DuAn || [], g = S.tq.Nguoi || {}, coTien = n(g.MucTien) > 0; if (!b) return;
            if (!D.length) { b.innerHTML = '<div class="sbhs-rong">Không có dữ liệu — chưa có dự án nào trong kỳ.</div>'; return; }
            var t0 = ngay(g.Tu), t1 = ngay(g.DauNay), soTh = function (x) { return (x.getFullYear() - t0.getFullYear()) * 12 + x.getMonth() - t0.getMonth(); }, tong = soTh(t1) + 1, hien = S.het ? D : D.slice(0, 8), tam = {};
            if (Array.isArray(S.tien)) S.tien.forEach(function (x) { tam[x.DuAnId] = x; });
            b.innerHTML = '<div class="sbhs-da dau' + (coTien ? "" : " khongtien") + '"><span>Dự án</span><span>Thời gian tham gia</span><span class="so">Việc xong</span><span class="so">Giờ</span><span class="so">Tích luỹ</span>' + (coTien ? "<span>Thưởng dự án</span>" : "") + "</div>" + hien.map(function (x) {
                var i = Math.max(0, soTh(ngay(x.TuThang))), j = Math.min(tong - 1, soTh(ngay(x.DenThang))), tt = "";
                if (coTien) {
                    var tx = tam[x.DuAnId];
                    tt = '<div class="sbhs-tien">' + (x.TrangThaiCK != null ? "<b>" + tien(x.SoTien) + '</b><div class="sbhs-mo">' + e(CK[n(x.TrangThaiCK)]) + (n(x.DaNhan) ? " · đã nhận " + tien(x.DaNhan) : "") + (x.TrangThaiDot != null ? " · " + DOT[n(x.TrangThaiDot)] : "") + "</div>" :
                        tx ? "<b>" + tien(tx.SoTien) + '</b><div class="sbhs-mo">Tạm tính, chưa chốt</div>' : '<span class="sbhs-mo">' + (n(g.MucTien) === 1 ? "Chưa công khai" : n(g.MucTien) === 3 && S.tien == null ? "Đang tính…" : n(g.MucTien) === 3 ? "Chưa có quỹ thưởng" : "Chưa có khoản nội bộ") + "</span>") + "</div>";
                }
                var qr = w.SBChamNhanh && typeof w.SBChamNhanh.qrNho === "function" ? w.SBChamNhanh.qrNho(x.DuAnId) : "";
                return '<div class="sbhs-da' + (coTien ? "" : " khongtien") + '"><div class="sbhs-ten" title="' + e(x.TenDuAn) + '"><b>' + qr + e(x.MaDuAn || x.TenDuAn) + '</b><span class="t">' + e(x.TenDuAn) + '</span><span class="sbhs-nhan' + (x.LaChuTri ? " ct" : "") + '">' + (x.LaChuTri ? "Chủ trì" : "Thành viên") + " · hệ số " + so(x.HeSo, 2) + "</span></div>" +
                    '<div class="sbhs-rayo"><div class="sbhs-ray"><i style="left:' + (i / tong * 100) + "%;width:" + (Math.max(1, j - i + 1) / tong * 100) + '%"></i></div><div class="sbhs-luc">' + (th(x.TuThang) === th(x.DenThang) ? th(x.TuThang) : th(x.TuThang) + " – " + th(x.DenThang)) + "</div></div>" +
                    '<span class="so" data-n="Việc">' + so(x.SoViec, 0) + '</span><span class="so" data-n="Giờ">' + so(x.Gio) + '</span><span class="so" data-n="Tích luỹ">' + so(x.TichLuy) + "</span>" + tt + "</div>";
            }).join("") + (D.length > 8 ? '<button type="button" class="sbhs-nut" data-het>' + (S.het ? "Thu gọn" : "Xem đủ " + D.length + " dự án") + "</button>" : "") +
                '<p class="sbhs-gi">Chưa khai vai trò chi tiết trong dự án nên chỉ phân biệt Chủ trì / Thành viên.' + (D.some(function (x) { return n(x.TichLuy) > 0 && !n(x.Gio); }) ? " Dự án 0 giờ mà có tích luỹ là phần giờ duyệt hoặc phụ trách." : "") + "</p>";
        }

        /* ---------- 5. xuất báo cáo ---------- */
        function px() { return el.querySelector("[data-px]"); }
        function anXuat(an) { var b = el.querySelector("[data-xuat]"); b.hidden = an; if (an) { px().hidden = true; b.setAttribute("aria-expanded", "false"); } }
        function moXuat() {
            var p = px(), mo = p.hidden, b = el.querySelector("[data-xuat]"); p.hidden = !mo; b.setAttribute("aria-expanded", mo); if (!mo) return;
            p.innerHTML = '<section class="sbhs-khoi"><header><h4>Xuất báo cáo</h4>' + (chuTri() ? "" : '<button type="button" class="sbhs-nut sbhs-ainut" data-xnx><i class="far fa-magic" aria-hidden="true"></i> Điền nhận xét</button>') + "</header>" +
                '<label class="sbhs-xl">Nhận xét trong báo cáo (sửa được, để trống nếu không cần)<textarea data-xnd rows="7" maxlength="6000" data-no-min></textarea></label>' +
                '<div class="sbhs-xn"><button type="button" class="sbhs-nut" data-xd="xlsx"><i class="far fa-file-excel" aria-hidden="true"></i> Excel</button><button type="button" class="sbhs-nut" data-xd="docx"><i class="far fa-file-word" aria-hidden="true"></i> Word</button><button type="button" class="sbhs-nut" data-xd="pdf"><i class="far fa-file-pdf" aria-hidden="true"></i> PDF</button></div>' +
                '<p class="sbhs-gi" data-xtb role="status">Báo cáo lấy đúng kỳ đang chọn và chỉ gồm phần bạn được xem' + (n((S.tq.Nguoi || {}).MucTien) === 3 ? ", không gồm thưởng tạm tính" : "") + ".</p></section>";
            if (S.nx) p.querySelector("[data-xnd]").value = chuNx(S.nx);
        }
        function layNx(q) {
            var o2 = px().querySelector("[data-xnd]"), l = S.luot, p = {}; if (S.tk) p.TaiKhoanId = S.tk; else if (S.ns) p.NhanSuId = S.ns;
            if (o2.value.trim() && !w.confirm("Thay nội dung đang có bằng nhận xét mới?")) return;
            if (S.nx) { o2.value = chuNx(S.nx); return; }
            q.disabled = true; baoXuat("Đang đọc số liệu và viết nhận xét…");
            goi(p, "hieu-suat-ai").then(function (r) { if (l !== S.luot || !o2.isConnected) return; S.nx = r; o2.value = chuNx(r); baoXuat("Nhận xét tính trên 12 tháng gần nhất. Hãy đọc lại và sửa trước khi xuất."); }).catch(function (x) { if (l === S.luot) baoXuat(x.message, true); }).then(function () { q.disabled = false; });
        }
        function baoXuat(s, loi) { var o = px().querySelector("[data-xtb]"); if (o) { o.textContent = s; o.classList.toggle("sbhs-giam", !!loi); } }
        function xuat(q) {
            var dang = q.getAttribute("data-xd"), nx = px().querySelector("[data-xnd]").value.trim(), l = S.luot, nut = px().querySelectorAll("[data-xd]"), xong = function () { [].forEach.call(nut, function (b) { b.disabled = false; }); };
            [].forEach.call(nut, function (b) { b.disabled = true; }); baoXuat("Đang lập báo cáo…");
            (dang === "xlsx" ? goi(ts("ct")).then(function (ct) { if (l !== S.luot) throw new Error("Đã đổi người hoặc kỳ, hãy xuất lại."); return excelNguoi(S, ct, nx); }) : taiVb(Object.assign(ts(dang), { NoiDung: nx })))
                .then(function () { if (l === S.luot) baoXuat("Đã tải báo cáo về máy."); }).catch(function (x) { if (l === S.luot) baoXuat(x.message || "Không xuất được báo cáo.", true); }).then(xong);
        }

        function bam(ev) {
            var q = ev.target.closest("button"); if (!q || !el.contains(q)) return;
            var nhom = function (a) { [].forEach.call(q.parentNode.querySelectorAll("button"), function (x) { x.setAttribute("aria-pressed", x === q); }); return q.getAttribute(a); };
            if (q.hasAttribute("data-th")) { S.thang = +nhom("data-th"); try { localStorage.setItem(KHOA, S.thang); } catch (_) { } tai(); }
            else if (q.hasAttribute("data-do")) { S.do = nhom("data-do"); veBd(); }
            else if (q.hasAttribute("data-nh")) { S.nhiet = nhom("data-nh"); if (S.ct) veNhiet(); }
            else if (q.hasAttribute("data-nhac")) { nhac(q.getAttribute("data-nhac"), S.tq.Nguoi, n(S.tq.Nguoi.QuaHan)); noiTren(); }
            else if (q.hasAttribute("data-xuat")) moXuat();
            else if (q.hasAttribute("data-xnx")) layNx(q);
            else if (q.hasAttribute("data-xd")) xuat(q);
            else if (q.hasAttribute("data-ai1")) {
                var l = S.luot, o2 = $1("[data-nx]"), p = {}; if (S.tk) p.TaiKhoanId = S.tk; else if (S.ns) p.NhanSuId = S.ns;
                q.disabled = true; o2.innerHTML = '<p class="sbhs-gi" style="margin:0" role="status">Đang đọc số liệu và viết nhận xét…</p>';
                goi(p, "hieu-suat-ai").then(function (r) { if (l === S.luot && el.isConnected) { q.hidden = true; S.nx = r; o2.innerHTML = veNx(r); } }).catch(function (x) { if (l === S.luot) { q.disabled = false; o2.innerHTML = '<p class="sbhs-gi" style="margin:0">' + e(x.message) + "</p>"; } });
            }
            else if (q.hasAttribute("data-het")) { S.het = !S.het; veDuAn(); }
        }
        el.addEventListener("click", bam);
        // đổi theme khi đang mở → vẽ lại biểu đồ (Chart.js không tự đọc biến CSS)
        var mo = new MutationObserver(function () { if (!el.isConnected) { mo.disconnect(); huyBd(); return; } if (bd) veBd(); });
        mo.observe(d.documentElement, { attributes: true, attributeFilter: ["data-theme", "data-theme-key", "data-sb-giaodien"] });
        if (o.chonNguoi) goi({ Loai: "ds" }).then(function (r) {
            var ds = r.Dong || [], s = el.querySelector("[data-nguoi]"); if (ds.length < 2 || !s) return;
            var nhomTen = ["Tôi", "Người tôi được xem", "Trong dự án tôi chủ trì"];
            s.innerHTML = [0, 1, 2].map(function (k) { var l = ds.filter(function (x) { return n(x.Nhom) === k; }); return l.length ? '<optgroup label="' + nhomTen[k] + '">' + l.map(function (x) { return '<option value="' + (k ? e(x.TaiKhoanId) : "") + '"' + (S.tk === x.TaiKhoanId ? " selected" : "") + ">" + e(x.HoTen || x.UserName) + (x.PhongBan ? " — " + e(x.PhongBan) : "") + "</option>"; }).join("") + "</optgroup>" : ""; }).join("");
            s.hidden = false; s.onchange = function () { S.tk = s.value || null; S.ns = null; tai(); };
        }).catch(function () { });
        el._sbhs = { huy: function () { S.luot++; el.removeEventListener("click", bam); mo.disconnect(); huyBd(); tipAn(); el._sbhs = null; }, tai: tai };
        tai(); return el._sbhs;
    }

    /* ---------- xuất tệp ---------- */
    function chuNx(r) {   // nhận xét → chữ thường để sửa
        var x = r && r.NhanXet, b = r && r.DuBao, a = []; if (!x) return "";
        var ds = function (t, l) { if (l && l.length) { a.push("", t + ":"); l.forEach(function (y) { a.push("- " + y); }); } };
        a.push(x.tom_tat || ""); ds("Điểm tốt", x.diem_tot); ds("Cần cải thiện", x.can_cai_thien);
        if (b || x.du_bao) a.push("", "Dự báo: " + (b ? "tháng " + b.Thang + "/" + b.Nam + " khoảng " + so(b.Diem) + " điểm (" + so(b.DiemThap) + "–" + so(b.DiemCao) + "). " : "") + (x.du_bao || ""));
        if (x.thuong) a.push("", "Triển vọng thưởng: " + x.thuong);
        ds("Nên làm", x.goi_y); return a.join("\n").trim();
    }
    function tenTep(s) { return boDau(s).replace(/[^a-z0-9]+/g, "_").replace(/^_|_$/g, "").slice(0, 60) || "nhan_vien"; }
    function taiVb(p) {
        return fetch("/ThongTinNhanSu/DtApi/hieu-suat-xuat", { method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(p) })
            .then(function (r) { if (r.status === 401) throw new Error("Hết phiên đăng nhập, hãy đăng nhập lại."); return r.json(); })
            .then(function (j) {
                if (!j || j.IsSuccess === false || !j.Data) throw new Error((j && j.Message) || "Không xuất được báo cáo.");
                var b = atob(j.Data.Data), u = new Uint8Array(b.length); for (var i = 0; i < b.length; i++) u[i] = b.charCodeAt(i);
                var a = d.createElement("a"); a.href = URL.createObjectURL(new Blob([u], { type: p.Loai === "pdf" ? "application/pdf" : "application/vnd.openxmlformats-officedocument.wordprocessingml.document" }));
                a.download = j.Data.TenTep; d.body.appendChild(a); a.click(); a.remove(); setTimeout(function () { URL.revokeObjectURL(a.href); }, 30000);
            });
    }
    function o(v, k) { return Object.assign({ value: v == null ? "" : v }, k || {}); }
    function soO(v, k) { return v == null ? o("") : o(+(+v).toFixed(k == null ? 2 : k), { format: k === 0 ? "#,##0" : "#,##0.##" }); }
    function dau(l) { return { cells: l.map(function (x) { return o(x, { bold: true, background: "#E8EEF4", wrap: true, vAlign: "center" }); }) }; }
    function trangTinh(ten, rong, tieu, dong) { return { title: ten, columns: rong.map(function (x) { return { width: x }; }), rows: [dau(tieu)].concat(dong.length ? dong.map(function (x) { return { cells: x }; }) : [{ cells: [o("Không có dữ liệu")] }]), freezePane: { rowSplit: 1 } }; }
    function luuExcel(sheets, ten) {
        var k = w.kendo; if (!(k && k.ooxml && k.ooxml.Workbook && k.saveAs)) return Promise.reject(new Error("Trang này chưa có bộ xuất Excel."));
        var wb = new k.ooxml.Workbook({ creator: "SmartBee", sheets: sheets });
        return new Promise(function (ok, loi) { try { w.jQuery.when(wb.toDataURLAsync ? wb.toDataURLAsync() : wb.toDataURL()).then(function (u) { k.saveAs({ dataURI: u, fileName: ten + ".xlsx" }); ok(); }, function () { loi(new Error("Không tạo được tệp Excel.")); }); } catch (x) { loi(x); } });
    }
    function kyTen(k) { return k ? k + " tháng gần nhất" : "Toàn bộ"; }
    function excelNguoi(S, ct, nx) {
        var g = S.tq.Nguoi || {}, ch = g.Muc === "CHUTRI", coTien = n(g.MucTien) > 0, tb = {}, T = (S.tq.Thang || []).filter(function (x) { return n(x.Ky) < 2; }), TB = S.tq.TrungBinh || [];
        TB.forEach(function (x) { tb[khoa(x)] = x; });
        var tt = [["Họ tên", g.HoTen || g.UserName], ["Chức vụ", g.ChucVu], ["Phòng ban", g.PhongBan], ["Kỳ", kyTen(S.thang) + " (" + ng(g.Tu || g.DuLieuTu) + " – " + ng(g.Nay) + ")"], ["Ngày lập", ng(g.Nay)], ["Việc đang mở đã quá hạn", n(g.QuaHan)]];
        if (ch) tt.push(["Phạm vi", "Chỉ việc và tích luỹ ở " + n(g.SoDuAnCuaToi) + " dự án người xuất chủ trì"]);
        tt.push(["Ghi chú", "Tháng đang chạy chưa đủ số liệu. Tỷ lệ lỗi chỉ có ý nghĩa từ 02/2026." + (coTien ? " Thưởng là khoản trong phiếu chi thưởng người xuất được xem, không gồm tạm tính." : "")]);
        var s1 = { title: "Thông tin", columns: [{ width: 190 }, { width: 620 }], rows: [{ cells: [o("BÁO CÁO HIỆU SUẤT LÀM VIỆC", { bold: true, fontSize: 18, colSpan: 2 })] }].concat(tt.map(function (x) { return { cells: [o(x[0], { bold: true }), o(x[1], { wrap: true, hAlign: "left" })] }; })) };
        if (nx) s1.rows.push({ cells: [o("Nhận xét", { bold: true, vAlign: "top" }), o(nx, { wrap: true, vAlign: "top" })] });
        var tieu = ["Tháng", "Điểm", "Xếp loại", "Tích luỹ", "Giờ công", "Việc xong"], rong = [110, 80, 80, 90, 90, 90];
        if (TB.length) { tieu.push("TB " + (TB[0].Loai === "PHONG" ? "phòng" : "công ty") + " (điểm)", "TB (tích luỹ)"); rong.push(110, 110); }
        if (!ch) { tieu.push("Việc có hạn", "Đúng hạn", "Việc xét lỗi", "Phải làm lại", "Bị trả về", "Ngày nghỉ phép"); rong.push(90, 90, 90, 90, 90, 90); }
        var s2 = trangTinh("Theo tháng", rong, tieu, T.map(function (x) {
            var y = tb[khoa(x)] || {}, c = [o(th(khoa(x)) + (n(x.Ky) === 0 ? " (đang chạy)" : "")), soO(x.Diem), o(x.XepLoai), soO(x.TichLuy), soO(x.GioCong), soO(x.SoViec, 0)];
            if (TB.length) c.push(soO(y.Diem), soO(y.TichLuy));
            if (!ch) { var coLoi = khoa(x) >= LOI_TU; c.push(soO(x.SoCoHan, 0), soO(x.DungHan, 0), coLoi ? soO(x.SoXetKL, 0) : o(""), coLoi && x.SoXetKL != null ? soO(n(x.SoXetKL) - n(x.KhongLoi), 0) : o(""), coLoi ? soO(x.TraVe, 0) : o(""), soO(x.NgayNghi, 0)); }
            return c;
        }));
        var s3 = trangTinh("Dự án", [140, 360, 100, 90, 90, 90, 90, 90].concat(coTien ? [130, 130, 130] : []), ["Mã dự án", "Tên dự án", "Vai trò", "Từ tháng", "Đến tháng", "Việc xong", "Giờ công", "Tích luỹ"].concat(coTien ? ["Thưởng (đ)", "Đã nhận (đ)", "Công khai"] : []), (ct.DuAn || []).map(function (x) {
            return [o(x.MaDuAn), o(x.TenDuAn), o(x.LaChuTri ? "Chủ trì" : "Thành viên"), o(th(x.TuThang)), o(th(x.DenThang)), soO(x.SoViec, 0), soO(x.Gio), soO(x.TichLuy)].concat(coTien ? x.TrangThaiCK != null ? [soO(x.SoTien, 0), soO(x.DaNhan, 0), o(CK[n(x.TrangThaiCK)])] : [o(""), o(""), o("")] : []);
        }));
        var s4 = trangTinh("Theo ngày", ch ? [100, 100, 100] : [100, 100, 100, 100, 90, 110, 130], ["Ngày", "Giờ tự làm"].concat(ch ? ["Việc xong"] : ["Giờ duyệt", "Việc xong", "Tăng ca", "Chấm ra muộn", "Nhập việc khuya"]), (ct.Ngay || []).map(function (x) {
            var co = function (v) { return o(n(v) ? "Có" : ""); }; return [o(ng(x.Ngay)), soO(x.Gio)].concat(ch ? [soO(x.SoViec, 0)] : [soO(x.GioDuyet), soO(x.SoViec, 0), co(x.Ot), co(x.Ra), co(x.Khuya)]);
        }));
        return luuExcel([s1, s2, s3, s4], "HieuSuat_" + tenTep(g.HoTen || g.UserName) + "_" + String(g.Nay || "").slice(0, 10));
    }
    function excelBang(D, k) {
        var pt = function (v) { return v == null ? o("") : o(+(v / 100).toFixed(4), { format: "0%" }); };
        return luuExcel([trangTinh("Hiệu suất", [210, 180, 150, 260, 90, 100, 80, 100, 90, 90, 90, 90, 90, 90, 130], ["Nhân viên", "Phòng ban", "Đánh giá nhanh", "Lý do", "Điểm TB tháng", "Tích luỹ", "Số tháng", "So kỳ trước", "Việc xong", "Việc có hạn", "Đúng hạn", "Việc xét lỗi", "Làm lại / lỗi", "Đang quá hạn", "Thưởng dự án (đ)"], D.map(function (x) {
            return [o(x.HoTen || x.UserName), o(x.PhongBan), o(MUC[x.Dg.m]), o(x.Dg.l, { wrap: true }), soO(x.Diem), soO(x.TichLuy), soO(x.SoThang, 0), pt(x.SoSanh), soO(x.SoViec, 0), soO(x.SoCoHan, 0), pt(x.DungPt), soO(x.SoXetKL, 0), pt(x.LoiPt), soO(x.QuaHan, 0), soO(x.Thuong, 0)];
        })), { title: "Ghi chú", columns: [{ width: 760 }], rows: ["Kỳ: " + kyTen(k) + ". Ngày lập: " + ng(iso(new Date())) + ".", "Danh sách theo bộ lọc đang chọn, chỉ gồm người bạn được xem.", "Đánh giá nhanh là gợi ý để trao đổi, không phải xếp loại KPI.", "Thưởng dự án tính mọi thời gian, chỉ khoản bạn được xem, không gồm tạm tính."].map(function (s) { return { cells: [o(s, { wrap: true })] }; }) }], "HieuSuat_TongHop_" + iso(new Date()));
    }

    /* ---------- ngăn kéo 📈 mở từ màn khác ---------- */
    function ngan(x, nut) {
        if (!w.SBNganKeo) { w.open("/ThongTinNhanSu/DiemDanhGia?tab=tg", "_blank", "noopener"); return; }
        var z = 0, p = nut; for (; p && p !== d.body; p = p.parentElement) { var c = getComputedStyle(p); if (c.position !== "static") z = Math.max(z, parseInt(c.zIndex, 10) || 0); }
        var h = d.createElement("div"), m = null;
        w.SBNganKeo.mo({ tieuDe: "Hiệu suất: " + (x.ten || ""), html: h, rong: "min(1000px, 100vw)", z: z >= 1068 ? z + 5 : undefined, khiDong: function () { w.removeEventListener("keydown", esc, true); if (m) m.huy(); } });
        // Esc chỉ đóng ngăn này, không đóng luôn cửa sổ bên dưới; cửa sổ gửi lời nhắn mở phía trên thì để nó tự đóng trước
        function esc(ev) { if (ev.key !== "Escape") return; var a = d.activeElement; if (a && a.closest && a.closest(".k-window") && !a.closest(".sbk-nk") && (parseInt(getComputedStyle(a.closest(".k-window")).zIndex, 10) || 0) > (parseInt(getComputedStyle(h.closest(".sbk-nk")).zIndex, 10) || 0)) return; ev.preventDefault(); ev.stopImmediatePropagation(); w.SBNganKeo.dong(); }
        w.addEventListener("keydown", esc, true);
        m = mount(h, { taiKhoanId: x.taiKhoanId });
    }
    var coClick = false;
    function gan(root) {
        root = typeof root === "string" ? d.querySelector(root) : root && root.jquery ? root[0] : root || d; if (!root) return;
        var O = [].slice.call(root.querySelectorAll("[data-sb-hs]")); if (root.matches && root.matches("[data-sb-hs]")) O.push(root);
        if (!O.length) return; napCss();
        if (!coClick) {
            coClick = true;   // pha capture: bấm 📈 không kéo theo tick chọn người / sửa ô của màn chứa nó
            d.addEventListener("click", function (ev) { var b = ev.target.closest && ev.target.closest(".sbhs-mohs"); if (!b) return; ev.preventDefault(); ev.stopPropagation(); var s = b.closest("[data-sb-hs]"); ngan({ taiKhoanId: s.getAttribute("data-sb-hs"), ten: s.getAttribute("data-sb-hs-ten") }, b); }, true);
            d.addEventListener("dblclick", function (ev) { if (ev.target.closest && ev.target.closest(".sbhs-mohs")) ev.stopPropagation(); }, true);
        }
        goi({ Loai: "ds" }).then(function (r) {
            var co = {}; (r.Dong || []).forEach(function (x) { co[String(x.TaiKhoanId).toLowerCase()] = 1; });
            O.forEach(function (s) { var ok = co[String(s.getAttribute("data-sb-hs") || "").toLowerCase()], t = "Xem hiệu suất của " + (s.getAttribute("data-sb-hs-ten") || "người này"); s.innerHTML = ok ? '<button type="button" class="sbhs-mohs" title="' + e(t) + '" aria-label="' + e(t) + '"><i class="far fa-chart-line" aria-hidden="true"></i></button>' : ""; });
        }).catch(function () { });   // không đọc được danh sách → không hiện nút
    }

    /* ---------- bảng tổng hợp + đánh giá nhanh ---------- */
    function nhoThang(v) { var x = 6; try { if (v != null) localStorage.setItem(KHOA, v); x = localStorage.getItem(KHOA); x = x == null ? 6 : +x; } catch (_) { x = v == null ? 6 : v; } return [0, 3, 6, 12].indexOf(x) < 0 ? 6 : x; }
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/[đĐ]/g, "d").toLowerCase(); }
    var THU = { xem: 4, don: 3, tot: 2, on: 1, thieu: 0 }, MUC = { xem: "Nên quan tâm", don: "Cần dọn việc quá hạn", tot: "Làm tốt", on: "Ổn định", thieu: "Chưa đủ dữ liệu" };
    /* Đánh giá nhanh = đọc lại số trong bảng theo ngưỡng cố định, có nêu lý do; KHÔNG phải xếp loại KPI, không lưu. */
    function danhGia(x) {
        var l = [], t = [];
        var qh = n(x.QuaHan) >= 3 ? n(x.QuaHan) + " việc quá hạn" : "";
        if (x.DungPt != null && n(x.SoCoHan) >= 5) { if (x.DungPt < 70) l.push("đúng hạn " + so(x.DungPt, 0) + "%"); else if (x.DungPt >= 90) t.push("đúng hạn " + so(x.DungPt, 0) + "%"); }
        if (x.LoiPt != null && n(x.SoXetKL) >= 5 && x.LoiPt >= 20) l.push("làm lại " + so(x.LoiPt, 0) + "%");
        if (x.SoSanh != null) { if (x.SoSanh <= -20) l.push("tích luỹ giảm " + so(-x.SoSanh, 0) + "%"); else if (x.SoSanh >= 15) t.push("tích luỹ tăng " + so(x.SoSanh, 0) + "%"); }
        if (n(x.Diem) >= 105) t.push("điểm TB " + so(x.Diem));
        if (l.length) return { m: "xem", l: l.concat(qh || []).join(", ") };
        if (qh) return { m: "don", l: qh };   // kết quả không xấu, chỉ còn tồn việc quá hạn
        if (!n(x.SoThang)) return { m: "thieu", l: "chưa có tháng trọn" };
        return t.length >= 2 ? { m: "tot", l: t.join(", ") } : { m: "on", l: t.join(", ") };
    }
    function tinhDong(x, k) {
        var y = Object.assign({}, x), a = n(x.SoThang) ? n(x.TichLuy) / n(x.SoThang) : null, b = n(x.SoThangTruoc) ? n(x.TichLuyTruoc) / n(x.SoThangTruoc) : null;
        y.SoSanh = k && a != null && b > 0 && n(x.SoThangTruoc) >= Math.ceil(k / 2) ? (a - b) / b * 100 : null;
        y.DungPt = n(x.SoCoHan) ? n(x.DungHan) / n(x.SoCoHan) * 100 : null; y.LoiPt = n(x.SoXetKL) ? (n(x.SoXetKL) - n(x.KhongLoi)) / n(x.SoXetKL) * 100 : null;
        y.Dg = danhGia(y); y.Muc = THU[y.Dg.m]; y.Khoa = boDau(x.HoTen + " " + x.UserName); return y;
    }
    /* Khối Trang chủ: một dòng của tôi + một dòng nhân viên tôi quản lý (6 tháng), bấm mở màn gốc; lỗi / không có gì thì ẩn */
    function khoi(el) {
        napCss();
        goi({ Loai: "bang", SoThang: 6 }).then(function (r) {
            var D = (r.Dong || []).map(function (x) { return tinhDong(x, 6); }), toi = D.filter(function (x) { return n(x.Minh); })[0], N = D.filter(function (x) { return !n(x.Minh) && x.DangDung; }), dem = function (m) { return N.filter(function (x) { return x.Dg.m === m; }).length; };
            if (!N.length && !(toi && n(toi.SoThang))) return;
            el.innerHTML = '<a class="sbhs sbhs-tc" href="/ThongTinNhanSu/DiemDanhGia?tab=tg"><i class="far fa-chart-line" aria-hidden="true"></i><span class="sbhs-tcn">' +
                (toi && n(toi.SoThang) ? "<span><b>Hiệu suất của tôi, 6 tháng:</b> điểm trung bình " + so(toi.Diem) + " · tích luỹ " + so(toi.TichLuy) + (toi.SoSanh == null ? "" : toi.SoSanh < 0 ? ", giảm " + so(-toi.SoSanh, 0) + "% so với kỳ trước" : ", tăng " + so(toi.SoSanh, 0) + "% so với kỳ trước") + (n(toi.QuaHan) ? ' · <span class="sbhs-canh">' + n(toi.QuaHan) + " việc quá hạn</span>" : "") + "</span>" : "") +
                (N.length ? "<span><b>" + N.length + " nhân viên của bạn:</b> " + dem("xem") + " nên quan tâm · " + dem("don") + " cần dọn việc quá hạn · " + dem("tot") + " làm tốt</span>" : "") +
                '</span><span class="sbhs-tcm">Xem <i class="far fa-chevron-right" aria-hidden="true"></i></span></a>';
            // Ban Giám đốc không có tab Home → đưa khối lên đầu tab «Tổng quan»
            var bento = d.getElementById("sbBento");
            if (bento && d.querySelector("[data-htab]") && !d.querySelector('[data-htab="home"]')) bento.parentNode.insertBefore(el, bento);
            el.hidden = false;
        }).catch(function () { });
    }
    function trang(el) {
        if (typeof el === "string") el = d.querySelector(el);
        if (!el) return; napCss();
        var S = { tim: "", phong: "", nghi: false, muc: "", cot: "", xuong: true, ds: [], luot: 0, cuon: 0, coBang: false };
        el.innerHTML = '<div data-b class="sbhs"></div><div data-c class="sbhs-trangc" hidden><div class="sbhs"><button type="button" class="sbhs-nut sbhs-ve" data-ve><i class="far fa-arrow-left" aria-hidden="true"></i> Bảng tổng hợp</button></div><div data-c1></div></div>';
        var B = el.querySelector("[data-b]"), C = el.querySelector("[data-c]"), C1 = el.querySelector("[data-c1]");
        var COT = [["HoTen", "Nhân viên"], ["Muc", "Đánh giá nhanh"], ["Diem", "Điểm TB tháng"], ["TichLuy", "Tích luỹ"], ["SoSanh", "So kỳ trước"], ["SoViec", "Việc xong"], ["DungPt", "Đúng hạn"], ["LoiPt", "Làm lại / lỗi"], ["QuaHan", "Đang quá hạn"], ["Thuong", "Thưởng dự án"]];
        function tai() {
            var l = ++S.luot, k = nhoThang();
            B.innerHTML = '<div class="sbhs-rong" role="status">Đang tải…</div>';
            goi({ Loai: "bang", SoThang: k }).then(function (r) {
                if (l !== S.luot || !el.isConnected) return;
                S.ds = (r.Dong || []).map(function (x) { return tinhDong(x, k); });
                if (S.ds.length < 2 && !S.coBang) { mo(null, true); return; }   // chỉ có mình → mở thẳng chi tiết
                S.coBang = true; khung(k);
            }).catch(function (x) { if (l === S.luot) B.innerHTML = '<div class="sbhs-rong">' + e(x.message) + "</div>"; });
        }
        function khung(k) {
            var ph = S.ds.map(function (x) { return x.PhongBan || "Chưa có phòng"; }).filter(function (x, i, a) { return a.indexOf(x) === i; }).sort(function (a, b) { return a.localeCompare(b, "vi"); }), coNghi = S.ds.some(function (x) { return !x.DangDung; });
            if (S.phong && ph.indexOf(S.phong) < 0) S.phong = "";
            B.innerHTML = '<div class="sbhs-dau"><input type="search" class="sbhs-chon" data-tim placeholder="Tìm nhân viên" aria-label="Tìm nhân viên" value="' + e(S.tim) + '">' + (ph.length > 1 ? '<select class="sbhs-chon" data-ph aria-label="Phòng ban"><option value="">Mọi phòng ban</option>' + ph.map(function (p) { return "<option" + (p === S.phong ? " selected" : "") + ">" + e(p) + "</option>"; }).join("") + "</select>" : "") +
                (coNghi ? '<label class="sbhs-tick"><input type="checkbox" data-nghi' + (S.nghi ? " checked" : "") + "> Cả tài khoản đã khoá</label>" : "") +
                '<div class="sbhs-gat" role="group" aria-label="Khoảng thời gian" style="margin-left:auto">' + [[3, "3 tháng"], [6, "6 tháng"], [12, "12 tháng"], [0, "Toàn bộ"]].map(function (x) { return '<button type="button" data-th="' + x[0] + '" aria-pressed="' + (x[0] === k) + '">' + x[1] + "</button>"; }).join("") + "</div></div>" +
                '<div class="sbhs-dgn" role="group" aria-label="Đánh giá nhanh" data-dgn></div>' +
                '<section class="sbhs-khoi"><header><h4>Nhận xét nhanh cả nhóm</h4><button type="button" class="sbhs-nut sbhs-ainut" data-ain><i class="far fa-magic" aria-hidden="true"></i> Xem nhận xét</button></header><div data-nx><div class="sbhs-nx" data-nhanh></div></div></section>' +
                '<section class="sbhs-khoi"><div class="sbhs-chuthich" data-tong style="padding:8px 0"></div><button type="button" class="sbhs-nut sbhs-ainut" data-xb style="margin-bottom:8px"><i class="far fa-file-excel" aria-hidden="true"></i> Xuất Excel</button><div class="sbhs-cuon sbhs-bangcuon" data-cuon data-no-min></div><details><summary>Cách tính đánh giá nhanh</summary><p class="sbhs-gi"><b>Nên quan tâm</b> khi có một trong các dấu hiệu: đúng hạn dưới 70%, làm lại từ 20%, tích luỹ giảm từ 20% so với kỳ trước. <b>Cần dọn việc quá hạn</b> khi kết quả không có dấu hiệu xấu nhưng còn từ 3 việc quá hạn. <b>Làm tốt</b> khi không có dấu hiệu nào và đạt ít nhất hai: điểm trung bình từ 105, đúng hạn từ 90%, tích luỹ tăng từ 15%. Tỷ lệ chỉ xét khi có từ 5 việc. Đây là gợi ý để quản lý trao đổi, không phải xếp loại KPI. Điểm và tích luỹ tính các tháng đã trọn; việc, đúng hạn, lỗi gồm cả tháng đang chạy.</p></details></section>';
            ve();
        }
        function ve() {
            var t = boDau(S.tim), N = S.ds.filter(function (x) { return (S.nghi || x.DangDung) && (!S.phong || (x.PhongBan || "Chưa có phòng") === S.phong) && (!t || x.Khoa.indexOf(t) >= 0); }), D = N.filter(function (x) { return !S.muc || x.Dg.m === S.muc; });
            if (S.cot) D.sort(function (a, b) { var x = a[S.cot], y = b[S.cot]; if (x == null || y == null) return (x == null) - (y == null); var k = S.cot === "HoTen" ? String(x).localeCompare(String(y), "vi") : n(x) - n(y); return S.xuong ? -k : k; });
            else D.sort(function (a, b) { return n(b.Minh) - n(a.Minh) || Math.max(b.Muc, 2) - Math.max(a.Muc, 2); });   // mặc định: mình, người nên quan tâm, người tồn việc quá hạn, rồi theo phòng
            S.hien = D; B.querySelector("[data-xb]").disabled = !D.length;
            B.querySelector("[data-dgn]").innerHTML = ["xem", "don", "tot", "on", "thieu"].map(function (m) { var c = N.filter(function (x) { return x.Dg.m === m; }).length; return c || m !== "thieu" ? '<button type="button" data-m="' + m + '" aria-pressed="' + (S.muc === m) + '"><b>' + c + "</b><span>" + MUC[m] + "</span></button>" : ""; }).join("");
            var c = B.querySelector("[data-cuon]"), dTb = D.filter(function (x) { return x.Diem != null; }), qh = N.filter(function (x) { return n(x.QuaHan); }), nh = B.querySelector("[data-nhanh]");
            if (nh) {
                var ke = function (m) { var l = N.filter(function (x) { return x.Dg.m === m && !n(x.Minh); }); return l.slice(0, 5).map(function (x) { return "<li><b>" + e(x.HoTen) + "</b>: " + e(x.Dg.l) + "</li>"; }).join("") + (l.length > 5 ? "<li>và " + (l.length - 5) + " người khác trong bảng</li>" : ""); }, a1 = ke("xem"), a2 = ke("tot"), a3 = ke("don");
                nh.innerHTML = '<div class="sbhs-nxc"><div><h5>Nên quan tâm</h5>' + (a1 ? "<ul>" + a1 + "</ul>" : "Không có ai.") + "</div>" + (a3 ? "<div><h5>Cần dọn việc quá hạn</h5><ul>" + a3 + "</ul></div>" : "") + "<div><h5>Làm tốt</h5>" + (a2 ? "<ul>" + a2 + "</ul>" : "Chưa có ai đạt đủ tiêu chí.") + "</div></div>";
            }
            B.querySelector("[data-tong]").innerHTML = "<span><b>" + D.length + "</b> người</span>" + (dTb.length ? "<span>Điểm trung bình <b>" + so(cong(dTb, function (x) { return x.Diem; }) / dTb.length) + "</b></span>" : "") + "<span>Tổng tích luỹ <b>" + so(cong(D, function (x) { return x.TichLuy; })) + "</b></span>" + (qh.length ? '<span class="sbhs-canh">' + qh.length + " người có việc quá hạn (" + cong(qh, function (x) { return x.QuaHan; }) + " việc)</span>" : "<span>Không ai có việc quá hạn</span>");
            if (!D.length) { c.innerHTML = '<div class="sbhs-rong">Không có dữ liệu</div>'; return; }
            var pt = function (v, a, b) { return v == null ? "—" : so(v, 0) + '% <span class="sbhs-mo">' + a + "/" + b + "</span>"; }, ch = coNhac();
            c.innerHTML = '<table class="sbhs-bangth"><thead><tr>' + COT.map(function (k, i) { var dg = S.cot === k[0]; return "<th" + (i > 1 ? ' class="so"' : "") + (dg ? ' aria-sort="' + (S.xuong ? "descending" : "ascending") + '"' : "") + '><button type="button" data-sx="' + k[0] + '">' + k[1] + (dg ? S.xuong ? " ▼" : " ▲" : "") + "</button></th>"; }).join("") + (ch ? "<th></th>" : "") + "</tr></thead><tbody>" + D.map(function (x) {
                return '<tr data-ng-id="' + e(x.TaiKhoanId) + '"><td><button type="button" class="sbhs-mo1"><b>' + e(x.HoTen || x.UserName) + (n(x.Minh) ? " (tôi)" : "") + '</b><span class="sbhs-mo">' + e(x.PhongBan || "Chưa có phòng") + (x.DangDung ? "" : " · đã khoá") + '</span></button></td><td><span class="sbhs-dg ' + x.Dg.m + '">' + MUC[x.Dg.m] + '</span><span class="sbhs-mo">' + e(x.Dg.l) + '</span></td><td class="so">' + (x.Diem == null ? "—" : so(x.Diem)) + '</td><td class="so"><b>' + (x.TichLuy == null ? "—" : so(x.TichLuy)) + '</b> <span class="sbhs-mo">' + n(x.SoThang) + ' tháng</span></td><td class="so">' + (x.SoSanh == null ? "—" : '<span class="' + (x.SoSanh < 0 ? "sbhs-giam" : "sbhs-tang") + '">' + (x.SoSanh < 0 ? "▼ " : "▲ ") + so(Math.abs(x.SoSanh), 0) + "%</span>") +
                    '</td><td class="so">' + so(x.SoViec, 0) + '</td><td class="so">' + pt(x.DungPt, n(x.DungHan), n(x.SoCoHan)) + '</td><td class="so">' + pt(x.LoiPt, n(x.SoXetKL) - n(x.KhongLoi), n(x.SoXetKL)) + '</td><td class="so">' + (n(x.QuaHan) ? '<span class="sbhs-canh">' + n(x.QuaHan) + "</span>" : "0") + '</td><td class="so">' + (x.Thuong == null ? "—" : tien(x.Thuong)) + "</td>" +
                    (ch ? "<td>" + (n(x.Minh) || !x.DangDung ? "" : '<span class="sbhs-hai1"><button type="button" class="sbhs-chuong" data-nhac1="khen" title="Gửi lời khen" aria-label="Khen ' + e(x.HoTen) + '"><i class="far fa-thumbs-up" aria-hidden="true"></i></button><button type="button" class="sbhs-chuong" data-nhac1="nhac" title="Nhắc nhân viên" aria-label="Nhắc ' + e(x.HoTen) + '"><i class="far fa-bell" aria-hidden="true"></i></button></span>') + "</td>" : "") + "</tr>";
            }).join("") + "</tbody></table>";
        }
        function mo(id, motMinh) {
            S.cuon = (B.querySelector("[data-cuon]") || {}).scrollTop || 0; B.hidden = true; C.hidden = false; C.firstChild.hidden = !!motMinh;
            mount(C1, { taiKhoanId: id, chonNguoi: true });
        }
        B.addEventListener("click", function (ev) {
            var t = ev.target, q;
            if ((q = t.closest("[data-th]"))) { nhoThang(+q.getAttribute("data-th")); tai(); }
            else if ((q = t.closest("[data-m]"))) { var m = q.getAttribute("data-m"); S.muc = S.muc === m ? "" : m; ve(); var f1 = B.querySelector('[data-m="' + m + '"]'); if (f1) f1.focus(); }
            else if ((q = t.closest("[data-sx]"))) { var k = q.getAttribute("data-sx"); if (S.cot === k) S.xuong = !S.xuong; else { S.cot = k; S.xuong = k !== "HoTen"; } ve(); var f = B.querySelector('[data-sx="' + k + '"]'); if (f) f.focus(); }
            else if ((q = t.closest("[data-xb]"))) { q.disabled = true; excelBang(S.hien, nhoThang()).catch(function (x) { if (w.showErrorNotify) w.showErrorNotify(x.message); else w.alert(x.message); }).then(function () { q.disabled = false; }); }
            else if ((q = t.closest("[data-ain]"))) {
                var o2 = B.querySelector("[data-nx]"), cu = o2.innerHTML; q.disabled = true; o2.insertAdjacentHTML("beforeend", '<p class="sbhs-gi" role="status">Đang đọc số liệu và viết nhận xét…</p>');
                goi({ Loai: "nhom", SoThang: nhoThang() }, "hieu-suat-ai").then(function (r) { if (!o2.isConnected) return; q.hidden = true; o2.innerHTML = (r.NhanXet ? "" : cu) + veNx(r); })
                    .catch(function (x) { if (o2.isConnected) { q.disabled = false; o2.innerHTML = cu + '<p class="sbhs-gi">' + e(x.message) + "</p>"; } });
            }
            else if ((q = t.closest("[data-ng-id]"))) { var id = q.getAttribute("data-ng-id"); var nk = t.closest("[data-nhac1]"); if (nk) { var x = S.ds.filter(function (y) { return y.TaiKhoanId === id; })[0], kk = nk.getAttribute("data-nhac1"); nhac(kk, x, n(x.QuaHan), (x.Dg.m === "xem" || x.Dg.m === "don") === (kk === "nhac") ? x.Dg.l : ""); } else mo(id); }
        });
        B.addEventListener("input", function (ev) { if (ev.target.hasAttribute("data-tim")) { S.tim = ev.target.value; ve(); } });
        B.addEventListener("change", function (ev) { var x = ev.target; if (x.hasAttribute("data-ph")) { S.phong = x.value; ve(); } else if (x.hasAttribute("data-nghi")) { S.nghi = x.checked; ve(); } });
        C.addEventListener("click", function (ev) {
            if (!ev.target.closest("[data-ve]")) return;
            if (C1._sbhs) C1._sbhs.huy(); C1.innerHTML = ""; C.hidden = true; B.hidden = false;
            var chon = B.querySelector(".sbhs-gat [aria-pressed=true]"); if (!chon || +chon.getAttribute("data-th") !== nhoThang()) tai(); else { var c = B.querySelector("[data-cuon]"); if (c) c.scrollTop = S.cuon; }
        });
        tai();
    }
    w.SBHieuSuat = w.EmployeePerformanceTimeline = { mount: mount, trang: trang, khoi: khoi, gan: gan, ngan: ngan };
    /* Trang chủ: chờ trang rảnh mới tải, không làm chậm lúc mở */
    function tuKhoi() { var k = d.getElementById("sbHieuSuatKhoi"); if (k) setTimeout(function () { khoi(k); }, 1200); }
    d.readyState === "loading" ? d.addEventListener("DOMContentLoaded", tuKhoi) : tuKhoi();
})(window, document);
