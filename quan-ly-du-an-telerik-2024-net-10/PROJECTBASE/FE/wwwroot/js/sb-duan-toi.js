/* 08/12/2026 — SBDuAnToi: lọc dropdown dự án về ĐÚNG «Dự án của tôi» (dự án tôi được giao quản lý chấm công).
   Nguồn duy nhất = /ChamCongNhanVien/ChamNhanhApi/dact-ds (sp_CL_DUAN_CuaToi: chủ trì + được phân công quản lý chấm công,
   ceo/admin theo fn_HT_LaCeo). Dùng chung cho module Chấm công – Sản lượng (các màn có dropdown dự án).
   - Lọc PHÍA FE trên dữ liệu dropdown đã nạp (combobox dự án ở các màn này đều lọc client, ServerFiltering=false),
     nên không cần đổi BE. An toàn: nếu chưa lấy được danh sách HOẶC tôi không có dự án nào → ĐỂ NGUYÊN (không ẩn sạch).
   API:
     SBDuAnToi.tai()            -> Promise tập Id dự án của tôi (đã nạp sẵn khi tải trang).
     SBDuAnToi.co(id)           -> true nếu id thuộc dự án của tôi.
     SBDuAnToi.locData(ddl)     -> lọc data hiện có của 1 kendoDropDownList; trả true nếu GIÁ TRỊ CHỌN đã đổi (caller nên refresh).
     SBDuAnToi.loc(selector,cb) -> gắn vào dropdown theo selector: tự lọc sau mỗi lần nạp; cb() gọi khi giá trị đổi. */
