/* 06/12/2026 — Chấm công – Thu nhập › Chấm công (/Luong/ChamCongThang) theo ảnh mẫu 2 của chủ dự án.
   Dữ liệu DÙNG LẠI bảng công tháng: /ChamCongNhanVien/ChamNhanhApi/bc-thang (sp_CL_CHAMNHANH → HR_CONG_THANG.ChiTiet: n ngày, m mã, v vào, r ra, g giờ, mu phút muộn, s sửa tay).
   Mở trang: đọc số đã tổng hợp (KhongTongHop = 1, không ghi); tháng chưa có dòng → tổng hợp một lần. Nút «Đồng bộ» = tổng hợp lại dòng tạm tính.
   11/12/2026 — «Mô tả smartbee» hình 35: lọc Loại nhân sự (NS01+NS02 mặc định / NS04 — theo tiền tố mã MaNv, thiếu mã thì suy theo LoaiNv),
   chế độ «Tổng hợp» mặc định = bảng chi tiết tháng theo người (Mã NV, Ngày công, Đi muộn, Về sớm, Nghỉ phép, Nghỉ KP, Giờ làm việc, OT)
   + cột phải «Tổng kết tháng» / «Chỉ tiêu chấm công tháng»; 2 chế độ cũ «Giờ vào / ra» · «Ký hiệu» giữ nguyên.
   Về sớm: giờ ra < giờ kết thúc ca hành chính (DM_CALAMVIEC đầu tiên — PROD 17:15, cùng mặc định sp_HR_CongThang_TongHop) ở ngày có cả vào và ra. */
