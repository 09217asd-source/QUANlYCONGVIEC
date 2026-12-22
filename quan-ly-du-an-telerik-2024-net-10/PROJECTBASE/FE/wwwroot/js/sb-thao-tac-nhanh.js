/* 02/12/2026 — THAO TÁC NHANH DÙNG CHUNG cho các màn danh sách (kiểu ClickUp / Jira / Linear / Base / 1Office)
   SBNhanh.gan({
       luoi: "#gridData",                       // Kendo Grid
       mo: function (id) {}, xem: function (id) {}, tao: function () {},   // Enter/O · V · C
       ten: function (x) { return x.HoTen; }, phu: function (x) { return x.MaNhanSu; },   // hiển thị trong thanh lệnh
       nhomTen: "Nhân sự",                      // tên nhóm bản ghi trong thanh lệnh
       lenh: function () { return [{ nhom, t, i, p, f }] },   // lệnh thêm (tab, bộ lọc, tiện ích…)
       hangLoat: function (ds) { return [{ t, i, f(ds), do: true }] },   // nút thanh hàng loạt khi chọn nhiều
       ok: function () { return true }          // màn đang hiện (để phím tắt chỉ chạy đúng màn)
   })
   Phím (khi không gõ trong ô): Ctrl/⌘+K thanh lệnh · J/↓ K/↑ dòng · Enter/O mở · V xem · X chọn · C tạo · Esc bỏ chọn. */
