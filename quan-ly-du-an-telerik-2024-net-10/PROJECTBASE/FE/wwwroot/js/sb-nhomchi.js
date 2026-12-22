/* =====================================================================================
   07/12/2026 — NHÓM CHI: SẢN LƯỢNG chấm công ↔ LƯƠNG nội suy ↔ CHI KHÁC (window.SBNhomChi)
   Chủ dự án: «trong danh sách của kehoachchiphi: hãy rõ thêm chi tiết, chi nào là nội suy từ lương, chi nào là chi từ
   sản lượng … đồng thời cho thông tin này trong xem hoặc cập nhật kế hoạch chi phí dự án» +
   «ghinhanchiphithucteduan: chính là chức năng cập nhật từ sản lượng chấm công hàng ngày của người lao động và bổ sung
   các loại chi phí khác … không tách rời».
   Nguồn: sp_DUAN_KHCP_NhomChi qua /ChiPhiDuAn/LaiLoApi/khcp-nhomchi-(ds|ds-luong|ct|ct-luong) — chỉ đọc, cùng số
   fn_DUAN_ChiPhiThucTe với cột «Đã chi thực tế»; lương nội suy (phân bổ lương theo giờ công) chỉ người có quyền xem lương,
   KHÔNG cộng vào «Đã chi thực tế» (hiện riêng).
   API:
     SBNhomChi.taiDs(ids, xong)      — nạp nhóm chi nhiều dự án (lần 1 nhanh không lương, lần 2 có lương — nhớ 20 phút)
     SBNhomChi.o(duAnId)             — HTML ô «Nguồn chi» trong danh sách (data-nc-o để cập nhật tại chỗ)
     SBNhomChi.tong(ids)             — tổng các dự án (dòng tổng chân lưới)
     SBNhomChi.ct($noi, duAnId, opt) — khối chi tiết một dự án (popup Xem / Sửa kế hoạch, Ghi nhận chi phí thực tế)
                                       opt: { themKhac: fn, sanLuong: true|false (nút Nhập sản lượng), gon: bool }
   ===================================================================================== */
