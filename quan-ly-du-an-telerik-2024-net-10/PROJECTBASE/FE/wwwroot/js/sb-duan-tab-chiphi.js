/* =====================================================================================================
   sb-duan-tab-chiphi.js — popup «Thêm / Cập nhật dự án» tab 04 · 05 · 06 (13/12/2026, chủ dự án «bổ sung thêm ba tab như hình»)
     04 Chi phí thực tế       kế hoạch chi phí theo nhóm / dòng + thực tế từng dòng (khoản Ghi nhận chi phí gắn dòng kế hoạch),
                              phần chưa gắn dòng theo nguồn; tổng quan · cơ cấu · tiến độ giải ngân · cảnh báo
     05 Chênh lệch            so sánh thực tế – kế hoạch theo nhóm và hạng mục, đánh giá Tiết kiệm / Đúng kế hoạch / Vượt / Chưa phát sinh
     06 Phân chia lợi nhuận   phần tiết kiệm chi (kế hoạch − thực tế) × tỷ lệ Leader (Cấu hình chung DUAN_CHIA_TIETKIEM, mặc định 20 %)
                              → người chủ trì; trình → duyệt (CEO / quyền Duyệt «Quản lý dự án»), lịch sử
   MỘT NGUỒN SỐ: sp_DUAN_ChiPhiSoSanh (= sp_DUAN_KHCP_TheoDoi TATCA + fn_DUAN_ChiPhiThucTe) — FE không tự tính tiền mới, chỉ cộng nhóm để hiển thị.
   Được gọi từ sb-duan-3tab.js (khoi → napTabCp). API POST /ChiPhiDuAn/LaiLoApi/cps-doc | cps-lichsu | cps-chia.
   SQL DOCUMENTS/DuAn/duan_capnhat_tab_chiphi_13-12.sql.
   ===================================================================================================== */
