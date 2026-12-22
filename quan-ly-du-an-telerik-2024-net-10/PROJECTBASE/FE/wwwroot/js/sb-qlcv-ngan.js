/* 02/12/2026 — NGĂN XEM NHANH CÔNG VIỆC (đợt 2, kiểu Jira / ClickUp / Odoo): ngăn trượt bên phải trang Phân việc.
   • Mở tức thì: phần đầu lấy ngay từ dòng danh sách; việc con · bình luận · lịch sử tải song song bằng JSON có sẵn
     (/QuanLyCongViec/GetListChiTiet · /PhanHoi_CongViec/GetList · /QuanLyCongViec/GetLichSuTongHop) — không dựng lại popup 380KB.
   • Tải sẵn khi rê chuột lên dòng (250ms) → bấm là có dữ liệu; lưu đệm 60 giây mỗi việc.
   • Phím: V / Space mở · J/K hoặc ↓/↑ chuyển việc (ngăn vẫn mở) · Enter mở «Cập nhật» đầy đủ · Esc đóng. Đang mở: bấm dòng khác → đổi việc.
   • Bình luận nhanh ngay trong ngăn (Ctrl+Enter gửi) — cùng API với popup.
   Không sửa dữ liệu công việc ở đây (API sửa việc con ghi đè cả bản ghi) → «Cập nhật» vẫn qua popup chuẩn. */
