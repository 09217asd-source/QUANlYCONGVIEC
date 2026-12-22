/* 11/12/2026 — «ĐIỂM DANH HÔM NAY» toàn công ty + mọi dự án (chủ dự án: «Tôi là ceo, tôi muốn nhận thông báo hoặc có icon thống kê hôm nay
   tất cả dự án, nhân viên công ty có ai đã điểm danh hoặc chưa điểm danh. Chức năng này mặc định do admin có thể uỷ quyền cho người khác xem
   chứ không phải do admin phân quyền.»)
   - Biểu tượng trên header (trước 🏅 KPI / chuông) — CHỈ hiện khi máy chủ trả Xem = 1: ceo, hoặc người được ceo uỷ quyền (bảng uỷ quyền sẵn có),
     hoặc (12/12) có quyền Xem chức năng SYS_MENU «Điểm danh hôm nay» (home_menudiemdanhhomnaycontroller — admin bật / tắt ở Phân quyền), admin.
     BE + SQL kiểm thật mỗi lệnh (dbo.sp_CC_DiemDanh_HomNay / fn_CC_DDHN_CoQuyen, DOCUMENTS/ChamCong/CongTy/cc_diemdanh_homnay_menu_quyen_12-12.sql).
   - Bảng: Công ty (cùng kết quả màn «Hôm nay» chấm công công ty) | Dự án (dự án đang làm, nhân lực thời vụ / CTV) — mặc định lọc người CHƯA điểm danh.
   - ceo (admin thay mặt ceo): «Uỷ quyền xem» — cấp có thời hạn / vĩnh viễn, thu hồi; lịch sử ở màn /TaiKhoan/UyQuyen.
   - Chuông tổng hợp (job) mở /Home/Index?sbddhn=1 → tự mở bảng. Đóng: ✕ / Esc / bấm nền. */
