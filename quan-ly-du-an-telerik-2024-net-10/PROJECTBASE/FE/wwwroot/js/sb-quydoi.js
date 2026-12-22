/* =====================================================================================================
   SB QUY ĐỔI (05/12/2026) — CÁCH QUY ĐỔI CÔNG VIỆC → CHI PHÍ + NHÂN CÔNG. Mọi định nghĩa ở «Thiết lập công việc Dự Án» (CongViecController).
   - SBQuyDoi.ganPopup(host, {id, form})  : mục «Cách quy đổi» trong popup Thêm / Sửa công việc (lưu cùng nút Lưu của popup).
   - SBQuyDoi.moBaoCao({CongViecId?})      : «Quy đổi chi phí – nhân công» thực tế theo dự án × công việc.
   API: POST /CongViec/QuyDoiApi/{doc|ls|baocao|luu|phuchoi} → SP dbo.sp_DM_CONGVIEC_QUYDOI. Bộ máy tính chung dbo.fn_CL_QuyDoi
   (chấm công, bảng lương, chuyển khoản, chi phí dự án) — xem DOCUMENTS/DuAn/quydoi_congviec_05-12.sql.
   ===================================================================================================== */
(function () {
    "use strict";
    var API = "/CongViec/QuyDoiApi/";
    var CACH = [
        { k: "GIO", t: "Theo giờ / ngày công", i: "fa-clock", loai: 1, muc: "Mức công / ngày (đ)",
          f: "Tiền = giờ ÷ giờ công × mức công / ngày (+ giờ OT × hệ số OT / chủ nhật)" },
        { k: "SANLUONG", t: "Theo sản lượng", i: "fa-boxes", loai: 2, muc: "Mức công / định mức (đ)",
          f: "Tiền = sản lượng ÷ định mức × mức công (+ sản lượng OT × hệ số)" },
        { k: "GOI", t: "Khoán trọn gói / người", i: "fa-box", loai: 2, muc: "Tiền khoán / 1 gói (đ)",
          f: "Tiền = số gói × tiền khoán 1 gói — dùng khi chưa hình dung được định mức cụ thể" },
        { k: "KY", t: "Khoán theo thời gian", i: "fa-calendar-alt", loai: 1, muc: "Tiền khoán / 1 kỳ (đ)",
          f: "Tiền = giờ ÷ giờ công ÷ số ngày công chuẩn của kỳ × tiền khoán 1 kỳ (tháng / tuần / đợt) — làm thiếu ngày thì quy đổi theo ngày thực làm" },
        { k: "BACTHANG", t: "Sản lượng lũy tiến", i: "fa-chart-line", loai: 2, muc: "Mức công / định mức (đ)",
          f: "Đơn giá cơ sở = mức công ÷ định mức; phần sản lượng vượt mỗi mốc nhân hệ số của bậc (khuyến khích vượt định mức)" },
        { k: "TYLE", t: "Theo % giá trị", i: "fa-percent", loai: 2, muc: "Tỷ lệ % trên giá trị",
          f: "Nhập sản lượng = giá trị nghiệm thu / doanh thu (đ); tiền = giá trị × tỷ lệ % (hoa hồng, % khối lượng hoàn thành)" },
        { k: "KHOANDUAN", t: "Khoán cả dự án", i: "fa-project-diagram", loai: 1, muc: "Mức công tạm tính / ngày (đ)",
          f: "Khoán một cục cho cả dự án: tổng tiền khoán chia cho người lao động theo giờ / sản lượng / ngày đã làm; tháng đã chốt giữ nguyên, phần còn lại chia lại → tổng luôn bằng tiền khoán" },
        { k: "CHIPHI", t: "Khoản chi phí", i: "fa-receipt", loai: 2, muc: "Đơn giá / đơn vị (đ)",
          f: "Mua sắm, thuê mướn, vận chuyển, phí – lệ phí, cầu đường, ăn ở… ghi ngay khi chấm công: tiền = số lượng × đơn giá, không tính công; để trống đơn giá khi giá thay đổi từng lần → người nhập ghi thẳng số tiền ở ô sản lượng; đính kèm chứng từ minh chứng tuỳ chọn / bắt buộc" }
    ];
    function cach(k) { for (var i = 0; i < CACH.length; i++) if (CACH[i].k === k) return CACH[i]; return CACH[0]; }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v, d) { if (v == null || v === "" || isNaN(v)) return ""; return Number(v).toLocaleString("vi-VN", { maximumFractionDigits: d == null ? 0 : d }); }
    function docSo(s) { if (s == null) return null; s = String(s).trim().replace(/\./g, "").replace(/\s/g, "").replace(",", "."); if (s === "") return null; var n = Number(s); return isNaN(n) ? null : n; }
    function bao(m, loi) { if (window.toastr) toastr[loi ? "error" : "success"](m); else if (loi && typeof showErrorNotify === "function") showErrorNotify(m); else if (!loi && typeof showSuccessNotify === "function") showSuccessNotify(m); else alert(m); }
    function goi(lenh, d) {
        return fetch(API + lenh, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(d || {}), credentials: "same-origin" })
            .then(function (r) { if (r.status === 401 || r.status === 403) throw new Error("Phiên đăng nhập đã hết hoặc không có quyền màn Công việc."); return r.json(); },
                  function () { throw new Error("Không kết nối được máy chủ."); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Lỗi máy chủ."); return r.Data; });
    }

    /* ---------- tính thử (trùng dbo.fn_CL_QuyDoi) ---------- */
    function tinh(st, v) {
        var c = st.Cach, gc = v.gc > 0 ? v.gc : (st.GioCong > 0 ? st.GioCong : 8), nc = st.NgayChuan > 0 ? st.NgayChuan : 26,
            mc = v.mc || 0, tg = v.tg || 0, ot = v.ot || 0, kl = v.kl || 0, okl = v.okl || 0, hs = v.hs || 1.3,
            dm = c === "GOI" && !(v.dm > 0) ? 1 : (v.dm || 0), dg, th, tot, cong;
        if (c === "GIO") dg = mc / gc; else if (c === "KY") dg = mc / nc / gc; else if (c === "TYLE") dg = mc / 100; else if (c === "CHIPHI") dg = mc > 0 ? mc : 1; else if (c === "KHOANDUAN") dg = mc / gc; else dg = dm > 0 ? mc / dm : 0;
        if (c === "GIO" || c === "KY" || c === "KHOANDUAN") { th = tg * dg; tot = ot * dg * hs; }
        else if (c === "BACTHANG") {
            var b = (st.BacThang || []).slice().sort(function (a, b2) { return a.Tu - b2.Tu; }); th = 0;
            if (!b.length) th = kl * dg; else b.forEach(function (x, i) { var den = i + 1 < b.length ? b[i + 1].Tu : null; if (kl > x.Tu) th += ((den == null || kl < den ? kl : den) - x.Tu) * dg * (x.HeSo == null ? 1 : x.HeSo); });
            tot = okl * dg * hs;
        } else if (c === "CHIPHI") { th = kl * dg; tot = okl * dg; }
        else { th = kl * dg; tot = okl * dg * hs; }
        cong = c === "CHIPHI" ? 0 : ((c === "SANLUONG" || c === "BACTHANG") && dm > 0 ? (kl + okl) / dm : (tg + ot) / gc);
        return { dg: dg, th: th, tot: tot, tong: th + tot, cong: cong };
    }

    /* ---------- CSS (biến theme, nút trắng chữ màu, ≥41px) ---------- */
    function css() {
        if (document.getElementById("sbQuyDoiCss")) return;
        var s = document.createElement("style"); s.id = "sbQuyDoiCss";
        s.textContent = [
            ".sqd{--qd-c:var(--primary-color,#4f46e5);--qd-vien:color-mix(in srgb,var(--qd-c) 14%,#e5e7eb);--qd-mo:#6b7280;--qd-loi:#b91c1c;--qd-nhat:color-mix(in srgb,var(--qd-c) 7%,#fff);font-size:14px;display:flex;flex-direction:column;gap:10px;min-width:0}",
            ".sqd *{box-sizing:border-box}",
            ".sqd .qd-tieude{display:flex;align-items:center;gap:8px;flex-wrap:wrap;font-weight:700}.sqd .qd-tieude span{flex:1 1 auto}",
            ".sqd .qd-chips{display:grid;grid-template-columns:repeat(auto-fill,minmax(190px,1fr));gap:8px}",
            ".sqd .qd-chip{min-height:41px;padding:6px 10px;border:1px solid var(--qd-vien);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);cursor:pointer;display:flex;align-items:center;gap:8px;text-align:left;color:inherit;line-height:1.25}",
            ".sqd .qd-chip i{color:var(--qd-c);width:18px;text-align:center}.sqd .qd-chip.on{border-color:var(--qd-c);background:var(--primary-color-soft,var(--qd-nhat));color:var(--qd-c);font-weight:600}",
            ".sqd .qd-cong{color:var(--qd-mo);font-size:13px;line-height:1.5;background:var(--qd-nhat);border-radius:var(--sb-bo-o,8px);padding:8px 10px}",
            ".sqd .qd-hang{display:flex;flex-wrap:wrap;gap:8px 12px;align-items:flex-end}",
            ".sqd .qd-o{display:flex;flex-direction:column;gap:4px;flex:1 1 160px;min-width:0}.sqd .qd-o label{margin:0;font-size:13px;color:var(--qd-mo)}",
            ".sqd input.qd-i,.sqd select.qd-i{min-height:41px;border:1px solid var(--qd-vien);border-radius:var(--sb-bo-o,8px);padding:6px 10px;background:var(--bg-card, #fff);width:100%;min-width:0;color:inherit}",
            ".sqd input.qd-i.so{text-align:right}",
            ".sqd .qd-nut{min-height:41px;padding:6px 14px;border:1px solid var(--qd-vien);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);color:var(--qd-c);cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:6px;white-space:nowrap;min-width:max-content}",
            ".sqd .qd-nut:hover{border-color:var(--qd-c)}.sqd .qd-nut.do{color:var(--qd-loi)}.sqd .qd-nut.nho{min-height:36px;padding:4px 10px}",
            ".sqd .qd-bang{overflow:auto;border:1px solid var(--qd-vien);border-radius:var(--sb-bo-khung,10px)}",
            ".sqd table{border-collapse:separate;border-spacing:0;width:100%}.sqd th,.sqd td{border-bottom:1px solid var(--border-color, #eef0f3);padding:6px 8px;vertical-align:middle;background:var(--bg-card, #fff)}",
            ".sqd thead th{position:sticky;top:0;background:var(--bg-body, #f8fafc);font-weight:600;white-space:nowrap;z-index:1}.sqd td.s,.sqd th.s{text-align:right;white-space:nowrap}",
            ".sqd tfoot td{font-weight:700;background:var(--bg-body, #f8fafc);position:sticky;bottom:0}",
            ".sqd td input.qd-i{min-height:36px}.sqd .qd-rong{padding:24px;text-align:center;color:var(--qd-mo)}",
            ".sqd .qd-kq{display:flex;flex-wrap:wrap;gap:8px 16px;font-size:13px}.sqd .qd-kq b{color:var(--qd-c)}",
            ".sqd .qd-loi{color:var(--qd-loi);font-size:13px}",
            ".sqd .qd-radio{display:flex;flex-wrap:wrap;gap:8px}.sqd .qd-radio label{display:inline-flex;align-items:center;gap:6px;min-height:41px;padding:6px 12px;border:1px solid var(--qd-vien);border-radius:999px;cursor:pointer;margin:0;font-size:14px;color:inherit}",
            ".sqd .qd-radio input{width:18px;height:18px}.sqd .qd-radio label.on{border-color:var(--qd-c);color:var(--qd-c);background:var(--qd-nhat)}",
            ".qd-nen{position:fixed;inset:0;z-index:10070;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}",
            ".qd-hop{background:var(--background-color-1,#fff);border-radius:var(--sb-bo-khung,10px);width:min(1300px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}",
            ".qd-hop.nho{width:min(760px,100%)}",
            ".qd-dau{display:flex;align-items:center;gap:10px;padding:10px 14px;border-bottom:1px solid var(--border-color, #e5e7eb)}.qd-dau h5{margin:0;font-weight:700;flex:1 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}",
            ".qd-xx{width:41px;height:41px;border:0;background:transparent;font-size:22px;line-height:1;cursor:pointer;color:var(--text-muted, #6b7280);border-radius:8px}.qd-xx:hover{background:var(--bg-body, #f3f4f6)}",
            ".qd-than{padding:12px 14px;overflow:auto;min-height:0}",
            ".qd-hop .qd-bang{min-height:413px;max-height:calc(100vh - 260px)}",
            ".qd-than.qd-bc{display:flex;flex-direction:column;flex:1 1 auto}.qd-bc .qd-bang{flex:1 1 auto;max-height:none}.qd-hop.cao{height:calc(100vh - 32px)}",
            ".sqd .qd-tab{display:flex;align-items:center;gap:4px;border-bottom:1px solid var(--border-color, #e5e7eb);overflow-x:auto}.sqd .qd-tab button{min-height:41px;padding:6px 14px;border:0;border-bottom:2px solid transparent;background:none;color:var(--qd-mo);font-weight:600;white-space:nowrap;cursor:pointer;margin-bottom:-1px}",
            ".sqd .qd-tab button.on{color:var(--qd-c);border-bottom-color:var(--qd-c)}.sqd .qd-i-goiy{margin-left:auto;color:var(--qd-c);padding:0 8px;cursor:help}",
            ".qd-bc>*:not(.qd-bang){flex:0 0 auto}.qd-bc .qd-loc .qd-o:last-child{align-self:flex-end}.qd-bc [data-k=bang] td:nth-child(1){min-width:170px}.qd-bc [data-k=bang] td:nth-child(2){min-width:220px}.qd-bc [data-k=bang] td:nth-child(3){white-space:nowrap}",
            "@media (max-width:767.98px){.qd-nen{padding:0}.qd-hop,.qd-hop.nho{width:100%;max-height:100%;height:100%;border-radius:0}.sqd .qd-chips{grid-template-columns:1fr 1fr}.sqd .qd-o{flex:1 1 100%}.qd-bc .qd-loc .qd-o:nth-child(2),.qd-bc .qd-loc .qd-o:nth-child(3){flex:1 1 calc(50% - 6px)}.qd-bc .qd-loc .qd-o:last-child .qd-nut{width:100%}}"
        ].join("\n");
        document.head.appendChild(s);
    }
    function hop(tieuDe, nho) {
        css();
        var nen = document.createElement("div"); nen.className = "qd-nen";
        nen.innerHTML = "<div class='qd-hop" + (nho ? " nho" : "") + "' role='dialog' aria-modal='true'><div class='qd-dau'><h5></h5><button type='button' class='qd-xx' aria-label='Đóng' title='Đóng (Esc)'>×</button></div><div class='qd-than sqd'></div></div>";
        nen.querySelector("h5").textContent = tieuDe;
        document.body.appendChild(nen);
        var o = { nen: nen, than: nen.querySelector(".qd-than") };
        var esc1 = function (e) { if (e.key === "Escape" && nen.parentNode && nen === Array.prototype.slice.call(document.querySelectorAll(".qd-nen")).pop()) { e.stopPropagation(); o.dong(); } };
        o.dong = function () { document.removeEventListener("keydown", esc1, true); if (nen.parentNode) nen.remove(); };
        nen.querySelector(".qd-xx").onclick = o.dong;
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) o.dong(); });
        document.addEventListener("keydown", esc1, true);
        return o;
    }

    /* ---------- MỤC «CÁCH QUY ĐỔI» TRONG POPUP CÔNG VIỆC ---------- */
    var choLuu = null, choHeSo = null;   // ảnh chụp định nghĩa lúc bấm Lưu — gửi sau khi công việc lưu xong
    if (window.jQuery) jQuery(document).off("ajaxSuccess.sbqd").on("ajaxSuccess.sbqd", function (e, xhr, o, d) {
        if ((!choLuu && !choHeSo) || !o || !/\/CongViec\/Post/i.test(o.url || "") || !d || !d.IsSuccess) return;
        // 10/12/2026: hệ số OT / CN mặc định của công việc — lệnh riêng «heso»
        if (choHeSo) { var h = choHeSo; choHeSo = null; goi("heso", h).then(function () { bao("Đã lưu hệ số OT / CN mặc định của công việc."); }, function (er) { bao("Hệ số OT / CN chưa lưu: " + er.message, true); }); }
        if (!choLuu) return;
        var p = choLuu; choLuu = null;
        goi("luu", p).then(function () { bao("Đã lưu cách quy đổi: " + cach(p.Cach).t); }, function (er) { bao("Công việc đã lưu nhưng cách quy đổi chưa lưu: " + er.message, true); });
    });

    function ganPopup(host, opt) {
        css(); opt = opt || {};
        var el = host && host.jquery ? host[0] : host; if (!el) return;
        var $f = window.jQuery ? jQuery(opt.form || "#frmCongViec") : null;
        var st = { Cach: "GIO", GioCong: 8, NgayChuan: 26, TenKy: "tháng", ChiaTheo: "GIO", BacThang: [{ Tu: 0, HeSo: 1 }], GhiChu: "", TraNguoiLD: 1, ChungTu: 0, Khoan: [] },
            goc = "", hsGoc = "[null,null]", duAn = [], cv = null, nhanMuc = null, nhanMucGoc = "";
        el.innerHTML = "<div class='sqd'><div class='qd-rong'>Đang tải cách quy đổi…</div></div>";
        var w = function (id, k) { return window.jQuery ? jQuery("#" + id).data(k) : null; };
        if ($f) { nhanMuc = $f.find("#MucCongMin").closest("[class^='col']").find("label").first(); nhanMucGoc = nhanMuc.text(); }

        function chup() { return JSON.stringify({ Cach: st.Cach, GioCong: st.GioCong, NgayChuan: st.NgayChuan, TenKy: st.TenKy, ChiaTheo: st.ChiaTheo, BacThang: st.BacThang, GhiChu: st.GhiChu, TraNguoiLD: st.TraNguoiLD, ChungTu: st.ChungTu, Khoan: st.Khoan.map(function (k) { return [k.Id, k.DuAnId, k.TongTien, k.TuNgay, k.DenNgay, k.GhiChu, k.Xoa]; }) }); }
        function macDinh() {
            var l = w("LoaiChamCongId", "kendoDropDownList"), loai = l ? String(l.value()) : "1";
            var goi1 = loai === "2" && Number((w("DonVi", "kendoNumericTextBox") || { value: function () { return 0; } }).value()) === 1 && /^gói/i.test((window.jQuery && jQuery("#DinhMuc").val()) || "");
            return goi1 ? "GOI" : loai === "2" ? "SANLUONG" : "GIO";
        }
        function apForm() {   // đồng bộ ô của popup theo cách quy đổi
            var c = cach(st.Cach);
            if (nhanMuc) nhanMuc.text(c.muc);
            var l = w("LoaiChamCongId", "kendoDropDownList");
            var loai = st.Cach === "KHOANDUAN" && st.ChiaTheo === "SANLUONG" ? 2 : c.loai;
            if (l && String(l.value()) !== String(loai)) l.value(String(loai));
            var ck = window.jQuery && jQuery("#cvKhoanGoi");
            if (ck && ck.length && ck.prop("checked") !== (st.Cach === "GOI")) ck.prop("checked", st.Cach === "GOI").trigger("change");
        }

        function veKhoan() {
            var ds = st.Khoan.filter(function (k) { return !k.Xoa; });
            var opts = function (v) { return "<option value=''>— Chọn dự án —</option>" + duAn.map(function (d) { return "<option value='" + d.Id + "'" + (String(d.Id).toLowerCase() === String(v || "").toLowerCase() ? " selected" : "") + ">" + esc(d.MaDuAn + " · " + d.TenDuAn) + "</option>"; }).join(""); };
            return "<div class='qd-bang'><table><thead><tr><th style='min-width:240px'>Dự án</th><th class='s' style='min-width:150px'>Tổng tiền khoán (đ)</th><th>Từ ngày</th><th>Đến ngày</th><th style='min-width:160px'>Ghi chú</th><th class='s'>Đã chia</th><th></th></tr></thead><tbody>" +
                (ds.length ? st.Khoan.map(function (k, i) {
                    if (k.Xoa) return "";
                    return "<tr data-i='" + i + "'><td><select class='qd-i' data-kh='DuAnId'>" + opts(k.DuAnId) + "</select></td>" +
                        "<td><input class='qd-i so' data-kh='TongTien' inputmode='numeric' value='" + esc(so(k.TongTien)) + "'></td>" +
                        "<td><input type='date' class='qd-i' data-kh='TuNgay' value='" + esc(k.TuNgay || "") + "'></td><td><input type='date' class='qd-i' data-kh='DenNgay' value='" + esc(k.DenNgay || "") + "'></td>" +
                        "<td><input class='qd-i' data-kh='GhiChu' maxlength='500' value='" + esc(k.GhiChu || "") + "'></td>" +
                        "<td class='s'>" + (k.Id ? so(k.DaChia) + "<div class='qd-cong' style='padding:2px 6px;background:none'>" + (k.SoNguoi || 0) + " người · " + (k.SoDong || 0) + " dòng</div>" : "<span class='qd-cong' style='background:none'>mới</span>") + "</td>" +
                        "<td><button type='button' class='qd-nut do nho' data-l='xoakhoan' title='Xoá dòng khoán'><i class='fas fa-trash-alt'></i></button></td></tr>";
                }).join("") : "<tr><td colspan='7' class='qd-rong'>Chưa có dự án khoán — bấm «＋ Dự án khoán».</td></tr>") +
                "</tbody></table></div><div><button type='button' class='qd-nut' data-l='themkhoan'><i class='fas fa-plus'></i> Dự án khoán</button></div>";
        }
        function veBac() {
            return "<div class='qd-bang'><table><thead><tr><th class='s'>Từ sản lượng (mốc)</th><th class='s'>Hệ số đơn giá</th><th></th></tr></thead><tbody>" +
                st.BacThang.map(function (b, i) {
                    return "<tr data-b='" + i + "'><td><input class='qd-i so' data-bt='Tu' inputmode='decimal' value='" + esc(so(b.Tu, 2)) + "'" + (i === 0 ? " readonly title='Bậc đầu luôn từ 0'" : "") + "></td>" +
                        "<td><input class='qd-i so' data-bt='HeSo' inputmode='decimal' value='" + esc(so(b.HeSo, 3)) + "'></td><td>" + (i ? "<button type='button' class='qd-nut do nho' data-l='xoabac'><i class='fas fa-trash-alt'></i></button>" : "") + "</td></tr>";
                }).join("") + "</tbody></table></div><div><button type='button' class='qd-nut' data-l='thembac'><i class='fas fa-plus'></i> Thêm bậc</button></div>";
        }
        function ve() {
            var c = cach(st.Cach), h = [];
            h.push("<div class='qd-tieude'><span><i class='fas fa-exchange-alt'></i> Cách quy đổi</span>" +
                (cv ? "<button type='button' class='qd-nut nho' data-l='baocao'><i class='fas fa-table'></i> Quy đổi thực tế</button><button type='button' class='qd-nut nho' data-l='ls'><i class='fas fa-history'></i> Lịch sử" + (cv.SoLanLuu ? " (" + cv.SoLanLuu + ")" : "") + "</button>" : "") + "</div>");
            h.push("<div class='qd-chips' role='radiogroup'>" + CACH.map(function (x) { return "<button type='button' role='radio' aria-checked='" + (x.k === st.Cach) + "' class='qd-chip" + (x.k === st.Cach ? " on" : "") + "' data-c='" + x.k + "'><i class='fas " + x.i + "'></i><span>" + esc(x.t) + "</span></button>"; }).join("") + "</div>");
            h.push("<div class='qd-cong'><b>" + esc(c.t) + ":</b> " + esc(c.f) + "</div>");
            var o = [];
            // 10/12/2026 (chủ dự án): hệ số OT / CN MẶC ĐỊNH theo công việc; người quản lý chấm công vẫn sửa riêng từng người ở «Nhân lực dự án»
            if (st.Cach !== "CHIPHI" && st.Cach !== "TYLE" && st.Cach !== "GOI") o.push("<div class='qd-o'><label>Hệ số OT mặc định</label><input class='qd-i so' data-k='HeSoOT' inputmode='decimal' placeholder='1,3' value='" + esc(st.HeSoOT != null ? so(st.HeSoOT, 2) : "") + "' title='Tiền phần làm thêm = số OT × đơn giá × hệ số. Để trống = 1,3. Hệ số riêng của người trong dự án (Nhân lực dự án) được ưu tiên.'></div>" +
                "<div class='qd-o'><label>Hệ số CN mặc định</label><input class='qd-i so' data-k='HeSoCN' inputmode='decimal' placeholder='1,3' value='" + esc(st.HeSoCN != null ? so(st.HeSoCN, 2) : "") + "' title='Ngày Chủ nhật: phần OT nhân hệ số CN thay hệ số OT. Để trống = 1,3.'></div>");
            if (st.Cach !== "CHIPHI") o.push("<div class='qd-o'><label>Giờ công / 1 công (giờ)</label><input class='qd-i so' data-k='GioCong' inputmode='decimal' value='" + esc(so(st.GioCong, 2)) + "' title='Mặc định 8 — sửa được từng dòng khi chấm công'></div>");
            if (st.Cach === "KY") o.push("<div class='qd-o'><label>Kỳ khoán</label><select class='qd-i' data-k='TenKy'>" + ["tháng", "tuần", "quý", "đợt"].map(function (x) { return "<option" + (x === st.TenKy ? " selected" : "") + ">" + x + "</option>"; }).join("") + "</select></div>" +
                "<div class='qd-o'><label>Số ngày công chuẩn / kỳ</label><input class='qd-i so' data-k='NgayChuan' inputmode='decimal' value='" + esc(so(st.NgayChuan, 2)) + "'></div>");
            if (st.Cach === "KHOANDUAN") o.push("<div class='qd-o' style='flex:2 1 320px'><label>Chia tiền khoán cho người lao động theo</label><div class='qd-radio'>" +
                [["GIO", "Giờ làm (OT × hệ số)"], ["SANLUONG", "Sản lượng"], ["NGAY", "Số ngày có mặt"]].map(function (x) { return "<label class='" + (st.ChiaTheo === x[0] ? "on" : "") + "'><input type='radio' name='qdChia' value='" + x[0] + "'" + (st.ChiaTheo === x[0] ? " checked" : "") + ">" + x[1] + "</label>"; }).join("") + "</div></div>");
            if (st.Cach === "CHIPHI") o.push("<div class='qd-o' style='flex:2 1 320px'><label>Ai trả khoản này</label><div class='qd-radio'>" +
                [[1, "Người lao động ứng trước → hoàn trả vào lương"], [0, "Công ty chi trực tiếp (chỉ vào chi phí dự án)"]].map(function (x) { return "<label class='" + (Number(st.TraNguoiLD) === x[0] ? "on" : "") + "'><input type='radio' name='qdTra' value='" + x[0] + "'" + (Number(st.TraNguoiLD) === x[0] ? " checked" : "") + ">" + x[1] + "</label>"; }).join("") + "</div></div>");
            o.push("<div class='qd-o' style='flex:2 1 320px'><label>Chứng từ minh chứng khi ghi nhận</label><div class='qd-radio'>" +
                [[0, "Không cần"], [1, "Khuyến khích đính kèm"], [2, "Bắt buộc — chặn lưu khi chưa đính kèm"]].map(function (x) { return "<label class='" + (Number(st.ChungTu) === x[0] ? "on" : "") + "'><input type='radio' name='qdCt' value='" + x[0] + "'" + (Number(st.ChungTu) === x[0] ? " checked" : "") + ">" + x[1] + "</label>"; }).join("") + "</div></div>");
            h.push("<div class='qd-hang'>" + o.join("") + "</div>");
            if (st.Cach === "BACTHANG") h.push(veBac());
            if (st.Cach === "KHOANDUAN") h.push(veKhoan());
            h.push("<div class='qd-hang'><div class='qd-o' style='flex:1 1 100%'><label>Ghi chú cách quy đổi</label><input class='qd-i' data-k='GhiChu' maxlength='500' value='" + esc(st.GhiChu || "") + "' placeholder='Ví dụ: áp dụng cho hợp đồng khoán gọn số hoá; hệ số bậc theo quy chế…'></div></div>");
            // tính thử
            h.push("<details><summary style='cursor:pointer;min-height:32px;color:var(--qd-c)'><i class='fas fa-calculator'></i> Tính thử</summary><div class='qd-hang' style='margin-top:8px'>" +
                (st.Cach === "GIO" || st.Cach === "KY" || st.Cach === "KHOANDUAN" ? "<div class='qd-o'><label>Giờ làm</label><input class='qd-i so' data-t='tg' value='8'></div><div class='qd-o'><label>Giờ OT</label><input class='qd-i so' data-t='ot' value='0'></div>"
                    : "<div class='qd-o'><label>" + (st.Cach === "TYLE" ? "Giá trị (đ)" : st.Cach === "GOI" ? "Số gói" : "Sản lượng / số lượng") + "</label><input class='qd-i so' data-t='kl' value='" + (st.Cach === "TYLE" ? "10.000.000" : st.Cach === "GOI" || st.Cach === "CHIPHI" ? "1" : "3.000") + "'></div>" +
                      (st.Cach === "CHIPHI" || st.Cach === "TYLE" || st.Cach === "GOI" ? "" : "<div class='qd-o'><label>Sản lượng OT</label><input class='qd-i so' data-t='okl' value='0'></div>")) +
                "<div class='qd-o'><label>" + esc(c.muc) + "</label><input class='qd-i so' data-t='mc' value=''></div><div class='qd-o' style='flex:2 1 260px'><label>Kết quả</label><div class='qd-kq' data-k='kq'></div></div></div>" +
                (st.Cach === "KHOANDUAN" ? "<div class='qd-cong'>Khoán cả dự án: số chính thức do hệ thống chia khi chấm công (tổng khoán − phần tháng đã chốt) ÷ tổng giờ / sản lượng còn mở; ở đây chỉ tính tạm theo mức công / ngày.</div>" : "") + "</details>");
            h.push("<div class='qd-loi' data-k='loi'></div>");
            el.innerHTML = "<div class='sqd'>" + h.join("") + "</div>";
            var mc = el.querySelector("[data-t='mc']"); if (mc) { var m = w("MucCongMin", "kendoNumericTextBox"); mc.value = so(m && m.value()) || (st.Cach === "TYLE" ? "2" : ""); }
            tinhThu();
        }
        function tinhThu() {
            var kq = el.querySelector("[data-k='kq']"); if (!kq) return;
            var g = function (t) { var x = el.querySelector("[data-t='" + t + "']"); return x ? (docSo(x.value) || 0) : 0; };
            var dm = docSo(window.jQuery ? (w("DonVi", "kendoNumericTextBox") || { value: function () { return 0; } }).value() : 0) || 0;
            var r = tinh(st, { tg: g("tg"), ot: g("ot"), kl: g("kl"), okl: g("okl"), mc: g("mc"), dm: dm, gc: 0, hs: 1.3 });
            kq.innerHTML = "<span>Đơn giá <b>" + so(r.dg, 2) + "</b></span><span>Thường <b>" + so(r.th) + "</b></span><span>OT <b>" + so(r.tot) + "</b></span><span>Thành tiền <b>" + so(r.tong) + " đ</b></span><span>Công quy đổi <b>" + so(r.cong, 2) + "</b></span>";
        }
        function loi(m) { var x = el.querySelector("[data-k='loi']"); if (x) x.textContent = m || ""; return !m; }
        function kiem() {
            if (st.GioCong != null && (st.GioCong <= 0 || st.GioCong > 24)) return loi("Giờ công / 1 công phải trong khoảng 0 – 24.");
            if ((st.HeSoOT != null && !(st.HeSoOT >= 1 && st.HeSoOT <= 5)) || (st.HeSoCN != null && !(st.HeSoCN >= 1 && st.HeSoCN <= 5))) return loi("Hệ số OT / CN phải trong khoảng 1 – 5 (để trống = 1,3).");
            if (st.Cach === "KY" && !(st.NgayChuan > 0 && st.NgayChuan <= 366)) return loi("Khoán theo thời gian: nhập số ngày công chuẩn của kỳ (vd tháng 26, tuần 6).");
            if (st.Cach === "BACTHANG") { for (var i = 0; i < st.BacThang.length; i++) { var b = st.BacThang[i]; if (b.Tu == null || b.Tu < 0 || b.HeSo == null || b.HeSo < 0 || b.HeSo > 10) return loi("Bậc lũy tiến: mốc ≥ 0, hệ số 0 – 10."); } }
            if (st.Cach === "KHOANDUAN") { var ds = st.Khoan.filter(function (k) { return !k.Xoa; }); for (var j = 0; j < ds.length; j++) { var k = ds[j]; if (!k.DuAnId) return loi("Khoán cả dự án: chọn dự án cho mọi dòng."); if (k.TongTien == null || k.TongTien < 0) return loi("Khoán cả dự án: nhập tổng tiền khoán."); if (k.TuNgay && k.DenNgay && k.DenNgay < k.TuNgay) return loi("Khoán cả dự án: đến ngày phải sau từ ngày."); } }
            return loi("");
        }
        function goiLuu() {
            var p = { Cach: st.Cach, GioCong: st.GioCong, NgayChuan: st.NgayChuan, TenKy: st.TenKy, ChiaTheo: st.ChiaTheo, BacThang: st.Cach === "BACTHANG" ? st.BacThang : null,
                      GhiChu: st.GhiChu, TraNguoiLD: st.TraNguoiLD, ChungTu: st.ChungTu,
                      Khoan: st.Khoan.filter(function (k) { return k.Id || !k.Xoa; }).map(function (k) { return { Id: k.Id || null, DuAnId: k.DuAnId, TongTien: k.TongTien, TuNgay: k.TuNgay || null, DenNgay: k.DenNgay || null, GhiChu: k.GhiChu || null, Xoa: k.Xoa ? 1 : 0 }; }) };
            if (cv && cv.Id) p.CongViecId = cv.Id; else p.Ma = (window.jQuery && jQuery("#Ma").val()) || "";
            return p;
        }

        el.addEventListener("click", function (e) {
            var b = e.target.closest("[data-c],[data-l]"); if (!b || !el.contains(b)) return;
            if (b.dataset.c) { st.Cach = b.dataset.c; if (st.Cach === "BACTHANG" && !st.BacThang.length) st.BacThang = [{ Tu: 0, HeSo: 1 }]; ve(); apForm(); return; }
            var l = b.dataset.l, tr = b.closest("tr");
            if (l === "themkhoan") { st.Khoan.push({ DuAnId: "", TongTien: null, TuNgay: "", DenNgay: "", GhiChu: "" }); ve(); }
            else if (l === "xoakhoan") { var k = st.Khoan[+tr.dataset.i]; if (k.Id) { if (!confirm("Bỏ khoán dự án này? Tiền đã chia ở dòng chưa chốt sẽ được tính lại khi Lưu.")) return; k.Xoa = true; } else st.Khoan.splice(+tr.dataset.i, 1); ve(); }
            else if (l === "thembac") { var cuoi = st.BacThang[st.BacThang.length - 1]; st.BacThang.push({ Tu: (cuoi ? cuoi.Tu : 0) + 1000, HeSo: (cuoi ? cuoi.HeSo : 1) + 0.2 }); ve(); }
            else if (l === "xoabac") { st.BacThang.splice(+tr.dataset.b, 1); ve(); }
            else if (l === "ls") moLichSu(cv, function (d) { napDoc(d); });
            else if (l === "baocao") moBaoCao({ CongViecId: cv.Id, ten: cv.TenGoi });
        });
        el.addEventListener("change", function (e) {
            var t = e.target;
            if (t.name === "qdChia") { st.ChiaTheo = t.value; ve(); apForm(); return; }
            if (t.name === "qdTra") { st.TraNguoiLD = +t.value; ve(); return; }
            if (t.name === "qdCt") { st.ChungTu = +t.value; ve(); return; }
            if (t.dataset.k === "TenKy") { st.TenKy = t.value; st.NgayChuan = { "tháng": 26, "tuần": 6, "quý": 78 }[t.value] || st.NgayChuan; ve(); return; }
            if (t.dataset.kh) { var k = st.Khoan[+t.closest("tr").dataset.i]; k[t.dataset.kh] = t.dataset.kh === "TongTien" ? docSo(t.value) : t.value; if (t.dataset.kh === "TongTien") t.value = so(k.TongTien); kiem(); return; }
            if (t.dataset.bt) { var b = st.BacThang[+t.closest("tr").dataset.b]; b[t.dataset.bt] = docSo(t.value); tinhThu(); kiem(); return; }
        });
        el.addEventListener("input", function (e) {
            var t = e.target;
            if (t.dataset.k === "GioCong") { st.GioCong = docSo(t.value); tinhThu(); }
            else if (t.dataset.k === "NgayChuan") { st.NgayChuan = docSo(t.value); tinhThu(); }
            else if (t.dataset.k === "GhiChu") st.GhiChu = t.value;
            else if (t.dataset.k === "HeSoOT" || t.dataset.k === "HeSoCN") { st[t.dataset.k] = t.value.trim() === "" ? null : docSo(t.value); kiem(); }
            else if (t.dataset.t) tinhThu();
        });

        // lưu cùng nút Lưu / Lưu và thêm của popup (đăng ký TRƯỚC handler sẵn có → kiểm lỗi được chặn trước khi gửi)
        if ($f && $f.length) {
            var chot = function (e) {
                if (!document.body.contains(el)) return;
                if (!kiem()) { e.preventDefault(); e.stopImmediatePropagation(); bao("Cách quy đổi chưa hợp lệ — xem dòng báo đỏ.", true); el.scrollIntoView({ block: "center" }); return false; }
                choLuu = chup() !== goc ? goiLuu() : null;
                if (JSON.stringify([st.HeSoOT, st.HeSoCN]) !== hsGoc) { choHeSo = { HeSoOT: st.HeSoOT, HeSoCN: st.HeSoCN }; if (cv && cv.Id) choHeSo.CongViecId = cv.Id; else choHeSo.Ma = (window.jQuery && jQuery("#Ma").val()) || ""; }
                else choHeSo = null;
            };
            $f.on("submit", chot);
            jQuery("#btnLuuTiep").on("click", chot);
        }
        function napDoc(d) {
            cv = d && d.CongViec || null; duAn = d && d.DuAn || [];
            var q = d && d.QuyDoi;
            // 08/12/2026 (chủ dự án): công việc ĐÃ định nghĩa quy đổi (q) → GIỮ NGUYÊN; công việc MỚI → mặc định «Theo giờ / ngày công»
            //   (nhập trực tiếp số liệu giờ công), KHÔNG tự chọn quy đổi theo sản lượng. Người dùng vẫn đổi cách khác được.
            st = { Cach: q ? q.Cach : "GIO", GioCong: q && q.GioCong != null ? q.GioCong : 8, NgayChuan: q && q.NgayChuan || 26, TenKy: q && q.TenKy || "tháng",
                   ChiaTheo: q && q.ChiaTheo || "GIO", BacThang: q && q.BacThang && q.BacThang.length ? q.BacThang : [{ Tu: 0, HeSo: 1 }], GhiChu: q && q.GhiChu || "",
                   TraNguoiLD: q && q.TraNguoiLD != null ? +q.TraNguoiLD : 1, ChungTu: q && q.ChungTu != null ? +q.ChungTu : 0,
                   HeSoOT: q && q.HeSoOT != null ? +q.HeSoOT : null, HeSoCN: q && q.HeSoCN != null ? +q.HeSoCN : null,
                   Khoan: (d && d.Khoan || []).map(function (k) { return { Id: k.Id, DuAnId: k.DuAnId, TongTien: k.TongTien, TuNgay: k.TuNgay || "", DenNgay: k.DenNgay || "", GhiChu: k.GhiChu || "", DaChia: k.DaChia, SoNguoi: k.SoNguoi, SoDong: k.SoDong }; }) };
            if (cv) cv.SoLanLuu = d.SoLanLuu;
            hsGoc = JSON.stringify([st.HeSoOT, st.HeSoCN]);
            goc = chup();   // chưa khai báo: mặc định theo «Loại chấm công» — chỉ lưu khi người dùng đổi
            ve(); apForm();
        }
        // bỏ ô «Khoán trọn gói» cũ (đã là một cách quy đổi)
        if (window.jQuery) jQuery("#cvKhoanGoi").closest(".row").hide();
        goi("doc", opt.id && opt.id !== "00000000-0000-0000-0000-000000000000" ? { CongViecId: opt.id } : {}).then(napDoc,
            function (er) { el.innerHTML = "<div class='sqd'><div class='qd-loi'>Không tải được cách quy đổi: " + esc(er.message) + " (công việc vẫn lưu được như cũ).</div></div>"; });
    }

    /* ---------- LỊCH SỬ + PHỤC HỒI THEO LẦN ---------- */
    function moLichSu(cv, sauPhucHoi) {
        if (!cv) return;
        var h = hop("Lịch sử cách quy đổi — " + (cv.Ma || "") + " · " + (cv.TenGoi || ""), true);
        h.than.innerHTML = "<div class='qd-rong'>Đang tải…</div>";
        function moTa(x) {
            if (!x) return "(chưa có)";
            if (x.Cach) return esc(cach(x.Cach).t) + (x.GioCong ? " · " + so(x.GioCong, 2) + " giờ/công" : "") + (x.NgayChuan ? " · " + so(x.NgayChuan) + " ngày/" + esc(x.TenKy || "kỳ") : "") + (x.ChiaTheo ? " · chia theo " + esc(x.ChiaTheo) : "") + (x.BacThang ? " · " + x.BacThang.length + " bậc" : "");
            return "Khoán " + so(x.TongTien) + " đ" + (x.TuNgay ? " từ " + esc(x.TuNgay) : "") + (x.DenNgay ? " đến " + esc(x.DenNgay) : "") + (x.IsDeleted == 1 ? " (đã bỏ)" : "");
        }
        function nap() {
            goi("ls", { CongViecId: cv.Id }).then(function (ds) {
                ds = ds || [];
                h.than.innerHTML = ds.length ? "<div class='qd-bang' style='min-height:0'><table><thead><tr><th>Thời gian</th><th>Người</th><th>Thay đổi (cũ → mới)</th><th></th></tr></thead><tbody>" + ds.map(function (l) {
                    return "<tr><td style='white-space:nowrap'>" + esc(l.ThoiGian) + "</td><td>" + esc(l.Nguoi) + "</td><td>" + (l.ChiTiet || []).map(function (c) { return "<div>" + (c.Loai === "KHOAN" ? "Khoán dự án: " : "Cách quy đổi: ") + moTa(c.Cu) + " → <b>" + moTa(c.Moi) + "</b></div>"; }).join("") + "</td>" +
                        "<td>" + (l.DaPhucHoi ? "<span class='qd-cong' style='background:none'>đã phục hồi</span>" : "<button type='button' class='qd-nut nho' data-lan='" + l.LanId + "'><i class='fas fa-undo'></i> Phục hồi</button>") + "</td></tr>";
                }).join("") + "</tbody></table></div>" : "<div class='qd-rong'>Chưa có lần đổi nào.</div>";
            }, function (er) { h.than.innerHTML = "<div class='qd-loi'>" + esc(er.message) + "</div>"; });
        }
        h.than.addEventListener("click", function (e) {
            var b = e.target.closest("[data-lan]"); if (!b) return;
            if (!confirm("Phục hồi về trước lần lưu này? Tiền khoán dự án sẽ được chia lại cho dòng chấm công chưa chốt.")) return;
            b.disabled = true;
            goi("phuchoi", { LanId: b.dataset.lan }).then(function (d) { bao("Đã phục hồi."); if (sauPhucHoi) sauPhucHoi(d); nap(); }, function (er) { b.disabled = false; bao(er.message, true); });
        });
        nap();
    }

    /* ---------- QUY ĐỔI THỰC TẾ: dự án × công việc → công, nhân công, khoản chi ---------- */
    function moBaoCao(o) {
        o = o || {};
        var h = hop("Quy đổi chi phí" + (o.ten ? " — " + o.ten : ""));
        var homNay = new Date(), tu = new Date(homNay.getFullYear(), homNay.getMonth() - (o.CongViecId ? 24 : 2), 1);
        var f = function (d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); };
        // 06/12/2026 (thiết kế lại): bộ lọc 1 hàng; 2 tab gạch chân «Dự án × công việc» | «Gợi ý định nghĩa»; giải thích chuyển vào ⓘ; bảng lấp đầy hộp
        h.than.classList.add("qd-bc"); h.nen.querySelector(".qd-hop").classList.add("cao");
        h.than.innerHTML = "<div class='qd-hang qd-loc'><div class='qd-o' style='flex:2 1 260px'><label>Dự án</label><select class='qd-i' data-k='da'><option value=''>Tất cả dự án</option></select></div>" +
            "<div class='qd-o'><label>Từ ngày</label><input type='date' class='qd-i' data-k='tu' value='" + f(tu) + "'></div><div class='qd-o'><label>Đến ngày</label><input type='date' class='qd-i' data-k='den' value='" + f(homNay) + "'></div>" +
            "<div class='qd-o' style='flex:0 0 auto'><button type='button' class='qd-nut' data-k='xem'><i class='fas fa-sync-alt'></i> Xem</button></div></div>" +
            (o.CongViecId ? "" : "<div class='qd-tab' role='tablist'><button type='button' role='tab' class='on' data-tab='bang'>Dự án × công việc</button><button type='button' role='tab' data-tab='goiy'>Gợi ý định nghĩa<span data-k='sogy'></span></button>" +
                "<i class='fas fa-info-circle qd-i-goiy' title='Công quy đổi = giờ ÷ giờ công (giờ / kỳ / khoán) hoặc sản lượng ÷ định mức (sản lượng / lũy tiến). Nhân công = tiền công; Khoản chi = mua sắm, thuê mướn… ghi khi chấm công. Gợi ý định nghĩa = khoản «Chi phí khác — tự ghi» lặp lại trong 12 tháng, bấm «Tạo định nghĩa» để đưa vào danh mục.'></i></div>") +
            "<div class='qd-bang' data-k='bang'><div class='qd-rong'>Đang tải…</div></div>" +
            (o.CongViecId ? "" : "<div class='qd-bang' data-k='goiy' hidden><div class='qd-rong'>Đang tải…</div></div>");
        h.than.addEventListener("click", function (e) {
            var t = e.target.closest("[data-tab]"); if (!t) return;
            h.than.querySelectorAll("[data-tab]").forEach(function (x) { x.classList.toggle("on", x === t); });
            h.than.querySelector("[data-k='bang']").hidden = t.dataset.tab !== "bang";
            var g = h.than.querySelector("[data-k='goiy']"); if (g) g.hidden = t.dataset.tab !== "goiy";
        });
        function napGoiY() {
            var g = h.than.querySelector("[data-k='goiy']"); if (!g) return;
            goi("goiy", {}).then(function (ds) {
                ds = ds || [];
                var sg = h.than.querySelector("[data-k='sogy']"); if (sg) sg.textContent = ds.filter(function (r) { return !r.DaCo; }).length ? " (" + ds.filter(function (r) { return !r.DaCo; }).length + ")" : "";
                if (!ds.length) { g.innerHTML = "<div class='qd-rong'>Chưa có khoản tự ghi lặp lại.</div>"; return; }
                g.innerHTML = "<table><thead><tr><th>Nội dung tự ghi</th><th class='s'>Số lần</th><th class='s'>Người</th><th class='s'>Dự án</th><th class='s'>Tổng tiền (đ)</th><th>Lần cuối</th><th></th></tr></thead><tbody>" +
                    ds.map(function (r, i) {
                        return "<tr><td>" + esc(r.NoiDung) + "</td><td class='s'>" + so(r.SoLan) + "</td><td class='s'>" + so(r.SoNguoi) + "</td><td class='s'>" + so(r.SoDuAn) + "</td><td class='s'>" + so(r.TongTien) + "</td><td>" + esc(r.LanCuoi || "") + "</td><td>" +
                            (r.DaCo ? "<span class='qd-cong' style='background:none;padding:0'>Đã có trong danh mục</span>" : "<button type='button' class='qd-nut nho' data-tao='" + i + "'><i class='fas fa-plus'></i> Tạo định nghĩa</button>") + "</td></tr>";
                    }).join("") + "</tbody></table>";
                g.onclick = function (e) {
                    var b = e.target.closest("[data-tao]"); if (!b) return;
                    var r = ds[Number(b.dataset.tao)], ten = prompt("Tên khoản chi phí mới (cách quy đổi: Khoản chi phí, khuyến khích đính kèm chứng từ):", r.NoiDung);
                    if (!ten || !ten.trim()) return;
                    b.disabled = true;
                    goi("taomoi", { TenGoi: ten.trim(), DinhMuc: "đồng", ChungTu: 1, TraNguoiLD: 1 }).then(function () { bao("Đã tạo khoản chi phí «" + ten.trim() + "» trong danh mục Công việc."); napGoiY(); if (typeof refreshGrid === "function") try { refreshGrid(); } catch (x) { } },
                        function (er) { b.disabled = false; bao(er.message, true); });
                };
            }, function (er) { g.innerHTML = "<div class='qd-loi' style='padding:12px'>" + esc(er.message) + "</div>"; });
        }
        napGoiY();
        var sel = h.than.querySelector("[data-k='da']");
        goi("doc", o.CongViecId ? { CongViecId: o.CongViecId } : {}).then(function (d) {
            (d && d.DuAn || []).forEach(function (x) { var op = document.createElement("option"); op.value = x.Id; op.textContent = x.MaDuAn + " · " + x.TenDuAn; sel.appendChild(op); });
        });
        function xem() {
            var b = h.than.querySelector("[data-k='bang']"); b.innerHTML = "<div class='qd-rong'>Đang tính…</div>";
            goi("baocao", { CongViecId: o.CongViecId || null, DuAnId: sel.value || null, TuNgay: h.than.querySelector("[data-k='tu']").value || null, DenNgay: h.than.querySelector("[data-k='den']").value || null }).then(function (ds) {
                ds = ds || [];
                if (!ds.length) { b.innerHTML = "<div class='qd-rong'>Không có dữ liệu chấm công trong khoảng này.</div>"; return; }
                var t = { SoNguoi: 0, Gio: 0, Cong: 0, NhanCong: 0, KhoanChi: 0, ChiPhi: 0, TienKhoan: 0 };
                ds.forEach(function (r) { for (var k in t) t[k] += Number(r[k] || 0); });
                b.innerHTML = "<table><thead><tr><th>Dự án</th><th>Công việc</th><th>Cách quy đổi</th><th class='s'>Người</th><th class='s'>Giờ</th><th class='s'>Sản lượng</th><th class='s'>Công quy đổi</th><th class='s'>Nhân công (đ)</th><th class='s'>Khoản chi (đ)</th><th class='s'>Tổng chi phí (đ)</th><th class='s'>Chi phí / công</th><th class='s'>Tiền khoán DA</th></tr></thead><tbody>" +
                    ds.map(function (r) {
                        return "<tr><td>" + esc(r.MaDuAn || "—") + "<div class='qd-cong' style='background:none;padding:0'>" + esc(r.TenDuAn || "") + "</div></td><td>" + esc((r.Ma || "").trim() + " · " + (r.TenGoi || "")) + "</td><td>" + esc(cach(r.Cach).t) + "</td>" +
                            "<td class='s'>" + so(r.SoNguoi) + "</td><td class='s'>" + so(r.Gio, 2) + "</td><td class='s'>" + so(r.KL, 2) + (r.DVT ? " " + esc(r.DVT) : "") + "</td><td class='s'>" + so(r.Cong, 2) + "</td>" +
                            "<td class='s'>" + so(r.NhanCong) + "</td><td class='s'>" + so(r.KhoanChi) + "</td><td class='s'><b>" + so(r.ChiPhi) + "</b></td><td class='s'>" + so(r.ChiPhiMotCong) + "</td><td class='s'>" + (r.TienKhoan ? so(r.TienKhoan) : "") + "</td></tr>";
                    }).join("") + "</tbody><tfoot><tr><td colspan='4'>Cộng " + ds.length + " dòng</td><td class='s'>" + so(t.Gio, 2) + "</td><td></td><td class='s'>" + so(t.Cong, 2) + "</td><td class='s'>" + so(t.NhanCong) + "</td><td class='s'>" + so(t.KhoanChi) + "</td><td class='s'>" + so(t.ChiPhi) + "</td><td class='s'>" + (t.Cong ? so(t.ChiPhi / t.Cong) : "") + "</td><td class='s'>" + (t.TienKhoan ? so(t.TienKhoan) : "") + "</td></tr></tfoot></table>";
            }, function (er) { b.innerHTML = "<div class='qd-loi' style='padding:12px'>" + esc(er.message) + "</div>"; });
        }
        h.than.querySelector("[data-k='xem']").onclick = xem;
        sel.onchange = xem;
        xem();
    }

    window.SBQuyDoi = { ganPopup: ganPopup, moBaoCao: moBaoCao, moLichSu: moLichSu, tinh: tinh, CACH: CACH };
})();
