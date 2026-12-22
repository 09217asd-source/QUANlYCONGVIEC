/* 12/12/2026 — CHẤM CÔNG DỰ ÁN QUY MÔ LỚN (Đợt 2) — chủ dự án «Làm Đợt 2» (DOCUMENTS/ChamCong/DeXuat_ToChucLai_NhanLuc_ChamCong_QuyMoLon_12-12.md mục 4.3).
   12/12/2026 (demo thật): chữ phụ đầu khung dùng lớp .sct-gc — trước là .gc trùng lớp Ghi chú của theme.css (lưới, cao ≥ 60vh) làm vỡ khung «Sản lượng theo tổ» / «Theo tổ». Nền dùng biến chuẩn --bg-card / --bg-body (theme tối đọc được).
   SBChamCongTo.tongQuan(host, o) : tổng quan một ngày THEO TỔ (thẻ số + bảng tổ + theo công việc); bấm tổ → điểm danh cả tổ.
   SBChamCongTo.canXuLy(host, o)  : hàng đợi «Cần xử lý» gộp (tự khai, đăng ký QR, đề xuất, sai sót, thiếu CCCD/SĐT) lọc theo loại / tổ, duyệt hàng loạt.
   SBChamCongTo.sanLuongTo(host,o): ĐỢT 3 — sản lượng MỘT NGÀY theo tổ (người × việc, chép ngày trước, chia đều, dán khối Excel) → Lưu MỘT lệnh SanLuongNhanhApi/ghi sẵn có.
   SBChamCongTo.diemDanhTo(o)     : hộp điểm danh một tổ — «✓ Cả tổ có mặt», «⎘ Như hôm qua», chỉ bấm người vắng / ½ ngày / phép → Lưu MỘT lệnh.
   o = { duAnId, ngay: "yyyy-mm-dd", moTab: function(cn) {...}, sauLuu: function() {...} }
   ĐỌC: /ChamCongNhanSuDuAn/QuyMoApi/{tq-to|cxl|dd-to} (sp_CL_CHAMCONG_QUYMO, chỉ đọc).
   GHI: CHỈ lệnh sẵn có /ChamCongNhanVien/ChamNhanhApi — dd-luu, tk-duyet, tk-tuchoi, dk-duyet, dx-duyet, dx-tuchoi; sai sót mở hộp SBSlSaiSot sẵn có;
        thiếu CCCD / SĐT mở hộp sửa chung (nút data-lh-*, sb-cc-suanhanh.js). Quyền do SQL xét như cũ. */
