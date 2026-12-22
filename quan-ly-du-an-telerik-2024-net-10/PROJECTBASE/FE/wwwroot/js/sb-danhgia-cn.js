/* ===== SmartBee – Đánh giá / Góp ý chức năng (12/12/2026) =====
   Chủ dự án: «Hãy thêm chức năng đánh giá chức năng người dùng, gửi về tài khoản admin».
   Người dùng ở màn bất kỳ: «Đánh giá / Góp ý» → hộp nhỏ tự nhận màn đang mở; chấm sao (tuỳ chọn) + nội dung (tuỳ chọn) + ảnh chụp (dán Ctrl+V / kéo thả / chọn — bộ tải tệp chung site.js)
     rồi bấm MỘT chip loại = gửi luôn: Khen · Góp ý · Báo lỗi · Đề xuất. Admin (và ai được cấp quyền Xem chức năng) nhận chuông ngay.
   Người gửi: tab «Góp ý của tôi» (trạng thái + trả lời; chuông khi admin trả lời / đổi trạng thái — #gop-y-cua-toi).
   Người quản lý: màn /CauHinhHeThong/DanhGiaChucNang (SBDanhGia.manQuanLy): việc chưa xong lên đầu, lọc màn / loại / sao / trạng thái, điểm TB + xếp hạng màn bị chê,
     trả lời + đổi trạng thái từng góp ý hoặc hàng loạt, lịch sử xử lý.
   Lối vào: nút footer cạnh «Hướng dẫn» / «Hướng dẫn màn này», menu tài khoản, chuông (sb-khung.js › SBDanhGia.nguonChuong), Ctrl/⌘+K (SBDanhGia.lenh).
   Nguồn: POST /Home/DgApi/{mo|gui|danhsach|thongke|chitiet|anh|xuly} → BE api/cauhinhhethong/dg-* → sp_HT_DanhGia_* (DOCUMENTS/HeThong/danhgia_chucnang_12-12.sql).
   Khung hộp dùng chung .sbcn-* (Có gì mới / Xin cấp quyền): ✕, Esc, bấm nền đều đóng; điện thoại full màn. */
