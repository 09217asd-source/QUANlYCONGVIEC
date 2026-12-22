/* 12/12/2026 — ĐỢT 4 «GỢI Ý KHI NHẬP GIỜ (KHÔNG CHẶN)» — rà soát công việc theo bộ chuẩn + đối chiếu chấm công
   Báo cáo: DOCUMENTS/DuAn/RaSoat_CongViec_BoChuan_ChamCong_12-12.md mục 5.5 + lộ trình Đợt 4. Không đổi CSDL, không đổi BE.
   Bảng «Chi tiết công việc» (#gridDataSubTask, Views/DuAn/QuanLyCongViec/ListChiTietCongViec.cshtml) — chỉ hiện một dải gợi ý nhỏ dưới tiêu đề bảng:
   • dòng > 8 giờ (ngưỡng = CV_DOISOAT_GIOCONG.GioDongGop, mặc định 8; đặt khác bằng window.SB_GIO_GOP) → nút «Chia đều theo ngày»:
     hộp chọn khoảng ngày (mặc định lùi từ ngày của dòng, bỏ Thứ 7 / Chủ nhật), xem trước, rồi tách thành nhiều dòng trong lưới
     (dòng gốc giữ lại phần ngày đầu, các dòng mới chép nội dung / trạng thái / độ khó…). Tổng giờ không đổi. Lưu bằng «Cập nhật» như mọi thay đổi khác.
     Dòng OT không chia ở đây (OT có luồng duyệt việc con riêng). Chỉ hiện nút khi được sửa (qlcvCanWriteDetails).
   • nội dung trùng dòng khác cùng ngày → một dòng chữ nhắc, không nút.
   Không bật hộp hỏi khi lưu, không chặn lưu, không màu cảnh báo (chữ trung tính). Bấm «Ẩn» thì gợi ý của công việc này không hiện lại trong phiên. */
