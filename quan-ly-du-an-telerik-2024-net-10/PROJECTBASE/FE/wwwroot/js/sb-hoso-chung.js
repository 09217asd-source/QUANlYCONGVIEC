/* sb-hoso-chung.js (04/12/2026) — HỒ SƠ CHUNG 5 tab (hình Drive nhóm 5). window.SBHoSoChung.mount(sel, tab, duAnId)
   Dữ liệu: POST /HoSoDuAn/HscApi {Json:{Tab, DuAnId, TuNgay, DenNgay, TextSearch}} → sp_DUAN_HoSoChung (chỉ đọc).
   Lưới Kendo (lấp đầy, cột thao tác ghim phải), ô chọn → «Xuất hồ sơ» (Excel các dòng chọn; không chọn = cả danh sách).
   Tìm từ khoá: thanh Tìm đầu trang (sb-timchung nhận ô #TextSearch ẩn). Màu theo theme-*. */
(function () {
    if (window.SBHoSoChung) return;
    var TAB = [
        { k: "MAU", t: "Hồ sơ mẫu chung", i: "fa-copy" },
        { k: "DUAN", t: "Hồ sơ dự án", i: "fa-folder-open" },
        { k: "DANGQT", t: "Hồ sơ đang quyết toán", i: "fa-file-signature", d: "DangQT" },
        { k: "DAQT", t: "Hồ sơ đã quyết toán", i: "fa-file-check", d: "DaQT" },
        { k: "LUUTRU", t: "Hồ sơ lưu trữ", i: "fa-archive", d: "LuuTru" },
        // 05/12/2026 — mọi TỆP của mọi chức năng (công việc, dự án, văn bản, tài chính, tạm ứng, chấm công, tài sản, CCCD, biểu mẫu…): xem, tải, mở chức năng gốc (window.sbTep toanBo)
        { k: "TEP", t: "Tất cả tệp", i: "fa-paperclip" }
    ];
    // màn gốc để sửa / thêm (Thao tác › Mở)
    function lienKet(x) {
        var da = x.DuAnId ? "?duAnId=" + encodeURIComponent(x.DuAnId) : "";
        switch (x.Nguon) {
            case "VANBAN": return "/QuanLyVanBanDen/Index";
            case "HOSODUAN": return "/HoSoDuAn/Index";
            case "HOSOMAU": return "/HoSoMau/Index";
            case "BIEUMAU": case "MAUQT": return "/HoSoDuAn/QuyetToan";
            default: return "/HoSoDuAn/QuyetToan" + da;   // phiếu quyết toán của dự án — có bảng «nguồn» pháp lý / hợp đồng / phụ lục / nghiệm thu
        }
    }
    function E(s) { return s == null ? "" : String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function iso(d) { return d ? kendo.toString(d, "yyyy-MM-dd") : null; }
    function khoang(k) {
        var h = new Date(), y = h.getFullYear(), m = h.getMonth();
        if (k === "thang") return [new Date(y, m, 1), new Date(y, m + 1, 0)];
        if (k === "quy") { var q = Math.floor(m / 3) * 3; return [new Date(y, q, 1), new Date(y, q + 3, 0)]; }
        if (k === "nam") return [new Date(y, 0, 1), new Date(y, 11, 31)];
        if (k === "6thang") return [new Date(y, m - 5, 1), new Date(y, m + 1, 0)];
        return [null, null];
    }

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
    /* 11/12/2026 — «Mô tả smartbee» 2.4 Kho lưu trữ hồ sơ: HẠN SỬ DỤNG (bảng riêng DUAN_HOSO_HAN qua /HoSoDuAn/LtApi/hsc-han-doc|ghi, ghép theo Nguon + Id),
       lọc theo dự án (từ dữ liệu đã nạp) + lọc theo hạn, «Đặt hạn» hàng loạt (quyền Cập nhật «Hồ sơ dự án»), lịch sử + phục hồi theo lần. Tab mẫu / tệp không có hạn. */
    var NGUON_HAN = { VANBAN: 1, HOSODUAN: 1, PHAPLY: 1, HOPDONG: 1, PHULUC: 1, NGHIEMTHU: 1, HSQT: 1 };
    function hanApi(lenh, thaoTac, json) {
        return $.ajax({ url: "/HoSoDuAn/LtApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify({ ThaoTac: thaoTac, Json: JSON.stringify(json || {}) }) });
    }
    function homNay() { var d = new Date(); d.setHours(0, 0, 0, 0); return d; }
    function mucHan(x) {   // het | sap | con | vv | "" (chưa đặt)
        if (x.VinhVien) return "vv"; if (!x.HanSuDung) return "";
        var n = Math.round((x.HanSuDung - homNay()) / 864e5); return n < 0 ? "het" : n <= 30 ? "sap" : "con";
    }
    function mount(sel, tab0, duAnId) {
        var SUA = window.HSC_SUA === true;
        var $r = $(sel), tab = String(tab0 || "DUAN").toUpperCase(), tatCa = [];
        if (!TAB.some(function (x) { return x.k === tab; })) tab = "DUAN";
        $r.html(
            "<div class='hsc-tab' role='tablist'>" + TAB.map(function (x) {
                return "<button type='button' role='tab' class='hsc-tab-nut' data-k='" + x.k + "'><i class='fas " + x.i + "' aria-hidden='true'></i>" + x.t + (x.d ? "<b class='hsc-dem' data-d='" + x.d + "'></b>" : "") + "</button>";
            }).join("") + "</div>" +
            "<div class='hsc-thanh'>" +
                "<button type='button' class='hsc-nut hsc-xuat'><i class='fas fa-file-download' aria-hidden='true'></i>Xuất hồ sơ<span class='hsc-xuat-so'></span></button>" +
                (SUA ? "<button type='button' class='hsc-nut hsc-dathan' title='Đặt hạn sử dụng cho các hồ sơ đã chọn'><i class='fas fa-hourglass-half' aria-hidden='true'></i>Đặt hạn<span class='hsc-dathan-so'></span></button>" : "") +
                "<a class='hsc-nut' href='/HoSoDuAn/KhoLuuTru' title='Phông · giao nộp · huỷ · kho · khai thác'><i class='fas fa-warehouse' aria-hidden='true'></i>Kho lưu trữ</a>" +
                "<span class='hsc-gian'></span>" +
                (duAnId ? "" : "<select class='hsc-duan' aria-label='Dự án'></select>") +
                "<select class='hsc-hanloc' aria-label='Lọc theo hạn sử dụng'><option value=''>Hạn sử dụng: tất cả</option><option value='het'>Đã hết hạn</option><option value='sap'>Sắp hết hạn (≤ 30 ngày)</option><option value='con'>Còn hạn / vĩnh viễn</option><option value='chua'>Chưa đặt hạn</option></select>" +
                "<select class='hsc-khoang' aria-label='Khoảng ngày'><option value=''>Từ ngày – Đến ngày: tất cả</option><option value='thang'>Tháng này</option><option value='quy'>Quý này</option><option value='6thang'>6 tháng gần đây</option><option value='nam'>Năm nay</option><option value='tuy'>Tuỳ chọn…</option></select>" +
                "<input class='hsc-tu' aria-label='Từ ngày' /><input class='hsc-den' aria-label='Đến ngày' />" +
                "<input id='TextSearch' type='search' class='hsc-tim' placeholder='Tìm số ký hiệu, trích yếu, nơi gửi, dự án…' aria-label='Tìm hồ sơ' autocomplete='off' />" +
            "</div>" +
            "<div class='hsc-tt'></div><div class='hsc-ghi'></div><div class='hsc-luoi'></div><div class='hsc-tep' hidden></div>");
        var tepDa = false;
        // site.js (định nghĩa window.sbTep) nạp cuối trang → chờ trang sẵn sàng rồi mới dựng
        function napTep() {
            if (tepDa) return;
            if (typeof window.sbTep !== "function") { if (!napTep.cho) { napTep.cho = 1; $(function () { setTimeout(napTep, 0); }); } else $r.find(".hsc-tep").html("<p class='ln-trong'>Không nạp được bộ xem tệp, hãy tải lại trang.</p>"); return; }
            tepDa = true; var pvU = (/[?&]pv=(toi|chia|dachia|tat)\b/.exec(location.search) || [])[1]; window.sbTep($r.find(".hsc-tep"), { toanBo: true, duAnId: duAnId || null, pv: pvU ? (pvU === "tat" ? "" : pvU) : null, sh: /[?&]sh=1\b/.test(location.search), dt: (/[?&]dt=([0-9a-f-]{36})/i.exec(location.search) || [])[1] || null });   // 06/12: ?dt=<Id bản ghi> — mở từ 📎 trên lưới màn gốc   // 05/12: ?pv=chia từ thông báo chia sẻ
        }

        var tu = $r.find(".hsc-tu").kendoDatePicker({ format: "dd/MM/yyyy", change: nap }).data("kendoDatePicker");
        var den = $r.find(".hsc-den").kendoDatePicker({ format: "dd/MM/yyyy", change: nap }).data("kendoDatePicker");
        $r.find(".hsc-khoang").kendoDropDownList({ change: function () {
            var v = this.value(); if (v === "tuy") { tu.open(); return; }
            var k = khoang(v); tu.value(k[0]); den.value(k[1]); nap();
        } });

        var grid = $r.find(".hsc-luoi").kendoGrid({
            dataSource: { data: [], pageSize: 50, schema: { model: { id: "Id", fields: { NgayVanBan: { type: "date" }, NgayDen: { type: "date" }, HanSuDung: { type: "date" } } } } },
            height: Math.max(420, $(window).height() - 300), sortable: true, resizable: true, pageable: { pageSizes: [20, 50, 100, "all"], messages: { display: "{0}–{1} / {2} hồ sơ", empty: "Không có hồ sơ", itemsPerPage: "dòng / trang", allPages: "Tất cả" } },
            persistSelection: true, noRecords: { template: "Không có hồ sơ theo điều kiện lọc." },
            change: function () { var n = this.selectedKeyNames().length; $r.find(".hsc-xuat-so, .hsc-dathan-so").text(n ? " (" + n + ")" : ""); },
            columns: [
                { selectable: true, width: 44 },
                { field: "SoKyHieu", title: "Số, ký hiệu văn bản", width: 150, template: function (d) { return E(d.SoKyHieu || "—"); } },
                { field: "NgayVanBan", title: "Ngày tháng văn bản", width: 120, format: "{0:dd/MM/yyyy}", attributes: { "class": "text-center" } },
                { field: "NgayDen", title: "Ngày đến", width: 105, format: "{0:dd/MM/yyyy}", attributes: { "class": "text-center" } },
                { field: "SoDen", title: "Số đến", width: 85, template: function (d) { return E(d.SoDen || ""); } },
                { field: "LoaiVanBan", title: "Loại văn bản", width: 150, template: function (d) { return E(d.LoaiVanBan || "") + "<div class='hsc-nho'>" + E(d.TenNguon || "") + "</div>"; } },
                { field: "TrichYeu", title: "Trích yếu nội dung văn bản", width: 300, template: function (d) {
                    return "<div class='hsc-ty'>" + E(d.TrichYeu || "") + "</div>" + (d.MaDuAn || d.TenDuAn ? "<div class='hsc-nho'><i class='fas fa-project-diagram'></i> " + E((d.MaDuAn ? d.MaDuAn + " — " : "") + (d.TenDuAn || "")) + "</div>" : "") + (d.PhienBan ? "<div class='hsc-nho'>Phiên bản " + E(d.PhienBan) + "</div>" : "");
                } },
                { field: "NoiGui", title: "Nơi gửi", width: 170, template: function (d) { return E(d.NoiGui || ""); } },
                { field: "HanSuDung", title: "Hạn sử dụng", width: 132, attributes: { "class": "hsc-han-o" }, template: function (d) {
                    if (!NGUON_HAN[d.Nguon]) return "";
                    var m = mucHan(d), nhan = m === "vv" ? "Vĩnh viễn" : d.HanSuDung ? kendo.toString(d.HanSuDung, "dd/MM/yyyy") : (SUA ? "＋ Đặt hạn" : "—");
                    var phu = m === "het" ? "Đã hết hạn" : m === "sap" ? "Còn " + Math.max(0, Math.round((d.HanSuDung - homNay()) / 864e5)) + " ngày" : "";
                    return "<button type='button' class='hsc-han hsc-han--" + (m || "chua") + "' title='" + E(d.HanGhiChu ? "Ghi chú: " + d.HanGhiChu : SUA ? "Đặt / sửa hạn · lịch sử" : "Lịch sử hạn") + "'>" + E(nhan) + (phu ? "<small>" + phu + "</small>" : "") + "</button>";
                } },
                { title: "Thao tác", width: 104, attributes: { "class": "hsc-tt" }, headerAttributes: { "class": "hsc-tt" }, template: function (d) {
                    return "<a class='hsc-tt-nut' href='" + lienKet(d) + "' title='Mở màn gốc để xem / sửa' aria-label='Mở'><i class='fas fa-external-link-alt'></i></a>" +
                        (d.Url ? "<a class='hsc-tt-nut' href='" + E(d.Url) + "' target='_blank' rel='noopener' title='Tải tệp" + (d.SoTep > 1 ? " (" + d.SoTep + " tệp)" : "") + "' aria-label='Tải tệp'><i class='fas fa-arrow-alt-circle-down'></i></a>" : (d.SoTep ? "<span class='hsc-nho' title='Số tệp đính kèm'>" + d.SoTep + " tệp</span>" : ""));
                } }
            ]
            , sbKhongGhim: true   // ghim cột thao tác bằng CSS riêng (.hsc-tt), không để hook chung đổi thứ tự cột
        }).data("kendoGrid");
        vuaCot(grid, "TrichYeu", 300);
        if (!duAnId) $r.find("select.hsc-duan").kendoDropDownList({ dataTextField: "t", dataValueField: "v", dataSource: [{ v: "", t: "Tất cả dự án" }], filter: "contains", change: function () { locHien(); veTomTat(); } });
        $r.find("select.hsc-hanloc").kendoDropDownList({ change: locHien });

        function nap() {
            $r.find(".hsc-tab-nut").each(function () { var on = $(this).data("k") === tab; $(this).toggleClass("on", on).attr("aria-selected", on); if (on) { var hang = this.parentNode; if (hang && hang.scrollWidth > hang.clientWidth) hang.scrollLeft = Math.max(0, this.offsetLeft - hang.offsetLeft - (hang.clientWidth - this.offsetWidth) / 2); } /* 05/12: chỉ cuộn HÀNG TAB — scrollIntoView cuộn ngang cả khung trang, che mép trái */ });
            $r.find(".hsc-ghi").html(ghiChu(tab)); $r.find(".hsc-tt").empty();
            var laTep = tab === "TEP";
            $r.find(".hsc-thanh").toggle(!laTep); grid.wrapper.toggle(!laTep); $r.find(".hsc-tep").prop("hidden", !laTep);
            var laMau = tab === "MAU"; if (laMau) grid.hideColumn("HanSuDung"); else grid.showColumn("HanSuDung");   // 11/12: hồ sơ mẫu không có hạn
            $r.find(".hsc-dathan").toggle(!laMau); var hl = $r.find("select.hsc-hanloc").data("kendoDropDownList"); if (hl) { hl.wrapper.toggle(!laMau); if (laMau) hl.value(""); }
            if (laTep) {
                napTep();
                return;
            }
            kendo.ui.progress($r.find(".hsc-luoi"), true);
            $.ajax({ url: "/HoSoDuAn/HscApi", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json",
                data: JSON.stringify({ Json: JSON.stringify({ Tab: tab, DuAnId: duAnId || null, TuNgay: iso(tu.value()), DenNgay: iso(den.value()), TextSearch: $r.find("#TextSearch").val() || "" }) }) })
                .done(function (r) {
                    if (!r || !r.IsSuccess) { grid.dataSource.data([]); $r.find(".hsc-ghi").html("<span class='hsc-loi'>" + E((r && r.Message) || "Không tải được hồ sơ.") + "</span>"); return; }
                    var B = (r.Data && r.Data.B) || [], d = (B[1] || [])[0] || {};
                    var ngayIso = function (v) { return v ? kendo.parseDate(String(v).slice(0, 10), "yyyy-MM-dd") : null; };   // máy chủ trả "yyyy-MM-dd" → Date để định dạng dd/MM/yyyy
                    tatCa = (B[0] || []).map(function (x) { x.NgayVanBan = ngayIso(x.NgayVanBan); x.NgayDen = ngayIso(x.NgayDen); x.HanSuDung = null; x.VinhVien = false; x.HanGhiChu = null; return x; });
                    grid.clearSelection(); $r.find(".hsc-xuat-so, .hsc-dathan-so").text(""); veDuAn(); locHien();
                    if (tab !== "MAU") napHan();
                    $r.find(".hsc-dem").each(function () { var n = d[$(this).data("d")]; $(this).text(n ? n : "").toggle(!!n); });
                })
                .fail(function () { $r.find(".hsc-ghi").html("<span class='hsc-loi'>Mất kết nối máy chủ.</span>"); })
                .always(function () { kendo.ui.progress($r.find(".hsc-luoi"), false); });
        }
        // hạn sử dụng: nạp một lần theo dự án đang lọc rồi ghép vào dòng
        function napHan() {
            var nap0 = tatCa;
            hanApi("hsc-han-doc", "DS", { DuAnId: duAnId || null }).done(function (r) {
                if (nap0 !== tatCa || !r || !r.IsSuccess) return;
                var m = {}; (((r.Data || {}).B || [])[0] || []).forEach(function (h) { m[h.Nguon + "|" + String(h.Id).toLowerCase()] = h; });
                tatCa.forEach(function (x) { var h = m[x.Nguon + "|" + String(x.Id).toLowerCase()]; if (h) { x.HanSuDung = h.HanSuDung ? kendo.parseDate(String(h.HanSuDung).slice(0, 10), "yyyy-MM-dd") : null; x.VinhVien = !!h.VinhVien; x.HanGhiChu = h.GhiChu || null; } });
                locHien(); veTomTat();
            });
        }
        // 12/12/2026 Thống nhất thiết kế Đợt 2: thẻ tóm tắt hạn sử dụng (SBTomTat — site.js) theo dự án đang lọc; bấm thẻ = lọc theo hạn tại máy
        function veTomTat() {
            if (!window.SBTomTat) return;
            var $tt = $r.find(".hsc-tt"); if (tab === "MAU" || tab === "TEP") { $tt.empty(); return; }
            var da = ($r.find("select.hsc-duan").data("kendoDropDownList") || { value: function () { return ""; } }).value(), d = { het: 0, sap: 0, chua: 0 };
            tatCa.forEach(function (x) { if ((da && x.DuAnId !== da) || !NGUON_HAN[x.Nguon]) return; var m = mucHan(x); if (m === "het") d.het++; else if (m === "sap") d.sap++; else if (!m) d.chua++; });
            var loc = function (v) { return function () { var hl = $r.find("select.hsc-hanloc").data("kendoDropDownList"); if (hl) { hl.value(v); locHien(); } }; };
            SBTomTat.ve($tt, [{ so: d.het, nhan: "hồ sơ đã hết hạn", muc: "bad", icon: "calendar-times", onClick: loc("het") },
                { so: d.sap, nhan: "sắp hết hạn (≤ 30 ngày)", muc: "warn", icon: "hourglass-half", onClick: loc("sap") },
                { so: d.chua, nhan: "chưa đặt hạn", muc: "", icon: "question-circle", onClick: loc("chua") }]);
        }
        // lọc tại máy: dự án + hạn (dữ liệu đã nạp, không gọi lại máy chủ)
        function veDuAn() {
            var dd = $r.find("select.hsc-duan").data("kendoDropDownList"); if (!dd) return;
            var cu = dd.value(), m = {}, ds = [{ v: "", t: "Tất cả dự án" }];
            tatCa.forEach(function (x) { if (x.DuAnId && !m[x.DuAnId]) { m[x.DuAnId] = 1; ds.push({ v: x.DuAnId, t: (x.MaDuAn ? x.MaDuAn + " — " : "") + (x.TenDuAn || "") }); } });
            ds = ds.slice(0, 1).concat(ds.slice(1).sort(function (a, b) { return a.t.localeCompare(b.t, "vi"); }));
            dd.setDataSource(ds); dd.value(m[cu] ? cu : "");
        }
        function locHien() {
            var da = ($r.find("select.hsc-duan").data("kendoDropDownList") || { value: function () { return ""; } }).value(), h = $r.find("select.hsc-hanloc").data("kendoDropDownList").value();
            grid.dataSource.data(tatCa.filter(function (x) {
                if (da && x.DuAnId !== da) return false; if (!h) return true;
                var m = NGUON_HAN[x.Nguon] ? mucHan(x) : null; if (m === null) return false;
                return h === "het" ? m === "het" : h === "sap" ? m === "sap" : h === "con" ? (m === "con" || m === "vv") : m === "";
            }));
        }
        // khung Đặt hạn (một hoặc nhiều hồ sơ) + lịch sử / phục hồi khi một hồ sơ
        function moHan(ds) {
            ds = ds.filter(function (x) { return NGUON_HAN[x.Nguon]; });
            if (!ds.length) { (window.showErrorNotify || alert)("Chọn hồ sơ gắn dự án để đặt hạn (hồ sơ mẫu không có hạn)."); return; }
            var mot = ds.length === 1 ? ds[0] : null;
            var $n = $("<div class='hsc-hk-nen' role='dialog' aria-modal='true' aria-label='Hạn sử dụng hồ sơ'><div class='hsc-hk'>" +
                "<div class='hsc-hk-dau'><b>" + (mot ? "Hạn sử dụng hồ sơ" : "Đặt hạn cho " + ds.length + " hồ sơ") + "</b><button type='button' class='hsc-hk-tat' aria-label='Đóng'>✕</button></div>" +
                "<div class='hsc-hk-ten'>" + (mot ? E((mot.SoKyHieu ? mot.SoKyHieu + " · " : "") + (mot.TrichYeu || mot.LoaiVanBan || "")) + "<div class='hsc-nho'>" + E((mot.MaDuAn || "") + " · " + (mot.TenNguon || "")) + "</div>" : "Giá trị mới áp cho mọi hồ sơ đã chọn.") + "</div>" +
                (SUA ? "<div class='hsc-hk-o'><label>Hạn sử dụng<input class='hsc-hk-ngay' /></label><label class='hsc-hk-vv'><input type='checkbox' class='hsc-hk-vvo' /> Vĩnh viễn</label></div>" +
                    "<label class='hsc-hk-gc'>Ghi chú<input type='text' class='k-textbox hsc-hk-gco' maxlength='500' placeholder='VD: gia hạn theo phụ lục 02' /></label>" +
                    "<div class='hsc-hk-nhanh'>" + [["+6 tháng", 6], ["+1 năm", 12], ["+2 năm", 24], ["+5 năm", 60]].map(function (a) { return "<button type='button' class='hsc-nut' data-th='" + a[1] + "'>" + a[0] + "</button>"; }).join("") + "<button type='button' class='hsc-nut' data-th='0'>Bỏ hạn</button></div>" : "") +
                (mot ? "<div class='hsc-hk-ls'><div class='hsc-nho'>Đang tải lịch sử…</div></div>" : "") +
                "<div class='hsc-hk-chan'><button type='button' class='hsc-nut hsc-hk-tat'>Đóng</button>" + (SUA ? "<button type='button' class='hsc-nut hsc-hk-luu'><i class='fas fa-save' aria-hidden='true'></i>Lưu</button>" : "") + "</div>" +
                "</div></div>").appendTo("body");
            function dong() { $(document).off("keydown.hsck"); $n.remove(); }
            $n.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".hsc-hk-tat", dong);
            $(document).on("keydown.hsck", function (e) { if (e.key === "Escape") dong(); });
            var dp = SUA ? $n.find(".hsc-hk-ngay").kendoDatePicker({ format: "dd/MM/yyyy" }).data("kendoDatePicker") : null;
            if (mot && SUA) { dp.value(mot.HanSuDung); $n.find(".hsc-hk-vvo").prop("checked", !!mot.VinhVien); $n.find(".hsc-hk-gco").val(mot.HanGhiChu || ""); }
            function vv() { var on = $n.find(".hsc-hk-vvo").prop("checked"); if (dp) dp.enable(!on); }
            $n.on("change", ".hsc-hk-vvo", vv); vv();
            $n.on("click", "[data-th]", function () {
                var th = +$(this).data("th"); $n.find(".hsc-hk-vvo").prop("checked", false); vv();
                if (!th) { dp.value(null); return; }
                var g = (mot && mot.HanSuDung) || homNay(), d = new Date(g); d.setMonth(d.getMonth() + th); dp.value(d);
            });
            $n.on("click", ".hsc-hk-luu", function () {
                var $b = $(this).prop("disabled", true), vvOn = $n.find(".hsc-hk-vvo").prop("checked"), ngay = vvOn ? null : dp.value(), gc = $.trim($n.find(".hsc-hk-gco").val());
                hanApi("hsc-han-ghi", "LUU", { Ds: ds.map(function (x) { return { Nguon: x.Nguon, Id: x.Id, DuAnId: x.DuAnId, HanSuDung: ngay ? kendo.toString(ngay, "yyyy-MM-dd") : "", VinhVien: vvOn ? 1 : 0, GhiChu: gc }; }) })
                    .done(function (r) {
                        if (!r || !r.IsSuccess) { (window.showErrorNotify || alert)((r && r.Message) || "Không lưu được."); $b.prop("disabled", false); return; }
                        ds.forEach(function (x) { x.HanSuDung = ngay; x.VinhVien = vvOn; x.HanGhiChu = gc || null; });
                        (window.showSuccessNotify || function () { })("Đã lưu hạn sử dụng " + ds.length + " hồ sơ."); dong(); grid.clearSelection(); locHien();
                    })
                    .fail(function () { (window.showErrorNotify || alert)("Mất kết nối máy chủ."); $b.prop("disabled", false); });
            });
            if (mot) hanApi("hsc-han-doc", "LS", { Nguon: mot.Nguon, Id: mot.Id }).done(function (r) {
                var L = ((((r || {}).Data || {}).B || [])[0]) || [], $l = $n.find(".hsc-hk-ls");
                function gt(h, v, gc) { return (v ? "Vĩnh viễn" : h ? kendo.toString(kendo.parseDate(String(h).slice(0, 10), "yyyy-MM-dd"), "dd/MM/yyyy") : "chưa đặt") + (gc ? " · " + gc : ""); }
                if (!L.length) { $l.html("<div class='hsc-nho'>Chưa có lịch sử thay đổi hạn.</div>"); return; }
                $l.html("<b>Lịch sử</b>" + L.map(function (x) {
                    return "<div class='hsc-hk-lsd'><span>" + E(kendo.toString(kendo.parseDate(x.Ngay), "dd/MM/yyyy HH:mm") + " · " + (x.Nguoi || "") + (x.ThaoTac === "PHUCHOI" ? " · phục hồi" : "")) + "<br>" + E(gt(x.TruocHan, x.TruocVinhVien, x.TruocGhiChu)) + " → <b>" + E(gt(x.SauHan, x.SauVinhVien, x.SauGhiChu)) + "</b></span>" +
                        (SUA ? "<button type='button' class='hsc-nut hsc-hk-ph' data-lo='" + E(x.Lo) + "' title='Đưa mọi hồ sơ của lần lưu này về giá trị trước'>Phục hồi</button>" : "") + "</div>";
                }).join(""));
            });
            $n.on("click", ".hsc-hk-ph", function () {
                if (!confirm("Phục hồi lần lưu này? Mọi hồ sơ trong lần đó trở về hạn trước khi lưu.")) return;
                hanApi("hsc-han-ghi", "PHUCHOI", { Lo: $(this).data("lo") }).done(function (r) {
                    if (!r || !r.IsSuccess) { (window.showErrorNotify || alert)((r && r.Message) || "Không phục hồi được."); return; }
                    (window.showSuccessNotify || function () { })("Đã phục hồi."); dong(); napHan();
                });
            });
            setTimeout(function () { $n.find(".hsc-hk-luu, .hsc-hk-tat").last().focus(); }, 0);
        }
        $r.on("click", ".hsc-han", function () {   // dòng lưới là bản sao (ObservableObject) → lấy dòng gốc trong tatCa để giữ giá trị khi lọc lại
            var d = grid.dataItem($(this).closest("tr")); if (!d) return;
            var g = tatCa.filter(function (x) { return x.Nguon === d.Nguon && String(x.Id) === String(d.Id); })[0]; moHan([g || d]);
        });
        $r.on("click", ".hsc-dathan", function () {
            var ids = grid.selectedKeyNames(); if (!ids.length) { (window.showErrorNotify || alert)("Tick chọn hồ sơ cần đặt hạn trước (ô đầu dòng)."); return; }
            moHan(tatCa.filter(function (x) { return ids.indexOf(String(x.Id)) >= 0; }));
        });
        function ghiChu(k) {
            return {
                MAU: "Biểu mẫu dùng chung, danh mục hồ sơ quyết toán và loại hồ sơ mẫu nghiệp vụ.",
                DUAN: "Mọi hồ sơ gắn dự án: văn bản, hồ sơ dự án, pháp lý, hợp đồng, phụ lục, biên bản nghiệm thu.",
                DANGQT: "Hồ sơ «đã nộp» trên phiếu giao nhận quyết toán đang lập / đã giao.",
                DAQT: "Hồ sơ «đã nộp» của dự án đã có quyết định phê duyệt quyết toán.",
                TEP: "Mọi tệp đính kèm của các chức năng — công việc, yêu cầu, hồ sơ dự án, văn bản, chi phí, phiếu thu/chi, tạm ứng, đề nghị thanh toán, đề xuất mua hàng, chứng từ, chấm công, báo cáo công tác, tài sản, CCCD, biểu mẫu, thông báo. Bấm tệp để xem, <i class='fas fa-external-link-alt'></i> để mở chức năng gốc. Mỗi nguồn theo quyền xem màn gốc. Tài liệu dùng chung tải lên riêng: <a href='/Home/TaiLieu'>Kho tài liệu</a>.",
                LUUTRU: "Hồ sơ của dự án đã hoàn tất (giai đoạn Hoàn tất hoặc tiến độ 100%). Giao nộp vào kho, mượn / trả, huỷ: <a href='/HoSoDuAn/KhoLuuTru?muc=giaonop'>Kho lưu trữ</a>."
            }[k] + (duAnId ? " <b>Đang lọc 1 dự án</b> · <a href='?tab=" + k.toLowerCase() + "'>bỏ lọc</a>" : "");
        }
        $r.on("click", ".hsc-tab-nut", function () {
            tab = $(this).data("k");
            try { history.replaceState(null, "", "?tab=" + tab.toLowerCase() + (duAnId ? "&duAnId=" + encodeURIComponent(duAnId) : "")); } catch (e) { }
            nap();
        });
        // tìm từ thanh Tìm đầu trang (gõ là lọc, Enter lọc ngay)
        var hen; $r.on("input", "#TextSearch", function () { clearTimeout(hen); hen = setTimeout(nap, 350); })
            .on("keydown", "#TextSearch", function (e) { if (e.key === "Enter") { e.preventDefault(); clearTimeout(hen); nap(); } });
        // Xuất hồ sơ: các dòng đã chọn (không chọn → cả danh sách đang lọc) → Excel
        $r.on("click", ".hsc-xuat", function () {
            var ids = grid.selectedKeyNames(), all = grid.dataSource.data().toJSON();
            var ds = ids.length ? all.filter(function (x) { return ids.indexOf(String(x.Id)) >= 0; }) : all;
            ds.forEach(function (x) { x.HanXuat = x.VinhVien ? "Vĩnh viễn" : x.HanSuDung ? kendo.toString(x.HanSuDung, "dd/MM/yyyy") : ""; });
            if (!ds.length) { (window.showErrorNotify || alert)("Không có hồ sơ để xuất."); return; }
            var cot = [["Số, ký hiệu", "SoKyHieu"], ["Ngày văn bản", "NgayVanBan"], ["Ngày đến", "NgayDen"], ["Số đến", "SoDen"], ["Loại văn bản", "LoaiVanBan"], ["Trích yếu nội dung", "TrichYeu"], ["Nơi gửi", "NoiGui"], ["Hạn sử dụng", "HanXuat"], ["Mã dự án", "MaDuAn"], ["Tên dự án", "TenDuAn"], ["Nguồn", "TenNguon"], ["Số tệp", "SoTep"]];
            var tenTab = TAB.filter(function (x) { return x.k === tab; })[0].t;
            var rows = [{ cells: [{ value: tenTab.toUpperCase() + (tu.value() || den.value() ? " — từ " + (kendo.toString(tu.value(), "dd/MM/yyyy") || "…") + " đến " + (kendo.toString(den.value(), "dd/MM/yyyy") || "…") : ""), bold: true, fontSize: 14, colSpan: cot.length }] },
                { cells: [{ value: "STT", bold: true, background: "#eef2f7" }].concat(cot.map(function (c) { return { value: c[0], bold: true, background: "#eef2f7", wrap: true }; })) }];
            ds.forEach(function (x, i) {
                rows.push({ cells: [{ value: i + 1 }].concat(cot.map(function (c) { var v = x[c[1]]; return v instanceof Date ? { value: v, format: "dd/MM/yyyy" } : { value: v == null ? "" : v, wrap: c[1] === "TrichYeu" }; })) });
            });
            var wb = new kendo.ooxml.Workbook({ sheets: [{ title: "Ho so", columns: [{ width: 40 }, { width: 120 }, { width: 85 }, { width: 85 }, { width: 60 }, { width: 140 }, { width: 380 }, { width: 160 }, { width: 85 }, { width: 90 }, { width: 220 }, { width: 140 }, { width: 50 }], rows: rows }] });
            kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "HoSo_" + tab + "_" + kendo.toString(new Date(), "yyyyMMdd") + ".xlsx" });
        });
        nap();
        $(window).off("resize.hsc").on("resize.hsc", function () { grid.wrapper.height(Math.max(420, $(window).height() - 300)); grid.resize(); });
        if (window.SBTimChung && window.SBTimChung.nhan) setTimeout(window.SBTimChung.nhan, 300);   // thanh Tìm nhận ô #TextSearch
    }
    window.SBHoSoChung = { mount: mount };
})();
