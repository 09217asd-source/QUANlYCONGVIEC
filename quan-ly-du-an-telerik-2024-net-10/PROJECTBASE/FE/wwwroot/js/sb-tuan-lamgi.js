/* SBTuanLamGi — 16/12/2026: tab «Tuần này ai làm gì» ở Dashboard công việc (/DashBoardCongViec/Index#tuan).
   Chủ dự án: «tổng hợp từng cá nhân, cả phòng kết quả công việc theo tuần, theo thời gian … lãnh đạo muốn biết đã làm gì? ai không làm» + «nhớ dùng AI phân tích cho chính xác».
   SBTuanLamGi.mo(el): vẽ tab; SBTuanLamGi.quyen(): Promise {Xem, MoiPhong} (không quản lý ai, không có quyền → không hiện tab).
   API: POST /QuanLyCongViec/TuanLamGiApi/{quyen|ds|ct|canlam|ai|xuat} → dbo.sp_QCV_TuanAiLamGi. Phạm vi cắt ở máy chủ.
   Nhắc = cửa sổ «Nhắc việc» sẵn có (sbNhac.gui), lãnh đạo xem lại nội dung rồi mới gửi. AI chỉ chạy khi bấm. */
(function (w, d) {
    "use strict";
    if (w.SBTuanLamGi) return;
    var $ = w.jQuery, CSS = "/css/sb-tuan-lamgi.css?v=1616b";
    var TT = { KHONGDL: ["Không thấy dữ liệu", "do"], COMAT: ["Có mặt, chưa khai", "vang"], COVIEC: ["Chưa khai giờ", "vang"], KHAIIT: ["Khai ít", "vang"], NGHI: ["Nghỉ phép", "xam"], DAKHAI: ["Đã khai", "xanh"] };
    var TV = { 4: "chờ duyệt", 5: "có lỗi", 6: "xong" }, THU = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"];
    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function n(v) { return Number(v) || 0; }
    function so(v) { return n(v).toLocaleString("vi-VN", { maximumFractionDigits: 1 }); }
    function iso(x) { return x.getFullYear() + "-" + ("0" + (x.getMonth() + 1)).slice(-2) + "-" + ("0" + x.getDate()).slice(-2); }
    function ngay(s) { s = String(s).slice(0, 10).split("-"); return new Date(+s[0], +s[1] - 1, +s[2]); }
    function dm(s) { s = String(s || "").slice(0, 10).split("-"); return s.length === 3 ? s[2] + "/" + s[1] : ""; }
    function cong(s, k) { var x = ngay(s); x.setDate(x.getDate() + k); return iso(x); }
    function thu2(x) { x = new Date(x.getFullYear(), x.getMonth(), x.getDate()); x.setDate(x.getDate() - (x.getDay() + 6) % 7); return iso(x); }
    function khongDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/gi, "d").toLowerCase(); }
    function goi(lenh, p) {
        return fetch("/QuanLyCongViec/TuanLamGiApi/" + lenh, { method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(p || {}) })
            .then(function (r) { if (r.status === 401) throw new Error("Hết phiên đăng nhập, hãy đăng nhập lại."); if (!r.ok) throw new Error("Không tải được dữ liệu, hãy thử lại."); return r.json(); })
            .then(function (j) { if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || "Không tải được dữ liệu, hãy thử lại."); return j.Data || {}; });
    }
    function bao(loi, t) { var f = loi ? w.showErrorNotify : w.showSuccessNotify; if (f) f(t); else w.alert(t); }
    var _q; function quyen() { return _q || (_q = goi("quyen").catch(function () { _q = null; return { Xem: false }; })); }

    /* lý do ngắn cạnh nhãn: chỉ nói dữ liệu có gì, không kết luận về người */
    function lyDo(x) {
        var l = [], khac = [];
        if (n(x.Xong)) khac.push("xong " + so(x.Xong) + " việc"); if (n(x.Duyet)) khac.push("duyệt " + so(x.Duyet) + " dòng giờ"); if (n(x.CcDa)) khac.push("nhập " + so(x.CcDa) + " lượt chấm công dự án"); if (n(x.Tao)) khac.push("tạo " + so(x.Tao) + " việc");
        if (x.TinhTrang === "KHONGDL") l.push("Không có giờ khai, chấm công hay đơn nghỉ" + (n(x.NgayPm) ? "; có mở phần mềm " + so(x.NgayPm) + " ngày" : ""));
        else if (x.TinhTrang === "COMAT") { l.push(n(x.NgayPm) ? "Có mở phần mềm " + so(x.NgayPm) + " ngày" : "Không mở phần mềm ngày nào"); if (n(x.SoNguoiQL)) l.push("đang quản lý " + so(x.SoNguoiQL) + " người"); }
        else if (x.TinhTrang === "COVIEC") l.push("Nhưng " + khac.join(", "));
        else if (x.TinhTrang === "KHAIIT") l.push("Dưới một nửa giờ làm việc");
        if (n(x.NgayNghi) && x.TinhTrang !== "NGHI") l.push("nghỉ phép " + so(x.NgayNghi) + " ngày");
        if (n(x.NgayNgoai)) l.push("làm từ xa / công tác " + so(x.NgayNgoai) + " ngày");
        if (x.TinhTrang !== "DAKHAI" && x.TinhTrang !== "KHAIIT" && x.KhaiCuoi) l.push("khai gần nhất " + dm(x.KhaiCuoi) + "/" + String(x.KhaiCuoi).slice(0, 4));
        return l.join("; ");
    }

    function mo(el) {
        if (el._tlg) { el._tlg.tai(); return; }
        if (!d.querySelector("link[href*='sb-tuan-lamgi.css']")) { var lk = d.createElement("link"); lk.rel = "stylesheet"; lk.href = CSS; d.head.appendChild(lk); }
        var T2 = thu2(new Date()), S = { kieu: "tuan", tu: T2, den: cong(T2, 6), phong: "", loc: "", tim: "", ds: null, ai: null, aiDang: false, mo: {}, ct: {}, luot: 0 };
        // đầu tuần (thứ 2, thứ 3) tuần này chưa có gì để xem → mở sẵn tuần trước
        var th = new Date().getDay(); if (th === 1 || th === 2) { S.tu = cong(T2, -7); S.den = cong(T2, -1); }
        el.innerHTML = "<div class='tlg'><div class='tlg-thanh'>" +
            "<div class='tlg-ky'><button type='button' class='tlg-nut tlg-vuong' data-l='truoc' aria-label='Kỳ trước' title='Kỳ trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button><b data-k='ky' aria-live='polite'></b><button type='button' class='tlg-nut tlg-vuong' data-l='sau' aria-label='Kỳ sau' title='Kỳ sau'><i class='fas fa-chevron-right' aria-hidden='true'></i></button></div>" +
            "<button type='button' class='tlg-nut' data-l='khoang' aria-expanded='false'><i class='far fa-calendar-alt' aria-hidden='true'></i> Khoảng ngày</button>" +
            "<select class='tlg-nut' data-k='phong' aria-label='Phòng ban'><option value=''>Tất cả phòng</option></select>" +
            "<input class='tlg-nut tlg-tim' type='search' data-k='tim' placeholder='Tìm tên, việc, dự án' aria-label='Tìm tên, việc, dự án' />" +
            "<span class='tlg-day'></span><button type='button' class='tlg-nut' data-l='excel'><i class='far fa-file-excel' aria-hidden='true'></i> Excel</button><button type='button' class='tlg-nut' data-l='word'><i class='far fa-file-word' aria-hidden='true'></i> Word</button></div>" +
            "<div class='tlg-khoang' data-k='khoang' hidden><label>Từ <input type='date' data-k='tu' /></label><label>Đến <input type='date' data-k='den' /></label><button type='button' class='tlg-nut' data-l='xemkhoang'>Xem</button><button type='button' class='tlg-nut' data-l='thang'>Tháng này</button><button type='button' class='tlg-nut' data-l='tuan'>Về theo tuần</button></div>" +
            "<div data-k='than'></div></div>";
        var g = el.firstChild, k = function (t) { return g.querySelector("[data-k='" + t + "']"); };

        function kyTen() { return dm(S.tu) + " – " + dm(S.den) + "/" + S.den.slice(0, 4); }
        function tai() {
            var luot = ++S.luot; S.ds = null; S.ai = null; S.aiDang = false; S.mo = {}; S.ct = {}; S.loc = "";
            k("ky").textContent = (S.kieu === "tuan" ? (S.tu === T2 ? "Tuần này " : S.tu === cong(T2, -7) ? "Tuần trước " : "Tuần ") : "") + kyTen();
            g.querySelector("[data-l='sau']").disabled = cong(S.den, 1) > iso(new Date());
            k("than").innerHTML = "<p class='tlg-cho' role='status'>Đang tải số liệu…</p>";
            return goi("ds", { TuNgay: S.tu, DenNgay: S.den }).then(function (r) {
                if (luot !== S.luot) return; S.ds = r; r.Nguoi = r.Nguoi || []; r.KhongCan = r.KhongCan || [];
                var p = {}; r.Nguoi.forEach(function (x) { if (x.PhongBan) p[x.PhongBan] = 1; }); p = Object.keys(p).sort(function (a, b) { return a.localeCompare(b, "vi"); });
                if (S.phong && p.indexOf(S.phong) < 0) S.phong = "";
                k("phong").innerHTML = "<option value=''>Tất cả phòng</option>" + p.map(function (x) { return "<option" + (x === S.phong ? " selected" : "") + ">" + e(x) + "</option>"; }).join(""); k("phong").hidden = p.length < 2;
                ve();
            }).catch(function (x) { if (luot === S.luot) k("than").innerHTML = "<p class='tlg-cho tlg-loi' role='alert'>" + e(x.message) + " <button type='button' class='tlg-nut' data-l='tailai'>Thử lại</button></p>"; });
        }
        function trongPhong() { return S.ds.Nguoi.filter(function (x) { return !S.phong || x.PhongBan === S.phong; }); }
        var NHOM = { khai: ["DAKHAI", "KHAIIT"], comat: ["COMAT", "COVIEC"], khong: ["KHONGDL"] };
        function ds() {
            var t = khongDau(S.tim.trim());
            return trongPhong().filter(function (x) {
                if (S.loc && NHOM[S.loc].indexOf(x.TinhTrang) < 0) return false;
                return !t || khongDau([x.HoTen, x.UserName, x.PhongBan].concat((x.Viec || []).map(function (v) { return v.Ten + " " + (v.MaDuAn || ""); })).join(" ")).indexOf(t) >= 0;
            });
        }
        function chuaKhai(l) { return l.filter(function (x) { return x.TinhTrang === "COMAT" || x.TinhTrang === "KHONGDL" || x.TinhTrang === "COVIEC"; }); }
        function the(loc, ten, so1, phu, mau) { return "<button type='button' class='tlg-the" + (mau ? " is-" + mau : "") + "'" + (loc ? " data-loc='" + loc + "' aria-pressed='" + (S.loc === loc) + "'" : " disabled") + "><span>" + ten + "</span><b>" + so1 + "</b><small>" + phu + "</small></button>"; }

        function ve() {
            var r = S.ds, P = trongPhong(), dem = function (h) { return P.filter(function (x) { return h.indexOf(x.TinhTrang) >= 0; }).length; };
            var gio = P.reduce(function (a, x) { return a + n(x.Khai); }, 0), tr = P.reduce(function (a, x) { return a + n(x.KhaiTruoc); }, 0);
            if (!r.Nguoi.length) { k("than").innerHTML = "<p class='tlg-cho'>Không có dữ liệu: không có nhân viên nào cần khai việc trong phạm vi bạn được xem.</p>" + veKhongCan(); return; }
            var dangChay = r.DenNgay >= r.HomNay, gan = cong(r.DenNgay, 14) >= r.HomNay;
            k("than").innerHTML = "<div class='tlg-cacthe'>" +
                the("khai", "Đã khai", dem(NHOM.khai) + "<i>/" + P.length + " người</i>", dem(["KHAIIT"]) ? dem(["KHAIIT"]) + " người khai ít" : "có ghi giờ trong kỳ", "xanh") +
                the("comat", "Có mặt hoặc có việc, chưa khai", dem(NHOM.comat), "có chấm công, duyệt hoặc tạo việc", "vang") +
                the("khong", "Không thấy dữ liệu", dem(NHOM.khong), "không khai, không chấm công, không đơn nghỉ", "do") +
                the("", "Tổng giờ khai", so(gio), "kỳ trước " + so(tr) + " giờ") + "</div>" +
                "<p class='tlg-luuy'><i class='fas fa-info-circle' aria-hidden='true'></i> Chưa khai không có nghĩa là không làm việc." + (dangChay ? " Kỳ này chưa kết thúc." : "") + (gan && n(r.KhaiMuonTB) >= 2 ? " Mọi người thường khai muộn khoảng " + so(Math.round(n(r.KhaiMuonTB))) + " ngày nên số của kỳ này còn tăng." : "") + "</p>" +
                "<div class='tlg-hang'><button type='button' class='tlg-nut tlg-chinh' data-l='ai'><i class='fas fa-magic' aria-hidden='true'></i> <span>AI phân tích</span></button>" +
                "<button type='button' class='tlg-nut' data-l='nhac'></button></div><div data-k='ai'></div><div data-k='bang'></div>" + veKhongCan();
            veAi(); veBang();
        }
        function veKhongCan() {
            var l = S.ds.KhongCan.filter(function (x) { return !S.phong || x.PhongBan === S.phong; }); if (!l.length) return "";
            return "<details class='tlg-kc'><summary>" + l.length + " người không cần khai (không tính vào bảng)</summary><ul>" + l.map(function (x) {
                return "<li><span><b>" + e(x.HoTen) + "</b> <small>" + e([x.PhongBan, x.LyDo].filter(Boolean).join(" · ")) + "</small></span>" + (S.ds.MoiPhong ? "<button type='button' class='tlg-nut' data-can='1' data-id='" + e(x.TkId) + "'>Cần khai</button>" : "") + "</li>"; }).join("") + "</ul></details>";
        }
        function veBang() {
            var l = ds(), r = S.ds, ck = chuaKhai(l), nn = g.querySelector("[data-l='nhac']"), ai = {};
            if (nn) { nn.hidden = !ck.length || !(w.sbNhac && w.sbNhac.gui); nn.innerHTML = "<i class='far fa-bell' aria-hidden='true'></i> Nhắc " + ck.length + " người chưa khai"; }
            if (S.ai) (S.ai.Nguoi || []).forEach(function (x) { ai[x.TkId] = x; });
            if (!l.length) { k("bang").innerHTML = "<p class='tlg-cho'>Không có dữ liệu khớp bộ lọc. <button type='button' class='tlg-nut' data-l='boloc'>Bỏ lọc</button></p>"; return; }
            k("bang").innerHTML = "<div class='tlg-cuon'><table class='tlg-bang'><thead><tr><th>Người · phòng</th><th>Tình trạng</th><th class='so'>Có mặt</th><th class='so'>Giờ khai</th><th>Đã làm gì</th></tr></thead><tbody>" + l.map(function (x) {
                var tt = TT[x.TinhTrang] || TT.DAKHAI, ld = lyDo(x), v = x.Viec || [], a = ai[x.TkId], mo = !!S.mo[x.TkId], lech = n(x.Khai) - n(x.KhaiTruoc);
                return "<tr class='tlg-d" + (mo ? " is-mo" : "") + "' data-id='" + e(x.TkId) + "'><td><button type='button' class='tlg-ten' data-mo aria-expanded='" + mo + "'><i class='fas fa-chevron-" + (mo ? "down" : "right") + "' aria-hidden='true'></i><span><b>" + e(x.HoTen) + "</b><small>" + e(x.PhongBan) + "</small></span></button></td>" +
                    "<td><span class='tlg-nhan is-" + tt[1] + "'>" + tt[0] + "</span>" + (ld ? "<small>" + e(ld) + "</small>" : "") + "</td>" +
                    "<td class='so' data-n='Có mặt'>" + so(x.NgayCoMat) + "/" + so(x.NgayLam) + (n(x.CmNghi) ? "<small>+" + so(x.CmNghi) + " ngày nghỉ</small>" : "") + "</td>" +
                    "<td class='so' data-n='Giờ khai'><b>" + so(x.Khai) + "</b><small>" + (n(x.KhaiTruoc) || n(x.Khai) ? (Math.abs(lech) < 0.05 ? "bằng kỳ trước" : (lech > 0 ? "tăng " : "giảm ") + so(Math.abs(lech))) : "") + "</small></td>" +
                    "<td class='tlg-viec'>" + (a && a.LamGi ? "<p>" + e(a.LamGi) + "</p>" : v.length ? "<ul>" + v.slice(0, 3).map(viec).join("") + "</ul>" + (n(x.SoViec) > 3 ? "<small>và " + so(n(x.SoViec) - 3) + " việc khác</small>" : "") : "<small>Chưa ghi việc nào</small>") +
                    (a && a.CanXem ? "<p class='tlg-canxem'><i class='fas fa-exclamation-circle' aria-hidden='true'></i> " + e(a.CanXem) + "</p>" : "") + (n(x.QuaHan) && !(a && a.CanXem) ? "<small class='tlg-do'>" + so(x.QuaHan) + " việc tới hạn chưa xong</small>" : "") + "</td></tr>" +
                    (mo ? "<tr class='tlg-ctd'><td colspan='5'>" + veCt(x) + "</td></tr>" : "");
            }).join("") + "</tbody></table></div>";
        }
        function viec(v) { return "<li>" + nutViec(v.CvId, v.Ten) + (n(v.Gio) ? " <b>" + so(v.Gio) + " giờ</b>" : "") + (TV[v.TT] ? " <small>" + TV[v.TT] + "</small>" : "") + "</li>"; }
        function nutViec(id, ten) { return "<button type='button' class='tlg-lk' data-viec='" + e(id) + "'>" + e(ten) + "</button>"; }
        function veCt(x) {
            var c = S.ct[x.TkId]; if (!c) return "<p class='tlg-cho'>Đang tải từng ngày…</p>"; if (c.loi) return "<p class='tlg-cho tlg-loi'>" + e(c.loi) + "</p>";
            var ngayCo = (c.Ngay || []).filter(function (y) { return n(y.HeSo) > 0 || (y.Dong || []).length || y.Vp || y.Da || y.Ngoai; });
            // khoảng dài (trên 2 tuần): gộp các ngày không có gì thành một dòng cho dễ đọc
            var trong = 0; if ((ngay(S.den) - ngay(S.tu)) / 864e5 > 14) ngayCo = ngayCo.filter(function (y) { var co = (y.Dong || []).length || y.Vp || y.Da || y.Ngoai || y.Nghi; if (!co) trong++; return co; });
            var coMat = function (y) { var a = []; if (y.Vp) a.push(y.Vao ? "vào " + y.Vao + (y.Ra ? ", ra " + y.Ra : ", chưa có giờ ra") : "có chấm công"); if (y.Da) a.push("chấm công dự án"); if (y.Ngoai) a.push(y.Ngoai === "CT" ? "công tác" : "làm từ xa"); if (y.Nghi) a.push("nghỉ phép"); return a.join(" · ") || (n(y.HeSo) > 0 ? "không chấm công" : y.TenNghi || "ngày nghỉ"); };
            var khong = {}; ngayCo.forEach(function (y) { (y.Dong || []).forEach(function (z) { khong[z.CvId] = 1; }); });
            var dsV = function (t, l) { return l.length ? "<div class='tlg-phu'><b>" + t + " (" + l.length + ")</b><ul>" + l.slice(0, 10).map(function (v) { return "<li>" + nutViec(v.CvId, v.Ten) + " <small>" + e([v.MaDuAn, dm(v.Ngay)].filter(Boolean).join(" · ")) + "</small></li>"; }).join("") + (l.length > 10 ? "<li><small>và " + (l.length - 10) + " việc khác</small></li>" : "") + "</ul></div>" : ""; };
            return "<div class='tlg-ct'>" + ngayCo.map(function (y) {
                var D = y.Dong || [], t = ngay(y.Ngay), tong = D.reduce(function (a, z) { return a + (z.TuDong ? 0 : n(z.Gio)); }, 0);
                return "<div class='tlg-ng'><div><b>" + THU[t.getDay()] + " " + dm(y.Ngay) + "</b><small>" + e(coMat(y)) + "</small></div><div>" + (D.length ? "<ul>" + D.map(function (z) {
                    return "<li><b>" + so(z.Gio) + " giờ</b> " + nutViec(z.CvId, z.Ten) + (z.Con && z.Con !== z.Ten ? "<span>" + e(z.Con) + "</span>" : "") + " <small>" + e([z.MaDuAn, TV[z.TT], z.OT ? "tăng ca" : "", z.TuDong ? "giờ tự ghi của phần mềm" : "", z.NgayNhap > cong(y.Ngay, 3) ? "khai ngày " + dm(z.NgayNhap) : ""].filter(Boolean).join(" · ")) + "</small></li>"; }).join("") + "</ul>" : "<small>Chưa khai</small>") + "</div><b class='so'>" + (tong ? so(tong) : "") + "</b></div>";
            }).join("") + (trong ? "<p class='tlg-cho'>" + trong + " ngày làm việc khác không có giờ khai, chấm công hay đơn nghỉ.</p>" : "") + dsV("Việc đã xong nhưng không ghi giờ", (c.ViecXong || []).filter(function (v) { return !khong[v.CvId]; })) + dsV("Việc tạo hoặc giao trong kỳ", c.ViecTao || []) +
                "<div class='tlg-hang'>" + (w.sbNhac && w.sbNhac.gui ? "<button type='button' class='tlg-nut' data-hoi='" + e(x.TkId) + "'><i class='far fa-bell' aria-hidden='true'></i> Hỏi / nhắc người này</button>" : "") + (S.ds.MoiPhong && !n(x.Khai) ? "<button type='button' class='tlg-nut' data-can='0' data-id='" + e(x.TkId) + "'>Người này không cần khai</button>" : "") + "</div></div>";
        }
        function veAi() {
            var o = k("ai"), b = g.querySelector("[data-l='ai']"); if (!o) return; b.disabled = S.aiDang; b.lastElementChild.textContent = S.aiDang ? "AI đang đọc việc của từng người…" : S.ai ? "Phân tích lại" : "AI phân tích";
            if (!S.ai) { o.innerHTML = ""; return; } var a = S.ai;
            o.innerHTML = "<section class='tlg-ai' aria-label='AI phân tích'><header><b>" + (a.Ai ? "Nhận xét của " + e(a.Ai) : "Nhận xét theo số liệu") + "</b><button type='button' class='tlg-nut tlg-vuong' data-l='tatai' aria-label='Đóng nhận xét' title='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></header><p>" + e(a.TomTat) + "</p>" +
                ((a.CanHoi || []).length ? "<b>Nên hỏi lại</b><ul>" + a.CanHoi.map(function (x) { return "<li>" + e(x) + "</li>"; }).join("") + "</ul>" : "") +
                "<small>" + (a.Ai ? "AI chỉ đọc nội dung việc, tên người đã đổi thành mã trước khi gửi. Số giờ lấy từ phần mềm." + (n(a.BoCau) ? " Đã bỏ " + so(a.BoCau) + " câu không khớp số liệu." : "") + (S.phong ? " Nhận xét tính cho mọi phòng bạn được xem." : "") : "AI chưa dùng được (" + e(a.LyDo || "chưa bật") + ") nên phần này dựng thẳng từ số liệu.") + "</small></section>";
        }

        function nhac(l, mot) {
            w.sbNhac.gui({ cua: "Nhắc khai công việc", nguoi: l.map(function (x) { return { Id: x.TkId, Ten: x.HoTen }; }), tieuDe: mot ? "Công việc từ " + dm(S.tu) + " đến " + dm(S.den) : "Khai giúp công việc từ " + dm(S.tu) + " đến " + dm(S.den),
                noiDung: "Phần mềm chưa có đủ giờ khai của bạn trong khoảng " + kyTen() + ". Bạn ghi lại việc đã làm mỗi ngày giúp nhé; nếu nghỉ hoặc đi công tác thì gửi đơn.", url: "/XuLyCongViec", kieu: "MOTLAN", mucDo: "info" });
        }
        function tim(id) { return S.ds.Nguoi.filter(function (x) { return x.TkId === id; })[0]; }
        function chay(nut, p) { nut.disabled = true; return p.catch(function (x) { bao(true, x.message); }).then(function () { nut.disabled = false; }); }
        function dat(tu, den, kieu) { S.tu = tu; S.den = den; S.kieu = kieu; tai(); }

        var LENH = {
            truoc: function () { var dai = Math.round((ngay(S.den) - ngay(S.tu)) / 864e5) + 1; dat(cong(S.tu, -dai), cong(S.den, -dai), S.kieu); },
            sau: function () { var dai = Math.round((ngay(S.den) - ngay(S.tu)) / 864e5) + 1; dat(cong(S.tu, dai), cong(S.den, dai), S.kieu); },
            khoang: function (b) { var o = k("khoang"); o.hidden = !o.hidden; b.setAttribute("aria-expanded", !o.hidden); if (!o.hidden) { datO("tu", S.tu); datO("den", S.den); } },
            xemkhoang: function () { var a = k("tu").value, b = k("den").value; if (!a || !b) return bao(true, "Chọn từ ngày và đến ngày."); if (a > b) return bao(true, "Từ ngày phải trước đến ngày."); if (a > iso(new Date())) return bao(true, "Khoảng ngày này chưa tới."); if ((ngay(b) - ngay(a)) / 864e5 > 92) return bao(true, "Chọn tối đa 3 tháng mỗi lần."); dat(a, b, "khoang"); },
            thang: function () { var x = new Date(); x = iso(new Date(x.getFullYear(), x.getMonth(), 1)); var c = ngay(x); c = iso(new Date(c.getFullYear(), c.getMonth() + 1, 0)); datO("tu", x); datO("den", c); dat(x, c, "khoang"); },
            tuan: function () { k("khoang").hidden = true; g.querySelector("[data-l='khoang']").setAttribute("aria-expanded", "false"); dat(T2, cong(T2, 6), "tuan"); },
            tailai: function () { tai(); }, boloc: function () { S.loc = ""; S.tim = ""; k("tim").value = ""; ve(); },
            ai: function () {
                if (S.aiDang) return; var luot = S.luot; S.aiDang = true; veAi();
                goi("ai", { TuNgay: S.tu, DenNgay: S.den }).then(function (r) { if (luot === S.luot) S.ai = r; }, function (x) { if (luot === S.luot) bao(true, x.message); }).then(function () { if (luot !== S.luot) return; S.aiDang = false; veAi(); veBang(); });
            },
            tatai: function () { S.ai = null; veAi(); veBang(); },
            nhac: function () { var l = chuaKhai(ds()); if (l.length) nhac(l); },
            excel: function (b) { if (S.ds) chay(b, excel()); },
            word: function (b) {
                if (!S.ds) return; chay(b, goi("xuat", { TuNgay: S.tu, DenNgay: S.den }).then(function (r) {
                    var t = atob(r.Data), u = new Uint8Array(t.length); for (var i = 0; i < t.length; i++) u[i] = t.charCodeAt(i);
                    var a = d.createElement("a"); a.href = URL.createObjectURL(new Blob([u], { type: "application/vnd.openxmlformats-officedocument.wordprocessingml.document" })); a.download = r.TenTep; d.body.appendChild(a); a.click(); a.remove(); setTimeout(function () { URL.revokeObjectURL(a.href); }, 30000);
                }));
            }
        };
        function datO(t, v) { var o = k(t); o.value = v; o.dispatchEvent(new Event("change", { bubbles: true })); var p = $ && $(o).data("kendoDatePicker"); if (p) p.value(ngay(v)); }
        function excel() {
            var kd = w.kendo; if (!(kd && kd.ooxml && kd.ooxml.Workbook && kd.saveAs)) return Promise.reject(new Error("Trang này chưa có bộ xuất Excel."));
            var o = function (v, m) { return Object.assign({ value: v == null ? "" : v, vAlign: "top", wrap: true }, m || {}); }, s = function (v) { return o(+n(v).toFixed(2), { format: "#,##0.##", wrap: false }); }, dau = function (l) { return { cells: l.map(function (x) { return { value: x, bold: true, background: "#E8EEF4", wrap: true, vAlign: "center" }; }) }; };
            var ai = {}; ((S.ai && S.ai.Nguoi) || []).forEach(function (x) { ai[x.TkId] = x; }); var l = ds();
            var r1 = l.map(function (x) { var a = ai[x.TkId] || {}; return { cells: [o(x.HoTen), o(x.PhongBan), o((TT[x.TinhTrang] || TT.DAKHAI)[0]), o(lyDo(x)), s(x.NgayCoMat), s(x.NgayLam), s(x.Khai), s(x.OT), s(x.KhaiTruoc), s(x.Xong), s(x.QuaHan), o(a.LamGi || (x.Viec || []).map(function (v) { return v.Ten + (n(v.Gio) ? " (" + so(v.Gio) + " giờ)" : ""); }).join("\n")), o(a.CanXem)] }; });
            var r2 = []; l.forEach(function (x) { (x.Viec || []).forEach(function (v) { r2.push({ cells: [o(x.HoTen), o(x.PhongBan), o(v.MaDuAn), o(v.Ten), o(v.Con), s(v.Gio), o(TV[v.TT] || "đang làm")] }); }); });
            var tr = function (t, w1, h, r) { return { title: t, columns: w1.map(function (x) { return { width: x }; }), rows: [dau(h)].concat(r.length ? r : [{ cells: [o("Không có dữ liệu")] }]), freezePane: { rowSplit: 1 } }; };
            var wb = new kd.ooxml.Workbook({ creator: "SmartBee", sheets: [tr("Từng người", [170, 150, 140, 260, 70, 80, 70, 70, 80, 70, 80, 480, 260], ["Người", "Phòng", "Tình trạng", "Ghi chú", "Ngày có mặt", "Ngày làm việc", "Giờ khai", "Trong đó tăng ca", "Giờ kỳ trước", "Việc xong", "Việc tới hạn chưa xong", "Đã làm gì", "Cần xem"], r1), tr("Từng việc", [170, 150, 110, 420, 420, 70, 90], ["Người", "Phòng", "Dự án", "Việc", "Chi tiết", "Giờ", "Trạng thái"], r2)] });
            return new Promise(function (ok, loi) { try { $.when(wb.toDataURLAsync ? wb.toDataURLAsync() : wb.toDataURL()).then(function (u) { kd.saveAs({ dataURI: u, fileName: "TuanAiLamGi_" + S.tu + "_" + S.den + ".xlsx" }); ok(); }, function () { loi(new Error("Không tạo được tệp Excel.")); }); } catch (x) { loi(x); } });
        }

        g.addEventListener("click", function (ev) {
            var b = ev.target.closest("button"); if (!b || !g.contains(b)) return;
            if (b.dataset.l) return LENH[b.dataset.l](b);
            if (b.dataset.loc) { S.loc = S.loc === b.dataset.loc ? "" : b.dataset.loc; g.querySelectorAll("[data-loc]").forEach(function (x) { x.setAttribute("aria-pressed", x.dataset.loc === S.loc); }); return veBang(); }
            if (b.dataset.viec) { if (w.showModal) w.showModal("/QuanLyCongViec/ShowViewPopup?id=" + encodeURIComponent(b.dataset.viec), "full"); return; }
            if (b.dataset.hoi) return nhac([tim(b.dataset.hoi)], true);
            if (b.dataset.can) { var can = b.dataset.can; return void chay(b, goi("canlam", { TkId: b.dataset.id, Can: can }).then(function () { bao(false, can === "1" ? "Đã đưa vào danh sách cần khai." : "Đã chuyển sang «không cần khai» (mở lại ở cuối trang)."); return tai(); })); }
            if (b.hasAttribute("data-mo")) {
                var id = b.closest("tr").dataset.id, luot = S.luot; S.mo[id] = !S.mo[id]; veBang(); var m = g.querySelector("tr[data-id='" + id + "'] [data-mo]"); if (m) m.focus({ preventScroll: true });
                if (S.mo[id] && (!S.ct[id] || S.ct[id].loi)) goi("ct", { TkId: id, TuNgay: S.tu, DenNgay: S.den }).then(function (r) { return r; }, function (x) { return { loi: x.message }; }).then(function (r) { if (luot !== S.luot) return; S.ct[id] = r; veBang(); });
            }
        });
        k("phong").addEventListener("change", function () { S.phong = this.value; if (S.ds) ve(); });
        var hen; k("tim").addEventListener("input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { S.tim = v; if (S.ds && k("bang")) veBang(); }, 200); });
        el._tlg = { tai: tai }; tai();
    }
    w.SBTuanLamGi = { mo: mo, quyen: quyen };
})(window, document);
