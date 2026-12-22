/* 12/12/2026 — ĐỢT 1 «BẢNG GIỜ CÔNG TUẦN + ĐỐI SOÁT CHẤM CÔNG» (chỉ đọc, kiểu timesheet công ty lớn)
   Báo cáo: DOCUMENTS/DuAn/RaSoat_CongViec_BoChuan_ChamCong_12-12.md · SQL: DOCUMENTS/DuAn/bang_gio_tuan_doisoat_12-12.sql (dbo.sp_CV_BangGioTuan)
   Nguyên tắc chủ dự án: LINH HOẠT giờ công, KHÔNG siết nhân viên — chỉ GỢI Ý (màu trung tính), xét theo tuần / tháng; dòng > 8 giờ, nhập trễ không phải lỗi.
   Phạm vi theo quyền sẵn có (SQL kiểm): mỗi người thấy của mình · người quản lý thấy cấp dưới · ceo / Quản lý chấm công / Lương thấy toàn công ty.
   Dùng: SBBangGioTuan.mo(khung)   — gắn ở Trang chủ › «Công của tôi» (XuLyCongViec/Index). Gọi /ChamCongNhanVien/ChamNhanhApi/bgt-ds | bgt-ct. */
(function (w, $) {
    "use strict";
    if (!$ || w.SBBangGioTuan) return;
    var API = "/ChamCongNhanVien/ChamNhanhApi/";
    function api(l, d) {
        return $.ajax({ url: API + l, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function () { return $.Deferred().reject("Không kết nối được máy chủ."); });
    }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    var p2 = function (n) { return ("0" + n).slice(-2); }, iso = function (d) { return d.getFullYear() + "-" + p2(d.getMonth() + 1) + "-" + p2(d.getDate()); };
    var g = function (n) { n = Number(n || 0); return (Math.round(n * 10) / 10).toLocaleString("vi-VN"); };
    var dm = function (s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) : ""; };
    var THU = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"];
    var NOI = { VP: "Văn phòng", DA: "Dự án / QR", WFH: "Từ xa", CT: "Công tác" };
    var bo = function (v) { return (w.sbBoDau ? w.sbBoDau(String(v || "")) : String(v || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d")).trim(); };

    function css() {
        if (document.getElementById("sbBgtCss")) return;
        var s = document.createElement("style"); s.id = "sbBgtCss";
        s.textContent =
            ".bgt{display:flex;flex-direction:column;gap:12px}" +
            ".bgt-dau{display:flex;flex-wrap:wrap;align-items:center;gap:8px}" +
            ".bgt-dau h3{margin:0 8px 0 0;font-size:16px;font-weight:700;color:var(--text-title-color,#1f2937);line-height:41px}" +
            ".bgt-dau .bgt-pv{font-size:12.5px;color:var(--text-muted-color,#6b7280)}" +
            ".bgt-ky{display:inline-flex;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);overflow:auto;max-width:100%}" +
            ".bgt-ky button{min-height:41px;min-width:max-content;padding:0 12px;border:0;background:var(--color-white,#fff);color:var(--text-color,#374151);font-size:13px}" +
            ".bgt-ky button+button{border-left:1px solid var(--border-color-grid,#e5e9ef)}" +
            ".bgt-ky button.on{background:var(--primary-color);color:#fff;font-weight:600}" +
            ".bgt-dau input[type=date],.bgt-dau input[type=search]{min-height:41px;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);padding:0 10px;font-size:13px;background:var(--color-white,#fff);color:var(--text-color,#374151)}" +
            ".bgt-dau input[type=search]{min-width:200px;flex:1 1 200px;max-width:320px}" +
            ".bgt-dau label.bgt-chk{display:inline-flex;align-items:center;gap:6px;min-height:41px;font-size:13px;color:var(--text-color,#374151);cursor:pointer}" +
            ".bgt-ghichu{font-size:12.5px;color:var(--text-muted-color,#6b7280);line-height:1.5}" +
            ".bgt-khung{border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-khung,10px);overflow:auto;background:var(--color-white,#fff);min-height:413px}" +
            ".bgt-bang{border-collapse:separate;border-spacing:0;width:max-content;min-width:100%;font-size:13px}" +
            ".bgt-bang th,.bgt-bang td{padding:8px 10px;border-bottom:1px solid var(--border-color-grid,#eef1f5);white-space:nowrap;text-align:right}" +
            ".bgt-bang thead th{position:sticky;top:0;background:var(--bg-table-header,#f7f9fc);color:var(--text-title-color,#1f2937);font-weight:600;z-index:2}" +
            ".bgt-bang th:first-child,.bgt-bang td:first-child{position:sticky;left:0;text-align:left;background:var(--color-white,#fff);z-index:1;min-width:200px}" +
            ".bgt-bang thead th:first-child{z-index:3;background:var(--bg-table-header,#f7f9fc)}" +
            ".bgt-bang td.o{cursor:pointer;min-width:92px}.bgt-bang td.o:hover,.bgt-bang td.o:focus{background:var(--primary-color-light,rgba(0,0,0,.04));outline:none}" +
            ".bgt-bang td.o b{display:block;font-weight:600;color:var(--text-color,#374151)}.bgt-bang td.o small{display:block;font-size:12px;color:var(--text-muted-color,#6b7280)}" +
            ".bgt-bang td.o.goiy b::after{content:'';display:inline-block;width:7px;height:7px;border-radius:50%;background:var(--warning-color,#d97706);margin-left:5px;vertical-align:middle;opacity:.75}" +
            ".bgt-ten b{display:block;font-weight:600;color:var(--text-title-color,#1f2937)}.bgt-ten small{display:block;font-size:12px;color:var(--text-muted-color,#6b7280)}" +
            ".bgt-nhan{display:inline-block;font-size:12px;line-height:20px;padding:0 8px;border-radius:999px;margin-left:6px;background:var(--bg-table-header,#f1f4f8);color:var(--text-muted-color,#6b7280);font-weight:500}" +
            ".bgt-nhan.lon{background:rgba(217,119,6,.12);color:var(--warning-color,#b45309)}" +
            ".bgt-khung.mot{min-height:0}.bgt-khung.mot .bgt-bang td:first-child,.bgt-khung.mot .bgt-bang th:first-child{min-width:110px}.bgt-rong{display:flex;align-items:center;justify-content:center;min-height:413px;color:var(--text-muted-color,#6b7280);font-size:14px}" +
            ".bgt-ct{border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-khung,10px);background:var(--color-white,#fff);padding:12px 14px}" +
            ".bgt-ct-dau{display:flex;align-items:center;gap:8px;margin-bottom:8px}.bgt-ct-dau h4{margin:0;font-size:14.5px;font-weight:700;flex:1;color:var(--text-title-color,#1f2937)}" +
            ".bgt-ct-dau button{min-height:41px;min-width:41px;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--text-color,#374151)}" +
            ".bgt-ngay{border-top:1px solid var(--border-color-grid,#eef1f5);padding:8px 0;display:grid;grid-template-columns:120px 1fr;gap:10px}" +
            ".bgt-ngay .n b{display:block}.bgt-ngay .n small{display:block;font-size:12px;color:var(--text-muted-color,#6b7280)}" +
            ".bgt-ngay.nghi .n b{color:var(--text-muted-color,#6b7280)}" +
            ".bgt-dong{display:flex;gap:8px;align-items:baseline;font-size:13px;line-height:1.5}.bgt-dong .gio{min-width:52px;text-align:right;font-weight:600}" +
            ".bgt-dong .ten{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis}.bgt-dong a{color:var(--primary-color)}" +
            ".bgt-goiy{font-size:12.5px;color:var(--text-muted-color,#6b7280);margin-top:2px}.bgt-goiy i{color:var(--warning-color,#d97706);opacity:.8;margin-right:4px}" +
            "@media (max-width:767.98px){.bgt-ngay{grid-template-columns:1fr}.bgt-dau input[type=search]{max-width:none}}";
        document.head.appendChild(s);
    }

    function mo(host) {
        host = $(host)[0]; if (!host) return; css();
        var hn = new Date(); hn.setHours(0, 0, 0, 0);
        var dauTuan = function (d) { var a = new Date(d); a.setDate(a.getDate() - ((a.getDay() + 6) % 7)); return a; };
        var KY = {
            tuan: function () { return [iso(dauTuan(hn)), iso(hn)]; },
            t4: function () { var a = dauTuan(hn); a.setDate(a.getDate() - 21); return [iso(a), iso(hn)]; },
            thang: function () { return [iso(new Date(hn.getFullYear(), hn.getMonth(), 1)), iso(hn)]; },
            thangtruoc: function () { return [iso(new Date(hn.getFullYear(), hn.getMonth() - 1, 1)), iso(new Date(hn.getFullYear(), hn.getMonth(), 0))]; },
            q: function () { return [iso(new Date(hn.getFullYear(), hn.getMonth() - 2, 1)), iso(hn)]; }
        };
        var TEN = [["tuan", "Tuần này"], ["t4", "4 tuần"], ["thang", "Tháng này"], ["thangtruoc", "Tháng trước"], ["q", "3 tháng"]];
        var st = { ky: "t4", tu: KY.t4()[0], den: KY.t4()[1], tim: "", goiy: false, caNguoi: false, d: null, ct: null };

        function nhanThang(n) {
            var lon = (n.Thangs || []).filter(function (m) { return m.Muc === "LON"; }).map(function (m) { return m.Thang.slice(5) + "/" + m.Thang.slice(0, 4); });
            var gy = (n.Thangs || []).some(function (m) { return m.Muc === "GOIY"; });
            return (lon.length ? "<span class='bgt-nhan lon' title='Tổng giờ khai trong tháng lệch nhiều so với giờ có mặt, hoặc nhiều ngày khai giờ chưa có chấm công / QR / đơn. Trưởng phòng xem cùng người làm — không trừ điểm.'>Nên xem cùng trưởng phòng · " + esc(lon.join(", ")) + "</span>" : "") +
                (!lon.length && gy ? "<span class='bgt-nhan'>Có gợi ý xem lại</span>" : "");
        }
        function ve() {
            var d = st.d;
            var ky = "<div class='bgt-ky' role='tablist'>" + TEN.map(function (k) { return "<button type='button' role='tab' data-ky='" + k[0] + "' class='" + (st.ky === k[0] ? "on" : "") + "' aria-selected='" + (st.ky === k[0]) + "'>" + k[1] + "</button>"; }).join("") + "</div>";
            var nhieu = d && d.PhamVi !== "CANHAN";
            var anChuaKhai = function (n) { return nhieu && !st.caNguoi && !(n.Khai > 0) && n.TkId !== d.TkToi; };
            var soAn = (d && d.Nguoi || []).filter(anChuaKhai).length;
            var dau = "<div class='bgt-dau'><h3><i class='fas fa-business-time' aria-hidden='true'></i> Bảng giờ công tuần</h3>" + ky +
                "<input type='date' class='bgt-tu' value='" + st.tu + "' min='2024-01-01' aria-label='Từ ngày'><input type='date' class='bgt-den' value='" + st.den + "' aria-label='Đến ngày'>" +
                (nhieu ? "<input type='search' class='bgt-tim' placeholder='Tìm người, phòng ban…' value='" + esc(st.tim) + "' aria-label='Tìm người'>" : "") +
                "<label class='bgt-chk'><input type='checkbox' class='bgt-goiy'" + (st.goiy ? " checked" : "") + "> Chỉ tuần có gợi ý</label>" +
                (nhieu ? "<label class='bgt-chk'><input type='checkbox' class='bgt-canguoi'" + (st.caNguoi ? " checked" : "") + "> Cả người chưa khai giờ" + (soAn ? " (" + soAn + ")" : "") + "</label>" : "") +
                (d ? "<span class='bgt-pv'>" + ({ TOANCTY: "Toàn công ty", CAPDUOI: "Bạn và người bạn quản lý", CANHAN: "Của bạn" }[d.PhamVi] || "") + "</span>" : "") + "</div>";
            var ghichu = "<div class='bgt-ghichu'>Giờ khai lấy từ các dòng giờ đã nhập trong công việc (không nhập lại). Giờ có mặt = chấm công / máy chấm công (trừ " + g(d && d.CauHinh ? d.CauHinh.NghiTrua : 1) + " giờ nghỉ trưa) hoặc chấm công dự án / QR. " +
                "Ngày từ xa / công tác / thiếu giờ ra không so. Đây chỉ là <b>gợi ý để tự xem lại</b> — bạn có thể sửa giờ trong công việc bất cứ lúc nào khi tháng chưa chốt; không ảnh hưởng điểm hay lương.</div>";
            if (!d) { host.innerHTML = "<div class='bgt'>" + dau + "<div class='bgt-khung'><div class='bgt-rong'>Đang tải…</div></div></div>"; gan(); return; }
            var tuans = (d.Tuan || []).map(function (x) { return x.Tuan; });
            var tim = bo(st.tim);
            var ds = (d.Nguoi || []).filter(function (n) {
                if (tim && bo(n.HoTen + " " + (n.PhongBan || "") + " " + n.UserName).indexOf(tim) < 0) return false;
                if (st.goiy && !(n.Tuans || []).some(function (t) { return t.Muc; })) return false;
                if (anChuaKhai(n)) return false;   // người chưa khai giờ (hiện trường chỉ chấm công dự án / QR) ẩn mặc định
                return true;
            });
            // thẻ tóm tắt (SBTomTat chuẩn): giờ khai · giờ có mặt · tuần có gợi ý · người nên xem cùng trưởng phòng (chỉ khi xem nhiều người)
            var tongKhai = 0, tongCm = 0, tuanGy = 0, lon = 0, gop = 0;
            ds.forEach(function (n) { tongKhai += n.Khai || 0; tongCm += n.CoMat || 0; gop += n.Gop || 0; if (n.ThangLon) lon++; (n.Tuans || []).forEach(function (t) { if (t.Muc) tuanGy++; }); });
            var veTuan = function (t) { var a = new Date(t + "T00:00:00"), b = new Date(a); b.setDate(b.getDate() + 6); return dm(t) + "–" + dm(iso(b)); };
            // một người (của bạn): mỗi tuần một hàng — đọc dọc, hợp điện thoại
            var bang1 = function (n) {
                var mp = {}; (n.Tuans || []).forEach(function (t) { mp[t.Tuan] = t; });
                return "<table class='bgt-bang'><thead><tr><th scope='col'>Tuần</th><th scope='col'>Giờ khai</th><th scope='col'>Có mặt</th><th scope='col'>Gợi ý</th></tr></thead><tbody>" +
                    tuans.slice().reverse().filter(function (t) { return !st.goiy || (mp[t] && mp[t].Muc); }).map(function (t) {
                        var x = mp[t] || {}, gy = [];
                        if (x.Gop) gy.push(g(x.Gop) + "h ghi gộp"); if (x.KhongCC) gy.push(x.KhongCC + " ngày chưa thấy chấm công"); if (x.Chenh > (d.CauHinh ? d.CauHinh.DungSaiTuan : 4)) gy.push("khai cao hơn có mặt " + g(x.Chenh) + "h"); if (x.OtNghiKhongCC) gy.push("OT ngày nghỉ");
                        return "<tr><td class='o' tabindex='0' role='button' data-tk='" + esc(n.TkId) + "' data-tuan='" + t + "'><b>" + veTuan(t) + "</b></td><td class='o" + (x.Muc ? " goiy" : "") + "' data-tk='" + esc(n.TkId) + "' data-tuan='" + t + "'><b>" + g(x.Khai) + "</b>" + (x.OT ? "<small>OT " + g(x.OT) + "</small>" : "") + "</td>" +
                            "<td>" + (x.CoMat ? g(x.CoMat) + "h" : "") + "<small style='display:block;font-size:12px;color:var(--text-muted-color,#6b7280)'>" + (x.NgayCoMat ? x.NgayCoMat + " ngày" : "") + (x.NgayNgoai ? " · " + x.NgayNgoai + " từ xa / CT" : "") + "</small></td>" +
                            "<td style='text-align:left;white-space:normal;min-width:160px;font-size:12.5px;color:var(--text-muted-color,#6b7280)'>" + esc(gy.join(" · ")) + "</td></tr>";
                    }).join("") + "</tbody></table>";
            };
            var bang = !ds.length ? "<div class='bgt-rong'>Không có dữ liệu trong kỳ này.</div>" : !nhieu ? bang1(ds[0]) :
                "<table class='bgt-bang'><thead><tr><th scope='col'>" + (nhieu ? "Người" : "Tuần") + "</th><th scope='col'>Tổng khai</th>" +
                tuans.map(function (t) { return "<th scope='col'>" + veTuan(t) + "</th>"; }).join("") + "</tr></thead><tbody>" +
                ds.map(function (n) {
                    var mp = {}; (n.Tuans || []).forEach(function (t) { mp[t.Tuan] = t; });
                    return "<tr><td class='bgt-ten'><b>" + esc(n.HoTen || n.UserName) + nhanThang(n) + "</b><small>" + esc(n.PhongBan || "") + "</small></td>" +
                        "<td><b>" + g(n.Khai) + "</b><small style='display:block;font-size:12px;color:var(--text-muted-color,#6b7280)'>" + (n.CoMat ? "có mặt " + g(n.CoMat) : "") + "</small></td>" +
                        tuans.map(function (t) {
                            var x = mp[t];
                            if (!x) return "<td class='o' tabindex='0' data-tk='" + esc(n.TkId) + "' data-tuan='" + t + "'><small>—</small></td>";
                            var tip = "Khai " + g(x.Khai) + " giờ" + (x.OT ? " (OT " + g(x.OT) + ")" : "") + " · có mặt đo được " + g(x.CoMat) + " giờ / " + x.NgayCoMat + " ngày" +
                                (x.NgayNgoai ? " · " + x.NgayNgoai + " ngày từ xa / công tác" : "") + (x.NgayNghi ? " · " + x.NgayNghi + " ngày nghỉ phép" : "") +
                                (x.Gop ? " · " + g(x.Gop) + " giờ ghi gộp nhiều ngày" : "") + (x.KhongCC ? " · " + x.KhongCC + " ngày khai giờ chưa thấy chấm công" : "");
                            return "<td class='o" + (x.Muc ? " goiy" : "") + "' tabindex='0' role='button' title='" + esc(tip) + "' data-tk='" + esc(n.TkId) + "' data-tuan='" + t + "'><b>" + g(x.Khai) + "</b><small>" +
                                (x.CoMat ? "có mặt " + g(x.CoMat) : x.NgayNgoai ? "từ xa / CT" : x.NgayCoMat ? x.NgayCoMat + " ngày" : "") + "</small></td>";
                        }).join("") + "</tr>";
                }).join("") + "</tbody></table>";
            host.innerHTML = "<div class='bgt'>" + dau + "<div class='bgt-tt'></div>" + ghichu + "<div class='bgt-khung" + (nhieu ? "" : " mot") + "' data-no-min>" + bang + "</div><div class='bgt-ctk'></div></div>";
            if (w.SBTomTat) w.SBTomTat.ve($(host).find(".bgt-tt"), [
                { so: g(tongKhai), nhan: "giờ đã khai", icon: "clock", anKhi0: false },
                { so: g(tongCm), nhan: "giờ có mặt đo được", icon: "door-open", anKhi0: false },
                { so: g(gop), nhan: "giờ ghi gộp nhiều ngày", icon: "layer-group", title: "Dòng giờ trên " + g(d.CauHinh && d.CauHinh.GioDongGop) + " giờ — có thể chia theo ngày cho dễ đối chiếu (không bắt buộc)" },
                { so: tuanGy, nhan: "tuần có gợi ý", icon: "lightbulb", onClick: function () { st.goiy = true; ve(); } },
                nhieu ? { so: lon, nhan: "người nên xem cùng trưởng phòng", icon: "user-check", muc: lon ? "warn" : "", title: "Lệch lớn và lặp lại trong tháng (ngưỡng ở Cấu hình chung)" } : null
            ], { sau: false });
            gan();
            if (st.ct) veCt();
        }
        function veCt() {
            var k = $(host).find(".bgt-ctk")[0]; if (!k) return;
            var c = st.ct; if (!c) { k.innerHTML = ""; return; }
            if (!c.d) { k.innerHTML = "<div class='bgt-ct'><div class='bgt-rong' style='min-height:120px'>Đang tải…</div></div>"; return; }
            var d = c.d, url = function (id) { return "/QuanLyCongViec/ShowViewPopup?id=" + encodeURIComponent(id); };
            k.innerHTML = "<div class='bgt-ct' role='region' aria-label='Chi tiết tuần'><div class='bgt-ct-dau'><h4>" + esc(d.HoTen || "") + " · tuần " + dm(d.TuNgay) + "–" + dm(d.DenNgay) + "</h4>" +
                "<button type='button' class='bgt-ct-x' aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
                (d.Ngay || []).map(function (n) {
                    var dd = new Date(n.Ngay + "T00:00:00"), nghi = n.HeSo === 0;
                    var gy = [];
                    if (n.Gop) gy.push("Có dòng ghi gộp " + g(n.Gop) + " giờ — có thể chia theo ngày");
                    if (n.KhongCC) gy.push("Có khai giờ nhưng chưa thấy chấm công / QR / đơn ngày này — nếu đi công tác hoặc làm từ xa có thể bổ sung đơn");
                    if (n.Chenh != null && n.Chenh > (st.d.CauHinh ? st.d.CauHinh.DungSaiTuan : 4)) gy.push("Giờ khai cao hơn giờ có mặt " + g(n.Chenh) + " giờ — kiểm lại ngày ghi giờ");
                    if (n.OtNghiKhongCC) gy.push("OT ngày nghỉ chưa thấy chấm công");
                    return "<div class='bgt-ngay" + (nghi ? " nghi" : "") + "'><div class='n'><b>" + THU[dd.getDay()] + " " + dm(n.Ngay) + "</b><small>" +
                        (nghi ? esc(n.TenNghi || "Ngày nghỉ") : "") + (n.Nghi ? " Nghỉ phép" : "") + (n.Noi ? " " + esc(NOI[n.Noi] || n.Noi) : "") +
                        (n.Vao ? " · " + esc(n.Vao) + (n.Ra ? "–" + esc(n.Ra) : " (thiếu giờ ra)") : "") + (n.CoMat != null ? " · có mặt " + g(n.CoMat) + "h" : "") + "</small></div><div>" +
                        ((n.Dong || []).length ? (n.Dong || []).map(function (x) {
                            return "<div class='bgt-dong'><span class='gio'>" + g(x.Gio) + "h</span><span class='ten'><a href='" + url(x.CongViecId) + "' data-cv='" + esc(x.CongViecId) + "'>" + esc(x.TenCongViec || "") + "</a>" +
                                (x.TenCon ? " · " + esc(x.TenCon) : "") + (x.OT ? " <span class='bgt-nhan'>OT</span>" : "") + (x.Ma ? " <span class='bgt-nhan'>" + esc(x.Ma) + "</span>" : "") + (x.MaDuAn ? " <small>" + esc(x.MaDuAn) + "</small>" : "") + "</span></div>";
                        }).join("") : "<div class='bgt-goiy'>Không có dòng giờ.</div>") +
                        gy.map(function (t) { return "<div class='bgt-goiy'><i class='fas fa-lightbulb' aria-hidden='true'></i>" + esc(t) + "</div>"; }).join("") + "</div></div>";
                }).join("") + "</div>";
            $(k).find(".bgt-ct-x").on("click", function () { st.ct = null; veCt(); });
            $(k).find("a[data-cv]").on("click", function (e) { if (typeof w.showModal === "function") { e.preventDefault(); w.showModal(this.getAttribute("href"), "full"); } });
            k.scrollIntoView({ block: "nearest", behavior: "smooth" });
        }
        function moCt(tk, tuan) {
            var b = new Date(tuan + "T00:00:00"); b.setDate(b.getDate() + 6);
            st.ct = { tk: tk, tuan: tuan, d: null }; veCt();
            var c = st.ct;
            api("bgt-ct", { TkId: tk, TuNgay: tuan, DenNgay: iso(b) }).then(function (d) { if (st.ct !== c) return; c.d = d; veCt(); },
                function (m) { if (st.ct !== c) return; $(host).find(".bgt-ctk").html("<div class='bgt-ct'><div class='bgt-rong' style='min-height:120px'>" + esc(m) + "</div></div>"); });
        }
        function gan() {
            var $h = $(host);
            $h.find(".bgt-ky button").on("click", function () { var k = this.getAttribute("data-ky"), v = KY[k](); st.ky = k; st.tu = v[0]; st.den = v[1]; tai(); });
            $h.find(".bgt-tu,.bgt-den").on("change", function () {
                var tu = $h.find(".bgt-tu").val(), den = $h.find(".bgt-den").val();
                if (!/^\d{4}-\d{2}-\d{2}$/.test(tu) || !/^\d{4}-\d{2}-\d{2}$/.test(den) || tu > den) return;
                st.ky = ""; st.tu = tu; st.den = den; tai();
            });
            var hen; $h.find(".bgt-tim").on("input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { st.tim = v; ve(); var e = $(host).find(".bgt-tim")[0]; if (e) { e.focus(); e.setSelectionRange(v.length, v.length); } }, 250); });
            $h.find(".bgt-goiy").on("change", function () { st.goiy = this.checked; ve(); });
            $h.find(".bgt-canguoi").on("change", function () { st.caNguoi = this.checked; ve(); });
            $h.find("td.o").on("click keydown", function (e) { if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return; e.preventDefault(); moCt(this.getAttribute("data-tk"), this.getAttribute("data-tuan")); });
        }
        function tai() {
            st.d = null; st.ct = null; ve();
            var tu = st.tu, den = st.den;
            api("bgt-ds", { TuNgay: tu, DenNgay: den }).then(function (d) {
                if (!host.isConnected || st.tu !== tu || st.den !== den) return;
                st.d = d; st.tu = d.TuNgay || tu; st.den = d.DenNgay || den; ve();
                if (d.PhamVi === "CANHAN" && (d.Nguoi || []).length && (d.Tuan || []).length) moCt(d.Nguoi[0].TkId, d.Tuan[d.Tuan.length - 1].Tuan);
            }, function (m) { if (!host.isConnected) return; st.d = { Nguoi: [], Tuan: [], PhamVi: "CANHAN" }; ve(); $(host).find(".bgt-khung").html("<div class='bgt-rong'>" + esc(m) + "</div>"); });
        }
        $(document).off("keydown.bgt").on("keydown.bgt", function (e) { if (e.key === "Escape" && st.ct && host.isConnected) { st.ct = null; veCt(); } });
        tai();
    }
    w.SBBangGioTuan = { mo: mo };
})(window, window.jQuery);
