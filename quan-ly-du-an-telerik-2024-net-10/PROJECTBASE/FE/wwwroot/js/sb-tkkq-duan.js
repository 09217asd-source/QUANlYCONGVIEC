/* 11/12/2026 khuya — Biểu đồ «Kết quả dự án» thiết kế lại (chủ dự án: «thiết kế lại biểu đồ», «quá nhiều dự án»).
   Trước: 80 cột chồng 12 tháng trên một trục, nhãn chữ trắng chồng nhau, không đọc được.
   Nay:
   - Dải số tóm tắt: tổng giờ · số dự án · dự án nhiều giờ nhất · tháng cao nhất.
   - «Theo dự án» (mặc định): thanh ngang Top 10 dự án nhiều giờ nhất, phần còn lại gộp «Khác (N dự án)»; chọn Top 10 / 20 / Tất cả
     (Tất cả → khung tự cuộn dọc). Bấm thanh → mở tab «Chi tiết» và tô dòng dự án đó.
   - «Theo tháng»: 12 cột tháng, chồng Top 5 dự án + «Khác», để xem nhịp làm việc trong năm.
   - Màu theo theme (--chart-1..8), số ghi ở cuối thanh, chú thích đầy đủ khi rê chuột.
   Dùng chung cho /ThongKeKetQuaCongViecDuan/Index và tab nhúng IndexTab (Quản lý dự án / Theo dõi dự án). Cần Chart.js đã nạp. */
