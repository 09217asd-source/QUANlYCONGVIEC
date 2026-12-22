/* sb-khcp.js (05/12/2026) — Quy trình chi phí (Mo ta quy trinh chi phi.docx, mục II):
   theo dõi KẾ HOẠCH DỰ TRÙ ↔ CHI PHÍ THỰC TẾ thời gian thực cho mọi dự án + lời lỗ ước tính + cảnh báo.
   - SBKhcp.mo({tinhTrang})      cửa sổ toàn bộ dự án: đã/chưa có kế hoạch, đã phát sinh chi phí, vượt / sắp vượt, ước lợi nhuận
   - SBKhcp.moDuAn(id, ten, {tab:'cv'})    chi tiết một dự án: theo nguồn (lương phân hệ Lương, thời vụ/bảng lương dự án, chấm công tạm tính,
                                 ĐNTT, tạm ứng, phiếu chi, ghi nhận) · theo tháng · từng khoản (mở màn gốc) · theo công việc dự án
                                 (liên kết dòng kế hoạch ↔ Thiết lập công việc Dự Án, so khối lượng / tiền công thực tế)
   Số liệu: POST /ChiPhiDuAn/LaiLoApi/khcp-* → sp_DUAN_KHCP_TheoDoi (nguồn chung fn_DUAN_ChiPhiThucTe + lương phân bổ, như Lãi/lỗ dự án).
   Quyền: «Quản lý chi phí dự án»; lương / lợi nhuận chỉ hiện khi có quyền xem Lương (BE tự quyết). Màu theo theme-*; có nút ✕, Esc, bấm nền để đóng. */