(function (w, $) {
    "use strict";
    var R = document.getElementById("ccth");
    if (!R || !$) return;
    var API = "/ChamCongNhanVien/ChamNhanhApi/", CA_KT = "17:15";
    var HT = document.getElementById("ccHt"), HT_O = document.getElementById("ccHtO");
    // «Hình thức» = loại nhân viên tại cuối tháng (bc-thang trả LoaiNv — fn_HR_NhanSu_LoaiTaiNgay); SP chưa có cột thì ẩn ô lọc
    /* 14/12 Đợt 4 (điểm danh theo vai trò): tooltip chuẩn ô ngày dùng chung SBChamNhanh.tipNgay (data-sbtip, nhiều dòng) — không có thì giữ chữ cũ */
    function tipChuan(o, i, cu) { var th = THANG && THANG.value; return w.SBChamNhanh && SBChamNhanh.tipNgay && /^\d{4}-\d{2}$/.test(th || "") ? SBChamNhanh.tipNgay(o, MA[o.m] ? MA[o.m][0] : (o.m || ""), th + "-" + ("0" + i).slice(-2)) : cu; }
    var LOAI = { 1: "Chính thức", 2: "Thử việc", 3: "Cộng tác viên", 4: "Tập sự", 5: "Thực tập", 6: "Không lương", 7: "Theo ngày", 8: "Khoán tháng", 9: "Thời vụ" };
    var LOAI_NS = document.getElementById("ccLoai"), BEN = document.getElementById("ccBen"), LUOI = document.getElementById("ccLuoi");
    var THANG = document.getElementById("ccThang"), PB = document.getElementById("ccPb"), TIM = document.getElementById("ccTim"), BANG = document.getElementById("ccBang"), THE = document.getElementById("ccThe");
    var MA = { X: ["Làm việc", "ok"], TR: ["Thiếu giờ ra", "cam"], NP: ["Nghỉ phép", "xam"], KL: ["Nghỉ không lương", "xam"], WFH: ["Làm tại nhà", "xanh"], CT: ["Công tác", "xanh"], DA: ["Chấm công ở dự án", "xanh"], L: ["Nghỉ lễ", "xam"], V: ["Vắng (không phép)", "do"] };   // 10/12 Đợt 6: + DA, L
    // ký hiệu hiển thị theo mẫu: V = làm việc; mã V (vắng) của bảng công hiện «KP» để không lẫn
    var HIEN = { X: "V", V: "KP" };
    function kh(m) { return HIEN[m] || m || ""; }
    function nhan(m) { return m ? "<span class='ttn-b ttn-b--" + (MA[m] ? MA[m][1] : "xam") + "'>" + e(kh(m)) + "</span>" : "<span class='ttn-trong'>–</span>"; }
    var TT_MAU = ["cam", "xanh", "xanh", "ok"];
    var TT = ["Tạm tính", "TP đã duyệt", "KT đã duyệt", "Đã chốt"], THU = ["T.2", "T.3", "T.4", "T.5", "T.6", "T.7", "CN"];
    var st = { d: null, hien: "tong", q: "", ma: 0, tuan: 0 };   // tuan: chỉ số tuần trong tháng (11/12 hình 37)
    // nhóm nhân sự theo quy cách mã (11/12): NS01_ / NS01_NS_ → NS01 · NS02_CTV_ → NS02 · NS04_ → NS04; chưa có mã thì theo loại nhân viên
    function nhomNs(x) {
        var m = String(x.MaNv || "").toUpperCase();
        if (m.indexOf("NS01_") === 0) return "NS01"; if (m.indexOf("NS02_") === 0) return "NS02"; if (m.indexOf("NS04_") === 0) return "NS04";
        var l = n(x.LoaiNv); return l === 1 || l === 2 ? "NS01" : (l >= 3 && l <= 6) ? "NS02" : (l >= 7) ? "NS04" : "";
    }
    function hopLoai(x) { var v = LOAI_NS ? LOAI_NS.value : ""; if (!v) return true; var g = nhomNs(x); return v === "NS12" ? (g === "NS01" || g === "NS02" || g === "") : g === v; }

    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function n(v) { v = Number(v); return isFinite(v) ? v : 0; }
    function so(v, d) { return n(v).toLocaleString("vi-VN", { minimumFractionDigits: d == null ? 1 : d, maximumFractionDigits: d == null ? 1 : d }); }
    function mau(bien, fb) { var v = getComputedStyle(document.documentElement).getPropertyValue(bien).trim(); return v && w.CSS && CSS.supports("color", v) ? v : fb; }
    function api(lenh, d) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); },
                function (x) { return $.Deferred().reject(x && (x.status === 401 || x.status === 403) ? "Phiên đăng nhập đã hết, vui lòng đăng nhập lại." : "Không kết nối được máy chủ."); });
    }
    function veSom(o) { return o && o.v && o.r && (o.m === "X" || o.m === "CT") && o.r < CA_KT; }
    function soNgay() { var p = THANG.value.split("-"); return new Date(+p[0], +p[1], 0).getDate(); }
    function thu0() { var p = THANG.value.split("-"); return (new Date(+p[0], +p[1] - 1, 1).getDay() + 6) % 7; }
    function demNguoi(x) {
        var som = 0; (x.Ngay || []).forEach(function (o) { if (veSom(o)) som++; });
        return { som: som };
    }

    /* ---------- tải ---------- */
    function tai(tongHop) {
        var ma = ++st.ma;
        BANG.innerHTML = '<div class="ttn-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> ' + (tongHop ? "Đang tổng hợp lại bảng công…" : "Đang tải bảng công…") + "</div>";
        var q = new URLSearchParams(location.search); q.set("thang", THANG.value); if (PB.value) q.set("pb", PB.value); else q.delete("pb");
        history.replaceState(null, "", location.pathname + "?" + q.toString());
        api("bc-thang", { Thang: THANG.value, KhongTongHop: tongHop ? 0 : 1 }).then(function (d) {
            if (ma !== st.ma) return;
            if (!tongHop && !(d && d.Ds && d.Ds.length)) { tai(true); return; }   // tháng chưa tổng hợp lần nào
            st.d = d || {};
            var pbs = {}; (st.d.Ds || []).forEach(function (x) { if (x.PhongBan) pbs[x.PhongBan] = 1; });
            var cu = PB.value || PB.getAttribute("data-chon") || "";
            PB.innerHTML = '<option value="">Tất cả</option>' + Object.keys(pbs).sort().map(function (p) { return '<option value="' + e(p) + '">' + e(p) + "</option>"; }).join("");
            if (cu && pbs[cu]) PB.value = cu; PB.removeAttribute("data-chon");
            var hts = {}, coHt = false; (st.d.Ds || []).forEach(function (x) { if ("LoaiNv" in x) coHt = true; if (x.LoaiNv != null) hts[x.LoaiNv] = 1; });
            var cuHt = HT.value || HT.getAttribute("data-chon") || "";
            HT.innerHTML = '<option value="">Tất cả</option>' + Object.keys(hts).sort(function (a, b) { return a - b; }).map(function (k) { return '<option value="' + k + '">' + e(LOAI[k] || ("Loại " + k)) + "</option>"; }).join("");
            if (cuHt && hts[cuHt]) HT.value = cuHt; HT.removeAttribute("data-chon"); HT_O.hidden = !coHt;
            ve();
        }, function (m) {
            if (ma !== st.ma) return;
            THE.innerHTML = "";
            BANG.innerHTML = '<div class="ttn-rong ttn-loi"><i class="fas fa-exclamation-triangle" aria-hidden="true"></i> ' + e(m) + "</div>";
        });
    }
    function dsLoc() {
        var q = boDau(st.q.trim());
        return (st.d && st.d.Ds || []).filter(function (x) { return hopLoai(x) && (!PB.value || x.PhongBan === PB.value) && (!HT.value || String(x.LoaiNv) === HT.value) && (!q || boDau(x.HoTen + " " + (x.MaNv || "") + " " + (x.PhongBan || "")).indexOf(q) >= 0); });
    }

    /* ---------- vẽ ---------- */
    function the(ic, k, nhan, gt, title) { return '<div class="ttn-k" style="--ttn-k:' + k + '" title="' + e(title || "") + '"><i class="' + ic + '" aria-hidden="true"></i><div><small>' + e(nhan) + "</small><b>" + gt + "</b></div></div>"; }
    function ve() {
        if (st.hien === "duan") { veDuAn(); return; }   // 11/12 hình 38: đang xem «Dự án của tôi» — bảng công ty tải xong không vẽ đè
        var ds = dsLoc(), ok = mau("--color-success", "#16a34a"), cam = mau("--color-warning", "#d97706"), loi = mau("--color-danger", "#dc2626"), c = mau("--primary-color", "#2563eb"), tim = mau("--color-purple", "#7c3aed");
        var du = 0, muon = 0, som = 0, np = 0, kp = 0;
        ds.forEach(function (x) {
            if (!n(x.Vang) && !n(x.ThieuRa) && !n(x.NghiKhongLuong)) du++;
            if (n(x.SoMuon)) muon++; if (demNguoi(x).som) som++; if (n(x.NghiPhep)) np++; if (n(x.Vang)) kp++;
        });
        function hai(v) { return (v < 10 ? "0" : "") + v; }
        THE.innerHTML = the("fas fa-users", c, "Tổng nhân sự", ds.length, "Nhân viên công ty thuộc diện chấm công trong phạm vi bạn xem") +
            the("fas fa-check-circle", ok, "Đi làm đủ công", du, "Không vắng, không thiếu giờ ra, không nghỉ không lương") +
            the("far fa-clock", cam, "Đi muộn", hai(muon), "Số người có ngày vào sau giờ bắt đầu ca + 15 phút") +
            the("fas fa-times-circle", loi, "Về sớm", hai(som), "Số người có ngày ra trước " + CA_KT) +
            the("far fa-calendar-check", c, "Nghỉ có phép", np, "Số người có ngày nghỉ phép đã duyệt") +
            the("far fa-calendar-times", loi, "Nghỉ không phép", kp, "Số người có ngày vắng không đơn");
        var tv = THANG.value.slice(5) + "/" + THANG.value.slice(0, 4);
        document.getElementById("ccTieuDe").innerHTML = "Bảng chấm công chi tiết <small>(tháng " + e(tv) + ")</small>";
        var tong = st.hien === "tong" || st.hien === "tuan";
        LUOI.classList.toggle("ttn-luoi--mot", !tong); BEN.hidden = !tong;
        if (st.hien === "tuan") { veTuan(ds); return; }
        if (tong) { veTong(ds); veBen(ds, tv); return; }
        veBang(ds);
        document.getElementById("ccChuThich").innerHTML = "<span><i class='fas fa-info-circle' style='color:" + c + "' aria-hidden='true'></i> Ghi chú:</span>" +
            Object.keys(MA).map(function (k) { return "<span>" + nhan(k) + e(MA[k][0]) + "</span>"; }).join("") +
            "<span><b class='ttn-t7'>T7</b>Thứ bảy</span><span><b class='ttn-cn'>CN</b>Chủ nhật</span><span><b class='ttn-muon'>08:26</b>Đi muộn</span><span><b class='ttn-som'>16:50</b>Về sớm</span>" +
            "<span><b><span class='ttn-trong'>–</span></b>Không có dữ liệu</span><span>Ngày công chuẩn: " + e(st.d.CongChuan == null ? "—" : st.d.CongChuan) + " ngày × 8 giờ (theo chính sách ngày công: Thứ 7 / CN nghỉ hoặc nửa ngày, trừ ngày lễ).</span>";
    }
    /* ---------- 11/12 hình 35: bảng tổng hợp tháng theo người + cột phải ---------- */
    function gio(x) { return n(x.GioCong); }
    function veTong(ds) {
        var h = "<table class='ttn-bang ttn-bang--tong'><thead><tr><th class='c'>STT</th><th>Mã NV</th><th>Họ và tên</th><th class='c'>Ngày công<br><small>(ngày)</small></th><th class='c'>Đi muộn<br><small>(lần)</small></th>" +
            "<th class='c'>Về sớm<br><small>(lần)</small></th><th class='c'>Nghỉ phép<br><small>(ngày)</small></th><th class='c'>Nghỉ KP<br><small>(ngày)</small></th><th class='c'>Giờ làm việc<br><small>(giờ)</small></th><th class='c'>OT<br><small>(giờ)</small></th><th class='c'>Trạng thái</th></tr></thead><tbody>";
        var t = { cong: 0, muon: 0, som: 0, np: 0, kp: 0, gio: 0, ot: 0 };
        if (!ds.length) { BANG.innerHTML = h + "</tbody></table><div class='ttn-rong'>Không có dữ liệu</div>"; return; }
        ds.forEach(function (x, i) {
            var som = demNguoi(x).som;
            t.cong += n(x.NgayCong); t.muon += n(x.SoMuon); t.som += som; t.np += n(x.NghiPhep); t.kp += n(x.Vang); t.gio += gio(x); t.ot += n(x.GioOT);
            var g = nhomNs(x);
            h += "<tr><td class='c'>" + (i + 1) + "</td><td class='ttn-manv'>" + (x.MaNv ? e(x.MaNv) : "<span class='ttn-trong'>—</span>") + "</td>" +
                "<td class='ten'><b>" + e(x.HoTen) + "</b><small>" + e(x.PhongBan || "") + (g ? " · " + g : "") + "</small></td>" +
                "<td class='s'>" + so(x.NgayCong) + "</td><td class='c" + (n(x.SoMuon) ? " ttn-canh" : "") + "'>" + n(x.SoMuon) + "</td><td class='c" + (som ? " ttn-canh" : "") + "'>" + som + "</td>" +
                "<td class='s'>" + so(x.NghiPhep) + "</td><td class='s" + (n(x.Vang) ? " ttn-xau" : "") + "'>" + so(x.Vang) + "</td><td class='s'>" + so(gio(x)) + "</td>" +
                "<td class='s ttn-ot'>" + so(x.GioOT) + "</td><td class='c'>" + (TT[x.TrangThai] ? "<span class='ttn-tt ttn-b--" + TT_MAU[x.TrangThai] + "'>" + e(TT[x.TrangThai]) + "</span>" : "") + "</td></tr>";
        });
        h += "</tbody><tfoot><tr><td colspan='3'>Tổng cộng (" + ds.length + " nhân sự)</td><td class='s'>" + so(t.cong) + "</td><td class='c'>" + t.muon + "</td><td class='c'>" + t.som + "</td>" +
            "<td class='s'>" + so(t.np) + "</td><td class='s'>" + so(t.kp) + "</td><td class='s'>" + so(t.gio) + "</td><td class='s'>" + so(t.ot) + "</td><td></td></tr></tfoot></table>";
        BANG.innerHTML = h;
        st.tong = t;
        document.getElementById("ccChuThich").innerHTML = "<span><i class='fas fa-info-circle' aria-hidden='true'></i> Ghi chú:</span><span>Ngày công = số ngày làm việc thực tế.</span>" +
            "<span>OT = phần thời gian làm việc vượt so với 8,0 giờ/ngày.</span><span>Về sớm = ra trước " + CA_KT + ".</span><span>Nghỉ KP = vắng không phép.</span>";
    }
    /* ---------- 11/12 hình 37: bảng chấm công chi tiết THEO TUẦN (T2–CN, giờ/ngày, tổng ngày công · giờ · OT) + Tổng kết tuần ---------- */
    function dsTuan() {   // các tuần (T2–CN) giao với tháng đang xem: [{tu, den}] theo số ngày trong tháng (ngoài tháng = 0 / > N)
        var N = soNgay(), t0 = thu0(), a = [], d = 1 - t0;
        for (; d <= N; d += 7) a.push({ tu: d, den: d + 6 });
        return a;
    }
    function soTuanIso(y, m, d) { var t = new Date(Date.UTC(y, m - 1, d)), w = t.getUTCDay() || 7; t.setUTCDate(t.getUTCDate() + 4 - w); var y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1)); return Math.ceil(((t - y0) / 864e5 + 1) / 7); }
    function veTuan(ds) {
        var ws = dsTuan(), N = soNgay(), p = THANG.value.split("-"), y = +p[0], m = +p[1];
        if (st.tuan == null || st.tuan >= ws.length) st.tuan = 0;
        if (st.tuan < 0) st.tuan = ws.length - 1;
        var wk = ws[st.tuan], nd = function (i) { var t = new Date(y, m - 1, i); return ("0" + t.getDate()).slice(-2) + "/" + ("0" + (t.getMonth() + 1)).slice(-2); };
        var soTuan = soTuanIso(y, m, Math.min(Math.max(wk.tu, 1), N));
        document.getElementById("ccTieuDe").innerHTML = "Bảng chấm công chi tiết <small>(theo tuần)</small>" +
            "<span class='ttn-tuan'><button type='button' class='ttn-tuan-n' data-t='-1' aria-label='Tuần trước'" + (st.tuan === 0 ? " disabled" : "") + "><i class='fas fa-chevron-left' aria-hidden='true'></i></button>" +
            "<b>" + nd(wk.tu) + " – " + nd(wk.den) + "/" + (new Date(y, m - 1, wk.den)).getFullYear() + " <small>(Tuần " + soTuan + ")</small></b>" +
            "<button type='button' class='ttn-tuan-n' data-t='1' aria-label='Tuần sau'" + (st.tuan === ws.length - 1 ? " disabled" : "") + "><i class='fas fa-chevron-right' aria-hidden='true'></i></button></span>";
        var h = "<table class='ttn-bang ttn-bang--tong ttn-bang--tuan'><thead><tr><th class='c'>STT</th><th>Mã NV</th><th>Họ và tên</th>";
        for (var i = wk.tu; i <= wk.den; i++) { var w2 = (i - wk.tu); h += "<th class='c ttn-ngay" + (w2 === 6 ? " ttn-cn" : w2 === 5 ? " ttn-t7" : "") + "'>" + THU[w2].replace(".", "") + "<small>" + nd(i) + "</small></th>"; }
        h += "<th class='c'>Tổng<br><small>ngày công</small></th><th class='c'>Tổng giờ<br><small>làm việc</small></th><th class='c'>OT<br><small>(giờ)</small></th></tr></thead><tbody>";
        var T = { cong: 0, gio: 0, ot: 0, nguoi: 0 };
        if (!ds.length) { BANG.innerHTML = h + "</tbody></table><div class='ttn-rong'>Không có dữ liệu</div>"; }
        else {
            ds.forEach(function (x, k) {
                var ng = {}, c = 0, g = 0, ot = 0, co = false; (x.Ngay || []).forEach(function (o) { ng[o.n] = o; });
                var o2 = "";
                for (var i = wk.tu; i <= wk.den; i++) {
                    var w2 = i - wk.tu, lop = "c ttn-ngay" + (w2 === 6 ? " ttn-cn" : w2 === 5 ? " ttn-t7" : "");
                    if (i < 1 || i > N) { o2 += "<td class='" + lop + " ttn-ngoai' title='Ngoài tháng đang xem'>·</td>"; continue; }
                    var o = ng[i] || {}, gi = o.g != null ? n(o.g) : ((o.m === "X" || o.m === "CT" || o.m === "WFH" || o.m === "DA") ? 8 : 0);
                    if (gi > 0) { co = true; c += Math.min(gi, 8) / 8; g += gi; ot += Math.max(gi - 8, 0); }
                    var tip = (MA[o.m] ? MA[o.m][0] : "") + (o.v ? " · vào " + o.v : "") + (o.r ? " · ra " + o.r : "");
                    o2 += "<td class='" + lop + (gi > 0 && gi !== 8 ? " ttn-khac8" : "") + "' data-sbtip='" + e(tipChuan(o, i, tip)) + "'>" + (gi > 0 ? so(gi) + "h" : (o.m && o.m !== "X" ? nhan(o.m) : "<span class='ttn-trong'>–</span>")) + "</td>";
                }
                if (co) T.nguoi++;
                T.cong += c; T.gio += g; T.ot += ot;
                h += "<tr><td class='c'>" + (k + 1) + "</td><td class='ttn-manv'>" + (x.MaNv ? e(x.MaNv) : "<span class='ttn-trong'>—</span>") + "</td><td class='ten'><b>" + e(x.HoTen) + "</b><small>" + e(x.PhongBan || "") + "</small></td>" + o2 +
                    "<td class='s'><b>" + so(c) + "</b></td><td class='s'>" + so(g) + "h</td><td class='s ttn-ot'>" + so(ot) + "h</td></tr>";
            });
            h += "</tbody><tfoot><tr><td colspan='" + (3 + 7) + "'>Tổng cộng (" + ds.length + " nhân sự)</td><td class='s'>" + so(T.cong) + "</td><td class='s'>" + so(T.gio) + "h</td><td class='s'>" + so(T.ot) + "h</td></tr></tfoot></table>";
            BANG.innerHTML = h;
        }
        BANG.parentNode.querySelectorAll(".ttn-tuan-n").forEach(function (b) { b.onclick = function () { st.tuan += +b.dataset.t; veTuan(dsLoc()); }; });
        var dau = document.getElementById("ccTieuDe"); dau.querySelectorAll(".ttn-tuan-n").forEach(function (b) { b.onclick = function () { st.tuan += +b.dataset.t; veTuan(dsLoc()); }; });
        BEN.innerHTML = "<div class='ttn-khoi'><div class='ttn-khoi-dau'><h2><i class='fas fa-chart-bar' aria-hidden='true'></i><span>Tổng kết tuần <small>(Tuần " + soTuan + ")</small></span></h2></div><ul class='ttn-tk'>" +
            dongBen("fas fa-users", "Tổng số nhân sự có công", T.nguoi + " / " + ds.length, true) +
            dongBen("far fa-calendar-alt", "Tổng ngày công", so(T.cong)) +
            dongBen("far fa-clock", "Tổng giờ làm việc", so(T.gio) + "h", true) +
            dongBen("fas fa-history ttn-ot", "Tổng giờ OT", so(T.ot) + "h") + "</ul>" +
            "<p class='ttn-ghi'>Tuần giao với tháng " + e(THANG.value.slice(5) + "/" + p[0]) + "; ngày ngoài tháng xem ở tháng bên cạnh.</p></div>";
        document.getElementById("ccChuThich").innerHTML = "<span><i class='fas fa-info-circle' aria-hidden='true'></i> Ghi chú:</span><span>«8,0h»: làm đủ 8 giờ (tính 1 ngày công).</span>" +
            "<span><b class='ttn-khac8-m'>9,5h</b>Số giờ khác 8 giờ: phần vượt tính là OT, thiếu tính theo tỷ lệ.</span><span>«–»: không làm việc.</span><span>Chấm công theo giờ cho NS04 – Cộng tác viên: chọn «NS04» ở Loại nhân sự.</span>";
    }
    function dongBen(ic, nhan, gt, nhat) { return "<li" + (nhat ? " class='nhat'" : "") + "><i class='" + ic + "' aria-hidden='true'></i><span>" + e(nhan) + "</span><b>" + gt + "</b></li>"; }
    function veBen(ds, tv) {
        var t = st.tong || { cong: 0, gio: 0, ot: 0 }, cc = st.d && st.d.CongChuan != null ? n(st.d.CongChuan) : null;
        var nhom = {}; ds.forEach(function (x) { var g = nhomNs(x); if (g) nhom[g] = 1; });
        var tenNhom = Object.keys(nhom).sort().join(", ");
        BEN.innerHTML = "<div class='ttn-khoi'><div class='ttn-khoi-dau'><h2><i class='fas fa-chart-bar' aria-hidden='true'></i><span>Tổng kết tháng " + e(tv) + (tenNhom ? "<small> (" + e(tenNhom) + ")</small>" : "") + "</span></h2></div><ul class='ttn-tk'>" +
            dongBen("fas fa-users", "Tổng số nhân sự", ds.length, true) +
            dongBen("far fa-calendar-alt", "Tổng ngày công", so(t.cong)) +
            dongBen("far fa-clock", "Tổng giờ làm việc", so(t.gio) + "h", true) +
            dongBen("fas fa-history ttn-ot", "Tổng giờ OT", so(t.ot) + "h") + "</ul></div>" +
            "<div class='ttn-khoi'><div class='ttn-khoi-dau'><h2><i class='far fa-calendar-check' aria-hidden='true'></i><span>Chỉ tiêu chấm công tháng</span></h2></div><ul class='ttn-tk'>" +
            dongBen("fas fa-check-circle ttn-tot", "Ngày công chuẩn", cc == null ? "—" : so(cc, 0) + " ngày") +
            dongBen("far fa-clock", "Giờ công chuẩn/ngày", "8,0 giờ") +
            dongBen("fas fa-hourglass-half ttn-ot", "Công chuẩn/tháng", cc == null ? "—" : so(cc * 8) + " giờ") + "</ul>" +
            "<p class='ttn-ghi'>Theo chính sách ngày công: Thứ 2 – Thứ 6, trừ ngày lễ.</p></div>";
    }
    function veBang(ds) {
        var N = soNgay(), t0 = thu0(), gio = st.hien === "gio";
        var h = "<table class='ttn-bang ttn-cong'><thead><tr><th rowspan='2' class='ttn-ghim'>STT</th><th rowspan='2' class='ttn-ghim' style='left:44px'>Tên nhân viên</th>" + (gio ? "<th rowspan='2'></th>" : "");
        for (var i = 1; i <= N; i++) { var w2 = (t0 + i - 1) % 7; h += "<th rowspan='2' class='ttn-ngay" + (w2 === 6 ? " ttn-cn" : w2 === 5 ? " ttn-t7" : "") + "'>" + i + "<small>" + THU[w2] + "</small></th>"; }
        h += "<th colspan='2'>Ngày công</th><th rowspan='2'>Giờ<br>OT</th><th rowspan='2'>Đi muộn<br>(lần)</th><th rowspan='2'>Về sớm<br>(lần)</th><th rowspan='2'>Trạng thái</th></tr><tr><th>Chuẩn</th><th>Thực tế</th></tr></thead><tbody>";
        var tong = { chuan: 0, thuc: 0, ot: 0, muon: 0, som: 0 };
        if (!ds.length) h += "</tbody></table><div class='ttn-rong'>Không có dữ liệu</div>";
        else {
            ds.forEach(function (x, idx) {
                var ng = {}; (x.Ngay || []).forEach(function (o) { ng[o.n] = o; });
                var s = demNguoi(x).som;
                tong.chuan += n(x.CongChuan); tong.thuc += n(x.NgayCong); tong.ot += n(x.GioOT); tong.muon += n(x.SoMuon); tong.som += s;
                var hang = gio ? 2 : 1, dau = "<td class='c ttn-ghim' rowspan='" + hang + "'>" + (idx + 1) + "</td><td class='ten ttn-ghim' style='left:44px' rowspan='" + hang + "'><b>" + e(x.HoTen) + "</b><small>" + e(x.PhongBan || "") + (x.LoaiNv != null && LOAI[x.LoaiNv] ? " · " + e(LOAI[x.LoaiNv]) : "") + "</small></td>";
                var r1 = "<tr class='" + (gio ? "ttn-r1" : "ttn-r2") + "'>" + dau + (gio ? "<td class='ttn-vr'>Vào</td>" : ""), r2 = "<tr class='ttn-r2'><td class='ttn-vr'>Ra</td>";
                for (var i = 1; i <= N; i++) {
                    var o = ng[i] || {}, w2 = (t0 + i - 1) % 7, lop = "ttn-ngay" + (w2 === 6 ? " ttn-cn" : w2 === 5 ? " ttn-t7" : ""), tip = (MA[o.m] ? MA[o.m][0] : "") + (o.v ? " · vào " + o.v : "") + (o.r ? " · ra " + o.r : "") + (o.g != null ? " · " + o.g + " giờ" : "") + (o.mu ? " · muộn " + o.mu + "′" : "") + (o.s ? " · sửa tay" : "");
                    if (gio && (o.v || o.r)) {
                        r1 += "<td class='" + lop + (o.mu ? " ttn-muon" : "") + "' data-sbtip='" + e(tipChuan(o, i, tip)) + "'>" + (o.v ? e(o.v) : "<span class='ttn-trong'>–</span>") + "</td>";
                        r2 += "<td class='" + lop + (veSom(o) ? " ttn-som" : "") + "' data-sbtip='" + e(tipChuan(o, i, tip)) + "'>" + (o.r ? e(o.r) : "<span class='ttn-trong'>–</span>") + "</td>";
                    } else {
                        r1 += "<td class='" + lop + "'" + (gio ? " rowspan='2'" : "") + " data-sbtip='" + e(tipChuan(o, i, tip)) + "'>" + nhan(o.m) + "</td>";
                    }
                }
                var cuoi = "<td class='s' rowspan='" + hang + "'>" + so(x.CongChuan) + "</td><td class='s' rowspan='" + hang + "'>" + so(x.NgayCong) + "</td><td class='s' rowspan='" + hang + "'>" + so(x.GioOT) + "</td>" +
                    "<td class='c' rowspan='" + hang + "'>" + n(x.SoMuon) + "</td><td class='c' rowspan='" + hang + "'>" + s + "</td><td class='c' rowspan='" + hang + "'>" + (TT[x.TrangThai] ? "<span class='ttn-tt ttn-b--" + TT_MAU[x.TrangThai] + "'>" + e(TT[x.TrangThai]) + "</span>" : "") + (x.LechSauChot ? " <i class='fas fa-exclamation-triangle' title='Số chấm công đổi sau khi duyệt/chốt' style='color:var(--color-warning,#d97706)'></i>" : "") + "</td>";
                h += r1 + cuoi + "</tr>" + (gio ? r2 + "</tr>" : "");
            });
            h += "</tbody><tfoot><tr><td class='ttn-ghim'></td><td class='ttn-ghim' style='left:44px' colspan='" + (gio ? 2 : 1) + "'>Tổng cộng (" + ds.length + " nhân sự)</td>" + "<td colspan='" + N + "'></td>" +
                "<td class='s'>" + so(tong.chuan) + "</td><td class='s'>" + so(tong.thuc) + "</td><td class='s'>" + so(tong.ot) + "</td><td class='c'>" + tong.muon + "</td><td class='c'>" + tong.som + "</td><td></td></tr></tfoot></table>";
        }
        BANG.innerHTML = h;
    }
    /* 10/12 Đợt 6: XUẤT BẢNG CÔNG THEO MẪU — mỗi phòng ban một sheet, ký hiệu X / P / KL / L / CT / WFH / DA / KP / TR, cộng theo người, ô ký
       (Người lập · Trưởng bộ phận · Kế toán · Giám đốc) để in ký; sheet cuối «Giờ vào – ra» giữ kiểu cũ. */
    var KH_MAU = { X: "X", TR: "TR", NP: "P", KL: "KL", WFH: "WFH", CT: "CT", DA: "DA", L: "L", V: "KP" };
    function xuat() {
        if (!st.d || !w.kendo || !kendo.ooxml) return;
        var ds = dsLoc(), N = soNgay(), t0 = thu0(), thangVn = THANG.value.slice(5) + "/" + THANG.value.slice(0, 4);
        if (!ds.length) { if (w.toastr) toastr.warning("Không có dữ liệu để xuất."); return; }
        var vien = { color: "#9aa4b2", size: 1 }, o = function (v, x) { var c = $.extend({ value: v, borderTop: vien, borderBottom: vien, borderLeft: vien, borderRight: vien, verticalAlign: "center" }, x || {}); return c; };
        var le = {}; ds.forEach(function (x) { (x.Ngay || []).forEach(function (d) { if (d.m === "L") le[d.n] = 1; }); });
        var nen = function (i) { var w2 = (t0 + i - 1) % 7; return le[i] ? "#fde9d9" : w2 >= 5 ? "#eef1f5" : undefined; };
        var TONG = [["Công chuẩn", function (x) { return n(x.CongChuan); }], ["Công thực tế", function (x) { return n(x.NgayCong); }], ["Nghỉ phép (P)", "NP"], ["Không lương (KL)", "KL"],
                    ["Công tác (CT)", "CT"], ["Tại nhà (WFH)", "WFH"], ["Dự án (DA)", "DA"], ["Lễ (L)", "L"], ["Vắng (KP)", "V"], ["Đi muộn (lần)", function (x) { return n(x.SoMuon); }], ["Ký xác nhận", function () { return ""; }]];
        var tongCot = 2 + N + TONG.length;
        function sheet(ten, dsP) {
            var rows = [
                { cells: [{ value: "BẢNG CHẤM CÔNG THÁNG " + thangVn, bold: true, fontSize: 15, colSpan: tongCot, textAlign: "center" }] },
                { cells: [{ value: "Bộ phận: " + ten + " · " + dsP.length + " người · Công chuẩn " + (st.d.CongChuan == null ? "—" : st.d.CongChuan) + " ngày", italic: true, colSpan: tongCot, textAlign: "center" }] }];
            var d1 = [o("STT", { bold: true, background: "#e8eef9", textAlign: "center", rowSpan: 2 }), o("Họ và tên", { bold: true, background: "#e8eef9", rowSpan: 2 })], d2 = [];
            for (var i = 1; i <= N; i++) { d1.push(o(i, { bold: true, background: nen(i) || "#e8eef9", textAlign: "center" })); d2.push(o(THU[(t0 + i - 1) % 7], { background: nen(i) || "#e8eef9", textAlign: "center", fontSize: 9 })); }
            TONG.forEach(function (t) { d1.push(o(t[0], { bold: true, background: "#e8eef9", textAlign: "center", wrap: true, rowSpan: 2 })); });
            rows.push({ cells: d1, height: 22 }, { cells: d2 });
            var cong = TONG.map(function () { return 0; });
            dsP.forEach(function (x, k) {
                var ng = {}, dem = {}; (x.Ngay || []).forEach(function (d) { ng[d.n] = d; if (d.m) dem[d.m] = (dem[d.m] || 0) + 1; });
                var a = [o(k + 1, { textAlign: "center" }), o(x.HoTen)];
                for (var i = 1; i <= N; i++) { var d = ng[i] || {}, m = KH_MAU[d.m] || ""; a.push(o(m, { textAlign: "center", background: nen(i), color: m === "KP" ? "#c0392b" : m === "TR" ? "#b45309" : undefined, bold: m === "KP" })); }
                TONG.forEach(function (t, c) { var v = typeof t[1] === "function" ? t[1](x) : (dem[t[1]] || 0); if (typeof v === "number") cong[c] += v; a.push(o(v === 0 && c > 1 && c < TONG.length - 1 ? "" : v, { textAlign: "center" })); });
                rows.push({ cells: a, height: 20 });
            });
            var tc = [o("Cộng", { bold: true, colSpan: 2, textAlign: "center" })]; for (var i2 = 1; i2 <= N; i2++) tc.push(o("", { background: nen(i2) }));
            TONG.forEach(function (t, c) { tc.push(o(c === TONG.length - 1 ? "" : cong[c], { bold: true, textAlign: "center" })); });
            rows.push({ cells: tc });
            rows.push({ cells: [{ value: "Ký hiệu: X đi làm · TR thiếu giờ ra · P nghỉ phép · KL nghỉ không lương · L nghỉ lễ · CT công tác · WFH làm tại nhà · DA chấm công ở dự án · KP vắng không phép. Ô nền xám: Thứ 7 / CN · nền hồng: ngày lễ.", italic: true, fontSize: 9, colSpan: tongCot, wrap: true }], height: 28 });
            rows.push({ cells: [] });
            var ky = ["Người lập", "Trưởng bộ phận", "Kế toán", "Giám đốc"], rong = Math.floor(tongCot / 4), hang1 = [], hang2 = [];
            ky.forEach(function (t, i3) { var sp = i3 === 3 ? tongCot - rong * 3 : rong; hang1.push({ value: t, bold: true, textAlign: "center", colSpan: sp }); hang2.push({ value: "(Ký, ghi rõ họ tên)", italic: true, fontSize: 9, textAlign: "center", colSpan: sp }); });
            rows.push({ cells: hang1 }, { cells: hang2 });
            var cols = [{ width: 36 }, { width: 170 }]; for (var j = 0; j < N; j++) cols.push({ width: 30 }); TONG.forEach(function (t, c) { cols.push({ width: c === TONG.length - 1 ? 90 : 62 }); });
            return { title: String(ten).replace(/[\[\]:*?\/\\]/g, " ").slice(0, 31) || "Bang cong", columns: cols, rows: rows, frozenRows: 4, frozenColumns: 2 };
        }
        var nhom = {}; ds.forEach(function (x) { var p = x.PhongBan || "Chưa có phòng ban"; (nhom[p] = nhom[p] || []).push(x); });
        var ten = {}, sheets = Object.keys(nhom).sort(function (a, b) { return a.localeCompare(b, "vi"); }).map(function (p) { var sh = sheet(p, nhom[p]), t = sh.title, k = 2; while (ten[t.toLowerCase()]) t = sh.title.slice(0, 28) + " " + k++; ten[t.toLowerCase()] = 1; sh.title = t; return sh; });
        // sheet giờ vào – ra (kiểu cũ)
        var dau = [{ value: "STT" }, { value: "Họ tên" }, { value: "Phòng ban" }, { value: "" }];
        for (var i = 1; i <= N; i++) dau.push({ value: i + " " + THU[(t0 + i - 1) % 7] });
        dau = dau.concat([{ value: "Công chuẩn" }, { value: "Công thực tế" }, { value: "Giờ OT" }, { value: "Đi muộn" }, { value: "Về sớm" }, { value: "Trạng thái" }]).map(function (c) { c.bold = true; c.background = "#e8eef9"; return c; });
        var rows = [{ cells: [{ value: "GIỜ VÀO – RA THÁNG " + thangVn, bold: true, fontSize: 14 }] }, { cells: dau }];
        ds.forEach(function (x, k) {
            var ng = {}; (x.Ngay || []).forEach(function (d) { ng[d.n] = d; });
            var a = [{ value: k + 1 }, { value: x.HoTen }, { value: (x.PhongBan || "") + (LOAI[x.LoaiNv] ? " · " + LOAI[x.LoaiNv] : "") }, { value: "Vào" }], b = [{ value: "" }, { value: "" }, { value: "" }, { value: "Ra" }];
            for (var i = 1; i <= N; i++) { var d = ng[i] || {}; a.push({ value: d.v || kh(d.m) }); b.push({ value: d.r || "" }); }
            a = a.concat([{ value: n(x.CongChuan) }, { value: n(x.NgayCong) }, { value: n(x.GioOT) }, { value: n(x.SoMuon) }, { value: demNguoi(x).som }, { value: TT[x.TrangThai] || "" }]);
            rows.push({ cells: a }, { cells: b });
        });
        var cols = [{ width: 40 }, { width: 180 }, { width: 140 }, { width: 40 }]; for (var j = 0; j < N; j++) cols.push({ width: 48 });
        sheets.push({ title: "Gio vao - ra", columns: cols, rows: rows });
        var wb = new kendo.ooxml.Workbook({ sheets: sheets });
        kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "BangChamCong_" + THANG.value + (PB.value ? "_" + boDau(PB.value).replace(/[^a-z0-9]+/g, "-") : "") + ".xlsx" });
    }

    /* ---------- sự kiện ---------- */
    var q0 = new URLSearchParams(location.search), hn = new Date();
    THANG.value = /^\d{4}-\d{2}$/.test(q0.get("thang") || "") ? q0.get("thang") : hn.getFullYear() + "-" + ("0" + (hn.getMonth() + 1)).slice(-2);
    if (q0.get("pb")) PB.setAttribute("data-chon", q0.get("pb"));
    if (q0.get("ht")) HT.setAttribute("data-chon", q0.get("ht"));
    HT.addEventListener("change", function () { var q = new URLSearchParams(location.search); if (HT.value) q.set("ht", HT.value); else q.delete("ht"); history.replaceState(null, "", location.pathname + "?" + q.toString()); if (st.d) ve(); });
    $(THANG).on("change", function () { if (/^\d{4}-\d{2}$/.test(THANG.value)) tai(false); });
    PB.addEventListener("change", function () { var q = new URLSearchParams(location.search); if (PB.value) q.set("pb", PB.value); else q.delete("pb"); history.replaceState(null, "", location.pathname + "?" + q.toString()); if (st.d) ve(); });
    ["input", "keyup", "search"].forEach(function (ev) { TIM.addEventListener(ev, function () { if (st.q === TIM.value) return; st.q = TIM.value; if (st.d) ve(); }); });
    document.getElementById("ccHien").addEventListener("click", function (ev) {
        var b = ev.target.closest("button[data-h]"); if (!b) return; st.hien = b.getAttribute("data-h");
        this.querySelectorAll("button").forEach(function (x) { x.setAttribute("aria-pressed", String(x === b)); });
        R.classList.toggle("ttn--duan", st.hien === "duan");
        if (st.hien === "duan") { veDuAn(); return; }
        if (st.d) ve();
    });
    document.getElementById("ccDongBo").addEventListener("click", function () { tai(true); });
    document.getElementById("ccXuat").addEventListener("click", xuat);
    document.getElementById("ccIn").addEventListener("click", function () { w.print(); });
    if (LOAI_NS) {
        if (q0.get("loai") != null) LOAI_NS.value = q0.get("loai");
        LOAI_NS.addEventListener("change", function () { var q = new URLSearchParams(location.search); q.set("loai", LOAI_NS.value); history.replaceState(null, "", location.pathname + "?" + q.toString()); if (st.d) ve(); });
    }
    /* ---------- 11/12/2026 «Mô tả smartbee» hình 38–40: DỰ ÁN CỦA TÔI (tuần) — CTV / người lao động dự án xem chấm công của chính mình.
       CHỈ ĐỌC, dùng lại dữ liệu trang chấm công cá nhân sẵn có: POST /ChamCongNhanVien/QrApi/toi (sp_CL_CHAMNHANH_CaNhan — TuKhai = tự khai, DaDuyet = bảng công).
       Chấm / khai / đề xuất vẫn ở trang gốc /ChamCongNhanVien/Qr?toi=1; tổng dự án (người quản lý) mở màn gốc Chấm công sản lượng (ẩn khi không có quyền). ---------- */
    var da = { d: null, lech: 0, xem: "ngay", ma: 0 };
    var TTDA = { 0: ["cam", "Chờ xác nhận"], 2: ["xanh", "Tạm tính"], 1: ["ok", "Đã xác nhận"], 9: ["do", "Từ chối"] };
    function isoN(x) { return x.getFullYear() + "-" + ("0" + (x.getMonth() + 1)).slice(-2) + "-" + ("0" + x.getDate()).slice(-2); }
    function veDuAn() {
        BEN.hidden = true; LUOI.classList.add("ttn-luoi--mot");
        if (da.d) { veDuAnTuan(); return; }
        var ma = ++da.ma;
        BANG.innerHTML = '<div class="ttn-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang tải chấm công dự án của bạn…</div>'; THE.innerHTML = "";
        fetch("/ChamCongNhanVien/QrApi/toi", { method: "POST", headers: { "Content-Type": "application/json" }, body: "{}", credentials: "same-origin", cache: "no-store" })
            .then(function (r) { return r.json(); })
            .then(function (r) { if (ma !== da.ma) return; if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Không tải được dữ liệu."); da.d = r.Data || {}; if (st.hien === "duan") veDuAnTuan(); })
            .catch(function (x) { if (ma === da.ma && st.hien === "duan") BANG.innerHTML = '<div class="ttn-rong"><i class="fas fa-exclamation-triangle" aria-hidden="true"></i>' + e(x.message || "Không kết nối được máy chủ.") + "</div>"; });
    }
    function veDuAnTuan() {
        var d = da.d, c = mau("--primary-color", "#2563eb"), cam = mau("--color-warning", "#d97706"), ok = mau("--color-success", "#16a34a");
        if (d.CongTy || (!d.TenDuAn && !(d.TuKhai || []).length && !(d.DaDuyet || []).length)) {
            THE.innerHTML = ""; document.getElementById("ccTieuDe").innerHTML = "Dự án của tôi";
            BANG.innerHTML = '<div class="ttn-rong"><i class="fas fa-hard-hat" aria-hidden="true"></i>Bạn chưa tham gia dự án nào có chấm công sản lượng — chấm công tại công ty xem ở «Tổng hợp» / «Theo tuần».</div>'; return;
        }
        var goc = new Date((d.Ngay || isoN(new Date())) + "T00:00:00"); goc.setDate(goc.getDate() - ((goc.getDay() + 6) % 7) + da.lech * 7);
        var ngs = [], i, x; for (i = 0; i < 7; i++) { x = new Date(goc); x.setDate(goc.getDate() + i); ngs.push(isoN(x)); }
        var map = {}; (d.TuKhai || []).forEach(function (k) { (map[k.Ngay] = map[k.Ngay] || {}).k = k; }); (d.DaDuyet || []).forEach(function (k) { (map[k.Ngay] = map[k.Ngay] || {}).d = k; });
        var dm = function (s) { return s.slice(8, 10) + "/" + s.slice(5, 7); }, sum = function (a, f) { return a.reduce(function (t, v) { return t + n(v[f]); }, 0); };
        var T = { hc: 0, ot: 0, sl: 0, ngay: 0 }, cv = {}, hang = [];
        ngs.forEach(function (ng, j) {
            var o = map[ng] || {}, k = o.k, dd = o.d, tt = k ? TTDA[k.TrangThai] : (dd ? TTDA[1] : null);
            var viec = dd && (dd.Viec || []).length ? dd.Viec : (k ? k.Dong || [] : []);
            var hc = dd && dd.TGian != null ? n(dd.TGian) : sum(viec, "TGian"), ot = dd && dd.OT_TGian != null ? n(dd.OT_TGian) : sum(viec, "OT_TGian");
            var sl = sum(viec, "KLuong") + sum(viec, "OT_KLuong");
            if (hc || ot || sl) T.ngay++; T.hc += hc; T.ot += ot; T.sl += sl;
            viec.forEach(function (v) { if (!(n(v.TGian) || n(v.KLuong) || n(v.OT_TGian) || n(v.OT_KLuong))) return; var t = v.TenGoi || "Việc", g = cv[t] = cv[t] || { hc: 0, ot: 0, sl: 0, ngay: {} }; g.hc += n(v.TGian); g.ot += n(v.OT_TGian); g.sl += n(v.KLuong) + n(v.OT_KLuong); g.ngay[ng] = 1; });
            var gv = (k && k.GioVao) || (dd && dd.GioVao), gr = (k && k.GioRa) || (dd && dd.GioRa);
            var vs = viec.filter(function (v) { return n(v.TGian) || n(v.KLuong) || n(v.OT_TGian) || n(v.OT_KLuong); });
            hang.push("<tr class='" + (j === 5 ? "ttn-t7" : j === 6 ? "ttn-cn" : "") + "'><td class='ttn-dang'><b>" + ["T2", "T3", "T4", "T5", "T6", "T7", "CN"][j] + "</b> " + dm(ng) + "</td><td>" + e(gv || "–") + "</td><td>" + e(gr || "–") + "</td>" +
                "<td class='ttn-so'>" + (hc ? so(hc) : "–") + "</td><td class='ttn-so ttn-ot'>" + (ot ? so(ot) : "–") + "</td>" +
                "<td class='ttn-vc'>" + (vs.map(function (v) { return "<div>" + e(v.TenGoi || "Việc") + "</div>"; }).join("") || (j >= 5 ? "<span class='ttn-phu'>Không làm việc</span>" : "–")) + "</td>" +
                "<td class='ttn-so'>" + (vs.map(function (v) { var q = n(v.KLuong) + n(v.OT_KLuong); return "<div>" + (q ? so(q, 0) : "–") + "</div>"; }).join("") || "–") + "</td>" +
                "<td class='ttn-vc'>" + e((k && k.GhiChu) || "") + "</td>" +
                "<td>" + (tt ? "<span class='ttn-b ttn-b--" + tt[0] + "'>" + tt[1] + "</span>" : "<span class='ttn-phu'>Chưa chấm</span>") + "</td></tr>");
        });
        THE.innerHTML = the("fas fa-briefcase", c, "Công HC tuần", so(T.hc) + " <small>giờ</small>", "Tổng giờ hành chính trong tuần (đã xác nhận theo bảng công, chưa xác nhận theo phần tự khai)") +
            the("far fa-clock", c, "Công OT tuần", so(T.ot) + " <small>giờ</small>", "Tổng giờ tăng ca trong tuần") +
            the("fas fa-layer-group", c, "Sản lượng tuần", so(T.sl, 0), "Tổng khối lượng các công việc (đơn vị theo từng công việc)") +
            the("far fa-calendar-check", c, "Ngày có công", T.ngay + " / 7", "Số ngày trong tuần có giờ công hoặc sản lượng");
        document.getElementById("ccTieuDe").innerHTML = "Dự án: " + e(d.TenDuAn || "—") + (d.MaDuAn ? " <small>(" + e(d.MaDuAn) + ")</small>" : "") + (d.Ca && d.Ca.TenCa ? " <small>· " + e(d.Ca.TenCa) + (d.Ca.BatDau ? " " + e(d.Ca.BatDau) + "–" + e(d.Ca.KetThuc || "") : "") + "</small>" : "");
        var dau = "<div class='ttn-da-dau'><span class='ttn-tuan'><button type='button' class='ttn-tuan-n' data-dt='-1' aria-label='Tuần trước'" + (da.lech <= -12 ? " disabled" : "") + ">‹</button><b>Tuần " + dm(ngs[0]) + " – " + dm(ngs[6]) + "/" + ngs[6].slice(0, 4) + "</b><button type='button' class='ttn-tuan-n' data-dt='1' aria-label='Tuần sau'" + (da.lech >= 0 ? " disabled" : "") + ">›</button></span>" +
            "<div class='ttn-gat ttn-gat--da' role='tablist'>" + [["ngay", "far fa-calendar-alt", "Chấm công theo ngày"], ["tuan", "fas fa-chart-bar", "Tổng hợp tuần"]].map(function (t) { return "<button type='button' data-dx='" + t[0] + "' aria-pressed='" + (da.xem === t[0]) + "'><i class='" + t[1] + "' aria-hidden='true'></i>" + t[2] + "</button>"; }).join("") + "</div>" +
            "<a class='ttn-da-lk' href='/ChamCongNhanSuDuAn' title='Tổng hợp chấm công cả dự án theo tuần (người quản lý) — màn Chấm công sản lượng'><i class='fas fa-users' aria-hidden='true'></i>Tổng dự án (tuần)</a></div>";
        var than;
        if (da.xem === "tuan") {
            var ks = Object.keys(cv);
            than = "<table class='ttn-bang ttn-bang--da'><thead><tr><th>Công việc</th><th>Số ngày</th><th>Công HC (giờ)</th><th>Công OT (giờ)</th><th>Sản lượng thực hiện</th></tr></thead><tbody>" +
                (ks.map(function (t) { var g = cv[t]; return "<tr><td class='ttn-vc'>" + e(t) + "</td><td class='ttn-so'>" + Object.keys(g.ngay).length + "</td><td class='ttn-so'>" + so(g.hc) + "</td><td class='ttn-so ttn-ot'>" + so(g.ot) + "</td><td class='ttn-so'><b>" + so(g.sl, 0) + "</b></td></tr>"; }).join("") || "<tr><td colspan='5' class='ttn-rong'>Tuần này chưa có công việc nào.</td></tr>") +
                "</tbody><tfoot><tr><td>Tổng tuần</td><td class='ttn-so'>" + T.ngay + "</td><td class='ttn-so'>" + so(T.hc) + "</td><td class='ttn-so'>" + so(T.ot) + "</td><td class='ttn-so'>" + so(T.sl, 0) + "</td></tr></tfoot></table>";
        } else {
            than = "<table class='ttn-bang ttn-bang--da'><thead><tr><th>Ngày</th><th>Bắt đầu</th><th>Kết thúc</th><th>Công HC<br>(giờ)</th><th>Công OT<br>(giờ)</th><th>Công việc</th><th>SL thực hiện</th><th>Ghi chú / kết quả</th><th>Trạng thái</th></tr></thead><tbody>" + hang.join("") +
                "</tbody><tfoot><tr><td colspan='3'>Tổng tuần (" + T.ngay + " ngày)</td><td class='ttn-so'>" + so(T.hc) + "</td><td class='ttn-so'>" + so(T.ot) + "</td><td></td><td class='ttn-so'>" + so(T.sl, 0) + "</td><td colspan='2'></td></tr></tfoot></table>";
        }
        BANG.innerHTML = dau + "<div class='ttn-cuon'>" + than + "</div>" +
            "<div class='ttn-da-chan'><span class='ttn-phu'><i class='fas fa-info-circle' aria-hidden='true'></i> Ngày đã xác nhận lấy số theo bảng công; ngày chưa xác nhận lấy theo phần bạn tự khai. Công HC tối đa 8 giờ/ngày, phần vượt tính OT.</span>" +
            "<a class='btn btn-primary ttn-nut' href='/ChamCongNhanVien/Qr?toi=1'><i class='fas fa-fingerprint' aria-hidden='true'></i><span>Chấm công · khai sản lượng hôm nay</span></a></div>";
        BANG.querySelectorAll("[data-dt]").forEach(function (b) { b.onclick = function () { da.lech += +b.getAttribute("data-dt"); veDuAnTuan(); }; });
        BANG.querySelectorAll("[data-dx]").forEach(function (b) { b.onclick = function () { da.xem = b.getAttribute("data-dx"); veDuAnTuan(); }; });
        if (w.sbAnKhongQuyen && w.sbAnKhongQuyen.quet) try { w.sbAnKhongQuyen.quet(BANG); } catch (x2) { }
    }
    if (q0.get("xem") === "duan") { var bDa = document.querySelector("#ccHien [data-h='duan']"); if (bDa) setTimeout(function () { bDa.click(); }, 0); }
    tai(false);
})(window, window.jQuery);
