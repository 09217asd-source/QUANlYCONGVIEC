/* SBTCS — tab «Chính sách thưởng» (Cấu hình thưởng động, đợt 5 · 12/12/2026)
   Gắn trong màn Điểm đánh giá & KPI (/ThongTinNhanSu/DiemDanhGia, sb-diemthang.js gọi SBTCS.mo(nd, {...})).
   API sẵn có: POST /ThongTinNhanSu/DtApi/{thuong-thamso|thuong-congthuc|thuong-kiem|thuong-gialap|thuong-chot} → BE api/diemthang/thuong-*.
   Quyền: SQL dbo.fn_THUONG_Quyen (0 không · 1 xem · 2 sửa) — ceo / Duyệt «Điểm đánh giá & KPI»; Kế toán sửa cấp dự án; chủ trì chỉ xem dự án mình.
   Nguyên tắc 12/12: thành phần chuẩn (.sbh-dbgat nút gạt, .dt-* của màn), quan trọng hiện trước (số đang áp dụng + lượt sắp tới + kỳ đã chốt),
   ít thao tác (sửa tại dòng, lý do bắt buộc), giả lập CHỈ ĐỌC (không ghi), số có màn sửa chính → link sâu tới màn gốc, không sửa trùng ở đây.
   Thiết kế: DOCUMENTS/TaiChinh/ThietKe_CauHinhThuong_Dong_12-12.md mục 7. */
