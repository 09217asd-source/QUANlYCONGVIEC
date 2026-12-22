/* sb-cot-nhansu.js (08/12/2026) — CỘT GIỮA «NHÂN SỰ» dùng chung cho module «Chấm công – Sản lượng».
 *
 * Bổ sung một cột giữa «Nhân sự» vào bố cục HAI CỘT do sb-haicot dựng (Dự án | Nhân sự | Dữ liệu chi tiết),
 * để chọn người theo dự án rồi xem nhanh dữ liệu của người đó ở cột phải. KHÔNG ĐỤC PHÁ: chỉ CHÈN thêm
 * node, không xoá/đổi widget sẵn có. Opt-in: chỉ xử lý [data-haicot-nhansu]. Thiếu cấu trúc → bỏ qua.
 *
 * Nguồn nhân sự + cách chọn tự nhận theo màn:
 *   - Màn có dropdown #NhanSuIdFilter (Bảng công): lấy danh sách từ dropdown đó; bấm = đặt dropdown + lọc.
 *   - Màn còn lại (Chấm công sản lượng, Bảng tiền công, Dữ liệu chấm công): lấy người từ chính dữ liệu lưới
 *     phải (NhanSuId/MaNhanSu/HoTen); bấm = cuộn tới + (lưới không gom nhóm thì ẩn/hiện) chỉ người đó, «Tất cả» bỏ lọc.
 */
