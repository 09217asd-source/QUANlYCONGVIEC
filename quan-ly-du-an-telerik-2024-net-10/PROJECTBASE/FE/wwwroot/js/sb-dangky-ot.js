/* 13/12/2026 — «ĐĂNG KÝ LÀM THÊM NGOÀI GIỜ» — mô-đun dùng chung (trang /ChamCongNhanVien/DangKyOT + nhúng tại chỗ ở màn khác).
   API:  SBDangKyOT.mount(el, { cheDo: 'canhan'|'quanly'|'ketoan', thang: 'yyyy-MM', nhanSuId?, phongBanId?, moId?, trangRieng? })
         → trả { tai(), huy() }.  Tự nạp CSS (/css/sb-dangky-ot.css) + SheetJS khi cần Excel.
   Dữ liệu: POST /ChamCongNhanVien/DangKyOTApi/{ds|chon|luu|huy|xn|duyet|huyduyet|dcgio|ls} → BE → dbo.sp_HR_OT_DANGKY (quyền + phạm vi xét ở SQL).
   Quy trình: 1 nhân sự đăng ký → 2 quản lý trực tiếp xác nhận kết quả → 3 trưởng phòng phê duyệt → 4 ghi nhận vào tính lương
   (máy chủ tạo việc + việc con OT đã duyệt = số giờ phê duyệt; Sổ lương / Nhập giờ công OT tự thấy). Khung nổi có ✕ / Esc / bấm nền. */
