/* sb-vanhanh.js (05/12/2026) — Tài chính › «Vận hành tháng» (đợt 5 «Tổng hợp công · chi phí nhân công · lời lãi»).
   · Chi phí chung công ty: nhập nhanh theo tháng (thuê VP, điện nước, phần mềm…), chép khoản tháng trước, phân bổ vào dự án
     theo giờ công (mặc định) / chi phí nhân công / doanh thu — cơ sở lấy từ nguồn phân bổ nhân sự chung (cùng số với Lãi lỗ, P&L).
   · Doanh thu: cập nhật nhanh đợt thanh toán hợp đồng (nghiệm thu / thực thu / hoá đơn), thêm đợt; gợi ý dự án có chi phí mà chưa có doanh thu.
   · Mọi thay đổi có lịch sử + phục hồi theo lần. Quyền: ceo / quyền «Dashboard tài chính» (xem: hoặc «Lương»); đổi cách phân bổ: ceo.
   · Đợt 6 — tab «Lời lãi» (mặc định): doanh thu − CP trực tiếp − nhân công − CP chung theo tháng, từng dự án / đơn vị, cảnh báo
     (lỗ, biên thấp, chưa doanh thu, BENCH cao, nhân công tạm tính, chi phí chung chưa nhập / chưa phân bổ, đợt quá hạn);
     «Xu hướng» (tính theo nút); «Báo cáo định kỳ» (ceo chọn người nhận · ngày/giờ · hằng tuần · email; BE VanHanhBaoCaoScheduler gửi).
   API: POST /ChamCongNhanVien/ChamNhanhApi/vh-* (SQL sp_TC_VanHanh, DOCUMENTS/TaiChinh/VanHanh/vanhanh_chiphichung_doanhthu_05-12.sql).
   Màu theo theme-*; icon không nền; popup có nút ✕ + Esc + bấm nền để tắt. */
