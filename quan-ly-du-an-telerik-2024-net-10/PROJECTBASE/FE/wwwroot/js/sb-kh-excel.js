/* sb-kh-excel.js (06/12/2026) — Sửa kiểu bảng tính cho popup Lập / Sửa kế hoạch chi phí (LẬP DỰ TOÁN)
   Views/DuAn/KeHoachChiPhi/PopupDetailNew.cshtml — lưới #gridChiTiet (Kendo Grid chỉ hiển thị, nhóm theo nhóm việc, dữ liệu ở listChiTiet).
   - Bấm một ô (Nội dung chi, Đầu ra, ĐVT, Số lượng, Đơn giá, Thời gian, Thành tiền, Ghi chú) → sửa ngay tại ô.
     Enter/↓ xuống dòng cùng cột, ↑ lên, Tab/Shift+Tab sang ô, ←/→ khi con trỏ ở đầu/cuối ô, Esc bỏ sửa.
     Enter ở dòng cuối → mở «Nhập dòng kế hoạch» (luồng thêm dòng sẵn có) với nhóm việc + ĐVT của dòng đang đứng.
   - Dán khối từ Excel (tách \t, \n) vào ô đang sửa → điền xuống / sang phải; dòng thiếu thêm bằng addOrUpdateDetail (hàm thêm dòng sẵn có).
     Số «1.234.567» / «1,234,567» / «1.234,5» chuẩn hoá; cột Đầu ra khớp chữ «Có/Không/x/1».
   - Tự lưu NHÁP vào localStorage (không gọi lưu kế hoạch: popup lưu cả kế hoạch một lần, tránh tạo kế hoạch dở);
     mở lại → «Có bản nháp chưa lưu — Khôi phục / Bỏ»; lưu kế hoạch thành công → xoá nháp.
   - Ctrl+Z hoàn tác lần sửa / dán gần nhất trong phiên.
   Không sửa thân hàm của popup: chỉ bọc renderTableChiTiet; bấm nút ✎ / cột Thao tác / STT vẫn như cũ. */
