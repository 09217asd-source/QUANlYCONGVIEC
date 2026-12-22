/* sb-duan-tiendo.js (06/12/2026) — Quản lý dự án theo Google Sheet «fixx smartbee» (mẫu Tổng quan / Thông tin / Chi tiết dự án).
   Chỉ FE, dùng API SẴN CÓ — không controller / quyền / SQL mới:
   - SBDA.taiChinh($el)          : dải «Tài chính dự án» đầu màn Tổng quan dự án (DashBoardDuAn) — Dự án theo dõi, Giá trị HĐ,
                                   Chi phí kế hoạch, Chi phí thực chi, Lợi nhuận dự kiến, Tỷ lệ thực hiện chi phí + cơ cấu chi phí + cảnh báo.
                                   Nguồn: POST /ChiPhiDuAn/LaiLoApi/khcp-ds (sp_DUAN_KHCP_TheoDoi — cùng nguồn màn Chi phí dự án / Bento;
                                   BE tự kiểm quyền «Quản lý chi phí dự án» + mức xem lương). Không có quyền → ẩn cả dải.
   - SBDA.tienDo($el, o)         : khối «Mô tả tiến độ (Leader)» + «Lịch sử cập nhật tiến độ» trong popup Xem dự án.
                                   Lưu vào bảng Hoạt động/ghi chú dùng chung HT_HOATDONG (RefType DUAN_TIENDO, Loai GHICHU) qua /Home/HdApi
                                   (BE api/hoatdong — mỗi lần cập nhật là một dòng mới → lịch sử đủ ai/khi nào; chỉ người viết sửa/xoá).
                                   Kèm 3 ô Chi phí kế hoạch / Thực chi / % đã chi của dự án (khcp-ds theo DuAnId) nếu có quyền.
   - SBDA.pctChi(id) / SBDA.napPct(grid): cột «% Đã chi» ở lưới Thông tin dự án (thực chi ÷ kế hoạch chi phí; chưa có kế hoạch → «—»). */
