/* =====================================================================================================
   @nhắc tên trong bình luận công việc (01/12/2026, phase24)
   - SBNHAC.gan("#CommentEditor") : gõ @ trong Kendo Editor → danh sách tài khoản (/TaiKhoan/GetList_Combobox),
       ↑/↓ chọn, Enter/Tab chèn, Esc đóng. Chèn <span class="sb-nhac" data-nhac="<Id>">@Tên</span>.
   - SBNHAC.thongBao(congViecId, html) : sau khi lưu bình luận → /QuanLyCongViec/BinhLuanThongBao
       (sp_QCV_BinhLuan_ThongBao: chuông cho người được nhắc + người đang theo dõi việc; bỏ chính mình).
   ===================================================================================================== */
(function (w, $) {
    if (!$ || w.SBNHAC) return;
    var dsTK = null, dangTai = null;
    function napTK() {
        if (dsTK) return $.Deferred().resolve(dsTK).promise();
        return dangTai || (dangTai = $.ajax({ url: "/TaiKhoan/GetList_Combobox", type: "GET", dataType: "json", global: false })
            .then(function (r) {
                var l = Array.isArray(r) ? r : (r && r.Data) || [];
                dsTK = l.map(function (x) { var t = String(x.Text || x.text || ""); return { id: String(x.Value || x.value || x.Id || ""), ten: t, k: boDau(t) }; })
                    .filter(function (x) { return x.id && x.ten; });
                return dsTK;
            }, function () { dangTai = null; return []; }));
    }
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function esc(s) { return String(s || "").replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }

    var $hop = null, hien = [], chon = 0, ngCanh = null;
    function hop() {
        if ($hop) return $hop;
        $hop = $("<div class='sbnhac-hop' role='listbox'></div>").appendTo(document.body).hide()
            .on("mousedown", ".sbnhac-muc", function (e) { e.preventDefault(); chen($(this).index()); });
        return $hop;
    }
    function dong() { if ($hop) $hop.hide(); hien = []; ngCanh = null; }
    function ve() {
        var h = hien.map(function (x, i) { return "<div class='sbnhac-muc" + (i === chon ? " on" : "") + "' role='option'><span class='sbnhac-av'>" + esc(x.ten.trim().split(/\s+/).pop().charAt(0).toUpperCase()) + "</span>" + esc(x.ten) + "</div>"; }).join("");
        hop().html(h || "<div class='sbnhac-rong'>Không tìm thấy</div>");
    }
    function viTri(editor, range) {
        var r = range.getBoundingClientRect ? range.getBoundingClientRect() : null, fr = $(editor.wrapper).find("iframe.k-content")[0];
        var o = fr ? fr.getBoundingClientRect() : editor.body.getBoundingClientRect();
        var x = (fr ? o.left : 0) + (r && r.left ? r.left : 10), y = (fr ? o.top : 0) + (r && r.bottom ? r.bottom : 24) + 4;
        var wHop = 260, hHop = Math.min(240, hop().outerHeight() || 240);
        x = Math.max(8, Math.min(x, w.innerWidth - wHop - 8));
        if (y + hHop > w.innerHeight - 8) y = Math.max(8, y - hHop - 28);
        hop().css({ left: x, top: y }).show();
    }
    /* Tìm "@query" ngay trước con trỏ trong cùng 1 nút chữ */
    function timTruoc(editor) {
        var sel = editor.getSelection ? editor.getSelection() : null; if (!sel || !sel.rangeCount) return null;
        var rg = sel.getRangeAt(0); if (!rg.collapsed || rg.startContainer.nodeType !== 3) return null;
        var node = rg.startContainer, truoc = node.nodeValue.slice(0, rg.startOffset);
        var m = /(^|[\s (])@([^\s @<>]{0,30})$/.exec(truoc); if (!m) return null;
        if ($(node.parentNode).closest(".sb-nhac").length) return null;
        return { node: node, batDau: rg.startOffset - m[2].length - 1, ketThuc: rg.startOffset, q: m[2], range: rg };
    }
    function capNhat(editor) {
        var c = timTruoc(editor); if (!c) { dong(); return; }
        napTK().then(function (l) {
            var q = boDau(c.q);
            hien = l.filter(function (x) { return !q || x.k.indexOf(q) >= 0; })
                .sort(function (a, b) { return (b.k.indexOf(q) === 0 || b.k.indexOf(" " + q) >= 0) - (a.k.indexOf(q) === 0 || a.k.indexOf(" " + q) >= 0); })
                .slice(0, 8);
            chon = 0; ngCanh = { editor: editor, c: c }; ve(); viTri(editor, c.range);
        });
    }
    function chen(i) {
        var x = hien[i], nc = ngCanh; if (!x || !nc) { dong(); return; }
        var ed = nc.editor, c = nc.c, doc = ed.document || ed.body.ownerDocument;
        var rg = doc.createRange(); rg.setStart(c.node, c.batDau); rg.setEnd(c.node, Math.min(c.ketThuc, c.node.nodeValue.length)); rg.deleteContents();
        var sp = doc.createElement("span"); sp.className = "sb-nhac"; sp.setAttribute("data-nhac", x.id); sp.setAttribute("contenteditable", "false");
        sp.style.cssText = "color:var(--primary-on-light, #0b5cad);background:var(--primary-subtle, #e8f0fe);border-radius:4px;padding:0 3px;font-weight:600"; sp.textContent = "@" + x.ten;
        var cach = doc.createTextNode(" "); rg.insertNode(cach); rg.insertNode(sp);
        var sau = doc.createRange(); sau.setStartAfter(cach); sau.collapse(true);
        if (ed.selectRange) ed.selectRange(sau); else { var s = doc.getSelection(); s.removeAllRanges(); s.addRange(sau); }
        dong(); ed.trigger && ed.trigger("change");
    }
    /* Gắn sự kiện vào body/document HIỆN TẠI của iframe. Kendo thay body mới khi editor.refresh()
       (PopupDetail chuyển khung trả lời/sửa xuống dưới từng bình luận rồi refresh) → gắn lại theo từng body. */
    function buoc(ed) {
        var body = ed.body, doc = ed.document || (body && body.ownerDocument);
        if (!body || !doc || body.__sbnhac) return; body.__sbnhac = 1;
        // keydown ở pha capture của document trong iframe → chạy TRƯỚC Kendo (Enter không chèn thêm đoạn trống)
        doc.addEventListener("keydown", function (e) {
            if (!$hop || !$hop.is(":visible") || !hien.length || !ngCanh || ngCanh.editor !== ed) return;
            var k = e.key, chan = true;
            if (k === "ArrowDown" || k === "ArrowUp") { chon = (chon + (k === "ArrowDown" ? 1 : hien.length - 1)) % hien.length; ve(); }
            else if (k === "Enter" || k === "Tab") chen(chon);
            else if (k === "Escape") dong();
            else chan = false;
            if (chan) { e.preventDefault(); e.stopPropagation(); }
        }, true);
        $(body).on("input.sbnhac keyup.sbnhac click.sbnhac", function (e) {   // input: bộ gõ tiếng Việt/điện thoại không phát keyup
            if (/^(ArrowDown|ArrowUp|Enter|Tab|Escape)$/.test(e.key || "") && $hop && $hop.is(":visible")) return;
            capNhat(ed);
        }).on("blur.sbnhac", function () { setTimeout(dong, 150); });
    }
    function gan(sel, lan) {
        var $el = $(sel), ed = $el.data("kendoEditor");
        if (!ed || !ed.body) { if ((lan || 0) < 25) setTimeout(function () { gan(sel, (lan || 0) + 1); }, 200); return; }
        if (!ed.__sbnhac) {
            ed.__sbnhac = 1;
            var goc = ed.refresh;
            if (typeof goc === "function") ed.refresh = function () { var r = goc.apply(this, arguments); dong(); buoc(ed); return r; };
        }
        buoc(ed);
        napTK();
    }
    function dsNhac(html) {
        var thay = {}, ids = [];
        $("<div>").html(html || "").find("[data-nhac]").each(function () { var id = String(this.getAttribute("data-nhac") || "").trim(); if (/^[0-9a-f-]{36}$/i.test(id) && !thay[id.toLowerCase()]) { thay[id.toLowerCase()] = 1; ids.push(id); } });
        return ids;
    }
    function thongBao(congViecId, html) {
        if (!congViecId || /^0{8}-/.test(congViecId)) return;
        var chu = $("<div>").html(html || "").text().replace(/ /g, " ").replace(/\s+/g, " ").trim().slice(0, 500);
        return $.ajax({ url: "/QuanLyCongViec/BinhLuanThongBao", type: "POST", dataType: "json", global: false, data: { congViecId: congViecId, dsNhac: dsNhac(html).join(","), noiDung: chu } })
            .done(function (r) {
                var d = r && (r.Data || r.data) || {}, n = d.SoNhac || 0, t = d.SoTheoDoi || 0;
                if ((n || t) && w.showSuccessNotify) w.showSuccessNotify("Đã báo " + [n ? n + " người được nhắc" : "", t ? t + " người theo dõi" : ""].filter(Boolean).join(" · "));
            });
    }
    $(w).on("scroll.sbnhac resize.sbnhac", dong);
    var css = document.createElement("style");
    css.textContent = ".sbnhac-hop{position:fixed;z-index:20050;width:260px;max-height:240px;overflow:auto;background:var(--bg-card, #fff);border:1px solid var(--border-color-second, #d8dee6);border-radius:8px;box-shadow:0 8px 24px rgba(15,23,42,.16);padding:4px;font-size:13px}" +
        ".sbnhac-muc{display:flex;align-items:center;gap:8px;min-height:34px;padding:4px 8px;border-radius:6px;cursor:pointer;color:var(--text-main, #1f2937)}" +
        ".sbnhac-muc.on,.sbnhac-muc:hover{background:var(--primary-subtle, #e8f0fe);color:var(--primary-color, #0b5cad)}" +
        ".sbnhac-av{flex:0 0 24px;height:24px;border-radius:50%;background:var(--primary-color, #0b5cad);color:#fff;display:inline-flex;align-items:center;justify-content:center;font-size:13px;font-weight:700}" +
        ".sbnhac-rong{padding:8px;color:var(--text-muted, #6b7280)}.sb-nhac{color:var(--primary-color, #0b5cad);background:var(--primary-subtle, #e8f0fe);border-radius:4px;padding:0 3px;font-weight:600}";
    document.head.appendChild(css);
    w.SBNHAC = { gan: gan, thongBao: thongBao, dsNhac: dsNhac };
})(window, window.jQuery);
