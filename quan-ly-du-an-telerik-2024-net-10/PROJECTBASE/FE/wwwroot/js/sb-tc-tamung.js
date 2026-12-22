/* =====================================================================================================
   13/12/2026 — Tạm ứng – Quyết toán TU-A: phần thêm của trang «Đề nghị tạm ứng» (/QuanLyTamUng/Lap).
   · khối «Khoản mục & định khoản theo dòng» (#tuDong): khoản mục chi phí (danh mục phân loại chi phí Đợt 8), TK Nợ / Có, ghi chú kế toán,
     định khoản tổng hợp + kiểm cân với tổng tạm ứng; Lưu một lần (chỉ khi có quyền Cập nhật «Quản lý tạm ứng»); lịch sử.
   · khung phải: tổng quan tạm ứng dự án (#tuTong) theo dự án đang chọn trên form + tiến độ xử lý (#tuTienDo, DM_QUANLYTAMUNG_LICHSU).
   Dữ liệu: POST /QuanLyTamUng/TamUngDongApi/{tong|dong|ls|luu-dong} → sp_TC_TamUng. Không đổi số tiền / luồng duyệt.
   TU-B: SBTcTamUng.thanhToan() cho /QuanLyThanhToanTamUng/Lap — đã tạm ứng ↔ thực tế từng dòng, định khoản đề nghị, tình hình tạm ứng gốc (lệnh tt-*).
   ===================================================================================================== */