(function (w, d) {
    "use strict";
    if (w.SBDanhGia) return;
    var NHUNG = /[?&]sbembed=1/.test(location.search) || w.self !== w.top;
    var LOAI = [["KHEN", "Khen", "fa-thumbs-up"], ["GOPY", "Góp ý", "fa-comment-dots"], ["LOI", "Báo lỗi", "fa-bug"], ["DEXUAT", "Đề xuất", "fa-lightbulb"]];
    var TEN_LOAI = { KHEN: "Khen", GOPY: "Góp ý", LOI: "Báo lỗi", DEXUAT: "Đề xuất" };
    var TT = { 0: ["Mới", "warn"], 1: ["Đang xử lý", "info"], 2: ["Đã xong", "ok"], 3: ["Không xử lý", "mo"] };
    var NHAN_SAO = ["", "Rất tệ", "Chưa tốt", "Bình thường", "Tốt", "Rất tốt"];
    var hop = null, nen = null, truocDo = null, MO = null, sao = 0, anh = [], dangGui = false, SO_MOI = 0, QUYEN = -1;

    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function ngay(t, coNam) { var x = new Date(t); if (isNaN(x)) return ""; var p = function (n) { return ("0" + n).slice(-2); }; return p(x.getDate()) + "/" + p(x.getMonth() + 1) + (coNam ? "/" + x.getFullYear() : "") + " " + p(x.getHours()) + ":" + p(x.getMinutes()); }
    function goi(id, o) {
        return fetch("/Home/DgApi/" + id, { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json; charset=utf-8", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(o || {}) })
            .then(function (r) { var ct = r.headers.get("content-type") || ""; if (r.status === 413) throw new Error("Ảnh quá lớn — bỏ bớt ảnh rồi gửi lại."); if (!r.ok || ct.indexOf("json") < 0) throw new Error("Hết phiên hoặc lỗi máy chủ."); return r.json(); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Lỗi máy chủ."); return r.Data; });
    }
    function bao(loai, m) { if (w.toastr && toastr[loai]) toastr[loai](m); else if (loai === "error") alert(m); }
    function saoHtml(n, nho) { n = +n || 0; var h = ""; for (var i = 1; i <= 5; i++) h += "<i class='" + (i <= Math.round(n) ? "fas" : "far") + " fa-star' aria-hidden='true'></i>"; return "<span class='sbdg-sao" + (nho ? " sbdg-sao--nho" : "") + "' title='" + (n ? n + " sao" : "Không chấm") + "'>" + h + "</span>"; }
    function the(tt) { var t = TT[tt] || TT[0]; return "<span class='sbxq-the sbxq-the--" + t[1] + "'>" + t[0] + "</span>"; }
    function theLoai(l) { var x = LOAI.filter(function (a) { return a[0] === l; })[0] || LOAI[1]; return "<span class='sbdg-loai sbdg-loai--" + x[0].toLowerCase() + "'><i class='fas " + x[2] + "' aria-hidden='true'></i>" + x[1] + "</span>"; }
    // tên màn đang mở: mục breadcrumb cuối → tiêu đề trang → document.title
    function tenTrang() {
        var c = d.querySelector(".breadcrumb .active, .breadcrumb li:last-child, .content-header h1, .page-title, h1");
        var t = (c && c.textContent || "").replace(/\s+/g, " ").trim();
        // 12/12 demo: Trang chủ không có breadcrumb, tiêu đề «SmartBee - Quản lý việc» (SmartBee đứng TRƯỚC) → gọi đúng «Trang chủ»
        if (!t && /^\/(home(\/index)?\/?)?$/i.test(location.pathname)) t = "Trang chủ";
        return (t || (d.title || "").replace(/\s*[-|–]\s*SmartBee.*$/i, "").replace(/^\s*SmartBee\s*[-|–]\s*/i, "").trim() || location.pathname).slice(0, 300);
    }
    // 12/12 demo: thanh dính đáy (position: sticky) nằm trong khung cuộn kéo dài xuống DƯỚI chân trang cố định (.main-footer)
    // → bị che nút. Đo phần chân trang đè lên khung cuộn rồi cộng vào bottom (giữ khoảng cách gốc của CSS).
    function neDay(el) {
        if (el.dataset.dayGoc == null) el.dataset.dayGoc = parseFloat(getComputedStyle(el).bottom) || 0;
        var goc = +el.dataset.dayGoc, ft = d.querySelector(".main-footer"), de = 0;
        if (ft && getComputedStyle(ft).position === "fixed" && ft.offsetHeight) {
            var p = el.parentElement, day = innerHeight;
            while (p && p !== d.body) { var o = getComputedStyle(p).overflowY; if (o === "auto" || o === "scroll") { day = Math.min(innerHeight, p.getBoundingClientRect().bottom); break; } p = p.parentElement; }
            de = Math.max(0, day - ft.getBoundingClientRect().top);
        }
        el.style.bottom = (goc + de) + "px";
    }
    function thietBi() {
        var ua = navigator.userAgent || "", tr = /Edg\//.test(ua) ? "Edge" : /Chrome\//.test(ua) ? "Chrome" : /Safari\//.test(ua) ? "Safari" : /Firefox\//.test(ua) ? "Firefox" : "Khác";
        var hdh = /iPhone|iPad/.test(ua) ? "iOS" : /Android/.test(ua) ? "Android" : /Windows/.test(ua) ? "Windows" : /Mac OS/.test(ua) ? "macOS" : "";
        return innerWidth + "×" + innerHeight + " · " + tr + (hdh ? " · " + hdh : "") + (d.documentElement.getAttribute("data-theme-key") ? " · theme " + d.documentElement.getAttribute("data-theme-key") : "");
    }

    /* ---------- Khung hộp (.sbcn-*) ---------- */
    function moHop(tieuDe, icon, lop) {
        dongHop(); truocDo = d.activeElement;
        nen = d.createElement("div"); nen.className = "sbcn-nen";
        hop = d.createElement("div"); hop.className = "sbcn-hop sbdg-hop " + (lop || ""); hop.setAttribute("role", "dialog"); hop.setAttribute("aria-modal", "true"); hop.setAttribute("aria-labelledby", "sbdgTieuDe");
        hop.innerHTML = "<div class='sbcn-dau'><span class='sbcn-dau__ic'><i class='fas " + icon + "' aria-hidden='true'></i></span><h2 id='sbdgTieuDe'>" + esc(tieuDe) + "</h2>" +
            "<button type='button' class='sbcn-x' data-dong aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='sbxq-tab'></div><div class='sbcn-than'></div><div class='sbcn-chan'></div>";
        d.body.appendChild(nen); d.body.appendChild(hop); d.documentElement.classList.add("sbcn-mo");
        nen.addEventListener("click", dongHop);
        hop.addEventListener("click", function (e) { if (e.target.closest("[data-dong]")) { e.preventDefault(); dongHop(); } });
        return hop;
    }
    function dongHop() {
        if (!hop) return; anh.forEach(function (a) { try { URL.revokeObjectURL(a.url); } catch (e) { } });
        hop.remove(); if (nen) nen.remove(); hop = nen = null; d.documentElement.classList.remove("sbcn-mo");
        if (truocDo && truocDo.focus) try { truocDo.focus({ preventScroll: true }); } catch (e) { }
    }
    d.addEventListener("keydown", function (e) { if (e.key === "Escape" && hop) { e.stopPropagation(); dongHop(); } }, true);
    function than(html) { var t = hop.querySelector(".sbcn-than"); if (html != null) t.innerHTML = html; return t; }
    function chan(html) { var c = hop.querySelector(".sbcn-chan"); c.innerHTML = html; return c; }
    function dangTai(el) { (el || than()).innerHTML = "<div class='sbxq-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</div>"; if (!el) chan(""); }
    function tab(man) {
        var t = hop.querySelector(".sbxq-tab"), ds = [["gui", "Gửi góp ý"], ["cuatoi", "Góp ý của tôi"]];
        t.innerHTML = "<span class='sbk-gat' role='tablist'>" + ds.map(function (x) { return "<button type='button' role='tab' data-man='" + x[0] + "'" + (x[0] === man ? " class='on' aria-selected='true'" : " aria-selected='false'") + ">" + esc(x[1]) + "</button>"; }).join("") + "</span>" +
            (QUYEN & 1 ? "<a class='sbdg-quanly' href='/CauHinhHeThong/DanhGiaChucNang'><i class='fas fa-inbox' aria-hidden='true'></i>Quản lý góp ý" + (SO_MOI ? " <b class='sbcn-cham'>" + SO_MOI + "</b>" : "") + "</a>" : "");
        t.onclick = function (e) { var b = e.target.closest("[data-man]"); if (!b) return; if (b.getAttribute("data-man") === "gui") veGui(); else veCuaToi(); tab(b.getAttribute("data-man")); };
    }

    /* ---------- Hộp gửi ---------- */
    function mo(manDau) {
        if (NHUNG && w.top !== w.self) { try { if (w.top.SBDanhGia) return w.top.SBDanhGia.mo(manDau); } catch (e) { } }
        moHop("Đánh giá / Góp ý", "fa-star-half-alt");
        sao = 0; anh = []; MO = null;
        tab(manDau === "cuatoi" ? "cuatoi" : "gui"); dangTai();
        goi("mo", { Url: location.pathname }).then(function (x) {
            MO = x || {}; QUYEN = +MO.Quyen || 0; SO_MOI = +MO.SoMoi_QuanLy || 0; luuQuyen();
            if (!hop) return;
            tab(manDau === "cuatoi" ? "cuatoi" : "gui");
            if (manDau === "cuatoi") veCuaToi(); else veGui();
        }, function (e) { if (hop) than("<div class='sbxq-trong'>" + esc(e.message) + "</div>"); });
    }
    function conLuot() { return MO && MO.SoLanNgay > 0 ? Math.max(0, MO.SoLanNgay - (MO.DaGuiHomNay || 0)) : 99; }
    function veGui() {
        if (!hop || !MO) return;
        var ten = MO.TenMan || tenTrang();
        if (!MO.Bat) { than("<div class='sbxq-trong'>Chức năng góp ý đang tạm tắt.</div>"); chan("<button type='button' class='btn btn-light border' data-dong>Đóng</button>"); return; }
        if (!conLuot()) { than("<div class='sbxq-trong'>Bạn đã gửi " + MO.DaGuiHomNay + " góp ý hôm nay (tối đa " + MO.SoLanNgay + "). Cảm ơn bạn — mai gửi tiếp nhé.</div>"); chan("<button type='button' class='btn btn-light border' data-dong>Đóng</button>"); return; }
        than("<div class='sbdg-man'><i class='fas fa-window-maximize' aria-hidden='true'></i><span>Màn: <b>" + esc(ten) + "</b></span></div>" +
            "<div class='sbdg-cham' role='radiogroup' aria-label='Chấm sao'>" + [1, 2, 3, 4, 5].map(function (i) { return "<button type='button' role='radio' aria-checked='false' data-sao='" + i + "' aria-label='" + i + " sao — " + NHAN_SAO[i] + "' title='" + NHAN_SAO[i] + "'><i class='far fa-star' aria-hidden='true'></i></button>"; }).join("") +
            "<span class='sbdg-cham__nhan' data-dg='nhansao'>Chấm sao (không bắt buộc)</span></div>" +
            "<textarea class='form-control sbdg-nd' data-dg='nd' rows='3' maxlength='2000' placeholder='Bạn thấy màn này thế nào? Lỗi gì, muốn thêm gì… (không bắt buộc với Khen / Góp ý)'></textarea>" +
            "<div class='sbdg-anh' data-dg='anh'></div>" +
            "<label class='sbdg-them-anh' data-sbtl-giu><input type='file' accept='image/png,image/jpeg,image/webp' multiple data-sbtl-giu data-dg='tep' aria-label='Thêm ảnh chụp màn hình'>" +
            "<i class='fas fa-image' aria-hidden='true'></i><span>Thêm ảnh chụp <small>dán Ctrl+V · kéo thả · tối đa " + (MO.SoAnh || 3) + "</small></span></label>");
        chan("<span class='sbdg-chan__ghi'>Bấm một loại để gửi" + (MO.SoLanNgay > 0 ? " · hôm nay còn " + conLuot() + " lượt" : "") + "</span>" +
            "<div class='sbdg-chip'>" + LOAI.map(function (l) { return "<button type='button' class='btn btn-light border sbdg-chip__nut sbdg-chip__nut--" + l[0].toLowerCase() + "' data-gui='" + l[0] + "'><i class='fas " + l[2] + "' aria-hidden='true'></i>" + l[1] + "</button>"; }).join("") + "</div>");
        than().onclick = function (e) { var b = e.target.closest("[data-sao]"); if (b) datSao(+b.getAttribute("data-sao")); var x = e.target.closest("[data-boanh]"); if (x) { var i = +x.getAttribute("data-boanh"); try { URL.revokeObjectURL(anh[i].url); } catch (er) { } anh.splice(i, 1); veAnh(); } };
        than().onkeydown = function (e) { var b = e.target.closest("[data-sao]"); if (!b) return; if (e.key === "ArrowRight" || e.key === "ArrowLeft") { e.preventDefault(); var n = Math.max(1, Math.min(5, (sao || 0) + (e.key === "ArrowRight" ? 1 : -1))); datSao(n); hop.querySelector("[data-sao='" + n + "']").focus(); } };
        hop.querySelector("[data-dg='tep']").addEventListener("change", function () { themAnh(this.files); this.value = ""; });
        hop.querySelector(".sbcn-chan").onclick = function (e) { var b = e.target.closest("[data-gui]"); if (b) gui(b.getAttribute("data-gui"), b); };
        veAnh();
    }
    function datSao(n) {
        sao = sao === n ? 0 : n;
        [].forEach.call(hop.querySelectorAll("[data-sao]"), function (b) { var on = +b.getAttribute("data-sao") <= sao; b.classList.toggle("on", on); b.setAttribute("aria-checked", +b.getAttribute("data-sao") === sao ? "true" : "false"); b.querySelector("i").className = (on ? "fas" : "far") + " fa-star"; });
        hop.querySelector("[data-dg='nhansao']").textContent = sao ? sao + " sao — " + NHAN_SAO[sao] : "Chấm sao (không bắt buộc)";
    }
    // nén ảnh ở trình duyệt: cạnh dài ≤ 1600px, JPEG 0,82 (ảnh nhỏ / PNG nhỏ giữ nguyên) → ≤ 2 MB
    function nenAnh(f) {
        return new Promise(function (ok, loi) {
            if (!/^image\/(png|jpeg|webp|heic|heif)/i.test(f.type)) return loi(new Error("Chỉ nhận ảnh JPG / PNG / WEBP."));
            if (f.size <= 400 * 1024 && /^image\/(png|jpeg|webp)$/i.test(f.type)) return ok(f);
            if (!w.createImageBitmap) return f.size <= 2 * 1048576 ? ok(f) : loi(new Error("Ảnh quá lớn."));
            createImageBitmap(f).then(function (b) {
                var s = Math.min(1, 1600 / Math.max(b.width, b.height)), c = d.createElement("canvas"); c.width = Math.round(b.width * s); c.height = Math.round(b.height * s);
                c.getContext("2d").drawImage(b, 0, 0, c.width, c.height);
                c.toBlob(function (bl) { if (!bl) return loi(new Error("Không đọc được ảnh.")); ok(new File([bl], (f.name || "Anh").replace(/\.\w+$/, "") + ".jpg", { type: "image/jpeg" })); }, "image/jpeg", 0.82);
            }).catch(function () { loi(new Error("Không đọc được ảnh.")); });
        });
    }
    function themAnh(files) {
        var toiDa = (MO && MO.SoAnh) || 3, ds = [].slice.call(files || []);
        if (anh.length + ds.length > toiDa) { bao("warning", "Tối đa " + toiDa + " ảnh mỗi lần gửi."); ds = ds.slice(0, Math.max(0, toiDa - anh.length)); }
        ds.forEach(function (f) {
            nenAnh(f).then(function (g) {
                if (!hop) return;
                if (g.size > 2 * 1048576) { bao("warning", "Ảnh «" + f.name + "» vẫn lớn hơn 2 MB sau khi nén."); return; }
                anh.push({ file: g, url: URL.createObjectURL(g) }); veAnh();
            }, function (e) { bao("warning", e.message); });
        });
    }
    function veAnh() {
        var o = hop && hop.querySelector("[data-dg='anh']"); if (!o) return;
        o.innerHTML = anh.map(function (a, i) { return "<span class='sbdg-anh__the'><img src='" + a.url + "' alt='Ảnh " + (i + 1) + "'><button type='button' data-boanh='" + i + "' aria-label='Bỏ ảnh " + (i + 1) + "' title='Bỏ ảnh'><i class='fas fa-times' aria-hidden='true'></i></button></span>"; }).join("");
        o.hidden = !anh.length;
        var l = hop.querySelector(".sbdg-them-anh"); if (l) l.hidden = anh.length >= ((MO && MO.SoAnh) || 3);
    }
    function b64(f) { return new Promise(function (ok, loi) { var r = new FileReader(); r.onload = function () { ok(String(r.result).split(",")[1] || ""); }; r.onerror = function () { loi(new Error("Không đọc được ảnh.")); }; r.readAsDataURL(f); }); }
    function gui(loai, nut) {
        if (dangGui || !hop) return;
        var ndEl = hop.querySelector("[data-dg='nd']"), nd = (ndEl.value || "").trim();
        if ((loai === "LOI" || loai === "DEXUAT") && !nd) { bao("warning", loai === "LOI" ? "Mô tả ngắn lỗi gặp phải (bấm gì, thấy gì) để admin sửa được." : "Ghi ngắn đề xuất của bạn."); ndEl.focus(); return; }
        if (loai === "GOPY" && !nd && !sao && !anh.length) { bao("warning", "Chấm sao hoặc ghi vài chữ góp ý nhé."); ndEl.focus(); return; }
        dangGui = true; [].forEach.call(hop.querySelectorAll("[data-gui]"), function (b) { b.disabled = true; });
        var cu = nut.innerHTML; nut.innerHTML = "<i class='fas fa-spinner fa-spin' aria-hidden='true'></i>Đang gửi…";
        Promise.all(anh.map(function (a) { return b64(a.file).then(function (s) { return { ten: a.file.name, kieu: a.file.type, b64: s }; }); })).then(function (ds) {
            return goi("gui", { Url: location.pathname, TenMan: tenTrang(), Sao: sao || null, Loai: loai, NoiDung: nd, ThietBi: thietBi(), Ds: ds });
        }).then(function (x) {
            dangGui = false;
            bao("success", "Đã gửi " + TEN_LOAI[loai].toLowerCase() + " về admin — cảm ơn bạn!" + (x && !x.SoNguoiNhan ? "" : ""));
            if (MO) MO.DaGuiHomNay = (MO.DaGuiHomNay || 0) + 1;
            if (hop) { tab("cuatoi"); veCuaToi(x && x.DanhGiaId); }
        }, function (e) {
            dangGui = false; bao("error", e.message);
            if (hop) { nut.innerHTML = cu; [].forEach.call(hop.querySelectorAll("[data-gui]"), function (b) { b.disabled = false; }); }
        });
    }

    /* ---------- Góp ý của tôi ---------- */
    function veCuaToi(moiId) {
        dangTai();
        goi("danhsach", { Loai: "CUATOI" }).then(function (ds) {
            if (!hop) return; ds = ds || [];
            than(ds.length ? "<div class='sbxq-ds'>" + ds.map(function (r) {
                return "<div class='sbxq-dong sbxq-dong--doc sbdg-dong" + (r.Id === moiId ? " is-moi" : "") + "'><span class='sbxq-dong__ten'><b>" + esc(r.TenMan) + "</b>" +
                    "<small>" + theLoai(r.Loai) + (r.Sao ? " " + saoHtml(r.Sao, true) : "") + " · " + esc(ngay(r.NgayTao)) + (r.SoAnh ? " · 📎 " + r.SoAnh + " ảnh" : "") + "</small>" +
                    (r.NoiDung ? "<span class='sbdg-nd-doc'>" + esc(r.NoiDung) + "</span>" : "") +
                    (r.TraLoi ? "<span class='sbdg-traloi'><i class='fas fa-reply' aria-hidden='true'></i><span><b>Phản hồi</b> " + esc(r.TraLoi) + "</span></span>" : "") + "</span>" + the(r.TrangThai) + "</div>";
            }).join("") + "</div>" : "<div class='sbxq-trong'>Bạn chưa gửi góp ý nào. Mỗi góp ý giúp phần mềm tốt hơn 🙌</div>");
            chan("<span class='sbdg-chan__ghi'>Khi góp ý được trả lời / xử lý, bạn nhận thông báo ở chuông.</span><button type='button' class='btn btn-light border' data-dong>Đóng</button>");
        }, function (e) { if (hop) than("<div class='sbxq-trong'>" + esc(e.message) + "</div>"); });
    }

    /* ---------- Màn quản lý (/CauHinhHeThong/DanhGiaChucNang) ---------- */
    function manQuanLy(goc, o) {
        o = o || {}; var sua = !!o.sua, loc = { tt: "chua", loai: "", sao: "", ky: "90", man: "", tim: "" }, DS = [], TK = null, chon = {}, manHien = "ds";
        goc.innerHTML = "<div class='sbdg-ql'>" +
            "<div class='sbdg-ql__so' data-ql='so'></div>" +
            "<div class='sbdg-ql__thanh'><span class='sbk-gat' role='tablist' data-ql='tab'><button type='button' role='tab' class='on' aria-selected='true' data-tab='ds'>Góp ý</button><button type='button' role='tab' aria-selected='false' data-tab='man'>Theo chức năng</button></span>" +
            "<input type='search' class='form-control sbdg-ql__tim' data-ql='tim' placeholder='Tìm nội dung, người gửi, màn…' aria-label='Tìm góp ý'>" +
            "<select class='form-control' data-ql='ky' aria-label='Thời gian'><option value='30'>30 ngày</option><option value='90' selected>90 ngày</option><option value='365'>12 tháng</option><option value=''>Tất cả</option></select></div>" +
            "<div class='sbdg-ql__loc' data-ql='loc'>" +
            "<span class='sbk-gat sbdg-ql__tt' role='group' aria-label='Trạng thái'>" + [["chua", "Chưa xong"], ["0", "Mới"], ["1", "Đang xử lý"], ["2", "Đã xong"], ["3", "Không xử lý"], ["", "Tất cả"]].map(function (x) { return "<button type='button' data-tt='" + x[0] + "'" + (x[0] === "chua" ? " class='on' aria-pressed='true'" : " aria-pressed='false'") + ">" + x[1] + "</button>"; }).join("") + "</span>" +
            "<select class='form-control' data-ql='loai' aria-label='Loại'><option value=''>Mọi loại</option>" + LOAI.map(function (l) { return "<option value='" + l[0] + "'>" + l[1] + "</option>"; }).join("") + "</select>" +
            "<select class='form-control' data-ql='sao' aria-label='Sao'><option value=''>Mọi mức sao</option><option value='2'>Bị chê (≤ 2 sao)</option><option value='3'>≤ 3 sao</option></select>" +
            "<select class='form-control' data-ql='man' aria-label='Chức năng'><option value=''>Mọi chức năng</option></select></div>" +
            "<div class='sbdg-ql__than' data-ql='than' data-fit-fill></div>" +
            "<div class='sbdg-ql__loat' data-ql='loat' hidden><b data-ql='sochon'></b>" +
            "<input type='text' class='form-control' data-ql='tl-loat' maxlength='2000' placeholder='Trả lời chung (tuỳ chọn; bắt buộc khi «Không xử lý»)'>" +
            "<button type='button' class='btn btn-light border' data-loat='1'><i class='fas fa-tools' aria-hidden='true'></i>Đang xử lý</button>" +
            "<button type='button' class='btn btn-light border' data-loat='2'><i class='fas fa-check' aria-hidden='true'></i>Đã xong</button>" +
            "<button type='button' class='btn btn-light border' data-loat='3'><i class='fas fa-ban' aria-hidden='true'></i>Không xử lý</button>" +
            "<button type='button' class='btn btn-light border sbdg-nut-x' data-loat='bo' aria-label='Bỏ chọn' title='Bỏ chọn'><i class='fas fa-times' aria-hidden='true'></i></button></div></div>";
        var $ = function (k) { return goc.querySelector("[data-ql='" + k + "']"); };
        function tuNgay() { if (!loc.ky) return null; var x = new Date(); x.setDate(x.getDate() - (+loc.ky)); return x.toISOString().slice(0, 10); }
        function taiTK() {
            return goi("thongke", { TuNgay: tuNgay() }).then(function (x) {
                TK = x || { Man: [], Tong: {} }; var t = TK.Tong || {};
                $("so").innerHTML = [["Mới", t.SoMoi || 0, "fa-inbox", t.SoMoi ? "warn" : "", "0"], ["Đang xử lý", t.SoDangXuLy || 0, "fa-tools", "", "1"], ["Báo lỗi", t.SoLoi || 0, "fa-bug", t.SoLoi ? "bad" : "", "LOI"],
                    ["Điểm trung bình", t.SaoTB ? (+t.SaoTB).toFixed(1) + " ★" : "—", "fa-star", "", ""], ["Lượt góp ý", (t.SoLuot || 0) + " · " + (t.SoNguoi || 0) + " người", "fa-comments", "", ""]].map(function (c) {
                    return "<button type='button' class='sbdg-so" + (c[3] ? " sbdg-so--" + c[3] : "") + "'" + (c[4] ? " data-so='" + c[4] + "'" : " tabindex='-1'") + "><i class='fas " + c[2] + "' aria-hidden='true'></i><span><b>" + esc(c[1]) + "</b><small>" + c[0] + "</small></span></button>";
                }).join("");
                var s = $("man"), v = loc.man;
                s.innerHTML = "<option value=''>Mọi chức năng</option>" + (TK.Man || []).map(function (m) { return "<option value='" + esc(m.Khoa) + "'>" + esc(m.TenMan) + " (" + m.SoLuot + ")</option>"; }).join("");
                s.value = v;
                if (manHien === "man") veMan();
            }, function (e) { $("so").innerHTML = "<div class='sbxq-trong'>" + esc(e.message) + "</div>"; });
        }
        function taiDs() {
            dangTai($("than"));
            var tt = loc.tt === "chua" ? null : loc.tt === "" ? null : +loc.tt;
            return goi("danhsach", { Loai: "QUANLY", TrangThai: tt, LoaiDG: loc.loai || null, SaoToiDa: loc.sao ? +loc.sao : null, ControllerName: loc.man || null, TuNgay: tuNgay(), Tim: loc.tim || null }).then(function (ds) {
                DS = (ds || []).filter(function (r) { return loc.tt !== "chua" || r.TrangThai === 0 || r.TrangThai === 1; });
                chon = {}; veDs();
            }, function (e) { $("than").innerHTML = "<div class='sbxq-trong'>" + esc(e.message) + "</div>"; });
        }
        function veDs() {
            if (manHien !== "ds") return;
            var o2 = $("than");
            if (!DS.length) { o2.innerHTML = "<div class='sbdg-trong'><i class='far fa-smile' aria-hidden='true'></i><span>" + (loc.tt === "chua" ? "Không còn góp ý nào chờ xử lý. 👍" : "Không có dữ liệu") + "</span></div>"; demChon(); return; }
            o2.innerHTML = "<div class='sbdg-ds'>" + DS.map(function (r) {
                return "<div class='sbdg-the" + (chon[r.Id] ? " is-on" : "") + (r.TrangThai === 0 ? " is-moi" : "") + "' data-id='" + esc(r.Id) + "' tabindex='0' role='button' aria-label='Xem góp ý của " + esc(r.HoTen || r.UserName) + "'>" +
                    (sua ? "<label class='sbdg-the__chon' title='Chọn để xử lý hàng loạt'><input type='checkbox' data-chon='" + esc(r.Id) + "'" + (chon[r.Id] ? " checked" : "") + " aria-label='Chọn'></label>" : "") +
                    "<span class='sbdg-the__than'><span class='sbdg-the__dau'>" + theLoai(r.Loai) + (r.Sao ? saoHtml(r.Sao, true) : "") + "<b class='sbdg-the__man'>" + esc(r.TenMan) + "</b></span>" +
                    (r.NoiDung ? "<span class='sbdg-the__nd'>" + esc(r.NoiDung) + "</span>" : "<span class='sbdg-the__nd sbdg-mo'>(không ghi nội dung)</span>") +
                    "<small>" + esc(r.HoTen || r.UserName) + (r.PhongBan ? " · " + esc(r.PhongBan) : "") + " · " + esc(ngay(r.NgayTao)) + (r.SoAnh ? " · <i class='fas fa-image' aria-hidden='true'></i> " + r.SoAnh : "") +
                    (r.TraLoi ? " · <i class='fas fa-reply' aria-hidden='true'></i> đã trả lời" : "") + "</small></span>" + the(r.TrangThai) + "</div>";
            }).join("") + "</div>";
            demChon();
        }
        function veMan() {
            var o2 = $("than"), ds = (TK && TK.Man) || [];
            if (!ds.length) { o2.innerHTML = "<div class='sbdg-trong'><i class='far fa-chart-bar' aria-hidden='true'></i><span>Không có dữ liệu</span></div>"; return; }
            o2.innerHTML = "<div class='sbdg-bang-boc'><table class='table sbdg-bang'><thead><tr><th>#</th><th>Chức năng</th><th>Điểm TB</th><th class='so'>Bị chê</th><th class='so'>Báo lỗi</th><th class='so'>Góp ý</th><th class='so'>Đề xuất</th><th class='so'>Khen</th><th class='so'>Chưa xong</th><th class='so'>Lượt</th><th>Lần cuối</th></tr></thead><tbody>" +
                ds.map(function (m, i) {
                    return "<tr data-man='" + esc(m.Khoa) + "' tabindex='0' title='Xem các góp ý của chức năng này'><td>" + (i + 1) + "</td><td><b>" + esc(m.TenMan) + "</b><small>" + esc(m.Url) + "</small></td>" +
                        "<td>" + (m.SaoTB ? saoHtml(m.SaoTB, true) + " <b>" + (+m.SaoTB).toFixed(1) + "</b><small>" + m.SoChamSao + " lượt chấm</small>" : "<span class='sbdg-mo'>chưa chấm</span>") + "</td>" +
                        "<td class='so" + (m.SoChe ? " sbdg-do" : "") + "'>" + m.SoChe + "</td><td class='so'>" + m.SoLoi + "</td><td class='so'>" + m.SoGopY + "</td><td class='so'>" + m.SoDeXuat + "</td><td class='so'>" + m.SoKhen + "</td>" +
                        "<td class='so" + (m.SoChuaXong ? " sbdg-cam" : "") + "'>" + m.SoChuaXong + "</td><td class='so'>" + m.SoLuot + "</td><td>" + esc(ngay(m.LanCuoi)) + "</td></tr>";
                }).join("") + "</tbody></table></div>";
        }
        function demChon() {
            var n = Object.keys(chon).length, l = $("loat"); if (!l) return;
            l.hidden = !n || !sua; $("sochon").textContent = "Đã chọn " + n;
            if (!l.hidden) neDay(l);
        }
        function doiTab(t) {
            manHien = t;
            [].forEach.call($("tab").querySelectorAll("button"), function (b) { var on = b.getAttribute("data-tab") === t; b.classList.toggle("on", on); b.setAttribute("aria-selected", on); });
            $("loc").hidden = t !== "ds"; $("tim").hidden = t !== "ds";
            if (t === "ds") veDs(); else { chon = {}; demChon(); veMan(); }
        }
        function xuLy(ids, tt, tl) {
            return goi("xuly", { Ds: ids, TrangThai: tt === "" || tt == null ? null : +tt, NoiDung: tl || null }).then(function (k) {
                bao("success", "Đã cập nhật " + ((k && k.SoDong) || ids.length) + " góp ý" + (k && k.NguoiNhan && k.NguoiNhan.replace(/,/g, "") ? " — người gửi đã được báo." : "."));
                taiTK(); return taiDs();
            });
        }
        // chi tiết (hộp .sbcn-*): nội dung, ảnh, thiết bị, lịch sử, trả lời + đổi trạng thái
        function moChiTiet(id) {
            moHop("Góp ý chức năng", "fa-comment-dots", "sbdg-hop--ct"); hop.querySelector(".sbxq-tab").remove(); dangTai();
            goi("chitiet", { Id: id }).then(function (x) {
                if (!hop) return; var r = (x && x.DanhGia) || {}, ls = (x && x.LichSu) || [], ds = (x && x.Anh) || [];
                than("<div class='sbdg-ct'><div class='sbdg-the__dau'>" + theLoai(r.Loai) + (r.Sao ? saoHtml(r.Sao) + " <small>" + NHAN_SAO[r.Sao] + "</small>" : "") + the(r.TrangThai) + "</div>" +
                    "<div class='sbdg-man'><i class='fas fa-window-maximize' aria-hidden='true'></i><span><b>" + esc(r.TenMan) + "</b> <a href='" + esc(r.Url) + "' target='_blank' rel='noopener'>" + esc(r.Url) + " <i class='fas fa-external-link-alt' aria-hidden='true'></i></a></span></div>" +
                    "<p class='sbdg-ct__nd'>" + (r.NoiDung ? esc(r.NoiDung) : "<span class='sbdg-mo'>(không ghi nội dung)</span>") + "</p>" +
                    (ds.length ? "<div class='sbdg-anh sbdg-anh--lon'>" + ds.map(function (a) { return "<button type='button' class='sbdg-anh__the' data-xemanh='" + esc(a.Id) + "' title='Xem ảnh " + esc(a.Ten) + "'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i></button>"; }).join("") + "</div>" : "") +
                    "<p class='sbdg-ct__phu'><i class='fas fa-user' aria-hidden='true'></i>" + esc(r.HoTen || r.UserName) + " (" + esc(r.UserName) + ")" + (r.PhongBan ? " · " + esc(r.PhongBan) : "") + " · " + esc(ngay(r.NgayTao, true)) +
                    (r.ThietBi ? "<br><i class='fas fa-desktop' aria-hidden='true'></i>" + esc(r.ThietBi) : "") + "</p>" +
                    "<details class='sbcn-ls'" + (ls.length > 1 ? " open" : "") + "><summary class='sbcn-muc__tieude'><i class='fas fa-history' aria-hidden='true'></i>Lịch sử xử lý (" + ls.length + ")</summary><ul class='sbcn-ls__ds'>" +
                    ls.map(function (l) { return "<li><a href='javascript:void(0)' tabindex='-1'><b>" + esc(l.HoTen || l.Nguoi) + " · " + (l.TrangThaiCu == null ? "gửi góp ý" : (TT[l.TrangThaiCu] || TT[0])[0] + " → " + (TT[l.TrangThaiMoi] || TT[0])[0]) + "</b><small>" + esc(ngay(l.Ngay, true)) + (l.NoiDung && l.TrangThaiCu != null ? " — " + esc(l.NoiDung) : "") + "</small></a></li>"; }).join("") + "</ul></details>" +
                    (sua ? "<textarea class='form-control sbdg-nd' data-dg='tl' rows='3' maxlength='2000' placeholder='Trả lời người gửi (họ nhận thông báo ở chuông)'>" + "</textarea>" : "") + "</div>");
                [].forEach.call(hop.querySelectorAll("[data-xemanh]"), function (b) {
                    goi("anh", { Id: b.getAttribute("data-xemanh") }).then(function (a) {
                        var bl = new Blob([Uint8Array.from(atob(a.B64), function (c) { return c.charCodeAt(0); })], { type: a.KieuTep }), u = URL.createObjectURL(bl);
                        b.innerHTML = "<img src='" + u + "' alt='" + esc(a.Ten) + "'>"; b._tep = new File([bl], a.Ten || "Anh.jpg", { type: a.KieuTep }); b._url = u;
                    }, function () { b.innerHTML = "<i class='fas fa-exclamation-triangle' aria-hidden='true'></i>"; });
                    b.addEventListener("click", function () {
                        if (!b._url) return;
                        var tat = [].filter.call(hop.querySelectorAll("[data-xemanh]"), function (x) { return x._url; });
                        if (w.sbXemTepDs) { try { w.sbXemTepDs(tat.map(function (x) { return { Url: x._url, Ten: x._tep.name, MoRong: "." + ((x._tep.type.split("/")[1] || "jpg").replace("jpeg", "jpg")) }; }), tat.indexOf(b), { nguon: "Góp ý chức năng" }); return; } catch (e) { } }
                        w.open(b._url, "_blank", "noopener");
                    });
                });
                if (!sua) { chan("<button type='button' class='btn btn-light border' data-dong>Đóng</button>"); return; }
                chan("<button type='button' class='btn btn-light border' data-ct='1'><i class='fas fa-tools' aria-hidden='true'></i>Đang xử lý</button>" +
                    "<button type='button' class='btn btn-light border' data-ct='3'><i class='fas fa-ban' aria-hidden='true'></i>Không xử lý</button>" +
                    "<button type='button' class='btn btn-light border' data-ct=''><i class='fas fa-reply' aria-hidden='true'></i>Chỉ trả lời</button>" +
                    "<button type='button' class='btn btn-primary' data-ct='2'><i class='fas fa-check' aria-hidden='true'></i>Đã xong</button>");
                hop.querySelector(".sbcn-chan").onclick = function (e) {
                    var b = e.target.closest("[data-ct]"); if (!b) return;
                    var tt = b.getAttribute("data-ct"), tl = (hop.querySelector("[data-dg='tl']").value || "").trim();
                    if ((tt === "" || tt === "3") && !tl) { bao("warning", tt === "3" ? "Nhập lý do «Không xử lý» để người gửi biết." : "Nhập câu trả lời."); hop.querySelector("[data-dg='tl']").focus(); return; }
                    [].forEach.call(hop.querySelectorAll("[data-ct]"), function (x) { x.disabled = true; });
                    xuLy([r.Id], tt, tl).then(function () { dongHop(); }, function (er) { bao("error", er.message); if (hop) [].forEach.call(hop.querySelectorAll("[data-ct]"), function (x) { x.disabled = false; }); });
                };
            }, function (e) { if (hop) { than("<div class='sbxq-trong'>" + esc(e.message) + "</div>"); chan("<button type='button' class='btn btn-light border' data-dong>Đóng</button>"); } });
        }
        // sự kiện
        var hen = 0;
        goc.addEventListener("input", function (e) { if (e.target === $("tim")) { clearTimeout(hen); hen = setTimeout(function () { loc.tim = $("tim").value.trim(); taiDs(); }, 350); } });
        goc.addEventListener("change", function (e) {
            var t = e.target;
            if (t === $("ky")) { loc.ky = t.value; taiTK(); taiDs(); }
            else if (t === $("loai")) { loc.loai = t.value; taiDs(); }
            else if (t === $("sao")) { loc.sao = t.value; taiDs(); }
            else if (t === $("man")) { loc.man = t.value; taiDs(); }
            else if (t.hasAttribute("data-chon")) { var id = t.getAttribute("data-chon"); if (t.checked) chon[id] = 1; else delete chon[id]; t.closest(".sbdg-the").classList.toggle("is-on", t.checked); demChon(); }
        });
        goc.addEventListener("click", function (e) {
            var b;
            if ((b = e.target.closest("[data-tab]"))) return doiTab(b.getAttribute("data-tab"));
            if ((b = e.target.closest("[data-tt]"))) { loc.tt = b.getAttribute("data-tt"); [].forEach.call($("loc").querySelectorAll("[data-tt]"), function (x) { var on = x === b; x.classList.toggle("on", on); x.setAttribute("aria-pressed", on); }); return taiDs(); }
            if ((b = e.target.closest("[data-so]"))) {
                var v = b.getAttribute("data-so"); doiTab("ds");
                if (v === "LOI") { loc.loai = "LOI"; $("loai").value = "LOI"; loc.tt = "chua"; } else { loc.tt = v; loc.loai = ""; $("loai").value = ""; }
                [].forEach.call($("loc").querySelectorAll("[data-tt]"), function (x) { var on = x.getAttribute("data-tt") === loc.tt; x.classList.toggle("on", on); x.setAttribute("aria-pressed", on); });
                return taiDs();
            }
            if ((b = e.target.closest("tr[data-man]"))) { loc.man = b.getAttribute("data-man"); $("man").value = loc.man; loc.tt = ""; [].forEach.call($("loc").querySelectorAll("[data-tt]"), function (x) { var on = x.getAttribute("data-tt") === ""; x.classList.toggle("on", on); x.setAttribute("aria-pressed", on); }); doiTab("ds"); return taiDs(); }
            if ((b = e.target.closest("[data-loat]"))) {
                var k = b.getAttribute("data-loat"); if (k === "bo") { chon = {}; return veDs(); }
                var tl = ($("tl-loat").value || "").trim();
                if (k === "3" && !tl) { bao("warning", "Nhập lý do «Không xử lý» (trả lời chung)."); return $("tl-loat").focus(); }
                [].forEach.call($("loat").querySelectorAll("button"), function (x) { x.disabled = true; });
                return xuLy(Object.keys(chon), k, tl).then(function () { $("tl-loat").value = ""; }, function (er) { bao("error", er.message); }).then(function () { [].forEach.call($("loat").querySelectorAll("button"), function (x) { x.disabled = false; }); });
            }
            if (e.target.closest(".sbdg-the__chon")) return;
            if ((b = e.target.closest(".sbdg-the[data-id]"))) moChiTiet(b.getAttribute("data-id"));
        });
        goc.addEventListener("keydown", function (e) {
            if (e.key !== "Enter" && e.key !== " ") return;
            var b = e.target.closest(".sbdg-the[data-id], tr[data-man]"); if (!b || e.target !== b) return; e.preventDefault(); b.click();
        });
        taiTK(); taiDs().then(function () { var h = (location.hash || "").replace("#", ""); if (/^[0-9a-f-]{36}$/i.test(h)) moChiTiet(h); });
        w.addEventListener("hashchange", function () { var h = (location.hash || "").replace("#", ""); if (/^[0-9a-f-]{36}$/i.test(h)) moChiTiet(h); });
        if (w.jQuery) w.jQuery(d).on("sb:tbnhanh", function () { setTimeout(function () { taiTK(); if (!Object.keys(chon).length && !hop) taiDs(); }, 900); });
    }

    /* ---------- Quyền quản lý (nhớ theo phiên) · chuông · Ctrl+K · menu tài khoản · footer ---------- */
    function luuQuyen() { try { sessionStorage.setItem("sbdg_q", JSON.stringify({ u: (localStorage.getItem("sbNguoiDungCuoi") || "").toLowerCase(), q: QUYEN, m: SO_MOI })); } catch (e) { } capNhatMenu(); }
    function docQuyen() {
        try { var x = JSON.parse(sessionStorage.getItem("sbdg_q") || "null"); if (x && x.u === (localStorage.getItem("sbNguoiDungCuoi") || "").toLowerCase()) { QUYEN = +x.q; SO_MOI = +x.m || 0; return true; } } catch (e) { }
        return false;
    }
    function taiQuyen() { return goi("mo", { Url: location.pathname }).then(function (x) { QUYEN = +(x && x.Quyen) || 0; SO_MOI = +(x && x.SoMoi_QuanLy) || 0; luuQuyen(); }, function () { }); }
    function moQuanLy() { location.href = "/CauHinhHeThong/DanhGiaChucNang"; }
    function nguonChuong(ds) {
        if (QUYEN & 1) ds.push({ nhom: "Hệ thống", ten: "Góp ý chức năng", so: SO_MOI || null, icon: "fa-inbox", tone: SO_MOI ? "warning" : "primary", chay: moQuanLy });
        return ds;   // người dùng thường: lối vào ở footer / menu tài khoản / Ctrl+K — chuông chỉ cho việc cần xử lý

    }
    function lenh(ds) {
        ds.push({ loai: "lenh", ten: "Đánh giá / Góp ý màn này", phu: "gửi admin · khen, góp ý, báo lỗi, đề xuất", icon: "fa-star-half-alt", chay: function () { mo(); } });
        ds.push({ loai: "lenh", ten: "Góp ý của tôi", icon: "fa-comment-dots", chay: function () { mo("cuatoi"); } });
        if (QUYEN & 1) ds.push({ loai: "lenh", ten: "Quản lý góp ý chức năng", phu: SO_MOI ? SO_MOI + " góp ý mới" : "Quản trị hệ thống", icon: "fa-inbox", href: "/CauHinhHeThong/DanhGiaChucNang" });
        return ds;
    }
    function capNhatMenu() {
        var mn = d.querySelector("nav.main-header .sb-user-menu"); if (!mn) return;
        var a = mn.querySelector("[data-sbdg]");
        if (!a) {
            a = d.createElement("a"); a.className = "dropdown-item sb-dropdown-item"; a.href = "javascript:void(0)"; a.setAttribute("data-sbdg", "1");
            a.addEventListener("click", function (e) { e.preventDefault(); mo(); });
            var xq = mn.querySelector("[data-sbxq]"), hd = mn.querySelector("a[href*='HuongDan']");
            if (xq && xq.nextSibling) mn.insertBefore(a, xq.nextSibling); else if (hd) mn.insertBefore(a, hd); else mn.appendChild(a);
        }
        a.innerHTML = "<i class='fad fa-star-half-alt mr-2'></i> Đánh giá / Góp ý" + (QUYEN & 1 && SO_MOI ? " <b class='sbcn-cham' title='Góp ý mới chờ xử lý'>" + SO_MOI + "</b>" : "");
        var b = mn.querySelector("[data-sbdg-ql]");
        if (QUYEN & 1) {
            if (!b) { b = d.createElement("a"); b.className = "dropdown-item sb-dropdown-item"; b.href = "/CauHinhHeThong/DanhGiaChucNang"; b.setAttribute("data-sbdg-ql", "1"); mn.insertBefore(b, a.nextSibling); }
            b.innerHTML = "<i class='fad fa-inbox mr-2'></i> Quản lý góp ý" + (SO_MOI ? " <b class='sbcn-cham'>" + SO_MOI + "</b>" : "");
        } else if (b) b.remove();
    }
    function ganFooter() {
        if (d.getElementById("sbDanhGiaBtn")) return true;
        var help = d.getElementById("sbHelpBtn"); if (!help || !help.parentNode) return false;
        var cd = d.getElementById("sbChiDanBtn"), sau = cd && cd.parentNode === help.parentNode ? cd : help;
        var b = d.createElement("button"); b.type = "button"; b.id = "sbDanhGiaBtn"; b.className = "sbf-btn sbf-danhgia";
        b.title = "Đánh giá / Góp ý màn này — gửi admin"; b.setAttribute("aria-label", "Đánh giá / Góp ý màn này");
        b.innerHTML = "<i class='fas fa-star-half-alt' aria-hidden='true'></i>";
        b.addEventListener("click", function (e) { e.stopPropagation(); mo(); });
        help.parentNode.insertBefore(b, sau.nextSibling);
        return true;
    }
    function theoHash() { if ((location.hash || "").toLowerCase() === "#gop-y-cua-toi") mo("cuatoi"); }
    function batDau() {
        if (NHUNG || /^\/Account\//i.test(location.pathname)) return;
        if (!docQuyen()) taiQuyen(); else capNhatMenu();
        var n = 0; (function thu() { if (!ganFooter() && ++n < 10) setTimeout(thu, 600); })();
        if (w.jQuery) w.jQuery(d).on("sb:tbnhanh", function () { if (QUYEN & 1) setTimeout(taiQuyen, 800); });
        setTimeout(theoHash, 300); w.addEventListener("hashchange", theoHash);
    }
    w.SBDanhGia = { mo: mo, manQuanLy: manQuanLy, nguonChuong: nguonChuong, lenh: lenh };
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", batDau); else batDau();
})(window, document);