(function (w, $) {
    "use strict";
    if (!$ || w.SBNhomChi) return;
    var API = "/ChiPhiDuAn/LaiLoApi/", HAN = 20 * 60 * 1000;
    // 07/12: khoá nhớ gắn tài khoản — đăng xuất rồi người khác (không xem được lương) đăng nhập cùng tab không thấy số lương đã nhớ
    var KHOA = "sbNhomChi:" + ((document.documentElement.getAttribute("data-sb-user") || "").toLowerCase()) + ":";
    var DS = {}, coLuong = null, dangTai = {};
    /* 07/12 nguyên tắc «ai có quyền gì chỉ hiện chức năng đó»: dòng «Sản lượng» bấm được / nút «Nhập / cập nhật sản lượng» chỉ khi tài khoản
       vào được Nhập nhanh sản lượng của dự án đó (lệnh «duan» = fn_CL_SL_Quyen, một nguồn quyền). Hỏi 1 lần / 20' / người (sessionStorage). */
    var SLQ = null, slqDang = null;
    function slQuyen() {
        if (SLQ) return $.Deferred().resolve(SLQ).promise();
        if (slqDang) return slqDang;
        try { var x = JSON.parse(sessionStorage.getItem(KHOA + "slq") || "null"); if (x && Date.now() - x.t < HAN) { SLQ = x.d; return $.Deferred().resolve(SLQ).promise(); } } catch (e) { }
        slqDang = $.ajax({ url: "/ChamCongNhanVien/SanLuongNhanhApi/duan", type: "POST", contentType: "application/json; charset=utf-8", data: "{}", dataType: "json", global: false })
            .then(function (r) {
                if (!r || !r.IsSuccess) return $.Deferred().reject().promise();
                var m = {}; (r.Data || []).forEach(function (d) { if ((d.Quyen & 1) === 1) m[up(d.Id)] = 1; });
                SLQ = m; try { sessionStorage.setItem(KHOA + "slq", JSON.stringify({ t: Date.now(), d: m })); } catch (e) { }
                return m;
            }, function (x) { return $.Deferred().reject(x).promise(); })
            .always(function () { slqDang = null; });
        return slqDang;
    }
    function coSl(k) { return !!(SLQ && SLQ[up(k)]); }
    var TEN = {
        TUCHI: "Chi trực tiếp", PHIEUCHI: "Phiếu chi", DNTT: "Đề nghị thanh toán", CONGTAC: "Tạm ứng công tác",
        GHINHAN: "Ghi nhận chi phí thực tế", THOIVU: "Chứng từ tiền công thời vụ", THUCHIEN: "Giải ngân 360", DINHKY: "Chi phí định kỳ",
        TAISAN: "Thiết bị giao dự án", XE: "Xe giao dự án", MUAHANG: "Mua hàng"
    };
    var TEN_SL = { GHINHAN: "Chấm công sản lượng → ghi nhận", TUCHI: "Chi trả thời vụ theo chấm công", THOIVU: "Chứng từ tiền công thời vụ" };

    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(x) { var n = Number(x); return isFinite(n) ? n : 0; }
    function up(x) { return String(x || "").toUpperCase(); }
    function tien(n) { return so(n).toLocaleString("vi-VN", { maximumFractionDigits: 0 }); }
    function gon(n) {
        n = so(n); var a = Math.abs(n), f = function (x, d) { return (Math.round(x * Math.pow(10, d)) / Math.pow(10, d)).toLocaleString("vi-VN"); };
        return (n < 0 ? "−" : "") + (a >= 1e9 ? f(a / 1e9, 2) + " tỷ" : a >= 1e6 ? f(a / 1e6, 1) + " tr" : a >= 1e3 ? f(a / 1e3, 0) + " k" : f(a, 0) + " đ");
    }
    function goi(ten, data) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(data || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.Success ? r.Result : $.Deferred().reject((r && r.Message) || "Lỗi máy chủ").promise(); },
                  function (x) { return $.Deferred().reject(x && x.status === 403 ? "Cần quyền «Quản lý chi phí dự án»." : "Không kết nối được máy chủ.").promise(); });
    }
    function css() {
        cssDong();   // mũi tên ▾ / ▴ trên dòng «Sản lượng» phải có ngay khi lưới vẽ, không chờ lần mở đầu
        if (document.getElementById("sbNhomChiCss")) return;
        var s = document.createElement("style"); s.id = "sbNhomChiCss";
        s.textContent = [
            ".nc-o{display:flex;flex-direction:column;gap:3px;min-width:0;font-size:12.5px;line-height:1.25;text-align:left}",
            ".nc-thanh{display:flex;height:6px;border-radius:3px;overflow:hidden;background:color-mix(in srgb,var(--text-title-color,#1f2937) 8%,transparent);margin-bottom:2px}",
            ".nc-thanh i{display:block;height:100%}",
            ".nc-sl{background:var(--primary-color,#2563eb)}.nc-tam{background:color-mix(in srgb,var(--primary-color,#2563eb) 40%,var(--bg-card,#fff))}",
            ".nc-lg{background:var(--color-info,#8b5cf6)}.nc-kh{background:var(--warning-color, #f59e0b)}",
            ".nc-dong{display:flex;flex-wrap:wrap;align-items:center;gap:0 6px;white-space:nowrap;min-width:0}",
            ".nc-dong .nc-c{width:8px;height:8px;border-radius:2px;flex:0 0 8px}",
            ".nc-dong span{color:var(--text-muted-color,#6b7280);overflow:hidden;text-overflow:ellipsis}",
            ".nc-dong b{margin-left:auto;font-weight:600;color:var(--text-title-color,#1f2937)}",
            ".nc-dong small{color:var(--text-muted-color,#6b7280);margin-left:auto}",
            /* 07/12: điện thoại (lưới dạng thẻ, ô padding 0) — khung chọn ô kiểu Excel (inset 2px) che nhãn «Nguồn chi» và chữ sát mép → đệm riêng ô này */
            "@media (max-width:767.98px){html body:is(#idpagebodywrapper,*) .k-grid[data-cards]:not(.is-the) tr[data-uid]:not(.payroll-grid-v2 *) > td.nc-td,html body .k-grid td.nc-td{padding:6px 8px !important}html body .k-grid td.nc-td .nc-o{padding-top:4px}}",
            ".nc-dong.nc-bam{cursor:pointer;border-radius:4px}.nc-dong.nc-bam:hover span,.nc-dong.nc-bam:focus span{color:var(--primary-color);text-decoration:underline}",
            ".nc-cho{color:var(--text-muted-color,#9ca3af);font-size:12px}",
            /* khối chi tiết */
            ".nc-ct{display:flex;flex-direction:column;gap:10px}",
            ".nc-the{display:grid;grid-auto-flow:column;grid-auto-columns:minmax(0,1fr);gap:8px}.nc-ct [hidden]{display:none!important}",   /* 07/12: thẻ ẩn theo quyền (lương) → 2 thẻ chia đều */
            ".nc-the>div{border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px);padding:10px 12px;min-width:0;background:var(--color-white,#fff);display:flex;flex-direction:column;gap:2px}",
            ".nc-the>div>span{font-size:12.5px;color:var(--text-muted-color,#6b7280);display:flex;align-items:center;gap:6px}",
            ".nc-the>div>b{font-size:18px;color:var(--text-title-color,#1f2937);line-height:1.25}",
            ".nc-the>div>small{font-size:12px;color:var(--text-muted-color,#6b7280);line-height:1.35}",
            ".nc-the>div.sl{border-left:4px solid var(--primary-color,#2563eb)}.nc-the>div.lg{border-left:4px solid var(--color-info,#8b5cf6)}.nc-the>div.kh{border-left:4px solid var(--warning-color, #f59e0b)}",
            ".nc-nut{display:flex;flex-wrap:wrap;gap:8px}",
            ".nc-nut .btn{min-height:41px;min-width:max-content;border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);border:1px solid var(--border-color,#d1d5db);color:var(--primary-color,#2563eb);font-weight:600;display:inline-flex;align-items:center;gap:6px;padding:0 14px}",
            ".nc-cuon{overflow:auto;max-height:340px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px)}",
            ".nc-bang{width:100%;border-collapse:collapse;font-size:13px}",
            ".nc-bang th,.nc-bang td{padding:7px 10px;border-bottom:1px solid var(--border-color,#eef0f4);white-space:nowrap}",
            ".nc-bang th{position:sticky;top:0;background:var(--color-white,#fff);font-weight:600;color:var(--text-muted-color,#6b7280);z-index:1}",
            ".nc-bang .so{text-align:right}.nc-bang tr.nc-nhom td{background:color-mix(in srgb,var(--text-title-color,#1f2937) 4%,transparent);font-weight:600}",
            ".nc-tt{display:inline-block;padding:1px 8px;border-radius:999px;font-size:12px;border:1px solid currentColor}",
            ".nc-tt.d{color:var(--color-success-text, #15803d)}.nc-tt.t{color:var(--color-warning-text,#b45309)}.nc-tt.u{color:var(--color-info,#7c3aed)}",
            ".nc-ghi{font-size:12px;color:var(--text-muted-color,#6b7280);line-height:1.45}",
            "@media (max-width:767.98px){.nc-the{grid-auto-flow:row;grid-template-columns:minmax(0,1fr)}.nc-nut .btn{flex:1 1 calc(50% - 4px);justify-content:center}}"
        ].join("\n");
        document.head.appendChild(s);
    }

    /* ---------------- danh sách nhiều dự án ---------------- */
    function nhoDoc() {
        try { var x = JSON.parse(sessionStorage.getItem(KHOA + "ds") || "null"); if (x && Date.now() - x.t < HAN) return x; } catch (e) { }
        return null;
    }
    function nhoGhi() { try { sessionStorage.setItem(KHOA + "ds", JSON.stringify({ t: Date.now(), d: DS, l: coLuong })); } catch (e) { } }
    function nhan(arr, laLuong) {
        (arr || []).forEach(function (x) {
            var k = up(x.DuAnId), cu = DS[k] || {};
            if (!laLuong && cu.CoLuong) { ["SlDaChi", "SlTamTinh", "KhacDaChi", "KhacDuKien"].forEach(function (f) { cu[f] = x[f]; }); DS[k] = cu; }
            else DS[k] = x;
        });
    }
    function capNhatO() {
        $("[data-nc-o]").each(function () { this.outerHTML = o(this.getAttribute("data-nc-o")); });
        $("[data-nc-nut-sl]").each(function () { this.hidden = !coSl(this.getAttribute("data-nc-nut-sl")); });   // 07/12: nút «Sản lượng» cạnh nút sổ — chỉ hiện khi có quyền nhập
        $(document).trigger("sbnhomchi:da-tai");
    }
    function taiDs(ids, xong) {
        css();
        if (!SLQ) slQuyen().done(function () { capNhatO(); });
        ids = (ids || []).map(up).filter(Boolean);
        var nho = nhoDoc();
        if (nho) { DS = nho.d || {}; coLuong = nho.l; }
        var thieu = ids.filter(function (k) { return !DS[k]; });
        var buoc2 = function () {
            if (coLuong === false) return;
            var canL = ids.filter(function (k) { return DS[k] && !DS[k].CoLuong; });
            if (!canL.length || dangTai.l) return;
            dangTai.l = 1;
            goi("khcp-nhomchi-ds-luong", { DanhSach: JSON.stringify(canL) }).done(function (r) {
                var co = (r || []).some(function (x) { return x.CoLuong; });
                coLuong = co; if (co) nhan(r, true); nhoGhi(); capNhatO(); if (xong) xong();
            }).always(function () { dangTai.l = 0; });
        };
        if (!thieu.length) { capNhatO(); if (xong) xong(); buoc2(); return; }
        goi("khcp-nhomchi-ds", { DanhSach: JSON.stringify(thieu) }).done(function (r) {
            nhan(r, false); nhoGhi(); capNhatO(); if (xong) xong(); buoc2();
        }).fail(function () { $("[data-nc-o]").html("<span class='nc-cho'>—</span>"); });
    }
    /* 07/12 (chủ dự án «hai nút xổ xuống kế bên: người dùng thấy có hai thao tác cập nhật»): nút «Nhập nhanh sản lượng» đặt cạnh nút sổ
       «Chấm công dự án» ở cột thao tác — bấm = xổ khung nhập ngay dưới dòng dự án (cùng đường data-nc-mo-sl như ô Nguồn chi);
       không có quyền nhập sản lượng dự án đó thì ẩn (quyền nạp xong → capNhatO hiện lại). */
    function nutSl(duAnId, chu) {
        var k = up(duAnId); if (!k) return "";
        if (!SLQ) slQuyen().done(function () { $("[data-nc-nut-sl]").each(function () { this.hidden = !coSl(this.getAttribute("data-nc-nut-sl")); }); });
        return "<button type='button' class='btn btn-sm btn-outline-primary mx-1 sln-dongmo' data-nc-mo-sl='" + E(k) + "' data-nc-nut-sl='" + E(k) + "'" + (coSl(k) ? "" : " hidden") +
             " title='Tóm tắt — nhập nhanh sản lượng theo ngày (người × công việc, tổng hợp), mở ngay dưới dự án này' aria-label='Tóm tắt'><i class='fas fa-bolt' aria-hidden='true'></i>" +
            (chu ? "<span class='kh-nut-chu'>Tóm tắt</span>" : "") + "</button>";
    }
    function o(duAnId) {
        var k = up(duAnId), x = DS[k];
        if (!x) return "<div class='nc-o' data-nc-o='" + E(k) + "'><span class='nc-cho'><i class='fas fa-circle-notch fa-spin mr-1' aria-hidden='true'></i>đang tách nguồn…</span></div>";
        var sl = so(x.SlDaChi), tam = so(x.SlTamTinh), kh = so(x.KhacDaChi), lg = so(x.LuongDaChi) + so(x.LuongTamTinh) + so(x.LuongUocTinh);
        var tong = sl + tam + kh + lg;
        if (!tong) return "<div class='nc-o' data-nc-o='" + E(k) + "'><span class='nc-cho'>Chưa phát sinh</span></div>";
        var pc = function (v) { return (v / tong * 100).toFixed(2) + "%"; };
        var dong = function (cls, ten, v, phu, tieuDe) {
            return "<div class='nc-dong' title='" + E(tieuDe) + "'><i class='nc-c " + cls + "'></i><span>" + ten + "</span><b>" + gon(v) + "</b>" + (phu ? "<small>" + phu + "</small>" : "") + "</div>";
        };
        var h = "<div class='nc-o' data-nc-o='" + E(k) + "'><div class='nc-thanh'>" +
            (sl ? "<i class='nc-sl' style='width:" + pc(sl) + "'></i>" : "") + (tam ? "<i class='nc-tam' style='width:" + pc(tam) + "'></i>" : "") +
            (lg ? "<i class='nc-lg' style='width:" + pc(lg) + "'></i>" : "") + (kh ? "<i class='nc-kh' style='width:" + pc(kh) + "'></i>" : "") + "</div>";
        if (sl || tam) h += dong("nc-sl", "Sản lượng", sl + tam, tam ? "tạm " + gon(tam) : "",
            "Tiền công theo chấm công sản lượng của người lao động: đã chi " + tien(sl) + " đ" + (tam ? " · tạm tính (chưa chi trả) " + tien(tam) + " đ" : "") + " — bấm để mở Nhập nhanh sản lượng")
            .replace("<div class='nc-dong'", coSl(k) ? "<div class='nc-dong nc-bam' role='button' tabindex='0' data-nc-mo-sl='" + E(k) + "'" : "<div class='nc-dong'");
        if (x.CoLuong && lg) h += dong("nc-lg", "Lương nội suy", lg, [so(x.LuongTamTinh) ? "tạm " + gon(x.LuongTamTinh) : "", so(x.LuongUocTinh) ? "ước " + gon(x.LuongUocTinh) : "", so(x.LuongGiamTru) ? "−" + gon(x.LuongGiamTru) + " nhắc nhở" : ""].filter(Boolean).join(" · "),
            "Nội suy từ lương nhân viên công ty tham gia dự án (phân bổ theo giờ công) — đã chi " + tien(x.LuongDaChi) + " đ · tạm tính " + tien(x.LuongTamTinh) + " đ · ước tính " + tien(x.LuongUocTinh) + " đ" +
            (so(x.LuongGiamTru) ? " · đã trừ " + tien(x.LuongGiamTru) + " đ nhắc nhở chấm công đã thu (ngày vắng bị trừ điểm KPI)" : "") + ". Không cộng vào «Đã chi thực tế».");
        if (kh) h += dong("nc-kh", "Chi khác", kh, so(x.KhacDuKien) ? "+" + gon(x.KhacDuKien) + " chờ" : "",
            "Chi phí khác bổ sung (ghi nhận theo công việc, tự chi, phiếu chi, đề nghị thanh toán, tạm ứng công tác…): đã chi " + tien(kh) + " đ" + (so(x.KhacDuKien) ? " · chờ chi " + tien(x.KhacDuKien) + " đ" : ""));
        if (coLuong == null && !x.CoLuong) h += "<span class='nc-cho'><i class='fas fa-circle-notch fa-spin mr-1' aria-hidden='true'></i>đang nội suy lương…</span>";
        return h + "</div>";
    }
    function tong(ids) {
        var t = { sl: 0, tam: 0, kh: 0, lg: 0, du: 0, co: false };
        (ids || []).forEach(function (id) {
            var x = DS[up(id)]; if (!x) return; t.du++;
            t.sl += so(x.SlDaChi); t.tam += so(x.SlTamTinh); t.kh += so(x.KhacDaChi);
            if (x.CoLuong) { t.co = true; t.lg += so(x.LuongDaChi) + so(x.LuongTamTinh) + so(x.LuongUocTinh); }
        });
        return t;
    }

    /* ---------------- chi tiết một dự án ---------------- */
    /* đặt khung nhúng nhập nhanh sản lượng ngay dưới dòng dự án ($tr) của lưới Kendo; không có dòng → dưới lưới */
    function datDuoiDong($luoi, $noi, $tr) {
        var $cu = $noi.closest("tr.sb-sln-tr");
        if ($tr && $tr.length && !$tr.hasClass("sb-sln-tr") && $tr.closest(".k-grid")[0] === $luoi[0]) {
            var n = $tr.children("td:visible").length || ($luoi.data("kendoGrid") ? $luoi.data("kendoGrid").columns.length : 1);
            var g0 = $luoi.data("kendoGrid"), it0 = g0 && g0.dataItem ? g0.dataItem($tr) : null;
            var ma = it0 ? (it0.MaDuAn || "") + (it0.TenDuAn ? " — " + it0.TenDuAn : "") : "";
            var $d = $("<tr class='sb-sln-tr k-detail-row' role='row'><td colspan='" + n + "'></td></tr>");
            $noi.attr("data-sln-ma", ma);
            $luoi.find("tr.sb-sln-cha").removeClass("sb-sln-cha"); $tr.addClass("sb-sln-cha");   // dòng dự án đang mở: nối với khung thành một khối
            $d.children("td").append($noi.detach());
            $tr.after($d); if ($cu.length && $cu[0] !== $d[0]) $cu.remove();
            $luoi.addClass("sb-sln-mo");
            // rộng đúng vùng nhìn thấy của lưới (bảng có thể rộng hơn, cuộn ngang) — sticky left giữ khung tại chỗ khi cuộn
            var doRong = function () { var $n = $("#sbSlnNhung"); if (!$n.closest("tr.sb-sln-tr").length) { $(w).off("resize.sbSln"); return; }
                var $c = $luoi.find(".k-grid-content").first(); $n.css("width", window.innerWidth < 768 ? "" : Math.max(320, ($c.length ? $c[0].clientWidth : $luoi.width()) - 24) + "px"); };
            doRong(); $(w).off("resize.sbSln").on("resize.sbSln", doRong);
        } else { $noi.detach().insertAfter($luoi); $cu.remove(); $luoi.removeClass("sb-sln-mo"); }
        muiTen($noi.attr("data-sln-duan"));
        var g = $luoi.data("kendoGrid");
        if (g && !$luoi.data("slnGan")) {
            $luoi.data("slnGan", 1);
            g.bind("dataBinding", function () { var $n = $("#sbSlnNhung"); if ($n.length) { var $t = $n.closest("tr.sb-sln-tr"); $luoi.data("slnGiu", $n.detach()); $t.remove(); } });   // tách khung TRƯỚC rồi mới xoá dòng (remove xoá dữ liệu + sự kiện của con)
            g.bind("dataBound", function () {
                var $n = $luoi.data("slnGiu"); $luoi.removeData("slnGiu"); if (!$n || !$n.length) return;
                // tìm dòng theo dữ liệu lưới (DuAnId) — ô «Nguồn chi» (nút data-nc-mo-sl) vẽ sau, chưa có lúc dataBound
                var id = $n.attr("data-sln-duan"), it = (g.dataItems() || []).filter(function (d) { return String(d.DuAnId || "").toLowerCase() === id; })[0];
                datDuoiDong($luoi, $n, it ? $luoi.find("tr[data-uid='" + it.uid + "']").first() : $());
            });
        }
    }
    /* mũi tên trên dòng «Sản lượng» của lưới: ▾ = bấm để xổ khung nhập xuống, ▴ = đang mở, bấm để thu lên */
    function muiTen(id) {
        var el = document.getElementById("sbSlnMuiTen") || $("<style id='sbSlnMuiTen'></style>").appendTo("head")[0];
        el.textContent = id ? ".k-grid .nc-dong[data-nc-mo-sl='" + String(id).replace(/[^0-9a-f-]/gi, "") + "' i]::after{content:'\\f077';background:color-mix(in srgb,var(--primary-color,#4a6cd0) 75%,#000)}" +
            ".k-grid .nc-dong[data-nc-mo-sl='" + String(id).replace(/[^0-9a-f-]/gi, "") + "' i]{background:color-mix(in srgb,var(--primary-color,#4a6cd0) 12%,var(--bg-card,#fff));border-radius:8px}"  +
            ".sln-dongmo[data-nc-mo-sl='" + String(id).replace(/[^0-9a-f-]/gi, "") + "' i]{border-color:var(--primary-color,#3166b3)!important;background:color-mix(in srgb,var(--primary-color,#3166b3) 10%,transparent)!important}" : "";
    }
    function cssDong() {
        if (document.getElementById("sbSlnTrCss")) return;
        $("<style id='sbSlnTrCss'>" +
            ".k-grid.sb-sln-mo,.k-grid.sb-sln-mo .k-grid-content{height:auto!important;max-height:none!important}" +
            /* độ ưu tiên cao hơn quy tắc thẻ của theme.css (body:is(#idpagebodywrapper,*) … tr[data-uid]) */
            /* 07/12 «chưa phân biệt được hai khối dữ liệu»: dòng dự án đang mở + khung nhập = MỘT khối viền màu theme (dòng cha nền nhạt,
               khung nền màu đậm hơn), các dự án khác giữ nguyên → nhìn là biết khung thuộc dự án nào
               07/12 khuya (chủ dự án «các cửa sổ nhúng bỏ nền lót» → «chưa bỏ hết»): bỏ hẳn nền, viền khối, tô dòng cha — chỉ còn chính khung nhập
               (nút ⚡ đang mở tô viền cho biết khung thuộc dự án nào) */
            "html body:is(#idpagebodywrapper,*) .k-grid tbody tr.sb-sln-tr.sb-sln-tr.sb-sln-tr.sb-sln-tr,html body:is(#idpagebodywrapper,*) .k-grid tbody tr.sb-sln-tr.sb-sln-tr.sb-sln-tr.sb-sln-tr:hover{background:transparent!important;border:0!important;box-shadow:none!important;border-radius:0!important;padding:0!important}" +
            "html body:is(#idpagebodywrapper,*) .k-grid tbody tr.sb-sln-tr.sb-sln-tr.sb-sln-tr.sb-sln-tr>td{background:transparent!important;padding:0 0 13px!important;border:0!important;box-shadow:none!important;white-space:normal;height:auto!important;max-height:none!important;min-height:0!important;overflow:visible!important}" +
            ".k-grid tr.sb-sln-tr .sln-nen.nhung .sln{background:var(--bg-card, #fff);border:0!important;box-shadow:0 4px 14px color-mix(in srgb,var(--primary-color,#4a6cd0) 30%,transparent)!important;overflow:hidden}" +
            ".k-grid tr.sb-sln-tr .sln-dau{background:linear-gradient(135deg,var(--primary-color,#4a6cd0),color-mix(in srgb,var(--primary-color,#4a6cd0) 78%,#000));padding:8px 12px;color:#fff}" +
            ".k-grid tr.sb-sln-tr .sln-dau h5,.k-grid tr.sb-sln-tr .sln-dau h5 i,.k-grid tr.sb-sln-tr .sln-dau .sln-tat{color:var(--button-primary-text,#fff)}" +
            ".k-grid tr.sb-sln-tr .sln-dau .sln-tat{background:rgba(255,255,255,.18);border-color:transparent}" +
            ".k-grid .nc-dong[data-nc-mo-sl]::after{font-family:'Font Awesome 5 Pro','Font Awesome 5 Free';font-weight:900;content:'\\f078';order:9;margin-left:auto;display:inline-flex;align-items:center;justify-content:center;width:30px;height:30px;flex:0 0 30px;border-radius:50%;background:var(--primary-color,#4a6cd0);color:var(--primary-color-contrast,#fff);font-size:13px;box-shadow:0 2px 6px color-mix(in srgb,var(--primary-color,#4a6cd0) 40%,transparent);transition:transform .15s}" +
            ".k-grid .nc-dong[data-nc-mo-sl]:hover::after{transform:scale(1.1)}" +
            ".k-window .k-grid .nc-dong[data-nc-mo-sl]::after{content:none}" +
            ".k-grid tr.sb-sln-tr>td::before,.k-grid tr.sb-sln-tr>td::after{content:none!important;display:none!important}" +
            ".k-grid tr.sb-sln-tr #sbSlnNhung{position:sticky;left:10px}" +
            ".k-grid tr.sb-sln-tr #sbSlnNhung .sln-nen.nhung{margin-top:0}" +
            "@media (max-width:767.98px){.k-grid tr.sb-sln-tr,.k-grid tr.sb-sln-tr>td{display:block!important;width:auto!important}html body:is(#idpagebodywrapper,*) .k-grid tbody tr.sb-sln-tr.sb-sln-tr.sb-sln-tr.sb-sln-tr{margin:0 0 14px!important}}" +
            "</style>").appendTo("head");
    }
    function moSanLuong(duAnId, el) {
        /* 07/12: bấm trên DANH SÁCH (lưới ngoài popup) → NHÚNG khung nhập ngay dưới danh sách, không phủ màn (bấm lại cùng dự án = đóng;
           nút ⤢ trong khung = mở toàn màn giữ số đang nhập). Trong popup Kendo vẫn mở popup như cũ. */
        var $luoi = el ? $(el).closest(".k-grid") : $();
        if ($luoi.length && !$luoi.closest(".k-window").length) {
            // hai nút xổ của cùng danh sách: đang mở sổ «Chấm công dự án» dưới một dòng → đóng sổ trước (còn ô chưa lưu mà không đồng ý đóng thì thôi)
            if (w.SBBm12 && document.querySelector("tr.b12-dongnhung")) { w.SBBm12.dong(); if (document.querySelector("tr.b12-dongnhung")) return; }
            var nhung = function () {
                var SL = w.SBSanLuongNhanh;
                if (SL.nhungDuAn && SL.nhungDuAn() === String(duAnId).toLowerCase()) { SL.dong(); return; }
                // đang mở dự án khác: đóng phiên cũ TRƯỚC (khiDong cũ dọn khung #sbSlnNhung — để mo() tự đóng thì xoá luôn khung mới vừa đặt); còn ô chưa lưu → hỏi, không đồng ý thì thôi
                if (SL.nhungDuAn && SL.nhungDuAn()) { SL.dong(); if (SL.nhungDuAn()) return; }
                /* 07/12 (chủ dự án «của dự án nào thì nằm dưới dự án đó để dễ phân biệt»): khung nằm trong một dòng chi tiết ngay DƯỚI dòng
                   dự án được bấm (đổi dự án = chuyển khung xuống dòng mới); lưới tạm bỏ chiều cao cố định (lớp sb-sln-mo) để trang cuộn chung,
                   không lồng hai thanh cuộn; lưới nạp lại → gắn lại dưới dòng cùng dự án (giữ số đang nhập), không còn dòng → đặt dưới lưới. */
                cssDong();
                var $noi = $("#sbSlnNhung");
                if (!$noi.length) $noi = $("<div id='sbSlnNhung' data-fit-nodaycan></div>");
                $noi.attr("data-sln-duan", String(duAnId).toLowerCase());   // thuộc tính (không dùng .data: jQuery có thể xoá khi dọn phần tử)
                datDuoiDong($luoi, $noi, $(el).closest("tr"));
                SL.mo({ duAnId: duAnId, nhung: $noi, chiPhi: /GhiNhanChiPhi/i.test(location.pathname), /* 07/12: màn Ghi nhận chi phí = chấm công + chi phí khác */ khiDong: function () { var $n = $("#sbSlnNhung"); $n.closest("tr.sb-sln-tr").remove(); $n.remove(); $luoi.removeClass("sb-sln-mo").find("tr.sb-sln-cha").removeClass("sb-sln-cha"); muiTen(""); } });
                // đầu khung ghi thẳng mã dự án (ô chọn dự án ẩn khi nhúng dưới dòng — đổi dự án = bấm dòng khác)
                var ma0 = $noi.attr("data-sln-ma"); if (ma0) $noi.find(".sln-dau h5").empty().append("<i class='fas fa-bolt' aria-hidden='true'></i>", document.createTextNode("Sản lượng · " + ma0)).attr("title", "Nhập nhanh sản lượng của " + ma0);
                if ($("#sbSlnNhung").length) setTimeout(function () { var n = $("#sbSlnNhung")[0]; if (n && n.scrollIntoView) n.scrollIntoView({ behavior: "smooth", block: "start" }); }, 60);
            };
            if (w.SBSanLuongNhanh) nhung();
            else $.ajax({ url: "/js/sb-sanluong-nhanh.js?v=1313av", dataType: "script", cache: true }).then(nhung, function () { alert("Không tải được chức năng nhập nhanh sản lượng."); });
            return;
        }
        /* mở từ trong popup Kendo (điện thoại: popup z-index 100000) → đưa khung nhập sản lượng (z 10060) lên trên popup đang mở */
        var f = function () {
            w.SBSanLuongNhanh.mo({ duAnId: duAnId });
            var zMax = 0;
            $(".k-window:visible").each(function () { zMax = Math.max(zMax, parseInt($(this).css("z-index"), 10) || 0); });
            if (zMax >= 10060) setTimeout(function () { $(".sln-nen").css("z-index", zMax + 2); }, 0);
        };
        if (w.SBSanLuongNhanh) f();
        else $.ajax({ url: "/js/sb-sanluong-nhanh.js?v=1313av", dataType: "script", cache: true }).then(f, function () { alert("Không tải được chức năng nhập nhanh sản lượng."); });
    }
    function ct($noi, duAnId, opt) {
        css(); opt = opt || {};
        $noi = $($noi); if (!$noi.length) return;
        if (!duAnId || /^0{8}-/.test(duAnId)) { $noi.html("<div class='nc-ghi'>Chọn dự án để xem chi phí thực tế theo nguồn.</div>"); return; }
        var lan = ($noi.data("ncLan") || 0) + 1; $noi.data("ncLan", lan);
        $noi.html("<div class='nc-ghi'><i class='fas fa-circle-notch fa-spin mr-1' aria-hidden='true'></i>Đang tách chi phí theo nguồn…</div>");
        var ve = function (d, dangLuong) {
            if ($noi.data("ncLan") !== lan) return;
            d = d || {};
            var sl = so(d.SlDaChi), tam = so(d.SlTamTinh), kh = so(d.KhacDaChi), khc = so(d.KhacDuKien);
            var lgD = so(d.LuongDaChi), lgT = so(d.LuongTamTinh), lgU = so(d.LuongUocTinh), lg = lgD + lgT + lgU;
            var ng = d.Nguon || [], th = d.Thang || [];
            var h = "<div class='nc-ct'><div class='nc-the'>" +
                "<div class='sl'><span><i class='fas fa-tasks' aria-hidden='true'></i>Chi từ sản lượng chấm công</span><b>" + tien(sl + tam) + " đ</b>" +
                "<small>đã chi trả " + gon(sl) + (tam ? " · <b class='text-warning'>tạm tính " + gon(tam) + "</b> (chấm công chưa chi trả)" : "") + "<br>tiền công người lao động theo khối lượng / giờ chấm hằng ngày</small></div>" +
                "<div class='lg'" + (d.CoLuong || dangLuong ? "" : " hidden") + "><span><i class='fas fa-user-tie' aria-hidden='true'></i>Nội suy từ lương</span>" +   /* 07/12: không có quyền xem lương → ẩn hẳn thẻ */
                (d.CoLuong ? "<b>" + tien(lg) + " đ</b><small>" + (lg ? "đã chi " + gon(lgD) + (lgT ? " · tạm tính " + gon(lgT) : "") + (lgU ? " · ước tính " + gon(lgU) : "") + (d.LuongSoGio ? " · " + so(d.LuongSoGio).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " giờ" : "") +
                    (so(d.LuongGiamTru) ? "<br><b class='text-success'>đã trừ " + gon(d.LuongGiamTru) + " nhắc nhở</b> (ngày vắng bị trừ điểm KPI, đã thu khi chốt thưởng năm)" : "") : "chưa có nhân viên công ty ghi giờ vào dự án") +
                    "<br>lương nhân viên công ty phân bổ theo giờ công — không cộng vào «Đã chi thực tế»</small>"
                    : dangLuong ? "<b class='nc-cho'><i class='fas fa-circle-notch fa-spin mr-1' aria-hidden='true'></i>đang nội suy…</b><small>tính lương phân bổ theo giờ công từng tháng</small>"
                    : "") + "</div>" +
                "<div class='kh'><span><i class='fas fa-receipt' aria-hidden='true'></i>Chi phí khác bổ sung</span><b>" + tien(kh) + " đ</b>" +
                "<small>" + (khc ? "chờ chi / chưa quyết toán " + gon(khc) + "<br>" : "") + "vật tư, thuê ngoài, công tác… gắn theo công việc</small></div></div>";
            if (opt.sanLuong !== false || opt.themKhac)
                h += "<div class='nc-nut'>" + (opt.sanLuong !== false ? "<button type='button' class='btn' data-nc-sl" + (coSl(duAnId) ? "" : " hidden") + "><i class='fas fa-tasks' aria-hidden='true'></i>Nhập / cập nhật sản lượng</button>" : "") +
                    (opt.themKhac ? "<button type='button' class='btn' data-nc-khac><i class='fas fa-plus' aria-hidden='true'></i>Bổ sung chi phí khác</button>" : "") +
                    "<button type='button' class='btn' data-nc-tai title='Tính lại'><i class='fas fa-sync-alt' aria-hidden='true'></i>Tính lại</button></div>";
            if (!opt.gon) {
                var rows = "", nhom = { SANLUONG: [], KHAC: [] };
                ng.forEach(function (x) { (nhom[x.Nhom] || nhom.KHAC).push(x); });
                var dongNg = function (x, laSl) {
                    return "<tr><td>" + E(laSl ? (TEN_SL[x.Nguon] || TEN[x.Nguon] || x.Nguon) : (TEN[x.Nguon] || x.Nguon)) + "</td><td class='so'>" + so(x.SoKhoan) + "</td><td class='so'>" + (so(x.DaChi) ? tien(x.DaChi) : "—") + "</td><td class='so'>" + (so(x.DuKien) ? tien(x.DuKien) : "—") + "</td></tr>";
                };
                if (nhom.SANLUONG.length) rows += "<tr class='nc-nhom'><td colspan='4'><i class='nc-c nc-sl d-inline-block mr-2' style='width:8px;height:8px;border-radius:2px'></i>Sản lượng chấm công</td></tr>" + nhom.SANLUONG.map(function (x) { return dongNg(x, true); }).join("");
                if (d.CoLuong && lg) rows += "<tr class='nc-nhom'><td colspan='4'><i class='nc-c nc-lg d-inline-block mr-2' style='width:8px;height:8px;border-radius:2px'></i>Nội suy từ lương</td></tr>" +
                    (so(d.LuongGiamTru) ? "<tr><td>Lương phân bổ theo giờ công</td><td class='so'>—</td><td class='so'>" + tien(lgD + so(d.LuongGiamTru)) + "</td><td class='so'>" + (lgT + lgU ? tien(lgT + lgU) : "—") + "</td></tr>" +
                        "<tr><td>Giảm trừ nhắc nhở chấm công (đã thu)</td><td class='so'>—</td><td class='so text-success'>−" + tien(d.LuongGiamTru) + "</td><td class='so'>—</td></tr>"
                        : "<tr><td>Lương phân bổ theo giờ công</td><td class='so'>—</td><td class='so'>" + (lgD ? tien(lgD) : "—") + "</td><td class='so'>" + (lgT + lgU ? tien(lgT + lgU) : "—") + "</td></tr>");
                if (nhom.KHAC.length) rows += "<tr class='nc-nhom'><td colspan='4'><i class='nc-c nc-kh d-inline-block mr-2' style='width:8px;height:8px;border-radius:2px'></i>Chi phí khác</td></tr>" + nhom.KHAC.map(function (x) { return dongNg(x, false); }).join("");
                if (rows) h += "<div class='nc-cuon'><table class='nc-bang'><thead><tr><th>Nguồn</th><th class='so'>Số khoản</th><th class='so'>Đã chi</th><th class='so'>Tạm tính / chờ chi</th></tr></thead><tbody>" + rows + "</tbody></table></div>";
                var lgThang = d.CoLuong && !d._lgTuDs;
                if (th.length) {
                    var tt = function (x) { return x.LuongTT === 2 ? "<span class='nc-tt u'>ước tính</span>" : x.LuongTT === 1 ? "<span class='nc-tt t'>tạm tính</span>" : so(x.Luong) ? "<span class='nc-tt d'>đã chi</span>" : ""; };
                    h += "<div class='nc-cuon'><table class='nc-bang'><thead><tr><th>Tháng</th><th class='so'>Sản lượng</th>" + (lgThang ? "<th class='so'>Lương nội suy</th>" : "") + "<th class='so'>Chi khác</th><th class='so'>Cộng</th></tr></thead><tbody>" +
                        th.map(function (x) {
                            var s1 = so(x.Sl) + so(x.SlTam), s2 = lgThang ? so(x.Luong) : 0, s3 = so(x.Khac);
                            return "<tr><td>T" + x.Thang + "/" + x.Nam + "</td><td class='so'>" + (s1 ? tien(s1) + (so(x.SlTam) ? " <span class='nc-tt t'>tạm</span>" : "") : "—") + "</td>" +
                                (lgThang ? "<td class='so'>" + (s2 ? tien(s2) + " " + tt(x) : "—") + (so(x.GiamTru) ? "<div class='text-success' title='Đã trừ nhắc nhở chấm công đã thu'><small>−" + tien(x.GiamTru) + " nhắc nhở</small></div>" : "") + "</td>" : "") + "<td class='so'>" + (s3 ? tien(s3) : "—") + "</td><td class='so'><b>" + tien(s1 + s2 + s3) + "</b></td></tr>";
                        }).join("") + "</tbody></table></div>";
                    if (d._lgTuDs) h += "<div class='nc-ghi'><i class='fas fa-circle-notch fa-spin mr-1' aria-hidden='true'></i>Đang tách lương nội suy theo từng tháng…</div>";
                }
                if (!rows && !th.length) h += "<div class='nc-ghi'>Dự án chưa phát sinh chi phí thực tế.</div>";
            }
            $noi.html(h + "</div>");
        };
        /* 07/12: phần lương chậm (tính phân bổ lương từng tháng) → (1) kết quả có lương nhớ 20' theo dự án, mở lại hiện ngay;
           (2) tổng lương đã có từ danh sách (DS_LUONG) hiện ngay trên thẻ, chỉ bảng theo tháng chờ; «Tính lại» bỏ nhớ */
        var khoaCt = KHOA + "ct:" + up(duAnId);
        var ctDoc = function () { try { var x = JSON.parse(sessionStorage.getItem(khoaCt) || "null"); if (x && Date.now() - x.t < HAN) return x.d; } catch (e) { } return null; };
        var ctGhi = function (d) { try { sessionStorage.setItem(khoaCt, JSON.stringify({ t: Date.now(), d: d })); } catch (e) { } };
        if (opt.tinhLai) { try { sessionStorage.removeItem(khoaCt); } catch (e) { } }
        var daNho = ctDoc();
        if (daNho) ve(daNho, false);
        else {
            if (!DS[up(duAnId)] && !opt.tinhLai) { var nho = nhoDoc(); if (nho) { DS = $.extend(nho.d || {}, DS); if (coLuong == null) coLuong = nho.l; } }
            var dsX = DS[up(duAnId)];
            var d0 = null;
            goi("khcp-nhomchi-ct", { DuAnId: duAnId }).done(function (d) {
                d0 = d;
                if (coLuong !== false && dsX && dsX.CoLuong)
                    ve($.extend({}, d, { CoLuong: true, _lgTuDs: true, LuongDaChi: dsX.LuongDaChi, LuongTamTinh: dsX.LuongTamTinh, LuongUocTinh: dsX.LuongUocTinh, LuongGiamTru: dsX.LuongGiamTru }), false);
                else ve(d, coLuong !== false);
                if (coLuong === false) return;
                goi("khcp-nhomchi-ct-luong", { DuAnId: duAnId }).done(function (d2) { if (d2 && d2.CoLuong) { ctGhi(d2); ve(d2, false); if (DS[up(duAnId)]) { $.extend(DS[up(duAnId)], { CoLuong: true, LuongDaChi: d2.LuongDaChi, LuongTamTinh: d2.LuongTamTinh, LuongUocTinh: d2.LuongUocTinh, LuongGiamTru: d2.LuongGiamTru }); nhoGhi(); } } else { coLuong = false; ve(d0, false); } })
                    .fail(function () { ve(d0, false); });
            }).fail(function (m) { if ($noi.data("ncLan") === lan) $noi.html("<div class='nc-ghi text-danger'>" + E(m) + "</div>"); });
        }
        if (!SLQ) slQuyen().done(function () { $noi.find("[data-nc-sl]").prop("hidden", !coSl(duAnId)); });
        $noi.off(".nc").on("click.nc", "[data-nc-sl]", function () { moSanLuong(duAnId); })
            .on("click.nc", "[data-nc-khac]", function () { if (opt.themKhac) opt.themKhac(); })
            .on("click.nc", "[data-nc-tai]", function () { delete DS[up(duAnId)]; ct($noi, duAnId, $.extend({}, opt, { tinhLai: true })); });
    }

    // 07/12 (ít thao tác): bấm dòng «Sản lượng» trong ô Nguồn chi của danh sách → mở thẳng Nhập nhanh sản lượng của dự án
    //     bắt ở pha capture: lưới kiểu Excel (chọn ô) dừng lan truyền click trong ô → $(document).on không nhận được
    ["click", "keydown"].forEach(function (loai) {
        document.addEventListener(loai, function (e) {
            var el = e.target && e.target.closest ? e.target.closest("[data-nc-mo-sl]") : null;
            if (!el || (loai === "keydown" && e.key !== "Enter" && e.key !== " ")) return;
            e.preventDefault(); e.stopPropagation();
            moSanLuong(el.getAttribute("data-nc-mo-sl"), el);
        }, true);
    });
    w.SBNhomChi = { taiDs: taiDs, o: o, nutSl: nutSl, tong: tong, ct: ct, moSanLuong: moSanLuong };
})(window, window.jQuery);