(function (w, $) {
    "use strict";
    if (!$ || w.SBTcTamUng) return;
    var API = "/QuanLyTamUng/TamUngDongApi/";
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v) { var n = Number(v); return isFinite(n) ? n : 0; }
    function tien(v) { return Math.round(so(v)).toLocaleString("vi-VN") + " đ"; }
    function goi(lenh, body) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify(body || {}) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject(r && r.Message && !/<|^Lỗi (API|hệ thống|kết nối)/.test(r.Message) ? r.Message : "Chưa thực hiện được, hãy thử lại.").promise(); },
                  function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    function bao(ok, m) { if (w.toastr) w.toastr[ok ? "success" : "error"](m); else if (w.showSuccessNotify && ok) w.showSuccessNotify(m); else if (w.showErrorNotify && !ok) w.showErrorNotify(m); else if (!ok) w.alert(m); }
    var CSS = ".tut-bang{width:100%;border-collapse:collapse;font-size:13px}.tut-bang th{background:color-mix(in srgb,var(--primary-color,#2563eb) 8%,transparent);font-weight:600;padding:6px 8px;text-align:left;white-space:nowrap}" +
        ".tut-bang td{padding:5px 8px;border-top:1px solid var(--border-color,#e5e7eb);vertical-align:middle}.tut-bang td.so{text-align:right;font-variant-numeric:tabular-nums;white-space:nowrap}" +
        ".tut-bang select,.tut-bang input{min-height:34px;border:1px solid var(--border-color,#e5e7eb);border-radius:6px;padding:0 6px;background:var(--bg-card,#fff);color:inherit;width:100%}" +
        ".tut-bang select{min-width:170px}.tut-bang input.tk{width:76px;min-width:76px;text-align:center}.tut-bang input.gc{min-width:140px}.tut-bang tr.tong td{font-weight:700}" +
        ".tut-cuon{overflow:auto}.tut-h{display:flex;flex-wrap:wrap;gap:8px;align-items:center;justify-content:space-between;margin-bottom:8px}.tut-h h3{margin:0}" +
        ".tut-nuts{display:flex;flex-wrap:wrap;gap:8px}.tut-nuts .btn{min-height:var(--sb-nut,41px);min-width:max-content;display:inline-flex;align-items:center;gap:6px}" +
        ".tut-so{display:grid;grid-template-columns:1fr auto;gap:4px 8px;font-size:13px}.tut-so span{color:var(--text-muted,#6b7280)}.tut-so b{text-align:right;font-variant-numeric:tabular-nums}" +
        ".tut-thanh{height:8px;border-radius:4px;background:color-mix(in srgb,var(--border-color,#e5e7eb) 60%,transparent);overflow:hidden;margin:6px 0 10px}.tut-thanh i{display:block;height:100%;background:var(--primary-color,#2563eb)}" +
        ".tut-ds{display:flex;flex-direction:column;gap:6px;max-height:320px;overflow:auto;margin-top:8px}.tut-ds a{display:grid;grid-template-columns:1fr auto;gap:2px 8px;padding:6px 10px;min-height:var(--sb-nut,41px);border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);color:inherit;text-decoration:none}" +
        ".tut-ds a:hover{border-color:var(--primary-color,#2563eb)}.tut-ds a.nay{border-color:var(--primary-color,#2563eb);background:color-mix(in srgb,var(--primary-color,#2563eb) 6%,transparent)}.tut-ds small{grid-column:1/-1;color:var(--text-muted,#6b7280)}" +
        ".tut-tt{display:inline-block;padding:0 8px;border-radius:10px;font-size:12px;font-weight:600;background:color-mix(in srgb,var(--text-muted,#6b7280) 14%,transparent)}.tut-tt.ok{background:color-mix(in srgb,var(--color-success,#16a34a) 16%,transparent);color:var(--color-success-text,#15803d)}" +
        ".tut-tt.canh{background:color-mix(in srgb,var(--color-warning,#f59e0b) 18%,transparent);color:var(--color-warning-text,#b45309)}" +
        ".tut-buoc{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:0}.tut-buoc li{display:grid;grid-template-columns:var(--sb-icon,25px) 1fr;gap:8px;padding:4px 0;font-size:13px;position:relative}" +
        ".tut-buoc li i{width:22px;height:22px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-size:11px;background:var(--primary-color,#2563eb);color:var(--primary-color-contrast,#fff)}" +
        ".tut-buoc li.tra i{background:var(--color-danger,#dc2626)}.tut-buoc small{color:var(--text-muted,#6b7280);display:block}" +
        ".tut-canh{border-left:4px solid var(--color-warning,#f59e0b);background:color-mix(in srgb,var(--color-warning,#f59e0b) 8%,transparent);border-radius:8px;padding:6px 10px;font-size:13px;margin-top:8px}" +
        ".tut-goi{color:var(--text-muted,#6b7280);font-size:12px;margin:6px 0 0}" +
        ".tut-nen{position:fixed;inset:0;z-index:10060;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}.tut-hop{background:var(--bg-card,#fff);color:var(--text-main,#1f2937);border-radius:var(--sb-bo-khung,10px);width:min(760px,100%);max-height:86vh;display:flex;flex-direction:column}" +
        ".tut-hop header{display:flex;align-items:center;justify-content:space-between;min-height:var(--sb-cao-thanh,62px);padding:0 14px;border-bottom:1px solid var(--border-color,#e5e7eb)}.tut-hop header h3{margin:0;font-size:16px}.tut-hop .nd{padding:12px 14px;overflow:auto}" +
        "@media (max-width:767.98px){.tut-nen{padding:0}.tut-hop{width:100%;height:100%;max-height:none;border-radius:0}}";

    var DM = [], DONG = null, DOI = false, opt = {};
    function napCss() { if (!$("#tutCss").length) $("<style id='tutCss'>").text(CSS).appendTo("head"); }
    function dd() { return $("#DuAnId").data("kendoDropDownList"); }
    function tongForm() { var n = $("#TongTienTamUng").data("kendoNumericTextBox"); return n ? so(n.value()) : 0; }

    /* ---------- tổng quan dự án ---------- */
    var seq = 0;
    function veTong() {
        var d = dd(), duAn = d && d.value(), n = ++seq;
        if (!duAn || /^0{8}-/.test(duAn)) { $("#tuTong").html("<h3><i class='fas fa-chart-pie' aria-hidden='true'></i> Tình hình tạm ứng dự án</h3><span class='text-muted'>Chọn dự án để xem tình hình tạm ứng.</span>"); return; }
        $("#tuTong").html("<span class='text-muted'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</span>");
        goi("tong", { DuAnId: duAn, Id: opt.id }).done(function (t) {
            if (n !== seq) return;
            if (t.DanhMucKhoan && !DM.length) DM = t.DanhMucKhoan;
            if (!t.CoDuAn) { $("#tuTong").html("<span class='text-muted'>Không tìm thấy dự án.</span>"); return; }
            var kh = so(t.KeHoachChiPhi), duyet = so(t.DaDuyet), pt = kh ? Math.min(100, duyet * 100 / kh) : 0, phieu = tongForm();
            var ds = t.Ds || [];
            $("#tuTong").html("<h3><i class='fas fa-chart-pie' aria-hidden='true'></i> Tình hình tạm ứng dự án</h3>" +
                "<div class='mb-1'><b>" + E(t.MaDuAn || "") + "</b> " + E(t.TenDuAn || "") + "</div>" +
                "<div class='tut-so'><span>Kế hoạch chi phí (toàn kỳ)</span><b>" + (kh ? tien(kh) : "Chưa có") + "</b>" +
                "<span>Đã đề nghị tạm ứng</span><b>" + tien(t.DaDeNghi) + "</b>" +
                "<span>Đã duyệt</span><b>" + tien(duyet) + "</b>" +
                "<span>Đã chi</span><b>" + tien(t.DaChi) + "</b>" +
                "<span>Đã thanh toán / quyết toán</span><b>" + tien(t.DaThanhToan) + "</b>" +
                "<span>Còn treo chưa quyết toán</span><b class='" + (so(t.ConTreo) > 0 ? "text-danger" : "") + "'>" + tien(t.ConTreo) + "</b></div>" +
                (kh ? "<div class='tut-thanh' title='Đã duyệt / kế hoạch chi phí'><i style='width:" + pt.toFixed(1) + "%'></i></div>" : "") +
                (!opt.id && phieu > 0 && kh && duyet + phieu > kh ? "<div class='tut-canh'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Tạm ứng đã duyệt + phiếu này vượt kế hoạch chi phí " + tien(duyet + phieu - kh) + ".</div>" : "") +
                (so(t.SoTreoQuaHan) ? "<div class='tut-canh'><i class='far fa-clock' aria-hidden='true'></i> " + t.SoTreoQuaHan + " khoản tạm ứng quá 30 ngày chưa quyết toán.</div>" : "") +
                "<div class='tut-goi'>Các tạm ứng của dự án (" + ds.length + ")</div><div class='tut-ds'>" + (ds.length ? ds.map(function (x) {
                    var treo = x.IsDuyet && so(x.SoTien) > so(x.DaTT);
                    return "<a href='/QuanLyTamUng/Lap?id=" + x.Id + "' class='" + (x.LaPhieuNay ? "nay" : "") + "'><span>" + E(x.So || "") + " · " + E(x.NguoiYeuCau || "") + "</span><b>" + tien(x.SoTien) + "</b>" +
                        "<small>" + E(x.Ngay || "") + " · <span class='tut-tt " + (x.IsDuyet ? (treo ? "canh" : "ok") : "") + "'>" + (x.IsDuyet ? (treo ? "Đã duyệt · còn treo " + tien(so(x.SoTien) - so(x.DaTT)) : "Đã quyết toán") : "Chờ duyệt") + "</span>" +
                        (x.LyDo ? " · " + E(x.LyDo) : "") + "</small></a>";
                }).join("") : "<span class='text-muted'>Chưa có tạm ứng nào.</span>") + "</div>");
        }).fail(function (m) { if (n === seq) $("#tuTong").html("<span class='text-muted'>" + E(m) + "</span>"); });
    }

    /* ---------- dòng + định khoản ---------- */
    function napDong() {
        if (!opt.id) {
            $("#tuDong").html("<h3><i class='fas fa-list-alt' aria-hidden='true'></i> Khoản mục & định khoản theo dòng</h3><span class='text-muted'>Gửi / lưu đề nghị trước, sau đó mở lại phiếu để gắn khoản mục chi phí và tài khoản Nợ / Có cho từng dòng.</span>");
            return;
        }
        goi("dong", { Id: opt.id }).done(function (d) { DONG = d; if (d.DanhMucKhoan) DM = d.DanhMucKhoan; DOI = false; veDong(); veTienDo(); })
            .fail(function (m) { $("#tuDong").html("<span class='text-muted'>" + E(m) + "</span>"); });
    }
    function chonKm(v, i) {
        if (!opt.sua) { var k = DM.filter(function (x) { return x.Ma === v; })[0]; return k ? E(k.Ten) : "<span class='text-muted'>—</span>"; }
        return "<select data-i='" + i + "' data-f='KhoanMuc' aria-label='Khoản mục chi phí'><option value=''>— Chọn khoản mục —</option>" +
            DM.map(function (x) { return "<option value='" + x.Ma + "'" + (x.Ma === v ? " selected" : "") + ">" + E(x.Ten) + "</option>"; }).join("") + "</select>";
    }
    function o(v, i, f, lop) { return opt.sua ? "<input type='text' class='" + lop + "' data-i='" + i + "' data-f='" + f + "' value='" + E(v || "") + "'" + (lop === "tk" ? " inputmode='numeric' maxlength='12'" : " maxlength='500'") + ">" : E(v || ""); }
    function dinhKhoan() {
        var g = {};
        (DONG.Dong || []).forEach(function (x) { var k = (x.TKNo || "") + "|" + (x.TKCo || ""); g[k] = (g[k] || 0) + so(x.ThanhTien); });
        return Object.keys(g).sort().map(function (k) { var p = k.split("|"); return { TKNo: p[0], TKCo: p[1], SoTien: g[k] }; });
    }
    function veDong() {
        var l = DONG.Dong || [], dk = dinhKhoan(), tongDong = l.reduce(function (a, x) { return a + so(x.ThanhTien); }, 0), tongDk = dk.reduce(function (a, x) { return a + x.SoTien; }, 0);
        var thieuKm = l.filter(function (x) { return !x.KhoanMuc; }).length;
        $("#tuDong").html("<div class='tut-h'><h3><i class='fas fa-list-alt' aria-hidden='true'></i> Khoản mục & định khoản theo dòng</h3><div class='tut-nuts'>" +
            "<button type='button' class='btn btn-light border' data-k='ls'><i class='fas fa-history' aria-hidden='true'></i>Lịch sử</button>" +
            (opt.sua ? "<button type='button' class='btn btn-light border' data-k='apkm'><i class='fas fa-magic' aria-hidden='true'></i>Gán một khoản mục cho dòng trống</button>" +
                "<button type='button' class='btn btn-primary' data-k='luu'" + (DOI ? "" : " disabled") + "><i class='far fa-save' aria-hidden='true'></i>Lưu khoản mục & định khoản</button>" : "") + "</div></div>" +
            (l.length ? "<div class='tut-cuon'><table class='tut-bang'><thead><tr><th>#</th><th>Nội dung</th><th class='so'>Thành tiền</th><th>Khoản mục chi phí</th><th>TK Nợ</th><th>TK Có</th><th>Ghi chú kế toán</th></tr></thead><tbody>" +
                l.map(function (x, i) {
                    return "<tr><td>" + (i + 1) + "</td><td>" + E(x.NoiDung || "") + (x.DonViTinh ? " <small class='text-muted'>(" + E(x.SoLuong) + " " + E(x.DonViTinh) + ")</small>" : "") + "</td><td class='so'>" + tien(x.ThanhTien) + "</td>" +
                        "<td>" + chonKm(x.KhoanMuc, i) + "</td><td>" + o(x.TKNo, i, "TKNo", "tk") + "</td><td>" + o(x.TKCo, i, "TKCo", "tk") + "</td><td>" + o(x.GhiChuKT, i, "GhiChuKT", "gc") + "</td></tr>";
                }).join("") + "<tr class='tong'><td></td><td>Tổng</td><td class='so'>" + tien(tongDong) + "</td><td colspan='4'></td></tr></tbody></table></div>"
                : "<span class='text-muted'>Phiếu chưa có dòng chi tiết.</span>") +
            (l.length ? "<h3 class='mt-3' style='font-size:14px'><i class='fas fa-balance-scale' aria-hidden='true'></i> Định khoản tổng hợp</h3><div class='tut-cuon'><table class='tut-bang' style='max-width:520px'><thead><tr><th>Nợ</th><th>Có</th><th class='so'>Số tiền</th></tr></thead><tbody>" +
                dk.map(function (x) { return "<tr><td>" + E(x.TKNo) + "</td><td>" + E(x.TKCo) + "</td><td class='so'>" + tien(x.SoTien) + "</td></tr>"; }).join("") +
                "<tr class='tong'><td colspan='2'>Tổng Nợ = Tổng Có</td><td class='so'>" + tien(tongDk) + "</td></tr></tbody></table></div>" +
                (Math.abs(tongDk - so(DONG.SoTien)) > 0.5 ? "<div class='tut-canh'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Tổng định khoản " + tien(tongDk) + " khác số tiền tạm ứng " + tien(DONG.SoTien) + " — kiểm tra lại bảng chi tiết.</div>" : "") +
                (thieuKm ? "<div class='tut-canh'><i class='fas fa-tag' aria-hidden='true'></i> " + thieuKm + " dòng chưa gắn khoản mục chi phí.</div>" : "") +
                "<p class='tut-goi'>Gợi ý: tạm ứng Nợ 141 / Có 111 (tiền mặt) hoặc 112 (chuyển khoản). Khoản mục dùng chung danh mục phân loại chi phí dự án. Chỉ phân loại, không đổi số tiền.</p>" : ""));
    }
    function veTienDo() {
        var l = (DONG && DONG.TienDo) || [];
        $("#tuTienDo").removeAttr("hidden").html("<h3><i class='fas fa-stream' aria-hidden='true'></i> Tiến độ xử lý</h3>" + (l.length ? "<ul class='tut-buoc'>" + l.map(function (x) {
            var tra = /trả/i.test(x.Action || "");
            return "<li class='" + (tra ? "tra" : "") + "'><i class='fas " + (tra ? "fa-undo" : /duyệt|hoàn/i.test(x.Action || "") ? "fa-check" : "fa-arrow-right") + "' aria-hidden='true'></i><span><b>" + E(x.Action || "") + "</b> · " + E(x.NguoiLam || "") +
                (x.NguoiNhan && x.NguoiNhan !== x.NguoiLam ? " → " + E(x.NguoiNhan) : "") + "<small>" + E(x.Ngay || "") + (x.LyDoTraVe ? " · " + E(x.LyDoTraVe) : "") + "</small></span></li>";
        }).join("") + "</ul>" : "<span class='text-muted'>Chưa có thao tác.</span>") +
            "<div class='tut-so mt-2'><span>Trạng thái</span><b>" + (DONG.TamUngKyTruoc !== undefined ? (DONG.IsDuyet ? "Đã duyệt" : "Đang xử lý") : DONG.IsDuyet ? (DONG.TrangThaiChiId == 1 ? "Đã duyệt · đã chi" : "Đã duyệt · chờ chi") : "Đang xử lý") + "</b></div>" +
            (DONG.TamUngKyTruoc === undefined && DONG.IsDuyet && opt.id ? "<div class='tut-nuts mt-2'><a class='btn btn-light border' href='/QuanLyThanhToanTamUng/Lap?tamung=" + opt.id + "'><i class='fas fa-file-invoice' aria-hidden='true'></i>Lập thanh toán tạm ứng</a>" +
                (DONG.TrangThaiChiId != 1 ? "<a class='btn btn-light border' data-tut-chi hidden href='/QuanLyChi/LapPhieu?tamung=" + opt.id + "'><i class='fas fa-money-check-alt' aria-hidden='true'></i>Lập phiếu chi</a>" : "") + "</div>" : "") +
            (DONG.TamUngKyTruoc !== undefined && DONG.IsDuyet && so(DONG.BoSung) > 0 && ttOpt.id ? "<div class='tut-nuts mt-2'><a class='btn btn-light border' data-tut-chi hidden href='/QuanLyChi/LapPhieu?tttu=" + ttOpt.id + "'><i class='fas fa-money-check-alt' aria-hidden='true'></i>Lập phiếu chi bổ sung " + tien(DONG.BoSung) + "</a></div>" : ""));
        /* TU-C: nút lập phiếu chi chỉ hiện khi có quyền Thêm «Quản lý chi» */
        if ($("#tuTienDo [data-tut-chi]").length) $.ajax({ url: "/Home/QuyenChiTiet", data: { ds: "quanlychicontroller" }, dataType: "json", global: false })
            .done(function (r) { var q = r && r.Data && r.Data.quanlychicontroller; if (q && q.Them) $("#tuTienDo [data-tut-chi]").removeAttr("hidden"); });
    }
    function hop(tieu, nd) {
        $(".tut-nen").remove();
        var $n = $("<div class='tut-nen'><div class='tut-hop' role='dialog' aria-modal='true'><header><h3>" + E(tieu) + "</h3><button type='button' class='close' data-dong aria-label='Đóng'>&times;</button></header><div class='nd'>" + nd + "</div></div></div>").appendTo("body");
        $n.on("click", function (e) { if (e.target === this || $(e.target).closest("[data-dong]").length) $n.remove(); });
        return $n;
    }

    function lap(o) {
        opt = o || {}; napCss();
        $(document).off("keydown.tut").on("keydown.tut", function (e) { if (e.key === "Escape" && $(".tut-nen").length) { e.preventDefault(); e.stopImmediatePropagation(); $(".tut-nen").remove(); } });
        $("#tuDong").off(".tut")
            .on("change.tut", "[data-f]", function () {
                var x = DONG.Dong[+this.getAttribute("data-i")], f = this.getAttribute("data-f"), v = $.trim(this.value);
                if ((f === "TKNo" || f === "TKCo") && /\D/.test(v)) { bao(false, "Tài khoản chỉ gồm chữ số (vd 141, 1111, 112)."); this.value = x[f] || ""; return; }
                x[f] = v; DOI = true; veDong();
            })
            .on("click.tut", "[data-k='apkm']", function () {
                var $n = hop("Gán khoản mục cho các dòng chưa có", "<label style='display:block;font-weight:600'>Khoản mục <select data-km style='width:100%;min-height:41px;border:1px solid var(--border-color,#e5e7eb);border-radius:8px'>" +
                    DM.map(function (x) { return "<option value='" + x.Ma + "'>" + E(x.Ten) + "</option>"; }).join("") + "</select></label><div class='tut-nuts mt-3' style='justify-content:flex-end'><button type='button' class='btn btn-light border' data-dong>Huỷ</button><button type='button' class='btn btn-primary' data-ok>Áp dụng</button></div>");
                $n.on("click", "[data-ok]", function () { var v = $n.find("[data-km]").val(); (DONG.Dong || []).forEach(function (x) { if (!x.KhoanMuc) x.KhoanMuc = v; }); DOI = true; $n.remove(); veDong(); });
            })
            .on("click.tut", "[data-k='luu']", function () {
                var $b = $(this).prop("disabled", true);
                goi("luu-dong", { Id: opt.id, Dong: (DONG.Dong || []).map(function (x) { return { ChiTietId: x.ChiTietId, KhoanMuc: x.KhoanMuc || null, TKNo: x.TKNo || null, TKCo: x.TKCo || null, GhiChu: x.GhiChuKT || null }; }) })
                    .done(function (d) { DONG = d; DOI = false; veDong(); bao(true, "Đã lưu khoản mục & định khoản."); })
                    .fail(function (m) { $b.prop("disabled", false); bao(false, m); });
            })
            .on("click.tut", "[data-k='ls']", function () {
                goi("ls", { Id: opt.id }).done(function (r) {
                    var l = (r && r.Ds) || [], ten = function (j) { try { var x = JSON.parse(j || "{}"), k = DM.filter(function (m) { return m.Ma === x.KhoanMuc; })[0]; return [k ? k.Ten : x.KhoanMuc, x.TKNo ? "Nợ " + x.TKNo : "", x.TKCo ? "Có " + x.TKCo : "", x.GhiChu].filter(Boolean).join(" · ") || "—"; } catch (e) { return "—"; } };
                    hop("Lịch sử khoản mục & định khoản", l.length ? "<div class='tut-cuon'><table class='tut-bang'><thead><tr><th>Thời gian</th><th>Người</th><th>Dòng</th><th>Trước</th><th>Sau</th></tr></thead><tbody>" +
                        l.map(function (x) { return "<tr><td>" + E(x.Ngay) + "</td><td>" + E(x.Nguoi) + "</td><td>" + E(x.NoiDung || "") + "</td><td>" + E(ten(x.TruocJson)) + "</td><td>" + E(ten(x.SauJson)) + "</td></tr>"; }).join("") + "</tbody></table></div>"
                        : "<span class='text-muted'>Chưa có thay đổi.</span>");
                }).fail(function (m) { bao(false, m); });
            });
        $(w).off("beforeunload.tut").on("beforeunload.tut", function (e) { if (DOI) { e.preventDefault(); return ""; } });
        napDong();
        var d = dd();
        if (d) { d.bind("change", veTong); if (d.dataSource && d.dataSource.data().length === 0 && d.value()) d.dataSource.one("change", veTong); }
        var nTong = $("#TongTienTamUng").data("kendoNumericTextBox"); if (nTong) nTong.bind("change", function () { if (!opt.id) veTong(); });
        veTong();
    }
    /* =================== TU-B: trang «Thanh toán tạm ứng» =================== */
    var TT = null, ttOpt = {}, ttSeq = 0;
    var TKNO = { THUENGOAI: "154", VATTU: "154", NHANCONG: "154", KHAC_TK: "154", XT_A: "642", XT_B: "642", VH: "642" };
    function ttApi(lenh, body) {
        return $.ajax({ url: "/QuanLyThanhToanTamUng/TamUngDongApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify(body || {}) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject(r && r.Message && !/<|^Lỗi (API|hệ thống|kết nối)/.test(r.Message) ? r.Message : "Chưa thực hiện được, hãy thử lại.").promise(); },
                  function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    function tongTT() { var n = $("#TongTienTamUng").data("kendoNumericTextBox"); return n ? so(n.value()) : 0; }
    function veTtTong() {
        var tu = $("#TamUngId").val() || (TT && TT.TamUngId) || ttOpt.tamung, n = ++ttSeq;
        if (!tu || /^0{8}-/.test(tu)) { $("#tuTong").html("<h3><i class='fas fa-receipt' aria-hidden='true'></i> Tình hình tạm ứng gốc</h3><span class='text-muted'>Chọn chứng từ tạm ứng gốc trên phiếu để xem tình hình quyết toán.</span>"); return; }
        $("#tuTong").html("<span class='text-muted'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</span>");
        ttApi("tt-tong", { Id: ttOpt.id, TamUngId: tu }).done(function (t) {
            if (n !== ttSeq) return;
            if (!t.CoTamUng) { $("#tuTong").html("<span class='text-muted'>Không tìm thấy tạm ứng gốc.</span>"); return; }
            var phieu = ttOpt.id ? so(TT && TT.SoTien) : tongTT(), con = so(t.SoTien) - so(t.DaThanhToanKhac), ket = con - phieu;
            var lan = t.LanThanhToan || [], dg = t.DongTamUng || [];
            $("#tuTong").html("<h3><i class='fas fa-receipt' aria-hidden='true'></i> Tình hình tạm ứng gốc</h3>" +
                "<div class='mb-1'><a href='/QuanLyTamUng/Lap?id=" + t.TamUngId + "'><b>" + E(t.SoTamUng || "") + "</b></a> · " + E(t.NguoiYeuCau || "") + " · " + E(t.Ngay || "") + "</div>" +
                (t.MaDuAn ? "<div class='mb-1 text-muted'>" + E(t.MaDuAn) + " " + E(t.TenDuAn || "") + "</div>" : "") +
                "<div class='tut-so'><span>Số đã tạm ứng</span><b>" + tien(t.SoTien) + "</b>" +
                "<span>Đã quyết toán các lần trước</span><b>" + tien(t.DaThanhToanKhac) + "</b>" +
                "<span>Còn phải quyết toán</span><b>" + tien(con) + "</b>" +
                "<span>Phiếu này (thực tế chi)</span><b>" + tien(phieu) + "</b>" +
                "<span>Kết quả</span><b class='" + (Math.abs(ket) < 1 ? "" : ket > 0 ? "text-warning" : "text-danger") + "'>" + (Math.abs(ket) < 1 ? "Đủ" : ket > 0 ? "Thừa " + tien(ket) + " → hoàn trả" : "Thiếu " + tien(-ket) + " → chi bổ sung") + "</b></div>" +
                (!t.IsDuyet ? "<div class='tut-canh'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Tạm ứng gốc chưa được duyệt.</div>" : "") +
                (lan.length ? "<div class='tut-goi'>Các lần thanh toán (" + lan.length + ")</div><div class='tut-ds'>" + lan.map(function (x) {
                    return "<a href='/QuanLyThanhToanTamUng/Lap?id=" + x.Id + "' class='" + (x.LaPhieuNay ? "nay" : "") + "'><span>" + E(x.SoThanhToanTamUng || "(chưa có số)") + "</span><b>" + tien(x.SoTien) + "</b><small>" + E(x.Ngay || "") +
                        " · <span class='tut-tt " + (x.IsDuyet ? "ok" : "") + "'>" + (x.IsDuyet ? "Đã duyệt" : "Đang xử lý") + "</span></small></a>"; }).join("") + "</div>" : "") +
                (dg.length ? "<div class='tut-goi'>Dòng đề nghị tạm ứng gốc</div><div class='tut-ds'>" + dg.map(function (x) {
                    return "<a><span>" + E(x.NoiDung || "") + "</span><b>" + tien(x.ThanhTien) + "</b>" + (x.KhoanTen ? "<small>" + E(x.KhoanTen) + "</small>" : "") + "</a>"; }).join("") + "</div>" : ""));
        }).fail(function (m) { if (n === ttSeq) $("#tuTong").html("<span class='text-muted'>" + E(m) + "</span>"); });
    }
    function ttDinhKhoan() {
        var g = {}, add = function (no, co, v, ten) { if (!(v > 0)) return; var k = no + "|" + co + "|" + ten; g[k] = (g[k] || 0) + v; };
        (TT.Dong || []).forEach(function (x) { add(x.TKNo || "154", x.TKCo || "141", so(x.ThanhTien), "Chi phí thực tế"); });
        add("111", "141", so(TT.Thua), "Hoàn trả tạm ứng thừa");
        add("141", "111", so(TT.BoSung), "Chi bổ sung phần thiếu");
        return Object.keys(g).map(function (k) { var p = k.split("|"); return { TKNo: p[0], TKCo: p[1], Ten: p[2], SoTien: g[k] }; });
    }
    function veTtDong() {
        var l = TT.Dong || [], dk = ttDinhKhoan(), tTu = 0, tTt = 0, coGoc = false;
        l.forEach(function (x) { tTt += so(x.ThanhTien); if (x.DaTamUng != null) { tTu += so(x.DaTamUng); coGoc = true; } });
        var thieuKm = l.filter(function (x) { return !x.KhoanMuc; }).length;
        $("#tuDong").html("<div class='tut-h'><h3><i class='fas fa-list-alt' aria-hidden='true'></i> Thực tế chi & định khoản</h3><div class='tut-nuts'>" +
            "<button type='button' class='btn btn-light border' data-k='ls'><i class='fas fa-history' aria-hidden='true'></i>Lịch sử</button>" +
            (ttOpt.sua ? "<button type='button' class='btn btn-light border' data-k='apkm'><i class='fas fa-magic' aria-hidden='true'></i>Gán một khoản mục cho dòng trống</button>" +
                "<button type='button' class='btn btn-primary' data-k='luu'" + (DOI ? "" : " disabled") + "><i class='far fa-save' aria-hidden='true'></i>Lưu khoản mục & định khoản</button>" : "") + "</div></div>" +
            (l.length ? "<div class='tut-cuon'><table class='tut-bang'><thead><tr><th>#</th><th>Nội dung</th><th class='so'>Đã tạm ứng</th><th class='so'>Thực tế chi</th><th class='so'>Chênh lệch</th><th>Khoản mục chi phí</th><th>TK Nợ</th><th>TK Có</th><th>Ghi chú kế toán</th></tr></thead><tbody>" +
                l.map(function (x, i) {
                    var cl = x.DaTamUng == null ? null : so(x.ThanhTien) - so(x.DaTamUng);
                    return "<tr><td>" + (i + 1) + "</td><td>" + E(x.NoiDung || "") + (!x.DaLuu && x.KhoanMuc ? " <small class='text-muted'>(khoản mục theo tạm ứng gốc)</small>" : "") + "</td>" +
                        "<td class='so'>" + (x.DaTamUng == null ? "<span class='text-muted'>—</span>" : tien(x.DaTamUng)) + "</td><td class='so'>" + tien(x.ThanhTien) + "</td>" +
                        "<td class='so " + (cl > 0 ? "text-danger" : cl < 0 ? "text-warning" : "") + "'>" + (cl == null ? "" : (cl > 0 ? "+" : "") + tien(cl)) + "</td>" +
                        "<td>" + chonKm(x.KhoanMuc, i) + "</td><td>" + o(x.TKNo, i, "TKNo", "tk") + "</td><td>" + o(x.TKCo, i, "TKCo", "tk") + "</td><td>" + o(x.GhiChuKT, i, "GhiChuKT", "gc") + "</td></tr>";
                }).join("") + "<tr class='tong'><td></td><td>Tổng</td><td class='so'>" + (coGoc ? tien(tTu) : "") + "</td><td class='so'>" + tien(tTt) + "</td><td class='so'>" + (coGoc ? tien(tTt - tTu) : "") + "</td><td colspan='4'></td></tr></tbody></table></div>"
                : "<span class='text-muted'>Phiếu chưa có dòng chi tiết.</span>") +
            "<h3 class='mt-3' style='font-size:14px'><i class='fas fa-balance-scale' aria-hidden='true'></i> Định khoản đề nghị</h3><div class='tut-cuon'><table class='tut-bang' style='max-width:640px'><thead><tr><th>Diễn giải</th><th>Nợ</th><th>Có</th><th class='so'>Số tiền</th></tr></thead><tbody>" +
            (dk.length ? dk.map(function (x) { return "<tr><td>" + E(x.Ten) + "</td><td>" + E(x.TKNo) + "</td><td>" + E(x.TKCo) + "</td><td class='so'>" + tien(x.SoTien) + "</td></tr>"; }).join("") : "<tr><td colspan='4' class='text-muted'>Chưa có số liệu.</td></tr>") +
            "</tbody></table></div>" +
            (Math.abs(tTt - so(TT.SoTien)) > 0.5 ? "<div class='tut-canh'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Tổng dòng " + tien(tTt) + " khác số tiền thanh toán trên phiếu " + tien(TT.SoTien) + ".</div>" : "") +
            (thieuKm ? "<div class='tut-canh'><i class='fas fa-tag' aria-hidden='true'></i> " + thieuKm + " dòng chưa gắn khoản mục chi phí.</div>" : "") +
            "<p class='tut-goi'>Gợi ý: chi phí triển khai Nợ 154, xúc tiến / vận hành Nợ 642 – Có 141; tạm ứng thừa hoàn trả Nợ 111 – Có 141; thiếu thì chi bổ sung Nợ 141 – Có 111 (theo ô Thừa / Bổ sung trên phiếu). Chỉ phân loại, không đổi số tiền.</p>");
    }
    function napTtDong() {
        if (!ttOpt.id) { $("#tuDong").html("<h3><i class='fas fa-list-alt' aria-hidden='true'></i> Thực tế chi & định khoản</h3><span class='text-muted'>Gửi / lưu phiếu trước, sau đó mở lại để gắn khoản mục và tài khoản cho từng dòng.</span>"); return; }
        ttApi("tt-dong", { Id: ttOpt.id }).done(function (d) { TT = d; DONG = d; if (d.DanhMucKhoan) DM = d.DanhMucKhoan; DOI = false; veTtDong(); veTienDo(); veTtTong(); })
            .fail(function (m) { $("#tuDong").html("<span class='text-muted'>" + E(m) + "</span>"); });
    }
    function thanhToan(o) {
        ttOpt = o || {}; opt = { sua: ttOpt.sua }; napCss();
        $(document).off("keydown.tut").on("keydown.tut", function (e) { if (e.key === "Escape" && $(".tut-nen").length) { e.preventDefault(); e.stopImmediatePropagation(); $(".tut-nen").remove(); } });
        $("#tuDong").off(".tut")
            .on("change.tut", "[data-f]", function () {
                var x = TT.Dong[+this.getAttribute("data-i")], f = this.getAttribute("data-f"), v = $.trim(this.value);
                if ((f === "TKNo" || f === "TKCo") && /\D/.test(v)) { bao(false, "Tài khoản chỉ gồm chữ số (vd 154, 642, 141)."); this.value = x[f] || ""; return; }
                if (f === "KhoanMuc" && v && TKNO[v] && (!x.TKNo || x.TKNo === TKNO[x.KhoanMuc] || x.TKNo === "154")) x.TKNo = TKNO[v];
                x[f] = v; DOI = true; veTtDong();
            })
            .on("click.tut", "[data-k='apkm']", function () {
                var $n = hop("Gán khoản mục cho các dòng chưa có", "<label style='display:block;font-weight:600'>Khoản mục <select data-km style='width:100%;min-height:41px;border:1px solid var(--border-color,#e5e7eb);border-radius:8px'>" +
                    DM.map(function (x) { return "<option value='" + x.Ma + "'>" + E(x.Ten) + "</option>"; }).join("") + "</select></label><div class='tut-nuts mt-3' style='justify-content:flex-end'><button type='button' class='btn btn-light border' data-dong>Huỷ</button><button type='button' class='btn btn-primary' data-ok>Áp dụng</button></div>");
                $n.on("click", "[data-ok]", function () { var v = $n.find("[data-km]").val(); (TT.Dong || []).forEach(function (x) { if (!x.KhoanMuc) { x.KhoanMuc = v; x.TKNo = TKNO[v] || x.TKNo; } }); DOI = true; $n.remove(); veTtDong(); });
            })
            .on("click.tut", "[data-k='luu']", function () {
                var $b = $(this).prop("disabled", true);
                ttApi("tt-luu", { Id: ttOpt.id, Dong: (TT.Dong || []).map(function (x) { return { ChiTietId: x.ChiTietId, KhoanMuc: x.KhoanMuc || null, TKNo: x.TKNo || null, TKCo: x.TKCo || null, GhiChu: x.GhiChuKT || null }; }) })
                    .done(function (d) { TT = d; DONG = d; DOI = false; veTtDong(); bao(true, "Đã lưu khoản mục & định khoản."); })
                    .fail(function (m) { $b.prop("disabled", false); bao(false, m); });
            })
            .on("click.tut", "[data-k='ls']", function () {
                ttApi("tt-ls", { Id: ttOpt.id }).done(function (r) {
                    var l = (r && r.Ds) || [], ten = function (j) { try { var x = JSON.parse(j || "{}"), k = DM.filter(function (m) { return m.Ma === x.KhoanMuc; })[0]; return [k ? k.Ten : x.KhoanMuc, x.TKNo ? "Nợ " + x.TKNo : "", x.TKCo ? "Có " + x.TKCo : "", x.GhiChu].filter(Boolean).join(" · ") || "—"; } catch (e) { return "—"; } };
                    hop("Lịch sử khoản mục & định khoản", l.length ? "<div class='tut-cuon'><table class='tut-bang'><thead><tr><th>Thời gian</th><th>Người</th><th>Dòng</th><th>Trước</th><th>Sau</th></tr></thead><tbody>" +
                        l.map(function (x) { return "<tr><td>" + E(x.Ngay) + "</td><td>" + E(x.Nguoi) + "</td><td>" + E(x.NoiDung || "") + "</td><td>" + E(ten(x.TruocJson)) + "</td><td>" + E(ten(x.SauJson)) + "</td></tr>"; }).join("") + "</tbody></table></div>"
                        : "<span class='text-muted'>Chưa có thay đổi.</span>");
                }).fail(function (m) { bao(false, m); });
            });
        $(w).off("beforeunload.tut").on("beforeunload.tut", function (e) { if (DOI) { e.preventDefault(); return ""; } });
        /* chọn tạm ứng gốc trên form → vẽ lại khung phải; ?tamung= chọn sẵn khi lập mới */
        if (typeof w.showThongTinChungTu === "function" && !w.showThongTinChungTu._tut) {
            var goc = w.showThongTinChungTu;
            w.showThongTinChungTu = function () { var r = goc.apply(this, arguments); setTimeout(veTtTong, 900); return r; };
            w.showThongTinChungTu._tut = true;
        }
        var nTong = $("#TongTienTamUng").data("kendoNumericTextBox"); if (nTong) nTong.bind("change", function () { if (!ttOpt.id) veTtTong(); });
        if (!ttOpt.id && ttOpt.tamung && typeof w.showThongTinChungTu === "function") setTimeout(function () { w.showThongTinChungTu(ttOpt.tamung); }, 300);
        napTtDong();
        if (!ttOpt.id) veTtTong();
    }
    w.SBTcTamUng = { lap: lap, thanhToan: thanhToan };
})(window, window.jQuery);