(function () {
    "use strict";
    function mau(i) {
        var cs = getComputedStyle(document.documentElement);
        var v = (cs.getPropertyValue("--chart-" + ((i % 8) + 1)) || "").trim();
        return v || ["#4B69BD", "#8A70C1", "#50A0AE", "#354981", "#A6583F", "#64748B", "#AFBAD8", "#8E4096"][i % 8];
    }
    function mauChu() {
        var cs = getComputedStyle(document.documentElement);
        return (cs.getPropertyValue("--color-label") || cs.getPropertyValue("--text-color") || "").trim() || "#475569";
    }
    function so(v) { return (Math.round((+v || 0) * 10) / 10).toLocaleString("vi-VN"); }
    function esc(v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function cat(s, n) { s = String(s || "").trim(); return s.length > n ? s.slice(0, n - 1) + "…" : s; }
    function tenDa(d) { return (d.TenDuAn || "").trim() || d.MaDuAn || "(không tên)"; }

    // Ghi số ở cuối thanh (thay plugin datalabels chữ trắng chồng nhau)
    var soCuoiThanh = {
        id: "sbSoCuoiThanh",
        afterDatasetsDraw: function (chart) {
            var o = chart.options.plugins.sbSoCuoiThanh; if (!o || !o.bat) return;
            var ctx = chart.ctx, ngang = chart.options.indexAxis === "y";
            var tong = chart.data.labels.map(function (_, i) {
                return chart.data.datasets.reduce(function (s, ds, k) { return s + (chart.isDatasetVisible(k) ? (+ds.data[i] || 0) : 0); }, 0);
            });
            var cuoi = chart.data.datasets.length - 1; while (cuoi > 0 && !chart.isDatasetVisible(cuoi)) cuoi--;
            var meta = chart.getDatasetMeta(cuoi);
            ctx.save(); ctx.font = "600 12px system-ui, sans-serif"; ctx.fillStyle = mauChu();
            meta.data.forEach(function (el, i) {
                if (!tong[i]) return;
                var t = so(tong[i]) + " h";
                if (ngang) { ctx.textAlign = "left"; ctx.textBaseline = "middle"; ctx.fillText(t, el.x + 6, el.y); }
                else { ctx.textAlign = "center"; ctx.textBaseline = "bottom"; ctx.fillText(t, el.x, el.y - 4); }
            });
            ctx.restore();
        }
    };

    // CSS một lần (biến theme; nút ≥41px; khung biểu đồ cuộn dọc khi nhiều dự án; điện thoại xếp dọc)
    (function () {
        if (document.getElementById("sbTkdaCss")) return;
        var st = document.createElement("style"); st.id = "sbTkdaCss";
        st.textContent =
            ".tkda-cc{display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:8px 16px;margin:0 0 8px}" +
            ".tkda-so{display:flex;flex-wrap:wrap;gap:6px 18px;color:var(--color-label,#475569);font-size:14px}" +
            ".tkda-so b{color:var(--primary-color,#2d78ba);font-weight:700}" +
            ".tkda-nut{display:flex;flex-wrap:wrap;gap:8px}" +
            ".tkda-nut .btn{min-height:41px;min-width:max-content;color:var(--primary-color,#2d78ba);background:var(--bg-white,#fff)}" +
            ".tkda-cc .tkda-nut .btn.btn-light.active,.tkda-cc .tkda-nut .btn.btn-light.active:hover{background:var(--primary-color,#2d78ba)!important;color:#fff!important;border-color:var(--primary-color,#2d78ba)!important;box-shadow:none!important}" +
            ".chart-container.tkda-cuon{display:block!important;overflow-y:auto;overflow-x:hidden;flex:1 1 auto;min-height:0;width:100%}" +
            ".tkda-khung{position:relative;width:100%;height:100%;min-height:360px}" +
            ".tkda-khung canvas{max-height:none!important}" +
            "#tableBody tr.tkda-chon>td{background:color-mix(in srgb,var(--primary-color,#2d78ba) 12%,transparent)!important}" +
            ".tkda-nhiet{overflow:auto;max-height:100%}.tkda-bnhiet{width:100%;border-collapse:separate;border-spacing:2px;font-size:13px}.tkda-bnhiet th{position:sticky;top:0;background:var(--bg-body,#f8fafc);z-index:1;padding:6px;font-weight:700;white-space:nowrap}.tkda-bnhiet td{padding:5px 6px;border-radius:4px;white-space:nowrap}.tkda-bnhiet td.ten{max-width:320px;overflow:hidden;text-overflow:ellipsis}.tkda-bnhiet .so{text-align:right}.tkda-bnhiet .tkda-o0{color:#cbd5e1;text-align:center}.tkda-bnhiet tr[data-i]{cursor:pointer}.tkda-bnhiet tr[data-i]:hover td.ten{text-decoration:underline}.tkda-bnhiet tr.khac td{color:var(--color-label,#64748b);font-style:italic}" +
            "@media (max-width:767.98px){.tkda-cc{flex-direction:column;align-items:stretch}.tkda-nut .btn-group{display:flex;width:100%}.tkda-nut .btn-group .btn{flex:1 1 0}}";
        document.head.appendChild(st);
    })();

    var st = { data: [], kieu: "duan", top: 10, chart: null, opts: null };

    function veThanhCongCu(o) {
        var vung = o.vung; if (vung.querySelector(".tkda-cc")) return;
        var cc = document.createElement("div");
        cc.className = "tkda-cc";
        cc.innerHTML =
            '<div class="tkda-so"></div>' +
            '<div class="tkda-nut">' +
            '<div class="btn-group tkda-kieu" role="group" aria-label="Kiểu xem">' +
            '<button type="button" class="btn btn-light border" data-kieu="duan"><i class="fas fa-bars"></i> Theo dự án</button>' +
            '<button type="button" class="btn btn-light border" data-kieu="thang"><i class="fas fa-chart-bar"></i> Theo tháng</button>' +
            '<button type="button" class="btn btn-light border" data-kieu="tytrong"><i class="fas fa-chart-pie"></i> Tỷ trọng</button>' +
            '<button type="button" class="btn btn-light border" data-kieu="nhiet"><i class="fas fa-th"></i> Bảng nhiệt</button>' +
            '</div>' +
            '<div class="btn-group tkda-top" role="group" aria-label="Số dự án">' +
            '<button type="button" class="btn btn-light border" data-top="10">Top 10</button>' +
            '<button type="button" class="btn btn-light border" data-top="20">Top 20</button>' +
            '<button type="button" class="btn btn-light border" data-top="0">Tất cả</button>' +
            '</div></div>';
        vung.insertBefore(cc, vung.firstChild);
        cc.addEventListener("click", function (e) {
            var b = e.target.closest("button"); if (!b) return;
            if (b.dataset.kieu) st.kieu = b.dataset.kieu;
            if (b.dataset.top != null) st.top = +b.dataset.top;
            ve();
        });
    }

    function capNhatNut() {
        var cc = st.opts.vung.querySelector(".tkda-cc"); if (!cc) return;
        // nút đang chọn: tô nền màu chính bằng style nội tuyến (CSS chung của theme đè .btn-light.active)
        function to(b, on) {
            b.classList.toggle("active", on); b.setAttribute("aria-pressed", on);
            ["background-color", "color", "border-color"].forEach(function (k) { b.style.removeProperty(k); });
            if (on) { var pc = getComputedStyle(document.documentElement).getPropertyValue("--primary-color").trim() || "#2d78ba";
                b.style.setProperty("background-color", pc, "important"); b.style.setProperty("color", "#fff", "important"); b.style.setProperty("border-color", pc, "important"); }
        }
        cc.querySelectorAll("[data-kieu]").forEach(function (b) { to(b, b.dataset.kieu === st.kieu); });
        cc.querySelectorAll("[data-top]").forEach(function (b) { to(b, +b.dataset.top === st.top); });
        var gTop = cc.querySelector(".tkda-top"); gTop.style.display = (st.kieu === "duan" || st.kieu === "nhiet") ? "" : "none";
        var ds = st.data, tong = ds.reduce(function (s, d) { return s + (+d.TongSoGioNam || 0); }, 0);
        var thang = [], tMax = 0; for (var m = 1; m <= 12; m++) { thang[m] = ds.reduce(function (s, d) { return s + (+d["Thang" + m] || 0); }, 0); if (thang[m] > thang[tMax || 1] || !tMax) tMax = m; }
        var dau = ds[0];
        cc.querySelector(".tkda-so").innerHTML =
            '<span title="Tổng giờ công việc cấp lá của mọi dự án trong năm"><b>' + so(tong) + '</b> giờ</span>' +
            '<span><b>' + ds.length + '</b> dự án</span>' +
            (dau ? '<span title="' + esc(tenDa(dau)) + '">Nhiều nhất: <b>' + esc(cat(dau.MaDuAn || tenDa(dau), 24)) + '</b> · ' + so(dau.TongSoGioNam) + ' h (' + (tong ? Math.round(dau.TongSoGioNam * 100 / tong) : 0) + '%)</span>' : '') +
            (tMax && thang[tMax] ? '<span>Tháng cao nhất: <b>T' + tMax + '</b> · ' + so(thang[tMax]) + ' h</span>' : '');
    }

    function ve() {
        var o = st.opts, cv = document.getElementById(o.canvasId); if (!cv) return;
        capNhatNut();
        if (st.chart) { st.chart.destroy(); st.chart = null; }
        if (window.myChart instanceof Chart) { try { window.myChart.destroy(); } catch (e) { } window.myChart = null; }
        var ds = st.data.slice().sort(function (a, b) { return (b.TongSoGioNam || 0) - (a.TongSoGioNam || 0); });
        var hop = cv.parentNode;   // khung bọc canvas (cuộn dọc khi nhiều dự án)
        var cfg;
        var nhietEl = hop.querySelector(".tkda-nhiet");
        if (nhietEl) nhietEl.remove();
        if (st.kieu === "nhiet") {
            // Bảng nhiệt: dự án × tháng, ô đậm theo số giờ — đọc được cả khi rất nhiều dự án
            cv.style.display = "none"; hop.style.height = "auto"; hop.style.minHeight = "360px";
            var nN = st.top > 0 ? st.top : ds.length, hienN = ds.slice(0, nN), conN = ds.slice(nN);
            var max = 0; hienN.forEach(function (d) { for (var m = 1; m <= 12; m++) max = Math.max(max, +d["Thang" + m] || 0); });
            var nen = mau(0);
            var o2 = function (v) {
                v = +v || 0; if (!v) return '<td class="so tkda-o0">·</td>';
                var a = 0.12 + 0.88 * Math.sqrt(Math.min(1, v / (max || 1)));   // căn bậc hai để số nhỏ vẫn thấy màu
                return '<td class="so" style="background:color-mix(in srgb,' + nen + ' ' + Math.round(a * 100) + '%,transparent);color:' + (a > 0.55 ? '#fff' : 'inherit') + '" title="' + so(v) + ' h">' + so(v) + '</td>';
            };
            var h = '<table class="tkda-bnhiet"><thead><tr><th>#</th><th>Dự án</th>' +
                Array.from({ length: 12 }, function (_, k) { return '<th class="so">T' + (k + 1) + '</th>'; }).join("") + '<th class="so">Cả năm</th></tr></thead><tbody>' +
                hienN.map(function (d, i) {
                    var r = '<tr data-i="' + i + '"><td>' + (i + 1) + '</td><td class="ten" title="' + esc(tenDa(d)) + '"><b>' + esc(d.MaDuAn || "") + '</b> ' + esc(cat(tenDa(d), 40)) + '</td>';
                    for (var m = 1; m <= 12; m++) r += o2(d["Thang" + m]);
                    return r + '<td class="so"><b>' + so(d.TongSoGioNam) + '</b></td></tr>';
                }).join("") +
                (conN.length ? '<tr class="khac"><td></td><td>Khác (' + conN.length + ' dự án)</td>' + Array.from({ length: 12 }, function (_, k) { return '<td class="so">' + so(conN.reduce(function (s2, d) { return s2 + (+d["Thang" + (k + 1)] || 0); }, 0)) + '</td>'; }).join("") +
                    '<td class="so"><b>' + so(conN.reduce(function (s2, d) { return s2 + (+d.TongSoGioNam || 0); }, 0)) + '</b></td></tr>' : "") +
                '</tbody></table>';
            var div = document.createElement("div"); div.className = "tkda-nhiet"; div.innerHTML = h; hop.appendChild(div);
            div.addEventListener("click", function (e) { var tr = e.target.closest("tr[data-i]"); if (tr && o.moChiTiet) o.moChiTiet(hienN[+tr.dataset.i]); });
            return;
        }
        if (st.kieu === "tytrong") {
            var t8 = ds.slice(0, 8), k8 = ds.slice(8);
            var nhanT = t8.map(function (d) { return cat(d.MaDuAn || tenDa(d), 26); }), gtT = t8.map(function (d) { return +d.TongSoGioNam || 0; });
            if (k8.length) { nhanT.push("Khác (" + k8.length + " dự án)"); gtT.push(k8.reduce(function (s2, d) { return s2 + (+d.TongSoGioNam || 0); }, 0)); }
            var tongT = gtT.reduce(function (a, b) { return a + b; }, 0);
            hop.style.height = "100%"; hop.style.minHeight = "360px";
            cfg = {
                type: "doughnut",
                data: { labels: nhanT, datasets: [{ data: gtT, backgroundColor: gtT.map(function (_, i) { return i < t8.length ? mau(i) : "#CBD5E1"; }), borderWidth: 2, borderColor: "#fff", sbGiuMau: true }] },
                options: {
                    responsive: true, maintainAspectRatio: false, cutout: "58%",
                    onClick: function (e, el) { if (el.length && el[0].index < t8.length && o.moChiTiet) o.moChiTiet(t8[el[0].index]); },
                    plugins: {
                        legend: { position: "right", labels: { boxWidth: 12, boxHeight: 12, usePointStyle: true,
                            generateLabels: function (ch) { var dd = ch.data.datasets[0]; return ch.data.labels.map(function (l, i) { return { text: l + "  " + (tongT ? Math.round(dd.data[i] * 100 / tongT) : 0) + "%", fillStyle: dd.backgroundColor[i], strokeStyle: dd.backgroundColor[i], pointStyle: "circle", hidden: !ch.getDataVisibility(i), index: i }; }); } } },
                        tooltip: { callbacks: { label: function (c) { return " " + so(c.raw) + " h · " + (tongT ? Math.round(c.raw * 100 / tongT) : 0) + "%"; } } }
                    }
                }
            };
        } else if (st.kieu === "thang") {
            var top5 = ds.slice(0, 5), khac = ds.slice(5);
            var sets = top5.map(function (d, i) {
                return { label: cat(d.MaDuAn || tenDa(d), 22), tenDu: tenDa(d), backgroundColor: mau(i), borderRadius: 3, stack: "s",
                         data: Array.from({ length: 12 }, function (_, k) { return +d["Thang" + (k + 1)] || 0; }) };
            });
            if (khac.length) sets.push({ label: "Khác (" + khac.length + " dự án)", tenDu: "Khác", backgroundColor: mau(5), borderRadius: 3, stack: "s",
                data: Array.from({ length: 12 }, function (_, k) { return khac.reduce(function (s, d) { return s + (+d["Thang" + (k + 1)] || 0); }, 0); }) });
            hop.style.height = "100%"; hop.style.minHeight = "360px";
            cfg = {
                type: "bar",
                data: { labels: Array.from({ length: 12 }, function (_, k) { return "T" + (k + 1); }), datasets: sets },
                options: {
                    responsive: true, maintainAspectRatio: false,
                    scales: { x: { stacked: true, grid: { display: false } }, y: { stacked: true, beginAtZero: true, grid: { color: "rgba(148,163,184,.2)" }, ticks: { callback: function (v) { return so(v); } } } },
                    plugins: {
                        legend: { position: "bottom", labels: { boxWidth: 12, boxHeight: 12, usePointStyle: true } },
                        tooltip: { callbacks: { title: function (it) { return "Tháng " + (it[0].dataIndex + 1); }, label: function (c) { return (c.dataset.tenDu || c.dataset.label) + ": " + so(c.raw) + " h"; } } },
                        sbSoCuoiThanh: { bat: true }
                    }
                },
                plugins: [soCuoiThanh]
            };
        } else {
            var n = st.top > 0 ? st.top : ds.length;
            var hien = ds.slice(0, n), con = ds.slice(n);
            var nhan = hien.map(function (d) { return cat(d.MaDuAn ? d.MaDuAn + " · " + tenDa(d) : tenDa(d), 42); });
            var gt = hien.map(function (d) { return +d.TongSoGioNam || 0; });
            var mauThanh = hien.map(function () { return mau(0); });
            if (con.length) {
                nhan.push("Khác (" + con.length + " dự án)");
                gt.push(con.reduce(function (s, d) { return s + (+d.TongSoGioNam || 0); }, 0));
                mauThanh.push(mau(5));
            }
            // cao theo số thanh: 30px/thanh, tối thiểu lấp khung; nhiều thì khung cuộn dọc
            var cao = Math.max(nhan.length * 30 + 40, 360);
            hop.style.minHeight = cao + "px"; hop.style.height = cao + "px";
            cfg = {
                type: "bar",
                data: { labels: nhan, datasets: [{ label: "Giờ công", data: gt, backgroundColor: mauThanh, borderRadius: 4, barThickness: 18, maxBarThickness: 22 }] },
                options: {
                    indexAxis: "y", responsive: true, maintainAspectRatio: false,
                    layout: { padding: { right: 64 } },
                    scales: {
                        x: { beginAtZero: true, grid: { color: "rgba(148,163,184,.2)" }, ticks: { callback: function (v) { return so(v); } } },
                        y: { grid: { display: false }, ticks: { autoSkip: false, font: { size: 12 } } }
                    },
                    onHover: function (e, el) { e.native && (e.native.target.style.cursor = el.length ? "pointer" : "default"); },
                    onClick: function (e, el) {
                        if (!el.length) return; var i = el[0].index; if (i >= hien.length) { st.top = 0; ve(); return; }
                        o.moChiTiet && o.moChiTiet(hien[i]);
                    },
                    plugins: {
                        legend: { display: false },
                        tooltip: { callbacks: {
                            title: function (it) { var i = it[0].dataIndex; return i < hien.length ? tenDa(hien[i]) : it[0].label; },
                            label: function (c) {
                                var i = c.dataIndex; if (i >= hien.length) return so(c.raw) + " h — bấm để xem tất cả";
                                var d = hien[i], dong = [so(d.TongSoGioNam) + " h · " + (d.SoLuongNhanVien || 0) + " người"];
                                if (d.NguoiThucHien) dong.push("Nhiều giờ nhất: " + d.NguoiThucHien + " (" + so(d.TongGioNguoiMax) + " h)");
                                var thang = []; for (var m = 1; m <= 12; m++) if (+d["Thang" + m]) thang.push("T" + m + ": " + so(d["Thang" + m]));
                                if (thang.length) dong.push(thang.join(" · "));
                                dong.push("Bấm để xem chi tiết");
                                return dong;
                            } } },
                        sbSoCuoiThanh: { bat: true }
                    }
                },
                plugins: [soCuoiThanh]
            };
        }
        cv.style.display = "block";
        st.chart = new Chart(cv.getContext("2d"), cfg);
        window.myChart = st.chart;
    }

    window.SBTkkqDuAn = {
        // o: { canvasId, vung (phần tử chứa thanh công cụ + khung biểu đồ), moChiTiet(dong) }
        ve: function (data, o) {
            st.opts = o; st.data = Array.isArray(data) ? data : [];
            veThanhCongCu(o);
            var cc = o.vung.querySelector(".tkda-cc"); if (cc) cc.style.display = "";
            ve();
        },
        // 12/12: năm rỗng / lỗi tải — xoá hết số + biểu đồ + bảng nhiệt của năm trước, ẩn thanh chọn kiểu (không giữ dữ liệu cũ)
        xoa: function () {
            if (st.chart) { st.chart.destroy(); st.chart = null; }
            st.data = [];
            if (!st.opts) return;
            var cc = st.opts.vung.querySelector(".tkda-cc");
            if (cc) { cc.querySelector(".tkda-so").innerHTML = ""; cc.style.display = "none"; }
            st.opts.vung.querySelectorAll(".tkda-nhiet").forEach(function (x) { x.remove(); });
        }
    };
})();
