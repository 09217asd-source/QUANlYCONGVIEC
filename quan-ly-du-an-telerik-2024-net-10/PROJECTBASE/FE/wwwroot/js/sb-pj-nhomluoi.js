/* 04/12/2026 — GOM NHÓM LƯỚI DANH SÁCH DỰ ÁN (như ClickUp / Jira «Group by» trên List)
   Dùng cho: «Danh sách dự án đang thực hiện» (TheoDoiDuAn/Index + QuanLyDuAn/List — cây PJ_TREE_DIMS)
             «Phân công dự án» (PhanCongDuAn/ProjectPartialView — cây PC_TREE_DIMS)
             «Kế hoạch chi phí» (KeHoachChiPhi/Index — khRows đọc sẵn toàn bộ kế hoạch; nhóm theo mức dùng ngân sách / chủ đầu tư /
             tháng bắt đầu, tiêu đề nhóm có tổng CP kế hoạch và thực tế)
             «Ghi nhận chi phí» (GhiNhanChiPhiThucTeDuAn/Index — gnRows; nhóm theo mức ghi nhận / tháng lập kế hoạch)
             «Tổng quan nhân sự» (DashboardNhanSu — lưới #hrOverviewGrid dữ liệu tại FE: nhóm NS / phòng ban / vị trí / trạng thái / hợp đồng).

   Ô «Nhóm theo» ở đầu thẻ danh sách, lựa chọn = các cách phân nhóm của cây bên trái của màn → hàng tiêu đề nhóm trên lưới Kendo
   kèm số dự án, bấm mũi tên để thu / mở. Hai màn đều đã đọc toàn bộ dự án theo bộ lọc chung, nên khi có nhóm lưới luôn dùng
   dữ liệu đã lọc tại FE → nhóm liền nhau qua mọi trang, tổng nhóm đúng trên toàn danh sách («x trên trang này» khi nhóm vắt trang).
   Nhóm «Chưa có …» xuống cuối; Năm / Quý xếp giảm dần. Cách nhóm nhớ riêng từng màn (localStorage). Không đổi SQL / BE.
   View được nạp lại bằng ajax (khai báo lại hàm toàn cục) → mỗi lần tệp này chạy lại thì cài lại móc. */
