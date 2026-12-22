/* =====================================================================================================
   Huy hiệu Checklist · Nhãn trên lưới công việc (PhanViec) và thẻ Kanban Pro (01/12/2026)
   Dùng khối dùng chung window.SBCV (wwwroot/js/sb-congviec-morong.js — của phiên chính, KHÔNG sửa ở đây):
     SBCV.tomTat(ids) → { "<id thường>": {Tong, Xong, Nhan:[...]}, ... }   (1 lần gọi cho cả danh sách)
     SBCV.huyHieu(t)  → HTML «☑ 2/5» + nhãn màu
   - Mỗi lần lưới / bảng Kanban vẽ xong: gom Id đang hiện → gọi ĐÚNG 1 lượt (vẽ dồn dập trong 150ms gộp làm 1).
   - Chỉ việc chính (Kanban: data-itemtype MAIN). Không có checklist/nhãn thì không chèn gì.
   - Tự nạp sb-congviec-morong.js nếu trang chưa có.
   ===================================================================================================== */
(function (w, $) {
    if (!$ || w.SBHH) return;
    function coSBCV() {
        if (w.SBCV) return $.Deferred().resolve().promise();
        return w.__sbcvDangTai || (w.__sbcvDangTai = $.ajax({ url: "/js/sb-congviec-morong.js", dataType: "script", cache: true })
            .fail(function () { w.__sbcvDangTai = null; }));
    }
    function chuanMap(m) { var r = {}; Object.keys(m || {}).forEach(function (k) { r[String(k).toLowerCase()] = m[k]; }); return r; }
    function sach(ids) { var thay = {}; return ids.map(function (x) { return String(x || "").toLowerCase(); }).filter(function (x) { if (!x || x === "00000000-0000-0000-0000-000000000000" || thay[x]) return false; thay[x] = 1; return true; }); }
    var hen = {};
    function henChay(khoa, fn) { clearTimeout(hen[khoa]); hen[khoa] = setTimeout(fn, 150); }
    function layVaVe(ids, ve) {
        ids = sach(ids); if (!ids.length) return;
        coSBCV().then(function () { return w.SBCV ? w.SBCV.tomTat(ids) : {}; }).then(function (m) { ve(chuanMap(m)); });
    }
    function html(t) { var h = w.SBCV && t ? w.SBCV.huyHieu(t) : ""; return h ? "<div class='sbhh'>" + h + "</div>" : ""; }

    /* Lưới Kendo (PhanViec): cột TenCongViec ở chế độ bảng + .wmc-ten[data-tt] ở chế độ thẻ (điện thoại) */
    function luoi(grid) {
        if (!grid || !grid.tbody) return;
        henChay("luoi", function () {
            var $rows = grid.tbody.find("tr[data-uid]"), idx = grid.thead ? grid.thead.find("th[data-field='TenCongViec']").index() : -1, dong = [];
            $rows.each(function () { var it = grid.dataItem(this); if (it && it.Id) dong.push({ id: String(it.Id).toLowerCase(), $tr: $(this) }); });
            var $the = grid.element.find(".wmc-ten[data-tt]");
            var ids = dong.map(function (d) { return d.id; }).concat($the.map(function () { return this.getAttribute("data-tt"); }).get());
            layVaVe(ids, function (m) {
                dong.forEach(function (d) {
                    var $o = idx >= 0 ? d.$tr.children().eq(idx) : $(); if (!$o.length) return;
                    $o.children(".sbhh").remove(); var h = html(m[d.id]); if (h) $o.append(h);
                });
                $the.each(function () { var $t = $(this); $t.next(".sbhh").remove(); var h = html(m[String($t.attr("data-tt")).toLowerCase()]); if (h) $t.after(h); });
            });
        });
    }

    /* Thẻ Kanban Pro: article.qcv-card[data-itemtype=MAIN] h3.qcv-card-title */
    function kanban() {
        henChay("kanban", function () {
            var $cards = $("article.qcv-card[data-id]").filter(function () { return String(this.getAttribute("data-itemtype") || "").toUpperCase() === "MAIN"; });
            layVaVe($cards.map(function () { return this.getAttribute("data-id"); }).get(), function (m) {
                $cards.each(function () {
                    var $c = $(this), $h = $c.find("h3.qcv-card-title").first(); if (!$h.length) return;
                    $h.next(".sbhh").remove(); var h = html(m[String($c.attr("data-id")).toLowerCase()]); if (h) $h.after(h);
                });
            });
        });
    }

    var css = document.createElement("style");
    css.textContent = ".sbhh{display:flex;flex-wrap:wrap;align-items:center;gap:4px;margin-top:4px;font-size:13px;line-height:1.25}" +
        ".sbhh .sbcv-hh{display:inline-flex;align-items:center;padding:1px 7px;border-radius:10px;background:#eef1f5;color:var(--color-label, #44546f);font-weight:600}" +
        ".sbhh .sbcv-hh.du{background:#e6f4ea;color:var(--color-success-text, #1e8e3e)}" +
        ".sbhh .sbcv-nhan{display:inline-flex;align-items:center;padding:1px 7px;border-radius:10px;color:#fff;font-weight:600;max-width:140px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}";
    document.head.appendChild(css);
    w.SBHH = { luoi: luoi, kanban: kanban };
})(window, window.jQuery);