(function ($, w) {
    "use strict";
    var API = "/ChiPhiDuAn/LaiLoApi/";
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function goi(ten, data) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(data || {}), dataType: "json", global: false })
            .then(function (r) { if (r && r.Success) return r.Result; return $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise(); },
                function () { return $.Deferred().reject("Lỗi kết nối máy chủ.").promise(); });
    }
    function bao(t, loi) { if (loi) { if (w.showErrorNotify) showErrorNotify(t); else alert(t); } else if (w.showSuccessNotify) showSuccessNotify(t); }
    var vi0 = new Intl.NumberFormat("vi-VN", { maximumFractionDigits: 0 }), vi1 = new Intl.NumberFormat("vi-VN", { maximumFractionDigits: 1 }),
        vi2 = new Intl.NumberFormat("vi-VN", { maximumFractionDigits: 2 });
    function t0(v) { return v == null || isNaN(v) ? "" : vi0.format(Math.round(v)); }
    function pt(v) { return v == null || !isFinite(v) ? "—" : vi1.format(v) + "%"; }
    function trd(v) { return v == null || isNaN(v) ? "" : (Math.abs(v) >= 1e9 ? vi2.format(v / 1e9) + " tỷ" : vi1.format(v / 1e6) + " tr"); }
    function sl(v) { return v == null || v === "" ? "" : vi2.format(v); }
    function ddmm(s) { if (!s) return ""; var p = String(s).slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] + "/" + p[0] : s; }
    var MAU = ["var(--chart-1, #4B69BD)", "var(--chart-2, #8A70C1)", "var(--chart-3, #50A0AE)", "var(--chart-4, #354981)",
               "var(--chart-5, #A6583F)", "var(--chart-6, #64748B)", "var(--chart-7, #AFBAD8)", "var(--chart-8, #8E4096)"];
    function napCss() {
        if ($("link[data-sb-cpt]").length) return;
        $("<link rel='stylesheet' data-sb-cpt href='/css/sb-duan-tab-chiphi.css?v=1314a'>").appendTo("head");
    }
    function napXlsx() { return w.XLSX ? $.Deferred().resolve().promise() : $.ajax({ url: "/lib/sheetjs/xlsx.full.min.js", dataType: "script", cache: true }); }
    function taiExcel(ten, sheets) {   // sheets: [{ten, dong:[[...]]}]
        napXlsx().done(function () {
            var wb = XLSX.utils.book_new();
            sheets.forEach(function (s) { XLSX.utils.book_append_sheet(wb, XLSX.utils.aoa_to_sheet(s.dong), s.ten.slice(0, 31)); });
            XLSX.writeFile(wb, ten);
        }).fail(function () { bao("Không nạp được thư viện Excel.", true); });
    }
    /* đánh giá chênh lệch một dòng / nhóm: |TT − KH| ≤ 2 % KH → đúng kế hoạch */
    function danhGia(kh, tt) {
        if (kh <= 0 && tt <= 0) return { c: "mute", t: "—" };
        if (kh <= 0) return { c: "bad", t: "Ngoài kế hoạch" };
        if (tt <= 0) return { c: "mute", t: "Chưa phát sinh" };
        var r = (tt - kh) / kh;
        if (Math.abs(r) <= 0.02) return { c: "ok", t: "Đúng kế hoạch" };
        return r < 0 ? { c: "ok", t: "Tiết kiệm" } : { c: "bad", t: "Vượt kế hoạch" };
    }
    function donut(phan, giua) {   // phan: [{ten, v}] → đồng hồ q3-dongho (conic-gradient màu biểu đồ theme)
        var tong = phan.reduce(function (s, x) { return s + Math.max(0, x.v); }, 0), goc = 0, dai = [];
        phan.forEach(function (x, i) {
            if (x.v <= 0 || tong <= 0) return; var d = 360 * x.v / tong;
            dai.push(MAU[i % MAU.length] + " " + goc.toFixed(2) + "deg " + (goc + d).toFixed(2) + "deg"); goc += d;
        });
        var nen = dai.length ? "conic-gradient(" + dai.join(",") + ")" : "var(--border-color, #e5e7eb)";
        return "<div class='q3-dongho' style='background:" + nen + "'><b>" + E(giua) + "</b></div>" +
            "<ul class='q3-chu'>" + phan.map(function (x, i) {
                return "<li><i style='background:" + MAU[i % MAU.length] + "'></i><span>" + E(x.ten) + "</span><b>" +
                    (tong > 0 ? pt(100 * Math.max(0, x.v) / tong) : "—") + "</b></li>";
            }).join("") + "</ul>";
    }

    function tao(ctx, $p) {
        napCss();
        var d = null, dang = null, tab = 4, loc = { nhom: "", tt: "", q: "" };
        function nap(lai) {
            if (d && !lai) return $.Deferred().resolve(d).promise();
            if (dang) return dang;
            $p.html("<div class='q3-trong cpt-cho'><i class='far fa-spinner fa-spin'></i> Đang tải số liệu chi phí…</div>");
            dang = goi("cps-doc", { DuAnId: ctx.id() }).done(function (r) { d = chuan(r || {}); })
                .fail(function (m) { $p.html("<div class='q3-trong cpt-cho q3-loi'>" + E(m) + "</div>"); })
                .always(function () { dang = null; });
            return dang;
        }
        /* gom nhóm (chỉ cộng số SP trả) */
        function chuan(r) {
            var nhom = [], map = {};
            (r.Dong || []).forEach(function (x) {
                var k = x.NhomId || "_khac";
                if (!map[k]) { map[k] = { id: k, ten: x.Nhom || "Chi phí khác", dong: [], kh: 0, tt: 0 }; nhom.push(map[k]); }
                map[k].dong.push(x); map[k].kh += +x.KeHoach || 0; map[k].tt += +x.ThucTe || 0;
            });
            /* 14/12 (kiểm dữ liệu PROD): kế hoạch tổng = chi phí triển khai (các dòng) + chi phí thưởng dự án (% thưởng của kế hoạch
               — KeHoachChiPhiService: TongChiPhiKeHoach = ChiPhiTrienKhai + ChiPhiThuong). Phần này không có dòng → thêm một nhóm để bảng cộng đúng tổng. */
            var T0 = r.Tong || {}, kht = (+T0.KeHoach || 0) - (+T0.KeHoachDong || 0);
            if (kht >= 1 && (+T0.KeHoachDong || 0) > 0) {
                var ptt = 100 * kht / (+T0.KeHoachDong);
                nhom.push({ id: "_thuong", ten: "Chi phí thưởng dự án (" + vi2.format(ptt) + "% chi phí triển khai)", thuong: true, kh: kht, tt: 0,
                    dong: [{ NoiDung: "Quỹ thưởng dự án theo kế hoạch (chưa ghi nhận chi)", KeHoach: kht, ThucTe: 0, GhiChu: "Phần % thưởng của kế hoạch chi phí — không có dòng chi tiết" }] });
            }
            var cg = r.ChuaGan || [], tcg = cg.reduce(function (s, x) { return s + (+x.SoTien || 0); }, 0);
            if (cg.length) nhom.push({ id: "_chuagan", ten: "Chi phí chưa gắn dòng kế hoạch", chuaGan: true, kh: 0, tt: tcg,
                dong: cg.map(function (x) { return { NoiDung: x.TenNguon, ThucTe: x.SoTien, SoKhoan: x.SoKhoan, KeHoach: 0, Nguon: x.Nguon }; }) });
            r.nhom = nhom; r.Tong = r.Tong || {}; r.Chia = r.Chia || {}; r.DuAn = r.DuAn || {}; r.KeHoachCP = r.KeHoachCP || {};
            return r;
        }
        function dau() {
            var a = d.DuAn, k = d.KeHoachCP, tt = { VUOT: ["bad", "Vượt kế hoạch"], SAP_VUOT: ["warn", "Sắp vượt (≥ 80%)"], TRONG_NS: ["ok", "Trong kế hoạch"],
                CHUA_PS: ["mute", "Chưa phát sinh chi"], PS_KHONG_KH: ["bad", "Phát sinh chi chưa có kế hoạch"], CHUA_KH: ["mute", "Chưa lập kế hoạch"] }[
                    /* 14/12 test PROD hienltt: kế hoạch 0đ mà đã chi (lương phân bổ…) — KHCP vẫn ghi TRONG_NS, nói rõ hơn */
                    (+(d.Tong || {}).KeHoach || 0) === 0 && (+(d.Tong || {}).ThucTe || 0) > 0 ? "PS_KHONG_KH" : a.TinhTrang] || ["mute", ""];
            return "<div class='cpt-dau'><div class='cpt-dau-ten'><b>" + E(a.Ma) + "</b> · " + E(a.Ten) + "</div>" +
                "<div class='cpt-dau-phu'>" + (a.BatDau ? "<span><i class='far fa-calendar'></i> " + ddmm(a.BatDau) + " – " + (ddmm(a.KetThuc) || "…") + "</span>" : "") +
                (a.ChuTri ? "<span><i class='far fa-user-tie'></i> Leader: " + E(a.ChuTri) + "</span>" : "") +
                (k.Id ? "<span><i class='far fa-file-invoice-dollar'></i> Kế hoạch chi phí v" + E(k.PhienBan) + " · " + E(k.TrangThaiText || "") + "</span>" : "<span class='q3-loi'>Chưa lập kế hoạch chi phí</span>") +
                (tt[1] ? "<span class='q3-chip " + tt[0] + "'>" + tt[1] + "</span>" : "") +
                "<button type='button' class='btn btn-light q3-nut cpt-lai' data-cpt='lai' title='Tải lại số liệu'><i class='far fa-sync-alt'></i> Tải lại</button></div></div>";
        }
        function nutChan(ds) {   // hàng nút cuối mỗi tab (In / Excel / Thêm chi phí…)
            return "<div class='cpt-chan'>" + ds.join("") + "</div>";
        }
        var NUT = {
            excel: "<button type='button' class='btn btn-light q3-nut' data-cpt='excel'><i class='far fa-file-excel'></i> Xuất Excel</button>",
            inbc: "<button type='button' class='btn btn-light q3-nut' data-cpt='in'><i class='far fa-print'></i> In báo cáo</button>",
            them: "<button type='button' class='btn btn-light q3-nut q3-chinh' data-cpt='them'><i class='far fa-plus'></i> Thêm chi phí</button>"
        };

        /* ---------------- TAB 4: CHI PHÍ THỰC TẾ ---------------- */
        function ve4() {
            var T = d.Tong, kh = +T.KeHoach || 0, tt = +T.ThucTe || 0, q = loc.q.toLowerCase();
            var opt = "<option value=''>Tất cả nhóm chi phí</option>" + d.nhom.map(function (n) { return "<option value='" + E(n.id) + "'" + (loc.nhom === n.id ? " selected" : "") + ">" + E(n.ten) + "</option>"; }).join("");
            var optTt = [["", "Tất cả trạng thái"], ["co", "Đã phát sinh chi"], ["chua", "Chưa phát sinh"], ["vuot", "Vượt kế hoạch dòng"]]
                .map(function (o) { return "<option value='" + o[0] + "'" + (loc.tt === o[0] ? " selected" : "") + ">" + o[1] + "</option>"; }).join("");
            var stt = 0, than = "";
            d.nhom.forEach(function (n, ni) {
                if (loc.nhom && loc.nhom !== n.id) return;
                var dong = n.dong.filter(function (x) {
                    var a = +x.KeHoach || 0, b = +x.ThucTe || 0;
                    if (loc.tt === "co" && b <= 0) return false;
                    if (loc.tt === "chua" && b > 0) return false;
                    if (loc.tt === "vuot" && !(b > a)) return false;
                    return !q || (String(x.NoiDung || "") + " " + (x.GhiChu || "")).toLowerCase().indexOf(q) >= 0;
                });
                if (!dong.length) return;
                than += "<tr class='cpt-nhom'><td class='q3-stt'>" + (ni + 1) + "</td><td colspan='5'>" + E(n.ten) + "</td><td class='q3-so'>" + t0(n.kh) +
                    "</td><td class='q3-so'>" + t0(n.tt) + "</td><td></td></tr>";
                dong.forEach(function (x) {
                    stt++; var vuot = (+x.ThucTe || 0) > (+x.KeHoach || 0) && !n.chuaGan;
                    than += "<tr><td class='q3-stt'>" + (ni + 1) + "." + stt + "</td><td>" + E(x.NoiDung) + "</td><td>" + E(x.DVT || "") + "</td><td class='q3-so'>" + sl(x.SoLuong) +
                        "</td><td class='q3-so'>" + t0(x.DonGia) + "</td><td class='q3-so'>" + sl(x.ThoiGian) + "</td><td class='q3-so'>" + (n.chuaGan ? "" : t0(x.KeHoach)) +
                        "</td><td class='q3-so" + (vuot ? " q3-loi" : "") + "'>" + t0(x.ThucTe) + (x.SoKhoan ? "<small class='cpt-mo'> · " + x.SoKhoan + " khoản</small>" : "") +
                        "</td><td class='cpt-gc'>" + E(x.GhiChu || "") + "</td></tr>";
                });
                stt = 0;
            });
            if (!than) than = "<tr><td colspan='9' class='q3-trong'>Không có dữ liệu</td></tr>";
            var bang = "<div class='cpt-cuon'><table class='q3-bang cpt-bang'><thead><tr><th class='q3-stt'>STT</th><th>Nội dung chi phí</th><th>ĐVT</th><th class='q3-so'>Số lượng</th>" +
                "<th class='q3-so'>Đơn giá</th><th class='q3-so'>Thời gian</th><th class='q3-so'>Kế hoạch</th><th class='q3-so'>Thực tế</th><th>Ghi chú</th></tr></thead><tbody>" + than +
                "</tbody><tfoot><tr><td></td><td colspan='5'>Tổng chi phí thực tế</td><td class='q3-so'>" + t0(kh) + "</td><td class='q3-so'>" + t0(tt) + "</td><td></td></tr></tfoot></table></div>";
            var conLai = kh - tt, tl = kh > 0 ? 100 * tt / kh : null;
            var ben = "<div class='q3-ben'>" +
                "<div class='q3-ben-kh'><h6><i class='far fa-chart-pie'></i> Tổng quan chi phí</h6><dl class='q3-dl'>" +
                "<dt>Chi phí kế hoạch</dt><dd>" + t0(kh) + "</dd><dt>Chi phí thực tế</dt><dd>" + t0(tt) + "</dd>" +
                "<dt>Chênh lệch</dt><dd class='" + (conLai < 0 ? "q3-loi" : "q3-ok") + "'>" + t0(conLai) + "</dd>" +
                "<dt>Tỷ lệ sử dụng ngân sách</dt><dd>" + pt(tl) + "</dd></dl></div>" +
                "<div class='q3-ben-kh'><h6><i class='far fa-circle-notch'></i> Cơ cấu chi phí thực tế</h6>" +
                donut(d.nhom.map(function (n) { return { ten: n.ten, v: n.tt }; }), tt > 0 ? trd(tt) : "0") + "</div>" +
                "<div class='q3-ben-kh'><h6><i class='far fa-tasks'></i> Tiến độ giải ngân</h6>" +
                "<span class='q3-thanh" + (tl != null && tl <= 100 ? " ok" : "") + "'><i style='width:" + Math.min(100, tl || 0) + "%'></i></span>" +
                "<p class='cpt-mo'>" + pt(tl) + " ngân sách đã sử dụng" + (kh > 0 ? " · còn " + t0(Math.max(0, conLai)) + " đ" : "") + "</p></div>" +
                "<div class='q3-ben-kh'><h6><i class='far fa-exclamation-triangle'></i> Cảnh báo & ghi chú</h6>" + canhBao() + "</div></div>";
            $p.html(dau() + "<div class='q3-cc'><select class='form-control q3-loc' data-cptl='nhom' aria-label='Nhóm chi phí'>" + opt + "</select>" +
                "<select class='form-control q3-loc' data-cptl='tt' aria-label='Trạng thái'>" + optTt + "</select>" +
                "<label class='q3-tim'><i class='far fa-search'></i><input class='form-control q3-o' data-cptl='q' placeholder='Tìm nội dung chi phí…' value='" + E(loc.q) + "'></label>" +
                "<span class='cpt-gian'></span>" + NUT.excel + NUT.them + "</div>" +
                "<div class='q3-than'><div class='q3-chinh-cot'>" + bang +
                "<p class='cpt-mo cpt-nguon'>Thực tế luỹ kế đến hôm nay, cùng số màn Chi phí dự án / Kế hoạch chi phí. Thực tế từng dòng = khoản «Ghi nhận chi phí» gắn dòng kế hoạch; " +
                "phần còn lại (lương phân bổ theo giờ công, tự chi, phiếu chi… chưa gắn dòng) nằm ở nhóm «Chi phí chưa gắn dòng kế hoạch».</p></div>" + ben + "</div>");
        }
        function canhBao() {
            var T = d.Tong, kh = +T.KeHoach || 0, tt = +T.ThucTe || 0, li = [];
            if (!d.KeHoachCP.Id) li.push(["bad", "Dự án chưa có kế hoạch chi phí — lập ở tab «Kế hoạch thực hiện»."]);
            if (kh > 0 && tt > kh) li.push(["bad", "Thực tế vượt kế hoạch " + t0(tt - kh) + " đ (" + pt(100 * (tt - kh) / kh) + ")."]);
            else if (kh > 0 && tt >= 0.8 * kh) li.push(["warn", "Đã dùng ≥ 80% ngân sách."]);
            var vuot = 0; d.nhom.forEach(function (n) { if (!n.chuaGan) n.dong.forEach(function (x) { if ((+x.ThucTe || 0) > (+x.KeHoach || 0)) vuot++; }); });
            if (vuot) li.push(["warn", vuot + " dòng chi vượt kế hoạch dòng (chữ đỏ)."]);
            if (+T.ChuaGan > 0) li.push(["warn", t0(T.ChuaGan) + " đ chi phí chưa gắn dòng kế hoạch — gắn ở màn Ghi nhận chi phí để so sánh từng hạng mục."]);
            if (kh > 0 && (+T.KeHoachDong || 0) - kh >= 1) li.push(["mute", "Cộng các dòng (" + t0(T.KeHoachDong) + ") lớn hơn tổng kế hoạch đã lưu (" + t0(kh) + ") — lưu lại kế hoạch chi phí để cập nhật tổng."]);
            if (+T.MucXem < 2) li.push(["mute", "Không có quyền xem lương: chưa tính lương nhân viên phân bổ theo giờ công."]);
            if (!li.length) li.push(["ok", "Chi phí trong kế hoạch, không có cảnh báo."]);
            return "<ul class='q3-cb'>" + li.map(function (x) {
                return "<li class='" + x[0] + "'><i class='far " + (x[0] === "ok" ? "fa-check-circle" : x[0] === "mute" ? "fa-info-circle" : "fa-exclamation-circle") + "'></i><span>" + E(x[1]) + "</span></li>";
            }).join("") + "</ul>";
        }

        /* ---------------- TAB 5: CHÊNH LỆCH ---------------- */
        function the(ic, ten, so, phu, cls) {
            return "<div><i class='far " + ic + "'></i><span>" + ten + "</span><b class='" + (cls || "") + "'>" + so + "</b>" + (phu ? "<small>" + phu + "</small>" : "") + "</div>";
        }
        function ve5() {
            var T = d.Tong, kh = +T.KeHoach || 0, tt = +T.ThucTe || 0, cl = tt - kh, max = 0;
            var cards = "<div class='q3-the cpt-the'>" + the("fa-clipboard-list", "Chi phí kế hoạch", t0(kh), "đồng") + the("fa-receipt", "Chi phí thực tế", t0(tt), "đồng") +
                the("fa-balance-scale", "Chênh lệch (TT − KH)", t0(cl), cl > 0 ? "vượt kế hoạch" : cl < 0 ? "tiết kiệm" : "", cl > 0 ? "q3-loi" : "q3-ok") +
                the("fa-percent", "Tỷ lệ thực tế / kế hoạch", pt(kh > 0 ? 100 * tt / kh : null), "") +
                the("fa-piggy-bank", "Ngân sách còn lại", t0(kh - tt), kh - tt < 0 ? "đã vượt" : "đồng", kh - tt < 0 ? "q3-loi" : "") + "</div>";
            var than = "";
            d.nhom.forEach(function (n, ni) {
                var dg = n.chuaGan ? { c: "warn", t: "Chưa gắn dòng" } : danhGia(n.kh, n.tt); max = Math.max(max, n.kh, n.tt);
                than += "<tr class='cpt-nhom'><td class='q3-stt'>" + (ni + 1) + "</td><td>" + E(n.ten) + "</td>" + o5(n.kh, kh, n.tt, tt) + "<td><span class='q3-chip " + dg.c + "'>" + dg.t + "</span></td></tr>";
                if (n.chuaGan) return;
                n.dong.forEach(function (x, i) {
                    var a = +x.KeHoach || 0, b = +x.ThucTe || 0, g = danhGia(a, b);
                    than += "<tr><td class='q3-stt'>" + (ni + 1) + "." + (i + 1) + "</td><td class='cpt-hm'>" + E(x.NoiDung) + "</td>" + o5(a, kh, b, tt) + "<td><span class='q3-chip " + g.c + "'>" + g.t + "</span></td></tr>";
                });
            });
            if (!than) than = "<tr><td colspan='9' class='q3-trong'>Không có dữ liệu</td></tr>";
            var bang = "<div class='cpt-cuon'><table class='q3-bang cpt-bang'><thead><tr><th rowspan='2' class='q3-stt'>STT</th><th rowspan='2'>Nhóm / hạng mục</th>" +
                "<th colspan='2' class='cpt-c'>Kế hoạch</th><th colspan='2' class='cpt-c'>Thực tế</th><th colspan='2' class='cpt-c'>Chênh lệch (TT − KH)</th><th rowspan='2'>Đánh giá</th></tr>" +
                "<tr><th class='q3-so'>Thành tiền</th><th class='q3-so'>Tỷ lệ</th><th class='q3-so'>Thành tiền</th><th class='q3-so'>Tỷ lệ</th><th class='q3-so'>Giá trị</th><th class='q3-so'>%</th></tr></thead>" +
                "<tbody>" + than + "</tbody><tfoot><tr><td></td><td>Tổng cộng</td>" + o5(kh, kh, tt, tt) + "<td><span class='q3-chip " + danhGia(kh, tt).c + "'>" + danhGia(kh, tt).t + "</span></td></tr></tfoot></table></div>";
            var cot = "<div class='cpt-cot'>" + d.nhom.map(function (n) {
                var h1 = max > 0 ? 100 * n.kh / max : 0, h2 = max > 0 ? 100 * n.tt / max : 0;
                return "<div class='cpt-cot-n' title='" + E(n.ten + " — KH " + t0(n.kh) + " · TT " + t0(n.tt)) + "'><div class='cpt-cot-bar'><i class='kh' style='height:" + h1 + "%'></i><i class='tt' style='height:" + h2 + "%'></i></div><span>" + E(n.ten) + "</span></div>";
            }).join("") + "</div><ul class='q3-chu cpt-chu-ngang'><li><i style='background:var(--chart-7,#AFBAD8)'></i><span>Kế hoạch</span></li><li><i style='background:var(--primary-color)'></i><span>Thực tế</span></li></ul>";
            var ben = "<div class='q3-ben'><div class='q3-ben-kh'><h6><i class='far fa-chart-bar'></i> Kế hoạch – thực tế theo nhóm</h6>" + cot + "</div>" +
                "<div class='q3-ben-kh'><h6><i class='far fa-circle-notch'></i> Cơ cấu chi phí thực tế</h6>" + donut(d.nhom.map(function (n) { return { ten: n.ten, v: n.tt }; }), pt(kh > 0 ? 100 * tt / kh : null)) + "</div>" +
                "<div class='q3-ben-kh'><h6><i class='far fa-comment-alt-lines'></i> Nhận xét</h6>" + nhanXet() + "</div></div>";
            $p.html(dau() + cards + "<div class='q3-than'><div class='q3-chinh-cot'>" + bang + "</div>" + ben + "</div>" + nutChan([NUT.inbc, NUT.excel]));
        }
        function o5(a, ta, b, tb) {
            var c = b - a;
            return "<td class='q3-so'>" + t0(a) + "</td><td class='q3-so cpt-mo'>" + (ta > 0 ? pt(100 * a / ta) : "—") + "</td><td class='q3-so'>" + t0(b) + "</td><td class='q3-so cpt-mo'>" +
                (tb > 0 ? pt(100 * b / tb) : "—") + "</td><td class='q3-so " + (c > 0 ? "q3-loi" : c < 0 ? "q3-ok" : "") + "'>" + t0(c) + "</td><td class='q3-so cpt-mo'>" + (a > 0 ? pt(100 * c / a) : "—") + "</td>";
        }
        function nhanXet() {
            var T = d.Tong, kh = +T.KeHoach || 0, tt = +T.ThucTe || 0, li = [];
            if (kh <= 0) return "<ul class='q3-cb'><li class='mute'><i class='far fa-info-circle'></i><span>Chưa có kế hoạch chi phí để so sánh.</span></li></ul>";
            li.push([tt > kh ? "bad" : "ok", "Tổng thực tế " + (tt > kh ? "vượt" : "thấp hơn") + " kế hoạch " + t0(Math.abs(tt - kh)) + " đ (" + pt(100 * Math.abs(tt - kh) / kh) + ")."]);
            var ds = d.nhom.filter(function (n) { return !n.chuaGan && n.kh > 0; });
            var vuot = ds.filter(function (n) { return n.tt > n.kh * 1.02; }).sort(function (a, b) { return (b.tt - b.kh) - (a.tt - a.kh); });
            var tk = ds.filter(function (n) { return n.tt > 0 && n.tt < n.kh * 0.98; }).sort(function (a, b) { return (b.kh - b.tt) - (a.kh - a.tt); });
            var chua = ds.filter(function (n) { return n.tt <= 0; });
            if (vuot.length) li.push(["bad", "Nhóm vượt nhiều nhất: " + vuot[0].ten + " (+" + t0(vuot[0].tt - vuot[0].kh) + " đ)."]);
            if (tk.length) li.push(["ok", "Nhóm tiết kiệm nhiều nhất: " + tk[0].ten + " (−" + t0(tk[0].kh - tk[0].tt) + " đ)."]);
            if (chua.length) li.push(["mute", chua.length + " nhóm chưa phát sinh chi: " + chua.map(function (n) { return n.ten; }).join(", ") + "."]);
            if (+T.TamUngChuaQT > 0) li.push(["warn", "Còn " + t0(T.TamUngChuaQT) + " đ tạm ứng chưa quyết toán, chưa tính vào chi phí thực tế."]);
            if (+T.ChuaGan > 0) li.push(["warn", "Có " + t0(T.ChuaGan) + " đ chưa gắn dòng kế hoạch — so sánh theo hạng mục chưa đầy đủ."]);
            return "<ul class='q3-cb'>" + li.map(function (x) { return "<li class='" + x[0] + "'><i class='far " + (x[0] === "ok" ? "fa-check-circle" : x[0] === "mute" ? "fa-info-circle" : "fa-exclamation-circle") + "'></i><span>" + E(x[1]) + "</span></li>"; }).join("") + "</ul>";
        }

        function khTk() { var T = d.Tong; return T.KeHoachTK != null ? (+T.KeHoachTK || 0) : (+T.KeHoach || 0); }
        /* ---------------- TAB 6: PHÂN CHIA LỢI NHUẬN ---------------- */
        function ve6() {
            /* 14/12 chủ dự án «Chỉ triển khai»: (1) = chi phí triển khai theo kế hoạch (SP Tong.KeHoachTK), không gồm quỹ thưởng dự án */
            var T = d.Tong, C = d.Chia, G = C.BanGhi || null, kh = khTk(), tt = +T.ThucTe || 0, cl = tt - kh, khTh = +T.KeHoachThuong || 0,
                tyLe = +C.TyLe || 0, thuong = +C.Thuong || 0, ct = +C.CongTy || 0, chua = C.LyDoChua || "", coThuong = !chua && kh > 0 && tt < kh;   // 16/12: chưa duyệt kế hoạch / còn tạm ứng treo → SP trả lý do, chưa tính thưởng
            var cards = "<div class='q3-the cpt-the'>" + the("fa-clipboard-list", "Chi phí triển khai (KH)", t0(kh), "(1)" + (khTh ? " · không gồm quỹ thưởng " + t0(khTh) : "")) + the("fa-receipt", "Chi phí thực tế", t0(tt), "(2)") +
                the("fa-balance-scale", "Chênh lệch chi (TT − KH)", t0(cl), "(3) = (2) − (1)", cl > 0 ? "q3-loi" : "q3-ok") +
                the("fa-piggy-bank", "Tỷ lệ tiết kiệm chi", pt(kh > 0 ? 100 * (kh - tt) / kh : null), "") +
                the("fa-award", "Thưởng Leader (" + vi2.format(tyLe) + "%)", t0(thuong), "đồng", coThuong ? "q3-ok" : "") + "</div>";
            var tinh = "<div class='cpt-cuonx'><table class='q3-bang cpt-bang cpt-tinh'><thead><tr><th class='q3-stt'>STT</th><th>Khoản mục</th><th>Cách tính</th><th class='q3-so'>Giá trị (đ)</th></tr></thead><tbody>" +
                "<tr><td class='q3-stt'>1</td><td>Chi phí triển khai theo kế hoạch</td><td class='cpt-mo'>Kế hoạch chi phí dự án" + (khTh ? " − quỹ thưởng dự án " + t0(khTh) : "") + "</td><td class='q3-so'>" + t0(kh) + "</td></tr>" +
                "<tr><td class='q3-stt'>2</td><td>Chi phí thực tế</td><td class='cpt-mo'>Luỹ kế đến hôm nay</td><td class='q3-so'>" + t0(tt) + "</td></tr>" +
                "<tr><td class='q3-stt'>3</td><td>Chênh lệch chi</td><td class='cpt-mo'>(3) = (2) − (1)</td><td class='q3-so " + (cl > 0 ? "q3-loi" : "q3-ok") + "'>" + t0(cl) + "</td></tr>" +
                "<tr class='cpt-nhom'><td class='q3-stt'>4</td><td>Thưởng Leader</td><td class='cpt-mo'>" + vi2.format(tyLe) + "% × |(3)| khi (2) &lt; (1)</td><td class='q3-so'>" + t0(thuong) + "</td></tr>" +
                "<tr><td class='q3-stt'>5</td><td>Phần công ty giữ lại</td><td class='cpt-mo'>" + vi2.format(100 - tyLe) + "% × |(3)|</td><td class='q3-so'>" + t0(ct) + "</td></tr></tbody></table></div>" +
                (coThuong ? "" : chua ? "<p class='q3-canh'><i class='far fa-exclamation-triangle'></i> " + E(chua) + "</p>" : "<p class='q3-canh'><i class='far fa-info-circle'></i> Chi phí thực tế " + (kh > 0 ? "≥ kế hoạch" : "chưa có kế hoạch để so") + " → không có thưởng Leader.</p>");
            var ct6 = "<div class='cpt-cuonx'><table class='q3-bang cpt-bang'><thead><tr><th class='q3-stt'>STT</th><th>Nhóm chi phí</th><th class='q3-so'>Kế hoạch</th><th class='q3-so'>Thực tế</th><th class='q3-so'>Chênh lệch (TT − KH)</th><th>Ghi chú</th></tr></thead><tbody>" +
                (d.nhom.filter(function (n) { return !n.thuong; }).map(function (n, i) { var c = n.tt - n.kh, g = n.chuaGan ? { c: "warn", t: "Chưa gắn dòng" } : danhGia(n.kh, n.tt);
                    return "<tr><td class='q3-stt'>" + (i + 1) + "</td><td>" + E(n.ten) + "</td><td class='q3-so'>" + t0(n.kh) + "</td><td class='q3-so'>" + t0(n.tt) + "</td><td class='q3-so " + (c > 0 ? "q3-loi" : c < 0 ? "q3-ok" : "") + "'>" + t0(c) +
                        "</td><td><span class='q3-chip " + g.c + "'>" + g.t + "</span></td></tr>"; }).join("") || "<tr><td colspan='6' class='q3-trong'>Không có dữ liệu</td></tr>") +
                "</tbody><tfoot><tr><td></td><td>Tổng cộng</td><td class='q3-so'>" + t0(kh) + "</td><td class='q3-so'>" + t0(tt) + "</td><td class='q3-so'>" + t0(cl) + "</td><td></td></tr></tfoot></table></div>";
            var tt6 = G ? G.TrangThai : 0, chip = { 0: ["mute", "Chưa trình"], 1: ["warn", "Chờ phê duyệt"], 2: ["ok", "Đã duyệt"], 3: ["bad", "Trả lại"] }[tt6];
            var lech = G && tt6 !== 2 ? false : (G && (Math.round(+G.Thuong) !== Math.round(thuong)));
            var nut = [];
            if (tt6 !== 1 && tt6 !== 2 && coThuong) nut.push("<button type='button' class='btn btn-primary q3-nut' data-cptc='TRINH'><i class='far fa-paper-plane'></i> " + (tt6 === 3 ? "Trình lại" : "Trình duyệt") + "</button>");
            if (C.QuyenDuyet && tt6 === 1) nut.push((chua || (G && G.TuTrinh) ? "" : "<button type='button' class='btn btn-primary q3-nut' data-cptc='DUYET'><i class='far fa-check'></i> Duyệt</button>") + "<button type='button' class='btn btn-light q3-nut' data-cptc='TRALAI'><i class='far fa-undo'></i> Trả lại</button>");
            if (C.QuyenDuyet && tt6 === 2) nut.push("<button type='button' class='btn btn-light q3-nut' data-cptc='MOLAI'><i class='far fa-lock-open'></i> Mở lại</button>");
            nut.push("<button type='button' class='btn btn-light q3-nut' data-cpt='ls'><i class='far fa-history'></i> Lịch sử</button>");
            var leader = "<div class='q3-ben-kh'><h6><i class='far fa-user-tie'></i> Thông tin thưởng Leader</h6><dl class='q3-dl'>" +
                "<dt>Người nhận</dt><dd>" + E((G && G.NguoiNhan) || d.DuAn.ChuTri || "—") + ((G && G.NguoiNhanTk) || d.DuAn.ChuTriTk ? "<small class='cpt-mo'> · " + E((G && G.NguoiNhanTk) || d.DuAn.ChuTriTk) + "</small>" : "") + "</dd>" +
                "<dt>Vai trò</dt><dd>Người chủ trì dự án</dd>" +
                "<dt>Tỷ lệ thưởng</dt><dd>" + vi2.format(G ? +G.TyLe : tyLe) + "%</dd>" +
                "<dt>Số tiền thưởng</dt><dd><b>" + t0(G ? +G.Thuong : thuong) + "</b> đ</dd>" +
                "<dt>Trạng thái</dt><dd><span class='q3-chip " + chip[0] + "'>" + chip[1] + "</span></dd>" +
                (G && G.NguoiTrinh ? "<dt>Trình</dt><dd>" + E(G.NguoiTrinh) + " · " + E(G.NgayTrinh || "") + "</dd>" : "") +
                (G && G.NguoiDuyet ? "<dt>" + (tt6 === 2 ? "Duyệt" : "Xử lý") + "</dt><dd>" + E(G.NguoiDuyet) + " · " + E(G.NgayDuyet || "") + "</dd>" : "") +
                (G && G.LyDo ? "<dt>Lý do</dt><dd>" + E(G.LyDo) + "</dd>" : "") + "</dl>" +
                (lech ? "<p class='q3-canh'><i class='far fa-exclamation-triangle'></i> Số đã duyệt chốt lúc trình (" + t0(G.Thuong) + " đ) khác số hiện tại (" + t0(thuong) + " đ) do chi phí thực tế thay đổi.</p>" : "") +
                "<div class='cpt-hoi' hidden><textarea class='form-control' rows='2' data-cpt='lydo' placeholder='Lý do / ghi chú…'></textarea><div class='cpt-hoi-nut'>" +
                "<button type='button' class='btn btn-primary q3-nut' data-cpt='hoi-ok'>Xác nhận</button><button type='button' class='btn btn-light q3-nut' data-cpt='hoi-huy'>Huỷ</button></div></div>" +
                "<div class='cpt-nut-leader'>" + nut.join("") + "</div></div>";
            var ben = "<div class='q3-ben'><div class='q3-ben-kh'><h6><i class='far fa-circle-notch'></i> Tỷ lệ phân chia phần tiết kiệm</h6>" +
                donut([{ ten: "Thưởng Leader " + vi2.format(tyLe) + "%", v: coThuong ? tyLe : 0 }, { ten: "Công ty giữ lại " + vi2.format(100 - tyLe) + "%", v: coThuong ? 100 - tyLe : 0 }],
                    coThuong ? trd(kh - tt) : "0") + "</div>" + leader + "<div class='cpt-ls' hidden></div></div>";
            $p.html(dau() + cards + "<div class='q3-than'><div class='q3-chinh-cot'><h6 class='cpt-h'>Tính toán thưởng và phân chia</h6>" + tinh +
                "<h6 class='cpt-h'>Chi tiết theo nhóm chi phí</h6>" + ct6 +
                "<p class='cpt-mo cpt-nguon'>Thưởng tính trên phần tiết kiệm chi so với chi phí triển khai theo kế hoạch (không gồm quỹ thưởng dự án): " + vi2.format(tyLe) + "% cho Leader (người chủ trì), phần còn lại công ty giữ lại. " +
                "Tỷ lệ đặt ở Cấu hình chung; số được chốt khi trình, người có quyền Duyệt «Quản lý dự án» (hoặc CEO) duyệt. Nếu chi phí thực tế ≥ kế hoạch, không có thưởng Leader.</p></div>" + ben + "</div>" +
                nutChan([NUT.inbc, NUT.excel]));
        }
        var hoiLenh = null;
        function chia(lenh, lyDo) {
            var $b = $p.find("[data-cptc], [data-cpt='hoi-ok']").prop("disabled", true);
            goi("cps-chia", { DuAnId: ctx.id(), Lenh: lenh, LyDo: lyDo || null })
                .done(function (r) { d = chuan(r || {}); ve(); bao({ TRINH: "Đã trình bảng chia lợi nhuận.", DUYET: "Đã duyệt.", TRALAI: "Đã trả lại.", MOLAI: "Đã mở lại." }[lenh]); })
                .fail(function (m) { bao(m, true); $b.prop("disabled", false); });
        }

        /* ---------------- Excel / In ---------------- */
        function excel() {
            var T = d.Tong, kh = +T.KeHoach || 0, tt = +T.ThucTe || 0, ma = d.DuAn.Ma || "du-an", s1 = [["STT", "Nhóm / nội dung", "ĐVT", "Số lượng", "Đơn giá", "Thời gian", "Kế hoạch", "Thực tế", "Chênh lệch (TT − KH)", "Đánh giá", "Ghi chú"]];
            d.nhom.forEach(function (n, ni) {
                s1.push([String(ni + 1), n.ten, "", "", "", "", n.kh, n.tt, n.tt - n.kh, danhGia(n.kh, n.tt).t, ""]);
                n.dong.forEach(function (x, i) { var a = +x.KeHoach || 0, b = +x.ThucTe || 0;
                    s1.push([(ni + 1) + "." + (i + 1), x.NoiDung || "", x.DVT || "", x.SoLuong == null ? "" : x.SoLuong, x.DonGia == null ? "" : x.DonGia, x.ThoiGian == null ? "" : x.ThoiGian,
                        n.chuaGan ? "" : a, b, n.chuaGan ? "" : b - a, n.chuaGan ? "" : danhGia(a, b).t, x.GhiChu || ""]); });
            });
            s1.push(["", "Tổng cộng", "", "", "", "", kh, tt, tt - kh, danhGia(kh, tt).t, ""]);
            var C = d.Chia, s2 = [["STT", "Khoản mục", "Cách tính", "Giá trị (đ)"], ["1", "Chi phí triển khai theo kế hoạch", "Kế hoạch − quỹ thưởng dự án", khTk()], ["2", "Chi phí thực tế", "", tt], ["3", "Chênh lệch chi", "(2) − (1)", tt - khTk()],
                ["4", "Thưởng Leader", (+C.TyLe || 0) + "% × |(3)| khi (2) < (1)", +C.Thuong || 0], ["5", "Phần công ty giữ lại", (100 - (+C.TyLe || 0)) + "% × |(3)|", +C.CongTy || 0],
                [], ["", "Người nhận", (C.BanGhi && C.BanGhi.NguoiNhan) || d.DuAn.ChuTri || "", ""], ["", "Trạng thái", (C.BanGhi && C.BanGhi.TrangThaiText) || "Chưa trình", ""]];
            taiExcel("ChiPhi_" + ma + ".xlsx", [{ ten: "So sanh chi phi", dong: [[d.DuAn.Ma + " · " + d.DuAn.Ten], []].concat(s1) }, { ten: "Chia loi nhuan", dong: s2 }]);
        }
        function inBc() {
            var $c = $p.clone(); $c.find(".cpt-chan, .q3-cc, .cpt-lai, .cpt-nut-leader, .cpt-hoi, .cpt-ls").remove();
            var css = $("link[rel='stylesheet']").map(function () { return "<link rel='stylesheet' href='" + this.href + "'>"; }).get().join("");
            var win = w.open("", "_blank"); if (!win) { bao("Trình duyệt chặn cửa sổ in.", true); return; }
            win.document.write("<!doctype html><html lang='vi' data-theme-key='" + E(document.documentElement.getAttribute("data-theme-key") || "") + "'><head><meta charset='utf-8'><title>" +
                E((tab === 6 ? "Bảng chia lợi nhuận dự án · " : "Bảng so sánh chi phí thực tế – kế hoạch · ") + (d.DuAn.Ma || "")) + "</title>" + css +
                "</head><body class='cpt-in'><h4>" + (tab === 6 ? "BẢNG CHIA LỢI NHUẬN DỰ ÁN" : "BẢNG SO SÁNH CHI PHÍ THỰC TẾ – KẾ HOẠCH") + "</h4>" + $c.html() + "</body></html>");
            win.document.close(); setTimeout(function () { try { win.focus(); win.print(); } catch (e) { } }, 600);
        }

        function ve() { if (!d) return; if (tab === 4) ve4(); else if (tab === 5) ve5(); else ve6(); }
        $p.on("change", "[data-cptl='nhom'], [data-cptl='tt']", function () { loc[this.getAttribute("data-cptl")] = this.value; ve4(); })
          .on("input", "[data-cptl='q']", function () {
              var el = this; clearTimeout(el._t);
              el._t = setTimeout(function () { loc.q = el.value; ve4(); var $o = $p.find("[data-cptl='q']"); $o.focus(); var v = $o.val(); $o[0].setSelectionRange(v.length, v.length); }, 250);
          })
          .on("click", "[data-cpt='lai']", function () { nap(true).done(ve); })
          .on("click", "[data-cpt='excel']", excel)
          .on("click", "[data-cpt='in']", inBc)
          .on("click", "[data-cpt='them']", function () { w.open("/GhiNhanChiPhiThucTeDuAn/Index?duAnId=" + encodeURIComponent(ctx.id()), "_blank"); })
          .on("click", "[data-cptc]", function () {
              var l = this.getAttribute("data-cptc");
              if (l === "TRINH" || l === "DUYET") { chia(l); return; }
              hoiLenh = l; var $h = $p.find(".cpt-hoi").prop("hidden", false);
              $h.find("textarea").attr("placeholder", l === "TRALAI" ? "Lý do trả lại (bắt buộc)…" : "Lý do mở lại…").val("").focus();
          })
          .on("click", "[data-cpt='hoi-huy']", function () { hoiLenh = null; $p.find(".cpt-hoi").prop("hidden", true); })
          .on("click", "[data-cpt='hoi-ok']", function () {
              var ly = $.trim($p.find("[data-cpt='lydo']").val());
              if (hoiLenh === "TRALAI" && !ly) { bao("Nhập lý do trả lại.", true); return; }
              if (hoiLenh) chia(hoiLenh, ly);
          })
          .on("keydown", "[data-cpt='lydo']", function (e) { if (e.key === "Escape") { e.stopPropagation(); $p.find("[data-cpt='hoi-huy']").trigger("click"); } })
          .on("click", "[data-cpt='ls']", function () {
              var $l = $p.find(".cpt-ls");
              if (!$l.prop("hidden")) { $l.prop("hidden", true); return; }
              $l.prop("hidden", false).html("<div class='q3-ben-kh'><i class='far fa-spinner fa-spin'></i> Đang tải…</div>");
              goi("cps-lichsu", { DuAnId: ctx.id() }).done(function (r) {
                  var TEN = { TRINH: "Trình", DUYET: "Duyệt", TRALAI: "Trả lại", MOLAI: "Mở lại" };
                  $l.html("<div class='q3-ben-kh'><h6><i class='far fa-history'></i> Lịch sử <button type='button' class='btn btn-light cpt-x' data-cpt='ls' aria-label='Đóng'>✕</button></h6>" +
                      ((r && r.length) ? "<ul class='q3-cb cpt-lsds'>" + r.map(function (x) {
                          return "<li class='mute'><i class='far fa-circle'></i><span><b>" + E(TEN[x.HanhDong] || x.HanhDong) + "</b> · " + E(x.Nguoi) + " · " + E(x.Ngay) +
                              "<br>Thưởng " + t0(x.Thuong) + " đ (" + vi2.format(+x.TyLe || 0) + "% × " + t0(x.TietKiem) + ")" + (x.LyDo ? "<br><i>" + E(x.LyDo) + "</i>" : "") + "</span></li>";
                      }).join("") + "</ul>" : "<p class='cpt-mo'>Chưa có lần trình / duyệt nào.</p>") + "</div>");
              }).fail(function (m) { $l.html("<div class='q3-ben-kh q3-loi'>" + E(m) + "</div>"); });
          });
        return {
            xem: function (t) { tab = t; nap().done(ve); },
            lai: function () { d = null; }
        };
    }
    w.SBDuAnTabCP = { tao: tao };
})(jQuery, window);
