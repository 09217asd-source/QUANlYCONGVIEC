/* sb-kho-luutru.js (04/12/2026) — KHO LƯU TRỮ (hình Drive «kho w / kho x»). window.SBKhoLuuTru.mount(sel, muc)
   API: POST /HoSoDuAn/LtApi/lt-doc {ThaoTac: TONG|HOSO|PHIEU|NGUON, Json} · /HoSoDuAn/LtApi/lt-ghi {ThaoTac: KHO_LUU|…|GIAONOP|HUY|MUON|TRA, Json}
   → sp_HT_LuuTru. Quyền ghi: window.KLT_SUA (Cập nhật «Hồ sơ dự án»); máy chủ cũng chặn (CAPNHAT).
   Màu theo theme-*; nút không tô màu; popup có nút đóng (×, Huỷ, Esc, bấm nền); lưới lấp đầy, cột thao tác ghim phải. */
(function () {
    if (window.SBKhoLuuTru) return;
    var MUC = [
        { k: "tong", t: "Tổng quan", i: "fa-home" },
        { k: "hoso", t: "Hồ sơ lưu trữ", i: "fa-folder-open" },
        { k: "giaonop", t: "Giao nộp hồ sơ", i: "fa-exchange-alt" },
        { k: "huy", t: "Huỷ tài liệu", i: "fa-trash-alt" },
        { k: "kho", t: "Quản lý kho", i: "fa-warehouse" },
        { k: "phong", t: "Danh mục phông", i: "fa-list" },
        { k: "khaithac", t: "Khai thác tài liệu", i: "fa-chart-bar" }
    ];
    var TT = { LUU: "Đang lưu", MUON: "Đang mượn", DAHUY: "Đã huỷ" };
    var SUA = function () { return window.KLT_SUA === true; };
    function E(s) { return s == null ? "" : String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function boDau(v) { return String(v || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function ngay(v) { if (!v) return ""; var x = String(v).slice(0, 10).split("-"); return x.length === 3 ? x[2] + "/" + x[1] + "/" + x[0] : String(v); }
    function iso(d) { return d ? kendo.toString(d, "yyyy-MM-dd") : null; }
    function bao(ok, m) { var f = ok ? window.showSuccessNotify : window.showErrorNotify; if (f) f(m); else if (!ok) alert(m); }
    function goi(loai, tt, js) {
        return $.ajax({ url: "/HoSoDuAn/LtApi/" + loai, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json",
            data: JSON.stringify({ ThaoTac: tt, Json: JSON.stringify(js || {}) }) }).then(function (r) {
            if (r && r.IsSuccess) return (r.Data && r.Data.B) || [];
            return $.Deferred().reject((r && r.Message) || "Máy chủ báo lỗi.").promise();
        }, function () { return $.Deferred().reject("Mất kết nối máy chủ.").promise(); });
    }
    var doc = function (tt, js) { return goi("lt-doc", tt, js); }, ghi = function (tt, js) { return goi("lt-ghi", tt, js); };

    // hộp thoại dùng chung: tiêu đề, thân (HTML), nút chính → trả promise với $h
    function hop(tieuDe, than, nutChinh, rong) {
        var d = $.Deferred();
        var $h = $("<div class='klt-man' role='dialog' aria-modal='true' aria-label='" + E(tieuDe) + "'><div class='klt-hop" + (rong ? " rong" : "") + "'><div class='klt-hop-dau'><b>" + E(tieuDe) + "</b>" +
            "<button type='button' class='klt-dong' aria-label='Đóng'>&times;</button></div><div class='klt-hop-than'>" + than + "</div>" +
            "<div class='klt-hop-chan'><button type='button' class='klt-nut klt-huy-nut'>Huỷ</button>" + (nutChinh ? "<button type='button' class='klt-nut is-chinh klt-ok'><i class='fas fa-check'></i>" + E(nutChinh) + "</button>" : "") + "</div></div></div>").appendTo("body");
        function dong() { $h.remove(); $(document).off("keydown.klt"); d.reject(); }
        $h.on("click", ".klt-dong,.klt-huy-nut", dong);
        $h.on("mousedown", function (e) { if (e.target === $h[0]) dong(); });
        $(document).on("keydown.klt", function (e) { if (e.key === "Escape") dong(); });
        $h.on("click", ".klt-ok", function () { d.notify($h, function () { $h.remove(); $(document).off("keydown.klt"); d.resolve(); }); });
        setTimeout(function () { $h.find("input,select,textarea").filter(":visible").first().focus(); }, 30);
        d.$h = $h; return d;
    }
    function o(ten, html, rong) { return "<label class='klt-nhan" + (rong ? " rong" : "") + "'><span>" + ten + "</span>" + html + "</label>"; }
    // Cột «giãn» lấp phần trống nhưng không nhỏ hơn min (không bị che tiêu đề); thiếu chỗ → lưới cuộn ngang, cột thao tác vẫn ghim phải (CSS .hsc-tt)
    vuaCot.n = 0;
    function vuaCot(g, field, min) {
        var i = -1; g.columns.forEach(function (c, j) { if (c.field === field) i = j; }); if (i < 0) return;
        function fit() {
            var cw = g.wrapper.find(".k-grid-content").prop("clientWidth") || g.wrapper.width(), khac = 0;
            g.columns.forEach(function (c, j) { if (j !== i && !c.hidden) khac += parseInt(c.width, 10) || 0; });
            var w = Math.max(min, cw - khac - 1);
            [g.thead.closest("table"), g.table].forEach(function (t) { $(t).find("colgroup col").eq(i).css("width", w + "px"); $(t).css("width", (khac + w) + "px"); });
            g.wrapper.toggleClass("hsc-rong", !((g.dataSource && g.dataSource.view()) || []).length);   // 06/12: lưới rỗng → bỏ ghim cột Thao tác (thân không cuộn ngang được, cột ghim che tiêu đề)
        }
        g.bind("dataBound", fit); fit();
        var ev = "resize.vuaCot" + (++vuaCot.n), hen;
        $(window).on(ev, function () { clearTimeout(hen); hen = setTimeout(function () { if (!g.wrapper || !document.body.contains(g.wrapper[0])) { $(window).off(ev); return; } fit(); }, 120); });
    }
    function luoi($el, cot, opt) {
        opt = opt || {}; var gian = opt.gian; delete opt.gian;
        cot.forEach(function (c) { if (c.title === "Thao tác") { c.attributes = $.extend({}, c.attributes, { "class": "hsc-tt" }); c.headerAttributes = { "class": "hsc-tt" }; } if (gian && c.field === gian[0] && !c.width) c.width = gian[1]; });
        var g = $el.kendoGrid($.extend({ dataSource: { data: [], pageSize: 50 }, sortable: true, resizable: true, height: Math.max(380, $(window).height() - 330),
            pageable: { pageSizes: [20, 50, 100, "all"], messages: { display: "{0}–{1} / {2}", empty: "Không có dữ liệu", itemsPerPage: "dòng / trang", allPages: "Tất cả" } },
            noRecords: { template: "Không có dữ liệu." }, columns: cot, sbKhongGhim: true }, opt)).data("kendoGrid");
        if (gian) vuaCot(g, gian[0], gian[1]);
        return g;
    }
    function ttHtml(v) { return "<span class='klt-tt klt-tt-" + E(v) + "'>" + E(TT[v] || v) + "</span>"; }

    function mount(sel, muc0) {
        var veLan = 0, $r = $(sel), muc = MUC.some(function (x) { return x.k === muc0; }) ? muc0 : "tong", DM = { phong: [], kho: [] };
        $r.html("<div class='hsc-tab' role='tablist'>" + MUC.map(function (x) {
            return "<button type='button' role='tab' class='hsc-tab-nut' data-k='" + x.k + "'><i class='fas " + x.i + "' aria-hidden='true'></i>" + x.t + "</button>"; }).join("") +
            "</div><div class='klt-than'></div>");
        var $t = $r.find(".klt-than");
        function napDM() { return doc("TONG").then(function (B) { DM.tong = (B[0] || [])[0] || {}; DM.phong = B[1] || []; DM.kho = B[2] || []; return DM; }); }
        function chonPhong(chon, rongTxt) { return "<select class='klt-o' data-f='PhongId'><option value=''>" + (rongTxt || "— Chọn phông —") + "</option>" + DM.phong.map(function (p) { return "<option value='" + p.Id + "'" + (String(chon || "").toLowerCase() === String(p.Id).toLowerCase() ? " selected" : "") + ">" + E(p.Ma + " — " + p.Ten) + "</option>"; }).join("") + "</select>"; }
        function chonViTri(chon, chiHop, rongTxt) {
            return "<select class='klt-o' data-f='ViTriId'><option value=''>" + (rongTxt || "— Chọn vị trí —") + "</option>" + DM.kho.filter(function (k) { return !chiHop || k.Loai === "HOP"; }).map(function (k) {
                return "<option value='" + k.Id + "'" + (String(chon || "").toLowerCase() === String(k.Id).toLowerCase() ? " selected" : "") + ">" + E(k.DuongDan + " — " + k.Ten) + "</option>"; }).join("") + "</select>";
        }
        function dd($h) { $h.find("select.klt-o").each(function () { if (window.sbDsDep) window.sbDsDep(this); else $(this).kendoDropDownList({ filter: "contains" }); }); }
        function lay($h) { var x = {}; $h.find("[data-f]").each(function () { var $e = $(this), v = $e.is("select") ? $e.val() : $e.val(); x[$e.data("f")] = v === "" ? null : v; }); return x; }

        function ve() {
            $r.find(".hsc-tab-nut").each(function () { var on = $(this).data("k") === muc; $(this).toggleClass("on", on).attr("aria-selected", on); if (on && this.scrollIntoView) this.scrollIntoView({ block: "nearest", inline: "center" }); });
            try { history.replaceState(null, "", "?muc=" + muc); } catch (e) { }
            $t.off().find(".k-grid").each(function () { var k = $(this).data("kendoGrid"); if (k) k.destroy(); });   // gỡ sự kiện / lưới của mục trước (tránh gắn chồng)
            $t.html("<div class='klt-cho'><i class='fas fa-circle-notch fa-spin'></i></div>");
            var lan = ++veLan;   // chỉ vẽ kết quả của lần bấm mới nhất (đổi mục nhanh không bị kết quả cũ ghi đè)
            napDM().then(function () { if (lan !== veLan) return; ({ tong: veTong, hoso: veHoSo, giaonop: veGiaoNop, huy: veHuy, kho: veKho, phong: vePhong, khaithac: veKhaiThac })[muc](); },
                function (m) { if (lan === veLan) $t.html("<div class='klt-loi'>" + E(m) + "</div>"); });
        }
        $r.on("click", ".hsc-tab-nut", function () { muc = $(this).data("k"); ve(); });
        $r.on("click", "[data-di]", function (e) { e.preventDefault(); muc = $(this).data("di"); ve(); });

        /* ---------- 1. Tổng quan ---------- */
        function veTong() {
            var t = DM.tong;
            var o1 = [["Hồ sơ đang lưu", t.SoHoSo, "hoso", "fa-folder"], ["Tổng số tờ", t.SoTo, "hoso", "fa-copy"], ["Đang mượn", t.DangMuon, "khaithac", "fa-hand-holding"],
                ["Quá hạn trả", t.QuaHanTra, "khaithac", "fa-exclamation-triangle", t.QuaHanTra ? "is-tre" : ""], ["Hết hạn bảo quản", t.HetHan, "huy", "fa-hourglass-end", t.HetHan ? "is-tre" : ""],
                ["Đã huỷ", t.DaHuy, "huy", "fa-ban"], ["Phông lưu trữ", t.SoPhong, "phong", "fa-list"]];
            $t.html("<div class='klt-the'>" + o1.map(function (x) {
                return "<a href='#' class='klt-o1 " + (x[4] || "") + "' data-di='" + x[2] + "'><i class='fas " + x[3] + "'></i><small>" + x[0] + "</small><b>" + (+x[1] || 0).toLocaleString("vi-VN") + "</b></a>"; }).join("") + "</div>" +
                "<div class='klt-buoc'><b>Quy trình:</b> ① Khai báo <a href='#' data-di='kho'>kho › giá › hộp</a> và <a href='#' data-di='phong'>phông</a> → ② <a href='#' data-di='giaonop'>Giao nộp hồ sơ</a> (lấy từ Hồ sơ chung của dự án hoặc nhập hồ sơ giấy) → " +
                "③ <a href='#' data-di='khaithac'>Khai thác</a>: mượn / trả → ④ <a href='#' data-di='huy'>Huỷ</a> hồ sơ hết thời hạn bảo quản (lập phiếu huỷ theo quyết định).</div>" +
                (!DM.kho.length || !DM.phong.length ? "<div class='klt-ghi'><i class='fas fa-info-circle'></i> Chưa có " + (!DM.kho.length ? "kho" : "") + (!DM.kho.length && !DM.phong.length ? " và " : "") + (!DM.phong.length ? "phông" : "") + " — khai báo trước khi giao nộp.</div>" : ""));
        }

        /* ---------- 2. Hồ sơ lưu trữ (quản lý phông tài liệu) ---------- */
        function veHoSo(loc) {
            loc = loc || {};
            $t.html("<div class='hsc-thanh'>" + chonPhong(loc.PhongId, "Tất cả phông").replace("data-f='PhongId'", "data-f='PhongId' aria-label='Phông'") + chonViTri(loc.ViTriId, false, "Mọi vị trí") +
                "<select class='klt-o' data-f='TrangThai' aria-label='Trạng thái'><option value='CON'>Đang lưu + đang mượn</option><option value='LUU'>Đang lưu</option><option value='MUON'>Đang mượn</option><option value='DAHUY'>Đã huỷ</option><option value=''>Tất cả</option></select>" +
                "<span class='hsc-gian'></span><input id='TextSearch' type='search' class='hsc-tim' placeholder='Tìm mã, tiêu đề, phông, dự án…' aria-label='Tìm hồ sơ lưu trữ' autocomplete='off' />" +
                (SUA() ? "<button type='button' class='hsc-nut' data-di='giaonop'><i class='fas fa-plus'></i>Giao nộp hồ sơ</button>" : "") + "</div><div class='klt-luoi'></div>");
            if (loc.TrangThai !== undefined) $t.find("[data-f=TrangThai]").val(loc.TrangThai);
            dd($t);
            var g = luoi($t.find(".klt-luoi"), [
                { field: "MaHoSo", title: "Mã hồ sơ", width: 150 },
                { field: "TieuDe", title: "Tiêu đề hồ sơ", template: function (d) { return "<div class='hsc-ty'>" + E(d.TieuDe) + "</div>" + (d.MaDuAn ? "<div class='hsc-nho'><i class='fas fa-project-diagram'></i> " + E(d.MaDuAn + " — " + (d.TenDuAn || "")) + "</div>" : ""); } },
                { field: "Phong", title: "Phông", width: 140 },
                { title: "Thời gian", width: 120, template: function (d) { return d.TuNgay && d.DenNgay ? ngay(d.TuNgay) + "<div class='hsc-nho'>đến " + ngay(d.DenNgay) + "</div>" : d.DenNgay ? "đến " + ngay(d.DenNgay) : d.TuNgay ? "từ " + ngay(d.TuNgay) : "<span class='hsc-nho'>—</span>"; } },
                { field: "SoTo", title: "Số tờ", width: 70, attributes: { "class": "text-right" }, template: function (d) { return d.SoTo == null ? "<span class='hsc-nho'>—</span>" : d.SoTo; } },
                { title: "Thời hạn", width: 120, template: function (d) { return d.ThoiHanNam ? d.ThoiHanNam + " năm<div class='hsc-nho'>đến " + ngay(d.HanBaoQuan) + "</div>" : "Vĩnh viễn"; } },
                { field: "ViTri", title: "Vị trí", width: 150, template: function (d) { return d.ViTri ? E(d.ViTri) : "<span class='hsc-nho'>chưa xếp</span>"; } },
                { title: "Trạng thái", width: 120, template: function (d) { return ttHtml(d.TrangThai) + (d.NguoiMuon ? "<div class='hsc-nho'>" + E(d.NguoiMuon) + (d.HenTra ? " · hẹn " + ngay(d.HenTra) : "") + "</div>" : ""); } },
                { title: "Thao tác", width: 96, attributes: { "class": "hsc-tt" }, template: function (d) {
                    return SUA() && d.TrangThai !== "DAHUY" ? "<button type='button' class='hsc-tt-nut klt-sua' data-id='" + d.Id + "' title='Sửa hồ sơ' aria-label='Sửa'><i class='fas fa-pen'></i></button>" +
                        "<button type='button' class='hsc-tt-nut klt-xoa' data-id='" + d.Id + "' title='Xoá (nhập nhầm)' aria-label='Xoá'><i class='fas fa-trash'></i></button>" : ""; } }
            ], { gian: ["TieuDe", 260] });
            function nap() {
                var x = lay($t.find(".hsc-thanh")); x.TextSearch = $t.find("#TextSearch").val();
                kendo.ui.progress($t.find(".klt-luoi"), true);
                doc("HOSO", x).then(function (B) { g.dataSource.data(B[0] || []); }, function (m) { bao(false, m); }).always(function () { kendo.ui.progress($t.find(".klt-luoi"), false); });
            }
            $t.find("[data-f]").on("change", nap);
            var hen; $t.on("input", "#TextSearch", function () { clearTimeout(hen); hen = setTimeout(nap, 350); });
            $t.find(".klt-luoi").on("click", ".klt-sua", function () { var id = $(this).data("id"); suaHoSo(g.dataSource.data().filter(function (x) { return x.Id === id; })[0], nap); })
                .on("click", ".klt-xoa", function () { var id = $(this).data("id"); if (!confirm("Xoá hồ sơ này khỏi kho (chỉ dùng khi nhập nhầm)?")) return; ghi("HOSO_XOA", { Id: id }).then(function () { bao(true, "Đã xoá."); nap(); }, function (m) { bao(false, m); }); });
            nap();
            if (window.SBTimChung && window.SBTimChung.nhan) setTimeout(window.SBTimChung.nhan, 300);
        }
        function suaHoSo(d, xong) {
            if (!d) return;
            var h = hop("Sửa hồ sơ lưu trữ", o("Mã hồ sơ", "<input class='klt-o' data-f='MaHoSo' value='" + E(d.MaHoSo) + "'>") + o("Phông", chonPhong(d.PhongId)) +
                o("Tiêu đề", "<textarea class='klt-o' data-f='TieuDe' rows='2'>" + E(d.TieuDe) + "</textarea>", true) +
                o("Từ ngày", "<input type='date' class='klt-o' data-f='TuNgay' value='" + E(String(d.TuNgay || "").slice(0, 10)) + "'>") + o("Đến ngày", "<input type='date' class='klt-o' data-f='DenNgay' value='" + E(String(d.DenNgay || "").slice(0, 10)) + "'>") +
                o("Số tờ", "<input type='number' min='0' class='klt-o' data-f='SoTo' value='" + E(d.SoTo == null ? "" : d.SoTo) + "'>") + o("Thời hạn bảo quản (năm; 0 = vĩnh viễn)", "<input type='number' min='0' class='klt-o' data-f='ThoiHanNam' value='" + (d.ThoiHanNam == null ? 0 : d.ThoiHanNam) + "'>") +
                o("Vị trí (kho › giá › hộp)", chonViTri(d.ViTriId), true) + o("Ghi chú", "<input class='klt-o' data-f='GhiChu' value='" + E(d.GhiChu || "") + "'>", true), "Lưu");
            dd(h.$h);
            h.progress(function ($h, xongHop) { var x = lay($h); x.Id = d.Id; ghi("HOSO_LUU", x).then(function () { bao(true, "Đã lưu hồ sơ."); xongHop(); xong(); }, function (m) { bao(false, m); }); });
        }

        /* ---------- 3. Giao nộp ---------- */
        function vePhieu(loai, $el, them) {
            var cot = [
                { field: "SoPhieu", title: "Số phiếu", width: 160 },
                { field: "Ngay", title: "Ngày", width: 105, template: function (d) { return ngay(d.Ngay); } },
                loai === "GIAONOP" ? { title: "Bên giao → bên nhận", width: 220, template: function (d) { return E((d.BenGiao || "—") + " → " + (d.BenNhan || "—")); } }
                    : loai === "HUY" ? { field: "SoQuyetDinh", title: "Quyết định huỷ", width: 160 }
                    : { title: "Người mượn", width: 170, template: function (d) { return E(d.NguoiMuon || "") + (d.MucDich ? "<div class='hsc-nho'>" + E(d.MucDich) + "</div>" : ""); } },
                { field: "SoHoSo", title: "Số hồ sơ", width: 85, attributes: { "class": "text-right" } },
                { field: "HoSo", title: "Hồ sơ", template: function (d) { return "<div class='hsc-ty'>" + E(d.HoSo || "") + "</div>"; } }
            ].concat(them || []);
            var g = luoi($el, cot, { height: 320, gian: ["HoSo", 220] });
            doc("PHIEU", { Loai: loai }).then(function (B) { g.dataSource.data(B[0] || []); }, function (m) { bao(false, m); });
            return g;
        }
        function veGiaoNop() {
            $t.html("<div class='hsc-thanh'><b class='klt-tieu'>Phiếu giao nộp hồ sơ vào lưu trữ</b><span class='hsc-gian'></span>" +
                (SUA() ? "<button type='button' class='hsc-nut klt-lap'><i class='fas fa-plus'></i>Lập phiếu giao nộp</button>" : "") + "</div><div class='klt-luoi'></div>");
            vePhieu("GIAONOP", $t.find(".klt-luoi"));
            $t.find(".klt-lap").on("click", lapGiaoNop);
        }
        function lapGiaoNop() {
            if (!DM.phong.length) { bao(false, "Khai báo phông lưu trữ trước (mục Danh mục phông)."); return; }
            var h = hop("Lập phiếu giao nộp hồ sơ",
                "<div class='klt-luoi2'>" + o("Số phiếu (trống = tự đánh)", "<input class='klt-o' data-f='SoPhieu'>") + o("Ngày giao nộp", "<input type='date' class='klt-o' data-f='Ngay' value='" + iso(new Date()) + "'>") +
                o("Bên giao", "<input class='klt-o' data-f='BenGiao' placeholder='Phòng / người giao'>") + o("Bên nhận", "<input class='klt-o' data-f='BenNhan' placeholder='Lưu trữ / văn thư'>") +
                o("Phông", chonPhong()) + o("Vị trí (hộp)", chonViTri(null, true)) +
                o("Thời hạn bảo quản mặc định (năm; 0 = vĩnh viễn)", "<input type='number' min='0' class='klt-o' data-f='ThoiHanNam' value='10'>") +
                o("Dự án (lấy hồ sơ từ Hồ sơ chung)", "<select class='klt-o klt-duan' data-f='DuAnId'><option value=''>— Không theo dự án —</option></select>") + "</div>" +
                "<div class='klt-tieu2'>Hồ sơ của dự án chưa vào kho <small>(tích để giao nộp)</small></div><div class='klt-nguon'><div class='hsc-nho'>Chọn dự án để hiện hồ sơ.</div></div>" +
                "<div class='klt-tieu2'>Hồ sơ giấy / ngoài hệ thống <button type='button' class='klt-nut klt-them-dong'><i class='fas fa-plus'></i>Thêm dòng</button></div>" +
                "<table class='klt-bang'><thead><tr><th>Mã (trống = tự sinh)</th><th>Tiêu đề hồ sơ</th><th>Từ ngày</th><th>Đến ngày</th><th>Số tờ</th><th>Thời hạn</th><th></th></tr></thead><tbody></tbody></table>", "Giao nộp", true);
            var $h = h.$h; $h.find(".klt-luoi2 select.klt-o").not(".klt-duan").each(function () { if (window.sbDsDep) window.sbDsDep(this); else $(this).kendoDropDownList({ filter: "contains" }); });
            $.getJSON("/QuanLyDuAn/GetAllComboBox").then(function (ds) {
                var $s = $h.find("select.klt-duan"); (ds || []).forEach(function (x) { $s.append($("<option>").val(x.Value).text(x.Text)); });
                if (window.sbDsDep) window.sbDsDep($s[0]); else $s.kendoDropDownList({ filter: "contains" });   // dựng sau khi có danh sách dự án
            });
            $h.on("change", "select.klt-duan", function () {
                var da = $(this).val(), $n = $h.find(".klt-nguon");
                if (!da) { $n.html("<div class='hsc-nho'>Chọn dự án để hiện hồ sơ.</div>"); return; }
                $n.html("<div class='hsc-nho'>Đang tải…</div>");
                doc("NGUON", { DuAnId: da }).then(function (B) {
                    var ds = B[0] || [];
                    $n.html(ds.length ? "<table class='klt-bang'><thead><tr><th><input type='checkbox' class='klt-tat' aria-label='Chọn tất cả'></th><th>Nguồn</th><th>Số, ký hiệu</th><th>Ngày</th><th>Nội dung</th></tr></thead><tbody>" +
                        ds.map(function (x) { return "<tr class='" + (x.DaLuu ? "is-da" : "") + "'><td>" + (x.DaLuu ? "<span class='hsc-nho' title='Đã có trong kho'>đã lưu</span>" : "<input type='checkbox' class='klt-chon' data-loai='" + E(x.NguonLoai) + "' data-id='" + E(x.NguonId) + "' data-td='" + E(x.NoiDung || x.Loai || "") + "' data-ngay='" + E(String(x.Ngay || "").slice(0, 10)) + "'>") + "</td><td>" + E(x.TenNguon) + "</td><td>" + E(x.SoKyHieu || "") + "</td><td>" + ngay(x.Ngay) + "</td><td>" + E(x.NoiDung || "") + "</td></tr>"; }).join("") + "</tbody></table>"
                        : "<div class='hsc-nho'>Dự án chưa có hồ sơ trong Hồ sơ chung.</div>");
                }, function (m) { $n.html("<div class='klt-loi'>" + E(m) + "</div>"); });
            });
            $h.on("change", ".klt-tat", function () { $h.find(".klt-chon").prop("checked", this.checked); });
            function themDong() { $h.find("table.klt-bang").last().find("tbody").append("<tr><td><input class='klt-o' data-c='MaHoSo'></td><td><input class='klt-o' data-c='TieuDe'></td><td><input type='date' class='klt-o' data-c='TuNgay'></td><td><input type='date' class='klt-o' data-c='DenNgay'></td><td><input type='number' min='0' class='klt-o' data-c='SoTo'></td><td><input class='klt-o' data-c='ThoiHanNam' placeholder='mặc định'></td><td><button type='button' class='klt-nut klt-bo-dong' aria-label='Bỏ dòng'>&times;</button></td></tr>"); }
            $h.on("click", ".klt-them-dong", themDong).on("click", ".klt-bo-dong", function () { $(this).closest("tr").remove(); });
            h.progress(function ($h, xong) {
                var p = lay($h.find(".klt-luoi2")), hs = [];
                $h.find(".klt-chon:checked").each(function () { var $c = $(this); hs.push({ TieuDe: $c.data("td"), NguonLoai: $c.data("loai"), NguonId: $c.data("id"), DenNgay: $c.data("ngay") || null, DuAnId: p.DuAnId }); });
                $h.find("table.klt-bang").last().find("tbody tr").each(function () { var x = {}; $(this).find("[data-c]").each(function () { x[$(this).data("c")] = $(this).val() || null; }); if (x.TieuDe) hs.push(x); });
                if (!p.PhongId) { bao(false, "Chọn phông."); return; }
                if (!hs.length) { bao(false, "Chọn hồ sơ của dự án hoặc thêm hồ sơ giấy (có tiêu đề)."); return; }
                ghi("GIAONOP", { Phieu: { SoPhieu: p.SoPhieu, Ngay: p.Ngay, BenGiao: p.BenGiao, BenNhan: p.BenNhan }, PhongId: p.PhongId, ViTriId: p.ViTriId, ThoiHanNam: p.ThoiHanNam, DuAnId: p.DuAnId, HoSo: hs })
                    .then(function (B) { var k = (B[0] || [])[0] || {}; bao(true, "Đã giao nộp " + (k.SoHoSo || hs.length) + " hồ sơ — phiếu " + (k.SoPhieu || "")); xong(); ve(); }, function (m) { bao(false, m); });
            });
        }

        /* ---------- 4. Huỷ tài liệu ---------- */
        function veHuy() {
            $t.html("<div class='hsc-thanh'><b class='klt-tieu'>Hồ sơ hết thời hạn bảo quản</b><span class='hsc-gian'></span>" + (SUA() ? "<button type='button' class='hsc-nut klt-lap' disabled><i class='fas fa-file-signature'></i>Lập phiếu huỷ<span class='klt-so'></span></button>" : "") + "</div>" +
                "<div class='klt-luoi klt-luoi-a'></div><div class='hsc-thanh'><b class='klt-tieu'>Phiếu huỷ đã lập</b></div><div class='klt-luoi klt-luoi-b'></div>");
            var g = luoi($t.find(".klt-luoi-a"), [{ selectable: true, width: 44 }, { field: "MaHoSo", title: "Mã hồ sơ", width: 150 }, { field: "TieuDe", title: "Tiêu đề" },
                { field: "Phong", title: "Phông", width: 150 }, { title: "Thời hạn", width: 120, template: function (d) { return d.ThoiHanNam + " năm"; } },
                { title: "Hết hạn từ", width: 110, template: function (d) { return ngay(d.HanBaoQuan); } }, { field: "ViTri", title: "Vị trí", width: 150 }],
                { height: 320, persistSelection: true, gian: ["TieuDe", 260], dataSource: { data: [], pageSize: 50, schema: { model: { id: "Id" } } },
                  change: function () { var n = this.selectedKeyNames().length; $t.find(".klt-lap").prop("disabled", !n).find(".klt-so").text(n ? " (" + n + ")" : ""); } });
            doc("HOSO", { HetHan: 1 }).then(function (B) { g.dataSource.data(B[0] || []); }, function (m) { bao(false, m); });
            vePhieu("HUY", $t.find(".klt-luoi-b"));
            $t.find(".klt-lap").on("click", function () {
                var ids = g.selectedKeyNames(); if (!ids.length) return;
                var h = hop("Lập phiếu huỷ " + ids.length + " hồ sơ", o("Số quyết định huỷ", "<input class='klt-o' data-f='SoQuyetDinh' placeholder='Số QĐ của người có thẩm quyền'>") +
                    o("Ngày huỷ", "<input type='date' class='klt-o' data-f='Ngay' value='" + iso(new Date()) + "'>") + o("Số phiếu (trống = tự đánh)", "<input class='klt-o' data-f='SoPhieu'>") +
                    o("Ghi chú / hội đồng huỷ", "<input class='klt-o' data-f='GhiChu'>", true) + "<div class='klt-ghi'><i class='fas fa-exclamation-triangle'></i> Hồ sơ chuyển trạng thái «Đã huỷ», vẫn giữ trong sổ để tra cứu. Hồ sơ vĩnh viễn không huỷ được.</div>", "Huỷ hồ sơ");
                h.progress(function ($h, xong) {
                    var p = lay($h); if (!p.SoQuyetDinh) { bao(false, "Nhập số quyết định huỷ."); return; }
                    ghi("HUY", { Phieu: p, HoSoIds: ids }).then(function (B) { var k = (B[0] || [])[0] || {}; bao(true, "Đã huỷ " + (k.SoHoSo || ids.length) + " hồ sơ — phiếu " + (k.SoPhieu || "")); xong(); ve(); }, function (m) { bao(false, m); });
                });
            });
        }

        /* ---------- 5. Quản lý kho (kho › giá › hộp) ---------- */
        function veKho() {
            $t.html("<div class='hsc-thanh'><b class='klt-tieu'>Kho › giá › hộp</b><span class='hsc-gian'></span>" + (SUA() ? "<button type='button' class='hsc-nut klt-them' data-loai='KHO'><i class='fas fa-plus'></i>Thêm kho</button>" : "") + "</div><div class='klt-luoi'></div>");
            var ten = { KHO: "Kho", GIA: "Giá", HOP: "Hộp" }, con = { KHO: "GIA", GIA: "HOP" };
            var g = luoi($t.find(".klt-luoi"), [
                { field: "DuongDan", title: "Vị trí", width: 260, template: function (d) { return "<span class='klt-cap' style='padding-left:" + (d.Cap * 22) + "px'><i class='fas " + (d.Loai === "KHO" ? "fa-warehouse" : d.Loai === "GIA" ? "fa-th-large" : "fa-box") + "'></i><b>" + E(d.Ma) + "</b> " + E(d.Ten) + "</span>"; } },
                { field: "Loai", title: "Loại", width: 80, template: function (d) { return ten[d.Loai]; } },
                { field: "SucChua", title: "Sức chứa", width: 95, attributes: { "class": "text-right" } },
                { field: "SoHoSo", title: "Hồ sơ đang để", width: 120, attributes: { "class": "text-right" }, template: function (d) { return d.SoHoSo ? "<a href='#' class='klt-xem' data-id='" + d.Id + "'>" + d.SoHoSo + "</a>" : "0"; } },
                { field: "GhiChu", title: "Ghi chú" },
                { title: "Thao tác", width: 140, attributes: { "class": "hsc-tt" }, template: function (d) {
                    return SUA() ? (con[d.Loai] ? "<button type='button' class='hsc-tt-nut klt-them' data-loai='" + con[d.Loai] + "' data-cha='" + d.Id + "' title='Thêm " + ten[con[d.Loai]].toLowerCase() + "' aria-label='Thêm con'><i class='fas fa-plus'></i></button>" : "") +
                        "<button type='button' class='hsc-tt-nut klt-sua' data-id='" + d.Id + "' title='Sửa' aria-label='Sửa'><i class='fas fa-pen'></i></button><button type='button' class='hsc-tt-nut klt-xoa' data-id='" + d.Id + "' title='Xoá' aria-label='Xoá'><i class='fas fa-trash'></i></button>" : ""; } }
            ], { sortable: false, gian: ["GhiChu", 180] });
            g.dataSource.data(DM.kho);
            function form(loai, cha, d) {
                d = d || {};
                var h = hop((d.Id ? "Sửa " : "Thêm ") + ten[loai].toLowerCase(), o("Mã", "<input class='klt-o' data-f='Ma' value='" + E(d.Ma || "") + "'>") + o("Tên", "<input class='klt-o' data-f='Ten' value='" + E(d.Ten || "") + "'>") +
                    o("Sức chứa (hồ sơ)", "<input type='number' min='0' class='klt-o' data-f='SucChua' value='" + E(d.SucChua == null ? "" : d.SucChua) + "'>") + o("Ghi chú", "<input class='klt-o' data-f='GhiChu' value='" + E(d.GhiChu || "") + "'>"), "Lưu");
                h.progress(function ($h, xong) { var x = lay($h); x.Loai = loai; x.ChaId = cha || null; x.Id = d.Id || null; ghi("KHO_LUU", x).then(function () { bao(true, "Đã lưu."); xong(); ve(); }, function (m) { bao(false, m); }); });
            }
            $t.on("click", ".klt-them", function () { form($(this).data("loai"), $(this).data("cha")); });
            $t.on("click", ".klt-sua", function () { var id = $(this).data("id"), d = DM.kho.filter(function (k) { return k.Id === id; })[0]; if (d) form(d.Loai, d.ChaId, d); });
            $t.on("click", ".klt-xoa", function () { var id = $(this).data("id"); if (!confirm("Xoá vị trí này?")) return; ghi("KHO_XOA", { Id: id }).then(function () { bao(true, "Đã xoá."); ve(); }, function (m) { bao(false, m); }); });
            $t.on("click", ".klt-xem", function (e) { e.preventDefault(); var id = $(this).data("id"); muc = "hoso"; $r.find(".hsc-tab-nut").removeClass("on"); veHoSo({ ViTriId: id }); });
        }

        /* ---------- 6. Danh mục phông ---------- */
        function vePhong() {
            $t.html("<div class='hsc-thanh'><b class='klt-tieu'>Phông lưu trữ</b><span class='hsc-gian'></span>" + (SUA() ? "<button type='button' class='hsc-nut klt-them'><i class='fas fa-plus'></i>Thêm phông</button>" : "") + "</div><div class='klt-luoi'></div>");
            var g = luoi($t.find(".klt-luoi"), [
                { field: "Ma", title: "Mã phông", width: 130 }, { field: "Ten", title: "Tên phông", width: 280 },
                { title: "Thời gian tài liệu", width: 150, template: function (d) { return d.ThoiGianTu || d.ThoiGianDen ? (d.ThoiGianTu || "…") + " – " + (d.ThoiGianDen || "nay") : ""; } },
                { field: "SoHoSo", title: "Số hồ sơ", width: 100, attributes: { "class": "text-right" }, template: function (d) { return d.SoHoSo ? "<a href='#' class='klt-xem' data-id='" + d.Id + "'>" + d.SoHoSo + "</a>" : "0"; } },
                { field: "MoTa", title: "Mô tả" },
                { title: "Thao tác", width: 96, attributes: { "class": "hsc-tt" }, template: function (d) { return SUA() ? "<button type='button' class='hsc-tt-nut klt-sua' data-id='" + d.Id + "' title='Sửa' aria-label='Sửa'><i class='fas fa-pen'></i></button><button type='button' class='hsc-tt-nut klt-xoa' data-id='" + d.Id + "' title='Xoá' aria-label='Xoá'><i class='fas fa-trash'></i></button>" : ""; } }
            ], { gian: ["MoTa", 200] });
            g.dataSource.data(DM.phong);
            function form(d) {
                d = d || {};
                var h = hop(d.Id ? "Sửa phông" : "Thêm phông", o("Mã phông", "<input class='klt-o' data-f='Ma' value='" + E(d.Ma || "") + "'>") + o("Tên phông", "<input class='klt-o' data-f='Ten' value='" + E(d.Ten || "") + "'>") +
                    o("Tài liệu từ năm", "<input type='number' class='klt-o' data-f='ThoiGianTu' value='" + E(d.ThoiGianTu || "") + "'>") + o("Đến năm (trống = nay)", "<input type='number' class='klt-o' data-f='ThoiGianDen' value='" + E(d.ThoiGianDen || "") + "'>") +
                    o("Mô tả", "<textarea class='klt-o' data-f='MoTa' rows='2'>" + E(d.MoTa || "") + "</textarea>", true), "Lưu");
                h.progress(function ($h, xong) { var x = lay($h); x.Id = d.Id || null; ghi("PHONG_LUU", x).then(function () { bao(true, "Đã lưu phông."); xong(); ve(); }, function (m) { bao(false, m); }); });
            }
            $t.on("click", ".klt-them", function () { form(); });
            $t.on("click", ".klt-sua", function () { var id = $(this).data("id"); form(DM.phong.filter(function (p) { return p.Id === id; })[0]); });
            $t.on("click", ".klt-xoa", function () { var id = $(this).data("id"); if (!confirm("Xoá phông này?")) return; ghi("PHONG_XOA", { Id: id }).then(function () { bao(true, "Đã xoá."); ve(); }, function (m) { bao(false, m); }); });
            $t.on("click", ".klt-xem", function (e) { e.preventDefault(); muc = "hoso"; $r.find(".hsc-tab-nut").removeClass("on"); veHoSo({ PhongId: $(this).data("id") }); });
        }

        /* ---------- 7. Khai thác tài liệu (mượn / trả) ---------- */
        function veKhaiThac() {
            var t = DM.tong;
            $t.html("<div class='klt-the nho'><div class='klt-o1'><small>Đang mượn</small><b>" + (t.DangMuon || 0) + "</b></div><div class='klt-o1 " + (t.QuaHanTra ? "is-tre" : "") + "'><small>Quá hạn trả</small><b>" + (t.QuaHanTra || 0) + "</b></div><div class='klt-o1'><small>Hồ sơ đang lưu</small><b>" + (t.SoHoSo || 0) + "</b></div></div>" +
                "<div class='hsc-thanh'><b class='klt-tieu'>Phiếu mượn tài liệu</b><span class='hsc-gian'></span>" + (SUA() ? "<button type='button' class='hsc-nut klt-lap'><i class='fas fa-hand-holding'></i>Lập phiếu mượn</button>" : "") + "</div><div class='klt-luoi'></div>");
            vePhieu("MUON", $t.find(".klt-luoi"), [
                { title: "Hẹn trả / đã trả", width: 140, template: function (d) { return d.NgayTra ? "Đã trả " + ngay(d.NgayTra) : (d.HenTra ? "<span class='" + (d.QuaHan ? "is-tre" : "") + "'>Hẹn " + ngay(d.HenTra) + (d.QuaHan ? " · quá hạn" : "") + "</span>" : "Chưa trả"); } },
                { title: "Thao tác", width: 100, attributes: { "class": "hsc-tt" }, template: function (d) { return SUA() && !d.NgayTra ? "<button type='button' class='hsc-tt-nut klt-tra' data-id='" + d.Id + "' title='Ghi nhận đã trả' aria-label='Trả'><i class='fas fa-undo'></i></button>" : ""; } }
            ]);
            $t.on("click", ".klt-tra", function () { var id = $(this).data("id"); if (!confirm("Ghi nhận đã trả đủ hồ sơ của phiếu này?")) return; ghi("TRA", { PhieuId: id }).then(function () { bao(true, "Đã trả — hồ sơ về kho."); ve(); }, function (m) { bao(false, m); }); });
            $t.find(".klt-lap").on("click", function () {
                var h = hop("Lập phiếu mượn tài liệu", o("Người mượn", "<select class='klt-nguoi' data-f='NguoiMuonId'><option value=''>— Chọn người mượn —</option></select>") +
                    o("Ngày mượn", "<input type='date' class='klt-o' data-f='Ngay' value='" + iso(new Date()) + "'>") + o("Hẹn trả", "<input type='date' class='klt-o' data-f='HenTra' value='" + iso(new Date(Date.now() + 7 * 864e5)) + "'>") +
                    o("Mục đích khai thác", "<input class='klt-o' data-f='MucDich' placeholder='Tra cứu, sao chụp, nghiên cứu…'>", true) +
                    "<div class='klt-tieu2'>Hồ sơ đang lưu <small>(tích để mượn)</small><input type='search' class='klt-o klt-loc' placeholder='Lọc mã, tiêu đề…' aria-label='Lọc hồ sơ'></div><div class='klt-nguon'>Đang tải…</div>", "Cho mượn", true);
                var $h = h.$h, sel = $h.find("select.klt-nguoi")[0];
                if (window.sbNguoiDep) window.sbNguoiDep(sel, { rong: "— Chọn người mượn —" });
                doc("HOSO", { TrangThai: "LUU" }).then(function (B) {
                    var ds = B[0] || [];
                    $h.find(".klt-nguon").html(ds.length ? "<table class='klt-bang'><thead><tr><th></th><th>Mã</th><th>Tiêu đề</th><th>Vị trí</th></tr></thead><tbody>" + ds.map(function (x) {
                        return "<tr data-tim='" + E(boDau(x.MaHoSo + " " + x.TieuDe + " " + (x.ViTri || ""))) + "'><td><input type='checkbox' class='klt-chon' value='" + x.Id + "'></td><td>" + E(x.MaHoSo) + "</td><td>" + E(x.TieuDe) + "</td><td>" + E(x.ViTri || "") + "</td></tr>"; }).join("") + "</tbody></table>"
                        : "<div class='hsc-nho'>Không có hồ sơ đang lưu.</div>");
                }, function (m) { $h.find(".klt-nguon").html("<div class='klt-loi'>" + E(m) + "</div>"); });
                $h.on("input", ".klt-loc", function () { var q = boDau(this.value).trim(); $h.find(".klt-nguon tbody tr").each(function () { $(this).toggle(!q || String($(this).data("tim")).indexOf(q) >= 0); }); });
                h.progress(function ($h, xong) {
                    var k = $(sel).data("kendoDropDownList"), p = { NguoiMuonId: k ? k.value() : $(sel).val(), Ngay: $h.find("[data-f=Ngay]").val(), HenTra: $h.find("[data-f=HenTra]").val(), MucDich: $h.find("[data-f=MucDich]").val() };
                    var ids = $h.find(".klt-chon:checked").map(function () { return this.value; }).get();
                    if (!p.NguoiMuonId) { bao(false, "Chọn người mượn."); return; }
                    if (!ids.length) { bao(false, "Tích ít nhất một hồ sơ."); return; }
                    ghi("MUON", { Phieu: p, HoSoIds: ids }).then(function (B) { var k2 = (B[0] || [])[0] || {}; bao(true, "Đã lập phiếu mượn " + (k2.SoPhieu || "") + " — " + ids.length + " hồ sơ."); xong(); ve(); }, function (m) { bao(false, m); });
                });
            });
        }
        ve();
    }
    window.SBKhoLuuTru = { mount: mount };
})();