(function () {
    "use strict";
    if (window.SBDdhn) return;
    var API = "/ChamCongNhanVien/ChamNhanhApi/", d = document, w = window;
    var st = { quyen: null, data: null, tab: "cty", loc: "da",   /* 13/12 khuya: mặc định «Đã điểm danh» cả hai tab (chủ dự án) */ ngay: "", mo: {}, moPb: {}, timDa: "", uq: false, uqDs: [], timKq: [], chon: null, huy: null, tipEl: {}, tipMo: {}, locDa: {}, full: null, cuon: 0 };
    var nut = null, so = null, hop = null, nen = null, henTai = 0;

    function api(lenh, du) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(du || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && (x.status === 401 || x.status === 403) ? "Phiên đăng nhập đã hết, vui lòng đăng nhập lại." : "Không kết nối được máy chủ."); });
    }
    function esc(s) { return String(s === null || s === undefined ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function baoLoi(m) { if (w.toastr) toastr.error(m); else alert(m); }
    function baoOk(m) { if (w.toastr) toastr.success(m); }
    function homNay() { var x = new Date(); return x.getFullYear() + "-" + ("0" + (x.getMonth() + 1)).slice(-2) + "-" + ("0" + x.getDate()).slice(-2); }
    function ngayVn(s) { s = String(s || ""); return s.length >= 10 ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : s; }
    function tel(s) { s = String(s || "").replace(/[^\d+]/g, ""); return s.length >= 8 ? "<a class='ddhn-tel' href='tel:" + esc(s) + "' title='Gọi " + esc(s) + "' aria-label='Gọi " + esc(s) + "'><i class='fas fa-phone-alt' aria-hidden='true'></i></a>" : ""; }

    /* ---------- biểu tượng header ---------- */
    var KHOA = "sbDdhnQuyen";
    function quyen(moi) {
        if (!moi) try { var c = JSON.parse(sessionStorage.getItem(KHOA) || "null"); if (c && c.t > Date.now() - 600000 && c.u === (localStorage.getItem("sbNguoiDungCuoi") || "")) return $.Deferred().resolve(c.q).promise(); } catch (e) { }
        return api("ddhn-quyen", {}).then(function (q) {
            try { sessionStorage.setItem(KHOA, JSON.stringify({ t: Date.now(), u: localStorage.getItem("sbNguoiDungCuoi") || "", q: q })); } catch (e) { }
            return q;
        }, function () { return null; });
    }
    /* Lối vào menu trái.
       12/12/2026 (chủ dự án «Trong nhóm Chấm công – Sản lượng: bổ sung thêm chức năng menu Điểm danh hôm nay cho Ban Giám đốc»): mục là dòng SYS_MENU
       home_menudiemdanhhomnaycontroller (/Home/MenuDiemDanhHomNay → /Home/Index?sbddhn=1) trong nhóm «Chấm công – Sản lượng dự án» — menu cũ / mới tự vẽ
       theo quyền Xem. Người xem được mà không có dòng đó (ceo chưa cấp, người nhận uỷ quyền) → chèn ở trình duyệt vào CÙNG nhóm đó; không tìm được nhóm
       thì như 11/12 (nhóm có chấm công công ty / mục cấp 1). Đã có mục SYS_MENU thì không chèn (không lặp). Bấm = mở khung tại chỗ. */
    var LK_MENU = "/Home/Index?sbddhn=1", TEN_MENU = "Điểm danh hôm nay";
    var SEL_GOC = "a[href*='menudiemdanhhomnay' i]";   // mục SYS_MENU
    var SEL_NHOM = "a[href*='chamcongnhansuduan' i], a[href*='chamcongnhansuchinhly' i], a[href*='nhansuduan' i], a[href*='nhansuchinhly' i]";   // nhóm Chấm công – SL
    function bamMenu(e) {
        if (e.ctrlKey || e.metaKey || e.shiftKey || e.button === 1) return;
        e.preventDefault(); d.body.classList.remove("sidebar-open"); mo();
    }
    function ganMenu() {
        var moi = d.getElementById("sbMenuMoi");
        if (moi && moi.querySelector(SEL_GOC)) moi.querySelectorAll(".ddhn-menu").forEach(function (x) { x.remove(); });
        if (moi && !moi.querySelector(".ddhn-menu") && !moi.querySelector(SEL_GOC)) {
            var a0 = moi.querySelector(".sbm-ds " + SEL_NHOM.split(", ").join(", .sbm-ds ")) || moi.querySelector(".sbm-ds a[href*='tab=chamcong' i]") || moi.querySelector(".sbm-ds a[href*='ChamCong' i]");
            var ds = a0 && a0.closest(".sbm-ds");
            if (ds) {
                var a = d.createElement("a"); a.className = "sbm-muc ddhn-menu"; a.href = LK_MENU; a.title = TEN_MENU + " — ai đã / chưa điểm danh (công ty + mọi dự án)";
                a.innerHTML = "<span>" + TEN_MENU + "</span>"; a.addEventListener("click", bamMenu);
                if (a0.matches(SEL_NHOM)) { var cuoi = ds.querySelectorAll(":scope > .sbm-muc"); var sau = cuoi.length ? cuoi[cuoi.length - 1] : null; ds.insertBefore(a, sau ? sau.nextSibling : null); }   // nhóm Chấm công – SL: cuối nhóm như SYS_MENU Sort 10
                else ds.insertBefore(a, ds.firstChild);
            } else {
                var li = d.createElement("li"); li.className = "sbm-ph ddhn-menu"; li.setAttribute("data-ma", "ddhn");
                li.innerHTML = "<a class='sbm-ph__dau' href='" + LK_MENU + "' title='" + TEN_MENU + "'><i class='fas fa-clipboard-user sbm-ic' aria-hidden='true'></i><span class='sbm-ten'>" + TEN_MENU + "</span></a>";
                li.firstChild.addEventListener("click", bamMenu);
                var chan = moi.querySelector(".sbm-chan"); moi.insertBefore(li, chan || null);
            }
        }
        var cu = d.getElementById("smartbee-left-tree");
        if (cu && !cu.querySelector(".ddhn-menu") && !cu.querySelector(SEL_GOC)) {
            var li2 = d.createElement("li"); li2.className = "nav-item ddhn-menu";
            li2.innerHTML = "<a class='nav-link' href='" + LK_MENU + "' title='" + TEN_MENU + "'><i class='nav-icon fas fa-clipboard-user' aria-hidden='true'></i><p>" + TEN_MENU + "</p></a>";
            li2.firstChild.addEventListener("click", bamMenu);
            // 12/12: vào nhóm Chấm công – SL của menu cũ (sb-khung.js bỏ qua li.ddhn-menu khi dựng menu mới); không có nhóm → mục cấp 1 như 11/12
            var aN = cu.querySelector("ul.nav-treeview > li > " + SEL_NHOM.split(", ").join(", ul.nav-treeview > li > ")), ulN = aN && aN.closest("ul.nav-treeview");
            if (ulN) ulN.appendChild(li2);
            else { var dau = cu.querySelector(":scope > li"); cu.insertBefore(li2, dau && dau.nextSibling); }
        }
    }
    function theoDoiMenu() {
        ganMenu();
        // mục SYS_MENU (menu cũ / mới / lối tắt «Đã ghim» · «Gần đây») → mở khung tại chỗ, không tải lại trang
        d.addEventListener("click", function (e) {
            var a = e.target && e.target.closest && e.target.closest(SEL_GOC); if (!a || !a.closest(".main-sidebar")) return;
            bamMenu(e);
        }, true);
        var nav = d.querySelector(".main-sidebar .sidebar nav") || d.querySelector(".main-sidebar");
        if (nav && w.MutationObserver) { var hen; new MutationObserver(function () { clearTimeout(hen); hen = setTimeout(ganMenu, 120); }).observe(nav, { childList: true, subtree: false }); }
    }
    function ganNut() {
        if (nut) return;
        var kpi = d.getElementById("sbkKpiLi"), chuong = d.getElementById("sbkChuongLi"), user = d.querySelector("nav.main-header .sb-user-dropdown");
        var truoc = kpi || chuong || user; if (!truoc || !truoc.parentNode) return;
        var li = d.createElement("li"); li.className = "nav-item sbk-chuong-li ddhn-li"; li.id = "sbDdhnLi";
        li.innerHTML = "<button type='button' class='sbk-chuong ddhn-nut' id='sbDdhnNut' aria-haspopup='dialog' aria-expanded='false' title='Điểm danh hôm nay — công ty và dự án' aria-label='Điểm danh hôm nay của công ty và các dự án'>" +
            "<i class='fas fa-clipboard-user' aria-hidden='true'></i><span class='sbk-chuong__so ddhn-so' hidden>0</span></button>";
        truoc.parentNode.insertBefore(li, truoc);
        nut = li.querySelector("button"); so = li.querySelector(".ddhn-so");
        nut.addEventListener("click", function (e) { e.stopPropagation(); if (hop && !hop.hidden) dong(); else mo(); });
    }
    /* 13/12/2026 chủ dự án «icon Điểm danh hôm nay không cần báo số lượng, nếu có điểm danh mới thì phát sáng, khi nào xem thì bình thường»:
       bỏ huy hiệu số; mốc «đã xem» = số người ĐÃ điểm danh hôm nay (công ty + dự án) lúc mở bảng, nhớ theo tài khoản (localStorage sbDdhnXem_<user>).
       Số đã điểm danh hôm nay lớn hơn mốc → nút phát sáng (lớp .ddhn-moi, màu theo theme); mở bảng → lưu mốc mới, nút về bình thường. */
    function khoaXem() { return "sbDdhnXem_" + (localStorage.getItem("sbNguoiDungCuoi") || ($("#sbHoursTrigger").attr("data-sb-owner") || "")); }
    function soDa(dt) { return ((dt.Cty || {}).Da || 0) + ((dt.DuAnThe || {}).Da || 0); }
    function docXem() { try { return JSON.parse(localStorage.getItem(khoaXem()) || "null") || {}; } catch (e) { return {}; } }
    function luuXem(dt) {
        if (!dt || String(dt.Ngay || "").slice(0, 10) !== homNay()) return;
        try { localStorage.setItem(khoaXem(), JSON.stringify({ ngay: homNay(), da: soDa(dt) })); } catch (e) { }
        datMoi(false, dt);
    }
    function datMoi(moi, dt) {
        if (!nut) return;
        nut.classList.toggle("ddhn-moi", !!moi);
        var c = (dt && dt.Cty) || {}, a = (dt && dt.DuAnThe) || {};
        var cho = nut.getAttribute("data-cho") || "";   // 16/12 SODUYET-1612
        nut.title = (moi ? "Có lượt điểm danh mới — " : "Điểm danh hôm nay — ") + (dt ? "đã điểm danh: công ty " + (c.Da || 0) + ", dự án " + (a.Da || 0) + " người · " : "") + (cho ? cho + " · " : "") + "bấm xem";
        nut.setAttribute("aria-label", (moi ? "Điểm danh hôm nay: có lượt điểm danh mới" : "Điểm danh hôm nay của công ty và các dự án") + (cho ? ". " + cho : ""));
    }
    function capNhatSo(dt) {
        if (!nut || !dt) return;
        /* 16/12: số trên biểu tượng = số chờ duyệt (veSoDuyet), không còn ẩn ở đây */
        if (String(dt.Ngay || "").slice(0, 10) !== homNay()) return;
        if (hop && !hop.hidden) { luuXem(dt); return; }   // đang xem → coi như đã xem
        var x = docXem(), da = soDa(dt);
        datMoi(da > 0 && (x.ngay !== homNay() ? true : da > (x.da || 0)), dt);
    }

    /* ---------- bảng ---------- */
    function dungHop() {
        if (hop) return;
        nen = d.createElement("div"); nen.className = "ddhn-nen"; nen.hidden = true; nen.addEventListener("click", dong);
        hop = d.createElement("section"); hop.className = "ddhn"; hop.hidden = true;
        hop.setAttribute("role", "dialog"); hop.setAttribute("aria-modal", "true"); hop.setAttribute("aria-labelledby", "ddhnTd");
        d.body.appendChild(nen); d.body.appendChild(hop);
        d.addEventListener("keydown", function (e) {
            if (e.key !== "Escape" || !hop || hop.hidden) return;
            if (tom && !tom.hidden) {   // 16/12: Esc chỉ đóng popup «Tóm tắt điểm danh» (đang mở lịch chọn ngày thì để lịch tự đóng)
                var lich = $(tom).find("input.ddhn-ngay").data("sbNgayVi"); lich = lich && lich.dateView && lich.dateView.popup;
                if (lich && lich.visible()) return;
                e.stopPropagation(); dongTom(); return;
            }
            if (d.querySelector(".cn-xem.cn-hoi")) return;   // 15/12: hộp sửa giờ đang mở trên bảng — để hộp đó tự đóng
            if (st.sua) { e.stopPropagation(); st.sua = null; ve(); return; }   // 15/12: đang cập nhật giờ cả phòng — Esc huỷ phần nhập trước
            e.stopPropagation();
            if (w.SBTomTatNguoi && hop.querySelector(".sbttn-lop.hien") && w.SBTomTatNguoi.dongLop(hop.querySelector(".sbttn-lop.hien"))) return;   // 14/12: Esc đóng lớp «Công & sản lượng» trước
            if (st.full) { thuFull(); return; }   // 16/12: Esc thu nhỏ dự án đang mở toàn màn hình trước
            dong();
        }, true);
        hop.addEventListener("click", xuLyBam);
        hop.addEventListener("input", xuLyNhap);
        hop.addEventListener("change", xuLyDoi);
    }
    function mo() {
        dungHop(); st.uq = false; st.sua = null; st.ngay = st.ngay || homNay(); st.mo = {}; st.moPb = {}; st.tipMo = {}; st.timDa = ""; st.locDa = {}; st.full = null;
        nen.hidden = false; hop.hidden = false; if (nut) nut.setAttribute("aria-expanded", "true");
        if (nut) nut.classList.remove("ddhn-moi");   // 13/12: mở bảng = đã xem (mốc lưu khi số liệu hôm nay về — capNhatSo)
        d.documentElement.classList.add("ddhn-mo");
        ve(); tai(); if (st.qNut) napCho(); xetQuyenNut(); napVd(); napDv();
        setTimeout(function () { var x = hop.querySelector(".ddhn-tat"); if (x) try { x.focus({ preventScroll: true }); } catch (e) { } }, 0);
    }
    function dong() {
        if (!hop) return; dongTom(); hop.hidden = true; nen.hidden = true; d.documentElement.classList.remove("ddhn-mo");
        try { localStorage.setItem(khoaTat(), "1"); } catch (e) { }
        if (nut) { nut.setAttribute("aria-expanded", "false"); try { nut.focus({ preventScroll: true }); } catch (e) { } }
    }
    function tai(lam) {
        st.dangTai = true; st.tipEl = {}; if (lam) ve();   // 14/12: làm mới thì nạp lại tóm tắt báo cáo
        var ngay = st.ngay, luot = st.luot = (st.luot || 0) + 1;   // 16/12: đổi ngày nhanh — chỉ nhận trả lời của lần gọi cuối, số không lẫn ngày khác
        return api("ddhn-tongquan", { Ngay: ngay }).then(function (dt) { if (luot !== st.luot) return; st.data = dt; st.loi = ""; if (ngay === homNay()) capNhatSo(dt); },
            function (m) { if (luot === st.luot) st.loi = m; }).always(function () { if (luot !== st.luot) return; st.dangTai = false; if (hop && !hop.hidden) ve(); });
    }
    /* 16/12: làm mới MỘT dự án — nút của dự án đó quay, thẻ đứng yên đúng chỗ đang xem (thứ tự thẻ có thể đổi theo số mới), giữ bộ lọc / thẻ đang mở.
       Máy chủ tính cả bảng trong một lệnh nên số tổng ở trên cập nhật theo, không lệch với dự án. */
    function taiDuAn(id) {
        if (st.taiDa) return;
        var than = function () { return hop.querySelector(".ddhn-than"); }, the1 = function () { var b = hop.querySelector("[data-lenh='taida'][data-da='" + id + "']"); return b && b.closest(".ddhn-da"); };
        var veGiu = function () { var a = the1(), y = a && a.getBoundingClientRect().top; st.giuCuon = true; ve(); var b = the1(); if (a && b) than().scrollTop += b.getBoundingClientRect().top - y; };
        var luot = st.luot = (st.luot || 0) + 1;
        st.taiDa = id; delete st.tipEl[khoaTip(id)]; veGiu();
        api("ddhn-tongquan", { Ngay: st.ngay }).then(function (dt) { if (luot !== st.luot) return; st.data = dt; st.loi = ""; if (st.ngay === homNay()) capNhatSo(dt); }, function (m) { if (luot === st.luot && w.toastr) toastr.error(m); })
            .always(function () { st.taiDa = null; st.dangTai = luot === st.luot ? false : st.dangTai; if (hop.hidden || st.uq) return; veGiu(); napCho(); var b = hop.querySelector("[data-lenh='taida'][data-da='" + id + "']"); if (b) try { b.focus({ preventScroll: true }); } catch (e) { } });
    }
    function doiNgay(n) { st.ngay = n || homNay(); st.data = null; st.loi = ""; st.sua = null; ve(); tai(); }

    function the(nhan, lon, phu, tab, icon) {
        return "<button type='button' class='ddhn-the" + (st.tab === tab ? " dang" : "") + "' data-tab='" + tab + "' aria-pressed='" + (st.tab === tab) + "'>" +
            "<span class='ddhn-the__nhan'><i class='fas " + icon + "' aria-hidden='true'></i>" + esc(nhan) + "</span><span class='ddhn-the__so'>" + lon + "</span><span class='ddhn-the__phu'>" + phu + "</span></button>";
    }
    function ve() {
        if (!hop) return;
        var dt = st.data, q = st.quyen || {};
        var full = !st.uq && st.full && dt ? (dt.DuAn || []).filter(function (p) { return p.Id === st.full; })[0] : null;   // 16/12: dự án đang mở toàn màn hình
        var toan = !st.uq && !!st.full, thanCu = hop.querySelector(".ddhn-than"), cuon = st.giuCuon && thanCu ? thanCu.scrollTop : st.veCuon || 0; st.giuCuon = false; st.veCuon = 0;
        hop.classList.toggle("ddhn--full", toan);
        var h = "<header class='ddhn-dau'><i class='fas fa-user-clock ddhn-dau__ic' aria-hidden='true'></i><h2 id='ddhnTd'>" + (st.uq ? "Uỷ quyền xem «Điểm danh hôm nay»" : toan ? "Điểm danh" + (full ? " · " + esc(full.Ma || full.Ten) : "") : "Điểm danh hôm nay") + "</h2>" +
            "<div class='ddhn-dau__nut'>" +
            (st.uq ? "<button type='button' class='ddhn-btn' data-lenh='veso'><i class='fas fa-arrow-left' aria-hidden='true'></i><span>Số liệu</span></button>"
                : "<input type='date' class='ddhn-ngay' value='" + esc(st.ngay) + "' min='" + luiNgay(homNay(), -31) + "' max='" + homNay() + "' aria-label='Ngày xem' />" +
                  "<button type='button' class='ddhn-btn ddhn-btn--ic' data-lenh='tom' title='Tóm tắt điểm danh' aria-label='Tóm tắt điểm danh' aria-haspopup='dialog'><i class='fas fa-clipboard-list' aria-hidden='true'></i></button>" +   // 16/12
                  nutCn(null, "Chấm công nhanh (điểm danh cả tổ, vào / ra, duyệt, mã QR)") +   // 15/12: chủ dự án «thêm nút gọi Chấm công nhanh (icon)»; 16/12 màu riêng + số chờ duyệt
                  "<button type='button' class='ddhn-btn ddhn-btn--ic' data-lenh='tailai' title='Làm mới' aria-label='Làm mới'><i class='fas fa-sync-alt" + (st.dangTai ? " fa-spin" : "") + "' aria-hidden='true'></i></button>" +
                  (q.QuanLy && !toan ? "<button type='button' class='ddhn-btn ddhn-btn--uq' data-lenh='uq' aria-label='Uỷ quyền xem' title='Cho người khác xem bảng này (uỷ quyền, có thời hạn)'><i class='fas fa-user-shield' aria-hidden='true'></i><span>Uỷ quyền xem</span></button>" : "")) +
            (toan ? "<button type='button' class='ddhn-btn' data-lenh='thufull' title='Về danh sách dự án (Esc)'><i class='fas fa-compress' aria-hidden='true'></i><span>Thu nhỏ</span></button>" : "") +
            "<button type='button' class='ddhn-btn ddhn-btn--ic ddhn-tat' data-lenh='dong' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div></header>";
        h += "<div class='ddhn-than'>";
        if (st.uq) h += veUq();
        else if (!dt && st.loi) h += "<div class='ddhn-trong ddhn-trong--loi'>" + esc(st.loi) + "</div>";
        else if (!dt) h += "<div class='ddhn-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</div>";
        else if (toan) h += full ? "<div class='ddhn-full'>" + theDuAn(full, dt, true) + "</div>" : "<div class='ddhn-trong'>Dự án này không có dữ liệu điểm danh ngày " + esc(ngayVn(st.ngay)) + ".</div>";
        else h += veSo(dt);
        h += "</div>";
        var lopTtn = hop.querySelector(":scope > .sbttn-lop");   // 14/12: giữ lớp «Công & sản lượng» đang mở qua các lần vẽ lại
        hop.innerHTML = h;
        if (lopTtn) hop.appendChild(lopTtn);
        if (cuon) hop.querySelector(".ddhn-than").scrollTop = cuon;
        if (st.timDa && !st.uq && !toan && st.tab === "duan") locTimDa();
        if (!st.uq && (toan || st.tab === "duan")) tuMoTip();
        veTom();
        if (w.SBChamNhanh && SBChamNhanh.qrNho) { /* bộ theo dõi QR của sb-chamnhanh.js tự vẽ ô .sbqr-nho */ }
    }
    /* 16/12 (chủ dự án «nút mở rộng chấm công nhanh: cho màu khác và thống kê lại ai đang chờ duyệt»): ngày công + hồ sơ mới còn chờ duyệt của MỌI ngày, theo dự án → từng người.
       Dùng lệnh sẵn có của Chấm công nhanh (duan = số chờ từng dự án người xem quản lý, tk-ds = từng ngày, theo-doi dangky = hồ sơ mới); chỉ người mở được Chấm công dự án mới nạp. */
    /* 16/12/2026 SODUYET-1612 (chủ dự án «icon Điểm danh hôm nay thống kê luôn số lượng cần duyệt»): huy hiệu = ngày công + hồ sơ mới đang chờ duyệt ở các dự án
       người xem quản lý chấm công (cùng số khối «Chờ duyệt» / tab Duyệt — lệnh duan của Chấm công nhanh). Không có quyền Chấm công dự án → không gọi, không hiện.
       Vẫn giữ «phát sáng khi có điểm danh mới» (13/12). Lệnh duan nhớ 60 giây để huy hiệu + khối chờ duyệt không gọi trùng. */
    var _choP = null, _choLuc = 0;
    function layChoDuyet(moi) {
        if (!moi && _choP && Date.now() - _choLuc < 60000) return _choP;
        _choLuc = Date.now();
        _choP = api("duan", {}).then(function (r) { veSoDuyet(r); return r; }, function (m) { _choP = null; return $.Deferred().reject(m); });
        return _choP;
    }
    function veSoDuyet(r) {
        if (!so || !r) return;
        var ng = 0, hs = 0, nda = 0;
        ((r && r.DuAn) || []).forEach(function (x) { if (x.SoChoDuyet || x.SoDangKy) { ng += x.SoChoDuyet || 0; hs += x.SoDangKy || 0; nda++; } });
        var n = ng + hs, truoc = +so.getAttribute("data-so") || 0;
        so.setAttribute("data-so", n);
        if (n > truoc) { so.classList.remove("ddhn-so--nay"); void so.offsetWidth; so.classList.add("ddhn-so--nay"); setTimeout(function () { so.classList.remove("ddhn-so--nay"); }, 700); }   // 16/12 SODUYET-1612b: số tăng → nảy một lần
        so.textContent = n > 99 ? "99+" : String(n); so.hidden = !n; so.classList.toggle("ddhn-so--duyet", !!n);
        nut.classList.toggle("ddhn-co-duyet", !!n);
        so.title = n ? "Chờ duyệt: " + [hs ? hs + " hồ sơ mới" : "", ng ? ng + " ngày công" : ""].filter(Boolean).join(" · ") + " — " + nda + " dự án" : "";
        nut.setAttribute("data-cho", n ? so.title : "");
        datMoi(nut.classList.contains("ddhn-moi"), st.data);
    }
    function napSoDuyet() { xetQuyenNut().then(function () { if (st.coDa) layChoDuyet().then(null, function () { }); }); }
    function napCho() {
        if (!st.coDa || !w.SBChamNhanh) return;
        var luot = st.luotCho = (st.luotCho || 0) + 1, con = function () { return luot === st.luotCho; }, veLai = function () { if (con() && hop && !hop.hidden && !st.uq && !st.sua) { st.giuCuon = true; ve(); } };
        layChoDuyet(true).then(function (r) {
            if (!con()) return;
            var ds = ((r && r.DuAn) || []).filter(function (x) { return x.SoChoDuyet || x.SoDangKy; }).map(function (x) { return { id: x.Id, ma: x.MaDuAn || x.TenDuAn, ten: x.TenDuAn, ngay: x.SoChoDuyet || 0, hs: x.SoDangKy || 0, nguoi: null }; })
                .sort(function (x, y) { return (y.ngay + y.hs) - (x.ngay + x.hs) || String(x.ma).localeCompare(String(y.ma)); });
            st.cho = { ds: ds, ngay: ds.reduce(function (t, x) { return t + x.ngay; }, 0), hs: ds.reduce(function (t, x) { return t + x.hs; }, 0) };
            veLai(); if (!ds.length) return;
            var hs = ds.some(function (x) { return x.hs; }) ? api("theo-doi", { Kieu: "dangky", TrangThai: 0 }).then(function (d) { return (d && d.Ds) || []; }, function () { return $.Deferred().resolve([]); }) : $.Deferred().resolve([]);
            ds.slice(0, 12).reduce(function (p, x) {   // lần lượt từng dự án, tránh dồn máy chủ
                return p.then(function () {
                    if (!con()) return;
                    return $.when(x.ngay ? api("tk-ds", { DuAnId: x.id, TuNgay: luiNgay(homNay(), -365) }).then(null, function () { return $.Deferred().resolve(null); }) : [], hs).then(function (a, b) {
                        if (!con() || !a) return;
                        var m = {}, tu = null;
                        (a.length === undefined ? a.Ds || [] : a).forEach(function (n) {
                            if (n.TrangThai !== 0 && n.TrangThai !== 2 || !n.NhanSuId) return;
                            var k = "n" + n.NhanSuId; (m[k] = m[k] || { ten: n.HoTen, ngay: [] }).ngay.push(n.Ngay); if (!tu || n.Ngay < tu) tu = n.Ngay;
                        });
                        (b || []).forEach(function (k) { if (String(k.DuAnId).toLowerCase() === String(x.id).toLowerCase()) m["d" + k.Id] = { ten: k.HoTen, moi: 1, ngay: [] }; });
                        x.tu = tu; x.nguoi = Object.keys(m).map(function (k) { return m[k]; }).sort(function (g, h) { return (h.moi || 0) - (g.moi || 0) || h.ngay.length - g.ngay.length || String(g.ten).localeCompare(String(h.ten), "vi"); });
                    });
                });
            }, $.Deferred().resolve()).then(veLai);
        }, function () { });   // không đọc được thì bảng điểm danh vẫn dùng bình thường
    }
    /* 16/12 DONGVIEN-1612: điểm chấm công đều (≥ 3 ngày liền) có nhãn khen cạnh tên — câu chữ ở sb-dongvien.js (nạp lười, dùng chung trang quét QR) */
    function napDv() { if (w.SBDongVien || st.napDv) return; st.napDv = 1; $.ajax({ url: "/js/sb-dongvien.js", dataType: "script", cache: true, global: false }).done(function () { if (hop && !hop.hidden && st.data) { st.giuCuon = true; ve(); } }); }
    function khenDiem(p) { var k = w.SBDongVien && p.ChuoiNgay ? w.SBDongVien.diem(p.ChuoiNgay, p.Da) : null; return k ? "<span class='ddhn-nhan ddhn-nhan--tot ddhn-khen' title='" + esc(k.chu) + "'>" + k.bt + "&nbsp;" + esc(k.nhan) + "</span>" : ""; }
    function choCua(id) { return ((st.cho && st.cho.ds) || []).filter(function (x) { return String(x.id).toLowerCase() === String(id).toLowerCase(); })[0]; }
    function chuCho(x) { return [x.hs ? x.hs + " hồ sơ mới" : "", x.ngay ? x.ngay + " ngày công" : ""].filter(Boolean).join(" · "); }
    function nutCn(id, nhan) {   // nút mở Chấm công nhanh: màu riêng + số đang chờ duyệt
        if (!st.coDa || !w.SBChamNhanh) return "";
        var c = id ? choCua(id) : st.cho, so = c ? c.ngay + c.hs : 0, chu = nhan + (so ? " — " + chuCho(c) + " chờ duyệt" : "");
        return "<button type='button' class='ddhn-btn ddhn-btn--ic ddhn-cn' data-lenh='chamnhanh'" + (id ? " data-da='" + esc(id) + "'" : "") + " title='" + esc(chu) + "' aria-label='" + esc(chu) + "'><i class='fas fa-qrcode' aria-hidden='true'></i>" + (so ? "<b class='ddhn-cn__so'>" + (so > 99 ? "99+" : so) + "</b>" : "") + "</button>";
    }
    function veCho() {
        var c = st.cho; if (!st.coDa || !c || !c.ds.length) return "";
        var mo = st.moCho !== false, du = c.ds.every(function (x) { return x.nguoi; }), soNg = du ? c.ds.reduce(function (t, x) { return t + x.nguoi.length; }, 0) : 0;
        return "<section class='ddhn-cho'><button type='button' class='ddhn-cho__dau' data-lenh='mocho' aria-expanded='" + mo + "'><i class='fas fa-user-check' aria-hidden='true'></i><span><b>Chờ duyệt: " + (soNg ? soNg + " người" : chuCho(c)) + "</b><small>" + (soNg ? chuCho(c) + " · " : "") + c.ds.length + " dự án</small></span><i class='fas fa-chevron-" + (mo ? "up" : "down") + "' aria-hidden='true'></i></button>" +
            (!mo ? "" : "<ul>" + c.ds.map(function (x) {
                var ng = x.nguoi || [], het = st.choHet && st.choHet[x.id], hien = het ? ng : ng.slice(0, 8);
                return "<li><div class='ddhn-cho__da'><span><b>" + esc(x.ma) + "</b><small>" + esc(chuCho(x)) + (x.tu && x.tu < homNay() ? " · từ " + esc(ngayVn(x.tu).slice(0, 5)) : "") + "</small></span>" +
                    "<button type='button' class='ddhn-btn' data-lenh='chamnhanh' data-da='" + esc(x.id) + "' data-mo='duyet' aria-label='Mở duyệt dự án " + esc(x.ma) + "'><i class='fas fa-check' aria-hidden='true'></i><span>Mở duyệt</span></button></div>" +
                    (hien.length ? "<p>" + hien.map(function (g) {
                        return "<span class='ddhn-cho__ng'" + (g.ngay.length ? " title='" + esc(g.ngay.slice().sort().map(function (n) { return ngayVn(n).slice(0, 5); }).join(", ")) + "'" : "") + ">" + esc(g.ten) + (g.moi ? " <em>mới</em>" : g.ngay.length > 1 ? " <em>" + g.ngay.length + " ngày</em>" : "") + "</span>";
                    }).join("") + (ng.length > hien.length ? "<button type='button' class='ddhn-cho__them' data-lenh='chohet' data-da='" + esc(x.id) + "'>Xem thêm " + (ng.length - hien.length) + " người</button>" : "") + "</p>" : "") + "</li>";
            }).join("") + "</ul>") + "</section>";
    }
    function veSo(dt) {
        var c = dt.Cty || {}, a = dt.DuAnThe || {};
        var h = (st.loi ? "<div class='ddhn-canh'>" + esc(st.loi) + "</div>" : "") +
            (dt.HeSoNgay === 0 ? "<div class='ddhn-canh ddhn-canh--nhe'>" + esc(ngayVn(dt.Ngay)) + " là ngày nghỉ" + (dt.TenNgayNghi ? " (" + esc(dt.TenNgayNghi) + ")" : "") + " theo lịch công ty.</div>" : "") +
            "<div class='ddhn-the-hang'>" +
            the("Nhân viên công ty", "<b>" + (c.Da || 0) + "</b>/" + ((c.Da || 0) + (c.Chua || 0) + (c.ChoMay || 0)) + " đã chấm",
                "<span class='ddhn-xau'>" + (c.Chua || 0) + " chưa</span>" + (c.ChoMay ? " · " + c.ChoMay + " chờ máy" : "") + (c.Nghi ? " · " + c.Nghi + " nghỉ / có đơn" : "") + (c.DiMuon ? " · " + c.DiMuon + " muộn" : "") + (c.LamNgayNghi ? " · " + c.LamNgayNghi + " làm ngày nghỉ" : ""), "cty", "fa-building") +
            the("Dự án đang làm", "<b>" + (a.Da || 0) + "</b>/" + ((a.Da || 0) + (a.Chua || 0)) + " người",
                "<span class='ddhn-xau'>" + (a.Chua || 0) + " chưa</span> · " + (a.SoDuAn || 0) + " dự án" + (a.DuAnChua ? " (" + a.DuAnChua + " còn thiếu)" : "") + (a.Nghi ? " · " + a.Nghi + " vắng / phép" : ""), "duan", "fa-hard-hat") +
            "</div>" + veCho() +
            "<div class='ddhn-loc' role='group' aria-label='Lọc'>" +
            "<button type='button' data-loc='chua' aria-pressed='" + (st.loc === "chua") + "'>Chưa điểm danh</button>" +
            "<button type='button' data-loc='da' aria-pressed='" + (st.loc === "da") + "'>Đã điểm danh</button>" +
            "<button type='button' data-loc='tat' aria-pressed='" + (st.loc === "tat") + "'>Tất cả</button>" +
            "<span class='ddhn-luc'>Cập nhật " + esc(String(dt.LucTinh || "").slice(11, 16)) + "</span></div>";
        h += st.tab === "cty" ? veCty(dt) : veDuAn(dt);
        /* 14/12 XEMGIO-1412: máy chủ chỉ gửi giờ vào / ra của người mình được xem (chính mình, cấp dưới, nhân lực dự án mình quản lý; ceo / quản lý chấm công / HR xem hết) */
        if (dt.XemGioTatCa === false) h += "<div class='ddhn-ghichu'><i class='fas fa-user-lock' aria-hidden='true'></i> Giờ vào / ra của đồng nghiệp chỉ hiện với quản lý trực tiếp, quản lý dự án, quản lý chấm công và ceo — bạn thấy trạng thái chung.</div>";
        return h;
    }
    var NHAN_CTY = { CHUA: ["Chưa chấm", "xau"], CHOMAY: ["Chờ máy chấm công", "vua"], NGHI: ["Nghỉ phép", "nhe"], XINNGHI: ["Có đơn nghỉ", "nhe"], WFH: ["Đăng ký làm từ xa", "nhe"], NGAYNGHI: ["Ngày nghỉ", "nhe"] };
    /* 14/12 Đợt 2 (điểm danh theo vai trò): 4 trạng thái màu dịu (sb-theme-chuan.css mục 17) — trong ngày «Chưa ghi nhận», ngày đã qua «Vắng chưa giải trình»; nghỉ chỉ nhãn chung */
    var TT4 = { NGHI: ["nghi", "Nghỉ phép"], NGAYNGHI: ["nghi", "Ngày nghỉ"], WFH: ["wfh", "Làm từ xa / công tác"], XINNGHI: ["cho", "Xin nghỉ – chờ duyệt"] };
    function tt4(ma, ngay) {
        var hn = new Date(), h = hn.getFullYear() + "-" + ("0" + (hn.getMonth() + 1)).slice(-2) + "-" + ("0" + hn.getDate()).slice(-2);
        var t = ma === "CHUA" ? (ngay && ngay < h ? ["vang", "Vắng chưa giải trình"] : ["chua", "Chưa ghi nhận"]) : TT4[ma];
        return t ? "<span class='sb-tt sb-tt--" + t[0] + "'>" + esc(t[1]) + "</span>" : null;
    }
    var NOI = { CTY: "tại công ty", WFH: "từ xa", CT: "công tác", HT: "hiện trường", DA: "dự án" };
    function hopLoc(nhom, l) { l = l || st.loc; return l === "tat" || (l === "chua" ? (nhom === "CHUA" || nhom === "MAY") : nhom === "DA"); }
    /* Công ty: nhóm theo phòng ban, mỗi phòng một dòng đóng / mở (mặc định thu gọn — mỗi lần mở bảng đều gọn lại). */
    /* 13/12/2026 chủ dự án «nếu ít dưới 10 người tự động mở ra danh sách (không phải gom lại); người đã điểm danh thêm biểu tượng cảm xúc để động viên»:
       - nhóm (phòng ban / dự án) dưới 10 người theo bộ lọc đang chọn tự mở; người dùng bấm thu / mở thì nhớ lựa chọn đó (st.moPb / st.mo lưu 1 / 0);
       - mỗi người đã điểm danh có một biểu tượng cảm xúc: làm ngày nghỉ 🔥, đến trước 8:00 🌟, đi muộn vẫn động viên 💪, còn lại xoay vòng 👍 😊 👏 🎉 theo tên. */
    var MO_TU_DONG = 10;
    function moNhom(bo, k, n) { return bo[k] === undefined ? n < MO_TU_DONG : !!bo[k]; }
    function camXuc(x) {
        var e, t, g = String(x.GioVao || "");
        if (x.LamNgayNghi) { e = "🔥"; t = "Cảm ơn bạn đã làm cả ngày nghỉ!"; }
        else if (x.Muon > 0) { e = "💪"; t = "Cố lên, ngày mai sớm hơn nhé!"; }
        else if (/^\d{1,2}:\d{2}/.test(g) && g.padStart(5, "0") < "08:00") { e = "🌟"; t = "Đến sớm — tuyệt vời!"; }
        else { var ds = [["👍", "Đúng giờ — tốt lắm!"], ["😊", "Chúc một ngày làm việc vui vẻ!"], ["👏", "Cảm ơn bạn đã điểm danh!"], ["🎉", "Một ngày làm việc hiệu quả nhé!"]], h = 0, s2 = String(x.HoTen || x.UserName || "");
            for (var i = 0; i < s2.length; i++) h = (h * 31 + s2.charCodeAt(i)) >>> 0; e = ds[h % ds.length][0]; t = ds[h % ds.length][1]; }
        return "<span class='ddhn-cx' role='img' aria-label='" + esc(t) + "' title='" + esc(t) + "'>" + e + "</span>";
    }
    /* 15/12/2026 chủ dự án «khi sai giờ công, gọi API sai hoặc bị lỗi thì trưởng phòng có thể cập nhật cho các bạn theo thực tế»:
       - ✎ ở từng dòng: hộp sửa giờ sẵn có (SBChamNhanh.suaGio — lý do, lịch sử, phục hồi);
       - «Cập nhật giờ cả phòng»: nhập nhanh tại chỗ nhiều người, một lý do chung, chỉ lưu dòng có đổi.
       Cờ CoSua do máy chủ trả (người mình quản lý / Sửa «Quản lý chấm công» / ceo); ghi qua ctytd-suagio, máy chủ kiểm quyền lại từng dòng. */
    function nutSua(x) {
        if (!x.CoSua || !w.SBChamNhanh || !SBChamNhanh.suaGio) return "";
        return "<button type='button' class='ddhn-btn ddhn-btn--ic' data-suagio='" + esc(x.Id) + "' title='Sửa giờ vào / ra" + (x.DaSua ? " (đã sửa " + x.DaSua + " lần)" : "") + "' aria-label='Sửa giờ của " + esc(x.HoTen) + "'><i class='fas fa-pen' aria-hidden='true'></i></button>";
    }
    function nutSuaPhong(k, dsk) {
        if (dsk.filter(function (x) { return x.CoSua; }).length < 2) return "";
        return "<div class='ddhn-sua-chan'><button type='button' class='ddhn-btn' data-suapb='" + esc(k) + "'><i class='fas fa-user-edit' aria-hidden='true'></i><span>Cập nhật giờ cả phòng</span></button></div>";
    }
    function dongSua(x) {
        var g = st.sua.gt[x.Id] || { v: x.GioVao || "", r: x.GioRa || "" }, l = st.sua.loi[x.Id];
        return "<li class='ddhn-dong ddhn-dong--sua'><span class='ddhn-ten'>" + esc(x.HoTen) + "</span><span class='ddhn-sua-o'>" +
            "<input type='time' data-no-vi data-sg='v' data-id='" + esc(x.Id) + "' value='" + esc(g.v) + "' aria-label='Giờ vào của " + esc(x.HoTen) + "'" + (st.sua.luu ? " disabled" : "") + "><span aria-hidden='true'>–</span>" +
            "<input type='time' data-no-vi data-sg='r' data-id='" + esc(x.Id) + "' value='" + esc(g.r) + "' aria-label='Giờ ra của " + esc(x.HoTen) + "'" + (st.sua.luu ? " disabled" : "") + "></span>" +
            (l ? "<span class='ddhn-sua-loi' role='alert'>" + esc(l) + "</span>" : "") + "</li>";
    }
    function chanSua() {
        return "<div class='ddhn-sua-chan ddhn-sua-chan--mo'><input type='text' class='ddhn-sua-ly' maxlength='400' value='" + esc(st.sua.ly) + "' placeholder='Lý do (bắt buộc), ví dụ: máy chấm công lỗi' aria-label='Lý do cập nhật giờ'>" +
            "<button type='button' class='ddhn-btn' data-lenh='suahuy'>Huỷ</button><button type='button' class='ddhn-btn ddhn-btn--chinh' data-lenh='sualuu'" + (st.sua.luu ? " disabled" : "") + "><i class='fas fa-" + (st.sua.luu ? "spinner fa-spin" : "save") + "' aria-hidden='true'></i><span>Lưu</span></button></div>";
    }
    function timCty(id) { return ((st.data || {}).CtyDs || []).filter(function (x) { return x.Id === id; })[0]; }
    function suaMotNguoi(x) {
        SBChamNhanh.suaGio({ TkId: x.Id, HoTen: x.HoTen, GioVao: x.GioVao, GioRa: x.GioRa, CoSua: 1 }, st.ngay, function () { tai(true); });
        var o = d.querySelectorAll(".cn-xem.cn-hoi"); if (o.length) o[o.length - 1].style.zIndex = 10620;   // trên bảng (10500)
    }
    function luuPhong() {
        var s = st.sua, ly = (s.ly || "").trim(), ngay = st.ngay;
        var viec = Object.keys(s.gt).filter(function (id) { var x = timCty(id), g = s.gt[id]; return x && (g.v !== (x.GioVao || "") || g.r !== (x.GioRa || "")); });
        if (!viec.length) return baoLoi("Chưa có giờ nào thay đổi.");
        if (ly.length < 5) { baoLoi("Ghi lý do (ít nhất 5 ký tự)."); var o = hop.querySelector(".ddhn-sua-ly"); if (o) o.focus(); return; }
        s.loi = {};
        viec.forEach(function (id) { var g = s.gt[id]; if (!g.v) s.loi[id] = "Cần có giờ vào."; });
        if (Object.keys(s.loi).length) return ve();
        s.luu = true; ve();
        var xong = 0;
        (function tiep(i) {
            if (i >= viec.length) {
                s.luu = false;
                if (xong) baoOk("Đã cập nhật giờ cho " + xong + " người.");
                if (st.sua === s && !Object.keys(s.loi).length) st.sua = null;
                return st.ngay === ngay ? tai(true) : ve();
            }
            var id = viec[i], g = s.gt[id];
            api("ctytd-suagio", { TkId: id, Ngay: ngay, GioVao: g.v, GioRa: g.r, LyDo: ly }).then(function () { xong++; delete s.gt[id]; tiep(i + 1); }, function (m) { s.loi[id] = m; tiep(i + 1); });
        })(0);
    }
    function veCty(dt) {
        var ds = (dt.CtyDs || []).filter(function (x) { return hopLoc(x.Nhom); });
        if (!ds.length) return "<div class='ddhn-trong'>" + (st.loc === "chua" ? "Mọi nhân viên công ty đã điểm danh." : st.loc === "da" ? "Chưa có nhân viên công ty nào điểm danh." : "Không có dữ liệu.") + "</div>" + chanCty();
        var nhom = [], theo = {};
        ds.forEach(function (x) { var k = x.PhongBan || "Chưa có phòng ban"; if (!theo[k]) { theo[k] = []; nhom.push(k); } theo[k].push(x); });
        var moHet = nhom.every(function (k) { return moNhom(st.moPb, k, theo[k].length); });
        var h = "<div class='ddhn-dacc ddhn-dacc--phai'><button type='button' class='ddhn-btn' data-lenh='" + (moHet ? "dongHet" : "moHet") + "'><i class='fas " + (moHet ? "fa-compress-alt" : "fa-expand-alt") + "' aria-hidden='true'></i><span>" + (moHet ? "Thu gọn hết" : "Mở hết") + "</span></button></div>";
        nhom.forEach(function (k) {
            var dsk = theo[k], chua = dsk.filter(function (x) { return x.Nhom === "CHUA" || x.Nhom === "MAY"; }).length, da = dsk.filter(function (x) { return x.Nhom === "DA"; }).length, mo1 = moNhom(st.moPb, k, dsk.length);
            h += "<section class='ddhn-pb" + (chua ? " co-chua" : "") + (mo1 ? " dang-mo" : "") + "'><button type='button' class='ddhn-pb__dau' data-mopb='" + esc(k) + "' aria-expanded='" + mo1 + "'>" +
                "<b>" + esc(k) + "</b><span class='ddhn-da__so'>" + dsk.length + " người" + (chua ? " · <span class='ddhn-xau'>" + chua + " chưa</span>" : "") + (da && st.loc !== "da" ? " · " + da + " đã" : "") + "</span>" +
                "<i class='fas fa-chevron-down ddhn-da__mui' aria-hidden='true'></i></button>";
            if (mo1) h += "<ul class='ddhn-ds'>" + dsk.map(function (x) {
                var nh = x.Nhom === "DA" ? null : (NHAN_CTY[x.TrangThai] || ["Nghỉ / có đơn", "nhe"]);
                var tt = nh ? (tt4(x.TrangThai, dt.Ngay) || "<span class='ddhn-nhan ddhn-nhan--" + nh[1] + "'>" + esc(nh[0]) + "</span>")
                    : "<span class='ddhn-nhan ddhn-nhan--tot'>" + esc(x.GioVao || "Đã chấm") + (x.GioRa ? "–" + esc(x.GioRa) : "") + "</span>" +
                      (x.Muon > 0 ? "<span class='ddhn-nhan ddhn-nhan--vua'>muộn " + x.Muon + "′</span>" : "") +
                      (x.LamNgayNghi ? "<span class='ddhn-nhan ddhn-nhan--nhe'>làm ngày nghỉ</span>" : "") +
                      (x.Noi && !(x.KhongBb && x.Noi === "CTY") ? "<span class='ddhn-phu'>" + esc(x.Noi === "DA" && x.DuAn ? "dự án " + x.DuAn : (NOI[x.Noi] || "")) + "</span>" : "");
                if (st.sua && st.sua.pb === k && x.CoSua) return dongSua(x);
                return "<li class='ddhn-dong" + (x.CoSua ? " ddhn-dong--cs" : "") + "'><span class='ddhn-ten'>" + tenNut(x.HoTen, "tk", x.Id) + hhVd("tk", x.Id) + (x.Nhom === "DA" ? camXuc(x) : "") + "</span><span class='ddhn-tt'>" + tt + "</span>" + (x.Nhom !== "DA" ? tel(x.Sdt) : "") + nutSua(x) + "</li>";
            }).join("") + "</ul>" + (st.sua && st.sua.pb === k ? chanSua() : nutSuaPhong(k, dsk));
            h += "</section>";
        });
        return h + chanCty();
    }
    /* 13/12/2026 chủ dự án «Đối với các nút thao tác bên trong, người nào không có quyền thì ẩn luôn» (bảng nay mở cho mọi tài khoản):
       - «Uỷ quyền xem»: chỉ QuanLy (ceo / admin) — như cũ;
       - «Mở theo dõi chấm công công ty»: chỉ người thấy tab Chấm công Trang chủ (cùng điều kiện SBChamNhanh.coQuanLy);
       - nút «Mở chấm công dự án»: chỉ khi máy chủ trả có quyền màn đích (/Home/QuyenUrl — trả danh sách khoá KHÔNG có quyền); chưa rõ thì chưa vẽ;
       - số điện thoại (gọi) giữ. */
    function xetQuyenNut() {
        if (st.qNut) return st.qNut;
        var cty = w.SBChamNhanh && SBChamNhanh.coQuanLy ? $.when(SBChamNhanh.coQuanLy()).then(function (co) { return !!co; }, function () { return false; }) : $.Deferred().resolve(false).promise();
        var da = $.ajax({ url: "/Home/QuyenUrl", data: { ds: "chamcongchinhly", ph: "" }, cache: false, global: false, dataType: "json" })
            .then(function (r) { return !!(r && r.IsSuccess) && (r.Data || []).indexOf("chamcongchinhly") < 0; }, function () { return false; });
        st.qNut = $.when(cty, da).then(function (a, b) { st.coCty = a || !!(st.quyen && (st.quyen.QuanLy || st.quyen.LaCeo)); st.coDa = b; if (hop && !hop.hidden) { ve(); napCho(); } });
        return st.qNut;
    }
    function chanCty() { if (!st.coCty) return ""; return "<div class='ddhn-chan'><a href='/Home/Index?tab=chamcong' class='ddhn-lk'><i class='fas fa-external-link-alt' aria-hidden='true'></i> Mở theo dõi chấm công công ty (nhắc, sửa giờ, tổng hợp theo kỳ)</a></div>"; }
    /* Dự án: nhiều dự án → mỗi dự án một dòng gọn, bấm để mở / đóng danh sách người (nhớ trong phiên); ô tìm mã / tên + Mở hết / Thu gọn hết.
       Dự án còn người chưa điểm danh xếp lên đầu. Lọc «Chưa điểm danh» chỉ giữ dự án còn thiếu (các dự án đủ gom lại một dòng). */
    function boDau(t) { t = String(t || ""); return (w.sbBoDau ? w.sbBoDau(t) : t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D")).toLowerCase(); }
    function locTimDa() {
        var q = boDau(st.timDa).trim(), con = 0;
        hop.querySelectorAll(".ddhn-da").forEach(function (el) { var an = !!q && el.getAttribute("data-tim").indexOf(q) < 0; el.hidden = an; if (!an) con++; });
        var t = hop.querySelector(".ddhn-timda-trong"); if (t) { t.hidden = con > 0; t.textContent = "Không có dự án khớp «" + String(st.timDa || "").trim() + "»."; }
    }
    function hopLocDa(id, nhom) { return hopLoc(nhom, st.locDa[id]); }
    /* một dự án: dùng cho danh sách và bản toàn màn hình (toan) */
    function theDuAn(p, dt, toan) {
        var nguoi = (p.Ds || []).filter(function (x) { return hopLocDa(p.Id, x.Nhom); });
        var tyLe = p.NhanLuc ? Math.round(p.Da * 100 / p.NhanLuc) : 0, moRong = toan || moNhom(st.mo, p.Id, nguoi.length), loc = st.locDa[p.Id] || st.loc, co = p.Ds || [];
        var nutLoc = function (l, ten, icon, so) { return "<button type='button' data-locda='" + l + "' data-da='" + esc(p.Id) + "' aria-pressed='" + (loc === l) + "' title='" + ten + " (" + so + ")' aria-label='" + ten + ": " + so + " người'><i class='fas " + icon + "' aria-hidden='true'></i><span>" + so + "</span></button>"; },
            dem = function (l) { return co.filter(function (x) { return hopLoc(x.Nhom, l); }).length; };
        var r = "<article class='ddhn-da" + (p.Chua ? " co-chua" : "") + (moRong ? " dang-mo" : "") + "' data-tim='" + esc(boDau((p.Ma || "") + " " + (p.Ten || ""))) + "'>" +
            "<div class='ddhn-da__dau'>" + (w.SBChamNhanh && typeof SBChamNhanh.qrNho === "function" ? SBChamNhanh.qrNho(p.Id) : "") +
            "<button type='button' class='ddhn-da__ten' data-mo='" + esc(p.Id) + "' aria-expanded='" + moRong + "' title='" + (moRong ? "Thu gọn" : "Xem danh sách người") + "'>" +
            "<span class='ddhn-da__dong1'><b>" + (window.SBDuAnAnh ? SBDuAnAnh.html(p.Id, p.Ma, { kieu: "phu", ten: p.Ten }) : "") + esc(p.Ma || p.Ten) + "</b><span class='ddhn-da__so'><b>" + p.Da + "</b>/" + p.NhanLuc + (p.Chua ? " · <span class='ddhn-xau'>" + p.Chua + " chưa</span>" : "") + (p.Nghi ? " · " + p.Nghi + " vắng" : "") + (p.ChuaRa ? " · <span class='ddhn-vua'>" + p.ChuaRa + " chưa ra</span>" : "") + "</span>" +
            "<i class='fas fa-chevron-down ddhn-da__mui' aria-hidden='true'></i></span>" +
            "<small class='ddhn-da__tenda'>" + esc(p.Ten) + "</small>" + khenDiem(p) + quanLyDa(p.QuanLy) +
            "<span class='ddhn-thanh' role='img' aria-label='" + p.Da + " trên " + p.NhanLuc + " người đã điểm danh'><i style='width:" + tyLe + "%'></i></span></button></div>" +
            // 16/12 (chủ dự án «trong mỗi dự án: icon lọc đã / chưa điểm danh, nút mở rộng toàn màn hình»)
            "<div class='ddhn-da__cc'><div class='ddhn-locda' role='group' aria-label='Lọc người của dự án'>" + nutLoc("da", "Đã điểm danh", "fa-user-check", dem("da")) + nutLoc("chua", "Chưa điểm danh", "fa-user-times", dem("chua")) + nutLoc("tat", "Tất cả", "fa-users", dem("tat")) + "</div><div class='ddhn-da__nut'>" +
            "<button type='button' class='ddhn-btn ddhn-btn--ic' data-lenh='bccn' data-da='" + esc(p.Id) + "' data-ma='" + esc(p.Ma || p.Ten || "") + "' title='Tóm tắt báo cáo cuối ngày của dự án' aria-label='Tóm tắt báo cáo cuối ngày " + esc(p.Ma) + "' aria-expanded='false'><i class='far fa-file-alt' aria-hidden='true'></i></button>" +   // 13/12: tip báo cáo cuối ngày
            "<button type='button' class='ddhn-btn ddhn-btn--ic' data-lenh='taida' data-da='" + esc(p.Id) + "'" + (st.taiDa === p.Id ? " disabled" : "") + " title='Làm mới dự án này' aria-label='Làm mới dự án " + esc(p.Ma) + "'><i class='fas fa-sync-alt" + (st.taiDa === p.Id ? " fa-spin" : "") + "' aria-hidden='true'></i></button>" +   // 16/12 chủ dự án «thêm nút refresh lại từng dự án»
            nutCn(p.Id, "Chấm công nhanh dự án " + (p.Ma || "")) +
            (st.coDa ? "<a class='ddhn-btn ddhn-btn--ic' href='/ChamCongChinhLy?chamnhanh=1&duAnId=" + encodeURIComponent(p.Id) + "' title='Mở chấm công dự án' aria-label='Mở chấm công dự án " + esc(p.Ma) + "'><i class='fas fa-external-link-alt' aria-hidden='true'></i></a>" : "") +
            (toan ? "" : "<button type='button' class='ddhn-btn ddhn-btn--ic' data-lenh='full' data-da='" + esc(p.Id) + "' title='Mở rộng toàn màn hình' aria-label='Mở rộng toàn màn hình dự án " + esc(p.Ma) + "'><i class='fas fa-expand' aria-hidden='true'></i></button>") + "</div></div>";
        if (moRong) r += nguoi.length ? "<ul class='ddhn-ds ddhn-ds--nho'>" + nguoi.map(function (x) {
            var tt = x.Nhom === "DA" ? gioDa(x) : x.Nhom === "NGHI" ? "<span class='sb-tt sb-tt--nghi'>Vắng / nghỉ</span>" : (tt4("CHUA", dt.Ngay) || "<span class='ddhn-nhan ddhn-nhan--xau'>Chưa</span>");
            return "<li class='ddhn-dong'><span class='ddhn-ten'>" + tenNut(x.HoTen, "ns", x.Id) + hhVd("ns", x.Id) + (x.Nhom === "DA" ? camXuc(x) : "") + (x.ChoDuyet ? "<small class='ddhn-dk'>Đăng ký mới · chờ duyệt hồ sơ</small>" : x.TenTo ? "<small>" + esc(x.TenTo) + "</small>" : "") + "</span><span class='ddhn-tt'>" + tt + "</span>" + (x.Nhom !== "DA" ? tel(x.Sdt) : "") + "</li>";
        }).join("") + "</ul>" : "<div class='ddhn-da__rong'>Không có người theo bộ lọc này.</div>";
        return r + "</article>";
    }
    function thuFull() { var id = st.full; st.full = null; st.veCuon = st.cuon; ve(); var b = id && hop.querySelector("[data-lenh='full'][data-da='" + id + "']"); if (b) try { b.focus({ preventScroll: true }); } catch (e) { } }
    function veDuAn(dt) {
        var ds = (dt.DuAn || []).slice();
        if (!ds.length) return "<div class='ddhn-trong'>Không có dự án nào có chấm công trong 7 ngày qua.</div>";
        ds.sort(function (x, y) { return (y.Chua ? 1 : 0) - (x.Chua ? 1 : 0) || (y.Chua || 0) - (x.Chua || 0) || String(x.Ma || x.Ten).localeCompare(String(y.Ma || y.Ten)); });
        var du = 0;
        if (st.loc === "chua") { du = ds.filter(function (p) { return !p.Chua; }).length; ds = ds.filter(function (p) { return p.Chua; }); }
        var chuaAi = 0;   // lọc «Đã điểm danh»: chỉ dự án có người đã điểm danh, nhiều người trước
        if (st.loc === "da") { chuaAi = ds.filter(function (p) { return !p.Da; }).length; ds = ds.filter(function (p) { return p.Da; }); ds.sort(function (x, y) { return (y.Da || 0) - (x.Da || 0) || String(x.Ma || x.Ten).localeCompare(String(y.Ma || y.Ten)); }); }
        var moHet = ds.length && ds.every(function (p) { return moNhom(st.mo, p.Id, (p.Ds || []).filter(function (x) { return hopLocDa(p.Id, x.Nhom); }).length); });
        var h = "<div class='ddhn-dacc'><label class='ddhn-timda'><i class='fas fa-search' aria-hidden='true'></i><input type='search' class='ddhn-timda-o' placeholder='Tìm dự án (mã, tên)…' aria-label='Tìm dự án' value='" + esc(st.timDa || "") + "' /></label>" +
            "<button type='button' class='ddhn-btn' data-lenh='" + (moHet ? "dongHet" : "moHet") + "'><i class='fas " + (moHet ? "fa-compress-alt" : "fa-expand-alt") + "' aria-hidden='true'></i><span>" + (moHet ? "Thu gọn hết" : "Mở hết") + "</span></button></div>";
        if (!ds.length) return h + "<div class='ddhn-trong'>" + (st.loc === "da" ? "Chưa có người lao động nào điểm danh" + (chuaAi ? " (" + chuaAi + " dự án)" : "") : "Mọi dự án đã điểm danh đủ" + (du ? " (" + du + " dự án)" : "")) + ".</div>";
        h += ds.map(function (p) { return theDuAn(p, dt); }).join("");
        h += "<div class='ddhn-trong ddhn-timda-trong' hidden></div>";
        if (du) h += "<div class='ddhn-ghichu'>" + du + " dự án khác đã điểm danh đủ — chọn «Tất cả» để xem.</div>";
        if (chuaAi) h += "<div class='ddhn-ghichu'>" + chuaAi + " dự án chưa có ai điểm danh — chọn «Chưa điểm danh» hoặc «Tất cả» để xem.</div>";
        return h;
    }

    /* 13/12/2026: tip «Tóm tắt báo cáo cuối ngày» — bấm biểu tượng ở dòng dự án (nạp sb-baocao-nhanh.js lười, lệnh bcn-cn-tom).
       14/12 chủ dự án «khi mở ra, cho xem tóm tắt trước»: mở dự án là tóm tắt tự hiện NGAY DƯỚI tên dự án, trên danh sách người;
       khung giữ qua các lần vẽ lại (st.tipEl theo dự án + ngày, làm mới thì nạp lại); bấm ✕ / biểu tượng thì ẩn cho dự án đó tới khi bấm lại.
       16/12 chủ dự án «khi mở ra thì mặc định không hiển thị tóm tắt báo cáo»: chỉ hiện ở dự án đã bấm biểu tượng (st.tipMo), đóng thì ẩn lại. */
    function khoaTip(id) { return String(id || "").toLowerCase() + "|" + (st.ngay || homNay()); }
    function nutTip(art, mo) { var b = art && art.querySelector("[data-lenh='bccn']"); if (b) b.setAttribute("aria-expanded", mo ? "true" : "false"); }
    function chenTip(art, id) {
        var k = khoaTip(id), o = st.tipEl[k];
        if (!o) {
            o = st.tipEl[k] = d.createElement("div"); o.className = "bnm-tip"; o.innerHTML = "<div class='bnm-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải tóm tắt…</div>";
            var chay = function () { w.SBBaoCaoNhanh.tip(o, { duAnId: id, ma: (art.querySelector("[data-lenh='bccn']") || { getAttribute: function () { return ''; } }).getAttribute('data-ma') || '', ngay: st.ngay || homNay(), dong: function () { delete st.tipMo[k]; delete st.tipEl[k]; nutTip(o.__art, false); } }); };
            if (w.SBBaoCaoNhanh && w.SBBaoCaoNhanh.tip) chay();
            else $.ajax({ url: "/js/sb-baocao-nhanh.js?v=20261216cn5", dataType: "script", cache: true, global: false }).done(chay).fail(function () { o.innerHTML = "<div class='bnm-trong'>Không tải được mô-đun báo cáo.</div>"; });
        }
        o.__art = art;
        var dau = art.querySelector(".ddhn-da__cc"); art.insertBefore(o, dau ? dau.nextSibling : art.firstChild);
        nutTip(art, true);
    }
    function tuMoTip() {
        hop.querySelectorAll(".ddhn-da.dang-mo").forEach(function (art) {
            var b = art.querySelector("[data-lenh='bccn']"), id = b && b.getAttribute("data-da");
            if (id && st.tipMo[khoaTip(id)]) chenTip(art, id);
        });
    }
    function tipBaoCao(b) {
        var art = b.closest(".ddhn-da"), id = b.getAttribute("data-da"), k = khoaTip(id), cu = art && art.querySelector(".bnm-tip");
        if (cu) { cu.remove(); delete st.tipMo[k]; nutTip(art, false); return; }
        st.tipMo[k] = 1; chenTip(art, id);
    }

    /* 13/12 tối (bản 2): người quản lý chấm công dự án dưới tên dự án (★ phụ trách chính, «uỷ quyền») */
    function quanLyDa(ds) {
        if (!ds) return "";   // máy chủ chưa có bản 2
        if (!ds.length) return "<span class='ddhn-ql ddhn-ql--trong'><i class='fas fa-user-shield' aria-hidden='true'></i> Chưa có người quản lý chấm công</span>";
        return "<span class='ddhn-ql'><i class='fas fa-user-shield' aria-hidden='true'></i> Quản lý chấm công: " + ds.map(function (q) {
            return "<b" + (q.Sdt ? " title='" + esc(q.Sdt) + "'" : "") + ">" + esc(q.HoTen) + (q.Chinh ? " ★" : "") + "</b>" + (q.UyQuyen ? " <em>(uỷ quyền)</em>" : "");
        }).join(", ") + "</span>";
    }

    /* 13/12 tối: giờ vào – ra người lao động dự án; có vào chưa ra → «chưa ra»; không giờ → nguồn (quản lý điểm danh / chấm công dự án) */
    function gioDa(x) {
        var cb = x.CanhBao ? " title='" + esc(x.CanhBao) + "'" : "";
        if (x.GioVao) return "<span class='ddhn-nhan ddhn-nhan--tot'" + cb + "><i class='fas fa-sign-in-alt' aria-hidden='true'></i> " + esc(x.GioVao) + "</span>" +
            (x.GioRa ? "<span class='ddhn-nhan ddhn-nhan--tot'" + cb + "><i class='fas fa-sign-out-alt' aria-hidden='true'></i> " + esc(x.GioRa) + "</span>"
                     : "<span class='ddhn-nhan ddhn-nhan--vua'>Chưa ra</span>");
        return "<span class='ddhn-nhan ddhn-nhan--tot'>" + (x.Nguon === "QL" ? "Quản lý điểm danh" : x.Nguon === "CC" ? "Có chấm công dự án" : "Đã điểm danh") + "</span>";
    }

    /* ---------- 16/12/2026: popup «Tóm tắt điểm danh» theo ngày đang chọn ----------
       Chủ dự án «có thêm nút icon nhỏ để goi popup làm tóm tắt điểm danh theo ngày chọn».
       Dùng đúng số liệu ddhn-tongquan của bảng (st.data) nên luôn khớp hai thẻ; không gọi thêm lệnh, không thêm quyền: số phút muộn của từng người
       chỉ có khi máy chủ trả (XemGio). Đổi ngày trong popup = đổi ô ngày của bảng (doiNgay). Đóng: ✕ / Esc / bấm nền. */
    var tom = null, tomNen = null;
    var THU = ["Chủ nhật", "Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy"];
    function luiNgay(s, n) { var p = String(s).split("-"), x = new Date(Date.UTC(+p[0], +p[1] - 1, +p[2] + n)); return x.toISOString().slice(0, 10); }
    function thuNgay(s) { var p = String(s).slice(0, 10).split("-"); return THU[new Date(Date.UTC(+p[0], +p[1] - 1, +p[2])).getUTCDay()] + " " + ngayVn(s); }
    var NGHI_TOM = { NGHI: "nghỉ phép", XINNGHI: "xin nghỉ chờ duyệt", WFH: "đăng ký từ xa chưa chấm" };
    var DA_TOM = { CT: "công tác", WFH: "làm từ xa", HT: "tại hiện trường", DA: "làm tại dự án" };
    /* gom số liệu một lần, dùng cho cả popup lẫn văn bản sao chép */
    function gomTom(dt) {
        var c = dt.Cty || {}, a = dt.DuAnThe || {}, ds = dt.CtyDs || [], ngay = String(dt.Ngay || st.ngay).slice(0, 10), cu = ngay < homNay(), nghiLich = dt.HeSoNgay === 0;
        var dem = function (o, k) { o[k] = (o[k] || 0) + 1; }, nghi = {}, noi = {}, pb = [], theo = {};
        ds.forEach(function (x) {
            if (x.Nhom === "NGHI") dem(nghi, NGHI_TOM[x.TrangThai] || "nghỉ / có đơn");
            if (x.Nhom === "DA" && DA_TOM[x.Noi]) dem(noi, DA_TOM[x.Noi]);
            var k = x.PhongBan || "Chưa có phòng ban", p = theo[k];
            if (!p) pb.push(p = theo[k] = { ten: k, da: 0, tong: 0, chua: [], may: [], muon: [], nghi: [], lam: [] });
            if (x.Nhom === "DA" || x.Nhom === "CHUA" || x.Nhom === "MAY") p.tong++;
            if (x.Nhom === "DA") p.da++;
            if (x.Nhom === "CHUA") p.chua.push(x.HoTen);
            if (x.Nhom === "MAY") p.may.push(x.HoTen);
            if (x.Nhom === "NGHI") p.nghi.push(x.HoTen + " (" + (NGHI_TOM[x.TrangThai] || "nghỉ / có đơn") + ")");
            if (x.Muon > 0) p.muon.push([x.Muon, x.HoTen + " " + x.Muon + "′"]);
            if (x.LamNgayNghi) p.lam.push(x.HoTen);
        });
        var thay = 0;
        pb.forEach(function (p) { thay += p.muon.length; p.muon = p.muon.sort(function (x, y) { return y[0] - x[0]; }).map(function (x) { return x[1]; }); });
        var co = function (p) { return p.chua.length + p.may.length + p.muon.length + p.nghi.length + p.lam.length > 0; };
        var chu = cu ? "vắng chưa giải trình" : "chưa chấm";
        return {
            ngay: ngay, cu: cu, nghiLich: nghiLich, tenNghi: dt.TenNgayNghi || "", luc: String(dt.LucTinh || "").slice(11, 16), chuChua: chu,
            da: c.Da || 0, tong: (c.Da || 0) + (c.Chua || 0) + (c.ChoMay || 0), chua: c.Chua || 0, may: c.ChoMay || 0, muon: c.DiMuon || 0, lich: c.NgayNghi || 0, lam: c.LamNgayNghi || 0, nghi: nghi, noi: noi,
            muonAn: Math.max(0, (c.DiMuon || 0) - thay),
            pb: pb.filter(co).sort(function (x, y) { return y.chua.length - x.chua.length || y.muon.length - x.muon.length || x.ten.localeCompare(y.ten, "vi"); }),
            du: pb.filter(function (p) { return !co(p) && p.tong; }).sort(function (x, y) { return x.ten.localeCompare(y.ten, "vi"); }),
            dDa: a.Da || 0, dTong: (a.Da || 0) + (a.Chua || 0), dChua: a.Chua || 0, dNghi: a.Nghi || 0, soDa: a.SoDuAn || 0, soThieu: a.DuAnChua || 0,
            chuDa: cu && !nghiLich ? "vắng chưa giải trình" : "chưa điểm danh",
            duAn: (dt.DuAn || []).map(function (p) { return { ma: p.Ma || p.Ten, ten: p.Ma ? p.Ten : "", da: p.Da || 0, tong: (p.Da || 0) + (p.Chua || 0), chua: p.Chua || 0, nghi: p.Nghi || 0, ql: p.QuanLy }; })
                .sort(function (x, y) { return y.chua - x.chua || String(x.ma).localeCompare(String(y.ma)); }),
            rong: !ds.length && !(dt.DuAn || []).length
        };
    }
    function cacSo(g) {   // [số, chữ, kiểu] — phần công ty
        var r = [];
        if (g.chua) r.push([g.chua, g.chuChua, "xau"]);
        if (g.may) r.push([g.may, "chờ máy chấm công", "vua"]);
        if (g.muon) r.push([g.muon, "đi muộn", "vua"]);
        Object.keys(g.nghi).forEach(function (k) { r.push([g.nghi[k], k, "nhe"]); });
        if (g.lam) r.push([g.lam, "làm ngày nghỉ", "nhe"]);
        else if (g.lich) r.push([g.lich, "nghỉ theo lịch", "nhe"]);
        return r;
    }
    function chuNoi(g) { return Object.keys(g.noi).map(function (k) { return g.noi[k] + " " + k; }).join(", "); }
    function chuQl(ql) {   // người phụ trách chấm công: người chính (★) nếu có, không thì mọi người quản lý; không có dữ liệu → null
        if (!ql) return null;
        var ch = ql.filter(function (q) { return q.Chinh; }); if (!ch.length) ch = ql.filter(function (q) { return !q.UyQuyen; }); if (!ch.length) ch = ql;
        return ch.map(function (q) { return q.HoTen; }).join(", ") || "chưa có";
    }
    function vietHoa(t) { return t.charAt(0).toUpperCase() + t.slice(1); }
    function thanTom() {
        var dt = st.data;
        if (st.dangTai && !dt) return "<div class='ddhn-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</div>";
        if (!dt) return "<div class='ddhn-trong ddhn-trong--loi'>" + esc(st.loi || "Không có dữ liệu.") + "</div>";
        var g = gomTom(dt), h = st.loi ? "<div class='ddhn-canh'>" + esc(st.loi) + "</div>" : "";
        if (g.nghiLich) h += "<div class='ddhn-canh ddhn-canh--nhe'>Ngày nghỉ" + (g.tenNghi ? ": " + esc(g.tenNghi) : " theo lịch công ty") + ".</div>";
        if (g.rong) return h + "<div class='ddhn-trong'>Không có dữ liệu.</div>";
        var dong = function (nhan, ds, lop) { return ds.length ? "<p class='ddhn-tom__d'><b" + (lop ? " class='" + lop + "'" : "") + ">" + nhan + " (" + ds.length + "):</b> " + ds.map(esc).join(", ") + "</p>" : ""; };
        var so = function (ds) { return ds.length ? "<p class='ddhn-tom__so'>" + ds.map(function (x) { return "<span class='ddhn-nhan ddhn-nhan--" + x[2] + "'>" + x[0] + " " + esc(x[1]) + "</span>"; }).join("") + "</p>" : ""; };
        h += "<section class='ddhn-tom__k'><h3><i class='fas fa-building' aria-hidden='true'></i>Công ty <span><b>" + g.da + "</b>/" + g.tong + " đã chấm</span></h3>" + so(cacSo(g));
        if (chuNoi(g)) h += "<p class='ddhn-tom__d'>Trong số đã chấm: " + esc(chuNoi(g)) + ".</p>";
        if (g.muonAn) h += "<p class='ddhn-tom__d ddhn-tom__mo'>Tên người đi muộn chỉ hiện với người được xem giờ của họ.</p>";
        if (!(dt.CtyDs || []).length) h += "<p class='ddhn-tom__d'>Không có dữ liệu.</p>";
        h += g.pb.map(function (p) {
            return "<div class='ddhn-tom__pb'><h4>" + esc(p.ten) + (p.tong ? " <span>" + p.da + "/" + p.tong + "</span>" : "") + "</h4>" + dong(vietHoa(g.chuChua), p.chua, "ddhn-xau") + dong("Chờ máy chấm công", p.may, "ddhn-vua") +
                dong("Đi muộn", p.muon, "ddhn-vua") + dong("Nghỉ / có đơn", p.nghi) + dong("Làm ngày nghỉ", p.lam) + "</div>";
        }).join("");
        if (g.du.length) h += "<p class='ddhn-tom__d ddhn-tom__mo'>Đủ người: " + g.du.map(function (p) { return esc(p.ten) + " (" + p.tong + ")"; }).join(", ") + ".</p>";
        h += "</section><section class='ddhn-tom__k'><h3><i class='fas fa-hard-hat' aria-hidden='true'></i>Dự án <span><b>" + g.dDa + "</b>/" + g.dTong + " người</span></h3>";
        if (!g.duAn.length) return h + "<p class='ddhn-tom__d'>Không có dữ liệu.</p></section>";
        h += so([[g.dChua, g.chuDa, g.dChua ? "xau" : "tot"], [g.soDa, "dự án" + (g.soThieu ? ", " + g.soThieu + " còn thiếu người" : ", đủ người"), "nhe"]].concat(g.dNghi ? [[g.dNghi, "vắng / phép", "nhe"]] : []));
        h += "<ul class='ddhn-tom__da'>" + g.duAn.map(function (p) {
            var ql = chuQl(p.ql);
            return "<li><div><b>" + esc(p.ma) + "</b>" + (p.ten ? "<small>" + esc(p.ten) + "</small>" : "") + (ql ? "<small>Phụ trách chấm công: " + esc(ql) + "</small>" : "") + "</div>" +
                "<span><b>" + p.da + "</b>/" + p.tong + "<small>" + (p.chua ? "<em class='ddhn-xau'>thiếu " + p.chua + "</em>" : "đủ") + (p.nghi ? " · " + p.nghi + " vắng / phép" : "") + "</small></span></li>";
        }).join("") + "</ul></section>";
        return h;
    }
    function vanBanTom(dt) {   // văn bản gọn dán Zalo
        var g = gomTom(dt), r = ["ĐIỂM DANH " + thuNgay(g.ngay) + (g.cu || !g.luc ? "" : " (lúc " + g.luc + ")")];
        if (g.nghiLich) r.push("Ngày nghỉ" + (g.tenNghi ? ": " + g.tenNghi : " theo lịch công ty"));
        if (g.rong) return r.concat("Không có dữ liệu").join("\n");
        r.push("", "CÔNG TY: " + g.da + "/" + g.tong + " đã chấm");
        var s = cacSo(g).map(function (x) { return x[0] + " " + x[1]; }); if (s.length) r.push(vietHoa(s.join(", ")));
        if (chuNoi(g)) r.push("Trong số đã chấm: " + chuNoi(g));
        g.pb.forEach(function (p) {
            r.push("• " + p.ten + (p.tong ? " " + p.da + "/" + p.tong : ""));
            [[vietHoa(g.chuChua), p.chua], ["Chờ máy chấm công", p.may], ["Đi muộn", p.muon], ["Nghỉ / có đơn", p.nghi], ["Làm ngày nghỉ", p.lam]].forEach(function (x) { if (x[1].length) r.push("   " + x[0] + ": " + x[1].join(", ")); });
        });
        if (g.du.length) r.push("• Đủ người: " + g.du.map(function (p) { return p.ten + " (" + p.tong + ")"; }).join(", "));
        r.push("", "DỰ ÁN: " + (g.duAn.length ? g.dDa + "/" + g.dTong + " người, " + g.soDa + " dự án" + (g.soThieu ? " (" + g.soThieu + " còn thiếu)" : "") : "không có dữ liệu"));
        g.duAn.forEach(function (p) { var ql = chuQl(p.ql); r.push("• " + p.ma + ": " + p.da + "/" + p.tong + (p.chua ? ", thiếu " + p.chua : ", đủ") + (p.nghi ? ", " + p.nghi + " vắng / phép" : "") + (ql ? " (phụ trách: " + ql + ")" : "")); });
        return r.join("\n");
    }
    function dungTom() {
        if (tom) return;
        tomNen = d.createElement("div"); tomNen.className = "ddhn-nen ddhn-nen--tom"; tomNen.hidden = true; tomNen.addEventListener("click", dongTom);
        tom = d.createElement("section"); tom.className = "ddhn-tom"; tom.hidden = true;
        tom.setAttribute("role", "dialog"); tom.setAttribute("aria-modal", "true"); tom.setAttribute("aria-labelledby", "ddhnTomTd");
        var nutIc = function (l, t, i) { return "<button type='button' class='ddhn-btn ddhn-btn--ic' data-tom='" + l + "' title='" + t + "' aria-label='" + t + "'><i class='fas " + i + "' aria-hidden='true'></i></button>"; };
        tom.innerHTML = "<header class='ddhn-tom__dau'><i class='fas fa-clipboard-list ddhn-dau__ic' aria-hidden='true'></i><h2 id='ddhnTomTd'>Tóm tắt điểm danh<small></small></h2>" + nutIc("dong", "Đóng", "fa-times") + "</header>" +
            "<div class='ddhn-tom__thanh'>" + nutIc("truoc", "Ngày trước", "fa-chevron-left") + "<input type='date' class='ddhn-ngay' aria-label='Ngày tóm tắt' />" + nutIc("sau", "Ngày sau", "fa-chevron-right") +
            "<button type='button' class='ddhn-btn ddhn-btn--chep' data-tom='chep'><i class='fas fa-copy' aria-hidden='true'></i><span>Sao chép</span></button></div><div class='ddhn-tom__than' tabindex='-1'></div>";
        d.body.appendChild(tomNen); d.body.appendChild(tom);
        tom.addEventListener("click", function (e) {
            var b = e.target.closest("[data-tom]"), l = b && b.getAttribute("data-tom"); if (!l) return;
            if (l === "dong") dongTom(); else if (l === "truoc") doiNgay(luiNgay(st.ngay, -1)); else if (l === "sau") doiNgay(luiNgay(st.ngay, 1)); else if (l === "chep" && st.data) chepTom(vanBanTom(st.data));
        });
        tom.addEventListener("change", function (e) { if (e.target.classList.contains("ddhn-ngay")) doiNgay(e.target.value); });
        tom.addEventListener("keydown", function (e) {   // Tab đi vòng trong popup
            if (e.key !== "Tab") return;
            var ds = Array.prototype.filter.call(tom.querySelectorAll("button, input, a[href]"), function (x) { return !x.disabled && x.tabIndex >= 0 && x.offsetParent; });
            var dau = ds[0], cuoi = ds[ds.length - 1];
            if (e.shiftKey && d.activeElement === dau) { e.preventDefault(); cuoi.focus(); } else if (!e.shiftKey && d.activeElement === cuoi) { e.preventDefault(); dau.focus(); }
        });
    }
    function moTom() {
        dungTom(); tomNen.hidden = false; tom.hidden = false; veTom();
        tom.querySelector(".ddhn-tom__than").scrollTop = 0;
        try { tom.querySelector("[data-tom='dong']").focus({ preventScroll: true }); } catch (e) { }
    }
    function dongTom() {
        if (!tom || tom.hidden) return;
        tom.hidden = true; tomNen.hidden = true;
        var b = hop && hop.querySelector("[data-lenh='tom']"); if (b) try { b.focus({ preventScroll: true }); } catch (e) { }
    }
    function veTom() {
        if (!tom || tom.hidden) return;
        var hn = homNay(), dau = luiNgay(hn, -31), o = tom.querySelector("input.ddhn-ngay"), ngay = st.data ? String(st.data.Ngay || st.ngay).slice(0, 10) : st.ngay;
        if (o.getAttribute("max") !== hn) { o.setAttribute("min", dau); o.setAttribute("max", hn); }
        if (o.value !== st.ngay) o.value = st.ngay;
        tom.querySelector("h2 small").textContent = thuNgay(ngay) + (st.data && ngay === hn ? " · cập nhật " + String(st.data.LucTinh || "").slice(11, 16) : "");
        tom.querySelector("[data-tom='truoc']").disabled = st.ngay <= dau;
        tom.querySelector("[data-tom='sau']").disabled = st.ngay >= hn;
        tom.querySelector("[data-tom='chep']").disabled = !st.data;
        tom.querySelector(".ddhn-tom__than").innerHTML = thanTom();
    }
    function chepTom(t) {
        var xong = function () { baoOk("Đã sao chép, dán vào Zalo."); };
        var tay = function () {   // trình duyệt không cho ghi bộ nhớ tạm (trang http) → chép qua ô ẩn trong popup
            var o = d.createElement("textarea"), ok = false, cu = d.activeElement; o.value = t; o.className = "ddhn-tom__an"; o.setAttribute("readonly", ""); tom.appendChild(o); o.select();
            try { ok = d.execCommand("copy"); } catch (e) { } o.remove(); if (cu && cu.focus) cu.focus();
            if (ok) xong(); else baoLoi("Trình duyệt không cho sao chép.");
        };
        if (navigator.clipboard && w.isSecureContext) navigator.clipboard.writeText(t).then(xong, tay); else tay();
    }

    /* ---------- uỷ quyền xem ---------- */
    function taiUq() { return api("ddhn-uq-ds", {}).then(function (ds) { st.uqDs = ds || []; }, function (m) { baoLoi(m); }).always(ve); }
    var TINH = { HIEULUC: ["Đang hiệu lực", "tot"], CHUA: ["Chưa đến ngày", "vua"], HETHAN: ["Hết hạn", "nhe"], KHOA: ["Tài khoản khoá", "xau"] };
    function veUq() {
        var h = "<p class='ddhn-ghichu'>Mặc định chỉ ceo xem. Người được uỷ quyền xem cùng bảng số liệu và nhận chuông tổng hợp mỗi ngày; không cấp thêm quyền màn nào khác. Lịch sử ở <a href='/TaiKhoan/UyQuyen?tab=cap'>Uỷ quyền tài khoản</a>.</p>";
        h += "<div class='ddhn-form'><label class='ddhn-o ddhn-o--rong'><span>Người được xem</span>" +
            (st.chon ? "<span class='ddhn-chon'>" + esc(st.chon.HoTen || st.chon.UserName) + " <small>(" + esc(st.chon.UserName) + ")</small><button type='button' class='ddhn-btn ddhn-btn--ic' data-lenh='bochon' aria-label='Chọn người khác'><i class='fas fa-times' aria-hidden='true'></i></button></span>"
                : "<input type='search' class='ddhn-tim' placeholder='Gõ tên hoặc tài khoản…' autocomplete='off' />" +
                  (st.timKq.length ? "<ul class='ddhn-goiy' role='listbox'>" + st.timKq.map(function (x, i) { return "<li><button type='button' data-chon='" + i + "'>" + esc(x.HoTen || x.UserName) + " <small>" + esc(x.UserName) + "</small></button></li>"; }).join("") + "</ul>" : "")) +
            "</label>" +
            "<label class='ddhn-o'><span>Từ ngày</span><input type='date' class='ddhn-tu' value='" + homNay() + "' /></label>" +
            "<label class='ddhn-o'><span>Đến ngày <small>(trống = vĩnh viễn)</small></span><input type='date' class='ddhn-den' /></label>" +
            "<label class='ddhn-o ddhn-o--rong'><span>Lý do</span><input type='text' class='ddhn-lydo' maxlength='500' placeholder='VD: trưởng phòng hành chính theo dõi điểm danh thay' /></label>" +
            "<div class='ddhn-o ddhn-o--rong ddhn-o--nut'><button type='button' class='ddhn-btn ddhn-btn--chinh' data-lenh='cap'><i class='fas fa-check' aria-hidden='true'></i><span>Cấp quyền xem</span></button></div></div>";
        h += "<div class='ddhn-nhom'>Đang được xem (" + st.uqDs.length + ")</div>";
        if (!st.uqDs.length) return h + "<div class='ddhn-trong'>Chưa uỷ quyền cho ai.</div>";
        h += "<ul class='ddhn-ds'>" + st.uqDs.map(function (x) {
            var t = TINH[x.TinhTrang] || ["", "nhe"];
            var dau = "<li class='ddhn-dong ddhn-dong--uq'><span class='ddhn-ten'>" + esc(x.HoTen || x.UserName) + "<small>" + esc(x.UserName) + " · " + (x.ToanBo ? "uỷ quyền toàn bộ" : "từ " + esc(ngayVn(x.TuNgay)) + (x.DenNgay ? " đến " + esc(ngayVn(x.DenNgay)) : ", vĩnh viễn")) + (x.LyDo ? " · " + esc(x.LyDo) : "") + "</small></span>" +
                "<span class='ddhn-tt'><span class='ddhn-nhan ddhn-nhan--" + t[1] + "'>" + esc(t[0]) + "</span></span>";
            if (x.ToanBo) return dau + "<a class='ddhn-btn' href='/TaiKhoan/UyQuyen?tab=cap' title='Uỷ quyền toàn bộ — thu hồi ở màn Uỷ quyền tài khoản'>Quản lý</a></li>";
            if (st.huy === x.Id) return dau + "<span class='ddhn-huy'><input type='text' class='ddhn-huy-lydo' placeholder='Lý do thu hồi (không bắt buộc)' aria-label='Lý do thu hồi' />" +
                "<button type='button' class='ddhn-btn ddhn-btn--xau' data-thuhoi='" + esc(x.Id) + "'>Thu hồi</button><button type='button' class='ddhn-btn' data-lenh='khonghuy'>Huỷ</button></span></li>";
            return dau + "<button type='button' class='ddhn-btn ddhn-btn--xau' data-huy='" + esc(x.Id) + "'>Thu hồi</button></li>";
        }).join("") + "</ul>";
        return h;
    }
    var henTim = 0;
    function xuLyNhap(e) {
        var t = e.target;
        if (st.sua && t.hasAttribute("data-sg")) {
            var id = t.getAttribute("data-id"), x = timCty(id) || {}; var g = st.sua.gt[id] || (st.sua.gt[id] = { v: x.GioVao || "", r: x.GioRa || "" });
            g[t.getAttribute("data-sg")] = t.value; return;
        }
        if (st.sua && t.classList.contains("ddhn-sua-ly")) { st.sua.ly = t.value; return; }
        if (t.classList.contains("ddhn-timda-o")) { st.timDa = t.value; locTimDa(); return; }
        if (t.classList.contains("ddhn-tim")) {
            clearTimeout(henTim); var v = t.value.trim();
            henTim = setTimeout(function () {
                api("ddhn-uq-tim", { Q: v }).then(function (ds) {
                    st.timKq = ds || []; ve();
                    var o = hop.querySelector(".ddhn-tim"); if (o) { o.value = v; o.focus(); try { o.setSelectionRange(v.length, v.length); } catch (z) { } }
                }, baoLoi);
            }, 280);
        }
    }
    function xuLyDoi(e) {
        if (e.target.classList.contains("ddhn-ngay")) doiNgay(e.target.value);
    }
    /* 14/12/2026 chủ dự án «tóm tắt sản lượng, điểm danh từng người — mở trực tiếp trên Điểm danh hôm nay»: bấm tên người →
       ngăn kéo «Công & sản lượng» (sb-tomtat-nguoi.js, lệnh ttn-xem — SP tự kiểm phạm vi: người không có quyền dự án chỉ thấy giờ vào / ra). */
    /* 15/12/2026 — huy hiệu 🏅 cạnh tên người được vinh danh 30 ngày qua (sb-vinhdanh.js nạp khi cần; lỗi thì bỏ qua) */
    function napVd() {
        function lay() { w.SBVinhDanh.huyHieu().then(function (m) { st.vd = m; if (hop && !hop.hidden && !st.uq) ve(); }); }
        if (w.SBVinhDanh) return lay();
        if (!d.querySelector("link[href*='sb-vinhdanh.css']")) { var l = d.createElement("link"); l.rel = "stylesheet"; l.href = "/css/sb-vinhdanh.css?v=1515khen"; d.head.appendChild(l); }
        $.ajax({ url: "/js/sb-vinhdanh.js?v=1515khen", dataType: "script", cache: true, global: false }).done(function () { if (w.SBVinhDanh) lay(); });
    }
    function hhVd(loai, id) { var m = st.vd && st.vd[loai]; return m && id && w.SBVinhDanh ? w.SBVinhDanh.huyHieuHtml(m[String(id).toUpperCase()]) : ""; }
    function tenNut(ten, loai, id) {
        return id ? "<button type='button' class='ddhn-ten-nut' data-lenh='ttn' data-" + loai + "='" + esc(id) + "' title='Xem công & sản lượng của " + esc(ten) + "'>" + esc(ten) + "</button>" : esc(ten);
    }
    function xuLyBam(e) {
        var b = e.target.closest("button, a"); if (!b || !hop.contains(b)) return;
        var l = b.getAttribute("data-lenh");
        if (l === "ttn") { if (w.sbTomTatNguoi) w.sbTomTatNguoi({ nhanSuId: b.getAttribute("data-ns"), tkId: b.getAttribute("data-tk"), ten: b.textContent, vao: hop }); return; }   // mở ngay trong khung, trượt từ phải
        if (l === "dong") return dong();
        if (l === "tom") return moTom();   // 16/12
        if (l === "chamnhanh") {   // 15/12: mở popup Chấm công nhanh (sb-chamnhanh.js) — dự án của dòng thì vào thẳng tab Điểm danh
            var daId = b.getAttribute("data-da");
            dong();
            var c0 = !daId && st.cho && st.cho.ds && st.cho.ds[0];   // 16/12 MODUYET-1612: nút chung đang có việc chờ duyệt → mở dự án chờ đầu tiên, tab Duyệt
            if (w.SBChamNhanh && SBChamNhanh.mo) SBChamNhanh.mo(daId ? { duAnId: daId, tab: b.getAttribute("data-mo") || (choCua(daId) ? "duyet" : "dd") } : c0 ? { duAnId: c0.id, tab: "duyet" } : {});
            return;
        }
        if (l === "mocho") { st.moCho = st.moCho === false; st.giuCuon = true; ve(); var bc = hop.querySelector("[data-lenh='mocho']"); if (bc) bc.focus({ preventScroll: true }); return; }   // 16/12: thu / mở khối chờ duyệt
        if (l === "chohet") { (st.choHet = st.choHet || {})[b.getAttribute("data-da")] = 1; st.giuCuon = true; ve(); return; }
        if (l === "bccn") return tipBaoCao(b);   // 13/12: tóm tắt báo cáo cuối ngày của dự án (SBBaoCaoNhanh.tip)
        if (b.hasAttribute("data-suagio")) { var nx = timCty(b.getAttribute("data-suagio")); if (nx) suaMotNguoi(nx); return; }
        if (b.hasAttribute("data-suapb")) {
            var kp = b.getAttribute("data-suapb"), cho = ((st.data || {}).CtyDs || []).some(function (x) { return x.CoSua && x.TrangThai === "CHOMAY" && (x.PhongBan || "Chưa có phòng ban") === kp; });
            st.sua = { pb: kp, gt: {}, loi: {}, ly: cho ? "Máy chấm công chưa gửi dữ liệu, cập nhật theo thực tế" : "", luu: false }; ve();
            var o1 = hop.querySelector("[data-sg]"); if (o1) o1.focus(); return;
        }
        if (l === "suahuy") { st.sua = null; ve(); return; }
        if (l === "sualuu") return luuPhong();
        if (l === "taida") return taiDuAn(b.getAttribute("data-da"));
        if (l === "tailai") { napCho(); return tai(true); }
        if (l === "uq") { st.uq = true; st.chon = null; st.timKq = []; st.huy = null; ve(); return taiUq(); }
        if (l === "veso") { st.uq = false; ve(); return; }
        if (l === "bochon") { st.chon = null; st.timKq = []; ve(); return; }
        if (l === "khonghuy") { st.huy = null; ve(); return; }
        if (l === "cap") {
            if (!st.chon) return baoLoi("Chọn người được xem.");
            var lyDo = (hop.querySelector(".ddhn-lydo") || {}).value || "";
            if (!lyDo.trim()) return baoLoi("Nhập lý do uỷ quyền.");
            b.disabled = true;
            return api("ddhn-uq-luu", { NguoiNhanId: st.chon.Id, TuNgay: (hop.querySelector(".ddhn-tu") || {}).value || homNay(), DenNgay: (hop.querySelector(".ddhn-den") || {}).value || "", LyDo: lyDo.trim() })
                .then(function (ds) { st.uqDs = ds || []; st.chon = null; st.timKq = []; baoOk("Đã uỷ quyền xem — người nhận được báo qua chuông."); ve(); }, function (m) { b.disabled = false; baoLoi(m); });
        }
        if (b.hasAttribute("data-chon")) { st.chon = st.timKq[+b.getAttribute("data-chon")]; st.timKq = []; ve(); return; }
        if (b.hasAttribute("data-huy")) { st.huy = b.getAttribute("data-huy"); ve(); var o = hop.querySelector(".ddhn-huy-lydo"); if (o) o.focus(); return; }
        if (b.hasAttribute("data-thuhoi")) {
            b.disabled = true;
            return api("ddhn-uq-thuhoi", { Id: b.getAttribute("data-thuhoi"), LyDo: (hop.querySelector(".ddhn-huy-lydo") || {}).value || "" })
                .then(function (ds) { st.uqDs = ds || []; st.huy = null; baoOk("Đã thu hồi."); ve(); }, function (m) { b.disabled = false; baoLoi(m); });
        }
        if (b.hasAttribute("data-tab")) { st.tab = b.getAttribute("data-tab"); ve(); return; }
        if (b.hasAttribute("data-loc")) { st.loc = b.getAttribute("data-loc"); st.locDa = {}; ve(); return; }
        if (b.hasAttribute("data-locda")) {   // 16/12: lọc riêng một dự án (bấm là mở danh sách)
            var dl = b.getAttribute("data-da"), vl = b.getAttribute("data-locda"); st.locDa[dl] = vl; st.mo[dl] = 1; st.giuCuon = true; ve();
            var bl = hop.querySelector("[data-locda='" + vl + "'][data-da='" + dl + "']"); if (bl) try { bl.focus({ preventScroll: true }); } catch (z) { }
            return;
        }
        if (l === "full") { st.full = b.getAttribute("data-da"); st.cuon = hop.querySelector(".ddhn-than").scrollTop; ve(); var bt = hop.querySelector("[data-lenh='thufull']"); if (bt) bt.focus({ preventScroll: true }); return; }
        if (l === "thufull") return thuFull();
        if (b.hasAttribute("data-mo")) { var id = b.getAttribute("data-mo"); if (st.full) return; st.mo[id] = b.getAttribute("aria-expanded") === "true" ? 0 : 1; st.giuCuon = true; ve(); return; }
        if (b.hasAttribute("data-mopb")) { var k = b.getAttribute("data-mopb"); st.moPb[k] = b.getAttribute("aria-expanded") === "true" ? 0 : 1; ve(); return; }
        if (l === "moHet" || l === "dongHet") {
            if (st.tab === "cty") { st.moPb = {}; ((st.data || {}).CtyDs || []).forEach(function (x) { st.moPb[x.PhongBan || "Chưa có phòng ban"] = l === "moHet" ? 1 : 0; }); }
            else ((st.data || {}).DuAn || []).forEach(function (p) { st.mo[p.Id] = l === "moHet" ? 1 : 0; });
            ve(); return;
        }
    }

    /* ---------- khởi động ---------- */
    /* 13/12/2026 chủ dự án «cửa sổ Điểm danh hôm nay cứ hiện liên tục, mặc dù đã tắt… Đã tắt rồi khi cần thì mở hoặc khi đăng nhập mới lại»:
       ?sbddhn=1 bị giữ lại trên địa chỉ (chuyển hướng Trang chủ / tải lại trang) nên mỗi lần nạp lại là tự mở. Nay:
       - đọc xong là gỡ ?sbddhn khỏi địa chỉ (history.replaceState) → tải lại / quay lại không mở nữa;
       - đã bấm ✕ / Esc / nền thì nhớ «đã tắt» theo tài khoản (localStorage) tới lần ĐĂNG NHẬP MỚI (trang đăng nhập đặt sessionStorage sbVuaDangNhap) — không tự mở nữa;
       - bấm lối vào (biểu tượng header, mục menu, lời nhắc chuông có ?sbddhn=1) là ý người dùng → luôn mở. */
    function khoaTat() { return "sbDdhnTat_" + (localStorage.getItem("sbNguoiDungCuoi") || ($("#sbHoursTrigger").attr("data-sb-owner") || "")); }
    try { if (sessionStorage.getItem("sbVuaDangNhap")) { sessionStorage.removeItem("sbVuaDangNhap"); Object.keys(localStorage).forEach(function (k) { if (k.indexOf("sbDdhnTat_") === 0) localStorage.removeItem(k); }); } } catch (e) { }   // dấu chỉ trang đăng nhập đặt, không nơi nào khác đọc → dùng xong gỡ để chỉ xoá «đã tắt» một lần mỗi lần đăng nhập
    d.addEventListener("click", function (e) {   // bấm link có ?sbddhn=1 (chuông, thông báo, menu mở trang mới) → trang sau mở bảng dù trước đó đã tắt
        var a = e.target && e.target.closest && e.target.closest("a[href*='sbddhn=1' i]"); if (a) try { sessionStorage.setItem("sbDdhnBam", "1"); } catch (x) { }
    }, true);
    function batDau() {
        var coThamSo = false; try { coThamSo = !!new URLSearchParams(location.search).get("sbddhn"); } catch (e) { }
        var bam = false; try { bam = sessionStorage.getItem("sbDdhnBam") === "1"; sessionStorage.removeItem("sbDdhnBam"); } catch (e) { }
        var daTat = false; try { daTat = localStorage.getItem(khoaTat()) === "1"; } catch (e) { }
        if (coThamSo) try { var u = new URL(location.href); u.searchParams.delete("sbddhn"); history.replaceState(history.state, "", u.pathname + u.search + u.hash); } catch (e) { }
        var tuMo = coThamSo && (bam || !daTat);
        quyen(coThamSo).then(function (q) {   // mở bằng ?sbddhn=1 (mục menu / chuông) → hỏi lại máy chủ, không dùng bản nhớ 10′ (quyền vừa được bật)
            st.quyen = q || {};
            if (!q || !q.Xem) return;
            ganNut(); theoDoiMenu();
            // số người chưa điểm danh trên biểu tượng: nạp nhẹ sau 3 giây, làm mới 5 phút / khi quay lại tab
            var nap = function () { if (d.hidden || (hop && !hop.hidden)) return; st.ngay = homNay(); api("ddhn-tongquan", {}).then(function (dt) { if (!hop || hop.hidden) st.data = dt; capNhatSo(dt); }); napSoDuyet(); };
            // 16/12 SODUYET-1612: duyệt / từ chối trong Chấm công nhanh → số trên biểu tượng cập nhật ngay (sb-chamnhanh.js phát sb:choduyet sau khi nạp lại danh sách dự án)
            $(d).on("sb:choduyet", function (e, r) { if (r) { _choP = $.Deferred().resolve(r).promise(); _choLuc = Date.now(); veSoDuyet(r); } });
            setTimeout(nap, 3000); setInterval(nap, 300000);
            var henMay = 0;   // 15/12 MAYTT-1512: máy chấm công có lượt mới → bảng đang mở (hôm nay) tải lại, không thì làm mới dấu trên biểu tượng
            $(d).on("sb:maychamcong", function () {
                if (henMay) return;
                henMay = setTimeout(function lam() {
                    henMay = 0; if (d.hidden) return;
                    if (!hop || hop.hidden) return nap();
                    var a = d.activeElement; if (a && hop.contains(a) && /^(INPUT|SELECT|TEXTAREA)$/.test(a.tagName)) { henMay = setTimeout(lam, 4000); return; }
                    if (!st.uq && st.ngay === homNay() && !st.dangTai) tai();
                }, 1000 + Math.random() * 3000);
            });
            d.addEventListener("visibilitychange", function () { if (!d.hidden) { clearTimeout(henTai); henTai = setTimeout(nap, 1500); } });
            if (tuMo) setTimeout(mo, 600);
        });
    }
    w.SBDdhn = { mo: function () { quyen().then(function (q) { st.quyen = q || {}; if (q && q.Xem) { ganNut(); mo(); } }); }, dong: dong };
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", function () { setTimeout(batDau, 1200); }); else setTimeout(batDau, 1200);
})();
