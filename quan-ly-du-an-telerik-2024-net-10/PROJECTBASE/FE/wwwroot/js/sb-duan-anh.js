/* =====================================================================================
   13/12/2026 — ẢNH ĐẠI DIỆN (AVATAR) DỰ ÁN — dùng chung mọi màn có dự án (cạnh tên + mã QR).
   Chủ dự án: «Các dự án ngoài có mã QR code, còn cho phép người dùng cập nhật lại thêm Avatar đại diện».

   Màn nào cũng chỉ in ô chờ:
       SBDuAnAnh.html(duAnId, maDuAn[, { kieu: "phu" 25px | "nho" 31px | (mặc định 41px) | "lon" 96px, sua: true, ten: "Tên dự án" }])
       → <button|span class="sbav-da …" data-sbav-da="…" data-sbav-ma="…">AB</button>
   - Chưa có ảnh: chữ viết tắt mã dự án trên nền màu theme (--primary-color, đậm/nhạt theo mã để phân biệt).
   - Một bộ theo dõi cho cả trang: ô chờ xuất hiện → gom Id, hỏi «/QuanLyDuAn/AnhApi/ds» MỘT lần (gửi phiên đã nhớ → máy chủ chỉ trả ảnh đổi).
   - sua:true (nút): bấm = cửa sổ ảnh đại diện: xem lớn · Chọn ảnh / Chụp ảnh / dán Ctrl+V / kéo thả → cắt vuông (kéo + phóng to)
     → nén 256px trên trình duyệt → Lưu; Gỡ ảnh; Lịch sử + Phục hồi theo lần.
     Quyền: máy chủ xét Cập nhật màn Quản lý dự án hoặc người chủ trì; không có quyền thì chỉ xem.
   - Razor: <span data-sbav-cho="@Model.Id" data-ma="@Model.MaDuAn" data-ten="@Model.TenDuAn" data-kieu="lon" data-sua="1"></span>
   - Gọi tay: SBDuAnAnh.mo(duAnId, { ma, ten }) · SBDuAnAnh.quet() · sự kiện document «sb:duanAnh» {Id, Anh}.
   ===================================================================================== */