(function (w, d) {
    "use strict";
    if (w.SBDangKyOT) return;
    var API = "/ChamCongNhanVien/DangKyOTApi/";
    var TT = {
        CHO_XN: ["Chờ xác nhận", "cam", "far fa-hourglass"],
        CHO_DUYET: ["Chờ phê duyệt", "cam", "fas fa-hourglass-half"],
        DA_DUYET: ["Đã phê duyệt", "ok", "fas fa-check-circle"],
        KHONG_DUYET: ["Không phê duyệt", "do", "fas fa-times-circle"],
        HUY: ["Đã huỷ", "xam", "fas fa-ban"]
    };
    var HD = { THEM: "Đăng ký", SUA: "Sửa", HUY: "Huỷ", XN: "Xác nhận kết quả", KHONG_XN: "Không xác nhận", DUYET: "Phê duyệt", KHONG_DUYET: "Không phê duyệt", HUY_DUYET: "Huỷ duyệt", DC_GIO: "Điều chỉnh giờ" };
    var DAT = { 1: "Đạt", 2: "Đạt một phần", 0: "Không đạt" };

    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function n(v) { v = Number(v); return isFinite(v) ? v : 0; }
    function so(v, k) { return n(v).toLocaleString("vi-VN", { minimumFractionDigits: 0, maximumFractionDigits: k == null ? 0 : k }); }
    function boDau(s) { return w.sbBoDau ? w.sbBoDau(s) : String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function ngayVn(s) { var m = /^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{2}:\d{2}))?/.exec(s || ""); return m ? m[3] + "/" + m[2] + (m[4] ? " " + m[4] : "/" + m[1]) : ""; }
    function thangNay() { var t = new Date(); return t.getFullYear() + "-" + ("0" + (t.getMonth() + 1)).slice(-2); }
    function homNay() { var t = new Date(); return t.getFullYear() + "-" + ("0" + (t.getMonth() + 1)).slice(-2) + "-" + ("0" + t.getDate()).slice(-2); }
    function nhan(tt) { var x = TT[tt] || TT.CHO_XN; return '<span class="dkot-b dkot-b--' + x[1] + '"><i class="' + x[2] + '" aria-hidden="true"></i>' + x[0] + "</span>"; }

    function goi(lenh, du) {
        return fetch(API + lenh, { method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, credentials: "same-origin", body: JSON.stringify(du || {}) })
            .then(function (r) {
                if (r.status === 401) { if (w.sbKhoaPhien) w.sbKhoaPhien(); throw new Error("Hết phiên đăng nhập."); }
                return r.json();
            })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Không thực hiện được."); return r.Data; });
    }
    function napCss() {
        if (d.querySelector('link[href*="sb-dangky-ot.css"]')) return;
        var l = d.createElement("link"); l.rel = "stylesheet"; l.href = "/css/sb-dangky-ot.css?v=1312a"; d.head.appendChild(l);
    }
    var _xlsx = null;
    function napXlsx() {
        if (w.XLSX) return Promise.resolve(w.XLSX);
        if (_xlsx) return _xlsx;
        _xlsx = new Promise(function (ok, loi) {
            var s = d.createElement("script"); s.src = "/lib/sheetjs/xlsx.full.min.js"; s.onload = function () { ok(w.XLSX); }; s.onerror = function () { _xlsx = null; loi(new Error("Không nạp được thư viện Excel.")); };
            d.head.appendChild(s);
        });
        return _xlsx;
    }

    /* ---------- khung nổi dùng chung (✕ / Esc / bấm nền) ---------- */
    function khung(tieuDe, htmlThan, nut, opt) {
        opt = opt || {};
        var nen = d.createElement("div"); nen.className = "dkot-nen";
        nen.innerHTML = '<div class="dkot-hop' + (opt.rong ? " dkot-hop--rong" : "") + '" role="dialog" aria-modal="true" aria-label="' + e(tieuDe) + '">' +
            '<div class="dkot-hop-dau"><h3>' + e(tieuDe) + '</h3><button type="button" class="dkot-dong" aria-label="Đóng" title="Đóng (Esc)"><i class="fas fa-times" aria-hidden="true"></i></button></div>' +
            '<div class="dkot-hop-than">' + htmlThan + '</div>' +
            '<div class="dkot-hop-chan sb-hang-nut"><div class="dkot-loi" role="alert"></div>' + (nut || "") + '<button type="button" class="btn btn-default dkot-huybo">Đóng</button></div></div>';
        d.body.appendChild(nen);
        function dong() { d.removeEventListener("keydown", phim, true); if (nen.parentNode) nen.parentNode.removeChild(nen); if (opt.khiDong) opt.khiDong(); }
        function phim(ev) { if (ev.key === "Escape") { ev.stopPropagation(); dong(); } }
        d.addEventListener("keydown", phim, true);
        nen.addEventListener("mousedown", function (ev) { if (ev.target === nen) dong(); });
        nen.querySelector(".dkot-dong").onclick = dong; nen.querySelector(".dkot-huybo").onclick = dong;
        var o = nen.querySelector("input:not([type=hidden]):not([readonly]),select,textarea"); if (o) setTimeout(function () { try { o.focus(); } catch (er) { } }, 30);
        return { el: nen, dong: dong, loi: function (m) { nen.querySelector(".dkot-loi").textContent = m || ""; } };
    }
    function hoiLyDo(tieuDe, nhanNut, batBuoc) {
        return new Promise(function (ok) {
            var k = khung(tieuDe, '<label class="dkot-o dkot-o--day"><span>Lý do' + (batBuoc ? " *" : "") + '</span><textarea rows="3" maxlength="500" data-f="lydo"></textarea></label>',
                '<button type="button" class="btn btn-default dkot-nut-chinh" data-l="ok"><i class="fas fa-check" aria-hidden="true"></i><span>' + e(nhanNut) + "</span></button>", { khiDong: function () { ok(null); } });
            k.el.querySelector('[data-l="ok"]').onclick = function () {
                var v = k.el.querySelector('[data-f="lydo"]').value.trim();
                if (batBuoc && !v) { k.loi("Nhập lý do."); return; }
                var f = ok; ok = function () { }; k.dong(); f(v);
            };
        });
    }

    function mount(el, cfg) {
        if (!el) return null;
        napCss();
        cfg = cfg || {};
        var st = {
            cheDo: (cfg.cheDo || "").toLowerCase(), thang: /^\d{4}-\d{2}$/.test(cfg.thang || "") ? cfg.thang : thangNay(), nhanSuId: cfg.nhanSuId || null,
            phongBanId: cfg.phongBanId || null, xem: "ns", d: null, ma: 0, chon: {}, mo: {}, moId: cfg.moId || "", tim: "", nhom: "", tk: "", tt: "", cv: null
        };
        if (st.cheDo === "quanly" && !cfg.thang && !cfg.moId) st.tt = "CHOTOI";
        var nhung = !cfg.trangRieng;
        el.classList.add("dkot"); if (nhung) el.classList.add("dkot--nhung");
        el.innerHTML =
            (nhung ? "" : '<div class="dkot-dau"><h1><i class="far fa-clock" aria-hidden="true"></i>Đăng ký làm thêm ngoài giờ <small>(OT)</small></h1>' +
                '<p>Khai báo, phân bổ và xác nhận giờ OT theo dự án, có xác định kết quả cần đạt và phê duyệt của quản lý.</p></div>') +
            '<div class="dkot-che" role="group" aria-label="Phạm vi" hidden></div>' +
            '<div class="dkot-loc">' +
            '<label class="dkot-o"><span>Kỳ OT</span><select data-f="ky" aria-label="Kỳ OT"><option>Tháng</option></select></label>' +
            '<div class="dkot-o dkot-o--thang"><span>Tháng</span><div class="dkot-thang"><button type="button" data-l="lui" aria-label="Tháng trước" title="Tháng trước"><i class="fas fa-chevron-left" aria-hidden="true"></i></button>' +
            '<input type="month" data-f="thang" aria-label="Tháng" /><button type="button" data-l="toi" aria-label="Tháng sau" title="Tháng sau"><i class="fas fa-chevron-right" aria-hidden="true"></i></button></div></div>' +
            '<label class="dkot-o"><span>Nhóm NS</span><select data-f="nhom" aria-label="Nhóm nhân sự"><option value="">Tất cả</option><option>NS01</option><option>NS02</option><option>NS03</option><option>NS04</option><option value="KHAC">Chưa phân loại</option></select></label>' +
            '<label class="dkot-o"><span>Phòng ban</span><select data-f="pb" aria-label="Phòng ban"><option value="">Tất cả</option></select></label>' +
            '<label class="dkot-o"><span>Nhân sự</span><select data-f="tk" aria-label="Nhân sự"><option value="">Tất cả</option></select></label>' +
            '<label class="dkot-o"><span>Trạng thái</span><select data-f="tt" aria-label="Trạng thái"><option value="">Tất cả (trừ đã huỷ)</option><option value="CHOTOI">Chờ tôi xử lý</option>' +
            '<option value="CHO">Đang chờ</option><option value="CHO_XN">Chờ xác nhận</option><option value="CHO_DUYET">Chờ phê duyệt</option><option value="DA_DUYET">Đã phê duyệt</option>' +
            '<option value="KHONG_DUYET">Không phê duyệt</option><option value="HUY">Đã huỷ</option></select></label></div>' +
            '<div class="dkot-khoa" hidden><i class="fas fa-lock" aria-hidden="true"></i> Tháng này đã chi lương — chỉ xem, không thêm / sửa / duyệt.</div>' +
            '<div class="dkot-the" aria-live="polite"></div>' +
            '<section class="dkot-khoi">' +
            '<div class="dkot-thanh"><div class="dkot-thanh-trai sb-hang-nut">' +
            '<button type="button" class="btn btn-default dkot-nut-chinh" data-l="them"><i class="fas fa-plus" aria-hidden="true"></i><span>Thêm đăng ký OT</span></button>' +
            '<button type="button" class="btn btn-default" data-l="nhap"><i class="fas fa-file-import" aria-hidden="true"></i><span>Nhập từ Excel</span></button>' +
            '<button type="button" class="btn btn-default" data-l="xuat"><i class="fas fa-file-excel" aria-hidden="true"></i><span>Xuất Excel</span></button>' +
            '<div class="dkot-them"><button type="button" class="btn btn-default dkot-nut-ico" data-l="khac" aria-haspopup="true" aria-expanded="false" title="Thêm"><i class="fas fa-ellipsis-h" aria-hidden="true"></i><span class="sr-only">Thêm</span></button>' +
            '<div class="dkot-menu" role="menu" hidden><button type="button" role="menuitem" data-l="mau"><i class="fas fa-download" aria-hidden="true"></i>Tải tệp mẫu nhập Excel</button>' +
            '<a role="menuitem" href="/Luong/GioOT?sbph=luong"><i class="far fa-clock" aria-hidden="true"></i>Nhập giờ công OT (Sổ lương)</a>' +
            '<button type="button" role="menuitem" data-l="qt"><i class="fas fa-sitemap" aria-hidden="true"></i>Quy trình &amp; ghi chú</button></div></div>' +
            '<input type="file" accept=".xlsx,.xls,.csv" data-f="tep" hidden /></div>' +
            '<div class="dkot-thanh-phai"><div class="dkot-gat" role="group" aria-label="Xem theo"><button type="button" data-x="ns" aria-pressed="true"><i class="far fa-user" aria-hidden="true"></i>Theo nhân sự</button>' +
            '<button type="button" data-x="da" aria-pressed="false"><i class="fas fa-project-diagram" aria-hidden="true"></i>Theo dự án</button></div>' +
            '<label class="dkot-tim"><input type="search" data-f="tim" placeholder="Tìm mã, họ tên, dự án, nội dung…" aria-label="Tìm" /><i class="fas fa-search" aria-hidden="true"></i></label></div></div>' +
            '<div class="dkot-loat" hidden></div>' +
            '<div class="dkot-cuon"><div class="dkot-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang tải…</div></div>' +
            '</section>' +
            '<details class="dkot-qt"' + (nhung ? "" : " open") + '><summary><i class="fas fa-sitemap" aria-hidden="true"></i>Quy trình xác nhận giờ OT &amp; ghi chú</summary>' +
            '<ol class="dkot-buoc"><li><b>1</b><span>Nhân sự đăng ký OT<small>nội dung, kết quả cần đạt, số giờ</small></span></li>' +
            '<li><b>2</b><span>Quản lý trực tiếp xác nhận kết quả<small>đạt / đạt một phần / không đạt</small></span></li>' +
            '<li><b>3</b><span>Trưởng phòng phê duyệt<small>điều chỉnh số giờ được duyệt</small></span></li>' +
            '<li><b>4</b><span>Ghi nhận vào tính lương<small>tự động vào Sổ lương</small></span></li></ol>' +
            '<ul class="dkot-gc"><li>Số giờ OT tính lương = số giờ được phê duyệt (ghi thành việc OT đã duyệt trong dự án — cùng nguồn Sổ lương, không khai lại ở công việc).</li>' +
            '<li>Đơn giá OT dự kiến theo nhóm NS và quy chế tiền lương (lương giờ × 150% ngày thường / 200% ngày nghỉ / 300% ngày lễ); tiền thật do Sổ lương tính.</li>' +
            '<li>Kết quả cần đạt là căn cứ để quản lý xác nhận. Tháng đã chi lương thì khoá sửa.</li></ul></details>';

        function q(s) { return el.querySelector(s); }
        var oThang = q('[data-f="thang"]'), oNhom = q('[data-f="nhom"]'), oPb = q('[data-f="pb"]'), oTk = q('[data-f="tk"]'), oTt = q('[data-f="tt"]'), oTim = q('[data-f="tim"]'),
            oThe = q(".dkot-the"), oBang = q(".dkot-cuon"), oLoat = q(".dkot-loat"), oChe = q(".dkot-che"), oTep = q('[data-f="tep"]'), oMenu = q(".dkot-menu");
        oThang.value = st.thang; oTt.value = st.tt;

        function quyen() { return (st.d && st.d.Quyen) || {}; }
        function thongBao(m, loai) {
            var t = d.createElement("div"); t.className = "dkot-toast dkot-toast--" + (loai || "ok"); t.setAttribute("role", "status"); t.textContent = m;
            d.body.appendChild(t); setTimeout(function () { t.classList.add("an"); setTimeout(function () { if (t.parentNode) t.parentNode.removeChild(t); }, 400); }, 3200);
        }
        function nhoUrl() {
            if (nhung) return;
            try { var u = new URL(location.href); u.searchParams.set("thang", st.thang); if (st.cheDo) u.searchParams.set("che", st.cheDo); u.searchParams.delete("id"); history.replaceState(null, "", u); } catch (er) { }
        }

        function tai() {
            var m = /^(\d{4})-(\d{2})$/.exec(st.thang); if (!m) return;
            var ma = ++st.ma; nhoUrl();
            oBang.innerHTML = '<div class="dkot-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang tải…</div>'; oThe.innerHTML = "";
            goi("ds", { Nam: +m[1], Thang: +m[2], CheDo: st.cheDo || "canhan", Nhom: st.nhom || null, PhongBanId: st.phongBanId || null, TkId: st.tk || null, NhanSuId: st.nhanSuId || null, TrangThai: st.tt || null })
                .then(function (data) {
                    if (ma !== st.ma) return;
                    st.d = data || {}; st.chon = {};
                    veChe(); veLoc(); ve();
                    if (st.moId) { var id = st.moId.toUpperCase(); st.moId = ""; var tr = oBang.querySelector('tr[data-id="' + id + '"]'); if (tr) { st.mo[id] = 1; ve(); tr = oBang.querySelector('tr[data-id="' + id + '"]'); if (tr) tr.scrollIntoView({ block: "center" }); } }
                }, function (er) {
                    if (ma !== st.ma) return; st.d = null;
                    oBang.innerHTML = '<div class="dkot-rong dkot-rong--loi"><i class="fas fa-exclamation-triangle" aria-hidden="true"></i> ' + e(er.message) + "</div>";
                });
        }
        function veChe() {
            var Q = quyen(), ds = [["canhan", "far fa-user", "Của tôi"]];
            if (Q.LaQuanLy) ds.push(["quanly", "fas fa-user-check", "Người tôi quản lý"]);
            if (Q.XemHet || Q.LaCeo) ds.push(["ketoan", "fas fa-building", "Toàn công ty"]);
            oChe.hidden = ds.length < 2 || !!st.nhanSuId;
            var cur = st.cheDo || "canhan";
            oChe.innerHTML = ds.map(function (x) { return '<button type="button" data-che="' + x[0] + '" aria-pressed="' + (x[0] === cur) + '"><i class="' + x[1] + '" aria-hidden="true"></i>' + x[2] + "</button>"; }).join("");
            q('[data-l="them"]').hidden = !Q.Them || !!st.d.Khoa; q('[data-l="nhap"]').hidden = !Q.Them || !!st.d.Khoa;
            q(".dkot-khoa").hidden = !st.d.Khoa;
        }
        function veLoc() {
            var D = st.d || {};
            var cu = st.phongBanId || "";
            oPb.innerHTML = '<option value="">Tất cả</option>' + (D.DsPhongBan || []).map(function (x) { return '<option value="' + e(x.Id) + '">' + e(x.Ten) + "</option>"; }).join("");
            if (cu && !oPb.querySelector('option[value="' + cu + '"]')) oPb.insertAdjacentHTML("beforeend", '<option value="' + e(cu) + '">(đang chọn)</option>');
            oPb.value = cu;
            var ck = st.tk || "";
            oTk.innerHTML = '<option value="">Tất cả</option>' + (D.DsNguoi || []).sort(function (a, b) { return String(a.Ten).localeCompare(String(b.Ten), "vi"); })
                .map(function (x) { return '<option value="' + e(x.Id) + '">' + e(x.Ten) + (x.UserName ? " (" + e(x.UserName) + ")" : "") + "</option>"; }).join("");
            if (ck && !oTk.querySelector('option[value="' + ck + '"]')) oTk.insertAdjacentHTML("beforeend", '<option value="' + e(ck) + '">(đang chọn)</option>');
            oTk.value = ck;
            var motNguoi = (st.cheDo || "canhan") === "canhan" || !!st.nhanSuId;
            oTk.closest(".dkot-o").hidden = motNguoi; oPb.closest(".dkot-o").hidden = motNguoi; oNhom.closest(".dkot-o").hidden = motNguoi;
        }
        function loc() {
            var tq = boDau(st.tim.trim());
            return ((st.d && st.d.Ds) || []).filter(function (x) {
                return !tq || boDau([x.HoTen, x.UserName, x.MaNhanSu, x.MaDuAn, x.TenDuAn, x.NoiDung, x.KetQuaCanDat, x.PhongBan].join(" ")).indexOf(tq) >= 0;
            });
        }
        function theSo(ic, mau, nhanT, gt, phu, loc1) {
            return '<button type="button" class="dkot-k" style="--dkot-k:var(' + mau + ')"' + (loc1 ? ' data-loc="' + loc1 + '" title="Bấm để lọc"' : " disabled") + '><i class="' + ic + '" aria-hidden="true"></i><div><small>' + e(nhanT) + "</small><b>" + gt + "</b>" + (phu ? "<em>" + phu + "</em>" : "") + "</div></button>";
        }
        function tien(x) { return x.ThanhTien == null ? '<span class="dkot-an" title="Chỉ người đó, kế toán / quyền Duyệt xem được">—</span>' : so(x.ThanhTien); }
        function ve() {
            var D = st.d || {}, T = D.Tong || {}, ds = loc();
            var tg = 0, td = 0, tt = 0, coTien = false;
            ds.forEach(function (x) { if (x.TrangThai !== "HUY") tg += n(x.SoGioDK); if (x.TrangThai === "DA_DUYET") td += n(x.SoGioDuyet); if (x.ThanhTien != null && x.TrangThai !== "HUY" && x.TrangThai !== "KHONG_DUYET") { tt += n(x.ThanhTien); coTien = true; } });
            oThe.innerHTML =
                theSo("far fa-clock", "--primary-color", "Tổng đăng ký OT (giờ)", so(T.TongGio, 2), so(T.SoNguoi) + " người", "") +
                theSo("fas fa-check-circle", "--success-color", "Đã phê duyệt", so(T.GioDuyet, 2) + " <small>giờ</small>", "", "DA_DUYET") +
                theSo("fas fa-hourglass-half", "--warning-color", "Chờ duyệt", so(T.GioCho, 2) + " <small>giờ</small>", T.SoChoToi ? so(T.SoChoToi) + " chờ bạn xử lý" : so(T.SoCho) + " đăng ký", T.SoChoToi ? "CHOTOI" : "CHO") +
                theSo("fas fa-times-circle", "--danger-color", "Không phê duyệt", so(T.GioKhong, 2) + " <small>giờ</small>", "", "KHONG_DUYET") +
                theSo("fas fa-coins", "--primary-color", "Chi phí OT dự kiến (đ)", so(T.ChiPhi), T.CoAnTien ? "chỉ phần bạn được xem" : "theo đơn giá dự kiến", "") +
                theSo("fas fa-tasks", "--primary-color", "Số nhiệm vụ / kết quả", so(T.SoNhiemVu), "", "");
            veLoat();
            if (!ds.length) {
                oBang.innerHTML = '<div class="dkot-rong"><i class="far fa-folder-open" aria-hidden="true"></i><span>Không có đăng ký làm thêm trong tháng / bộ lọc này.</span>' +
                    (quyen().Them && !D.Khoa ? '<button type="button" class="btn btn-default dkot-nut-chinh" data-l="them"><i class="fas fa-plus" aria-hidden="true"></i><span>Thêm đăng ký OT</span></button>' : "") + "</div>";
                return;
            }
            var coCheck = ds.some(function (x) { return x.CoXN || x.CoDuyet || x.CoHuy; });
            var dau = "<thead><tr>" + (coCheck ? '<th class="dkot-c"><input type="checkbox" data-l="tatca" aria-label="Chọn tất cả" /></th>' : "") +
                '<th class="dkot-stt">STT</th><th class="dkot-ns">Nhân sự (mã)</th><th>Nhóm NS</th><th class="dkot-da">Dự án OT</th><th class="dkot-nd">Nội dung – Kết quả cần đạt</th><th>ĐVT</th>' +
                '<th class="so">Đơn giá (đ/giờ)</th><th class="so">Số giờ đăng ký</th><th class="so">Số giờ phê duyệt</th><th class="so">Thành tiền (đ)</th><th>Trạng thái</th><th>Xác nhận quản lý</th><th class="dkot-tt"><span class="sr-only">Thao tác</span></th></tr></thead>';
            var soCot = coCheck ? 14 : 13, stt = 0;
            function dong(x) {
                stt++;
                var mo = !!st.mo[x.Id];
                var xn = x.NguoiPD ? '<b>' + e(x.NguoiPD) + '</b><small>' + ngayVn(x.DuyetLuc) + "</small>" : x.NguoiXN ? '<b>' + e(x.NguoiXN) + '</b><small>' + (DAT[x.DatKetQua] || "") + " · " + ngayVn(x.XacNhanLuc) + "</small>" : '<span class="dkot-mo">' + (x.QuanLy ? "Chờ: " + e(x.QuanLy) : "—") + "</span>";
                var nut = [];
                if (x.CoXN && !x.CoDuyet) nut.push('<button type="button" class="dkot-nn dkot-nn--chinh" data-l="xn" title="Xác nhận kết quả"><i class="fas fa-clipboard-check" aria-hidden="true"></i><span>Xác nhận</span></button>');
                if (x.CoDuyet) nut.push('<button type="button" class="dkot-nn dkot-nn--chinh" data-l="duyet" title="' + (x.TrangThai === "CHO_XN" ? "Xác nhận & phê duyệt" : "Phê duyệt") + '"><i class="fas fa-check" aria-hidden="true"></i><span>' + (x.TrangThai === "CHO_XN" ? "Xác nhận & duyệt" : "Duyệt") + "</span></button>");
                if (x.CoSua) nut.push('<button type="button" class="dkot-nn" data-l="sua" title="Sửa" aria-label="Sửa"><i class="fas fa-pen" aria-hidden="true"></i></button>');
                nut.push('<button type="button" class="dkot-nn" data-l="mo" aria-expanded="' + mo + '" title="Xem chi tiết" aria-label="Xem chi tiết"><i class="fas fa-chevron-' + (mo ? "down" : "right") + '" aria-hidden="true"></i></button>');
                var h = '<tr data-id="' + e(x.Id) + '" class="dkot-dong-' + e(x.TrangThai) + (mo ? " dkot-dang-mo" : "") + '">' +
                    (coCheck ? '<td class="dkot-c">' + (x.CoXN || x.CoDuyet || x.CoHuy ? '<input type="checkbox" data-l="chon" aria-label="Chọn"' + (st.chon[x.Id] ? " checked" : "") + " />" : "") + "</td>" : "") +
                    '<td class="dkot-stt">' + stt + '</td><td class="dkot-ns"><b>' + e(x.HoTen) + '</b><small>' + e(x.MaNhanSu || x.UserName || "") + (x.PhongBan ? " · " + e(x.PhongBan) : "") + "</small></td>" +
                    "<td>" + e(x.Nhom === "KHAC" ? "—" : x.Nhom) + '</td><td class="dkot-da">' + (x.MaDuAn ? "<b>" + e(x.MaDuAn) + "</b>" : "") + "<small>" + e(x.TenDuAn || "") + "</small></td>" +
                    '<td class="dkot-nd"><b>' + e(x.NoiDung) + "</b>" + (x.KetQuaCanDat ? '<small><i class="fas fa-bullseye" aria-hidden="true"></i> ' + e(x.KetQuaCanDat) + "</small>" : "") +
                    '<small class="dkot-ngay"><i class="far fa-calendar" aria-hidden="true"></i> ' + ngayVn(x.Ngay) + (x.TuGio ? " · " + e(x.TuGio) + "–" + e(x.DenGio || "") : "") + (x.HeSo ? " · ×" + so(x.HeSo, 2) : "") + "</small>" +
                    (n(x.OtKhac) > 0 ? '<small class="dkot-canh"><i class="fas fa-exclamation-triangle" aria-hidden="true"></i> Ngày này đã khai OT khác ' + so(x.OtKhac, 2) + " giờ trong công việc</small>" : "") + "</td>" +
                    "<td class=\"dkot-dvt\">" + e(x.DVT || "") + (x.KhoiLuong != null ? "<small>" + so(x.KhoiLuong, 2) + "</small>" : "") + "</td>" +
                    '<td class="so">' + (x.DonGia == null ? '<span class="dkot-an">—</span>' : so(x.DonGia)) + '</td><td class="so">' + so(x.SoGioDK, 2) + '</td><td class="so">' +
                    (x.TrangThai === "DA_DUYET" ? "<b>" + so(x.SoGioDuyet, 2) + "</b>" : x.SoGioXN != null && x.TrangThai === "CHO_DUYET" ? '<span class="dkot-mo" title="Giờ quản lý xác nhận">' + so(x.SoGioXN, 2) + "</span>" : "—") + "</td>" +
                    '<td class="so">' + tien(x) + "</td><td>" + nhan(x.TrangThai) + '</td><td class="dkot-xn">' + xn + '</td><td class="dkot-tt"><div class="dkot-nut-dong">' + nut.join("") + "</div></td></tr>";
                if (mo) h += '<tr class="dkot-ct" data-ct="' + e(x.Id) + '"><td colspan="' + soCot + '">' + chiTiet(x) + "</td></tr>";
                return h;
            }
            var than = "";
            if (st.xem === "da") {
                var nh = {}, thu = [];
                ds.forEach(function (x) { var k = x.DuAnId || "-"; if (!nh[k]) { nh[k] = { x: x, ds: [] }; thu.push(k); } nh[k].ds.push(x); });
                thu.sort(function (a, b) { return String(nh[a].x.MaDuAn || "").localeCompare(String(nh[b].x.MaDuAn || ""), "vi"); });
                thu.forEach(function (k) {
                    var g = nh[k], gio = 0, pd = 0, tien1 = 0;
                    g.ds.forEach(function (x) { if (x.TrangThai !== "HUY") gio += n(x.SoGioDK); if (x.TrangThai === "DA_DUYET") pd += n(x.SoGioDuyet); if (x.ThanhTien != null && x.TrangThai !== "HUY" && x.TrangThai !== "KHONG_DUYET") tien1 += n(x.ThanhTien); });
                    than += '<tr class="dkot-nhom"><td colspan="' + (coCheck ? 8 : 7) + '"><i class="fas fa-project-diagram" aria-hidden="true"></i> <b>' + e(g.x.MaDuAn || "") + "</b> " + e(g.x.TenDuAn || "") + " <small>(" + g.ds.length + ' đăng ký)</small></td><td class="so">' + so(gio, 2) + '</td><td class="so">' + so(pd, 2) + '</td><td class="so">' + (coTien ? so(tien1) : "—") + '</td><td colspan="3"></td></tr>';
                    g.ds.forEach(function (x) { than += dong(x); });
                });
            } else ds.forEach(function (x) { than += dong(x); });
            oBang.innerHTML = '<table class="dkot-bang">' + dau + "<tbody>" + than + "</tbody>" +
                '<tfoot><tr><th colspan="' + (coCheck ? 8 : 7) + '">Tổng cộng</th><td class="so">' + so(tg, 2) + '</td><td class="so">' + so(td, 2) + '</td><td class="so">' + (coTien ? so(tt) : "—") + '</td><td colspan="3"></td></tr></tfoot></table>';
        }
        function chiTiet(x) {
            var dl = function (k, v) { return v == null || v === "" ? "" : "<div><dt>" + e(k) + "</dt><dd>" + v + "</dd></div>"; };
            var nut = [];
            if (x.CoXN) nut.push('<button type="button" class="btn btn-default" data-l="xn"><i class="fas fa-clipboard-check" aria-hidden="true"></i><span>Xác nhận kết quả</span></button>');
            if (x.CoDuyet) nut.push('<button type="button" class="btn btn-default dkot-nut-chinh" data-l="duyet"><i class="fas fa-check" aria-hidden="true"></i><span>' + (x.TrangThai === "CHO_XN" ? "Xác nhận & phê duyệt" : "Phê duyệt") + "</span></button>");
            if (x.CoDuyet || x.CoXN) nut.push('<button type="button" class="btn btn-default dkot-nut-do" data-l="khong"><i class="fas fa-times" aria-hidden="true"></i><span>Không phê duyệt</span></button>');
            if (x.CoSua) nut.push('<button type="button" class="btn btn-default" data-l="sua"><i class="fas fa-pen" aria-hidden="true"></i><span>Sửa</span></button>');
            if (x.CoDcGio) nut.push('<button type="button" class="btn btn-default" data-l="dcgio"><i class="fas fa-sliders-h" aria-hidden="true"></i><span>Điều chỉnh giờ duyệt</span></button>');
            if (x.CoHuyDuyet) nut.push('<button type="button" class="btn btn-default" data-l="huyduyet"><i class="fas fa-undo" aria-hidden="true"></i><span>Huỷ duyệt</span></button>');
            if (x.CoHuy) nut.push('<button type="button" class="btn btn-default dkot-nut-do" data-l="huy"><i class="fas fa-ban" aria-hidden="true"></i><span>Huỷ đăng ký</span></button>');
            if (x.CongViecOTId) nut.push('<a class="btn btn-default" href="/QuanLyCongViec/Index?module=phanViec&moViec=' + e(x.CongViecOTId) + '"><i class="fas fa-external-link-alt" aria-hidden="true"></i><span>Việc OT đã ghi nhận</span></a>');
            return '<div class="dkot-ct-luoi"><dl class="dkot-dl">' +
                dl("Ngày làm thêm", ngayVn(x.Ngay) + (x.TuGio ? " · " + e(x.TuGio) + "–" + e(x.DenGio || "") : "")) +
                dl("Dự án", e((x.MaDuAn ? x.MaDuAn + " · " : "") + (x.TenDuAn || ""))) +
                dl("Việc liên quan", x.TenViecLq ? e(x.TenViecLq) : "") +
                dl("Nội dung", e(x.NoiDung)) + dl("Kết quả cần đạt", e(x.KetQuaCanDat || "")) +
                dl("Khối lượng", x.KhoiLuong != null ? so(x.KhoiLuong, 2) + " " + e(x.DVT || "") : "") +
                dl("Kết quả thực hiện (tự báo)", e(x.KetQuaThucHien || "")) +
                dl("Xác nhận quản lý", x.NguoiXN ? e(x.NguoiXN) + " · " + (DAT[x.DatKetQua] || "") + (x.SoGioXN != null ? " · " + so(x.SoGioXN, 2) + " giờ" : "") + (x.KetQuaXacNhan ? " — " + e(x.KetQuaXacNhan) : "") : "") +
                dl("Phê duyệt", x.NguoiPD ? e(x.NguoiPD) + " · " + ngayVn(x.DuyetLuc) + (x.TrangThai === "DA_DUYET" ? " · " + so(x.SoGioDuyet, 2) + " giờ tính lương" : "") : "") +
                dl("Lý do", e(x.LyDo || "")) +
                dl("Đơn giá dự kiến", x.DonGia != null ? so(x.DonGia) + " đ/giờ (hệ số ×" + so(x.HeSo, 2) + ")" : "") +
                (x.Khoa ? dl("Khoá", "Tháng đã chi lương") : "") +
                '</dl><div class="dkot-ls"><h4><i class="fas fa-history" aria-hidden="true"></i> Lịch sử</h4><div data-ls="' + e(x.Id) + '"><div class="dkot-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i></div></div></div></div>' +
                (nut.length ? '<div class="dkot-ct-nut sb-hang-nut">' + nut.join("") + "</div>" : "");
        }
        function taiLs(id) {
            var o = oBang.querySelector('[data-ls="' + id + '"]'); if (!o) return;
            goi("ls", { Id: id }).then(function (r) {
                var ds = (r && r.Ds) || [];
                o.innerHTML = ds.length ? '<ol class="dkot-ls-ds">' + ds.map(function (l) {
                    return "<li><b>" + e(HD[l.HanhDong] || l.HanhDong) + "</b>" + (l.SoGio != null ? " · " + so(l.SoGio, 2) + " giờ" : "") + "<small>" + e(l.Nguoi || l.UserName || "") + " · " + ngayVn(l.Luc) + "</small>" + (l.GhiChu ? "<em>" + e(l.GhiChu) + "</em>" : "") + "</li>";
                }).join("") + "</ol>" : '<span class="dkot-mo">Chưa có.</span>';
            }, function (er) { o.textContent = er.message; });
        }
        function veLoat() {
            var ids = Object.keys(st.chon).filter(function (k) { return st.chon[k]; });
            var ds = ((st.d && st.d.Ds) || []).filter(function (x) { return st.chon[x.Id]; });
            if (!ids.length) { oLoat.hidden = true; oLoat.innerHTML = ""; return; }
            var coXn = ds.some(function (x) { return x.CoXN; }), coPd = ds.some(function (x) { return x.CoDuyet; }), coHuy = ds.some(function (x) { return x.CoHuy; });
            oLoat.hidden = false;
            oLoat.innerHTML = '<span><b>' + ids.length + "</b> đăng ký đã chọn</span>" +
                (coXn ? '<button type="button" class="btn btn-default" data-l="l-xn"><i class="fas fa-clipboard-check" aria-hidden="true"></i><span>Xác nhận đạt</span></button>' : "") +
                (coPd ? '<button type="button" class="btn btn-default dkot-nut-chinh" data-l="l-duyet"><i class="fas fa-check-double" aria-hidden="true"></i><span>Phê duyệt</span></button>' : "") +
                (coXn || coPd ? '<button type="button" class="btn btn-default dkot-nut-do" data-l="l-khong"><i class="fas fa-times" aria-hidden="true"></i><span>Không phê duyệt</span></button>' : "") +
                (coHuy ? '<button type="button" class="btn btn-default" data-l="l-huy"><i class="fas fa-ban" aria-hidden="true"></i><span>Huỷ</span></button>' : "") +
                '<button type="button" class="btn btn-default dkot-nut-ico" data-l="l-bo" title="Bỏ chọn" aria-label="Bỏ chọn"><i class="fas fa-times" aria-hidden="true"></i></button>';
        }
        function dong1(id) { return ((st.d && st.d.Ds) || []).filter(function (x) { return x.Id === id; })[0]; }
        function lam(lenh, du, tb) { return goi(lenh, du).then(function (r) { thongBao(tb || "Đã lưu."); tai(); return r; }, function (er) { thongBao(er.message, "loi"); throw er; }); }

        /* ---------- form thêm / sửa ---------- */
        function moForm(x) {
            var Q = quyen(), D = st.d || {}, thay = (D.DsThay || []);
            var tk = x ? x.TkId : (Q.TkId || "");
            var html = '<div class="dkot-form">' +
                (!x && thay.length > 1 ? '<label class="dkot-o dkot-o--day"><span>Người làm thêm *</span><select data-f="tk">' + thay.map(function (t) { return '<option value="' + e(t.Id) + '"' + (t.Id === tk ? " selected" : "") + ">" + e(t.Ten) + (t.MaNhanSu || t.UserName ? " (" + e(t.MaNhanSu || t.UserName) + ")" : "") + "</option>"; }).join("") + "</select></label>" : "") +
                '<div class="dkot-hang2"><label class="dkot-o"><span>Ngày làm thêm *</span><input type="date" data-f="ngay" value="' + e(x ? x.Ngay : homNay()) + '" /></label>' +
                '<label class="dkot-o"><span>Số giờ đăng ký *</span><input type="number" min="0.25" max="16" step="0.25" data-f="gio" value="' + e(x ? x.SoGioDK : "") + '" placeholder="vd 2" /></label></div>' +
                '<div class="dkot-hang2"><label class="dkot-o"><span>Từ giờ</span><input type="time" data-f="tu" value="' + e(x ? x.TuGio || "" : "") + '" /></label>' +
                '<label class="dkot-o"><span>Đến giờ</span><input type="time" data-f="den" value="' + e(x ? x.DenGio || "" : "") + '" /></label></div>' +
                '<label class="dkot-o dkot-o--day"><span>Dự án OT *</span><select data-f="da"><option value="">Đang tải dự án…</option></select></label>' +
                '<label class="dkot-o dkot-o--day"><span>Việc liên quan <small>(tuỳ chọn)</small></span><select data-f="lq"><option value="">— Không —</option></select></label>' +
                '<label class="dkot-o dkot-o--day"><span>Nội dung công việc làm thêm *</span><input type="text" maxlength="500" data-f="nd" value="' + e(x ? x.NoiDung : "") + '" /></label>' +
                '<label class="dkot-o dkot-o--day"><span>Kết quả cần đạt * <small>(căn cứ xác nhận)</small></span><textarea rows="2" maxlength="1000" data-f="kq">' + e(x ? x.KetQuaCanDat || "" : "") + "</textarea></label>" +
                '<div class="dkot-hang2"><label class="dkot-o"><span>ĐVT</span><input type="text" maxlength="50" data-f="dvt" value="' + e(x ? x.DVT || "" : "") + '" placeholder="hồ sơ, trang, bộ…" /></label>' +
                '<label class="dkot-o"><span>Khối lượng</span><input type="number" min="0" step="any" data-f="kl" value="' + e(x && x.KhoiLuong != null ? x.KhoiLuong : "") + '" /></label></div>' +
                '<label class="dkot-o dkot-o--day"><span>Kết quả thực hiện <small>(báo sau khi làm, tuỳ chọn)</small></span><textarea rows="2" maxlength="1000" data-f="kqth">' + e(x ? x.KetQuaThucHien || "" : "") + "</textarea></label>" +
                '<p class="dkot-goi"><i class="fas fa-info-circle" aria-hidden="true"></i> Sau khi lưu, quản lý trực tiếp nhận thông báo để xác nhận kết quả (khi đã qua ngày làm thêm), rồi trưởng phòng phê duyệt.</p></div>';
            var k = khung(x ? "Sửa đăng ký làm thêm" : "Thêm đăng ký làm thêm", html, '<button type="button" class="btn btn-default dkot-nut-chinh" data-l="luu"><i class="fas fa-save" aria-hidden="true"></i><span>Lưu</span></button>');
            var f = function (s) { return k.el.querySelector('[data-f="' + s + '"]'); };
            var cv = [];
            function napChon() {
                var tkId = f("tk") ? f("tk").value : tk;
                goi("chon", { TkId: tkId || null }).then(function (r) {
                    var ds = (r && r.DsDuAn) || []; cv = (r && r.DsViec) || [];
                    var cua = ds.filter(function (a) { return a.Cua; }), khac = ds.filter(function (a) { return !a.Cua; });
                    var op = function (a) { return '<option value="' + e(a.Id) + '">' + e((a.Ma ? a.Ma + " · " : "") + a.Ten) + "</option>"; };
                    f("da").innerHTML = '<option value="">— Chọn dự án —</option>' + (cua.length ? '<optgroup label="Dự án của tôi">' + cua.map(op).join("") + "</optgroup>" : "") + '<optgroup label="Dự án khác">' + khac.map(op).join("") + "</optgroup>";
                    var daCu = x ? x.DuAnId : st.daCuoi;
                    if (daCu) { if (!f("da").querySelector('option[value="' + daCu + '"]') && x) f("da").insertAdjacentHTML("beforeend", '<option value="' + e(daCu) + '">' + e((x.MaDuAn || "") + " · " + (x.TenDuAn || "")) + "</option>"); f("da").value = daCu; }
                    napViec();
                }, function (er) { k.loi(er.message); });
            }
            function napViec() {
                var da = f("da").value, cu = x ? x.CongViecLienQuanId : "";
                f("lq").innerHTML = '<option value="">— Không —</option>' + cv.filter(function (c) { return !da || c.DuAnId === da; }).map(function (c) { return '<option value="' + e(c.Id) + '">' + e(c.Ten) + "</option>"; }).join("");
                if (cu) { if (!f("lq").querySelector('option[value="' + cu + '"]') && x && x.TenViecLq) f("lq").insertAdjacentHTML("beforeend", '<option value="' + e(cu) + '">' + e(x.TenViecLq) + "</option>"); f("lq").value = cu; }
            }
            function tinhGio() {
                var a = f("tu").value, b = f("den").value; if (!a || !b || f("gio").value) return;
                var p = function (s) { var m = s.split(":"); return +m[0] * 60 + +m[1]; }, ph = p(b) - p(a); if (ph <= 0) ph += 1440;
                f("gio").value = Math.round(ph / 15) / 4;
            }
            f("tu").addEventListener("change", tinhGio); f("den").addEventListener("change", tinhGio);
            f("da").addEventListener("change", napViec);
            if (f("tk")) f("tk").addEventListener("change", napChon);
            napChon();
            k.el.querySelector('[data-l="luu"]').onclick = function () {
                var b = this; k.loi("");
                var du = {
                    Id: x ? x.Id : null, TkId: f("tk") ? f("tk").value : null, Ngay: f("ngay").value, TuGio: f("tu").value || null, DenGio: f("den").value || null,
                    SoGioDK: f("gio").value || null, DuAnId: f("da").value || null, CongViecLienQuanId: f("lq").value || null, NoiDung: f("nd").value.trim(),
                    KetQuaCanDat: f("kq").value.trim(), DVT: f("dvt").value.trim(), KhoiLuong: f("kl").value || null, KetQuaThucHien: f("kqth").value.trim()
                };
                if (!du.Ngay) return k.loi("Chọn ngày làm thêm.");
                if (!du.DuAnId) return k.loi("Chọn dự án OT.");
                if (!du.NoiDung) return k.loi("Nhập nội dung công việc làm thêm.");
                if (!du.KetQuaCanDat) return k.loi("Nhập kết quả cần đạt.");
                if (!du.SoGioDK && !(du.TuGio && du.DenGio)) return k.loi("Nhập số giờ đăng ký.");
                b.disabled = true;
                goi("luu", du).then(function () {
                    st.daCuoi = du.DuAnId; k.dong(); thongBao(x ? "Đã sửa đăng ký." : "Đã gửi đăng ký làm thêm — chờ quản lý xác nhận.");
                    var th = du.Ngay.slice(0, 7); if (th !== st.thang) { st.thang = th; oThang.value = th; } tai();
                }, function (er) { b.disabled = false; k.loi(er.message); });
            };
        }
        /* ---------- xác nhận kết quả ---------- */
        function moXn(x) {
            var html = '<div class="dkot-form"><p class="dkot-tom"><b>' + e(x.HoTen) + "</b> · " + ngayVn(x.Ngay) + " · " + so(x.SoGioDK, 2) + " giờ<br>" + e(x.NoiDung) +
                (x.KetQuaCanDat ? '<br><i class="fas fa-bullseye" aria-hidden="true"></i> Cần đạt: ' + e(x.KetQuaCanDat) : "") + (x.KetQuaThucHien ? "<br>Đã báo: " + e(x.KetQuaThucHien) : "") + "</p>" +
                '<div class="dkot-gat dkot-gat--day" role="group" aria-label="Kết quả"><button type="button" data-dat="1" aria-pressed="true">Đạt</button><button type="button" data-dat="2" aria-pressed="false">Đạt một phần</button><button type="button" data-dat="0" aria-pressed="false">Không đạt</button></div>' +
                '<div class="dkot-hang2"><label class="dkot-o"><span>Số giờ xác nhận</span><input type="number" min="0" max="16" step="0.25" data-f="gio" value="' + e(x.SoGioDK) + '" /></label><span></span></div>' +
                '<label class="dkot-o dkot-o--day"><span>Nhận xét kết quả / lý do</span><textarea rows="2" maxlength="1000" data-f="kq"></textarea></label></div>';
            var k = khung("Xác nhận kết quả làm thêm", html, '<button type="button" class="btn btn-default dkot-nut-chinh" data-l="ok"><i class="fas fa-clipboard-check" aria-hidden="true"></i><span>Xác nhận</span></button>');
            var dat = 1;
            k.el.querySelectorAll("[data-dat]").forEach(function (b) { b.onclick = function () { dat = +b.getAttribute("data-dat"); k.el.querySelectorAll("[data-dat]").forEach(function (c) { c.setAttribute("aria-pressed", c === b); }); }; });
            k.el.querySelector('[data-l="ok"]').onclick = function () {
                var kq = k.el.querySelector('[data-f="kq"]').value.trim(), gio = k.el.querySelector('[data-f="gio"]').value;
                if (dat === 0 && !kq) return k.loi("Nhập lý do không đạt.");
                var b = this; b.disabled = true;
                goi("xn", { Ids: [x.Id], Dat: dat, KetQua: kq || null, LyDo: dat === 0 ? kq : null, SoGio: dat === 0 ? null : gio || null })
                    .then(function () { k.dong(); thongBao(dat === 0 ? "Đã ghi không đạt — đăng ký không được phê duyệt." : "Đã xác nhận — chuyển trưởng phòng phê duyệt."); tai(); }, function (er) { b.disabled = false; k.loi(er.message); });
            };
        }
        /* ---------- phê duyệt (điều chỉnh số giờ) ---------- */
        function moDuyet(x) {
            var gio = x.SoGioXN != null ? x.SoGioXN : x.SoGioDK;
            var html = '<div class="dkot-form"><p class="dkot-tom"><b>' + e(x.HoTen) + "</b> · " + ngayVn(x.Ngay) + " · đăng ký " + so(x.SoGioDK, 2) + " giờ" +
                (x.NguoiXN ? "<br>Xác nhận: " + e(x.NguoiXN) + " · " + (DAT[x.DatKetQua] || "") + " · " + so(x.SoGioXN, 2) + " giờ" + (x.KetQuaXacNhan ? " — " + e(x.KetQuaXacNhan) : "") : "<br>Bạn xác nhận kết quả và phê duyệt cùng lúc.") +
                "<br>" + e(x.NoiDung) + (x.KetQuaCanDat ? '<br><i class="fas fa-bullseye" aria-hidden="true"></i> ' + e(x.KetQuaCanDat) : "") + "</p>" +
                '<div class="dkot-hang2"><label class="dkot-o"><span>Số giờ phê duyệt (tính lương) *</span><input type="number" min="0.25" max="16" step="0.25" data-f="gio" value="' + e(gio) + '" /></label><span></span></div>' +
                '<label class="dkot-o dkot-o--day"><span>Ghi chú</span><textarea rows="2" maxlength="500" data-f="kq"></textarea></label></div>';
            var k = khung(x.TrangThai === "CHO_XN" ? "Xác nhận & phê duyệt làm thêm" : "Phê duyệt làm thêm", html,
                '<button type="button" class="btn btn-default dkot-nut-do" data-l="khong"><i class="fas fa-times" aria-hidden="true"></i><span>Không phê duyệt</span></button>' +
                '<button type="button" class="btn btn-default dkot-nut-chinh" data-l="ok"><i class="fas fa-check" aria-hidden="true"></i><span>Phê duyệt</span></button>');
            k.el.querySelector('[data-l="ok"]').onclick = function () {
                var g = k.el.querySelector('[data-f="gio"]').value, b = this;
                if (!(+g > 0)) return k.loi("Số giờ phê duyệt phải lớn hơn 0 (muốn 0 giờ thì «Không phê duyệt»).");
                b.disabled = true;
                goi("duyet", { Ids: [x.Id], DongY: 1, SoGio: g, KetQua: k.el.querySelector('[data-f="kq"]').value.trim() || null })
                    .then(function () { k.dong(); thongBao("Đã phê duyệt — " + so(g, 2) + " giờ ghi nhận vào tính lương."); tai(); }, function (er) { b.disabled = false; k.loi(er.message); });
            };
            k.el.querySelector('[data-l="khong"]').onclick = function () {
                var ly = k.el.querySelector('[data-f="kq"]').value.trim(); if (!ly) return k.loi("Nhập lý do không phê duyệt ở ô Ghi chú.");
                var b = this; b.disabled = true;
                goi(x.TrangThai === "CHO_XN" && !x.CoDuyet ? "xn" : "duyet", { Ids: [x.Id], DongY: 0, Dat: 0, LyDo: ly })
                    .then(function () { k.dong(); thongBao("Đã ghi không phê duyệt."); tai(); }, function (er) { b.disabled = false; k.loi(er.message); });
            };
        }
        function khongDuyet(ids) {
            var ds = ids.map(dong1).filter(Boolean);
            var xnIds = ds.filter(function (x) { return x.TrangThai === "CHO_XN" && !x.CoDuyet && x.CoXN; }).map(function (x) { return x.Id; });
            var pdIds = ds.filter(function (x) { return x.CoDuyet; }).map(function (x) { return x.Id; });
            if (!xnIds.length && !pdIds.length) return;
            hoiLyDo("Không phê duyệt " + (xnIds.length + pdIds.length) + " đăng ký", "Không phê duyệt", true).then(function (ly) {
                if (ly == null) return;
                var p = [];
                if (pdIds.length) p.push(goi("duyet", { Ids: pdIds, DongY: 0, LyDo: ly }));
                if (xnIds.length) p.push(goi("xn", { Ids: xnIds, Dat: 0, LyDo: ly }));
                Promise.all(p).then(function () { thongBao("Đã ghi không phê duyệt."); tai(); }, function (er) { thongBao(er.message, "loi"); tai(); });
            });
        }

        /* ---------- Excel ---------- */
        var COT = ["Mã NS / tên đăng nhập", "Ngày (dd/mm/yyyy)", "Từ giờ", "Đến giờ", "Số giờ", "Mã dự án", "Nội dung", "Kết quả cần đạt", "ĐVT", "Khối lượng"];
        function xuat() {
            var ds = loc(); if (!ds.length) { thongBao("Không có dữ liệu để xuất.", "loi"); return; }
            napXlsx().then(function (X) {
                var rows = [["STT", "Họ tên", "Mã NS", "Phòng ban", "Nhóm NS", "Mã dự án", "Tên dự án", "Ngày", "Từ", "Đến", "Nội dung", "Kết quả cần đạt", "ĐVT", "Khối lượng",
                    "Đơn giá (đ/giờ)", "Số giờ đăng ký", "Số giờ phê duyệt", "Thành tiền (đ)", "Trạng thái", "Người xác nhận", "Kết quả xác nhận", "Người phê duyệt", "Thời điểm duyệt", "Lý do"]];
                ds.forEach(function (x, i) {
                    rows.push([i + 1, x.HoTen, x.MaNhanSu || x.UserName || "", x.PhongBan || "", x.Nhom === "KHAC" ? "" : x.Nhom, x.MaDuAn || "", x.TenDuAn || "", ngayVn(x.Ngay), x.TuGio || "", x.DenGio || "",
                        x.NoiDung, x.KetQuaCanDat || "", x.DVT || "", x.KhoiLuong == null ? "" : n(x.KhoiLuong), x.DonGia == null ? "" : n(x.DonGia), n(x.SoGioDK),
                        x.TrangThai === "DA_DUYET" ? n(x.SoGioDuyet) : "", x.ThanhTien == null ? "" : n(x.ThanhTien), (TT[x.TrangThai] || [""])[0], x.NguoiXN || "", DAT[x.DatKetQua] || "",
                        x.NguoiPD || "", ngayVn(x.DuyetLuc), x.LyDo || ""]);
                });
                var ws = X.utils.aoa_to_sheet(rows); ws["!cols"] = rows[0].map(function (h, i) { return { wch: [5, 24, 12, 18, 7, 12, 28, 11, 6, 6, 36, 36, 8, 9, 12, 9, 9, 13, 14, 20, 12, 20, 16, 24][i] || 12 }; });
                var wb = X.utils.book_new(); X.utils.book_append_sheet(wb, ws, "Dang ky OT " + st.thang);
                X.writeFile(wb, "DangKyLamThem_" + st.thang + ".xlsx");
            }, function (er) { thongBao(er.message, "loi"); });
        }
        function mau() {
            napXlsx().then(function (X) {
                var ws = X.utils.aoa_to_sheet([COT, [quyen().TkId ? "" : "", ngayVn(homNay()), "18:00", "20:00", 2, "DA-001", "Số hoá hồ sơ lưu trữ", "Hoàn thành 100 hồ sơ", "hồ sơ", 100]]);
                ws["!cols"] = COT.map(function () { return { wch: 18 }; });
                var wb = X.utils.book_new(); X.utils.book_append_sheet(wb, ws, "Mau dang ky OT"); X.writeFile(wb, "Mau_DangKyLamThem.xlsx");
            }, function (er) { thongBao(er.message, "loi"); });
        }
        function ngayIso(v, X) {
            if (v == null || v === "") return "";
            if (typeof v === "number") { var o = X.SSF.parse_date_code(v); return o ? o.y + "-" + ("0" + o.m).slice(-2) + "-" + ("0" + o.d).slice(-2) : ""; }
            var s = String(v).trim(), m = /^(\d{1,2})[\/.-](\d{1,2})[\/.-](\d{4})$/.exec(s); if (m) return m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2);
            m = /^(\d{4})-(\d{2})-(\d{2})/.exec(s); return m ? m[0] : "";
        }
        function gioStr(v) { if (v == null || v === "") return null; if (typeof v === "number") { var p = Math.round(v * 1440); return ("0" + Math.floor(p / 60) % 24).slice(-2) + ":" + ("0" + p % 60).slice(-2); } var m = /^(\d{1,2})[:h](\d{2})/.exec(String(v)); return m ? ("0" + m[1]).slice(-2) + ":" + m[2] : null; }
        function nhap(tep) {
            napXlsx().then(function (X) { return tep.arrayBuffer().then(function (b) { return { X: X, wb: X.read(b, { type: "array" }) }; }); }).then(function (o) {
                var X = o.X, rows = X.utils.sheet_to_json(o.wb.Sheets[o.wb.SheetNames[0]], { header: 1, raw: true, defval: "" });
                var dsN = rows.slice(1).filter(function (r) { return r.some(function (c) { return String(c).trim() !== ""; }); }).map(function (r, i) {
                    return { dong: i + 2, TkMa: String(r[0] || "").trim() || null, Ngay: ngayIso(r[1], X), TuGio: gioStr(r[2]), DenGio: gioStr(r[3]), SoGioDK: r[4] === "" ? null : r[4],
                             MaDuAn: String(r[5] || "").trim(), NoiDung: String(r[6] || "").trim(), KetQuaCanDat: String(r[7] || "").trim(), DVT: String(r[8] || "").trim(), KhoiLuong: r[9] === "" ? null : r[9] };
                });
                if (!dsN.length) { thongBao("Tệp không có dòng dữ liệu (dòng 1 là tiêu đề).", "loi"); return; }
                var k = khung("Nhập đăng ký làm thêm từ Excel", '<p>' + dsN.length + ' dòng. Cột: ' + e(COT.join(" · ")) + '. Bỏ trống mã NS = đăng ký cho chính bạn.</p><div class="dkot-nhap-kq"></div>',
                    '<button type="button" class="btn btn-default dkot-nut-chinh" data-l="ok"><i class="fas fa-file-import" aria-hidden="true"></i><span>Nhập ' + dsN.length + " dòng</span></button>", { rong: true, khiDong: tai });
                k.el.querySelector('[data-l="ok"]').onclick = function () {
                    var b = this, kq = k.el.querySelector(".dkot-nhap-kq"), ok = 0, loi = []; b.disabled = true;
                    (function tiep(i) {
                        if (i >= dsN.length) {
                            kq.innerHTML = '<p class="dkot-goi"><b>' + ok + "</b> dòng đã nhập" + (loi.length ? ", <b>" + loi.length + "</b> dòng lỗi:" : ".") + "</p>" +
                                (loi.length ? '<ul class="dkot-loi-ds">' + loi.map(function (l) { return "<li>Dòng " + l[0] + ": " + e(l[1]) + "</li>"; }).join("") + "</ul>" : "");
                            return;
                        }
                        kq.innerHTML = '<p class="dkot-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i> Đang nhập ' + (i + 1) + "/" + dsN.length + "…</p>";
                        var r = dsN[i];
                        goi("luu", r).then(function () { ok++; tiep(i + 1); }, function (er) { loi.push([r.dong, er.message]); tiep(i + 1); });
                    })(0);
                };
            }).catch(function (er) { thongBao(er.message, "loi"); });
        }

        /* ---------- sự kiện ---------- */
        function onClick(ev) {
            var t = ev.target.closest("[data-l],[data-x],[data-che],[data-loc]"); if (!t || !el.contains(t)) { if (!oMenu.hidden && !ev.target.closest(".dkot-them")) { oMenu.hidden = true; } return; }
            if (t.hasAttribute("data-che")) { st.cheDo = t.getAttribute("data-che"); st.tk = ""; st.phongBanId = cfg.phongBanId || null; tai(); return; }
            if (t.hasAttribute("data-x")) { st.xem = t.getAttribute("data-x"); el.querySelectorAll("[data-x]").forEach(function (b) { b.setAttribute("aria-pressed", b === t); }); ve(); return; }
            if (t.hasAttribute("data-loc")) { st.tt = t.getAttribute("data-loc"); oTt.value = st.tt; tai(); return; }
            var l = t.getAttribute("data-l"), tr = t.closest("tr[data-id],tr[data-ct]"), id = tr ? (tr.getAttribute("data-id") || tr.getAttribute("data-ct")) : null, x = id ? dong1(id) : null;
            if (l !== "khac") oMenu.hidden = true;
            switch (l) {
                case "lui": case "toi": {
                    var m = /^(\d{4})-(\d{2})$/.exec(st.thang), dt = new Date(+m[1], +m[2] - 1 + (l === "lui" ? -1 : 1), 1);
                    st.thang = dt.getFullYear() + "-" + ("0" + (dt.getMonth() + 1)).slice(-2); oThang.value = st.thang; tai(); break;
                }
                case "them": moForm(null); break;
                case "sua": if (x) moForm(x); break;
                case "xn": if (x) moXn(x); break;
                case "duyet": if (x) moDuyet(x); break;
                case "khong": if (x) khongDuyet([x.Id]); break;
                case "mo": if (x) { st.mo[x.Id] = !st.mo[x.Id]; ve(); if (st.mo[x.Id]) taiLs(x.Id); } break;
                case "huy": if (x) hoiLyDo("Huỷ đăng ký làm thêm", "Huỷ đăng ký", false).then(function (ly) { if (ly != null) lam("huy", { Ids: [x.Id], LyDo: ly || null }, "Đã huỷ đăng ký."); }); break;
                case "huyduyet": if (x) hoiLyDo("Huỷ duyệt (bỏ ghi nhận lương)", "Huỷ duyệt", true).then(function (ly) { if (ly) lam("huyduyet", { Ids: [x.Id], LyDo: ly }, "Đã huỷ duyệt — giờ OT đã rút khỏi Sổ lương."); }); break;
                case "dcgio": if (x) {
                    var k2 = khung("Điều chỉnh số giờ phê duyệt", '<div class="dkot-form"><div class="dkot-hang2"><label class="dkot-o"><span>Số giờ phê duyệt *</span><input type="number" min="0.25" max="16" step="0.25" data-f="gio" value="' + e(x.SoGioDuyet) + '" /></label><span></span></div>' +
                        '<label class="dkot-o dkot-o--day"><span>Lý do *</span><textarea rows="2" maxlength="500" data-f="ly"></textarea></label></div>', '<button type="button" class="btn btn-default dkot-nut-chinh" data-l="ok"><i class="fas fa-save" aria-hidden="true"></i><span>Lưu</span></button>');
                    k2.el.querySelector('[data-l="ok"]').onclick = function () {
                        var g = k2.el.querySelector('[data-f="gio"]').value, ly = k2.el.querySelector('[data-f="ly"]').value.trim();
                        if (!(+g > 0)) return k2.loi("Số giờ phải lớn hơn 0."); if (!ly) return k2.loi("Nhập lý do.");
                        goi("dcgio", { Id: x.Id, SoGio: g, LyDo: ly }).then(function () { k2.dong(); thongBao("Đã điều chỉnh — Sổ lương cập nhật theo."); tai(); }, function (er) { k2.loi(er.message); });
                    };
                } break;
                case "tatca": {
                    var on = t.checked; (loc()).forEach(function (r) { if (r.CoXN || r.CoDuyet || r.CoHuy) st.chon[r.Id] = on; });
                    oBang.querySelectorAll('[data-l="chon"]').forEach(function (c) { c.checked = on; }); veLoat(); break;
                }
                case "chon": if (x) { st.chon[x.Id] = t.checked; veLoat(); } break;
                case "l-bo": st.chon = {}; ve(); break;
                case "l-xn": {
                    var a = Object.keys(st.chon).filter(function (k) { return st.chon[k]; }).map(dong1).filter(function (r) { return r && r.CoXN; }).map(function (r) { return r.Id; });
                    if (a.length) lam("xn", { Ids: a, Dat: 1 }, "Đã xác nhận " + a.length + " đăng ký.");
                    break;
                }
                case "l-duyet": {
                    var b2 = Object.keys(st.chon).filter(function (k) { return st.chon[k]; }).map(dong1).filter(function (r) { return r && r.CoDuyet; }).map(function (r) { return r.Id; });
                    if (b2.length) lam("duyet", { Ids: b2, DongY: 1 }, "Đã phê duyệt " + b2.length + " đăng ký (giờ phê duyệt = giờ đã xác nhận).");
                    break;
                }
                case "l-khong": khongDuyet(Object.keys(st.chon).filter(function (k) { return st.chon[k]; })); break;
                case "l-huy": {
                    var c3 = Object.keys(st.chon).filter(function (k) { return st.chon[k]; }).map(dong1).filter(function (r) { return r && r.CoHuy; }).map(function (r) { return r.Id; });
                    if (c3.length) hoiLyDo("Huỷ " + c3.length + " đăng ký", "Huỷ", false).then(function (ly) { if (ly != null) lam("huy", { Ids: c3, LyDo: ly || null }, "Đã huỷ " + c3.length + " đăng ký."); });
                    break;
                }
                case "xuat": xuat(); break;
                case "nhap": oTep.value = ""; oTep.click(); break;
                case "mau": mau(); break;
                case "qt": { var det = q(".dkot-qt"); det.open = true; det.scrollIntoView({ behavior: "smooth", block: "start" }); break; }
                case "khac": oMenu.hidden = !oMenu.hidden; t.setAttribute("aria-expanded", !oMenu.hidden); break;
            }
        }
        function onDblClick(ev) {
            var tr = ev.target.closest("tr[data-id]"); if (!tr || ev.target.closest("button,input,a")) return;
            var id = tr.getAttribute("data-id"); st.mo[id] = !st.mo[id]; ve(); if (st.mo[id]) taiLs(id);
        }
        function onDocClick(ev) { if (!oMenu.hidden && !ev.target.closest(".dkot-them")) oMenu.hidden = true; }
        var hTim;
        el.addEventListener("click", onClick);
        el.addEventListener("dblclick", onDblClick);
        d.addEventListener("click", onDocClick);
        oThang.addEventListener("change", function () { if (/^\d{4}-\d{2}$/.test(oThang.value)) { st.thang = oThang.value; tai(); } });
        oNhom.addEventListener("change", function () { st.nhom = oNhom.value; tai(); });
        oPb.addEventListener("change", function () { st.phongBanId = oPb.value || null; tai(); });
        oTk.addEventListener("change", function () { st.tk = oTk.value; tai(); });
        oTt.addEventListener("change", function () { st.tt = oTt.value; tai(); });
        oTim.addEventListener("input", function () { clearTimeout(hTim); hTim = setTimeout(function () { st.tim = oTim.value; ve(); }, 180); });
        oTep.addEventListener("change", function () { if (oTep.files && oTep.files[0]) nhap(oTep.files[0]); });
        tai();
        return {
            tai: tai,
            huy: function () { el.removeEventListener("click", onClick); el.removeEventListener("dblclick", onDblClick); d.removeEventListener("click", onDocClick); el.innerHTML = ""; el.classList.remove("dkot", "dkot--nhung"); }
        };
    }

    w.SBDangKyOT = { mount: mount };
})(window, document);
