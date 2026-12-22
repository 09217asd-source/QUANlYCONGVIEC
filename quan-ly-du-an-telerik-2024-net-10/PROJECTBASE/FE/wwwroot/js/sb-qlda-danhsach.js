/* =====================================================================================================
   11/12/2026 — QLDA › «02. Thông tin dự án» theo hình 20 «Mô tả smartbee» (đầu /QuanLyDuAn/Index).
   Lọc (tìm mã / tên / số HĐ / CĐT · Phòng ban · Người phụ trách · khoảng ngày) + «Thêm dự án mới» (theo quyền),
   6 thẻ (tính từ danh sách), «Phân loại dự án (theo giai đoạn)», hàng tab (link sâu tới màn gốc; «Dự án quá hạn» lọc tại chỗ),
   bảng dự án + dòng tổng + phân trang 10 dòng. Dữ liệu: /QuanLyCongViec/QldaDanhSach → sp_QLDA_DanhSach (chỉ đọc).
   Tiền chỉ có khi được xem hợp đồng (máy chủ trả NULL) → thẻ / cột tiền tự ẩn.
   13/12: giao diện theo mẫu chủ dự án gửi (thẻ to, phân loại 2 dòng, tab dạng nút, tiến độ % trên thanh, phân trang chọn số dòng).
   12/12: chủ dự án chọn THAY HẲN màn 2 cột → ✎ / Xoá theo từng dòng (toàn quyền · Kế toán chỉ HĐ · chủ trì / quản lý chấm công = opt.suaDa),
          menu ⋮ = các lối vào của khung chi tiết cũ (opt.lam[k](id, dòng)), ▲▼ % Tổng dự án so kỳ trước cùng độ dài, QR cạnh tên.
   ===================================================================================================== */