(function ($) {
    "use strict";
    function chay(lan) {
    var $g = $("#gridChiTiet"), grid = $g.data("kendoGrid");
    if (!grid || !window.listChiTiet || typeof window.renderTableChiTiet !== "function") { if (lan < 30) setTimeout(function () { chay(lan + 1); }, 100); return; }
    if ($g.data("sbkx")) return;
    $g.data("sbkx", 1);

    var RONG = "00000000-0000-0000-0000-000000000000";
    var LOAI = { NoiDungChi: "chu", IsDauRa: "chon", DVT: "chu", SoLuong: "so", DonGia: "so", ThoiGian: "so", ThanhTien: "so", GhiChu: "chu" };
    var TEN = { NoiDungChi: "Nội dung chi", IsDauRa: "Đầu ra", DVT: "ĐVT", SoLuong: "Số lượng", DonGia: "Đơn giá", ThoiGian: "Thời gian", ThanhTien: "Thành tiền", GhiChu: "Ghi chú" };
    var TRUONG = ["rowId", "Id", "NhomViecId", "TenNhomViec", "MaNhomViec", "NhomViecSort", "NhomViecGroupKey", "NoiDungChi", "CachTinhId", "DVT", "SoLuong", "ThoiGian", "DonViThoiGian", "DonGia", "ThanhTien", "GhiChu", "IsDauRa", "HeSoQuyDoi"];
    var hoan = [];          // ngăn xếp hoàn tác: { cu: [bản sao dòng], them: [rowId] }
    var dang = null;        // ô đang sửa: { td, rowId, field, $o, goc, hienGoc, html }

    function L() { return window.listChiTiet || []; }
    function bao(m, loi) { var f = loi ? window.showErrorNotify : window.showSuccessNotify; if (typeof f === "function") f(m); }
    function maMoi() { return typeof window.generateRowId === "function" ? window.generateRowId() : "row_" + Math.random().toString(36).slice(2) + Date.now(); }
    L().forEach(function (x) { if (!x.rowId) x.rowId = x.Id && String(x.Id) !== RONG ? String(x.Id) : maMoi(); });
    function chiSo(rowId) { var l = L(); for (var i = 0; i < l.length; i++) if (l[i].rowId === rowId) return i; return -1; }
    function sao(x) { var o = {}; TRUONG.forEach(function (k) { if (x[k] !== undefined) o[k] = x[k]; }); return o; }

    /* ---------- CSS (màu theo biến theme) ---------- */
    if (!document.getElementById("sbkx-css")) {
        $("<style id='sbkx-css'>" +
            "#gridChiTiet td.sbkx-sua{cursor:text}" +
            "#gridChiTiet td.sbkx-sua:hover{box-shadow:inset 0 0 0 1px var(--primary-color)}" +
            "#gridChiTiet td.sbkx-td{position:relative;box-shadow:inset 0 0 0 2px var(--primary-color)}" +
            "#gridChiTiet td.sbkx-moi{background:var(--primary-color-soft,rgba(0,0,0,.06))!important;transition:background .6s}" +
            ".sbkx-o{position:absolute;left:2px;top:2px;width:calc(100% - 4px);height:calc(100% - 4px);min-height:34px;margin:0;border:0;" +
            "border-radius:var(--sb-bo-o,8px);padding:0 8px;background:#fff;color:inherit;font:inherit;outline:none;box-shadow:inset 0 0 0 1px var(--primary-color);z-index:2}" +
            ".sbkx-o.sb-so{text-align:right}" +
            ".sbkx-nhap{display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin:8px 10px;padding:8px 10px;border:1px solid var(--primary-color);" +
            "border-radius:var(--sb-bo-khung,10px);background:var(--primary-color-soft,rgba(0,0,0,.04))}" +
            ".sbkx-nhap__chu{flex:1 1 240px;min-width:0}" +
            ".sbkx-nhap .btn{min-height:41px;min-width:max-content;background:var(--bg-card, #fff)}" +
            "@media (max-width:767.98px){.sbkx-nhap .btn{flex:1 1 0}}" +
            "</style>").appendTo("head");
    }

    /* ---------- cột ↔ ô ---------- */
    function cot() {
        var all = (grid.columns || []).filter(function (c) { return !c.columns; });
        return { all: all, hien: all.filter(function (c) { return !c.hidden; }) };
    }
    function oCuaDong(tr) { return $(tr).children("td").not(".k-group-cell,.k-hierarchy-cell"); }
    function truongCuaO(td) {
        var tds = oCuaDong(td.parentNode), i = tds.index(td), c = cot();
        var ds = tds.length === c.all.length ? c.all : c.hien;
        return ds[i] ? ds[i].field || "" : "";
    }
    function oCua(tr, field) {
        var tds = oCuaDong(tr), c = cot(), ds = tds.length === c.all.length ? c.all : c.hien;
        for (var i = 0; i < ds.length; i++) if (ds[i].field === field) return tds[i];
        return null;
    }
    function cacTruong() { return cot().hien.map(function (c) { return c.field; }).filter(function (f) { return LOAI[f]; }); }
    function cacDong() {
        return grid.tbody.children("tr").not(".k-grouping-row,.k-group-footer").filter(":visible").toArray()
            .filter(function (tr) { var d = grid.dataItem(tr); return d && d.rowId; });
    }
    function dongCua(rowId) { return cacDong().filter(function (tr) { return grid.dataItem(tr).rowId === rowId; })[0] || null; }

    function ganLop() {
        var so = ["SoLuong", "DonGia", "ThoiGian", "ThanhTien"];
        cacDong().forEach(function (tr) {
            Object.keys(LOAI).forEach(function (f) {
                var td = oCua(tr, f); if (!td) return;
                $(td).addClass("sbkx-sua").attr("title", "Bấm để sửa nhanh · Enter/Tab/mũi tên di chuyển · dán từ Excel · Ctrl+Z hoàn tác");
                if (so.indexOf(f) >= 0) $(td).addClass("sb-so");
            });
        });
    }

    /* ---------- chuẩn hoá giá trị ---------- */
    function soHoa(s) {
        s = String(s == null ? "" : s).replace(/ /g, " ").trim();
        if (!s || s === "—" || s === "-") return null;
        var am = /^\(.*\)$/.test(s) || /^-/.test(s);
        s = s.replace(/[^\d.,]/g, "");
        if (!s) return NaN;
        var c = s.lastIndexOf(","), d = s.lastIndexOf(".");
        if (c >= 0 && d >= 0) {
            var tp = c > d ? "," : ".", ng = tp === "," ? "." : ",";
            s = s.split(ng).join("").replace(tp, ".");
        } else if (c >= 0 || d >= 0) {
            var p = s.split(c >= 0 ? "," : ".");
            if (p.length > 2) s = p.join("");                                   // 1.234.567 / 1,234,567
            else if (p[1].length === 3 && p[0] !== "" && p[0] !== "0") s = p.join(""); // 12.000 / 12,000 = nghìn
            else s = p.join(".");                                               // 1,5 / 0.5 = thập phân
        }
        var v = parseFloat(s);
        return isNaN(v) ? NaN : (am ? -v : v);
    }
    function chonHoa(s) {
        s = String(s == null ? "" : s).trim().toLowerCase();
        if (!s) return false;
        if (/^(có|co|x|✓|✔|1|true|yes|y|đầu ra|dau ra)$/.test(s)) return true;
        if (/^(không|khong|0|false|no|n|—|-)$/.test(s)) return false;
        return null;
    }
    function hien(field, v) {
        var t = LOAI[field];
        if (t === "so") return v == null || v === "" ? "" : kendo.toString(Number(v), "#,##0.##");
        if (t === "chon") return v === true || v === "true" ? "1" : "0";
        return v == null ? "" : String(v);
    }
    function doc(field, raw) {           // → { ok, v } ; ok=false khi không hiểu
        var t = LOAI[field];
        if (t === "so") { var n = soHoa(raw); return isNaN(n) || (n != null && n < 0) ? { ok: false } : { ok: true, v: n }; }
        if (t === "chon") { var b = chonHoa(raw); return b === null ? { ok: false } : { ok: true, v: b }; }
        return { ok: true, v: String(raw == null ? "" : raw).replace(/\s+$/, "").replace(/^\s+/, "") };
    }

    /* gán một ô vào dòng; trả lỗi (chuỗi) nếu không nhận */
    var TAB04 = /^\[KH(TT|NL)\]/;   // 16/12: dòng của tab «Kế hoạch thực hiện» chỉ xem
    function gan(it, field, v) {
        if (it.__tab04 || TAB04.test(it.GhiChu || "")) return "Dòng lấy từ tab «Kế hoạch thực hiện» của dự án — sửa ở đó";
        if (field === "NoiDungChi" && !v) return "Nội dung chi không được để trống";
        if (field === "ThanhTien" && !(v > 0)) return "Thành tiền phải lớn hơn 0";
        it[field] = v;
        if (field === "IsDauRa" && v && !(Number(it.HeSoQuyDoi) > 0)) it.HeSoQuyDoi = 1;
        return null;
    }
    /* Thành tiền = Số lượng × Đơn giá × Thời gian (cùng công thức ô nhập dòng) khi đủ 3 số; thiếu thì giữ thành tiền */
    function tinhLai(it) {
        if (it.__tab04 || TAB04.test(it.GhiChu || "")) return;   // dòng của tab «Kế hoạch thực hiện»: giữ thành tiền gốc (Thời gian ở đó là số ngày, không nhân vào tiền)
        var sl = Number(it.SoLuong) || 0, dg = Number(it.DonGia) || 0, tg = Number(it.ThoiGian) || 0;
        if (sl > 0 && dg > 0 && tg > 0) it.ThanhTien = sl * dg * tg;
    }

    /* ---------- vẽ lại + giữ đồng bộ ô nhập dòng ---------- */
    function veLai(rowIds) {
        window.renderTableChiTiet();
        var ei = parseInt($("#editDetailIndex").val(), 10);
        if (ei >= 0 && L()[ei] && rowIds && rowIds.indexOf(L()[ei].rowId) >= 0 && typeof window.editDetailRow === "function") {
            var cuon = window.scrollToNhapDongKeHoach;                // nạp lại ô nhập dòng đang sửa, không cuộn
            window.scrollToNhapDongKeHoach = function () { };
            try { window.editDetailRow(ei, false); } finally { window.scrollToNhapDongKeHoach = cuon; }
        }
        (rowIds || []).forEach(function (id) {
            var tr = dongCua(id); if (!tr) return;
            var $o = oCuaDong(tr).filter(".sbkx-sua").addClass("sbkx-moi");
            setTimeout(function () { $o.removeClass("sbkx-moi"); }, 700);
        });
    }

    /* ---------- trình sửa trong ô ---------- */
    function mo(td, chonHet) {
        if (dang) dong(false);
        var tr = td.parentNode, d = grid.dataItem(tr), field = truongCuaO(td);
        if (!d || !d.rowId || !LOAI[field]) return;
        var i = chiSo(d.rowId); if (i < 0 || L()[i].__tab04) return;
        var v = L()[i][field], t = LOAI[field], $o;
        if (t === "chon") $o = $("<select class='sbkx-o' aria-label='Đầu ra'><option value='0'>Không</option><option value='1'>Có — đầu ra</option></select>");
        else $o = $("<input type='text' class='sbkx-o' autocomplete='off' spellcheck='false'>").attr("inputmode", t === "so" ? "decimal" : null);
        if (t === "so") $o.addClass("sb-so");
        $o.attr("aria-label", TEN[field]).val(hien(field, v));
        dang = { td: td, rowId: d.rowId, field: field, $o: $o, hienGoc: $o.val(), html: td.innerHTML };
        $(td).addClass("sbkx-td").append($o);
        $o.on("keydown", phim).on("paste", dan).on("blur", function () {
            var cu = dang; setTimeout(function () { if (dang === cu) xong(null); }, 0);
        });
        $o[0].focus();
        if ($o.is("input")) { if (chonHet !== false) $o[0].select(); else { var n = $o.val().length; $o[0].setSelectionRange(n, n); } }
    }
    function dong(giuNoiDung) {
        if (!dang) return;
        var x = dang; dang = null;
        x.$o.off().remove();
        $(x.td).removeClass("sbkx-td");
        if (!giuNoiDung && x.td.innerHTML !== x.html && document.body.contains(x.td)) x.td.innerHTML = x.html;
    }
    /* ghi ô đang sửa rồi đi tiếp theo hướng (null = chỉ ghi) */
    function xong(huong) {
        if (!dang) return;
        var x = dang, raw = x.$o.val(), rowId = x.rowId, field = x.field;
        dong(false);
        if (raw !== x.hienGoc) {
            var r = doc(field, raw), i = chiSo(rowId);
            if (!r.ok) bao("«" + TEN[field] + "»: giá trị «" + raw + "» không hợp lệ — giữ số cũ", true);
            else if (i >= 0) {
                var it = L()[i], ban = sao(it), loi = gan(it, field, r.v);
                if (loi) bao(loi + " — giữ giá trị cũ", true);
                else {
                    if (field === "SoLuong" || field === "DonGia" || field === "ThoiGian") tinhLai(it);
                    hoan.push({ cu: [ban], them: [] });
                    veLai([rowId]);
                }
            }
        }
        if (huong) diTiep(rowId, field, huong);
    }
    function diTiep(rowId, field, huong) {
        var rows = cacDong(), fs = cacTruong();
        var ri = rows.map(function (tr) { return grid.dataItem(tr).rowId; }).indexOf(rowId), fi = fs.indexOf(field);
        if (ri < 0 || fi < 0) return;
        if (huong === "xuong" || huong === "enter") {
            if (ri + 1 < rows.length) ri++;
            else { if (huong === "enter") dongMoi(rowId); return; }
        } else if (huong === "len") { if (ri > 0) ri--; else return; }
        else if (huong === "phai") { if (fi + 1 < fs.length) fi++; else if (ri + 1 < rows.length) { ri++; fi = 0; } else return; }
        else if (huong === "trai") { if (fi > 0) fi--; else if (ri > 0) { ri--; fi = fs.length - 1; } else return; }
        var td = oCua(rows[ri], fs[fi]);
        if (td) { td.scrollIntoView({ block: "nearest", inline: "nearest" }); mo(td, huong === "trai" ? false : true); }
    }
    /* Enter ở dòng cuối: dùng luồng thêm dòng sẵn có («Nhập dòng kế hoạch»), giữ nhóm việc + ĐVT của dòng đang đứng */
    function dongMoi(rowId) {
        var it = L()[chiSo(rowId)];
        if (typeof window.cancelEditDetail === "function" && parseInt($("#editDetailIndex").val(), 10) >= 0) window.cancelEditDetail();
        var ddl = $("#detail_NhomViecId").data("kendoDropDownList");
        if (it && ddl) ddl.value(it.NhomViecId);
        if (it) $("#detail_DVT").val(it.DVT || "");
        if (typeof window.scrollToNhapDongKeHoach === "function") window.scrollToNhapDongKeHoach();
        setTimeout(function () { $("#detail_NoiDungChi").trigger("focus"); }, 50);
        bao("Nhập dòng mới ở «Nhập dòng kế hoạch» rồi bấm Thêm dòng (hoặc dán nhiều dòng từ Excel vào một ô của bảng).");
    }

    function phim(e) {
        if (!dang) return;
        var o = this, k = e.key, laInput = o.tagName === "INPUT";
        var dau = laInput ? o.selectionStart === 0 && o.selectionEnd === 0 : true;
        var cuoi = laInput ? o.selectionStart === o.value.length && o.selectionEnd === o.value.length : true;
        if ((e.ctrlKey || e.metaKey) && !e.shiftKey && (k === "z" || k === "Z")) {
            if (o.value === dang.hienGoc) { e.preventDefault(); e.stopPropagation(); dong(false); hoanTac(); }
            return;                                                   // đã gõ dở: để ô tự hoàn tác chữ
        }
        var h = null;
        if (k === "Enter" && !e.altKey) h = e.shiftKey ? "len" : "enter";
        else if (k === "ArrowDown" && !e.altKey) h = "xuong";
        else if (k === "ArrowUp" && !e.altKey) h = "len";
        else if (k === "Tab") h = e.shiftKey ? "trai" : "phai";
        else if (k === "ArrowRight" && cuoi && !e.shiftKey) h = "phai";
        else if (k === "ArrowLeft" && dau && !e.shiftKey) h = "trai";
        else if (k === "Escape") { e.preventDefault(); e.stopPropagation(); var td = dang.td; dong(false); $(td).addClass("sbkx-moi"); setTimeout(function () { $(td).removeClass("sbkx-moi"); }, 300); return; }
        else if (!laInput && (k === " " || k === "c" || k === "k")) { e.preventDefault(); o.value = k === "c" ? "1" : k === "k" ? "0" : (o.value === "1" ? "0" : "1"); return; }
        if (h) { e.preventDefault(); e.stopPropagation(); xong(h); }
    }

    /* ---------- dán khối từ Excel ---------- */
    function tachTSV(s) {
        s = String(s || "").replace(/\r\n?/g, "\n");
        var rows = [], row = [], f = "", q = false, i = 0;
        while (i < s.length) {
            var ch = s[i];
            if (q) {
                if (ch === '"') { if (s[i + 1] === '"') { f += '"'; i += 2; continue; } q = false; i++; continue; }
                f += ch; i++; continue;
            }
            if (ch === '"' && f === "") { q = true; i++; continue; }
            if (ch === "\t") { row.push(f); f = ""; i++; continue; }
            if (ch === "\n") { row.push(f); rows.push(row); row = []; f = ""; i++; continue; }
            f += ch; i++;
        }
        if (f !== "" || row.length) { row.push(f); rows.push(row); }
        while (rows.length && rows[rows.length - 1].join("").trim() === "") rows.pop();
        return rows;
    }
    function dan(e) {
        if (!dang) return;
        var cd = (e.originalEvent || e).clipboardData || window.clipboardData, txt = cd ? cd.getData("text") || cd.getData("Text") : "";
        if (!txt || !/[\t\n]/.test(txt.replace(/\r?\n$/, ""))) return;        // một giá trị: dán thường vào ô
        e.preventDefault();
        var khoi = tachTSV(txt); if (!khoi.length) return;
        var x = dang; dong(false);
        apDung(x.rowId, x.field, khoi);
    }
    function apDung(rowId, field, khoi) {
        var rows = cacDong().map(function (tr) { return grid.dataItem(tr).rowId; }), fs = cacTruong();
        var r0 = rows.indexOf(rowId), c0 = fs.indexOf(field);
        if (r0 < 0 || c0 < 0) return;
        var neo = sao(L()[chiSo(rowId)]), ban = [], doiIds = [], moi = [], bo = 0, loi = [];
        khoi.forEach(function (dong_, i) {
            var vals = {};
            dong_.forEach(function (raw, j) {
                var f = fs[c0 + j]; if (!f) return;
                var r = doc(f, raw);
                if (!r.ok) { bo++; if (loi.length < 3) loi.push("«" + raw + "» (" + TEN[f] + ")"); return; }
                vals[f] = r.v;
            });
            if (!Object.keys(vals).length) return;
            var id = rows[r0 + i];
            if (id) {
                var it = L()[chiSo(id)], truoc = sao(it), doi = false;
                Object.keys(vals).forEach(function (f) {
                    if (it[f] === vals[f]) return;
                    if (gan(it, f, vals[f])) bo++; else doi = true;
                });
                if (vals.ThanhTien === undefined && ("SoLuong" in vals || "DonGia" in vals || "ThoiGian" in vals)) { var tt = it.ThanhTien; tinhLai(it); doi = doi || tt !== it.ThanhTien; }
                if (doi) { ban.push(truoc); doiIds.push(id); }
            } else moi.push(vals);
        });
        var themIds = moi.length ? themDong(neo, moi) : { ids: [], bo: 0 };
        bo += themIds.bo;
        if (ban.length || themIds.ids.length) hoan.push({ cu: ban, them: themIds.ids });
        veLai(doiIds.concat(themIds.ids));
        bao("Đã dán " + khoi.length + " dòng: sửa " + doiIds.length + ", thêm " + themIds.ids.length + " dòng" + (bo ? " — bỏ qua " + bo + " ô" + (loi.length ? ": " + loi.join(", ") : "") : "") + ". Ctrl+Z để hoàn tác.", bo > 0 && !doiIds.length && !themIds.ids.length);
        setTimeout(function () {                                                // ô nhập dòng tự lấy focus sau khi thêm → trả về bảng
            var tr = dongCua(rowId), td = tr && oCua(tr, field);
            if (td) { td.scrollIntoView({ block: "nearest" }); mo(td); }
        }, 180);
    }
    /* dòng thiếu: thêm bằng hàm sẵn có addOrUpdateDetail (qua ô «Nhập dòng kế hoạch»), nhóm việc theo dòng neo */
    function themDong(neo, ds) {
        var ids = [], bo = 0, ddl = $("#detail_NhomViecId").data("kendoDropDownList");
        if (parseInt($("#editDetailIndex").val(), 10) >= 0 && typeof window.cancelEditDetail === "function") window.cancelEditDetail();
        var nb = function (id, v) { var w = $("#" + id).data("kendoNumericTextBox"); if (w) w.value(v == null ? null : v); };
        var baoCu = window.showErrorNotify, loiCuoi = null;
        window.showErrorNotify = function (m) { loiCuoi = m; };
        try {
            ds.forEach(function (v) {
                var sl = v.SoLuong, dg = v.DonGia, tg = v.ThoiGian, tt = v.ThanhTien;
                if (tt == null) tt = (sl > 0 && dg > 0 && tg > 0) ? sl * dg * tg : (sl > 0 && dg > 0 && !(tg > 0)) ? sl * dg : 0;
                if (ddl) ddl.value(neo.NhomViecId);
                $("#detail_NoiDungChi").val(v.NoiDungChi || "");
                $("#detail_DVT").val(v.DVT != null ? v.DVT : (neo.DVT || ""));
                nb("detail_SoLuong", sl); nb("detail_DonGia", dg); nb("detail_ThoiGian", tg); nb("detail_ThanhTien", tt);
                $("#detail_GhiChu").val(v.GhiChu || "");
                $("#detail_IsDauRa").prop("checked", !!v.IsDauRa);
                nb("detail_HeSoQuyDoi", 1);
                var n = L().length;
                loiCuoi = null;
                window.addOrUpdateDetail(true);
                if (L().length > n) {
                    ids.push(L()[L().length - 1].rowId);
                } else if (loiCuoi && /nhóm việc/i.test(loiCuoi) && neo.NhomViecId && v.NoiDungChi && tt > 0) {
                    // danh mục nhóm việc chưa nạp kịp → tạo dòng theo đúng cấu trúc addOrUpdateDetail, lấy nhóm của dòng neo
                    var o = { rowId: maMoi(), Id: null, NhomViecId: neo.NhomViecId, TenNhomViec: neo.TenNhomViec, NhomViecSort: neo.NhomViecSort, NhomViecGroupKey: neo.NhomViecGroupKey,
                        NoiDungChi: v.NoiDungChi, CachTinhId: 0, DVT: v.DVT != null ? v.DVT : (neo.DVT || ""), SoLuong: sl, ThoiGian: tg, DonGia: dg, ThanhTien: tt,
                        GhiChu: v.GhiChu || "", IsDauRa: !!v.IsDauRa, HeSoQuyDoi: 1 };
                    L().push(o); ids.push(o.rowId);
                } else bo++;
            });
        } finally { window.showErrorNotify = baoCu; }
        if (typeof window.resetDetailForm === "function") window.resetDetailForm();
        return { ids: ids, bo: bo };
    }

    /* ---------- hoàn tác ---------- */
    function hoanTac() {
        var b = hoan.pop();
        if (!b) { bao("Không còn thao tác để hoàn tác."); return; }
        var l = L(), ids = [];
        if (b.them.length) {
            var ei = parseInt($("#editDetailIndex").val(), 10);
            if (ei >= 0 && l[ei] && b.them.indexOf(l[ei].rowId) >= 0 && typeof window.cancelEditDetail === "function") window.cancelEditDetail();
            for (var i = l.length - 1; i >= 0; i--) if (b.them.indexOf(l[i].rowId) >= 0) l.splice(i, 1);
        }
        b.cu.forEach(function (c) { var j = chiSo(c.rowId); if (j >= 0) { l[j] = $.extend(l[j], c); ids.push(c.rowId); } });
        veLai(ids);
        bao("Đã hoàn tác" + (b.them.length ? " (bỏ " + b.them.length + " dòng vừa thêm)" : "") + ".");
    }

    /* ---------- bấm ô: sửa tại chỗ (chặn chọn dòng của Kendo chỉ trên ô sửa được) ---------- */
    function oSuaDuoc(t) {
        if ($(t).closest(".sbkx-o").length) return "editor";
        var td = $(t).closest("td")[0];
        if (!td || !$.contains(grid.tbody[0], td) || $(t).closest("button,a").length) return null;
        var tr = td.parentNode;
        if ($(tr).hasClass("k-grouping-row") || !grid.dataItem(tr) || !LOAI[truongCuaO(td)]) return null;
        return td;
    }
    var bam = null;          // ô vừa nhấn (ghi lúc nhấn: ghi ô cũ khi rời ô sẽ vẽ lại bảng trước sự kiện click)
    ["mousedown", "pointerdown", "touchstart", "mouseup", "pointerup", "touchend", "click"].forEach(function (ev) {
        $g[0].addEventListener(ev, function (e) {
            var td = oSuaDuoc(e.target); if (!td) return;
            e.stopPropagation();
            if (td === "editor") return;
            if (ev !== "click") {
                if (ev === "mousedown" || ev === "pointerdown" || ev === "touchstart") bam = { rowId: grid.dataItem(td.parentNode).rowId, field: truongCuaO(td) };
                return;
            }
            var m = bam || { rowId: grid.dataItem(td.parentNode).rowId, field: truongCuaO(td) }; bam = null;
            if (dang && dang.rowId === m.rowId && dang.field === m.field) return;
            if (dang) xong(null);
            var tr = dongCua(m.rowId), td2 = tr && oCua(tr, m.field);
            if (td2) mo(td2);
        }, true);
    });

    /* Ctrl+Z khi đang không gõ ở ô nào */
    $(document).off("keydown.sbkx").on("keydown.sbkx", function (e) {
        if (!(e.ctrlKey || e.metaKey) || e.shiftKey || (e.key !== "z" && e.key !== "Z")) return;
        if (!document.body.contains($g[0])) { $(document).off("keydown.sbkx"); return; }
        if (dang || !hoan.length || !$g.is(":visible")) return;
        var t = e.target;
        if (t && (/^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName) || t.isContentEditable)) return;
        e.preventDefault(); hoanTac();
    });

    /* ---------- bản nháp localStorage ---------- */
    var nguoi = String($("#sbKhExcelU").data("u") || "?").toLowerCase();
    var khId = $("#Id").val(); khId = khId && khId !== RONG ? String(khId).toLowerCase() : "moi";
    var KHOA = "sbkh-nhap|" + nguoi + "|" + khId;
    function ptBox() { return $("#PhanTramThuong").data("kendoNumericTextBox"); }
    function chuKy(ds, pt) { return JSON.stringify({ d: ds.map(function (x) { var o = sao(x); delete o.rowId; return o; }), p: pt == null ? null : Number(pt) }); }
    function ptNay() { var b = ptBox(); return b ? b.value() : null; }
    var goc = chuKy(L(), ptNay()), sanSang = false, hen = 0, $bang = null;
    function luuNhap() {
        if (!sanSang) return;
        clearTimeout(hen);
        hen = setTimeout(function () {
            if (!document.body.contains($g[0])) return;
            try {
                var ck = chuKy(L(), ptNay());
                if (ck === goc) localStorage.removeItem(KHOA);
                else localStorage.setItem(KHOA, JSON.stringify({ t: Date.now(), ds: L().map(sao), pt: ptNay(), goc: goc }));
                if ($bang && ck !== goc) { $bang.remove(); $bang = null; }
            } catch (e) { }
        }, 500);
    }
    function xoaNhap() { try { localStorage.removeItem(KHOA); } catch (e) { } }
    function hienBang(d) {
        var tg = new Date(d.t), kq = kendo.toString(tg, "HH:mm dd/MM/yyyy");
        var cu = d.goc && d.goc !== goc ? " Kế hoạch đã được sửa ở nơi khác sau khi tạo bản nháp — xem kỹ trước khi khôi phục." : "";
        $bang = $("<div class='sbkx-nhap' role='status'>" +
            "<i class='fas fa-history text-primary' aria-hidden='true'></i>" +
            "<div class='sbkx-nhap__chu'><strong>Có bản nháp chưa lưu</strong> <span class='text-muted'>(" + kq + " · " + (d.ds || []).length + " dòng)</span>" +
            "<small class='d-block text-muted'>Bản nháp chỉ lưu trên máy này, chưa vào hệ thống." + cu + "</small></div>" +
            "<button type='button' class='btn btn-light border text-primary' data-k='kp'><i class='fas fa-undo mr-2' aria-hidden='true'></i>Khôi phục</button>" +
            "<button type='button' class='btn btn-light border text-danger' data-k='bo'><i class='far fa-trash-alt mr-2' aria-hidden='true'></i>Bỏ</button>" +
            "<button type='button' class='btn btn-light border' data-k='x' title='Đóng (giữ bản nháp)' aria-label='Đóng'>✕</button></div>");
        $bang.on("click", "button", function () {
            var k = $(this).data("k");
            if (k === "kp") {
                var l = L(); l.length = 0;
                (d.ds || []).forEach(function (x) { if (!x.rowId) x.rowId = maMoi(); l.push(x); });
                if (typeof window.cancelEditDetail === "function") window.cancelEditDetail();
                var b = ptBox(); if (b && d.pt != null) b.value(d.pt);
                hoan = [];
                window.renderTableChiTiet();
                bao("Đã khôi phục bản nháp (" + l.length + " dòng). Bấm «Lưu kế hoạch» để ghi vào hệ thống.");
            } else if (k === "bo") xoaNhap();
            $bang.remove(); $bang = null;
        });
        $g.before($bang);
    }

    /* ---------- gắn ---------- */
    var veCu = window.renderTableChiTiet;
    if (!veCu.__sbkx) {
        window.renderTableChiTiet = function () {
            if (dang) dong(false);
            var kq = veCu.apply(this, arguments);
            ganLop(); luuNhap();
            return kq;
        };
        window.renderTableChiTiet.__sbkx = 1;
    }
    grid.bind("dataBound", ganLop);
    ganLop();
    var b0 = ptBox(); if (b0) b0.bind("change", luuNhap);
    $g.closest(".card").find(".card-header small.text-muted").first()
        .text("Bấm ô để sửa nhanh (Enter/Tab/mũi tên, dán từ Excel, Ctrl+Z) · ✎ sửa đầy đủ · bấm thanh nhóm để thu / mở");

    $(document).off("ajaxSuccess.sbkx").on("ajaxSuccess.sbkx", function (ev, xhr, st, res) {
        if (!st || !/\/KeHoachChiPhi\/(Post|Duyet)/i.test(st.url || "") || !res || !res.IsSuccess) return;
        xoaNhap(); hoan = []; sanSang = false;
    });

    setTimeout(function () {                    // sau lần vẽ đầu của popup (150ms) mới bắt đầu ghi nháp
        goc = chuKy(L(), ptNay());
        var d = null;
        try { d = JSON.parse(localStorage.getItem(KHOA) || "null"); } catch (e) { }
        if (d && d.ds && chuKy(d.ds, d.pt) !== goc) hienBang(d); else if (d) xoaNhap();
        sanSang = true;
    }, 450);

    window.SBKhExcel = { soHoa: soHoa, tachTSV: tachTSV, hoanTac: hoanTac };
    }
    chay(0);
})(jQuery);