(function ($, w) {
    if (w.SBDA) return;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v) { var n = +v; return isFinite(n) ? n : 0; }
    function gon(v) {   // 2.948.000.000 → «2,95 tỷ»
        var n = so(v), a = Math.abs(n), s = n < 0 ? "−" : "";
        if (a >= 1e9) return s + (a / 1e9).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " tỷ";
        if (a >= 1e6) return s + (a / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " tr";
        return s + Math.round(a).toLocaleString("vi-VN");
    }
    function day(v) { return Math.round(so(v)).toLocaleString("vi-VN"); }
    function pc(v) { return (Math.round(so(v) * 10) / 10).toLocaleString("vi-VN") + "%"; }
    function ngay(v, gio) { if (!v) return ""; var d = new Date(v); if (isNaN(d)) { var m = /\/Date\((-?\d+)/.exec(v); d = m ? new Date(+m[1]) : null; } return d && !isNaN(d) ? kendo.toString(d, gio ? "dd/MM/yyyy HH:mm" : "dd/MM/yyyy") : ""; }

    function khcp(body) {
        return $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/khcp-ds", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(body || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.Success && r.Result ? r.Result : $.Deferred().reject((r && r.Message) || "").promise(); });
    }
    function hd(id, body) {
        return $.ajax({ url: "/Home/HdApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(body || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess !== false ? r.Data : $.Deferred().reject((r && r.Message) || "Lỗi gọi máy chủ").promise(); });
    }

    function css() {
        if (document.getElementById("sbdaCss")) return;
        var s = document.createElement("style"); s.id = "sbdaCss";
        s.textContent =
            ".sbda-tc{margin:0 0 12px}.sbda-tc h2,.sbda-td h2{font-size:15px;font-weight:700;margin:0;color:var(--text-title-color,#1f2937);display:flex;align-items:center;gap:8px}" +
            ".sbda-tc h2 i,.sbda-td h2 i{color:var(--primary-color);background:none}" +
            ".sbda-kpi{display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:10px;margin:10px 0}" +
            ".sbda-o{display:flex;flex-direction:column;gap:2px;min-width:0;padding:10px 12px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px);background:var(--color-white,#fff);text-align:left;color:inherit;text-decoration:none}" +
            "a.sbda-o:hover{border-color:var(--primary-color)}" +
            ".sbda-o span{font-size:12.5px;color:var(--font-color,#6b7280);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".sbda-o b{font-size:20px;font-weight:700;color:var(--text-title-color,#1f2937);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".sbda-o small{font-size:12px;color:var(--font-color,#6b7280);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".sbda-o b.am,.sbda-o small.am{color:var(--status-error,#dc2626)}.sbda-o b.duong{color:var(--status-completed,#16a34a)}" +
            ".sbda-hang{display:grid;grid-template-columns:minmax(0,7fr) minmax(0,5fr);gap:10px}" +
            ".sbda-the{border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px);background:var(--color-white,#fff);padding:10px 12px;min-width:0}" +
            ".sbda-the h3{font-size:14px;font-weight:700;margin:0 0 8px;color:var(--text-title-color,#1f2937)}" +
            ".sbda-coc{display:flex;height:14px;border-radius:7px;overflow:hidden;background:var(--primary-color-soft,#eef2ff)}" +
            ".sbda-coc i{display:block;height:100%}" +
            ".sbda-chu{display:flex;flex-wrap:wrap;gap:6px 16px;margin-top:8px;font-size:12.5px}.sbda-chu span{display:inline-flex;align-items:center;gap:6px}.sbda-chu em{width:10px;height:10px;border-radius:3px;display:inline-block}" +
            ".sbda-cb{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:6px}" +
            ".sbda-cb a{display:flex;align-items:center;gap:8px;min-height:40px;padding:6px 10px;border-radius:var(--sb-bo-o,8px);border:1px solid var(--border-color,#e5e7eb);color:inherit;text-decoration:none}" +
            ".sbda-cb a:hover{border-color:var(--primary-color)}.sbda-cb a b{margin-left:auto;min-width:28px;text-align:center;border-radius:12px;padding:1px 8px;background:var(--primary-color-soft,#eef2ff)}" +
            ".sbda-cb .bad i{color:var(--status-error,#dc2626)}.sbda-cb .warn i{color:var(--status-warning,#d97706)}.sbda-cb .ok i{color:var(--status-completed,#16a34a)}" +
            ".sbda-td{margin:0 0 12px}.sbda-td .sbda-kpi{grid-template-columns:repeat(3,minmax(0,1fr));margin:0 0 10px}" +
            ".sbda-td-hang{display:grid;grid-template-columns:minmax(0,7fr) minmax(0,5fr);gap:10px}" +
            ".sbda-td-dau{display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:8px}.sbda-td-dau .sbda-meta{font-size:12.5px;color:var(--font-color,#6b7280);margin-left:auto}" +
            ".sbda-td-dau .btn{min-height:41px;min-width:max-content}" +
            ".sbda-mota{white-space:pre-wrap;word-break:break-word;font-size:14px;line-height:1.55;padding:10px 12px;border-radius:var(--sb-bo-o,8px);background:var(--primary-color-soft,#f5f7ff);min-height:64px}" +
            ".sbda-mota.rong{color:var(--font-color,#6b7280);font-style:italic}" +
            ".sbda-td textarea{width:100%;min-height:96px;border-radius:var(--sb-bo-o,8px)}" +
            ".sbda-nut{display:flex;gap:8px;justify-content:flex-end;margin-top:8px}.sbda-nut .btn{min-height:41px;min-width:max-content}" +
            ".sbda-ls{list-style:none;margin:0;padding:0;max-height:260px;overflow:auto}" +
            ".sbda-ls li{display:grid;grid-template-columns:22px 92px minmax(0,1fr);gap:6px;align-items:start;padding:6px 0;border-bottom:1px solid var(--border-color,#eef0f3);font-size:13px}" +
            ".sbda-ls li i{color:var(--status-completed,#16a34a);margin-top:2px}.sbda-ls li time{color:var(--font-color,#6b7280);white-space:nowrap}" +
            ".sbda-ls li p{margin:0;overflow:hidden;text-overflow:ellipsis;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical}" +
            ".sbda-ls li small{display:block;color:var(--font-color,#6b7280)}" +
            ".sbda-ls.het{max-height:none}.sbda-link{border:0;background:none;color:var(--primary-color);padding:0;min-height:32px;cursor:pointer}" +
            ".sbda-pct{display:inline-flex;align-items:center;gap:6px;min-width:0}.sbda-pct i{display:block;width:44px;height:6px;border-radius:3px;background:var(--primary-color-soft,#e5e7eb);overflow:hidden;position:relative}" +
            "html body .dsa-bang th.dsa-c-pc,html body .dsa-bang td.dsa-c-pc{min-width:136px;white-space:nowrap}.sbda-pct b{white-space:nowrap}" +
            ".sbda-pct i em{position:absolute;left:0;top:0;bottom:0;background:var(--primary-color)}.sbda-pct.vuot i em{background:var(--status-error,#dc2626)}.sbda-pct.vuot b{color:var(--status-error,#dc2626)}" +
            "@media (max-width:1199.98px){.sbda-kpi{grid-template-columns:repeat(3,minmax(0,1fr))}}" +
            "@media (max-width:767.98px){.sbda-kpi,.sbda-td .sbda-kpi{grid-template-columns:repeat(2,minmax(0,1fr))}.sbda-hang,.sbda-td-hang{grid-template-columns:1fr}.sbda-o b{font-size:17px}.sbda-td-dau .sbda-meta{margin-left:0;width:100%}}";
        document.head.appendChild(s);
    }

    /* ---------------- 1. Tổng quan dự án › Tài chính dự án ---------------- */
    function taiChinh($el) {
        if (!$el || !$el.length) return; css();
        khcp({}).done(function (r) {
            var ds = r.DuAn || [], t = r.Tong || {};
            if (!ds.length && !so(t.SoDuAn)) { $el.remove(); return; }
            var gtHD = 0; ds.forEach(function (x) { gtHD += so(x.GiaTriHD); });
            var kh = so(t.KeHoach), tt = so(t.TongThucTe), ln = t.LoiNhuanUoc, tl = kh > 0 ? tt / kh * 100 : null, luong = so(t.MucXem) >= 2;
            var dem = function (k) { return ds.filter(function (x) { return x.TinhTrang === k; }).length; };
            var o = [
                ["Dự án theo dõi", day(t.SoDuAn || ds.length), day(t.SoCoKeHoach) + " có kế hoạch chi phí", ""],
                ["Giá trị hợp đồng", gon(gtHD), "Doanh thu " + gon(t.DoanhThu), ""],
                ["Chi phí kế hoạch", gon(kh), "Dự trù đã duyệt / đang lập", ""],
                ["Chi phí thực chi", gon(tt), "Đã chi " + gon(t.DaChi) + (luong ? " · lương " + gon(t.ChiPhiLuong) : ""), ""],
                ["Lợi nhuận dự kiến", ln == null ? "—" : gon(ln), ln == null ? "Cần quyền xem lương" : "Thực thu " + gon(t.ThucThu), ln == null ? "" : so(ln) < 0 ? "am" : "duong"],
                ["Tỷ lệ thực hiện chi phí", tl == null ? "—" : pc(tl), tl == null ? "Chưa có kế hoạch" : "Thực chi ÷ kế hoạch", tl != null && tl > 100 ? "am" : ""]
            ];
            var phan = [["Đã chi (gồm thời vụ)", so(t.DaChi), "var(--primary-color)"], ["Lương phân bổ", so(t.ChiPhiLuong), "var(--status-completed,#16a34a)"], ["Dự kiến chi", so(t.DuKienChi), "var(--status-warning,#d97706)"]].filter(function (x) { return x[1] > 0; });
            var tong = phan.reduce(function (a, x) { return a + x[1]; }, 0) || 1;
            var cb = [["bad", "fa-exclamation-triangle", "Vượt kế hoạch chi phí", dem("VUOT"), "VUOT"], ["bad", "fa-file-invoice-dollar", "Phát sinh chi phí chưa có kế hoạch", dem("PS_KHONG_KH"), "PS_KHONG_KH"],
                ["warn", "fa-hourglass-half", "Sắp vượt (≥ 80% kế hoạch)", dem("SAP_VUOT"), "SAP_VUOT"], ["warn", "fa-clipboard-list", "Chưa lập kế hoạch chi phí", dem("CHUA_KH"), "CHUA_KH"]].filter(function (x) { return x[3] > 0; });
            $el.addClass("sbda-tc").html(
                "<h2><i class='fas fa-coins' aria-hidden='true'></i>Tài chính dự án</h2>" +
                "<div class='sbda-kpi'>" + o.map(function (x) { return "<a class='sbda-o' href='/ChiPhiDuAn/IndexNew' title='Mở Chi phí dự án'><span>" + E(x[0]) + "</span><b class='" + x[3] + "'>" + E(x[1]) + "</b><small>" + E(x[2]) + "</small></a>"; }).join("") + "</div>" +
                "<div class='sbda-hang'><section class='sbda-the'><h3>Cơ cấu chi phí thực tế</h3>" +
                (phan.length ? "<div class='sbda-coc' role='img' aria-label='Cơ cấu chi phí'>" + phan.map(function (x) { return "<i style='width:" + (x[1] / tong * 100) + "%;background:" + x[2] + "' title='" + E(x[0] + ": " + day(x[1]) + " đ") + "'></i>"; }).join("") + "</div>" +
                    "<div class='sbda-chu'>" + phan.map(function (x) { return "<span><em style='background:" + x[2] + "'></em>" + E(x[0]) + ": <b>" + E(gon(x[1])) + "</b> (" + pc(x[1] / tong * 100) + ")</span>"; }).join("") + "</div>"
                    : "<p class='ln-trong mb-0'>Chưa phát sinh chi phí.</p>") + "</section>" +
                "<section class='sbda-the'><h3>Cảnh báo chi phí</h3>" + (cb.length ? "<ul class='sbda-cb'>" + cb.map(function (x) { return "<li><a class='" + x[0] + "' href='/ChiPhiDuAn/IndexNew#khcp=" + x[4] + "'><i class='fas " + x[1] + "' aria-hidden='true'></i><span>" + E(x[2]) + "</span><b>" + x[3] + "</b></a></li>"; }).join("") + "</ul>" : "<p class='ln-trong mb-0'>Không có dự án vượt / phát sinh ngoài kế hoạch.</p>") + "</section></div>");
        }).fail(function () { $el.remove(); });
    }

    /* ---------------- 2. Xem dự án › Mô tả tiến độ (Leader) + lịch sử ---------------- */
    function tienDo($el, o) {
        if (!$el || !$el.length || !o || !o.duAnId) return; css();
        var REF = "DUAN_TIENDO", ds = [], het = false;
        $el.addClass("sbda-td").html("<div data-k='kpi'></div><div class='sbda-td-hang'><section class='sbda-the' data-k='mota'></section><section class='sbda-the' data-k='ls'></section></div>");
        var $k = $el.find("[data-k='kpi']"), $m = $el.find("[data-k='mota']"), $l = $el.find("[data-k='ls']");
        khcp({ DuAnId: o.duAnId }).done(function (r) {
            var x = (r.DuAn || [])[0]; if (!x) return;
            var kh = so(x.KeHoach), tt = so(x.TongThucTe), tl = kh > 0 ? tt / kh * 100 : null;
            $k.html("<div class='sbda-kpi'>" +
                "<div class='sbda-o'><span>Chi phí kế hoạch</span><b>" + E(gon(kh)) + "</b><small>" + E(x.TrangThaiKHText || (kh ? "" : "Chưa lập kế hoạch")) + "</small></div>" +
                "<div class='sbda-o'><span>Chi phí thực chi</span><b>" + E(gon(tt)) + "</b><small>Đã chi " + E(gon(x.DaChi)) + "</small></div>" +
                "<div class='sbda-o'><span>% Đã chi</span><b class='" + (tl != null && tl > 100 ? "am" : "") + "'>" + (tl == null ? "—" : pc(tl)) + "</b><small>" + (tl == null ? "Chưa có kế hoạch" : E(gon(tt) + " / " + gon(kh))) + "</small></div></div>");
        });
        function veMoTa() {
            var x = ds[0];
            $m.html("<div class='sbda-td-dau'><h2><i class='fas fa-file-alt' aria-hidden='true'></i>Mô tả tiến độ (Leader)</h2>" +
                (x ? "<span class='sbda-meta'><i class='far fa-clock' aria-hidden='true'></i> " + E(ngay(x.NgaySua || x.NgayTao, true)) + " · " + E(x.TenNguoiTao || x.NguoiTao || "") + "</span>" : "") +
                // 06/12/2026: chỉ người chủ trì thấy nút Cập nhật (o.chuTri do máy chủ tính; BE chặn lại lần nữa)
                (o.chuTri ? "<button type='button' class='btn btn-light border' data-sua><i class='fas fa-pen mr-1' aria-hidden='true'></i>Cập nhật</button>" : "<span class='sbda-meta ml-auto' title='Chỉ người chủ trì dự án và ceo được cập nhật mô tả tiến độ'><i class='fas fa-lock' aria-hidden='true'></i> Người chủ trì cập nhật</span>") + "</div>" +
                "<div class='sbda-mota" + (x ? "" : " rong") + "'>" + (x ? E(x.NoiDung || x.TieuDe) : (o.chuTri ? "Chưa có mô tả tiến độ. Bấm «Cập nhật» để ghi tình hình: khối lượng đã xong, đang làm, vướng mắc, dự kiến nghiệm thu." : "Chưa có mô tả tiến độ — người chủ trì dự án sẽ cập nhật.")) + "</div>");
        }
        function veLs() {
            var hien = het ? ds : ds.slice(0, 3);
            $l.html("<div class='sbda-td-dau'><h2><i class='fas fa-history' aria-hidden='true'></i>Lịch sử cập nhật tiến độ</h2>" + (ds.length > 3 ? "<button type='button' class='sbda-link ml-auto' data-het>" + (het ? "Thu gọn" : "Xem tất cả (" + ds.length + ")") + "</button>" : "") + "</div>" +
                (hien.length ? "<ul class='sbda-ls" + (het ? " het" : "") + "'>" + hien.map(function (x) { return "<li><i class='far fa-check-circle' aria-hidden='true'></i><time>" + E(ngay(x.NgayTao)) + "</time><div><p title='" + E(x.NoiDung) + "'>" + E(x.NoiDung || x.TieuDe) + "</p><small>" + E(x.TenNguoiTao || x.NguoiTao || "") + "</small></div></li>"; }).join("") + "</ul>"
                    : "<p class='ln-trong mb-0'>Chưa có lần cập nhật nào.</p>"));
        }
        function nap() {
            return hd("danh-sach", { RefType: REF, RefId: o.duAnId }).then(function (rows) {
                ds = (rows || []).filter(function (x) { return String(x.Loai || "").toUpperCase() === "GHICHU"; }).sort(function (a, b) { return new Date(b.NgayTao) - new Date(a.NgayTao); });
                veMoTa(); veLs();
            }, function (m) { $m.html("<p class='ln-trong mb-0'>Không đọc được mô tả tiến độ" + (m ? ": " + E(m) : "") + ".</p>"); $l.empty(); });
        }
        $el.on("click", "[data-sua]", function () {
            var cu = ds[0] ? ds[0].NoiDung || "" : "";
            $m.find(".sbda-mota").replaceWith("<label class='sr-only' for='sbdaMoTa'>Mô tả tiến độ</label><textarea id='sbdaMoTa' class='form-control' maxlength='4000' placeholder='Đã hoàn thành …% khối lượng; đang …; vướng mắc …; dự kiến nghiệm thu, bàn giao ngày …'>" + E(cu) + "</textarea>" +
                "<div class='sbda-nut'><button type='button' class='btn btn-light border' data-huy>Huỷ</button><button type='button' class='btn btn-primary' data-luu><i class='fas fa-save mr-1' aria-hidden='true'></i>Lưu cập nhật</button></div>");
            $(this).prop("disabled", true); $m.find("textarea").trigger("focus");
        }).on("click", "[data-huy]", veMoTa).on("click", "[data-luu]", function () {
            var nd = $.trim($m.find("textarea").val() || ""), $b = $(this);
            if (!nd) { (w.showErrorNotify || alert)("Nhập mô tả tiến độ."); return; }
            if (ds[0] && nd === $.trim(ds[0].NoiDung || "")) { veMoTa(); return; }
            $b.prop("disabled", true);
            // Mỗi lần cập nhật là MỘT DÒNG MỚI (không sửa dòng cũ) → giữ đủ lịch sử ai/khi nào
            hd("luu", { RefType: REF, RefId: o.duAnId, RefTen: o.ten || "", RefUrl: o.url || "", Loai: "GHICHU", TieuDe: "Cập nhật tiến độ", NoiDung: nd })
                .then(function () { if (w.showSuccessNotify) showSuccessNotify("Đã lưu mô tả tiến độ."); return nap(); }, function (m) { $b.prop("disabled", false); (w.showErrorNotify || alert)(m || "Không lưu được."); });
        }).on("click", "[data-het]", function () { het = !het; veLs(); });
        nap();
    }

    /* ---------------- 3. Lưới Thông tin dự án › cột % Đã chi ---------------- */
    var PCT = null, dangNap = null, khongQuyen = false;
    // grid: lưới Kendo (refresh / ẩn cột) hoặc hàm gọi lại (danh sách dự án mới sbDanhSachDuAn — site.js, 06/12/2026)
    function napPct(grid) {
        if (PCT) { if (typeof grid === "function") grid(); return; }
        if (dangNap) { if (typeof grid === "function") dangNap.always(function () { grid(); }); return; }
        dangNap = khcp({}).done(function (r) {
            PCT = {}; (r.DuAn || []).forEach(function (x) { PCT[String(x.DuAnId).toLowerCase()] = { kh: so(x.KeHoach), tt: so(x.TongThucTe) }; });
            if (typeof grid === "function") grid(); else if (grid && grid.refresh) grid.refresh();
        }).fail(function () {   // không có quyền xem chi phí dự án → ẩn cột
            PCT = {}; khongQuyen = true;
            if (typeof grid === "function") grid(); else if (grid && grid.columns) grid.columns.forEach(function (c, i) { if (c.title === "% Đã chi") grid.hideColumn(i); });
        });
    }
    function pctChi(id) {
        if (!PCT) return "<span class='text-muted'>…</span>";
        var x = PCT[String(id || "").toLowerCase()]; if (!x || !(x.kh > 0)) return "<span class='text-muted' title='" + (x && x.tt ? "Thực chi " + E(day(x.tt)) + " đ, chưa có kế hoạch chi phí" : "Chưa có kế hoạch chi phí") + "'>—</span>";
        var p = x.tt / x.kh * 100;
        return "<span class='sbda-pct" + (p > 100 ? " vuot" : "") + "' title='Thực chi " + E(day(x.tt)) + " đ / kế hoạch " + E(day(x.kh)) + " đ'><i><em style='width:" + Math.min(100, p) + "%'></em></i><b>" + pc(p) + "</b></span>";
    }

    w.SBDA = { taiChinh: taiChinh, tienDo: tienDo, napPct: napPct, pctChi: pctChi, coPct: function () { return !khongQuyen; } };
    $(css);
})(jQuery, window);