(function (w, $) {
    "use strict";
    if (!$ || w.SBQldaDanhSach) return;
    var E = function (t) { return $("<i>").text(t == null ? "" : String(t)).html(); };
    var ty = function (n, d) { return n == null ? "–" : (Number(n) / 1e9).toLocaleString("vi-VN", { minimumFractionDigits: 2, maximumFractionDigits: 2 }) + (d === false ? "" : " tỷ"); };
    var ng = function (x) { if (!x) return "–"; var d = new Date(String(x).slice(0, 10) + "T00:00:00"); return isNaN(d) ? "–" : String(d.getDate()).padStart(2, "0") + "/" + String(d.getMonth() + 1).padStart(2, "0") + "/" + d.getFullYear(); };
    var iso = function (d) { return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0"); };
    var TT = { DUNG: ["Đúng tiến độ", "is-dung", "fa-check-circle"], SAP: ["Sắp trễ hạn", "is-sap", "fa-exclamation-triangle"], TRE: ["Trễ hạn", "is-tre", "fa-times-circle"], XONG: ["Hoàn thành", "is-xong", "fa-flag-checkered"], BAOTRI: ["Bảo hành – duy trì", "is-dung", "fa-shield-alt"] };   // 16/12: dự án đang bảo hành / duy trì không hiện «Đúng tiến độ»
    var GD = [["", "Tất cả", "fa-layer-group"], ["CHUAHD", "Chưa có HĐ", "fa-file-alt"], ["DANGTH", "Đang thực hiện", "fa-play-circle"], ["NGHIEMTHU", "Đã nghiệm thu – Kết thúc", "fa-clipboard-check"], ["BAOHANH", "Bảo hành – Duy trì", "fa-shield-alt"], ["DAUTU", "Đầu tư – Phát triển", "fa-rocket"]];
    var TAB = [["ds", "Danh sách dự án", "fa-list"], ["/QuanLyDuAn/QuanLyHopDong", "Hợp đồng", "fa-file-contract"], ["/KeHoach/Index", "Kế hoạch", "fa-clipboard-list"], ["/TienDoDuAn/Index", "Tiến độ", "fa-chart-line"],
        ["/PhanCongDuAn/Index", "Nhân sự", "fa-users"], ["/QuanLyCongViec/Index", "Công việc", "fa-tasks"], ["/QuanLyDuAn/DashboardTaiChinh", "Thu – Chi", "fa-wallet"], ["quahan", "Dự án quá hạn", "fa-exclamation-triangle"]];

    function mo($el, opt) {
        opt = opt || {};
        var nam = new Date().getFullYear(), ds = [], truoc = null, st = { tu: nam + "-01-01", den: nam + "-12-31", k: "", pb: "", ng: "", gd: "", tab: "ds", trang: 1, cs: 10 }, lo = false, hen = 0, dangGhep = false;
        $el.addClass("qds").html("<div class='qds-loc'>" +
            "<label class='qds-o qds-tim'><i class='fas fa-search' aria-hidden='true'></i><input type='search' class='form-control' data-d='k' placeholder='Tìm mã dự án, tên dự án, số hợp đồng, chủ đầu tư...' aria-label='Tìm dự án'/></label>" +
            "<button type='button' class='btn btn-light qds-nut-loc' data-d-loc aria-expanded='false' aria-controls='qdsLocMo' title='Lọc theo phòng ban, người phụ trách, thời gian'><i class='fas fa-filter' aria-hidden='true'></i> Lọc<span class='qds-dem' data-d-dem hidden></span></button>" +
            (opt.them ? "<button type='button' class='btn btn-primary qds-them' data-d-them><i class='fas fa-plus' aria-hidden='true'></i> Thêm dự án mới</button>" : "") +
            // 13/12: chỉ hiện ô tìm kiếm; Phòng ban / Người phụ trách / thời gian gom vào nút «Lọc», bấm mới mở
            "<div class='qds-loc-mo' id='qdsLocMo' data-d-locmo hidden>" +
            "<label class='qds-o'><i class='far fa-building' aria-hidden='true'></i><select class='form-control' data-d='pb' aria-label='Phòng ban'><option value=''>Phòng ban: Tất cả</option></select></label>" +
            "<label class='qds-o'><i class='far fa-user' aria-hidden='true'></i><select class='form-control' data-d='ng' aria-label='Người phụ trách'><option value=''>Người phụ trách: Tất cả</option></select></label>" +
            "<span class='qds-o qds-ngay'><i class='far fa-calendar-alt' aria-hidden='true'></i><input type='date' class='form-control' data-d='tu' value='" + st.tu + "' aria-label='Từ ngày'/><span>–</span><input type='date' class='form-control' data-d='den' value='" + st.den + "' aria-label='Đến ngày'/></span>" +
            "<span class='qds-loc-nut'><button type='button' class='btn btn-light' data-d-locxoa><i class='fas fa-undo' aria-hidden='true'></i> Xoá lọc</button>" +
            "<button type='button' class='btn btn-light' data-d-loc aria-label='Đóng bộ lọc' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></span></div>" +
            "</div><div data-d-noi><div class='sb-hu-khung' style='padding:12px' aria-busy='true' aria-label='Đang tải'><i></i><i></i><i></i></div></div>");

        // 13/12: hàng tìm kiếm + lọc nằm ngay trên bảng dữ liệu — tách nút (giữ sự kiện, ô ngày Kendo) trước khi vẽ lại rồi gắn vào khung bảng
        function datNoi(h) {
            // 14/12 (2): ô tìm KHÔNG rời khỏi trang khi vẽ lại — tách khỏi DOM làm trình duyệt huỷ chữ đang gõ / đang ghép dấu («chữ tự động bị xoá»).
            // Khung bảng cũ đang chứa hàng lọc thì giữ nguyên khung đó + hàng lọc, chỉ thay phần xung quanh.
            var $noi0 = $el.find("[data-d-noi]"), $lc0 = $noi0.find(".qds-loc"), $kc = $lc0.parent(".qds-khung");
            if ($lc0.length && $kc.length && $kc.parent()[0] === $noi0[0]) {
                var $n = $("<div>").html(h), $kn = $n.children(".qds-khung");
                if ($kn.length) {
                    $kc.prevAll().remove(); $kc.nextAll().remove();
                    $kc.before($kn.prevAll().get().reverse()); $kc.after($kn.nextAll().get());
                    $kc.attr("class", $kn.attr("class"));
                    $kc.children().not($lc0).remove();
                    var $dn = $kn.children(".qds-dau");
                    $lc0.before($dn); $lc0.after($kn.children().get());
                    return;
                }
            }
            // 14/12: tách / gắn lại làm ô tìm mất con trỏ → chữ gõ tiếp (và chữ đang ghép dấu tiếng Việt) bị mất. Giữ con trỏ + vị trí chọn.
            var dg = document.activeElement, $lc = $el.find(".qds-loc"), giu = dg && $lc.length && $.contains($lc[0], dg) ? dg : null, c0 = null, c1 = null;
            if (giu) try { c0 = giu.selectionStart; c1 = giu.selectionEnd; } catch (z) { }
            var $loc = $lc.detach(), $noi = $el.find("[data-d-noi]").html(h), $k = $noi.find(".qds-khung > .qds-dau");
            if ($k.length) $loc.insertAfter($k); else $loc.insertBefore($noi);
            if (giu) { try { giu.focus({ preventScroll: true }); } catch (z) { giu.focus(); } if (c0 != null) try { giu.setSelectionRange(c0, c1); } catch (z) { } }
        }
        var suaDa = opt.suaDa || {};
        function suaDuoc(id) { return !!(opt.toan || opt.chiHD || suaDa[String(id).toLowerCase()]); }
        function dong(id) { return ds.filter(function (x) { return String(x.Id).toLowerCase() === String(id).toLowerCase(); })[0] || {}; }
        // Menu ⋮ — thay khung chi tiết cũ: mỗi mục gọi opt.lam[k](id, dòng); mục không có hàm thì không hiện
        var MENU = [["xem", "fa-eye", "Xem chi tiết"], ["phancong", "fa-user-friends", "Phân công nhân sự", 1], ["congviec", "fa-tasks", "Công việc"], ["quytrinh", "fa-project-diagram", "Quy trình"],
            ["chiphi", "fa-coins", "Chi phí"], ["thuong", "fa-gift", "Chính sách thưởng", 1], ["phuongan", "fa-file-signature", "Phương án tài chính"], ["hoso", "fa-folder-open", "Hồ sơ"], ["tep", "fa-paperclip", "Tệp dự án"],
            ["bando", "fa-map-marker-alt", "Vị trí bản đồ"], ["gantt", "fa-stream", "Gantt"], ["cay", "fa-sitemap", "Cây dự án"], ["tuduy", "fa-brain", "Sơ đồ tư duy"],
            ["sodo", "fa-network-wired", "Sơ đồ theo dõi"], ["nhatky", "fa-history", "Nhật ký thao tác"], ["chepma", "fa-copy", "Sao chép mã dự án"], ["xoa", "fa-trash-alt", "Xoá dự án", 2]];
        function dongMenu() { $(".qds-menu").remove(); $(document).off(".qdsmenu"); }
        function moMenu(nut, id) {
            var mo = $(".qds-menu").attr("data-id") === id; dongMenu(); if (mo) return;
            var lam = opt.lam || {}, r = dong(id);
            var muc = MENU.filter(function (m) { return (m[0] === "chepma" || typeof lam[m[0]] === "function") && (m[3] !== 1 || suaDuoc(id)) && (m[3] !== 2 || opt.xoa); });
            var $m = $("<div class='qds-menu' role='menu' tabindex='-1'>").attr("data-id", id).attr("aria-label", "Thao tác: " + (r.TenDuAn || ""))
                .html("<div class='qds-menu-dau'><b title='" + E(r.TenDuAn) + "'>" + E(r.MaDuAn || r.TenDuAn || "") + "</b><button type='button' class='btn btn-light qds-menu-tat' aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
                    muc.map(function (m) { return "<button type='button' role='menuitem' class='qds-menu-muc" + (m[0] === "xoa" ? " is-do" : "") + "' data-m='" + m[0] + "'><i class='fas " + m[1] + "' aria-hidden='true'></i>" + m[2] + "</button>"; }).join("")).appendTo("body");
            var b = nut.getBoundingClientRect(), mw = $m.outerWidth(), mh = $m.outerHeight();
            if (w.innerWidth > 767.98) $m.css({ left: Math.max(8, Math.min(b.right - mw, w.innerWidth - mw - 8)) + w.scrollX, top: (b.bottom + mh + 8 > w.innerHeight ? Math.max(8, b.top - mh - 4) : b.bottom + 4) + w.scrollY });
            $m.on("click", ".qds-menu-tat", dongMenu).on("click", "[data-m]", function () {
                var k = this.getAttribute("data-m"); dongMenu();
                if (k === "chepma") { var ma = r.MaDuAn || ""; return navigator.clipboard && w.isSecureContext ? navigator.clipboard.writeText(ma).then(function () { if (w.showSuccessNotify) showSuccessNotify("Đã sao chép mã " + ma); }) : w.prompt("Sao chép mã dự án", ma); }
                lam[k](id, r);
            });
            $m.find("[data-m]").first().trigger("focus");
            setTimeout(function () {
                $(document).on("mousedown.qdsmenu touchstart.qdsmenu", function (e) { if (!$(e.target).closest(".qds-menu").length) dongMenu(); })
                    .on("keydown.qdsmenu", function (e) {
                        if (e.key === "Escape") { e.stopPropagation(); dongMenu(); nut.focus(); }
                        else if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); var $c = $m.find("[data-m]"), i = $c.index(document.activeElement); $c.eq((i + (e.key === "ArrowDown" ? 1 : -1) + $c.length) % $c.length).trigger("focus"); }
                    });
                $(w).one("scroll.qdsmenu resize.qdsmenu", function () { if (w.innerWidth > 767.98) dongMenu(); });
            }, 0);
        }
        function ve() {
            dongMenu();
            var tien = ds.length ? !!ds[0].XemTien : false, sum = function (l, k) { return l.reduce(function (s, x) { return s + Number(x[k] || 0); }, 0); };
            var dt = sum(ds, "DoanhThu"), cp = sum(ds, "ChiPhi"), the = function (ic, mau, ten, gt, phu) { return "<div class='qds-the'><span class='qds-ic " + mau + "' aria-hidden='true'><i class='fas " + ic + "'></i></span><div><small>" + ten + "</small><b>" + gt + (phu && ten === "Tổng dự án" ? " " + phu : "") + "</b>" + (phu && ten !== "Tổng dự án" ? phu : "") + "</div></div>"; };
            var soSanh = "";
            if (truoc != null && truoc > 0) { var lech = 100 * (ds.length - truoc) / truoc, len = lech >= 0;
                soSanh = "<em class='" + (len ? "is-len" : "is-xuong") + "' title='So với kỳ trước cùng độ dài: " + truoc + " dự án'>" + (lech === 0 ? "±" : len ? "▲ +" : "▼ ") + lech.toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%</em>"; }
            var h = "<div class='qds-the6" + (tien ? "" : " is-gon") + "'>" + the("fa-folder-open", "c1", "Tổng dự án", ds.length.toLocaleString("vi-VN"), soSanh) +
                (tien ? the("fa-handshake", "c2", "Giá trị hợp đồng", ty(sum(ds, "GiaTriHD"))) + the("fa-chart-bar", "c3", "Doanh thu ghi nhận", ty(dt)) + the("fa-coins", "c4", "Chi phí thực tế", ty(cp)) +
                    the("fa-chart-line", "c5", "Lợi nhuận tạm tính", ty(dt - cp), dt ? "<em class='qds-bien' title='Biên lợi nhuận'>Biên LN: " + (100 * (dt - cp) / dt).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%</em>" : "") +
                    the("fa-money-bill-wave", "c6", "Dòng tiền ròng", ty(sum(ds, "ThucThu") - sum(ds, "ThucChi"))) : "") + "</div>";
            h += "<div class='qds-gd'><div class='qds-gd-ten'><i class='fas fa-layer-group' aria-hidden='true'></i><b>Phân loại dự án</b><small>(theo giai đoạn)</small></div>" + GD.map(function (g) {
                var n = g[0] ? ds.filter(function (x) { return x.GiaiDoan === g[0]; }).length : ds.length;
                return "<button type='button' class='qds-gdo" + (st.gd === g[0] ? " is-chon" : "") + "' data-d-gd='" + g[0] + "'><i class='fas " + g[2] + "' aria-hidden='true'></i><span><small>" + g[1] + "</small><b>" + n + "</b>" + (g[0] && ds.length ? "<em>(" + (100 * n / ds.length).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%)</em>" : "") + "</span></button>";
            }).join("") + "</div>";
            var nQua = ds.filter(function (x) { return x.TrangThai === "TRE"; }).length, nDs = ds.filter(function (x) { return !st.gd || x.GiaiDoan === st.gd; }).length;
            h += "<div class='qds-tab' role='tablist'>" + TAB.map(function (t) {
                var la = t[0].charAt(0) === "/", chon = st.tab === t[0];
                return la ? "<a class='qds-tb' href='" + t[0] + "'><i class='fas " + t[2] + "' aria-hidden='true'></i>" + t[1] + "</a>"
                    : "<button type='button' role='tab' aria-selected='" + chon + "' class='qds-tb" + (chon ? " is-chon" : "") + (t[0] === "quahan" ? " is-do" : "") + "' data-d-tab='" + t[0] + "'><i class='fas " + t[2] + "' aria-hidden='true'></i>" + t[1] + (t[0] === "quahan" ? " (" + nQua + ")" : t[0] === "ds" ? " (" + nDs + ")" : "") + "</button>";
            }).join("") + "</div>";
            var l = ds.filter(function (x) { return (!st.gd || x.GiaiDoan === st.gd) && (st.tab !== "quahan" || x.TrangThai === "TRE"); });
            var so = Math.max(1, Math.ceil(l.length / st.cs)); if (st.trang > so) st.trang = so;
            var p = l.slice((st.trang - 1) * st.cs, st.trang * st.cs), cot = tien ? 11 : 8;
            var tenGd = (GD.filter(function (g) { return g[0] === st.gd; })[0] || GD[0])[1];
            h += "<section class='qds-khung'><div class='qds-dau'><h3><i class='fas fa-play-circle' aria-hidden='true'></i> " + (st.tab === "quahan" ? "Dự án quá hạn" : (st.gd ? tenGd : "Dự án") + " – Danh sách hợp đồng") + " (" + l.length + ")</h3>" +
                (tien ? "<div class='qds-tong'>Tổng giá trị HĐ: <b>" + ty(sum(l, "GiaTriHD")) + "</b><span>|</span>Doanh thu: <b>" + ty(sum(l, "DoanhThu")) + "</b><span>|</span>Chi phí: <b>" + ty(sum(l, "ChiPhi")) + "</b><span>|</span>LN tạm tính: <b>" + ty(sum(l, "DoanhThu") - sum(l, "ChiPhi")) + "</b></div>" : "") + "</div>" +
                "<div class='qds-cuon'><table class='table qds-bang'><thead><tr><th>#</th><th>Mã dự án<br><small>Số hợp đồng</small></th><th>Tên dự án / Chủ đầu tư</th>" + (tien ? "<th class='so'>Giá trị HĐ<br><small>(tỷ)</small></th>" : "") +
                "<th>Thời gian thực hiện</th><th>Tiến độ</th><th>Trạng thái</th>" + (tien ? "<th class='so'>Doanh thu<br><small>(tỷ)</small></th><th class='so'>Chi phí TT<br><small>(tỷ)</small></th><th class='so'>LN tạm tính<br><small>(tỷ)</small></th>" : "") + "<th>Thao tác</th></tr></thead><tbody>" +
                (p.length ? p.map(function (r, i) {
                    var k = (r.GiaiDoan === "BAOHANH" && r.TrangThai === "DUNG" ? TT.BAOTRI : TT[r.TrangThai]) || TT.DUNG, pt = Math.max(0, Math.min(100, Number(r.TienDo || 0)));
                    return "<tr><td class='qds-stt'>" + ((st.trang - 1) * st.cs + i + 1) + "</td><td class='qds-nw qds-ma-o'><b class='qds-ma'>" + E(r.MaDuAn) + "</b><small>" + E(r.SoHopDong || "") + "</small></td>" +
                        "<td class='qds-ten'><div class='qds-ten-o'>" + (w.SBDuAnAnh ? SBDuAnAnh.html(r.Id, r.MaDuAn, { sua: true, ten: r.TenDuAn }) : "") + (w.SBChamNhanh && SBChamNhanh.qrNho ? "<span class='qds-qr'>" + SBChamNhanh.qrNho(r.Id) + "</span>" : "") +
                        "<div><a href='#' data-d-xem='" + r.Id + "' title='" + E(r.TenDuAn) + "'>" + E(r.TenDuAn) + "</a><small title='" + E(r.ChuDauTu || "") + "'>" + E(r.ChuDauTu || "") + "</small></div></div></td>" +
                        (tien ? "<td class='so' data-n='Giá trị HĐ (tỷ)'>" + ty(r.GiaTriHD, false) + "</td>" : "") + "<td class='qds-nw' data-n='Thời gian'>" + ng(r.BatDau) + " – " + ng(r.KetThuc) + "</td>" +
                        "<td class='qds-td-td' data-n='Tiến độ'><span class='qds-pt'>" + pt.toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%</span><div class='qds-thanh'><i class='" + k[1] + "' style='width:" + pt + "%'></i></div></td>" +
                        "<td data-n='Trạng thái'><span class='qds-nhan " + k[1] + "'><i class='fas " + k[2] + "' aria-hidden='true'></i> " + k[0] + "</span></td>" +
                        (tien ? "<td class='so' data-n='Doanh thu (tỷ)'>" + ty(r.DoanhThu, false) + "</td><td class='so' data-n='Chi phí TT (tỷ)'>" + ty(r.ChiPhi, false) + "</td><td class='so' data-n='LN tạm tính (tỷ)'>" + ty(Number(r.DoanhThu || 0) - Number(r.ChiPhi || 0), false) + "</td>" : "") +
                        "<td class='qds-nw qds-tt'><button type='button' class='btn btn-light qds-nut' data-d-xem='" + r.Id + "' aria-label='Xem dự án'><i class='far fa-eye' aria-hidden='true'></i></button>" +
                        (suaDuoc(r.Id) ? "<button type='button' class='btn btn-light qds-nut' data-d-sua='" + r.Id + "' aria-label='Sửa dự án' title='Sửa dự án'><i class='fas fa-pen' aria-hidden='true'></i></button>" : "") +
                        "<button type='button' class='btn btn-light qds-nut' data-d-them-tt='" + r.Id + "' aria-label='Thao tác khác' title='Thao tác khác' aria-haspopup='menu'><i class='fas fa-ellipsis-v' aria-hidden='true'></i></button></td></tr>";
                }).join("") : "<tr><td colspan='" + cot + "' class='qds-trong'>Không có dữ liệu</td></tr>") + "</tbody></table></div>" +
                "<div class='qds-trang'><label class='qds-cs'>Hiển thị <select class='form-control' data-d-cs aria-label='Số dòng mỗi trang'>" + [10, 20, 50, 100].map(function (n) { return "<option" + (n === st.cs ? " selected" : "") + ">" + n + "</option>"; }).join("") + "</select> dòng/trang</label>" +
                "<span class='qds-trang-phai'><span>Tổng: <b>" + l.length + "</b> dự án</span><span class='qds-so'>" +
                "<button type='button' class='btn btn-light' data-d-tr='1'" + (st.trang <= 1 ? " disabled" : "") + " aria-label='Trang đầu'><i class='fas fa-angle-double-left' aria-hidden='true'></i></button>" +
                "<button type='button' class='btn btn-light' data-d-tr='" + (st.trang - 1) + "'" + (st.trang <= 1 ? " disabled" : "") + " aria-label='Trang trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button>" +
                Array.from({ length: so }, function (_, i) { return i + 1; }).filter(function (n) { return n === 1 || n === so || Math.abs(n - st.trang) <= 2; })
                    .map(function (n, i, ds) { return (i && n - ds[i - 1] > 1 ? "<span class='qds-ba' aria-hidden='true'>…</span>" : "") + "<button type='button' class='btn " + (n === st.trang ? "btn-primary" : "btn-light") + "' data-d-tr='" + n + "'" + (n === st.trang ? " aria-current='page'" : "") + ">" + n + "</button>"; }).join("") +   // 13/12: khoảng trang bị bỏ hiện «…»
                "<button type='button' class='btn btn-light' data-d-tr='" + (st.trang + 1) + "'" + (st.trang >= so ? " disabled" : "") + " aria-label='Trang sau'><i class='fas fa-chevron-right' aria-hidden='true'></i></button>" +
                "<button type='button' class='btn btn-light' data-d-tr='" + so + "'" + (st.trang >= so ? " disabled" : "") + " aria-label='Trang cuối'><i class='fas fa-angle-double-right' aria-hidden='true'></i></button></span></span></div></section>";
            datNoi(h);
        }
        // Kỳ trước cùng độ dài (chỉ đếm số dự án cho ▲▼ thẻ «Tổng dự án»; cùng nguồn, cùng lọc)
        function napTruoc(lan) {
            truoc = null; if (!st.tu || !st.den) return;
            var a = new Date(st.tu + "T00:00:00"), b = new Date(st.den + "T00:00:00"); if (isNaN(a) || isNaN(b) || b < a) return;
            var den = new Date(a); den.setDate(den.getDate() - 1); var tu = new Date(den); tu.setDate(tu.getDate() - Math.round((b - a) / 864e5));
            $.ajax({ url: "/QuanLyCongViec/QldaDanhSach", type: "GET", dataType: "json", global: false, data: { tuNgay: iso(tu), denNgay: iso(den), tuKhoa: st.k || null, phongBanId: st.pb || null, nguoiPhuTrachId: st.ng || null } })
                .done(function (r) { if (lan !== lanNap || !r || !r.IsSuccess) return; truoc = ((r.Data || [])[0] || []).length; if (coDs) ve(); });   // 16/12: danh sách chính chưa về / lỗi thì không vẽ đè thành «0 dự án»
        }
        var lanNap = 0, coDs = false;
        function nap() {
            var lan = ++lanNap; coDs = false; napTruoc(lan);
            $.ajax({ url: "/QuanLyCongViec/QldaDanhSach", type: "GET", dataType: "json", global: false, data: { tuNgay: st.tu || null, denNgay: st.den || null, tuKhoa: st.k || null, phongBanId: st.pb || null, nguoiPhuTrachId: st.ng || null } })
                .done(function (r) {
                    if (lan !== lanNap) return;
                    if (!r || !r.IsSuccess) return datNoi("<p class='qds-trong text-danger'>" + E((r && r.Message) || "Không tải được.") + "</p>");
                    var D = r.Data || []; ds = D[0] || []; coDs = true;
                    if (!lo) { lo = true;
                        $el.find("[data-d='pb']").append((D[1] || []).map(function (x) { return "<option value='" + x.Id + "'>" + E(x.TenGoi) + "</option>"; }).join(""));
                        $el.find("[data-d='ng']").append((D[2] || []).map(function (x) { return "<option value='" + x.Id + "'>" + E(x.Ten) + "</option>"; }).join("")); }
                    ve();
                }).fail(function () { if (lan !== lanNap) return; datNoi("<p class='qds-trong text-danger'>Mất kết nối, hãy thử lại.</p>"); });
        }
        function demLoc() {
            var n = (st.pb ? 1 : 0) + (st.ng ? 1 : 0) + (st.tu !== nam + "-01-01" || st.den !== nam + "-12-31" ? 1 : 0);
            $el.find("[data-d-dem]").text(n).prop("hidden", !n);
            $el.find(".qds-nut-loc").toggleClass("is-co", !!n);
        }
        function moLoc(mo) {
            var $m = $el.find("[data-d-locmo]"); if (mo == null) mo = $m.prop("hidden");
            $m.prop("hidden", !mo); $el.find(".qds-nut-loc").attr("aria-expanded", mo ? "true" : "false").toggleClass("is-mo", !!mo);
            if (mo) $m.find("select").first().trigger("focus"); else $el.find(".qds-nut-loc").trigger("focus");
        }
        $el.on("click", "[data-d-loc]", function () { moLoc(); })
            .on("keydown", "[data-d-locmo]", function (e) { if (e.key === "Escape" && !$(e.target).closest(".k-datepicker").length) { e.stopPropagation(); moLoc(false); } })
            .on("click", "[data-d-locxoa]", function () {
                st.pb = st.ng = ""; st.tu = nam + "-01-01"; st.den = nam + "-12-31"; st.trang = 1;
                $el.find("[data-d='pb'],[data-d='ng']").val("");
                $el.find("input[data-d='tu']").val(st.tu); $el.find("input[data-d='den']").val(st.den);
                $el.find(".qds-ngay input.k-input").each(function (i) { var k = $(this).data("kendoDatePicker"); if (k) k.value(i ? new Date(nam, 11, 31) : new Date(nam, 0, 1)); });
                demLoc(); nap();
            });
        $el.on("change", "select[data-d], input[type=date][data-d]", function () { st[this.getAttribute("data-d")] = this.value; st.trang = 1; demLoc(); nap(); })
            .on("compositionstart", "[data-d='k']", function () { dangGhep = true; clearTimeout(hen); })
            .on("compositionend", "[data-d='k']", function () { dangGhep = false; $(this).trigger("input"); })
            .on("input", "[data-d='k']", function () { if (dangGhep) return; var o = this; clearTimeout(hen); hen = setTimeout(function () { if (dangGhep) return; st.k = $.trim(o.value); st.trang = 1; nap(); }, 350); })
            .on("click", "[data-d-gd]", function () { st.gd = this.getAttribute("data-d-gd"); st.trang = 1; ve(); })
            .on("click", "[data-d-tab]", function () { st.tab = this.getAttribute("data-d-tab"); st.trang = 1; ve(); })
            .on("click", "[data-d-tr]", function () { st.trang = +this.getAttribute("data-d-tr"); ve(); })
            .on("change", "[data-d-cs]", function () { st.cs = +this.value || 10; st.trang = 1; ve(); })
            .on("click", "[data-d-xem]", function (e) { e.preventDefault(); var id = this.getAttribute("data-d-xem"); if (typeof w.xemThongTinNew === "function") w.xemThongTinNew(id); })
            .on("click", "[data-d-sua]", function () { var id = this.getAttribute("data-d-sua"); if (opt.lam && opt.lam.sua) opt.lam.sua(id, dong(id)); else if (typeof w.suaThongTinNew === "function") w.suaThongTinNew(id); })
            .on("click", "[data-d-them-tt]", function (e) { e.stopPropagation(); moMenu(this, this.getAttribute("data-d-them-tt")); })
            .on("click", "[data-d-them]", function () { if (typeof w.themThongTin === "function") w.themThongTin(); });
        nap();
        return { docLai: nap, cua: dong };
    }
    w.SBQldaDanhSach = { mo: mo };
})(window, window.jQuery);