(function (w, $) {
    if (!w || !$) return;
    var _ids = null, _p = null, _ds = [], _ok = false;   // _ok: dact-ds đã trả về thành công (phân biệt với lỗi mạng/quyền)
    // 08/12: tìm KHÔNG DẤU cho Kendo dropdown (gõ «van bang» ra «văn bằng») — bỏ dấu + đ→d
    function kd(s) { return String(s == null ? "" : s).normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function napKd(ddl) {
        var tf = (ddl.options && ddl.options.dataTextField) || "Text";
        var dt = ddl.dataSource.data();
        for (var i = 0; i < dt.length; i++) { try { if (dt[i].__kd == null) dt[i].__kd = kd(dt[i][tf]); } catch (e) { } }
    }
    function batKhongDau(ddl) {
        if (!ddl || ddl._sbKd) return; ddl._sbKd = 1;
        ddl.bind("dataBound", function () { napKd(ddl); });
        napKd(ddl);
        ddl.bind("filtering", function (e) {       // đổi bộ lọc sang trường __kd đã bỏ dấu
            napKd(ddl);
            var v = e.filter ? e.filter.value : "";
            if (v == null || v === "") return;     // rỗng → để Kendo bỏ lọc như thường
            e.filter = { field: "__kd", operator: "contains", value: kd(v) };
        });
    }
    function khongDau(sel) {
        var $e = $(sel);
        function hook() {
            var ddl = $e.data("kendoDropDownList") || $e.data("kendoComboBox"); if (!ddl) return false;
            batKhongDau(ddl); return true;
        }
        if (!hook()) { var t = setInterval(function () { if (hook()) clearInterval(t); }, 150); setTimeout(function () { clearInterval(t); }, 8000); }
    }
    function ngayISO(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function tai() {
        if (_p) return _p;
        // 08/12: dact-ds CẦN khoảng ngày (như overlay «Dự án của tôi»); gửi {} trả rỗng → không lọc/không ra danh sách.
        var now = new Date(), den = ngayISO(now), tu = ngayISO(new Date(now.getFullYear(), now.getMonth(), 1));
        _p = $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/dact-ds", type: "POST", contentType: "application/json", dataType: "json", data: JSON.stringify({ TuNgay: tu, DenNgay: den }) }).then(
            function (r) { var d = (r && r.Data) ? r.Data : r; var s = {}; _ds = (d && d.DuAn) || []; _ds.forEach(function (x) { if (x && x.Id) s[String(x.Id).toLowerCase()] = 1; }); _ids = s; _ok = true; return s; },   // endpoint trả {IsSuccess,Data:{DuAn}} → đọc r.Data.DuAn
            function () { _ids = {}; _ds = []; _ok = false; return {}; }   // lỗi mạng/quyền → coi như không lọc (hiện như cũ, KHÔNG báo rỗng)
        );
        return _p;
    }
    function san() { return _ids && Object.keys(_ids).length > 0; }   // đã có ít nhất 1 dự án của tôi
    function co(v) { return !!(_ids && _ids[String(v == null ? "" : v).toLowerCase()]); }
    function giaTri(it) { return it && (it.Value != null ? it.Value : it.Id); }
    function locData(ddl) {
        if (!ddl || !san()) return false;   // chưa có ids / tôi không có dự án → để nguyên (tránh ẩn sạch)
        var ds = ddl.dataSource, all = ds.data(), kept = [];
        for (var i = 0; i < all.length; i++) { if (co(giaTri(all[i]))) kept.push(all[i]); }
        if (kept.length === all.length) return false;   // đã chỉ còn dự án của tôi
        ddl._sbLoc = 1; try { ds.data(kept); } catch (e) { } ddl._sbLoc = 0;
        var val = ddl.value();
        if (val && !co(val)) {   // giá trị cũ không thuộc của tôi → chọn mục đầu + kích hoạt change để màn tự refresh
            ddl.value(kept.length ? giaTri(kept[0]) : "");
            try { ddl.trigger("change"); } catch (e) { }
            return true;
        }
        return false;
    }
    function loc(sel, cb) {
        tai().then(function () {
            if (!san()) return;   // không có dự án của tôi → không đụng dropdown
            var $e = $(sel);
            function hook() {
                var ddl = $e.data("kendoDropDownList") || $e.data("kendoComboBox"); if (!ddl) return false;
                if (!ddl._sbLocHook) {
                    ddl._sbLocHook = 1;
                    ddl.bind("dataBound", function () { if (ddl._sbLoc) return; if (locData(ddl) && cb) { try { cb(); } catch (e) { } } });
                }
                if (ddl.dataSource.data().length && locData(ddl) && cb) { try { cb(); } catch (e) { } }
                return true;
            }
            if (!hook()) { var t = setInterval(function () { if (hook()) clearInterval(t); }, 150); setTimeout(function () { clearInterval(t); }, 8000); }
        });
    }
    /* ===== 08/12/2026: CỘT «Dự án» = DANH SÁCH THẺ kiểu «Dự án của tôi» =====
       Thay dropdown khô khan bằng danh sách thẻ (mã + tên + số người + thiếu TT + QR), có ô tìm KHÔNG DẤU,
       xếp dự án có việc cần xử lý / chấm gần nhất lên trước. Bấm thẻ = đặt giá trị dropdown ẩn + kích hoạt change
       → các màn giữ nguyên logic nạp (nơi làm việc, lưới…). Dropdown Kendo được ẩn (giữ phần tử để mang giá trị). */
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); }
    function viecCan(x) { return (x.DangKyCho || 0) + (x.NgayChoDuyet || 0) + (x.ThieuLienHe || 0); }
    function skCuoi(x) { var a = [x.SuKienCuoi, x.NgayChamCuoi, x.NgayDangKyCuoi, x.NgayChoDuyetCuoi], m = ""; a.forEach(function (s) { if (s && String(s) > m) m = String(s); }); return m; }
    function sapDa(ds) {
        ds.sort(function (a, b) {
            var va = viecCan(a), vb = viecCan(b);
            if ((va > 0) !== (vb > 0)) return va > 0 ? -1 : 1;
            var sa = skCuoi(a), sb = skCuoi(b);
            if (sa !== sb) return sa > sb ? -1 : 1;
            if (vb !== va) return vb - va;
            return String(a.MaDuAn || "").localeCompare(String(b.MaDuAn || ""));
        });
    }
    function cssDl() {
        if (w.document.getElementById("sbdl-css")) return;
        var s = w.document.createElement("style"); s.id = "sbdl-css";
        s.textContent = [
            ".sbdl{display:flex;flex-direction:column;min-height:0;gap:8px}",
            ".sbdl-tim{position:relative;flex:0 0 auto}",
            ".sbdl-tim>i{position:absolute;left:11px;top:50%;transform:translateY(-50%);color:var(--font-color,#333);opacity:.5;pointer-events:none}",
            ".sbdl-tim input{width:100%;height:41px;padding:0 30px 0 32px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);font-size:14px;color:var(--font-color,#333)}",
            ".sbdl-tim .sbdl-xoa{position:absolute;right:7px;top:50%;transform:translateY(-50%);border:0;background:transparent;color:var(--font-color,#333);opacity:.5;cursor:pointer;height:26px;width:26px;border-radius:6px;display:none}",
            ".sbdl-tim .sbdl-xoa:hover{opacity:.9;background:var(--border-color,#eef1f5)}",
            ".sbdl-tim.co .sbdl-xoa{display:block}",
            ".sbdl-ds{flex:1 1 auto;min-height:150px;max-height:48vh;overflow:auto;display:flex;flex-direction:column;gap:7px;padding-right:2px}",
            ".sbdl-the{position:relative;width:100%;text-align:left;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);padding:9px 52px 9px 11px;cursor:pointer;display:flex;flex-direction:column;gap:3px;transition:border-color .1s,box-shadow .1s}",
            ".sbdl-the:hover{border-color:var(--primary-color,#1769aa)}",
            ".sbdl-the.on{border-color:var(--primary-color,#1769aa);box-shadow:0 0 0 1px var(--primary-color,#1769aa) inset;background:color-mix(in srgb,var(--primary-color,#1769aa) 6%,var(--color-white,#fff))}",
            ".sbdl-the>b{font-size:14px;font-weight:700;color:var(--font-color,#222);word-break:break-word}",
            ".sbdl-the>.ten{font-size:12.5px;color:var(--font-color,#333);opacity:.75;line-height:1.35;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden}",
            ".sbdl-the>.hh{display:flex;flex-wrap:wrap;gap:5px;margin-top:2px}",
            ".sbdl-hh{display:inline-flex;align-items:center;gap:4px;font-size:11.5px;padding:2px 7px;border-radius:9px;background:var(--border-color,#eef1f5);color:var(--font-color,#333);white-space:nowrap}",
            ".sbdl-hh i{opacity:.8}",
            ".sbdl-hh.cb{background:color-mix(in srgb,var(--warning-color,#e08e0b) 16%,var(--color-white,#fff));color:var(--color-warning-text,#b5730a)}",
            ".sbdl-hh.do{background:color-mix(in srgb,var(--danger-color,#c0392b) 14%,var(--color-white,#fff));color:var(--color-danger-text,#c0392b)}",
            ".sbdl-qr{position:absolute;top:8px;right:8px;line-height:0}",
            ".sbdl-rong{padding:16px 10px;text-align:center;color:var(--font-color,#333);opacity:.7;font-size:13px}",
            ".sbdl-rong2{display:flex;flex-direction:column;align-items:center;text-align:center;gap:6px;padding:22px 14px;margin-top:2px;border:1px dashed var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);color:var(--font-color,#333)}",
            ".sbdl-rong2>i{font-size:30px;color:var(--primary-color,#1769aa);opacity:.65}",
            ".sbdl-rong2>b{font-size:14px;color:var(--font-color,#222)}",
            ".sbdl-rong2>small{font-size:12px;opacity:.72;line-height:1.4}",
            ".sbdl-dd-an{display:none !important}",
            ".sbdl-hh.vt i{color:var(--color-success-text,#1f9d55)}",
            ".sbdl-hh[data-datvt]{cursor:pointer;text-decoration:underline dotted}",
            ".sbdl-tatca{padding-right:11px}",
            /* 09/12/2026 (chủ dự án «cải tiến cho nhanh»): thẻ gọn 2 hàng, chip lọc, ghim ★, phím, khung chờ thay nháy dropdown */
            ".sbdl-the:not(.sbdl-tatca){padding:7px 80px 7px 10px;gap:4px;min-height:54px}",
            ".sbdl-the>b{font-size:13.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;max-width:100%}",
            ".sbdl-the>.hh{margin-top:0;gap:4px}",
            ".sbdl-the:not(.sbdl-tatca)>.ten{-webkit-line-clamp:1;font-size:12px;line-height:1.3;margin-top:-2px}",
            ".sbdl-the .sbdl-hh{padding:1px 6px}",
            ".sbdl-qr{top:7px;right:7px}.sbdl-qr .sbqr-nho{width:40px !important;height:40px !important;min-width:0 !important;min-height:0 !important}",
            ".sbdl-ghim{position:absolute;top:7px;right:50px;width:28px;height:28px;border:0;border-radius:6px;background:transparent;color:var(--font-color,#333);opacity:.3;cursor:pointer;display:flex;align-items:center;justify-content:center;padding:0}",
            ".sbdl-ghim:hover{opacity:.85;background:var(--border-color,#eef1f5)}.sbdl-ghim.on{opacity:1;color:var(--color-warning-text,#e08e0b)}",
            ".sbdl-the.kb{outline:2px solid var(--primary-color,#1769aa);outline-offset:1px}",
            ".sbdl-loc{display:flex;gap:5px;overflow-x:auto;scrollbar-width:thin;flex:0 0 auto;padding-bottom:1px}",
            ".sbdl-loc button{flex:0 0 auto;min-width:max-content;min-height:36px;padding:0 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:999px;background:var(--color-white,#fff);color:var(--font-color,#333);font-size:12.5px;cursor:pointer;display:inline-flex;align-items:center;gap:5px}",
            ".sbdl-loc button i{opacity:.75}.sbdl-loc button b{font-weight:700}",
            ".sbdl-loc button.on{border-color:var(--primary-color,#1769aa);color:var(--primary-color,#1769aa);background:color-mix(in srgb,var(--primary-color,#1769aa) 8%,var(--color-white,#fff))}",
            ".sbdl-loc button[disabled]{opacity:.45;cursor:default}",
            ".sbdl-them{flex:0 0 auto;width:100%;min-height:41px;border:1px dashed var(--border-color,#cfd6df);border-radius:10px;background:transparent;color:var(--primary-color,#1769aa);font-size:13px;cursor:pointer}",
            ".sbdl-them:hover{background:color-mix(in srgb,var(--primary-color,#1769aa) 6%,var(--color-white,#fff))}",
            ".sbdl-khung{display:flex;flex-direction:column;gap:7px}.sbdl-khung i{display:block;height:54px;border-radius:10px;background:linear-gradient(90deg,var(--border-color,#eef1f5) 25%,var(--bg-body, #f7f9fb) 50%,var(--border-color,#eef1f5) 75%);background-size:200% 100%;animation:sbdlNhay 1.2s linear infinite}.sbdl-khung i:first-child{height:41px}",
            "@keyframes sbdlNhay{from{background-position:200% 0}to{background-position:-200% 0}}"
        ].join("");
        w.document.head.appendChild(s);
    }
    function theHtml(x, chonId, ghim, coTomTat) {
        // 09/12/2026: thẻ GỌN 2 hàng (mã + chip số chỉ biểu tượng, chữ ở title); tên đầy đủ ở title của thẻ
        var hh = [], n = x.SoNguoi || 0, cm = x.CoMatHomNay || 0;
        hh.push("<span class='sbdl-hh' title='" + n + " người trong dự án'><i class='fa fa-users'></i>" + n + "</span>");
        if (n) hh.push("<span class='sbdl-hh" + (cm < n ? " cb" : "") + "' title='Hôm nay: " + cm + " có mặt / " + n + " nhân lực'><i class='fa fa-user-check'></i>" + cm + "/" + n + "</span>");
        if (x.DangKyCho) hh.push("<span class='sbdl-hh cb' title='" + x.DangKyCho + " người đăng ký mới chờ duyệt'><i class='fa fa-user-plus'></i>" + x.DangKyCho + "</span>");
        if (x.NgayChoDuyet) hh.push("<span class='sbdl-hh cb' title='" + x.NgayChoDuyet + " ngày công chờ duyệt'><i class='fa fa-clipboard-check'></i>" + x.NgayChoDuyet + "</span>");
        if (x.ThieuLienHe) hh.push("<span class='sbdl-hh do' title='" + x.ThieuLienHe + " người lao động thiếu CCCD / SĐT'><i class='fa fa-id-card'></i>" + x.ThieuLienHe + "</span>");
        // 09/12/2026 (chủ dự án): vị trí công trường hiện ngay trên thẻ dự án (thay khối định vị trong tab Điểm danh)
        if (x.Lat != null && x.Lon != null) hh.push("<span class='sbdl-hh vt' title='" + esc("Đã có vị trí công trường" + (x.DiaChi ? ": " + x.DiaChi : "") + " — bán kính " + (x.BanKinhM || 300) + " m, cảnh báo xa / gần khi chấm công") + "'><i class='fa fa-map-marker-alt'></i></span>");
        else hh.push("<span class='sbdl-hh do' data-datvt='" + esc(String(x.Id).toLowerCase()) + "' title='Dự án chưa có vị trí — chưa cảnh báo xa / gần. Bấm để đặt vị trí dự án tại chỗ bạn đang đứng (cần cho phép định vị)'><i class='fa fa-map-marker-alt'></i>?</span>");
        var id = String(x.Id).toLowerCase();
        var qr = (w.SBChamNhanh && w.SBChamNhanh.qrNho) ? w.SBChamNhanh.qrNho(x.Id) : "";
        return "<div style='position:relative'>" +
            "<button type='button' class='sbdl-the" + (id === chonId ? " on" : "") + "' data-da='" + esc(id) + "' title='" + esc((x.MaDuAn || "") + " — " + (x.TenDuAn || "")) + "'>" +
            "<b>" + chamTT(id) + (w.SBDuAnAnh ? w.SBDuAnAnh.html(x.Id, x.MaDuAn, { kieu: "phu", ten: x.TenDuAn }) : "") + esc(x.MaDuAn || "") + "</b>" +   // 13/12: ảnh đại diện dự án (chỉ xem; đổi ở thẻ tóm tắt)
            (x.TenDuAn ? "<span class='ten'>" + esc(x.TenDuAn) + "</span>" : "") +   // 09/12: chủ dự án «thêm tên dự án» — một dòng, cắt gọn
            "<span class='hh'>" + hh.join("") + "</span>" + vachTD(id) + "</button>" +
            "<button type='button' class='sbdl-ghim" + (ghim ? " on" : "") + "' data-ghim='" + esc(id) + "' title='" + (ghim ? "Bỏ ghim" : "Ghim lên đầu danh sách") + "' aria-label='" + (ghim ? "Bỏ ghim" : "Ghim") + "' aria-pressed='" + (ghim ? "true" : "false") + "'><i class='fa" + (ghim ? "s" : "r") + " fa-star'></i></button>" +
            (coTomTat ? nutTT(id, x.MaDuAn) : "") +   // 16/12: ⓘ mở popup tóm tắt dự án (chỉ màn Chấm công sản lượng)
            (qr ? "<span class='sbdl-qr'>" + qr + "</span>" : "") + "</div>";
    }
    function giaTriKhop(ddl, id) {   // tìm đúng giá trị (đúng hoa/thường) trong data dropdown
        try { var d = ddl.dataSource.data(); for (var i = 0; i < d.length; i++) { var v = giaTri(d[i]); if (String(v).toLowerCase() === id) return v; } } catch (e) { }
        // 10/12/2026: thẻ = «dự án của tôi» (rộng hơn nguồn cũ của ô xổ, vd. sontc 57 thẻ / ô xổ 2) → dự án chưa có trong ô xổ thì BỔ SUNG
        //   (trước: value() không khớp → màn coi như «chưa chọn», ẩn hết tab; khung nhúng giữ dự án cũ → hiện số của dự án khác). BE vẫn kiểm phạm vi dự án.
        try {
            var x = _ds.filter(function (o) { return String(o.Id).toLowerCase() === id; })[0];
            if (x && ddl.dataSource) {
                var o2 = {}, vf = ddl.options.dataValueField || "Value", tf = ddl.options.dataTextField || "Text";
                o2[vf] = id; o2[tf] = x.TenDuAn || x.MaDuAn || id; ddl.dataSource.add(o2);
            }
        } catch (e) { }
        return id;
    }
    function danhSach(sel) {
        tai().then(function () {
            if (!_ds.length) { if (_ok) rong(sel); else boKhung(sel); return; }   // 09/12: không có dự án của tôi → ẩn dropdown + khối lọc thừa, hiện thông báo (chỉ khi API thành công, tránh nhầm lỗi mạng)
            var $e = $(sel); if (!$e.length) return;
            cssDl();
            var tries = 0;
            (function dung() {
                var ddl = $e.data("kendoDropDownList") || $e.data("kendoComboBox");
                var wrap = $e.closest(".form-group").length ? $e.closest(".form-group") : $e.parent();
                var kw = $e.closest(".k-widget");
                if (!ddl || !wrap.length) { if (++tries > 50) return; return void setTimeout(dung, 150); }
                if (wrap.data("sbdl")) return; wrap.data("sbdl", 1);

                // ẩn widget Kendo (giữ phần tử để mang giá trị), ẩn label sr-only của form-group
                if (kw.length) kw.addClass("sbdl-dd-an"); else $e.addClass("sbdl-dd-an");
                wrap.find(".sbdl-khung").remove();   // 09/12: bỏ khung chờ

                var box = $("<div class='sbdl'></div>");
                box.html(
                    "<div class='sbdl-tim'><i class='fa fa-search'></i>" +
                    "<input type='search' autocomplete='off' placeholder='Tìm mã / tên dự án…'>" +
                    "<button type='button' class='sbdl-xoa' title='Xoá tìm' aria-label='Xoá'><i class='fa fa-times'></i></button></div>" +
                    "<div class='sbdl-loc' role='group' aria-label='Lọc nhanh dự án'></div>" +
                    "<div class='sbdl-ds'></div>");
                wrap.append(box);

                var oTim = box.find("input")[0], dsEl = box.find(".sbdl-ds")[0], timWrap = box.find(".sbdl-tim"), locEl = box.find(".sbdl-loc")[0];
                oTim.placeholder = "Tìm mã / tên dự án… (phím /)";
                sapDa(_ds);
                // 09/12/2026 (chủ dự án «cải tiến cho nhanh» — làm cả 6):
                //   1) mặc định chỉ dự án ĐANG HOẠT ĐỘNG (có người / chờ duyệt / đăng ký / có mặt hôm nay) + ghim + gần đây + đang chọn; nút «Hiện thêm N…»; gõ tìm = tìm cả danh sách
                //   2) ưu tiên: ghim ★ → có việc chờ → hôm nay có người → vừa mở gần đây → thứ tự cũ; ghim + gần đây nhớ theo tài khoản (localStorage)
                //   4) chip lọc nhanh: Chờ duyệt · Hôm nay có người · Thiếu TT · Chưa có vị trí   6) phím: / tìm, ↑ ↓ chọn, Enter mở
                var buThem = 0;   // 16/12: số dự án chưa có nhân lực hiện thêm để lấp chỗ trống cuối danh sách
                var KHOA = "sbdl." + String(w.currentUserNhanSuId || (function () { try { return localStorage.getItem("smartBeeUserName") || ""; } catch (e) { return ""; } })()).toLowerCase();
                function doc(k, md) { try { var v = JSON.parse(localStorage.getItem(KHOA + "." + k)); return v == null ? md : v; } catch (e) { return md; } }
                function ghi(k, v) { try { localStorage.setItem(KHOA + "." + k, JSON.stringify(v)); } catch (e) { } }
                var ghimDs = doc("ghim", []), ganDay = doc("ganday", []), hienHet = !!doc("het", false), locDang = "", kb = -1;
                function laGhim(id) { return ghimDs.indexOf(id) >= 0; }
                function hoatDong(x) { return (x.SoNguoi || 0) + (x.NgayChoDuyet || 0) + (x.DangKyCho || 0) + (x.CoMatHomNay || 0) > 0; }
                var LOC = [
                    { k: "cho", t: "Chờ duyệt", ic: "fa-clipboard-check", f: function (x) { return (x.NgayChoDuyet || 0) + (x.DangKyCho || 0) > 0; } },
                    { k: "nay", t: "Hôm nay có người", ic: "fa-user-check", f: function (x) { return (x.CoMatHomNay || 0) > 0; } },
                    { k: "thieu", t: "Thiếu TT", ic: "fa-id-card", f: function (x) { return (x.ThieuLienHe || 0) > 0; } },
                    { k: "vt", t: "Chưa có vị trí", ic: "fa-map-marker-alt", f: function (x) { return x.Lat == null || x.Lon == null; } }
                ];
                var goc = {}; _ds.forEach(function (x, i) { goc[String(x.Id).toLowerCase()] = i; });
                function hang(x) {
                    var id = String(x.Id).toLowerCase(), g = ganDay.indexOf(id);
                    return [laGhim(id) ? 0 : 1, viecCan(x) > 0 ? 0 : 1, (x.CoMatHomNay || 0) > 0 ? 0 : 1, g < 0 ? 99 : g, goc[id]];
                }
                function so(a, b) { var x = hang(a), y = hang(b); for (var i = 0; i < x.length; i++) if (x[i] !== y[i]) return x[i] - y[i]; return 0; }
                function veLoc() {
                    locEl.innerHTML = LOC.map(function (o) {
                        var n = _ds.filter(o.f).length;
                        return "<button type='button' data-loc='" + o.k + "' class='" + (locDang === o.k ? "on" : "") + "' aria-pressed='" + (locDang === o.k) + "'" + (n || locDang === o.k ? "" : " disabled") + " title='Chỉ hiện dự án: " + o.t.toLowerCase() + "'><i class='fa " + o.ic + "'></i>" + o.t + " <b>" + n + "</b></button>";
                    }).join("");
                }
                locEl.addEventListener("click", function (ev) { var b = ev.target.closest("[data-loc]"); if (!b || b.disabled) return; locDang = locDang === b.getAttribute("data-loc") ? "" : b.getAttribute("data-loc"); veLoc(); ve(); });
                // 09/12/2026 (chủ dự án «bên trái danh sách dự án, bên phải nội dung theo dự án đã chọn hoặc chọn tất cả»):
                //   ô dự án có data-sbdl-tatca → thẻ «Tất cả dự án» đầu danh sách; bấm → phát sự kiện sbdl:tatca (màn tự vẽ nội dung mọi dự án), KHÔNG đổi giá trị dropdown.
                var coTatCa = !!$e.attr("data-sbdl-tatca"), dangTatCa = false;
                var coTomTat = !!$e.closest(MAN_TT).length;   // 16/12: màn ẩn thẻ tóm tắt ở cột phải → ⓘ trên từng thẻ dự án
                function theTatCa() {
                    var n = 0, cm = 0, cho = 0, dk = 0;
                    _ds.forEach(function (x) { n += x.SoNguoi || 0; cm += x.CoMatHomNay || 0; cho += x.NgayChoDuyet || 0; dk += x.DangKyCho || 0; });
                    return "<div style='position:relative'><button type='button' class='sbdl-the sbdl-tatca" + (dangTatCa ? " on" : "") + "' data-tatca='1' title='Xem nội dung mọi dự án được phân công'>" +
                        "<b><i class='fa fa-layer-group' style='margin-right:6px;opacity:.75'></i>Tất cả dự án (" + _ds.length + ")</b>" +
                        "<span class='hh'><span class='sbdl-hh'><i class='fa fa-users'></i>" + n + " người</span>" +
                        (n ? "<span class='sbdl-hh" + (cm < n ? " cb" : "") + "'><i class='fa fa-user-check'></i>" + cm + "/" + n + " hôm nay</span>" : "") +
                        (dk ? "<span class='sbdl-hh cb'><i class='fa fa-user-plus'></i>" + dk + " đăng ký</span>" : "") +
                        (cho ? "<span class='sbdl-hh cb'><i class='fa fa-clipboard-check'></i>" + cho + " chờ duyệt</span>" : "") + "</span></button></div>";
                }
                function chon() { return String(ddl.value() || "").toLowerCase(); }
                function ve(laBu) {
                    laBu = laBu === true;
                    var q = kd(oTim.value || "").trim(), c = chon();
                    var l = _ds.filter(function (x) { return !q || kd((x.MaDuAn || "") + " " + (x.TenDuAn || "") + " " + (x.MoTa || x.GhiChu || "")).indexOf(q) >= 0; });
                    timWrap.toggleClass("co", !!(oTim.value || "").length);
                    if (locDang) { var oL = LOC.filter(function (o) { return o.k === locDang; })[0]; if (oL) l = l.filter(oL.f); }
                    var an = 0, coAn = false, con = [];
                    if (!q && !locDang) {
                        var l2 = l.filter(function (x) { var id = String(x.Id).toLowerCase(); return hoatDong(x) || laGhim(id) || ganDay.indexOf(id) >= 0 || id === c; });
                        if (l2.length && l2.length < l.length) { coAn = true; if (!hienHet) { con = l.filter(function (x) { return l2.indexOf(x) < 0; }).sort(so); an = con.length; l = l2; } }
                    }
                    l = l.slice().sort(so);
                    if (an && buThem) { var bu = con.slice(0, buThem); l = l.concat(bu); an -= bu.length; }
                    if (dangTatCa) c = "";
                    var st0 = dsEl.scrollTop;
                    dsEl.innerHTML = (coTatCa && !q && !locDang ? theTatCa() : "") + (l.length ? l.map(function (x) { return theHtml(x, c, laGhim(String(x.Id).toLowerCase()), coTomTat); }).join("")
                        : "<div class='sbdl-rong'>" + (q ? "Không có dự án khớp «" + esc(oTim.value) + "»." : "Không có dự án nào theo bộ lọc này.") + "</div>") +
                        (an ? "<button type='button' class='sbdl-them' data-het='1'><i class='fa fa-chevron-down'></i> Hiện thêm " + an + " dự án chưa có nhân lực</button>"
                            : (coAn && hienHet ? "<button type='button' class='sbdl-them' data-het='0'><i class='fa fa-chevron-up'></i> Chỉ dự án đang hoạt động</button>" : ""));
                    dsEl.scrollTop = st0; kb = -1;
                    if (an && !buThem && !laBu && coTomTat && w.innerWidth >= 768) {   // 16/12/2026: cột còn trống → hiện thêm đúng số thẻ vừa chỗ, không phát sinh thanh cuộn
                        var cuoi = dsEl.lastElementChild, caoThe = 0; dsEl.querySelectorAll(".sbdl-the:not(.sbdl-tatca)").forEach(function (t) { caoThe = Math.max(caoThe, t.offsetHeight); });
                        var vua = caoThe ? Math.floor((dsEl.getBoundingClientRect().top + dsEl.clientHeight - cuoi.getBoundingClientRect().bottom) / (caoThe + 7)) : 0;
                        if (vua > 0) { buThem = vua; ve(true); buThem = 0; return; }
                    }
                    var bh = dsEl.querySelector("[data-het]");
                    if (bh) bh.onclick = function () { hienHet = bh.getAttribute("data-het") === "1"; ghi("het", hienHet); ve(); };
                    dsEl.querySelectorAll("[data-ghim]").forEach(function (g) {
                        g.onclick = function (ev) {
                            ev.stopPropagation(); var id = g.getAttribute("data-ghim");
                            ghimDs = laGhim(id) ? ghimDs.filter(function (z) { return z !== id; }) : [id].concat(ghimDs).slice(0, 30);
                            ghi("ghim", ghimDs); ve();
                        };
                    });
                    var tc = dsEl.querySelector("[data-tatca]");
                    if (tc) tc.onclick = function () {
                        dangTatCa = true;
                        dsEl.querySelectorAll(".sbdl-the").forEach(function (t) { t.classList.toggle("on", t === tc); });
                        $(w.document).trigger("sbdl:tatca", [sel]);
                    };
                    if (w.SBChamNhanh && w.SBChamNhanh.qrQuet) try { w.SBChamNhanh.qrQuet(); } catch (e) { }
                    dsEl.querySelectorAll("[data-da]").forEach(function (b) {
                        b.onclick = function () {
                            var id = b.getAttribute("data-da"); dangTatCa = false;
                            ganDay = [id].concat(ganDay.filter(function (z) { return z !== id; })).slice(0, 8); ghi("ganday", ganDay);   // 09/12: gần đây (không sắp lại ngay để danh sách không nhảy)
                            var tc2 = dsEl.querySelector("[data-tatca]"); if (tc2) tc2.classList.remove("on");
                            ddl.value(giaTriKhop(ddl, id)); try { ddl.trigger("change"); } catch (e) { }
                            dsEl.querySelectorAll(".sbdl-the").forEach(function (t) { t.classList.toggle("on", t.getAttribute("data-da") === id); });
                        };
                    });
                }
                var td; oTim.addEventListener("input", function () { clearTimeout(td); td = setTimeout(function () { ve(); }, 120); });
                oTim.addEventListener("keydown", function (ev) {   // 09/12: ↑ ↓ chọn thẻ, Enter mở, Esc xoá tìm
                    var ts = dsEl.querySelectorAll(".sbdl-the");
                    if (ev.key === "ArrowDown" || ev.key === "ArrowUp") {
                        if (!ts.length) return; ev.preventDefault();
                        kb = ev.key === "ArrowDown" ? Math.min(ts.length - 1, kb + 1) : Math.max(0, kb - 1);
                        ts.forEach(function (t, i) { t.classList.toggle("kb", i === kb); }); ts[kb].scrollIntoView({ block: "nearest" });
                    } else if (ev.key === "Enter") {
                        var t = ts[kb >= 0 ? kb : (ts.length === 1 ? 0 : (ts.length > 1 && ts[0].hasAttribute("data-tatca") ? 1 : 0))];
                        if (t) { ev.preventDefault(); t.click(); }
                    } else if (ev.key === "Escape" && oTim.value) { ev.preventDefault(); oTim.value = ""; ve(); }
                });
                if (!w.__sbdlPhim) {   // «/» ở bất cứ đâu (không đang gõ) → vào ô tìm dự án
                    w.__sbdlPhim = 1;
                    w.document.addEventListener("keydown", function (ev) {
                        if (ev.key !== "/" || ev.ctrlKey || ev.metaKey || ev.altKey) return;
                        var t = ev.target; if (t && (t.isContentEditable || /^(input|textarea|select)$/i.test(t.tagName))) return;
                        var o = w.document.querySelector(".sbdl-tim input"); if (!o || !o.offsetParent) return;
                        ev.preventDefault(); o.focus(); o.select();
                    });
                }
                veLoc();
                box.find(".sbdl-xoa").on("click", function () { oTim.value = ""; ve(); oTim.focus(); });
                ddl.bind("change", function () { var c = chon(); dsEl.querySelectorAll(".sbdl-the").forEach(function (t) { t.classList.toggle("on", t.getAttribute("data-da") === c); }); try { $(w.document).trigger("sbdl:chon", [c, sel]); } catch (e) { } });
                ve();
                taiTT().then(function () { ve(); try { $(w.document).trigger("sbdl:san", [chon(), sel]); } catch (e) { } });   // 09/12: chấm trạng thái + vạch tiến độ khi có số
            })();
        });
    }

    /* 09/12/2026: KHÔNG có dự án của tôi → ẩn ô xổ dự án rỗng + khối «Lọc & hệ số» (vô nghĩa khi chưa có dự án)
       và hiện thông báo để người dùng biết. Dùng chung cho 5 màn (nhansuduan, chamcongnhansuduan, bangcong,
       bangluongchinhly, chamcongchinhly) qua tuAp(). */
    function rong(sel) {
        var $e = $(sel); if (!$e.length) return;
        try { $(w.document).trigger("sbdl:khongduan", [sel]); } catch (e) { }   // 09/12: màn tự xử lý thêm (vd Chấm công sản lượng ẩn cả 3 cột)
        var wrap = $e.closest(".form-group").length ? $e.closest(".form-group") : $e.parent();
        wrap.find(".sbdl-khung").remove();
        if (wrap.data("sbdlRong")) return; wrap.data("sbdlRong", 1);
        cssDl();
        var kw = $e.closest(".k-widget");
        if (kw.length) kw.addClass("sbdl-dd-an"); else $e.addClass("sbdl-dd-an");
        wrap.children("label").addClass("sbdl-dd-an");
        // ẩn các input lọc/hệ số cùng cột (nếu có) — chưa có dự án thì không dùng tới
        var body = $e.closest(".card-body"); if (!body.length) body = wrap.parent();
        ["#NoiLamViecIdFilter", "#HeSoOTInput", "#HeSoCNInput"].forEach(function (s) {
            var g = body.find(s).closest(".form-group"); if (g.length) g.addClass("sbdl-dd-an");
        });
        body.find(".fa-sliders-h").closest(".form-group").addClass("sbdl-dd-an");
        if (!wrap.children(".sbdl-rong2").length)
            wrap.append("<div class='sbdl-rong2'><i class='fa fa-folder-open' aria-hidden='true'></i>" +
                "<b>Bạn chưa có dự án nào.</b>" +
                "<small>Bạn chưa được phân công quản lý chấm công dự án. CEO phân công ở «Phân công dự án › Chấm công» hoặc «Chấm công nhanh › Phân quyền»; hoặc người quản lý uỷ quyền cho bạn.</small></div>");
    }

    /* 09/12/2026: bỏ «nháy» dropdown lúc mở trang — ẩn ngay + khung xám chờ dact-ds; lỗi mạng/quyền → hiện lại dropdown như cũ */
    function khungCho(sel) {
        var $e = $(sel); if (!$e.length) return;
        cssDl();
        var kw = $e.closest(".k-widget"), wrap = $e.closest(".form-group").length ? $e.closest(".form-group") : $e.parent();
        if (wrap.data("sbdl") || wrap.find(".sbdl-khung").length) return;
        if (kw.length) kw.addClass("sbdl-dd-an"); else $e.addClass("sbdl-dd-an");
        wrap.append("<div class='sbdl-khung' aria-hidden='true'><i></i><i></i><i></i><i></i></div>");
    }
    function boKhung(sel) {
        var $e = $(sel); if (!$e.length) return;
        var wrap = $e.closest(".form-group").length ? $e.closest(".form-group") : $e.parent();
        wrap.find(".sbdl-khung").remove();
        $e.closest(".k-widget").removeClass("sbdl-dd-an"); $e.removeClass("sbdl-dd-an");
    }
    /* ===== 09/12/2026: THẺ TÓM TẮT DỰ ÁN (chủ dự án: «nắm tình trạng dự án trong 3–5 giây»; giữ mã QR) =====
       Nguồn: lệnh dact-tomtat (sp_CL_DUAN_TomTat — DOCUMENTS/DuAn/duan_tomtat_the_09-12.sql). Không DuAnId → trạng thái mọi dự án (chấm màu ở danh sách);
       có DuAnId → thẻ đầy đủ 5 tầng: trạng thái + mã/tên + QR · chủ trì + nhân sự + hạn · sản lượng so với thời gian · việc + chi phí (theo quyền) · cập nhật.
       SBDuAnToi.theTomTat(host, duAnId) vẽ vào host (dùng lại được ở màn khác); thu gọn còn 1 dòng, nhớ theo máy. */
    var _tt = null, _ttP = null;
    var TT = {
        OnTrack: ["ok", "Đúng tiến độ"], AtRisk: ["cb", "Có rủi ro"], Delayed: ["tre", "Trễ tiến độ"],
        Completed: ["xong", "Hoàn thành"], NoData: ["rong", "Chưa đủ số liệu"]
    };
    function api(lenh, d) { return $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/" + lenh, type: "POST", contentType: "application/json", dataType: "json", data: JSON.stringify(d || {}) }).then(function (r) { if (r && r.IsSuccess === false) return $.Deferred().reject(r.Message || "Lỗi"); return (r && r.Data !== undefined) ? r.Data : r; }); }
    function taiTT() {
        if (_ttP) return _ttP;
        cssTT();
        _ttP = api("dact-tomtat", {}).then(function (ds) { _tt = {}; (ds || []).forEach(function (x) { if (x && x.Id) _tt[String(x.Id).toLowerCase()] = x; }); return _tt; }, function () { _tt = {}; return _tt; });
        return _ttP;
    }
    function nhanTT(x) { return TT[x && x.TrangThai] || TT.NoData; }
    function chamTT(id) {
        var x = _tt && _tt[id]; if (!x) return "";
        var t = nhanTT(x), tip = t[1] + (x.TienDo != null ? " · tiến độ " + x.TienDo + "%" : "") + (x.ThoiGian != null ? " · thời gian " + x.ThoiGian + "%" : "") + (x.ConNgay != null ? (x.ConNgay < 0 ? " · quá hạn " + (-x.ConNgay) + " ngày" : " · còn " + x.ConNgay + " ngày") : "");
        return "<i class='sbtt-cham " + t[0] + "' title='" + esc(tip) + "' aria-label='" + esc(t[1]) + "'></i>";
    }
    function vachTD(id) {
        var x = _tt && _tt[id]; if (!x || x.TienDo == null) return "";
        return "<span class='sbtt-vach' aria-hidden='true'><i class='" + nhanTT(x)[0] + "' style='width:" + Math.max(2, Math.min(100, x.TienDo)) + "%'></i></span>";
    }
    function so(v, le) { if (v == null || isNaN(v)) return "—"; return Number(v).toLocaleString("vi-VN", { maximumFractionDigits: le == null ? 0 : le }); }
    function anhUrl(a) { if (!a) return ""; a = String(a).replace(/\\/g, "/"); return /^https?:|^\//.test(a) ? a : ((w.sbTepFE || ((w.sbMayTep || "") + "/")) + a.replace(/^\/+/, "")); }
    function chuDau(ten) { var p = String(ten || "?").trim().split(/\s+/); return esc((p.length > 1 ? p[p.length - 2].charAt(0) : "") + p[p.length - 1].charAt(0)).toUpperCase(); }
    function avt(ten, anh, cls) {
        var u = anhUrl(anh);
        return "<span class='sbtt-av " + (cls || "") + "' title='" + esc(ten || "") + "'>" + chuDau(ten) + (u ? "<img alt='' loading='lazy' src='" + esc(u) + "' onerror='this.remove()'>" : "") + "</span>";
    }
    function ngayVN(s) { if (!s) return ""; var p = String(s).split("-"); return p.length === 3 ? p[2] + "/" + p[1] + "/" + p[0] : s; }
    function cssTT() {
        if (w.document.getElementById("sbtt-css")) return;
        var s = w.document.createElement("style"); s.id = "sbtt-css";
        s.textContent = [
            ".sbtt-cham{display:inline-block;width:9px;height:9px;border-radius:50%;margin-right:6px;vertical-align:1px;background:var(--text-muted,#adb5bd);flex:0 0 auto}",
            ".sbtt-cham.ok,.sbtt-vach i.ok,.sbtt-bar i.ok{background:var(--success-color,#10b981)}.sbtt-cham.cb,.sbtt-vach i.cb,.sbtt-bar i.cb{background:var(--warning-color,#e08e0b)}",
            ".sbtt-cham.tre,.sbtt-vach i.tre,.sbtt-bar i.tre{background:var(--danger-color,#dc3545)}.sbtt-cham.xong,.sbtt-vach i.xong,.sbtt-bar i.xong{background:var(--primary-color,#1769aa)}.sbtt-vach i.rong,.sbtt-bar i.rong{background:var(--text-muted,#adb5bd)}",
            ".sbtt-vach{position:absolute;left:10px;right:80px;bottom:4px;height:3px;border-radius:2px;background:var(--border-color,#eef1f5);overflow:hidden}.sbtt-vach i{display:block;height:100%;border-radius:2px}",
            ".sbtt{position:sticky;top:0;z-index:3;background:var(--color-white,#fff);border-bottom:1px solid var(--border-color,#e2e7ee);padding:8px 10px;display:grid;grid-template-columns:minmax(0,1fr) auto;gap:6px 12px;align-items:start;line-height:1.35}",
            ".sbtt *{line-height:inherit}",
            ".sbtt-chinh{min-width:0;display:flex;flex-direction:column;gap:6px}",
            ".sbtt-d1{display:flex;align-items:center;gap:8px;min-width:0}",
            ".sbtt-bd{flex:0 0 auto;display:inline-flex;align-items:center;gap:5px;font-size:12px;font-weight:700;padding:3px 9px;border-radius:999px;white-space:nowrap}",
            ".sbtt-bd.ok{background:color-mix(in srgb,var(--success-color,#10b981) 14%,var(--color-white,#fff));color:color-mix(in srgb,var(--success-color,#10b981) 75%,#000)}",
            ".sbtt-bd.cb{background:color-mix(in srgb,var(--warning-color,#e08e0b) 16%,var(--color-white,#fff));color:color-mix(in srgb,var(--warning-color,#e08e0b) 70%,#000)}",
            ".sbtt-bd.tre{background:color-mix(in srgb,var(--danger-color,#dc3545) 13%,var(--color-white,#fff));color:var(--color-danger-text,#c0392b)}",
            ".sbtt-bd.xong{background:color-mix(in srgb,var(--primary-color,#1769aa) 12%,var(--color-white,#fff));color:var(--primary-color,#1769aa)}.sbtt-bd.rong{background:var(--border-color,#eef1f5);color:var(--font-color,#555)}",
            ".sbtt-bd .sbtt-cham{margin:0}",
            ".sbtt-ten{min-width:0;font-size:14px;line-height:1.3;color:var(--font-color,#222);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.sbtt-ten b{margin-right:6px}",
            ".sbtt-ten span{opacity:.75}",
            ".sbtt-d2,.sbtt-d4{display:flex;flex-wrap:wrap;align-items:center;gap:6px 14px;font-size:12.5px;color:var(--font-color,#333)}",
            ".sbtt-ng{display:inline-flex;align-items:center;gap:6px;min-width:0}",
            ".sbtt-av{position:relative;flex:0 0 auto;width:26px;height:26px;border-radius:50%;background:color-mix(in srgb,var(--primary-color,#1769aa) 16%,var(--color-white,#fff));color:var(--primary-color,#1769aa);font-size:10.5px;font-weight:700;display:inline-flex;align-items:center;justify-content:center;overflow:hidden;border:2px solid var(--color-white,#fff)}",
            ".sbtt-av img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}",
            ".sbtt-nhom{display:inline-flex;align-items:center}.sbtt-nhom .sbtt-av{margin-left:-8px}.sbtt-nhom .sbtt-av:first-child{margin-left:0}",
            ".sbtt-them{margin-left:6px;opacity:.8}",
            ".sbtt-han.gap{color:var(--color-danger-text,#c0392b);font-weight:700}",
            ".sbtt-d3{display:grid;grid-template-columns:auto minmax(80px,1fr) auto;gap:3px 8px;align-items:center;font-size:12px}",
            ".sbtt-d3 .nh{opacity:.75;white-space:nowrap}.sbtt-d3 .gt{white-space:nowrap;font-variant-numeric:tabular-nums;text-align:right}.sbtt-d3 .gt b{font-size:13px}",
            ".sbtt-bar{height:7px;border-radius:4px;background:var(--border-color,#eef1f5);overflow:hidden}.sbtt-bar i{display:block;height:100%;border-radius:4px;transition:width .3s ease}",
            ".sbtt-bar.tg i{background:color-mix(in srgb,var(--font-color,#333) 35%,var(--color-white,#fff))}",
            ".sbtt-chip{display:inline-flex;align-items:center;gap:5px;white-space:nowrap}.sbtt-chip i{opacity:.7}.sbtt-chip.do{color:var(--color-danger-text,#c0392b);font-weight:600}",
            ".sbtt-d5{font-size:11.5px;opacity:.65}",
            /* 10/12/2026: dòng định vị dưới tên dự án + đặt / cập nhật tại chỗ */
            ".sbtt-vt{display:flex;flex-wrap:wrap;align-items:center;gap:6px 12px;font-size:12.5px}.sbtt-vt .co{color:var(--color-success-text,#1f9d55);font-weight:600}.sbtt-vt .chua{color:var(--color-danger-text,#c0392b);font-weight:600}",
            ".sbtt-vt a{color:var(--primary-color,#1769aa)}.sbtt-vt button,.sbtt-vtf button{min-height:32px;padding:0 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--primary-color,#1769aa);font-weight:600;cursor:pointer;white-space:nowrap;min-width:max-content}",
            ".sbtt-vtf{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:8px;border:1px dashed var(--border-color,#cfd6e0);border-radius:8px;font-size:12.5px}.sbtt-vtf input{width:90px;min-height:32px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 8px;text-align:right}",
            ".sbtt-vtf .loi{color:var(--color-danger-text,#c0392b)}.sbtt-vtf button.chinh{background:var(--primary-color,#1769aa);color:#fff;border-color:transparent}",
            ".sbtt.gon .sbtt-vt,.sbtt.gon .sbtt-vtf{display:none}",
            ".sbtt-phai{display:flex;align-items:flex-start;gap:6px}",
            ".sbtt-gon{width:32px;height:32px;min-width:32px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--font-color,#333);cursor:pointer;display:inline-flex;align-items:center;justify-content:center}",
            /* 10/12/2026 (chủ dự án «icon đóng mở cho rõ ràng dễ thấy hơn»): nút thu gọn / mở = nút chữ màu chính, cao 41px, mũi tên đậm */
            ".sbtt .sbtt-gon{width:auto;height:41px;min-width:41px;padding:0 12px;gap:6px;border:1px solid var(--primary-color,#1769aa);color:var(--primary-color,#1769aa);background:color-mix(in srgb,var(--primary-color,#1769aa) 7%,var(--color-white,#fff));font-size:13px;font-weight:600;white-space:nowrap;flex:0 0 auto}",
            ".sbtt .sbtt-gon i{font-size:15px;font-weight:900}.sbtt .sbtt-gon:hover{background:var(--primary-color,#1769aa);color:#fff}",
            "@media (max-width:767.98px){.sbtt .sbtt-gon{height:40px;padding:0 10px}}",
            ".sbtt.gon .sbtt-d2,.sbtt.gon .sbtt-d3,.sbtt.gon .sbtt-d4,.sbtt.gon .sbtt-d5,.sbtt.gon .sbtt-qr{display:none}.sbtt.gon{padding:6px 10px}",
            ".sbtt-cho{grid-column:1/-1;height:58px;border-radius:8px;background:linear-gradient(90deg,var(--border-color,#eef1f5) 25%,var(--bg-body, #f7f9fb) 50%,var(--border-color,#eef1f5) 75%);background-size:200% 100%;animation:sbdlNhay 1.2s linear infinite}",
            ".sbtt-loi{grid-column:1/-1;font-size:12.5px;opacity:.75}",
            "@media (max-width:767.98px){.sbtt{position:static}.sbtt-d3{grid-template-columns:auto minmax(60px,1fr)}.sbtt-d3 .gt{grid-column:1/-1;text-align:left}}",
            /* 10/12/2026 (chủ dự án «còn xấu quá, chưa lắp đầy và rõ ràng»): khối tiến độ = 2 ô LẤP ĐẦY bề ngang (nhãn trái · số đậm phải, thanh 8px hết ô), nền nhạt bo góc;
               chip việc / chi phí dạng viên thuốc; ≤480px xếp 1 cột */
            ".sbtt .sbtt-d3{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;font-size:12.5px}",
            ".sbtt .sbtt-o{display:flex;flex-direction:column;gap:7px;padding:9px 11px 11px;background:var(--bg-color,#f5f7fa);border:1px solid var(--border-color,#e8ecf2);border-radius:var(--sb-bo-o,8px);min-width:0}",
            ".sbtt .sbtt-o1{display:flex;align-items:baseline;justify-content:space-between;gap:8px;min-width:0}",
            ".sbtt .sbtt-o1 .nh{opacity:.85;white-space:normal;min-width:0;line-height:1.3}",
            ".sbtt .sbtt-o1 .gt{flex:0 0 auto;white-space:nowrap;font-variant-numeric:tabular-nums}.sbtt .sbtt-o1 .gt b{font-size:16px;font-weight:700;color:var(--font-color,#222)}",
            ".sbtt .sbtt-o .sbtt-bar{display:block;width:100%;height:8px;border-radius:4px;background:var(--border-color,#e2e7ee)}",
            ".sbtt .sbtt-d4{gap:6px}.sbtt .sbtt-d4 .sbtt-chip{padding:5px 10px;border-radius:999px;background:var(--bg-color,#f5f7fa);border:1px solid var(--border-color,#e2e7ee);font-size:12.5px}",
            ".sbtt .sbtt-d4 .sbtt-chip.do{background:color-mix(in srgb,var(--danger-color,#dc3545) 9%,var(--color-white,#fff));border-color:color-mix(in srgb,var(--danger-color,#dc3545) 30%,var(--color-white,#fff))}",
            ".sbtt .sbtt-o .sbtt-bar{background:var(--border-color,#dde3ec)}",
            /* lấp đầy: QR + nút Thu gọn nổi góc phải, nội dung dùng hết bề ngang (chỉ 2 dòng đầu chừa chỗ cho góc phải) */
            ".sbtt:not(.gon){display:block;position:relative}.sbtt:not(.gon)>.sbtt-phai{position:absolute;top:8px;right:10px}",
            ".sbtt:not(.gon) .sbtt-d1,.sbtt:not(.gon) .sbtt-vt{padding-right:172px}.sbtt:not(.gon) .sbtt-d2{min-height:0}",
            "@media (max-width:480px){.sbtt .sbtt-d3{grid-template-columns:minmax(0,1fr)}.sbtt:not(.gon) .sbtt-d1,.sbtt:not(.gon) .sbtt-vt{padding-right:156px}}",
            "@media (prefers-reduced-motion:reduce){.sbtt-bar i{transition:none}.sbtt-cho{animation:none}}",
            /* 16/12/2026: ⓘ trên thẻ dự án · mã dự án đang chọn ở hàng tab · popup tóm tắt (z-index dưới ảnh QR lớn .cn-xem 1070) */
            ".sbdl-tt{position:absolute;top:36px;right:48px;width:31px;height:31px;border:0;border-radius:6px;background:transparent;color:var(--primary-color,#1769aa);font-size:17px;cursor:pointer;display:flex;align-items:center;justify-content:center;padding:0}",
            ".sbdl-tt:hover{background:var(--border-color,#eef1f5)}.sbdl-tt:focus-visible,.sbtt-dang:focus-visible{outline:2px solid var(--primary-color,#1769aa);outline-offset:1px}",
            ".sbdl-tt.tre::after,.sbtt-dang.tre::after{content:'';position:absolute;top:3px;right:3px;width:9px;height:9px;border-radius:50%;background:var(--danger-color,#dc3545);border:1.5px solid var(--bg-card,#fff)}",
            ".sbtt-dang{display:none;position:sticky;left:0;z-index:2;flex:0 0 auto;align-items:center;gap:8px;max-width:240px;min-height:41px;margin:0 6px 0 0;padding:0 14px 0 12px;border:1px solid var(--primary-color,#1769aa);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--primary-color,#1769aa);font-size:14px;cursor:pointer}",
            ".sbtt-dang b{min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.sbtt-dang i{font-size:17px;flex:0 0 auto}",
            "section.sbcl.sbcl-thu .sbtt-dang{display:inline-flex}",
            ".sbtt-nen{position:fixed;inset:0;z-index:1065;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}",
            ".sbtt-hop{width:min(820px,100%);max-height:100%;display:flex;flex-direction:column;background:var(--bg-card,#fff);color:var(--text-color,#333);border-radius:var(--sb-bo-khung,10px);box-shadow:0 18px 48px rgba(15,23,42,.28);overflow:hidden}",
            ".sbtt-hopdau{flex:0 0 auto;display:flex;align-items:center;justify-content:space-between;min-height:var(--sb-cao-thanh,62px);padding:0 10px 0 16px;border-bottom:1px solid var(--border-color,#e2e7ee);font-size:16px}",
            ".sbtt-hopx{width:var(--sb-nut,41px);height:var(--sb-nut,41px);border:0;border-radius:var(--sb-bo-o,8px);background:transparent;color:inherit;font-size:18px;cursor:pointer}.sbtt-hopx:hover{background:var(--border-color,#eef1f5)}",
            ".sbtt-hopthan{overflow:auto;padding:8px 6px 12px}",
            ".sbtt-hop .sbtt{position:relative;background:transparent;border:0}.sbtt-hop .sbtt-chinh{gap:10px}.sbtt-hop .sbtt-gon[hidden]{display:none!important}",
            ".sbtt-hop .sbtt-d1{align-items:flex-start}.sbtt-hop .sbtt-ten{white-space:normal}",
            ".sbtt-hop .sbtt-vt button,.sbtt-hop .sbtt-vtf button,.sbtt-hop .sbtt-vtf input{min-height:var(--sb-nut,41px)}",
            "@media (max-width:767.98px){.sbtt-dang{display:inline-flex;max-width:170px}.sbdl-tt{top:4px;right:80px;width:40px;height:40px}section.sbcl .sbdl-the:not(.sbdl-tatca){padding-right:122px}",
            ".sbtt-nen{padding:0}.sbtt-hop{width:100%;height:100%;border-radius:0}.sbtt-hop .sbtt:not(.gon)>.sbtt-phai{position:static;margin-top:12px}.sbtt-hop .sbtt:not(.gon) .sbtt-d1,.sbtt-hop .sbtt:not(.gon) .sbtt-vt{padding-right:0}.sbtt-hop .sbtt-d1{flex-direction:column}}"
        ].join("");
        w.document.head.appendChild(s);
    }
    function theTomTatHtml(x) {
        var t = nhanTT(x), id = String(x.Id).toLowerCase();
        var tg = x.ThoiGian, td = x.TienDo, mau = t[0];
        var tv = (x.ThanhVien || []).map(function (m) { return avt(m.Ten, m.Anh); }).join("");
        var them = Math.max(0, (x.SoNguoi || 0) - (x.ThanhVien || []).length);
        var han = "";
        if (x.KetThuc) {
            var gap = x.ConNgay != null && x.ConNgay <= 5;
            han = "<span class='sbtt-chip sbtt-han" + (gap ? " gap" : "") + "' title='" + esc("Bắt đầu " + (ngayVN(x.BatDau) || "—") + " · kết thúc " + ngayVN(x.KetThuc)) + "'><i class='fa fa-flag-checkered'></i>" +
                (x.ConNgay < 0 ? "Quá hạn " + (-x.ConNgay) + " ngày" : x.ConNgay === 0 ? "Hết hạn hôm nay" : "Còn " + x.ConNgay + " ngày") + " · " + ngayVN(x.KetThuc) + "</span>";
        } else han = "<span class='sbtt-chip' title='Dự án chưa nhập ngày kết thúc'><i class='fa fa-flag-checkered'></i>Chưa có hạn</span>";
        var sl;
        if (x.NguonTienDo === "SANLUONG") {
            sl = x.SanLuongDonVi ? so(x.SanLuong, 1) + " / " + so(x.SanLuongMucTieu, 1) + " " + esc(x.SanLuongDonVi) : (x.SoViecDat || 0) + "/" + (x.SoViec || 0) + " việc đạt khối lượng";
            sl = "Sản lượng: " + sl;
        } else if (x.NguonTienDo === "BAOCAO") sl = "Theo báo cáo tiến độ";
        else sl = "Chưa có kế hoạch khối lượng";
        var chips = ["<span class='sbtt-chip' title='Công việc dự án chưa hoàn thành'><i class='fa fa-tasks'></i>" + (x.ViecMo || 0) + " việc đang mở</span>"];
        if (x.ViecQuaHan) chips.push("<span class='sbtt-chip do' title='Công việc quá hạn dự kiến'><i class='fa fa-exclamation-triangle'></i>" + x.ViecQuaHan + " quá hạn</span>");
        if (x.XemTien) chips.push(x.ChiPhiPct != null
            ? "<span class='sbtt-chip" + (x.ChiPhiPct > 100 ? " do" : "") + "' title='" + esc("Đã chi " + so(x.DaChi) + " / kế hoạch " + so(x.NganSach) + " đ") + "'><i class='fa fa-coins'></i>Chi phí " + so(x.ChiPhiPct, 1) + "% kế hoạch</span>"
            : "<span class='sbtt-chip' title='Chưa có kế hoạch chi phí để so'><i class='fa fa-coins'></i>Chi phí: chưa có kế hoạch</span>");
        var qr = (w.SBChamNhanh && w.SBChamNhanh.qrNho) ? w.SBChamNhanh.qrNho(x.Id) : "";
        return "<div class='sbtt-chinh'>" +
            "<div class='sbtt-d1'><span class='sbtt-bd " + mau + "'><i class='sbtt-cham " + mau + "'></i>" + t[1] + "</span>" +
            "<span class='sbtt-ten' title='" + esc((x.MaDuAn || "") + " — " + (x.TenDuAn || "")) + "'><b>" + esc(x.MaDuAn || "") + "</b><span>" + esc(x.TenDuAn || "") + "</span></span></div>" +
            "<div class='sbtt-vt' data-vtda='" + id + "'></div>" +   // 10/12/2026: định vị dự án (vẽ bởi veVt sau khi biết quyền)
            "<div class='sbtt-d2'>" + (x.ChuTri ? "<span class='sbtt-ng' title='Người chủ trì'>" + avt(x.ChuTri, x.ChuTriAnh) + "<b>" + esc(x.ChuTri) + "</b></span>" : "<span class='sbtt-chip' style='opacity:.7'><i class='fa fa-user-tie'></i>Chưa có chủ trì</span>") +
            "<span class='sbtt-ng' title='" + (x.SoNguoi || 0) + " người lao động đang tham gia'>" + (tv ? "<span class='sbtt-nhom'>" + tv + "</span>" : "<i class='fa fa-users' style='opacity:.7'></i>") + "<span class='" + (tv ? "sbtt-them" : "") + "'>" + (them ? "+" + them + " " : "") + (tv ? "" : (x.SoNguoi || 0) + " ") + "nhân sự</span></span>" + han + "</div>" +
            "<div class='sbtt-d3' title='" + esc(x.NguonTienDo === "SANLUONG" ? "Tiến độ theo sản lượng chấm công so với khối lượng kế hoạch (trọng số theo giá trị)" : "") + "'>" +
            "<div class='sbtt-o'><div class='sbtt-o1'><span class='nh'>" + sl + "</span><span class='gt'><b" + (td == null ? "" : " data-hu-so='" + td + "'") + ">" + (td == null ? "—" : so(td, 1) + "%") + "</b></span></div><span class='sbtt-bar'><i class='" + mau + "' style='width:" + (td == null ? 0 : Math.min(100, td)) + "%'></i></span></div>" +
            "<div class='sbtt-o'><div class='sbtt-o1'><span class='nh'>Thời gian đã qua</span><span class='gt'><b" + (tg == null ? "" : " data-hu-so='" + tg + "'") + ">" + (tg == null ? "—" : so(tg, 1) + "%") + "</b></span></div><span class='sbtt-bar tg'><i style='width:" + (tg == null ? 0 : tg) + "%'></i></span></div></div>" +
            "<div class='sbtt-d4'>" + chips.join("") + "</div>" +
            (x.CapNhatLuc ? "<div class='sbtt-d5'>Cập nhật " + esc(String(x.CapNhatLuc).slice(11, 16) + " " + ngayVN(String(x.CapNhatLuc).slice(0, 10))) + (x.CapNhatBoi ? " · " + esc(x.CapNhatBoi) : "") + "</div>" : "") +
            "</div><div class='sbtt-phai'>" + (w.SBDuAnAnh ? w.SBDuAnAnh.html(x.Id, x.MaDuAn, { sua: true, ten: x.TenDuAn }) : "") + (qr ? "<span class='sbtt-qr'>" + qr + "</span>" : "") +
            // 13/12/2026: «Báo cáo cuối ngày» (Báo cáo nhanh kỳ Ngày — số người theo buổi tự đếm, khối lượng chép hôm trước, Sao chép dán Zalo)
            "<a href='/XuLyCongViec/BaoCaoNhanh?duan=" + encodeURIComponent(x.Id) + "&loai=NGAY' title='Báo cáo cuối ngày' aria-label='Báo cáo cuối ngày' style='display:inline-grid;place-items:center;width:41px;height:41px;flex:0 0 41px;border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-o,8px);color:var(--primary-color);background:var(--bg-card,#fff)'><i class='far fa-file-alt' aria-hidden='true'></i></a>" +
            "<button type='button' class='sbtt-gon' title='Thu gọn / mở thẻ tóm tắt' aria-label='Thu gọn thẻ tóm tắt'><i class='fa fa-chevron-up'></i></button></div>";
    }
    /* ===== 10/12/2026 (chủ dự án «dưới tên dự án cho thông tin định vị, người chấm công thêm / cập nhật lại tại đây»):
       dòng «📍 Đã định vị · bán kính … · Xem bản đồ · Cập nhật» / «📍 Chưa định vị · Đặt vị trí tại đây» ngay dưới tên ở thẻ tóm tắt.
       Lấy GPS máy → nhập bán kính → lệnh sẵn có «vitri» (sp_CL_CHAMNHANH → HT_VITRI_MACDINH). Nút chỉ hiện khi có quyền Cập nhật chấm công
       dự án (lệnh «duan», Quyen & 2); máy chủ vẫn kiểm. Chip «📍?» ở danh sách dự án bấm → chọn dự án + mở luôn khung đặt vị trí. */
    var _vtCho = null, _vtQ = null;
    function vtDa(id) { return (_ds || []).filter(function (x) { return String(x.Id).toLowerCase() === id; })[0] || null; }
    function vtQuyen(id) {
        // cùng nguồn quyền như nút cập nhật của Chấm công nhanh (lệnh «duan»: Quyen theo dự án, thiếu thì Quyen chung) — máy chủ vẫn kiểm lại
        if (!_vtQ) _vtQ = (w.SBChamNhanh && w.SBChamNhanh.duan ? w.SBChamNhanh.duan() : api("duan", {})).then(   // 13/12: dùng chung lệnh «duan» của sb-chamnhanh.js
            function (d) { return d || {}; }, function () { return {}; });
        return _vtQ.then(function (d) { var x = (d.DuAn || []).filter(function (z) { return String(z.Id).toLowerCase() === id; })[0]; return !!((((x ? x.Quyen : d.Quyen)) || 0) & 2); });
    }
    function veVt(host, id) {
        var o = host.querySelector(".sbtt-vt[data-vtda='" + id + "']"); if (!o) return;
        var x = vtDa(id) || {}, co = x.Lat != null && x.Lon != null;
        var chu = co ? "<span class='co'><i class='fa fa-map-marker-alt'></i> Đã định vị</span><span title='Chấm công ngoài bán kính vẫn ghi nhận, chỉ cảnh báo «xa công trường»'>bán kính " + (x.BanKinhM || 300) + " m</span>" +
                (x.DiaChi ? "<span>" + esc(x.DiaChi) + "</span>" : "") +
                "<a href='https://www.google.com/maps?q=" + encodeURIComponent(x.Lat + "," + x.Lon) + "' target='_blank' rel='noopener'><i class='fa fa-external-link-alt'></i> Xem bản đồ</a>"
            : "<span class='chua'><i class='fa fa-map-marker-alt'></i> Chưa định vị</span><span style='opacity:.75'>chấm công chưa cảnh báo xa / gần công trường</span>";
        o.innerHTML = chu;
        vtQuyen(id).then(function (q) {
            if (!q || !o.isConnected) return;
            o.insertAdjacentHTML("beforeend", "<button type='button' data-vtmo><i class='fa fa-crosshairs'></i> " + (co ? "Cập nhật vị trí" : "Đặt vị trí tại đây") + "</button>");
            o.querySelector("[data-vtmo]").onclick = function () { moVt(o, id); };
            if (_vtCho === id) { _vtCho = null; moVt(o, id); }
        });
    }
    function moVt(o, id) {
        // 17/12/2026 P1 «một lối đặt vị trí dự án»: cửa sổ chung (site.js SBBanDo.moViTriDuAn) — bản đồ, GPS, link, địa chỉ, điểm thi công phụ
        if (w.SBBanDo && w.SBBanDo.moViTriDuAn) {
            var x0 = vtDa(id) || {};
            return w.SBBanDo.moViTriDuAn(id, { ten: x0.TenDuAn || x0.MaDuAn, gpsNgay: x0.Lat == null, xong: function (r) {
                var d = vtDa(id); if (d) { d.Lat = r.Lat; d.Lon = r.Lon; d.BanKinhM = r.BanKinhM; }
                if (o.isConnected) veVt(o.closest(".sbtt") || w.document, id);
                w.document.querySelectorAll("[data-datvt='" + id + "']").forEach(function (c) { c.removeAttribute("data-datvt"); c.className = "sbdl-hh vt"; c.title = "Đã có vị trí công trường — bán kính " + r.BanKinhM + " m"; c.innerHTML = "<i class='fa fa-map-marker-alt'></i>"; });
            } });
        }
        var f = o.nextElementSibling && o.nextElementSibling.classList.contains("sbtt-vtf") ? o.nextElementSibling : null;
        if (f) { f.remove(); return; }
        var x = vtDa(id) || {};
        f = w.document.createElement("div"); f.className = "sbtt-vtf"; f.setAttribute("role", "group"); f.setAttribute("aria-label", "Đặt vị trí dự án");
        f.innerHTML = "<span data-tt><i class='fa fa-spinner fa-spin'></i> Đang lấy vị trí máy (cần cho phép định vị)…</span>" +
            "<label style='display:inline-flex;align-items:center;gap:6px;margin:0'>Bán kính <input type='number' min='50' max='5000' step='50' value='" + (x.BanKinhM || 300) + "' data-bk> m</label>" +
            "<button type='button' class='chinh' data-luu disabled><i class='fa fa-save'></i> Lưu vị trí</button><button type='button' data-x title='Đóng (Esc)'>✕ Huỷ</button>";
        o.parentNode.insertBefore(f, o.nextSibling);
        var tt = f.querySelector("[data-tt]"), luu = f.querySelector("[data-luu]"), bk = f.querySelector("[data-bk]"), g = null;
        function dong() { f.remove(); w.document.removeEventListener("keydown", phim, true); }
        function phim(e) { if (e.key === "Escape" && f.isConnected) { e.stopPropagation(); dong(); } }
        w.document.addEventListener("keydown", phim, true);
        f.querySelector("[data-x]").onclick = dong;
        if (!navigator.geolocation) { tt.innerHTML = "<span class='loi'>Trình duyệt không hỗ trợ định vị.</span>"; return; }
        navigator.geolocation.getCurrentPosition(function (p) {
            if (!f.isConnected) return; g = p.coords;
            tt.innerHTML = "<i class='fa fa-map-marker-alt'></i> Vị trí máy: " + g.latitude.toFixed(5) + ", " + g.longitude.toFixed(5) + " (±" + Math.round(g.accuracy) + " m)" +
                (g.accuracy > 100 ? " <span class='loi'>— sai số lớn, nên ra chỗ thoáng rồi thử lại</span>" : "");
            luu.disabled = false;
        }, function (e) {
            if (!f.isConnected) return;
            tt.innerHTML = "<span class='loi'>" + (e && e.code === 1 ? "Chưa cho phép định vị — bật quyền vị trí cho trang rồi thử lại." : "Không lấy được vị trí máy, thử lại.") + "</span>";
        }, { enableHighAccuracy: true, timeout: 15000, maximumAge: 0 });
        luu.onclick = function () {
            if (!g) return; luu.disabled = true;
            api("vitri", { DuAnId: id, Lat: g.latitude, Lon: g.longitude, DoChinhXacM: Math.round(g.accuracy), BanKinhM: parseInt(bk.value, 10) || 300 }).then(function (r) {
                var d = vtDa(id); if (d) { d.Lat = r.Lat; d.Lon = r.Lon; d.BanKinhM = r.BanKinhM; }
                dong(); veVt(o.closest(".sbtt") || w.document, id);
                w.document.querySelectorAll("[data-datvt='" + id + "']").forEach(function (c) { c.removeAttribute("data-datvt"); c.className = "sbdl-hh vt"; c.title = "Đã có vị trí công trường — bán kính " + r.BanKinhM + " m"; c.innerHTML = "<i class='fa fa-map-marker-alt'></i>"; });
            }, function (m) { luu.disabled = false; tt.innerHTML = "<span class='loi'>" + esc(typeof m === "string" ? m : "Không lưu được vị trí.") + "</span>"; });
        };
    }
    // chip «📍?» ở danh sách dự án: để click chọn dự án như thường, rồi mở khung đặt vị trí khi thẻ tóm tắt vẽ xong
    if (w.document) w.document.addEventListener("click", function (e) { var c = e.target.closest && e.target.closest("[data-datvt]"); if (c) _vtCho = c.getAttribute("data-datvt"); }, true);

    /* ===== 16/12/2026 (chủ dự án «ẩn toàn bộ thẻ tóm tắt để ưu tiên bảng chấm công, gắn icon nhỏ trong dự án để khi cần thì gọi popup»):
       màn Chấm công sản lượng (section.sbcl) KHÔNG còn thẻ tóm tắt ở cột phải. ⓘ trên từng thẻ dự án mở popup vẽ bằng chính theTomTat() —
       không đổi dự án đang chọn, số liệu chỉ tải khi mở. Cột dự án thu gọn / điện thoại: mã dự án đang chọn + ⓘ ghim đầu hàng tab sẵn có. Chấm đỏ = trễ hạn. */
    var MAN_TT = "section.sbcl";
    function treHan(id) { var x = _tt && _tt[id]; return !!x && x.TrangThai !== "Completed" && (x.TrangThai === "Delayed" || (x.ConNgay != null && x.ConNgay < 0)); }
    function chuNutTT(id, ma) {
        var x = _tt && _tt[id];
        return "Xem tóm tắt dự án " + (ma || "") + (treHan(id) ? " — " + (x.ConNgay != null && x.ConNgay < 0 ? "quá hạn " + (-x.ConNgay) + " ngày" : "trễ tiến độ") : "");
    }
    function nutTT(id, ma) {
        var t = esc(chuNutTT(id, ma));
        return "<button type='button' class='sbdl-tt" + (treHan(id) ? " tre" : "") + "' data-tomtat='" + esc(id) + "' title='" + t + "' aria-label='" + t + "' aria-haspopup='dialog'><i class='fas fa-info-circle' aria-hidden='true'></i></button>";
    }
    var _pop = null;
    function dongTomTat() {
        if (!_pop) return; var p = _pop; _pop = null; _vtCho = null;
        w.document.removeEventListener("keydown", p.phim, true); p.nen.remove();
        var m = p.mo && p.mo.isConnected ? p.mo : w.document.querySelector(MAN_TT + " [data-tomtat='" + p.id + "']");   // danh sách có thể đã vẽ lại
        if (m && m.offsetParent) try { m.focus({ preventScroll: true }); } catch (e) { }
    }
    function moTomTat(duAnId, datVt) {
        var id = String(duAnId || "").toLowerCase(); if (!id) return;
        var mo = w.document.activeElement; dongTomTat(); cssTT();
        var nen = w.document.createElement("div"); nen.className = "sbtt-nen";
        nen.innerHTML = "<div class='sbtt-hop' role='dialog' aria-modal='true' aria-label='Tóm tắt dự án'><div class='sbtt-hopdau'><b>Tóm tắt dự án</b>" +
            "<button type='button' class='sbtt-hopx' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div><div class='sbtt-hopthan'><div></div></div></div>";
        function phim(e) {
            if (e.key === "Tab") {   // giữ tiêu điểm trong popup
                if (w.document.querySelector(".cn-xem, .sbav-nen")) return;
                var f = Array.prototype.filter.call(nen.querySelectorAll("a[href],button:not([disabled]),input:not([disabled])"), function (z) { return z.offsetParent; }), a = w.document.activeElement;
                if (!f.length) return;
                if (!nen.contains(a) || a === (e.shiftKey ? f[0] : f[f.length - 1])) { e.preventDefault(); f[e.shiftKey ? f.length - 1 : 0].focus(); }
                return;
            }
            if (e.key !== "Escape") return;
            if (w.document.querySelector(".cn-xem, .sbav-nen") || nen.querySelector(".sbtt-vtf")) return;   // QR lớn / đổi ảnh / khung đặt vị trí đang mở → Esc đóng lớp đó trước
            e.preventDefault(); e.stopPropagation(); dongTomTat();
        }
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) { e.preventDefault(); dongTomTat(); } });
        nen.querySelector(".sbtt-hopx").onclick = dongTomTat;
        w.document.addEventListener("keydown", phim, true);
        w.document.body.appendChild(nen);
        _pop = { nen: nen, phim: phim, mo: mo, id: id };
        _vtCho = datVt ? id : null;
        theTomTat(nen.querySelector(".sbtt-hopthan > div"), id, true);
        nen.querySelector(".sbtt-hopx").focus({ preventScroll: true });
    }
    // dự án đang chọn (mã + ⓘ) ghim đầu hàng tab; CSS chỉ hiện khi cột dự án thu gọn hoặc trên điện thoại
    function veDangChon() {
        var hang = w.document.querySelector(MAN_TT + " .sbcc-tabs"); if (!hang) return;
        var id = String(w.sbclDuAnId ? w.sbclDuAnId() : "").toLowerCase(), x = id ? vtDa(id) : null, b = hang.querySelector(".sbtt-dang");
        if (!x) { if (b) b.remove(); return; }
        cssTT();
        if (!b) { b = w.document.createElement("button"); b.type = "button"; b.setAttribute("aria-haspopup", "dialog"); hang.insertBefore(b, hang.firstChild); }
        var t = chuNutTT(id, x.MaDuAn);
        b.className = "sbtt-dang" + (treHan(id) ? " tre" : ""); b.setAttribute("data-tomtat", id); b.title = "Đang chấm: " + (x.MaDuAn || "") + " — " + (x.TenDuAn || "") + ". " + t; b.setAttribute("aria-label", t);
        b.innerHTML = "<b>" + esc(x.MaDuAn || x.TenDuAn || "") + "</b><i class='fas fa-info-circle' aria-hidden='true'></i>";
    }
    if (w.document) {
        // bắt ở window (trước mọi bộ nghe của màn): ⓘ và chip «📍?» chỉ mở popup, không chọn / đổi dự án → không nạp lại bảng đang nhập
        function nutMo(e) { return e.target.closest && e.target.closest(MAN_TT) ? e.target.closest("[data-tomtat],[data-datvt]") : null; }
        // ô đang nhập dở: giữ nguyên tiêu điểm lúc nhấn — nếu không, ô rời → lưu → lớp «đang tải» che mất cú bấm (phải bấm 2 lần)
        w.addEventListener("mousedown", function (e) { if (nutMo(e)) e.preventDefault(); }, true);
        w.addEventListener("click", function (e) {
            var m = nutMo(e); if (!m) return;
            e.preventDefault(); e.stopPropagation();
            moTomTat(m.getAttribute("data-tomtat") || m.getAttribute("data-datvt"), m.hasAttribute("data-datvt"));
        }, true);
        $(w.document).on("sbdl:chon sbdl:san sbdl:tatca", function () { setTimeout(veDangChon, 0); });
    }

    /* ===== 16/12/2026 (chủ dự án «làm tiếp các đề xuất chưa sửa»): màn Chấm công sản lượng gọn để ưu tiên bảng — CHỈ trình bày.
       1) nhóm tab «Tổng hợp · Theo dõi · Thiết lập» → nút xổ xuống (tab gốc giữ nguyên trong hàng, chỉ ẩn; mục trong danh sách bấm hộ tab gốc nên quyền / liên kết ?cn= / ?nh= như cũ);
       2) thanh Kỳ một hàng: các nút ít dùng vào «⋯» (bấm hộ nút gốc);  3) kỳ một ngày chỉ một ô ngày; dải «Đang chấm công ngày» chỉ hiện khi KHÁC hôm nay hoặc Chủ nhật. */
    (function gonMan() {
        var D = w.document; if (!D) return;
        function cssGon() {
            if (D.getElementById("sbgm-css")) return;
            var s = D.createElement("style"), B = "html body #idpagebodywrapper section.sbcl"; s.id = "sbgm-css";
            s.textContent = [
                "html body .sbcl .sbcc-tabs.sbgm>.sbcc-nhom,html body .sbcl .sbcc-tabs.sbgm>.sbgm-nut~.sbcc-tab{display:none !important}",
                "html body .sbcl .sbcc-tabs.sbgm{align-items:stretch}html body .sbcl .sbcc-tabs.sbgm>.sbcc-tab,.sbgm-nut{min-height:41px}",
                ".sbgm-nut{flex:0 0 auto;display:inline-flex;align-items:center;gap:7px;min-width:max-content;padding:6px 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px 8px 0 0;background:var(--color-white,#fff);color:var(--font-color,#333);font-size:13px;font-weight:600;white-space:nowrap;cursor:pointer}",
                ".sbgm-nut[hidden]{display:none !important}.sbgm-nut .xo{font-size:11px;opacity:.7}.sbgm-nut:hover{color:var(--primary-color,#1769aa)}",
                ".sbgm-nut.on{color:var(--primary-color,#1769aa);border-bottom-color:var(--color-white,#fff);box-shadow:0 -2px 0 var(--primary-color,#1769aa) inset}",
                ".sbgm-nut:focus-visible,.sbgm-muc:focus-visible{outline:2px solid var(--primary-color,#1769aa);outline-offset:-2px}",
                ".sbgm-ds{position:fixed;z-index:1060;min-width:230px;max-width:calc(100vw - 16px);max-height:calc(100vh - 16px);overflow:auto;padding:6px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-khung,10px);background:var(--color-white,#fff);color:var(--font-color,#333);box-shadow:0 12px 32px rgba(15,23,42,.2)}",
                ".sbgm-muc{display:flex;align-items:center;gap:8px;width:100%;min-height:var(--sb-nut,41px);padding:0 12px;border:0;border-radius:var(--sb-bo-o,8px);background:transparent;color:inherit;font-size:14px;text-align:left;white-space:nowrap;cursor:pointer}",
                ".sbgm-muc:hover{background:var(--border-color,#eef1f5)}.sbgm-muc.on{color:var(--primary-color,#1769aa);font-weight:700}.sbgm-muc>i:first-child{flex:0 0 20px;margin:0 !important;text-align:center}",
                "html body .sbcl .sbcc-tabs.sbgm-chat>:is(.sbcc-tab,.sbgm-nut){padding-left:9px;padding-right:9px}html body .sbcl .sbcc-tabs.sbgm-chat>:is(.sbcc-tab,.sbgm-nut)>i:first-child{display:none}",
                ".sbgm-kq{display:flex;flex-direction:column;align-items:center;justify-content:center;gap:8px;min-height:413px;padding:32px 20px;text-align:center;border:1px dashed var(--border-color,#e2e7ee);border-radius:var(--sb-bo-khung,10px);background:var(--color-white,#fff);color:var(--font-color,#333)}",
                ".sbgm-kq>i{font-size:36px;color:var(--primary-color,#1769aa);opacity:.7}.sbgm-kq>b{font-size:16px}.sbgm-kq>p{max-width:520px;margin:0;opacity:.85}.sbgm-kq>.btn{min-height:var(--sb-nut,41px)}.sbgm-kq>.btn[hidden]{display:none !important}",
                // điện thoại: cột dự án thu thành một hàng
                ".sbgm-da{display:none}",
                "@media (max-width:767.98px),(max-width:950px) and (max-height:480px){html body .sbcl:not(.sbcl--chuachon)>.sbgm-da:not([hidden]){display:flex;align-items:stretch;width:100%;min-height:46px;margin:0 0 8px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--font-color,#333);flex:0 0 auto}" +
                    ".sbgm-da>button{border:0;background:transparent;color:inherit}.sbgm-da>.mo{flex:1 1 auto;min-width:0;display:flex;align-items:center;gap:10px;padding:4px 12px;text-align:left}.sbgm-da>.tt{position:relative;flex:0 0 46px;border-left:1px solid var(--border-color,#e2e7ee);font-size:18px;color:var(--primary-color,#1769aa)}.sbgm-da>.tt[hidden]{display:none}.sbgm-da>.tt.tre::after{content:'';position:absolute;top:6px;right:8px;width:9px;height:9px;border-radius:50%;background:var(--danger-color,#dc3545)}html body .sbcl.sbgm-coda .sbcc-tabs>.sbtt-dang{display:none}" +
                    ".sbgm-da>.mo>i{color:var(--primary-color,#1769aa)}.sbgm-da .ten{flex:1 1 auto;min-width:0}.sbgm-da :is(b,small){display:block;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.sbgm-da small{font-size:12px;opacity:.8}.sbgm-da .doi{flex:0 0 auto;font-weight:600;color:var(--primary-color,#1769aa)}" +
                    B + ".sbgm-dagon:not(.sbcl--chuachon) .shc>.shc-l{display:none !important}" + B + ".sbgm-coda:not(.sbcl--chuachon)[data-haicot] .shc>.shc-r>.shc-bd::before{display:none !important}}",
                // điện thoại xoay ngang: khung vốn khoá chiều cao theo màn (overflow hidden) → không xuống được tới bảng; cho cả màn cuộn
                "@media (min-width:768px) and (max-width:950px) and (max-height:480px){" + B + "{overflow-y:auto !important;-webkit-overflow-scrolling:touch}" +
                    B + ">.card," + B + " .shc," + B + " .shc>.shc-r," + B + " .shc>.shc-r>.shc-bd{height:auto !important;max-height:none !important;overflow:visible !important;flex-shrink:0 !important}" +
                    B + " .shc>.shc-l{height:413px !important}" + B + " .shc{align-items:flex-start !important}" + B + " .sbcl-kybar.sbgm-ky.sbgm-ky>[data-sb-kyloc]{flex-basis:80px !important;min-width:80px !important}}",
                // iPhone: Safari tự phóng to cả màn khi chạm ô nhập có chữ < 16px
                "@media (max-width:767.98px),(max-width:950px) and (max-height:480px){" + B + " :is(input:not([type=checkbox]):not([type=radio]),select,textarea)," + B + " .sbcl-kybar.sbgm-ky .sbcl-kytd .sb-ngayvi-w input.sb-ngayvi.k-input{font-size:16px !important}}",
                // dải gợi ý cách tính tiền: lớp .nd trùng theme.css (flex, không xuống dòng) → chữ tràn hai bên
                "html body .sbcl-goiy-o>span.nd.nd{display:block !important;white-space:normal !important;overflow:visible !important;height:auto !important;text-align:left}",
                "@media (max-width:389.98px){" + B + " .sbcl-kybar.sbgm-ky .sbcl-kytd .sb-ngayvi-w .k-select{display:none}" + B + " .sbcl-kybar.sbgm-ky .sbcl-kytd .sb-ngayvi-w .k-picker-wrap{padding-right:0 !important}}",
                // thanh Kỳ một hàng
                B + " .sbcl-kybar.sbgm-ky>:is(.sbcl-cctuan,#sbclNutMo,#sbclNutXuatMau,#sbclNutXuat,#sbclNutGon){display:none !important}",
                "@media (min-width:768px){" + B + " .sbcl-kybar.sbgm-ky{gap:6px !important;padding:4px 6px 0 !important;margin:0 0 4px !important}" +
                    B + " .sbcl-kybar.sbgm-ky>.btn," + B + " .sbcl-kybar.sbgm-ky>.sbcl-kytd>.btn{min-height:var(--sb-nut,41px) !important;height:var(--sb-nut,41px) !important;min-width:var(--sb-nut,41px) !important}" +
                    B + " .sbcl-kybar.sbgm-ky .sbcl-kytd :is(.k-picker-wrap,.k-input){height:39px !important;min-height:39px !important;line-height:37px}" +
                    B + " .sbcl-kybar.sbgm-ky .sbcl-kytd .sb-ngayvi-w{width:142px !important}" +
                    B + " .sbcl-kybar.sbgm-ky .sbkl-nut{min-height:35px !important;line-height:35px !important}" +
                    B + " .sbcl-kybar.sbgm-ky>[data-sb-kyloc]{flex:1 1 150px !important;min-width:150px !important;max-width:560px}" +
                    B + " .sbcl-kybar.sbgm-ky>.sbcl-gat{order:0 !important;margin:0 !important}" + B + " .sbcl-kybar.sbgm-ky>.sbgm-khac{order:2 !important}" + B + " .sbcl-kybar.sbgm-ky>.sb-phongto-nut{order:3 !important}" +
                    B + ":is(:not(.sbgm-1ngay),.sbcl--bm12) .sbcl-kybar.sbgm-ky>.sbcl-nhapnhanh :is(.sbcl-chu,.sb-cung){display:none !important}" + B + ":is(:not(.sbgm-1ngay),.sbcl--bm12) .sbcl-kybar.sbgm-ky>.sbcl-nhapnhanh>i{margin:0 !important}" +
                "}",
                "@media (min-width:768px){@container (max-width:880px){" + B + " .sbcl-kybar.sbgm-ky>.sbcl-nhapnhanh :is(.sbcl-chu,.sb-cung){display:none !important}" + B + " .sbcl-kybar.sbgm-ky>.sbcl-nhapnhanh>i{margin:0 !important}}@container (max-width:660px){" + B + " .sbcl-kybar.sbgm-ky>[data-sb-kyloc]{flex-basis:96px !important;min-width:96px !important}}}",
                "@media (max-width:767.98px){" + B + " .sbcl-kybar.sbgm-ky>.sb-phongto-nut{order:2 !important}" + B + " .sbcl-kybar.sbgm-ky>.sbgm-khac{order:3 !important}" + B + " .sbcl-kybar.sbgm-ky>.sbcl-gat{order:4 !important}" + B + " .sbcl-kybar.sbgm-ky>.sbcl-kytd{order:5 !important}}",
                B + " #gridChamCong.k-grid tbody>tr.k-grouping-row>td{background:color-mix(in srgb,var(--primary-color,#1769aa) 5%,var(--color-white,#fff)) !important}",   // theme tối: dòng tên người hết nền trắng; theme sáng như cũ
                B + " .sbcl-kybar.sbgm-ky>.sbcl-b12them{display:none !important}",
                B + ".sbgm-1ngay .sbcl-kytd>.sbgm-den{display:none !important}",
                B + " #sbclNgayNhap.homnay:not(.sbcl-cn){display:none !important}",
                // ---- 16/12/2026 (chủ dự án «nút bị rớt xuống», «rõ dự án đang chọn», «tiết kiệm khoảng trống», «số tổng hợp nhỏ lại») ----
                // dự án đang chọn: nền đậm hơn + vạch trái + nhãn «Đang chọn»
                B + " .sbdl-the.on.on{border-color:var(--primary-color,#1769aa) !important;background:color-mix(in srgb,var(--primary-color,#1769aa) 16%,var(--color-white,#fff)) !important;box-shadow:inset 5px 0 0 var(--primary-color,#1769aa),inset 0 0 0 1px var(--primary-color,#1769aa) !important;padding-left:14px !important}" +
                    B + " .sbdl-the:not(.on){background:var(--color-white,#fff) !important;box-shadow:none !important}" + B + " .sbdl-the:not(.on)>b{color:var(--font-color,#333) !important;font-weight:600}" +
                    B + " .sbdl-the.on>b{color:var(--primary-color,#1769aa) !important;font-weight:800}" +
                    B + " .sbdl-the.on>.hh::before{content:'✓ Đang chọn';order:-1;align-self:center;padding:1px 7px;border-radius:99px;background:var(--primary-color,#1769aa);color:var(--color-white,#fff);font-size:11px;font-weight:700;line-height:1.5;white-space:nowrap}" + B + " .sbdl-the.on>.hh{flex-wrap:nowrap}",
                // chọn khoảng ngày ở màn 1280–1440: gạt chỉ còn biểu tượng, ô ngày hẹp lại → vẫn một hàng
                "@media (min-width:768px){@container (max-width:1080px){" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky>.sbcl-gat.sbcl-gat>button{font-size:0 !important;min-width:41px !important;flex:0 0 auto !important;padding:0 10px !important;gap:0}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky>.sbcl-gat.sbcl-gat>button>i{font-size:14px !important;margin:0 !important}" +
                    B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky>[data-sb-kyloc]{flex-basis:96px !important;min-width:96px !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky .sbcl-kytd .sb-ngayvi-w{width:128px !important}}}",
                // ≤ 700px (màn 1280 còn menu trái): ô ngày gọn nữa; ≤ 640px (máy tính bảng): lọc nhanh + nút một hàng, khoảng ngày một hàng
                "@media (min-width:768px){@container (max-width:700px){" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd .sb-ngayvi-w.sb-ngayvi-w{width:121px !important;min-width:0 !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky>.sbcl-kytd{gap:3px !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd .sb-ngayvi-w .k-picker-wrap{padding-right:26px !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd>*{margin:0 !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd .sb-ngayvi-w .k-input{width:100% !important;min-width:0 !important;padding:0 0 0 6px !important;text-indent:0 !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd .sb-ngayvi-w .k-select{width:26px !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd>.sbgm-den:not(.sb-ngayvi-w){display:none !important}}@container (max-width:640px){" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky>.sbcl-kytd{order:5 !important;flex:1 1 100% !important;min-width:0 !important;max-width:420px}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd .sb-ngayvi-w.sb-ngayvi-w{width:auto !important;flex:1 1 0 !important}}}",
                // hàng «Danh sách ngày | Bảng tháng» chỉ của tab Điểm danh; gạt Sản lượng | Bảng công chi tiết chỉ của tab Quản lý sản lượng
                B + ":not([data-sbgm-tab=dd]) #sbclDdChe{display:none !important}" + B + "[data-sbgm-tab]:not([data-sbgm-tab=sl]) .sbcl-kybar.sbgm-ky>.sbcl-gat.sbcl-gat{display:none !important}" + B + " #sbclDdChe{margin:0 0 4px !important}",
                // số tổng hợp: số + nhãn cùng một dòng, ô tự co theo chữ
                B + " :is(.cn-kpi,.sct-the,.hn-o,.bc-tong,.dct-4,.dct-o){display:flex !important;flex-wrap:wrap !important;gap:6px !important;margin-bottom:8px !important}" +
                    B + " :is(.cn-kpi,.sct-the,.hn-o,.bc-tong,.dct-4,.dct-o)>*{display:flex !important;flex-direction:row !important;flex-wrap:wrap;align-items:center !important;justify-content:flex-start;align-content:center;gap:0 6px !important;flex:1 1 auto !important;width:auto !important;min-width:0 !important;min-height:34px !important;height:auto !important;padding:3px 10px !important;text-align:left}" +
                    B + " :is(.cn-kpi,.sct-the,.hn-o,.bc-tong,.dct-4,.dct-o)>*>b{font-size:15px !important;line-height:1.3 !important;margin:0 !important;width:auto !important}" +
                    B + " :is(.cn-kpi,.sct-the,.hn-o,.bc-tong,.dct-4,.dct-o)>*>:is(small,span){font-size:12px !important;line-height:1.3 !important;margin:0 !important;width:auto !important}",
                // máy tính: ô số rộng vừa chữ; hàng nút cuối một hàng
                "@media (min-width:768px){" + B + " :is(.cn-kpi,.sct-the,.hn-o,.bc-tong)>*{flex:0 1 auto !important}" +
                    B + " .cn-chan.deu{padding:4px 10px !important}" + B + " .cn-chan.deu>.dem{flex:1 1 150px !important;font-size:12px}" + B + " .cn-chan.deu>.cn-nut{flex:0 1 auto !important;white-space:nowrap;padding:0 10px !important}" +
                    B + " .cn-ng.gon>.t{display:flex;flex-wrap:wrap;gap:0 8px}" + B + " .cn-ng.gon>.t>b{flex:1 1 100%}" + B + " .cn-ng.gon>.t>small{flex:0 1 auto;width:auto !important}}",
                // Điểm danh: ô Ca và ô tìm chung một hàng; số đếm nhỏ lại
                B + "[data-sbgm-tab=dd] .cn.cn-nhung{display:grid !important;grid-template-columns:minmax(0,2fr) minmax(0,3fr);grid-template-rows:auto auto minmax(0,1fr) auto}" +
                    B + "[data-sbgm-tab=dd] .cn.cn-nhung>.cn-loc{grid-area:1/1;display:block;padding:4px 0 4px 8px !important}" + B + "[data-sbgm-tab=dd] .cn.cn-nhung>.cn-loc select{width:100%}" + B + "[data-sbgm-tab=dd] .cn.cn-nhung>.cn-tim{grid-area:1/2;padding:4px 8px !important}" +
                    B + "[data-sbgm-tab=dd] .cn.cn-nhung>.cn-gps{grid-area:2/1/3/3}" + B + "[data-sbgm-tab=dd] .cn.cn-nhung>.cn-than{grid-area:3/1/4/3}" + B + "[data-sbgm-tab=dd] .cn.cn-nhung>.cn-chan{grid-area:4/1/5/3}" +
                    B + " .cn-tong>span{font-size:12px;padding:0 7px !important}",
                // nút «Vào / Ra» bị quy tắc nền chung của table / button đè → chữ trắng trên nền trắng (mọi cỡ màn)
                B + " .cn .cn-1.cn-vr.vao{background:var(--primary-color,#1769aa) !important;color:var(--color-white,#fff) !important}",
                "@media (max-width:359.98px){" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd .sb-ngayvi-w.sb-ngayvi-w .k-input.k-input{font-size:13px !important;padding-left:3px !important;letter-spacing:-.2px}}",
                // ô trạng thái: pha với nền theme thay cho trắng cứng → theme tối đọc được, theme sáng như cũ
                "@media (max-width:359.98px){" + B + ".sbgm-1ngay .sbcl-kybar.sbgm-ky.sbgm-ky{column-gap:3px !important}" + B + ".sbgm-1ngay .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd .sb-ngayvi-w.sb-ngayvi-w .k-input.k-input{font-size:13px !important;padding:0 !important;text-indent:0 !important;letter-spacing:-.2px;text-align:center}}" +   // 16/12: có nút ⚡ thì ô ngày máy 320px bị cắt
                B + " .sbcl-th-het{font-size:13px !important;white-space:normal !important;text-align:left;min-width:0 !important;max-width:100%;height:auto !important;min-height:41px}" +   // 16/12: dòng «Hiện cả … dự án» chữ to, tràn ở máy 320px
                B + " .cn-tt.CM{background:color-mix(in srgb,var(--success-color,#1f9d55) 14%,var(--color-white,#fff)) !important}" + B + " .cn-tt.V{background:color-mix(in srgb,var(--danger-color,#c0392b) 12%,var(--color-white,#fff)) !important}" + B + " .cn-tt.P{background:color-mix(in srgb,var(--warning-color,#d9822b) 14%,var(--color-white,#fff)) !important}" + B + " .cn-tt.NN{background:color-mix(in srgb,var(--primary-color,#3166b3) 12%,var(--color-white,#fff)) !important}" + B + " .cn-tt.M{background:color-mix(in srgb,var(--warning-color,#d9822b) 22%,var(--color-white,#fff)) !important}",
                // máy tính bảng: tên một hàng riêng, nút hàng dưới (trước bị bóp còn «Anh …»)
                "@media (min-width:768px) and (max-width:1099.98px){" + B + " .cn-ng.gon{flex-wrap:wrap;gap:4px 6px;min-height:0}" + B + " .cn-ng.gon>.t{flex:1 1 calc(100% - 40px) !important;align-items:baseline}" + B + " .cn-ng.gon>.t>b{flex:0 1 auto;max-width:100%}" + B + " .cn-ng.gon>button{flex:1 1 auto !important}" + B + " .cn-ng.gon.ly>.cn-ly{flex:1 1 100%}}",
                // điện thoại
                "@media (max-width:767.98px){" +
                    // thanh Kỳ: ngày + ⚡ + phóng to + ⋯ chung một hàng
                    B + ".sbgm-1ngay .sbcl-kybar.sbgm-ky.sbgm-ky>.sbcl-kytd{order:1 !important;flex:1 1 0 !important;width:auto !important;min-width:0 !important}" +
                    B + ".sbgm-1ngay .sbcl-kybar.sbgm-ky.sbgm-ky>:is(.sbcl-nhapnhanh,.sb-phongto-nut,.sbgm-khac){flex:0 0 41px !important;width:41px !important;min-width:41px !important;padding:0 !important;justify-content:center}" +
                    B + ".sbgm-1ngay .sbcl-kybar.sbgm-ky>.sbcl-nhapnhanh{order:2 !important}" + B + ".sbgm-1ngay .sbcl-kybar.sbgm-ky>.sbcl-nhapnhanh :is(.sbcl-chu,.sb-cung){display:none !important}" + B + ".sbgm-1ngay .sbcl-kybar.sbgm-ky>.sbcl-nhapnhanh>i{margin:0 !important}" +
                    B + " .sbcl-kybar.sbgm-ky{gap:6px !important}" +
                    // chọn khoảng ngày: gạt thành biểu tượng, chung hàng với ⚡ ⤢ ⋯; hai ô ngày một hàng, không cắt chữ
                    B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky>:is(.sbcl-nhapnhanh,.sb-phongto-nut,.sbgm-khac){flex:1 1 41px !important;width:auto !important;min-width:41px !important;padding:0 !important;justify-content:center}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky>.sbcl-nhapnhanh :is(.sbcl-chu,.sb-cung){display:none !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky>.sbcl-nhapnhanh>i{margin:0 !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky>.sbcl-gat.sbcl-gat{order:1 !important;flex:2 1 96px !important;width:auto !important;min-width:0 !important;margin:0 !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky>.sbcl-gat.sbcl-gat>button{font-size:0 !important;min-width:41px !important;padding:0 !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky>.sbcl-gat.sbcl-gat>button>i{font-size:15px !important;margin:0 !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky>.sbcl-kytd{gap:4px !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd>.sbgm-den:not(.sb-ngayvi-w){display:none !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd .sb-ngayvi-w{flex:1 1 0 !important;width:auto !important;min-width:0 !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd .sb-ngayvi-w .k-picker-wrap{padding-right:26px !important}" + B + ":not(.sbgm-1ngay) .sbcl-kybar.sbgm-ky.sbgm-ky .sbcl-kytd .sb-ngayvi-w .k-input{width:100% !important;min-width:0 !important;padding:0 0 0 7px !important;text-indent:0 !important}" +
                    // điểm danh: tên một hàng riêng, nút xuống hàng dưới; bộ lọc gộp hàng, cuộn ngang
                    B + " .cn-ng.gon{flex-wrap:wrap;gap:4px 6px;padding:6px 8px;min-height:0}" + B + " .cn-ng.gon>.t{flex:1 1 calc(100% - 40px) !important;display:flex;flex-wrap:wrap;align-items:baseline;gap:0 8px}" + B + " .cn-ng.gon>.t>b{flex:0 1 auto;max-width:100%}" + B + " .cn-ng.gon>.t>small{flex:0 1 auto;width:auto !important}" +
                    B + " .cn-ng.gon>button{flex:1 1 auto !important}" + B + " .cn-ng.gon.ly>.cn-ly{flex:1 1 100%}" +
                    B + " .cn-than.dd-gon>.cn-khoi{flex:0 0 auto;max-width:60%;margin-right:6px}" + B + " .cn-than.dd-gon>.cn-to{flex:1 1 0 !important;min-width:0 !important;width:auto !important}" +
                    B + " .cn-than.dd-gon>:is(.cn-khoi,.cn-to,.cn-tong,.cn-ddloc){flex-wrap:nowrap !important;overflow-x:auto;scrollbar-width:none;padding-bottom:4px !important;gap:6px}" + B + " .cn-than.dd-gon>:is(.cn-khoi,.cn-to,.cn-tong,.cn-ddloc)>*{flex:0 0 auto}" +
                    B + " .cn-than.dd-gon>.cn-to{border-left:2px solid var(--border-color,#e2e7ee);padding-left:6px}" + B + " .cn-chan.deu.nam>.cn-nut{min-height:41px !important}" + B + " .cn-goivuot{font-size:12px;line-height:1.3;padding:0 2px 4px !important}" +
                    B + " .cn-chan.deu{padding:4px 8px !important;gap:6px !important}" + B + " .cn-chan.deu>.dem{font-size:12px;line-height:1.3}" +
                    B + " :is(.cn-kpi,.sct-the,.hn-o,.bc-tong,.dct-4,.dct-o)>*{min-height:36px !important;padding:3px 8px !important}" +
                    B + " .sct-the>.canh{order:-1}" +
                    B + " .sct-chan{flex-wrap:nowrap !important;gap:6px !important;padding-top:4px !important;padding-bottom:4px !important}" + B + " .sct-chan>.sct-tt{flex:1 1 0;min-width:0;font-size:12px;line-height:1.3;white-space:normal}" + B + " .sct-chan>span:empty{display:none}" + B + " .sct-chan>button{flex:0 0 auto}" +
                    // Hôm nay (NV công ty): ngày + ca + tải lại chung một hàng
                    B + " .hn-dau{gap:6px !important}" + B + " .hn-dau>b{flex:1 1 100%}" + B + " .hn-dau>.sb-ngayvi-w{flex:1 1 120px !important;width:auto !important;min-width:0 !important}" + B + " .hn-dau>select.hn-ca{flex:1 1 100px !important;width:auto !important;min-width:0 !important}" +
                    // Theo tổ: bỏ tiêu đề trùng tab + ô ngày → số tổng và nút cùng một hàng
                    B + " .sct-dau{gap:6px !important;align-items:center}" + B + " .sct-dau>h4{display:none}" + B + " .sct-dau>.sct-gc{flex:1 1 0 !important;min-width:0;width:auto !important;white-space:normal !important;line-height:1.3}" + B + " .sct-dau>span:empty{display:none}" +
                    // Dự án của tôi: nút lùi + ảnh dự án trùng hàng «Đổi» ở trên → nhường chỗ cho tên
                    B + ".sbgm-coda .dct-nhung .dct-tieude>:is(.lui,.sbav-da){display:none !important}" + B + " .dct-nhung .dct-tieude>h4{flex:1 1 0 !important;min-width:0}" +
                    // Bảng công NV: nút rộng theo chữ, xếp sát
                    B + " .bc-dau{gap:6px !important}" + B + " .bc-dau>b:first-child{display:none}" + B + " .bc-dau>.bc-che{flex:0 0 auto}" + B + " .bc-dau>.bc-che>button{padding:0 8px !important;font-size:13px}" + B + " .bc-dau>.sb-ngayvi-w{flex:1 1 110px !important;width:auto !important;min-width:0 !important}" +
                    B + " .bc-dau>.cn-nut{flex:1 1 auto !important;width:auto !important;min-width:0 !important;padding:0 8px !important;font-size:12.5px !important;gap:5px !important}" +
                "}"
            ].join("");
            D.head.appendChild(s);
        }
        function hien(e) { return !!e && e.style.display !== "none" && !e.hidden && !e.classList.contains("sb-an-khongquyen"); }
        function chuNut(t) { var c = t.cloneNode(true); c.querySelectorAll(".sb-cung,i,[hidden]").forEach(function (z) { z.remove(); }); return c.textContent.replace(/\s+/g, " ").trim(); }
        function icon(t) { var i = t.querySelector("i"); return "<i class='" + esc(i ? i.className.replace(/\bmr-1\b/, "") : "far fa-circle") + "' aria-hidden='true'></i>"; }

        // ---- danh sách xổ xuống dùng chung: muc = [{html, on, chay}] ----
        var mo = null;
        function dong(traVe) { if (!mo) return; var m = mo; mo = null; m.hop.remove(); m.nut.setAttribute("aria-expanded", "false"); if (traVe && m.nut.isConnected) m.nut.focus({ preventScroll: true }); }
        function xo(nut, muc, nhan) {
            if (mo && mo.nut === nut) return dong(true);
            dong(); cssGon(); if (!muc.length) return;
            var h = D.createElement("div"); h.className = "sbgm-ds"; h.setAttribute("role", "menu"); h.setAttribute("aria-label", nhan);
            muc.forEach(function (m) {
                var b = D.createElement("button"); b.type = "button"; b.className = "sbgm-muc" + (m.on ? " on" : ""); b.setAttribute("role", "menuitem"); b.innerHTML = m.html; if (m.title) b.title = m.title;
                b.onclick = function () { dong(true); m.chay(); }; h.appendChild(b);
            });
            D.body.appendChild(h); mo = { hop: h, nut: nut }; nut.setAttribute("aria-expanded", "true");
            var r = nut.getBoundingClientRect(), k = h.getBoundingClientRect();
            h.style.left = Math.max(8, Math.min(r.left, w.innerWidth - k.width - 8)) + "px";
            h.style.top = Math.max(8, r.bottom + 4 + k.height > w.innerHeight - 8 ? r.top - k.height - 4 : r.bottom + 4) + "px";
            (h.querySelector(".on") || h.firstChild).focus({ preventScroll: true });
        }
        D.addEventListener("mousedown", function (e) { if (mo && !mo.hop.contains(e.target) && !mo.nut.contains(e.target)) dong(); }, true);
        D.addEventListener("keydown", function (e) {
            if (!mo) return;
            if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); dong(true); return; }
            if (e.key === "Tab") { dong(true); return; }
            if (!/^(ArrowDown|ArrowUp|Home|End)$/.test(e.key)) return;
            e.preventDefault(); e.stopPropagation();
            var ds = [].slice.call(mo.hop.children), i = ds.indexOf(D.activeElement), n = ds.length;
            ds[e.key === "Home" ? 0 : e.key === "End" ? n - 1 : (i + (e.key === "ArrowDown" ? 1 : n - 1) + (i < 0 && e.key === "ArrowUp" ? 1 : 0)) % n].focus();
        }, true);
        w.addEventListener("resize", function () { dong(); });

        // ---- 1) nhóm tab ----
        var NHOM_IC = { "Tổng hợp": "fas fa-layer-group", "Theo dõi": "fas fa-eye", "Thiết lập": "fas fa-cog" };
        function dat(e, ten, v) { if (e.getAttribute(ten) !== v) e.setAttribute(ten, v); }
        function tabCua(nhan) { var l = [], e = nhan.nextElementSibling; while (e && !e.classList.contains("sbcc-nhom")) { if (e.classList.contains("sbcc-tab") && hien(e)) l.push(e); e = e.nextElementSibling; } return l; }
        function veNhom(hang) {
            var doi = false;
            [].slice.call(hang.querySelectorAll(".sbcc-nhom")).slice(1).forEach(function (nhan) {
                var b = nhan.nextElementSibling, ten = nhan.textContent.trim();
                if (!b || !b.classList.contains("sbgm-nut")) {
                    b = D.createElement("button"); b.type = "button"; b.className = "sbgm-nut"; b.title = nhan.title; hang.insertBefore(b, nhan.nextSibling);
                    b.onclick = function () {
                        var l = tabCua(nhan); if (l.length === 1) { dong(); l[0].click(); return; }
                        xo(b, l.map(function (t) { return { html: icon(t) + "<span>" + esc(chuNut(t)) + "</span>", title: t.title, on: t.classList.contains("on"), chay: function () { t.click(); } }; }), ten);
                    };
                }
                var l = tabCua(nhan), dang = l.filter(function (t) { return t.classList.contains("on"); })[0], mot = l.length === 1 ? l[0] : null;
                var html = mot ? icon(mot) + "<span>" + esc(chuNut(mot)) + "</span>"
                    : (dang ? icon(dang) : "<i class='" + (NHOM_IC[ten] || "fas fa-bars") + "' aria-hidden='true'></i>") + "<span>" + esc(dang ? chuNut(dang) : ten) + "</span><i class='fas fa-chevron-down xo' aria-hidden='true'></i>";
                if (b.__html !== html) { b.__html = html; b.innerHTML = html; doi = true; }
                if (b.hidden !== !l.length) b.hidden = !l.length;
                if (b.classList.contains("on") !== !!dang) b.classList.toggle("on", !!dang);
                if (mot) { if (b.hasAttribute("aria-haspopup")) { b.removeAttribute("aria-haspopup"); b.removeAttribute("aria-expanded"); } }
                else { dat(b, "aria-haspopup", "menu"); if (!b.hasAttribute("aria-expanded")) b.setAttribute("aria-expanded", "false"); }
                dat(b, "aria-label", mot ? chuNut(mot) : ten + (dang ? ": đang mở " + chuNut(dang) : ""));
            });
            if (!hang.classList.contains("sbgm")) hang.classList.add("sbgm");
            if (doi) hang.classList.remove("sbgm-chat");   // nhãn đổi độ dài → đo lại
            vuaHang(hang);
            // tab đang mở → CSS biết hàng nút nào thuộc tab nào
            var tb = hang.querySelector(".sbcc-tab.on"), sc = hang.closest("section.sbcl"); if (tb && sc) dat(sc, "data-sbgm-tab", tb.getAttribute("data-cn") || tb.getAttribute("data-to") && "to-" + tb.getAttribute("data-to") || tb.getAttribute("data-nh") || tb.getAttribute("data-cctab") || "");
            // hàng tab phải cuộn ngang (điện thoại): tab / nhóm đang mở luôn nằm trong tầm nhìn
            var dm = [].slice.call(hang.querySelectorAll(".sbcc-tab.on,.sbgm-nut.on")).filter(function (e) { return e.offsetParent; })[0];
            if (dm && hang.__dm !== dm.textContent && hang.scrollWidth > hang.clientWidth + 1) {
                var a = dm.getBoundingClientRect(), h = hang.getBoundingClientRect(); hang.__dm = dm.textContent;
                hang.scrollLeft += a.left - h.left - Math.max(0, (hang.clientWidth - a.width) / 2);
            }
        }
        // hàng tab thiếu chỗ (menu trái đang mở, màn nhỏ) → bỏ biểu tượng, bớt đệm để khỏi bị cắt; vẫn thiếu thì cuộn ngang như cũ
        function vuaHang(hang) {
            var chat = hang.classList.contains("sbgm-chat"), rong = hang.clientWidth; if (!rong) return;
            if (!chat && hang.scrollWidth > rong + 1) { hang.__can = hang.scrollWidth; hang.classList.add("sbgm-chat"); }
            else if (chat && rong >= (hang.__can || 0)) hang.classList.remove("sbgm-chat");
        }

        // ---- 2) thanh Kỳ: «⋯» ----
        var tuyChon = false;   // người dùng muốn khoảng ngày tự chọn → giữ cả hai ô dù đang cùng một ngày
        function mucKhac(sec, ky) {
            var m = [], g = function (chon, chu, on) { var e = ky.querySelector(chon); if (hien(e)) m.push({ html: icon(e) + "<span>" + esc(chu) + "</span>", title: e.title, on: on, chay: function () { e.click(); } }); };
            g("#sbclNutXuat", "Xuất Excel"); g("#sbclNutXuatMau", "Xuất theo mẫu"); g("#sbclNutMo", "Mở / gọn các dòng theo người");
            if (w.innerWidth >= 768) g("#sbclNutGon", sec.classList.contains("sbcl-gon") ? "Trình bày thoáng" : "Trình bày gọn");
            if (sec.classList.contains("sbgm-1ngay")) m.push({ html: "<i class='fas fa-calendar-week' aria-hidden='true'></i><span>Chọn khoảng ngày</span>", title: "Hiện thêm ô «Đến ngày»", chay: function () { tuyChon = true; motNgay(sec); var o = ky.querySelector(".sb-ngayvi-w.sbgm-den input"); if (o) o.focus(); } });
            g(".sbcl-cctuan", "Chấm công theo tuần");
            var so = D.querySelector("#sbccBm12Host .b12-them");   // «Bảng công chi tiết»: menu riêng của sổ mở từ cùng nút này, khỏi có hai nút «⋯»
            if (sec.classList.contains("sbcl--bm12") && so && so.onclick) m.push({ html: "<i class='fas fa-book' aria-hidden='true'></i><span>Thao tác của sổ…</span>", title: "Kế thừa, nhập tệp, export, chốt…", chay: function () {
                var b = ky.querySelector(".sbgm-khac"); setTimeout(function () { so.onclick.call({ getBoundingClientRect: function () { return b.getBoundingClientRect(); } }, new MouseEvent("click")); }, 0);
            } });
            return m;
        }
        function veKy(sec, ky) {
            if (ky.querySelector(".sbgm-khac")) return;
            var b = D.createElement("button"); b.type = "button"; b.className = "btn btn-light border sbgm-khac sb-nut-chiico"; b.title = "Thao tác khác: xuất Excel, mở / gọn dòng, khoảng ngày, chấm công tuần"; b.setAttribute("aria-label", "Thao tác khác"); b.setAttribute("aria-haspopup", "menu"); b.setAttribute("aria-expanded", "false");
            b.innerHTML = "<i class='fas fa-ellipsis-h' aria-hidden='true'></i>";
            b.onclick = function () { xo(b, mucKhac(sec, ky), "Thao tác khác"); };
            ky.insertBefore(b, ky.querySelector(".sb-phongto-nut")); ky.classList.add("sbgm-ky");
        }

        // ---- không có quyền Xem màn: trước đây chỉ còn khung trống → nói rõ lý do + xin quyền tại chỗ ----
        function khongQuyen(sec) {
            if (sec.querySelector(".sbgm-kq")) return;
            var h = D.createElement("div"); h.className = "sbgm-kq"; h.setAttribute("role", "status");
            h.innerHTML = "<i class='fas fa-lock' aria-hidden='true'></i><b>Bạn chưa có quyền xem «Chấm công sản lượng».</b><p>Quản trị cấp quyền ở «Phân quyền». Nếu cần dùng màn này, hãy gửi yêu cầu cho quản trị.</p>" +
                "<button type='button' class='btn btn-light border'><i class='fas fa-key mr-1' aria-hidden='true'></i>Xin cấp quyền</button>";
            var b = h.querySelector("button"); b.onclick = function () { w.SBXinQuyen.mo("chamcongnhansuchinhlycontroller"); };
            if (!w.SBXinQuyen) b.hidden = true;
            [].forEach.call(sec.children, function (e) { e.style.setProperty("display", "none", "important"); });
            sec.appendChild(h);
        }

        // ---- điện thoại: chọn dự án xong thì cột dự án thu lại thành một hàng «Đổi», bảng lên ngay dưới hàng tab ----
        // cùng điều kiện với CSS .sbgm-da (điện thoại dọc + xoay ngang). Tuỳ khổ, chỗ cuộn là khung section hoặc cả trang
        function laDienThoai() { return w.innerWidth < 768 || (w.innerWidth <= 950 && w.innerHeight <= 480); }
        function keo(sec, d) { var t = sec.scrollTop; sec.scrollTop = t + d; if (Math.abs(sec.scrollTop - t - d) > 1) w.scrollBy({ top: d - (sec.scrollTop - t), behavior: "instant" }); }
        function veDau(sec) { if (laDienThoai()) { sec.scrollTop = 0; w.scrollTo({ top: 0, behavior: "instant" }); } }
        function thuCotDa(sec, hang) {
            var h = D.createElement("div"), b = D.createElement("button"), tt = D.createElement("button"), tat = false; h.className = "sbgm-da"; b.type = tt.type = "button"; b.className = "mo";
            tt.innerHTML = "<i class='fas fa-info-circle' aria-hidden='true'></i>"; tt.setAttribute("aria-haspopup", "dialog"); h.appendChild(b); h.appendChild(tt); hang.parentNode.insertBefore(h, hang.nextSibling); sec.classList.add("sbgm-coda");
            function ve() {
                var id = String(w.sbclDuAnId ? w.sbclDuAnId() : "").toLowerCase(), x = id && !w.sbclTatCa ? vtDa(id) : null, co = !!x || !!w.sbclTatCa, thu = co && !tat;
                h.hidden = !co; sec.classList.toggle("sbgm-dagon", thu);
                tt.hidden = !x; if (x) { var nh = chuNutTT(id, x.MaDuAn); tt.className = "tt" + (treHan(id) ? " tre" : ""); tt.setAttribute("data-tomtat", id); tt.title = nh; tt.setAttribute("aria-label", nh); } b.setAttribute("aria-expanded", thu ? "false" : "true");
                var n = D.getElementById("NoiLamViecIdFilterNew"), k = n && w.jQuery && $(n).data("kendoDropDownList"), noi = x && k && k.value() ? k.text() : "";
                b.innerHTML = "<i class='fas fa-folder-open' aria-hidden='true'></i><span class='ten'><b>" + esc(x ? x.MaDuAn || x.TenDuAn || "" : "Tất cả dự án") + "</b>" + (noi ? "<small>" + esc(noi) + "</small>" : "") +
                    "</span><span class='doi'>" + (thu ? "Đổi" : "Thu gọn") + " <i class='fas fa-chevron-" + (thu ? "down" : "up") + "' aria-hidden='true'></i></span>";
            }
            b.onclick = function () { tat = !tat; ve(); veDau(sec); };
            $(D).on("sbdl:chon sbdl:tatca", function () { tat = false; setTimeout(function () { ve(); veDau(sec); }, 0); setTimeout(ve, 1500); });
            $(D).on("sbdl:san", function () { setTimeout(ve, 0); setTimeout(ve, 1500); });
            // chạm lại đúng dự án đang chọn (không có sự kiện đổi) cũng thu lại
            sec.addEventListener("click", function (e) { var t = e.target.closest(".sbdl-the.on"); if (t && !tat) return; if (t && !e.target.closest(".sbdl-ghim,.sbdl-tt,[data-datvt],img,canvas,[data-qr]")) { tat = false; setTimeout(ve, 0); } });
            ve();
        }

        // ---- 3) kỳ một ngày ----
        // ô gốc giữ giá trị ISO, sb-ngay-vi.js vẽ ô tiếng Việt (.sb-ngayvi-w) ngay sau; đặt .value ô gốc thì ô vẽ tự theo (như hàm dat() của màn)
        function motNgay(sec) {
            var a = D.getElementById("sbclTuNgay"), b = D.getElementById("sbclDenNgay"); if (!a || !b) return;
            var mot = !tuyChon && !!a.value && a.value === b.value;
            if (sec.classList.contains("sbgm-1ngay") !== mot) sec.classList.toggle("sbgm-1ngay", mot);
        }
        function ganNgay(sec, ky) {
            var a = D.getElementById("sbclTuNgay"), b = D.getElementById("sbclDenNgay"), vb = b && b.nextElementSibling;
            if (!a || !vb || !vb.classList.contains("sb-ngayvi-w")) return false;
            vb.classList.add("sbgm-den"); var mui = ky.querySelector(".sbcl-kytd>span[aria-hidden]"); if (mui) mui.classList.add("sbgm-den");
            function sau() { setTimeout(function () { motNgay(sec); }, 0); }
            // chỉ còn một ô ngày → đổi ô đó là đổi CẢ kỳ (màn đọc hai ô sau 80ms nên đặt ô «Đến» ngay tại đây là đủ)
            a.addEventListener("change", function () { if (sec.classList.contains("sbgm-1ngay") && a.value && b.value !== a.value) { b.value = a.value; setTimeout(function () { try { w.SBKyLoc.capNhat(); } catch (e) { } }, 0); } sau(); });
            b.addEventListener("change", sau);
            ky.addEventListener("click", function (e) { var k = e.target.closest("[data-kl]"); if (!k) return; tuyChon = k.getAttribute("data-kl") === "tuychon"; sau(); }, true);
            if (w.sbclNhanKy) { var goc = w.sbclNhanKy; w.sbclNhanKy = function () { var r = goc.apply(this, arguments); motNgay(sec); return r; }; }   // màn tự đổi kỳ (‹ ›, Alt+←→, bấm dòng ở bảng khoảng)
            motNgay(sec); return true;
        }

        $(function () {
            var td = D.getElementById("sbclTieuDe"), sec = td && td.closest(MAN_TT), hang = sec && sec.querySelector(".sbcc-tabs"), ky = sec && sec.querySelector(".sbcl-kybar"); if (!sec) return;   // chỉ màn Chấm công sản lượng — Bảng công / Bảng tiền công / Dữ liệu chấm công cũng dùng khung section.sbcl
            cssGon();
            if (!hang) { khongQuyen(sec); return; }   // hàng tab chỉ được máy chủ vẽ khi có quyền Xem
            if (hang) {
                veNhom(hang); thuCotDa(sec, hang); var hen = 0;
                new MutationObserver(function () { clearTimeout(hen); hen = setTimeout(function () { veNhom(hang); }, 30); }).observe(hang, { childList: true, subtree: true, attributes: true, attributeFilter: ["class", "style", "hidden"] });
                if (w.ResizeObserver) new ResizeObserver(function () { vuaHang(hang); }).observe(hang);
                w.addEventListener("resize", function () { [60, 500].forEach(function (t) { setTimeout(function () { hang.classList.remove("sbgm-chat"); vuaHang(hang); }, t); }); });   // thu / mở cột dự án: nhãn dự án đang chọn hiện thêm ở đầu hàng
            }
            // ô số: điện thoại mở bàn phím số
            sec.addEventListener("focusin", function (e) { var t = e.target; if (t.tagName === "INPUT" && !t.getAttribute("inputmode") && t.closest(".k-numerictextbox")) t.setAttribute("inputmode", "decimal");
                // ô sát đáy bị dải gợi ý cách tính tiền + chân trang che → kéo lên
                if (laDienThoai() && t.tagName === "INPUT" && t.closest("#gridChamCong")) setTimeout(function () { var d = t.getBoundingClientRect().bottom - (w.innerHeight - 170); if (t.isConnected && d > 0) keo(sec, d); }, 60);
            });
            if (ky) { veKy(sec, ky); var lan = 0; (function cho() { if (!ganNgay(sec, ky) && ++lan < 60) setTimeout(cho, 200); })(); }
        });
    })();

    var _ttLan = 0;
    function theTomTat(host, duAnId, trongPopup) {
        if (!host) return;
        if (!trongPopup && host.closest && host.closest(MAN_TT)) { host.hidden = true; return; }   // 16/12: bản FE cũ còn gọi vẽ thẻ vào cột phải màn Chấm công sản lượng → bỏ, không tải số liệu
        cssTT();
        var id = String(duAnId || "").toLowerCase(), lan = ++_ttLan;
        if (!id) { host.hidden = true; host.innerHTML = ""; return; }
        host.hidden = false; host.classList.add("sbtt");
        var gon = false; try { gon = !trongPopup && localStorage.getItem("sbtt.gon") === "1"; } catch (e) { }
        host.classList.toggle("gon", gon);
        if (host.getAttribute("data-da") !== id) host.innerHTML = "<div class='sbtt-cho'></div>";
        host.setAttribute("data-da", id);
        api("dact-tomtat", { DuAnId: id }).then(function (x) {
            if (lan !== _ttLan) return;
            if (!x || !x.Id) { host.innerHTML = "<div class='sbtt-loi'>Không có số liệu tóm tắt dự án.</div>"; return; }
            if (_tt) _tt[id] = { Id: x.Id, TrangThai: x.TrangThai, TienDo: x.TienDo, ThoiGian: x.ThoiGian, ConNgay: x.ConNgay };
            var moiDuAn = host.getAttribute("data-ve") !== id;
            host.innerHTML = theTomTatHtml(x); host.setAttribute("data-ve", id);
            // 09/12/2026 bước 3 hiệu ứng vi mô: đổi dự án → số % chạy từ 0, thanh trượt lên; lần đầu thấy dự án đạt 100% → pháo giấy (nhớ theo máy)
            var HU = w.SBHieuUng;
            if (HU && moiDuAn && !HU.giamChuyenDong()) {
                host.querySelectorAll("[data-hu-so]").forEach(function (e) { HU.so(e, +e.getAttribute("data-hu-so"), { tu: 0, le: 1, donVi: "%" }); });
                host.querySelectorAll(".sbtt-bar > i").forEach(function (e) { var r = e.style.width; e.style.width = "0"; void e.offsetWidth; e.style.width = r; });
            }
            // 10/12: bỏ pháo giấy «dự án ≥100%» (chủ dự án: pháo giấy chỉ 3 thời điểm) — vẫn giữ số % chạy + thanh trượt ở trên
            var b = host.querySelector(".sbtt-gon"); if (trongPopup) b.hidden = true;   // popup luôn hiện đủ, đóng bằng ✕
            function capNhatNut() { var g = host.classList.contains("gon"); b.innerHTML = "<i class='fas fa-chevron-" + (g ? "down" : "up") + "' aria-hidden='true'></i><span>" + (g ? "Mở" : "Thu gọn") + "</span>"; b.title = g ? "Mở thẻ tóm tắt" : "Thu gọn thẻ tóm tắt"; b.setAttribute("aria-expanded", g ? "false" : "true"); }
            b.onclick = function () { host.classList.toggle("gon"); try { localStorage.setItem("sbtt.gon", host.classList.contains("gon") ? "1" : "0"); } catch (e) { } capNhatNut(); };
            capNhatNut();
            if (w.SBChamNhanh && w.SBChamNhanh.qrQuet) try { w.SBChamNhanh.qrQuet(); } catch (e) { }
            veVt(host, id);
        }, function (m) { if (lan === _ttLan) host.innerHTML = "<div class='sbtt-loi'>" + esc(typeof m === "string" ? m : "Không tải được tóm tắt dự án.") + "</div>"; });
    }
    w.SBDuAnToi = { ds: function () { return _ds || []; }, daTai: function () { return _ok; },   // 12/12: daTai = dact-ds đã trả về thành công (Nhân lực dự án chỉ nạp dự án của tôi)
         viecCan: viecCan, tai: tai, co: co, locData: locData, loc: loc, san: san, khongDau: khongDau, danhSach: danhSach, theTomTat: theTomTat, moTomTat: moTomTat, trangThai: taiTT };
    try { tai(); } catch (e) { }   // nạp sẵn ngay khi tải trang để dropdown lọc được ngay lần đầu

    // 08/12/2026: TỰ ÁP cho dropdown dự án ở module «Chấm công – Sản lượng» (không cần sửa từng view).
    //   Bước 1 /nhansuduan (#DuAnIdFilter), Bước 2 /chamcongnhansuduan (#DuAnIdFilterNew),
    //   Bước 3 /bangcong + Bước 4 /bangluongchinhly + Bước 5 /chamcongchinhly (#DuAnIdFilter).
    function tuAp() {
        var p = (w.location && w.location.pathname || "").toLowerCase();
        var MAN = ["/nhansuduan", "/chamcongnhansuduan", "/bangcong", "/bangluongchinhly", "/chamcongchinhly", "/chamcongnhanvien"];
        if (MAN.every(function (x) { return p.indexOf(x) !== 0; })) return;   // không thuộc module → bỏ qua
        ["#DuAnIdFilter", "#DuAnIdFilterNew"].forEach(function (sel) { if (w.jQuery && w.jQuery(sel).length) { khungCho(sel); khongDau(sel); loc(sel); danhSach(sel); } });
    }
    try {
        if (w.document) {
            if (w.document.readyState !== "loading") tuAp();
            else w.document.addEventListener("DOMContentLoaded", tuAp);
        }
    } catch (e) { }
})(window, window.jQuery);