(function () {
    "use strict";
    function api(id, d) {
        return fetch("/ThongTinNhanSu/DtApi/" + id, { method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(d || {}) })
            .then(function (r) { return r.json(); }).then(function (j) { if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || "Lỗi máy chủ"); return j.Data || {}; });
    }
    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n, k) { return Number(n || 0).toLocaleString("vi-VN", { maximumFractionDigits: k == null ? 2 : k }); }
    function tien(n) { return Math.round(Number(n || 0)).toLocaleString("vi-VN") + " đ"; }
    function ngay(s) { if (!s) return ""; var d = String(s).slice(0, 10).split("-"); return d.length === 3 ? d[2] + "/" + d[1] + "/" + d[0] : s; }
    function homNay() { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function bao(m, loi) { var f = window[loi ? "showErrorNotify" : "showSuccessNotify"]; if (f) f(m); else alert(m); }
    var NHOM = { QUY: "Quỹ thưởng", NANGSUAT: "Năng suất", MERIT: "Lỗi nghiêm trọng", VAITRO: "Vai trò", CONGTY: "Công ty – phân phối", CHUYENCAN: "Chuyên cần", KHOAN: "Khoán", KHAC: "Khác" };
    var NGUON = { DUAN: ["Riêng dự án", "is-rieng"], LOAIDUAN: ["Loại dự án", ""], PHONGBAN: ["Phòng ban", ""], HETHONG: ["Hệ thống", ""], MACDINH: ["Mặc định", "is-md"], GIALAP: ["Giả lập", "is-rieng"] };
    var LOAI = { CHITHUONG: "Chi thưởng dự án", THUONGNAM: "Thưởng cuối năm" };
    function giaTri(k, v, chuoi) {
        if (chuoi != null && chuoi !== "") return e(chuoi);
        if (v == null) return '<span class="dt-mu">—</span>';
        return k === "PHANTRAM" ? so(v) + " %" : k === "TIEN" ? tien(v) : so(v, 4);
    }
    function chip(nguon) { var n = NGUON[nguon] || [nguon || "", ""]; return '<span class="tcs-nguon ' + n[1] + '">' + e(n[0]) + "</span>"; }
    var CSS = ".tcs-nguon{display:inline-flex;align-items:center;height:22px;padding:0 8px;border-radius:999px;font-size:11.5px;font-weight:600;background:var(--bg-color-2,#f1f5f9);color:var(--text-color-1,#475569);white-space:nowrap}" +
        ".tcs-nguon.is-rieng{background:var(--primary-color-soft,#eef2ff);color:var(--primary-color,#4f46e5)}.tcs-nguon.is-md{background:none;border:1px dashed var(--border-color,#cbd5e1)}" +
        ".tcs-nhom td{background:var(--bg-color-2,#f7f8fa);font-weight:700;font-size:12px;color:var(--text-title-color,#0f172a)}" +
        ".tcs-sap{display:inline-block;margin-top:2px;font-size:11.5px;color:#b45309}.tcs-noi{font-size:11.5px;color:var(--mu)}" +
        ".tcs-bt{font-family:ui-monospace,Menlo,Consolas,monospace;font-size:12.5px;background:var(--bg-color-2,#f7f8fa);border-radius:6px;padding:2px 6px;word-break:break-word}" +
        ".tcs-bang .dt-nut-td,.tcs-ly .dt-nut-td{white-space:nowrap}.tcs-bang{overflow:auto;min-height:413px}.tcs-bang table{min-width:720px}.tcs-bang td:first-child{min-width:240px}.tcs-bang td.tcs-tt{width:260px;line-height:1.4}.tcs-bang td{vertical-align:middle}.tcs-ok{color:#15803d;font-weight:700}.tcs-sai{color:#b91c1c;font-weight:700}" +
        ".tcs-ly .dt-f{grid-template-columns:1fr 1fr}.tcs-ly label.tcs-full{grid-column:1/-1}.tcs-ly .dt-f input,.tcs-ly .dt-f textarea{min-height:41px}" +
        ".tcs-ly-chan{display:flex;gap:8px;justify-content:flex-end;margin-top:12px}.tcs-ly-chan .btn{min-height:41px;min-width:max-content}" +
        ".tcs-hop-dau{display:flex;align-items:flex-start;gap:8px;margin-bottom:10px}.tcs-hop-dau h3{flex:1;font-size:16px;font-weight:700;margin:0 0 4px;line-height:1.35}.tcs-x{border:0;background:none;font-size:18px;min-width:41px;min-height:41px;cursor:pointer;color:var(--mu)}" +
        ".tcs-gl-o{display:grid;grid-template-columns:minmax(0,1fr) 140px;gap:6px 10px;align-items:center;margin-bottom:6px}.tcs-gl-o input[type=range]{width:100%}.tcs-gl-o input[type=number]{height:36px;border:1px solid #d6dbe3;border-radius:8px;padding:0 8px;text-align:right}" +
        ".tcs-gl-o.is-doi span{color:var(--primary-color,#4f46e5);font-weight:600}.tcs-cl{display:flex;align-items:center;gap:6px}.tcs-cl i{display:block;height:10px;border-radius:3px}.tcs-cl .up{background:#15803d}.tcs-cl .dn{background:#b91c1c}" +
        "@media (max-width:767.98px){.tcs-bang{overflow:visible}.tcs-bang table{min-width:0}.tcs-bang thead{display:none}.tcs-bang tr{display:flex;flex-wrap:wrap;align-items:center;gap:4px 10px;padding:8px 0;border-bottom:1px solid var(--bd)}.tcs-bang td{display:block;flex:0 0 auto}.tcs-bang td.tcs-tt{flex:1 1 100%}" +
        ".tcs-bang td{border:0!important;padding:0!important;min-width:0!important;width:auto!important;text-align:left}.tcs-bang td:first-child,.tcs-bang tr.tcs-nhom td{flex:1 1 100%}.tcs-bang tr.tcs-nhom{padding:0}.tcs-bang tr.tcs-nhom td{padding:6px 8px!important}.tcs-bang td.so{text-align:left}.tcs-bang .dt-nut-td{min-height:40px;padding:0 8px}" +
        ".tcs-ly .dt-f{grid-template-columns:1fr}.tcs-gl-o{grid-template-columns:1fr}.dt-hop.tcs-hop{width:100vw}}";
    function css() { if (!document.getElementById("sbtcs-css")) { var s = document.createElement("style"); s.id = "sbtcs-css"; s.textContent = CSS; document.head.appendChild(s); } }

    /* hộp nổi: ✕ / Esc / bấm nền đều đóng (chuẩn chung) */
    function hop(html, giua) {
        var ov = document.createElement("div"); ov.className = "dt-ov" + (giua ? " dt-ly-ov" : "");
        ov.innerHTML = giua ? '<div class="dt-ly tcs-ly" role="dialog" aria-modal="true">' + html + "</div>" : '<div class="dt-hop tcs-hop" role="dialog" aria-modal="true">' + html + "</div>";
        document.body.appendChild(ov);
        function dong() { document.removeEventListener("keydown", phim, true); ov.remove(); }
        function phim(ev) { var ds = document.querySelectorAll(".dt-ov"); if (ev.key === "Escape" && ds[ds.length - 1] === ov) { ev.stopPropagation(); dong(); } }
        document.addEventListener("keydown", phim, true);
        ov.addEventListener("click", function (ev) { if (ev.target === ov || ev.target.closest(".tcs-x,[data-dong]")) dong(); });
        return { el: ov.firstChild, dong: dong };
    }
    function dauHop(tieuDe, phu) { return '<div class="tcs-hop-dau"><div style="flex:1"><h3>' + tieuDe + "</h3>" + (phu ? '<div class="dt-mu">' + phu + "</div>" : "") + '</div><button type="button" class="tcs-x" aria-label="Đóng">✕</button></div>'; }

    /* ======================= màn ======================= */
    function mo(nd, o) {
        css(); o = o || {};
        var q = new URLSearchParams(location.search);
        var S = { ngay: homNay(), duAnId: o.duAnId || q.get("duan") || null, tenDuAn: o.tenDuAn || q.get("ten") || "", gat: o.gat || q.get("gat") || (q.get("duan") ? "ts" : "th"), d: null, nam: new Date().getFullYear(), cap: null, q: null };
        // 12/12 đợt 12: cấp chính sách Loại dự án / Phòng ban (người có quyền cấp trên) — sửa tham số đúng cấp; quyền giả lập theo cấp từ thuong-gialap-duan QUYEN
        function phamVi() { return S.duAnId ? { PhamVi: "DUAN", PhamViId: S.duAnId, DuAnId: S.duAnId } : S.cap ? { PhamVi: S.cap.PhamVi, PhamViId: S.cap.Id } : { PhamVi: "HETHONG" }; }
        function tenCap() { return S.duAnId ? "Riêng dự án " + (S.tenDuAn || "") : S.cap ? (S.cap.PhamVi === "LOAIDUAN" ? "Loại dự án " : "Phòng ban ") + S.cap.Ten : "Toàn hệ thống"; }
        function chonCap() {
            var qq = S.q || {}, v = S.cap ? S.cap.PhamVi + "|" + S.cap.Id : "";
            if (!qq.CapTren || (!(qq.LoaiDuAn || []).length && !(qq.PhongBan || []).length)) return '<span class="dt-chip">Cấp: Hệ thống</span>';
            var op = function (pv, l) { return (l || []).map(function (x) { var k = pv + "|" + x.Id; return '<option value="' + e(k) + '"' + (k === v ? " selected" : "") + ">" + e(x.Ten) + "</option>"; }).join(""); };
            return '<select data-cap aria-label="Cấp chính sách" title="Cấp chính sách đang xem / sửa" style="min-height:41px;max-width:260px"><option value="">Cấp: Hệ thống</option>' +
                ((qq.LoaiDuAn || []).length ? '<optgroup label="Loại dự án">' + op("LOAIDUAN", qq.LoaiDuAn) + "</optgroup>" : "") +
                ((qq.PhongBan || []).length ? '<optgroup label="Phòng ban">' + op("PHONGBAN", qq.PhongBan) + "</optgroup>" : "") + "</select>";
        }
        function coGiaLapDA() { var qq = S.q || {}; return !!(S.duAnId || qq.CapTren || (qq.PhongBan || []).length); }
        function khung() {
            nd.innerHTML = '<div class="dt-bar"><div class="sbh-dbgat" role="tablist">' +
                [["th", "fa-coins", "Tổng hợp thưởng"], ["ts", "fa-sliders-h", "Tham số"], ["ct", "fa-function", "Công thức"], ["chot", "fa-lock", "Lịch sử chốt"]].filter(function (t) { return t[0] !== "th" || !S.duAnId; }).map(function (t) {
                    return '<button type="button" role="tab" data-g="' + t[0] + '" aria-selected="' + (S.gat === t[0]) + '"><i class="far ' + t[1] + '"></i>&nbsp;' + t[2] + "</button>";
                }).join("") + "</div>" +
                '<label class="dt-mu" style="display:inline-flex;align-items:center;gap:6px;margin:0">Ngày xem <input type="date" data-ngay value="' + S.ngay + '"></label>' +
                (S.duAnId ? '<span class="dt-chip"><i class="far fa-folder"></i> Dự án: ' + e(S.tenDuAn || "đang chọn") + ' <a href="#" data-bo-da title="Về chính sách toàn hệ thống">✕</a></span>' : chonCap()) +
                '<span style="margin-left:auto;display:inline-flex;gap:8px;flex-wrap:wrap">' + (coGiaLapDA() ? '<button type="button" class="btn btn-light btn-sm" data-gialap-da style="min-height:41px"><i class="far fa-flask"></i> Giả lập chi thưởng dự án</button>' : "") +
                '<button type="button" class="btn btn-light btn-sm" data-gialap style="min-height:41px"><i class="far fa-flask"></i> Giả lập thưởng năm</button></span></div><div data-tcs></div>';
            nd.querySelector(".sbh-dbgat").onclick = function (ev) { var b = ev.target.closest("[data-g]"); if (!b) return; S.gat = b.getAttribute("data-g"); [].forEach.call(this.children, function (x) { x.setAttribute("aria-selected", x === b); }); ve(); };
            nd.querySelector("[data-ngay]").onchange = function () { S.ngay = this.value || homNay(); ve(); };
            var bo = nd.querySelector("[data-bo-da]"); if (bo) bo.onclick = function (ev) { ev.preventDefault(); S.duAnId = null; khung(); };
            nd.querySelector("[data-gialap]").onclick = function () { giaLap(); };
            var gd = nd.querySelector("[data-gialap-da]"); if (gd) gd.onclick = function () { giaLapDA(); };
            var cp = nd.querySelector("[data-cap]"); if (cp) cp.onchange = function () {
                var p = this.value.split("|"), l = p[0] === "LOAIDUAN" ? S.q.LoaiDuAn : S.q.PhongBan, x = (l || []).filter(function (y) { return String(y.Id) === p[1]; })[0];
                S.cap = x ? { PhamVi: p[0], Id: x.Id, Ten: x.Ten } : null; if (S.gat === "th") S.gat = "ts"; khung();
            };
            ve();
        }
        function vung() { return nd.querySelector("[data-tcs]"); }
        function ve() { vung().innerHTML = '<div class="dt-rong">Đang tải…</div>'; ({ th: veTongHop, ts: veThamSo, ct: veCongThuc, chot: veChot })[S.gat](); }
        function loi(x) { vung().innerHTML = '<div class="dt-rong">' + e(x.message || x) + "</div>"; }

        /* ---------- Tổng hợp thưởng (12/12/2026 — chủ dự án: «toàn bộ liên quan đến thưởng trên tất cả các chức năng, tự động tính và cho người thuộc tài chính
           và ban giám đốc thấy được để cân đối lại số liệu»). CHỈ ĐỌC: gom 3 nguồn sẵn có, mỗi nguồn tự kiểm quyền ở BE; cân đối thì bấm sang màn gốc.
           1) Thưởng cuối năm  DtApi/thuong-nam (Ghi=false, tính lại tại chỗ)  2) Chi thưởng dự án  LaiLoApi/ct-ds  3) Quỹ theo Quy chế phân phối lợi nhuận  LaiLoApi/tctq-doc + dh-tonghop → SBTcTongQuan.tinhSo */
        function llApi(ten, body) {
            return fetch("/ChiPhiDuAn/LaiLoApi/" + ten, { method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(body || {}) })
                .then(function (r) { return r.json(); }).then(function (j) { if (!j || !j.Success) throw new Error((j && j.Message) || "Không thực hiện được."); return j.Result; });
        }
        function veTongHop() {
            var nam = S.nam, tu = nam + "-01-01", den = nam + "-12-31", my = S.thSeq = (S.thSeq || 0) + 1;
            var bo = function (p) { return p.then(function (x) { return { ok: 1, d: x }; }, function (x) { return { ok: 0, loi: x.message || String(x) }; }); };
            var quyP = window.SBTcTongQuan && window.SBTcTongQuan.tinhSo
                ? Promise.all([llApi("tctq-doc", { Nam: nam, Ky: "NAM", Thang: 0 }), llApi("dh-tonghop", { TuNgay: tu, DenNgay: den })]).then(function (k) { return window.SBTcTongQuan.tinhSo(k[0], k[1], { k: { heSo: 1, ten: "Năm " + nam }, laNam: true }); })
                : Promise.reject(new Error("Thiếu sb-tc-tongquan.js"));
            vung().innerHTML = '<div class="dt-rong">Đang tự tính các khoản thưởng năm ' + nam + "…</div>";
            Promise.all([bo(api("thuong-nam", { Nam: nam })), bo(llApi("ct-ds", { TuNgay: tu, DenNgay: den })), bo(quyP)]).then(function (k) {
                if (my !== S.thSeq) return;
                var tn = k[0], ct = k[1], qp = k[2], canh = [], dong = [];
                var cong = function (l, f) { return (l || []).reduce(function (a, x) { return a + (+f(x) || 0); }, 0); };
                // 1) thưởng cuối năm
                var tnTien = null, tnCC = 0, tnTru = 0, tnNguoi = 0, tnChot = false;
                if (tn.ok && tn.d.XemTien !== false) {
                    var ng = tn.d.Nguoi || []; tnTien = cong(ng, function (x) { return x.SoTien; }); tnCC = cong(ng, function (x) { return x.ThuongChuyenCan; }); tnTru = cong(ng, function (x) { return x.TruThuong; });
                    tnNguoi = ng.filter(function (x) { return +x.SoTien > 0; }).length; tnChot = !!tn.d.DaChot;
                    var tnQuy = cong(tn.d.Quy, function (x) { return x.SoTienQuy; });
                    if (!tnChot && new Date().getFullYear() === nam && new Date().getMonth() >= 10) canh.push("Thưởng cuối năm " + nam + " chưa chốt — số đang là tạm tính theo lãi dự án đến hôm nay.");
                    if (tnQuy > 0 && !tnNguoi) canh.push("Có quỹ thưởng cuối năm " + tien(tnQuy) + " nhưng chưa ai có điểm tích luỹ được chia (cần giờ công đã duyệt).");
                    if ((tn.d.TruyThuCho || {}).SoDongCho) canh.push("Còn " + tn.d.TruyThuCho.SoDongCho + " dòng nhắc nhở chấm công chưa ceo duyệt (" + tien(tn.d.TruyThuCho.TienCho) + ") — chưa trừ vào thưởng.");
                }
                dong.push({ ten: "Thưởng cuối năm (theo điểm tích luỹ)", tien: tnTien, chu: tnTien == null ? (tn.ok ? "Không có quyền xem tiền" : tn.loi) : tnNguoi + " người · " + (tnChot ? "đã chốt" : "tạm tính tự động"), link: "/ThongTinNhanSu/DiemDanhGia?tab=thuong", nut: "Xem / chốt" });
                if (tnTien != null && tnCC) dong.push({ ten: "— trong đó thưởng chuyên cần", tien: tnCC, phu: 1 });
                if (tnTien != null && tnTru) dong.push({ ten: "— trừ theo nhắc nhở chấm công", tien: -tnTru, phu: 1 });
                // 2) chi thưởng dự án
                var ctTien = null, ctChi = 0, ctCon = 0, ds = [];
                if (ct.ok) {
                    ds = ct.d || []; ctTien = cong(ds, function (x) { return x.SoTien; }); ctChi = cong(ds, function (x) { return x.DaTamUng; }); ctCon = cong(ds, function (x) { return x.ConLai; });
                    var chuaLap = ds.filter(function (x) { return !x.ChiThuongId && +x.SoTien > 0; }), nhap = ds.filter(function (x) { return x.ChiThuongId && +x.TrangThai === 0; });
                    if (chuaLap.length) canh.push(chuaLap.length + " dự án có quỹ chi thưởng " + tien(cong(chuaLap, function (x) { return x.SoTien; })) + " nhưng chưa lập phân bổ.");
                    if (nhap.length) canh.push(nhap.length + " phân bổ chi thưởng dự án còn nháp, chưa chốt.");
                    var am = ds.filter(function (x) { return +x.ConLai < 0; }); if (am.length) canh.push(am.length + " dự án đã tạm ứng thưởng vượt quỹ (" + tien(-cong(am, function (x) { return x.ConLai; })) + ").");
                }
                dong.push({ ten: "Chi thưởng dự án (quỹ % thực thu)", tien: ctTien, chu: ctTien == null ? ct.loi : ds.length + " dự án · đã chi " + tien(ctChi) + " · còn " + tien(ctCon), link: "/DashBoardTaiChinh#tai-chinh-du-an", nut: "Cân đối" });
                var tong = (tnTien || 0) + (ctTien || 0);
                // 3) quỹ theo quy chế phân phối lợi nhuận
                var quyThuong = null, dsQuy = [];
                if (qp.ok) {
                    dsQuy = (qp.d.quy || []); var thuong = dsQuy.filter(function (x) { return /thưởng/i.test(x.ten || ""); });
                    quyThuong = cong(thuong, function (x) { return x.tien; });
                    if (thuong.length && tong > quyThuong + 1) canh.push("Tổng thưởng dự kiến " + tien(tong) + " vượt các quỹ thưởng theo Quy chế phân phối lợi nhuận (" + tien(quyThuong) + ") " + tien(tong - quyThuong) + " — cân đối lại tỷ lệ trích hoặc tỷ lệ quỹ.");
                    if (qp.d.ln < 0) canh.push("Lợi nhuận năm " + nam + " đang âm (" + tien(qp.d.ln) + ") — các quỹ phân phối bằng 0.");
                }
                var the = function (nhan, v, phu, lop) { return "<div><small>" + nhan + "</small><b" + (lop ? ' class="' + lop + '"' : "") + ">" + (v == null ? "—" : tien(v)) + "</b>" + (phu ? '<small class="dt-mu">' + phu + "</small>" : "") + "</div>"; };
                var h = '<div class="dt-bar"><select data-th-nam>' + [0, 1, 2].map(function (i) { var n = new Date().getFullYear() - i; return "<option" + (n === nam ? " selected" : "") + ">" + n + "</option>"; }).join("") + "</select>" +
                    '<span class="dt-mu">Tự tính lại mỗi lần mở · chỉ xem — cân đối thì bấm sang màn gốc của từng khoản</span><button type="button" class="dt-nut-td" data-th-tai style="margin-left:auto"><i class="far fa-sync"></i> Tính lại</button></div>' +
                    (canh.length ? '<div class="dt-the" style="border-color:#f59e0b"><h4><i class="fas fa-exclamation-triangle" style="color:#b45309"></i> Cần cân đối (' + canh.length + ")</h4><ul style=\"margin:0;padding-left:18px;line-height:1.6\">" + canh.map(function (c) { return "<li>" + e(c) + "</li>"; }).join("") + "</ul></div>" : "") +
                    '<div class="dt-kpi" style="margin-bottom:12px">' + the("Tổng thưởng dự kiến năm " + nam, tong, "cuối năm + chi thưởng dự án") + the("Thưởng cuối năm", tnTien, tnChot ? "đã chốt" : "tạm tính") +
                    the("Chi thưởng dự án", ctTien, ctTien == null ? "" : "còn phải chi " + tien(ctCon)) +
                    the("Quỹ thưởng theo Quy chế", quyThuong, qp.ok ? "phân phối lợi nhuận năm" : "", quyThuong != null && tong > quyThuong + 1 ? "dt-am" : "") + "</div>" +
                    '<div class="dt-the tcs-bang" style="min-height:0"><h4><i class="far fa-coins"></i> Theo khoản thưởng</h4><table><thead><tr><th>Khoản</th><th class="so">Số tiền</th><th>Tình trạng</th><th></th></tr></thead><tbody>' +
                    dong.map(function (x) { return "<tr><td" + (x.phu ? ' class="dt-mu" style="padding-left:22px"' : "") + ">" + e(x.ten) + '</td><td class="so">' + (x.tien == null ? '<span class="dt-mu">—</span>' : (x.phu ? "" : "<b>") + tien(x.tien) + (x.phu ? "" : "</b>")) + "</td><td>" + e(x.chu || "") + '</td><td class="tcs-tt">' + (x.link ? '<a class="dt-nut-td" href="' + x.link + '" target="_blank" rel="noopener">' + x.nut + " ›</a>" : "") + "</td></tr>"; }).join("") +
                    '<tr><td><b>Tổng</b></td><td class="so"><b>' + tien(tong) + "</b></td><td></td><td></td></tr></tbody></table></div>" +
                    '<div class="dt-the tcs-bang" style="min-height:0"><h4><i class="far fa-chart-pie"></i> Quỹ theo Quy chế phân phối lợi nhuận năm ' + nam + (qp.ok ? ' <span class="dt-mu" style="font-weight:400">— lợi nhuận ' + tien(qp.d.ln) + " · phân phối " + tien(qp.d.pp) + "</span>" : "") + "</h4>" +
                    (qp.ok ? (dsQuy.length ? "<table><thead><tr><th>Quỹ</th><th class='so'>Tỷ lệ</th><th class='so'>Số tiền</th></tr></thead><tbody>" + dsQuy.map(function (x) { return "<tr><td>" + e(x.ten) + (/thưởng/i.test(x.ten || "") ? ' <span class="tcs-nguon is-rieng">quỹ thưởng</span>' : "") + '</td><td class="so">' + so(x.tyLe) + ' %</td><td class="so">' + tien(x.tien) + "</td></tr>"; }).join("") + "</tbody></table>" : '<div class="dt-rong">Chưa khai báo Quy chế phân phối</div>') : '<div class="dt-rong">' + e(qp.loi) + "</div>") +
                    '<div style="margin-top:8px"><a class="dt-nut-td" href="/DashBoardTaiChinh#tong-quan" target="_blank" rel="noopener">Sửa tỷ lệ quỹ ở Tài chính › Tổng quan ›</a></div></div>' +
                    (ds.length ? '<div class="dt-the tcs-bang" style="min-height:0"><h4><i class="far fa-folder"></i> Chi thưởng theo dự án (quỹ lớn nhất trước)</h4><table><thead><tr><th>Dự án</th><th class="so">Quỹ</th><th class="so">Đã chi</th><th class="so">Còn lại</th><th>Trạng thái</th></tr></thead><tbody>' +
                        ds.slice().sort(function (a, b) { return (+b.SoTien || 0) - (+a.SoTien || 0); }).filter(function (x) { return +x.SoTien || +x.DaTamUng; }).slice(0, 30).map(function (x) {
                            return "<tr><td>" + e((x.MaDuAn ? x.MaDuAn + " — " : "") + (x.TenDuAn || "")) + '</td><td class="so">' + tien(x.SoTien) + '</td><td class="so">' + tien(x.DaTamUng) + '</td><td class="so' + (+x.ConLai < 0 ? " dt-am" : "") + '">' + tien(x.ConLai) + "</td><td>" +
                                '<a href="/DashBoardTaiChinh?duan=' + encodeURIComponent(x.DuAnId || "") + '#tai-chinh-du-an" target="_blank" rel="noopener">' + (x.ChiThuongId ? ["Nháp", "Đã chốt", "Đã chi"][+x.TrangThai] || "" : "Chưa lập") + " ›</a></td></tr>"; }).join("") + "</tbody></table></div>" : "");
                vung().innerHTML = h;
                vung().querySelector("[data-th-nam]").onchange = function () { S.nam = +this.value; veTongHop(); };
                vung().querySelector("[data-th-tai]").onclick = veTongHop;
            });
        }

        /* ---------- Tham số ---------- */
        function veThamSo() {
            var pv = phamVi();
            api("thuong-thamso", Object.assign({ Lenh: "DOC", Ngay: S.ngay }, pv)).then(function (d) {
                S.d = d; var bo = d.Bo || [], khoa = {}, sap = {}; (d.Khoa || []).forEach(function (k) { khoa[k.Khoa] = k; });
                var dang = {}; (d.DongPhamVi || []).forEach(function (r) { if (r.SapToi) (sap[r.Khoa] = sap[r.Khoa] || []).push(r); else if (!r.HieuLucDen || String(r.HieuLucDen).slice(0, 10) >= S.ngay) dang[r.Khoa] = r; });
                if (pv.PhamVi === "LOAIDUAN" || pv.PhamVi === "PHONGBAN") bo = bo.map(function (b) { var r = dang[b.Khoa]; return r ? Object.assign({}, b, { GiaTri: r.GiaTri, GiaTriChuoi: r.GiaTriChuoi, Nguon: pv.PhamVi, HieuLucTu: r.HieuLucTu, HieuLucDen: r.HieuLucDen }) : b; });
                var sua = d.Quyen >= 2, nhom = "", h = "";
                var dangChot = (d.Chot || []).length;
                bo.forEach(function (b) {
                    var k = khoa[b.Khoa] || {};
                    if (b.Nhom !== nhom) { nhom = b.Nhom; h += '<tr class="tcs-nhom"><td colspan="5">' + e(NHOM[nhom] || nhom) + "</td></tr>"; }
                    var cho = ("," + (k.ChoPhepPhamVi || "") + ",").indexOf("," + pv.PhamVi + ",") >= 0, nc = ("," + (k.PhamViNguonChinh || "") + ",").indexOf("," + pv.PhamVi + ",") >= 0;
                    var nut = !sua ? "" : nc ? '<span class="tcs-noi" title="Số này có màn sửa chính — một chức năng một màn gốc">Sửa tại: ' + e(k.NoiSuaChinh || "màn gốc") + "</span>"
                        : cho ? '<button type="button" class="dt-nut-td" data-sua="' + e(b.Khoa) + '"><i class="far fa-pen"></i> Sửa</button>' : '<span class="tcs-noi">Không đặt riêng ở cấp này</span>';
                    h += "<tr><td>" + e(b.Ten || b.Khoa) + (k.MoTa && !nc ? '<small class="dt-mu" style="display:block">' + e(k.MoTa) + "</small>" : "") + "</td>" +
                        '<td class="so"><b>' + giaTri(b.KieuGiaTri, b.GiaTri, b.GiaTriChuoi) + "</b>" +
                        (sap[b.Khoa] || []).map(function (r) { return '<br><span class="tcs-sap" title="Đã đặt trước cho kỳ tới">từ ' + ngay(r.HieuLucTu) + ": " + giaTri(b.KieuGiaTri, r.GiaTri, r.GiaTriChuoi) + "</span>"; }).join("") + "</td>" +
                        "<td>" + chip(b.Nguon) + "</td><td>" + (b.HieuLucTu && b.HieuLucTu > "1901" ? ngay(b.HieuLucTu) : '<span class="dt-mu">từ đầu</span>') + (b.HieuLucDen ? " → " + ngay(b.HieuLucDen) : "") + "</td>" +
                        '<td class="tcs-tt">' + nut + ' <button type="button" class="dt-nut-td" data-ls="' + e(b.Khoa) + '" title="Lịch sử thay đổi + phục hồi theo lần"><i class="far fa-history"></i></button></td></tr>';
                });
                vung().innerHTML = (dangChot ? '<p class="dt-luuy"><i class="fas fa-lock"></i> Đang có <b>' + dangChot + "</b> kỳ thưởng đã chốt — số của kỳ đó giữ theo ảnh chụp lúc chốt; đổi tham số chỉ áp dụng cho kỳ sau (khoảng hiệu lực giao kỳ đã chốt sẽ bị từ chối).</p>" : "") +
                    '<div class="dt-the tcs-bang"><h4><i class="far fa-sliders-h"></i> Tham số đang áp dụng ngày ' + ngay(S.ngay) + (S.cap && !S.duAnId ? " · " + e(tenCap()) : "") + (sua ? "" : ' <span class="dt-chip">Chỉ xem</span>') + "</h4>" +
                    (bo.length ? '<table><thead><tr><th>Tham số</th><th class="so">Giá trị</th><th>Nguồn</th><th>Hiệu lực</th><th></th></tr></thead><tbody>' + h + "</tbody></table>" : '<div class="dt-rong">Không có dữ liệu</div>') +
                    '<div class="dt-mu" style="font-size:12px;margin-top:8px">Thứ tự ưu tiên: Riêng dự án → Loại dự án / Phòng ban → Hệ thống → Mặc định. Mọi thay đổi cần lý do, có lịch sử và phục hồi theo lần.</div></div>';
                [].forEach.call(vung().querySelectorAll("[data-sua]"), function (b) { b.onclick = function () { suaThamSo(khoa[b.getAttribute("data-sua")], bo.filter(function (x) { return x.Khoa === b.getAttribute("data-sua"); })[0]); }; });
                [].forEach.call(vung().querySelectorAll("[data-ls]"), function (b) { b.onclick = function () { lichSu(b.getAttribute("data-ls"), khoa[b.getAttribute("data-ls")] || {}); }; });
            }).catch(loi);
        }
        function suaThamSo(k, b, goiY) {
            if (!k) return; var pv = phamVi(), chon = k.GiaTriChon ? String(k.GiaTriChon).split(",").map(function (x) { return x.trim(); }) : null;
            var gt = goiY != null ? goiY : (b ? (b.GiaTriChuoi != null ? b.GiaTriChuoi : b.GiaTri) : "");
            var nam = new Date().getFullYear();
            var o = chon ? '<select data-v>' + chon.map(function (x) { return "<option" + (String(gt) === x ? " selected" : "") + ">" + e(x) + "</option>"; }).join("") + "</select>"
                : '<input type="number" step="any" data-v value="' + e(gt == null ? "" : Number(gt)) + '"' + (k.GiaTriMin != null ? ' min="' + k.GiaTriMin + '"' : "") + (k.GiaTriMax != null ? ' max="' + k.GiaTriMax + '"' : "") + ">";
            var h = hop(dauHop("Sửa: " + e(k.Ten || k.Khoa), e(tenCap()) + (b ? " · đang áp dụng " + giaTri(k.KieuGiaTri, b.GiaTri, b.GiaTriChuoi) : "")) +
                '<div class="dt-f"><label>Giá trị' + (k.KieuGiaTri === "PHANTRAM" ? " (%)" : k.KieuGiaTri === "TIEN" ? " (đồng)" : "") + (k.GiaTriMin != null && k.GiaTriMax != null ? ' <small>[' + so(k.GiaTriMin) + " – " + so(k.GiaTriMax) + "]</small>" : k.GiaTriMin != null ? " <small>(≥ " + so(k.GiaTriMin) + ")</small>" : k.GiaTriMax != null ? " <small>(≤ " + so(k.GiaTriMax) + ")</small>" : "") + o + "</label>" +
                '<label>Áp dụng từ ngày<input type="date" data-tu value="' + homNay() + '"></label>' +
                '<label>Đến ngày (bỏ trống = không hạn)<input type="date" data-den></label>' +
                '<label>Gợi ý<select data-goiy><option value="">Từ hôm nay</option><option value="' + (nam + 1) + '-01-01">Từ 01/01/' + (nam + 1) + ' (kỳ sau)</option></select></label>' +
                '<label class="tcs-full">Lý do thay đổi (bắt buộc)<textarea rows="2" data-ly placeholder="Vd: Quy chế thưởng 2027 đã duyệt"></textarea></label></div>' +
                '<div class="tcs-ly-chan"><button type="button" class="btn btn-light" data-dong>Huỷ</button><button type="button" class="btn btn-primary" data-luu><i class="far fa-save"></i> Lưu</button></div>', true);
            var el = h.el;
            el.querySelector("[data-goiy]").onchange = function () { if (this.value) el.querySelector("[data-tu]").value = this.value; else el.querySelector("[data-tu]").value = homNay(); };
            el.querySelector("[data-luu]").onclick = function () {
                var v = el.querySelector("[data-v]").value, ly = el.querySelector("[data-ly]").value.trim(), tu = el.querySelector("[data-tu]").value;
                if (!ly) { bao("Phải nhập lý do thay đổi.", true); return; }
                if (!tu) { bao("Thiếu ngày bắt đầu hiệu lực.", true); return; }
                var js = Object.assign({ Lenh: "DAT", Khoa: k.Khoa, HieuLucTu: tu, HieuLucDen: el.querySelector("[data-den]").value || null, LyDo: ly }, pv);
                if (chon || k.KieuGiaTri === "CHUOI") js.GiaTriChuoi = v; else js.GiaTri = v === "" ? null : Number(v);
                this.disabled = true; var nut = this;
                api("thuong-thamso", js).then(function () { h.dong(); bao("Đã lưu — áp dụng từ " + ngay(tu)); if (S.gat === "ts") veThamSo(); })
                    .catch(function (x) { nut.disabled = false; bao(x.message, true); });
            };
            setTimeout(function () { var i = el.querySelector("[data-v]"); if (i) i.focus(); }, 30);
        }
        function lichSu(khoa, k) {
            var pv = phamVi(), h = hop(dauHop("Lịch sử: " + e(k.Ten || khoa), "Mỗi lần lưu là một lần — phục hồi theo lần (cần lý do)") + '<div data-ls-nd><div class="dt-rong">Đang tải…</div></div>');
            var dong = (S.d && S.d.DongPhamVi || []).filter(function (r) { return r.Khoa === khoa; });
            api("thuong-thamso", Object.assign({ Lenh: "LS", Khoa: khoa }, pv)).then(function (d) {
                var ls = d.LichSu || [], sua = S.d && S.d.Quyen >= 2, daCo = {};
                var HD = { DAT: "Đặt giá trị", DONG: "Đóng khoảng cũ", HUY: "Huỷ", PHUCHOI: "Phục hồi", KHOITAO: "Khởi tạo", SUA: "Sửa" };
                h.el.querySelector("[data-ls-nd]").innerHTML =
                    (dong.length ? '<div class="dt-the"><h4>Các khoảng giá trị ở cấp này</h4><table><thead><tr><th>Từ</th><th>Đến</th><th class="so">Giá trị</th><th>Lý do</th><th></th></tr></thead><tbody>' +
                        dong.map(function (r) { return "<tr><td>" + ngay(r.HieuLucTu) + "</td><td>" + (r.HieuLucDen ? ngay(r.HieuLucDen) : "—") + '</td><td class="so">' + giaTri(k.KieuGiaTri, r.GiaTri, r.GiaTriChuoi) + "</td><td>" + e(r.LyDo || (r.NguonChinh ? "Từ màn sửa chính" : "")) +
                            (r.NguoiTao ? '<small class="dt-mu" style="display:block">' + e(r.NguoiTao) + " · " + ngay(r.NgayTao) + "</small>" : "") + "</td><td>" + (sua && r.Id && !r.NguonChinh ? '<button type="button" class="dt-nut-td" data-huy="' + e(r.Id) + '">Huỷ</button>' : "") + "</td></tr>"; }).join("") + "</tbody></table></div>" : "") +
                    '<div class="dt-the"><h4>Nhật ký thay đổi</h4>' + (ls.length ? "<table><thead><tr><th>Lúc</th><th>Thao tác</th><th>Lý do</th><th></th></tr></thead><tbody>" +
                        ls.map(function (r) { return "<tr><td>" + ngay(r.Ngay) + " " + String(r.Ngay || "").slice(11, 16) + '<small class="dt-mu" style="display:block">' + e(r.Nguoi) + "</small></td><td>" + e(HD[r.HanhDong] || r.HanhDong) + "</td><td>" + e(r.LyDo) + "</td><td>" +
                            (sua && !daCo[r.Lan] && (daCo[r.Lan] = 1) && r.HanhDong !== "KHOITAO" ? '<button type="button" class="dt-nut-td" data-ph="' + e(r.Lan) + '">Phục hồi lần này</button>' : "") + "</td></tr>"; }).join("") + "</tbody></table>" : '<div class="dt-rong">Chưa có thay đổi</div>') + "</div>";
                function hoiLyDo(tieuDe, f) {
                    var x = hop(dauHop(tieuDe) + '<div class="dt-f"><label class="tcs-full">Lý do (bắt buộc)<textarea rows="2" data-ly></textarea></label></div><div class="tcs-ly-chan"><button type="button" class="btn btn-light" data-dong>Huỷ</button><button type="button" class="btn btn-primary" data-ok>Đồng ý</button></div>', true);
                    x.el.querySelector("[data-ok]").onclick = function () { var ly = x.el.querySelector("[data-ly]").value.trim(); if (!ly) { bao("Phải nhập lý do.", true); return; } x.dong(); f(ly); };
                    setTimeout(function () { x.el.querySelector("[data-ly]").focus(); }, 30);
                }
                [].forEach.call(h.el.querySelectorAll("[data-huy]"), function (b) { b.onclick = function () { hoiLyDo("Huỷ khoảng giá trị này?", function (ly) { api("thuong-thamso", Object.assign({ Lenh: "HUY", Id: b.getAttribute("data-huy"), LyDo: ly }, pv)).then(function () { h.dong(); bao("Đã huỷ"); veThamSo(); }).catch(function (x) { bao(x.message, true); }); }); }; });
                [].forEach.call(h.el.querySelectorAll("[data-ph]"), function (b) { b.onclick = function () { hoiLyDo("Phục hồi về trước lần thay đổi này?", function (ly) { api("thuong-thamso", Object.assign({ Lenh: "PHUCHOI", Lan: b.getAttribute("data-ph"), LyDo: ly }, pv)).then(function () { h.dong(); bao("Đã phục hồi"); veThamSo(); }).catch(function (x) { bao(x.message, true); }); }); }; });
            }).catch(function (x) { h.el.querySelector("[data-ls-nd]").innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
        }

        /* ---------- Công thức (đợt 5 chỉ xem + kiểm thử; tạo công thức mới thuộc đợt 6 — cần chủ dự án duyệt) ---------- */
        /* ---------- Công thức (12/12/2026 đợt 6) — chờ duyệt lên đầu; tạo bản mới (nháp) có ca thử → ceo duyệt → áp dụng.
           Đợt 6 chỉ CHIA_THUONGNAM (chia quỹ thưởng cuối năm) chạy thật qua bộ tính C# (DiemThangService.ChiaTheoCongThuc); mã khác vẫn tính trong SQL. */
        var CT_CHAY = { CHIA_THUONGNAM: 1 };
        var CT_BIEN = { CHIA_THUONGNAM: ["DiemTichLuy", "DiemKPI", "SoGio"] };   // biến đầu vào BE cấp cho từng người × quỹ
        function laMacDinh(c) { return c.Ma === "CHIA_THUONGNAM" && String(c.BieuThuc || "").replace(/\s/g, "") === "DiemTichLuy" && c.CachChia === "TRONGSO" && !+c.LamTron && !c.DonLe && +c.LamTronTyLe === 6; }
        function hoiLy(tieuDe, f, khongBatBuoc) {
            var x = hop(dauHop(tieuDe) + '<div class="dt-f"><label class="tcs-full">Lý do' + (khongBatBuoc ? "" : " (bắt buộc)") + '<textarea rows="2" data-ly></textarea></label></div><div class="tcs-ly-chan"><button type="button" class="btn btn-light" data-dong>Huỷ</button><button type="button" class="btn btn-primary" data-ok>Đồng ý</button></div>', true);
            x.el.querySelector("[data-ok]").onclick = function () { var ly = x.el.querySelector("[data-ly]").value.trim(); if (!ly) { bao("Phải nhập lý do.", true); return; } x.dong(); f(ly); };
            setTimeout(function () { x.el.querySelector("[data-ly]").focus(); }, 30);
        }
        function veCongThuc() {
            Promise.all([api("thuong-congthuc", { Lenh: "DOC" }), api("thuong-thamso", Object.assign({ Lenh: "BO" }, S.duAnId ? { DuAnId: S.duAnId } : {})).catch(function () { return {}; })]).then(function (kq) {
                var d = kq[0], quyen = (kq[1] || {}).Quyen || 0, ds = d.CongThuc || [], bien = d.Bien || [];
                var cho = ds.filter(function (c) { return c.TrangThai === 0; }), dang = ds.filter(function (c) { return c.TrangThai === 1; }), cu = ds.filter(function (c) { return c.TrangThai === 9; });
                function dong(c) {
                    var i = ds.indexOf(c), chay = CT_CHAY[c.Ma];
                    return "<tr><td><b>" + e(c.Ma) + "</b> <small class='dt-mu'>bản " + e(c.PhienBan) + (c.PhamVi !== "HETHONG" ? " · " + e(c.PhamVi) : "") + "</small><small class='dt-mu' style='display:block'>" + e(c.Ten || "") + "</small></td>" +
                        '<td><span class="tcs-bt">' + e(c.BieuThuc) + "</span>" + (c.TrangThai === 1 ? (chay ? (laMacDinh(c) ? '<small class="dt-mu" style="display:block">Mặc định — chia như cũ</small>' : '<small style="display:block;color:var(--primary-color)">Đang chia bằng công thức này</small>')
                            : '<small class="dt-mu" style="display:block">Tính trong SQL (chưa đổi được ở đợt này)</small>') : "") + "</td>" +
                        "<td>" + (c.CachChia === "TRONGSO" ? "Chia theo trọng số" : "Tính trực tiếp") + (c.LamTron ? '<small class="dt-mu" style="display:block">làm tròn 10^' + c.LamTron + "</small>" : "") + "</td>" +
                        "<td>" + ngay(c.HieuLucTu) + (c.HieuLucDen ? " – " + ngay(c.HieuLucDen) : "") + (c.TrangThai === 9 ? ' <span class="dt-chip">Ngừng</span>' : "") + "</td>" +
                        '<td class="tcs-tt" data-kq="' + i + '"><button type="button" class="dt-nut-td" data-kiem="' + i + '">Chạy ' + ((c.CaThu || []).length) + " ca thử</button>" +
                        (c.TrangThai === 1 && chay && quyen >= 2 && !ds.some(function (x) { return x.Ma === c.Ma && x.PhamVi === c.PhamVi && x.PhamViId === c.PhamViId && x.TrangThai === 1 && x.PhienBan > c.PhienBan; }) ? ' <button type="button" class="dt-nut-td" data-tao="' + i + '"><i class="far fa-plus"></i> Tạo bản mới</button>' : "") + "</td></tr>";
                }
                var bang = function (l) { return '<table><thead><tr><th>Mã · tên</th><th>Biểu thức</th><th>Cách chia</th><th>Hiệu lực</th><th></th></tr></thead><tbody>' + l.map(dong).join("") + "</tbody></table>"; };
                vung().innerHTML =
                    (cho.length ? '<div class="dt-the" style="border-color:#f59e0b"><h4><i class="fas fa-hourglass-half" style="color:#b45309"></i> Chờ ceo duyệt (' + cho.length + ")</h4>" +
                        cho.map(function (c) { var i = ds.indexOf(c); return '<div style="padding:8px 0;border-top:1px solid var(--bd,#e5e7eb)"><div><b>' + e(c.Ma) + "</b> bản " + e(c.PhienBan) + ' — <span class="tcs-bt">' + e(c.BieuThuc) + "</span></div>" +
                            '<div class="dt-mu" style="font-size:12.5px">Áp dụng từ ' + ngay(c.HieuLucTu) + " · " + e(c.NguoiTao) + " lập " + ngay(c.NgayTao) + " · " + e(c.LyDo || "") + "</div>" +
                            '<div style="display:flex;gap:8px;flex-wrap:wrap;margin-top:6px">' + (c.Ma === "CHIA_THUONGNAM" ? '<button type="button" class="dt-nut-td" data-sosanh="' + i + '"><i class="far fa-flask"></i> Xem ảnh hưởng trên dữ liệu thật</button>' : "") +
                            (quyen >= 2 ? '<button type="button" class="btn btn-primary btn-sm" data-duyet="' + i + '" title="Chỉ ceo duyệt">Duyệt</button><button type="button" class="btn btn-light btn-sm" data-ngung="' + i + '">Không duyệt</button>' : "") + "</div></div>"; }).join("") + "</div>" : "") +
                    '<div class="dt-the tcs-bang"><h4><i class="far fa-function"></i> Công thức đang áp dụng</h4>' + (dang.length ? bang(dang) : '<div class="dt-rong">Không có dữ liệu</div>') +
                    (cu.length ? '<details style="margin-top:8px"><summary class="dt-mu" style="cursor:pointer;min-height:32px">Bản cũ / đã ngừng (' + cu.length + ")</summary>" + bang(cu) + "</details>" : "") +
                    '<div class="dt-mu" style="font-size:12px;margin-top:8px">Biến dùng được: ' + bien.map(function (b) { return '<span class="tcs-bt" title="' + e(b.Ten) + '">' + e(b.TenBien) + "</span>"; }).join(" ") +
                    "<br>Đổi công thức: <b>Tạo bản mới</b> (kèm ca thử) → ceo <b>Duyệt</b> → áp dụng từ ngày đã chọn; kỳ đã chốt không đổi. Thưởng cuối năm X dùng công thức hiệu lực ngày 31/12/X.</div></div>";
                [].forEach.call(vung().querySelectorAll("[data-kiem]"), function (b) {
                    b.onclick = function () {
                        var c = ds[+b.getAttribute("data-kiem")], o = vung().querySelector('[data-kq="' + b.getAttribute("data-kiem") + '"]');
                        api("thuong-kiem", { Ma: c.Ma, BieuThuc: c.BieuThuc, CachChia: c.CachChia, LamTron: c.LamTron, DonLe: c.DonLe ? "1" : "0", LamTronTyLe: c.LamTronTyLe, CaThu: c.CaThu || [] }).then(function (k) {
                            b.outerHTML = k.Dat ? '<span class="tcs-ok">✓ Đạt ' + (k.Ca || []).length + "/" + (k.Ca || []).length + "</span>" : '<span class="tcs-sai">✗ ' + e(k.Loi || "Có ca không đạt") + "</span>";
                        }).catch(function (x) { bao(x.message, true); });
                    };
                });
                [].forEach.call(vung().querySelectorAll("[data-tao]"), function (b) { b.onclick = function () { taoBan(ds[+b.getAttribute("data-tao")], bien); }; });
                [].forEach.call(vung().querySelectorAll("[data-sosanh]"), function (b) { b.onclick = function () { giaLap({ bt: ds[+b.getAttribute("data-sosanh")].BieuThuc }); }; });
                [].forEach.call(vung().querySelectorAll("[data-duyet]"), function (b) { b.onclick = function () { var c = ds[+b.getAttribute("data-duyet")];
                    hoiLy("Duyệt " + e(c.Ma) + " bản " + e(c.PhienBan) + " — áp dụng từ " + ngay(c.HieuLucTu) + "?", function (ly) {
                        api("thuong-congthuc", { Lenh: "DUYET", Id: c.Id, LyDo: ly }).then(function () { bao("Đã duyệt — áp dụng từ " + ngay(c.HieuLucTu)); veCongThuc(); }).catch(function (x) { bao(x.message, true); }); }); }; });
                [].forEach.call(vung().querySelectorAll("[data-ngung]"), function (b) { b.onclick = function () { var c = ds[+b.getAttribute("data-ngung")];
                    hoiLy("Không duyệt " + e(c.Ma) + " bản " + e(c.PhienBan) + "?", function (ly) {
                        api("thuong-congthuc", { Lenh: "NGUNG", Id: c.Id, LyDo: ly }).then(function () { bao("Đã ngừng bản nháp"); veCongThuc(); }).catch(function (x) { bao(x.message, true); }); }); }; });
            }).catch(loi);
        }
        // tạo bản mới (nháp): biểu thức + ca thử (BE tính kết quả, người lập xác nhận) → LUU; ceo nhận nhắc qua chuông
        function taoBan(c, bien, btGoiY) {
            var dsBien = CT_BIEN[c.Ma] || [], thamBien = bien.filter(function (b) { return b.Nhom !== "DAUVAO"; }).map(function (b) { return b.TenBien; });
            var mau = [[40, 90, 120], [60, 110, 200], [0, 100, 40]], nam = new Date().getFullYear();
            var h = hop(dauHop('<i class="far fa-function"></i> Bản mới: ' + e(c.Ma), "Đang dùng bản " + e(c.PhienBan) + ': <span class="tcs-bt">' + e(c.BieuThuc) + "</span> — lưu xong là bản nháp, ceo duyệt mới áp dụng") +
                '<div class="dt-f"><label class="tcs-full">Biểu thức trọng số mỗi người (tiền = quỹ × trọng số ÷ tổng trọng số)<input data-bt value="' + e(btGoiY || c.BieuThuc) + '" autocomplete="off"></label>' +
                '<div class="tcs-full dt-mu" style="font-size:12px">Biến người: ' + dsBien.map(function (b) { return '<button type="button" class="tcs-bt" data-chen="' + b + '" style="border:0;cursor:pointer">' + b + "</button>"; }).join(" ") +
                    ' · Tham số: ' + thamBien.map(function (b) { return '<button type="button" class="tcs-bt" data-chen="' + e(b) + '" style="border:0;cursor:pointer">' + e(b) + "</button>"; }).join(" ") + " · Hàm: MIN MAX ROUND ABS IF CLAMP</div>" +
                '<label>Làm tròn tiền<select data-lt><option value="0">đến đồng</option><option value="3">đến nghìn đồng</option></select></label>' +
                '<label>Áp dụng từ<input type="date" data-tu value="' + nam + '-01-01"></label>' +
                '<label class="tcs-full" style="flex-direction:row;align-items:center;gap:8px;display:flex"><input type="checkbox" data-dl style="min-height:0;width:18px;height:18px"> Dồn phần lẻ làm tròn vào người trọng số lớn nhất (tổng chia đúng bằng quỹ)</label>' +
                '<label class="tcs-full">Lý do (bắt buộc)<textarea rows="2" data-ly placeholder="Vd: Quy chế thưởng 2026 tính thêm điểm KPI"></textarea></label></div>' +
                '<div class="dt-the" style="margin-top:10px"><h4>Ca thử (bắt buộc) — quỹ <input type="number" data-quy value="10000000" style="width:140px;min-height:36px"> đ</h4><div style="overflow:auto"><table><thead><tr><th>Người</th>' +
                    dsBien.map(function (b) { return "<th>" + b + "</th>"; }).join("") + '<th class="so">Kết quả</th></tr></thead><tbody>' +
                    mau.map(function (m, i) { return "<tr><td>Người " + (i + 1) + "</td>" + dsBien.map(function (b, j) { return '<td><input type="number" step="any" data-cb="' + i + "|" + b + '" value="' + (m[j] != null ? m[j] : 0) + '" style="width:90px;min-height:36px"></td>'; }).join("") + '<td class="so" data-ra="' + i + '">—</td></tr>'; }).join("") +
                    '</tbody></table></div><div class="dt-mu" data-kt style="font-size:12.5px;margin-top:6px">Bấm «Tính ca thử», xem kết quả có hợp lý không rồi mới lưu.</div></div>' +
                '<div class="tcs-ly-chan"><button type="button" class="btn btn-light" data-dong>Huỷ</button>' + (c.Ma === "CHIA_THUONGNAM" ? '<button type="button" class="btn btn-light" data-thuc><i class="far fa-flask"></i> Dữ liệu thật</button>' : "") +
                '<button type="button" class="btn btn-light" data-tinh><i class="far fa-calculator"></i> Tính ca thử</button><button type="button" class="btn btn-primary" data-luu disabled><i class="far fa-save"></i> Lưu bản nháp</button></div>', true);
            var el = h.el, kqCa = null;
            function cong() { return { Ma: c.Ma, BieuThuc: el.querySelector("[data-bt]").value.trim(), CachChia: c.CachChia, LamTron: +el.querySelector("[data-lt]").value, DonLe: el.querySelector("[data-dl]").checked ? "1" : "0", LamTronTyLe: c.LamTronTyLe }; }
            function caThu() { return [{ Quy: +el.querySelector("[data-quy]").value || 0, Nguoi: mau.map(function (m, i) { var o = {}; dsBien.forEach(function (b) { o[b] = +el.querySelector('[data-cb="' + i + "|" + b + '"]').value || 0; }); return o; }), KetQua: kqCa || [] }]; }
            function doi() { kqCa = null; el.querySelector("[data-luu]").disabled = true; [].forEach.call(el.querySelectorAll("[data-ra]"), function (x) { x.textContent = "—"; }); }
            [].forEach.call(el.querySelectorAll("input,select"), function (x) { if (!x.matches("[data-tu],[data-ly]")) x.addEventListener("input", doi); });
            [].forEach.call(el.querySelectorAll("[data-chen]"), function (b) { b.onclick = function () { var i = el.querySelector("[data-bt]"), p = i.selectionStart == null ? i.value.length : i.selectionStart; i.value = i.value.slice(0, p) + b.getAttribute("data-chen") + i.value.slice(i.selectionEnd || p); i.focus(); doi(); }; });
            el.querySelector("[data-tinh]").onclick = function () {
                kqCa = null;
                api("thuong-kiem", Object.assign(cong(), { CaThu: caThu() })).then(function (k) {
                    if (k.Loi) { el.querySelector("[data-kt]").innerHTML = '<span class="tcs-sai">✗ ' + e(k.Loi) + "</span>"; return; }
                    var ra = ((k.Ca || [])[0] || {}).KetQua || []; kqCa = ra;
                    ra.forEach(function (v, i) { var o = el.querySelector('[data-ra="' + i + '"]'); if (o) o.textContent = tien(v); });
                    var tong = ra.reduce(function (a, v) { return a + (+v || 0); }, 0);
                    el.querySelector("[data-kt]").innerHTML = "Tổng chia " + tien(tong) + " / quỹ " + tien(caThu()[0].Quy) + ' — <span class="tcs-ok">kết quả này được lưu làm ca thử chuẩn</span>';
                    el.querySelector("[data-luu]").disabled = false;
                }).catch(function (x) { bao(x.message, true); });
            };
            if (el.querySelector("[data-thuc]")) el.querySelector("[data-thuc]").onclick = function () { giaLap({ bt: el.querySelector("[data-bt]").value.trim() }); };
            el.querySelector("[data-luu]").onclick = function () {
                var ly = el.querySelector("[data-ly]").value.trim(), tu = el.querySelector("[data-tu]").value;
                if (!ly) { bao("Phải nhập lý do.", true); return; }
                if (!tu) { bao("Thiếu ngày áp dụng.", true); return; }
                var nut = this; nut.disabled = true;
                api("thuong-congthuc", Object.assign(cong(), { Lenh: "LUU", Ten: c.Ten, HieuLucTu: tu, LyDo: ly, CaThu: caThu() }, S.duAnId ? { PhamVi: "DUAN", PhamViId: S.duAnId } : { PhamVi: "HETHONG" })).then(function (r) {
                    if (r.Dat === false) { nut.disabled = false; bao(r.Loi || "Ca thử không đạt — chưa lưu.", true); return; }
                    h.dong(); bao("Đã lưu bản nháp — đã nhắc ceo duyệt"); S.gat = "ct"; veCongThuc();
                }).catch(function (x) { nut.disabled = false; bao(x.message, true); });
            };
            setTimeout(function () { el.querySelector("[data-bt]").focus(); }, 30);
        }

        /* ---------- Lịch sử chốt (chỉ đọc — mở khoá làm tại màn gốc để khoá nghiệp vụ và ảnh chụp luôn khớp) ---------- */
        function veChot() {
            api("thuong-chot", { Lenh: "DOC", DuAnId: S.duAnId }).then(function (d) {
                var ds = d.Chot || [];
                vung().innerHTML = '<div class="dt-the tcs-bang"><h4><i class="far fa-lock"></i> Kỳ thưởng đã chốt — ảnh chụp bất biến</h4>' + (ds.length ?
                    '<table><thead><tr><th>Loại</th><th>Kỳ</th><th class="so">Lần</th><th class="so">Tổng tiền</th><th>Chốt</th><th>Toàn vẹn</th><th>Trạng thái</th></tr></thead><tbody>' +
                    ds.map(function (c, i) { return '<tr style="cursor:pointer" data-xem="' + i + '"><td>' + e(LOAI[c.Loai] || c.Loai) + "</td><td>" + (c.Nam ? "Năm " + c.Nam : "") + (c.TuNgay ? '<small class="dt-mu" style="display:block">' + ngay(c.TuNgay) + " – " + ngay(c.DenNgay) + "</small>" : "") + '</td><td class="so">' + c.LanChot +
                        '</td><td class="so"><b>' + tien(c.TongTien) + "</b></td><td>" + ngay(c.NgayChot) + '<small class="dt-mu" style="display:block">' + e(c.NguoiChot) + "</small></td><td>" +
                        (c.BamKhop ? '<span class="tcs-ok" title="Mã băm SHA-256 khớp nội dung">✓ khớp</span>' : '<span class="tcs-sai">✗ lệch</span>') + "</td><td>" +
                        (c.TrangThai === 1 ? '<span class="dt-chip"><i class="fas fa-lock"></i> Đang chốt</span>' : '<span class="dt-chip">Đã thay / mở khoá</span>' + (c.LyDoMoKhoa ? '<small class="dt-mu" style="display:block">' + e(c.NguoiMoKhoa) + ": " + e(c.LyDoMoKhoa) + "</small>" : "")) + "</td></tr>"; }).join("") +
                    "</tbody></table>" : '<div class="dt-rong">Chưa có kỳ thưởng nào đã chốt</div>') +
                    '<div class="dt-mu" style="font-size:12px;margin-top:8px">Mở khoá: ceo đưa phân bổ về nháp ở <a href="/DashBoardTaiChinh' + (S.duAnId ? "?duan=" + encodeURIComponent(S.duAnId) : "") + '#tai-chinh-du-an" target="_blank" rel="noopener">Tài chính dự án › Chi thưởng</a> (có lý do) — ảnh chụp cũ giữ lại để đối chiếu.</div></div>';
                [].forEach.call(vung().querySelectorAll("[data-xem]"), function (r) { r.onclick = function () { xemChot(ds[+r.getAttribute("data-xem")]); }; });
            }).catch(loi);
        }
        function bangDs(ds, cot) {
            if (!ds || !ds.length) return '<div class="dt-rong">Không có dữ liệu</div>';
            cot = cot || Object.keys(ds[0]).filter(function (k) { return typeof ds[0][k] !== "object"; }).slice(0, 7);
            return '<div style="overflow:auto"><table><thead><tr>' + cot.map(function (k) { return "<th>" + e(k) + "</th>"; }).join("") + "</tr></thead><tbody>" +
                ds.map(function (r) { return "<tr>" + cot.map(function (k) { var v = r[k]; return typeof v === "number" ? '<td class="so">' + so(v) + "</td>" : "<td>" + e(v) + "</td>"; }).join("") + "</tr>"; }).join("") + "</tbody></table></div>";
        }
        function xemChot(c) {
            var ts = Array.isArray(c.ThamSo) ? c.ThamSo : [], ct = Array.isArray(c.CongThuc) ? c.CongThuc : (c.CongThuc ? [c.CongThuc] : []), kq = c.KetQua || {};
            var dong = Array.isArray(kq) ? kq : kq.R || kq.Nguoi || kq.Quy || [];
            var cotKq = dong[0] ? Object.keys(dong[0]).filter(function (k) { return /HoTen|UserName|TenDuAn|MaDuAn|SoGio|Diem|TyLe|Thuong|ThanhTien|SoTien|Quy/i.test(k) && typeof dong[0][k] !== "object"; }).slice(0, 7) : null;
            hop(dauHop(e(LOAI[c.Loai] || c.Loai) + " — lần chốt " + c.LanChot, "Chốt " + ngay(c.NgayChot) + " bởi " + e(c.NguoiChot) + " · tổng " + tien(c.TongTien) + " · " + (c.BamKhop ? "mã băm khớp" : "MÃ BĂM LỆCH")) +
                '<div class="dt-the"><h4>Kết quả đã đóng băng</h4>' + bangDs(dong, cotKq && cotKq.length ? cotKq : null) + "</div>" +
                '<div class="dt-the"><h4>Công thức lúc chốt</h4>' + (ct.length ? ct.map(function (x) { return "<div style='margin-bottom:6px'><b>" + e(x.Ma) + "</b> v" + e(x.PhienBan) + " · <span class='tcs-bt'>" + e(x.BieuThuc) + "</span></div>"; }).join("") : '<div class="dt-rong">Không có dữ liệu</div>') + "</div>" +
                '<div class="dt-the"><h4>Tham số lúc chốt</h4>' + bangDs(ts, ts[0] ? ["Khoa", "Ten", "GiaTri", "Nguon"].filter(function (k) { return k in ts[0]; }) : null) + "</div>");
        }

        /* ---------- Giả lập (what-if) — CHỈ ĐỌC: BE thuong-gialap không mở giao dịch ghi ---------- */
        function giaLap(go) {
            go = go || {};
            var nam = new Date().getFullYear() - (new Date().getMonth() < 2 ? 1 : 0);
            var h = hop(dauHop('<i class="far fa-flask"></i> Giả lập thưởng cuối năm', "Thử đổi tham số / công thức trên dữ liệu thật — không lưu gì. Muốn áp dụng thì bấm «Áp dụng…» (đi qua đường lưu có kiểm quyền + lý do).") +
                '<div class="dt-bar"><select data-gl-nam>' + [0, 1, 2].map(function (i) { return "<option" + (i === 0 ? "" : "") + ">" + (nam - i) + "</option>"; }).join("") + '</select><span class="dt-mu" data-gl-tt>Đang tải dữ liệu năm…</span></div><div data-gl></div>');
            var el = h.el, G = {};
            function nap() {
                var n = +el.querySelector("[data-gl-nam]").value; G = { nam: n };
                el.querySelector("[data-gl]").innerHTML = '<div class="dt-rong">Đang tải…</div>';
                Promise.all([api("thuong-nam", { Nam: n }), api("thuong-thamso", Object.assign({ Lenh: "DOC", Ngay: n + "-12-31" }, phamVi())), api("thuong-congthuc", { Lenh: "DOC" })]).then(function (kq) {
                    var tn = kq[0], ts = kq[1], ct = (kq[2].CongThuc || []).filter(function (c) { return c.Ma === "CHIA_THUONGNAM" && c.TrangThai === 1; })[0];
                    if (tn.XemTien === false) { el.querySelector("[data-gl]").innerHTML = '<div class="dt-rong">Giả lập cần quyền xem tiền thưởng (ceo / Duyệt «Điểm đánh giá & KPI»).</div>'; return; }
                    G.nguoi = (tn.Nguoi || []).filter(function (x) { return +x.DiemTichLuy > 0; }); G.quy = (tn.Quy || []).reduce(function (a, x) { return a + (+x.SoTienQuy || 0); }, 0); G.ct = ct; G.chung = !(tn.Quy || [])[0] || tn.Quy[0].CachChia === "CHUNG";
                    var khoa = {}; (ts.Khoa || []).forEach(function (k) { khoa[k.Khoa] = k; });
                    G.ts = (ts.Bo || []).filter(function (b) { return b.TenBien && b.GiaTri != null && b.KieuGiaTri !== "CHUOI"; }).map(function (b) { var k = khoa[b.Khoa] || {}; return { b: b, k: k }; });
                    el.querySelector("[data-gl-tt]").textContent = G.nguoi.length + " người có điểm tích luỹ · quỹ hiện tại " + tien(G.quy) + (tn.DaChot ? " · năm đã chốt (giả lập vẫn chỉ đọc)" : "");
                    var oTs = G.ts.map(function (x, i) {
                        var b = x.b, k = x.k, max = k.GiaTriMax != null ? +k.GiaTriMax : Math.max(100, (+b.GiaTri || 0) * 2), min = k.GiaTriMin != null ? +k.GiaTriMin : 0;
                        return '<div class="tcs-gl-o" data-o="' + i + '"><span>' + e(b.Ten) + ' <small class="dt-mu">(' + e(b.TenBien) + ")</small></span><span></span>" +
                            '<input type="range" min="' + min + '" max="' + max + '" step="' + (k.KieuGiaTri === "TIEN" ? 100000 : 0.5) + '" value="' + (+b.GiaTri) + '"><input type="number" step="any" value="' + (+b.GiaTri) + '"></div>';
                    }).join("");
                    el.querySelector("[data-gl]").innerHTML =
                        '<div class="dt-the"><h4>Đầu vào</h4><div class="dt-f" style="margin-bottom:10px"><label>Quỹ thưởng (đồng) — không tự đổi theo tỷ lệ trích, muốn thử quỹ khác thì sửa ô này<input type="number" data-gl-quy value="' + Math.round(G.quy) + '"></label>' +
                        '<label style="grid-column:span 2">Biểu thức trọng số (' + e(ct ? ct.Ma : "chưa có") + ')<input data-gl-bt value="' + e(go.bt || (ct ? ct.BieuThuc : "DiemTichLuy")) + '"></label></div>' +
                        (oTs ? '<details><summary class="dt-mu" style="cursor:pointer;min-height:32px">Tham số (' + G.ts.length + ") — kéo hoặc gõ để đè trong giả lập</summary><div style='margin-top:8px'>" + oTs + "</div></details>" : "") +
                        '<div class="tcs-ly-chan"><button type="button" class="btn btn-primary" data-gl-chay><i class="far fa-play"></i> Chạy giả lập</button></div></div><div data-gl-kq></div>';
                    [].forEach.call(el.querySelectorAll("[data-o]"), function (r) {
                        var rg = r.querySelector("[type=range]"), nb = r.querySelector("[type=number]"), goc = +G.ts[+r.getAttribute("data-o")].b.GiaTri;
                        function dat(v) { rg.value = v; nb.value = v; r.classList.toggle("is-doi", +v !== goc); }
                        rg.oninput = function () { dat(rg.value); }; nb.oninput = function () { dat(nb.value); };
                    });
                    el.querySelector("[data-gl-chay]").onclick = chay;
                }).catch(function (x) { el.querySelector("[data-gl]").innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
            }
            function chay() {
                if (!G.nguoi || !G.nguoi.length) { el.querySelector("[data-gl-kq]").innerHTML = '<div class="dt-rong">Năm ' + G.nam + " chưa có điểm tích luỹ để chia.</div>"; return; }
                var doi = {}, dsDoi = [];
                [].forEach.call(el.querySelectorAll("[data-o].is-doi"), function (r) { var x = G.ts[+r.getAttribute("data-o")], v = +r.querySelector("[type=number]").value; doi[x.b.TenBien] = v; dsDoi.push({ x: x, v: v }); });
                var bt = el.querySelector("[data-gl-bt]").value.trim(), ct = G.ct || { Ma: "CHIA_THUONGNAM", CachChia: "TRONGSO", LamTron: 0, DonLe: false, LamTronTyLe: 6 };
                var js = { Ma: ct.Ma, Ngay: G.nam + "-12-31", Quy: +el.querySelector("[data-gl-quy]").value || 0, GiaLap: doi, DuAnId: S.duAnId,
                    Nguoi: G.nguoi.map(function (x, i) { return { Ma: String(x.TaiKhoanId || x.UserName || i), Bien: { DiemTichLuy: +x.DiemTichLuy || 0, DiemKPI: +x.DiemKPI || 0 } }; }) };
                if (bt && (!G.ct || bt !== G.ct.BieuThuc)) js.CongThuc = { Ma: ct.Ma, BieuThuc: bt, CachChia: ct.CachChia, LamTron: ct.LamTron, DonLe: ct.DonLe, LamTronTyLe: ct.LamTronTyLe };
                var o = el.querySelector("[data-gl-kq]"); o.innerHTML = '<div class="dt-rong">Đang tính…</div>';
                api("thuong-gialap", js).then(function (r) {
                    if (r.Loi) { o.innerHTML = '<div class="dt-rong tcs-sai">' + e(r.Loi) + "</div>"; return; }
                    var cu = {}; ((r.HienTai || {}).Nguoi || []).forEach(function (x) { cu[x.Ma] = +x.SoTien || 0; });
                    var ten = {}; G.nguoi.forEach(function (x, i) { ten[String(x.TaiKhoanId || x.UserName || i)] = x; });
                    var ds = ((r.GiaLap || {}).Nguoi || []).map(function (x) { var c = cu[x.Ma] || 0; return { n: ten[x.Ma] || {}, cu: c, moi: +x.SoTien || 0, cl: (+x.SoTien || 0) - c }; });
                    ds.sort(function (a, b) { return Math.abs(b.cl) - Math.abs(a.cl); });
                    var tang = ds.filter(function (x) { return x.cl > 0; }).length, giam = ds.filter(function (x) { return x.cl < 0; }).length, maxCl = Math.max.apply(null, ds.map(function (x) { return Math.abs(x.cl); }).concat([1]));
                    o.innerHTML = '<div class="dt-kpi" style="margin-bottom:12px"><div><small>Tổng hiện tại</small><b>' + tien(r.HienTai && r.HienTai.TongTien) + "</b></div><div><small>Tổng giả lập</small><b>" + tien(r.GiaLap && r.GiaLap.TongTien) + "</b></div>" +
                        '<div><small>Chênh lệch</small><b class="' + (r.ChenhLech < 0 ? "dt-am" : r.ChenhLech > 0 ? "dt-duong" : "") + '">' + (r.ChenhLech > 0 ? "+" : "") + tien(r.ChenhLech) + "</b></div><div><small>Người tăng / giảm</small><b>▲ " + tang + " · ▼ " + giam + "</b></div></div>" +
                        (dsDoi.length ? '<div class="dt-luuy">Tham số đã đè: ' + dsDoi.map(function (d, i) { return e(d.x.b.Ten) + " " + giaTri(d.x.b.KieuGiaTri, d.x.b.GiaTri) + " → <b>" + giaTri(d.x.b.KieuGiaTri, d.v) + '</b> <button type="button" class="dt-nut-td" data-ap="' + i + '">Áp dụng…</button>'; }).join(" · ") + "</div>" : "") +
                        '<div class="dt-the" style="overflow:auto"><h4>Theo người (chênh nhiều nhất trước)</h4><table><thead><tr><th>Nhân viên</th><th class="so">Tích luỹ</th><th class="so">Hiện tại</th><th class="so">Giả lập</th><th class="so">Chênh</th><th style="min-width:120px"></th></tr></thead><tbody>' +
                        ds.map(function (x, i) { var w = Math.round(Math.abs(x.cl) / maxCl * 100); return "<tr><td>" + e(x.n.HoTen || x.n.UserName || "") + '</td><td class="so">' + so(x.n.DiemTichLuy, 1) + '</td><td class="so">' + tien(x.cu) + '</td><td class="so"><b>' + tien(x.moi) + '</b></td><td class="so ' + (x.cl < 0 ? "dt-am" : x.cl > 0 ? "dt-duong" : "") + '">' + (x.cl > 0 ? "▲ +" : x.cl < 0 ? "▼ " : "") + (x.cl ? tien(x.cl) : "—") + "</td><td>" +
                            (i < 10 && x.cl ? '<span class="tcs-cl"><i class="' + (x.cl > 0 ? "up" : "dn") + '" style="width:' + w + '%"></i></span>' : "") + "</td></tr>"; }).join("") + "</tbody></table>" +
                        (G.chung ? "" : '<div class="dt-luuy"><i class="fas fa-info-circle"></i> Năm này đang chia <b>theo từng dự án</b>; giả lập gộp thành một quỹ chung theo điểm tích luỹ để so tác động của tham số / công thức — cột «Hiện tại» cũng tính theo cách đó, không phải số thưởng thật của từng người.</div>') + '<div class="dt-mu" style="font-size:12px;margin-top:6px">Hiện tại = cùng dữ liệu, tham số / công thức đang hiệu lực (chưa gồm thưởng chuyên cần và nhắc nhở chấm công — các khoản đó không đổi theo giả lập).</div></div>';
                    [].forEach.call(o.querySelectorAll("[data-ap]"), function (b) { b.onclick = function () { var d = dsDoi[+b.getAttribute("data-ap")]; suaThamSo(d.x.k.Khoa ? d.x.k : Object.assign({ Khoa: d.x.b.Khoa, Ten: d.x.b.Ten, KieuGiaTri: d.x.b.KieuGiaTri }, d.x.k), d.x.b, d.v); }; });
                }).catch(function (x) { o.innerHTML = '<div class="dt-rong">' + e(x.message) + "</div>"; });
            }
            el.querySelector("[data-gl-nam]").onchange = nap; nap();
        }

        /* ---------- 12/12 đợt 12: Giả lập chi thưởng dự án theo cấp — CHỈ ĐỌC, mỗi cấp theo thẩm quyền quản lý ----------
           Hệ thống / Loại dự án: ceo · Duyệt «Điểm đánh giá & KPI». Phòng ban: + lãnh đạo phòng đó. Dự án: + kế toán · chủ trì · lãnh đạo phòng của dự án.
           Cấp trên: quỹ từng dự án (cơ sở × tỷ lệ, giữ lại); bấm một dự án → giả lập chia từng người. Kiểm quyền + đè tham số ở SQL (sp_THUONG_GiaLapDuAn), không ghi gì. */
        var DE_QUY = [["QUY.TRICH_DUAN_PCT", "Tỷ lệ trích quỹ (%)"], ["QUY.CO_SO_DUAN", "Cơ sở quỹ", [["THUCTHU", "Thực thu"], ["DOANHTHUTHUAN", "Doanh thu nghiệm thu"], ["LOINHUANGOP", "Lợi nhuận gộp"]]], ["QUY.GIULAI_PCT", "Giữ lại bảo hành / công nợ (%)"]];
        var DE_NGUOI = [["VAITRO.HESO.PM", "Hệ số PM"], ["VAITRO.HESO.DEV", "Hệ số Lập trình"], ["VAITRO.HESO.TRIENKHAI", "Hệ số Triển khai"], ["VAITRO.HESO.TESTER", "Hệ số Tester"], ["VAITRO.HESO.THOIVU", "Hệ số Thời vụ"], ["VAITRO.HESO.MACDINH", "Hệ số mặc định"],
            ["NANGSUAT.TRONGSO_GIO_PCT", "Trọng số giờ (%)"], ["NANGSUAT.TRONGSO_DIEM_PCT", "Trọng số KPI (%)"]];
        var COSO = { THUCTHU: "Thực thu", DOANHTHUTHUAN: "Doanh thu NT", LOINHUANGOP: "Lợi nhuận gộp" };
        function giaLapDA(chon) {
            var qq = S.q || {}, cap = [];
            if (S.duAnId) cap.push(["DUAN", S.duAnId, "Dự án: " + (S.tenDuAn || "đang chọn")]);
            if (qq.CapTren) { cap.push(["HETHONG", "", "Hệ thống (mọi dự án)"]); (qq.LoaiDuAn || []).forEach(function (x) { cap.push(["LOAIDUAN", x.Id, "Loại dự án: " + x.Ten]); }); }
            (qq.PhongBan || []).forEach(function (x) { cap.push(["PHONGBAN", x.Id, "Phòng ban: " + x.Ten]); });
            if (chon) cap.unshift(["DUAN", chon.id, "Dự án: " + chon.ten]);
            if (!cap.length) { bao("Bạn chưa có thẩm quyền giả lập chi thưởng ở cấp nào.", true); return; }
            var o = function (l, cls) { return l.map(function (k) { return '<label' + (cls ? ' class="' + cls + '"' : "") + ">" + e(k[1]) + (k[2] ? '<select data-de="' + k[0] + '"><option value="">— giữ như hiện tại —</option>' + k[2].map(function (c) { return '<option value="' + c[0] + '">' + e(c[1]) + "</option>"; }).join("") + "</select>"
                : '<input type="number" step="any" data-de="' + k[0] + '" placeholder="giữ như hiện tại">') + "</label>"; }).join(""); };
            var h = hop(dauHop('<i class="far fa-flask"></i> Giả lập chi thưởng dự án', "Thử đổi tham số trên dữ liệu thật — không lưu gì. Muốn áp dụng thì sửa ở tab «Tham số» đúng cấp (có lý do + lịch sử).") +
                '<div class="dt-the"><div class="dt-f"><label>Cấp giả lập<select data-gd-cap>' + cap.map(function (c, i) { return '<option value="' + i + '">' + e(c[2]) + "</option>"; }).join("") + "</select></label>" +
                '<label>Tính đến ngày<input type="date" data-gd-ngay value="' + S.ngay + '"></label>' + o(DE_QUY) + "</div>" +
                '<details data-gd-nguoi style="margin-top:8px"><summary class="dt-mu" style="cursor:pointer;min-height:32px">Chia từng người (chỉ cấp Dự án): hệ số vai trò, trọng số</summary><div class="dt-f" style="margin-top:8px">' + o(DE_NGUOI) + "</div></details>" +
                '<div class="tcs-ly-chan"><button type="button" class="btn btn-primary" data-gd-chay><i class="far fa-play"></i> Chạy giả lập</button></div></div><div data-gd-kq></div>');
            var el = h.el; el.style.width = "min(1000px,100vw)";
            function capDang() { return cap[+el.querySelector("[data-gd-cap]").value]; }
            function doiCap() { el.querySelector("[data-gd-nguoi]").style.display = capDang()[0] === "DUAN" ? "" : "none"; el.querySelector("[data-gd-kq]").innerHTML = ""; }
            el.querySelector("[data-gd-cap]").onchange = doiCap; doiCap();
            el.querySelector("[data-gd-chay]").onclick = function () {
                var c = capDang(), de = {}, nut = this, kq = el.querySelector("[data-gd-kq]");
                [].forEach.call(el.querySelectorAll("[data-de]"), function (i) { if (i.value === "" || (c[0] !== "DUAN" && i.closest("[data-gd-nguoi]"))) return; de[i.getAttribute("data-de")] = i.tagName === "SELECT" ? i.value : Number(i.value); });
                nut.disabled = true; kq.innerHTML = '<div class="dt-rong">Đang tính…</div>';
                api("thuong-gialap-duan", { Lenh: "CHAY", PhamVi: c[0], PhamViId: c[1] || null, Ngay: el.querySelector("[data-gd-ngay]").value || S.ngay, De: de }).then(function (r) {
                    nut.disabled = false; kq.innerHTML = c[0] === "DUAN" ? veDA(r, de) : veCapTren(r, de);
                    [].forEach.call(kq.querySelectorAll("[data-gd-da]"), function (b) { b.onclick = function () { var x = (r.DuAn || [])[+b.getAttribute("data-gd-da")]; h.dong(); giaLapDA({ id: x.DuAnId, ten: x.MaDuAn || x.TenDuAn }); }; });
                }).catch(function (x) { nut.disabled = false; kq.innerHTML = '<div class="dt-rong tcs-sai">' + e(x.message) + "</div>"; });
            };
            function chenh(a, b) { var d = Math.round((+b || 0) - (+a || 0)); return '<b class="' + (d < 0 ? "dt-am" : d > 0 ? "dt-duong" : "") + '">' + (d > 0 ? "+" : "") + tien(d) + "</b>"; }
            function daDe(de) { var k = Object.keys(de); return k.length ? '<div class="dt-luuy">Đã đè: ' + k.map(function (x) { var t = DE_QUY.concat(DE_NGUOI).filter(function (y) { return y[0] === x; })[0]; return e(t ? t[1] : x) + " = <b>" + e(COSO[de[x]] || de[x]) + "</b>"; }).join(" · ") + "</div>" : '<div class="dt-luuy">Chưa đè tham số nào — kết quả giả lập = hiện tại.</div>'; }
            function veDA(r, de) {
                var a = r.HienTai || {}, b = r.GiaLap || {}, ha = (a.H || [])[0] || {}, hb = (b.H || [])[0] || {}, cu = {};
                (a.R || []).forEach(function (x) { cu[x.TaiKhoanId || x.HoTen] = x; });
                var ds = (b.R || []).map(function (x) { var c = cu[x.TaiKhoanId || x.HoTen] || {}; return { x: x, c: c, cl: (+x.ThanhTien || 0) - (+c.ThanhTien || 0) }; }).sort(function (p, q) { return Math.abs(q.cl) - Math.abs(p.cl); });
                var tA = (a.R || []).reduce(function (s, x) { return s + (+x.ThanhTien || 0); }, 0), tB = (b.R || []).reduce(function (s, x) { return s + (+x.ThanhTien || 0); }, 0);
                return daDe(de) + (r.DaChot ? '<div class="dt-luuy"><i class="fas fa-lock"></i> Dự án đã chốt chi thưởng — số thật giữ theo ảnh chụp lúc chốt; giả lập tính lại từ dữ liệu hiện tại.</div>' : "") +
                    '<div class="dt-kpi" style="margin:10px 0"><div><small>Cơ sở quỹ</small><b>' + e(COSO[hb.CoSoLoai] || hb.CoSoLoai || "") + "</b><small class=\"dt-mu\">" + tien(hb.CoSoQuy) + (ha.CoSoLoai !== hb.CoSoLoai ? " (hiện tại " + e(COSO[ha.CoSoLoai] || ha.CoSoLoai || "") + ")" : "") + "</small></div>" +
                    "<div><small>Quỹ A hiện tại</small><b>" + tien(ha.QuyA) + "</b><small class=\"dt-mu\">tỷ lệ " + so(ha.TyLeA) + " %</small></div><div><small>Quỹ A giả lập</small><b>" + tien(hb.QuyA) + "</b><small class=\"dt-mu\">tỷ lệ " + so(hb.TyLeA) + " %</small></div>" +
                    "<div><small>Tổng chi người</small><b>" + tien(tB) + "</b></div><div><small>Chênh lệch</small>" + chenh(tA, tB) + "</div><div><small>Giữ lại</small><b>" + so(hb.GiuLaiPct) + " %</b></div></div>" +
                    '<div class="dt-the" style="overflow:auto"><h4>Theo người (chênh nhiều nhất trước)</h4>' + (ds.length ? '<table style="min-width:720px"><thead><tr><th>Người</th><th>Vai trò</th><th class="so">Hệ số</th><th class="so">Hiện tại</th><th class="so">Giả lập</th><th class="so">Chênh</th></tr></thead><tbody>' +
                        ds.map(function (d) { return "<tr><td>" + e(d.x.HoTen || "") + "</td><td>" + e(d.x.VaiTro || "") + '</td><td class="so">' + (d.x.LaQuanLy ? "" : so(d.x.HeSoVaiTro == null ? 1 : d.x.HeSoVaiTro)) + '</td><td class="so">' + tien(d.c.ThanhTien) + '</td><td class="so"><b>' + tien(d.x.ThanhTien) + '</b></td><td class="so">' + chenh(d.c.ThanhTien, d.x.ThanhTien) + "</td></tr>"; }).join("") + "</tbody></table>"
                        : '<div class="dt-rong">Dự án chưa có giờ công / người để chia</div>') + "</div>";
            }
            function veCapTren(r, de) {
                var ds = (r.DuAn || []).map(function (x, i) { x._i = i; return x; }), t0 = 0, t1 = 0, g1 = 0;
                ds.forEach(function (x) { t0 += +x.Quy0 || 0; t1 += +x.Quy1 || 0; g1 += +x.GiuLai1 || 0; });
                ds.sort(function (p, q) { return Math.abs((+q.Quy1 || 0) - (+q.Quy0 || 0)) - Math.abs((+p.Quy1 || 0) - (+p.Quy0 || 0)) || (+q.Quy1 || 0) - (+p.Quy1 || 0); });
                return daDe(de) + '<div class="dt-kpi" style="margin:10px 0"><div><small>Số dự án</small><b>' + ds.length + "</b></div><div><small>Quỹ hiện tại</small><b>" + tien(t0) + "</b></div><div><small>Quỹ giả lập</small><b>" + tien(t1) + "</b></div><div><small>Chênh lệch</small>" + chenh(t0, t1) + "</div><div><small>Giữ lại (giả lập)</small><b>" + tien(g1) + "</b></div></div>" +
                    '<div class="dt-the" style="overflow:auto"><h4>Theo dự án — bấm «Từng người» để xem chia trong dự án</h4>' + (ds.length ? '<table style="min-width:720px"><thead><tr><th>Dự án</th><th>Cơ sở</th><th class="so">Tỷ lệ</th><th class="so">Quỹ hiện tại</th><th class="so">Quỹ giả lập</th><th class="so">Chênh</th><th></th></tr></thead><tbody>' +
                        ds.map(function (x) { return "<tr><td><b>" + e(x.MaDuAn || "") + '</b><small class="dt-mu" style="display:block">' + e(x.TenDuAn || "") + "</small>" + (x.DaChot ? '<span class="dt-chip"><i class="fas fa-lock"></i> đã chốt</span>' : "") + (x.QuyNhapTay ? ' <span class="dt-chip" title="Quỹ A nhập tay — không đổi theo tỷ lệ / cơ sở">nhập tay</span>' : "") + "</td>" +
                            "<td>" + e(COSO[x.CoSoLoai1] || x.CoSoLoai1 || "") + '<small class="dt-mu" style="display:block">' + tien(x.CoSo1) + "</small></td>" + '<td class="so">' + so(x.TyLe0) + (+x.TyLe0 !== +x.TyLe1 ? " → " + so(x.TyLe1) : "") + ' %</td><td class="so">' + tien(x.Quy0) + '</td><td class="so"><b>' + tien(x.Quy1) + '</b></td><td class="so">' + chenh(x.Quy0, x.Quy1) + "</td>" +
                            '<td class="tcs-tt"><button type="button" class="dt-nut-td" data-gd-da="' + x._i + '">Từng người ›</button></td></tr>'; }).join("") + "</tbody></table>"
                        : '<div class="dt-rong">Không có dự án nào ở cấp này trong năm</div>') + "</div>";
            }
        }
        api("thuong-gialap-duan", { Lenh: "QUYEN" }).then(function (d) { S.q = d || {}; }, function () { S.q = {}; }).then(khung);
    }
    /* quyền xem tab: hỏi nhẹ một lần (bộ tham số tại ngày, không tính thưởng) — không quyền thì ẩn tab */
    function coQuyen() { var d = new URLSearchParams(location.search).get("duan"); return api("thuong-thamso", d ? { Lenh: "BO", DuAnId: d } : { Lenh: "BO" }).then(function (d) { return d.Quyen || 0; }, function () { return 0; }); }
    window.SBTCS = { mo: mo, coQuyen: coQuyen };
})();
