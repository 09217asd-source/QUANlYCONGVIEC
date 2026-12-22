/* 01/12/2026 — Quản lý công việc › Phân việc: LỌC NHANH kế thừa tab + BỘ LỌC ĐÃ LƯU + PHÍM TẮT
   (tham khảo Base Wework "Việc của tôi", MISA AMIS Công việc, 1Office, ClickUp "Saved views / Quick filters", Jira "Quick filters").
   - Hàng ô lọc nhanh dưới thanh tab: Tất cả · Quá hạn · Hôm nay · 7 ngày tới · Không có hạn · Tôi giao. Ô lọc ÁP THÊM lên tab đang chọn
     (kế thừa phạm vi tab + bộ lọc chung ngày/dự án/người/tìm kiếm; gắn vào lệnh đọc của lưới), lọc ở MÁY CHỦ: tham số TrangThai → @iTrangThai của
     sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V3. Số trên từng ô: /QuanLyCongViec/PhanViecDemNhanh → sp_QCV_PhanViec_DemNhanh (cùng quy tắc).
   - Bộ lọc đã lưu: tab + ô lọc nhanh + từ khoá + khoảng ngày, lưu trên trình duyệt theo tài khoản; có sẵn 4 bộ lọc mẫu.
   - Phím tắt (khi không gõ trong ô nhập): 1–7 chọn tab theo thứ tự trên thanh, Q quá hạn, H hôm nay, T 7 ngày tới, A tất cả, / tìm kiếm, ? xem phím tắt. */