(function ($) {
    "use strict";
    if (!$) return;
    function E(v) { return kendo.htmlEncode(v == null ? "" : String(v)); }
    // Cấu hình từng màn: hàm của view được bọc lại để «có nhóm thì dùng dữ liệu FE»
    var MAN = {
        pj: {
            co: function () { return typeof PJ_TREE_DIMS === "object" && typeof pjDimValue === "function" && typeof pjApplyLocalGroup === "function" && typeof pjRowsOf === "function"; },
            khoaNho: "pjNhomLuoi", dims: function () { return PJ_TREE_DIMS; }, gt: function (r, k) { return pjDimValue(r, k); },
            noi: function () { return $("#pjListCard .card-header .ml-md-auto").first(); }, chen: "prepend",
            tuXa: function () { return window.pjRemoteSource; },
            boc: function (st) {
                var ap = window.pjApplyLocalGroup, rows = window.pjRowsOf;
                window.pjApplyLocalGroup = function (grid, forceLocal) { return ap.call(this, grid, forceLocal || !!st.nhom); };
                window.pjRowsOf = function () { var l = rows.apply(this, arguments); st.gan(l); return l; };
            },
            datLai: function (st, grid) {
                if (st.nhom) window.pjApplyLocalGroup(grid, true);
                else { window.pjApplyLocalGroup(grid); if (grid.dataSource === window.pjRemoteSource) grid.dataSource.page(1); }
            }
        },
        pc: {
            co: function () { return typeof PC_TREE_DIMS === "object" && typeof pcDimValue === "function" && typeof applyPcGrid === "function" && typeof pcVisibleRows === "function" && typeof pcBindLocalGrid === "function"; },
            khoaNho: "pcNhomLuoi", dims: function () { return PC_TREE_DIMS; }, gt: function (r, k) { return pcDimValue(r, k); },
            noi: function () { return $("#pcListCard > .card-header").first(); }, chen: "append",
            tuXa: function () { return window.pcServerDs; },
            boc: function (st) {
                var ap = window.applyPcGrid, vis = window.pcVisibleRows, rf = window.refreshGrid, tree = window.renderPcTree;
                function local() { return st.nhom && !window.pcTreeFilter && !window.pcMyOverdue; }
                window.pcVisibleRows = function () { var l = vis.apply(this, arguments); st.gan(l); return l; };
                // Có nhóm: lưới lấy dữ liệu đã đọc (pcRows) thay vì đọc máy chủ
                window.applyPcGrid = function () { var g = st.luoi(); if (local() && g && window.pcRows) { g.clearSelection(); return window.pcBindLocalGrid(g, window.pcVisibleRows()); } return ap.apply(this, arguments); };
                window.refreshGrid = function () { if (local() && typeof window.loadPcRows === "function") { if (typeof closeProjectRowActions === "function") closeProjectRowActions(); return window.loadPcRows(true); } return rf.apply(this, arguments); };
                // Đọc xong toàn bộ dự án (cây vẽ lại) → đưa lên lưới khi đang nhóm
                if (typeof tree === "function") window.renderPcTree = function () { var kq = tree.apply(this, arguments); if (local()) window.applyPcGrid(); return kq; };
            },
            datLai: function (st, grid) { window.applyPcGrid(); }
        },
        kh: {
            co: function () { return typeof khVisibleRows === "function" && typeof khHasLocalFilter === "function" && typeof applyKhGrid === "function" && typeof khInfo === "function"; },
            khoaNho: "khNhomLuoi", don: "kế hoạch",
            dims: function () {
                return {
                    muc: { label: "Mức dùng ngân sách", none: "Chưa phát sinh" },
                    cdt: { label: "Chủ đầu tư", none: KH_NONE_OWNER },
                    thang: { label: "Tháng bắt đầu", none: "Chưa có ngày bắt đầu", sortDesc: true }
                };
            },
            // Mức dùng: xếp theo độ khẩn (vượt → sắp vượt → trong ngân sách → chưa phát sinh) bằng tiền tố thứ tự, bỏ khi hiển thị
            gt: function (r, k) {
                var p = khInfo(r);
                if (k === "muc") return p.status === "none" ? "Chưa phát sinh" : ({ over: "1", near: "2", ok: "3" }[p.status] || "4") + " " + KH_STATUS[p.status].label;
                if (k === "cdt") return p.owner;
                return p.date ? kendo.toString(p.date, "yyyy-MM") : "Chưa có ngày bắt đầu";
            },
            hien: function (v) { var m = /^(\d{4})-(\d{2})$/.exec(v); return m ? "Tháng " + m[2] + "/" + m[1] : v.replace(/^\d /, ""); },
            phu: function (l) { var a = 0, b = 0; l.forEach(function (x) { var p = khInfo(x); a += p.plan; b += p.actual; }); return " · KH " + khMoney(a) + " · thực tế " + khMoney(b) + (a > 0 ? " (" + Math.round(b * 100 / a) + "%)" : ""); },
            noi: function () { return $("#TextSearch").closest(".input-group").parent(); }, chen: "prepend",
            tuXa: function () { return window.khServerDs || this._xa; },
            boc: function (st) {
                var g0 = st.luoi(); this._xa = g0 && g0.dataSource;   // khServerDs chỉ có sau lần applyKhGrid đầu → giữ DataSource máy chủ ngay khi cài
                var hl = window.khHasLocalFilter, vr = window.khVisibleRows;
                // Có nhóm → lưới luôn dùng dữ liệu đã đọc (khRows) để nhóm liền nhau qua mọi trang
                window.khHasLocalFilter = function () { return !!st.nhom || hl.apply(this, arguments); };
                window.khVisibleRows = function () { var l = vr.apply(this, arguments); st.gan(l); return l; };
            },
            datLai: function (st, grid) { window.applyKhGrid(); }
        },
        gn: {
            co: function () { return typeof gnVisibleRows === "function" && typeof gnHasLocalFilter === "function" && typeof applyGnGrid === "function" && typeof gnInfo === "function"; },
            khoaNho: "gnNhomLuoi", don: "kế hoạch",
            dims: function () {
                return {
                    muc: { label: "Mức ghi nhận", none: "Chưa phát sinh" },
                    thang: { label: "Tháng lập kế hoạch", none: "Chưa có ngày lập", sortDesc: true }
                };
            },
            gt: function (r, k) {
                var p = gnInfo(r);
                if (k === "muc") return p.status === "none" ? "Chưa phát sinh" : ({ over: "1", near: "2", ok: "3" }[p.status] || "4") + " " + GN_STATUS[p.status].label;
                return p.date ? kendo.toString(p.date, "yyyy-MM") : "Chưa có ngày lập";
            },
            hien: function (v) { var m = /^(\d{4})-(\d{2})$/.exec(v); return m ? "Tháng " + m[2] + "/" + m[1] : v.replace(/^\d /, ""); },
            phu: function (l) { var a = 0, b = 0; l.forEach(function (x) { var p = gnInfo(x); a += p.plan; b += p.actual; }); return " · KH " + gnMoney(a) + " · ghi nhận " + gnMoney(b) + (a > 0 ? " (" + Math.round(b * 100 / a) + "%)" : ""); },
            noi: function () { return $("#TextSearch").closest(".input-group").parent(); }, chen: "prepend",
            tuXa: function () { return window.gnServerDs || this._xa; },
            boc: function (st) {
                var g0 = st.luoi(); this._xa = g0 && g0.dataSource;
                var hl = window.gnHasLocalFilter, vr = window.gnVisibleRows;
                window.gnHasLocalFilter = function () { return !!st.nhom || hl.apply(this, arguments); };
                window.gnVisibleRows = function () { var l = vr.apply(this, arguments); st.gan(l); return l; };
            },
            datLai: function (st, grid) { window.applyGnGrid(); }
        },
        hr: {
            id: "hrOverviewGrid", don: "người",
            co: function () { return typeof hrOverviewFilter === "function" && typeof hrOverviewRows !== "undefined"; },
            khoaNho: "hrNhomLuoi",
            dims: function () {
                return {
                    nhom: { label: "Nhóm NS", none: "Chưa phân loại" },
                    pb: { label: "Phòng ban", none: "Chưa cập nhật phòng ban" },
                    vt: { label: "Vị trí việc làm", none: "Chưa có vị trí" },
                    tt: { label: "Trạng thái", none: "Chưa có trạng thái" },
                    hd: { label: "Hợp đồng", none: "Chưa có hợp đồng" }
                };
            },
            gt: function (r, k) {
                var v = k === "nhom" ? r._group : k === "pb" ? r._department : k === "vt" ? r.VTVL : k === "tt" ? r.TenTrangThaiLamViec : r.LoaiHopDong;
                v = String(v == null ? "" : v).trim(); return v || this.dims()[k].none;
            },
            noi: function () { return $("#hrSearch").parent(); }, chen: "prepend",
            tuXa: function () { return null; },
            boc: function (st) {
                var f = window.hrOverviewFilter;
                // gán khoá nhóm cho mọi dòng trước khi lọc → DataSource tại FE nhận sẵn __Nhom
                window.hrOverviewFilter = function () { st.gan(window.hrOverviewRows || []); return f.apply(this, arguments); };
            },
            datLai: function (st, grid) { window.hrOverviewFilter(); }
        }
    };

    function cai(ma) {
        var m = MAN[ma]; if (!m.co()) return false;
        var id = m.id || "gridData", $g = $("#" + id), grid = $g.data("kendoGrid"); if (!grid) return false;
        if ($g.data("sbNhomLuoi")) return true;            // lưới này đã cài
        var D = m.dims(), st = { nhom: "" };
        try { st.nhom = localStorage.getItem(m.khoaNho) || ""; } catch (e) { }
        if (!D[st.nhom]) st.nhom = "";
        st.luoi = function () { return $("#" + id).data("kendoGrid"); };
        st.khoa = function (r) { var d = D[st.nhom], v = m.gt(r, st.nhom); return (v === d.none ? (d.sortDesc ? "0000\u0001" : "￿") : "") + v; };   // 04/12: Kendo so chuỗi theo ngôn ngữ, bỏ qua ký tự điều khiển → nhóm trống khi xếp giảm dần dùng tiền tố "0000" (nhỏ hơn mọi năm)
        st.gan = function (l) { if (st.nhom && l) l.forEach(function (r) { r.__Nhom = st.khoa(r); }); };
        $g.data("sbNhomLuoi", st);
        // Ô chọn ở đầu thẻ danh sách
        var $noi = m.noi();
        if ($noi.length && !$noi.find("[data-sb-nhomluoi]").length)
            $noi[m.chen]("<label class='pj-nhomchon mr-2 my-1' title='Gom các dòng của danh sách thành nhóm'><span>Nhóm theo</span><select class='custom-select custom-select-sm' data-sb-nhomluoi aria-label='Nhóm danh sách theo'><option value=''>Không nhóm</option>" +
                Object.keys(D).map(function (k) { return "<option value='" + k + "'" + (k === st.nhom ? " selected" : "") + ">" + E(D[k].label) + "</option>"; }).join("") + "</select></label>");
        m.boc(st);
        // Sau mỗi lần nạp: đặt / bỏ nhóm trên dataSource rồi viết lại tiêu đề nhóm
        grid.bind("dataBound", function (e) {
            var ds = e.sender.dataSource, g = ds.group(), co = g.length && g[0].field === "__Nhom";
            if (st.nhom && ds !== m.tuXa() && !co) { var d = D[st.nhom]; return ds.group({ field: "__Nhom", dir: d && d.sortDesc ? "desc" : "asc", aggregates: [{ field: "__Nhom", aggregate: "count" }] }); }
            if ((!st.nhom || ds === m.tuXa()) && co) return ds.group([]);
            if (!co) return;
            var trang = ds.view(), tong = {};
            (ds.data() || []).forEach(function (r) { tong[r.__Nhom] = (tong[r.__Nhom] || 0) + 1; });
            var $kh = e.sender.lockedTable ? e.sender.lockedTable.children("tbody") : e.sender.tbody;
            $kh.children("tr.k-grouping-row").each(function (i) {
                var gr = trang[i]; if (!gr) return;
                var $p = $(this).find("p.k-reset").first(), $a = $p.children("a").first().detach(), t = tong[gr.value] || gr.items.length;
                var ten = String(gr.value).replace(/^(0000\u0001|[\u0001￿])/, ""), ca = m.phu ? (ds.data() || []).filter(function (r) { return r.__Nhom === gr.value; }) : null;
                $p.empty().append($a).append("<b class='pj-nhom-ten'>" + E(m.hien ? m.hien(ten) : ten) + "</b><span class='pj-nhom-so'>" + t + " " + (m.don || "dự án") + (ca ? E(m.phu(ca)) : "") + (t > gr.items.length ? " · " + gr.items.length + " trên trang này" : "") + "</span>");
                $(this).addClass("pj-nhom-hang"); if ($kh[0] !== e.sender.tbody[0]) e.sender.tbody.children("tr.k-grouping-row").eq(i).addClass("pj-nhom-hang");
            });
        });
        $noi.off("change.sbnhomluoi").on("change.sbnhomluoi", "[data-sb-nhomluoi]", function () {
            st.nhom = this.value || ""; try { localStorage.setItem(m.khoaNho, st.nhom); } catch (e) { }
            var gr = st.luoi(); if (!gr) return;
            if (gr.dataSource.group().length) gr.dataSource.group([]);
            m.datLai(st, gr);
        });
        if (st.nhom) setTimeout(function () { var gr = st.luoi(); if (gr) m.datLai(st, gr); }, 0);
        return true;
    }
    var lan = 0;
    (function cho() { if (cai("pj") || cai("pc") || cai("kh") || cai("gn") || cai("hr") || ++lan > 80) return; setTimeout(cho, 250); })();
})(window.jQuery);