(function ($, w) {
    "use strict";
    if (!$ || w.SBNgan) return;
    var LUOI = "#gridData", HAN = 60000, kho = {}, dangId = null, henRe = null;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function d(v) { if (!v) return null; var x = v instanceof Date ? v : new Date(v); return isNaN(x) ? null : x; }
    function ngay(v, nam) { var x = d(v); if (!x) return ""; return ("0" + x.getDate()).slice(-2) + "/" + ("0" + (x.getMonth() + 1)).slice(-2) + (nam ? "/" + x.getFullYear() : ""); }
    function gio(v) { var x = d(v); return x ? ("0" + x.getHours()).slice(-2) + ":" + ("0" + x.getMinutes()).slice(-2) : ""; }
    function luoi() { return $(LUOI).data("kendoGrid"); }
    function dongCua(id) { var g = luoi(); if (!g) return $(); var it = $.grep(g.dataSource.view(), function (x) { return String(x.Id).toLowerCase() === String(id).toLowerCase(); })[0]; return it ? g.tbody.find("tr[data-uid='" + it.uid + "']") : $(); }
    function itemCua(id) { var g = luoi(); return g ? $.grep(g.dataSource.view(), function (x) { return String(x.Id).toLowerCase() === String(id).toLowerCase(); })[0] : null; }

    /* ---------- dữ liệu ---------- */
    function nap(id) {
        var k = kho[id]; if (k && Date.now() - k.t < HAN) return k;
        k = kho[id] = { t: Date.now() };
        k.ct = $.ajax({ url: "/QuanLyCongViec/GetListChiTiet", type: "POST", data: { page: 1, pageSize: 300, CongViecId: id }, dataType: "json" }).then(function (r) { return (r && r.Data) || []; }, function () { return $.Deferred().resolve(null); });
        k.bl = $.ajax({ url: "/PhanHoi_CongViec/GetList", data: { CongViecId: id }, dataType: "json", cache: false }).then(function (r) { return Array.isArray(r) ? r : []; }, function () { return $.Deferred().resolve(null); });
        k.ls = $.ajax({ url: "/QuanLyCongViec/GetLichSuTongHop", data: { congViecId: id }, dataType: "json", cache: false }).then(function (r) { return (r && r.Data) || []; }, function () { return $.Deferred().resolve(null); });
        return k;
    }
    function boDem(id) { delete kho[id]; }

    /* ---------- khung ---------- */
    function khung() {
        var $n = $("#sbNgan"); if ($n.length) return $n;
        if (!$("#sbNganCss").length) $("head").append("<style id='sbNganCss'>" + CSS + "</style>");
        $n = $("<aside id='sbNgan' class='sbn' role='dialog' aria-label='Xem nhanh công việc' tabindex='-1'><div class='sbn-dau'></div><div class='sbn-than'></div></aside>").appendTo("body");
        $n.on("click", "[data-sbn]", function (e) {
            e.preventDefault(); var a = this.getAttribute("data-sbn");
            if (a === "dong") return dong();
            if (a === "sua") return mo2();
            if (a === "xem") { if (typeof w.xemThongTinCongViecNew === "function") w.xemThongTinCongViecNew(dangId); return; }
            if (a === "len") return chuyen(-1);
            if (a === "xuong") return chuyen(1);
            if (a === "gui") return gui();
        });
        $n.on("keydown", "textarea", function (e) { if ((e.ctrlKey || e.metaKey) && e.key === "Enter") { e.preventDefault(); gui(); } else if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); this.blur(); } });
        return $n;
    }
    function mo(id) {
        if (!id) return; dangId = String(id);
        var it = itemCua(id) || {}, $n = khung().addClass("is-mo");
        $("body").addClass("sbn-dang-mo");
        $(LUOI + " tbody tr").removeClass("sbn-dong-dang"); dongCua(id).addClass("sbn-dong-dang");
        var tre = it.DuKienDenNgay && Number(it.TrangThaiId) !== 6 && d(it.DuKienDenNgay) < new Date(new Date().toDateString());
        var td = Math.max(0, Math.min(100, Number(it.TienDo) || 0));
        $n.find(".sbn-dau").html(
            "<div class='sbn-nav'><button type='button' data-sbn='len' title='Việc trước (K)'><i class='fas fa-chevron-up'></i></button><button type='button' data-sbn='xuong' title='Việc sau (J)'><i class='fas fa-chevron-down'></i></button></div>" +
            "<div class='sbn-tt'><span class='sbn-pill' data-tt='" + E(it.TrangThaiId) + "'>" + E(it.TrangThai || "—") + "</span>" + (tre ? "<span class='sbn-pill is-tre'><i class='fas fa-exclamation-triangle'></i>Quá hạn</span>" : "") + (it.BlockedFlag ? "<span class='sbn-pill is-tre'><i class='fas fa-pause-circle'></i>Bị dừng</span>" : "") + "</div>" +
            "<div class='sbn-nut'><button type='button' class='is-chinh' data-sbn='sua' title='Cập nhật đầy đủ (Enter)'><i class='fas fa-pen'></i>Cập nhật</button><button type='button' data-sbn='dong' class='sbn-x' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times'></i></button></div>");
        $n.find(".sbn-than").html(
            "<h2 class='sbn-ten'>" + E(it.TenCongViec || "(không tên)") + "</h2>" +
            (it.DuAn || it.TenDuAn ? "<p class='sbn-da'><i class='fas fa-project-diagram'></i>" + E(it.DuAn || it.TenDuAn) + "</p>" : "") +
            "<dl class='sbn-tt-luoi'>" +
            "<dt>Thực hiện</dt><dd>" + E(it.NguoiThucHien || "Chưa giao") + "</dd>" +
            "<dt>Kiểm tra</dt><dd>" + E(it.NguoiKiemTra || "—") + "</dd>" +
            "<dt>Chuyển đến</dt><dd>" + E(it.AssignName || "—") + "</dd>" +
            "<dt>Dự kiến</dt><dd" + (tre ? " class='is-tre'" : "") + ">" + (it.DuKienTuNgay || it.DuKienDenNgay ? ngay(it.DuKienTuNgay) + " → " + ngay(it.DuKienDenNgay, true) : "—") + "</dd>" +
            "<dt>Giờ công</dt><dd>" + (Number(it.TongSoGioCong) || Number(it.ActualHours) || 0) + "h / " + (Number(it.GioCongDuKien) || 0) + "h dự kiến</dd>" +
            "<dt>Tiến độ</dt><dd><span class='sbn-td'><u style='width:" + td + "%'></u></span>" + td + "%</dd></dl>" +
            "<section class='sbn-muc' data-m='ct'><h3><i class='fas fa-tasks'></i>Việc con <em></em></h3><div class='sbn-nd'><div class='sbn-cho'></div></div></section>" +
            "<section class='sbn-muc' data-m='bl'><h3><i class='far fa-comments'></i>Bình luận <em></em></h3><div class='sbn-viet'><textarea rows='2' placeholder='Viết bình luận… (Ctrl+Enter gửi)'></textarea><button type='button' data-sbn='gui'><i class='fas fa-paper-plane'></i></button></div><div class='sbn-nd'><div class='sbn-cho'></div></div></section>" +
            "<section class='sbn-muc' data-m='ls'><h3><i class='fas fa-history'></i>Hoạt động gần đây</h3><div class='sbn-nd'><div class='sbn-cho'></div></div></section>");
        var k = nap(dangId), dangLuc = dangId;
        k.ct.done(function (ds) { if (dangLuc === dangId) veCT(ds); });
        k.bl.done(function (ds) { if (dangLuc === dangId) veBL(ds); });
        k.ls.done(function (ds) { if (dangLuc === dangId) veLS(ds); });
    }
    function veCT(ds) {
        var $m = $("#sbNgan [data-m=ct]"); if (ds == null) return $m.find(".sbn-nd").html("<p class='sbn-trong'>Không tải được việc con.</p>");
        var xong = ds.filter(function (x) { return Number(x.TrangThaiId) === 6 || /hoàn thành/i.test(x.TrangThaiCV || (x.ClientTrangThaiCongViec && x.ClientTrangThaiCongViec.Text) || ""); }).length, tong = ds.reduce(function (a, x) { return a + (Number(x.SoGioCong) || 0); }, 0);
        $m.find("h3 em").text(ds.length ? xong + "/" + ds.length + " · " + tong + "h" : "");
        if (!ds.length) return $m.find(".sbn-nd").html("<p class='sbn-trong'>Chưa có việc con.</p>");
        var pt = Math.round(xong * 100 / ds.length), itCha = itemCua(dangId) || {}, sua = !!itCha.AssignTo && String(itCha.AssignTo).toLowerCase() === String(w.__myId || "").toLowerCase() && Number(itCha.TrangThaiId) !== 6;   /* chỉ AssignTo thao tác */
        $m.find(".sbn-nd").html("<div class='sbn-tien'><u style='width:" + pt + "%'></u></div><ul class='sbn-ct'>" + ds.map(function (x) {
            var tt = x.TrangThaiCV || (x.ClientTrangThaiCongViec && x.ClientTrangThaiCongViec.Text) || "", ok = Number(x.TrangThaiId) === 6 || /hoàn thành/i.test(tt);
            return "<li class='" + (ok ? "is-xong" : "") + "' data-id='" + E(x.Id) + "'>" + (sua ? "<button type='button' class='sbn-tick' data-sbn-tick title='" + (ok ? "Bỏ hoàn thành" : "Đánh dấu hoàn thành") + " (tự lưu)'>" : "<span class='sbn-tick' title='Chỉ người được chuyển xử lý (AssignTo) được đánh dấu'>") + "<i class='" + (ok ? "fas fa-check-circle" : "far fa-circle") + "'></i>" + (sua ? "</button>" : "</span>") + "<span>" + E(x.TenCongViecCon) + "</span>" +
                (x.BlockedFlag ? "<b class='is-tre'>Dừng</b>" : "") + (x.SoGioCong ? "<em>" + x.SoGioCong + "h</em>" : "") + (x.NgayHoanThanh ? "<em>" + ngay(x.NgayHoanThanh) + "</em>" : "") + "</li>";
        }).join("") + "</ul>");
    }
    function veBL(ds) {
        var $m = $("#sbNgan [data-m=bl]"); if (ds == null) return $m.find(".sbn-nd").html("<p class='sbn-trong'>Không tải được bình luận.</p>");
        $m.find("h3 em").text(ds.length || "");
        if (!ds.length) return $m.find(".sbn-nd").html("<p class='sbn-trong'>Chưa có bình luận.</p>");
        var moi = ds.slice().sort(function (a, b) { return (d(b.NgayGui) || 0) - (d(a.NgayGui) || 0); }).slice(0, 8);
        $m.find(".sbn-nd").html("<ul class='sbn-bl'>" + moi.map(function (x) {
            var ten = (x.NguoiGui || "Ẩn danh").trim(), chu = $("<div>").html(x.NoiDungHtml || "").text().trim();
            return "<li><span class='sbn-av'>" + E(ten.charAt(0).toUpperCase()) + "</span><div><b>" + E(ten) + "</b><small>" + ngay(x.NgayGui) + " " + gio(x.NgayGui) + "</small><p>" + E(chu.length > 280 ? chu.slice(0, 280) + "…" : chu) + "</p></div></li>";
        }).join("") + "</ul>" + (ds.length > 8 ? "<p class='sbn-them'>… " + (ds.length - 8) + " bình luận cũ hơn — mở «Cập nhật» để xem đủ.</p>" : ""));
    }
    function veLS(ds) {
        var $m = $("#sbNgan [data-m=ls]"); if (ds == null || !ds.length) return $m.find(".sbn-nd").html("<p class='sbn-trong'>" + (ds == null ? "Không tải được lịch sử." : "Chưa có hoạt động.") + "</p>");
        var moi = ds.slice().sort(function (a, b) { return (d(b.CreatedDate) || 0) - (d(a.CreatedDate) || 0); }).slice(0, 8);
        $m.find(".sbn-nd").html("<ul class='sbn-ls'>" + moi.map(function (x) {
            return "<li><small>" + ngay(x.CreatedDate) + " " + gio(x.CreatedDate) + "</small><span><b>" + E(x.TenNguoiThucHien || "") + "</b> " + E(x.TieuDe || x.LoaiSuKien || "") + (x.NoiDung ? " — " + E(String(x.NoiDung).slice(0, 140)) : "") + "</span></li>";
        }).join("") + "</ul>");
    }
    function gui() {
        var $t = $("#sbNgan textarea"), chu = $.trim($t.val()); if (!chu || !dangId) return;
        var html = "<p>" + E(chu).replace(/\n/g, "<br>") + "</p>", id = dangId;
        $t.prop("disabled", true);
        $.ajax({ url: "/PhanHoi_CongViec/Post", type: "POST", data: { ParentId: "", LienKetId: id, NoiDungHtml: html } }).done(function (r) {
            if (r && r.IsSuccess) {
                $t.val(""); if (typeof w.showSuccessNotify === "function") w.showSuccessNotify("Đã gửi bình luận");
                var bao = function () { if (w.SBNHAC && w.SBNHAC.thongBao) w.SBNHAC.thongBao(id, html); };   // nhắc tên + người theo dõi như popup
                if (w.SBNHAC) bao(); else $.ajax({ url: "/js/sb-qlcv-nhacten.js", dataType: "script", cache: true }).done(bao);
                boDem(id); if (dangId === id) { var k = nap(id); k.bl.done(veBL); }
            } else if (typeof w.showErrorNotify === "function") w.showErrorNotify((r && r.Message) || "Không gửi được bình luận.");
        }).fail(function () { if (typeof w.showErrorNotify === "function") w.showErrorNotify("Không gửi được bình luận."); })
          .always(function () { $t.prop("disabled", false).trigger("focus"); });
    }
    /* tick hoàn thành việc con ngay trong ngăn → tự lưu (API CapNhatTruongViecCon, máy chủ kiểm quyền) */
    w.SBTuLuu = w.SBTuLuu || {
        ghi: function (ids, truong, giaTri) {
            return $.ajax({ url: "/QuanLyCongViec/CapNhatTruongViecCon", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json",
                data: JSON.stringify({ Ids: ids, Truong: truong, GiaTri: giaTri == null ? null : String(giaTri) }) });
        }
    };
    $(document).on("click.sbn", "#sbNgan [data-sbn-tick]", function (e) {
        e.preventDefault();
        var $li = $(this).closest("li"), idCon = $li.attr("data-id"), xong = $li.hasClass("is-xong"), id = dangId, $b = $(this);
        if (!idCon || !id) return;
        $b.prop("disabled", true); $li.toggleClass("is-xong", !xong).find(".sbn-tick i").attr("class", !xong ? "fas fa-check-circle" : "far fa-circle");
        w.SBTuLuu.ghi([idCon], "TrangThaiId", xong ? "3" : "6").done(function (r) {
            var kq = r && r.IsSuccess && Array.isArray(r.Data) ? r.Data[0] : null;
            if (!kq || !kq.Ok) {
                $li.toggleClass("is-xong", xong).find(".sbn-tick i").attr("class", xong ? "fas fa-check-circle" : "far fa-circle");
                if (typeof w.showErrorNotify === "function") w.showErrorNotify((kq && kq.Loi) || (r && r.Message) || "Chưa lưu được.");
                return;
            }
            boDem(id); if (dangId === id) nap(id).ct.done(veCT);
        }).fail(function () {
            $li.toggleClass("is-xong", xong).find(".sbn-tick i").attr("class", xong ? "fas fa-check-circle" : "far fa-circle");
            if (typeof w.showErrorNotify === "function") w.showErrorNotify("Mất kết nối — chưa lưu.");
        }).always(function () { $b.prop("disabled", false); });
    });
    function dong() { $("#sbNgan").removeClass("is-mo"); $("body").removeClass("sbn-dang-mo"); $(LUOI + " tbody tr").removeClass("sbn-dong-dang"); dangId = null; }
    function mo2() { if (!dangId) return; boDem(dangId); if (typeof w.suaThongTinNew === "function") w.suaThongTinNew(dangId); }
    function chuyen(b) {
        var g = luoi(); if (!g || !dangId) return;
        var v = g.dataSource.view(), i = -1; v.forEach(function (x, n) { if (String(x.Id).toLowerCase() === dangId.toLowerCase()) i = n; });
        var j = Math.max(0, Math.min(v.length - 1, i + b)); if (j === i || !v[j]) return;
        mo(v[j].Id); var $r = dongCua(v[j].Id); if ($r[0] && $r[0].scrollIntoView) $r[0].scrollIntoView({ block: "nearest" });
        $(LUOI + " tbody tr").removeClass("qn-con"); $r.addClass("qn-con");
    }
    function moTuDong() { var $r = $(LUOI + " tbody tr.qn-con").first(), g = luoi(); var it = $r.length && g ? g.dataItem($r) : null; if (it) mo(it.Id); return !!it; }

    /* ---------- sự kiện ---------- */
    $(document).on("mouseenter.sbn", LUOI + " tbody tr[data-uid]", function () {
        var g = luoi(), it = g && g.dataItem(this); clearTimeout(henRe); if (!it) return;
        henRe = setTimeout(function () { nap(String(it.Id)); }, 250);
    }).on("mouseleave.sbn", LUOI + " tbody tr[data-uid]", function () { clearTimeout(henRe); });
    $(document).on("click.sbn", LUOI + " tbody tr[data-uid]", function (e) {
        if (!dangId || $(e.target).closest("a, button, input, label, .k-checkbox, .dropdown, [onclick]").length) return;
        var g = luoi(), it = g && g.dataItem(this); if (it) mo(it.Id);
    });
    $(document).on("click.sbn", LUOI + " .sbn-mo", function (e) { e.preventDefault(); e.stopPropagation(); var g = luoi(), it = g && g.dataItem($(this).closest("tr")); if (it) mo(it.Id); });
    function coHopKhac() { return $(".k-window:visible, .modal.show:visible, .qn-k, .vcn-hop").length > 0; }
    document.addEventListener("keydown", function (e) {
        var t = e.target, go = !!t && (/^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName) || t.isContentEditable);
        if (go || e.ctrlKey || e.metaKey || e.altKey || coHopKhac()) return;
        var k = e.key;
        if (dangId) {
            if (k === "Escape") { e.preventDefault(); e.stopImmediatePropagation(); dong(); return; }
            if (k === "j" || k === "J" || k === "ArrowDown") { e.preventDefault(); e.stopImmediatePropagation(); chuyen(1); return; }
            if (k === "k" || k === "K" || k === "ArrowUp") { e.preventDefault(); e.stopImmediatePropagation(); chuyen(-1); return; }
            if (k === "Enter" || k === "o" || k === "O") { e.preventDefault(); e.stopImmediatePropagation(); mo2(); return; }
            if (k === "c" && $("#sbNgan textarea").length) { e.preventDefault(); e.stopImmediatePropagation(); $("#sbNgan textarea").trigger("focus"); return; }
        }
        if ((k === "v" || k === "V" || k === " ") && $(LUOI + ":visible").length && $(LUOI + " tbody tr.qn-con").length) {
            e.preventDefault(); e.stopImmediatePropagation(); if (dangId && k !== " ") dong(); else moTuDong();
        }
    }, true);
    /* nút «xem nhanh» hiện khi rê lên ô tên việc */
    function ganNut() {
        var g = luoi(); if (!g) return;
        if (!g.__sbn) { g.__sbn = true; g.bind("dataBound", function () { setTimeout(ganNut, 0); if (dangId) dongCua(dangId).addClass("sbn-dong-dang"); }); }
        var idx = -1; g.columns.forEach(function (c, i) { if (idx < 0 && /TenCongViec/.test(c.field || "")) idx = i; });
        if (idx < 0) return;
        g.tbody.children("tr[data-uid]").each(function () {
            var $td = $(this).children("td:visible").filter(function () { return $(this).index() === idx; }).first();
            if (!$td.length) $td = $(this).children("td").eq(idx);
            if ($td.length && !$td.find(".sbn-mo").length) $td.css("position", "relative").append("<button type='button' class='sbn-mo' title='Xem nhanh (V / Space)' aria-label='Xem nhanh'><i class='far fa-eye'></i></button>");
        });
    }
    var n = 0, t = setInterval(function () { if (luoi()) { ganNut(); clearInterval(t); } else if (++n > 100) clearInterval(t); }, 300);
    $(document).on("ajaxComplete.sbn", function () { setTimeout(function () { if (luoi() && !luoi().__sbn) ganNut(); }, 300); });

    var CSS = [
        "#sbNgan{position:fixed;top:0;right:0;bottom:0;width:min(460px,100vw);z-index:1040;display:flex;flex-direction:column;background:var(--bg-card, #fff);border-left:1px solid rgba(0,0,0,.08);box-shadow:-12px 0 40px rgba(20,30,25,.14);transform:translateX(102%);transition:transform .18s ease;}",
        "#sbNgan.is-mo{transform:none;}",
        "#sbNgan .sbn-dau{display:flex;align-items:center;gap:8px;padding:8px 10px;border-bottom:1px solid var(--border-color, #eef1ef);background:var(--bg-body, #fbfcfb);}",
        "#sbNgan .sbn-nav{display:flex;gap:2px;}#sbNgan .sbn-nav button,#sbNgan .sbn-x{width:30px;height:30px;border:1px solid var(--border-color, #e2e7e4);border-radius:8px;background:var(--bg-card, #fff);color:var(--color-label, #55625c);}",
        "#sbNgan .sbn-x{border:0;border-radius:50%;background:#ff5f57;color:#fff;font-size:12px;}",
        "#sbNgan .sbn-tt{flex:1 1 auto;min-width:0;display:flex;gap:4px;flex-wrap:wrap;}",
        "#sbNgan .sbn-pill{display:inline-flex;align-items:center;gap:5px;height:24px;padding:0 10px;border-radius:999px;background:color-mix(in srgb,var(--primary-color,#2e7d4f) 10%,#fff);color:var(--primary-color,#2e7d4f);font-size:12px;font-weight:600;white-space:nowrap;}",
        "#sbNgan .sbn-pill.is-tre{background:var(--color-danger-bg, #fdeaea);color:var(--color-danger-text, #b03a2e);}",
        "#sbNgan .sbn-nut{display:flex;gap:6px;align-items:center;}#sbNgan .sbn-nut .is-chinh{display:inline-flex;align-items:center;gap:6px;height:30px;padding:0 12px;border:0;border-radius:8px;background:var(--primary-color,#2e7d4f);color:#fff;font-size:13px;font-weight:600;}",
        "#sbNgan .sbn-than{flex:1 1 auto;overflow:auto;padding:12px 16px 20px;}",
        "#sbNgan .sbn-ten{margin:0 0 4px;font-size:17px;font-weight:700;line-height:1.35;color:var(--text-main, #1f2a25);}",
        "#sbNgan .sbn-da{margin:0 0 10px;color:var(--text-muted, #6b7772);font-size:13px;}#sbNgan .sbn-da i{margin-right:6px;opacity:.7;}",
        "#sbNgan .sbn-tt-luoi{display:grid;grid-template-columns:96px 1fr;gap:6px 10px;margin:0 0 12px;padding:10px 12px;border:1px solid var(--border-color, #eef1ef);border-radius:10px;font-size:13px;}",
        "#sbNgan .sbn-tt-luoi dt{color:var(--text-muted, #7b8782);font-weight:500;}#sbNgan .sbn-tt-luoi dd{margin:0;color:var(--text-main, #25302b);display:flex;align-items:center;gap:8px;}#sbNgan dd.is-tre{color:var(--color-danger-text, #c0392b);font-weight:600;}",
        "#sbNgan .sbn-td,#sbNgan .sbn-tien{flex:1 1 auto;display:block;height:6px;border-radius:6px;background:var(--bg-body, #eef1ef);overflow:hidden;}#sbNgan .sbn-td u,#sbNgan .sbn-tien u{display:block;height:100%;background:var(--primary-color,#2e7d4f);}",
        "#sbNgan .sbn-tien{margin:0 0 6px;}",
        "#sbNgan .sbn-muc{margin:0 0 12px;}#sbNgan .sbn-muc h3{display:flex;align-items:center;gap:8px;margin:0 0 6px;font-size:13px;font-weight:700;color:var(--text-main, #33403a);}#sbNgan .sbn-muc h3 i{color:var(--primary-color,#2e7d4f);}#sbNgan .sbn-muc h3 em{margin-left:auto;font-style:normal;font-weight:600;color:var(--text-muted, #7b8782);font-size:12px;}",
        "#sbNgan .sbn-cho{height:46px;border-radius:8px;background:linear-gradient(90deg,#f2f4f3 25%,#e8ecea 37%,#f2f4f3 63%);background-size:400% 100%;animation:sbnCho 1.2s ease infinite;}@keyframes sbnCho{0%{background-position:100% 0}100%{background-position:0 0}}",
        "#sbNgan .sbn-trong,#sbNgan .sbn-them{margin:0;color:var(--text-muted, #95a09b);font-size:13px;}",
        "#sbNgan ul{list-style:none;margin:0;padding:0;}",
        "#sbNgan .sbn-ct li{display:flex;align-items:center;gap:8px;padding:6px 4px;border-bottom:1px solid var(--border-color, #f2f4f3);font-size:13px;}#sbNgan .sbn-ct li span{flex:1 1 auto;min-width:0;}#sbNgan .sbn-ct li i{color:var(--text-muted, #b8c1bd);}#sbNgan .sbn-ct li.is-xong i{color:var(--primary-color,#2e7d4f);}#sbNgan .sbn-ct li.is-xong span{color:var(--text-muted, #7b8782);text-decoration:line-through;}",
        "#sbNgan .sbn-tick{flex:0 0 auto;width:22px;height:22px;padding:0;border:0;background:none;cursor:pointer;font-size:15px;line-height:1;}#sbNgan .sbn-tick:hover i{color:var(--primary-color,#2e7d4f);}",
        "#sbNgan .sbn-ct em{flex:0 0 auto;font-style:normal;font-size:11.5px;color:var(--text-muted, #6b7772);background:var(--bg-body, #f3f5f4);padding:1px 6px;border-radius:5px;}#sbNgan b.is-tre{font-size:11px;color:var(--color-danger-text, #b03a2e);background:var(--color-danger-bg, #fdeaea);padding:1px 6px;border-radius:5px;}",
        "#sbNgan .sbn-viet{display:flex;gap:6px;margin:0 0 8px;}#sbNgan .sbn-viet textarea{flex:1 1 auto;min-height:38px;padding:8px 10px;border:1px solid var(--border-color, #dfe4e1);border-radius:8px;font-size:13px;resize:vertical;}#sbNgan .sbn-viet button{flex:0 0 38px;border:0;border-radius:8px;background:var(--primary-color,#2e7d4f);color:#fff;}",
        "#sbNgan .sbn-bl li{display:flex;gap:8px;padding:6px 0;border-bottom:1px solid var(--border-color, #f2f4f3);font-size:13px;}#sbNgan .sbn-av{flex:0 0 28px;height:28px;border-radius:50%;display:flex;align-items:center;justify-content:center;background:color-mix(in srgb,var(--primary-color,#2e7d4f) 14%,#fff);color:var(--primary-color,#2e7d4f);font-weight:700;font-size:12px;}#sbNgan .sbn-bl small{margin-left:6px;color:var(--text-muted, #95a09b);font-size:11px;}#sbNgan .sbn-bl p{margin:2px 0 0;color:var(--text-main, #33403a);white-space:pre-wrap;word-break:break-word;}",
        "#sbNgan .sbn-ls li{display:flex;gap:8px;padding:4px 0;font-size:13px;color:var(--text-main, #44514b);}#sbNgan .sbn-ls small{flex:0 0 80px;color:var(--text-muted, #95a09b);}",
        "#gridData tbody tr.sbn-dong-dang>td{background:color-mix(in srgb,var(--primary-color,#2e7d4f) 8%,#fff)!important;}#gridData tbody tr.sbn-dong-dang>td:first-child{box-shadow:inset 3px 0 0 var(--primary-color,#2e7d4f);}",
        "#gridData .sbn-mo{position:absolute;right:4px;top:50%;transform:translateY(-50%);width:26px;height:26px;border:1px solid var(--border-color, #dfe4e1);border-radius:7px;background:var(--bg-card, #fff);color:var(--primary-color,#2e7d4f);opacity:0;transition:opacity .12s;}#gridData tr:hover .sbn-mo{opacity:1;}",
        "body.sbn-dang-mo #sbWorkQuickAddButton{display:none!important;}",
        "@media (max-width:767.98px){#sbNgan{width:100vw;}}"
    ].join("");
    w.SBNgan = { mo: mo, dong: dong, nap: nap };
})(window.jQuery, window);