(function ($, w) {
    "use strict";
    if (!$ || w.SBGoiYDongGio) return;
    var LUOI = "#gridDataSubTask";
    function nguong() { var n = Number(w.SB_GIO_GOP); return n > 0 ? n : 8; }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function luoi() { return $(LUOI).data("kendoGrid"); }
    function duocSua() { return typeof w.qlcvCanWriteDetails !== "function" || !!w.qlcvCanWriteDetails(); }   /* chỉ hỏi, không bật thông báo (qlcvGuardDetailWrite báo lỗi khi false) */
    function bao(t, loi) { var f = loi ? (w.showWarningNotify || w.showErrorNotify) : w.showSuccessNotify; if (typeof f === "function") f(t); else if (loi) alert(t); }
    function ngay0(d) { if (!d) return null; d = d instanceof Date ? new Date(d.getTime()) : new Date(d); if (isNaN(d.getTime())) return null; d.setHours(0, 0, 0, 0); return d; }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function vi(d) { return ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear(); }
    var THU = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"];
    function g1(n) { n = Math.round(Number(n || 0) * 100) / 100; return n.toLocaleString("vi-VN"); }
    function chuan(s) { s = String(s || "").trim().toLowerCase(); try { s = s.normalize("NFD").replace(/[̀-ͯ]/g, ""); } catch (e) { } return s.replace(/đ/g, "d").replace(/\s+/g, " "); }
    function cvId() { var $g = $(LUOI), id = $("#sbViecConCbChiTiet").attr("data-cv") || $("#frmQuanLyCongViec #Id").val() || ""; return String(id); }
    var anTheoCv = {};

    function css() {
        if (document.getElementById("sbGydCss")) return;
        var s = document.createElement("style"); s.id = "sbGydCss";
        s.textContent =
            ".gyd{display:flex;flex-direction:column;gap:6px;margin:0 0 8px;padding:8px 10px;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);background:var(--bg-table-header,#f7f9fc);font-size:13px;color:var(--text-color,#374151)}" +
            ".gyd-dau{display:flex;align-items:center;gap:8px;font-weight:600;color:var(--text-title-color,#1f2937)}.gyd-dau i{color:var(--primary-color)}.gyd-dau span{flex:1}" +
            ".gyd-dau button{min-height:32px;min-width:max-content;border:0;background:transparent;color:var(--text-muted-color,#6b7280);font-size:12.5px;padding:0 6px}" +
            ".gyd-dong{display:flex;flex-wrap:wrap;align-items:center;gap:6px 10px;line-height:1.45}.gyd-dong .ten{flex:1 1 220px;min-width:0}" +
            ".gyd-dong .btn{min-height:41px;min-width:max-content;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--primary-color);font-size:13px;padding:0 12px}" +
            ".gyd-dong a{color:var(--primary-color);cursor:pointer}" +
            ".gyd-hop{position:fixed;inset:0;z-index:10070;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".gyd-hop-k{background:var(--color-white,#fff);border-radius:var(--sb-bo-khung,10px);width:min(520px,100%);max-height:90vh;display:flex;flex-direction:column;box-shadow:0 10px 30px rgba(0,0,0,.2)}" +
            ".gyd-hop-dau{display:flex;align-items:center;gap:8px;padding:10px 14px;border-bottom:1px solid var(--border-color-grid,#e5e9ef)}.gyd-hop-dau b{flex:1;font-size:15px;color:var(--text-title-color,#1f2937)}" +
            ".gyd-hop-dau button{min-width:41px;min-height:41px;border:0;background:transparent;font-size:18px;color:var(--text-muted-color,#6b7280)}" +
            ".gyd-hop-than{padding:12px 14px;display:grid;gap:10px;overflow:auto;font-size:13px;color:var(--text-color,#374151)}" +
            ".gyd-hai{display:grid;grid-template-columns:1fr 1fr;gap:10px}.gyd-hop-than label{display:grid;gap:4px;margin:0}" +
            ".gyd-hop-than input[type=date]{min-height:41px;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);padding:0 10px;font-size:13px;background:var(--color-white,#fff);color:var(--text-color,#374151)}" +
            ".gyd-hop-than .chk{display:flex;align-items:center;gap:8px;min-height:41px}.gyd-hop-than .chk input{width:18px;height:18px}" +
            ".gyd-xem{display:grid;gap:4px;max-height:240px;overflow:auto;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);padding:8px 10px;background:var(--bg-table-header,#f7f9fc)}" +
            ".gyd-xem div{display:flex;justify-content:space-between;gap:8px}.gyd-xem b{font-variant-numeric:tabular-nums}" +
            ".gyd-mo{color:var(--text-muted-color,#6b7280);font-size:12.5px;line-height:1.5}" +
            ".gyd-hop-chan{display:flex;justify-content:flex-end;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color-grid,#e5e9ef)}.gyd-hop-chan .btn{min-height:41px;min-width:max-content}" +
            "@media (max-width:767.98px){.gyd-hop{padding:0}.gyd-hop-k{width:100%;height:100%;max-height:none;border-radius:0}.gyd-hop-chan{margin-top:auto}.gyd-hop-chan .btn{flex:1 1 0}.gyd-hai{grid-template-columns:1fr}.gyd-dong .btn{flex:1 1 auto}}";
        document.head.appendChild(s);
    }

    /* các ngày làm việc trong [tu, den]; boCuoiTuan = bỏ Thứ 7 + Chủ nhật */
    function dsNgay(tu, den, boCuoiTuan) {
        var a = [], d = new Date(tu.getTime());
        while (d <= den && a.length < 62) { var t = d.getDay(); if (!boCuoiTuan || (t !== 0 && t !== 6)) a.push(new Date(d.getTime())); d.setDate(d.getDate() + 1); }
        return a;
    }
    /* chia đều theo bước 0,25 giờ, ngày cuối nhận phần dư — tổng đúng bằng giờ gốc */
    function chia(gio, n) {
        if (n <= 0) return [];
        var moi = Math.floor(gio / n * 4) / 4, a = [], tong = 0;
        for (var i = 0; i < n; i++) { a.push(moi); tong += moi; }
        a[n - 1] = Math.round((a[n - 1] + gio - tong) * 100) / 100;
        return a;
    }
    function lui(den, soNgay, boCuoiTuan) {   /* lùi từ «den» cho đủ soNgay ngày làm việc */
        var d = new Date(den.getTime()), dem = 0, k = 0;
        while (k++ < 120) { var t = d.getDay(); if (!boCuoiTuan || (t !== 0 && t !== 6)) { dem++; if (dem >= soNgay) break; } d.setDate(d.getDate() - 1); }
        return d;
    }

    function hopChia(uid) {
        var g = luoi(); if (!g) return; var x = g.dataSource.getByUid(uid); if (!x) return;
        if (!duocSua()) { bao("Bạn không sửa được công việc này.", 1); return; }
        var gio = Number(x.SoGioCong) || 0, n0 = Math.max(2, Math.ceil(gio / nguong()));
        var den = ngay0(x.NgayHoanThanh) || ngay0(new Date()), tu = lui(den, n0, true);
        var $m = $("<div class='gyd-hop' role='dialog' aria-modal='true' aria-label='Chia đều theo ngày'><div class='gyd-hop-k'>" +
            "<div class='gyd-hop-dau'><b>Chia đều theo ngày</b><button type='button' class='gyd-x' aria-label='Đóng'>✕</button></div>" +
            "<div class='gyd-hop-than'><div class='gyd-mo'>«" + E(x.TenCongViecCon || "") + "» — <b>" + g1(gio) + " giờ</b>. Chia thành nhiều dòng, mỗi ngày một dòng, tổng giờ không đổi. Không bắt buộc — chỉ giúp đối chiếu với chấm công dễ hơn.</div>" +
            "<div class='gyd-hai'><label>Từ ngày<input type='date' class='gyd-tu'></label><label>Đến ngày<input type='date' class='gyd-den'></label></div>" +
            "<label class='chk'><input type='checkbox' class='gyd-cn' checked> Bỏ Thứ 7, Chủ nhật</label>" +
            "<div class='gyd-xem' aria-live='polite'></div>" +
            "<div class='gyd-mo'>Sau khi chia, bấm «Cập nhật» của công việc để lưu (như mọi thay đổi khác). Chưa lưu thì đóng popup là bỏ.</div></div>" +
            "<div class='gyd-hop-chan'><button type='button' class='btn btn-light gyd-x'>Huỷ</button><button type='button' class='btn btn-primary gyd-ok'>Chia</button></div></div></div>");
        $m.find(".gyd-tu").val(iso(tu)); $m.find(".gyd-den").val(iso(den));
        var ke = [];
        function xem() {
            var a = ngay0($m.find(".gyd-tu").val()), b = ngay0($m.find(".gyd-den").val()), ngays = a && b && a <= b ? dsNgay(a, b, $m.find(".gyd-cn").prop("checked")) : [];
            var gs = chia(gio, ngays.length);
            ke = ngays.map(function (d, i) { return { ngay: d, gio: gs[i] }; });
            var ok = ke.length >= 2 && ke.every(function (k) { return k.gio > 0; });
            $m.find(".gyd-xem").html(!a || !b || a > b ? "Chọn khoảng ngày hợp lệ." : ke.length < 2 ? "Cần ít nhất 2 ngày để chia." : !ok ? "Mỗi ngày phải có giờ > 0 — rút bớt số ngày." :
                ke.map(function (k) { return "<div><span>" + THU[k.ngay.getDay()] + " " + vi(k.ngay) + "</span><b>" + g1(k.gio) + " giờ</b></div>"; }).join("") +
                "<div style='border-top:1px solid var(--border-color-grid,#e5e9ef);padding-top:4px'><span>" + ke.length + " dòng</span><b>" + g1(gio) + " giờ</b></div>");
            $m.find(".gyd-ok").prop("disabled", !ok);
        }
        function dong() { $(document).off("keydown.gyd"); $m.remove(); }
        $m.on("change input", "input", xem);
        $m.on("click", ".gyd-x", dong).on("mousedown", function (e) { if (e.target === $m[0]) dong(); });
        $(document).on("keydown.gyd", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } });
        $m.find(".gyd-ok").on("click", function () {
            var g2 = luoi(), x2 = g2 && g2.dataSource.getByUid(uid); if (!x2 || ke.length < 2) return dong();
            if (g2.tbody.find(".k-edit-cell").length) g2.closeCell();
            var mau = x2.toJSON ? x2.toJSON() : $.extend({}, x2);
            x2.set("SoGioCong", ke[0].gio); x2.set("NgayHoanThanh", ke[0].ngay);
            var vt = g2.dataSource.indexOf(x2);
            ke.slice(1).forEach(function (k, i) {
                g2.dataSource.insert(vt + 1 + i, {
                    Id: "00000000-0000-0000-0000-000000000000", CongViecId: mau.CongViecId, TenCongViecCon: mau.TenCongViecCon, SoGioCong: k.gio, NgayHoanThanh: k.ngay,
                    ClientTrangThaiCongViec: mau.ClientTrangThaiCongViec || { Text: "", Value: "" }, TrangThaiId: mau.TrangThaiId == null ? null : mau.TrangThaiId,
                    Weight: mau.Weight == null ? 1 : mau.Weight, Priority: mau.Priority == null ? 2 : mau.Priority, ReturnCount: 0, BlockedFlag: !!mau.BlockedFlag,
                    IsOT: false, LyDoOT: "", GhiChu: mau.GhiChu || null, LAT: mau.LAT == null ? null : mau.LAT, LON: mau.LON == null ? null : mau.LON
                });
            });
            dong(); ve();
            bao("Đã chia thành " + ke.length + " dòng — bấm «Cập nhật» để lưu.");
        });
        $m.appendTo("body"); xem(); setTimeout(function () { $m.find(".gyd-tu").trigger("focus"); }, 30);
    }

    function ve() {
        var g = luoi(); if (!g) return; css();
        var id = cvId(), $k = $("#sbGoiYDongGio");
        if (!$k.length) { $k = $("<div id='sbGoiYDongGio' class='gyd' role='note' hidden></div>"); var $neo = $("#subTaskHoursLimitWarning"); if ($neo.length) $k.insertAfter($neo); else $k.insertBefore($(LUOI).closest(".table-responsive").length ? $(LUOI).closest(".table-responsive") : $(LUOI)); }
        if (anTheoCv[id]) { $k.prop("hidden", true); return; }
        var ds = g.dataSource.data(), N = nguong(), sua = duocSua(), dongs = [];
        /* trùng: cùng nội dung (bỏ dấu, bỏ hoa) + cùng ngày */
        var nhom = {};
        ds.forEach(function (x) {
            var t = chuan(x.TenCongViecCon), d = ngay0(x.NgayHoanThanh); if (!t || !d) return;
            var k = t + "|" + iso(d); (nhom[k] = nhom[k] || []).push(x);
        });
        Object.keys(nhom).forEach(function (k) {
            var a = nhom[k]; if (a.length < 2) return;
            dongs.push("<div class='gyd-dong'><span class='ten'><i class='fas fa-clone' aria-hidden='true'></i> " + a.length + " dòng cùng nội dung «" + E(String(a[0].TenCongViecCon || "").trim()) + "» ngày " + vi(ngay0(a[0].NgayHoanThanh)) +
                " — nếu nhập hai lần thì xoá bớt một dòng; làm hai lần thật thì cứ để.</span><a data-gyd-toi='" + a[1].uid + "'>Xem dòng</a></div>");
        });
        ds.forEach(function (x) {
            var gio = Number(x.SoGioCong) || 0; if (gio <= N) return;
            var nut = sua && !x.IsOT ? "<button type='button' class='btn' data-gyd-chia='" + x.uid + "'><i class='fas fa-columns' aria-hidden='true'></i> Chia đều theo ngày</button>" : "";
            dongs.push("<div class='gyd-dong'><span class='ten'><i class='far fa-clock' aria-hidden='true'></i> «" + E(String(x.TenCongViecCon || "").trim() || "(chưa đặt tên)") + "» một dòng <b>" + g1(gio) + " giờ</b>" +
                (x.IsOT ? " — dòng OT giữ nguyên để người duyệt xem; nếu làm nhiều ngày, sửa từng dòng OT theo ngày" : " — nếu làm nhiều ngày, chia theo ngày cho dễ đối chiếu chấm công") + ".</span>" + nut + "<a data-gyd-toi='" + x.uid + "'>Xem dòng</a></div>");
        });
        if (!dongs.length) { $k.prop("hidden", true).empty(); return; }
        $k.html("<div class='gyd-dau'><i class='fas fa-lightbulb' aria-hidden='true'></i><span>Gợi ý (không bắt buộc)</span><button type='button' class='gyd-an' title='Ẩn gợi ý của công việc này'>Ẩn</button></div>" + dongs.slice(0, 8).join("") +
            (dongs.length > 8 ? "<div class='gyd-mo'>… và " + (dongs.length - 8) + " gợi ý nữa.</div>" : "")).prop("hidden", false);
    }
    var hen = 0;
    function lich() { clearTimeout(hen); hen = setTimeout(ve, 120); }
    function gan() {
        var g = luoi(); if (!g || g.__gyd) return !!g; g.__gyd = 1;
        g.bind("dataBound", lich); g.dataSource.bind("change", lich);
        lich(); return true;
    }
    $(document).on("click", "#sbGoiYDongGio [data-gyd-chia]", function () { hopChia(this.getAttribute("data-gyd-chia")); });
    $(document).on("click", "#sbGoiYDongGio .gyd-an", function () { anTheoCv[cvId()] = 1; $("#sbGoiYDongGio").prop("hidden", true); });
    $(document).on("click", "#sbGoiYDongGio [data-gyd-toi]", function () {
        var uid = this.getAttribute("data-gyd-toi"), g = luoi(); if (!g) return;
        var $tr = g.tbody.children("tr[data-uid='" + uid + "']"); if (!$tr.length) return;
        $tr[0].scrollIntoView({ block: "nearest", behavior: "smooth" }); $tr.addClass("st-time-highlight"); setTimeout(function () { $tr.removeClass("st-time-highlight"); }, 1800);
    });
    w.SBGoiYDongGio = { gan: gan, ve: ve, chia: chia, dsNgay: dsNgay };
    /* popup nạp bằng AJAX: thử gắn khi trang sẵn sàng và mỗi lần có nội dung mới */
    $(function () { if (!gan()) { var k = 0, t = setInterval(function () { if (gan() || ++k > 40) clearInterval(t); }, 250); } });
})(window.jQuery, window);
