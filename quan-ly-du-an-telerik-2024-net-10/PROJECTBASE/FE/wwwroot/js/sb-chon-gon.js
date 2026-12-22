/* sb-chon-gon.js (03/12/2026) — BỘ XỔ GỌN CHO MỌI Ô CHỌN GỐC (<select>) — nạp trong _Layout, không phải sửa từng view.
   Vấn đề: <select> gốc của trình duyệt (nhất là macOS) xổ danh sách dài phủ kín màn hình, CSS không giới hạn được.
   Cách làm: khi người dùng mở một <select> đơn (không multiple/size) có từ NGUONG mục trở lên, chặn khung xổ gốc và hiện khung gọn:
     - ô tìm kiếm (không dấu), danh sách cuộn cao tối đa min(320px, 60vh), rộng theo ô chọn (≥ 260px) và không vượt màn hình;
     - mở xuống dưới, thiếu chỗ thì mở lên trên; phím ↑ ↓ Enter Esc; bấm ngoài / cuộn trang / đổi cỡ cửa sổ thì đóng;
     - chọn xong: gán select.value rồi phát sự kiện 'input' + 'change' (bubbles) → mọi xử lý cũ (jQuery .on('change'), onchange=…) chạy như trước.
   <select> gốc vẫn là nguồn dữ liệu duy nhất (option thêm/bớt sau vẫn đúng). Bỏ qua: thiết bị cảm ứng màn nhỏ (dùng bảng chọn của máy),
   select đã thành Kendo (ẩn), select có data-sb-goc (giữ khung gốc). Màu theo theme-* (biến CSS). */