(function (w, $) {
    "use strict";
    if (w.SBChamCongTo) return;
    var DOC = "/ChamCongNhanSuDuAn/QuyMoApi/", GHI = "/ChamCongNhanVien/ChamNhanhApi/";
    function goi(url, d) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && (x.status === 401 || x.status === 403) ? "Phiên đăng nhập đã hết, vui lòng đăng nhập lại." : "Không kết nối được máy chủ."); });
    }
    function doc(l, d) { return goi(DOC + l, d); }
    function ghi(l, d) { return goi(GHI + l, d); }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v, t) { v = +v || 0; return v.toLocaleString("vi-VN", { maximumFractionDigits: t == null ? 2 : t }); }
    function tien(v) { v = +v || 0; return v >= 1e6 ? so(v / 1e6, 2) + " tr" : so(v, 0); }
    function ngayVn(s) { if (!s) return ""; var p = String(s).split("-"); return p.length === 3 ? p[2] + "/" + p[1] : s; }
    function bao(m, loi) { if (w.toastr) { loi ? toastr.error(m) : toastr.success(m); return; } var t = document.createElement("div"); t.className = "sct-toast" + (loi ? " loi" : ""); t.textContent = m; document.body.appendChild(t); setTimeout(function () { t.remove(); }, 3500); }
    function bo(s) { return w.sbBoDau ? sbBoDau(String(s || "")).toLowerCase() : String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }

    function napCss() {
        if (document.getElementById("sct-css")) return;
        var st = document.createElement("style"); st.id = "sct-css";
        st.textContent =
            ".sct{display:flex;flex-direction:column;gap:12px;padding:4px 0;color:var(--text-color,#333)}" +
            ".sct-dau{display:flex;align-items:center;gap:8px;flex-wrap:wrap}.sct-dau h4{margin:0;font-size:15px;font-weight:700}.sct-dau .sct-gc{color:var(--text-muted,#6b7280);font-size:12.5px}" +
            ".sct-the{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:8px}" +
            ".sct-so{display:flex;flex-direction:column;align-items:flex-start;gap:2px;min-height:64px;padding:8px 12px;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff);cursor:pointer;text-align:left;color:inherit}" +
            ".sct-so:hover{border-color:var(--primary-color,#4B69BD)}.sct-so b{font-size:20px;line-height:1.1;color:var(--primary-color,#4B69BD);font-variant-numeric:tabular-nums}.sct-so span{font-size:12.5px;color:var(--text-muted,#6b7280)}" +
            ".sct-so.canh b{color:var(--color-warning-text,#b45309)}.sct-so.xau b{color:var(--color-danger,#dc2626)}.sct-so.tot b{color:var(--color-success,#15803d)}" +
            ".sct-khung{border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-khung,10px);overflow:auto;background:var(--bg-card,#fff)}" +
            ".sct-bang{width:100%;border-collapse:collapse;font-size:13px}.sct-bang th,.sct-bang td{padding:7px 10px;border-bottom:1px solid var(--border-color,#eef0f4);text-align:right;white-space:nowrap}" +
            ".sct-bang th{position:sticky;top:0;background:var(--bg-body,#f8fafc);font-weight:600;color:var(--text-muted,#6b7280);z-index:1}.sct-bang th:first-child,.sct-bang td:first-child{text-align:left;white-space:normal;min-width:160px}" +
            ".sct-bang tbody tr{cursor:pointer}.sct-bang tbody tr:hover{background:var(--card-hover-background,#f3f4f6)}.sct-bang td.c{color:var(--color-warning-text,#b45309);font-weight:600}.sct-bang tfoot td{font-weight:700;background:var(--bg-body,#f8fafc)}" +
            ".sct-bang td .phu{display:block;font-size:12px;color:var(--text-muted,#6b7280)}" +
            ".sct-nut{display:inline-flex;align-items:center;justify-content:center;gap:6px;min-height:41px;min-width:max-content;padding:4px 12px;border:1px solid var(--border-color,#d7dce5);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--primary-color,#4B69BD);font-weight:600;cursor:pointer;font-size:13px}" +
            ".sct-nut:hover{border-color:var(--primary-color,#4B69BD)}.sct-nut[disabled]{opacity:.5;cursor:not-allowed}.sct-nut.chinh{background:var(--primary-color,#4B69BD);color:var(--primary-color-contrast,#fff);border-color:var(--primary-color,#4B69BD)}.sct-nut.nho{min-height:34px;padding:2px 10px;font-size:12.5px}" +
            ".sct-rong{padding:40px 16px;text-align:center;color:var(--text-muted,#6b7280)}.sct-tt{font-size:12.5px;color:var(--text-muted,#6b7280)}" +
            ".sct-2c{display:grid;grid-template-columns:minmax(0,3fr) minmax(0,2fr);gap:12px}.sct-2c h5{margin:0 0 6px;font-size:13.5px;font-weight:700}" +
            ".sct-chip{display:inline-flex;align-items:center;gap:6px;min-height:41px;padding:4px 12px;border:1px solid var(--border-color,#e3e6ef);border-radius:999px;background:var(--bg-card,#fff);cursor:pointer;color:inherit;font-size:13px;min-width:max-content}" +
            ".sct-chip b{font-variant-numeric:tabular-nums;color:var(--primary-color,#4B69BD)}.sct-chip.on{border-color:var(--primary-color,#4B69BD);box-shadow:0 0 0 2px color-mix(in srgb,var(--primary-color,#4B69BD) 25%,transparent)}" +
            ".sct-loc{display:flex;gap:8px;flex-wrap:nowrap;overflow-x:auto;align-items:center;padding-bottom:2px}.sct-loc select,.sct-loc input{min-height:41px;border:1px solid var(--border-color,#d7dce5);border-radius:var(--sb-bo-o,8px);padding:4px 8px;background:var(--bg-card,#fff);color:inherit}" +
            ".sct-ds{display:flex;flex-direction:column}.sct-dong{display:flex;align-items:center;gap:10px;padding:8px 10px;border-bottom:1px solid var(--border-color,#eef0f4);min-height:52px}" +
            ".sct-dong .ten{flex:1;min-width:0}.sct-dong .ten b{font-weight:600}.sct-dong .ten .phu{display:block;font-size:12.5px;color:var(--text-muted,#6b7280);overflow:hidden;text-overflow:ellipsis}" +
            ".sct-dong input[type=checkbox]{width:20px;height:20px;flex:0 0 auto}.sct-nhan{display:inline-block;min-width:34px;text-align:center;padding:1px 6px;border-radius:6px;font-size:11.5px;font-weight:700;background:var(--bg-body,#eef2ff);color:var(--primary-color,#4B69BD)}" +
            ".sct-chan{position:sticky;bottom:0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;padding:8px 10px;background:var(--bg-card,#fff);border-top:1px solid var(--border-color,#e3e6ef);z-index:2}" +
            ".sct-nen{position:fixed;inset:0;background:rgba(15,23,42,.45);z-index:10050;display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".sct-hop{background:var(--bg-card,#fff);color:var(--text-color,#333);border-radius:var(--sb-bo-khung,10px);width:min(760px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}" +
            ".sct-hop .dau{display:flex;align-items:center;gap:8px;padding:10px 14px;border-bottom:1px solid var(--border-color,#e3e6ef)}.sct-hop .dau h4{flex:1;margin:0;font-size:15px;font-weight:700}" +
            ".sct-hop .dau .x{border:0;background:none;min-width:41px;min-height:41px;font-size:18px;color:var(--text-muted,#6b7280);cursor:pointer}.sct-hop .than{overflow:auto;flex:1 1 auto;min-height:0}.sct-hop>.dau,.sct-hop>.cong,.sct-hop>.sct-chan{flex:0 0 auto}" +
            ".sct-hop .cong{display:flex;gap:8px;flex-wrap:nowrap;overflow-x:auto;padding:10px 14px;border-bottom:1px solid var(--border-color,#eef0f4)}" +
            ".sct-tt4{display:inline-flex;border:1px solid var(--border-color,#d7dce5);border-radius:var(--sb-bo-o,8px);overflow:hidden;flex:0 0 auto}.sct-tt4 button{min-width:44px;min-height:41px;border:0;border-left:1px solid var(--border-color,#d7dce5);background:var(--bg-card,#fff);color:var(--text-muted,#6b7280);font-weight:700;cursor:pointer;font-size:12.5px}" +
            ".sct-tt4 button:first-child{border-left:0}.sct-tt4 button.on[data-tt=CM]{background:var(--color-success,#15803d);color:#fff}.sct-tt4 button.on[data-tt=NN]{background:var(--color-info,#0e7490);color:#fff}" +
            ".sct-tt4 button.on[data-tt=V]{background:var(--color-danger,#dc2626);color:#fff}.sct-tt4 button.on[data-tt=P]{background:var(--color-warning,#d97706);color:#fff}.sct-dong.doi{background:color-mix(in srgb,var(--primary-color,#4B69BD) 6%,transparent)}" +
            ".sct-toast{position:fixed;left:50%;top:16px;transform:translateX(-50%);max-width:calc(100vw - 32px);z-index:10060;background:#0f172a;color:#fff;padding:10px 14px;border-radius:8px;font-size:13px}.sct-toast.loi{background:#b91c1c}" +
            ".sct-sl-khung{max-height:calc(100vh - 300px);min-height:413px}.sct-sl-bang th{white-space:normal;min-width:96px;max-width:150px;vertical-align:bottom}.sct-sl-bang th .phu{display:block;font-weight:400;font-size:12px}" +
            ".sct-sl-bang th:first-child,.sct-sl-bang td:first-child{position:sticky;left:0;background:var(--bg-card,#fff);z-index:2;min-width:180px;white-space:normal}.sct-sl-bang th:first-child{z-index:3;background:var(--bg-body,#f8fafc)}" +
            ".sct-sl-bang tbody tr{cursor:default}.sct-sl-bang td.o{padding:3px 4px}.sct-sl-bang td.o input{box-sizing:border-box;width:100%;min-width:72px;min-height:41px;text-align:right;border:1px solid var(--border-color,#d7dce5);border-radius:var(--sb-bo-o,8px);padding:4px 8px;font-variant-numeric:tabular-nums;background:var(--bg-card,#fff);color:inherit}" +
            ".sct-sl-bang td.o input.canh,.sct-sl-bang td.o input.canh.doi{background:color-mix(in srgb,var(--warning-color,#d9822b) 18%,transparent);border-color:var(--warning-color,#d9822b)}.sct-sl-bang td.o input:focus{outline:2px solid var(--primary-color,#4B69BD);outline-offset:-1px}.sct-sl-bang td.o input.doi{background:color-mix(in srgb,var(--primary-color,#4B69BD) 10%,transparent);border-color:var(--primary-color,#4B69BD)}.sct-sl-bang td.o input.loi{border-color:var(--color-danger,#dc2626);background:color-mix(in srgb,var(--color-danger,#dc2626) 8%,transparent)}" +
            ".sct-sl-bang td.kh{color:var(--text-muted,#9ca3af);text-align:center;background:repeating-linear-gradient(135deg,transparent 0 6px,var(--bg-body,#f3f4f6) 6px 8px)}.sct-sl-bang td.o .phu{font-size:11.5px;text-align:right}" +
            // 12/12/2026 (chủ dự án «trình bày chuyên nghiệp, thao tác nhanh nhất cho dự án rất nhiều người» — Đợt A+B): chế độ GỌN chỉ trên máy tính
            //   (dòng ~34px, tên + mã một dòng, chấm trạng thái, ô kiểu bảng tính), chọn vùng, chip lọc ngoại lệ, cột / dòng tổng dính đáy. Điện thoại giữ như cũ.
            "@media (min-width:768px){.sct-sl.gon .sct-sl-bang{font-size:13px;border-collapse:separate;border-spacing:0}.sct-sl.gon .sct-sl-bang th{white-space:nowrap;overflow:hidden;text-overflow:ellipsis;min-width:88px;max-width:124px;padding:5px 8px;line-height:1.25}" +
            ".sct-sl.gon .sct-sl-bang th .phu{font-size:11.5px}.sct-sl.gon .sct-sl-bang td{padding:0 8px;height:34px;border-right:1px solid var(--border-color,#eef0f4)}" +
            ".sct-sl.gon .sct-sl-bang th:first-child,.sct-sl.gon .sct-sl-bang td:first-child{min-width:230px;max-width:280px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".sct-sl.gon .sct-sl-bang td:first-child b{font-weight:600}.sct-sl.gon .sct-sl-bang td:first-child .phu{display:inline;margin-left:6px;font-size:12px}" +
            ".sct-sl.gon .sct-sl-bang td.o{padding:0}.sct-sl.gon .sct-sl-bang td.o input{min-height:33px;height:33px;border:0;border-radius:0;background:transparent;padding:2px 8px;min-width:0}" +
            ".sct-sl.gon .sct-sl-bang td.o input:focus{outline:2px solid var(--primary-color,#4B69BD);outline-offset:-2px;background:var(--bg-card,#fff)}" +
            ".sct-sl.gon .sct-sl-bang td.o .phu{position:absolute;right:3px;bottom:0;font-size:10px;pointer-events:none}.sct-sl.gon .sct-sl-bang td.o{position:relative}" +
            ".sct-sl.gon .sct-sl-bang td.o input.doi,.sct-sl.gon .sct-sl-bang td.o input.loi,.sct-sl.gon .sct-sl-bang td.o input.canh{border:0}}" +
            ".sct-sl-bang .cham{display:inline-block;width:8px;height:8px;border-radius:50%;margin-right:7px;vertical-align:1px;background:var(--border-color,#cbd5e1)}" +
            ".sct-sl-bang .cham.CM{background:var(--color-success,#15803d)}.sct-sl-bang .cham.M{background:var(--warning-color,#d97706)}.sct-sl-bang .cham.NN{background:var(--color-info,#0e7490)}.sct-sl-bang .cham.V{background:var(--color-danger,#dc2626)}.sct-sl-bang .cham.P{background:var(--color-warning,#d97706)}" +
            ".sct-sl-bang td.o.chon,.sct-sl-bang td.o.chon input{background:color-mix(in srgb,var(--primary-color,#4B69BD) 14%,transparent)}.sct-sl-bang.keo,.sct-sl-bang.keo input{user-select:none;cursor:cell}" +
            ".sct-sl-bang td.tg,.sct-sl-bang th.tg{font-variant-numeric:tabular-nums;color:var(--text-muted,#6b7280)}.sct-sl-bang td.tg.qua{color:var(--warning-color,#d9822b);font-weight:700}" +
            ".sct-sl-bang tfoot td{position:sticky;bottom:0;z-index:1;background:var(--bg-body,#f8fafc);font-variant-numeric:tabular-nums;border-top:1px solid var(--border-color,#e3e6ef)}.sct-sl-bang tfoot td:first-child{z-index:3}" +
            ".sct-sl-loc{display:flex;gap:6px;overflow-x:auto;padding:2px 0}.sct-sl-loc button{flex:0 0 auto;min-height:34px;padding:2px 12px;border:1px solid var(--border-color,#d7dce5);border-radius:999px;background:var(--bg-card,#fff);color:inherit;font-size:12.5px;cursor:pointer;min-width:max-content}" +
            ".sct-sl-loc button b{margin-left:5px;font-variant-numeric:tabular-nums}.sct-sl-loc button.on{border-color:var(--primary-color,#4B69BD);color:var(--primary-color,#4B69BD);background:color-mix(in srgb,var(--primary-color,#4B69BD) 8%,transparent)}.sct-sl-loc button.ngl b{color:var(--warning-color,#d9822b)}" +
            ".sct-sl-hang2{display:flex;align-items:center;gap:6px 14px;flex-wrap:wrap}.sct-sl-hang2 .sct-sl-loc{flex:0 1 auto;min-width:0}.sct-sl-hang2 .sct-sl-tt{flex:1 1 260px;justify-content:flex-end}" +
            "@media (min-width:768px){.sct-sl.gon .sct-sl-hang2{flex-wrap:nowrap;gap:12px}.sct-sl.gon .sct-sl-loc button{min-height:28px;padding:0 10px;font-size:12.5px}" +
            ".sct-sl.gon .sct-sl-hang2 .sct-sl-tt{display:block;flex:1 1 0;min-width:0;text-align:right;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.sct-sl.gon .sct-sl-tt span{margin-left:12px}}" +
            "@media (min-width:768px){.sct-sl.gon{gap:6px}.sct-sl.gon .sct-dau{display:none}.sct-sl.gon .sct-sl-khung{max-height:calc(100dvh - 210px)}}" +
            ".sct-sl-tt{display:flex;flex-wrap:wrap;gap:4px 14px;font-size:12.5px;color:var(--text-muted,#6b7280)}.sct-sl-tt b{color:var(--text-color,inherit);font-variant-numeric:tabular-nums}" +
            "@media (max-width:767.98px){.sct-sl-bang th:first-child,.sct-sl-bang td:first-child{min-width:118px;max-width:130px;padding:6px 6px}.sct-sl-bang th{min-width:76px}.sct-sl-bang td.o input{min-width:60px}.sct-sl-khung{max-height:calc(100vh - 230px)}.sct-sl .sct-chan [data-dem]{flex-basis:100%}.sct-2c{grid-template-columns:1fr}.sct-nen{padding:0}.sct-hop{width:100%;max-height:100%;height:100%;border-radius:0}.sct-the{grid-template-columns:repeat(2,minmax(0,1fr))}.sct-tt4 button{min-width:40px}.sct-dong{flex-wrap:wrap}}";
        document.head.appendChild(st);
    }

    /* ---------------- hộp nổi dùng chung: ✕ / Esc / bấm nền ---------------- */
    function hop(tieuDe) {
        napCss();
        var nen = document.createElement("div"); nen.className = "sct-nen";
        nen.innerHTML = "<div class='sct-hop' role='dialog' aria-modal='true'><div class='dau'><h4></h4><button type='button' class='x' aria-label='Đóng' title='Đóng (Esc)'>✕</button></div><div class='cong'></div><div class='than'></div><div class='sct-chan'></div></div>";
        nen.querySelector("h4").textContent = tieuDe;
        var dong = function () { document.removeEventListener("keydown", phim, true); nen.remove(); };
        var phim = function (e) { if (e.key === "Escape" && Array.prototype.slice.call(document.querySelectorAll(".sct-nen")).pop() === nen) { e.stopPropagation(); dong(); } };
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) dong(); });
        nen.querySelector(".x").onclick = dong;
        document.addEventListener("keydown", phim, true);
        document.body.appendChild(nen);
        return { nen: nen, cong: nen.querySelector(".cong"), than: nen.querySelector(".than"), chan: nen.querySelector(".sct-chan"), dong: dong };
    }

    /* ---------------- ĐIỂM DANH CẢ TỔ ---------------- */
    var TT = [["CM", "Có", "Có mặt"], ["NN", "½", "Nửa ngày"], ["V", "V", "Vắng"], ["P", "P", "Nghỉ phép"]];
    function chuTT(t) { return { CM: "có mặt", M: "có mặt (muộn)", NN: "½ ngày", V: "vắng", P: "phép" }[t] || t; }
    function diemDanhTo(o) {
        var H = hop("Điểm danh · " + (o.tenTo || "cả dự án") + " · " + ngayVn(o.ngay));
        var ds = [], ngayTruoc = null;
        H.than.innerHTML = "<div class='sct-rong'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div>";
        H.cong.innerHTML = "<button type='button' class='sct-nut' data-l='ca'><i class='fas fa-check-double'></i>Cả tổ có mặt</button>" +
            "<button type='button' class='sct-nut' data-l='qua' disabled><i class='fas fa-copy'></i>Như hôm qua</button>" +
            "<input type='search' class='sct-tim' placeholder='Tìm tên / mã…' aria-label='Tìm người' style='min-height:41px;flex:1 1 160px;min-width:140px;border:1px solid var(--border-color,#d7dce5);border-radius:var(--sb-bo-o,8px);padding:4px 10px'>";
        H.chan.innerHTML = "<span class='sct-tt' data-dem></span><span style='flex:1'></span><button type='button' class='sct-nut' data-l='huy'>Đóng</button><button type='button' class='sct-nut chinh' data-l='luu' disabled><i class='fas fa-save'></i>Lưu</button>";
        function doi() { return ds.filter(function (r) { return (r.moi || "") !== (r.TT || ""); }); }
        function dem() {
            var n = doi().length, c = ds.filter(function (r) { return (r.moi || r.TT) === "CM"; }).length, chua = ds.filter(function (r) { return !(r.moi || r.TT); }).length;
            H.chan.querySelector("[data-dem]").textContent = ds.length + " người · có mặt " + c + " · chưa điểm danh " + chua + (n ? " · " + n + " thay đổi chưa lưu" : "");
            var b = H.chan.querySelector("[data-l=luu]"); b.disabled = !n; b.innerHTML = "<i class='fas fa-save'></i>Lưu" + (n ? " (" + n + ")" : "");
        }
        function ve() {
            var q = bo(H.cong.querySelector(".sct-tim").value).trim();
            var html = ds.filter(function (r) { return !q || bo(r.HoTen + " " + (r.Ma || "")).indexOf(q) >= 0; }).map(function (r) {
                var cur = r.moi || r.TT || "";
                return "<div class='sct-dong" + ((r.moi || "") !== (r.TT || "") ? " doi" : "") + "' data-id='" + esc(r.Id) + "'><div class='ten'><b>" + esc(r.HoTen) + "</b><span class='phu'>" + esc(r.Ma || "") +
                    (r.TTTruoc ? " · " + ngayVn(ngayTruoc) + ": " + esc(chuTT(r.TTTruoc)) : "") + (r.TT ? " · đã lưu: " + esc(chuTT(r.TT)) : " · chưa điểm danh") + "</span></div>" +
                    "<div class='sct-tt4' role='group' aria-label='Trạng thái'>" + TT.map(function (t) { return "<button type='button' data-tt='" + t[0] + "' title='" + t[2] + "' class='" + (cur === t[0] ? "on" : "") + "'>" + t[1] + "</button>"; }).join("") + "</div></div>";
            }).join("");
            H.than.innerHTML = html ? "<div class='sct-ds'>" + html + "</div>" : "<div class='sct-rong'>Không có dữ liệu</div>";
            dem();
        }
        H.than.addEventListener("click", function (e) {
            var b = e.target.closest(".sct-tt4 button"); if (!b) return;
            var id = b.closest(".sct-dong").getAttribute("data-id"), r = ds.filter(function (x) { return x.Id === id; })[0]; if (!r) return;
            var t = b.getAttribute("data-tt"); r.moi = (r.moi || r.TT) === t && !r.TT ? "" : t;
            if (r.moi === (r.TT || "")) r.moi = r.TT || "";
            ve();
        });
        H.cong.querySelector(".sct-tim").addEventListener("input", ve);
        H.cong.addEventListener("click", function (e) {
            var b = e.target.closest("[data-l]"); if (!b) return;
            if (b.getAttribute("data-l") === "ca") { ds.forEach(function (r) { if (!(r.moi || r.TT)) r.moi = "CM"; }); ve(); }
            if (b.getAttribute("data-l") === "qua") { var n = 0; ds.forEach(function (r) { if (!(r.moi || r.TT) && r.TTTruoc) { r.moi = r.TTTruoc === "M" ? "CM" : r.TTTruoc; n++; } }); ve(); bao(n ? "Đã chép " + n + " người theo ngày " + ngayVn(ngayTruoc) + " — kiểm rồi bấm Lưu." : "Không có người chưa điểm danh nào có trạng thái ngày trước.", !n); }
        });
        H.chan.addEventListener("click", function (e) {
            var b = e.target.closest("[data-l]"); if (!b) return;
            if (b.getAttribute("data-l") === "huy") { if (doi().length && !confirm("Còn " + doi().length + " thay đổi chưa lưu. Đóng không lưu?")) return; H.dong(); return; }
            if (b.getAttribute("data-l") !== "luu") return;
            var g = doi(); if (!g.length) return;
            b.disabled = true;
            ghi("dd-luu", { DuAnId: o.duAnId, Ngay: o.ngay, Ds: g.map(function (r) { return { Id: r.Id, TT: r.moi || "X", Muon: r.Muon ? 1 : 0, OT: r.OT || 0 }; }) })
                .then(function () { bao("Đã lưu điểm danh " + g.length + " người."); g.forEach(function (r) { r.TT = r.moi === "X" ? "" : r.moi; }); ve(); if (o.sauLuu) o.sauLuu(); },
                    function (m) { bao(m, true); dem(); });
        });
        doc("dd-to", { DuAnId: o.duAnId, Ngay: o.ngay, ToId: o.toId || null }).then(function (d) {
            ds = (d && d.Ds) || []; ngayTruoc = d && d.NgayTruoc;
            ds.forEach(function (r) { r.TT = r.TT === "M" ? "CM" : (r.TT || ""); r.moi = r.TT; });
            var q = H.cong.querySelector("[data-l=qua]");
            if (ngayTruoc) { q.disabled = false; q.innerHTML = "<i class='fas fa-copy'></i>Như " + ngayVn(ngayTruoc); q.title = "Người chưa điểm danh lấy trạng thái ngày " + ngayVn(ngayTruoc); }
            else q.title = "Không có ngày điểm danh nào trong 14 ngày trước";
            ve();
        }, function (m) { H.than.innerHTML = "<div class='sct-rong'>" + esc(m) + "</div>"; });
    }

    /* ---------------- TỔNG QUAN THEO TỔ ---------------- */
    function tongQuan(host, o) {
        napCss(); o = o || {};
        if (!o.duAnId) { host.innerHTML = "<div class='sct-rong'>Chọn một dự án ở cột trái để xem tổng quan theo tổ.</div>"; return; }
        host.innerHTML = "<div class='sct-rong'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div>";
        var khoa = o.duAnId + "|" + o.ngay; host.__sct = khoa;
        doc("tq-to", { DuAnId: o.duAnId, Ngay: o.ngay }).then(function (d) {
            if (host.__sct !== khoa) return;
            d = d || {}; var cxl = (+d.CxlTK || 0) + (+d.CxlDK || 0) + (+d.CxlDX || 0) + (+d.CxlSS || 0);
            var the = function (l, v, ten, lop, tip) { return "<button type='button' class='sct-so " + (lop || "") + "' data-l='" + l + "' title='" + esc(tip || "") + "'><b>" + so(v, 0) + "</b><span>" + ten + "</span></button>"; };
            var h = "<div class='sct'><div class='sct-dau'><h4>Hôm nay theo tổ · " + ngayVn(d.Ngay) + "</h4><span class='sct-gc'>" + so(d.Tong, 0) + " người · " + so(d.Gio) + " giờ · " + so(d.SL) + " sản lượng · " + tien(d.Tien) + "</span>" +
                "<span style='flex:1'></span><button type='button' class='sct-nut' data-l='dd-all'><i class='fas fa-user-check'></i>Điểm danh cả dự án</button><button type='button' class='sct-nut' data-l='tai' title='Tải lại'><i class='fas fa-sync-alt'></i></button></div>" +
                "<div class='sct-the'>" +
                the("dd-all", d.CoMat, "Có mặt", "tot", "Có mặt / muộn") +
                the("dd-all", (+d.Vang || 0) + (+d.Phep || 0), "Vắng · phép", (+d.Vang ? "xau" : ""), "Vắng " + so(d.Vang, 0) + " · phép " + so(d.Phep, 0) + " · ½ ngày " + so(d.NuaNgay, 0)) +
                the("dd-all", d.ChuaGhiNhan, "Chưa điểm danh / chưa công", (+d.ChuaGhiNhan ? "canh" : ""), "Chưa điểm danh và chưa có giờ / sản lượng — bấm để điểm danh") +
                the("sl", d.CoCong, "Đã có công / sản lượng", "", "Bấm mở Quản lý sản lượng") +
                the("cxl", cxl, "Cần xử lý", (cxl ? "canh" : ""), "Tự khai " + so(d.CxlTK, 0) + " · đăng ký " + so(d.CxlDK, 0) + " · đề xuất " + so(d.CxlDX, 0) + " · sai sót " + so(d.CxlSS, 0)) +
                the("cxl-TT", d.ThieuTT, "Thiếu CCCD / SĐT", (+d.ThieuTT ? "canh" : ""), "Bấm để bổ sung") +
                "</div><div class='sct-2c'><div><h5>Theo tổ" + (+d.CoTo ? "" : " <span class='sct-tt'>(dự án chưa chia tổ — chia ở Nhân lực dự án)</span>") + "</h5><div class='sct-khung'><table class='sct-bang'><thead><tr><th>Tổ</th><th>Người</th><th>Có mặt</th><th>Vắng</th><th>Chưa ĐD</th><th>Có công</th><th>Giờ</th><th>SL</th><th>Tiền tạm tính</th><th>⚠</th></tr></thead><tbody>";
            var dsTo = d.DsTo || [];
            dsTo.forEach(function (t) {
                var canh = (+t.ThieuTT || 0) + (+t.TkCho || 0);
                h += "<tr data-to='" + esc(t.ToId || "chua") + "' data-ten='" + esc(t.TenTo) + "' title='Bấm để điểm danh cả tổ'><td><b>" + esc(t.TenTo) + "</b>" + (t.ToTruong ? "<span class='phu'>Tổ trưởng: " + esc(t.ToTruong) + "</span>" : "") + "</td><td>" + so(t.SoNguoi, 0) + "</td><td>" + so(t.CoMat, 0) + "</td><td>" + so(t.Vang, 0) + "</td><td class='" + (+t.ChuaGhiNhan ? "c" : "") + "'>" + so(t.ChuaGhiNhan, 0) +
                    "</td><td>" + so(t.CoCong, 0) + "</td><td>" + so(t.Gio) + "</td><td>" + so(t.SL) + "</td><td>" + tien(t.Tien) + "</td><td class='" + (canh ? "c" : "") + "' title='Thiếu CCCD/SĐT " + so(t.ThieuTT, 0) + " · tự khai chờ " + so(t.TkCho, 0) + "'>" + (canh ? so(canh, 0) : "") + "</td></tr>";
            });
            if (!dsTo.length) h += "<tr><td colspan='10' class='sct-rong'>Không có dữ liệu</td></tr>";
            h += "</tbody></table></div></div><div><h5>Theo công việc</h5><div class='sct-khung'><table class='sct-bang'><thead><tr><th>Công việc</th><th>Người</th><th>Giờ</th><th>SL</th><th>Tiền</th></tr></thead><tbody>";
            (d.DsViec || []).forEach(function (v) { h += "<tr data-l='sl'><td>" + esc(v.TenGoi || "(chưa gán việc)") + (v.DonVi ? "<span class='phu'>" + esc(v.DonVi) + "</span>" : "") + "</td><td>" + so(v.SoNguoi, 0) + "</td><td>" + so(v.Gio) + "</td><td>" + so(v.SL) + "</td><td>" + tien(v.Tien) + "</td></tr>"; });
            if (!(d.DsViec || []).length) h += "<tr><td colspan='5' class='sct-rong'>Chưa có sản lượng ngày này</td></tr>";
            h += "</tbody></table></div></div></div></div>";
            host.innerHTML = h;
        }, function (m) { if (host.__sct === khoa) host.innerHTML = "<div class='sct-rong'>" + esc(m) + "</div>"; });
        if (!host.__sctGan) {
            host.__sctGan = 1;
            host.addEventListener("click", function (e) {
                var c = host.__sctO || {}, tr = e.target.closest("tr[data-to]");
                if (tr) { diemDanhTo({ duAnId: c.duAnId, ngay: c.ngay, toId: tr.getAttribute("data-to"), tenTo: tr.getAttribute("data-ten"), sauLuu: function () { tongQuan(host, c); } }); return; }
                var b = e.target.closest("[data-l]"); if (!b) return;
                var l = b.getAttribute("data-l");
                if (l === "tai") tongQuan(host, c);
                else if (l === "dd-all") diemDanhTo({ duAnId: c.duAnId, ngay: c.ngay, tenTo: "cả dự án", sauLuu: function () { tongQuan(host, c); } });
                else if (l === "sl") { if (c.moTab) c.moTab("sl"); }
                else if (l.indexOf("cxl") === 0) { if (c.moTab) c.moTab("cxl", l.split("-")[1] || ""); }
            });
        }
        host.__sctO = o;
    }

    /* ---------------- CẦN XỬ LÝ (hàng đợi gộp) ---------------- */
    var LOAI = [["", "Tất cả"], ["TK", "Tự khai chờ duyệt"], ["DK", "Đăng ký QR"], ["DX", "Đề xuất"], ["SS", "Sai sót"], ["TT", "Thiếu CCCD / SĐT"]];
    function canXuLy(host, o) {
        napCss(); o = o || {};
        if (!o.duAnId) { host.innerHTML = "<div class='sct-rong'>Chọn một dự án ở cột trái để xem việc cần xử lý.</div>"; return; }
        var S = host.__sctX && host.__sctX.duAnId === o.duAnId ? host.__sctX : { duAnId: o.duAnId, loai: o.loai || "", to: "", chon: {} };
        if (o.loai != null) S.loai = o.loai;
        S.o = o; host.__sctX = S;
        host.innerHTML = "<div class='sct-rong'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div>";
        $.when(doc("cxl", { DuAnId: o.duAnId, Ngay: o.ngay }), S.dsTo ? null : doc("tq-to", { DuAnId: o.duAnId, Ngay: o.ngay }).then(null, function () { return {}; })).then(function (d, tq) {
            if (host.__sctX !== S) return;
            if (tq) S.dsTo = (tq.DsTo || []).filter(function (t) { return t.ToId; });
            S.d = d || {}; S.chon = {}; ve();
        }, function (m) { host.innerHTML = "<div class='sct-rong'>" + esc(m) + "</div>"; });
        function loc() { return (S.d.Ds || []).filter(function (r) { return (!S.loai || r.Loai === S.loai) && (!S.to || (S.to === "chua" ? !r.ToId : r.ToId === S.to)); }); }
        function ve() {
            var d = S.d, tong = (+d.TK || 0) + (+d.DK || 0) + (+d.DX || 0) + (+d.SS || 0) + (+d.TT || 0);
            var h = "<div class='sct'><div class='sct-loc'>" + LOAI.map(function (l) { var n = l[0] ? +d[l[0]] || 0 : tong; return "<button type='button' class='sct-chip" + (S.loai === l[0] ? " on" : "") + "' data-loai='" + l[0] + "'>" + l[1] + " <b>" + so(n, 0) + "</b></button>"; }).join("") +
                (S.dsTo && S.dsTo.length ? "<select aria-label='Lọc tổ' data-to><option value=''>Mọi tổ</option>" + S.dsTo.map(function (t) { return "<option value='" + esc(t.ToId) + "'" + (S.to === t.ToId ? " selected" : "") + ">" + esc(t.TenTo) + "</option>"; }).join("") + "<option value='chua'" + (S.to === "chua" ? " selected" : "") + ">Chưa có tổ</option></select>" : "") +
                "<button type='button' class='sct-nut' data-l='tai' title='Tải lại'><i class='fas fa-sync-alt'></i></button></div><div class='sct-khung' style='min-height:413px;display:flex;flex-direction:column'>";
            var ds = loc();
            if (!ds.length) h += "<div class='sct-rong' style='flex:1;display:flex;align-items:center;justify-content:center'>" + (tong ? "Không có mục nào theo bộ lọc" : "<span><i class='fas fa-check-circle' style='color:var(--color-success,#15803d)'></i> Không còn việc cần xử lý</span>") + "</div>";
            else {
                h += "<div class='sct-ds' style='flex:1'>" + ds.map(function (r) {
                    var duyetDuoc = r.Loai === "TK" || r.Loai === "DX", nut = "";
                    if (r.Loai === "DK") nut = "<button type='button' class='sct-nut nho' data-l='dk' data-id='" + esc(r.Id) + "'>Duyệt</button>";
                    else if (r.Loai === "SS") nut = "<button type='button' class='sct-nut nho' data-l='ss'>Xử lý</button>";
                    else if (r.Loai === "TT") nut = "<button type='button' class='sct-nut nho' data-lh-da='" + esc(S.duAnId) + "' data-lh-ns='" + esc(r.NhanSuId) + "' data-lh-ten='" + esc(r.HoTen) + "'>Bổ sung</button>";
                    else if (r.Loai === "TK") nut = "<button type='button' class='sct-nut nho' data-l='xem-tk' title='Mở tab Duyệt để xem / sửa số trước khi duyệt'>Xem</button>";
                    return "<div class='sct-dong'>" + (duyetDuoc ? "<input type='checkbox' data-id='" + esc(r.Id) + "' data-loai='" + r.Loai + "'" + (S.chon[r.Id] ? " checked" : "") + " aria-label='Chọn'>" : "<span style='width:20px'></span>") +
                        "<span class='sct-nhan'>" + r.Loai + "</span><div class='ten'><b>" + esc(r.HoTen || "") + "</b>" + (r.Ngay ? " <span class='sct-tt'>" + ngayVn(r.Ngay) + "</span>" : "") +
                        "<span class='phu'>" + esc(r.MoTa || "") + (r.TenTo ? " · " + esc(r.TenTo) : "") + "</span></div>" + nut + "</div>";
                }).join("") + "</div>";
                var coChon = ds.some(function (r) { return r.Loai === "TK" || r.Loai === "DX"; });
                if (coChon) h += "<div class='sct-chan'><label class='sct-tt' style='display:inline-flex;align-items:center;gap:6px;min-height:41px'><input type='checkbox' data-l='tatca' style='width:20px;height:20px'> Chọn cả " + (S.to ? "tổ" : "danh sách") + "</label><span class='sct-tt' data-dem></span><span style='flex:1'></span>" +
                    "<button type='button' class='sct-nut' data-l='tuchoi' disabled>Từ chối</button><button type='button' class='sct-nut chinh' data-l='duyet' disabled><i class='fas fa-check'></i>Duyệt đã chọn</button></div>";
            }
            h += "</div>" + (d.Ds && d.Ds.length >= 1000 ? "<div class='sct-tt'>Hiện 1.000 mục đầu — lọc theo loại / tổ để xem tiếp.</div>" : "") + "</div>";
            host.innerHTML = h; demChon();
        }
        function daChon() { return loc().filter(function (r) { return S.chon[r.Id]; }); }
        function demChon() {
            var c = daChon(), x = host.querySelector("[data-dem]"); if (x) x.textContent = c.length ? "Đã chọn " + c.length : "";
            host.querySelectorAll("[data-l=duyet],[data-l=tuchoi]").forEach(function (b) { b.disabled = !c.length; });
        }
        function chay(lenhTk, lenhDx, ten) {
            var c = daChon(), tk = c.filter(function (r) { return r.Loai === "TK"; }).map(function (r) { return r.Id; }), dx = c.filter(function (r) { return r.Loai === "DX"; }).map(function (r) { return r.Id; });
            if (!c.length) return;
            if (lenhTk === "tk-tuchoi" && !confirm("Từ chối " + c.length + " mục đã chọn?")) return;
            // 16/12 (chủ dự án «khi thao tác duyệt cho tiến trình»): gửi theo đợt nhỏ, khung tiến trình dùng chung của Chấm công nhanh
            var viec = [], loi = [], xong = 0, bo = 0, tt = w.SBChamNhanh && SBChamNhanh.tienTrinh ? SBChamNhanh.tienTrinh("Đang " + ten + " " + c.length + " mục", c.length, "mục") : null;
            [[lenhTk, tk], [lenhDx, dx]].forEach(function (v) { var co = Math.max(5, Math.ceil(v[1].length / 12)); for (var i = 0; i < v[1].length; i += co) viec.push([v[0], v[1].slice(i, i + co)]); });
            host.querySelectorAll("[data-l=duyet],[data-l=tuchoi]").forEach(function (b) { b.disabled = true; });
            viec.reduce(function (p, v) {
                return p.then(function () { return new Promise(function (ok) { ghi(v[0], { DuAnId: S.duAnId, Ids: v[1] }).then(function (r) { var b = +((r && r.SoBoQua) || 0); bo += b; xong += v[1].length - b; ok(); }, function (m) { if (loi.indexOf(m) < 0) loi.push(m); ok(); }); }); }).then(function () { if (tt) tt.them(v[1].length); });
            }, Promise.resolve()).then(function () {
                var cau = xong || !loi.length ? "Đã " + ten + " " + xong + " mục." + (bo ? " " + bo + " mục của người mới: duyệt hồ sơ ở «Đăng ký QR» trước." : "") : "";
                if (tt) tt.xong(cau, loi); else { if (cau) bao(cau); if (loi.length) bao(loi.join(" · "), true); }
                canXuLy(host, $.extend({}, S.o, { loai: null })); if (S.o.sauLuu) S.o.sauLuu();
            });
        }
        if (!host.__sctXGan) {
            host.__sctXGan = 1;
            host.addEventListener("change", function (e) {
                var S2 = host.__sctX; if (!S2) return; S = S2;
                if (e.target.matches("select[data-to]")) { S.to = e.target.value; S.chon = {}; ve(); return; }
                if (e.target.matches("input[data-l=tatca]")) { var v = e.target.checked; loc().forEach(function (r) { if (r.Loai === "TK" || r.Loai === "DX") S.chon[r.Id] = v; }); host.querySelectorAll(".sct-dong input[type=checkbox]").forEach(function (x) { x.checked = v; }); demChon(); return; }
                if (e.target.matches(".sct-dong input[type=checkbox]")) { S.chon[e.target.getAttribute("data-id")] = e.target.checked; demChon(); }
            });
            host.addEventListener("click", function (e) {
                var S2 = host.__sctX; if (!S2) return; S = S2;
                var ch = e.target.closest(".sct-chip[data-loai]"); if (ch) { S.loai = ch.getAttribute("data-loai"); S.chon = {}; ve(); return; }
                var b = e.target.closest("[data-l]"); if (!b) return;
                var l = b.getAttribute("data-l");
                if (l === "tai") canXuLy(host, $.extend({}, S.o, { loai: null }));
                else if (l === "duyet") chay("tk-duyet", "dx-duyet", "duyệt");
                else if (l === "tuchoi") chay("tk-tuchoi", "dx-tuchoi", "từ chối");
                else if (l === "dk") {
                    // 16/12: khác tên / trùng SĐT chỉ là CẢNH BÁO → hỏi «Vẫn duyệt», không chặn
                    var duyetDk = function (cho) {
                        b.disabled = true;
                        ghi("dk-duyet", { DuAnId: S.duAnId, Id: b.getAttribute("data-id"), ChoPhep: cho ? 1 : 0 }).then(function () { bao("Đã duyệt đăng ký."); canXuLy(host, $.extend({}, S.o, { loai: null })); }, function (m) {
                            b.disabled = false;
                            if (!cho && String(m).indexOf("CẢNH BÁO") === 0 && w.SBChamNhanh && SBChamNhanh.hoi) SBChamNhanh.hoi(m, "Vẫn duyệt").then(function (co) { if (co) duyetDk(true); });
                            else bao(m, true);
                        });
                    };
                    duyetDk(false);
                }
                else if (l === "ss") {   // hộp Sai sót sẵn có — nạp khi bấm (như Nhập nhanh sản lượng)
                    (w.SBSlSaiSot ? $.Deferred().resolve().promise() : $.ajax({ url: "/js/sb-sl-saisot.js?v=1212tt", dataType: "script", cache: true })).then(function () {
                        if (w.SBSlSaiSot && SBSlSaiSot.mo) SBSlSaiSot.mo({ duAnId: S.duAnId, sau: function () { canXuLy(host, $.extend({}, S.o, { loai: null })); } }); else bao("Chưa nạp được hộp Sai sót. Tải lại trang.", true);
                    }, function () { bao("Chưa nạp được hộp Sai sót. Tải lại trang.", true); });
                }
                else if (l === "xem-tk") { if (S.o.moTab) S.o.moTab("duyet"); }
            });
            $(document).on("sb:lienhe.sctx", function () { var S2 = host.__sctX; if (S2 && document.body.contains(host) && host.offsetParent) canXuLy(host, $.extend({}, S2.o, { loai: null })); });
        }
    }

    /* số «Cần xử lý» cho nhãn tab (nhẹ: 1 lệnh) */
    function demCxl(duAnId, ngay) {
        if (!duAnId) return $.Deferred().resolve(0).promise();
        return doc("cxl", { DuAnId: duAnId, Ngay: ngay, Loai: "ZZ" }).then(function (d) { return (+d.TK || 0) + (+d.DK || 0) + (+d.DX || 0) + (+d.SS || 0) + (+d.TT || 0); }, function () { return 0; });
    }


    /* ---------------- ĐỢT 3: SẢN LƯỢNG THEO TỔ — một ngày, một tổ, người × việc ----------------
       Đọc: quymo sl-to (phân trang 100 người, tìm không dấu). Ghi: /ChamCongNhanVien/SanLuongNhanhApi/ghi SẴN CÓ (một lệnh cho cả trang —
       khoá tháng duyệt cuối / sổ BM12 chốt / chưa phân công / lịch sử như Nhập nhanh). Ô việc chưa phân công cho người đó → khoá (phân công ở Nhân lực dự án). */
    var SLG = "/ChamCongNhanVien/SanLuongNhanhApi/";
    function sanLuongTo(host, o) {
        napCss(); o = o || {};
        if (!o.duAnId) { host.innerHTML = "<div class='sct-rong'>Chọn một dự án ở cột trái để nhập sản lượng theo tổ.</div>"; return; }
        var S = host.__sctS && host.__sctS.duAnId === o.duAnId ? host.__sctS : { duAnId: o.duAnId, to: o.toId || "", trang: 1, tim: "", dsTo: null };
        if (o.toId != null) S.to = o.toId;
        if (S.ngay !== o.ngay) S.trang = 1;
        S.ngay = o.ngay; S.o = o; host.__sctS = S;
        if (S.gon == null) { try { S.gon = localStorage.getItem("sct.gon") !== "0"; } catch (e) { S.gon = true; } }
        var secG = host.closest && host.closest("section.sbcl"); if (secG && document.getElementById("sbclNutGon")) S.gon = secG.classList.contains("sbcl-gon");
        S.loc = S.loc || "";
        host.__sctSua = {};
        function khoaO(n, v) { return n + "|" + v; }
        function tai() {
            var khoa = S.duAnId + "|" + S.ngay + "|" + S.to + "|" + S.trang + "|" + S.tim; host.__sctK = khoa;
            host.innerHTML = "<div class='sct-rong'><i class='fas fa-spinner fa-spin'></i> Đang tải sản lượng…</div>";
            $.when(doc("sl-to", { DuAnId: S.duAnId, Ngay: S.ngay, ToId: S.to || null, Trang: S.trang, Co: 100, Tim: S.tim || null }),
                   S.dsTo ? null : doc("tq-to", { DuAnId: S.duAnId, Ngay: S.ngay }).then(null, function () { return {}; }))
                .then(function (d, tq) {
                    if (host.__sctK !== khoa) return;
                    if (tq) S.dsTo = (tq.DsTo || []);
                    S.d = d || {}; host.__sctSua = {}; ve();
                }, function (m) { if (host.__sctK === khoa) host.innerHTML = "<div class='sct-rong'>" + esc(m) + "</div>"; });
        }
        function ve() {
            var d = S.d, viec = d.Viec || [], ng = d.Nguoi || [], gan = {}, o2 = {}, tr = {};
            (d.Gan || []).forEach(function (x) { gan[khoaO(x.N, x.V)] = 1; });
            (d.O || []).forEach(function (x) { o2[khoaO(x.N, x.V)] = x; });
            (d.Truoc || []).forEach(function (x) { tr[khoaO(x.N, x.V)] = x; });
            S.gan = gan; S.oc = o2; S.tr = tr; S.viec = viec; S.ng = ng;
            var homNay = new Date(); homNay.setHours(0, 0, 0, 0);
            var p = String(d.Ngay || S.ngay).split("-"), tuongLai = new Date(+p[0], +p[1] - 1, +p[2]) > homNay;
            S.chiXem = !(+d.Quyen & 2) || +d.Chot === 1 || +d.Bm12 === 1 || tuongLai;
            var lyDo = !(+d.Quyen & 2) ? "Bạn chỉ có quyền xem chấm công dự án này." : +d.Chot === 1 ? "Tháng đã DUYỆT CUỐI — muốn sửa phải huỷ duyệt cuối trước." : +d.Bm12 === 1 ? "Sổ BM12 tháng này đã chốt — không sửa được." : tuongLai ? "Không nhập sản lượng cho ngày sau hôm nay." : "";
            var soTrang = Math.max(1, Math.ceil((+d.TongNguoi || 0) / (+d.Co || 100)));
            var h = "<div class='sct sct-sl" + (S.gon ? " gon" : "") + "'><div class='sct-dau'><h4>Sản lượng theo tổ · " + ngayVn(d.Ngay || S.ngay) + "</h4><span class='sct-gc'>" + so(d.TongNguoi, 0) + " người · " + viec.length + " công việc</span><span style='flex:1'></span>" +
                (document.getElementById("sbclNutGon") ? "" : "<button type='button' class='sct-nut' data-s='gon' aria-pressed='" + (S.gon ? "true" : "false") + "' title='" + (S.gon ? "Đang GỌN (mỗi người một dòng thấp) — bấm để trình bày thoáng" : "Đang THOÁNG — bấm để gọn, thấy nhiều người hơn") + "'><i class='fas " + (S.gon ? "fa-th-list" : "fa-bars") + "'></i>" + (S.gon ? "Gọn" : "Thoáng") + "</button>") +
                "</div>" +
                "<div class='sct-loc'><select data-s='to' aria-label='Tổ'><option value=''>Tất cả tổ</option>" +
                (S.dsTo || []).map(function (t) { var v = t.ToId || "chua"; return "<option value='" + esc(v) + "'" + (S.to === v ? " selected" : "") + ">" + esc(t.TenTo) + " (" + so(t.SoNguoi, 0) + ")</option>"; }).join("") +
                "</select><input type='search' data-s='tim' placeholder='Tìm tên / mã…' value='" + esc(S.tim) + "' aria-label='Tìm người' style='flex:1 1 160px;min-width:140px'>" +
                "<button type='button' class='sct-nut' data-s='tai' title='Tải lại' aria-label='Tải lại'><i class='fas fa-sync-alt'></i></button>" +
                (S.chiXem ? "" : "<button type='button' class='sct-nut' data-s='chep'" + (d.NgayTruoc ? " title='Ô còn trống lấy số ngày " + ngayVn(d.NgayTruoc) + "'" : " disabled title='Không có sản lượng nào trong 14 ngày trước'") + "><i class='fas fa-copy'></i>Chép " + (d.NgayTruoc ? ngayVn(d.NgayTruoc) : "ngày trước") + "</button>" +
                    "<button type='button' class='sct-nut' data-s='chia' title='Chia đều một tổng số cho những người đang hiện (đã phân công việc đó)'><i class='fas fa-divide'></i>Chia đều</button>" +
                    "<button type='button' class='sct-nut' data-s='dan' title='Bấm vào một ô rồi Ctrl+V khối số chép từ Excel — điền xuống / sang phải'><i class='fas fa-paste'></i>Dán Excel</button>" +
                    "<button type='button' class='sct-nut' data-s='dien' disabled title='Kéo chuột (hoặc Shift + bấm / Shift + mũi tên) để chọn nhiều ô, gõ số vào ô đầu rồi bấm — hoặc Ctrl+Enter'><i class='fas fa-fill-drip'></i>Điền vùng chọn</button>") +
                "</div>" + (lyDo ? "<div class='sct-tt' style='color:var(--color-warning-text,#b45309)'><i class='fas fa-lock'></i> " + esc(lyDo) + "</div>" : "") +
                (ng.length && viec.length ? "<div class='sct-sl-hang2'><div class='sct-sl-loc' role='group' aria-label='Lọc nhanh người lao động (trang đang xem)'></div><div class='sct-sl-tt' data-tt aria-live='polite'></div></div>" : "");
            if (!ng.length || !viec.length) {
                h += "<div class='sct-khung'><div class='sct-rong'>" + (!ng.length ? "Không có dữ liệu" : "Chưa phân công công việc cho những người này — phân công ở Nhân lực dự án.") + "</div></div></div>";
                host.innerHTML = h; return;
            }
            h += "<div class='sct-khung sct-sl-khung'><table class='sct-bang sct-sl-bang'><thead><tr><th>Người lao động</th>" +
                viec.map(function (v) { return "<th title='" + esc(v.Ten) + " — " + (+v.TheoGio ? "nhập số giờ" : "nhập khối lượng") + "'>" + esc(v.Ten) + "<span class='phu'>" + (+v.TheoGio ? "giờ" : esc(v.DonVi || "khối lượng")) + "</span></th>"; }).join("") +
                "<th class='tg' title='Tổng giờ trong ngày (việc theo giờ + tăng ca đã có)'>Giờ</th><th title='Thành tiền đã lưu'>Thành tiền</th></tr></thead><tbody>";
            ng.forEach(function (n, i) {
                var tien1 = 0;
                var ttN = n.TT ? chuTT(n.TT === "M" ? "M" : n.TT) : "chưa điểm danh";
                h += "<tr data-n='" + esc(n.Id) + "' data-r='" + i + "'><td title='" + esc(n.HoTen + " · " + (n.Ma || "") + (n.TenTo ? " · " + n.TenTo : "") + " · " + ttN) + "'><span class='cham " + esc(n.TT || "") + "' aria-hidden='true'></span><b>" + esc(n.HoTen) + "</b><span class='phu'>" + esc(n.Ma || "") + (n.TenTo ? " · " + esc(n.TenTo) : "") +
                    " · " + esc(ttN) + "</span></td>";
                viec.forEach(function (v, j) {
                    var k = khoaO(n.Id, v.Id), x = o2[k], g = +v.TheoGio ? (x && x.TGian) : (x && x.KLuong), co = gan[k] || x;
                    if (x) tien1 += +x.Tien || 0;
                    if (!co) { h += "<td class='kh' title='Chưa phân công việc này cho người lao động — phân công ở Nhân lực dự án'>—</td>"; return; }
                    var ot = x ? (+v.TheoGio ? +x.OT_TGian : +x.OT_KLuong) : 0;
                    h += "<td class='o'><input type='text' inputmode='decimal' autocomplete='off' data-i='" + i + "' data-j='" + j + "' value='" + (g ? String(+g).replace(".", ",") : "") + "'" + (S.chiXem ? " disabled" : "") +
                        " aria-label='" + esc(n.HoTen + " – " + v.Ten) + "'>" + (ot ? "<span class='phu' title='Tăng ca (sửa ở lưới chi tiết)'>+" + so(ot) + " OT</span>" : "") + "</td>";
                });
                h += "<td class='tg' data-gio='" + i + "'></td><td data-tien>" + (tien1 ? tien(tien1) : "") + "</td></tr>";
            });
            h += "</tbody><tfoot><tr><td>Cộng trang này</td>" + viec.map(function (v, j) { return "<td data-ct='" + j + "'></td>"; }).join("") + "<td class='tg' data-ct='gio'></td><td data-ct='tien'></td></tr></tfoot></table></div>" +
                (soTrang > 1 ? "<div class='sct-loc' style='justify-content:center'><button type='button' class='sct-nut' data-s='tr' data-v='" + (S.trang - 1) + "'" + (S.trang <= 1 ? " disabled" : "") + ">‹ Trước</button><span class='sct-tt'>Trang " + S.trang + " / " + soTrang + " · 100 người / trang</span><button type='button' class='sct-nut' data-s='tr' data-v='" + (S.trang + 1) + "'" + (S.trang >= soTrang ? " disabled" : "") + ">Sau ›</button></div>" : "") +
                (S.chiXem ? "" : "<div class='sct-chan'><span class='sct-tt' data-dem>" + GOIY + "</span><span style='flex:1'></span><button type='button' class='sct-nut' data-s='bo' disabled>Bỏ thay đổi</button><button type='button' class='sct-nut chinh' data-s='luu' disabled><i class='fas fa-save'></i>Lưu</button></div>") +
                "</div>";
            host.innerHTML = h;
            if (!S.chiXem) S.ng.forEach(function (n, i) { kiemDong(i); });   // mở lại sau khi lưu vẫn thấy dấu vàng > 24 giờ
            S.vung = null; tongHop(); dem();
        }
        var GOIY = (w.matchMedia && w.matchMedia("(max-width:767.98px)").matches) ? "Chạm ô để nhập, xong bấm Lưu."   // điện thoại: không có phím tắt / kéo chuột
            : "Enter / ↓ xuống dòng, Tab sang phải · kéo chuột chọn vùng → Ctrl+Enter điền cả vùng, Ctrl+D chép xuống, Delete xoá vùng.";
        // 12/12/2026 Đợt B: giá trị hiện tại của ô (gồm sửa chưa lưu), tổng theo dòng / cột, chip lọc ngoại lệ trên TRANG đang xem
        function giaTri(i, j) { var k = i + "|" + j; if (k in host.__sctSua) { var v = host.__sctSua[k]; return isNaN(v) ? 0 : v; } return goc(i, j); }
        function gioDong(i) { var n = S.ng[i], t = 0; S.viec.forEach(function (v, j) { if (+v.TheoGio) { t += giaTri(i, j); var x = S.oc[khoaO(n.Id, v.Id)]; if (x) t += +x.OT_TGian || 0; } }); return t; }
        function coSoDong(i) { var n = S.ng[i]; return S.viec.some(function (v, j) { var x = S.oc[khoaO(n.Id, v.Id)]; return giaTri(i, j) > 0 || (x && ((+x.OT_TGian || 0) + (+x.OT_KLuong || 0)) > 0); }); }
        function suaDong(i) { return Object.keys(host.__sctSua).some(function (k) { return k.split("|")[0] === String(i); }); }
        var LOC = [
            ["", "Tất cả", function () { return true; }],
            ["chua", "Chưa nhập", function (i) { return !coSoDong(i); }],
            ["thieu", "Thiếu giờ", function (i) { var tt = S.ng[i].TT || "", g = gioDong(i), can = /^(CM|M)$/.test(tt) ? 8 : tt === "NN" ? 4 : 0; return can > 0 && g < can && S.viec.some(function (v) { return +v.TheoGio; }); }, "Có mặt mà dưới 8 giờ / ½ ngày dưới 4 giờ"],
            ["qua", "> 24 giờ", function (i) { return gioDong(i) > 24; }, "Tổng giờ trong ngày vượt 24 — vẫn lưu, chỉ để kiểm tra"],
            ["dd", "Chưa điểm danh", function (i) { return !S.ng[i].TT; }],
            ["sua", "Đang sửa", function (i) { return suaDong(i); }, "Dòng có ô thay đổi chưa lưu"]
        ];
        function locF(k) { for (var a = 0; a < LOC.length; a++) if (LOC[a][0] === k) return LOC[a][2]; return LOC[0][2]; }
        function tongHop() {
            if (!S.ng || !S.viec || !host.querySelector(".sct-sl-bang")) return;
            var ct = S.viec.map(function () { return 0; }), tg = 0, tt = 0, coSo = 0, f = locF(S.loc);
            S.ng.forEach(function (n, i) {
                var g = gioDong(i), e = host.querySelector("td[data-gio='" + i + "']");
                if (e) { e.textContent = g ? so(g) : ""; e.classList.toggle("qua", g > 24); }
                S.viec.forEach(function (v, j) { ct[j] += giaTri(i, j); });
                tg += g; S.viec.forEach(function (v) { var x = S.oc[khoaO(n.Id, v.Id)]; if (x) tt += +x.Tien || 0; });
                if (coSoDong(i)) coSo++;
                var tr = host.querySelector("tr[data-r='" + i + "']"); if (tr) tr.hidden = !f(i);
            });
            S.viec.forEach(function (v, j) { var e = host.querySelector("td[data-ct='" + j + "']"); if (e) e.textContent = ct[j] ? so(ct[j]) : ""; });
            var eg = host.querySelector("td[data-ct='gio']"); if (eg) eg.textContent = tg ? so(tg) : "";
            var et = host.querySelector("td[data-ct='tien']"); if (et) et.textContent = tt ? tien(tt) : "";
            var lc = host.querySelector(".sct-sl-loc");
            if (lc && lc.children.length === LOC.length) LOC.forEach(function (l, k) {   // đã có chip: chỉ cập nhật số / trạng thái — không vẽ lại (giữ cú bấm đang dở)
                var n = 0; S.ng.forEach(function (x, i) { if (l[2](i)) n++; });
                var bt = lc.children[k], on = S.loc === l[0];
                bt.className = (on ? "on" : "") + (l[0] && l[0] !== "sua" && n ? " ngl" : ""); bt.setAttribute("aria-pressed", on);
                bt.disabled = !!(l[0] && !n && !on); bt.lastChild.textContent = n;
            });
            else if (lc) lc.innerHTML = LOC.map(function (l) {
                var n = 0; S.ng.forEach(function (x, i) { if (l[2](i)) n++; });
                return "<button type='button' data-loc='" + l[0] + "' class='" + (S.loc === l[0] ? "on" : "") + (l[0] && l[0] !== "sua" && n ? " ngl" : "") + "' aria-pressed='" + (S.loc === l[0]) + "'" + (l[3] ? " title='" + esc(l[3]) + "'" : "") + (l[0] && !n && S.loc !== l[0] ? " disabled" : "") + ">" + esc(l[1]) + "<b>" + n + "</b></button>";
            }).join("");
            var hien = S.ng.filter(function (x, i) { return f(i); }).length, tgT = +S.d.TongNguoi || S.ng.length;
            var e2 = host.querySelector("[data-tt]");
            if (e2) e2.innerHTML = "<span><b>" + so(tgT, 0) + "</b> người" + (tgT > S.ng.length ? " (trang này " + S.ng.length + ")" : "") + "</span><span>đã nhập <b>" + coSo + "</b></span><span>còn thiếu <b>" + (S.ng.length - coSo) + "</b></span>" +
                "<span>tổng <b>" + so(tg) + "</b> giờ</span><span>đã lưu <b>" + tien(tt) + "</b></span>" + (S.loc ? "<span>đang lọc: <b>" + hien + "</b> dòng</span>" : "");
        }
        // vùng chọn: {i1,j1,i2,j2} theo chỉ số dòng / cột
        function oVung() {
            var V = S.vung; if (!V) return [];
            var a = [], i1 = Math.min(V.i1, V.i2), i2 = Math.max(V.i1, V.i2), j1 = Math.min(V.j1, V.j2), j2 = Math.max(V.j1, V.j2);
            for (var i = i1; i <= i2; i++) { var tr = host.querySelector("tr[data-r='" + i + "']"); if (!tr || tr.hidden) continue; for (var j = j1; j <= j2; j++) { var x = oi(i, j); if (x && !x.disabled) a.push(x); } }
            return a;
        }
        function veVung() {
            host.querySelectorAll("td.o.chon").forEach(function (td) { td.classList.remove("chon"); });
            var a = oVung(); if (a.length > 1) a.forEach(function (x) { x.parentNode.classList.add("chon"); });
            var b = host.querySelector("[data-s=dien]"); if (b) { b.disabled = a.length < 2; b.innerHTML = "<i class='fas fa-fill-drip'></i>Điền vùng chọn" + (a.length > 1 ? " (" + a.length + ")" : ""); }
        }
        function dienVung(val) {
            var a = oVung(); if (a.length < 2) return 0;
            a.forEach(function (x) { datO(x, val); }); tongHop(); dem(); veVung(); return a.length;
        }
        function chepXuong() {   // Ctrl+D: mỗi cột của vùng lấy số dòng đầu chép xuống các dòng dưới
            var V = S.vung; if (!V) return 0;
            var i1 = Math.min(V.i1, V.i2), i2 = Math.max(V.i1, V.i2), j1 = Math.min(V.j1, V.j2), j2 = Math.max(V.j1, V.j2), n = 0;
            if (i1 === i2) { i1 = i1 - 1; if (i1 < 0) return 0; }   // một dòng: chép từ dòng ngay trên
            for (var j = j1; j <= j2; j++) {
                var nguon = oi(i1, j); if (!nguon) continue; var val = nguon.value;
                for (var i = i1 + 1; i <= i2; i++) { var tr = host.querySelector("tr[data-r='" + i + "']"); var x = oi(i, j); if (x && !x.disabled && tr && !tr.hidden) { datO(x, val); n++; } }
            }
            tongHop(); dem(); return n;
        }
        function soNhap(s) { s = String(s == null ? "" : s).trim().replace(/\s/g, ""); if (s === "") return 0; if (/^\d{1,3}(\.\d{3})+(,\d+)?$/.test(s)) s = s.replace(/\./g, ""); s = s.replace(",", "."); var v = +s; return isNaN(v) || v < 0 ? NaN : v; }
        function goc(i, j) { var n = S.ng[i], v = S.viec[j], x = S.oc[khoaO(n.Id, v.Id)]; return x ? (+(+v.TheoGio ? x.TGian : x.KLuong) || 0) : 0; }
        function datO(inp, val) {
            var i = +inp.getAttribute("data-i"), j = +inp.getAttribute("data-j"), k = i + "|" + j;
            inp.value = val === "" || val == null ? "" : String(val).replace(".", ",");
            var v = soNhap(inp.value);
            if (!isNaN(v) && v === goc(i, j)) delete host.__sctSua[k]; else host.__sctSua[k] = v;
            kiemDong(i);
        }
        function kiemDong(i) {   // 12/12/2026 (test nhập liệu): giờ một người trong ngày (các việc theo giờ + OT đã có) > 24 → tô vàng cảnh báo, VẪN cho Lưu
            // (theo chủ dự án 07/12 «số nhập sao thì vẫn chấp nhận», «chỉ đánh dấu để quản lý nhận biết» — cùng cách đánh dấu với Nhập nhanh sản lượng)
            var n = S.ng[i], tong = 0, os = [];
            S.viec.forEach(function (v, j) {
                var x = S.oc[khoaO(n.Id, v.Id)] || {}, inp = oi(i, j), k = i + "|" + j;
                if (+v.TheoGio) { var g = k in host.__sctSua ? host.__sctSua[k] : (+x.TGian || 0); if (!isNaN(g)) tong += g; tong += +x.OT_TGian || 0; }
                if (inp) os.push({ inp: inp, k: k, gio: !!+v.TheoGio });
            });
            var qua = tong > 24;
            os.forEach(function (o) {
                var v = soNhap(o.inp.value), canh = !isNaN(v) && qua && o.gio && v > 0;
                o.inp.classList.toggle("loi", isNaN(v));
                o.inp.classList.toggle("canh", canh);
                o.inp.title = isNaN(v) ? "Số không hợp lệ" : canh ? "Tổng giờ trong ngày " + so(tong) + " giờ — vượt 24 giờ (vẫn tính và lưu, chỉ đánh dấu để quản lý kiểm tra)" : "";
                o.inp.classList.toggle("doi", o.k in host.__sctSua && !isNaN(v));
            });
        }
        function dem() {
            var n = Object.keys(host.__sctSua).length, loi = Object.keys(host.__sctSua).filter(function (k) { return isNaN(host.__sctSua[k]); }).length;
            var e = host.querySelector("[data-dem]"); if (!e) return;
            e.textContent = n ? n + " ô thay đổi chưa lưu" + (loi ? " · " + loi + " ô sai số (tô đỏ)" : "") + (host.querySelector("input.canh") ? " · có người quá 24 giờ / ngày (tô vàng, vẫn lưu được)" : "") : GOIY;
            var b = host.querySelector("[data-s=luu]"); if (b) { b.disabled = !n || !!loi; b.innerHTML = "<i class='fas fa-save'></i>Lưu" + (n ? " (" + n + ")" : ""); }
            var c = host.querySelector("[data-s=bo]"); if (c) c.disabled = !n;
        }
        function oi(i, j) { return host.querySelector("input[data-i='" + i + "'][data-j='" + j + "']"); }
        function conSua(hoi) { var n = Object.keys(host.__sctSua || {}).length; return !n || !hoi || confirm("Còn " + n + " ô chưa lưu. Bỏ các thay đổi này?"); }
        function luu() {
            var ks = Object.keys(host.__sctSua); if (!ks.length) return;
            var dong = ks.map(function (k) {
                var a = k.split("|"), n = S.ng[+a[0]], v = S.viec[+a[1]], x = S.oc[khoaO(n.Id, v.Id)] || {}, val = host.__sctSua[k];
                return { NhanSuId: n.Id, Ngay: S.d.Ngay || S.ngay, CongViecId: v.Id,
                         TGian: +v.TheoGio ? val : (+x.TGian || 0), OT_TGian: +x.OT_TGian || 0, KLuong: +v.TheoGio ? (+x.KLuong || 0) : val, OT_KLuong: +x.OT_KLuong || 0, NoiDung: null };
            });
            var b = host.querySelector("[data-s=luu]"); b.disabled = true; b.innerHTML = "<i class='fas fa-spinner fa-spin'></i>Đang lưu " + dong.length + " ô" + (dong.length > 30 ? " (~" + Math.ceil(dong.length * 0.09) + " giây)" : "") + "…";
            goi(SLG + "ghi", { DuAnId: S.duAnId, BoSungPhanCong: 0, Dong: dong }).then(function (r) {
                r = r || {};
                bao("Đã ghi " + (r.SoDong || 0) + " dòng · " + (r.SoNguoi || 0) + " người · " + tien(r.Tong || 0) + " đ");
                tai(); if (S.o.sauLuu) S.o.sauLuu();
            }, function (m) { bao(m, true); dem(); });
        }
        function chiaDeu() {
            var H = hop("Chia đều sản lượng · " + ngayVn(S.d.Ngay || S.ngay));
            H.cong.style.display = "none";
            H.than.innerHTML = "<div style='padding:14px;display:grid;gap:10px'><label>Công việc<select data-c='v' style='box-sizing:border-box;width:100%;min-height:41px;border:1px solid var(--border-color,#d7dce5);border-radius:var(--sb-bo-o,8px);padding:4px 10px'>" +
                S.viec.map(function (v, j) { return "<option value='" + j + "'>" + esc(v.Ten) + " (" + (+v.TheoGio ? "giờ" : esc(v.DonVi || "khối lượng")) + ")</option>"; }).join("") + "</select></label>" +
                "<label>Tổng số cần chia<input data-c='t' type='text' inputmode='decimal' style='box-sizing:border-box;width:100%;min-height:41px;border:1px solid var(--border-color,#d7dce5);border-radius:var(--sb-bo-o,8px);padding:4px 10px'></label>" +
                "<label style='display:flex;gap:8px;align-items:center'><input data-c='cm' type='checkbox'" + (S.ng.some(function (n) { return /^(CM|M|NN)$/.test(n.TT || ""); }) ? " checked" : "") + " style='width:20px;height:20px'> Chỉ người có mặt / ½ ngày (đã điểm danh)</label>" +
                "<div class='sct-tt' data-c='xem'></div></div>";
            H.chan.innerHTML = "<span style='flex:1'></span><button type='button' class='sct-nut' data-c='huy'>Đóng</button><button type='button' class='sct-nut chinh' data-c='ok'><i class='fas fa-divide'></i>Chia vào ô</button>";
            function ai() { var j = +H.than.querySelector("[data-c=v]").value, chiCm = H.than.querySelector("[data-c=cm]").checked;
                return S.ng.map(function (n, i) { return i; }).filter(function (i) { var n = S.ng[i]; return oi(i, j) && (!chiCm || /^(CM|M|NN)$/.test(n.TT || "")); }); }
            function xem() { var ds = ai(), t = soNhap(H.than.querySelector("[data-c=t]").value); H.than.querySelector("[data-c=xem]").textContent = ds.length + " người" + (t > 0 && ds.length ? " · mỗi người ≈ " + so(t / ds.length) : "") + " (người chưa phân công việc này không tính)"; }
            H.than.addEventListener("input", xem); H.than.addEventListener("change", xem); xem();
            H.chan.addEventListener("click", function (e) {
                var b = e.target.closest("[data-c]"); if (!b) return;
                if (b.getAttribute("data-c") === "huy") { H.dong(); return; }
                var j = +H.than.querySelector("[data-c=v]").value, t = soNhap(H.than.querySelector("[data-c=t]").value), ds = ai();
                if (!(t > 0) || !ds.length) { bao("Nhập tổng số > 0 và cần ít nhất một người.", true); return; }
                var moi = Math.floor(t / ds.length * 100) / 100, du = Math.round((t - moi * ds.length) * 100) / 100;
                ds.forEach(function (i, x) { datO(oi(i, j), Math.round((moi + (x === ds.length - 1 ? du : 0)) * 100) / 100); });
                dem(); tongHop(); H.dong(); bao("Đã chia " + so(t) + " cho " + ds.length + " người — kiểm rồi bấm Lưu.");
            });
        }
        if (!host.__sctSGan) {
            host.__sctSGan = 1;
            host.addEventListener("input", function (e) { if (e.target.matches("input[data-i]")) { datO(e.target, e.target.value); dem(); clearTimeout(host.__sctTh); host.__sctTh = setTimeout(tongHop, 120); }
                if (e.target.matches("[data-s=tim]")) { clearTimeout(host.__sctT); var v = e.target.value; host.__sctT = setTimeout(function () { if (!conSua(true)) return; S.tim = v.trim(); S.trang = 1; tai(); }, 400); } });
            host.addEventListener("change", function (e) { if (e.target.matches("[data-s=to]")) { if (!conSua(true)) { e.target.value = S.to; return; } S.to = e.target.value; S.trang = 1; tai(); } });
            host.addEventListener("keydown", function (e) {
                var t = e.target; if (!t.matches("input[data-i]")) return;
                var i = +t.getAttribute("data-i"), j = +t.getAttribute("data-j");
                if ((e.ctrlKey || e.metaKey) && e.key === "Enter") { e.preventDefault(); var n0 = dienVung(t.value); if (n0) bao("Đã điền " + n0 + " ô — kiểm rồi bấm Lưu."); return; }
                if ((e.ctrlKey || e.metaKey) && (e.key === "d" || e.key === "D")) { e.preventDefault(); if (!S.vung) S.vung = { i1: i, j1: j, i2: i, j2: j }; var n1 = chepXuong(); if (n1) bao("Đã chép xuống " + n1 + " ô."); return; }
                if ((e.key === "Delete" || e.key === "Backspace") && oVung().length > 1) { e.preventDefault(); var n2 = dienVung(""); if (n2) bao("Đã xoá " + n2 + " ô — bấm Lưu để ghi."); return; }
                var dn = { ArrowDown: [1, 0], Enter: [1, 0], ArrowUp: [-1, 0] }[e.key];
                if (e.key === "ArrowRight" && (e.shiftKey || t.selectionStart === t.value.length)) dn = [0, 1];
                if (e.key === "ArrowLeft" && (e.shiftKey || t.selectionStart === 0)) dn = [0, -1];
                if (!dn) return;
                for (var a = i + dn[0], b = j + dn[1], n = 0; n < 400 && a >= 0 && b >= 0 && a < S.ng.length && b < S.viec.length; a += dn[0], b += dn[1], n++) {
                    var x = oi(a, b), trx = x && x.closest("tr");
                    if (x && !(trx && trx.hidden)) {
                        e.preventDefault();
                        if (e.shiftKey && e.key !== "Enter") { if (!S.vung) S.vung = { i1: i, j1: j, i2: i, j2: j }; S.vung.i2 = a; S.vung.j2 = b; S.keoGiu = 1; x.focus(); S.keoGiu = 0; veVung(); return; }
                        S.vung = null; veVung(); x.focus(); x.select(); return;
                    }
                }
            });
            host.addEventListener("paste", function (e) {   // dán khối Excel: hàng × cột từ ô đang đứng
                var t = e.target; if (!t.matches("input[data-i]")) return;
                var txt = (e.clipboardData || w.clipboardData).getData("text"); if (!/[\t\n]/.test(txt)) return;
                e.preventDefault();
                var i0 = +t.getAttribute("data-i"), j0 = +t.getAttribute("data-j"), n = 0, bo1 = 0;
                txt.replace(/\r/g, "").replace(/\n$/, "").split("\n").forEach(function (dong, a) {
                    dong.split("\t").forEach(function (c, b) { var x = oi(i0 + a, j0 + b); if (x) { datO(x, c.trim()); n++; } else if (c.trim()) bo1++; });
                });
                dem(); tongHop(); bao("Đã dán " + n + " ô" + (bo1 ? " · bỏ " + bo1 + " ô rơi vào việc chưa phân công / ngoài bảng" : "") + " — kiểm rồi bấm Lưu.", !!bo1 && !n);
            });
            host.addEventListener("click", function (e) {
                var bl = e.target.closest("[data-loc]"); if (bl) { S.loc = bl.getAttribute("data-loc"); S.vung = null; tongHop(); veVung(); return; }
                var b = e.target.closest("[data-s]"); if (!b || b.tagName === "SELECT" || b.tagName === "INPUT") return;
                var l = b.getAttribute("data-s");
                if (l === "tai") { if (conSua(true)) { S.dsTo = null; tai(); } }
                else if (l === "gon") { S.gon = !S.gon; try { localStorage.setItem("sct.gon", S.gon ? "1" : "0"); } catch (e2) { } var kv = host.querySelector(".sct-sl"); if (kv) kv.classList.toggle("gon", S.gon); b.setAttribute("aria-pressed", S.gon ? "true" : "false"); b.innerHTML = "<i class='fas " + (S.gon ? "fa-th-list" : "fa-bars") + "'></i>" + (S.gon ? "Gọn" : "Thoáng"); }
                else if (l === "dien") { var a0 = oVung(), v0 = (document.activeElement && document.activeElement.matches && document.activeElement.matches("input[data-i]") ? document.activeElement : a0[0] || {}).value; var n3 = dienVung(v0 == null ? "" : v0); if (n3) bao("Đã điền «" + (v0 || "trống") + "» vào " + n3 + " ô — kiểm rồi bấm Lưu."); }
                else if (l === "luu") luu();
                else if (l === "bo") { if (conSua(true)) ve(); }
                else if (l === "tr") { if (conSua(true)) { S.trang = +b.getAttribute("data-v"); tai(); } }
                else if (l === "chia") chiaDeu();
                else if (l === "dan") { var x = host.querySelector("input[data-i]:not([disabled])"); if (x) { x.focus(); x.select(); } bao("Chép khối số trong Excel, bấm vào ô bắt đầu rồi Ctrl+V (⌘V)."); }
                else if (l === "chep") {
                    var n = 0; S.ng.forEach(function (ng1, i) { S.viec.forEach(function (v, j) { var x = oi(i, j), t = S.tr[khoaO(ng1.Id, v.Id)]; if (!x || x.value.trim() || goc(i, j) || !t) return; var g = +v.TheoGio ? +t.TGian : +t.KLuong; if (g) { datO(x, g); n++; } }); });
                    dem(); tongHop(); bao(n ? "Đã chép " + n + " ô theo ngày " + ngayVn(S.d.NgayTruoc) + " — kiểm rồi bấm Lưu." : "Không có ô trống nào để chép.", !n);
                }
            });
            // 12/12/2026 Đợt B: kéo chuột / Shift + bấm để chọn vùng ô (giống bảng tính)
            host.addEventListener("mousedown", function (e) {
                var t = e.target.closest && e.target.closest("td.o"); var inp = t && t.querySelector("input[data-i]"); if (!inp || inp.disabled || e.button !== 0) return;
                var i = +inp.getAttribute("data-i"), j = +inp.getAttribute("data-j"), dg = document.activeElement;
                if (e.shiftKey && dg && dg.matches && dg.matches("input[data-i]")) { e.preventDefault(); var i0 = S.vung ? S.vung.i1 : +dg.getAttribute("data-i"), j0 = S.vung ? S.vung.j1 : +dg.getAttribute("data-j"); S.vung = { i1: i0, j1: j0, i2: i, j2: j }; veVung(); return; }
                S.vung = { i1: i, j1: j, i2: i, j2: j }; S.keo = 1; veVung();
                if (dg !== inp) { e.preventDefault(); inp.focus({ preventScroll: true }); try { inp.select(); } catch (x) { } }
            });
            host.addEventListener("mouseover", function (e) {
                if (!S.keo || !S.vung) return; if (!(e.buttons & 1)) { S.keo = 0; return; }
                var t = e.target.closest && e.target.closest("td.o"); var inp = t && t.querySelector("input[data-i]"); if (!inp) return;
                var i = +inp.getAttribute("data-i"), j = +inp.getAttribute("data-j"); if (i === S.vung.i2 && j === S.vung.j2) return;
                S.vung.i2 = i; S.vung.j2 = j; var bg = host.querySelector(".sct-sl-bang"); if (bg) bg.classList.add("keo"); veVung();
                if (document.activeElement && document.activeElement.blur && oVung().length > 1) { try { w.getSelection().removeAllRanges(); } catch (x) { } }
            });
            // bấm vào ô = chọn cả số (gõ là thay số cũ, như bảng tính); bấm đúp để sửa giữa chừng
            host.addEventListener("focusin", function (e) { var t = e.target; if (t.matches && t.matches("input[data-i]") && !t.disabled) setTimeout(function () { if (document.activeElement === t && !t.__sctDup) { try { t.select(); } catch (x) { } } }, 0); });
            host.addEventListener("dblclick", function (e) { var t = e.target; if (t.matches && t.matches("input[data-i]")) { t.__sctDup = 1; var n = t.value.length; try { t.setSelectionRange(n, n); } catch (x) { } t.addEventListener("blur", function bo() { t.__sctDup = 0; t.removeEventListener("blur", bo); }); } });
            document.addEventListener("mouseup", function () { var dg = document.activeElement; if (!S.keo && dg && dg.matches && dg.matches("input[data-i]") && host.contains(dg) && !dg.__sctDup && dg.selectionStart === dg.selectionEnd && oVung().length <= 1) { try { dg.select(); } catch (x) { } }
                if (!S.keo) return; S.keo = 0; var bg = host.querySelector(".sct-sl-bang"); if (bg) bg.classList.remove("keo"); var a = oVung(); if (a.length > 1) { var f0 = oi(Math.min(S.vung.i1, S.vung.i2), Math.min(S.vung.j1, S.vung.j2)); if (f0) { f0.focus(); f0.select(); } } });
            w.addEventListener("beforeunload", function (e) { if (host.__sctSua && Object.keys(host.__sctSua).length && document.body.contains(host) && host.offsetParent) { e.preventDefault(); e.returnValue = ""; } });
        }
        tai();
    }
    function coTo(duAnId) { return duAnId ? doc("coto", { DuAnId: duAnId }).then(null, function () { return {}; }) : $.Deferred().resolve({}).promise(); }

    w.SBChamCongTo = { tongQuan: tongQuan, canXuLy: canXuLy, diemDanhTo: diemDanhTo, demCxl: demCxl, sanLuongTo: sanLuongTo, coTo: coTo, conSua: function (h) { return !h || !h.__sctSua || !Object.keys(h.__sctSua).length || confirm("Còn ô sản lượng chưa lưu. Bỏ các thay đổi này?"); } };
})(window, jQuery);