(function ($) {
    if (window.SBVanHanh) return;
    var API = "/ChamCongNhanVien/ChamNhanhApi/";
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var CACH = { GIO: "Giờ công vào dự án", NHANCONG: "Chi phí nhân công dự án", DOANHTHU: "Doanh thu trong tháng" };
    function tien(v) { return v == null || v === "" ? "" : Math.round(+v).toLocaleString("vi-VN"); }
    function so(s) { var x = String(s == null ? "" : s).replace(/[^\d]/g, ""); return x === "" ? null : +x; }
    function ngay(v) { var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(v || ""); return m ? m[3] + "/" + m[2] + "/" + m[1] : ""; }
    function thangNay() { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2); }
    function bao(m, loi) { if (window.toastr) toastr[loi ? "error" : "success"](m); else alert(m); }
    function api(lenh, d) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) {
                if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ.");
                var x = r.Data; if (typeof x === "string") { try { x = JSON.parse(x); } catch (e) { } } return x;
            }, function (x) { return $.Deferred().reject(x && (x.status === 401 || x.status === 403) ? "Phiên đăng nhập đã hết, vui lòng đăng nhập lại." : "Không kết nối được máy chủ."); });
    }

    function mount(el) {
        var $r = $(el), st = { thang: thangNay(), tab: "ll", ll: null, cpc: null, dt: null, tim: "", sx: null };
        try { var t0 = localStorage.getItem("vhTab"); if (t0 === "ll" || t0 === "cpc" || t0 === "dt") st.tab = t0; } catch (e) { }
        css();
        $r.html("<div class='vh'><div class='vh-thanh'>" +
            "<label class='vh-th'>Tháng <input type='month' value='" + st.thang + "' aria-label='Tháng'></label>" +
            "<div class='vh-tab' role='tablist'><button type='button' role='tab' data-t='ll'><i class='fas fa-chart-line'></i>Lời lãi</button><button type='button' role='tab' data-t='cpc'><i class='fas fa-building'></i>Chi phí chung</button>" +
            "<button type='button' role='tab' data-t='dt'><i class='fas fa-file-invoice-dollar'></i>Doanh thu</button></div>" +
            "<div class='vh-nut'><button type='button' class='btn btn-light' data-ls><i class='fas fa-history'></i>Lịch sử</button>" +
            "<button type='button' class='btn btn-light' data-csv><i class='fas fa-file-export'></i>Xuất CSV</button></div></div>" +
            "<div class='vh-than'></div></div>");
        function chonTab() { $r.find(".vh-tab button").each(function () { var on = this.getAttribute("data-t") === st.tab; $(this).toggleClass("on", on).attr("aria-selected", on); }); }
        function cho() { $r.find(".vh-than").html("<div class='vh-trong'><i class='fas fa-circle-notch fa-spin'></i></div>"); }
        function loi(m) { $r.find(".vh-than").html("<div class='vh-trong'>" + E(m) + "</div>"); }
        function tai() {
            chonTab(); cho();
            if (st.tab === "ll") api("vh-lailo", { Thang: st.thang }).done(function (d) { st.ll = d || {}; veLl(); }).fail(loi);
            else if (st.tab === "cpc") api("vh-cpc-ds", { Thang: st.thang }).done(function (d) { st.cpc = d || {}; veCpc(); }).fail(loi);
            else api("vh-dt-ds", { Thang: st.thang }).done(function (d) { st.dt = d || {}; veDt(); }).fail(loi);
        }
        function o(nhan, gt, phu, lop) { return "<div class='vh-o" + (lop ? " " + lop : "") + "'><small>" + nhan + "</small><b>" + gt + "</b>" + (phu ? "<span>" + phu + "</span>" : "") + "</div>"; }

        /* ---------- LỜI LÃI (đợt 6) ---------- */
        var MUC = { bad: ["vh-do", "fa-times-circle"], warn: ["vh-cam", "fa-exclamation-triangle"], info: ["vh-xam", "fa-info-circle"] };
        var COT_DA = [["DoanhThu", "Doanh thu"], ["CpTrucTiep", "CP trực tiếp"], ["NhanCong", "Nhân công"], ["CpChung", "CP chung"], ["LoiNhuan", "Lợi nhuận"], ["Bien", "Biên"]];
        function ln(v) { v = +v || 0; return "<span class='" + (v < 0 ? "vh-do" : "") + "'>" + (v < 0 ? "−" : "") + tien(Math.abs(v)) + "</span>"; }
        function pt(v) { return v == null ? "" : (+v).toLocaleString("vi-VN") + "%"; }
        function veLl() {
            var d = st.ll, cb = d.CanhBao || [], dv = d.DonVi || [], ky = d.KyThang;
            var h = "<div class='vh-kpi vh-kpi5'>" + o("Doanh thu", tien(d.DoanhThu || 0), "NT " + tien(d.NghiemThu || 0) + " · thu " + tien(d.ThucThu || 0)) +
                o("CP trực tiếp", tien(d.CpTrucTiep || 0), "vật tư, chi phí dự án") +
                o("Nhân công", tien(d.NhanCong || 0), (d.SoTamTinh > 0 ? "tạm tính · " : "") + "dự án " + tien(d.NcDuAn || 0) + " · nội bộ/chờ " + tien((+d.NcNoiBo || 0) + (+d.NcBench || 0)), d.SoTamTinh > 0 ? "vh-canh" : "") +
                o("CP chung", tien(d.CpChung || 0), "đã phân bổ " + tien(d.CpChungDaPB || 0)) +
                "<div class='vh-o vh-o-ln" + ((+d.LoiNhuan || 0) < 0 ? " vh-am" : "") + "'><small>Lợi nhuận vận hành</small><b>" + ln(d.LoiNhuan) + "</b><span>" + (d.BienLN != null ? "biên " + pt(d.BienLN) : "chưa có doanh thu") + "</span></div></div>";
            var ghi = [];
            if (ky === "DANGCHAY") ghi.push("Tháng đang chạy — số đến hôm nay, chưa chốt.");
            if (ky === "TUONGLAI") ghi.push("Tháng tương lai — chỉ có số dự kiến đã nhập.");
            if (d.SoTamTinh > 0) ghi.push("Nhân công là số <b>tạm tính</b> (" + d.SoTamTinh + " người chưa có bảng lương duyệt).");
            if (d.NguonNc === "CHOT") ghi.push("Nhân công lấy từ số phân bổ đã chốt.");
            if (d.ThangCoSo && d.ThangCoSo !== d.Thang) ghi.push("CP chung tạm phân bổ theo cơ sở tháng " + E(d.ThangCoSo.slice(5) + "/" + d.ThangCoSo.slice(0, 4)) + ".");
            if (ghi.length) h += "<div class='vh-goiy'><i class='fas fa-info-circle'></i><span>" + ghi.join(" ") + "</span></div>";
            h += "<div class='vh-khoi'><div class='vh-khoi-dau'><h4>Cảnh báo" + (cb.length ? " (" + cb.length + ")" : "") + "</h4>" +
                "<button type='button' class='btn btn-light' data-xuhuong><i class='fas fa-chart-bar'></i>Xu hướng</button>" +
                "<button type='button' class='btn btn-light' data-baocao><i class='fas fa-bell'></i>Báo cáo định kỳ</button></div>" +
                (cb.length ? "<ul class='vh-cb'>" + cb.map(function (x, i) {
                    var m = MUC[x.Muc] || MUC.info, noi = x.Url && x.Url.indexOf("#van-hanh") < 0 && !x.DuAnId;
                    var ten = x.DuAnId ? "Xem dòng" : /^CPC_/.test(x.Ma) ? "Chi phí chung" : /^(KHONG_DT|DT_QUAHAN)$/.test(x.Ma) ? "Doanh thu" : /^(CONG_|NC_|BENCH)/.test(x.Ma) ? "Bảng công" : noi ? "Mở" : "";
                    return "<li><i class='fas " + m[1] + " " + m[0] + "'></i><span>" + E(x.NoiDung) + "</span>" +
                        (ten ? (noi ? "<a class='btn btn-light' href='" + E(x.Url) + "'>" + ten + "</a>" : "<button type='button' class='btn btn-light' data-cb='" + i + "'>" + ten + "</button>") : "") + "</li>";
                }).join("") + "</ul>" : "<div class='vh-trong'><i class='fas fa-check-circle vh-xanh'></i> Không có cảnh báo.</div>") + "</div>";
            h += "<div class='vh-khoi'><div class='vh-khoi-dau'><h4>Theo dự án</h4>" +
                "<label class='vh-tim'><i class='fas fa-search'></i><input type='search' placeholder='Tìm dự án, đơn vị…' value='" + E(st.tim) + "' aria-label='Tìm'></label></div>" +
                "<div class='vh-bang-bao'><table class='vh-bang vh-bang-ll'><thead><tr><th>Dự án</th><th class='dv'>Đơn vị</th>" + COT_DA.map(function (c) { return "<th class='so vh-sx' data-sx='" + c[0] + "' title='Bấm để sắp xếp'>" + c[1] + "</th>"; }).join("") +
                "</tr></thead><tbody class='vh-ll-ds'></tbody><tfoot class='vh-ll-tong'></tfoot></table></div>" +
                "<p class='vh-ghi'><i class='fas fa-info-circle'></i>Lợi nhuận dự án = doanh thu − CP trực tiếp − nhân công vào dự án − CP chung phân bổ. Lợi nhuận công ty trừ thêm nhân công nội bộ / chờ việc và CP chung chưa phân bổ. Doanh thu như «Điều hành»: nghiệm thu, chưa có thì thực thu.</p></div>";
            if (dv.length) h += "<div class='vh-khoi'><div class='vh-khoi-dau'><h4>Theo đơn vị</h4></div><div class='vh-bang-bao'><table class='vh-bang'><thead><tr><th>Đơn vị</th><th class='so'>Dự án</th><th class='so'>Doanh thu</th><th class='so'>CP trực tiếp</th><th class='so'>Nhân công</th><th class='so'>CP chung</th><th class='so'>Lợi nhuận</th></tr></thead><tbody>" +
                dv.map(function (x) { return "<tr><td>" + E(x.TenDonVi) + "</td><td class='so'>" + x.SoDuAn + "</td><td class='so'>" + tien(x.DoanhThu) + "</td><td class='so'>" + tien(x.CpTrucTiep) + "</td><td class='so'>" + tien(x.NhanCong) + "</td><td class='so'>" + tien(x.CpChung) + "</td><td class='so'>" + ln(x.LoiNhuan) + "</td></tr>"; }).join("") + "</tbody></table></div></div>";
            $r.find(".vh-than").html(h); veDongLl(); soThangTruoc();
        }
        /* so tháng trước — nạp SAU khi đã vẽ (không làm chậm lúc mở); tăng chi phí = xấu, tăng doanh thu / lợi nhuận = tốt */
        function soThangTruoc() {
            var th = st.thang, d0 = new Date(+th.slice(0, 4), +th.slice(5) - 2, 1), tt = d0.getFullYear() + "-" + ("0" + (d0.getMonth() + 1)).slice(-2);
            api("vh-lailo", { Thang: tt }).done(function (p) {
                if (st.thang !== th || st.tab !== "ll" || !p) return;
                var K = [["DoanhThu", 1], ["CpTrucTiep", -1], ["NhanCong", -1], ["CpChung", -1], ["LoiNhuan", 1]];
                $r.find(".vh-kpi5 > .vh-o").each(function (i) {
                    var k = K[i]; if (!k) return;
                    var a = +st.ll[k[0]] || 0, b = +p[k[0]] || 0, c = a - b;
                    var lop = c === 0 ? "" : (c > 0) === (k[1] > 0) ? "vh-xanh" : "vh-do";
                    $(this).find(".vh-ss").remove();
                    $(this).append("<em class='vh-ss " + lop + "' title='T" + (+tt.slice(5)) + "/" + tt.slice(0, 4) + ": " + tien(b) + "'>" + (c === 0 ? "= T" + (+tt.slice(5)) : (c > 0 ? "▲ " : "▼ ") + tien(Math.abs(c)) + " so T" + (+tt.slice(5))) + "</em>");
                });
            });
        }
        function veDongLl() {
            var q = chuan(st.tim), l = (st.ll.DuAn || []).filter(function (x) { return !q || chuan(x.MaDuAn + " " + x.TenDuAn + " " + (x.TenDonVi || "")).indexOf(q) >= 0; });
            if (st.sx) { var k = st.sx.k, c = st.sx.c; l = l.slice().sort(function (a, b) { return ((+a[k] || 0) - (+b[k] || 0)) * c; }); }
            $r.find(".vh-sx").each(function () { var on = st.sx && st.sx.k === this.getAttribute("data-sx"); $(this).attr("aria-sort", on ? (st.sx.c > 0 ? "ascending" : "descending") : null).toggleClass("on", !!on); });
            $r.find(".vh-ll-ds").html(l.length ? l.map(function (x) {
                return "<tr data-da='" + E(x.DuAnId) + "'><td><span class='vh-ma'>" + E(x.MaDuAn) + "</span> " + E(x.TenDuAn) + (x.CoDoanhThu ? "" : " <small class='vh-nhan'>chưa DT</small>") + "</td><td class='dv'><small>" + E(x.TenDonVi) + "</small></td>" +
                    "<td class='so'>" + tien(x.DoanhThu) + "</td><td class='so'>" + tien(x.CpTrucTiep) + "</td><td class='so'>" + tien(x.NhanCong) + "</td><td class='so'>" + tien(x.CpChung) + "</td><td class='so'><b>" + ln(x.LoiNhuan) + "</b></td><td class='so'>" + pt(x.Bien) + "</td></tr>";
            }).join("") : "<tr><td colspan='8' class='vh-trong'>Không có dữ liệu</td></tr>");
            var t = { DoanhThu: 0, CpTrucTiep: 0, NhanCong: 0, CpChung: 0, LoiNhuan: 0 };
            l.forEach(function (x) { for (var k2 in t) t[k2] += +x[k2] || 0; });
            $r.find(".vh-ll-tong").html(l.length ? "<tr><td>Cộng " + l.length + " dự án</td><td class='dv'></td><td class='so'>" + tien(t.DoanhThu) + "</td><td class='so'>" + tien(t.CpTrucTiep) + "</td><td class='so'>" + tien(t.NhanCong) + "</td><td class='so'>" + tien(t.CpChung) + "</td><td class='so'>" + ln(t.LoiNhuan) + "</td><td class='so'>" + (t.DoanhThu > 0 ? pt(Math.round(1000 * t.LoiNhuan / t.DoanhThu) / 10) : "") + "</td></tr>" : "");
        }
        function xuHuong() {
            popup("Xu hướng lời lãi đến " + st.thang.slice(5) + "/" + st.thang.slice(0, 4),
                "<label class='vh-xh-so'>Số tháng <select aria-label='Số tháng'><option value='6'>6 tháng</option><option value='12'>12 tháng</option></select></label><div class='vh-xh-kq'></div>", null, function ($p) {
                function ve(n) {
                $p.find(".vh-xh-kq").html("<div class='vh-trong'><i class='fas fa-circle-notch fa-spin'></i> Đang tính từng tháng…</div>");
                api("vh-xuhuong", { Thang: st.thang, SoThang: n }).done(function (l) {
                    l = l || [];
                    var mx = Math.max.apply(null, l.map(function (x) { return Math.max(+x.DoanhThu || 0, (+x.CpTrucTiep || 0) + (+x.NhanCong || 0) + (+x.CpChung || 0)); }).concat([1]));
                    var W = Math.max(560, 64 * l.length), H = 200, bw = W / Math.max(l.length, 1), cot = Math.min(26, bw / 3);
                    var svg = "<svg class='vh-svg' viewBox='0 0 " + W + " " + (H + 34) + "' role='img' aria-label='Doanh thu và chi phí theo tháng'>" + l.map(function (x, i) {
                        var cp = (+x.CpTrucTiep || 0) + (+x.NhanCong || 0) + (+x.CpChung || 0), h1 = H * (+x.DoanhThu || 0) / mx, h2 = H * cp / mx, x0 = i * bw + bw / 2;
                        return "<rect x='" + (x0 - cot - 2) + "' y='" + (H - h1) + "' width='" + cot + "' height='" + h1 + "' rx='3' class='vh-c-dt'><title>Doanh thu " + tien(x.DoanhThu) + "</title></rect>" +
                            "<rect x='" + (x0 + 2) + "' y='" + (H - h2) + "' width='" + cot + "' height='" + h2 + "' rx='3' class='vh-c-cp'><title>Chi phí " + tien(cp) + "</title></rect>" +
                            "<text x='" + x0 + "' y='" + (H + 14) + "' text-anchor='middle' class='vh-c-th'>T" + (+x.Thang.slice(5)) + "/" + x.Thang.slice(2, 4) + "</text>" +
                            "<text x='" + x0 + "' y='" + (H + 29) + "' text-anchor='middle' class='vh-c-ln" + ((+x.LoiNhuan || 0) < 0 ? " am" : "") + "'>" + ((+x.LoiNhuan || 0) < 0 ? "−" : "") + (Math.abs(+x.LoiNhuan || 0) / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 0 }) + "tr</text>";
                    }).join("") + "<line x1='0' x2='" + W + "' y1='" + H + "' y2='" + H + "' class='vh-c-truc'/></svg>";
                    $p.find(".vh-xh-kq").html("<div class='vh-chu'><span><i class='vh-c-dt'></i>Doanh thu</span><span><i class='vh-c-cp'></i>Tổng chi phí</span><span>dòng dưới: lợi nhuận (triệu đ)</span></div>" + svg +
                        "<div class='vh-bang-bao'><table class='vh-bang'><thead><tr><th>Tháng</th><th class='so'>Doanh thu</th><th class='so'>CP trực tiếp</th><th class='so'>Nhân công</th><th class='so'>CP chung</th><th class='so'>Lợi nhuận</th></tr></thead><tbody>" +
                        l.map(function (x) { return "<tr><td>" + x.Thang.slice(5) + "/" + x.Thang.slice(0, 4) + (x.SoTamTinh > 0 ? " <small class='vh-nhan' title='Nhân công tạm tính'>tạm tính</small>" : "") + "</td><td class='so'>" + tien(x.DoanhThu) + "</td><td class='so'>" + tien(x.CpTrucTiep) + "</td><td class='so'>" + tien(x.NhanCong) + "</td><td class='so'>" + tien(x.CpChung) + "</td><td class='so'><b>" + ln(x.LoiNhuan) + "</b></td></tr>"; }).join("") +
                        "</tbody></table></div>");
                }).fail(function (m) { $p.find(".vh-xh-kq").html("<div class='vh-trong'>" + E(m) + "</div>"); });
                }
                $p.on("change", ".vh-xh-so select", function () { ve(+this.value); });
                ve(6);
            }, true);
        }
        function baoCao() {
            api("vh-baocao-cauhinh", {}).done(function (d) {
                d = d || {}; var c = d.CauHinh || {}, ceo = !!d.LaCeo, tk = d.TaiKhoan || [], lg = d.LanGui || [], chon = {};
                (c.NguoiNhan || []).forEach(function (id) { chon[String(id).toLowerCase()] = 1; });
                var bat = c.Bat !== false, tuan = c.HangTuan !== false, mail = c.Email !== false;
                var lanGui = "<h5 class='vh-pp-h'>Lần gửi gần đây</h5>" + (lg.length ? "<div class='vh-bang-bao'><table class='vh-bang'><thead><tr><th>Lúc</th><th>Loại</th><th class='so'>Người nhận</th><th class='so'>Thư đã gửi</th></tr></thead><tbody>" +
                    lg.map(function (x) { var p = String(x.Khoa || "").split("|"); return "<tr><td><small>" + E(x.NgayGui) + "</small></td><td>" + ({ THANG: "Tháng ", TUAN: "Tuần ", NGAY: "Gửi ngay " }[p[1]] || "") + E(p[2] || "") + "</td><td class='so'>" + x.SoNguoi + "</td><td class='so'>" + x.SoThu + (x.EmailLoi ? " <i class='fas fa-exclamation-triangle vh-cam' title='" + E(x.EmailLoi) + "'></i>" : "") + "</td></tr>"; }).join("") +
                    "</tbody></table></div>" : "<div class='vh-ghi'>Chưa gửi lần nào.</div>");
                if (!ceo) {
                    popup("Báo cáo định kỳ", "<p class='vh-ghi'>" + (bat ? "Đang bật: báo cáo tháng trước gửi ngày " + (c.NgayThang || 5) + " lúc " + (c.Gio != null ? c.Gio : 8) + "h" + (tuan ? ", báo cáo tuần sáng thứ Hai" : "") + (mail ? ", kèm email" : "") + "." : "Đang tắt.") + " Chỉ ceo đổi cấu hình và người nhận.</p>" + lanGui, null);
                    return;
                }
                var $pp;
                popup("Báo cáo định kỳ — lời lãi vận hành",
                    "<label class='vh-chk'><input type='checkbox' data-k='Bat'" + (bat ? " checked" : "") + ">Bật gửi tự động</label>" +
                    "<div class='vh-pp-2'><label>Ngày gửi báo cáo tháng trước <input type='number' name='NgayThang' min='1' max='28' value='" + (c.NgayThang || 5) + "'></label>" +
                    "<label>Giờ gửi (0–23) <input type='number' name='Gio' min='0' max='23' value='" + (c.Gio != null ? c.Gio : 8) + "'></label></div>" +
                    "<label class='vh-chk'><input type='checkbox' data-k='HangTuan'" + (tuan ? " checked" : "") + ">Thêm báo cáo tuần (sáng thứ Hai, tháng đang chạy)</label>" +
                    "<label class='vh-chk'><input type='checkbox' data-k='Email'" + (mail ? " checked" : "") + ">Gửi kèm email (cần cấu hình SMTP hệ thống)</label>" +
                    "<h5 class='vh-pp-h'>Người nhận <small>(ceo luôn nhận) · đã chọn <b class='vh-sochon'>0</b></small></h5>" +
                    "<label class='vh-tim'><i class='fas fa-search'></i><input type='search' class='vh-tim-nn' placeholder='Tìm tài khoản…' aria-label='Tìm người nhận'></label>" +
                    "<div class='vh-nn'>" + tk.filter(function (t) { return t.UserName !== "ceo"; }).map(function (t) {
                        return "<label class='vh-chk' data-q='" + E(chuan(t.HoTen + " " + t.UserName)) + "'><input type='checkbox' data-nn='" + E(t.Id) + "'" + (chon[String(t.Id).toLowerCase()] ? " checked" : "") + ">" +
                            "<span>" + E(t.HoTen || t.UserName) + " <small>" + E(t.UserName) + (t.CoEmail ? "" : " · chưa có email") + "</small></span></label>";
                    }).join("") + "</div>" +
                    "<div class='vh-goiy'><i class='fas fa-paper-plane'></i><span>Gửi ngay báo cáo tháng " + st.thang.slice(5) + "/" + st.thang.slice(0, 4) + " cho người nhận đã lưu (chuông ngay, thư ở lượt gửi kế tiếp).</span><button type='button' class='btn btn-light' data-guingay>Gửi ngay</button></div>" + lanGui,
                    function () {
                        var b = { Bat: $pp.find("[data-k=Bat]").prop("checked"), HangTuan: $pp.find("[data-k=HangTuan]").prop("checked"), Email: $pp.find("[data-k=Email]").prop("checked"),
                            NgayThang: +$pp.find("[name=NgayThang]").val(), Gio: +$pp.find("[name=Gio]").val(), NguoiNhan: $pp.find("[data-nn]:checked").map(function () { return this.getAttribute("data-nn"); }).get() };
                        if (!(b.NgayThang >= 1 && b.NgayThang <= 28)) return "Ngày gửi từ 1 đến 28.";
                        if (!(b.Gio >= 0 && b.Gio <= 23) || isNaN(b.Gio)) return "Giờ gửi từ 0 đến 23.";
                        return api("vh-baocao-cauhinh", { CauHinh: b }).done(function () { bao("Đã lưu cấu hình báo cáo định kỳ."); });
                    }, function ($p) {
                        $pp = $p;
                        function dem() { $p.find(".vh-sochon").text($p.find("[data-nn]:checked").length); }
                        dem();
                        $p.on("change", "[data-nn]", dem)
                          .on("input", ".vh-tim-nn", function () { var q = chuan(this.value); $p.find(".vh-nn .vh-chk").each(function () { this.style.display = !q || this.getAttribute("data-q").indexOf(q) >= 0 ? "" : "none"; }); })
                          .on("click", "[data-guingay]", function () {
                              if (!confirm("Gửi ngay báo cáo tháng " + st.thang.slice(5) + "/" + st.thang.slice(0, 4) + " cho người nhận ĐÃ LƯU?")) return;
                              var $b = $(this).prop("disabled", true);
                              api("vh-baocao-gui", { Thang: st.thang }).done(function (k) { bao("Đã gửi chuông cho " + ((k && k.SoNguoi) || 0) + " người" + (k && k.SoCoEmail ? ", " + k.SoCoEmail + " người có email." : ".")); })
                                  .fail(function (m) { bao(m, true); }).always(function () { $b.prop("disabled", false); });
                          });
                    }, true);
            }).fail(function (m) { bao(m, true); });
        }

        /* ---------- CHI PHÍ CHUNG ---------- */
        function veCpc() {
            var d = st.cpc, dong = d.Dong || [], pb = d.PhanBo || [], sua = !!d.QuyenSua, chenh = (+d.Tong || 0) - (+d.ThangTruoc || 0);
            var h = "<div class='vh-kpi'>" + o("Chi phí chung tháng", tien(d.Tong || 0), dong.length + " khoản") +
                o("Tháng trước", tien(d.ThangTruoc || 0), d.ThangTruoc ? (chenh >= 0 ? "+" : "−") + tien(Math.abs(chenh)) : "") +
                o("Đã phân bổ vào dự án", tien(d.DaPhanBo || 0), pb.length + " dự án") +
                o("Chưa phân bổ", tien(d.ChuaPhanBo || 0), d.ChuaPhanBo > 0 ? "chưa có cơ sở phân bổ" : "", d.ChuaPhanBo > 0 ? "vh-canh" : "") + "</div>";
            if (!dong.length && d.SoDongThangTruoc > 0 && sua)
                h += "<div class='vh-goiy'><i class='fas fa-lightbulb'></i><span>Tháng này chưa nhập chi phí chung. Tháng trước có <b>" + d.SoDongThangTruoc + "</b> khoản (" + tien(d.ThangTruoc) + ").</span><button type='button' class='btn btn-primary' data-chep>Chép khoản tháng trước</button></div>";
            h += "<div class='vh-khoi'><div class='vh-khoi-dau'><h4>Các khoản chi phí chung</h4>" +
                "<label class='vh-tim'><i class='fas fa-search'></i><input type='search' placeholder='Tìm khoản, nội dung…' value='" + E(st.tim) + "' aria-label='Tìm'></label>" +
                (sua ? (dong.length && d.SoDongThangTruoc > 0 ? "<button type='button' class='btn btn-light' data-chep title='Thêm các khoản tháng trước còn thiếu'><i class='fas fa-copy'></i>Chép tháng trước</button>" : "") +
                    "<button type='button' class='btn btn-primary' data-them><i class='fas fa-plus'></i>Thêm khoản</button>" : "") + "</div>" +
                "<div class='vh-bang-bao'><table class='vh-bang'><thead><tr><th>Khoản</th><th>Nội dung</th><th>Đơn vị</th><th class='so'>Số tiền</th><th>Cập nhật</th>" + (sua ? "<th class='tt'>Thao tác</th>" : "") + "</tr></thead><tbody class='vh-cpc-ds'></tbody>" +
                "<tfoot><tr><td colspan='3'>Tổng</td><td class='so vh-cpc-tong'></td><td colspan='" + (sua ? 2 : 1) + "'></td></tr></tfoot></table></div></div>";
            h += "<div class='vh-khoi'><div class='vh-khoi-dau'><h4>Phân bổ vào dự án</h4><span class='vh-cach'>Theo " +
                (d.LaCeo ? "<select data-cach aria-label='Cách phân bổ'>" + Object.keys(CACH).map(function (k) { return "<option value='" + k + "'" + (k === d.CachPhanBo ? " selected" : "") + ">" + CACH[k] + "</option>"; }).join("") + "</select>"
                    : "<b>" + E(CACH[d.CachPhanBo] || d.CachPhanBo) + "</b>") + "</span>" +
                (d.ThangCoSo && d.ThangCoSo !== d.Thang ? "<small class='vh-coso' title='Tháng đang xem chưa có giờ công / chi phí nhân công vào dự án'>tạm theo cơ sở tháng " + E(d.ThangCoSo.slice(5) + "/" + d.ThangCoSo.slice(0, 4)) + "</small>" : "") + "</div>" +
                (pb.length ? "<div class='vh-bang-bao'><table class='vh-bang'><thead><tr><th>Dự án</th><th class='so'>Cơ sở</th><th class='so'>Tỷ lệ</th><th class='so'>Chi phí chung phân bổ</th></tr></thead><tbody>" +
                    pb.map(function (p) {
                        return "<tr><td><span class='vh-ma'>" + E(p.MaDuAn) + "</span> " + E(p.TenDuAn) + "</td><td class='so'>" + (d.CachPhanBo === "GIO" ? (+p.CoSo).toLocaleString("vi-VN") + " giờ" : tien(p.CoSo)) +
                            "</td><td class='so'>" + (+p.TyLe).toLocaleString("vi-VN") + "%</td><td class='so'>" + tien(p.SoTien) + "</td></tr>";
                    }).join("") + "</tbody></table></div>"
                    : "<div class='vh-trong'>" + (dong.length ? "Tháng này chưa có cơ sở phân bổ (" + E(CACH[d.CachPhanBo] || "") + ") — chi phí chung tạm để ở mức công ty." : "Chưa có chi phí chung để phân bổ.") + "</div>") +
                "<p class='vh-ghi'><i class='fas fa-info-circle'></i>Khoản gắn đơn vị chỉ chia cho dự án của đơn vị đó (đơn vị chưa có cơ sở thì chia toàn công ty). Cơ sở giờ công / nhân công lấy từ nguồn phân bổ nhân sự dùng chung với Lãi lỗ dự án. " +
                "<a href='/ChamCongNhanVien?chamnhanh=1&tab=bc'>Xem bảng công · chi phí nhân công tạm tính</a></p></div>";
            $r.find(".vh-than").html(h); veDongCpc();
        }
        function veDongCpc() {
            var d = st.cpc, sua = !!d.QuyenSua, q = chuan(st.tim), l = (d.Dong || []).filter(function (x) { return !q || chuan(x.Khoan + " " + (x.NoiDung || "") + " " + (x.TenDonVi || "") + " " + (x.GhiChu || "")).indexOf(q) >= 0; });
            $r.find(".vh-cpc-ds").html(l.length ? l.map(function (x) {
                return "<tr data-id='" + E(x.Id) + "'><td><b>" + E(x.Khoan) + "</b>" + (x.DaChep ? " <small class='vh-nhan'>chép</small>" : "") + "</td><td>" + E(x.NoiDung || "") + (x.GhiChu ? "<br><small>" + E(x.GhiChu) + "</small>" : "") +
                    "</td><td>" + E(x.TenDonVi || "Toàn công ty") + "</td><td class='so'>" + tien(x.SoTien) + "</td><td><small>" + E(x.NguoiSua || "") + "<br>" + E(String(x.NgaySua || "").slice(0, 16)) + "</small></td>" +
                    (sua ? "<td class='tt'><button type='button' class='vh-ic' data-sua title='Sửa'><i class='fas fa-pen'></i></button><button type='button' class='vh-ic' data-lsd title='Lịch sử dòng này'><i class='fas fa-history'></i></button><button type='button' class='vh-ic vh-xoa' data-xoa title='Xoá'><i class='fas fa-trash-alt'></i></button></td>" : "") + "</tr>";
            }).join("") : "<tr><td colspan='6' class='vh-trong'>Không có dữ liệu</td></tr>");
            $r.find(".vh-cpc-tong").text(tien(l.reduce(function (s, x) { return s + (+x.SoTien || 0); }, 0)));
        }
        function suaCpc(x) {
            var d = st.cpc, dv = d.DonVi || [], moi = !x; x = x || {};
            popup(moi ? "Thêm khoản chi phí chung" : "Sửa khoản chi phí chung",
                "<label>Khoản <input name='Khoan' list='vhKhoanDs' maxlength='150' required value='" + E(x.Khoan || "") + "' placeholder='VD: Thuê văn phòng'></label>" +
                "<datalist id='vhKhoanDs'>" + ["Thuê văn phòng", "Điện, nước, internet", "Phần mềm / dịch vụ", "Văn phòng phẩm", "Lương khối gián tiếp", "Tiếp khách", "Khấu hao tài sản", "Phí ngân hàng"].concat((d.KhoanDaDung || []).map(function (k) { return k.Khoan; }))
                    .filter(function (v, i, a) { return a.indexOf(v) === i; }).map(function (k) { return "<option value='" + E(k) + "'>"; }).join("") + "</datalist>" +
                "<label>Nội dung <input name='NoiDung' maxlength='500' value='" + E(x.NoiDung || "") + "'></label>" +
                "<label>Đơn vị <select name='DonViId'><option value=''>Toàn công ty</option>" + dv.map(function (v) { return "<option value='" + E(v.Id) + "'" + (v.Id === x.DonViId ? " selected" : "") + ">" + E(v.TenGoi) + "</option>"; }).join("") + "</select></label>" +
                "<label>Số tiền (đ) <input name='SoTien' inputmode='numeric' required value='" + (x.SoTien != null ? tien(x.SoTien) : "") + "' data-tien></label>" +
                "<label>Ghi chú <input name='GhiChu' maxlength='1000' value='" + E(x.GhiChu || "") + "'></label>" +
                (moi ? "" : "<label>Lý do sửa <input name='LyDo' maxlength='500' placeholder='Ghi vào lịch sử'></label>"),
                function (f) {
                    var b = { Thang: st.thang, Id: x.Id || null, Khoan: f.Khoan.trim(), NoiDung: f.NoiDung, DonViId: f.DonViId || null, SoTien: so(f.SoTien), GhiChu: f.GhiChu, LyDo: f.LyDo };
                    if (!b.Khoan) return "Chưa nhập khoản."; if (b.SoTien == null) return "Chưa nhập số tiền.";
                    return api("vh-cpc-luu", b).done(function () { bao("Đã lưu."); tai(); });
                });
        }

        /* ---------- DOANH THU ---------- */
        function veDt() {
            var d = st.dt, dot = d.Dot || [], pt = d.PhieuThu || [], thieu = d.ThieuDoanhThu || [], sua = !!d.QuyenSua, cho = dot.filter(function (x) { return !x.TrongThang; }).length;
            var h = "<div class='vh-kpi'>" + o("Doanh thu tháng", tien(d.DoanhThu || 0), "nghiệm thu, chưa có thì thực thu") + o("Nghiệm thu", tien(d.NghiemThu || 0)) + o("Thực thu", tien(d.ThucThu || 0), pt.length ? pt.length + " phiếu thu" : "") +
                o("Đợt chờ cập nhật", cho, cho ? "chưa nghiệm thu / chưa thu" : "", cho ? "vh-canh" : "") + "</div>";
            if (thieu.length) h += "<div class='vh-khoi vh-khoi-canh'><div class='vh-khoi-dau'><h4><i class='fas fa-exclamation-triangle'></i>Dự án có chi phí tháng này nhưng chưa có doanh thu nào</h4></div><div class='vh-bang-bao'><table class='vh-bang'><thead><tr><th>Dự án</th><th class='so'>Chi phí tháng</th><th class='tt'>Thao tác</th></tr></thead><tbody>" +
                thieu.map(function (x) {
                    return "<tr><td><span class='vh-ma'>" + E(x.MaDuAn) + "</span> " + E(x.TenDuAn) + "</td><td class='so'>" + tien(x.ChiPhi) + "</td><td class='tt'>" +
                        (x.CoHopDong && sua ? "<button type='button' class='btn btn-light' data-themdot='" + E(x.DuAnId) + "'><i class='fas fa-plus'></i>Thêm đợt</button>"
                            : "<a class='btn btn-light' href='/QuanLyDuAn/QuanLyHopDong' target='_blank' rel='noopener' title='Chưa có hợp đồng — mở màn Hợp đồng để nhập'><i class='fas fa-external-link-alt'></i>Nhập hợp đồng</a>") + "</td></tr>";
                }).join("") + "</tbody></table></div></div>";
            h += "<div class='vh-khoi'><div class='vh-khoi-dau'><h4>Đợt thanh toán hợp đồng</h4>" +
                "<label class='vh-tim'><i class='fas fa-search'></i><input type='search' placeholder='Tìm dự án, hợp đồng, đợt…' value='" + E(st.tim) + "' aria-label='Tìm'></label>" +
                (sua && (d.HopDong || []).length ? "<button type='button' class='btn btn-primary' data-themdot=''><i class='fas fa-plus'></i>Thêm đợt</button>" : "") + "</div>" +
                "<div class='vh-bang-bao'><table class='vh-bang'><thead><tr><th>Dự án · hợp đồng</th><th>Đợt</th><th class='so'>Số tiền</th><th>Dự kiến</th><th>Nghiệm thu</th><th>Thực thu</th><th>Hoá đơn</th><th>Trạng thái</th>" + (sua ? "<th class='tt'>Thao tác</th>" : "") + "</tr></thead><tbody class='vh-dt-ds'></tbody></table></div>" +
                "<p class='vh-ghi'><i class='fas fa-info-circle'></i>Hiện đợt nghiệm thu / thu trong tháng và mọi đợt chưa thu đến hạn. Doanh thu tính như «Điều hành»: có nghiệm thu thì tính nghiệm thu, chưa thì thực thu. Đợt đã có phiếu thu kế toán không tính lại thực thu.</p></div>";
            if (pt.length) h += "<div class='vh-khoi'><div class='vh-khoi-dau'><h4>Phiếu thu trong tháng</h4><a class='btn btn-light' href='/QuanLyThu'><i class='fas fa-external-link-alt'></i>Mở Quản lý thu</a></div><div class='vh-bang-bao'><table class='vh-bang'><thead><tr><th>Ngày</th><th>Dự án</th><th>Nội dung</th><th class='so'>Số tiền</th></tr></thead><tbody>" +
                pt.map(function (x) { return "<tr><td>" + ngay(x.Ngay) + "</td><td><span class='vh-ma'>" + E(x.MaDuAn) + "</span></td><td>" + E(x.NoiDung || "") + "</td><td class='so'>" + tien(x.SoTien) + "</td></tr>"; }).join("") + "</tbody></table></div></div>";
            $r.find(".vh-than").html(h); veDongDt();
        }
        function veDongDt() {
            var d = st.dt, sua = !!d.QuyenSua, q = chuan(st.tim), l = (d.Dot || []).filter(function (x) { return !q || chuan(x.MaDuAn + " " + x.TenDuAn + " " + (x.SoHopDong || "") + " " + (x.TenDot || "")).indexOf(q) >= 0; });
            $r.find(".vh-dt-ds").html(l.length ? l.map(function (x) {
                var lop = x.TrangThai === "Quá hạn" ? "vh-do" : x.TrangThai === "Đã thu" ? "vh-xanh" : x.TrangThai === "Đã nghiệm thu, chưa thu" || x.TrangThai === "Quá ngày kế hoạch, chưa nghiệm thu" ? "vh-cam" : "";
                return "<tr data-id='" + E(x.Id) + "'><td><span class='vh-ma'>" + E(x.MaDuAn) + "</span> " + E(x.TenDuAn) + "<br><small>HĐ " + E(x.SoHopDong || "") + "</small></td><td>Đợt " + E(x.SoDot) + (x.TenDot ? " · " + E(x.TenDot) : "") +
                    "</td><td class='so'>" + tien(x.SoTien) + (x.MaTienTe && x.MaTienTe !== "VND" ? " " + E(x.MaTienTe) : "") + "</td><td>" + ngay(x.NgayDuKien) + "</td><td>" + ngay(x.NgayNghiemThu) + "</td><td>" + ngay(x.NgayThucTe) + (x.CoPhieuThu ? "<br><small>có phiếu thu</small>" : "") +
                    "</td><td>" + E(x.SoHoaDon || "") + (x.NgayXuatHoaDon ? "<br><small>" + ngay(x.NgayXuatHoaDon) + "</small>" : "") + "</td><td><span class='vh-tt " + lop + "'>" + E(x.TrangThai) + "</span></td>" +
                    (sua ? "<td class='tt'><button type='button' class='vh-ic' data-suadot title='Cập nhật nghiệm thu / thu / hoá đơn'><i class='fas fa-pen'></i></button><button type='button' class='vh-ic' data-lsd title='Lịch sử đợt này'><i class='fas fa-history'></i></button></td>" : "") + "</tr>";
            }).join("") : "<tr><td colspan='9' class='vh-trong'>Không có dữ liệu</td></tr>");
        }
        function suaDot(x, duAnId) {
            var d = st.dt, moi = !x, hd = (d.HopDong || []).filter(function (h) { return !duAnId || h.DuAnId === duAnId; }); x = x || {};
            if (moi && !hd.length) { bao("Dự án chưa có hợp đồng — nhập hợp đồng trước.", true); return; }
            var n0 = new Date(), homnay = n0.getFullYear() + "-" + ("0" + (n0.getMonth() + 1)).slice(-2) + "-" + ("0" + n0.getDate()).slice(-2);   // ngày máy (không UTC)
            popup(moi ? "Thêm đợt thanh toán" : "Cập nhật đợt " + (x.SoDot || "") + " · " + (x.MaDuAn || ""),
                (moi ? "<label>Hợp đồng <select name='HopDongId' required>" + hd.map(function (h) { return "<option value='" + E(h.Id) + "'>" + E(h.MaDuAn + " · " + (h.SoHopDong || "") + " — " + (h.TenHopDong || "")).slice(0, 120) + "</option>"; }).join("") + "</select></label>"
                    : "<div class='vh-pp-tt'><span class='vh-ma'>" + E(x.MaDuAn) + "</span> HĐ " + E(x.SoHopDong || "") + "</div>") +
                "<label>Tên đợt <input name='TenDot' maxlength='200' value='" + E(x.TenDot || "") + "'></label>" +
                "<label>Số tiền <input name='SoTien' inputmode='numeric' required data-tien value='" + (x.SoTien != null ? tien(x.SoTien) : "") + "'></label>" +
                "<label>Ngày dự kiến <input type='date' name='NgayDuKien' value='" + E(x.NgayDuKien || "") + "'></label>" +
                "<label>Ngày nghiệm thu <span class='vh-pp-nhanh'><input type='date' name='NgayNghiemThu' value='" + E(x.NgayNghiemThu || "") + "'><button type='button' class='btn btn-light' data-homnay='NgayNghiemThu'>Hôm nay</button></span></label>" +
                "<label>Ngày thực thu <span class='vh-pp-nhanh'><input type='date' name='NgayThucTe' value='" + E(x.NgayThucTe || "") + "'><button type='button' class='btn btn-light' data-homnay='NgayThucTe'>Hôm nay</button></span></label>" +
                "<label>Số hoá đơn <input name='SoHoaDon' maxlength='100' value='" + E(x.SoHoaDon || "") + "'></label>" +
                "<label>Ngày xuất hoá đơn <input type='date' name='NgayXuatHoaDon' value='" + E(x.NgayXuatHoaDon || "") + "'></label>" +
                "<label>Ghi chú <input name='GhiChu' maxlength='1000' value='" + E(x.GhiChu || "") + "'></label>" +
                (moi ? "" : "<label>Lý do <input name='LyDo' maxlength='500' placeholder='Ghi vào lịch sử'></label>"),
                function (f) {
                    var b = { Thang: st.thang, Id: x.Id || null, HopDongId: f.HopDongId || x.HopDongId, TenDot: f.TenDot, SoTien: so(f.SoTien), NgayDuKien: f.NgayDuKien, NgayNghiemThu: f.NgayNghiemThu,
                        NgayThucTe: f.NgayThucTe, DaThanhToan: f.NgayThucTe ? 1 : (x.DaThanhToan ? 1 : 0), SoHoaDon: f.SoHoaDon, NgayXuatHoaDon: f.NgayXuatHoaDon, GhiChu: f.GhiChu, LyDo: f.LyDo };
                    if (b.SoTien == null) return "Chưa nhập số tiền.";
                    return api("vh-dt-luu", b).done(function () { bao("Đã lưu đợt thanh toán."); tai(); });
                }, function ($p) { $p.on("click", "[data-homnay]", function () { $p.find("[name='" + this.getAttribute("data-homnay") + "']").val(homnay); }); });
        }

        /* ---------- LỊCH SỬ + PHỤC HỒI ---------- */
        var TEN_HD = { THEM: "Thêm", SUA: "Sửa", XOA: "Xoá", CHEP: "Chép", PHUCHOI: "Phục hồi", CAUHINH: "Đổi cách phân bổ" };
        function tomTat(js) { if (!js) return "—"; try { var o2 = JSON.parse(js); return [o2.Khoan, o2.TenDot, o2.NoiDung, o2.SoTien != null ? tien(o2.SoTien) + " đ" : "", o2.NgayNghiemThu ? "NT " + ngay(o2.NgayNghiemThu) : "", o2.NgayThucTe ? "thu " + ngay(o2.NgayThucTe) : "", o2.SoHoaDon ? "HĐ " + o2.SoHoaDon : "", o2.IsDeleted ? "(đã xoá)" : "", o2.CachPhanBo ? CACH[o2.CachPhanBo] : ""].filter(Boolean).join(" · "); } catch (e) { return js; } }
        function lichSu(id) {
            var sua = !!((st.tab === "cpc" ? st.cpc : st.dt) || {}).QuyenSua;
            api("vh-ls", id ? { Id: id } : { Thang: st.thang, Bang: st.tab === "cpc" ? null : "DT" }).done(function (l) {
                l = l || [];
                popup(id ? "Lịch sử thay đổi" : "Lịch sử tháng " + st.thang.slice(5) + "/" + st.thang.slice(0, 4),
                    l.length ? "<div class='vh-bang-bao'><table class='vh-bang'><thead><tr><th>Lúc</th><th>Người</th><th>Thao tác</th><th>Trước</th><th>Sau</th><th>Lý do</th>" + (sua ? "<th class='tt'></th>" : "") + "</tr></thead><tbody>" +
                        l.map(function (x) {
                            return "<tr><td><small>" + E(x.Ngay) + "</small></td><td>" + E(x.Nguoi) + "</td><td>" + E(TEN_HD[x.HanhDong] || x.HanhDong) + "</td><td><small>" + E(tomTat(x.DuLieuCu)) + "</small></td><td><small>" + E(tomTat(x.DuLieuMoi)) +
                                "</small></td><td><small>" + E(x.LyDo || "") + "</small></td>" + (sua ? "<td class='tt'>" + (x.Bang !== "CAUHINH" && !(x.Bang === "DT" && !x.DuLieuCu) ? "<button type='button' class='btn btn-light' data-phuchoi='" + x.Id + "' title='Đưa về trạng thái trước lần này'><i class='fas fa-undo'></i>Phục hồi</button>" : "") + "</td>" : "") + "</tr>";
                        }).join("") + "</tbody></table></div>" : "<div class='vh-trong'>Chưa có thay đổi nào.</div>",
                    null, function ($p, dong) {
                        $p.on("click", "[data-phuchoi]", function () {
                            if (!confirm("Phục hồi về trạng thái TRƯỚC lần thay đổi này? (thao tác phục hồi cũng được ghi lịch sử)")) return;
                            api("vh-phuchoi", { LsId: +this.getAttribute("data-phuchoi") }).done(function () { bao("Đã phục hồi."); dong(); tai(); }).fail(function (m) { bao(m, true); });
                        });
                    }, true);
            }).fail(function (m) { bao(m, true); });
        }

        /* ---------- popup chung (✕ / Esc / bấm nền) ---------- */
        function popup(tieuDe, than, luu, sau, rong) {
            var $p = $("<div class='vh-nen' role='dialog' aria-modal='true'><div class='vh-pp" + (rong ? " vh-pp-rong" : "") + "'><div class='vh-pp-dau'><b>" + E(tieuDe) + "</b><button type='button' class='vh-dong' aria-label='Đóng' title='Đóng (Esc)'>✕</button></div>" +
                "<form class='vh-pp-than' novalidate>" + than + "<div class='vh-pp-loi'></div></form>" +
                "<div class='vh-pp-chan'><button type='button' class='btn btn-light' data-huy>" + (luu ? "Huỷ" : "Đóng") + "</button>" + (luu ? "<button type='button' class='btn btn-primary' data-luu><i class='fas fa-save'></i>Lưu</button>" : "") + "</div></div></div>").appendTo(document.body);
            function dong() { $(document).off("keydown.vhpp"); $p.remove(); }
            $p.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".vh-dong,[data-huy]", dong);
            $(document).off("keydown.vhpp").on("keydown.vhpp", function (e) { if (e.key === "Escape") dong(); });
            $p.on("input", "[data-tien]", function () { var v = so(this.value); this.value = v == null ? "" : tien(v); });
            $p.on("keydown", "input:not([type=search])", function (e) { if (e.key === "Enter" && luu) { e.preventDefault(); $p.find("[data-luu]").click(); } });
            if (luu) $p.on("click", "[data-luu]", function () {
                var f = {}; $p.find("[name]").each(function () { f[this.name] = this.value; });
                var kq = luu(f), $l = $p.find(".vh-pp-loi").text("");
                if (typeof kq === "string") { $l.text(kq); return; }
                var $b = $(this).prop("disabled", true);
                kq.done(dong).fail(function (m) { $l.text(m); $b.prop("disabled", false); });
            });
            if (sau) sau($p, dong);
            setTimeout(function () { $p.find("input:not([type=hidden]),select").first().trigger("focus"); }, 30);
        }

        function xuatCsv() {
            var r = [];
            if (st.tab === "ll" && st.ll) {
                r.push(["Tháng", st.thang, "Doanh thu", st.ll.DoanhThu, "CP trực tiếp", st.ll.CpTrucTiep, "Nhân công", st.ll.NhanCong, "CP chung", st.ll.CpChung, "Lợi nhuận", st.ll.LoiNhuan]); r.push([]);
                r.push(["Mã dự án", "Tên dự án", "Đơn vị", "Doanh thu", "CP trực tiếp", "Nhân công", "CP chung", "Lợi nhuận", "Biên %"]);
                (st.ll.DuAn || []).forEach(function (x) { r.push([x.MaDuAn, x.TenDuAn, x.TenDonVi, x.DoanhThu, x.CpTrucTiep, x.NhanCong, x.CpChung, x.LoiNhuan, x.Bien == null ? "" : x.Bien]); });
                r.push([]); (st.ll.CanhBao || []).forEach(function (x) { r.push(["Cảnh báo", x.NoiDung]); });
            } else if (st.tab === "cpc" && st.cpc) {
                r.push(["Tháng", "Khoản", "Nội dung", "Đơn vị", "Số tiền", "Ghi chú"]);
                (st.cpc.Dong || []).forEach(function (x) { r.push([st.thang, x.Khoan, x.NoiDung || "", x.TenDonVi || "Toàn công ty", x.SoTien, x.GhiChu || ""]); });
                r.push([]); r.push(["Phân bổ theo", CACH[st.cpc.CachPhanBo] || st.cpc.CachPhanBo]); r.push(["Mã dự án", "Tên dự án", "Cơ sở", "Tỷ lệ %", "Phân bổ"]);
                (st.cpc.PhanBo || []).forEach(function (p) { r.push([p.MaDuAn, p.TenDuAn, p.CoSo, p.TyLe, p.SoTien]); });
            } else if (st.dt) {
                r.push(["Mã dự án", "Tên dự án", "Số HĐ", "Đợt", "Tên đợt", "Số tiền", "Dự kiến", "Nghiệm thu", "Thực thu", "Số HĐơn", "Ngày HĐơn", "Trạng thái"]);
                (st.dt.Dot || []).forEach(function (x) { r.push([x.MaDuAn, x.TenDuAn, x.SoHopDong || "", x.SoDot, x.TenDot || "", x.SoTien, x.NgayDuKien || "", x.NgayNghiemThu || "", x.NgayThucTe || "", x.SoHoaDon || "", x.NgayXuatHoaDon || "", x.TrangThai]); });
            }
            if (!r.length) return;
            var csv = "﻿" + r.map(function (c) { return c.map(function (v) { v = String(v == null ? "" : v); return /[",;\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; }).join(","); }).join("\r\n");
            var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" }));
            a.download = ({ ll: "LoiLai_", cpc: "ChiPhiChung_" }[st.tab] || "DoanhThu_") + st.thang + ".csv"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
        }
        function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
        function timDong(id, ds) { return (ds || []).filter(function (x) { return x.Id === id; })[0]; }

        $r.on("change", ".vh-th input", function () { if (this.value) { st.thang = this.value; tai(); } })
          .on("click", ".vh-tab button", function () { st.tab = this.getAttribute("data-t"); st.tim = ""; try { localStorage.setItem("vhTab", st.tab); } catch (e) { } tai(); })
          .on("input", ".vh-tim input", function () { st.tim = this.value; if (st.tab === "ll") veDongLl(); else if (st.tab === "cpc") veDongCpc(); else veDongDt(); })
          .on("click", ".vh-sx", function () { var k = this.getAttribute("data-sx"); st.sx = st.sx && st.sx.k === k ? (st.sx.c > 0 ? { k: k, c: -1 } : null) : { k: k, c: 1 }; veDongLl(); })
          .on("click", "[data-xuhuong]", xuHuong)
          .on("click", "[data-baocao]", baoCao)
          .on("click", "[data-cb]", function () {
              var x = (st.ll.CanhBao || [])[+this.getAttribute("data-cb")]; if (!x) return;
              if (x.DuAnId) { st.tim = ""; $r.find(".vh-tim input").val(""); veDongLl(); var $tr = $r.find(".vh-ll-ds tr[data-da='" + x.DuAnId + "']"); if ($tr.length) { $tr[0].scrollIntoView({ block: "center", behavior: "smooth" }); $tr.addClass("vh-sang"); setTimeout(function () { $tr.removeClass("vh-sang"); }, 2400); } return; }
              st.tab = /^CPC_/.test(x.Ma) ? "cpc" : "dt"; st.tim = ""; try { localStorage.setItem("vhTab", st.tab); } catch (e) { } tai();
          })
          .on("click", "[data-them]", function () { suaCpc(null); })
          .on("click", "[data-sua]", function () { suaCpc(timDong($(this).closest("tr").data("id"), st.cpc.Dong)); })
          .on("click", "[data-xoa]", function () {
              var x = timDong($(this).closest("tr").data("id"), st.cpc.Dong); if (!x) return;
              var ly = prompt("Xoá khoản «" + x.Khoan + "» " + tien(x.SoTien) + " đ? Nhập lý do (có thể phục hồi ở Lịch sử):", ""); if (ly === null) return;
              api("vh-cpc-xoa", { Id: x.Id, LyDo: ly }).done(function () { bao("Đã xoá."); tai(); }).fail(function (m) { bao(m, true); });
          })
          .on("click", "[data-chep]", function () {
              var $b = $(this).prop("disabled", true);
              api("vh-cpc-chep", { Thang: st.thang }).done(function (k) { bao(k && k.SoDong ? "Đã chép " + k.SoDong + " khoản — kiểm tra lại số tiền tháng này." : "Không có khoản mới để chép."); tai(); }).fail(function (m) { bao(m, true); $b.prop("disabled", false); });
          })
          .on("change", "[data-cach]", function () {
              var v = this.value;
              api("vh-cauhinh", { CachPhanBo: v }).done(function () { bao("Đã đổi cách phân bổ: " + CACH[v]); tai(); }).fail(function (m) { bao(m, true); tai(); });
          })
          .on("click", "[data-suadot]", function () { suaDot(timDong($(this).closest("tr").data("id"), st.dt.Dot)); })
          .on("click", "[data-themdot]", function () { suaDot(null, this.getAttribute("data-themdot") || null); })
          .on("click", "[data-lsd]", function () { lichSu($(this).closest("tr").data("id")); })
          .on("click", "[data-ls]", function () { lichSu(null); })
          .on("click", "[data-csv]", xuatCsv);
        tai();
    }

    function css() {
        if (document.getElementById("sbVhCss")) return;
        var s = document.createElement("style"); s.id = "sbVhCss";
        s.textContent = ".vh{display:flex;flex-direction:column;gap:12px;padding:4px 0 26px}" +
            ".vh-thanh{display:flex;gap:10px;align-items:center;flex-wrap:wrap}.vh-th{margin:0;display:inline-flex;gap:8px;align-items:center;font-size:13px;color:var(--font-color,#6b7686)}" +
            ".vh-th input,.vh-cach select,.vh-tim input{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:0 10px;font-size:13px;background:var(--color-white,#fff);color:var(--text-color,#4c5768)}" +
            ".vh-tab{display:inline-flex;gap:6px;background:var(--bg-color,#f3f6fb);padding:4px;border-radius:var(--sb-bo-khung,10px)}.vh-tab button{height:37px;border:0;background:transparent;border-radius:8px;padding:0 14px;font-size:13px;color:var(--text-color,#4c5768);display:inline-flex;gap:8px;align-items:center;cursor:pointer;white-space:nowrap}" +
            ".vh-tab button i{color:var(--primary-color,#3166b3)}.vh-tab button.on{background:var(--color-white,#fff);box-shadow:0 1px 3px rgba(0,0,0,.08);font-weight:600;color:var(--text-title-color,#35445c)}" +
            ".vh-nut{margin-left:auto;display:flex;gap:8px}.vh .btn,.vh-nen .btn{min-height:41px;display:inline-flex;gap:6px;align-items:center;justify-content:center;white-space:nowrap;border-radius:var(--sb-bo-o,8px)}" +
            ".vh-kpi{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px}.vh-o{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-khung,10px);padding:10px 12px;display:flex;flex-direction:column;gap:2px;min-width:0}" +
            ".vh-o small{font-size:12px;color:var(--font-color,#6b7686)}.vh-o b{font-size:18px;color:var(--text-title-color,#35445c)}.vh-o span{font-size:12px;color:var(--font-color,#8a94a3)}.vh-o.vh-canh b{color:var(--color-warning,#d48806)}" +
            ".vh-goiy{display:flex;gap:10px;align-items:center;padding:10px 12px;border-radius:var(--sb-bo-khung,10px);background:var(--primary-color-soft,#eef3fb);color:var(--text-color,#4c5768);font-size:13px;flex-wrap:wrap}.vh-goiy>i{color:var(--primary-color,#3166b3)}.vh-goiy span{flex:1 1 240px}" +
            ".vh-khoi{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-khung,10px);padding:10px;display:flex;flex-direction:column;gap:8px}" +
            ".vh-khoi-canh{border-color:var(--color-warning,#d48806)}.vh-khoi-canh h4 i{color:var(--color-warning,#d48806);margin-right:6px}" +
            ".vh-khoi-dau{display:flex;gap:8px;align-items:center;flex-wrap:wrap}.vh-khoi-dau h4{margin:0 auto 0 0;font-size:15px;font-weight:600;color:var(--text-title-color,#35445c)}" +
            ".vh-tim{position:relative;margin:0;flex:0 1 260px}.vh-tim i{position:absolute;left:12px;top:14px;color:var(--font-color,#8a94a3)}.vh-tim input{width:100%;padding-left:32px}.vh-coso{font-size:12px;color:var(--color-warning,#d48806)}.vh-cach{font-size:13px;color:var(--font-color,#6b7686);display:inline-flex;gap:8px;align-items:center}" +
            ".vh-bang-bao{overflow:auto}.vh-bang{width:100%;border-collapse:collapse;font-size:13px}.vh-bang th{background:var(--bg-color,#f7f9fd);font-weight:600;color:var(--font-color,#6b7686);text-align:left;padding:8px 10px;white-space:nowrap}" +
            ".vh-bang td{padding:7px 10px;border-bottom:1px solid var(--border-color-grid,#f1f4f8);vertical-align:top;color:var(--text-color,#4c5768)}.vh-bang tfoot td{font-weight:700;border-bottom:0;color:var(--text-title-color,#35445c)}" +
            ".vh-bang .so{text-align:right;white-space:nowrap}.vh-bang .tt{text-align:right;white-space:nowrap}.vh-bang small{color:var(--font-color,#8a94a3)}" +
            ".vh-ic{width:41px;height:41px;border:0;background:transparent;color:var(--primary-color,#3166b3);border-radius:8px;cursor:pointer}.vh-ic:hover{background:var(--primary-color-soft,#eef3fb)}.vh-ic+.vh-ic{margin-left:4px}.vh-xoa{color:var(--color-danger,#d9363e)}" +
            ".vh-ma{font-weight:600;color:var(--primary-color,#3166b3)}.vh-nhan{border:1px solid var(--border-color,#e2e7ee);border-radius:6px;padding:0 5px;font-size:11px}" +
            ".vh-tt{font-weight:600;white-space:nowrap}.vh-tt.vh-do{color:var(--color-danger,#d9363e)}.vh-tt.vh-xanh{color:var(--color-success,#2f9e5b)}.vh-tt.vh-cam{color:var(--color-warning,#d48806)}" +
            ".vh-trong{padding:24px;text-align:center;color:var(--font-color,#8a94a3)}.vh-ghi{font-size:12px;color:var(--font-color,#8a94a3);margin:0}.vh-ghi i{margin-right:6px;color:var(--primary-color,#3166b3)}" +
            ".vh-nen{position:fixed;inset:0;background:rgba(20,28,40,.35);z-index:10050;display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".vh-pp{background:var(--color-white,#fff);border-radius:var(--sb-bo-khung,10px);width:min(520px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;box-shadow:0 12px 40px rgba(0,0,0,.18)}.vh-pp-rong{width:min(980px,100%)}" +
            ".vh-pp-dau{display:flex;align-items:center;gap:8px;padding:10px 10px 10px 16px;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}.vh-pp-dau b{flex:1;font-size:15px;color:var(--text-title-color,#35445c)}" +
            ".vh-dong{width:41px;height:41px;border:0;background:transparent;font-size:18px;color:var(--font-color,#6b7686);border-radius:8px;cursor:pointer}.vh-dong:hover{background:var(--bg-color,#f3f6fb)}" +
            ".vh-pp-than{padding:12px 16px;overflow:auto;display:flex;flex-direction:column;gap:10px}.vh-pp-than label{margin:0;display:flex;flex-direction:column;gap:4px;font-size:13px;color:var(--font-color,#6b7686)}" +
            ".vh-pp-than input,.vh-pp-than select{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:0 10px;font-size:14px;color:var(--text-color,#4c5768);background:var(--color-white,#fff);width:100%;min-width:0}" +
            ".vh-pp-nhanh{display:flex;gap:8px}.vh-pp-nhanh input{flex:1}.vh-pp-tt{font-size:13px}.vh-pp-loi{color:var(--color-danger,#d9363e);font-size:13px;min-height:0}.vh-pp-loi:empty{display:none}" +
            ".vh-pp-chan{display:flex;gap:10px;justify-content:flex-end;padding:10px 16px;border-top:1px solid var(--border-color-grid,#ecf0f5)}.vh-pp-chan .btn{min-width:110px}" +
            ".vh-ss{font-style:normal;font-size:12px;font-weight:600}.vh-xh-so{flex-direction:row!important;align-items:center;gap:8px!important;align-self:flex-start}.vh-xh-so select{width:auto!important}.vh-o b span{font-size:inherit;color:inherit}.vh-o b span.vh-do{color:var(--color-danger,#d9363e)}.vh-kpi5{grid-template-columns:repeat(5,minmax(0,1fr))}.vh-o-ln{border-color:var(--primary-color,#3166b3)}.vh-o-ln.vh-am{border-color:var(--color-danger,#d9363e)}.vh-do{color:var(--color-danger,#d9363e)}.vh-cam{color:var(--color-warning,#d48806)}.vh-xam{color:var(--primary-color,#3166b3)}.vh-xanh{color:var(--color-success,#2f9e5b)}" +
            ".vh-cb{list-style:none;margin:0;padding:0;display:flex;flex-direction:column}.vh-cb li{display:flex;gap:10px;align-items:center;padding:6px 0;border-bottom:1px solid var(--border-color-grid,#f1f4f8);font-size:13px;color:var(--text-color,#4c5768)}.vh-cb li:last-child{border-bottom:0}.vh-cb li span{flex:1}.vh-cb li .btn{min-width:120px}" +
            ".vh-sx{cursor:pointer;user-select:none}.vh-sx.on{color:var(--primary-color,#3166b3)}.vh-sx[aria-sort=ascending]:after{content:' ▲';font-size:10px}.vh-sx[aria-sort=descending]:after{content:' ▼';font-size:10px}.vh-bang tr.vh-sang td{background:var(--primary-color-soft,#eef3fb)}" +
            ".vh-svg{width:100%;height:auto;max-height:260px}.vh-c-dt{fill:var(--primary-color,#3166b3)}.vh-c-cp{fill:var(--color-warning,#d48806);opacity:.75}.vh-c-th{font-size:11px;fill:var(--font-color,#6b7686)}.vh-c-ln{font-size:11px;font-weight:600;fill:var(--color-success,#2f9e5b)}.vh-c-ln.am{fill:var(--color-danger,#d9363e)}.vh-c-truc{stroke:var(--border-color,#e2e7ee)}" +
            ".vh-chu{display:flex;gap:14px;flex-wrap:wrap;font-size:12px;color:var(--font-color,#6b7686)}.vh-chu i{display:inline-block;width:10px;height:10px;border-radius:2px;margin-right:6px;background:var(--primary-color,#3166b3)}.vh-chu i.vh-c-cp{background:var(--color-warning,#d48806)}" +
            ".vh-pp-h{margin:6px 0 0;font-size:14px;font-weight:600;color:var(--text-title-color,#35445c)}.vh-pp-h small{font-weight:400;color:var(--font-color,#8a94a3)}.vh-pp-2{display:grid;grid-template-columns:1fr 1fr;gap:10px}" +
            ".vh-pp-than label.vh-chk{flex-direction:row;align-items:center;gap:10px;min-height:41px;color:var(--text-color,#4c5768);cursor:pointer}.vh-pp-than .vh-chk input{width:18px;height:18px;flex:0 0 18px}.vh-chk small{color:var(--font-color,#8a94a3)}" +
            ".vh-nn{max-height:240px;overflow:auto;border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-o,8px);padding:0 10px}.vh-pp-than .vh-tim{flex:0 0 auto}.vh-pp-than .vh-tim input{padding-left:32px}" +
            "@media (min-width:768px) and (max-width:1199.98px){.vh-kpi5{grid-template-columns:repeat(6,minmax(0,1fr))}.vh-kpi5>:nth-child(-n+3){grid-column:span 2}.vh-kpi5>:nth-child(n+4){grid-column:span 3}}" +
            "@media (max-width:767.98px){.vh-kpi{grid-template-columns:repeat(2,minmax(0,1fr))}.vh-kpi5 .vh-o-ln{grid-column:1/-1}.vh-cb li{flex-wrap:wrap}.vh-cb li .btn{width:100%}.vh-pp-2{grid-template-columns:1fr}.vh-bang-ll .dv{display:none}.vh-bang-ll td:first-child{min-width:170px}.vh-nut{margin-left:0;width:100%}.vh-nut .btn{flex:1}.vh-tab{width:100%}.vh-tab button{flex:1;justify-content:center}.vh-th{width:100%}.vh-th input{flex:1}" +
            ".vh-khoi-dau h4{width:100%}.vh-tim{flex:1 1 100%}.vh-khoi-dau .btn{flex:1}.vh-goiy .btn{width:100%}" +
            ".vh-nen{padding:0}.vh-pp,.vh-pp-rong{width:100%;height:100%;max-height:none;border-radius:0}.vh-pp-than{flex:1}.vh-pp-chan .btn{flex:1}}";
        document.head.appendChild(s);
    }
    window.SBVanHanh = { mount: mount };
})(jQuery);
