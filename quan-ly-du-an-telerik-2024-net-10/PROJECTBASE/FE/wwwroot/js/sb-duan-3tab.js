/* =====================================================================================================
   sb-duan-3tab.js — popup «Thêm / Cập nhật dự án» 3 tab (12/12/2026, tệp mô tả «Cập nhật dư an.docx»)
     Tab 1 «Thông tin chung»   = form sẵn có PopupAddNew.cshtml (lưu bằng LuuThongTin)
     Tab 2 «Giá trị hợp đồng»  = bảng giá theo hạng mục (đơn giá gồm / chưa gồm VAT, nhập Excel) + điều khoản thanh toán
                                 (số đợt, % tạm ứng, theo tỷ lệ / theo khối lượng; thu hồi tạm ứng dồn từ đợt đầu) — chỉ người xem được HĐ
     Tab 3 «Kế hoạch thực hiện» = lưới cây Hạng mục → Công việc → Khối lượng → Năng suất → Nhân sự → Máy móc → Thời gian → Chi phí
                                 (viết riêng cho chức năng này; 14/12 TÁCH RỜI «Lập kế hoạch kinh phí» — không đồng bộ, không duyệt chung)
                                 + tiến độ từ chấm công sản lượng, cảnh báo, Gantt, nghiệm thu, tổng hợp chi phí, nguồn lực.
   KHÔNG hiện giá trị HĐ / tỷ lệ khoán ở tab 3 (chỉ chip mức khoán của SBKhoan.canhBao).
   API: POST /ChiPhiDuAn/LaiLoApi/{hdgt-*|khth-*|khcp-khoan-canhbao}; SQL DOCUMENTS/DuAn/duan_capnhat_3tab_12-12.sql.
   ===================================================================================================== */
(function ($, w) {
    "use strict";
    if (w.SBDuAn3Tab && w.SBDuAn3Tab.keHoach) return;   // bản cũ đã nạp (chưa có keHoach) → nạp đè
    var API = "/ChiPhiDuAn/LaiLoApi/", RONG = "00000000-0000-0000-0000-000000000000";
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function goi(ten, data, lan) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(data || {}), dataType: "json", global: false })
            .then(function (r) { if (r && r.Success) return r.Result; 
                // 16/12 CSDL báo khoá chéo (deadlock): giao dịch đã huỷ trọn vẹn → tự gửi lại tối đa 2 lần, không bắt người dùng bấm lại
                if (r && /deadlock/i.test(r.Message || "")) { if ((lan || 0) < 2) { var cho = $.Deferred(); setTimeout(function () { goi(ten, data, (lan || 0) + 1).then(cho.resolve, cho.reject); }, 400 + Math.random() * 500); return cho.promise(); } return $.Deferred().reject("Máy chủ đang bận, hãy bấm lại sau vài giây.").promise(); }
                if (r && /timeout/i.test(r.Message || "")) return $.Deferred().reject("Máy chủ phản hồi quá lâu nên chưa xong — dữ liệu trên màn vẫn giữ, hãy bấm lại.").promise();
                return $.Deferred().reject(((r && r.Message) || "Không đọc được dữ liệu.").replace(/ 100 ?\.(\s|$)/g, " 100%.$1")).promise(); },
                function (x) {   // 16/12 hết phiên giữa chừng: mở màn đăng nhập lại tại chỗ, số đang nhập vẫn giữ
                    if (x && x.status === 401) { if (w.sbHetPhien) sbHetPhien(); else if (w.sbKhoaPhien) sbKhoaPhien(); return $.Deferred().reject("Phiên đăng nhập đã hết hạn. Đăng nhập lại rồi bấm lại — số đang nhập vẫn giữ.").promise(); }
                    return $.Deferred().reject("Lỗi kết nối máy chủ.").promise(); });
    }
    function bao(t, loi) { if (loi) { if (w.showErrorNotify) showErrorNotify(t); else alert(t); } else if (w.showSuccessNotify) showSuccessNotify(t); }
    function uid() { return "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, function (c) { var r = Math.random() * 16 | 0; return (c === "x" ? r : (r & 3 | 8)).toString(16); }); }
    var vi = new Intl.NumberFormat("vi-VN", { maximumFractionDigits: 2 });
    var vi0 = new Intl.NumberFormat("vi-VN", { maximumFractionDigits: 0 });
    function so(v) {
        if (v == null || v === "") return null; if (typeof v === "number") return isFinite(v) ? v : null;
        var s = String(v).trim().replace(/\s/g, ""); if (!s) return null;
        if (/^-?\d{1,3}(\.\d{3})+(,\d+)?$/.test(s) || s.indexOf(",") >= 0) s = s.replace(/\./g, "").replace(",", ".");
        var n = parseFloat(s); return isFinite(n) ? n : null;
    }
    // 16/12 vẽ lại tại chỗ: chỉ đổi phần khác nhau, GIỮ nguyên ô nhập / nút đang có → Tab, chạm ô kế, bấm nút ngay sau khi gõ không bị mất
    // (thay .html(): phá hết ô nên con trỏ rơi về đầu trang, cú bấm đầu tiên bị nuốt). Ô ngày đã đổi sang bộ chọn Kendo (sb-ngay-vi.js) được giữ lại.
    function vaHtml($el, html) {
        var t = document.createElement("template"); t.innerHTML = html;
        $el.each(function () { vaCon(this, t.content.cloneNode(true)); });
    }
    // jQuery nhớ lại .data("i") lần đọc đầu: dòng vẽ lại đổi thứ tự mà không quên thì sửa dòng này ghi nhầm sang dòng khác
    function quenData(el, ten) { if (ten.indexOf("data-") === 0) $.removeData(el, ten.slice(5).replace(/-([a-z])/g, function (m, c) { return c.toUpperCase(); })); }
    function vaCon(cu, moi) {
        var L = [], N = Array.prototype.slice.call(moi.childNodes), i;
        for (i = 0; i < cu.childNodes.length; i++) { var c = cu.childNodes[i]; if (!(c.nodeType === 1 && c.classList.contains("sb-ngayvi-w"))) L.push(c); }
        var bo = function (x) { var k = x.nextSibling; if (x.nodeType === 1 && x.classList.contains("sb-ngayvi-goc") && k && k.nodeType === 1 && k.classList.contains("sb-ngayvi-w")) $(k).remove(); if (x.nodeType === 1) $(x).remove(); else cu.removeChild(x); };
        for (i = 0; i < N.length; i++) {
            var n = N[i], l = L[i];
            if (!l) { cu.appendChild(n); continue; }
            if (l.nodeType !== n.nodeType || l.nodeName !== n.nodeName || (n.nodeType === 1 && (l.getAttribute("type") || "") !== (n.getAttribute("type") || ""))) { cu.insertBefore(n, l); bo(l); continue; }
            if (n.nodeType !== 1) { if (l.nodeValue !== n.nodeValue) l.nodeValue = n.nodeValue; continue; }
            var goc = l.classList.contains("sb-ngayvi-goc"), j, a;
            for (j = l.attributes.length - 1; j >= 0; j--) { a = l.attributes[j].name; if (!n.hasAttribute(a) && !(goc && /^(class|tabindex)$/.test(a))) { l.removeAttribute(a); quenData(l, a); } }
            for (j = 0; j < n.attributes.length; j++) { a = n.attributes[j]; if (l.getAttribute(a.name) !== a.value && !(goc && a.name === "class")) { l.setAttribute(a.name, a.value); quenData(l, a.name); } }
            if (l.nodeName === "INPUT") {
                if (l.type === "checkbox" || l.type === "radio") { if (l.checked !== n.hasAttribute("checked")) l.checked = n.hasAttribute("checked"); }
                else if (l.type !== "file") { var v = n.getAttribute("value") || ""; l._sbMoi = null;
                    if (l.value !== v) { if (l === document.activeElement && l.getAttribute("inputmode") === "decimal" && so(l.value) === so(v)) l._sbMoi = v; else l.value = v; } }   // số đang gõ: định dạng khi rời ô
            }
            else if (l.nodeName === "TEXTAREA") { if (l.value !== n.textContent) l.value = n.textContent; }
            else { vaCon(l, n); if (l.nodeName === "SELECT") { var o = -1; for (j = 0; j < l.options.length; j++) if (l.options[j].hasAttribute("selected")) o = j; if (o < 0) o = 0; if (l.selectedIndex !== o) l.selectedIndex = o; } }
        }
        for (i = N.length; i < L.length; i++) bo(L[i]);
    }
    $(document).off("focusout.sbVa").on("focusout.sbVa", "input[inputmode='decimal']", function () { var v = this._sbMoi; if (v != null) { this._sbMoi = null; if (so(this.value) === so(v)) this.value = v; } });
    // 14/12 chủ dự án «các số liệu tự dàn trải, tính toán và tự động tính khi nhập mà không cần Enter»: gõ vào ô số → 0,35 giây sau chạy đúng bộ xử lý
    // «change» sẵn có của ô (tính + vẽ lại), rồi trả con trỏ về ô đang gõ, giữ nguyên chữ đang gõ (định dạng nghìn khi rời ô). Đang gõ dở «1,» / «-» thì chờ.
    // 14/12 chủ dự án «các bảng tab Giá trị hợp đồng hiện kiểu lưới Excel như tab Kế hoạch»: thêm lớp q2-excel + hàng chữ cột A, B…
    // (cột STT / Thao tác để trống); chỉ trong khung tab (mẫu in mở cửa sổ riêng không đổi); gọi sau mỗi lần vẽ lại
    function luoiExcel($goc) {
        $goc.find("table.q3-bang").not(".q3-cay").each(function () {
            var $t = $(this); if ($t.closest(".q2-mau-giay").find(".q2-mau-tde").length) return;   // biểu mẫu chính thức (có tiêu đề) giữ dạng giấy
            $t.addClass("q2-excel"); if ($t.find("thead tr.q3-xl-cot").length) return;
            var n = 0; $t.find("tbody tr, tfoot tr").each(function () { var c = 0; $(this).children("td,th").each(function () { c += +this.colSpan || 1; }); if (c > n) n = c; });
            if (!n) return;
            var dau = $t.find("thead tr").first().children("th"), stt = dau.first().hasClass("q3-stt"), tt = dau.last().hasClass("q3-tt");
            var chu = function (i) { var s = ""; i++; while (i > 0) { var m = (i - 1) % 26; s = String.fromCharCode(65 + m) + s; i = Math.floor((i - 1) / 26); } return s; };
            var h = "<tr class='q3-xl-cot' aria-hidden='true'>", k = 0;
            for (var i = 0; i < n; i++) h += (i === 0 && stt) || (i === n - 1 && tt) ? "<th></th>" : "<th>" + chu(k++) + "</th>";
            $t.children("thead").prepend(h + "</tr>");
        });
    }
    // Enter / ↓ xuống ô nhập cùng cột dòng dưới, Shift+Enter / ↑ lên — như bảng tính (vẽ lại sau «change» thì tìm lại theo vị trí dòng / cột / thuộc tính ô)
    function phimExcel($p, bang) {
        var O = "input.q3-o, select.q3-o";
        var khoa = function (el) { return ["data-f", "data-hf", "data-kl", "data-klpt", "data-k"].map(function (a) { return el.getAttribute(a) || ""; }).join("|"); };
        $p.on("keydown", bang + " tbody td " + "input.q3-o, " + bang + " tbody td select.q3-o", function (e) {
            var len = e.key === "ArrowUp" || (e.key === "Enter" && e.shiftKey), xuong = e.key === "ArrowDown" || (e.key === "Enter" && !e.shiftKey);
            if (!len && !xuong) return; if (this.tagName === "SELECT" || this.type === "date") { if (e.key !== "Enter") return; }
            if ($(this).attr("list") && e.key !== "Enter") return;   // ô có danh sách gợi ý: ↑↓ để chọn gợi ý
            e.preventDefault();
            var td = $(this).closest("td"), cot = td.index(), k = khoa(this), tr = td.closest("tr"), $tb = tr.closest("tbody"), ti = $(bang).index(tr.closest("table"));
            var ds = $tb.children("tr"), r = ds.index(tr), dich = -1;
            for (var n = r + (xuong ? 1 : -1); n >= 0 && n < ds.length; n += xuong ? 1 : -1) {
                var o = $(ds[n]).children("td").eq(cot).find(O).filter(":enabled").filter(function () { return khoa(this) === k; })[0];
                if (o) { dich = n; break; }
            }
            if (this.value !== this.defaultValue) $(this).trigger("change");
            if (dich < 0) return;
            var $t2 = $p.find(bang).eq(ti < 0 ? 0 : ti), o2 = $t2.children("tbody").children("tr").eq(dich).children("td").eq(cot).find(O).filter(function () { return khoa(this) === k; })[0];
            if (o2) { o2.focus(); if (o2.select) try { o2.select(); } catch (x) { } }
        });
    }
    function tuTinhKhiGo($p, veLai) {
        var hTu = 0, O = "input, select, textarea";
        $p.on("input", "input[inputmode='decimal']", function () {
            var el = this; clearTimeout(hTu);
            hTu = setTimeout(function () {
                if (!el.isConnected || document.activeElement !== el) return;
                var raw = el.value, vt = el.selectionStart; if (/[,.\-]\s*$/.test(raw)) return;
                var i = $p.find(O).toArray().indexOf(el), ten = (el.getAttribute("data-f") || "") + "|" + (el.getAttribute("data-kl") || "") + "|" + (el.getAttribute("data-klpt") || "") + "|" + (el.getAttribute("data-k") || "") + "|" + (el.getAttribute("data-gf") || "");
                $(el).trigger("change");
                if (el.isConnected) { el._tuTinh = true; el._raw = el.value; return; }   // 16/12 ô được giữ nguyên khi vẽ lại (vaHtml)
                var n = $p.find(O).toArray()[i];
                if (!n || ((n.getAttribute("data-f") || "") + "|" + (n.getAttribute("data-kl") || "") + "|" + (n.getAttribute("data-klpt") || "") + "|" + (n.getAttribute("data-k") || "") + "|" + (n.getAttribute("data-gf") || "")) !== ten) return;
                if (so(n.value) === so(raw)) n.value = raw;   // số không bị chặn / làm tròn → giữ đúng chữ đang gõ
                n._tuTinh = true; n._raw = n.value; n.focus();
                try { var c = Math.min(vt == null ? n.value.length : vt, n.value.length); n.setSelectionRange(c, c); } catch (e) { }
            }, 350);
        }).on("focusout", "input[inputmode='decimal']", function () {
            clearTimeout(hTu);   // gõ thêm sau lần tự tính → «change» gốc của trình duyệt tự chạy khi rời ô
            if (this._tuTinh && this.value === this._raw) { this._tuTinh = false; var el = this; setTimeout(function () { var f = document.activeElement; if (el.isConnected && f !== el && !(f && f !== document.body && $(f).closest($p).length)) veLai(); }, 0); }
        });
    }
    function fs(v, le) { return v == null || v === "" || isNaN(v) ? "" : (le === 0 ? vi0 : vi).format(v); }
    function trdS(v) { return v == null || isNaN(v) ? null : Math.round(v / 1e5) / 10; }   // 15/12 số gửi AI: triệu đồng, 1 số lẻ
    function tr(v) { return v == null ? "" : vi.format(Math.round(v / 10000) / 100); }        // đồng → triệu đồng (2 số lẻ)
    function iso(d) { if (!d) return ""; var t = d instanceof Date ? d : new Date(d); return isNaN(t) ? "" : t.getFullYear() + "-" + ("0" + (t.getMonth() + 1)).slice(-2) + "-" + ("0" + t.getDate()).slice(-2); }
    function dn(s) { if (!s) return null; var t = new Date(String(s).slice(0, 10) + "T00:00:00"); return isNaN(t) ? null : t; }
    function ddmm(s) { var t = dn(s); return t ? ("0" + t.getDate()).slice(-2) + "/" + ("0" + (t.getMonth() + 1)).slice(-2) + "/" + t.getFullYear() : ""; }
    function soNgay(a, b) { var x = dn(a), y = dn(b); return x && y ? Math.round((y - x) / 864e5) + 1 : null; }
    function congNgay(s, n) { var t = dn(s); if (!t) return ""; t.setDate(t.getDate() + n); return iso(t); }
    function napXlsx() { return w.XLSX ? $.Deferred().resolve().promise() : $.ajax({ url: "/lib/sheetjs/xlsx.full.min.js", dataType: "script", cache: true }); }
    function docExcel(cb) {
        var $f = $("<input type='file' accept='.xlsx,.xls,.csv' hidden>").appendTo("body");
        $f.on("change", function () {
            var f = this.files && this.files[0]; $f.remove(); if (!f) return;
            napXlsx().done(function () {
                var rd = new FileReader();
                rd.onload = function (e) {
                    try { var wb = XLSX.read(new Uint8Array(e.target.result), { type: "array", cellDates: true }); cb(XLSX.utils.sheet_to_json(wb.Sheets[wb.SheetNames[0]], { header: 1, raw: true, defval: "" })); }
                    catch (er) { bao("Không đọc được tệp Excel: " + er.message, true); }
                };
                rd.readAsArrayBuffer(f);
            }).fail(function () { bao("Không nạp được thư viện Excel.", true); });
        });
        $f.trigger("click");
    }
    function taiExcel(ten, dau, dong) {
        napXlsx().done(function () { var ws = XLSX.utils.aoa_to_sheet([dau].concat(dong)), wb = XLSX.utils.book_new(); XLSX.utils.book_append_sheet(wb, ws, "Mau"); XLSX.writeFile(wb, ten); });
    }

    /* 16/12 tiện ích chung 4 tab: hỏi lý do / xác nhận tại chỗ, xem trước dữ liệu Excel, biểu đồ vành khuyên */
    function hoiLyDo(td, mota, goiY) {
        var kq = $.Deferred(), $n = moHop(td, "<p>" + E(mota) + "</p><textarea class='q3-o q4-lydo' rows='3' maxlength='1000' placeholder='" + E(goiY || "") + "'></textarea><div class='q4-hop-nut'><button type='button' class='btn btn-light q3-dong'>Huỷ</button><button type='button' class='btn btn-primary' data-ok>Lưu</button></div>", function () { kq.reject(); });
        $n.find("textarea").trigger("focus"); $n.on("click", "[data-ok]", function () { var v = $.trim($n.find("textarea").val()); if (!v) { $n.find("textarea").trigger("focus"); return; } kq.resolve(v); $n.find(".q3-hop-dau .q3-dong").trigger("click"); });
        return kq.promise();
    }
    function hoiCo(td, mota, nut) {
        var kq = $.Deferred(), $n = moHop(td, "<p>" + E(mota) + "</p><div class='q4-hop-nut'><button type='button' class='btn btn-light q3-dong'>Để sau</button><button type='button' class='btn btn-primary' data-ok>" + E(nut) + "</button></div>", function () { kq.reject(); });
        $n.find("[data-ok]").trigger("focus").on("click", function () { kq.resolve(); $n.find(".q3-hop-dau .q3-dong").trigger("click"); });
        return kq.promise();
    }
    function xemTruoc(td, cot, dong, ghi, nhan) {
        var tot = dong.filter(function (d) { return !d.loi; }).length, loi = dong.length - tot;
        var $n = moHop(td, "<p>" + (dong.length ? "<b>" + tot + "</b> dòng nhận được" + (loi ? ", <b class='q3-loi'>" + loi + "</b> dòng lỗi sẽ bỏ qua" : "") + ". " : "Không đọc được dòng nào. ") + E(ghi || "") + "</p>" +
            (dong.length ? "<div class='q3-cuon q4-xt'><table class='q3-bang q4-bang'><thead><tr><th>#</th>" + cot.map(function (c) { return "<th>" + E(c) + "</th>"; }).join("") + "<th>Kiểm tra</th></tr></thead><tbody>" + dong.slice(0, 300).map(function (d, i) { return "<tr" + (d.loi ? " class='q4-dongloi'" : "") + "><td>" + (i + 1) + "</td>" + d.o.map(function (v) { return "<td>" + E(v) + "</td>"; }).join("") + "<td>" + (d.loi ? "<span class='q3-loi'>" + E(d.loi) + "</span>" : "Được") + "</td></tr>"; }).join("") + "</tbody></table></div>" : "") +
            "<div class='q4-hop-nut'><button type='button' class='btn btn-light q3-dong'>Huỷ</button>" + (tot ? "<button type='button' class='btn btn-primary' data-ok>Nhận " + tot + " dòng</button>" : "") + "</div>");
        $n.on("click", "[data-ok]", function () { $n.find(".q3-hop-dau .q3-dong").trigger("click"); nhan(); });
    }
    function banhVe(ds, tam, don) {   // vành khuyên SVG + chú giải; tổng ở giữa
        var tg = ds.reduce(function (a, x) { return a + Math.max(0, x.gt || 0); }, 0), R = 42, C = 2 * Math.PI * R, o = 0, f = don || function (v) { return fs(v, 0); }; if (!(tg > 0)) return "<p class='q3-mo'>Chưa có số liệu.</p>";
        var gon = function (v) { return v >= 1e9 ? fs(v / 1e9) + " tỷ" : v >= 1e6 ? fs(v / 1e6, 0) + " tr" : fs(v, 0); };
        return "<div class='q4-banh'><svg viewBox='0 0 110 110' role='img' aria-label='" + E(tam) + " " + fs(tg, 0) + "'>" + ds.map(function (x, i) { var d = Math.max(0, x.gt || 0) / tg * C, s = "<circle cx='55' cy='55' r='" + R + "' style='stroke:var(--chart-" + (i % 8 + 1) + ", var(--primary-color))' stroke-dasharray='" + Math.max(0, d - (ds.length > 1 ? 1 : 0)).toFixed(2) + " " + C.toFixed(2) + "' stroke-dashoffset='" + (-o).toFixed(2) + "'><title>" + E(x.ten) + ": " + fs(x.gt, 0) + "</title></circle>"; o += d; return s; }).join("") +
            "<text x='55' y='53' class='so'>" + gon(tg) + "</text><text x='55' y='66' class='chu'>" + E(tam) + "</text></svg><ul>" + ds.map(function (x, i) { return "<li><i style='background:var(--chart-" + (i % 8 + 1) + ", var(--primary-color))'></i><span>" + E(x.ten) + "</span><b>" + f(x.gt) + "</b><em>" + fs(Math.max(0, x.gt || 0) / tg * 100, 0) + "%</em></li>"; }).join("") + "</ul></div>";
    }
    // menu «⋯»: bấm ngoài / Esc / chọn mục thì đóng
    $(document).off("click.q4menu keydown.q4menu").on("click.q4menu", function (e) { $("details.q4-menu[open]").each(function () { if (!$.contains(this, e.target) || $(e.target).closest(".q4-menu-ds").length) this.open = false; }); })
        .on("keydown.q4menu", function (e) { if (e.key === "Escape") { var $m = $("details.q4-menu[open]"); if ($m.length) { e.stopPropagation(); $m.prop("open", false); } } });

    /* ======================================================================================
       TAB 2 — GIÁ TRỊ HỢP ĐỒNG
       ====================================================================================== */
    function Tab2(ctx, $g, $tt) {
        var $p = $g.add($tt);   // 16/12: hai khung (02 bảng giá · 03 tiến độ thanh toán) chung bộ xử lý + một lần lưu
        var st = { moDot: {}, hm: [], hd: [], thu: {}, dk: { SoDot: 2, TyLeTamUng: 0, DonGiaGomVAT: true, PhuongThuc: "TYLE" }, dot: [], ban: false, daNap: false,
            kieuTT: "" };   // 14/12 chủ dự án «thêm nó ở tab đầu tiên»: «Bảng giá theo đợt» đứng đầu + chọn sẵn   // 14/12 chủ dự án: «Mẫu Bảng giá» chọn sẵn mặc định trong dãy nút chọn mẫu
        var me = { ban: function () { return st.ban; }, nap: nap, luu: luu, veLai: function () { if (st.daNap) ve(); },
            hangMuc: function () { return st.hm.filter(function (h) { return !h.LaConLai && h.NoiDung; }).map(function (h) { return { Id: h.Id, NoiDung: h.NoiDung, DVT: h.DVT, SoLuong: so(h.SoLuong), MaDichVu: h.MaDichVu, PhanLoai: h.MaDichVu ? tenPl(h.MaDichVu) : "" }; }); },
            ttKh: function (v) { if (st.ttKh !== v) { st.ttKh = v; if (st.daNap) ve(); } }, tamUng: function () { return st.daNap && st.hd.length ? st.hd.map(function (c) { return fs(so(dkHd(c).TyLeTamUng) || 0) + "%"; }).join(" · ") : "–"; },
            troLy: function () { return st.daNap ? troLy2() : null; } };
        // 15/12 khung «✨ Trợ lý AI»: kiểm tra Giá trị hợp đồng (quy tắc) + ảnh chụp gửi AI — tab này chỉ người xem được hợp đồng mới thấy
        function troLy2() {
            var hn = iso(new Date()), ds = [], tinh = [], them = function (m, nd) { ds.push({ muc: m, nd: nd }); }, tg = tong();
            if (!st.hd.length) them("warn", "Chưa có hợp đồng / khối lượng chính nào.");
            if (!st.hm.length) them("warn", "Bảng giá chưa có công việc con (ĐVT, số lượng, đơn giá) — chưa đối chiếu nghiệm thu / thanh toán được.");
            st.hm.forEach(function (h) { tinhDong(h); if (!(so(h.SoLuong) > 0) || !(so(h.DonGia) > 0)) them("warn", "«" + (h.NoiDung || "(chưa đặt tên)") + "» thiếu số lượng hoặc đơn giá."); });
            var dsHd = st.hd.map(function (c) {
                var l = lechHd(c), dk = dkHd(c), dot = dotHd(c).filter(function (d) { return d.SoDot > 0; }), tl = dot.reduce(function (a, d) { return a + (so(d.TyLe) || 0); }, 0), t = gtHd(c), ten = c.TenHopDong || c.SoHopDong || "Hợp đồng";
                if (l) them("bad", "«" + ten + "»: giá trị hợp đồng lệch tổng công việc con " + tr(Math.abs(l)) + " trđ (" + (l > 0 ? "thiếu" : "thừa") + " ở bảng giá).");
                if (dot.length && Math.abs(tl - 100) > 0.05) them("bad", "«" + ten + "»: tổng tỷ lệ các đợt thanh toán là " + fs(tl) + "%, chưa đủ 100%.");
                if (!dot.length && t > 0) them("warn", "«" + ten + "» chưa chia đợt thanh toán.");
                var tien = function (d) { return Math.round(t * (so(d.TyLe) || 0) / 100); };
                dot.forEach(function (d) {
                    var tenD = d.TenDot || ("Đợt " + d.SoDot), da = d.DaThu || d.DaThanhToan, ng = d.NgayDuKien ? String(d.NgayDuKien).slice(0, 10) : "";
                    if (!da && !ng) them("warn", "«" + ten + "» " + tenD + " chưa có ngày dự kiến thu — không theo dõi được công nợ.");
                    else if (!da && ng < hn) them("bad", "«" + ten + "» " + tenD + " đã qua ngày dự kiến " + ddmm(ng) + " mà chưa thu " + tr(tien(d)) + " trđ (trễ " + (soNgay(ng, hn) - 1) + " ngày).");
                    else if (!da && ng <= congNgay(hn, 13)) them("warn", "«" + ten + "» " + tenD + " đến hạn thu " + ddmm(ng) + " — " + tr(tien(d)) + " trđ: chuẩn bị hồ sơ nghiệm thu / đề nghị thanh toán.");
                });
                var daThu = dot.filter(function (d) { return d.DaThu || d.DaThanhToan; }).reduce(function (a, d) { return a + tien(d); }, 0);
                return { ten: ten, so_hd: c.SoHopDong || "", gia_tri: trdS(t), lech_bang_gia: l ? trdS(l) : 0, tam_ung_pt: so(dk.TyLeTamUng) || 0, giu_lai_pt: so(dk.TyLeGiuLai) || 0, da_thu: trdS(daThu), con_phai_thu: trdS(t - daThu),
                    dot: dot.map(function (d) { return { ten: d.TenDot || ("Đợt " + d.SoDot), ty_le_pt: +(+so(d.TyLe) || 0).toFixed(2), tien: trdS(tien(d)), ngay_du_kien: d.NgayDuKien ? String(d.NgayDuKien).slice(0, 10) : null, da_thu: !!(d.DaThu || d.DaThanhToan), dieu_kien: d.MocDieuKien || null }; }) };
            });
            var tgt = dsHd.reduce(function (a, x) { return a + (x.gia_tri || 0); }, 0), tdt = dsHd.reduce(function (a, x) { return a + (x.da_thu || 0); }, 0);
            if (tgt) tinh.push({ ten: "Đã thu / giá trị hợp đồng", gt: fs(tdt) + " / " + fs(tgt) + " trđ (" + fs(tdt / tgt * 100, 0) + "%)", cach: "cộng các đợt đã thu, tiền đợt = giá trị HĐ × tỷ lệ đợt" });
            tinh.push({ ten: "Bảng giá công việc con", gt: tr(tg.truoc) + " trđ trước thuế · " + tr(tg.sau) + " trđ sau thuế", cach: "Σ số lượng × đơn giá" + (st.dk.DonGiaGomVAT ? " (đơn giá đã gồm VAT)" : " + VAT") });
            var thu = { bad: 0, warn: 1 }; ds.sort(function (a, b) { return thu[a.muc] - thu[b.muc]; });
            return { ten: "Giá trị hợp đồng", ds: ds, tinh: tinh, anh: { hom_nay: hn, du_an: { ten: ctx.ten(), ma: ctx.ma() }, don_vi: "triệu đồng", hop_dong: dsHd,
                bang_gia: { so_cong_viec_con: st.hm.length, truoc_thue: trdS(tg.truoc), sau_thue: trdS(tg.sau) },
                canh_bao_he_thong: ds.slice(0, 30).map(function (q) { return (q.muc === "bad" ? "[CAO] " : "[CHÚ Ý] ") + q.nd; }) } };
        }
        $p.html("<div class='q3-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tải giá trị hợp đồng…</div>");

        function tinhDong(h) {
            var sl = so(h.SoLuong) || 0, dg = so(h.DonGia) || 0, v = (so(h.VAT) || 0) / 100;
            if (st.dk.DonGiaGomVAT) { h._sau = sl * dg; h._truoc = h._sau / (1 + v); } else { h._truoc = sl * dg; h._sau = h._truoc * (1 + v); }
            h._vat = h._sau - h._truoc;
        }
        function tong() { var a = 0, b = 0; st.hm.forEach(function (h) { tinhDong(h); a += h._truoc; b += h._sau; }); return { truoc: a, vat: b - a, sau: Math.round(b) }; }
        /* 14/12 chủ dự án: Bảng giá 3 cấp — Hợp đồng (DUAN_QUANLYDUAN_HOPDONG, dùng chung màn Quản lý hợp đồng)
           → Hạng mục chính (ô «Dịch vụ / Hạng mục chính» đã tích ở tab 01, MaDichVu) → Công việc con (dòng: ĐVT, SL, đơn giá, VAT — nơi nhập số).
           Hạng mục chính + hợp đồng tự cộng từ công việc con; dòng «Tổng cộng» cuối bảng khớp từng cột. */
        function boDau(t) { t = String(t || "").trim().toLowerCase(); t = w.sbBoDau ? sbBoDau(t) : t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d"); return t.replace(/\s+/g, " "); }
        function tenDv(ma) { var x = (st.loai || []).filter(function (l) { return String(l.Ma || "").toUpperCase() === ma; })[0]; return x ? x.TenGoi : ma; }
        // hạng mục chính đang tích ở tab 01 [{Ma, Ten}]; không đọc được ô (null) → theo mã đã có ở các dòng
        function dvDs() {
            var ds = ctx.dichVuDs ? ctx.dichVuDs() : null;
            if (ds) return ds;
            var m = []; st.hm.forEach(function (h) { if (h.MaDichVu && m.indexOf(h.MaDichVu) < 0) m.push(h.MaDichVu); });
            return m.map(function (x) { return { Ma: x, Ten: tenDv(x) }; });
        }
        function doanDv(ten, ds) {   // «Số hóa TL UBND…» → Số hoá
            var t = boDau(ten), x = ds.filter(function (d) { var k = boDau(d.Ten); return k && t.indexOf(k) >= 0; })[0];
            return x ? x.Ma : null;   // không khớp tên → nằm thẳng dưới hợp đồng
        }
        function hdMoi(ten, dvMoi) { var x = { Id: uid(), TenHopDong: ten || "", SoHopDong: "", moi: true, DichVu: dvMoi || null }; st.hd.push(x); return x; }
        // mỗi dòng phải thuộc một hợp đồng + một hạng mục chính; thiếu thì gắn mặc định (không tính là sửa)
        /* 14/12 chủ dự án: «Hạng mục chính đính kèm file trực tiếp hoặc mở từ file hợp đồng đã đính kèm (có thì mới hiện icon), không có thì gợi ý đính kèm».
           Một nguồn tệp: kho đính kèm của hợp đồng chính (KT_DINHKEM RefType HDDA — cùng màn Quản lý hợp đồng, cầu nối /QuanLyDuAn/HdDinhKem/). */
        var DK = "/QuanLyDuAn/HdDinhKem/";
        function canKt(cb) { if (w.SBKT) cb(); else $.ajax({ url: "/js/sb-kt-congcu.js?v=1112m6", dataType: "script", cache: true }).done(cb); }
        function soTep(c) { var t = st.tep || {}, k = Object.keys(t).filter(function (x) { return String(x).toUpperCase() === String(c.Id).toUpperCase(); })[0]; return k ? +t[k] || 0 : 0; }
        function demTep() {
            var ids = st.hd.filter(function (c) { return !c.moi; }).map(function (c) { return c.Id; });
            if (!ids.length) return;
            canKt(function () { w.SBKT.api("dinh-kem-dem", { RefType: "HDDA", Ids: ids }, DK).then(function (r) { st.tep = r || {}; ve(); }, function () { }); });
        }
        function nutTep(c, g) {
            if (c.moi) return "<small class='q2-tep-goiy' title='Lưu bảng giá để đính kèm tệp cho hợp đồng'><i class='far fa-paperclip'></i> lưu rồi đính kèm</small>";
            var n = soTep(c);
            return n ? "<button type='button' class='btn btn-light q3-nut q2-tep co' data-k='tep-hd' data-hd='" + E(c.Id) + "' data-dv='" + E(g.Ten) + "' title='Mở tệp hợp đồng đã đính kèm (" + n + ") — thêm tệp cho hạng mục «" + E(g.Ten) + "» ngay tại đây'><i class='far fa-paperclip'></i> " + n + "</button>"
                : "<button type='button' class='btn btn-light q3-nut q2-tep' data-k='tep-hd' data-hd='" + E(c.Id) + "' data-dv='" + E(g.Ten) + "' title='Gợi ý: đính kèm hợp đồng đã ký, phụ lục bảng giá / bảng khối lượng (BOQ) của «" + E(g.Ten) + "»'><i class='far fa-paperclip'></i> Đính kèm <small>gợi ý: HĐ ký, phụ lục / BOQ</small></button>";
        }
        function chuanCay() {
            var ds = dvDs();
            if (!st.hd.length && (st.hm.length || ds.length || st.gtCu)) { var c0 = hdMoi("Khối lượng chính — " + (ctx.ten() || "")); if (st.gtCu && !st.hm.length) { c0.GiaTri = st.gtCu; st.gtCu = null; phanBoHd(c0); } }
            var ids = st.hd.map(function (x) { return x.Id; });
            st.hm.forEach(function (h) {
                if (!h.HopDongId || ids.indexOf(h.HopDongId) < 0) h.HopDongId = st.hd[0] && st.hd[0].Id;
                if (!h.MaDichVu) h.MaDichVu = doanDv(h.NoiDung, ds);
            });
            return ds;
        }
        /* 14/12 chủ dự án: trong mỗi hạng mục chính có các công việc (danh mục Công việc) đã lên dự trù ở «Kế hoạch thực hiện / phân bổ công việc»
           → gợi ý một chạm thêm vào bảng giá (tên, ĐVT, khối lượng, công việc gắn sẵn); chỉ gợi ý những công việc chưa có trong hạng mục của hợp đồng đó. */
        function dtChua(g, con) {
            if (!st.dt || !g.Ma) return [];
            return st.dt.filter(function (x) { return String(x.MaDichVu || "").toUpperCase() === g.Ma && !con.some(function (y) {
                return (x.CongViecId && y.CongViecId && String(x.CongViecId).toLowerCase() === String(y.CongViecId).toLowerCase()) || boDau(y.NoiDung) === boDau(x.TenGoi); }); });
        }
        /* 14/12 chủ dự án «số liệu phải khớp với số tổng, sai số thì cảnh báo; thao tác là tự cân đối; không cân được thì cảnh báo dòng tổng
           hoặc cho dòng còn lại chung chung»: số tổng = «Giá trị hợp đồng» nhập ở dòng hợp đồng. Mỗi lần sửa: thiếu → dồn vào dòng «Phần còn lại (chung)»
           (thuế suất của dòng này chọn được, mặc định thuế suất dùng nhiều nhất trong hợp đồng); khớp → bỏ dòng; vượt → bỏ dòng + cảnh báo đỏ. */
        var TEN_CONLAI = "Phần còn lại (chung)";
        function vatChinh(ds) { var m = {}, kq = 8, max = -1; ds.forEach(function (x) { var v = so(x.VAT) || 0; m[v] = (m[v] || 0) + (Math.abs(x._truoc) || 1); if (m[v] > max) { max = m[v]; kq = v; } }); return kq; }
        function lechHd(c) { var cua = st.hm.filter(function (x) { return x.HopDongId === c.Id; }); cua.forEach(tinhDong); var s0 = 0; cua.forEach(function (x) { s0 += x._sau; }); return so(c.GiaTri) > 0 ? Math.round(so(c.GiaTri) - s0) : 0; }
        function canDoi() {
            st.hd.forEach(function (c) {
                var cl = st.hm.filter(function (x) { return x.HopDongId === c.Id && x.LaConLai; })[0];
                var khac = st.hm.filter(function (x) { return x.HopDongId === c.Id && !x.LaConLai; });
                khac.forEach(tinhDong); var s0 = 0; khac.forEach(function (x) { s0 += x._sau; });
                var muc = so(c.GiaTri), con = muc > 0 ? muc - s0 : 0;
                if (!(con > 0.5)) { if (cl) st.hm.splice(st.hm.indexOf(cl), 1); c._vuot = muc > 0 && con < -0.5 ? -con : 0; return; }
                c._vuot = 0;
                if (!cl) return;   // 16/12 thiết kế mới: bảng giá ≠ giá trị hợp đồng thì CẢNH BÁO «Lệch», không tự thêm dòng (dòng cũ đã lưu vẫn tự cân)
                if (!cl) { cl = { Id: uid(), NoiDung: TEN_CONLAI, DVT: "Gói", SoLuong: 1, VAT: vatChinh(khac), HopDongId: c.Id, MaDichVu: null, LaConLai: true }; st.hm.push(cl); }
                var v = (so(cl.VAT) || 0) / 100; cl.SoLuong = 1; cl.MaDichVu = null; cl.NoiDung = cl.NoiDung || TEN_CONLAI;
                cl.DonGia = st.dk.DonGiaGomVAT ? Math.round(con) : Math.round(con / (1 + v) * 100) / 100;
                tinhDong(cl);
            });
        }
        /* 14/12 chủ dự án «có giá trị hợp đồng trước rồi phân bổ xuống, và ngược lại cũng được»:
           - Từ trên xuống: nhập «Giá trị hợp đồng» → chia xuống hạng mục chính → công việc con theo tỷ lệ đang có (chưa có số → chia đều; hạng mục chưa có công việc → tạo một công việc cùng tên).
             Nhập giá trị một hạng mục → chia xuống công việc con của nó; các hạng mục khác tự cân lại theo tỷ lệ để vẫn khớp giá trị hợp đồng.
           - Từ dưới lên: chưa nhập giá trị hợp đồng (hoặc bấm «↺ Theo công việc») → hạng mục + hợp đồng = tổng công việc con. */
        function ganTien(x, sau) {   // đặt thành tiền sau thuế cho một công việc → tính ngược đơn giá
            var v = (so(x.VAT) || 0) / 100; if (!(so(x.SoLuong) > 0)) x.SoLuong = 1; if (!x.DVT) x.DVT = "Gói";
            x.DonGia = Math.round((st.dk.DonGiaGomVAT ? sau : sau / (1 + v)) / so(x.SoLuong) * 100) / 100; tinhDong(x);
        }
        function chiaTheoTyLe(ds, tong0) {   // chia tong0 cho các dòng theo tỷ lệ thành tiền đang có, làm tròn đồng, phần lẻ vào dòng lớn nhất
            if (!ds.length) return; ds.forEach(tinhDong);
            var s0 = 0; ds.forEach(function (x) { s0 += Math.max(0, x._sau); });
            var phan = ds.map(function (x) { return Math.round(s0 > 0 ? tong0 * Math.max(0, x._sau) / s0 : tong0 / ds.length); });
            var du = Math.round(tong0) - phan.reduce(function (a, b) { return a + b; }, 0), lon = 0;
            phan.forEach(function (v, i) { if (v > phan[lon]) lon = i; }); phan[lon] += du;
            ds.forEach(function (x, i) { ganTien(x, phan[i]); });
        }
        function dongCuaHm(c, ma, ten) {   // công việc con của một hạng mục; chưa có → tạo một công việc cùng tên hạng mục
            var ds = st.hm.filter(function (x) { return x.HopDongId === c.Id && !x.LaConLai && (x.MaDichVu || null) === (ma || null); });
            if (!ds.length) { var x = { Id: uid(), NoiDung: ten || "Giá trị hợp đồng", DVT: "Gói", SoLuong: 1, DonGia: 0, VAT: vatChinh(st.hm.filter(function (y) { return y.HopDongId === c.Id; })), HopDongId: c.Id, MaDichVu: ma || null, TuTao: true }; st.hm.push(x); ds = [x]; }
            return ds;
        }
        function tongSau(ds) { ds.forEach(tinhDong); return ds.reduce(function (a, x) { return a + Math.max(0, x._sau); }, 0); }
        function chiaNhom(c, nhom, tien) {   // chia tiền cho các hạng mục theo tỷ lệ đang có (đều nhau nếu chưa có), rồi xuống công việc con
            var gt = nhom.map(function (g) { return tongSau(st.hm.filter(function (x) { return x.HopDongId === c.Id && !x.LaConLai && x.MaDichVu === g.Ma; })); });
            var s0 = gt.reduce(function (a, b) { return a + b; }, 0), phan = gt.map(function (v) { return Math.round(s0 > 0 ? tien * v / s0 : tien / nhom.length); });
            var du = Math.round(tien) - phan.reduce(function (a, b) { return a + b; }, 0), lon = 0; phan.forEach(function (v, i) { if (v > phan[lon]) lon = i; }); phan[lon] += du;
            nhom.forEach(function (g, i) { chiaTheoTyLe(dongCuaHm(c, g.Ma, g.Ten), phan[i]); });
        }
        function phanBoHd(c) {   // giá trị hợp đồng → hạng mục → công việc con; công việc thẳng dưới hợp đồng (ngoài hạng mục) giữ nguyên số
            var dv = dvDs(), dvC = dv.length ? dvHd(c, dv) : [], muc = so(c.GiaTri); if (!(muc > 0)) return;
            // bỏ dòng còn lại + dòng tự tạo khi phân bổ mà người dùng chưa sửa (vd. tạo lúc hợp đồng chưa chọn hạng mục) → chia lại từ đầu
            st.hm = st.hm.filter(function (x) { return !(x.HopDongId === c.Id && (x.LaConLai || (x.TuTao && !trongDv(x, dvC)))); });
            if (!dvC.length) { chiaTheoTyLe(dongCuaHm(c, null, "Chưa xác định hạng mục"), muc); return; }
            var le = st.hm.filter(function (x) { return x.HopDongId === c.Id && !trongDv(x, dvC); }), con = muc - tongSau(le);
            if (con > 0) chiaNhom(c, dvC, con);   // âm → công việc ngoài hạng mục đã vượt: canDoi cảnh báo
        }
        function phanBoHm(c, ma, ten, gtHm) {   // giá trị một hạng mục → công việc con; hợp đồng có giá trị → các hạng mục khác tự cân
            st.hm = st.hm.filter(function (x) { return !(x.HopDongId === c.Id && x.LaConLai); });
            if (so(c.GiaTri) > 0) {   // 14/12 chủ dự án «tổng các hạng mục khi nhập không vượt quá hợp đồng của nó»
                var dvX = dvHd(c, dvDs()), toiDa = Math.max(0, so(c.GiaTri) - tongSau(st.hm.filter(function (x) { return x.HopDongId === c.Id && !trongDv(x, dvX); })));
                if (gtHm > toiDa) { bao("Giá trị hạng mục không vượt quá giá trị hợp đồng — đã đặt tối đa " + fs(toiDa, 0) + " đ.", true); gtHm = toiDa; }
            }
            chiaTheoTyLe(dongCuaHm(c, ma, ten), Math.max(0, gtHm));
            var muc = so(c.GiaTri); if (!(muc > 0)) return;
            var dvC = dvHd(c, dvDs()), khac = dvC.filter(function (d) { return d.Ma !== ma; });
            var le = st.hm.filter(function (x) { return x.HopDongId === c.Id && !trongDv(x, dvC); }), con = muc - gtHm - tongSau(le);
            if (khac.length && con >= 0) chiaNhom(c, khac, con);   // không còn hạng mục khác → dòng «Phần còn lại (chung)»; vượt → cảnh báo
        }
        // các mức thuế theo thứ tự nhập (lần đầu xuất hiện trong bảng), mỗi mức: trước thuế + tiền thuế
        function theoVat(ds) { var thu = [], m = {}; ds.forEach(function (x) { var v = so(x.VAT) || 0; if (!m[v]) { m[v] = { v: v, truoc: 0, vat: 0, n: 0 }; thu.push(m[v]); } m[v].truoc += x._truoc; m[v].vat += x._vat; m[v].n++; }); return thu; }
        /* 14/12 chủ dự án «dự án chọn sẵn 10 hạng mục, hợp đồng mới chỉ có 3 — muốn bổ sung các hạng mục còn lại»: mỗi hợp đồng giữ danh sách hạng mục riêng
           (DUAN_HOPDONG_DICHVU), chọn trong số hạng mục dự án đã tích ở tab 01; nút «＋ Hạng mục» trên dòng hợp đồng để bổ sung, ✕ ở hạng mục trống để bỏ. */
        function dvHd(c, dv) {
            var ma = dv.map(function (d) { return d.Ma; }), cua = st.hm.filter(function (x) { return x.HopDongId === c.Id && x.MaDichVu && ma.indexOf(x.MaDichVu) >= 0; });
            if (!c.DichVu) {   // hợp đồng cũ chưa lưu danh sách: hạng mục đang có công việc; chưa có công việc nào → mọi hạng mục dự án
                var co = []; cua.forEach(function (x) { if (co.indexOf(x.MaDichVu) < 0) co.push(x.MaDichVu); });
                c.DichVu = co.length ? co : (st.hd.indexOf(c) === 0 ? ma.slice() : []);
            }
            cua.forEach(function (x) { if (c.DichVu.indexOf(x.MaDichVu) < 0) c.DichVu.push(x.MaDichVu); });   // có công việc thì luôn hiện
            return c.DichVu.map(function (m) { return dv.filter(function (d) { return d.Ma === m; })[0]; }).filter(Boolean);
        }
        function trongDv(x, dv) { return !!x.MaDichVu && dv.some(function (d) { return d.Ma === x.MaDichVu; }); }
        function cong(ds) { var a = 0, b = 0; ds.forEach(function (h) { a += h._truoc; b += h._sau; }); return { truoc: a, vat: b - a, sau: b }; }
        /* 14/12 chủ dự án «Đúng, làm đi»: điều khoản + đợt thanh toán RIÊNG TỪNG HỢP ĐỒNG (sp_DUAN_HopDongGiaTri $.DieuKhoanHd, Dot[].HopDongId);
           tên hợp đồng, hạng mục chính, công việc con, khối lượng, đơn giá lấy từ Bảng giá phía trên */
        function dkHd(c) {
            if (!st.dkh) st.dkh = {};
            if (!st.dkh[c.Id]) st.dkh[c.Id] = { SoDot: 1, TyLeTamUng: 0, PhuongThuc: "TYLE", TyLeGiuLai: 0, ThuHoiTU: "DON" };   // hợp đồng mới: 1 đợt 100% — lưu được ngay
            return st.dkh[c.Id];
        }
        function gtHd(c) { if (so(c.GiaTri) > 0) return Math.round(so(c.GiaTri)); var a = 0; st.hm.forEach(function (h) { if (h.HopDongId === c.Id) a += h._sau || 0; }); return Math.round(a); }
        function dotHd(c) { return st.dot.filter(function (d) { return d.HopDongId === c.Id; }); }
        // khung đợt từng hợp đồng theo số đợt + tạm ứng; giữ dữ liệu đợt cũ theo SoDot
        function khungDot() {
            var dau = st.hd[0] ? st.hd[0].Id : null, ds = [];
            st.dot.forEach(function (d) { if (!d.HopDongId && dau) d.HopDongId = dau; });
            st.hd.forEach(function (c) {
                var dk = dkHd(c), n = Math.max(0, Math.min(24, parseInt(dk.SoDot, 10) || 0)), cu = {};
                dotHd(c).forEach(function (d) { cu[d.SoDot] = d; });
                if ((so(dk.TyLeTamUng) || 0) > 0) ds.push($.extend({ SoDot: 0, TenDot: "Tạm ứng hợp đồng", KL: [] }, cu[0] || {}, { SoDot: 0, HopDongId: c.Id, TyLe: so(dk.TyLeTamUng) }));
                for (var k = 1; k <= n; k++) ds.push($.extend({ SoDot: k, TenDot: "Đợt " + k, TyLe: n === 1 ? 100 : null, KL: [] }, cu[k] || {}, { HopDongId: c.Id }));
            });
            st.dot = ds;
        }
        // 14/12 Đợt A: tình trạng đợt — Đã thu › Đã đề nghị › Quá hạn / Sắp đến hạn (theo ngày dự kiến) › Kế hoạch
        function chipDot(d) {
            if (d.DaThanhToan) return "<span class='q3-chip ok'><i class='fas fa-check-circle'></i>Đã thu" + (d.NgayThucTe ? " " + ddmm(d.NgayThucTe) : "") + "</span>";
            if (d.CoDeNghi) return "<span class='q3-chip ok'><i class='far fa-paper-plane'></i>Đã đề nghị</span>";
            if (!d.NgayDuKien) return "<span class='q3-chip mute'>Chưa có ngày</span>";
            var n = Math.round((dn(d.NgayDuKien) - dn(iso(new Date()))) / 864e5);
            return n < 0 ? "<span class='q3-chip bad'><i class='fas fa-exclamation-circle'></i>Quá hạn " + (-n) + " ngày</span>"
                : n <= 7 ? "<span class='q3-chip warn'><i class='far fa-clock'></i>" + (n ? "Còn " + n + " ngày" : "Đến hạn hôm nay") + "</span>" : "<span class='q3-chip mute'>Kế hoạch</span>";
        }
        function klDot(d, h) {
            var c = st.hd.filter(function (y) { return y.Id === d.HopDongId; })[0], dk = c ? dkHd(c) : {};
            if (dk.PhuongThuc !== "KHOILUONG") {
                // 14/12 chủ dự án «bảng giá bao nhiêu dòng thanh toán bấy nhiêu dòng»: theo tỷ lệ, mỗi dòng có % riêng (đã nhập thì lấy khối lượng đã lưu)
                var r = (d.KL || []).filter(function (k) { return k.HangMucId === h.Id && k.KhoiLuong != null; })[0];
                return r ? so(r.KhoiLuong) : Math.round((so(h.SoLuong) || 0) * (so(d.TyLe) || 0)) / 100;
            }
            var x = (d.KL || []).filter(function (k) { return k.HangMucId === h.Id; })[0]; return x ? so(x.KhoiLuong) : null;
        }
        // theo khối lượng: tỷ lệ đợt = giá trị khối lượng đợt / giá trị hợp đồng (đợt cuối = phần còn lại cho tròn 100%)
        function tyLeTheoKl() {
            st.hd.forEach(function (c) {
                if (dkHd(c).PhuongThuc !== "KHOILUONG") return;
                var t = gtHd(c), ds = dotHd(c).filter(function (d) { return d.SoDot > 0; }), cong = 0, hm = st.hm.filter(function (h) { return h.HopDongId === c.Id; });
                ds.forEach(function (d, i) {
                    if (i === ds.length - 1) { d.TyLe = Math.max(0, 100 - cong); return; }
                    var g = 0; hm.forEach(function (h) { var sl = so(h.SoLuong) || 0; if (sl > 0) g += Math.round((klDot(d, h) || 0) / sl * h._sau); });   // 16/12 giữ đủ số lẻ tỷ lệ: tiền đợt = đúng tổng các dòng, không lệch vài nghìn đồng do làm tròn %
                    d.TyLe = t > 0 ? g / t * 100 : 0; cong += d.TyLe;
                });
            });
        }
        /* 14/12 chủ dự án «các ô đều nhập được số, tự cân đối đến ô cuối cùng»: theo tỷ lệ, sửa đợt bất kỳ (trừ đợt cuối)
           → đợt cuối (chưa thu) nhận phần còn lại của TỪNG dòng bảng giá: KL cuối = KL dòng − Σ các đợt khác; tỷ lệ đợt cuối theo giá trị. */
        function canDotCuoi(d) {
            var c = st.hd.filter(function (y) { return y.Id === d.HopDongId; })[0]; if (!c) return;
            var ds = dotHd(c).filter(function (y) { return y.SoDot > 0; }), cuoi = ds[ds.length - 1];
            if (!cuoi || cuoi === d || cuoi.DaThu) return;
            if (dkHd(c).PhuongThuc === "KHOILUONG") {   // 14/12 theo khối lượng cụ thể: đợt cuối = KL dòng − Σ các đợt khác (từng dòng); tỷ lệ do tyLeTheoKl
                cuoi.KL = st.hm.filter(function (y) { return y.HopDongId === c.Id; }).map(function (h) {
                    var khac = 0; ds.forEach(function (y) { if (y !== cuoi) khac += klDot(y, h) || 0; });
                    return { HangMucId: h.Id, KhoiLuong: Math.max(0, Math.round(((so(h.SoLuong) || 0) - khac) * 100) / 100) };
                });
                return;
            }
            var hm = st.hm.filter(function (y) { return y.HopDongId === c.Id; }), t = gtHd(c), g = 0, kl = [];
            tong();
            hm.forEach(function (h) {
                var sl = so(h.SoLuong) || 0, khac = 0;
                ds.forEach(function (y) { if (y !== cuoi) khac += klDot(y, h) || 0; });
                var con = Math.max(0, Math.round((sl - khac) * 100) / 100); kl.push({ HangMucId: h.Id, KhoiLuong: con });
                if (sl > 0) g += con / sl * h._sau;
            });
            var tlKhac = 0; ds.forEach(function (y) { if (y !== cuoi) tlKhac += so(y.TyLe) || 0; });
            var deu = kl.every(function (k, i) { var sl = so(hm[i].SoLuong) || 0; return !sl || Math.abs(k.KhoiLuong - Math.round(sl * (100 - tlKhac)) / 100) < 0.005; });
            if (deu) { cuoi.TyLe = Math.max(0, Math.round((100 - tlKhac) * 10000) / 10000); cuoi.KL = []; }
            else { cuoi.KL = kl; cuoi.TyLe = t > 0 ? g / t * 100 : 0; }
        }
        /* 14/12 chủ dự án «bóc tách từ Bảng giá theo số đợt và ước tỷ lệ»: chọn số đợt → các đợt chưa thu chia đều phần còn lại
           (theo tỷ lệ: % đợt; theo khối lượng: khối lượng từng dòng), đợt cuối nhận phần lẻ; sửa đợt nào thì đợt cuối tự cân lại. */
        function uocDot(c) {
            var ds = dotHd(c).filter(function (y) { return y.SoDot > 0; }), mo = ds.filter(function (y) { return !y.DaThu; }); if (!mo.length) return;
            var hm = st.hm.filter(function (y) { return y.HopDongId === c.Id; }), t = gtHd(c), n = mo.length;
            tong();
            // chia KHỐI LƯỢNG từng dòng bảng giá (phần chưa thu) đều cho các đợt, đợt cuối nhận phần lẻ → tiền đợt = Σ giá trị các dòng, cộng đủ giá trị hợp đồng
            var chia = hm.map(function (h) {
                var sl = so(h.SoLuong) || 0, da = 0; ds.forEach(function (z) { if (z.DaThu) da += klDot(z, h) || 0; });
                var phan = Math.floor((sl - da) / n * 100) / 100;
                return { h: h, sl: sl, phan: phan, cuoi: Math.round((sl - da - phan * (n - 1)) * 100) / 100 };
            });
            mo.forEach(function (y, i) {
                var g = 0;
                y.KL = chia.map(function (x) { var k = i === n - 1 ? x.cuoi : x.phan; if (x.sl > 0) g += k / x.sl * x.h._sau; return { HangMucId: x.h.Id, KhoiLuong: k }; });
                y.TyLe = t > 0 ? g / t * 100 : Math.round(100 / n * 100) / 100;   // theo khối lượng: tyLeTheoKl tính lại khi vẽ
            });
        }
        // thực thu đợt = nghiệm thu − giữ lại bảo hành − thu hồi tạm ứng (dồn từ đợt đầu) — cùng cách tính với SP
        function tienDot() {
            st.hd.forEach(function (c) {
                var dk = dkHd(c), t = gtHd(c), tu = Math.round(t * (so(dk.TyLeTamUng) || 0) / 100), con = tu, gl = so(dk.TyLeGiuLai) || 0;
                var tyLe = dk.ThuHoiTU === "TYLE", rieng = dk.ThuHoiTU === "RIENG", kMax = Math.max.apply(null, [0].concat(dotHd(c).map(function (d) { return d.SoDot; })));
                // 14/12: tổng tiền các đợt = đúng giá trị hợp đồng — đợt cuối (chưa thu) giữ đủ số lẻ tỷ lệ để nhận phần làm tròn (máy chủ cũng ROUND(Tong × TyLe / 100))
                (function () {
                    var ds = dotHd(c).filter(function (d) { return d.SoDot > 0; }), cuoi = ds[ds.length - 1], tl = 0, truoc = 0;
                    if (!cuoi || cuoi.DaThu || !(t > 0)) return;
                    ds.forEach(function (d) { tl += so(d.TyLe) || 0; if (d !== cuoi) truoc += Math.round(t * (so(d.TyLe) || 0) / 100); });
                    if (Math.abs(tl - 100) < 0.02) cuoi.TyLe = (t - truoc) / t * 100;
                })();
                dotHd(c).forEach(function (d) {
                    if (d.SoDot === 0) { d._nt = tu; d._th = null; d._gl = null; d._thuc = d.DaThu && d.SoTienLuu != null ? d.SoTienLuu : tu; return; }
                    // 14/12 Đợt A: thu hồi tạm ứng «Theo tỷ lệ mỗi đợt» (đợt cuối thu phần còn lại) hoặc «Dồn vào các đợt đầu» (như cũ)
                    var nt = Math.round(t * (so(d.TyLe) || 0) / 100), g = Math.round(nt * gl / 100), th = tyLe && d.SoDot < kMax ? Math.round(tu * (so(d.TyLe) || 0) / 100) : rieng && d.SoDot < kMax ? Math.round(tu * (so(d.TyLeThuHoi) || 0) / 100) : con;
                    th = Math.max(0, Math.min(th, con, nt - g)); con -= th;
                    d._nt = nt; d._gl = g; d._th = th; d._thuc = nt - g - th;
                    if (d.DaThu && d.SoTienLuu != null) d._thuc = d.SoTienLuu;   // 14/12 Đợt A2: đợt đã thu / đã đề nghị hiện đúng số đang lưu (máy chủ không tính lại)
                });
            });
        }

        // 14/12 chủ dự án «thiết kế các mẫu trên và mẫu theo hình, cho dãy nút chọn»: các mẫu chỉ xem / in từ cùng số liệu bảng đợt —
        // Mẫu gọn (theo hình chủ dự án) · Mẫu 03.a/TT · Mẫu 04.a/TT · Mẫu 04.b/TT · Biên bản nghiệm thu khối lượng đợt. Bố cục theo NĐ 99/2021 — đối chiếu mẫu gốc trước khi nộp.
        // 14/12 chủ dự án «đặt lại tên cho phù hợp»: nút đầu = chỗ nhập (chia đợt), các nút sau = biểu in theo đúng tên chứng từ
        // 14/12 chủ dự án «đặt tên lại các mẫu, các mẫu không nhập gắn thành menu xổ xuống, nút menu cuối bên phải cùng dòng với tab»
        // phần tử thứ 4: 1 = tab (bảng nhập được), 0 = biểu mẫu in trong menu
        var MAU = [["bgdot", "far fa-th-list", "Bảng chi tiết", 1], ["dot", "far fa-edit", "Tóm tắt", 1], ["gon", "far fa-table", "Theo hạng mục", 1],
            ["banggia", "far fa-list-ol", "Bảng giá hợp đồng", 0], ["03a", "far fa-file-invoice", "Bảng xác định KL hoàn thành (03.a)", 0],
            ["04a", "far fa-file-invoice-dollar", "Giấy đề nghị thanh toán (04.a)", 0], ["04b", "far fa-undo-alt", "Giấy đề nghị thu hồi tạm ứng (04.b)", 0],
            ["bbnt", "far fa-file-signature", "Biên bản nghiệm thu khối lượng", 0]];   // 14/12 chủ dự án «phục hồi lại» tên cũ
        // 14/12 chủ dự án «các mẫu xuất trình bày để mọi người hiểu là chức năng gì»: mỗi biểu — dùng để làm gì · khi nào · ai ký / gửi đâu
        var MAU_MOTA = {
            dot: ["Nhập", "Tóm tắt: đặt số đợt, tỷ lệ tạm ứng, khối lượng / tỷ lệ từng đợt. Các biểu in bên phải lấy số liệu từ đây."],
            banggia: ["Khi ký / phụ lục hợp đồng", "Bảng giá hợp đồng: liệt kê Khối lượng chính → Hạng mục chính → Công việc con với ĐVT, số lượng, đơn giá, VAT, thành tiền. Đính kèm hợp đồng / phụ lục, gửi chủ đầu tư đối chiếu giá."],
            bgdot: ["Chia đợt trên Bảng giá", "Bảng chi tiết: trình bày như Bảng giá hợp đồng (Khối lượng chính → Hạng mục chính → Công việc con), bên phải là khối lượng và giá trị từng đợt. Ô trắng nhập khối lượng ngay trên bảng, đợt cuối tự nhận phần còn lại."],
            gon: ["Khi trình duyệt kế hoạch", "Theo hạng mục: một bảng tóm tắt các đợt — khối lượng từng hạng mục, giá trị nghiệm thu, thu hồi tạm ứng, thực thu. Dùng trình lãnh đạo / chủ đầu tư thống nhất lịch thanh toán."],
            "03a": ["Mỗi đợt nghiệm thu", "Bảng xác định giá trị khối lượng hoàn thành (03.a, theo NĐ 99/2021): khối lượng từng công việc đợt này, luỹ kế, còn lại. Hai bên ký, nộp kèm hồ sơ thanh toán."],
            "04a": ["Mỗi đợt thanh toán", "Giấy đề nghị thanh toán (04.a, theo NĐ 99/2021): số tiền đề nghị đợt đã chọn sau khi trừ tạm ứng, giữ lại. Chủ đầu tư ký, gửi Kho bạc / ngân hàng chi tiền."],
            "04b": ["Khi thu hồi tạm ứng", "Giấy đề nghị thu hồi tạm ứng (04.b, theo NĐ 99/2021): số tạm ứng đã nhận, thu hồi đợt này, còn phải thu hồi. Nộp cùng đề nghị thanh toán."],
            bbnt: ["Mỗi đợt nghiệm thu", "Biên bản nghiệm thu khối lượng: Bên A và Bên B xác nhận khối lượng hoàn thành đợt đã chọn. Ký trước khi lập 03.a / 04.a."]
        };
        function nutMau() {
            var k = st.kieuTT || "dot";
            var nut = function (m) { return "<button type='button' role='tab' aria-selected='" + (m[0] === k) + "' class='btn btn-light q3-nut" + (m[0] === k ? " q2-kieu-on" : "") + "' data-k='kieu-tt' data-v='" + m[0] + "' title='" + E((MAU_MOTA[m[0]] || ["", ""])[1]) + "'><i class='" + m[1] + "'></i> " + m[2] + "</button>"; };
            var mt = MAU_MOTA[k] || ["", ""]; if (k === "bgdot") mt = null;
            var mIn = MAU.filter(function (m) { return !m[3]; }), dangIn = mIn.filter(function (m) { return m[0] === k; })[0];
            var menu = "<div class='q2-mau-menu'><button type='button' class='btn btn-light q3-nut" + (dangIn ? " q2-kieu-on" : "") + "' data-k='mau-menu' aria-haspopup='true' aria-expanded='false'><i class='far fa-print'></i> " + (dangIn ? E(dangIn[2]) : "Biểu mẫu in") + " <i class='far fa-chevron-down'></i></button>" +
                "<div class='q2-mau-ds' role='menu' hidden><div class='q2-mau-ds-dau'><span>Biểu mẫu in</span><button type='button' class='q3-ic' data-k='mau-menu-tat' title='Đóng (Esc)' aria-label='Đóng'><i class='far fa-times'></i></button></div>" +
                mIn.map(function (m) { var mt0 = MAU_MOTA[m[0]] || ["", ""]; return "<button type='button' role='menuitem' class='q2-mau-muc" + (m[0] === k ? " q2-mau-muc-on" : "") + "' data-k='kieu-tt' data-v='" + m[0] + "'><i class='" + m[1] + "'></i><span><b>" + E(m[2]) + "</b><small>" + E(mt0[0]) + "</small></span></button>"; }).join("") + "</div></div>";
            return "<div class='q2-kieu-hang'><div class='q2-kieu' role='tablist' aria-label='Chọn bảng'>" + MAU.filter(function (m) { return m[3]; }).map(nut).join("") + "</div>" + menu + "</div>" +
                (mt ? "<div class='q2-kieu-mota'><i class='far fa-info-circle'></i><span><b>" + E(mt[0]) + "</b> — " + E(mt[1]) + "</span></div>" : "");
        }
        function docSo(n) {
            var CS = ["không", "một", "hai", "ba", "bốn", "năm", "sáu", "bảy", "tám", "chín"];
            var ba = function (x, day) { var tr = Math.floor(x / 100), ch = Math.floor(x % 100 / 10), dv = x % 10, p = [];
                if (tr > 0 || day) p.push(CS[tr] + " trăm"); if (ch > 1) p.push(CS[ch] + " mươi"); else if (ch === 1) p.push("mười"); else if (dv > 0 && (tr > 0 || day)) p.push("lẻ");
                if (dv > 0) p.push(dv === 1 && ch > 1 ? "mốt" : dv === 5 && ch > 0 ? "lăm" : CS[dv]); return p.join(" "); };
            n = Math.round(Math.abs(Number(n || 0))); if (!n) return "Không đồng";
            var g = [["tỷ", 1e9], ["triệu", 1e6], ["nghìn", 1e3], ["", 1]], p = [], dau = true;
            if (n >= 1e12) { p.push(docSo(Math.floor(n / 1e9)).replace(/ đồng$/, "").toLowerCase() + " tỷ"); n = n % 1e9; g = g.slice(1); dau = false; }
            g.forEach(function (x) { var v = Math.floor(n / x[1]); n = n % x[1]; if (v > 0) { p.push(ba(v, !dau) + (x[0] ? " " + x[0] : "")); dau = false; } });
            var t = p.join(" "); return t.charAt(0).toUpperCase() + t.slice(1) + " đồng";
        }
        // 14/12 chủ dự án «các bảng Điều khoản và kế hoạch thanh toán phải có dòng thuế giống Bảng giá hợp đồng»:
        // tách số sau thuế theo cơ cấu trước thuế / VAT của các dòng Bảng giá (nhóm theo mức VAT), phần lẻ dồn vào mức cuối để cộng lại đúng số sau thuế
        function tachThue(dsX, nt) {
            var S = 0, T = 0, m = {}, o = [];
            dsX.forEach(function (x) { var v = so(x.VAT) || 0, sa = x._sau || 0, tr = x._truoc || 0; S += sa; T += tr; if (!(v in m)) { m[v] = { v: v, vat: 0, n: 0 }; o.push(v); } m[v].vat += sa - tr; m[v].n++; });
            var truoc = S ? Math.round(nt * T / S) : nt, du = nt - truoc, ds = o.map(function (v) { return m[v]; }).filter(function (g) { return g.vat || o.length === 1; });
            ds.forEach(function (g, i) { g.tien = i === ds.length - 1 ? du : (S ? Math.round(nt * g.vat / S) : 0); du -= i === ds.length - 1 ? 0 : g.tien; });
            return { truoc: truoc, vat: ds };
        }
        function dongThueTT(dsX, nt, nTruoc, nSau, tenTong) {
            var t = tachThue(dsX, nt), sau = nSau ? "<td colspan='" + nSau + "'></td>" : "";
            return "<tr class='q2-vatdong q2-truocthue'><td colspan='" + nTruoc + "'><i class='far fa-calculator'></i> Cộng trước thuế" + (tenTong ? " <small>(" + tenTong + ")</small>" : "") + "</td><td class='q3-so'><b>" + fs(t.truoc, 0) + "</b></td>" + sau + "</tr>" +
                t.vat.map(function (g) { return "<tr class='q2-vatdong'><td colspan='" + nTruoc + "'><i class='far fa-percent'></i> Thuế VAT " + fs(g.v) + "% <small>(" + g.n + " công việc)</small></td><td class='q3-so'>" + fs(g.tien, 0) + "</td>" + sau + "</tr>"; }).join("");
        }
        function veMau(hds, nhomHd) {
            var k = st.kieuTT; if (!k) return "";
            var LA = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"], nhieu = hds.length > 1;
            var nhom = hds.map(function (c, ci) { var g = nhomHd[c.Id] || { hm: [] }, cot = []; g.hm.forEach(function (m) { cot = cot.concat(m.ds); }); return { c: c, la: LA[st.hd.indexOf(c)] || (ci + 1), hm: g.hm, cot: cot }; });
            var tat = []; nhom.forEach(function (n) { n.cot.forEach(function (x) { tat.push({ n: n, x: x }); }); });
            var soDot = 0; hds.forEach(function (c) { soDot = Math.max(soDot, parseInt(dkHd(c).SoDot, 10) || 0); });
            var ndot = []; for (var i = 1; i <= soDot; i++) ndot.push(i);
            var dot = function (c, kk) { return dotHd(c).filter(function (y) { return y.SoDot === kk; })[0] || null; };
            var cong = function (kk, f) { var v = 0; hds.forEach(function (c) { var d = dot(c, kk); if (d) v += f(d) || 0; }); return v; };
            var gt = 0; hds.forEach(function (c) { gt += gtHd(c); });
            var tienDong = function (n, x) { var sl = so(x.SoLuong) || 0, ck = 0, tr = 0, r = {}; ndot.forEach(function (k5) { var d = dot(n.c, k5), kl = d ? klDot(d, x) || 0 : 0; ck += kl;
                var t = sl > 0 ? (Math.abs(ck - sl) < 0.005 ? (x._sau || 0) : Math.round(ck / sl * (x._sau || 0))) : 0; r[k5] = { kl: kl, ck: ck, v: t - tr, lk: t }; tr = t; }); return r; };
            var TD = tat.map(function (o) { return tienDong(o.n, o.x); });
            // 14/12 «tính theo khối lượng cụ thể»: tiền đợt trong mẫu = đúng số đợt sẽ lưu (d._nt, máy chủ ROUND(Tổng × Tỷ lệ / 100)) —
            // phần chênh làm tròn dồn vào dòng có giá trị lớn nhất của đợt, luỹ kế tính lại
            nhom.forEach(function (n) { ndot.forEach(function (k5) { var d = dot(n.c, k5); if (!d || d._nt == null) return;
                var ids = [], cg = 0; tat.forEach(function (o, ti) { if (o.n === n) { ids.push(ti); cg += TD[ti][k5].v; } }); var lech = d._nt - cg;
                if (!lech || !ids.length || Math.abs(lech) > Math.max(1000, Math.abs(d._nt) * 0.001)) return;
                var lon = ids.reduce(function (a, ti) { return Math.abs(TD[ti][k5].v) > Math.abs(TD[a][k5].v) ? ti : a; }, ids[0]); TD[lon][k5].v += lech; }); });
            TD.forEach(function (t) { var lk = 0; ndot.forEach(function (k5) { lk += t[k5].v; t[k5].lk = lk; }); });
            var ntDot = function (kk) { var v = 0; TD.forEach(function (t) { v += t[kk] ? t[kk].v : 0; }); return v; };
            // STT giống Bảng giá hợp đồng: 1 hợp đồng → hạng mục I, II…, công việc 1, 2…; nhiều hợp đồng → hợp đồng I, II…, hạng mục 1, 2…, công việc I.1.1
            var sttHm = function (n, mi) { return nhieu ? String(mi + 1) : (LA[mi] || mi + 1); };
            var sttCv = function (n, mi, xi) { return nhieu ? n.la + "." + (mi + 1) + "." + (xi + 1) : String(xi + 1); };
            // 14/12 chủ dự án: cột khối lượng = tầng trên dòng «Hợp đồng chính — …» của Bảng giá, tầng dưới HẠNG MỤC (không lấy tên công việc con);
            // khối lượng = Σ công việc cùng ĐVT; khác ĐVT thì tính % theo giá trị
            var tomKl = function (ds) { var t = {}, o = []; ds.forEach(function (x) { var d = $.trim(x.DVT || ""); if (!(d in t)) { t[d] = 0; o.push(d); } t[d] += so(x.SoLuong) || 0; }); return o.map(function (d) { return fs(Math.round(t[d] * 100) / 100) + (d ? " " + E(d) : ""); }).join(" · "); };
            var hmCot = []; nhom.forEach(function (n) { n.hm.forEach(function (m) { var ids = []; tat.forEach(function (o, ti) { if (o.n === n && m.ds.indexOf(o.x) >= 0) ids.push(ti); });
                var dv = {}; m.ds.forEach(function (x) { dv[$.trim(x.DVT || "")] = 1; }); var dvt = Object.keys(dv).length === 1 ? Object.keys(dv)[0] : null;
                hmCot.push({ n: n, m: m, ids: ids, dvt: dvt, sl: m.ds.reduce(function (a, x) { return a + (so(x.SoLuong) || 0); }, 0), gt: m.ds.reduce(function (a, x) { return a + (x._sau || 0); }, 0) }); }); });
            var oHm = function (h, kk) { var kl = 0, v = 0; h.ids.forEach(function (ti) { kl += TD[ti][kk].kl; v += TD[ti][kk].v; });
                if (!kl && !v) return "–"; if (h.dvt !== null) return fs(Math.round(kl * 100) / 100) + (h.dvt ? " " + E(h.dvt) : "") + (h.sl ? " (" + fs(Math.round(kl / h.sl * 10000) / 100) + "%)" : "");
                return fs(h.gt ? Math.round(v / h.gt * 10000) / 100 : 0) + "% giá trị"; };
            // 14/12 chủ dự án «các ô trong các biểu cho phép tự cân chỉnh khối lượng nhưng vẫn đảm bảo tỷ lệ tạm ứng — linh hoạt»:
            // ô sửa ngay trong mẫu (đợt chưa thu); đợt cuối tự nhận phần còn lại, tạm ứng giữ nguyên, thu hồi tự tính lại
            var ptKl = function (d) { var c = d && st.hd.filter(function (y) { return y.Id === d.HopDongId; })[0]; return !!c && dkHd(c).PhuongThuc === "KHOILUONG"; };
            var sua0 = function (d) { if (st.ro || !d || d.SoDot < 1 || d.DaThu) return false;   // đợt cuối = phần còn lại (tự tính, không sửa)
                var c = st.hd.filter(function (y) { return y.Id === d.HopDongId; })[0], ds = c ? dotHd(c).filter(function (y) { return y.SoDot > 0; }) : [];
                return ds.length > 1 && ds[ds.length - 1] !== d; };
            var oNhap = function (d, thuoc, gt, hau, chu) { if (!sua0(d)) return chu;
                return "<span class='q2-hauto q2-hauto-nho q2-mau-sua'><input class='q3-o q3-so q2-mau-o' inputmode='decimal' data-d='" + st.dot.indexOf(d) + "' " + thuoc + " value='" + gt + "' title='Sửa trực tiếp — đợt cuối tự cân phần còn lại'><i>" + hau + "</i></span>"; };
            var tenHd = function (n) { return E(n.c.TenHopDong || "Hợp đồng") + (n.c.SoHopDong ? " (số " + E(n.c.SoHopDong) + ")" : ""); };
            var cdt = (function () { var d = $("#ChuDauTuId").data("kendoDropDownList"); return d && d.value() ? d.text() : ""; })(), tenDa = ctx.ten() || "";
            var kd = Math.max(1, Math.min(soDot || 1, st.mauDot || 1));
            var chonDot = soDot ? "<label class='q2-mau-dot'><span>Đợt</span><select class='q3-o' data-k='mau-dot'>" + ndot.map(function (x) { return "<option value='" + x + "'" + (x === kd ? " selected" : "") + ">Đợt " + x + "</option>"; }).join("") + "</select></label>" : "";
            var ten = (MAU.filter(function (m) { return m[0] === k; })[0] || [0, 0, "Mẫu"])[2];
            var dau = "<div class='q2-mau-thanh'>" + (/^(04a|04b|bbnt)$/.test(k) ? chonDot : "") + "<button type='button' class='btn btn-light q3-nut' data-k='mau-in' data-ten='" + E(ten) + "'><i class='far fa-print'></i> In / Lưu PDF</button></div>";
            var qh = "<div class='q2-mau-qh'>CỘNG HOÀ XÃ HỘI CHỦ NGHĨA VIỆT NAM<br>Độc lập - Tự do - Hạnh phúc<br>———————</div>";
            var ttChung = "<p>Tên dự án: <b>" + E(tenDa || "……………") + "</b><br>Chủ đầu tư: <b>" + E(cdt || "……………") + "</b><br>Số hợp đồng: <b>" + (nhom.map(function (n) { return E(n.c.SoHopDong || ""); }).filter(Boolean).join("; ") || "……………") + "</b></p>";
            var ky = function (a) { return "<div class='q2-mau-ky'>" + a.map(function (t) { return "<div><b>" + t + "</b><br><small>(Ký, ghi rõ họ tên" + (/CHỦ ĐẦU TƯ|BÊN/.test(t) ? ", đóng dấu" : "") + ")</small></div>"; }).join("") + "</div>"; };
            var b = "";
            if (k === "banggia") {   // 14/12 chủ dự án «thêm một mẫu trình bày dạng Bảng giá hợp đồng»: Khối lượng chính → Hạng mục chính → Công việc con, in được
                var cg = function (ds) { var r = { t: 0, v: 0, s: 0 }; ds.forEach(function (x) { r.t += x._truoc || 0; r.s += x._sau || 0; }); r.v = r.s - r.t; return r; };
                var dongTong = function (cls, stt, ten, ds) { var r = cg(ds); return "<tr class='" + cls + "'><td>" + stt + "</td><td colspan='5'><b>" + ten + "</b></td><td class='q3-so'><b>" + fs(Math.round(r.t), 0) + "</b></td><td></td><td class='q3-so'><b>" + fs(Math.round(r.v), 0) + "</b></td><td class='q3-so'><b>" + fs(Math.round(r.s), 0) + "</b></td></tr>"; };
                b = "<div class='q2-mau-tde'>BẢNG GIÁ HỢP ĐỒNG</div>" + ttChung + "<div class='q3-cuon'><table class='q3-bang q2-bang-mau'><thead><tr><th>STT</th><th>Nội dung công việc / Hạng mục</th><th>ĐVT</th><th class='q3-so'>SL</th><th class='q3-so'>Đơn giá chưa VAT</th><th class='q3-so'>Đơn giá có VAT</th><th class='q3-so'>Thành tiền trước thuế</th><th class='q3-so'>VAT (%)</th><th class='q3-so'>Tiền VAT</th><th class='q3-so'>Thành tiền sau thuế</th></tr></thead><tbody>";
                nhom.forEach(function (n) {
                    b += dongTong("q2-03a-hd", nhieu ? n.la : "", tenHd(n) + (n.c.SoHopDong ? "" : ""), n.cot);
                    n.hm.forEach(function (m, mi) { b += dongTong("q2-03a-hm", sttHm(n, mi), E(m.ten), m.ds);
                        m.ds.forEach(function (x, xi) { var sl = so(x.SoLuong) || 0;
                            b += "<tr><td>" + sttCv(n, mi, xi) + "</td><td>" + E(x.NoiDung || "") + "</td><td>" + E(x.DVT || "") + "</td><td class='q3-so'>" + fs(sl) + "</td><td class='q3-so'>" + fs(sl ? Math.round((x._truoc || 0) / sl) : 0, 0) + "</td><td class='q3-so'>" + fs(sl ? Math.round((x._sau || 0) / sl) : 0, 0) + "</td><td class='q3-so'>" + fs(Math.round(x._truoc || 0), 0) + "</td><td class='q3-so'>" + fs(so(x.VAT) || 0) + "%</td><td class='q3-so'>" + fs(Math.round((x._sau || 0) - (x._truoc || 0)), 0) + "</td><td class='q3-so'>" + fs(Math.round(x._sau || 0), 0) + "</td></tr>"; }); });
                });
                var tg = cg(tat.map(function (o) { return o.x; }));
                b += "</tbody><tfoot><tr class='q2-luyke'><td></td><td colspan='5'>Cộng trước thuế</td><td class='q3-so'>" + fs(Math.round(tg.t), 0) + "</td><td colspan='3'></td></tr><tr class='q2-luyke'><td></td><td colspan='7'>Thuế VAT</td><td class='q3-so'>" + fs(Math.round(tg.v), 0) + "</td><td></td></tr>" +
                    "<tr class='q2-tongcong'><td></td><td colspan='5'>Tổng cộng (" + hmCot.length + " hạng mục chính · " + tat.length + " công việc con)</td><td class='q3-so'>" + fs(Math.round(tg.t), 0) + "</td><td></td><td class='q3-so'>" + fs(Math.round(tg.v), 0) + "</td><td class='q3-so'><b>" + fs(Math.round(tg.s), 0) + "</b></td></tr></tfoot></table></div>" +
                    "<p>Giá trị sau thuế bằng chữ: <i>" + docSo(tg.s) + "</i>.</p>" + ky(["ĐẠI DIỆN BÊN B", "ĐẠI DIỆN BÊN A"]);
            }
            else if (!soDot) b = "<p class='q3-ghi'><i class='far fa-info-circle'></i> Chưa chia đợt — chọn số đợt ở «Tóm tắt».</p>";
            else if (k === "bgdot") {   // 14/12 chủ dự án «thêm một bảng thể hiện giống Bảng giá hợp đồng» + «format cũng giống bảng giá hợp đồng»: dùng đúng lớp / dòng của Bảng giá (q2-gia, q2-hd, q2-hmc, q2-con, q2-tongbg)
                var cD = function (ids, kk) { var v = 0; ids.forEach(function (ti) { v += TD[ti][kk].v || 0; }); return v; };
                var idsOf = function (ds) { var r = []; tat.forEach(function (o, ti) { if (ds.indexOf(o.x) >= 0) r.push(ti); }); return r; };
                var oDot = function (ids) { return ndot.map(function (kk) { return "<td></td><td class='q3-so'><b>" + fs(Math.round(cD(ids, kk)), 0) + "</b></td>"; }).join(""); };
                var sau = function (ds) { var v = 0; ds.forEach(function (x) { v += x._sau || 0; }); return v; };
                // 14/12 chủ dự án «cho hiện số liệu đối chiếu tương ứng của Bảng giá hợp đồng»: cộng các đợt ↔ Bảng giá (khối lượng · giá trị · chênh lệch)
                var dc = function (ds, kl, sl, dvt) { var ids = idsOf(ds), v = 0; ndot.forEach(function (kk) { v += cD(ids, kk); }); var bg = Math.round(sau(ds)), lech = Math.round(v) - bg;
                    var klCell = kl == null ? "<td></td>" : "<td class='q3-so'>" + fs(Math.round(kl * 100) / 100) + (dvt ? " <small>" + E(dvt) + "</small>" : "") + "</td>";
                    var lkl = kl == null ? 0 : Math.round((kl - sl) * 100) / 100;
                    var ok = !lech && !lkl;
                    return klCell + "<td class='q3-so'>" + fs(Math.round(v), 0) + "</td><td class='q3-so q2-dc" + (ok ? " q2-dc-ok" : " q2-dc-lech") + "'>" + (ok ? "<i class='fas fa-check-circle'></i> Khớp" : (lkl ? fs(lkl) + (dvt ? " " + E(dvt) : "") + " · " : "") + (lech > 0 ? "+" : "") + fs(lech, 0)) + "</td>"; };
                var klTong = function (x, t) { var k0 = 0; ndot.forEach(function (y) { k0 += t[y].kl || 0; }); return k0; };
                b = "<div class='q3-cuon'><table class='q3-bang'><thead><tr><th class='q3-stt' rowspan='2'>STT</th><th rowspan='2'>Nội dung công việc / Hạng mục</th><th class='q2-dvt' rowspan='2'>ĐVT</th><th class='q3-so' rowspan='2'>SL</th><th class='q3-so' rowspan='2'>ĐG có VAT</th><th class='q3-so' rowspan='2'>Thành tiền<br>sau thuế (VNĐ)</th>" +
                    ndot.map(function (x) { return "<th colspan='2'>Đợt " + x + "</th>"; }).join("") + "<th colspan='3' class='q2-dc-dau'>Đối chiếu Bảng giá hợp đồng</th></tr><tr>" + ndot.map(function () { return "<th class='q3-so'>Khối lượng</th><th class='q3-so'>Giá trị (VNĐ)</th>"; }).join("") +
                    "<th class='q3-so q2-dc-dau'>Cộng KL các đợt</th><th class='q3-so q2-dc-dau'>Cộng giá trị các đợt</th><th class='q3-so q2-dc-dau'>Chênh lệch</th></tr></thead><tbody>";
                nhom.forEach(function (n) {
                    b += "<tr class='q2-hd" + (nhieu ? "" : " q2-hd-chinh") + "'><td class='q3-stt'>" + (nhieu ? n.la : "") + "</td><td colspan='4'><div class='q2-hd-o'><i class='far fa-file-contract q2-hd-ic' aria-hidden='true'></i><b>" + E(n.c.TenHopDong || "Khối lượng chính") + "</b>" + (n.c.SoHopDong ? " <small>số " + E(n.c.SoHopDong) + "</small>" : "") + "</div></td><td class='q3-so'><b>" + fs(Math.round(sau(n.cot)), 0) + "</b></td>" + oDot(idsOf(n.cot)) + dc(n.cot, null) + "</tr>";
                    n.hm.forEach(function (m, mi) {
                        b += "<tr class='q2-hmc'><td class='q3-stt'>" + sttHm(n, mi) + "</td><td colspan='4'><div class='q2-hmc-o'><i class='far fa-layer-group' aria-hidden='true'></i><b>" + E(m.ten) + "</b> <small>" + m.ds.length + " công việc con</small></div></td><td class='q3-so'>" + fs(Math.round(sau(m.ds)), 0) + "</td>" + oDot(idsOf(m.ds)) + dc(m.ds, null) + "</tr>";
                        m.ds.forEach(function (x, xi) { var sl = so(x.SoLuong) || 0, t = TD[tat.findIndex(function (o) { return o.x === x; })];
                            b += "<tr class='q2-con'><td class='q3-stt'>" + sttCv(n, mi, xi) + "</td><td class='q2-ten'>" + E(x.NoiDung || "") + "</td><td>" + E(x.DVT || "") + "</td><td class='q3-so'>" + fs(sl) + "</td><td class='q3-so'>" + fs(sl ? Math.round((x._sau || 0) / sl) : 0, 0) + "</td><td class='q3-so'>" + fs(Math.round(x._sau || 0), 0) + "</td>" +
                                ndot.map(function (y) { var d = dot(n.c, y), kl = t[y].kl; return "<td class='q3-so'>" + oNhap(d, "data-mcv='" + E(x.Id) + "'", fs(kl), E(x.DVT || ""), kl ? fs(kl) + (sl ? "<small class='q2-pt'>" + fs(Math.round(kl / sl * 10000) / 100) + "%</small>" : "") : "–") + "</td><td class='q3-so'>" + (t[y].v ? fs(t[y].v, 0) : "–") + "</td>"; }).join("") + dc([x], klTong(x, t), sl, x.DVT) + "</tr>"; });
                    });
                });
                var tgS = 0; tat.forEach(function (o) { tgS += o.x._sau || 0; });
                var ft = function (cls, ic, ten, f) { return "<tr class='" + cls + "'><td class='q3-stt'></td><td colspan='5'><i class='far " + ic + "'></i> " + ten + "</td>" + ndot.map(function (kk) { var v = cong(kk, f); return "<td></td><td class='q3-so'>" + (v ? fs(Math.round(v), 0) : "–") + "</td>"; }).join("") + "<td colspan='3'></td></tr>"; };
                var tatX = tat.map(function (o) { return o.x; }), allIds = tat.map(function (o, ti) { return ti; });
                var tDot = {}; ndot.forEach(function (kk) { tDot[kk] = tachThue(tatX, Math.round(cD(allIds, kk))); });
                var tBg = tachThue(tatX, Math.round(tgS)), sumDot = function (f) { var v = 0; ndot.forEach(function (kk) { v += f(tDot[kk]); }); return v; };
                var dThue = "<tr class='q2-vatdong q2-truocthue'><td class='q3-stt'></td><td colspan='4'><i class='far fa-calculator'></i> Cộng trước thuế</td><td class='q3-so'><b>" + fs(tBg.truoc, 0) + "</b></td>" +
                    ndot.map(function (kk) { return "<td></td><td class='q3-so'>" + fs(tDot[kk].truoc, 0) + "</td>"; }).join("") + "<td></td><td class='q3-so'>" + fs(sumDot(function (t) { return t.truoc; }), 0) + "</td><td></td></tr>" +
                    tBg.vat.map(function (g, gi) { return "<tr class='q2-vatdong'><td class='q3-stt'></td><td colspan='4'><i class='far fa-percent'></i> Thuế VAT " + fs(g.v) + "% <small>(" + g.n + " công việc)</small></td><td class='q3-so'>" + fs(g.tien, 0) + "</td>" +
                        ndot.map(function (kk) { var x2 = tDot[kk].vat[gi]; return "<td></td><td class='q3-so'>" + (x2 ? fs(x2.tien, 0) : "–") + "</td>"; }).join("") + "<td></td><td class='q3-so'>" + fs(sumDot(function (t) { return t.vat[gi] ? t.vat[gi].tien : 0; }), 0) + "</td><td></td></tr>"; }).join("");
                b += "</tbody><tfoot>" + dThue + ft("q2-vatdong", "fa-undo-alt", "Thu hồi tạm ứng", function (d) { return d._th; }) + ft("q2-vatdong", "fa-shield-alt", "Giữ lại bảo hành", function (d) { return d._gl; }) + ft("q2-vatdong q2-truocthue", "fa-hand-holding-usd", "Thực thu", function (d) { return d._thuc; }) +
                    "<tr class='q2-tongbg'><td class='q3-stt'></td><td colspan='4'><i class='far fa-check-circle'></i> Tổng cộng <small>(" + hmCot.length + " hạng mục chính · " + tat.length + " công việc con)</small></td><td class='q3-so'>" + fs(Math.round(tgS), 0) + "</td>" +
                    ndot.map(function (kk) { return "<td class='q3-so'>" + fs(gt ? Math.round(ntDot(kk) / gt * 10000) / 100 : 0) + "%</td><td class='q3-so'>" + fs(ntDot(kk), 0) + "</td>"; }).join("") + dc(tat.map(function (o) { return o.x; }), null) + "</tr></tfoot></table></div>";
            }
            else if (k === "gon") {   // theo hình chủ dự án
                b = "<div class='q3-cuon'><table class='q3-bang q2-bang-mau'><thead><tr><th rowspan='3'>Đợt</th><th rowspan='3'>Nội dung thanh toán / Điều kiện</th><th rowspan='3' class='q3-so'>Tỷ lệ giá trị<br>hợp đồng</th><th colspan='" + hmCot.length + "'>Khối lượng thanh toán theo từng mục</th><th rowspan='3' class='q3-so'>Giá trị nghiệm thu<br>(sau thuế)</th><th rowspan='3' class='q3-so'>Thu hồi tạm ứng</th><th rowspan='3' class='q3-so q2-thucthu'>Giá trị thực thu<br>(sau thuế)</th></tr>" +
                    "<tr>" + nhom.map(function (n) { return n.hm.length ? "<th colspan='" + n.hm.length + "' class='q2-kl-hd'><i class='far fa-file-contract'></i> " + tenHd(n) + "<br><small>(" + tomKl(n.cot) + ")</small></th>" : ""; }).join("") + "</tr>" +
                    "<tr>" + hmCot.map(function (h) { return "<th class='q2-kl-hm'><i class='far fa-layer-group'></i> " + E(h.m.ten) + "<br><small>(" + tomKl(h.m.ds) + ")</small></th>"; }).join("") + "</tr></thead><tbody>";
                var tu = cong(0, function (d) { return d._thuc; });
                b += "<tr><td>Tạm ứng</td><td>" + E((dot(hds[0], 0) || {}).MocDieuKien || "Tạm ứng hợp đồng") + "</td><td class='q3-so'>" + fs(gt > 0 ? Math.round(tu / gt * 10000) / 100 : 0) + "%</td>" + hmCot.map(function () { return "<td class='q3-so'>–</td>"; }).join("") + "<td class='q3-so'>–</td><td class='q3-so'>–</td><td class='q3-so q2-thucthu'><b>" + fs(tu, 0) + "</b></td></tr>";
                var tTh = 0, tTT = tu;
                ndot.forEach(function (kk) { var nt = ntDot(kk), th = cong(kk, function (d) { return d._th; }), gl = cong(kk, function (d) { return d._gl; }), d0 = dot(hds[0], kk) || {};
                    tTh += th; tTT += nt - th - gl;
                    var tlD = gt > 0 ? Math.round(nt / gt * 10000) / 100 : 0, mot = !nhieu ? dot(hds[0], kk) : null;
                    b += "<tr><td>Đợt " + kk + "</td><td>" + E(d0.MocDieuKien || (kk === soDot ? "Thanh toán khi hoàn thành hợp đồng" : "Thanh toán theo khối lượng nghiệm thu")) + "</td><td class='q3-so'>" + (ptKl(mot) ? fs(tlD) + "%" : oNhap(mot, "data-mtl='1'", fs(tlD), "%", fs(tlD) + "%")) + "</td>" +
                        hmCot.map(function (h) { var d = dot(h.n.c, kk), kl = 0; h.ids.forEach(function (ti) { kl += TD[ti][kk].kl; });
                            if (h.dvt === null || !h.sl) return "<td class='q3-so'>" + oHm(h, kk) + "</td>";
                            var pt = Math.round(kl / h.sl * 10000) / 100;   // 14/12 chủ dự án: ô nhập là KHỐI LƯỢNG, tỷ lệ % tự tính cho khớp
                            return "<td class='q3-so'>" + oNhap(d, "data-mhm='" + E(h.m.ds.map(function (x) { return x.Id; }).join(",")) + "' data-mhmsl='" + h.sl + "'", fs(Math.round(kl * 100) / 100), E(h.dvt || ""), oHm(h, kk)) + (sua0(d) ? "<small class='q2-pt'>" + fs(pt) + "%</small>" : "") + "</td>"; }).join("") +
                        "<td class='q3-so'>" + fs(nt, 0) + "</td><td class='q3-so'>" + (th ? fs(th, 0) : "–") + "</td><td class='q3-so q2-thucthu'><b>" + fs(nt - th - gl, 0) + "</b></td></tr>"; });
                b += "</tbody><tfoot>" + dongThueTT(tat.map(function (o) { return o.x; }), gt, 3 + hmCot.length, 2) + "<tr class='q2-tongcong'><td colspan='2'><i class='far fa-check-circle'></i> Tổng cộng</td><td class='q3-so'>100%</td>" + hmCot.map(function (h) { return "<td class='q3-so'>" + tomKl(h.m.ds) + " (100%)</td>"; }).join("") +
                    "<td class='q3-so'>" + fs(gt, 0) + "</td><td class='q3-so'>" + fs(tTh, 0) + "</td><td class='q3-so q2-thucthu'><b>" + fs(tTT, 0) + "</b></td></tr></tfoot></table></div>";
            } else if (k === "03a") {   // Mẫu 03.a/TT: hợp đồng → hạng mục → công việc × (HĐ · từng đợt · luỹ kế · còn lại)
                b = "<div class='q2-mau-tde'>BẢNG XÁC ĐỊNH GIÁ TRỊ KHỐI LƯỢNG CÔNG VIỆC HOÀN THÀNH</div>" + ttChung + "<div class='q3-cuon'><table class='q3-bang q2-bang03a'><thead><tr><th rowspan='2'>STT</th><th rowspan='2'>Tên công việc</th><th rowspan='2'>ĐVT</th><th colspan='3'>Theo hợp đồng</th>" +
                    ndot.map(function (x) { return "<th colspan='2'>Đợt " + x + "</th>"; }).join("") + "<th colspan='2'>Luỹ kế các đợt</th><th colspan='2'>Còn lại</th></tr><tr><th>Khối lượng</th><th>Đơn giá</th><th>Thành tiền</th>" +
                    ndot.map(function () { return "<th>Khối lượng</th><th>Thành tiền</th>"; }).join("") + "<th>Khối lượng</th><th>Thành tiền</th><th>Khối lượng</th><th>Thành tiền</th></tr></thead><tbody>";
                var tong = function (cls, stt, t, ids) { var hd = 0, dd = {}, lk = 0; ids.forEach(function (ti) { hd += tat[ti].x._sau || 0; ndot.forEach(function (x) { dd[x] = (dd[x] || 0) + TD[ti][x].v; lk += TD[ti][x].v; }); });
                    return "<tr class='" + cls + "'><td>" + stt + "</td><td colspan='4'><b>" + t + "</b></td><td class='q3-so'><b>" + fs(hd, 0) + "</b></td>" + ndot.map(function (x) { return "<td></td><td class='q3-so'><b>" + fs(dd[x] || 0, 0) + "</b></td>"; }).join("") + "<td></td><td class='q3-so'><b>" + fs(lk, 0) + "</b></td><td></td><td class='q3-so'><b>" + fs(hd - lk, 0) + "</b></td></tr>"; };
                var idx = function (f) { var r = []; tat.forEach(function (o, ti) { if (f(o)) r.push(ti); }); return r; };
                nhom.forEach(function (n) {
                    b += tong("q2-03a-hd", nhieu ? n.la : "", tenHd(n), idx(function (o) { return o.n === n; }));
                    n.hm.forEach(function (m, mi) { b += tong("q2-03a-hm", sttHm(n, mi), E(m.ten), idx(function (o) { return m.ds.indexOf(o.x) >= 0; }));
                        m.ds.forEach(function (x, xi) { var ti = tat.map(function (o) { return o.x; }).indexOf(x), t = TD[ti], sl = so(x.SoLuong) || 0, lk = ndot.length ? t[soDot].ck : 0, lt = ndot.length ? t[soDot].lk : 0;
                            b += "<tr><td>" + sttCv(n, mi, xi) + "</td><td>" + E(x.NoiDung || "") + "</td><td>" + E(x.DVT || "") + "</td><td class='q3-so'>" + fs(sl) + "</td><td class='q3-so'>" + fs(sl ? Math.round((x._sau || 0) / sl) : 0, 0) + "</td><td class='q3-so'>" + fs(x._sau || 0, 0) + "</td>" +
                                ndot.map(function (y) { var d = dot(n.c, y); return "<td class='q3-so'>" + oNhap(d, "data-mcv='" + E(x.Id) + "'", fs(t[y].kl), E(x.DVT || ""), t[y].kl ? fs(t[y].kl) : "–") + "</td><td class='q3-so'>" + (t[y].v ? fs(t[y].v, 0) : "–") + "</td>"; }).join("") +
                                "<td class='q3-so'>" + fs(Math.round(lk * 100) / 100) + "</td><td class='q3-so'>" + fs(lt, 0) + "</td><td class='q3-so'>" + fs(Math.round((sl - lk) * 100) / 100) + "</td><td class='q3-so'>" + fs((x._sau || 0) - lt, 0) + "</td></tr>"; }); });
                });
                b += "</tbody><tfoot>" + tong("q2-tongcong", "", "Tổng cộng", tat.map(function (o, ti) { return ti; }));
                var dongSo = function (t, f) { return "<tr class='q2-luyke'><td></td><td colspan='5'>" + t + "</td>" + ndot.map(function (x) { return "<td></td><td class='q3-so'>" + fs(f(x), 0) + "</td>"; }).join("") + "<td colspan='4'></td></tr>"; };
                var th = function (x) { return cong(x, function (d) { return d._th; }); }, gl = function (x) { return cong(x, function (d) { return d._gl; }); };
                b += dongSo("Giá trị khối lượng hoàn thành đợt này (sau thuế)", ntDot) + dongSo("Thu hồi tạm ứng", th) + dongSo("Giữ lại bảo hành", gl) + dongSo("<b>Giá trị đề nghị thanh toán đợt này</b>", function (x) { return ntDot(x) - th(x) - gl(x); }) +
                    "<tr class='q2-luyke'><td></td><td colspan='" + (9 + ndot.length * 2) + "'>Tạm ứng theo hợp đồng: <b>" + fs(cong(0, function (d) { return d._thuc; }), 0) + "</b> đ</td></tr></tfoot></table></div>" + ky(["ĐẠI DIỆN NHÀ THẦU", "ĐẠI DIỆN CHỦ ĐẦU TƯ"]);
            } else if (k === "04a") {   // Mẫu 04.a/TT: giấy đề nghị thanh toán đợt kd
                var lkTr = 0, thTr = 0; for (var x1 = 1; x1 < kd; x1++) { lkTr += ntDot(x1); thTr += cong(x1, function (d) { return d._th; }); }
                var nt1 = ntDot(kd), th1 = cong(kd, function (d) { return d._th; }), gl1 = cong(kd, function (d) { return d._gl; }), tu0 = cong(0, function (d) { return d._thuc; }), dn = nt1 - th1 - gl1;
                var R = [["1", "Giá trị hợp đồng (sau thuế)", gt], ["2", "Giá trị tạm ứng theo hợp đồng", tu0], ["3", "Luỹ kế giá trị khối lượng hoàn thành đến hết đợt trước", lkTr], ["4", "Luỹ kế đã thu hồi tạm ứng đến hết đợt trước", thTr],
                    ["5", "Giá trị khối lượng hoàn thành đợt này", nt1], ["6", "Thu hồi tạm ứng đợt này", th1], ["7", "Giữ lại bảo hành đợt này", gl1], ["8", "<b>Giá trị đề nghị thanh toán đợt này (8 = 5 − 6 − 7)</b>", dn],
                    ["9", "Luỹ kế giá trị khối lượng hoàn thành đến hết đợt này (9 = 3 + 5)", lkTr + nt1], ["10", "Tạm ứng còn lại chưa thu hồi (10 = 2 − 4 − 6)", tu0 - thTr - th1]];
                b = qh + "<div class='q2-mau-tde'>GIẤY ĐỀ NGHỊ THANH TOÁN — ĐỢT " + kd + "</div><p style='text-align:center'>Kính gửi: <b>" + E(cdt || "……………") + "</b></p>" + ttChung +
                    "<table class='q3-bang q2-bang-mau'><thead><tr><th>STT</th><th>Nội dung</th><th class='q3-so'>Số tiền (đồng)</th></tr></thead><tbody>" + R.map(function (r) { return "<tr><td>" + r[0] + "</td><td>" + r[1] + "</td><td class='q3-so'>" + fs(r[2], 0) + "</td></tr>"; }).join("") + "</tbody></table>" +
                    "<p>Số tiền đề nghị thanh toán đợt này bằng chữ: <i>" + docSo(dn) + "</i>.</p>" + ky(["KẾ TOÁN", "ĐẠI DIỆN NHÀ THẦU"]);
            } else if (k === "04b") {   // Mẫu 04.b/TT: giấy đề nghị thu hồi tạm ứng đợt kd
                var tth = 0;
                b = qh + "<div class='q2-mau-tde'>GIẤY ĐỀ NGHỊ THU HỒI TẠM ỨNG — ĐỢT " + kd + "</div><p style='text-align:center'>Kính gửi: <b>" + E(cdt || "……………") + "</b></p>" + ttChung +
                    "<table class='q3-bang q2-bang-mau'><thead><tr><th>STT</th><th>Khối lượng chính</th><th class='q3-so'>Tạm ứng đã nhận</th><th class='q3-so'>Đã thu hồi đến hết đợt trước</th><th class='q3-so'>Thu hồi đợt này</th><th class='q3-so'>Luỹ kế đã thu hồi</th><th class='q3-so'>Còn phải thu hồi</th></tr></thead><tbody>" +
                    nhom.map(function (n, ni) { var tu = (dot(n.c, 0) || {})._thuc || 0, tr = 0; for (var x2 = 1; x2 < kd; x2++) tr += (dot(n.c, x2) || {})._th || 0; var ky0 = (dot(n.c, kd) || {})._th || 0; tth += ky0;
                        return "<tr><td>" + (ni + 1) + "</td><td>" + tenHd(n) + "</td><td class='q3-so'>" + fs(tu, 0) + "</td><td class='q3-so'>" + fs(tr, 0) + "</td><td class='q3-so'><b>" + fs(ky0, 0) + "</b></td><td class='q3-so'>" + fs(tr + ky0, 0) + "</td><td class='q3-so'>" + fs(tu - tr - ky0, 0) + "</td></tr>"; }).join("") +
                    "</tbody></table><p>Số tiền thu hồi tạm ứng đợt này bằng chữ: <i>" + docSo(tth) + "</i>.</p>" + ky(["KẾ TOÁN", "ĐẠI DIỆN NHÀ THẦU"]);
            } else if (k === "bbnt") {   // biên bản nghiệm thu khối lượng hoàn thành đợt kd
                var tv = 0;
                b = qh + "<div class='q2-mau-tde'>BIÊN BẢN NGHIỆM THU KHỐI LƯỢNG HOÀN THÀNH — ĐỢT " + kd + "</div>" + ttChung +
                    "<p>Căn cứ hợp đồng nêu trên; hôm nay, ngày …… tháng …… năm ……, tại ……………………, chúng tôi gồm:</p>" +
                    "<p><b>Bên A (Chủ đầu tư): " + E(cdt || "……………") + "</b><br>Ông/Bà: …………………… Chức vụ: ……………………<br>Ông/Bà: …………………… Chức vụ: ……………………</p>" +
                    "<p><b>Bên B (Nhà thầu): ……………………</b><br>Ông/Bà: …………………… Chức vụ: ……………………<br>Ông/Bà: …………………… Chức vụ: ……………………</p>" +
                    "<p>Cùng tiến hành nghiệm thu khối lượng công việc hoàn thành đợt " + kd + " như sau:</p>" +
                    "<div class='q3-cuon'><table class='q3-bang q2-bang-mau'><thead><tr><th>STT</th><th>Nội dung công việc</th><th>ĐVT</th><th class='q3-so'>Khối lượng theo hợp đồng</th><th class='q3-so'>Nghiệm thu đợt này</th><th class='q3-so'>Luỹ kế đến đợt này</th><th class='q3-so'>Tỷ lệ luỹ kế</th><th class='q3-so'>Giá trị đợt này (sau thuế)</th></tr></thead><tbody>" +
                    nhom.map(function (n) { return "<tr class='q2-03a-hd'><td>" + (nhieu ? n.la : "") + "</td><td colspan='7'><b>" + tenHd(n) + "</b></td></tr>" + n.hm.map(function (m, mi) {
                        return "<tr class='q2-03a-hm'><td>" + sttHm(n, mi) + "</td><td colspan='7'><b>" + E(m.ten) + "</b></td></tr>" + m.ds.map(function (x, xi) { var ti = tat.map(function (o) { return o.x; }).indexOf(x), o = tat[ti], t = TD[ti][kd], sl = so(o.x.SoLuong) || 0; tv += t.v;
                        return "<tr><td>" + sttCv(n, mi, xi) + "</td><td>" + E(o.x.NoiDung || "") + "</td><td>" + E(o.x.DVT || "") + "</td><td class='q3-so'>" + fs(sl) + "</td><td class='q3-so'>" + oNhap(dot(n.c, kd), "data-mcv='" + E(x.Id) + "'", fs(t.kl), E(x.DVT || ""), "<b>" + fs(t.kl) + "</b>") + "</td><td class='q3-so'>" + fs(Math.round(t.ck * 100) / 100) + "</td><td class='q3-so'>" + (sl ? fs(Math.round(t.ck / sl * 10000) / 100) + "%" : "–") + "</td><td class='q3-so'>" + fs(t.v, 0) + "</td></tr>"; }).join(""); }).join(""); }).join("") +
                    "</tbody><tfoot><tr class='q2-tongcong'><td colspan='7'>Cộng giá trị nghiệm thu đợt " + kd + "</td><td class='q3-so'><b>" + fs(tv, 0) + "</b></td></tr></tfoot></table></div>" +
                    "<p>Bằng chữ: <i>" + docSo(tv) + "</i>.</p><p><b>Kết luận:</b> Khối lượng công việc trên đã hoàn thành, đạt yêu cầu theo hợp đồng; đồng ý nghiệm thu làm cơ sở thanh toán đợt " + kd + ".</p>" +
                    "<p>Biên bản lập thành …… bản có giá trị như nhau, mỗi bên giữ …… bản.</p>" + ky(["ĐẠI DIỆN BÊN A", "ĐẠI DIỆN BÊN B"]);
            }
            b = b.replace(/<td class='q3-so'>(?=<span class='q2-hauto q2-hauto-nho q2-mau-sua')/g, "<td class='q3-so q2-o-nhap'>");   // 14/12 ô nhập được không bôi sọc
            if (k === "bgdot") return "<div class='q2-mau q2-mau-sheet q3-kh q2-gia'>" + b + "</div>";   // 14/12 chủ dự án «bỏ các tiêu đề chỉ để sheet thôi»
            return "<div class='q2-mau'>" + dau + "<div class='q2-mau-giay'>" + b + "</div>" +
                (/^(03a|04a|04b)$/.test(k) ? "<p class='q3-ghi'><i class='far fa-info-circle'></i> Bố cục theo biểu mẫu kèm Nghị định 99/2021/NĐ-CP (dự án vốn đầu tư công) — đối chiếu mẫu gốc của Kho bạc / chủ đầu tư trước khi nộp. Ô nền trắng sửa được ngay trong biểu, ô sọc tự tính — cùng số liệu «Tóm tắt».</p>" : "<p class='q3-ghi'><i class='far fa-info-circle'></i> Ô nền trắng sửa được ngay trong biểu, ô sọc tự tính — cùng số liệu «Tóm tắt».</p>") + "</div>";
        }

        /* 16/12/2026 thiết kế 4 tab: tab 02 = bảng giá phẳng theo Phân loại ($g), tab 03 = tiến độ thanh toán ($tt) — CHUNG một bộ số liệu `st`:
           sửa số lượng / đơn giá ở tab 02 thì khối lượng, tiền từng đợt ở tab 03 tự tính lại; lưu một lần (hdgt-luu). */
        function plDs() {   // «Phân loại» = Dịch vụ / Hạng mục chính (danh mục Loại dự án) — mọi ô ở tab 01, kèm mã đang dùng
            var ds = (ctx.dichVuTat && ctx.dichVuTat()) || [], co = {};
            if (!ds.length) ds = (st.loai || []).map(function (l) { return { Ma: String(l.Ma || "").toUpperCase(), Ten: l.TenGoi }; });
            ds = ds.slice(); ds.forEach(function (d) { co[d.Ma] = 1; });
            st.hm.forEach(function (h) { if (h.MaDichVu && !co[h.MaDichVu]) { co[h.MaDichVu] = 1; ds.push({ Ma: h.MaDichVu, Ten: tenDv(h.MaDichVu) }); } });
            return ds;
        }
        function tenPl(ma) { var x = plDs().filter(function (d) { return d.Ma === ma; })[0]; return x ? x.Ten : "Chưa phân loại"; }
        function oPl(x) {
            return "<select class='q3-o' data-f='MaDichVu' aria-label='Phân loại'" + (x.LaConLai ? " disabled" : "") + "><option value=''>" + (x.LaConLai ? "Chung" : "Chọn…") + "</option>" +
                plDs().map(function (d) { return "<option value='" + E(d.Ma) + "'" + (d.Ma === x.MaDichVu ? " selected" : "") + ">" + E(d.Ten) + "</option>"; }).join("") + "</select>";
        }
        function vatChung() { if (st.dk.VATChung == null) st.dk.VATChung = st.hm.length ? vatChinh(st.hm) : 8; return so(st.dk.VATChung); }
        function hdCua(id) { return st.hd.filter(function (c) { return String(c.Id) === String(id); })[0]; }
        function ve() {
            chuanCay(); canDoi(); khungDot();
            st.hd.forEach(function (c) {   // thêm / sửa dòng sau khi đã chia đợt → đợt cuối (chưa thu) nhận phần còn lại
                var ds = dotHd(c).filter(function (y) { return y.SoDot > 0; }); if (ds.length < 2 || ds[ds.length - 1].DaThu) return;
                var hmC = st.hm.filter(function (y) { return y.HopDongId === c.Id; });
                if (hmC.some(function (h) { var t = 0; ds.forEach(function (y) { t += klDot(y, h) || 0; }); return Math.abs(t - (so(h.SoLuong) || 0)) > 0.005; })) canDotCuoi(ds[0]);
            });
            var t = tong(); tyLeTheoKl(); tienDot();
            var y = $g.find(".q3-cuon").first().scrollTop();
            vaHtml($g, veGia(t)); vaHtml($tt, veTT());
            luoiExcel($g); $g.find("tr.q3-xl-cot").remove(); $g.find(".q3-cuon").first().scrollTop(y || 0);
            if (ctx.dau) ctx.dau({ gt: st.hd.reduce(function (a, c) { return a + gtHd(c); }, 0), truoc: t.truoc, vat: t.vat });
        }
        function bangBao() {   // kế hoạch đã trình / duyệt → báo trước khi sửa
            return st.ttKh === 2 ? "<p class='q4-bao'><i class='far fa-lock'></i> Kế hoạch thực hiện đã duyệt — đổi giá trị hợp đồng sẽ phải ghi lý do; kế hoạch không tự đổi theo.</p>"
                : st.ttKh === 1 ? "<p class='q4-bao'><i class='far fa-hourglass-half'></i> Kế hoạch thực hiện đang chờ duyệt — thay đổi ở đây có thể làm lệch kế hoạch đã trình.</p>" : "";
        }
        function menu(ds) {   // menu «⋯» dùng chung: [khoá, biểu tượng, chữ, thuộc tính thêm]
            return "<details class='q4-menu'><summary class='btn btn-light q3-nut q2-chiico' title='Chức năng khác' aria-label='Chức năng khác'><i class='far fa-ellipsis-h'></i></summary><div class='q4-menu-ds' role='menu'>" +
                ds.filter(Boolean).map(function (m) { return "<button type='button' role='menuitem' data-k='" + m[0] + "'" + (m[3] || "") + "><i class='" + m[1] + "'></i>" + E(m[2]) + "</button>"; }).join("") + "</div></details>";
        }
        function thanhHd(c, ci) {   // hợp đồng chính: tên · số · giá trị + đối chiếu với tổng bảng giá
            var cua = st.hm.filter(function (x) { return x.HopDongId === c.Id; }), tg = Math.round(cong(cua).sau), gt = so(c.GiaTri), l = gt > 0 ? Math.round(gt) - tg : 0, n = soTep(c);
            return "<div class='q4-hd' data-hdi='" + ci + "'>" + (st.hd.length > 1 ? "<b>" + E(c.TenHopDong || "Hợp đồng " + (ci + 1)) + "</b>" : "") +
                "<label class='q4-hd-gt'><span>Giá trị hợp đồng</span><input class='q3-o q3-so' data-hf='GiaTri' inputmode='decimal' value='" + (gt > 0 ? fs(gt, 0) : "") + "' placeholder='" + fs(tg, 0) + "' title='Để trống = lấy theo tổng bảng giá (sau thuế)'></label>" +
                (!(gt > 0) ? "<span class='q3-chip mute'>= tổng bảng giá</span>" : Math.abs(l) < 1 ? "<span class='q3-chip ok'><i class='fas fa-check'></i>Khớp bảng giá</span>"
                    : "<span class='q3-chip bad' title='Giá trị hợp đồng − tổng bảng giá'><i class='fas fa-exclamation-triangle'></i>Lệch " + fs(l, 0) + "</span><button type='button' class='btn btn-light q3-nut' data-k='hd-theocv'>Lấy theo bảng giá</button>") +
                (st.hd.length > 1 ? "<button type='button' class='q3-ic q2-xoa' data-k='xoa-hd' title='Bỏ hợp đồng này' aria-label='Bỏ hợp đồng'><i class='far fa-trash-alt'></i></button>" : "") + "</div>";
        }
        function soHd(c) { var s = st.hd.length === 1 && ctx.soHd ? ctx.soHd() : ""; return s || c.SoHopDong || ""; }
        function veGia(t) {
            var gom = !!st.dk.DonGiaGomVAT, vc = vatChung(), nCot = gom ? 8 : 11, nhieu = st.hd.length > 1, stt = 0;
            var chuaDt = (st.dt || []).filter(function (x) { return !st.hm.some(function (y) { return (x.CongViecId && y.CongViecId && String(x.CongViecId).toLowerCase() === String(y.CongViecId).toLowerCase()) || boDau(y.NoiDung) === boDau(x.TenGoi); }); });
            var h = bangBao() + "<section class='q3-kh q2-gia q4-khung'>" + st.hd.map(thanhHd).join("") +
                "<div class='q3-kh-dau'><h5>Bảng giá trị hợp đồng</h5><span class='q3-gian'></span>" +
                "<label class='q4-chon'><span>Đơn giá</span><select class='q3-o' data-k='gomvat' aria-label='Đơn giá có VAT hay chưa VAT'><option value='1'" + (gom ? " selected" : "") + ">Có VAT</option><option value='0'" + (gom ? "" : " selected") + ">Chưa VAT</option></select></label>" +
                "<label class='q4-chon'><span>Thuế suất chung</span><select class='q3-o' data-k='vatchung' aria-label='Thuế suất chung'>" + [0, 5, 8, 10].concat([0, 5, 8, 10].indexOf(vc) < 0 ? [vc] : []).map(function (v) { return "<option value='" + v + "'" + (v === vc ? " selected" : "") + ">" + fs(v) + "%</option>"; }).join("") + "</select></label>" +
                "<button type='button' class='btn btn-light q3-nut' data-k='excel-hm'><i class='far fa-file-excel'></i> Nhập từ Excel</button>" +
                "<button type='button' class='btn btn-light q3-nut' data-k='mau-hm'><i class='far fa-download'></i> Tải Excel mẫu</button>" +
                "<button type='button' class='btn btn-light q3-nut q3-chinh' data-k='them-dong'><i class='far fa-plus'></i> Thêm hạng mục</button>" +
                menu([["ls", "far fa-history", "Lịch sử & phục hồi"]]) + "</div>" +
                "<div class='q3-cuon'><table class='q3-bang q4-bang' data-dan='1'><thead><tr><th class='q3-stt'>STT</th><th class='q4-c-pl'>Phân loại</th><th class='q4-c-nd'>Nội dung công việc/Hạng mục</th><th class='q2-dvt'>ĐVT</th><th class='q3-so q4-c-sl'>SL</th>" +
                (gom ? "<th class='q3-so q4-c-dg'>Đơn giá có VAT</th><th class='q3-so q4-c-tt'>Thành tiền có VAT</th>"
                    : "<th class='q3-so q4-c-dg'>Đơn giá chưa VAT</th><th class='q3-so q4-c-tt'>Thành tiền trước VAT</th><th class='q4-c-vat'>VAT (%)</th><th class='q3-so q4-c-tt'>Tiền VAT</th><th class='q3-so q4-c-tt'>Thành tiền có VAT</th>") +
                "<th class='q3-tt'>Thao tác</th></tr></thead><tbody>";
            st.hd.forEach(function (c, ci) {
                var cua = st.hm.filter(function (x) { return x.HopDongId === c.Id; }).sort(function (a, b) { return (a.LaConLai ? 1 : 0) - (b.LaConLai ? 1 : 0); });
                if (nhieu) h += "<tr class='q4-nhomhd'><td colspan='" + nCot + "'><i class='far fa-file-contract'></i> " + E(c.TenHopDong || "Hợp đồng " + (ci + 1)) + " <button type='button' class='q3-ic' data-k='them-dong' data-hd='" + E(c.Id) + "' title='Thêm hạng mục vào hợp đồng này' aria-label='Thêm hạng mục'><i class='far fa-plus'></i></button></td></tr>";
                cua.forEach(function (x) {
                    var i = st.hm.indexOf(x), ro = x.LaConLai ? " readonly tabindex='-1'" : ""; stt++;
                    h += "<tr data-i='" + i + "'" + (x.LaConLai ? " class='q2-conlai' title='Phần chênh giữa giá trị hợp đồng và các dòng — tự tính'" : "") + "><td class='q3-stt'>" + stt + "</td><td>" + oPl(x) + "</td>" +
                        "<td><input class='q3-o' data-f='NoiDung' value='" + E(x.NoiDung) + "' placeholder='Nội dung công việc' title='" + E(x.NoiDung) + "'>" +
                        (gom && so(x.VAT) !== vc ? "<small class='q4-phu'>VAT riêng " + fs(so(x.VAT) || 0) + "%</small>" : "") + "</td>" +
                        "<td><input class='q3-o q3-dvt q2-chon' data-f='DVT' list='q2DvtDs' value='" + E(x.DVT) + "' placeholder='ĐVT'" + ro + "></td><td><input class='q3-o q3-so' data-f='SoLuong' inputmode='decimal' value='" + fs(so(x.SoLuong)) + "'" + ro + "></td>" +
                        "<td><input class='q3-o q3-so' data-f='DonGia' inputmode='decimal' value='" + fs(so(x.DonGia), so(x.DonGia) % 1 ? 2 : 0) + "'" + ro + " aria-label='Đơn giá'></td>" +
                        (gom ? "" : "<td class='q4-tu'><input class='q3-o q3-so q4-tu-o' data-f='TienTruoc' inputmode='decimal' value='" + (x._truoc ? fs(x._truoc, 0) : "") + "'" + ro + " title='Tự tính = số lượng × đơn giá; gõ số tiền thì đơn giá tính ngược'></td><td>" + oVat(x) + "</td><td class='q3-so q4-tu'>" + fs(x._vat, 0) + "</td>") +
                        "<td class='q4-tu'><input class='q3-o q3-so q4-tu-o' data-f='TienSau' inputmode='decimal' value='" + (x._sau ? fs(x._sau, 0) : "") + "'" + ro + " title='Tự tính = số lượng × đơn giá; gõ số tiền thì đơn giá tính ngược'></td>" +
                        "<td class='q3-tt'>" + (x.LaConLai ? "" : "<button type='button' class='q3-ic' data-k='sua-hm' aria-expanded='" + (st.moCv === x.Id) + "' title='Thuế suất riêng, công việc gắn' aria-label='Chi tiết dòng'><i class='far fa-sliders-h'></i></button><button type='button' class='q3-ic' data-k='nhan-hm' title='Sao chép dòng' aria-label='Sao chép dòng'><i class='far fa-copy'></i></button><button type='button' class='q3-ic q2-xoa' data-k='xoa-hm' title='Xoá dòng' aria-label='Xoá dòng'><i class='far fa-trash-alt'></i></button>") + "</td></tr>";
                    if (st.moCv === x.Id) h += "<tr class='q2-cvdong'><td></td><td colspan='" + (nCot - 1) + "'><div class='q4-ct'><label><span>Thuế suất riêng</span><span data-i='" + i + "' class='q4-vatrieng'>" + oVat(x) + "</span></label>" +
                        "<label class='q4-ct-cv'><span>Công việc trong danh mục</span><span class='q2-cvo' data-i='" + i + "'>" + oCv(x) + "</span></label>" +
                        (nhieu ? "<label><span>Hợp đồng</span><span class='q2-chuyen' data-i='" + i + "'><select class='q3-o' data-cf='HopDongId'>" + st.hd.map(function (c2) { return "<option value='" + E(c2.Id) + "'" + (c2.Id === x.HopDongId ? " selected" : "") + ">" + E(c2.TenHopDong || "Hợp đồng") + "</option>"; }).join("") + "</select></span></label>" : "") +
                        "<button type='button' class='q3-ic' data-k='sua-hm-dong' title='Đóng' aria-label='Đóng'><i class='far fa-times'></i></button></div></td></tr>";
                });
            });
            if (!st.hm.length) h += "<tr><td colspan='" + nCot + "' class='q3-rong'>Chưa có hạng mục — bấm «Thêm hạng mục», «Nhập Excel», hoặc chép vùng ô trong Excel rồi dán vào bảng.</td></tr>";
            h += "</tbody>" + (st.hm.length ? "<tfoot><tr class='q2-tongbg'><td></td><td colspan='" + (gom ? 5 : 5) + "'>Tổng cộng</td>" + (gom ? "" : "<td class='q3-so'>" + fs(t.truoc, 0) + "</td><td></td><td class='q3-so'>" + fs(t.vat, 0) + "</td>") +
                "<td class='q3-so'><b>" + fs(t.sau, 0) + "</b></td><td></td></tr></tfoot>" : "") + "</table></div>" +
                "<datalist id='q2DvtDs'>" + ["Mét", "Trang", "Trang A4", "Hồ sơ", "Hộp", "Tờ", "Bộ", "Gói", "Tài liệu", "Cái", "m²", "Ngày công", "Tháng"].map(function (d) { return "<option value='" + d + "'>"; }).join("") + "</datalist></section>";
            if (!st.hm.length) return h;
            // tóm tắt giá trị + cơ cấu theo Phân loại
            var muc = theoVat(st.hm).filter(function (m) { return m.truoc || m.vat; }), cc = {}, thu = [];
            st.hm.forEach(function (x) { var k = x.MaDichVu || ""; if (!(k in cc)) { cc[k] = 0; thu.push(k); } cc[k] += x._sau || 0; });
            return h + "<div class='q4-duoi'><section class='q4-tomtat'><h6>Tóm tắt giá trị hợp đồng</h6><dl><div><dt>Tổng giá trị trước VAT</dt><dd>" + fs(t.truoc, 0) + "</dd></div>" +
                (muc.length > 1 ? muc.map(function (m) { return "<div><dt>VAT " + fs(m.v) + "% <small>trên " + fs(m.truoc, 0) + "</small></dt><dd>" + fs(m.vat, 0) + "</dd></div>"; }).join("") + "<div><dt>Tổng tiền VAT</dt><dd>" + fs(t.vat, 0) + "</dd></div>"
                    : "<div><dt>Tổng tiền VAT" + (muc[0] ? " " + fs(muc[0].v) + "%" : "") + "</dt><dd>" + fs(t.vat, 0) + "</dd></div>") +
                "<div class='q4-tong'><dt>Tổng giá trị hợp đồng</dt><dd>" + fs(t.sau, 0) + "</dd></div></dl></section>" +
                "<section class='q4-cocau'><h6>Cơ cấu giá trị hợp đồng</h6>" + banhVe(thu.map(function (k) { return { ten: k ? tenPl(k) : "Chưa phân loại", gt: cc[k] }; }), "Giá trị HĐ") + "</section></div>";
        }
        /* ===== tab 03 — TIẾN ĐỘ THANH TOÁN ===== */
        function oNgay(f, v, khoa, nhan) { return "<input type='date' class='q3-o' data-f='" + f + "' value='" + E(v || "") + "' aria-label='" + nhan + "'" + khoa + ">"; }
        function tongTT(hds) {
            var o = { gt: 0, tu: 0, nt: 0, th: 0, gl: 0, thu: 0, da: 0 };
            hds.forEach(function (c) { o.gt += gtHd(c); dotHd(c).forEach(function (d) { if (d.SoDot === 0) o.tu += d._nt || 0; else { o.nt += d._nt || 0; o.th += d._th || 0; o.gl += d._gl || 0; } o.thu += d._thuc || 0; o.da += so(d.SoDaThu) || 0; }); });
            o.con = o.gt - o.da; return o;
        }
        function veTT() {
            if (!st.hd.length || !st.hm.length) return bangBao() + "<div class='q3-trong'><i class='far fa-credit-card'></i> Nhập bảng giá ở «02. Giá trị hợp đồng» trước — các đợt thanh toán lấy hạng mục, khối lượng, đơn giá từ đó.</div>";
            var o = tongTT(st.hd), s = function (ten, v, cl, ghi) { return "<div class='q4-so" + (cl ? " " + cl : "") + "'" + (ghi ? " title='" + ghi + "'" : "") + "><span>" + ten + "</span><b>" + fs(v, 0) + "</b></div>"; };
            var h = bangBao() + "<div class='q4-dayso'>" + s("Tổng giá trị hợp đồng", o.gt) + s("Tổng tiền tạm ứng", o.tu) + s("Tổng nghiệm thu kế hoạch", o.nt) + s("Tổng thu hồi tạm ứng", o.th) + s("Tổng kế hoạch thu tiền", o.thu, "", "Tạm ứng + nghiệm thu − thu hồi" + (o.gl ? " − giữ lại bảo hành" : "")) +
                s("Tổng đã thu", o.da, "tot", "Theo phiếu thu đã ghi ở phân hệ Tài chính") + s("Còn phải thu theo hợp đồng", o.con, o.con > 0 ? "chu" : "") + "</div>";
            st.hd.forEach(function (c, ci) { h += veHdTT(c, ci); });
            return h;
        }
        function veHdTT(c, ci) {
            var dk = dkHd(c), ds = dotHd(c), gt = gtHd(c), pt = dk.PhuongThuc === "KHOILUONG", gom = !!st.dk.DonGiaGomVAT, rieng = dk.ThuHoiTU === "RIENG", soDot = parseInt(dk.SoDot, 10) || 0;
            var hm = st.hm.filter(function (x) { return x.HopDongId === c.Id; }), coTU = so(dk.TyLeTamUng) > 0, dot = ds.filter(function (d) { return d.SoDot > 0; }), cuoi = dot[dot.length - 1], tu = Math.round(gt * (so(dk.TyLeTamUng) || 0) / 100), LA = ["I", "II", "III", "IV", "V", "VI"];
            var oSo = ""; for (var k0 = 0; k0 <= 24; k0++) oSo += "<option value='" + k0 + "'" + (k0 === soDot ? " selected" : "") + ">" + (k0 || "Chưa chia") + "</option>";
            var h = "<section class='q3-kh q4-khung q2-tt-hd' data-hd='" + E(c.Id) + "'><div class='q3-kh-dau'><h5>" + (st.hd.length > 1 ? (LA[ci] || ci + 1) + ". " + E(c.TenHopDong || "Hợp đồng") : "Các đợt thanh toán") + "</h5><span class='q3-gian'></span>" +
                "<button type='button' class='btn btn-light q3-nut q3-chinh' data-k='them-dot'><i class='far fa-plus'></i> Thêm đợt thanh toán</button>" + ("<button type='button' class='btn btn-light q3-nut' data-k='them-tu'" + (coTU ? " disabled title='Hợp đồng đã có đợt tạm ứng, sửa tỷ lệ ở đợt đó'" : "") + "><i class='far fa-hand-holding-usd'></i> Thêm đợt tạm ứng</button>") +
                "<button type='button' class='btn btn-light q3-nut' data-k='capnhat-dot' title='Lấy lại khối lượng, đơn giá từ bảng giá; đợt đã thu giữ nguyên'><i class='far fa-sync-alt'></i> Cập nhật kế hoạch</button>" +
                "<button type='button' class='btn btn-light q3-nut' data-k='excel-dot'><i class='far fa-file-excel'></i> Nhập Excel</button><button type='button' class='btn btn-light q3-nut' data-k='xuat-dot'><i class='far fa-file-export'></i> Xuất Excel</button>" +
                menu([["ls", "far fa-history", "Lịch sử & phục hồi"]]) + "</div>";
            if (!ds.length) h += "<p class='q3-rong'>Chưa có đợt — bấm «Thêm đợt tạm ứng» hoặc «Thêm đợt thanh toán».</p>";
            var luyKe = {};
            ds.forEach(function (d) {
                var i = st.dot.indexOf(d), lTU = d.SoDot === 0, ro = d.DaThu ? " disabled title='Đã thu / đã đề nghị — giữ nguyên'" : "", mo = st.moDot[d.HopDongId + "|" + d.SoDot], laCuoi = d === cuoi;
                if (mo === undefined) mo = !d.DaThu;
                var tl = lTU ? so(dk.TyLeTamUng) || 0 : so(d.TyLe) || 0, tt = so(d.TyLeToiThieu) || 0, thieu = [];
                var dong = hm.map(function (x, k) {
                    var sl = so(x.SoLuong) || 0, kl = lTU ? Math.round(sl * tl) / 100 : klDot(d, x) || 0; if (!lTU) luyKe[x.Id] = (luyKe[x.Id] || 0) + kl;
                    var lk = sl > 0 ? (luyKe[x.Id] || 0) / sl * 100 : 0, dat = !lTU && tt > 0 ? lk >= tt - 0.001 : null; if (dat === false) thieu.push(x.NoiDung);
                    var p = sl > 0 ? kl / sl : 0, dgT = st.dk.DonGiaGomVAT ? so(x.DonGia) : so(x.DonGia), tien = p * (x._sau || 0), tr0 = p * (x._truoc || 0);
                    return "<tr><td class='q3-stt'>" + (k + 1) + "</td><td>" + E(x.MaDichVu ? tenPl(x.MaDichVu) : "") + "</td><td>" + E(x.NoiDung) + (dat == null ? "" : "<small class='" + (dat ? "q4-phu" : "q4-canh") + "'><i class='fas " + (dat ? "fa-check" : "fa-exclamation-triangle") + "'></i> Luỹ kế " + fs(lk) + "% khối lượng" + (dat ? "" : ", cần tối thiểu " + fs(tt) + "%") + "</small>") + "</td><td>" + E(x.DVT || "") + "</td>" +
                        (lTU || d.DaThu ? "<td class='q3-so q4-tu' title='" + (lTU ? "Khối lượng quy đổi theo tỷ lệ tạm ứng" : "") + "'>" + fs(kl) + "</td>" : "<td><input class='q3-o q3-so' data-klq='" + E(x.Id) + "' inputmode='decimal' value='" + fs(kl) + "' aria-label='Khối lượng đợt này'" + (laCuoi ? " title='Đợt cuối nhận phần còn lại — nhập số nhỏ hơn thì phần dư tự chuyển sang đợt mới'" : "") + "></td>") +
                        "<td class='q3-so q4-tu'>" + fs(dgT, 0) + "</td>" + (gom ? "" : "<td class='q3-so q4-tu'>" + fs(tr0, 0) + "</td><td class='q3-so q4-tu'>" + fs(so(x.VAT) || 0) + "%</td><td class='q3-so q4-tu'>" + fs(tien - tr0, 0) + "</td>") + "<td class='q3-so q4-tu'>" + fs(tien, 0) + "</td><td class='q3-tt'>" + (lTU || d.DaThu || laCuoi ? "" : "<button type='button' class='q3-ic' data-k='kl-bo' data-hm='" + E(x.Id) + "'" + (kl > 0 ? "" : " disabled") + " title='Bỏ hạng mục này khỏi đợt (chuyển khối lượng sang đợt cuối)' aria-label='Bỏ hạng mục khỏi đợt'><i class='far fa-trash-alt'></i></button>") + "</td></tr>";
                }).join("");
                h += "<div class='q4-dot" + (d.DaThu ? " da" : "") + "' data-d='" + i + "'><div class='q4-dot-dau'><button type='button' class='q3-ic' data-k='mo-dot' aria-expanded='" + mo + "' title='" + (mo ? "Thu gọn" : "Mở chi tiết") + "' aria-label='Mở / thu đợt'><i class='far fa-chevron-" + (mo ? "down" : "right") + "'></i></button>" +
                    "<div class='q4-dot-ten'><input class='q3-o' data-f='TenDot' maxlength='200' aria-label='Tên đợt' title='Tên đợt' value='" + E(/^Tạm ứng hợp đồng$/.test(d.TenDot || "") ? "Tạm ứng" : d.TenDot || "Đợt " + d.SoDot) + "'" + ro + "><span class='q4-dot-loai'>" + (lTU ? "Tạm ứng" : "Thanh toán") + "</span>" + chipDot(d) + "</div>" +
                    "<label class='q4-dot-dk'><span>Điều kiện thanh toán</span><input class='q3-o' data-f='MocDieuKien' value='" + E(d.MocDieuKien || "") + "' placeholder='" + (lTU ? "Sau khi ký hợp đồng, có bảo lãnh tạm ứng" : laCuoi ? "Nghiệm thu hoàn thành, thanh lý hợp đồng" : "Nghiệm thu khối lượng đợt " + d.SoDot) + "'" + ro + "></label>" +
                    (lTU ? "" : "<label class='q4-pt'><span title='Từng hạng mục phải đạt, không lấy bình quân'>KL tối thiểu</span><span class='q2-hauto q2-hauto-nho'><input class='q3-o q3-so' data-f='TyLeToiThieu' inputmode='decimal' value='" + (tt ? fs(tt) : "") + "' placeholder='–'" + ro + "><i>%</i></span></label>" +
                        "<label><span>Ngày dự kiến nghiệm thu</span>" + oNgay("NgayNghiemThuDuKien", d.NgayNghiemThuDuKien, ro, "Ngày nghiệm thu dự kiến") + "</label>") +
                    "<label><span>Ngày dự kiến thanh toán</span>" + oNgay("NgayDuKien", d.NgayDuKien, ro, "Ngày thanh toán dự kiến") + "</label>" +
                    "<label class='q4-pt'><span>" + (lTU ? "Tỷ lệ tạm ứng" : "Tỷ lệ nghiệm thu") + "</span><span class='q2-hauto q2-hauto-nho'><input class='q3-o q3-so' " + (lTU ? "data-k='tamung'" : "data-f='TyLe'") + " inputmode='decimal' value='" + fs(tl) + "'" + (d.DaThu || (!lTU && (pt || laCuoi)) ? " disabled title='" + (d.DaThu ? "Đã thu" : laCuoi ? "Đợt cuối nhận phần còn lại" : "Tính từ khối lượng") + "'" : "") + "><i>%</i></span></label>" +
                    (lTU || !(tu > 0) ? "" : "<label class='q4-pt'><span title='% trên tổng tiền tạm ứng'>Thu hồi tạm ứng</span><span class='q2-hauto q2-hauto-nho'><input class='q3-o q3-so' data-f='TyLeThuHoi' inputmode='decimal' value='" + fs((d._th || 0) / tu * 100) + "'" + (d.DaThu || laCuoi ? " disabled title='" + (d.DaThu ? "Đã thu" : "Đợt cuối thu hồi phần còn lại") + "'" : "") + "><i>%</i></span></label>") +
                    "<div class='q4-dot-tien'><span>Kế hoạch thu</span><b>" + fs(d._thuc, 0) + "</b></div>" +
                    "<div class='q4-dot-nut'>" + (d.DaThu ? "" : "<button type='button' class='q3-ic q2-xoa' data-k='xoa-dot' title='Xoá đợt' aria-label='Xoá đợt'><i class='far fa-trash-alt'></i></button>") + "</div></div>";
                if (mo) {
                    h += "<div class='q4-dot-than'><div class='q3-cuon'><table class='q3-bang q4-bang'><thead><tr><th class='q3-stt'>STT</th><th class='q4-c-pl'>Phân loại</th><th class='q4-c-nd'>Nội dung công việc</th><th class='q2-dvt'>ĐVT</th><th class='q3-so q4-c-sl'>" + (lTU ? "KL quy đổi" : "SL") + "</th>" +
                        (gom ? "<th class='q3-so q4-c-dg'>Đơn giá có VAT</th>" : "<th class='q3-so q4-c-dg'>Đơn giá chưa VAT</th><th class='q3-so q4-c-tt'>Thành tiền trước VAT</th><th class='q3-so q4-c-vat'>VAT (%)</th><th class='q3-so q4-c-tt'>Tiền VAT</th>") + "<th class='q3-so q4-c-tt'>Thành tiền có VAT</th><th class='q3-tt'>Thao tác</th></tr></thead><tbody>" + dong + "</tbody></table></div>" +
                        (thieu.length ? "<p class='q3-canh'><i class='fas fa-exclamation-triangle'></i> Chưa đạt " + fs(tt) + "% khối lượng: " + thieu.map(E).join("; ") + ".</p>" : "");
                    if (!lTU) h += "<div class='q4-dot-duoi'>" + (!d.DaThu && d.NgayDuKien && soNgay(iso(new Date()), d.NgayDuKien) <= 8 ? "<div class='q4-hoso'><i class='far fa-clock'></i><span>Đến hạn, kế toán kiểm tra: khối lượng hoàn thành, hồ sơ nghiệm thu, hồ sơ đề nghị thanh toán, hóa đơn GTGT, ngày dự kiến nhận tiền.</span></div>" : "") +
                        "<dl class='q4-tinh'><div><dt>Giá trị nghiệm thu</dt><dd>" + fs(d._nt, 0) + "</dd></div>" +
                        (tu > 0 ? "<div><dt>Thu hồi tạm ứng</dt><dd>" + fs(d._th || 0, 0) + "</dd></div>" : "") +
                        (d._gl ? "<div><dt>Giữ lại bảo hành " + fs(so(dk.TyLeGiuLai)) + "%</dt><dd>− " + fs(d._gl, 0) + "</dd></div>" : "") + "<div class='q4-tong'><dt>Số tiền dự kiến thu</dt><dd>" + fs(d._thuc, 0) + "</dd></div></dl></div>";
                    h += "</div>";
                }
                h += "</div>";
            });
            if (ds.length) {   // bảng tổng hợp dòng tiền
                var tt2 = tongTT([c]), lechTl = dot.reduce(function (a, d) { return a + (so(d.TyLe) || 0); }, 0), conTu = tu - tt2.th;
                if (dot.length && Math.abs(lechTl - 100) > 0.01) h += "<p class='q3-canh'><i class='fas fa-exclamation-triangle'></i> Tổng tỷ lệ các đợt (không gồm tạm ứng) đang là " + fs(lechTl) + "%, phải bằng 100%.</p>";
                if (dot.length && conTu > 1) h += "<p class='q3-canh'><i class='fas fa-exclamation-triangle'></i> Còn " + fs(conTu, 0) + " đ tạm ứng chưa thu hồi hết qua các đợt.</p>";
                var nguoc = dot.filter(function (d) { return d.NgayDuKien && d.NgayNghiemThuDuKien && String(d.NgayDuKien).slice(0, 10) < String(d.NgayNghiemThuDuKien).slice(0, 10); });   // 16/12 chỉ nhắc
                if (nguoc.length) h += "<p class='q3-canh'><i class='fas fa-exclamation-triangle'></i> " + E(nguoc.map(function (d) { return d.TenDot || "Đợt " + d.SoDot; }).join(", ")) + ": ngày thanh toán trước ngày nghiệm thu — kiểm lại.</p>";
                h += "<h6 class='q4-tieude'>Tổng hợp kế hoạch dòng tiền</h6><div class='q3-cuon'><table class='q3-bang q4-bang'><thead><tr><th class='q4-c-dot'>Đợt</th><th class='q3-so'>Giá trị nghiệm thu</th><th class='q3-so'>Thu hồi tạm ứng</th>" + (tt2.gl ? "<th class='q3-so'>Giữ lại bảo hành</th>" : "") + "<th class='q3-so'>Kế hoạch thu tiền</th></tr></thead><tbody>" +
                    ds.map(function (d) { return "<tr><td>" + E(d.SoDot ? d.TenDot || "Đợt " + d.SoDot : "Tạm ứng") + "</td><td class='q3-so'>" + fs(d.SoDot ? d._nt || 0 : 0, 0) + "</td><td class='q3-so'>" + fs(d.SoDot ? d._th || 0 : 0, 0) + "</td>" + (tt2.gl ? "<td class='q3-so'>" + fs(d._gl || 0, 0) + "</td>" : "") + "<td class='q3-so'><b>" + fs(d._thuc, 0) + "</b></td></tr>"; }).join("") +
                    "</tbody><tfoot><tr class='q2-tongbg'><td>Tổng cộng</td><td class='q3-so'>" + fs(tt2.nt, 0) + "</td><td class='q3-so'>" + fs(tt2.th, 0) + "</td>" + (tt2.gl ? "<td class='q3-so'>" + fs(tt2.gl, 0) + "</td>" : "") + "<td class='q3-so'><b>" + fs(tt2.thu, 0) + "</b></td></tr></tfoot></table></div>";
            }
            if (st.kieuTT) {   // biểu mẫu in (dùng lại bộ mẫu sẵn có)
                var dvC = dvDs() || [], g = { c: c, hm: [] };
                dvC.forEach(function (dv) { var q = hm.filter(function (x) { return x.MaDichVu === dv.Ma && x.NoiDung; }); if (q.length) g.hm.push({ ten: dv.Ten, ds: q }); });
                var le = hm.filter(function (x) { return x.NoiDung && !trongDv(x, dvC); }); if (le.length) g.hm.push({ ten: dvC.length ? "Khác" : "Chưa phân loại", ds: le });
                var nh = {}; nh[c.Id] = g;
                h += "<div class='q4-mau'><div class='q3-kh-dau'><h5>" + E((MAU.filter(function (m) { return m[0] === st.kieuTT; })[0] || ["", "", "Biểu mẫu"])[2]) + "</h5><span class='q3-gian'></span><button type='button' class='q3-ic' data-k='kieu-tt' data-v='dot' title='Đóng biểu mẫu' aria-label='Đóng biểu mẫu'><i class='far fa-times'></i></button></div>" + veMau([c], nh) + "</div>";
            }
            return h + "</section>";
        }
        /* khối lượng một hạng mục trong một đợt: không vượt phần chưa chia; đợt cuối (chưa thu) tự nhận phần còn lại */
        function datKl(d, id, v) {
            var c = hdCua(d.HopDongId), x = st.hm.filter(function (y) { return y.Id === id; })[0]; if (!c || !x) return;
            var ds = dotHd(c).filter(function (y) { return y.SoDot > 0; }), cuoi = ds[ds.length - 1], khac = 0;
            ds.forEach(function (y) { if (y !== d && (y !== cuoi || cuoi.DaThu)) khac += klDot(y, x) || 0; });
            var toiDa = Math.max(0, Math.round(((so(x.SoLuong) || 0) - khac) * 100) / 100); v = Math.max(0, v || 0);
            if (v > toiDa + 0.005) { bao("«" + (x.NoiDung || "") + "»: còn " + fs(toiDa) + " " + (x.DVT || "") + " chưa chia vào đợt — đã đặt tối đa.", true); v = toiDa; }
            var hmC = st.hm.filter(function (y) { return y.HopDongId === c.Id; }), g = 0, t = gtHd(c); tong();
            d.KL = hmC.map(function (y) { var k = y.Id === id ? v : klDot(d, y) || 0, sl = so(y.SoLuong) || 0; if (sl > 0) g += k / sl * y._sau; return { HangMucId: y.Id, KhoiLuong: k }; });
            if (t > 0) d.TyLe = g / t * 100;
            if (dkHd(c).PhuongThuc !== "KHOILUONG" && hmC.every(function (y, i) { var sl = so(y.SoLuong) || 0; return !sl || Math.abs(d.KL[i].KhoiLuong - Math.round(sl * d.TyLe) / 100) < 0.005; })) d.KL = [];
            canDotCuoi(d);
        }
        /* 17/12 đợt cuối (chưa thu) nhập SL nhỏ hơn phần đang nhận → phần dư tự chuyển sang đợt mới (đợt mới thành đợt cuối nhận phần còn lại) */
        function tachDotCuoi(d, id, v) {
            var c = hdCua(d.HopDongId), x = st.hm.filter(function (y) { return y.Id === id; })[0]; if (!c || !x || d.DaThu || d.SoDot === 0) return false;
            var dk = dkHd(c), n = dotHd(c).filter(function (y) { return y.SoDot > 0; }); if (n[n.length - 1] !== d) return false;
            v = Math.max(0, v || 0); if (!(v < (klDot(d, x) || 0) - 0.005)) return false;
            if (n.length >= 24) { bao("Tối đa 24 đợt — đợt cuối nhận toàn bộ phần còn lại.", true); return true; }
            var hmC = st.hm.filter(function (y) { return y.HopDongId === c.Id; });
            d.KL = hmC.map(function (h) { return { HangMucId: h.Id, KhoiLuong: klDot(d, h) || 0 }; });
            var soCu = d.SoDot; dk.SoDot = n.length + 1; khungDot();   // khungDot dựng lại danh sách đợt → tìm lại đợt đang sửa theo số đợt
            d = dotHd(c).filter(function (y) { return y.SoDot === soCu; })[0]; if (!d) return true;
            var moi = dotHd(c).filter(function (y) { return y.SoDot === dk.SoDot; })[0]; if (moi) { moi.TyLe = 0; moi.KL = dk.PhuongThuc === "KHOILUONG" ? hmC.map(function (h) { return { HangMucId: h.Id, KhoiLuong: 0 }; }) : []; }
            datKl(d, id, v);
            bao("Phần còn lại chuyển sang đợt " + dk.SoDot + " (đợt cuối).");
            return true;
        }
        /* dán vùng ô Excel: bắt đầu từ ô đang chọn, đủ dòng thì tự thêm dòng */
        function danExcel(e) {
            var t = e.originalEvent && e.originalEvent.clipboardData && e.originalEvent.clipboardData.getData("text/plain"); if (!t || !/[\t\n]/.test($.trim(t))) return;
            var $tr = $(e.target).closest("tr[data-i]"); if (!$tr.length) return; e.preventDefault();
            var COT = ["NoiDung", "DVT", "SoLuong", "DonGia"].concat(st.dk.DonGiaGomVAT ? [] : ["VAT"]), f0 = COT.indexOf(e.target.getAttribute("data-f")); if (f0 < 0) f0 = 0;
            var i = +$tr.data("i"), goc = st.hm[i], rows = t.replace(/\r/g, "").replace(/\n+$/, "").split("\n");
            rows.forEach(function (r, k) {
                var x = st.hm[i + k];
                if (!x || x.HopDongId !== goc.HopDongId || x.LaConLai) { x = { Id: uid(), NoiDung: "", DVT: goc.DVT, SoLuong: null, DonGia: null, VAT: vatChung(), HopDongId: goc.HopDongId, MaDichVu: goc.MaDichVu }; st.hm.splice(i + k, 0, x); }
                r.split("\t").forEach(function (v, j) { var f = COT[f0 + j]; if (f) x[f] = /NoiDung|DVT/.test(f) ? $.trim(v) : so(v); });
            });
            sua(); ve(); bao("Đã dán " + rows.length + " dòng.");
        }
        function nhanDot(rows) {   // Excel tab 03: Đợt · Nội dung · Khối lượng · Điều kiện · Ngày nghiệm thu · Ngày thanh toán
            var ng = function (v) { if (v instanceof Date) return iso(v); var m = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec($.trim(v || "")); return m ? m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2) : ""; };
            return rows.slice(1).filter(function (r) { return /\d/.test(String(r[0])); }).map(function (r) {
                var n = parseInt(String(r[0]).replace(/\D/g, ""), 10), x = st.hm.filter(function (h) { return boDau(h.NoiDung) === boDau(r[1]); })[0];
                return { n: n, hm: x, ten: String(r[1] || ""), kl: so(r[2]), dk: $.trim(r[3] || ""), nt: ng(r[4]), tt: ng(r[5]), loi: !(n >= 1 && n <= 24) ? "Số đợt 1–24" : !x ? "Không có trong bảng giá" : so(r[2]) == null ? "Thiếu khối lượng" : "" }; });
        }
        function sua() { st.ban = true; ctx.ban(); }
        // 14/12 chủ dự án «tích hợp Claude API để hỗ trợ tính toán này»: Claude đọc Bảng giá + điều khoản (gõ / dán) → đề xuất tạm ứng, số đợt, điều kiện,
        // % từng dòng mỗi đợt (BE QuanLyDuAnController.AiChiaDot.cs). Áp vào bảng rồi công thức của phần mềm cân đợt cuối + tiền tới đồng; chưa Lưu thì chưa ghi gì.
        $p.on("click", "[data-k='ai-chiadot']", function () {
            var $w = $(this).closest(".q2-tt-hd"), id = $w.attr("data-hd"), c = st.hd.filter(function (y) { return String(y.Id) === id; })[0]; if (!c) return;
            var dsHd = $w.attr("data-chung") ? st.hd.slice() : [c];   // bảng chung: chia cho mọi hợp đồng chính
            if (dsHd.some(function (x) { return dotHd(x).some(function (y) { return y.SoDot > 0 && y.DaThu; }); })) { bao("Đã có đợt đã thu / đã đề nghị — chia lại các đợt còn lại bằng tay.", true); return; }
            tong(); var hm = st.hm.filter(function (y) { return dsHd.some(function (x) { return x.Id === y.HopDongId; }) && !y.LaConLai; }), dk = dkHd(c);
            if (!hm.length) { bao("Nhập Bảng giá (công việc, khối lượng, thành tiền) trước khi nhờ Claude chia đợt.", true); return; }
            var $n = moHop("Claude gợi ý chia đợt thanh toán — " + (dsHd.length > 1 ? dsHd.length + " hợp đồng chính" : (c.TenHopDong || "Hợp đồng")),
                "<div class='q2-ai-hop'><label class='q2-ai-nhan'>Điều khoản thanh toán / yêu cầu (gõ hoặc dán từ hợp đồng)</label>" +
                "<textarea class='q3-o q2-ai-yc' rows='5' placeholder='Ví dụ: Tạm ứng 30%. Đợt 1 khi hoàn thành 70% chỉnh lý và 50% số hoá. Đợt 2 thanh toán phần còn lại sau khi nghiệm thu, thanh lý.'>" + E(st.aiYc || "") + "</textarea>" +
                "<div class='q2-ai-nut'><button type='button' class='btn btn-light q3-nut' data-k='ai-hoi'><i class='far fa-magic'></i> Gợi ý</button><span class='q2-ai-tt'></span></div>" +
                "<div class='q2-ai-kq'></div></div>");
            $("body").append($n); $n.find(".q2-ai-yc").trigger("focus");
            var de = null;
            $n.on("click", "[data-k='ai-hoi']", function () {
                var yc = $.trim($n.find(".q2-ai-yc").val()); st.aiYc = yc;
                var $b = $(this).prop("disabled", true); $n.find(".q2-ai-tt").html("<i class='fas fa-circle-notch fa-spin'></i> Claude đang tính…"); $n.find(".q2-ai-kq").empty();
                var vao = { GiaTriHD: dsHd.reduce(function (a, x) { return a + gtHd(x); }, 0), TamUng: so(dk.TyLeTamUng) || 0, SoDot: dk.SoDot, PhuongThuc: dk.PhuongThuc, YeuCau: yc,
                    Dong: hm.map(function (h) { var hx = dsHd.filter(function (x) { return x.Id === h.HopDongId; })[0]; return { Id: h.Id, Ten: (dsHd.length > 1 && hx ? "[" + (hx.TenHopDong || "Hợp đồng") + "] " : "") + (h.NoiDung || ""), DVT: h.DVT || "", SoLuong: so(h.SoLuong) || 0, GiaTri: Math.round(h._sau || 0) }; }) };
                goi("hdgt-ai-chiadot", { DuAnId: ctx.id() || null, DanhSach: JSON.stringify(vao) }).done(function (kq) {
                    de = kq && kq.ThamSo; $b.prop("disabled", false); $n.find(".q2-ai-tt").text("");
                    if (!de || !de.dot || !de.dot.length) { $n.find(".q2-ai-kq").html("<p class='q3-rong'>Claude chưa đưa ra được kế hoạch — viết rõ hơn số đợt / tỷ lệ.</p>"); return; }
                    var bang = "<table class='q3-bang'><thead><tr><th>Đợt</th><th>Điều kiện</th>" + hm.map(function (h) { return "<th class='q3-so'>" + E(h.NoiDung || "") + "</th>"; }).join("") + "</tr></thead><tbody>" +
                        (de.tam_ung > 0 ? "<tr><td>Tạm ứng</td><td>" + fs(de.tam_ung) + "% giá trị hợp đồng</td>" + hm.map(function () { return "<td></td>"; }).join("") + "</tr>" : "") +
                        de.dot.map(function (d, i) { return "<tr><td>Đợt " + (i + 1) + "</td><td>" + E(d.dieu_kien || "") + "</td>" + hm.map(function (h) { var x = (d.dong || []).filter(function (z) { return String(z.id) === String(h.Id); })[0]; return "<td class='q3-so'>" + (x ? fs(x.pt) + "%" : "–") + "</td>"; }).join("") + "</tr>"; }).join("") + "</tbody></table>";
                    $n.find(".q2-ai-kq").html("<p>" + E(de.giai_thich || "") + "</p>" + ((de.canh_bao || []).length ? "<p class='q2-ai-cb'>⚠ " + de.canh_bao.map(E).join("<br>⚠ ") + "</p>" : "") + bang +
                        "<div class='q2-ai-nut'><button type='button' class='btn btn-light q3-nut' data-k='ai-ap'><i class='far fa-check'></i> Áp dụng vào bảng</button><span class='q2-ai-tt'>Phần mềm tự cân đợt cuối cho đủ 100% và tiền tới đồng; bấm Lưu mới ghi.</span></div>");
                }).fail(function (m) {
                    $b.prop("disabled", false); $n.find(".q2-ai-tt").text("");
                    $n.find(".q2-ai-kq").html("<p class='q2-ai-cb'>" + (m === "CHUA_BAT" ? "Chưa khai báo khoá Claude — quản trị nhập ở Cấu hình chung › «Claude hỗ trợ công việc». Bạn vẫn chia đợt bằng tay được (ô Số đợt + tỷ lệ)." : E(m)) + "</p>");
                });
            }).on("click", "[data-k='ai-ap']", function () {
                if (!de) return;
                var n = Math.max(1, Math.min(24, de.dot.length));
                dsHd.forEach(function (cx) { var dx = dkHd(cx); dx.TyLeTamUng = Math.max(0, Math.min(100, so(de.tam_ung) || 0)); dx.PhuongThuc = de.phuong_thuc === "KHOILUONG" ? "KHOILUONG" : "TYLE"; dx.SoDot = n; });
                khungDot();
                dsHd.forEach(function (cx) {
                    var ds = dotHd(cx).filter(function (y) { return y.SoDot > 0; }), t = gtHd(cx), hmX = hm.filter(function (h) { return h.HopDongId === cx.Id; });
                    ds.forEach(function (y, i) {
                        var d = de.dot[i] || {}; if (d.dieu_kien) y.MocDieuKien = String(d.dieu_kien).slice(0, 500);
                        var g = 0; y.KL = hmX.map(function (h) { var x = (d.dong || []).filter(function (z) { return String(z.id) === String(h.Id); })[0], pt = Math.max(0, Math.min(100, x ? so(x.pt) || 0 : 0)), sl = so(h.SoLuong) || 0;
                            var k = Math.round(sl * pt) / 100; if (sl > 0) g += k / sl * h._sau; return { HangMucId: h.Id, KhoiLuong: k }; });
                        y.TyLe = t > 0 ? g / t * 100 : 0;
                    });
                    if (ds.length) canDotCuoi(ds[0]);   // đợt cuối nhận phần còn lại từng dòng
                });
                sua(); ve(); $n.find(".q3-dong").trigger("click"); bao("Đã áp kế hoạch Claude gợi ý — xem lại rồi bấm Lưu.");
            });
        });
        tuTinhKhiGo($p, ve); phimExcel($p, "table.q2-excel");
        $p.on("change", ".q4-bang tr[data-i] .q3-o", function () {
            var i = +$(this).closest("tr").data("i"), f = $(this).data("f"), v = this.value;
            if (f === "CongViec") {
                var t = $.trim(v).toLowerCase(), c = ((st.cv && st.cv.ds) || []).filter(function (x) { return String(x.TenGoi).toLowerCase() === t || String(x.Ma || "").toLowerCase() === t; })[0];
                if (t && !c) { bao("Chọn công việc trong danh sách gợi ý (danh mục Công việc).", true); ve(); return; }
                st.hm[i].CongViecId = c ? c.Id : null;
                if (c && !st.hm[i].NoiDung) st.hm[i].NoiDung = c.TenGoi;
                sua(); ve(); return;
            }
            st.hm[i].TuTao = false;
            if (f === "TienTruoc" || f === "TienSau") {
                var x = st.hm[i], tien = so(v) || 0, vv = (so(x.VAT) || 0) / 100;
                if (!(so(x.SoLuong) > 0)) x.SoLuong = 1;
                var truoc = f === "TienSau" ? tien / (1 + vv) : tien, sau = f === "TienSau" ? tien : tien * (1 + vv);
                x.DonGia = Math.round((st.dk.DonGiaGomVAT ? sau : truoc) / so(x.SoLuong) * 100) / 100;
                if (!x.DVT) x.DVT = "Gói";
                sua(); ve(); return;
            }
            st.hm[i][f] = /SoLuong|DonGia|VAT/.test(f) ? so(v) : v;
            if (f === "MaDichVu") { st.hm[i].MaDichVu = v || null; if (v && ctx.tichDv) ctx.tichDv(v); }
            sua(); ve();
        }).on("change", "[data-hdi] [data-hf]", function () {
            var f = this.getAttribute("data-hf"), c = st.hd[+$(this).closest("[data-hdi]").data("hdi")]; c[f] = f === "GiaTri" ? so(this.value) : $.trim(this.value); sua();
            if (f === "GiaTri") { if (so(c.GiaTri) > 0 && !tongSau(st.hm.filter(function (x) { return x.HopDongId === c.Id; }))) phanBoHd(c); ve(); }   // chưa có số nào → chia xuống; đã có → chỉ đối chiếu
        }).on("click", "[data-k='hd-phanbo']", function () {
            var c = st.hd[+$(this).closest("[data-hdi]").data("hdi")], ds = st.hm.filter(function (x) { return x.HopDongId === c.Id && !x.LaConLai; });
            chiaTheoTyLe(ds, so(c.GiaTri)); sua(); ve(); bao("Đã chia giá trị hợp đồng xuống " + ds.length + " dòng — đơn giá tính lại theo tỷ lệ.");
        }).on("change", "input[data-gf]", function () {
            var c = st.hd.filter(function (x) { return x.Id === this.getAttribute("data-hd"); }, this)[0]; if (!c) return;
            phanBoHm(c, this.getAttribute("data-gf"), this.getAttribute("data-ten"), so(this.value) || 0); sua(); ve();
        }).on("click", "[data-k='hd-theocv']", function () {
            var c = st.hd[+$(this).closest("[data-hdi]").data("hdi")]; c.GiaTri = null; st.hm = st.hm.filter(function (x) { return !(x.HopDongId === c.Id && x.LaConLai); }); sua(); ve();
        })
          .on("click", "[data-k='tep-hd']", function () {
              var id = this.getAttribute("data-hd"), ten = this.getAttribute("data-dv") || "";
              canKt(function () { w.SBKT.dinhKem("HDDA", id, "Khối lượng chính" + (ten ? " — hạng mục " + ten : ""), function () { demTep(); }, DK); });
          })
          .on("click", "[data-k='them-dong']", function () {
              if (!st.hd.length) hdMoi("Khối lượng chính" + (ctx.ten() ? " — " + ctx.ten() : ""), []);
              var tat = st.hm.filter(function (y) { return !y.LaConLai; }), dv = dvDs(), x = { Id: uid(), NoiDung: "", DVT: "", SoLuong: null, DonGia: null, VAT: vatChung(), HopDongId: this.getAttribute("data-hd") || st.hd[0].Id, MaDichVu: null };
              if (dv && dv.length) { var chua = dv.filter(function (d) { return !tat.some(function (y) { return y.MaDichVu === d.Ma; }); })[0]; x.MaDichVu = chua ? chua.Ma : dv.length === 1 ? dv[0].Ma : null; }   // gợi ý phân loại đã tích ở tab 01 mà chưa có dòng
              st.hm.push(x); sua(); ve(); $g.find("tr[data-i='" + st.hm.indexOf(x) + "'] [data-f='NoiDung']").trigger("focus");
          })
          .on("click", "[data-k='nhan-hm']", function () { var i = +$(this).closest("tr").data("i"); st.hm.splice(i + 1, 0, $.extend({}, st.hm[i], { Id: uid() })); sua(); ve(); })
          .on("click", "[data-k='sua-hm-dong']", function () { st.moCv = null; ve(); })
          .on("change", ".q4-vatrieng select", function () { st.hm[+$(this).closest("[data-i]").data("i")].VAT = so(this.value); sua(); ve(); })
          .on("change", "[data-k='vatchung']", function () {   // đổi thuế suất chung: các dòng đang theo thuế suất chung đổi theo, dòng có thuế suất riêng giữ nguyên
              var cu = vatChung(), moi = so(this.value); st.hm.forEach(function (x) { if ((so(x.VAT) || 0) === cu) x.VAT = moi; }); st.dk.VATChung = moi; sua(); ve();
          })
          .on("paste", "table[data-dan] .q3-o", danExcel)
          .on("click", "[data-k='xuat-hm']", function () {
              tong(); taiExcel("BangGia_" + (ctx.ma() || "DuAn").replace(/[^\w.-]+/g, "_") + ".xlsx", ["STT", "Phân loại", "Nội dung", "ĐVT", "Số lượng", "ĐG chưa VAT", "ĐG có VAT", "Thành tiền trước VAT", "VAT %", "Tiền VAT", "Thành tiền có VAT"],
                  st.hm.map(function (x, i) { var v = 1 + (so(x.VAT) || 0) / 100, g = so(x.DonGia) || 0, gom = st.dk.DonGiaGomVAT; return [i + 1, x.MaDichVu ? tenPl(x.MaDichVu) : "", x.NoiDung, x.DVT, so(x.SoLuong), gom ? g / v : g, gom ? g : g * v, Math.round(x._truoc), so(x.VAT), Math.round(x._vat), Math.round(x._sau)]; }));
          })
          .on("click", "[data-k='lay-kh']", function () {
              var moi = (st.dt || []).filter(function (x) { return !st.hm.some(function (y) { return (x.CongViecId && y.CongViecId && String(x.CongViecId).toLowerCase() === String(y.CongViecId).toLowerCase()) || boDau(y.NoiDung) === boDau(x.TenGoi); }); });
              if (!st.hd.length) hdMoi("Khối lượng chính" + (ctx.ten() ? " — " + ctx.ten() : ""), []);
              moi.forEach(function (x) { st.hm.push({ Id: uid(), NoiDung: x.TenGoi, DVT: x.DVT || "", SoLuong: so(x.KhoiLuong), DonGia: null, VAT: vatChung(), CongViecId: x.CongViecId || null, HopDongId: st.hd[0].Id, MaDichVu: x.MaDichVu ? String(x.MaDichVu).toUpperCase() : null }); });
              sua(); ve(); bao("Đã thêm " + moi.length + " công việc từ kế hoạch — nhập đơn giá rồi Lưu.");
          })
          /* --- tab 03 --- */
          .on("click", "[data-k='mo-dot']", function () { var d = st.dot[+$(this).closest("[data-d]").data("d")], k = d.HopDongId + "|" + d.SoDot; st.moDot[k] = this.getAttribute("aria-expanded") !== "true"; ve(); })
          .on("click", "[data-k='kl-bo']", function () { datKl(st.dot[+$(this).closest("[data-d]").data("d")], this.getAttribute("data-hm"), 0); sua(); ve(); })
          .on("click", "[data-k='dk-mo']", function () { st.dkMo = !st.dkMo; ve(); })
          .on("click", "[data-k='them-dot']", function () {
              var c = hdCua($(this).closest(".q2-tt-hd").attr("data-hd")), dk = dkHd(c), n = dotHd(c).filter(function (d) { return d.SoDot > 0; }), cuoi = n[n.length - 1];
              if (n.length >= 24) return bao("Tối đa 24 đợt.", true);
              if (cuoi && cuoi.DaThu) return bao("Đợt cuối đã thu / đã đề nghị — không còn khối lượng để chia thêm đợt.", true);
              if (cuoi && !(cuoi.KL || []).length) { var hmC = st.hm.filter(function (y) { return y.HopDongId === c.Id; }); if (dk.PhuongThuc === "KHOILUONG") cuoi.KL = hmC.map(function (h) { return { HangMucId: h.Id, KhoiLuong: klDot(cuoi, h) || 0 }; }); }
              dk.SoDot = n.length + 1; khungDot(); var moi = dotHd(c).filter(function (d) { return d.SoDot === dk.SoDot; })[0]; moi.TyLe = 0; moi.KL = dk.PhuongThuc === "KHOILUONG" ? st.hm.filter(function (y) { return y.HopDongId === c.Id; }).map(function (h) { return { HangMucId: h.Id, KhoiLuong: 0 }; }) : [];
              if (cuoi && dk.SoDot === 2) { cuoi = dotHd(c).filter(function (d) { return d.SoDot === 1; })[0]; cuoi.TyLe = 70; cuoi.KL = dk.PhuongThuc === "KHOILUONG" ? st.hm.filter(function (y) { return y.HopDongId === c.Id; }).map(function (h) { return { HangMucId: h.Id, KhoiLuong: Math.round((so(h.SoLuong) || 0) * 70) / 100 }; }) : []; canDotCuoi(cuoi); bao("Đợt 1 tạm để 70%, đợt 2 nhận phần còn lại — sửa lại theo hợp đồng."); }
              else if (cuoi) bao("Giảm tỷ lệ / khối lượng đợt " + (dk.SoDot - 1) + " — đợt " + dk.SoDot + " tự nhận phần còn lại.");
              sua(); ve();
          })
          .on("click", "[data-k='them-tu']", function () { var c = hdCua($(this).closest(".q2-tt-hd").attr("data-hd")); dkHd(c).TyLeTamUng = 30; khungDot(); sua(); ve(); $tt.find(".q4-dot [data-k='tamung']").first().trigger("focus").trigger("select"); })
          .on("click", "[data-k='xoa-dot']", function () {
              var d = st.dot[+$(this).closest("[data-d]").data("d")], c = hdCua(d.HopDongId), dk = dkHd(c);
              if (d.SoDot === 0) { dk.TyLeTamUng = 0; st.dot.splice(st.dot.indexOf(d), 1); }
              else {
                  if (dotHd(c).some(function (y) { return y.SoDot > d.SoDot && y.DaThu; })) return bao("Đợt sau đã thu / đã đề nghị — không xoá được đợt này.", true);
                  st.dot.splice(st.dot.indexOf(d), 1); dotHd(c).forEach(function (y) { if (y.SoDot > d.SoDot) { y.SoDot--; if (/^Đợt \d+$/.test(y.TenDot || "")) y.TenDot = "Đợt " + y.SoDot; } }); dk.SoDot = Math.max(0, (parseInt(dk.SoDot, 10) || 1) - 1);
                  var ds = dotHd(c).filter(function (y) { return y.SoDot > 0; }), cu = ds[ds.length - 1]; if (ds.length === 1 && !cu.DaThu) { cu.TyLe = 100; cu.KL = dk.PhuongThuc === "KHOILUONG" ? st.hm.filter(function (y) { return y.HopDongId === c.Id; }).map(function (h) { return { HangMucId: h.Id, KhoiLuong: so(h.SoLuong) || 0 }; }) : []; } else if (ds.length) canDotCuoi(ds[0]);
              }
              sua(); ve();
          })
          .on("click", "[data-k='capnhat-dot']", function () {
              var c = hdCua($(this).closest(".q2-tt-hd").attr("data-hd")), ds = dotHd(c).filter(function (y) { return y.SoDot > 0; }), doi = 0; if (!ds.length) return bao("Chưa chia đợt nào.", true);
              ds.forEach(function (d) { if (d.DaThu) return; doi++; var ids = st.hm.map(function (h) { return h.Id; }); d.KL = (d.KL || []).filter(function (k) { return ids.indexOf(k.HangMucId) >= 0; }); });
              canDotCuoi(ds[0]); ve(); bao("Đã tính lại " + doi + " đợt theo bảng giá hiện tại" + (doi < ds.length ? ", giữ nguyên " + (ds.length - doi) + " đợt đã thu." : "."));
          })
          .on("click", "[data-k='chia-deu']", function () { var c = hdCua($(this).closest(".q2-tt-hd").attr("data-hd")); if (!dotHd(c).some(function (y) { return y.SoDot > 0; })) return bao("Thêm đợt trước.", true); uocDot(c); sua(); ve(); })
          .on("click", "[data-k='mau-mo']", function () { st.mauDot = +this.getAttribute("data-n") || 1; st.kieuTT = this.getAttribute("data-v"); ve(); var $m = $tt.find(".q4-mau").first(); if ($m.length) $m[0].scrollIntoView({ block: "start" }); })
          .on("click", "[data-k='xuat-dot']", function () {
              var c = hdCua($(this).closest(".q2-tt-hd").attr("data-hd")), o = []; tong();
              dotHd(c).forEach(function (d) { if (d.SoDot < 1) return; st.hm.filter(function (x) { return x.HopDongId === c.Id; }).forEach(function (x) { var k = klDot(d, x) || 0, sl = so(x.SoLuong) || 0; o.push([d.SoDot, x.NoiDung, k, d.MocDieuKien || "", ddmm(d.NgayNghiemThuDuKien), ddmm(d.NgayDuKien), x.DVT, sl ? Math.round(k / sl * x._sau) : 0]); }); });
              taiExcel("TienDoThanhToan_" + (ctx.ma() || "DuAn").replace(/[^\w.-]+/g, "_") + ".xlsx", ["Đợt", "Nội dung", "Khối lượng", "Điều kiện", "Ngày nghiệm thu", "Ngày thanh toán", "ĐVT", "Thành tiền có VAT"], o);
          })
          .on("click", "[data-k='excel-dot']", function () {
              var c = hdCua($(this).closest(".q2-tt-hd").attr("data-hd"));
              if (dotHd(c).some(function (d) { return d.SoDot > 0 && d.DaThu; })) return bao("Đã có đợt đã thu / đã đề nghị — sửa các đợt còn lại trực tiếp trên màn.", true);
              docExcel(function (rows) {
                  var ds = nhanDot(rows), tot = ds.filter(function (x) { return !x.loi; });
                  xemTruoc("Nhập tiến độ thanh toán", ["Đợt", "Nội dung", "Khối lượng", "Điều kiện", "Nghiệm thu", "Thanh toán"], ds.map(function (x) { return { o: [x.n, x.ten, fs(x.kl), x.dk, ddmm(x.nt), ddmm(x.tt)], loi: x.loi }; }),
                      "Tệp cần cột: Đợt, Nội dung (trùng tên ở bảng giá), Khối lượng, Điều kiện, Ngày nghiệm thu, Ngày thanh toán — dùng «Xuất Excel» làm mẫu.", function () {
                          var dk = dkHd(c); dk.SoDot = Math.max.apply(null, tot.map(function (x) { return x.n; })); dk.PhuongThuc = "KHOILUONG"; khungDot();
                          var hmC = st.hm.filter(function (y) { return y.HopDongId === c.Id; });
                          dotHd(c).forEach(function (d) { if (d.SoDot < 1) return; var cua = tot.filter(function (x) { return x.n === d.SoDot; }); d.KL = hmC.map(function (h) { var k = 0; cua.forEach(function (x) { if (x.hm.Id === h.Id) k += x.kl; }); return { HangMucId: h.Id, KhoiLuong: k }; });
                              cua.forEach(function (x) { if (x.dk) d.MocDieuKien = x.dk; if (x.nt) d.NgayNghiemThuDuKien = x.nt; if (x.tt) d.NgayDuKien = x.tt; }); });
                          sua(); ve(); bao("Đã nhận " + tot.length + " dòng — kiểm lại rồi bấm Lưu.");
                      });
              });
          })
          .on("click", "[data-k='xoa-hd']", function () {
              var ci = +$(this).closest("tr").data("hd"), c = st.hd[ci], n = st.hm.filter(function (x) { return x.HopDongId === c.Id; }).length;
              if (n && !confirm("Bỏ hợp đồng «" + (c.TenHopDong || "") + "» cùng " + n + " công việc con khỏi bảng giá? (Lưu mới ghi; có thể phục hồi ở «Lịch sử & phục hồi»)")) return;
              st.hm = st.hm.filter(function (x) { return x.HopDongId !== c.Id; }); st.hd.splice(ci, 1); sua(); ve();
          })
          .on("change", ".q2-chuyen select", function () { var x = st.hm[+$(this).closest(".q2-chuyen").data("i")]; x[this.getAttribute("data-cf")] = this.value; sua(); ve(); })
          .on("click", "[data-k='mau-menu']", function (e) { e.stopPropagation(); var $d = $(this).siblings(".q2-mau-ds"), mo = $d.prop("hidden"); $d.prop("hidden", !mo); $(this).attr("aria-expanded", mo);
              $(document).off(".q2mau"); if (mo) $(document).on("click.q2mau", function (ev) { if (!$(ev.target).closest(".q2-mau-menu").length) { $d.prop("hidden", true); $(document).off(".q2mau"); } })
                  .on("keydown.q2mau", function (ev) { if (ev.key === "Escape") { ev.stopPropagation(); $d.prop("hidden", true); $(document).off(".q2mau"); } }); })
          .on("click", "[data-k='mau-menu-tat']", function () { $(this).closest(".q2-mau-ds").prop("hidden", true); $(document).off(".q2mau"); })
          .on("click", "[data-k='kieu-tt']", function () { $(document).off(".q2mau"); var v = String($(this).data("v") || ""); st.kieuTT = v === "dot" ? "" : v; ve(); })
          .on("change", ".q2-mau .q2-mau-o", function () {   // 14/12 sửa trực tiếp trong mẫu — cùng quy tắc bảng «Nhập theo đợt»
              var d = st.dot[+$(this).data("d")]; if (!d || d.DaThu) return;
              var c = st.hd.filter(function (y) { return y.Id === d.HopDongId; })[0], ds0 = st.hm.filter(function (y) { return y.HopDongId === d.HopDongId; }), v = so(this.value);
              var cuoi = dotHd(c).filter(function (y) { return y.SoDot > 0; }).pop();
              if ($(this).data("mtl")) { d.TyLe = Math.max(0, Math.min(100, v || 0)); d.KL = []; }
              else {
                  var dat = {};   // công việc → khối lượng mới
                  if ($(this).data("mhm")) { var slH = +$(this).data("mhmsl") || 0, pt = Math.max(0, Math.min(100, slH > 0 ? (v || 0) / slH * 100 : (v || 0))); /* khối lượng hạng mục → % áp đều các công việc con */ String($(this).data("mhm")).split(",").forEach(function (id) { var x = ds0.filter(function (y) { return y.Id === id; })[0]; if (x) dat[id] = Math.round((so(x.SoLuong) || 0) * pt) / 100; }); }
                  else { var id = String($(this).data("mcv")); dat[id] = Math.max(0, v || 0); }
                  Object.keys(dat).forEach(function (id) {   // không vượt phần còn lại của dòng (đợt cuối chưa thu tự nhận phần dư)
                      var x = ds0.filter(function (y) { return y.Id === id; })[0]; if (!x) return; var khac = 0;
                      dotHd(c).forEach(function (y) { if (y.SoDot > 0 && y !== d && (y !== cuoi || cuoi.DaThu)) khac += klDot(y, x) || 0; });
                      var toiDa = Math.max(0, Math.round(((so(x.SoLuong) || 0) - khac) * 100) / 100);
                      if (dat[id] > toiDa + 0.005) { bao("«" + (x.NoiDung || "") + "»: còn " + fs(toiDa) + " " + (x.DVT || "") + " chưa chia — đã đặt tối đa.", true); dat[id] = toiDa; }
                  });
                  d.KL = ds0.map(function (y) { return { HangMucId: y.Id, KhoiLuong: y.Id in dat ? dat[y.Id] : klDot(d, y) }; }); tong();
                  var t0 = c ? gtHd(c) : 0, g0 = 0; ds0.forEach(function (y) { var sl = so(y.SoLuong) || 0, k = d.KL.filter(function (z) { return z.HangMucId === y.Id; })[0]; if (sl > 0 && k) g0 += (k.KhoiLuong || 0) / sl * y._sau; });
                  d.TyLe = t0 > 0 ? g0 / t0 * 100 : d.TyLe;
              }
              if (d !== cuoi) canDotCuoi(d);   // đợt cuối nhận phần còn lại; tạm ứng giữ nguyên, thu hồi tự tính lại
              sua(); ve();
          })
          .on("change", "[data-k='mau-dot']", function () { st.mauDot = parseInt(this.value, 10) || 1; ve(); })
          .on("click", "[data-k='mau-in']", function () {   // In / lưu PDF mẫu đang xem (cửa sổ in riêng, không kèm giao diện)
              var $m = $(this).closest(".q2-mau").find(".q2-mau-giay").first(); if (!$m.length) return;
              var w = window.open("", "_blank"); if (!w) { bao("Trình duyệt chặn cửa sổ in — cho phép cửa sổ bật lên rồi thử lại.", true); return; }
              w.document.write("<!DOCTYPE html><html><head><meta charset='utf-8'><title>" + E($(this).data("ten") || "Mẫu") + "</title><style>body{font:13px/1.45 'Times New Roman',serif;margin:18mm 14mm;color:#000}table{border-collapse:collapse;width:100%;margin:8px 0}th,td{border:1px solid #000;padding:4px 6px;vertical-align:top}th{text-align:center;font-weight:bold}.q3-so{text-align:right;white-space:nowrap}.q2-mau-qh{text-align:center;font-weight:bold}.q2-mau-tde{text-align:center;font-size:16px;font-weight:bold;margin:10px 0 2px}.q2-mau-ky{display:flex;justify-content:space-around;text-align:center;margin-top:24px}.q2-mau-ky div{min-height:90px}small{font-size:11px}tr.q2-tongcong td,tr.q2-03a-hd td{font-weight:bold}@page{size:A4 landscape}</style></head><body>" + $m.clone().find("tr.q3-xl-cot").remove().end().html() + "</body></html>");
              w.document.close(); w.focus(); setTimeout(function () { w.print(); }, 300);
          })
          .on("change", ".q4-dot .q3-o", function () {
            if (this.getAttribute("data-k")) return;   // ô tỷ lệ tạm ứng: xử lý ở điều khoản
            var d = st.dot[+$(this).closest("[data-d]").data("d")], f = $(this).data("f"), hm = $(this).data("kl"), hp = $(this).data("klpt"), klq = $(this).data("klq");
            if (klq) { if (!tachDotCuoi(d, String(klq), so(this.value))) datKl(d, String(klq), so(this.value)); sua(); ve(); return; }
            if (f === "TyLe") {   // không vượt phần các đợt khác chưa dùng (đợt cuối tự nhận phần còn lại)
                var cX = hdCua(d.HopDongId), dsX = dotHd(cX).filter(function (y) { return y.SoDot > 0; }), cuX = dsX[dsX.length - 1], kh = 0; dsX.forEach(function (y) { if (y !== d && y !== cuX) kh += so(y.TyLe) || 0; if (y === cuX && y.DaThu) kh += so(y.TyLe) || 0; });
                var vX = Math.max(0, so(this.value) || 0), td = Math.max(0, Math.round((100 - kh) * 10000) / 10000); if (vX > td + 0.0001) { bao((kh > 0 ? "Các đợt khác đã dùng " + fs(kh) + "% — đã" : "Đã") + " đặt tối đa " + fs(td) + "%.", true); vX = td; }
                d.TyLe = vX; d.KL = []; canDotCuoi(d); sua(); ve(); return;
            }
            if (f === "TienThuHoi" || f === "TyLeThuHoi") {
                var cY = hdCua(d.HopDongId), tuY = Math.round(gtHd(cY) * (so(dkHd(cY).TyLeTamUng) || 0) / 100), khY = 0;
                if (dkHd(cY).ThuHoiTU !== "RIENG") { dotHd(cY).forEach(function (y) { if (y.SoDot > 0) y.TyLeThuHoi = tuY > 0 ? (y._th || 0) / tuY * 100 : 0; }); dkHd(cY).ThuHoiTU = "RIENG"; }   // 16/12 nhập tỷ lệ thẳng ở từng đợt
                dotHd(cY).forEach(function (y) { if (y.SoDot > 0 && y.SoDot < d.SoDot) khY += y._th || 0; });
                var tY = f === "TienThuHoi" ? so(this.value) || 0 : Math.round(tuY * (so(this.value) || 0) / 100), mY = Math.max(0, Math.min(tuY - khY, d._nt - (d._gl || 0)));
                if (tY > mY + 0.5) { bao("Thu hồi tối đa " + fs(mY, 0) + " đ ở đợt này.", true); tY = mY; }
                d.TyLeThuHoi = tuY > 0 ? Math.max(0, tY) / tuY * 100 : 0; sua(); ve(); return;
            }
            // 14/12 bảng chung nhiều hợp đồng chính: ô chung (tỷ lệ đợt, điều kiện, ngày) ghi cho mọi hợp đồng cùng số đợt
            var chung = !!$(this).closest("[data-chung]").length && (f === "TyLe" || f === "MocDieuKien" || f === "NgayDuKien") && !hm && !hp;
            if (chung) { var v0 = f === "TyLe" ? so(this.value) : $.trim(this.value);
                st.dot.filter(function (y) { return y.SoDot === d.SoDot && !y.DaThu && st.hd.some(function (c) { return c.Id === y.HopDongId; }); }).forEach(function (y) {
                    if (f === "TyLe") { y.TyLe = v0; y.KL = []; canDotCuoi(y); } else y[f] = v0; });
                sua(); ve(); return; }
            if (hp) {
                // 14/12: % riêng của dòng trong đợt (theo tỷ lệ) → khối lượng = % × KL dòng; tỷ lệ giá trị đợt = Σ giá trị các dòng ÷ giá trị hợp đồng
                var c = st.hd.filter(function (y) { return y.Id === d.HopDongId; })[0], ds0 = st.hm.filter(function (y) { return y.HopDongId === d.HopDongId; });
                var pt0 = so(this.value); if (pt0 != null && (pt0 < 0 || pt0 > 100)) { bao("Tỷ lệ của dòng phải từ 0 đến 100%.", true); pt0 = Math.max(0, Math.min(100, pt0)); }
                var kl0 = ds0.map(function (y) { return { HangMucId: y.Id, KhoiLuong: y.Id === hp ? Math.round((so(y.SoLuong) || 0) * (pt0 || 0)) / 100 : klDot(d, y) }; });
                d.KL = kl0; tong();
                var t0 = c ? gtHd(c) : 0, g0 = 0; ds0.forEach(function (y) { var sl = so(y.SoLuong) || 0, k = kl0.filter(function (z) { return z.HangMucId === y.Id; })[0]; if (sl > 0 && k) g0 += (k.KhoiLuong || 0) / sl * y._sau; });
                d.TyLe = t0 > 0 ? g0 / t0 * 100 : pt0;   // giữ đủ số lẻ để tiền đợt = Σ tiền từng dòng (hiển thị 2 số lẻ)
                if (ds0.every(function (y) { var k = kl0.filter(function (z) { return z.HangMucId === y.Id; })[0], sl = so(y.SoLuong) || 0; return !sl || Math.abs((k.KhoiLuong || 0) - Math.round(sl * (pt0 || 0)) / 100) < 0.005; })) { d.TyLe = pt0; d.KL = []; }   // mọi dòng cùng % → về dạng chung
            }
            else if (f === "TyLe") { d.TyLe = so(this.value); d.KL = []; }   // sửa % đợt → mọi dòng theo % đợt
            if (hp || f === "TyLe") canDotCuoi(d);   // 14/12 đợt cuối tự nhận phần còn lại
            if (hp || f === "TyLe") { /* đã xử lý */ }
            else if (hm) {
                // 14/12 Đợt A: không cho tổng khối lượng các đợt vượt khối lượng hợp đồng của dòng (máy chủ cũng chặn)
                var hx = st.hm.filter(function (y) { return y.Id === hm; })[0], v = so(this.value);
                if (hx && v != null) {
                    var dsH = st.dot.filter(function (y) { return y.HopDongId === d.HopDongId && y.SoDot > 0; }), cuoiH = dsH[dsH.length - 1];
                    var khac = 0; dsH.forEach(function (y) { if (y !== d && (y !== cuoiH || cuoiH.DaThu)) khac += klDot(y, hx) || 0; });   // đợt cuối chưa thu tự nhận phần còn lại
                    var toiDa = Math.max(0, Math.round(((so(hx.SoLuong) || 0) - khac) * 100) / 100);
                    if (v > toiDa + 0.005) { bao("«" + (hx.NoiDung || "") + "»: còn " + fs(toiDa) + " " + (hx.DVT || "") + " chưa chia vào đợt — đã đặt tối đa.", true); v = toiDa; }
                }
                d.KL = (d.KL || []).filter(function (k) { return k.HangMucId !== hm; }); d.KL.push({ HangMucId: hm, KhoiLuong: v });
                canDotCuoi(d);
            }
            else if (f === "TyLeToiThieu") d[f] = so(this.value) == null ? null : Math.max(0, Math.min(100, so(this.value)));
            else d[f] = $.trim(this.value);
            sua(); ve();
        }).on("change", "[data-k='gomvat']", function () {
            // 14/12 bảng giá hai dạng: đổi dạng giữ nguyên thành tiền — đơn giá quy đổi (giữ số lẻ, chỉ làm tròn khi hiển thị / ở dòng tổng)
            var gom = this.value === "1";
            if (gom !== !!st.dk.DonGiaGomVAT) st.hm.forEach(function (h) {
                var dg = so(h.DonGia), v = (so(h.VAT) || 0) / 100; if (dg == null || h.LaConLai) return;
                h.DonGia = gom ? Math.round(dg * (1 + v) * 10000) / 10000 : dg / (1 + v);
            });
            st.dk.DonGiaGomVAT = gom; sua(); ve();
        })
          .on("click", "[data-k='sua-hm'], [data-k='mo-cv']", function () { var x = st.hm[+$(this).closest("tr").data("i")]; st.moCv = st.moCv === x.Id ? null : x.Id; ve(); $p.find(".q2-cvdong .q3-cv").trigger("focus"); })
          .on("change", ".q2-cvo .q3-cv", function () {
              var i = +$(this).closest(".q2-cvo").data("i"), t = $.trim(this.value).toLowerCase(), c = ((st.cv && st.cv.ds) || []).filter(function (x) { return String(x.TenGoi).toLowerCase() === t || String(x.Ma || "").toLowerCase() === t; })[0];
              if (t && !c) { bao("Chọn công việc trong danh sách gợi ý (danh mục Công việc).", true); ve(); return; }
              st.hm[i].CongViecId = c ? c.Id : null; if (c && !st.hm[i].NoiDung) st.hm[i].NoiDung = c.TenGoi; sua(); ve();
          })
          .on("change", ".q2-tt-hd [data-k='sodot'], .q2-tt-hd [data-k='tamung'], .q2-tt-hd [data-k='giulai'], .q2-tt-hd [data-k='pt'], .q2-tt-hd [data-k='thuhoi']", function () {
              var $w = $(this).closest(".q2-tt-hd"), id = $w.attr("data-hd"), el = this, kk = $(this).data("k");
              // 14/12 bảng chung nhiều hợp đồng chính: điều khoản trên thanh chung áp cho MỌI hợp đồng chính
              var dsHd = $w.attr("data-chung") ? st.hd.slice() : st.hd.filter(function (y) { return String(y.Id) === id; });
              if (!dsHd.length) return;
              if ($w.attr("data-chung")) { var k0 = dkHd(st.hd[0]); dsHd.forEach(function (c) { if (c === st.hd[0]) return; var dx = dkHd(c);   // đồng bộ điều khoản chung theo hợp đồng đầu
                  dx.TyLeTamUng = k0.TyLeTamUng; dx.TyLeGiuLai = k0.TyLeGiuLai; dx.ThuHoiTU = k0.ThuHoiTU; dx.PhuongThuc = k0.PhuongThuc; }); }
              dsHd.forEach(function (c) { dkMot(c, el, kk); });
              sua(); ve();
          });
          function dkMot(c, el, kk) {
              var dk = dkHd(c);
              if (kk === "sodot") { dk.SoDot = parseInt(el.value, 10) || 0; khungDot(); uocDot(c); }
              else if (kk === "tamung") { dk.TyLeTamUng = Math.max(0, Math.min(100, so(el.value) || 0)); khungDot(); }
              else if (kk === "giulai") dk.TyLeGiuLai = Math.max(0, Math.min(100, so(el.value) || 0));
              else if (kk === "thuhoi") {   // RIENG: bắt đầu từ số thu hồi đang tính để sửa tiếp
                  if (el.value === "RIENG") { var tu0 = Math.round(gtHd(c) * (so(dk.TyLeTamUng) || 0) / 100); dotHd(c).forEach(function (d) { if (d.SoDot > 0) d.TyLeThuHoi = tu0 > 0 ? (d._th || 0) / tu0 * 100 : 0; }); }
                  dk.ThuHoiTU = /^(TYLE|RIENG)$/.test(el.value) ? el.value : "DON"; }
              else {   // 14/12: đổi phương thức giữ số đã chia — sang «khối lượng cụ thể» chép khối lượng từng dòng đang tính theo %
                  if (el.value === "KHOILUONG" && dk.PhuongThuc !== "KHOILUONG") { var hmC = st.hm.filter(function (y) { return y.HopDongId === c.Id; });
                      dotHd(c).filter(function (y) { return y.SoDot > 0; }).forEach(function (y) { y.KL = hmC.map(function (h) { return { HangMucId: h.Id, KhoiLuong: klDot(y, h) }; }); }); }
                  dk.PhuongThuc = el.value;
              }
          }
          $p
           .on("click", "[data-k='xoa-hm']", function () { st.hm.splice(+$(this).closest("tr").data("i"), 1); sua(); ve(); })
          .on("click", "[data-k='mau-hm']", function () { taiExcel("Mau_GiaTriHopDong.xlsx", ["Phân loại", "Nội dung", "ĐVT", "Số lượng", st.dk.DonGiaGomVAT ? "Đơn giá có VAT" : "Đơn giá chưa VAT", "VAT %"], [["Chỉnh lý", "Chỉnh lý tài liệu", "Mét", "", "", 8], ["Số hóa", "Số hóa tài liệu", "Trang A4", "", "", 8]]); })
          .on("click", "[data-k='excel-hm']", function () {
              docExcel(function (rows) {
                  var ds = chuanCay(), timHd = function (ten) {   // cột G: tên / số hợp đồng — chưa có thì thêm hợp đồng mới
                      ten = $.trim(ten || ""); if (!ten) return st.hd[0] ? st.hd[0].Id : hdMoi("Khối lượng chính — " + (ctx.ten() || "")).Id;
                      var c = st.hd.filter(function (x) { return boDau(x.TenHopDong) === boDau(ten) || (x.SoHopDong && boDau(x.SoHopDong) === boDau(ten)); })[0];
                      return (c || hdMoi(ten)).Id;
                  };
                  // nhận cả tệp có cột STT / Phân loại ở đầu: dò theo tiêu đề, không có tiêu đề thì theo thứ tự tệp mẫu
                  // 16/12: bỏ qua các dòng tựa đề phía trên; đã có tiêu đề thì cột nào không thấy là KHÔNG CÓ (trước đây lấy theo vị trí → tệp thiếu cột VAT lấy nhầm đơn giá làm thuế suất)
                  var iD = -1; rows.slice(0, 15).some(function (r, i) { var t = (r || []).map(boDau).join("|"); if (/noi dung|cong viec|hang muc/.test(t) && /so luong|khoi luong|don gia|dvt|(^|\|)(sl|kl)(\||$)/.test(t)) { iD = i; return true; } });
                  if (iD > 0) rows = rows.slice(iD);
                  var dau = (rows[0] || []).map(boDau), cot = function (re, md) { var i = dau.findIndex(function (x) { return re.test(x); }); return i >= 0 ? i : iD >= 0 ? -1 : md; };
                  var cN = cot(/noi dung|cong viec|hang muc$/, 1), cP = cot(/phan loai|hang muc chinh/, 0), cD = cot(/dvt|don vi/, 2), cS = cot(/so luong|khoi luong|^sl$|^kl$/, 3), cG0 = cot(st.dk.DonGiaGomVAT ? /(dg|don gia).*(co|gom) vat/ : /(dg|don gia).*chua vat/, -1), cG = cG0 >= 0 ? cG0 : cot(/don gia|^dg$/, 4), cV = cot(/vat.*%|^vat|thue suat/, 5), cH = cot(/hop dong/, -1), pl = plDs();
                  var thue = function (v) { var n = so(v); return n == null ? vatChung() : n > 0 && n < 1 ? Math.round(n * 1e4) / 100 : n; };   // ô Excel định dạng 8% đọc ra 0,08
                  if (cN < 0 || cS < 0 || cG < 0) { bao("Tệp thiếu cột «Nội dung», «Số lượng» hoặc «Đơn giá» — dùng «Tải Excel mẫu».", true); return; }
                  var ds2 = rows.slice(1).filter(function (r) { return $.trim(r[cN] || "") && !/^(tong cong( .*)?|cong|tong)$/.test(boDau(r[cN]) + ($.trim(r[cD] || "") ? "." : "")); }).map(function (r) {
                      var f = boDau(r[cP]), ma = f ? (pl.filter(function (d) { return boDau(d.Ten) === f || d.Ma === f.toUpperCase(); })[0] || {}).Ma : null;
                      var x = { Id: uid(), NoiDung: $.trim(r[cN]), DVT: $.trim(r[cD] || ""), SoLuong: so(r[cS]), DonGia: so(r[cG]), VAT: thue(r[cV]), MaDichVu: ma || doanDv(String(r[cN]), pl), _hd: cH >= 0 ? r[cH] : "" };
                      x._loi = !x.DVT ? "Thiếu ĐVT" : x.SoLuong == null ? "Số lượng không phải số" : x.SoLuong < 0 || x.DonGia < 0 ? "Số âm" : x.VAT < 0 || x.VAT > 100 ? "VAT không đúng" : ""; tinhDong(x); return x; });
                  xemTruoc("Nhập bảng giá từ Excel", ["Phân loại", "Nội dung", "ĐVT", "Số lượng", st.dk.DonGiaGomVAT ? "Đơn giá có VAT" : "ĐG chưa VAT", "VAT %", "Thành tiền có VAT"], ds2.map(function (x) { return { o: [x.MaDichVu ? tenPl(x.MaDichVu) : "", x.NoiDung, x.DVT, fs(x.SoLuong), fs(x.DonGia, 0), fs(x.VAT), fs(x._sau, 0)], loi: x._loi }; }),
                      "Đơn giá đọc theo cách trình bày đang chọn (" + (st.dk.DonGiaGomVAT ? "có VAT" : "chưa VAT") + ").", function () {
                          var tot = ds2.filter(function (x) { return !x._loi; }); tot.forEach(function (x) { x.HopDongId = timHd(x._hd); if (x.MaDichVu && ctx.tichDv) ctx.tichDv(x.MaDichVu); });
                          st.hm = st.hm.filter(function (h) { return h.NoiDung; }).concat(tot); sua(); ve(); bao("Đã thêm " + tot.length + " hạng mục — kiểm lại rồi bấm Lưu.");
                      });
              });
          })
          .on("click", "[data-k='ls']", function () { lichSu("hdgt-lichsu", "hdgt-phuchoi", function () { nap(true); }); })
          .on("click", "[data-k='cocau']", function () {
              if (st.ban) bao("Bảng giá có thay đổi chưa lưu — cơ cấu tính theo số đã lưu.", true);
              var mo = function () { SBSucKhoe.coCau(ctx.id(), ctx.ma()); };
              if (!$("link[href*='sb-duan-suckhoe.css']").length) $("head").append("<link rel='stylesheet' href='/css/sb-duan-suckhoe.css?v=1414wff'>");
              if (window.SBSucKhoe) mo(); else $.ajax({ url: "/js/sb-duan-suckhoe.js?v=1414wff", dataType: "script", cache: true }).done(mo).fail(function () { bao("Không tải được hộp cơ cấu.", true); });
          });

        function lichSu(lenhDoc, lenhPh, sau) {
            if (!ctx.id()) { bao("Dự án chưa lưu — chưa có lịch sử.", true); return; }
            goi(lenhDoc, { DuAnId: ctx.id() }).done(function (ds) {
                ds = ds || [];
                var $n = moHop("Lịch sử lưu", ds.length ? "<table class='q3-bang'><thead><tr><th>Thời điểm</th><th>Người lưu</th><th>Thao tác</th><th class='q3-so'>Trước</th><th class='q3-so'>Sau</th><th></th></tr></thead><tbody>" +
                    ds.map(function (x) { return "<tr><td>" + E(x.Ngay) + "</td><td>" + E(x.Nguoi) + "</td><td>" + (x.HanhDong === "PHUCHOI" ? "Phục hồi" : "Lưu") + "</td><td class='q3-so'>" + fs(x.TongCu, 0) + "</td><td class='q3-so'>" + fs(x.TongMoi, 0) +
                        "</td><td><button type='button' class='btn btn-light q3-nut' data-ph='" + x.Id + "' title='Đưa về trạng thái TRƯỚC lần lưu này'><i class='far fa-undo'></i> Phục hồi</button></td></tr>"; }).join("") + "</tbody></table>"
                    : "<p class='q3-rong'>Chưa có lần lưu nào.</p>");
                $n.on("click", "[data-ph]", function () {
                    if (!confirm("Đưa dữ liệu về trạng thái trước lần lưu này? (lần phục hồi cũng được ghi lịch sử)")) return;
                    goi(lenhPh, { DuAnId: ctx.id(), DanhSach: JSON.stringify({ LsId: +this.getAttribute("data-ph") }) })
                        .done(function () { $n.remove(); bao("Đã phục hồi."); sau(); }).fail(function (m) { bao(m, true); });
                });
            }).fail(function (m) { bao(m, true); });
        }
        me.lichSu = lichSu;

        function nap(ep) {
            if (st.daNap && !ep) return $.Deferred().resolve().promise();
            // 12/12 tối chủ dự án «Open all 3 tabs»: dự án chưa lưu → bảng giá trống, lưu tab này sẽ lưu «Thông tin chung» trước
            var dau = ctx.id() ? goi("hdgt-doc", { DuAnId: ctx.id() }) : $.Deferred().resolve({}).promise();
            return dau.done(function (r) {
                r = r || {}; st.daNap = true; st.ban = false; ctx.ban();
                st.hm = (r.HangMuc || []).map(function (x) { return { Id: x.Id, NoiDung: x.NoiDung, DVT: x.DVT, SoLuong: x.SoLuong, DonGia: x.DonGia, VAT: x.VAT, CongViecId: x.CongViecId || null, HopDongId: x.HopDongId || null, MaDichVu: x.MaDichVu ? String(x.MaDichVu).toUpperCase() : null, LaConLai: !!x.LaConLai }; });
                st.dt = r.DuTru || [];   // công việc đã dự trù — 14/12: lấy từ «Kế hoạch thực hiện» tab 03 (tách rời Kế hoạch chi phí), có sẵn mã hạng mục chính
                // 14/12 chủ dự án «đổi Hợp đồng chính: Khối lượng chính» — tên mặc định cũ hiện theo tên mới (ghi khi Lưu)
                st.hd = (r.HopDong || []).map(function (c) { return { Id: c.Id, TenHopDong: String(c.TenHopDong || "").replace(/^Hợp đồng chính(?=\s*(—|$))/, "Khối lượng chính"), SoHopDong: c.SoHopDong || "", GiaTri: c.GiaTriHopDong > 0 ? c.GiaTriHopDong : null, DichVu: c.DichVu ? c.DichVu.map(function (m) { return String(m).toUpperCase(); }) : null }; });
                var dk = r.DieuKhoan || {};
                st.dk = { SoDot: dk.SoDot == null ? ((r.Dot || []).filter(function (d) { return d.SoDot > 0; }).length || 2) : dk.SoDot, TyLeTamUng: dk.TyLeTamUng == null ? (((r.Dot || []).filter(function (d) { return d.SoDot === 0; })[0] || {}).TyLe || 0) : dk.TyLeTamUng,
                    DonGiaGomVAT: dk.DonGiaGomVAT == null ? true : !!dk.DonGiaGomVAT, PhuongThuc: dk.PhuongThuc || "TYLE", VATChung: dk.VATChung == null ? null : dk.VATChung };
                st.phien = r.PhienLuu == null ? null : r.PhienLuu; st.ttKh = r.TrangThaiKh;   // 16/12 chống lưu đè + trạng thái kế hoạch
                st.dkh = {};
                (r.DieuKhoanHd || []).forEach(function (x, i) {
                    var dotX = (r.Dot || []).filter(function (d) { return d.HopDongId === x.HopDongId; });
                    st.dkh[x.HopDongId] = { SoDot: x.SoDot == null ? (dotX.filter(function (d) { return d.SoDot > 0; }).length || (i === 0 ? 2 : 1)) : x.SoDot,
                        TyLeTamUng: x.TyLeTamUng == null ? ((dotX.filter(function (d) { return d.SoDot === 0; })[0] || {}).TyLe || 0) : x.TyLeTamUng,
                        PhuongThuc: x.PhuongThuc || "TYLE", TyLeGiuLai: x.TyLeGiuLai || 0, ThuHoiTU: /^(TYLE|RIENG)$/.test(x.ThuHoiTU || "") ? x.ThuHoiTU : "DON" };
                });
                st.dot = (r.Dot || []).map(function (d) {
                    // 13/12: «Nội dung thanh toán / Điều kiện» = MocDieuKien; dữ liệu cũ đặt tên đợt riêng (khác «Đợt k») thì coi tên đó là điều kiện
                    var md = d.TenDot && !/^(Đợt \d+|Tạm ứng hợp đồng)$/.test(d.TenDot) ? d.TenDot : "";
                    return { Id: d.Id, NgayNghiemThuDuKien: d.NgayNghiemThuDuKien || "", TyLeToiThieu: d.TyLeToiThieu, TyLeThuHoi: d.TyLeThuHoi, SoDaThu: d.SoDaThu || 0, HopDongId: d.HopDongId || null, SoDot: d.SoDot, TenDot: d.TenDot, MocDieuKien: d.MocDieuKien || "", TyLe: d.TyLe, DaThu: !!d.DaThu, SoTienLuu: d.DaThu ? d.SoTien : null, KL: d.KL || [],
                        NgayDuKien: d.NgayDuKien || "", DaThanhToan: !!d.DaThanhToan, CoDeNghi: !!d.CoDeNghi, NgayThucTe: d.NgayThucTe || null }; });   // 14/12 Đợt A: ngày dự kiến + tình trạng
                st.gtCu = !st.hm.length && r.DuAn && r.DuAn.GiaTriHD > 0 ? r.DuAn.GiaTriHD : null;   // dự án chưa có bảng giá: giá trị HĐ cũ → số tổng, phân bổ xuống hạng mục
                // 14/12: theo tỷ lệ, máy chủ trả khối lượng mọi dòng (= SL × % đợt) → chỉ giữ dòng có % riêng, để sửa SL / % đợt vẫn tự tính lại
                st.dot.forEach(function (d) {
                    var c = st.hd.filter(function (y) { return y.Id === d.HopDongId; })[0];
                    if (!d.KL || !d.KL.length || (c && dkHd(c).PhuongThuc === "KHOILUONG")) return;
                    d.KL = d.KL.filter(function (k) { var h = st.hm.filter(function (y) { return y.Id === k.HangMucId; })[0];
                        return h && Math.abs((so(k.KhoiLuong) || 0) - Math.round((so(h.SoLuong) || 0) * (so(d.TyLe) || 0)) / 100) > 0.005; });
                });
                // 16/12: hợp đồng chưa có số (chưa ký) mà giá trị = tổng bảng giá → để giá trị tự theo bảng giá; đã ký thì giữ số hợp đồng, lệch thì báo
                st.hd.forEach(function (c) { var s0 = tongSau(st.hm.filter(function (x) { return x.HopDongId === c.Id; })); if (s0 > 0 && !soHd(c) && Math.abs((so(c.GiaTri) || 0) - s0) < 1) c.GiaTri = null; });
                khungDot(); ve(); napCv(); demTep();
                if (!st.loai) goi("dinhmuc-mau", {}).done(function (d) { st.loai = (d && d.Loai) || []; ve(); });   // tên hạng mục chính cho mã không còn tích
                // 14/12 chủ dự án: Cập nhật dự án KHÔNG nhúng gì của «Lập kế hoạch kinh phí» → bỏ khối «Dự trù triển khai theo định mức» (sb-duan-dinhmuc.js, dữ liệu Kế hoạch chi phí).
                //   Hàm dinhMuc() giữ lại nhưng không gọi; dự trù chi phí của dự án lập ở tab 03 «Kế hoạch thực hiện» (dữ liệu riêng).
            }).fail(function (m) { $p.html("<div class='q3-rong q3-loi'><i class='fas fa-exclamation-circle'></i> " + E(m) + "</div>"); });
        }
        /* 12/12 khuya đặc tả định mức: mỗi dòng hợp đồng = một CÔNG VIỆC CHI TIẾT (danh mục CongViecController); nhóm của công việc = hạng mục định mức.
           V_i = Σ SL HĐ × đơn giá HĐ các dòng thuộc nhóm i (sp_DUAN_DINHMUC). Danh sách công việc + nhóm: dinhmuc-hd (dự án) hoặc dinhmuc-mau-cv (bộ chuẩn). */
        function napCv() {
            if (st.cv) return;
            st.cv = { ds: [], ten: {}, nhom: {} };
            var nhan = function (d) {
                d = d || {};
                (d.CongViecDs || []).forEach(function (c) { st.cv.ten[String(c.Id).toLowerCase()] = c.TenGoi; });
                st.cv.ds = d.CongViecDs || [];
                (d.Nhom || []).forEach(function (g) { (g.CongViec || []).forEach(function (c) { st.cv.nhom[String(c.CongViecId).toLowerCase()] = g.TenLoai; }); });
                (d.Loai || []).forEach(function (l) { (l.CongViec || []).forEach(function (c) { var k = String(c.Id).toLowerCase(); if (!st.cv.nhom[k]) st.cv.nhom[k] = l.TenGoi; }); });
                if (!$("#q3CvDs").length) $g.parent().append("<datalist id='q3CvDs'>" + st.cv.ds.map(function (c) { return "<option value='" + E(c.TenGoi) + "'>" + E((c.Ma || "") + (st.cv.nhom[String(c.Id).toLowerCase()] ? " · " + st.cv.nhom[String(c.Id).toLowerCase()] : "")) + "</option>"; }).join("") + "</datalist>");
                ve();
            };
            var mau = function () { return goi("dinhmuc-mau-cv", {}).done(nhan); };
            (ctx.id() ? goi("dinhmuc-hd", { DuAnId: ctx.id() }).then(function (d) { if (!d || !(d.CongViecDs || []).length) return mau(); nhan(d); }, mau) : mau());
        }
        function chipCv(x, i) {   // dưới nội dung: công việc chi tiết đã gắn (nhóm định mức) — bấm để đổi
            var k = String(x.CongViecId || "").toLowerCase(), ten = k && st.cv && st.cv.ten[k], nh = k && st.cv && st.cv.nhom[k];
            return "<button type='button' class='q2-cvchip" + (k ? "" : " q2-cvchip-chua") + "' data-k='mo-cv' title='Công việc chi tiết của dòng — nhóm công việc quyết định tỷ lệ chi phí dự trù'>" +
                (k ? "<i class='far fa-link'></i><span>" + E(ten || "Công việc đã gắn") + (nh ? " · " + E(nh) : "") + "</span>" : "<i class='far fa-link'></i><span>Gắn việc</span>") + "</button>";
        }
        function oChuyen(x, dv) {   // chuyển công việc con sang hạng mục chính / hợp đồng khác
            var cur = trongDv(x, dv) ? x.MaDichVu : "";
            return "<div class='q2-chuyen' data-i='" + st.hm.indexOf(x) + "'>" + (dv.length ? "<label><span>Hạng mục chính</span><select class='q3-o' data-cf='MaDichVu'><option value=''" + (cur ? "" : " selected") + ">(Thẳng dưới hợp đồng)</option>" +
                dv.map(function (d) { return "<option value='" + E(d.Ma) + "'" + (d.Ma === cur ? " selected" : "") + ">" + E(d.Ten) + "</option>"; }).join("") + "</select></label>" : "") +
                (st.hd.length > 1 ? "<label><span>Hợp đồng</span><select class='q3-o' data-cf='HopDongId'>" + st.hd.map(function (c) { return "<option value='" + E(c.Id) + "'" + (c.Id === x.HopDongId ? " selected" : "") + ">" + E(c.TenHopDong || c.SoHopDong || "Hợp đồng") + "</option>"; }).join("") + "</select></label>" : "") + "</div>";
        }
        function oVat(x) {
            var v = so(x.VAT), ds = [0, 5, 8, 10]; if (v != null && ds.indexOf(v) < 0) ds.push(v);
            return "<select class='q3-o q2-vat' data-f='VAT' aria-label='VAT (%)'>" + ds.map(function (d) { return "<option value='" + d + "'" + (d === v ? " selected" : "") + ">" + fs(d) + "%</option>"; }).join("") + "</select>";
        }
        function oCv(x) {
            var k = String(x.CongViecId || "").toLowerCase(), ten = (st.cv && st.cv.ten[k]) || "", nh = st.cv && st.cv.nhom[k];
            return "<input class='q3-o q3-cv' data-f='CongViec' list='q3CvDs' value='" + E(ten) + "' placeholder='Chọn công việc…' aria-label='Công việc chi tiết'>" +
                (k ? "<small class='q3-cvnhom'>" + (nh ? E(nh) : "Chưa thuộc nhóm") + "</small>" : "");
        }
        function dinhMuc() {
            // 13/12: khối dự trù cần sb-duan-dinhmuc.css — nơi gọi chưa nạp thì tự nạp (tránh khối vỡ, chồng chữ)
            if (!$("link[href*='sb-duan-dinhmuc.css']").length) $("head").append("<link rel='stylesheet' href='/css/sb-duan-dinhmuc.css?v=1213q'>");
            var chay = function () {
                if (!st.$dm) { st.$dm = $("<div class='q2-dinhmuc'></div>"); $p.append(st.$dm); st.dm = SBDinhMuc.duTru(st.$dm, ctx.id()); }
                else if (st.dm && st.dm.napLai) st.dm.napLai();
            };
            if (window.SBDinhMuc) chay(); else $.ajax({ url: "/js/sb-duan-dinhmuc.js?v=1415b", dataType: "script", cache: true }).done(chay);  // v1212b
        }
        function luu() {
            st.hm = st.hm.filter(function (h) { return h.NoiDung || so(h.SoLuong) || so(h.DonGia); });   // bỏ dòng trống
            var thieu = st.hm.filter(function (h) { return !h.NoiDung || !h.DVT || so(h.SoLuong) == null; });
            if (thieu.length) { bao("Mỗi hạng mục cần nội dung, ĐVT và số lượng.", true); ve(); return $.Deferred().reject().promise(); }
            tong(); tyLeTheoKl();
            var dvL = chuanCay();
            tienDot();
            var dk0 = st.hd[0] ? dkHd(st.hd[0]) : {};   // khoá chung cũ = hợp đồng đầu (màn khác đọc DUAN_HOPDONG_DIEUKHOAN)
            var ds = { DieuKhoan: { DonGiaGomVAT: st.dk.DonGiaGomVAT, VATChung: vatChung(), SoDot: dk0.SoDot, TyLeTamUng: dk0.TyLeTamUng, PhuongThuc: dk0.PhuongThuc },
                DieuKhoanHd: st.hd.map(function (c) { var d = dkHd(c); return { HopDongId: c.Id, SoDot: d.SoDot, TyLeTamUng: so(d.TyLeTamUng) || 0, PhuongThuc: d.PhuongThuc, TyLeGiuLai: so(d.TyLeGiuLai) || 0, ThuHoiTU: /^(TYLE|RIENG)$/.test(d.ThuHoiTU || "") ? d.ThuHoiTU : "DON" }; }), HopDong: st.hd.map(function (c) { return { Id: c.Id, TenHopDong: c.TenHopDong, SoHopDong: soHd(c), GiaTri: so(c.GiaTri) > 0 ? so(c.GiaTri) : null, DichVu: dvL.length ? dvHd(c, dvL).map(function (d) { return d.Ma; }) : (c.DichVu || []) }; }),
                HangMuc: st.hm.map(function (h) { return { Id: h.Id, NoiDung: h.NoiDung, DVT: h.DVT, SoLuong: so(h.SoLuong), DonGia: so(h.DonGia), VAT: so(h.VAT), CongViecId: h.CongViecId || "", HopDongId: h.HopDongId || "", MaDichVu: h.MaDichVu || "", LaConLai: !!h.LaConLai }; }),
                Dot: st.dot.map(function (d) { return { HopDongId: d.HopDongId, SoDot: d.SoDot, TenDot: d.TenDot, MocDieuKien: d.MocDieuKien || "", TyLe: so(d.TyLe), KL: d.KL || [], NgayDuKien: d.NgayDuKien || null, CoNgay: 1, CoNt: 1, NgayNghiemThuDuKien: d.NgayNghiemThuDuKien || null, TyLeToiThieu: so(d.TyLeToiThieu), TyLeThuHoi: so(d.TyLeThuHoi) }; }) };
            if (st.phien != null) ds.PhienLuu = st.phien;
            return guiLuu(ds);
        }
        function guiLuu(ds) {   // máy chủ yêu cầu lý do / xác nhận → hỏi tại chỗ rồi gửi lại
            var kq = $.Deferred();
            goi("hdgt-luu", { DuAnId: ctx.id(), DanhSach: JSON.stringify(ds) }).done(function () {
                var lech = st.hd.reduce(function (t, c) { return t + (so(c.GiaTri) > 0 ? Math.round(so(c.GiaTri)) - tongSau(st.hm.filter(function (x) { return x.HopDongId === c.Id; })) : 0); }, 0);   // 16/12 nhắc ngay khi lưu: giá trị ký khác tổng bảng giá
                bao("Đã lưu giá trị hợp đồng và tiến độ thanh toán."); if (Math.abs(lech) >= 1) bao("Giá trị hợp đồng lệch " + fs(lech, 0) + " đ so với tổng bảng giá — kiểm ở tab 02.", true); st.daNap = false; st.ban = false; nap(true).always(function () { kq.resolve(); }); $(document).trigger("sb:duAnDaLuu", [ctx.id()]);
            }).fail(function (m) {
                m = String(m || "");
                if (/\[CANLYDO\]/.test(m)) return hoiLyDo("Lý do điều chỉnh giá trị hợp đồng", m.replace(/^.*\[CANLYDO\]\s*/, ""), "Vd: Phụ lục 01 bổ sung khối lượng").done(function (l) { ds.LyDo = l; guiLuu(ds).then(kq.resolve, kq.reject); }).fail(kq.reject);
                if (/\[XACNHANXOA\]/.test(m)) return hoiCo("Xoá hạng mục đang dùng trong kế hoạch?", m.replace(/^.*\[XACNHANXOA\]\s*/, "") + ". Dòng kế hoạch vẫn giữ, chỉ mất liên kết với hạng mục.", "Vẫn xoá").done(function () { ds.XacNhanXoa = 1; guiLuu(ds).then(kq.resolve, kq.reject); }).fail(kq.reject);
                if (/tải lại rồi nhập tiếp/.test(m)) hoiCo("Có người vừa lưu trước bạn", m, "Tải bản mới").done(function () { nap(true); });
                else bao(m, true);
                kq.reject(m);
            });
            return kq.promise();
        }
        return me;
    }

    /* ======================================================================================
       TAB 3 — KẾ HOẠCH THỰC HIỆN
       ====================================================================================== */
    var TT = { 0: ["Chưa phê duyệt", "warn"], 1: ["Chờ phê duyệt", "warn"], 2: ["Đã phê duyệt", "ok"], 3: ["Không duyệt", "bad"], 4: ["Không duyệt", "bad"] };
    function Tab3(ctx, $p) {
        var st = { dong: [], kh: null, da: {}, hmHd: [], cv: null, ban: false, daNap: false, con: "ct", tim: "", loc: w.sbQ3MoKh ? "cuatoi" : "", hmLoc: "", thu: {}, ngan: null };
        w.sbQ3MoKh = false;   // 15/12 link chuông «Bạn được giao phụ trách» (?sua=…&kh=1): mở tab Kế hoạch, lọc «Việc tôi phụ trách»
        var me = { ban: function () { return st.ban; }, nap: nap, luu: luu, dongBoDv: dongBoDv, veLai: function () { if (st.daNap) ve(); },
            // 15/12 khung «✨ Trợ lý AI» dùng chung: số liệu tab Kế hoạch
            troLy: function () { if (!st.daNap) return null; var k = kiemTra();
                return { ten: "Kế hoạch thực hiện", ds: k.ds, tinh: k.tinh.concat(k.can.slice(0, 10).map(function (q) { return { ten: "«" + q.ten + "»", gt: q.nd, cach: q.cach }; })), anh: anhChupAi(k),
                    xem: function (con) { if (con === "td") { st.con = "ct"; st.tdMo = true; } else if (con === "nph") { st.con = "ct"; st.loc = "chuagiao"; } else st.con = con; if (con === "nt") st.bg = null; ve(); } }; } };
        $p.html("<div class='q3-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tải kế hoạch thực hiện…</div>");
        /* 12/12 khuya chủ dự án «các hạng mục công việc được chọn từ tab Thông tin chung, chọn bao nhiêu hạng mục là hiển thị trong tab Kế hoạch thực hiện»:
           mỗi ô tích «Dịch vụ / Hạng mục chính» = một hạng mục (khớp theo tên loại dự án, không phân biệt dấu / hoa thường).
           Chưa có → tự thêm; bỏ tích → hạng mục trống thì gỡ, đã có công việc / số liệu thì GIỮ + cảnh báo (toàn vẹn dữ liệu). Kế hoạch chờ duyệt / đã duyệt không tự đổi. */
        function chuan(t) { t = String(t || "").trim().toLowerCase(); t = w.sbBoDau ? sbBoDau(t) : t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d"); return t.replace(/\s+/g, " "); }
        function laLoai(ten, l) { var a = chuan(ten), b = chuan(l.TenGoi); return !!b && (a === b || a.indexOf(b + " ") === 0); }   // «Chỉnh lý tài liệu» thuộc loại «Chỉnh lý»
        function dongBoDv() {
            var chon = ctx.dichVu ? ctx.dichVu() : [];
            var lam = function (loai) {
                var theoMa = {}; loai.forEach(function (l) { theoMa[String(l.Ma || "").toUpperCase()] = l; });
                var loaiCua = function (x) { return loai.filter(function (l) { return laLoai(x.TenGoi, l); })[0]; };
                var them = 0, go = 0;
                st.dong.forEach(function (x) { x._ngoaiDv = false; });
                ganHd();
                if (!khoa() && ctx.coKh) {
                    chon.forEach(function (m) {
                        var l = theoMa[m]; if (!l) return;
                        if (cha().some(function (x) { return x.MaDichVu === m || laLoai(x.TenGoi, l); })) return;
                        st.dong.push({ Id: uid(), ChaId: null, TenGoi: l.TenGoi, DVT: "", TuNgay: st.da.BatDau || "", DenNgay: st.da.KetThuc || "", MaDichVu: m }); them++;
                    });
                }
                cha().forEach(function (x) {
                    var l = loaiCua(x); if (!l || chon.indexOf(String(l.Ma || "").toUpperCase()) >= 0) return;   // không thuộc loại nào → hạng mục tự đặt, giữ nguyên
                    var coSo = cuaCha(x.Id).length || so(x.ChiPhi) || so(x.KhoiLuong);
                    if (!coSo && !khoa() && ctx.coKh) { st.dong = st.dong.filter(function (y) { return y.Id !== x.Id; }); go++; } else x._ngoaiDv = true;
                });
                if (them || go) { sua(); bao((them ? "Đã thêm " + them + " hạng mục" : "") + (them && go ? ", " : "") + (go ? "đã gỡ " + go + " hạng mục trống" : "") + " theo «Dịch vụ / Hạng mục chính» ở tab Thông tin chung."); }
                if (st.daNap) ve();
            };
            if (st.loaiDm) { lam(st.loaiDm); return; }
            goi("dinhmuc-mau", {}).done(function (d) { st.loaiDm = (d && d.Loai) || []; lam(st.loaiDm); });
        }
        /* 14/12 chủ dự án «Tab Kế hoạch cũng phân hạng mục như bên hợp đồng»: Hợp đồng › Hạng mục chính › Công việc.
           Dòng hạng mục (ChaId trống) mang HopDongId + MaDichVu; dữ liệu cũ tự suy: hạng mục hợp đồng đã gắn → tên trùng loại → hợp đồng có hạng mục chính đó → hợp đồng đầu */
        /* 14/12 chủ dự án: «Kế hoạch sẽ có những nhóm hạng mục (đã chọn trong Thông tin chung) / danh sách các công việc»
           → mỗi hạng mục chính một nhóm (không nhân theo hợp đồng); hợp đồng chứa hạng mục đó chỉ hiện nhãn cạnh tên. */
        var LA = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"];
        function maCua(x) {
            if (x.MaDichVu) return String(x.MaDichVu).toUpperCase();
            var hm = x.HangMucHdId ? st.hmHd.filter(function (h) { return h.Id === x.HangMucHdId; })[0] : null;
            if (hm && hm.MaDichVu) return String(hm.MaDichVu).toUpperCase();
            return (st.loaiDm || []).filter(function (l) { return laLoai(x.TenGoi, l); }).map(function (l) { return String(l.Ma || "").toUpperCase(); })[0] || null;
        }
        function ganHd() { cha().forEach(function (x) { if (!x.MaDichVu) x.MaDichVu = maCua(x); }); }
        function nhanHd(x) {   // «HĐ I · II»: hợp đồng có hạng mục chính này ở Bảng giá
            var ds = st.hdKh || [], m = x.MaDichVu; if (!ds.length || !m) return "";
            var co = []; ds.forEach(function (d, k) {
                var dv = (d.DichVu || []).map(function (v) { return String(v).toUpperCase(); });
                if (dv.indexOf(m) >= 0 || st.hmHd.some(function (h) { return h.HopDongId === d.Id && String(h.MaDichVu || "").toUpperCase() === m; })) co.push(LA[k] || k + 1);
            });
            return co.length ? "<span class='q3-hdnhan' title='Thuộc hợp đồng " + co.join(", ") + " (Bảng giá)'>HĐ " + co.join(" · ") + "</span>" : "";
        }
        function la(x) { return !!x.ChaId || !st.dong.some(function (y) { return y.ChaId === x.Id; }); }
        function cuaCha(id) { return st.dong.filter(function (x) { return x.ChaId === id; }); }
        function cha() { return st.dong.filter(function (x) { return !x.ChaId; }); }
        // 14/12 chủ dự án: Kế hoạch thực hiện TÁCH RỜI «Lập kế hoạch kinh phí» — không khoá theo duyệt kế hoạch chi phí, không đọc / ghi / trình duyệt bên đó
        // 16/12 thiết kế mới có phê duyệt: chờ duyệt / đã duyệt → khoá (popup dự án truyền ctx.khoaKh; nơi nhúng khác: máy chủ tự chặn)
        function khoa() { return !!(ctx.khoaKh && ctx.khoaKh()); }
        // thứ tự hiển thị: hạng mục rồi các công việc con
        function xep() { var kq = []; cha().forEach(function (c) { kq.push(c); cuaCha(c.Id).forEach(function (x) { kq.push(x); }); }); st.dong = kq; }
        /* 15/12: máy chủ trả DaLam = sản lượng chấm công của công việc trong CẢ dự án. Cùng công việc ở nhiều dòng (nhiều hạng mục) → chia theo khối lượng kế hoạch
           từng dòng để không tính lặp: tổng các dòng = đúng số đã làm; dòng không có khối lượng nhận 0; mọi dòng đều không có khối lượng → chia đều. Một dòng thì giữ nguyên. */
        function dlNhom() {
            if (st.nho && st.nho.dl) return st.nho.dl;
            var m = {}; st.dong.forEach(function (x) { if (!x.CongViecId || !la(x)) return; var k = HOA(x.CongViecId), g = m[k] || (m[k] = { n: 0, kl: 0, dl: null });
                g.n++; g.kl += Math.max(0, so(x.KhoiLuong) || 0); if (x.DaLam != null) g.dl = Math.max(g.dl || 0, +x.DaLam || 0); });
            if (st.nho) st.nho.dl = m; return m;
        }
        function daLam(x) {
            var g = x.CongViecId && dlNhom()[HOA(x.CongViecId)]; if (!g || g.n < 2 || g.dl == null) return x.DaLam;
            return g.kl > 0 ? g.dl * Math.max(0, so(x.KhoiLuong) || 0) / g.kl : g.dl / g.n;
        }
        function tienDo(x) {
            if (x.ChaId || !cuaCha(x.Id).length) { var kl = so(x.KhoiLuong);
                var dl = daLam(x); if (kl > 0 && dl > 0) return Math.min(100, dl / kl * 100);   // sản lượng chấm công thắng
                var tay = tdTay(x); if (tay) return +tay.PhanTram;                     // 15/12: % tự khai (công việc không có sản lượng)
                return kl > 0 && x.DaLam != null ? Math.min(100, x.DaLam / kl * 100) : (x.DaLam > 0 ? null : 0); }
            var ds = cuaCha(x.Id), cp = 0, td = 0; ds.forEach(function (y) { var c = so(y.ChiPhi) || 1; cp += c; td += c * (tienDo(y) || 0); }); return cp ? td / cp : 0;
        }
        function gop(x) {   // hạng mục: cộng từ công việc con
            var ds = cuaCha(x.Id); if (!ds.length) return x;
            var g = { ChiPhi: 0, NhanSu: 0, MayMoc: 0, TuNgay: null, DenNgay: null };
            ds.forEach(function (y) { g.ChiPhi += so(y.ChiPhi) || 0; g.NhanSu += so(y.NhanSu) || 0; g.MayMoc += so(y.MayMoc) || 0;
                if (y.TuNgay && (!g.TuNgay || y.TuNgay < g.TuNgay)) g.TuNgay = y.TuNgay; if (y.DenNgay && (!g.DenNgay || y.DenNgay > g.DenNgay)) g.DenNgay = y.DenNgay; });
            return g;
        }
        function tongHop() {
            var t = { cp: 0, ns: 0, mm: 0, tu: null, den: null, td: 0, nhom: { xong: 0, dang: 0, sap: 0, chua: 0 } }, hn = iso(new Date()), cpTd = 0;
            st.dong.filter(la).forEach(function (x) {
                var c = so(x.ChiPhi) || 0; t.cp += c;
                if (x.TuNgay && (!t.tu || x.TuNgay < t.tu)) t.tu = x.TuNgay; if (x.DenNgay && (!t.den || x.DenNgay > t.den)) t.den = x.DenNgay;
                var p = tienDo(x) || 0; cpTd += c || 1; t.td += (c || 1) * p;
                if (p >= 100) t.nhom.xong++; else if (p > 0 || (x.TuNgay && x.TuNgay <= hn && (!x.DenNgay || x.DenNgay >= hn))) t.nhom.dang++;
                else if (x.TuNgay && x.TuNgay > hn) t.nhom.sap++; else t.nhom.chua++;
            });
            t.td = cpTd ? t.td / cpTd : 0;
            // nhân sự / máy móc dự kiến = lúc đông nhất (công việc chồng thời gian cộng dồn theo tuần); thiếu ngày thì lấy dòng lớn nhất
            var dsLa = st.dong.filter(la), dinh = function (f) {
                var m = 0; dsLa.forEach(function (x) { m = Math.max(m, so(x[f]) || 0); });
                if (!t.tu || !t.den) return m;
                for (var d = dn(t.tu), b = dn(t.den); d <= b; d.setDate(d.getDate() + 7)) {
                    var s = iso(d), e = congNgay(s, 6), c = 0;
                    dsLa.forEach(function (x) { if (x.TuNgay && x.DenNgay && x.TuNgay <= e && x.DenNgay >= s) c += so(x[f]) || 0; });
                    m = Math.max(m, c);
                }
                return m;
            };
            t.ns = dinh("NhanSu"); t.mm = dinh("MayMoc");
            return t;
        }
        function canhBaoDs() {
            var ds = [], hn = iso(new Date()), bd = st.da.BatDau, kt = st.da.KetThuc;
            st.dong.filter(la).forEach(function (x) {
                var ten = "«" + (x.TenGoi || "(chưa đặt tên)") + "»";
                if (!x.TuNgay || !x.DenNgay) ds.push(["warn", ten + " chưa có đủ ngày bắt đầu / kết thúc."]);
                else if (x.DenNgay < x.TuNgay) ds.push(["bad", ten + ": ngày kết thúc trước ngày bắt đầu."]);
                if (kt && x.DenNgay && x.DenNgay > kt) ds.push(["bad", ten + " kết thúc sau hạn hoàn thành dự án (" + ddmm(kt) + ")."]);
                if (bd && x.TuNgay && x.TuNgay < bd) ds.push(["warn", ten + " bắt đầu trước ngày bắt đầu dự án (" + ddmm(bd) + ")."]);
                if (x.ChaId && !x.CongViecId) ds.push(["warn", ten + " chưa gắn công việc danh mục — chưa chấm công / giao việc theo được."]);
                if (x.DenNgay && x.DenNgay < hn && (tienDo(x) || 0) < 100) ds.push(["bad", ten + " đã quá hạn mà mới đạt " + fs(tienDo(x) || 0) + "%."]);
                var ns = so(x.NangSuat), nhs = so(x.NhanSu), kl = so(x.KhoiLuong), n = soLV(x.TuNgay, x.DenNgay);
                if (ns > 0 && nhs > 0 && kl > 0 && n && kl / (ns * nhs) > n + 0.5) ds.push(["warn", ten + ": năng suất × nhân sự cần " + Math.ceil(kl / (ns * nhs)) + " ngày, kế hoạch chỉ " + n + " ngày."]);
            });
            cha().forEach(function (c) { if (c._ngoaiDv) ds.push(["warn", "«" + c.TenGoi + "» không còn trong «Dịch vụ / Hạng mục chính» đã chọn ở tab Thông tin chung (giữ lại vì đã có công việc / số liệu)."]); });
            cha().forEach(function (c) {
                var hm = st.hmHd.filter(function (h) { return h.Id === c.HangMucHdId; })[0]; if (!hm) return;
                cuaCha(c.Id).forEach(function (x) { if (so(x.KhoiLuong) > (so(hm.SoLuong) || 0) * 1.0001 && x.DVT === hm.DVT) ds.push(["warn", "«" + x.TenGoi + "» khối lượng vượt hạng mục hợp đồng (" + fs(hm.SoLuong) + " " + E(hm.DVT) + ")."]); });
            });
            return ds;
        }
        /* ===== 15/12 PHIÊN BẢN KẾ HOẠCH như các công ty lớn (SAP PS / Primavera: plan version) =====
           Dự toán (trước hợp đồng, chụp lúc chào giá) → Kế hoạch gốc (baseline, chốt sau khi ký) → Điều chỉnh (có lý do).
           Mỗi bản là ảnh chụp bất biến (sp_DUAN_KHTH_PhienBan); kế hoạch đang làm vẫn sửa bình thường. Chưa có Bảng giá
           hợp đồng = giai đoạn dự toán: cột Giá trị HĐ thành «Giá dự kiến» = chi phí ÷ (1 − % lợi nhuận mong muốn). */
        function napPb() {
            if (!ctx.id()) { st.pb = null; return; }
            goi("khth-pb-doc", { DuAnId: ctx.id() }).done(function (r) { st.pb = r || { PhienBan: [] }; if (st.daNap) ve(); }).fail(function () { st.pb = null; });
        }
        function pbDs(loai) { return ((st.pb && st.pb.PhienBan) || []).filter(function (p) { return !loai || p.Loai === loai; }); }
        function pbMoi(loai) { var d = pbDs(loai); return d.length ? d[d.length - 1] : null; }
        function laDuToan() { return !!(st.pb && !st.pb.CoHopDong); }
        function bienLN() { var b = st.pb ? +st.pb.BienLN : 20; return isNaN(b) ? 20 : b; }
        function giaDk(cp) { var b = bienLN(); return b < 100 ? cp / (1 - b / 100) : cp; }
        function oGiaDk(cp) {
            if (!ctx.xemHD) return "<td class='q3-so q3-gthd'></td>";
            if (!(cp > 0)) return "<td class='q3-so q3-gthd'><small class='q3-mo'>–</small></td>";
            var g = giaDk(cp);
            return "<td class='q3-so q3-gthd q3-giadk'><b>" + tr(g) + "</b><small class='q3-mo'>LN " + tr(g - cp) + "</small></td>";
        }
        function giaiDoan() {   // DT: chưa hợp đồng · SK: có hợp đồng chưa chốt gốc · GOC: đã chốt gốc
            if (!st.pb) return null;
            return !st.pb.CoHopDong ? "DT" : pbMoi("GOC") ? "GOC" : "SK";
        }
        function oDuToanKlc(ro) {
            if (!laDuToan() || !ctx.xemHD) return "";
            var dt = pbMoi("DUTOAN");
            return " <span class='q3-dt-nhan'><i class='far fa-drafting-compass' aria-hidden='true'></i> Dự toán trước hợp đồng</span>" +
                (ro ? " <small>· lợi nhuận mong muốn " + fs(bienLN()) + "%</small>"
                    : " <label class='q3-dt-bien' title='% lợi nhuận mong muốn trên giá chào — giá dự kiến = chi phí ÷ (1 − %)'>LN mong muốn <input class='q3-o' data-k='bien-ln' inputmode='decimal' value='" + E(fs(bienLN())) + "' aria-label='% lợi nhuận mong muốn'>%</label>") +
                (dt ? " <small class='q3-mo'>· đã chốt " + E(dt.Ten) + " " + ddmm(dt.NgayTao) + "</small>" : "");
        }
        function theGiaiDoan() {
            var g = giaiDoan(); if (!g) return "";
            var dc = pbDs("DIEUCHINH").length, dt = pbDs("DUTOAN").length;
            var gt = g === "DT" ? "Dự toán" : g === "SK" ? "Chưa chốt gốc" : dc ? "Điều chỉnh " + dc : "Kế hoạch gốc";
            var phu = g === "DT" ? (dt ? dt + " bản đã chốt" : "chưa chốt bản nào") : g === "SK" ? "đã có hợp đồng" : "chốt " + ddmm(pbMoi("GOC").NgayTao);
            return "<div class='q3-m-" + (g === "SK" ? "cam" : "tim") + " q3-the-gd' data-con='pb' role='button' tabindex='0' title='Giai đoạn kế hoạch — bấm để xem phiên bản & so sánh'><i class='far fa-code-branch' aria-hidden='true'></i><span>Giai đoạn kế hoạch</span><b>" + gt + "</b><small>" + phu + "</small></div>";
        }
        function anhChup() {   // ảnh chụp dòng kế hoạch đang hiển thị
            return st.dong.map(function (x) { return { Id: x.Id, ChaId: x.ChaId || null, TenGoi: x.TenGoi, CongViecId: x.CongViecId || null, MaDichVu: x.MaDichVu || null, HangMucHdId: x.HangMucHdId || null,
                DVT: x.DVT, KhoiLuong: so(x.KhoiLuong), NhanSu: so(x.NhanSu), MayMoc: so(x.MayMoc), TuNgay: x.TuNgay || null, DenNgay: x.DenNgay || null, ChiPhi: so(x.ChiPhi) }; });
        }
        function gtHdTong() { var b = bgTheoMa(), t = 0; b.thuTu.forEach(function (m) { t += b.gt[m] || 0; }); return t; }
        function chotPb(loai, ghiChu, tuDong) {
            if (!ctx.coKh || khoa()) return $.Deferred().reject().promise();
            if (!tuDong && st.ban) { bao("Lưu kế hoạch trước khi chốt phiên bản (bản chốt phải giống kế hoạch đã lưu).", true); return $.Deferred().reject().promise(); }
            if (!st.dong.length) { if (!tuDong) bao("Kế hoạch chưa có dòng nào để chốt.", true); return $.Deferred().reject().promise(); }
            var cp = tongHop().cp;
            var nd = { Loai: loai, GhiChu: ghiChu || "", TongChiPhi: cp, BienLN: loai === "DUTOAN" ? bienLN() : null,
                TongGiaTri: loai === "DUTOAN" ? giaDk(cp) : (ctx.xemHD ? gtHdTong() || null : null), Dong: anhChup() };
            return goi("khth-pb-ghi", { DuAnId: ctx.id(), Lenh: "CHUP", DanhSach: JSON.stringify(nd) })
                .done(function (r) { st.pb = r || st.pb; ve(); if (!tuDong) bao("Đã chốt " + ((pbMoi(loai) || {}).Ten || "phiên bản") + "."); })
                .fail(function (m) { if (!tuDong) bao(m, true); });
        }
        function tuChotDuToan() {   // lần đầu lấy Bảng giá: giữ lại dự toán đang có làm mốc so sánh trước khi kế hoạch đổi theo hợp đồng
            if (!st.pb || pbDs("DUTOAN").length || !st.dong.some(function (x) { return so(x.ChiPhi) > 0; })) return;
            chotPb("DUTOAN", "Tự chốt trước khi lấy Bảng giá hợp đồng", true).done(function () { bao("Đã tự chốt «" + ((pbMoi("DUTOAN") || {}).Ten || "Dự toán") + "» làm mốc so sánh trước khi lấy Bảng giá."); });
        }
        // so sánh: dòng hiện tại ↔ các bản chụp, ghép theo Id dòng (không đổi giữa các lần lưu)
        function pbTong(dong, id) { var c = dong.filter(function (y) { return y.ChaId === id; }); if (c.length) { var t = 0; c.forEach(function (y) { t += so(y.ChiPhi) || 0; }); return t; } var x = dong.filter(function (y) { return y.Id === id; })[0]; return x ? so(x.ChiPhi) || 0 : null; }
        function vePhienBan() {
            var g = giaiDoan(), ro = khoa() || !ctx.coKh;
            if (!g) return "<div class='q3-rong'>" + (ctx.id() ? "<i class='fas fa-circle-notch fa-spin'></i> Đang tải phiên bản kế hoạch…" : "Lưu Thông tin chung của dự án trước.") + "</div>";
            var dt = pbMoi("DUTOAN"), goc = pbMoi("GOC"), dc = pbMoi("DIEUCHINH"), cot = [];
            if (dt) cot.push({ p: dt, ten: dt.Ten }); if (goc) cot.push({ p: goc, ten: "Kế hoạch gốc" }); if (dc) cot.push({ p: dc, ten: dc.Ten });
            var tCp = tongHop().cp, tChi = chiTong(), thucTe = tChi.tt + tChi.cho;
            // 1. dải giai đoạn: Dự toán → Gốc → Hiện tại → Thực tế
            var buoc = function (ten, gt, phu, on, ic) { return "<div class='q3-pb-buoc" + (on ? " on" : "") + "'><i class='far fa-" + ic + "' aria-hidden='true'></i><span>" + ten + "</span><b>" + (gt == null ? "—" : tr(gt) + " <small>trđ</small>") + "</b><small>" + (phu || "") + "</small></div>"; };
            var lech = function (a, b) { return a != null && b ? (a - b >= 0 ? "+" : "") + fs(Math.round((a - b) / b * 1000) / 10) + "% so với " : ""; };
            var h = "<section class='q3-pb'><div class='q3-pb-dai'>" +
                buoc("Dự toán", dt ? dt.TongChiPhi : null, dt ? E(dt.Ten) + " · " + ddmm(dt.NgayTao) : "chưa chốt", !!dt, "drafting-compass") +
                buoc("Kế hoạch gốc", goc ? goc.TongChiPhi : null, goc ? "chốt " + ddmm(goc.NgayTao) + (dt ? " · " + lech(goc.TongChiPhi, dt.TongChiPhi) + "dự toán" : "") : g === "DT" ? "sau khi ký hợp đồng" : "chưa chốt", !!goc, "flag-checkered") +
                buoc("Kế hoạch hiện tại", tCp, (goc || dt) ? lech(tCp, (dc || goc || dt).TongChiPhi) + (dc ? dc.Ten : goc ? "gốc" : "dự toán") : "đang lập", true, "pencil-ruler") +
                buoc("Thực tế đã ghi nhận", tChi.n ? thucTe : null, tChi.n && (goc || dt) ? lech(thucTe, (goc || dt).TongChiPhi) + (goc ? "gốc" : "dự toán") : "", !!tChi.n, "receipt") + "</div>";
            // 2. chốt phiên bản tiếp theo (hỏi tại chỗ, không hộp thoại)
            if (!ro) {
                var loai = g === "DT" ? "DUTOAN" : g === "SK" ? "GOC" : "DIEUCHINH";
                var nhan = loai === "DUTOAN" ? "Chốt dự toán" + (dt ? " (bản mới)" : "") : loai === "GOC" ? "Chốt kế hoạch gốc" : "Chốt bản điều chỉnh";
                var goiY = loai === "DUTOAN" ? "Chụp lại dự toán hiện tại (chi phí + giá dự kiến) làm mốc khi chào giá. Có thể chốt nhiều lần." :
                    loai === "GOC" ? "Đã có hợp đồng: chốt kế hoạch theo Bảng giá làm mốc gốc — mọi thay đổi sau đó so với bản này." :
                    "Kế hoạch thay đổi so với gốc (phụ lục, phát sinh…): chốt bản điều chỉnh, bắt buộc ghi lý do.";
                h += "<div class='q3-pb-chot'><div><b>" + nhan + "</b><small>" + goiY + (st.ban ? " <span class='q3-loi'>Lưu kế hoạch trước khi chốt.</span>" : "") + "</small></div>" +
                    "<input class='q3-o' data-k='pb-ghichu' maxlength='1000' placeholder='" + (loai === "DIEUCHINH" ? "Lý do điều chỉnh (bắt buộc)…" : "Ghi chú (không bắt buộc)…") + "'>" +
                    "<button type='button' class='btn btn-light q3-nut q3-chinh' data-k='pb-chot' data-loai='" + loai + "'" + (st.ban ? " disabled" : "") + "><i class='far fa-lock'></i> " + nhan + "</button></div>";
            }
            // 3. bảng so sánh theo hạng mục / công việc
            if (cot.length) {
                h += "<div class='q3-cuon'><table class='q3-bang q3-pb-bang'><thead><tr><th class='q3-stt'>STT</th><th>Hạng mục / Công việc</th>" + cot.map(function (c) { return "<th class='q3-so'>" + E(c.ten) + "<br><small>" + ddmm(c.p.NgayTao) + " · trđ</small></th>"; }).join("") +
                    "<th class='q3-so'>Hiện tại<br><small>trđ</small></th><th class='q3-so'>Chênh lệch<br><small>so với " + E(cot[cot.length - 1].ten) + "</small></th><th class='q3-so'>Thực tế<br><small>trđ</small></th></tr></thead><tbody>";
                var cs = cot[cot.length - 1].p, ids = {}, i = 0, chua = function (id) { return !ids[id]; };
                var dongPb = function (x, stt, laCha) {
                    ids[x.Id] = 1;
                    var v = cot.map(function (c) { return pbTong(c.p.Dong || [], x.Id); }), hien = laCha ? gop(x).ChiPhi : so(x.ChiPhi) || 0, goc0 = v[v.length - 1], ch = chiDong(x);
                    var cl = goc0 == null ? "<small class='q3-mo'>mới</small>" : (hien - goc0 ? "<span class='" + (hien > goc0 ? "q3-loi" : "q3-tot") + "'>" + (hien > goc0 ? "+" : "") + tr(hien - goc0) + (goc0 ? " <small>(" + fs(Math.round((hien - goc0) / goc0 * 1000) / 10) + "%)</small>" : "") + "</span>" : "<small class='q3-mo'>=</small>");
                    return "<tr class='" + (laCha ? "q3-hm" : "q3-cv") + "'><td class='q3-stt'>" + stt + "</td><td>" + (laCha ? "<b>" + E(x.TenGoi || "") + "</b>" : E(x.TenGoi || "")) + "</td>" +
                        v.map(function (a) { return "<td class='q3-so'>" + (a == null ? "<small class='q3-mo'>–</small>" : tr(a)) + "</td>"; }).join("") +
                        "<td class='q3-so'><b>" + tr(hien) + "</b></td><td class='q3-so'>" + cl + "</td><td class='q3-so'>" + (ch.n ? tr(ch.tt + ch.cho) : "–") + "</td></tr>";
                };
                mucKh().forEach(function (c) { i++; if (c.chua) return; h += dongPb(c, LA[i - 1] || i, true); var j = 0; cuaCha(c.Id).forEach(function (x) { h += dongPb(x, ++j, false); }); });
                // dòng có trong bản chụp nhưng đã bỏ khỏi kế hoạch hiện tại
                var bo = []; cot.forEach(function (c) { (c.p.Dong || []).forEach(function (x) { if (chua(x.Id) && !bo.some(function (y) { return y.Id === x.Id; })) bo.push(x); }); });
                bo = bo.filter(function (x) { return !(x.ChaId && bo.some(function (y) { return y.Id === x.ChaId; }) && false); });
                if (bo.length) {
                    h += "<tr class='q3-pb-bo'><td></td><td colspan='" + (cot.length + 4) + "'><i class='far fa-minus-circle' aria-hidden='true'></i> Đã bỏ khỏi kế hoạch hiện tại</td></tr>";
                    bo.forEach(function (x) { var v = cot.map(function (c) { return (c.p.Dong || []).some(function (y) { return y.Id === x.Id; }) ? pbTong(c.p.Dong, x.Id) : null; });
                        h += "<tr class='q3-pb-bo-dong'><td></td><td>" + E(x.TenGoi || "") + "</td>" + v.map(function (a) { return "<td class='q3-so'>" + (a == null ? "<small class='q3-mo'>–</small>" : tr(a)) + "</td>"; }).join("") + "<td class='q3-so'>0</td><td class='q3-so'><span class='q3-tot'>−" + tr(v[v.length - 1] || 0) + "</span></td><td></td></tr>"; });
                }
                h += "</tbody><tfoot><tr class='q3-tongcong'><td></td><td>Tổng chi phí</td>" + cot.map(function (c) { return "<td class='q3-so'><b>" + tr(c.p.TongChiPhi || 0) + "</b></td>"; }).join("") +
                    "<td class='q3-so'><b>" + tr(tCp) + "</b></td><td class='q3-so'>" + tr(tCp - (cs.TongChiPhi || 0)) + "</td><td class='q3-so'>" + (tChi.n ? tr(thucTe) : "–") + "</td></tr>" +
                    (ctx.xemHD ? "<tr><td></td><td>Giá trị " + (cot.some(function (c) { return c.p.Loai !== "DUTOAN"; }) ? "hợp đồng / giá dự kiến" : "dự kiến chào") + "</td>" + cot.map(function (c) { return "<td class='q3-so'>" + (c.p.TongGiaTri ? tr(c.p.TongGiaTri) : "–") + "</td>"; }).join("") +
                    "<td class='q3-so'>" + tr(laDuToan() ? giaDk(tCp) : gtHdTong()) + "</td><td colspan='2'></td></tr>" : "") + "</tfoot></table></div>";
            } else h += "<div class='q3-rong'>Chưa chốt phiên bản nào. " + (g === "DT" ? "Lập dự toán ở «Kế hoạch chi tiết» rồi bấm «Chốt dự toán» — sau khi ký hợp đồng, so sánh dự toán với kế hoạch thật tại đây." : "Bấm «Chốt kế hoạch gốc» để có mốc so sánh.") + "</div>";
            // 4. danh sách phiên bản (bất biến, chỉ huỷ có lý do)
            var ds = pbDs().slice().reverse();
            if (ds.length) h += "<h4 class='q3-pb-tieude'>Các phiên bản đã chốt</h4><ul class='q3-pb-ds'>" + ds.map(function (p) {
                var chip = p.Loai === "DUTOAN" ? "Dự toán" : p.Loai === "GOC" ? "Gốc" : "Điều chỉnh";
                return "<li data-pb='" + E(p.Id) + "'><span class='q3-chip " + (p.Loai === "GOC" ? "ok" : p.Loai === "DIEUCHINH" ? "warn" : "") + "'>" + chip + "</span><b>" + E(p.Ten) + "</b>" +
                    "<span class='q3-mo'>" + ddmm(p.NgayTao) + " " + String(p.NgayTao || "").slice(11, 16) + " · " + E(p.NguoiTao || "") + "</span>" +
                    "<span>Chi phí <b>" + tr(p.TongChiPhi || 0) + "</b> trđ" + (p.TongGiaTri && ctx.xemHD ? " · " + (p.Loai === "DUTOAN" ? "giá dự kiến" : "giá trị HĐ") + " <b>" + tr(p.TongGiaTri) + "</b>" : "") + (p.BienLN != null && p.Loai === "DUTOAN" ? " · LN " + fs(+p.BienLN) + "%" : "") + "</span>" +
                    (p.GhiChu ? "<small>" + E(p.GhiChu) + "</small>" : "") +
                    (ro ? "" : "<button type='button' class='btn btn-light q3-nut q3-nut-nho' data-k='pb-huy' title='Huỷ phiên bản (cần lý do, không xoá hẳn)'><i class='far fa-ban'></i> Huỷ</button>") + "</li>";
            }).join("") + "</ul>";
            return h + "</section>";
        }
        function veThe() {   // 12/12 khuya: trình bày theo ảnh mẫu chủ dự án (vòng biểu tượng màu + số lớn)
            var t = tongHop(), n = soNgay(t.tu, t.den);
            var o = function (ic, mau, nhan, gt, phu, tit) { return "<div class='q3-m-" + mau + "'" + (tit ? " title='" + E(tit) + "'" : "") + "><i class='far fa-" + ic + "' aria-hidden='true'></i><span>" + nhan + "</span><b>" + gt + "</b>" + (phu || "") + "</div>"; };
            return "<div class='q3-the'>" +
                o("bullseye-arrow", "chinh", "Tiến độ kế hoạch", fs(t.td, 0) + "%", "<i class='q3-thanh'><i style='width:" + Math.min(100, t.td) + "%'></i></i>") +
                o("layer-group", "xanh", "Tổng chi phí kế hoạch", tr(st.coNl && ctx.tongNl && ctx.tongNl() ? ctx.tongNl() : t.cp) + " <small>trđ" + (st.coNl && ctx.tongNl && ctx.tongNl() > t.cp ? " · gắn việc " + tr(t.cp) : "") + "</small>") +
                o("users", "tim", "Nhân sự dự kiến", fs(t.ns, 0) + " <small>người</small>", "", "Lúc đông nhất (công việc chồng thời gian cộng dồn)") +
                o("print", "cam", "Thiết bị, máy móc", fs(t.mm, 0) + " <small>máy</small>") +
                o("calendar-alt", "chinh", "Thời gian thực hiện", n ? n + " <small>ngày</small>" : "—", t.tu ? "<small>" + ddmm(t.tu) + " – " + ddmm(t.den) + "</small>" : "") + theGiaiDoan() + "</div>";
        }
        // Bảng giá theo mã hạng mục chính: thứ tự, tên, giá trị trước thuế — từ st.bg (hdgt-doc), tự nạp một lần
        function bgTheoMa() {
            var kq = { thuTu: [], gt: {}, ten: {}, vat: 0, tyLe: {}, dong: {}, cv: {} };
            if (!ctx.xemHD || !ctx.id()) return kq;
            if (!st.loaiDm && !st.dmDangNap) { st.dmDangNap = 1; goi("dinhmuc-mau", {}).done(function (d) { st.loaiDm = (d && d.Loai) || []; if (!st.con || st.con === "ct") ve(); }).always(function () { st.dmDangNap = 0; }); }   // tên + mã loại hạng mục chính để ghép đúng nhóm
            if (!st.bg) { if (!st.bgDangNap) { st.bgDangNap = 1; goi("hdgt-doc", { DuAnId: ctx.id() }).done(function (r) { st.bg = r || {}; if (!st.con || st.con === "ct") ve(); }).always(function () { st.bgDangNap = 0; }); } return kq; }
            var gom = !!(st.bg.DieuKhoan && st.bg.DieuKhoan.DonGiaGomVAT);
            (st.bg.HangMuc || []).forEach(function (x) { if (x.LaConLai) return; var m = bgMa(x) || "KHAC"; if (kq.thuTu.indexOf(m) < 0) { kq.thuTu.push(m); kq.ten[m] = tenMa(m); }
                var v = so(x.VAT) || 0, tt = (so(x.SoLuong) || 0) * (so(x.DonGia) || 0); if (gom) tt = tt / (1 + v / 100); kq.gt[m] = (kq.gt[m] || 0) + tt;
                kq.vat += tt * v / 100; if (tt) kq.tyLe[v] = 1;
                // 14/12 từng công việc con của Bảng giá: giá trị trước thuế + khối lượng — dòng kế hoạch nối qua HangMucHdId, chưa nối thì theo công việc danh mục cùng hạng mục
                var o = { gt: tt, kl: so(x.SoLuong) || 0, dvt: $.trim(x.DVT || "") }; kq.dong[x.Id] = o;
                if (x.CongViecId) { var kc = m + "|" + String(x.CongViecId).toUpperCase(), c0 = kq.cv[kc]; kq.cv[kc] = c0 ? { gt: c0.gt + o.gt, kl: c0.dvt === o.dvt ? c0.kl + o.kl : null, dvt: c0.dvt } : $.extend({}, o); } });
            return kq;
        }
        /* 16/12 một nguồn thứ tự + số hạng mục chính cho bảng, Gantt in, họp tuần, Excel, so phiên bản: theo Bảng giá hợp đồng
           (hạng mục có trong Bảng giá mà chưa dự trù vẫn giữ số), hạng mục ngoài Bảng giá xếp cuối. Trả về dòng hạng mục hoặc { chua: mã }. */
        function mucKh(bg) {
            var tt = (bg || bgTheoMa()).thuTu, ma = function (c) { return c.MaDichVu || maCua(c); }, ds = cha(), co = {}, muc = [];
            ds.forEach(function (c) { co[ma(c)] = 1; });
            tt.forEach(function (m) { if (!co[m]) muc.push({ chua: m }); ds.forEach(function (c) { if (ma(c) === m) muc.push(c); }); });
            return muc.concat(ds.filter(function (c) { return tt.indexOf(ma(c)) < 0; }));
        }
        function dongTheoMuc() {   // { ds: mọi dòng theo đúng thứ tự trên bảng, so: Id → [số hạng mục, số công việc con] }
            var kq = { ds: [], so: {} };
            mucKh().forEach(function (c, i) { if (c.chua) return; kq.ds.push(c); kq.so[HOA(c.Id)] = [i + 1]; cuaCha(c.Id).forEach(function (x, j) { kq.ds.push(x); kq.so[HOA(x.Id)] = [i + 1, j + 1]; }); });
            return kq;
        }
        function oGtHd(gt, cp) {   // ô Giá trị HĐ + % chi phí kế hoạch / giá trị (đỏ khi vượt 100%)
            if (laDuToan()) return oGiaDk(cp);
            if (!(gt > 0)) return "<td class='q3-so q3-gthd'><small class='q3-mo'>" + (ctx.xemHD ? "–" : "") + "</small></td>";
            var pt = cp / gt * 100;
            return "<td class='q3-so q3-gthd'><b>" + tr(gt) + "</b><small class='" + (pt > 100 ? "q3-loi" : "q3-mo") + "'>CP " + fs(Math.round(pt * 10) / 10) + "%</small></td>";
        }
        // ô Giá trị HĐ của dòng công việc: giá trị + khối lượng hợp đồng của chính công việc đó (đỏ khi khối lượng kế hoạch khác hợp đồng)
        function bgCuaCv(x) {
            var b = st.bgCv; if (!b) return null;
            if (x.HangMucHdId && b.dong[x.HangMucHdId]) return b.dong[x.HangMucHdId];
            if (!x.CongViecId) return null;
            var c = st.dong.filter(function (y) { return y.Id === x.ChaId; })[0];
            return b.cv[(c ? maCua(c) || "KHAC" : "KHAC") + "|" + String(x.CongViecId).toUpperCase()] || null;
        }
        // 15/12: dòng công việc có khối lượng kế hoạch khác khối lượng hợp đồng → trả dòng Bảng giá, không lệch → null
        function lechKlHd(x) { var o = bgCuaCv(x), kl = so(x.KhoiLuong); return o && o.gt > 0 && o.kl != null && kl != null && Math.abs(kl - o.kl) > 0.005 ? o : null; }
        function dsLechKl() { var c = {}; cha().forEach(function (y) { c[y.Id] = 1; }); return st.dong.filter(function (x) { return !c[x.Id] && lechKlHd(x); }); }
        function oGtCv(x) {
            if (laDuToan()) return oGiaDk(so(x.ChiPhi) || 0);
            var o = bgCuaCv(x); if ((!o || !(o.gt > 0)) && !khoa() && ctx.coKh && st.bg) {
                // 15/12: dòng chưa nối Bảng giá → chọn ngay dòng Bảng giá tại ô (dòng cùng hạng mục chính lên trước), lưu vào HangMucHdId như tab «Đối chiếu hợp đồng»
                var c = st.dong.filter(function (y) { return y.Id === x.ChaId; })[0], mC = c ? maCua(c) || "KHAC" : null, gom = !!(st.bg.DieuKhoan && st.bg.DieuKhoan.DonGiaGomVAT);
                var ds = (st.bg.HangMuc || []).filter(function (r) { return !r.LaConLai && (so(r.SoLuong) || 0) * (so(r.DonGia) || 0) > 0; });
                var cung = ds.filter(function (r) { return (bgMa(r) || "KHAC") === mC; }), khac = ds.filter(function (r) { return cung.indexOf(r) < 0; });
                var op = function (r) { var tt = (so(r.SoLuong) || 0) * (so(r.DonGia) || 0); if (gom) tt = tt / (1 + (so(r.VAT) || 0) / 100);
                    return "<option value='" + E(r.Id) + "'>" + E(r.NoiDung || "(không tên)") + " · " + fs(so(r.SoLuong) || 0) + (r.DVT ? " " + E(r.DVT) : "") + " · " + tr(tt) + " trđ</option>"; };
                if (ds.length) return "<td class='q3-so q3-gthd'><select class='q3-o q3-gan-bg' data-k='dc-gan' aria-label='Nối với dòng Bảng giá hợp đồng' title='Chưa nối với dòng Bảng giá — chọn dòng hợp đồng tương ứng để có giá trị, % chi phí và khối lượng hợp đồng'><option value=''>Nối dòng HĐ…</option>" +
                    (cung.length && khac.length ? "<optgroup label='Cùng hạng mục'>" + cung.map(op).join("") + "</optgroup><optgroup label='Hạng mục khác'>" + khac.map(op).join("") + "</optgroup>" : ds.map(op).join("")) + "</select></td>";
            }
            if (!o || !(o.gt > 0)) return "<td class='q3-so q3-gthd'><small class='q3-mo' title='Chưa nối được với dòng Bảng giá — gắn công việc danh mục cho dòng Bảng giá («Gắn việc» ở tab 02) hoặc tạo dòng bằng «Lấy từ Bảng giá»'>" + (ctx.xemHD && st.bgCv ? "–" : "") + "</small></td>";
            var cp = so(x.ChiPhi) || 0, pt = cp / o.gt * 100, kl = so(x.KhoiLuong), lech = o.kl != null && kl != null && Math.abs(kl - o.kl) > 0.005;
            return "<td class='q3-so q3-gthd q3-gthd-cv'>" + tr(o.gt) + "<small class='" + (pt > 100 ? "q3-loi" : "q3-mo") + "'>CP " + fs(Math.round(pt * 10) / 10) + "%</small>" +
                (o.kl == null ? "" : lech && !khoa() && ctx.coKh
                    // 14/12 khuya: khối lượng lệch hợp đồng → bấm để lấy đúng khối lượng hợp đồng (hoàn tác được)
                    ? "<button type='button' class='q3-klhd q3-loi q3-klhd-nut' data-k='lay-klhd' title='Khối lượng kế hoạch khác hợp đồng — bấm để lấy " + fs(o.kl) + (o.dvt ? " " + E(o.dvt) : "") + " theo hợp đồng'>KL HĐ " + fs(o.kl) + (o.dvt ? " " + E(o.dvt) : "") + " ⚠</button>"
                    : "<small class='q3-klhd" + (lech ? " q3-loi" : "") + "' title='" + (lech ? "Khối lượng kế hoạch khác hợp đồng" : "Khớp khối lượng hợp đồng") + "'>KL HĐ " + fs(o.kl) + (o.dvt ? " " + E(o.dvt) : "") + (lech ? " ⚠" : "") + "</small>") + "</td>";
        }
        function veLuoi() {
            var ro = khoa() || !ctx.coKh;
            var h = "<div class='q3-cc'><span class='q3-tim'><i class='far fa-search'></i><input class='q3-o' data-k='tim' placeholder='Tìm hạng mục / công việc' value='" + E(st.tim) + "'></span>" +
                "<select class='q3-o q3-loc' data-k='hmloc' aria-label='Lọc theo hạng mục'><option value=''>Hạng mục: Tất cả</option>" + cha().map(function (c) { return "<option value='" + E(c.Id) + "'" + (st.hmLoc === c.Id ? " selected" : "") + ">" + E(c.TenGoi || "(chưa đặt tên)") + "</option>"; }).join("") + "</select>" +
                "<select class='q3-o q3-loc' data-k='loc' aria-label='Lọc theo trạng thái'><option value=''>Trạng thái: Tất cả</option><option value='canh'" + (st.loc === "canh" ? " selected" : "") + ">Có cảnh báo</option><option value='cham'" + (st.loc === "cham" ? " selected" : "") + ">Chậm tiến độ</option><option value='chuagan'" + (st.loc === "chuagan" ? " selected" : "") + ">Chưa gắn công việc</option><option value='lechhd'" + (st.loc === "lechhd" ? " selected" : "") + ">Lệch khối lượng HĐ</option><option value='cuatoi'" + (st.loc === "cuatoi" ? " selected" : "") + ">Việc tôi phụ trách</option><option value='chuagiao'" + (st.loc === "chuagiao" ? " selected" : "") + ">Chưa giao người phụ trách</option></select>" +
                "<div class='q3-nhomnut'>" + (ro ? "" :
                "<button type='button' class='btn btn-light q3-nut q3-nut-ic' data-k='hoantac' title='Hoàn tác (Ctrl+Z)' aria-label='Hoàn tác'" + (st.ls && st.ls.length ? "" : " disabled") + "><i class='far fa-undo'></i></button>" +
                "<button type='button' class='btn btn-light q3-nut q3-nut-ic' data-k='lamlai' title='Làm lại (Ctrl+Y)' aria-label='Làm lại'" + (st.lsLai && st.lsLai.length ? "" : " disabled") + "><i class='far fa-redo'></i></button>" +
                (ctx.luuRieng ? "<button type='button' class='btn btn-light q3-nut q3-chinh q3-luu-rieng' data-k='luu-rieng' title='Lưu kế hoạch thực hiện (Ctrl+S) — cùng dữ liệu tab «Kế hoạch thực hiện» của Cập nhật dự án; dòng «[KHTT]» của Kế hoạch chi phí tự cập nhật'" + (st.ban ? "" : " disabled") + "><i class='far fa-save'></i><span class='q3-nhan'>Lưu</span></button>" : "") +
                (ctx.xemHD && ctx.id() ? "<button type='button' class='btn btn-light q3-nut' data-k='dc-tao' title='Tạo sẵn dòng dự trù theo từng công việc con của Bảng giá hợp đồng (bỏ qua dòng đã có)' aria-label='Lấy từ Bảng giá'><i class='far fa-magic'></i><span class='q3-nhan'>Lấy từ Bảng giá</span></button>" : "")) +
                "<div class='q3-tienich'><button type='button' class='btn btn-light q3-nut' data-k='tienich' aria-haspopup='true' title='Tiện ích: nhập / xuất Excel, thêm hạng mục, lịch sử…' aria-label='Tiện ích'><i class='far fa-ellipsis-h'></i><span class='q3-nhan'>Tiện ích</span></button><div class='q3-menu' hidden>" +
                (ro ? "" : "<button type='button' data-k='them-hm'><i class='far fa-folder-plus'></i>Thêm hạng mục</button><button type='button' data-k='tu-hd'><i class='far fa-file-contract'></i>Tạo hạng mục từ hợp đồng</button><button type='button' data-k='mau-da'><i class='far fa-copy'></i>Chép kế hoạch từ dự án khác</button>" +
                "<button type='button' data-k='tiendo'><i class='far fa-tasks'></i>Cập nhật % tiến độ</button>" + "<button type='button' data-k='moc'><i class='far fa-flag'></i>Mốc quan trọng (nghiệm thu, bàn giao…)</button>" + "<button type='button' data-k='lich'><i class='far fa-calendar-week'></i>Lịch làm việc: " + LICH_TEN[lich().loai] + (coLich() && lich().le ? ", bỏ ngày lễ" : "") + "</button><button type='button' data-k='doi-lich' title='Dời cả kế hoạch / một hạng mục / các việc chưa bắt đầu đi N ngày hoặc sang ngày bắt đầu mới — giữ số ngày làm việc, việc phụ thuộc tự dời'><i class='far fa-calendar-alt'></i>Dời lịch hàng loạt</button><button type='button' data-k='tinh-ngay'><i class='far fa-calculator'></i>Tính ngày kết thúc theo năng suất</button><button type='button' data-k='excel'><i class='far fa-file-excel'></i>Nhập kế hoạch từ tệp Excel</button><button type='button' data-k='mau'><i class='far fa-download'></i>Tải tệp mẫu Excel</button>") +
                "<button type='button' data-k='xuat'><i class='far fa-file-export'></i>Xuất Excel</button><button type='button' data-k='word'><i class='far fa-file-word'></i>Xuất văn bản kế hoạch triển khai</button><button type='button' data-k='in-gantt' title='Bảng tiến độ + biểu đồ Gantt khổ A3 / A4 ngang, có ô ký — không có số tiền nên gửi được cho chủ đầu tư'><i class='far fa-print'></i>In biểu đồ tiến độ (A3 / A4, PDF)</button><button type='button' data-k='hop-tuan' title='Việc quá hạn, đang làm, sắp bắt đầu trong 1 / 2 / 4 tuần tới theo người phụ trách, có cột ghi kết quả và cam kết — không có số tiền'><i class='far fa-users-class'></i>In bảng họp tuần</button><button type='button' data-k='baocao' title='Một trang đèn xanh / vàng / đỏ: tiến độ, chi phí (EVM), rủi ro, việc quá hạn, trễ mốc, việc 2 tuần tới — in hoặc lưu PDF'><i class='far fa-clipboard-list-check'></i>Báo cáo tình trạng dự án (in / PDF)</button><button type='button' data-k='msp' title='Tệp .xml chuẩn mở — mở bằng ProjectLibre hoặc GanttProject (miễn phí, mã nguồn mở); MS Project cũng đọc được nếu đã có'><i class='far fa-project-diagram'></i>Xuất tệp tiến độ (.xml — mở bằng ProjectLibre miễn phí)</button><button type='button' data-k='ics' title='Tệp .ics chuẩn mở — nhập vào Google Lịch, Outlook, lịch điện thoại: công việc (cả ngày, từ ngày → đến ngày) + mốc quan trọng'><i class='far fa-calendar-plus'></i>Xuất lịch (Google / Outlook)</button>" +
                "<button type='button' data-k='pb'><i class='far fa-code-branch'></i>Phiên bản kế hoạch (dự toán · gốc · điều chỉnh)</button><button type='button' data-k='ls'><i class='far fa-history'></i>Lịch sử &amp; phục hồi</button><button type='button' data-k='ls-chi'><i class='far fa-receipt'></i>Lịch sử ghi nhận chi phí</button></div></div></div></div>";
            h += veLichKhung() + veTdKhung() + veNphKhung();
            h += "<div class='q3-cuon q3-cuon-cay'><table class='q3-bang q3-cay q3-excel'><thead>" +
                // 14/12 chủ dự án «thiết kế lại giống excel»: hàng chữ cột A, B, C… như bảng tính
                "<tr class='q3-xl-cot' aria-hidden='true'><th></th>" + "ABCDEFGHIJ".split("").map(function (c) { return "<th>" + c + "</th>"; }).join("") + "<th></th></tr>" +
                "<tr><th class='q3-stt'>STT</th><th class='q3-ten'>Hạng mục / Công việc</th><th class='q3-so q3-kl'>Khối lượng</th>" +
                "<th class='q3-so q3-hep' title='Đơn vị / ngày / người'>Năng suất<br><small>ĐV/ngày</small></th><th class='q3-so q3-hep'>Nhân sự</th><th class='q3-so q3-hep'>Máy móc</th><th class='q3-tg'>Thời gian thực hiện<br><small>Từ ngày – Đến ngày</small></th>" +
                "<th class='q3-so'>Chi phí KH<br><small>(trđ)</small></th>" + (laDuToan() ? "<th class='q3-so q3-gthd' title='Chưa có hợp đồng: giá dự kiến chào = chi phí kế hoạch ÷ (1 − % lợi nhuận mong muốn)'>Giá dự kiến<br><small>(trđ · lợi nhuận)</small></th>" : "<th class='q3-so q3-gthd' title='Giá trị theo Bảng giá hợp đồng (trước thuế) và % chi phí kế hoạch so với giá trị'>Giá trị HĐ<br><small>(trđ · % chi phí)</small></th>") + "<th class='q3-so q3-chi-cot' title='Chi phí thực tế đã ghi nhận (bảng «Ghi nhận chi phí»), bấm số để xem / ghi khoản chi'>Thực tế<br><small>(trđ)</small></th><th class='q3-td'>Tiến độ</th><th class='q3-tt'></th></tr></thead><tbody>";
            var canh = {}; if (st.loc === "canh") canhBaoDs().forEach(function (c) { canh[c[1]] = 1; });
            var tim = (w.sbBoDau ? sbBoDau(st.tim) : st.tim).toLowerCase(), i = 0, hn = iso(new Date());
            // 14/12 chủ dự án «Tab Kế hoạch là dự trù dự kiến các nội dung hạng mục để lên kế hoạch triển khai hợp đồng» · «Bám theo Bảng giá hợp đồng để dự trù chi tiết» · «Trình bày theo kiểu Bảng giá Hợp đồng»:
            // Khối lượng chính → Hạng mục chính I, II (thứ tự + tên theo Bảng giá) → Công việc 1, 2; cột Giá trị HĐ + % chi phí
            var bg = bgTheoMa(), thuTu = bg.thuTu, gtMa = bg.gt; st.bgCv = bg;
            var tCp = tongHop().cp, tGt = 0; thuTu.forEach(function (m) { tGt += gtMa[m] || 0; });
            h += "<tr class='q2-hd q2-hd-chinh q3-klc'><td class='q3-stt'></td><td class='q3-ten' colspan='6'><div class='q2-hd-o'><i class='far fa-file-contract q2-hd-ic' aria-hidden='true'></i><b>Khối lượng chính — " + E(ctx.ten() || "") + "</b>" +
                (thuTu.length ? " <small>" + thuTu.length + " hạng mục chính theo Bảng giá</small>" : "") + oDuToanKlc(ro) +
                (function () { var n = dsLechKl().length; return n && !ro ? " <button type='button' class='btn btn-light q3-nut q3-nut-nho q3-klhd-tatca' data-k='lay-klhd-tatca' title='Lấy khối lượng theo Bảng giá hợp đồng cho mọi dòng đang lệch (Ctrl+Z để hoàn tác)'><i class='far fa-equals'></i> Lấy KL HĐ cho " + n + " dòng lệch</button>" : n ? " <small class='q3-loi'>" + n + " dòng lệch KL HĐ</small>" : ""; })() + "</div></td><td class='q3-so'><b>" + tr(tCp) + "</b></td>" + oGtHd(tGt, tCp) + "<td colspan='3'></td></tr>";
            // thứ tự đúng Bảng giá: mỗi mã hạng mục chính → hạng mục đã dự trù (hoặc dòng «chưa dự trù»); hạng mục ngoài Bảng giá xếp cuối
            mucKh(bg).forEach(function (c) {
                if (c.chua) { var m = c.chua; i++; if (st.hmLoc || tim || st.loc) return;   // hạng mục chính có trong Bảng giá nhưng chưa dự trù
                    h += "<tr class='q3-hm q2-hmc q3-hm-chua'><td class='q3-stt'>" + (LA[i - 1] || i) + "</td><td class='q3-ten' colspan='6'><div class='q2-hmc-o'><i class='far fa-layer-group' aria-hidden='true'></i><b>" + E(bg.ten[m] || m) + "</b> <small class='q3-mo'>chưa dự trù</small>" +
                        (ro ? "" : " <button type='button' class='btn btn-light q3-nut q3-nut-nho' data-k='dc-tao'><i class='far fa-magic'></i> Lấy từ Bảng giá</button>") + "</div></td><td class='q3-so'>–</td>" + oGtHd(gtMa[m] || 0, 0) + "<td colspan='3'></td></tr>" +
                        // gõ công việc ngay dưới hạng mục chưa dự trù → tự tạo hạng mục đúng tên Bảng giá
                        (ro ? "" : "<tr class='q3-themdong' data-ma='" + E(m) + "'><td class='q3-stt'><i class='far fa-plus' aria-hidden='true'></i></td><td class='q3-ten'><div class='q3-ten-o'>" +
                        "<input class='q3-themcv' autocomplete='off' placeholder='Gõ để thêm công việc (từ danh mục)…' aria-label='Thêm công việc vào " + E(bg.ten[m] || m) + "'></div></td><td colspan='10'></td></tr>"); return; }
                i++; var mC = c.MaDichVu || maCua(c);
                if (st.hmLoc && c.Id !== st.hmLoc) return; var con = cuaCha(c.Id), g = gop(c), j = 0;
                var hienCon = con.filter(function (x) {
                    if (tim && (w.sbBoDau ? sbBoDau(x.TenGoi || "") : x.TenGoi || "").toLowerCase().indexOf(tim) < 0) return false;
                    if (st.loc === "cham") return x.DenNgay && x.DenNgay < hn && (tienDo(x) || 0) < 100;
                    if (st.loc === "chuagan") return !x.CongViecId;
                    if (st.loc === "cuatoi") return nphToi(x);
                    if (st.loc === "chuagiao") return !nphCua(x) && (tienDo(x) || 0) < 100;
                    if (st.loc === "lechhd") return !!lechKlHd(x);
                    if (st.loc === "canh") return Object.keys(canh).some(function (k) { return k.indexOf("«" + x.TenGoi + "»") === 0; });
                    return true;
                });
                var khopCha = !tim || (w.sbBoDau ? sbBoDau(c.TenGoi || "") : c.TenGoi || "").toLowerCase().indexOf(tim) >= 0;
                if (!hienCon.length && !(khopCha && !st.loc)) return;
                h += dongHtml(c, LA[i - 1] || String(i), true, con.length > 0, g, ro, gtMa[mC]);
                if (!st.thu[c.Id] || tim || st.loc) hienCon.forEach(function (x) { h += dongHtml(x, String(++j), false, false, x, ro); });
                // 14/12 chủ dự án «Cho phép thêm công việc trực tiếp trong sheet»: dòng trống cuối hạng mục — gõ để tìm trong danh mục Công việc, Enter thêm (không gõ tên tự do)
                if (!ro && !st.thu[c.Id] && !tim && !st.loc) h += "<tr class='q3-themdong' data-cha='" + E(c.Id) + "'><td class='q3-stt'><i class='far fa-plus' aria-hidden='true'></i></td><td class='q3-ten'><div class='q3-ten-o'>" +
                    "<input class='q3-themcv' autocomplete='off' placeholder='Gõ để thêm công việc (từ danh mục)…' aria-label='Thêm công việc vào " + E(c.TenGoi || "hạng mục") + "'></div></td><td colspan='10'></td></tr>";
            });


            if (!st.dong.length && !thuTu.length) h += "<tr><td colspan='12' class='q3-rong'>Chưa có kế hoạch — bấm «Lấy từ Bảng giá», hoặc ⋯ Tiện ích › «Thêm hạng mục» / «Tạo hạng mục từ hợp đồng» / «Nhập kế hoạch từ tệp Excel»" + (ctx.coKh ? " — hoặc <button type='button' class='btn btn-light q3-nut' data-k='mau-da'><i class='far fa-copy'></i> Chép từ dự án khác</button>" : ".") + "</td></tr>";
            var t = tongHop();
            h += "</tbody><tfoot><tr class='q3-tongcong q2-tongbg'><td><i class='fas fa-check-circle'></i></td><td>" + (thuTu.length ? "Cộng trước thuế" : "Tổng cộng") + "</td><td class='q3-so'>–</td><td class='q3-so'>–</td><td class='q3-so'>" + fs(t.ns, 0) + "</td><td class='q3-so'>" + fs(t.mm, 0) + "</td><td class='q3-tg'>" + (t.tu ? ddmm(t.tu) + " – " + ddmm(t.den) : "–") +
                "</td><td class='q3-so'><b>" + tr(t.cp) + "</b></td>" + oGtHd(tGt, t.cp) + "<td class='q3-so'><b>" + (function (c) { return c.n ? tr(c.tt + c.cho) : "–"; })(chiTong()) + "</b>" + (function (c) { return c.cho ? "<small>chưa chi " + tr(c.cho) + "</small>" : ""; })(chiTong()) + "</td><td>" + fs(t.td) + "%</td><td></td></tr>" +
                // 14/12 chủ dự án «Trình bày thêm dòng VAT»: như Bảng giá — Cộng trước thuế → Thuế VAT → Tổng cộng sau thuế (giá trị hợp đồng)
                (thuTu.length ? (function () {
                    var ts = Object.keys(bg.tyLe), nhan = "Thuế VAT" + (ts.length === 1 ? " (" + fs(+ts[0]) + "%)" : ts.length > 1 ? " (nhiều mức)" : "");
                    var dong = function (cls, chu, gt) { return "<tr class='" + cls + "'><td></td><td colspan='6'>" + chu + "</td><td class='q3-so'></td><td class='q3-so q3-gthd'><b>" + tr(gt) + "</b></td><td colspan='3'></td></tr>"; };
                    return dong("q3-vatdong", nhan, bg.vat) + dong("q3-tongsau", "Tổng cộng sau thuế (giá trị hợp đồng)", tGt + bg.vat);
                })() : "") +
                "</tfoot></table></div>" + (ro ? "" : "<div class='q3-chon-thanh' role='toolbar' aria-label='Thao tác với các công việc đã chọn' hidden></div>");
            h += vePhatSinh(ro);
            return h;
        }
        function dongHtml(x, stt, laCha, coCon, g, ro, gtHdMa) {
            var dis = ro ? " disabled" : "", gom = laCha && coCon, p = tienDo(x);
            var cvTen = x.CongViecId ? (st.cv && st.cv[x.CongViecId]) || x.MaCongViec || "" : "";
            return "<tr data-id='" + E(x.Id) + "' class='" + (laCha ? "q3-hm q2-hmc" : "q3-cv q2-con") + "'><td class='q3-stt'>" + (gom ? "<button type='button' class='q3-mo-nut' data-k='thu' aria-expanded='" + !st.thu[x.Id] + "' title='" + (st.thu[x.Id] ? "Mở" : "Thu gọn") + " công việc con'><i class='fas fa-chevron-" + (st.thu[x.Id] ? "right" : "down") + "'></i></button>" : "") +
                (ro || (laCha && !coCon) ? stt : "<button type='button' class='q3-chon' data-k='chon' aria-pressed='false' title='" + (laCha ? "Chọn mọi công việc của hạng mục" : "Chọn dòng để sửa nhiều việc một lần (Shift + bấm = chọn cả dải)") + "'>" + stt + "</button>") + "</td>" +
                "<td class='q3-ten'><div class='q3-ten-o'>" + (laCha ? "<i class='far fa-layer-group q3-thumuc' aria-hidden='true'></i>" : "<i class='q3-nhanh' aria-hidden='true'></i>") +
                (laCha ? "<input class='q3-o' data-f='TenGoi' value='" + E(x.TenGoi) + "'" + dis + " placeholder='Tên hạng mục'>"
                    /* 14/12 chủ dự án: công việc CHỌN từ danh mục Công việc (CongViecController), không gõ tên */
                    : "<button type='button' class='q3-cvten" + (x.CongViecId ? "" : " q3-loi") + "' data-k='gan-cv'" + dis + " title='" + (x.CongViecId ? "Công việc danh mục — bấm để đổi" : "Chưa chọn công việc danh mục — bấm để chọn") + "'>" +
                      (x.CongViecId ? E(cvTen || x.TenGoi || "") : "<i class='far fa-exclamation-triangle'></i> " + (x.TenGoi ? E(x.TenGoi) + " — chọn công việc danh mục" : "Chọn công việc danh mục")) + "</button>") +
                (laCha ? nhanHd(x) : "") +
                "</div>" + nphChip(x, laCha) + "</td>" +
                "<td class='q3-kl'><div class='q3-kl-o'><input class='q3-o q3-so' data-f='KhoiLuong' inputmode='decimal' value='" + fs(so(x.KhoiLuong)) + "'" + dis + " aria-label='Khối lượng'><input class='q3-o q3-dvt' data-f='DVT' value='" + E(x.DVT) + "'" + dis + " placeholder='ĐVT' aria-label='Đơn vị tính'></div></td>" +
                (gom ? "<td></td>" : "<td><input class='q3-o q3-so' data-f='NangSuat' inputmode='decimal' value='" + fs(so(x.NangSuat)) + "'" + dis + "></td>") +
                (gom ? "<td class='q3-so'>" + fs(g.NhanSu, 0) + "</td><td class='q3-so'>" + fs(g.MayMoc, 0) + "</td><td class='q3-tg'>" + (g.TuNgay || g.DenNgay ? ddmm(g.TuNgay) + " – " + ddmm(g.DenNgay) : "") + "</td><td class='q3-so'><b>" + tr(g.ChiPhi) + "</b></td>"
                    : "<td><input class='q3-o q3-so' data-f='NhanSu' inputmode='numeric' value='" + fs(so(x.NhanSu), 0) + "'" + dis + "></td>" +
                      "<td><input class='q3-o q3-so' data-f='MayMoc' inputmode='numeric' value='" + fs(so(x.MayMoc), 0) + "'" + dis + "></td>" +
                      "<td class='q3-tg'>" + (st.suaNgay === x.Id && !ro
                          ? "<div class='q3-tg-o'><input type='date' data-no-vi class='q3-o q3-ngay' data-f='TuNgay' value='" + E(x.TuNgay || "") + "' aria-label='Từ ngày'><span>–</span><input type='date' data-no-vi class='q3-o q3-ngay' data-f='DenNgay' value='" + E(x.DenNgay || "") + "' aria-label='Đến ngày'><button type='button' class='q3-ic' data-k='ngay-xong' title='Xong' aria-label='Xong'><i class='far fa-check'></i></button></div>"
                          : "<button type='button' class='q3-tg-chu' data-k='sua-ngay'" + dis + " title='Bấm để sửa ngày'>" + (x.TuNgay || x.DenNgay ? ddmm(x.TuNgay) + " – " + ddmm(x.DenNgay) : "<span class='q3-mo'>Chọn ngày</span>") + "</button>") + "</td>" +
                      "<td><input class='q3-o q3-so' data-f='ChiPhiTr' inputmode='decimal' value='" + tr(so(x.ChiPhi)) + "'" + dis + "></td>") +
                (laCha ? oGtHd(gtHdMa || 0, gom ? g.ChiPhi : so(x.ChiPhi)) : oGtCv(x)) +
                oChi(x, gom) +
                "<td class='q3-td'" + (!gom && !laCha && !tdSl(x) ? " data-k='td-mo' title='" + (tdTay(x) ? "Khai " + ddmm(String(tdTay(x).Ngay).slice(0, 10)) + " bởi " + E(tdTay(x).Nguoi || "") + " — bấm để cập nhật % tiến độ" : "Bấm để khai % tiến độ") + "'" : "") + ">" + (p == null ? "<small class='q3-mo'>—</small>" : "<i class='q3-thanh" + (p >= 100 ? " ok" : "") + "'><i style='width:" + Math.min(100, p) + "%'></i></i><small>" + fs(p, 0) + "%" + (!laCha && tdTay(x) && !tdSl(x) ? " ✎" : "") + "</small>") + "</td>" +
                "<td class='q3-tt'>" + (ro ? "" : (laCha ? "<button type='button' class='q3-ic' data-k='them-con' title='Thêm công việc vào hạng mục'><i class='far fa-plus'></i></button>" : "") +
                "<button type='button' class='q3-ic' data-k='len' title='Lên'><i class='far fa-arrow-up'></i></button><button type='button' class='q3-ic' data-k='xoa' title='Xoá'><i class='far fa-trash-alt'></i></button>") + "</td></tr>" +
                (st.moChi === x.Id && !gom ? "<tr class='q3-chi-mo' data-chi='" + E(x.Id) + "'><td></td><td colspan='11'>" + chiKhung(x.DongKeHoachId || null, x, ro) + "</td></tr>" : "");
        }
        /* ===== 14/12 chủ dự án: GHI NHẬN CHI PHÍ ngay trong tab Kế hoạch — ghi thẳng bảng «Ghi nhận chi phí» (khth-chi-luu), không qua duyệt.
           Mỗi dòng công việc: ô «Thực tế» (đã chi + chưa chi) → bấm mở các khoản chi ngay dưới dòng; khoản ngoài kế hoạch ở khối «Chi phí phát sinh».
           Khoản tự sinh từ chấm công sản lượng chỉ xem (chấm công tự ghi theo công việc gắn ở dòng). ===== */
        function dongIds() { var m = {}; st.dong.forEach(function (x) { if (x.DongKeHoachId) m[String(x.DongKeHoachId).toUpperCase()] = 1; }); return m; }
        function kcCua(dongId) {
            var m = dongIds();
            return (st.kc || []).filter(function (k) {
                var d = k.DongKeHoachId ? String(k.DongKeHoachId).toUpperCase() : null;
                return dongId ? d === String(dongId).toUpperCase() : !d || !m[d];
            });
        }
        function tienKc(ds) { var t = { tt: 0, cho: 0, n: 0 }; ds.forEach(function (k) { if (k._xoa) return; var v = so(k.ThanhTienThucTe) || 0; if (k.TrangThaiId === 0) t.cho += v; else t.tt += v; t.n++; }); return t; }
        function chiDong(x) { var c = cuaCha(x.Id); if (c.length) { var t = { tt: 0, cho: 0, n: 0 }; c.forEach(function (y) { var a = chiDong(y); t.tt += a.tt; t.cho += a.cho; t.n += a.n; }); return t; } return x.DongKeHoachId ? tienKc(kcCua(x.DongKeHoachId)) : { tt: 0, cho: 0, n: 0 }; }
        function chiTong() { return tienKc(st.kc || []); }
        function oChi(x, gom) {
            var t = chiDong(x), kh = gom ? gop(x).ChiPhi : so(x.ChiPhi), vuot = kh > 0 && t.tt + t.cho > kh;
            var chu = t.n ? tr(t.tt + t.cho) : "–", ghi = t.cho ? "<small>chưa chi " + tr(t.cho) + "</small>" : "";
            if (gom) return "<td class='q3-so" + (vuot ? " q3-loi" : "") + "'><b>" + chu + "</b>" + ghi + "</td>";
            return "<td class='q3-so'><button type='button' class='q3-chi-so" + (vuot ? " q3-loi" : "") + (st.moChi === x.Id ? " on" : "") + "' data-k='chi' aria-expanded='" + (st.moChi === x.Id) + "' title='" +
                (t.n ? t.n + " khoản chi" + (vuot ? " — VƯỢT kế hoạch" : "") + " · bấm để xem / ghi nhận" : "Chưa có chi phí thực tế — bấm để ghi nhận") + "'>" + chu + "</button>" + ghi + "</td>";
        }
        function chiKhung(dongId, x, ro) {
            var ds = kcCua(dongId), coSua = ds.some(function (k) { return k._sua || k._moi || k._xoa; });
            var h = "<div class='q3-chi' data-dong='" + E(dongId || "") + "'><div class='q3-chi-dau'><b><i class='far fa-receipt'></i> " + (x ? "Chi phí thực tế — " + E(x.TenGoi || "") : "Các khoản chi") + "</b>" +
                "<span class='q3-chi-ghi'>Ghi thẳng vào «Ghi nhận chi phí» · không qua duyệt</span></div>";
            if (x && !dongId) return h + "<p class='q3-ghi'><i class='far fa-info-circle'></i> Công việc chưa lưu — bấm «Lưu» kế hoạch trước rồi ghi nhận chi phí.</p></div>";
            h += "<div class='q3-cuon'><table class='q3-bang q3-chi-bang'><thead><tr><th>Ngày chi</th><th>Nội dung chi</th><th class='q3-so'>Khối lượng</th><th class='q3-so'>Đơn giá (đ)</th><th class='q3-so'>Thành tiền (đ)</th><th>Tình trạng</th><th class='q3-tt'></th></tr></thead><tbody>";
            ds.forEach(function (k) {
                if (k._xoa) return;
                var khoa = ro || k.LaChamCong, dis = khoa ? " disabled" : "";
                h += "<tr data-kc='" + E(k.Id) + "'" + (k.LaChamCong ? " class='q3-chi-cc'" : "") + "><td><input type='date' class='q3-o' data-c='NgayChi' value='" + E(k.NgayChi || "") + "'" + dis + " aria-label='Ngày chi'></td>" +
                    "<td><input class='q3-o' data-c='NoiDungChi' value='" + E(k.NoiDungChi || "") + "'" + dis + " placeholder='Nội dung chi'>" + (k.LaChamCong ? "<span class='q3-chip mute' title='Tự sinh từ chấm công sản lượng — sửa ở Chấm công sản lượng'><i class='far fa-user-clock'></i>Chấm công</span>" : "") + (k.CoTep ? "<span class='q3-chip mute'><i class='far fa-paperclip'></i>Có tệp</span>" : "") +
                    (!x && k.DongKeHoachId && k.DongKeHoachId !== RONG ? "<span class='q3-chip mute' title='Khoản ghi theo dòng kế hoạch kinh phí lập ở màn Lập kế hoạch kinh phí (không phải công việc của tab này)'><i class='far fa-list-alt'></i>KH kinh phí: " + E(k.TenNhomViec || "dòng khác") + "</span>" : "") + "</td>" +
                    "<td><input class='q3-o q3-so' data-c='KhoiLuongDat' inputmode='decimal' value='" + fs(so(k.KhoiLuongDat)) + "'" + dis + " aria-label='Khối lượng'></td>" +
                    "<td><input class='q3-o q3-so' data-c='DonGiaChi' inputmode='decimal' value='" + fs(so(k.DonGiaChi), 0) + "'" + dis + " aria-label='Đơn giá'></td>" +
                    "<td><input class='q3-o q3-so' data-c='ThanhTienThucTe' inputmode='decimal' value='" + fs(so(k.ThanhTienThucTe), 0) + "'" + dis + " aria-label='Thành tiền'></td>" +
                    "<td><select class='q3-o' data-c='TrangThaiId'" + dis + " aria-label='Tình trạng'><option value='1'" + (k.TrangThaiId !== 0 ? " selected" : "") + ">Đã chi</option><option value='0'" + (k.TrangThaiId === 0 ? " selected" : "") + ">Chưa chi</option></select></td>" +
                    "<td class='q3-tt'>" + (khoa || k.CoTep ? "" : "<button type='button' class='q3-ic' data-k='chi-xoa' title='Xoá khoản chi'><i class='far fa-trash-alt'></i></button>") + "</td></tr>";
            });
            if (!ds.filter(function (k) { return !k._xoa; }).length) h += "<tr><td colspan='7' class='q3-rong'>Chưa có khoản chi" + (ro ? "." : " — bấm «＋ Khoản chi».") + "</td></tr>";
            var t = tienKc(ds);
            h += "</tbody><tfoot><tr><td colspan='4'>Cộng (" + t.n + " khoản)" + (x && so(x.ChiPhi) > 0 ? " · kế hoạch " + tr(x.ChiPhi) + " trđ" : "") + "</td><td class='q3-so'><b>" + fs(t.tt + t.cho, 0) + "</b></td><td>" + (t.cho ? "chưa chi " + fs(t.cho, 0) : "") + "</td><td></td></tr></tfoot></table></div>";
            if (!ro) h += "<div class='q3-chi-nut'><button type='button' class='btn btn-light q3-nut' data-k='chi-them'><i class='far fa-plus'></i> Khoản chi</button>" +
                "<button type='button' class='btn btn-light q3-nut q3-chinh' data-k='chi-luu'" + (coSua ? "" : " disabled") + "><i class='far fa-save'></i> Lưu ghi nhận</button>" +
                (coSua ? "<button type='button' class='btn btn-light q3-nut' data-k='chi-huy'><i class='far fa-undo'></i> Bỏ thay đổi</button>" : "") + "</div>";
            return h + "</div>";
        }
        function vePhatSinh(ro) {
            if (!ctx.id() || (!st.dong.length && !(st.kc || []).length)) return "";
            var ds = kcCua(null), t = tienKc(ds), mo = st.moChi === "__ps";
            return "<section class='q3-kh q3-ps'><div class='q3-kh-dau'><h5><i class='far fa-receipt'></i>Chi phí phát sinh &amp; theo dòng kế hoạch kinh phí khác</h5><span class='q3-gian'></span>" +
                "<span class='q3-chi-ghi'>" + (t.n ? t.n + " khoản · " + tr(t.tt + t.cho) + " trđ" : "Chưa có") + "</span>" +
                "<button type='button' class='btn btn-light q3-nut' data-k='chi-ps' aria-expanded='" + mo + "'><i class='far fa-" + (mo ? "chevron-up" : "chevron-down") + "'></i> " + (mo ? "Thu gọn" : "Xem / ghi nhận") + "</button></div>" +
                (mo ? chiKhung(null, null, ro) : "") + "</section>";
        }
        function chiDs($el) { var d = $el.closest(".q3-chi").attr("data-dong") || null; return { dong: d, ds: kcCua(d) }; }
        function chiDong1(el) { var id = $(el).closest("tr[data-kc]").attr("data-kc"); return (st.kc || []).filter(function (k) { return k.Id === id; })[0]; }
        /* 15/12: PHỤ THUỘC GIỮA CÔNG VIỆC + ĐƯỜNG GĂNG (như Primavera / MS Project). Quan hệ kết thúc → bắt đầu, trễ n ngày,
           lưu bảng phụ DUAN_KHTH_PHUTHUOC qua khth-pb-ghi Lenh PHUTHUOC (lưu ngay, không cần Lưu kế hoạch). Đường găng tính theo ngày đang nhập:
           ngày trễ nhất được phép kết thúc (LF) = min(ngày kết thúc dự án, ngày bắt đầu muộn nhất của việc sau − trễ − 1); dự trữ = LF − ngày kết thúc.
           Dự trữ ≤ 0 → công việc găng (chậm là chậm cả dự án). Việc sau bắt đầu trước khi việc trước xong (+ trễ) → vi phạm, có nút «Dời ngày». */
        var HOA = function (v) { return String(v || "").toUpperCase(); };
        function ptDs() { return st.nho ? st.nho.pt || (st.nho.pt = ptDsTinh()) : ptDsTinh(); }   // st.nho: chỉ có trong một lần vẽ (ve) — dự án vài trăm việc không tính lại từng hàng
        function ptDsTinh() {   // quan hệ còn hiệu lực: cả hai đầu là công việc (lá) đang có trong kế hoạch
            var co = {}; st.dong.filter(la).forEach(function (x) { co[HOA(x.Id)] = x; });
            return ((st.pb && st.pb.PhuThuoc) || []).filter(function (r) { return co[HOA(r.DongId)] && co[HOA(r.TruocId)] && HOA(r.DongId) !== HOA(r.TruocId); })
                .map(function (r) { return { sau: co[HOA(r.DongId)], truoc: co[HOA(r.TruocId)], tre: +r.TreNgay || 0 }; });
        }
        function ptTruoc(x) { return ptDs().filter(function (r) { return HOA(r.sau.Id) === HOA(x.Id); }); }
        function ptCoVong(sauId, truocId) {   // thêm «truoc → sau» có tạo vòng? (sau đã đi trước truoc ở đâu đó)
            var ds = ptDs(), di = {}, hang = [HOA(sauId)];
            while (hang.length) { var v = hang.shift(); if (v === HOA(truocId)) return true; if (di[v]) continue; di[v] = 1;
                ds.forEach(function (r) { if (HOA(r.truoc.Id) === v) hang.push(HOA(r.sau.Id)); }); }
            return false;
        }
        function cpm() { return st.nho ? st.nho.cp || (st.nho.cp = cpmTinh()) : cpmTinh(); }
        function cpmTinh() {
            var ds = ptDs(), viec = st.dong.filter(function (x) { return la(x) && x.TuNgay && x.DenNgay; }), r = { du: {}, gang: {}, vp: [] };
            if (!viec.length) return r;
            var ket = viec.reduce(function (m, x) { return x.DenNgay > m ? x.DenNgay : m; }, viec[0].DenNgay), lf = {}, ls = {};
            viec.forEach(function (x) { lf[HOA(x.Id)] = ket; });
            for (var vong = 0, doi = true; doi && vong <= viec.length + 1; vong++) {
                doi = false;
                viec.forEach(function (x) { var k = HOA(x.Id); ls[k] = congLV(lf[k], -(soLV(x.TuNgay, x.DenNgay) - 1)); });
                ds.forEach(function (q) {
                    var kt = HOA(q.truoc.Id), ks = HOA(q.sau.Id); if (!ls[ks] || !lf[kt]) return;
                    var han = congLV(ls[ks], -(q.tre + 1)); if (han < lf[kt]) { lf[kt] = han; doi = true; }
                });
            }
            viec.forEach(function (x) { var k = HOA(x.Id), d = soLV(x.DenNgay, lf[k]) - 1; r.du[k] = d; if (d <= 0) r.gang[k] = true; });
            ds.forEach(function (q) { if (!q.truoc.DenNgay || !q.sau.TuNgay) return; var can = congLV(q.truoc.DenNgay, q.tre + 1); if (q.sau.TuNgay < can) r.vp.push({ q: q, can: can }); });
            return r;
        }
        function doiTheoPt() {   // dời việc sau cho đúng phụ thuộc, giữ nguyên số ngày; lan truyền theo chuỗi
            var ds = ptDs(), n = 0, daDoi = {};
            for (var vong = 0, doi = true; doi && vong <= st.dong.length + 1; vong++) {
                doi = false;
                ds.forEach(function (q) {
                    if (!q.truoc.DenNgay || !q.sau.TuNgay) return; var can = congLV(q.truoc.DenNgay, q.tre + 1);
                    if (q.sau.TuNgay >= can) return;
                    var dai = q.sau.DenNgay ? soLV(q.sau.TuNgay, q.sau.DenNgay) : null;
                    q.sau.TuNgay = can; if (dai) q.sau.DenNgay = congLV(can, dai - 1); daDoi[q.sau.Id] = 1; doi = true;
                });
            }
            n = Object.keys(daDoi).length; return n;
        }
        function luuPt(ds, loi) {
            return goi("khth-pb-ghi", { DuAnId: ctx.id(), Lenh: "PHUTHUOC", DanhSach: JSON.stringify({ PhuThuoc: ds }) })
                .done(function (r) { st.pb = r || st.pb; ve(); bao(loi || "Đã lưu phụ thuộc công việc."); }).fail(function (m) { bao(m, true); });
        }
        function ptGoc() { return ((st.pb && st.pb.PhuThuoc) || []).map(function (r) { return { DongId: r.DongId, TruocId: r.TruocId, TreNgay: +r.TreNgay || 0 }; }); }
        function vePtKhung() {   // khung sửa phụ thuộc của một công việc (mở từ nút ⛓ trên Gantt)
            var x = st.dong.filter(function (y) { return y.Id === st.ptMo; })[0]; if (!x) return "";
            var sua_ = ctx.coKh && !khoa() && !!ctx.id(), ds = ptTruoc(x);
            var chon = st.dong.filter(function (y) { return la(y) && y.Id !== x.Id && !ds.some(function (r) { return r.truoc.Id === y.Id; }) && !ptCoVong(x.Id, y.Id); });
            return "<div class='q3-pt-khung' role='dialog' aria-label='Phụ thuộc của công việc'><div class='q3-pt-dau'><b><i class='far fa-link' aria-hidden='true'></i> «" + E(x.TenGoi) + "» bắt đầu sau khi xong:</b>" +
                "<button type='button' class='q3-pt-dong' data-k='pt-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='far fa-times'></i></button></div>" +
                (ds.length ? "<ul>" + ds.map(function (r) {
                    return "<li><span>" + E(r.truoc.TenGoi) + " <small>xong " + ddmm(r.truoc.DenNgay) + "</small></span>" +
                        (sua_ ? "<label>trễ <input type='number' class='q3-o' data-k='pt-tre' data-truoc='" + E(r.truoc.Id) + "' value='" + r.tre + "' min='-365' max='365' step='1' aria-label='Số ngày trễ sau khi xong'> ngày</label>" +
                            "<button type='button' class='q3-nut-phu' data-k='pt-bo' data-truoc='" + E(r.truoc.Id) + "' title='Bỏ phụ thuộc này'><i class='far fa-unlink'></i></button>" : "<small>trễ " + r.tre + " ngày</small>") + "</li>";
                }).join("") + "</ul>" : "<p class='q3-mo'>Chưa phụ thuộc công việc nào — bắt đầu theo ngày tự nhập.</p>") +
                (sua_ ? (chon.length ? "<select class='q3-o' data-k='pt-them' aria-label='Thêm công việc phải xong trước'><option value=''>＋ Thêm công việc phải xong trước…</option>" +
                    chon.map(function (y) { return "<option value='" + E(y.Id) + "'>" + E(y.TenGoi) + (y.DenNgay ? " (xong " + ddmm(y.DenNgay) + ")" : "") + "</option>"; }).join("") + "</select>" : "")
                    : "<p class='q3-mo'>Bạn chỉ xem được phụ thuộc.</p>") + "</div>";
        }
        /* 15/12: «Nhìn trước 2 tuần» (look-ahead, như lean construction / Primavera) — chỉ đọc: việc đã quá hạn chưa xong,
           việc phải bắt đầu và phải xong trong 14 ngày tới; bấm tên → về Kế hoạch chi tiết, tô dòng. */
        // 15/12 mốc thanh toán (đợt nghiệm thu tab 02) trên Gantt / Nhìn trước / báo cáo — dùng đúng kết quả «Đối chiếu hợp đồng» (doiChieu), không tính lại
        function mocTT() {
            if (!ctx.id()) return [];
            if (!st.bg) { if (!st.bgDangNap) { st.bgDangNap = 1; goi("hdgt-doc", { DuAnId: ctx.id() }).done(function (r) { st.bg = r || {}; if (st.con === "gantt" || st.con === "ct" || !st.con) ve(); }).always(function () { st.bgDangNap = 0; }); } return []; }
            return doiChieu(st.bg).dot.filter(function (o) { return o.ngay; }).map(function (o) {
                var da = !!(o.d.DaThu || o.d.DaThanhToan), lop = da ? "da" : o.tt[0];
                return { ngay: o.ngay, ten: o.d.TenDot || ("Đợt " + o.d.SoDot), lop: lop, tt: da ? "Đã thu" : o.tt[1], den: o.den, tien: so(o.d.SoTien) || 0, hd: o.hd };
            }).sort(function (a, b) { return a.ngay < b.ngay ? -1 : 1; });
        }
        function veMocTT(a, n, hn, b) {   // hàng ◆ đầu Gantt
            var ds = mocTT(); if (!ds.length) return "";
            return "<div class='q3-g-dong q3-g-mtt'><div class='q3-g-ten' title='Đợt nghiệm thu / thanh toán theo hợp đồng (tab 02) — bấm hình thoi để xem Đối chiếu hợp đồng'><span class='q3-g-tenchu'><i class='far fa-flag-checkered' aria-hidden='true'></i>Mốc thanh toán</span></div><div class='q3-g-nen'>" +
                ds.map(function (m) {
                    var x = (dn(m.ngay) - a) / 864e5 / n * 100;
                    return "<button type='button' class='q3-g-kc " + m.lop + "' data-con='nt' style='left:" + x + "%' aria-label='" + E(m.ten) + "' title='" + E(m.ten) + " · dự kiến " + ddmm(m.ngay) + " · " + E(m.tt) +
                        (m.den ? " (kế hoạch xong " + ddmm(m.den) + ")" : "") + (ctx.xemHD && m.tien ? " · " + tr(m.tien) + " trđ" : "") + "'></button>";
                }).join("") + (hn >= a && hn <= b ? "<i class='q3-g-nay' style='left:" + ((hn - a) / 864e5 / n * 100) + "%'></i>" : "") + "</div></div>";
        }
        // 15/12 lịch làm việc của dự án (như MS Project): LIEN = ngày liên tục (mặc định, như trước) · T2T6 · T2T7 (+ bỏ ngày lễ danh mục chung + ngày nghỉ dự án).
        // Chỉ đổi phép tính ngày (tự tính ngày kết thúc, dời theo phụ thuộc, đường găng, dòng mới, số ngày Nguồn lực); không tự sửa ngày đang có.
        var LICH_TEN = { LIEN: "Ngày liên tục", T2T6: "Thứ 2 – Thứ 6", T2T7: "Thứ 2 – Thứ 7" };
        function lich() { var p = st.pb || {}; return { loai: String(p.LichLamViec || "LIEN").toUpperCase(), le: p.NghiLe !== false }; }
        function coLich() { return lich().loai !== "LIEN"; }
        function leSet() { var p = st.pb; if (!p) return {}; if (p._le) return p._le; var o = {}; (p.NgayLe || []).forEach(function (x) { o[String(x.Ngay).slice(0, 10)] = x.Ten || "Ngày nghỉ"; }); return (p._le = o); }
        function lamViec(s) {
            var l = lich(); if (l.loai === "LIEN" || !s) return true; var d = dn(s); if (!d) return true;
            var w = d.getDay(); if (w === 0 || (l.loai === "T2T6" && w === 6)) return false; return !(l.le && leSet()[s]);
        }
        function congLV(s, n) { if (!coLich()) return congNgay(s, n); if (!s) return ""; var d = s, b = n < 0 ? -1 : 1, k = Math.abs(n), g = 0; while (k > 0 && g++ < 5000) { d = congNgay(d, b); if (lamViec(d)) k--; } return d; }
        function soLV(a, b) {
            if (!coLich()) return soNgay(a, b); if (!a || !b) return null; if (b < a) return 2 - soLV(b, a);
            var n = 0, d = a, g = 0; while (d <= b && g++ < 5000) { if (lamViec(d)) n++; d = congNgay(d, 1); } return n;
        }
        function vaoLV(s) { if (!coLich() || !s) return s; var g = 0; while (!lamViec(s) && g++ < 60) s = congNgay(s, 1); return s; }
        function veLichKhung() {
            if (!st.lichMo) return "";
            var l = lich(), ro = khoa() || !ctx.coKh || !ctx.id(), hn = iso(new Date()), le = (st.pb && st.pb.NgayLe || []).filter(function (x) { return String(x.Ngay).slice(0, 10) >= hn; }).slice(0, 6);
            return "<div class='q3-lich-khung' role='dialog' aria-label='Lịch làm việc của dự án'><div class='q3-rr-dau'><b><i class='far fa-calendar-week' aria-hidden='true'></i>Lịch làm việc của dự án</b>" +
                "<button type='button' class='q3-pt-dong' data-k='lich-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='far fa-times'></i></button></div>" +
                "<div class='q3-lich-o'><label><span>Ngày làm việc</span><select class='q3-o' data-k='lich-loai'" + (ro ? " disabled" : "") + ">" +
                ["LIEN", "T2T6", "T2T7"].map(function (k) { return "<option value='" + k + "'" + (l.loai === k ? " selected" : "") + ">" + LICH_TEN[k] + (k === "LIEN" ? " (tính cả thứ 7, chủ nhật, ngày lễ)" : k === "T2T6" ? " (nghỉ thứ 7, chủ nhật)" : " (nghỉ chủ nhật)") + "</option>"; }).join("") + "</select></label>" +
                "<label class='q3-lich-le'><input type='checkbox' data-k='lich-le'" + (l.le ? " checked" : "") + (ro || l.loai === "LIEN" ? " disabled" : "") + "> Bỏ ngày lễ (danh mục ngày nghỉ lễ + ngày nghỉ của dự án)</label></div>" +
                (le.length ? "<p class='q3-ghi'>Ngày lễ sắp tới: " + le.map(function (x) { return ddmm(x.Ngay) + " " + E(x.Ten || ""); }).join(" · ") + "</p>" : "") +
                "<p class='q3-ghi'>Lịch mới không tự đổi ngày đang có — áp dụng khi «Tính ngày kết thúc theo năng suất», «Dời ngày theo phụ thuộc», thêm công việc mới và khi tính đường găng.</p>" +
                (ro ? "" : "<div class='q3-rr-nut'><span class='q3-rr-gian'></span><button type='button' class='btn btn-light q3-nut' data-k='lich-dong'>Huỷ</button><button type='button' class='btn btn-primary q3-nut' data-k='lich-luu'><i class='far fa-save' aria-hidden='true'></i>Lưu lịch</button></div>") + "</div>";
        }
        /* ===== 15/12 TRỢ LÝ KẾ HOẠCH (chủ dự án: «tích hợp thêm AI (đang sử dụng) để cảnh báo tính toán, đề xuất trong Cập nhật dự án») =====
           1) Kiểm tra tự động + tính toán: quy tắc trong trình duyệt, miễn phí, luôn có (không gọi AI).
           2) «✨ Phân tích & đề xuất bằng AI»: chỉ khi bấm — gửi ảnh chụp số liệu ở (1) tới BE khth-ai (lớp AI chung AiKhoa.HoiJson:
              Claude → Google → ChatGPT theo Cấu hình chung); AI diễn giải + đề xuất, KHÔNG tự sửa kế hoạch. Số tiền HĐ chỉ gửi khi xem được hợp đồng. */
        function giaHdDa() { if (!ctx.xemHD) return 0; var v = (st.bg && st.bg.DuAn && +st.bg.DuAn.GiaTriHD) || +st.da.GiaTriHD || 0; return v > 0 ? v : 0; }
        function kiemTra() {
            var hn = iso(new Date()), den14 = congNgay(hn, 13), t = tongHop(), r = evm(), c = cpm(), la_ = st.dong.filter(la), ds = [], tinh = [], can = [];
            var them = function (muc, nd, con) { ds.push({ muc: muc, nd: nd, con: con }); };
            if (!la_.length) them("warn", "Kế hoạch chưa có công việc nào — chưa kiểm tra được tiến độ, chi phí.", "ct");
            // 1. mốc thanh toán (công nợ đứng đầu)
            var moc = mocTT(), mocTre = moc.filter(function (m) { return m.lop !== "da" && m.ngay < hn; }), mocSap = moc.filter(function (m) { return m.lop !== "da" && m.ngay >= hn && m.ngay <= den14; });
            mocTre.forEach(function (m) { them("bad", "Mốc thanh toán «" + m.ten + "» (" + ddmm(m.ngay) + ") đã qua ngày dự kiến mà chưa thu" + (ctx.xemHD && m.tien ? " — " + tr(m.tien) + " trđ" : "") + ".", "nt"); });
            mocSap.forEach(function (m) { them("warn", "Mốc thanh toán «" + m.ten + "» đến hạn " + ddmm(m.ngay) + " — " + m.tt + ".", "nt"); });
            mocDs().forEach(function (m) { if (m.NgayDat) return; var q = mocQt(m); if (q.lop === "bad") them("bad", "Mốc «" + m.Ten + "» (" + ddmm(m.Ngay) + "): " + q.tt + ".", "gantt"); else if (q.lop === "warn") them("warn", "Mốc «" + m.Ten + "» đến " + ddmm(m.Ngay) + " — " + q.tt + ".", "gantt"); });
            var hn_ = iso(new Date()), chuaGiao = la_.filter(function (x) { return !nphCua(x) && (tienDo(x) || 0) < 100 && x.TuNgay && x.TuNgay <= congNgay(hn_, 13); });
            if (chuaGiao.length && (st.pb && st.pb.PhuTrach && st.pb.PhuTrach.length || chuaGiao.length >= 3)) them("warn", chuaGiao.length + " công việc đang làm / bắt đầu trong 2 tuần chưa có người phụ trách.", "nph");
            nphTai().filter(function (o) { return o.qua || o.tre >= 2; }).slice(0, 3).forEach(function (o) { them(o.tre >= 2 ? "bad" : "warn", E(o.ten || "") + (o.qua ? " phụ trách " + o.dinh + " việc cùng lúc tuần " + ddmm(o.tuanDinh) : "") + (o.tre ? (o.qua ? ", " : " có ") + o.tre + " việc quá hạn" : "") + " — cân nhắc chia lại.", "nl"); });
            var thieuTd = tdThieu(); if (thieuTd.length) them("warn", thieuTd.length + " công việc đã bắt đầu nhưng chưa có % tiến độ (không có sản lượng chấm công, chưa khai) — EVM, cảnh báo chậm chưa chính xác.", "td");
            // 2. EVM
            if (r.ev > 0 && r.spi != null && r.spi < 0.9) them("bad", "Chậm hơn kế hoạch: chỉ số tiến độ SPI " + fs(r.spi, 2) + " (làm được " + tr(r.ev) + " / kế hoạch đến nay " + tr(r.pv) + " trđ).", "cp");
            if (r.ev > 0 && r.cpi != null && r.cpi < 0.9) them("bad", "Tốn hơn giá trị làm được: CPI " + fs(r.cpi, 2) + " (đã chi " + tr(r.ac) + " / làm được " + tr(r.ev) + " trđ).", "cp");
            if (r.eac && r.bac && r.eac > r.bac * 1.02) them("warn", "Dự báo khi xong " + tr(r.eac) + " trđ, vượt ngân sách kế hoạch " + tr(r.eac - r.bac) + " trđ.", "cp");
            // 3. đường găng + phụ thuộc
            var nG = Object.keys(c.gang || {}).length;
            if (c.vp && c.vp.length) them("warn", c.vp.length + " công việc bắt đầu trước khi việc phải xong trước nó hoàn thành — dùng «Dời ngày theo phụ thuộc».", "gantt");
            la_.forEach(function (x) { if (c.gang && c.gang[HOA(x.Id)] && x.DenNgay && x.DenNgay < hn && (tienDo(x) || 0) < 100) them("bad", "«" + (x.TenGoi || "") + "» nằm trên đường găng và đã quá hạn — chậm việc này là chậm cả dự án.", "gantt"); });
            // 4. rủi ro
            var rMo = rrDs().filter(function (q) { return q.TrangThai !== "DONG"; });
            rMo.filter(rrQuaHan).forEach(function (q) { them("bad", "Rủi ro / vấn đề «" + q.TieuDe + "» quá hạn xử lý.", "rr"); });
            var rCao = rMo.filter(function (q) { return rrMuc(q) === "cao" && !rrQuaHan(q); }).length; if (rCao) them("warn", rCao + " rủi ro mức cao đang mở.", "rr");
            // 5. biên lợi nhuận (chỉ người xem được hợp đồng)
            var gt = giaHdDa(), cpKh = t.cp;
            if (gt && cpKh) { var bien = (gt - cpKh) / gt * 100; tinh.push({ ten: "Lợi nhuận dự kiến theo kế hoạch", gt: tr(gt - cpKh) + " trđ (" + fs(bien, 1) + "%)", cach: "Giá trị HĐ " + tr(gt) + " − chi phí kế hoạch " + tr(cpKh) + " trđ" });
                if (bien < bienLN()) them(bien < 0 ? "bad" : "warn", "Lợi nhuận kế hoạch " + fs(bien, 1) + "% thấp hơn mức mong muốn " + fs(bienLN(), 0) + "%.", "cp"); }
            // 6. cảnh báo dòng kế hoạch sẵn có
            canhBaoDs().forEach(function (q) { them(q[0] === "bad" ? "bad" : "warn", $("<i>").html(q[1]).text(), "ct"); });
            // tính toán: người cần thêm để kịp hạn / ngày xong dự báo theo năng suất
            la_.forEach(function (x) {
                var kl = so(x.KhoiLuong), ns = so(x.NangSuat), nhs = so(x.NhanSu) || 0, p = tienDo(x) || 0; if (!(kl > 0 && ns > 0) || p >= 100 || !x.DenNgay) return;
                var con = Math.max(0, kl - (so(daLam(x)) || 0)); if (!con) return;
                var tu = x.TuNgay && x.TuNgay > hn ? x.TuNgay : hn, nCon = x.DenNgay >= tu ? (soLV(tu, x.DenNgay) || 0) : 0;
                var canNg = nCon > 0 ? Math.ceil(con / (ns * nCon)) : null, nCan = nhs > 0 ? Math.ceil(con / (ns * nhs)) : null;
                if (nCon > 0 && canNg > nhs) can.push({ x: x, ten: x.TenGoi, nd: "cần " + canNg + " người (đang " + fs(nhs, 0) + ") để xong trước " + ddmm(x.DenNgay), cach: "còn " + fs(con) + " " + (x.DVT || "") + " ÷ (" + fs(ns) + "/người/ngày × " + nCon + " ngày làm việc còn lại)", lech: canNg - nhs });
                else if (nCon <= 0 && nCan) { var xong = congLV(vaoLV(hn), nCan - 1); can.push({ x: x, ten: x.TenGoi, nd: "đã hết hạn " + ddmm(x.DenNgay) + "; với " + fs(nhs, 0) + " người, xong khoảng " + ddmm(xong), cach: "còn " + fs(con) + " " + (x.DVT || "") + " ÷ (" + fs(ns) + " × " + fs(nhs, 0) + " người) = " + nCan + " ngày làm việc", lech: 99 }); }
            });
            can.sort(function (a, b) { return b.lech - a.lech; });
            if (can.length) them("warn", can.length + " công việc không kịp hạn với số người hiện có — xem «Tính toán» bên dưới.", "ct");
            if (r.ev > 0 && r.spi > 0 && t.tu && t.den) { var dai = soNgay(t.tu, t.den), du = congNgay(t.tu, Math.round(dai / r.spi) - 1), han = st.da.KetThuc ? String(st.da.KetThuc).slice(0, 10) : t.den;
                tinh.push({ ten: "Ngày xong dự báo theo tốc độ hiện tại", gt: ddmm(du) + (du > han ? " — trễ " + (soNgay(han, du) - 1) + " ngày so với hạn " + ddmm(han) : " — kịp hạn " + ddmm(han)), cach: "thời gian kế hoạch " + dai + " ngày ÷ SPI " + fs(r.spi, 2) });
                if (du > han) them("bad", "Theo tốc độ hiện tại dự án xong khoảng " + ddmm(du) + ", trễ " + (soNgay(han, du) - 1) + " ngày so với hạn.", "cp"); }
            if (r.eac) tinh.push({ ten: "Chi phí dự báo khi xong (EAC)", gt: tr(r.eac) + " trđ", cach: r.cpi ? "ngân sách " + tr(r.bac) + " ÷ CPI " + fs(r.cpi, 2) : "đã chi " + tr(r.ac) + " + phần còn lại theo kế hoạch" });
            if (t.ns) tinh.push({ ten: "Nhân sự lúc đông nhất", gt: fs(t.ns, 0) + " người / tuần", cach: "cộng nhân sự các công việc chồng thời gian theo từng tuần" });
            var thu = { bad: 0, warn: 1 }; ds.sort(function (a, b) { return thu[a.muc] - thu[b.muc]; });
            return { ds: ds, tinh: tinh, can: can, t: t, r: r, nG: nG, moc: moc, rMo: rMo, hn: hn, den14: den14 };
        }
        function anhChupAi(k) {   // số liệu gửi AI — ngắn gọn, đơn vị triệu đồng; tiền HĐ / mốc chỉ khi xem được hợp đồng
            var la_ = st.dong.filter(la), hn = k.hn, r = k.r, c = cpm(), l = lich();
            var viec = function (x) { return { ten: x.TenGoi || "", hang_muc: (st.dong.filter(function (y) { return y.Id === x.ChaId; })[0] || {}).TenGoi || "", tu: x.TuNgay || null, den: x.DenNgay || null, tien_do_pt: Math.round(tienDo(x) || 0), nhan_su: so(x.NhanSu) || null, phu_trach: (nphCua(x) || {}).Ten || null, gang: !!(c.gang && c.gang[HOA(x.Id)]) }; };
            var gt = giaHdDa();
            return {
                hom_nay: hn, du_an: { ten: ctx.ten() || "", ma: (ctx.ma && ctx.ma()) || "", bat_dau: st.da.BatDau ? String(st.da.BatDau).slice(0, 10) : null, han_hoan_thanh: st.da.KetThuc ? String(st.da.KetThuc).slice(0, 10) : null, lich_lam_viec: LICH_TEN[l.loai] + (coLich() && l.le ? ", bỏ ngày lễ" : "") },
                tong_hop: { so_cong_viec: la_.length, tien_do_chung_pt: Math.round(k.t.td), xong: k.t.nhom.xong, dang_lam: k.t.nhom.dang, sap_lam: k.t.nhom.sap, chua_lam: k.t.nhom.chua, tu: k.t.tu, den: k.t.den, nhan_su_dinh: k.t.ns, so_viec_gang: k.nG },
                evm_trieu_dong: { ngan_sach: trdS(r.bac), ke_hoach_den_nay: trdS(r.pv), lam_duoc: trdS(r.ev), da_chi: trdS(r.ac), spi: r.ev > 0 && r.spi != null ? +r.spi.toFixed(2) : null, cpi: r.ev > 0 && r.cpi != null ? +r.cpi.toFixed(2) : null, du_bao_khi_xong: trdS(r.eac), ghi_chu: r.ev > 0 ? null : "chưa ai cập nhật % tiến độ nên chưa có SPI/CPI" },
                hop_dong_trieu_dong: gt ? { gia_tri: trdS(gt), loi_nhuan_mong_muon_pt: bienLN() } : null,
                canh_bao_he_thong: k.ds.slice(0, 30).map(function (q) { return (q.muc === "bad" ? "[CAO] " : "[CHÚ Ý] ") + q.nd; }),
                tinh_toan_he_thong: k.tinh.map(function (q) { return q.ten + ": " + q.gt + " (" + q.cach + ")"; }).concat(k.can.slice(0, 10).map(function (q) { return "«" + q.ten + "»: " + q.nd + " (" + q.cach + ")"; })),
                viec_qua_han: la_.filter(function (x) { return x.DenNgay && x.DenNgay < hn && (tienDo(x) || 0) < 100; }).slice(0, 12).map(function (x) { var v = viec(x); v.tre_ngay = soNgay(x.DenNgay, hn) - 1; return v; }),
                viec_2_tuan_toi: la_.filter(function (x) { return (tienDo(x) || 0) < 100 && ((x.TuNgay >= hn && x.TuNgay <= k.den14) || (x.DenNgay >= hn && x.DenNgay <= k.den14)); }).slice(0, 12).map(viec),
                rui_ro_dang_mo: k.rMo.slice(0, 10).map(function (q) { return { loai: q.Loai === "VANDE" ? "vấn đề" : "rủi ro", tieu_de: q.TieuDe, muc: rrMuc(q), han: q.HanXuLy ? String(q.HanXuLy).slice(0, 10) : null, qua_han: rrQuaHan(q), phuong_an: q.PhuongAn || null }; }),
                moc_quan_trong: mocDs().slice(0, 15).map(function (m) { var q = mocQt(m); return { ten: m.Ten, loai: MOC_LOAI[m.Loai] || m.Loai, ngay: String(m.Ngay).slice(0, 10), da_dat: m.NgayDat ? String(m.NgayDat).slice(0, 10) : null, tinh_trang: q.tt, so_viec_gan: mocViec(m).length }; }),
                moc_thanh_toan: k.moc.slice(0, 10).map(function (m) { return { ten: m.ten, ngay: m.ngay, tinh_trang: m.tt, tien_trieu_dong: ctx.xemHD && m.tien ? trdS(m.tien) : undefined }; })
            };
        }
        function nhanXetAi() {   // đưa phân tích AI (khung Trợ lý AI, tab Kế hoạch) vào ô nhận xét của Báo cáo tình trạng
            var a = TL_KQ[(ctx.id() || "") + "|3"], q = a && a.kq; if (!q) return "";
            var d = Array.isArray(q.de_xuat) ? q.de_xuat : [];
            return E(q.tom_tat || "") + (d.length ? "<br><b>Đề nghị:</b><br>" + d.map(function (x, i) { return (i + 1) + ". " + E(x.viec || "") + (x.ai ? " — " + E(x.ai) : "") + (x.han ? " (" + E(x.han) + ")" : ""); }).join("<br>") : "") + "<br><i>(Gợi ý của " + E(a.ai || "AI") + ", đã xem lại.)</i>";
        }
        /* ===== 15/12 MỐC QUAN TRỌNG (milestone — MS Project / Primavera): ngày phải đạt (nghiệm thu, bàn giao, thanh toán, phê duyệt…),
           gắn các công việc phải xong trước mốc → tự dự báo kịp / nguy cơ trễ theo ngày kết thúc kế hoạch của các công việc đó.
           Lưu DUAN_KHTH_MOC qua sp_DUAN_KHTH_PhienBan (MOC / MOCXOA, lịch sử _LS); hàng ◆ trên Gantt, Nhìn trước, Báo cáo tình trạng, Trợ lý AI. */
        var MOC_LOAI = { NGHIEMTHU: "Nghiệm thu", BANGIAO: "Bàn giao", THANHTOAN: "Thanh toán", PHEDUYET: "Phê duyệt", KHAC: "Khác" };
        function mocDs() { return (st.pb && st.pb.Moc) || []; }
        function mocViec(m) {   // công việc (cấp lá) phải xong trước mốc; chọn hạng mục = cả các công việc con
            var ids = {}; (m.DongIds || []).forEach(function (i) { ids[HOA(i)] = 1; });
            return st.dong.filter(function (x) { return la(x) && (ids[HOA(x.Id)] || (x.ChaId && ids[HOA(x.ChaId)])); });
        }
        function mocQt(m) {   // tình trạng: da · ok · warn · bad
            var hn = iso(new Date()), ngay = String(m.Ngay || "").slice(0, 10), dat = m.NgayDat ? String(m.NgayDat).slice(0, 10) : "";
            if (dat) { var tre = soNgay(ngay, dat) - 1; return { lop: "da", tt: "Đã đạt " + ddmm(dat) + (tre > 0 ? " (trễ " + tre + " ngày)" : "") }; }
            var vs = mocViec(m), chua = vs.filter(function (x) { return (tienDo(x) || 0) < 100; }), cuoi = null;
            chua.forEach(function (x) { if (x.DenNgay && (!cuoi || x.DenNgay > cuoi.DenNgay)) cuoi = x; });
            if (ngay < hn) return { lop: "bad", tt: "Quá hạn " + (soNgay(ngay, hn) - 1) + " ngày, chưa đạt", cuoi: cuoi };
            if (cuoi && cuoi.DenNgay > ngay) return { lop: "bad", tt: "Nguy cơ trễ: «" + (cuoi.TenGoi || "") + "» xong " + ddmm(cuoi.DenNgay) + " (sau mốc " + (soNgay(ngay, cuoi.DenNgay) - 1) + " ngày)", cuoi: cuoi };
            if (vs.length && !chua.length) return { lop: "ok", tt: "Công việc liên quan đã xong — bấm «Đạt» khi hoàn tất" };
            var con = soNgay(hn, ngay) - 1;
            return { lop: con <= 14 ? "warn" : "ok", tt: (con <= 14 ? "Còn " + con + " ngày" : "Đúng kế hoạch") + (vs.length ? " · " + chua.length + "/" + vs.length + " việc chưa xong" : " · chưa gắn công việc") };
        }
        function veMocQt(a, n, hn, b) {   // hàng ◆ mốc quan trọng trên Gantt
            var ds = mocDs(), sua_ = ctx.coKh && !khoa() && !!ctx.id(); if (!ds.length && !sua_) return "";
            return "<div class='q3-g-dong q3-g-mtt q3-g-mqt'><div class='q3-g-ten' title='Mốc quan trọng của dự án — bấm hình thoi để xem / sửa'><span class='q3-g-tenchu'><i class='far fa-flag' aria-hidden='true'></i> Mốc quan trọng" + (ds.length ? " (" + ds.length + ")" : "") + "</span>" +
                "<button type='button' class='q3-g-pt' data-k='moc-ds' title='Sổ mốc quan trọng" + (sua_ ? " — thêm / sửa" : "") + "' aria-label='Sổ mốc quan trọng'><i class='far fa-" + (sua_ ? "plus" : "list") + "' aria-hidden='true'></i></button></div><div class='q3-g-nen'>" +
                ds.map(function (m) {
                    var ng = String(m.Ngay).slice(0, 10), q = mocQt(m); if (dn(ng) < a || dn(ng) > b) return "";
                    return "<button type='button' class='q3-g-kc " + q.lop + "' data-k='moc-mo' data-id='" + E(m.Id) + "' style='left:" + ((dn(ng) - a) / 864e5 / n * 100) + "%' aria-label='" + E(m.Ten) + "' title='" + E(m.Ten) + " · " + E(MOC_LOAI[m.Loai] || "") + " · " + ddmm(ng) + " · " + E(q.tt) + "'></button>";
                }).join("") + (hn >= a && hn <= b ? "<i class='q3-g-nay' style='left:" + ((hn - a) / 864e5 / n * 100) + "%'></i>" : "") + "</div></div>";
        }
        function veMocKhung() {
            if (!st.mocMo) return "";
            var sua_ = ctx.coKh && !khoa() && !!ctx.id(), ds = mocDs(), m = st.mocMo === "moi" ? { Id: "", Ten: "", Ngay: "", Loai: "NGHIEMTHU", DongIds: [], NgayDat: "", GhiChu: "" } : ds.filter(function (x) { return x.Id === st.mocMo; })[0];
            var dau = "<div class='q3-rr-dau'><b><i class='far fa-flag' aria-hidden='true'></i>Mốc quan trọng</b><button type='button' class='q3-pt-dong' data-k='moc-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='far fa-times'></i></button></div>";
            if (st.mocMo === "ds" || !m) {
                return "<div class='q3-lich-khung q3-moc-khung' role='dialog' aria-label='Mốc quan trọng'>" + dau +
                    (ds.length ? "<table class='q3-bang q3-moc-bang'><thead><tr><th></th><th>Mốc</th><th>Loại</th><th>Ngày</th><th>Tình trạng</th><th></th></tr></thead><tbody>" + ds.map(function (x) { var q = mocQt(x);
                        return "<tr><td><i class='q3-moc-kc " + q.lop + "' aria-hidden='true'></i></td><td>" + E(x.Ten) + (x.GhiChu ? "<small>" + E(x.GhiChu) + "</small>" : "") + "</td><td>" + E(MOC_LOAI[x.Loai] || x.Loai) + "</td><td>" + ddmm(x.Ngay) + "</td>" +
                            "<td class='" + (q.lop === "bad" ? "q3-loi" : q.lop === "warn" ? "q3-canh" : "") + "'>" + E(q.tt) + "</td><td class='q3-moc-nut'>" +
                            (sua_ && !x.NgayDat ? "<button type='button' class='btn btn-light q3-nut' data-k='moc-dat' data-id='" + E(x.Id) + "' title='Ghi nhận đã đạt mốc hôm nay'>Đạt</button>" : "") +
                            "<button type='button' class='btn btn-light q3-nut' data-k='moc-mo' data-id='" + E(x.Id) + "'>" + (sua_ ? "Sửa" : "Xem") + "</button></td></tr>"; }).join("") + "</tbody></table>"
                        : "<p class='q3-rong'>Chưa có mốc nào. Mốc là ngày phải đạt (nghiệm thu, bàn giao, thanh toán…) — gắn các công việc phải xong trước để tự cảnh báo khi có nguy cơ trễ.</p>") +
                    (sua_ ? "<div class='q3-rr-nut'><span class='q3-rr-gian'></span><button type='button' class='btn btn-primary q3-nut' data-k='moc-moi'><i class='far fa-plus' aria-hidden='true'></i>Thêm mốc</button></div>" : "") + "</div>";
            }
            var ro = !sua_, chon = {}; (m.DongIds || []).forEach(function (i) { chon[HOA(i)] = 1; });
            var viec = cha().map(function (c) { var con = cuaCha(c.Id); return "<li><label><input type='checkbox' data-mdong value='" + E(c.Id) + "'" + (chon[HOA(c.Id)] ? " checked" : "") + (ro ? " disabled" : "") + "> <b>" + E(c.TenGoi || "(hạng mục)") + "</b>" + (con.length ? " <small>(cả " + con.length + " công việc)</small>" : "") + "</label>" +
                (con.length ? "<ul>" + con.map(function (x) { return "<li><label><input type='checkbox' data-mdong value='" + E(x.Id) + "'" + (chon[HOA(x.Id)] ? " checked" : "") + (ro ? " disabled" : "") + "> " + E(x.TenGoi || "(công việc)") + (x.DenNgay ? " <small>xong " + ddmm(x.DenNgay) + "</small>" : "") + "</label></li>"; }).join("") + "</ul>" : "") + "</li>"; }).join("");
            var q = m.Id ? mocQt(m) : null;
            return "<div class='q3-lich-khung q3-moc-khung q3-moc-form' role='dialog' aria-label='Mốc quan trọng'>" + dau +
                (q ? "<p class='q3-ghi " + (q.lop === "bad" ? "q3-loi" : q.lop === "warn" ? "q3-canh" : "") + "'><i class='q3-moc-kc " + q.lop + "' aria-hidden='true'></i> " + E(q.tt) + "</p>" : "") +
                "<div class='q3-moc-o'><label class='q3-moc-ten'><span>Tên mốc</span><input class='q3-o' data-mf='Ten' maxlength='200' value='" + E(m.Ten) + "' placeholder='Ví dụ: Nghiệm thu giai đoạn 1'" + (ro ? " disabled" : "") + "></label>" +
                "<label><span>Loại</span><select class='q3-o' data-mf='Loai'" + (ro ? " disabled" : "") + ">" + Object.keys(MOC_LOAI).map(function (k) { return "<option value='" + k + "'" + (m.Loai === k ? " selected" : "") + ">" + MOC_LOAI[k] + "</option>"; }).join("") + "</select></label>" +
                "<label><span>Ngày phải đạt</span><input type='date' class='q3-o' data-mf='Ngay' value='" + E(String(m.Ngay || "").slice(0, 10)) + "'" + (ro ? " disabled" : "") + "></label>" +
                "<label><span>Ngày đạt thực tế</span><input type='date' class='q3-o' data-mf='NgayDat' max='" + iso(new Date()) + "' value='" + E(String(m.NgayDat || "").slice(0, 10)) + "'" + (ro ? " disabled" : "") + "></label>" +
                "<label class='q3-moc-ten'><span>Ghi chú</span><input class='q3-o' data-mf='GhiChu' maxlength='1000' value='" + E(m.GhiChu || "") + "'" + (ro ? " disabled" : "") + "></label></div>" +
                "<div class='q3-moc-viec'><span>Công việc phải xong trước mốc</span>" + (viec ? "<ul>" + viec + "</ul>" : "<p class='q3-mo'>Kế hoạch chưa có công việc.</p>") + "</div>" +
                (st.mocXoa ? "<div class='q3-rr-xoa'><input class='q3-o' data-k='moc-lydo' placeholder='Lý do xoá mốc (bắt buộc)…' maxlength='500'><button type='button' class='btn btn-light q3-nut' data-k='moc-xoa-huy'>Không xoá</button><button type='button' class='btn btn-light q3-nut q3-loi' data-k='moc-xoa-ok'>Xoá mốc</button></div>" : "") +
                "<div class='q3-rr-nut'>" + (sua_ && m.Id && !st.mocXoa ? "<button type='button' class='btn btn-light q3-nut' data-k='moc-xoa'><i class='far fa-trash-alt' aria-hidden='true'></i>Xoá</button>" : "") + "<span class='q3-rr-gian'></span>" +
                "<button type='button' class='btn btn-light q3-nut' data-k='moc-ve-ds'>" + (ro ? "Quay lại" : "Huỷ") + "</button>" + (ro ? "" : "<button type='button' class='btn btn-primary q3-nut' data-k='moc-luu'><i class='far fa-save' aria-hidden='true'></i>Lưu mốc</button>") + "</div></div>";
        }
        function ghiMoc(lenh, d, id, tb) {
            if (st.mocDang) return; st.mocDang = 1;
            goi("khth-pb-ghi", { DuAnId: ctx.id(), Lenh: lenh, Id: id, DanhSach: JSON.stringify(d) })
                .done(function (r) { st.pb = r || st.pb; st.mocMo = "ds"; st.mocXoa = false; ve(); bao(tb); }).fail(function (m) { bao(m, true); })
                .always(function () { st.mocDang = 0; });
        }
        /* ===== 15/12 CẬP NHẬT % TIẾN ĐỘ ĐỊNH KỲ (MS Project «Update Tasks»): công việc có sản lượng chấm công tự tính như cũ;
           công việc không có sản lượng → người quản lý khai % theo kỳ (DUAN_KHTH_TIENDO, mỗi lần một dòng — giữ lịch sử).
           EVM / Gantt / cảnh báo / mốc / báo cáo / Trợ lý AI dùng chung tienDo() nên tự dùng số mới. */
        function tdTay(x) { var p = st.pb; if (!p || !p.TienDo) return null; if (!p._td) { p._td = {}; p.TienDo.forEach(function (r) { p._td[HOA(r.DongId)] = r; }); } return p._td[HOA(x.Id)] || null; }
        function tdSl(x) { return so(x.KhoiLuong) > 0 && x.DaLam > 0; }
        function tdKh(x) {   // % kế hoạch đến hôm nay theo thời gian (ngày làm việc nếu bật lịch)
            var hn = iso(new Date()); if (!x.TuNgay || !x.DenNgay) return null; if (hn < x.TuNgay) return 0; if (hn >= x.DenNgay) return 100;
            var n = soLV(x.TuNgay, x.DenNgay) || 1, d = soLV(x.TuNgay, hn) || 0; return Math.min(100, d / n * 100);
        }
        function tdThieu() { var hn = iso(new Date()); return st.dong.filter(function (x) { return la(x) && x.TuNgay && x.TuNgay <= hn && !tdSl(x) && !tdTay(x) && !(x.DaLam > 0); }); }
        function veTdKhung() {
            if (!st.tdMo) return "";
            var sua_ = ctx.coKh && !khoa() && !!ctx.id(), hn = iso(new Date());
            var ds = st.dong.filter(function (x) { return la(x) && (st.tdTatCa || ((tienDo(x) || 0) < 100 && x.TuNgay && x.TuNgay <= congNgay(hn, 13))); });
            var hang = ds.map(function (x) {
                var cha_ = st.dong.filter(function (y) { return y.Id === x.ChaId; })[0], p = tienDo(x), kh = tdKh(x), t = tdTay(x), sl = tdSl(x), cham = kh != null && p != null && p + 10 < kh;
                return "<tr data-tdid='" + E(x.Id) + "'><td>" + E(x.TenGoi || "(công việc)") + (cha_ ? "<small>" + E(cha_.TenGoi || "") + "</small>" : "") + "</td>" +
                    "<td>" + (x.TuNgay ? ddmm(x.TuNgay) : "–") + " – " + (x.DenNgay ? ddmm(x.DenNgay) : "–") + "</td>" +
                    "<td class='q3-so'>" + (kh == null ? "–" : fs(kh, 0) + "%") + "</td>" +
                    "<td class='q3-so" + (cham ? " q3-loi" : "") + "'>" + (p == null ? "–" : fs(p, 0) + "%") + "<small>" + (sl ? "theo sản lượng" : t ? "khai " + ddmm(String(t.Ngay).slice(0, 10)) + (t.Truoc != null ? " (trước " + fs(+t.Truoc, 0) + "%)" : "") : "chưa có") + "</small></td>" +
                    (sl ? "<td colspan='2' class='q3-mo'>Tự tính từ sản lượng chấm công</td>" :
                        "<td><input class='q3-o q3-so' data-tdp inputmode='decimal' value='" + (t ? fs(+t.PhanTram, 0) : "") + "' placeholder='%'" + (sua_ ? "" : " disabled") + " aria-label='% hoàn thành'></td>" +
                        "<td><input class='q3-o' data-tdg maxlength='500' placeholder='Ghi chú (tuỳ chọn)'" + (sua_ ? "" : " disabled") + "></td>") + "</tr>";
            }).join("");
            return "<div class='q3-lich-khung q3-td-khung' role='dialog' aria-label='Cập nhật tiến độ'><div class='q3-rr-dau'><b><i class='far fa-tasks' aria-hidden='true'></i>Cập nhật % tiến độ — ngày " + ddmm(hn) + "</b>" +
                "<button type='button' class='q3-pt-dong' data-k='td-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='far fa-times'></i></button></div>" +
                "<p class='q3-ghi'>Công việc có sản lượng chấm công tự tính; công việc khác khai % hoàn thành thực tế (mỗi lần khai được lưu lại để xem xu hướng). " +
                "<label class='q3-td-tat'><input type='checkbox' data-k='td-tatca'" + (st.tdTatCa ? " checked" : "") + "> Hiện cả việc đã xong / chưa tới</label></p>" +
                (hang ? "<div class='q3-cuon'><table class='q3-bang q3-td-bang'><thead><tr><th>Công việc</th><th>Kế hoạch</th><th class='q3-so'>Phải đạt hôm nay</th><th class='q3-so'>Hiện tại</th><th>% mới</th><th>Ghi chú</th></tr></thead><tbody>" + hang + "</tbody></table></div>"
                    : "<p class='q3-rong'>Không có công việc đang làm / sắp làm trong 2 tuần.</p>") +
                (sua_ && hang ? "<div class='q3-rr-nut'><span class='q3-rr-gian'></span><button type='button' class='btn btn-light q3-nut' data-k='td-dong'>Huỷ</button><button type='button' class='btn btn-primary q3-nut' data-k='td-luu'><i class='far fa-save' aria-hidden='true'></i>Lưu tiến độ</button></div>" : "") + "</div>";
        }
        /* ===== 15/12 NGƯỜI PHỤ TRÁCH TỪNG CÔNG VIỆC (MS Project «Resource Names» / Asana assignee) — DUAN_KHTH_PHUTRACH, lệnh PHUTRACH:
           chip dưới tên công việc (bấm → chọn người, lưu ngay, chuông báo người được giao), hạng mục giao cả nhóm, lọc «Việc tôi phụ trách» /
           «Chưa giao», tải việc theo người ở tab Nguồn lực, Trợ lý cảnh báo việc chưa giao / người quá tải. */
        function nphCua(x) { var p = st.pb; if (!p || !p.PhuTrach) return null; if (!p._nph) { p._nph = {}; p.PhuTrach.forEach(function (r) { p._nph[HOA(r.DongId)] = r; }); } return p._nph[HOA(x.Id)] || null; }
        function nphToi(x) { var r = nphCua(x), toi = st.pb && st.pb.ToiId; return !!(r && toi && HOA(r.TaiKhoanId) === HOA(toi)); }
        function nphNguoi() {
            var ds = rrNguoi(); if (!ds.length) $("#NguoiChuTriId option").each(function () { if (this.value) ds.push({ v: this.value, t: $(this).text() }); });
            ((st.pb && st.pb.PhuTrach) || []).forEach(function (r) { if (!ds.some(function (o) { return HOA(o.v) === HOA(r.TaiKhoanId); })) ds.push({ v: r.TaiKhoanId, t: r.Ten || "(người đã giao)" }); });
            return ds;
        }
        function nphSua() { return ctx.coKh && !khoa() && !!ctx.id(); }
        function nphChip(x, laCha) {
            if (laCha) { if (!nphSua() || !cuaCha(x.Id).some(function (y) { return !y._moi; })) return ""; return "<button type='button' class='q3-nph q3-nph-nhom' data-k='nph-mo' title='Giao một người phụ trách cho mọi công việc của hạng mục'><i class='far fa-user-friends' aria-hidden='true'></i>Giao cả hạng mục</button>"; }
            var r = nphCua(x), sua_ = nphSua() && !x._moi;
            if (!r && !sua_) return "";
            var chu = r ? "<i class='far fa-user' aria-hidden='true'></i>" + E(r.Ten || "") : "<i class='far fa-user-plus' aria-hidden='true'></i>Người phụ trách";
            return sua_ ? "<button type='button' class='q3-nph" + (r ? " co" : "") + "' data-k='nph-mo' title='" + (r ? "Giao bởi " + E(r.NguoiGiao || "") + " " + ddmm(String(r.NgayGiao || "").slice(0, 10)) + " — bấm để đổi" : "Giao người phụ trách công việc") + "'>" + chu + "</button>"
                        : "<span class='q3-nph co'>" + chu + "</span>";
        }
        function veNphKhung() {
            var m = st.nphMo; if (!m) return "";
            var bd = function (v) { return String(v || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d"); },
                tim = bd(m.tim), ds = nphNguoi().filter(function (o) { return !tim || bd(o.t).indexOf(tim) >= 0; }).slice(0, 200);
            var hienTai = m.ids.length === 1 ? nphCua({ Id: m.ids[0] }) : null;
            return "<div class='q3-lich-khung q3-nph-khung' role='dialog' aria-label='Chọn người phụ trách'><div class='q3-rr-dau'><b><i class='far fa-user-check' aria-hidden='true'></i>Người phụ trách — " + E(m.ten) + "</b>" +
                "<button type='button' class='q3-pt-dong' data-k='nph-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='far fa-times'></i></button></div>" +
                (m.ids.length > 1 ? "<p class='q3-ghi'>Giao cùng một người cho " + m.ids.length + " công việc.</p>" : "") +
                "<input class='q3-o q3-nph-tim' data-k='nph-tim' placeholder='Tìm người…' value='" + E(m.tim || "") + "' aria-label='Tìm người'>" +
                "<div class='q3-nph-ds'>" + (ds.length ? ds.map(function (o) { var on = hienTai && HOA(hienTai.TaiKhoanId) === HOA(o.v);
                    return "<button type='button' data-k='nph-chon' data-tk='" + E(o.v) + "' class='" + (on ? "on" : "") + "'><i class='far fa-" + (on ? "check-circle" : "user") + "' aria-hidden='true'></i>" + E(o.t) + "</button>"; }).join("") : "<p class='q3-rong'>Không tìm thấy người.</p>") + "</div>" +
                ((hienTai || m.ids.length > 1) ? "<div class='q3-rr-nut'><span class='q3-rr-gian'></span><button type='button' class='btn btn-light q3-nut' data-k='nph-chon' data-tk=''><i class='far fa-user-slash' aria-hidden='true'></i>Bỏ giao</button></div>" : "") +
                "<p class='q3-ghi'>Người được giao nhận chuông báo kèm link mở kế hoạch.</p></div>";
        }
        function nphTai() {   // tải việc theo người: số việc, đang làm, quá hạn, tuần chồng nhiều việc nhất (≥ 3 việc cùng tuần = quá tải)
            var hn = iso(new Date()), m = {};
            st.dong.filter(la).forEach(function (x) { var r = nphCua(x); if (!r) return; var k = HOA(r.TaiKhoanId), o = m[k] = m[k] || { ten: r.Ten, ds: [], dang: 0, tre: 0, xong: 0 };
                var p = tienDo(x) || 0; o.ds.push(x); if (p >= 100) o.xong++; else { if (x.DenNgay && x.DenNgay < hn) o.tre++; else if (x.TuNgay && x.TuNgay <= hn) o.dang++; } });
            return Object.keys(m).map(function (k) { var o = m[k], dinh = 0, tuanDinh = null;
                var mo = o.ds.filter(function (x) { return (tienDo(x) || 0) < 100 && x.TuNgay && x.DenNgay && x.DenNgay >= hn; });
                for (var i = 0; i < 8; i++) { var s = congNgay(hn, i * 7), e = congNgay(hn, i * 7 + 6), n = mo.filter(function (x) { return x.TuNgay <= e && x.DenNgay >= s; }).length; if (n > dinh) { dinh = n; tuanDinh = s; } }
                o.dinh = dinh; o.tuanDinh = tuanDinh; o.qua = dinh >= 3; return o; }).sort(function (a, b) { return (b.qua - a.qua) || (b.tre - a.tre) || (b.ds.length - a.ds.length); });
        }
        function veTaiNguoi() {
            var t = nphTai(), chua = st.dong.filter(function (x) { return la(x) && !nphCua(x) && (tienDo(x) || 0) < 100; }).length;
            if (!t.length) return "<section class='q3-nph-tai'><h6><i class='far fa-user-friends' aria-hidden='true'></i>Tải việc theo người</h6><p class='q3-ghi'>Chưa giao người phụ trách cho công việc nào" + (nphSua() ? " — bấm «Người phụ trách» dưới tên công việc ở «Kế hoạch chi tiết»." : ".") + "</p></section>";
            return "<section class='q3-nph-tai'><h6><i class='far fa-user-friends' aria-hidden='true'></i>Tải việc theo người</h6><table class='q3-bang'><thead><tr><th>Người phụ trách</th><th class='q3-so'>Số việc</th><th class='q3-so'>Đang làm</th><th class='q3-so'>Quá hạn</th><th class='q3-so'>Đã xong</th><th>Tuần nhiều việc nhất (8 tuần tới)</th></tr></thead><tbody>" +
                t.map(function (o) { return "<tr><td>" + E(o.ten || "") + "</td><td class='q3-so'>" + o.ds.length + "</td><td class='q3-so'>" + o.dang + "</td><td class='q3-so" + (o.tre ? " q3-loi" : "") + "'>" + o.tre + "</td><td class='q3-so'>" + o.xong + "</td><td" + (o.qua ? " class='q3-loi'" : "") + ">" + (o.dinh ? o.dinh + " việc cùng lúc · tuần " + ddmm(o.tuanDinh) + (o.qua ? " — quá tải" : "") : "–") + "</td></tr>"; }).join("") +
                "</tbody></table>" + (chua ? "<p class='q3-ghi q3-canh'><i class='far fa-exclamation-triangle' aria-hidden='true'></i> " + chua + " công việc chưa xong chưa có người phụ trách.</p>" : "") + "</section>";
        }
        function veNhinTruoc() {
            var hn = iso(new Date()), den = congNgay(hn, 13), qh = [], bd = [], xg = [];
            st.dong.filter(la).forEach(function (x) {
                var p = tienDo(x) || 0; if (p >= 100) return;
                if (x.DenNgay && x.DenNgay < hn) qh.push(x);
                else if (x.TuNgay && x.TuNgay >= hn && x.TuNgay <= den && p === 0) bd.push(x);
                if (x.DenNgay && x.DenNgay >= hn && x.DenNgay <= den) xg.push(x);
            });
            var mt = mocTT().filter(function (m) { return m.lop !== "da" && m.ngay <= den && (m.ngay >= hn || m.lop === "bad"); });
            var mq = mocDs().filter(function (m) { var q = mocQt(m); return !m.NgayDat && (q.lop === "bad" || String(m.Ngay).slice(0, 10) <= den); });
            if (!qh.length && !bd.length && !xg.length && !mt.length && !mq.length) return "";
            var sx = function (f) { return function (a, b) { return String(a[f]).localeCompare(String(b[f])); }; };
            var cot = function (ten, lop, ds, f, nhan) {
                return "<div class='q3-nt-cot " + lop + (ds.length ? "" : " khong") + "'><h6><i class='q3-nt-cham'></i>" + ten + " <b>" + ds.length + "</b></h6>" + (ds.length ? "<ul>" + ds.sort(sx(f)).slice(0, st.ntMo ? 30 : 3).map(function (x) {   // 15/12 gọn: 3 việc gấp nhất mỗi cột, «Xem thêm» mở tiếp
                    var p = tienDo(x) || 0;
                    return "<li><button type='button' class='q3-nt-ten' data-k='nt-den' data-id='" + E(x.Id) + "' title='Mở dòng trong Kế hoạch chi tiết'>" + E(x.TenGoi || "(chưa đặt tên)") + "</button><small>" + nhan(x) + (p ? " · " + fs(p, 0) + "%" : "") + "</small></li>";
                }).join("") + (ds.length > 30 && st.ntMo ? "<li class='q3-mo'>… và " + (ds.length - 30) + " việc khác</li>" : "") + "</ul>" : "") + "</div>";
            };
            return "<section class='q3-nt'><h6 class='q3-nt-tieude'><i class='far fa-binoculars' aria-hidden='true'></i>Nhìn trước 2 tuần <small>" + ddmm(hn) + " – " + ddmm(den) + "</small>" +
                "<span class='q3-nt-nut'>" + (Math.max(qh.length, bd.length, xg.length) > 3 ? "<button type='button' class='q3-nt-ten q3-nt-them' data-k='nt-them' aria-expanded='" + !!st.ntMo + "'>" + (st.ntMo ? "Thu gọn" : "Xem thêm") + "</button>" : "") + "<button type='button' class='q3-nt-ten q3-nt-them' data-k='nt-in' title='In / lưu PDF bảng họp tuần'><i class='far fa-print' aria-hidden='true'></i> In họp tuần</button></span></h6><div class='q3-nt-dai'>" +
                cot("Quá hạn chưa xong", "q3-nt-qh", qh, "DenNgay", function (x) { return "hạn " + ddmm(x.DenNgay) + " · trễ " + (soNgay(x.DenNgay, hn) - 1) + " ngày"; }) +
                cot("Phải bắt đầu", "q3-nt-bd", bd, "TuNgay", function (x) { return "bắt đầu " + ddmm(x.TuNgay); }) +
                cot("Phải xong", "q3-nt-xg", xg, "DenNgay", function (x) { return "hạn " + ddmm(x.DenNgay); }) + "</div>" +
                (mt.length ? "<p class='q3-nt-mtt'><i class='far fa-flag-checkered' aria-hidden='true'></i>Mốc thanh toán: " + mt.map(function (m) { return "<button type='button' class='q3-nt-ten " + m.lop + "' data-con='nt' title='Xem Đối chiếu hợp đồng'>" + E(m.ten) + " " + ddmm(m.ngay) + " — " + E(m.tt) + "</button>"; }).join(" · ") + "</p>" : "") +
                (mq.length ? "<p class='q3-nt-mtt'><i class='far fa-flag' aria-hidden='true'></i>Mốc quan trọng: " + mq.map(function (m) { var q = mocQt(m); return "<button type='button' class='q3-nt-ten " + q.lop + "' data-k='moc-mo' data-id='" + E(m.Id) + "' title='Xem / sửa mốc'>" + E(m.Ten) + " " + ddmm(m.Ngay) + " — " + E(q.tt) + "</button>"; }).join(" · ") + "</p>" : "") + "</section>";
        }
        /* 15/12 phóng to / thu nhỏ Gantt (MS Project «Zoom»): Vừa khung · Tháng · Tuần · Ngày — px / ngày cố định, cuộn ngang, cột tên đứng yên, ngày nghỉ tô nền
           theo Lịch làm việc, nút «Hôm nay»; nhớ lựa chọn theo trình duyệt. Kéo thả thanh vẫn dùng bề rộng thật nên đúng ngày ở mọi mức. */
        var GZ = { vua: ["Vừa khung", 0], thang: ["Tháng", 5], tuan: ["Tuần", 14], ngay: ["Ngày", 30] };
        function gzMuc() { if (!st.gz) { try { st.gz = localStorage.getItem("sb-q3-gz"); } catch (e) { } } if (!GZ[st.gz]) st.gz = "vua"; return st.gz; }
        function gzCuon(ngay, giua) {   // cuộn để ngày nằm giữa phần trục nhìn thấy
            var g = $p.find(".q3-gantt")[0], px = GZ[gzMuc()][1]; if (!g || !px || !st.gk) return;
            var cot = ($(g).find(".q3-g-dau > div")[0] || {}).offsetWidth || 0, thay = g.clientWidth - cot;
            g.scrollLeft = Math.max(0, Math.round((dn(ngay) - dn(st.gk.a)) / 864e5) * px - (giua === false ? 0 : thay / 2));
        }
        function gzGiua() { var g = $p.find(".q3-gantt")[0], px = GZ[gzMuc()][1]; if (!g || !px || !st.gk) return null;
            var cot = ($(g).find(".q3-g-dau > div")[0] || {}).offsetWidth || 0; return congNgay(st.gk.a, Math.round((g.scrollLeft + (g.clientWidth - cot) / 2) / px)); }
        function gzThanh(hnTrong, cp_) {
            var m = gzMuc(); return "<div class='q3-g-chu q3-gz' role='group' aria-label='Mức phóng biểu đồ'>" + Object.keys(GZ).map(function (k) {
                return "<button type='button' class='q3-gz-nut" + (k === m ? " on" : "") + "' data-k='gz' data-m='" + k + "' aria-pressed='" + (k === m) + "'>" + GZ[k][0] + "</button>"; }).join("") +
                (m !== "vua" && hnTrong ? "<button type='button' class='q3-gz-nut' data-k='gz-nay'><i class='far fa-calendar-day' aria-hidden='true'></i> Hôm nay</button>" : "") + gLocThanh(cp_) + "<button type='button' class='q3-gz-nut' data-k='g-in' title='In / lưu PDF biểu đồ tiến độ khổ A3 / A4 ngang'><i class='far fa-print' aria-hidden='true'></i> In</button></div>";
        }
        /* 15/12 thu gọn hạng mục + lọc việc trên Gantt: dùng chung st.thu với «Kế hoạch chi tiết»; lọc chỉ ẩn dòng, cảnh báo / đường găng vẫn tính cả kế hoạch */
        var GLOC = { "": "Tất cả việc", tre: "Quá hạn chưa xong", toi: "Đang làm & 4 tuần tới", cuatoi: "Việc của tôi", gang: "Đường găng" };
        function gLocHop(cp_) {   // trả về bảng Id việc được hiện; null = không lọc
            if (!st.gLoc) return null; var hn = iso(new Date()), den = congNgay(hn, 27), m = {};
            st.dong.forEach(function (x) { if (!la(x)) return; var p = tienDo(x) || 0, k = st.gLoc;
                if (k === "tre" ? x.DenNgay && x.DenNgay < hn && p < 100 : k === "toi" ? x.TuNgay && x.DenNgay && p < 100 && x.TuNgay <= den && x.DenNgay >= hn : k === "cuatoi" ? nphToi(x) : cp_.gang[HOA(x.Id)]) { m[x.Id] = 1; if (x.ChaId) m[x.ChaId] = 1; } });
            return m;
        }
        function gLocThanh(cp_) {
            var hm = st.dong.filter(function (x) { return !x.ChaId && !la(x); }), mo = hm.some(function (x) { return !st.thu[x.Id]; }), m = gLocHop(cp_);
            var tong = st.dong.filter(la).length, con = m ? st.dong.filter(function (x) { return la(x) && m[x.Id]; }).length : tong;
            return (hm.length ? "<button type='button' class='q3-gz-nut' data-k='g-thu-het' data-thu='" + (mo ? 1 : 0) + "'><i class='far fa-" + (mo ? "compress-alt" : "expand-alt") + "' aria-hidden='true'></i> " + (mo ? "Thu gọn hạng mục" : "Mở tất cả") + "</button>" : "") +
                "<select class='q3-o q3-gz-loc' data-k='g-loc' aria-label='Lọc công việc trên biểu đồ'>" + Object.keys(GLOC).filter(function (k) { return k !== "gang" || ptDs().length; }).map(function (k) {
                    return "<option value='" + k + "'" + ((st.gLoc || "") === k ? " selected" : "") + ">" + GLOC[k] + "</option>"; }).join("") + "</select>" +
                (m ? "<span class='q3-mo'>" + con + " / " + tong + " việc</span>" : "");
        }
        function gzTruc(a, n) {   // hàng phụ của trục: ngày đầu tuần (Tuần) / từng ngày (Ngày)
            var m = gzMuc(); if (m !== "tuan" && m !== "ngay") return ""; var h = [], px = GZ[m][1], T = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"];
            for (var i = 0, s = iso(a); i < n; i++, s = congNgay(s, 1)) { var d = dn(s), w = d.getDay();
                if (m === "ngay") h.push("<b class='" + (lamViec(s) ? "" : "nghi") + "' style='left:" + i * px + "px;width:" + px + "px' title='" + T[w] + " " + ddmm(s) + (leSet()[s] ? " · " + E(leSet()[s]) : "") + "'>" + d.getDate() + "</b>");
                else if (w === 1) h.push("<b style='left:" + i * px + "px;width:" + Math.min(7, n - i) * px + "px' title='Tuần từ " + ddmm(s) + "'>" + ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "</b>"); }
            return "<div class='q3-gz-phu'>" + h.join("") + "</div>";
        }
        function gzNen(a) {   // nền ngày nghỉ hằng tuần: một dải lặp 7 ngày cho mọi hàng
            var m = gzMuc(), px = GZ[m][1]; if (m !== "tuan" && m !== "ngay" || !coLich()) return "";
            var dau = lich().loai === "T2T6" ? 5 : 6, lech = (a.getDay() + 6) % 7;   // T2 = 0
            return ";--q3-gz-nghi:linear-gradient(to right,transparent " + dau * px + "px,var(--q3-gz-mau) " + dau * px + "px);--q3-gz-tuan:" + 7 * px + "px;--q3-gz-lech:" + -lech * px + "px";
        }
        /* 15/12 mũi tên nối việc trước → việc sau (MS Project / Primavera): đo vị trí thanh thật trên màn nên đúng ở mọi mức phóng, khi lọc / thu gọn, khi đang kéo.
           Chỉ vẽ khi cả hai thanh đang hiện. Nằm dưới thanh, không bắt chuột. */
        function veNoi(keo) {   // keo = đang kéo thanh: ngày chưa đổi nên dùng lại màu mối nối, chỉ tính lại vị trí
            var g = $p.find(".q3-gantt")[0]; if (!g) return; $(g).children(".q3-g-noi").remove();
            var ds = ptDs(); if (!ds.length || !g.clientWidth) return;
            var g0 = g.getBoundingClientRect(), dx = g.scrollLeft - g0.left - g.clientLeft, dy = g.scrollTop - g0.top - g.clientTop, rong = g.scrollWidth, cao = g.scrollHeight, o = {};
            $(g).find(".q3-g-thanh[data-gid]").each(function () { var b = this.getBoundingClientRect(); o[HOA(this.getAttribute("data-gid"))] = { t: b.left + dx, p: b.right + dx, g: (b.top + b.bottom) / 2 + dy }; });
            var cp = keo && st.noiCp || (st.noiCp = cpm()), h = ds.map(function (q) {
                var kt = HOA(q.truoc.Id), ks = HOA(q.sau.Id), u = o[kt], v = o[ks]; if (!u || !v) return "";
                var som = cp.vp.some(function (w) { return w.q.sau === q.sau && w.q.truoc === q.truoc; });
                var gang = !som && cp.gang[kt] && cp.gang[ks] && q.sau.TuNgay <= congLV(q.truoc.DenNgay, q.tre + 1);   // chỉ mối nối thật sự giữ ngày
                var r = 7, x1 = u.p, x2 = v.t - 1, xuong = v.g >= u.g ? 1 : -1, d = "M" + x1.toFixed(1) + " " + u.g.toFixed(1) + "H" + (x1 + r).toFixed(1);
                if (x2 - x1 >= 2 * r) d += "V" + v.g.toFixed(1) + "H" + x2.toFixed(1);
                else d += "V" + (v.g - xuong * 17).toFixed(1) + "H" + (x2 - r - 3).toFixed(1) + "V" + v.g.toFixed(1) + "H" + x2.toFixed(1);   // việc sau bắt đầu sát / sớm hơn: vòng qua khe giữa hai hàng
                return "<g class='" + (som ? "som" : gang ? "gang" : "") + "' data-tr='" + E(kt) + "' data-sa='" + E(ks) + "'><path d='" + d + "'/><path class='bam' d='" + d + "'><title>" + E(q.truoc.TenGoi) + " → " + E(q.sau.TenGoi) + (q.tre ? " (trễ " + q.tre + " ngày)" : "") + " · bấm để sửa / bỏ nối</title></path><path class='mui' d='M" + x2.toFixed(1) + " " + v.g.toFixed(1) + "l-6 -4v8z'/></g>";
            }).join("");
            if (h) $(g).prepend("<svg class='q3-g-noi' aria-hidden='true' width='" + rong + "' height='" + cao + "'>" + h + "</svg>");
        }
        function noiTheoDoi() {   // «Vừa khung» đổi bề rộng cửa sổ / tab vừa hiện ra → vẽ lại
            if (st.noiRo) { st.noiRo.disconnect(); st.noiRo = null; } veNoi();
            var g = $p.find(".q3-gantt")[0], rong = g && g.clientWidth; if (!g || !w.ResizeObserver) return;
            st.noiRo = new w.ResizeObserver(function () { if (g.clientWidth !== rong) { rong = g.clientWidth; veNoi(); } }); st.noiRo.observe(g);
        }
        function veGantt() {
            var t = tongHop();
            // 15/12: đường mốc (baseline) như Primavera / MS Project — thanh mảnh màu xám = phiên bản đã chốt gần nhất (điều chỉnh › gốc › dự toán)
            var mp = pbMoi("DIEUCHINH") || pbMoi("GOC") || pbMoi("DUTOAN"), md = (mp && mp.Dong) || [];
            var mTen = mp ? (mp.Loai === "DUTOAN" ? mp.Ten : mp.Loai === "GOC" ? "Kế hoạch gốc" : mp.Ten) : "";
            var mocCua = function (id) {   // [từ, đến] của dòng trong bản mốc; hạng mục lấy bao các công việc con
                var c = md.filter(function (y) { return y.ChaId === id; }), ds = c.length ? c : md.filter(function (y) { return y.Id === id; }), tu = null, den = null;
                ds.forEach(function (y) { if (y.TuNgay && (!tu || y.TuNgay < tu)) tu = y.TuNgay; if (y.DenNgay && (!den || y.DenNgay > den)) den = y.DenNgay; });
                return tu && den ? [String(tu).slice(0, 10), String(den).slice(0, 10)] : null;
            };
            var tuMin = t.tu, denMax = t.den; md.forEach(function (y) { var u = y.TuNgay && String(y.TuNgay).slice(0, 10), v = y.DenNgay && String(y.DenNgay).slice(0, 10); if (u && (!tuMin || u < tuMin)) tuMin = u; if (v && (!denMax || v > denMax)) denMax = v; });
            if (!tuMin || !denMax) return veMocKhung() + "<p class='q3-rong'>Nhập ngày bắt đầu / kết thúc cho công việc để xem biểu đồ tiến độ.</p>";
            mocTT().forEach(function (m) { if (m.ngay < tuMin) tuMin = m.ngay; if (m.ngay > denMax) denMax = m.ngay; });
            mocDs().forEach(function (m) { var g = String(m.Ngay).slice(0, 10); if (g < tuMin) tuMin = g; if (g > denMax) denMax = g; });
            var a = dn(tuMin), b = dn(denMax), n = Math.max(1, Math.round((b - a) / 864e5) + 1), hn = dn(iso(new Date()));
            st.gk = { a: iso(a), n: n };   // 15/12 kéo thả thanh Gantt: ngày gốc + số ngày của trục
            var thang = [], d = new Date(a.getFullYear(), a.getMonth(), 1);
            while (d <= b) { var s = Math.max(0, (d - a) / 864e5), e2 = new Date(d.getFullYear(), d.getMonth() + 1, 1), en = Math.min(n, (e2 - a) / 864e5); thang.push("<span style='left:" + (s / n * 100) + "%;width:" + ((en - s) / n * 100) + "%'>" + (d.getMonth() + 1) + "/" + d.getFullYear() + "</span>"); d = e2; }
            if (st.gLoc === "gang" && !ptDs().length) st.gLoc = "";
            var tre = 0, soHien = 0, h = "", cp_ = cpm(), gl_ = gLocHop(cp_), coPt = ptDs().length, sua_ = ctx.coKh && !khoa() && !!ctx.id();
            st.dong.forEach(function (x) {
                var g = gop(x), tu = dn(g.TuNgay || x.TuNgay), den = dn(g.DenNgay || x.DenNgay), p = tienDo(x) || 0, m = mp ? mocCua(x.Id) : null, lech = null;
                var k = HOA(x.Id), gang = coPt && la(x) && cp_.gang[k], du = cp_.du[k], tr_ = la(x) ? ptTruoc(x) : [], vp = cp_.vp.some(function (v) { return v.q.sau === x; });
                if (m && den) { lech = Math.round((den - dn(m[1])) / 864e5); if (lech > 0 && x.ChaId) tre++; }
                if (gl_ && !gl_[x.Id] || x.ChaId && st.thu[x.ChaId] && !gl_) return; soHien++;   // lọc / hạng mục đang thu gọn (đang lọc thì luôn mở)
                var coCon = !x.ChaId && !la(x);
                h += "<div class='q3-g-dong" + (x.ChaId ? "" : " q3-g-hm") + "'><div class='q3-g-ten' title='" + E(x.TenGoi) + "'>" +
                    (coCon && !gl_ ? "<button type='button' class='q3-g-thu' data-k='g-thu' data-id='" + E(x.Id) + "' aria-expanded='" + !st.thu[x.Id] + "' aria-label='" + (st.thu[x.Id] ? "Mở" : "Thu gọn") + " hạng mục " + E(x.TenGoi) + "'><i class='far fa-chevron-" + (st.thu[x.Id] ? "right" : "down") + "' aria-hidden='true'></i></button>" : "") +
                    "<span class='q3-g-tenchu'>" + E(x.TenGoi) + "</span>" + (coCon && !gl_ && st.thu[x.Id] ? "<small class='q3-mo'>(" + cuaCha(x.Id).filter(function (y) { return !y._moi; }).length + ")</small>" : "") +
                    (la(x) && (sua_ || tr_.length) ? "<button type='button' class='q3-g-pt" + (tr_.length ? " co" : "") + (vp ? " q3-loi" : "") + "' data-k='pt-mo' data-id='" + E(x.Id) + "' title='" +
                        (tr_.length ? "Bắt đầu sau: " + E(tr_.map(function (r) { return r.truoc.TenGoi + (r.tre ? " (+" + r.tre + " ngày)" : ""); }).join(", ")) + (vp ? " — ĐANG BẮT ĐẦU SỚM HƠN" : "") : "Đặt công việc phải xong trước") + "'><i class='far fa-link' aria-hidden='true'></i>" + (tr_.length ? tr_.length : "") + "</button>" : "") +
                    (lech ? "<small class='q3-g-lech " + (lech > 0 ? "q3-loi" : "q3-tot") + "' title='Ngày kết thúc so với " + E(mTen) + " (" + ddmm(m[1]) + ")'>" + (lech > 0 ? "+" : "") + lech + " ngày</small>" : "") + "</div><div class='q3-g-nen'>" +
                    (m ? "<i class='q3-g-moc' style='left:" + ((dn(m[0]) - a) / 864e5 / n * 100) + "%;width:" + Math.max(0.8, ((dn(m[1]) - dn(m[0])) / 864e5 + 1) / n * 100) + "%' title='" + E(mTen) + ": " + ddmm(m[0]) + " – " + ddmm(m[1]) + "'></i>" : "") +
                    (tu && den ? "<i class='q3-g-thanh" + (x.ChaId ? "" : " hm") + (gang ? " gang" : "") + (sua_ && la(x) ? " keo" : "") + (la(x) ? "' data-gid='" + E(x.Id) : "") + "' style='left:" + ((tu - a) / 864e5 / n * 100) + "%;width:" + Math.max(0.8, ((den - tu) / 864e5 + 1) / n * 100) + "%' title='" + ddmm(iso(tu)) + " – " + ddmm(iso(den)) + " · " + fs(p, 0) + "%" + (coPt && la(x) && du != null ? (gang ? " · GĂNG (không có dự trữ)" : " · dự trữ " + du + " ngày") : "") + (sua_ && la(x) ? " · kéo để dời, kéo mép để đổi thời gian" : "") + "'><i style='width:" + Math.min(100, p) + "%'></i>" + (sua_ && la(x) ? "<b class='q3-g-mep t' aria-hidden='true'></b><b class='q3-g-mep p' aria-hidden='true'></b>" : "") + "</i>" : "") +
                    (tu && den && sua_ && la(x) ? "<i class='q3-g-num' data-num='" + E(x.Id) + "' style='left:" + (((den - a) / 864e5 + 1) / n * 100) + "%' title='Kéo chấm này thả vào việc làm SAU để nối hai việc' aria-hidden='true'></i>" : "") +
                    (hn >= a && hn <= b ? "<i class='q3-g-nay' style='left:" + ((hn - a) / 864e5 / n * 100) + "%'></i>" : "") + "</div></div>";
            });
            var chu = mp ? "<div class='q3-g-chu'><span><i class='q3-g-mau'></i>Kế hoạch hiện tại</span><span><i class='q3-g-mau moc'></i>" + E(mTen) + " (chốt " + ddmm(mp.NgayTao) + ")</span>" +
                (tre ? "<span class='q3-loi'><i class='far fa-exclamation-triangle' aria-hidden='true'></i> " + tre + " công việc kết thúc trễ hơn mốc</span>" : "<span class='q3-tot'><i class='far fa-check-circle' aria-hidden='true'></i> Không công việc nào trễ hơn mốc</span>") + "</div>"
                : "";
            var soGang = Object.keys(cp_.gang).length;
            var dongPt = coPt ? "<div class='q3-g-chu q3-pt-chu'>" + (coPt ? "<span><i class='q3-g-mau gang'></i>Đường găng: " + soGang + " công việc — chậm là chậm cả dự án</span><span class='q3-mo q3-g-noi-chu' title='Rê chuột vào một thanh để xem riêng mũi tên của việc đó'><svg class='q3-g-noi-mau' width='22' height='10' aria-hidden='true'><path d='M0 5H17'/><path class='mui' d='M22 5l-6 -4v8z'/></svg> Việc trước → việc sau</span>" : "<span class='q3-mo'><i class='far fa-link' aria-hidden='true'></i> Bấm biểu tượng nối cạnh tên công việc để đặt «phải xong việc nào trước» → phần mềm tìm đường găng.</span>") +
                (cp_.vp.length ? "<span class='q3-loi'><i class='far fa-exclamation-triangle' aria-hidden='true'></i> " + cp_.vp.length + " công việc bắt đầu trước khi việc trước xong</span>" +
                    (sua_ ? "<button type='button' class='q3-nut-phu' data-k='pt-doi'><i class='far fa-calendar-alt' aria-hidden='true'></i>Dời ngày theo phụ thuộc</button>" : "") : "") + "</div>" : "";
            var dongKeo = sua_ ? "<div class='q3-g-chu'><span class='q3-mo' title='Kéo mép trái / phải để đổi thời gian; việc phụ thuộc tự dời theo; Ctrl+Z hoàn tác. Biểu tượng nối: đặt «phải xong việc nào trước» để phần mềm tìm đường găng." + (mp ? "" : " Chốt phiên bản ở «Phiên bản &amp; so sánh» để thấy đường mốc.") + "'><i class='far fa-info-circle' aria-hidden='true'></i> Kéo thanh để dời ngày; bấm <i class='far fa-link' aria-hidden='true'></i> để nối việc trước – sau<span class='q3-g-noi-huong'>, hoặc kéo chấm tròn cuối thanh thả vào việc làm sau</span></span></div>" : "";
            return veNhinTruoc() + vePtKhung() + veMocKhung() + gzThanh(hn >= a && hn <= b, cp_) + "<div class='q3-gantt" + (GZ[gzMuc()][1] ? " phong" : "") + "' style='--q3-gw:" + n * GZ[gzMuc()][1] + "px" + gzNen(a) + "'>" + chu + dongPt + dongKeo + "<div class='q3-g-dau" + (gzTruc(a, n) ? " hai" : "") + "'><div></div><div class='q3-g-truc'>" + thang.join("") + gzTruc(a, n) + "</div></div>" + veMocTT(a, n, hn, b) + veMocQt(a, n, hn, b) + (soHien ? h : "<p class='q3-rong'>Không có công việc nào thuộc «" + E(GLOC[st.gLoc] || "") + "».</p>") + "</div>";
        }
        /* 14/12 Đợt 1 «Đối chiếu hợp đồng» (chủ dự án: kế hoạch dự kiến làm ↔ Bảng giá hợp đồng đã xác định phải so được với nhau).
           Ghép dòng Bảng giá ↔ công việc kế hoạch: gắn tay (HangMucHdId) → cùng công việc danh mục → cùng tên → hạng mục chính chỉ có một dòng HĐ thì lấy cả nhóm.
           Trả lời 4 câu: đủ khối lượng? có lãi (so định mức %)? kịp mốc đợt thanh toán? có dòng lọt / ngoài hợp đồng? Chỉ cảnh báo, không chặn. */
        function bgMa(x) {
            if (x.MaDichVu) return String(x.MaDichVu).toUpperCase();
            return (st.loaiDm || []).filter(function (l) { return laLoai(x.NoiDung, l); }).map(function (l) { return String(l.Ma || "").toUpperCase(); })[0] || "";
        }
        function tenMa(m) { var l = (st.loaiDm || []).filter(function (x) { return String(x.Ma || "").toUpperCase() === m; })[0]; return l ? l.TenGoi : (m ? m : "Khác"); }
        function tyLeDm(m) {   // % chi phí chuẩn của loại (Định mức chi phí 2 tầng)
            var t = tenMa(m), ds = (st.dm && st.dm.Loai) || [];
            var l = ds.filter(function (x) { return chuan(x.TenLoai) === chuan(t); })[0]; return l && l.TyLe != null ? +l.TyLe : null;
        }
        function doiChieu(r) {
            var gom = !!(r.DieuKhoan && r.DieuKhoan.DonGiaGomVAT), dsHd = r.HopDong || [];
            var hang = (r.HangMuc || []).map(function (x) {
                var tt = (so(x.SoLuong) || 0) * (so(x.DonGia) || 0); if (gom) tt = tt / (1 + (so(x.VAT) || 0) / 100);
                var c = dsHd.map(function (d) { return d.Id; }).indexOf(x.HopDongId);
                return { r: x, ma: bgMa(x), gt: Math.round(tt), hd: c >= 0 ? c : (dsHd.length ? 0 : -1), kh: [] };
            });
            var la_ = st.dong.filter(function (x) { return la(x) && (x.ChaId || so(x.ChiPhi) || so(x.KhoiLuong)); }).map(function (x) {   // hạng mục rỗng (chưa có việc, chưa có số) không tính
             var c = x.ChaId ? st.dong.filter(function (y) { return y.Id === x.ChaId; })[0] : x; return { x: x, ma: c ? maCua(c) || "" : "", dung: false }; });
            var lay = function (h, f) { la_.forEach(function (p) { if (!p.dung && f(p)) { p.dung = true; h.kh.push(p.x); } }); };
            hang.forEach(function (h) { lay(h, function (p) { return p.x.ChaId && p.x.HangMucHdId === h.r.Id; }); });
            hang.forEach(function (h) { if (h.r.CongViecId) lay(h, function (p) { return p.ma === h.ma && p.x.CongViecId === h.r.CongViecId; }); });
            hang.forEach(function (h) { lay(h, function (p) { return p.ma === h.ma && chuan(p.x.TenGoi) === chuan(h.r.NoiDung); }); });
            hang.forEach(function (h) { if (!h.kh.length && h.ma && hang.filter(function (k) { return k.ma === h.ma; }).length === 1) lay(h, function (p) { return p.ma === h.ma; }); });
            hang.forEach(function (h) {
                var kl = 0, coKl = false, cp = 0, den = "", tu = "", khacDvt = false;
                h.kh.forEach(function (x) {
                    cp += so(x.ChiPhi) || 0; if (x.DenNgay && x.DenNgay > den) den = x.DenNgay; if (x.TuNgay && (!tu || x.TuNgay < tu)) tu = x.TuNgay;
                    if (chuan(x.DVT) === chuan(h.r.DVT) || !x.DVT) { kl += so(x.KhoiLuong) || 0; coKl = coKl || so(x.KhoiLuong) != null; } else khacDvt = true;
                });
                var sl = so(h.r.SoLuong) || 0, tl = tyLeDm(h.ma);
                h.kl = coKl ? kl : null; h.cp = cp; h.den = den; h.tu = tu; h.khacDvt = khacDvt && !coKl;
                h.phu = !h.kh.length ? 0 : (h.kl == null || !sl ? 1 : Math.min(1, h.kl / sl));
                h.tran = tl == null ? null : Math.round(h.gt * tl / 100); h.tl = tl;
                h.tt = !h.kh.length ? ["warn", "Chưa có kế hoạch"] : h.kl != null && sl && h.kl < sl * 0.9999 ? ["warn", "Thiếu khối lượng"] : h.kl != null && sl && h.kl > sl * 1.0001 ? ["warn", "Vượt khối lượng"]
                    : h.gt && h.cp > h.gt ? ["bad", "Chi phí > giá trị"] : h.tran != null && h.cp > h.tran ? ["warn", "Vượt định mức"] : ["ok", "Khớp"];
            });
            var ngoai = la_.filter(function (p) { return !p.dung && (String(p.x.TenGoi || "").trim() || so(p.x.ChiPhi)); }).map(function (p) { return p.x; });
            var dot = (r.Dot || []).filter(function (d) { return (d.LoaiDot !== 1) && d.SoDot > 0; }).map(function (d) {
                var kl = (d.KL || []).filter(function (z) { return so(z.KhoiLuong); }).map(function (z) { return z.HangMucId; });
                var ds = hang.filter(function (h) { return kl.length ? kl.indexOf(h.r.Id) >= 0 : (!d.HopDongId || h.r.HopDongId === d.HopDongId || dsHd.length < 2); });
                var den = "", thieu = 0; ds.forEach(function (h) { if (!h.kh.length) thieu++; if (h.den > den) den = h.den; });
                var ngay = d.NgayDuKien ? String(d.NgayDuKien).slice(0, 10) : "";
                return { d: d, den: den, ngay: ngay, hd: dsHd.map(function (x) { return x.Id; }).indexOf(d.HopDongId),
                    tt: thieu ? ["warn", thieu + " dòng chưa có kế hoạch"] : !ngay ? ["mute", "Chưa có ngày dự kiến"] : !den ? ["mute", "Kế hoạch chưa có ngày"] : den > ngay ? ["bad", "Trễ " + soNgay(ngay, den) + " ngày"] : ["ok", "Kịp"] };
            });
            return { hang: hang, ngoai: ngoai, dot: dot, dsHd: dsHd };
        }
        function veDoiChieu() {
            if (!ctx.xemHD) return "<p class='q3-rong'>Đối chiếu với Bảng giá hợp đồng cần quyền xem hợp đồng.</p>";
            if (!ctx.id()) return "<p class='q3-rong'>Lưu dự án và «Giá trị hợp đồng» trước để đối chiếu.</p>";
            if (st.bg) return dcHtml(doiChieu(st.bg));
            goi("hdgt-doc", { DuAnId: ctx.id() }).done(function (r) { st.bg = r || {}; if (st.con === "nt") $p.find(".q3-dc").replaceWith(dcHtml(doiChieu(st.bg))); })
                .fail(function (m) { $p.find(".q3-dc").html("<p class='q3-rong'>" + E(m) + "</p>"); });
            return "<div class='q3-dc'><div class='q3-cho'><i class='fas fa-circle-notch fa-spin'></i></div></div>";
        }
        function dcHtml(k) {
            var ro = khoa() || !ctx.coKh, LA_ = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"];
            if (!k.hang.length) return "<div class='q3-dc'><p class='q3-rong'>Chưa có Bảng giá hợp đồng — lập ở tab «02. Giá trị hợp đồng» rồi Lưu.</p></div>";
            var tGt = 0, tPhu = 0, tCpHd = 0, tTran = 0, coTran = true, chua = 0, lech = 0;
            k.hang.forEach(function (h) { tGt += h.gt; tPhu += h.gt * h.phu; tCpHd += h.cp; if (h.tran == null) coTran = false; else tTran += h.tran; if (!h.kh.length) chua++; else if (h.tt[0] !== "ok") lech++; });
            var tCpNgoai = 0; k.ngoai.forEach(function (x) { tCpNgoai += so(x.ChiPhi) || 0; });
            var tCp = tCpHd + tCpNgoai, lai = tGt - tCp, tre = k.dot.filter(function (d) { return d.tt[0] === "bad"; }).length;
            var pc = function (a, b) { return b ? fs(a / b * 100, 0) + "%" : "–"; };
            var the = function (ic, mau, nhan, gt, phu) { return "<div class='q3-dc-o q3-dc-" + mau + "'><i class='far fa-" + ic + "' aria-hidden='true'></i><div><span>" + nhan + "</span><b>" + gt + "</b><small>" + phu + "</small></div></div>"; };
            var h = "<div class='q3-dc'><div class='q3-dc-the'>" +
                the("tasks", tPhu >= tGt * 0.9999 ? "ok" : "warn", "Giá trị HĐ đã có kế hoạch", pc(tPhu, tGt), chua ? chua + " dòng hợp đồng chưa có kế hoạch" : "Mọi dòng hợp đồng đã có kế hoạch") +
                the("coins", lai < 0 ? "bad" : coTran && tCp > tTran ? "warn" : "ok", "Lãi gộp dự kiến", tr(lai) + " trđ", pc(lai, tGt) + " giá trị HĐ (trước thuế)" + (coTran ? " · định mức chi ≤ " + tr(tTran) + " trđ" : "")) +
                the("exclamation-triangle", lech || k.ngoai.length ? "warn" : "ok", "Lệch / ngoài hợp đồng", lech + " / " + k.ngoai.length, k.ngoai.length ? "Ngoài HĐ: " + tr(tCpNgoai) + " trđ chi phí không có doanh thu" : "Không có việc ngoài hợp đồng") +
                the("calendar-check", tre ? "bad" : "ok", "Đợt thanh toán có nguy cơ trễ", String(tre), k.dot.length ? k.dot.length + " đợt nghiệm thu" : "Chưa có đợt nghiệm thu") + "</div>";
            h += "<div class='q3-cc'>" + (ro ? "" : "<button type='button' class='btn btn-light q3-nut q3-chinh' data-k='dc-tao'><i class='far fa-magic'></i> Tạo kế hoạch từ Bảng giá</button>") +
                "<button type='button' class='btn btn-light q3-nut' data-k='dc-tai'><i class='far fa-sync'></i> Tải lại Bảng giá</button><small class='q3-mo'>Theo Bảng giá đã lưu ở tab 02 · giá trị trước thuế · chi phí theo kế hoạch đang mở (chưa lưu cũng tính)</small></div>";
            h += "<div class='q3-cuon'><table class='q3-bang q3-dc-bang'><thead><tr><th>Hợp đồng › Hạng mục › Công việc</th><th class='q3-so'>KL hợp đồng</th><th class='q3-so'>KL kế hoạch</th><th class='q3-so'>Phủ</th>" +
                "<th class='q3-so'>Giá trị HĐ<br><small>(trđ)</small></th><th class='q3-so'>Chi phí KH<br><small>(trđ)</small></th><th class='q3-so'>Lãi gộp<br><small>(trđ · %)</small></th><th class='q3-so'>Định mức chi<br><small>(trđ)</small></th><th>Xong KH</th><th>Đối chiếu</th></tr></thead><tbody>";
            var nhomHd = k.dsHd.length ? k.dsHd.map(function (d, i) { return { ten: LA_[i] + ". " + (d.TenHopDong || d.SoHopDong || "Hợp đồng"), i: i }; }) : [{ ten: "", i: -1 }];
            nhomHd.forEach(function (g) {
                var ds = k.hang.filter(function (h) { return h.hd === g.i; }); if (!ds.length) return;
                var s = { gt: 0, cp: 0, tran: 0 }; ds.forEach(function (h) { s.gt += h.gt; s.cp += h.cp; s.tran += h.tran || 0; });
                if (g.ten) h += "<tr class='q3-dc-hd'><td>" + E(g.ten) + "</td><td></td><td></td><td></td><td class='q3-so'>" + tr(s.gt) + "</td><td class='q3-so'>" + tr(s.cp) + "</td><td class='q3-so'>" + tr(s.gt - s.cp) + " · " + pc(s.gt - s.cp, s.gt) + "</td><td class='q3-so'>" + (s.tran ? tr(s.tran) : "–") + "</td><td></td><td></td></tr>";
                var maDs = []; ds.forEach(function (h) { if (maDs.indexOf(h.ma) < 0) maDs.push(h.ma); });
                maDs.forEach(function (m) {
                    var dm = ds.filter(function (h) { return h.ma === m; }), a = { gt: 0, cp: 0, tran: 0, coT: true };
                    dm.forEach(function (h) { a.gt += h.gt; a.cp += h.cp; if (h.tran == null) a.coT = false; else a.tran += h.tran; });
                    var tl = tyLeDm(m);
                    h += "<tr class='q3-dc-hm'><td><i class='far fa-folder' aria-hidden='true'></i> " + E(tenMa(m)) + (tl != null ? " <small class='q3-mo'>định mức chi " + fs(tl, 0) + "%</small>" : "") + "</td><td></td><td></td><td></td><td class='q3-so'>" + tr(a.gt) + "</td><td class='q3-so'>" + tr(a.cp) + "</td><td class='q3-so" + (a.cp > a.gt ? " q3-am" : "") + "'>" + tr(a.gt - a.cp) + " · " + pc(a.gt - a.cp, a.gt) + "</td><td class='q3-so" + (a.coT && a.cp > a.tran ? " q3-am" : "") + "'>" + (a.coT ? tr(a.tran) : "–") + "</td><td></td><td></td></tr>";
                    dm.forEach(function (x) {
                        var sl = so(x.r.SoLuong);
                        h += "<tr><td class='q3-dc-cv'>" + E(x.r.NoiDung || "") + (x.kh.length > 1 || (x.kh[0] && chuan(x.kh[0].TenGoi) !== chuan(x.r.NoiDung)) ? "<small class='q3-mo'>↳ " + x.kh.map(function (z) { return E(z.TenGoi); }).join(", ") + "</small>" : "") + "</td>" +
                            "<td class='q3-so'>" + fs(sl) + " <small>" + E(x.r.DVT || "") + "</small></td><td class='q3-so'>" + (x.khacDvt ? "<small class='q3-mo'>khác ĐVT</small>" : x.kl == null ? "–" : fs(x.kl)) + "</td><td class='q3-so'>" + (x.kh.length ? fs(x.phu * 100, 0) + "%" : "0%") + "</td>" +
                            "<td class='q3-so'>" + tr(x.gt) + "</td><td class='q3-so'>" + (x.kh.length ? tr(x.cp) : "–") + "</td><td class='q3-so" + (x.cp > x.gt ? " q3-am" : "") + "'>" + (x.kh.length ? tr(x.gt - x.cp) + " · " + pc(x.gt - x.cp, x.gt) : "–") + "</td>" +
                            "<td class='q3-so'>" + (x.tran == null ? "–" : tr(x.tran)) + "</td><td>" + (x.den ? ddmm(x.den) : "–") + "</td><td><span class='q3-chip " + x.tt[0] + "'>" + x.tt[1] + "</span></td></tr>";
                    });
                });
            });
            if (k.ngoai.length) {
                h += "<tr class='q3-dc-hd q3-dc-ngoai'><td colspan='10'><i class='far fa-question-circle' aria-hidden='true'></i> Công việc kế hoạch ngoài hợp đồng (chi phí không có doanh thu — gắn vào dòng hợp đồng hoặc lập phụ lục)</td></tr>";
                k.ngoai.forEach(function (x) {
                    h += "<tr data-id='" + E(x.Id) + "'><td class='q3-dc-cv'>" + E(x.TenGoi || "(chưa đặt tên)") + (ro ? "" : "<select class='q3-o q3-dc-gan' data-k='dc-gan' aria-label='Gắn vào dòng hợp đồng'><option value=''>Gắn vào dòng HĐ…</option>" +
                        k.hang.map(function (hh) { return "<option value='" + E(hh.r.Id) + "'>" + (hh.hd >= 0 && k.dsHd.length > 1 ? "HĐ " + LA_[hh.hd] + " · " : "") + E(tenMa(hh.ma)) + " › " + E(hh.r.NoiDung || "") + "</option>"; }).join("") + "</select>") + "</td>" +
                        "<td></td><td class='q3-so'>" + (so(x.KhoiLuong) != null ? fs(so(x.KhoiLuong)) + " <small>" + E(x.DVT || "") + "</small>" : "–") + "</td><td></td><td class='q3-so'>0</td><td class='q3-so'>" + tr(so(x.ChiPhi) || 0) + "</td><td class='q3-so q3-am'>" + tr(-(so(x.ChiPhi) || 0)) + "</td><td></td><td>" + (x.DenNgay ? ddmm(x.DenNgay) : "–") + "</td><td><span class='q3-chip warn'>Ngoài hợp đồng</span></td></tr>";
                });
            }
            h += "</tbody><tfoot><tr class='q3-tongcong'><td>Tổng cộng</td><td></td><td></td><td class='q3-so'>" + pc(tPhu, tGt) + "</td><td class='q3-so'><b>" + tr(tGt) + "</b></td><td class='q3-so'><b>" + tr(tCp) + "</b></td><td class='q3-so" + (lai < 0 ? " q3-am" : "") + "'><b>" + tr(lai) + "</b> · " + pc(lai, tGt) + "</td><td class='q3-so'>" + (coTran ? tr(tTran) : "–") + "</td><td></td><td></td></tr></tfoot></table></div>";
            if (k.dot.length) {
                h += "<h4 class='q3-dc-tieude'><i class='far fa-calendar-alt' aria-hidden='true'></i> Mốc đợt nghiệm thu / thanh toán ↔ tiến độ kế hoạch</h4><div class='q3-cuon'><table class='q3-bang'><thead><tr><th>Đợt</th>" + (k.dsHd.length > 1 ? "<th>Hợp đồng</th>" : "") + "<th class='q3-so'>Tỷ lệ</th><th>Ngày dự kiến</th><th>Kế hoạch xong</th><th>Đối chiếu</th></tr></thead><tbody>" +
                    k.dot.map(function (d) { return "<tr><td>" + E(d.d.TenDot || "") + (d.d.DaThu ? " <span class='q3-chip ok'>Đã thu / đề nghị</span>" : "") + "</td>" + (k.dsHd.length > 1 ? "<td>HĐ " + (LA_[d.hd] || "–") + "</td>" : "") + "<td class='q3-so'>" + fs(d.d.TyLe) + "%</td><td>" + (d.ngay ? ddmm(d.ngay) : "–") + "</td><td>" + (d.den ? ddmm(d.den) : "–") + "</td><td><span class='q3-chip " + d.tt[0] + "'>" + d.tt[1] + "</span></td></tr>"; }).join("") +
                    "</tbody></table></div><p class='q3-ghi'><i class='far fa-info-circle'></i> «Kế hoạch xong» = ngày xong muộn nhất của các công việc kế hoạch ứng với khối lượng của đợt. Khối lượng giao nộp từng đợt là căn cứ «Kế hoạch giao nộp» trong văn bản kế hoạch triển khai.</p>";
            }
            return h + "</div>";
        }
        function taoTuBangGia() {
            if (!st.bg) return bao("Đang tải Bảng giá — thử lại sau giây lát.", true);
            tuChotDuToan();
            var k = doiChieu(st.bg), them = 0, bo = 0;
            k.hang.forEach(function (h) {
                if (h.kh.length) return;
                var c = cha().filter(function (x) { return maCua(x) === h.ma && h.ma; })[0];
                if (c && !cuaCha(c.Id).length && (so(c.ChiPhi) || so(c.KhoiLuong))) { bo++; return; }   // hạng mục đang tự mang số liệu → không chèn con kẻo mất số
                if (!c) { c = { Id: uid(), ChaId: null, TenGoi: tenMa(h.ma), DVT: "", MaDichVu: h.ma || null, TuNgay: st.da.BatDau || "", DenNgay: st.da.KetThuc || "" }; st.dong.push(c); }
                st.dong.push({ Id: uid(), ChaId: c.Id, TenGoi: h.r.NoiDung, DVT: h.r.DVT, KhoiLuong: so(h.r.SoLuong), CongViecId: h.r.CongViecId || null, HangMucHdId: h.r.Id, TuNgay: st.da.BatDau || "", DenNgay: st.da.KetThuc || "" }); them++;
            });
            if (them) sua(); ve();
            bao(them ? "Đã thêm " + them + " công việc theo Bảng giá (khối lượng = hợp đồng) — nhập năng suất, nhân sự, chi phí rồi Lưu." + (bo ? " Bỏ qua " + bo + " dòng vì hạng mục đang tự mang số liệu." : "") : bo ? "Bỏ qua " + bo + " dòng vì hạng mục đang tự mang số liệu (thêm công việc con bằng tay)." : "Mọi dòng Bảng giá đã có kế hoạch.", !them && !!bo);
        }
        /* 15/12: Giá trị thu được (EVM) + đường cong S — cách các công ty lớn (PMI / SAP PS / Primavera) đo dự án tại một thời điểm.
           PV = chi phí kế hoạch phải xong đến hôm nay (chia đều theo ngày từng công việc), EV = chi phí kế hoạch × % tiến độ,
           AC = chi phí thực tế đã ghi nhận (kể cả chưa chi). SPI = EV/PV (tiến độ), CPI = EV/AC (chi phí), EAC = ngân sách ÷ CPI. Chỉ đọc. */
        function pvDen(x, ngay) {
            var c = so(x.ChiPhi) || 0; if (!c || !x.TuNgay || !x.DenNgay) return 0;
            if (ngay < x.TuNgay) return 0; if (ngay >= x.DenNgay) return c;
            var n = soNgay(x.TuNgay, x.DenNgay) || 1, d = soNgay(x.TuNgay, ngay) || 0; return c * Math.min(1, d / n);
        }
        function evm() {
            var hn = iso(new Date()), ds = st.dong.filter(la), r = { bac: 0, pv: 0, ev: 0, ac: 0, thieuNgay: 0 };
            ds.forEach(function (x) { var c = so(x.ChiPhi) || 0; r.bac += c; r.pv += pvDen(x, hn); r.ev += c * (tienDo(x) || 0) / 100; if (c && (!x.TuNgay || !x.DenNgay)) r.thieuNgay++; });
            var ct = chiTong(); r.ac = ct.tt + ct.cho;
            r.spi = r.pv ? r.ev / r.pv : null; r.cpi = r.ac ? r.ev / r.ac : null; r.eac = !r.ac ? null : r.cpi ? r.bac / r.cpi : r.ac + (r.bac - r.ev);   // chưa có EV: thực tế + phần còn lại theo kế hoạch
            return r;
        }
        function veEvm() {
            var t = tongHop(), r = evm(); if (!r.bac) return "";
            var chiSo = function (v, ten, tot, xau) {
                if (v == null) return "<div class='q3-evm-o'><span>" + ten + "</span><b>–</b><small>chưa đủ số liệu" + (ctx.coKh && !khoa() && ctx.id() ? " · <button type='button' class='q3-ks-den' data-k='td-mo'>khai % tiến độ</button>" : "") + "</small></div>";
                var lop = v >= 1 ? "q3-tot" : v >= 0.9 ? "q3-canh" : "q3-loi";
                return "<div class='q3-evm-o " + lop + "'><span>" + ten + "</span><b>" + fs(v, 2) + "</b><small>" + (v >= 1 ? tot : xau) + "</small></div>";
            };
            var h = "<section class='q3-evm'><h6><i class='far fa-analytics' aria-hidden='true'></i>Giá trị thu được (EVM) — đến hôm nay " + ddmm(iso(new Date())) + "</h6><div class='q3-evm-dai'>" +
                "<div class='q3-evm-o'><span>Ngân sách (BAC)</span><b>" + tr(r.bac) + "</b><small>trđ kế hoạch</small></div>" +
                "<div class='q3-evm-o'><span>Kế hoạch đến nay (PV)</span><b>" + tr(r.pv) + "</b><small>" + fs(r.pv / r.bac * 100, 0) + "% ngân sách</small></div>" +
                "<div class='q3-evm-o'><span>Đã làm được (EV)</span><b>" + tr(r.ev) + "</b><small>" + fs(r.ev / r.bac * 100, 0) + "% ngân sách</small></div>" +
                "<div class='q3-evm-o'><span>Thực tế đã chi (AC)</span><b>" + tr(r.ac) + "</b><small>gồm khoản chưa chi</small></div>" +
                chiSo(r.spi, "Chỉ số tiến độ (SPI)", "đúng / nhanh hơn kế hoạch", "chậm hơn kế hoạch") +
                chiSo(r.cpi, "Chỉ số chi phí (CPI)", "trong ngân sách", "tốn hơn giá trị làm được") +
                "<div class='q3-evm-o" + (r.eac && r.eac > r.bac ? " q3-loi" : "") + "'><span>Dự báo khi xong (EAC)</span><b>" + (r.eac ? tr(r.eac) : "–") + "</b><small>" + (r.eac ? (r.eac > r.bac ? "vượt " + tr(r.eac - r.bac) + " trđ" : "trong ngân sách") : "chưa có chi thực tế") + "</small></div>" +
                "</div>" + veDuongS(t, r) +
                (r.thieuNgay ? "<p class='q3-ghi q3-canh'><i class='far fa-exclamation-triangle' aria-hidden='true'></i> " + r.thieuNgay + " công việc có chi phí nhưng thiếu ngày — chưa tính vào PV.</p>" : "") +
                "<p class='q3-ghi'><i class='far fa-info-circle' aria-hidden='true'></i> SPI / CPI ≥ 1 là tốt; dưới 0,9 cần xem lại. EV lấy % tiến độ theo khối lượng đã làm của từng công việc.</p></section>";
            return h;
        }
        function veDuongS(t, r) {   // đường cong S: PV luỹ kế theo tuần (kế hoạch hiện tại) + mốc (bản chốt gần nhất) + điểm EV / AC hôm nay
            if (!t.tu || !t.den) return "";
            var mp = pbMoi("DIEUCHINH") || pbMoi("GOC") || pbMoi("DUTOAN"), md = mp ? (mp.Dong || []).filter(function (y) { return y.ChaId; }) : [];
            var hn = iso(new Date()), a = dn(t.tu), b = dn(t.den), diem = [];
            for (var d = new Date(a); d <= b; d.setDate(d.getDate() + 7)) diem.push(iso(d)); if (diem[diem.length - 1] !== t.den) diem.push(t.den);
            var ds = st.dong.filter(la), pv = diem.map(function (n) { var v = 0; ds.forEach(function (x) { v += pvDen(x, n); }); return v; });
            var mc = md.length ? diem.map(function (n) { var v = 0; md.forEach(function (y) { v += pvDen({ ChiPhi: y.ChiPhi, TuNgay: y.TuNgay && String(y.TuNgay).slice(0, 10), DenNgay: y.DenNgay && String(y.DenNgay).slice(0, 10) }, n); }); return v; }) : null;
            var max = Math.max.apply(null, pv.concat(mc || []).concat([r.ac, r.ev, 1])), W = 600, H = 180, n = Math.max(1, (b - a) / 864e5);
            var X = function (ngay) { return Math.max(0, Math.min(W, (dn(ngay) - a) / 864e5 / n * W)); }, Y = function (v) { return H - v / max * (H - 10); };
            var duong = function (vs) { return vs.map(function (v, i) { return (i ? "L" : "M") + X(diem[i]).toFixed(1) + " " + Y(v).toFixed(1); }).join(" "); };
            var svg = "<svg class='q3-scurve' viewBox='-4 0 " + (W + 8) + " " + (H + 4) + "' preserveAspectRatio='none' role='img' aria-label='Đường cong S chi phí kế hoạch luỹ kế'>" +
                (mc ? "<path class='moc' d='" + duong(mc) + "'/>" : "") + "<path class='pv' d='" + duong(pv) + "'/>";
            if (hn >= t.tu && hn <= t.den) { var xh = X(hn); svg += "<line class='nay' x1='" + xh + "' x2='" + xh + "' y1='0' y2='" + H + "'/><circle class='ev' cx='" + xh + "' cy='" + Y(r.ev) + "' r='5'/><circle class='ac' cx='" + xh + "' cy='" + Y(r.ac) + "' r='5'/>"; }
            svg += "</svg>";
            return "<div class='q3-scurve-khung'><div class='q3-g-chu'><span><i class='q3-g-mau'></i>Kế hoạch luỹ kế (PV)</span>" + (mc ? "<span><i class='q3-g-mau moc'></i>" + E(mp.Loai === "GOC" ? "Kế hoạch gốc" : mp.Ten) + "</span>" : "") +
                "<span><i class='q3-evm-cham ev'></i>Đã làm được (EV)</span><span><i class='q3-evm-cham ac'></i>Thực tế đã chi (AC)</span></div>" + svg +
                "<div class='q3-scurve-truc'><span>" + ddmm(t.tu) + "</span><span>" + tr(max) + " trđ</span><span>" + ddmm(t.den) + "</span></div></div>";
        }
        function veTongHopCp() {
            var t = tongHop(), all = t.cp;
            var dauEvm = veEvm();
            var h = dauEvm + "<table class='q3-bang'><thead><tr><th>Hạng mục</th><th class='q3-so'>Số công việc</th><th class='q3-so'>Chi phí KH (trđ)</th><th class='q3-so'>Tỷ trọng</th></tr></thead><tbody>";
            cha().forEach(function (c) { var g = gop(c), cp = cuaCha(c.Id).length ? g.ChiPhi : (so(c.ChiPhi) || 0); h += "<tr><td>" + E(c.TenGoi) + "</td><td class='q3-so'>" + cuaCha(c.Id).length + "</td><td class='q3-so'>" + tr(cp) + "</td><td class='q3-so'>" + (all ? fs(cp / all * 100) + "%" : "") + "</td></tr>"; });
            return h + "</tbody><tfoot><tr><td>Tổng chi phí kế hoạch thực hiện</td><td></td><td class='q3-so'><b>" + tr(all) + "</b></td><td class='q3-so'>100%</td></tr></tfoot></table>" +
                "<p class='q3-ghi'><i class='far fa-info-circle'></i> Lưu thẳng vào «Lập kế hoạch kinh phí»" + (st.kh ? " (phiên bản " + E(st.kh.PhienBan) + ")" : "") + " và «Ghi nhận chi phí» — không qua bước duyệt." +
                (st.kh && st.kh.SoDongKhac ? " Kế hoạch kinh phí còn " + fs(st.kh.SoDongKhac, 0) + " dòng lập ở màn Lập kế hoạch kinh phí (" + tr(st.kh.DongKhac) + " trđ)." : "") + "</p>";
        }
        function veNguonLuc() {
            var t = tongHop(); if (!t.tu || !t.den) return veTaiNguoi() + "<p class='q3-rong'>Nhập ngày cho công việc để xem nguồn lực theo tuần.</p>";
            var a = dn(t.tu), b = dn(t.den), tuan = [], d = new Date(a); d.setDate(d.getDate() - ((d.getDay() + 6) % 7));
            while (d <= b) { var e2 = new Date(d); e2.setDate(e2.getDate() + 6); var ns = 0, mm = 0, s = iso(d), e = iso(e2);
                st.dong.filter(la).forEach(function (x) { if (x.TuNgay && x.DenNgay && x.TuNgay <= e && x.DenNgay >= s) { ns += so(x.NhanSu) || 0; mm += so(x.MayMoc) || 0; } });
                tuan.push({ s: s, ns: ns, mm: mm }); d.setDate(d.getDate() + 7); }
            var max = Math.max.apply(null, tuan.map(function (x) { return x.ns; }).concat([1]));
            var h = "<div class='q3-nl'>" + tuan.map(function (x) { return "<div title='Tuần " + ddmm(x.s) + ": " + x.ns + " người, " + x.mm + " máy'><i style='height:" + (x.ns / max * 100) + "%'></i><small>" + ddmm(x.s).slice(0, 5) + "</small><b>" + x.ns + "</b></div>"; }).join("") + "</div>";
            h += "<table class='q3-bang'><thead><tr><th>Công việc</th><th class='q3-so'>Nhân sự</th><th class='q3-so'>Máy móc</th><th>Từ – đến</th><th class='q3-so'>Ngày công</th></tr></thead><tbody>";
            st.dong.filter(la).forEach(function (x) { var n = soLV(x.TuNgay, x.DenNgay); h += "<tr><td>" + E(x.TenGoi) + "</td><td class='q3-so'>" + fs(so(x.NhanSu), 0) + "</td><td class='q3-so'>" + fs(so(x.MayMoc), 0) + "</td><td>" + ddmm(x.TuNgay) + " – " + ddmm(x.DenNgay) + "</td><td class='q3-so'>" + (n && so(x.NhanSu) ? fs(n * so(x.NhanSu), 0) : "") + "</td></tr>"; });
            return veTaiNguoi() + h + "</tbody></table><p class='q3-ghi'>Biểu đồ: tổng nhân sự cần theo tuần (công việc chồng thời gian cộng dồn).</p>";
        }
        // 15/12 «Sổ rủi ro & vấn đề» (risk / issue register kiểu PMI): rủi ro = chưa xảy ra (khả năng × ảnh hưởng 1–5), vấn đề = đã xảy ra;
        // ma trận 5×5, quá hạn xử lý lên đầu, gắn công việc kế hoạch. Lưu ngay từng mục (khth-pb-ghi RUIRO / RUIROXOA), nhật ký + phục hồi ở SQL.
        var RR_MUC = ["", "Rất thấp", "Thấp", "Trung bình", "Cao", "Rất cao"], RR_TT = { MO: "Mới", DANGXL: "Đang xử lý", DONG: "Đã đóng" };
        function rrDs() { return (st.pb && st.pb.RuiRo) || []; }
        function rrDiem(r) { return (r.Loai === "VANDE" ? 5 : +r.KhaNang || 1) * (+r.AnhHuong || 1); }
        function rrMuc(r) { var d = r.Loai === "VANDE" ? (+r.AnhHuong >= 4 ? 15 : +r.AnhHuong === 3 ? 8 : 1) : rrDiem(r); return d >= 15 ? "cao" : d >= 8 ? "tb" : "thap"; }
        function rrQuaHan(r) { return r.TrangThai !== "DONG" && r.HanXuLy && r.HanXuLy < iso(new Date()); }
        function rrSuaDuoc() { return ctx.coKh && !khoa() && !!ctx.id(); }
        function rrNguoi() { var d = $("#NguoiChuTriId").data("kendoDropDownList"); return d ? (d.dataSource.data() || []).filter(function (x) { return x.Value; }).map(function (x) { return { v: String(x.Value), t: x.Text }; }) : []; }
        function rrTenDong(id) { var x = st.dong.filter(function (y) { return y.Id === id; })[0]; return x ? x.TenGoi : ""; }
        function veRrForm() {
            var r = st.rrSua; if (!r) return "";
            var vd = r.Loai === "VANDE", ng = rrNguoi(), sel = function (f, ds, v) { return "<select class='q3-o' data-rf='" + f + "'>" + ds.map(function (o) { return "<option value='" + E(o[0]) + "'" + (String(v == null ? "" : v) === String(o[0]) ? " selected" : "") + ">" + E(o[1]) + "</option>"; }).join("") + "</select>"; };
            var muc = [1, 2, 3, 4, 5].map(function (i) { return [i, i + " · " + RR_MUC[i]]; });
            if (r.NguoiPhuTrachId && !ng.some(function (o) { return o.v.toLowerCase() === String(r.NguoiPhuTrachId).toLowerCase(); })) ng.unshift({ v: r.NguoiPhuTrachId, t: r.NguoiPhuTrach || "(người đã chọn)" });
            var dsCv = st.dong.filter(la).map(function (y) { return [y.Id, y.TenGoi]; });
            var o = function (nhan, html, rong) { return "<label class='q3-rr-o" + (rong ? " rong" : "") + "'><span>" + nhan + "</span>" + html + "</label>"; };
            return "<div class='q3-rr-form' role='dialog' aria-label='" + (r.Id ? "Sửa" : "Thêm") + " " + (vd ? "vấn đề" : "rủi ro") + "'>" +
                "<div class='q3-rr-dau'><b><i class='far fa-" + (vd ? "fire" : "exclamation-triangle") + "' aria-hidden='true'></i>" + (r.Id ? "Sửa " : "Thêm ") + (vd ? "vấn đề" : "rủi ro") + "</b>" +
                "<button type='button' class='q3-pt-dong' data-k='rr-huy' title='Đóng (Esc)' aria-label='Đóng'><i class='far fa-times'></i></button></div>" +
                "<div class='q3-rr-luoi'>" +
                o("Tên " + (vd ? "vấn đề" : "rủi ro") + " *", "<input class='q3-o' data-rf='TieuDe' maxlength='300' value='" + E(r.TieuDe || "") + "' placeholder='VD: Chủ đầu tư chậm bàn giao hồ sơ'>", 1) +
                o("Loại", sel("Loai", [["RUIRO", "Rủi ro — chưa xảy ra"], ["VANDE", "Vấn đề — đã xảy ra"]], r.Loai)) +
                (vd ? "" : o("Khả năng xảy ra", sel("KhaNang", muc, r.KhaNang || 3))) +
                o("Mức ảnh hưởng", sel("AnhHuong", muc, r.AnhHuong || 3)) +
                o("Người phụ trách", sel("NguoiPhuTrachId", [["", "— Chưa giao —"]].concat(ng.map(function (x) { return [x.v, x.t]; })), r.NguoiPhuTrachId || "")) +
                o("Hạn xử lý", "<input type='date' class='q3-o' data-rf='HanXuLy' value='" + E(r.HanXuLy || "") + "'>") +
                o("Gắn công việc", sel("DongId", [["", "— Cả dự án —"]].concat(dsCv), r.DongId || "")) +
                o("Trạng thái", sel("TrangThai", [["MO", "Mới"], ["DANGXL", "Đang xử lý"], ["DONG", "Đã đóng"]], r.TrangThai || "MO")) +
                o("Mô tả / nguyên nhân", "<textarea class='q3-o' data-rf='MoTa' rows='2' maxlength='2000'>" + E(r.MoTa || "") + "</textarea>", 1) +
                o(vd ? "Cách khắc phục" : "Phương án phòng ngừa / ứng phó", "<textarea class='q3-o' data-rf='PhuongAn' rows='2' maxlength='2000'>" + E(r.PhuongAn || "") + "</textarea>", 1) +
                (r.TrangThai === "DONG" ? o("Kết quả xử lý *", "<textarea class='q3-o' data-rf='KetQua' rows='2' maxlength='1000' placeholder='Bắt buộc khi đóng'>" + E(r.KetQua || "") + "</textarea>", 1) : "") +
                "</div><div class='q3-rr-nut'>" +
                (r.Id ? (st.rrXoa ? "<span class='q3-rr-xoa'><input class='q3-o' data-k='rr-lydo' maxlength='500' placeholder='Lý do xoá (bắt buộc)'><button type='button' class='btn btn-light q3-nut q3-loi' data-k='rr-xoa-ok'>Xoá</button></span>"
                                   : "<button type='button' class='btn btn-light q3-nut' data-k='rr-xoa'><i class='far fa-trash-alt' aria-hidden='true'></i>Xoá</button>") : "") +
                "<span class='q3-rr-gian'></span><button type='button' class='btn btn-light q3-nut' data-k='rr-huy'>Huỷ</button>" +
                "<button type='button' class='btn btn-primary q3-nut' data-k='rr-luu'><i class='far fa-save' aria-hidden='true'></i>Lưu</button></div></div>";
        }
        function veRuiRo() {
            if (!ctx.id()) return "<div class='q3-rong'>Lưu Thông tin chung của dự án trước.</div>";
            if (!st.pb) return "<div class='q3-rong'><i class='fas fa-circle-notch fa-spin'></i> Đang tải sổ rủi ro…</div>";
            var ds = rrDs(), mo = ds.filter(function (r) { return r.TrangThai !== "DONG"; }), sua_ = rrSuaDuoc(), loc = st.rrLoc || "mo";
            var cao = mo.filter(function (r) { return rrMuc(r) === "cao"; }).length, vd = mo.filter(function (r) { return r.Loai === "VANDE"; }).length, qh = mo.filter(rrQuaHan).length;
            var the = function (k, ic, ten, so, cls) { return "<button type='button' class='q3-rr-the " + (cls || "") + (loc === k ? " on" : "") + "' data-k='rr-loc' data-loc='" + k + "'><i class='far fa-" + ic + "' aria-hidden='true'></i><span>" + ten + "</span><b>" + so + "</b></button>"; };
            var h = "<div class='q3-rr'><div class='q3-rr-thes'>" + the("mo", "folder-open", "Đang mở", mo.length) + the("cao", "radiation", "Mức cao", cao, cao ? "q3-loi" : "") +
                the("vande", "fire", "Vấn đề đã xảy ra", vd, vd ? "q3-canh" : "") + the("quahan", "alarm-clock", "Quá hạn xử lý", qh, qh ? "q3-loi" : "") + the("dong", "check-circle", "Đã đóng", ds.length - mo.length) + "</div>";
            // ma trận 5×5 rủi ro đang mở (khả năng ↑ × ảnh hưởng →)
            var mt = "<div class='q3-rr-mt' role='table' aria-label='Ma trận rủi ro đang mở'><div class='q3-rr-mt-truc'>Khả năng ↑</div><div class='q3-rr-mt-luoi'>";
            for (var kn = 5; kn >= 1; kn--) for (var ah = 1; ah <= 5; ah++) {
                var n = mo.filter(function (r) { return r.Loai === "RUIRO" && +r.KhaNang === kn && +r.AnhHuong === ah; }).length, d = kn * ah, k = "o" + kn + ah;
                mt += "<button type='button' class='q3-rr-o5 " + (d >= 15 ? "cao" : d >= 8 ? "tb" : "thap") + (loc === k ? " on" : "") + "' data-k='rr-loc' data-loc='" + k + "' title='Khả năng " + RR_MUC[kn] + " × Ảnh hưởng " + RR_MUC[ah] + " (điểm " + d + ")'" + (n ? "" : " disabled") + ">" + (n || "") + "</button>";
            }
            mt += "</div><div class='q3-rr-mt-ngang'>Ảnh hưởng →</div></div>";
            var tim = function (r) {
                if (loc === "mo") return r.TrangThai !== "DONG"; if (loc === "dong") return r.TrangThai === "DONG"; if (loc === "cao") return r.TrangThai !== "DONG" && rrMuc(r) === "cao";
                if (loc === "vande") return r.TrangThai !== "DONG" && r.Loai === "VANDE"; if (loc === "quahan") return rrQuaHan(r);
                return r.TrangThai !== "DONG" && r.Loai === "RUIRO" && "o" + r.KhaNang + r.AnhHuong === loc;
            };
            var dl = ds.filter(tim).sort(function (a, b) { return (rrQuaHan(b) - rrQuaHan(a)) || (rrDiem(b) - rrDiem(a)); });
            h += "<div class='q3-rr-giua'>" + mt + "<div class='q3-rr-cot'>" +
                (sua_ ? "<div class='q3-rr-them'><input class='q3-o q3-rr-nhanh' maxlength='300' placeholder='Nhập rủi ro mới rồi Enter…' title='Thêm nhanh: mặc định khả năng 3 × ảnh hưởng 3 — bấm vào dòng để chấm lại mức, giao người' aria-label='Thêm nhanh rủi ro'>" +
                        "<button type='button' class='btn btn-light q3-nut' data-k='rr-moi' data-loai='RUIRO'><i class='far fa-plus' aria-hidden='true'></i>Rủi ro</button>" +
                        "<button type='button' class='btn btn-light q3-nut' data-k='rr-moi' data-loai='VANDE'><i class='far fa-plus' aria-hidden='true'></i>Vấn đề</button></div>"
                      : "<p class='q3-ghi'>Chỉ xem — người chủ trì / quản lý dự án mới thêm, sửa được.</p>") +
                veRrForm() + "</div></div>";
            if (!dl.length) h += "<div class='q3-rong'>" + (ds.length ? "Không có mục nào theo bộ lọc này." : "Chưa có rủi ro / vấn đề nào — nhập ở ô trên để bắt đầu.") + "</div>";
            else h += "<div class='q3-rr-bangcuon'><table class='q3-rr-bang'><thead><tr><th>Mức</th><th>Tên</th><th>Phương án</th><th>Phụ trách</th><th>Hạn</th><th>Trạng thái</th>" + (sua_ ? "<th class='q3-rr-tt'></th>" : "") + "</tr></thead><tbody>" +
                dl.map(function (r) {
                    var m = rrMuc(r), qh_ = rrQuaHan(r), cv = r.DongId ? rrTenDong(r.DongId) : "";
                    return "<tr data-rr='" + E(r.Id) + "'" + (sua_ ? " class='q3-rr-dong' tabindex='0' title='Bấm để sửa'" : "") + "><td><span class='q3-rr-muc " + m + "' title='" + (r.Loai === "VANDE" ? "Vấn đề · ảnh hưởng " + r.AnhHuong : "Khả năng " + r.KhaNang + " × ảnh hưởng " + r.AnhHuong) + "'>" + (r.Loai === "VANDE" ? "<i class='fas fa-fire' aria-hidden='true'></i>" : rrDiem(r)) + "</span></td>" +
                        "<td><b>" + E(r.TieuDe) + "</b>" + (cv ? "<small class='q3-rr-cv'><i class='far fa-link' aria-hidden='true'></i>" + E(cv) + "</small>" : "") + (r.MoTa ? "<small>" + E(r.MoTa) + "</small>" : "") + "</td>" +
                        "<td>" + E(r.TrangThai === "DONG" ? (r.KetQua || "") : (r.PhuongAn || "")) + (r.TrangThai !== "DONG" && !r.PhuongAn ? "<small class='q3-rr-thieu'>Chưa có phương án</small>" : "") + "</td>" +
                        "<td>" + (r.NguoiPhuTrach ? E(r.NguoiPhuTrach) : "<small class='q3-rr-thieu'>Chưa giao</small>") + "</td>" +
                        "<td class='" + (qh_ ? "q3-loi" : "") + "'>" + (r.HanXuLy ? ddmm(r.HanXuLy) + (qh_ ? "<small>Quá hạn " + (soNgay(r.HanXuLy, iso(new Date())) - 1) + " ngày</small>" : "") : "–") + "</td>" +
                        "<td><span class='q3-rr-tt-nhan " + r.TrangThai.toLowerCase() + "'>" + RR_TT[r.TrangThai] + "</span></td>" +
                        (sua_ ? "<td class='q3-rr-tt'>" + (r.TrangThai !== "DONG" ? "<button type='button' class='btn btn-light q3-nut' data-k='rr-dong' title='Đóng mục — ghi kết quả xử lý'><i class='far fa-check' aria-hidden='true'></i>Đóng</button>" : "") + "</td>" : "") + "</tr>";
                }).join("") + "</tbody></table></div>";
            return h + "</div>";
        }
        function luuRr() {
            var r = st.rrSua; if (!r) return;
            var d = { Id: r.Id || null, Loai: r.Loai, TieuDe: $.trim(r.TieuDe || ""), MoTa: r.MoTa || null, KhaNang: r.Loai === "VANDE" ? null : +(r.KhaNang || 3), AnhHuong: +(r.AnhHuong || 3),
                      PhuongAn: r.PhuongAn || null, NguoiPhuTrachId: r.NguoiPhuTrachId || null, HanXuLy: r.HanXuLy || null, TrangThai: r.TrangThai || "MO", KetQua: r.KetQua || null, DongId: r.DongId || null };
            if (!d.TieuDe) { bao("Nhập tên " + (d.Loai === "VANDE" ? "vấn đề." : "rủi ro."), true); $p.find("[data-rf='TieuDe']").trigger("focus"); return; }
            if (d.TrangThai === "DONG" && !$.trim(d.KetQua || "")) { bao("Đóng mục cần ghi kết quả xử lý.", true); $p.find("[data-rf='KetQua']").trigger("focus"); return; }
            ghiRr("RUIRO", d, null, "Đã lưu " + (d.Loai === "VANDE" ? "vấn đề." : "rủi ro."));
        }
        function ghiRr(lenh, d, id, tb) {
            if (st.rrDang) return; st.rrDang = 1;
            return goi("khth-pb-ghi", { DuAnId: ctx.id(), Lenh: lenh, Id: id, DanhSach: JSON.stringify(d) })
                .done(function (r) { st.pb = r || st.pb; st.rrSua = null; st.rrXoa = false; ve(); bao(tb); }).fail(function (m) { bao(m, true); })
                .always(function () { st.rrDang = 0; });
        }
        function veBen() {
            var t = tongHop(), n = t.nhom;
            // 15/12 (chủ dự án «giao diện xấu quá»): làm lại 3 khung — số lớn + thanh chia đoạn + dòng trắng bấm được; bỏ đồng hồ nửa vòng, nền cam / hồng, gạch chân chấm
            var doan = [["Hoàn thành", n.xong, "xong"], ["Đang làm", n.dang, "dang"], ["Sắp tới", n.sap, "sap"], ["Chưa làm", n.chua, "chua"]];
            var h = "<section class='q3-ben-kh q3b'><h6>Tiến độ</h6><div class='q3b-so'><b>" + fs(t.td, 0) + "%</b><span>hoàn thành · " + (n.xong + n.dang + n.sap + n.chua) + " công việc</span></div>" +
                "<div class='q3b-thanh' role='img' aria-label='" + doan.map(function (d) { return d[0] + " " + d[1] + " việc"; }).join(", ") + "'>" + (t.td > 0 ? "<i class='dang' style='width:" + Math.min(100, t.td) + "%'></i>" : "") + "</div>" +
                "<ul class='q3b-chu'>" + doan.map(function (d) { return "<li class='" + d[2] + (d[1] ? "" : " khong") + "'><i></i>" + d[0] + "<b>" + d[1] + "</b></li>"; }).join("") + "</ul></section>";
            var dk = 0;
            // 12/12 khuya: «Tổng hợp chi phí kế hoạch» theo ảnh mẫu — ngân sách = Σ C_DT định mức (dinhmuc-hd TongC); chưa có định mức → chỉ mức khoán (q3-khoan)
            var cpTong = t.cp + dk, ng = st.ngan, trong = ng == null ? cpTong : Math.min(cpTong, ng), vuot = ng == null ? 0 : Math.max(0, cpTong - ng), du = ng == null ? null : Math.max(0, ng - cpTong);
            h += "<section class='q3-ben-kh q3b'><h6>Chi phí kế hoạch" + (st.coNl ? " <small>(gắn công việc)</small>" : "") + "</h6><div class='q3b-so" + (vuot > 0 ? " bad" : "") + "'><b>" + tr(cpTong) + "</b><span>trđ" + (ng != null ? " / ngân sách " + tr(ng) + " trđ" : "") + "</span></div>" +
                (ng != null ? "<div class='q3b-thanh'><i class='" + (vuot > 0 ? "vuot" : "dang") + "' style='flex:" + (trong || 0) + "'></i>" + (vuot > 0 || du ? "<i class='" + (vuot > 0 ? "vuot2" : "chua") + "' style='flex:" + (vuot > 0 ? vuot : du) + "'></i>" : "") + "</div>" +
                    "<p class='q3b-phu" + (vuot > 0 ? " bad" : "") + "'>" + (vuot > 0 ? "Vượt ngân sách " + tr(vuot) + " trđ" : "Còn " + tr(du || 0) + " trđ trong ngân sách") + "</p>"
                    : "<p class='q3b-phu'>Chưa có ngân sách định mức để so</p>") + "</section>";
            var rMo = rrDs().filter(function (r) { return r.TrangThai !== "DONG"; }), rCao = rMo.filter(function (r) { return rrMuc(r) === "cao"; }).length, rQh = rMo.filter(rrQuaHan).length;
            if (rMo.length) h += "<section class='q3-ben-kh q3b'><h6>Rủi ro &amp; vấn đề <span class='q3b-dem'>" + rMo.length + "</span></h6><ul class='q3b-ds'><li><button type='button' class='q3b-dong' data-con='rr'><i class='" + (rCao || rQh ? "fas fa-exclamation-circle bad" : "far fa-list-ul") + "' aria-hidden='true'></i>" +
                "<span><b>Sổ rủi ro</b><small>" + (rCao || rQh ? [rCao ? rCao + " mức cao" : "", rQh ? rQh + " quá hạn xử lý" : ""].filter(Boolean).join(" · ") : "Không có mục mức cao / quá hạn") + "</small></span><i class='far fa-chevron-right q3b-mui' aria-hidden='true'></i></button></li></ul></section>";
            // 15/12 (chủ dự án «có dư hay không? không có thì bỏ hoặc nâng cấp»): gộp «Trợ lý kế hoạch» + «Cảnh báo & kiểm soát» thành MỘT khối —
            // cùng nguồn kiemTra() với khung «✨ Trợ lý AI» (đã gồm canhBaoDs), 4 dòng theo nhóm, bấm dòng mở đúng tab con, nút mở Trợ lý AI.
            var tk = kiemTra(), cb = tk.ds, nb = cb.filter(function (q) { return q.muc === "bad"; }).length;
            // 15/12 (chủ dự án «mục này cần ko»): bỏ «Xem n cảnh báo chi tiết» (trùng 4 dòng) — nội dung từng cảnh báo vào chú thích dòng; cảnh báo không thuộc nhóm nào → dòng «Khác»
            var daNhom = {};
            var nhom = function (f) { var a = cb.filter(function (q, i) { if (daNhom[i] || !f(q)) return false; daNhom[i] = 1; return true; }); return { n: a.length, bad: a.some(function (q) { return q.muc === "bad"; }), ds: a.map(function (q) { return q.nd; }) }; };
            var gTd = nhom(function (q) { return q.con === "gantt" || q.con === "td" || (q.con === "ct" && /quá hạn|sau hạn|trễ|không kịp|chưa có đủ ngày|trước ngày/.test(q.nd)); }),
                gCp = nhom(function (q) { return q.con === "cp"; }), gTt = nhom(function (q) { return q.con === "nt"; }),
                gNl = nhom(function (q) { return q.con === "nph" || q.con === "nl" || /năng suất|vượt hạng mục|thêm người|không kịp hạn với số người/.test(q.nd); });
            var tot = [], kt = function (g, ten, _, xau, con) {   // nhóm ổn gom vào một dòng cuối, chỉ nhóm cần xem mới thành dòng bấm được
                if (!g.n) { tot.push(ten.toLowerCase()); return ""; }
                return "<li><button type='button' class='q3b-dong' data-con='" + con + "' title='" + E((g.ds || []).slice(0, 8).join("\n") + ((g.ds || []).length > 8 ? "\n… và " + (g.ds.length - 8) + " cảnh báo khác" : "") + "\n(Bấm để mở)") + "'>" +
                    "<i class='fas fa-" + (g.bad ? "exclamation-circle bad" : "exclamation-triangle warn") + "' aria-hidden='true'></i><span><b>" + ten + "</b><small>" + xau(g.n) + "</small></span><i class='far fa-chevron-right q3b-mui' aria-hidden='true'></i></button></li>"; };
            var gKhac = nhom(function () { return true; });
            var cbDong = kt(vuot > 0 ? { n: 1, bad: true, ds: ["Vượt ngân sách " + tr(vuot) + " trđ"].concat(gCp.ds) } : gCp, "Chi phí", "", function (n) { return vuot > 0 ? "Vượt " + tr(vuot) + " trđ" : n + " cảnh báo"; }, "cp") +
                kt(gTd, "Tiến độ", "", function (n) { return n + " việc / mốc cần xem"; }, "gantt") +
                kt(gTt, "Thanh toán", "", function (n) { return n + " đợt cần chú ý"; }, "nt") +
                kt(gNl, "Nguồn lực", "", function (n) { return n + " việc cần xem lại"; }, "ct") +
                (gKhac.n ? kt(gKhac, "Khác", "", function (n) { return n + " cảnh báo"; }, "ct") : "");
            h += "<section class='q3-ben-kh q3b'><h6>Cần xem" + (cb.length ? " <span class='q3b-dem" + (nb ? " bad" : "") + "'>" + cb.length + "</span>" : "") + "</h6>" + (cbDong ? "<ul class='q3b-ds'>" + cbDong + "</ul>" : "") +
                (tot.length ? "<p class='q3b-phu ok'><i class='fas fa-check-circle' aria-hidden='true'></i>" + (cbDong ? "Ổn: " + tot.join(", ") : "Mọi mục đều ổn") + "</p>" : "") +
                "<button type='button' class='q3b-ai' data-q3tl><i class='far fa-magic' aria-hidden='true'></i>Tính toán &amp; đề xuất (AI)</button></section>";
            return h;
        }
        function ve() { try { veThuc(); } finally { st.nho = null; } if (st.coNl) $p.find("[data-f='ChiPhiTr']").prop("readonly", true).attr("title", "Tự cộng từ «Dự toán nguồn lực» (dòng gắn công việc này) — sửa ở đó"); }
        function veThuc() {
            xep(); ganHd(); st.nho = {};
            var con = st.con, h = veThe() + "<div class='q3-tabcon' role='tablist'>" +
                [["ct", "Kế hoạch chi tiết", "list-ul"], ["gantt", "Tiến độ (Gantt)", "chart-line"], ["nt", "Đối chiếu hợp đồng", "balance-scale"], ["cp", "Tổng hợp chi phí", "coins"], ["nl", "Nguồn lực", "users"], ["pb", "Phiên bản & so sánh", "code-branch"], ["rr", "Rủi ro & vấn đề" + (function () { var n = rrDs().filter(function (r) { return r.TrangThai !== "DONG"; }).length; return n ? " (" + n + ")" : ""; })(), "exclamation-triangle"]].map(function (x) {
                    return "<button type='button' role='tab' data-con='" + x[0] + "' aria-selected='" + (con === x[0]) + "'><i class='far fa-" + x[2] + "' aria-hidden='true'></i>" + E(x[1]) + "</button>"; }).join("") + "</div>";
            h += "<div class='q3-than'><div class='q3-chinh-cot'>" + (con === "ct" ? veLuoi() : con === "gantt" ? veGantt() : con === "nt" ? veDoiChieu() : con === "cp" ? veTongHopCp() : con === "pb" ? vePhienBan() : con === "rr" ? veRuiRo() : veNguonLuc()) + "</div><aside class='q3-ben'>" + veBen() + "</aside></div>";
            var y = $p.find(".q3-cuon-cay").scrollTop(), foc = document.activeElement && $.contains($p[0], document.activeElement) ? { id: $(document.activeElement).closest("tr").data("id"), f: $(document.activeElement).data("f") } : null;
            var gTop = ($p.find(".q3-gantt")[0] || {}).scrollTop || 0;   // Gantt cuộn dọc trong khung: vẽ lại giữ chỗ
            var gzNgay = $p.find(".q3-gantt.phong").length && st.gk0 ? [$p.find(".q3-gantt")[0].scrollLeft, st.gk0] : null;
            vaHtml($p, h); $p.find(".q3-cuon-cay").scrollTop(y || 0);
            if (st.con === "gantt" && st.gk) {   // giữ chỗ đang xem khi vẽ lại (trục có thể bắt đầu sớm / muộn hơn)
                var px = GZ[gzMuc()][1];
                if (px && gzNgay && st.gz0 === st.gz) $p.find(".q3-gantt")[0] && ($p.find(".q3-gantt")[0].scrollLeft = gzNgay[0] + Math.round((dn(gzNgay[1]) - dn(st.gk.a)) / 864e5) * px);
                else if (px && st.gz0 !== st.gz) gzCuon(st.gzNgay || iso(new Date()));
                if (gTop && $p.find(".q3-gantt")[0]) $p.find(".q3-gantt")[0].scrollTop = gTop;
                st.gk0 = st.gk.a; st.gz0 = st.gz; st.gzNgay = null; noiTheoDoi();
            }
            if (foc && foc.id) $p.find("tr[data-id='" + foc.id + "'] [data-f='" + foc.f + "']").trigger("focus");
            capChon();
            // 14/12: không nạp mô-đun khoán (sb-duan-khoan.js) — Cập nhật dự án độc lập, không nhúng chức năng khác
        }
        /* 15/12 «chọn nhiều công việc, sửa một lần» (như chọn dòng Excel / MS Project): bấm số thứ tự để chọn, Shift = cả dải, số La Mã = cả hạng mục.
           Thanh nổi dưới lưới: sửa chung · dời ngày · giao người · xoá. Chỉ đổi trong bộ nhớ như sửa ô (Ctrl+Z hoàn tác, Lưu mới ghi); riêng giao người lưu ngay như cũ. */
        function dsChon() { var c = st.chon || {}; return st.dong.filter(function (x) { return x.ChaId && c[x.Id]; }); }
        function capChon() {   // chỉ đổi lớp + thanh, không vẽ lại lưới
            var c = st.chon || {}, ds = dsChon(), $t = $p.find(".q3-chon-thanh"); if (!$t.length) return;
            $p.find(".q3-cay tr.q3-cv[data-id]").each(function () { var on = !!c[$(this).attr("data-id")]; $(this).toggleClass("q3-dachon", on).find("[data-k='chon']").attr("aria-pressed", on); });
            $p.find(".q3-cay tr.q3-hm[data-id]").each(function () { var con = cuaCha($(this).attr("data-id")); $(this).find("[data-k='chon']").attr("aria-pressed", con.length > 0 && con.every(function (y) { return c[y.Id]; })); });
            $p.find(".q3-cay").toggleClass("q3-dangchon", ds.length > 0);
            if (!ds.length) { $t.prop("hidden", true).empty(); return; }
            var nut = function (k, ic, chu, cls) { return "<button type='button' class='btn btn-light q3-nut" + (cls || "") + "' data-k='" + k + "'><i class='far fa-" + ic + "' aria-hidden='true'></i> " + chu + "</button>"; };
            $t.prop("hidden", false).html("<b>Đã chọn " + ds.length + " công việc</b>" + nut("chon-sua", "pen", "Sửa chung") + nut("chon-doi", "calendar-alt", "Dời ngày") + nut("chon-nb", "copy", "Nhân bản") +
                (nphSua() && ds.some(function (x) { return !x._moi; }) ? nut("chon-giao", "user-check", "Giao người") : "") + nut("chon-xoa", "trash-alt", "Xoá", " q3-chon-xoa") +
                "<button type='button' class='q3-ic' data-k='chon-bo' title='Bỏ chọn (Esc)' aria-label='Bỏ chọn'><i class='far fa-times'></i></button>");
        }
        function moSuaChung() {
            var ds = dsChon(); if (!ds.length || khoa() || !ctx.coKh) return;
            var o = function (f, nhan, kieu) { return "<label>" + nhan + " <input class='form-control' data-s='" + f + "' " + (kieu === "ngay" ? "type='date'" : "inputmode='decimal' placeholder='Giữ nguyên'") + "></label>"; };
            var $n = moHop("Sửa chung " + ds.length + " công việc", "<div class='q3-mau-chon q3-sc'>" + o("NhanSu", "Nhân sự") + o("MayMoc", "Máy móc") + o("NangSuat", "Năng suất (ĐV/ngày)") + o("TuNgay", "Từ ngày", "ngay") + o("DenNgay", "Đến ngày", "ngay") +
                "<label class='q3-mau-o q3-sc-rong'><input type='checkbox' data-s='tinh'> Tính lại ngày kết thúc theo khối lượng ÷ năng suất</label></div>" +
                "<div class='q3-mau-chan'><small class='q3-mo'>Ô để trống thì giữ nguyên. Chỉ đổi «Từ ngày» thì giữ số ngày của từng việc.</small><button type='button' class='btn btn-primary q3-nut' data-s='ap'><i class='far fa-check'></i> Áp dụng</button></div>");
            $n.on("click", "[data-s='ap']", function () {
                var v = function (f) { return $.trim($n.find("[data-s='" + f + "']").val() || ""); }, tu = v("TuNgay"), den = v("DenNgay"), ep = $n.find("[data-s='tinh']").prop("checked"), coSo = false, sai = null, boQua = 0;
                ["NhanSu", "MayMoc", "NangSuat"].forEach(function (f) { if (v(f) === "") return; coSo = true; var n = so(v(f)); if (n == null || isNaN(n) || n < 0) sai = sai || f; });
                if (sai) { bao("Số nhập chưa đúng — chỉ nhập số từ 0 trở lên.", true); $n.find("[data-s='" + sai + "']").trigger("focus"); return; }
                if (tu && den && den < tu) { bao("«Đến ngày» đang trước «Từ ngày».", true); return; }
                if (!coSo && !tu && !den && !ep) { bao("Chưa nhập gì để sửa.", true); return; }
                ds.forEach(function (x) {
                    ["NhanSu", "MayMoc", "NangSuat"].forEach(function (f) { if (v(f) !== "") x[f] = so(v(f)); });
                    if (tu) { var dai = x.TuNgay && x.DenNgay ? soLV(x.TuNgay, x.DenNgay) || 1 : null; x.TuNgay = den ? tu : vaoLV(tu); if (!den && dai) x.DenNgay = congLV(x.TuNgay, dai - 1); }
                    if (den) { if (x.TuNgay && den < x.TuNgay) boQua++; else x.DenNgay = den; }
                    if (ep && !den) tinhNgay(x, true);
                });
                var n = ptDs().length && (tu || den || ep) ? doiTheoPt() : 0; sua(); ve(); $n.find(".q3-dong").first().trigger("click");
                bao("Đã sửa " + ds.length + " công việc" + (boQua ? "; " + boQua + " việc bắt đầu sau «Đến ngày» nên giữ ngày kết thúc cũ" : "") + (n ? "; tự dời " + n + " việc phụ thuộc" : "") + " — bấm Lưu để ghi (Ctrl+Z hoàn tác).");
            }).on("keydown", "input", function (e) { if (e.key === "Enter") { e.preventDefault(); $n.find("[data-s='ap']").trigger("click"); } });
            $n.find("[data-s='NhanSu']").trigger("focus");
        }
        /* 15/12 «Nhân bản» công việc đã chọn (như Duplicate / fill nhiều khu vực của MS Project): chép sang hạng mục khác đang có hoặc nhiều hạng mục mới một lần
           (mỗi dòng một tên — kho A, kho B…). Công việc hạng mục đích đã có thì bỏ qua (một công việc danh mục một dòng / hạng mục). Không chép: nối Bảng giá,
           người phụ trách, tiến độ, phụ thuộc, chi thực tế. Chỉ trên màn — Lưu mới ghi, Ctrl+Z hoàn tác. */
        function moNhanBan() {
            var ds = dsChon(); if (!ds.length || khoa() || !ctx.coKh) return;
            var bd = function (t) { return (w.sbBoDau ? sbBoDau(String(t || "")) : String(t || "")).toLowerCase().trim(); };
            var trung = function (a, b) { return a.CongViecId && b.CongViecId ? HOA(a.CongViecId) === HOA(b.CongViecId) : bd(a.TenGoi) === bd(b.TenGoi); };
            var dich = cha().filter(function (h) { var co = cuaCha(h.Id); return !ds.every(function (x) { return co.some(function (y) { return trung(x, y); }); }); });
            var coNgay = ds.some(function (x) { return x.TuNgay || x.DenNgay; }), noiDuoc = ds.some(function (x) { return x.TuNgay; }) && ds.some(function (x) { return x.DenNgay; }), chiPhi = ds.reduce(function (a, x) { return a + (so(x.ChiPhi) || 0); }, 0);
            var $n = moHop("Nhân bản " + ds.length + " công việc", "<div class='q3-mau-chon q3-nb'>" +
                "<label class='q3-nb-cot'>Hạng mục mới — mỗi dòng một tên<textarea class='form-control' rows='3' data-b='moi' placeholder='Ví dụ: Kho A&#10;Kho B'></textarea></label>" +
                (dich.length ? "<div class='q3-nb-cot'>Hoặc chép vào hạng mục đang có<div class='q3-nb-ds'>" + dich.map(function (h) { return "<label class='q3-mau-o'><input type='checkbox' data-b='hm' value='" + E(h.Id) + "'> " + E(h.TenGoi || "(chưa đặt tên)") + "</label>"; }).join("") + "</div></div>" : "") +
                (coNgay ? "<label>Ngày <select class='form-control' data-b='ngay'><option value='giu'>Giữ nguyên ngày</option>" + (noiDuoc ? "<option value='noi'>Nối tiếp: bản sau làm khi bản trước xong</option>" : "") + "<option value='cach'>Mỗi bản lùi thêm…</option></select></label><label hidden data-b='cach-o'><input class='form-control q3-nb-so' data-b='cach' inputmode='numeric' value='7' aria-label='Số ngày lùi mỗi bản'> ngày" + (coLich() ? " làm việc" : "") + "</label>" : "") +
                "<label class='q3-mau-o'><input type='checkbox' data-b='kl' checked> Chép khối lượng</label><label class='q3-mau-o'><input type='checkbox' data-b='cp'" + (chiPhi ? " checked" : " disabled") + "> Chép chi phí kế hoạch" + (chiPhi ? " (" + tr(chiPhi) + " trđ mỗi bản)" : "") + "</label></div>" +
                "<p class='q3-nb-tom' role='status' aria-live='polite'></p>" +
                "<p class='q3-ghi'>Sản lượng chấm công ghi theo công việc của cả dự án: cùng một công việc ở nhiều hạng mục thì số đã làm chia theo khối lượng kế hoạch từng dòng.</p>" +
                "<div class='q3-mau-chan'><small class='q3-mo'>Không chép: nối Bảng giá, người phụ trách, tiến độ, phụ thuộc, khoản chi.</small><button type='button' class='btn btn-primary q3-nut' data-b='ok'><i class='far fa-copy'></i> Nhân bản</button></div>");
            var lay = function (k) { return $n.find("[data-b='" + k + "']"); };
            function tinh() {
                var kieu = lay("ngay").val() || "giu", cach = kieu === "cach" ? so(lay("cach").val()) : 0, kq = { hm: [], cv: [], bo: 0, cp: 0, loi: null };
                if (kieu === "cach" && !(cach >= 1 && cach <= 3650 && cach === Math.floor(cach))) { kq.loi = "Số ngày lùi phải là số nguyên từ 1 đến 3650."; return kq; }
                var tu = ds.map(function (x) { return x.TuNgay; }).filter(Boolean).sort()[0], den = ds.map(function (x) { return x.DenNgay; }).filter(Boolean).sort().pop();
                if (kieu === "noi") cach = tu && den && den >= tu ? soLV(tu, den) : 0;
                var cho = [], thay = {};
                lay("hm").filter(":checked").each(function () { var v = this.value; cho.push(st.dong.filter(function (y) { return y.Id === v; })[0]); thay[v] = 1; });
                String(lay("moi").val() || "").split(/\r?\n/).forEach(function (t) {
                    t = $.trim(t).slice(0, 500); if (!t) return;
                    var c = cha().concat(kq.hm).filter(function (h) { return bd(h.TenGoi) === bd(t); })[0];   // trùng tên hạng mục đang có → chép vào đó, không tạo hạng mục trùng
                    if (!c) { c = { Id: uid(), ChaId: null, TenGoi: t, DVT: "" }; kq.hm.push(c); }
                    if (!thay[c.Id]) { thay[c.Id] = 1; cho.push(c); }
                });
                if (!cho.length) { kq.loi = ""; return kq; }
                if (cho.length > 50) { kq.loi = "Tối đa 50 hạng mục mỗi lần."; return kq; }
                var ban = 0; cho.forEach(function (h) {
                    var co = cuaCha(h.Id).slice(), them = 0, lech = (ban + 1) * cach;
                    ds.forEach(function (x) {
                        if (co.some(function (y) { return trung(x, y); })) { kq.bo++; return; }
                        var y = { Id: uid(), ChaId: h.Id, CongViecId: x.CongViecId || null, MaCongViec: x.MaCongViec, TenGoi: x.TenGoi, DVT: x.DVT, KhoiLuong: lay("kl").prop("checked") ? x.KhoiLuong : null, NangSuat: x.NangSuat, NhanSu: x.NhanSu, MayMoc: x.MayMoc,
                                  TuNgay: x.TuNgay, DenNgay: x.DenNgay, ChiPhi: lay("cp").prop("checked") ? x.ChiPhi : null, GhiChu: x.GhiChu || null, DaLam: x.DaLam };
                        if (lech) { if (x.TuNgay) { y.TuNgay = congLV(vaoLV(x.TuNgay), lech); if (x.DenNgay) y.DenNgay = congLV(y.TuNgay, (soLV(x.TuNgay, x.DenNgay) || 1) - 1); } else if (x.DenNgay) y.DenNgay = congLV(vaoLV(x.DenNgay), lech); }
                        kq.cp += so(y.ChiPhi) || 0; co.push(y); kq.cv.push(y); them++;
                    });
                    if (them) ban++;
                });
                if (!kq.cv.length) kq.loi = "Hạng mục đã chọn có đủ các công việc này rồi.";
                return kq;
            }
            function tom() {
                lay("cach-o").prop("hidden", lay("ngay").val() !== "cach");
                var k = tinh(), d = k.cv.map(function (x) { return x.DenNgay; }).filter(Boolean).sort().pop(), $t = $n.find(".q3-nb-tom").toggleClass("q3-loi", !!k.loi);
                $t.text(k.loi != null ? k.loi || "Nhập tên hạng mục mới hoặc chọn hạng mục đang có." : "Sẽ thêm " + (k.hm.length ? k.hm.length + " hạng mục, " : "") + k.cv.length + " công việc" + (k.cp ? ", chi phí " + tr(k.cp) + " trđ" : "") + (d ? ", xong muộn nhất " + ddmm(d) : "") + (k.bo ? "; bỏ qua " + k.bo + " việc đã có" : "") + ".");
                lay("ok").prop("disabled", k.loi != null);
            }
            $n.on("input change", "[data-b]", tom).on("click", "[data-b='ok']", function () {
                var k = tinh(); if (k.loi != null) { tom(); return; }
                st.dong = st.dong.concat(k.hm, k.cv); st.chon = {}; st.chonCuoi = null; st.thu = st.thu || {};
                k.cv.forEach(function (x) { st.chon[x.Id] = 1; delete st.thu[x.ChaId]; });   // chọn sẵn bản vừa tạo để sửa chung / dời ngày tiếp
                xep(); sua(); ve(); $n.find(".q3-dong").first().trigger("click");
                var el = $p.find("tr[data-id='" + k.cv[0].Id + "']")[0]; if (el) el.scrollIntoView({ block: "center" });
                bao("Đã nhân bản " + k.cv.length + " công việc" + (k.hm.length ? " vào " + k.hm.length + " hạng mục mới" : "") + (k.bo ? ", bỏ qua " + k.bo + " việc đã có" : "") + " — đang chọn sẵn để sửa tiếp, bấm Lưu để ghi (Ctrl+Z hoàn tác).");
            });
            tom(); lay("moi").trigger("focus");
        }
        function xoaChon() {
            var ds = dsChon(); if (!ds.length || khoa() || !ctx.coKh) return;
            var chi = ds.filter(function (x) { return chiDong(x).n > 0; }).length, td = ds.filter(function (x) { return (tienDo(x) || 0) > 0; }).length;
            var $n = moHop("Xoá " + ds.length + " công việc", "<div class='q3-mau-chon'><p>" + ds.slice(0, 6).map(function (x) { return "«" + E(x.TenGoi || "") + "»"; }).join(", ") + (ds.length > 6 ? " và " + (ds.length - 6) + " việc khác" : "") + "</p>" +
                (chi || td ? "<p class='q3-loi'><i class='far fa-exclamation-triangle' aria-hidden='true'></i> " + [chi ? chi + " việc đã có chi phí thực tế" : "", td ? td + " việc đã có tiến độ" : ""].filter(Boolean).join(", ") + ".</p>" : "") + "</div>" +
                "<div class='q3-mau-chan'><small class='q3-mo'>Chỉ xoá thật khi bấm Lưu; trước đó Ctrl+Z để lấy lại.</small><button type='button' class='btn btn-danger q3-nut' data-x='ok'><i class='far fa-trash-alt'></i> Xoá</button></div>");
            $n.on("click", "[data-x='ok']", function () {
                var m = {}; ds.forEach(function (x) { m[x.Id] = 1; }); st.dong = st.dong.filter(function (y) { return !m[y.Id]; }); st.chon = {}; sua(); ve(); $n.find(".q3-dong").first().trigger("click");
                bao("Đã xoá " + ds.length + " công việc — bấm Lưu để ghi (Ctrl+Z hoàn tác).");
            });
            $n.find("[data-x='ok']").trigger("focus");
        }
        function timDong(el) { var id = $(el).closest("tr").data("id"); return st.dong.filter(function (x) { return x.Id === id; })[0]; }
        // 14/12 hoàn tác / làm lại như Excel: chụp bản dòng kế hoạch trước mỗi lần sửa (mọi thao tác đều gọi sua()), tối đa 50 bước; Lưu / nạp lại thì xoá
        function sua() {
            var bay = JSON.stringify(st.dong);
            if (st.snap != null && bay !== st.snap) { st.ls.push(st.snap); if (st.ls.length > 50) st.ls.shift(); st.lsLai = []; }
            st.snap = bay; st.ban = true; ctx.ban();
        }
        function diLs(lai) {
            var tu = lai ? st.lsLai : st.ls, ve2 = lai ? st.ls : st.lsLai; if (!tu || !tu.length) return false;
            ve2.push(JSON.stringify(st.dong)); st.dong = JSON.parse(tu.pop()); st.snap = JSON.stringify(st.dong); st.suaNgay = null; st.ban = true; ctx.ban(); ve(); return true;
        }
        function tinhNgay(x, ep) {
            var kl = so(x.KhoiLuong), ns = so(x.NangSuat), n = so(x.NhanSu);
            if (!(kl > 0 && ns > 0 && n > 0) || !x.TuNgay || (x.DenNgay && !ep)) return false;
            x.DenNgay = congLV(vaoLV(x.TuNgay), Math.ceil(kl / (ns * n)) - 1); return true;
        }
        function themDong(chaId, sau) {
            var x = { Id: uid(), ChaId: chaId || null, TenGoi: "", DVT: "", TuNgay: chaId ? (gop(st.dong.filter(function (y) { return y.Id === chaId; })[0] || {}).DenNgay || st.da.BatDau || "") : "" };
            if (chaId && x.TuNgay && cuaCha(chaId).length) x.TuNgay = congLV(x.TuNgay, 1); else if (chaId) x.TuNgay = st.da.BatDau || iso(new Date());
            if (chaId) { var c = st.dong.filter(function (y) { return y.Id === chaId; })[0]; if (c) x.DVT = c.DVT; }
            st.dong.push(x); sua(); ve();
            $p.find("tr[data-id='" + x.Id + "'] [data-f='TenGoi']").trigger("focus");
        }
        tuTinhKhiGo($p, ve);
        // số dán từ Excel: nhận cả kiểu Việt (1.234,5) và kiểu Anh (1,234.5); bỏ ký hiệu tiền / %
        function soDan(v) {
            var t = String(v == null ? "" : v).replace(/[\s\u00a0đ₫%$]/gi, ""); if (!t) return null;
            var c = t.lastIndexOf(","), d = t.lastIndexOf(".");
            if (c >= 0 && d >= 0) t = c > d ? t.replace(/\./g, "").replace(",", ".") : t.replace(/,/g, "");
            else if (c >= 0) t = (t.match(/,/g).length > 1) ? t.replace(/,/g, "") : t.replace(",", ".");
            else if (d >= 0 && (t.match(/\./g).length > 1 || /^-?\d{1,3}\.\d{3}$/.test(t))) t = t.replace(/\./g, "");
            var n = parseFloat(t); return isFinite(n) ? n : null;
        }
        function ganDan(x, f, v) {
            v = String(v == null ? "" : v).trim();
            if (f === "ChiPhiTr") { var n = soDan(v); x.ChiPhi = n == null ? null : Math.round(n * 1e6); return true; }
            if (/^(KhoiLuong|NangSuat|NhanSu|MayMoc)$/.test(f)) { x[f] = soDan(v); return true; }
            if (f === "TenGoi" || f === "DVT") { x[f] = v; return true; }
            return false;
        }
        $p.on("change", ".q3-cay .q3-o", function () {
            var x = timDong(this), f = $(this).data("f"); if (!x) return;
            if (f === "ChiPhiTr") { var v = so(this.value); x.ChiPhi = v == null ? null : Math.round(v * 1e6); }
            else if (/KhoiLuong|NangSuat|NhanSu|MayMoc/.test(f)) x[f] = so(this.value);
            else x[f] = this.value;
            if (/KhoiLuong|NangSuat|NhanSu|TuNgay/.test(f)) tinhNgay(x, false);
            sua(); ve();
        }).on("input", "[data-k='tim']", function () { st.tim = this.value; clearTimeout(st.hTim); st.hTim = setTimeout(function () { ve(); $p.find("[data-k='tim']").trigger("focus").each(function () { var l = this.value.length; this.setSelectionRange(l, l); }); }, 300); })
          .on("change", "[data-k='loc']", function () { st.loc = this.value; ve(); })
          .on("click", "[data-k='sua-ngay']", function () { var x = timDong(this); if (x) { st.suaNgay = x.Id; ve(); $p.find("tr[data-id='" + x.Id + "'] [data-f='TuNgay']").trigger("focus"); } })
          .on("click", "[data-k='ngay-xong']", function () { st.suaNgay = null; ve(); })
          .on("change", "[data-k='hmloc']", function () { st.hmLoc = this.value; ve(); })
          .on("click", "[data-k='thu']", function () { var x = timDong(this); if (x) { st.thu[x.Id] = !st.thu[x.Id]; ve(); } })
          .on("click", "[data-k='dc-tao']", function () { taoTuBangGia(); })
          .on("change", "[data-k='bien-ln']", function () {
              var v = so(this.value); if (v == null || v < 0 || v >= 100) { bao("% lợi nhuận mong muốn phải từ 0 đến dưới 100.", true); this.value = fs(bienLN()); return; }
              goi("khth-pb-ghi", { DuAnId: ctx.id(), Lenh: "THAMSO", DanhSach: JSON.stringify({ BienLN: v }) }).done(function (r) { st.pb = r || st.pb; ve(); }).fail(function (m) { bao(m, true); });
          })
          .on("click", "[data-k='pb-chot']", function () {
              var loai = this.getAttribute("data-loai"), gc = $.trim($p.find("[data-k='pb-ghichu']").val() || "");
              if (loai === "DIEUCHINH" && !gc) { $p.find("[data-k='pb-ghichu']").trigger("focus"); bao("Bản điều chỉnh cần ghi lý do.", true); return; }
              chotPb(loai, gc);
          })
          .on("click", "[data-k='pb-huy']", function () {
              var $li = $(this).closest("li"), id = $li.attr("data-pb");
              if ($li.find(".q3-pb-lydo").length) return;
              $li.append("<span class='q3-pb-lydo'><input class='q3-o' maxlength='500' placeholder='Lý do huỷ (bắt buộc)…' aria-label='Lý do huỷ phiên bản'><button type='button' class='btn btn-light q3-nut q3-nut-nho q3-loi' data-k='pb-huy-ok'>Huỷ phiên bản</button><button type='button' class='btn btn-light q3-nut q3-nut-nho' data-k='pb-huy-thoi' aria-label='Thôi'>✕</button></span>")
                  .find(".q3-pb-lydo input").trigger("focus").on("keydown", function (e) { if (e.key === "Escape") { e.stopPropagation(); $(this).parent().remove(); } else if (e.key === "Enter") $(this).siblings("[data-k='pb-huy-ok']").trigger("click"); });
              $li.data("id", id);
          })
          .on("click", "[data-k='pb-huy-thoi']", function () { $(this).closest(".q3-pb-lydo").remove(); })
          .on("click", "[data-k='pb-huy-ok']", function () {
              var $li = $(this).closest("li"), ly = $.trim($li.find(".q3-pb-lydo input").val() || "");
              if (!ly) { $li.find(".q3-pb-lydo input").trigger("focus"); bao("Ghi lý do huỷ phiên bản.", true); return; }
              goi("khth-pb-ghi", { DuAnId: ctx.id(), Id: $li.attr("data-pb"), Lenh: "XOA", DanhSach: JSON.stringify({ LyDo: ly }) })
                  .done(function (r) { st.pb = r || st.pb; ve(); bao("Đã huỷ phiên bản (vẫn lưu trong nhật ký)."); }).fail(function (m) { bao(m, true); });
          })
          .on("keydown", ".q3-the-gd", function (e) { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); $(this).trigger("click"); } })
          .on("click", "[data-k='lay-klhd-tatca']", function () {
              if (khoa() || !ctx.coKh) return; var ds = dsLechKl(); if (!ds.length) return;
              ds.forEach(function (x) { var o = bgCuaCv(x); x.KhoiLuong = o.kl; if (!$.trim(x.DVT || "") && o.dvt) x.DVT = o.dvt; tinhNgay(x, false); });
              sua(); if (st.loc === "lechhd") st.loc = ""; ve();
              bao("Đã lấy khối lượng hợp đồng cho " + ds.length + " dòng — Ctrl+Z để hoàn tác cả lần.");
          })
          .on("click", "[data-k='lay-klhd']", function () {
              var x = timDong(this), o = x && bgCuaCv(x); if (!x || !o || o.kl == null || khoa() || !ctx.coKh) return;
              x.KhoiLuong = o.kl; if (!$.trim(x.DVT || "") && o.dvt) x.DVT = o.dvt; tinhNgay(x, false); sua(); ve();
              bao("Đã lấy khối lượng hợp đồng " + fs(o.kl) + (o.dvt ? " " + o.dvt : "") + " — Ctrl+Z để hoàn tác.");
          })
          // dòng thêm công việc trên sheet: gợi ý theo danh mục (↑↓ chọn, Enter thêm, Esc đóng); thêm xong con trỏ sang ô Khối lượng của dòng mới
          .on("focus input", ".q3-themcv", function () { var o = this; napCv().done(function () { goiYCv(o); }); })
          .on("keydown", ".q3-themcv", function (e) {
              var $g = $(".q3-goiy-cv"), $ds = $g.find("[data-cv]"), k = $ds.index($g.find("[data-cv].on"));
              if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); k = Math.max(0, Math.min($ds.length - 1, k + (e.key === "ArrowDown" ? 1 : -1))); $ds.removeClass("on").eq(k).addClass("on")[0] && $ds.eq(k)[0].scrollIntoView({ block: "nearest" }); }
              else if (e.key === "Enter") { e.preventDefault(); var b = $ds.eq(k < 0 ? 0 : k)[0]; if (b) themCvSheet($(this).closest("tr").data("cha"), b.getAttribute("data-cv"), $(this).closest("tr").data("ma")); else if (this.value) bao("Không có công việc này trong danh mục — thêm ở màn Công việc trước.", true); }
              else if (e.key === "Escape") { e.stopPropagation(); this.value = ""; $(".q3-goiy-cv").remove(); this.blur(); }
          })
          .on("blur", ".q3-themcv", function () { setTimeout(function () { if (!$(document.activeElement).closest(".q3-goiy-cv").length) $(".q3-goiy-cv").remove(); }, 150); })
          // kiểu bảng tính: Enter / ↓ xuống ô cùng cột dòng dưới, Shift+Enter / ↑ lên (bỏ qua dòng không có ô nhập ở cột đó)
          .on("keydown", ".q3-excel tbody td .q3-o", function (e) {
              var len = e.key === "ArrowUp" || (e.key === "Enter" && e.shiftKey), xuong = e.key === "ArrowDown" || (e.key === "Enter" && !e.shiftKey);
              if (!len && !xuong) return; if (this.tagName === "SELECT" || this.type === "date") { if (e.key !== "Enter") return; }
              e.preventDefault();
              var td = $(this).closest("td"), cot = td.index(), f = this.getAttribute("data-f"), tr = td.closest("tr"), dich = null;
              var ds = tr.closest("tbody").children("tr[data-id]"), k = ds.index(tr);
              for (var n = k + (xuong ? 1 : -1); n >= 0 && n < ds.length; n += xuong ? 1 : -1) {
                  var o = $(ds[n]).children("td").eq(cot).find(f ? ".q3-o[data-f='" + f + "']" : ".q3-o").filter(":enabled")[0];
                  if (o) { dich = { id: ds[n].getAttribute("data-id"), f: f }; break; }
              }
              if (this.value !== this.defaultValue) $(this).trigger("change");   // ghi ô đang sửa (vẽ lại bảng) rồi mới chuyển ô
              if (!dich) return;
              var o2 = $p.find(".q3-excel tbody tr[data-id='" + dich.id + "'] td").eq(cot).find(dich.f ? ".q3-o[data-f='" + dich.f + "']" : ".q3-o")[0];
              if (o2) { o2.focus(); if (o2.select) try { o2.select(); } catch (x) { } }
          })
          // 14/12 dán khối từ Excel (Tab / xuống dòng): từ ô đang chọn sang phải theo các ô nhập của dòng, xuống các dòng cùng loại bên dưới
          // (đang ở công việc thì chỉ dán vào công việc, bỏ qua dòng hạng mục); một lần vẽ lại, Ctrl+Z hoàn tác cả lần dán
          .on("paste", ".q3-excel tbody td input.q3-o", function (e) {
              var cb = (e.originalEvent || e).clipboardData, txt = cb && cb.getData("text/plain");
              if (!txt || !/[\t\r\n]/.test(txt.replace(/[\r\n]+$/, ""))) return;   // một ô → để trình duyệt dán thường
              e.preventDefault();
              var luoi = txt.replace(/[\r\n]+$/, "").split(/\r?\n/).map(function (d) { return d.split("\t"); });
              var tr0 = $(this).closest("tr"), loai = tr0.hasClass("q3-cv") ? "q3-cv" : "q3-hm", f0 = this.getAttribute("data-f");
              var oNhap = function ($tr) { return $tr.find("input.q3-o:enabled").filter(function () { return this.type !== "date"; }).map(function () { return this.getAttribute("data-f"); }).get(); };
              var dsTr = tr0.nextAll("tr[data-id]." + loai).addBack().get(), daGhi = 0, boQua = 0, truoc = JSON.stringify(st.dong);
              for (var r = 0; r < luoi.length; r++) {
                  var $tr = $(dsTr[r]); if (!$tr.length) { boQua += luoi.length - r; break; }
                  var x = st.dong.filter(function (y) { return y.Id === $tr.data("id"); })[0], cot = oNhap($tr), k = cot.indexOf(f0); if (!x || k < 0) continue;
                  for (var c = 0; c < luoi[r].length && k + c < cot.length; c++) { if (ganDan(x, cot[k + c], luoi[r][c])) daGhi++; }
                  if (/KhoiLuong|NangSuat|NhanSu/.test(cot.slice(k, k + luoi[r].length).join(","))) tinhNgay(x, false);
              }
              if (!daGhi) { bao("Không dán được ô nào — chọn ô bắt đầu là ô nhập của dòng công việc / hạng mục.", true); return; }
              sua(); ve();
              bao("Đã dán " + daGhi + " ô" + (boQua ? " (bỏ " + boQua + " dòng thừa — thêm công việc trước rồi dán)" : "") + ". Ctrl+Z để hoàn tác.");
          })
          // Ctrl+Z hoàn tác · Ctrl+Y / Ctrl+Shift+Z làm lại (đang gõ dở trong ô thì để trình duyệt hoàn tác chữ; ô tìm / ô thêm công việc không bắt)
          .on("keydown", function (e) {
              if (!(e.ctrlKey || e.metaKey) || e.altKey) return;
              var k = (e.key || "").toLowerCase(), lai = k === "y" || (k === "z" && e.shiftKey); if (k !== "z" && k !== "y") return;
              var o = e.target; if (o && /INPUT|TEXTAREA/.test(o.tagName) && (o.value !== o.defaultValue || !$(o).closest(".q3-excel").length || $(o).hasClass("q3-themcv"))) return;
              if (!$(o).closest(".q3-excel, .q3-cc, .q3-gantt").length && o !== $p[0]) return;   // 15/12 cả Gantt (kéo thả)
              if (khoa() || !ctx.coKh) return;
              e.preventDefault(); if (!diLs(lai)) bao(lai ? "Không còn bước để làm lại." : "Không còn bước để hoàn tác.", true);
          })
          .on("click", "[data-k='luu-rieng']", function () { if (ctx.luuRieng) ctx.luuRieng(); })
          .on("click", "[data-k='hoantac']", function () { diLs(false); })
          .on("click", "[data-k='lamlai']", function () { diLs(true); })
          // 14/12 khuya Ctrl+D như Excel: chép ô cùng cột của dòng cùng loại ngay trên xuống ô đang đứng (hoàn tác được)
          .on("keydown", ".q3-excel tbody td input.q3-o", function (e) {
              if (!(e.ctrlKey || e.metaKey) || e.shiftKey || e.altKey || String(e.key).toLowerCase() !== "d") return;
              e.preventDefault(); e.stopPropagation(); if (khoa() || !ctx.coKh || this.disabled || this.readOnly) return;
              var f = $(this).data("f"), $tr = $(this).closest("tr"), loai = $tr.hasClass("q3-cv") ? "tr.q3-cv" : $tr.hasClass("q3-hm") ? "tr.q3-hm" : null;
              if (!f || !loai || /Ngay/.test(f)) return;
              var tren = $();   // dòng gần nhất phía trên (prevAll().find() trả theo thứ tự tài liệu nên phải duyệt từng dòng)
              $tr.prevAll(loai).each(function () { var $i = $(this).find("input.q3-o[data-f='" + f + "']").filter(function () { return !this.disabled; }); if ($i.length) { tren = $i.first(); return false; } });
              if (!tren.length) return bao("Không có ô cùng cột ở dòng trên để chép.", true);
              var id = $tr.data("id"); this.value = tren.val(); $(this).trigger("change");
              var o2 = $p.find("tr[data-id='" + id + "'] input.q3-o[data-f='" + f + "']")[0]; if (o2) { o2.focus(); try { o2.select(); } catch (x) { } }
          })
          // Esc trong ô đang gõ: trả về giá trị cũ (không đóng cửa sổ)
          .on("keydown", ".q3-excel tbody td .q3-o", function (e) {
              if (e.key !== "Escape" || this.value === this.defaultValue) return;
              e.preventDefault(); e.stopPropagation(); this.value = this.defaultValue; if (this.select) try { this.select(); } catch (x) { }
          })
          .on("click", "[data-k='dc-tai']", function () { st.bg = null; ve(); })
          .on("change", "[data-k='dc-gan']", function () { var x = timDong(this); if (x && this.value) { x.HangMucHdId = this.value; sua(); ve(); if ($(this).hasClass("q3-gan-bg")) bao("Đã nối «" + (x.TenGoi || "") + "» với dòng Bảng giá — Ctrl+Z để hoàn tác."); } })
          .on("click", "[data-con]", function () { st.con = this.getAttribute("data-con"); if (st.con === "nt") st.bg = null; ve(); })
          .on("click", "[data-k='them-hm']", function () { themDong(null); })
          .on("click", "[data-k='mau-da']", function () { moMauDa(); })
          .on("click", "[data-k='pt-mo']", function () { var id = $(this).attr("data-id"); st.ptMo = st.ptMo === id ? null : id; ve(); var s_ = $p.find(".q3-pt-khung select, .q3-pt-khung input")[0]; if (s_) s_.focus(); })
          .on("click", "[data-k='pt-dong']", function () { st.ptMo = null; ve(); })
          .on("click", "[data-k='gz']", function () { var m = this.getAttribute("data-m"); if (m === st.gz) return; st.gzNgay = gzGiua(); st.gz = m; try { localStorage.setItem("sb-q3-gz", m); } catch (e) { } ve(); $p.find("[data-k='gz'][data-m='" + m + "']").trigger("focus"); })
          .on("click", "[data-k='nt-them']", function () { st.ntMo = !st.ntMo; ve(); $p.find("[data-k='nt-them']").trigger("focus"); })
          .on("click", "[data-k='g-thu']", function () { var id = this.getAttribute("data-id"); st.thu[id] = !st.thu[id]; ve(); $p.find("[data-k='g-thu'][data-id='" + id + "']").trigger("focus"); })
          .on("click", "[data-k='g-thu-het']", function () { var t = this.getAttribute("data-thu") === "1"; st.gLoc = ""; st.dong.forEach(function (x) { if (!x.ChaId) st.thu[x.Id] = t; }); ve(); $p.find("[data-k='g-thu-het']").trigger("focus"); })
          .on("change", "[data-k='g-loc']", function () { st.gLoc = this.value; ve(); $p.find("[data-k='g-loc']").trigger("focus"); })
          .on("click", "[data-k='g-in']", function () { inGantt(); })
          .on("click", "[data-k='nt-in']", function () { inHopTuan(); })
          .on("click", "[data-k='gz-nay']", function () { gzCuon(iso(new Date())); })
          // 15/12 kéo thả thanh Gantt (MS Project): giữa thanh = dời cả việc (giữ số ngày làm việc), mép = đổi ngày bắt đầu / kết thúc; thả ra → việc phụ thuộc tự dời theo
          // 15/12 bấm mũi tên → khung phụ thuộc của việc sau (sửa số ngày trễ / bỏ nối)
          .on("click", ".q3-g-noi path.bam", function () {
              var k = this.parentNode.getAttribute("data-sa"), x = st.dong.filter(function (y) { return HOA(y.Id) === k; })[0]; if (!x) return;
              st.ptMo = x.Id; ve(); var kh = $p.find(".q3-pt-khung")[0]; if (kh) { kh.scrollIntoView({ block: "nearest" }); var o = $(kh).find("input")[0] || $(kh).find("select, button")[0]; if (o) o.focus({ preventScroll: true }); } })
          // 15/12 kéo chấm cuối thanh thả vào hàng của việc khác = nối «việc trước → việc sau» (MS Project). Lưu ngay như khung phụ thuộc; Esc khi đang kéo = thôi.
          .on("pointerdown", ".q3-g-num", function (e) {
              if (e.button !== 0) return; e.preventDefault(); e.stopPropagation();
              var el = this, g = $p.find(".q3-gantt")[0], tu = HOA(el.getAttribute("data-num")), x = st.dong.filter(function (y) { return HOA(y.Id) === tu; })[0]; if (!x || !g) return;
              try { el.setPointerCapture(e.pointerId); } catch (e2) { }
              var r0 = el.getBoundingClientRect(), g0 = g.getBoundingClientRect(), x0 = r0.left + r0.width / 2 - g0.left - g.clientLeft + g.scrollLeft, y0 = r0.top + r0.height / 2 - g0.top - g.clientTop + g.scrollTop;
              var $s = $("<svg class='q3-g-noi keo' aria-hidden='true' width='" + g.scrollWidth + "' height='" + g.scrollHeight + "'><path/></svg>").appendTo(g), $nhan = $("<span class='q3-g-noi-nhan' role='status'></span>").appendTo(document.body);
              var m = { x: e.clientX, y: e.clientY }, dich = null, loi = "", chay = 0, $hang = $();
              $(g).addClass("dang-noi");
              var ve1 = function () {
                  var gr = g.getBoundingClientRect(), o = document.elementFromPoint(m.x, m.y), h = o && g.contains(o) ? $(o).closest(".q3-g-dong")[0] : null, b = h && $(h).find(".q3-g-thanh[data-gid]")[0], k = b ? HOA(b.getAttribute("data-gid")) : "";
                  $hang.removeClass("noi-ok noi-sai"); dich = null; loi = "";
                  if (k && k !== tu) {
                      var y = st.dong.filter(function (z) { return HOA(z.Id) === k; })[0];
                      if (ptDs().some(function (q) { return HOA(q.truoc.Id) === tu && HOA(q.sau.Id) === k; })) loi = "Hai việc này đã nối rồi";
                      else if (ptCoVong(k, tu)) loi = "Không nối được: «" + (y.TenGoi || "") + "» đang phải xong trước «" + (x.TenGoi || "") + "»";
                      else dich = y;
                      $hang = $(h).addClass(dich ? "noi-ok" : "noi-sai");
                  }
                  $s.find("path").attr("d", "M" + x0 + " " + y0 + "L" + (m.x - gr.left - g.clientLeft + g.scrollLeft) + " " + (m.y - gr.top - g.clientTop + g.scrollTop));
                  $nhan.toggleClass("sai", !!loi).text(loi || (dich ? "«" + (dich.TenGoi || "") + "» làm sau «" + (x.TenGoi || "") + "»" : "Thả vào việc làm sau «" + (x.TenGoi || "") + "»"));
                  var rn = $nhan[0].offsetWidth; $nhan.css({ left: Math.max(8, Math.min(m.x + 14, w.innerWidth - rn - 8)), top: m.y + 18 });
              };
              var cuon = function () {   // sát mép thì tự cuộn để nối tới việc đang khuất
                  var gr = g.getBoundingClientRect(), dau = $(g).find(".q3-g-dau")[0], tren = Math.max(gr.top, dau ? dau.getBoundingClientRect().bottom : gr.top), duoi = Math.min(gr.bottom, w.innerHeight), a0 = g.scrollTop, b0 = g.scrollLeft;
                  if (m.y < tren + 24) g.scrollTop -= 4; else if (m.y > duoi - 24) g.scrollTop += 4;
                  if (g.classList.contains("phong")) { if (m.x > gr.right - 24) g.scrollLeft += 5; else if (m.x < gr.left + (dau ? dau.firstChild.offsetWidth : 0) + 24 && m.x > gr.left) g.scrollLeft -= 5; }
                  if (g.scrollTop !== a0 || g.scrollLeft !== b0) ve1();
                  chay = w.requestAnimationFrame(cuon);
              };
              var xong = function (noi) {
                  w.cancelAnimationFrame(chay); $(el).off(".gn"); document.removeEventListener("keydown", phim, true); $s.remove(); $nhan.remove(); $(g).removeClass("dang-noi"); $hang.removeClass("noi-ok noi-sai");
                  if (!noi) return; if (loi) { bao(loi + ".", true); return; } if (!dich) return;
                  var can = x.DenNgay ? congLV(x.DenNgay, 1) : "", som = can && dich.TuNgay && dich.TuNgay < can, ds = ptGoc(); ds.push({ DongId: dich.Id, TruocId: x.Id, TreNgay: 0 });
                  luuPt(ds, "Đã nối: «" + (x.TenGoi || "") + "» xong rồi mới làm «" + (dich.TenGoi || "") + "»." + (som ? " Việc sau đang bắt đầu sớm hơn — bấm «Dời ngày theo phụ thuộc» để dời." : "") + " Bấm mũi tên để sửa / bỏ nối.");
              };
              var phim = function (ev) { if (ev.key === "Escape") { ev.preventDefault(); ev.stopPropagation(); xong(false); } };
              document.addEventListener("keydown", phim, true);
              $(el).on("pointermove.gn", function (ev) { m = { x: ev.clientX, y: ev.clientY }; ve1(); }).on("pointerup.gn", function (ev) { m = { x: ev.clientX, y: ev.clientY }; ve1(); xong(true); }).on("pointercancel.gn", function () { xong(false); });
              ve1(); chay = w.requestAnimationFrame(cuon);
          })
          // rê chuột vào thanh: nổi các mũi tên vào / ra của việc đó, làm mờ phần còn lại
          .on("mouseenter mouseleave", ".q3-g-thanh[data-gid]", function (e) {
              var k = HOA(this.getAttribute("data-gid")), vao = e.type === "mouseenter" || e.type === "mouseover", co = false, $s = $p.find(".q3-g-noi");
              $s.children("g").each(function () { var c = vao && (this.getAttribute("data-tr") === k || this.getAttribute("data-sa") === k); if (c) co = true; this.classList.toggle("noi", !!c); });
              if ($s[0]) $s[0].classList.toggle("chon", co); })
          .on("pointerdown", ".q3-g-thanh.keo", function (e) {
              if (e.button !== 0 || !st.gk) return; var el = this, x = st.dong.filter(function (y) { return y.Id === el.getAttribute("data-gid"); })[0]; if (!x || !x.TuNgay || !x.DenNgay) return;
              e.preventDefault(); var $g = $(el).closest(".q3-gantt").attr("tabindex", "-1"); try { $g[0].focus({ preventScroll: true }); } catch (e3) { }   // để Ctrl+Z bắt được
              var nen = el.parentNode, rong = nen.getBoundingClientRect().width || 1, kieu = $(e.target).is(".q3-g-mep.t") ? "t" : $(e.target).is(".q3-g-mep.p") ? "p" : "g";
              var k = { el: el, x: x, kieu: kieu, x0: e.clientX, ngay: rong / st.gk.n, l0: parseFloat(el.style.left), w0: parseFloat(el.style.width), d: 0 };
              try { el.setPointerCapture(e.pointerId); } catch (e2) { }
              var $nhan = $("<span class='q3-g-keo-nhan'></span>").appendTo(nen);
              var moi = function (d) {   // ngày mới theo số ngày kéo d
                  var tu = x.TuNgay, den = x.DenNgay;
                  if (kieu === "g") { var dai = soLV(tu, den) || 1; tu = vaoLV(congNgay(tu, d)); den = congLV(tu, dai - 1); }
                  else if (kieu === "t") { tu = congNgay(tu, d); if (tu > den) tu = den; }
                  else { den = congNgay(den, d); if (den < tu) den = tu; }
                  return [tu, den];
              };
              var di = function (ev) {
                  var d = Math.round((ev.clientX - k.x0) / k.ngay); if (d === k.d) return; k.d = d; var dd = d / st.gk.n * 100, m = moi(d);
                  if (kieu === "g") el.style.left = (k.l0 + dd) + "%"; else if (kieu === "t") { el.style.left = Math.min(k.l0 + dd, k.l0 + k.w0 - 100 / st.gk.n) + "%"; el.style.width = Math.max(100 / st.gk.n, k.w0 - dd) + "%"; }
                  else el.style.width = Math.max(100 / st.gk.n, k.w0 + dd) + "%";
                  veNoi(true);
                  $nhan.text(ddmm(m[0]) + " – " + ddmm(m[1]) + " (" + (d > 0 ? "+" : "") + d + " ngày)").css("left", el.style.left);
              };
              var tha = function () {
                  $(el).off("pointermove.gk pointerup.gk pointercancel.gk"); $nhan.remove();
                  if (!k.d) return;
                  var m = moi(k.d), cu = [x.TuNgay, x.DenNgay]; x.TuNgay = m[0]; x.DenNgay = m[1];
                  var n = ptDs().length ? doiTheoPt() : 0; sua(); ve();
                  var g2 = $p.find(".q3-gantt").attr("tabindex", "-1")[0]; if (g2) try { g2.focus({ preventScroll: true }); } catch (e4) { }
                  bao("«" + (x.TenGoi || "công việc") + "»: " + ddmm(cu[0]) + " – " + ddmm(cu[1]) + " → " + ddmm(m[0]) + " – " + ddmm(m[1]) + (n ? "; tự dời " + n + " việc phụ thuộc" : "") + ". Bấm «Lưu» để ghi (Ctrl+Z hoàn tác).");
              };
              $(el).on("pointermove.gk", di).on("pointerup.gk pointercancel.gk", tha);
          })
          // 15/12 chọn nhiều công việc
          .on("click", "[data-k='chon']", function (e) {
              var id = $(this).closest("tr").attr("data-id"), x = st.dong.filter(function (y) { return y.Id === id; })[0]; if (!x) return; st.chon = st.chon || {};
              var hien = $p.find(".q3-cay tr.q3-cv[data-id]").map(function () { return $(this).attr("data-id"); }).get();
              if (!x.ChaId) {   // hạng mục: chọn / bỏ các công việc đang hiện (đang lọc) hoặc tất cả khi đang thu gọn
                  var con = cuaCha(id).map(function (y) { return y.Id; }), loc = con.filter(function (i) { return hien.indexOf(i) >= 0; }); if (loc.length) con = loc;
                  var het = con.every(function (i) { return st.chon[i]; }); con.forEach(function (i) { if (het) delete st.chon[i]; else st.chon[i] = 1; });
              } else if (e.shiftKey && st.chonCuoi && hien.indexOf(st.chonCuoi) >= 0) {
                  var a = hien.indexOf(st.chonCuoi), b = hien.indexOf(id); hien.slice(Math.min(a, b), Math.max(a, b) + 1).forEach(function (i) { st.chon[i] = 1; });
              } else if (st.chon[id]) delete st.chon[id]; else st.chon[id] = 1;
              if (x.ChaId) st.chonCuoi = id; capChon();
          })
          .on("keydown", ".q3-cay, .q3-chon-thanh", function (e) { if (e.key === "Escape" && !e.isDefaultPrevented() && !$(e.target).is("input, select, textarea") && dsChon().length) { e.preventDefault(); e.stopPropagation(); st.chon = {}; capChon(); } })
          .on("click", "[data-k='chon-bo']", function () { st.chon = {}; capChon(); })
          .on("click", "[data-k='chon-sua']", moSuaChung)
          .on("click", "[data-k='chon-doi']", function () { moDoiLich(); })
          .on("click", "[data-k='chon-nb']", moNhanBan)
          .on("click", "[data-k='chon-xoa']", xoaChon)
          .on("click", "[data-k='chon-giao']", function (e) { e.stopPropagation(); var ds = dsChon().filter(function (x) { return !x._moi; }); if (!ds.length) return;
              st.nphMo = { ids: ds.map(function (x) { return x.Id; }), ten: ds.length === 1 ? ds[0].TenGoi || "" : ds.length + " công việc đã chọn", tim: "" }; ve(); var el = $p.find(".q3-nph-khung")[0]; if (el) el.scrollIntoView({ block: "center" }); $p.find(".q3-nph-tim").trigger("focus"); })
          // 15/12 người phụ trách
          .on("click", "[data-k='nph-mo']", function (e) { e.stopPropagation(); var id = $(this).closest("tr").data("id"), x = st.dong.filter(function (y) { return y.Id === id; })[0]; if (!x) return;
              var ids = x.ChaId ? [x.Id] : cuaCha(x.Id).filter(function (y) { return !y._moi; }).map(function (y) { return y.Id; }); if (!ids.length) return;
              st.nphMo = { ids: ids, ten: x.TenGoi || "", tim: "" }; ve(); $p.find(".q3-nph-tim").trigger("focus"); })
          .on("click", "[data-k='nph-dong']", function () { st.nphMo = null; ve(); })
          .on("input", "[data-k='nph-tim']", function () { var v = this.value, pos = this.selectionStart; st.nphMo.tim = v; ve(); var el = $p.find(".q3-nph-tim")[0]; if (el) { el.focus(); try { el.setSelectionRange(pos, pos); } catch (e2) { } } })
          .on("keydown", ".q3-nph-khung", function (e) { if (e.key === "Escape") { e.stopPropagation(); st.nphMo = null; ve(); } else if (e.key === "Enter" && $(e.target).is(".q3-nph-tim")) { e.preventDefault(); $p.find(".q3-nph-ds [data-k='nph-chon']").first().trigger("click"); } })
          .on("click", "[data-k='nph-chon']", function () {
              var tk = $(this).attr("data-tk") || "", m = st.nphMo; if (!m) return;
              var ds = m.ids.map(function (id) { var x = st.dong.filter(function (y) { return y.Id === id; })[0] || {}; return { DongId: id, TaiKhoanId: tk, TenViec: x.TenGoi || "", TuNgay: x.TuNgay || "", DenNgay: x.DenNgay || "" }; });
              goi("khth-pb-ghi", { DuAnId: ctx.id(), Lenh: "PHUTRACH", DanhSach: JSON.stringify({ DanhSach: ds }) })
                  .done(function (r) { st.pb = r || st.pb; st.nphMo = null; ve(); bao(!tk ? "Đã bỏ giao " + ds.length + " công việc." : "Đã giao người phụ trách " + ds.length + " công việc" + (st.pb && st.pb.ToiId && HOA(st.pb.ToiId) === HOA(tk) ? "." : " — người được giao nhận chuông báo.")); })
                  .fail(function (msg) { bao(msg, true); }); })
          // 15/12 cập nhật % tiến độ
          .on("click", "[data-k='td-mo']", function () { st.tdMo = true; if (st.con !== "ct") st.con = "ct"; ve(); var id = $(this).closest("tr").data("id"); var $i = id ? $p.find(".q3-td-bang tr[data-tdid='" + id + "'] [data-tdp]") : $(); ($i.length ? $i : $p.find(".q3-td-bang [data-tdp]").first()).trigger("focus").trigger("select"); })
          .on("click", "[data-k='td-dong']", function () { st.tdMo = false; ve(); })
          .on("change", "[data-k='td-tatca']", function () { st.tdTatCa = this.checked; ve(); })
          .on("keydown", ".q3-td-khung", function (e) { if (e.key === "Escape") { e.stopPropagation(); st.tdMo = false; ve(); } else if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) { e.preventDefault(); $p.find("[data-k='td-luu']").trigger("click"); } })
          .on("click", "[data-k='td-luu']", function () {
              var ds = [], loi = null;
              $p.find(".q3-td-bang tr[data-tdid]").each(function () {
                  var $r = $(this), v = $.trim($r.find("[data-tdp]").val() || ""), g = $.trim($r.find("[data-tdg]").val() || ""); if (v === "") return;
                  var n = so(v.replace("%", "")); if (n == null || isNaN(n) || n < 0 || n > 100) { loi = loi || $r.find("[data-tdp]"); return; }
                  var x = st.dong.filter(function (y) { return y.Id === $r.data("tdid"); })[0], t = x && tdTay(x);
                  if (t && Math.abs(+t.PhanTram - n) < 0.005 && !g) return; ds.push({ DongId: $r.data("tdid"), PhanTram: n, GhiChu: g });
              });
              if (loi) { bao("% tiến độ phải từ 0 đến 100.", true); loi.trigger("focus"); return; }
              if (!ds.length) { st.tdMo = false; ve(); return bao("Không có thay đổi tiến độ."); }
              goi("khth-pb-ghi", { DuAnId: ctx.id(), Lenh: "TIENDO", DanhSach: JSON.stringify({ DanhSach: ds }) })
                  .done(function (r) { st.pb = r || st.pb; st.tdMo = false; ve(); bao("Đã cập nhật tiến độ " + ds.length + " công việc."); }).fail(function (m) { bao(m, true); }); })
          // 15/12 mốc quan trọng
          .on("click", "[data-k='moc-ds']", function () { st.mocMo = "ds"; st.mocXoa = false; if (st.con !== "gantt") st.con = "gantt"; ve(); })
          .on("click", "[data-k='moc-moi']", function () { st.mocMo = "moi"; st.mocXoa = false; ve(); $p.find("[data-mf='Ten']").trigger("focus"); })
          .on("click", "[data-k='moc-mo']", function () { st.mocMo = this.getAttribute("data-id"); st.mocXoa = false; if (st.con !== "gantt") st.con = "gantt"; ve(); })
          .on("click", "[data-k='moc-dong']", function () { st.mocMo = null; st.mocXoa = false; ve(); })
          .on("click", "[data-k='moc-ve-ds']", function () { st.mocMo = "ds"; st.mocXoa = false; ve(); })
          .on("click", "[data-k='moc-xoa']", function () { st.mocXoa = true; ve(); $p.find("[data-k='moc-lydo']").trigger("focus"); })
          .on("click", "[data-k='moc-xoa-huy']", function () { st.mocXoa = false; ve(); })
          .on("click", "[data-k='moc-xoa-ok']", function () { var ly = $.trim($p.find("[data-k='moc-lydo']").val() || ""); if (!ly) { bao("Ghi lý do xoá mốc.", true); $p.find("[data-k='moc-lydo']").trigger("focus"); return; } ghiMoc("MOCXOA", { LyDo: ly }, st.mocMo, "Đã xoá mốc."); })
          .on("click", "[data-k='moc-dat']", function () { var m = mocDs().filter(function (x) { return x.Id === this.getAttribute("data-id"); }, this)[0]; if (!m) return;
              ghiMoc("MOC", $.extend({}, m, { NgayDat: iso(new Date()) }), null, "Đã ghi nhận đạt mốc «" + m.Ten + "» hôm nay."); })
          .on("click", "[data-k='moc-luu']", function () {
              var $f = $p.find(".q3-moc-form"), v = function (k) { return $.trim($f.find("[data-mf='" + k + "']").val() || ""); };
              var d = { Id: st.mocMo === "moi" ? null : st.mocMo, Ten: v("Ten"), Loai: v("Loai"), Ngay: v("Ngay"), NgayDat: v("NgayDat") || null, GhiChu: v("GhiChu"),
                  DongIds: $f.find("[data-mdong]:checked").map(function () { return this.value; }).get() };
              if (!d.Ten) { bao("Nhập tên mốc.", true); $f.find("[data-mf='Ten']").trigger("focus"); return; }
              if (!d.Ngay) { bao("Nhập ngày phải đạt.", true); $f.find("[data-mf='Ngay']").trigger("focus"); return; }
              ghiMoc("MOC", d, null, d.Id ? "Đã lưu mốc." : "Đã thêm mốc."); })
          .on("keydown", ".q3-moc-khung", function (e) { if (e.key === "Escape") { e.stopPropagation(); st.mocMo = null; st.mocXoa = false; ve(); } else if (e.key === "Enter" && (e.ctrlKey || e.metaKey) && $(this).hasClass("q3-moc-form")) { e.preventDefault(); $p.find("[data-k='moc-luu']").trigger("click"); } })
          // 15/12 lịch làm việc
          .on("change", "[data-k='lich-loai']", function () { $p.find("[data-k='lich-le']").prop("disabled", this.value === "LIEN"); })
          .on("click", "[data-k='lich-dong']", function () { st.lichMo = false; ve(); })
          .on("keydown", ".q3-lich-khung", function (e) { if (e.key === "Escape") { e.stopPropagation(); st.lichMo = false; ve(); } })
          .on("click", "[data-k='lich-luu']", function () {
              var d = { LichLamViec: $p.find("[data-k='lich-loai']").val(), NghiLe: $p.find("[data-k='lich-le']").is(":checked") ? 1 : 0 };
              goi("khth-pb-ghi", { DuAnId: ctx.id(), Lenh: "LICH", DanhSach: JSON.stringify(d) })
                  .done(function (r) { st.pb = r || st.pb; st.lichMo = false; ve(); bao("Đã lưu lịch làm việc: " + LICH_TEN[lich().loai] + (coLich() && lich().le ? ", bỏ ngày lễ." : ".")); })
                  .fail(function (m) { bao(m, true); }); })
          // 15/12 sổ rủi ro & vấn đề
          .on("click", "[data-k='rr-loc']", function () { var l = this.getAttribute("data-loc"); st.rrLoc = st.rrLoc === l && l !== "mo" ? "mo" : l; ve(); })
          .on("click", "[data-k='rr-moi']", function () { st.rrSua = { Loai: this.getAttribute("data-loai"), KhaNang: 3, AnhHuong: 3, TrangThai: "MO", TieuDe: $.trim($p.find(".q3-rr-nhanh").val() || "") }; st.rrXoa = false; ve(); $p.find("[data-rf='TieuDe']").trigger("focus"); })
          .on("click keydown", ".q3-rr-dong", function (e) {
              if (e.type === "keydown" && e.key !== "Enter") return; if ($(e.target).closest("[data-k='rr-dong']").length) return;
              var id = $(this).attr("data-rr"), r = rrDs().filter(function (x) { return x.Id === id; })[0]; if (!r) return;
              st.rrSua = $.extend({}, r); st.rrXoa = false; ve(); $p.find("[data-rf='TieuDe']").trigger("focus"); })
          .on("click", "[data-k='rr-dong']", function () {
              var id = $(this).closest("tr").attr("data-rr"), r = rrDs().filter(function (x) { return x.Id === id; })[0]; if (!r) return;
              st.rrSua = $.extend({}, r, { TrangThai: "DONG" }); st.rrXoa = false; ve(); $p.find("[data-rf='KetQua']").trigger("focus"); })
          .on("input change", "[data-rf]", function (e) {
              if (!st.rrSua) return; var f = this.getAttribute("data-rf"); st.rrSua[f] = this.value;
              if (e.type === "change" && (f === "Loai" || f === "TrangThai")) { ve(); $p.find("[data-rf='" + (f === "TrangThai" && this.value === "DONG" ? "KetQua" : f) + "']").trigger("focus"); } })
          .on("click", "[data-k='rr-huy']", function () { st.rrSua = null; st.rrXoa = false; ve(); })
          .on("click", "[data-k='rr-luu']", function () { luuRr(); })
          .on("click", "[data-k='rr-xoa']", function () { st.rrXoa = true; ve(); $p.find("[data-k='rr-lydo']").trigger("focus"); })
          .on("click", "[data-k='rr-xoa-ok']", function () {
              var ly = $.trim($p.find("[data-k='rr-lydo']").val() || ""); if (!ly) { bao("Xoá mục cần ghi lý do.", true); $p.find("[data-k='rr-lydo']").trigger("focus"); return; }
              ghiRr("RUIROXOA", { LyDo: ly }, st.rrSua.Id, "Đã xoá mục (phục hồi được từ nhật ký)."); })
          .on("keydown", ".q3-rr-form", function (e) {
              if (e.key === "Escape") { e.stopPropagation(); st.rrSua = null; st.rrXoa = false; ve(); }
              else if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) { e.preventDefault(); luuRr(); }
              else if (e.key === "Enter" && $(e.target).is("[data-k='rr-lydo']")) { e.preventDefault(); $p.find("[data-k='rr-xoa-ok']").trigger("click"); } })
          .on("keydown", ".q3-rr-nhanh", function (e) {
              if (e.key !== "Enter") return; e.preventDefault(); var t = $.trim(this.value); if (!t) return;
              ghiRr("RUIRO", { Loai: "RUIRO", TieuDe: t, KhaNang: 3, AnhHuong: 3, TrangThai: "MO" }, null, "Đã thêm rủi ro — bấm vào dòng để chấm mức, giao người phụ trách.")
                  .done(function () { $p.find(".q3-rr-nhanh").trigger("focus"); }); })
          .on("keydown", ".q3-pt-khung", function (e) { if (e.key === "Escape") { e.stopPropagation(); st.ptMo = null; ve(); } })
          .on("change", "[data-k='pt-them']", function () {
              if (!this.value) return; var ds = ptGoc(); ds.push({ DongId: st.ptMo, TruocId: this.value, TreNgay: 0 }); luuPt(ds);
          })
          .on("change", "[data-k='pt-tre']", function () {
              var t = HOA($(this).attr("data-truoc")), v = Math.round(+this.value || 0);
              if (v < -365 || v > 365) { bao("Số ngày trễ phải từ −365 đến 365.", true); this.value = this.defaultValue; return; }
              luuPt(ptGoc().map(function (r) { if (HOA(r.DongId) === HOA(st.ptMo) && HOA(r.TruocId) === t) r.TreNgay = v; return r; }));
          })
          .on("click", "[data-k='pt-bo']", function () {
              var t = HOA($(this).attr("data-truoc")); luuPt(ptGoc().filter(function (r) { return !(HOA(r.DongId) === HOA(st.ptMo) && HOA(r.TruocId) === t); }));
          })
          .on("click", "[data-k='pt-doi']", function () {
              if (!ctx.coKh || khoa()) return; var n = doiTheoPt();
              if (n) { sua(); ve(); bao("Đã dời ngày " + n + " công việc theo phụ thuộc — bấm Lưu để ghi (Ctrl+Z để hoàn tác)."); } else bao("Không có công việc nào cần dời.");
          })
          .on("click", "[data-k='nt-den']", function () {
              var id = $(this).attr("data-id"); st.con = "ct"; st.loc = ""; ve();
              var tr_ = $p.find(".q3-excel tr[data-id='" + id + "']")[0];
              if (tr_) { tr_.scrollIntoView({ block: "center" }); $(tr_).addClass("q3-nt-to"); setTimeout(function () { $(tr_).removeClass("q3-nt-to"); }, 2000); }
          })
          .on("click", "[data-k='chi']", function () { var x = timDong(this); if (!x) return; st.moChi = st.moChi === x.Id ? null : x.Id; ve(); })
          .on("click", "[data-k='chi-ps']", function () { st.moChi = st.moChi === "__ps" ? null : "__ps"; ve(); })
          .on("change", ".q3-chi [data-c]", function () {
              var k = chiDong1(this), f = $(this).data("c"); if (!k) return;
              if (f === "TrangThaiId") k[f] = +this.value;
              else if (/KhoiLuongDat|DonGiaChi|ThanhTienThucTe/.test(f)) { k[f] = so(this.value); if (f !== "ThanhTienThucTe" && so(k.KhoiLuongDat) != null && so(k.DonGiaChi) != null) k.ThanhTienThucTe = Math.round(so(k.KhoiLuongDat) * so(k.DonGiaChi)); }
              else k[f] = this.value;
              k._sua = true; ve();
          })
          .on("click", "[data-k='chi-them']", function () {
              var d = chiDs($(this)).dong; st.kc = st.kc || [];
              st.kc.unshift({ Id: uid().toUpperCase(), DongKeHoachId: d, NgayChi: iso(new Date()), NoiDungChi: "", TrangThaiId: 1, _moi: true, _sua: true }); ve();
              $p.find(".q3-chi[data-dong='" + (d || "") + "'] tbody tr").first().find("[data-c='NoiDungChi']").trigger("focus");
          })
          .on("click", "[data-k='chi-xoa']", function () { var k = chiDong1(this); if (!k) return; if (k._moi) st.kc = st.kc.filter(function (y) { return y !== k; }); else k._xoa = true; ve(); })
          .on("click", "[data-k='chi-huy']", function () {   // bỏ thay đổi chưa lưu của nhóm này (không nạp lại cả kế hoạch → giữ phần kế hoạch đang sửa)
              var g = chiDs($(this)), goc = {}; (st.kcGoc || []).forEach(function (k) { goc[k.Id] = k; });
              st.kc = st.kc.filter(function (k) { return !(k._moi && g.ds.indexOf(k) >= 0); }).map(function (k) { return g.ds.indexOf(k) >= 0 && goc[k.Id] ? $.extend({}, goc[k.Id]) : k; }); ve();
          })
          .on("click", "[data-k='chi-luu']", function () {
              if (!ctx.coKh) return bao("Bạn chỉ có quyền xem.", true);
              var g = chiDs($(this)), gui = g.ds.filter(function (k) { return (k._sua || k._moi) && !k._xoa; }), xoa = g.ds.filter(function (k) { return k._xoa && !k._moi; });
              var thieu = gui.filter(function (k) { return !String(k.NoiDungChi || "").trim() || so(k.ThanhTienThucTe) == null; });
              if (thieu.length) return bao("Mỗi khoản chi cần nội dung và thành tiền (hoặc khối lượng × đơn giá).", true);
              if (xoa.length && !confirm("Xoá " + xoa.length + " khoản chi khỏi «Ghi nhận chi phí»? (Phục hồi được ở Tiện ích › Lịch sử ghi nhận chi phí)")) return;
              var ds = gui.map(function (k) { return { Id: k.Id, DongKeHoachId: g.dong || (k.DongKeHoachId && k.DongKeHoachId !== RONG ? k.DongKeHoachId : null) /* khoản theo dòng KH kinh phí khác giữ nguyên dòng */, NgayChi: k.NgayChi || null, NoiDungChi: k.NoiDungChi, KhoiLuongDat: so(k.KhoiLuongDat), DonGiaChi: so(k.DonGiaChi), ThanhTienThucTe: so(k.ThanhTienThucTe), TrangThaiId: k.TrangThaiId === 0 ? 0 : 1, GhiChu: k.GhiChu || null }; });
              goi("khth-chi-luu", { DuAnId: ctx.id(), DanhSach: JSON.stringify({ Chi: ds, Xoa: xoa.map(function (k) { return k.Id; }) }) })
                  .done(function (r) { st.kc = ((r && r.KhoanChi) || []).map(function (x) { return $.extend({}, x); }); st.kcGoc = ((r && r.KhoanChi) || []).map(function (x) { return $.extend({}, x); }); ve(); bao("Đã ghi nhận chi phí."); $(document).trigger("sb:duAnDaLuu", [ctx.id()]); })
                  .fail(function (m) { bao(m, true); });
          })
          .on("click", "[data-k='ls-chi']", function () { $p.find(".q3-menu").prop("hidden", true); me.lichSuChi(); })
          .on("click", "[data-k='them-cv']", function () { chonCvNhieu(null); })
          .on("click", "[data-k='them-con']", function () { var x = timDong(this); if (x) chonCvNhieu(x.Id); })
          .on("click", "[data-k='xoa']", function () {
              var x = timDong(this); if (!x) return; var con = cuaCha(x.Id);
              if (con.length && !confirm("Xoá hạng mục «" + (x.TenGoi || "") + "» cùng " + con.length + " công việc?")) return;
              st.dong = st.dong.filter(function (y) { return y.Id !== x.Id && y.ChaId !== x.Id; }); sua(); ve();
          })
          .on("click", "[data-k='len']", function () {
              var x = timDong(this); if (!x) return;
              var nhom = x.ChaId ? cuaCha(x.ChaId) : cha(), i = nhom.indexOf(x); if (i <= 0) return;
              var a = st.dong.indexOf(nhom[i - 1]), b = st.dong.indexOf(x); st.dong.splice(b, 1); st.dong.splice(a, 0, x);
              if (!x.ChaId) { var con = cuaCha(x.Id); st.dong = st.dong.filter(function (y) { return y.ChaId !== x.Id; }); var k = st.dong.indexOf(x); Array.prototype.splice.apply(st.dong, [k + 1, 0].concat(con)); }
              sua(); ve();
          })
          .on("click", "[data-k='gan-cv']", function () { var x = timDong(this); if (x) chonCv(x); })
          .on("click", "[data-k='tienich']", function (e) { e.stopPropagation(); var $m = $(this).next(".q3-menu"); $m.prop("hidden", !$m.prop("hidden")); })
          .on("click", ".q3-menu button", function () { $(this).closest(".q3-menu").prop("hidden", true); tienIch(this.getAttribute("data-k")); });
        $(document).on("click.q3menu", function () { $p.find(".q3-menu").prop("hidden", true); });

        function napCv() {
            if (st.cv) return $.Deferred().resolve().promise();
            return $.ajax({ url: "/CongViec/GetList_Combobox", type: "GET", dataType: "json", global: false }).done(function (r) {
                st.cvDs = ($.isArray(r) ? r : (r && r.Data) || []).map(function (x) { return { Id: x.Value || x.value, Ten: x.Text || x.text }; });
                st.cv = {}; st.cvDs.forEach(function (x) { st.cv[x.Id] = x.Ten; st.cv[String(x.Id).toUpperCase()] = x.Ten; st.cv[String(x.Id).toLowerCase()] = x.Ten; });   // mã định danh từ máy chủ có thể khác hoa / thường
            });
        }
        function goiYCv(o) {
            var cha_ = $(o).closest("tr").data("cha"), ma_ = $(o).closest("tr").data("ma"), q = (w.sbBoDau ? sbBoDau(o.value || "") : o.value || "").toLowerCase(), co = {};
            st.dong.forEach(function (y) { if (y.CongViecId && y.ChaId === cha_) co[String(y.CongViecId).toUpperCase()] = 1; });
            var l = st.cvDs.filter(function (c) { return !co[String(c.Id).toUpperCase()] && (!q || (w.sbBoDau ? sbBoDau(c.Ten || "") : c.Ten || "").toLowerCase().indexOf(q) >= 0); }).slice(0, 30);
            $(".q3-goiy-cv").remove();
            var r = o.getBoundingClientRect(), $g = $("<div class='q3-goiy-cv' role='listbox'>" + (l.length ? l.map(function (c, i) { return "<button type='button' role='option' data-cv='" + E(c.Id) + "'" + (i === 0 ? " class='on'" : "") + ">" + E(c.Ten) + "</button>"; }).join("")
                : "<p class='q3-rong'>Không có trong danh mục Công việc" + (q ? " — thêm ở màn Công việc trước" : "") + ".</p>") + "</div>").appendTo(document.body);
            var cao = Math.min(280, $g.outerHeight()), duoi = window.innerHeight - r.bottom > cao + 8;
            $g.css({ left: r.left, top: duoi ? r.bottom + 2 : Math.max(4, r.top - cao - 2), width: Math.max(r.width, 320) });
            $g.on("mousedown", "[data-cv]", function (e) { e.preventDefault(); themCvSheet(cha_, this.getAttribute("data-cv"), ma_); });
        }
        function themCvSheet(chaId, cvId, ma) {
            $(".q3-goiy-cv").remove(); if (!cvId) return;
            var hm = chaId ? st.dong.filter(function (y) { return y.Id === chaId; })[0] : null;
            if (!hm && ma) {   // hạng mục chính theo Bảng giá chưa dự trù → tạo hạng mục (tên + mã loại theo Bảng giá)
                hm = { Id: uid(), ChaId: null, TenGoi: tenMa(String(ma)) || String(ma), DVT: "", MaDichVu: String(ma), TuNgay: st.da.BatDau || "", DenNgay: st.da.KetThuc || "" };
                st.dong.push(hm); chaId = hm.Id;
            }
            if (!hm) return;
            var tu = gop(hm).DenNgay, x = { Id: uid(), ChaId: chaId, CongViecId: cvId, TenGoi: st.cv[cvId] || "", DVT: "", TuNgay: cuaCha(chaId).length && tu ? congLV(tu, 1) : hm.TuNgay || st.da.BatDau || iso(new Date()) };
            st.dong.push(x); xep(); sua(); ve();
            var $o = $p.find("tr[data-id='" + x.Id + "'] [data-f='KhoiLuong']"); if ($o.length) { $o.trigger("focus"); $o[0].select && $o[0].select(); }
        }
        function chonCv(x) {
            napCv().done(function () {
                var $n = moHop("Gắn công việc danh mục — «" + (x.TenGoi || "") + "»", "<div class='q3-tim q3-tim-rong'><i class='far fa-search'></i><input class='q3-o' placeholder='Gõ để tìm công việc' autofocus></div><div class='q3-chon'></div>" +
                    "<p class='q3-ghi'>Công việc danh mục là đơn vị đo nhỏ nhất: chấm công sản lượng, giao việc, chi phí cùng tính theo đây. Chưa có trong danh mục → thêm ở màn Công việc.</p>");
                function loc(q) {
                    q = (w.sbBoDau ? sbBoDau(q || "") : q || "").toLowerCase();
                    var ds = st.cvDs.filter(function (c) { return !q || (w.sbBoDau ? sbBoDau(c.Ten || "") : c.Ten || "").toLowerCase().indexOf(q) >= 0; }).slice(0, 60);
                    $n.find(".q3-chon").html(ds.length ? ds.map(function (c) { return "<button type='button' data-cv='" + E(c.Id) + "'" + (String(c.Id).toUpperCase() === String(x.CongViecId || "").toUpperCase() ? " class='on'" : "") + ">" + E(c.Ten) + "</button>"; }).join("") : "<p class='q3-rong'>Không tìm thấy.</p>");
                }
                loc(x.TenGoi && !x.CongViecId ? "" : "");
                $n.on("input", "input", function () { loc(this.value); })
                  .on("click", "[data-cv]", function () { x.CongViecId = this.getAttribute("data-cv"); x.TenGoi = st.cv[x.CongViecId] || x.TenGoi; $n.remove(); sua(); ve(); });
                setTimeout(function () { $n.find("input").trigger("focus"); }, 50);
            }).fail(function () { bao("Không tải được danh mục công việc.", true); });
        }
        /* Thêm công việc: tick nhiều công việc trong danh mục → thêm vào hạng mục chọn (tên theo danh mục, không gõ) */
        function chonCvNhieu(chaId) {
            napCv().done(function () {
                var ds = cha(), chon = {};
                var $n = moHop("Thêm công việc từ danh mục", "<div class='q3-cvn-dau'><label>Vào hạng mục <select class='q3-o' data-hm>" +
                    ds.map(function (c) { return "<option value='" + E(c.Id) + "'" + (c.Id === (chaId || (ds.length ? ds[ds.length - 1].Id : "")) ? " selected" : "") + ">" + E(c.TenGoi || "(chưa đặt tên)") + "</option>"; }).join("") +
                    "<option value='__moi'" + (ds.length ? "" : " selected") + ">＋ Hạng mục mới</option></select></label><input class='q3-o' data-hmten placeholder='Tên hạng mục mới'" + (ds.length ? " hidden" : "") + "></div>" +
                    "<div class='q3-tim q3-tim-rong'><i class='far fa-search'></i><input class='q3-o' data-q placeholder='Gõ để tìm công việc trong danh mục'></div><div class='q3-chon q3-chon-nhieu'></div>" +
                    "<div class='q3-cvn-chan'><span data-dem>Chưa chọn công việc nào</span><button type='button' class='btn btn-primary q3-nut' data-them disabled><i class='far fa-plus'></i> Thêm vào kế hoạch</button></div>" +
                    "<p class='q3-ghi'>Công việc lấy từ danh mục Công việc (đơn vị đo nhỏ nhất cho chấm công sản lượng, giao việc, chi phí). Chưa có thì thêm ở màn Công việc.</p>");
                var daCo = {}; st.dong.forEach(function (y) { if (y.CongViecId && y.ChaId === ($n.find("[data-hm]").val() || "")) daCo[String(y.CongViecId).toUpperCase()] = 1; });
                function dem() { var n = Object.keys(chon).length; $n.find("[data-dem]").text(n ? "Đã chọn " + n + " công việc" : "Chưa chọn công việc nào"); $n.find("[data-them]").prop("disabled", !n); }
                function loc(q) {
                    q = (w.sbBoDau ? sbBoDau(q || "") : q || "").toLowerCase();
                    var hm = $n.find("[data-hm]").val(), co = {}; st.dong.forEach(function (y) { if (y.CongViecId && y.ChaId === hm) co[String(y.CongViecId).toUpperCase()] = 1; });
                    var l = st.cvDs.filter(function (c) { return !q || (w.sbBoDau ? sbBoDau(c.Ten || "") : c.Ten || "").toLowerCase().indexOf(q) >= 0; }).slice(0, 80);
                    $n.find(".q3-chon").html(l.length ? l.map(function (c) { var da = co[String(c.Id).toUpperCase()]; return "<button type='button' data-cv='" + E(c.Id) + "' class='" + (chon[c.Id] ? "on" : "") + "'" + (da ? " disabled title='Đã có trong hạng mục này'" : "") + "><i class='far fa-" + (chon[c.Id] || da ? "check-square" : "square") + "'></i> " + E(c.Ten) + (da ? " <small>(đã có)</small>" : "") + "</button>"; }).join("") : "<p class='q3-rong'>Không tìm thấy.</p>");
                }
                loc("");
                $n.on("input", "[data-q]", function () { loc(this.value); })
                  .on("change", "[data-hm]", function () { $n.find("[data-hmten]").prop("hidden", this.value !== "__moi"); loc($n.find("[data-q]").val()); })
                  .on("click", "[data-cv]", function () { var id = this.getAttribute("data-cv"); if (chon[id]) delete chon[id]; else chon[id] = 1; loc($n.find("[data-q]").val()); dem(); })
                  .on("click", "[data-them]", function () {
                      var hm = $n.find("[data-hm]").val();
                      if (hm === "__moi") {
                          var ten = String($n.find("[data-hmten]").val() || "").trim();
                          if (!ten) { bao("Nhập tên hạng mục mới.", true); $n.find("[data-hmten]").trigger("focus"); return; }
                          var c = { Id: uid(), ChaId: null, TenGoi: ten, DVT: "", TuNgay: st.da.BatDau || "", DenNgay: st.da.KetThuc || "" }; st.dong.push(c); hm = c.Id;
                      }
                      var ids = Object.keys(chon), tu = gop(st.dong.filter(function (y) { return y.Id === hm; })[0] || {}).DenNgay;
                      ids.forEach(function (id) {
                          var x = { Id: uid(), ChaId: hm, CongViecId: id, TenGoi: st.cv[id] || "", DVT: "", TuNgay: cuaCha(hm).length && tu ? congLV(tu, 1) : st.da.BatDau || iso(new Date()) };
                          st.dong.push(x);
                      });
                      $n.remove(); sua(); ve(); bao("Đã thêm " + ids.length + " công việc — nhập khối lượng, năng suất, nhân sự, chi phí rồi Lưu.");
                  });
                setTimeout(function () { $n.find(ds.length ? "[data-q]" : "[data-hmten]").trigger("focus"); }, 50);
            }).fail(function () { bao("Không tải được danh mục công việc.", true); });
        }
        function tienIch(k) {
            if (k === "pb") { st.con = "pb"; ve(); return; }
            if (k === "tu-hd") {
                if (!st.hmHd.length) return bao("Chưa có hạng mục hợp đồng — lập ở tab «Giá trị hợp đồng».", true);
                var them = 0;
                st.hmHd.forEach(function (h) { var m = h.MaDichVu ? String(h.MaDichVu).toUpperCase() : null; if (st.dong.some(function (x) { return !x.ChaId && (x.HangMucHdId === h.Id || x.TenGoi === h.NoiDung || (m && x.MaDichVu === m)); })) return; st.dong.push({ Id: uid(), ChaId: null, HangMucHdId: h.Id, TenGoi: h.NoiDung, DVT: h.DVT, KhoiLuong: h.SoLuong, MaDichVu: m }); them++; });
                sua(); ve(); bao(them ? "Đã thêm " + them + " hạng mục từ hợp đồng." : "Các hạng mục hợp đồng đã có trong kế hoạch.");
            } else if (k === "tinh-ngay") {
                var n = 0; st.dong.filter(la).forEach(function (x) { if (tinhNgay(x, true)) n++; });
                if (n) { sua(); ve(); } bao(n ? "Đã tính lại ngày kết thúc cho " + n + " công việc (khối lượng ÷ (năng suất × nhân sự))." : "Cần khối lượng, năng suất, nhân sự và ngày bắt đầu.", !n);
            } else if (k === "mau") {
                taiExcel("Mau_KeHoachThucHien.xlsx", ["STT", "Hạng mục / Công việc", "ĐVT", "Khối lượng", "Năng suất (ĐV/ngày)", "Nhân sự", "Máy móc", "Từ ngày", "Đến ngày", "Chi phí (đồng)"],
                    [["1", "Chỉnh lý tài liệu", "mét", 156, "", "", "", "", "", ""], ["1.1", "Vận chuyển, phân loại", "mét", 156, 2, 4, 0, "15/12/2026", "", 120000000], ["2", "Số hoá tài liệu", "trang A4", 460000, "", "", "", "", "", ""], ["2.1", "Scan tài liệu", "trang A4", 460000, 3000, 5, 5, "15/01/2027", "", 300000000]]);
            } else if (k === "excel") nhapExcel();
            else if (k === "xuat") {
                var rows = [], tt_ = dongTheoMuc();
                tt_.ds.forEach(function (x) { var g = gop(x); rows.push([tt_.so[HOA(x.Id)].join("."), x.TenGoi, x.DVT, so(x.KhoiLuong), so(x.NangSuat), x.ChaId || !cuaCha(x.Id).length ? so(x.NhanSu) : g.NhanSu, x.ChaId || !cuaCha(x.Id).length ? so(x.MayMoc) : g.MayMoc, ddmm(g.TuNgay || x.TuNgay), ddmm(g.DenNgay || x.DenNgay), x.ChaId || !cuaCha(x.Id).length ? so(x.ChiPhi) : g.ChiPhi, Math.round(tienDo(x) || 0)]); });
                taiExcel("KeHoachThucHien_" + (ctx.ma() || "DuAn") + ".xlsx", ["STT", "Hạng mục / Công việc", "ĐVT", "Khối lượng", "Năng suất (ĐV/ngày)", "Nhân sự", "Máy móc", "Từ ngày", "Đến ngày", "Chi phí (đồng)", "Tiến độ (%)"], rows);
            } else if (k === "word") moVanBan();
            else if (k === "msp") xuatMsp();
            else if (k === "ics") moIcs();
            else if (k === "doi-lich") moDoiLich();
            else if (k === "in-gantt") inGantt();
            else if (k === "hop-tuan") inHopTuan();
            else if (k === "baocao") baoCaoTinhTrang();
            else if (k === "tiendo") { st.con = "ct"; st.tdMo = true; ve(); }
            else if (k === "moc") { st.con = "gantt"; st.mocMo = "ds"; ve(); }
            else if (k === "lich") { st.lichMo = true; ve(); $p.find("[data-k='lich-loai']").trigger("focus"); }
            else if (k === "ls") me.lichSu();
        }
        /* 15/12: Xuất tệp tiến độ .xml theo lược đồ XML công khai (MSPDI) — chủ dự án «tích hợp miễn phí, tránh bản quyền»: tự sinh chuỗi XML,
           KHÔNG dùng thư viện / SDK trả phí; người dùng mở bằng phần mềm miễn phí mã nguồn mở ProjectLibre / GanttProject (MS Project đọc được nếu đã có). Hạng mục = công việc tóm tắt,
           công việc con = việc thường; giữ nguyên ngày (đặt chế độ thủ công), phụ thuộc kết thúc → bắt đầu + trễ ngày, chi phí, % tiến độ. Chỉ đọc. */
        /* 15/12 «In biểu đồ tiến độ»: bảng tiến độ + Gantt khổ A3 / A4 ngang để ký, gửi chủ đầu tư. KHÔNG có số tiền. In bằng trình duyệt, tiêu đề cột lặp lại mỗi trang;
           quan hệ việc trước – sau ghi ở cột «Làm sau việc» (mũi tên không in vì sẽ đứt khi sang trang). Lấy theo số đang hiện trên màn, in cả kế hoạch (không theo bộ lọc / thu gọn). */
        function inGantt() {
            xep();
            var tt_ = dongTheoMuc(), viec = tt_.ds.filter(function (x) { return !x._moi; }), la_ = viec.filter(la), t = tongHop(), hn = iso(new Date());
            if (!la_.some(function (x) { return x.TuNgay && x.DenNgay; })) return bao("Nhập ngày bắt đầu / kết thúc cho công việc rồi mới in được biểu đồ.", true);
            var moc = mocDs(), tu = t.tu, den = t.den; moc.forEach(function (m) { var g = String(m.Ngay).slice(0, 10); if (g < tu) tu = g; if (g > den) den = g; });
            var a = dn(tu), b = dn(den); a = new Date(a.getFullYear(), a.getMonth(), 1); b = new Date(b.getFullYear(), b.getMonth() + 1, 0);   // tròn tháng cho dễ đọc
            var n = Math.round((b - a) / 864e5) + 1, pt = function (d) { return (Math.round((d - a) / 864e5) / n * 100).toFixed(3); }, coTuan = n <= 190;
            var thang = "", ke = "", d = new Date(a), so_ = {};
            var nhieu = n > 500;   // dài trên ~16 tháng: chia theo quý cho nhãn khỏi bị cắt
            while (d <= b) { var e2 = new Date(d.getFullYear(), d.getMonth() + (nhieu ? 3 - d.getMonth() % 3 : 1), 1), het = e2 > b ? n : Math.round((e2 - a) / 864e5), tr0 = +pt(d);
                thang += "<span style='left:" + tr0 + "%;width:" + (het / n * 100 - tr0).toFixed(3) + "%'>" + (nhieu ? "Q" + (Math.floor(d.getMonth() / 3) + 1) + "/" + d.getFullYear() : n > 280 ? (d.getMonth() + 1) + "/" + String(d.getFullYear()).slice(2) : n > 190 ? (d.getMonth() + 1) + "/" + d.getFullYear() : "Tháng " + (d.getMonth() + 1) + "/" + d.getFullYear()) + "</span>";
                if (tr0 > 0) ke += "<u style='left:" + tr0 + "%'></u>"; d = e2; }
            var tuan = ""; if (coTuan) { d = new Date(a); d.setDate(d.getDate() + (8 - d.getDay()) % 7); while (d <= b) { if (n - Math.round((d - a) / 864e5) >= 4) tuan += "<span style='left:" + pt(d) + "%'>" + d.getDate() + "</span>"; ke += "<u class='t' style='left:" + pt(d) + "%'></u>"; d.setDate(d.getDate() + 7); } }
            if (hn >= iso(a) && hn <= iso(b)) ke += "<u class='nay' style='left:" + pt(dn(hn)) + "%'></u>";
            var LM = function (k) { var r = "", v = [[100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]; v.forEach(function (q) { while (k >= q[0]) { r += q[1]; k -= q[0]; } }); return r; };
            viec.forEach(function (x) { var q = tt_.so[HOA(x.Id)]; so_[HOA(x.Id)] = LM(q[0]) + (q[1] ? "." + q[1] : ""); });
            var coPt = ptDs().length > 0, cp = cpm(), coNph = la_.some(function (x) { var p = nphCua(x); return p && p.Ten; });
            var ngay = function (s) { return s ? ddmm(s) : ""; };
            var hang = viec.map(function (x) {
                var g = gop(x), lq = la(x), u = lq ? x.TuNgay : g.TuNgay, v = lq ? x.DenNgay : g.DenNgay, p = tienDo(x) || 0, gang = coPt && lq && cp.gang[HOA(x.Id)], sl = u && v ? soLV(u, v) : null, np = lq && nphCua(x);
                return "<tr class='" + (x.ChaId ? "con" : "hm") + "'><td class='g st'>" + (x.ChaId ? so_[HOA(x.Id)].split(".")[1] : so_[HOA(x.Id)]) + "</td><td class='ten'>" + E(x.TenGoi || "") + "</td>" + (coNph ? "<td class='nph'>" + E(np && np.Ten || "") + "</td>" : "") +
                    "<td class='g'>" + ngay(u) + "</td><td class='g'>" + ngay(v) + "</td><td class='g'>" + (sl || "") + "</td>" + (coPt ? "<td class='g'>" + (lq ? E(ptTruoc(x).map(function (q) { return (so_[HOA(q.truoc.Id)] || "") + (q.tre ? (q.tre > 0 ? " +" : " ") + q.tre + " ngày" : ""); }).join(", ")) : "") + "</td>" : "") +
                    "<td class='g pc'>" + fs(p, 0) + "%</td><td class='bd'>" + ke + (u && v ? "<i class='th" + (lq ? "" : " tong") + (gang ? " gang" : "") + "' style='left:" + pt(dn(u)) + "%;width:" + Math.max(0.5, (Math.round((dn(v) - dn(u)) / 864e5) + 1) / n * 100).toFixed(3) + "%'><b style='width:" + Math.min(100, p) + "%'></b></i>" : "") + "</td></tr>";
            }).join("");
            var cotMoc = (coNph ? 1 : 0) + (coPt ? 1 : 0);
            var hMoc = moc.length ? "<tr class='hm moc'><td class='g'>◆</td><td class='ten'>Mốc quan trọng</td>" + "<td></td>".repeat(3 + cotMoc) + "<td class='pc'></td><td class='bd'>" + ke + "</td></tr>" + moc.map(function (m) { var g = String(m.Ngay).slice(0, 10);
                return "<tr class='con moc'><td></td><td class='ten'>" + E(m.Ten) + "</td>" + (coNph ? "<td></td>" : "") + "<td></td><td class='g'>" + ngay(g) + "</td><td></td>" + (coPt ? "<td></td>" : "") + "<td class='pc'></td><td class='bd'>" + ke + "<em style='left:" + pt(dn(g)) + "%'></em></td></tr>"; }).join("") : "";
            var l = lich(), bn = "<header><div><h1 contenteditable='true'>BẢNG TIẾN ĐỘ THỰC HIỆN</h1><p>" + E(ctx.ten() || "") + (ctx.ma && ctx.ma() ? " · " + E(ctx.ma()) : "") + "</p></div><div class='tt'>Thời gian: <b>" + ngay(t.tu) + " – " + ngay(t.den) + "</b> (" + soLV(t.tu, t.den) + " ngày" + (coLich() ? " làm việc, " + LICH_TEN[l.loai] : "") + ")<br>Ngày lập: " + ddmm(hn) + "</div></header>" +
                "<table><colgroup><col class='c-stt'><col class='c-ten'>" + (coNph ? "<col class='c-nph'>" : "") + "<col class='c-ng'><col class='c-ng'><col class='c-sn'>" + (coPt ? "<col class='c-pt'>" : "") + "<col class='c-pc pc'><col></colgroup><thead><tr><th>STT</th><th>Hạng mục / Công việc</th>" + (coNph ? "<th>Phụ trách</th>" : "") + "<th>Bắt đầu</th><th>Kết thúc</th><th>Số ngày</th>" + (coPt ? "<th>Làm sau việc</th>" : "") + "<th class='pc'>Xong</th><th class='truc" + (coTuan ? " hai" : "") + "'><div class='thang'>" + thang + "</div>" + (coTuan ? "<div class='tuan'>" + tuan + "</div>" : "") + "</th></tr></thead><tbody>" + hang + hMoc + "</tbody></table>" +
                "<div class='cg'><span><i class='m'></i>Công việc</span><span class='pc'><i class='m x'></i>Phần đã xong</span><span><i class='m t'></i>Hạng mục</span>" + (coPt ? "<span class='gg'><i class='m g'></i>Đường găng (chậm là chậm cả dự án)</span>" : "") + (moc.length ? "<span><i class='m k'></i>Mốc quan trọng</span>" : "") + (hn >= iso(a) && hn <= iso(b) ? "<span class='nn'><i class='m n'></i>Ngày lập</span>" : "") + "</div>" +
                "<div class='ky'><div><b contenteditable='true'>ĐẠI DIỆN CHỦ ĐẦU TƯ</b><small>(Ký, ghi rõ họ tên)</small></div><div><b contenteditable='true'>ĐẠI DIỆN ĐƠN VỊ THỰC HIỆN</b><small>(Ký, ghi rõ họ tên)</small></div><div><b contenteditable='true'>NGƯỜI LẬP</b><small>(Ký, ghi rõ họ tên)</small></div></div>";
            var css = "*{box-sizing:border-box;-webkit-print-color-adjust:exact;print-color-adjust:exact}body{font:11px/1.35 Arial,Helvetica,sans-serif;margin:0;color:#111;background:#e5e7eb}.giay{width:277mm;margin:14px auto;background:#fff;padding:8mm;box-shadow:0 1px 4px rgba(0,0,0,.2);box-sizing:content-box}body.a3 .giay{width:400mm}body.a3{font-size:12.5px}" +
                ".thanh{position:sticky;top:0;z-index:9;display:flex;flex-wrap:wrap;gap:8px 14px;align-items:center;padding:10px 16px;background:#fff;border-bottom:1px solid #ddd;font-size:13px}.thanh label{display:inline-flex;gap:6px;align-items:center;min-height:41px;cursor:pointer}.thanh input{width:18px;height:18px}.thanh select,.thanh button{min-height:41px;padding:0 14px;border:1px solid #bbb;border-radius:8px;background:#fff;font-size:13px;cursor:pointer}.thanh s{flex:1}.thanh .chinh{background:#1f6feb;border-color:#1f6feb;color:#fff}" +
                "header{display:flex;justify-content:space-between;align-items:flex-end;gap:16px;margin-bottom:8px}h1{font-size:1.6em;margin:0}header p{margin:2px 0 0;font-size:1.1em}.tt{text-align:right;white-space:nowrap}" +
                "table{border-collapse:collapse;width:100%;table-layout:fixed}th,td{border:1px solid #9ca3af;padding:3px 4px;vertical-align:middle;overflow-wrap:break-word}thead{display:table-header-group}tr{break-inside:avoid}th{background:#eef1f5;text-align:center}.g{text-align:center}.st,th:first-child{white-space:nowrap}.hm td{font-weight:700;background:#f7f8fa}.con .ten{padding-left:12px}" +
                ".c-stt{width:11mm}.c-ten{width:58mm}.c-nph{width:26mm}.c-ng{width:18.5mm}.c-sn{width:11mm}.c-pt{width:20mm}.c-pc{width:11mm}.a3 .c-ten{width:84mm}.a3 .c-nph{width:36mm}.a3 .c-ng{width:22mm}.a3 .c-pt{width:26mm}.a3 .c-sn,.a3 .c-pc{width:14mm}" +
                ".truc{padding:0;position:relative;height:22px}.truc.hai{height:34px}.thang,.tuan{position:absolute;left:0;right:0;top:0;bottom:0;overflow:hidden}.hai .thang{bottom:auto;height:18px;border-bottom:1px solid #9ca3af}.tuan{top:18px}.thang span{position:absolute;top:0;bottom:0;display:grid;place-items:center;overflow:hidden;white-space:nowrap;border-left:1px solid #9ca3af;font-size:.92em}.thang span:first-child{border-left:0}.tuan span{position:absolute;font-weight:400;font-size:.85em;padding-left:2px;line-height:16px}" +
                "td.bd{position:relative;padding:0;height:20px;overflow:hidden}.bd u{position:absolute;top:0;bottom:0;border-left:1px solid #c3c8d0}.bd u.t{border-left:1px solid #eceff3}.bd u.nay{border-left:1.5px dashed #dc2626;z-index:2}.bd .th{position:absolute;top:50%;height:11px;margin-top:-5.5px;background:#a9c7f5;border:1px solid #2f6fd0;border-radius:2px;overflow:hidden}.bd .th b{display:block;height:100%;background:#2f6fd0}.bd .th.tong{height:6px;margin-top:-3px;background:#4b5563;border-color:#4b5563;border-radius:0}.bd .th.tong b{background:#111}.bd .th.gang{background:#f6b8b8;border-color:#c81e1e}.bd .th.gang b{background:#c81e1e}" +
                ".bd em{position:absolute;top:50%;width:9px;height:9px;margin:-4.5px 0 0 -4.5px;background:#111;transform:rotate(45deg)}" +
                ".cg{display:flex;flex-wrap:wrap;gap:4px 18px;margin-top:6px}.cg span{display:inline-flex;gap:5px;align-items:center}.m{display:inline-block;width:22px;height:9px;background:#a9c7f5;border:1px solid #2f6fd0;border-radius:2px}.m.x{background:#2f6fd0}.m.t{height:5px;background:#4b5563;border-color:#4b5563}.m.g{background:#f6b8b8;border-color:#c81e1e}.m.k{width:8px;height:8px;background:#111;border:0;border-radius:0;transform:rotate(45deg)}.m.n{width:0;height:12px;border:0;border-left:1.5px dashed #dc2626;border-radius:0}" +
                ".ky{display:grid;grid-template-columns:repeat(3,1fr);text-align:center;margin-top:10mm;min-height:30mm;break-inside:avoid}.ky small{display:block;color:#444;font-style:italic}" +
                ".kpc .pc{display:none}.kpc .bd .th b{display:none}.kgang .bd .th.gang{background:#a9c7f5;border-color:#2f6fd0}.kgang .bd .th.gang b{background:#2f6fd0}.kgang .gg,.kky .ky,.knay .nay,.knay .nn{display:none}.khm tr.con:not(.moc){display:none}" +
                "@media print{body{background:#fff}.thanh{display:none}.giay,body.a3 .giay{width:auto;margin:0;padding:0;box-shadow:none}}";
            var w2 = window.open("", "_blank"); if (!w2) { bao("Trình duyệt chặn cửa sổ in — cho phép cửa sổ bật lên rồi thử lại.", true); return; }
            var o = function (k, ten, bat) { return "<label><input type='checkbox' data-c='" + k + "'" + (bat ? " checked" : "") + ">" + ten + "</label>"; };
            w2.document.write("<!DOCTYPE html><html lang='vi'><head><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'><title>Tiến độ — " + E(ctx.ten() || "Dự án") + "</title><style>" + css + "</style><style id='kho'>@page{size:A4 landscape;margin:10mm}</style></head><body>" +
                "<div class='thanh'><select id='giay' aria-label='Khổ giấy'><option value='A4'>A4 ngang</option><option value='A3'>A3 ngang</option></select>" + o("khm", "Công việc con", 1) + o("kpc", "% đã xong", 1) + (coPt ? o("kgang", "Đường găng", 1) : "") + o("knay", "Vạch ngày lập", 1) + o("kky", "Ô ký", 1) +
                "<s></s><button type='button' onclick='window.close()'>Đóng (Esc)</button><button type='button' class='chinh' onclick='window.print()'>In / Lưu PDF</button></div><div class='giay'>" + bn + "</div>" +
                "<script>(function(){var b=document.body,g=document.getElementById('giay');function k(){b.classList.toggle('a3',g.value==='A3');document.getElementById('kho').textContent='@page{size:'+g.value+' landscape;margin:10mm}';}" +
                "g.onchange=k;[].forEach.call(document.querySelectorAll('[data-c]'),function(c){c.onchange=function(){b.classList.toggle(c.getAttribute('data-c'),!c.checked);};});" +
                "document.addEventListener('keydown',function(e){if(e.key==='Escape'&&!(document.activeElement&&document.activeElement.isContentEditable))window.close();});})();<\/script></body></html>");
            w2.document.close(); w2.focus();
        }
        /* 15/12 «Bảng họp tuần» (look-ahead meeting sheet): việc quá hạn / đang làm / sắp bắt đầu trong 1 · 2 · 4 tuần, kèm việc trước chưa xong,
           cột trống ghi kết quả + cam kết. Cùng dữ liệu đang hiện với «Nhìn trước 2 tuần», không có số tiền, không lưu gì. */
        function inHopTuan() {
            xep();
            var hn = iso(new Date()), den = congNgay(hn, 27), tt_ = dongTheoMuc(), ma = {}, hm = {}, thieu = 0, nhom = { qh: [], dang: [], sap: [] }, ng = {};
            var LM = function (k) { var r = ""; [[100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]].forEach(function (q) { while (k >= q[0]) { r += q[1]; k -= q[0]; } }); return r; };
            var viec = tt_.ds.filter(function (x) { return !x._moi; });
            viec.forEach(function (x) { var q = tt_.so[HOA(x.Id)]; ma[HOA(x.Id)] = LM(q[0]) + (q[1] ? "." + q[1] : ""); if (!x.ChaId) hm[HOA(x.Id)] = x.TenGoi; });
            viec.filter(la).forEach(function (x) {
                var p = tienDo(x) || 0, u = x.TuNgay || x.DenNgay, v = x.DenNgay; if (p >= 100) return;
                if (!u) { thieu++; return; }
                var qh = v && v < hn; if (!qh && u > den) return;
                var np = nphCua(x), ten = np && np.Ten || "", cho = ptTruoc(x).filter(function (q) { return (tienDo(q.truoc) || 0) < 100; });
                var chu = [];
                if (qh) chu.push("<b class='do'>Trễ " + (soNgay(v, hn) - 1) + " ngày</b>");
                else if (v === hn) chu.push("<b>Hạn hôm nay</b>");
                if (!qh && u < hn && p === 0) chu.push("Đã đến ngày làm, chưa có tiến độ");
                if (!v) chu.push("Chưa có ngày kết thúc");
                if (cho.length) chu.push("Chờ " + cho.map(function (q) { var tn = String(q.truoc.TenGoi || ""); return ma[HOA(q.truoc.Id)] + " " + E(tn.length > 40 ? tn.slice(0, 38) + "…" : tn) + " (" + fs(tienDo(q.truoc) || 0, 0) + "%)"; }).join(", "));
                ng[ten] = 1;
                nhom[qh ? "qh" : u > hn && p === 0 ? "sap" : "dang"].push({ x: x, p: p, u: x.TuNgay, v: v, ten: ten, chu: chu, sx: qh || u <= hn || p ? v || "9" : u, tuan: qh || u <= congNgay(hn, 6) ? 1 : u <= congNgay(hn, 13) ? 2 : 4 });
            });
            var tong = nhom.qh.length + nhom.dang.length + nhom.sap.length;
            if (!tong) return bao(thieu ? thieu + " công việc chưa nhập ngày nên chưa lập được bảng họp tuần." : "Không có công việc quá hạn, đang làm hay sắp bắt đầu trong 4 tuần tới.", true);
            var khoi = function (k, ten) {
                return "<tbody data-nhom><tr class='nh " + k + "'><td colspan='9'>" + ten + " (<span class='dem'></span>)</td></tr>" + nhom[k].sort(function (a, b) { return a.sx < b.sx ? -1 : a.sx > b.sx ? 1 : 0; }).map(function (o) {
                    var h = o.x.ChaId && hm[HOA(o.x.ChaId)];
                    return "<tr data-v data-t='" + o.tuan + "' data-n='" + E(o.ten) + "'><td class='g'>" + ma[HOA(o.x.Id)] + "</td><td>" + E(o.x.TenGoi || "(chưa đặt tên)") + (h ? "<small>" + E(h) + "</small>" : "") + "</td><td>" + (E(o.ten) || "<i>Chưa giao</i>") + "</td><td class='g'>" + (o.u ? ddmm(o.u) : "") + "</td><td class='g'>" + (o.v ? ddmm(o.v) : "") + "</td><td class='g'>" + fs(o.p, 0) + "%</td><td>" + o.chu.join("<br>") + "</td><td class='tay'></td><td class='tay'></td></tr>"; }).join("") + "</tbody>";
            };
            // mốc: đã trễ hoặc rơi vào khoảng đang xem (không kèm số tiền)
            var moc = mocDs().filter(function (m) { return !m.NgayDat; }).map(function (m) { var q = mocQt(m); return { n: String(m.Ngay).slice(0, 10), t: m.Ten, tt: q.tt, bad: q.lop === "bad" }; })
                .concat(mocTT().filter(function (m) { return m.lop !== "da"; }).map(function (m) { return { n: m.ngay, t: "Thanh toán: " + m.ten, tt: m.tt, bad: m.lop === "bad" }; }))
                .filter(function (m) { return m.n <= den && (m.n >= hn || m.bad); }).sort(function (a, b) { return a.n < b.n ? -1 : 1; });
            var hMoc = moc.length ? "<div class='moc' data-moc><b>Mốc cần đạt:</b> " + moc.map(function (m) { return "<span data-t='" + (m.n <= congNgay(hn, 6) ? 1 : m.n <= congNgay(hn, 13) ? 2 : 4) + "'>" + E(m.t) + " — " + ddmm(m.n) + " (" + E(m.tt) + ")</span>"; }).join("") + "</div>" : "";
            var ten = Object.keys(ng).filter(Boolean).sort(function (a, b) { return a.localeCompare(b, "vi"); });
            var bn = "<header><div><h1 contenteditable='true'>BẢNG CÔNG VIỆC HỌP TUẦN</h1><p>" + E(ctx.ten() || "") + (ctx.ma && ctx.ma() ? " · " + E(ctx.ma()) : "") + "</p></div><div class='tt'>Khoảng xem: <b>" + ddmm(hn) + " – <span id='den'></span></b><br><span id='ai'></span></div></header>" +
                "<p class='dh'>Thành phần dự họp: <span contenteditable='true'></span></p>" +
                "<table><colgroup><col class='c1'><col class='c2'><col class='c3'><col class='c4'><col class='c4'><col class='c5'><col class='c6'><col class='tay'><col class='tay'></colgroup><thead><tr><th>STT</th><th>Công việc</th><th>Phụ trách</th><th>Bắt đầu</th><th>Kết thúc</th><th>Xong</th><th>Cần chú ý</th><th class='tay'>Kết quả / vướng mắc</th><th class='tay'>Cam kết tuần tới</th></tr></thead>" +
                khoi("qh", "Quá hạn chưa xong") + khoi("dang", "Đang làm") + khoi("sap", "Sắp bắt đầu") + "</table><p id='rong' hidden>Không có công việc nào trong khoảng đang chọn.</p>" + hMoc +
                (thieu ? "<p class='mo'>" + thieu + " công việc chưa xong chưa nhập ngày, không có trong bảng.</p>" : "") +
                "<div class='kl tay'><b>Việc cần lãnh đạo quyết định / kết luận họp:</b><div contenteditable='true'></div></div>";
            var css = "*{box-sizing:border-box;-webkit-print-color-adjust:exact;print-color-adjust:exact}[hidden]{display:none!important}body{font:12px/1.4 Arial,Helvetica,sans-serif;margin:0;color:#111;background:#e5e7eb}.khung{overflow-x:auto}.giay{width:277mm;margin:14px auto;background:#fff;padding:8mm;box-shadow:0 1px 4px rgba(0,0,0,.2);box-sizing:content-box}" +
                ".thanh{position:sticky;top:0;z-index:9;display:flex;flex-wrap:wrap;gap:8px 14px;align-items:center;padding:10px 16px;background:#fff;border-bottom:1px solid #ddd;font-size:13px}.thanh label{display:inline-flex;gap:6px;align-items:center;min-height:41px;cursor:pointer}.thanh input{width:18px;height:18px}.thanh select,.thanh button{min-height:41px;max-width:100%;padding:0 14px;border:1px solid #bbb;border-radius:8px;background:#fff;font-size:13px;cursor:pointer}.thanh s{flex:1}.thanh .chinh{background:#1f6feb;border-color:#1f6feb;color:#fff}" +
                "header{display:flex;justify-content:space-between;align-items:flex-end;gap:16px;margin-bottom:6px}h1{font-size:1.5em;margin:0}header p{margin:2px 0 0;font-size:1.1em}.tt{text-align:right;white-space:nowrap}.dh{margin:0 0 8px;display:flex;gap:6px}.dh span{flex:1;border-bottom:1px dotted #888;min-height:1.4em;outline:none}" +
                "table{border-collapse:collapse;width:100%;table-layout:fixed}th,td{border:1px solid #9ca3af;padding:4px 5px;vertical-align:top;overflow-wrap:break-word}thead{display:table-header-group}tr{break-inside:avoid}th{background:#eef1f5;text-align:center;vertical-align:middle}.g{text-align:center;white-space:nowrap}td small{display:block;color:#555;font-size:.9em}td i{color:#666}.nh td{font-weight:700;background:#f7f8fa;break-after:avoid}.nh{break-after:avoid}.qh td,.do{color:#b91c1c}" +
                ".c1{width:13mm}.c2{width:66mm}.c3{width:30mm}.c4{width:20mm}.c5{width:12mm}.c6{width:42mm}.moc{margin-top:8px}.moc span{display:inline-block;margin-right:14px}.mo{color:#555;margin:6px 0 0}#rong{text-align:center;padding:20px}" +
                ".kl{margin-top:8px;break-inside:avoid}.kl div{margin-top:4px;min-height:24mm;border:1px solid #9ca3af;padding:5px;outline:none}.ktay .tay{display:none}" +
                "@media print{body{background:#fff}.thanh{display:none}.khung{overflow:visible}.giay{width:auto;margin:0;padding:0;box-shadow:none}}";
            var w3 = window.open("", "_blank"); if (!w3) { bao("Trình duyệt chặn cửa sổ in — cho phép cửa sổ bật lên rồi thử lại.", true); return; }
            w3.document.write("<!DOCTYPE html><html lang='vi'><head><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'><title>Họp tuần — " + E(ctx.ten() || "Dự án") + "</title><style>@page{size:A4 landscape;margin:10mm}" + css + "</style></head><body>" +
                "<div class='thanh'><select id='tuan' aria-label='Khoảng xem'><option value='1' data-d='" + ddmm(congNgay(hn, 6)) + "'>1 tuần tới</option><option value='2' selected data-d='" + ddmm(congNgay(hn, 13)) + "'>2 tuần tới</option><option value='4' data-d='" + ddmm(den) + "'>4 tuần tới</option></select>" +
                "<select id='nguoi' aria-label='Người phụ trách'><option value='*'>Mọi người phụ trách</option>" + ten.map(function (t) { return "<option value='" + E(t) + "'>" + E(t) + "</option>"; }).join("") + (ng[""] ? "<option value=''>Chưa giao</option>" : "") + "</select>" +
                "<label><input type='checkbox' id='tay' checked>Cột ghi tay</label><s></s><button type='button' onclick='window.close()'>Đóng (Esc)</button><button type='button' class='chinh' onclick='window.print()'>In / Lưu PDF</button></div><div class='khung'><div class='giay'>" + bn + "</div></div>" +
                "<script>(function(){var d=document,t=d.getElementById('tuan'),n=d.getElementById('nguoi'),q=function(s,g){return [].slice.call((g||d).querySelectorAll(s));};" +
                "function loc(){var w=+t.value,co=0;q('[data-nhom]').forEach(function(b){var c=0;q('tr[data-v]',b).forEach(function(r){var h=+r.getAttribute('data-t')<=w&&(n.value==='*'||r.getAttribute('data-n')===n.value);r.hidden=!h;if(h)c++;});b.hidden=!c;b.querySelector('.dem').textContent=c;co+=c;});" +
                "q('[data-moc]').forEach(function(b){var c=0;q('span',b).forEach(function(r){r.hidden=+r.getAttribute('data-t')>w;if(!r.hidden)c++;});b.hidden=!c;});d.getElementById('rong').hidden=!!co;d.querySelector('table').hidden=!co;" +
                "d.getElementById('den').textContent=t.options[t.selectedIndex].getAttribute('data-d');d.getElementById('ai').textContent=(n.value==='*'?'':n.options[n.selectedIndex].text+' · ')+co+' công việc';}" +
                "t.onchange=n.onchange=loc;d.getElementById('tay').onchange=function(){d.body.classList.toggle('ktay',!this.checked);};loc();" +
                "d.addEventListener('keydown',function(e){if(e.key==='Escape'&&!(d.activeElement&&d.activeElement.isContentEditable))window.close();});})();<\/script></body></html>");
            w3.document.close(); w3.focus();
        }
        // 15/12 «Báo cáo tình trạng dự án» một trang (status report đèn xanh / vàng / đỏ như các hãng lớn): gom tiến độ, EVM, đường găng,
        // lệch mốc, việc 2 tuần tới, rủi ro mở. In / lưu PDF bằng trình duyệt — không thư viện ngoài (tích hợp miễn phí). Ô «Nhận xét» gõ trước khi in, không lưu.
        function baoCaoTinhTrang() {
            xep();
            var t = tongHop(), r = evm(), c = cpm(), hn = iso(new Date()), den = congNgay(hn, 13), la_ = st.dong.filter(la);
            if (!la_.length) return bao("Kế hoạch chưa có công việc nào để báo cáo.", true);
            var qh = [], bd = [], xg = [];
            la_.forEach(function (x) { var p = tienDo(x) || 0; if (p >= 100) return;
                if (x.DenNgay && x.DenNgay < hn) qh.push(x); else if (x.TuNgay && x.TuNgay >= hn && x.TuNgay <= den && p === 0) bd.push(x);
                if (x.DenNgay && x.DenNgay >= hn && x.DenNgay <= den) xg.push(x); });
            var mp = pbMoi("DIEUCHINH") || pbMoi("GOC") || pbMoi("DUTOAN"), md = (mp && mp.Dong) || [], tre = [];
            if (mp) la_.forEach(function (x) { var m = md.filter(function (y) { return y.Id === x.Id; })[0], d0 = m && m.DenNgay && String(m.DenNgay).slice(0, 10);
                if (d0 && x.DenNgay && x.DenNgay > d0) tre.push({ x: x, n: soNgay(d0, x.DenNgay) - 1 }); });
            tre.sort(function (a, b) { return b.n - a.n; });
            var rMo = rrDs().filter(function (q) { return q.TrangThai !== "DONG"; }).sort(function (a, b) { return (rrQuaHan(b) - rrQuaHan(a)) || (rrDiem(b) - rrDiem(a)); });
            var rCao = rMo.filter(function (q) { return rrMuc(q) === "cao"; }).length, rQh = rMo.filter(rrQuaHan).length, nGang = Object.keys(c.gang || {}).length;
            // đèn: 0 xanh · 1 vàng · 2 đỏ · null chưa đủ số liệu
            // chưa ai cập nhật % tiến độ (EV = 0) thì SPI / CPI = 0 là thiếu số liệu, không phải nguy cơ — tiến độ xét theo việc quá hạn, chi phí để xám
            var coEv = r.ev > 0, spi = coEv ? r.spi : null, cpi = coEv ? r.cpi : null;
            var denTd = spi != null ? (spi >= 0.95 ? 0 : spi >= 0.85 ? 1 : 2) : (qh.length ? (qh.length <= 2 ? 1 : 2) : 0);
            var denCp = cpi != null ? (cpi >= 1 ? 0 : cpi >= 0.9 ? 1 : 2) : null;
            var denRr = rCao + rQh === 0 ? 0 : rCao + rQh <= 2 ? 1 : 2;
            var chung = Math.max(denTd, denCp == null ? 0 : denCp, denRr);
            var DEN = [["xanh", "Đúng hướng"], ["vang", "Cần chú ý"], ["do", "Nguy cơ"]];
            var den_ = function (v, ten, ghi) { var d = v == null ? ["xam", "Chưa đủ số liệu"] : DEN[v]; return "<div class='o'><span class='den " + d[0] + "'></span><div><b>" + ten + "</b><em>" + d[1] + "</em><small>" + ghi + "</small></div></div>"; };
            var trd = function (v) { return v == null ? "–" : fs(Math.round(v / 1e5) / 10) + " trđ"; }, cs = function (v) { return v == null ? "–" : fs(v, 2); };
            var ds = function (a, f) { return a.length ? "<ul>" + a.slice(0, 8).map(f).join("") + (a.length > 8 ? "<li class='mo'>… và " + (a.length - 8) + " mục khác</li>" : "") + "</ul>" : "<p class='mo'>Không có</p>"; };
            var ten = function (x) { return E(x.TenGoi || "(chưa đặt tên)"); };
            var b = "<header><div><h1>Báo cáo tình trạng dự án</h1><p>" + E(ctx.ten() || "") + (ctx.ma && ctx.ma() ? " · " + E(ctx.ma()) : "") + "</p></div>" +
                "<div class='ngay'>Ngày " + ddmm(hn) + "<span class='den lon " + DEN[chung][0] + "'></span><b>" + DEN[chung][1] + "</b></div></header>" +
                "<section class='den3'>" +
                den_(denTd, "Tiến độ", (spi != null ? "SPI " + cs(spi) + " · " : "") + fs(t.td, 0) + "% hoàn thành · " + qh.length + " việc quá hạn") +
                den_(denCp, "Chi phí", cpi != null ? "CPI " + cs(cpi) + " · dự báo khi xong " + trd(r.eac) : r.ac ? "Đã chi " + trd(r.ac) + " nhưng chưa cập nhật % tiến độ" : "Chưa có chi thực tế gắn kế hoạch") +
                den_(denRr, "Rủi ro", rMo.length + " mục đang mở · " + rCao + " mức cao · " + rQh + " quá hạn") + "</section>" +
                "<section><h2>Số liệu chính</h2><table class='so'><tr><th>Thời gian kế hoạch</th><td>" + (t.tu || t.den ? (t.tu ? ddmm(t.tu) : "chưa có ngày bắt đầu") + " – " + (t.den ? ddmm(t.den) : "chưa có ngày kết thúc") : "Chưa nhập ngày") + "</td><th>Ngân sách (BAC)</th><td>" + trd(r.bac) + "</td></tr>" +
                "<tr><th>Kế hoạch đến hôm nay (PV)</th><td>" + trd(r.pv) + "</td><th>Giá trị đã làm (EV)</th><td>" + trd(r.ev) + "</td></tr>" +
                "<tr><th>Chi thực tế (AC)</th><td>" + trd(r.ac) + "</td><th>Dự báo khi xong (EAC)</th><td>" + trd(r.eac) + "</td></tr>" +
                "<tr><th>Công việc</th><td>" + t.nhom.xong + " xong · " + t.nhom.dang + " đang làm · " + t.nhom.sap + " sắp tới · " + t.nhom.chua + " chưa làm</td><th>Đường găng</th><td>" + (nGang ? nGang + " việc găng" + (c.vp && c.vp.length ? " · " + c.vp.length + " vi phạm phụ thuộc" : "") : "Chưa khai phụ thuộc") + "</td></tr></table></section>" +
                "<section class='hai'><div><h2>Quá hạn chưa xong (" + qh.length + ")</h2>" + ds(qh.sort(function (a, b) { return a.DenNgay < b.DenNgay ? -1 : 1; }), function (x) { return "<li>" + ten(x) + "<small>hạn " + ddmm(x.DenNgay) + " · " + fs(tienDo(x) || 0, 0) + "%</small></li>"; }) + "</div>" +
                "<div><h2>" + (mp ? "Trễ so với mốc «" + E(mp.Loai === "GOC" ? "Kế hoạch gốc" : mp.Ten) + "» (" + tre.length + ")" : "Trễ so với mốc") + "</h2>" + (mp ? ds(tre, function (q) { return "<li>" + ten(q.x) + "<small>+" + q.n + " ngày</small></li>"; }) : "<p class='mo'>Chưa chốt phiên bản kế hoạch làm mốc.</p>") + "</div></section>" +
                "<section class='hai'><div><h2>Phải bắt đầu trong 2 tuần (" + bd.length + ")</h2>" + ds(bd.sort(function (a, b) { return a.TuNgay < b.TuNgay ? -1 : 1; }), function (x) { return "<li>" + ten(x) + "<small>" + ddmm(x.TuNgay) + "</small></li>"; }) + "</div>" +
                "<div><h2>Phải xong trong 2 tuần (" + xg.length + ")</h2>" + ds(xg.sort(function (a, b) { return a.DenNgay < b.DenNgay ? -1 : 1; }), function (x) { return "<li>" + ten(x) + "<small>" + ddmm(x.DenNgay) + " · " + fs(tienDo(x) || 0, 0) + "%</small></li>"; }) + "</div></section>" +
                (function () { var mq = mocDs(); return mq.length ? "<section><h2>Mốc quan trọng (" + mq.length + ")</h2><table class='rr'><tr><th>Mốc</th><th>Loại</th><th>Ngày phải đạt</th><th>Tình trạng</th></tr>" +
                    mq.map(function (m) { var q = mocQt(m); return "<tr><td>" + E(m.Ten) + "</td><td>" + E(MOC_LOAI[m.Loai] || "") + "</td><td>" + ddmm(m.Ngay) + "</td><td class='" + (q.lop === "bad" ? "qh" : "") + "'>" + E(q.tt) + "</td></tr>"; }).join("") + "</table></section>" : ""; })() +
                (function () { var mt = mocTT(); return mt.length ? "<section><h2>Mốc thanh toán theo hợp đồng (" + mt.length + ")</h2><table class='rr'><tr><th>Đợt</th><th>Ngày dự kiến</th><th>Kế hoạch xong</th><th>Tình trạng</th>" + (ctx.xemHD ? "<th>Giá trị</th>" : "") + "</tr>" +
                    mt.map(function (m) { return "<tr><td>" + E(m.ten) + "</td><td>" + ddmm(m.ngay) + "</td><td>" + (m.den ? ddmm(m.den) : "–") + "</td><td class='" + (m.lop === "bad" ? "qh" : "") + "'>" + E(m.tt) + "</td>" + (ctx.xemHD ? "<td>" + (m.tien ? trd(m.tien) : "–") + "</td>" : "") + "</tr>"; }).join("") + "</table></section>" : ""; })() +
                "<section><h2>Rủi ro &amp; vấn đề đang mở (" + rMo.length + ")</h2>" + (rMo.length ? "<table class='rr'><tr><th>Mức</th><th>Tên</th><th>Phương án</th><th>Phụ trách</th><th>Hạn</th></tr>" + rMo.slice(0, 8).map(function (q) {
                    return "<tr><td class='m " + rrMuc(q) + "'>" + (q.Loai === "VANDE" ? "Vấn đề" : rrDiem(q)) + "</td><td>" + E(q.TieuDe) + "</td><td>" + E(q.PhuongAn || "—") + "</td><td>" + E(q.NguoiPhuTrach || "Chưa giao") + "</td><td" + (rrQuaHan(q) ? " class='qh'" : "") + ">" + (q.HanXuLy ? ddmm(q.HanXuLy) : "–") + "</td></tr>"; }).join("") + "</table>" + (rMo.length > 8 ? "<p class='mo'>… và " + (rMo.length - 8) + " mục khác trong sổ rủi ro.</p>" : "") : "<p class='mo'>Không có</p>") + "</section>" +
                "<section><h2>Nhận xét &amp; đề nghị</h2><div class='nx' contenteditable='true' data-ph='Gõ nhận xét, việc cần lãnh đạo quyết định… trước khi in (không lưu).'>" + nhanXetAi() + "</div></section>" +
                "<footer>Lập từ phần mềm SmartBee · Cập nhật dự án › 03. Kế hoạch thực hiện · " + ddmm(hn) + "</footer>";
            var css = "body{font:13px/1.45 Arial,Helvetica,sans-serif;margin:0;color:#111;background:#f3f4f6}.giay{max-width:820px;margin:16px auto;background:#fff;padding:22px 26px;box-shadow:0 1px 4px rgba(0,0,0,.12)}" +
                ".thanh{position:sticky;top:0;display:flex;gap:8px;justify-content:flex-end;padding:10px 16px;background:#fff;border-bottom:1px solid #ddd}.thanh button{min-height:41px;padding:0 14px;border:1px solid #bbb;border-radius:8px;background:#fff;cursor:pointer;font-size:13px}.thanh .chinh{background:#1f6feb;border-color:#1f6feb;color:#fff}" +
                "header{display:flex;justify-content:space-between;align-items:flex-start;border-bottom:2px solid #111;padding-bottom:8px;margin-bottom:12px}h1{font-size:20px;margin:0}header p{margin:2px 0 0;color:#444}.ngay{text-align:right;display:flex;align-items:center;gap:8px}" +
                "h2{font-size:14px;margin:14px 0 6px;border-bottom:1px solid #ccc;padding-bottom:3px}.den{display:inline-block;width:16px;height:16px;border-radius:50%;flex:0 0 auto;margin-top:2px}.den.lon{width:22px;height:22px}.xanh{background:#16a34a}.vang{background:#eab308}.do{background:#dc2626}.xam{background:#9ca3af}" +
                ".den3{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}.den3 .o{display:flex;gap:8px;border:1px solid #ddd;border-radius:8px;padding:8px 10px}.den3 b{display:block}.den3 em{display:block;font-style:normal;font-weight:600}.den3 small{color:#444}" +
                "table{border-collapse:collapse;width:100%}th,td{border:1px solid #ccc;padding:4px 6px;text-align:left;vertical-align:top}.so th{background:#f5f5f5;width:22%;font-weight:600}.rr th{background:#f5f5f5}.m{font-weight:700;text-align:center;white-space:nowrap}.m.cao,.qh{color:#b91c1c}.m.tb{color:#a16207}.m.thap{color:#15803d}" +
                ".hai{display:grid;grid-template-columns:1fr 1fr;gap:16px}ul{margin:0;padding-left:18px}li small{color:#555;margin-left:6px}.mo{color:#666;margin:2px 0}" +
                ".nx{min-height:60px;border:1px dashed #bbb;border-radius:6px;padding:6px 8px}.nx:empty:before{content:attr(data-ph);color:#999}footer{margin-top:16px;color:#777;font-size:11px;text-align:right}" +
                "@media print{body{background:#fff}.thanh{display:none}.giay{box-shadow:none;margin:0;max-width:none;padding:10mm 12mm}.nx{border:0}.nx:empty{display:none}}@media (max-width:600px){.den3,.hai{grid-template-columns:1fr}.giay{padding:14px}}";
            var w = window.open("", "_blank"); if (!w) { bao("Trình duyệt chặn cửa sổ báo cáo — cho phép cửa sổ bật lên rồi thử lại.", true); return; }
            w.document.write("<!DOCTYPE html><html lang='vi'><head><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'><title>Báo cáo tình trạng — " + E(ctx.ten() || "Dự án") + "</title><style>" + css + "</style></head><body>" +
                "<div class='thanh'><button type='button' onclick='window.close()'>Đóng (Esc)</button><button type='button' class='chinh' onclick='window.print()'>In / Lưu PDF</button></div><div class='giay'>" + b + "</div>" +
                "<script>document.addEventListener('keydown',function(e){if(e.key==='Escape'&&!(document.activeElement&&document.activeElement.isContentEditable))window.close();});<\/script></body></html>");
            w.document.close(); w.focus();
        }
        /* 15/12 «Xuất lịch (Google / Outlook)»: tệp iCalendar (RFC 5545, chuẩn mở, miễn phí) — công việc cấp lá có ngày = sự kiện cả ngày
           (DTEND = đến ngày + 1), mốc quan trọng = sự kiện cả ngày; chọn «việc của tôi» (người phụ trách) hoặc cả kế hoạch, kèm nhắc trước N ngày.
           UID ổn định theo Id dòng → nhập lại lần sau thì lịch cập nhật, không nhân đôi. Lấy theo số đang hiện trên màn (kể cả chưa Lưu). */
        /* 15/12 «Dời lịch hàng loạt» (như «Move project» MS Project): phạm vi cả kế hoạch / một hạng mục / việc chưa bắt đầu (từ hôm nay);
           dời N ngày (±) hoặc đặt ngày bắt đầu mới cho phạm vi. Mỗi việc giữ số ngày làm việc (theo Lịch làm việc), bắt đầu rơi ngày nghỉ thì sang ngày làm việc kế;
           việc đã xong (100%) không dời; sau đó việc phụ thuộc tự dời theo. Chỉ trên màn hình — Lưu mới ghi, Ctrl+Z hoàn tác. */
        function moDoiLich() {
            if (!ctx.coKh || khoa()) { bao("Bạn chỉ có quyền xem kế hoạch thực hiện.", true); return; }
            var hn = iso(new Date()), hm = st.dong.filter(function (x) { return !x.ChaId; });
            var $n = moHop("Dời lịch hàng loạt",
                "<div class='q3-mau-chon'>" +
                "<label>Phạm vi <select class='form-control' data-d='pv'>" + (dsChon().length ? "<option value='chon' selected>" + dsChon().length + " công việc đã chọn</option>" : "") + "<option value='tat'>Cả kế hoạch</option><option value='chua'>Các việc chưa bắt đầu (từ " + ddmm(hn) + ")</option>" +
                hm.map(function (h) { return "<option value='" + E(h.Id) + "'>Hạng mục: " + E(h.TenGoi || "(chưa đặt tên)") + "</option>"; }).join("") + "</select></label>" +
                "<label class='q3-mau-o'><input type='radio' name='q3dlKieu' value='so' checked> Dời <input type='number' class='form-control' data-d='so' value='7' style='width:90px'> ngày <small class='q3-mo'>(số âm = kéo sớm lại)</small></label>" +
                "<label class='q3-mau-o'><input type='radio' name='q3dlKieu' value='ngay'> Bắt đầu phạm vi vào ngày <input type='date' class='form-control' data-d='ngay' value='" + hn + "'></label>" +
                "<div class='q3-dl-xem q3-mo'></div></div>" +
                "<div class='q3-mau-chan'><small class='q3-mo'>Giữ số ngày làm việc của từng việc" + (coLich() ? " (theo Lịch làm việc)" : "") + "; việc đã xong 100% giữ nguyên; việc phụ thuộc tự dời theo.</small>" +
                "<button type='button' class='btn btn-primary q3-nut' data-d='ap'><i class='far fa-calendar-check'></i> Dời lịch</button></div>");
            function tinh() {
                var pv = $n.find("[data-d='pv']").val(), kieu = $n.find("input[name='q3dlKieu']:checked").val();
                var ds = st.dong.filter(function (x) { if (!la(x) || !x.TuNgay) return false; var td = tienDo(x); if (td != null && td >= 100) return false;
                    if (pv === "tat") return true; if (pv === "chon") return !!(st.chon || {})[x.Id]; if (pv === "chua") return String(x.TuNgay).slice(0, 10) >= hn; return x.ChaId === pv || x.Id === pv; });
                var dau = ds.map(function (x) { return String(x.TuNgay).slice(0, 10); }).sort()[0] || null, d = 0;
                if (kieu === "so") d = parseInt($n.find("[data-d='so']").val(), 10) || 0;
                else { var v = $n.find("[data-d='ngay']").val(); d = dau && v ? Math.round((dn(v) - dn(dau)) / 864e5) : 0; }
                return { ds: ds, d: d, dau: dau };
            }
            function xem() { var t = tinh(); $n.find(".q3-dl-xem").text(!t.ds.length ? "Không có công việc nào có ngày trong phạm vi này." : t.d === 0 ? t.ds.length + " công việc — chưa dời (0 ngày)." :
                t.ds.length + " công việc, bắt đầu sớm nhất " + ddmm(t.dau) + " → " + ddmm(vaoLV(congNgay(t.dau, t.d))) + " (" + (t.d > 0 ? "+" : "") + t.d + " ngày)."); }
            $n.on("input change", "select, input", function () { if (this.getAttribute("data-d") === "so") $n.find("input[name='q3dlKieu'][value='so']").prop("checked", true);
                if (this.getAttribute("data-d") === "ngay") $n.find("input[name='q3dlKieu'][value='ngay']").prop("checked", true); xem(); })
              .on("click", "[data-d='ap']", function () {
                  var t = tinh(); if (!t.ds.length || !t.d) { bao(!t.ds.length ? "Không có công việc nào để dời." : "Số ngày dời = 0.", true); return; }
                  t.ds.forEach(function (x) { var dai = x.DenNgay ? soLV(x.TuNgay, x.DenNgay) || 1 : null, tu = vaoLV(congNgay(x.TuNgay, t.d)); x.TuNgay = tu; if (dai) x.DenNgay = congLV(tu, dai - 1); });
                  var n = ptDs().length ? doiTheoPt() : 0; sua(); ve(); $n.find(".q3-dong").first().trigger("click");
                  bao("Đã dời " + t.ds.length + " công việc " + (t.d > 0 ? "+" : "") + t.d + " ngày" + (n ? "; tự dời thêm " + n + " việc phụ thuộc" : "") + " — bấm Lưu để ghi (Ctrl+Z hoàn tác).");
              });
            xem();
        }
        function moIcs() {
            var coToi = !!(st.pb && st.pb.ToiId) && st.dong.some(function (x) { return la(x) && nphToi(x); });
            var $n = moHop("Xuất lịch (Google / Outlook)",
                "<div class='q3-mau-chon'>" +
                "<label class='q3-mau-o'><input type='radio' name='q3icsPv' value='tat' checked> Cả kế hoạch</label>" +
                "<label class='q3-mau-o'><input type='radio' name='q3icsPv' value='toi'" + (coToi ? "" : " disabled") + "> Chỉ việc tôi phụ trách" + (coToi ? "" : " <small class='q3-mo'>(bạn chưa phụ trách việc nào)</small>") + "</label>" +
                "<label class='q3-mau-o'><input type='checkbox' data-i='xong'> Gồm cả việc đã xong</label>" +
                "<label class='q3-mau-o'><input type='checkbox' data-i='moc' checked> Gồm mốc quan trọng</label>" +
                "<label>Nhắc trước <input type='number' class='form-control' data-i='nhac' min='0' max='30' value='1' style='width:90px'> ngày <small class='q3-mo'>(0 = không nhắc)</small></label>" +
                "</div><div class='q3-mau-chan'><small class='q3-mo'>Mở tệp bằng lịch điện thoại / Outlook, hoặc Google Lịch › Cài đặt › Nhập. Nhập lại tệp mới thì sự kiện cũ được cập nhật.</small>" +
                "<button type='button' class='btn btn-primary q3-nut' data-i='tai'><i class='far fa-download'></i> Tải tệp .ics</button></div>");
            $n.on("click", "[data-i='tai']", function () {
                var toi = $n.find("input[name='q3icsPv']:checked").val() === "toi", xong = $n.find("[data-i='xong']").prop("checked"),
                    coMoc = $n.find("[data-i='moc']").prop("checked"), nhac = Math.max(0, Math.min(30, parseInt($n.find("[data-i='nhac']").val(), 10) || 0));
                var n = xuatIcs({ toi: toi, xong: xong, moc: coMoc, nhac: nhac });
                if (n) { $n.find(".q3-dong").first().trigger("click"); bao("Đã tải lịch " + n + " sự kiện — mở tệp để thêm vào lịch."); }
            });
        }
        function xuatIcs(o) {
            var ng = function (d) { return String(d).slice(0, 10).replace(/-/g, ""); };
            var sau = function (d) { var t = new Date(String(d).slice(0, 10) + "T00:00:00"); t.setDate(t.getDate() + 1); return ng(iso(t)); };
            var thoat = function (t) { return String(t == null ? "" : t).replace(/\\/g, "\\\\").replace(/;/g, "\;").replace(/,/g, "\\,").replace(/\r?\n/g, "\\n"); };
            var gap = function (line) { var out = [], b = 0, cur = ""; for (var ch of line) { var l = new TextEncoder().encode(ch).length; if (b + l > (out.length ? 74 : 75)) { out.push(cur); cur = ""; b = 0; } cur += ch; b += l; } out.push(cur); return out.join("\r\n "); };
            var bay = new Date().toISOString().replace(/[-:]/g, "").replace(/\.\d+/, ""), tenDa = ctx.ten() || "Dự án", ma = ctx.ma() || "";
            var url = location.origin + "/QuanLyDuAn/Index?sua=" + (ctx.id() || "") + "&kh=1", L = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//SmartBee//Ke hoach thuc hien//VI", "CALSCALE:GREGORIAN", "METHOD:PUBLISH", "X-WR-CALNAME:" + thoat("Kế hoạch " + (ma || tenDa))];
            var ev = function (uid, tu, den, tieuDe, moTa) {
                L.push("BEGIN:VEVENT", "UID:" + uid + "@smartbee", "DTSTAMP:" + bay, "DTSTART;VALUE=DATE:" + ng(tu), "DTEND;VALUE=DATE:" + sau(den), "SUMMARY:" + thoat(tieuDe), "DESCRIPTION:" + thoat(moTa + "\n" + url), "TRANSP:TRANSPARENT");
                if (o.nhac) L.push("BEGIN:VALARM", "ACTION:DISPLAY", "DESCRIPTION:" + thoat(tieuDe), "TRIGGER:-P" + o.nhac + "D", "END:VALARM");
                L.push("END:VEVENT");
            };
            var m = {}; st.dong.forEach(function (x) { m[x.Id] = x; }); var n = 0;
            st.dong.filter(la).forEach(function (x) {
                var tu = x.TuNgay || x.DenNgay, den = x.DenNgay || x.TuNgay; if (!tu) return;
                var td = tienDo(x); if (!o.xong && td != null && td >= 100) return;
                if (o.toi && !nphToi(x)) return;
                var c = x.ChaId && m[x.ChaId], r = nphCua(x);
                ev("khth-" + String(x.Id).toLowerCase(), tu, den, (x.TenGoi || "Công việc") + " — " + (ma || tenDa),
                   "Dự án: " + tenDa + (c ? "\nHạng mục: " + (c.TenGoi || "") : "") + "\nTừ " + ddmm(tu) + " đến " + ddmm(den) +
                   (so(x.KhoiLuong) ? "\nKhối lượng: " + fs(so(x.KhoiLuong)) + " " + (x.DVT || "") : "") + (td != null ? "\nTiến độ: " + Math.round(td) + "%" : "") + (r && r.Ten ? "\nPhụ trách: " + r.Ten : ""));
                n++;
            });
            if (o.moc) mocDs().forEach(function (k) { if (!k.Ngay || (!o.xong && k.NgayDat)) return; ev("khth-moc-" + String(k.Id).toLowerCase(), k.Ngay, k.Ngay, "◆ " + (k.Ten || "Mốc") + " — " + (ma || tenDa), "Mốc " + (MOC_LOAI[k.Loai] || k.Loai || "") + " · dự án " + tenDa); n++; });
            if (!n) { bao(o.toi ? "Không có việc nào bạn phụ trách có ngày (hoặc đều đã xong)." : "Kế hoạch chưa có công việc / mốc nào có ngày.", true); return 0; }
            L.push("END:VCALENDAR");
            var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([L.map(gap).join("\r\n") + "\r\n"], { type: "text/calendar;charset=utf-8" }));
            a.download = "KeHoach_" + (ma || "DuAn").replace(/[^\w.-]+/g, "_") + ".ics"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
            return n;
        }
        function xuatMsp() {
            xep();
            var X = function (v) { return String(v == null ? "" : v).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;"); };
            var uid = {}, n = 0; st.dong.forEach(function (x) { uid[HOA(x.Id)] = ++n; });
            var gio = function (tu, den) { var d = soNgay(tu, den) || 1; return "PT" + (d * 8) + "H0M0S"; };
            var tasks = ["<Task><UID>0</UID><ID>0</ID><Name>" + X(ctx.ten() || "Dự án") + "</Name><OutlineLevel>0</OutlineLevel><Summary>1</Summary></Task>"];
            var ds = ptDs();
            st.dong.forEach(function (x) {
                var g = gop(x), tu = g.TuNgay || x.TuNgay, den = g.DenNgay || x.DenNgay, tom = !x.ChaId && cuaCha(x.Id).length > 0, cp = tom ? g.ChiPhi : (so(x.ChiPhi) || 0);
                var t = "<Task><UID>" + uid[HOA(x.Id)] + "</UID><ID>" + uid[HOA(x.Id)] + "</ID><Name>" + X(x.TenGoi || "(chưa đặt tên)") + "</Name><OutlineLevel>" + (x.ChaId ? 2 : 1) + "</OutlineLevel>" +
                    "<Summary>" + (tom ? 1 : 0) + "</Summary><Manual>" + (tom ? 0 : 1) + "</Manual>";
                if (tu && den) t += "<Start>" + tu + "T08:00:00</Start><Finish>" + den + "T17:00:00</Finish><Duration>" + gio(tu, den) + "</Duration><ManualStart>" + tu + "T08:00:00</ManualStart><ManualFinish>" + den + "T17:00:00</ManualFinish>";
                t += "<PercentComplete>" + Math.round(Math.min(100, tienDo(x) || 0)) + "</PercentComplete>" + (cp ? "<FixedCost>" + Math.round(cp) + "</FixedCost><FixedCostAccrual>3</FixedCostAccrual>" : "");
                if (x.DVT || so(x.KhoiLuong)) t += "<Notes>" + X((so(x.KhoiLuong) ? fs(so(x.KhoiLuong)) + " " : "") + (x.DVT || "")) + "</Notes>";
                ds.filter(function (q) { return q.sau === x; }).forEach(function (q) { t += "<PredecessorLink><PredecessorUID>" + uid[HOA(q.truoc.Id)] + "</PredecessorUID><Type>1</Type><LinkLag>" + (q.tre * 4800) + "</LinkLag><LagFormat>7</LagFormat></PredecessorLink>"; });
                tasks.push(t + "</Task>");
            });
            var bd = st.dong.reduce(function (m, x) { return x.TuNgay && (!m || x.TuNgay < m) ? x.TuNgay : m; }, null) || iso(new Date());
            var xml = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Project xmlns=\"http://schemas.microsoft.com/project\"><SaveVersion>14</SaveVersion><Name>" + X(ctx.ten() || "Du an") + "</Name><Title>" + X(ctx.ten() || "") +
                "</Title><StartDate>" + bd + "T08:00:00</StartDate><ScheduleFromStart>1</ScheduleFromStart><CurrencyCode>VND</CurrencyCode><CurrencyDigits>0</CurrencyDigits><CurrencySymbol>đ</CurrencySymbol><MinutesPerDay>480</MinutesPerDay>" +
                "<Tasks>" + tasks.join("") + "</Tasks></Project>";
            var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([xml], { type: "application/xml" }));
            a.download = "KeHoachThucHien_" + (ctx.ma() || "DuAn") + ".xml"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
            bao("Đã xuất " + st.dong.length + " dòng ra tệp tiến độ .xml — mở bằng ProjectLibre hoặc GanttProject (miễn phí).");
        }
        function moVanBan() {
            if (!ctx.id()) { bao("Lưu dự án trước rồi xuất văn bản.", true); return; }
            var mo = function () { if (w.SBKhtk) SBKhtk.mo(ctx.id(), ctx.ten()); };
            if (st.ban && ctx.coKh && !khoa()) { if (!confirm("Kế hoạch có thay đổi chưa lưu. Lưu trước rồi mở văn bản?")) return mo2(); luu().done(mo2); return; }
            mo2();
            function mo2() { if (w.SBKhtk) mo(); else $.ajax({ url: "/js/sb-khtk-vanban.js?v=1212a", dataType: "script", cache: true }).done(mo); }
        }
        me.moVanBan = moVanBan;
        /* 15/12 «Chép kế hoạch từ dự án khác» (như mẫu dự án MS Project / Asana): chọn dự án đã có kế hoạch (trong phạm vi người xem,
           sắp theo số công việc trùng danh mục) → xem trước → chép hạng mục + công việc con (tên, công việc gắn, ĐVT, khối lượng, năng suất,
           nhân sự, máy móc, chi phí tuỳ chọn) dời ngày theo ngày bắt đầu mới. Không chép liên kết hợp đồng / bảng giá, người phụ trách,
           % tiến độ, phụ thuộc, khoản chi đã ghi nhận. Chỉ thay trên màn hình — bấm «Lưu» mới ghi (Ctrl+Z hoàn tác). Nguồn: khth-mau-ds + khth-doc. */
        function moMauDa() {
            if (!ctx.coKh) { bao("Bạn chỉ có quyền xem kế hoạch thực hiện.", true); return; }
            var $n = moHop("Chép kế hoạch từ dự án khác",
                "<div class='q3-mau-tim'><i class='far fa-search'></i><input type='search' class='form-control' placeholder='Tìm mã / tên dự án…' aria-label='Tìm dự án mẫu'></div>" +
                "<div class='q3-mau-ds' role='listbox' aria-label='Dự án đã có kế hoạch'><div class='q3-rong'><i class='far fa-spinner fa-spin'></i> Đang tải…</div></div>" +
                "<div class='q3-mau-xem' hidden></div>");
            $n.find(".q3-hop").addClass("q3-hop-mau");
            var hen = null, chon = null, mau = null;
            function tai(tim) {
                goi("khth-mau-ds", { DuAnId: ctx.id() || null, DanhSach: tim || "" }).done(function (ds) {
                    ds = ds || [];
                    $n.find(".q3-mau-ds").html(ds.length ? ds.map(function (x) {
                        return "<button type='button' class='q3-mau-dong' role='option' data-id='" + E(x.Id) + "'><span class='q3-mau-ten'><b>" + E(x.MaDuAn || "") + "</b> " + E(x.TenDuAn || "") + "</span>" +
                            "<span class='q3-mau-so'>" + x.SoHangMuc + " hạng mục · " + x.SoViec + " việc" + (x.ChiPhi ? " · " + tr(x.ChiPhi) + " trđ" : "") +
                            (x.TuNgay ? " · " + ddmm(x.TuNgay) + " – " + ddmm(x.DenNgay || x.TuNgay) : "") + (x.TrungCv ? " · <em>" + x.TrungCv + " việc giống dự án này</em>" : "") + "</span></button>";
                    }).join("") : "<div class='q3-rong'>" + (tim ? "Không có dự án nào khớp «" + E(tim) + "»." : "Chưa có dự án nào khác lập kế hoạch thực hiện (trong phạm vi bạn xem được).") + "</div>");
                }).fail(function (m) { $n.find(".q3-mau-ds").html("<div class='q3-rong q3-loi'>" + E(m) + "</div>"); });
            }
            function xem() {
                var cha = mau.filter(function (x) { return !x.ChaId; }), con = mau.filter(function (x) { return x.ChaId; });
                var tu = mau.map(function (x) { return x.TuNgay ? String(x.TuNgay).slice(0, 10) : null; }).filter(Boolean).sort()[0] || null;
                var tuMoi = (st.da && st.da.BatDau ? String(st.da.BatDau).slice(0, 10) : null) || iso(new Date());
                var chiPhi = con.reduce(function (a, x) { return a + (so(x.ChiPhi) || 0); }, 0);
                $n.find(".q3-mau-xem").prop("hidden", false).html(
                    "<div class='q3-mau-tom'><b>" + E(chon.ten) + "</b>: " + cha.length + " hạng mục, " + con.length + " công việc con" + (chiPhi ? ", chi phí " + tr(chiPhi) + " trđ" : "") + "</div>" +
                    "<ul class='q3-mau-cay'>" + cha.slice(0, 8).map(function (h) { var c = con.filter(function (x) { return x.ChaId === h.Id; }); return "<li><b>" + E(h.TenGoi || "") + "</b> <small>(" + c.length + " việc)</small>" + (c.length ? "<small class='q3-mo'>: " + c.slice(0, 5).map(function (x) { return E(x.TenGoi || ""); }).join(", ") + (c.length > 5 ? "…" : "") + "</small>" : "") + "</li>"; }).join("") + (cha.length > 8 ? "<li class='q3-mo'>… và " + (cha.length - 8) + " hạng mục khác</li>" : "") + "</ul>" +
                    "<div class='q3-mau-chon'>" +
                    (tu ? "<label>Ngày bắt đầu mới <input type='date' class='form-control' data-m='tu' value='" + tuMoi + "'></label><small class='q3-mo'>Mẫu bắt đầu " + ddmm(tu) + " — mọi ngày dời theo cùng khoảng cách.</small>" : "<small class='q3-mo'>Mẫu chưa có ngày — chép không ngày.</small>") +
                    "<label class='q3-mau-o'><input type='checkbox' data-m='cp'" + (chiPhi ? " checked" : " disabled") + "> Chép cả chi phí kế hoạch</label>" +
                    (st.dong.length ? "<label class='q3-mau-o'><input type='radio' name='q3mauKieu' value='them' checked title='Hạng mục chính trùng thì gộp, công việc đã có thì bỏ qua'> Thêm vào, hạng mục trùng thì gộp</label><label class='q3-mau-o'><input type='radio' name='q3mauKieu' value='thay'> Thay kế hoạch hiện có (" + st.dong.length + " dòng)</label>" : "") +
                    "</div><div class='q3-mau-chan'><small class='q3-mo'>Không chép: liên kết hợp đồng / bảng giá, người phụ trách, % tiến độ, phụ thuộc, khoản chi đã ghi nhận.</small>" +
                    "<button type='button' class='btn btn-light q3-nut' data-m='lai'><i class='far fa-arrow-left'></i> Chọn dự án khác</button><button type='button' class='btn btn-primary q3-nut' data-m='chep'><i class='far fa-copy'></i> Chép vào kế hoạch</button></div>");
                $n.find(".q3-mau-ds, .q3-mau-tim").prop("hidden", true);
            }
            function chep() {
                var tu = mau.map(function (x) { return x.TuNgay ? String(x.TuNgay).slice(0, 10) : null; }).filter(Boolean).sort()[0] || null;
                var v = $n.find("[data-m='tu']").val(), lech = tu && v ? Math.round((new Date(v + "T00:00:00") - new Date(tu + "T00:00:00")) / 864e5) : 0;
                var coCp = $n.find("[data-m='cp']").prop("checked"), thay = $n.find("input[name='q3mauKieu']:checked").val() === "thay";
                if (thay && !confirm("Thay toàn bộ " + st.dong.length + " dòng kế hoạch hiện có bằng kế hoạch mẫu? (chưa ghi cho tới khi bấm Lưu, Ctrl+Z hoàn tác)")) return;
                // hạng mục chính đã có (cùng mã dịch vụ hoặc cùng tên) → gộp công việc con vào, không tạo hạng mục trùng (cấu trúc 3 tầng cố định)
                var bd = function (t) { return (w.sbBoDau ? sbBoDau(String(t || "")) : String(t || "")).toLowerCase().trim(); };
                var chaCo = thay ? [] : st.dong.filter(function (x) { return !x.ChaId; }), gop = 0;
                var doi = {}, daCo = {}; mau.forEach(function (x) {
                    var c = !x.ChaId && chaCo.filter(function (h) { return (x.MaDichVu && h.MaDichVu && String(h.MaDichVu).toUpperCase() === String(x.MaDichVu).toUpperCase()) || bd(h.TenGoi) === bd(x.TenGoi); })[0];
                    if (c) { doi[x.Id] = c.Id; daCo[x.Id] = 1; gop++; } else doi[x.Id] = uid();
                });
                // dời theo Lịch làm việc của dự án này: bắt đầu rơi ngày nghỉ → ngày làm việc kế; giữ số ngày làm việc (như «Dời lịch hàng loạt»)
                var ng = function (d) { return d ? String(d).slice(0, 10) : null; };
                var doiNgay = function (x) { var a = ng(x.TuNgay), b = ng(x.DenNgay), tu = a ? vaoLV(congNgay(a, lech)) : null;
                    return { tu: tu, den: b ? (tu ? congLV(tu, (soLV(a, b) || 1) - 1) : vaoLV(congNgay(b, lech))) : null }; };
                // trong hạng mục đã gộp: bỏ công việc con đã có (cùng công việc danh mục hoặc cùng tên) — chép lại lần nữa không nhân đôi
                var conCo = function (chaId, x) { return st.dong.some(function (y) { return y.ChaId === chaId && ((x.CongViecId && y.CongViecId && String(y.CongViecId).toUpperCase() === String(x.CongViecId).toUpperCase()) || bd(y.TenGoi) === bd(x.TenGoi)); }); };
                var boQua = 0;
                var moi = mau.filter(function (x) { if (daCo[x.Id] || (x.ChaId && !doi[x.ChaId])) return false; if (x.ChaId && daCo[x.ChaId] && conCo(doi[x.ChaId], x)) { boQua++; return false; } return true; }).map(function (x) {
                    var d = doiNgay(x);
                    return { Id: doi[x.Id], ChaId: x.ChaId ? doi[x.ChaId] : null, CongViecId: x.ChaId ? x.CongViecId || null : null, MaDichVu: x.ChaId ? null : x.MaDichVu || null, TenGoi: x.TenGoi, DVT: x.DVT,
                             KhoiLuong: x.KhoiLuong, NangSuat: x.NangSuat, NhanSu: x.NhanSu, MayMoc: x.MayMoc, TuNgay: d.tu, DenNgay: d.den,
                             ChiPhi: coCp ? x.ChiPhi : null, GhiChu: x.GhiChu || null };
                });
                if (!moi.length) { bao("Kế hoạch đã có đủ các công việc của mẫu — không có gì để chép.", true); return; }
                st.dong = thay ? moi : st.dong.concat(moi); sua(); ve(); $n.find(".q3-dong").first().trigger("click");
                bao("Đã chép " + moi.length + " dòng từ «" + chon.ten + "»" + (gop ? " (" + gop + " hạng mục đã có — gộp công việc vào" + (boQua ? ", bỏ " + boQua + " việc đã có" : "") + ")" : "") + (lech ? ", dời " + (lech > 0 ? "+" : "") + lech + " ngày" : "") + " — bấm Lưu để ghi (Ctrl+Z hoàn tác).");
            }
            $n.on("input", ".q3-mau-tim input", function () { var v = this.value.trim(); clearTimeout(hen); hen = setTimeout(function () { tai(v); }, 300); })
              .on("click", ".q3-mau-dong", function () {
                  var $b = $(this); chon = { id: $b.data("id"), ten: $b.find(".q3-mau-ten").text() };
                  $b.prop("disabled", true).append(" <i class='far fa-spinner fa-spin'></i>");
                  goi("khth-doc", { DuAnId: chon.id }).done(function (r) { mau = ((r && r.Dong) || []).slice().sort(function (a, b) { return (+a.ThuTu || 0) - (+b.ThuTu || 0); }); if (!mau.length) { bao("Dự án này không còn dòng kế hoạch.", true); tai(""); return; } xem(); })
                    .fail(function (m) { bao(m, true); $b.prop("disabled", false).find(".fa-spinner").remove(); });
              })
              .on("click", "[data-m='lai']", function () { $n.find(".q3-mau-xem").prop("hidden", true).empty(); $n.find(".q3-mau-ds, .q3-mau-tim").prop("hidden", false); $n.find(".q3-mau-dong").prop("disabled", false).find(".fa-spinner").remove(); })
              .on("click", "[data-m='chep']", chep);
            tai(""); setTimeout(function () { $n.find(".q3-mau-tim input").trigger("focus"); }, 50);
        }
        function nhapExcel() {
            docExcel(function (rows) {
                var dau = (rows[0] || []).map(function (x) { return (w.sbBoDau ? sbBoDau(String(x)) : String(x)).toLowerCase(); });
                var c = function (re, md) { for (var i = 0; i < dau.length; i++) if (re.test(dau[i])) return i; return md; };
                var cS = c(/^stt/, 0), cT = c(/hang muc|cong viec|ten/, 1), cD = c(/dvt|don vi tinh/, 2), cK = c(/khoi luong/, 3), cN = c(/nang suat/, 4), cH = c(/nhan su/, 5), cM = c(/may/, 6), cTu = c(/tu ngay|bat dau/, 7), cDen = c(/den ngay|ket thuc/, 8), cC = c(/chi phi/, 9);
                function ngay(v) { if (v instanceof Date) return iso(v); var s = String(v || "").trim(), m = s.match(/^(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{4})$/); if (m) return m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2); return /^\d{4}-\d{2}-\d{2}/.test(s) ? s.slice(0, 10) : ""; }
                var moi = [], hm = null;
                rows.slice(1).forEach(function (r) {
                    var ten = String(r[cT] || "").trim(); if (!ten) return;
                    var stt = String(r[cS] || "").trim(), laCon = stt.indexOf(".") > 0 && hm;
                    var x = { Id: uid(), ChaId: laCon ? hm.Id : null, TenGoi: ten, DVT: String(r[cD] || "").trim(), KhoiLuong: so(r[cK]), NangSuat: so(r[cN]), NhanSu: so(r[cH]), MayMoc: so(r[cM]), TuNgay: ngay(r[cTu]), DenNgay: ngay(r[cDen]), ChiPhi: so(r[cC]) };
                    if (laCon) { var k = (w.sbBoDau ? sbBoDau(ten) : ten).toLowerCase(), cv = (st.cvDs || []).filter(function (c) { return (w.sbBoDau ? sbBoDau(c.Ten || "") : c.Ten || "").toLowerCase() === k; })[0]; if (cv) { x.CongViecId = cv.Id; x.TenGoi = cv.Ten; } }
                    if (!laCon) hm = x; tinhNgay(x, false); moi.push(x);
                });
                if (!moi.length) return bao("Tệp không có dòng kế hoạch (tải «Tệp mẫu Excel» ở Tiện ích để xem cột).", true);
                if (st.dong.length && !confirm("Thêm " + moi.length + " dòng vào sau kế hoạch hiện có? (Huỷ = không nhập)")) return;
                var thieu = moi.filter(function (x) { return x.ChaId && !x.CongViecId; }).length;
                st.dong = st.dong.concat(moi); sua(); ve(); bao("Đã nhập " + moi.length + " dòng — " + (thieu ? thieu + " công việc chưa khớp danh mục (ô đỏ), bấm vào để chọn rồi Lưu." : "bấm Lưu để ghi."), !!thieu);
            });
        }
        /* 14/12 chủ dự án «lưu đè, không bản sao — nhưng lưu lịch sử khi nào, ai điều chỉnh gì»: so ảnh chụp trước / sau từng lần lưu ra danh sách thay đổi */
        var TRUONG_KH = [["TenGoi", "tên"], ["KhoiLuong", "khối lượng", 1], ["DVT", "ĐVT"], ["NangSuat", "năng suất", 1], ["NhanSu", "nhân sự", 1], ["MayMoc", "máy móc", 1],
                         ["TuNgay", "từ ngày", 2], ["DenNgay", "đến ngày", 2], ["ChiPhi", "chi phí", 3], ["CongViecId", "công việc gắn", 4]];
        function giaTri(v, k) {
            if (v == null || v === "") return "trống";
            if (k === 1) return fs(+v); if (k === 2) return ddmm(String(v).slice(0, 10)); if (k === 3) return tr(+v) + " trđ";
            if (k === 4) return (st.cv && st.cv[v]) || "đã gắn"; return "«" + String(v) + "»";
        }
        function soSanh(truoc, sau, truong, tenCua) {
            var mT = {}, mS = {}, ra = []; (truoc || []).forEach(function (x) { mT[x.Id] = x; }); (sau || []).forEach(function (x) { mS[x.Id] = x; });
            (sau || []).forEach(function (x) {
                var a = mT[x.Id]; if (!a) { ra.push("<li class='them'><b>Thêm</b> " + E(tenCua(x)) + "</li>"); return; }
                var d = truong.filter(function (f) { var u = a[f[0]], v = x[f[0]]; if (f[2] === 1 || f[2] === 3) { u = u == null || u === "" ? null : +u; v = v == null || v === "" ? null : +v; } else if (f[2] === 2) { u = u ? String(u).slice(0, 10) : null; v = v ? String(v).slice(0, 10) : null; } else { u = u == null || u === "" ? null : String(u).toUpperCase(); v = v == null || v === "" ? null : String(v).toUpperCase(); } return u !== v; })
                    .map(function (f) { return f[1] + " " + E(giaTri(a[f[0]], f[2])) + " → " + E(giaTri(x[f[0]], f[2])); });
                if (d.length) ra.push("<li><b>Sửa</b> " + E(tenCua(x)) + ": " + d.join("; ") + "</li>");
            });
            (truoc || []).forEach(function (x) { if (!mS[x.Id]) ra.push("<li class='bo'><b>Bỏ</b> " + E(tenCua(x)) + "</li>"); });
            return ra;
        }
        function chiTietHtml(ra) { return ra.length ? "<ul class='q3-ls-ct'>" + ra.slice(0, 12).join("") + (ra.length > 12 ? "<li>… và " + (ra.length - 12) + " thay đổi khác</li>" : "") + "</ul>" : "<small class='q3-mo'>Không đổi số liệu</small>"; }
        me.lichSu = function () {
            if (!ctx.id()) { bao("Dự án chưa lưu — chưa có lịch sử.", true); return; }
            goi("khth-lichsu", { DuAnId: ctx.id() }).done(function (ds) {
                ds = ds || [];
                var tenDong = function (m) { return function (x) { var c = x.ChaId && m[x.ChaId]; return (c ? (c.TenGoi || "") + " › " : "") + (x.TenGoi || "(chưa đặt tên)"); }; };
                var $n = moHop("Lịch sử lưu kế hoạch thực hiện", ds.length ? "<p class='q3-ghi'><i class='far fa-info-circle'></i> Mỗi lần lưu ghi đè thẳng vào kế hoạch (không tạo bản sao); lịch sử giữ ai lưu, lúc nào và điều chỉnh gì — phục hồi được về trước bất kỳ lần nào.</p>" +
                    "<table class='q3-bang q3-ls'><thead><tr><th>Thời điểm</th><th>Người lưu</th><th>Thao tác</th><th>Điều chỉnh</th><th class='q3-so'>Chi phí trước (trđ)</th><th class='q3-so'>Sau (trđ)</th><th></th></tr></thead><tbody>" +
                    ds.map(function (x, i) {
                        var truoc = x.TruocKhi || [], sau = i ? ds[i - 1].TruocKhi || [] : st.dongLuu || [], m = {};
                        truoc.concat(sau).forEach(function (y) { m[y.Id] = y; });
                        return "<tr><td>" + E(x.Ngay) + "</td><td>" + E(x.Nguoi) + "</td><td>" + (x.HanhDong === "PHUCHOI" ? "Phục hồi" : "Lưu") + "</td><td>" + chiTietHtml(soSanh(truoc, sau, TRUONG_KH, tenDong(m))) + "</td><td class='q3-so'>" + tr(x.TongCu) + "</td><td class='q3-so'>" + tr(x.TongMoi) +
                        "</td><td>" + (khoa() || !ctx.coKh ? "" : "<button type='button' class='btn btn-light q3-nut' data-ph='" + x.Id + "'><i class='far fa-undo'></i> Phục hồi</button>") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='q3-rong'>Chưa có lần lưu nào.</p>");
                $n.on("click", "[data-ph]", function () {
                    if (!confirm("Đưa kế hoạch thực hiện về trạng thái trước lần lưu này?")) return;
                    goi("khth-phuchoi", { DuAnId: ctx.id(), DanhSach: JSON.stringify({ LsId: +this.getAttribute("data-ph") }) }).done(function (r) { $n.remove(); bao("Đã phục hồi."); nhan(r); }).fail(function (m) { bao(m, true); });
                });
            }).fail(function (m) { bao(m, true); });
        };
        me.lichSuChi = function () {
            if (!ctx.id()) { bao("Dự án chưa lưu — chưa có lịch sử.", true); return; }
            goi("khth-chi-lichsu", { DuAnId: ctx.id() }).done(function (ds) {
                ds = ds || []; var ten = { THEM: "Thêm", SUA: "Sửa", XOA: "Xoá", PHUCHOI: "Phục hồi" };
                var TC = [["NoiDungChi", "nội dung"], ["NgayChi", "ngày chi", 2], ["KhoiLuongDat", "khối lượng", 1], ["DonGiaChi", "đơn giá", 1], ["ThanhTienThucTe", "thành tiền", 1], ["TrangThaiId", "tình trạng", 5]];
                var ctChi = function (x) {
                    if (x.HanhDong === "THEM") return "<small>" + fs(so(x.TienMoi), 0) + " đ" + (x.SauKhi && x.SauKhi.TrangThaiId === 0 ? " · chưa chi" : "") + "</small>";
                    if (x.HanhDong === "XOA") return "<small>xoá khoản " + fs(so(x.TienCu), 0) + " đ</small>";
                    if (!x.TruocKhi || !x.SauKhi) return "";
                    var d = TC.filter(function (f) { var u = x.TruocKhi[f[0]], v = x.SauKhi[f[0]]; if (f[2] === 2) { u = u ? String(u).slice(0, 10) : null; v = v ? String(v).slice(0, 10) : null; } return String(u == null ? "" : u) !== String(v == null ? "" : v); })
                        .map(function (f) { var g = function (v) { return f[2] === 5 ? (v === 0 ? "chưa chi" : "đã chi") : f[2] === 1 ? (v == null ? "trống" : fs(+v, 0)) : f[2] === 2 ? (v ? ddmm(String(v).slice(0, 10)) : "trống") : "«" + (v || "") + "»"; }; return f[1] + " " + E(g(x.TruocKhi[f[0]])) + " → " + E(g(x.SauKhi[f[0]])); });
                    return d.length ? "<small>" + d.join("; ") + "</small>" : "<small class='q3-mo'>Không đổi số liệu</small>";
                };
                var $n = moHop("Lịch sử ghi nhận chi phí", ds.length ? "<table class='q3-bang'><thead><tr><th>Thời điểm</th><th>Người</th><th>Thao tác</th><th>Nội dung chi</th><th>Điều chỉnh</th><th class='q3-so'>Trước (đ)</th><th class='q3-so'>Sau (đ)</th><th></th></tr></thead><tbody>" +
                    ds.map(function (x) { return "<tr><td>" + E(x.Ngay) + "</td><td>" + E(x.Nguoi) + "</td><td>" + (ten[x.HanhDong] || E(x.HanhDong)) + "</td><td>" + E(x.NoiDungChi || "") + "</td><td>" + ctChi(x) + "</td><td class='q3-so'>" + fs(x.TienCu, 0) + "</td><td class='q3-so'>" + fs(x.TienMoi, 0) +
                        "</td><td>" + (!ctx.coKh ? "" : "<button type='button' class='btn btn-light q3-nut' data-ph='" + x.Id + "' title='Đưa khoản chi về như trước lần này'><i class='far fa-undo'></i> Phục hồi</button>") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='q3-rong'>Chưa có lần ghi nhận nào.</p>");
                $n.on("click", "[data-ph]", function () {
                    if (!confirm("Đưa khoản chi về như trước lần này?")) return;
                    goi("khth-chi-phuchoi", { DuAnId: ctx.id(), DanhSach: JSON.stringify({ LsId: +this.getAttribute("data-ph") }) }).done(function (r) { $n.remove(); bao("Đã phục hồi."); st.kc = ((r && r.KhoanChi) || []).map(function (x) { return $.extend({}, x); }); st.kcGoc = ((r && r.KhoanChi) || []).map(function (x) { return $.extend({}, x); }); ve(); }).fail(function (m) { bao(m, true); });
                });
            }).fail(function (m) { bao(m, true); });
        };
        function nhan(r) {
            r = r || {}; st.daNap = true; st.ban = false; ctx.ban();
            st.phien = r.PhienLuu; st.coNl = !!r.CoNguonLuc;   // 16/12
            st.da = r.DuAn || {}; st.kh = r.KeHoach || null; st.hmHd = r.HangMucHd || []; st.goiY = r.GoiY || []; st.hdKh = r.HopDong || [];
            st.dong = (r.Dong || []).map(function (x) { return $.extend({}, x); }); st.dongLuu = (r.Dong || []).map(function (x) { return $.extend({}, x); });
            st.ls = []; st.lsLai = []; st.snap = JSON.stringify(st.dong);
            st.kc = (r.KhoanChi || []).map(function (x) { return $.extend({}, x); }); st.kcGoc = (r.KhoanChi || []).map(function (x) { return $.extend({}, x); });
            napCv().always(ve);
        }
        function nap(ep) {
            if (st.daNap && !ep) return $.Deferred().resolve().promise();
            if (!ctx.id()) { nhan({ DuAn: ctx.da() }); return $.Deferred().resolve().promise(); }
            goi("dinhmuc-hd", { DuAnId: ctx.id() }).done(function (d) { st.dm = d || null; st.ngan = d && (d.HangMuc || []).some(function (h) { return h.KhoanLoaiId; }) ? d.TongC : null; if (st.daNap) ve(); });
            napPb();
            return goi("khth-doc", { DuAnId: ctx.id() }).done(nhan).fail(function (m) { $p.html("<div class='q3-rong q3-loi'><i class='fas fa-exclamation-circle'></i> " + E(m) + "</div>"); });
        }
        function luu() {
            if (!ctx.coKh) { bao("Bạn chỉ có quyền xem kế hoạch thực hiện.", true); return $.Deferred().reject().promise(); }
            // 14/12: dòng trống hẳn (vừa bấm «Thêm» chưa nhập gì, không có công việc con) → bỏ qua, không chặn lưu
            var trong = function (x) { return !String(x.TenGoi || "").trim() && !so(x.KhoiLuong) && !so(x.NangSuat) && !so(x.NhanSu) && !so(x.MayMoc) && !so(x.ChiPhi) && !x.CongViecId && !cuaCha(x.Id).length; };
            st.dong = st.dong.filter(function (x) { return !trong(x); });
            var thieu = st.dong.filter(function (x) { return !String(x.TenGoi || "").trim(); });
            if (thieu.length) { ve(); $p.find("tr[data-id='" + thieu[0].Id + "'] [data-f='TenGoi']").trigger("focus"); bao("Còn " + thieu.length + " dòng có số liệu nhưng chưa có tên — nhập tên (ô đang chọn) rồi lưu lại.", true); return $.Deferred().reject().promise(); }
            var chuaCv = st.dong.filter(function (x) { return x.ChaId && !x.CongViecId; });
            if (chuaCv.length) { ve(); $p.find("tr[data-id='" + chuaCv[0].Id + "'] [data-k='gan-cv']").trigger("focus"); bao("Còn " + chuaCv.length + " công việc chưa chọn từ danh mục Công việc (ô đỏ) — bấm vào để chọn rồi lưu lại.", true); return $.Deferred().reject().promise(); }
            var sai = st.dong.filter(function (x) { return x.TuNgay && x.DenNgay && x.DenNgay < x.TuNgay; });
            if (sai.length) { bao("«" + sai[0].TenGoi + "»: ngày kết thúc trước ngày bắt đầu.", true); return $.Deferred().reject().promise(); }
            xep();
            var ds = st.dong.map(function (x) { return { Id: x.Id, ChaId: x.ChaId, HangMucHdId: x.HangMucHdId, CongViecId: x.CongViecId, TenGoi: x.TenGoi, DVT: x.DVT, KhoiLuong: so(x.KhoiLuong), NangSuat: so(x.NangSuat), NhanSu: so(x.NhanSu), MayMoc: so(x.MayMoc), TuNgay: x.TuNgay || null, DenNgay: x.DenNgay || null, ChiPhi: so(x.ChiPhi), GhiChu: x.GhiChu, DongKeHoachId: x.DongKeHoachId, HopDongId: null, MaDichVu: x.ChaId ? null : x.MaDichVu || null }; });
            return goi("khth-luu", { DuAnId: ctx.id(), DanhSach: JSON.stringify({ PhienLuu: st.phien, Dong: ds }) })
                .done(function (r) { bao("Đã lưu kế hoạch thực hiện."); nhan(r); $(document).trigger("sb:duAnDaLuu", [ctx.id()]); })
                .fail(function (m) { bao(m, true); });
        }
        return me;
    }

    /* ---------- hộp nổi dùng chung (✕ / Esc / bấm nền) ---------- */
    function moHop(tieuDe, noiDung, khiDong) {
        var $n = $("<div class='q3-nen' role='dialog' aria-modal='true'><div class='q3-hop'><div class='q3-hop-dau'><h5>" + E(tieuDe) + "</h5><button type='button' class='q3-ic q3-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='far fa-times'></i></button></div><div class='q3-hop-than'>" + noiDung + "</div></div></div>").appendTo("body");
        var dong = function () { $n.remove(); $(document).off("keydown.q3hop"); if (khiDong) khiDong(); };
        $n.on("click", function (e) { if (e.target === $n[0]) dong(); }).on("click", ".q3-dong", dong);
        $(document).off("keydown.q3hop").on("keydown.q3hop", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } });
        return $n;
    }

    /* ======================================================================================
       KHỞI TẠO trong PopupAddNew: thanh 3 tab + chân trang theo tab
       ====================================================================================== */
    /* 14/12 tối chủ dự án: «linh hoạt cập nhật hạn hợp đồng — hạn chót tự tính ra ngày. Ví dụ HĐ chỉnh lý số hoá UBND VT:
       thời gian thực hiện = 90 ngày làm việc kể từ ngày HĐ ký và ngày BLTHHĐ → HẠN CUỐI THỰC HIỆN HỢP ĐỒNG DỰ KIẾN».
       Một dự án một hợp đồng chính → nằm ngay trong tab 01 «Hợp đồng và mốc thời gian» (không tách chức năng riêng).
       Mốc = ngày muộn hơn của «Ký ngày» và «Ngày BLTHHĐ» (hoặc chọn một trong hai); đếm từ ngày hôm sau; ngày làm việc = T2–T6 trừ ngày lễ.
       Kết quả điền vào ô «Hạn chót (deadline)» sẵn có (vẫn sửa tay được); tham số lưu sau khi tab 01 lưu (sp_DUAN_HopDong_ThoiHan). */
    function ThoiHan1(ctx, $root) {
        var $han = $root.find("#DieuKienTrienKhai_KetThuc"), $ky = $root.find("#KyNgay"), $hl = $root.find("#DieuKienTrienKhai_BatDau");
        if (!$han.length || $root.find(".qa-th1").length) return null;
        var st = { NgayBaoLanh: "", SoNgay: null, LoaiNgay: "LV", MocTinh: "SAU", ngayLe: {}, sua: false, hanTu: "" };
        var kp = function ($i) { return $i.data("kendoDatePicker"); };
        var ngay = function ($i) { var k = kp($i), v = k ? k.value() : null; return v ? iso(v) : ""; };
        var datNgay = function ($i, v) { var k = kp($i); if (k) { k.value(v ? dn(v) : null); k.trigger("change"); } else $i.val(v); };
        var $f = $("<div class='qa-field qa-th1'><div class='form-group'><label>Thời hạn thực hiện</label><input class='qa-input' data-t1='SoNgay' inputmode='numeric' placeholder='90' aria-label='Thời hạn thực hiện'></div></div>" +
            "<div class='qa-field'><div class='form-group'><label>Đơn vị tính thời hạn</label><select class='qa-input' data-t1='LoaiNgay'><option value='LICH'>Ngày</option><option value='LV'>Ngày làm việc</option></select></div></div>");
        var $kqo = $("<div class='qa-field qa-full'><small class='qa-th1-kq'></small></div>"), $kt = $root.find("#ThoiGianKetThuc");
        $hl.closest(".qa-field").after($f); $kt.closest(".qa-field").after($kqo);
        function moc() { var h0 = ngay($hl); if (h0) return h0; var k = ngay($ky), b = st.NgayBaoLanh || ""; return st.MocTinh === "KY" ? k : st.MocTinh === "BL" ? b : (!k || !b ? (k || b) : (b > k ? b : k)); }
        function tinh() {
            var m = dn(moc()), n = parseInt(st.SoNgay, 10);
            if (!m || !(n > 0)) return "";
            if (st.LoaiNgay === "LICH") { m.setDate(m.getDate() + n); return iso(m); }
            var c = 0, g = 0;
            while (c < n && g < 5000) { m.setDate(m.getDate() + 1); g++; var t = m.getDay(); if (t !== 0 && t !== 6 && !st.ngayLe[iso(m)]) c++; }
            return iso(m);
        }
        // tự điền hạn chót khi đủ dữ liệu; hạn đang có khác số tự tính (sửa tay) thì giữ, chỉ báo
        function capNhat(dien) {
            var tu = tinh(), m = moc(), cur = ngay($han), kt = ngay($kt), $kq = $kqo.find(".qa-th1-kq");
            if (tu && (dien || !cur || cur === st.hanTu)) { datNgay($han, tu); cur = tu; }   // hạn hợp đồng đang lưu (không còn ô riêng) vẫn cập nhật để nhắc hạn đúng
            if (tu && !kt) { datNgay($kt, tu); kt = tu; }
            st.hanTu = tu; $kqo.prop("hidden", !tu && !cur);
            $kq.html(tu ? "Theo thời hạn hợp đồng: kết thúc <b>" + ddmm(tu) + "</b> (" + st.SoNgay + (st.LoaiNgay === "LICH" ? " ngày" : " ngày làm việc, trừ thứ 7, chủ nhật, ngày lễ") + " tính từ " + ddmm(m) + ")" + (kt !== tu ? " <button type='button' class='qa-th1-lk'>Dùng ngày này</button>" : "")
                : cur ? "Hạn hợp đồng đang lưu: <b>" + ddmm(cur) + "</b>" : "");
        }
        function veO() {
            $f.find("[data-t1='SoNgay']").val(st.SoNgay > 0 ? st.SoNgay : "");
            $f.find("[data-t1='LoaiNgay']").val(st.LoaiNgay);
        }
        $f.on("change", "[data-t1]", function () {
            var f = $(this).data("t1"), v = this.value; if (f === "SoNgay") v = parseInt(String(v).replace(/\D/g, ""), 10) || null;
            st[f] = v; st.sua = true; capNhat(true);
        });
        $kqo.on("click", ".qa-th1-lk", function () { var tu = tinh(); if (tu) datNgay($kt, tu); capNhat(true); st.sua = true; });
        [$hl, $kt].forEach(function ($i) { $i.on("change.th1", function () { capNhat(false); }); var k2 = kp($i); if (k2) k2.bind("change", function () { capNhat(false); }); });
        $ky.on("change.th1", function () { capNhat(false); }); var kk = kp($ky); if (kk) kk.bind("change", function () { capNhat(false); });
        // 14/12 tối: dự án chưa lưu vẫn nạp ngày lễ (BE trả riêng ngày lễ) — trước đây bỏ qua nên hạn chót thiếu ngày lễ
        goi("duan-thoihan-doc", ctx.id() ? { DuAnId: ctx.id() } : {}).done(function (r) {
            r = r || {}; (r.NgayLe || []).forEach(function (l) { st.ngayLe[l.Ngay] = 1; });
            st.NgayBaoLanh = r.NgayBaoLanh || ""; st.SoNgay = r.SoNgay; st.LoaiNgay = r.LoaiNgay || "LV"; st.MocTinh = r.MocTinh || "SAU";
            st.hanTu = tinh(); veO(); capNhat(false);
        }).fail(function () { capNhat(false); });
        return {
            ban: function () { return st.sua; },
            luu: function (id) {
                if (!st.sua || !id) return $.Deferred().resolve().promise();
                return goi("duan-thoihan-luu", { DuAnId: id, DanhSach: JSON.stringify({ NgayBaoLanh: st.NgayBaoLanh || "", SoNgay: st.SoNgay || null, LoaiNgay: st.LoaiNgay, MocTinh: st.MocTinh }) })
                    .done(function () { st.sua = false; }).fail(function (m) { bao("Chưa lưu được thời gian thực hiện hợp đồng: " + m, true); });
            }
        };
    }
    /* ===== 15/12 «✨ Trợ lý AI» CHUNG CHO MỌI TAB của Cập nhật dự án (chủ dự án: «tích hợp thêm AI (đang sử dụng) để cảnh báo tính toán,
       đề xuất… tất cả các tab»). Mỗi tab tự đưa: ds (kiểm tra theo quy tắc — miễn phí, luôn có), tinh (phép tính), anh (ảnh chụp số liệu gửi AI).
       AI chỉ khi bấm: BE quanlyduan/khth-ai → AiKhoa.HoiJson (Claude → Google → ChatGPT theo Cấu hình chung); không tự sửa dữ liệu.
       Kết quả giữ trong phiên theo dự án × tab (TL_KQ). Khung nổi bên phải, đóng ✕ / Esc / bấm lại nút. */
    var TL_KQ = {};
    function troLy1(ctx, $root) {   // tab 01 Thông tin chung — đọc ô trên form
        var hn = iso(new Date()), ds = [], tinh = [], them = function (m, nd) { ds.push({ muc: m, nd: nd }); };
        var v = function (n) { var $i = $root.find("[name='" + n + "'],#" + n).first(), k = $i.data("kendoDatePicker") || $i.data("kendoDropDownList") || $i.data("kendoComboBox");
            if (k && k.value) { var x = k.value(); return x instanceof Date ? iso(x) : (x == null ? "" : String(x)); } return $.trim($i.val() || ""); };
        var txt = function (n) { var $i = $root.find("#" + n).first(), k = $i.data("kendoDropDownList") || $i.data("kendoComboBox"); return k && k.text ? $.trim(k.text()) : $.trim($i.find("option:selected").text() || ""); };
        var bd = v("ThoiGianBatDau"), kt = v("ThoiGianKetThuc"), ky = v("KyNgay"), han = v("DieuKienTrienKhai_KetThuc"), hl = v("DieuKienTrienKhai_BatDau"), nt = v("HoanThanh_NgayNghiemThu"), dv = ctx.dichVu();
        var tt = txt("TrangThaiDuAnId"), xong = /kết thúc|hoàn thành|nghiệm thu|đóng/i.test(tt);
        if (!v("TenDuAn")) them("bad", "Chưa có tên dự án."); if (!v("MaDuAn")) them("warn", "Chưa có mã dự án.");
        if (!v("ChuDauTuId")) them("warn", "Chưa chọn Bên A (chủ đầu tư / khách hàng).");
        if (!v("NguoiChuTriId")) them("bad", "Chưa có người chủ trì — không ai nhận nhắc việc, cảnh báo của dự án.");
        if (!dv.length) them("warn", "Chưa tích «Dịch vụ / Hạng mục chính» — bảng giá và kế hoạch chưa chia được theo hạng mục.");
        if (!bd || !kt) them("warn", "Thiếu ngày bắt đầu hoặc ngày bàn giao.");
        if (bd && kt && kt < bd) them("bad", "Ngày bàn giao trước ngày bắt đầu.");
        if (kt && kt < hn && !xong) them("bad", "Đã qua ngày bàn giao " + ddmm(kt) + " (" + (soNgay(kt, hn) - 1) + " ngày) mà trạng thái vẫn «" + (tt || "chưa kết thúc") + "».");
        if (han && kt && kt > han) them("bad", "Ngày bàn giao " + ddmm(kt) + " sau hạn chót hợp đồng " + ddmm(han) + " — có thể bị phạt chậm tiến độ.");
        if (han && han < hn && !xong && !nt) them("bad", "Đã quá hạn chót hợp đồng " + ddmm(han) + " mà chưa có ngày nghiệm thu.");
        if (ky && bd && bd < ky) them("warn", "Ngày bắt đầu trước ngày ký hợp đồng " + ddmm(ky) + ".");
        if (v("HopDongSo") && !ky) them("warn", "Có số hợp đồng nhưng chưa có ngày ký.");
        if (bd && kt) tinh.push({ ten: "Thời gian thực hiện", gt: soNgay(bd, kt) + " ngày lịch", cach: ddmm(bd) + " → " + ddmm(kt) });
        if (kt && !xong) tinh.push({ ten: kt >= hn ? "Còn lại đến bàn giao" : "Đã trễ bàn giao", gt: Math.abs(soNgay(hn, kt) - 1) + " ngày", cach: "hôm nay " + ddmm(hn) + " so với " + ddmm(kt) });
        if (han && !xong) tinh.push({ ten: han >= hn ? "Còn lại đến hạn chót hợp đồng" : "Đã quá hạn chót hợp đồng", gt: Math.abs(soNgay(hn, han) - 1) + " ngày", cach: "hôm nay " + ddmm(hn) + " so với " + ddmm(han) });
        var thu = { bad: 0, warn: 1 }; ds.sort(function (a, b) { return thu[a.muc] - thu[b.muc]; });
        return { ten: "Thông tin chung", ds: ds, tinh: tinh, anh: { hom_nay: hn, du_an: { ten: v("TenDuAn"), ma: v("MaDuAn"), trang_thai: tt, phan_loai: txt("PhanLoai"), uu_tien: txt("MucDoUuTien"), ben_a: txt("ChuDauTuId"), chu_tri: txt("NguoiChuTriId"),
            dich_vu: dv, dia_diem: v("DiaDiemTrienKhai"), ngay_bat_dau: bd || null, ngay_ban_giao: kt || null, ky_ngay: ky || null, hieu_luc_hd: hl || null, han_chot_hd: han || null, ngay_nghiem_thu: nt || null,
            mo_ta: (v("MoTaNgan") || "").slice(0, 500), kho_khan: ($.trim($root.find("#txtKhoKhanVuongMac").val() || "")).slice(0, 500) },
            canh_bao_he_thong: ds.map(function (q) { return (q.muc === "bad" ? "[CAO] " : "[CHÚ Ý] ") + q.nd; }), tinh_toan_he_thong: tinh.map(function (q) { return q.ten + ": " + q.gt; }) } };
    }
    function TroLyAi(ctx, $root, lay) {   // lay() → { tab, ten, ds, tinh, anh, xem(con)? } của tab đang mở
        var $k = null, mo = false;
        function khoa() { var x = lay(); return (ctx.id() || "") + "|" + (x ? x.tab : 0); }
        function veKq(a) {
            if (!a) return "";
            if (a.dang) return "<p class='q3-ghi'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> AI đang phân tích…</p>";
            if (a.loi) return "<p class='q3-ghi q3-canh'><i class='far fa-exclamation-triangle' aria-hidden='true'></i> " + E(a.loi) + "</p>";
            var h = "";
            if (a.tho) h = "<div class='q3-tl-kq'><p>" + E(a.tho).replace(/\n/g, "<br>") + "</p></div>";
            else if (a.kq) {
                var q = a.kq, dg = { xanh: ["xanh", "Đúng hướng"], vang: ["vang", "Cần chú ý"], "do": ["do", "Nguy cơ"] }[String(q.danh_gia || "").toLowerCase()] || null, arr = function (v) { return Array.isArray(v) ? v : []; };
                h = "<div class='q3-tl-kq'>" + (dg ? "<p class='q3-tl-dg'><span class='q3-tl-den3 " + dg[0] + "'></span><b>" + dg[1] + "</b></p>" : "") + (q.tom_tat ? "<p>" + E(q.tom_tat) + "</p>" : "") +
                    (arr(q.canh_bao).length ? "<h6>Cảnh báo</h6><ul class='q3-tl-ds'>" + arr(q.canh_bao).map(function (c) { var m = c.muc === "cao" ? "bad" : c.muc === "thap" ? "mute" : "warn"; return "<li class='" + m + "'><i class='fas fa-" + (m === "bad" ? "exclamation-circle" : "exclamation-triangle") + "' aria-hidden='true'></i><span>" + E(c.noi_dung || "") + "</span></li>"; }).join("") + "</ul>" : "") +
                    (arr(q.de_xuat).length ? "<h6>Đề xuất nên làm</h6><ul class='q3-tl-dx'>" + arr(q.de_xuat).map(function (d) { return "<li><b>" + E(d.viec || "") + "</b><small>" + [d.ai, d.han].filter(Boolean).map(E).join(" · ") + (d.tac_dung ? "<br>" + E(d.tac_dung) : "") + "</small></li>"; }).join("") + "</ul>" : "") +
                    (arr(q.tinh_toan).length ? "<h6>AI tính thêm</h6><ul class='q3-tl-ds'>" + arr(q.tinh_toan).map(function (d) { return "<li class='mute'><i class='far fa-calculator' aria-hidden='true'></i><span>" + E(d.noi_dung || "") + (d.cach_tinh ? "<small>" + E(d.cach_tinh) + "</small>" : "") + "</span></li>"; }).join("") + "</ul>" : "") + "</div>";
            }
            return h + "<p class='q3-ghi'><i class='far fa-info-circle' aria-hidden='true'></i> Do " + E(a.ai || "AI") + " soạn lúc " + E(a.luc || "") + " — chỉ để tham khảo, kiểm lại số trước khi quyết định.</p>";
        }
        function ve() {
            dem(); if (!mo) return; var x = lay();
            if (!$k) { $k = $("<aside class='q3-tlk' role='dialog' aria-label='Trợ lý AI'></aside>").appendTo($root); }
            if (!x) { $k.html("<div class='q3-tlk-dau'><b><i class='fas fa-magic' aria-hidden='true'></i>Trợ lý AI</b><button type='button' class='q3-pt-dong' data-tlk='dong' title='Đóng (Esc)' aria-label='Đóng'><i class='far fa-times'></i></button></div><p class='q3-ghi'>Đang tải số liệu tab này…</p>"); return; }
            var a = TL_KQ[khoa()];
            $k.html("<div class='q3-tlk-dau'><b><i class='fas fa-magic' aria-hidden='true'></i>Trợ lý AI · " + E(x.ten) + "</b><button type='button' class='q3-pt-dong' data-tlk='dong' title='Đóng (Esc)' aria-label='Đóng'><i class='far fa-times'></i></button></div>" +
                "<div class='q3-tlk-than'><section class='q3-tl'><h6><i class='far fa-shield-check' aria-hidden='true'></i>Kiểm tra tự động <span class='q3-dem" + (x.ds.length ? " co" : "") + "'>" + x.ds.length + "</span><small>theo quy tắc, không dùng AI</small></h6>" +
                (x.ds.length ? "<ul class='q3-tl-ds'>" + x.ds.slice(0, 25).map(function (q) { return "<li class='" + q.muc + "'><i class='fas fa-" + (q.muc === "bad" ? "exclamation-circle" : "exclamation-triangle") + "' aria-hidden='true'></i><span>" + E(q.nd) + "</span>" +
                    (q.con && x.xem ? "<button type='button' class='btn btn-light q3-nut q3-tl-den' data-tlk-con='" + E(q.con) + "'>Xem</button>" : "") + "</li>"; }).join("") + (x.ds.length > 25 ? "<li class='mute'><span>… và " + (x.ds.length - 25) + " mục khác</span></li>" : "") + "</ul>"
                    : "<p class='q3-ghi q3-tot'><i class='fas fa-check-circle' aria-hidden='true'></i> Không phát hiện vấn đề.</p>") + "</section>" +
                (x.tinh.length ? "<section class='q3-tl'><h6><i class='far fa-calculator' aria-hidden='true'></i>Tính toán</h6><ul class='q3-tl-tinh'>" + x.tinh.map(function (q) { return "<li><span>" + E(q.ten) + "</span><b>" + E(q.gt) + "</b><small>" + E(q.cach || "") + "</small></li>"; }).join("") + "</ul></section>" : "") +
                "<section class='q3-tl q3-tl-ai'><h6><i class='fas fa-magic' aria-hidden='true'></i>Phân tích &amp; đề xuất bằng AI<small>chỉ khi bấm · không tự sửa dữ liệu</small></h6>" +
                (ctx.id() ? "<button type='button' class='btn btn-light q3-nut q3-chinh' data-tlk='hoi'" + (a && a.dang ? " disabled" : "") + "><i class='fas fa-magic' aria-hidden='true'></i>" + (a && (a.kq || a.tho) ? "Phân tích lại" : "Phân tích &amp; đề xuất") + "</button>" : "<p class='q3-ghi'>Lưu Thông tin chung của dự án trước.</p>") +
                veKq(a) + "</section></div>");
        }
        function dem() { var x = lay(), n = x ? x.ds.filter(function (q) { return q.muc === "bad"; }).length : 0; $root.find(".qa3-tl-nut .q3-dem").text(n || "").toggleClass("co", n > 0); }
        function hoi() {
            var x = lay(), k = khoa(); if (!x || !ctx.id() || (TL_KQ[k] && TL_KQ[k].dang)) return;
            TL_KQ[k] = { dang: true }; ve();
            var anh = $.extend({ phan: x.ten }, x.anh);
            goi("khth-ai", { DuAnId: ctx.id(), DanhSach: JSON.stringify(anh) })
                .done(function (r) { r = r || {}; var d = new Date(); TL_KQ[k] = { kq: r.KetQua || null, tho: r.KetQua ? null : r.Tho || "AI không trả lời.", ai: r.Ai, luc: ("0" + d.getHours()).slice(-2) + ":" + ("0" + d.getMinutes()).slice(-2) + " " + ddmm(iso(d)) }; })
                .fail(function (m) { m = String(m || ""); TL_KQ[k] = { loi: /^CHUA_BAT/.test(m) ? "Chưa bật AI (hoặc đã hết hạn mức tháng) — quản trị bật ở Cấu hình chung › Trợ lý AI. Phần kiểm tra tự động và tính toán ở trên vẫn dùng được." : m || "Không gọi được AI — thử lại." }; })
                .always(ve);
        }
        function dong() { mo = false; if ($k) $k.remove(); $k = null; $root.find(".qa3-tl-nut").attr("aria-expanded", "false"); }
        $root.on("click.q3tl", "[data-q3tl]", function () { if (mo && $(this).hasClass("qa3-tl-nut")) return dong(); mo = true; $root.find(".qa3-tl-nut").attr("aria-expanded", "true"); ve(); if ($k) $k.attr("tabindex", "-1").trigger("focus"); })
            .on("click.q3tl", "[data-tlk='dong']", dong)
            .on("click.q3tl", "[data-tlk='hoi']", hoi)
            .on("click.q3tl", "[data-tlk-con]", function () { var x = lay(); if (x && x.xem) x.xem(this.getAttribute("data-tlk-con")); ve(); })
            .on("keydown.q3tl", ".q3-tlk", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } })
            .on("change.q3tl input.q3tl", function (e) { if ($(e.target).closest(".q3-tlk").length) return; clearTimeout(dem.t); dem.t = setTimeout(function () { dem(); if (mo) ve(); }, 600); });
        return { ve: function () { dem(); if (mo) ve(); }, dong: dong };
    }
    function khoi(o) {
        // 14/12: trang có hơn một khung «#modalLoading.qlda-add» (khung cũ chưa huỷ / mở lồng) → chọn khung MỚI NHẤT chưa khởi tạo,
        // không để thanh tab của khung này điều khiển bảng của khung kia (bấm 04 lại thấy bảng 03)
        var $tat = $(o.root), $root = $tat.filter(function () { return !$(this).data("q3"); }).last();
        if (!$root.length) return $tat.last().data("q3");
        var $body = $root.find(".qa-body").first(), $foot = $root.find(".qa-foot").first();
        var ctx = { id: function () { return o.duAnId; }, ten: function () { return $root.find("[name='TenDuAn']").val() || ""; }, ma: function () { return $root.find("[name='MaDuAn']").val() || ""; },
            xemHD: !!o.xemHD, coKh: o.coKh !== false, ban: function () { capNhatNut(); },
            // 12/12 khuya: ô tích «Dịch vụ / Hạng mục chính» tab 1 (mã DM_LOAIDUAN) → hạng mục tab 3
            dichVu: function () { var DOI = { PHANMEM: "PM", CHINHLY: "CL", PHANCUNG: "PC", SOHOA: "SH", TUVAN: "TV", TRIENKHAI: "TK" };
                return $root.find("#qaDichVu input:checked").map(function () { var m = String(this.value || "").trim().toUpperCase(); return DOI[m] || m; }).get(); },
            // 14/12: hạng mục chính của bảng giá = ô «Dịch vụ / Hạng mục chính» đang tích [{Ma, Ten}]; null khi trang không có ô
            dichVuDs: function () { var $b = $root.find("#qaDichVu"); if (!$b.length || !$b.find("input").length) return null; var DOI = { PHANMEM: "PM", CHINHLY: "CL", PHANCUNG: "PC", SOHOA: "SH", TUVAN: "TV", TRIENKHAI: "TK" };
                return $b.find("input:checked").map(function () { var m = String(this.value || "").trim().toUpperCase(); return { Ma: DOI[m] || m, Ten: $.trim($(this).closest("label").text()) || m }; }).get(); },
            // 16/12: mọi ô «Dịch vụ / Hạng mục chính» (kể cả chưa tích) cho cột Phân loại tab 02; chọn phân loại chưa tích → tự tích ở tab 01
            dichVuTat: function () { var DOI = { PHANMEM: "PM", CHINHLY: "CL", PHANCUNG: "PC", SOHOA: "SH", TUVAN: "TV", TRIENKHAI: "TK" };
                return $root.find("#qaDichVu input").map(function () { var m = String(this.value || "").trim().toUpperCase(); return { Ma: DOI[m] || m, Ten: $.trim($(this).closest("label").text()) || m }; }).get(); },
            tichDv: function (ma) { var DOI = { PHANMEM: "PM", CHINHLY: "CL", PHANCUNG: "PC", SOHOA: "SH", TUVAN: "TV", TRIENKHAI: "TK" };
                var $i = $root.find("#qaDichVu input").filter(function () { var m = String(this.value || "").trim().toUpperCase(); return (DOI[m] || m) === ma; }); if ($i.length && !$i.prop("checked")) { $i.prop("checked", true).trigger("change"); dvDoi = true; } },
            soHd: function () { return $.trim($root.find("#HopDongSo").val() || ""); },
            daLuu: function () { return daLuu; },
            tongNl: function () { return t4 ? t4.tong() : 0; },
            khoaKh: function () { var d = t4 && t4.duyet(); return !!d && /^(CHODUYET|DADUYET)$/.test(d.TrangThai); },
            giaTriHd: function () { return soDau.gt || 0; }, dau: function (x) { soDau = x; veDau(); if (t1) { t1.veLd(); if (t2) t1.tamUng(t2.tamUng()); } }, chuyen: function (t) { chuyen(t); },
            duyetDoi: function (d) { veDau(); if (t2 && d) t2.ttKh(d.TrangThai === "DADUYET" ? 2 : d.TrangThai === "CHODUYET" ? 1 : 0); capNhatNut(); if (tab === 4) veKhDau(); if (t3 && t3.veLai) t3.veLai(); },
            nlDaLuu: function () { $(document).trigger("sb:duAnDaLuu", [ctx.id()]); if (t3 && !t3.ban()) t3.nap(true); }, nlDoi: function () { veDau(); },
            da: function () {   // dự án chưa lưu: lấy tên + ngày ở tab 1
                var ng = function (id) { var k = $root.find("#" + id).data("kendoDatePicker"), v = k ? k.value() : null; return v ? iso(v) : ""; };
                return { TenDuAn: ctx.ten(), BatDau: ng("ThoiGianBatDau"), KetThuc: ng("ThoiGianKetThuc") };
            } };
        var daLuu = !!o.daLuu, tab = 1, t1 = null, t2 = null, t3 = null, t4 = null, tl = null, soDau = {}, dvDoi = false, xemCv = !o.coKh && !o.xemHD, cuoi = 4;
        /* 16/12/2026 thiết kế 4 tab cố định: 01 Thông tin chung · 02 Giá trị hợp đồng · 03 Tiến độ thanh toán · 04 Kế hoạch thực hiện.
           02 + 03 chung một bộ số liệu (Tab2); 04 = dự toán nguồn lực (SBDuAn4Tab.nguonLuc) + công việc & tiến độ (Tab3). Người không xem được hợp đồng: ẩn 02, 03. */
        var TEN = { 1: ["Thông tin chung", "far fa-info-circle"], 2: ["Giá trị hợp đồng", "far fa-file-invoice-dollar"], 3: ["Tiến độ thanh toán", "far fa-credit-card"], 4: ["Kế hoạch thực hiện", "far fa-calendar-alt"] };
        var $nav = $("<nav class='qa3-tabs' role='tablist' aria-label='Các bước dự án'>" + [1, 2, 3, 4].filter(function (k) { return ctx.xemHD || k === 1 || k === 4; }).map(function (k) {
                return "<button type='button' role='tab' data-t='" + k + "'><i class='" + TEN[k][1] + " q3-buoc-ic' aria-hidden='true'></i><span>0" + k + ". " + TEN[k][0] + "</span></button>"; }).join("") +
            "</nav>");
        var $buoc = $body.find(".qa-buoc3"), $head = $root.find(".qa-head").first(); if ($buoc.length) $buoc.remove();
        $("<div class='q4-dinh'></div>").insertBefore($body).append($head, $nav);   // đầu popup + thanh tab luôn hiện khi cuộn
        var $p2 = $("<div class='qa-panel q3-panel' id='qa3Hd' role='tabpanel' hidden></div>"), $p3 = $("<div class='qa-panel q3-panel' id='qa3Tt' role='tabpanel' hidden></div>"), $p4 = $("<div class='qa-panel q3-panel' id='qa3Kh' role='tabpanel' hidden><div class='q4-kh-dau'></div><div class='q4-nl-khung'></div><div class='q4-cv-khung' hidden></div></div>");
        $body.find("#qaPanelGeneral").after($p2, $p3, $p4);
        $foot.find(".qa-tieptuc, #btnLuuNhap, #btnLuu").addClass("q3-t1");
        $("<button type='button' class='btn btn-light q3-tk' data-q3='quay'><i class='far fa-arrow-left'></i> Quay lại</button>").prependTo($foot);
        var $nhap = $("<button type='button' class='btn btn-light q3-tk' data-q3='nhap'></button>"), $tiep = $("<button type='button' class='btn btn-primary q3-tk' data-q3='tiep'></button>"), $them = $("<span class='q3-tk q4-duyet-nut'></span>");
        $foot.append($nhap, $them, $tiep);
        function gtri(id) { var $i = $root.find("#" + id), k = $i.data("kendoDatePicker") || $i.data("kendoDropDownList"), v = k && k.value ? k.value() : $i.val(); return v instanceof Date ? iso(v) : v; }
        function veDau() {   // dải thông tin đầu popup
            var $d = $root.find("#q4Dau"); if (!$d.length) return;
            var bd = gtri("ThoiGianBatDau"), kt = gtri("ThoiGianKetThuc"), n = soNgay(bd, kt), k = $root.find("#TrangThaiDuAnId").data("kendoDropDownList"), tt = k && k.value() ? $.trim(k.text()) : "", d = t4 && t4.duyet(), o1 = function (a, b, c) { return "<div" + (c ? " class='" + c + "'" : "") + "><span>" + a + "</span><b>" + b + "</b></div>"; };
            $root.find("#q4Ten").text(ctx.ten() || "Dự án mới").attr("title", ctx.ten()); $root.find("#q4Ma").text(ctx.ma());
            $d.html((ctx.xemHD ? o1("Giá trị hợp đồng", soDau.gt ? fs(soDau.gt, 0) : "–", "chinh") + o1("Giá trị trước VAT", soDau.truoc ? fs(soDau.truoc, 0) : "–") + o1("Tiền VAT", soDau.truoc ? fs(soDau.vat, 0) : "–") : "") +
                o1("Thời gian thực hiện", bd && kt ? ddmm(bd) + " – " + ddmm(kt) + (n ? " · " + n + " ngày" : "") : "–") + o1("Trạng thái", tt ? E(tt) : "–"));
        }
        $root.on("change", "#TenDuAn, #MaDuAn, #ThoiGianBatDau, #ThoiGianKetThuc, #TrangThaiDuAnId", function () { setTimeout(veDau, 0); });
        setTimeout(function () { ["ThoiGianBatDau", "ThoiGianKetThuc", "TrangThaiDuAnId"].forEach(function (id) { var k = $root.find("#" + id).data("kendoDatePicker") || $root.find("#" + id).data("kendoDropDownList"); if (k) { k.bind("change", veDau); k.bind("dataBound", veDau); } }); veDau(); }, 0);
        $head.on("click", "[data-q4]", function () {
            var v = this.getAttribute("data-q4"), ten = (ctx.ma() ? ctx.ma() + " — " : "") + ctx.ten();
            if (v === "nhantin") { if (w.sbSoTay) sbSoTay({ tab: "chat" }); }
            else if (v === "ghichu") { if (w.sbSoTay) sbSoTay({ tab: "gc", html: "<h1>" + E(ten) + "</h1><p><br></p>", tm: "Dự án" }); }
            else if (v === "tep") { chuyen(1); var $s = $root.find(".qa21-tep").first(); $s.closest("details").prop("open", true); if ($s.length) setTimeout(function () { $s[0].scrollIntoView({ block: "start" }); }, 50); }
        });
        function ban4() { return !!((t4 && t4.ban()) || (t3 && t3.ban())); }
        function ban1() { return !!((t1 && t1.ban()) || dvDoi || doi1 || (vd && vd.ban())); }
        // 16/12 tối: mọi ô của «Thông tin chung» (tên, ngày, chủ đầu tư, ghi chú…) đều tính là «chưa lưu» — chỉ khi thay đổi đi liền sau thao tác thật của người dùng
        var doi1 = false, lucNguoi = 0, nguoi = function () { lucNguoi = Date.now(); };
        $(document).off(".q3nguoi").on("mousedown.q3nguoi touchstart.q3nguoi keydown.q3nguoi", ".k-animation-container, .k-popup", nguoi);
        $root.find("#qaPanelGeneral").on("mousedown touchstart keydown", nguoi)
            .on("input change", function () { if (Date.now() - lucNguoi < 1500 && !doi1) { doi1 = true; capNhatNut(); } });
        function capNhatNut() {
            $nav.find("[data-t]").each(function () {
                var t = +this.getAttribute("data-t"); this.setAttribute("aria-selected", t === tab ? "true" : "false");
                this.disabled = t > 1 && !daLuu; this.title = this.disabled ? "Lưu thông tin chung trước để mở bước này" : "";
                $(this).toggleClass("q3-ban", t === 1 ? ban1() : t === 4 ? ban4() : !!(t2 && t2.ban()));
            });
            $foot.find(".q3-t1").toggle(tab === 1); $foot.find(".q3-tk").toggle(tab > 1);
            var d = t4 && t4.duyet(), tt = d ? d.TrangThai : "NHAP", them = "", sua_ = ctx.coKh;
            if (tab < cuoi) { $nhap.html("<i class='far fa-save'></i> Lưu").prop("hidden", false); $tiep.html("Lưu và tiếp tục <i class='fas fa-arrow-right'></i>").attr("data-l", "").prop("hidden", false); }
            else {
                $nhap.html("<i class='far fa-save'></i> Lưu nháp").prop("hidden", !sua_ || ctx.khoaKh());
                var chinh = null;
                if (tt === "CHODUYET") {   // 16/12 đặc tả 13–14: Kế toán kiểm tra → người có thẩm quyền phê duyệt; mỗi trạng thái một nút chính
                    var daKt = !!d.KeToanKiem;
                    if (!daKt && d.KtDuoc) chinh = ["KTKIEM", "far fa-clipboard-check", "Kế toán đã kiểm tra"]; else if (daKt && d.DuyetDuoc) chinh = ["DUYET", "fas fa-check", "Phê duyệt"];
                    if (d.DuyetDuoc || (!daKt && d.KtDuoc)) them += "<button type='button' class='btn btn-light' data-dl='TRALAI'><i class='far fa-undo'></i> Yêu cầu điều chỉnh</button>";
                }
                else if (tt === "DADUYET") { if (sua_) chinh = ["DIEUCHINH", "far fa-pen", "Lập kế hoạch điều chỉnh"]; }
                else if (sua_) chinh = ["TRINH", "far fa-paper-plane", "Trình duyệt"];
                $tiep.prop("hidden", !chinh).attr("data-l", chinh ? chinh[0] : ""); if (chinh) $tiep.html("<i class='" + chinh[1] + "'></i> " + chinh[2]);
            }
            $them.html(them).toggle(tab === cuoi && !!them);
            $nhap.toggle(tab > 1 && !$nhap.prop("hidden")); $tiep.toggle(tab > 1 && !$tiep.prop("hidden"));
        }
        function veKhDau() {   // đầu tab 04: giá trị, khối lượng hạng mục, thời gian, chuyển giữa dự toán ↔ công việc
            var kCt = $root.find("#NguoiChuTriId").data("kendoDropDownList"), chuTri = kCt && kCt.value() ? $.trim(kCt.text()) : "", dk4 = t4 && t4.duyet(), hm = t2 && t2.hangMuc ? t2.hangMuc() : [], bd = gtri("ThoiGianBatDau"), kt = gtri("ThoiGianKetThuc"), n = soNgay(bd, kt);
            $p4.find(".q4-kh-dau").html(xemCv ? (ctx.coKh || ctx.xemHD ? "<button type='button' class='btn btn-light q3-nut' data-xem='nl'><i class='far fa-arrow-left'></i> Kế hoạch chi phí</button>" : "") :
                "<div class='q4-mota'>Nhập liệu tại nguồn, tự động tổng hợp chi phí.</div><div class='q4-kh-tt'>" + (chuTri ? "<span>Chủ trì <b>" + E(chuTri) + "</b></span>" : "") + (ctx.xemHD && soDau.gt ? "<span>Giá trị HĐ <b>" + fs(soDau.gt, 0) + "</b></span>" : "") + hm.slice(0, 4).map(function (h) { return "<span title='" + E(h.NoiDung) + "'>" + E(/^Chưa/.test(h.PhanLoai) ? h.NoiDung : h.PhanLoai || h.NoiDung) + " <b>" + fs(h.SoLuong) + " " + E(h.DVT || "") + "</b></span>"; }).join("") + (hm.length > 4 ? "<span>+" + (hm.length - 4) + " hạng mục</span>" : "") +
                (dk4 && dk4.TrangThai !== "CHUACO" ? "<span class='q3-chip " + SBDuAn4Tab.TTD[dk4.TrangThai][1] + "'>" + SBDuAn4Tab.TTD[dk4.TrangThai][0] + "</span>" : "") + "</div>");   // 17/12 đặc tả 5: thời gian + «Cập nhật kế hoạch» ở khối bên phải bảng tổng hợp (sb-duan-4tab.js)
            $p4.find(".q4-nl-khung").prop("hidden", xemCv); $p4.find(".q4-cv-khung").prop("hidden", !xemCv);
        }
        function nap3() { t3 = t3 || Tab3(ctx, $p4.find(".q4-cv-khung")); return t3.nap().done(function () { t3.dongBoDv(); }); }
        $p4.on("click", "[data-xem]", function () { xemCv = this.getAttribute("data-xem") === "cv"; veKhDau(); if (xemCv) nap3(); else t4.ve(); capNhatNut(); })
            .on("click", "[data-kh-cn]", function () { xemCv = false; veKhDau(); t4.capNhatTuGia(t2 && t2.hangMuc ? t2.hangMuc() : null); });
        function nap2() { if (!ctx.xemHD) return; var moi = !t2; t2 = t2 || Tab2(ctx, $p2, $p3); t2.nap(); if (!moi) t2.veLai(); }
        function chuyen(t) {
            if ((t === 2 || t === 3) && !ctx.xemHD) t = 4; if (t > 1 && !daLuu) return;
            tab = t;
            $root.find("#qaPanelGeneral").toggleClass("qa21-mo", t === 1).prop("hidden", t !== 1);
            $p2.prop("hidden", t !== 2); $p3.prop("hidden", t !== 3); $p4.prop("hidden", t !== 4);
            if (t === 2 || t === 3) nap2();
            if (t === 4) { nap2(); t4 = t4 || w.SBDuAn4Tab.nguonLuc(ctx, $p4.find(".q4-nl-khung")); veKhDau(); t4.nap().done(function () { veKhDau(); capNhatNut(); }); if (xemCv) nap3(); }
            if (t === 1 && t1 && t2 && t2.tamUng) t1.tamUng(t2.tamUng());
            capNhatNut(); veDau(); if (tl) setTimeout(tl.ve, 0);
            var $c = $root.closest(".k-window-content"); if ($c.length) $c.scrollTop(0); $body.scrollTop(0);
        }
        $nav.on("click", "[data-t]", function () { chuyen(+this.getAttribute("data-t")); });
        function lenhDuyet(l) {
            if (l === "TRINH") return luuTab(4, true).then(function () {
                if (!t4.tong() && !t4.coDong()) { var d = t4.duyet(); if (!d || !(d.Tong > 0)) { bao("Nhập dự toán trước khi trình duyệt.", true); return $.Deferred().reject().promise(); } }
                return hoiCo("Trình duyệt kế hoạch?", "Tổng dự toán " + fs(t4.tong() || (t4.duyet() || {}).Tong, 0) + " đ. Kế hoạch sẽ khoá đến khi có kết quả duyệt; Kế toán nhận thông báo để kiểm tra, rồi đến người phê duyệt.", "Trình duyệt").then(function () { return t4.lenh("TRINH").done(function () { bao("Đã trình duyệt."); }); });
            });
            if (l === "DUYET") return hoiCo("Phê duyệt kế hoạch?", "Tổng dự toán " + fs((t4.duyet() || {}).Tong, 0) + " đ. Bản duyệt được lưu thành phiên bản, không sửa được.", "Phê duyệt").then(function () { return t4.lenh("DUYET").done(function () { bao("Đã phê duyệt."); t4.nap(true); if (t3) t3.nap(true); }); });
            if (l === "KTKIEM") return hoiCo("Kế toán đã kiểm tra?", "Xác nhận đơn giá, nguồn chi phí và cơ chế phân bổ của kế hoạch " + fs((t4.duyet() || {}).Tong, 0) + " đ. Sau bước này người có thẩm quyền mới phê duyệt.", "Đã kiểm tra").then(function () { return t4.lenh("KTKIEM").done(function () { bao("Đã ghi nhận Kế toán kiểm tra."); }); });
            if (l === "TRALAI") return hoiLyDo("Yêu cầu điều chỉnh", "Ghi rõ nội dung cần sửa, người lập kế hoạch sẽ nhận thông báo.", "Vd: Giảm đơn giá nhân công số hóa").then(function (v) { var d1 = t4.duyet() || {}; return d1.DuyetDuoc ? t4.lenh("TRALAI", v) : t4.lenh("KTKIEM", v, false); });
            if (l === "DIEUCHINH") return hoiLyDo("Lập kế hoạch điều chỉnh", "Bản đã duyệt vẫn có hiệu lực tới khi bản điều chỉnh được duyệt. Chi phí thực tế không thay đổi.", "Vd: Phụ lục 01 tăng khối lượng số hóa").then(function (v) { return t4.lenh("DIEUCHINH", v); });
        }
        $foot.on("click", "[data-q3='quay']", function () { chuyen(tab === 4 && !ctx.xemHD ? 1 : tab - 1); })
             .on("click", "[data-q3='nhap']", function () { var $b = $(this).prop("disabled", true); luuTab(tab).always(function () { $b.prop("disabled", false); }); })
             .on("click", "[data-dl]", function () { var $b = $(this).prop("disabled", true); lenhDuyet(this.getAttribute("data-dl")).always(function () { $b.prop("disabled", false); }); })
             .on("click", "[data-q3='tiep']", function () {
                 var $b = $(this).prop("disabled", true), l = this.getAttribute("data-l");
                 (l ? lenhDuyet(l) : luuTab(tab).done(function () { chuyen(tab + 1); })).always(function () { $b.prop("disabled", false); });
             });
        function conBan() { return [ban1() ? "Thông tin chung" : "", t2 && t2.ban() ? "Giá trị hợp đồng / Tiến độ thanh toán" : "", ban4() ? "Kế hoạch thực hiện" : ""].filter(Boolean); }
        function hoiDong() { return hoiCo("Bỏ thay đổi chưa lưu?", "Chưa lưu: " + conBan().join(", ") + ".", "Bỏ và đóng"); }
        $foot.find("button[onclick*='closePopUp']").attr("onclick", null).off("click.q3").on("click.q3", function () {
            var dong = function () { if (typeof w.closePopUp === "function") closePopUp(); };
            if (conBan().length) return hoiDong().done(dong);
            dong();
        });
        // 16/12 dấu ✕ / phím Esc của cửa sổ cũng hỏi như nút «Hủy» (trước đây đóng luôn, mất phần đang nhập)
        // bắt ở pha capture: sự kiện «close» của cửa sổ dùng chung xoá luôn nội dung nên không chặn ở đó được
        var khung = $foot.closest(".k-window")[0] || document;
        function chanDong(e) {
            if (!document.documentElement.contains($foot[0])) { khung.removeEventListener("click", chanDong, true); document.removeEventListener("keydown", chanDong, true); return; }   // cửa sổ đã nạp nội dung khác
            var $kw = $foot.closest(".k-window");
            if (e.type === "click") { var x = e.target.closest && e.target.closest(".k-window-action"); if (!x || !$(x).find(".k-i-close").addBack(".k-i-close").length || $(x).closest(".k-window")[0] !== $kw[0]) return; }
            else if (e.key !== "Escape" || e.target.closest(".k-window") !== $kw[0] || /^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName) || $(".q3-nen:visible, .q3-hop:visible, .k-animation-container:visible").length) return;
            if (!conBan().length) return;
            e.preventDefault(); e.stopImmediatePropagation();
            hoiDong().done(function () { if (typeof w.closePopUp === "function") closePopUp(); });
        }
        // 16/12 tối: Esc khi con trỏ đang ở trong ô nhập. Ô tự xử lý trước (đóng danh sách, trả giá trị cũ…); không ô nào nhận thì hỏi như nút «Hủy»
        // (Kendo đóng thẳng cửa sổ; riêng ô chọn nhiều còn xoá sạch mục đã chọn khi Esc lúc danh sách đã đóng)
        var dsMo = false, noiDung = $foot.closest("form")[0] || $root[0];   // gắn TRONG nội dung: Kendo nghe Esc ngay trên .k-window-content, gắn trước nên chạy trước
        function escTruoc(e) {
            if (e.key !== "Escape") return;
            dsMo = $(".k-animation-container:visible").length > 0;
            if (!dsMo && e.target.closest(".k-multiselect")) escSau(e, true);
        }
        function escSau(e, chon) {
            if (e.key !== "Escape") return;
            if (!document.documentElement.contains($foot[0])) { noiDung.removeEventListener("keydown", escTruoc, true); noiDung.removeEventListener("keydown", escSau); return; }
            if (dsMo) { e.stopPropagation(); return; }
            if (conBan().length) { e.preventDefault(); e.stopPropagation(); hoiDong().done(function () { if (typeof w.closePopUp === "function") closePopUp(); }); }
            else if (chon === true) { e.preventDefault(); e.stopPropagation(); if (typeof w.closePopUp === "function") closePopUp(); }
        }
        if (noiDung) { noiDung.addEventListener("keydown", escTruoc, true); noiDung.addEventListener("keydown", escSau); }
        khung.addEventListener("click", chanDong, true); document.addEventListener("keydown", chanDong, true);
        var cho = null;   // lời hứa chờ «Thông tin chung» lưu xong (khi lưu từ tab khác lúc dự án chưa có, hoặc vừa tự tích hạng mục)
        function luuTab1() {
            if (cho) return cho.promise();
            if ((typeof w.qaValidateRequired === "function" && !w.qaValidateRequired()) || (w.qaThemKiem && !w.qaThemKiem())) {
                chuyen(1); return $.Deferred().reject().promise();
            }
            cho = $.Deferred(); var p = cho.promise();
            w.qaNhapLuu = true;   // lưu tab 1 nhưng không chuyển tab / không đóng
            try { w.LuuThongTin(false); } catch (e) { cho.reject(); cho = null; }
            setTimeout(function () { w.qaNhapLuu = false; }, 4000);
            return p;
        }
        function luuTab(t, im) {
            var go = function () {
                if (t < 4) { if (!t2) return $.Deferred().resolve().promise(); return t2.luu().done(function () { if (dvDoi && w.qaThemLuu && ctx.coKh) { w.qaThemLuu(ctx.id()); dvDoi = false; capNhatNut(); } }); }
                if (ctx.khoaKh()) return $.Deferred().resolve().promise();
                var lam = t3 && t3.ban() ? t3.luu() : $.Deferred().resolve().promise();   // công việc trước (dòng dự toán gắn vào công việc), dự toán sau
                return lam.then(function (r) { if (t4.ban()) return t4.luu(); if (r) { veKhDau(); return t4.nap(true); } if (!im) bao("Không có thay đổi cần lưu."); });
            };
            if (daLuu && ctx.id()) return go();
            return luuTab1().then(go);
        }
        capNhatNut();
        if (w.sbQ3MoNl) { w.sbQ3MoNl = false; if (daLuu && o.duAnId) setTimeout(function () { chuyen(4); }, 0); }   // 16/12 link chuông điều chỉnh kế hoạch
        if (w.sbQ3MoKh) { if (daLuu && o.duAnId) setTimeout(function () { xemCv = true; chuyen(4); }, 0); else w.sbQ3MoKh = false; }   // 15/12 link chuông người phụ trách
        var th1 = ThoiHan1(ctx, $root);   // 14/12 hạn chót tự tính trong «Hợp đồng và mốc thời gian»
        if (w.SBDuAn4Tab) t1 = SBDuAn4Tab.tab1(ctx, $root);
        ctx.daLuu = function () { return daLuu; };
        var vd = w.SBDuAnVongDoi ? SBDuAnVongDoi.gan(ctx, $root) : null;   // 16/12 vòng đời dự án (thời gian thực hiện & trạng thái)
        $root.on("change", "#qaDichVu input", function () { if (t2) setTimeout(function () { if (tab !== 1) t2.veLai(); }, 0); });
        if (daLuu && ctx.xemHD) setTimeout(function () { nap2(); }, 250);   // số liệu đầu popup + sẵn sàng tab 02 / 03
        if (daLuu && ctx.id() && w.SBDuAn4Tab) setTimeout(function () { if (!t4) { t4 = SBDuAn4Tab.nguonLuc(ctx, $p4.find(".q4-nl-khung")); t4.napDuyet(); } }, 400);
        var api = {
            chuyen: chuyen,
            // gọi sau khi «Thông tin chung» lưu thành công: tiepTuc → mở tab kế tiếp tại chỗ
            daLuu: function (id, tiepTuc) {
                daLuu = true; if (id) o.duAnId = id; dvDoi = false; doi1 = false; capNhatNut(); veDau();
                if (th1) th1.luu(o.duAnId);   // 14/12 thời gian thực hiện hợp đồng (tab 01)
                if (vd) vd.luu(o.duAnId); if (t1) t1.luu(o.duAnId);      // 16/12 thông tin bổ sung
                if (cho) { var c = cho; cho = null; c.resolve(id); return; }   // đang lưu từ tab khác → giữ tab, lưu tiếp tab đó
                if (tiepTuc) chuyen(ctx.xemHD ? 2 : 4);
            },
            kiem: function () { return (!vd || vd.kiem()) && (!t1 || t1.kiem()); },
            loiLuu: function () { if (cho) { var c = cho; cho = null; chuyen(1); c.reject(); } },
            ban: function () { return !!((t2 && t2.ban()) || ban4() || ban1()); }
        };
        $root.data("q3", api);
        if (o.tab && daLuu) chuyen(o.tab);
        return api;
    }

    /* 12/12 khuya — chủ dự án «toàn bộ dữ liệu và hiển thị đồng bộ với Kế hoạch chi phí» (nguồn chung = Kế hoạch thực hiện):
       gắn ĐÚNG bảng cây «Kế hoạch thực hiện» (cùng dữ liệu sp_DUAN_KeHoachThucHien, cùng chức năng) vào nơi khác — popup Kế hoạch chi phí.
       Có thanh Lưu riêng; lưu xong phát sự kiện sb:khthDaLuu [duAnId]. Không tự đồng bộ «Dịch vụ / Hạng mục chính» (chỉ làm ở popup dự án). */
    function keHoach(el, o) {
        o = o || {}; var $host = $(el); if (!$host.length || !o.duAnId) return null;
        // 14/12 khuya (chủ dự án «Dời xuống thanh công cụ»): bỏ dòng đầu lớn — nút «Lưu» nằm trên thanh công cụ của sheet (cạnh ↶ ↷), Ctrl+S lưu ở mọi chỗ trong khung
        $host.html("<div class='q3-nhung-than'></div>");
        var t = null, dangLuu = false;
        var nut = function () { return $host.find("[data-k='luu-rieng']"); };
        var ctx = { id: function () { return o.duAnId; }, ten: function () { return o.ten || ""; }, ma: function () { return o.ma || ""; },
            xemHD: !!o.xemHD, coKh: o.coKh !== false, da: function () { return {}; }, dichVu: function () { return []; },
            ban: function () { nut().prop("disabled", dangLuu || !(t && t.ban())); },
            luuRieng: function () {
                if (dangLuu || !(t && t.ban())) return;
                dangLuu = true; nut().prop("disabled", true).find("i").attr("class", "far fa-spinner fa-spin");
                t.luu().done(function () { $(document).trigger("sb:khthDaLuu", [o.duAnId]); })
                    .always(function () { dangLuu = false; nut().find("i").attr("class", "far fa-save"); ctx.ban(); });
            } };
        t = Tab3(ctx, $host.find(".q3-nhung-than"));
        t.nap();
        $host.on("keydown", function (e) { if ((e.ctrlKey || e.metaKey) && !e.shiftKey && !e.altKey && String(e.key).toLowerCase() === "s") { e.preventDefault(); e.stopPropagation(); ctx.luuRieng(); } });
        return t;
    }
    w.SBDuAn3Tab = { khoi: khoi, moHop: moHop, keHoach: keHoach,
        // tiện ích chung cho sb-duan-4tab.js
        _: { vaHtml: vaHtml, E: E, goi: goi, bao: bao, uid: uid, so: so, fs: fs, iso: iso, dn: dn, ddmm: ddmm, soNgay: soNgay, docExcel: docExcel, taiExcel: taiExcel, luoiExcel: luoiExcel, phimExcel: phimExcel, tuTinhKhiGo: tuTinhKhiGo, moHop: moHop, hoiCo: hoiCo, hoiLyDo: hoiLyDo, xemTruoc: xemTruoc, banhVe: banhVe } };
    /* 17/12 ô số trong popup Cập nhật dự án (mọi tab): bấm vào là chọn cả số để gõ đè — tránh gõ nối thành số lớn rồi bị chặn về tối đa */
    $(document).off("focusin.sbQaSo mouseup.sbQaSo").on("focusin.sbQaSo", ".qlda-add input.q3-so", function () {
        var e = this; if (e.disabled || e.readOnly) return; e._sbChon = 1; setTimeout(function () { try { e.select(); } catch (x) { } }, 0);
    }).on("mouseup.sbQaSo", ".qlda-add input.q3-so", function (ev) { if (this._sbChon) { this._sbChon = 0; ev.preventDefault(); } });
})(jQuery, window);
