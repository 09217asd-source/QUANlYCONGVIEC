/* 15/12/2026 — «Dự báo khối lượng & rủi ro» /QuanLyCongViec/DuBao.
   Dữ liệu: /ChamCongNhanVien/ChamNhanhApi/dbcv-tong → dbo.sp_QCV_DuBao (DOCUMENTS/CongViec/qcv_dubao_congviec_15-12.sql), chỉ đọc.
   6 biểu đồ Chart.js (màu theo biến theme --chart-1..8 / --danger-color …), 2 bảng có lý do + độ tin cậy, gợi ý phân bổ (chỉ gợi ý).
   Hộp «Cách tính» có ✕ / Esc / bấm nền. Nhớ số tuần đã chọn theo trình duyệt. */
(function (w, $) {
    "use strict";
    if (!$ || w.SBDuBaoCV) return;
    var MAU = ["#2563eb", "#16a34a", "#d97706", "#dc2626", "#7c3aed", "#0891b2", "#db2777", "#65a30d"];
    function bien(ten, mac) { var v = getComputedStyle(document.documentElement).getPropertyValue(ten); return (v || "").trim() || mac; }
    function mauSo(i) { return bien("--chart-" + (i % 8 + 1), MAU[i % 8]); }
    function trongSuot(c, a) {
        c = String(c).trim();
        if (c[0] === "#") { var h = c.slice(1); if (h.length === 3) h = h.replace(/./g, "$&$&"); var n = parseInt(h.slice(0, 6), 16); return "rgba(" + (n >> 16 & 255) + "," + (n >> 8 & 255) + "," + (n & 255) + "," + a + ")"; }
        var m = c.match(/rgba?\(([^)]+)\)/); if (m) { var p = m[1].split(","); return "rgba(" + p[0] + "," + p[1] + "," + p[2] + "," + a + ")"; }
        return c;
    }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n, k) { if (n == null || n === "") return "—"; n = Number(n) || 0; var p = Math.pow(10, k == null ? 1 : k); return (Math.round(n * p) / p).toLocaleString("vi-VN"); }
    function dd(s) { if (!s) return "—"; var p = String(s).slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] : s; }
    function ddNam(s) { if (!s) return "—"; var p = String(s).slice(0, 10).split("-"); return p.length !== 3 ? s : p[2] + "/" + p[1] + (Number(p[0]) !== new Date().getFullYear() ? "/" + p[0].slice(2) : ""); }
    function tenNguoi(ds) {   // tên ngắn trùng nhau (ba người «Vũ») → kèm tên đăng nhập
        var dem = {}; ds.forEach(function (x) { var k = x.HoTen || x.UserName; dem[k] = (dem[k] || 0) + 1; });
        return function (x) { var k = x.HoTen || x.UserName; return dem[k] > 1 ? k + " (" + x.UserName + ")" : k; };
    }
    function api(lenh, d) {
        return $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) {
                if (r && r.IsSuccess) return typeof r.Data === "string" ? JSON.parse(r.Data) : r.Data;
                return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise();
            }, function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập, hãy đăng nhập lại." : "Mất kết nối, hãy thử lại.").promise(); });
    }
    var TEN_TC = { CAO: "tin cậy cao", VUA: "tin cậy vừa", THAP: "tin cậy thấp" };
    var TEN_MUC = { QUATAI: "Quá tải", DAY: "Đầy", VUA: "Vừa", RANH: "Còn rảnh", KHONGKHAI: "Không khai giờ" };
    var TEN_RR = { DO: "Nguy cơ cao", VANG: "Cần theo dõi", TRE: "Đã quá hạn", XANH: "Ổn" };
    var KHOA = "sb-dbcv-tuan", bd = {}, duLieu = null, locRR = "";
    function nhoDoc() { try { return Number(localStorage.getItem(KHOA)) || 4; } catch (e) { return 4; } }
    function nhoGhi(v) { try { localStorage.setItem(KHOA, v); } catch (e) { } }

    function veBd(id, cauHinh) {
        if (!w.Chart) return;
        if (bd[id]) bd[id].destroy();
        var el = document.getElementById(id); if (!el) return;
        cauHinh.options = $.extend(true, {
            responsive: true, maintainAspectRatio: false, animation: { duration: 300 },
            plugins: { legend: { labels: { color: bien("--text-color", "#111"), boxWidth: 12 } }, tooltip: { mode: "index", intersect: false } },
            scales: cauHinh.type === "doughnut" ? {} : {
                x: { ticks: { color: bien("--text-muted", "#6b7280") }, grid: { color: trongSuot(bien("--border-color", "#e5e7eb"), .5) } },
                y: { ticks: { color: bien("--text-muted", "#6b7280") }, grid: { color: trongSuot(bien("--border-color", "#e5e7eb"), .5) }, beginAtZero: true }
            }
        }, cauHinh.options || {});
        bd[id] = new w.Chart(el, cauHinh);
    }

    function rong(id, tb) { var $c = $("#" + id); if (bd[id]) { bd[id].destroy(); delete bd[id]; } $c.hide().siblings(".dbcv-rong").remove(); $c.after("<div class='dbcv-rong'>" + E(tb || "Không có dữ liệu") + "</div>"); }
    function hien(id) { $("#" + id).show().siblings(".dbcv-rong").remove(); }

    function veThe(d) {
        var db = d.DuBao || [], rr = d.RuiRo || {}, ng = d.Nguoi || [];
        var gioDb = db.reduce(function (s, x) { return s + (Number(x.Gio) || 0); }, 0);
        var nc = db.reduce(function (s, x) { return s + (Number(x.NhuCau) || 0); }, 0);
        var nl = db.reduce(function (s, x) { return s + (Number(x.NangLuc) || 0); }, 0);
        var quaTai = ng.filter(function (x) { return x.Muc === "QUATAI"; }).length, ranh = ng.filter(function (x) { return x.Muc === "RANH"; }).length;
        var o = [
            ["", so(gioDb, 0), "Giờ dự kiến làm " + d.SoTuan + " tuần tới"],
            [nc > nl ? "do" : "xanh", so(nc, 0) + " / " + so(nl, 0), "Nhu cầu / năng lực (giờ)"],
            [quaTai ? "do" : "xanh", quaTai, "Người quá tải (> 120%)"],
            ["xanh", ranh, "Người còn rảnh (< 40%)"],
            [rr.Do ? "do" : "", rr.Do || 0, "Việc nguy cơ trễ cao"],
            [rr.Tre ? "cam" : "", rr.Tre || 0, "Việc đã quá hạn (đang làm)"]
        ];
        $("#dbcvThe").html(o.map(function (x) { return "<div class='dbcv-o " + x[0] + "'><b>" + E(x[1]) + "</b><small>" + E(x[2]) + "</small></div>"; }).join(""));
        var phu = [];
        if (rr.Ton) phu.push(rr.Ton + " việc quá hạn bỏ quên > 30 ngày không tính");
        if (rr.KhongHan) phu.push(rr.KhongHan + " việc chưa có hạn (" + so(rr.KhongHanGio, 0) + " giờ) không vào tuần nào");
        if (rr.ChoDuyet) phu.push(rr.ChoDuyet + " việc đang chờ duyệt");
        $("#dbcvPhamVi").text((d.DonVi && d.PhamVi !== "CANHAN" ? d.DonVi + " · " : "") + ({ TOANCTY: "Toàn đơn vị", CAPDUOI: "Bạn và cấp dưới", CANHAN: "Của bạn (mọi đơn vị)" }[d.PhamVi] || "") + " · " + d.SoNguoi + " người" + (phu.length ? " · " + phu.join(" · ") : ""));
    }

    function veXuHuong(d) {
        var ls = d.LichSu || [], db = d.DuBao || [];
        if (!ls.length && !db.length) return rong("dbcvBdXuHuong");
        hien("dbcvBdXuHuong");
        var nhan = ls.map(function (x) { return dd(x.Tuan); }).concat(db.map(function (x) { return dd(x.Tuan) + (x.LaTuanNay ? "*" : ""); }));
        var n = ls.length, rongArr = function () { return ls.map(function () { return null; }); };
        var thucTe = ls.map(function (x) { return x.Gio; }).concat(db.map(function () { return null; }));
        var ot = ls.map(function (x) { return x.GioOT; }).concat(db.map(function () { return null; }));
        var duBao = rongArr().concat(db.map(function (x) { return x.Gio; })); if (n) duBao[n - 1] = ls[n - 1].Gio;
        var cao = rongArr().concat(db.map(function (x) { return x.Cao; })), thap = rongArr().concat(db.map(function (x) { return x.Thap; }));
        var nl = rongArr().concat(db.map(function (x) { return x.NangLuc; }));
        var c1 = mauSo(0), c2 = mauSo(2), c3 = mauSo(1);
        veBd("dbcvBdXuHuong", {
            type: "line", data: {
                labels: nhan, datasets: [
                    { label: "Cao", data: cao, borderWidth: 0, pointRadius: 0, fill: "+1", backgroundColor: trongSuot(c2, .18) },
                    { label: "Thấp", data: thap, borderWidth: 0, pointRadius: 0, fill: false },
                    { label: "Thực tế", data: thucTe, borderColor: c1, backgroundColor: c1, tension: .25, pointRadius: 2 },
                    { label: "Trong đó tăng ca", data: ot, borderColor: trongSuot(c1, .5), backgroundColor: trongSuot(c1, .5), borderDash: [2, 2], pointRadius: 0, tension: .25 },
                    { label: "Dự báo", data: duBao, borderColor: c2, backgroundColor: c2, borderDash: [6, 4], tension: .25, pointRadius: 3 },
                    { label: "Năng lực", data: nl, borderColor: c3, backgroundColor: c3, borderDash: [2, 4], pointRadius: 0, stepped: true }
                ]
            },
            options: { plugins: { legend: { labels: { filter: function (it) { return it.text !== "Cao" && it.text !== "Thấp"; } } }, tooltip: { callbacks: { label: function (c) { return c.raw == null ? null : c.dataset.label + ": " + so(c.raw) + " giờ"; } } } } }
        });
        $("#dbcvTinCay").text("Độ tin cậy: " + (TEN_TC[d.TinCay] || "—") + " · * tuần này chỉ tính ngày còn lại");
    }

    function veNhuCau(d) {
        var db = d.DuBao || [];
        if (!db.length) return rong("dbcvBdNhuCau");
        hien("dbcvBdNhuCau");
        veBd("dbcvBdNhuCau", {
            type: "bar", data: {
                labels: db.map(function (x) { return "Tuần " + dd(x.Tuan) + (x.LaTuanNay ? " (còn lại)" : ""); }),
                datasets: [
                    { label: "Quá hạn dồn lại", data: db.map(function (x) { return x.NhuCauQuaHan; }), backgroundColor: bien("--danger-color", "#dc2626"), stack: "nc" },
                    { label: "Đến hạn (ước giờ)", data: db.map(function (x) { return x.NhuCauUoc; }), backgroundColor: trongSuot(mauSo(2), .55), stack: "nc" },
                    { label: "Đến hạn (có giờ dự kiến)", data: db.map(function (x) { return Math.max(0, (x.NhuCau || 0) - (x.NhuCauQuaHan || 0) - (x.NhuCauUoc || 0)); }), backgroundColor: mauSo(2), stack: "nc" },
                    { label: "Dự báo làm được", data: db.map(function (x) { return x.Gio; }), backgroundColor: mauSo(0), stack: "lam" },
                    { type: "line", label: "Năng lực", data: db.map(function (x) { return x.NangLuc; }), borderColor: mauSo(1), backgroundColor: mauSo(1), borderDash: [4, 4], pointRadius: 3 }
                ]
            },
            options: { scales: { x: { stacked: true }, y: { stacked: true } }, plugins: { tooltip: { callbacks: { label: function (c) { return c.dataset.label + ": " + so(c.raw) + " giờ"; } } } } }
        });
    }

    function veNguoi(d) {
        var ng = (d.Nguoi || []).filter(function (x) { return x.TaiPt != null; }).slice(0, 30);
        if (!ng.length) return rong("dbcvBdNguoi");
        hien("dbcvBdNguoi");
        $("#dbcvBdNguoi").parent().css("height", Math.max(240, ng.length * 26 + 60) + "px");
        var ten = tenNguoi(ng);
        var mau = function (x) { return x.Muc === "KHONGKHAI" ? trongSuot(bien("--text-muted", "#6b7280"), .45) : x.Muc === "QUATAI" ? bien("--danger-color", "#dc2626") : x.Muc === "DAY" ? bien("--warning-color", "#d97706") : x.Muc === "RANH" ? bien("--success-color", "#16a34a") : mauSo(0); };
        veBd("dbcvBdNguoi", {
            type: "bar", data: {
                labels: ng.map(ten),
                datasets: [{ label: "% năng lực", data: ng.map(function (x) { return Math.min(Number(x.TaiPt) || 0, 400); }), backgroundColor: ng.map(mau) }]
            },
            options: {
                indexAxis: "y", plugins: { legend: { display: false }, tooltip: { callbacks: { label: function (c) { var x = ng[c.dataIndex]; return (x.Muc === "KHONGKHAI" ? "Không khai giờ 8 tuần · " : "") + so(x.TaiPt, 0) + "% · nhu cầu " + so(x.NhuCau) + " / năng lực " + so(x.NangLuc) + " giờ"; }, afterLabel: function (c) { return ng[c.dataIndex].LyDo || ""; } } } },
                scales: { x: { suggestedMax: 150 } }
            }
        });
    }

    function veRuiRo(d) {
        var rr = d.RuiRo || {}, v = [rr.Do || 0, rr.Vang || 0, rr.Tre || 0, rr.Xanh || 0];
        if (!v.some(Boolean)) return rong("dbcvBdRuiRo", "Không có việc đang mở");
        hien("dbcvBdRuiRo");
        veBd("dbcvBdRuiRo", {
            type: "doughnut", data: {
                labels: ["Nguy cơ cao", "Cần theo dõi", "Đã quá hạn", "Ổn"],
                datasets: [{ data: v, backgroundColor: [bien("--danger-color", "#dc2626"), bien("--warning-color", "#d97706"), trongSuot(bien("--danger-color", "#dc2626"), .45), bien("--success-color", "#16a34a")] }]
            },
            options: { cutout: "60%", plugins: { legend: { position: "right" } }, onClick: function (e, el) { if (el && el.length) { locRR = ["DO", "VANG", "TRE", ""][el[0].index]; $("#dbcvLocRR button").removeClass("active").filter("[data-m='" + locRR + "']").addClass("active"); veViec(duLieu); } } }
        });
    }

    function veLuong(d) {
        var ls = d.LichSu || [];
        if (!ls.length) return rong("dbcvBdLuong");
        hien("dbcvBdLuong");
        veBd("dbcvBdLuong", {
            type: "bar", data: {
                labels: ls.map(function (x) { return dd(x.Tuan); }),
                datasets: [
                    { label: "Việc xong", data: ls.map(function (x) { return x.Xong; }), backgroundColor: mauSo(1) },
                    { label: "Việc mới giao", data: ls.map(function (x) { return x.Moi; }), backgroundColor: mauSo(4) },
                    { type: "line", label: "Số người khai giờ", data: ls.map(function (x) { return x.SoNguoiKhai; }), borderColor: mauSo(5), backgroundColor: mauSo(5), yAxisID: "y2", pointRadius: 2, tension: .25 }
                ]
            },
            options: { scales: { y2: { position: "right", beginAtZero: true, grid: { display: false }, ticks: { color: bien("--text-muted", "#6b7280") } } } }
        });
    }

    function veDuAn(d) {
        var da = d.DuAn || [];
        if (!da.length) return rong("dbcvBdDuAn");
        hien("dbcvBdDuAn");
        veBd("dbcvBdDuAn", {
            type: "bar", data: {
                labels: da.map(function (x) { return x.DuAn; }),
                datasets: [
                    { label: "Dự báo " + d.SoTuan + " tuần (theo nhịp)", data: da.map(function (x) { return x.DuBao; }), backgroundColor: mauSo(0) },
                    { label: "Nhu cầu việc đến hạn", data: da.map(function (x) { return x.NhuCau; }), backgroundColor: mauSo(2) },
                    { label: "Nhịp giờ/tuần", data: da.map(function (x) { return x.NhipTuan; }), backgroundColor: trongSuot(mauSo(0), .35) }
                ]
            },
            options: { plugins: { tooltip: { callbacks: { title: function (c) { var x = da[c[0].dataIndex]; return x.DuAn + (x.TenDuAn ? " — " + x.TenDuAn : ""); }, afterBody: function (c) { var x = da[c[0].dataIndex]; return (x.Tre ? x.Tre + " việc quá hạn · " : "") + (x.RuiRoDo ? x.RuiRoDo + " việc nguy cơ cao" : ""); } } } } }
        });
    }

    function veViec(d) {
        var ds = ((d && d.RuiRo && d.RuiRo.Viec) || []).filter(function (x) { return !locRR || x.Muc === locRR; });
        var $tb = $("#dbcvViec tbody");
        if (!ds.length) { $tb.html("<tr><td colspan='7' class='dbcv-rong'>Không có việc cần chú ý</td></tr>"); return; }
        $tb.html(ds.map(function (x) {
            return "<tr class='dbcv-mo' data-id='" + E(x.CongViecId) + "' title='Mở công việc'><td><span class='dbcv-diem " + E(x.Muc) + "' title='" + E(TEN_RR[x.Muc]) + "'>" + E(x.Diem) + "</span><div class='dbcv-tc'>" + E(TEN_TC[x.TinCay] || "") + "</div></td>"
                + "<td>" + E(x.Ten) + "</td><td>" + E(x.NguoiThucHien) + "</td><td>" + E(x.DuAn || "") + "</td><td class='so'>" + E(ddNam(x.HanHT)) + "</td>"
                + "<td class='so'>" + so(x.GioCon) + (x.LaUoc ? " <span class='dbcv-tc' title='Chưa có giờ dự kiến — ước theo trung vị việc đã xong của người này'>ước</span>" : "") + "</td>"
                + "<td class='dbcv-lydo'>" + E(x.LyDo) + "</td></tr>";
        }).join(""));
    }

    function veBangNguoi(d) {
        var ng = d.Nguoi || [], $tb = $("#dbcvNguoi tbody"), ten = tenNguoi(ng);
        if (!ng.length) { $tb.html("<tr><td colspan='9' class='dbcv-rong'>Không có dữ liệu</td></tr>"); return; }
        $tb.html(ng.map(function (x) {
            return "<tr><td><b>" + E(ten(x)) + "</b><div class='dbcv-tc'>" + E(x.PhongBan || "") + "</div></td>"
                + "<td class='so'>" + so(x.NhipTuan) + "</td><td class='so'>" + so(x.NangLuc) + "</td><td class='so'>" + so(x.NhuCau) + (x.NhuCauUoc ? "<div class='dbcv-tc'>ước " + so(x.NhuCauUoc) + "</div>" : "") + "</td>"
                + "<td class='so'>" + (x.TaiPt == null ? "—" : so(x.TaiPt, 0) + "%") + "<div><span class='dbcv-nhan " + E(x.Muc) + "'>" + E(TEN_MUC[x.Muc] || "") + "</span></div></td>"
                + "<td class='so'>" + (x.DungHanPt == null ? "—" : so(x.DungHanPt, 0) + "%<div class='dbcv-tc'>" + E(x.XongTong) + " việc</div>") + "</td>"
                + "<td class='so'>" + (x.HeSo == null ? "—" : so(x.HeSo * 100, 0) + "%") + "</td>"
                + "<td><span class='dbcv-tc'>" + E(TEN_TC[x.TinCay] || "") + "</span></td><td class='dbcv-lydo'>" + E(x.LyDo) + "</td></tr>";
        }).join(""));
    }

    function veGoiY(d) {
        var gy = d.GoiY || [];
        $("#dbcvGoiYKhung").prop("hidden", !gy.length);
        $("#dbcvGoiY").html(gy.map(function (x) {
            return "<div class='dbcv-gy'><i class='fal fa-exchange'></i> Cân nhắc chuyển khoảng <b>" + so(x.GioCoTheChuyen, 0) + " giờ</b> việc từ <b>" + E(x.TuTen) + "</b> sang <b>" + E(x.SangTen) + "</b><span class='dbcv-lydo'>" + E(x.LyDo) + "</span></div>";
        }).join(""));
    }

    function nap() {
        var t = nhoDoc();
        $("#dbcvTuan button").removeClass("active").filter("[data-t='" + t + "']").addClass("active");
        $("#dbcvThe").html("<div class='dbcv-o'><small>Đang tính dự báo…</small></div>");
        api("dbcv-tong", { SoTuan: t }).then(function (d) {
            duLieu = d;
            veThe(d); veXuHuong(d); veNhuCau(d); veNguoi(d); veRuiRo(d); veLuong(d); veDuAn(d); veViec(d); veBangNguoi(d); veGoiY(d);
        }, function (m) {
            duLieu = null;
            $("#dbcvThe").html("<div class='dbcv-o do'><small>" + E(m) + "</small></div>");
            ["dbcvBdXuHuong", "dbcvBdNhuCau", "dbcvBdNguoi", "dbcvBdRuiRo", "dbcvBdLuong", "dbcvBdDuAn"].forEach(function (id) { rong(id); });
            $("#dbcvViec tbody, #dbcvNguoi tbody").html("<tr><td colspan='9' class='dbcv-rong'>Không có dữ liệu</td></tr>");
            $("#dbcvGoiYKhung").prop("hidden", true);
        });
    }

    function moCachTinh() {
        if (!duLieu && !$("#dbcv").length) return;
        var $n = $("<div class='dbcv-nen' role='dialog' aria-modal='true'><div class='dbcv-hop'><div class='dbcv-hop-dau'>Cách tính dự báo<button type='button' class='dbcv-dong' title='Đóng (Esc)'>✕</button></div><div class='dbcv-hop-than'></div></div></div>");
        $n.find(".dbcv-hop-than").html(
            "<p>" + E(duLieu ? duLieu.GiaiThich : "") + "</p>"
            + "<p><b>Điểm rủi ro (0–100)</b> cộng theo quy tắc, mỗi phần có lý do riêng: quá hạn +40 (thêm tối đa +20 theo số ngày), chậm so với thời gian đã qua tối đa +30, còn ≤ 7 ngày mà 7 ngày chưa ghi giờ +15, người thực hiện quá tải +10, tỷ lệ đúng hạn 6 tháng thấp tối đa +10, chưa có hạn +10. ≥ 70 nguy cơ cao, ≥ 40 cần theo dõi.</p>"
            + "<p><b>Độ tin cậy</b>: cao khi đủ 6/8 tuần có khai giờ và dao động thấp; thấp khi ít dữ liệu. Việc chưa có giờ dự kiến được <i>ước</i> theo trung vị giờ thực tế việc đã xong của chính người đó.</p>"
            + "<p>Chỉ đọc — không đổi giờ chuẩn, định mức, điểm KPI. Gợi ý phân bổ chỉ để tham khảo, việc chuyển người làm ở màn Phân việc.</p>");
        function dong() { $n.remove(); $(document).off("keydown.dbcv"); }
        $n.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".dbcv-dong", dong);
        $(document).on("keydown.dbcv", function (e) { if (e.key === "Escape") dong(); });
        $("body").append($n);
    }

    w.SBDuBaoCV = { nap: nap };
    $(function () {
        if (!$("#dbcv").length) return;
        $("#dbcvTuan").on("click", "button", function () { nhoGhi($(this).data("t")); nap(); });
        $("#dbcvTai").on("click", nap);
        $("#dbcvCach").on("click", moCachTinh);
        $("#dbcvLocRR").on("click", "button", function () { locRR = $(this).data("m") || ""; $(this).addClass("active").siblings().removeClass("active"); veViec(duLieu); });
        $("#dbcvViec").on("click", "tr.dbcv-mo", function () {
            var id = $(this).data("id"); if (!id) return;
            if (typeof showModal === "function") showModal("/QuanLyCongViec/ShowUpdatePopup?id=" + encodeURIComponent(id), "lx");
            else location.href = "/QuanLyCongViec/Index?moViec=" + encodeURIComponent(id);
        });
        nap();
    });
})(window, window.jQuery);