(function () {
    "use strict";
    if (window.SBDuAnAnh) return;
    var API = "/QuanLyDuAn/AnhApi/";
    var KHO = "sbav:";            // sessionStorage: sbav:<id thường> = {p, a}
    var _nho = {};                // id thường → { p: phiên, a: dataUrl | "" }
    var _cho = {};                // id đang hỏi
    var _hen = 0;

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function k(id) { return String(id || "").toLowerCase(); }
    function api(lenh, d) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json", data: JSON.stringify(d || {}), dataType: "json", timeout: 30000 })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject(r && r.Message || "Không gọi được máy chủ."); },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết." : "Mất kết nối máy chủ."); });
    }
    function bao(msg, loai) { try { if (window.Toast) return Toast.fire({ icon: loai || "success", title: msg }); } catch (e) { } if (loai === "error") alert(msg); }

    /* ---------- chữ viết tắt + màu ---------- */
    function vietTat(ma, ten) {
        var t = String(ma || "").split(/[^0-9A-Za-zÀ-ỹ]+/).filter(function (x) { return x && !/^\d+$/.test(x); });
        if (!t.length) t = String(ten || "").split(/\s+/).filter(function (x) { return x && !/^\d+$/.test(x); });
        if (!t.length) return (String(ma || ten || "DA").replace(/\W/g, "").slice(0, 2) || "DA").toUpperCase();
        var s = t.length === 1 ? t[0].slice(0, 2) : t[0].charAt(0) + t[t.length - 1].charAt(0);
        return s.toUpperCase();
    }
    function bam(s) { var h = 0; s = String(s || ""); for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) | 0; return Math.abs(h); }
    function mauNen(ma) {
        // nền theo màu chính của theme, đậm/nhạt khác nhau theo mã để các dự án cạnh nhau dễ phân biệt
        var buoc = [0, 18, 32, -14, 45][bam(ma) % 5];
        return buoc >= 0 ? "color-mix(in srgb, var(--primary-color, #3166b3) " + (100 - buoc) + "%, #0b1220)" : "color-mix(in srgb, var(--primary-color, #3166b3) " + (100 + buoc) + "%, #ffffff)";
    }

    function html(id, ma, o) {
        if (!id) return "";
        o = o || {};
        var kieu = o.kieu === "nho" ? " nho" : o.kieu === "lon" ? " lon" : o.kieu === "phu" ? " phu" : "", ten = o.ten || "";
        var tag = o.sua ? "button" : "span";
        var nhan = "Ảnh đại diện dự án " + (ma || ten || "") + (o.sua ? " — bấm để xem / đổi ảnh" : "");
        return "<" + tag + (o.sua ? " type='button'" : "") + " class='sbav-da" + kieu + (o.sua ? " sua" : "") + "' data-sbav-da='" + esc(id) + "' data-sbav-ma='" + esc(ma || "") + "' data-sbav-ten='" + esc(ten) +
            "' title='" + esc(nhan) + "' aria-label='" + esc(nhan) + "' style='--sbav-nen:" + esc(mauNen(ma || ten || id)) + "'><span class='sbav-chu' aria-hidden='true'>" + esc(vietTat(ma, ten)) + "</span>" +
            (o.sua ? "<i class='fas fa-camera sbav-cam' aria-hidden='true'></i>" : "") + "</" + tag + ">";
    }

    /* ---------- CSS (chỉ biến theme; số đo chuẩn 41 / 31 / 96) ---------- */
    function css() {
        if (document.getElementById("sbav-css")) return;
        var t = document.createElement("style"); t.id = "sbav-css";
        t.textContent =
            ".sbav-da{position:relative;display:inline-flex;align-items:center;justify-content:center;flex:0 0 auto;box-sizing:border-box;width:var(--sb-nut,41px);height:var(--sb-nut,41px);min-width:var(--sb-nut,41px);padding:0;margin:0;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--sbav-nen,var(--primary-color,#3166b3)) center/cover no-repeat;color:#fff;font-weight:700;font-size:14px;line-height:1;letter-spacing:.3px;vertical-align:middle;overflow:hidden;user-select:none;text-shadow:0 1px 1px rgba(0,0,0,.25)}" +
            ".sbav-da.co-anh{background-color:var(--bg-card,#fff)}.sbav-da.co-anh .sbav-chu{visibility:hidden}" +
            ".sbav-da.nho{width:var(--sb-icon-lon,31px);height:var(--sb-icon-lon,31px);min-width:var(--sb-icon-lon,31px);font-size:11px;border-radius:7px}" +
            ".sbav-da.phu{width:var(--sb-icon,25px);height:var(--sb-icon,25px);min-width:var(--sb-icon,25px);font-size:9px;border-radius:6px;margin-right:5px;vertical-align:-7px}" +
            ".sbav-da.lon{width:96px;height:96px;min-width:96px;font-size:30px;border-radius:var(--sb-bo-khung,10px)}" +
            "button.sbav-da.sua{cursor:pointer}button.sbav-da.sua:hover,button.sbav-da.sua:focus-visible{outline:none;border-color:var(--primary-color,#3166b3);box-shadow:0 0 0 3px color-mix(in srgb,var(--primary-color,#3166b3) 18%,transparent)}" +
            ".sbav-cam{position:absolute;right:2px;bottom:2px;font-size:10px;width:16px;height:16px;line-height:16px;border-radius:50%;background:var(--bg-card,#fff);color:var(--primary-color,#3166b3);box-shadow:0 0 0 1px var(--border-color,#e2e7ee);opacity:0;transition:opacity .15s;text-shadow:none}" +
            ".sbav-da.lon .sbav-cam{font-size:13px;width:24px;height:24px;line-height:24px;right:4px;bottom:4px;opacity:.9}" +
            "button.sbav-da.sua:hover .sbav-cam,button.sbav-da.sua:focus-visible .sbav-cam{opacity:1}" +
            "@media (hover:none){.sbav-da.sua .sbav-cam{opacity:.9}}" +
            /* cửa sổ */
            ".sbav-nen{position:fixed;inset:0;z-index:20050;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".sbav-hop{background:var(--bg-card,#fff);color:var(--text-main,var(--text-color,#0f172a));border-radius:var(--sb-bo-khung,10px);box-shadow:0 18px 48px rgba(15,23,42,.28);width:min(460px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;overflow:hidden;animation:sbavHien .15s ease-out}" +
            "@keyframes sbavHien{from{opacity:0;transform:translateY(6px)}to{opacity:1;transform:none}}" +
            ".sbav-dau{display:flex;align-items:center;gap:10px;min-height:var(--sb-cao-thanh,62px);padding:0 8px 0 16px;border-bottom:1px solid var(--border-color,#e2e7ee)}" +
            ".sbav-dau h3{flex:1;min-width:0;margin:0;font-size:16px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".sbav-dau small{display:block;font-weight:400;font-size:12px;color:var(--text-muted,#64748b);overflow:hidden;text-overflow:ellipsis}" +
            ".sbav-x{width:var(--sb-nut,41px);height:var(--sb-nut,41px);border:0;background:transparent;border-radius:var(--sb-bo-o,8px);color:var(--text-muted,#64748b);font-size:18px;cursor:pointer}.sbav-x:hover{background:color-mix(in srgb,var(--primary-color,#3166b3) 10%,transparent);color:var(--text-main,#0f172a)}" +
            ".sbav-hop [hidden]{display:none!important}" +
            ".sbav-than{padding:16px;overflow:auto;display:flex;flex-direction:column;gap:14px}" +
            ".sbav-xem{display:flex;align-items:center;gap:16px}.sbav-xem .sbav-da.lon{width:120px;height:120px;min-width:120px;font-size:38px}" +
            ".sbav-xem p{margin:0;font-size:13px;color:var(--text-muted,#64748b)}" +
            ".sbav-nut{display:flex;flex-wrap:wrap;gap:8px}" +
            ".sbav-nut button,.sbav-nut label{display:inline-flex;align-items:center;justify-content:center;gap:6px;min-height:var(--sb-nut,41px);min-width:max-content;padding:0 14px;margin:0;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--primary-color,#3166b3);font-size:14px;font-weight:500;cursor:pointer}" +
            ".sbav-nut button:hover,.sbav-nut label:hover{border-color:var(--primary-color,#3166b3)}.sbav-nut .chinh{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:#fff}" +
            ".sbav-nut .nguy{color:var(--danger-color,#dc2626)}.sbav-nut button[disabled]{opacity:.55;cursor:default}" +
            ".sbav-nut input[type=file]{position:absolute;width:1px;height:1px;opacity:0;pointer-events:none}" +
            ".sbav-goiy{font-size:12px;color:var(--text-muted,#64748b);margin:0}" +
            ".sbav-cat{display:flex;flex-direction:column;align-items:center;gap:10px}" +
            ".sbav-khung{position:relative;width:min(280px,72vw);height:min(280px,72vw);border-radius:var(--sb-bo-khung,10px);overflow:hidden;background:repeating-conic-gradient(var(--border-color,#e2e7ee) 0 25%,transparent 0 50%) 0 0/16px 16px;touch-action:none;cursor:grab;box-shadow:inset 0 0 0 2px var(--primary-color,#3166b3)}" +
            ".sbav-khung canvas{width:100%;height:100%;display:block}.sbav-khung.keo{cursor:grabbing}" +
            ".sbav-zoom{display:flex;align-items:center;gap:8px;width:min(280px,72vw)}.sbav-zoom input{flex:1;accent-color:var(--primary-color,#3166b3);min-height:var(--sb-nut,41px)}" +
            ".sbav-zoom i{color:var(--text-muted,#64748b)}" +
            ".sbav-ls h4{margin:0 0 6px;font-size:13px;font-weight:600}.sbav-ls ul{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:6px;max-height:240px;overflow:auto}" +
            ".sbav-ls li{display:flex;align-items:center;gap:10px;padding:6px 8px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px)}" +
            ".sbav-ls li img,.sbav-ls li .trong{width:var(--sb-icon-lon,31px);height:var(--sb-icon-lon,31px);border-radius:6px;object-fit:cover;flex:0 0 auto;background:var(--border-color,#e2e7ee)}" +
            ".sbav-ls li .tt{flex:1;min-width:0;font-size:12px;line-height:1.35}.sbav-ls li .tt b{font-weight:600;color:var(--text-main,#0f172a)}.sbav-ls li .tt span{color:var(--text-muted,#64748b)}" +
            ".sbav-ls li button{min-height:var(--sb-nut,41px);min-width:max-content;padding:0 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--primary-color,#3166b3);font-size:13px;cursor:pointer}" +
            ".sbav-rong{font-size:12px;color:var(--text-muted,#64748b);text-align:center;padding:12px}" +
            ".sbav-hop.tha{box-shadow:0 0 0 3px var(--primary-color,#3166b3),0 18px 48px rgba(15,23,42,.28)}" +
            "@media (max-width:767.98px){.sbav-nen{padding:0;align-items:stretch}.sbav-hop{width:100%;max-height:none;height:100%;border-radius:0}" +
            ".sbav-nut{display:grid;grid-template-columns:1fr 1fr}.sbav-nut>*{width:100%}.sbav-xem .sbav-da.lon{width:96px;height:96px;min-width:96px}}";
        document.head.appendChild(t);
    }

    /* ---------- nạp ảnh theo lô ---------- */
    function docKho(id) {
        if (_nho[id]) return _nho[id];
        try { var s = sessionStorage.getItem(KHO + id); if (s) return (_nho[id] = JSON.parse(s)); } catch (e) { }
        return null;
    }
    function ghiKho(id, p, a) {
        _nho[id] = { p: p, a: a || "" };
        try { if (a) sessionStorage.setItem(KHO + id, JSON.stringify(_nho[id])); else sessionStorage.removeItem(KHO + id); } catch (e) { }
    }
    function ve(el, a) {
        if (a) { el.style.backgroundImage = "url(\"" + a.replace(/"/g, "") + "\")"; el.classList.add("co-anh"); }
        else { el.style.backgroundImage = ""; el.classList.remove("co-anh"); }
    }
    function veTatCa(id, a) {
        Array.prototype.forEach.call(document.querySelectorAll(".sbav-da[data-sbav-da]"), function (el) { if (k(el.getAttribute("data-sbav-da")) === id) ve(el, a); });
    }
    function quet() {
        _hen = 0;
        // ô chờ in từ Razor: <span data-sbav-cho="@Model.Id" data-ma="…" data-ten="…" data-kieu="lon" data-sua="1"></span> → thay bằng ô ảnh
        Array.prototype.forEach.call(document.querySelectorAll("[data-sbav-cho]"), function (c) {
            var id = c.getAttribute("data-sbav-cho");
            if (!id || /^0{8}-/.test(id)) { c.remove(); return; }
            var t = document.createElement("div");
            t.innerHTML = html(id, c.getAttribute("data-ma") || "", { kieu: c.getAttribute("data-kieu") || "", sua: c.getAttribute("data-sua") === "1", ten: c.getAttribute("data-ten") || "" });
            var el = t.firstChild; if (c.className) el.className += " " + c.className;
            c.parentNode.replaceChild(el, c);
        });
        var ds = document.querySelectorAll(".sbav-da[data-sbav-da]:not([data-sbav-ok])"); if (!ds.length) return;
        css();
        var can = [], biet = {};
        Array.prototype.forEach.call(ds, function (el) {
            el.setAttribute("data-sbav-ok", "1");
            var id = k(el.getAttribute("data-sbav-da")); if (!id) return;
            var c = docKho(id);
            if (c && c.a) ve(el, c.a);
            if (c && c.daHoi) return;            // trang này đã hỏi máy chủ id này
            if (!_cho[id] && can.indexOf(id) < 0) { can.push(id); if (c) biet[id] = c.p; }
        });
        if (!can.length) return;
        can.forEach(function (i) { _cho[i] = 1; });
        for (var i = 0; i < can.length; i += 200) (function (lo) {
            var b = {}; lo.forEach(function (x) { if (x in biet) b[x] = biet[x]; });
            api("ds", { Ids: lo, Biet: b }).then(function (r) {
                var co = {};
                (r || []).forEach(function (x) {
                    var id = k(x.Id); co[id] = 1;
                    var c = docKho(id);
                    var a = x.Anh != null ? x.Anh : (c && c.p === x.Phien ? c.a : "");
                    ghiKho(id, x.Phien, a); veTatCa(id, a);
                });
                lo.forEach(function (id) { if (!co[id]) { ghiKho(id, 0, ""); veTatCa(id, ""); } _nho[id].daHoi = 1; delete _cho[id]; });
            }, function () { lo.forEach(function (id) { delete _cho[id]; }); });
        })(can.slice(i, i + 200));
    }
    function hen() { if (!_hen) _hen = setTimeout(quet, 150); }

    /* ---------- cửa sổ xem / đổi ảnh ---------- */
    var _mo = null;
    function dong() {
        if (!_mo) return;
        document.removeEventListener("keydown", _mo.phim, true);
        document.removeEventListener("paste", _mo.dan, true);
        _mo.nen.remove();
        try { if (_mo.truoc && _mo.truoc.focus) _mo.truoc.focus(); } catch (e) { }
        _mo = null;
    }
    function mo(id, o) {
        if (!id) return;
        o = o || {}; css(); dong();
        var key = k(id), ma = o.ma || "", ten = o.ten || "";
        var nen = document.createElement("div"); nen.className = "sbav-nen";
        nen.innerHTML =
            "<div class='sbav-hop' role='dialog' aria-modal='true' aria-labelledby='sbav-tieude'>" +
            "<div class='sbav-dau'><h3 id='sbav-tieude'>Ảnh đại diện dự án<small>" + esc([ma, ten].filter(Boolean).join(" · ")) + "</small></h3>" +
            "<button type='button' class='sbav-x' data-dong aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times'></i></button></div>" +
            "<div class='sbav-than'>" +
            "<div class='sbav-xem'>" + html(id, ma, { kieu: "lon", ten: ten }) + "<p class='sbav-tt'>Đang kiểm tra quyền…</p></div>" +
            "<div class='sbav-cat' hidden><div class='sbav-khung' title='Kéo để chọn vùng, lăn chuột / kéo thanh để phóng to'><canvas width='560' height='560'></canvas></div>" +
            "<div class='sbav-zoom'><i class='fas fa-search-minus' aria-hidden='true'></i><input type='range' min='1' max='4' step='0.01' value='1' aria-label='Phóng to'><i class='fas fa-search-plus' aria-hidden='true'></i></div></div>" +
            "<div class='sbav-nut sbav-nut-sua' hidden>" +
            "<label><i class='fas fa-image'></i> Chọn ảnh<input type='file' accept='image/*,.heic,.heif' class='sbav-tep'></label>" +
            "<label><i class='fas fa-camera'></i> Chụp ảnh<input type='file' accept='image/*' capture='environment' class='sbav-tep'></label>" +
            "<button type='button' class='nguy sbav-go'><i class='fas fa-trash-alt'></i> Gỡ ảnh</button>" +
            "<button type='button' class='sbav-xls'><i class='fas fa-history'></i> Lịch sử</button></div>" +
            "<div class='sbav-nut sbav-nut-cat' hidden><button type='button' class='chinh sbav-luu'><i class='fas fa-check'></i> Lưu ảnh</button><button type='button' class='sbav-huy'>Huỷ</button></div>" +
            "<p class='sbav-goiy sbav-goiy-sua' hidden>Có thể dán ảnh (Ctrl+V) hoặc kéo thả ảnh vào cửa sổ. Ảnh được cắt vuông và nén nhỏ trên máy trước khi gửi.</p>" +
            "<div class='sbav-ls' hidden><h4>Lịch sử ảnh đại diện</h4><ul></ul></div>" +
            "</div></div>";
        document.body.appendChild(nen);
        var $n = $(nen), hop = nen.querySelector(".sbav-hop");
        _mo = { nen: nen, truoc: document.activeElement, id: key };
        quet();   // vẽ ảnh lớn từ bộ nhớ đệm

        var coQuyen = false, anh = null, cat = { s: 1, x: 0, y: 0 }, cv = nen.querySelector("canvas"), g = cv.getContext("2d");
        function tt(s) { $n.find(".sbav-tt").html(s); }
        function cheDo(c) {   // "xem" | "cat"
            $n.find(".sbav-cat,.sbav-nut-cat").prop("hidden", c !== "cat");
            $n.find(".sbav-nut-sua,.sbav-goiy-sua").prop("hidden", c === "cat" || !coQuyen);
            $n.find(".sbav-xem").prop("hidden", c === "cat");
        }
        function coAnh() { var c = docKho(key); return !!(c && c.a); }
        function capNhatGo() { $n.find(".sbav-go").prop("hidden", !coAnh()); }

        api("quyen", { DuAnId: id }).then(function () {
            coQuyen = true; cheDo("xem"); capNhatGo();
            tt(coAnh() ? "Bấm «Chọn ảnh» để thay ảnh khác, hoặc «Gỡ ảnh» để quay về chữ viết tắt." : "Dự án chưa có ảnh — đang hiện chữ viết tắt mã dự án. Bấm «Chọn ảnh» / «Chụp ảnh» để thêm.");
        }, function () {
            coQuyen = false; cheDo("xem");
            tt("Chỉ xem. Người có quyền <b>Cập nhật</b> dự án hoặc <b>người chủ trì</b> mới đổi được ảnh.");
        });

        /* --- chọn / dán / kéo thả ảnh --- */
        function napTep(f) {
            if (!f || !coQuyen) return;
            var laHeic = /heic|heif/i.test(f.type) || /\.(heic|heif)$/i.test(f.name || "");
            if (!laHeic && !/^image\//.test(f.type)) return bao("Chỉ nhận tệp ảnh.", "warning");
            if (f.size > 25 * 1024 * 1024) return bao("Ảnh lớn hơn 25 MB.", "warning");
            var docAnh = function (blob) {
                var url = URL.createObjectURL(blob), im = new Image();
                im.onload = function () { anh = im; cat = { s: 1, x: 0, y: 0 }; $n.find(".sbav-zoom input").val(1); cheDo("cat"); veCat(); };
                im.onerror = function () { URL.revokeObjectURL(url); bao("Không đọc được ảnh này.", "error"); };
                im.src = url;
            };
            if (!laHeic) return docAnh(f);
            var chay = function () { window.heic2any({ blob: f, toType: "image/jpeg", quality: .9 }).then(function (b) { docAnh(Array.isArray(b) ? b[0] : b); }, function () { bao("Không đọc được ảnh HEIC.", "error"); }); };
            if (window.heic2any) chay(); else $.ajax({ url: "/lib/heic2any/heic2any.min.js", dataType: "script", cache: true }).then(chay, function () { bao("Không nạp được bộ đọc ảnh HEIC.", "error"); });
        }
        $n.on("change", ".sbav-tep", function () { napTep(this.files && this.files[0]); this.value = ""; });
        _mo.dan = function (e) {
            var it = e.clipboardData && e.clipboardData.items; if (!it) return;
            for (var i = 0; i < it.length; i++) if (it[i].kind === "file" && /^image\//.test(it[i].type)) { e.preventDefault(); e.stopPropagation(); napTep(it[i].getAsFile()); return; }
        };
        document.addEventListener("paste", _mo.dan, true);
        hop.addEventListener("dragover", function (e) { if (!coQuyen) return; e.preventDefault(); e.stopPropagation(); hop.classList.add("tha"); });
        hop.addEventListener("dragleave", function () { hop.classList.remove("tha"); });
        hop.addEventListener("drop", function (e) { if (!coQuyen) return; e.preventDefault(); e.stopPropagation(); hop.classList.remove("tha"); napTep(e.dataTransfer && e.dataTransfer.files && e.dataTransfer.files[0]); });

        /* --- cắt vuông: kéo để dời, thanh / lăn chuột / chụm hai ngón để phóng to --- */
        function gioiHan() {
            var W = cv.width, co = Math.max(W / anh.naturalWidth, W / anh.naturalHeight) * cat.s;
            var w = anh.naturalWidth * co, h = anh.naturalHeight * co;
            cat.x = Math.min(0, Math.max(W - w, cat.x)); cat.y = Math.min(0, Math.max(W - h, cat.y));
            return { co: co, w: w, h: h };
        }
        function veCat() {
            if (!anh) return;
            if (!cat.daDat) { var W = cv.width, c0 = Math.max(W / anh.naturalWidth, W / anh.naturalHeight); cat.x = (W - anh.naturalWidth * c0) / 2; cat.y = (W - anh.naturalHeight * c0) / 2; cat.daDat = 1; }
            var z = gioiHan();
            g.clearRect(0, 0, cv.width, cv.height);
            g.drawImage(anh, cat.x, cat.y, z.w, z.h);
        }
        function phong(sMoi, cx, cy) {   // phóng quanh điểm (cx, cy) theo toạ độ canvas
            sMoi = Math.max(1, Math.min(4, sMoi));
            var W = cv.width, c0 = Math.max(W / anh.naturalWidth, W / anh.naturalHeight);
            var cu = c0 * cat.s, moi = c0 * sMoi;
            cx = cx == null ? W / 2 : cx; cy = cy == null ? W / 2 : cy;
            cat.x = cx - (cx - cat.x) * moi / cu; cat.y = cy - (cy - cat.y) * moi / cu; cat.s = sMoi;
            $n.find(".sbav-zoom input").val(sMoi); veCat();
        }
        $n.on("input", ".sbav-zoom input", function () { if (anh) phong(parseFloat(this.value) || 1); });
        var khung = nen.querySelector(".sbav-khung"), cham = {}, tyLe = function () { return cv.width / khung.getBoundingClientRect().width; };
        khung.addEventListener("wheel", function (e) { if (!anh) return; e.preventDefault(); var r = khung.getBoundingClientRect(); phong(cat.s * (e.deltaY < 0 ? 1.08 : 1 / 1.08), (e.clientX - r.left) * tyLe(), (e.clientY - r.top) * tyLe()); }, { passive: false });
        khung.addEventListener("pointerdown", function (e) { if (!anh) return; khung.setPointerCapture(e.pointerId); cham[e.pointerId] = { x: e.clientX, y: e.clientY }; khung.classList.add("keo"); });
        khung.addEventListener("pointermove", function (e) {
            var p = cham[e.pointerId]; if (!p || !anh) return;
            var ids = Object.keys(cham);
            if (ids.length === 2) {   // chụm hai ngón
                var a = cham[ids[0]], b = cham[ids[1]], d0 = Math.hypot(a.x - b.x, a.y - b.y);
                cham[e.pointerId] = { x: e.clientX, y: e.clientY };
                a = cham[ids[0]]; b = cham[ids[1]];
                var d1 = Math.hypot(a.x - b.x, a.y - b.y), r = khung.getBoundingClientRect();
                if (d0 > 0) phong(cat.s * d1 / d0, ((a.x + b.x) / 2 - r.left) * tyLe(), ((a.y + b.y) / 2 - r.top) * tyLe());
                return;
            }
            cat.x += (e.clientX - p.x) * tyLe(); cat.y += (e.clientY - p.y) * tyLe();
            cham[e.pointerId] = { x: e.clientX, y: e.clientY }; veCat();
        });
        var tha = function (e) { delete cham[e.pointerId]; if (!Object.keys(cham).length) khung.classList.remove("keo"); };
        khung.addEventListener("pointerup", tha); khung.addEventListener("pointercancel", tha);
        khung.tabIndex = 0;
        khung.addEventListener("keydown", function (e) {   // bàn phím: mũi tên dời, +/- phóng
            if (!anh) return;
            var buoc = 12, xl = { ArrowLeft: [buoc, 0], ArrowRight: [-buoc, 0], ArrowUp: [0, buoc], ArrowDown: [0, -buoc] }[e.key];
            if (xl) { e.preventDefault(); cat.x += xl[0]; cat.y += xl[1]; veCat(); }
            else if (e.key === "+" || e.key === "=") { e.preventDefault(); phong(cat.s * 1.1); }
            else if (e.key === "-") { e.preventDefault(); phong(cat.s / 1.1); }
        });

        function xuatAnh() {   // 256 × 256, nền trắng (ảnh PNG trong suốt), JPEG 0,85 → thử WEBP nếu nhỏ hơn
            var N = 256, o = document.createElement("canvas"); o.width = o.height = N;
            var c = o.getContext("2d"), z = gioiHan(), r = N / cv.width;
            c.fillStyle = "#ffffff"; c.fillRect(0, 0, N, N);
            c.imageSmoothingEnabled = true; c.imageSmoothingQuality = "high";
            c.drawImage(anh, cat.x * r, cat.y * r, z.w * r, z.h * r);
            var j = o.toDataURL("image/jpeg", .85), w = "";
            try { w = o.toDataURL("image/webp", .85); } catch (e) { }
            return w && w.indexOf("data:image/webp") === 0 && w.length < j.length ? w : j;
        }
        $n.on("click", ".sbav-huy", function () { anh = null; cheDo("xem"); });
        $n.on("click", ".sbav-luu", function () {
            if (!anh) return;
            var b = $(this).prop("disabled", true), a = xuatAnh();
            api("luu", { DuAnId: id, Anh: a }).then(function (r) {
                ghiKho(key, r && r.Phien || 1, a); veTatCa(key, a); _nho[key].daHoi = 1;
                anh = null; cheDo("xem"); capNhatGo(); tt("Đã lưu ảnh đại diện mới."); bao("Đã cập nhật ảnh đại diện dự án.");
                $(document).trigger("sb:duanAnh", { Id: id, Anh: a });
                if (!$n.find(".sbav-ls").prop("hidden")) napLs();
            }, function (m) { bao(m, "error"); }).always(function () { b.prop("disabled", false); });
        });
        $n.on("click", ".sbav-go", function () {
            var b = $(this);
            if (!b.data("hoi")) { b.data("hoi", 1).html("<i class='fas fa-exclamation-triangle'></i> Bấm lần nữa để gỡ"); setTimeout(function () { b.data("hoi", 0).html("<i class='fas fa-trash-alt'></i> Gỡ ảnh"); }, 4000); return; }
            b.prop("disabled", true);
            api("go", { DuAnId: id }).then(function () {
                ghiKho(key, 0, ""); veTatCa(key, ""); _nho[key].daHoi = 1; capNhatGo();
                tt("Đã gỡ ảnh — đang hiện chữ viết tắt. Có thể phục hồi trong «Lịch sử»."); bao("Đã gỡ ảnh đại diện dự án.");
                $(document).trigger("sb:duanAnh", { Id: id, Anh: "" });
                if (!$n.find(".sbav-ls").prop("hidden")) napLs();
            }, function (m) { bao(m, "error"); }).always(function () { b.prop("disabled", false).data("hoi", 0).html("<i class='fas fa-trash-alt'></i> Gỡ ảnh"); });
        });

        /* --- lịch sử + phục hồi --- */
        var tenLoai = { DOI: "Đổi ảnh", GO: "Gỡ ảnh", PHUCHOI: "Phục hồi" };
        function napLs() {
            var ul = $n.find(".sbav-ls").prop("hidden", false).find("ul").html("<li class='sbav-rong'>Đang tải…</li>");
            api("ls", { DuAnId: id }).then(function (ds) {
                ds = ds || [];
                if (!ds.length) return ul.html("<li class='sbav-rong'>Chưa có thay đổi nào.</li>");
                ul.html(ds.map(function (x) {
                    var ngay = String(x.Ngay || "").replace(/^(\d{4})-(\d\d)-(\d\d) (\d\d:\d\d).*$/, "$3/$2/$1 $4");
                    return "<li>" + (x.Anh ? "<img alt='' src='" + esc(x.Anh) + "'>" : "<span class='trong'></span>") +
                        "<span class='tt'><b>" + esc(tenLoai[x.Loai] || x.Loai) + "</b> · " + esc(x.HoTen || x.Nguoi || "") + "<br><span>" + esc(ngay) + (x.GhiChu ? " · " + esc(x.GhiChu) : "") + "</span></span>" +
                        (coQuyen && x.Anh ? "<button type='button' data-lan='" + esc(x.LanId) + "' title='Dùng lại ảnh của lần này'><i class='fas fa-undo'></i> " + (x.Loai === "GO" ? "Phục hồi" : "Dùng lại") + "</button>" : "") + "</li>";
                }).join(""));
            }, function (m) { ul.html("<li class='sbav-rong'>" + esc(m) + "</li>"); });
        }
        $n.on("click", ".sbav-xls", function () { var ls = $n.find(".sbav-ls"); if (ls.prop("hidden")) napLs(); else ls.prop("hidden", true); });
        $n.on("click", ".sbav-ls button[data-lan]", function () {
            var b = $(this).prop("disabled", true), lan = b.attr("data-lan"), anhLan = b.closest("li").find("img").attr("src") || "";
            api("phuchoi", { DuAnId: id, LanId: lan }).then(function (r) {
                ghiKho(key, r && r.Phien || 1, anhLan); veTatCa(key, anhLan); _nho[key].daHoi = 1; capNhatGo();
                tt("Đã phục hồi ảnh."); bao("Đã phục hồi ảnh đại diện dự án."); $(document).trigger("sb:duanAnh", { Id: id, Anh: anhLan }); napLs();
            }, function (m) { bao(m, "error"); b.prop("disabled", false); });
        });

        /* --- đóng: ✕ · Esc · bấm nền --- */
        $n.on("click", "[data-dong]", dong);
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) dong(); });
        _mo.phim = function (e) {
            if (e.key !== "Escape") return;
            e.preventDefault(); e.stopPropagation();
            if (anh) { anh = null; cheDo("xem"); } else dong();
        };
        document.addEventListener("keydown", _mo.phim, true);
        setTimeout(function () { var x = nen.querySelector(".sbav-x"); if (x) x.focus(); }, 30);
    }

    // bấm ô có quyền sửa → mở cửa sổ (chặn lan ra dòng / thẻ chứa)
    $(document).on("click", "button.sbav-da.sua[data-sbav-da]", function (e) {
        e.preventDefault(); e.stopPropagation();
        if ($(this).closest(".sbav-nen").length) return;
        mo(this.getAttribute("data-sbav-da"), { ma: this.getAttribute("data-sbav-ma"), ten: this.getAttribute("data-sbav-ten") });
    });

    window.SBDuAnAnh = { html: html, mo: mo, quet: hen, vietTat: vietTat };
    if (window.MutationObserver) {
        var bat = function () { new MutationObserver(function (ms) { for (var i = 0; i < ms.length; i++) if (ms[i].addedNodes.length) { hen(); return; } }).observe(document.body, { childList: true, subtree: true }); hen(); };
        if (document.body) bat(); else document.addEventListener("DOMContentLoaded", bat);
    }
})();