(function ($, w) {
    "use strict";
    if (!$) return;
    // màn Phân việc có thể nạp lại (đổi module) → chỉ khởi tạo lại phần gắn lưới, không gắn trùng sự kiện
    if (w.__sbLocNhanh) { $(function () { w.__sbLocNhanh(); }); return; }

    var O = [
        { k: "", t: "Tất cả", i: "fas fa-stream", f: "TatCa", g: "Không lọc thêm trong tab đang chọn" },
        { k: "quahan", t: "Quá hạn", i: "fas fa-exclamation-circle", f: "QuaHan", c: "is-do", g: "Chưa hoàn thành và đã qua ngày dự kiến kết thúc" },
        { k: "homnay", t: "Hôm nay", i: "far fa-calendar-check", f: "HomNay", c: "is-cam", g: "Chưa hoàn thành, hạn dự kiến là hôm nay" },
        { k: "tuannay", t: "7 ngày tới", i: "far fa-calendar-alt", f: "TuanNay", g: "Chưa hoàn thành, đến hạn trong 7 ngày tới (gồm hôm nay)" },
        { k: "khonghan", t: "Không có hạn", i: "far fa-calendar-times", f: "KhongHan", g: "Chưa hoàn thành và chưa đặt ngày dự kiến kết thúc" },
        { k: "toigiao", t: "Tôi giao", i: "fas fa-share-square", f: "ToiGiao", g: "Việc tôi tạo và giao cho người khác" },
        { k: "uutien", t: "Khẩn cấp & Cao", i: "fas fa-arrow-up", f: "UuTien", c: "is-do is-uutien", g: "Chưa hoàn thành, mức ưu tiên Cao hoặc Khẩn cấp" },
        { k: "viec_kho", t: "Việc khó", i: "fas fa-signal", f: "ViecKho", g: "Chưa hoàn thành, độ khó Khó hoặc Chuyên sâu" }
    ];
    var TEN_TAB = { assigned: "Việc đến", mytasks: "Cá nhân", choduyet: "Chờ xác nhận", dangxuly: "Theo dõi", chuaxacdinh: "Chưa xác định", hoanthanh: "Hoàn thành", all: "Tra cứu" };
    var MAU = [
        { ten: "Việc của tôi quá hạn", tab: "mytasks", loc: "quahan", mau: true },
        { ten: "Việc đến hạn hôm nay", tab: "assigned", loc: "homnay", mau: true },
        { ten: "Nhân viên trễ hạn", tab: "dangxuly", loc: "quahan", mau: true },
        { ten: "Việc tôi đã giao", tab: "all", loc: "toigiao", mau: true }
    ];
    var KHOA_LOC = "qlcv_pv_locnhanh", demXhr = null, demKy = "", demHen = null, demLuc = 0, so = {};

    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function nguoi() { return String($("#wmRefinedView").attr("data-user") || w.__currentUserName || (w.__myId || "toi")).toLowerCase(); }
    function khoaLuu() { return "qlcv_pv_boloc_luu:" + nguoi(); }   // khoá CŨ trên trình duyệt — chỉ còn dùng để chuyển lên máy chủ (sbBoLoc)
    function tabHienTai() { return w.__currentStatusTab || $("#mainTabs button[data-status-key].active").attr("data-status-key") || "all"; }
    function ngayIso(d) { if (!d) return null; var z = function (n) { return (n < 10 ? "0" : "") + n; }; return d.getFullYear() + "-" + z(d.getMonth() + 1) + "-" + z(d.getDate()); }
    function tuIso(s) { if (!s) return null; var a = String(s).split("-"); return a.length === 3 ? new Date(+a[0], +a[1] - 1, +a[2]) : null; }

    var NHOM_THEO = [["", "Không nhóm"], ["duan", "Nhóm: Dự án"], ["nguoi", "Nhóm: Người thực hiện"], ["tt", "Nhóm: Trạng thái"], ["han", "Nhóm: Hạn"]], KHOA_NHOM = "qlcv_pv_nhomtheo";
    w.__nhomTheo = (function () { try { var v = localStorage.getItem(KHOA_NHOM) || ""; return NHOM_THEO.some(function (o) { return o[0] === v; }) ? v : ""; } catch (e) { return ""; } })();
    w.__locNhanh = (function () { try { var v = sessionStorage.getItem(KHOA_LOC) || ""; return O.some(function (o) { return o.k === v; }) ? v : ""; } catch (e) { return ""; } })();

    /* Kế thừa: CHỈ lần đọc của lưới gắn thêm ô lọc nhanh (số trên tab vẫn là tổng của tab — các lệnh đếm dùng wmTabFilter gốc) */
    function boc() {
        var g = $("#gridData").data("kendoGrid"), rd = g && g.dataSource.transport && g.dataSource.transport.options && g.dataSource.transport.options.read;
        if (!rd) return false;
        if (rd.data && rd.data.__locNhanh) return true;
        var goc = rd.data;
        rd.data = function () { var p = typeof goc === "function" ? goc.apply(this, arguments) : $.extend({}, goc); p = p || {}; p.TrangThai = w.__locNhanh || null; p.NhomTheo = w.__nhomTheo || null; return p; };
        rd.data.__locNhanh = true;
        return true;
    }

    function ve() {
        var $o = $("#wmLocNhanh"); if (!$o.length) return;
        var moTa = function (v) { return (TEN_TAB[v.tab] || "") + (v.loc ? " · " + ((O.filter(function (o) { return o.k === v.loc; })[0] || {}).t || "") : "") + (v.text ? " · “" + v.text + "”" : "") + (v.tu || v.den ? " · " + (v.tu || "…") + " → " + (v.den || "…") : ""); };
        var h = "<span class='wm-ln-nhan' title='Lọc thêm trong tab «" + E(TEN_TAB[tabHienTai()] || "") + "»'><i class='fas fa-filter' aria-hidden='true'></i>Lọc nhanh</span><div class='wm-ln-o' role='radiogroup' aria-label='Lọc nhanh'>";
        h += O.map(function (o) {
            var on = (w.__locNhanh || "") === o.k, n = so[o.f];
            return "<button type='button' class='wm-ln-chip " + (o.c || "") + (on ? " is-on" : "") + (n === 0 && o.k ? " is-0" : "") + "' data-ln='" + o.k + "' role='radio' aria-checked='" + on + "' title='" + E(o.g) + "'>" +
                "<i class='" + o.i + "' aria-hidden='true'></i><span>" + o.t + "</span>" + (n == null ? "" : "<b>" + (n > 999 ? "999+" : n) + "</b>") + "</button>";
        }).join("") + "</div>";
        h += "<div class='wm-ln-phai'>" +
            // 03/12/2026: NHÓM THEO (gom nhóm ở máy chủ — các việc cùng nhóm liền nhau qua mọi trang, tổng từng nhóm tính trên toàn bộ danh sách)
            "<label class='wm-ln-nhom' title='Nhóm danh sách theo…'><i class='fas fa-layer-group' aria-hidden='true'></i><select class='form-control' data-ln-nhom aria-label='Nhóm theo'>" +
            NHOM_THEO.map(function (o) { return "<option value='" + o[0] + "'" + ((w.__nhomTheo || "") === o[0] ? " selected" : "") + ">" + o[1] + "</option>"; }).join("") + "</select></label>" +
            "<div class='dropdown'><button type='button' class='btn btn-light border wm-ln-nut' data-toggle='dropdown' aria-haspopup='true' aria-expanded='false' title='Bộ lọc đã lưu'><i class='far fa-bookmark' aria-hidden='true'></i><span>Bộ lọc đã lưu</span></button>" +
            "<div class='dropdown-menu dropdown-menu-right wm-ln-menu'>" +
            // 03/12/2026: bộ lọc MẪU (có sẵn) + bộ lọc đã lưu trên MÁY CHỦ (của tôi / phòng ban / toàn công ty — sbBoLoc, site.js)
            "<h6 class='dropdown-header sb-bl-nhom'>Mẫu có sẵn</h6>" + MAU.map(function (v, i) {
                return "<div class='wm-ln-dong'><button type='button' class='dropdown-item' data-ln-ap='" + i + "'><i class='fas fa-magic mr-2' aria-hidden='true'></i>" + E(v.ten) + "<small>" + E(moTa(v)) + "</small></button></div>";
            }).join("") + (w.sbBoLoc ? sbBoLoc.menu("phanviec", moTa) : "") +
            "<div class='dropdown-divider'></div><button type='button' class='dropdown-item' data-ln-luu><i class='fas fa-plus mr-2' aria-hidden='true'></i>Lưu bộ lọc hiện tại…</button></div></div>" +
            "<button type='button' class='btn btn-light border wm-ln-nut wm-ln-phim' data-ln-phim title='Phím tắt (?)' aria-label='Xem phím tắt'><i class='far fa-keyboard' aria-hidden='true'></i></button></div>";
        // Đổi tên hoặc phạm vi mà không ghi đè điều kiện đã lưu bằng bộ lọc đang xem.
        if (w.sbBoLoc) {
            var $menuSua = $("<div>").html(h);
            $menuSua.find("[data-bl-xoa]").each(function () {
                var id = this.getAttribute("data-bl-xoa"), v = sbBoLoc.tim("phanviec", id);
                if (!v || !v.coSua) return;
                $("<button type='button' class='btn btn-sm btn-light'><i class='fas fa-pen' aria-hidden='true'></i></button>")
                    .attr({ "data-bl-sua": id, "aria-label": "Sửa bộ lọc " + v.ten, title: "Sửa bộ lọc" }).insertBefore(this);
            });
            h = $menuSua.html();
        }
        var $giu = $("#wmLnNguoi").detach();   // [02/12] khối lọc theo người (chuyển từ «Nhóm việc …») — giữ nguyên DOM + sự kiện khi vẽ lại
        var $locGiu = $o.find(".wm-ln-phai > .wm-ln-loc").detach();   // [06/12] nút «Tìm kiếm và bộ lọc» đưa lên hàng này ở màn hẹp — trước đây mất sau mỗi lần vẽ lại
        $o.html(h);
        if ($locGiu.length) $o.find(".wm-ln-phai").first().append($locGiu);
        if ($giu.length) $o.append($giu); else $(document).trigger("wmLocNhanhVe");   // lần đầu: PhanViec.cshtml dựng khối
    }

    function chon(k, tai) {
        w.__locNhanh = k || "";
        try { sessionStorage.setItem(KHOA_LOC, w.__locNhanh); } catch (e) { }
        ve();
        if (tai !== false && typeof w.refreshGrid === "function") w.refreshGrid(0);
    }

    /* Số trên các ô: một lần gọi, chỉ gọi lại khi tab / bộ lọc chung đổi */
    function dem(ep) {
        clearTimeout(demHen);
        demHen = setTimeout(function () {
            if (typeof w.wmTabFilter !== "function") return;
            var p = w.wmTabFilter(tabHienTai()); delete p.TrangThai; delete p.Id; delete p.CongViecId;
            $.each(p, function (k, v) { if (v === null || v === undefined || v === "") delete p[k]; });
            var ky = JSON.stringify(p);
            // 11/12/2026: danh sách tải lại (sau Lưu / Phê duyệt / đổi hạn…) mà số ô đã quá 5 giây → đếm lại; trước đây giữ số cũ
            //   (lỗi tramttb: ô Quá hạn 10 · Hôm nay 6 trong khi danh sách 18 việc thực tế 9 · 9).
            if (!ep && ky === demKy && Date.now() - demLuc < 5000) return;
            demKy = ky; demLuc = Date.now();
            if (demXhr && demXhr.readyState !== 4) demXhr.abort();
            demXhr = $.ajax({ url: "/QuanLyCongViec/PhanViecDemNhanh", data: p, dataType: "json", cache: false, global: false })
                .done(function (r) { if (ky !== demKy) return; so = (r && r.IsSuccess && r.Data) || {}; ve(); })
                .fail(function () { demKy = ""; });
        }, 200);
    }

    function apDung(v) {
        if (!v) return;
        var xong = function () {
            if (v.tu !== undefined || v.den !== undefined) {
                var a = $("#FilterTuNgay").data("kendoDatePicker"), b = $("#FilterDenNgay").data("kendoDatePicker");
                if (a && b) { a.value(tuIso(v.tu)); b.value(tuIso(v.den)); if (typeof w.updateTopbarDateRange === "function") w.updateTopbarDateRange(); }
            }
            $("#TextSearch").val(v.text || "");
            if (typeof w.syncQuickSearchState === "function") w.syncQuickSearchState(false);
            w.__locNhanh = v.loc || ""; try { sessionStorage.setItem(KHOA_LOC, w.__locNhanh); } catch (e) { }
            if (v.nhom !== undefined) { w.__nhomTheo = v.nhom || ""; try { localStorage.setItem(KHOA_NHOM, w.__nhomTheo); } catch (e) { } }
            if (typeof w.applyStatusTab === "function") w.applyStatusTab(v.tab || "all"); else if (typeof w.refreshGrid === "function") w.refreshGrid(0);
            if (typeof w.refreshStatisticIfNeeded === "function") w.refreshStatisticIfNeeded(80);
            ve(); dem(true);
            if (typeof showSuccessNotify === "function") showSuccessNotify("Đã áp dụng bộ lọc «" + v.ten + "».");
        };
        // bộ lọc mẫu giữ nguyên khoảng ngày đang chọn; bộ lọc tự lưu thì đặt lại ngày (cần ô ngày đã khởi tạo)
        if ((v.tu !== undefined || v.den !== undefined) && !$("#FilterTuNgay").data("kendoDatePicker") && typeof w.ensureQuickFilterLoaded === "function") { w.ensureQuickFilterLoaded(); setTimeout(xong, 300); } else xong();
    }

    function luuHienTai() {
        var tab = tabHienTai(), tu = typeof w.getDatePickerValue === "function" ? w.getDatePickerValue("FilterTuNgay") : null, den = typeof w.getDatePickerValue === "function" ? w.getDatePickerValue("FilterDenNgay") : null;
        var goiY = (TEN_TAB[tab] || "Bộ lọc") + (w.__locNhanh ? " · " + ((O.filter(function (o) { return o.k === w.__locNhanh; })[0] || {}).t || "") : "") + ($.trim($("#TextSearch").val()) ? " · " + $.trim($("#TextSearch").val()) : "");
        // 03/12/2026: lưu lên máy chủ — chọn phạm vi chia sẻ (riêng tôi / phòng ban / toàn công ty)
        if (!w.sbBoLoc) return;
        sbBoLoc.hoiLuu({ manHinh: "phanviec", goiY: goiY.slice(0, 100), du: { tab: tab, loc: w.__locNhanh || "", text: $.trim($("#TextSearch").val()), tu: ngayIso(tu), den: ngayIso(den), nhom: w.__nhomTheo || "" } }).done(ve);
    }

    function hienPhim() {
        var noi = "<table class='table table-sm mb-0 wm-ln-bang'><tbody>" +
            [["Ctrl + K", "Thanh lệnh: tìm việc / tab / bộ lọc / người, thao tác nhanh"], ["J · K", "Xuống · lên dòng công việc"], ["Enter · V", "Mở xử lý · xem chi tiết việc đang chọn"], ["X", "Chọn / bỏ chọn dòng (chọn nhiều → thanh thao tác hàng loạt)"], ["D · P", "Đổi hạn · đổi ưu tiên việc đang chọn"], ["C", "Tạo công việc mới"], ["Esc", "Bỏ chọn"], ["1 – 7", "Chọn tab theo thứ tự trên thanh"], ["A", "Lọc nhanh: Tất cả"], ["Q", "Lọc nhanh: Quá hạn"], ["H", "Lọc nhanh: Hôm nay"], ["T", "Lọc nhanh: 7 ngày tới"], ["U", "Lọc nhanh: Ưu tiên cao"], ["/", "Tìm kiếm"], ["Ctrl + N", "Thêm công việc"], ["?", "Xem bảng phím tắt này"]]
                .map(function (r) { return "<tr><td><kbd>" + r[0] + "</kbd></td><td>" + r[1] + "</td></tr>"; }).join("") + "</tbody></table>";
        if (w.xoFunc && typeof xoFunc.alertDialog === "function") return xoFunc.alertDialog(noi, "Phím tắt — Phân việc");
        var $d = $("<div class='wm-ln-hop' role='dialog' aria-modal='true' aria-label='Phím tắt'><div class='wm-ln-hop__than'><div class='wm-ln-hop__dau'><b>Phím tắt — Phân việc</b><button type='button' class='close' aria-label='Đóng'>&times;</button></div>" + noi + "</div></div>").appendTo("body");
        var dong = function () { $d.remove(); $(document).off("keydown.wmLnHop"); };
        $d.on("click", function (e) { if (e.target === this || $(e.target).closest(".close").length) dong(); });
        $(document).on("keydown.wmLnHop", function (e) { if (e.key === "Escape") dong(); });
        $d.find(".close").trigger("focus");
    }

    $(document)
        .on("click.wmLn", "#wmLocNhanh [data-ln]", function () { var k = this.getAttribute("data-ln") || ""; chon(k === (w.__locNhanh || "") && k ? "" : k); })
        .on("click.wmLn", "#wmLocNhanh [data-ln-ap]", function () { apDung(MAU[+this.getAttribute("data-ln-ap")]); })
        .on("click.wmLn", "#wmLocNhanh [data-bl-ap]", function () { apDung(w.sbBoLoc && sbBoLoc.tim("phanviec", this.getAttribute("data-bl-ap"))); })
        .on("click.wmLn", "#wmLocNhanh [data-bl-sua]", function (e) {
            e.stopPropagation();
            var v = w.sbBoLoc && sbBoLoc.tim("phanviec", this.getAttribute("data-bl-sua"));
            if (!v || !v.coSua) return;
            $(this).closest(".dropdown").find("[data-toggle=dropdown]").dropdown("hide");
            sbBoLoc.hoiLuu({ manHinh: "phanviec", id: v.id, goiY: v.ten, phamVi: v.phamVi, du: v }).done(ve);
        })
        .on("click.wmLn", "#wmLocNhanh [data-bl-xoa]", function (e) { e.stopPropagation(); if (w.sbBoLoc) sbBoLoc.xoa("phanviec", this.getAttribute("data-bl-xoa")).done(ve); })
        .on("click.wmLn", "#wmLocNhanh [data-ln-luu]", luuHienTai)
        .on("click.wmLn", "#wmLocNhanh [data-ln-phim]", hienPhim)
        .on("click.wmLn", "#mainTabs button[data-status-key]", function () { setTimeout(function () { ve(); dem(); }, 0); })
        .on("keydown.wmLn", function (e) {
            if (e.ctrlKey || e.metaKey || e.altKey || !$("#wmLocNhanh").length) return;
            var t = e.target, tag = (t.tagName || "").toLowerCase();
            if (tag === "input" || tag === "textarea" || tag === "select" || t.isContentEditable || $(".modal.show, .k-window:visible").length) return;
            var k = e.key;
            if (/^[1-7]$/.test(k)) { var $b = $("#mainTabs button[data-status-key]").eq(+k - 1); if ($b.length) { e.preventDefault(); $b.trigger("click"); } return; }
            var m = { a: "", q: "quahan", h: "homnay", t: "tuannay", u: "uutien" }[(k || "").toLowerCase()];
            if (m !== undefined) { e.preventDefault(); chon(m); return; }
            if (k === "/") { e.preventDefault(); if (typeof w.syncQuickSearchState === "function") w.syncQuickSearchState(true); else $("#TextSearch").trigger("focus"); return; }
            if (k === "?") { e.preventDefault(); hienPhim(); }
        });

    /* 01/12/2026: MỨC ƯU TIÊN — hàm dùng chung; bấm huy hiệu trên dòng: sb-cv-nhandien.js (sp_QCV_DatUuTien kiểm quyền) */
    function datUuTien(id, muc, xong) {
        $.post("/QuanLyCongViec/DatUuTien", { congViecId: id, muc: muc }).done(function (r) {
            if (r && r.IsSuccess) { if (typeof showSuccessNotify === "function") showSuccessNotify((r.Data && r.Data.ThongBao) || "Đã đổi mức ưu tiên."); if (xong) xong(); }
            else if (typeof showErrorNotify === "function") showErrorNotify((r && r.Message) || "Không đổi được mức ưu tiên.");
        }).fail(function () { if (typeof showErrorNotify === "function") showErrorNotify("Lỗi kết nối, hãy thử lại."); });
    }
    w.sbQcvDatUuTien = datUuTien;
    // 15/12/2026: đổi ưu tiên / độ khó bấm thẳng huy hiệu trên dòng (sb-cv-nhandien.js) → đếm lại ô lọc nhanh
    $(document).off("sb:nhanDienDoi.wm").on("sb:nhanDienDoi.wm", function (e, a) {
        var g = $("#gridData").data("kendoGrid"); if (!g) return;
        $.each(g.dataSource.data(), function (i, it) { if (String(it.Id).toLowerCase() === String(a.id).toLowerCase()) it.Priority = a.nd.UuTien || 2; });   // gán thẳng, không vẽ lại cả lưới
        dem(true);
    });

    /* ===== 03/12/2026: GOM NHÓM Ở MÁY CHỦ — hàng tiêu đề nhóm trên lưới =====
       Máy chủ (_Paging_V3 @iNhomTheo) đã xếp việc cùng nhóm liền nhau qua mọi trang; tổng từng nhóm: /QuanLyCongViec/PhanViecDemNhom
       (sp_QCV_PhanViec_DemNhom, toàn bộ danh sách đã lọc). Ở đây chỉ chèn hàng tiêu đề trước dòng đầu của mỗi nhóm trên trang; bấm để thu / mở. */
    function khoaNhom(it, n0) {
        var n = n0 || w.__nhomTheo, up = function (v) { return v ? String(v).toUpperCase() : ""; };
        if (n === "duan") return up(it.DuAnId);
        if (n === "nguoi") return up(it.NguoiThucHienId);
        if (n === "tt") return String(it.TrangThaiId == null ? 99 : it.TrangThaiId);
        var d = it.DuKienDenNgay ? kendo.parseDate(it.DuKienDenNgay) : null, h = new Date(); h.setHours(0, 0, 0, 0);
        // cùng mốc với SP (03/12): 0 quá hạn · 1 hôm nay · 2 ngày mai · 3 trong 7 ngày · 4 sau này · 5 không hạn · 6 đã xong
        if (Number(it.TrangThaiId) === 6) return "6"; if (!d) return "5"; d = new Date(d.getFullYear(), d.getMonth(), d.getDate());
        var n = Math.round((d - h) / 864e5); return n < 0 ? "0" : n === 0 ? "1" : n === 1 ? "2" : n <= 7 ? "3" : "4";
    }
    var TEN_HAN = { 0: "Quá hạn", 1: "Hôm nay", 2: "Ngày mai", 3: "Trong 7 ngày", 4: "Sau này", 5: "Không có hạn", 6: "Đã hoàn thành" }, MAU_HAN = { 0: "is-do", 1: "is-cam" };
    function tenNhom(it, k, n0) {
        var n = n0 || w.__nhomTheo, t = n === w.__nhomTheo ? tongNhom[k] : null;
        if (t && t.Ten) return t.Ten;
        if (n === "duan") return it.DuAn || "Không thuộc dự án";
        if (n === "nguoi") return it.NguoiThucHien || "Chưa có người thực hiện";
        if (n === "tt") return it.TrangThai || it.TinhTrangCV || ("Trạng thái " + k);
        return TEN_HAN[k] || k;
    }
    var tongNhom = {}, kyNhom = "", xhrNhom = null, dongNhom = {};
    // 04/12/2026: Gantt (pv-2.js renderWorkGantt) dùng chung khoá / tên / tổng nhóm với danh sách
    w.sbPvNhom = {
        ten: function (it, n) { return tenNhom(it, khoaNhom(it, n), n); },
        tong: function (it, n) { if (n !== w.__nhomTheo) return null; var t = tongNhom[khoaNhom(it, n)]; return t ? t.So : null; },
        dat: function (n) { var s = $("#wmLocNhanh [data-ln-nhom]"); if (!s.length) return false; s.val(n || "").trigger("change"); return true; }
    };
    function docTongNhom() {
        if (!w.__nhomTheo || typeof w.wmTabFilter !== "function") return;
        var p = w.wmTabFilter(tabHienTai()); delete p.Id; delete p.CongViecId; p.TrangThai = w.__locNhanh || null; p.NhomTheo = w.__nhomTheo;
        $.each(p, function (k, v) { if (v === null || v === undefined || v === "") delete p[k]; });
        var ky = JSON.stringify(p); if (ky === kyNhom) return; kyNhom = ky; tongNhom = {};
        if (xhrNhom && xhrNhom.readyState !== 4) xhrNhom.abort();
        xhrNhom = $.ajax({ url: "/QuanLyCongViec/PhanViecDemNhom", data: p, dataType: "json", cache: false, global: false }).done(function (r) {
            if (ky !== kyNhom || !r || !r.IsSuccess) return;
            (r.Data || []).forEach(function (x) { tongNhom[String(x.Khoa == null ? "" : x.Khoa).toUpperCase()] = { Ten: x.Ten, So: x.So }; });
            veNhom();
        }).fail(function () { kyNhom = ""; });
    }
    function veNhom() {
        var g = $("#gridData").data("kendoGrid"); if (!g) return;
        g.tbody.children("tr.wm-nhom-hang").remove();
        if (!w.__nhomTheo) return;
        var $rows = g.tbody.children("tr.k-master-row, tr:not(.k-detail-row):not(.k-grouping-row)").filter(function () { return !!g.dataItem(this); }), cu = null, demTrang = {};
        $rows.each(function () { var k = khoaNhom(g.dataItem(this)); demTrang[k] = (demTrang[k] || 0) + 1; });
        var cot = ($rows.first().children("td").length) || 1;
        $rows.each(function () {
            var it = g.dataItem(this), k = khoaNhom(it); $(this).attr("data-nhom", k);
            if (k !== cu) {
                cu = k; var t = tongNhom[k], tong = t ? t.So : null, dong = !!dongNhom[w.__nhomTheo + "|" + k];
                $("<tr class='k-grouping-row wm-nhom-hang' data-nhom='" + E(k) + "'><td colspan='" + cot + "'><button type='button' class='wm-nhom-nut " + (w.__nhomTheo === "han" ? (MAU_HAN[k] || "") : "") + "' aria-expanded='" + !dong + "' data-nhom-nut='" + E(k) + "'>" +
                    "<i class='fas fa-chevron-" + (dong ? "right" : "down") + "' aria-hidden='true'></i><span>" + E(tenNhom(it, k)) + "</span><b>" + (tong == null ? demTrang[k] : tong) + "</b>" +
                    (tong != null && tong > demTrang[k] ? "<small>" + demTrang[k] + " việc trên trang này</small>" : "") + "</button></td></tr>").insertBefore(this);
            }
            var an = !!dongNhom[w.__nhomTheo + "|" + k]; $(this).toggle(!an); if (an) $(this).next("tr.k-detail-row").hide();
        });
    }
    $(document).off("click.wmNhom").on("click.wmNhom", "#gridData .wm-nhom-nut", function (e) {
        e.stopPropagation(); var k = this.getAttribute("data-nhom-nut"), m = w.__nhomTheo + "|" + k; dongNhom[m] = !dongNhom[m]; veNhom();
    }).on("change.wmNhom", "#wmLocNhanh [data-ln-nhom]", function () {
        w.__nhomTheo = this.value || ""; try { localStorage.setItem(KHOA_NHOM, w.__nhomTheo); } catch (e) { } kyNhom = ""; dongNhom = {};
        if (typeof w.refreshGrid === "function") w.refreshGrid(0);
    });
    function ganLuoi() {
        var g = $("#gridData").data("kendoGrid");
        if (!g) return false;
        if (!g.dataSource.__lnGan) { g.dataSource.__lnGan = true; g.dataSource.bind("requestEnd", function () { dem(); docTongNhom(); }); }
        // 11/12/2026: lưu trong popup công việc (PopupDetail phát sb:qlcvDaLuu) → đếm lại ngay
        $(document).off("sb:qlcvDaLuu.wmLn").on("sb:qlcvDaLuu.wmLn", function () { dem(true); });
        if (!g.__lnNhom) { g.__lnNhom = true; g.bind("dataBound", function () { veNhom(); }); }
        return true;
    }
    function khoi(lan) {
        var okLuoi = ganLuoi(), okBoc = okLuoi && boc();
        if (!(okBoc && okLuoi) && (lan || 0) < 60) return setTimeout(function () { khoi((lan || 0) + 1); }, 250);
        ve(); dem(true);
        if (w.__locNhanh && typeof w.refreshGrid === "function") w.refreshGrid(0);   // ô lọc nhớ từ lần trước trong phiên
    }
    w.__sbLocNhanh = function () { ve(); khoi(0); if (w.sbBoLoc) sbBoLoc.nap("phanviec", { khoa: khoaLuu(), chuyen: function (v) { return { ten: v.ten, du: v }; } }).always(ve); };
    $(function () { w.__sbLocNhanh(); });
})(window.jQuery, window);