(function ($, w) {
    "use strict";
    if (!$ || w.SBNhanh) return;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bo(t) { return String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/\s+/g, " ").trim(); }
    function dangGo(e) { var t = e.target; return !!t && (/^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName) || t.isContentEditable); }
    function coHop() { return $(".modal.show:visible, .k-window:visible, .qn-k, .wm-ln-hop").length > 0; }

    function gan(c) {
        var idx = -1;
        var luoi = function () { return $(c.luoi).data("kendoGrid"); };
        var ok = function () { return (!c.ok || c.ok()) && $(c.luoi + ":visible").length > 0; };
        var dong = function () { var g = luoi(); if (!g) return $(); var r = g.tbody.children("tr.k-master-row"); return r.length ? r : g.tbody.children("tr[data-uid]"); };
        var datIdx = function (i) { var $r = dong(); if (!$r.length) return; idx = Math.max(0, Math.min($r.length - 1, i)); $r.removeClass("qn-con"); var el = $r.eq(idx).addClass("qn-con")[0]; if (el && el.scrollIntoView) el.scrollIntoView({ block: "nearest" }); };
        var hienTai = function () { var $r = dong(); if (idx < 0 || idx >= $r.length) return null; var g = luoi(); return g ? g.dataItem($r.eq(idx)) : null; };
        $(document).on("click.sbn", c.luoi + " tbody tr[data-uid]", function () { var $r = dong(), i = $r.index(this); if (i >= 0) { idx = i; $r.removeClass("qn-con"); $(this).addClass("qn-con"); } });

        /* thanh hàng loạt */
        var daChon = function () { var g = luoi(); if (!g || !g.selectedKeyNames) return []; return g.selectedKeyNames().map(function (id) { return g.dataSource.get(id) || { Id: id }; }); };
        var nutHL = [];
        function capThanh() {
            var ds = daChon(), $t = $("#qnThanh");
            if (!ds.length || !ok()) { $t.remove(); return; }
            nutHL = (c.hangLoat ? c.hangLoat(ds) : []).filter(Boolean);
            if (!$t.length) $t = $("<div id='qnThanh' class='qn-thanh' role='toolbar' aria-label='Thao tác với các dòng đã chọn'></div>").appendTo("body");
            $t.html("<b class='qn-thanh__so'>" + ds.length + "</b><span>đã chọn</span><i class='qn-thanh__vach'></i>" +
                nutHL.map(function (b, n) { return "<button type='button' data-qnh='" + n + "'" + (b.do ? " class='is-do'" : "") + "><i class='" + (b.i || "fas fa-bolt") + "'></i>" + E(b.t) + "</button>"; }).join("") +
                "<i class='qn-thanh__vach'></i><button type='button' data-qnh='bo' title='Bỏ chọn (Esc)'><i class='fas fa-times'></i></button>");
        }
        $(document).on("click.sbn", "#qnThanh [data-qnh]", function () {
            var a = this.getAttribute("data-qnh"), g = luoi();
            if (a === "bo") { if (g) g.clearSelection(); capThanh(); return; }
            var b = nutHL[+a]; if (b && b.f) b.f(daChon(), this, function () { if (g) g.clearSelection(); capThanh(); });
        });
        function ganLuoi() { var g = luoi(); if (!g || g.__sbn) return; g.__sbn = true; g.bind("change", capThanh); g.bind("dataBound", function () { idx = -1; capThanh(); }); }

        /* phím */
        $(document).on("keydown.sbn", function (e) {
            if ((e.ctrlKey || e.metaKey) && !e.altKey && !e.shiftKey && (e.key === "k" || e.key === "K")) { if (!ok()) return; e.preventDefault(); moLenh(); return; }
            if (e.ctrlKey || e.metaKey || e.altKey || dangGo(e) || coHop() || !ok()) return;
            var k = e.key, it;
            if (k === "j" || k === "J" || (k === "ArrowDown" && idx >= 0)) { e.preventDefault(); datIdx(idx + 1); return; }
            if (k === "k" || k === "K" || (k === "ArrowUp" && idx >= 0)) { e.preventDefault(); datIdx(idx < 0 ? 0 : idx - 1); return; }
            if ((k === "c" || k === "C") && c.tao) { e.preventDefault(); c.tao(); return; }
            if (k === "Escape") { var g0 = luoi(); if (g0 && g0.selectedKeyNames && g0.selectedKeyNames().length) { g0.clearSelection(); capThanh(); } else { dong().removeClass("qn-con"); idx = -1; } return; }
            it = hienTai(); if (!it) return;
            if ((k === "Enter" || k === "o" || k === "O") && c.mo) { e.preventDefault(); c.mo(it.Id, it); return; }
            if ((k === "v" || k === "V") && c.xem) { e.preventDefault(); c.xem(it.Id, it); return; }
            if (k === "x" || k === "X") { e.preventDefault(); var $cb = dong().eq(idx).find("input.k-checkbox, input.k-select-checkbox, input[type=checkbox]").first(); if ($cb.length) $cb.trigger("click"); return; }
        });

        /* thanh lệnh */
        function nguon() {
            var ds = [];
            if (c.tao) ds.push({ nhom: "Thao tác", t: c.taoTen || "Tạo mới", p: "C", i: "fas fa-plus", f: c.tao });
            if (c.lenh) ds = ds.concat(c.lenh() || []);
            var g = luoi(); if (g) g.dataSource.view().forEach(function (x) {
                ds.push({ nhom: c.nhomTen || "Bản ghi", t: (c.ten ? c.ten(x) : x.Ten) || "(không tên)", phu: c.phu ? c.phu(x) : "", i: c.iBanGhi || "far fa-file", f: function () { if (c.mo) c.mo(x.Id, x); } });
            });
            return ds;
        }
        function moLenh() {
            $(".qn-k").remove(); var ds = nguon(), chon = 0, hien = [];
            var $k = $("<div class='qn-k' role='dialog' aria-modal='true' aria-label='Thanh lệnh'><div class='qn-k__hop'><div class='qn-k__o'><i class='fas fa-search' aria-hidden='true'></i><input type='text' placeholder='" + E(c.goiY || "Gõ để tìm và thao tác…") + " (↑↓ · Enter · Esc)' autocomplete='off'><kbd>Esc</kbd></div><div class='qn-k__ds' role='listbox'></div>" +
                "<div class='qn-k__chan'><span><kbd>↑</kbd><kbd>↓</kbd> chọn</span><span><kbd>Enter</kbd> thực hiện</span><span><kbd>J</kbd><kbd>K</kbd> dòng · <kbd>Enter</kbd> mở · <kbd>V</kbd> xem · <kbd>X</kbd> chọn" + (c.tao ? " · <kbd>C</kbd> tạo" : "") + "</span></div></div></div>").appendTo("body");
            var $i = $k.find("input"), $ds = $k.find(".qn-k__ds");
            function ve() {
                var q = bo($i.val()), tu = q ? q.split(" ") : [], ten = c.nhomTen || "Bản ghi";
                hien = ds.filter(function (d) { var s = bo(d.t + " " + (d.phu || "") + " " + d.nhom); return tu.every(function (z) { return s.indexOf(z) >= 0; }); });
                if (!q) hien = hien.filter(function (d) { return d.nhom !== ten; }).concat(hien.filter(function (d) { return d.nhom === ten; }).slice(0, 8));
                if (q && c.tim) hien.push({ nhom: "Tìm", t: "Tìm trong danh sách: «" + $i.val() + "»", i: "fas fa-search", f: function () { c.tim($i.val()); } });
                hien = hien.slice(0, 50); chon = Math.min(chon, Math.max(0, hien.length - 1)); var cu = "";
                $ds.html(hien.map(function (d, n) { var dau = d.nhom !== cu ? "<div class='qn-k__nhom'>" + E(d.nhom) + "</div>" : ""; cu = d.nhom;
                    return dau + "<div class='qn-k__muc" + (n === chon ? " is-chon" : "") + "' role='option' data-n='" + n + "'><i class='" + (d.i || "fas fa-angle-right") + "' aria-hidden='true'></i><span>" + E(d.t) + (d.phu ? "<small>" + E(d.phu) + "</small>" : "") + "</span>" + (d.p ? "<kbd>" + d.p + "</kbd>" : "") + "</div>"; }).join("") || "<div class='qn-k__rong'>Không có kết quả</div>");
                var el = $ds.find(".is-chon")[0]; if (el) el.scrollIntoView({ block: "nearest" });
            }
            var dongK = function () { $k.remove(); };
            var lam = function (n) { var d = hien[n]; if (!d) return; dongK(); setTimeout(d.f, 0); };
            $i.on("input", function () { chon = 0; ve(); }).on("keydown", function (e) {
                if (e.key === "ArrowDown") { e.preventDefault(); chon = Math.min(hien.length - 1, chon + 1); ve(); }
                else if (e.key === "ArrowUp") { e.preventDefault(); chon = Math.max(0, chon - 1); ve(); }
                else if (e.key === "Enter") { e.preventDefault(); lam(chon); }
                else if (e.key === "Escape") { e.preventDefault(); dongK(); }
            });
            $k.on("mousedown", function (e) { if (e.target === $k[0]) dongK(); }).on("click", ".qn-k__muc", function () { lam(+this.getAttribute("data-n")); })
              .on("mousemove", ".qn-k__muc", function () { var n = +this.getAttribute("data-n"); if (n !== chon) { chon = n; $ds.find(".is-chon").removeClass("is-chon"); $(this).addClass("is-chon"); } });
            ve(); setTimeout(function () { $i.trigger("focus"); }, 0);
        }
        var n = 0, t = setInterval(function () { ganLuoi(); if ((luoi() && luoi().__sbn) || ++n > 80) clearInterval(t); }, 200);
        return { moLenh: moLenh, capThanh: capThanh };
    }
    w.SBNhanh = { gan: gan };
})(window.jQuery, window);