(function () {
    if (window.SBChonGon) return;
    var NGUONG = 10;
    var mobile = function () { return (window.matchMedia && matchMedia("(pointer: coarse)").matches) && window.innerWidth < 768; };
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function hopLe(sel) {
        if (!sel || sel.tagName !== "SELECT" || sel.multiple || sel.size > 1 || sel.disabled) return false;
        if (sel.hasAttribute("data-sb-goc") || sel.getAttribute("data-role")) return false;   // Kendo tự quản
        if (sel.options.length < NGUONG) return false;
        var cs = getComputedStyle(sel); if (cs.display === "none" || cs.visibility === "hidden") return false;
        return !mobile();
    }

    var st = null;   // { sel, $p, ds, chon }
    function dong(traFocus) {
        if (!st) return;
        var s = st.sel; st.p.remove(); window.removeEventListener("scroll", cuon, true); window.removeEventListener("resize", datViTri);
        document.removeEventListener("mousedown", ngoai, true); st = null;
        if (traFocus) try { s.focus({ preventScroll: true }); } catch (e) { }
    }
    // Cuộn trang: khung bám theo ô chọn (không đóng đột ngột); ô chọn ra khỏi màn hình thì đóng
    function cuon(e) { if (st && !st.p.contains(e.target)) datViTri(); }
    function datViTri() {
        if (!st) return;
        var p = st.p, r = st.sel.getBoundingClientRect(), vw = document.documentElement.clientWidth, vh = window.innerHeight, le = 8;
        if (r.bottom < 0 || r.top > vh || (!r.width && !r.height)) { dong(false); return; }
        var w = Math.min(Math.max(r.width, 260), vw - 2 * le);
        p.style.width = w + "px"; p.style.left = Math.max(le, Math.min(r.left, vw - w - le)) + "px";
        var cao = p.offsetHeight, duoi = vh - r.bottom - le, tren = r.top - le;
        if (cao > duoi && tren > duoi) { p.style.top = Math.max(le, r.top - cao - 4) + "px"; p.classList.add("is-tren"); }
        else { p.style.top = (r.bottom + 4) + "px"; p.classList.remove("is-tren"); }
    }
    function ngoai(e) { if (st && !st.p.contains(e.target) && e.target !== st.sel) dong(false); }

    function chon(i) {
        var o = st.ds[i]; if (!o || o.tat) return;
        var s = st.sel; dong(true);
        if (s.selectedIndex !== o.i) {
            s.selectedIndex = o.i;
            s.dispatchEvent(new Event("input", { bubbles: true }));
            s.dispatchEvent(new Event("change", { bubbles: true }));
        }
    }
    function ve(loc) {
        var q = boDau(loc).trim(), h = [], nhomTruoc = null, dau = -1;
        st.ds.forEach(function (o, k) {
            o.an = q && o.tim.indexOf(q) < 0;
            if (o.an) return;
            if (o.nhom && o.nhom !== nhomTruoc) { h.push("<div class='sbcg-nhom'>" + esc(o.nhom) + "</div>"); nhomTruoc = o.nhom; }
            if (dau < 0 && !o.tat) dau = k;
            h.push("<div class='sbcg-muc" + (o.tat ? " is-tat" : "") + (o.i === st.sel.selectedIndex ? " is-chon" : "") + "' data-k='" + k + "' role='option' aria-selected='" + (o.i === st.sel.selectedIndex) + "' title='" + esc(o.t) + "'>" + esc(o.t || " ") + "</div>");
        });
        st.ds_ = st.p.querySelector(".sbcg-ds");
        st.ds_.innerHTML = h.length ? h.join("") : "<div class='sbcg-rong'>Không có mục phù hợp</div>";
        var cur = st.ds_.querySelector(".is-chon") || (dau >= 0 ? st.ds_.querySelector("[data-k='" + dau + "']") : null);
        danhDau(cur, true);
    }
    function danhDau(el, cuonToi) {
        if (!st) return;
        var cu = st.ds_.querySelector(".is-tro"); if (cu) cu.classList.remove("is-tro");
        if (el) { el.classList.add("is-tro"); if (cuonToi) el.scrollIntoView({ block: "nearest" }); }
    }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }

    function mo(sel) {
        dong(false);
        var ds = [];
        for (var i = 0; i < sel.options.length; i++) {
            var op = sel.options[i]; if (op.hidden || op.style.display === "none") continue;
            var t = (op.text || "").trim(), g = op.parentNode && op.parentNode.tagName === "OPTGROUP" ? op.parentNode.label : "";
            ds.push({ i: i, t: t, nhom: g, tat: op.disabled, tim: boDau(t + " " + g) });
        }
        var p = document.createElement("div");
        p.className = "sbcg"; p.setAttribute("role", "listbox");
        p.innerHTML = "<div class='sbcg-tim'><i class='fas fa-search' aria-hidden='true'></i><input type='text' placeholder='Tìm…' aria-label='Tìm trong danh sách' autocomplete='off'></div><div class='sbcg-ds'></div>";
        document.body.appendChild(p);
        st = { sel: sel, p: p, ds: ds };
        // vị trí: theo ô chọn, không vượt màn hình
        ve(""); datViTri();
        var inp = p.querySelector("input");
        inp.addEventListener("input", function () { ve(inp.value); });
        inp.addEventListener("keydown", function (e) {
            var ms = [].slice.call(st.ds_.querySelectorAll(".sbcg-muc:not(.is-tat)")), cur = st.ds_.querySelector(".is-tro"), k = ms.indexOf(cur);
            if (e.key === "ArrowDown") { e.preventDefault(); danhDau(ms[Math.min(ms.length - 1, k + 1)], true); }
            else if (e.key === "ArrowUp") { e.preventDefault(); danhDau(ms[Math.max(0, k - 1)], true); }
            else if (e.key === "PageDown") { e.preventDefault(); danhDau(ms[Math.min(ms.length - 1, k + 8)], true); }
            else if (e.key === "PageUp") { e.preventDefault(); danhDau(ms[Math.max(0, k - 8)], true); }
            else if (e.key === "Enter") { e.preventDefault(); if (cur) chon(+cur.getAttribute("data-k")); }
            else if (e.key === "Escape") { e.preventDefault(); dong(true); }
            else if (e.key === "Tab") dong(false);
        });
        p.addEventListener("mousedown", function (e) { if (e.target.tagName !== "INPUT") e.preventDefault(); });
        p.addEventListener("click", function (e) { var m = e.target.closest(".sbcg-muc"); if (m && !m.classList.contains("is-tat")) chon(+m.getAttribute("data-k")); });
        p.addEventListener("mousemove", function (e) { var m = e.target.closest(".sbcg-muc:not(.is-tat)"); if (m && !m.classList.contains("is-tro")) danhDau(m, false); });
        setTimeout(function () {
            window.addEventListener("scroll", cuon, true); window.addEventListener("resize", datViTri);
            document.addEventListener("mousedown", ngoai, true);
        }, 0);
        try { inp.focus({ preventScroll: true }); } catch (e) { inp.focus(); }
    }

    // Chặn khung xổ gốc: chuột (mousedown) và phím mở (Space/Enter/Alt+↓/F4). Mũi tên ↑↓ khi chưa mở vẫn đổi giá trị như gốc.
    document.addEventListener("mousedown", function (e) {
        if (e.button !== 0) return;
        var s = e.target; if (!s || s.tagName !== "SELECT" || !hopLe(s)) return;
        e.preventDefault();
        if (st && st.sel === s) { dong(true); return; }
        try { s.focus({ preventScroll: true }); } catch (x) { }
        mo(s);
    }, true);
    document.addEventListener("keydown", function (e) {
        var s = e.target; if (!s || s.tagName !== "SELECT" || !hopLe(s) || (st && st.sel === s)) return;
        if (e.key === " " || e.key === "Enter" || e.key === "F4" || (e.altKey && (e.key === "ArrowDown" || e.key === "ArrowUp"))) { e.preventDefault(); mo(s); }
    }, true);

    window.SBChonGon = { mo: mo, dong: dong, nguong: function (n) { NGUONG = n; } };
})();
/* (03/12/2026) Tên dài .sb-ten (dự án / hợp đồng): bấm để mở hết / thu lại — trừ khi là liên kết/nút có hành động riêng */
(function () {
    if (window.__sbTenDai) return; window.__sbTenDai = true;
    document.addEventListener("click", function (e) {
        var t = e.target.closest && e.target.closest(".sb-ten"); if (!t || t.closest("a,button,[data-ct],[onclick]") ) return;
        if (t.scrollHeight > t.clientHeight + 1 || t.classList.contains("is-mo")) t.classList.toggle("is-mo");
    });
})();