(function (w, d) {
    "use strict";
    if (w.SBCotNhanSu) return;

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); }
    function kd(s) { try { return String(s == null ? "" : s).normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); } catch (e) { return String(s || "").toLowerCase(); } }
    function isoNgay(v) { if (!v) return null; var dd = (v instanceof Date) ? v : new Date(v); if (isNaN(dd)) return null; return dd.getFullYear() + "-" + ("0" + (dd.getMonth() + 1)).slice(-2) + "-" + ("0" + dd.getDate()).slice(-2); }
    // Khoảng ngày của KỲ đang xem (để hỏi máy chủ ai có dữ liệu): B5 có Từ/Đến · B3/B4 có Tháng · B2 có Ngày · không thì tháng hiện tại.
    function layKhoang() {
        var $ = w.jQuery; if (!$) return null;
        function gt(sel) { var e = $(sel); if (!e.length) return null; var k = e.data("kendoDatePicker") || e.data("kendoDateTimePicker"); var v = k ? k.value() : e.val(); return v ? isoNgay(v) : null; }
        function thang(sel) { var e = $(sel); if (!e.length) return null; var k = e.data("kendoDatePicker"); var v = k ? k.value() : (e.val() ? new Date(e.val()) : null); if (!v || isNaN(v)) return null; return { Tu: isoNgay(new Date(v.getFullYear(), v.getMonth(), 1)), Den: isoNgay(new Date(v.getFullYear(), v.getMonth() + 1, 0)) }; }
        // 09/12/2026: thanh «Kỳ» tự khai ô Từ/Đến (data-sb-kyloc data-tu data-den) → ưu tiên khoảng đó (màn Chấm công sản lượng)
        var kb = d.querySelector("[data-sb-kyloc][data-tu][data-den]");
        if (kb) { var tu0 = gt(kb.getAttribute("data-tu")), den0 = gt(kb.getAttribute("data-den")); if (tu0 && den0) return tu0 <= den0 ? { Tu: tu0, Den: den0 } : { Tu: den0, Den: tu0 }; }
        var tu = gt("#tuNgayFilter"), den = gt("#denNgayFilter"); if (tu && den) return { Tu: tu, Den: den };
        var th = thang("#ThangFilter"); if (th) return th;
        var nd = gt("#NgayChamCongFilterNew"); if (nd) return { Tu: nd, Den: nd };
        var n = new Date(); return { Tu: isoNgay(new Date(n.getFullYear(), n.getMonth(), 1)), Den: isoNgay(new Date(n.getFullYear(), n.getMonth() + 1, 0)) };
    }

    function css() {
        if (d.getElementById("shcm-css")) return;
        var s = d.createElement("style");
        s.id = "shcm-css";
        s.textContent = [
            ".shc-m{flex:0 0 auto;width:238px;min-width:168px;max-width:40%;display:flex;flex-direction:column;min-height:0;border-left:1px solid var(--border-color,#e6e6e6)}",
            ".shc-m .shcm-hd{flex:0 0 auto;display:flex;align-items:center;gap:7px;font-size:12px;font-weight:700;letter-spacing:.2px;text-transform:uppercase;color:var(--font-color,#333);opacity:.72;padding:7px 11px 6px;border-bottom:1px solid var(--border-color,#e6e6e6)}",
            ".shc-m .shcm-hd .shcm-dem{margin-left:auto;font-weight:700;color:var(--primary-color,#1769aa);opacity:.9}",
            ".shc-m .shcm-tim{flex:0 0 auto;margin:7px 8px 4px}",
            ".shc-m .shcm-tim input{width:100%;height:34px;padding:0 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;font:inherit;background:var(--color-white,#fff)}",
            ".shc-m .shcm-ds{flex:1 1 auto;min-height:0;overflow:auto;padding:0 8px 8px}",
            ".shc-m .shcm-the{display:flex;align-items:center;gap:8px;padding:7px 9px;margin:4px 0;border:1px solid var(--border-color,#e6e6e6);border-radius:8px;background:var(--color-white,#fff);cursor:pointer;min-height:44px}",
            ".shc-m .shcm-the:hover{border-color:var(--primary-color,#1769aa)}",
            ".shc-m .shcm-the.on{border-color:var(--primary-color,#1769aa);box-shadow:inset 0 0 0 1px var(--primary-color,#1769aa);background:var(--bg-primary-light,rgba(23,105,170,.06))}",
            ".shc-m .shcm-the .shcm-ten{flex:1 1 auto;min-width:0;font-weight:600;font-size:13px;color:var(--text-title-color,#1e293b);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".shc-m .shcm-the .shcm-ma{display:block;font-weight:500;font-size:11px;color:var(--font-color,#64748b);opacity:.85}",
            ".shc-m .shcm-dem-canh{font-weight:600;color:#b45309;opacity:1}",
            ".shc-m .shcm-the.trong{background:var(--warning-bg,#fff8ec);border-color:#f3d7a3}",
            ".shc-m .shcm-the.trong .shcm-ten{color:var(--text-title-color,#1e293b)}",
            ".shc-m .shcm-canh{display:inline-flex;align-items:center;gap:4px;margin-top:3px;padding:1px 7px;border-radius:999px;background:var(--warning-bg, #fdebc8);color:#b45309;font-weight:600;font-size:10.5px;line-height:1.5;white-space:nowrap}",
            ".shc-m .shcm-canh i{font-size:9px}",
            ".shc-m .shcm-rong{padding:16px 10px;text-align:center;color:var(--font-color,#64748b);opacity:.75;font-size:13px}",
            ".shc-m .shcm-tatca{display:block;width:100%;margin:4px 0 2px;padding:7px 9px;border:1px dashed var(--border-color,#cbd5e1);border-radius:8px;background:transparent;color:var(--primary-color,#1769aa);cursor:pointer;font:inherit;font-size:12px}",
            ".shc-m .shcm-tatca.on{border-style:solid;background:var(--bg-primary-light,rgba(23,105,170,.06))}",
            "tr.shcm-flash>td{background:var(--bg-primary-light,rgba(23,105,170,.16)) !important;transition:background .5s}",
            "@media (max-width:767.98px){.shc-m{width:auto !important;max-width:none !important;border-left:0;border-top:1px solid var(--border-color,#e6e6e6)}.shc-m .shcm-ds{max-height:40vh}}"
        ].join("");
        d.head.appendChild(s);
    }

    function ddlDuAn() {
        var $ = w.jQuery; if (!$) return null;
        var sel = d.getElementById("DuAnIdFilterNew") ? "#DuAnIdFilterNew" : "#DuAnIdFilter";
        return $(sel).data("kendoDropDownList") || $(sel).data("kendoComboBox") || null;
    }
    function duAnId() { if (typeof w.sbclDuAnId === "function") return w.sbclDuAnId();   // 09/12: màn Chấm công sản lượng — chỉ dự án người dùng đã chọn
        try { var k = ddlDuAn(); return k ? (k.value() || "") : ""; } catch (e) { return ""; } }

    function build(section) {
        if (section.__shcm) return false;
        var $ = w.jQuery; if (!$) return false;
        var shc = section.querySelector(".shc"); if (!shc) return false;          // chờ sb-haicot dựng xong
        var R = shc.querySelector(".shc-r"), gt = shc.querySelector(".shc-gt"); if (!R || !gt) return false;
        var gridEl = R.querySelector(".k-grid"); if (!gridEl) return false;
        section.__shcm = true; css();

        var M = d.createElement("div"); M.className = "shc-m";
        M.innerHTML = "<div class='shcm-hd'><i class='fas fa-users'></i>Nhân sự<span class='shcm-dem'></span></div>" +
            "<div class='shcm-tim'><input type='search' placeholder='Tìm nhân sự…' aria-label='Tìm nhân sự'></div>" +
            "<div class='shcm-ds'><div class='shcm-rong'>Chọn dự án để xem nhân sự.</div></div>";
        shc.insertBefore(M, gt);

        var oTim = M.querySelector(".shcm-tim input"), oDs = M.querySelector(".shcm-ds"), oDem = M.querySelector(".shcm-dem");
        var ds = [], chonId = null, tim = "", rosterDa = null, dangTai = false, coSet = {}, coDayDu = false, thuLaiDa = "";
        var coSetSV = {}, coDayDuSV = false, svKhoa = "";   // nguồn MÁY CHỦ: ai có dữ liệu trong kỳ (không phụ thuộc phân trang lưới)
        var ddlNS = d.getElementById("NhanSuIdFilter");
        var modeA = !!ddlNS;   // Bảng công: đã có dropdown Nhân sự (lọc theo máy chủ)
        function grid() { try { return $(gridEl).data("kendoGrid"); } catch (e) { return null; } }
        function lo(s) { return String(s == null ? "" : s).trim().toLowerCase(); }
        function tb(m, loi) { try { if (w.toastr) toastr[loi ? "warning" : "info"](m); else if (loi && w.showErrorNotify) showErrorNotify(m); else if (w.showSuccessNotify) showSuccessNotify(m); } catch (e) { } }
        function timNguoi(id, ma) { return ds.filter(function (x) { return (id && lo(x.Id) === lo(id)) || (ma && lo(x.Ma) === lo(ma)); })[0] || null; }
        var tsDat = false;   // đã tự đặt ô #TextSearch (B5) để nhảy tới người → «Tất cả» mới xoá
        var psGoc = null;    // pageSize gốc của lưới — kéo phủ hết dòng để nhảy tới người ở trang khác, trả lại khi «Tất cả»
        var locDat = false;  // đã đặt lọc 1 người ở máy chủ (window.SBCotNhanSuLoc → gridDataFilter B2/B4)
        try { w.SBCotNhanSuLoc = null; } catch (e) { }   // dọn lọc cũ khi mở trang
        function datLoc(id) { try { w.SBCotNhanSuLoc = id || null; locDat = !!id; } catch (e) { } }

        // 08/12: DANH SÁCH NGƯỜI LẤY TỪ ROSTER DỰ ÁN (độc lập lưới) — /ChamCongNhanVien/LaoDongApi/ds {DuAnId}
        //        → ai KHÔNG có dữ liệu trong lưới kỳ này thì gắn cảnh báo + đẩy xuống cuối (yêu cầu chủ dự án 08/12).
        function taiRoster() {
            var da = duAnId();
            if (!da) { ds = []; rosterDa = null; ve(); return; }
            if (da === rosterDa && ds.length) { capCoData(); ve(); return; }
            dangTai = true; oDs.innerHTML = "<div class='shcm-rong'><i class='fas fa-spinner fa-spin mr-1'></i>Đang tải nhân sự…</div>";
            fetch("/ChamCongNhanVien/LaoDongApi/ds", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ DuAnId: da }), credentials: "same-origin" })
                .then(function (r) { return r.json(); })
                .then(function (r) {
                    if (duAnId() !== da) return;                       // dự án đã đổi trong lúc chờ
                    dangTai = false; rosterDa = da;
                    var raw = (r && r.IsSuccess && r.Data && r.Data.Ds) || [];
                    var seen = {}; ds = [];
                    raw.forEach(function (x) {
                        var id = x.NhanSuId; if (!id) return;          // chỉ người đã là nhân sự (có NhanSuId)
                        var k = lo(id); if (seen[k]) return; seen[k] = 1;
                        ds.push({ Id: id, Ma: x.MaNV || "", Ten: x.HoTen || x.MaNV || "—", VaiTro: x.VaiTro || x.ToTen || "", Nghi: x.TrangThai === "DANGHI" });
                    });
                    capCoData(); taiCoDataMayChu(); ve();
                }, function () { if (duAnId() === da) { dangTai = false; ds = []; oDs.innerHTML = "<div class='shcm-rong'>Không tải được danh sách nhân sự.</div>"; } });
        }
        function lay() { taiRoster(); }   // giữ tên cũ cho các chỗ gọi

        // 08/12: NGUỒN MÁY CHỦ «ai có dữ liệu trong kỳ» — /ChamCongNhanVien/SanLuongNhanhApi/ds {DuAnId,TuNgay,DenNgay} trả d.O (mọi dòng
        //        chấm công của dự án theo khoảng ngày) → NhanSuId có dòng = có dữ liệu. ĐỘC LẬP phân trang lưới → cảnh báo đúng cả dự án lớn.
        function taiCoDataMayChu() {
            var da = duAnId(); if (!da) { coDayDuSV = false; coSetSV = {}; return; }
            var kh = layKhoang(); if (!kh || !kh.Tu || !kh.Den) return;
            var khoa = da + "|" + kh.Tu + "|" + kh.Den; if (khoa === svKhoa && coDayDuSV) { return; }
            fetch("/ChamCongNhanVien/SanLuongNhanhApi/ds", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ DuAnId: da, TuNgay: kh.Tu, DenNgay: kh.Den }), credentials: "same-origin" })
                .then(function (r) { return r.json(); })
                .then(function (r) {
                    if (duAnId() !== da) return;
                    var dt = (r && r.IsSuccess && r.Data) || null; if (!dt) { return; }
                    var s = {}; (dt.O || []).forEach(function (o) {
                        if (!o || !o.NhanSuId) return;
                        if (o.DongId || o.SoDong || o.ThanhTien || o.TGian || o.KLuong || o.OT_TGian || o.OT_KLuong) s[lo(o.NhanSuId)] = 1;
                    });
                    coSetSV = s; coDayDuSV = true; svKhoa = khoa; ve();
                }, function () { /* lỗi/không quyền → giữ nguồn lưới làm dự phòng */ });
        }

        // Tập người CÓ dữ liệu trong lưới — chỉ tính khi đang xem TẤT CẢ (chonId==null) để không bị lọc 1 người làm sai.
        // coDayDu = chỉ TIN CẬY khi lưới đang hiện ĐỦ mọi người trên MỘT trang (không phân trang máy chủ còn trang khác)
        //           và KHÔNG phải màn lọc-sẵn-1-người (modeA = Bảng công). Không đáng tin → KHÔNG cảnh báo (tránh báo nhầm).
        function capCoData() {
            if (chonId != null) return;                                 // đang lọc 1 người: giữ nguyên tập đã tính
            try {
                var g = grid(); coSet = {}; coDayDu = false;
                if (!g) return;
                var da = g.dataSource.data() || [];
                for (var i = 0; i < da.length; i++) {
                    var it = da[i];
                    [it.NhanSuId, it.MaNhanSu, it.MaNV, it.HoTen].forEach(function (v) { if (v != null && v !== "") coSet[lo(v)] = 1; });
                }
                var total = da.length; try { if (g.dataSource.total) total = g.dataSource.total(); } catch (e) { }
                coDayDu = !modeA && total <= da.length;                  // 1 trang đủ (kể cả total=0 = chắc chắn chưa ai có dữ liệu)
            } catch (e) { coDayDu = false; }
        }
        function coData(x) {
            if (coDayDuSV) return !!coSetSV[lo(x.Id)];                   // ưu tiên nguồn máy chủ (đúng cả dự án nhiều trang)
            return !!(coSet[lo(x.Id)] || (x.Ma && coSet[lo(x.Ma)]) || (x.Ten && coSet[lo(x.Ten)]));
        }

        function ve() {
            var da = duAnId();
            if (dangTai) return;
            // 10/12/2026: màn nhúng (Bảng tiền công / Bảng công trong Chấm công sản lượng) — ô Dự án được Kendo tự chọn / đặt sau khi cột đã nạp
            //   mà KHÔNG phát «change» → roster kẹt rỗng «Chưa có nhân sự». Dự án hiện tại khác dự án đã nạp → tự nạp lại (mỗi dự án một lần, không lặp khi lỗi).
            if (da && lo(da) !== lo(rosterDa) && lo(da) !== thuLaiDa) { thuLaiDa = lo(da); taiRoster(); return; }
            oDem.textContent = ds.length ? ds.length : "";
            if (!ds.length) { oDs.innerHTML = "<div class='shcm-rong'>" + (da ? "Chưa có nhân sự cho dự án này." : "Chọn dự án để xem nhân sự.") + "</div>"; return; }
            // lọc tìm; CHỈ cảnh báo + sắp xuống cuối khi ĐÁNG TIN: nguồn máy chủ (coDayDuSV, mọi trang) hoặc lưới đủ 1 trang (coDayDu).
            var bao = coDayDuSV || coDayDu;
            var list = ds.filter(function (x) { if (!tim) return true; return kd(x.Ten + " " + x.Ma + " " + x.VaiTro).indexOf(kd(tim)) >= 0; });
            list.forEach(function (x) { x.__co = coData(x); });
            if (bao) list.sort(function (a, b) { return (a.__co === b.__co) ? 0 : (a.__co ? -1 : 1); });
            var soTrong = bao ? ds.filter(function (x) { return !coData(x); }).length : 0;
            oDem.innerHTML = ds.length + (soTrong ? " <span class='shcm-dem-canh' title='" + soTrong + " người chưa có dữ liệu trong kỳ'>· " + soTrong + " trống</span>" : "");
            var h = [];
            h.push("<button type='button' class='shcm-tatca" + (chonId == null ? " on" : "") + "' data-all='1'><i class='fas fa-layer-group mr-1'></i>Tất cả (" + ds.length + ")</button>");
            list.forEach(function (x) {
                var qr = ""; try { if (w.SBChamNhanh && SBChamNhanh.qrNguoi && x.Id) qr = SBChamNhanh.qrNguoi(x.Id, da); } catch (e) { }
                var key = x.Id || x.Ma;
                var trong = bao && !x.__co;
                var canh = trong ? "<span class='shcm-canh' title='Chưa có dữ liệu chấm công / sản lượng trong kỳ này'><i class='fas fa-exclamation-triangle'></i>chưa có dữ liệu</span>" : "";
                h.push("<div class='shcm-the" + (chonId === key ? " on" : "") + (trong ? " trong" : "") + "' data-id='" + esc(x.Id || "") + "' data-ma='" + esc(x.Ma || "") + "' title='" + esc(x.Ten + (x.VaiTro ? " · " + x.VaiTro : "")) + "'>" + qr +
                    "<span class='shcm-ten'>" + esc(x.Ten) + (x.Ma ? "<span class='shcm-ma'>" + esc(x.Ma) + (x.VaiTro ? " · " + esc(x.VaiTro) : "") + "</span>" : "") + canh + "</span></div>");
            });
            if (!list.length) h.push("<div class='shcm-rong'>Không tìm thấy.</div>");
            oDs.innerHTML = h.join("");
        }

        function khopDong(it, id, ma) { return !!it && ((id && lo(it.NhanSuId) === lo(id)) || (ma && (lo(it.MaNhanSu) === lo(ma) || lo(it.MaNV) === lo(ma)))); }
        function locVaCuon(id, ma) {
            var g = grid(); if (!g || !g.tbody) return;
            var grouped = false; try { grouped = g.dataSource.group && g.dataSource.group().length > 0; } catch (e) { }
            var rows = g.tbody.find("tr");
            if (!grouped && (id || ma)) {
                rows.each(function () { var it = g.dataItem(this); if (!it) { this.style.display = ""; return; } this.style.display = khopDong(it, id, ma) ? "" : "none"; });
            } else {
                rows.each(function () { this.style.display = ""; });
            }
            var first = null; rows.each(function () { if (first) return; if (khopDong(g.dataItem(this), id, ma)) first = this; });
            if (first) { try { first.scrollIntoView({ block: "nearest" }); } catch (e) { } var $f = $(first); $f.addClass("shcm-flash"); setTimeout(function () { $f.removeClass("shcm-flash"); }, 1500); }
            return !!first;   // có thấy trên TRANG hiện tại không
        }

        // Lưới phân trang máy chủ (B2 chấm công / B4 bảng lương) không có ô tìm máy chủ: người cần tìm có thể ở trang khác.
        // Các lưới này bị chặn theo roster dự án (≤ vài trăm dòng) → kéo pageSize phủ hết dòng (SP phân trang vẫn trả đúng
        // theo OFFSET/FETCH, KHÔNG đổi SP) rồi định vị + cuộn tới. «Tất cả» sẽ trả lại pageSize gốc.
        function nhayToiTrang(id, ma) {
            var g = grid(); if (!g || !g.dataSource) return false;
            var ds2 = g.dataSource;
            try {
                var cur = ds2.pageSize() || 0;
                if (psGoc == null) psGoc = cur || 20;
                var tong = 0; try { tong = ds2.total() || 0; } catch (e) { }
                var muon = Math.min(5000, Math.max(tong, cur) + 1);
                if (cur >= muon) return locVaCuon(id, ma);   // đã mở hết mà vẫn không thấy → thôi
                var xong = function () { g.unbind("dataBound", xong); locVaCuon(id, ma); ve(); };
                g.bind("dataBound", xong);
                ds2.pageSize(muon);   // Kendo tự đọc lại
                return true;
            } catch (e) { return false; }
        }

        // Mode A (Bảng công có dropdown Nhân sự máy chủ): lọc bằng dropdown nếu có người đó; không thì lọc lưới tại chỗ.
        function trongDropdown(id) { try { var k = $("#NhanSuIdFilter").data("kendoDropDownList"); return k && (k.dataSource.data() || []).some(function (v) { return lo(v.Value) === lo(id); }); } catch (e) { return false; } }
        function baoChon(id) { try { w.SBCotNhanSuChon = id || null; $(d).trigger("sbcotnhansu:chon", [id || null]); } catch (e) { } }
        function chon(id, ma) {
            chonId = id || ma;
            baoChon(id);
            // 09/12 (chủ dự án «chọn từng người thì lọc danh sách công việc riêng người đó để điền cho nhanh»): màn Chấm công sản lượng
            // (lưới nhóm theo người → lọc tại chỗ không ẩn được) → lọc ở máy chủ đúng 1 người (NhanSuId, FE controller đã hỗ trợ)
            if (id && typeof w.sbclDuAnId === "function") {
                var gS = grid();
                if (gS && gS.dataSource) { datLoc(id); gS.dataSource.read(); ve(); return; }
            }
            if (modeA && id && trongDropdown(id)) { try { var k = $("#NhanSuIdFilter").data("kendoDropDownList"); k.value(id); k.trigger("change"); } catch (e) { } ve(); return; }
            var thay = locVaCuon(id, ma);
            if (!thay) {   // người không nằm ở trang lưới hiện tại (lưới phân trang) hoặc không có dữ liệu
                var ng = timNguoi(id, ma), ts = d.getElementById("TextSearch");
                if (ts && ng) {   // B5: dùng ô tìm máy chủ nhảy tới người
                    ts.value = ng.Ma || ng.Ten || ""; tsDat = true;
                    try { var g = grid(); if (g) g.dataSource.read(); } catch (e) { }
                } else if (ng && coData(ng)) {   // có dữ liệu nhưng ở trang khác → nhờ máy chủ lọc đúng người (NhanSuId); BE chưa deploy thì tự mở hết trang
                    var g2 = grid();
                    if (g2 && g2.dataSource) {
                        datLoc(id);
                        var xong2 = function () { g2.unbind("dataBound", xong2); if (!locVaCuon(id, ma)) nhayToiTrang(id, ma); ve(); };
                        g2.bind("dataBound", xong2);
                        g2.dataSource.read();
                    } else if (!nhayToiTrang(id, ma)) {
                        tb(ng.Ten + ": đang ở trang khác — chuyển trang / tìm để xem.", true);
                    }
                } else if (ng) {
                    tb(ng.Ten + ": chưa có dữ liệu chấm công trong kỳ này.", true);
                }
            }
            ve();
        }
        function tatca() {
            chonId = null;
            baoChon(null);
            if (modeA && trongDropdown("")) { try { var k = $("#NhanSuIdFilter").data("kendoDropDownList"); k.value(""); k.trigger("change"); } catch (e) { } }
            if (tsDat) { var ts = d.getElementById("TextSearch"); if (ts) { ts.value = ""; tsDat = false; try { var gg = grid(); if (gg) gg.dataSource.read(); } catch (e) { } } }
            var canDoc = false;
            if (locDat) { datLoc(null); canDoc = true; }   // bỏ lọc 1 người ở máy chủ
            if (psGoc != null) { try { var gp = grid(); if (gp && gp.dataSource && (gp.dataSource.pageSize() || 0) !== psGoc) { gp.dataSource.pageSize(psGoc); canDoc = false; } } catch (e) { } psGoc = null; }   // trả lại phân trang gốc (đổi pageSize đã tự đọc lại)
            if (canDoc) { try { var gd = grid(); if (gd && gd.dataSource) gd.dataSource.read(); } catch (e) { } }   // chỉ bỏ lọc → đọc lại để trả danh sách đầy đủ
            var g = grid(); if (g && g.tbody) g.tbody.find("tr").each(function () { this.style.display = ""; });
            capCoData(); ve();
        }

        oTim.addEventListener("input", function () { tim = oTim.value; ve(); });
        M.addEventListener("click", function (e) {
            if (e.target.closest("[data-all]")) { tatca(); return; }
            var t = e.target.closest(".shcm-the"); if (!t) return;
            if (e.target.closest(".cn-qrnho, .cn-the-nho, a, button")) return;   // bấm vào QR/nút con thì bỏ qua
            chon(t.getAttribute("data-id"), t.getAttribute("data-ma"));
        });

        // Lưới nạp lại (đổi dự án/kỳ hoặc phân trang): tính lại tập người CÓ dữ liệu, vẽ lại cảnh báo — KHÔNG tải lại roster, KHÔNG reset chọn.
        try { var g0 = grid(); if (g0) g0.bind("dataBound", function () { capCoData(); ve(); }); } catch (e) { }
        // Đổi dự án → tải lại roster + nguồn máy chủ (dự án mới).
        try { var dd = ddlDuAn(); if (dd) dd.bind("change", function () { chonId = null; coSet = {}; coSetSV = {}; coDayDuSV = false; svKhoa = ""; datLoc(null); baoChon(null); if (psGoc != null) { try { var gp = grid(); if (gp && gp.dataSource && (gp.dataSource.pageSize() || 0) !== psGoc) gp.dataSource.pageSize(psGoc); } catch (e) { } psGoc = null; } setTimeout(taiRoster, 300); }); } catch (e) { }
        // Đổi kỳ (tháng / từ–đến / ngày) → hỏi lại máy chủ ai có dữ liệu trong kỳ mới.
        var kyDs = ["#ThangFilter", "#tuNgayFilter", "#denNgayFilter", "#NgayChamCongFilterNew"];
        try { var kb2 = d.querySelector("[data-sb-kyloc][data-tu][data-den]"); if (kb2) kyDs.push(kb2.getAttribute("data-tu"), kb2.getAttribute("data-den")); } catch (e) { }   // 09/12
        kyDs.forEach(function (sel) {
            try { var e2 = $(sel); if (!e2.length) return; var kp = e2.data("kendoDatePicker") || e2.data("kendoDateTimePicker"); if (kp && kp.bind) kp.bind("change", function () { coDayDuSV = false; svKhoa = ""; setTimeout(taiCoDataMayChu, 250); }); else e2.on("change", function () { coDayDuSV = false; svKhoa = ""; setTimeout(taiCoDataMayChu, 250); }); } catch (e) { }
        });

        lay();
        try { var g1 = grid(); if (g1 && g1.resize) g1.resize(true); } catch (e) { }
        try { w.dispatchEvent(new Event("resize")); } catch (e) { }
        setTimeout(function () { try { var g2 = grid(); if (g2 && g2.resize) g2.resize(true); } catch (e) { } }, 220);
        return true;
    }

    function quet() { var ds = d.querySelectorAll("[data-haicot-nhansu]"); var xong = true; for (var i = 0; i < ds.length; i++) { if (!ds[i].__shcm) { if (!build(ds[i])) xong = false; } } return xong; }
    function khoiDong() { if (!d.querySelector("[data-haicot-nhansu]")) return; css(); var lan = 0; (function thu() { if (quet()) return; if (++lan > 60) return; setTimeout(thu, 200); })(); }

    w.SBCotNhanSu = { build: build, quet: quet };
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", khoiDong); else khoiDong();
    w.addEventListener("load", khoiDong);
})(window, document);