(function ($) {
    if (window.SBKhcp) return;
    var API = "/ChiPhiDuAn/LaiLoApi/";
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function tien(v) { return v == null || v === "" ? "—" : Math.round(+v).toLocaleString("vi-VN"); }
    function gon(v) {
        if (v == null || v === "") return "—"; var a = Math.abs(+v), s = +v < 0 ? "−" : "";
        return a >= 1e9 ? s + (a / 1e9).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " tỷ" : a >= 1e6 ? s + (a / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " tr" : s + Math.round(a).toLocaleString("vi-VN");
    }
    function ngay(v) { var d = v && (window.kendo ? kendo.parseDate(v) : new Date(v)); return d && !isNaN(d) ? ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear() : ""; }
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function goi(ten, data) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(data || {}), dataType: "json" })
            .then(function (r) { if (r && r.Success) return r.Result; return $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise(); },
                  function () { return $.Deferred().reject("Lỗi kết nối máy chủ (chức năng cần cập nhật BE / chạy script quytrinh_chiphi_05-12.sql).").promise(); });
    }
    var TT = {
        VUOT: ["Vượt kế hoạch", "exclamation-triangle", "bad"], PS_KHONG_KH: ["Phát sinh chưa có kế hoạch", "exclamation-circle", "bad"],
        SAP_VUOT: ["Sắp vượt (≥ 80%)", "tachometer-alt", "warn"], TRONG_NS: ["Trong ngân sách", "check-circle", "ok"],
        CHUA_PS: ["Có kế hoạch · chưa phát sinh", "hourglass-start", "mute"], CHUA_KH: ["Chưa có kế hoạch", "file-alt", "mute"]
    };
    var NG = {
        LUONG: "user-tie", TUCHI: "hand-holding-usd", THOIVU: "users", GHINHAN: "clipboard-check", DNTT: "file-signature",
        CONGTAC: "suitcase", PHIEUCHI: "receipt", THUCHIEN: "project-diagram", DINHKY: "server", TAISAN: "laptop", XE: "car"
    };

    /* ---------------- khung cửa sổ (✕ · Esc · bấm nền) ---------------- */
    function cuaSo(tieuDe, phu) {
        css();
        var $m = $("<div class='khcp-nen' role='dialog' aria-modal='true'><div class='khcp-hop'><div class='khcp-dau'><div><h2>" + E(tieuDe) + "</h2>" +
            (phu ? "<small>" + E(phu) + "</small>" : "") + "</div><button type='button' class='khcp-dong' aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times'></i></button></div>" +
            "<div class='khcp-than'></div></div></div>").appendTo("body");
        // 06/12/2026: mở được từ cửa sổ khác (Nhập nhanh sản lượng z 10060, popup Kendo…) → nổi trên khung đang mở; Esc chỉ đóng khung này
        var z = 1050; $(".sln-nen,.k-window,.k-overlay,.modal.show,.pb-nen,.pcld-nen").filter(":visible").each(function () { z = Math.max(z, (parseInt($(this).css("z-index"), 10) || 0) + 10); });
        $m.css("z-index", z);
        function esc(e) { if (e.key === "Escape" && $m.is($(".khcp-nen").last())) { e.preventDefault(); e.stopImmediatePropagation(); dong(); } }
        function dong() { $m.remove(); window.removeEventListener("keydown", esc, true); }
        $m.on("click", function (e) { if (e.target === this) dong(); });
        $m.find(".khcp-dong").on("click", dong);
        window.addEventListener("keydown", esc, true);
        return { $t: $m.find(".khcp-than"), dong: dong, $m: $m };
    }

    /* 07/12 (chủ dự án «Nút Theo chi phí kế hoạch cũng nhúng luôn»): vẽ NHÚNG vào khung của màn gọi thay cửa sổ.
       o = { $cho, quayLai: fn (nút ← quay lại màn trước), lopDong: lớp thêm cho nút ✕ (màn gọi tự bắt sự kiện đóng) } */
    function cuaSoNhung(tieuDe, phu, o) {
        css();
        var $m = o.$cho.html("<div class='khcp-nhung'><div class='khcp-dau'>" +
            (o.quayLai ? "<button type='button' class='khcp-lui' title='Quay lại so sánh dự trù' aria-label='Quay lại'><i class='fas fa-arrow-left'></i></button>" : "") +
            "<div class='khcp-dau-chu'><h2>" + E(tieuDe) + "</h2>" + (phu ? "<small>" + E(phu) + "</small>" : "") + "</div>" +
            "<button type='button' class='khcp-dong " + (o.lopDong || "") + "' aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times'></i></button></div>" +
            "<div class='khcp-than'></div></div>").children(".khcp-nhung");
        if (o.quayLai) $m.find(".khcp-lui").on("click", o.quayLai);
        return { $t: $m.find(".khcp-than"), dong: function () { }, $m: $m };
    }

    /* ---------------- toàn bộ dự án ---------------- */
    function mo(o) {
        o = o || {};
        var w = cuaSo("Kế hoạch chi phí ↔ thực tế (thời gian thực)", "Lũy kế từ 01/01/2025 đến hôm nay · nguồn chung với Lãi/lỗ dự án, Điều hành tài chính"),
            d = null, chip = o.tinhTrang || "", tim = "", sap = { k: "", t: 1 };
        w.$t.html("<div class='khcp-the'></div><div class='khcp-loc'><div class='khcp-chip' role='toolbar' aria-label='Lọc theo tình trạng'></div>" +
            "<label class='khcp-tim'><i class='fas fa-search'></i><input type='search' placeholder='Tìm mã, tên dự án, chủ đầu tư…' aria-label='Tìm dự án'></label>" +
            "<button type='button' class='btn btn-sm btn-light border khcp-tai' title='Tải lại'><i class='fas fa-sync-alt'></i></button></div>" +
            "<div class='khcp-ds'><div class='khcp-trong'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp chi phí…</div></div>" +
            "<p class='khcp-ghi'><i class='fas fa-info-circle'></i>Thực tế = đã chi + dự kiến chi (đã duyệt chưa chi, chấm công thời vụ tạm tính, tạm ứng chưa quyết toán) + lương nhân viên công ty phân bổ theo giờ công. " +
            "Ước lợi nhuận = giá trị hợp đồng (chưa có thì doanh thu) − MAX(kế hoạch, thực tế). Bấm dòng để xem chi tiết theo nguồn / công việc.</p>");
        w.$t.on("input", ".khcp-tim input", function () { tim = this.value; ve(); });
        w.$t.on("click", ".khcp-c", function () { chip = $(this).data("c") || ""; ve(); });
        w.$t.on("click", ".khcp-tai", tai);
        w.$t.on("click", "th[data-s]", function () { var k = $(this).data("s"); sap = { k: k, t: sap.k === k ? -sap.t : -1 }; ve(); });
        w.$t.on("click keydown", "tr[data-id]", function (e) {
            if (e.type === "keydown" && e.key !== "Enter") return;
            if ($(e.target).closest("a").length) return;
            moDuAn($(this).data("id"), $(this).data("ten"));
        });
        tai();
        function tai() {
            w.$t.find(".khcp-ds").html("<div class='khcp-trong'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp chi phí…</div>");
            goi("khcp-ds", {}).done(function (r) { d = r || { DuAn: [] }; ve(); })
                .fail(function (m) { w.$t.find(".khcp-ds").html("<div class='khcp-trong'>" + E(m) + "</div>"); });
        }
        function ve() {
            if (!d) return;
            var t = d.Tong || {}, coLuong = t.MucXem >= 2;
            w.$t.find(".khcp-the").html([
                ["Dự án có kế hoạch", (t.SoCoKeHoach || 0) + " / " + (t.SoDuAn || 0), "list-alt", ""],
                ["Chi phí kế hoạch", gon(t.KeHoach), "file-invoice-dollar", ""],
                ["Đã chi", gon(t.DaChi), "money-bill-wave", ""],
                ["Dự kiến chi (đã duyệt / tạm tính)", gon(t.DuKienChi), "hourglass-half", "warn"],
                coLuong ? ["Lương công ty phân bổ", gon(t.ChiPhiLuong), "user-tie", ""] : null,
                ["Doanh thu ghi nhận", gon(t.DoanhThu), "hand-holding-usd", "ok"],
                coLuong ? ["Lợi nhuận thực tế", gon(t.LoiNhuanThucTe), "balance-scale", (+t.LoiNhuanThucTe < 0 ? "bad" : "ok")] : null,
                coLuong ? ["Ước lợi nhuận khi kết thúc", gon(t.LoiNhuanUoc), "chart-line", (+t.LoiNhuanUoc < 0 ? "bad" : "ok")] : null
            ].filter(Boolean).map(function (x) { return "<div class='khcp-o " + x[3] + "'><i class='fas fa-" + x[2] + "'></i><span>" + E(x[0]) + "</span><b>" + E(x[1]) + "</b></div>"; }).join(""));
            var dem = {}; (d.DuAn || []).forEach(function (r) { dem[r.TinhTrang] = (dem[r.TinhTrang] || 0) + 1; });
            w.$t.find(".khcp-chip").html("<button type='button' class='khcp-c" + (chip ? "" : " on") + "' data-c=''>Tất cả <b>" + (d.DuAn || []).length + "</b></button>" +
                Object.keys(TT).map(function (k) { return "<button type='button' class='khcp-c " + TT[k][2] + (chip === k ? " on" : "") + (dem[k] ? "" : " khcp-0") + "' data-c='" + k + "'><i class='fas fa-" + TT[k][1] + "'></i>" + TT[k][0] + " <b>" + (dem[k] || 0) + "</b></button>"; }).join(""));
            var q = chuan(tim), l = (d.DuAn || []).filter(function (r) { return (!chip || r.TinhTrang === chip) && (!q || chuan(r.MaDuAn + " " + r.TenDuAn + " " + r.ChuDauTu).indexOf(q) >= 0); });
            if (sap.k) l.sort(function (a, b) { var x = a[sap.k], y = b[sap.k]; if (typeof x === "string" || typeof y === "string") return String(x || "").localeCompare(String(y || ""), "vi") * sap.t; return ((+x || 0) - (+y || 0)) * sap.t; });
            var cot = [["MaDuAn", "Dự án / Chủ đầu tư", ""], ["TinhTrang", "Tình trạng", ""], ["KeHoach", "Kế hoạch", "so"], ["DaChi", "Đã chi", "so"], ["DuKienChi", "Dự kiến chi", "so"]];
            if (coLuong) cot.push(["ChiPhiLuong", "Lương phân bổ", "so"]);
            cot.push(["TongThucTe", "Thực tế + dự kiến", "so"], ["TyLeDung", "Mức dùng", ""], ["DoanhThu", "Doanh thu", "so"]);
            if (coLuong) cot.push(["LoiNhuanUoc", "Ước lợi nhuận", "so"]);
            var tong = { KeHoach: 0, DaChi: 0, DuKienChi: 0, ChiPhiLuong: 0, TongThucTe: 0, DoanhThu: 0, LoiNhuanUoc: 0 };
            l.forEach(function (r) { Object.keys(tong).forEach(function (k) { tong[k] += +r[k] || 0; }); });
            w.$t.find(".khcp-ds").html(l.length ? "<div class='khcp-cuon'><table class='khcp-bang'><thead><tr>" + cot.map(function (c) {
                return "<th data-s='" + c[0] + "' class='" + c[2] + "' title='Bấm để sắp xếp'>" + c[1] + (sap.k === c[0] ? (sap.t > 0 ? " ▲" : " ▼") : "") + "</th>";
            }).join("") + "</tr></thead><tbody>" + l.map(function (r) {
                var t2 = TT[r.TinhTrang] || ["", "", ""], pt = r.TyLeDung == null ? null : +r.TyLeDung;
                return "<tr data-id='" + E(r.DuAnId) + "' data-ten='" + E(r.TenDuAn) + "' tabindex='0'>" +
                    "<td><b>" + E(r.MaDuAn || "") + "</b><div class='khcp-ten'>" + E(r.TenDuAn || "") + "</div><small>" + E(r.ChuDauTu || "") +
                    (r.KeHoachId ? " · KH v" + E(r.PhienBan) + " " + E(r.TrangThaiKHText || "") : "") + "</small></td>" +
                    "<td><span class='khcp-tt " + t2[2] + "'><i class='fas fa-" + t2[1] + "'></i>" + E(t2[0]) + "</span>" +
                    (r.TinhTrang === "CHUA_KH" || r.TinhTrang === "PS_KHONG_KH" ? "<a class='khcp-lap' href='/KeHoachChiPhi?lap=" + E(r.DuAnId) + "' title='Lập kế hoạch dự trù cho dự án này'><i class='fas fa-plus'></i>Lập kế hoạch</a>" : "") + "</td>" +
                    "<td class='so'>" + tien(r.KeHoach) + "</td><td class='so'>" + tien(r.DaChi) + "</td><td class='so'>" + tien(r.DuKienChi) + "</td>" +
                    (coLuong ? "<td class='so'>" + tien(r.ChiPhiLuong) + "</td>" : "") +
                    "<td class='so'><b>" + tien(r.TongThucTe) + "</b></td>" +
                    "<td>" + (pt == null ? "<span class='khcp-mo'>—</span>" : "<div class='khcp-thanh " + t2[2] + "' title='" + pt + "% kế hoạch'><i style='width:" + Math.min(pt, 100) + "%'></i></div><small>" + pt.toLocaleString("vi-VN") + "%</small>") + "</td>" +
                    "<td class='so'>" + tien(r.DoanhThu) + "</td>" +
                    (coLuong ? "<td class='so " + (+r.LoiNhuanUoc < 0 ? "am" : "") + "'>" + tien(r.LoiNhuanUoc) + "</td>" : "") + "</tr>";
            }).join("") + "</tbody><tfoot><tr><td colspan='2'>Cộng " + l.length + " dự án</td><td class='so'>" + tien(tong.KeHoach) + "</td><td class='so'>" + tien(tong.DaChi) + "</td><td class='so'>" + tien(tong.DuKienChi) + "</td>" +
                (coLuong ? "<td class='so'>" + tien(tong.ChiPhiLuong) + "</td>" : "") + "<td class='so'>" + tien(tong.TongThucTe) + "</td><td></td><td class='so'>" + tien(tong.DoanhThu) + "</td>" +
                (coLuong ? "<td class='so " + (tong.LoiNhuanUoc < 0 ? "am" : "") + "'>" + tien(tong.LoiNhuanUoc) + "</td>" : "") + "</tr></tfoot></table></div>"
                : "<div class='khcp-trong'>Không có dự án phù hợp.</div>");
        }
        return w;
    }

    /* ---------------- một dự án ---------------- */
    function moDuAn(id, ten, opt) {
        if (!id) return;
        var phu = "Kế hoạch ↔ thực tế · theo nguồn, tháng, khoản chi và công việc dự án";
        var w = opt && opt.$cho && opt.$cho.length ? cuaSoNhung(ten || "Chi phí dự án", phu, opt) : cuaSo(ten || "Chi phí dự án", phu), tab = "nguon";
        w.$t.html("<div class='khcp-tab' role='tablist'><button type='button' class='on' data-t='nguon' role='tab'><i class='fas fa-layer-group'></i>Theo nguồn chi phí</button>" +
            "<button type='button' data-t='cv' role='tab'><i class='fas fa-tasks'></i>Theo công việc<span class='khcp-phu'> (sản lượng)</span></button></div><div class='khcp-noi'></div>");
        w.$t.on("click", ".khcp-tab button", function () { tab = $(this).data("t"); $(this).addClass("on").siblings().removeClass("on"); (tab === "cv" ? cv : nguon)(); });
        if (opt && opt.tab === "cv") { tab = "cv"; w.$t.find(".khcp-tab button").removeClass("on").filter("[data-t='cv']").addClass("on"); cv(); } else nguon();
        function nguon() {
            var $n = w.$t.find(".khcp-noi").html("<div class='khcp-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            goi("khcp-nguon", { DuAnId: id }).done(function (r) {
                var tg = 0, tk = 0; (r.Nguon || []).forEach(function (x) { tg += +x.DaChi || 0; tk += +x.DuKien || 0; });
                var max = 1; (r.Thang || []).forEach(function (x) { max = Math.max(max, (+x.DaChi || 0) + (+x.DuKien || 0) + (+x.Luong || 0)); });
                $n.html("<div class='khcp-the'><div class='khcp-o'><i class='fas fa-money-bill-wave'></i><span>Đã chi</span><b>" + gon(tg) + "</b></div>" +
                    "<div class='khcp-o warn'><i class='fas fa-hourglass-half'></i><span>Dự kiến chi</span><b>" + gon(tk) + "</b></div>" +
                    "<div class='khcp-o'><i class='fas fa-calculator'></i><span>Tổng</span><b>" + gon(tg + tk) + "</b></div></div>" +
                    "<h3>Theo nguồn</h3><table class='khcp-bang'><thead><tr><th>Nguồn</th><th class='so'>Số khoản</th><th class='so'>Đã chi</th><th class='so'>Dự kiến chi</th></tr></thead><tbody>" +
                    (r.Nguon || []).map(function (x) { return "<tr><td><i class='fas fa-" + (NG[x.Nguon] || "circle") + " khcp-ic'></i>" + E(x.TenNguon) + "</td><td class='so'>" + (x.SoKhoan || "") + "</td><td class='so'>" + tien(x.DaChi) + "</td><td class='so'>" + tien(x.DuKien) + "</td></tr>"; }).join("") +
                    "</tbody></table><h3>Theo tháng</h3><div class='khcp-cot'>" + (r.Thang || []).map(function (x) {
                        var a = +x.DaChi || 0, b = +x.DuKien || 0, c = +x.Luong || 0;
                        return "<div title='" + E("T" + x.Thang + "/" + x.Nam + ": đã chi " + tien(a) + " · dự kiến " + tien(b) + " · lương " + tien(c)) + "'><span class='khcp-cot-c'><i class='l' style='height:" + (100 * c / max) + "%'></i><i class='d' style='height:" + (100 * b / max) + "%'></i><i class='a' style='height:" + (100 * a / max) + "%'></i></span><small>" + x.Thang + "/" + String(x.Nam).slice(2) + "</small></div>";
                    }).join("") + "</div><div class='khcp-chuthich'><span class='a'>Đã chi</span><span class='d'>Dự kiến</span><span class='l'>Lương phân bổ</span></div>" +
                    "<h3>Các khoản (mới nhất)</h3><div class='khcp-cuon'><table class='khcp-bang'><thead><tr><th>Ngày</th><th>Nguồn</th><th>Nội dung</th><th>Trạng thái</th><th class='so'>Số tiền</th></tr></thead><tbody>" +
                    ((r.Khoan || []).map(function (k) {
                        return "<tr><td>" + ngay(k.Ngay) + "</td><td>" + E(k.Nguon) + "</td><td>" + (k.Url ? "<a href='" + E(k.Url) + "' target='_blank' rel='noopener'>" + E(k.NoiDung) + "</a>" : E(k.NoiDung)) + "</td><td>" +
                            (k.DuKien ? "<span class='khcp-tt warn'>" + E(k.TrangThai) + "</span>" : E(k.TrangThai)) + "</td><td class='so'>" + tien(k.SoTien) + "</td></tr>";
                    }).join("") || "<tr><td colspan='5' class='khcp-trong'>Chưa có khoản chi nào.</td></tr>") + "</tbody></table></div>");
            }).fail(function (m) { $n.html("<div class='khcp-trong'>" + E(m) + "</div>"); });
        }
        function cv(baoLuu) {
            var $n = w.$t.find(".khcp-noi").html("<div class='khcp-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            goi("khcp-cv", { DuAnId: id }).done(function (r) {
                var dm = r.DanhMuc || [], doi = {}, daAp = 0, loiLuu = "";
                function chon(dong) {
                    var v = (doi[dong.DongId] !== undefined ? doi[dong.DongId] : dong.CongViecId) || "";
                    return "<select data-dong='" + E(dong.DongId) + "'" + (doi[dong.DongId] !== undefined ? " class='khcp-doi'" : "") + " aria-label='Công việc dự án'><option value=''>— chưa liên kết —</option>" +
                        dm.map(function (c) { return "<option value='" + E(c.Id) + "'" + (String(c.Id).toLowerCase() === String(v).toLowerCase() ? " selected" : "") + ">" + E(c.TenGoi + " (" + c.Ma + ")") + "</option>"; }).join("") + "</select>" +
                        (!dong.CongViecId && dong.GoiYId && doi[dong.DongId] === undefined ? "<button type='button' class='khcp-goiy' data-dong='" + E(dong.DongId) + "' data-cv='" + E(dong.GoiYId) + "' title='Dùng gợi ý theo tên'><i class='fas fa-magic'></i></button>" : "");
                }
                /* 06/12/2026 — ĐÁNH GIÁ CHI TIẾT kế hoạch ↔ chấm công theo CÔNG VIỆC (CongViecController) + chi phí:
                   KL kế hoạch = KhoiLuongKH (SP: thành tiền ÷ đơn giá; đơn giá công/ngày → số công × định mức / ngày của công việc),
                   KL thực tế = chấm công sản lượng; so % khối lượng với % tiền công, đơn giá / đơn vị kế hoạch ↔ thực tế.
                   Dòng công việc chi phí (mã cp-…) so với chi phí thực tế ngoài nhân công (khcp-nguon, không tính LUONG/THOIVU/LUONG_UOC). */
                var NC = { LUONG: 1, LUONG_UOC: 1, THOIVU: 1 }, nguonR = null;
                function laCp(x) { return /^cp-/i.test(String(x.MaCongViec || "").trim()) || !x.CongViecId; }
                function danhGia(x) {
                    if (!x.CongViecId) return ["Chưa gắn công việc", "mute"];
                    var kh = +x.KhoiLuongKH || 0, kt = +x.KhoiLuongTT || 0, tk = +x.ThanhTienKH || 0, tt = +x.ThanhTienTT || 0;
                    if (!kt && !tt) return ["Chưa chấm công", "mute"];
                    if (!kh) return [tk ? "Thiếu định mức / ngày ở danh mục" : "Chưa dự trù khối lượng", "warn"];
                    var pk = kt / kh, pt = tk ? tt / tk : null;
                    if (pt != null && pt > 1) return ["Vượt tiền công kế hoạch", "bad"];
                    if (pk >= 1) return ["Đạt khối lượng", "ok"];
                    if (pt != null && pt - pk > 0.1) return ["Chi nhanh hơn khối lượng", "warn"];
                    if (pt != null && pk - pt > 0.1) return ["Tiết kiệm so với kế hoạch", "ok"];
                    return ["Đúng kế hoạch", "ok"];
                }
                function pc(a, b) { return b > 0 && a != null ? Math.round(1000 * a / b) / 10 : null; }
                function thanh(p) { return p == null ? "—" : "<div class='khcp-thanh " + (p > 100 ? "bad" : "ok") + "'><i style='width:" + Math.min(p, 100) + "%'></i></div><small>" + p.toLocaleString("vi-VN") + "%</small>"; }
                function dg(t, k) { return k > 0 && t ? tien(t / k) : "—"; }
                function veCv() {
                    var dong = r.Dong || [], co = dong.filter(function (x) { return x.CongViecId; }).length,
                        goiY = dong.filter(function (x) { return !x.CongViecId && x.GoiYId && doi[x.DongId] === undefined; }).length;
                    var nc = dong.filter(function (x) { return !laCp(x); }), cp = dong.filter(laCp);
                    var tkNc = 0, ttNc = 0, tkCp = 0, ttCp = null, ttNg = 0, dem = { bad: 0, warn: 0 };
                    nc.forEach(function (x) { tkNc += +x.ThanhTienKH || 0; ttNc += +x.ThanhTienTT || 0; var g = danhGia(x); if (dem[g[1]] != null) dem[g[1]]++; });
                    cp.forEach(function (x) { tkCp += +x.ThanhTienKH || 0; });
                    (r.NgoaiKeHoach || []).forEach(function (x) { ttNg += +x.ThanhTien || 0; });
                    if (nguonR) { ttCp = 0; (nguonR.Nguon || []).forEach(function (n) { if (!NC[n.Nguon]) ttCp += (+n.DaChi || 0) + (+n.DuKien || 0); }); }
                    var o = function (ic, ten, kh, tt, ghi) { var p = pc(tt, kh); return "<div class='khcp-o " + (p > 100 ? "bad" : p >= 80 ? "warn" : "") + "'><i class='fas fa-" + ic + "'></i><span>" + ten + "</span><b>" + (tt == null ? "…" : gon(tt)) + " / " + gon(kh) + (p == null ? "" : " · " + p.toLocaleString("vi-VN") + "%") + "</b>" + (ghi ? "<small class='khcp-mo'>" + ghi + "</small>" : "") + "</div>"; };
                    function bang(ds, laNc) {
                        return "<div class='khcp-cuon'><table class='khcp-bang khcp-ss'><thead><tr><th>Dòng kế hoạch · công việc</th>" +
                            (laNc ? "<th class='so'>KL kế hoạch</th><th class='so'>KL chấm công</th><th>Tiến độ KL</th>" : "") +
                            "<th class='so'>Tiền kế hoạch</th><th class='so'>" + (laNc ? "Tiền công thực tế" : "Thực tế") + "</th>" + (laNc ? "<th>% tiền</th><th class='so'>Đơn giá / đv<small>KH → TT</small></th><th>Đánh giá</th>" : "") + "</tr></thead><tbody>" +
                            ds.map(function (x) {
                                var dv = E(x.DonViCongViec || x.DVT || ""), g = danhGia(x), kh = +x.KhoiLuongKH || 0, kt = x.KhoiLuongTT == null ? null : +x.KhoiLuongTT;
                                return "<tr><td>" + E(x.NoiDungChi) + (x.IsDauRa ? " <span class='khcp-tt ok'>đầu ra</span>" : "") + "<small>" + chon(x) + "</small></td>" +
                                    (laNc ? "<td class='so'>" + (kh ? tien(kh) + "<small>" + dv + (x.SoCongKH ? " · " + tien(x.SoCongKH) + " công" : "") + "</small>" : "—") + "</td>" +
                                        "<td class='so'>" + (x.CongViecId && kt != null ? tien(kt) + "<small>" + dv + (x.SoNguoi ? " · " + x.SoNguoi + " người" : "") + (x.GioCong ? " · " + tien(x.GioCong) + " giờ" : "") + "</small>" : "—") + "</td>" +
                                        "<td>" + thanh(x.CongViecId ? pc(kt, kh) : null) + "</td>" : "") +
                                    "<td class='so'>" + tien(x.ThanhTienKH) + "</td><td class='so " + (+x.ThanhTienTT > +x.ThanhTienKH ? "am" : "") + "'>" + (laNc ? (x.CongViecId ? tien(x.ThanhTienTT) : "—") : "<span class='khcp-mo'>theo nguồn</span>") + "</td>" +
                                    (laNc ? "<td>" + thanh(x.CongViecId ? pc(+x.ThanhTienTT || 0, +x.ThanhTienKH || 0) : null) + "</td><td class='so'>" + dg(+x.ThanhTienKH, kh) + "<small>→ " + dg(+x.ThanhTienTT, kt) + "</small></td>" +
                                        "<td><span class='khcp-tt " + g[1] + "'>" + E(g[0]) + "</span></td>" : "") + "</tr>";
                            }).join("") + "</tbody></table></div>";
                    }
                    $n.html((dong.length ? "<div class='khcp-the'>" +
                            o("users-cog", "Nhân công theo công việc (chấm công / KH)", tkNc, ttNc, nc.length + " dòng · " + dem.bad + " vượt · " + dem.warn + " cần xem") +
                            o("receipt", "Chi phí khác (thực tế / KH)", tkCp, ttCp, "đã chi + dự kiến, không gồm lương / thời vụ") +
                            (ttNg ? "<div class='khcp-o bad'><i class='fas fa-exclamation-circle'></i><span>Chấm công ngoài kế hoạch</span><b>" + gon(ttNg) + "</b><small class='khcp-mo'>" + r.NgoaiKeHoach.length + " công việc</small></div>" : "") +
                        "</div><div class='khcp-loc'><span class='khcp-mo'>" + co + "/" + dong.length + " dòng kế hoạch đã gắn công việc</span>" +
                        /* 07/12/2026 — «Áp gợi ý» làm ngay tại chỗ: chỉ hiện khi còn gợi ý (kèm số), áp xong báo ngay trên thanh + tô dòng đã đổi, chưa ghi đến khi bấm «Lưu liên kết» */
                        (goiY ? "<button type='button' class='btn btn-sm btn-light border khcp-goiy-het' title='Gắn công việc gợi ý theo tên cho các dòng chưa liên kết'><i class='fas fa-magic mr-1'></i>Áp gợi ý (" + goiY + ")</button>" : "") +
                        /* 07/12/2026 — «Lưu liên kết» báo kết quả ngay trên thanh (không hộp Swal): lưu xong nạp lại bảng tại chỗ + «✓ Đã lưu N liên kết lúc …»; lỗi hiện đỏ tại chỗ, giữ lựa chọn để bấm lại */
                        (loiLuu ? "<span class='khcp-apxong loi' role='alert'><i class='fas fa-exclamation-circle'></i>" + E(loiLuu) + "</span>" :
                            baoLuu && !Object.keys(doi).length ? "<span class='khcp-apxong' role='status'><i class='fas fa-check-circle'></i>" + E(baoLuu) + "</span>" : "") +
                        (daAp ? "<span class='khcp-apxong'><i class='fas fa-check-circle'></i>Đã áp " + daAp + " gợi ý — bấm «Lưu liên kết» để ghi<button type='button' class='khcp-bo-ap' title='Bỏ các gợi ý vừa áp' aria-label='Bỏ các gợi ý vừa áp'><i class='fas fa-undo'></i></button></span>" : "") +
                        "<button type='button' class='btn btn-sm btn-primary khcp-luu' disabled><i class='fas fa-save mr-1'></i>Lưu liên kết" + (Object.keys(doi).length ? " (" + Object.keys(doi).length + ")" : "") + "</button></div>" +
                        "<h3><i class='fas fa-users-cog khcp-ic'></i>Nội dung công việc — khối lượng & tiền công</h3>" + (nc.length ? bang(nc, true) : "<div class='khcp-trong'>Chưa có dòng nhân công gắn công việc.</div>") +
                        (cp.length ? "<h3><i class='fas fa-receipt khcp-ic'></i>Chi phí khác theo kế hoạch<small class='khcp-mo'> — thực tế xem tab «Theo nguồn chi phí»</small></h3>" + bang(cp, false) : "")
                        : "<div class='khcp-trong'>Dự án chưa có kế hoạch dự trù — lập kế hoạch ở màn Kế hoạch chi phí.</div>") +
                        ((r.NgoaiKeHoach || []).length ? "<h3><i class='fas fa-exclamation-circle khcp-ic bad'></i>Công việc có sản lượng nhưng chưa có trong kế hoạch</h3><div class='khcp-cuon'><table class='khcp-bang'><thead><tr><th>Công việc</th><th class='so'>Khối lượng</th><th class='so'>Giờ công</th><th class='so'>Số người</th><th class='so'>Tiền công</th></tr></thead><tbody>" +
                            r.NgoaiKeHoach.map(function (x) { return "<tr><td>" + E((x.TenCongViec || "?") + (x.MaCongViec ? " (" + x.MaCongViec + ")" : "")) + "</td><td class='so'>" + tien(x.KhoiLuong) + "<small>" + E(x.DonViCongViec || "") + "</small></td><td class='so'>" + tien(x.GioCong) + "</td><td class='so'>" + (x.SoNguoi || "") + "</td><td class='so am'>" + tien(x.ThanhTien) + "</td></tr>"; }).join("") + "</tbody></table></div>" : "") +
                        "<p class='khcp-ghi'><i class='fas fa-info-circle'></i>Khối lượng kế hoạch quy về đơn vị của công việc ở «Công việc dự án & quy đổi»: đơn giá công / ngày → số công × định mức / ngày; đơn giá theo đơn vị → thành tiền ÷ đơn giá. Thực tế lấy từ chấm công sản lượng của dự án (chấm công lao động / chấm nhanh đã duyệt).</p>");
                    $n.find(".khcp-luu").prop("disabled", !Object.keys(doi).length);
                }
                goi("khcp-nguon", { DuAnId: id }).done(function (y) { nguonR = y || {}; if (w.$t.find(".khcp-tab .on").data("t") === "cv") veCv(); });
                veCv();
                $n.off(".khcp").on("change.khcp", "select[data-dong]", function () { doi[$(this).data("dong")] = this.value || null; loiLuu = ""; veCv(); })
                    .on("click.khcp", ".khcp-goiy", function () { doi[$(this).data("dong")] = $(this).data("cv"); veCv(); })
                    .on("click.khcp", ".khcp-goiy-het", function () {
                        var ap = []; (r.Dong || []).forEach(function (x) { if (!x.CongViecId && x.GoiYId && doi[x.DongId] === undefined) { doi[x.DongId] = x.GoiYId; ap.push(x.DongId); } });
                        daAp = ap.length; $n.data("khcpAp", ap); veCv();
                        var $d = $n.find("select.khcp-doi").first(); if ($d.length && $d[0].scrollIntoView) $d[0].scrollIntoView({ block: "nearest" });
                    })
                    .on("click.khcp", ".khcp-bo-ap", function () { ($n.data("khcpAp") || []).forEach(function (k) { delete doi[k]; }); daAp = 0; $n.removeData("khcpAp"); veCv(); })
                    .on("click.khcp", ".khcp-luu", function () {
                        var ds = Object.keys(doi).map(function (k) { return { DongId: k, CongViecId: doi[k], HeSo: 1 }; });
                        if (!ds.length) return;
                        $(this).prop("disabled", true).html("<i class='fas fa-circle-notch fa-spin mr-1'></i>Đang lưu…");
                        goi("khcp-lienket", { DuAnId: id, DanhSach: JSON.stringify(ds) }).done(function () {
                            var t = new Date(); cv("Đã lưu " + ds.length + " liên kết lúc " + ("0" + t.getHours()).slice(-2) + ":" + ("0" + t.getMinutes()).slice(-2));
                        }).fail(function (m) { loiLuu = "Chưa lưu được: " + (m || "lỗi máy chủ") + " — bấm Lưu để thử lại."; veCv(); });
                    });
            }).fail(function (m) { $n.html("<div class='khcp-trong'>" + E(m) + "</div>"); });
        }
        return w;
    }
    function thongBao(m, ok) {
        if (window.Swal && Swal.fire) Swal.fire({ icon: ok ? "success" : "error", text: m, timer: ok ? 1600 : undefined, showConfirmButton: !ok });
        else if (typeof window.toastr !== "undefined") toastr[ok ? "success" : "error"](m); else alert(m);
    }

    function css() {
        if (document.getElementById("sb-khcp-css")) return;
        $("<style id='sb-khcp-css'>" +
            ".khcp-nen{position:fixed;inset:0;z-index:1050;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".khcp-hop{background:var(--bg-card, #fff);border-radius:var(--sb-bo-khung,10px);width:min(1320px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}" +
            ".khcp-dau{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:12px 16px;border-bottom:1px solid var(--border-color, #e9ecef)}" +
            ".khcp-dau h2{font-size:1.05rem;font-weight:700;margin:0;color:var(--primary-color,#5b3fa8)}.khcp-dau small{color:var(--text-muted, #6c757d)}" +
            ".khcp-dong{min-width:41px;height:41px;border:1px solid var(--border-color, #dee2e6);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);color:var(--color-danger-text, #dc3545)}" +
            ".khcp-than{padding:12px 16px 16px;overflow:auto;min-height:443px}" +
            /* nhúng (07/12): không nền tối, cao theo khung chứa, một thanh cuộn */
            ".khcp-nhung{display:flex;flex-direction:column;flex:1 1 auto;min-height:0;height:100%}.khcp-nhung>.khcp-dau{padding:4px 0 8px;border-bottom:0}.khcp-nhung>.khcp-dau .khcp-dau-chu{flex:1 1 auto;min-width:0}" +
            ".khcp-nhung>.khcp-dau h2{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.khcp-nhung>.khcp-than{flex:1 1 auto;min-height:0;padding:0}" +
            ".khcp-lui{flex:0 0 auto;min-width:41px;height:41px;border:1px solid var(--border-color, #dee2e6);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);color:var(--primary-color,#5b3fa8)}" +
            ".khcp-the{display:grid;grid-template-columns:repeat(auto-fit,minmax(140px,1fr));gap:10px;margin-bottom:12px}" +
            ".khcp-o{border:1px solid var(--border-color, #e9ecef);border-radius:var(--sb-bo-khung,10px);padding:10px 12px;display:grid;grid-template-columns:auto 1fr;column-gap:8px;align-items:center}" +
            ".khcp-o i{grid-row:span 2;color:var(--primary-color,#5b3fa8);font-size:1.1rem}.khcp-o span{font-size:12px;color:var(--text-muted, #6c757d)}.khcp-o b{font-size:1.05rem}" +
            ".khcp-o.warn i,.khcp-o.warn b{color:var(--color-warning-text, #d97706)}.khcp-o.bad i,.khcp-o.bad b{color:var(--color-danger-text, #dc3545)}.khcp-o.ok i{color:var(--color-success-text, #16a34a)}" +
            ".khcp-loc{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin-bottom:10px}.khcp-loc .btn{min-height:41px}" +
            ".khcp-chip{display:flex;flex-wrap:wrap;gap:8px;flex:1 1 auto}.khcp-c{min-height:41px;border:1px solid var(--border-color, #dee2e6);background:var(--bg-card, #fff);border-radius:999px;padding:0 12px;font-size:13px;white-space:nowrap}" +
            ".khcp-c i{margin-right:6px}.khcp-c.on{border-color:var(--primary-color,#5b3fa8);background:var(--primary-color-soft,#efeafb);color:var(--primary-color,#5b3fa8)}" +
            ".khcp-c.bad i{color:var(--color-danger-text, #dc3545)}.khcp-c.warn i{color:var(--color-warning-text, #d97706)}.khcp-c.ok i{color:var(--color-success-text, #16a34a)}.khcp-c.mute i{color:var(--text-muted, #6c757d)}.khcp-c.khcp-0{opacity:.55}" +
            ".khcp-tim{display:flex;align-items:center;gap:6px;border:1px solid var(--border-color, #dee2e6);border-radius:var(--sb-bo-o,8px);padding:0 10px;min-height:41px;margin:0;flex:0 1 300px}.khcp-tim input{border:0;outline:0;width:100%}" +
            ".khcp-cuon{overflow:auto;max-height:calc(100vh - 300px);min-height:200px}" +
            ".khcp-bang{width:100%;border-collapse:collapse;font-size:13px}.khcp-bang th{position:sticky;top:0;background:var(--bg-body, #f8f9fa);z-index:1;padding:8px;border-bottom:1px solid var(--border-color, #dee2e6);white-space:nowrap;cursor:pointer}" +
            ".khcp-bang td{padding:8px;border-bottom:1px solid var(--border-color, #f1f3f5);vertical-align:top}.khcp-bang .so{text-align:right;white-space:nowrap}.khcp-bang tfoot td{font-weight:700;background:var(--bg-body, #f8f9fa);position:sticky;bottom:0}" +
            ".khcp-bang tbody tr[data-id]{cursor:pointer}.khcp-bang tbody tr[data-id]:hover{background:var(--primary-color-soft,#f5f2fd)}.khcp-bang small{display:block;color:var(--text-muted, #6c757d)}" +
            ".khcp-ten{max-width:380px}.am{color:var(--color-danger-text, #dc3545)}.khcp-mo{color:var(--text-muted, #6c757d)}" +
            ".khcp-tt{display:inline-flex;align-items:center;gap:6px;font-size:12px;white-space:nowrap}.khcp-tt.bad{color:var(--color-danger-text, #dc3545)}.khcp-tt.warn{color:var(--color-warning-text, #d97706)}.khcp-tt.ok{color:var(--color-success-text, #16a34a)}.khcp-tt.mute{color:var(--text-muted, #6c757d)}" +
            ".khcp-lap{display:inline-flex;align-items:center;gap:4px;margin-top:4px;font-size:12px}" +
            ".khcp-thanh{height:8px;border-radius:4px;background:var(--border-color,#e9ecef);min-width:80px;overflow:hidden}.khcp-thanh i{display:block;height:100%;background:var(--primary-color,#5b3fa8)}" +
            ".khcp-thanh.bad i{background:var(--danger-color, #dc3545)}.khcp-thanh.warn i{background:var(--warning-color, #d97706)}.khcp-thanh.ok i{background:var(--success-color, #16a34a)}" +
            ".khcp-trong{padding:40px 10px;text-align:center;color:var(--text-muted, #6c757d)}.khcp-ghi{font-size:12px;color:var(--text-muted, #6c757d);margin:10px 0 0}.khcp-ghi i{margin-right:6px}" +
            ".khcp-tab{display:flex;gap:8px;margin-bottom:12px;flex-wrap:wrap}.khcp-tab button{min-height:41px;border:1px solid var(--border-color, #dee2e6);background:var(--bg-card, #fff);border-radius:var(--sb-bo-o,8px);padding:0 14px}" +
            ".khcp-tab button i{margin-right:6px;color:var(--primary-color,#5b3fa8)}.khcp-tab button.on{border-color:var(--primary-color,#5b3fa8);background:var(--primary-color-soft,#efeafb);color:var(--primary-color,#5b3fa8)}@media (max-width:767.98px){.khcp-tab{display:grid;grid-template-columns:1fr 1fr;flex-wrap:nowrap}.khcp-tab button{padding:0 8px;white-space:nowrap;min-width:0;overflow:hidden;text-overflow:ellipsis}.khcp-tab .khcp-phu{display:none}}" +
            ".khcp-than h3{font-size:.95rem;font-weight:700;margin:14px 0 8px}.khcp-ic{margin-right:6px;color:var(--primary-color,#5b3fa8)}.khcp-ic.bad{color:var(--color-danger-text, #dc3545)}" +
            ".khcp-cot{display:flex;gap:6px;align-items:flex-end;height:140px;overflow-x:auto;padding-bottom:2px}.khcp-cot>div{display:flex;flex-direction:column;align-items:center;min-width:34px}" +
            ".khcp-cot-c{height:118px;width:22px;display:flex;flex-direction:column-reverse;background:var(--bg-body, #f8f9fa);border-radius:4px;overflow:hidden}" +
            ".khcp-cot-c i{display:block;width:100%}.khcp-cot-c .a,.khcp-chuthich .a:before{background:var(--primary-color,#5b3fa8)}.khcp-cot-c .d,.khcp-chuthich .d:before{background:var(--warning-color, #f59e0b)}.khcp-cot-c .l,.khcp-chuthich .l:before{background:var(--text-muted,#94a3b8)}" +
            ".khcp-chuthich{display:flex;gap:14px;font-size:12px;color:var(--text-muted,#6c757d);margin-top:4px}.khcp-chuthich span:before{content:'';display:inline-block;width:10px;height:10px;border-radius:2px;margin-right:4px}" +
            ".khcp-o small{grid-column:2;font-size:12px}.khcp-ss td small select{margin-top:4px}.khcp-ss th small{display:block;font-weight:400}.khcp-ss td:last-child{white-space:nowrap}" +
            ".khcp-bang select{min-height:36px;max-width:260px;border:1px solid var(--border-color, #dee2e6);border-radius:var(--sb-bo-o,8px)}.khcp-bang select.khcp-doi{border-color:var(--primary-color,#5b3fa8);box-shadow:0 0 0 2px rgba(91,63,168,.15)}.khcp-apxong{display:inline-flex;align-items:center;gap:6px;color:var(--color-success-text, #1e7e34);font-size:13px}.khcp-apxong.loi{color:var(--color-danger-text, #c0392b)}.khcp-bo-ap{border:0;background:none;color:var(--primary-color,#5b3fa8);min-width:36px;min-height:36px}.khcp-goiy{border:0;background:none;color:var(--primary-color,#5b3fa8);min-width:36px;min-height:36px}" +
            "@media (max-width:767.98px){.khcp-tab{display:grid;grid-template-columns:1fr 1fr}.khcp-tab button{padding:0 8px;font-size:13px}.khcp-bang td:first-child{min-width:180px}.khcp-loc>.btn{flex:1 1 0;min-width:max-content}.khcp-nen{padding:0}.khcp-hop{width:100%;max-height:100vh;height:100vh;border-radius:0}.khcp-than{padding:10px}.khcp-tim{flex:1 1 100%}.khcp-cuon{max-height:none}}" +
            "</style>").appendTo("head");
    }

    window.SBKhcp = { mo: mo, moDuAn: moDuAn };

    /* liên kết sâu: ...#theo-doi[&duAnId] hoặc ?duAnId=..#theo-doi (thông báo cảnh báo chi phí) */
    $(function () {
        if (!/#theo-doi/.test(location.hash)) return;
        var m = /[?&]duAnId=([0-9a-f-]{36})/i.exec(location.search);
        if (m) moDuAn(m[1]); else mo();
    });
})(jQuery);
